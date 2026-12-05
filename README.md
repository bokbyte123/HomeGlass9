# Mini26Home (v0.1.0)

**Mini26Home** là tweak jailbreak viết lại hoàn toàn từ đầu (Objective-C / Logos, Theos), lấy cảm hứng từ tweak *26Home* (phong cách màn hình chính iOS 26), được thiết kế riêng cho **iPad cũ chạy iOS 9.x** (iPad 2, iPad 3, iPad 4, iPad mini 1...) với giới hạn RAM **512 MB**.

> **Lưu ý:** Đây là dự án độc lập, mã nguồn tự viết 100% từ đầu, không sao chép mã nguồn của 26Home gốc. Thay vì hiệu ứng Liquid Glass nặng nề của iOS mới, Mini26Home sử dụng `UIVisualEffectView` / `UIBlurEffect` tương thích iOS 9 kết hợp cơ chế cache và ImageIO downsampling để giữ độ mượt.

---

## Tính năng phiên bản v0.1
1. **Trang cài đặt (PreferenceLoader):**
   - Công tắc bật/tắt tweak.
   - Chọn 4 chế độ giao diện: **Default**, **Dark**, **Clear**, **Tinted**.
   - Thanh chỉnh độ mờ nền (`backgroundAlpha`) và độ bo góc (`cornerRadius`).
   - Chọn màu phủ cho chế độ Tinted (preset hoặc mã Hex).
   - Bật/tắt và chọn tên Icon Pack.
   - Nút **Respring** nhanh.
   - Lưu cấu hình qua `CFPreferences` (`com.mini26home.prefs`) và đồng bộ tức thì bằng Darwin notification.
2. **4 chế độ giao diện:**
   - **Default:** `UIBlurEffectStyleLight`.
   - **Dark:** `UIBlurEffectStyleDark`.
   - **Clear:** Nền trong suốt alpha thấp (không chồng blur nặng, tối ưu GPU/RAM).
   - **Tinted:** Lớp phủ màu chọn được đặt trên nền blur.
3. **Nền mờ bo góc cho Dock và Thư mục (Folder):**
   - Dùng 1 `UIVisualEffectView` cache cho Dock và 1 cho nền Folder mở.
   - Icon thu nhỏ của Folder trên màn hình chính dùng nền bán trong suốt nhẹ (tránh tạo hàng chục `UIVisualEffectView` gây tràn RAM 512 MB).
4. **Thay icon theo Bundle ID:**
   - Đọc từ `/Library/Mini26Home/IconPacks/<TênPack>/<Theme>/`.
   - Ánh xạ theme: `Default -> Light`, `Dark -> Dark`, `Clear -> ClearLight / ClearDark`, `Tinted -> Light` + phủ màu.
   - Thứ tự tìm file: `<bundleID>.png` -> `<bundleID>-large.png` -> giữ nguyên icon gốc nếu không có.
   - Chỉ nạp icon đang hiển thị, thu nhỏ trực tiếp bằng `ImageIO` (`CGImageSourceCreateThumbnailAtIndex`) về `152px` (`@2x`) hoặc `76px` (`@1x`) với `NSCache` giới hạn bộ nhớ và tự xoá khi nhận cảnh báo thiếu RAM.

---

## Cấu trúc thư mục
- `Tweak.xm`, `tweak/`: Mã nguồn chính của tweak (`M26Logger`, `M26Preferences`, `M26BlurHelper`, `M26IconManager`).
- `prefs/`: Preference bundle (`Mini26HomePrefs.bundle`) và entry PreferenceLoader.
- `layout/`: File cấu hình mặc định và thư mục `/Library/Mini26Home/IconPacks/`.
- `scripts/resize_icons.py`: Script Python (Pillow) thu nhỏ bộ icon gốc về `152px` (hoặc `76px`) mà giữ nguyên cấu trúc thư mục và tên file.
- `.github/workflows/build.yml`: Workflow GitHub Actions dựng Theos trên Ubuntu, tải `iPhoneOS9.3.sdk`, build file `.deb` và upload cả `build.log`.

---

## Build bằng GitHub Actions
1. Push toàn bộ dự án lên GitHub.
2. Workflow `.github/workflows/build.yml` tự động chạy khi push lên `main`/`master` hoặc chạy tay bằng **Run workflow**.
3. Sau khi chạy xong, vào tab **Actions** để tải:
   - `mini26home-deb`: Gói cài đặt `.deb` chính của tweak.
   - `mini26home-icons-solidglass-deb` *(tuỳ chọn)*: Gói `.deb` chứa bộ icon `SolidGlass` đã được thu nhỏ về 152px.
   - `mini26home-build-log`: Toàn bộ log biên dịch (`build.log`), luôn được upload kể cả khi build lỗi.

### Lưu ý quan trọng về toolchain `armv7`
- GitHub Actions `macos-latest` dùng Xcode 14+ đã **bỏ hỗ trợ kiến trúc 32-bit `armv7`** (bắt buộc với iPad 2/3/4/mini 1).
- Do đó workflow này sử dụng `ubuntu-latest` (hoặc `ubuntu-22.04`) với Theos + LLVM/ld64 toolchain cho Linux + `theos/sdks` (`iPhoneOS9.3.sdk`).
- Nếu toolchain Linux mới cập nhật làm lỗi link `armv7` với `iPhoneOS9.3.sdk`, bạn có 2 phương án xử lý:
  1. Pin phiên bản toolchain LLVM/ld64 cũ hơn trong `build.yml` (ví dụ bản `sbingner/llvm-project` hoặc `L1ghtmann/llvm-project` có hỗ trợ ARMv7 đầy đủ).
  2. Build trên máy Mac (hoặc self-hosted runner macOS) có cài **Xcode 11 – Xcode 13** + SDK iOS 9.3.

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
/Library/Mini26Home/IconPacks/SolidGlass/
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
/var/mobile/Library/Logs/Mini26Home.log
```
Nếu thấy dòng `Mini26Home loaded`, tweak đã được MobileSubstrate nạp thành công vào SpringBoard. Nếu một hook báo `[HOOK SKIPPED]`, hãy dùng `class-dump` (hoặc Flex / Flex 3 trên máy) để kiểm tra lại tên class/selector chính xác trên bản iOS 9 của bạn (`SBDockView`, `SBFolderBackgroundView`, `SBFolderIconBackgroundView`, `SBIconImageView`).

---

## Credits & Ghi công
- **Bộ icon 26Home-Icons:** Xin gửi lời cảm ơn tới **MacVerse** và **pawxed** — tác giả các bộ icon gốc được lưu trữ tại [ngkoi/26Home-Icons](https://github.com/ngkoi/26Home-Icons).
- Dự án **Mini26Home** là bản làm lại độc lập lấy cảm hứng từ ý tưởng của *26Home* để phục vụ cộng đồng iOS 9 legacy.
