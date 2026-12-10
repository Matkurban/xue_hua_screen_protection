#ifndef FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_LINUX_GTK_PRIVACY_OVERLAY_H_
#define FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_LINUX_GTK_PRIVACY_OVERLAY_H_

#include <gtk/gtk.h>

#include "config/mask_overlay_config.h"

typedef void (*GtkPrivacyOverlayVisibilityCallback)(gboolean visible,
                                                    const gchar* reason,
                                                    gpointer user_data);

struct GtkPrivacyOverlay {
  GtkWindow* tracked_window;
  GtkWidget* mask_overlay;
  GtkWidget* mask_title_label;
  GtkWidget* mask_subtitle_label;
  GtkCssProvider* mask_css_provider;
  gulong size_allocate_handler_id;
  gboolean is_visible;
  GtkPrivacyOverlayVisibilityCallback visibility_callback;
  gpointer callback_user_data;
};

void gtk_privacy_overlay_init(
    GtkPrivacyOverlay* overlay,
    GtkPrivacyOverlayVisibilityCallback visibility_callback,
    gpointer callback_user_data);
void gtk_privacy_overlay_set_tracked_window(GtkPrivacyOverlay* overlay,
                                            GtkWindow* window);
void gtk_privacy_overlay_apply_styles(GtkPrivacyOverlay* overlay,
                                      const MaskOverlayConfig* config);
void gtk_privacy_overlay_set_visible(GtkPrivacyOverlay* overlay,
                                     const MaskOverlayConfig* config,
                                     gboolean visible,
                                     const gchar* reason);
void gtk_privacy_overlay_dispose(GtkPrivacyOverlay* overlay);

#endif  // FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_LINUX_GTK_PRIVACY_OVERLAY_H_
