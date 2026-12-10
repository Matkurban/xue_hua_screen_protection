#ifndef FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_DISPLAY_AFFINITY_CONTROLLER_H_
#define FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_DISPLAY_AFFINITY_CONTROLLER_H_

#include <windows.h>

namespace xue_hua_screen_protection {

class DisplayAffinityController {
 public:
  DisplayAffinityController() = default;
  ~DisplayAffinityController() = default;

  DisplayAffinityController(const DisplayAffinityController &) = delete;
  DisplayAffinityController &operator=(const DisplayAffinityController &) =
      delete;

  bool Apply(HWND hwnd, bool enabled);
  void EnsureApplied(HWND hwnd);
  bool IsEnabled() const { return is_enabled_; }

 private:
  void ApplyToWindow(HWND hwnd, bool enabled);

  bool is_enabled_ = false;
  HWND applied_hwnd_ = nullptr;
  bool applied_state_ = false;
};

}  // namespace xue_hua_screen_protection

#endif  // FLUTTER_PLUGIN_XUE_HUA_SCREEN_PROTECTION_DISPLAY_AFFINITY_CONTROLLER_H_
