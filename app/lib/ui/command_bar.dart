
import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../export/markdown_export.dart';
import '../export/open_export.dart';
import '../export/pdf_export.dart';
import '../export/pdf_vector_export.dart';
import '../export/print_page.dart';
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
import '../canvas/ink_shapes.dart';
import 'toast.dart';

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

  /// Whether the on-screen keyboard is up. Asked of the window, not of
  /// `MediaQuery`: the phone's Scaffold gives its body the room above the
  /// keyboard and takes the keyboard out of the `MediaQuery` it passes down, so
  /// from in here the keyboard is invisible to `MediaQuery`.
  bool _keyboardUp = false;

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

  Widget _face(BuildContext context) {
    final equation = _equationFaceShowing;
    final m = app.activeMath;
    if (equation && m != null) {
      // **The equation face COMPACTS**, which is why it is not in a
      // `SingleChildScrollView` any more. Same reason Insert is not: a
      // horizontal `Scrollable` offers its child an unbounded width — that is
      // what lets content wider than the window scroll — and a row that is
      // handed infinity folds nothing. `MathBar` folds its own doors now, so
      // it needs the real width. See `math_bar.dart`'s `_doorStrip`.
      return KeyedSubtree(
        key: const ValueKey('equation'),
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
      );
    }
    // Insert COMPACTS (`CompactingToolbar` needs the real, bounded window
    // width to decide what folds, which a `Scrollable` never offers its child
    // — that axis is unbounded on purpose, it's what lets content wider than
    // the viewport scroll). The rest still scroll: they mix dividers, split
    // buttons and live text fields with no single "this control folds into a
    // menu item" shape the way Insert's uniform ribbon of commands does.
    //
    // A horizontal `Scrollable` reads `scrollDelta.dx`, which a mouse wheel
    // does not produce, and there was no scrollbar anywhere in the subtree —
    // so a row wider than the window was simply unreachable. Measured on
    // Insert too (1217 px against 965) before it compacted instead.
    if (_tab == 1) {
      return KeyedSubtree(
          key: const ValueKey(1), child: _insertRow(context));
    }
    // **The key goes on the OUTERMOST widget**, which is what the
    // [AnimatedSwitcher] below actually compares.
    //
    // It used to sit on the `SingleChildScrollView` inside an unkeyed
    // `ScrollConfiguration`, so three of the four faces handed the switcher
    // the same thing: a `ScrollConfiguration` with a null key. `canUpdate`
    // says that is the same widget, so it rebuilt in place instead of
    // transitioning — and the two faces that DID carry a key at the top,
    // Insert and the equation, animated normally. Reported exactly along
    // that seam:
    //
    //   *"there are animations between the bars which is great, however this
    //   is only for home and insert, going to and from draw and page from
    //   home just cuts (and vice versa), between home and page cuts, but
    //   from insert to home or page (and vice versa) has the animation, this
    //   must all be consistent."*
    //
    // Home↔Insert crosses the keyed/unkeyed boundary, so it animated; every
    // pair that stayed on the unkeyed side cut. One key, at the top, for
    // every face.
    return KeyedSubtree(
      key: ValueKey(_tab),
      child: ScrollConfiguration(
        behavior: const _ToolbarScroll(),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: switch (_tab) {
            2 => _drawRow(context),
            _tabPage => PageFace(app: app),
            _ => isPhoneWidth(context)
                ? _phoneHomeRow(context)
                : _homeRow(context),
          },
        ),
      ),
    );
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
        app.pickingInkColor,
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
                  tooltip: l.barUndo,
                  onPressed: app.canUndo ? app.undo : null,
                ),
                _MiniIcon(
                  icon: Icons.redo,
                  tooltip: l.barRedo,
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
                for (var i = 0; i < _tabCount; i++)
                  if (isPhoneWidth(context))
                    Expanded(child: _tabButton(scheme, i, tabs[i]))
                  else
                    _tabButton(scheme, i, tabs[i]),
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
                  _SubjectBadge(
                    icon: Icons.functions,
                    label: l.barEquationBadge,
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
                          label: l.barUpdateTo(app.updateAvailable!.version),
                          onPressed: () => showUpdateDialog(context, app),
                          inline: IconButton(
                            icon: Icon(Icons.system_update_alt,
                                size: 18, color: scheme.primary),
                            tooltip:
                                l.barUpdateTo(app.updateAvailable!.version),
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
                      ToolbarControl(
                        width: 96,
                        icon: Icons.numbers,
                        label: l.objectRowWordCount,
                        inline: WordCount(app: app, width: 96),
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
                          tooltip: l.barFindOnPageTip,
                          isSelected: app.findOpen,
                          visualDensity: VisualDensity.compact,
                          onPressed: app.toggleFind,
                        ),
                      ),
                      ToolbarControl(
                        width: 40,
                        icon: Icons.ios_share_outlined,
                        label: l.barExport,
                        inline: MenuAnchor(
                          builder: (context, controller, _) => IconButton(
                            icon: const Icon(Icons.ios_share_outlined, size: 18),
                            tooltip: l.barExportTip,
                            visualDensity: VisualDensity.compact,
                            onPressed: () => controller.isOpen
                                ? controller.close()
                                : controller.open(),
                          ),
                          menuChildren: _exportMenuItems(context),
                        ),
                        submenu: [
                          ToolbarSubmenuItem(
                            icon: Icons.description_outlined,
                            label: l.barExportMarkdown,
                            onPressed: () =>
                                _export(context, exportPageMarkdown),
                          ),
                          // Vector by default: the shared/printed artefact
                          // should be searchable, selectable and small. The
                          // raster capture stays available for the rare page
                          // whose look matters more than its text.
                          ToolbarSubmenuItem(
                            icon: Icons.picture_as_pdf_outlined,
                            label: l.barExportPdf,
                            onPressed: () =>
                                _export(context, exportPagePdfVector),
                          ),
                          ToolbarSubmenuItem(
                            icon: Icons.print_outlined,
                            label: l.barExportPrint,
                            onPressed: () => printCurrentPage(app),
                          ),
                          ToolbarSubmenuItem(
                            icon: Icons.image_outlined,
                            label: l.barExportPdfPicture,
                            onPressed: () => _export(context, exportPagePdf),
                          ),
                          ToolbarSubmenuItem(
                            icon: Icons.hub_outlined,
                            label: l.barExportCanvas,
                            onPressed: () =>
                                _export(context, exportPageJsonCanvas),
                          ),
                          ToolbarSubmenuItem(
                            icon: Icons.gesture,
                            label: l.barExportInk,
                            onPressed: () => _export(context, exportPageInkML),
                          ),
                          // Say what lands on disk. "Materialize" is this
                          // codebase's own architecture vocabulary
                          // (`sync/materializer.dart`) and appears in no
                          // other user-visible string in the app.
                          ToolbarSubmenuItem(
                            icon: Icons.folder_zip_outlined,
                            label: l.barExportNotebook,
                            onPressed: () => _exportWithProgress(
                                context,
                                l.barExportNotebookBusy,
                                (report) => materializeNotebook(app,
                                    onProgress: (done, total) => report(
                                        l.barExportPageProgress(done, total)))),
                          ),
                        ],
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
                          tooltip: l.barSettingsTip,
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
          // Horizontally scrollable so a narrow window scrolls the controls
          // instead of throwing a RenderFlex overflow (style guide §7).
          Container(
            height: 44,
            // Flush left for the same reason as the tab row above it, so the
            // two rows share an edge instead of being inset by different
            // amounts. `IconButton` brings its own 8px, which is the margin.
            alignment: Alignment.centerLeft,
            // Tab switches animate (PLANNING "Consistency/UX": "animation
            // switching between menus"): the outgoing row fades as the new
            // one fades in with a small upward drift — same 150ms register
            // as the dialog transition, so the app has ONE sense of motion.
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                          begin: const Offset(0, 0.15), end: Offset.zero)
                      .animate(anim),
                  child: child,
                ),
              ),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previous, if (current != null) current],
              ),
              // Insert COMPACTS (`CompactingToolbar` needs the real, bounded
              // window width to decide what folds, which a `Scrollable`
              // never offers its child — that axis is unbounded on
              // purpose, it's what lets content wider than the viewport
              // scroll). Home and Draw still scroll: both mix dividers,
              // split buttons and a live text field with no single "this
              // control folds into a menu item" shape the way Insert's
              // uniform ribbon of commands does — see the doc comment on
              // `CompactingToolbar` itself for why Insert was the tractable
              // one to convert first.
              //
              // A horizontal `Scrollable` reads `scrollDelta.dx`, which a
              // mouse wheel does not produce, and there was no scrollbar
              // anywhere in the subtree — so a row wider than the window was
              // simply unreachable. Measured on Insert too (1217 px against
              // 965) before it compacted instead.
              child: _face(context),
            ),
          ),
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
              tooltip: l.barUndo,
              onPressed: app.canUndo ? app.undo : null),
          _MiniIcon(
              icon: Icons.redo,
              tooltip: l.barRedo,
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
                tooltip: l.barUndo,
                onPressed: app.canUndo ? app.undo : null),
            _MiniIcon(
                icon: Icons.redo,
                tooltip: l.barRedo,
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
                  duration: const Duration(milliseconds: 150),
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
      fmt(Icons.format_bold, l.barBold, () => app.wrapSelection('**'),
          MdInline.bold),
      fmt(Icons.format_italic, l.barItalic, () => app.wrapSelection('*'),
          MdInline.italic),
      fmt(Icons.format_underlined, l.barUnderline,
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
                    icon: app.snapToGrid
                        ? Icons.grid_goldenratio
                        : Icons.grid_off,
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
                  tile(Icons.format_bold, l.barBold, () => app.wrapSelection('**'),
                      mark: MdInline.bold),
                  tile(Icons.format_italic, l.barItalic,
                      () => app.wrapSelection('*'), mark: MdInline.italic),
                  tile(Icons.format_underlined, l.barUnderline,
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
                        ? (dark ? OnoteColors.moon100 : OnoteColors.graphite700)
                        : null,
                    onTap: can
                        ? () async {
                            final hex = await showOnoteColorPicker(context, app,
                                initial: app.lastColor, allowAuto: true);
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
                                initial: app.lastHighlight, allowAuto: false);
                            if (hex != null) app.applyHighlightColor(hex);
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
                    const Spacer(),
                    _MakeCardButton(app: app),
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
              for (final item in kInsertRibbon)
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
                  _showShareSheet(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The Export menu as a sheet of big tiles. Each one saves through the
  /// system's own Save-as screen on a phone (see `export/save_where.dart`).
  void _showShareSheet(BuildContext context) {
    _hideKeyboard();
    final l = L.of(context);
    final s = context.surfaces;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: s.chrome2,
      builder: (sheet) {
        Widget tile(IconData icon, String label, VoidCallback run) => _SheetTile(
              width: null,
              icon: icon,
              label: label,
              onTap: () {
                Navigator.of(sheet).pop();
                run();
              },
            );
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: 72),
              children: [
                tile(Icons.description_outlined, l.barExportMarkdown,
                    () => _export(context, exportPageMarkdown)),
                tile(Icons.picture_as_pdf_outlined, l.barExportPdf,
                    () => _export(context, exportPagePdfVector)),
                tile(Icons.print_outlined, l.barExportPrint,
                    () => printCurrentPage(app)),
                tile(Icons.image_outlined, l.barExportPdfPicture,
                    () => _export(context, exportPagePdf)),
                tile(Icons.hub_outlined, l.barExportCanvas,
                    () => _export(context, exportPageJsonCanvas)),
                tile(Icons.gesture, l.barExportInk,
                    () => _export(context, exportPageInkML)),
                tile(
                    Icons.folder_zip_outlined,
                    l.barExportNotebook,
                    () => _exportWithProgress(
                        context,
                        l.barExportNotebookBusy,
                        (report) => materializeNotebook(app,
                            onProgress: (done, total) =>
                                report(l.barExportPageProgress(done, total))))),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Every item in the Export menu comes through here.
  ///
  /// **The failure has a face.** There was no `try`: a full disk, a read-only
  /// USB stick, an offline OneDrive folder or a filename the OS refuses threw
  /// into an unhandled Future and, with no global handler in the app, into a
  /// console no student will ever read. The menu closed, nothing happened, and
  /// they believed the work they were about to hand in was on the desktop.
  ///
  /// The messenger is taken BEFORE the await, because by the time the write
  /// fails the menu route that owned the context is gone.
  /// An export long enough to need a face, with a live count on it.
  ///
  /// The same shape as the PDF import's dialog: modal and undismissable while
  /// it runs, because half a written folder tree is not a thing anybody wants
  /// to be given quietly.
  Future<void> _exportWithProgress(
    BuildContext context,
    String opening,
    Future<String?> Function(void Function(String) report) fn,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final progress = ValueNotifier<String>(opening);
    var open = true;
    unawaited(showOnoteDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(children: [
          const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.6)),
          const SizedBox(width: 16),
          Expanded(
            child: ValueListenableBuilder<String>(
              valueListenable: progress,
              builder: (_, text, __) => Text(text),
            ),
          ),
        ]),
      ),
    ).then((_) => open = false));
    String? path;
    Object? failed;
    try {
      path = await fn((text) => progress.value = text);
    } catch (e) {
      failed = e;
    }
    if (open && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      open = false;
    }
    progress.dispose();
    if (failed != null) {
      messenger?.showToast(SnackBar(
        content: Text(L.of(context).barSaveFailed('$failed')),
        duration: const Duration(seconds: 6),
      ));
      return;
    }
    if (path != null && context.mounted) {
      messenger?.showToast(
          SnackBar(content: Text(L.of(context).barExportedTo(path))));
    }
  }

  /// The Export menu's own items — pulled out so the inline `MenuAnchor`
  /// (shown while there's room) and the folded `ToolbarSubmenuItem` list
  /// (shown once Export itself has to fold into the command bar's own
  /// "More" menu) can share one definition rather than drifting apart.
  List<Widget> _exportMenuItems(BuildContext context) =>
      _exportMenuItemsFor(context, L.of(context));

  List<Widget> _exportMenuItemsFor(BuildContext context, L l) => [
        MenuItemButton(
          leadingIcon: const Icon(Icons.description_outlined, size: 18),
          onPressed: () => _export(context, exportPageMarkdown),
          child: Text(l.barExportMarkdown),
        ),
        // Vector by default: the shared/printed artefact should be
        // searchable, selectable and small. The raster capture stays
        // available for the rare page whose look matters more than its text.
        MenuItemButton(
          leadingIcon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
          onPressed: () => _export(context, exportPagePdfVector),
          child: Text(l.barExportPdf),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.print_outlined, size: 18),
          shortcut: const SingleActivator(LogicalKeyboardKey.keyP, control: true),
          onPressed: () => printCurrentPage(app),
          child: Text(l.barExportPrint),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.image_outlined, size: 18),
          onPressed: () => _export(context, exportPagePdf),
          child: Text(l.barExportPdfPicture),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.hub_outlined, size: 18),
          onPressed: () => _export(context, exportPageJsonCanvas),
          child: Text(l.barExportCanvas),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.gesture, size: 18),
          onPressed: () => _export(context, exportPageInkML),
          child: Text(l.barExportInk),
        ),
        const Divider(height: 6),
        MenuItemButton(
          leadingIcon: const Icon(Icons.folder_zip_outlined, size: 18),
          onPressed: () => _exportWithProgress(
              context,
              l.barExportNotebookBusy,
              (report) => materializeNotebook(app,
                  onProgress: (done, total) =>
                      report(l.barExportPageProgress(done, total)))),
          // Say what lands on disk. "Materialize" is this codebase's own
          // architecture vocabulary (`sync/materializer.dart`) and appears
          // in no other user-visible string in the app.
          child: Text(l.barExportNotebook),
        ),
      ];

  Future<void> _export(
      BuildContext context, Future<String?> Function(AppState) fn) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final path = await fn(app);
      if (path != null && context.mounted) {
        messenger?.showToast(
            SnackBar(content: Text(L.of(context).barExportedTo(path))));
      }
    } catch (e) {
      messenger?.showToast(SnackBar(
        content: Text(L.of(context).barSaveFailed('$e')),
        duration: const Duration(seconds: 6),
      ));
    }
  }

  // ── HOME: history + text formatting ──────────────────────────────────

  Widget _homeRow(BuildContext context) {
    final l = L.of(context);
    // Enable from state, not child build order (fixes the greyed-out bug).
    final canFormat = app.canFormatText;
    // What is switched ON at the caret. With the markers collapsed to nothing
    // in the editor, these buttons are the ONLY thing that can tell a student
    // whether the word they are in is already bold — "just have it appear in
    // the toolbar as on" was the whole request.
    final active = app.marksAtCaret();
    Widget fmt(IconData icon, String tip, VoidCallback fn, [MdInline? mark]) =>
        IconButton(
          icon: Icon(icon, size: 18),
          tooltip: tip,
          visualDensity: VisualDensity.compact,
          isSelected: mark != null && active.contains(mark),
          onPressed: canFormat ? fn : null,
        );
    // **`auto` is not a colour**, so the bar under the button shows what the
    // text will actually come out as, the same way the pen's own swatch does
    // (see [currentInkColor]). Painting it as the near-black it usually
    // becomes would advertise black while the text came out light.
    final dark = Theme.of(context).brightness == Brightness.dark;
    // The highlighter's own swatch, drawn as the highlight will actually come
    // out — alpha and all, which in dark mode is most of what it looks like.
    final curHighlight = inlineHighlightColour(app.lastHighlight, dark);
    final lcv = int.tryParse(app.lastColor, radix: 16) ?? 0;
    final curColor = app.lastColor == 'auto'
        ? (dark ? OnoteColors.moon100 : OnoteColors.graphite700)
        : app.lastColor.length == 8
            ? Color(((lcv & 0xFF) << 24) | (lcv >> 8))
            : Color(0xFF000000 | lcv);
    return Row(children: [
      // Undo and redo used to lead this row, which meant they were missing
      // from every other tab. They are in the tab row above now.
      const SizedBox(width: 4),
      // **The row never changes shape.** An earlier revision collapsed the
      // formatting commands to three group heads when nothing was focused, on
      // the reasoning that a wall of greyed glyphs reads as broken. That traded
      // one problem for a worse one: clicking into a text box made ~15 buttons
      // appear and shoved everything to their right across the toolbar, so the
      // control you were reaching for moved out from under the pointer at the
      // exact moment you started using the app. Layout that moves while you aim
      // at it is a harder failure than layout that looks quiet.
      //
      // So: "disabled ≠ hidden" (§7a.2) applies without exception here. Every
      // command holds its position always; the ones that need a caret are
      // greyed, and the hint at the end of the row — which only ever appears
      // AFTER the last control, so it displaces nothing — says why.
      fmt(Icons.format_bold, l.barBold, () => app.wrapSelection('**'),
          MdInline.bold),
      fmt(Icons.format_italic, l.barItalic,
          () => app.wrapSelection('*'), MdInline.italic),
      fmt(Icons.format_underlined, l.barUnderline,
          () => app.wrapSelection('++'), MdInline.underline),
      fmt(Icons.strikethrough_s, l.barStrikethrough,
          () => app.wrapSelection('~~'), MdInline.strike),
      fmt(Icons.code, l.barInlineCode, () => app.wrapSelection('`'),
          MdInline.code),
      // Highlight — a split button like the text colour beside it: the main
      // area highlights in the current colour (or takes the highlight off),
      // the arrow opens the picker. It was one fixed yellow, which for an app
      // whose students highlight to triage a reading list is half a feature.
      Tooltip(
        message: l.barHighlight,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(6),
          onTap: canFormat ? app.toggleHighlight : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.border_color,
                  size: 18,
                  color: !canFormat
                      ? context.surfaces.textSecondary
                      : app.selectionIsHighlighted
                          ? Theme.of(context).colorScheme.primary
                          : null),
              Container(
                  width: 18,
                  height: 3,
                  margin: const EdgeInsets.only(top: 1),
                  color:
                      canFormat ? curHighlight : context.surfaces.textSecondary),
            ]),
          ),
        ),
      ),
      InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: BorderRadius.circular(4),
        onTap: canFormat
            ? () async {
                // No Automatic entry: a highlight has no "whatever contrasts
                // with the page" answer — it IS the thing behind the text.
                // Taking one off is the button beside this one.
                final hex = await showOnoteColorPicker(context, app,
                    initial: app.lastHighlight, allowAuto: false);
                if (hex != null) app.applyHighlightColor(hex);
              }
            : null,
        child: Icon(Icons.arrow_drop_down,
            size: 18, color: canFormat ? null : context.surfaces.textSecondary),
      ),
      const _Div(),
      fmt(Icons.title, l.barHeading1, () => app.toggleLinePrefix('# ')),
      _TextBtn('H2', canFormat, () => app.toggleLinePrefix('## ')),
      _TextBtn('H3', canFormat, () => app.toggleLinePrefix('### ')),
      const _Div(),
      fmt(Icons.format_list_bulleted, l.barBulletList,
          () => app.toggleList(ListKind.bullet)),
      fmt(Icons.format_list_numbered, l.barNumberedList,
          () => app.toggleList(ListKind.numbered)),
      fmt(Icons.check_box_outlined, l.barCheckbox,
          () => app.toggleList(ListKind.checkbox)),
      fmt(Icons.format_quote, l.barQuote, () => app.toggleLinePrefix('> ')),
      const _Div(),
      // Tags (TEXT-5). OneNote users organise around these, so they get a
      // first-class place on Home rather than a submenu. The button shows the
      // caret line's active tags, which is why it reads state on every build.
      _TagButton(app: app),
      _MakeCardButton(app: app),
      const _Div(),
      // Text colour — split button (§7a.2): main area applies the current
      // colour; the arrow opens the full picker (palette/wheel/RGBA).
      Tooltip(
        message: l.barTextColour,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(6),
          onTap: canFormat ? () => app.applyTextColor(app.lastColor) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.format_color_text,
                  size: 18, color: canFormat ? null : context.surfaces.textSecondary),
              Container(
                  width: 18,
                  height: 3,
                  margin: const EdgeInsets.only(top: 1),
                  color: canFormat ? curColor : context.surfaces.textSecondary),
            ]),
          ),
        ),
      ),
      InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: BorderRadius.circular(4),
        onTap: canFormat
            ? () async {
                final hex = await showOnoteColorPicker(context, app,
                    initial: app.lastColor, allowAuto: true);
                if (hex != null) app.applyTextColor(hex);
              }
            : null,
        child: Icon(Icons.arrow_drop_down,
            size: 18, color: canFormat ? null : context.surfaces.textSecondary),
      ),
      // Font — opens the searchable system-font picker.
      IconButton(
        icon: const Icon(Icons.font_download_outlined, size: 18),
        tooltip: l.barTextFont,
        visualDensity: VisualDensity.compact,
        // The box's own font and size are a text box's: a card keeps the app's.
        onPressed: app.inTextBox
            ? () async {
                final f = await showFontPicker(context,
                    current:
                        app.activeEditor?.block.content['font'] as String?);
                if (f != null) app.setActiveBlockFont(f);
              }
            : null,
      ),
      // Font size (TEXT-1). Points, because that's how people think about type
      // and how OneNote/Word present it; stored as 120-dpi px.
      _FontSizeField(app: app, enabled: app.inTextBox),
      if (!canFormat) ...[
        const SizedBox(width: 10),
        // **Clipped, not wrapped, if it does not fit.** The Home row is a
        // horizontal scroll view, so this sentence gets whatever space is
        // left and no more — and every translation of it is longer than the
        // English. Spanish ran off the right edge of a 1440px window the
        // first time the app was rendered in another language. A hard cap
        // plus an ellipsis keeps the row's shape whatever the sentence turns
        // out to be; the tooltip on the greyed-out buttons says the same
        // thing anyway.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Text(l.barClickIntoTextBox,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 11, color: context.surfaces.textSecondary)),
        ),
        const SizedBox(width: 10),
      ],
    ]);
  }

  // ── INSERT ────────────────────────────────────────────────────────────

  Widget _tabButton(ColorScheme scheme, int i, String label) {
    final on = _tab == i;
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      borderRadius: BorderRadius.circular(6),
      // **The one thing that writes `_tab`.** Nothing else in the app may,
      // which is the whole of the answer to "don't force any navigation".
      onTap: () => setState(() {
        _tab = i;
        // Chosen deliberately, so it beats the equation's loan of the row —
        // for THIS equation, and no other.
        _tabbedAwayFrom =
            objectFaceOf(app) == ObjectFace.equation ? app.activeMath : null;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              width: 2,
              color: on ? scheme.primary : Colors.transparent,
            ),
          ),
        ),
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

  /// **Insert renders the catalog** — the same list the canvas's right-click
  /// menu renders, so the two cannot say different things.
  ///
  /// Three groups separated by the bar's own hairline. No printed captions:
  /// only this tab would need them, and a command row that is taller on one
  /// tab than the others moves the layout under your pointer as you switch.
  /// **One row, thirteen buttons, each with its word** — the shape this row
  /// has always had, restored at the owner's request after a release that
  /// split it into three groups and took the words off four of them.
  ///
  /// The grouping did not go away: it is what the right-click menu shows as
  /// three short columns, which is a shape a menu can carry and a row cannot.
  /// [kRibbonOrder] is the row's own order, and a test pins it against the
  /// catalog so the two cannot drift.
  /// The width one [InsertItem] needs inline — measured, not guessed, the
  /// same rule `CompactingToolbar`'s own doc comment sets out: a
  /// `CommandButton` costs 40px plus 12px per character of its label (its
  /// fixed padding and icon against `OnoteType.small`'s own metrics — see
  /// `compacting_toolbar_test.dart`'s width-guard test for how these
  /// constants get caught if a theme change ever moves them), a label-less
  /// entry is the same 40px every compact `IconButton` in this app
  /// measures, +22 for the split button's own dropdown arrow when the item
  /// has [InsertItem.extras], +2 for `_InsertButton`'s own trailing gap.
  static double _insertItemWidth(InsertItem item, L l) {
    final base = item.showLabel ? 40 + item.label(l).length * 12 : 40;
    return base + (item.extras.isEmpty ? 0 : 22) + 2;
  }

  Widget _insertRow(BuildContext context) => _insertRowFor(context, L.of(context));

  Widget _insertRowFor(BuildContext context, L l) => CompactingToolbar(
        controls: [
          for (final item in kInsertRibbon)
            ToolbarControl(
              width: _insertItemWidth(item, l),
              icon: item.icon,
              label: item.label(l),
              inline: _InsertButton(app: app, item: item),
              // Null where this build cannot do it, which greys the folded
              // entry rather than removing it. Same answer as the inline
              // button's, from the same `item.available`.
              onPressed: item.available
                  ? () => item.run(context, app, insertAnchor(app, item))
                  : null,
              submenu: item.extras.isEmpty
                  ? null
                  : [
                      // The split button's own MAIN half, first — folding
                      // must not cost the item the one action it already
                      // had before it grew a dropdown arrow.
                      ToolbarSubmenuItem(
                        icon: item.icon,
                        label: item.label(l),
                        onPressed: item.available
                            ? () =>
                                item.run(context, app, insertAnchor(app, item))
                            : null,
                      ),
                      for (final extra in item.extras)
                        ToolbarSubmenuItem(
                          icon: extra.icon,
                          label: extra.label(l),
                          onPressed: extra.available
                              ? () => extra.run(
                                  context, app, insertAnchor(app, extra))
                              : null,
                        ),
                    ],
            ),
        ],
      );
  Widget _drawRow(BuildContext context) {
    final l = L.of(context);
    final scheme = Theme.of(context).colorScheme;
    // **The eraser lights up while the pen's button is held.**
    //
    // Reported: *"pressing the button on my pen i have defined to be the
    // eraser does not change it."* "Nothing happens" covers two very
    // different faults - the app never being told about the button, and the
    // app being told and doing nothing about it - and until the toolbar said
    // which, neither end could be worked on. It is also simply the right
    // feedback: hold the button, and the tool it is about to become is lit.
    Widget toolButton(Tool t, IconData icon, String tip) {
      final on = app.tool == t || (t == Tool.eraser && app.penErasing);
      return IconButton(
        icon: Icon(icon, size: 18),
        tooltip: tip,
        isSelected: on,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          backgroundColor: on ? scheme.primary.withValues(alpha: .14) : null,
          foregroundColor: on ? scheme.primary : null,
        ),
        onPressed: () => app.setTool(t),
      );
    }

    // **The shapes, and they are always here too — for the reason below.**
    //
    // Issue #10: *"Some simple shapes in pen mode — drawing diagrams with a
    // mouse is really difficult without the simple shapes."* A shape is an
    // ordinary stroke with its points worked out rather than sampled (see
    // [AppState.inkShape]), so the colour, size, highlighter and eraser beside
    // these all keep working on one without being told shapes exist.
    //
    // NOT gated on a pen being in hand, though every instinct says to hide
    // them the rest of the time. That is precisely the bug the colours below
    // already had: reaching for the mouse is how a toolbar button is pressed,
    // and reaching for the mouse is also what puts the pen down — so a
    // pen-only row would vanish as the pointer arrived at it. Choosing a shape
    // picks the pen up instead, exactly as choosing a colour does.
    Widget shapeButton(InkShape? shape, IconData icon, String tip) {
      final on = app.inkShape == shape;
      return IconButton(
        icon: Icon(icon, size: 18),
        tooltip: tip,
        isSelected: on,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          backgroundColor: on ? scheme.primary.withValues(alpha: .14) : null,
          foregroundColor: on ? scheme.primary : null,
        ),
        onPressed: () => app.setInkShape(shape),
      );
    }
    // **The colours are always here.** They used to appear only while a pen,
    // a highlighter or some ink was in hand, and the owner reported what that
    // costs: *"i want it to always be there, not just when im drawing. This
    // also means that the eyedropper is unusable and i cant confirm if it even
    // works or not as when i attempt to select it and move my cursor it then
    // moves away from inking and therefore that disappears."*
    //
    // Exactly, and the eyedropper made it unarguable. Reaching for the mouse
    // is how a toolbar button is pressed, and reaching for the mouse is also
    // what puts the pen back down — so the control was gone before the pointer
    // ever arrived at it. A control that disappears as you aim at it cannot be
    // used, and one that appears and disappears moves everything beside it.
    final highlighting = app.tool == Tool.highlighter;
    final colors =
        highlighting ? OnoteColors.highlighterColors : OnoteColors.penColors;
    // **The default swatch shows what the pen will actually draw.**
    //
    // Reported: *"The default color swatch should also match the actual ink
    // color."* It did not: the swatch was painted a fixed near-black while the
    // default pen draws in whatever contrasts with the page, so in dark mode
    // the toolbar advertised black and the pen wrote white.
    final dark = Theme.of(context).brightness == Brightness.dark;
    Color swatchColor(Color c) =>
        (!highlighting && c == OnoteColors.graphite900 && dark)
            ? OnoteColors.moon100
            : c;

    // What a preset swatch SETS. The pen's first swatch is the default ink,
    // which is `auto` — a colour that resolves when it is drawn — and not the
    // near-black it happens to look like on a light page.
    String inkOf(int i, Color c) =>
        (!highlighting && i == 0) ? 'auto' : inkHexOf(c);

    void useInk(String ink) {
      app.setInkColor(ink);
      // With ink selected (typically just lassoed), a colour click recolours
      // it rather than only arming the next stroke - recolouring after the
      // fact is most of why you lasso a diagram (INK-7).
      if (app.hasInkSelection) {
        app.recolorSelectedInk(ink);
      } else if (app.tool != Tool.pen && app.tool != Tool.highlighter) {
        // Choosing an ink colour is choosing to draw, so this saves the click
        // that the swatches being always-visible would otherwise have added.
        // DELIBERATELY, not automatically, so reaching for the mouse does not
        // put it straight back down - see `AppState.setTool`. (`setTool`
        // clears the selection, which is why this is the branch with none.)
        app.setTool(Tool.pen);
      }
    }

    Widget swatch(String ink, Color shown, String tip) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Tooltip(
            message: tip,
            child: InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              borderRadius: BorderRadius.circular(99),
              onTap: () => useInk(ink),
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: shown,
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: 2,
                    color: app.inkColor == ink
                        ? scheme.primary
                        : Colors.transparent,
                  ),
                ),
              ),
            ),
          ),
        );

    // **Colours somebody made, beside the ones we chose for them.**
    //
    // From issue #7: the palette was six fixed colours with no way to add a
    // seventh. The recents are the same list the text-colour picker keeps, on
    // purpose - a colour is a colour, and somebody who mixed one for a
    // heading should find it under the pen without mixing it again. Presets
    // are filtered out so no colour appears twice in the row.
    final presets = {for (final (i, c) in colors.indexed) inkOf(i, c)};
    // TWO, not four. The owner: *"There are by default a lot of options for
    // colours, more than most people would want, and it looks fine but isnt
    // super nice."* Six presets plus four recents plus two buttons is twelve
    // round things in a row, and the recents are the half that also made the
    // row change width as you used it — everything after them shifted sideways
    // the first few times you mixed a colour. The rest are one click away in
    // the picker, which keeps all of them.
    final recents = [
      for (final hex in app.customColors)
        if (!presets.contains('#${hex.replaceFirst('#', '')}')) hex,
    ].take(2).toList();
    return Row(children: [
      toolButton(Tool.select, Icons.near_me_outlined, l.barToolSelect),
      toolButton(Tool.text, Icons.text_fields, l.barToolText),
      toolButton(Tool.pen, Icons.edit_outlined, l.barToolPen),
      toolButton(
          Tool.highlighter, Icons.border_color_outlined, l.barToolHighlighter),
      toolButton(Tool.eraser, Icons.cleaning_services_outlined, l.barToolEraser),
      toolButton(Tool.lasso, Icons.gesture_outlined, l.barToolLasso),
      const _Div(),
      // Freehand first, and selected by default: it is what the pen does
      // almost all of the time, and it is the way back.
      shapeButton(null, Icons.draw_outlined, 'Freehand'),
      shapeButton(InkShape.line, Icons.horizontal_rule, InkShape.line.tooltip),
      shapeButton(
          InkShape.arrow, Icons.arrow_right_alt, InkShape.arrow.tooltip),
      shapeButton(
          InkShape.rectangle, Icons.crop_square, InkShape.rectangle.tooltip),
      shapeButton(
          InkShape.ellipse, Icons.circle_outlined, InkShape.ellipse.tooltip),
      shapeButton(
          InkShape.triangle, Icons.change_history, InkShape.triangle.tooltip),
      const _Div(),
      for (final (i, c) in colors.indexed)
        swatch(inkOf(i, c), swatchColor(c),
            (!highlighting && i == 0) ? l.barInkDefaultColour : inkOf(i, c)),
      for (final hex in recents)
        swatch('#${hex.replaceFirst('#', '')}', onoteColorFromHex(hex) ?? scheme.onSurface, '#$hex'),
      // The full picker - a palette grid, a hue/saturation field and a hex
      // box - is the one that already exists for text colour. One picker, one
      // set of recents, whatever is being coloured.
      // A palette, not a plus. `add_circle_outline` beside a row of colours
      // reads as "add a colour" — something you do TO the row — when what it
      // opens is the whole picker, every colour included.
      IconButton(
        icon: const Icon(Icons.palette_outlined, size: 18),
        tooltip: l.barInkMoreColours,
        visualDensity: VisualDensity.compact,
        onPressed: () async {
          final picked = await showOnoteColorPicker(context, app,
              initial: app.inkColor,
              title: highlighting
                  ? l.barInkHighlighterColourTitle
                  : l.barInkColourTitle);
          if (picked == null) return;
          app.rememberCustomColor(picked);
          useInk('#${picked.replaceFirst('#', '')}');
        },
      ),
      IconButton(
        icon: const Icon(Icons.colorize_outlined, size: 18),
        tooltip: l.barInkPickColour,
        isSelected: app.pickingInkColor,
        visualDensity: VisualDensity.compact,
        onPressed: () => app.setPickingInkColor(!app.pickingInkColor),
      ),
      const SizedBox(width: 6),
      if (app.pickingInkColor)
        Text(l.barInkPickingHint,
            style:
                TextStyle(fontSize: 11, color: context.surfaces.textSecondary))
      else
        // **One control, not six.** The owner: *"Pen size doesnt change
        // regularly so that can be hiden behind a single menu."* The presets
        // and the exact slider are both in it, and the button itself draws
        // the size it would put down, so the row still says what the pen is
        // set to without spending five buttons saying it.
        PenSizeButton(
          app: app,
          sizes: kPenSizes,
          label: _penSizeLabel,
          onExact: (c) => _showExactPenSize(c, app),
        ),
      // What is left really is about ONE tool, and says nothing at all when
      // that tool is not the one in hand.
      if (app.tool == Tool.eraser) ...[
        const _Div(),
        SegmentedButton<EraserMode>(
          segments: [
            for (final m in EraserMode.values)
              ButtonSegment(
                  value: m,
                  label: Text(m.label, style: const TextStyle(fontSize: 11))),
          ],
          selected: {app.eraserMode},
          onSelectionChanged: (s) => app.setEraserMode(s.first),
          showSelectedIcon: false,
          style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap),
        ),
        const SizedBox(width: 8),
        Text(
            app.eraserMode == EraserMode.area
                ? l.barEraserSplit
                : l.barEraserWhole,
            style:
                TextStyle(fontSize: 11, color: context.surfaces.textSecondary)),
      ],
      if (app.tool == Tool.lasso) ...[
        const _Div(),
        Text(l.barLassoHint,
            style:
                TextStyle(fontSize: 11, color: context.surfaces.textSecondary)),
      ],
      // NO `Spacer` here, and none in any command row. Every row is built
      // inside a horizontal `SingleChildScrollView`, which offers unbounded
      // width — and a flex child (`Spacer` is `Expanded`) under an unbounded
      // constraint is a hard layout assertion, not a soft one. The Draw row
      // therefore failed to lay out *at all*: no pen, no highlighter, no
      // eraser, nothing clickable. Push things apart with a fixed gap.
      // **The hardware preferences are in Settings.** The owner: *"i think
      // that option should be in settings rather than that bar. The whole
      // drawing menu has sprawled out a lot."* What is left on this row is
      // what somebody changes WHILE drawing — the tool, the colour, the size,
      // the shape, how the eraser behaves. What the pen's side button does
      // and whether a finger draws are set once, so they live where you go
      // looking for a setting.
      const SizedBox(width: 4),
    ]);
  }

}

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

/// `H2` / `H3` on the Home row.
///
/// Thin wrapper over [CommandTextButton] so the call sites keep their
/// positional shorthand; the colours and metrics come from the shared control,
/// which is what stops the two heading buttons rendering in the accent while
/// the bold/italic icons beside them render in ink.
class _TextBtn extends StatelessWidget {
  const _TextBtn(this.label, this.enabled, this.onTap);
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CommandTextButton(
        label: label,
        onPressed: enabled ? onTap : null,
      );
}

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

  static const _sizes = <double>[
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
    // Stored px → pt for display; null means "the theme default".
    final px = app.activeBlockFontSize;
    final pt = px == null ? null : px * 72.0 / 120.0;
    final label = pt == null
        ? '–'
        : (pt % 1 == 0 ? pt.toStringAsFixed(0) : pt.toStringAsFixed(1));
    return Tooltip(
      message: enabled
          ? l.barTextSize
          : l.barTextSizeDisabled,
      child: MenuAnchor(
        builder: (context, controller, _) => InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(6),
          onTap: enabled
              ? () => controller.isOpen ? controller.close() : controller.open()
              : null,
          child: Container(
            constraints: const BoxConstraints(minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                  color: enabled
                      ? Theme.of(context).colorScheme.outline
                      : Colors.transparent),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      color: enabled ? null : context.surfaces.textSecondary)),
              Icon(Icons.arrow_drop_down,
                  size: 16, color: enabled ? null : context.surfaces.textSecondary),
            ]),
          ),
        ),
        menuChildren: [
          MenuItemButton(
            onPressed: () => app.setActiveBlockFontSize(null),
            child: Text(l.barFontSizeDefault),
          ),
          for (final s in _sizes)
            MenuItemButton(
              onPressed: () => app.setActiveBlockFontSize(s),
              child: Text(l.barFontSizePt(s.toStringAsFixed(0))),
            ),
        ],
      ),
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
    return MenuAnchor(
      builder: (context, controller, _) => Tooltip(
        message: active.isEmpty
            ? l.barTagLine
            : l.barTagged(active.map((k) => k.label(l)).join(', ')),
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(6),
          onTap: enabled
              ? () => controller.isOpen ? controller.close() : controller.open()
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(active.isEmpty ? Icons.label_outline : active.first.icon,
                  size: 18,
                  color: !enabled
                      ? context.surfaces.textSecondary
                      : active.isEmpty
                          ? null
                          : active.first.color),
              Icon(Icons.arrow_drop_down,
                  size: 16, color: enabled ? null : context.surfaces.textSecondary),
            ]),
          ),
        ),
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
    app.setTagDue(b.id, line, tags.first.kind, picked);
    for (final t in tags.skip(1)) {
      if (t.due != null) app.setTagDue(b.id, line, t.kind, null);
    }
  }

  void _clearDue() {
    final b = app.caretBlock();
    if (b == null) return;
    final line = app.caretLineIndex();
    for (final t in NoteTag.listFrom(b.content)) {
      if (t.line == line && t.due != null) {
        app.setTagDue(b.id, line, t.kind, null);
      }
    }
  }
}

/// One button that turns the caret's line into a flashcard.
///
/// Tags remain the underlying mechanism — a card is a *view* of a tagged line,
/// which is what makes editing the note edit the card. But "tag it Question or
/// Definition, and remember which one, and get the shape right" is a rule the
/// student has to learn before anything happens, and getting it wrong produced
/// nothing with no explanation. This reads the line, picks the tag, and says
/// what it did.
class _MakeCardButton extends StatelessWidget {
  const _MakeCardButton({required this.app});
  final AppState app;

  void _say(BuildContext context, String? msg) {
    if (msg == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showToast(
        SnackBar(content: Text(msg), duration: const Duration(seconds: 3)));
  }

  // **Listens for itself**, because the bar around it does not rebuild for a
  // keystroke that changes nothing it shows (`memo.dart`) — and with a key,
  // so it only rebuilds when there is, or is not, a line to turn into a card.
  @override
  Widget build(BuildContext context) => MemoBuilder(
        listenable: app,
        inputs: () => [app, app.inTextBox],
        builder: _build,
      );

  Widget _build(BuildContext context) {
    // **Never disabled.** With a caret on a line it turns THAT line into a
    // card, which is the good form; with no caret it makes a new card in a
    // box of its own. That second behaviour used to be a separate Insert
    // ribbon entry with the same icon, on a different tab, doing a different
    // thing — one button, two ways of arriving at it.
    final onLine = app.inTextBox;
    final l = L.of(context);
    return MenuAnchor(
      builder: (context, controller, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: onLine
                ? l.barMakeCardFromLine
                : l.barNewCard,
            child: InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              borderRadius: BorderRadius.circular(6),
              onTap: () {
                if (onLine) {
                  _say(context, app.makeCardAtCaret());
                } else {
                  app.insertFlashcard();
                }
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                child: Icon(Icons.style_outlined, size: 18),
              ),
            ),
          ),
          InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            borderRadius: BorderRadius.circular(6),
            onTap: () =>
                controller.isOpen ? controller.close() : controller.open(),
            child: const Icon(Icons.arrow_drop_down, size: 16),
          ),
        ],
      ),
      menuChildren: [
        MenuItemButton(
          leadingIcon: Icon(TagKind.question.icon,
              size: 16, color: TagKind.question.color),
          shortcut:
              const SingleActivator(LogicalKeyboardKey.digit3, control: true),
          onPressed: () => app.toggleTagOnSelection(TagKind.question),
          child: Text(l.barQuestionCard),
        ),
        MenuItemButton(
          leadingIcon: Icon(TagKind.definition.icon,
              size: 16, color: TagKind.definition.color),
          shortcut:
              const SingleActivator(LogicalKeyboardKey.digit5, control: true),
          onPressed: () => app.toggleTagOnSelection(TagKind.definition),
          child: Text(l.barDefinitionCard),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.format_underlined, size: 16),
          onPressed: () {
            if (!app.blankOutSelection()) {
              _say(context, l.barBlankOutNeedsSelection);
            }
          },
          child: Text(l.barBlankOut),
        ),
        const Divider(height: 8),
        MenuItemButton(
          leadingIcon: const Icon(Icons.school_outlined, size: 16),
          onPressed: () {
            if (!app.showStudyPanel) app.toggleStudyPanel();
          },
          child: Text(l.barOpenStudyPanel),
        ),
      ],
    );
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
          Positioned(
            right: 2,
            top: 2,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  // Brass once the exam is inside a week. Colour never carries
                  // this alone (style guide §3.5) — the tooltip says how many
                  // days, and the count itself is unchanged.
                  color: urgent
                      ? OnoteColors.brass500
                      : Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(l.barBadgeCount(due),
                    style: TextStyle(
                        fontSize: 11,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: urgent
                            ? Colors.white
                            : Theme.of(context).colorScheme.onPrimary)),
              ),
            ),
          ),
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
              ? l.barPlannerEmpty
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
          Positioned(
            right: 2,
            top: 2,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  // Red only for something already late; a waiting reminder is
                  // brass, and an ordinary "3 today" is the primary accent.
                  // Colour never carries this alone (style guide §3.5) — the
                  // tooltip says which it is.
                  color: overdue
                      ? OnoteColors.danger
                      : alerts > 0
                          ? OnoteColors.brass500
                          : Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(l.barBadgeCount(alerts > 0 ? alerts : count),
                    style: TextStyle(
                        fontSize: 11,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: overdue || alerts > 0
                            ? Colors.white
                            : Theme.of(context).colorScheme.onPrimary)),
              ),
            ),
          ),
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
  String _tip(L l) {
    // **An unavailable item leads with its name and says why**, even when it
    // is a labelled button whose hover would normally add nothing. A greyed
    // control that will not say what is wrong with it is worse than no
    // control: the one thing it has to communicate is that the app can do
    // this and this build cannot.
    if (!item.available) return '${item.label(l)} — ${l.commandNotInDemo}';
    if (item.showLabel) return item.tooltip?.call(l) ?? '';
    return item.tooltip == null
        ? item.label(l)
        : '${item.label(l)} — ${item.tooltip!(l)}';
  }

  /// The button itself.
  ///
  /// [menu] is the split button's own drop-down, and pressing the main half
  /// closes it first: a file picker opening BEHIND a menu that is still
  /// sitting on top of it reads as the button having done nothing. The
  /// hand-built PDF button this replaced closed it by hand; the generic one
  /// dropped the call, for every split item at once.
  Widget _main(BuildContext context, [MenuController? menu]) {
    void press() {
      if (menu != null && menu.isOpen) menu.close();
      _run(context, item);
    }

    // Disabled rather than hidden. Flutter greys a null `onPressed` for us, so
    // there is no second style to keep in step with the enabled one.
    final onPressed = item.available ? press : null;
    final l = L.of(context);
    return Tooltip(
      message: _tip(l),
      child: item.showLabel
          ? CommandButton(
              icon: item.icon,
              label: item.label(l),
              onPressed: onPressed,
            )
          : IconButton(
              icon: Icon(item.icon, size: OnoteIcon.sm),
              visualDensity: VisualDensity.compact,
              onPressed: onPressed,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Two pixels, not four. The run measured 970px against the 965 a 1280
    // window leaves once the navigator is open, and five pixels is the
    // difference between "Page window" being on screen and being a scroll
    // away — which, for the least familiar entry on the row, is the
    // difference between existing and not.
    const gap = EdgeInsets.only(right: 2);
    if (item.extras.isEmpty) {
      return Padding(
        padding: gap,
        child: _main(context),
      );
    }
    return Padding(
      padding: gap,
      child: MenuAnchor(
        builder: (context, controller, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _main(context, controller),
            InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              borderRadius: BorderRadius.circular(6),
              onTap: () =>
                  controller.isOpen ? controller.close() : controller.open(),
              // A bare 16px icon leaves most of the row's height as dead
              // space around it; sized to the row so the arrow is hittable.
              child: const SizedBox(
                width: 22,
                height: 34,
                child: Icon(Icons.arrow_drop_down, size: 16),
              ),
            ),
          ],
        ),
        menuChildren: [
          for (final extra in item.extras)
            MenuItemButton(
              leadingIcon: Icon(extra.icon, size: 16),
              onPressed: () => _run(context, extra),
              child: Text(extra.label(L.of(context))),
            ),
        ],
      ),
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

/// **What the object row is about**, shown where the contextual tab used to
/// be — and deliberately not a tab.
///
/// A pill, because the token file reserves the full radius for badges and no
/// other control in the bar is that shape — and **no underline ever**, which
/// is what keeps it from being misread as a fifth tab.
///
/// It used to have no `InkWell` and no `onTap` either, on the reasoning that
/// removing the behaviour removed the ambiguity. That held until tapping a
/// tab mid-equation became a way OFF the equation's controls, at which point
/// the unpressable badge was the only thing on screen that could have been
/// the way back and wasn't. It presses now; it is still not a tab, because it
/// is a pill that exists only while its subject does.
class _SubjectBadge extends StatelessWidget {
  const _SubjectBadge({
    required this.icon,
    required this.label,
    this.selected = true,
    this.onTap,
  });

  final IconData icon;

  /// Always a NOUN — the thing itself. Never a verb, never "mode", never
  /// "tools".
  final String label;

  /// Whether the command row is showing this subject's own controls. False
  /// means the student has tabbed away from them while the subject is still
  /// open, which is the state [onTap] exists to leave.
  final bool selected;

  /// Press to bring the row back to this subject. Null when it is already
  /// showing — a control that does nothing when pressed is worse than one
  /// that cannot be.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final l = L.of(context);
    // Filled while its controls are on the row, outlined once they are not:
    // the same "here / go here" pair the tab row makes with its underline,
    // in the register a chip can say it in.
    final chip = Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: selected ? accent.withValues(alpha: 0.10) : Colors.transparent,
        border: selected
            ? null
            : Border.all(color: accent.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(OnoteRadius.full),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: accent),
        const SizedBox(width: 4),
        Text(label,
            style: OnoteType.caption
                .copyWith(fontWeight: FontWeight.w600, color: accent)),
      ]),
    );
    return ExcludeFocus(
      // **Not focusable, even now that it is pressable.** The whole point of
      // pressing it is to get back to an equation that is still open, and an
      // equation that lost the keyboard on the way back would be a poor
      // trade. `InkWell` handles the tap either way.
      child: Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 1, height: 18, color: context.surfaces.border),
          const SizedBox(width: 6),
          Tooltip(
            message: selected ? l.barEscWhenDone : l.barBackToEquation,
            child: onTap == null
                ? chip
                : InkWell(
                    mouseCursor: WidgetStateMouseCursor.clickable,
                    borderRadius: BorderRadius.circular(OnoteRadius.full),
                    onTap: onTap,
                    child: chip,
                  ),
          ),
        ]),
      ),
    );
  }
}


/// **The pen thicknesses somebody actually picks.**
///
/// The owner: *"The slider to adjust the pen size is not intuitive, please
/// have just a few options for size, then maybe an option to adjust it to
/// something more exact or specific."*
///
/// A 1-to-10 slider 110px wide is nine pixels of travel per unit, so choosing
/// a thickness was a drag you had to aim, and reading the one you had meant
/// looking at a handle position rather than at a thickness. Four dots drawn at
/// the size they set answer both: you point at the one that looks right, and
/// the one you are using is the one that is ringed.
///
/// Four rather than five or three: fine, normal, bold, marker. Anything else
/// is still reachable through the slider, which is now behind a button — where
/// a control most people never touch belongs.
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
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (app.inkColor == 'auto') {
    return dark ? OnoteColors.moon100 : OnoteColors.graphite900;
  }
  return onoteColorFromHex(app.inkColor) ??
      (dark ? OnoteColors.moon100 : OnoteColors.graphite900);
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
            if (icon != null)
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
