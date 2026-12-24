#ifndef RUNNER_BACKGROUND_RUN_H_
#define RUNNER_BACKGROUND_RUN_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <shellapi.h>

#include <memory>
#include <optional>
#include <string>

// **Openote kept running when its window is closed** (issue #117): the window
// is hidden, and an icon beside the clock brings it back or quits.
//
// Off unless Dart turns it on (`lib/core/background_run.dart`), and while it is
// off nothing here changes a message. Dart decides what a close means, because
// saving comes first and that is Dart's; this file only hides, shows and draws
// the icon.
//
// **It must always be possible to leave.** A close is handed to Dart once. If
// Dart has not answered by the next one, that close goes the ordinary way. The
// icon is there exactly while the window is hidden, is put back if Explorer
// restarts, and if it cannot be drawn the window is minimised instead of
// hidden, so there is always something to click. When Windows is shutting down
// or an installer asks, closes are left alone.
class BackgroundRun {
 public:
  BackgroundRun(flutter::BinaryMessenger* messenger, HWND window);
  ~BackgroundRun();

  // The window's messages, before Flutter sees them. A value means handled.
  std::optional<LRESULT> HandleMessage(UINT message, WPARAM wparam,
                                       LPARAM lparam);

 private:
  void OnCall(const flutter::MethodCall<flutter::EncodableValue>& call,
              std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                  result);

  // Hides the window with the icon up, or minimises it when there is none.
  void Hide();
  void Show();
  bool AddIcon();
  void RemoveIcon();
  void Notify(const std::wstring& title, const std::wstring& body);
  void Menu();

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  HWND window_ = nullptr;
  NOTIFYICONDATAW icon_{};
  bool icon_shown_ = false;

  // Explorer sends this when the taskbar is made again.
  UINT taskbar_created_ = 0;

  bool enabled_ = false;
  std::wstring open_label_;
  std::wstring quit_label_;

  // A close has been handed to Dart and not yet answered.
  bool asked_ = false;

  // The app is leaving: closes go the ordinary way.
  bool leaving_ = false;
};

#endif  // RUNNER_BACKGROUND_RUN_H_
