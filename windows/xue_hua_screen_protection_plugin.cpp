#include "xue_hua_screen_protection_plugin.h"

#include <VersionHelpers.h>
#include <flutter/plugin_registrar_windows.h>
#include <windows.h>

#include <chrono>
#include <memory>
#include <string>
#include <utility>

namespace xue_hua_screen_protection {

namespace {

constexpr ULONGLONG kScreenshotDebounceMs = 1200;

int64_t CurrentEpochMillis() {
  using namespace std::chrono;
  return duration_cast<milliseconds>(system_clock::now().time_since_epoch())
      .count();
}

}  // namespace

// static
void XueHuaScreenProtectionPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows *registrar) {
  auto plugin = std::make_unique<XueHuaScreenProtectionPlugin>(registrar);
  ScreenProtectionHostApi::SetUp(registrar->messenger(), plugin.get());
  registrar->AddPlugin(std::move(plugin));
}

XueHuaScreenProtectionPlugin::XueHuaScreenProtectionPlugin(
    flutter::PluginRegistrarWindows *registrar)
    : registrar_(registrar) {
  if (registrar_ != nullptr) {
    flutter_api_ =
        std::make_unique<ScreenProtectionFlutterApi>(registrar_->messenger());
    window_proc_id_ = registrar_->RegisterTopLevelWindowProcDelegate(
        [this](HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam) {
          return this->HandleWindowProc(hwnd, message, wparam, lparam);
        });
  }
}

XueHuaScreenProtectionPlugin::~XueHuaScreenProtectionPlugin() {
  privacy_overlay_window_.Destroy();
  if (clipboard_listener_registered_ && tracked_hwnd_ != nullptr &&
      IsWindow(tracked_hwnd_)) {
    RemoveClipboardFormatListener(tracked_hwnd_);
    clipboard_listener_registered_ = false;
  }
  if (registrar_ != nullptr) {
    if (window_proc_id_ != -1) {
      registrar_->UnregisterTopLevelWindowProcDelegate(window_proc_id_);
    }
    ScreenProtectionHostApi::SetUp(registrar_->messenger(), nullptr);
  }
}

HWND XueHuaScreenProtectionPlugin::GetMainWindowHandle() const {
  if (registrar_ == nullptr) return nullptr;
  flutter::FlutterView *view = registrar_->GetView();
  if (view == nullptr) return nullptr;
  HWND view_hwnd = view->GetNativeWindow();
  if (view_hwnd == nullptr) return nullptr;
  HWND root_hwnd = GetAncestor(view_hwnd, GA_ROOT);
  return root_hwnd != nullptr ? root_hwnd : view_hwnd;
}

void XueHuaScreenProtectionPlugin::EnsureClipboardListenerRegistered(
    HWND hwnd) {
  if (!clipboard_listener_registered_ && hwnd != nullptr && IsWindow(hwnd)) {
    if (AddClipboardFormatListener(hwnd)) {
      clipboard_listener_registered_ = true;
      tracked_hwnd_ = hwnd;
    }
  }
}

std::optional<LRESULT> XueHuaScreenProtectionPlugin::HandleWindowProc(
    HWND hwnd, UINT message, WPARAM wparam, LPARAM /*lparam*/) {
  EnsureClipboardListenerRegistered(hwnd);
  display_affinity_controller_.EnsureApplied(hwnd);
  if ((manual_mask_requested_ || auto_mask_requested_) &&
      !is_mask_currently_visible_) {
    ReconcilePrivacyMask("window_ready");
  }

  switch (message) {
    case WM_ACTIVATE: {
      WORD state = LOWORD(wparam);
      if (state == WA_INACTIVE) {
        if (mask_config_.IsActive() && mask_config_.protect_on_window_blur) {
          auto_mask_requested_ = true;
          ReconcilePrivacyMask("window_deactivated");
        }
      } else {
        if (auto_mask_requested_) {
          auto_mask_requested_ = false;
          ReconcilePrivacyMask("window_activated");
        }
      }
      break;
    }
    case WM_SIZE: {
      if (is_mask_currently_visible_) {
        privacy_overlay_window_.UpdateLayout(hwnd);
      }
      break;
    }
    case WM_KEYUP:
    case WM_SYSKEYUP: {
      if (wparam == VK_SNAPSHOT) {
        ULONGLONG now = GetTickCount64();
        if (now - last_screenshot_tick_ >= kScreenshotDebounceMs) {
          last_screenshot_tick_ = now;
          EmitEvent(ScreenProtectionEventTypeMessage::kScreenshotTaken,
                    {{flutter::EncodableValue("source"),
                      flutter::EncodableValue("VK_SNAPSHOT")}});
        }
      }
      break;
    }
    case WM_CLIPBOARDUPDATE: {
      if (IsClipboardFormatAvailable(CF_BITMAP) ||
          IsClipboardFormatAvailable(CF_DIB)) {
        ULONGLONG now = GetTickCount64();
        if (now - last_screenshot_tick_ >= kScreenshotDebounceMs) {
          last_screenshot_tick_ = now;
          EmitEvent(ScreenProtectionEventTypeMessage::kScreenshotTaken,
                    {{flutter::EncodableValue("source"),
                      flutter::EncodableValue("WM_CLIPBOARDUPDATE_BITMAP")}});
        }
      }
      break;
    }
    default:
      break;
  }
  return std::nullopt;
}

void XueHuaScreenProtectionPlugin::ReconcilePrivacyMask(
    const std::string &reason) {
  const bool should_show = manual_mask_requested_ || auto_mask_requested_;
  privacy_overlay_window_.UpdateConfig(mask_config_.EffectiveConfig());
  if (should_show) {
    HWND parent_hwnd = GetMainWindowHandle();
    if (!privacy_overlay_window_.Show(parent_hwnd)) {
      return;
    }
    if (!is_mask_currently_visible_) {
      is_mask_currently_visible_ = true;
      EmitEvent(ScreenProtectionEventTypeMessage::kMaskShown,
                {{flutter::EncodableValue("reason"),
                  flutter::EncodableValue(reason)}});
    }
  } else {
    privacy_overlay_window_.Hide();
    if (is_mask_currently_visible_) {
      is_mask_currently_visible_ = false;
      EmitEvent(ScreenProtectionEventTypeMessage::kMaskHidden,
                {{flutter::EncodableValue("reason"),
                  flutter::EncodableValue(reason)}});
    }
  }
}

void XueHuaScreenProtectionPlugin::EmitEvent(
    ScreenProtectionEventTypeMessage type,
    const flutter::EncodableMap &metadata) {
  if (flutter_api_ == nullptr) {
    return;
  }
  ScreenProtectionEventMessage event(type, CurrentEpochMillis(), "windows",
                                     false, metadata);
  flutter_api_->OnProtectionEvent(
      event, []() {}, [](const FlutterError & /*error*/) {});
}

// -----------------------------------------------------------------------------
// ScreenProtectionHostApi implementation
// -----------------------------------------------------------------------------

ErrorOr<bool> XueHuaScreenProtectionPlugin::SetSecureScreen(bool enabled) {
  HWND hwnd = GetMainWindowHandle();
  EnsureClipboardListenerRegistered(hwnd);
  return display_affinity_controller_.Apply(hwnd, enabled);
}

ErrorOr<bool> XueHuaScreenProtectionPlugin::IsSecureScreenEnabled() {
  return display_affinity_controller_.IsEnabled();
}

ErrorOr<bool> XueHuaScreenProtectionPlugin::ConfigureAppSwitcherProtection(
    const ScreenProtectionMaskConfigMessage &config) {
  mask_config_.UpdateFrom(config);
  privacy_overlay_window_.UpdateConfig(mask_config_.EffectiveConfig());

  if (!mask_config_.IsActive()) {
    auto_mask_requested_ = false;
    ReconcilePrivacyMask("config_disabled");
  } else if (is_mask_currently_visible_) {
    HWND hwnd = GetMainWindowHandle();
    if (hwnd != nullptr) {
      privacy_overlay_window_.UpdateLayout(hwnd);
    }
  }
  return true;
}

ErrorOr<bool> XueHuaScreenProtectionPlugin::ConfigureWebProtection(
    const WebProtectionConfigMessage & /*config*/) {
  return false;
}

ErrorOr<bool> XueHuaScreenProtectionPlugin::IsScreenBeingRecorded() {
  return false;
}

ErrorOr<ScreenProtectionStatusMessage>
XueHuaScreenProtectionPlugin::GetProtectionStatus() {
  return ScreenProtectionStatusMessage(
      display_affinity_controller_.IsEnabled(), mask_config_.IsActive(), false,
      is_mask_currently_visible_, "windows");
}

ErrorOr<ScreenProtectionCapabilitiesMessage>
XueHuaScreenProtectionPlugin::GetCapabilities() {
  std::string os_ver = IsWindows10OrGreater() ? "Windows 10/11+" : "Windows";
  flutter::EncodableList limitations = {
      flutter::EncodableValue(
          "Windows blocks all screen recording and screenshots at the DWM level via SetWindowDisplayAffinity(WDA_EXCLUDEFROMCAPTURE), so separate active-recording detection is not exposed by Win32."),
      flutter::EncodableValue(
          "Windows privacy mask renders as a solid-color GDI overlay rather than a native backdrop blur effect."),
  };
  return ScreenProtectionCapabilitiesMessage("windows", os_ver, true, true,
                                             true, false, true, false,
                                             limitations);
}

ErrorOr<bool> XueHuaScreenProtectionPlugin::ShowPrivacyMask() {
  manual_mask_requested_ = true;
  ReconcilePrivacyMask("manual");
  return true;
}

ErrorOr<bool> XueHuaScreenProtectionPlugin::HidePrivacyMask() {
  manual_mask_requested_ = false;
  auto_mask_requested_ = false;
  ReconcilePrivacyMask("manual");
  return true;
}

}  // namespace xue_hua_screen_protection
