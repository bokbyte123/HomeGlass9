#import "M26Preferences.h"
#import "M26Logger.h"

NSString *const kM26PrefsDomain = @"com.homeglass9.prefs";
NSString *const kM26PrefsFilePath = @"/var/mobile/Library/Preferences/com.homeglass9.prefs.plist";
NSString *const kM26PrefsReloadNotification = @"com.homeglass9.prefs/ReloadPrefs";
NSString *const kM26ClearIconCacheNotification = @"com.homeglass9.prefs/ClearIconCache";
NSString *const kM26PrefsDidReloadLocalNotification = @"M26PreferencesDidReloadLocalNotification";

@interface M26Preferences ()
@property (nonatomic, assign, readwrite) BOOL enabled;
@property (nonatomic, assign, readwrite) M26AppearanceMode mode;
@property (nonatomic, assign, readwrite) M26ClearVariant clearVariant;
@property (nonatomic, assign, readwrite) CGFloat backgroundAlpha;
@property (nonatomic, assign, readwrite) CGFloat cornerRadius;
@property (nonatomic, assign, readwrite) CGFloat dockLift;
@property (nonatomic, assign, readwrite) BOOL hideDockLabels;
@property (nonatomic, copy, readwrite) NSString *tintPreset;
@property (nonatomic, copy, readwrite) NSString *customTintHex;
@property (nonatomic, strong, readwrite) UIColor *resolvedTintColor;
@property (nonatomic, assign, readwrite) BOOL enableIconTheming;
@property (nonatomic, copy, readwrite) NSString *iconPackName;
@property (nonatomic, assign, readwrite) NSUInteger generation;
@end

static void M26DarwinReloadCallback(CFNotificationCenterRef center,
                                    void *observer,
                                    CFStringRef name,
                                    const void *object,
                                    CFDictionaryRef userInfo) {
    M26Preferences *prefs = (__bridge M26Preferences *)observer;
    dispatch_async(dispatch_get_main_queue(), ^{
        [prefs reload];
        [[NSNotificationCenter defaultCenter] postNotificationName:kM26PrefsDidReloadLocalNotification
                                                            object:prefs];
    });
}

@implementation M26Preferences

+ (instancetype)sharedPreferences {
    static M26Preferences *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[self alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _generation = 0;
        [self reload];
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                        (__bridge const void *)self,
                                        M26DarwinReloadCallback,
                                        (__bridge CFStringRef)kM26PrefsReloadNotification,
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleMemoryWarning:)
                                                     name:UIApplicationDidReceiveMemoryWarningNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    CFNotificationCenterRemoveObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                       (__bridge const void *)self,
                                       (__bridge CFStringRef)kM26PrefsReloadNotification,
                                       NULL);
}

- (void)handleMemoryWarning:(NSNotification *)note {
    if (!self.enabled || self.mode == M26AppearanceModeDefault) {
        return;
    }

    M26LogWarn(@"Memory warning received in mode %ld; clearing RAM caches and switching to Default for current session", (long)self.mode);
    self.mode = M26AppearanceModeDefault;
    self.generation += 1;

    dispatch_block_t notifyBlock = ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:kM26PrefsDidReloadLocalNotification
                                                            object:self];
    };
    if ([NSThread isMainThread]) {
        notifyBlock();
    } else {
        dispatch_async(dispatch_get_main_queue(), notifyBlock);
    }
}

- (NSDictionary *)loadPreferenceDictionary {
    CFStringRef domain = (__bridge CFStringRef)kM26PrefsDomain;
    CFPreferencesAppSynchronize(domain);

    CFArrayRef keyList = CFPreferencesCopyKeyList(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    NSDictionary *cfDict = nil;
    if (keyList) {
        CFDictionaryRef copied = CFPreferencesCopyMultiple(keyList, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
        if (copied) {
            cfDict = CFBridgingRelease(copied);
        }
        CFRelease(keyList);
    }

    if (cfDict.count > 0) {
        return cfDict;
    }

    // Fallback: direct plist read for iOS 9 if cfprefsd cache has not flushed yet
    NSDictionary *fileDict = [NSDictionary dictionaryWithContentsOfFile:kM26PrefsFilePath];
    return fileDict ?: @{};
}

- (UIColor *)colorFromHexString:(NSString *)hexString {
    if (![hexString isKindOfClass:[NSString class]] || hexString.length == 0) {
        return [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    }

    NSString *cleaned = [[hexString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if ([cleaned hasPrefix:@"#"]) {
        cleaned = [cleaned substringFromIndex:1];
    }
    if (cleaned.length != 6) {
        return [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    }

    unsigned int rgbValue = 0;
    NSScanner *scanner = [NSScanner scannerWithString:cleaned];
    if (![scanner scanHexInt:&rgbValue]) {
        return [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    }

    CGFloat r = ((rgbValue >> 16) & 0xFF) / 255.0;
    CGFloat g = ((rgbValue >> 8) & 0xFF) / 255.0;
    CGFloat b = (rgbValue & 0xFF) / 255.0;
    return [UIColor colorWithRed:r green:g blue:b alpha:1.0];
}

- (void)reload {
    CFAbsoluteTime t0 = M26TimerStart();
    NSDictionary *dict = [self loadPreferenceDictionary];

    id enabledVal = dict[@"enabled"];
    self.enabled = enabledVal ? [enabledVal boolValue] : YES;

    NSInteger rawMode = dict[@"mode"] ? [dict[@"mode"] integerValue] : M26AppearanceModeDefault;
    if (rawMode < M26AppearanceModeDefault || rawMode > M26AppearanceModeTinted) {
        rawMode = M26AppearanceModeDefault;
    }
    self.mode = (M26AppearanceMode)rawMode;

    NSInteger rawClear = dict[@"clearVariant"] ? [dict[@"clearVariant"] integerValue] : M26ClearVariantLight;
    self.clearVariant = (rawClear == M26ClearVariantDark) ? M26ClearVariantDark : M26ClearVariantLight;

    CGFloat alphaVal = dict[@"backgroundAlpha"] ? [dict[@"backgroundAlpha"] doubleValue] : 0.85;
    if (alphaVal < 0.05) alphaVal = 0.05;
    if (alphaVal > 1.0) alphaVal = 1.0;
    self.backgroundAlpha = alphaVal;

    CGFloat radiusVal = dict[@"cornerRadius"] ? [dict[@"cornerRadius"] doubleValue] : 20.0;
    if (radiusVal < 0.0) radiusVal = 0.0;
    if (radiusVal > 36.0) radiusVal = 36.0;
    self.cornerRadius = radiusVal;

    CGFloat liftVal = dict[@"dockLift"] ? [dict[@"dockLift"] doubleValue] : 0.0;
    if (liftVal < 0.0) liftVal = 0.0;
    if (liftVal > 30.0) liftVal = 30.0;
    self.dockLift = liftVal;

    id hideLabelsVal = dict[@"hideDockLabels"];
    self.hideDockLabels = hideLabelsVal ? [hideLabelsVal boolValue] : NO;

    NSString *preset = [dict[@"tintPreset"] isKindOfClass:[NSString class]] ? dict[@"tintPreset"] : @"#007AFF";
    self.tintPreset = preset;

    NSString *customHex = [dict[@"customTintHex"] isKindOfClass:[NSString class]] ? dict[@"customTintHex"] : @"#007AFF";
    self.customTintHex = customHex;

    NSString *effectiveHex = [preset isEqualToString:@"custom"] ? customHex : preset;
    self.resolvedTintColor = [self colorFromHexString:effectiveHex];

    id iconThemingVal = dict[@"enableIconTheming"];
    self.enableIconTheming = iconThemingVal ? [iconThemingVal boolValue] : YES;

    NSString *packName = [dict[@"iconPackName"] isKindOfClass:[NSString class]] ? dict[@"iconPackName"] : @"SolidGlass";
    packName = [packName stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    // Sanitize path traversal characters
    packName = [packName stringByReplacingOccurrencesOfString:@"/" withString:@""];
    packName = [packName stringByReplacingOccurrencesOfString:@".." withString:@""];
    self.iconPackName = packName.length > 0 ? packName : @"SolidGlass";

    self.generation += 1;

    M26Log(@"Preferences reloaded (gen=%lu, enabled=%d, mode=%ld, alpha=%.2f, radius=%.1f, dockLift=%.1f, hideDockLabels=%d, icons=%d, pack=%@)",
           (unsigned long)self.generation,
           self.enabled,
           (long)self.mode,
           (double)self.backgroundAlpha,
           (double)self.cornerRadius,
           (double)self.dockLift,
           self.hideDockLabels,
           self.enableIconTheming,
           self.iconPackName);
    M26LogPerf(@"M26Preferences.reload", t0);
}

- (NSString *)themeFolderName {
    switch (self.mode) {
        case M26AppearanceModeDark:
            return @"Dark";
        case M26AppearanceModeClear:
            return (self.clearVariant == M26ClearVariantDark) ? @"ClearDark" : @"ClearLight";
        case M26AppearanceModeTinted:
            return @"Light";
        case M26AppearanceModeDefault:
        default:
            return @"Light";
    }
}

@end
