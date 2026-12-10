#include "security/display_affinity_controller.h"

#ifndef WDA_NONE
#define WDA_NONE 0x00000000
#endif

#ifndef WDA_MONITOR
#define WDA_MONITOR 0x00000001
#endif

#ifndef WDA_EXCLUDEFROMCAPTURE
#define WDA_EXCLUDEFROMCAPTURE 0x00000011
#endif

namespace xue_hua_screen_protection {

bool DisplayAffinityController::Apply(HWND hwnd, bool enabled) {
  is_enabled_ = enabled;
  if (hwnd == nullptr || !IsWindow(hwnd)) {
    return true;
  }
  ApplyToWindow(hwnd, enabled);
  return true;
}

void DisplayAffinityController::EnsureApplied(HWND hwnd) {
  if (!is_enabled_ || hwnd == nullptr || !IsWindow(hwnd)) {
    return;
  }
  if (applied_hwnd_ == hwnd && applied_state_) {
    return;
  }
  ApplyToWindow(hwnd, true);
}

void DisplayAffinityController::ApplyToWindow(HWND hwnd, bool enabled) {
  if (enabled) {
    if (!SetWindowDisplayAffinity(hwnd, WDA_EXCLUDEFROMCAPTURE)) {
      SetWindowDisplayAffinity(hwnd, WDA_MONITOR);
    }
  } else {
    SetWindowDisplayAffinity(hwnd, WDA_NONE);
  }
  applied_hwnd_ = hwnd;
  applied_state_ = enabled;
}

}  // namespace xue_hua_screen_protection
