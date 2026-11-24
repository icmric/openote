import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme/appearances.dart';
import '../theme/tokens.dart';

/// **The looks, as a gallery** (Settings > Appearance).
///
/// Every appearance is a small picture of itself: its own page, side strip,
/// text and accent, drawn from the colours it really has (`surfaces`), so what
/// you see is what you get. One tap chooses.
///
/// Two shapes, one set of cards:
///  * **Not following the computer:** one row of every look, light ones then
///    dark ones; the one you tap is the one shown.
///  * **Following the computer:** the cards split into "when my computer is
///    light" and "when my computer is dark", one choice in each.
///
/// The cards wrap, so a narrow window stacks them instead of squeezing or
/// clipping them. The model underneath is unchanged: `themeMode` plus one
/// appearance for the light slot and one for the dark slot.
class ThemeGallery extends StatelessWidget {
  const ThemeGallery({super.key, required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final platform = MediaQuery.platformBrightnessOf(context);
    final light = appearancesOf(Brightness.light);
    final dark = appearancesOf(Brightness.dark);

    if (!app.matchesComputer) {
      final shown = app.shownAppearance(platform);
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: _Cards(
          app: app,
          cards: [...light, ...dark],
          selected: {shown},
          groupLabel: l.settingsThemeGallery,
        ),
      );
    }

    final night = platform == Brightness.dark;
    final showing = night ? app.darkAppearance : app.lightAppearance;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Caption(l.settingsWhenLight),
          _Cards(
            app: app,
            cards: light,
            selected: {app.lightAppearance},
            groupLabel: l.settingsWhenLight,
          ),
          const SizedBox(height: 14),
          _Caption(l.settingsWhenDark),
          _Cards(
            app: app,
            cards: dark,
            selected: {app.darkAppearance},
            groupLabel: l.settingsWhenDark,
          ),
          const SizedBox(height: 10),
          Text(
            night
                ? l.settingsThemeFollowingDark(showing.name(l))
                : l.settingsThemeFollowingLight(showing.name(l)),
            style: TextStyle(
                fontSize: 11, color: context.surfaces.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.surfaces.textSecondary),
        ),
      );
}

class _Cards extends StatelessWidget {
  const _Cards({
    required this.app,
    required this.cards,
    required this.selected,
    required this.groupLabel,
  });

  final AppState app;
  final List<OnoteAppearance> cards;
  final Set<OnoteAppearance> selected;
  final String groupLabel;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: groupLabel,
        child: Wrap(
          spacing: 8,
          runSpacing: 12,
          children: [
            for (final a in cards)
              LookCard(
                appearance: a,
                selected: selected.contains(a),
                onPressed: () => app.chooseAppearance(a),
              ),
          ],
        ),
      );
}

/// One look: a picture of it, its name, and a tick when it is the chosen one.
/// A hand pointer and a hover box, like every pressable thing (style guide
/// 7a.2); selection is the ring and the tick, never colour alone.
class LookCard extends StatelessWidget {
  const LookCard({
    super.key,
    required this.appearance,
    required this.selected,
    required this.onPressed,
  });

  final OnoteAppearance appearance;
  final bool selected;
  final VoidCallback onPressed;

  static const double width = 80;
  static const double previewHeight = 54;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final name = appearance.name(l);
    final family = appearance.brightness == Brightness.dark
        ? l.settingsThemeDark
        : l.settingsThemeLight;
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: name == family ? name : '$name, $family',
      excludeSemantics: true,
      onTap: onPressed,
      child: InkWell(
        onTap: onPressed,
        mouseCursor: SystemMouseCursors.click,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: previewHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected ? scheme.primary : appearance.surfaces.border,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: _Preview(appearance: appearance),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (selected) ...[
                    Icon(Icons.check, size: 12, color: scheme.primary),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 14 / 11,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: context.surfaces.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The picture: the page, the strip down its side, three lines of text and a
/// touch of the accent, in the appearance's own colours.
class _Preview extends StatelessWidget {
  const _Preview({required this.appearance});

  final OnoteAppearance appearance;

  @override
  Widget build(BuildContext context) {
    final s = appearance.surfaces;
    Widget line(double fraction, double alpha, {double h = 4}) =>
        FractionallySizedBox(
          widthFactor: fraction,
          alignment: Alignment.centerLeft,
          child: Container(
            height: h,
            decoration: BoxDecoration(
              color: s.textPrimary.withValues(alpha: alpha),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
    return ColoredBox(
      color: s.canvas,
      child: Row(
        children: [
          Container(
            width: 16,
            decoration: BoxDecoration(
              color: s.chrome,
              border: Border(right: BorderSide(color: s.border)),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(.42, 1, h: 5),
                  const SizedBox(height: 5),
                  line(1, .8),
                  const SizedBox(height: 5),
                  line(.6, .45),
                  const SizedBox(height: 5),
                  Container(
                    width: 14,
                    height: 4,
                    decoration: BoxDecoration(
                      color: appearance.accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
