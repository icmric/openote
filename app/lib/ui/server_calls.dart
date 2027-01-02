/// Asking a server from a window: what is under way, and what went wrong.
library;

import 'package:flutter/widgets.dart';

import '../l10n/l10n.dart';
import '../sync/server_client.dart' show ServerProblem;
import 'join_server_dialog.dart' show serverProblemText;

/// A server's management call: `(method, path, {body})`.
typedef ManageCall = Future<Map<String, dynamic>>
    Function(String method, String path, {Object? body});

/// For a window whose buttons ask a server to do something.
///
/// [run] keeps [isBusy] and [error] right around one request, so each window
/// says a problem in the same words and never leaves a button switched off.
mixin ServerCalls<T extends StatefulWidget> on State<T> {
  /// What went wrong last, in words; null when nothing did.
  String? error;

  /// Whether the last problem was that this device was removed from the
  /// server: asking again never helps, adding the device again does.
  bool deviceOut = false;

  final _underWay = <String>{};

  /// Whether anything is under way, or the request named [key].
  bool isBusy([String? key]) =>
      key == null ? _underWay.isNotEmpty : _underWay.contains(key);

  /// What a problem is called here. A window with better words for some of
  /// them overrides this.
  String problemText(L l, ServerProblem e) => serverProblemText(l, e);

  /// Runs [work], with [isBusy] true for [key] until it ends. True when it went
  /// well; a [ServerProblem] becomes [error] and false.
  Future<bool> run(Future<void> Function() work, {String key = ''}) async {
    setState(() {
      _underWay.add(key);
      error = null;
      deviceOut = false;
    });
    try {
      await work();
      return true;
    } on ServerProblem catch (e) {
      if (mounted) {
        deviceOut = e.code == 'device_revoked';
        final l = L.of(context);
        final text = problemText(l, e);
        // The words say what to do; the line under them says what happened.
        final vague = e.code == 'busy' ||
            e.code == 'bad_answer' ||
            e.code == 'maintenance';
        setState(() => error = vague && e.status > 0
            ? '$text\n${l.serverErrDetails(e.said)}'
            : text);
      }
      return false;
    } finally {
      if (mounted) setState(() => _underWay.remove(key));
    }
  }
}
