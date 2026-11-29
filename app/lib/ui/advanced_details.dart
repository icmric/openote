import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';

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
