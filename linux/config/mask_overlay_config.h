#ifndef FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_LINUX_MASK_OVERLAY_CONFIG_H_
#define FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_LINUX_MASK_OVERLAY_CONFIG_H_

#include <glib.h>

#include "messages.g.h"

struct MaskOverlayConfig {
  gboolean enabled;
  XueHuaScreenProtectionScreenProtectionMaskStyleMessage style;
  gdouble blur_sigma;
  guint32 background_color;
  guint32 text_color;
  gchar* title;
  gchar* subtitle;
  gboolean show_lock_icon;
  gboolean protect_on_window_blur;
};

void mask_overlay_config_init(MaskOverlayConfig* config);
void mask_overlay_config_clear(MaskOverlayConfig* config);
gboolean mask_overlay_config_is_active(const MaskOverlayConfig* config);
void mask_overlay_config_update_from_message(
    MaskOverlayConfig* config,
    XueHuaScreenProtectionScreenProtectionMaskConfigMessage* message);

#endif  // FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_LINUX_MASK_OVERLAY_CONFIG_H_
