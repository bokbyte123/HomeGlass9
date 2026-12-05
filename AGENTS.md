# HomeGlass9 — Engineering Constraints & Guidelines (AGENTS.md)

This document defines **mandatory technical constraints** for all future changes to `HomeGlass9`. Every contributor or coding agent modifying this repository MUST follow these rules strictly.

## 1. Target OS & Jailbreak Architecture
- **iOS 9.x ONLY** (`firmware >= 9.0`, `firmware << 10.0`). Designed for legacy iPads capped at iOS 9 (iPad 2, iPad 3, iPad 4, iPad mini 1, etc.).
- **Rootful jailbreak ONLY** (never configure `THEOS_PACKAGE_SCHEME = rootless` or `roothide`).
  - Dynamic libraries: `/Library/MobileSubstrate/DynamicLibraries/`
  - Preference bundles: `/Library/PreferenceBundles/`
  - PreferenceLoader entries: `/Library/PreferenceLoader/Preferences/`
  - Logs & prefs: `/var/mobile/Library/Logs/HomeGlass9.log`, `/var/mobile/Library/Preferences/com.homeglass9.prefs.plist`
  - Icon packs: `/Library/HomeGlass9/IconPacks/<PackName>/<Theme>/`
- **Build Target & Archs**:
  - `TARGET = iphone:clang:latest:9.0`
  - `ARCHS = armv7` ONLY (target devices—iPad 2, iPad 3, iPad 4, iPad mini 1—are all 32-bit `armv7`, and `iPhoneOS9.3.sdk` on the GitHub Actions Linux toolchain fails to link `arm64` due to `Undefined symbols for architecture arm64: "__Unwind_Resume"`).

## 2. Language & API Restrictions
- **Objective-C / Logos ONLY**. Do NOT add Swift files or Swift bridging.
- **NO iOS 10+ APIs**. Forbidden examples include (non-exhaustive):
  - `UIBlurEffectStyleRegular`, `UIBlurEffectStyleProminent` (iOS 10+) — ONLY `UIBlurEffectStyleExtraLight`, `UIBlurEffectStyleLight`, `UIBlurEffectStyleDark` are allowed.
  - `UIFeedbackGenerator` / `UIImpactFeedbackGenerator` (iOS 10+)
  - `UIGraphicsImageRenderer` (iOS 10+) — use `UIGraphicsBeginImageContextWithOptions` or CoreGraphics.
  - `CALayer.maskedCorners` / `CACornerMask` (iOS 11+) — use `layer.cornerRadius` + `clipsToBounds = YES` (or `CAShapeLayer` mask).
  - `os_log` / `<os/log.h>` (iOS 10+) — use `M26Logger`.

## 3. 512 MB RAM & Legacy GPU Budget
- Minimize overlapping `UIVisualEffectView` instances.
  - Use **at most 1 cached `UIVisualEffectView`** for the Dock (`SBDockView`) and **at most 1 cached `UIVisualEffectView`** for the open Folder background (`SBFolderBackgroundView`).
  - Do **NOT** instantiate live `UIVisualEffectView` instances inside individual home-screen folder icons (`SBFolderIconBackgroundView`); use a lightweight translucent rounded `UIView` instead.
- **Cache and reuse** blur views across `layoutSubviews` passes (never allocate a new `UIVisualEffectView` inside `layoutSubviews`).
- **Never animate `alpha` directly on `UIVisualEffectView`** — wrap it in a container `UIView` and animate the container's `alpha` instead.
- Always set `layer.shadowPath` (`UIBezierPath`) whenever adding drop shadows.
- Decode icon PNGs at exact display pixel size (`152px` for `@2x`, `76px` for `@1x`) via ImageIO `CGImageSourceCreateThumbnailAtIndex` with `kCGImageSourceShouldCache = NO`. Never load full-size packs into RAM; clear `NSCache` on `UIApplicationDidReceiveMemoryWarningNotification` (and if in a non-`Default` mode, fall back to `Default` for the current session with a `[WARN]` log).

## 4. Safe SpringBoard Hooking (Zero Guessing Policy)
- **Never guess private iOS 9 SpringBoard class or method names silently.**
- Mark any unverified private class/selector/ivar hook with:
  `// CẦN KIỂM TRA BẰNG HEADER DUMP iOS 9`
- Every hook group MUST verify class existence with `NSClassFromString(...)` AND method existence with `instancesRespondToSelector:` inside `%ctor` before calling `%init(...)`.
- Private KVC lookups (`valueForKey:`) MUST be wrapped in `@try / @catch` so mismatched ivar names on iOS 9.0–9.3.6 log a diagnostic warning instead of crashing SpringBoard into Safe Mode.

## 5. Logging & Diagnostics
- Write logs to `/var/mobile/Library/Logs/HomeGlass9.log` with `YYYY-MM-DD HH:MM:SS.mmm` timestamps.
- Rotate automatically when the file exceeds ~512 KB (`.log` -> `.log.1`).
- Measure critical paths (pref reload, icon downsample, dock/folder layout) with `M26TimerStart()` / `M26LogPerf(...)`.

## 6. v0.1 Scope Guard
Keep v0.1 strictly limited to:
1. PreferenceLoader settings (live preview cell, enable toggle, 4 appearance modes with `Dark`/`Clear`/`Tinted` labeled as not supporting many apps, blur/background alpha, tint color + swatch + custom hex, corner radius, icon pack toggle/name, `Xóa cache icon` button, `Respring` button) using `CFPreferences` + Darwin notification.
2. 4 appearance modes: `Default` (primary/default), `Dark`, `Clear` (`ClearLight`/`ClearDark`), `Tinted`.
3. Rounded blurred backgrounds for Dock (inset `12pt × 8pt` pill inside `SBDockView`) and Folders (`SBFolderBackgroundView`, `SBFolderIconBackgroundView`).
4. Icon bundleID -> PNG mapping from `/Library/HomeGlass9/IconPacks/<Pack>/<Theme>/` (fallback order: `<bundleID>.png`, `<bundleID>-large.png`), plus `Default`-mode-only lazy background icon styling (`M26IconStyle`) cached at `/var/mobile/Library/HomeGlass9/Generated/` with startup pruning (`pruneCacheKeepingBundleIDs:`). No batch rendering at startup; `Dark`/`Clear`/`Tinted` do not auto-render missing icons.
