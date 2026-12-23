import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// **A link tapped on an Android phone.** Android hands an `openote://join?…`
/// link to the app as an intent, not as a command-line argument, so the
/// activity (`MainActivity.kt`) holds it and this reads it: the one that
/// started the app, and any that arrives while it is open.
///
/// The link is passed on unread to [onLink] (in practice
/// `AppState.openNotebookFile`, which recognises a join link and queues the
/// Join dialog); nothing is joined without the person pressing Join.
class AndroidLinks {
  AndroidLinks._();

  static const _channel = MethodChannel('org.openote/links');

  /// Does nothing off Android. Safe to call once, after the app is ready to
  /// take a link.
  static Future<void> start(Future<Object?> Function(String link) onLink) async {
    if (!Platform.isAndroid) return;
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
