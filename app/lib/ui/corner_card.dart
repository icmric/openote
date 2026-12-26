/// **A card in the corner of the window** (style guide §7k): a reminder that
/// is due, somebody asking to join, a device, an import. It covers a little of
/// the page and moves nothing.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart' show DialogError;

/// The raised surface every floating card is drawn on.
class CornerSurface extends StatelessWidget {
  const CornerSurface(
      {super.key,
      required this.child,
      this.padding = OnoteSpace.x5,
      this.elevation = 6,
      this.border});
  final Widget child;
  final double padding;
  final double elevation;

  /// The usual border colour when null.
  final Color? border;

  @override
  Widget build(BuildContext context) => Material(
        color: context.surfaces.raised,
        elevation: elevation,
        shadowColor: Colors.black.withValues(alpha: .28),
        borderRadius: OnoteRadius.lgAll,
        child: Container(
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            borderRadius: OnoteRadius.lgAll,
            border: Border.all(color: border ?? context.surfaces.border),
          ),
          child: child,
        ),
      );
}

/// A corner card that says one thing and offers what to do about it.
class CornerCard extends StatelessWidget {
  const CornerCard(
      {super.key,
      required this.icon,
      required this.title,
      this.titleLines = 3,
      this.lines = const [],
      this.lineLimit,
      this.error,
      this.warning = false,
      this.actions = const [],
      this.trailing = const [],
      this.onClose,
      this.closable = true,
      this.closeTip});

  final IconData icon;
  final String title;
  final int titleLines;

  /// What is said under the title, a line each. Empty ones are left out.
  final List<String> lines;

  /// How many lines of text each of [lines] may take; null is as many as it
  /// needs.
  final int? lineLimit;

  /// What went wrong when a button here was pressed.
  final String? error;

  /// Drawn in red: something is wrong, not only new.
  final bool warning;

  /// What can be done, the thing to do first; and at the far end, [trailing].
  final List<Widget> actions, trailing;

  /// Puts the card away. Null while it cannot be, and with [closable] false
  /// there is no cross at all: somebody is waiting on an answer.
  final VoidCallback? onClose;
  final bool closable;
  final String? closeTip;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return CornerSurface(
      border: warning ? s.danger : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon,
                size: OnoteIcon.md,
                color: warning
                    ? s.danger
                    : Theme.of(context).colorScheme.primary),
            const SizedBox(width: OnoteSpace.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: OnoteType.uiStrong.copyWith(color: s.textPrimary),
                      maxLines: titleLines,
                      overflow: TextOverflow.ellipsis),
                  for (final t in lines)
                    if (t.isNotEmpty) ...[
                      const SizedBox(height: OnoteSpace.x1),
                      Text(t,
                          style: OnoteType.small.quiet(context),
                          maxLines: lineLimit,
                          overflow:
                              lineLimit == null ? null : TextOverflow.ellipsis),
                    ],
                  if (error case final e?) DialogError(e, top: OnoteSpace.x1),
                ],
              ),
            ),
            if (closable)
              IconButton(
                icon: const Icon(Icons.close, size: OnoteIcon.sm),
                tooltip: closeTip ?? L.of(context).alertDismiss,
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
              ),
          ]),
          const SizedBox(height: OnoteSpace.x3),
          Row(children: [...actions, const Spacer(), ...trailing]),
        ],
      ),
    );
  }
}
