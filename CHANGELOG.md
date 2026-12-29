## 1.2.1

* **Dart & Widgets**:
  * Remove duplicate Flutter-level `didChangeAppLifecycleState` privacy overlay rendering inside `ScreenProtectionScope` so app-switcher and window-blur masking exclusively display a single top-level native/DOM overlay without double-stacking; deduplicate nested `ScreenProtectionScope` recording shields and watermarks to only render on the primary (latest-triggered) onstage scope.
  * Update `ScreenProtectionCoordinator` to enforce monotonic **last-triggered-wins** ordering between imperative `XueHuaScreenProtection.instance` calls and onstage `ScreenProtectionScope` instances, while restoring the imperative baseline once all onstage scopes exit.
  * Dispose `TextPainter` in `ScreenProtectionWatermark` (`_WatermarkPainter.paint`) via `try / finally` to eliminate native `ui.Paragraph` / `TextPainter` memory leaks across repaints.
  * Preserve `null` `title` and `subtitle` values in `ScreenProtectionMaskConfig.toMap()` / `fromMap()` round-trip serialization (fixing `ScreenProtectionMaskConfig.disabled()` equality) and add `clearTitle` / `clearSubtitle` options to `copyWith()`, treating both `null` and `''` as hidden text across all 6 platforms.
* **Web**:
  * Replace deprecated DOM `KeyboardEvent.keyCode` (`44`) check with standard `KeyboardEvent.code == 'PrintScreen'`.
  * Strictly isolate manual `showPrivacyMask()` / `hidePrivacyMask()` state from automatic window-blur / tab-visibility masks, `PrintScreen` 800ms flash timers, and `setSecureScreen(false)` / `configureAppSwitcherProtection` updates.
* **Android**:
  * Remove deprecated `package` attribute from `android/src/main/AndroidManifest.xml`, remove deprecated `java.srcDirs` calls in `android/build.gradle.kts`, and align `android/build.gradle.kts` & `example/android` toolchain versions (`AGP 9.3.1`, `Kotlin 2.4.20`, `Gradle 9.6.0`) to eliminate manifest, DSL, and Flutter dependency build warnings.
  * Preserve active Android 15+ (`API 35+`) `WindowManager` recording state across configuration changes (`onDetachedFromActivityForConfigChanges` -> `onReattachedToActivityForConfigChanges`) to prevent transient `false` drops and duplicate `recordingStarted` emissions on screen rotation; ensure `detachActivity` runs defensively on `onDetachedFromEngine`.
  * Isolate manual `showPrivacyMask()` state from `onActivityResumed` / `onWindowFocusChanged`, re-attach active masks across configuration changes, and preserve empty `title` strings in `MaskOverlayConfig`.
* **iOS**:
  * Replace deprecated `UIScreen.main.isCaptured` (`iOS 16.0` deprecation) with `UIWindowScene`-aware `SecureWindowProtector.isAnyScreenCaptured()` (with `#unavailable(iOS 16.0)` fallback only on iOS 15), avoid accessing `UIApplicationDelegate.window` when `UIWindowScene`s are active, and observe `UIWindow.didBecomeVisibleNotification` for deterministic `UIScene` startup attachment.
  * Isolate manual `showPrivacyMask()` state from `didBecomeActiveNotification` and preserve empty `title` strings in `MaskOverlayConfig`.
* **macOS**:
  * Register the plugin instance via `registrar.publish(instance)` in `XueHuaScreenProtectionPlugin.register(with:)` so `FlutterEngine` invokes `detachFromEngine(for:)` to release polling `Timer`s, `NSMetadataQuery`, notification observers, and overlays on engine teardown.
  * Isolate manual `showPrivacyMask()` state from `didBecomeActiveNotification` / `didBecomeKeyNotification` and preserve empty `title` strings in `MaskOverlayConfig`.
* **Windows**:
  * Prevent headless `ShowPrivacyMask()` calls (before a valid `HWND` exists) from falsely reporting `isMaskCurrentlyVisible == true`, automatically attach pending masks once `HWND` becomes ready, isolate manual `ShowPrivacyMask()` from `WM_ACTIVATE`, and render empty-title overlays (with or without `[LOCKED]` indicator) cleanly in `PrivacyOverlayWindow`.
* **Linux**:
  * Keep focus-out privacy masking armed when `isSecureScreenEnabled` is `true` even after `configureAppSwitcherProtection` disables explicit app-switcher config, prevent headless `showPrivacyMask()` from falsely setting `is_visible = TRUE`, isolate manual `showPrivacyMask()` from `focus-in-event`, and hide empty GTK title/subtitle labels cleanly.

## 1.2.0

* **Dart & Web**:
  * Debounce `PrintScreen` key events (800ms window) in `XueHuaScreenProtectionWeb` to prevent duplicate `ScreenProtectionEventType.screenshotTaken` emissions on browsers firing both `keydown` and `keyup`.
  * Guard background async synchronization paths in `ScreenProtectionScope` (`_refreshRecordingState`) and `ScreenProtectionCoordinator` (`_reconcileSafely`) against `MissingPluginException` / `PlatformException` without altering imperative API error semantics.
* **Android**:
  * Invalidate and rebuild cached privacy mask views when `configureAppSwitcherProtection` updates configuration while hidden, and clean up overlay views and `RenderEffect` on `detachActivity`.
  * Disable fallback `MediaStore` screenshot observation on Android 14+ (API 34+) when `Activity.ScreenCaptureCallback` is registered; filter `MediaStore` URIs on API < 34 by `DISPLAY_NAME` / `RELATIVE_PATH` / `DATA` to prevent false positives from ordinary image saves.
  * Split Android 15+ `WindowManager.addScreenRecordingCallback` and `DisplayManager` virtual-display recording flags so display callbacks no longer overwrite active API 35 recording state.
  * Refactor Android native sources into a strict one-type-per-file layered architecture (`config/`, `overlay/`, `monitor/`) and migrate `XueHuaScreenProtectionPluginTest.kt` to Pigeon `ScreenProtectionHostApi`.
* **iOS**:
  * Rebuild or invalidate hidden `privacyOverlayView` on mask config updates, enforce `protectOnWindowBlur` on `willResignActiveNotification`, add `didEnterBackgroundNotification` masking, and release observers, overlays, and weak window references on `detachFromEngine`.
  * Refactor iOS Swift sources into a strict one-type-per-file layered architecture (`Config/`, `Security/`, `Overlay/`, `Monitor/`) and migrate `example/ios/RunnerTests/RunnerTests.swift` to Pigeon `ScreenProtectionHostApi`.
* **macOS**:
  * Invalidate hidden privacy overlays on config updates, implement `detachFromEngine(for:)` cleanup for timers, observers, `NSMetadataQuery`, and overlays, prevent premature `kMDItemIsScreenCapture` / clipboard false positives, and honor `protectOnWindowBlur`.
  * Refactor macOS Swift sources into a strict one-type-per-file layered architecture (`Config/`, `Security/`, `Overlay/`, `Monitor/`) and migrate `example/macos/RunnerTests/RunnerTests.swift` to Pigeon `ScreenProtectionHostApi`.
* **Windows**:
  * Apply pending `DisplayAffinityController` state on `WM_ACTIVATE` / first valid `HWND`, fix `std::max` `LONG` type alignment in `PrivacyOverlayWindow`, add `PRIVATE` include directories in `windows/CMakeLists.txt`, and migrate `windows/test/xue_hua_screen_protection_plugin_test.cpp` to Pigeon `ScreenProtectionHostApi`.
  * Refactor Windows C++ sources into a strict one-type-per-file layered architecture (`config/`, `security/`, `overlay/`).
* **Linux**:
  * Sync `gtk_privacy_overlay_apply_styles` on config updates, ensure signal and timeout cleanup on `dispose` and `configureAppSwitcherProtection`, add `PRIVATE` include directories in `linux/CMakeLists.txt`, and refactor Linux GObject C/C++ sources into a strict one-type-per-file layered architecture (`config/`, `capabilities/`, `overlay/`).
* **Example App**:
  * Rewrite `example/` using `xue_hua_adaptive_sliding_layout` (`^3.6.3`), `signal_wire` (`^1.1.0`), and `xue_hua_file_operations` (`^1.7.1`) with three navigation branches (`/protection`, `/vault`, `/monitor`), full file-vault import/preview flow, and updated widget tests.
* **Verification**:
  * Verified across all 6 platforms: `dart analyze` & `flutter test` (root and example), Android Gradle `testDebugUnitTest`, iOS & macOS `swiftc` module + unit-test typecheck, Web `flutter build web`, and Linux & Windows C/C++ compilation under `clang++ -std=c++17 -Wall -Wextra -Werror`.

## 1.1.0

* Replace `plugin_platform_interface` and manual `MethodChannel` / `EventChannel` string-map serialization with strongly-typed **Pigeon (`^30.0.4`)** code generation (`pigeons/messages.dart`, `ScreenProtectionHostApi`, and `ScreenProtectionFlutterApi`).
* Redesign and refactor `lib/` to remove legacy `*_platform_interface.dart` and `*_method_channel.dart` files and patterns, introducing a clean `ScreenProtectionBackend` contract (`lib/src/screen_protection_backend.dart`), internal `PigeonScreenProtectionBackend` bridge (`lib/src/pigeon/pigeon_screen_protection_backend.dart`), and isolated generated code (`lib/src/pigeon/messages.g.dart`) without leaking Pigeon DTOs into public APIs or domain models.
* Refactor Android (`Kotlin`), iOS (`Swift`), macOS (`Swift`), Windows (`C++`), and Linux (`GObject C/C++`) native plugin implementations to implement Pigeon's generated `ScreenProtectionHostApi` interface and stream real-time security events through `ScreenProtectionFlutterApi`, and update `XueHuaScreenProtectionWeb` to implement `ScreenProtectionBackend`.
* Remove the `plugin_platform_interface` dependency while preserving backward compatibility for all public Dart APIs (`XueHuaScreenProtection`, `ScreenProtectionScope`, `ScreenProtectionWatermark`, `ScreenProtectionMaskConfig`, `WebProtectionConfig`, `ScreenProtectionStatus`, `ScreenProtectionCapabilities`, `ScreenProtectionEvent`).
* Verify compilation across macOS, iOS (Simulator), Android, and Web, run unit/widget and macOS `integration_test` suites, and verify Windows (`C++17`) and Linux (`GObject C++14/17`) native sources under Clang (`-Wall -Wextra -Werror`) with zero warnings and zero errors.

## 1.0.6

* Fix `ScreenProtectionScope` leaving screen protection or app-switcher privacy mask (`configureAppSwitcherProtection`) active after the protected page is disposed or navigated away from.
* Add `ScreenProtectionCoordinator` to coordinate declarative `ScreenProtectionScope` instances with imperative `XueHuaScreenProtection.instance` baseline state and serialize async platform channel updates across overlapping route transitions (`Protected Page A -> Protected Page B`).
* Automatically detect route coverage and offstage states across standard `Navigator`, nested navigators, `IndexedStack` / `Visibility`, `Offstage`, and multi-column sliding pane routers (`xue_hua_adaptive_sliding_layout`), immediately releasing protection when covered by an opaque route or slid off-viewport while keeping protection active underneath non-opaque dialogs/sheets and restoring it on `pop`.
* Gate `ScreenProtectionScope` `onScreenshotTaken`, `onRecordingStateChanged`, and background shield overlays on onstage visibility, and re-sync `isScreenBeingRecorded()` when returning onstage.
* Harden Android, iOS, macOS, Linux, and Web native/DOM state synchronization on rapid `setSecureScreen` and `configureAppSwitcherProtection` enable/disable transitions.

## 1.0.5

* Example: expand `integration_test` coverage for blur mask, `setSecureScreen`, `ScreenProtectionWatermark`, and `ScreenProtectionScope`; add official `test_driver/integration_test.dart` driver.
* Verified green on iOS simulators ios17/18/26/27 (`flutter drive` + integration_test); `flutter analyze` clean; Xcode build with zero warnings.

## 1.0.4

* Android: tighten screen-recording heuristics to name-based virtual/mirror displays only (avoids false positives on emulators / multi-display OEMs that previously treated every non-presentation secondary display as recording).
* Android: hide privacy overlay with `View.GONE` instead of removing it (matches Linux/macOS/iOS; avoids thrashing the view hierarchy under rapid Driver show/hide).
* Example: flutter_driver and integration_test assert Android capabilities against the *device* platform (so Mac-hosted emulator drives work); include API-level blur / limitations checks.
* Verified green on Android emulators API 28/30/34/36 (`xhsp_*`): flutter_driver ×9 and integration_test ×3 each; `flutter analyze` clean.

## 1.0.3

* macOS: real screen-recording heuristics via `CGWindowListCopyWindowInfo` and capture helper apps (was only `screencaptureui`); clipboard screenshot UTIs via pasteboard polling.
* macOS / iOS: hide privacy overlay without destroying the native view (Driver-friendly, matches Linux).
* Example: set `version` to clear iOS build name/number warnings; extend flutter_driver and integration_test with macOS/iOS capability assertions.
* Verified green on macOS (unit, integration_test, flutter_driver ×9) and iOS simulator smoke (integration_test).

## 1.0.2

* Linux: real privacy overlay for app-switcher / focus-out masking; secure-screen enables mask fallback and cleanly undoes it on disable; focus-out debounce; hide overlay without destroying (fixes Flutter Driver input).
* `ScreenProtectionScope` applies native configuration after the first frame to avoid route-push frame-sync hangs.
* Example: Flutter Driver suite (`example/test_driver`) covering secure screen, privacy mask, scoped vault, web config; UI ValueKeys and navigator helpers for reliable automation.
* Verified green on Linux and Windows: unit, integration_test, and flutter_driver (9 cases).

## 1.0.1

* Shortened `pubspec.yaml` `description` to meet pub.dev length guidance (60–180 characters).
* Compatible with CMake 4.x by bumping example googletest to v1.15.2 (fixes Windows/Linux `Unable to generate build files`).
* Lazily initialize `MethodChannel` / default plugin instance to avoid early binding issues.
* Replace deprecated Material imports in tests.

## 1.0.0

* Initial stable release of `xue_hua_screen_protection` by Matkurban (`3496354336@qq.com`).
* Implemented cross-platform hardware anti-screenshot and anti-screen-recording (`enableSecureScreen`, `disableSecureScreen`, `setSecureScreen`) across Android (`FLAG_SECURE`), iOS (secure `UITextField` canvas layer), macOS (`NSWindow.sharingType = .none`), and Windows (`SetWindowDisplayAffinity` with `WDA_EXCLUDEFROMCAPTURE` / `WDA_MONITOR`).
* Added real-time screenshot and screen recording detection (`onScreenCaptured`, `onScreenRecordingChanged`, `onProtectionEvent`) supporting Android 14+ `ScreenCaptureCallback`, Android 15+ `addScreenRecordingCallback`, iOS `userDidTakeScreenshotNotification` & `UIScreen.capturedDidChangeNotification`, macOS `NSMetadataQuery`, Windows `WM_CLIPBOARDUPDATE` / `VK_SNAPSHOT`, and Web shortcut interception.
* Added configurable app-switcher and inactive-window privacy masks (`configureAppSwitcherProtection`, `ScreenProtectionMaskConfig`) with native frosted blur (`RenderEffect`, `UIVisualEffectView`, `NSVisualEffectView`, CSS `backdrop-filter`) and solid shield styles across all 6 platforms.
* Added Web browser hardening (`configureWebProtection`, `WebProtectionConfig`) including `@media print` suppression, context-menu blocking, drag/select prevention, and capture shortcut interception.
* Added `ScreenProtectionWatermark` widget for tiled diagonal anti-camera-leak watermarks and `ScreenProtectionScope` widget for route-scoped declarative protection.
* Added `getCapabilities()` and `getProtectionStatus()` for runtime platform capability inspection.
* Shipped standard package skill under `skills/xue-hua-screen-protection-usage/SKILL.md`.
