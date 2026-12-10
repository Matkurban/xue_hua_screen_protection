#ifndef FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_PRIVACY_OVERLAY_WINDOW_H_
#define FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_PRIVACY_OVERLAY_WINDOW_H_

#include <windows.h>

#include "config/mask_overlay_config.h"

namespace xue_hua_screen_protection {

class PrivacyOverlayWindow {
 public:
  PrivacyOverlayWindow() = default;
  ~PrivacyOverlayWindow();

  PrivacyOverlayWindow(const PrivacyOverlayWindow &) = delete;
  PrivacyOverlayWindow &operator=(const PrivacyOverlayWindow &) = delete;

  void UpdateConfig(const MaskOverlayConfig &config);
  void Show(HWND parent_hwnd);
  void Hide();
  void UpdateLayout(HWND parent_hwnd);
  void Destroy();

 private:
  void EnsureCreated(HWND parent_hwnd);
  static LRESULT CALLBACK OverlayWndProc(HWND hwnd, UINT message, WPARAM wparam,
                                         LPARAM lparam);

  HWND overlay_hwnd_ = nullptr;
  MaskOverlayConfig config_;
};

}  // namespace xue_hua_screen_protection

#endif  // FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_PRIVACY_OVERLAY_WINDOW_H_
