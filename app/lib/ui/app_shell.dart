/// The window around the page: the top bar, the sidebar, the page and the side
/// panels, and the keyboard shortcuts that work wherever the caret is.
///
/// [AppShell] decides what is on screen at each width (phone, tablet, desktop).
/// What each part shows is in that part's own file.
library;

import 'dart:math' as math;

import 'dock_group.dart';
import 'dock_layout.dart';
import 'floating_viewer.dart';
import 'join_server_dialog.dart' show showJoinServerDialog;
import '../viewer/viewer_mode.dart';
import 'opening_mark.dart';
import '../l10n/l10n.dart';
import '../features.dart';
import '../l10n/labels.dart';
import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kDebugMode, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../diagram/diagram_file.dart' show diagramKeptAsFile;
import '../canvas/block_view.dart';
import '../canvas/media_drop.dart';
import '../canvas/page_canvas.dart';
import '../canvas/read_only_page.dart';
import '../math/math_field.dart';
import '../model/flowchart.dart' show FlowSide;
import '../model/models.dart';
import '../model/tags.dart';
import '../core/onote_ffi.dart';
import '../editor/key_chords.dart';
import '../state/app_state.dart';
import '../state/chart_ops.dart';
import '../state/flowchart_ops.dart';
import '../store/workspace_fs.dart';
import 'alert_popup.dart';
import 'import_progress.dart';
import 'student_strip.dart';
import 'unfinished_import_bar.dart';
import 'command_bar.dart';
import 'context_menus.dart';
import 'onboarding.dart';
import 'open_notice_dialog.dart';
import 'planner_panel.dart';
import 'phone_shell.dart';
import 'command_faces.dart' show WordCount;
import 'feedback_panel.dart';
import 'marking_panel.dart';
import 'review_panel.dart';
import 'side_panel.dart';
import 'protect_dialog.dart';
import 'save_problem_dialog.dart';
import 'keyboard_map.dart' show keysIn;
import 'shortcut_overlay.dart';
import 'sidebar.dart';
import '../export/print_page.dart';
import 'export_dialog.dart' show openOpenoteFileWithFeedback;
import 'study_panel.dart';
import 'notebook_manager.dart';
import 'sync_dot.dart';
import '../theme/tokens.dart';
import 'look_strips.dart';
import 'flow_choices.dart';
import 'toast.dart';
import 'click_cursor.dart';
import 'two_versions_dialog.dart';

/// Layout per style guide §5.4: navigator | (toolbar / canvas-as-hero / status).
///
/// Keyboard handling uses a global HardwareKeyboard handler rather than
/// widget-tree Shortcuts. This is deliberate: on desktop, Flutter's
/// EditableText inserts printable characters via the text-input channel and
/// does NOT consume the raw KeyDownEvent, so ancestor `Shortcuts` with
/// bare-letter activators (V/T/P/H/E …) *shadow* text fields — the exact bug
/// that made those letters untypeable. Here we detect whether a text field is
/// focused and, if so, handle only Escape and let every other key through.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.app});
  final AppState app;

  /// **Where "now" comes from for the nudge burst window, so a test can hold
  /// it still.**
  ///
  /// Whether two Ctrl+arrow presses belong to one movement is a question
  /// about elapsed wall-clock time, and a test that answers it by pressing a
  /// key twice is racing the machine it runs on. `keyboard_map_test` did
  /// exactly that: the burst is 900 ms wide and under a full suite two
  /// presses can land further apart than that, so the burst split, one undo
  /// restored one nudge, and the assertion failed about one run in several —
  /// never alone, which is the worst shape a red build can have.
  ///
  /// [PageCanvas.clock] is the same seam for the same reason.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppState get app => widget.app;

  /// The open notebook can only be read: its page is drawn without an
  /// editor, so nothing is typed that could not be kept.
  bool get _readOnlyHere {
    final nb = app.notebookId;
    return nb != null && app.notebookIsReadOnly(nb);
  }

  /// Whether the Ctrl+/ shortcut reference is up. Tracked here because the
  /// global handler runs even under a dialog: Ctrl+/ must toggle rather than
  /// stack, and Escape must close the overlay instead of falling through to
  /// clear-selection below it.
  bool _shortcutsOpen = false;

  /// Marks the lead sent have arrived: said once, as a message.
  void _marksBackSays() {
    if (!mounted || !app.takeMarksBack()) return;
    final l = L.of(context);
    final shown = app.hasMarksBackPage;
    ScaffoldMessenger.maybeOf(context)?.showToast(SnackBar(
        content: Text(l.markingBack),
        action: !shown
            ? null
            : SnackBarAction(label: l.markingShow, onPressed: app.showMarksBack)));
  }

  /// A drawing held more than can be read and stayed a file: said, so that
  /// nobody wonders why it did not become a flowchart.
  void _diagramKept() {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showToast(SnackBar(content: Text(L.of(context).diagramKeptAsFile)));
  }

  String? _writing;

  /// A box was opened to be written in: the keys come to the page, and the box
  /// takes them from there. It asks only for keys nobody else has
  /// ([keyboardIsGoingSpare]), and a page pressed in the sidebar, or the title,
  /// still had them, so what was just inserted had to be clicked to type in.
  void _keysToWriting() {
    final id = app.editingBlockId;
    if (id == _writing) return;
    _writing = id;
    if (id != null &&
        (!_canvasFocus.hasFocus ||
            app.titleEditing ||
            app.diagramWalk.value != null)) {
      _canvasFocus.requestFocus();
    }
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    app.addListener(_marksBackSays);
    app.addListener(_keysToWriting);
    diagramKeptAsFile.addListener(_diagramKept);
    // The OneNote-style pending caret's arrow keys (live_markdown_engine.dart)
    // reuse this same block-nudge rather than reimplementing it.
    app.navigateNudge = _nudge;
    app.leaveWords = _leaveWords;
    // The app's own paste into writing, for a field that answers its own keys
    // (a card's side): see [AppState.pasteIntoWriting].
    app.pasteIntoWriting = _pasteIntoEditor;
    // One listener, every region: the moment focus leaves the region F6 put
    // it in, the ring is a lie and goes away.
    for (final n in [
      _canvasFocus,
      _sidebarRegion,
      _toolbarRegion,
      _panelRegion,
      _alertRegion
    ]) {
      n.addListener(_regionFocusChanged);
    }
    // A notebook we were HANDED can arrive at any moment: at launch (from the
    // command line) or minutes later, when another double-click hands this
    // instance a file through core/single_instance.dart. One listener covers
    // both, so the second case cannot quietly go unreported the way a
    // launch-only check would leave it.
    app.addListener(_openNoticeChanged);
    // Post-frame: the welcome flow needs a Navigator, and there isn't one
    // until this shell is mounted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The web viewer reads one notebook for someone who may never have used
      // Openote: no tour, no tips, nothing to dismiss first.
      if (inWebViewer) return;
      // The hand-off notice takes the slot when there is one. On a fresh
      // install whose shortcut points at a moved notebook BOTH would fire, and
      // two modal dialogs stacked on first run is a worse first minute than
      // either alone.
      if (app.pendingOpenNotice != null ||
          app.pendingOpenoteFile != null ||
          app.pendingJoinLink != null) {
        _openNoticeChanged();
      } else {
        maybeShowOnboarding(context, app);
      }
      _startUnfinishedImportWatch();
      // Said once, never on a rebuild: the list was damaged and rebuilt.
      if (app.takeListRepaired()) {
        ScaffoldMessenger.maybeOf(context)
            ?.showToast(SnackBar(content: Text(L.of(context).listRepaired)));
      }
    });
  }

  /// **Finishing an import that stopped, on its own, later.**
  ///
  /// Two triggers, because an unfinished import has two shapes. One was
  /// interrupted by closing the app, and is waiting when it opens again —
  /// checked once here, a beat after launch so it never competes with the
  /// first paint. The other stops while the app stays open, and its hour
  /// passes with nobody looking; the timer covers that.
  ///
  /// Every guard that matters lives in [AppState.maybeResumeUnfinishedImport]
  /// rather than here: an import somebody STOPPED is never picked up, an hour
  /// must have passed, nothing else may be importing, and there has to be a
  /// sign-in already — resuming must never pop a Microsoft login at somebody
  /// in the middle of writing.
  Timer? _resumeTimer;

  void _startUnfinishedImportWatch() {
    unawaited(app.maybeResumeUnfinishedImport());
    // Well short of the hour it is waiting for, so the retry lands promptly
    // once it becomes due rather than up to an hour late — and rare enough
    // that a check costing a few map lookups is free.
    _resumeTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (!mounted) return;
      unawaited(app.maybeResumeUnfinishedImport());
    });
  }

  /// True while the notice dialog is up, so a notify that arrives underneath
  /// it cannot stack a second copy.
  bool _noticeShowing = false;

  Future<void> _openNoticeChanged() async {
    if (!mounted) return;
    // A link from a server's page (openote://join): Join with a code, filled in.
    final link = app.pendingJoinLink;
    if (link != null) {
      app.pendingJoinLink = null;
      await showJoinServerDialog(context, app,
          address: link.address, code: link.code, token: link.token);
      return;
    }
    // An Openote file handed over (a double-click on one): opened as a new
    // notebook, with a toast in the reader's language.
    final copy = app.pendingOpenoteFile;
    if (copy != null) {
      app.pendingOpenoteFile = null;
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger != null) {
        await openOpenoteFileWithFeedback(messenger, app, copy);
      }
      return;
    }
    if (_noticeShowing) return;
    final notice = app.pendingOpenNotice;
    if (notice == null) return;
    app.pendingOpenNotice = null; // consumed — shown once, never on rebuild
    _noticeShowing = true;
    try {
      await showOpenNotebookNotice(context, notice);
    } finally {
      _noticeShowing = false;
    }
  }

  @override
  void dispose() {
    _resumeTimer?.cancel();
    app.removeListener(_marksBackSays);
    app.removeListener(_keysToWriting);
    diagramKeptAsFile.removeListener(_diagramKept);
    HardwareKeyboard.instance.removeHandler(_onKey);
    app.navigateNudge = null;
    app.leaveWords = null;
    app.pasteIntoWriting = null;
    app.removeListener(_openNoticeChanged);
    for (final n in [
      _canvasFocus,
      _sidebarRegion,
      _toolbarRegion,
      _panelRegion,
      _alertRegion
    ]) {
      n.removeListener(_regionFocusChanged);
      n.dispose();
    }
    _panelEntry.dispose();
    _ring.dispose();
    super.dispose();
  }

  /// True when a real text field (block editor, page title, find, or any
  /// dialog field) currently owns the keyboard.
  /// Is an EDITOR holding the keyboard?
  ///
  /// This gate is what makes the shell stand down: while it is true, chords
  /// that belong to the canvas (Ctrl+C, Ctrl+X, Delete, the arrows) are left
  /// alone for whatever is being typed into.
  ///
  /// A `MathField` counts, and used not to. It is a bare `Focus` rather than
  /// an `EditableText` — it has no linear string to own — so the shell did not
  /// recognise it as an editor and **Ctrl+X cut the whole block out from under
  /// a person mid-equation.** The field's own Ctrl+X never even ran: the
  /// shell's global handler sees the key first, before focus dispatch.
  bool _editableFocused() {
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx == null) return false;
    bool isEditor(Widget w) => w is EditableText || w is MathField;
    if (isEditor(ctx.widget)) return true;
    var found = false;
    ctx.visitAncestorElements((e) {
      if (isEditor(e.widget)) {
        found = true;
        return false;
      }
      return true;
    });
    return found;
  }

  /// **Whether the focused editor belongs to a BLOCK**, rather than to the
  /// navigator's search field, the find bar, or a dialog.
  ///
  /// [_editableFocused] says "someone is typing" and that is too broad for
  /// the text-editing intents [_blockTextActions] overrides: taking Ctrl+Z
  /// away from the search box would be a regression in its own right. A block
  /// editor always sits inside the `BlockView` that draws its box, and
  /// nothing else in the shell does.
  bool _blockEditorFocused() {
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx == null) return false;
    var found = false;
    ctx.visitAncestorElements((e) {
      if (e.widget is BlockView) {
        found = true;
        return false;
      }
      return true;
    });
    return found;
  }

  /// **Ctrl+Z, Ctrl+Y and Ctrl+V while a block's editor has the keyboard.**
  ///
  /// These are Flutter's own text-editing intents, and the shell's
  /// `HardwareKeyboard` handler cannot take them — its `true` does not stop
  /// the `Shortcuts`/`Actions` dispatch that follows, so both ran. An
  /// `Actions` override does win: `EditableText` and `UndoHistory` build
  /// their handlers with `Action.overridable`, whose whole purpose is to let
  /// an ancestor replace them.
  ///
  /// **A mapped override replaces the default even when it reports itself
  /// disabled.** `Action.overridable` resolves its enabled state to the
  /// override's — `(override ?? default)._isEnabled(...)` — so a disabled
  /// override does not fall back to the field's own action, it KILLS it:
  /// the keystroke resolves to nothing and the field never pastes. That was
  /// the page-title bug — the title is not inside a `BlockView`, so the
  /// paste override gated on [_blockEditorFocused] disabled itself there and
  /// Ctrl+V did nothing (typing worked: characters ride the text-input
  /// channel, not key events). An override must stay enabled for every field
  /// whose default it must still let run, and pass the keystroke on from
  /// inside [run] instead — see [_BlockTextAction].
  ///
  /// **Undo and redo** go to the app's own stack because the field's cannot
  /// be made to work here, and that is structural rather than a bug to be
  /// patched: `UndoHistory` restores a value by assigning it back to the
  /// controller and then asserts the controller holds exactly what it
  /// assigned — and `LiveMarkdownController` rewrites what it is given (a
  /// picture keeps its line; an edit may not land inside an atom reference).
  /// So the stack and the field drift apart, the stack's idea of "current"
  /// goes stale, and a press does nothing at all. The owner: *"i had to press
  /// undo a couple of times before anything happened"*. The app's stack is
  /// the coherent one — `TextBlockView` already pushes a step per 700 ms
  /// burst of typing, `AppState._restore` keeps the caret in the box, and the
  /// step persists and syncs. Two stacks was always one too many.
  ///
  /// **Paste** is here for the same reason: see [_pasteIntoEditor], which
  /// returns false to let the field's own paste run.
  Map<Type, Action<Intent>> _blockTextActions() => <Type, Action<Intent>>{
        // Also for a title or rename field: right after a page, section or
        // group is made the cursor is in its name, and Ctrl+Z there must do
        // what the Undo button does. The field's own undo is nearer the focus
        // and goes first while it has typing to take back; once it has none it
        // declines and this runs.
        UndoTextIntent: _BlockTextAction<UndoTextIntent>(
            _anyTextFieldFocused, (_) => _undoForBlock(redo: false)),
        RedoTextIntent: _BlockTextAction<RedoTextIntent>(
            _anyTextFieldFocused, (_) => _undoForBlock(redo: true)),
        // Enabled for ANY text field, not just a block editor: a mapped
        // override that disables itself kills the field's own paste instead
        // of passing it through (the page-title bug). The block-only part
        // lives in the callback — decline, and [run]'s false hands the
        // keystroke to the field's default paste via `callingAction`.
        PasteTextIntent: _BlockTextAction<PasteTextIntent>(
            _anyTextFieldFocused,
            (_) => _blockEditorFocused() && _pasteIntoEditor()),
      };

  /// A block's editor, or any other text field in the window (not an equation,
  /// which has its own history).
  bool _anyTextFieldFocused() =>
      _blockEditorFocused() || (_editableFocused() && !_mathFieldFocused());

  bool _undoForBlock({required bool redo}) {
    if (redo) {
      app.redo();
    } else {
      app.undo();
    }
    return true;
  }

  /// Whether the primary focus sits in a [MathField] specifically — gate TWO
  /// and THREE of v0.20 B.2.6. While an equation holds the keyboard, the
  /// shell's formatting chords must stand down (Ctrl+B used to BOLD THE
  /// PARAGRAPH from inside an inline equation) and the Escape ladder must
  /// leave the keystroke to the field, whose onExit knows where the caret
  /// goes. `_editableFocused` says "someone is typing"; this says "and it is
  /// an equation".
  bool _mathFieldFocused() {
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx == null) return false;
    if (ctx.widget is MathField) return true;
    var found = false;
    ctx.visitAncestorElements((e) {
      if (e.widget is MathField) {
        found = true;
        return false;
      }
      // An EditableText between the focus and any MathField means the focus
      // is in ordinary text (the LaTeX source view, a nested field) — stop.
      if (e.widget is EditableText) return false;
      return true;
    });
    return found;
  }

  /// The `=` key, however the platform reports it. `add` is the `+` CHARACTER
  /// — what a shifted `=` becomes on a layout that hands Flutter the shifted
  /// logical key — and `numpadAdd` is the keypad's own. The zoom chords below
  /// have always accepted `equal` and `add` for the same reason.
  /// The printable character this keystroke actually PRODUCED, or null.
  ///
  /// The marker chord has to key off the character, never the key: `*` is
  /// Shift+8 on a US layout, Shift+`+` on a German one and an unshifted key of
  /// its own on French AZERTY, and Flutter hands Windows the UNSHIFTED logical
  /// key (the same divergence `_isEqualsKey` exists for, where a shifted `=`
  /// arrives as `equal` plus a Shift flag on Windows and as `add` elsewhere).
  /// Binding `digit8` would give the chord to one keyboard and to no other.
  /// [KeyEvent.character] is what Flutter's own [CharacterActivator] compares,
  /// and its documented caveat is about Alt on macOS, not Control.
  ///
  /// Two guards, each for a concrete misfire:
  ///
  /// * control codes are rejected, because Windows reports Ctrl+letter as
  ///   U+0001…U+001A — Ctrl+F would otherwise arrive as U+0006 and Ctrl+^ as
  ///   U+001E, and a raw code point could collide with a marker;
  /// * the `keyLabel` fallback (for the embedders that report the SHIFTED key
  ///   as the logical one, where `character` may be absent) is taken only when
  ///   Shift is not held. With Shift down the label is ambiguous — on Windows
  ///   it is the unshifted key — so guessing would fire Ctrl+Shift+` as
  ///   backtick/code when the person asked for a tilde.
  static String? _producedCharacter(KeyEvent e, bool shift) {
    bool printable(String s) =>
        s.length == 1 && s.codeUnitAt(0) > 0x20 && s.codeUnitAt(0) != 0x7f;
    final c = e.character;
    if (c != null && printable(c)) return c;
    final label = e.logicalKey.keyLabel;
    if (!shift && printable(label)) return label;
    return null;
  }

  static bool _isEqualsKey(LogicalKeyboardKey k) =>
      k == LogicalKeyboardKey.equal ||
      k == LogicalKeyboardKey.add ||
      k == LogicalKeyboardKey.numpadAdd;

  /// Alt+= — a new equation on the page, with the caret already in it.
  ///
  /// Deliberately the same two calls the Insert ribbon and the right-click
  /// menu make (`addBlock`, then `select(edit: true)`); `MathBlockView` takes
  /// the keyboard itself on its first editing build, so there is nothing more
  /// to do to land the caret.
  ///
  /// With text selected, the words come WITH you rather than being left
  /// behind as a duplicate — `x^2 + 1` written in prose becomes the equation
  /// it was always meant to be. The selection is seeded into BOTH
  /// `linearSource` and `latex`: an equation whose `latex` is empty is swept
  /// away when the editor closes, so seeding only the source would lose the
  /// text if the person pressed Escape without typing.
  void _startEquation({bool forceBlock = false}) {
    // Already writing an equation? Then the chord has nothing to add, and a
    // second empty block appearing underneath would be a surprise.
    for (final b in app.blocks) {
      if (b.id == app.editingBlockId && b.type == BlockType.math) return;
    }

    // **Writing (a paragraph or a card's side), the equation goes in it, at
    // the caret** (`AppState.insertMathAtCaret`, one way for both). Alt+= in
    // writing used to drop a separate equation block below it — which is why
    // the owner reported that Openote "doesnt seem to allow me to do
    // equations inline with a regular text block yet" — and selected words
    // were cut OUT and floated below. Now they stay where the person put
    // them. Alt+Shift+= is the way to a display block of its own (except in a
    // card, which has no "below").
    if ((!forceBlock || app.writingInCard) && app.insertMathAtCaret()) return;

    final ae = app.activeEditor;
    var seed = '';
    Offset at;
    if (ae != null && ae.block.type == BlockType.text) {
      final sel = ae.controller.selection;
      if (sel.isValid && !sel.isCollapsed) {
        seed = ae.controller.text.substring(sel.start, sel.end).trim();
        // Alt+SHIFT+= — a display equation of its own. The words come with it,
        // so they are cut from the paragraph here. Replacing the selection
        // with nothing is the existing "write at the caret" seam, so the text
        // block is committed and undoable exactly as any other edit would be.
        if (seed.isNotEmpty) app.insertTextAtActiveCursor('');
      }
      final b = ae.block;
      final h = b.h ?? app.renderSizes[b.id]?.height ?? 60;
      // `b.y + h + 14` is one of the candidates smartTextPosition snaps to,
      // so the equation lands directly under the paragraph it came from and
      // aligned to its left edge.
      at = app.smartTextPosition(Offset(b.x, b.y + h + 14));
    } else {
      final v = app.canvas.viewport;
      final c = app.canvas.screenToPage(Offset(v.width / 2, v.height / 2));
      at = Offset(c.dx - 180, c.dy - 30); // centred, same as Insert ▸ Equation
    }

    app.insertEquation(at: at, seed: seed);
  }

  bool _onKey(KeyEvent e) {
    _held = e is KeyRepeatEvent;
    _pressedAt = e.timeStamp;
    if (e is! KeyDownEvent) return false;
    final k = e.logicalKey;
    final editable = _editableFocused();
    // Not `isControlPressed` alone: AltGr on Windows arrives as Ctrl+Alt, and
    // read that way `@`, `~`, `#`, `{` and `\` on many keyboards were taken
    // as Ctrl+2, Ctrl+N and the rest (issue #57). See key_chords.dart.
    final ctrl = isShortcutChord(e);
    final altGr = isAltGrTyping(e);
    final shift = HardwareKeyboard.instance.isShiftPressed;

    // Escape: close find / exit our editors / clear selection. Gated on our
    // own state so a dialog's own Escape-to-cancel still works.
    if (k == LogicalKeyboardKey.escape) return _onEscape(editable);

    // F6 / Shift+F6 — walk the window's big areas. Sits with the navigator
    // chords BEFORE the typing early-return on purpose: getting out of the
    // box you are writing in is most of what it is for, and no text field
    // types a character for F6.
    if (k == LogicalKeyboardKey.f6 &&
        !ctrl &&
        !HardwareKeyboard.instance.isAltPressed) {
      return _cycleRegion(shift ? -1 : 1);
    }

    // F7 — Review writing, Word's own key for it. Before the typing
    // early-return for the same reason as F6: it is for stepping out of the
    // box you are in. Nothing happens, and the key is left alone, for anyone
    // who is not writing English.
    if (k == LogicalKeyboardKey.f7 &&
        !ctrl &&
        !shift &&
        !HardwareKeyboard.instance.isAltPressed) {
      if (_routeOnTop || !app.review.available) return false;
      app.toggleReview();
      return true;
    }

    // **Shift+F10 / the Menu key — the same menu the right button opens.**
    //
    // It was reachable from `kSecondaryMouseButton` and from nowhere else, so
    // half of what a person can add to a page had no keyboard route at all.
    // Anchored at the middle of the page area, which is also where the block
    // lands, so what you get is what the anchor said.
    if ((k == LogicalKeyboardKey.f10 && shift) ||
        k == LogicalKeyboardKey.contextMenu) {
      if (_routeOnTop) return false;
      final box = _canvasFocus.context?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return false;
      final b = app.selectedIds.length == 1
          ? app.blocks.where((x) => x.id == app.selectedBlockId).firstOrNull
          : null;
      if (b != null) {
        final at = box.localToGlobal(app.canvas.pageToScreen(Offset(b.x, b.y)));
        showBlockMenu(context, app, b, at);
      } else {
        final centre = box.size.center(Offset.zero);
        showCanvasMenu(context, app, box.localToGlobal(centre),
            app.canvas.screenToPage(centre));
      }
      return true;
    }

    // Alt+= — start a maths equation, OneNote's own chord. Here with the
    // navigator chords, BEFORE the typing early-return: that return lets only
    // Ctrl accelerators through, and reaching for an equation mid-sentence is
    // the whole point of the shortcut. Alt plus a printable key produces no
    // character on Windows or Linux, so nothing is taken away from the field
    // — and `_routeOnTop` keeps it out of a dialog's own text fields. On a
    // Mac, Option+= types `≠`, so there it is Ctrl+Alt+= (`isAltChord`).
    // `!altGr`: German `~` is AltGr on the `+` key, which Windows reports as
    // Ctrl+Alt+=. That is typing, not this chord.
    if (isAltChord(e) &&
        !altGr &&
        _isEqualsKey(k) &&
        !_routeOnTop &&
        !_mathFieldFocused()) {
      // Shift keeps the old behaviour: a display equation in a block of its
      // own. Plain Alt+= now wraps a selection where it stands.
      _startEquation(forceBlock: HardwareKeyboard.instance.isShiftPressed);
      return true;
    }

    // Navigator chords, BEFORE the editable early-return: none of these can
    // collide with typing (no field inserts a character for Ctrl+PageDown),
    // and OneNote users reach for them mid-sentence.
    // F1 — the shortcut reference too, and the same key on every keyboard,
    // for anyone whose `/` is out of reach of Ctrl (an AltGr character).
    // Not over someone else's dialog; over the list itself it closes it.
    if (k == LogicalKeyboardKey.f1 &&
        !ctrl &&
        !shift &&
        (_shortcutsOpen || !_routeOnTop)) {
      _toggleShortcutOverlay();
      return true;
    }
    // **The one gate for every shortcut below (#105, #106, #107).** This
    // handler fires whatever is on top, so a dialog, a menu or a viewer over
    // the shell used to receive Delete, Ctrl+Z, Ctrl+PageDown, Ctrl+N, tool
    // letters and the formatting chords aimed at the page behind it: undo
    // behind "Delete permanently", Delete removing the block behind its own
    // menu, the link dialog's page switched out from under it. Checking
    // `_routeOnTop` key by key is why that kept coming back. Everything above
    // is either handled before it (Escape, F1, the overlay) or checks for
    // itself; Ctrl+/ stays reachable over another dialog, as before.
    if (_routeOnTop && !(ctrl && keyTypes(e, LogicalKeyboardKey.slash, '/'))) {
      return false;
    }
    if (ctrl) {
      // Ctrl+/ — the shortcut reference (keyboard_map.dart). With the
      // navigator chords, before the typing early-return: the whole point is
      // reaching it from wherever you are, and no field types on Ctrl+/.
      // By the character, so a German Ctrl+Shift+7 is Ctrl+/ (`keyTypes`).
      if (keyTypes(e, LogicalKeyboardKey.slash, '/')) {
        _toggleShortcutOverlay();
        return true;
      }
      if (k == LogicalKeyboardKey.pageDown) return _cyclePage(1);
      if (k == LogicalKeyboardKey.pageUp) return _cyclePage(-1);
      if (k == LogicalKeyboardKey.tab) return _cycleSection(shift ? -1 : 1);
      if (keyTypes(e, LogicalKeyboardKey.backslash, r'\')) {
        app.toggleNavCollapsed();
        return true;
      }
      // Ctrl+N — a new page beside the one you are on. OneNote's chord, and
      // it sits here with the other navigator chords, BEFORE the
      // typing early-return: no text field inserts a character for Ctrl+N, and
      // needing to leave the page you are writing on in order to make the next
      // one is exactly the friction a shortcut exists to remove.
      //
      // Ctrl+Shift+N makes a SUB-page of the current one, which is the other
      // half of the same thought and has no other keyboard route at all.
      if (k == LogicalKeyboardKey.keyN) {
        if (shift) {
          unawaited(app.addSubpage());
        } else {
          unawaited(app.addPage());
        }
        return true;
      }
    }

    // While typing: allow only formatting accelerators; everything else
    // flows to the field untouched.
    if (editable) {
      return _onTypingKey(e, ctrl: ctrl, shift: shift);
    }

    if (ctrl) return _onPageChord(k, shift: shift);

    // Bare keys — only reached when no text field is focused. Tool letters
    // additionally step aside when the selection is a box you can TYPE
    // into: there, a letter means "start writing" (type-through, handled
    // on the canvas focus node), not "switch tool".
    //
    // `editingBlockId == null` on both branches below, and not just
    // `editable`: a block can be under the keyboard without a TEXT FIELD
    // being under the keyboard. The board (phase 4) walks its cards on its
    // own focus node, and this handler runs BEFORE the widget tree — so
    // without the guard, Delete on a board card deleted the whole board and
    // P while choosing a card switched to the pen.
    //
    // Not for AltGr: AltGr+E is `€` and AltGr+Q is `@`, characters, not a
    // switch to the eraser.
    if (!_selectedTypeable && app.editingBlockId == null && !altGr) {
      if (k == LogicalKeyboardKey.keyV) return _tool(Tool.select);
      if (k == LogicalKeyboardKey.keyT) return _tool(Tool.text);
      if (k == LogicalKeyboardKey.keyP) return _tool(Tool.pen);
      if (k == LogicalKeyboardKey.keyH) return _tool(Tool.highlighter);
      if (k == LogicalKeyboardKey.keyE) return _tool(Tool.eraser);
    }
    if (k == LogicalKeyboardKey.delete || k == LogicalKeyboardKey.backspace) {
      if (app.editingBlockId == null && app.selectedIds.isNotEmpty) {
        app.removeSelected();
        return true;
      }
    }
    return false;
  }

  /// Escape: one step back out of whatever the person is in.
  bool _onEscape(bool editable) {
    if (_shortcutsOpen) {
      Navigator.of(context, rootNavigator: true).pop();
      return true;
    }
    // Everything below is the SHELL's Escape ladder, and none of it may
    // run while a dialog owns the screen. This handler fires regardless of
    // what is on top, and a HardwareKeyboard handler's `true` does not stop
    // the framework popping the dialog on the same keystroke — so one
    // Escape aimed at a dialog was ALSO toggling find off and unfocusing
    // the dialog's own text field on the way past. Traversal already
    // checked this; the ladder never did.
    if (_routeOnTop) return false;
    if (app.logicPlay.value != null) {
      app.logicPlay.value = null;
      return true;
    }
    if (app.diagramWalk.value != null) {
      app.diagramWalk.value = null;
      return true;
    }
    // While an equation holds the keyboard, Escape means "leave the
    // equation" and nothing else — the field's own handler runs onExit,
    // and the HOST decides where the caret lands. Without this gate one
    // Escape both closed the equation AND deselected the block.
    if (_mathFieldFocused()) return false;
    if (app.flowJoin.value != null) {
      app.flowJoin.value = null;
      return true;
    }
    // Something inside the card's side has the keyboard (a code block):
    // Escape leaves THAT, back to the side, and nothing more.
    if (app.writingInCard &&
        (app.activeSession?.inlineChildFocused ?? false)) {
      return false;
    }
    // The same for a card being written beside other writing: Escape
    // finishes the CARD (its own handler), and the box stays open with the
    // caret just after it. Leaving the box is the next Escape. A card that
    // is all its box holds has nothing beside it to go back to, so one
    // Escape leaves the box (the rung below).
    if (app.writingInCard &&
        app.activeEditor?.block.type == BlockType.text &&
        !app.isSoleCard(app.activeEditor!.block.id)) {
      return false;
    }
    if (app.findOpen) {
      app.toggleFind();
      return true;
    }
    if (app.editingBlockId != null || app.titleEditing) {
      FocusManager.instance.primaryFocus?.unfocus();
      // Hand focus back to the canvas so Tab/arrow traversal keeps
      // working after climbing out of an editor — the root scope would
      // otherwise let the framework's own focus walk take the arrows.
      _canvasFocus.requestFocus();
      // A shape stays chosen, so drawing goes on from it by keyboard. The
      // next Escape lets it go.
      final was = app.editingBlockId;
      app.select(was != null && (app.blockById(was)?.type.isFlow ?? false)
          ? was
          : null);
      return true;
    }
    if (!editable && app.selectedIds.isNotEmpty) {
      app.select(null);
      _canvasFocus.requestFocus();
      return true;
    }
    // **Last rung: put the tool down.** With the Done chip gone, a tool
    // somebody chose from the Draw tab needs a way out that is not a trip
    // back to that tab — and Escape already means "step back out of the
    // thing you are in" everywhere above. The pen's own tool puts itself
    // down when the mouse comes back, so this rung is only ever reached by
    // a tool that was picked on purpose.
    if (app.tool != Tool.select) {
      app.setTool(Tool.select);
      return true;
    }
    // Deliberately NOT a rung for the reminder cards, though they were the
    // one popup with no keyboard route at all (phase-3 audit). Dismissing a
    // reminder writes through to the store — `PlannerState.dismissAlert`
    // calls `reminders.dismiss`, which persists — so it is an action with a
    // consequence, not a step back, and a third idle Escape would silently
    // lose a reminder that had never been read. They join the F6 rotation
    // instead, which puts Done, Snooze and Dismiss all under the keyboard.
    return false;
  }

  /// A key pressed while a text field has the keyboard. Only the formatting
  /// chords are taken; everything else is left to the field.
  bool _onTypingKey(KeyEvent e, {required bool ctrl, required bool shift}) {
    final k = e.logicalKey;
    // **Undo, redo and paste inside a box are NOT handled here.** They are
    // the field's own text-editing intents, and this handler cannot take
    // them: a `HardwareKeyboard` handler's `true` does not stop the
    // framework's `Shortcuts`/`Actions` layer running on the same keystroke
    // (`KeyEventManager.handleRawKeyMessage` dispatches to it either way),
    // so claiming them here left BOTH running — one app undo and one field
    // undo per press, one box paste and one clipboard paste per Ctrl+V.
    // They are overridden where an override actually wins, in
    // [_blockTextActions]; see the note there.
    // `canFormatText` is the same gate the command bar's own buttons
    // read, and it is what stands these chords down while an equation or a
    // table cell inside the paragraph has the keyboard — otherwise Ctrl+B
    // in a cell silently queues a style on the sentence outside it.
    if (ctrl &&
        app.activeEditor != null &&
        !_mathFieldFocused() &&
        app.canFormatText) {
      if (k == LogicalKeyboardKey.keyB) {
        app.wrapSelection('**');
        return true;
      }
      if (k == LogicalKeyboardKey.keyI) {
        app.wrapSelection('*');
        return true;
      }
      // Ctrl+Shift+U — UPPERCASE, and back to lowercase. Before plain
      // Ctrl+U (underline), which does not look at Shift.
      if (shift && k == LogicalKeyboardKey.keyU) {
        app.toggleCase();
        return true;
      }
      if (k == LogicalKeyboardKey.keyU) {
        app.wrapSelection('++'); // underline (TEXT-1)
        return true;
      }
      // Ctrl+= / Ctrl+Shift+= — small text below / above the line
      // (`H~2~O`, `x^2^`), on OneNote's own chords. Reached only from
      // INSIDE a text box: the canvas keeps Ctrl+= for zoom, which is why
      // this sits behind the `editable` early-return and that one does not.
      //
      // `add` is the `+` CHARACTER a shifted `=` reports on layouts that
      // hand Flutter the shifted logical key, so it means "above the line"
      // however Shift arrives; `equal` plus the Shift flag is what Windows
      // sends.
      if (_isEqualsKey(k)) {
        app.wrapSelection(
            (shift || k == LogicalKeyboardKey.add) ? '^' : '~');
        return true;
      }
      // Ctrl+Shift+C — flick the selection to the last colour and back.
      if (shift && k == LogicalKeyboardKey.keyC) {
        app.toggleTextColor();
        return true;
      }
      // Ctrl+1/2/3 — tag the caret's line. OneNote's own chords, so the
      // muscle memory a switching person already has keeps working.
      final tag = switch (k) {
        LogicalKeyboardKey.digit1 => TagKind.todo,
        LogicalKeyboardKey.digit2 => TagKind.important,
        LogicalKeyboardKey.digit3 => TagKind.question,
        LogicalKeyboardKey.digit4 => TagKind.remember,
        LogicalKeyboardKey.digit5 => TagKind.definition,
        _ => null,
      };
      if (tag != null) {
        // Tags are a text box's: on a card's side the chord does nothing,
        // but it is still taken, so the digit is not typed into the card.
        if (app.inTextBox) app.toggleTagOnSelection(tag);
        return true;
      }
      // Ctrl + a Markdown marker character — wrap the word at the caret in
      // it, and press again for another layer: `*w*`, `**w**`, `***w***`,
      // and then nothing, because `****w****` is not emphasis. Which
      // characters count, and where each one stops, come from the grammar
      // (`AppState.markerChordLadders`), so a Ctrl+chord with a character
      // Markdown does not use falls straight through to the field.
      //
      // LAST of the writing chords on purpose: every named accelerator
      // above keeps its meaning, which is why Ctrl+= is still subscript
      // rather than highlight even though `=` has a ladder.
      final produced = _producedCharacter(e, shift);
      if (produced != null && app.cycleMarker(produced)) return true;
    }
    return false;
  }

  /// Ctrl and a key, while nothing is being typed in: the page's own chords.
  bool _onPageChord(LogicalKeyboardKey k, {required bool shift}) {
    if (k == LogicalKeyboardKey.keyC) {
      if (app.selectedIds.isEmpty) return false;
      app.copySelectedBlocks();
      return true;
    }
    if (k == LogicalKeyboardKey.keyX) {
      if (app.selectedIds.isEmpty) return false;
      app.cutSelectedBlocks();
      return true;
    }
    if (k == LogicalKeyboardKey.keyV) {
      // System clipboard first (an image from a screenshot tool), our own
      // block clipboard second. The reverse order would make Ctrl+V paste a
      // stale block instead of the screenshot just taken — and copying a
      // block is far rarer than copying an image from elsewhere. The one
      // exception lives in _pasteFromSystemOrBlocks: plain text that is
      // OLDER than the blocks loses to them.
      _pasteFromSystemOrBlocks();
      return true;
    }
    if (k == LogicalKeyboardKey.keyF) {
      app.toggleFind();
      return true;
    }
    if (k == LogicalKeyboardKey.keyP) {
      // Muscle memory, and the reason P13 was worth doing at all: a person
      // printing a revision sheet reaches for Ctrl+P, not a menu. Unawaited
      // because the OS dialog owns the interaction from here.
      unawaited(printCurrentPage(app));
      return true;
    }
    if (k == LogicalKeyboardKey.keyZ && !shift) {
      app.undo();
      return true;
    }
    if ((k == LogicalKeyboardKey.keyZ && shift) ||
        k == LogicalKeyboardKey.keyY) {
      app.redo();
      return true;
    }
    if (k == LogicalKeyboardKey.keyD) {
      final s = app.selectedBlockId;
      if (s != null) app.duplicateBlock(s);
      return true;
    }
    if (k == LogicalKeyboardKey.keyG) {
      // Ctrl+G joins, Ctrl+Shift+G takes apart — the pairing every drawing
      // tool has used for thirty years, so it needs no teaching.
      //
      // Not swallowed when there is nothing to do: a chord that returns
      // true having changed nothing is a dead key, and this one is reached
      // whenever the canvas has the keyboard.
      if (shift) {
        if (!app.canUngroup) return false;
        app.ungroupSelected();
      } else {
        if (!app.canGroup) return false;
        app.groupSelected();
      }
      return true;
    }
    if (k == LogicalKeyboardKey.equal || k == LogicalKeyboardKey.add) {
      app.canvas.setZoom(app.canvas.scale * 1.2);
      return true;
    }
    if (k == LogicalKeyboardKey.minus) {
      app.canvas.setZoom(app.canvas.scale / 1.2);
      return true;
    }
    if (k == LogicalKeyboardKey.digit0) {
      app.canvas.reset();
      return true;
    }
    return false;
  }

  // ── Block traversal (v0.16 phase 2) ────────────────────────────────────
  //
  // Tab/Enter/arrows do NOT go through the global handler above: a
  // HardwareKeyboard handler's `true` does not stop the framework's own
  // Shortcuts, so consuming arrows globally left Flutter's directional
  // focus walk running in parallel — three arrow presses in, focus had
  // crept into the sidebar search box and traversal went dead (caught by
  // the phase-2 tests). Instead the canvas subtree owns a focus node and
  // overrides those keys with its own Shortcuts, which wins by
  // nearest-ancestor and switches the framework walk off. Dialogs and
  // text fields keep native behaviour for free: they hold focus, so the
  // canvas shortcuts are not on the focus path at all.

  final FocusNode _canvasFocus =
      FocusNode(debugLabel: 'canvas-traversal', skipTraversal: true);

  Widget _canvasKeys(Widget canvas) {
    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.tab): _TraverseIntent(1),
        SingleActivator(LogicalKeyboardKey.tab, shift: true):
            _TraverseIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowLeft): _SpatialIntent(-1, 0),
        SingleActivator(LogicalKeyboardKey.arrowRight): _SpatialIntent(1, 0),
        SingleActivator(LogicalKeyboardKey.arrowUp): _SpatialIntent(0, -1),
        SingleActivator(LogicalKeyboardKey.arrowDown): _SpatialIntent(0, 1),
        SingleActivator(LogicalKeyboardKey.enter): _EditIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter): _EditIntent(),
        // Nudges live here too, not in the global handler: with the canvas
        // focused, an unclaimed Ctrl+arrow falls through to the framework's
        // default ScrollAction, which asserts when more than one primary
        // scrollable exists (the sidebar and the page both do).
        SingleActivator(LogicalKeyboardKey.arrowLeft, control: true):
            _AddIntent(FlowSide.left),
        SingleActivator(LogicalKeyboardKey.arrowRight, control: true):
            _AddIntent(FlowSide.right),
        SingleActivator(LogicalKeyboardKey.arrowUp, control: true):
            _AddIntent(FlowSide.top),
        SingleActivator(LogicalKeyboardKey.arrowDown, control: true):
            _AddIntent(FlowSide.bottom),
        SingleActivator(LogicalKeyboardKey.arrowLeft,
            control: true, shift: true): _NudgeIntent(-1, 0, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowRight,
            control: true, shift: true): _NudgeIntent(1, 0, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowUp,
            control: true, shift: true): _NudgeIntent(0, -1, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowDown,
            control: true, shift: true): _NudgeIntent(0, 1, fine: true),
        // Drawing a diagram: the arrow keys alone go round it, as they do round
        // the page (_SpatialIntent), Ctrl adds to it, Alt moves what is chosen,
        // and Shift changes how it looks.
        SingleActivator(LogicalKeyboardKey.arrowUp, alt: true):
            _NudgeIntent(0, -1, fine: false),
        SingleActivator(LogicalKeyboardKey.arrowUp, alt: true, shift: true):
            _NudgeIntent(0, -1, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowUp, shift: true):
            _LookIntent(FlowSide.top),
        SingleActivator(LogicalKeyboardKey.arrowRight, alt: true):
            _NudgeIntent(1, 0, fine: false),
        SingleActivator(LogicalKeyboardKey.arrowRight, alt: true, shift: true):
            _NudgeIntent(1, 0, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowRight, shift: true):
            _LookIntent(FlowSide.right),
        SingleActivator(LogicalKeyboardKey.arrowDown, alt: true):
            _NudgeIntent(0, 1, fine: false),
        SingleActivator(LogicalKeyboardKey.arrowDown, alt: true, shift: true):
            _NudgeIntent(0, 1, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowDown, shift: true):
            _LookIntent(FlowSide.bottom),
        SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true):
            _NudgeIntent(-1, 0, fine: false),
        SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true, shift: true):
            _NudgeIntent(-1, 0, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowLeft, shift: true):
            _LookIntent(FlowSide.left),
        SingleActivator(LogicalKeyboardKey.backspace, includeRepeats: false):
            _TakeBackIntent(),
        SingleActivator(LogicalKeyboardKey.delete, includeRepeats: false):
            _TakeBackIntent(),
        SingleActivator(LogicalKeyboardKey.keyJ,
            control: true, includeRepeats: false): _JoinIntent(),
        SingleActivator(LogicalKeyboardKey.keyJ,
            meta: true, includeRepeats: false): _JoinIntent(),
        // The same with Cmd, which is what Ctrl means on a Mac everywhere else
        // in the app, and what the shortcut list shows there. Control+arrows
        // are taken by macOS for switching desktops.
        SingleActivator(LogicalKeyboardKey.arrowLeft, meta: true):
            _AddIntent(FlowSide.left),
        SingleActivator(LogicalKeyboardKey.arrowRight, meta: true):
            _AddIntent(FlowSide.right),
        SingleActivator(LogicalKeyboardKey.arrowUp, meta: true):
            _AddIntent(FlowSide.top),
        SingleActivator(LogicalKeyboardKey.arrowDown, meta: true):
            _AddIntent(FlowSide.bottom),
        SingleActivator(LogicalKeyboardKey.arrowLeft, meta: true, shift: true):
            _NudgeIntent(-1, 0, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowRight, meta: true, shift: true):
            _NudgeIntent(1, 0, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowUp, meta: true, shift: true):
            _NudgeIntent(0, -1, fine: true),
        SingleActivator(LogicalKeyboardKey.arrowDown, meta: true, shift: true):
            _NudgeIntent(0, 1, fine: true),
      },
      child: Actions(
        // _CanvasAction gates every binding on THE CANVAS NODE ITSELF
        // holding focus. Without the gate, these Shortcuts sit between
        // every editor on the canvas and the app root, and nearest-ancestor
        // means they shadow the editors' own keys — the field bugs Eric
        // hit: arrows while editing jumped BOXES instead of moving the
        // caret, and Enter was eaten instead of making a new line. A
        // disabled action makes the ShortcutManager report the key
        // unhandled, so it bubbles on to normal text editing.
        actions: {
          _TraverseIntent: _CanvasAction<_TraverseIntent>(
              _canvasFocus, (i) => _traverse(i.dir)),
          _SpatialIntent: _DrawAction<_SpatialIntent>(
              () => _drawing || _canvasFocus.hasPrimaryFocus,
              (i) => _arrow(i.dx, i.dy)),
          _EditIntent:
              _CanvasAction<_EditIntent>(_canvasFocus, (_) => _editSelected()),
          _AddIntent: _DrawAction<_AddIntent>(
              () => _drawing || _canvasFocus.hasPrimaryFocus,
              // Nothing can be added to any other box: it is moved, as it always
              // was.
              (i) => _flowOne != null
                  ? _add(i.way)
                  : _nudge(i.way.out.dx, i.way.out.dy, fine: false)),
          _LookIntent: _DrawAction<_LookIntent>(
              () => _drawing && _looks() != null, (i) => _look(i.way)),
          _TakeBackIntent: _DrawAction<_TakeBackIntent>(_canTakeBack, (_) {
            app.takeBackFlow(_flowOne!);
            _canvasFocus.requestFocus();
          }),
          _JoinIntent: _DrawAction<_JoinIntent>(
              () => _flowShape != null && _canJoin(),
              (_) {
            if (app.startFlowJoin(_flowShape!)) _canvasFocus.requestFocus();
          }),
          _NudgeIntent: _CanvasAction<_NudgeIntent>(
              _canvasFocus,
              (i) => _nudge(i.dx.toDouble(), i.dy.toDouble(), fine: i.fine)),
        },
        // Pointer-down (not tap: it must run even when a drag follows)
        // routes focus to the canvas, so click-a-block-then-arrow works
        // when focus was in the sidebar or toolbar. An editor opening on
        // the same gesture wins afterwards — its request is post-frame.
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            app.flowJoin.value = null;
            if (app.diagramWalk.value != null || app.logicPlay.value != null) {
              // What is being gone through keeps the keys.
            } else if (app.editingBlockId == null) {
              _canvasFocus.requestFocus();
            } else if (_inWords(e.localPosition)) {
              // Pressed in the words: gone into them.
              app.flowThroughId = null;
            } else {
              _keysToPage = true;
            }
          },
          // Pressed somewhere else while writing: once the words are left, the
          // keys are the page's again.
          onPointerUp: (_) {
            if (!_keysToPage) return;
            _keysToPage = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_routeOnTop && app.editingBlockId == null && !_editableFocused()) {
                _canvasFocus.requestFocus();
              }
            });
          },
          child: Focus(
            focusNode: _canvasFocus,
            autofocus: true,
            onKeyEvent: _onCanvasKey,
            child: canvas,
          ),
        ),
      ),
    );
  }

  // ── Region cycling (v0.16 phase 3) ─────────────────────────────────────
  //
  // F6 / Shift+F6 walk the window's big areas: sidebar → toolbar → page →
  // open panel. This is the ONLY keyboard route to the toolbar or a panel:
  // the canvas binds Tab to block traversal (above), so Tab never leaves the
  // page, and `_canvasFocus` is `skipTraversal`, so once focus has left, Tab
  // cannot bring it back either. Everything in the toolbar and the panels
  // was already a focusable Material control — it was simply unreachable.
  //
  // F6 because it is the key every desktop already uses for this (Windows
  // Explorer's panes, every browser's address-bar/page cycle). A guessable
  // key beats a clever one; nobody has to be taught it twice.

  final FocusNode _sidebarRegion =
      FocusNode(debugLabel: 'region-sidebar', skipTraversal: true);
  final FocusNode _toolbarRegion =
      FocusNode(debugLabel: 'region-toolbar', skipTraversal: true);
  final FocusNode _panelRegion =
      FocusNode(debugLabel: 'region-panel', skipTraversal: true);

  /// Where F6 lands INSIDE the open panel — attached around the panel body by
  /// [SidePanel] (see [PanelEntryFocus]), never around the header.
  final FocusNode _panelEntry =
      FocusNode(debugLabel: 'region-panel-body', skipTraversal: true);

  /// The floating reminder stack — attached by [AlertPopup] itself, because
  /// a `Positioned` must be a direct child of its `Stack` and so cannot be
  /// wrapped from here.
  final FocusNode _alertRegion =
      FocusNode(debugLabel: 'region-alerts', skipTraversal: true);

  /// Which region wears the focus ring, or null for none.
  final ValueNotifier<_Region?> _ring = ValueNotifier<_Region?>(null);

  List<_Region> _regions() => [
        _Region.sidebar,
        _Region.toolbar,
        _Region.page,
        // Asked of the focus tree rather than re-derived from the build's
        // conditions: a panel that is open but not currently BUILT (outline
        // and links need a page) must not be a stop that swallows F6.
        if (_panelRegion.context != null) _Region.panel,
        // Last, and only while a reminder is actually showing: it is a
        // transient card, not a place you live.
        if (_alertRegion.context != null) _Region.alerts,
      ];

  FocusNode _regionNode(_Region r) => switch (r) {
        _Region.sidebar => _sidebarRegion,
        _Region.toolbar => _toolbarRegion,
        _Region.page => _canvasFocus,
        _Region.panel => _panelRegion,
        _Region.alerts => _alertRegion,
      };

  /// `hasFocus`, not `hasPrimaryFocus`: a block editor deep inside the canvas
  /// still means "you are on the page".
  _Region? _currentRegion() =>
      _regions().where((r) => _regionNode(r).hasFocus).firstOrNull;

  bool _cycleRegion(int dir) {
    if (_routeOnTop) return false;
    final regions = _regions();
    if (regions.length < 2) return false;
    final cur = _currentRegion();
    // Focus nowhere we recognise (a snackbar, a just-closed dialog): step in
    // from the near end rather than doing nothing.
    final i = cur == null ? (dir > 0 ? -1 : 0) : regions.indexOf(cur);
    final next = regions[(i + dir + regions.length) % regions.length];
    if (next == _Region.page) {
      // The canvas node is skipTraversal, so it is never a candidate below —
      // and it is the right target anyway: focusing it is what turns block
      // traversal back on.
      _canvasFocus.requestFocus();
    } else {
      _focusFirstIn(next == _Region.panel && _panelEntry.context != null
          ? _panelEntry
          : _regionNode(next));
    }
    _ring.value = next;
    return true;
  }

  /// Focus the first control in [region], in READING ORDER — the same
  /// y-then-x rule the canvas traverses blocks by, so "first" means the same
  /// thing everywhere in the app.
  ///
  /// Not `traversalDescendants.first`: that list is built post-order (a
  /// node's children are added before the node itself), so its first entry is
  /// the most deeply nested widget rather than the top-left one. In the study
  /// panel that is a grade button, and the Space that should have revealed a
  /// card would have graded one the reader had not seen.
  void _focusFirstIn(FocusNode region) {
    final candidates = region.traversalDescendants
        .where((n) => !n.rect.isEmpty)
        .toList()
      ..sort((a, b) {
        final dy = a.rect.top.compareTo(b.rect.top);
        return dy != 0 ? dy : a.rect.left.compareTo(b.rect.left);
      });
    // **Not into a text field.** The navigator's first control is its search
    // box now; landing in it would put a caret there and swallow the keys
    // someone pressed F6 to use. A field is still a Tab away.
    bool typing(FocusNode n) =>
        n.context?.findAncestorWidgetOfExactType<EditableText>() != null ||
        n.context?.widget is EditableText;
    (candidates.where((n) => !typing(n)).firstOrNull ??
            candidates.firstOrNull ??
            region)
        .requestFocus();
  }

  /// The ring tracks focus rather than only the F6 press: click away, or Tab
  /// out of the region, and the marker stops claiming you are still there.
  void _regionFocusChanged() {
    final r = _ring.value;
    if (r != null && !_regionNode(r).hasFocus) _ring.value = null;
  }

  /// Marks a region for F6 and paints its ring.
  ///
  /// The ring is an OVERLAY inside the region, not a border on it: a border
  /// would resize the child, and a two-pixel reflow of the canvas moves the
  /// line you are reading. It is drawn only for keyboard navigation and
  /// cleared by the next click — the rule the web's `:focus-visible` follows,
  /// because a permanent outline around whatever you last clicked is noise.
  Widget _regionWrap(_Region r, Widget child) {
    var marked = r == _Region.page
        ? child // the canvas already owns _canvasFocus, one node one Focus
        : Focus(focusNode: _regionNode(r), skipTraversal: true, child: child);
    if (r == _Region.toolbar) {
      // **Clicking the toolbar takes the keyboard off a navigator row** — and
      // off NOTHING ELSE, which is the whole reason for the type test.
      //
      // A toolbar button is an `InkWell` and does not claim focus on tap, so
      // reaching up to press Bold left a section row still holding the
      // keyboard and the next bare Delete took that whole section (the same
      // defect as in the navigator's own background — see `_NavPaneKeys`).
      // But that not-claiming-focus is also exactly why Bold can act on the
      // paragraph you are typing in: steal focus unconditionally and every
      // formatting button would close the editor it was meant to format.
      // So only a navigator row is stood down, never a text field.
      marked = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (FocusManager.instance.primaryFocus is NavRowFocus) {
            _toolbarRegion.requestFocus();
          }
        },
        child: marked,
      );
    }
    return Stack(
      // `passthrough`, so wrapping a region cannot change its size. The
      // default `loose` would hand the canvas — which arrives with TIGHT
      // constraints from its `Expanded` — loose ones instead, and a page
      // that sized itself to its content rather than to the window is not a
      // focus ring, it is a layout bug wearing one.
      fit: StackFit.passthrough,
      children: [
      marked,
      Positioned.fill(
        child: IgnorePointer(
          child: ValueListenableBuilder<_Region?>(
            valueListenable: _ring,
            builder: (context, active, _) => active != r
                ? const SizedBox.shrink()
                : DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2),
                    ),
                  ),
          ),
        ),
      ),
    ]);
  }

  /// The content of panel [kind], or null when it has nothing to show. A single
  /// switch rather than five `if`s in the Row so the F6 marker is applied in
  /// exactly one place — a panel that grew its own `if` would quietly drop out
  /// of the rotation.
  Widget? _panelFor(SidePanelKind kind, TreeNode? page) => switch (kind) {
        SidePanelKind.study => StudyPanel(app: app),
        SidePanelKind.planner => PlannerPanel(app: app),
        SidePanelKind.tags => _TagsPanel(app: app),
        SidePanelKind.outline => page == null ? null : _TocPanel(app: app),
        SidePanelKind.links => page == null ? null : _LinksPanel(app: app),
        // Gone for anyone not writing English.
        SidePanelKind.review =>
          !app.review.available ? null : ReviewPanel(app: app),
        SidePanelKind.marking => !Features.classes || app.markingTarget == null
            ? null
            : MarkingPanel(app: app),
        SidePanelKind.feedback =>
          !Features.classes || page == null ? null : FeedbackPanel(app: app),
        SidePanelKind.viewer =>
          app.viewer == null ? null : DockedViewer(app: app),
      };

  /// Where what is being dragged would land if let go now: which edge and how
  /// many panels come before it. Null when it would stay put or float. The
  /// group there opens a slot of the right size and makes room live.
  ({DockEdge edge, int index})? _drop;

  /// The same, whether or not it changes what is drawn: what a release docks.
  ({DockEdge edge, int index})? _dropRaw;
  SidePanelKind? _dragKind;
  Offset? _lastDragAt;
  ({int x, int y}) _heading = (x: 0, y: 0);

  /// The edge a panel was pulled away from, until it has been out in the
  /// middle: that edge is then slow to catch it again.
  DockEdge? _pulledFrom;

  /// The name of a docked panel following the pointer, so a drag shows. The
  /// viewer is its own window while dragged and needs none.
  final ValueNotifier<({Offset at, SidePanelKind kind})?> _ghost =
      ValueNotifier<({Offset at, SidePanelKind kind})?>(null);

  final Map<DockEdge, GlobalKey<DockGroupState>> _groupKeys = {
    for (final e in DockEdge.values) e: GlobalKey<DockGroupState>(),
  };

  /// The pointer is at [global] while [kind] is dragged by its icon or title.
  void _dragTo(SidePanelKind kind, Offset global) {
    // The first move of a drag: where it came from.
    if (_dragKind == null) _pulledFrom ??= app.dock.edgeOf(kind);
    _dragKind = kind;
    // Which way it is going: an axis counts when it carries a fair share of
    // the move, and the heading is kept while the pointer is still.
    final last = _lastDragAt;
    _lastDragAt = global;
    if (last != null) {
      final d = global - last;
      final m = math.max(d.dx.abs(), d.dy.abs());
      if (m >= 1) {
        _heading = (
          x: d.dx.abs() >= m * .6 ? (d.dx > 0 ? 1 : -1) : 0,
          y: d.dy.abs() >= m * .6 ? (d.dy > 0 ? 1 : -1) : 0,
        );
      }
    }
    _ghost.value = kind == SidePanelKind.viewer
        ? null
        : (at: _dragAreaPoint(global), kind: kind);
    final window = kind == SidePanelKind.viewer && app.viewerFloating
        ? (app.viewerLive.value ?? app.viewerRect)
        : null;
    // A window docks by its leading edge, so grabbing it in the middle does
    // not mean carrying the pointer much further than the window needs.
    DockEdge? edgeAt({DockEdge? reluctant}) => window == null
        ? dockEdgeAt(_dragAreaPoint(global), _dragArea(), reluctant: reluctant)
        : dockEdgeForWindow(
            window, _dragAreaPoint(global), _heading, _dragArea(),
            reluctant: reluctant);
    // Out in the middle once: the edge it came from is ordinary again.
    if (_pulledFrom != null && edgeAt() == null) _pulledFrom = null;
    final e = edgeAt(reluctant: _pulledFrom);
    _dropRaw = e == null
        ? null
        : (
            edge: e,
            index: _groupKeys[e]!.currentState?.indexAt(global, exclude: kind) ??
                0,
          );
    var shown = _dropRaw;
    if (shown != null && app.dock.edgeOf(kind) == shown.edge) {
      // Back where it already is: nothing to make room for.
      final now = [...app.dock.items(shown.edge)]..remove(kind);
      now.insert(shown.index.clamp(0, now.length), kind);
      if (_sameOrder(now, app.dock.items(shown.edge))) shown = null;
    }
    if (shown != _drop) setState(() => _drop = shown);
  }

  bool _sameOrder(List<SidePanelKind> a, List<SidePanelKind> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// The drag has ended. Docks where the slot was and says whether it did.
  bool _dragEnd(SidePanelKind kind) {
    final d = _dropRaw;
    _dropRaw = null;
    _dragKind = null;
    _lastDragAt = null;
    _pulledFrom = null;
    _heading = (x: 0, y: 0);
    _ghost.value = null;
    if (_drop != null) setState(() => _drop = null);
    if (d == null) return false;
    app.movePanel(kind, d.edge, index: d.index);
    return true;
  }

  /// The shell's panels, each docked where it was put (style guide §7c). Beside
  /// the page while the page keeps at least [kPanelMinCanvas] beside them,
  /// each dragged wider or narrower by its inner edge; otherwise only the one
  /// in use, as a sheet over the lower part of the window, dragged taller or
  /// shorter by its top bar. [room] is the width the page and panels share.
  ({Widget? left, Widget? right, Widget? bottom}) _dockedPanels(
      TreeNode? page,
      {required double room,
      bool forceSheet = false}) {
    final h = MediaQuery.sizeOf(context).height;
    app.windowWidth = MediaQuery.sizeOf(context).width;
    // A floor that still shows a few rows, a ceiling that leaves the page its
    // top.
    final top = (h * kPanelSheetMax).clamp(160.0, double.infinity);
    // What each edge shows: every panel docked there that has something to say.
    final onEdge = <DockEdge, List<SidePanelKind>>{
      for (final e in DockEdge.values)
        e: [
          for (final k in app.dock.items(e))
            if (_panelFor(k, page) != null) k,
        ],
    };
    final all = [for (final e in DockEdge.values) ...onEdge[e]!];
    final active = app.openPanel;
    final sides = [DockEdge.left, DockEdge.right]
        .where((e) => onEdge[e]!.isNotEmpty)
        .toList();
    final need = sides.fold<double>(
        0, (sum, e) => sum + app.panelWidth(onEdge[e]!.first));
    // **No room for what is open** falls back to the one sheet, the way a
    // narrow window does: nothing is closed, and widening the window or
    // closing a panel gives them all back. A panel needs at least a header and
    // a few rows down a side, and enough width to read along the bottom.
    final bottomH = onEdge[DockEdge.bottom]!.isEmpty
        ? 0.0
        : (h * app.panelSheetShare).clamp(56.0, top).toDouble();
    final sideRoom = h - kPanelMinCanvasHeight - bottomH;
    final bottomRoom = room - need;
    final crowded = [DockEdge.left, DockEdge.right]
            .any((e) => onEdge[e]!.length * kPanelMinStack > sideRoom) ||
        onEdge[DockEdge.bottom]!.length * kPanelMinAcross > bottomRoom;
    final narrow = forceSheet || crowded || room < need + kPanelMinCanvas;

    PanelPlacement placement(DockEdge edge, SidePanelKind kind,
        {required bool sheet, required double maxW, required Widget child}) {
      final first = onEdge[edge]!.isEmpty ? kind : onEdge[edge]!.first;
      return PanelPlacement(
        sheet: sheet,
        grouped: !sheet,
        edge: edge,
        width: app.panelWidth(first),
        minWidth: app.panelMinW,
        maxWidth: maxW,
        // Read live from the app at each report, never from this build.
        onWidthBy: (dx) => app.dragPanelWidth(
            first, (app.panelWidth(first) + dx).clamp(app.panelMinW, maxW)),
        sheetHeight: (h * app.panelSheetShare).clamp(56.0, top).toDouble(),
        onSheetShareBy: (d) =>
            app.dragPanelSheetShare(app.panelSheetShare + d),
        onResizeEnd: () {
          app.setPanelWidth(first, app.panelWidth(first));
          app.setPanelSheetShare(app.panelSheetShare);
        },
        onClose: () => app.closePanel(kind),
        onMoveTo: sheet ? null : (e) => app.movePanel(kind, e),
        onDragMove: sheet
            ? null
            : (p, delta) {
                // Before the viewer leaves its edge: that is where it came from.
                if (_dragKind == null) _pulledFrom = app.dock.edgeOf(kind);
                if (kind == SidePanelKind.viewer) {
                  if (app.dock.edgeOf(kind) != null) {
                    // Pulled out of its edge: it becomes a window under the
                    // pointer at once and carries on being dragged.
                    app.floatViewer(
                        viewerRectAt(_dragAreaPoint(p), _dragArea()));
                  } else if ((app.viewerLive.value ?? app.viewerRect)
                      case final r?) {
                    app.setViewerRect(keepViewerInside(
                        r.shift(delta), _dragArea()));
                  }
                }
                _dragTo(kind, p);
              },
        onDragEnd: sheet ? null : () => _dragEnd(kind),
        child: child,
      );
    }

    Widget content(SidePanelKind kind) {
      final c = _panelFor(kind, page)!;
      return kind == active
          ? PanelEntryFocus(
              node: _panelEntry, child: _regionWrap(_Region.panel, c))
          : c;
    }

    if (narrow) {
      if (all.isEmpty) return (left: null, right: null, bottom: null);
      // One thing at a time: the panel in use, over the lower part.
      final k = active != null && all.contains(active) ? active : all.first;
      final edge = DockEdge.values.firstWhere((e) => onEdge[e]!.contains(k));
      return (
        left: null,
        right: null,
        bottom: placement(edge, k,
            sheet: true, maxW: app.panelMaxW, child: content(k)),
      );
    }

    double maxFor(DockEdge e) {
      final other = e == DockEdge.left ? DockEdge.right : DockEdge.left;
      final otherW = onEdge[other]!.isEmpty
          ? 0.0
          : app.panelWidth(onEdge[other]!.first);
      final left = room - kPanelMinCanvas - otherW;
      return left < app.panelMinW ? app.panelMinW : left;
    }

    Widget group(DockEdge edge) {
      final kinds = onEdge[edge]!;
      final maxW = edge == DockEdge.bottom ? app.panelMaxW : maxFor(edge);
      final dropHere = _drop != null && _drop!.edge == edge;
      Widget? g;
      if (kinds.isNotEmpty || dropHere) {
        // An edge with nothing on it yet, being dragged to, opens at the size
        // the dragged panel would have.
        final lead = kinds.isNotEmpty ? kinds.first : (_dragKind ?? active);
        final p = lead == null
            ? null
            : placement(edge, lead,
                sheet: false, maxW: maxW, child: const SizedBox());
        g = DockGroup(
          key: _groupKeys[edge],
          edge: edge,
          extent: p == null
              ? 320
              : edge == DockEdge.bottom
                  ? p.sheetHeight
                  : p.width.clamp(app.panelMinW, maxW).toDouble(),
          dropIndex: dropHere ? _drop!.index : null,
          items: [
            for (final k in kinds)
              DockItem(
                  k,
                  app.panelWeight(k),
                  placement(edge, k,
                      sheet: false,
                      maxW: maxW,
                      // Picked up while it is dragged: it fades where it
                      // sits, and the landing slot shows where it will go.
                      child: ValueListenableBuilder(
                          valueListenable: _ghost,
                          child: content(k),
                          builder: (context, g, child) => AnimatedOpacity(
                              opacity: g?.kind == k ? .4 : 1,
                              duration: OnoteMotion.micro,
                              child: child)))),
          ],
          onWeights: (w) => app.setPanelWeights(kinds, w),
          onWeightsEnd: () => app.savePanelWeights(kinds),
          onExtentBy: p == null
              ? (_) {}
              : edge == DockEdge.bottom
                  ? (dy) => p.onSheetShareBy(dy / h)
                  : p.onWidthBy,
          onExtentEnd: p?.onResizeEnd ?? () {},
        );
      }
      return DockSlide(edge: edge, child: g);
    }

    return (
      left: group(DockEdge.left),
      right: group(DockEdge.right),
      bottom: group(DockEdge.bottom),
    );
  }

  /// The area panels dock inside, for the lit zones: the page column.
  final GlobalKey _dockArea = GlobalKey();

  Size _dragArea() =>
      (_dockArea.currentContext?.findRenderObject() as RenderBox?)?.size ??
      MediaQuery.sizeOf(context);

  Offset _dragAreaPoint(Offset global) {
    final box = _dockArea.currentContext?.findRenderObject() as RenderBox?;
    return box == null ? global : box.globalToLocal(global);
  }

  /// True when any route (dialog, viewer, menu) sits above the shell. The
  /// global handler fires regardless, so every canvas-traversal key checks
  /// this — Tab must not move block selection behind an open dialog.
  bool get _routeOnTop =>
      _shortcutsOpen ||
      !mounted ||
      Navigator.of(context, rootNavigator: true).canPop();

  /// Blocks in reading order — THE order, the same y-then-x sort the
  /// Markdown export and the MCP read_page projection use. Ink is skipped:
  /// selecting a stroke cluster by Tab helps nobody.
  List<Block> _traversable() {
    // An arrow comes after the shape it leaves and before the one it reaches,
    // by where it runs: its own box does not say.
    Offset at(Block b) => b.type == BlockType.connector
        ? app.flow.pathOf(b).middle
        : Offset(b.x, b.y);
    return app.blocks.where((b) => b.type != BlockType.ink).toList()
      ..sort((a, b) {
        final p = at(a), q = at(b);
        final dy = p.dy.compareTo(q.dy);
        return dy != 0 ? dy : p.dx.compareTo(q.dx);
      });
  }

  bool _traverse(int dir) {
    if (_routeOnTop) return false;
    final order = _traversable();
    if (order.isEmpty) return false;
    final cur = order.indexWhere((b) => b.id == app.selectedBlockId);
    final next = cur < 0
        ? (dir > 0 ? order.first : order.last)
        : order[(cur + dir + order.length) % order.length];
    app.select(next.id);
    return true;
  }

  bool _editSelected() {
    if (_routeOnTop) return false;
    if (app.flowJoin.value != null) {
      app.finishFlowJoin();
      return true;
    }
    final id = app.selectedBlockId;
    if (id == null || app.editingBlockId != null) return false;
    // A chart that follows a table has its numbers there.
    if (app.blockById(id) case final b? when app.tableOf(b) != null) {
      app.goToTable(b);
      return true;
    }
    app.select(id, edit: true);
    return true;
  }

  // ── Drawing a diagram by keyboard (style guide §8.1) ───────────────────

  /// The page was pressed, away from the words being written.
  bool _keysToPage = false;

  /// Whether the key now being pressed is one held down.
  bool _held = false;

  Duration _pressedAt = Duration.zero;

  /// The last arrow key pressed in a diagram, and what it was out of. Two at
  /// once are one way between them, and as one always comes first, it has been
  /// followed by the time the other does.
  ({FlowSide way, Duration at, String from, String? made})? _last;

  /// Which way [way] and the arrow key pressed just before it, and still down,
  /// go between them. Null when it is a press of its own.
  Offset? _slantWith(FlowSide way, {required bool adding}) {
    final last = _last;
    if (last == null ||
        _held ||
        (last.made != null) != adding ||
        last.way == way ||
        last.way == way.opposite ||
        _pressedAt - last.at > const Duration(milliseconds: 120)) {
      return null;
    }
    final key = switch (last.way) {
      FlowSide.left => LogicalKeyboardKey.arrowLeft,
      FlowSide.right => LogicalKeyboardKey.arrowRight,
      FlowSide.top => LogicalKeyboardKey.arrowUp,
      FlowSide.bottom => LogicalKeyboardKey.arrowDown,
    };
    return HardwareKeyboard.instance.isLogicalKeyPressed(key)
        ? way.out + last.way.out
        : null;
  }

  /// Whether the arrow keys are the diagram's: something is chosen and not
  /// being written in, or is being written in by typing over it. Not while
  /// letters are being put together, when they pick from a list of words.
  bool get _drawing {
    if (_routeOnTop) return false;
    if (app.editingBlockId == null) return _canvasFocus.hasPrimaryFocus;
    if (app.flowThroughId != app.editingBlockId) return false;
    final c = app.activeEditor?.controller.value.composing;
    return c == null || !c.isValid || c.isCollapsed;
  }

  /// The one shape or arrow chosen.
  Block? get _flowOne {
    if (_routeOnTop || app.selectedIds.length != 1) return null;
    final b = app.blockById(app.selectedIds.single);
    return b != null && b.type.isFlow && !b.locked ? b : null;
  }

  /// An arrow key alone: to what is that way.
  void _arrow(int dx, int dy) {
    final way = _sideOf(dx, dy);
    if (app.flowJoin.value != null) return app.aimFlowJoin(way);
    if (_flowOne == null) {
      _spatial(dx, dy);
    } else {
      _go(way);
    }
  }

  /// Ctrl with an arrow key: the next shape that way. A held one draws only
  /// one, or it would fill the page. Out of an arrow there is none to draw.
  void _add(FlowSide way) {
    final b = _flowShape;
    if (b == null || _held || app.flowJoin.value != null) return;
    if (_slantWith(way, adding: true) case final slant?) {
      final from = app.blockById(_last!.from);
      if (from != null && _last!.made == b.id && app.slantFlow(from, b, slant)) {
        _last = null;
        return _show(b);
      }
    }
    final next = app.flowNext(b, way);
    _last = next == null || app.editingBlockId != next.id
        ? null
        : (way: way, at: _pressedAt, from: b.id, made: next.id);
    _show(next);
  }

  static FlowSide _sideOf(int dx, int dy) => dx < 0
      ? FlowSide.left
      : dx > 0
          ? FlowSide.right
          : dy < 0
              ? FlowSide.top
              : FlowSide.bottom;

  /// From the words too.
  bool _canJoin() =>
      _drawing || _flowOne != null && app.editingBlockId == _flowOne!.id;

  void _go(FlowSide way) {
    final from = _flowOne;
    if (from == null) return;
    var to = app.flowStop(from, way);
    final slant = _slantWith(way, adding: false);
    final first = slant == null ? null : app.blockById(_last!.from);
    final aslant = first == null ? null : app.flowSlantStop(first, slant!);
    _last = aslant != null
        ? null
        : (way: way, at: _pressedAt, from: from.id, made: null);
    to = aslant ?? to;
    // With nothing that way it stays, out of the words.
    app.select((to ?? from).id);
    _canvasFocus.requestFocus();
    _show(to);
  }

  /// Out of the words with an arrow key: the same as when it is only chosen.
  void _leaveWords(FlowSide way, {required bool add}) =>
      add ? _add(way) : _go(way);

  /// Bring [b] into view, with room round it for its handles.
  void _show(Block? b) {
    if (b == null) return;
    final r = b.type == BlockType.connector
        ? app.flow.pathOf(b).bounds
        : app.blockRect(b);
    app.canvas.glideToShow(r.inflate(kFlowGap));
  }

  /// What Shift with the arrow keys can change now.
  ({FlowChoices? across, FlowChoices down})? _looks({bool undo = true}) {
    if (app.flowJoin.value != null) return null;
    final chosen = [
      for (final b in app.blocks)
        if (app.selectedIds.contains(b.id)) b
    ];
    if (chosen.any((b) => b.locked)) return null;
    return lookChoices(context, app, chosen, undo: undo);
  }

  void _look(FlowSide way) {
    final on = lookKey(app.selectedIds);
    var was = app.lookKeys.value;
    if (was?.on != on) was = null;
    // While the strips are out it is one change, and one step of undo.
    final looks = _looks(undo: was == null);
    if (looks == null) return;
    final by = way == FlowSide.right || way == FlowSide.bottom ? 1 : -1;
    final across = way.out.dx != 0;
    final list = (across ? looks.across : looks.down)?.items;
    if (list == null) return;
    final now = list.indexWhere((c) => c.on);
    list[now < 0 ? (by > 0 ? 0 : list.length - 1) : (now + by) % list.length]
        .pick();
    app.lookKeys.value = (
      on: on,
      across: (was?.across ?? 0) + (across ? by : 0),
      down: (was?.down ?? 0) + (across ? 0 : by),
    );
  }

  /// Backspace and Delete in a shape nothing has been written in.
  bool _canTakeBack() {
    final b = _flowShape;
    return b != null &&
        app.flowThroughId == b.id &&
        _drawing &&
        app.canTakeBackFlow(b);
  }

  /// Whether [at], in the canvas, is in the words being written.
  bool _inWords(Offset at) {
    final b = app.blockById(app.flowThroughId ?? '');
    if (b == null) return false;
    return (b.type == BlockType.connector
            ? Rect.fromCenter(
                center: app.flow.pathOf(b).middle, width: 120, height: 40)
            : app.blockRect(b))
        .contains(app.canvas.screenToPage(at));
  }

  /// Nearest block in the pressed direction, centre to centre, with drift
  /// off-axis costing double — the standard directional-navigation score.
  bool _spatial(int dx, int dy) {
    if (_routeOnTop) return false;
    // The arrow keys go from box to box; Tab stops at the arrows between.
    final order = [
      for (final b in _traversable())
        if (b.type != BlockType.connector || b.id == app.selectedBlockId) b
    ];
    if (order.isEmpty) return false;
    final cur =
        order.where((b) => b.id == app.selectedBlockId).firstOrNull;
    if (cur == null) {
      app.select(order.first.id);
      return true;
    }
    Offset centre(Block b) => b.type == BlockType.connector
        ? app.flow.pathOf(b).middle
        : Offset(b.x + b.w / 2, b.y + (b.h ?? 80) / 2);
    final c0 = centre(cur);
    Block? best;
    var bestScore = double.infinity;
    for (final b in order) {
      if (b.id == cur.id) continue;
      final c = centre(b);
      final along = (c.dx - c0.dx) * dx + (c.dy - c0.dy) * dy;
      if (along <= 0) continue;
      final cross = (dx != 0 ? (c.dy - c0.dy) : (c.dx - c0.dx)).abs();
      final score = along + cross * 2;
      if (score < bestScore) {
        bestScore = score;
        best = b;
      }
    }
    // At the edge with nothing further: still consumed, so the keystroke
    // can't fall through and wander the widget focus tree.
    if (best != null) app.select(best.id);
    return true;
  }

  /// The one shape chosen, being typed in or not.
  Block? get _flowShape {
    if (_routeOnTop || app.selectedIds.length != 1) return null;
    final b = app.blockById(app.selectedIds.single);
    return b?.type == BlockType.shape && !b!.locked ? b : null;
  }

  /// A single selected block that accepts typing — the condition under
  /// which a bare letter means "write" rather than "switch tool".
  bool get _selectedTypeable {
    if (app.selectedIds.length != 1 || app.editingBlockId != null) {
      return false;
    }
    final t = app.blocks
        .where((x) => x.id == app.selectedBlockId)
        .firstOrNull
        ?.type;
    return t == BlockType.code || (t?.holdsText ?? false);
  }

  /// Type-through (Eric: "if i tap a key on my keyboard it should put me
  /// into editing mode, chuck me at the end of the box and put that
  /// character in"). Runs on the canvas focus node, so it exists exactly
  /// when a block is selected but nothing is being edited.
  KeyEventResult _onCanvasKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final ch = e.character;
    if (ch == null || ch.isEmpty) return KeyEventResult.ignored;
    // Control characters and chords are someone else's business. AltGr is
    // not a chord: it is how `@` or `\` is typed on most keyboards outside
    // the US and UK, and it arrives as Ctrl+Alt (key_chords.dart). On a Mac
    // the same characters come from Option alone (Option+L is `@` on a
    // German Mac), so there Option is typing too.
    if (ch.codeUnits.every((u) => u < 0x20)) return KeyEventResult.ignored;
    final hw = HardwareKeyboard.instance;
    final optionTyping = defaultTargetPlatform == TargetPlatform.macOS &&
        hw.isAltPressed &&
        !hw.isControlPressed &&
        !hw.isMetaPressed;
    if (!isAltGrTyping(e) &&
        !optionTyping &&
        (hw.isControlPressed || hw.isMetaPressed || hw.isAltPressed)) {
      return KeyEventResult.ignored;
    }
    if (app.selectedIds.length != 1 || app.editingBlockId != null) {
      return KeyEventResult.ignored;
    }
    final b =
        app.blocks.where((x) => x.id == app.selectedBlockId).firstOrNull;
    if (b == null ||
        (!b.type.holdsText && b.type != BlockType.code)) {
      return KeyEventResult.ignored;
    }
    // No caret token → the editor opens at the end, which is the intent here.
    b.type.isFlow ? app.writeOver(b) : app.select(b.id, edit: true);
    _typeThrough(b.id, ch, tries: 8);
    return KeyEventResult.handled;
  }

  /// Deliver the typed character once the editor exists. The editor builds
  /// a frame (or two) after select(edit:true); it registers its controller
  /// via setActiveEditor, which is the delivery address.
  void _typeThrough(String id, String ch, {required int tries}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || app.editingBlockId != id) return;
      final ed = app.activeEditor;
      if (ed == null || ed.block.id != id) {
        if (tries > 0) _typeThrough(id, ch, tries: tries - 1);
        return;
      }
      final c = ed.controller;
      final sel = c.selection;
      // Over a letter it was given, and after anything somebody wrote.
      final given = ed.block.type == BlockType.shape &&
          c.text.isNotEmpty &&
          ed.block.content['auto'] == c.text;
      final at = given ? 0 : sel.isValid ? sel.start : c.text.length;
      final end = given || !sel.isValid ? c.text.length : sel.end;
      c.value = c.value.copyWith(
        text: c.text.replaceRange(at, end, ch),
        selection: TextSelection.collapsed(offset: at + ch.length),
      );
      // Through the one save every registered editor has (a card's side, in
      // a paragraph, is not `block.content[contentKey]`).
      app.commitActiveEditor();
    });
  }

  /// One undo entry per nudge BURST, not per keypress — holding an arrow is
  /// one movement the way one drag is, and pausing ~a second starts a new
  /// undoable step. The clock is [AppShell.clock].
  int _lastNudgeMs = 0;
  bool _nudge(double dx, double dy, {required bool fine}) {
    if (_routeOnTop) return false;
    if (app.selectedIds.isEmpty) return false;
    final step = fine ? 1.0 : (app.effectiveSnap ? app.gridSize : 8.0);
    final now = AppShell.clock().millisecondsSinceEpoch;
    if (now - _lastNudgeMs > 900) app.pushUndo();
    _lastNudgeMs = now;
    app.moveSelectedBy(dx * step, dy * step);
    for (final b in app.blocks.where((b) => app.selectedIds.contains(b.id))) {
      app.clampBlockToPage(b);
    }
    return true;
  }

  void _toggleShortcutOverlay() {
    if (_shortcutsOpen) {
      Navigator.of(context, rootNavigator: true).pop();
      return;
    }
    _shortcutsOpen = true;
    unawaited(showShortcutOverlay(context)
        .whenComplete(() => _shortcutsOpen = false));
  }

  bool _tool(Tool t) {
    app.setTool(t);
    return true;
  }

  /// Ctrl+PageDown / Ctrl+PageUp — the next/previous page in the active
  /// section, in the navigator's visible order. OneNote's own chords.
  /// Clamped at the ends rather than wrapping: wrapping silently teleports
  /// you from the last page to the first, which reads as "it jumped".
  bool _cyclePage(int dir) {
    final sec = app.activeSectionId;
    if (sec == null) return false;
    final pages = app.pagesOf(sec);
    if (pages.isEmpty) return false;
    final i = pages.indexWhere((n) => n.id == app.pageId);
    final next = pages[(i + dir).clamp(0, pages.length - 1)];
    if (next.id != app.pageId) app.selectPage(next.id);
    return true;
  }

  /// Ctrl+Tab / Ctrl+Shift+Tab — the next/previous section. Wrapping IS right
  /// here: cycling a ring of sections is the mental model, same as browser
  /// tabs.
  bool _cycleSection(int dir) {
    final secs =
        app.nodes.where((n) => n.kind == NodeKind.section).toList();
    if (secs.isEmpty) return false;
    var i = secs.indexWhere((n) => n.id == app.activeSectionId);
    if (i < 0) i = 0;
    app.activateSection(secs[(i + dir + secs.length) % secs.length].id);
    return true;
  }

  /// Ctrl+V while the caret is in a text box, when the clipboard holds an
  /// image: splice an in-flow reference at the caret.
  ///
  /// Deliberately fire-and-forget and never blocking: the keystroke is passed
  /// through to Flutter's own paste regardless, so a clipboard with both an
  /// image and text still pastes the text if the image read fails. In the
  /// normal case the image read wins the race by a frame and the text branch
  /// finds nothing to do.
  /// Ctrl+V inside a box.
  ///
  /// A box cut or copied from the canvas pastes its WRITING here (the owner:
  /// *"Id ideally like it to paste the contents of that box into the box im
  /// currently editing"*) — but only when those boxes are the newer of the
  /// two clipboards, by the same rule the canvas uses: the system still holds
  /// exactly the text it held when they were copied, so nothing has been
  /// copied since. Anything newer than that is what the person just chose.
  ///
  /// True swallows the keystroke, which only happens once the text is in.
  /// Everything else returns false and the field's own paste runs: plain
  /// text, and a picture through [_pasteImageIntoEditor], whose clipboard
  /// read cannot be awaited here (see the caller).
  bool _pasteIntoEditor() {
    if (!app.canPasteBlocks || app.blockClipboardAsText() == null) {
      _pasteImageIntoEditor();
      return false;
    }
    // Synchronous as far as the field is concerned: a `Future` resolved
    // before this frame's keystroke reaches the engine would still be too
    // late, so the probe decides and the insert happens in its callback,
    // while the keystroke itself is swallowed either way. Swallowing is safe
    // because the fallback below does the plain-text paste itself.
    unawaited(() async {
      await app.settleBlockClipboard();
      final probe = await probeClipboard();
      if (!mounted) return;
      final theirs = probe.kind == PasteResult.text ? probe.text : null;
      // `plainText`, not `theirs`: the newer-clipboard check is about the
      // plain text on BOTH sides, and a picture with text beside it reports
      // no `text` at all. See [probeClipboard].
      if (await app.blockClipboardIsNewer(probe.plainText) && mounted) {
        if (app.pasteBlocksIntoText()) return;
      }
      if (!mounted) return;
      // Not the boxes after all: do what the field would have done.
      // Through the engine's own paste, so the formatters that turn pasted
      // maths into maths still run and the undo step is the field's.
      if (theirs != null && theirs.isNotEmpty) {
        if (app.activeSession?.pasteFromClipboard() ?? false) return;
        app.insertTextAtActiveCursor(theirs);
      } else {
        await _pasteImageIntoEditor();
      }
    }());
    return true;
  }

  Future<void> _pasteImageIntoEditor() async {
    final ae = app.activeEditor;
    if (ae == null) return;
    final bytes = await readClipboardImage();
    if (bytes == null || !mounted) return;
    if (app.activeEditor?.block.id != ae.block.id) return; // moved on
    // `tryAddBlob`: this path is fire-and-forget by design (see above), which
    // is exactly where a throwing `writeBlob` — full disk, read-only folder —
    // used to disappear without a word. The status bar now says so, and no
    // reference to unstored bytes is spliced into the text.
    final hash = app.tryAddBlob(bytes.bytes, bytes.mime);
    if (hash == null) return;
    app.insertTextAtActiveCursor('\n![](sha256:$hash)\n');
    if (ae.block.type == BlockType.text) {
      ae.block.content['autoWidth'] = false;
    }
  }

  /// Ctrl+V on the canvas: system clipboard media if there is any, else our
  /// own copied blocks.
  Future<void> _pasteFromSystemOrBlocks() async {
    // The pointer, taken before any await: it can move while the clipboard is
    // read, and the paste belongs where it was when Ctrl+V was pressed.
    final pointer = app.pointerOnPage();
    final at = pointer ??
        app.canvas.screenToPage(Offset(
            app.canvas.viewport.width / 2, app.canvas.viewport.height / 2));
    // The theme before any await (it needs a live context), and the page the
    // paste is for: either may be gone by the time the clipboard answers.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final key = app.openKey;
    await app.settleBlockClipboard();
    if (!mounted || !app.stillOpen(key)) return;
    // Images and files keep first claim — a screenshot just taken must beat
    // a block copied minutes ago (the comment at the Ctrl+V key handler).
    // But when the system offers ONLY plain text, that text can be the OLDER
    // of the two: cutting an equation block and pasting used to resurrect
    // the `$…$` its own Ctrl+C had left on the system clipboard, instead of
    // the block just cut. So look before pasting, and let the newer
    // clipboard win.
    final probe = await probeClipboard();
    if (!mounted || !app.stillOpen(key)) return;
    if (probe.kind == PasteResult.text &&
        await app.blockClipboardIsNewer(probe.plainText)) {
      if (!mounted || !app.stillOpen(key)) return;
      app.pasteBlocks(at: pointer);
      return;
    }
    final result = await pasteOntoCanvas(app, at, dark: dark);
    if (result == PasteResult.nothing && mounted && app.canPasteBlocks) {
      app.pasteBlocks(at: pointer);
    }
  }

  /// Memoised navigator. The whole shell sits under one `ListenableBuilder`, so
  /// *every* notify — each keystroke (`markDirty`), each drag frame — used to
  /// rebuild the navigator too: three `nodes.where(...)` scans plus a nested
  /// per-group scan, and a fresh `_PageTile` (`DragTarget` + `Draggable` +
  /// `InkWell`) for every visible page. Returning the identical widget when
  /// nothing the navigator displays has changed lets Flutter skip that subtree
  /// entirely (§7a.6 keystroke-to-paint budget).
  Widget? _navCache;

  /// For the phone's drawer: the menu button opens it, choosing a page closes it.
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  /// What the tablet's rail last asked the drawer to open on.
  PhoneNavStart _railStart = PhoneNavStart.sections;
  List<Object?>? _navKey;

  /// The navigator, built once and reused until something it shows changes.
  ///
  /// This is where the technique the command bar and the object row now use
  /// started — see `memo.dart`, which generalises it and carries the
  /// measurements. It stays hand-rolled here because the memo belongs to this
  /// ONE child: the shell's own build has to run on every notification, since
  /// that is what puts the page on screen.
  Widget _navigator() {
    final key = <Object?>[
      app.nodesRevision,
      app.pageId,
      app.activeSectionId,
      app.notebookId,
      app.notebooks.length,
      // The two-column layout's own state. Every piece of state the navigator
      // RENDERS must appear here, or the change paints only after something
      // else happens to invalidate the memo — a stale-not-broken failure that
      // passes a quick smoke test and fails in real use.
      // The "opening" mark replaces an empty outline while a notebook is read in.
      app.openingNotebook,
      app.navCollapsed,
      app.navSectionsW,
      app.navPagesW,
      app.navHome,
      // Collapse toggles, favourites, Home — bumped explicitly. A counter and
      // not the sets' lengths, because one collapse plus one expand between
      // frames leaves the length identical while the CONTENTS changed.
      app.navRevision,
    ];
    final cached = _navCache;
    if (cached != null && _navKey != null && _listEq(_navKey!, key)) {
      return cached;
    }
    _navKey = key;
    return _navCache = Sidebar(app: app);
  }

  static bool _listEq(List<Object?> a, List<Object?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // Above everything, so it is an ancestor of every block editor in the
    // page — which is where an `Action.overridable` looks for its override.
    //
    // The `Shortcuts` adds the one activator Flutter's text defaults leave
    // out: they map Ctrl+Shift+Z to redo but not Ctrl+Y, and Openote has
    // always taken both. Mapping it to the SAME intent keeps one path for
    // redo rather than a second one that could fire alongside it.
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.keyY, control: true):
            RedoTextIntent(SelectionChangedCause.keyboard),
      },
      child: Actions(
        actions: _blockTextActions(),
        child: _shell(context),
      ),
    );
  }

  Widget _shell(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final page = app.nodes.where((n) => n.id == app.pageId).firstOrNull;
        if (isPhoneWidth(context)) return _phoneShell(context, page);
        // A tablet held upright: the navigator is a rail and opens as a drawer.
        final upright = isTabletPortrait(context);
        return Scaffold(
          key: upright ? _scaffoldKey : null,
          drawer: upright
              ? Drawer(
                  width: 336,
                  child: PhoneNavigator(
                      key: ValueKey(_railStart),
                      start: _railStart,
                      app: app,
                      onPicked: () => _scaffoldKey.currentState?.closeDrawer()),
                )
              : null,
          // A `Stack`, so a reminder floats OVER the page rather than pushing
          // it. An alert that reflowed the canvas would move the line you were
          // typing on, which is a worse interruption than the one it is
          // delivering.
          // Any click means "I am steering with the mouse now", so the F6
          // ring stops advertising a region the user has left. `deferToChild`
          // so this changes no hit testing — it only listens on the way past.
          body: SafeArea(
            // Nothing under a tablet's status bar or gesture bar (and no
            // effect at all on a computer, which has neither).
            child: Listener(
            onPointerDown: (_) => _ring.value = null,
            child: Stack(children: [
            Row(
            children: [
              if (upright)
                TabletRail(
                    app: app,
                    onOpen: (start) {
                      setState(() => _railStart = start);
                      _scaffoldKey.currentState?.openDrawer();
                    })
              else
                _regionWrap(_Region.sidebar, _navigator()),
              const VerticalDivider(width: 1),
              Expanded(
                child: LayoutBuilder(builder: (context, size) {
                // **Decided by the room the PAGE would have, not by the
                // window.** The column to the right of the navigator is what
                // the canvas and any panel share, so that is the width asked:
                // a wide window with the navigator open and a narrow one with
                // it folded can leave the same room. See [_dockedPanels].
                final placed = _dockedPanels(page, room: size.maxWidth);
                return Column(
                  children: [
                    _regionWrap(_Region.toolbar, CommandBar(app: app)),
                    // **No third band.** The page controls it carried are
                    // the Page tab now, and the equation palette borrows the
                    // command row — see `command_faces.dart`. What that band
                    // existed to protect is untouched: the chrome is ONE
                    // height in every state of the app, so the canvas box
                    // never moves and there is no compensating pan to write.
                    if (app.findOpen) _FindBar(app: app),
                    // The breadcrumb is CONTEXT, not a second navigator
                    // (§7d). With the navigator expanded it repeats what is
                    // already on screen two inches to the left, so it spends a
                    // full-width row saying nothing. Collapsed — or on the
                    // rail — it is the only place the notebook and section are
                    // named, and it earns the row.
                    if (page != null && app.navCollapsed)
                      _PageHeader(app: app, page: page),
                    // A notebook that is not all here says so, above the page
                    // rather than over it: one line, no focus, nothing
                    // covered. It renders nothing at all unless there is
                    // something unfinished.
                    UnfinishedImportBar(app: app),
                    // A notebook this device can only read says why, and its
                    // page takes no typing (see [ReadOnlyPage]).
                    ReadOnlyBar(app: app),
                    // A teacher looking at one person's work: whose, and the
                    // arrows to the next (docs/server/19 §3).
                    StudentStrip(app: app),
                    Expanded(
                      key: _dockArea,
                      child: Stack(fit: StackFit.expand, children: [
                      Positioned.fill(child: Row(
                        children: [
                          if (placed.left != null) placed.left!,
                          Expanded(
                            // The gate is HERE, at the point the canvas would
                            // be built, rather than only on the click that
                            // opened the page. A page can become locked while
                            // it is on screen — the policy expires, or "Lock
                            // now" is pressed — and gating only the click
                            // would leave the content sitting there.
                            child: _regionWrap(
                                _Region.page,
                                app.pageLoading
                                    ? const OpeningMark()
                                    : page == null
                                    ? _EmptyState(app: app)
                                    : app.isLocked(page.id)
                                        ? _LockedPage(app: app, page: page)
                                        : _readOnlyHere
                                        ? ReadOnlyPage(app: app)
                                        : _canvasKeys(PageCanvas(
                                            key: ValueKey(app.pageId),
                                            state: app))),
                          ),
                          // A panel draws its own inner edge, which is also
                          // the handle that resizes it.
                          if (placed.right != null) placed.right!,
                        ],
                      )),
                      FloatingViewer(
                          app: app,
                          onDrag: (p) => _dragTo(SidePanelKind.viewer, p),
                          onDrop: () => _dragEnd(SidePanelKind.viewer)),
                      ValueListenableBuilder(
                        valueListenable: _ghost,
                        builder: (context, g, _) => g == null
                            ? const SizedBox.shrink()
                            : Positioned(
                                left: g.at.dx + 14,
                                // Over the page, so one dragged down into the
                                // bottom slot rests on its upper edge.
                                top: math.min(
                                    g.at.dy + 14, _dragArea().height - 44),
                                child: IgnorePointer(
                                    child: DockDragGhost(
                                        label: g.kind.label(L.of(context)))),
                              ),
                      ),
                      ]),
                    ),
                    if (placed.bottom != null) placed.bottom!,
                    _StatusBar(app: app),
                  ],
                );
                }),
              ),
            ],
          ),
            AlertPopup(app: app, regionFocus: _alertRegion),
            ImportProgressCard(app: app),
          ]),
          )),
        );
      },
    );
  }
}

extension _PhoneShell on _AppShellState {
  /// **The phone: the page gets the screen.** A slim top bar, the page, and the
  /// tools at the bottom where the thumb is; the navigator is a drawer, and
  /// every panel is a sheet along the bottom. Everything sits inside the
  /// safe area, so nothing is under the status bar, the notch or the gesture bar.
  Widget _phoneShell(BuildContext context, TreeNode? page) {
    final w = MediaQuery.sizeOf(context).width;
    // Every panel is a sheet here: there is no room beside the page.
    final placed = _dockedPanels(page, room: w, forceSheet: true);
    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        width: w * 0.88 < 336 ? w * 0.88 : 336,
        child: PhoneNavigator(
            app: app, onPicked: () => _scaffoldKey.currentState?.closeDrawer()),
      ),
      body: SafeArea(
        child: Listener(
          onPointerDown: (_) => _ring.value = null,
          child: Stack(children: [
            Column(children: [
              PhoneTopBar(
                  app: app,
                  onMenu: () => _scaffoldKey.currentState?.openDrawer()),
              if (app.findOpen) _FindBar(app: app),
              UnfinishedImportBar(app: app),
              ReadOnlyBar(app: app),
              Expanded(
                child: Stack(children: [
                  Positioned.fill(
                    child: app.pageLoading
                        ? const OpeningMark()
                        : page == null
                        ? _EmptyState(app: app)
                        : app.isLocked(page.id)
                            ? _LockedPage(app: app, page: page)
                            : _readOnlyHere
                            ? ReadOnlyPage(app: app)
                            : _canvasKeys(PageCanvas(
                                key: ValueKey(app.pageId), state: app)),
                  ),
                ]),
              ),
              if (placed.bottom != null) placed.bottom!,
              _regionWrap(_Region.toolbar, CommandBar(app: app)),
            ]),
            AlertPopup(app: app, regionFocus: _alertRegion),
            ImportProgressCard(app: app),
          ]),
        ),
      ),
    );
  }
}

/// Find-on-page bar (TEXT-7): live matches, next/prev cycles & centers.
class _FindBar extends StatefulWidget {
  const _FindBar({required this.app});
  final AppState app;

  @override
  State<_FindBar> createState() => _FindBarState();
}

class _FindBarState extends State<_FindBar> {
  AppState get app => widget.app;

  /// Replace is opt-in: a permanently visible replace field doubles the height
  /// of the bar for a job most searches don't want.
  bool _showReplace = false;
  final _replaceCtl = TextEditingController();

  @override
  void dispose() {
    _replaceCtl.dispose();
    super.dispose();
  }

  void _replace({required bool all}) {
    final n = app.replaceAll(app.findQuery, _replaceCtl.text,
        onlyCurrent: !all);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showToast(SnackBar(
        content: Text(n == 0
            ? L.of(context).shellNothingReplaced
            : L.of(context).shellReplaced(n))));
  }

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      _findRow(context),
      if (_showReplace) _replaceRow(context),
    ]);
  }

  Widget _replaceRow(BuildContext context) => Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border:
              Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Row(children: [
          const SizedBox(width: 24),
          Expanded(
            child: TextField(
              controller: _replaceCtl,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: L.of(context).shellReplaceWith,
              ),
              style: OnoteType.ui,
              onSubmitted: (_) => _replace(all: false),
            ),
          ),
          TextButton(
            onPressed: app.findMatches.isEmpty ? null : () => _replace(all: false),
            child: Text(L.of(context).shellReplace, style: OnoteType.small),
          ),
          TextButton(
            onPressed: app.findMatches.isEmpty ? null : () => _replace(all: true),
            child: Text(L.of(context).shellReplaceAll, style: OnoteType.small),
          ),
        ]),
      );

  Widget _findRow(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border:
            Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, size: OnoteIcon.sm),
          const SizedBox(width: 8),
          Expanded(
            // Enter and Shift+Enter walk the matches — forward and back, the
            // convention every browser and editor already uses.
            //
            // Shortcuts, NOT `onSubmitted`, and that is a fix rather than a
            // style choice. A single-line field's Enter arrives as
            // `TextInputAction.done`, and `EditableText._finalizeEditing`
            // UNFOCUSES the field for it — so Enter jumped to match 2 and
            // then killed its own field, and a second Enter did nothing at
            // all. Catching the key here means the field keeps focus, Enter
            // keeps cycling, and you can still edit the query afterwards.
            // `onSubmitted` also cannot tell Enter from Shift+Enter.
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter): () =>
                    app.findNext(1),
                const SingleActivator(LogicalKeyboardKey.numpadEnter): () =>
                    app.findNext(1),
                const SingleActivator(LogicalKeyboardKey.enter, shift: true):
                    () => app.findNext(-1),
              },
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: L.of(context).barFindOnPage,
                ),
                style: OnoteType.ui,
                onChanged: app.setFindQuery,
              ),
            ),
          ),
          Text(
            app.findMatches.isEmpty
                ? (app.findQuery.isEmpty ? '' : L.of(context).shellNoMatches)
                : '${app.findIndex + 1} of ${app.findMatches.length}',
            style: OnoteType.small.quiet(context),
          ),
          // The two buttons that had no tooltip at all: the chord is the
          // faster route and the button is where anyone would look for it.
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_up, size: OnoteIcon.md),
            visualDensity: VisualDensity.compact,
            tooltip: L.of(context).shellPreviousMatch(
                keysIn(L.of(context), 'Shift+Enter')), // stays-english: key name, swapped by keysIn
            onPressed: app.findMatches.isEmpty ? null : () => app.findNext(-1),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down, size: OnoteIcon.md),
            visualDensity: VisualDensity.compact,
            tooltip: L.of(context).shellNextMatch(
                keysIn(L.of(context), 'Enter')), // stays-english: key name, swapped by keysIn
            onPressed: app.findMatches.isEmpty ? null : () => app.findNext(1),
          ),
          IconButton(
            icon: Icon(
                _showReplace ? Icons.find_replace : Icons.find_replace_outlined,
                size: OnoteIcon.md),
            visualDensity: VisualDensity.compact,
            isSelected: _showReplace,
            tooltip: L.of(context).shellReplace,
            onPressed: () => setState(() => _showReplace = !_showReplace),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: OnoteIcon.sm),
            visualDensity: VisualDensity.compact,
            tooltip: L.of(context).shellCloseEsc(
                keysIn(L.of(context), 'Esc')), // stays-english: key name, swapped by keysIn
            onPressed: app.toggleFind,
          ),
        ],
      ),
    );
  }
}

/// Slim breadcrumb — the editable TITLE lives in the page itself.
class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.app, required this.page});
  final AppState app;
  final TreeNode page;

  @override
  Widget build(BuildContext context) {
    final section = app.node(page.parentId ?? '');
    final notebook =
        app.notebooks.firstWhere((n) => n.id == app.notebookId);
    final crumbStyle =
        OnoteType.small.quiet(context);
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border:
            Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          Text(notebook.title, style: crumbStyle),
          if (section != null) ...[
            Text('  ›  ', style: crumbStyle),
            Text(section.title, style: crumbStyle),
          ],
        ],
      ),
    );
  }
}

/// Right-side links panel: incoming backlinks + outgoing links (TEXT-8).
/// Find tags (TEXT-5): every tagged line in the notebook, grouped by tag.
///
/// This is half the value of tags in OneNote — marking a line is only useful
/// if you can later ask "what did I mark?". Scanning page mirrors rather than
/// maintaining an index, for the same reason as notebook-wide search: one
/// source of truth beats an index that can silently drift.
class _TagsPanel extends StatelessWidget {
  const _TagsPanel({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final all = app.allTags();
    final byKind = <TagKind, List<TaggedLine>>{};
    for (final e in all) {
      byKind.putIfAbsent(e.tag.kind, () => []).add(e);
    }
    return SidePanel(
      title: SidePanelKind.tags.label(L.of(context)),
      icon: Icons.label_outline,
      actions: _overviewSwitch(app, L.of(context)),
      onClose: app.closePanel,
      child: all.isEmpty
          ? PanelEmpty(
              headline: L.of(context).shellNoTags,
              body: L.of(context).shellTagsHint,
              actions: [
                PanelAction(
                    icon: Icons.label_outline,
                    label: L.of(context).barTagLine,
                    onTap: () => app.toggleTagOnSelection(TagKind.todo)),
              ],
            )
          : LayoutBuilder(builder: (context, box) {
              Widget group(TagKind kind) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
                          child: Row(children: [
                            Icon(kind.icon, size: OnoteIcon.sm, color: kind.color),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                  L.of(context).shellTagGroup(
                                      kind.label(L.of(context)),
                                      byKind[kind]!.length),
                                  overflow: TextOverflow.ellipsis,
                                  style: OnoteType.caption.copyWith(
                                      fontWeight: FontWeight.w600)),
                            ),
                          ]),
                        ),
                        for (final e in byKind[kind]!)
                          InkWell(
                            mouseCursor: WidgetStateMouseCursor.clickable,
                            onTap: () => app.selectPage(e.pageId),
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(30, 3, 12, 3),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      e.text.isEmpty ? '(empty line)' : e.text,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: OnoteType.small.copyWith(
                                          decoration: (e.tag.checked ?? false)
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: (e.tag.checked ?? false)
                                              ? context.surfaces.textSecondary
                                              : null)),
                                  Text(e.pageTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: OnoteType.caption.quiet(context)),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
              // Along the bottom each tag is a column of its own.
              if (byKind.length > 1 && box.maxWidth / byKind.length >= 220) {
                return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final kind in byKind.keys) ...[
                        if (kind != byKind.keys.first)
                          VerticalDivider(
                              width: 1, color: context.surfaces.border),
                        Expanded(
                            child: ListView(
                                padding: const EdgeInsets.only(bottom: 8),
                                children: [group(kind)])),
                      ],
                    ]);
              }
              return ListView(
                padding: const EdgeInsets.only(bottom: 8),
                children: [for (final kind in byKind.keys) group(kind)],
              );
            }),
    );
  }
}

/// **The three views of this page, in the panel's own header.**
///
/// The owner: *"I think we can probably combine page tags, outline, and linked
/// to/from into a single button up there to reduce clutter. Some sort of page
/// overview thing."*
///
/// One toolbar button opens the last of the three you looked at, and this is
/// how you get to the other two. In the header's ACTIONS rather than as a
/// segmented strip below it: the panel already has one row of chrome and a
/// second would eat the height the content is short of, and three small icons
/// beside a title is the same shape every other panel's actions already take.
List<Widget> _overviewSwitch(AppState app, L l) => [
      for (final kind in AppState.pageOverviewKinds)
        IconButton(
          icon: Icon(_overviewIcon(kind), size: OnoteIcon.md),
          tooltip: kind.label(l),
          isSelected: app.isPanelOpen(kind),
          visualDensity: VisualDensity.compact,
          onPressed: () => app.showPageOverviewAs(kind),
        ),
    ];

IconData _overviewIcon(SidePanelKind kind) => switch (kind) {
      SidePanelKind.tags => Icons.label_outline,
      SidePanelKind.links => Icons.account_tree_outlined,
      _ => Icons.toc,
    };

/// Page outline (TEXT-10): the current page's headings, click to jump.
///
/// Deliberately derived from the Markdown rather than stored: a heading IS
/// `# text` in a text block, so an outline that could disagree with the page
/// would be a second source of truth for no gain.
class _TocPanel extends StatelessWidget {
  _TocPanel({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final items = app.pageOutline();
    return SidePanel(
      title: SidePanelKind.outline.label(L.of(context)),
      icon: Icons.toc,
      actions: _overviewSwitch(app, L.of(context)),
      onClose: app.closePanel,
      child: items.isEmpty
          ? PanelEmpty(
              headline: L.of(context).shellNoHeadings,
              body: L.of(context).shellHeadingsHint,
            )
          : LayoutBuilder(builder: (context, box) {
              Widget line(int i) {
                final it = items[i];
                return InkWell(
                  mouseCursor: WidgetStateMouseCursor.clickable,
                  onTap: () => app.jumpToBlock(it.blockId),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        12.0 + (it.level - 1) * 14.0, 5, 12, 5),
                    child: Text(
                      it.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: it.level == 1
                          ? OnoteType.uiStrong
                          : OnoteType.small,
                    ),
                  ),
                );
              }

              // Along the bottom the headings flow into columns, in order,
              // instead of one long list.
              final cols = math.min(4, (box.maxWidth / 240).floor());
              if (cols > 1 && items.length > cols) {
                final per = (items.length / cols).ceil();
                return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var c = 0; c * per < items.length; c++) ...[
                        if (c > 0)
                          VerticalDivider(
                              width: 1, color: context.surfaces.border),
                        Expanded(
                            child: ListView(
                                padding: const EdgeInsets.only(bottom: 8),
                                children: [
                              for (var i = c * per;
                                  i < math.min(items.length, (c + 1) * per);
                                  i++)
                                line(i)
                            ])),
                      ],
                    ]);
              }
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 8),
                itemCount: items.length,
                itemBuilder: (_, i) => line(i),
              );
            }),
    );
  }
}

class _LinksPanel extends StatelessWidget {
  const _LinksPanel({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final backlinks = app.backlinksForCurrent();
    final outgoing = app.outgoingLinksForCurrent();

    Widget section(String label, IconData icon, List<TreeNode> pages,
        String empty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                OnoteSpace.x5, OnoteSpace.x5, OnoteSpace.x5, OnoteSpace.x1),
            child: Row(children: [
              Icon(icon,
                  size: OnoteIcon.sm, color: context.surfaces.textSecondary),
              const SizedBox(width: OnoteSpace.x3),
              Expanded(
                child: Text(label.toUpperCase(),
                    style: OnoteType.overline
                        .copyWith(color: context.surfaces.textSecondary)),
              ),
              // A plain count, not a badge: a badge in a list header is
              // decoration, and this number is never actionable (§7e).
              Text('${pages.length}',
                  style: OnoteType.caption
                      .copyWith(color: context.surfaces.textSecondary)),
            ]),
          ),
          if (pages.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Text(empty,
                  style: OnoteType.small.quiet(context)),
            )
          else
            for (final p in pages)
              InkWell(
                mouseCursor: WidgetStateMouseCursor.clickable,
                onTap: () => app.selectPage(p.id),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(children: [
                    Icon(Icons.description_outlined,
                        size: OnoteIcon.sm, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(p.title,
                            overflow: TextOverflow.ellipsis,
                            style: OnoteType.ui)),
                  ]),
                ),
              ),
        ],
      );
    }

    return SidePanel(
      title: SidePanelKind.links.label(L.of(context)),
      icon: Icons.account_tree_outlined,
      actions: _overviewSwitch(app, L.of(context)),
      onClose: app.closePanel,
      child: LayoutBuilder(builder: (context, box) {
        final from = section(L.of(context).shellLinkedFrom, Icons.call_received,
            backlinks, L.of(context).shellNoBacklinks);
        final to = section(L.of(context).shellLinksTo, Icons.call_made,
            outgoing, L.of(context).shellNoLinks);
        // Along the bottom the two lists sit side by side.
        if (box.maxWidth >= 520) {
          return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: ListView(children: [from])),
            VerticalDivider(width: 1, color: context.surfaces.border),
            Expanded(child: ListView(children: [to])),
          ]);
        }
        return ListView(children: [
          from,
          const SizedBox(height: OnoteSpace.x4),
          to,
        ]);
      }),
    );
  }
}

/// One line naming the loaded core's build, for the engine tooltip.
String _coreBuildLine() {
  final id = OnoteCore.instance?.buildId;
  if (id == null) {
    // stays-english: technical detail about the engine (wording sheet 10, Q2)
    return 'This library predates the build stamp — it is an OLD core. '
        'Rebuild it (flutter build, or sync-core.bat on Windows) before '
        'trusting any importer or repair behaviour.';
  }
  final t = id.built.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  // The path matters as much as the timestamp: the loader picks the NEWEST of
  // several candidates, so "which file won" is half of any stale-library
  // question.
  final from = OnoteCore.loadedFrom;
  // stays-english: technical detail about the engine (wording sheet 10, Q2)
  return 'Core built ${t.year}-${two(t.month)}-${two(t.day)} '
      '${two(t.hour)}:${two(t.minute)} from ${id.commit}.'
      '${from == null ? '' : '\nLoaded: $from'}';
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final saved = !app.hasUnsavedChanges;
    final rust = app.engineLabel.startsWith('Rust');
    final hash = app.pageContentHash;
    // A failed save must never read as "Saved" — it stays dirty and says so.
    //
    // The chip carries the SHORT form and the tooltip the whole sentence;
    // neither is allowed to contain the exception, which is what
    // `'${app.saveError}'` used to put on the status bar. Clicking opens the
    // dialog that keeps the technical half behind an Advanced fold.
    final problem = app.saveError;
    final failed = problem != null;
    return Container(
      height: 24,
      // Tighter at the trailing edge than the leading one, on purpose. The
      // left-hand cluster is a run of icon-and-label pairs whose glyphs need
      // breathing room from the frame; the right-hand end is the shortcut
      // cheat-sheet, which is a single line of text and reads as *detached*
      // when it floats 12px in from the window edge — the "the UI doesn't
      // reach the sides" complaint. 6px is the optical match.
      padding: const EdgeInsets.only(left: OnoteSpace.x5, right: OnoteSpace.x3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          // **The browser demo says one thing here and nothing anywhere
          // else.** The save indicator below is true and reassuring on a
          // desktop and a lie in a tab, where the whole workspace is in RAM
          // and a refresh is a new machine. So it is replaced rather than
          // added to: resident, not dismissible (a banner you can close is a
          // banner somebody closes and then loses work to), no modal on
          // entry, and no second copy in the sidebar. See v1.0.2 §16.
          if (inWebViewer)
            // The banner above the page already says it is read-only.
            const SizedBox.shrink()
          else if (!workspaceIsOnDisk)
            const _DemoNotice()
          else
          // The words are already on the bar, so a bubble repeating them is
          // clutter; it appears only for a failed save, where the sentence is
          // longer than the chip can say.
          _TipIf(
            message: failed
                ? L.of(context).shellSaveProblemTip(problem.message)
                : null,
            child: MouseRegion(
              cursor: failed ? SystemMouseCursors.click : MouseCursor.defer,
              child: GestureDetector(
                onTap:
                    failed ? () => showSaveProblemDialog(context, problem) : null,
                child: Row(children: [
                  Icon(
                      failed
                          ? Icons.error_outline
                          : saved
                              ? Icons.check_circle_outline
                              : Icons.sync,
                      size: OnoteIcon.sm,
                      color: failed
                          ? context.surfaces.danger
                          : saved
                              ? context.surfaces.success
                              : context.surfaces.textSecondary),
                  const SizedBox(width: 5),
                  Text(
                      failed
                          ? problem.shortIn(L.of(context))
                          : saved
                              ? L.of(context).shellChangesSaved
                              : L.of(context).shellSaving,
                      style: OnoteType.caption.copyWith(
                              color: failed
                                  ? context.surfaces.danger
                                  : context.surfaces.textSecondary)),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Sync (ADR-0006). Shown only once a second device has touched this
          // notebook — until then there is nothing to say, and a permanent
          // "1 device" chip would be noise.
          if (app.notebookId != null) _SyncChip(app: app),
          // Two devices left a box with two versions that cannot be put
          // together (conflict copies, 3 December): the person chooses. The
          // save chip's shape, in the warning colour, until nothing is left.
          if (app.versionChoices.isNotEmpty) ...[
            const SizedBox(width: 10),
            Semantics(
              button: true,
              child: ClickCursor(
                child: GestureDetector(
                  onTap: () => showTwoVersionsDialog(context, app),
                  child: Row(children: [
                    Icon(Icons.call_split,
                        size: OnoteIcon.sm, color: context.surfaces.warning),
                    const SizedBox(width: 5),
                    Text(L.of(context).twoVersionsStatus,
                        style: OnoteType.caption.copyWith(
                                color: context.surfaces.warning)),
                  ]),
                ),
              ),
            ),
          ],
          // A box deleted on another device while it was being typed in
          // here, kept: said while the person is still in it.
          if (app.keptDeletedBoxId != null) ...[
            const SizedBox(width: 10),
            Text(L.of(context).keptDeletedBox,
                style: OnoteType.caption.quiet(context)),
          ],
          // Background housekeeping, when there is any. Nothing to click and
          // nothing to decide — it says what is happening and goes away.
          // "Without requiring direct input" is not the same as "in secret":
          // a notebook that quietly rewrites itself is alarming if you notice.
          if (app.housekeepingNote != null) ...[
            const SizedBox(width: 10),
            Text(app.housekeepingNote!,
                style: OnoteType.caption.quiet(context)),
          ],
          Expanded(
            child: LayoutBuilder(builder: (context, room) {
              // The chip takes what it needs up to a limit and gives way after
              // that; with next to no room it is left out rather than cut.
              final chipMax = (room.maxWidth - 10).clamp(0.0, 80.0);
              // The row of shortcut hints ("V select · T text …") used to fill
              // this space. It was plain text, not something to press, and
              // the keyboard map (F1) lists the same keys, so it is gone.
              // How much is written, at the far right of the bar (owner, 25
              // Nov: it swapped places with the spell-check pill).
              // It takes the room there is and shortens rather than spill.
              //
              // Pushed right by the row's alignment, NOT by a Spacer: a Spacer
              // beside a Flexible splits the row between them 1:1, so the
              // count got the right half only and stopped short of the edge
              // by whatever of that half it did not need. See style guide §2
              // ("Pinning to an edge").
              return Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              // Active compute engine (§ADR-0002): green when the Rust core is
              // linked, with the live page content-hash it computed on save.
              //
              // DEBUG BUILDS ONLY. The stale-library trap this chip exists for
              // is a developer problem; a person reading "Rust · a3f9c210"
              // learns nothing except that the app is talking to itself. It
              // is the first thing to give way when the bar is short.
              if (kDebugMode && room.maxWidth >= 160)
                Flexible(
                  child: Tooltip(
                    // The build stamp is here because the stale-library trap
                    // keeps costing real time: the app loads a compiled
                    // artefact, so being on the right branch says nothing
                    // about what is actually running. "I pulled and it still
                    // does the old thing" is answered by reading this line.
                    message: rust
                        // stays-english: technical detail about the engine (wording sheet 10, Q2)
                        ? "The Rust core (onote-core) is linked and computing this page's content hash on save.\n${_coreBuildLine()}"
                        // stays-english: technical detail about the engine (wording sheet 10, Q2)
                        : 'Running the pure-Dart engine. Build the onote-core library to link the Rust core.',
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.memory,
                          size: OnoteIcon.sm,
                          color: rust
                              ? context.surfaces.success
                              : context.surfaces.textSecondary),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          rust && hash != null && hash.length >= 8
                              ? '${app.engineLabel} · ${hash.substring(0, 8)}'
                              : app.engineLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OnoteType.caption.copyWith(
                                  color: rust
                                      ? context.surfaces.success
                                      : context.surfaces.textSecondary),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ]),
                  ),
                ),
              if (chipMax >= 56)
                Flexible(child: WordCount(app: app, compact: true)),
            ]);
            }),
          ),
        ],
      ),
    );
  }
}

/// A tooltip only when there is something to say; otherwise just the child.
class _TipIf extends StatelessWidget {
  const _TipIf({required this.message, required this.child});
  final String? message;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      message == null ? child : Tooltip(message: message!, child: child);
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    // A notebook still being read in has no page yet: say so, rather than
    // offering to create the first page of a notebook that has hundreds.
    if (app.openingNotebook) return const OpeningMark();
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_stories_outlined,
              size: OnoteIcon.xl, color: context.surfaces.textSecondary),
          const SizedBox(height: 12),
          Text(L.of(context).shellEmptyTitle, style: OnoteType.headline),
          const SizedBox(height: 6),
          Text(
            L.of(context).shellEmptyBody,
            textAlign: TextAlign.center,
            style: OnoteType.ui.quiet(context),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.note_add_outlined, size: OnoteIcon.md),
            label: Text(L.of(context).shellCreateFirstPage),
            onPressed: () => app.addPage(),
          ),
        ],
      ),
    );
  }
}

/// Sync state in the status bar.
///
/// Driven by [SyncStatus] — where the notebook LIVES — rather than by how many
/// devices have written logs. The old chip used the device count as a proxy,
/// so a notebook correctly placed in Google Drive still read "Not synced yet"
/// until a second machine appeared: the app disagreeing with what the user had
/// just successfully done.
class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.app});
  final AppState app;

  /// A server notebook names its organisation, in the sync dot's colour
  /// (style guide §7j). Sending is live, so there is no "check now".
  Widget _serverChip(BuildContext context, String nb) {
    final l = L.of(context);
    final color = switch (syncStateOf(app, nb)) {
      SyncState.serverTrouble => context.surfaces.warning,
      SyncState.synced => context.surfaces.success,
      _ => context.surfaces.textSecondary,
    };
    return Tooltip(
      message: serverTooltip(app, nb, l),
      child: Semantics(
        button: true,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: () =>
              showNotebookManager(context, app, focusId: app.notebookId),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.dns_outlined, size: OnoteIcon.sm, color: color),
              const SizedBox(width: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(app.serverOrgName(nb) ?? l.serverHeading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.caption.copyWith(color: color)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nb = app.notebookId!;
    if (app.isServerNotebook(nb)) return _serverChip(context, nb);
    final s = app.syncStatus(nb);
    final scheme = Theme.of(context).colorScheme;
    // Green once it is actually somewhere that syncs; grey when it is only on
    // this machine. The colour is the whole at-a-glance answer.
    final color = s.isSynced ? context.surfaces.success : context.surfaces.textSecondary;

    final l = L.of(context);
    // The chip names the place; the bubble says the rest.
    return Tooltip(
      message: syncChipTooltip(s, l),
      child: Semantics(
      button: true,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        onTap: () => showNotebookManager(context, app, focusId: app.notebookId),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(s.icon, size: OnoteIcon.sm, color: color),
            const SizedBox(width: 5),
            // A folder's name is the person's own and can be any length.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(s.label(l),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OnoteType.caption.copyWith(color: color)),
            ),
            // "Check now". Offered whenever this notebook is synced at all,
            // not only once a second device has appeared: a git-synced
            // notebook had no manual pull anywhere in the app, and the moment
            // someone most wants one is right after setting a second machine
            // up — which is precisely when the device count is still 1.
            if (s.isSynced) ...[
              const SizedBox(width: 6),
              Tooltip(
                message: l.syncCheckDriveNow,
                child: InkWell(
                mouseCursor: WidgetStateMouseCursor.clickable,
                onTap: app.gitBusy
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final l = L.of(context);
                        // Through git when git is what syncs this notebook:
                        // `syncPull` only reads what is already on disk, so on
                        // its own it would report "already up to date" without
                        // ever having asked the remote.
                        final n = s.gitRemote != null
                            ? await app.syncGitNow()
                            : await app.syncPull(nb);
                        messenger.showToast(SnackBar(
                            content: Text(n == 0
                                ? l.shellAlreadyUpToDate
                                : l.shellPulled(n))));
                      },
                child: Icon(Icons.refresh, size: OnoteIcon.sm, color: scheme.primary),
              )),
            ],
          ]),
        ),
      ),
    ));
  }

// The chip's tooltip lives in `sync_dot.dart` as `syncChipTooltip`. It was a
// private method on this private widget, which is why nothing could reach it
// — and it was the `folder!` that survived two rounds of fixing the same bug
// elsewhere and took the status bar down on the first frame.
}

/// What stands in for a locked page's content.
///
/// What the lock is not is said once, in the dialog that sets it (owner,
/// 26 Nov: not repeated here or after locking; ADR-0008).
class _LockedPage extends StatelessWidget {
  const _LockedPage({required this.app, required this.page});

  final AppState app;
  final TreeNode page;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final root = app.governingNode(page.id);
    final rootTitle =
        app.nodes.where((n) => n.id == root).firstOrNull?.title ?? page.title;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 40, color: scheme.primary),
            const SizedBox(height: 14),
            Text(L.of(context).protectLockedTitle(rootTitle),
                textAlign: TextAlign.center,
                style: OnoteType.headline),
            const SizedBox(height: 8),
            Text(
              L.of(context).protectReadHint,
              textAlign: TextAlign.center,
              style: OnoteType.ui.copyWith(height: 1.45),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              icon: const Icon(Icons.lock_open_outlined, size: OnoteIcon.md),
              label: Text(L.of(context).shellUnlock),
              onPressed: () => promptUnlock(context, app, page.id),
            ),
          ],
        ),
      ),
    );
  }
}

/// The window's big areas, in the order F6 walks them — which is the order
/// they are read on screen: left, top, middle, right.
enum _Region { sidebar, toolbar, page, panel, alerts }

/// One of the text-editing intents the shell takes over inside a box — see
/// `_AppShellState._blockTextActions`.
///
/// [enabled] must stay true for every field whose default the shell still
/// wants to run: a mapped override that reports itself disabled does NOT
/// fall back to the field's own action, it suppresses it (Flutter resolves
/// an overridable action's enabled state to the override's). Pass the
/// keystroke on from [run] instead — it returns false to hand the intent to
/// the field's default via `callingAction`, which is how a Ctrl+V that is
/// not a box paste still reaches the field's.
class _BlockTextAction<T extends Intent> extends Action<T> {
  _BlockTextAction(this.enabled, this.run);

  final bool Function() enabled;
  final bool Function(T intent) run;

  @override
  bool get isActionEnabled => enabled();

  @override
  bool consumesKey(T intent) => enabled();

  @override
  Object? invoke(T intent) {
    if (!run(intent)) callingAction?.invoke(intent);
    return null;
  }
}

/// An action that exists only while the canvas node itself is focused —
/// the moment focus moves into any editor (or anywhere else), it reports
/// disabled and the keystroke bubbles on to whoever actually owns it.
class _CanvasAction<T extends Intent> extends CallbackAction<T> {
  _CanvasAction(this.node, OnInvokeCallback<T> onInvoke)
      : super(onInvoke: onInvoke);
  final FocusNode node;

  @override
  bool isEnabled(T intent) => node.hasPrimaryFocus;
}

/// Canvas traversal intents (v0.16 phase 2). Private to the shell: the
/// canvas is the only surface that binds them, and the keyboard map is
/// where their meaning is documented.
class _TraverseIntent extends Intent {
  const _TraverseIntent(this.dir);
  final int dir;
}

class _SpatialIntent extends Intent {
  const _SpatialIntent(this.dx, this.dy);
  final int dx;
  final int dy;
}

class _EditIntent extends Intent {
  const _EditIntent();
}

class _AddIntent extends Intent {
  const _AddIntent(this.way);
  final FlowSide way;
}

class _LookIntent extends Intent {
  const _LookIntent(this.way);
  final FlowSide way;
}

class _TakeBackIntent extends Intent {
  const _TakeBackIntent();
}

class _JoinIntent extends Intent {
  const _JoinIntent();
}

/// An action there only while [on] says so, which can be from inside the words
/// of a shape. Otherwise the key goes on to whatever is being written in.
class _DrawAction<T extends Intent> extends CallbackAction<T> {
  _DrawAction(this.on, void Function(T) run)
      : super(onInvoke: (i) {
          run(i);
          return null;
        });
  final bool Function() on;

  @override
  bool isEnabled(T intent) => on();
}

class _NudgeIntent extends Intent {
  const _NudgeIntent(this.dx, this.dy, {required this.fine});
  final int dx;
  final int dy;
  final bool fine;
}

/// The demo's one line, in the slot the save indicator usually occupies.
///
/// Asked for with a constraint — *"keeping the principle 'less is more' when
/// it comes to words in instructions, dont overload users"* — so it is six
/// words, said once, and nothing repeats it anywhere else in the app. No
/// explanation of why, because the only thing a visitor needs to act on is
/// that their typing will not survive the tab.
class _DemoNotice extends StatelessWidget {
  const _DemoNotice();

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.info_outline,
              size: OnoteIcon.sm, color: context.surfaces.textSecondary),
          const SizedBox(width: 5),
          Text(
            L.of(context).shellDemoNothingSaved,
            style: OnoteType.caption.quiet(context),
          ),
        ],
      );
}

/// A docked panel's name, following the pointer while it is dragged.
class DockDragGhost extends StatelessWidget {
  const DockDragGhost({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Material(
      color: s.raised,
      elevation: 4,
      borderRadius: OnoteRadius.lgAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: OnoteSpace.x4, vertical: OnoteSpace.x2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.open_with, size: OnoteIcon.sm, color: s.textSecondary),
          const SizedBox(width: OnoteSpace.x2),
          Text(label,
              style: OnoteType.uiStrong.copyWith(color: s.textPrimary)),
        ]),
      ),
    );
  }
}
