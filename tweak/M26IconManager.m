#import "M26IconManager.h"
#import "M26Preferences.h"
#import "M26Logger.h"
#import <ImageIO/ImageIO.h>

NSString *const kM26IconPacksRootPath = @"/Library/Mini26Home/IconPacks";

@interface M26IconManager ()
@property (nonatomic, strong) NSCache *imageCache;
@property (nonatomic, strong) NSMutableSet *missingBundleIDs;
@property (nonatomic, assign) NSUInteger cachedGeneration;
@end

@implementation M26IconManager

+ (instancetype)sharedManager {
    static M26IconManager *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[self alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _imageCache = [[NSCache alloc] init];
        _imageCache.name = @"com.mini26home.iconcache";
        // Strict memory cap for 512MB RAM devices
        _imageCache.countLimit = 48;
        _imageCache.totalCostLimit = 8 * 1024 * 1024; // ~8 MB

        _missingBundleIDs = [[NSMutableSet alloc] init];
        _cachedGeneration = NSUIntegerMax;

        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleMemoryWarning:)
                                                     name:UIApplicationDidReceiveMemoryWarningNotification
                                                   object:nil];

        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handlePrefsReload:)
                                                     name:kM26PrefsDidReloadLocalNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)handleMemoryWarning:(NSNotification *)note {
    M26LogWarn(@"Memory warning received; flushing Mini26Home icon cache");
    [self clearCache];
}

- (void)handlePrefsReload:(NSNotification *)note {
    [self clearCache];
}

- (void)clearCache {
    [self.imageCache removeAllObjects];
    @synchronized (self.missingBundleIDs) {
        [self.missingBundleIDs removeAllObjects];
    }
}

- (NSString *)resolveIconFilePathForBundleID:(NSString *)bundleID prefs:(M26Preferences *)prefs {
    NSString *packDir = [kM26IconPacksRootPath stringByAppendingPathComponent:prefs.iconPackName];
    NSString *themeDir = [packDir stringByAppendingPathComponent:[prefs themeFolderName]];

    NSFileManager *fm = [NSFileManager defaultManager];

    // Lookup order per spec:
    // 1) <bundleID>.png
    // 2) <bundleID>-large.png
    NSString *exactPath = [themeDir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.png", bundleID]];
    if ([fm fileExistsAtPath:exactPath]) {
        return exactPath;
    }

    NSString *largePath = [themeDir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-large.png", bundleID]];
    if ([fm fileExistsAtPath:largePath]) {
        return largePath;
    }

    return nil;
}

- (nullable UIImage *)downsampledImageAtPath:(NSString *)path
                                 targetPixels:(NSInteger)maxPixelSize
                                  screenScale:(CGFloat)scale
                                     outBytes:(NSUInteger *)outBytes {
    NSURL *url = [NSURL fileURLWithPath:path];
    if (!url) {
        return nil;
    }

    NSDictionary *sourceOptions = @{
        (__bridge NSString *)kCGImageSourceShouldCache: @NO
    };
    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)url,
                                                         (__bridge CFDictionaryRef)sourceOptions);
    if (!source) {
        return nil;
    }

    NSDictionary *thumbOptions = @{
        (__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways: @YES,
        (__bridge NSString *)kCGImageSourceShouldCacheImmediately: @YES,
        (__bridge NSString *)kCGImageSourceCreateThumbnailWithTransform: @YES,
        (__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize: @(maxPixelSize)
    };

    CGImageRef cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, (__bridge CFDictionaryRef)thumbOptions);
    CFRelease(source);

    if (!cgImage) {
        return nil;
    }

    if (outBytes) {
        *outBytes = CGImageGetBytesPerRow(cgImage) * CGImageGetHeight(cgImage);
    }

    UIImage *image = [UIImage imageWithCGImage:cgImage scale:scale orientation:UIImageOrientationUp];
    CGImageRelease(cgImage);
    return image;
}

- (nullable UIImage *)tintedImageFromImage:(UIImage *)sourceImage color:(UIColor *)tintColor {
    if (!sourceImage || !tintColor) {
        return sourceImage;
    }

    CGSize size = sourceImage.size;
    if (size.width <= 0 || size.height <= 0) {
        return sourceImage;
    }

    UIGraphicsBeginImageContextWithOptions(size, NO, sourceImage.scale);
    CGRect rect = CGRectMake(0, 0, size.width, size.height);
    [sourceImage drawInRect:rect];
    [[tintColor colorWithAlphaComponent:0.42] setFill];
    UIRectFillUsingBlendMode(rect, kCGBlendModeSourceAtop);
    UIImage *tinted = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();

    return tinted ?: sourceImage;
}

- (nullable UIImage *)themedIconForBundleIdentifier:(NSString *)bundleID {
    if (![bundleID isKindOfClass:[NSString class]] || bundleID.length == 0) {
        return nil;
    }

    M26Preferences *prefs = [M26Preferences sharedPreferences];
    if (!prefs.enabled || !prefs.enableIconTheming) {
        return nil;
    }

    if (self.cachedGeneration != prefs.generation) {
        [self clearCache];
        self.cachedGeneration = prefs.generation;
    }

    NSString *cacheKey = [NSString stringWithFormat:@"%@|%lu", bundleID, (unsigned long)prefs.generation];
    UIImage *cached = [self.imageCache objectForKey:cacheKey];
    if (cached) {
        return cached;
    }

    @synchronized (self.missingBundleIDs) {
        if ([self.missingBundleIDs containsObject:cacheKey]) {
            return nil;
        }
    }

    CFAbsoluteTime t0 = M26TimerStart();
    NSString *path = [self resolveIconFilePathForBundleID:bundleID prefs:prefs];
    if (!path) {
        @synchronized (self.missingBundleIDs) {
            [self.missingBundleIDs addObject:cacheKey];
        }
        return nil;
    }

    CGFloat scale = [UIScreen mainScreen].scale;
    if (scale < 1.0) scale = 1.0;
    // iPad 76pt icon => 152px @2x, 76px @1x
    NSInteger targetPixels = (scale >= 2.0) ? 152 : 76;

    NSUInteger decodedBytes = 0;
    UIImage *image = [self downsampledImageAtPath:path
                                     targetPixels:targetPixels
                                      screenScale:scale
                                         outBytes:&decodedBytes];
    if (!image) {
        M26LogWarn(@"Failed to decode icon at path: %@", path);
        return nil;
    }

    if (prefs.mode == M26AppearanceModeTinted) {
        image = [self tintedImageFromImage:image color:prefs.resolvedTintColor];
    }

    if (decodedBytes == 0) {
        decodedBytes = (NSUInteger)(targetPixels * targetPixels * 4);
    }
    [self.imageCache setObject:image forKey:cacheKey cost:decodedBytes];
    M26LogPerf([NSString stringWithFormat:@"IconLoad(%@)", bundleID], t0);

    return image;
}

@end
