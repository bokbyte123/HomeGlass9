#import "M26IconManager.h"
#import "M26Preferences.h"
#import "M26Logger.h"
#import <ImageIO/ImageIO.h>

NSString *const kM26IconPacksRootPath = @"/Library/HomeGlass9/IconPacks";

@interface M26IconManager ()
@property (nonatomic, strong) NSCache *imageCache;
@property (nonatomic, strong) NSCache *generatedImageCache;
@property (nonatomic, strong) NSMutableSet *missingBundleIDs;
@property (nonatomic, strong) NSMutableSet *inFlightGeneratedBundleIDs;
@property (nonatomic, strong) NSMutableSet *failedGeneratedBundleIDs;
@property (nonatomic, assign) NSUInteger cachedGeneration;
@property (nonatomic, assign) NSUInteger cacheEpoch;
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
        _imageCache.name = @"com.homeglass9.iconcache";
        // Strict memory cap for 512MB RAM devices
        _imageCache.countLimit = 48;
        _imageCache.totalCostLimit = 8 * 1024 * 1024; // ~8 MB

        _generatedImageCache = [[NSCache alloc] init];
        _generatedImageCache.name = @"com.homeglass9.generatediconcache";
        _generatedImageCache.countLimit = 64;
        _generatedImageCache.totalCostLimit = 8 * 1024 * 1024; // ~8 MB

        _missingBundleIDs = [[NSMutableSet alloc] init];
        _inFlightGeneratedBundleIDs = [[NSMutableSet alloc] init];
        _failedGeneratedBundleIDs = [[NSMutableSet alloc] init];
        _cachedGeneration = NSUIntegerMax;
        _cacheEpoch = 0;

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
    M26LogWarn(@"Memory warning received; flushing HomeGlass9 icon cache");
    [self clearCache];
}

- (void)handlePrefsReload:(NSNotification *)note {
    [self clearCache];
}

- (void)clearCache {
    [self.imageCache removeAllObjects];
    [self.generatedImageCache removeAllObjects];
    @synchronized (self.missingBundleIDs) {
        [self.missingBundleIDs removeAllObjects];
    }
    @synchronized (self.inFlightGeneratedBundleIDs) {
        self.cacheEpoch += 1;
        [self.failedGeneratedBundleIDs removeAllObjects];
    }
}

- (nullable UIImage *)cachedGeneratedIconForBundleIdentifier:(NSString *)bundleID {
    if (![bundleID isKindOfClass:[NSString class]] || bundleID.length == 0) {
        return nil;
    }
    return [self.generatedImageCache objectForKey:bundleID];
}

- (BOOL)beginGeneratedIconRequestForBundleIdentifier:(NSString *)bundleID
                                            outEpoch:(nullable NSUInteger *)outEpoch {
    if (![bundleID isKindOfClass:[NSString class]] || bundleID.length == 0) {
        return NO;
    }
    @synchronized (self.inFlightGeneratedBundleIDs) {
        if ([self.failedGeneratedBundleIDs containsObject:bundleID]) {
            return NO;
        }
        if ([self.inFlightGeneratedBundleIDs containsObject:bundleID]) {
            return NO;
        }
        [self.inFlightGeneratedBundleIDs addObject:bundleID];
        if (outEpoch) {
            *outEpoch = self.cacheEpoch;
        }
        return YES;
    }
}

- (void)finishGeneratedIconRequestForBundleIdentifier:(NSString *)bundleID
                                                image:(nullable UIImage *)image
                                                epoch:(NSUInteger)epoch {
    if (![bundleID isKindOfClass:[NSString class]] || bundleID.length == 0) {
        return;
    }
    BOOL shouldCache = NO;
    @synchronized (self.inFlightGeneratedBundleIDs) {
        [self.inFlightGeneratedBundleIDs removeObject:bundleID];
        if (epoch != self.cacheEpoch) {
            return;
        }
        if (image) {
            shouldCache = YES;
        } else {
            [self.failedGeneratedBundleIDs addObject:bundleID];
        }
    }

    if (shouldCache) {
        NSUInteger cost = 0;
        if (image.CGImage) {
            cost = CGImageGetBytesPerRow(image.CGImage) * CGImageGetHeight(image.CGImage);
        }
        if (cost == 0) {
            cost = 152 * 152 * 4;
        }
        [self.generatedImageCache setObject:image forKey:bundleID cost:cost];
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
