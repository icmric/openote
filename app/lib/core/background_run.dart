/// Openote kept running when its window is closed (issue #117), so notes keep
/// syncing and reminders still come. Off until it is turned on in Settings, and
/// Windows only for now; `windows/runner/background_run.cpp` is the other half.
///
/// A close saves first, then hides the window. Leaving for good always goes
/// through the ordinary close, so what holds a close back (a save that failed,
/// a copy still being written) holds this one back too, with the window shown
/// so the person can see why.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show FocusManager;

import '../planner/alerts.dart';
import '../state/app_state.dart';

/// The answer to the note shown on the first close.
enum FirstClose { keepRunning, closeCompletely }

class BackgroundRun {
  BackgroundRun(this.app, {required this.askFirst, this.onHidden});

  final AppState app;

  /// Shows the note. Null when it was dismissed: then nothing happens and the
  /// window stays.
  final Future<FirstClose?> Function() askFirst;

  /// The window went out of sight or came back.
  final void Function(bool hidden)? onHidden;

  static const channel = MethodChannel('openote/background_run');

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  bool _hidden = false;
  bool _closing = false;

  /// Whether a hide was already refused for a save that failed.
  bool _heldBack = false;
  Object? _told;
  final Set<String> _announced = {};

  void start() {
    if (!supported) return;
    channel.setMethodCallHandler((call) async {
      // Answered at once: the runner takes a slow answer to mean we are stuck,
      // and lets the next close through.
      switch (call.method) {
        case 'close':
          unawaited(_close());
        case 'quit':
          unawaited(leave());
      }
    });
    app.addListener(_configure);
    app.planner.addListener(_announce);
    _configure();
  }

  void dispose() {
    if (!supported) return;
    app.removeListener(_configure);
    app.planner.removeListener(_announce);
    channel.setMethodCallHandler(null);
  }

  Future<void> _call(String method, [Map<String, Object?>? args]) async {
    try {
      await channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // A runner from before this: closing simply closes.
    }
  }

  void _configure() {
    final l = app.strings;
    final now = (app.keepRunning, l.localeName);
    if (now == _told) return;
    _told = now;
    unawaited(_call('configure', {
      'enabled': app.keepRunning,
      'open': l.commonOpen,
      'quit': l.backgroundQuit,
    }));
  }

  Future<void> _close() async {
    if (_closing) return; // the note is up, or it is saving
    _closing = true;
    try {
      if (!app.keepRunningNoted) {
        final answer = await askFirst();
        if (answer == null) return;
        app.noteKeepRunning();
        if (answer == FirstClose.closeCompletely) {
          app.setKeepRunning(false);
          return leave();
        }
      }
      // Ends any typing, which writes it, and stops the caret blinking all
      // night in a window nobody can see.
      FocusManager.instance.primaryFocus?.unfocus();
      if (!await app.saveNow() && !_heldBack) {
        // The status bar says why. Closing again hides it anyway: it keeps
        // running, so it goes on trying.
        _heldBack = true;
        return;
      }
      _heldBack = false;
      _setHidden(true);
      await _call('hide');
    } finally {
      _closing = false;
    }
  }

  /// Leave for good, by the ordinary close.
  Future<void> leave() async {
    // What closing would cut short is asked about, and that needs a window.
    if (app.exitWouldAsk) await comeBack();
    await _call('leave');
  }

  /// Show the window: something needs the person, or the close was refused.
  Future<void> comeBack() async {
    if (!supported) return;
    await _call('show');
  }

  /// The window was shown again, however that came about.
  void shown() => _setHidden(false);

  void _setHidden(bool hidden) {
    if (_hidden == hidden) return;
    _hidden = hidden;
    _announced
      ..clear()
      ..addAll([for (final a in app.planner.pendingAlerts) a.id]);
    onHidden?.call(hidden);
  }

  /// A reminder that comes due with the window hidden is said by Windows; the
  /// card is in the corner as usual when the window is opened.
  void _announce() {
    if (!_hidden) return;
    for (final PlannerAlert a in [...app.planner.pendingAlerts]) {
      if (!_announced.add(a.id)) continue;
      unawaited(_call('notify', {'title': a.title, 'body': a.subtitle ?? ''}));
    }
  }
}
