import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// **A link the system opened Openote with, where it is not an argument.**
/// Windows and Linux put an `openote://join?…` link on the command line
/// (core/startup_args.dart). Android hands it over as an intent and macOS as
/// an event, whether or not the app is already open, so the platform side
/// (`MainActivity.kt`, `AppDelegate.swift`) holds it and this reads it: the
/// one that started the app, and any that arrives while it is open.
///
/// The link is passed on unread to [onLink] (in practice
/// `AppState.openNotebookFile`, which recognises a join link and queues the
/// Join dialog); nothing is joined without the person pressing Join.
class OpenedLinks {
  OpenedLinks._();

  static const _channel = MethodChannel('org.openote/links');

  /// Does nothing on the other systems. Safe to call once, after the app is
  /// ready to take a link.
  static Future<void> start(Future<Object?> Function(String link) onLink) async {
    if (!Platform.isAndroid && !Platform.isMacOS) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'link' && call.arguments is String) {
        await onLink(call.arguments as String);
      }
      return null;
    });
    try {
      final first = await _channel.invokeMethod<String>('initialLink');
      if (first != null && first.isNotEmpty) await onLink(first);
    } on MissingPluginException {
      // An older shell without the channel: no links, nothing else lost.
    }
  }
}
