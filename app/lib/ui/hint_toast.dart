/// A one-line hint with one button, shown as the app's ordinary notice.
///
/// Hints are rare and each is tied to an action the person has just taken; when
/// one may be shown is decided by `HintLedger` (`state/hint_ledger.dart`), not
/// here. This only draws it, so every hint looks and times out like any other
/// notice (`toast.dart`) and, being a notice, shows above an open menu.
library;

import 'package:flutter/material.dart';

import '../viewer/viewer_mode.dart';
import 'toast.dart';

/// Shows [text] with a button [action] that runs [onAction]. Does nothing when
/// [context] is no longer in a window.
void showHint(
  BuildContext context, {
  required String text,
  required String action,
  required VoidCallback onAction,
}) {
  if (!context.mounted || inWebViewer) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showToast(SnackBar(
    key: const ValueKey('hint-toast'),
    content: Text(text),
    action: SnackBarAction(label: action, onPressed: onAction),
  ));
}
