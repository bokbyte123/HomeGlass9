#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "tweak/M26Logger.h"
#import "tweak/M26Preferences.h"
#import "tweak/M26BlurHelper.h"
#import "tweak/M26IconManager.h"
#import "tweak/M26IconStyle.h"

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

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: LSApplicationWorkspace / LSApplicationProxy & SBIconController / SBIconModel
@protocol M26LSApplicationWorkspaceCompat <NSObject>
+ (instancetype)defaultWorkspace;
- (NSArray *)allInstalledApplications;
@end

@protocol M26LSApplicationProxyCompat <NSObject>
- (NSString *)applicationIdentifier;
- (NSString *)bundleIdentifier;
@end

@protocol M26SBIconControllerCompat <NSObject>
+ (instancetype)sharedInstance;
- (id)model;
@end

@protocol M26SBIconModelCompat <NSObject>
- (NSSet *)leafIcons;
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
        BOOL isAppIcon = NO;

        // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: verify applicationBundleID vs nodeIdentifier on SBIcon/SBApplicationIcon
        if (icon && [icon respondsToSelector:@selector(applicationBundleID)]) {
            bundleID = [icon applicationBundleID];
            if (bundleID.length > 0) {
                isAppIcon = YES;
            }
        } else if (icon && [icon respondsToSelector:@selector(nodeIdentifier)]) {
            bundleID = [icon nodeIdentifier];
        }

        if (bundleID.length > 0) {
            M26IconManager *iconManager = [M26IconManager sharedManager];

            // (a) Ưu tiên icon trong icon pack (SolidGlass) theo theme nếu có; KHÔNG tự render.
            UIImage *themed = [iconManager themedIconForBundleIdentifier:bundleID];
            if (themed) {
                return themed;
            }

            // (b) Chỉ tự render ở chế độ Default cho icon app chưa có trong pack.
            // Dark / Clear / Tinted không tự render (chỉ dùng pack nếu có, ngược lại giữ icon gốc).
            if (isAppIcon && prefs.mode == M26AppearanceModeDefault) {
                UIImage *generated = [iconManager cachedGeneratedIconForBundleIdentifier:bundleID];
                if (generated) {
                    return generated;
                }

                UIImage *stockImage = %orig;
                if (!stockImage) {
                    return nil;
                }

                NSUInteger epoch = 0;
                if ([iconManager beginGeneratedIconRequestForBundleIdentifier:bundleID outEpoch:&epoch]) {
                    __weak SBIconImageView *weakSelf = self;
                    [M26IconStyle requestIconForBundleID:bundleID
                                                  source:stockImage
                                                    mode:M26IconStyleModeDefault
                                               tintColor:nil
                                                 tintKey:nil
                                              completion:^(UIImage *img) {
                        [iconManager finishGeneratedIconRequestForBundleIdentifier:bundleID
                                                                             image:img
                                                                             epoch:epoch];

                        M26Preferences *livePrefs = [M26Preferences sharedPreferences];
                        if (!img || !livePrefs.enabled || !livePrefs.enableIconTheming || livePrefs.mode != M26AppearanceModeDefault) {
                            return;
                        }

                        NSMutableSet *targets = [NSMutableSet set];
                        SBIconImageView *strongSelf = weakSelf;
                        if (strongSelf) {
                            [targets addObject:strongSelf];
                        }
                        for (SBIconImageView *activeView in [M26ActiveIconImageViews() allObjects]) {
                            [targets addObject:activeView];
                        }

                        for (SBIconImageView *iconView in targets) {
                            if (![iconView respondsToSelector:@selector(icon)]) continue;
                            SBIcon *viewIcon = [iconView icon];
                            if (!viewIcon || ![viewIcon respondsToSelector:@selector(applicationBundleID)]) continue;
                            NSString *viewBundleID = [viewIcon applicationBundleID];
                            if (![viewBundleID isEqualToString:bundleID]) continue;

                            // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: updateImageAnimated: trên SBIconImageView
                            // Khi gọi updateImageAnimated:NO, SpringBoard gọi lại contentsImage và nhận ngay ảnh từ generatedImageCache nên không lặp hook.
                            if ([iconView respondsToSelector:@selector(updateImageAnimated:)]) {
                                [iconView updateImageAnimated:NO];
                            }
                        }
                    }];
                }

                // Không chặn main thread trong lúc chờ luồng nền vẽ/đọc PNG
                return stockImage;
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

static void M26DarwinClearCacheCallback(CFNotificationCenterRef center,
                                        void *observer,
                                        CFStringRef name,
                                        const void *object,
                                        CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        M26Log(@"ClearIconCache notification received; flushing generated & RAM icon caches");
        [[M26IconManager sharedManager] clearCache];
        [M26IconStyle clearCache];
        M26RefreshAllSpringBoardViews();
    });
}

static NSSet *M26CollectInstalledBundleIDsForPrune(void) {
    NSMutableSet *bundleIDs = [NSMutableSet set];

    // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: LSApplicationWorkspace defaultWorkspace / allInstalledApplications
    Class workspaceClass = NSClassFromString(@"LSApplicationWorkspace");
    if (workspaceClass && [workspaceClass respondsToSelector:@selector(defaultWorkspace)]) {
        id<M26LSApplicationWorkspaceCompat> workspace = [(id)workspaceClass defaultWorkspace];
        if (workspace && [workspace respondsToSelector:@selector(allInstalledApplications)]) {
            NSArray *apps = [workspace allInstalledApplications];
            if ([apps isKindOfClass:[NSArray class]]) {
                for (id proxy in apps) {
                    NSString *bid = nil;
                    if ([proxy respondsToSelector:@selector(applicationIdentifier)]) {
                        bid = [(id<M26LSApplicationProxyCompat>)proxy applicationIdentifier];
                    } else if ([proxy respondsToSelector:@selector(bundleIdentifier)]) {
                        bid = [(id<M26LSApplicationProxyCompat>)proxy bundleIdentifier];
                    }
                    if ([bid isKindOfClass:[NSString class]] && bid.length > 0) {
                        [bundleIDs addObject:bid];
                    }
                }
            }
        }
    }

    // Fallback: CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: SBIconController sharedInstance -> model -> leafIcons
    if (bundleIDs.count == 0) {
        void (^collectFromIconModel)(void) = ^{
            Class iconControllerClass = NSClassFromString(@"SBIconController");
            if (iconControllerClass && [iconControllerClass respondsToSelector:@selector(sharedInstance)]) {
                id<M26SBIconControllerCompat> controller = [(id)iconControllerClass sharedInstance];
                if (controller && [controller respondsToSelector:@selector(model)]) {
                    id<M26SBIconModelCompat> model = [controller model];
                    if (model && [model respondsToSelector:@selector(leafIcons)]) {
                        id leaves = [model leafIcons];
                        if ([leaves conformsToProtocol:@protocol(NSFastEnumeration)]) {
                            for (id icon in leaves) {
                                if ([icon respondsToSelector:@selector(applicationBundleID)]) {
                                    NSString *bid = [icon applicationBundleID];
                                    if ([bid isKindOfClass:[NSString class]] && bid.length > 0) {
                                        [bundleIDs addObject:bid];
                                    }
                                }
                            }
                        }
                    }
                }
            }
        };

        if ([NSThread isMainThread]) {
            collectFromIconModel();
        } else {
            dispatch_sync(dispatch_get_main_queue(), collectFromIconModel);
        }
    }

    return bundleIDs;
}

static void M26ScheduleStartupCachePrune(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(30.0 * NSEC_PER_SEC)),
                   dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND, 0),
                   ^{
        @autoreleasepool {
            NSSet *installedIDs = M26CollectInstalledBundleIDsForPrune();
            if (installedIDs.count == 0) {
                M26LogWarn(@"Startup icon cache prune skipped: installed bundle ID list is empty or unavailable");
                return;
            }
            M26Log(@"Pruning generated icon cache against %lu installed bundle IDs", (unsigned long)installedIDs.count);
            [M26IconStyle pruneCacheKeepingBundleIDs:installedIDs];
        }
    });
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

        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                        NULL,
                                        M26DarwinClearCacheCallback,
                                        (__bridge CFStringRef)kM26ClearIconCacheNotification,
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);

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

        M26ScheduleStartupCachePrune();
    }
}
