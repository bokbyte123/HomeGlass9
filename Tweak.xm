#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "tweak/M26Logger.h"
#import "tweak/M26Preferences.h"
#import "tweak/M26BlurHelper.h"
#import "tweak/M26IconManager.h"
#import "tweak/M26IconStyle.h"

#define HG9_STR_HELPER(x) #x
#define HG9_STR(x) HG9_STR_HELPER(x)
#ifndef HG9_BUILD
#define HG9_BUILD local
#endif

static NSString *M26BuildStampString(void) {
    return [NSString stringWithFormat:@"v0.1.0 • build #%s (%s %s)",
            HG9_STR(HG9_BUILD), __DATE__, __TIME__];
}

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
@interface SBRootFolderView : UIView
- (void)layoutSubviews;
- (UIView *)dockView;
- (UIView *)pageControl;
@end

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
@interface SBRootIconListView : UIView
- (CGFloat)bottomIconInset;
- (void)setIconsNeedLayout;
- (void)layoutIconsNow;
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

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
@interface SBIconView : UIView
- (void)layoutSubviews;
- (void)didMoveToSuperview;
- (void)setLabelHidden:(BOOL)hidden;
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

static NSHashTable *M26ActiveRootFolderViews(void) {
    static NSHashTable *table = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static NSHashTable *M26ActiveRootIconListViews(void) {
    static NSHashTable *table = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static NSHashTable *M26ActiveIconViews(void) {
    static NSHashTable *table = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        table = [NSHashTable weakObjectsHashTable];
    });
    return table;
}

static const void *kM26BlurContainerAssocKey = &kM26BlurContainerAssocKey;
static const void *kM26LastFolderBoundsAssocKey = &kM26LastFolderBoundsAssocKey;
static const void *kM26BasePageControlYAssocKey = &kM26BasePageControlYAssocKey;
static const void *kM26LastSetPageControlYAssocKey = &kM26LastSetPageControlYAssocKey;

static UIView *M26SafeKVCView(id target, NSString *ivarName) {
    if (!target || !ivarName) return nil;
    @try {
        id value = [target valueForKey:ivarName];
        if ([value isKindOfClass:[UIView class]]) {
            return (UIView *)value;
        }
    } @catch (NSException *exception) {
        // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: ivar name may differ across iOS 9.0-9.3.6
    }
    return nil;
}

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: SBDockIconListView / SBDockView superview check
static BOOL M26IsViewInsideDock(UIView *view) {
    if (!view) return NO;
    Class dockIconListClass = NSClassFromString(@"SBDockIconListView");
    Class dockViewClass = NSClassFromString(@"SBDockView");
    UIView *cursor = view.superview;
    while (cursor) {
        if ((dockIconListClass && [cursor isKindOfClass:dockIconListClass]) ||
            (dockViewClass && [cursor isKindOfClass:dockViewClass])) {
            return YES;
        }
        cursor = cursor.superview;
    }
    return NO;
}

static void M26SafeSetHiddenForStockSubview(UIView *hostView, NSString *ivarName, BOOL hidden) {
    UIView *stockBg = M26SafeKVCView(hostView, ivarName);
    if (stockBg) {
        stockBg.hidden = hidden;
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
// Hook Group 5: Dock Lift (SBRootFolderView + SBRootIconListView)
// ============================================================================
%group M26RootFolderHooks

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
%hook SBRootFolderView

- (void)layoutSubviews {
    %orig;
    [M26ActiveRootFolderViews() addObject:self];

    CGFloat folderH = self.bounds.size.height;
    if (folderH <= 0.0) {
        return;
    }

    M26Preferences *prefs = [M26Preferences sharedPreferences];
    CGFloat lift = prefs.enabled ? prefs.dockLift : 0.0;

    // 1) Tìm SBDockView an toàn (selector -> KVC -> subviews)
    UIView *dockView = nil;
    if ([self respondsToSelector:@selector(dockView)]) {
        id candidate = [self dockView];
        if ([candidate isKindOfClass:[UIView class]]) {
            dockView = (UIView *)candidate;
        }
    }
    if (!dockView) {
        dockView = M26SafeKVCView(self, @"_dockView");
    }
    if (!dockView) {
        Class dockClass = NSClassFromString(@"SBDockView");
        if (dockClass) {
            for (UIView *sub in self.subviews) {
                if ([sub isKindOfClass:dockClass]) {
                    dockView = sub;
                    break;
                }
            }
        }
    }

    if (dockView && CGAffineTransformIsIdentity(dockView.transform)) {
        CGRect df = dockView.frame;
        if (df.size.height > 0.0) {
            CGFloat normalDockY = folderH - df.size.height;
            CGFloat targetDockY = normalDockY - lift;
            if (fabs(df.origin.y - targetDockY) > 0.25) {
                df.origin.y = targetDockY;
                dockView.frame = df;
            }
        }
    }

    // 2) Tìm SBIconListPageControl an toàn để nâng theo Dock (không bị Dock đè lên chấm trang)
    UIView *pageControl = nil;
    if ([self respondsToSelector:@selector(pageControl)]) {
        id candidate = [self pageControl];
        if ([candidate isKindOfClass:[UIView class]]) {
            pageControl = (UIView *)candidate;
        }
    }
    if (!pageControl) {
        pageControl = M26SafeKVCView(self, @"_pageControl");
    }
    if (!pageControl) {
        Class pcClass = NSClassFromString(@"SBIconListPageControl");
        for (UIView *sub in self.subviews) {
            if ((pcClass && [sub isKindOfClass:pcClass]) || [sub isKindOfClass:[UIPageControl class]]) {
                pageControl = sub;
                break;
            }
        }
    }

    NSValue *lastSizeVal = objc_getAssociatedObject(self, kM26LastFolderBoundsAssocKey);
    CGSize lastSize = lastSizeVal ? [lastSizeVal CGSizeValue] : CGSizeZero;
    BOOL sizeChanged = !CGSizeEqualToSize(lastSize, self.bounds.size);
    if (sizeChanged) {
        objc_setAssociatedObject(self, kM26LastFolderBoundsAssocKey, [NSValue valueWithCGSize:self.bounds.size], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (pageControl) {
            objc_setAssociatedObject(pageControl, kM26BasePageControlYAssocKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(pageControl, kM26LastSetPageControlYAssocKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }

    if (pageControl && CGAffineTransformIsIdentity(pageControl.transform)) {
        CGRect pf = pageControl.frame;
        NSNumber *baseYNum = objc_getAssociatedObject(pageControl, kM26BasePageControlYAssocKey);
        NSNumber *lastSetYNum = objc_getAssociatedObject(pageControl, kM26LastSetPageControlYAssocKey);
        if (!baseYNum || !lastSetYNum || fabs(pf.origin.y - [lastSetYNum doubleValue]) > 0.5) {
            baseYNum = @(pf.origin.y);
            objc_setAssociatedObject(pageControl, kM26BasePageControlYAssocKey, baseYNum, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }

        CGFloat targetPY = [baseYNum doubleValue] - lift;
        if (fabs(pf.origin.y - targetPY) > 0.25) {
            pf.origin.y = targetPY;
            pageControl.frame = pf;
        }
        objc_setAssociatedObject(pageControl, kM26LastSetPageControlYAssocKey, @(pf.origin.y), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

%end

%end // M26RootFolderHooks

%group M26RootIconListHooks

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
%hook SBRootIconListView

- (CGFloat)bottomIconInset {
    [M26ActiveRootIconListViews() addObject:self];
    CGFloat baseInset = %orig;
    M26Preferences *prefs = [M26Preferences sharedPreferences];
    if (!prefs.enabled || prefs.dockLift <= 0.0) {
        return baseInset;
    }
    return baseInset + prefs.dockLift;
}

%end

%end // M26RootIconListHooks

// ============================================================================
// Hook Group 6: Hide App Labels ONLY inside Dock + Center Dock Icons (SBIconView)
// ============================================================================
static void M26ApplyDockIconLabelAndCentering(SBIconView *iconView) {
    if (!iconView) return;

    M26Preferences *prefs = [M26Preferences sharedPreferences];
    BOOL inDock = M26IsViewInsideDock(iconView);
    BOOL shouldHide = (prefs.enabled && prefs.hideDockLabels && inDock);

    // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: _labelView trên SBIconView
    UIView *labelView = M26SafeKVCView(iconView, @"_labelView");
    if (labelView) {
        labelView.hidden = shouldHide;
    }

    if (shouldHide) {
        // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: _iconImageView, _accessoryView, _closeBox trên SBIconView
        UIView *iconImgView = M26SafeKVCView(iconView, @"_iconImageView");
        if (!iconImgView) {
            Class iconImgClass = NSClassFromString(@"SBIconImageView");
            if (iconImgClass) {
                for (UIView *sub in iconView.subviews) {
                    if ([sub isKindOfClass:iconImgClass]) {
                        iconImgView = sub;
                        break;
                    }
                }
            }
        }

        if (iconImgView && iconView.bounds.size.height > iconImgView.frame.size.height) {
            CGFloat dy = floor(CGRectGetMidY(iconView.bounds) - CGRectGetMidY(iconImgView.frame));
            if (fabs(dy) > 0.5 && fabs(dy) < 28.0) {
                CGRect imgFrame = iconImgView.frame;
                imgFrame.origin.y += dy;
                iconImgView.frame = imgFrame;

                UIView *badgeView = M26SafeKVCView(iconView, @"_accessoryView");
                if (badgeView) {
                    CGRect bf = badgeView.frame;
                    bf.origin.y += dy;
                    badgeView.frame = bf;
                }

                UIView *closeBox = M26SafeKVCView(iconView, @"_closeBox");
                if (closeBox) {
                    CGRect cf = closeBox.frame;
                    cf.origin.y += dy;
                    closeBox.frame = cf;
                }
            }
        }
    }
}

%group M26IconViewHooks

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
%hook SBIconView

- (void)didMoveToSuperview {
    %orig;
    [M26ActiveIconViews() addObject:self];

    M26Preferences *prefs = [M26Preferences sharedPreferences];
    BOOL shouldHide = (prefs.enabled && prefs.hideDockLabels && M26IsViewInsideDock(self));
    if ([self respondsToSelector:@selector(setLabelHidden:)]) {
        [self setLabelHidden:shouldHide];
    }
    UIView *labelView = M26SafeKVCView(self, @"_labelView");
    if (labelView) {
        labelView.hidden = shouldHide;
    }
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    %orig;
    [M26ActiveIconViews() addObject:self];
    M26ApplyDockIconLabelAndCentering(self);
}

%end

%end // M26IconViewHooks

%group M26IconViewLabelMethodHooks

// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9
%hook SBIconView

- (void)setLabelHidden:(BOOL)hidden {
    M26Preferences *prefs = [M26Preferences sharedPreferences];
    if (prefs.enabled && prefs.hideDockLabels && M26IsViewInsideDock(self)) {
        %orig(YES);
        return;
    }
    %orig(hidden);
}

%end

%end // M26IconViewLabelMethodHooks

// ============================================================================
// Live Refresh Helper (called when PreferenceLoader posts Darwin notification)
// ============================================================================
static void M26RefreshAllSpringBoardViews(void) {
    M26Preferences *prefs = [M26Preferences sharedPreferences];

    for (UIView *dock in [M26ActiveDockViews() allObjects]) {
        [dock setNeedsLayout];
    }
    for (UIView *rootFolder in [M26ActiveRootFolderViews() allObjects]) {
        [rootFolder setNeedsLayout];
    }
    for (SBRootIconListView *listView in [M26ActiveRootIconListViews() allObjects]) {
        // CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9: setIconsNeedLayout / layoutIconsNow
        if ([listView respondsToSelector:@selector(setIconsNeedLayout)]) {
            [listView setIconsNeedLayout];
        }
        if ([listView respondsToSelector:@selector(layoutIconsNow)]) {
            [listView layoutIconsNow];
        }
        [listView setNeedsLayout];
    }
    for (UIView *folderBg in [M26ActiveFolderBgViews() allObjects]) {
        [folderBg setNeedsLayout];
    }
    for (UIView *folderIconBg in [M26ActiveFolderIconBgViews() allObjects]) {
        [folderIconBg setNeedsLayout];
    }
    for (SBIconView *iconView in [M26ActiveIconViews() allObjects]) {
        BOOL hide = (prefs.enabled && prefs.hideDockLabels && M26IsViewInsideDock(iconView));
        if ([iconView respondsToSelector:@selector(setLabelHidden:)]) {
            [iconView setLabelHidden:hide];
        }
        UIView *labelView = M26SafeKVCView(iconView, @"_labelView");
        if (labelView) {
            labelView.hidden = hide;
        }
        [iconView setNeedsLayout];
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
        M26LogSync(@"HomeGlass9 loaded (%@, iOS %@)",
                   M26BuildStampString(),
                   [[UIDevice currentDevice] systemVersion]);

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

        if (M26VerifyAndInitHookGroup(@"SBRootFolderView", @selector(layoutSubviews), "M26RootFolderHooks")) {
            %init(M26RootFolderHooks);
        }

        if (M26VerifyAndInitHookGroup(@"SBRootIconListView", @selector(bottomIconInset), "M26RootIconListHooks")) {
            %init(M26RootIconListHooks);
        }

        if (M26VerifyAndInitHookGroup(@"SBIconView", @selector(layoutSubviews), "M26IconViewHooks")) {
            %init(M26IconViewHooks);
        }

        if (M26VerifyAndInitHookGroup(@"SBIconView", @selector(setLabelHidden:), "M26IconViewLabelMethodHooks")) {
            %init(M26IconViewLabelMethodHooks);
        }

        M26ScheduleStartupCachePrune();
    }
}
