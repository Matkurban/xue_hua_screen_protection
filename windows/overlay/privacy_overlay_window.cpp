#include "overlay/privacy_overlay_window.h"

#include <algorithm>
#include <string>

namespace xue_hua_screen_protection {

namespace {

constexpr wchar_t kOverlayClassName[] = L"XueHuaScreenProtectionOverlayClass";

std::wstring Utf8ToWide(const std::string &utf8) {
  if (utf8.empty()) return std::wstring();
  int count = MultiByteToWideChar(CP_UTF8, 0, utf8.c_str(),
                                  static_cast<int>(utf8.size()), nullptr, 0);
  if (count <= 0) return std::wstring();
  std::wstring wide(static_cast<size_t>(count), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, utf8.c_str(), static_cast<int>(utf8.size()),
                      &wide[0], count);
  return wide;
}

COLORREF ArgbToColorRef(uint32_t argb) {
  BYTE r = static_cast<BYTE>((argb >> 16) & 0xFF);
  BYTE g = static_cast<BYTE>((argb >> 8) & 0xFF);
  BYTE b = static_cast<BYTE>(argb & 0xFF);
  return RGB(r, g, b);
}

}  // namespace

PrivacyOverlayWindow::~PrivacyOverlayWindow() {
  Destroy();
}

void PrivacyOverlayWindow::UpdateConfig(const MaskOverlayConfig &config) {
  config_ = config;
  if (overlay_hwnd_ != nullptr && IsWindow(overlay_hwnd_)) {
    InvalidateRect(overlay_hwnd_, nullptr, TRUE);
  }
}

bool PrivacyOverlayWindow::Show(HWND parent_hwnd) {
  if (parent_hwnd == nullptr || !IsWindow(parent_hwnd)) {
    return false;
  }
  EnsureCreated(parent_hwnd);
  if (overlay_hwnd_ == nullptr || !IsWindow(overlay_hwnd_)) {
    return false;
  }
  UpdateLayout(parent_hwnd);
  ShowWindow(overlay_hwnd_, SW_SHOW);
  UpdateWindow(overlay_hwnd_);
  return true;
}

void PrivacyOverlayWindow::Hide() {
  if (overlay_hwnd_ != nullptr && IsWindow(overlay_hwnd_)) {
    ShowWindow(overlay_hwnd_, SW_HIDE);
  }
}

void PrivacyOverlayWindow::UpdateLayout(HWND parent_hwnd) {
  if (overlay_hwnd_ == nullptr || !IsWindow(overlay_hwnd_) ||
      parent_hwnd == nullptr || !IsWindow(parent_hwnd)) {
    return;
  }
  RECT rect;
  GetClientRect(parent_hwnd, &rect);
  SetWindowPos(overlay_hwnd_, HWND_TOP, 0, 0, rect.right - rect.left,
               rect.bottom - rect.top, SWP_SHOWWINDOW);
  InvalidateRect(overlay_hwnd_, nullptr, TRUE);
}

void PrivacyOverlayWindow::Destroy() {
  if (overlay_hwnd_ != nullptr && IsWindow(overlay_hwnd_)) {
    DestroyWindow(overlay_hwnd_);
  }
  overlay_hwnd_ = nullptr;
}

void PrivacyOverlayWindow::EnsureCreated(HWND parent_hwnd) {
  if (overlay_hwnd_ != nullptr && IsWindow(overlay_hwnd_)) {
    return;
  }

  HINSTANCE instance = GetModuleHandleW(nullptr);
  WNDCLASSEXW wc = {};
  wc.cbSize = sizeof(WNDCLASSEXW);
  if (!GetClassInfoExW(instance, kOverlayClassName, &wc)) {
    wc.style = CS_HREDRAW | CS_VREDRAW;
    wc.lpfnWndProc = OverlayWndProc;
    wc.hInstance = instance;
    wc.hCursor = LoadCursor(nullptr, IDC_ARROW);
    wc.lpszClassName = kOverlayClassName;
    RegisterClassExW(&wc);
  }

  RECT rect;
  GetClientRect(parent_hwnd, &rect);

  overlay_hwnd_ = CreateWindowExW(
      WS_EX_TOPMOST, kOverlayClassName, L"", WS_CHILD | WS_CLIPSIBLINGS, 0, 0,
      rect.right - rect.left, rect.bottom - rect.top, parent_hwnd, nullptr,
      instance, this);
}

LRESULT CALLBACK PrivacyOverlayWindow::OverlayWndProc(HWND hwnd, UINT message,
                                                      WPARAM wparam,
                                                      LPARAM lparam) {
  auto *self = reinterpret_cast<PrivacyOverlayWindow *>(
      GetWindowLongPtrW(hwnd, GWLP_USERDATA));

  if (message == WM_NCCREATE) {
    auto *create_struct = reinterpret_cast<CREATESTRUCTW *>(lparam);
    SetWindowLongPtrW(
        hwnd, GWLP_USERDATA,
        reinterpret_cast<LONG_PTR>(create_struct->lpCreateParams));
    return DefWindowProcW(hwnd, message, wparam, lparam);
  }

  if (message == WM_ERASEBKGND) {
    return 1;
  }

  if (message == WM_PAINT && self != nullptr) {
    PAINTSTRUCT ps;
    HDC hdc = BeginPaint(hwnd, &ps);

    RECT client_rect;
    GetClientRect(hwnd, &client_rect);

    HBRUSH bg_brush =
        CreateSolidBrush(ArgbToColorRef(self->config_.background_color));
    FillRect(hdc, &client_rect, bg_brush);
    DeleteObject(bg_brush);

    SetBkMode(hdc, TRANSPARENT);
    SetTextColor(hdc, ArgbToColorRef(self->config_.text_color));

    LONG center_y = (client_rect.bottom - client_rect.top) / 2;
    LONG horizontal_padding = 32;
    LONG text_left = (std::min)(client_rect.left + horizontal_padding,
                                client_rect.right);
    LONG text_right = (std::max)(client_rect.right - horizontal_padding,
                                 text_left);

    const bool has_title_or_lock =
        !self->config_.title.empty() || self->config_.show_lock_icon;
    if (has_title_or_lock) {
      HFONT title_font = CreateFontW(
          28, 0, 0, 0, FW_BOLD, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
          OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
          DEFAULT_PITCH | FF_SWISS, L"Segoe UI");
      HGDIOBJ old_font = SelectObject(hdc, title_font);

      RECT title_rect = client_rect;
      title_rect.left = text_left;
      title_rect.right = text_right;
      title_rect.top = center_y - 36;
      title_rect.bottom = center_y + 4;
      std::string header_text;
      if (self->config_.show_lock_icon && !self->config_.title.empty()) {
        header_text = "[LOCKED] " + self->config_.title;
      } else if (self->config_.show_lock_icon) {
        header_text = "[LOCKED]";
      } else {
        header_text = self->config_.title;
      }
      std::wstring wide_title = Utf8ToWide(header_text);
      DrawTextW(hdc, wide_title.c_str(), -1, &title_rect,
                DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS);

      SelectObject(hdc, old_font);
      DeleteObject(title_font);
    }

    if (!self->config_.subtitle.empty()) {
      HFONT sub_font = CreateFontW(
          18, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
          OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
          DEFAULT_PITCH | FF_SWISS, L"Segoe UI");
      HGDIOBJ old_font = SelectObject(hdc, sub_font);

      RECT sub_rect = client_rect;
      sub_rect.left = text_left;
      sub_rect.right = text_right;
      sub_rect.top = center_y + 10;
      sub_rect.bottom =
          (std::max)(client_rect.bottom - 24L, sub_rect.top + 24L);
      std::wstring wide_sub = Utf8ToWide(self->config_.subtitle);
      DrawTextW(hdc, wide_sub.c_str(), -1, &sub_rect,
                DT_CENTER | DT_WORDBREAK);

      SelectObject(hdc, old_font);
      DeleteObject(sub_font);
    }

    EndPaint(hwnd, &ps);
    return 0;
  }

  return DefWindowProcW(hwnd, message, wparam, lparam);
}

}  // namespace xue_hua_screen_protection
