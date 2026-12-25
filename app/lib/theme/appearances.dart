import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import 'onote_theme.dart';
import 'tokens.dart';

/// **One built-in appearance, as data.**
///
/// Until the theme catalogue (#12) this app had exactly two `ThemeData`s —
/// one light, one dark — handed to `MaterialApp` as `theme:` and
/// `darkTheme:`. An appearance is a registry entry instead: the catalogue is a
/// list of these, Settings persists ids, and `MaterialApp` is handed whichever
/// two entries the student has chosen.
///
/// **There are two choices, not one.** `MaterialApp` has a light slot and a
/// dark slot, and Auto / Light / Dark (`ThemeMode`) decides which slot is
/// showing. So the student picks the appearance for each slot: a light one and
/// a dark one. Nothing here reads the platform brightness — that is the mode's
/// job — so a student's choice for one slot can never be lost by the other.
@immutable
class OnoteAppearance {
  const OnoteAppearance({
    required this.id,
    required this.brightness,
    required this.name,
    required this.surfaces,
    this.primary,
    this.minTextContrast = 4.5,
  });

  /// Stable, machine-readable, and persisted. Never rename a live id: a
  /// student's saved choice is a string, and renaming it silently reverts them
  /// to the default.
  final String id;

  /// Which slot this appearance fills. It also tells Material whether the
  /// theme is a light or a dark one (text selection, scrollbars, status bar).
  final Brightness brightness;

  /// The name shown in Settings, in the student's language.
  final String Function(L l) name;

  /// This appearance's colour roles — the page, the chrome, the borders and
  /// the three text levels. This is what makes two dark appearances differ.
  final OnoteSurfaces surfaces;

  /// The accent colour (links, selection, focus rings). Null means the app's
  /// default for the family.
  final Color? primary;

  /// The text contrast this appearance promises, checked by a test: 4.5 is
  /// the WCAG minimum for AA text, 7 is AAA, which the high-contrast
  /// appearances commit to.
  final double minTextContrast;

  /// The accent colour this appearance paints with.
  Color get accent => primary ?? onoteDefaultPrimary(brightness);

  /// The `ThemeData` this appearance paints with.
  ThemeData buildTheme() => onoteTheme(brightness,
      surfaces: surfaces, primaryColor: primary);
}

String _lightName(L l) => l.settingsThemeLight;
String _nightInkName(L l) => l.appearanceNightInk;
String _midnightName(L l) => l.appearanceMidnight;
String _highContrastName(L l) => l.appearanceHighContrast;

/// **The catalogue of built-in appearances, in Settings order.** New entries
/// append here and nowhere else; the first of each family is that family's
/// default.
final List<OnoteAppearance> appearances = [
  const OnoteAppearance(
      id: 'light',
      brightness: Brightness.light,
      name: _lightName,
      surfaces: OnoteSurfaces.light),
  const OnoteAppearance(
      id: 'night-ink',
      brightness: Brightness.dark,
      name: _nightInkName,
      surfaces: OnoteSurfaces.dark),
  // Midnight: the page itself is black (not a dark grey), for screens where
  // black is off and for anyone who wants the page to disappear.
  const OnoteAppearance(
      id: 'midnight',
      brightness: Brightness.dark,
      name: _midnightName,
      surfaces: OnoteSurfaces.midnight),
  // High contrast, light and dark: pure black on white and white on black,
  // firm borders, and every text role at 7:1 or better.
  const OnoteAppearance(
      id: 'high-contrast-light',
      brightness: Brightness.light,
      name: _highContrastName,
      surfaces: OnoteSurfaces.highContrastLight,
      primary: OnoteColors.ink800,
      minTextContrast: 7),
  const OnoteAppearance(
      id: 'high-contrast-dark',
      brightness: Brightness.dark,
      name: _highContrastName,
      surfaces: OnoteSurfaces.highContrastDark,
      primary: OnoteColors.ink200,
      minTextContrast: 7),
];

/// The entries of one family, in Settings order. Never empty for either
/// family: the first entry of each is the default.
List<OnoteAppearance> appearancesOf(Brightness family,
        [List<OnoteAppearance>? from]) =>
    [
      for (final a in from ?? appearances)
        if (a.brightness == family) a
    ];

/// The entry [id] names **within [family]**, or that family's default for an id
/// this build does not know, or one that belongs to the other family. A saved
/// choice from a newer Openote must not crash an older one, and a dark id found
/// in the light slot must not paint a dark theme there.
OnoteAppearance appearanceById(String? id, Brightness family,
    [List<OnoteAppearance>? from]) {
  final own = appearancesOf(family, from);
  return own.firstWhere((a) => a.id == id, orElse: () => own.first);
}

/// **The two `ThemeData`s `MaterialApp` is handed.** [light] fills the light
/// slot and [dark] the dark one; Auto / Light / Dark picks between them. No
/// mode and no platform read here — that is what lets every combination of
/// mode and system setting show exactly what the student chose.
({ThemeData light, ThemeData dark}) themesFor(
        OnoteAppearance light, OnoteAppearance dark) =>
    (light: light.buildTheme(), dark: dark.buildTheme());

/// The pair for screens drawn before the student's settings are known (startup
/// errors, the blocked-workspace screen): each family's default.
({ThemeData light, ThemeData dark}) defaultThemes() => themesFor(
    appearanceById(null, Brightness.light),
    appearanceById(null, Brightness.dark));
