/// The one right-hand panel scaffold (style guide §7c).
///
/// **Why this exists.** Five panels — study, planner, find-tags, links, page
/// outline — each hand-rolled the same anatomy at four different widths
/// (240, 240, 260, 300, 320), each picked its own background by branching on
/// `Brightness.dark`, each drew its own border on top of the shell's divider,
/// and each wrote its own header row with slightly different type. The 2026-08
/// UI review named that as one of the two things making the app feel unfinished:
/// not any single panel being wrong, but no two of them agreeing.
///
/// So the anatomy is decided once here and the panels supply content. A new
/// panel that uses this is consistent by construction; a new panel that does
/// not is a review flag.
library;

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

import '../theme/tokens.dart';
import 'click_cursor.dart';
import 'dock_layout.dart';

/// Where F6 should land when it cycles into the panel region.
///
/// The shell provides the node; [SidePanel] attaches it around the panel's
/// BODY, deliberately not around the whole panel. Landing on the first
/// focusable thing in the panel as a whole means landing on the header's
/// Close button — and then Space, the key a person presses to reveal a
/// flashcard, closes the panel instead. The body is what F6 is for.
class PanelEntryFocus extends InheritedWidget {
  const PanelEntryFocus({super.key, required this.node, required super.child});

  final FocusNode node;

  static FocusNode? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<PanelEntryFocus>()
      ?.node;

  @override
  bool updateShouldNotify(PanelEntryFocus old) => old.node != node;
}

/// A right-hand panel: title, optional actions, body, optional footer.
class SidePanel extends StatelessWidget {
  const SidePanel({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    required this.onClose,
    this.actions = const [],
    this.banner,
    this.footer,
    this.compact = false,
    this.actionsWidth,
    this.width = OnoteSize.panelWidth,
  });

  /// A slim header (the viewer's, which carries its tools): less above and
  /// below the row.
  final bool compact;

  /// How much room [actions] take, when they are not one button each.
  final double? actionsWidth;

  /// How wide the panel is. The standard width unless a panel lets the person
  /// resize it.
  final double width;

  /// Shown in `overline` — the app's only all-caps style, reserved for panel
  /// titles and list-group labels so it keeps meaning something.
  final String title;

  /// The 16px leading icon. Panels are switched between, so each needs a mark
  /// that is recognisable before the word is read.
  final IconData icon;

  /// Trailing icon actions, before the close button. Compact icon buttons with
  /// tooltips (§7a.2).
  final List<Widget> actions;

  /// A full-width strip between the header and the body — a catch-up notice, a
  /// warning. Kept out of [child] so it cannot be scrolled away from.
  final Widget? banner;

  /// The panel's content. Given the remaining height; scroll inside it.
  final Widget child;

  /// A row pinned to the bottom, above a hairline.
  final Widget? footer;

  final VoidCallback onClose;

  /// True when this panel is drawn as a sheet along the bottom of the window,
  /// so its content can use touch-sized controls.
  static bool isSheet(BuildContext context) =>
      PanelPlacement.maybeOf(context)?.sheet ?? false;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final place = PanelPlacement.maybeOf(context);
    // `skipTraversal`: this node marks where F6 arrives, it is not itself a
    // Tab stop — otherwise Tab through the panel would pause on an invisible
    // wrapper before reaching the first real control.
    final entry = PanelEntryFocus.maybeOf(context);
    final body = LayoutBuilder(builder: (context, c) {
      // Made very short, a panel is its header: the banner and footer wait
      // until there is room for them and the body.
      final roomy = c.maxHeight >= 180 && c.maxWidth >= 150;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PanelHeader(
              title: title,
              icon: icon,
              actions: actions,
              onClose: onClose,
              compact: compact,
              actionsWidth: actionsWidth,
              touch: place?.sheet ?? false),
          if (banner != null && roomy) banner!,
          Expanded(
              child: LayoutBuilder(
                  builder: (context, room) => room.maxWidth < 120
                      // A panel still sliding in is a sliver: nothing to show.
                      ? const SizedBox.shrink()
                      : ClipRect(
                          // Laid out at least 200 tall, so a panel made very
                          // short shows the top of its body rather than
                          // overflowing.
                          child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minHeight: room.maxHeight,
                        maxHeight: math.max(room.maxHeight, 200),
                        minWidth: room.maxWidth,
                        maxWidth: math.max(room.maxWidth, 140),
                        child: entry == null
                            ? child
                            : Focus(
                                focusNode: entry,
                                skipTraversal: true,
                                child: child),
                      )))),
          if (footer != null && roomy) ...[
            Divider(height: 1, color: s.border),
            footer!,
          ],
        ],
      );
    });
    if (place == null) {
      return Container(
        width: width,
        // `chrome`, never `canvas`: in dark mode a panel on the canvas colour
        // merged into the page, so the two regions became one black rectangle.
        color: s.chrome,
        child: body,
      );
    }
    if (place.grouped) {
      return Container(color: s.chrome, child: body);
    }
    if (place.sheet || place.edge == DockEdge.bottom) {
      return _sheet(context, place, body, flat: !place.sheet);
    }
    final onLeft = place.edge == DockEdge.left;
    final handle = MouseRegion(
        cursor: SystemMouseCursors.resizeColumn,
        child: GestureDetector(
          key: const ValueKey('panel-resize'),
          behavior: HitTestBehavior.opaque,
          // Dragging away from the page's side widens it: left on the right
          // edge, right on the left edge.
          onHorizontalDragUpdate: (d) =>
              place.onWidthBy(onLeft ? d.delta.dx : -d.delta.dx),
          onHorizontalDragEnd: (_) => place.onResizeEnd(),
          child: Container(
            width: 5,
            alignment: Alignment.center,
            color: s.chrome,
            child: Container(width: 1, color: s.border),
          ),
        ),
    );
    final panel = Container(
      width: place.width.clamp(place.minWidth, place.maxWidth),
      color: s.chrome,
      child: body,
    );
    return Row(
        mainAxisSize: MainAxisSize.min,
        children: onLeft ? [panel, handle] : [handle, panel]);
  }

  /// The same panel over the lower part of a narrow window: a grab bar that
  /// sets its height, then the header and the body. It sits in the shell's
  /// column between the page and the status bar, so the page above shrinks to
  /// what is left instead of being covered.
  Widget _sheet(BuildContext context, PanelPlacement place, Widget body,
      {bool flat = false}) {
    final s = context.surfaces;
    final h = MediaQuery.sizeOf(context).height;
    return Container(
      height: place.sheetHeight,
      decoration: BoxDecoration(
        color: s.chrome,
        border: Border(top: BorderSide(color: s.border)),
        // Docked along the bottom it is a flat strip like the side panels;
        // the raised, rounded sheet is only for a window too narrow to dock.
        boxShadow: flat
            ? null
            : const [
                BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 18,
                    offset: Offset(0, -4))
              ],
        borderRadius: flat
            ? null
            : const BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: Column(children: [
        // The grey bar is a handle, and does what it looks like it does: drag
        // it up for more of the panel, down for more of the page. The strip
        // around it is the target, so it does not have to be hit exactly.
        MouseRegion(
          cursor: SystemMouseCursors.resizeRow,
          child: GestureDetector(
            key: const ValueKey('panel-sheet-resize'),
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: (d) => place.onSheetShareBy(-d.delta.dy / h),
            onVerticalDragEnd: (_) => place.onResizeEnd(),
            child: SizedBox(
              height: 22,
              width: double.infinity,
              child: Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: s.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: body),
      ]),
    );
  }
}

/// **Where the shell has put the open panel**, and how it is resized.
///
/// Every right-hand panel is drawn the way Review writing first was: beside the
/// page with a left edge that drags its width, or, when the window is too
/// narrow to keep the page usable beside it, as a sheet along the bottom with a
/// bar that drags its height. The shell decides which and provides this;
/// [SidePanel] reads it, so a panel built on [SidePanel] gets both with nothing
/// of its own to write. Kept free of `AppState` so the scaffold can be built
/// and tested without an app.
class PanelPlacement extends InheritedWidget {
  const PanelPlacement({
    super.key,
    required this.sheet,
    required this.width,
    required this.minWidth,
    required this.maxWidth,
    required this.onWidthBy,
    required this.sheetHeight,
    required this.onSheetShareBy,
    required this.onResizeEnd,
    required super.child,
    this.grouped = false,
    this.onClose,
    this.edge = DockEdge.right,
    this.onMoveTo,
    this.onDragMove,
    this.onDragEnd,
  });

  /// Closes THIS panel. A panel's own close button used to close whichever
  /// panel was in use, which with several open is not always the one pressed.
  final VoidCallback? onClose;

  /// The edge the panel is docked on.
  final DockEdge edge;

  /// Drawn as one of several in a dock group, which supplies the size and the
  /// handles: the panel is just its header and body.
  final bool grouped;

  /// The header's Move menu picked an edge.
  final void Function(DockEdge edge)? onMoveTo;

  /// The header's icon is being dragged: where the pointer is, in the window.
  /// The shell lights the edge it would dock to, and docks on [onDragEnd].
  final void Function(Offset global, Offset delta)? onDragMove;
  final VoidCallback? onDragEnd;

  /// Drawn as a sheet along the bottom rather than beside the page.
  final bool sheet;

  /// Beside the page: the remembered width, and how far it may be dragged
  /// ([maxWidth] leaves the page its minimum).
  final double width;
  final double minWidth;
  final double maxWidth;

  /// Told how much wider the drag has made it since the last report.
  ///
  /// A CHANGE, not a new width: several drag updates can arrive between two
  /// frames, and a width worked out from the last one drawn would throw all
  /// but the final update away. The owner adds it to the width it holds.
  final void Function(double dx) onWidthBy;

  /// As a sheet: the height it is drawn at, and the change to its share of the
  /// window a drag has made, reported the same way as [onWidthBy].
  final double sheetHeight;
  final void Function(double dShare) onSheetShareBy;

  /// A drag has ended: the moment to remember the size.
  final VoidCallback onResizeEnd;

  static PanelPlacement? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PanelPlacement>();

  @override
  bool updateShouldNotify(PanelPlacement old) =>
      old.sheet != sheet ||
      old.grouped != grouped ||
      old.width != width ||
      old.minWidth != minWidth ||
      old.maxWidth != maxWidth ||
      old.sheetHeight != sheetHeight ||
      old.edge != edge;
}

/// The panel header, separately available for surfaces that need the anatomy
/// without the frame.
class PanelHeader extends StatelessWidget {
  const PanelHeader({
    super.key,
    required this.title,
    required this.icon,
    required this.onClose,
    this.actions = const [],
    this.touch = false,
    this.compact = false,
    this.actionsWidth,
  });

  final bool compact;
  final double? actionsWidth;
  final String title;
  final IconData icon;
  final List<Widget> actions;
  final VoidCallback onClose;

  /// A sheet on a narrow window: a close button big enough for a finger.
  final bool touch;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final place = PanelPlacement.maybeOf(context);
    final leading = Icon(icon, size: OnoteIcon.sm, color: s.textSecondary);
    final close = IconButton(
      icon: Icon(Icons.close, size: touch ? 18 : OnoteIcon.sm),
      visualDensity: touch ? VisualDensity.standard : VisualDensity.compact,
      tooltip: L.of(context).panelClose(title),
      onPressed: place?.onClose ?? onClose,
    );
    final mark = place?.onMoveTo == null || place?.sheet == true
        ? leading
        : _MoveHandle(place: place!, child: leading);
    final bar = LayoutBuilder(builder: (context, c) {
      // While a panel is sliding in it is a sliver: nothing to lay out yet.
      if (c.maxWidth < 100) return const SizedBox(height: 40);
      // A narrow panel keeps its icon and close button and drops the title
      // first; its tools then drop to a row of their own, so nothing is lost
      // and nothing runs off the edge.
      final room = c.maxWidth - OnoteSpace.x5 - OnoteSpace.x2;
      final tools = actionsWidth ?? actions.length * 48.0;
      final showTitle = room > 16 + OnoteSpace.x3 + 56 + tools + 48;
      final toolsBelow = actions.isNotEmpty &&
          room < 16 + OnoteSpace.x3 + tools + 48;
      return Padding(
        padding: EdgeInsets.fromLTRB(
            OnoteSpace.x5,
            touch
                ? 0
                : compact
                    ? OnoteSpace.x1
                    : OnoteSpace.x5,
            OnoteSpace.x2,
            compact ? OnoteSpace.x1 : OnoteSpace.x2),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            mark,
            const SizedBox(width: OnoteSpace.x3),
            Expanded(
              flex: 3,
              child: showTitle
                  ? Text(title.toUpperCase(),
                      overflow: TextOverflow.ellipsis,
                      style:
                          OnoteType.overline.copyWith(color: s.textSecondary))
                  : const SizedBox.shrink(),
            ),
            if (!toolsBelow) ...actions,
            close,
          ]),
          if (toolsBelow)
            Align(
                alignment: Alignment.centerLeft,
                child: Wrap(children: actions)),
        ]),
      );
    });
    final p = place;
    if (p == null || p.onMoveTo == null || p.sheet) return bar;
    return _DragBar(place: p, child: bar);
  }
}

/// The whole top bar of a docked panel is its handle: press anywhere on it
/// (buttons included, if the pointer then moves) and drag. Followed by a route
/// on the pointer itself rather than a gesture on this widget, because a panel
/// that is pulled out of its edge leaves the tree under the pointer and the
/// drag has to carry on without it.
class _DragBar extends StatelessWidget {
  const _DragBar({required this.place, required this.child});

  final PanelPlacement place;
  final Widget child;

  static const double _slop = 6;

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _down,
        child: child,
      );

  void _down(PointerDownEvent e) {
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryButton) {
      return;
    }
    final start = e.position;
    var last = start;
    var dragging = false;
    void route(PointerEvent ev) {
      if (ev is PointerMoveEvent) {
        if (!dragging && (ev.position - start).distance < _slop) return;
        dragging = true;
        place.onDragMove?.call(ev.position, ev.position - last);
        last = ev.position;
      } else if (ev is PointerUpEvent || ev is PointerCancelEvent) {
        GestureBinding.instance.pointerRouter.removeRoute(e.pointer, route);
        if (dragging) place.onDragEnd?.call();
      }
    }

    GestureBinding.instance.pointerRouter.addRoute(e.pointer, route);
  }
}

/// A list-group label inside a panel — `overline`, the same style as a panel
/// title, because they are the same kind of thing: a heading over rows.
class PanelLabel extends StatelessWidget {
  const PanelLabel(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            OnoteSpace.x5, OnoteSpace.x5, OnoteSpace.x5, OnoteSpace.x1),
        child: Text(text.toUpperCase(),
            style: OnoteType.overline
                .copyWith(color: color ?? context.surfaces.textSecondary)),
      );
}

/// The empty state every panel owes the user (style guide §7c, §7).
///
/// One strong line saying what is not here, one short paragraph saying what
/// would put something here, then real actions. **Never skeleton bars** —
/// placeholder grey rectangles read as content that failed to load, which is
/// the opposite of the reassurance an empty state is for.
class PanelEmpty extends StatelessWidget {
  const PanelEmpty({
    super.key,
    required this.headline,
    required this.body,
    this.actions = const [],
  });

  final String headline;
  final String body;

  /// Built with [PanelAction]. Empty is allowed only when there is genuinely
  /// nothing the user could do from here.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    // Scrolls, because a panel sharing its edge with others can be short.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          OnoteSpace.x5, OnoteSpace.x4, OnoteSpace.x5, OnoteSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(headline,
              style: OnoteType.uiStrong.copyWith(color: s.textPrimary)),
          const SizedBox(height: OnoteSpace.x4),
          Text(body,
              style: OnoteType.small
                  .copyWith(color: s.textSecondary, height: 1.45)),
          if (actions.isNotEmpty) const SizedBox(height: OnoteSpace.x5),
          ...actions,
        ],
      ),
    );
  }
}

/// One action inside a [PanelEmpty] — an icon and a label in `primary`.
class PanelAction extends StatelessWidget {
  const PanelAction(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      onTap: onTap,
      borderRadius: OnoteRadius.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: OnoteSpace.x3),
        child: Row(children: [
          Icon(icon, size: OnoteIcon.sm, color: primary),
          const SizedBox(width: OnoteSpace.x3),
          // Expanded, not bare: an unconstrained Text in a Row overflows a
          // fixed-width panel, which is how a 23px overflow shipped in the
          // planner's empty state.
          Expanded(
            child: Text(label, style: OnoteType.ui.copyWith(color: primary)),
          ),
        ]),
      ),
    );
  }
}

/// The panel's icon, which is also how it is moved: drag it to an edge of the
/// window, or click it for the three places. Without a label on screen: the
/// tooltip says what it does.
class _MoveHandle extends StatelessWidget {
  const _MoveHandle({required this.place, required this.child});

  final PanelPlacement place;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return PopupMenuButton<DockEdge>(
        key: const ValueKey('panel-move'),
        tooltip: l.panelMove,
        padding: EdgeInsets.zero,
        position: PopupMenuPosition.under,
        onSelected: place.onMoveTo,
        itemBuilder: (_) => [
          for (final e in DockEdge.values)
            CheckedPopupMenuItem<DockEdge>(
              value: e,
              checked: e == place.edge,
              child: Text(switch (e) {
                DockEdge.left => l.panelEdgeLeft,
                DockEdge.right => l.panelEdgeRight,
                DockEdge.bottom => l.panelEdgeBottom,
              }),
            ),
        ],
        child: ClickCursor(
          child: Padding(
            padding: const EdgeInsets.all(OnoteSpace.x2),
            child: child,
          ),
        ),
    );
  }
}
