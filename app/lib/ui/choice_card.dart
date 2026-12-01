import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// One choice of several, as a bordered card with a radio, a name and one
/// line saying what it means: Export's formats, a merge's *Each as a group*,
/// the OneNote import's *Separate notebooks*.
///
/// Sits inside a [RadioGroup] of the same [T], which holds the value and the
/// change. The chosen card is outlined in the ink hue on a faint tint of it.
class ChoiceCard<T> extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.value,
    required this.selected,
    required this.title,
    required this.line,
    this.tileKey,
  });

  final T value;
  final bool selected;
  final String title;
  final String line;

  /// The radio tile's own key, for tests that tap it.
  final Key? tileKey;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: .10)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: selected ? scheme.primary : s.border),
        ),
        child: RadioListTile<T>(
          key: tileKey,
          value: value,
          dense: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          title: Text(title,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          subtitle: Text(line,
              style: TextStyle(fontSize: 11, color: s.textSecondary)),
        ),
      ),
    );
  }
}
