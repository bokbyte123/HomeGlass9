// M26IconStyle.h - HomeGlass9
// Bo icon gốc theo "kiểu iOS 26" bằng Core Graphics thuần (iOS 9, armv7, không cần theme engine).
// LƯU Ý: chưa được biên dịch/thử trên máy; build qua GitHub Actions rồi sửa lỗi nếu có.

#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, M26IconStyleMode) {
    M26IconStyleModeDefault = 0,
    M26IconStyleModeDark    = 1,
    M26IconStyleModeClear   = 2,
    M26IconStyleModeTinted  = 3
};

@interface M26IconStyle : NSObject

// Vẽ icon kiểu iOS 26 từ ảnh gốc. Giữ NGUYÊN kích thước (point) và scale của ảnh gốc.
// Không thêm viền trống/bóng ngoài, vì SpringBoard sẽ cắt theo mặt nạ icon.
+ (UIImage *)styledIconFromImage:(UIImage *)source
                            mode:(M26IconStyleMode)mode
                       tintColor:(UIColor *)tint;

// Tạo icon ở luồng nền (hàng đợi tuần tự, ưu tiên thấp), có cache PNG trên đĩa.
// completion chạy trên main thread; img có thể nil nếu lỗi. Mỗi icon chỉ vẽ một lần.
// tintKey: chuỗi định danh màu (ví dụ "007AFF") để tách cache theo màu Tinted.
+ (void)requestIconForBundleID:(NSString *)bundleID
                        source:(UIImage *)source
                          mode:(M26IconStyleMode)mode
                     tintColor:(UIColor *)tint
                       tintKey:(NSString *)tintKey
                    completion:(void (^)(UIImage *img))completion;

// Xóa toàn bộ cache icon đã tạo.
+ (void)clearCache;

// Dọn rác: xóa icon đã tạo của app không còn cài (và thư mục phiên bản thuật toán cũ).
// ids = tập bundle ID các app đang cài. Nếu ids rỗng thì KHÔNG làm gì (tránh xóa nhầm toàn bộ
// khi lấy danh sách app thất bại). Chạy ở luồng nền, chỉ so tên file, không vẽ lại gì.
+ (void)pruneCacheKeepingBundleIDs:(NSSet *)ids;

@end
