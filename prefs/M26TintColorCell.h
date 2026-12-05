#import "M26AvailabilityCompat.h"
#import <Preferences/PSTableCell.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const kM26ResolvedTintColorPropertyKey;

@interface M26TintColorCell : PSTableCell

- (void)updateSwatchColor:(UIColor *)color;

@end

NS_ASSUME_NONNULL_END
