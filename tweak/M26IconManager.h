#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const kM26IconPacksRootPath;

@interface M26IconManager : NSObject

+ (instancetype)sharedManager;

// Returns a downsampled (152px @2x / 76px @1x) themed icon for bundleID, or nil if
// the pack does not contain an entry for this bundleID.
- (nullable UIImage *)themedIconForBundleIdentifier:(NSString *)bundleID;

// RAM cache & deduplication helpers for Default-mode auto-rendered icons (M26IconStyle).
- (nullable UIImage *)cachedGeneratedIconForBundleIdentifier:(NSString *)bundleID;
- (BOOL)beginGeneratedIconRequestForBundleIdentifier:(NSString *)bundleID
                                            outEpoch:(nullable NSUInteger *)outEpoch;
- (void)finishGeneratedIconRequestForBundleIdentifier:(NSString *)bundleID
                                                image:(nullable UIImage *)image
                                                epoch:(NSUInteger)epoch;

// Clears decoded image, generated RAM cache, and negative-lookup caches.
- (void)clearCache;

@end

NS_ASSUME_NONNULL_END
