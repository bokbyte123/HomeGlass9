#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "tweak/M26Logger.h"
#import "tweak/M26Preferences.h"
#import "tweak/M26BlurHelper.h"
#import "tweak/M26IconManager.h"

// ============================================================================
// Private iOS 9 SpringBoard interfaces
// NOTE: Every private class/selector/ivar below MUST be verified on the target
// iOS 9 device via class-dump before relying on it in production.
// ============================================================================

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
@interface SBDockView : UIView
- (void)layoutSubviews;
@end

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
@interface SBFolderBackgroundView : UIView
- (void)layoutSubviews;
@end

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
@interface SBFolderIconBackgroundView : UIView
- (void)layoutSubviews;
@end

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
@interface SBIcon : NSObject
- (NSString *)applicationBundleID;
- (NSString *)nodeIdentifier;
@end

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
@interface SBIconImageView : UIView
- (SBIcon *)icon;
- (UIImage *)contentsImage;
- (void)updateImageAnimated:(BOOL)animated;
@end

// ============================================================================
// Weak registries so Darwin notification preference changes refresh live views
// ============================================================================

static NSHashTable *M26ActiveDockViews(void) {
    static NSHashTable *table = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static NSHashTable *M26ActiveFolderBgViews(void) {
    static NSHashTable *table = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static NSHashTable *M26ActiveFolderIconBgViews(void) {
    static NSHashTable *table = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static NSHashTable *M26ActiveIconImageViews(void) {
    static NSHashTable *table = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static const void *kM26BlurContainerAssocKey = &kM26BlurContainerAssocKey;

static void M26SafeSetHiddenForStockSubview(UIView *hostView, NSString *ivarName, BOOL hidden) {
    if (!hostView || !ivarName) return;
    @try {
        id stockBg = [hostView valueForKey:ivarName];
        if ([stockBg isKindOfClass:[UIView class]]) {
            ((UIView *)stockBg).hidden = hidden;
        }
    } @catch (NSException *exception) {
        // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: ivar name may differ across iOS 9.0-9.3.6
    }
}

static void M26ApplyBlurToHostView(UIView *hostView,
                                   CGRect targetBounds,
                                   CGFloat cornerRadius,
                                   NSString *stockIvarName) {
    M26Preferences *prefs = [M26Preferences sharedPreferences];
    M26BlurContainerView *container = objc_getAssociatedObject(hostView, kM26BlurContainerAssocKey);

    if (!prefs.enabled) {
        if (container) {
            container.hidden = YES;
        }
        M26SafeSetHiddenForStockSubview(hostView, stockIvarName, NO);
        return;
    }

    M26SafeSetHiddenForStockSubview(hostView, stockIvarName, YES);

    if (!container) {
        container = [[M26BlurContainerView alloc] initWithFrame:targetBounds];
        [hostView insertSubview:container atIndex:0];
        objc_setAssociatedObject(hostView, kM26BlurContainerAssocKey, container, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    container.hidden = NO;
    [container applyPreferences:prefs
                         bounds:targetBounds
                   cornerRadius:cornerRadius
                     enableGlow:YES];
}

// ============================================================================
// Hook Group 1: Dock Background (SBDockView)
// ============================================================================
%group M26DockHooks

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
%hook SBDockView

- (void)layoutSubviews {
    %orig;
    [M26ActiveDockViews() addObject:self];

    CGRect bounds = self.bounds;
    if (CGRectIsEmpty(bounds)) {
        return;
    }

    M26Preferences *prefs = [M26Preferences sharedPreferences];
    CGFloat horizontalInset = 12.0;
    CGFloat verticalInset = 8.0;
    CGRect pillBounds = CGRectInset(bounds, horizontalInset, verticalInset);
    if (pillBounds.size.width <= 0 || pillBounds.size.height <= 0) {
        pillBounds = bounds;
    }

    // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: "_backgroundView" on SBDockView
    M26ApplyBlurToHostView(self, pillBounds, prefs.cornerRadius, @"_backgroundView");
}

%end

%end // M26DockHooks

// ============================================================================
// Hook Group 2: Open Folder Background (SBFolderBackgroundView)
// ============================================================================
%group M26FolderBgHooks

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
%hook SBFolderBackgroundView

- (void)layoutSubviews {
    %orig;
    [M26ActiveFolderBgViews() addObject:self];

    CGRect bounds = self.bounds;
    if (CGRectIsEmpty(bounds)) {
        return;
    }

    M26Preferences *prefs = [M26Preferences sharedPreferences];
    // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: "_blurView" / "_wallpaperEffectView" on SBFolderBackgroundView
    M26ApplyBlurToHostView(self, bounds, prefs.cornerRadius, @"_blurView");
}

%end

%end // M26FolderBgHooks

// ============================================================================
// Hook Group 3: Folder Icon Miniature Background (SBFolderIconBackgroundView)
// Uses lightweight translucent UIView instead of UIVisualEffectView to preserve
// 512MB RAM & 60fps when many folders appear on SpringBoard.
// ============================================================================
%group M26FolderIconBgHooks

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
%hook SBFolderIconBackgroundView

- (void)layoutSubviews {
    %orig;
    [M26ActiveFolderIconBgViews() addObject:self];

    M26Preferences *prefs = [M26Preferences sharedPreferences];
    if (!prefs.enabled) {
        self.layer.borderWidth = 0.0;
        return;
    }

    CGFloat minSide = MIN(self.bounds.size.width, self.bounds.size.height);
    CGFloat clampedRadius = MIN(prefs.cornerRadius, minSide * 0.35);
    self.layer.cornerRadius = clampedRadius;
    self.clipsToBounds = YES;

    switch (prefs.mode) {
        case M26AppearanceModeDark:
            self.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.65 * prefs.backgroundAlpha];
            self.layer.borderWidth = 0.5;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
            break;
        case M26AppearanceModeClear:
            self.backgroundColor = (prefs.clearVariant == M26ClearVariantDark)
                ? [UIColor colorWithWhite:0.05 alpha:0.22 * prefs.backgroundAlpha]
                : [UIColor colorWithWhite:1.0 alpha:0.22 * prefs.backgroundAlpha];
            self.layer.borderWidth = 0.75;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.30].CGColor;
            break;
        case M26AppearanceModeTinted:
            self.backgroundColor = [prefs.resolvedTintColor colorWithAlphaComponent:0.45 * prefs.backgroundAlpha];
            self.layer.borderWidth = 0.5;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.28].CGColor;
            break;
        case M26AppearanceModeDefault:
        default:
            self.backgroundColor = [UIColor colorWithWhite:0.95 alpha:0.55 * prefs.backgroundAlpha];
            self.layer.borderWidth = 0.5;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.35].CGColor;
            break;
    }
}

%end

%end // M26FolderIconBgHooks

// ============================================================================
// Hook Group 4: App Icon Replacement (SBIconImageView)
// ============================================================================
%group M26IconImageHooks

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
%hook SBIconImageView

- (UIImage *)contentsImage {
    [M26ActiveIconImageViews() addObject:self];

    M26Preferences *prefs = [M26Preferences sharedPreferences];
    if (!prefs.enabled || !prefs.enableIconTheming) {
        return %orig;
    }

    if ([self respondsToSelector:@selector(icon)]) {
        SBIcon *icon = [self icon];
        NSString *bundleID = nil;

        // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: verify applicationBundleID vs nodeIdentifier on SBIcon/SBApplicationIcon
        if (icon && [icon respondsToSelector:@selector(applicationBundleID)]) {
            bundleID = [icon applicationBundleID];
        } else if (icon && [icon respondsToSelector:@selector(nodeIdentifier)]) {
            bundleID = [icon nodeIdentifier];
        }

        if (bundleID.length > 0) {
            UIImage *themed = [[M26IconManager sharedManager] themedIconForBundleIdentifier:bundleID];
            if (themed) {
                return themed;
            }
        }
    }

    return %orig;
}

%end

%end // M26IconImageHooks

// ============================================================================
// Live Refresh Helper (called when PreferenceLoader posts Darwin notification)
// ============================================================================
static void M26RefreshAllSpringBoardViews(void) {
    for (UIView *dock in [M26ActiveDockViews() allObjects]) {
        [dock setNeedsLayout];
    }
    for (UIView *folderBg in [M26ActiveFolderBgViews() allObjects]) {
        [folderBg setNeedsLayout];
    }
    for (UIView *folderIconBg in [M26ActiveFolderIconBgViews() allObjects]) {
        [folderIconBg setNeedsLayout];
    }
    for (SBIconImageView *iconView in [M26ActiveIconImageViews() allObjects]) {
        // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: updateImageAnimated:
        if ([iconView respondsToSelector:@selector(updateImageAnimated:)]) {
            [iconView updateImageAnimated:NO];
        }
    }
}

// ============================================================================
// Constructor: Verify iOS 9 SpringBoard classes & selectors before hooking
// ============================================================================
static BOOL M26VerifyAndInitHookGroup(NSString *className, SEL requiredSelector, const char *groupName) {
    Class cls = NSClassFromString(className);
    if (!cls) {
        M26LogWarn(@"[HOOK SKIPPED] Class %@ not found (CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9)", className);
        return NO;
    }
    if (requiredSelector && ![cls instancesRespondToSelector:requiredSelector]) {
        M26LogWarn(@"[HOOK SKIPPED] %@ does not respond to %@ (CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9)",
                   className,
                   NSStringFromSelector(requiredSelector));
        return NO;
    }
    M26Log(@"[HOOK OK] %@.%@ verified (%s)", className, NSStringFromSelector(requiredSelector), groupName);
    return YES;
}

%ctor {
    @autoreleasepool {
        M26LogSync(@"HomeGlass9 loaded (v0.1.0, iOS %@)", [[UIDevice currentDevice] systemVersion]);

        // Load preferences and prime Darwin notification listener
        [M26Preferences sharedPreferences];

        [[NSNotificationCenter defaultCenter] addObserverForName:kM26PrefsDidReloadLocalNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *note) {
            M26RefreshAllSpringBoardViews();
        }];

        if (M26VerifyAndInitHookGroup(@"SBDockView", @selector(layoutSubviews), "M26DockHooks")) {
            %init(M26DockHooks);
        }

        if (M26VerifyAndInitHookGroup(@"SBFolderBackgroundView", @selector(layoutSubviews), "M26FolderBgHooks")) {
            %init(M26FolderBgHooks);
        }

        if (M26VerifyAndInitHookGroup(@"SBFolderIconBackgroundView", @selector(layoutSubviews), "M26FolderIconBgHooks")) {
            %init(M26FolderIconBgHooks);
        }

        if (M26VerifyAndInitHookGroup(@"SBIconImageView", @selector(contentsImage), "M26IconImageHooks")) {
            %init(M26IconImageHooks);
        }
    }
}
