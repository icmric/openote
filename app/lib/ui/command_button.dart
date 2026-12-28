/// The command row's controls — style guide §7a.2c.
///
/// **One rule for every tab: a control shows its name, shows its value, or is
/// a glyph every text editor uses.** [CommandButton] is the first kind (Tag,
/// Graph, Pen, every Insert command): its icon on top and its name under it.
/// [CommandIcon] is the third (bold, a list, zoom), 30px square with its name
/// as a tooltip. The second kind, a field showing its value, is drawn by the
/// tab that owns it.
///
/// **A label does not change a command's colour.** Material 3 colours a
/// `TextButton` in `colorScheme.primary`, which once rendered the whole Insert
/// tab in the accent while every other tab was ink. The accent is reserved for
/// *state* (§3.5): a command that is on.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'compacting_toolbar.dart';

/// Whether the command row is showing its names. When any tab would not fit
/// with them, the names go on EVERY tab and the row slims from 60 to 44px, so
/// switching tabs never changes the row's height (§7a.2c).
class RibbonNames extends InheritedWidget {
  const RibbonNames({super.key, required this.shown, required super.child});

  final bool shown;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RibbonNames>()?.shown ?? true;

  @override
  bool updateShouldNotify(RibbonNames old) => old.shown != shown;
}

/// The command row's height with its names, and without.
const double kRibbonNamedHeight = 60;
const double kRibbonSlimHeight = 44;

/// The name under a command's icon.
final TextStyle kCommandNameStyle = OnoteType.caption.copyWith(height: 13 / 11);

/// The width of one [CommandIcon], its margin included: on the slim row, and
/// on the named row, where the icons grow into the height the names give it
/// (owner, 1 Dec 2026: Home has no names under its icons, so at the named
/// height they sat in dead space).
const double kCommandIconWidth = 32;
const double kCommandIconWidthNamed = 38;

/// The side of a [CommandIcon]'s square, and its icon, on each row.
double commandIconSide(BuildContext context) =>
    RibbonNames.of(context) ? 36 : 30;
double commandIconGlyph(BuildContext context) =>
    RibbonNames.of(context) ? 26 : 20;

/// The selection tint behind a command that is on.
Color commandOnFill(BuildContext context) =>
    Theme.of(context).colorScheme.primary.withValues(alpha: .14);

/// How wide a [CommandButton] lays out, its margin included. Measured with the
/// name's own text, so a longer word in another language is room it is given
/// rather than a name that gets cut off.
double commandButtonWidth(BuildContext context, String label,
    {bool dropdown = false, bool? names}) {
  final shown = names ?? RibbonNames.of(context);
  final iconRow = (shown ? OnoteIcon.command : OnoteIcon.lg) + (dropdown ? 13 : 0);
  if (!shown) return math.max(34.0, iconRow + 14) + 2;
  final tp = TextPainter(
    text: TextSpan(text: label, style: kCommandNameStyle),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  return math.max(54.0, math.max(tp.width, iconRow) + 16).ceilToDouble() + 2;
}

/// The ▾ beside a command's icon.
const double kCommandArrowWidth = 13;

/// A named command: the icon on top and its name under it (§7a.2c).
///
/// With the names off ([RibbonNames]) it is the icon alone, and the name
/// moves into the tooltip. Disabled when [onPressed] is null, greyed in place.
class CommandButton extends StatelessWidget {
  const CommandButton({
    super.key,
    this.icon,
    this.glyph,
    required this.label,
    required this.onPressed,
    this.tooltip,
    this.selected = false,
    this.dropdown = false,
    this.iconColor,
  }) : assert(icon != null || glyph != null);

  final IconData? icon;

  /// Drawn in place of [icon]: a maths family's own symbol, say.
  final Widget? glyph;
  final String label;
  final VoidCallback? onPressed;

  /// Said on hover with the names showing. With the names off the hover says
  /// the name, then this.
  final String? tooltip;

  /// On: the selection tint and the accent.
  final bool selected;

  /// Opens a menu: a small ▾ beside the icon.
  final bool dropdown;

  /// The icon's own colour, for an icon that shows a state of its own (the
  /// tag on the caret's line).
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final names = RibbonNames.of(context);
    final enabled = onPressed != null;
    final fg = !enabled
        ? s.textDisabled
        : selected
            ? scheme.primary
            : s.textPrimary;
    final iconRow = Row(mainAxisSize: MainAxisSize.min, children: [
      IconTheme.merge(
        data: IconThemeData(
            size: names ? OnoteIcon.command : OnoteIcon.lg,
            color: enabled && iconColor != null ? iconColor : fg),
        child: glyph ?? Icon(icon),
      ),
      if (dropdown)
        Icon(Icons.arrow_drop_down, size: kCommandArrowWidth, color: fg),
    ]);
    final button = TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        // The whole point: ink, not accent, unless it is on.
        foregroundColor: fg,
        disabledForegroundColor: s.textDisabled,
        backgroundColor: selected ? commandOnFill(context) : null,
        shape: RoundedRectangleBorder(borderRadius: OnoteRadius.mdAll),
        minimumSize: names ? const Size(54, 52) : const Size(34, 34),
        padding: EdgeInsets.symmetric(horizontal: names ? 8 : 7),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      child: names
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconRow,
                const SizedBox(height: 1),
                // **Under the icon, not under icon and ▾** (owner, 1 Dec
                // 2026: with a ▾ the name sat off to one side of its icon).
                // Moved by half the ▾ when painted, not laid out, so no
                // button grows and nothing more folds into More; the
                // button's own 8px padding has room for the move.
                Transform.translate(
                  offset: Offset(
                      !dropdown
                          ? 0
                          : Directionality.of(context) == TextDirection.rtl
                              ? kCommandArrowWidth / 2
                              : -kCommandArrowWidth / 2,
                      0),
                  child: Text(label,
                      maxLines: 1,
                      softWrap: false,
                      style: kCommandNameStyle.copyWith(color: fg)),
                ),
              ],
            )
          : iconRow,
    );
    final tip = names
        ? tooltip
        : tooltip == null
            ? label
            // "Pen (P)" already names the pen: "Pen. Pen (P)" says it twice.
            : tooltip!.toLowerCase().startsWith(label.toLowerCase())
                ? tooltip
                : '$label. $tooltip';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: tip == null || tip.isEmpty
          ? Semantics(label: label, child: button)
          : Tooltip(message: tip, child: button),
    );
  }
}

/// The hairline between groups on the command row.
class CommandDivider extends StatelessWidget {
  const CommandDivider({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 28,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        color: context.surfaces.border,
      );
}

/// A glyph control: 30px square, its name as a tooltip (§7a.2c). Bold, a
/// list, zoom.
class CommandIcon extends StatelessWidget {
  const CommandIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
    this.child,
    this.size,
    this.dropdown = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool selected;

  /// The square's side: [commandIconSide] on the row, smaller in a two-row
  /// grid.
  final double? size;

  /// Opens a menu: a small ▾ beside the icon, the button that much wider.
  final bool dropdown;

  /// Drawn in place of [icon], for a glyph that is not an icon.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final size = this.size ?? commandIconSide(context);
    final glyph = size < 26 ? 15.0 : commandIconGlyph(context);
    final width = dropdown ? size + 12 : size;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: IconButton(
        icon: child ??
            (dropdown
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon, size: glyph),
                    const Icon(Icons.arrow_drop_down, size: OnoteIcon.mark),
                  ])
                : Icon(icon)),
        iconSize: glyph,
        tooltip: tooltip,
        isSelected: selected,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          foregroundColor: s.textPrimary,
          disabledForegroundColor: s.textDisabled,
          backgroundColor: selected ? commandOnFill(context) : null,
          minimumSize: Size(width, size),
          fixedSize: Size(width, size),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: OnoteRadius.mdAll),
        ).copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
              (st) => st.contains(WidgetState.disabled)
                  ? s.textDisabled
                  : selected
                      ? scheme.primary
                      : s.textPrimary),
        ),
      ),
    );
  }
}

/// A named command as a control on a folding row, measured with its own name
/// both ways (§7a.2c).
ToolbarControl namedControl(
  BuildContext context, {
  required IconData icon,
  Widget? glyph,
  required String label,
  String? tooltip,
  VoidCallback? onPressed,
  bool selected = false,
  bool dropdown = false,
  Widget? inline,
  List<ToolbarSubmenuItem>? submenu,
  int? foldRank,
}) =>
    ToolbarControl(
      width:
          commandButtonWidth(context, label, dropdown: dropdown, names: true),
      slimWidth:
          commandButtonWidth(context, label, dropdown: dropdown, names: false),
      icon: icon,
      label: label,
      selected: selected,
      onPressed: onPressed,
      submenu: submenu,
      foldRank: foldRank,
      inline: inline ??
          CommandButton(
            icon: glyph == null ? icon : null,
            glyph: glyph,
            label: label,
            tooltip: tooltip,
            selected: selected,
            dropdown: dropdown,
            onPressed: onPressed,
          ),
    );

/// A glyph control on a folding row: bold, a list, zoom. [label] is its name
/// under More.
ToolbarControl glyphControl(
        IconData icon, String tooltip, VoidCallback? onPressed,
        {required String label, bool selected = false, int? foldRank}) =>
    ToolbarControl(
      width: kCommandIconWidthNamed,
      slimWidth: kCommandIconWidth,
      icon: icon,
      label: label,
      selected: selected,
      onPressed: onPressed,
      foldRank: foldRank,
      inline: CommandIcon(
          icon: icon,
          tooltip: tooltip,
          onPressed: onPressed,
          selected: selected),
    );
