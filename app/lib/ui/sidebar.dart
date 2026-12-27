import 'opening_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart' show HitTestResult;
import 'package:flutter/rendering.dart' show RenderEditable;

import '../core/focus_claim.dart';
import '../export/notebook_move.dart';
import '../export/print_page.dart';
import '../model/models.dart';
import '../planner/agenda.dart';
import '../l10n/l10n.dart';
import '../features.dart';
import '../l10n/planner_words.dart';
import '../l10n/study_words.dart';
import '../state/app_state.dart';
import '../state/class_sidebar.dart';
import '../study/study_stats.dart';
import '../theme/festive.dart';
import '../theme/onote_theme.dart';
import 'exam_date.dart';
import 'export_dialog.dart';
import 'merge_dialog.dart';
import 'icon_tap.dart';
import 'notebook_manager.dart';
import 'earlier_versions_dialog.dart';
import 'protect_dialog.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'icon_colour_panel.dart';
import 'item_marks.dart';
import 'review_dialog.dart';
import 'handout_dialog.dart';
import 'onote_dialog.dart';
import 'search_results.dart';
import 'new_notebook_dialog.dart';
import 'save_layout_dialog.dart';
import 'send_class_dialog.dart';
import 'open_notebook.dart';
import 'sync_dot.dart';
import 'toast.dart';

Color _sectionColor(String? token, bool dark) => sectionColorFor(token, dark);

/// The navigator's column headers are the command row's height, so their
/// line meets the line under it.
const _kHeaderH = 44.0;

/// Hover wash for navigator rows: neutral, and quieter than the tinted wash a
/// selected section gets, so the two never read as the same thing.
Color _hoverWash(bool dark) =>
    dark ? const Color(0x12E6E3EC) : const Color(0x0F211F1B);

/// A group's colour, from the first section on its rail.
Color _groupColor(AppState app, TreeNode group, bool dark) {
  final first = app.nodes
      .where((n) => n.kind == NodeKind.section && n.parentId == group.id)
      .firstOrNull;
  return groupColorFor(first?.color, dark, hasSections: first != null);
}

/// The page rows for a section, honouring subpage collapse. Children are
/// NESTED under a [_Reveal] rather than skipped from a flat list, so
/// collapsing a page animates its subpages closed instead of them blinking
/// out of existence.
List<Widget> _pageEntriesFor(AppState app, TreeNode section) {
  final pages = app.pagesOf(section.id); // already ordered by position
  List<Widget> range(int start, int end) {
    final out = <Widget>[];
    var i = start;
    while (i < end) {
      final p = pages[i];
      var j = i + 1;
      while (j < end && pages[j].level > p.level) {
        j++;
      }
      final hasKids = j > i + 1;
      final collapsed = app.collapsedPages.contains(p.id);
      if (p.dividerLabel case final label?) {
        out.add(_DividerRow(
          key: ValueKey('divider-${p.id}'),
          label: label,
          drag: '$_pageDivider${p.id}',
          takes: (d) =>
              app.node(d)?.kind == NodeKind.page || _isPageDivider(app, d, p),
          drop: (d, after) => d.startsWith(_pageDivider)
              ? app.movePageDivider(d.substring(_pageDivider.length), p.id,
                  after: false)
              : _dropAtDivider(app, d, p, below: after),
          onLabel: (v) => app.setPageDivider(p.id, v),
          onRemove: () => app.setPageDivider(p.id, null),
        ));
      }
      // Keyed by id, as sections, groups and notebooks are: a rename in
      // progress belongs to the page, not to the row position (#84).
      out.add(_PageTile(
          key: ValueKey('page-${p.id}'),
          app: app,
          page: p,
          hasChildren: hasKids,
          collapsed: collapsed));
      if (hasKids) {
        out.add(_Reveal(
          key: ValueKey('fold-${p.id}'),
          open: !collapsed,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: range(i + 1, j),
          ),
        ));
      }
      i = j;
    }
    return out;
  }

  return range(0, pages.length);
}

/// What dragging the divider above a page carries, before the page's id.
const _pageDivider = 'page-divider:';

/// Whether [data] is a divider that may be dropped around [page]: one of the
/// same section, and not the page's own.
bool _isPageDivider(AppState app, String data, TreeNode page) =>
    data.startsWith(_pageDivider) &&
    data != '$_pageDivider${page.id}' &&
    app.node(data.substring(_pageDivider.length))?.parentId == page.parentId;

/// Page [moving] let go on the divider above [owner]: under it, or over it.
void _dropAtDivider(AppState app, String moving, TreeNode owner,
    {required bool below}) {
  if (below) return app.reorderNode(moving, owner.id, after: false);
  final pages = app.pagesOf(owner.parentId!);
  final at = pages.indexWhere((p) => p.id == owner.id);
  final above =
      pages.take(at < 0 ? 0 : at).where((p) => p.id != moving).lastOrNull;
  if (above != null) {
    app.reorderNode(moving, above.id, after: true);
  } else {
    // Nothing above the line yet: the page goes there and the line stays.
    app.reorderNode(moving, owner.id, after: false);
    app.movePageDivider(moving, owner.id, after: false);
  }
}

/// A divider in the sidebar, between pages or between notebooks: a thin line,
/// with a label on it if it was given one (style guide §7b-5).
class _DividerRow extends StatefulWidget {
  const _DividerRow({
    super.key,
    required this.label,
    required this.drag,
    required this.takes,
    required this.drop,
    required this.onLabel,
    required this.onRemove,
  });

  final String label;

  /// What a drag of this row carries.
  final String drag;
  final bool Function(String data) takes;
  final void Function(String data, bool below) drop;
  final ValueChanged<String> onLabel;
  final VoidCallback onRemove;

  @override
  State<_DividerRow> createState() => _DividerRowState();
}

class _DividerRowState extends State<_DividerRow> {
  bool _naming = false;
  bool _below = false;
  Offset _downPos = Offset.zero;

  Future<void> _menu(Offset at) async {
    final l = L.of(context);
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final chosen = await showMenu<String>(
      context: context,
      position:
          RelativeRect.fromRect(at & Size.zero, Offset.zero & overlay.size),
      items: [
        _nodeItem('label', Icons.edit_outlined,
            widget.label.isEmpty ? l.navAddLabel : l.navMenuRename),
        _nodeItem('remove', Icons.close, l.colourRemove),
      ],
    );
    if (!mounted) return;
    switch (chosen) {
      case 'label':
        setState(() => _naming = true);
      case 'remove':
        widget.onRemove();
    }
  }

  bool _lowerHalf(Offset global) {
    final box = context.findRenderObject() as RenderBox?;
    return box != null &&
        box.hasSize &&
        box.globalToLocal(global).dy > box.size.height / 2;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final style = OnoteType.caption.copyWith(color: s.textSecondary);
    if (_naming) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        child: _InlineRename(
          initial: widget.label,
          style: style,
          mayBeEmpty: true,
          onSubmit: (v) {
            widget.onLabel(v);
            if (mounted) setState(() => _naming = false);
          },
          onCancel: () {
            if (mounted) setState(() => _naming = false);
          },
        ),
      );
    }
    final line = Container(height: 1, color: s.border);
    final row = Semantics(
      label: widget.label.isEmpty ? L.of(context).navDivider : null,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _downPos = d.globalPosition,
          onDoubleTap: () => setState(() => _naming = true),
          onSecondaryTapUp: (d) => _menu(d.globalPosition),
          onLongPress: () => _menu(_downPos),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                8, widget.label.isEmpty ? 7 : 8, 8, widget.label.isEmpty ? 7 : 3),
            child: widget.label.isEmpty
                ? line
                : LayoutBuilder(
                    builder: (_, box) => Row(children: [
                      // A long label still leaves some line to see.
                      ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: box.maxWidth * .8),
                        child: Text(widget.label,
                            overflow: TextOverflow.ellipsis, style: style),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: line),
                    ]),
                  ),
          ),
        ),
      ),
    );
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          d.data != widget.drag && widget.takes(d.data),
      onMove: (d) {
        final below = _lowerHalf(d.offset);
        if (below != _below) setState(() => _below = below);
      },
      onAcceptWithDetails: (d) => widget.drop(d.data, _below),
      builder: (context, over, _) {
        final landing = Container(
            height: 2, color: Theme.of(context).colorScheme.primary);
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (over.isNotEmpty && !_below) landing,
          Draggable<String>(
            data: widget.drag,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: dragChip(
                context,
                widget.label.isEmpty ? L.of(context).navDivider : widget.label,
                Icons.horizontal_rule),
            childWhenDragging: Opacity(opacity: .4, child: row),
            child: row,
          ),
          if (over.isNotEmpty && _below) landing,
        ]);
      },
    );
  }
}

/// Detects a double-click WITHOUT a DoubleTap recognizer. An InkWell that
/// binds `onDoubleTap` defers EVERY single tap by the double-tap window
/// (~300 ms) while the gesture arena waits to see whether a second tap
/// follows — which was the "very consistent" delay on every sidebar click
/// (pages, sections, groups all bound it for rename; hotkeys were instant
/// because they skip the pointer pipeline entirely). With this gate the
/// first click ACTS immediately and a second within the window renames —
/// the file-explorer behaviour, and the whole delay gone.
class _DoubleTapGate {
  DateTime? _last;

  /// True when this tap is the second of a double-click.
  bool tap() {
    final now = sidebarNow();
    final isDouble = _last != null &&
        now.difference(_last!) < const Duration(milliseconds: 300);
    _last = isDouble ? null : now;
    return isDouble;
  }
}

/// The clock [_DoubleTapGate] measures the double-click window against.
///
/// A seam, because the window is **wall-clock** and a widget test's clock is
/// not. `tester.pump(Duration)` advances the fake clock; it does not advance
/// `DateTime.now()`. So the probe that guards this affordance was really
/// measuring how fast the machine could rebuild the sidebar between two taps —
/// it passed where that took under 300 ms and failed where it did not, which is
/// a test that reports the hardware rather than the code.
///
/// Production keeps real time, because a double-click IS a real-time gesture
/// and the 300 ms window has to match the one the user's hand is aiming at.
@visibleForTesting
DateTime Function() sidebarNow = DateTime.now;

/// The caret beside anything that folds: one chevron that swings a quarter
/// turn with the fold, in step with [_Reveal], rather than two glyphs that
/// swap.
class _FoldCaret extends StatelessWidget {
  const _FoldCaret({required this.open});
  final bool open;

  @override
  Widget build(BuildContext context) => AnimatedRotation(
        turns: open ? .25 : 0,
        duration: _Reveal.duration,
        curve: Curves.easeInOutCubic,
        child: Icon(Icons.chevron_right,
            size: OnoteIcon.sm, color: context.surfaces.textSecondary),
      );
}

/// Animated unfold for everything in the tree that folds: a notebook, a
/// section group, a page with subpages (owner, 25 Nov: "smoothly animate the
/// unfold, smoothly pushing anything below it down as it expands").
///
/// The contents slide out from under their header and back in, and the rows
/// below move with the edge. The earlier version swapped the contents for an
/// empty box and let `AnimatedSize` shrink the gap, so on closing the rows
/// vanished at once and only the empty space animated — the "dodgy" one.
/// Here the contents stay built until they have folded away, and are not
/// built at all while folded ([builder] runs only when they can be seen, so a
/// folded notebook does not read its file).
///
/// With the system's reduce-motion setting on, it folds at once.
class _Reveal extends StatefulWidget {
  const _Reveal({super.key, required this.open, this.child, this.builder})
      : assert((child == null) != (builder == null));
  final bool open;
  final Widget? child;
  final WidgetBuilder? builder;

  /// One register for every fold in the navigator.
  static const duration = OnoteMotion.standard;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: _Reveal.duration, value: widget.open ? 1 : 0);
  late final Animation<double> _size =
      CurvedAnimation(parent: _c, curve: Curves.easeInOutCubic);

  @override
  void didUpdateWidget(_Reveal old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = widget.open ? 1 : 0;
    } else if (widget.open) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Only the end of a fold changes what is built (the contents go); the
    // frames in between are the SizeTransition's own.
    _c.addStatusListener((s) {
      if (s == AnimationStatus.dismissed && mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_c.isDismissed && !widget.open) {
      return const SizedBox(width: double.infinity, height: 0);
    }
    // One shape whether moving or still, so a row inside keeps its state
    // (a rename in progress, focus) when a fold starts or ends.
    return ClipRect(
      child: SizeTransition(
        sizeFactor: _size,
        alignment: Alignment.topCenter,
        child: widget.child ?? widget.builder!(context),
      ),
    );
  }
}

/// Navigator (style guide §7b): a notebook bar, a search/jump box, then TWO
/// COLUMNS — sections on the left, the active section's pages on the right —
/// each independently scrollable and resizable, collapsible to a 44px rail.
///
/// The OneNote shape, adopted because the previous stacked layout made
/// sections and pages fight over one column's height: with a real notebook
/// both zones scrolled, and you could never see the section list and a page
/// list at once. Beyond the shape itself, three things OneNote doesn't do:
/// a Home pane (favourites + recents), a remembered per-section page so
/// browsing never loses your place, and the rail.
class Sidebar extends StatefulWidget {
  const Sidebar({super.key, required this.app});
  final AppState app;

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  final _searchCtl = TextEditingController();
  String _query = '';

  AppState get app => widget.app;

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchCtl.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final searching = _query.trim().isNotEmpty;

    if (app.navCollapsed) return _NavRail(app: app, dark: dark);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          // The sections column folded away is width the navigator stops
          // spending, which is the whole point of folding it — see
          // [AppState.navSectionsCollapsed].
          width: app.navSectionsCollapsed
              ? app.navPagesW
              : app.navSectionsW + app.navPagesW,
          color: context.surfaces.chrome2,
          // One traversal group: Tab walks the navigator in reading order
          // (the search row, then the tree, then the places) before it
          // leaves, rather than jumping from the fold arrow at its top
          // corner to whatever is level with it in the top bar.
          child: FocusTraversalGroup(
            policy: ReadingOrderTraversalPolicy(),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _searchRow(context),
              const Divider(height: 1),
              Expanded(
                child: _NavPaneKeys(
                  app: app,
                  child: searching
                      ? SearchResults(
                          app: app, query: _query, onPicked: _clearSearch)
                      : _twoColumnBody(context),
                ),
              ),
              const Divider(height: 1),
              _footer(context),
            ],
          ),
          ),
        ),
        // The navigator's own right edge resizes the pages column, so the
        // whole thing grows and shrinks from where your cursor already is.
        _VDragHandle(
          onDrag: (dx) {
            app.navPagesW = (app.navPagesW + dx).clamp(140.0, 320.0);
            app.refresh();
          },
          onEnd: () => app.setNavPagesW(app.navPagesW),
        ),
      ],
    );
  }

  // ── Search / quick-jump ───────────────────────────────────────────────

  Widget _searchRow(BuildContext context) {
    final l = L.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      // The top bar's tab row is 32 points, and so is this: the navigator's
      // lines meet the top bar's (owner, 25 Nov: "it would be nice if this all
      // aligned").
      padding: const EdgeInsets.fromLTRB(8, 1, 4, 1),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 30,
              child: TextField(
                controller: _searchCtl,
                onChanged: (v) => setState(() => _query = v),
                style: OnoteType.ui,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  hintText: l.navSearchHint,
                  hintStyle: OnoteType.ui,
                  prefixIcon: const Icon(Icons.search, size: OnoteIcon.sm),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  suffixIcon: _query.isEmpty
                      ? null
                      : InkWell(
                          mouseCursor: WidgetStateMouseCursor.clickable,
                          onTap: _clearSearch,
                          child: const Icon(Icons.close, size: OnoteIcon.sm),
                        ),
                  suffixIconConstraints:
                      const BoxConstraints(minWidth: 30, minHeight: 30),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  border: OutlineInputBorder(
                    borderRadius: OnoteRadius.lgAll,
                    borderSide: BorderSide(color: scheme.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: OnoteRadius.lgAll,
                    borderSide: BorderSide(color: scheme.outline.withValues(alpha: .6)),
                  ),
                ),
              ),
            ),
          ),
          // **One arrow that folds one step at a time** (owner, 25 Nov): the
          // sections column first, then the whole navigator to a strip of
          // rings. The other arrow appears once something is folded and opens
          // one step. More clicks, fewer controls, and nothing jumps.
          const SizedBox(width: 2),
          IconTap(
            key: const ValueKey('nav-step-close'),
            icon: Icons.chevron_left,
            label: app.navSectionsCollapsed ? l.navHidePages : l.navHideSections,
            size: OnoteIcon.lg,
            width: 32,
            height: 30,
            onPressed: app.navSectionsCollapsed
                ? app.toggleNavCollapsed
                : app.toggleNavSectionsCollapsed,
          ),
          if (app.navSectionsCollapsed)
            IconTap(
              key: const ValueKey('nav-step-open'),
              icon: Icons.chevron_right,
              label: l.navShowSections,
              size: OnoteIcon.lg,
              width: 32,
              height: 30,
              onPressed: app.toggleNavSectionsCollapsed,
            ),
        ],
      ),
    );
  }

  // ── Two columns: sections | pages (the OneNote shape) ──────────────────
  //
  // Side by side rather than stacked, because the old stack made sections and
  // pages fight over one column's HEIGHT: with a real notebook both zones
  // scrolled, the split handle needed constant fiddling, and you could never
  // see the section list and a page list at the same time — which is the
  // thing that makes OneNote's navigator effortless to scan.

  Widget _twoColumnBody(BuildContext context) {
    final l = L.of(context);
    final sections =
        app.nodes.where((n) => n.kind == NodeKind.section).toList();
    if (sections.isEmpty && app.openingNotebook) return const OpeningMark();
    final active = app.activeSection ?? sections.firstOrNull;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Both of these go together: a drag handle for a column that is not
        // there resizes nothing and sits in the way of the pages.
        if (!app.navSectionsCollapsed) ...[
          SizedBox(
            width: app.navSectionsW,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionsHeader(app: app),
                Expanded(
                    child: _CreateOnEmpty(
                        app: app, child: _sectionsColumn(context))),
                _NotebooksPlace(app: app),
              ],
            ),
          ),
          _VDragHandle(
            onDrag: (dx) {
              app.navSectionsW = (app.navSectionsW + dx).clamp(96.0, 220.0);
              app.refresh();
            },
            onEnd: () => app.setNavSectionsW(app.navSectionsW),
          ),
        ],
        // The pages pane sits on the lighter surface colour — the same
        // two-tone depth cue the canvas already uses, no new tokens.
        Expanded(
          child: Container(
            color: context.surfaces.chrome,
            child: app.navHome
                ? _HomePane(app: app)
                : active == null
                    ? _EmptyHint(
                        icon: Icons.folder_outlined,
                        text: l.navNoSections,
                        actionLabel: l.navNewSection,
                        onAction: app.addSection,
                      )
                    : _pagesZone(context, active),
          ),
        ),
      ],
    );
  }

  Widget _pagesZone(BuildContext context, TreeNode section) {
    final l = L.of(context);
    final pages = _pageEntriesFor(app, section);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: _kHeaderH,
          padding: const EdgeInsets.fromLTRB(10, 0, 4, 0),
          decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(color: context.surfaces.border))),
          child: Row(
            children: [
              SectionMark(section: section, plain: !app.sidebarIcons),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  section.title.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: OnoteType.overline.quiet(context),
                ),
              ),
              _PlusButton(
                key: const ValueKey('nav-add-page'),
                label: l.navNewPageIn(section.title),
                onPressed: () => app.addPage(sectionId: section.id),
              ),
            ],
          ),
        ),
        Expanded(
          child: _CreateOnEmpty(
            app: app,
            section: section,
            child: _DropAtEnd(
            app: app,
            kind: NodeKind.page,
            child: pages.isEmpty
                ? Center(
                    child: Text(l.navNoPages,
                        style: OnoteType.small.quiet(context)),
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 12),
                    children: pages,
                  ),
          ),
          ),
        ),
      ],
    );
  }

  // ── Section list (groups → sections) ──────────────────────────────────

  Widget _sectionsColumn(BuildContext context) {
    final l = L.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final groups = app.nodes
        .where((n) => n.kind == NodeKind.sectionGroup && n.parentId == null)
        .toList();
    final looseSections = app.nodes
        .where((n) => n.kind == NodeKind.section && n.parentId == null)
        .toList();

    Widget row(TreeNode s) => _SectionHeader(
        key: ValueKey(s.id),
        app: app,
        section: s,
        dark: dark,
        active: app.activeSectionId == s.id);

    // The open notebook's sections: everything they could do before (drag,
    // group, rename, menus), indented under its row.
    final mine = <Widget>[
        if (groups.isEmpty && looseSections.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 4, 8, 6),
            child: Text(l.navNoSections,
                style: OnoteType.small.quiet(context)),
          ),
        for (final g in groups) ...[
          _GroupHeader(key: ValueKey(g.id), app: app, group: g),
          // Indented AND railed. Indentation alone says "these are children";
          // the rail is what says where the group ENDS — with several groups
          // in a column, an indent that just stops is ambiguous, because the
          // next group's header looks like an outdented sibling either way.
          _Reveal(
            key: ValueKey('fold-${g.id}'),
            open: !app.collapsedGroups.contains(g.id),
            child: Padding(
              padding: const EdgeInsets.only(left: 13),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                        width: 2, color: _groupColor(app, g, dark)),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final s in app.nodes.where((n) =>
                        n.kind == NodeKind.section && n.parentId == g.id))
                      row(s),
                  ],
                ),
              ),
            ),
          ),
        ],
        for (final s in looseSections) row(s),
    ];

    // Every shown notebook, in the person's order; the hat goes on the first.
    // Classes come after the person's own, each under its heading
    // (docs/server/19).
    final layout = app.sidebarLayout;
    final own = {for (final nb in layout.own) nb.id: nb};
    final first = layout.own.firstOrNull ??
        layout.classes.firstOrNull?.notebooks.firstOrNull;
    Widget block(NotebookRef nb,
            {String? label, bool noIcon = false, bool classRow = false}) =>
        // The row and its fold are ONE drop target: a notebook dragged
        // over either is placed above or below the whole block, and a
        // section dragged over either moves into this notebook.
        _NotebookBlock(
          key: ValueKey('nb-block-${nb.id}'),
          app: app,
          notebook: nb,
          classRow: classRow,
          row: _NotebookRow(
              key: ValueKey('nb-row-${nb.id}'),
              app: app,
              notebook: nb,
              label: label,
              noIcon: noIcon,
              classRow: classRow,
              festive: nb.id == first?.id && app.festiveDecorations),
          fold: _Reveal(
            key: ValueKey('nb-fold-${nb.id}'),
            open: app.isNotebookUnfolded(nb.id),
            builder: (_) => Padding(
              padding: EdgeInsets.only(left: noIcon ? 30 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children:
                    nb.id == app.notebookId ? mine : _otherTree(nb.id, dark),
              ),
            ),
          ),
        );
    return _DropAtEnd(
      app: app,
      kind: NodeKind.section,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 8),
        children: [
          if (own.isNotEmpty)
            for (final row in app.notebookRows)
              if (AppState.isNotebookDivider(row))
                _DividerRow(
                  key: ValueKey(row),
                  label: AppState.notebookDividerLabel(row),
                  drag: row,
                  takes: (d) => app.notebookRows.contains(d),
                  drop: (d, _) => app.moveNotebookRow(d, row),
                  onLabel: (v) => app.labelNotebookDivider(row, v),
                  onRemove: () => app.removeNotebookDivider(row),
                )
              else if (own[row] case final nb?)
                block(nb),
          for (final c in layout.classes)
            ..._classBlock(context, c, block),
          for (final w in app.waitingClasses) ...[
            _ClassHeading(app: app, title: w.title),
            _ClassNote(
                text: w.approver == null
                    ? l.teamWaiting
                    : l.teamWaitingFor(w.approver!),
                busy: true),
          ],
        ],
      ),
    );
  }

  /// One class: its heading, then (unless folded) its notebooks, a teacher's
  /// People and Groups folds (docs/server/19 §2, §3).
  List<Widget> _classBlock(BuildContext context, ClassBlock c,
      Widget Function(NotebookRef, {String? label, bool noIcon, bool classRow})
          block) {
    final l = L.of(context);
    final key = c.space.key;
    final open = !app.isClassFolded(key);
    String? labelOf(NotebookRef n) => switch (app.classInfoOf(n.id)?.kind) {
          'material' => l.teamMaterial,
          'shared' => l.teamShared,
          'part' => l.teamMyWork,
          _ => null,
        };
    // People and Groups start folded: the key records them OPEN.
    final studentsKey = '$key#students-open', groupsKey = '$key#groups-open';
    return [
      _ClassHeading(app: app, title: c.space.name, block: c),
      if (open) ...[
        if (c.ended) _ClassNote(text: l.teamEnded),
        for (final n in c.notebooks)
          block(n, label: labelOf(n), classRow: true),
        if (c.students.isNotEmpty) ...[
          _FoldRow(
              app: app,
              foldKey: studentsKey,
              icon: Icons.group_outlined,
              label: l.teamMembers,
              count: c.students.length),
          if (app.isClassFolded(studentsKey))
            _StudentList(
                key: ValueKey('students-$key'),
                students: c.students,
                row: (n) => block(n, noIcon: true, classRow: true)),
        ],
        if (c.groups.isNotEmpty) ...[
          _FoldRow(
              app: app,
              foldKey: groupsKey,
              icon: Icons.workspaces_outlined,
              label: l.teamGroups,
              count: c.groups.length),
          if (app.isClassFolded(groupsKey))
            for (final n in c.groups) block(n, noIcon: true, classRow: true),
        ],
      ],
    ];
  }

  /// Another notebook's groups and sections, from its own file. A click on a
  /// section opens that notebook there.
  List<Widget> _otherTree(String nb, bool dark) {
    final tree = app.treeOf(nb);
    final out = <Widget>[];
    Iterable<Widget> sectionsUnder(String? parent) => [
          for (final s in tree.where(
              (n) => n.kind == NodeKind.section && n.parentId == parent))
            _OtherSectionRow(app: app, notebookId: nb, section: s),
        ];
    // The groups fold here exactly as they do in the open notebook, from the
    // same record: a group folded away stays folded when you switch notebooks,
    // and can be folded and unfolded while you are in another one (owner,
    // 25 Nov: switching used to throw every group open with no way to close it).
    for (final g in tree.where(
        (n) => n.kind == NodeKind.sectionGroup && n.parentId == null)) {
      final first = tree
          .where((n) => n.kind == NodeKind.section && n.parentId == g.id)
          .firstOrNull;
      out.add(_OtherGroupRow(app: app, notebookId: nb, group: g, dark: dark));
      out.add(_Reveal(
        key: ValueKey('fold-${g.id}'),
        open: !app.collapsedGroups.contains(g.id),
        child: Padding(
          padding: const EdgeInsets.only(left: 13),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                    width: 2,
                    color: groupColorFor(first?.color, dark,
                        hasSections: first != null)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [...sectionsUnder(g.id)],
            ),
          ),
        ),
      ));
    }
    out.addAll(sectionsUnder(null));
    return out;
  }

  // ── Footer toolbar ────────────────────────────────────────────────────

  /// Whether the recycle bin's panel is up, so its place can show it.
  bool _binOpen = false;

  /// **Places, not buttons.** Adding a section or a group moved to the plus
  /// above the section list, which leaves the foot of the navigator for where
  /// you go: Recent, and the Recycle bin. Both on one row, so they take half
  /// the height the two stacked rows did. See [_Places].
  Widget _footer(BuildContext context) => _Places(
        app: app,
        binOpen: _binOpen,
        onBin: (row) async {
          setState(() => _binOpen = true);
          await showRecycleBin(context, app, anchor: row);
          if (mounted) setState(() => _binOpen = false);
        },
      );
}

class _GroupHeader extends StatefulWidget {
  const _GroupHeader({super.key, required this.app, required this.group});
  final AppState app;
  final TreeNode group;

  @override
  State<_GroupHeader> createState() => _GroupHeaderState();
}

class _GroupHeaderState extends State<_GroupHeader> {
  bool _renaming = false;

  /// Turn this row into a field. The menu's Rename and the double-click are
  /// the same gesture as far as the row is concerned.
  void _startRename() {
    if (mounted) setState(() => _renaming = true);
  }
  final _taps = _DoubleTapGate();
  Offset _downPos = Offset.zero; // last pointer-down, for long-press menus

  /// This row's place in the keyboard, handed to its `InkWell` so there is one
  /// focus node rather than two — see [_nodeDeleteKey].
  late final NavRowFocus _rowFocus = NavRowFocus(
      debugLabel: 'nav-group',
      onKeyEvent: (n, e) => _nodeDeleteKey(context, app, group, n, e));

  AppState get app => widget.app;
  TreeNode get group => widget.group;

  @override
  void initState() {
    super.initState();
    // A group that has just been made opens for its name to be typed over.
    if (app.groupToRename == group.id) {
      app.groupToRename = null;
      _renaming = true;
    }
  }

  @override
  void dispose() {
    _DropPill.hide();
    _rowFocus.dispose();
    super.dispose();
  }

  /// Where a dragged GROUP hovers on this one: the top half puts it above,
  /// the bottom half below (owner, 1 Dec: "We also currently cant order
  /// groups"). Sections dropped here still go into the group.
  _DropZone _zone = _DropZone.none;

  bool _isOwnGroup(String id) =>
      id != group.id && app.node(id)?.kind == NodeKind.sectionGroup;

  _DropZone _halfAt(Offset globalOffset) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.height <= 0) {
      return _DropZone.after;
    }
    return box.globalToLocal(globalOffset).dy < box.size.height / 2
        ? _DropZone.before
        : _DropZone.after;
  }

  @override
  Widget build(BuildContext context) {
    final collapsed = app.collapsedGroups.contains(group.id);
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    // Drop a section ONTO a group → move it into the group (ORG-1). Drop a
    // group on it → above or below it, by which half.
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          app.node(d.data)?.kind == NodeKind.section ||
          _sectionOutside(app, d.data, app.notebookId!) ||
          _isOwnGroup(d.data),
      onMove: (d) {
        if (_isOwnGroup(d.data)) {
          final zone = _halfAt(d.offset);
          if (zone != _zone) setState(() => _zone = zone);
          _DropPill.show(
              context,
              d.offset,
              zone == _DropZone.before ? l.dropMoveAbove : l.dropMoveBelow,
              Icons.drag_indicator);
          return;
        }
        _DropPill.show(
            context, d.offset, l.dropMoveIntoGroup, Icons.folder_outlined);
      },
      onLeave: (_) {
        _DropPill.hide();
        if (_zone != _DropZone.none) setState(() => _zone = _DropZone.none);
      },
      onAcceptWithDetails: (d) {
        _DropPill.hide();
        final zone = _zone;
        setState(() => _zone = _DropZone.none);
        if (_isOwnGroup(d.data)) {
          app.reorderNode(d.data, group.id, after: zone != _DropZone.before);
          return;
        }
        if (app.node(d.data) == null) {
          _moveAcross(context, app, d.data, app.notebookId!,
              intoGroupId: group.id);
          return;
        }
        app.moveSectionToGroup(d.data, group.id);
      },
      builder: (ctx, cand, rej) {
        final over = cand.isNotEmpty;
        final reordering = over && _isOwnGroup(cand.first!);
        final target = over && !reordering;
        final header = _header(context, collapsed, scheme, target);
        if (_renaming) return header;
        // The group itself is draggable: above or below the other groups.
        final row = Draggable<String>(
          data: group.id,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: dragChip(context, group.title, Icons.folder_outlined),
          childWhenDragging:
              Opacity(opacity: .4, child: _header(context, collapsed, scheme, false)),
          child: header,
        );
        if (!reordering) return row;
        final line = Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: scheme.primary);
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (_zone == _DropZone.before) line,
          row,
          if (_zone == _DropZone.after) line,
        ]);
      },
    );
  }

  Widget _header(BuildContext context, bool collapsed, ColorScheme scheme,
      bool target) {
    final labelStyle = OnoteType.uiStrong.copyWith(
        fontStyle: target ? FontStyle.italic : FontStyle.normal,
        color: target ? scheme.primary : null);
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      focusNode: _rowFocus,
      onFocusChange: (has) {
        if (has) _keyboardEnteredRow(app);
      },
      // No onDoubleTap — it deferred every click (see _DoubleTapGate).
      onTap: _renaming
          ? null
          : () {
              if (_taps.tap()) {
                setState(() => _renaming = true);
                return;
              }
              // The click is what aims the keyboard at this row; an InkWell
              // does not take focus on tap of its own accord.
              _rowFocus.requestFocus();
              app.toggleGroupCollapsed(group.id);
            },
      onTapDown: (d) => _downPos = d.globalPosition,
      onSecondaryTapUp: (d) => showNodeMenu(context, app, group,
          canIndent: false, position: d.globalPosition, onRename: _startRename),
      onLongPress: () => showNodeMenu(context, app, group,
          canIndent: false, position: _downPos, onRename: _startRename),
      child: Container(
        decoration: target
            ? BoxDecoration(
                border: Border.all(color: scheme.primary, width: 1.5),
                borderRadius: OnoteRadius.mdAll,
                color: scheme.primary.withValues(alpha: .06))
            : null,
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 2),
        child: Row(
          children: [
            _FoldCaret(open: !collapsed),
            const SizedBox(width: 6),
            // A small folder in the group's colour, not a dot: a dot beside
            // a name is what "unread" and "unsaved" look like.
            Icon(Icons.folder_outlined,
                size: OnoteIcon.sm,
                color: _groupColor(app, group,
                    Theme.of(context).brightness == Brightness.dark)),
            const SizedBox(width: 8),
            Expanded(
              child: _renaming
                  ? _InlineRename(
                      initial: group.title,
                      style: labelStyle,
                      onSubmit: (v) {
                        app.renameNode(group.id, v);
                        if (mounted) setState(() => _renaming = false);
                      },
                      onCancel: () {
                        if (mounted) setState(() => _renaming = false);
                      },
                    )
                  : Text(group.title,
                      overflow: TextOverflow.ellipsis, style: labelStyle),
            ),
          ],
        ),
      ),
    );
  }
}

/// A vertical grab strip for resizing a navigator column.
///
/// 5px wide and visually just the divider line — the affordance is the cursor
/// change, which is how every two-pane app on the desktop does it.
/// **The empty space under a list is "put it at the end".**
///
/// The owner: *"if i drop it anywhere in the column below the existing pages,
/// it should move it to the bottom."* Dragging in this navigator only ever
/// aimed at a ROW — one to go above, below, or inside — so a drop into the
/// space past the last row hit nothing at all and the drag was abandoned.
/// That space is the most obvious place to aim for "last", and it is exactly
/// where a hand overshooting a short list ends up.
///
/// It WRAPS the list rather than sitting under it, because a list that fills
/// its column leaves nothing to sit under. Flutter resolves a drop to the
/// innermost target beneath the pointer, so a row still answers for itself
/// and this only hears about the drops no row wanted.
class _DropAtEnd extends StatefulWidget {
  const _DropAtEnd(
      {required this.app, required this.kind, required this.child});

  final AppState app;

  /// What this list holds, and therefore what it will take. A page dropped on
  /// the sections column is not "the last section".
  final NodeKind kind;

  final Widget child;

  @override
  State<_DropAtEnd> createState() => _DropAtEndState();
}

class _DropAtEndState extends State<_DropAtEnd> {
  bool _over = false;

  bool _isNotebookId(String id) => widget.app.notebooks.any((n) => n.id == id);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          widget.app.node(d.data)?.kind == widget.kind ||
          (widget.kind == NodeKind.section && _isNotebookId(d.data)),
      onMove: (_) {
        if (!_over) setState(() => _over = true);
      },
      onLeave: (_) => setState(() => _over = false),
      onAcceptWithDetails: (d) {
        setState(() => _over = false);
        // A notebook let go below the last one goes last: the same "drop it
        // anywhere below" a page or a section already has.
        if (_isNotebookId(d.data)) {
          widget.app
              .moveNotebookTo(d.data, widget.app.orderedNotebooks.length);
          return;
        }
        // A section dropped below every group belongs to the notebook now,
        // not to whichever group it was dragged out of. A page's section is
        // decided by the column it was dropped in, which has not changed.
        widget.app.moveNodeToEnd(d.data,
            reparent: widget.kind == NodeKind.section);
      },
      builder: (ctx, cand, rej) => Stack(children: [
        Positioned.fill(child: widget.child),
        // The same insertion line a row draws, at the end of the list, so the
        // affordance says the same thing in both places.
        if (_over && cand.isNotEmpty)
          Positioned(
            left: 8,
            right: 8,
            bottom: 6,
            child: Container(height: 2, color: scheme.primary),
          ),
      ]),
    );
  }
}

class _VDragHandle extends StatelessWidget {
  const _VDragHandle({required this.onDrag, required this.onEnd});
  final void Function(double dx) onDrag;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (d) => onDrag(d.delta.dx),
        onHorizontalDragEnd: (_) => onEnd(),
        child: Container(
          width: 5,
          alignment: Alignment.center,
          child: Container(width: 1, color: Theme.of(context).dividerColor),
        ),
      ),
    );
  }
}

/// A plus beside a list's heading: 28 square, tinted while what it opened is
/// still open. The page list's and the section list's are the same button, so
/// the two headings line up and the two plusses read as one idea.
class _PlusButton extends StatelessWidget {
  const _PlusButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.open = false});

  /// What it does, for a screen reader. No tooltip: a plus beside a list's
  /// heading says what it adds to, and a bubble on hover is clutter.
  final String label;
  final VoidCallback onPressed;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: OnoteRadius.mdAll,
        onTap: onPressed,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
              color: open ? scheme.primary.withValues(alpha: .14) : null,
              borderRadius: OnoteRadius.mdAll),
          child: Icon(Icons.add,
              size: OnoteIcon.sm,
              color: open ? scheme.primary : context.surfaces.textPrimary),
        ),
      ),
    );
  }
}

/// The heading above the section list, with the plus that adds to it.
///
/// **One plus, like the page list has.** It opens a short menu rather than
/// adding at once, because a section list can be added to two ways: a section,
/// or a group to put sections in. The new-section row carries the colour the
/// section would take, so nothing about it is a surprise.
class _SectionsHeader extends StatefulWidget {
  const _SectionsHeader({required this.app});
  final AppState app;

  @override
  State<_SectionsHeader> createState() => _SectionsHeaderState();
}

class _SectionsHeaderState extends State<_SectionsHeader> {
  bool _open = false;

  Future<void> _menu(BuildContext button) async {
    final app = widget.app;
    final l = L.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final overlay = Overlay.of(button).context.findRenderObject() as RenderBox;
    final box = button.findRenderObject() as RenderBox;
    final rect = Rect.fromPoints(
        box.localToGlobal(Offset.zero, ancestor: overlay),
        box.localToGlobal(box.size.bottomRight(Offset.zero),
            ancestor: overlay));
    setState(() => _open = true);
    final chosen = await showMenu<String>(
      context: button,
      position: RelativeRect.fromRect(rect, Offset.zero & overlay.size),
      items: [
        PopupMenuItem<String>(
          value: 'section',
          height: 36,
          child: Row(children: [
            SectionRing(
                color: _sectionColor(app.nextSectionColorToken, dark)),
            const SizedBox(width: 10),
            Expanded(
                child: Text(l.navNewSection,
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.ui)),
          ]),
        ),
        _nodeItem('group', Icons.create_new_folder_outlined,
            l.navNewSectionGroup),
        const PopupMenuDivider(),
        // The colour it will take, beside it, as New section shows its own.
        PopupMenuItem<String>(
          value: 'notebook',
          height: 36,
          child: Row(children: [
            NotebookIcon(
                color: sectionColorIn(context, app.nextNotebookColour),
                size: OnoteIcon.sm),
            const SizedBox(width: 10),
            Expanded(
                child: Text(l.nbNewTitle,
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.ui)),
          ]),
        ),
      ],
    );
    if (mounted) setState(() => _open = false);
    switch (chosen) {
      case 'section':
        await app.addSection(nameIt: true);
      case 'group':
        app.addSectionGroup();
      case 'notebook':
        if (!mounted) return;
        await createNotebookFromPrompt(context, app);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Container(
      height: _kHeaderH,
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.surfaces.border))),
      child: Row(
        children: [
          // The heading opens the notebook manager too, as Notebooks… below
          // does (owner, 25 Nov). It hugs its words so the space beside it
          // stays plain.
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                key: const ValueKey('nav-notebooks-heading'),
                mouseCursor: WidgetStateMouseCursor.clickable,
                borderRadius: OnoteRadius.mdAll,
                onTap: () => showNotebookManager(context, widget.app),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  child: Text(
                    l.navNotebooksHeader.toUpperCase(),
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.overline.quiet(context),
                  ),
                ),
              ),
            ),
          ),
          Builder(
            builder: (button) => _PlusButton(
                key: const ValueKey('nav-add-section'),
                label: l.navNewSectionOrGroup,
                open: _open,
                onPressed: () => _menu(button)),
          ),
        ],
      ),
    );
  }
}

/// The label that follows the pointer while something is dragged over the
/// navigator, saying what letting go will do.
///
/// Drawn in the overlay, not in the row: a row is clipped to its list and
/// painted over by the row below it, and this has to sit across both. One at a
/// time, so it is one shared thing rather than one per row.
class _DropPill {
  static OverlayEntry? _entry;
  static final _what =
      ValueNotifier<({Offset at, String label, IconData icon})?>(null);

  static void show(
      BuildContext context, Offset at, String label, IconData icon) {
    _what.value = (at: at, label: label, icon: icon);
    if (_entry != null) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _entry = OverlayEntry(
      builder: (ctx) => ValueListenableBuilder(
        valueListenable: _what,
        builder: (ctx, v, _) {
          if (v == null) return const SizedBox.shrink();
          final s = ctx.surfaces;
          return Positioned(
            left: v.at.dx + 18,
            top: v.at.dy + 30,
            child: IgnorePointer(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: s.textPrimary,
                    borderRadius: BorderRadius.circular(OnoteRadius.full),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x66000000),
                          blurRadius: 12,
                          offset: Offset(0, 4))
                    ],
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(v.icon, size: OnoteIcon.sm, color: s.canvas),
                    const SizedBox(width: 6),
                    Text(v.label,
                        style: OnoteType.small.copyWith(
                                fontWeight: FontWeight.w500, color: s.canvas)),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
    overlay.insert(_entry!);
  }

  static void hide() {
    _what.value = null;
    final e = _entry;
    _entry = null;
    if (e == null) return;
    e.remove();
    e.dispose();
  }
}

/// The places at the foot of the navigator: **Recent** and the **Recycle bin**,
/// on one row.
///
/// Not two buttons stacked, and not a bare icon: a place with a name and a
/// count reads as somewhere you go, where a bin with a small arrow in it read
/// as "delete this". The navigator's own width decides how much is drawn: the
/// bin's name goes first, the count moves onto its corner, and below that only
/// the icons stay, each with its tooltip.
class _Places extends StatelessWidget {
  const _Places({required this.app, required this.binOpen, required this.onBin});
  final AppState app;
  final bool binOpen;

  /// Called with the rectangle of the whole row, so the panel can open above it.
  final void Function(Rect row) onBin;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final recentLabel = w > 150;
      final binLabel = w > 230;
      // No number (owner, 25 Nov): the icon says whether anything is in it.
      final full = app.binCount > 0;
      return SizedBox(
        height: 36,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(
              child: _Place(
                  icon: Icons.history,
                  label: recentLabel ? l.navRecent : null,
                  tooltip: l.navRecentTip,
                  on: app.navHome,
                  onTap: app.openHome),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: _Place(
                  icon: full ? Icons.delete : Icons.delete_outline,
                  label: binLabel ? l.navRecycleBin : null,
                  tooltip: l.navRecycleBin,
                  on: binOpen,
                  onTap: () {
                    final row = context.findRenderObject() as RenderBox;
                    onBin(row.localToGlobal(Offset.zero) & row.size);
                  }),
            ),
          ]),
        ),
      );
    });
  }
}

class _Place extends StatelessWidget {
  const _Place({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.label,
    this.on = false,
  });
  final IconData icon;
  final String? label;
  final String tooltip;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = context.surfaces;
    final fg = on ? scheme.primary : s.textSecondary;
    // A place with its name showing needs no bubble saying it again. Only when
    // the navigator is too narrow for the name (the icon stands alone) does
    // the tooltip earn its place.
    Widget named(Widget child) =>
        label == null ? Tooltip(message: tooltip, child: child) : child;
    return named(
      InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: OnoteRadius.mdAll,
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            height: 28,
            padding: EdgeInsets.symmetric(horizontal: label == null ? 8 : 9),
            decoration: BoxDecoration(
                color: on ? scheme.primary.withValues(alpha: .14) : null,
                borderRadius: OnoteRadius.mdAll),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: OnoteIcon.sm, color: fg),
              if (label != null) ...[
                const SizedBox(width: 7),
                Flexible(
                  child: Text(label!,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: OnoteType.small.copyWith(color: fg)),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The Home pane: favourites, then recents. A springboard, not a place — any
/// page tap returns the pane to that page's section.
class _HomePane extends StatelessWidget {
  const _HomePane({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final favourites = app.favouritePages();
    final recents = app.recentPages(max: 8);

    Widget label(String s) => Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Text(s,
              style: OnoteType.overline.quiet(context)),
        );

    Widget row(TreeNode page, IconData icon, {Color? iconColor}) => InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: () => app.selectPage(page.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              Icon(icon, size: OnoteIcon.sm, color: iconColor ?? context.surfaces.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(page.title.isEmpty ? l.navUntitled : page.title,
                        overflow: TextOverflow.ellipsis,
                        style: OnoteType.ui),
                    Text(app.node(page.parentId)?.title ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: OnoteType.caption.quiet(context)),
                  ],
                ),
              ),
            ]),
          ),
        );

    if (favourites.isEmpty && recents.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          L.of(context).navHomeEmpty,
          style: OnoteType.small.copyWith(height: 1.45),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        _ComingUp(app: app),
        if (favourites.isNotEmpty) ...[
          label(L.of(context).navFavourites.toUpperCase()),
          for (final p in favourites)
            row(p, Icons.star, iconColor: OnoteColors.brass400),
        ],
        if (recents.isNotEmpty) ...[
          label(L.of(context).navRecent.toUpperCase()),
          for (final p in recents) row(p, Icons.history),
        ],
      ],
    );
  }
}

/// The planner, in the Home pane (v0.5 §3).
///
/// **A summary, not the planner.** The navigator is 96–320px wide and is a
/// place you pass through; the planner is a working surface where dates get
/// re-dated. So Home answers "have I got anything on" in three rows and hands
/// off. That split is also what let the exam countdown stop hiding: this is the
/// first surface in the app where a date is visible without having navigated to
/// the thing it belongs to.
///
/// Hidden entirely when there is nothing dated — an empty heading over an empty
/// list is the "row of zeroes" the study stats deliberately avoid.
class _ComingUp extends StatelessWidget {
  const _ComingUp({required this.app});
  final AppState app;

  /// Rows before it defers to the panel. Three fits above the fold beside
  /// favourites and recents, and "what's next" is a shorter question than
  /// "what have I got".
  static const _max = 3;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final sections = app.planner.sections(now: now);
    // Overdue and today first, then whatever is next — the same order the
    // panel shows, truncated rather than re-sorted so the two never disagree.
    final rows = <DatedItem>[];
    var total = 0;
    for (final s in sections) {
      if (s.bucket == AgendaBucket.done) continue;
      total += s.items.length;
      for (final it in s.items) {
        if (rows.length < _max) rows.add(it);
      }
    }
    final alerts = app.planner.pendingAlerts.length;
    if (rows.isEmpty && alerts == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 6, 4),
          child: Row(children: [
            Text(l.navComingUp.toUpperCase(),
                style: OnoteType.overline.quiet(context)),
            const Spacer(),
            InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              onTap: app.openPlanner,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(total > _max ? l.navSeeAll : l.navOpen,
                    style: OnoteType.caption.copyWith(color: scheme.primary)),
              ),
            ),
          ]),
        ),
        if (alerts > 0)
          InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: app.openPlanner,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 3, 12, 3),
              child: Row(children: [
                Icon(Icons.notifications_active_outlined,
                    size: OnoteIcon.sm, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      l.barRemindersWaiting(alerts),
                      overflow: TextOverflow.ellipsis,
                      style: OnoteType.small.copyWith(
                              fontWeight: FontWeight.w600,
                              color: scheme.primary)),
                ),
              ]),
            ),
          ),
        for (final it in rows)
          InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: () {
              if (it.pageId != null) {
                app.selectPage(it.pageId!);
              } else {
                app.openPlanner();
              }
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 3, 12, 3),
              child: Row(children: [
                Icon(_icon(it.kind),
                    size: OnoteIcon.sm,
                    color: _colour(it.kind, scheme, context.surfaces)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(it.title,
                      overflow: TextOverflow.ellipsis,
                      style: OnoteType.small.copyWith(
                              decoration: it.done
                                  ? TextDecoration.lineThrough
                                  : null)),
                ),
                const SizedBox(width: 6),
                Text(plannerWhenIn(L.of(context), it, now),
                    style: OnoteType.caption.copyWith(
                            color: bucketFor(it, now) == AgendaBucket.overdue
                                ? context.surfaces.danger
                                : context.surfaces.textSecondary)),
              ]),
            ),
          ),
      ],
    );
  }

  static IconData _icon(DatedKind k) => switch (k) {
        DatedKind.exam => Icons.flag_outlined,
        DatedKind.task => Icons.check_box_outline_blank,
        DatedKind.reminder => Icons.notifications_none,
        DatedKind.event => Icons.schedule,
      };

  static Color _colour(
          DatedKind k, ColorScheme scheme, OnoteSurfaces s) =>
      switch (k) {
        DatedKind.exam => OnoteColors.brass500,
        DatedKind.task => scheme.primary,
        DatedKind.reminder => OnoteColors.ink400,
        DatedKind.event => s.textSecondary,
      };
}

/// The collapsed navigator: a 44px rail that keeps every destination one
/// click away — expand, notebooks, Home, and a chip per section.
class _NavRail extends StatelessWidget {
  const _NavRail({required this.app, required this.dark});
  final AppState app;
  final bool dark;

  /// The navigator folded all the way: the arrow that opens one step, and the
  /// open notebook's sections as their rings (owner, 25 Nov).
  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final sections =
        app.nodes.where((n) => n.kind == NodeKind.section).toList();
    return Container(
      width: 44,
      color: context.surfaces.chrome2,
      child: Column(
        children: [
          const SizedBox(height: 4),
          IconTap(
            key: const ValueKey('nav-step-open'),
            icon: Icons.chevron_right,
            label: l.navShowPages,
            size: OnoteIcon.lg,
            width: 32,
            height: 30,
            onPressed: app.toggleNavCollapsed,
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 8),
              children: [
                for (final s in sections)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: Center(
                      child: Tooltip(
                        message: s.title,
                        child: InkWell(
                          mouseCursor: WidgetStateMouseCursor.clickable,
                          borderRadius: OnoteRadius.mdAll,
                          onTap: () => app.activateSection(s.id),
                          child: Container(
                            width: 32,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: app.activeSectionId == s.id
                                  ? _sectionColor(s.color, dark)
                                      .withValues(alpha: .18)
                                  : null,
                              borderRadius: OnoteRadius.mdAll,
                            ),
                            child: SectionMark(section: s),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatefulWidget {
  const _SectionHeader({
    super.key,
    required this.app,
    required this.section,
    required this.dark,
    required this.active,
  });
  final AppState app;
  final TreeNode section;
  final bool dark;
  final bool active;

  @override
  State<_SectionHeader> createState() => _SectionHeaderState();
}

class _SectionHeaderState extends State<_SectionHeader> {
  bool _renaming = false;

  /// Turn this row into a field. The menu's Rename and the double-click are
  /// the same gesture as far as the row is concerned.
  void _startRename() {
    if (mounted) setState(() => _renaming = true);
  }
  final _taps = _DoubleTapGate();
  Offset _downPos = Offset.zero; // last pointer-down, for long-press menus

  /// This row's place in the keyboard, handed to its `InkWell` so there is one
  /// focus node rather than two — see [_nodeDeleteKey].
  late final NavRowFocus _rowFocus = NavRowFocus(
      debugLabel: 'nav-section',
      onKeyEvent: (n, e) => _nodeDeleteKey(context, app, section, n, e));

  AppState get app => widget.app;
  TreeNode get section => widget.section;
  bool get dark => widget.dark;

  @override
  void initState() {
    super.initState();
    // A section that has just been made opens for its name to be typed over.
    if (app.sectionToRename == section.id) {
      app.sectionToRename = null;
      _renaming = true;
    }
  }

  @override
  void dispose() {
    _DropPill.hide();
    _rowFocus.dispose();
    super.dispose();
  }

  /// Where in the row a dragged SECTION hovers: the top and bottom quarters
  /// put it above or below, the middle joins the two. The same three places a
  /// dragged page has on a page row.
  _DropZone _zone = _DropZone.none;

  _DropZone _dropZoneAt(Offset globalOffset) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.height <= 0) {
      return _DropZone.into;
    }
    final y = box.globalToLocal(globalOffset).dy / box.size.height;
    if (y < 0.25) return _DropZone.before;
    if (y > 0.75) return _DropZone.after;
    return _DropZone.into;
  }

  bool _isSection(String id) => app.node(id)?.kind == NodeKind.section;

  /// A section of ANOTHER notebook, which this row can take in beside it.
  bool _isForeign(String id) => _sectionOutside(app, id, app.notebookId!);

  /// The half of the row the pointer is in: above or below.
  _DropZone _halfAt(Offset globalOffset) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.height <= 0) {
      return _DropZone.after;
    }
    return box.globalToLocal(globalOffset).dy < box.size.height / 2
        ? _DropZone.before
        : _DropZone.after;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // Two kinds of thing can be let go here. A PAGE dropped on a section is
    // moved into it (ORG-2); a SECTION dropped on one goes above or below it,
    // or, in the middle, is grouped with it.
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          app.node(d.data)?.kind == NodeKind.page ||
          (d.data != section.id && _isSection(d.data)) ||
          _isForeign(d.data),
      onMove: (d) {
        if (_isForeign(d.data)) {
          // From another notebook: above or below this row, by which half.
          final zone = _halfAt(d.offset);
          if (zone != _zone) setState(() => _zone = zone);
          final l = L.of(context);
          _DropPill.show(
              context,
              d.offset,
              zone == _DropZone.before ? l.dropMoveAbove : l.dropMoveBelow,
              Icons.drag_indicator);
          return;
        }
        if (!_isSection(d.data)) {
          _DropPill.show(context, d.offset, l.dropMoveToSection,
              Icons.drive_file_move_outlined);
          return;
        }
        final zone = _dropZoneAt(d.offset);
        if (zone != _zone) setState(() => _zone = zone);
        _DropPill.show(
            context,
            d.offset,
            switch (zone) {
              _DropZone.before => l.dropMoveAbove,
              _DropZone.after => l.dropMoveBelow,
              _ => section.parentId != null
                  ? l.dropMoveIntoGroup
                  : l.dropGroupTogether,
            },
            zone == _DropZone.before || zone == _DropZone.after
                ? Icons.drag_indicator
                : Icons.folder_outlined);
      },
      onLeave: (_) {
        _DropPill.hide();
        if (_zone != _DropZone.none) setState(() => _zone = _DropZone.none);
      },
      onAcceptWithDetails: (d) {
        _DropPill.hide();
        final zone = _zone;
        setState(() => _zone = _DropZone.none);
        if (_isForeign(d.data)) {
          _moveAcross(context, app, d.data, app.notebookId!,
              besideId: section.id, after: zone != _DropZone.before);
          return;
        }
        if (!_isSection(d.data)) {
          app.movePageToSection(d.data, section.id);
          return;
        }
        switch (zone) {
          case _DropZone.before:
            app.reorderNode(d.data, section.id, after: false);
          case _DropZone.after:
            app.reorderNode(d.data, section.id, after: true);
          case _DropZone.into:
          case _DropZone.none:
            app.groupSectionsTogether(d.data, section.id);
        }
      },
      builder: (ctx, cand, rej) {
        final over = cand.isNotEmpty;
        final sectionOver =
            over && (_isSection(cand.first!) || _isForeign(cand.first!));
        final edge = sectionOver &&
            (_zone == _DropZone.before || _zone == _DropZone.after);
        // The row lights up for a page dropped on it, and for a section
        // dropped on its middle: the two places letting go puts the thing
        // INSIDE it.
        final header = _header(context,
            target: over && !edge);
        if (_renaming) return header;
        // Section itself is draggable: into groups, and above or below others.
        final row = Draggable<String>(
          data: section.id,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: dragChip(context, section.title, Icons.folder_outlined),
          childWhenDragging: Opacity(opacity: .4, child: _header(context)),
          child: header,
        );
        if (!edge) return row;
        // The insertion line, the same one a page row draws.
        final line = Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: Theme.of(context).colorScheme.primary);
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (_zone == _DropZone.before) line,
          row,
          if (_zone == _DropZone.after) line,
        ]);
      },
    );
  }

  Widget _header(BuildContext context, {bool target = false}) {
    final pageTarget = target;
    final color = _sectionColor(section.color, dark);
    final scheme = Theme.of(context).colorScheme;
    final active = widget.active;
    // Plain 12px rows, not tracked small-caps: a narrow sections column has
    // to fit real course names, and the caps identity now lives on the pages
    // pane's header where there is room for it.
    final labelStyle = OnoteType.small.copyWith(
        fontWeight:
            (active || pageTarget) ? FontWeight.w600 : FontWeight.w400,
        fontStyle: pageTarget ? FontStyle.italic : FontStyle.normal,
        // The selected row is told apart by its tint and weight, not by
        // recolouring the name: the colour belongs to the section's ring.
        color: pageTarget
            ? scheme.primary
            : context.surfaces.textPrimary);
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      hoverColor: _hoverWash(dark),
      focusNode: _rowFocus,
      onFocusChange: (has) {
        if (has) _keyboardEnteredRow(app);
      },
      // No onDoubleTap — it deferred every click (see _DoubleTapGate).
      onTap: _renaming
          ? null
          : () {
              if (_taps.tap()) {
                setState(() => _renaming = true);
                return;
              }
              // The click is what aims the keyboard at this row; an InkWell
              // does not take focus on tap of its own accord.
              _rowFocus.requestFocus();
              app.activateSection(section.id);
            },
      onTapDown: (d) => _downPos = d.globalPosition,
      onSecondaryTapUp: (d) => showNodeMenu(context, app, section,
          canIndent: false,
          position: d.globalPosition,
          onRename: _startRename),
      onLongPress: () => showNodeMenu(context, app, section,
          canIndent: false, position: _downPos, onRename: _startRename),
      child: Container(
        decoration: pageTarget
            ? BoxDecoration(
                border: Border.all(color: scheme.primary, width: 1.5),
                borderRadius: OnoteRadius.mdAll,
                color: scheme.primary.withValues(alpha: .06))
            : active
                ? BoxDecoration(
                    color: color.withValues(alpha: .15),
                    borderRadius: OnoteRadius.mdAll)
                : null,
        padding: const EdgeInsets.fromLTRB(6, 7, 6, 7),
        child: Row(
          children: [
            const SizedBox(width: 4),
            SectionMark(section: section, plain: !app.sidebarIcons),
            const SizedBox(width: 8),
            Expanded(
              child: _renaming
                  ? _InlineRename(
                      initial: section.title,
                      style: labelStyle.copyWith(letterSpacing: 0),
                      onSubmit: (v) {
                        app.renameNode(section.id, v);
                        if (mounted) setState(() => _renaming = false);
                      },
                      onCancel: () {
                        if (mounted) setState(() => _renaming = false);
                      },
                    )
                  : Text(
                      section.title,
                      overflow: TextOverflow.ellipsis,
                      style: labelStyle,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Section · 2 days ago": what a recycle bin row is, and when it went in.
String _binLine(L l, String kind, int deletedAtMs) {
  final days = DateTime.now()
      .difference(DateTime.fromMillisecondsSinceEpoch(deletedAtMs))
      .inDays;
  final when = days <= 0
      ? l.countdownToday
      : days == 1
          ? l.countdownYesterday
          : l.countdownDaysAgo(days);
  return l.navBinItemLine(_binKind(l, kind), when);
}

String _binKind(L l, String kind) => switch (kind) {
      'page' => l.navBinKindPage,
      'section' => l.navBinKindSection,
      'notebook' => l.navBinKindNotebook,
      _ => l.navBinKindGroup,
    };

/// The recycle bin (ORG-7): restore or remove for good what was deleted from
/// the open notebook, and deleted notebooks. Things go for good on their own
/// after the retention window (swept when this opens).
///
/// A small panel that opens above [anchor] (the places row it came from), not
/// a dialog in the middle of the window: it is somewhere you glance into. The
/// main action on a row is **Restore**; removing for good is a small cross,
/// which asks first, as does **Empty**.
Future<void> showRecycleBin(BuildContext context, AppState app,
    {Rect? anchor}) async {
  await app.purgeExpiredTrash();
  if (!context.mounted) return;
  final size = MediaQuery.sizeOf(context);
  const width = 304.0;
  await showOnoteDialog<void>(
    context: context,
    growFrom: anchor == null ? null : Offset(anchor.left + 20, anchor.top),
    builder: (ctx) {
      final panel = _RecycleBinPanel(app: app, width: width);
      if (anchor == null) return Center(child: panel);
      final left = anchor.left.clamp(8.0, size.width - width - 8.0);
      return Stack(children: [
        Positioned(
          left: left,
          bottom: size.height - anchor.top + 4,
          child: panel,
        ),
      ]);
    },
  );
}

class _RecycleBinPanel extends StatefulWidget {
  const _RecycleBinPanel({required this.app, required this.width});
  final AppState app;
  final double width;

  @override
  State<_RecycleBinPanel> createState() => _RecycleBinPanelState();
}

class _RecycleBinPanelState extends State<_RecycleBinPanel> {
  AppState get app => widget.app;

  Future<bool> _sure(String body,
      {required String title, String? extra, String? confirm}) async {
    final l = L.of(context);
    final ok = await showOnoteDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(extra == null ? body : '$body\n\n$extra'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.commonCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: OnoteColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirm ?? l.navDeletePermanently),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _removeNotebook(NotebookRef nb) async {
    if (app.livesInSharedFolder(nb.id)) {
      final choice = await askSharedRemoval(context, nb,
          service: app.cloudNameOf(nb.id),
          backups: app.backupsToDeleteWith(nb.id));
      if (choice == SharedRemoval.cancel) return;
      if (choice == SharedRemoval.everywhere) {
        await app.purgeNotebookEverywhere(nb.id);
      } else {
        await app.purgeNotebook(nb.id);
      }
    } else {
      final l = L.of(context);
      final ok = await _confirmPurgeNotebook(context, nb, caveat: [
        if (backupsGoTooLine(l, app.backupsToDeleteWith(nb.id)) case final b?) b,
        if (app.purgeCaveat(nb.id, l) case final c?) c,
      ].join('\n\n'));
      if (!ok) return;
      await app.purgeNotebook(nb.id);
    }
    if (mounted) setState(() {});
  }

  Future<void> _empty(List<NotebookRef> notebooks,
      List<({String id, String kind, String title, int deletedAt})> items) async {
    final l = L.of(context);
    final shared = notebooks.any((n) => app.livesInSharedFolder(n.id));
    // Backups go with the notebooks that are deleted for good, which is every
    // one not in a cloud folder (those are only taken off this device).
    final backups = notebooks.any((n) =>
        !app.livesInSharedFolder(n.id) &&
        app.backupsToDeleteWith(n.id).count > 0);
    final extra = [
      if (backups) l.binEmptyBackupsToo,
      if (shared) l.navBinEmptySharedNote,
    ];
    final ok = await _sure(l.navBinEmptyBody,
        title: l.navBinEmptyTitle,
        extra: extra.isEmpty ? null : extra.join('\n\n'),
        confirm: l.navBinEmptyAction);
    if (!ok) return;
    for (final it in items) {
      app.purgeDeleted(it.id);
    }
    // A notebook in a shared folder is taken off this computer only: the same
    // default as removing it from here by hand, and the note above says so.
    for (final nb in notebooks) {
      await app.purgeNotebook(nb.id);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final notebooks = app.trashedNotebooks;
    final items = app.deletedNodes();
    final empty = notebooks.isEmpty && items.isEmpty;
    final retention = app.recycleRetentionDays;
    final maxH = MediaQuery.sizeOf(context).height * .6;
    return Material(
      color: s.raised,
      elevation: 8,
      borderRadius: OnoteRadius.lgAll,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: widget.width, minWidth: widget.width, maxHeight: maxH),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
              child: Row(children: [
                Expanded(
                  child: Text(l.navRecycleBin,
                      style: OnoteType.small.copyWith(
                              fontWeight: FontWeight.w600)),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                      minimumSize: const Size(0, 24),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      foregroundColor: s.textSecondary),
                  onPressed: empty ? null : () => _empty(notebooks, items),
                  child: Text(l.navBinEmptyAction,
                      style: OnoteType.small),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(l.navBinRetention(retention),
                  style: OnoteType.caption.copyWith(color: s.textSecondary)),
            ),
            Divider(height: 1, color: s.border),
            if (empty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l.navBinEmpty,
                    style: OnoteType.small.copyWith(color: s.textSecondary)),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: [
                    for (final nb in notebooks)
                      _BinRow(
                        icon: Icons.menu_book_outlined,
                        title: nb.title,
                        line: _binLine(l, 'notebook', nb.deletedAt ?? 0),
                        onRestore: () async {
                          await app.restoreNotebook(nb.id);
                          if (mounted) setState(() {});
                        },
                        onForever: () => _removeNotebook(nb),
                      ),
                    for (final it in items)
                      _BinRow(
                        icon: it.kind == 'page'
                            ? Icons.description_outlined
                            : it.kind == 'section'
                                ? Icons.folder_outlined
                                : Icons.topic_outlined,
                        title: it.title,
                        line: app.deletedAfterPurgeElsewhere(it.id)
                            ? l.navBinItemKept(_binKind(l, it.kind))
                            : _binLine(l, it.kind, it.deletedAt),
                        onRestore: () async {
                          await app.restoreDeleted(it.id);
                          if (mounted) setState(() {});
                        },
                        onForever: () async {
                          final name =
                              it.title.isEmpty ? l.navUntitled : it.title;
                          if (await _sure(l.navBinDeleteOneBody,
                              title: l.navDeleteForeverTitle(name))) {
                            app.purgeDeleted(it.id);
                            if (mounted) setState(() {});
                          }
                        },
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One thing in the recycle bin: what it is and when it went in, a **Restore**
/// that does what it says, and a small cross that only turns red when the
/// pointer reaches for it.
class _BinRow extends StatefulWidget {
  const _BinRow({
    required this.icon,
    required this.title,
    required this.line,
    required this.onRestore,
    required this.onForever,
  });
  final IconData icon;
  final String title;
  final String line;
  final VoidCallback onRestore;
  final VoidCallback onForever;

  @override
  State<_BinRow> createState() => _BinRowState();
}

class _BinRowState extends State<_BinRow> {
  bool _overCross = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
      child: Row(children: [
        Icon(widget.icon, size: OnoteIcon.sm, color: s.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title.isEmpty ? l.navUntitled : widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OnoteType.ui.copyWith(fontWeight: FontWeight.w500)),
              Text(widget.line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OnoteType.caption.copyWith(color: s.textSecondary)),
            ],
          ),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(
              minimumSize: const Size(0, 26),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              foregroundColor: scheme.primary),
          icon: const Icon(Icons.restore_from_trash_outlined, size: OnoteIcon.sm),
          label: Text(l.navRestore, style: OnoteType.small),
          onPressed: widget.onRestore,
        ),
        MouseRegion(
          onEnter: (_) => setState(() => _overCross = true),
          onExit: (_) => setState(() => _overCross = false),
          child: Tooltip(
            message: l.navDeletePermanently,
            child: InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              borderRadius: OnoteRadius.mdAll,
              onTap: widget.onForever,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                    color: _overCross ? s.border.withValues(alpha: .7) : null,
                    borderRadius: OnoteRadius.mdAll),
                child: Icon(Icons.close,
                    size: OnoteIcon.sm,
                    color: _overCross ? context.surfaces.danger : s.textSecondary),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

Future<bool> _confirmPurgeNotebook(BuildContext context, NotebookRef nb,
    {String? caveat}) async {
  final ok = await showOnoteDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(L.of(ctx).navDeleteForeverTitle(nb.title)),
      content: Text([
        L.of(ctx).navBinDeleteNotebookBody,
        if (caveat != null && caveat.isNotEmpty) caveat,
      ].join('\n\n')),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(L.of(ctx).commonCancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: OnoteColors.danger),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(L.of(ctx).navDeletePermanently),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Inline rename field (§7a: rename is a direct-manipulation action, no
/// dialog). Autofocuses, selects all, commits on Enter or blur, cancels on
/// Escape or an empty/unchanged value.
class _InlineRename extends StatefulWidget {
  const _InlineRename({
    required this.initial,
    required this.style,
    required this.onSubmit,
    required this.onCancel,
    this.mayBeEmpty = false,
  });
  final String initial;

  /// Emptying the field is an answer (a divider without a label), rather than
  /// a slip that keeps the old name.
  final bool mayBeEmpty;
  final TextStyle style;
  final ValueChanged<String> onSubmit;
  final VoidCallback onCancel;

  @override
  State<_InlineRename> createState() => _InlineRenameState();
}

class _InlineRenameState extends State<_InlineRename> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);
  late final FocusNode _focus = FocusNode(onKeyEvent: (_, e) {
    if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
      _cancel();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  });
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Same hazard as the page title: this field is opened by a click and
      // can only ask once it exists, so it asks through `claimKeyboard` to
      // stop a standing claim on the canvas taking the keyboard back.
      claimKeyboard(_focus);
      _c.selection =
          TextSelection(baseOffset: 0, extentOffset: _c.text.length);
    });
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  void _commit() {
    if (_done) return;
    _done = true;
    final v = _c.text.trim();
    if ((v.isNotEmpty || widget.mayBeEmpty) && v != widget.initial) {
      widget.onSubmit(v);
    } else {
      widget.onCancel();
    }
  }

  void _cancel() {
    if (_done) return;
    _done = true;
    widget.onCancel();
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: _c,
      focusNode: _focus,
      style: widget.style,
      cursorColor: scheme.primary,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        border: OutlineInputBorder(
          borderRadius: OnoteRadius.mdAll,
          borderSide: BorderSide(color: scheme.primary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: OnoteRadius.mdAll,
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
      ),
      onSubmitted: (_) => _commit(),
    );
  }
}

/// A floating label used as drag feedback in the navigator.
Widget dragChip(BuildContext context, String label, IconData icon) {
  return Material(
    color: Colors.transparent,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: OnoteRadius.lgAll,
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: OnoteIcon.sm, color: Colors.white),
        const SizedBox(width: 6),
        Text(label,
            style: OnoteType.small.copyWith(color: Colors.white)),
      ]),
    ),
  );
}

/// What dropping at the current pointer position would do (ORG-2).
enum _DropZone { none, before, into, after }

class _PageTile extends StatefulWidget {
  const _PageTile({
    super.key,
    required this.app,
    required this.page,
    this.hasChildren = false,
    this.collapsed = false,
  });
  final AppState app;
  final TreeNode page;
  final bool hasChildren;
  final bool collapsed;

  @override
  State<_PageTile> createState() => _PageTileState();
}

class _PageTileState extends State<_PageTile> {
  bool _renaming = false;

  /// The page the field was opened for. The title typed belongs to it whatever
  /// this row shows by the time Enter is pressed (#84).
  String? _renamingId;

  /// Turn this row into a field. The menu's Rename and the double-click are
  /// the same gesture as far as the row is concerned.
  void _startRename() {
    _renamingId = page.id;
    if (mounted) setState(() => _renaming = true);
  }
  final _taps = _DoubleTapGate();
  Offset _downPos = Offset.zero; // last pointer-down, for long-press menus

  /// This row's place in the keyboard, handed to its `InkWell` so there is one
  /// focus node rather than two — see [_nodeDeleteKey].
  late final NavRowFocus _rowFocus = NavRowFocus(
      debugLabel: 'nav-page',
      onKeyEvent: (n, e) => _nodeDeleteKey(context, app, page, n, e));

  AppState get app => widget.app;
  TreeNode get page => widget.page;

  @override
  void dispose() {
    _DropPill.hide();
    _rowFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Drop a page ONTO this page → make it a subpage (ORG-6).
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          (d.data != page.id && app.node(d.data)?.kind == NodeKind.page) ||
          _isPageDivider(app, d.data, page),
      onMove: (d) {
        final divider = d.data.startsWith(_pageDivider);
        // Which third of the tile the pointer is over decides the gesture:
        // edges reorder, middle nests. Tracked on move so the affordance can
        // show what the drop will do BEFORE the user commits (ORG-2).
        var zone = _dropZoneAt(d.offset);
        // A divider cannot go into a page: over the middle it goes above.
        if (divider && zone == _DropZone.into) zone = _DropZone.before;
        if (zone != _zone) setState(() => _zone = zone);
        if (divider) return;
        final l = L.of(context);
        _DropPill.show(
            context,
            d.offset,
            switch (zone) {
              _DropZone.before => l.dropMoveAbove,
              _DropZone.after => l.dropMoveBelow,
              _ => l.navMenuMakeSubpage,
            },
            switch (zone) {
              _DropZone.before || _DropZone.after => Icons.drag_indicator,
              _ => Icons.subdirectory_arrow_right,
            });
      },
      onLeave: (_) {
        _DropPill.hide();
        setState(() => _zone = _DropZone.none);
      },
      onAcceptWithDetails: (d) {
        _DropPill.hide();
        final zone = _zone;
        setState(() => _zone = _DropZone.none);
        if (d.data.startsWith(_pageDivider)) {
          app.movePageDivider(d.data.substring(_pageDivider.length), page.id,
              after: zone == _DropZone.after);
          return;
        }
        switch (zone) {
          case _DropZone.before:
            app.reorderNode(d.data, page.id, after: false);
          case _DropZone.after:
            app.reorderNode(d.data, page.id, after: true);
          case _DropZone.into:
          case _DropZone.none:
            app.makeSubpageOf(d.data, page.id);
        }
      },
      builder: (ctx, cand, rej) {
        final active = cand.isNotEmpty;
        final tile = _tile(context,
            subpageTarget: active && _zone == _DropZone.into);
        if (active && (_zone == _DropZone.before || _zone == _DropZone.after)) {
          // An insertion line, the universal "it will land here" signal.
          final line = Container(
            height: 2,
            color: Theme.of(context).colorScheme.primary,
          );
          return Column(mainAxisSize: MainAxisSize.min, children: [
            if (_zone == _DropZone.before) line,
            tile,
            if (_zone == _DropZone.after) line,
          ]);
        }
        // Don't wrap in a Draggable while renaming — the text field needs the
        // pointer for caret placement and selection.
        if (_renaming) return tile;
        return Draggable<String>(
          data: page.id,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: dragChip(context, page.title, Icons.description_outlined),
          childWhenDragging: Opacity(opacity: .4, child: _tile(context)),
          child: tile,
        );
      },
    );
  }

  /// Where in the tile a drag currently hovers.
  _DropZone _zone = _DropZone.none;

  /// Edges reorder, middle nests. A quarter each end is enough to hit without
  /// making nesting hard to reach.
  _DropZone _dropZoneAt(Offset globalOffset) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return _DropZone.into;
    final local = box.globalToLocal(globalOffset);
    final h = box.size.height;
    if (h <= 0) return _DropZone.into;
    if (local.dy < h * 0.25) return _DropZone.before;
    if (local.dy > h * 0.75) return _DropZone.after;
    return _DropZone.into;
  }

  Widget _tile(BuildContext context, {bool subpageTarget = false}) {
    final scheme = Theme.of(context).colorScheme;
    final selected = app.pageId == page.id;
    final labelStyle = OnoteType.ui.copyWith(
        fontStyle: subpageTarget ? FontStyle.italic : FontStyle.normal,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        color: selected || subpageTarget ? scheme.primary : null);
    return Material(
      color:
          selected ? scheme.primary.withValues(alpha: .10) : Colors.transparent,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        focusNode: _rowFocus,
        onFocusChange: (has) {
          if (has) _keyboardEnteredRow(app);
        },
        // No onDoubleTap — it deferred every click (see _DoubleTapGate).
        onTap: _renaming
            ? null
            : () {
                if (_taps.tap()) {
                  _startRename();
                  return;
                }
                // The click is what aims the keyboard at this row; an InkWell
                // does not take focus on tap of its own accord.
                _rowFocus.requestFocus();
                app.selectPage(page.id);
              },
        onTapDown: (d) => _downPos = d.globalPosition,
        onSecondaryTapUp: (d) => showNodeMenu(context, app, page,
            canIndent: true,
            position: d.globalPosition,
            onRename: _startRename),
        onLongPress: () => showNodeMenu(context, app, page,
            canIndent: true, position: _downPos, onRename: _startRename),
        child: Container(
          decoration: subpageTarget
              ? BoxDecoration(
                  border: Border.all(color: scheme.primary, width: 1.5),
                  borderRadius: OnoteRadius.mdAll,
                  color: scheme.primary.withValues(alpha: .06))
              : null,
          padding: EdgeInsets.only(
              left: 8.0 + page.level * 15, right: 4, top: 6, bottom: 6),
          child: Row(
            children: [
              // Collapse chevron (only when the page has subpages)
              SizedBox(
                width: 16,
                child: widget.hasChildren
                    ? InkWell(
                        mouseCursor: WidgetStateMouseCursor.clickable,
                        onTap: () => app.togglePageCollapsed(page.id),
                        child: _FoldCaret(open: !widget.collapsed),
                      )
                    : null,
              ),
              PageMark(
                  page: page, selected: selected, plain: !app.sidebarIcons),
              const SizedBox(width: 7),
              Expanded(
                child: _renaming
                    ? _InlineRename(
                        initial: page.title,
                        style: labelStyle,
                        onSubmit: (v) {
                          app.renameNode(_renamingId ?? page.id, v);
                          if (mounted) setState(() => _renaming = false);
                        },
                        onCancel: () {
                          if (mounted) setState(() => _renaming = false);
                        },
                      )
                    : Text(
                        page.title,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(
      {required this.icon,
      required this.text,
      required this.actionLabel,
      required this.onAction});
  final IconData icon;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: OnoteIcon.xl, color: context.surfaces.textSecondary),
          const SizedBox(height: 8),
          Text(text,
              textAlign: TextAlign.center,
              style: OnoteType.small.quiet(context)),
          const SizedBox(height: 10),
          FilledButton.tonal(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

/// One entry in the pop-out node menu (mirrors the canvas context menus).
/// The class key (`<org>/<space>`) when the open notebook is a team's material
/// and this person leads the team, else null.
String? _handOutSpace(AppState app) {
  if (!Features.classes) return null;
  final nb = app.notebookId;
  final info = nb == null ? null : app.classInfoOf(nb);
  if (info == null || info.kind != 'material') return null;
  return app.classSpace(info.spaceKey)?.lead == true ? info.spaceKey : null;
}

/// The team's key when the open notebook is this person's own work in a team they are a member of (not a lead),
/// where a page can be sent to a lead for review; else null.
String? _reviewSpace(AppState app) {
  if (!Features.classes) return null;
  final nb = app.notebookId;
  final info = nb == null ? null : app.classInfoOf(nb);
  if (info == null || info.kind != 'part') return null;
  final space = app.classSpace(info.spaceKey);
  return space != null && !space.lead && !space.ended ? info.spaceKey : null;
}

PopupMenuItem<String> _nodeItem(String v, IconData icon, String label,
    {bool danger = false}) {
  return PopupMenuItem<String>(
    value: v,
    height: 36,
    child: Builder(builder: (context) {
      final color = danger ? context.surfaces.danger : null;
      return Row(children: [
        Icon(icon, size: OnoteIcon.sm, color: color),
        const SizedBox(width: 10),
        // **Expanded, like the canvas menu this claims to mirror.** A bare
        // `Text` here sizes to its content, and a popup menu is narrower than
        // the longest label in this menu ("Sort pages by last edited", and the
        // exam row carries a date) — so the row overflowed by up to 98px, which
        // is a layout error Flutter paints a striped banner over. It went
        // unnoticed because nothing opened this menu in a test until
        // `node_menu_rename_test.dart` did.
        Expanded(
          child: Text(label,
              overflow: TextOverflow.ellipsis,
              style: OnoteType.ui.copyWith(color: color)),
        ),
      ]);
    }),
  );
}

// ── Delete from the keyboard ──────────────────────────────────────────────
//
// Eric: "Pressing 'Del' when clicking on a page or group doesnt delete it -
// only way to delete is right click and press delete." Kept beside
// [showNodeMenu] on purpose: these are two routes to one soft delete, and
// they drift apart the moment they stop being read together.

/// A focus node belonging to the navigator: a row, or the pane behind the
/// rows.
///
/// The type IS the signal. The shell needs to know "is the keyboard aimed at
/// the tree right now" so that clicking the toolbar can stand a section row
/// down without standing a TEXT FIELD down — and standing text fields down is
/// not survivable, because a toolbar button that took focus from the
/// paragraph would close the editor it was about to format. Asking the type
/// answers exactly that question, where a name or a flag on AppState would be
/// a second thing to keep true.
class NavRowFocus extends FocusNode {
  NavRowFocus({super.debugLabel, super.onKeyEvent, super.skipTraversal});
}

/// The navigator's background: clicking it aims a bare Delete at THE PAGE YOU
/// ARE ON, and — the half that matters — takes the aim off whichever row had
/// it.
///
/// Reported: *"if i click a page it deletes that page, but if i click
/// elsewhere (i.e. in the bar not on a page ...) it will delete the section,
/// it should delete the page here and only delete a section if i manually
/// click on it then press delete"*. Clicking a row focuses it
/// ([_nodeDeleteKey]) and nothing ever took that focus back, so a click on
/// empty space left the keyboard still pointed at a section the user had
/// stopped thinking about — and focus is invisible here, so there was nothing
/// on screen to say which row was armed. A whole section went on one keypress.
///
/// The pointer-down is what re-aims: a row's own `InkWell` claims focus on
/// TAP, which lands after this, so clicking a row still wins and a section is
/// still deleted by clicking that section and pressing Delete. Only clicks
/// that hit no row end up here.
class _NavPaneKeys extends StatefulWidget {
  const _NavPaneKeys({required this.app, required this.child});
  final AppState app;
  final Widget child;

  @override
  State<_NavPaneKeys> createState() => _NavPaneKeysState();
}

class _NavPaneKeysState extends State<_NavPaneKeys> {
  late final NavRowFocus _pane = NavRowFocus(
      debugLabel: 'nav-pane', skipTraversal: true, onKeyEvent: _onKey);

  AppState get app => widget.app;

  @override
  void dispose() {
    _pane.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey != LogicalKeyboardKey.delete &&
        e.logicalKey != LogicalKeyboardKey.backspace) {
      return KeyEventResult.ignored;
    }
    // The search field lives in this subtree, and a row sits above its own
    // rename field — the same trap [_textFieldHasKeyboard] was written for.
    if (_textFieldHasKeyboard()) return KeyEventResult.ignored;
    final page = app.node(app.pageId);
    if (page == null) return KeyEventResult.ignored;
    if (app.protectionFor(page.id) != null || app.isLocked(page.id)) {
      ScaffoldMessenger.of(context).showToast(SnackBar(
          content: Text(L.of(context).navLockedCannotDelete(page.title))));
      return KeyEventResult.handled;
    }
    _deleteFromPane(page);
    return KeyEventResult.handled;
  }

  Future<void> _deleteFromPane(TreeNode page) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = L.of(context);
    await app.deleteNode(page.id);
    if (app.node(page.id) != null) return;
    showDeletedSnackBar(messenger, l, app, page);
  }

  bool _insideEditable(PointerDownEvent e) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, e.position, e.viewId);
    return result.path.any((h) => h.target is RenderEditable);
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) {
          // A click inside a field being typed in (the inline rename) is
          // editing, not leaving: taking focus here closed it (#50). A click
          // anywhere else still takes focus, which is what ends a rename.
          if (_insideEditable(e)) return;
          _pane.requestFocus();
        },
        child: Focus(focusNode: _pane, child: widget.child),
      );
}

/// The keyboard's answer to right-click ▸ Delete, for the row that holds focus.
///
/// **Why focus, and not a `selectedNodeId` on [AppState].** The navigator had
/// no notion of "the row you are on": a page row highlights off `app.pageId`
/// and section and group rows carried no selection state at all. A field on
/// [AppState] would be a second source of truth to invalidate on every delete,
/// notebook switch and tree reload — and it still would not say whether the
/// KEYBOARD is aimed here rather than at the canvas. Flutter's focus answers
/// both questions, every row is already an `InkWell` carrying a focus node, and
/// hanging the handler off that node is the shape [_InlineRename] already uses.
///
/// **No confirmation**, because right-click ▸ Delete does not confirm either
/// and two routes to the same recoverable action must not disagree about how
/// dangerous it is — `AppState.deleteNode` soft-deletes into the 30-day recycle
/// bin. The snackbar is the acknowledgement instead: a whole page leaving the
/// tree on one keystroke with nothing said is the failure to avoid.
KeyEventResult _nodeDeleteKey(BuildContext context, AppState app, TreeNode node,
    FocusNode row, KeyEvent e) {
  if (e is! KeyDownEvent) return KeyEventResult.ignored;
  // Both keys, because the key people reach for depends on the keyboard in
  // front of them: Del on Windows and Linux, Backspace on a Mac laptop, which
  // has no Del at all. A `KeyRepeatEvent` is not a `KeyDownEvent`, so holding
  // the key down does not walk the list deleting everything under it.
  if (e.logicalKey != LogicalKeyboardKey.delete &&
      e.logicalKey != LogicalKeyboardKey.backspace) {
    return KeyEventResult.ignored;
  }
  if (_textFieldHasKeyboard()) return KeyEventResult.ignored;
  // A passcode is a standing "not by accident" mark on this node. The menu
  // still offers Delete on a locked one — that is aimed, you opened a menu and
  // chose the red row — but a bare Del is precisely the slip a passcode exists
  // to catch, on a row that may have been clicked only to look at it. Both
  // halves matter: [AppState.protectionFor] is a passcode ON this node, and
  // [AppState.isLocked] catches a page sitting inside a section that is still
  // locked.
  if (app.protectionFor(node.id) != null || app.isLocked(node.id)) {
    ScaffoldMessenger.of(context).showToast(SnackBar(
        content: Text(L.of(context).navLockedCannotDelete(node.title))));
    return KeyEventResult.handled;
  }
  _deleteNodeFromKey(context, app, node, row);
  return KeyEventResult.handled;
}

/// Move a notebook to the recycle bin from the navigator (right-click ▸
/// Delete, or the Delete key with the notebook row clicked).
///
/// The same promise a section makes: no question, a notice with **Undo**, and
/// 30 days in the bin. The one exception is a notebook that lives in a shared
/// folder, which asks first in the words the details window uses, because the
/// other devices keep their copy. The last notebook cannot go (there is always
/// somewhere to be), and says so.
Future<void> moveNotebookToBin(
    BuildContext context, AppState app, NotebookRef nb) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = L.of(context);
  if (app.orderedNotebooks.length <= 1) {
    messenger.showToast(SnackBar(content: Text(l.nbdOnlyNotebook)));
    return;
  }
  if (app.livesInSharedFolder(nb.id)) {
    final service = app.syncStatus(nb.id).folder?.name ?? l.nbdYourCloud;
    final ok = await confirmAction(context,
        title: l.nbdBinTitle(nb.title),
        body: l.nbdBinBodyShared(app.recycleRetentionDays, service),
        confirm: l.nbMoveToBin,
        danger: true);
    if (!ok) return;
  }
  final wasOpen = nb.id == app.notebookId;
  if (!await app.deleteNotebook(nb.id)) {
    messenger.showToast(SnackBar(
        content: Text(app.deleteWasUnsent
            ? l.nbdRefuseUnsentServer(
                app.serverOrgName(nb.id) ?? l.serverHeading)
            : l.nbdOnlyNotebook)));
    return;
  }
  // After the switch, which would otherwise clear it: Ctrl+Z brings it back.
  app.pushNotebookUndo(nb.id, wasOpen: wasOpen);
  messenger.hideCurrentSnackBar();
  messenger.showToast(SnackBar(
    content: Text(l.navMovedToBin(nb.title)),
    action: SnackBarAction(
        label: l.navUndo, onPressed: () => app.undoNotebookDelete(nb.id)),
  ));
}

/// "Moved X to the recycle bin" with an **Undo** beside it, for every route
/// that deletes a node.
///
/// Short on purpose. It used to read "Deleted “X” — restore it from the
/// recycle bin", which is a sentence asking you to go and find something at
/// the moment you have just realised you did not mean to do it. The button
/// puts it straight back, and Ctrl+Z now does the same
/// ([AppState.pushNodeUndo]), so the sentence has nothing left to explain.
void showDeletedSnackBar(
    ScaffoldMessengerState messenger, L l, AppState app, TreeNode node) {
  final title = node.title.isEmpty ? l.navUntitled : node.title;
  messenger.hideCurrentSnackBar();
  final toast = messenger.showToast(SnackBar(
    content: Text(l.navMovedToBin(title)),
    action: SnackBarAction(
        label: l.navUndo, onPressed: () => app.undoNodeDelete(node.id)),
  ));
  // Ctrl+Z (or anything else that brings the thing back) leaves a button on
  // screen offering to do what has already been done. Close the notice the
  // moment the node is in the tree again. Armed only once it has been seen
  // gone, so a caller that shows this a beat before the delete lands is safe.
  var wasGone = app.node(node.id) == null;
  void watch() {
    final back = app.node(node.id) != null;
    if (!back) {
      wasGone = true;
    } else if (wasGone) {
      toast.close();
    }
  }

  app.addListener(watch);
  toast.closed.whenComplete(() => app.removeListener(watch));
}

Future<void> _deleteNodeFromKey(BuildContext context, AppState app,
    TreeNode node, FocusNode row) async {
  final messenger = ScaffoldMessenger.of(context);
  // Taken BEFORE the await below: by the time the delete returns, this row's
  // element may be gone and its context no good for a lookup.
  final deleted = L.of(context);
  // Hand the keyboard on BEFORE this row is destroyed, and before the await:
  // once the tile leaves the tree its focus node is detached and focus falls
  // back to the root scope, leaving the navigator keyboard-dead until the next
  // mouse click. Downwards, because that is where a file explorer leaves you
  // and it puts the row that slid up into this one's place under the keyboard.
  row.nextFocus();
  await app.deleteNode(node.id);
  // Ask the TREE whether it went, rather than assuming the keypress did
  // something. `deleteNode` returns without doing anything on a read-only
  // notebook (see [AppState.notebookIsReadOnly]), and "Deleted X" while X is
  // still sitting in the list is worse than saying nothing at all.
  if (app.node(node.id) != null) return;
  showDeletedSnackBar(messenger, deleted, app, node);
}

/// Is a TEXT FIELD holding the keyboard?
///
/// The gate that keeps Del and Backspace out of the inline rename. A row sits
/// ABOVE its own rename field in the focus chain and Flutter walks that chain
/// upwards from the focused node — so a row's handler runs BEFORE the text
/// editing shortcuts, which live at the `WidgetsApp` root above the whole
/// navigator. Without this, backspacing a typo out of a page's new name deleted
/// the page.
///
/// The same rule the shell stands its own bare keys down on
/// (`AppShell._editableFocused`), minus that one's `MathField` arm: no equation
/// field is ever built inside the navigator.
bool _textFieldHasKeyboard() {
  final ctx = FocusManager.instance.primaryFocus?.context;
  if (ctx == null) return false;
  if (ctx.widget is EditableText) return true;
  var found = false;
  ctx.visitAncestorElements((el) {
    if (el.widget is EditableText) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

/// The keyboard has just landed on a navigator row.
///
/// Clearing the page's block selection is what stops ONE Del deleting TWO
/// things. The shell's global Delete handler (`app_shell.dart`) runs before
/// focus dispatch and cannot see that the navigator now owns the key, so with a
/// block still selected — click a block, click the header of the section you
/// are already in, press Del — the block AND the section both went. Clicking a
/// PAGE row never showed it, because `selectPage` clears the selection on the
/// way past; a section or group row does not go near it.
void _keyboardEnteredRow(AppState app) {
  if (app.selectedIds.isNotEmpty) app.select(null);
}

/// Pop-out node menu (§7a.1): a compact menu anchored at the pointer, focused
/// on actions that can *only* be done here — reorder and structural moves.
///
/// **Rename is here too, despite also being inline.** It used to be left out
/// on the grounds that double-clicking the title already does it, which is
/// true and was not enough: a right-click menu is where people look for "what
/// can I do to this thing", and an action missing from it reads as an action
/// that does not exist. It is first in the list because it is the one most
/// often wanted.
///
/// [onRename] turns the row itself into a field rather than opening a dialog,
/// which is the same thing the double-click does — the row owns that state, so
/// the menu asks it rather than reaching for it. Required, so a new kind of
/// row cannot quietly ship without it.
/// **Right-click on the empty part of a list: make something.** #43.
///
/// *"OneNote has a menu when you right-click in the section list — New
/// Section, New Section Group, New Notebook…, Open Notebook… — and it is
/// tidier."* Right-clicking empty space did nothing at all, in either list,
/// so the menu people's hands already reach for was not there. The plus
/// buttons stay: folding them into this would put a click in front of the
/// commonest action, and this is a second route, not a replacement.
///
/// [section] is the section whose pages are showing; New page is offered only
/// when there is one, and it goes there.
Future<void> showNavCreateMenu(BuildContext context, AppState app,
    {required Offset position, TreeNode? section}) async {
  final l = L.of(context);
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final action = await showMenu<String>(
    context: context,
    position: RelativeRect.fromLTRB(
      position.dx,
      position.dy,
      overlay == null ? position.dx : overlay.size.width - position.dx,
      position.dy,
    ),
    items: [
      if (section != null) ...[
        _nodeItem('page', Icons.note_add_outlined, l.navMenuNewPage),
        // The page list is where the pages are sorted (owner, 1 Dec).
        _nodeItem('sortaz', Icons.sort_by_alpha, l.navMenuSortAZ),
        _nodeItem('sortdate', Icons.schedule, l.navMenuSortEdited),
        const PopupMenuDivider(),
      ],
      _nodeItem('section', Icons.add_box_outlined, l.navNewSection),
      _nodeItem('group', Icons.create_new_folder_outlined, l.navNewSectionGroup),
      const PopupMenuDivider(),
      _nodeItem('notebook', Icons.menu_book_outlined, l.nbNewTitle),
      _nodeItem('open', Icons.folder_open_outlined, l.openFolderTitle),
    ],
  );
  if (!context.mounted) return;
  switch (action) {
    case 'page':
      await app.addPage(sectionId: section!.id);
    case 'sortaz':
      app.sortSection(section!.id, byTitle: true);
    case 'sortdate':
      app.sortSection(section!.id, byTitle: false);
    case 'section':
      await app.addSection(nameIt: true);
    case 'group':
      app.addSectionGroup();
    case 'notebook':
      await createNotebookFromPrompt(context, app);
    case 'open':
      if (messenger != null) {
        await openNotebookFromFolder(context, app, messenger: messenger);
      }
  }
}

/// The empty part of a navigator list, made to answer a right-click with
/// [showNavCreateMenu]. A row inside still answers with its own menu: the
/// row's recogniser is the deeper one, so it wins the press. Not a long press
/// as well, which would race the rows' touch drag to reorder; a touch screen
/// has the plus buttons.
class _CreateOnEmpty extends StatelessWidget {
  const _CreateOnEmpty({required this.app, this.section, required this.child});

  final AppState app;
  final TreeNode? section;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onSecondaryTapUp: (d) => showNavCreateMenu(context, app,
            position: d.globalPosition, section: section),
        child: child,
      );
}

/// The *Move to group* choice that makes a new group: not an id any group can
/// have.
const _kNewGroup = '+new-group';

/// What the icon and colour panel changes for a section or a page.
IconColourTarget iconTargetFor(AppState app, TreeNode node) {
  final isPage = node.kind == NodeKind.page;
  return IconColourTarget(
    // An older colour is not offered again, but one still worn is shown.
    colours: [
      if (isPage) null,
      if (isLegacySectionColor(node.color)) node.color,
      ...AppState.sectionColorTokens,
    ],
    colour: () {
      final c = app.node(node.id)?.color;
      return isPage ? c : pickerTokenFor(c);
    },
    setColour: (c) => app.setNodeColor(node.id, c),
    icon: () => app.node(node.id)?.icon,
    setIcon: (i) => app.setNodeIcon(node.id, i),
    own: (c) => isPage
        ? Icon(
            node.level == 0
                ? Icons.description_outlined
                : Icons.subdirectory_arrow_right,
            size: OnoteIcon.lg,
            color: c)
        : SectionRing(color: c, size: 18),
  );
}

Future<void> showNodeMenu(BuildContext context, AppState app, TreeNode node,
    {required bool canIndent,
    required Offset position,
    required VoidCallback onRename}) async {
  final l = L.of(context);
  final isPage = node.kind == NodeKind.page;
  final isSection = node.kind == NodeKind.section;
  final isGroup = node.kind == NodeKind.sectionGroup;
  final overlay =
      Overlay.of(context).context.findRenderObject() as RenderBox?;
  final action = await showMenu<String>(
    context: context,
    position: RelativeRect.fromLTRB(
      position.dx,
      position.dy,
      overlay == null ? position.dx : overlay.size.width - position.dx,
      position.dy,
    ),
    items: [
      _nodeItem('rename', Icons.edit_outlined, l.navMenuRename),
      // The mark is the obvious thing to right-click, so this is near the top.
      if (isPage || isSection)
        _nodeItem('look', Icons.palette_outlined, l.navIconAndColour),
      // Beside Rename rather than down with print and PDF: these two are the
      // things you do to the page ITSELF, and everything below is about where
      // it sits or what comes out of it. Pages only — duplicating a section
      // would mean copying every page in it, which is a different question.
      if (isPage)
        _nodeItem('duplicate', Icons.copy_all_outlined, l.navMenuDuplicate),
      // A team lead's own page of the team's material can be handed out.
      if (isPage && _handOutSpace(app) != null)
        _nodeItem('handout', Icons.outbox_outlined, l.navMenuHandOut),
      // A member's copy of a hand-out can be handed in.
      if (isPage && _reviewSpace(app) != null && app.handoutOfPage(node.id) == null)
        _nodeItem('review', Icons.rate_review_outlined, l.navMenuSendForReview),
      if (isPage && app.handoutOfPage(node.id) != null)
        _nodeItem('handin', Icons.move_to_inbox_outlined, l.navMenuHandIn),
      // Made HERE, from wherever in the section list the right-click was
      // (owner, 1 Dec): a section below this one, or in this group.
      if (isSection || isGroup) ...[
        const PopupMenuDivider(),
        _nodeItem('newsection', Icons.add_box_outlined, l.navNewSection),
        _nodeItem(
            'newgroup', Icons.create_new_folder_outlined, l.navNewSectionGroup),
      ],
      const PopupMenuDivider(),
      _nodeItem('up', Icons.keyboard_arrow_up, l.navMenuMoveUp),
      _nodeItem('down', Icons.keyboard_arrow_down, l.navMenuMoveDown),
      // Above a top-level page: inside a page's subpages it would fold away.
      if (isPage && node.level == 0 && node.dividerLabel == null)
        _nodeItem('divider', Icons.horizontal_rule, l.navAddDivider),
      // Sorting is about the PAGES, so it lives with the pages (owner, 1 Dec):
      // a page's menu sorts the section it is in.
      if (isPage) ...[
        _nodeItem('sortaz', Icons.sort_by_alpha, l.navMenuSortAZ),
        _nodeItem('sortdate', Icons.schedule, l.navMenuSortEdited),
      ],
      if (isSection) ...[
        const PopupMenuDivider(),
        // The one-click add lived on every section row until the two-column
        // layout tightened those rows; the pages pane's [+] covers the ACTIVE
        // section, and this covers the rest.
        _nodeItem('newpage', Icons.note_add_outlined, l.navMenuNewPage),
        _nodeItem('togroup', Icons.drive_file_move_outline, l.navMenuMoveToGroup),
        // The navigator is where a person thinks in subjects rather than in
        // decks, so it is the more natural of the two places an exam date is
        // set. The label carries the current value: a menu that says only
        // "Exam date…" makes you open a dialog to find out whether there is
        // one.
        _nodeItem('printsection', Icons.print_outlined, l.navMenuPrintSection),
        if (app.study.examDate(node.id) case final exam?) ...[
          _nodeItem('exam', Icons.flag_outlined,
              _examMenuLabel(context, app, node.id, exam)),
          _nodeItem('examclear', Icons.event_busy_outlined, l.navMenuRemoveDeadline),
        ] else
          _nodeItem('exam', Icons.event_outlined, l.navMenuSetDeadline),
      ],
      // A page can always indent (make subpage) or outdent (promote) at some
      // level in 0..2, so the separator is shown whenever those items are.
      if (canIndent) const PopupMenuDivider(),
      if (canIndent && node.level < 2)
        _nodeItem('indent', Icons.subdirectory_arrow_right, l.navMenuMakeSubpage),
      if (canIndent && node.level > 0)
        _nodeItem('outdent', Icons.arrow_back, l.navMenuMoveBackOut),
      if (isPage) ...[
        const PopupMenuDivider(),
        _nodeItem(
            'favourite',
            app.isFavourite(node.id) ? Icons.star : Icons.star_border,
            app.isFavourite(node.id) ? l.navMenuRemoveFavourite : l.navMenuAddFavourite),
        _nodeItem('print', Icons.print_outlined, l.navMenuPrint),
        _nodeItem('copylink', Icons.link, l.navMenuCopyLink),
      ],
      const PopupMenuDivider(),
      // **Export…** on every kind (v1.0.3 S12): the one dialog, opened on
      // this page, section or group. It replaced "Share as PDF…" and "Export
      // section as PDF…", which are its PDF choice now.
      _nodeItem('export', Icons.ios_share_outlined, l.navMenuExport),
      // Available on every kind, because the ask was "a page ... a section, or
      // a section group" and protection is resolved by walking up from a page
      // to whichever of those carries it.
      if (app.protectionFor(node.id) != null)
        _nodeItem('unprotect', Icons.lock_open_outlined, l.navMenuRemovePasscode)
      else
        _nodeItem('protect', Icons.lock_outline, l.protectLock),
      // Just above the recycle bin, on a page, a section and a group alike
      // (restore plan; design board, Restore 1).
      _nodeItem('versions', Icons.history, l.versionsTitle),
      const PopupMenuDivider(),
      _nodeItem('delete', Icons.delete_outline, l.nbMoveToBin, danger: true),
    ],
  );
  if (!context.mounted) return;
  switch (action) {
    case 'duplicate':
      // No snackbar: the copy opens, with its title selected, which says
      // what happened better than a message about it would.
      await app.duplicatePage(node.id);
    case 'handin':
      final nbId = app.notebookId;
      if (nbId != null) await app.handInPage(nbId, node.id);
    case 'review':
      final nbId = app.notebookId;
      final key = _reviewSpace(app);
      final account = nbId == null ? null : app.serverAccountOf(nbId);
      if (nbId != null && key != null && account != null) {
        await showSendForReview(context,
            app: app,
            account: account,
            spaceId: key.substring(key.indexOf('/') + 1),
            nb: nbId,
            page: node.id,
            title: node.title);
      }
    case 'handout':
      final nbId = app.notebookId;
      final key = _handOutSpace(app);
      final account = nbId == null ? null : app.serverAccountOf(nbId);
      if (nbId != null && key != null && account != null) {
        await showHandOutDialog(context,
            account: account,
            spaceId: key.substring(key.indexOf('/') + 1),
            notebook: app.serverNotebookIdOf(nbId) ?? '',
            page: node.id,
            title: node.title);
      }
    case 'rename':
      onRename();
    case 'look':
      await showIconAndColour(context, iconTargetFor(app, node), position);
    case 'protect':
      final set = await askNewPasscode(context, node.title);
      if (set == null) return;
      app.protectNode(node.id, set.passcode, set.policy);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showToast(SnackBar(
            content: Text(L.of(context).protectLockedTitle(node.title))));
      }
    case 'unprotect':
      final ok = await askToUnlock(
          context, node.title, (pw) => app.unprotectNode(node.id, pw));
      if (ok && context.mounted) {
        ScaffoldMessenger.of(context).showToast(
            SnackBar(content: Text(L.of(context).navPasscodeRemoved(node.title))));
      }
    case 'up':
      app.moveNode(node.id, -1);
    case 'down':
      app.moveNode(node.id, 1);
    case 'divider':
      app.setPageDivider(node.id, '');
    case 'newpage':
      await app.addPage(sectionId: node.id);
    case 'newsection':
      await (isGroup
          ? app.addSection(groupId: node.id, nameIt: true)
          : app.addSection(afterId: node.id, nameIt: true));
    case 'newgroup':
      app.addSectionGroup(afterId: node.id);
    case 'sortaz':
      if (node.parentId case final section?) {
        app.sortSection(section, byTitle: true);
      }
    case 'sortdate':
      if (node.parentId case final section?) {
        app.sortSection(section, byTitle: false);
      }
    case 'exam':
      await pickExamDate(context, app, node.id);
    case 'examclear':
      if (context.mounted) clearExamDate(context, app, node.id);
    case 'favourite':
      app.toggleFavourite(node.id);
    // **These five VISIT another page and come home.**
    //
    // Each of them needs the page open to work on it, and each used to leave
    // the person sitting on it afterwards — with the page they had been
    // writing on now behind them and its undo stack cleared, because
    // `selectPage` clears it. They asked to print a page, not to go there.
    case 'print':
      await _onPage(app, node.id, () => printCurrentPage(app));
    case 'printsection':
      await printSection(app, node.id);
    case 'export':
      await showExportDialog(context, app, nodeId: node.id);
    case 'versions':
      await showEarlierVersions(context, app, node);
    case 'copylink':
      // The wiki-link form the editor already resolves. Copying it means
      // cross-referencing is paste, not retype-and-hope.
      await Clipboard.setData(
          ClipboardData(text: '[[${node.title}|${node.id}]]'));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showToast(SnackBar(
            content: Text(L.of(context).navLinkCopied)));
      }
    case 'togroup':
      final groups = app.nodes
          .where((n) => n.kind == NodeKind.sectionGroup)
          .toList();
      final choice = await showOnoteDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(L.of(ctx).navMenuMoveToGroup),
          children: [
            SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, ''),
                child: Text(L.of(ctx).navNoGroupTopLevel)),
            for (final g in groups)
              SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, g.id),
                  child: Text(g.title)),
            // #18: the group it should go in often does not exist yet.
            SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, _kNewGroup),
                child: Row(children: [
                  const Icon(Icons.create_new_folder_outlined, size: OnoteIcon.sm),
                  const SizedBox(width: 8),
                  Text(L.of(ctx).navNewSectionGroup),
                ])),
          ],
        ),
      );
      if (choice == _kNewGroup) {
        app.groupSectionAlone(node.id);
      } else if (choice != null) {
        app.moveSectionToGroup(node.id, choice.isEmpty ? null : choice);
      }
    case 'indent':
      app.indentPage(node.id, 1);
    case 'outdent':
      app.indentPage(node.id, -1);
    case 'delete':
      final messenger = ScaffoldMessenger.of(context);
      final l = L.of(context);
      await app.deleteNode(node.id);
      // The menu route said nothing at all before, so the ONE route with a
      // confirmation was the keyboard's. Same acknowledgement, same Undo.
      if (app.node(node.id) == null) {
        showDeletedSnackBar(messenger, l, app, node);
      }
  }
}

/// "Exam 12 Nov, 9:00 am · in 3 weeks…" — the section menu's exam row.
///
/// A function rather than an inline interpolation because the optional time
/// makes it a two-branch string, and a two-branch string inside a list literal
/// is where a `?:` chain stops being readable.
String _examMenuLabel(
    BuildContext context, AppState app, String sectionId, DateTime exam) {
  final now = DateTime.now();
  final minute = app.study.examMinuteOfDay(sectionId);
  final l = L.of(context);
  final date = shortDateIn(l, exam, now);
  final when =
      minute == null ? date : '$date, ${examTimeLabel(context, minute)}';
  return l.studyDeadlineMenu(when, countdownIn(l, daysBetween(now, exam)));
}

/// Do something that needs [pageId] open, then go back to where you were.
///
/// `selectPage` also clears the undo stack, so the cost of the detour is not
/// only the view: a person who printed a neighbouring page lost the ability
/// to undo on the one they were writing.
Future<void> _onPage(AppState app, String pageId, Future<void> Function() body)
    async {
  final cameFrom = app.pageId;
  if (cameFrom != pageId) await app.selectPage(pageId);
  try {
    await body();
  } finally {
    if (cameFrom != null && cameFrom != pageId && app.pageId == pageId) {
      await app.selectPage(cameFrom);
    }
  }
}


// ── Several notebooks (v1.0.3, S11 stage 1) ──────────────────────────────

/// Whether [id] names a section or a section group that does NOT belong to
/// [notebookId]: the kind of thing that can be moved into it.
bool _movableInto(AppState app, String id, String notebookId) {
  final from = app.notebookOfNode(id);
  if (from == null || from == notebookId) return false;
  // A class's notebooks keep what is in them: nothing is dragged out of one
  // (copy and paste instead), and nothing into one this person can only view
  // (docs/server/19 §6).
  if (app.classInfoOf(from) != null) return false;
  if (app.classInfoOf(notebookId)?.readOnly ?? false) return false;
  final k = app.treeOf(from).firstWhere((n) => n.id == id).kind;
  return k == NodeKind.section || k == NodeKind.sectionGroup;
}

/// A section (only, not a group) that belongs to a notebook other than
/// [notebookId]: what a group can take from another notebook.
bool _sectionOutside(AppState app, String id, String notebookId) =>
    _movableInto(app, id, notebookId) &&
    app.treeOf(app.notebookOfNode(id)!).firstWhere((n) => n.id == id).kind ==
        NodeKind.section;

/// Move a dragged section or group into [toNb], then say what happened.
///
/// The words are said in a toast either way: a move that is refused must not
/// look like a drop that did nothing. The section is copied across first and
/// only then sent to its old notebook's recycle bin (see `notebook_move.dart`),
/// so a refusal leaves everything where it was.
Future<void> _moveAcross(BuildContext context, AppState app, String id,
    String toNb,
    {String? intoGroupId, String? besideId, bool after = true}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = L.of(context);
  final into = app.notebooks.where((n) => n.id == toNb).firstOrNull?.title ?? '';
  final r = await moveNodeToNotebook(app, id, toNb,
      intoGroupId: intoGroupId, besideId: besideId, after: after);
  final name = r.title ?? '';
  final text = switch (r.refusal) {
    null => r.missing > 0
        ? '${l.navMoveDone(name, into)} ${l.mergeAlreadyMissing(r.missing)}'
        : l.navMoveDone(name, into),
    NodeMoveRefusal.sameNotebook => null,
    NodeMoveRefusal.unreadable => l.navMoveUnreadable(name),
    NodeMoveRefusal.readOnly => l.navMoveReadOnly,
    NodeMoveRefusal.alreadyThere => l.navMoveAlreadyThere(name),
    NodeMoveRefusal.changedCopyInBin => l.navMoveChangedCopy(name, into),
    NodeMoveRefusal.notFound || NodeMoveRefusal.failed => l.navMoveFailed(name),
  };
  if (text != null) messenger?.showToast(SnackBar(content: Text(text)));
}

/// One notebook as a single drop target: its row and everything folded under
/// it.
///
/// **Dragged by the row, placed by the block** (owner, 25 Nov: "it should
/// behave more like dragging a page or section … the bar appears below the
/// notebook title even if it is expanded, which means it looks like we are
/// suggesting to move it into the notebook"). A notebook dropped here goes
/// above or below the WHOLE block, with the line drawn at that edge, and a
/// section or group dropped here moves into this notebook.
class _NotebookBlock extends StatelessWidget {
  const _NotebookBlock({
    super.key,
    required this.app,
    required this.notebook,
    required this.row,
    required this.fold,
    this.classRow = false,
  });
  final AppState app;
  final NotebookRef notebook;
  final Widget row;
  final Widget fold;

  /// A class's notebook: its place comes from the class, so notebooks are not
  /// reordered onto or around it.
  final bool classRow;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final rows = app.notebookRows;
    // A notebook of the person's own, or a divider between them.
    bool isRow(String id) =>
        rows.contains(id) && !classRow && app.classInfoOf(id) == null;
    final scheme = Theme.of(context).colorScheme;
    // A section of THIS notebook, when this is the open one: dropping it on
    // the notebook's own row takes it out of its group to the end.
    bool ownSection(String id) =>
        notebook.id == app.notebookId &&
        app.node(id)?.kind == NodeKind.section;
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          (d.data != notebook.id && isRow(d.data)) ||
          _movableInto(app, d.data, notebook.id) ||
          (ownSection(d.data) && !classRow),
      onMove: (d) {
        if (isRow(d.data)) return;
        _DropPill.show(
            context,
            d.offset,
            ownSection(d.data)
                ? l.dropMoveToEndOfNotebook(notebook.title)
                : l.dropMoveToNotebook(notebook.title),
            Icons.drive_file_move_outlined);
      },
      onLeave: (_) => _DropPill.hide(),
      onAcceptWithDetails: (d) {
        _DropPill.hide();
        if (isRow(d.data)) {
          app.moveNotebookRow(d.data, notebook.id);
        } else if (ownSection(d.data)) {
          // Out of its group and to the end, as a drop below the last section.
          app.moveNodeToEnd(d.data, reparent: true);
        } else {
          _moveAcross(context, app, d.data, notebook.id);
        }
      },
      builder: (context, candidates, _) {
        final over = candidates.isEmpty ? null : candidates.first;
        final reordering = over != null && isRow(over);
        final moving = over != null && !reordering;
        final line = Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: scheme.primary);
        final below = reordering && rows.indexOf(over) < rows.indexOf(notebook.id);
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (reordering && !below) line,
          DecoratedBox(
            decoration: moving
                ? BoxDecoration(
                    border: Border.all(color: scheme.primary, width: 1.5),
                    borderRadius: OnoteRadius.mdAll,
                    color: scheme.primary.withValues(alpha: .06))
                : const BoxDecoration(),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [row, fold]),
          ),
          if (reordering && below) line,
        ]);
      },
    );
  }
}

/// A group in a notebook that is not the open one: a fold, and a place to drop
/// a section from another notebook.
class _OtherGroupRow extends StatelessWidget {
  const _OtherGroupRow(
      {required this.app,
      required this.notebookId,
      required this.group,
      required this.dark});
  final AppState app;
  final String notebookId;
  final TreeNode group;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final collapsed = app.collapsedGroups.contains(group.id);
    final first = app
        .treeOf(notebookId)
        .where((n) => n.kind == NodeKind.section && n.parentId == group.id)
        .firstOrNull;
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          _sectionOutside(app, d.data, notebookId),
      onMove: (d) => _DropPill.show(
          context, d.offset, l.dropMoveIntoGroup, Icons.folder_outlined),
      onLeave: (_) => _DropPill.hide(),
      onAcceptWithDetails: (d) {
        _DropPill.hide();
        _moveAcross(context, app, d.data, notebookId, intoGroupId: group.id);
      },
      builder: (context, cand, _) {
        final target = cand.isNotEmpty;
        return InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          hoverColor: Theme.of(context).hoverColor,
          onTap: () => app.toggleGroupCollapsed(group.id),
          child: Container(
            decoration: target
                ? BoxDecoration(
                    border: Border.all(color: scheme.primary, width: 1.5),
                    borderRadius: OnoteRadius.mdAll,
                    color: scheme.primary.withValues(alpha: .06))
                : null,
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
            child: Row(children: [
              _FoldCaret(open: !collapsed),
              const SizedBox(width: 6),
              Icon(Icons.folder_outlined,
                  size: OnoteIcon.sm,
                  color: groupColorFor(first?.color, dark,
                      hasSections: first != null)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(group.title,
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.uiStrong.copyWith(
                            color: target ? scheme.primary : s.textPrimary)),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// One notebook in the navigator: fold it, open it, and its menu.
///
/// Its icon and colour are the notebook's own; a synced notebook carries a
/// small cloud (a notebook only here carries nothing, owner 25 Nov). A hidden
/// notebook shown for a peek is dimmed, and its eye-off mark is a button that
/// shows it again.
class _NotebookRow extends StatefulWidget {
  const _NotebookRow({
    super.key,
    required this.app,
    required this.notebook,
    required this.festive,
    this.label,
    this.noIcon = false,
    this.classRow = false,
  });
  final AppState app;
  final NotebookRef notebook;
  final bool festive;

  /// The name shown in place of the notebook's own: a class's notebooks are
  /// named in the app's words (*Class material*, *My work*, *Shared*), never
  /// in the server's.
  final String? label;

  /// A person's row under People: the name, no mark, so names have room.
  final bool noIcon;

  /// In a class (docs/server/19): not dragged, and its menu has nothing that
  /// belongs to the class (rename, merge, recycle bin).
  final bool classRow;

  @override
  State<_NotebookRow> createState() => _NotebookRowState();
}

class _NotebookRowState extends State<_NotebookRow> {
  AppState get app => widget.app;
  NotebookRef get notebook => widget.notebook;
  bool get festive => widget.festive;
  bool _hover = false;

  /// The row's place in the keyboard, so a click on a notebook and a press of
  /// Delete is aimed at THE NOTEBOOK, as it is for a section or a page. Without
  /// it the key went on to the pane behind and deleted the open page.
  late final NavRowFocus _rowFocus = NavRowFocus(
      debugLabel: 'nav-notebook',
      onKeyEvent: (n, e) {
        if (e is! KeyDownEvent) return KeyEventResult.ignored;
        if (e.logicalKey != LogicalKeyboardKey.delete &&
            e.logicalKey != LogicalKeyboardKey.backspace) {
          return KeyEventResult.ignored;
        }
        if (_textFieldHasKeyboard()) return KeyEventResult.ignored;
        // A class's notebook belongs to the class (docs/server/19 §5).
        if (widget.classRow) return KeyEventResult.ignored;
        moveNotebookToBin(context, app, notebook);
        return KeyEventResult.handled;
      });

  @override
  void dispose() {
    _rowFocus.dispose();
    super.dispose();
  }

  IconColourTarget _look() => IconColourTarget(
        colours: [for (final h in sectionPalette) h.token],
        colour: () => app.notebookColour(notebook.id),
        setColour: (c) => app.setNotebookColour(notebook.id, c!),
        icon: () => app.notebookIcon(notebook.id),
        setIcon: (i) => app.setNotebookIcon(notebook.id, i),
        own: (c) => NotebookIcon(color: c, size: OnoteIcon.lg),
      );

  Future<void> _menu(BuildContext context, Offset at) async {
    final l = L.of(context);
    final hidden = app.isNotebookHidden(notebook.id);
    final viewOnly = app.classInfoOf(notebook.id)?.readOnly ?? false;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    PopupMenuItem<String> item(String v, IconData icon, String label) =>
        PopupMenuItem<String>(
          value: v,
          height: 36,
          child: Row(children: [
            Icon(icon, size: OnoteIcon.sm, color: context.surfaces.textSecondary),
            const SizedBox(width: 10),
            Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          ]),
        );
    final chosen = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(at & Size.zero, Offset.zero & overlay.size),
      items: [
        if (!widget.classRow) ...[
          item('rename', Icons.edit_outlined, l.nbRename),
          item('look', Icons.palette_outlined, l.navIconAndColour),
        ],
        if (!viewOnly) ...[
          item('section', Icons.add, l.navNewSection),
          item('group', Icons.create_new_folder_outlined,
              l.navNewSectionGroup),
        ],
        if (!widget.classRow || !viewOnly) const PopupMenuDivider(),
        // The same word and the same screen as the row under the notebooks.
        item('details', Icons.settings_outlined, l.navNotebooksPlace),
        item('export', Icons.ios_share_outlined, l.navMenuExport),
        // Only when there is somewhere else for it to go. A class's notebook
        // belongs to the class (docs/server/19 §5).
        if (app.notebooks.length >= 2 && !widget.classRow)
          item('merge', Icons.merge_type, l.mergeMenu),
        if (!widget.classRow && app.layoutTargets().isNotEmpty)
          item('savelayout', Icons.dashboard_customize_outlined, l.layoutSaveTitle),
        // A class notebook from OneNote, for someone who leads a team.
        if (!widget.classRow &&
            app.classShapeOf(notebook.id) != null &&
            app.leadTeams().isNotEmpty)
          item('sendclass', Icons.groups_outlined, l.sendClassTitle),
        const PopupMenuDivider(),
        if (!widget.classRow)
          item('divider', Icons.horizontal_rule, l.navAddDivider),
        item('hide', hidden ? Icons.visibility_outlined
            : Icons.visibility_off_outlined,
            hidden ? l.nbdShow : l.nbdHide),
        if (!widget.classRow) ...[
          const PopupMenuDivider(),
          _nodeItem('delete', Icons.delete_outline, l.nbMoveToBin,
              danger: true),
        ],
      ],
    );
    if (!context.mounted) return;
    switch (chosen) {
      case 'rename':
        final title = await promptForText(context,
            title: l.nbRename, okLabel: l.nbRename, hintText: notebook.title);
        if (title != null) await app.renameNotebook(notebook.id, title);
      case 'look':
        await showIconAndColour(context, _look(), at);
      case 'section':
        if (notebook.id != app.notebookId) await app.selectNotebook(notebook.id);
        app.setNotebookUnfolded(notebook.id, true);
        await app.addSection(nameIt: true);
      case 'group':
        if (notebook.id != app.notebookId) await app.selectNotebook(notebook.id);
        app.setNotebookUnfolded(notebook.id, true);
        app.addSectionGroup();
      case 'details':
        await showNotebookManager(context, app, focusId: notebook.id);
      case 'export':
        // Opened for the length of the dialog and put back after.
        await showExportDialogForNotebook(context, app, notebook.id);
      case 'merge':
        await showMergeDialog(context, app, from: notebook.id);
      case 'savelayout':
        await showSaveLayoutDialog(context, app, notebook.id);
      case 'sendclass':
        await showSendClassDialog(context, app, notebook.id);
      case 'divider':
        app.addNotebookDivider(notebook.id);
      case 'hide':
        app.setNotebookHidden(notebook.id, !hidden);
      case 'delete':
        await moveNotebookToBin(context, app, notebook);
    }
  }

  @override
  Widget build(BuildContext context) => widget.classRow
      ? _row(context)
      : Draggable<String>(
        data: notebook.id,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: dragChip(context, notebook.title, Icons.menu_book_outlined),
        childWhenDragging: Opacity(opacity: .4, child: _row(context)),
        child: _row(context),
      );

  Widget _row(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final current = notebook.id == app.notebookId;
    final open = app.isNotebookUnfolded(notebook.id);
    final hidden = app.isNotebookHidden(notebook.id);
    final synced = app.syncStatus(notebook.id).isSynced;
    final info = widget.classRow ? app.classInfoOf(notebook.id) : null;
    // A class's notebooks wear the class's colour (docs/server/19 §1).
    final classColour = info == null ? null : app.classSpace(info.spaceKey)?.color;
    final colour = sectionColorIn(
        context, classColour ?? app.notebookColour(notebook.id));
    final trouble = info != null &&
        syncStateOf(app, notebook.id) == SyncState.serverTrouble;
    // ⋮ on hover, on the open notebook, or with the keyboard on the row; the
    // right-click and long-press menus are always there (docs/server/19 §1).
    final showMore = _hover || current || _rowFocus.hasFocus;
    Offset down = Offset.zero;
    return Opacity(
      opacity: hidden ? .55 : 1,
      child: MouseRegion(
       onEnter: (_) => setState(() => _hover = true),
       onExit: (_) => setState(() => _hover = false),
       child: InkWell(
        focusNode: _rowFocus,
        mouseCursor: WidgetStateMouseCursor.clickable,
        hoverColor: Theme.of(context).hoverColor,
        onTapDown: (d) => down = d.globalPosition,
        onTap: () async {
          // Aim the keyboard here: a Delete now means this notebook.
          _rowFocus.requestFocus();
          // Opening a notebook unfolds it; clicking the open one folds or
          // unfolds it, as its caret does.
          if (current) {
            app.setNotebookUnfolded(notebook.id, !open);
            return;
          }
          app.setNotebookUnfolded(notebook.id, true);
          await app.selectNotebook(notebook.id);
        },
        onSecondaryTapUp: (d) => _menu(context, d.globalPosition),
        onLongPress: () => _menu(context, down),
        child: SizedBox(
          height: 32,
          child: Row(children: [
            IconTap(
              icon: Icons.chevron_right,
              turns: open ? .25 : 0,
              turnDuration: _Reveal.duration,
              label: open ? l.navFoldNotebook(notebook.title)
                  : l.navUnfoldNotebook(notebook.title),
              size: OnoteIcon.sm,
              width: 22,
              height: 28,
              color: s.textSecondary,
              onPressed: () => app.setNotebookUnfolded(notebook.id, !open),
            ),
            if (!widget.noIcon) ...[
              festiveDecorated(
                  enabled: festive,
                  child: NotebookMark(
                      app: app,
                      notebookId: notebook.id,
                      colour: colour,
                      plain: !app.sidebarIcons,
                      size: OnoteIcon.sm)),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: Text(widget.label ?? notebook.title,
                  overflow: TextOverflow.ellipsis,
                  style: OnoteType.small.copyWith(
                          fontWeight: FontWeight.w600,
                          color: current ? s.textPrimary : s.textSecondary)),
            ),
            if (synced) ...[
              const SizedBox(width: 4),
              Icon(Icons.cloud_outlined,
                  size: OnoteIcon.mark, color: context.surfaces.success,
                  semanticLabel: l.navNotebookSynced),
            ],
            if (info != null && info.readOnly && !trouble) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: l.teamViewOnly,
                child: Icon(Icons.lock_outline,
                    size: OnoteIcon.mark, color: s.textSecondary),
              ),
            ],
            if (trouble) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: serverTooltip(app, notebook.id, l),
                child: Icon(Icons.sync_problem,
                    size: OnoteIcon.mark, color: s.warning),
              ),
            ],
            if (hidden)
              IconTap(
                icon: Icons.visibility_off_outlined,
                label: l.nbdShow,
                size: OnoteIcon.sm,
                width: 24,
                height: 26,
                color: s.textSecondary,
                onPressed: () => app.setNotebookHidden(notebook.id, false),
              ),
            if (showMore) Builder(
              builder: (b) => IconTap(
                icon: Icons.more_vert,
                label: l.navNotebookMenu,
                size: OnoteIcon.sm,
                width: 24,
                height: 26,
                color: s.textSecondary,
                onPressed: () {
                  final box = b.findRenderObject() as RenderBox;
                  _menu(b, box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                },
              ),
            ),
            const SizedBox(width: 2),
          ]),
        ),
       ),
      ),
    );
  }
}

/// A section in a notebook that is not the open one: its ring and name.
/// A click opens that notebook at that section.
class _OtherSectionRow extends StatefulWidget {
  const _OtherSectionRow(
      {required this.app, required this.notebookId, required this.section});
  final AppState app;
  final String notebookId;
  final TreeNode section;

  @override
  State<_OtherSectionRow> createState() => _OtherSectionRowState();
}

class _OtherSectionRowState extends State<_OtherSectionRow> {
  AppState get app => widget.app;
  String get notebookId => widget.notebookId;
  TreeNode get section => widget.section;

  /// Above or below, while a section from another notebook is over the row.
  _DropZone _zone = _DropZone.none;

  Widget _row(BuildContext context) => InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        hoverColor: Theme.of(context).hoverColor,
        onTap: () => app.openSectionIn(notebookId, section.id),
        child: SizedBox(
          height: 28,
          child: Row(children: [
            const SizedBox(width: 6),
            SectionMark(section: section, plain: !app.sidebarIcons),
            const SizedBox(width: 8),
            Expanded(
              child: Text(section.title,
                  overflow: TextOverflow.ellipsis,
                  style: OnoteType.small.copyWith(
                          color: context.surfaces.textPrimary)),
            ),
          ]),
        ),
      );

  /// Draggable onto another notebook, as the open notebook's sections are, and
  /// a place to drop a section from another notebook, above or below this row
  /// (owner, 25 Nov: "a specific spot within another notebook").
  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          d.data != section.id && _sectionOutside(app, d.data, notebookId),
      onMove: (d) {
        final box = context.findRenderObject() as RenderBox?;
        final zone = box == null || !box.hasSize || box.size.height <= 0
            ? _DropZone.after
            : box.globalToLocal(d.offset).dy < box.size.height / 2
                ? _DropZone.before
                : _DropZone.after;
        if (zone != _zone) setState(() => _zone = zone);
        _DropPill.show(
            context,
            d.offset,
            zone == _DropZone.before ? l.dropMoveAbove : l.dropMoveBelow,
            Icons.drag_indicator);
      },
      onLeave: (_) {
        _DropPill.hide();
        if (_zone != _DropZone.none) setState(() => _zone = _DropZone.none);
      },
      onAcceptWithDetails: (d) {
        _DropPill.hide();
        final zone = _zone;
        setState(() => _zone = _DropZone.none);
        _moveAcross(context, app, d.data, notebookId,
            besideId: section.id, after: zone != _DropZone.before);
      },
      builder: (context, cand, _) {
        final row = Draggable<String>(
          data: section.id,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          feedback: dragChip(context, section.title, Icons.folder_outlined),
          childWhenDragging: Opacity(opacity: .4, child: _row(context)),
          child: _row(context),
        );
        if (cand.isEmpty) return row;
        final line = Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: Theme.of(context).colorScheme.primary);
        return Column(mainAxisSize: MainAxisSize.min, children: [
          if (_zone == _DropZone.before) line,
          row,
          if (_zone != _DropZone.before) line,
        ]);
      },
    );
  }
}

/// The row under the notebooks: **Notebooks…**, which opens the manager, and,
/// only while a notebook is hidden, an eye that shows the hidden ones for a
/// look and tucks them away again. No numbers (owner, 25 Nov).
class _NotebooksPlace extends StatelessWidget {
  const _NotebooksPlace({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final anyHidden = app.notebooks.any((n) => app.isNotebookHidden(n.id));
    return Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: s.border))),
      padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
      child: Row(children: [
        Expanded(
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            borderRadius: OnoteRadius.mdAll,
            onTap: () => showNotebookManager(context, app),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(children: [
                NotebookIcon(color: scheme.primary, size: OnoteIcon.sm),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(l.navNotebooksPlace,
                      overflow: TextOverflow.ellipsis,
                      style: OnoteType.small.copyWith(color: s.textPrimary)),
                ),
              ]),
            ),
          ),
        ),
        if (anyHidden)
          IconTap(
            icon: app.revealHidden
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            label: app.revealHidden ? l.navTuckHidden : l.navRevealHidden,
            selected: app.revealHidden,
            size: OnoteIcon.sm,
            onPressed: () => app.setRevealHidden(!app.revealHidden),
          ),
      ]),
    );
  }
}

// ── Classes (docs/server/19, owner 5 December) ───────────────────────────

/// A class's heading: drawn like the column's own Notebooks heading (11 px,
/// bold, letter-spaced capitals, `textSecondary`) with a fold caret, the sync
/// warning when its server can't be reached, and ⋮ on hover. A heading with
/// no [block] is a class still waiting for its teacher.
class _ClassHeading extends StatefulWidget {
  const _ClassHeading({required this.app, required this.title, this.block});
  final AppState app;
  final String title;
  final ClassBlock? block;

  @override
  State<_ClassHeading> createState() => _ClassHeadingState();
}

class _ClassHeadingState extends State<_ClassHeading> {
  bool _hover = false;

  Future<void> _menu(BuildContext context, Offset at) async {
    final b = widget.block;
    if (b == null) return;
    final l = L.of(context);
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final chosen = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(at & Size.zero, Offset.zero & overlay.size),
      items: [
        _nodeItem('fold', Icons.unfold_less, l.teamFoldAll),
        _nodeItem('hide', Icons.visibility_off_outlined, l.nbdHide),
      ],
    );
    switch (chosen) {
      case 'fold':
        widget.app.foldClass(b);
      case 'hide':
        widget.app.hideClass(b);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final app = widget.app;
    final b = widget.block;
    final key = b?.space.key;
    final open = key == null || !app.isClassFolded(key);
    final troubled = b == null
        ? null
        : [...b.notebooks, ...b.students, ...b.groups]
            .where((n) => syncStateOf(app, n.id) == SyncState.serverTrouble)
            .firstOrNull;
    Offset down = Offset.zero;
    return Container(
      margin: const EdgeInsets.fromLTRB(6, 6, 6, 0),
      decoration: BoxDecoration(
          border: Border(top: BorderSide(color: s.border))),
      padding: const EdgeInsets.only(top: 6),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: OnoteRadius.mdAll,
          hoverColor: Theme.of(context).hoverColor,
          onTapDown: (d) => down = d.globalPosition,
          onTap: key == null ? null : () => app.setClassFolded(key, open),
          onSecondaryTapUp: (d) => _menu(context, d.globalPosition),
          onLongPress: () => _menu(context, down),
          child: SizedBox(
            height: 30,
            child: Row(children: [
              IconTap(
                icon: Icons.chevron_right,
                turns: open ? .25 : 0,
                turnDuration: _Reveal.duration,
                label: open
                    ? l.navFoldNotebook(widget.title)
                    : l.navUnfoldNotebook(widget.title),
                size: OnoteIcon.sm,
                width: 22,
                height: 28,
                color: s.textSecondary,
                onPressed: key == null
                    ? null
                    : () => app.setClassFolded(key, open),
              ),
              Expanded(
                child: Tooltip(
                  message: widget.title,
                  waitDuration: const Duration(milliseconds: 600),
                  child: Text(widget.title.toUpperCase(),
                      overflow: TextOverflow.ellipsis,
                      style:
                          OnoteType.overline.copyWith(color: s.textSecondary)),
                ),
              ),
              if (troubled != null) ...[
                const SizedBox(width: 4),
                Tooltip(
                  message: serverTooltip(app, troubled.id, l),
                  child: Icon(Icons.sync_problem, size: OnoteIcon.mark, color: s.warning),
                ),
              ],
              if (b != null && _hover)
                Builder(
                  builder: (bc) => IconTap(
                    icon: Icons.more_vert,
                    label: l.teamMenu,
                    size: OnoteIcon.sm,
                    width: 24,
                    height: 26,
                    color: s.textSecondary,
                    onPressed: () {
                      final box = bc.findRenderObject() as RenderBox;
                      _menu(bc,
                          box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                    },
                  ),
                ),
              const SizedBox(width: 2),
            ]),
          ),
        ),
      ),
    );
  }
}

/// One `caption` line under a class heading: *Ended…*, or *Waiting for…*
/// with a small spinner.
class _ClassNote extends StatelessWidget {
  const _ClassNote({required this.text, this.busy = false});
  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 2, 10, 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (busy) ...[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: SizedBox(
                width: 11,
                height: 11,
                child: CircularProgressIndicator(
                    strokeWidth: 1.6,
                    color: Theme.of(context).colorScheme.primary)),
          ),
          const SizedBox(width: 7),
        ],
        Expanded(
          child: Text(text,
              style: OnoteType.caption.copyWith(color: s.textSecondary)),
        ),
      ]),
    );
  }
}

/// A teacher's *People* or *Groups* row: a fold with an icon and a count.
/// Starts folded; [foldKey] records it open.
class _FoldRow extends StatelessWidget {
  const _FoldRow({
    required this.app,
    required this.foldKey,
    required this.icon,
    required this.label,
    required this.count,
  });
  final AppState app;
  final String foldKey;
  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final open = app.isClassFolded(foldKey);
    void toggle() => app.setClassFolded(foldKey, !open);
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      hoverColor: Theme.of(context).hoverColor,
      onTap: toggle,
      child: SizedBox(
        height: 32,
        child: Row(children: [
          IconTap(
            icon: Icons.chevron_right,
            turns: open ? .25 : 0,
            turnDuration: _Reveal.duration,
            label: open ? l.navFoldNotebook(label) : l.navUnfoldNotebook(label),
            size: OnoteIcon.sm,
            width: 22,
            height: 28,
            color: s.textSecondary,
            onPressed: toggle,
          ),
          Icon(icon, size: OnoteIcon.sm, color: s.textSecondary),
          const SizedBox(width: 7),
          Expanded(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: OnoteType.small.copyWith(
                        fontWeight: FontWeight.w600, color: s.textSecondary)),
          ),
          Text('$count',
              style: OnoteType.caption.copyWith(color: s.textSecondary)),
          const SizedBox(width: 8),
        ]),
      ),
    );
  }
}

/// A teacher's people, one row each, with *Find* above them once there are
/// more than ten (docs/server/19 §3).
class _StudentList extends StatefulWidget {
  const _StudentList({super.key, required this.students, required this.row});
  final List<NotebookRef> students;
  final Widget Function(NotebookRef) row;

  @override
  State<_StudentList> createState() => _StudentListState();
}

class _StudentListState extends State<_StudentList> {
  final _find = TextEditingController();

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final shown = filterStudents(widget.students, _find.text);
    return Padding(
      padding: const EdgeInsets.only(left: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (widget.students.length > kStudentsFindAbove)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
            child: SizedBox(
              height: 28,
              child: TextField(
                controller: _find,
                onChanged: (_) => setState(() {}),
                style: OnoteType.small.copyWith(color: s.textPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l.teamFind,
                  prefixIcon: Icon(Icons.search, size: OnoteIcon.sm, color: s.textSecondary),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 28, minHeight: 20),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                ),
              ),
            ),
          ),
        for (final n in shown) widget.row(n),
      ]),
    );
  }
}
