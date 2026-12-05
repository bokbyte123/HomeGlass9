#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const kM26IconPacksRootPath;

@interface M26IconManager : NSObject

+ (instancetype)sharedManager;

// Returns a downsampled (152px @2x / 76px @1x) themed icon for bundleID, or nil if
// the pack does not contain an entry for this bundleID (caller keeps stock icon).
- (nullable UIImage *)themedIconForBundleIdentifier:(NSString *)bundleID;

// Clears decoded image and negative-lookup caches (called on pref change or memory warning).
- (void)clearCache;

@end

NS_ASSUME_NONNULL_END
