#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const kM26PrefsDomain;
FOUNDATION_EXPORT NSString *const kM26PrefsFilePath;
FOUNDATION_EXPORT NSString *const kM26PrefsReloadNotification;
FOUNDATION_EXPORT NSString *const kM26ClearIconCacheNotification;
FOUNDATION_EXPORT NSString *const kM26PrefsDidReloadLocalNotification;

typedef NS_ENUM(NSInteger, M26AppearanceMode) {
    M26AppearanceModeDefault = 0, // UIBlurEffectStyleLight
    M26AppearanceModeDark    = 1, // UIBlurEffectStyleDark
    M26AppearanceModeClear   = 2, // Near-transparent, minimal/no blur
    M26AppearanceModeTinted  = 3  // Colored overlay over blur
};

typedef NS_ENUM(NSInteger, M26ClearVariant) {
    M26ClearVariantLight = 0, // ClearLight theme folder
    M26ClearVariantDark  = 1  // ClearDark theme folder
};

@interface M26Preferences : NSObject

@property (nonatomic, assign, readonly) BOOL enabled;
@property (nonatomic, assign, readonly) M26AppearanceMode mode;
@property (nonatomic, assign, readonly) M26ClearVariant clearVariant;
@property (nonatomic, assign, readonly) CGFloat backgroundAlpha;
@property (nonatomic, assign, readonly) CGFloat cornerRadius;
@property (nonatomic, assign, readonly) CGFloat dockLift;
@property (nonatomic, assign, readonly) BOOL hideDockLabels;
@property (nonatomic, copy, readonly) NSString *tintPreset;
@property (nonatomic, copy, readonly) NSString *customTintHex;
@property (nonatomic, strong, readonly) UIColor *resolvedTintColor;
@property (nonatomic, assign, readonly) BOOL enableIconTheming;
@property (nonatomic, copy, readonly) NSString *iconPackName;
@property (nonatomic, assign, readonly) NSUInteger generation;

+ (instancetype)sharedPreferences;
- (void)reload;
- (NSString *)themeFolderName;

@end

NS_ASSUME_NONNULL_END
