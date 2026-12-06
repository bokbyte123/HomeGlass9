// M26IconStyle.m - HomeGlass9
// Biên dịch với -fobjc-arc. Chỉ dùng API có từ iOS 9 trở xuống.
// Mọi kích thước tính theo TỈ LỆ, nên chạy đúng trên iPad @1x (76px) lẫn @2x (152px).

#import "M26IconStyle.h"
#import <CoreGraphics/CoreGraphics.h>

static NSString *const kM26StyleVersion  = @"v1";   // tăng khi đổi thuật toán để vô hiệu cache cũ
static NSString *const kM26GeneratedRoot = @"/var/mobile/Library/HomeGlass9/Generated";

#pragma mark - Hàm phụ

// Squircle (superellipse) lấy mẫu 120 điểm. n=2 là elip, n càng lớn càng vuông.
// n=5.0 gần dáng icon iOS 7 đến iOS 18. Dáng iOS 26 bo tròn hơn: đo từ mặt nạ alpha của bộ icon
// SolidGlass (77 icon 264px, lấy trung vị) cho n tốt nhất ~4.4 (sai số ~1.4px/264px, so với 3.6px khi n=5).
// Muốn tròn hơn thì giảm n (4.2), vuông hơn thì tăng n (4.6).
static const double kSquircleN = 4.4;

static CGPathRef M26CreateSquirclePath(CGRect r) {
    const int N = 120;
    double a = r.size.width / 2.0, b = r.size.height / 2.0;
    double cx = CGRectGetMidX(r), cy = CGRectGetMidY(r);
    CGMutablePathRef p = CGPathCreateMutable();
    for (int i = 0; i <= N; i++) {
        double t = 2.0 * M_PI * (double)i / (double)N;
        double c = cos(t), s = sin(t);
        double x = cx + a * copysign(pow(fabs(c), 2.0 / kSquircleN), c);
        double y = cy + b * copysign(pow(fabs(s), 2.0 / kSquircleN), s);
        if (i == 0) CGPathMoveToPoint(p, NULL, (CGFloat)x, (CGFloat)y);
        else        CGPathAddLineToPoint(p, NULL, (CGFloat)x, (CGFloat)y);
    }
    CGPathCloseSubpath(p);
    return p; // +1, người gọi phải CGPathRelease
}

// Gradient dọc: màu c0 tại startFrac, c1 tại endFrac (0 = đỉnh, 1 = đáy; toạ độ kiểu UIKit).
static void M26FillGradient(CGContextRef ctx, CGRect r,
                            CGFloat r0, CGFloat g0, CGFloat b0, CGFloat a0,
                            CGFloat r1, CGFloat g1, CGFloat b1, CGFloat a1,
                            CGFloat startFrac, CGFloat endFrac) {
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGFloat comps[8] = { r0, g0, b0, a0, r1, g1, b1, a1 };
    CGGradientRef g = CGGradientCreateWithColorComponents(cs, comps, NULL, 2);
    CGPoint p0 = CGPointMake(CGRectGetMidX(r), r.origin.y + r.size.height * startFrac);
    CGPoint p1 = CGPointMake(CGRectGetMidX(r), r.origin.y + r.size.height * endFrac);
    CGContextDrawLinearGradient(ctx, g, p0, p1,
                                kCGGradientDrawsBeforeStartLocation | kCGGradientDrawsAfterEndLocation);
    CGGradientRelease(g);
    CGColorSpaceRelease(cs);
}

static void M26ColorComponents(UIColor *c, CGFloat *r, CGFloat *g, CGFloat *b) {
    CGFloat a = 1, w = 0;
    if (c && [c getRed:r green:g blue:b alpha:&a]) return;
    if (c && [c getWhite:&w alpha:&a]) { *r = *g = *b = w; return; }
    *r = 0.0; *g = 0.478; *b = 1.0; // mặc định xanh #007AFF
}

static dispatch_queue_t M26Queue(void) {
    static dispatch_queue_t q;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        q = dispatch_queue_create("com.homeglass9.iconstyle", DISPATCH_QUEUE_SERIAL);
        dispatch_set_target_queue(q, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND, 0));
    });
    return q;
}

#pragma mark - Lớp chính

@implementation M26IconStyle

// Bước 1: ảnh gốc đã xử lý màu theo chế độ (vẫn là ảnh đục, chưa có phản chiếu).
+ (UIImage *)baseImageFromSource:(UIImage *)source mode:(M26IconStyleMode)mode tint:(UIColor *)tint {
    CGSize size = source.size;
    CGRect rect = CGRectMake(0, 0, size.width, size.height);
    UIGraphicsBeginImageContextWithOptions(size, NO, source.scale);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) { UIGraphicsEndImageContext(); return nil; }

    [source drawInRect:rect];

    switch (mode) {
        case M26IconStyleModeDark: {
            // Tối đi: nhân với màu xám (giữ màu icon nhưng sâu hơn).
            CGContextSetBlendMode(ctx, kCGBlendModeMultiply);
            CGContextSetGrayFillColor(ctx, 0.52, 1.0);
            CGContextFillRect(ctx, rect);
            break;
        }
        case M26IconStyleModeClear: {
            // Bỏ màu (đơn sắc) để lát nữa vẽ trong mờ.
            CGContextSetBlendMode(ctx, kCGBlendModeSaturation);
            CGContextSetGrayFillColor(ctx, 0.5, 1.0);
            CGContextFillRect(ctx, rect);
            break;
        }
        case M26IconStyleModeTinted: {
            // Giữ độ sáng của icon, thay màu bằng màu Tinted.
            CGFloat r, g, b; M26ColorComponents(tint, &r, &g, &b);
            CGContextSetBlendMode(ctx, kCGBlendModeSaturation);
            CGContextSetGrayFillColor(ctx, 0.5, 1.0);
            CGContextFillRect(ctx, rect);
            CGContextSetBlendMode(ctx, kCGBlendModeColor);
            CGContextSetRGBFillColor(ctx, r, g, b, 1.0);
            CGContextFillRect(ctx, rect);
            break;
        }
        default: break;
    }
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

// Bước 2: cắt squircle + lớp kính (độ trong, phản chiếu, đổ bóng trong, viền sáng).
+ (UIImage *)styledIconFromImage:(UIImage *)source mode:(M26IconStyleMode)mode tintColor:(UIColor *)tint {
    if (!source || source.size.width < 1 || source.size.height < 1) return nil;

    // Default không cần xử lý màu nên bỏ bước 1 (nhẹ hơn một nửa công việc, ít RAM tạm hơn).
    UIImage *base = (mode == M26IconStyleModeDefault) ? source
                                                      : [self baseImageFromSource:source mode:mode tint:tint];
    if (!base) return nil;

    CGSize size = source.size;
    CGFloat scale = source.scale > 0 ? source.scale : 1.0;
    CGRect rect = CGRectMake(0, 0, size.width, size.height);
    CGFloat minSide = MIN(size.width, size.height);

    UIGraphicsBeginImageContextWithOptions(size, NO, scale);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) { UIGraphicsEndImageContext(); return nil; }

    CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);

    // --- Phần trong squircle ---
    CGContextSaveGState(ctx);
    CGPathRef shape = M26CreateSquirclePath(rect);
    CGContextAddPath(ctx, shape);
    CGContextClip(ctx);
    CGPathRelease(shape);

    // Clear: icon bán trong suốt để thấy hình nền; còn lại đục hoàn toàn.
    CGFloat baseAlpha = (mode == M26IconStyleModeClear) ? 0.62 : 1.0;
    [base drawInRect:rect blendMode:kCGBlendModeNormal alpha:baseAlpha];

    // Clear: thêm lớp trắng sữa nhẹ cho cảm giác kính mờ.
    if (mode == M26IconStyleModeClear) {
        CGContextSetRGBFillColor(ctx, 1, 1, 1, 0.10);
        CGContextFillRect(ctx, rect);
    }

    // Đổ bóng trong ở nửa dưới (tạo độ dày).
    M26FillGradient(ctx, rect, 0, 0, 0, 0.0,  0, 0, 0, (mode == M26IconStyleModeClear ? 0.10 : 0.20), 0.55, 1.0);

    // Phản chiếu kính ở nửa trên (sáng nhất ở đỉnh, tắt dần quanh 55% chiều cao).
    M26FillGradient(ctx, rect, 1, 1, 1, 0.30,  1, 1, 1, 0.0, 0.0, 0.55);

    // Vệt sáng mềm hình elip nhỏ ở góc trên trái (gợi hiệu ứng ánh sáng 3D).
    CGContextSaveGState(ctx);
    CGRect glow = CGRectMake(size.width * 0.06, size.height * 0.02, size.width * 0.88, size.height * 0.44);
    CGContextAddEllipseInRect(ctx, glow);
    CGContextClip(ctx);
    M26FillGradient(ctx, glow, 1, 1, 1, 0.16,  1, 1, 1, 0.0, 0.0, 1.0);
    CGContextRestoreGState(ctx);

    CGContextRestoreGState(ctx);

    // --- Viền sáng trong cùng: sáng ở đỉnh, mờ dần xuống đáy ---
    CGFloat lw = MAX(1.0 / scale, minSide * 0.016);
    CGRect inner = CGRectInset(rect, lw * 0.5, lw * 0.5);
    CGPathRef edge = M26CreateSquirclePath(inner);
    CGContextSaveGState(ctx);
    CGContextAddPath(ctx, edge);
    CGContextSetLineWidth(ctx, lw);
    CGContextReplacePathWithStrokedPath(ctx);
    CGContextClip(ctx);
    M26FillGradient(ctx, rect, 1, 1, 1, 0.60,  1, 1, 1, 0.06, 0.0, 1.0);
    CGContextRestoreGState(ctx);
    CGPathRelease(edge);

    UIImage *out = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return out;
}

#pragma mark - Cache + luồng nền

+ (NSString *)cacheDirForMode:(M26IconStyleMode)mode tintKey:(NSString *)tintKey {
    NSString *name;
    switch (mode) {
        case M26IconStyleModeDark:   name = @"Dark";  break;
        case M26IconStyleModeClear:  name = @"Clear"; break;
        case M26IconStyleModeTinted: name = [@"Tinted-" stringByAppendingString:(tintKey.length ? tintKey : @"default")]; break;
        default:                     name = @"Default"; break;
    }
    return [[kM26GeneratedRoot stringByAppendingPathComponent:kM26StyleVersion]
            stringByAppendingPathComponent:name];
}

+ (void)requestIconForBundleID:(NSString *)bundleID
                        source:(UIImage *)source
                          mode:(M26IconStyleMode)mode
                     tintColor:(UIColor *)tint
                       tintKey:(NSString *)tintKey
                    completion:(void (^)(UIImage *img))completion {
    if (bundleID.length == 0 || !source) {
        if (completion) completion(nil);
        return;
    }
    CGFloat scale = source.scale > 0 ? source.scale : 1.0;
    dispatch_async(M26Queue(), ^{
        @autoreleasepool {
            NSString *safeID = [bundleID stringByReplacingOccurrencesOfString:@"/" withString:@"_"];
            NSString *dir  = [self cacheDirForMode:mode tintKey:tintKey];
            NSString *path = [dir stringByAppendingPathComponent:[safeID stringByAppendingString:@".png"]];

            UIImage *img = nil;
            UIImage *cached = [UIImage imageWithContentsOfFile:path];
            if (cached.CGImage) {
                // File PNG không có hậu tố @2x nên phải gán lại scale cho đúng kích thước point.
                img = [UIImage imageWithCGImage:cached.CGImage scale:scale orientation:UIImageOrientationUp];
            } else {
                img = [self styledIconFromImage:source mode:mode tintColor:tint];
                if (img) {
                    [[NSFileManager defaultManager] createDirectoryAtPath:dir
                                              withIntermediateDirectories:YES attributes:nil error:nil];
                    NSData *png = UIImagePNGRepresentation(img);
                    [png writeToFile:path atomically:YES];
                }
            }
            if (completion) {
                dispatch_async(dispatch_get_main_queue(), ^{ completion(img); });
            }
        }
    });
}

+ (void)clearCache {
    dispatch_async(M26Queue(), ^{
        [[NSFileManager defaultManager] removeItemAtPath:kM26GeneratedRoot error:nil];
    });
}

+ (void)pruneCacheKeepingBundleIDs:(NSSet *)ids {
    if (ids.count == 0) return; // không có danh sách app thì không dọn
    NSMutableSet *keep = [NSMutableSet setWithCapacity:ids.count];
    for (NSString *bid in ids) {
        if ([bid isKindOfClass:[NSString class]])
            [keep addObject:[bid stringByReplacingOccurrencesOfString:@"/" withString:@"_"]];
    }
    dispatch_async(M26Queue(), ^{
        @autoreleasepool {
            NSFileManager *fm = [NSFileManager defaultManager];
            // 1) Xóa thư mục phiên bản thuật toán cũ.
            for (NSString *v in [fm contentsOfDirectoryAtPath:kM26GeneratedRoot error:nil]) {
                if (![v isEqualToString:kM26StyleVersion]) {
                    [fm removeItemAtPath:[kM26GeneratedRoot stringByAppendingPathComponent:v] error:nil];
                }
            }
            // 2) Xóa icon của app không còn cài (chỉ so tên file).
            NSString *vroot = [kM26GeneratedRoot stringByAppendingPathComponent:kM26StyleVersion];
            for (NSString *modeDir in [fm contentsOfDirectoryAtPath:vroot error:nil]) {
                NSString *dir = [vroot stringByAppendingPathComponent:modeDir];
                for (NSString *f in [fm contentsOfDirectoryAtPath:dir error:nil]) {
                    if (![f hasSuffix:@".png"]) continue;
                    NSString *bid = [f stringByDeletingPathExtension];
                    if (![keep containsObject:bid]) {
                        [fm removeItemAtPath:[dir stringByAppendingPathComponent:f] error:nil];
                    }
                }
            }
        }
    });
}

@end
