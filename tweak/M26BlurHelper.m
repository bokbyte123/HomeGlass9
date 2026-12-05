#import "M26BlurHelper.h"

@interface M26BlurContainerView ()
@property (nonatomic, strong, readwrite, nullable) UIVisualEffectView *blurView;
@property (nonatomic, strong, readwrite) UIView *tintOverlayView;
@property (nonatomic, assign, readwrite) M26AppearanceMode appliedMode;
@property (nonatomic, assign, readwrite) NSUInteger appliedGeneration;
@property (nonatomic, assign) BOOL hasAppliedOnce;
@property (nonatomic, assign) UIBlurEffectStyle activeBlurStyle;
@property (nonatomic, assign) CGFloat lastCornerRadius;
@property (nonatomic, assign) CGRect lastBounds;
@end

@implementation M26BlurContainerView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.clipsToBounds = YES;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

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

    if (!CGRectEqualToRect(self.bounds, self.lastBounds)) {
        self.lastBounds = self.bounds;
        if (self.layer.shadowOpacity > 0.0f) {
            self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds
                                                               cornerRadius:self.layer.cornerRadius].CGPath;
        }
    }
}

- (void)ensureBlurViewForStyle:(UIBlurEffectStyle)style {
    if (self.blurView && self.activeBlurStyle == style) {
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
}

- (void)removeBlurViewIfNeeded {
    if (self.blurView) {
        [self.blurView removeFromSuperview];
        self.blurView = nil;
    }
}

- (void)applyPreferences:(M26Preferences *)prefs
                  bounds:(CGRect)bounds
            cornerRadius:(CGFloat)cornerRadius
              enableGlow:(BOOL)enableGlow {
    if (!CGRectEqualToRect(self.frame, bounds)) {
        self.frame = bounds;
    }

    BOOL needsVisualUpdate = (!self.hasAppliedOnce ||
                              self.appliedGeneration != prefs.generation ||
                              self.appliedMode != prefs.mode ||
                              fabs(self.lastCornerRadius - cornerRadius) > 0.1);
    if (!needsVisualUpdate) {
        return;
    }

    self.hasAppliedOnce = YES;
    self.appliedGeneration = prefs.generation;
    self.appliedMode = prefs.mode;
    self.lastCornerRadius = cornerRadius;

    self.layer.cornerRadius = cornerRadius;
    self.clipsToBounds = YES;

    switch (prefs.mode) {
        case M26AppearanceModeDark: {
            [self ensureBlurViewForStyle:UIBlurEffectStyleDark];
            self.alpha = prefs.backgroundAlpha;
            self.backgroundColor = [UIColor clearColor];
            self.tintOverlayView.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.18];
            self.layer.borderWidth = enableGlow ? 0.5 : 0.0;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.16].CGColor;
            break;
        }
        case M26AppearanceModeClear: {
            // Avoid live UIVisualEffectView in Clear mode to save RAM & GPU fill-rate on 512MB iPads
            [self removeBlurViewIfNeeded];
            self.alpha = 1.0;
            BOOL darkClear = (prefs.clearVariant == M26ClearVariantDark);
            CGFloat fillAlpha = MIN(0.28, MAX(0.06, prefs.backgroundAlpha * 0.22));
            self.backgroundColor = darkClear
                ? [UIColor colorWithWhite:0.05 alpha:fillAlpha]
                : [UIColor colorWithWhite:1.0 alpha:fillAlpha];
            self.tintOverlayView.backgroundColor = [UIColor clearColor];
            self.layer.borderWidth = enableGlow ? 0.75 : 0.0;
            self.layer.borderColor = darkClear
                ? [UIColor colorWithWhite:1.0 alpha:0.18].CGColor
                : [UIColor colorWithWhite:1.0 alpha:0.35].CGColor;
            break;
        }
        case M26AppearanceModeTinted: {
            [self ensureBlurViewForStyle:UIBlurEffectStyleLight];
            self.alpha = prefs.backgroundAlpha;
            self.backgroundColor = [UIColor clearColor];
            self.tintOverlayView.backgroundColor = [prefs.resolvedTintColor colorWithAlphaComponent:0.36];
            self.layer.borderWidth = enableGlow ? 0.75 : 0.0;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.28].CGColor;
            break;
        }
        case M26AppearanceModeDefault:
        default: {
            [self ensureBlurViewForStyle:UIBlurEffectStyleLight];
            self.alpha = prefs.backgroundAlpha;
            self.backgroundColor = [UIColor clearColor];
            self.tintOverlayView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
            self.layer.borderWidth = enableGlow ? 0.5 : 0.0;
            self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.32].CGColor;
            break;
        }
    }
}

@end
