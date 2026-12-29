#include "include/xue_hua_screen_protection/xue_hua_screen_protection_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

#include "capabilities/linux_capabilities.h"
#include "config/mask_overlay_config.h"
#include "messages.g.h"
#include "overlay/gtk_privacy_overlay.h"
#include "xue_hua_screen_protection_plugin_private.h"

#define XUE_HUA_SCREEN_PROTECTION_PLUGIN(obj)                                     \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), xue_hua_screen_protection_plugin_get_type(), \
                              XueHuaScreenProtectionPlugin))

struct _XueHuaScreenProtectionPlugin {
  GObject parent_instance;
  FlPluginRegistrar* registrar;
  XueHuaScreenProtectionScreenProtectionFlutterApi* flutter_api;

  gboolean is_secure_screen_enabled;
  gboolean manual_mask_requested;
  gboolean auto_mask_requested;
  MaskOverlayConfig user_mask_config;
  MaskOverlayConfig default_mask_config;
  GtkPrivacyOverlay overlay;

  GtkWindow* tracked_window;
  gulong focus_out_handler_id;
  gulong focus_in_handler_id;
  guint focus_out_timeout_id;
};

G_DEFINE_TYPE(XueHuaScreenProtectionPlugin,
              xue_hua_screen_protection_plugin,
              g_object_get_type())

static void ensure_window_signals_connected(XueHuaScreenProtectionPlugin* self);

static gint64 current_epoch_millis() {
  return g_get_real_time() / 1000;
}

static void emit_protection_event(
    XueHuaScreenProtectionPlugin* self,
    XueHuaScreenProtectionScreenProtectionEventTypeMessage type,
    const gchar* reason) {
  if (self->flutter_api == nullptr) {
    return;
  }

  g_autoptr(FlValue) metadata = fl_value_new_map();
  if (reason != nullptr) {
    fl_value_set_string_take(metadata, "reason", fl_value_new_string(reason));
  }

  g_autoptr(XueHuaScreenProtectionScreenProtectionEventMessage) event =
      xue_hua_screen_protection_screen_protection_event_message_new(
          type, current_epoch_millis(), "linux", FALSE, metadata);

  xue_hua_screen_protection_screen_protection_flutter_api_on_protection_event(
      self->flutter_api, event, nullptr, nullptr, nullptr);
}

static void on_overlay_visibility_changed(gboolean visible,
                                          const gchar* reason,
                                          gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  emit_protection_event(
      self,
      visible
          ? XUE_HUA_SCREEN_PROTECTION_SCREEN_PROTECTION_EVENT_TYPE_MESSAGE_MASK_SHOWN
          : XUE_HUA_SCREEN_PROTECTION_SCREEN_PROTECTION_EVENT_TYPE_MESSAGE_MASK_HIDDEN,
      reason);
}

static const MaskOverlayConfig* effective_mask_config(
    const XueHuaScreenProtectionPlugin* self) {
  if (mask_overlay_config_is_active(&self->user_mask_config)) {
    return &self->user_mask_config;
  }
  return &self->default_mask_config;
}

static gboolean is_effective_mask_armed(
    const XueHuaScreenProtectionPlugin* self) {
  return mask_overlay_config_is_active(&self->user_mask_config) ||
         self->is_secure_screen_enabled;
}

static gboolean should_mask_on_focus_out(
    const XueHuaScreenProtectionPlugin* self) {
  if (mask_overlay_config_is_active(&self->user_mask_config)) {
    return self->user_mask_config.protect_on_window_blur;
  }
  return self->is_secure_screen_enabled;
}

static void reconcile_mask_visibility(XueHuaScreenProtectionPlugin* self,
                                      const gchar* reason) {
  ensure_window_signals_connected(self);
  const gboolean should_show =
      self->manual_mask_requested || self->auto_mask_requested;
  gtk_privacy_overlay_set_visible(&self->overlay, effective_mask_config(self),
                                  should_show, reason);
}

static gboolean delayed_focus_out_mask(gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  self->focus_out_timeout_id = 0;
  if (should_mask_on_focus_out(self)) {
    self->auto_mask_requested = TRUE;
    reconcile_mask_visibility(self, "gtk_focus_out");
  }
  return G_SOURCE_REMOVE;
}

static gboolean on_window_focus_out(GtkWidget* /*widget*/,
                                    GdkEventFocus* /*event*/,
                                    gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  if (should_mask_on_focus_out(self)) {
    if (self->focus_out_timeout_id == 0) {
      self->focus_out_timeout_id =
          g_timeout_add(300, delayed_focus_out_mask, self);
    }
  }
  return FALSE;
}

static gboolean on_window_focus_in(GtkWidget* /*widget*/,
                                   GdkEventFocus* /*event*/,
                                   gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  if (self->focus_out_timeout_id != 0) {
    g_source_remove(self->focus_out_timeout_id);
    self->focus_out_timeout_id = 0;
  }
  if (self->auto_mask_requested) {
    self->auto_mask_requested = FALSE;
    reconcile_mask_visibility(self, "gtk_focus_in");
  }
  return FALSE;
}

static void ensure_window_signals_connected(XueHuaScreenProtectionPlugin* self) {
  if (self->tracked_window != nullptr || self->registrar == nullptr) {
    return;
  }
  FlView* view = fl_plugin_registrar_get_view(self->registrar);
  if (view == nullptr) return;
  GtkWidget* toplevel = gtk_widget_get_toplevel(GTK_WIDGET(view));
  if (!GTK_IS_WINDOW(toplevel)) return;

  self->tracked_window = GTK_WINDOW(toplevel);
  gtk_privacy_overlay_set_tracked_window(&self->overlay, self->tracked_window);
  gtk_widget_add_events(toplevel, GDK_FOCUS_CHANGE_MASK);
  self->focus_out_handler_id = g_signal_connect(
      toplevel, "focus-out-event", G_CALLBACK(on_window_focus_out), self);
  self->focus_in_handler_id = g_signal_connect(
      toplevel, "focus-in-event", G_CALLBACK(on_window_focus_in), self);
  if ((self->manual_mask_requested || self->auto_mask_requested) &&
      !self->overlay.is_visible) {
    gtk_privacy_overlay_set_visible(&self->overlay, effective_mask_config(self),
                                    TRUE, "window_ready");
  }
}

// -----------------------------------------------------------------------------
// Pigeon ScreenProtectionHostApi VTable Handlers
// -----------------------------------------------------------------------------

static XueHuaScreenProtectionScreenProtectionHostApiSetSecureScreenResponse*
handle_set_secure_screen(gboolean enabled, gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  ensure_window_signals_connected(self);

  self->is_secure_screen_enabled = enabled;
  if (!should_mask_on_focus_out(self)) {
    if (self->focus_out_timeout_id != 0) {
      g_source_remove(self->focus_out_timeout_id);
      self->focus_out_timeout_id = 0;
    }
    if (self->auto_mask_requested) {
      self->auto_mask_requested = FALSE;
      reconcile_mask_visibility(self, "secure_disabled");
    }
  }
  return xue_hua_screen_protection_screen_protection_host_api_set_secure_screen_response_new(
      TRUE);
}

static XueHuaScreenProtectionScreenProtectionHostApiIsSecureScreenEnabledResponse*
handle_is_secure_screen_enabled(gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  ensure_window_signals_connected(self);
  return xue_hua_screen_protection_screen_protection_host_api_is_secure_screen_enabled_response_new(
      self->is_secure_screen_enabled);
}

static XueHuaScreenProtectionScreenProtectionHostApiConfigureAppSwitcherProtectionResponse*
handle_configure_app_switcher_protection(
    XueHuaScreenProtectionScreenProtectionMaskConfigMessage* config,
    gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  ensure_window_signals_connected(self);

  mask_overlay_config_update_from_message(&self->user_mask_config, config);

  if (!should_mask_on_focus_out(self)) {
    if (self->focus_out_timeout_id != 0) {
      g_source_remove(self->focus_out_timeout_id);
      self->focus_out_timeout_id = 0;
    }
    if (self->auto_mask_requested) {
      self->auto_mask_requested = FALSE;
      reconcile_mask_visibility(self, "config_disabled");
    }
  }
  gtk_privacy_overlay_apply_styles(&self->overlay, effective_mask_config(self));
  return xue_hua_screen_protection_screen_protection_host_api_configure_app_switcher_protection_response_new(
      TRUE);
}

static XueHuaScreenProtectionScreenProtectionHostApiConfigureWebProtectionResponse*
handle_configure_web_protection(
    XueHuaScreenProtectionWebProtectionConfigMessage* /*config*/,
    gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  ensure_window_signals_connected(self);
  return xue_hua_screen_protection_screen_protection_host_api_configure_web_protection_response_new(
      FALSE);
}

static XueHuaScreenProtectionScreenProtectionHostApiIsScreenBeingRecordedResponse*
handle_is_screen_being_recorded(gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  ensure_window_signals_connected(self);
  return xue_hua_screen_protection_screen_protection_host_api_is_screen_being_recorded_response_new(
      FALSE);
}

static XueHuaScreenProtectionScreenProtectionHostApiGetProtectionStatusResponse*
handle_get_protection_status(gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  ensure_window_signals_connected(self);

  g_autoptr(XueHuaScreenProtectionScreenProtectionStatusMessage) status =
      xue_hua_screen_protection_screen_protection_status_message_new(
          self->is_secure_screen_enabled, is_effective_mask_armed(self), FALSE,
          self->overlay.is_visible, "linux");
  return xue_hua_screen_protection_screen_protection_host_api_get_protection_status_response_new(
      status);
}

static XueHuaScreenProtectionScreenProtectionHostApiGetCapabilitiesResponse*
handle_get_capabilities(gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  ensure_window_signals_connected(self);

  g_autoptr(XueHuaScreenProtectionScreenProtectionCapabilitiesMessage) caps =
      get_linux_capabilities_message();
  return xue_hua_screen_protection_screen_protection_host_api_get_capabilities_response_new(
      caps);
}

static XueHuaScreenProtectionScreenProtectionHostApiShowPrivacyMaskResponse*
handle_show_privacy_mask(gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  self->manual_mask_requested = TRUE;
  reconcile_mask_visibility(self, "manual");
  return xue_hua_screen_protection_screen_protection_host_api_show_privacy_mask_response_new(
      TRUE);
}

static XueHuaScreenProtectionScreenProtectionHostApiHidePrivacyMaskResponse*
handle_hide_privacy_mask(gpointer user_data) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(user_data);
  self->manual_mask_requested = FALSE;
  self->auto_mask_requested = FALSE;
  reconcile_mask_visibility(self, "manual");
  return xue_hua_screen_protection_screen_protection_host_api_hide_privacy_mask_response_new(
      TRUE);
}

static const XueHuaScreenProtectionScreenProtectionHostApiVTable
    kHostApiVTable = {
        handle_set_secure_screen,
        handle_is_secure_screen_enabled,
        handle_configure_app_switcher_protection,
        handle_configure_web_protection,
        handle_is_screen_being_recorded,
        handle_get_protection_status,
        handle_get_capabilities,
        handle_show_privacy_mask,
        handle_hide_privacy_mask,
};

static void xue_hua_screen_protection_plugin_dispose(GObject* object) {
  XueHuaScreenProtectionPlugin* self =
      XUE_HUA_SCREEN_PROTECTION_PLUGIN(object);
  if (self->focus_out_timeout_id != 0) {
    g_source_remove(self->focus_out_timeout_id);
    self->focus_out_timeout_id = 0;
  }
  if (self->tracked_window != nullptr) {
    if (self->focus_out_handler_id > 0) {
      g_signal_handler_disconnect(self->tracked_window,
                                  self->focus_out_handler_id);
      self->focus_out_handler_id = 0;
    }
    if (self->focus_in_handler_id > 0) {
      g_signal_handler_disconnect(self->tracked_window,
                                  self->focus_in_handler_id);
      self->focus_in_handler_id = 0;
    }
    self->tracked_window = nullptr;
  }
  gtk_privacy_overlay_dispose(&self->overlay);
  g_clear_object(&self->flutter_api);
  g_clear_object(&self->registrar);
  mask_overlay_config_clear(&self->user_mask_config);
  mask_overlay_config_clear(&self->default_mask_config);
  G_OBJECT_CLASS(xue_hua_screen_protection_plugin_parent_class)
      ->dispose(object);
}

static void xue_hua_screen_protection_plugin_class_init(
    XueHuaScreenProtectionPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = xue_hua_screen_protection_plugin_dispose;
}

static void xue_hua_screen_protection_plugin_init(
    XueHuaScreenProtectionPlugin* self) {
  self->is_secure_screen_enabled = FALSE;
  self->manual_mask_requested = FALSE;
  self->auto_mask_requested = FALSE;
  mask_overlay_config_init(&self->user_mask_config);
  mask_overlay_config_init(&self->default_mask_config);
  self->default_mask_config.enabled = TRUE;
  gtk_privacy_overlay_init(&self->overlay, on_overlay_visibility_changed, self);
  self->tracked_window = nullptr;
  self->focus_out_handler_id = 0;
  self->focus_in_handler_id = 0;
  self->focus_out_timeout_id = 0;
}

void xue_hua_screen_protection_plugin_register_with_registrar(
    FlPluginRegistrar* registrar) {
  XueHuaScreenProtectionPlugin* plugin = XUE_HUA_SCREEN_PROTECTION_PLUGIN(
      g_object_new(xue_hua_screen_protection_plugin_get_type(), nullptr));

  plugin->registrar = FL_PLUGIN_REGISTRAR(g_object_ref(registrar));
  FlBinaryMessenger* messenger = fl_plugin_registrar_get_messenger(registrar);

  plugin->flutter_api =
      xue_hua_screen_protection_screen_protection_flutter_api_new(messenger,
                                                                  nullptr);

  xue_hua_screen_protection_screen_protection_host_api_set_method_handlers(
      messenger, nullptr, &kHostApiVTable, g_object_ref(plugin),
      g_object_unref);

  g_object_unref(plugin);
}
