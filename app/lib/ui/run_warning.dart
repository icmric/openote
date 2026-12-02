/// "Code runs on your computer and is not fully sandboxed" — asked before a run
/// (backlog §1.20).
///
/// **Where it lives.** One question, asked in the one place every run goes
/// through (`_run()` in `editor/code_block_view.dart`, which the Run button and
/// Ctrl+Enter both call), so it covers every language, and a language added
/// later, without a second copy. It is never asked when a language is chosen or
/// when code is written, only when something is about to run.
///
/// **Why it stays where the engine is sandboxed.** A sandbox has holes nobody
/// has found yet (§1.21 was one), so the person is told the risk whatever the
/// language.
///
/// **Don't run is the default** (it has the focus, and Esc or a click outside
/// is the same answer). The tick box is remembered only when Run is pressed
/// with it ticked; it is one app-wide setting, stored with the warning's
/// version, so it asks again once when a new language gains a Run button.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';

/// True when the code may run: the warning was dismissed earlier, or the person
/// has just pressed Run. Never throws, and answers false if the question
/// cannot be asked (no window), so a failure to ask never runs the code.
Future<bool> confirmCodeRun(BuildContext context, AppState app) async {
  if (app.codeRunWarningSilenced) return true;
  if (!context.mounted) return false;
  try {
    final answer = await showOnoteDialog<_RunAnswer>(
      context: context,
      builder: (_) => const _RunWarning(),
    );
    if (answer == null || !answer.run) return false;
    if (answer.dontAskAgain) app.silenceCodeRunWarning();
    return true;
  } catch (_) {
    return false;
  }
}

class _RunAnswer {
  const _RunAnswer({required this.run, required this.dontAskAgain});
  final bool run;
  final bool dontAskAgain;
}

class _RunWarning extends StatefulWidget {
  const _RunWarning();

  @override
  State<_RunWarning> createState() => _RunWarningState();
}

class _RunWarningState extends State<_RunWarning> {
  bool _again = false;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final l = L.of(context);
    return AlertDialog(
      title: Text(l.runWarningTitle, style: OnoteType.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.runWarningBody,
                style: OnoteType.ui.copyWith(color: s.textPrimary, height: 1.5)),
            const SizedBox(height: OnoteSpace.x4),
            InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              borderRadius: OnoteRadius.mdAll,
              onTap: () => setState(() => _again = !_again),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: OnoteSpace.x1),
                child: Row(children: [
                  Checkbox(
                    value: _again,
                    onChanged: (v) => setState(() => _again = v ?? false),
                  ),
                  const SizedBox(width: OnoteSpace.x2),
                  Expanded(
                    child: Text(l.runWarningDontShow,
                        style: OnoteType.small.copyWith(color: s.textSecondary)),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
      actions: [
        // Ticking the box and pressing "Don't run" remembers nothing.
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.pop(
              context, const _RunAnswer(run: false, dontAskAgain: false)),
          child: Text(l.runWarningDontRun),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
              context, _RunAnswer(run: true, dontAskAgain: _again)),
          child: Text(l.runWarningRun),
        ),
      ],
    );
  }
}
