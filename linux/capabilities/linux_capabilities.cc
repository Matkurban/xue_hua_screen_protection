#include "capabilities/linux_capabilities.h"

#include <flutter_linux/flutter_linux.h>
#include <sys/utsname.h>

XueHuaScreenProtectionScreenProtectionCapabilitiesMessage*
get_linux_capabilities_message() {
  struct utsname uname_data = {};
  uname(&uname_data);
  g_autofree gchar* os_ver =
      g_strdup_printf("Linux %s (%s)", uname_data.release, uname_data.machine);

  g_autoptr(FlValue) limitations = fl_value_new_list();
  fl_value_append_take(
      limitations,
      fl_value_new_string(
          "Linux X11 and Wayland desktop compositors do not expose an application-level API to block OS screenshots or screen recording."));
  fl_value_append_take(
      limitations,
      fl_value_new_string(
          "Focus-out privacy masking and ScreenProtectionWatermark are supported on Linux. Blur style uses a translucent overlay (true backdrop blur is compositor-dependent)."));

  return xue_hua_screen_protection_screen_protection_capabilities_message_new(
      "linux", os_ver, FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, limitations);
}
