# HomeGlass9

**Phiên bản hiện tại:** `v0.1.0`  
Nền mờ bo góc cho Dock/Thư mục và tùy biến icon theo phong cách hiện đại dành cho iPad cũ chạy iOS 9.

> **English Summary:**  
> **HomeGlass9 (v0.1.0)** is an independent, from-scratch Objective-C/Logos jailbreak tweak for legacy **iOS 9.x `armv7` iPads** (rootful). Inspired by the look of *26Home*, it uses lightweight iOS 9 `UIVisualEffectView` blur (no real Liquid Glass shaders), rounded Dock and Folder backgrounds, optional icon packs (`SolidGlass`), background Core Graphics icon styling in `Default` mode, persistent on-disk caching, and a live-preview PreferenceLoader pane.

---

## Giới thiệu

**HomeGlass9** *(trước đây là Mini26Home)* là dự án mã nguồn mở độc lập, được viết lại hoàn toàn bằng Objective-C / Logos cho Theos. Dự án lấy cảm hứng từ phong cách giao diện của **26Home** (tác giả *ngkoi*, kho *dylv*), nhưng **không liên kết** và **không sử dụng mã nguồn** của 26Home (mã nguồn gốc không công khai).

Vì các dòng iPad đời cũ chạy iOS 9 có phần cứng GPU hạn chế và chỉ có **512 MB RAM**, HomeGlass9 không mô phỏng hiệu ứng Liquid Glass thật mà sử dụng `UIVisualEffectView` / `UIBlurEffect` có sẵn trên iOS 9 kết hợp giới hạn cache và thu nhỏ ảnh qua `ImageIO`.

---

## Tính năng (v0.1.0)

Các tính năng dưới đây được xác nhận trực tiếp từ mã nguồn hiện tại (`Tweak.xm`, `tweak/`, `prefs/`):

- **Nền mờ bo góc cho Dock và Thư mục:**
  - Hook `SBDockView` để tạo khung nền mờ bo góc thụt lề (`12pt × 8pt`) bên trong Dock.
  - Hook `SBFolderBackgroundView` cho nền Thư mục khi mở và `SBFolderIconBackgroundView` cho khung thu nhỏ của Thư mục ngoài màn hình chính (dùng `UIView` bán trong suốt bo góc để tránh tạo nhiều `UIVisualEffectView`).
  - Dùng chung một thông số **Độ bo góc** (`0 – 32 pt`) cho cả Dock và Thư mục (icon Thư mục giới hạn tối đa `35%` cạnh nhỏ).
- **4 chế độ giao diện:**
  - **Default** *(chế độ chính, mặc định)*: dùng `UIBlurEffectStyleLight`.
  - **Dark *(không hỗ trợ nhiều app)***: dùng `UIBlurEffectStyleDark`.
  - **Clear *(không hỗ trợ nhiều app)***: tắt `UIVisualEffectView`, dùng lớp kính trong suốt alpha thấp với 2 biến thể `ClearLight` và `ClearDark`.
  - **Tinted *(không hỗ trợ nhiều app)***: dùng `UIBlurEffectStyleLight` kèm lớp phủ màu từ bảng màu có sẵn hoặc mã Hex (`#RRGGBB`).
- **Tự bảo vệ khi thiếu RAM:** Khi nhận `UIApplicationDidReceiveMemoryWarningNotification` mà tweak đang ở chế độ khác `Default`, tweak tự xóa các cache trên RAM, ghi log `[WARN]` và tự chuyển về `Default` cho phiên hiện tại.
- **Hỗ trợ Icon Pack (`SolidGlass`) & tự tạo icon ở chế độ Default:**
  - Tìm icon theo thứ tự trong `/Library/HomeGlass9/IconPacks/<TênPack>/<Theme>/`: `<bundleID>.png` -> `<bundleID>-large.png`.
  - Đọc và thu nhỏ trực tiếp về kích thước hiển thị (`152px` cho `@2x`, `76px` cho `@1x`) bằng `ImageIO`, lưu trên `NSCache` giới hạn dung lượng. (Ở chế độ `Tinted`, icon có sẵn trong thư mục `Light/` của pack cũng được phủ màu tint qua `CGContext`).
  - **Chỉ ở chế độ `Default`**: nếu app chưa có trong icon pack và tùy chọn **Áp dụng bộ icon** đang bật, tweak tự render icon kiểu iOS 26 bằng Core Graphics (`M26IconStyle`) trên luồng nền tuần tự theo nhu cầu khi icon xuất hiện (trong lúc chờ vẫn trả icon gốc để không chặn main thread, dùng `NSMutableSet` tránh xử lý trùng `bundleID`).
  - Ở `Dark`, `Clear`, `Tinted`: không tự render; chỉ dùng icon pack theo theme nếu có, ngược lại giữ icon gốc.
- **Cache icon bền & tự dọn rác:**
  - Ảnh tự render được lưu thành PNG tại `/var/mobile/Library/HomeGlass9/Generated/v1/Default/`.
  - Sau khi SpringBoard khởi động khoảng **30 giây**, tweak chạy ở luồng nền ưu tiên thấp để lấy danh sách bundle ID các app đang cài và gọi `pruneCacheKeepingBundleIDs:` xóa ảnh của app đã gỡ (bỏ qua nếu lấy danh sách thất bại hoặc rỗng).
- **Trang cài đặt & Nhật ký:**
  - Tích hợp trong **Cài đặt** qua `PreferenceLoader` với khung **Xem trước** trực tiếp, nút **Xóa cache icon** và nút **Respring**; thay đổi được lưu qua `CFPreferences` và áp dụng ngay không cần respring qua Darwin notification.
  - Ghi log có xoay vòng (tối đa ~512 KB, giữ 1 file `.log.1`) tại `/var/mobile/Library/Logs/HomeGlass9.log`.

### Chưa kiểm chứng / Chưa có trong code v0.1.0
- **Nâng/hạ vị trí Dock lên/xuống** và **ẩn tên app chỉ trong Dock**: *không có* trong mã nguồn hiện tại (`v0.1.0` chỉ tạo khung nền bo góc thụt lề bên trong `SBDockView`, chưa có hook dịch chuyển Dock hay ẩn nhãn icon).
- Các hook/selector private của SpringBoard iOS 9 và API hệ thống dùng để cập nhật icon/dọn cache đều đang gắn chú thích `// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9` trong `Tweak.xm` (`SBDockView._backgroundView`, `SBFolderBackgroundView._blurView`, `SBIconImageView updateImageAnimated:`, `SBIcon applicationBundleID`/`nodeIdentifier`, `LSApplicationWorkspace allInstalledApplications`, `SBIconController`/`SBIconModel leafIcons`).
- Cơ chế tự render icon ở chế độ `Default`, dọn cache sau 30 giây, nút `Xóa cache icon` và tự hạ về `Default` khi nhận cảnh báo thiếu RAM mới được bổ sung vào mã nguồn và cần kiểm chứng thực tế trên máy sau khi build.

---

## Thiết bị và phần mềm hỗ trợ

- **Hệ điều hành:** iOS 9.x (`firmware >= 9.0`, `firmware << 10.0`), jailbreak dạng **rootful** (MobileSubstrate).
- **Kiến trúc:** **`armv7` (32-bit)**. Theo cấu hình dự án, nhóm máy mục tiêu là các iPad 32-bit dừng ở iOS 9 (như iPad 2, iPad 3, iPad 4, iPad mini 1).
- **Thiết bị đã kiểm chứng thực tế:** **iPad chạy iOS 9.3.5** *(các đời máy và bản iOS 9.x khác chưa được kiểm chứng thực tế)*.
- **Không hỗ trợ:**
  - iOS 10 trở lên.
  - Kiến trúc `arm64`.
  - Jailbreak `rootless` hoặc `roothide`.
- **Lý do chỉ build `armv7`:** Các mẫu iPad mục tiêu đều chạy kiến trúc `armv7`; ngoài ra `iPhoneOS9.3.sdk` trên toolchain Linux của GitHub Actions gặp lỗi thiếu symbol `__Unwind_Resume` khi link `arm64`, còn Xcode mới trên `macos-latest` đã ngừng hỗ trợ `armv7`.

---

## Phụ thuộc

Khai báo trong file `control`:
- `mobilesubstrate`
- `preferenceloader`
- `firmware (>= 9.0)`
- `firmware (<< 10.0)`

---

## Cài đặt

1. Tải file `.deb` từ artifact **`homeglass9-deb`** (`com.homeglass9.tweak`) trong GitHub Actions.
2. *(Tùy chọn)* Nếu muốn dùng thêm bộ icon có sẵn cho nhiều app/chế độ khác, tải thêm gói **`homeglass9-icons-solidglass-deb`** (`com.homeglass9.icons.solidglass`).
   - **Lưu ý đóng gói:** Các file `.deb` của dự án được ép nén bằng **`gzip`** (`dpkg-deb -Zgzip`) vì `dpkg` trên iOS 9 không hỗ trợ `zstd` (`.tar.zst`).
3. Cài đặt file `.deb` qua Filza, iFile hoặc SSH (`dpkg -i <tên_file>.deb`) rồi Respring.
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

Mở **Cài đặt -> HomeGlass9**. Toàn bộ thiết lập dưới đây được áp dụng ngay cho SpringBoard mà không cần respring:

- **Xem trước:** Khung mô phỏng Dock (kèm 6 icon mẫu), Thư mục và nền gradient, cập nhật trực tiếp theo chế độ, độ đậm nền, độ bo góc và màu Tint đang chọn.
- **Bật HomeGlass9 (`enabled`):** Công tắc bật hoặc tắt toàn bộ hiệu ứng của tweak.
- **Chế độ (`mode`):** Chọn giữa `Default`, `Dark (không hỗ trợ nhiều app)`, `Clear (không hỗ trợ nhiều app)`, `Tinted (không hỗ trợ nhiều app)`. Khi chọn `Clear`, dòng chọn phụ **`ClearLight` / `ClearDark` (`clearVariant`)** sẽ tự hiện ngay bên dưới.
- **Độ đậm nền (`backgroundAlpha`, `0.10 – 1.00`):** Chỉnh độ mờ đục cho khung nền Dock và Thư mục (kéo trực tiếp có hiển thị giá trị).
- **Độ bo góc (`cornerRadius`, `0 – 32 pt`):** Chỉnh bán kính bo tròn góc cho khung Dock và nền Thư mục.
- **Màu phủ (Tint) (`tintPreset`):** Chọn một màu có sẵn (kèm ô màu xem nhanh) hoặc chọn `Custom Hex` để dùng mã màu tự nhập.
- **Mã Hex tùy chỉnh (`customTintHex`):** Nhập mã màu `#RRGGBB`; khi nhập đúng 6 ký tự Hex, khung Xem trước và ô màu cập nhật ngay (nếu nhập sai sẽ giữ nguyên màu hợp lệ gần nhất).
- **Áp dụng bộ icon (`enableIconTheming`):** Bật/tắt việc thay icon từ icon pack (và tự tạo icon ở chế độ `Default`).
- **Thư mục pack (`iconPackName`):** Tên thư mục con bên trong `/Library/HomeGlass9/IconPacks/` (mặc định `SolidGlass`).
- **Xóa cache icon:** Gọi `[M26IconStyle clearCache]` để xóa thư mục `/var/mobile/Library/HomeGlass9/Generated` và yêu cầu SpringBoard xả cache RAM để vẽ lại icon.
- **Khởi động lại SpringBoard (Respring):** Hiện hộp thoại xác nhận và khởi động lại SpringBoard (`killall -9 SpringBoard`) khi cần nạp lại toàn bộ trạng thái.

---

## Hiệu năng và hạn chế

- **Giới hạn phần cứng 512 MB RAM:** Mã nguồn giới hạn số lượng `UIVisualEffectView`, thu nhỏ ảnh khi giải mã qua `ImageIO`, giới hạn `NSCache` (`48` icon pack / `64` icon tự render, ~8 MB mỗi cache) và xả cache khi thiếu RAM. Hiện **chưa có số liệu đo hiệu năng định lượng** trên từng đời máy.
- **Độ phủ của các chế độ phụ:** `Dark`, `Clear`, `Tinted` phụ thuộc hoàn toàn vào số lượng icon có sẵn trong icon pack; các app không có trong pack sẽ giữ nguyên icon gốc.
- **Xung đột với trình đổi theme khác:** Nếu trên máy đang cài Snowboard, Anemone hoặc WinterBoard, nên **tắt phần theme icon** của các tweak đó khi bật **Áp dụng bộ icon** trong HomeGlass9 để tránh xung đột hook `SBIconImageView`.
- **Phụ thuộc class SpringBoard iOS 9:** Các hook được bảo vệ bằng `NSClassFromString` và `instancesRespondToSelector:`; nếu tên class hoặc selector khác trên phiên bản iOS 9.x khác, hook đó sẽ tự bỏ qua và ghi `[HOOK SKIPPED]` vào log.

---

## Xử lý sự cố

- **Vào Safe Mode (nếu SpringBoard bị treo hoặc văng liên tục):** Khởi động lại máy (hoặc nhấn giữ nút Nguồn + Home để tắt nóng rồi bật lại), trong lúc máy khởi động hãy giữ phím **Tăng âm lượng (+)** cho đến khi vào màn hình khóa để MobileSubstrate tạm tắt toàn bộ tweak, sau đó mở Cydia gỡ tweak.
- **Gỡ tweak sạch sẽ:**
  - Qua Cydia: gỡ `HomeGlass9` (`com.homeglass9.tweak`) và tùy chọn gỡ thêm `HomeGlass9 SolidGlass Icons (152px)` (`com.homeglass9.icons.solidglass`).
  - Qua SSH/Terminal:
    ```bash
    dpkg -r com.homeglass9.tweak
    dpkg -r com.homeglass9.icons.solidglass
    killall -9 SpringBoard
    ```
  - Nếu muốn xóa nốt file cấu hình, log và cache tự tạo còn lại: xóa `/var/mobile/Library/Preferences/com.homeglass9.prefs.plist`, `/var/mobile/Library/Logs/HomeGlass9.log*` và `/var/mobile/Library/HomeGlass9/Generated`.
- **Đọc file log:** Mở bằng Filza hoặc qua SSH:
  ```bash
  cat /var/mobile/Library/Logs/HomeGlass9.log
  ```
  Tìm dòng `HomeGlass9 loaded`, `[HOOK OK]`, `[HOOK SKIPPED]` hoặc `[WARN]` để xác định trạng thái từng hook.
- **Xóa cache icon:** Bấm nút **Xóa cache icon** trong **Cài đặt -> HomeGlass9**, hoặc xóa trực tiếp thư mục `/var/mobile/Library/HomeGlass9/Generated`.

---

## Build từ mã nguồn

Dự án sử dụng **Theos** và tự động build qua GitHub Actions (`.github/workflows/build.yml`):

1. Job `build-tweak` chạy trên `ubuntu-22.04`, cài Theos, toolchain LLVM cho Linux và tải `iPhoneOS9.3.sdk`.
2. Bước **Patch SDK** kiểm tra `/usr/lib/system/` và tạo stub `liblaunch.tbd` từ `libkeymgr.tbd` nếu SDK thiếu để tránh lỗi linker.
3. Biên dịch `ARCHS := armv7` (`TARGET := iphone:clang:latest:9.0`) bằng `make package FINALPACKAGE=1`, kiểm tra danh sách nén bằng `ar t` và nội dung gói bằng `dpkg-deb -c`, sau đó upload các artifact `homeglass9-deb` và `homeglass9-build-log` (`build.log`, `sdk-system-listing.txt`, `deb-contents.txt`).
4. Job tùy chọn `build-icon-pack` tải `SolidGlass.tar.gz`, chạy `scripts/resize_icons.py --size 152`, đóng gói bằng `dpkg-deb -Zgzip` và kiểm tra không có thành phần `.zst`/`.xz` trước khi upload `homeglass9-icons-solidglass-deb`.

---

## Cấu trúc repo

- `Tweak.xm`: Điểm vào Logos, các hook SpringBoard (`SBDockView`, `SBFolderBackgroundView`, `SBFolderIconBackgroundView`, `SBIconImageView`), xử lý làm mới live và lịch dọn cache sau khi khởi động 30 giây.
- `tweak/`: Các mô-đun cốt lõi (`M26Logger`, `M26Preferences`, `M26BlurHelper`, `M26IconManager`, `M26IconStyle`).
- `prefs/`: Bundle cài đặt `HomeGlass9Prefs.bundle` (`M26RootListController`, `M26PreviewCell`, `M26TintColorCell`, `Resources/Root.plist`, `Resources/Preview/`, `entry.plist`).
- `layout/`: Cấu trúc file đóng gói kèm tweak (`/Library/HomeGlass9/IconPacks/`, plist mặc định).
- `scripts/resize_icons.py`: Công cụ Python (Pillow) thu nhỏ icon pack về `152px` / `76px`.
- `.github/workflows/build.yml`: Cấu hình CI build `.deb` cho iOS 9 (`armv7`).
- `control`, `Makefile`, `HomeGlass9.plist`: Metadata gói Debian, cấu hình build Theos và filter bundle `com.apple.springboard`.
- `AGENTS.md`, `CHANGELOG.md`, `README.md`: Tài liệu kỹ thuật và ghi chú phiên bản.

---

## Changelog

### v0.1.0
- Nền mờ bo góc dùng `UIVisualEffectView` cho Dock và Thư mục mở; nền bán trong suốt nhẹ cho icon Thư mục.
- 4 chế độ giao diện (`Default` là chính; `Dark`, `Clear`, `Tinted` gắn nhãn không hỗ trợ nhiều app) kèm tự hạ về `Default` khi nhận cảnh báo thiếu RAM.
- Hỗ trợ icon pack (`SolidGlass`) thu nhỏ qua `ImageIO` và tự tạo icon kiểu iOS 26 ở chế độ `Default` với cache PNG trên đĩa và tự dọn sau 30 giây khi khởi động.
- Trang cài đặt có khung Xem trước trực tiếp, áp dụng không cần respring, nút Xóa cache icon, nút Respring và log xoay vòng tại `/var/mobile/Library/Logs/HomeGlass9.log`.

*(Xem chi tiết tại [CHANGELOG.md](CHANGELOG.md).)*

---

## Lộ trình dự kiến cho v0.2 *(dự kiến, chưa cam kết)*

- Cải thiện thuật toán và độ hoàn thiện của trình tạo icon (`M26IconStyle`).
- Bổ sung/mở rộng cơ chế tô màu icon cho chế độ `Tinted`.
- Nghiên cứu bộ icon riêng cho các ứng dụng hệ thống.

---

## Credit và lưu ý bản quyền

- Bộ icon **SolidGlass** thuộc bản quyền của **MacVerse**; bộ icon **Solstice** thuộc bản quyền của **pawxed** (lưu trữ tại kho [ngkoi/26Home-Icons](https://github.com/ngkoi/26Home-Icons)).
- **HomeGlass9** lấy cảm hứng từ ý tưởng của *26Home* (tác giả *ngkoi*, kho *dylv*), toàn bộ mã nguồn tweak được viết độc lập.
