import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'toast.dart';

/// **Details (advanced)**: the technical half of a problem, folded away.
///
/// The sentence above it says what happened in plain words; this holds what
/// only a bug report needs (an error from the system, a path), selectable so
/// it can be copied. One look everywhere it appears, so it was written once.
class AdvancedDetails extends StatelessWidget {
  const AdvancedDetails(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Theme(
      // The divider lines an ExpansionTile draws by default cut a dialog in
      // half for one folded line of text.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        dense: true,
        title: Text(L.of(context).commonDetailsAdvanced,
            style: OnoteType.caption.copyWith(color: s.textSecondary)),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: SelectableText(text,
                style: OnoteType.mono.copyWith(color: s.textSecondary)),
          ),
        ],
      ),
    );
  }
}

/// A notice at the foot of the window for a problem whose cause is technical:
/// the plain sentence, and a **Details** button that opens it with the
/// system's own words under [AdvancedDetails]. A notice cannot hold the fold
/// itself, and dropping the reason would leave nothing for a bug report.
void showProblemToast(BuildContext context, String message,
    {Object? details}) {
  if (!context.mounted) return;
  final detail = details == null ? '' : '$details';
  ScaffoldMessenger.of(context).showToast(SnackBar(
    content: Text(message),
    action: detail.isEmpty
        ? null
        : SnackBarAction(
            label: L.of(context).commonDetails,
            onPressed: () => showOnoteDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                content: SizedBox(
                  width: 420,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text(message), AdvancedDetails(detail)],
                  ),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(L.of(ctx).commonClose)),
                ],
              ),
            ),
          ),
  ));
}
