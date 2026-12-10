#include "config/mask_overlay_config.h"

void mask_overlay_config_init(MaskOverlayConfig* config) {
  config->enabled = FALSE;
  config->style =
      XUE_HUA_SCREEN_PROTECTION_SCREEN_PROTECTION_MASK_STYLE_MESSAGE_BLUR;
  config->blur_sigma = 20.0;
  config->background_color = 0xEB0F172A;
  config->text_color = 0xFFFFFFFF;
  config->title = g_strdup("Privacy Protected");
  config->subtitle = g_strdup(
      "Screen content is hidden to protect sensitive information.");
  config->show_lock_icon = TRUE;
  config->protect_on_window_blur = TRUE;
}

void mask_overlay_config_clear(MaskOverlayConfig* config) {
  g_free(config->title);
  config->title = nullptr;
  g_free(config->subtitle);
  config->subtitle = nullptr;
}

gboolean mask_overlay_config_is_active(const MaskOverlayConfig* config) {
  return config->enabled &&
         config->style !=
             XUE_HUA_SCREEN_PROTECTION_SCREEN_PROTECTION_MASK_STYLE_MESSAGE_NONE;
}

void mask_overlay_config_update_from_message(
    MaskOverlayConfig* config,
    XueHuaScreenProtectionScreenProtectionMaskConfigMessage* message) {
  config->enabled =
      xue_hua_screen_protection_screen_protection_mask_config_message_get_enabled(
          message);
  config->style =
      xue_hua_screen_protection_screen_protection_mask_config_message_get_style(
          message);
  config->blur_sigma =
      xue_hua_screen_protection_screen_protection_mask_config_message_get_blur_sigma(
          message);
  config->background_color = static_cast<guint32>(
      xue_hua_screen_protection_screen_protection_mask_config_message_get_background_color(
          message));
  config->text_color = static_cast<guint32>(
      xue_hua_screen_protection_screen_protection_mask_config_message_get_text_color(
          message));

  const gchar* title =
      xue_hua_screen_protection_screen_protection_mask_config_message_get_title(
          message);
  g_free(config->title);
  config->title = g_strdup(
      (title != nullptr && title[0] != '\0') ? title : "Privacy Protected");

  const gchar* subtitle =
      xue_hua_screen_protection_screen_protection_mask_config_message_get_subtitle(
          message);
  g_free(config->subtitle);
  config->subtitle = g_strdup(subtitle != nullptr ? subtitle : "");

  config->show_lock_icon =
      xue_hua_screen_protection_screen_protection_mask_config_message_get_show_lock_icon(
          message);
  config->protect_on_window_blur =
      xue_hua_screen_protection_screen_protection_mask_config_message_get_protect_on_window_blur(
          message);
}
