#ifndef FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_MASK_OVERLAY_CONFIG_H_
#define FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_MASK_OVERLAY_CONFIG_H_

#include <cstdint>
#include <string>

#include "messages.g.h"

namespace xue_hua_screen_protection {

struct MaskOverlayConfig {
  bool enabled = false;
  ScreenProtectionMaskStyleMessage style =
      ScreenProtectionMaskStyleMessage::kBlur;
  uint32_t background_color = 0xEB0F172A;
  uint32_t text_color = 0xFFFFFFFF;
  std::string title = "Privacy Protected";
  std::string subtitle =
      "Screen content is hidden to protect sensitive information.";
  bool show_lock_icon = true;
  bool protect_on_window_blur = true;

  bool IsActive() const {
    return enabled && style != ScreenProtectionMaskStyleMessage::kNone;
  }

  MaskOverlayConfig EffectiveConfig() const {
    return IsActive() ? *this : MaskOverlayConfig{};
  }

  void UpdateFrom(const ScreenProtectionMaskConfigMessage &config) {
    enabled = config.enabled();
    style = config.style();
    (void)config.blur_sigma();
    background_color = static_cast<uint32_t>(config.background_color());
    text_color = static_cast<uint32_t>(config.text_color());
    title = config.title();
    subtitle = config.subtitle();
    show_lock_icon = config.show_lock_icon();
    protect_on_window_blur = config.protect_on_window_blur();
  }
};

}  // namespace xue_hua_screen_protection

#endif  // FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_MASK_OVERLAY_CONFIG_H_
