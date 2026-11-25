import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../theme/onote_theme.dart';

/// What a badge's colour says. Colour never says it alone (style guide §3.5):
/// the button's tooltip names it.
enum BadgeTone { plain, warn, danger }

/// The small number on a top-bar button (Study, Planner).
///
/// One widget so every badge is the same size, place and type, and so the cap
/// is applied once: **more than nine shows as "9+"** (owner, 25 Nov). A
/// badge is a nudge, not a tally; the panel behind it has the real number.
///
/// Placed inside the button's `Stack`, at its top-right corner, and ignores
/// the pointer so the button underneath still takes the click.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, this.tone = BadgeTone.plain});

  final int count;
  final BadgeTone tone;

  /// The largest number a badge prints; above it, [badgeText] adds a plus.
  static const cap = 9;

  /// "9+" past the cap, else the number, shaped for the language.
  static String badgeText(L l, int count) =>
      count > cap ? l.barBadgeOverflow(cap) : l.barBadgeCount(count);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (tone) {
      BadgeTone.plain => (scheme.primary, scheme.onPrimary),
      BadgeTone.warn => (OnoteColors.brass500, Colors.white),
      BadgeTone.danger => (OnoteColors.danger, Colors.white),
    };
    return Positioned(
      right: 2,
      top: 2,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(badgeText(L.of(context), count),
              style: TextStyle(
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: fg)),
        ),
      ),
    );
  }
}
