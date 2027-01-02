import 'package:flutter/material.dart';

import 'tokens.dart';

/// Style-guide tokens (docs/05-style-guide.md §3). Single source of truth for color.
/// Fallback families searched, in order, for glyphs the chosen font lacks.
///
/// This is what makes imported OneNote notes legible. A maths note is full of
/// characters outside a UI font's coverage — ∃ ∀ ∧ ∨ ⊆ ⊘ ¬ ℝ, arrows, Greek —
/// and a font without the glyph renders nothing useful. Flutter only consults
/// these when the primary family has no glyph, so naming them costs nothing for
/// ordinary text and is the difference between a symbol and a blank box.
///
/// Deliberately cross-platform and ordered widest-coverage-first, because we
/// bundle no fonts yet (style guide §4.1): Windows ships Segoe UI Symbol and
/// Cambria Math, macOS/iOS ship Apple Symbols and STIX, most Linux desktops ship
/// DejaVu Sans and Noto. Naming a family that isn't installed is harmless — it
/// is skipped. Bundling a known-coverage font is the durable fix; until then
/// this removes the worst of the platform variance.
///
/// **Order is load-bearing, not cosmetic.** Verified against the actual cmaps of
/// the shipped Windows fonts: `Segoe UI Symbol` covers ∧ ∀ ∃ ℤ ⊆ ∅ and 7 500
/// other code points, while `Symbol` and `Wingdings` cover only ~400 — *and they
/// also claim `U+00AC`*, where Symbol's glyph is a left arrow rather than the
/// negation sign. Putting them last means they are only ever reached for
/// characters nothing else defines, i.e. the Private Use Area. Move them earlier
/// and ordinary punctuation starts rendering as dingbats.
///
/// Family names are the OS-resolvable ones, checked against each font's name
/// table — a misspelled family fails silently, which is the worst possible
/// failure mode here. `Cambria Math` is a separate face inside `cambria.ttc`.
const List<String> onoteFontFallback = <String>[
  'Segoe UI Symbol', // Windows: broad symbol/arrow/maths coverage
  'Cambria Math', // Windows: maths operators, blackboard bold
  'Apple Symbols', // macOS
  'STIX Two Math', // macOS/cross-platform maths
  'Noto Sans Symbols 2',
  'Noto Sans Math',
  'DejaVu Sans', // Linux workhorse, very wide BMP coverage
  // **CJK.** Inter has no Chinese, Japanese or Korean glyphs at all, so once
  // Openote could be read in Chinese the interface itself depended on this
  // list resolving them. Named per platform rather than trusted to the
  // engine's own system fallback: that fallback exists, but "it usually
  // works" is not a thing to find out from a screenshot of tofu. Every one of
  // these ships with its OS by default, and naming a font that is not
  // installed costs nothing.
  'Microsoft YaHei', // Windows: Simplified Chinese
  'Microsoft JhengHei', // Windows: Traditional Chinese
  'Yu Gothic', // Windows: Japanese
  'Malgun Gothic', // Windows: Korean
  'PingFang SC', // macOS: Simplified Chinese
  'PingFang TC', // macOS: Traditional Chinese
  'Hiragino Sans', // macOS: Japanese
  'Apple SD Gothic Neo', // macOS: Korean
  'Noto Sans CJK SC', // Linux, and the usual fontconfig answer
  'Noto Sans CJK TC',
  'Noto Sans CJK JP',
  'Noto Sans CJK KR',
  // Office stores a Symbol/Wingdings character as U+F000+n in the Private Use
  // Area, and no ordinary font claims the PUA — so those characters render as
  // blank boxes however good the rest of the fallback chain is. Microsoft's own
  // Symbol and Wingdings map that range in their cmaps, so naming them resolves
  // the glyph the document actually meant. Deliberately *not* translated to
  // "real" Unicode in the importer: Symbol's 0xAC is ← while a user typing ¬
  // means U+00AC, and there is no way to tell those apart after the fact, so
  // guessing would corrupt content. Let the font that defines the encoding draw
  // it.
  'Symbol',
  'Wingdings',
  'Segoe UI Emoji',
  'Apple Color Emoji',
  'Noto Color Emoji',
];

abstract final class OnoteColors {
  // Ink (primary)
  static const ink50 = Color(0xFFEEF0FF);
  static const ink100 = Color(0xFFDFE2FF);
  static const ink200 = Color(0xFFC2C7FB);
  static const ink300 = Color(0xFF9AA0F5);
  static const ink400 = Color(0xFF7B7FEE);
  static const ink500 = Color(0xFF5B5BE6);
  static const ink600 = Color(0xFF4A45D6);
  static const ink700 = Color(0xFF3D38B4);
  static const ink800 = Color(0xFF302B8C);
  static const ink900 = Color(0xFF20205C);
  // Brass (accent)
  static const brass100 = Color(0xFFFBEFD3);
  static const brass400 = Color(0xFFEBB24A);
  static const brass500 = Color(0xFFD9971F);
  static const brass700 = Color(0xFF9A6A12);
  // Paper & graphite (light)
  static const paper0 = Color(0xFFFFFFFF);
  static const paper50 = Color(0xFFFAF9F7);
  static const paper100 = Color(0xFFF2F1ED);
  static const paper200 = Color(0xFFE7E5DF);
  static const paper300 = Color(0xFFD6D3CA);
  static const graphite400 = Color(0xFF9A968C);
  static const graphite500 = Color(0xFF6E6B63);
  static const graphite700 = Color(0xFF403D38);
  static const graphite900 = Color(0xFF211F1B);
  // Night ink (dark)
  static const night0 = Color(0xFF17161C);
  static const night50 = Color(0xFF1E1D24);
  static const night100 = Color(0xFF26252E);
  static const night200 = Color(0xFF33313C);
  static const night300 = Color(0xFF45424F);
  static const moon0 = Color(0xFFF6F4FA);
  static const moon100 = Color(0xFFE6E3EC);
  static const moon300 = Color(0xFFB8B4C2);
  static const moon400 = Color(0xFF8E8A99);
  // Semantic
  // Read danger and success through `context.surfaces`, which picks the light
  // or dark one. The exception is a filled red button, [danger] in both.
  static const danger = Color(0xFFC63838);
  static const dangerDark = Color(0xFFF07373);
  static const success = Color(0xFF2E8B57);
  static const successDark = Color(0xFF5FCB8A);

  /// Reversible caution (style guide §3.5): a sentence to read before acting
  /// that is not about loss. Always with an icon. Read it through
  /// `context.surfaces.warning`, which picks the light or dark one.
  static const warning = Color(0xFFC67A12);
  static const warningDark = Color(0xFFF0B03E);

  /// Default content-ink pen colors (style guide §3.6).
  static const penColors = <Color>[
    graphite900,
    Color(0xFF2F6FB3),
    danger,
    success,
    Color(0xFF6A4BC0),
    brass500,
  ];
  /// Also the swatch order. The first pen colour is the DEFAULT ink, which is
  /// stored as `auto` rather than as this hex — see `AppState.penInk`.
  /// The colour picker's row of greys, white to black, under its grid of
  /// hues (style guide §7a.3).
  static const pickerGreys = <Color>[
    paper0,
    Color(0xFFD9D7D1),
    Color(0xFFA9A69E),
    graphite500,
    graphite700,
    Color(0xFF000000),
  ];

  /// "Auto" ink where a picture or a PDF page is underneath: those bring a
  /// white page with them whatever the theme.
  static const inkOnDocument = graphite900;

  static const highlighterColors = <Color>[
    Color(0xFFF7E27A),
    Color(0xFFB6E39A),
    Color(0xFFF3B0C6),
    Color(0xFFA8CCF0),
  ];
}

/// **One spelling of a colour, everywhere it is stored.**
///
/// `#RRGGBB`, upper case, opaque. Ink, the swatches, the picker and the
/// eyedropper all write colours through here, because a second spelling is a
/// colour that compares unequal to itself and a swatch that never looks
/// selected.
String inkHexOf(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Desktop apps do not ripple.
///
/// Material's ink splash is a touch affordance — it exists to show a finger
/// where it landed on a surface it was covering. On a pointer device it reads
/// as a phone gesture echo, and it was one of the loudest "this is a mobile
/// toolkit" tells in the 2026-08 UI review. Hover and pressed *tints*
/// (`OnoteAlpha`) carry the same information without the animation, so the
/// theme installs `NoSplash.splashFactory` app-wide and on every button.

/// The app theme.
///
/// **Everything Material renders is themed here** (v0.6 stage 2). Before this
/// pass the function set colours, the font and density and stopped — so every
/// Material widget the app reached for rendered in stock *mobile* Material 3
/// beside the hand-rolled dense desktop panels: full-window-width snackbar
/// slabs, stadium-pill buttons, 28px-radius dialogs, mobile-metric menus and
/// pickers. Two design languages in one window, which is what "it feels a bit
/// off and unprofessional" turned out to be.
///
/// The rule for anything added later: if a Material component can appear in
/// the app, it gets a theme here. A component that inherits M3 defaults is a
/// component that will look like a different product.
/// The accent colour a family uses unless an appearance names its own.
Color onoteDefaultPrimary(Brightness b) =>
    b == Brightness.dark ? OnoteColors.ink400 : OnoteColors.ink500;

ThemeData onoteTheme(Brightness brightness,
    {OnoteSurfaces? surfaces, Color? primaryColor}) {
  final dark = brightness == Brightness.dark;
  surfaces ??= dark ? OnoteSurfaces.dark : OnoteSurfaces.light;
  final primary =
      primaryColor ?? onoteDefaultPrimary(brightness);
  final scheme = ColorScheme(
    brightness: brightness,
    primary: primary,
    onPrimary: dark ? OnoteColors.graphite900 : Colors.white,
    // Brass is the accent: a tool that is on, a highlight, a celebration. It
    // is never a button. A button that wants less weight than the filled
    // primary is the tonal one, which is a tint of the primary (below), so
    // every button in the app is in one hue (style guide §3.9).
    secondary: OnoteColors.brass400,
    onSecondary: OnoteColors.graphite900,
    secondaryContainer: Color.alphaBlend(
        primary.withValues(alpha: dark ? .26 : .13), surfaces.raised),
    onSecondaryContainer: dark ? OnoteColors.ink200 : OnoteColors.ink800,
    error: surfaces.danger,
    onError: dark ? OnoteColors.graphite900 : Colors.white,
    surface: surfaces.chrome,
    onSurface: surfaces.textPrimary,
    surfaceContainerHighest: surfaces.chrome2,
    outline: surfaces.borderStrong,
  );

  // The chrome ramp (style guide §4.2a) as Material's text theme, so anything
  // that reads `Theme.of(context).textTheme` — menus, dialogs, buttons, list
  // tiles — lands on the ramp without each call site restating it.
  //
  // **The family is applied here, explicitly.** `ThemeData.fontFamily` only
  // reaches the text theme Flutter *derives from typography* — pass an explicit
  // `textTheme` and its null families stay null, so they resolve to Flutter's
  // default (Roboto). That is not theoretical: it rendered every button label
  // in the app in a different face from everything around it, which is exactly
  // the per-surface inconsistency this pass exists to remove.
  final text = const TextTheme(
    titleMedium: OnoteType.title,
    titleSmall: OnoteType.uiStrong,
    bodyMedium: OnoteType.ui,
    bodySmall: OnoteType.small,
    labelLarge: OnoteType.ui,
    labelMedium: OnoteType.small,
    labelSmall: OnoteType.caption,
  ).apply(
    fontFamily: 'Inter',
    fontFamilyFallback: onoteFontFallback,
    bodyColor: surfaces.textPrimary,
    displayColor: surfaces.textPrimary,
  );

  // Focus is an accessibility requirement (style guide §9), and M3's default
  // is nearly invisible on these surfaces.
  final focusBorder = OutlineInputBorder(
    borderRadius: OnoteRadius.smAll,
    borderSide: BorderSide(color: primary, width: 2),
  );
  final restBorder = OutlineInputBorder(
    borderRadius: OnoteRadius.smAll,
    borderSide: BorderSide(color: surfaces.border),
  );

  /// **The pointer every control in this app uses.**
  ///
  /// Reported: *"when hovering over many buttons in the app, the pointer
  /// style doesnt change to the click style, it always stays as the regular
  /// pointer"*. Not a scattering of missed widgets — one line of Flutter.
  /// Since 3.4x every Material button defaults to
  /// `WidgetStateMouseCursor.adaptiveClickable`, which resolves:
  ///
  /// ```dart
  /// return kIsWeb ? SystemMouseCursors.click : SystemMouseCursors.basic;
  /// ```
  ///
  /// So on Windows, macOS and Linux the framework deliberately hands back the
  /// plain arrow, on the reading that a hand pointer is a web convention. That
  /// is a defensible default for a toolkit and the wrong one for this app,
  /// whose chrome is dense, low-contrast and full of icon-only controls where
  /// the pointer is the clearest signal that a thing can be pressed at all.
  ///
  /// Set in one place, because a per-widget fix is a list that is never
  /// finished — the reporter said "many buttons", not "this button".
  const clickable = WidgetStateMouseCursor.clickable;

  ButtonStyle buttonBase({Color? fg, Color? bg}) => ButtonStyle(
        mouseCursor: clickable,
        minimumSize: const WidgetStatePropertyAll(
            Size(0, OnoteSize.buttonCompact)),
        padding: const WidgetStatePropertyAll(OnoteSpace.control),
        textStyle: const WidgetStatePropertyAll(OnoteType.ui),
        foregroundColor: fg == null ? null : WidgetStatePropertyAll(fg),
        backgroundColor: bg == null ? null : WidgetStatePropertyAll(bg),
        // Never the stadium. This single line is the difference between
        // "an app" and "a Material demo" on every dialog in the product.
        shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: OnoteRadius.mdAll)),
        splashFactory: NoSplash.splashFactory,
        // **Standard, not the app's compact density.** #41: "the height of
        // their hitbox is too small". Compact takes 8 px off the minimum, so
        // the 28 px asked for above was drawn 20 px tall — Material kept the
        // clickable box at 40, but nobody aims at a box they cannot see. The
        // rest of the app stays compact; buttons are drawn at their own size.
        visualDensity: VisualDensity.standard,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: surfaces.chrome,
    canvasColor: surfaces.canvas,
    dividerColor: surfaces.border,
    // Bundled Inter (style guide §4.1) — the app finally looks the same on
    // every OS. The fallback chain stays exactly as verified in review §O.3:
    // it resolves the math/symbol glyphs Inter lacks, and Symbol/Wingdings
    // must stay LAST in it (they claim U+00AC with the wrong glyph).
    fontFamily: 'Inter',
    fontFamilyFallback: onoteFontFallback,
    visualDensity: VisualDensity.compact,
    textTheme: text,
    splashFactory: NoSplash.splashFactory,
    extensions: [surfaces],

    dividerTheme: DividerThemeData(
        color: surfaces.border, thickness: 1, space: 1),

    iconTheme: IconThemeData(size: OnoteIcon.sm, color: surfaces.textPrimary),

    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 300),
      textStyle: OnoteType.caption.copyWith(
          color: dark ? OnoteColors.graphite900 : OnoteColors.moon0),
      decoration: BoxDecoration(
        color: dark ? OnoteColors.moon100 : OnoteColors.graphite900,
        borderRadius: OnoteRadius.smAll,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    ),

    // ── Buttons ────────────────────────────────────────────────────────
    filledButtonTheme: FilledButtonThemeData(style: buttonBase()),
    elevatedButtonTheme: ElevatedButtonThemeData(style: buttonBase()),
    textButtonTheme: TextButtonThemeData(style: buttonBase()),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: buttonBase().copyWith(
        side: WidgetStatePropertyAll(BorderSide(color: surfaces.border)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        mouseCursor: clickable,
        iconSize: const WidgetStatePropertyAll(OnoteIcon.sm),
        splashFactory: NoSplash.splashFactory,
        shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: OnoteRadius.mdAll)),
        visualDensity: VisualDensity.compact,
        // **A toggle that is ON says so with a shape, not just a tint.**
        //
        // Material's default for a selected icon button is to recolour the
        // glyph and nothing else. Among a row of grey glyphs that is a change
        // you have to already be looking for — reported of the one moment it
        // matters most, a formatting chord pressed before typing: "if i press
        // ctrl + b, nothing visibly changes or highlights". The button WAS
        // being selected; it just did not look it. A filled pill reads at a
        // glance and costs nothing when nothing is on, because an unselected
        // button resolves to no background at all.
        backgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? primary.withValues(alpha: dark ? .28 : .14)
                : null),
      ),
    ),

    // ── Menus (style guide §7a.1) ──────────────────────────────────────
    //
    // 36px rows and `raised` surfaces, against M3's taller mobile metrics.
    popupMenuTheme: PopupMenuThemeData(
      color: surfaces.raised,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      textStyle: OnoteType.ui.copyWith(color: surfaces.textPrimary),
      shape: RoundedRectangleBorder(
        borderRadius: OnoteRadius.lgAll,
        side: BorderSide(color: surfaces.border),
      ),
      menuPadding: const EdgeInsets.symmetric(vertical: OnoteSpace.x2),
      // Every row of every popup menu: "New section", "New group", Rename...
      mouseCursor: clickable,
    ),
    segmentedButtonTheme: const SegmentedButtonThemeData(
      style: ButtonStyle(mouseCursor: clickable),
    ),
    tabBarTheme: const TabBarThemeData(mouseCursor: clickable),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(surfaces.raised),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(4),
        padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: OnoteSpace.x2)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(
          borderRadius: OnoteRadius.lgAll,
          side: BorderSide(color: surfaces.border),
        )),
      ),
    ),
    // Menu entries, tick boxes, chips and list rows are pressed exactly as
    // often as buttons are, and were arrows for the same reason.
    menuButtonTheme: const MenuButtonThemeData(
      style: ButtonStyle(
        mouseCursor: clickable,
        minimumSize:
            WidgetStatePropertyAll(Size(0, OnoteSize.menuRow)),
        padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: OnoteSpace.x5)),
        textStyle: WidgetStatePropertyAll(OnoteType.ui),
        splashFactory: NoSplash.splashFactory,
        shape: WidgetStatePropertyAll(RoundedRectangleBorder()),
        visualDensity: VisualDensity.compact,
      ),
    ),
    menuBarTheme: MenuBarThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(surfaces.chrome),
        elevation: const WidgetStatePropertyAll(0),
      ),
    ),

    // ── Dialogs ────────────────────────────────────────────────────────
    dialogTheme: DialogThemeData(
      backgroundColor: surfaces.raised,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: OnoteRadius.xlAll,
        side: BorderSide(color: surfaces.border),
      ),
      titleTextStyle: OnoteType.title.copyWith(color: surfaces.textPrimary),
      contentTextStyle: OnoteType.ui.copyWith(color: surfaces.textPrimary),
      // A slimmer foot than Material's 24 all round (owner, 25 Nov: the
      // Settings foot "chops off a lot of the useable space"). One value for
      // every dialog, so they all end the same way.
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    ),

    // Date and time pickers are the planner's flagship interactions and were
    // the most obviously *mobile* surfaces in the app.
    datePickerTheme: DatePickerThemeData(
      backgroundColor: surfaces.raised,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: OnoteRadius.xlAll,
        side: BorderSide(color: surfaces.border),
      ),
      headerBackgroundColor: surfaces.chrome2,
      headerForegroundColor: surfaces.textPrimary,
      headerHelpStyle: OnoteType.small.copyWith(color: surfaces.textSecondary),
      headerHeadlineStyle: OnoteType.title.copyWith(fontSize: 22),
      dayStyle: OnoteType.ui,
      weekdayStyle: OnoteType.caption.copyWith(color: surfaces.textSecondary),
      yearStyle: OnoteType.ui,
      dayShape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: OnoteRadius.mdAll)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: surfaces.raised,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: OnoteRadius.xlAll,
        side: BorderSide(color: surfaces.border),
      ),
      helpTextStyle: OnoteType.small.copyWith(color: surfaces.textSecondary),
      dialTextStyle: OnoteType.ui,
      hourMinuteShape: const RoundedRectangleBorder(
          borderRadius: OnoteRadius.lgAll),
    ),

    // ── Toasts (style guide §7 Toasts) ─────────────────────────────────
    //
    // The single highest-leverage line in this file: 52 call sites were
    // rendering a full-window-width mobile slab to say "Saved".
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      width: 440,
      backgroundColor: dark ? OnoteColors.night200 : OnoteColors.graphite900,
      contentTextStyle: OnoteType.small.copyWith(
          color: dark ? OnoteColors.moon0 : OnoteColors.paper0),
      actionTextColor: dark ? OnoteColors.ink300 : OnoteColors.ink200,
      elevation: 6,
      shape: const RoundedRectangleBorder(borderRadius: OnoteRadius.lgAll),
      insetPadding: const EdgeInsets.all(OnoteSpace.x6),
    ),

    // ── Inputs & controls ──────────────────────────────────────────────
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      // What is said under a field is never cut off; without a number here
      // Flutter keeps it to one line.
      helperMaxLines: 10,
      errorMaxLines: 10,
      filled: true,
      fillColor: surfaces.chrome2,
      contentPadding: OnoteSpace.control,
      border: restBorder,
      enabledBorder: restBorder,
      focusedBorder: focusBorder,
      hintStyle: OnoteType.ui.copyWith(color: surfaces.textSecondary),
      labelStyle: OnoteType.small.copyWith(color: surfaces.textSecondary),
      helperStyle: OnoteType.caption.copyWith(color: surfaces.textSecondary),
      errorStyle: OnoteType.caption.copyWith(color: surfaces.danger),
    ),
    checkboxTheme: CheckboxThemeData(
      mouseCursor: clickable,
      side: BorderSide(color: surfaces.textSecondary, width: 1.4),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(3))),
      splashRadius: 0,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    radioTheme: const RadioThemeData(
      mouseCursor: clickable,
        splashRadius: 0, visualDensity: VisualDensity.compact),
    switchTheme: const SwitchThemeData(
        splashRadius: 0, mouseCursor: clickable),
    chipTheme: ChipThemeData(
      backgroundColor: surfaces.chrome2,
      side: BorderSide(color: surfaces.border),
      labelStyle: OnoteType.small.copyWith(color: surfaces.textPrimary),
      padding: const EdgeInsets.symmetric(
          horizontal: OnoteSpace.x4, vertical: OnoteSpace.x1),
      shape: const RoundedRectangleBorder(borderRadius: OnoteRadius.mdAll),
    ),
    listTileTheme: ListTileThemeData(
      mouseCursor: clickable,
      dense: true,
      minVerticalPadding: OnoteSpace.x3,
      titleTextStyle: OnoteType.ui.copyWith(color: surfaces.textPrimary),
      subtitleTextStyle:
          OnoteType.caption.copyWith(color: surfaces.textSecondary),
      shape: const RoundedRectangleBorder(borderRadius: OnoteRadius.mdAll),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primary,
      linearMinHeight: 3,
      linearTrackColor: surfaces.chrome2,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(8),
      radius: const Radius.circular(OnoteRadius.sm),
      thumbColor: WidgetStatePropertyAll(
          surfaces.textDisabled.withValues(alpha: .5)),
      crossAxisMargin: 2,
    ),
  );
}
