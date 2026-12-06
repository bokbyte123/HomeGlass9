#import "M26PreviewCell.h"
#import <Preferences/PSSpecifier.h>
#import <QuartzCore/QuartzCore.h>

NSString *const kM26PreviewStatePropertyKey = @"m26PreviewState";

static const CGFloat kM26PreviewCellHeight = 200.0;

// Shared NSCache across preview cell instances; purged on memory warning (512MB RAM budget)
static NSCache *M26PreviewImageCache(void) {
    static NSCache *cache = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cache = [[NSCache alloc] init];
        cache.name = @"com.homeglass9.prefs.previewcache";
        cache.countLimit = 48;
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
                                                          object:nil
                                                           queue:nil
                                                      usingBlock:^(NSNotification *note) {
            [cache removeAllObjects];
        }];
    });
    return cache;
}

// Lightweight reusable blur container (at most 1 UIVisualEffectView, never animate alpha directly on it)
@interface M26PreviewBlurBox : UIView
@property (nonatomic, strong, nullable) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlayView;
@property (nonatomic, assign) UIBlurEffectStyle activeBlurStyle;
@property (nonatomic, assign) BOOL hasBlurView;
@end

@implementation M26PreviewBlurBox

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.clipsToBounds = YES;
        _tintOverlayView = [[UIView alloc] initWithFrame:self.bounds];
        _tintOverlayView.userInteractionEnabled = NO;
        _tintOverlayView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:_tintOverlayView];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.blurView.frame = self.bounds;
    self.tintOverlayView.frame = self.bounds;
}

- (void)ensureBlurStyle:(UIBlurEffectStyle)style {
    if (self.hasBlurView && self.blurView && self.activeBlurStyle == style) {
        return;
    }
    if (self.blurView) {
        [self.blurView removeFromSuperview];
        self.blurView = nil;
    }
    // iOS 9 ONLY supports ExtraLight, Light, Dark
    UIBlurEffect *effect = [UIBlurEffect effectWithStyle:style];
    UIVisualEffectView *effectView = [[UIVisualEffectView alloc] initWithEffect:effect];
    effectView.frame = self.bounds;
    effectView.userInteractionEnabled = NO;
    effectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self insertSubview:effectView belowSubview:self.tintOverlayView];

    self.blurView = effectView;
    self.activeBlurStyle = style;
    self.hasBlurView = YES;
}

- (void)removeBlurIfPresent {
    if (self.blurView) {
        [self.blurView removeFromSuperview];
        self.blurView = nil;
    }
    self.hasBlurView = NO;
}

- (void)applyMode:(NSInteger)mode
     clearVariant:(NSInteger)clearVariant
  backgroundAlpha:(CGFloat)alphaVal
     cornerRadius:(CGFloat)cornerRadius
        tintColor:(UIColor *)tintColor {
    CGFloat maxRadius = MIN(self.bounds.size.width, self.bounds.size.height) * 0.5;
    CGFloat effectiveRadius = (maxRadius > 0.0) ? MIN(cornerRadius, maxRadius) : cornerRadius;
    self.layer.cornerRadius = effectiveRadius;
    self.clipsToBounds = YES;

    switch (mode) {
        case 1: { // Dark
            [self ensureBlurStyle:UIBlurEffectStyleDark];
            self.alpha = alphaVal;
            self.backgroundColor = [UIColor clearColor];
            self.tintOverlayView.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.18];
            self.layer.borderWidth = 0.5;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.16].CGColor;
            break;
        }
        case 2: { // Clear (no UIVisualEffectView to save RAM & match tweak)
            [self removeBlurIfPresent];
            self.alpha = 1.0;
            BOOL darkClear = (clearVariant == 1);
            CGFloat fillAlpha = MIN(0.28, MAX(0.06, alphaVal * 0.22));
            self.backgroundColor = darkClear
                ? [UIColor colorWithWhite:0.05 alpha:fillAlpha]
                : [UIColor colorWithWhite:1.0 alpha:fillAlpha];
            self.tintOverlayView.backgroundColor = [UIColor clearColor];
            self.layer.borderWidth = 0.75;
            self.layer.borderColor = darkClear
                ? [UIColor colorWithWhite:1.0 alpha:0.18].CGColor
                : [UIColor colorWithWhite:1.0 alpha:0.35].CGColor;
            break;
        }
        case 3: { // Tinted
            [self ensureBlurStyle:UIBlurEffectStyleLight];
            self.alpha = alphaVal;
            self.backgroundColor = [UIColor clearColor];
            self.tintOverlayView.backgroundColor = [tintColor colorWithAlphaComponent:0.36];
            self.layer.borderWidth = 0.75;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.28].CGColor;
            break;
        }
        case 0: // Default
        default: {
            [self ensureBlurStyle:UIBlurEffectStyleLight];
            self.alpha = alphaVal;
            self.backgroundColor = [UIColor clearColor];
            self.tintOverlayView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
            self.layer.borderWidth = 0.5;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.32].CGColor;
            break;
        }
    }
}

@end

@interface M26PreviewCell ()
@property (nonatomic, strong) UIView *stageView;
@property (nonatomic, strong) CAGradientLayer *wallpaperGradient;
@property (nonatomic, strong) UIView *folderHostView;
@property (nonatomic, strong) M26PreviewBlurBox *folderBlurBox;
@property (nonatomic, strong) NSArray<UIView *> *miniFolderDots;
@property (nonatomic, strong) UILabel *folderLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIView *dockHostView;
@property (nonatomic, strong) M26PreviewBlurBox *dockBlurBox;
@property (nonatomic, strong) NSArray<UIImageView *> *iconViews;
@property (nonatomic, copy) NSDictionary *currentState;
@property (nonatomic, strong) UIColor *lastTintColor;
@property (nonatomic, copy) NSString *lastTintHex;
@end

@implementation M26PreviewCell

+ (CGFloat)preferredHeightForWidth:(CGFloat)width {
    return kM26PreviewCellHeight;
}

- (CGFloat)preferredHeightForWidth:(CGFloat)width {
    return kM26PreviewCellHeight;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style
              reuseIdentifier:(NSString *)reuseIdentifier
                    specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier specifier:specifier];
    if (self) {
        [self setUpPreviewHierarchy];
        [self refreshCellContentsWithSpecifier:specifier];
    }
    return self;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        [self setUpPreviewHierarchy];
    }
    return self;
}

- (void)setUpPreviewHierarchy {
    if (_stageView) {
        return;
    }

    self.selectionStyle = UITableViewCellSelectionStyleNone;
    self.backgroundColor = [UIColor clearColor];
    self.contentView.backgroundColor = [UIColor clearColor];

    _lastTintColor = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    _lastTintHex = @"#007AFF";

    _stageView = [[UIView alloc] initWithFrame:CGRectZero];
    _stageView.layer.cornerRadius = 14.0;
    _stageView.clipsToBounds = YES;
    _stageView.userInteractionEnabled = NO;
    [self.contentView addSubview:_stageView];

    _wallpaperGradient = [CAGradientLayer layer];
    _wallpaperGradient.colors = @[
        (__bridge id)[UIColor colorWithRed:0.08 green:0.30 blue:0.78 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.09 green:0.56 blue:0.68 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.16 green:0.72 blue:0.50 alpha:1.0].CGColor
    ];
    _wallpaperGradient.startPoint = CGPointMake(0.0, 0.0);
    _wallpaperGradient.endPoint = CGPointMake(1.0, 1.0);
    [_stageView.layer insertSublayer:_wallpaperGradient atIndex:0];

    // Simulated Folder (host container + 1 cached UIVisualEffectView box)
    _folderHostView = [[UIView alloc] initWithFrame:CGRectZero];
    _folderHostView.userInteractionEnabled = NO;
    [_stageView addSubview:_folderHostView];

    _folderBlurBox = [[M26PreviewBlurBox alloc] initWithFrame:CGRectZero];
    [_folderHostView addSubview:_folderBlurBox];

    NSMutableArray *dots = [NSMutableArray arrayWithCapacity:4];
    NSArray<UIColor *> *dotColors = @[
        [UIColor colorWithRed:0.18 green:0.55 blue:0.98 alpha:0.95],
        [UIColor colorWithRed:0.25 green:0.82 blue:0.46 alpha:0.95],
        [UIColor colorWithRed:0.98 green:0.62 blue:0.18 alpha:0.95],
        [UIColor colorWithRed:0.95 green:0.28 blue:0.42 alpha:0.95]
    ];
    for (NSUInteger i = 0; i < 4; i++) {
        UIView *dot = [[UIView alloc] initWithFrame:CGRectZero];
        dot.backgroundColor = dotColors[i];
        dot.layer.cornerRadius = 3.5;
        dot.clipsToBounds = YES;
        [_folderHostView addSubview:dot];
        [dots addObject:dot];
    }
    _miniFolderDots = [dots copy];

    _folderLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _folderLabel.text = @"Thư mục";
    _folderLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    _folderLabel.textColor = [UIColor whiteColor];
    [_folderHostView addSubview:_folderLabel];

    _statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _statusLabel.font = [UIFont systemFontOfSize:11.0];
    _statusLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.88];
    _statusLabel.textAlignment = NSTextAlignmentRight;
    [_stageView addSubview:_statusLabel];

    // Simulated Dock (host container + 1 cached UIVisualEffectView box + 6 sample icons)
    _dockHostView = [[UIView alloc] initWithFrame:CGRectZero];
    _dockHostView.userInteractionEnabled = NO;
    [_stageView addSubview:_dockHostView];

    _dockBlurBox = [[M26PreviewBlurBox alloc] initWithFrame:CGRectZero];
    [_dockHostView addSubview:_dockBlurBox];

    NSMutableArray *views = [NSMutableArray arrayWithCapacity:6];
    for (NSUInteger i = 0; i < 6; i++) {
        UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectZero];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.clipsToBounds = YES;
        [_dockHostView addSubview:iv];
        [views addObject:iv];
    }
    _iconViews = [views copy];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGRect contentBounds = self.contentView.bounds;
    CGRect stageFrame = CGRectInset(contentBounds, 12.0, 10.0);
    self.stageView.frame = stageFrame;
    self.wallpaperGradient.frame = self.stageView.bounds;

    CGFloat stageW = stageFrame.size.width;
    CGFloat stageH = stageFrame.size.height;
    if (stageW <= 0.0 || stageH <= 0.0) {
        return;
    }

    // Top row: simulated folder on left + compact status text on right
    CGFloat folderW = MIN(156.0, MAX(120.0, stageW * 0.42));
    CGFloat folderH = 54.0;
    self.folderHostView.frame = CGRectMake(14.0, 14.0, folderW, folderH);
    self.folderBlurBox.frame = self.folderHostView.bounds;

    // 2x2 miniature grid inside folder
    CGFloat gridLeft = 12.0;
    CGFloat gridTop = 12.0;
    CGFloat dotSize = 13.0;
    CGFloat dotGap = 4.0;
    for (NSUInteger i = 0; i < self.miniFolderDots.count; i++) {
        NSUInteger row = i / 2;
        NSUInteger col = i % 2;
        UIView *dot = self.miniFolderDots[i];
        dot.frame = CGRectMake(gridLeft + col * (dotSize + dotGap),
                               gridTop + row * (dotSize + dotGap),
                               dotSize,
                               dotSize);
    }

    CGFloat labelX = gridLeft + (dotSize * 2.0 + dotGap) + 10.0;
    self.folderLabel.frame = CGRectMake(labelX, 0.0, folderW - labelX - 8.0, folderH);

    CGFloat statusX = CGRectGetMaxX(self.folderHostView.frame) + 8.0;
    self.statusLabel.frame = CGRectMake(statusX, 14.0, MAX(0.0, stageW - statusX - 14.0), 36.0);

    // Bottom section: simulated Dock + 6 icons centered inside
    CGFloat dockLift = self.currentState[@"dockLift"] ? [self.currentState[@"dockLift"] doubleValue] : 0.0;
    CGFloat previewLift = MIN(14.0, MAX(0.0, dockLift * 0.45));
    CGFloat dockMarginX = 12.0;
    CGFloat dockH = 74.0;
    CGFloat dockY = stageH - dockH - 12.0 - previewLift;
    self.dockHostView.frame = CGRectMake(dockMarginX, dockY, stageW - (dockMarginX * 2.0), dockH);
    self.dockBlurBox.frame = self.dockHostView.bounds;

    CGFloat dockW = self.dockHostView.bounds.size.width;
    CGFloat availW = MAX(0.0, dockW - 20.0);
    CGFloat iconSize = MIN(44.0, floor((availW - 5.0 * 8.0) / 6.0));
    if (iconSize < 24.0) {
        iconSize = 24.0;
    }
    CGFloat spacing = (6.0 > 1.0) ? MIN(16.0, MAX(4.0, (availW - (iconSize * 6.0)) / 5.0)) : 8.0;
    CGFloat totalRowW = (iconSize * 6.0) + (spacing * 5.0);
    CGFloat startX = floor((dockW - totalRowW) * 0.5);
    CGFloat iconY = floor((dockH - iconSize) * 0.5);

    for (NSUInteger i = 0; i < self.iconViews.count; i++) {
        UIImageView *iv = self.iconViews[i];
        iv.frame = CGRectMake(startX + i * (iconSize + spacing), iconY, iconSize, iconSize);
    }

    if (self.currentState) {
        [self applyVisualsFromState:self.currentState];
    }
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    [super refreshCellContentsWithSpecifier:specifier];
    NSDictionary *state = [specifier propertyForKey:kM26PreviewStatePropertyKey];
    if ([state isKindOfClass:[NSDictionary class]]) {
        [self applyPreviewState:state];
    }
}

- (void)applyPreviewState:(NSDictionary *)state {
    self.currentState = [state copy];
    [self applyVisualsFromState:self.currentState];
}

- (nullable UIColor *)parseHexColorOrNil:(NSString *)hexString {
    if (![hexString isKindOfClass:[NSString class]]) {
        return nil;
    }
    NSString *cleaned = [[hexString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if ([cleaned hasPrefix:@"#"]) {
        cleaned = [cleaned substringFromIndex:1];
    }
    if (cleaned.length != 6) {
        return nil;
    }
    NSCharacterSet *hexChars = [NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEF"];
    if ([[cleaned stringByTrimmingCharactersInSet:hexChars] length] > 0) {
        return nil;
    }
    unsigned int rgbValue = 0;
    NSScanner *scanner = [NSScanner scannerWithString:cleaned];
    if (![scanner scanHexInt:&rgbValue]) {
        return nil;
    }
    CGFloat r = ((rgbValue >> 16) & 0xFF) / 255.0;
    CGFloat g = ((rgbValue >> 8) & 0xFF) / 255.0;
    CGFloat b = (rgbValue & 0xFF) / 255.0;
    return [UIColor colorWithRed:r green:g blue:b alpha:1.0];
}

- (NSString *)normalizedHexKeyForState:(NSDictionary *)state {
    NSString *preset = [state[@"tintPreset"] isKindOfClass:[NSString class]] ? state[@"tintPreset"] : @"#007AFF";
    NSString *customHex = [state[@"customTintHex"] isKindOfClass:[NSString class]] ? state[@"customTintHex"] : @"#007AFF";
    NSString *effective = [preset isEqualToString:@"custom"] ? customHex : preset;
    UIColor *parsed = [self parseHexColorOrNil:effective];
    if (parsed) {
        self.lastTintColor = parsed;
        NSString *cleaned = [[effective stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
        if (![cleaned hasPrefix:@"#"]) {
            cleaned = [@"#" stringByAppendingString:cleaned];
        }
        self.lastTintHex = cleaned;
        return cleaned;
    }
    return self.lastTintHex ?: @"#007AFF";
}

- (nullable UIImage *)loadCachedSampleIconNamed:(NSString *)iconName theme:(NSString *)themeName {
    NSCache *cache = M26PreviewImageCache();
    NSString *resourceName = [NSString stringWithFormat:@"%@_%@", themeName, iconName];
    UIImage *cached = [cache objectForKey:resourceName];
    if (cached) {
        return cached;
    }

    NSBundle *bundle = [NSBundle bundleForClass:[self class]];
    NSString *path = [bundle pathForResource:resourceName ofType:@"png" inDirectory:@"Preview"];
    if (!path) {
        path = [bundle pathForResource:resourceName ofType:@"png"];
    }
    if (!path) {
        return nil;
    }

    UIImage *image = [UIImage imageWithContentsOfFile:path];
    if (image) {
        [cache setObject:image forKey:resourceName];
    }
    return image;
}

- (nullable UIImage *)loadCachedTintedIconNamed:(NSString *)iconName
                                      tintColor:(UIColor *)tintColor
                                         hexKey:(NSString *)hexKey {
    NSCache *cache = M26PreviewImageCache();
    NSString *cacheKey = [NSString stringWithFormat:@"Tinted_%@_%@", iconName, hexKey];
    UIImage *cached = [cache objectForKey:cacheKey];
    if (cached) {
        return cached;
    }

    UIImage *baseLight = [self loadCachedSampleIconNamed:iconName theme:@"Light"];
    if (!baseLight) {
        return nil;
    }

    CGSize size = baseLight.size;
    if (size.width <= 0.0 || size.height <= 0.0) {
        return baseLight;
    }

    UIGraphicsBeginImageContextWithOptions(size, NO, baseLight.scale);
    CGRect rect = CGRectMake(0.0, 0.0, size.width, size.height);
    [baseLight drawInRect:rect];

    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (ctx) {
        CGContextSetBlendMode(ctx, kCGBlendModeSourceAtop);
        CGContextSetFillColorWithColor(ctx, [tintColor colorWithAlphaComponent:0.42].CGColor);
        CGContextFillRect(ctx, rect);
    }

    UIImage *tinted = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();

    UIImage *result = tinted ?: baseLight;
    [cache setObject:result forKey:cacheKey];
    return result;
}

- (void)applyVisualsFromState:(NSDictionary *)state {
    BOOL enabled = state[@"enabled"] ? [state[@"enabled"] boolValue] : YES;
    NSInteger mode = state[@"mode"] ? [state[@"mode"] integerValue] : 0;
    NSInteger clearVariant = state[@"clearVariant"] ? [state[@"clearVariant"] integerValue] : 0;
    CGFloat alphaVal = state[@"backgroundAlpha"] ? [state[@"backgroundAlpha"] doubleValue] : 0.85;
    if (alphaVal < 0.1) alphaVal = 0.1;
    if (alphaVal > 1.0) alphaVal = 1.0;

    CGFloat cornerRadius = state[@"cornerRadius"] ? [state[@"cornerRadius"] doubleValue] : 20.0;
    if (cornerRadius < 0.0) cornerRadius = 0.0;
    if (cornerRadius > 32.0) cornerRadius = 32.0;

    CGFloat dockLift = state[@"dockLift"] ? [state[@"dockLift"] doubleValue] : 0.0;
    if (dockLift < 0.0) dockLift = 0.0;
    if (dockLift > 30.0) dockLift = 30.0;
    if (self.stageView.bounds.size.height > 0.0) {
        CGFloat previewLift = MIN(14.0, dockLift * 0.45);
        CGRect df = self.dockHostView.frame;
        df.origin.y = self.stageView.bounds.size.height - df.size.height - 12.0 - previewLift;
        self.dockHostView.frame = df;
    }

    NSString *hexKey = [self normalizedHexKeyForState:state];
    UIColor *tintColor = self.lastTintColor ?: [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];

    [self.folderBlurBox applyMode:mode
                     clearVariant:clearVariant
                  backgroundAlpha:alphaVal
                     cornerRadius:cornerRadius
                        tintColor:tintColor];

    [self.dockBlurBox applyMode:mode
                   clearVariant:clearVariant
                backgroundAlpha:alphaVal
                   cornerRadius:cornerRadius
                      tintColor:tintColor];

    BOOL darkTextNeeded = (mode == 0 || (mode == 2 && clearVariant == 0) || mode == 3);
    self.folderLabel.textColor = (mode == 1) ? [UIColor whiteColor] : (darkTextNeeded ? [UIColor colorWithWhite:0.08 alpha:0.9] : [UIColor whiteColor]);

    NSString *modeName = @"Default";
    NSString *themeName = @"Light";
    if (mode == 1) {
        modeName = @"Dark";
        themeName = @"Dark";
    } else if (mode == 2) {
        modeName = (clearVariant == 1) ? @"ClearDark" : @"ClearLight";
        themeName = modeName;
    } else if (mode == 3) {
        modeName = @"Tinted";
        themeName = @"Light";
    }

    self.statusLabel.text = enabled
        ? [NSString stringWithFormat:@"%@ • %.2f • %.0fpt", modeName, (double)alphaVal, (double)cornerRadius]
        : @"Đang tắt HomeGlass9";

    self.stageView.alpha = enabled ? 1.0 : 0.55;

    NSArray<NSString *> *iconNames = @[@"safari", @"messages", @"mail", @"settings", @"photos", @"music"];
    for (NSUInteger i = 0; i < self.iconViews.count && i < iconNames.count; i++) {
        UIImage *img = nil;
        if (mode == 3) {
            img = [self loadCachedTintedIconNamed:iconNames[i] tintColor:tintColor hexKey:hexKey];
        } else {
            img = [self loadCachedSampleIconNamed:iconNames[i] theme:themeName];
        }
        if (self.iconViews[i].image != img) {
            self.iconViews[i].image = img;
        }
    }
}

@end
