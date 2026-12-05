# HomeGlass9 (v0.1.0)

**HomeGlass9** *(trước đây là Mini26Home)* là tweak jailbreak viết lại hoàn toàn từ đầu (Objective-C / Logos, Theos), lấy cảm hứng từ tweak *26Home* (phong cách màn hình chính iOS 26), được thiết kế riêng cho **iPad cũ chạy iOS 9.x** (iPad 2, iPad 3, iPad 4, iPad mini 1...) với giới hạn RAM **512 MB**.

> **Lưu ý:** Đây là dự án độc lập, mã nguồn tự viết 100% từ đầu, không sao chép mã nguồn của 26Home gốc. Thay vì hiệu ứng Liquid Glass nặng nề của iOS mới, HomeGlass9 sử dụng `UIVisualEffectView` / `UIBlurEffect` tương thích iOS 9 kết hợp cơ chế cache và ImageIO downsampling để giữ độ mượt.

---

## Tính năng phiên bản v0.1
1. **Trang cài đặt (PreferenceLoader):**
   - Công tắc bật/tắt tweak.
   - Chọn 4 chế độ giao diện: **Default**, **Dark**, **Clear**, **Tinted**.
   - Thanh chỉnh độ mờ nền (`backgroundAlpha`) và độ bo góc (`cornerRadius`).
   - Chọn màu phủ cho chế độ Tinted (preset hoặc mã Hex).
   - Bật/tắt và chọn tên Icon Pack.
   - Nút **Respring** nhanh.
   - Lưu cấu hình qua `CFPreferences` (`com.homeglass9.prefs`) và đồng bộ tức thì bằng Darwin notification.
2. **4 chế độ giao diện:**
   - **Default:** `UIBlurEffectStyleLight`.
   - **Dark:** `UIBlurEffectStyleDark`.
   - **Clear:** Nền trong suốt alpha thấp (không chồng blur nặng, tối ưu GPU/RAM).
   - **Tinted:** Lớp phủ màu chọn được đặt trên nền blur.
3. **Nền mờ bo góc cho Dock và Thư mục (Folder):**
   - Dùng 1 `UIVisualEffectView` cache cho Dock và 1 cho nền Folder mở.
   - Icon thu nhỏ của Folder trên màn hình chính dùng nền bán trong suốt nhẹ (tránh tạo hàng chục `UIVisualEffectView` gây tràn RAM 512 MB).
4. **Thay icon theo Bundle ID:**
   - Đọc từ `/Library/HomeGlass9/IconPacks/<TênPack>/<Theme>/`.
   - Ánh xạ theme: `Default -> Light`, `Dark -> Dark`, `Clear -> ClearLight / ClearDark`, `Tinted -> Light` + phủ màu.
   - Thứ tự tìm file: `<bundleID>.png` -> `<bundleID>-large.png` -> giữ nguyên icon gốc nếu không có.
   - Chỉ nạp icon đang hiển thị, thu nhỏ trực tiếp bằng `ImageIO` (`CGImageSourceCreateThumbnailAtIndex`) về `152px` (`@2x`) hoặc `76px` (`@1x`) với `NSCache` giới hạn bộ nhớ và tự xoá khi nhận cảnh báo thiếu RAM.

---

## Cấu trúc thư mục
- `Tweak.xm`, `tweak/`: Mã nguồn chính của tweak (`M26Logger`, `M26Preferences`, `M26BlurHelper`, `M26IconManager`).
- `prefs/`: Preference bundle (`HomeGlass9Prefs.bundle`) và entry PreferenceLoader.
- `layout/`: File cấu hình mặc định (`com.homeglass9.prefs.plist`) và thư mục `/Library/HomeGlass9/IconPacks/`.
- `scripts/resize_icons.py`: Script Python (Pillow) thu nhỏ bộ icon gốc về `152px` (hoặc `76px`) mà giữ nguyên cấu trúc thư mục và tên file.
- `.github/workflows/build.yml`: Workflow GitHub Actions dựng Theos trên Ubuntu, tải `iPhoneOS9.3.sdk`, build file `.deb` và upload cả `build.log`.

---

## Build bằng GitHub Actions
1. Push toàn bộ dự án lên GitHub.
2. Workflow `.github/workflows/build.yml` tự động chạy khi push lên `main`/`master` hoặc chạy tay bằng **Run workflow**.
3. Sau khi chạy xong, vào tab **Actions** để tải:
   - `homeglass9-deb`: Gói cài đặt `.deb` chính của tweak.
   - `homeglass9-icons-solidglass-deb` *(tuỳ chọn)*: Gói `.deb` chứa bộ icon `SolidGlass` đã được thu nhỏ về 152px.
   - `homeglass9-build-log`: Toàn bộ log biên dịch (`build.log`) và danh sách kiểm tra SDK (`sdk-system-listing.txt`), luôn được upload kể cả khi build lỗi.

### Kiến trúc & Lưu ý toolchain (`armv7`)
- Dự án chỉ build kiến trúc **`armv7` (32-bit)** vì toàn bộ thiết bị mục tiêu (iPad 2, iPad 3, iPad 4, iPad mini 1 trên iOS 9) đều dùng CPU 32-bit, đồng thời `iPhoneOS9.3.sdk` trên runner Linux hiện tại gặp lỗi thiếu symbol `__Unwind_Resume` khi link `arm64`.
- GitHub Actions `macos-latest` dùng Xcode 14+ đã **bỏ hỗ trợ `armv7`**, vì vậy workflow dùng `ubuntu-22.04` + LLVM/ld64 toolchain của Theos + `iPhoneOS9.3.sdk` (kèm bước `Patch SDK` tạo stub `liblaunch.tbd`).
- Nếu cần tự build ở máy cá nhân có macOS cũ, có thể dùng **Xcode 11 – Xcode 13** + SDK iOS 9.3.

---

## Cài đặt Icon Pack thủ công (nếu Actions không tải được pack)
Nếu GitHub Actions không tải được `SolidGlass.tar.gz` từ repo `26Home-Icons`, bạn có thể tự tải trên máy tính và thu nhỏ trước khi chép vào iPad:

```bash
# 1. Tải pack (ví dụ SolidGlass)
curl -LO https://raw.githubusercontent.com/ngkoi/26Home-Icons/main/IconPacks/SolidGlass/SolidGlass.tar.gz
mkdir -p raw_pack && tar -xzf SolidGlass.tar.gz -C raw_pack

# 2. Cài Pillow và thu nhỏ về 152px (hoặc 76px cho iPad non-Retina)
pip install pillow
python3 scripts/resize_icons.py --input raw_pack --output resized_pack/SolidGlass --size 152
```

Sau đó chép thư mục `SolidGlass` vào iPad (qua SSH/SCP hoặc Filza) theo đúng đường dẫn:
```text
/Library/HomeGlass9/IconPacks/SolidGlass/
├── Light/
├── Dark/
├── ClearLight/
├── ClearDark/
└── ...
```

---

## Kiểm tra trên iPad iOS 9 & Header Dump
Các class và method private của SpringBoard iOS 9 đều được đánh dấu `// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9` trong `Tweak.xm` và được kiểm tra bằng `NSClassFromString` + `instancesRespondToSelector:` trước khi hook để tránh Safe Mode.

Sau khi cài `.deb` và respring, kiểm tra log tại:
```text
/var/mobile/Library/Logs/HomeGlass9.log
```
Nếu thấy dòng `HomeGlass9 loaded`, tweak đã được MobileSubstrate nạp thành công vào SpringBoard. Nếu một hook báo `[HOOK SKIPPED]`, hãy dùng `class-dump` (hoặc Flex / Flex 3 trên máy) để kiểm tra lại tên class/selector chính xác trên bản iOS 9 của bạn (`SBDockView`, `SBFolderBackgroundView`, `SBFolderIconBackgroundView`, `SBIconImageView`).

---

## Credits & Ghi công
- **Bộ icon 26Home-Icons:** Xin gửi lời cảm ơn tới **MacVerse** và **pawxed** — tác giả các bộ icon gốc được lưu trữ tại [ngkoi/26Home-Icons](https://github.com/ngkoi/26Home-Icons).
- Dự án **HomeGlass9** là bản làm lại độc lập lấy cảm hứng từ ý tưởng của *26Home* để phục vụ cộng đồng iOS 9 legacy.
