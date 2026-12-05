#import "M26AvailabilityCompat.h"
#import <Preferences/PSTableCell.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const kM26PreviewStatePropertyKey;

@interface M26PreviewCell : PSTableCell

- (void)applyPreviewState:(NSDictionary *)state;

@end

NS_ASSUME_NONNULL_END
