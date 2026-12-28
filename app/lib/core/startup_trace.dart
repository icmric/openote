import 'dart:async' show Timer;
import 'dart:io' show File, FileMode, Platform, stderr;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';

/// Times the steps between the process starting and the first real page being
/// drawn, and how long a window or a notebook switch takes to appear. Silent
/// unless the environment variable `OPENOTE_STARTUP_TRACE` is set, so it costs
/// nothing for anyone else. It is how speed is measured on every platform with
/// one set of numbers.
///
/// Set it to `1` to print to the error output, or to a file path to add the
/// lines to that file (a windowed app on Windows has no error output to look
/// at).
class StartupTrace {
  StartupTrace._();

  static final Stopwatch _clock = Stopwatch()..start();
  static final String? _where =
      kIsWeb ? null : Platform.environment['OPENOTE_STARTUP_TRACE'];
  static final bool _on = _where != null;
  static bool _made = false;

  /// Prints "name: milliseconds since main() began".
  static void mark(String name) {
    if (!_on) return;
    final line = 'STARTUP ${_clock.elapsedMilliseconds}ms $name '
        'at=${DateTime.now().millisecondsSinceEpoch}';
    final path = _where!;
    if (path == '1' || path.isEmpty) {
      stderr.writeln(line);
    } else {
      try {
        if (!_made) {
          // The folder may not exist yet (C:\Temp on a fresh machine).
          _made = true;
          File(path).parent.createSync(recursive: true);
        }
        File(path).writeAsStringSync('$line\n', mode: FileMode.append);
      } catch (_) {/* a trace that cannot be written must never matter */}
    }
  }

  /// Marks the first frame drawn after this call.
  static void markNextFrame(String name) {
    if (!_on) return;
    SchedulerBinding.instance.addPostFrameCallback((_) => mark(name));
  }

  /// Writes each time the app's own thread was away for more than a fifth of a second: when it
  /// ended and how long it lasted. Nothing is read or kept; it only checks a timer came on time.
  static void watchStalls() {
    if (!_on) return;
    final t = Stopwatch()..start();
    var last = 0;
    Timer.periodic(const Duration(milliseconds: 25), (_) {
      final now = t.elapsedMilliseconds;
      final late = now - last - 25;
      last = now;
      // stays-english: a timing label, never shown
      if (late > 200) mark('stall: the app was busy for $late ms');
    });
  }

  /// Writes how long after a mouse button goes down, and after it comes up,
  /// the next frame is drawn, which is when a press first shows. A press that
  /// changes nothing draws no frame, and says so after a third of a second.
  static void watchPointers() {
    if (!_on) return;
    GestureBinding.instance.pointerRouter.addGlobalRoute((PointerEvent e) {
      final String what;
      if (e is PointerDownEvent) {
        what = 'down';
      } else if (e is PointerUpEvent) {
        what = 'up';
      } else {
        return;
      }
      final t = Stopwatch()..start();
      var seen = false;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        seen = true;
        // stays-english: a timing label, never shown
        mark('press: frame ${t.elapsedMilliseconds} ms after $what');
      });
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        // stays-english: a timing label, never shown
        if (!seen) mark('press: no frame within 300 ms of $what');
      });
    });
  }
}
