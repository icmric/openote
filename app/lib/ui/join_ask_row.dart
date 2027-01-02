/// Someone waiting to be let in, with **Let in** and **Decline**: the same row
/// on People, on Notebooks and in a notebook's Share (style guide §7h-3).
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../l10n/planner_words.dart';
import '../sync/device_label.dart';
import '../sync/server_sharing.dart' show ShareRequest;
import 'onote_dialog.dart';

class JoinAskRow extends StatelessWidget {
  const JoinAskRow(
      {super.key, required this.name, required this.lines, this.onAnswer});
  final String name;
  final List<String> lines;

  /// Told whether to let them in; null while an answer is on its way.
  final void Function(bool yes)? onAnswer;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final answer = onAnswer;
    return DialogRow(name, lines: lines, actions: [
      OutlinedButton(
          onPressed: answer == null ? null : () => answer(true),
          child: Text(l.shareLetIn)),
      const SizedBox(width: 4),
      TextButton(
          onPressed: answer == null ? null : () => answer(false),
          child: Text(l.shareDecline)),
    ]);
  }
}

/// What someone who wants a notebook asked for, when, and on what.
String joinAskLine(L l, ShareRequest r) => [
      r.level == 'write'
          ? l.shareAskedEdit(askedWhenIn(l, r.at))
          : l.shareAskedView(askedWhenIn(l, r.at)),
      DeviceLabels.kindOf(l, r.platform),
    ].whereType<String>().join(' · ');
