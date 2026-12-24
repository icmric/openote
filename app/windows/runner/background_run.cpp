#include "background_run.h"

#include <flutter/method_result_functions.h>
#include <flutter/standard_method_codec.h>

#include "resource.h"

namespace {

// What the icon sends the window. Ours: nothing else here uses WM_APP.
constexpr UINT kIconMessage = WM_APP + 117;
constexpr UINT kIconId = 1;
constexpr UINT kMenuOpen = 1;
constexpr UINT kMenuQuit = 2;

std::wstring Wide(const std::string& text) {
  if (text.empty()) {
    return std::wstring();
  }
  const int size = static_cast<int>(text.size());
  const int length =
      MultiByteToWideChar(CP_UTF8, 0, text.data(), size, nullptr, 0);
  if (length <= 0) {
    return std::wstring();
  }
  std::wstring wide(static_cast<size_t>(length), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, text.data(), size, &wide[0], length);
  return wide;
}

// The string under `key`, or empty.
std::wstring Text(const flutter::EncodableMap& map, const char* key) {
  const auto found = map.find(flutter::EncodableValue(key));
  if (found == map.end()) {
    return std::wstring();
  }
  const auto* text = std::get_if<std::string>(&found->second);
  return text == nullptr ? std::wstring() : Wide(*text);
}

}  // namespace

BackgroundRun::BackgroundRun(flutter::BinaryMessenger* messenger, HWND window)
    : channel_(std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          messenger, "openote/background_run",
          &flutter::StandardMethodCodec::GetInstance())),
      window_(window),
      taskbar_created_(RegisterWindowMessageW(L"TaskbarCreated")) {
  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) { OnCall(call, std::move(result)); });
}

BackgroundRun::~BackgroundRun() { RemoveIcon(); }

void BackgroundRun::OnCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
  if (call.method_name() == "configure" && args != nullptr) {
    const auto on = args->find(flutter::EncodableValue("enabled"));
    const bool* enabled =
        on == args->end() ? nullptr : std::get_if<bool>(&on->second);
    enabled_ = enabled != nullptr && *enabled;
    open_label_ = Text(*args, "open");
    quit_label_ = Text(*args, "quit");
    result->Success();
  } else if (call.method_name() == "hide") {
    Hide();
    result->Success();
  } else if (call.method_name() == "show") {
    Show();
    result->Success();
  } else if (call.method_name() == "leave") {
    // The ordinary close, so saving, and refusing to close when a save fails,
    // are the same as when this is off.
    leaving_ = true;
    PostMessageW(window_, WM_CLOSE, 0, 0);
    result->Success();
  } else if (call.method_name() == "notify" && args != nullptr) {
    Notify(Text(*args, "title"), Text(*args, "body"));
    result->Success();
  } else {
    result->NotImplemented();
  }
}

std::optional<LRESULT> BackgroundRun::HandleMessage(UINT message,
                                                    WPARAM wparam,
                                                    LPARAM lparam) {
  if (message == taskbar_created_ && taskbar_created_ != 0) {
    // Also sent when the icon is still there (a change of display scale), so
    // the old one goes first: adding it twice fails.
    if (icon_shown_) {
      RemoveIcon();
      if (!AddIcon()) {
        Show();
      }
    }
    return std::nullopt;
  }
  switch (message) {
    case WM_CLOSE:
      if (!enabled_ || leaving_ || asked_) {
        asked_ = false;
        return std::nullopt;
      }
      asked_ = true;
      channel_->InvokeMethod(
          "close", nullptr,
          std::make_unique<
              flutter::MethodResultFunctions<flutter::EncodableValue>>(
              [this](const flutter::EncodableValue*) { asked_ = false; },
              nullptr, nullptr));
      return 0;

    // Windows is shutting down, or an installer needs the app gone.
    case WM_QUERYENDSESSION:
      leaving_ = true;
      return std::nullopt;
    case WM_ENDSESSION:
      leaving_ = wparam != FALSE;
      return std::nullopt;

    // Shown by anything at all, a second launch included: no icon needed.
    case WM_SHOWWINDOW:
      if (wparam != FALSE) {
        RemoveIcon();
        leaving_ = false;
      }
      return std::nullopt;

    case kIconMessage:
      switch (LOWORD(lparam)) {
        case WM_LBUTTONUP:
        case NIN_BALLOONUSERCLICK:
          Show();
          break;
        case WM_RBUTTONUP:
        case WM_CONTEXTMENU:
          Menu();
          break;
        default:
          break;
      }
      return 0;

    default:
      return std::nullopt;
  }
}

void BackgroundRun::Hide() {
  if (AddIcon()) {
    ShowWindow(window_, SW_HIDE);
  } else {
    ShowWindow(window_, SW_MINIMIZE);
  }
}

void BackgroundRun::Show() {
  leaving_ = false;
  ShowWindow(window_, IsIconic(window_) ? SW_RESTORE : SW_SHOW);
  SetForegroundWindow(window_);
}

bool BackgroundRun::AddIcon() {
  if (icon_shown_) {
    return true;
  }
  icon_ = NOTIFYICONDATAW{};
  icon_.cbSize = sizeof(icon_);
  icon_.hWnd = window_;
  icon_.uID = kIconId;
  icon_.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  icon_.uCallbackMessage = kIconMessage;
  // Shared: Windows owns it, so there is nothing to free.
  icon_.hIcon = static_cast<HICON>(LoadImageW(
      GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
      GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_SHARED));
  wcsncpy_s(icon_.szTip, L"Openote", _TRUNCATE);
  icon_shown_ = icon_.hIcon != nullptr && Shell_NotifyIconW(NIM_ADD, &icon_);
  return icon_shown_;
}

void BackgroundRun::RemoveIcon() {
  if (icon_shown_) {
    Shell_NotifyIconW(NIM_DELETE, &icon_);
    icon_shown_ = false;
  }
}

void BackgroundRun::Notify(const std::wstring& title,
                           const std::wstring& body) {
  if (!icon_shown_) {
    return;
  }
  NOTIFYICONDATAW note = icon_;
  note.uFlags = NIF_INFO;
  // Windows shows nothing for an empty body.
  wcsncpy_s(note.szInfoTitle, body.empty() ? L"" : title.c_str(), _TRUNCATE);
  wcsncpy_s(note.szInfo, body.empty() ? title.c_str() : body.c_str(),
            _TRUNCATE);
  note.dwInfoFlags = NIIF_NONE;
  Shell_NotifyIconW(NIM_MODIFY, &note);
}

void BackgroundRun::Menu() {
  HMENU menu = CreatePopupMenu();
  if (menu == nullptr) {
    return;
  }
  AppendMenuW(menu, MF_STRING, kMenuOpen, open_label_.c_str());
  AppendMenuW(menu, MF_STRING, kMenuQuit, quit_label_.c_str());
  SetMenuDefaultItem(menu, kMenuOpen, FALSE);
  POINT at{};
  GetCursorPos(&at);
  // Both halves are what Windows asks for, or the menu stays up when the
  // person clicks somewhere else.
  SetForegroundWindow(window_);
  const BOOL chosen =
      TrackPopupMenu(menu, TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON, at.x,
                     at.y, 0, window_, nullptr);
  PostMessageW(window_, WM_NULL, 0, 0);
  DestroyMenu(menu);
  if (chosen == static_cast<BOOL>(kMenuOpen)) {
    Show();
  } else if (chosen == static_cast<BOOL>(kMenuQuit)) {
    channel_->InvokeMethod("quit", nullptr);
  }
}
