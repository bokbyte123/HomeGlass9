# Changelog

Tất cả thay đổi đáng chú ý của **HomeGlass9** được ghi lại tại đây.

## [v0.1.0] - Phiên bản đầu tiên

### Đã thêm
- **Nền mờ bo góc cho Dock và Thư mục:** Hook `SBDockView`, `SBFolderBackgroundView` và `SBFolderIconBackgroundView` trên SpringBoard iOS 9; dùng `UIVisualEffectView` / `UIBlurEffect` tối đa 1 view cache cho Dock (khung thụt lề `12pt × 8pt`) và 1 view cache cho nền Thư mục mở, còn icon Thư mục dùng `UIView` bán trong suốt bo góc nhẹ.
- **4 chế độ giao diện:** `Default` (chế độ chính, mặc định, `UIBlurEffectStyleLight`), `Dark (không hỗ trợ nhiều app)`, `Clear (không hỗ trợ nhiều app)` (kèm tùy chọn phụ `ClearLight` / `ClearDark`, không dùng `UIVisualEffectView`), và `Tinted (không hỗ trợ nhiều app)` (phủ màu tùy chọn từ bảng màu hoặc mã Hex `#RRGGBB`).
- **Tự bảo vệ khi thiếu RAM:** Khi nhận `UIApplicationDidReceiveMemoryWarningNotification` ở chế độ khác `Default`, tweak xóa cache RAM, ghi log `[WARN]` và chuyển tạm về `Default` cho phiên hiện tại.
- **Hỗ trợ Icon Pack & tự tạo icon chế độ Default:** Đọc icon pack từ `/Library/HomeGlass9/IconPacks/<TênPack>/<Theme>/` (mặc định `SolidGlass`), thu nhỏ bằng `ImageIO` (`152px` `@2x` / `76px` `@1x`) và cache có giới hạn RAM. Ở chế độ `Default`, các app chưa có trong pack sẽ được tự render kiểu iOS 26 trên luồng nền qua `M26IconStyle` và lưu PNG tại `/var/mobile/Library/HomeGlass9/Generated/v1/Default/`.
- **Tự dọn cache đĩa khi khởi động:** Sau khi SpringBoard khởi động khoảng 30 giây, đối chiếu danh sách ứng dụng đang cài (trên luồng nền ưu tiên thấp) để xóa ảnh đã tạo của các app đã gỡ.
- **Trang cài đặt (`PreferenceLoader`):** Có khung `Xem trước` trực tiếp, điều chỉnh độ đậm nền (`0.10 – 1.00`) và độ bo góc (`0 – 32 pt`), chọn màu Tinted kèm ô xem màu và nhập Hex trực tiếp, bật/tắt icon pack, nút `Xóa cache icon`, nút `Respring`, áp dụng không cần respring qua `CFPreferences` + Darwin notification.
- **Nhật ký & Công cụ đi kèm:** Ghi log xoay vòng (~512 KB) tại `/var/mobile/Library/Logs/HomeGlass9.log`; script `scripts/resize_icons.py`; workflow GitHub Actions build `.deb` (`armv7`, nén `gzip`) và gói icon tùy chọn `com.homeglass9.icons.solidglass`.
