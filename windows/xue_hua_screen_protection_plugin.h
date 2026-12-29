#ifndef FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_PLUGIN_H_
#define FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_PLUGIN_H_

#include <flutter/plugin_registrar_windows.h>
#include <windows.h>

#include <memory>
#include <optional>
#include <string>

#include "config/mask_overlay_config.h"
#include "messages.g.h"
#include "overlay/privacy_overlay_window.h"
#include "security/display_affinity_controller.h"

namespace xue_hua_screen_protection {

class XueHuaScreenProtectionPlugin : public flutter::Plugin,
                                     public ScreenProtectionHostApi {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  explicit XueHuaScreenProtectionPlugin(
      flutter::PluginRegistrarWindows *registrar = nullptr);

  ~XueHuaScreenProtectionPlugin() override;

  // Disallow copy and assign.
  XueHuaScreenProtectionPlugin(const XueHuaScreenProtectionPlugin &) = delete;
  XueHuaScreenProtectionPlugin &operator=(
      const XueHuaScreenProtectionPlugin &) = delete;

  // ScreenProtectionHostApi implementation.
  ErrorOr<bool> SetSecureScreen(bool enabled) override;
  ErrorOr<bool> IsSecureScreenEnabled() override;
  ErrorOr<bool> ConfigureAppSwitcherProtection(
      const ScreenProtectionMaskConfigMessage &config) override;
  ErrorOr<bool> ConfigureWebProtection(
      const WebProtectionConfigMessage &config) override;
  ErrorOr<bool> IsScreenBeingRecorded() override;
  ErrorOr<ScreenProtectionStatusMessage> GetProtectionStatus() override;
  ErrorOr<ScreenProtectionCapabilitiesMessage> GetCapabilities() override;
  ErrorOr<bool> ShowPrivacyMask() override;
  ErrorOr<bool> HidePrivacyMask() override;

 private:
  HWND GetMainWindowHandle() const;
  void EnsureClipboardListenerRegistered(HWND hwnd);
  void ReconcilePrivacyMask(const std::string &reason);
  void EmitEvent(ScreenProtectionEventTypeMessage type,
                 const flutter::EncodableMap &metadata = {});

  std::optional<LRESULT> HandleWindowProc(HWND hwnd, UINT message,
                                          WPARAM wparam, LPARAM lparam);

  flutter::PluginRegistrarWindows *registrar_ = nullptr;
  std::unique_ptr<ScreenProtectionFlutterApi> flutter_api_;

  int window_proc_id_ = -1;
  bool clipboard_listener_registered_ = false;
  HWND tracked_hwnd_ = nullptr;

  DisplayAffinityController display_affinity_controller_;
  PrivacyOverlayWindow privacy_overlay_window_;
  MaskOverlayConfig mask_config_;

  bool manual_mask_requested_ = false;
  bool auto_mask_requested_ = false;
  bool is_mask_currently_visible_ = false;
  ULONGLONG last_screenshot_tick_ = 0;
};

}  // namespace xue_hua_screen_protection

#endif  // FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_PLUGIN_H_
