import 'dart:io';

import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';

import 'in_page_video.dart';
import 'media_foundation_native.dart'
    if (dart.library.js_interop) 'media_foundation_web.dart';

/// Why a machine cannot play video in the page, when it cannot.
enum VideoUnavailable {
  /// It can. Nothing to say.
  none,

  /// Linux: libmpv is a distribution package and this machine has not got it.
  /// Nothing Openote can download will help; the answer is a package name.
  missingSystemLibrary,

  /// Windows without Media Foundation: an "N" edition that has not got the
  /// Media Feature Pack. The video plays in another app instead.
  noWindowsMedia,
}

/// Whether this machine can actually play video, and why not when it cannot.
///
/// Linux plays through libmpv (media_kit), a system library — `mpv-libs` on
/// Fedora, `libmpv2` on Debian and Ubuntu — declared as a dependency by the
/// .rpm and the .deb, so the package manager normally installs it alongside
/// Openote. Windows and macOS play through the system's own engine (see
/// in_page_video.dart), which every supported version has, so there is
/// nothing to look for: whether one particular file plays is answered when it
/// is opened. (Windows carried libmpv beside the app until 18 Dec 2026, and
/// before 30 Nov fetched it the first time somebody played a video.)
///
/// None of those is a state a widget may discover by throwing. Availability is
/// resolved ONCE, at startup, before any block asks to play something: a throw
/// inside a widget build is a red screen where a card belongs.
abstract final class VideoPlayback {
  static bool _tried = false;
  static bool _available = false;
  static Object? _error;
  static VideoUnavailable _reason = VideoUnavailable.none;

  /// True when a [Player] can be created. Resolved by [probe]; false until then.
  static bool get available => _available;

  /// What went wrong, for **Details (advanced)**. Null when nothing did.
  static Object? get error => _error;

  /// Which of the three situations this machine is in.
  static VideoUnavailable get reason => _reason;

  /// Load the engine, once. Safe to call more than once and safe to call on a
  /// machine that has not got one — the whole point is that it does not throw.
  static Future<void> probe() async {
    if (_tried) return;
    _tried = true;
    await _resolve();
  }

  static Future<void> _resolve() async {
    _error = null;
    if (Platform.isWindows) _forgetDownloadedPlayer();
    if (InPageVideo.engine == VideoEngine.system) {
      // The player links Media Foundation only when first used (see
      // windows/CMakeLists.txt), so ask for it here, before Play is offered,
      // rather than let the first Play find it missing.
      if (Platform.isWindows) {
        try {
          loadMediaFoundation();
        } catch (e) {
          _error = e;
          _available = false;
          _reason = VideoUnavailable.noWindowsMedia;
          return;
        }
      }
      _available = true;
      _reason = VideoUnavailable.none;
      return;
    }
    try {
      MediaKit.ensureInitialized();
      _available = true;
      _reason = VideoUnavailable.none;
    } catch (e) {
      _error = e;
      _available = false;
      _reason = VideoUnavailable.missingSystemLibrary;
    }
  }

  /// **The player a Windows build used to download**, 48 MB in this
  /// device's app folder, which nothing loads any more: Windows plays
  /// video through its own engine. Only that folder, never anything of a notebook's:
  /// a video lives in `<notebook>.onotebook/media/`. Quietly, after start-up;
  /// a failure leaves it for next time.
  static void _forgetDownloadedPlayer() {
    () async {
      try {
        final dir = Directory('${(await getApplicationSupportDirectory()).path}'
            '${Platform.pathSeparator}video-engine');
        if (await dir.exists()) await dir.delete(recursive: true);
      } catch (_) {}
    }();
  }

  /// The install commands for a machine that cannot play video, as typed.
  /// The sentences around them are `videoLinuxAdvice`, in the reader's
  /// language; the commands stay as they are (wording sheet 14, Q4).
  static const missingLibraryCommands =
      // stays-english: shell commands and distribution names
      'Fedora, RHEL:  sudo dnf install mpv-libs\n'
      'Debian, Ubuntu:  sudo apt install libmpv2  (older: libmpv1)';

  /// Pretend the library is missing, for tests that need the fallback path.
  /// No effect in a release build's normal flow, which only calls [probe].
  static void debugSetAvailable(bool value,
      {Object? error, VideoUnavailable? reason}) {
    _tried = true;
    _available = value;
    _error = error;
    _reason = reason ??
        (value ? VideoUnavailable.none : VideoUnavailable.missingSystemLibrary);
  }
}
