#import <UIKit/UIKit.h>
#import "M26Preferences.h"

NS_ASSUME_NONNULL_BEGIN

// Container wrapping at most one cached UIVisualEffectView + tint overlay.
// Alpha animations/updates are applied to the container or overlay, never directly
// on UIVisualEffectView (critical for iOS 9 CoreAnimation + 512MB RAM).
@interface M26BlurContainerView : UIView

@property (nonatomic, strong, readonly, nullable) UIVisualEffectView *blurView;
@property (nonatomic, strong, readonly) UIView *tintOverlayView;
@property (nonatomic, assign, readonly) M26AppearanceMode appliedMode;
@property (nonatomic, assign, readonly) NSUInteger appliedGeneration;

- (void)applyPreferences:(M26Preferences *)prefs
                  bounds:(CGRect)bounds
            cornerRadius:(CGFloat)cornerRadius
              enableGlow:(BOOL)enableGlow;

@end

NS_ASSUME_NONNULL_END
