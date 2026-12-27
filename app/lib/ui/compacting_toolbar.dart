import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import 'command_button.dart' show RibbonNames;
import '../theme/tokens.dart';

/// **A row of controls that compacts before it scrolls.**
///
/// Reported: *"it doesnt handle resizing well (menus should either compact
/// as required or become sliding, again i believe the former is
/// cleaner)."* The command bar's trailing icon cluster used to answer a
/// narrow window by scrolling — a `SingleChildScrollView` that kept every
/// control reachable but hid however many did not fit off one edge, with
/// nothing on screen to say more was there. This keeps the controls that
/// fit inline, in the order they were given (first = kept longest), and
/// folds whatever does not fit into one trailing "More" menu instead —
/// itself hidden when everything already fits, so it never sits there
/// doing nothing.
///
/// Widths are supplied by the caller rather than measured live: every
/// control here is a small, fixed-configuration Material widget (a compact
/// `IconButton`, a compact `ActionChip`) whose rendered size does not
/// depend on window content the way a paragraph of text would, so a
/// constant measured once — see `command_bar_test.dart`'s width-guard
/// test, which fails loudly the moment a Flutter/Material upgrade changes
/// that — is exact rather than a guess, and avoids the one-frame layout
/// jump a live "build it, measure it, rebuild" pass would cost on every
/// resize.
class CompactingToolbar extends StatelessWidget {
  const CompactingToolbar({
    super.key,
    required this.controls,
    this.alignment = MainAxisAlignment.start,
    this.fillAvailable = false,
    this.names,
  });

  final List<ToolbarControl> controls;

  /// The command row's names, on or off (§7a.2c), decided for every tab at
  /// once by the command bar. Off, each control takes its
  /// [ToolbarControl.slimWidth]. Null for a toolbar that has no names to
  /// drop (the tab row's own cluster).
  final bool? names;

  /// Where the visible controls sit when they need less room than [fillAvailable]
  /// gives them — `start` to hug the leading edge, `end` the trailing one.
  /// Meaningless (and ignored, since there is no extra room to place
  /// within) unless [fillAvailable] is also true.
  final MainAxisAlignment alignment;

  /// Occupy the FULL width offered rather than only what the visible
  /// controls need — what a caller under a flex parent (`Expanded`) wants,
  /// so `alignment: end` hugs the parent's own trailing edge the way this
  /// bar's scrolling predecessor always sat flush against the window edge.
  /// A caller that instead wants this to take only as much room as its
  /// content needs, so a sibling can claim the rest, leaves it false.
  final bool fillAvailable;

  /// The width of the "More" button itself, in the same units as each
  /// [ToolbarControl.width] — reserved whenever folding is even possible,
  /// so the decision of whether everything fits never has to be redone
  /// once the fold has already made room for its own trigger.
  static const double moreButtonWidth = 40;

  double _w(ToolbarControl c) =>
      names == false ? (c.slimWidth ?? c.width) : c.width;

  /// Which controls stay inline at [maxWidth]: all of them if they fit, or
  /// else the ones left once controls have folded, highest
  /// [ToolbarControl.foldRank] first (by default from the end), with room
  /// kept for the More button. A separator goes when nothing is left on one
  /// side of it.
  List<ToolbarControl> _fit(double maxWidth) {
    final shown = [...controls];
    double total() => shown.fold<double>(0, (sum, c) => sum + _w(c));
    if (!maxWidth.isFinite || total() <= maxWidth) return shown;
    int rank(ToolbarControl c) => c.foldRank ?? controls.indexOf(c);
    while (true) {
      _tidy(shown);
      final folded = shown.length < controls.length;
      final room = maxWidth - (folded ? moreButtonWidth : 0);
      if (total() <= room) break;
      final candidates = shown.where((c) => !c.isSeparator).toList();
      if (candidates.isEmpty) break;
      candidates.sort((a, b) => rank(b).compareTo(rank(a)));
      shown.remove(candidates.first);
    }
    _tidy(shown);
    return shown;
  }

  static void _tidy(List<ToolbarControl> row) {
    var changed = true;
    while (changed) {
      changed = false;
      for (var i = 0; i < row.length; i++) {
        if (!row[i].isSeparator) continue;
        final lonely = i == 0 ||
            i == row.length - 1 ||
            row[i - 1].isSeparator;
        if (lonely) {
          row.removeAt(i);
          changed = true;
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (controls.isEmpty) return const SizedBox.shrink();
    final out = LayoutBuilder(builder: (context, constraints) {
      final maxWidth = constraints.maxWidth;
      final visible = _fit(maxWidth);
      final overflow = [
        for (final c in controls)
          if (!visible.contains(c) && !c.isSeparator && c.foldable) c
      ];
      final used = visible.fold<double>(0, (sum, c) => sum + _w(c)) +
          (overflow.isEmpty ? 0 : moreButtonWidth);

      Widget fill(Widget row) {
        // A window narrower than the content needs is not a real case this
        // app's chrome will ever hit, but this must not throw a hard
        // overflow assertion even so — it renders at its natural size
        // rather than being forced into a width with nothing left to give.
        if (maxWidth.isFinite && used > maxWidth) {
          return OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: 0,
              maxWidth: double.infinity,
              child: row);
        }
        if (fillAvailable && maxWidth.isFinite) {
          return SizedBox(width: maxWidth, child: row);
        }
        return row;
      }

      return fill(Row(
          mainAxisAlignment: alignment,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final c in visible) c.inline,
            if (overflow.isNotEmpty) _MoreMenu(overflow: overflow),
          ]));
    });
    final n = names;
    return n == null ? out : RibbonNames(shown: n, child: out);
  }

  /// The width these controls need inline, with the names on or off, leaving
  /// out the [ToolbarControl.transient] ones.
  static double widthOf(List<ToolbarControl> controls, {required bool names}) =>
      controls.where((c) => !c.transient).fold<double>(
          0, (sum, c) => sum + (names ? c.width : (c.slimWidth ?? c.width)));
}

/// One control in a [CompactingToolbar] — the same control shown inline or
/// folded, never a different one with different behaviour.
class ToolbarControl {
  const ToolbarControl({
    required this.width,
    required this.inline,
    required this.icon,
    required this.label,
    this.selected = false,
    this.onPressed,
    this.submenu,
    this.slimWidth,
    this.foldRank,
    this.foldable = true,
    this.transient = false,
  }) : isSeparator = false;

  /// The hairline between groups. It folds with nothing: it goes when one
  /// side of it is empty.
  const ToolbarControl.separator(
      {required this.inline, this.width = 13, this.transient = false})
      : icon = Icons.remove,
        label = '',
        selected = false,
        onPressed = null,
        submenu = null,
        slimWidth = null,
        foldRank = null,
        foldable = false,
        isSeparator = true;

  /// The width with the names off (§7a.2c); null when it is the same.
  final double? slimWidth;

  /// Which folds first: the highest. Null folds in order from the end.
  final int? foldRank;

  /// False for something that only explains (a hint): it goes when there is
  /// no room, and is not listed under More.
  final bool foldable;

  final bool isSeparator;

  /// Comes and goes with a tool (the eraser's modes, a hint), so it is left
  /// out of [CompactingToolbar.widthOf]: picking the eraser must not take
  /// every tab's names away.
  final bool transient;

  /// The space this needs when shown inline, measured — see the class doc
  /// on [CompactingToolbar].
  final double width;

  /// What renders while there is room.
  final Widget inline;

  /// What the same control becomes once folded: an icon and a label in the
  /// "More" menu, standing in for whatever [inline] actually is.
  final IconData icon;
  final String label;

  /// Shown as a check beside the folded label, mirroring an inline
  /// button's own `isSelected` highlight — folding a control must not also
  /// lose the one thing an `isSelected` button was there to say.
  final bool selected;

  final VoidCallback? onPressed;

  /// Present only for a control that is itself a menu (Export…): its own
  /// items nest under this one's label when folded, rather than the
  /// control losing its submenu the moment it stops fitting inline.
  final List<ToolbarSubmenuItem>? submenu;
}

class ToolbarSubmenuItem {
  const ToolbarSubmenuItem(
      {required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;

  /// Null greys the entry out and leaves it where it was, which is the point:
  /// a feature this build cannot do is still a feature the app has, and a
  /// visitor to the demo should be able to see that it exists. See
  /// `core/capabilities.dart`.
  final VoidCallback? onPressed;
}

class _MoreMenu extends StatelessWidget {
  const _MoreMenu({required this.overflow});
  final List<ToolbarControl> overflow;

  @override
  Widget build(BuildContext context) {
    if (overflow.isEmpty) return const SizedBox.shrink();
    return MenuAnchor(
      builder: (context, controller, _) => IconButton(
        icon: const Icon(Icons.more_horiz, size: OnoteIcon.md),
        tooltip: L.of(context).barMore,
        visualDensity: VisualDensity.compact,
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
      menuChildren: [
        for (final c in overflow)
          if (c.submenu case final items?)
            SubmenuButton(
              leadingIcon: Icon(c.icon, size: OnoteIcon.md),
              menuChildren: [
                for (final s in items)
                  MenuItemButton(
                    leadingIcon: Icon(s.icon, size: OnoteIcon.md),
                    onPressed: s.onPressed,
                    child: Text(s.label),
                  ),
              ],
              child: Text(c.label),
            )
          else
            MenuItemButton(
              leadingIcon: Icon(c.icon, size: OnoteIcon.md),
              trailingIcon: c.selected ? const Icon(Icons.check, size: OnoteIcon.sm) : null,
              onPressed: c.onPressed,
              child: Text(c.label),
            ),
      ],
    );
  }
}
