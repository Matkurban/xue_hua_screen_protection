#include "overlay/gtk_privacy_overlay.h"

static void argb_to_rgba_string(guint32 argb, gchar* out, gsize out_len) {
  const guint8 a = static_cast<guint8>((argb >> 24) & 0xFF);
  const guint8 r = static_cast<guint8>((argb >> 16) & 0xFF);
  const guint8 g = static_cast<guint8>((argb >> 8) & 0xFF);
  const guint8 b = static_cast<guint8>(argb & 0xFF);
  g_snprintf(out, out_len, "rgba(%u,%u,%u,%.3f)", r, g, b, a / 255.0);
}

static void sync_overlay_geometry(GtkPrivacyOverlay* overlay) {
  if (overlay->mask_overlay == nullptr || overlay->tracked_window == nullptr) {
    return;
  }
  gint root_x = 0;
  gint root_y = 0;
  gint width = 0;
  gint height = 0;
  gtk_window_get_position(overlay->tracked_window, &root_x, &root_y);
  gtk_window_get_size(overlay->tracked_window, &width, &height);
  if (width <= 0 || height <= 0) {
    return;
  }
  gtk_window_move(GTK_WINDOW(overlay->mask_overlay), root_x, root_y);
  gtk_window_resize(GTK_WINDOW(overlay->mask_overlay), width, height);
}

static gboolean on_tracked_configure(GtkWidget* /*widget*/,
                                     GdkEventConfigure* /*event*/,
                                     gpointer user_data) {
  GtkPrivacyOverlay* overlay = static_cast<GtkPrivacyOverlay*>(user_data);
  if (overlay->is_visible) {
    sync_overlay_geometry(overlay);
  }
  return FALSE;
}

static gboolean on_overlay_button_press(GtkWidget* /*widget*/,
                                        GdkEventButton* /*event*/,
                                        gpointer user_data) {
  GtkPrivacyOverlay* overlay = static_cast<GtkPrivacyOverlay*>(user_data);
  if (overlay->tracked_window != nullptr) {
    gtk_window_present(overlay->tracked_window);
  }
  return TRUE;
}

static void ensure_overlay_created(GtkPrivacyOverlay* overlay,
                                   const MaskOverlayConfig* config) {
  if (overlay->mask_overlay != nullptr || overlay->tracked_window == nullptr) {
    return;
  }

  if (overlay->mask_css_provider == nullptr) {
    overlay->mask_css_provider = gtk_css_provider_new();
  }

  GtkWidget* window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
  gtk_window_set_decorated(GTK_WINDOW(window), FALSE);
  gtk_window_set_resizable(GTK_WINDOW(window), FALSE);
  gtk_window_set_skip_taskbar_hint(GTK_WINDOW(window), TRUE);
  gtk_window_set_skip_pager_hint(GTK_WINDOW(window), TRUE);
  gtk_window_set_accept_focus(GTK_WINDOW(window), FALSE);
  gtk_window_set_focus_on_map(GTK_WINDOW(window), FALSE);
  gtk_window_set_keep_above(GTK_WINDOW(window), FALSE);
  gtk_window_set_transient_for(GTK_WINDOW(window), overlay->tracked_window);
  gtk_window_set_type_hint(GTK_WINDOW(window), GDK_WINDOW_TYPE_HINT_UTILITY);
  gtk_widget_set_app_paintable(window, TRUE);
  gtk_widget_set_name(window, "xue_hua_privacy_mask");
  GtkStyleContext* window_ctx = gtk_widget_get_style_context(window);
  gtk_style_context_add_class(window_ctx, "xue-hua-privacy-mask");
  gtk_style_context_add_provider(
      window_ctx, GTK_STYLE_PROVIDER(overlay->mask_css_provider),
      GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);

  GtkWidget* center = gtk_box_new(GTK_ORIENTATION_VERTICAL, 12);
  gtk_widget_set_halign(center, GTK_ALIGN_CENTER);
  gtk_widget_set_valign(center, GTK_ALIGN_CENTER);
  gtk_widget_set_margin_start(center, 24);
  gtk_widget_set_margin_end(center, 24);

  overlay->mask_title_label = gtk_label_new("Privacy Protected");
  GtkStyleContext* title_ctx =
      gtk_widget_get_style_context(overlay->mask_title_label);
  gtk_style_context_add_class(title_ctx, "xue-hua-privacy-mask-title");
  gtk_style_context_add_provider(
      title_ctx, GTK_STYLE_PROVIDER(overlay->mask_css_provider),
      GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
  gtk_label_set_justify(GTK_LABEL(overlay->mask_title_label),
                        GTK_JUSTIFY_CENTER);
  gtk_label_set_line_wrap(GTK_LABEL(overlay->mask_title_label), TRUE);

  overlay->mask_subtitle_label = gtk_label_new("");
  GtkStyleContext* subtitle_ctx =
      gtk_widget_get_style_context(overlay->mask_subtitle_label);
  gtk_style_context_add_class(subtitle_ctx, "xue-hua-privacy-mask-subtitle");
  gtk_style_context_add_provider(
      subtitle_ctx, GTK_STYLE_PROVIDER(overlay->mask_css_provider),
      GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
  gtk_label_set_justify(GTK_LABEL(overlay->mask_subtitle_label),
                        GTK_JUSTIFY_CENTER);
  gtk_label_set_line_wrap(GTK_LABEL(overlay->mask_subtitle_label), TRUE);

  gtk_box_pack_start(GTK_BOX(center), overlay->mask_title_label, FALSE, FALSE,
                     0);
  gtk_box_pack_start(GTK_BOX(center), overlay->mask_subtitle_label, FALSE,
                     FALSE, 0);
  gtk_widget_show(center);
  gtk_container_add(GTK_CONTAINER(window), center);

  overlay->size_allocate_handler_id = g_signal_connect(
      overlay->tracked_window, "configure-event",
      G_CALLBACK(on_tracked_configure), overlay);

  gtk_widget_add_events(window, GDK_BUTTON_PRESS_MASK);
  g_signal_connect(window, "button-press-event",
                   G_CALLBACK(on_overlay_button_press), overlay);

  overlay->mask_overlay = window;
  if (config != nullptr) {
    gtk_privacy_overlay_apply_styles(overlay, config);
  }
}

void gtk_privacy_overlay_init(
    GtkPrivacyOverlay* overlay,
    GtkPrivacyOverlayVisibilityCallback visibility_callback,
    gpointer callback_user_data) {
  overlay->tracked_window = nullptr;
  overlay->mask_overlay = nullptr;
  overlay->mask_title_label = nullptr;
  overlay->mask_subtitle_label = nullptr;
  overlay->mask_css_provider = nullptr;
  overlay->size_allocate_handler_id = 0;
  overlay->is_visible = FALSE;
  overlay->visibility_callback = visibility_callback;
  overlay->callback_user_data = callback_user_data;
}

void gtk_privacy_overlay_set_tracked_window(GtkPrivacyOverlay* overlay,
                                            GtkWindow* window) {
  overlay->tracked_window = window;
}

void gtk_privacy_overlay_apply_styles(GtkPrivacyOverlay* overlay,
                                      const MaskOverlayConfig* config) {
  if (overlay->mask_overlay == nullptr || config == nullptr) {
    return;
  }

  gchar bg[64];
  gchar fg[64];
  argb_to_rgba_string(config->background_color, bg, sizeof(bg));
  argb_to_rgba_string(config->text_color, fg, sizeof(fg));

  g_autofree gchar* css = g_strdup_printf(
      ".xue-hua-privacy-mask {"
      "  background-color: %s;"
      "}"
      ".xue-hua-privacy-mask-title {"
      "  color: %s;"
      "  font-size: 22px;"
      "  font-weight: bold;"
      "}"
      ".xue-hua-privacy-mask-subtitle {"
      "  color: %s;"
      "  font-size: 14px;"
      "  opacity: 0.85;"
      "}",
      bg, fg, fg);

  if (overlay->mask_css_provider != nullptr) {
    gtk_css_provider_load_from_data(overlay->mask_css_provider, css, -1,
                                    nullptr);
  }

  if (overlay->mask_title_label != nullptr) {
    const gboolean has_title =
        config->title != nullptr && config->title[0] != '\0';
    g_autofree gchar* title = nullptr;
    if (config->show_lock_icon && has_title) {
      title = g_strdup_printf("🔒 %s", config->title);
    } else if (config->show_lock_icon) {
      title = g_strdup("🔒");
    } else if (has_title) {
      title = g_strdup(config->title);
    } else {
      title = g_strdup("");
    }
    gtk_label_set_text(GTK_LABEL(overlay->mask_title_label), title);
    gtk_widget_set_visible(overlay->mask_title_label, title[0] != '\0');
  }
  if (overlay->mask_subtitle_label != nullptr) {
    const gchar* subtitle =
        config->subtitle != nullptr ? config->subtitle : "";
    gtk_label_set_text(GTK_LABEL(overlay->mask_subtitle_label), subtitle);
    gtk_widget_set_visible(overlay->mask_subtitle_label, subtitle[0] != '\0');
  }
}

void gtk_privacy_overlay_set_visible(GtkPrivacyOverlay* overlay,
                                     const MaskOverlayConfig* config,
                                     gboolean visible,
                                     const gchar* reason) {
  if (overlay->is_visible == visible) {
    if (visible && overlay->mask_overlay != nullptr && config != nullptr) {
      gtk_privacy_overlay_apply_styles(overlay, config);
    }
    return;
  }

  if (visible) {
    ensure_overlay_created(overlay, config);
    if (overlay->mask_overlay == nullptr) {
      return;
    }
    overlay->is_visible = TRUE;
    if (config != nullptr) {
      gtk_privacy_overlay_apply_styles(overlay, config);
    }
    sync_overlay_geometry(overlay);
    gtk_window_set_keep_above(GTK_WINDOW(overlay->mask_overlay), TRUE);
    GdkWindow* gdk_win = gtk_widget_get_window(overlay->mask_overlay);
    if (gdk_win != nullptr) {
      gdk_window_input_shape_combine_region(gdk_win, nullptr, 0, 0);
    }
    gtk_widget_show(overlay->mask_overlay);
  } else {
    overlay->is_visible = FALSE;
    if (overlay->mask_overlay != nullptr) {
      gtk_window_set_keep_above(GTK_WINDOW(overlay->mask_overlay), FALSE);
      gtk_widget_hide(overlay->mask_overlay);
      GdkWindow* gdk_win = gtk_widget_get_window(overlay->mask_overlay);
      if (gdk_win != nullptr) {
        cairo_region_t* empty = cairo_region_create();
        gdk_window_input_shape_combine_region(gdk_win, empty, 0, 0);
        cairo_region_destroy(empty);
      }
    }
  }

  if (overlay->visibility_callback != nullptr) {
    overlay->visibility_callback(visible, reason, overlay->callback_user_data);
  }
}

void gtk_privacy_overlay_dispose(GtkPrivacyOverlay* overlay) {
  if (overlay->tracked_window != nullptr &&
      overlay->size_allocate_handler_id > 0) {
    g_signal_handler_disconnect(overlay->tracked_window,
                                overlay->size_allocate_handler_id);
    overlay->size_allocate_handler_id = 0;
  }
  overlay->tracked_window = nullptr;
  if (overlay->mask_overlay != nullptr) {
    gtk_widget_destroy(overlay->mask_overlay);
    overlay->mask_overlay = nullptr;
    overlay->mask_title_label = nullptr;
    overlay->mask_subtitle_label = nullptr;
  }
  g_clear_object(&overlay->mask_css_provider);
  overlay->is_visible = FALSE;
}
