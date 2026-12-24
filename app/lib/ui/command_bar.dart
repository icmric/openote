
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model/block_metrics.dart' show kTextBlockFontPx;
import '../editor/list_editing.dart';
import '../markdown/md_syntax.dart';
import '../markdown/md_render.dart' show inlineHighlightColour;
import '../math/evaluate.dart';
import '../model/tags.dart';
import '../planner/agenda.dart';
import '../l10n/l10n.dart';
import '../l10n/study_words.dart';
import '../l10n/labels.dart';
import '../state/app_state.dart';
import '../study/study_stats.dart';
import '../theme/onote_theme.dart';
import 'color_picker.dart';
import 'command_faces.dart';
import 'command_button.dart';
import 'compacting_toolbar.dart';
import 'line_icons.dart';
import 'math_bar.dart' show mathBarWidth;
import 'export_dialog.dart';
import 'count_badge.dart';
import 'memo.dart';
import 'font_picker.dart';
import 'icon_tap.dart';
import '../model/models.dart' show PaperSize;
import 'phone_shell.dart' show isPhoneWidth;
import 'insert_catalog.dart';
import 'object_face.dart';
import 'settings_dialog.dart';
import 'update_dialog.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'pen_size_button.dart';
import 'review_panel.dart' show ReviewChip;
import '../canvas/ink_shapes.dart';
import 'keyboard_map.dart' show keysIn, redoKeys;

/// The tabbed command bar (style guide §7 revised): Home · Insert · Draw ·
/// View. OneNote's few-clicks accessibility in Openote's calm language — a
/// slim tab row over a single command row of grouped icon buttons.
class CommandBar extends StatefulWidget {
  const CommandBar({super.key, required this.app});
  final AppState app;

  @override
  State<CommandBar> createState() => _CommandBarState();
}

class _CommandBarState extends State<CommandBar>
    with MemoBuild<CommandBar>, WidgetsBindingObserver {
  /// The tab the user last chose among the permanent ones.
  int _tab = 0;
  late final List<GlobalKey> _tabKeys =
      List.generate(_tabCount, (_) => GlobalKey());

  /// Which way the last tab change went (+1 to the right), so the row
  /// underneath drifts the same way the underline slides.
  int _tabDir = 1;

  /// Whether the on-screen keyboard is up. Asked of the window, not of
  /// `MediaQuery`: the phone's Scaffold gives its body the room above the
  /// keyboard and takes the keyboard out of the `MediaQuery` it passes down, so
  /// from in here the keyboard is invisible to `MediaQuery`.
  bool _keyboardUp = false;

  /// The kind of list the lists button makes: the one used last.
  ListKind _list = ListKind.bullet;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final up = View.of(context).viewInsets.bottom > 0;
    if (up != _keyboardUp && mounted) setState(() => _keyboardUp = up);
  }

  /// **Four.** Home is write and format, Insert is add, Draw is ink, Page is
  /// the sheet itself — its ruling, its size, the grid and the zoom.
  ///
  /// Page is the old View tab coming back, by the shortest route: the owner
  /// asked for *"this extra bar of options under the existing menu bar … its
  /// own tab called 'Page'"*, and a tab is where somebody looking for "how do
  /// I make this page ruled" would have looked first each time. What is NOT
  /// coming back is a tab that switches itself: an equation borrows the
  /// command row without touching which tab is chosen, and gives it straight
  /// back. See [_face].
  /// **What the command row is showing, and why it is not always the tab.**
  ///
  /// An equation borrows the row while it is being written — the same loan the
  /// old object row made from the band below, moved up one now that the band
  /// is gone. Nobody's tab moves: the badge in the row above says what the row
  /// is about, and closing the equation gives the row straight back. That is
  /// the whole of the owner's original objection to the contextual Maths tab:
  /// *"moving the user to a new menu up there … is jarring and its best to not
  /// force any navigation."*
  ///
  /// Tapping a tab mid-equation is the way out, for the rare case of wanting
  /// Home's formatting while an equation is open.
  /// Whether the row is showing the equation's palette right now — an
  /// equation is open AND the student has not tabbed off this one.
  ///
  /// Read by the badge as well as by [_face], because the badge is now how
  /// you get back and has to say whether you are already there.
  bool get _equationFaceShowing =>
      objectFaceOf(app) == ObjectFace.equation &&
      !identical(_tabbedAwayFrom, app.activeMath);

  Widget _face(BuildContext context, {bool names = false}) {
    final equation = _equationFaceShowing;
    final m = app.activeMath;
    if (equation && m != null) {
      // **The equation face COMPACTS**, which is why it is not in a
      // `SingleChildScrollView`: a horizontal `Scrollable` offers its child an
      // unbounded width, and a row handed infinity folds nothing. `MathBar`
      // folds its own families, so it needs the real width.
      return KeyedSubtree(
        key: const ValueKey('equation'),
        child: RibbonNames(
          shown: names,
          child: SizedBox(
            width: double.infinity,
            child: EquationFace(
              math: m,
              onDrawGraph: m.drawGraph,
              onEvaluateAtValue: m.evaluateAtValue,
              angleMode: app.angleMode,
              // The open equation and its neighbours are worked out by
              // `setAngleMode` itself — every route to it behaves the same,
              // and only it knows which mode the page was written in.
              onToggleAngleMode: () => app.setAngleMode(
                  app.angleMode == AngleMode.degrees
                      ? AngleMode.radians
                      : AngleMode.degrees),
              recentIds: app.recentMathIds,
            ),
          ),
        ),
      );
    }
    // **The phone's strip keeps its own shape**: Home's own short row, or a
    // tab's controls without their names, scrolling sideways in the 48px
    // strip above the thumb. Insert and Page open sheets there instead.
    if (isPhoneWidth(context)) {
      return KeyedSubtree(
        key: ValueKey(_tab),
        child: RibbonNames(
          shown: false,
          child: ScrollConfiguration(
            behavior: const _ToolbarScroll(),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: _tab == 0
                  ? _phoneHomeRow(context)
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      for (final c in _controlsFor(context, _tab)) c.inline,
                    ]),
            ),
          ),
        ),
      );
    }
    // **Every tab compacts** (§7a.2c): the names go first, on every tab at
    // once (decided in [buildMemo]), and only then does anything fold into
    // More. The key goes on the OUTERMOST widget, which is what the
    // [AnimatedSwitcher] compares: with it lower down, three faces handed the
    // switcher the same unkeyed widget and switching between them cut instead
    // of animating.
    return KeyedSubtree(
      key: ValueKey(_tab),
      child: CompactingToolbar(
          names: names, controls: _controlsFor(context, _tab)),
    );
  }

  List<ToolbarControl> _controlsFor(BuildContext context, int tab) =>
      switch (tab) {
        0 => _homeControls(context),
        1 => _insertControls(context),
        2 => _drawControls(context),
        _ => pageControls(context, app),
      };

  /// **Whether every tab fits with its names** at [width] (§7a.2c).
  ///
  /// One answer for every tab, the Equation tab included, so the row is one
  /// height whichever is showing: switching tabs, or clicking into an
  /// equation, never moves the page under the pointer. The Equation tab is
  /// counted with its families folded: they fold into More before the names
  /// go, because its row is by far the widest and would otherwise take the
  /// names off every other tab at any ordinary window.
  bool _namesFit(BuildContext context, double width) {
    for (var t = 0; t < _tabCount; t++) {
      if (CompactingToolbar.widthOf(_controlsFor(context, t), names: true) >
          width) {
        return false;
      }
    }
    return mathBarWidth(context, names: true, families: false) <= width;
  }

  static List<String> _tabNames(L l) =>
      [l.barTabHome, l.barTabInsert, l.barTabDraw, l.barTabPage];
  static const _tabCount = 4;
  static const _tabPage = 3;

  /// **The equation somebody tabbed away from**, if any — the one way to look
  /// at Home's formatting without closing the equation first.
  ///
  /// The open editor's identity rather than a flag, because a flag is never
  /// cleared by the equation CLOSING: nothing runs at that moment that could
  /// clear it, so the SECOND equation of a sitting silently got no palette.
  /// Comparing against the editor that is open answers "is this the one they
  /// tabbed away from" with nothing to remember to reset.
  Object? _tabbedAwayFrom;

  AppState get app => widget.app;

  /// Everything this bar RENDERS, so a keystroke that changes none of it does
  /// not rebuild fifty controls. See `memo.dart` — including the measurements
  /// that made this worth doing, and the guard test that keeps the list
  /// honest.
  ///
  /// Deliberately absent: the five child widgets below that carry live
  /// numbers — the tag and card buttons, the font-size field, and the study
  /// and planner badges. Each of those listens to [AppState] for itself, so
  /// its own contents stay live inside a bar that did not rebuild. That is
  /// better than hoisting their derived counts up here, where they would be
  /// values this widget never renders and nobody could check against the
  /// code that does.
  @override
  List<Object?> memoInputs() => [
        // The screen, not the app: a phone-sized window (the bar is a different
        // shape there) and a keyboard on the screen (the Write strip gains a
        // button to put it away). Neither is an `app.` read, so the guard test
        // cannot see them; both are rendered.
        isPhoneWidth(context),
        _keyboardUp,
        // The widget's own configuration, because `didUpdateWidget` cannot
        // help here — see `memo.dart`.
        app,
        _tab,
        _list,
        app.tool,
        // The version, not the object: a new `UpdateInfo` for the same release
        // must not count as a change.
        app.updateAvailable?.version,
        app.canFormatText,
        app.inTextBox,
        app.canUndo,
        app.canRedo,
        app.lastColor,
        // The highlighter's swatch, and whether its button is lit. Rendered,
        // so the guard test is right to want them named — without them the
        // row keeps the memoised frame and picking a highlight colour
        // appears to do nothing.
        app.lastHighlight,
        app.selectionIsHighlighted,
        app.penButton,
        app.penInk,
        app.highlighterInk,
        // Derived from the two above and the tool, but it is what the swatch
        // ring is drawn from, so the guard test is right to want it named.
        app.inkColor,
        app.customColors.join(','),
        app.penErasing,
        // Which shape button is lit. Rendered, so the guard test is right to
        // want it named — without it the row keeps the memoised frame and
        // picking a shape appears to do nothing at all.
        app.inkShape,
        app.autoShapes,
        app.pickingInkColor,
        // The spell-check pill: whether it is there, and lit while its panel
        // is open. Its own state (checked, how many) it listens to itself.
        app.review.available,
        app.openPanel,
        app.penSize,
        app.touchDrawing,
        app.eraserMode,
        app.hasInkSelection,
        app.findOpen,
        app.showStudyPanel,
        app.showTocPanel,
        app.showTagsPanel,
        app.showPlannerPanel,
        app.showLinksPanel,
        // A `Set` compares by identity, and a fresh one comes back every call
        // — so as a key it would never match and the memo would never hit.
        // Folded to a bitmask, which does compare by value.
        _mask(app.marksAtCaret(), MdInline.values),
        // What the Style and Font fields show.
        app.lineStyleAtCaret(),
        app.activeEditor?.block.content['font'],
        // Not an `app.` read, so the guard test cannot see it: the badge in
        // the tab row appears only while an equation is open.
        objectFaceOf(app),
        _tabbedAwayFrom,
        // Everything the two borrowed faces render. They are stateless
        // widgets built from this one, so a change none of these names would
        // paint on a row that did not rebuild — which is exactly the bug the
        // guard test in `chrome_memo_test.dart` exists to stop, and it cannot
        // see through a child widget to find them.
        app.showPageOverview,
        app.activeMath,
        app.angleMode,
        // A `List` compares by identity; the ids themselves are what the
        // recents strip renders.
        app.recentMathIds.join(','),
        app.snapToGrid,
        app.pageProps.background,
        app.pageProps.layout,
        app.pageProps.paperSize,
        app.pageProps.landscape,
      ];

  static int _mask<T>(Set<T> on, List<T> all) {
    var m = 0;
    for (var i = 0; i < all.length; i++) {
      if (on.contains(all[i])) m |= 1 << i;
    }
    return m;
  }

  @override
  Widget buildMemo(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    final tabs = _tabNames(l);
    if (isPhoneWidth(context)) return _phoneBar(context, scheme, l, tabs);
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border:
            Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Column(
        children: [
          // ── Tab row ──
          SizedBox(
            height: 32,
            child: Row(
              children: [
                // **Undo and redo, above the tabs rather than on one of
                // them.** Reported: *"We are also lacking an undo and redo
                // button at the moment, these are pretty important to have."*
                // They existed — at the head of the Home row — which is to
                // say they were missing from three quarters of the app. They
                // are not a Home command; they are what you press when
                // something has gone wrong, whatever you were doing when it
                // did, so they belong where nothing hides them.
                _MiniIcon(
                  icon: Icons.undo,
                  tooltip: l.barUndo(keysIn(l, 'Ctrl+Z')),
                  onPressed: app.canUndo ? app.undo : null,
                ),
                _MiniIcon(
                  icon: Icons.redo,
                  tooltip: l.barRedo(keysIn(l, redoKeys)),
                  onPressed: app.canRedo ? app.redo : null,
                ),
                const SizedBox(width: 6),
                // **No leading gutter.** A fixed chrome region runs to the edge
                // of the region it owns (§7d); the first control's own padding
                // is the optical margin. An extra 6px here made the toolbar
                // look inset from the window — a floating strip rather than
                // part of the frame — and cost hit area at the screen edge,
                // which is the one place a pointer can be thrown at infinitely
                // fast (Fitts's law) and always land.
                // On a phone the four tabs share the row equally (each is a
                // thumb-sized target), and the buttons that used to follow them
                // live in the top bar's menu instead.
                _SlidingTabs(
                  keys: _tabKeys,
                  selected: _tab,
                  color: scheme.primary,
                  tabs: [
                    for (var i = 0; i < _tabCount; i++)
                      _tabButton(scheme, i, tabs[i]),
                  ],
                ),
                // **A badge that is also the way back.**
                //
                // It was deliberately unpressable — "there is nothing here to
                // be moved onto and nothing to be moved back from" — which
                // was true of the row but not of the student. Tapping a tab
                // mid-equation IS a way off it, and it was one-way:
                // `_tabbedAwayFrom` is set and nothing could ever clear it,
                // so the palette was gone until the equation was closed and
                // reopened. Reported:
                //
                //   *"there is a button labled "equation" which pops up in
                //   the toolbar when editing an equation, this is good,
                //   however it does not function as a button. If i click out
                //   of it into one of the other tabs, i am unable to go back
                //   into this toolbar, even though im still in the equation
                //   editing mode, meaning i have to click out of the equation
                //   and back in for this to become accessable again."*
                //
                // So it presses. It still is not a tab — it exists only while
                // an equation does, and it is drawn as a chip in the place
                // the old Maths tab sat — but it now carries which face the
                // row is showing, which is the one thing the student needed
                // it to say.
                if (objectFaceOf(app) == ObjectFace.equation)
                  _EquationTab(
                    selected: _equationFaceShowing,
                    onTap: _equationFaceShowing
                        ? null
                        : () => setState(() => _tabbedAwayFrom = null),
                  ),
                if (!isPhoneWidth(context)) const Spacer(),
                // The trailing cluster COMPACTS rather than scrolling.
                //
                // Reported: "it doesnt handle resizing well (menus should
                // either compact as required or become sliding, again i
                // belive the former is cleaner)." A `Row` that overflows is
                // CLIPPED, and clipped pixels do not hit-test — so on a
                // narrow window (laptop + navigator open) the rightmost
                // buttons used to stop responding, and the horizontal-scroll
                // fix that followed traded that for "responds, but you can't
                // see it without scrolling first." `CompactingToolbar` folds
                // whatever does not fit into one "More" menu instead —
                // `alignment: end` keeps it flush against the window edge,
                // the one thing the scrolling version got right.
                if (!isPhoneWidth(context))
                Expanded(
                  child: CompactingToolbar(
                    alignment: MainAxisAlignment.end,
                    fillAvailable: true,
                    controls: [
                      // Update-through-app: the "little update button" of
                      // PLANNING.md. Exists only when launch found a newer
                      // release, and leads with the version so the tooltip
                      // answers "to what?" before the click.
                      if (app.updateAvailable != null)
                        ToolbarControl(
                          width: 40,
                          icon: Icons.system_update_alt,
                          label: l.barUpdateOpenote,
                          onPressed: () => showUpdateDialog(context, app),
                          inline: IconButton(
                            icon: Icon(Icons.system_update_alt,
                                size: 18, color: scheme.primary),
                            tooltip: l.barUpdateOpenote,
                            visualDensity: VisualDensity.compact,
                            onPressed: () => showUpdateDialog(context, app),
                          ),
                        ),
                      // **No "Done" chip.** It used to sit here whenever a
                      // tool was in hand, and the owner was right about it:
                      // *"we shouldnt have defined drawing and other modes
                      // that the user has to manually switch between."* The
                      // pen now puts itself down when the mouse comes back
                      // (see `PageCanvas._stylusProximity`), Escape steps out
                      // of a tool somebody chose, and Draw's own Select
                      // button is where a tool is put down on purpose. A chip
                      // that appeared and disappeared in the middle of the
                      // trailing cluster also moved everything beside it.
                      // **How much have I written**, where it can be read
                      // without going anywhere. The owner: *"move the word
                      // count to the bar next to all the other options up
                      // top, i think that makes the most sense for
                      // placement."* It is the one thing that was on the old
                      // band which is not a setting — you do not change it,
                      // you glance at it — and a number checked twenty times
                      // an hour has no business behind a tab.
                      // **The spell-check pill, here at the top** (owner, 25
                      // Nov: it swapped places with the word count, which is
                      // now at the right of the status bar). Nothing for
                      // anyone not writing English.
                      if (app.review.available)
                        ToolbarControl(
                          // The pill (9 + 16 + 5 + 14 + 9) and 4 either side.
                          width: 64,
                          icon: Icons.spellcheck,
                          label: l.reviewTitle,
                          selected: app.openPanel == SidePanelKind.review,
                          onPressed: app.toggleReview,
                          inline: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ReviewChip(app: app),
                          ),
                        ),
                      // Study: the due count is the whole nudge, so it's on the
                      // badge rather than hidden behind the panel.
                      ToolbarControl(
                        width: 40,
                        icon: Icons.school_outlined,
                        label: l.barStudy,
                        selected: app.showStudyPanel,
                        onPressed: app.toggleStudyPanel,
                        inline: _StudyButton(app: app),
                      ),
                      // The planner sits beside Study rather than in a menu:
                      // it is the other half of the same daily question, and
                      // the whole complaint it answers was that dates were
                      // reachable only from places you had to already be in.
                      ToolbarControl(
                        width: 40,
                        icon: Icons.event_note_outlined,
                        label: l.barPlanner,
                        selected: app.showPlannerPanel,
                        onPressed: app.togglePlannerPanel,
                        inline: _PlannerButton(app: app),
                      ),
                      // **One button for the three views of this page.**
                      // The owner: *"I think we can probably combine page
                      // tags, outline, and linked to/from into a single
                      // button up there to reduce clutter. Some sort of page
                      // overview thing."* They are one question asked three
                      // ways — what is on this page, and what is it attached
                      // to — and three toggles made you answer it before you
                      // had asked. This opens the last one you looked at; the
                      // panel's own header moves between them, which is a
                      // step taken having already seen something.
                      ToolbarControl(
                        width: 40,
                        icon: Icons.toc,
                        label: l.barPageOverview,
                        selected: app.showPageOverview,
                        onPressed: app.togglePageOverview,
                        inline: IconButton(
                          icon: const Icon(Icons.toc, size: 18),
                          tooltip: l.barPageOverview,
                          isSelected: app.showPageOverview,
                          visualDensity: VisualDensity.compact,
                          onPressed: app.togglePageOverview,
                        ),
                      ),
                      ToolbarControl(
                        width: 40,
                        icon: Icons.search,
                        label: l.barFindOnPage,
                        selected: app.findOpen,
                        onPressed: app.toggleFind,
                        inline: IconButton(
                          icon: const Icon(Icons.search, size: 18),
                          tooltip: l.barFindOnPageTip(keysIn(l, 'Ctrl+F')),
                          isSelected: app.findOpen,
                          visualDensity: VisualDensity.compact,
                          onPressed: app.toggleFind,
                        ),
                      ),
                      // **One dialog for every export** (v1.0.3 S12): the
                      // page, its section or group, or the notebook, in one
                      // of three formats. It replaced the menu of page-only
                      // items, which now sit under "More formats for one
                      // page" inside it.
                      ToolbarControl(
                        width: 40,
                        icon: Icons.ios_share_outlined,
                        label: l.barExport,
                        onPressed: () => showExportDialog(context, app),
                        inline: IconButton(
                          key: const ValueKey('bar-export'),
                          icon: const Icon(Icons.ios_share_outlined, size: 18),
                          tooltip: l.navMenuExport,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => showExportDialog(context, app),
                        ),
                      ),
                      // The one place to LOOK for a setting (PLANNING
                      // "Consistency/UX": centralised settings page).
                      ToolbarControl(
                        width: 40,
                        icon: Icons.settings_outlined,
                        label: l.barSettings,
                        onPressed: () => showSettingsDialog(context, app),
                        inline: IconButton(
                          icon: const Icon(Icons.settings_outlined, size: 18),
                          tooltip: l.barSettings,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => showSettingsDialog(context, app),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // ── Command row ──
          // 60px with the names under the icons, 44px without (§7a.2c). The
          // same for every tab at a given width, so the page never moves
          // when the tab does.
          LayoutBuilder(builder: (context, cons) {
            final names = _namesFit(context, cons.maxWidth - 8);
            final face = _face(context, names: names);
            final faceKey = face.key;
            return Container(
              key: const ValueKey('command-row'),
              height: names ? kRibbonNamedHeight : kRibbonSlimHeight,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.centerLeft,
              // Tab switches animate: the outgoing row fades as the new one
              // fades in with a small upward drift — the standard motion register
              // as the dialog transition, so the app has ONE sense of motion.
              child: AnimatedSwitcher(
                duration: OnoteMotion.of(context, OnoteMotion.standard),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                // The row drifts a few points the way the underline slides:
                // in from that side, and the old one out the other. Small on
                // purpose (the row's items do not move one by one).
                transitionBuilder: (child, anim) {
                  final incoming = child.key == faceKey;
                  final dx = 0.015 * _tabDir * (incoming ? 1 : -1);
                  return FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                              begin: Offset(dx, 0), end: Offset.zero)
                          .animate(anim),
                      child: child,
                    ),
                  );
                },
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, if (current != null) current],
                ),
                child: face,
              ),
            );
          }),
        ],
      ),
    );
  }

  /// **The phone's bar**, at the foot of the screen where the thumb is: the
  /// tools for the tab you are on (undo and redo first, always), and under them
  /// the four tabs as icons with their names. The same four tabs as the
  /// desktop, in the same order, so what is where does not change; only how
  /// they are drawn.
  Widget _phoneBar(
      BuildContext context, ColorScheme scheme, L l, List<String> tabs) {
    const icons = [
      Icons.text_fields,
      Icons.add_circle_outline,
      Icons.edit_outlined,
      Icons.description_outlined,
    ];
    // A phone held sideways has no height to spare: one row, with the four tabs
    // as plain icons at its end, so the page keeps the screen.
    final sideways = MediaQuery.sizeOf(context).height < 480;
    if (sideways) {
      return Container(
        height: 48,
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Row(children: [
          const SizedBox(width: 2),
          _MiniIcon(
              icon: Icons.undo,
              tooltip: l.barUndo(keysIn(l, 'Ctrl+Z')),
              onPressed: app.canUndo ? app.undo : null),
          _MiniIcon(
              icon: Icons.redo,
              tooltip: l.barRedo(keysIn(l, redoKeys)),
              onPressed: app.canRedo ? app.redo : null),
          Container(
              width: 1,
              height: 24,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              color: Theme.of(context).dividerColor),
          Expanded(
            child: Align(alignment: Alignment.centerLeft, child: _face(context)),
          ),
          for (var i = 0; i < _tabCount; i++)
            IconTap(
              icon: icons[i],
              label: i == 0 ? l.barTabWrite : tabs[i],
              size: 22,
              width: 44,
              height: 44,
              selected: _tab == i,
              onPressed: i == 1
                  ? () => _showInsertSheet(context)
                  : i == _tabPage
                      ? () => _showPageSheet(context)
                      : () => setState(() => _tab = i),
            ),
        ]),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          height: 48,
          child: Row(children: [
            const SizedBox(width: 2),
            _MiniIcon(
                icon: Icons.undo,
                tooltip: l.barUndo(keysIn(l, 'Ctrl+Z')),
                onPressed: app.canUndo ? app.undo : null),
            _MiniIcon(
                icon: Icons.redo,
                tooltip: l.barRedo(keysIn(l, redoKeys)),
                onPressed: app.canRedo ? app.redo : null),
            Container(
                width: 1,
                height: 24,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: Theme.of(context).dividerColor),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: AnimatedSwitcher(
                  duration: OnoteMotion.of(context, OnoteMotion.standard),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, if (current != null) current],
                  ),
                  child: _face(context),
                ),
              ),
            ),
          ]),
        ),
        Divider(height: 1, color: Theme.of(context).dividerColor),
        SizedBox(
          height: 56,
          child: Row(children: [
            for (var i = 0; i < _tabCount; i++)
              Expanded(
                child: InkWell(
                  mouseCursor: WidgetStateMouseCursor.clickable,
                  onTap: i == 1
                      // Insert and Page are sheets, not rows to scroll along.
                      ? () => _showInsertSheet(context)
                      : i == _tabPage
                          ? () => _showPageSheet(context)
                          : () => setState(() {
                          _tab = i;
                          _tabbedAwayFrom =
                              objectFaceOf(app) == ObjectFace.equation
                                  ? app.activeMath
                                  : null;
                        }),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icons[i],
                            size: 22,
                            color: _tab == i ? scheme.primary : null),
                        const SizedBox(height: 2),
                        Text(i == 0 ? l.barTabWrite : tabs[i],
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: _tab == i
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: _tab == i ? scheme.primary : null)),
                      ]),
                ),
              ),
          ]),
        ),
      ]),
    );
  }

  // ── Phone: the short Write strip, and the two sheets ─────────────────────

  /// **Put the keyboard away while a sheet is open.** The box being written in
  /// keeps its caret and selection (it is only the keyboard that is hidden), so
  /// bold, a heading or a colour still land where they should, and the sheet
  /// has the room. Tapping the box brings the keyboard back.
  void _hideKeyboard() {
    SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    });
  }

  /// What is wanted at a glance while typing, and nothing else: bold, italic,
  /// underline, bullets, a checklist, a tag, and **Aa**, which opens everything
  /// the desktop row has. The desktop row is about twenty-five controls wide;
  /// on a phone that is a scroll to reach most of them.
  Widget _phoneHomeRow(BuildContext context) {
    final l = L.of(context);
    final canFormat = app.canFormatText;
    final active = app.marksAtCaret();
    Widget fmt(IconData icon, String tip, VoidCallback fn, [MdInline? mark]) =>
        IconTap(
          icon: icon,
          label: tip,
          size: 20,
          width: 40,
          height: 44,
          selected: mark != null && active.contains(mark),
          onPressed: canFormat ? fn : null,
        );
    return Row(children: [
      fmt(Icons.format_bold, l.barBold(keysIn(l, 'Ctrl+B')), () => app.wrapSelection('**'),
          MdInline.bold),
      fmt(Icons.format_italic, l.barItalic(keysIn(l, 'Ctrl+I')), () => app.wrapSelection('*'),
          MdInline.italic),
      fmt(Icons.format_underlined, l.barUnderline(keysIn(l, 'Ctrl+U')),
          () => app.wrapSelection('++'), MdInline.underline),
      const _Div(),
      fmt(Icons.format_list_bulleted, l.barBulletList,
          () => app.toggleList(ListKind.bullet)),
      fmt(Icons.check_box_outlined, l.barCheckbox,
          () => app.toggleList(ListKind.checkbox)),
      _TagButton(app: app),
      const _Div(),
      // Everything else: headings, the rest of the styles, lists, colours,
      // font and size.
      IconTap(
        icon: Icons.text_format,
        label: l.barTextFont,
        size: 24,
        width: 44,
        height: 44,
        color: Theme.of(context).colorScheme.primary,
        onPressed: () => _showFormatSheet(context),
      ),
      // While the keyboard is up, a way to put it away (it is not obvious that
      // the system's own back gesture does it, and it hides the page).
      if (_keyboardUp) ...[
        const _Div(),
        IconTap(
          icon: Icons.keyboard_hide_outlined,
          label: l.barHideKeyboard,
          size: 22,
          width: 44,
          height: 44,
          onPressed: _hideKeyboard,
        ),
      ],
    ]);
  }

  /// The Page tab on a phone: what the page looks like and how it is laid out,
  /// as a sheet of big tiles (the desktop's strip is a row of small buttons).
  void _showPageSheet(BuildContext context) {
    _hideKeyboard();
    final l = L.of(context);
    final s = context.surfaces;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: s.chrome2,
      builder: (sheet) => SafeArea(
        child: ListenableBuilder(
          listenable: app,
          builder: (_, __) {
            final paged = app.pageProps.isPaged;
            Widget grid(List<Widget> tiles) => Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            mainAxisExtent: 72),
                    children: tiles,
                  ),
                );
            Widget bg(String v, IconData icon, String label) => _SheetTile(
                  width: null,
                  icon: icon,
                  label: label,
                  selected: app.pageProps.background == v,
                  onTap: () => app.setBackground(v),
                );
            return SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                grid([
                  bg('blank', Icons.crop_din, l.pageSheetBlank),
                  bg('grid', Icons.grid_4x4, l.pageSheetGrid),
                  bg('dotted', Icons.apps, l.pageSheetDots),
                  bg('ruled', Icons.notes, l.pageSheetRuled),
                ]),
                Divider(height: 12, color: s.border),
                grid([
                  _SheetTile(
                    width: null,
                    icon: Icons.dashboard_customize,
                    label: l.pageSheetCanvas,
                    selected: !paged,
                    onTap: () => app.setPageLayout('canvas'),
                  ),
                  _SheetTile(
                    width: null,
                    icon: Icons.description,
                    label: l.pageSheetPaper,
                    selected: paged,
                    onTap: () => app.setPageLayout('paged'),
                  ),
                  _SheetTile(
                    width: null,
                    glyph: const LineIcon(LineGlyph.snap),
                    label: l.pageSheetSnap,
                    selected: app.snapToGrid,
                    onTap: app.toggleSnap,
                  ),
                  _SheetTile(
                    width: null,
                    icon: Icons.fit_screen_outlined,
                    label: l.pageSheetFit,
                    onTap: () {
                      Navigator.of(sheet).pop();
                      app.canvas.fitTo(app.contentBounds().inflate(24));
                    },
                  ),
                ]),
                if (paged) ...[
                  Divider(height: 12, color: s.border),
                  grid([
                    for (final paper in PaperSize.all)
                      _SheetTile(
                        width: null,
                        text: paper.name,
                        selected: app.pageProps.paperSize == paper.name,
                        onTap: () => app.setPageLayout('paged', paper: paper.name),
                      ),
                    _SheetTile(
                      width: null,
                      icon: Icons.screen_rotation_outlined,
                      label: l.objectRowLandscape,
                      selected: app.pageProps.landscape,
                      onTap: () => app.setPageLayout('paged',
                          landscape: !app.pageProps.landscape),
                    ),
                  ]),
                ],
                Divider(height: 12, color: s.border),
                grid([
                  _SheetTile(
                    width: null,
                    icon: Icons.toc,
                    label: l.barPageOverview,
                    onTap: () {
                      Navigator.of(sheet).pop();
                      app.togglePageOverview();
                    },
                  ),
                ]),
                const SizedBox(height: 8),
              ]),
            );
          },
        ),
      ),
    );
  }

  /// Everything the Write row has, in a sheet, in groups with big targets.
  void _showFormatSheet(BuildContext context) {
    _hideKeyboard();
    final l = L.of(context);
    final s = context.surfaces;
    String plain(String label) => label.split('  (').first;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: s.chrome2,
      builder: (sheet) => SafeArea(
        child: ListenableBuilder(
          listenable: app,
          builder: (_, __) {
            final can = app.canFormatText;
            final on = app.marksAtCaret();
            Widget tile(IconData icon, String label, VoidCallback fn,
                    {MdInline? mark, bool close = false}) =>
                _SheetTile(
                  icon: icon,
                  label: plain(label),
                  selected: mark != null && on.contains(mark),
                  onTap: can
                      ? () {
                          fn();
                          if (close) Navigator.of(sheet).pop();
                        }
                      : null,
                );
            Widget group(List<Widget> tiles) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Wrap(spacing: 8, runSpacing: 8, children: tiles),
                );
            final dark = Theme.of(context).brightness == Brightness.dark;
            return SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                group([
                  tile(Icons.format_bold, l.barBold(keysIn(l, 'Ctrl+B')), () => app.wrapSelection('**'),
                      mark: MdInline.bold),
                  tile(Icons.format_italic, l.barItalic(keysIn(l, 'Ctrl+I')),
                      () => app.wrapSelection('*'), mark: MdInline.italic),
                  tile(Icons.format_underlined, l.barUnderline(keysIn(l, 'Ctrl+U')),
                      () => app.wrapSelection('++'), mark: MdInline.underline),
                  tile(Icons.strikethrough_s, l.barStrikethrough,
                      () => app.wrapSelection('~~'), mark: MdInline.strike),
                  tile(Icons.code, l.barInlineCode, () => app.wrapSelection('`'),
                      mark: MdInline.code),
                ]),
                Divider(height: 12, color: s.border),
                group([
                  tile(Icons.title, l.barHeading1, () => app.toggleLinePrefix('# ')),
                  _SheetTile(
                      text: 'H2',
                      onTap: can ? () => app.toggleLinePrefix('## ') : null),
                  _SheetTile(
                      text: 'H3',
                      onTap: can ? () => app.toggleLinePrefix('### ') : null),
                  tile(Icons.format_quote, l.barQuote,
                      () => app.toggleLinePrefix('> ')),
                ]),
                Divider(height: 12, color: s.border),
                group([
                  tile(Icons.format_list_bulleted, l.barBulletList,
                      () => app.toggleList(ListKind.bullet)),
                  tile(Icons.format_list_numbered, l.barNumberedList,
                      () => app.toggleList(ListKind.numbered)),
                  tile(Icons.check_box_outlined, l.barCheckbox,
                      () => app.toggleList(ListKind.checkbox)),
                ]),
                Divider(height: 12, color: s.border),
                group([
                  _SheetTile(
                    icon: Icons.format_color_text,
                    label: plain(l.barTextColour),
                    swatch: app.lastColor == 'auto'
                        ? context.surfaces.textPrimary
                        : null,
                    onTap: can
                        ? () async {
                            final hex = await showOnoteColorPicker(context, app,
                                initial: app.lastColor);
                            if (hex != null) app.applyTextColor(hex);
                          }
                        : null,
                  ),
                  _SheetTile(
                    icon: Icons.border_color,
                    label: plain(l.barHighlight),
                    swatch: inlineHighlightColour(app.lastHighlight, dark),
                    selected: app.selectionIsHighlighted,
                    onTap: can
                        ? () async {
                            final hex = await showOnoteColorPicker(context, app,
                                initial: app.lastHighlight,
                                kind: ColourFor.highlight,
                                title: l.colourHighlightTitle);
                            _useHighlight(app, hex);
                          }
                        : null,
                  ),
                  _SheetTile(
                    icon: Icons.font_download_outlined,
                    label: plain(l.barTextFont),
                    onTap: can
                        ? () async {
                            final f = await showFontPicker(context,
                                current: app.activeEditor?.block
                                    .content['font'] as String?);
                            if (f != null) app.setActiveBlockFont(f);
                          }
                        : null,
                  ),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Row(children: [
                    _FontSizeField(app: app, enabled: can),
                  ]),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }

  /// Everything you can add to the page, as a grid: the same list the desktop's
  /// Insert row and right-click menu use. What this build cannot do yet is shown
  /// greyed, not left out.
  void _showInsertSheet(BuildContext context) {
    _hideKeyboard();
    final l = L.of(context);
    final s = context.surfaces;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: s.chrome2,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          // A grid, so the sheet is the full width of the screen with the
          // tiles filling it (a Wrap shrank the sheet to its own width).
          child: GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 72),
            children: [
              for (final item in [
                ...kInsertRibbon,
                ...kInsertItems.where((i) => !i.onRibbon),
              ])
                _SheetTile(
                  width: null,
                  icon: item.icon,
                  label: item.label(l),
                  note: item.available ? null : l.insertNotYet,
                  onTap: item.available
                      ? () {
                          Navigator.of(sheet).pop();
                          item.run(context, app, insertAnchor(app, item));
                        }
                      : null,
                ),
              // Not an insert, but it is where the design puts it: the one
              // place on the phone with a name for "get this out of here".
              _SheetTile(
                width: null,
                icon: Icons.ios_share,
                label: l.barExport,
                onTap: () {
                  Navigator.of(sheet).pop();
                  showExportDialog(context, app);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── HOME: history + text formatting ──────────────────────────────────

  // ── The parts every tab is built from (§7a.2c) ─────────────────────────

  static const _divider = ToolbarControl.separator(inline: CommandDivider());

  Future<void> _pickFont(BuildContext context) async {
    final f = await showFontPicker(context,
        current: app.activeEditor?.block.content['font'] as String?);
    if (f != null) app.setActiveBlockFont(f);
  }

  // ── HOME ──────────────────────────────────────────────────────────────

  /// **Home, in the order people already know** (board: Ribbon, 30 Nov):
  /// what they set first (style, font, size), the marks inside a line, colour
  /// beside the marks it goes with, the kinds of line, then Tag — what makes
  /// this a notes app rather than a word processor — at the end where the eye
  /// lands after the familiar part.
  ///
  /// **The row never changes shape.** Every command holds its place always;
  /// with no text box to act on it greys out and its tooltip says why. An
  /// earlier version collapsed to three group heads with nothing focused, and
  /// clicking into a box then shoved everything across the toolbar at the
  /// moment the student started using it (§7a.2).
  static List<(IconData, String, String, MdInline)> _lines(L l) => [
        (
          Icons.format_underlined,
          l.barUnderline(keysIn(l, 'Ctrl+U')),
          '++',
          MdInline.underline
        ),
        (Icons.strikethrough_s, l.barStrikethrough, '~~', MdInline.strike),
        (Icons.subscript, l.barSubscript, '~', MdInline.subscript),
        (Icons.superscript, l.barSuperscript, '^', MdInline.superscript),
      ];

  /// Several of a kind on one button: its main half does [first], the arrow
  /// lists them all.
  ToolbarControl _splitMenu({
    required List<(IconData, String, bool, VoidCallback)> choices,
    required int first,
    required String? tooltip,
    required bool enabled,
    int? foldRank,
  }) =>
      ToolbarControl(
        width: _Split.widthNamed + 2,
        slimWidth: _Split.width + 2,
        icon: choices[first].$1,
        label: choices[first].$2,
        foldRank: foldRank,
        inline: _MenuSplit(
            choices: choices,
            first: first,
            tooltip: tooltip ?? choices[first].$2,
            enabled: enabled),
        submenu: [
          for (final (icon, name, _, act) in choices)
            ToolbarSubmenuItem(
                icon: icon, label: name, onPressed: enabled ? act : null),
        ],
      );

  List<ToolbarControl> _homeControls(BuildContext context) {
    final l = L.of(context);
    final canFormat = app.canFormatText;
    final why = l.barClickIntoTextBox;
    // What is switched ON at the caret. With the markers hidden in the
    // editor, these buttons are the ONLY thing that can tell a student
    // whether the word they are in is already bold.
    final active = app.marksAtCaret();
    ToolbarControl mark(
            IconData icon, String name, String marker, MdInline kind,
            {int? foldRank}) =>
        glyphControl(icon, canFormat ? name : why,
            canFormat ? () => app.wrapSelection(marker) : null,
            label: name, selected: active.contains(kind), foldRank: foldRank);
    ToolbarControl line(IconData icon, String name, VoidCallback fn) =>
        glyphControl(icon, canFormat ? name : why, canFormat ? fn : null,
            label: name);
    // **`auto` is not a colour**, so the bar under the button shows what the
    // text will actually come out as, the way the pen's own swatch does.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final curHighlight = inlineHighlightColour(app.lastHighlight, dark);
    final lcv = int.tryParse(app.lastColor, radix: 16) ?? 0;
    final curColor = app.lastColor == 'auto'
        ? context.surfaces.textPrimary
        : app.lastColor.length == 8
            ? Color(((lcv & 0xFF) << 24) | (lcv >> 8))
            : Color(0xFF000000 | lcv);
    Future<void> pickColour([BuildContext? at]) async {
      final hex = await showOnoteColorPicker(context, app,
          initial: app.lastColor,
          anchor: at == null ? null : anchorRectOf(at));
      if (hex != null) app.applyTextColor(hex);
    }

    Future<void> pickHighlight([BuildContext? at]) async {
      // No Automatic entry: a highlight has no "whatever contrasts with the
      // page" answer. Taking one off is the button's main half.
      final hex = await showOnoteColorPicker(context, app,
          initial: app.lastHighlight,
          kind: ColourFor.highlight,
          title: l.colourHighlightTitle,
          anchor: at == null ? null : anchorRectOf(at));
      _useHighlight(app, hex);
    }

    final font = app.inTextBox ? () => _pickFont(context) : null;
    return [
      ToolbarControl(
        width: _StyleField.width + 4,
        icon: Icons.text_fields,
        label: l.barStyle,
        inline: _StyleField(app: app, enabled: canFormat),
        submenu: [
          for (final (prefix, name) in _StyleField.styles(l))
            ToolbarSubmenuItem(
                icon: Icons.short_text,
                label: name,
                onPressed:
                    canFormat ? () => app.setLineStyle(prefix) : null),
        ],
      ),
      // The font folds first: style and size change more often in notes.
      ToolbarControl(
        width: _FontField.width + 4,
        icon: Icons.font_download_outlined,
        label: l.barTextFont,
        foldRank: 1000,
        onPressed: font,
        inline: _FontField(app: app, onPressed: font),
      ),
      ToolbarControl(
        width: _FontSizeField.width + 4,
        icon: Icons.format_size,
        label: l.barTextSize,
        inline: _FontSizeField(app: app, enabled: app.inTextBox),
        submenu: [
          ToolbarSubmenuItem(
              icon: Icons.format_size,
              label: l.barFontSizeDefault,
              onPressed: app.inTextBox
                  ? () => app.setActiveBlockFontSize(null)
                  : null),
          for (final s in _FontSizeField.sizes)
            ToolbarSubmenuItem(
                icon: Icons.format_size,
                label: l.barFontSizePt(s.toStringAsFixed(0)),
                onPressed: app.inTextBox
                    ? () => app.setActiveBlockFontSize(s)
                    : null),
        ],
      ),
      _divider,
      // Bold, italic and underline stay to the last.
      mark(Icons.format_bold, l.barBold(keysIn(l, 'Ctrl+B')), '**', MdInline.bold, foldRank: -3),
      mark(Icons.format_italic, l.barItalic(keysIn(l, 'Ctrl+I')), '*', MdInline.italic,
          foldRank: -2),
      _splitMenu(
        choices: [
          for (final (icon, name, marker, kind) in _lines(l))
            (icon, name, active.contains(kind), () => app.wrapSelection(marker))
        ],
        // Whichever of them is on here, so the button can take it off.
        first: math.max(
            0, _lines(l).indexWhere((m) => active.contains(m.$4))),
        tooltip: canFormat ? null : why,
        enabled: canFormat,
        foldRank: -1,
      ),
      _divider,
      // Split buttons (§7a.2): the main half applies the current colour, the
      // arrow opens the picker.
      ToolbarControl(
        width: _ColourSplit.widthNamed + 2,
        slimWidth: _ColourSplit.width + 2,
        icon: Icons.format_color_text,
        label: l.barTextColour,
        onPressed: canFormat ? pickColour : null,
        inline: _ColourSplit(
          icon: Icons.format_color_text,
          tooltip: canFormat ? l.barTextColour : why,
          colour: curColor,
          onApply: canFormat ? () => app.applyTextColor(app.lastColor) : null,
          onPick: canFormat ? pickColour : null,
        ),
      ),
      ToolbarControl(
        width: _ColourSplit.widthNamed + 2,
        slimWidth: _ColourSplit.width + 2,
        icon: Icons.border_color,
        label: l.barHighlight,
        onPressed: canFormat ? pickHighlight : null,
        inline: _ColourSplit(
          icon: Icons.border_color,
          tooltip: canFormat ? l.barHighlight : why,
          colour: curHighlight,
          lit: app.selectionIsHighlighted,
          onApply: canFormat ? app.toggleHighlight : null,
          onPick: canFormat ? pickHighlight : null,
        ),
      ),
      // A broom: the eraser is Draw's, and the crossed-out T read as
      // subscript (owner, 30 Nov).
      line(Icons.cleaning_services_outlined, l.barClearFormatting,
          app.clearFormatting),
      _divider,
      _splitMenu(
        choices: [
          for (final (icon, name, kind) in [
            (Icons.format_list_bulleted, l.barBulletList, ListKind.bullet),
            (Icons.format_list_numbered, l.barNumberedList, ListKind.numbered),
            (Icons.check_box_outlined, l.barCheckbox, ListKind.checkbox),
          ])
            (
              icon,
              name,
              false,
              () {
                setState(() => _list = kind);
                app.toggleList(kind);
              }
            )
        ],
        // The one used last: a person making checklists makes several.
        first: _list.index,
        tooltip: canFormat ? null : why,
        enabled: canFormat,
      ),
      line(Icons.horizontal_rule, l.barLine, app.insertLineBelow),
      _divider,
      // Always on: with no words open it makes a link to a page.
      glyphControl(
          Icons.link,
          canFormat ? keysIn(l, 'Ctrl+K') : l.insertLinkToPage,
          () => insertPageLink(context, app, Offset.zero),
          label: l.insertPageLink),
      // Tags (TEXT-5). OneNote users organise around these, so they get a
      // place of their own on Home rather than a submenu. No name under the
      // icon (owner, 1 Dec 2026): nothing else on Home has one, so it stood
      // out, and the tooltip names it. No card button beside it (owner,
      // 30 Nov): Insert > Flashcard makes a card, and Tag > Question or
      // Definition turns a line into one.
      ToolbarControl(
        width: kCommandIconWidthNamed + 12,
        slimWidth: kCommandIconWidth + 12,
        icon: Icons.label_outline,
        label: l.barTag,
        inline: _TagButton(app: app),
        submenu: [
          for (final k in TagKind.pickable)
            ToolbarSubmenuItem(
                icon: k.icon,
                label: k.label(l),
                onPressed: app.inTextBox
                    ? () => app.toggleTagOnSelection(k)
                    : null),
        ],
      ),
    ];
  }

  Widget _tabButton(ColorScheme scheme, int i, String label) {
    final on = _tab == i;
    return InkWell(
      key: _tabKeys[i],
      mouseCursor: WidgetStateMouseCursor.clickable,
      borderRadius: BorderRadius.circular(6),
      // **The one thing that writes `_tab`.** Nothing else in the app may,
      // which is the whole of the answer to "don't force any navigation".
      onTap: () => setState(() {
        if (i != _tab) _tabDir = i > _tab ? 1 : -1;
        _tab = i;
        // Chosen deliberately, so it beats the equation's loan of the row —
        // for THIS equation, and no other.
        _tabbedAwayFrom =
            objectFaceOf(app) == ObjectFace.equation ? app.activeMath : null;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: on ? FontWeight.w600 : FontWeight.w400,
            color: on ? scheme.primary : null,
          ),
        ),
      ),
    );
  }

  // ── INSERT ────────────────────────────────────────────────────────────

  /// **Insert renders the catalog** — the same list the canvas's right-click
  /// menu renders, so the two cannot say different things — as named
  /// commands in three groups: making something, bringing something in, and
  /// pointing at something that already exists. [kRibbonOrder] is the row's
  /// own order, and a test pins it against the catalog.
  List<ToolbarControl> _insertControls(BuildContext context) {
    final l = L.of(context);
    return [
      for (final item in kInsertRibbon) ...[
        if (kRibbonBreaksBefore.contains(item.id)) _divider,
        namedControl(
          context,
          icon: item.icon,
          label: item.label(l),
          dropdown: item.extras.isNotEmpty,
          inline: _InsertButton(app: app, item: item),
          // Null where this build cannot do it, which greys the folded entry
          // rather than removing it.
          onPressed: item.available
              ? () => item.run(context, app, insertAnchor(app, item))
              : null,
          submenu: item.extras.isEmpty
              ? null
              : [
                  // The command itself first: folding must not cost it the
                  // one action it had before it grew a menu.
                  ToolbarSubmenuItem(
                    icon: item.icon,
                    label: item.label(l),
                    onPressed: item.available
                        ? () => item.run(context, app, insertAnchor(app, item))
                        : null,
                  ),
                  for (final extra in item.extras)
                    ToolbarSubmenuItem(
                      icon: extra.icon,
                      label: extra.label(l),
                      onPressed: extra.available
                          ? () =>
                              extra.run(context, app, insertAnchor(app, extra))
                          : null,
                    ),
                ],
        ),
      ],
    ];
  }

  // ── DRAW ──────────────────────────────────────────────────────────────

  List<ToolbarControl> _drawControls(BuildContext context) {
    final l = L.of(context);
    final scheme = Theme.of(context).colorScheme;
    // **The eraser lights up while the pen's button is held**, so a student
    // can see the app was told about the button at all.
    ToolbarControl tool(Tool t, String name, String tip,
        {IconData? icon, Widget? glyph}) {
      final on = app.tool == t || (t == Tool.eraser && app.penErasing);
      return namedControl(context,
          icon: icon ?? Icons.cleaning_services_outlined,
          glyph: glyph,
          label: name,
          tooltip: tip,
          selected: on,
          onPressed: () => app.setTool(t));
    }

    final highlighting = app.tool == Tool.highlighter;
    final colors =
        highlighting ? OnoteColors.highlighterColors : OnoteColors.penColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // The "automatic" pen swatch is drawn as the ink it will actually put
    // down, which in dark mode is the light ink.
    Color swatchColor(Color c) =>
        (!highlighting && c == OnoteColors.graphite900 && dark)
            ? OnoteColors.moon100
            : c;
    String inkOf(int i, Color c) =>
        (!highlighting && i == 0) ? 'auto' : inkHexOf(c);

    // Picking a colour with ink selected recolours it; otherwise it picks up
    // the pen, because choosing a colour is a decision to write in it.
    void useInk(String ink) {
      app.setInkColor(ink);
      if (app.hasInkSelection) {
        app.recolorSelectedInk(ink);
      } else if (app.tool != Tool.pen && app.tool != Tool.highlighter) {
        app.setTool(Tool.pen);
      }
    }

    // The picker keeps a colour made on its wheel in My colours itself; a
    // swatch picked from it is not added (it is already on the panel).
    Future<void> moreColours([BuildContext? at]) async {
      final picked = await showOnoteColorPicker(context, app,
          initial: app.inkColor,
          kind: highlighting ? ColourFor.highlighter : ColourFor.pen,
          title: highlighting
              ? l.barInkHighlighterColourTitle
              : l.barInkColourTitle,
          anchor: at == null ? null : anchorRectOf(at));
      if (picked == null) return;
      useInk(picked == kColourAuto
          ? kColourAuto
          : '#${picked.replaceFirst('#', '')}');
    }

    final presets = {for (final (i, c) in colors.indexed) inkOf(i, c)};
    final recents = [
      for (final hex in app.customColors)
        if (!presets.contains('#${hex.replaceFirst('#', '')}')) hex,
    ].take(2).toList();
    final names = _highlighting(highlighting)(l);
    final swatches = <(String, Color, String)>[
      for (final (i, c) in colors.indexed)
        (inkOf(i, c), swatchColor(c), names[i]),
      for (final hex in recents)
        (
          '#${hex.replaceFirst('#', '')}',
          onoteColorFromHex(hex) ?? scheme.onSurface,
          '#$hex'
        ),
    ];
    final shapes = <(InkShape?, IconData, String)>[
      (null, Icons.draw_outlined, l.inkShapeFreehand),
      (InkShape.line, Icons.horizontal_rule, InkShape.line.tooltip(l)),
      (InkShape.arrow, Icons.arrow_right_alt, InkShape.arrow.tooltip(l)),
      (InkShape.rectangle, Icons.crop_square, InkShape.rectangle.tooltip(l)),
      (InkShape.ellipse, Icons.circle_outlined, InkShape.ellipse.tooltip(l)),
      (InkShape.triangle, Icons.change_history, InkShape.triangle.tooltip(l)),
    ];
    return [
      tool(Tool.select, l.drawSelect, l.barToolSelect,
          icon: Icons.near_me_outlined),
      tool(Tool.text, l.drawText, l.barToolText, icon: Icons.text_fields),
      _divider,
      tool(Tool.pen, l.drawPen, l.barToolPen, icon: Icons.edit_outlined),
      tool(Tool.highlighter, l.drawHighlighter, l.barToolHighlighter,
          icon: Icons.border_color_outlined),
      tool(Tool.eraser, l.drawEraser, l.barToolEraser,
          glyph: const _EraserGlyph()),
      tool(Tool.lasso, l.drawLasso, l.barToolLasso,
          icon: Icons.gesture_outlined),
      _divider,
      // Two rows of three, so six shapes cost the width of three.
      ToolbarControl(
        width: _Grid2.widthFor(shapes.length, names: true),
        slimWidth: _Grid2.widthFor(shapes.length, names: false),
        icon: Icons.category_outlined,
        label: l.drawShapes,
        submenu: [
          for (final (shape, icon, name) in shapes)
            ToolbarSubmenuItem(
                icon: icon,
                label: name,
                onPressed: () => app.setInkShape(shape)),
        ],
        inline: _Grid2(cells: [
          for (final (shape, icon, name) in shapes)
            (cell) => CommandIcon(
                icon: icon,
                tooltip: name,
                size: cell,
                selected: app.inkShape == shape,
                onPressed: () => app.setInkShape(shape)),
        ]),
      ),
      namedControl(context,
          icon: Icons.interests_outlined,
          label: l.drawAutoShapes,
          tooltip: l.drawAutoShapesTip,
          selected: app.autoShapes,
          onPressed: () => app.setAutoShapes(!app.autoShapes)),
      _divider,
      ToolbarControl(
        width: _Grid2.widthFor(swatches.length, names: true) +
            _Grid2.widthFor(2, names: true),
        slimWidth: _Grid2.widthFor(swatches.length, names: false) +
            _Grid2.widthFor(2, names: false),
        icon: Icons.palette_outlined,
        label: l.navColour,
        submenu: [
          for (final (ink, _, name) in swatches)
            ToolbarSubmenuItem(
                icon: Icons.circle, label: name, onPressed: () => useInk(ink)),
          ToolbarSubmenuItem(
              icon: Icons.palette_outlined,
              label: l.barInkMoreColours,
              onPressed: moreColours),
          ToolbarSubmenuItem(
              icon: Icons.colorize_outlined,
              label: l.barInkPickColour,
              onPressed: () => app.setPickingInkColor(!app.pickingInkColor)),
        ],
        inline: Row(mainAxisSize: MainAxisSize.min, children: [
          _Grid2(cells: [
            for (final (ink, shown, name) in swatches)
              (cell) => _Swatch(
                  colour: shown,
                  tooltip: name,
                  cell: cell,
                  on: app.inkColor == ink,
                  onTap: () => useInk(ink)),
          ]),
          _Grid2(cells: [
            (cell) => Builder(
                builder: (at) => CommandIcon(
                    icon: Icons.palette_outlined,
                    tooltip: l.barInkMoreColours,
                    size: cell,
                    onPressed: () => moreColours(at))),
            (cell) => CommandIcon(
                icon: Icons.colorize_outlined,
                tooltip: l.barInkPickColour,
                size: cell,
                selected: app.pickingInkColor,
                onPressed: () => app.setPickingInkColor(!app.pickingInkColor)),
          ]),
        ]),
      ),
      _divider,
      if (app.pickingInkColor)
        _hint(context, l.barInkPickingHint)
      else
        namedControl(
          context,
          icon: Icons.line_weight,
          label: l.drawSize,
          dropdown: true,
          inline: PenSizeButton(
            app: app,
            sizes: kPenSizes,
            label: _penSizeLabel,
            onExact: (c) => _showExactPenSize(c, app),
          ),
          submenu: [
            for (final v in kPenSizes)
              ToolbarSubmenuItem(
                  icon: Icons.line_weight,
                  label: _penSizeLabel(v),
                  onPressed: () {
                    app.penSize = v;
                    app.refresh();
                  }),
          ],
        ),
      // What a tool needs while it is in hand. Transient: these come and go
      // with the tool, so they never decide whether the names fit.
      if (app.tool == Tool.eraser) ...[
        const ToolbarControl.separator(
            inline: CommandDivider(), transient: true),
        ToolbarControl(
          width: _eraserModesWidth(context, l),
          icon: Icons.cleaning_services_outlined,
          label: l.barToolEraser,
          transient: true,
          submenu: [
            for (final m in EraserMode.values)
              ToolbarSubmenuItem(
                  icon: Icons.cleaning_services_outlined,
                  label: m.label(l),
                  onPressed: () => app.setEraserMode(m)),
          ],
          inline: SegmentedButton<EraserMode>(
            segments: [
              for (final m in EraserMode.values)
                ButtonSegment(
                    value: m,
                    label: Text(m.label(l),
                        style: const TextStyle(fontSize: 11))),
            ],
            selected: {app.eraserMode},
            onSelectionChanged: (s) => app.setEraserMode(s.first),
            showSelectedIcon: false,
            style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap),
          ),
        ),
        _hint(
            context,
            app.eraserMode == EraserMode.area
                ? l.barEraserSplit
                : l.barEraserWhole),
      ],
      if (app.tool == Tool.lasso) _hint(context, l.barLassoHint),
    ];
  }

  /// A line that only explains. It goes first when there is no room, and is
  /// not listed under More.
  ToolbarControl _hint(BuildContext context, String text) {
    final style = TextStyle(fontSize: 11, color: context.surfaces.textSecondary);
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    return ToolbarControl(
      width: tp.width.ceilToDouble() + 16,
      icon: Icons.info_outline,
      label: text,
      foldable: false,
      transient: true,
      foldRank: 100000,
      inline: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(text, maxLines: 1, softWrap: false, style: style),
      ),
    );
  }

  static double _eraserModesWidth(BuildContext context, L l) {
    var w = 0.0;
    for (final m in EraserMode.values) {
      final tp = TextPainter(
        text: TextSpan(
            text: m.label(l), style: const TextStyle(fontSize: 11)),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      w += tp.width + 34;
    }
    return w.ceilToDouble() + 8;
  }
}

List<String> Function(L) _highlighting(bool on) =>
    on ? _highlighterNames : _penNames;


List<String> _penNames(L l) => [
      l.colourAutomatic,
      l.colourBlue,
      l.colourRed,
      l.colourGreen,
      l.colourPurple,
      l.colourGold,
    ];

/// The same, in [OnoteColors.highlighterColors] order.
List<String> _highlighterNames(L l) =>
    [l.colourYellow, l.colourGreen, l.colourPink, l.colourBlue];

/// An icon button that fits the 32 px tab row.
///
/// `IconButton` reserves a 40 px hit target, which is right everywhere else in
/// the app and eight pixels too tall here — enough to push the whole row and
/// break the "the chrome never changes height" invariant.
class _MiniIcon extends StatelessWidget {
  const _MiniIcon(
      {required this.icon, required this.tooltip, required this.onPressed});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Read by a screen reader only. Undo and redo are the best-known icons there
  /// are, so there is no bubble.
  @override
  Widget build(BuildContext context) =>
      IconTap(icon: icon, label: tooltip, onPressed: onPressed);
}

/// `H1` / `H2` / `H3` on the Home row.
///
class _Div extends StatelessWidget {
  const _Div();
  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 22,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        color: Theme.of(context).dividerColor,
      );
}

/// Font-size control for the text block being edited (TEXT-1).
///
/// A dropdown of the sizes people actually use, plus the current value shown
/// even when it came from an import — OneNote pages carry per-box sizes, and
/// before this there was no way to see or change them.
class _FontSizeField extends StatelessWidget {
  const _FontSizeField({required this.app, required this.enabled});
  final AppState app;
  final bool enabled;

  static const double width = 72; // room for "10.5 pt" and the arrow

  static const sizes = <double>[
    8,
    9,
    10,
    11,
    12,
    14,
    16,
    18,
    20,
    24,
    28,
    36,
    48
  ];

  // **Listens for itself**, because the bar around it does not rebuild for a
  // keystroke that changes nothing it shows (`memo.dart`) — and with a key,
  // so it only rebuilds when the size shown in the field actually changes.
  @override
  Widget build(BuildContext context) => MemoBuilder(
        listenable: app,
        inputs: () => [app, enabled, app.activeBlockFontSize],
        builder: _build,
      );

  Widget _build(BuildContext context) {
    final l = L.of(context);
    // Stored px → pt for display. A box with no size of its own shows the
    // size it is actually drawn at, not a dash (owner, 30 Nov: "id like it to
    // show the actual font size"). With no text box there is nothing to
    // measure, and the field is greyed.
    final px = app.activeBlockFontSize;
    final pt = (px ?? kTextBlockFontPx) * 72.0 / 120.0;
    // With its unit, as the menu gives it (owner: "9pt rather than just 9").
    final label = !enabled
        ? '–'
        : l.barFontSizePt(
            pt % 1 == 0 ? pt.toStringAsFixed(0) : pt.toStringAsFixed(1));
    return MenuAnchor(
        builder: (context, controller, _) => _ValueField(
          width: width,
          value: label,
          tooltip: enabled ? l.barTextSize : l.barClickIntoTextBox,
          onPressed: enabled
              ? () => controller.isOpen ? controller.close() : controller.open()
              : null,
        ),
        menuChildren: [
          MenuItemButton(
            onPressed: () => app.setActiveBlockFontSize(null),
            child: Text(l.barFontSizeDefault),
          ),
          for (final s in sizes)
            MenuItemButton(
              onPressed: () => app.setActiveBlockFontSize(s),
              child: Text(l.barFontSizePt(s.toStringAsFixed(0))),
            ),
        ],
    );
  }
}

/// The tag button on Home: applies a tag to the caret's line, and shows which
/// tags that line already carries.
///
/// A menu rather than a row of buttons because the set is open-ended (nine
/// built-ins plus, later, user-defined ones) and the toolbar is already dense.
class _TagButton extends StatelessWidget {
  const _TagButton({required this.app});
  final AppState app;

  // **Listens for itself**, because the bar around it does not rebuild for a
  // keystroke that changes nothing it shows (`memo.dart`) — and with a key,
  // so it only rebuilds when the tags on the caret's line change.
  @override
  Widget build(BuildContext context) => MemoBuilder(
        listenable: app,
        inputs: () => [app, app.inTextBox,
              _CommandBarState._mask(app.tagsAtCaret(), TagKind.values)],
        builder: _build,
      );

  Widget _build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    final active = app.tagsAtCaret();
    // A tag belongs to a LINE of a text box, so it stays off on a card's side.
    final enabled = app.inTextBox;
    final icon = active.isEmpty ? Icons.label_outline : active.first.icon;
    return MenuAnchor(
      builder: (context, controller, _) => CommandIcon(
        icon: icon,
        dropdown: true,
        tooltip: !enabled
            ? l.barClickIntoTextBox
            : active.isEmpty
                ? l.barTagLine
                : l.barTagged(active.map((k) => k.label(l)).join(', ')),
        onPressed: enabled
            ? () => controller.isOpen ? controller.close() : controller.open()
            : null,
        // The tag on the caret's line shows in its own colour.
        child: active.isEmpty || !enabled
            ? null
            : Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon,
                    size: commandIconGlyph(context),
                    color: active.first.color),
                const Icon(Icons.arrow_drop_down, size: 13),
              ]),
      ),
      menuChildren: [
        for (final k in TagKind.pickable)
          MenuItemButton(
            leadingIcon: Icon(k.icon, size: 16, color: k.color),
            trailingIcon: active.contains(k)
                ? Icon(Icons.check, size: 16, color: scheme.primary)
                : null,
            onPressed: () => app.toggleTagOnSelection(k),
            child: Text(k.label(l)),
          ),
        // Dating a tag belongs here, beside applying one — a deadline you could
        // only set from a separate panel would be a feature most people never
        // found, and the line you want to date is the line you are on.
        if (active.isNotEmpty) ...[
          const Divider(height: 1),
          MenuItemButton(
            leadingIcon: const Icon(Icons.event_outlined, size: 16),
            onPressed: () => _setDue(context),
            child: Text(_dueOfCaret() == null ? l.barDueDateSet : l.barDueDateChange),
          ),
          if (_dueOfCaret() != null)
            MenuItemButton(
              leadingIcon: const Icon(Icons.event_busy_outlined, size: 16),
              onPressed: _clearDue,
              child: Text(l.barDueDateClear),
            ),
        ],
      ],
    );
  }

  /// The dated tag on the caret's line, if any. One date per line rather than
  /// one per tag: a line tagged both To Do and Important has one deadline, and
  /// asking which of the two icons owns it is a question nobody wants.
  NoteTag? _dueOfCaret() {
    final b = app.caretBlock();
    if (b == null) return null;
    final line = app.caretLineIndex();
    for (final t in NoteTag.listFrom(b.content)) {
      if (t.line == line && t.due != null) return t;
    }
    return null;
  }

  Future<void> _setDue(BuildContext context) async {
    final b = app.caretBlock();
    if (b == null) return;
    final line = app.caretLineIndex();
    final tags = [
      for (final t in NoteTag.listFrom(b.content))
        if (t.line == line) t
    ];
    if (tags.isEmpty) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final existing = _dueOfCaret()?.dueDate;
    final l = L.of(context);
    final picked = await showDatePicker(
      context: context,
      initialDate: existing != null && !existing.isBefore(today)
          ? existing
          : DateTime(today.year, today.month, today.day + 7),
      firstDate: DateTime(today.year, today.month, today.day - 365),
      lastDate: DateTime(today.year + 5, today.month, today.day),
      helpText: l.barDueDatePickerTitle,
      confirmText: l.barDueDatePickerConfirm,
    );
    if (picked == null) return;
    // Onto the first tag on the line, and any other dated tag there is cleared,
    // so the line keeps exactly one deadline however it was tagged.
    app.setTagDue(b.id, line, tags.first.kind, picked,
        kindKey: tags.first.kindKey);
    for (final t in tags.skip(1)) {
      if (t.due != null) {
        app.setTagDue(b.id, line, t.kind, null, kindKey: t.kindKey);
      }
    }
  }

  void _clearDue() {
    final b = app.caretBlock();
    if (b == null) return;
    final line = app.caretLineIndex();
    for (final t in NoteTag.listFrom(b.content)) {
      if (t.line == line && t.due != null) {
        app.setTagDue(b.id, line, t.kind, null, kindKey: t.kindKey);
      }
    }
  }
}

/// Study button with a due badge.
///
/// The count is the feature's entire nudge — "12 due" the week before an exam
/// is what turns notes into revision, and a bare icon says nothing.
class _StudyButton extends StatelessWidget {
  const _StudyButton({required this.app});
  final AppState app;

  /// How close an exam has to be before the badge changes colour. A week is
  /// when revision stops being a good intention, and it keeps the accent rare
  /// enough to still mean something when it appears.
  static const _urgentDays = 7;

  // **Listens for itself**, because the bar around it does not rebuild for a
  // keystroke that changes nothing it shows (`memo.dart`) — and with a key,
  // so it only rebuilds when the badge's own numbers move.
  @override
  Widget build(BuildContext context) => MemoBuilder(
        listenable: app,
        inputs: () => [app,
              app.showStudyPanel,
              app.activeSectionId,
              // The counts themselves: a card falling due, or a line tagged
              // into being one, must light the badge without waiting for
              // something else to change.
              app.study.deckCounts(sectionId: app.activeSectionId),
              app.study.examDate(app.activeSectionId)],
        builder: _build,
      );

  Widget _build(BuildContext context) {
    final l = L.of(context);
    final (due, total) = app.study.deckCounts(sectionId: app.activeSectionId);
    // Read from the date map and the counts already in hand — deliberately not
    // through `examPlanFor`, which would walk the deck a second time on a
    // widget that rebuilds with every keystroke.
    final exam = app.study.examDate(app.activeSectionId);
    final daysLeft =
        exam == null ? null : daysBetween(DateTime.now(), exam);
    final urgent =
        daysLeft != null && daysLeft >= 0 && daysLeft <= _urgentDays && due > 0;
    final countdown = daysLeft == null || daysLeft < 0
        ? ''
        : l.barStudyExamCountdown(countdownIn(l, daysLeft));
    return Tooltip(
      message: total == 0
          ? l.barStudyEmpty
          : l.barStudyDue(due, total, countdown),
      child: Stack(clipBehavior: Clip.none, children: [
        IconButton(
          icon: const Icon(Icons.school_outlined, size: 18),
          isSelected: app.showStudyPanel,
          visualDensity: VisualDensity.compact,
          onPressed: app.toggleStudyPanel,
        ),
        if (due > 0)
          // Brass once the exam is inside a week. Colour never carries this
          // alone (style guide §3.5) — the tooltip says how many days.
          CountBadge(count: due, tone: urgent ? BadgeTone.warn : BadgeTone.plain),
      ]),
    );
  }
}

/// What the planner badge counts: everything due today plus everything
/// overdue, and whether any of it is overdue.
///
/// Pulled out of `_PlannerButton._build` so the memo key and the render can be
/// derived by the SAME code. A key that recomputes a total by hand is a key
/// that drifts from what is on screen the first time either side is edited.
(int, bool) _agendaSplit(AppState app) {
  var count = 0;
  var overdue = false;
  for (final s in app.planner.sections(now: DateTime.now())) {
    if (s.bucket == AgendaBucket.overdue) {
      overdue = true;
      count += s.items.length;
    } else if (s.bucket == AgendaBucket.today) {
      count += s.items.length;
    }
  }
  return (count, overdue);
}

int _agendaCount(AppState app) {
  final (count, overdue) = _agendaSplit(app);
  return overdue ? -count : count;
}

/// Opens the planner, and says what is on today without opening it.
///
/// The badge counts **today's and overdue** rows, not everything dated. A
/// number that included next month's exam would be permanently non-zero, and a
/// badge that is always lit stops being read — the same reasoning that keeps
/// the study badge on cards *due* rather than on the whole deck.
class _PlannerButton extends StatelessWidget {
  const _PlannerButton({required this.app});
  final AppState app;

  // **Listens for itself**, because the bar around it does not rebuild for a
  // keystroke that changes nothing it shows (`memo.dart`) — and with a key,
  // so it only rebuilds when the agenda behind it changes.
  @override
  Widget build(BuildContext context) => MemoBuilder(
        listenable: app,
        inputs: () => [app,
              app.showPlannerPanel,
              app.planner.pendingAlerts.length,
              // What the badge counts, derived exactly as `_build` derives it.
              _agendaCount(app)],
        builder: _build,
      );

  Widget _build(BuildContext context) {
    final l = L.of(context);
    final (count, overdue) = _agendaSplit(app);
    final alerts = app.planner.pendingAlerts.length;
    return Tooltip(
      message: alerts > 0
          ? l.barRemindersWaiting(alerts)
          : count == 0
              ? l.barPlanner
              : overdue
                  ? l.barPlannerOverdue(count)
                  : l.barPlannerToday(count),
      child: Stack(clipBehavior: Clip.none, children: [
        IconButton(
          icon: const Icon(Icons.event_note_outlined, size: 18),
          isSelected: app.showPlannerPanel,
          visualDensity: VisualDensity.compact,
          onPressed: app.togglePlannerPanel,
        ),
        if (count > 0 || alerts > 0)
          // Red only for something already late; a waiting reminder is brass,
          // and an ordinary "3 today" is the primary accent. Colour never
          // carries this alone (style guide §3.5) — the tooltip says which.
          CountBadge(
              count: alerts > 0 ? alerts : count,
              tone: overdue
                  ? BadgeTone.danger
                  : alerts > 0
                      ? BadgeTone.warn
                      : BadgeTone.plain),
      ]),
    );
  }
}

/// One entry on the Insert ribbon, and its arrow when it has one.
///
/// Generic, because the catalog is: the PDF import used to be a hand-built
/// split button and everything else a plain one, so an item that grew a
/// second choice needed a new widget. Now it needs a list entry.
class _InsertButton extends StatelessWidget {
  const _InsertButton({required this.app, required this.item});

  final AppState app;
  final InsertItem item;

  Future<void> _run(BuildContext context, InsertItem which) =>
      which.run(context, app, insertAnchor(app, which));

  /// What a hover says. A labelled command adds only what the label does not
  /// already carry; a wordless one leads with its name, so nothing on the row
  /// is nameless.
  String? _tip(L l) {
    // **An unavailable item leads with its name and says why**, even when it
    // is a labelled button whose hover would normally add nothing. A greyed
    // control that will not say what is wrong with it is worse than no
    // control: the one thing it has to communicate is that the app can do
    // this and this build cannot.
    if (!item.available) return '${item.label(l)} — ${l.commandNotInDemo}';
    return item.tooltip?.call(l);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final run = item.available ? () => _run(context, item) : null;
    if (item.extras.isEmpty) {
      return CommandButton(
        icon: item.icon,
        label: item.label(l),
        tooltip: _tip(l),
        onPressed: run,
      );
    }
    return MenuAnchor(
      builder: (context, controller, _) => CommandButton(
        icon: item.icon,
        label: item.label(l),
        tooltip: _tip(l),
        dropdown: true,
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
      menuChildren: [
        if (item.selfInMenu)
          MenuItemButton(
            leadingIcon: Icon(item.icon, size: 16),
            onPressed: run,
            child: Text(item.label(l)),
          ),
        for (final extra in item.extras)
          _withTip(
            extra.tooltip?.call(l),
            MenuItemButton(
              leadingIcon: Icon(extra.icon, size: 16),
              onPressed: extra.available ? () => _run(context, extra) : null,
              child: Text(extra.label(l)),
            ),
          ),
      ],
    );
  }
}




/// Lets the toolbar row be dragged and wheel-scrolled when it is wider than
/// the window. Flutter's default behaviour excludes mouse and trackpad from
/// drag scrolling, and a horizontal viewport ignores a vertical wheel.
class _ToolbarScroll extends MaterialScrollBehavior {
  const _ToolbarScroll();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

/// A field showing its value (§7a.2c): a 30px box with a border, the value
/// and a ▾. The Style, Font and Size fields on Home.
class _ValueField extends StatelessWidget {
  const _ValueField({
    required this.width,
    required this.value,
    required this.tooltip,
    required this.onPressed,
  });

  final double width;
  final String value;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final enabled = onPressed != null;
    final fg = enabled ? s.textPrimary : s.textDisabled;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          hoverColor: s.textPrimary.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(6),
          onTap: onPressed,
          child: Container(
            width: width,
            height: 30,
            padding: const EdgeInsets.only(left: 8, right: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: s.border),
            ),
            child: Row(children: [
              Expanded(
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: fg)),
              ),
              Icon(Icons.arrow_drop_down, size: 16, color: fg),
            ]),
          ),
        ),
      ),
    );
  }
}

/// **Style**: one menu for normal text, the three headings and a quote. Three
/// heading buttons did one job, and a quote is a kind of line like a heading,
/// not a mark inside one. Each style is drawn as it looks, with its Markdown
/// shortcut beside it, so typing `##` keeps working and the menu teaches it.
class _StyleField extends StatelessWidget {
  const _StyleField({required this.app, required this.enabled});
  final AppState app;
  final bool enabled;

  static const double width = 128;

  static List<(String, String)> styles(L l) => [
        ('', l.barNormalText),
        ('# ', l.barHeading1),
        ('## ', l.barHeading2),
        ('### ', l.barHeading3),
        ('> ', l.barQuote),
      ];

  static TextStyle _look(String prefix, BuildContext context) =>
      switch (prefix) {
        '# ' => const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        '## ' => const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        '### ' => const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        '> ' => TextStyle(
            fontSize: 13,
            fontStyle: FontStyle.italic,
            color: context.surfaces.textSecondary),
        _ => const TextStyle(fontSize: 13),
      };

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final current = enabled ? app.lineStyleAtCaret() : '';
    final name =
        styles(l).firstWhere((s) => s.$1 == current, orElse: () => styles(l).first).$2;
    return MenuAnchor(
      builder: (context, controller, _) => _ValueField(
        width: width,
        value: name,
        tooltip: enabled ? l.barStyle : l.barClickIntoTextBox,
        onPressed: enabled
            ? () => controller.isOpen ? controller.close() : controller.open()
            : null,
      ),
      menuChildren: [
        for (final (prefix, label) in styles(l))
          MenuItemButton(
            onPressed: () => app.setLineStyle(prefix),
            trailingIcon: prefix.isEmpty
                ? null
                : Text(prefix.trim(),
                    style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 11,
                        color: context.surfaces.textSecondary)),
            child: Container(
              constraints: const BoxConstraints(minWidth: 140),
              padding: prefix == '> '
                  ? const EdgeInsets.only(left: 8)
                  : EdgeInsets.zero,
              decoration: prefix == '> '
                  ? BoxDecoration(
                      border: Border(
                          left: BorderSide(
                              color: context.surfaces.border, width: 3)))
                  : null,
              child: Text(label, style: _look(prefix, context)),
            ),
          ),
      ],
    );
  }
}

/// **Font**: a field showing the box's font by name, where an icon used to
/// stand for it at the end of the row.
class _FontField extends StatelessWidget {
  const _FontField({required this.app, required this.onPressed});
  final AppState app;
  final VoidCallback? onPressed;

  static const double width = 124;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final font = onPressed == null
        ? null
        : app.activeEditor?.block.content['font'] as String?;
    return _ValueField(
      width: width,
      value: font ?? OnoteType.family,
      tooltip: onPressed == null ? l.barClickIntoTextBox : l.barTextFont,
      onPressed: onPressed,
    );
  }
}

/// A colour split button (§7a.2): the glyph with a bar under it in the colour
/// it will apply, and an arrow for the picker.
/// A highlight colour from the picker: [kColourNone] takes the highlight off
/// the selection, anything else applies.
void _useHighlight(AppState app, String? hex) {
  if (hex == null) return;
  if (hex == kColourNone) {
    if (app.selectionIsHighlighted) app.toggleHighlight();
    return;
  }
  app.applyHighlightColor(hex);
}

class _ColourSplit extends StatelessWidget {
  const _ColourSplit({
    required this.icon,
    required this.tooltip,
    required this.colour,
    required this.onApply,
    required this.onPick,
    this.lit = false,
  });

  final IconData icon;
  final String tooltip;
  final Color colour;
  final VoidCallback? onApply;

  /// The arrow, given the split's own context so the panel hangs under it.
  final void Function(BuildContext)? onPick;
  final bool lit;

  static const double width = _Split.width;
  static const double widthNamed = _Split.widthNamed;

  @override
  Widget build(BuildContext context) {
    final named = RibbonNames.of(context);
    return _Split(
      tooltip: tooltip,
      lit: lit,
      onMain: onApply,
      onArrow: onPick == null ? null : () => onPick!(context),
      child: (fg) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: named ? 21 : 17, color: fg),
            Container(
                width: named ? 19 : 16,
                height: 3,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                    color: onApply != null
                        ? colour
                        : context.surfaces.textDisabled,
                    borderRadius: BorderRadius.circular(1))),
          ]),
    );
  }
}

/// A split button whose arrow lists the rest of its kind (§7a.2).
class _MenuSplit extends StatelessWidget {
  const _MenuSplit(
      {required this.choices,
      required this.first,
      required this.tooltip,
      required this.enabled});

  /// Icon, name, whether it is on at the caret, and what it does.
  final List<(IconData, String, bool, VoidCallback)> choices;
  final int first;
  final String tooltip;
  final bool enabled;

  @override
  Widget build(BuildContext context) => MenuAnchor(
        builder: (context, menu, _) => _Split(
          tooltip: tooltip,
          lit: enabled && choices[first].$3,
          onMain: enabled ? choices[first].$4 : null,
          onArrow: enabled
              ? () => menu.isOpen ? menu.close() : menu.open()
              : null,
          child: (fg) => Icon(choices[first].$1,
              size: commandIconGlyph(context), color: fg),
        ),
        menuChildren: [
          for (final (icon, name, on, act) in choices)
            MenuItemButton(
              leadingIcon: Icon(icon, size: 16),
              trailingIcon: on
                  ? Icon(Icons.check,
                      size: 16, color: Theme.of(context).colorScheme.primary)
                  : null,
              onPressed: act,
              child: Text(name),
            ),
        ],
      );
}

/// The two halves of a split button.
class _Split extends StatelessWidget {
  const _Split(
      {required this.tooltip,
      required this.child,
      required this.onMain,
      required this.onArrow,
      this.lit = false});
  final String tooltip;

  /// Drawn in the colour it is given.
  final Widget Function(Color) child;
  final VoidCallback? onMain, onArrow;
  final bool lit;

  static const double width = 42;
  static const double widthNamed = 50;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final named = RibbonNames.of(context);
    final side = commandIconSide(context);
    final fg = onMain == null
        ? s.textDisabled
        : lit
            ? Theme.of(context).colorScheme.primary
            : s.textPrimary;
    final hover = s.textPrimary.withValues(alpha: .06);
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: named ? widthNamed : width,
        height: side,
        child: Row(children: [
          InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            hoverColor: hover,
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(6)),
            onTap: onMain,
            child: SizedBox(
                width: named ? 34 : 28,
                height: side,
                child: Center(child: child(fg))),
          ),
          InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            hoverColor: hover,
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(6)),
            onTap: onArrow,
            child: SizedBox(
              width: 14,
              height: side,
              child: Icon(Icons.arrow_drop_down, size: 14, color: fg),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Two rows, filled down then across: six shapes in the width of three.
///
/// Its cells are 28px on the 60px row and 20px on the 44px one, so the two
/// rows always fit.
class _Grid2 extends StatelessWidget {
  const _Grid2({required this.cells});
  final List<Widget Function(double cell)> cells;

  static double cellFor({required bool names}) => names ? 28 : 20;

  /// The grid's width for [count] cells, each with a 2px margin.
  static double widthFor(int count, {required bool names}) =>
      (count / 2).ceil() * (cellFor(names: names) + 2);

  @override
  Widget build(BuildContext context) {
    final cell = cellFor(names: RibbonNames.of(context));
    final children = [for (final c in cells) c(cell)];
    final cols = (children.length / 2).ceil();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var c = 0; c < cols; c++)
        Column(mainAxisSize: MainAxisSize.min, children: [
          children[c * 2],
          if (c * 2 + 1 < children.length)
            children[c * 2 + 1]
          else
            SizedBox(height: cell),
        ]),
    ]);
  }
}

/// One ink colour: a dot, ringed in the accent when it is the one in use.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.colour,
    required this.tooltip,
    required this.on,
    required this.onTap,
    required this.cell,
  });

  final double cell;
  final Color colour;
  final String tooltip;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(99),
          onTap: onTap,
          child: SizedBox(
            width: cell + 2,
            height: cell,
            child: Center(
              child: Container(
                width: cell - 10,
                height: cell - 10,
                decoration: BoxDecoration(
                  color: colour,
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: on ? 2 : 1,
                    color: on
                        ? Theme.of(context).colorScheme.primary
                        : context.surfaces.border,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Draw's eraser. The material set has no eraser, and its broom now means
/// Clear formatting on Home.
class _EraserGlyph extends StatelessWidget {
  const _EraserGlyph();

  @override
  Widget build(BuildContext context) {
    final t = IconTheme.of(context);
    final size = t.size ?? 20;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
          painter: _EraserPainter(t.color ?? context.surfaces.textPrimary)),
    );
  }
}

class _EraserPainter extends CustomPainter {
  _EraserPainter(this.colour);
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24;
    final p = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset o(double x, double y) => Offset(x * k, y * k);
    canvas.drawPath(
        Path()
          ..moveTo(o(4, 15).dx, o(4, 15).dy)
          ..lineTo(o(13, 6).dx, o(13, 6).dy)
          ..lineTo(o(20, 13).dx, o(20, 13).dy)
          ..lineTo(o(14, 19).dx, o(14, 19).dy)
          ..lineTo(o(8, 19).dx, o(8, 19).dy)
          ..close(),
        p);
    canvas.drawLine(o(9, 10), o(16, 17), p);
    canvas.drawLine(o(14, 20), o(21, 20), p);
  }

  @override
  bool shouldRepaint(_EraserPainter old) => old.colour != colour;
}

/// **The Equation tab** (§7a.2c): after Page, divided from it, there only
/// while an equation is open, in the accent with the selection tint behind it.
///
/// It replaced a chip that looked like a badge, sat outside the tabs and could
/// not be told from a label. A tab that appears only for an equation is how
/// people already know contextual tools; it is out of the way until needed,
/// and it is obviously the way back.
/// A menu entry with a hover, when it has one to give.
Widget _withTip(String? tip, Widget child) =>
    tip == null ? child : Tooltip(message: tip, child: child);

class _EquationTab extends StatelessWidget {
  const _EquationTab({required this.selected, required this.onTap});
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    final face = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? commandOnFill(context) : null,
        border: Border(
          bottom: BorderSide(
            width: 2,
            color: selected ? scheme.primary : Colors.transparent,
          ),
        ),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.functions, size: 15, color: scheme.primary),
        const SizedBox(width: 5),
        Text(l.barEquationBadge,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: scheme.primary,
            )),
      ]),
    );
    return ExcludeFocus(
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 1,
            height: 18,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            color: context.surfaces.border),
        Tooltip(
          message: selected ? l.barEscWhenDone : l.barBackToEquation,
          // Showing, it is not pressable at all: a control that does nothing
          // when pressed is worse than one that cannot be.
          child: selected
              ? face
              : InkWell(
                  mouseCursor: WidgetStateMouseCursor.clickable,
                  borderRadius: BorderRadius.circular(6),
                  onTap: onTap,
                  child: face,
                ),
        ),
      ]),
    );
  }
}

const List<double> kPenSizes = [1, 2.5, 5, 8];

/// One thickness, drawn at that thickness.

/// `2.5`, but `5` rather than `5.0` — a thickness reads as a number, not as a
/// float.
String _penSizeLabel(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

/// **The ink the pen will actually put down**, resolved.
///
/// `auto` is not a colour — it is "whatever contrasts with the page", decided
/// when the stroke is drawn ([InkPainter.autoColor]). A preview that painted
/// it as the near-black it usually becomes would advertise black while the pen
/// wrote white in dark mode, which is the exact defect the toolbar's own
/// default swatch was fixed for.
Color currentInkColor(BuildContext context, AppState app) {
  if (app.inkColor == 'auto') {
    return context.surfaces.textStrong;
  }
  return onoteColorFromHex(app.inkColor) ??
      context.surfaces.textStrong;
}

/// **Half-pixel steps, kept half-pixel.**
///
/// A `Slider` divided into 39 steps between 0.5 and 20 lands on values like
/// 3.4000000000000004, because that is what repeated addition of 19.5/39 does
/// in binary floating point — and the readout then printed all seventeen
/// digits of it. The owner: *"Some numbers also have a huge amount of decimal
/// places, i guess its a floating point error."* Exactly that, and snapping is
/// the fix rather than formatting: the stored size should BE 3.5, not print as
/// it.
double snapPenSize(double v) => (v * 2).roundToDouble() / 2;

/// **The widest the pen goes.**
///
/// The owner: *"would be nice to be able to make it a little bigger"*. 20 was
/// arbitrary — it was the old toolbar slider's ceiling doubled — and a pen
/// used to circle a whole diagram, or to annotate a PDF page at low zoom, runs
/// out at 20 long before it runs out of reasons.
const double kPenSizeMax = 40;

/// The old slider, kept for anybody who wants 3.5 — with the dot it will draw
/// shown at the size and colour it will draw it.
Future<void> _showExactPenSize(BuildContext context, AppState app) {
  final l = L.of(context);
  return showOnoteDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.barPenSizeExact),
      // **A width, and a Column that takes only the height it needs.**
      //
      // `showOnoteDialog` goes through `showGeneralDialog`, whose page fills
      // the screen — so content with nothing to size it against stretched to
      // the full height. The owner: *"The 'exact size' popup has the right
      // length but its height expands as far as it can."*
      content: SizedBox(
        // Wider than it was, because the range is now twice as long and the
        // travel per half-pixel would otherwise have halved with it.
        width: 360,
        child: StatefulBuilder(
          builder: (ctx2, setLocal) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The dot itself, at the size it will be drawn and in the
                // colour it will be drawn in — the owner asked for both, and
                // the second is what makes it a preview rather than a gauge.
                // The box is fixed at the widest dot so the row does not jump
                // as it grows.
                SizedBox(
                  height: kPenSizeMax + 6,
                  child: Center(
                    child: Container(
                      width: app.penSize,
                      height: app.penSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: currentInkColor(ctx2, app),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(
                    child: Slider(
                      value: app.penSize.clamp(0.5, kPenSizeMax),
                      min: 0.5,
                      max: kPenSizeMax,
                      divisions: (kPenSizeMax / 0.5).round() - 1, // half-pixels
                      label: _penSizeLabel(app.penSize),
                      // **Nothing outside this dialog is told until the drag
                      // ends.**
                      //
                      // The owner: *"Dragging the slider is super laggy, my
                      // guess is that something in there is running on every
                      // single value change rather than when it snaps to the
                      // possible sizes."* The guess is close, and the real
                      // answer is worse: `Slider` already fires `onChanged`
                      // only when the DISCRETE value changes, so this ran
                      // about eighty times across a full drag — and every one
                      // of them called `app.refresh()`, which notifies
                      // `AppState` and rebuilds the entire shell. Navigator,
                      // command bar and a canvas full of blocks, eighty times,
                      // to move a dot in a dialog.
                      //
                      // `penSize` is a plain field that nothing reads until
                      // the next stroke is drawn, so the drag can simply write
                      // it and repaint THIS dialog. The rest of the app is
                      // told once, below, when the finger comes off.
                      onChanged: (v) {
                        final next = snapPenSize(v);
                        if (next == app.penSize) return;
                        app.penSize = next;
                        setLocal(() {});
                      },
                      // Once. The toolbar's own dots read `penSize` to decide
                      // which of them is ringed, and that is the only thing
                      // outside this dialog with anything to redraw.
                      onChangeEnd: (_) => app.refresh(),
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: Text(_penSizeLabel(app.penSize),
                        style: OnoteType.caption, textAlign: TextAlign.end),
                  ),
                ]),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(L.of(ctx).commonDone)),
      ],
    ),
  );
}


/// A big, labelled button for the phone's sheets: an icon (or a short word) over
/// its name. Greyed, never hidden, when it cannot be used.
class _SheetTile extends StatelessWidget {
  const _SheetTile({
    this.icon,
    this.glyph,
    this.text,
    this.label,
    required this.onTap,
    this.selected = false,
    this.swatch,
    this.width = 80,
    this.note,
  });
  final double? width;
  final IconData? icon;

  /// Drawn in place of [icon], for a symbol Material does not have.
  final Widget? glyph;
  final String? text;
  /// The name under the glyph and for a screen reader; the glyph's own text
  /// when there is none (H2, H3).
  final String? label;
  final VoidCallback? onTap;
  final bool selected;

  /// A bar of the colour this applies, under the icon.
  final Color? swatch;

  /// A few words under the name ("Not yet" on something this device cannot do),
  /// so a greyed tile says why and does not just look broken.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = context.surfaces;
    final enabled = onTap != null;
    final fg = !enabled
        ? s.textDisabled
        : selected
            ? scheme.primary
            : s.textPrimary;
    final name = label ?? text ?? '';
    return Semantics(
      label: name,
      button: true,
      enabled: enabled,
      selected: selected,
      excludeSemantics: true,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: width,
          height: 72,
          decoration: BoxDecoration(
            color: selected ? scheme.primary.withValues(alpha: .12) : s.chrome,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? scheme.primary : s.border),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (glyph != null)
              IconTheme.merge(
                  data: IconThemeData(size: 24, color: fg), child: glyph!)
            else if (icon != null)
              Icon(icon, size: 24, color: fg)
            else
              Text(text ?? '',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: fg)),
            if (swatch != null)
              Container(
                  width: 22,
                  height: 3,
                  margin: const EdgeInsets.only(top: 2),
                  color: enabled ? swatch : s.textDisabled),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              // Shrinks a long word to fit rather than cutting it off.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name,
                    maxLines: 1, style: TextStyle(fontSize: 11, color: fg)),
              ),
            ),
            if (note != null)
              Text(note!,
                  maxLines: 1,
                  style: TextStyle(fontSize: 9, color: s.textSecondary)),
          ]),
        ),
      ),
    );
  }
}


/// The tab row with ONE underline that slides to the chosen tab, in the same
/// duration and curve as every other standard motion. The tabs are measured
/// after layout (they are as wide as their words), so it follows a language
/// or font change too. With reduced motion it moves at once.
class _SlidingTabs extends StatefulWidget {
  const _SlidingTabs({
    required this.keys,
    required this.selected,
    required this.color,
    required this.tabs,
  });

  final List<GlobalKey> keys;
  final int selected;
  final Color color;
  final List<Widget> tabs;

  @override
  State<_SlidingTabs> createState() => _SlidingTabsState();
}

class _SlidingTabsState extends State<_SlidingTabs> {
  ({double left, double width})? _at;
  bool _placed = false;

  void _measure() {
    if (!mounted) return;
    final mine = context.findRenderObject() as RenderBox?;
    final tab =
        widget.keys[widget.selected].currentContext?.findRenderObject();
    if (mine == null || !mine.attached || tab is! RenderBox || !tab.attached) {
      return;
    }
    final left = tab.localToGlobal(Offset.zero, ancestor: mine).dx;
    final next = (left: left, width: tab.size.width);
    if (_at == null || _at!.left != next.left || _at!.width != next.width) {
      setState(() => _at = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final at = _at;
    // The first placement is not animated: the line is simply there.
    final d = _placed
        ? OnoteMotion.of(context, OnoteMotion.standard)
        : Duration.zero;
    if (at != null) _placed = true;
    return Stack(children: [
      Row(mainAxisSize: MainAxisSize.min, children: widget.tabs),
      if (at != null)
        AnimatedPositioned(
          duration: d,
          curve: OnoteMotion.curve,
          left: at.left,
          width: at.width,
          bottom: 0,
          height: 2,
          child: IgnorePointer(child: ColoredBox(color: widget.color)),
        ),
    ]);
  }
}
