# HomeGlass9

**Phiên bản hiện tại:** `v0.1.0`  
Nền mờ bo góc cho Dock/Thư mục và tùy biến icon theo phong cách hiện đại dành cho iPad cũ chạy iOS 9.

> **English Summary:**  
> **HomeGlass9 (v0.1.0)** is an independent, from-scratch Objective-C/Logos jailbreak tweak for legacy **iOS 9.x `armv7` iPads** (rootful). Inspired by the look of *26Home*, it uses lightweight iOS 9 `UIVisualEffectView` blur (no real Liquid Glass shaders), rounded Dock and Folder backgrounds, optional icon packs (`SolidGlass`), low-memory safeguards for 512 MB RAM devices, and a live-apply PreferenceLoader pane.

---

## Giới thiệu

**HomeGlass9** *(trước đây là Mini26Home)* là dự án mã nguồn mở độc lập, được viết hoàn toàn bằng Objective-C / Logos cho Theos. Dự án lấy cảm hứng từ phong cách giao diện của **26Home** (tác giả *ngkoi*, kho *dylv*), nhưng **không liên kết** và **không sử dụng mã nguồn** của 26Home (mã nguồn gốc không công khai).

Vì các dòng iPad đời cũ chạy iOS 9 có GPU hạn chế và chỉ có **512 MB RAM**, HomeGlass9 không dùng shader Liquid Glass thật mà thay bằng `UIVisualEffectView` / `UIBlurEffect` gốc của iOS 9, kết hợp giới hạn cache RAM và giải mã thu nhỏ ảnh qua `ImageIO`.

---

## Thiết bị và phần mềm hỗ trợ (Yêu cầu)

- **Hệ điều hành:** iOS 9.x (`firmware >= 9.0`, `firmware << 10.0`), jailbreak dạng **rootful** (`mobilesubstrate`).
- **Kiến trúc:** **`armv7` (32-bit)**. Theo cấu hình build trong `Makefile`, các mẫu máy mục tiêu là iPad 32-bit dừng ở iOS 9 (**iPad 2, iPad 3, iPad 4, iPad mini 1**).
- **Thiết bị đã kiểm chứng thực tế:** **iPad chạy iOS 9.3.5** *(các đời máy và bản iOS 9.x khác chưa được test thực tế)*.
- **Phụ thuộc bắt buộc:** `mobilesubstrate`, `preferenceloader`.
- **Không hỗ trợ:**
  - iOS 10 trở lên.
  - Kiến trúc `arm64`.
  - Jailbreak `rootless` hoặc `roothide`.
- **Lý do chỉ build `armv7`:** Các mẫu iPad mục tiêu đều dùng `armv7`; ngoài ra `iPhoneOS9.3.sdk` trên toolchain Linux của GitHub Actions gặp lỗi thiếu symbol `__Unwind_Resume` khi link `arm64`, còn Xcode mới trên `macos-latest` đã bỏ hỗ trợ `armv7`.

---

## Chức năng chính (v0.1.0)

Các tính năng lõi dưới đây có mặt trực tiếp trong mã nguồn hiện tại (`Tweak.xm`, `tweak/`, `prefs/`):

- **Nền mờ bo góc cho Dock và Thư mục:**
  - Hook `SBDockView` để tạo khung nền mờ bo góc thụt lề (`12pt × 8pt`) bên trong Dock (giữ tối đa 1 `UIVisualEffectView` được cache).
  - Hook `SBFolderBackgroundView` cho nền Thư mục khi mở (tối đa 1 `UIVisualEffectView` được cache) và `SBFolderIconBackgroundView` cho khung thu nhỏ của Thư mục ngoài màn hình chính (dùng `UIView` bán trong suốt bo góc giới hạn tối đa `35%` cạnh nhỏ để tiết kiệm RAM/GPU).
  - Dùng chung thông số **Độ bo góc** (`0 – 32 pt`) và **Độ đậm nền** (`0.10 – 1.00`) cho cả Dock và Thư mục.
- **4 chế độ giao diện:**
  - **Default** *(chế độ chính, mặc định)*: dùng `UIBlurEffectStyleLight`.
  - **Dark *(không hỗ trợ nhiều app)***: dùng `UIBlurEffectStyleDark`.
  - **Clear *(không hỗ trợ nhiều app)***: tắt `UIVisualEffectView`, dùng lớp kính alpha thấp với 2 biến thể `ClearLight` và `ClearDark`.
  - **Tinted *(không hỗ trợ nhiều app)***: dùng `UIBlurEffectStyleLight` kèm lớp phủ màu chọn sẵn hoặc mã Hex (`#RRGGBB`).
- **Tự bảo vệ khi thiếu RAM:** Khi nhận `UIApplicationDidReceiveMemoryWarningNotification`, tweak xóa cache icon trên RAM; nếu đang ở chế độ khác `Default`, tweak ghi log `[WARN]` và tự chuyển về `Default` cho phiên hiện tại.
- **Hỗ trợ Icon Pack (`SolidGlass`):**
  - Đọc icon theo thứ tự trong `/Library/HomeGlass9/IconPacks/<TênPack>/<Theme>/`: `<bundleID>.png` -> `<bundleID>-large.png`.
  - Giải mã và thu nhỏ trực tiếp về kích thước hiển thị (`152px` cho `@2x`, `76px` cho `@1x`) bằng `ImageIO`, lưu trên `NSCache` giới hạn dung lượng (`48` icon pack / ~8 MB). Ở chế độ `Tinted`, icon có sẵn trong `Light/` của pack được phủ màu tint qua `CGContext`.
- **Trang cài đặt & Nhật ký:**
  - Tích hợp trong **Cài đặt -> HomeGlass9** qua `PreferenceLoader`, lưu bằng `CFPreferences` và áp dụng ngay không cần respring qua Darwin notification; có nút **Respring** và hiển thị dấu build (`v0.1.0 • build #<số>`) ở cuối trang.
  - Ghi log xoay vòng (tối đa ~512 KB, giữ 1 file `.log.1`) tại `/var/mobile/Library/Logs/HomeGlass9.log`.

---

## Đang phát triển (đã có trong code mới nhất, chưa kiểm chứng thực tế trên máy)

Các hạng mục dưới đây đã được viết vào mã nguồn nhưng đang gắn `// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9` hoặc vừa được sửa lỗi giao diện và **chưa kiểm chứng trực tiếp trên iPad iOS 9.3.5 sau khi build**:

- **Nâng Dock lên (`dockLift`, `0 – 30 pt`):**
  - Hook `SBRootFolderView layoutSubviews` để dời cả `SBDockView` lẫn chấm trang `SBIconListPageControl`, kết hợp hook `SBRootIconListView bottomIconInset` để nâng hàng icon cuối lên tránh bị đè. Cần kiểm chứng tên selector/ivar và thao tác chạm/kéo thả trên iOS 9.3.5.
- **Ẩn tên app chỉ trong Dock (`hideDockLabels`) & căn giữa icon Dock:**
  - Hook `SBIconView` (`didMoveToSuperview`, `layoutSubviews`, `setLabelHidden:`), kiểm tra chuỗi `superview` (`SBDockIconListView` / `SBDockView`) và truy cập KVC an toàn (`_labelView`, `_iconImageView`, `_accessoryView`, `_closeBox`) để ẩn nhãn khi icon nằm trong Dock, hiện lại khi kéo ra ngoài, đồng thời căn giữa icon/badge theo chiều dọc. Cần kiểm chứng thực tế trên iOS 9.3.5.
- **Tự render icon ở chế độ `Default` & tự dọn cache đĩa:**
  - Khi một app chưa có trong icon pack và công tắc **Áp dụng bộ icon** đang bật ở chế độ `Default`, `M26IconStyle` vẽ icon kính squircle bằng Core Graphics trên luồng nền tuần tự và lưu PNG vào `/var/mobile/Library/HomeGlass9/Generated/v1/Default/` (trong lúc chờ vẫn trả icon gốc, sau đó gọi `updateImageAnimated:` trên `SBIconImageView`).
  - Nút **Xóa cache icon** trong Cài đặt và tác vụ chạy sau khi SpringBoard khởi động khoảng **30 giây** để đối chiếu app đang cài (`LSApplicationWorkspace` / `SBIconController` `leafIcons`) nhằm xóa cache icon của app đã gỡ.
- **Thẻ Xem trước & thanh kéo `M26SliderCell` mới sửa:**
  - Đã sửa `<key>cell</key>` của `M26PreviewCell` sang `PSStaticTextCell`, sửa lỗi ô vuông màu đè lên chữ ở mục `Màu phủ (Tint)` và bổ sung ô vuông màu bên phải mục `Mã Hex tùy chỉnh` cùng `M26SliderCell` rộng 72pt cho số bên phải — đang chờ bản build mới để xác nhận hiển thị trên iPad.
- **Hướng phát triển tiếp theo *(chưa có trong code)*:**
  - Tối ưu thuật toán vẽ của `M26IconStyle`, mở rộng cơ chế tô màu icon cho chế độ `Tinted` và nghiên cứu bộ icon riêng cho các ứng dụng hệ thống.

---

## Lưu ý quan trọng

- **Phạm vi chế độ giao diện:** **Default** là chế độ chính. Các chế độ **Dark**, **Clear**, **Tinted** không hỗ trợ nhiều app: nếu app không có sẵn trong icon pack thì sẽ giữ nguyên icon gốc.
- **Xung đột trình đổi theme:** Khi bật **Áp dụng bộ icon** trong HomeGlass9, có thể xảy ra xung đột hook `SBIconImageView` với **Snowboard**, **Anemone** hoặc **WinterBoard**. Hãy tắt phần theme icon của các tweak đó nếu dùng HomeGlass9 để thay icon.
- **Gói icon SolidGlass cài riêng:** Bộ icon **SolidGlass** (thuộc bản quyền **MacVerse**, kèm **Solstice** của **pawxed**) được đóng gói thành `.deb` riêng (`com.homeglass9.icons.solidglass`) và không bắt buộc phải cài mới chạy được tweak nền mờ.
- **Phụ thuộc class SpringBoard iOS 9:** Mọi hook trong `Tweak.xm` đều kiểm tra `NSClassFromString` và `instancesRespondToSelector:` trước khi `%init`; nếu khác tên class/selector trên phiên bản iOS 9.x cụ thể, hook đó sẽ tự bỏ qua và ghi `[HOOK SKIPPED]` vào log thay vì làm crash SpringBoard.

---

## Cài đặt

1. Tải file `.deb` từ artifact **`homeglass9-deb`** (`com.homeglass9.tweak`) trong GitHub Actions.
2. *(Tùy chọn)* Nếu muốn dùng thêm bộ icon có sẵn cho nhiều app/chế độ khác, tải và cài riêng gói **`homeglass9-icons-solidglass-deb`** (`com.homeglass9.icons.solidglass`).
   - **Lưu ý đóng gói:** File `.deb` được nén bằng **`gzip`** (`dpkg-deb -Zgzip`) vì `dpkg` trên iOS 9 không hỗ trợ `zstd` (`.tar.zst`).
3. Cài đặt qua Filza, iFile hoặc SSH (`dpkg -i <tên_file>.deb`) rồi Respring.
4. **Cài icon pack thủ công (nếu không dùng file `.deb` icon):** đặt thư mục pack theo cấu trúc:
   ```text
   /Library/HomeGlass9/IconPacks/<TênPack>/<Theme>/
   ```
   Trong đó `<Theme>` là `Light`, `Dark`, `ClearLight`, `ClearDark`. Có thể dùng script có sẵn để thu nhỏ bộ icon gốc về `152px` (`@2x`) hoặc `76px` (`@1x`):
   ```bash
   pip install pillow
   python3 scripts/resize_icons.py --input ./SolidGlass --output ./out/SolidGlass --size 152
   ```

---

## Cách dùng

Mở **Cài đặt -> HomeGlass9**. Các thiết lập dưới đây được áp dụng ngay cho SpringBoard mà không cần respring:

- **Xem trước:** Khung mô phỏng Dock (kèm 6 icon mẫu), Thư mục và nền gradient, cập nhật trực tiếp theo chế độ, độ đậm nền, độ bo góc, độ nâng Dock và màu Tint đang chọn.
- **Bật HomeGlass9 (`enabled`):** Bật hoặc tắt toàn bộ hiệu ứng của tweak.
- **Chế độ (`mode`):** Chọn giữa `Default`, `Dark (không hỗ trợ nhiều app)`, `Clear (không hỗ trợ nhiều app)`, `Tinted (không hỗ trợ nhiều app)`. Khi chọn `Clear`, mục **`ClearLight` / `ClearDark` (`clearVariant`)** sẽ hiện ngay bên dưới.
- **Nâng Dock lên (`dockLift`, `0.0 – 30.0 pt`):** Kéo để nâng toàn bộ khung Dock cùng chấm trang và hàng icon cuối *(đang kiểm chứng trên máy)*.
- **Ẩn tên app trong Dock (`hideDockLabels`):** Ẩn nhãn tên app chỉ khi icon đang nằm trong Dock *(đang kiểm chứng trên máy)*.
- **Độ đậm nền (`backgroundAlpha`, `0.10 – 1.00`):** Chỉnh độ mờ đục cho khung nền Dock và Thư mục.
- **Độ bo góc (`cornerRadius`, `0 – 32 pt`):** Chỉnh bán kính bo tròn góc dùng chung cho khung Dock và nền Thư mục.
- **Màu phủ (Tint) (`tintPreset`):** Chọn màu có sẵn (kèm ô màu xem nhanh bên phải) hoặc `Custom Hex`.
- **Mã Hex tùy chỉnh (`customTintHex`):** Nhập mã màu `#RRGGBB` kèm ô xem màu trực tiếp bên phải.
- **Áp dụng bộ icon (`enableIconTheming`):** Bật/tắt việc thay icon từ icon pack (và tự tạo icon ở chế độ `Default`).
- **Thư mục pack (`iconPackName`):** Tên thư mục con bên trong `/Library/HomeGlass9/IconPacks/` (mặc định `SolidGlass`).
- **Xóa cache icon:** Xóa thư mục `/var/mobile/Library/HomeGlass9/Generated` và xả cache icon trên RAM của SpringBoard.
- **Khởi động lại SpringBoard (Respring):** Khởi động lại SpringBoard (`killall -9 SpringBoard`) khi cần nạp lại toàn bộ trạng thái.

---

## Xử lý sự cố

- **Vào Safe Mode (nếu SpringBoard bị treo hoặc văng liên tục):** Tắt nguồn hẳn rồi bật lại máy, trong lúc khởi động giữ phím **Tăng âm lượng (+)** cho đến khi vào màn hình khóa để MobileSubstrate tạm tắt toàn bộ tweak, sau đó mở Cydia gỡ tweak.
- **Gỡ tweak sạch sẽ:**
  - Qua Cydia/Zebra: gỡ `HomeGlass9` (`com.homeglass9.tweak`) và tùy chọn gỡ thêm `HomeGlass9 SolidGlass Icons (152px)` (`com.homeglass9.icons.solidglass`).
  - Qua SSH/Terminal:
    ```bash
    dpkg -r com.homeglass9.tweak
    dpkg -r com.homeglass9.icons.solidglass
    killall -9 SpringBoard
    ```
  - Nếu muốn xóa nốt cấu hình, log và cache tự tạo: xóa `/var/mobile/Library/Preferences/com.homeglass9.prefs.plist`, `/var/mobile/Library/Logs/HomeGlass9.log*` và `/var/mobile/Library/HomeGlass9/Generated`.
- **Đọc file log:**
  ```bash
  cat /var/mobile/Library/Logs/HomeGlass9.log
  ```
  Kiểm tra dòng `HomeGlass9 loaded`, `[HOOK OK]`, `[HOOK SKIPPED]` hoặc `[WARN]`.

---

## Build từ mã nguồn

Dự án sử dụng **Theos** và GitHub Actions (`.github/workflows/build.yml`):

1. Job `build-tweak` chạy trên `ubuntu-22.04`, cài Theos, toolchain LLVM cho Linux và `iPhoneOS9.3.sdk`, tạo stub `liblaunch.tbd` từ `libkeymgr.tbd` nếu SDK thiếu.
2. Biên dịch `ARCHS := armv7` (`TARGET := iphone:clang:latest:9.0`) bằng `make package FINALPACKAGE=1`, kiểm tra nén qua `ar t` và danh sách file qua `dpkg-deb -c`, upload `homeglass9-deb` và `homeglass9-build-log`.
3. Job tùy chọn `build-icon-pack` tải `SolidGlass.tar.gz` từ `ngkoi/26Home-Icons`, chạy `scripts/resize_icons.py --size 152`, đóng gói bằng `dpkg-deb -Zgzip` và upload `homeglass9-icons-solidglass-deb`.

---

## Cấu trúc repo

- `Tweak.xm`: Điểm vào Logos, các hook SpringBoard (`SBDockView`, `SBFolderBackgroundView`, `SBFolderIconBackgroundView`, `SBIconImageView`, `SBRootFolderView`, `SBRootIconListView`, `SBIconView`), làm mới live và lịch dọn cache sau 30 giây.
- `tweak/`: Các mô-đun cốt lõi (`M26Logger`, `M26Preferences`, `M26BlurHelper`, `M26IconManager`, `M26IconStyle`).
- `prefs/`: Bundle cài đặt `HomeGlass9Prefs.bundle` (`M26RootListController`, `M26PreviewCell`, `M26TintColorCell`, `M26SliderCell`, `Resources/Root.plist`, `Resources/Preview/`, `entry.plist`).
- `layout/`: Cấu trúc file đóng gói kèm tweak (`/Library/HomeGlass9/IconPacks/`, plist mặc định).
- `scripts/resize_icons.py`: Công cụ Python (Pillow) thu nhỏ icon pack về `152px` / `76px`.
- `.github/workflows/build.yml`: Cấu hình CI build `.deb` cho iOS 9 (`armv7`).
- `control`, `Makefile`, `HomeGlass9.plist`: Metadata gói Debian, cấu hình build Theos và filter bundle `com.apple.springboard`.
- `AGENTS.md`, `CHANGELOG.md`, `README.md`: Tài liệu kỹ thuật và ghi chú phiên bản.

---

## Credit và liên kết kho mã nguồn

- **HomeGlass9:** Dự án mã nguồn mở độc lập, lấy cảm hứng từ ý tưởng của *26Home* (tác giả *ngkoi*, kho *dylv*), toàn bộ mã nguồn viết riêng bằng Objective-C / Logos *(kho mã nguồn công khai của riêng HomeGlass9 chưa được khai báo URL trong workspace hiện tại)*.
- **Bộ icon SolidGlass & Solstice:** Bản quyền thuộc về **MacVerse** (SolidGlass) và **pawxed** (Solstice), lưu trữ tại kho [https://github.com/ngkoi/26Home-Icons](https://github.com/ngkoi/26Home-Icons).
