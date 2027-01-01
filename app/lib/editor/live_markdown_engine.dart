/// The text editor behind `OnoteTextEditor` (ADR-0004): one ordinary Flutter
/// text field that shows Markdown as it will read, as it is typed.
///
/// [LiveMarkdownEngine] owns the field, its focus and its keys, and the small
/// editors that open inside a sentence, such as an equation. How each marker is
/// drawn is `live_markdown_controller.dart`'s job; the Markdown grammar itself is
/// in `markdown/md_syntax.dart`.
library;

import 'dart:async';

import '../ui/diagram_from.dart';
import 'case_toggle.dart' show changeCase;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import 'package:flutter/services.dart';

import '../markdown/md_render.dart';
import '../markdown/md_syntax.dart';
import '../core/focus_claim.dart';
import '../core/ids.dart';
import '../update/app_update.dart' show kAppVersion;
import '../model/flowchart.dart';
import '../model/inline_atom.dart';
import '../model/models.dart';
import '../model/tags.dart';
import '../core/onote_text.dart' show OnoteText, TextFinding;
import '../spell/autocorrect_table.dart';
import '../spell/spell_checker.dart';
import '../spell/writing_review.dart' show ReviewCategory;
import '../spell/writing_checker.dart';
import '../sync/op.dart' show mapThroughSplice, spliceBetween;
import '../state/app_state.dart';
import '../theme/section_palette.dart' show sectionColorIn;
import '../state/hint_ledger.dart';
import '../theme/tokens.dart';
import '../math/equation_editor.dart';
import '../math/evaluate.dart';
import '../math/math_editor.dart';
import '../math/math_field.dart';
import '../canvas/portal_view.dart';
import 'auto_writing.dart';
import 'block_atom_host.dart';
import 'emphasis_guard.dart';
import 'fix_notice.dart';
import 'inline_atom_view.dart' show InlineAtomHost;
import 'inline_math_editor.dart';
import 'list_editing.dart';
import 'picture_move.dart';
import 'math_paste_formatter.dart';
import 'live_markdown_controller.dart';
import 'onote_text_editor.dart';
import 'unicode_input.dart';
import '../ui/context_menus.dart';
import '../ui/hint_toast.dart';
import '../ui/link_dialog.dart';
import '../ui/protect_dialog.dart' show confirmWindowOnto;
import '../ui/save_picture.dart';
import '../ui/page_list.dart';

/// The engine we own: a [TextField] driven by [LiveMarkdownController] for the
/// live container, [MarkdownView] for the read-only ones.
///
/// This is the ADR-0004 incumbent. It already satisfies the spike's demo scope
/// (see `docs/adr/ADR-0004-editor-engine.md` for the decision and the evidence),
/// and it is a few hundred lines we control end-to-end rather than a dev-channel
/// dependency. It sits behind [OnoteTextEditor] all the same, so replacing it
/// stays a one-line swap.
class LiveMarkdownEngine extends OnoteTextEditor {
  const LiveMarkdownEngine();

  @override
  String get id => 'live-markdown';

  @override
  Widget buildReadOnly(BuildContext context, TextSurface s) {
    final app = s.app;
    final block = s.block;
    return Padding(
      padding: s.align == TextAlign.start
          ? s.inset
          : s.inset + kCentredInset,
      child: MarkdownView(
        text: deserialize(block.content),
        baseStyle: s.baseStyle,
        align: s.align,
        // The word Review writing is on, lit up in the page.
        mark: app.reviewMarkFor(block.id),
        // What was added after a hand-in, when a lead is looking at the page as it was handed in.
        noted: app.notedRangesFor(app.pageId, block.id),
        notedColor: Theme.of(context).colorScheme.primary.withValues(alpha: .28),
        late: lateRangesFor(app.pageId, block.id),
        lateColor: lateRangesFor(app.pageId, block.id).isEmpty
            ? null
            : sectionColorIn(context, 'brass'),
        onWikiLink: (label, id) => app.openWikiLink(label, id),
        // In-flow images (Data Model §5.1): resolve sha256: refs from the
        // notebook's content-addressed blob store.
        imageResolver: (src) {
          final nb = app.notebookId;
          if (nb == null || !src.startsWith('sha256:')) return null;
          return app.blob(src);
        },
        // **A graph and its equation light up together**, in a sentence just
        // as in a box of its own. On the READ path because clicking a graph
        // clears the selection, so the paragraph an equation lives in is
        // never the one being edited at the moment its graph is picked out —
        // which made "it works both ways" true only for maths blocks.
        mathLinkTint: (latex) => app.inlineGraphTint(block.id, latex),
        // A picture in a sentence answers its own right-click, because the
        // block's menu cannot: the block is a paragraph, and `pictureIn`
        // rightly says a paragraph holds no picture.
        onPictureMenu: (src, at) =>
            unawaited(showPictureMenu(context, app, src, at)),
        // **A table is a table before you click on it.**
        //
        // The read view mounts the same widget the editing session does, so
        // nothing about a table changes shape when the caret arrives. It is
        // not editable here — that needs the session — but a click in a cell
        // opens the box AND says which cell, so one click still lands the
        // caret where the pointer is.
        atomHost: blockAtomHost(app, block.id,
            editable: false,
            onOpen: (id, row, col) {
              app.pendingAtomCell =
                  (blockId: block.id, atomId: id, row: row, col: col);
              app.select(block.id, edit: true);
            }),
        // Tag markers (TEXT-5) hang in the line's gutter.
        tagsByLine: NoteTag.byLine(block.content),
        onToggleTag: (line, checked) =>
            app.setTagChecked(block.id, line, checked),
        onToggleCheckbox: (newText) {
          app.pushUndo();
          serialize(block.content, newText);
          app.updateBlock(block);
        },
      ),
    );
  }

  @override
  OnoteEditSession openSession({
    required Block block,
    required AppState app,
    required ValueChanged<String> onChanged,
    String? text,
    bool part = false,
    VoidCallback? beforeChange,
    InlineAtomHost Function(
            {required void Function(bool holding) onKeyboard,
            required void Function(String id) onExit})?
        partObjects,
  }) {
    final session = _LiveMarkdownSession(
      app: app,
      blockId: block.id,
      part: part,
      controller: LiveMarkdownController(
          text: text ?? deserialize(block.content), dark: false)
        // The same resolver the read view gets, so an in-flow image is a
        // picture in both — see the note in live_markdown_controller.dart on
        // how it stays there without desyncing a single caret offset.
        ..imageResolver = (src) {
          if (app.notebookId == null || !src.startsWith('sha256:')) return null;
          return app.blob(src);
        },
      // **The payloads follow the text.** Deleting a table's reference drops
      // its payload; pasting one back brings the payload with it. Both are
      // one call, made before the text is saved, so what is written is always
      // a block whose references and payloads agree.
      onChanged: (text) {
        // Never for a part: the block's objects belong to the block's own
        // text, which this is not (see [OnoteTextEditor.openSession]).
        if (!part) {
          beforeChange?.call();
          reconcileBlockAtoms(app, block.id, text);
        }
        onChanged(text);
      },
    );
    if (part) {
      if (partObjects != null) {
        session.controller.atomHost = partObjects(
            onKeyboard: session._atomTookKeyboard,
            onExit: session._leaveAtom);
      }
      return session
        ..spellCheckEnabled = app.spellCheckEnabled
        ..scheduleInitialSpellCheck();
    }
    session.controller.atomHost = blockAtomHost(
      app,
      block.id,
      editable: true,
      onKeyboard: session._atomTookKeyboard,
      onExit: session._leaveAtom,
      onNeedWidth: (total) {
        final avail = session.controller.layoutWidth;
        if (avail == null) return;
        final extra = total + 16 - avail;
        if (extra > 0) session.requestExtraWidth?.call(extra);
      },
    );
    return session
      ..spellCheckEnabled = app.spellCheckEnabled
      // Check once on open so existing text is marked without an edit.
      ..scheduleInitialSpellCheck();
  }

  @override
  double measureIntrinsicWidth(String text, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text.isEmpty ? ' ' : text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: null,
    )..layout(maxWidth: double.infinity); // width = intrinsic longest line
    final w = tp.width;
    tp.dispose();
    return w;
  }
}

/// Wraps the next thing typed after a style chord (Ctrl+B and friends)
/// pressed with a collapsed caret and nothing to toggle off — see
/// [AppState.wrapSelection] and [AppState.pendingMarks].
///
/// It wraps the whole span from the queued spot to the caret rather than
/// whatever this one edit added, which is what makes it work with an IME:
/// a composed word is in the buffer for several keystrokes before it is
/// committed, and only the finished word should end up inside the markers.
/// Nothing is wrapped while composing is still in progress, because the
/// preview is about to be replaced by the next one.
///
/// One shot: once the wrap is made the queue clears, and what it leaves
/// behind is a real (now non-empty) run that the ordinary hidden-marker
/// machinery in [LiveMarkdownController] already extends on the next
/// keystroke — this never has to run twice for the same word. Anything that
/// says the queue no longer describes where the caret is — a deletion back
/// past the anchor, an edit before it — clears it and passes the edit
/// through untouched.
class _PendingStyleFormatter extends TextInputFormatter {
  _PendingStyleFormatter(this.app, this.blockId);
  final AppState app;
  final String blockId;

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final at = app.pendingMarkAt;
    if (at == null ||
        app.pendingMarks.isEmpty ||
        app.pendingMarkBlockId != blockId) {
      return newValue;
    }
    void cancel() => app.clearPendingMarks();

    final sel = newValue.selection;
    // The caret must still be at or past the queued spot, and everything
    // before that spot untouched. Backspacing back over it, or an edit
    // somewhere else entirely, means the queue is describing a place that no
    // longer exists.
    if (!sel.isValid ||
        !sel.isCollapsed ||
        sel.baseOffset < at ||
        at > newValue.text.length ||
        at > oldValue.text.length ||
        newValue.text.substring(0, at) != oldValue.text.substring(0, at)) {
      cancel();
      return newValue;
    }
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      // Mid-composition: hold the queue open and follow the caret, so the
      // "the caret left" rule does not fire on a word that is still arriving.
      app.pendingMarkCaret = sel.baseOffset;
      return newValue;
    }
    final end = sel.baseOffset;
    // Nothing typed yet at all (a forward delete at the caret, say): the
    // queue is still good, there is simply nothing to wrap.
    if (end == at) {
      app.pendingMarkCaret = end;
      return newValue;
    }
    final run = newValue.text.substring(at, end);
    // A space before the first real character keeps the queue and moves it
    // along: Ctrl+B, space, word should still bold the word.
    if (!run.contains('\n') && run.trim().isEmpty) {
      app.pendingMarkAt = end;
      app.pendingMarkCaret = end;
      return newValue;
    }
    final wrap = app.applyPendingMarks(run);
    cancel();
    if (wrap == null) return newValue;
    return TextEditingValue(
      text: newValue.text.replaceRange(at, end, wrap.text),
      selection: TextSelection.collapsed(offset: at + wrap.caret),
      composing: TextRange.empty,
    );
  }
}

/// **A field that contains fields does not let go when told it is done.**
///
/// A paragraph here is a `TextField` whose spans can hold more `TextField`s —
/// a table cell, an equation. Focus-wise a cell is this node's DESCENDANT, so
/// this node reports `hasFocus == true` for the whole time a cell has the
/// caret, and every framework path that means "this field has finished being
/// edited" spells itself `widget.focusNode.unfocus()`, on this node.
///
/// Unfocusing an ancestor takes the descendant with it. The caret leaves the
/// cell, passes the table's own focus scope, and parks on the route — so the
/// next keystroke lands in the sentence beside the table, or nowhere.
///
/// The one that does it in practice is accessibility, caught in the running
/// app by overriding this method and printing the stack:
///
/// ```text
/// #1  _TextFieldState.build.<anonymous>   (material/text_field.dart:1680)
/// #2  SemanticsAnnotationsMixin._performDidLoseAccessibilityFocus
/// #4  SemanticsOwner.performAction
/// #8  PlatformDispatcher._dispatchSemanticsAction
/// #16 PipelineOwner.flushSemantics
/// #18 RendererBinding.drawFrame
/// ```
///
/// `TextField` answers `didLoseAccessibilityFocus` with one line, and only on
/// macOS, Linux and Windows:
///
/// ```dart
/// handleDidLoseAccessibilityFocus = () { _effectiveFocusNode.unfocus(); };
/// ```
///
/// For a leaf field that is right. For this one it is not, and it is not a
/// malfunction either: accessibility focus moving from the paragraph into its
/// own cell is exactly what a screen reader does, and the bridge is correct
/// to report it. What is wrong is the inference that the FIELD is therefore
/// finished, when what it lost the caret to is part of itself.
///
/// Hence the condition, which is the same one [inlineChildFocused] reads and
/// means the same thing: `hasFocus` without `hasPrimaryFocus` on this node is
/// a descendant holding the keyboard. While that holds, this field is not the
/// one being finished with, whoever is asking — so the refusal is stated once
/// here rather than once per caller, and covers `connectionClosed` and the
/// desktop tap-outside action on the same grounds.
///
/// Guarded by a test that dispatches the real `SemanticsAction` through the
/// real `SemanticsOwner`, under an explicit Windows platform override —
/// without which `TextField` never wires the handler and the test passes on a
/// broken build.
class _ParagraphFocusNode extends FocusNode {
  _ParagraphFocusNode() : super(debugLabel: 'paragraph');

  @override
  void unfocus({UnfocusDisposition disposition = UnfocusDisposition.scope}) {
    if (hasFocus && !hasPrimaryFocus) return;
    super.unfocus(disposition: disposition);
  }
}

class _LiveMarkdownSession extends OnoteEditSession {
  _LiveMarkdownSession({
    required this.app,
    required this.controller,
    required this.blockId,
    required this.onChanged,
    this.part = false,
  }) {
    // Resizing a picture rewrites the buffer from inside the controller, and a
    // programmatic edit never fires TextField.onChanged — without this the new
    // size would draw perfectly and then be gone on the next open.
    controller.onSelfEdit = () => onChanged(controller.text);
    // Forwarded, not handled: only the host may touch the block (ADR-0004).
    controller.requestExtraWidth = (extra) => requestExtraWidth?.call(extra);
    controller.onPictureDrag = _pictureDrag;
    controller.onMathTap = (start, end, latex, _, tapGlobal) =>
        enterInlineMath(start, end, latex, atStart: false, tapGlobal: tapGlobal);
    controller.mathEditorBuilder = _buildInlineEditor;
    controller.graphLinkTint = (latex) {
      final host = app.editingBlockId;
      if (host == null) return null;
      return app.inlineGraphTint(host, latex,
          editing: _graphAnchor != null && _graphAnchor == latex.trim());
    };
    // A click that lands OUTSIDE the equation is the one signal the person
    // has left it - the host caret is parked inside the run while editing,
    // so any selection outside [start, end] means "close" (v0.20 B.2.5).
    controller.addListener(_maybeCloseOnCaretExit);
    controller.addListener(_maybeCancelPendingStyle);
    // Every keystroke and every caret move, which is exactly when the caret
    // can have gone out of sight. The work behind this is one rectangle
    // comparison unless it actually needs to scroll.
    controller.addListener(app.ensureCaretVisible);
  }

  /// A queued style belongs to the spot the caret was at when the chord was
  /// pressed. Move off it with an arrow key or a click and the queue is stale
  /// - and unlike an EDIT, which [_PendingStyleFormatter] sees, a pure caret
  /// move never reaches a formatter at all, so it has to be caught here.
  void _maybeCancelPendingStyle() {
    if (app.pendingMarks.isEmpty ||
        app.pendingMarkBlockId != app.editingBlockId) {
      return;
    }
    final sel = controller.selection;
    // Against the EXPECTED caret, not the anchor: a word still being composed
    // by an IME has legitimately moved the caret past the anchor already.
    if (!sel.isValid ||
        !sel.isCollapsed ||
        sel.baseOffset != app.pendingMarkCaret) {
      app.clearPendingMarks();
    }
  }

  /// Alt+= in a paragraph: an empty equation AT THE CARET, opened for editing.
  ///
  /// The `$$` pair is written first so the equation has somewhere to live -
  /// caret arithmetic requires a placeholder to stand on at least one real
  /// code unit (v0.20 C.2) - and the editor then mounts IN that span. No
  /// card, no dollars on screen: the person sees the same empty tint chip a
  /// half-filled fraction already taught them, at the exact place they were
  /// typing.
  @override
  bool startInlineMath() {
    final sel = controller.selection;
    if (!sel.isValid) return false;
    final start = sel.start;
    var pair = '\$\$';
    // The empty-pair grammar declines when glued to a following word (that
    // guard is what keeps it off a display equation's opening), so mid-word
    // the pair takes a space with it - the word boundary the sentence would
    // need anyway.
    final t = controller.text;
    _mathPadded = false;
    if (sel.end < t.length && !_isSpace(t.codeUnitAt(sel.end))) {
      pair = '\$\$ ';
      _mathPadded = true;
    }
    _applyEdit(TextEditingValue(
      text: t.replaceRange(sel.start, sel.end, pair),
      selection: TextSelection.collapsed(offset: start + 1),
      composing: TextRange.empty,
    ));
    enterInlineMath(start, start + 2, '', atStart: true);
    return true;
  }

  static bool _isSpace(int cu) => cu == 0x20 || cu == 0x09 || cu == 0x0A;

  // -- In-place inline equation editing (v0.20 B) ---------------------------
  //
  // The equation is edited WHERE IT SITS: the span that draws it carries the
  // live [EquationEditor] while it is being written. Everything that must
  // survive a keystroke lives HERE in the session - the span is rebuilt on
  // every buffer change, so a State down there owns nothing.

  int? _mathStart;
  int _mathEnd = 0;
  MathEditor? _mathEditor;

  /// True while the session itself is writing the buffer, so the foreign-
  /// rewrite watcher does not fire on our own edits.
  bool _mathSelfEditing = false;

  /// The buffer as of our last own write — anything else that changes it is a
  /// FOREIGN rewrite (undo restoring an older buffer, the toolbar's Bold
  /// wrapping the word at the parked caret) and the session's cached anchors
  /// are dead the moment it happens. Both routes were probe-proven to corrupt
  /// the note: the next equation keystroke wrote the tree at the stale range,
  /// duplicating the equation or eating the words after it.
  String? _mathSelfText;

  /// How many dollars wrap THIS equation — 1 for $x$, 2 for the display
  /// form. Writing an edit back with the wrong count would silently demote a
  /// display equation to an inline one on the first keystroke.
  int _mathDollars = 1;

  /// Whether startInlineMath injected a trailing space (the mid-word case),
  /// so the empty sweep can take it back out — Alt+= then Escape used to
  /// leave the word permanently split.
  bool _mathPadded = false;
  final FocusNode _mathFocus = FocusNode();
  final GlobalKey<EquationEditorState> _mathKey =
      GlobalKey<EquationEditorState>();

  /// Where the click that opened this equation landed, global — set by
  /// [enterInlineMath] and handed straight to [EquationEditor], which is the
  /// one thing able to convert it into a caret position once the field is
  /// actually laid out. Null for every entry that was NOT a click (Alt+=,
  /// the caret walking in from either side): those already know exactly
  /// where the caret belongs and a stale click from a previous equation must
  /// never override that.
  Offset? _mathInitialTapGlobal;

  /// The block this session is editing. Held because an atom's payload lives
  /// in that block's content, and starting a table has to put one there
  /// before the reference to it reaches the buffer.
  final String blockId;

  /// One piece of the block (a card's side), not its text: no inline objects
  /// are made here and nothing reaches past the field to move the box. See
  /// [OnoteTextEditor.openSession].
  final bool part;

  @override
  bool get inlineMathFocused => _mathFocus.hasFocus;

  /// **Tab after something you typed: the line becomes a table's first cell.**
  ///
  /// OneNote's gesture, and the one the owner reached for: *"i pressed tab
  /// like is the case in onenote and others and it didnt work"*. It did not,
  /// because Tab already meant indent-this-line, and the list engine takes a
  /// plain line as one to indent.
  ///
  /// So the rule is OneNote's own, and it is narrow on purpose:
  ///
  ///  * **something typed on this line before the caret** → a table, with
  ///    what you typed as its first cell;
  ///  * **the start of a line** → the indent it has always been, which is how
  ///    an outline is built and is not a thing to take away;
  ///  * **a list line** → nesting, which Tab has meant for as long as lists
  ///    have.
  ///
  /// The payload goes into the block BEFORE the reference reaches the text:
  /// the save path reconciles the two, and a reference that arrived first
  /// would be a reference to nothing for as long as that took.
  @override
  bool startInlineTable({bool onlyAfterText = false}) {
    // Made through whichever host this field draws its objects from: the
    // paragraph's, or a card's own. One way to make a table, wherever it goes.
    final host = controller.atomHost;
    final add = host?.add;
    if (add == null) return false;
    final v = controller.value;
    final t = v.text;
    if (!v.selection.isValid || !v.selection.isCollapsed) return false;
    final at = v.selection.baseOffset.clamp(0, t.length);
    final start = at <= 0 ? 0 : t.lastIndexOf('\n', at - 1) + 1;
    // Nothing WRITTEN before the caret on this line: Tab is the indent it
    // always was, and a second Tab is a second indent. Whitespace counts as
    // nothing, which is the difference between this and `at == start`: the
    // owner pressed Tab twice and got "a table with a tab in the first
    // column", because the indent the first Tab made was enough to convince
    // the second one that something had been typed. An explicit Insert →
    // Table has no such qualm — it was asked for.
    if (onlyAfterText && t.substring(start, at).trim().isEmpty) return false;
    final lineEnd = t.indexOf('\n', at);
    final end = lineEnd < 0 ? t.length : lineEnd;
    final line = t.substring(start, end);
    // A list nests. A line already holding an atom is left alone: a table
    // whose first cell is another table's reference is not a nested table,
    // it is a lost table.
    if (parseListLine(line) != null) return false;
    if (line.contains(InlineAtom.scheme)) return false;

    final head = line.trim();
    final table = TableData(cells: [
      [head, '']
    ], colWidths: const []);
    final atom = InlineAtom(
      id: newId(),
      type: 'table',
      content: {...table.toContent(), 'madeIn': kAppVersion},
    );
    add(atom);
    // An empty line means you are starting from scratch, so the caret goes
    // in the FIRST cell; a line with writing on it has just become that
    // cell, so the caret goes to the next one.
    app.pendingAtomCell = (
      blockId: blockId,
      atomId: atom.id,
      row: 0,
      col: head.isEmpty ? 0 : 1,
    );
    final ref = atom.reference(TableData.referenceAlt);
    _applyEdit(TextEditingValue(
      text: t.replaceRange(start, end, ref),
      selection: TextSelection.collapsed(offset: start + ref.length),
      composing: TextRange.empty,
    ));
    return true;
  }

  @override
  bool insertObject(InlineAtom atom, {required String alt}) {
    final add = controller.atomHost?.add;
    if (add == null) return false;
    final v = controller.value;
    final t = v.text;
    final at =
        v.selection.isValid ? v.selection.start.clamp(0, t.length) : t.length;
    final end = v.selection.isValid ? v.selection.end.clamp(0, t.length) : at;
    // On a line of its own: an object is a block in the writing.
    final lead = at == 0 || t[at - 1] == '\n' ? '' : '\n';
    final trail = end < t.length && t[end] == '\n' ? '' : '\n';
    // The object before its reference, as for a table: the save that follows
    // keeps objects and references in step, and a reference that arrived
    // first would point at nothing.
    add(atom);
    final ref = atom.reference(alt);
    final insert = '$lead$ref$trail';
    _applyEdit(TextEditingValue(
      text: t.replaceRange(at, end, insert),
      selection: TextSelection.collapsed(offset: at + insert.length),
      composing: TextRange.empty,
    ));
    return true;
  }

  /// A table cell inside this paragraph has the keyboard.
  ///
  /// A `ValueNotifier` rather than a bool so the field can be rebuilt on it:
  /// the host keeps focus while an inline child is typed into (the child is
  /// its focus DESCENDANT), so without a rebuild the paragraph goes on
  /// blinking a second caret beside the one in the cell.
  final ValueNotifier<bool> _atomFocus = ValueNotifier(false);

  void _atomTookKeyboard(bool holding) {
    // A table hands the keyboard back as it is torn down, and the session it
    // is telling may be going down in the same breath — the block closed, the
    // page changed. Late is fine; late and disposed is an assertion.
    if (_disposed || _atomFocus.value == holding) return;
    _atomFocus.value = holding;
    // The command bar asks [AppState.canFormatText], and the answer has just
    // changed: Bold belongs to whoever has the keyboard, and while that is a
    // cell it belongs to nobody the bar can reach.
    app.refreshChrome();
  }

  /// **Is somebody typing INSIDE this paragraph rather than into it?**
  ///
  /// Read from the focus tree first, because the focus tree cannot be stale.
  /// `hasFocus` without `hasPrimaryFocus` means exactly one thing — a
  /// DESCENDANT of this field holds the keyboard — and a table cell and an
  /// inline equation are both descendants. The notifiers below it are how the
  /// field learns to REBUILD when the answer changes; they are no longer how
  /// it learns the answer.
  ///
  /// That distinction is the bug. A structural change rebuilds a table's
  /// cells, and while it does, no cell is focused for a frame; the table said
  /// so, the flag went false, and the paragraph took its caret and its
  /// text-input connection straight back — with the caret drawn in the
  /// sentence and every keystroke landing there. One frame of a stale `false`
  /// is all it takes, and no arrangement of notifications can rule it out.
  /// Asking the focus manager can.
  @override
  bool get inlineChildFocused =>
      (_focus.hasFocus && !_focus.hasPrimaryFocus) ||
      _mathFocus.hasFocus ||
      _atomFocus.value;

  /// Whether this paragraph may claim the keyboard — [keyboardIsGoingSpare],
  /// which [MathField] now asks the same question of and for the same reason.
  ///
  /// Nodes in this paragraph's own path are excluded from "somebody else"
  /// before this is reached, by the `hasFocus` and [inlineChildFocused] tests
  /// beside it.
  bool get _keyboardIsGoingSpare => keyboardIsGoingSpare(_focus);

  /// Escape, or Tab off the end of a table: the keyboard comes back to the
  /// paragraph with the caret just after the atom.
  ///
  /// Found by id rather than by a captured offset — the atom is built once
  /// and kept, and every character typed in the paragraph moves it.
  void _leaveAtom(String id) {
    final at = InlineAtom.rangeIn(controller.text, id);
    if (at != null) {
      controller.selection = TextSelection.collapsed(offset: at.end);
    }
    _focus.requestFocus();
  }

  Widget _buildInlineEditor(String latex, TextStyle base) {
    final ed = _mathEditor;
    // The builder can race a close by one frame; drawing nothing for it is
    // right because the very next span rebuild goes back to the atom.
    if (ed == null) return const SizedBox.shrink();
    return EquationEditor(
      key: _mathKey,
      app: app,
      placement: EquationPlacement.inline,
      textStyle: base,
      editor: ed,
      focusNode: _mathFocus,
      onChanged: _inlineMathChanged,
      onExit: closeInlineMath,
      // **What you typed by hand comes back.** Writing `sum_(n=1)^oo 1/n^2`
      // in the source panel, closing it and opening it again used to give
      // you the machine's `\sum_{n=1}^{\infty}\frac{1}{n^2}` instead of
      // your own characters. A block equation has kept them since v0.18; an
      // equation in a sentence has nowhere in the buffer to put them, so the
      // session holds them for as long as the equation is open — which is
      // the same lifetime the block's copy effectively has, because any
      // visual edit clears that one too.
      linearSource: _inlineSource,
      onLinearChanged: (v) => _inlineSource = v,
      // **The same menu entry a block equation has.** The link is anchored to
      // what the equation SAYS rather than to where it sits, because where it
      // sits is a character offset that every keystroke in the paragraph
      // moves. `_graphAnchor` is what the graph will follow from here.
      onDrawGraph: _drawGraph,
      onEvaluateAtValue: _evaluateAtValue,
      onReworkSiblings: _reworkSiblingMath,
      initialTapGlobal: _mathInitialTapGlobal,
      // A summation's stacked limits are far wider than the same maths reads
      // inline; without this the equation hits the paragraph's edge and
      // starts scrolling inside its span. The deficit seam is the one
      // in-flow images already widen the box through (ADR-0004: the engine
      // may not touch the block).
      onWidthWanted: (w) {
        final avail = controller.layoutWidth;
        if (avail == null) return;
        final extra = w + 16 - avail;
        if (extra > 0) requestExtraWidth?.call(extra);
      },
    );
  }

  /// One click on an equation in a sentence - or the caret crossing into it,
  /// or Alt+= - and it is being edited, in place.
  ///
  /// [tapGlobal] is the click's own position, global — set only when this
  /// really was a click, never for the caret walking in from either side or
  /// Alt+=, which already know exactly where the caret belongs and must not
  /// have it overridden by whatever a previous equation's click happened to
  /// be. [atStart] is still the fallback: the click is resolved to a caret
  /// position asynchronously, once the field has a size to measure against,
  /// so there has to be something sane on screen before that frame lands.
  void enterInlineMath(int start, int end, String latex,
      {required bool atStart, Offset? tapGlobal}) {
    // One session at a time. Equation B's atom stays tappable while A is
    // open, and entering B without closing A left A's empty pair unswept —
    // or, for an unsupported B, TWO editors writing the same buffer. Closing
    // A may sweep characters out from under B's offsets, so they are
    // re-based on what the sweep removed.
    if (_mathStart != null) {
      final before = controller.text.length;
      final aStart = _mathStart!;
      closeInlineMath(MathExit.done, reposition: false);
      final removed = before - controller.text.length;
      if (removed > 0 && aStart < start) {
        start -= removed;
        end -= removed;
      }
      final run = controller.mathRunNear(start);
      if (run == null || run.start != start) return; // B moved; ask again
      end = run.end;
      latex = run.inner;
    }
    final ed = MathEditor.open(latex);
    if (ed == null) {
      // The tree cannot hold this equation (an import using a construct we
      // don't model). The LaTeX escape hatch edits it as source instead -
      // never silently reshaped (v0.18 6.6).
      _openSourcePanel(start, end, latex);
      return;
    }
    if (atStart) {
      ed.placeAtStart();
    } else {
      ed.placeAtEnd();
    }
    _mathInitialTapGlobal = tapGlobal;
    _mathStart = start;
    _mathEnd = end;
    _mathEditor = ed;
    // The empty pair $$ is INLINE (it is the chip); only a filled $$x$$
    // is a display equation.
    _mathDollars =
        end - start >= 4 && controller.text.codeUnitAt(start + 1) == 0x24
            ? 2
            : 1;
    controller.editingMathAt = start;
    _inlineSource = null;
    _graphAnchor = ed.latex.trim();
    _mathSelfText = controller.text;
    // Park the host caret INSIDE the run - offset start+1 is "this equation"
    // (v0.20 B.4) - and repaint the span tree so the editor mounts.
    controller.selection = TextSelection.collapsed(offset: start + 1);
    controller.refreshSpans();
  }

  /// The paragraph this session is editing.
  ///
  /// Asked of the model rather than held: the session is deliberately given
  /// no `Block` (ADR-0004 — only the host may touch one), and NAMING the
  /// block for a link is not touching it. An equation is only ever open while
  /// its own paragraph is the one being edited, so this is that paragraph.
  String? get _hostBlockId => app.editingBlockId;

  /// The raw text last typed in this equation's LaTeX panel, or null.
  ///
  /// Cleared by any edit made with the buttons, because a source that no
  /// longer describes the equation is worse than none: reopening the panel
  /// would offer to rebuild the equation from it.
  String? _inlineSource;

  /// What any graph or substitute block made from this equation is
  /// currently following.
  ///
  /// Set when the equation is opened and moved forward on every keystroke, so
  /// a following block is always chasing the text it last saw rather than
  /// the text it was born with. Shared by graphs and substitute blocks alike
  /// — both anchor to the same equation text, so one field tracks it for
  /// both.
  String? _graphAnchor;

  /// A graph of the equation being written, beside the paragraph.
  void _drawGraph() {
    final ed = _mathEditor;
    if (ed == null) return;
    final latex = ed.latex.trim();
    if (latex.isEmpty) return;
    app.pushUndo();
    final host = _hostBlockId;
    if (host == null) return;
    app.insertGraph(latex: latex, from: host, fromLatex: latex);
    _graphAnchor = latex;
  }

  /// A value plugged into the equation being written, beside the paragraph.
  void _evaluateAtValue() {
    final ed = _mathEditor;
    if (ed == null) return;
    final latex = ed.latex.trim();
    if (latex.isEmpty) return;
    app.pushUndo();
    final host = _hostBlockId;
    if (host == null) return;
    app.insertSubstitute(latex: latex, from: host, fromLatex: latex);
    _graphAnchor = latex;
  }

  /// **Work out every OTHER equation in this paragraph again.**
  ///
  /// The page-wide pass a DEG/RAD press starts skips the block being edited,
  /// because rewriting a live one from outside reads as a foreign edit and
  /// closes the equation. For a maths BLOCK that is exactly right: the one
  /// open equation refreshes itself. For a sentence, "the block being edited"
  /// is the whole paragraph, so every other answered equation in it was left
  /// showing the old mode's number — in a grey panel that says the app worked
  /// it out, under a button that now says the opposite.
  ///
  /// Only the session that owns the buffer can rewrite it safely, so it does:
  /// backwards, skipping the open run, and carrying the open equation's own
  /// offsets along by however much the text in front of it changed length.
  void _reworkSiblingMath(AngleMode writtenIn) {
    final start = _mathStart;
    final text = controller.text;
    var out = text;
    var shift = 0;
    for (final run in mathRunsIn(text).toList().reversed) {
      if (run.start == start) continue; // it does its own
      if (!run.latex.contains('boxed')) continue;
      // Read in the mode the digits were WRITTEN in, so the figures the
      // person chose for each one are recognised; refreshed in the mode
      // that is on now.
      final saved = mathAngleMode;
      mathAngleMode = writtenIn;
      final MathEditor? e;
      try {
        e = MathEditor.open(run.latex);
      } finally {
        mathAngleMode = saved;
      }
      if (e == null || !e.refreshAnswers()) continue;
      out = replaceMathRun(out, run, e.latex);
      if (start != null && run.start < start) {
        shift += e.latex.length - run.latex.length;
      }
    }
    if (out == text) return;
    final sel = controller.selection;
    _mathSelfEditing = true;
    try {
      controller.value = controller.value.copyWith(
        text: out,
        selection: sel.isValid
            ? TextSelection.collapsed(offset: sel.baseOffset + shift)
            : sel,
        composing: TextRange.empty,
      );
    } finally {
      _mathSelfEditing = false;
    }
    if (start != null) {
      _mathStart = start + shift;
      _mathEnd += shift;
      controller.editingMathAt = _mathStart;
    }
    _mathSelfText = controller.text;
    controller.refreshSpans();
    onChanged(controller.text);
  }

  /// Every keystroke inside the equation, written straight through to the
  /// sentence. The re-derived end is what keeps a growing equation from
  /// overwriting the word after it.
  void _inlineMathChanged(String next) {
    final start = _mathStart;
    if (start == null) return;
    // Re-derive the end from the buffer, never trust the cache: replaceMathAt
    // silently refuses a stale range, and _mathEnd advancing anyway is how
    // the screen and the saved note diverged. A run that has MOVED means a
    // foreign rewrite beat the watcher to this keystroke — close, don't
    // write over whatever is there now.
    final run = controller.mathRunNear(start);
    if (run == null || run.start != start) {
      closeInlineMath(MathExit.done, reposition: false);
      return;
    }
    _mathEnd = run.end;
    final tidy = next.trim();
    // An emptied equation stays as its `$$` pair WHILE editing - removing
    // the dollars would unmount the very editor the person is typing into.
    // The pair is swept on close.
    final wrap = r'$' * _mathDollars;
    final written = tidy.isEmpty ? '\$\$' : '$wrap$tidy$wrap';
    _mathSelfEditing = true;
    try {
      controller.replaceMathAt(start, _mathEnd, tidy,
          keepEmptyPair: true, caretAt: start + 1, dollars: _mathDollars);
    } finally {
      _mathSelfEditing = false;
    }
    _mathEnd = start + written.length;
    _mathSelfText = controller.text;
    // An edit made with the buttons; the typed source no longer describes
    // this equation. The source path re-sets it straight afterwards (see
    // `EquationEditor._commitSource`, which commits in that order for exactly
    // this reason).
    _inlineSource = null;
    // **Any graph of this equation redraws now**, not on a timer: the owner
    // asked to see the graph change as they type, and a compiled curve costs
    // microseconds a sample. The anchor moves with it, so the next keystroke
    // finds the same graph again.
    final was = _graphAnchor;
    final host = _hostBlockId;
    if (was != null && host != null && was != tidy) {
      // **Not if another equation in this sentence reads the same thing.**
      //
      // This is how typing in one equation used to steal a different one's
      // graph. Write `y=x`, draw it, start a second equation and type `=x`
      // into it: for one keystroke both read `y=x`, and the next keystroke
      // moved the FIRST equation's graph on to the second, link and all,
      // with nothing for Ctrl+Z to bring back.
      //
      // The buffer has already been written, so this equation reads [tidy]
      // and anything still reading [was] is somebody else. The anchor stays
      // put as well, so this equation's own graph picks the thread back up
      // as soon as the two stop reading alike.
      final mine = mathRunsIn(controller.text)
          .where((r) => r.latex.trim() == was)
          .length;
      if (mine == 0) {
        app.pushInlineEquationToGraphs(host, was, tidy);
        app.pushInlineEquationToSubstitutes(host, was, tidy);
        _graphAnchor = tidy;
      }
    }
    onChanged(controller.text);
    _typed = true;
    _scheduleSpellCheck();
  }

  /// The ONE exit path (v0.20 B.2.5): keyboard exits, clicks elsewhere and
  /// teardown all come through here, so the empty sweep and the caret's
  /// landing place cannot disagree between routes.
  void closeInlineMath(MathExit how, {bool reposition = true}) {
    final start = _mathStart;
    if (start == null) return;
    final end = _mathEnd;
    final latex = (_mathEditor?.latex ?? '').trim();
    _mathStart = null;
    _mathEditor = null;
    // **The link's tint goes out with the equation.** The owner's rule is
    // that it shows only while one end of the link is chosen; leaving the
    // anchor set left an equation lit up in a paragraph nobody was in.
    _graphAnchor = null;
    controller.editingMathAt = null;
    final pad = _mathPadded;
    _mathPadded = false;
    if (latex.isEmpty) {
      // Alt+= then Escape must not leave `$$` in the note for ever. The
      // sweep is VERIFIED first: after a foreign rewrite the cached range may
      // hold someone else's characters, and deleting those would be a second
      // corruption on the way out.
      final t = controller.text;
      if (end <= t.length && t.substring(start, end) == '\$\$') {
        // The mid-word pad goes with it, or Alt+= then Escape in the middle
        // of a word leaves it permanently split.
        final stop = pad && end < t.length && t.codeUnitAt(end) == 0x20
            ? end + 1
            : end;
        _mathSelfEditing = true;
        try {
          controller.replaceMathAt(start, stop, '');
        } finally {
          _mathSelfEditing = false;
        }
        _mathSelfText = controller.text;
        onChanged(controller.text);
      }
    } else if (reposition) {
      final off = how == MathExit.left ? start : end;
      controller.selection = TextSelection.collapsed(
          offset: off > controller.text.length ? controller.text.length : off);
    }
    controller.refreshSpans();
    if (reposition) _focus.requestFocus();
  }

  void _maybeCloseOnCaretExit() {
    final start = _mathStart;
    if (start == null || _mathSelfEditing) return;
    // A buffer change the session did not make — undo restoring an older
    // buffer, the toolbar's Bold wrapping the word at the parked caret — kills
    // the cached anchors AND the tree's claim to match the note. The only
    // safe move is out: close without repositioning and let the buffer's own
    // grammar redraw whatever is really there. Both routes were probe-proven
    // to corrupt the note when the session stayed open.
    if (_mathSelfText != null && controller.text != _mathSelfText) {
      closeInlineMath(MathExit.done, reposition: false);
      return;
    }
    final sel = controller.selection;
    if (!sel.isValid) return;
    if (sel.baseOffset < start || sel.baseOffset > _mathEnd) {
      // The person clicked somewhere else in the paragraph; the host's own
      // tap already placed the caret, so don't yank it back.
      closeInlineMath(MathExit.done, reposition: false);
    }
  }

  /// The caret crossing an equation's edge steps INSIDE it rather than over
  /// it (v0.20 B.4) - Backspace and Delete at an edge do the same instead of
  /// eating a `$` nobody can see (B.5).
  bool _enterMathAtEdge({required bool fromRight}) {
    final sel = controller.selection;
    if (!sel.isValid || !sel.isCollapsed) return false;
    final at = sel.baseOffset;
    final run = controller.mathRunNear(at);
    if (run == null) return false;
    if (fromRight && at == run.end) {
      enterInlineMath(run.start, run.end, run.inner, atStart: false);
      return true;
    }
    if (!fromRight && at == run.start) {
      enterInlineMath(run.start, run.end, run.inner, atStart: true);
      return true;
    }
    return false;
  }

  /// **The caret crossing a table steps into it**, from either side, exactly
  /// as it steps into an equation.
  ///
  /// The owner: *"if my cursor is at the end of the table but outside of it, i
  /// cannot use the arrow keys to navigate into it, it just gets rid of the
  /// cursor and never moves me into the table"*. Quite so — the caret crossed
  /// the whole object in one step and came out the far side, which is right
  /// for a picture and wrong for something you can write in.
  ///
  /// The cell is asked for the way every other cell request is made, by
  /// leaving it on the app: an atom widget is built once per id and kept, so
  /// there is no handle here to call a method on. See `_external` in
  /// inline_table.dart, which picks it up on the notification below.
  bool _enterAtomAtEdge({required bool fromRight}) {
    final sel = controller.selection;
    if (!sel.isValid || !sel.isCollapsed) return false;
    final at = sel.baseOffset;
    // The objects this field draws: the block's, or a card side's own.
    final host = controller.atomHost;
    if (host == null) return false;
    for (final r in InlineAtom.referencesIn(controller.text)) {
      if (at != (fromRight ? r.end : r.start)) continue;
      final atom = host.atoms()[r.id];
      // A picture, or something a newer build made: nothing to step into, so
      // the caret goes on past it as it always did.
      if (atom == null || atom.type != 'table') return false;
      final d = TableData.from(atom.content);
      if (d.rows == 0 || d.cols == 0) return false;
      app.pendingAtomCell = (
        blockId: blockId,
        atomId: r.id,
        row: fromRight ? d.rows - 1 : 0,
        col: fromRight ? d.cols - 1 : 0,
      );
      app.refreshChrome();
      return true;
    }
    return false;
  }

  /// **A click that resolved to somewhere INSIDE a math run opens it there.**
  ///
  /// Only reachable from the very first click on a paragraph that was not
  /// yet being edited (see the caller) — every later click on an equation
  /// goes through `InlineMathAtom`'s own tap instead, which already carries
  /// the click's position (v0.24 §click-to-position). Unambiguous the same
  /// way `_enterMathOnTapAtLineEnd` reasons about its own narrower case: an
  /// ORDINARY, continuing-sentence caret placement can land at a run's
  /// trailing seam (`run.end` — the seam is real text you go on typing from,
  /// so that stays that function's stricter job) but never strictly INSIDE
  /// one, because there is nothing else at those offsets to place a caret
  /// for.
  // ── Dragging a picture by the picture (#121) ───────────────────────────

  OverlayEntry? _dropEntry;
  final ValueNotifier<Rect?> _dropAt = ValueNotifier<Rect?>(null);
  Offset? _dragFrom;
  double _lineTop = 0;

  /// Where between lines a drop at [global] would land: the gap number, and
  /// the thin line to show (in window coordinates). Null outside the box.
  ({int gap, Rect line})? _dropTarget(Offset global) {
    final st = _editableState();
    if (st == null) return null;
    try {
      final r = st.renderEditable;
      if (!r.hasSize) return null;
      final whole = r.localToGlobal(Offset.zero) & r.size;
      if (!whole.inflate(24).contains(global)) return null;
      final at = r.getPositionForPoint(global).offset;
      final text = controller.text;
      final lineStart = text.lastIndexOf('\n', (at - 1).clamp(0, text.length)) + 1;
      final nl = text.indexOf('\n', at);
      final lineEnd = nl < 0 ? text.length : nl;
      final boxes = r.getBoxesForSelection(TextSelection(
          baseOffset: lineStart,
          extentOffset: lineEnd > lineStart ? lineStart + 1 : lineStart));
      final rect = boxes.isNotEmpty
          ? boxes.first.toRect()
          : r.getLocalRectForCaret(TextPosition(offset: lineStart));
      final upper = r.globalToLocal(global).dy < rect.center.dy;
      final gap = gapAt(text, at, upperHalf: upper);
      final y = upper ? rect.top : rect.bottom;
      final g = r.localToGlobal(Offset(0, y));
      return (gap: gap, line: Rect.fromLTWH(whole.left, g.dy - 1, whole.width, 2));
    } catch (_) {
      return null;
    }
  }

  void _showDrop(Rect? line) {
    final ctx = _lastContext;
    if (_disposed || ctx == null || !ctx.mounted) return;
    final overlay = Overlay.maybeOf(ctx);
    final box = overlay?.context.findRenderObject();
    if (overlay == null || box is! RenderBox || !box.hasSize) return;
    _dropAt.value =
        line == null ? null : box.globalToLocal(line.topLeft) & line.size;
    if (_dropEntry == null && line != null) {
      final entry = OverlayEntry(
        builder: (context) => IgnorePointer(
          child: ValueListenableBuilder<Rect?>(
            valueListenable: _dropAt,
            builder: (context, at, _) => at == null
                ? const SizedBox.shrink()
                : Stack(children: [
                    Positioned.fromRect(
                        rect: at,
                        child: ColoredBox(
                            color: Theme.of(context).colorScheme.primary)),
                  ]),
          ),
        ),
      );
      _dropEntry = entry;
      overlay.insert(entry);
    }
  }

  void _hideDrop() {
    _dropAt.value = null;
    _dropEntry?.remove();
    _dropEntry = null;
  }

  void _pictureDrag(int start, int end, String line, PictureDrag phase,
      Offset global) {
    if (_disposed) return;
    switch (phase) {
      case PictureDrag.start:
        _dragFrom = global;
        _lineTop = 0;
        try {
          final r = _editableState()?.renderEditable;
          if (r != null && r.hasSize) {
            _lineTop = r.getLocalRectForCaret(TextPosition(offset: start)).top;
          }
        } catch (_) {}
      case PictureDrag.update:
        _showDrop(_dropTarget(global)?.line);
      case PictureDrag.cancel:
        _hideDrop();
      case PictureDrag.end:
        _hideDrop();
        final text = controller.text;
        if (start < 0 || end > text.length || text.substring(start, end) != line) {
          return;
        }
        final target = _dropTarget(global);
        if (target != null) {
          final moved = movePictureLine(text, start, end, target.gap);
          if (moved == null) return;
          controller.value = TextEditingValue(
            text: moved.text,
            selection: TextSelection(
                baseOffset: moved.lineStart,
                extentOffset: moved.lineStart + line.length),
          );
          controller.onSelfEdit?.call();
          return;
        }
        _pullOut(start, end, line, global);
    }
  }

  /// Dropped outside its box: the picture goes into a new box of its own,
  /// where it was let go. Made before it is taken out, so nothing is lost.
  void _pullOut(int start, int end, String line, Offset global) {
    final from = _dragFrom, host = app.blockById(blockId);
    if (from == null || host == null) return;
    final scale = app.canvas.scale;
    final picture = line.trim();
    app.pushUndo();
    final made = app.addBlock(
      Block(
        type: BlockType.text,
        x: host.x + (global.dx - from.dx) / scale,
        y: host.y + _lineTop + (global.dy - from.dy) / scale,
        w: host.w,
        content: {'text': picture, 'autoWidth': false},
      ),
      recordUndo: false,
    );
    final text = controller.text;
    var a = start, b = end;
    if (b < text.length) {
      b++; // its line break goes with it
    } else if (a > 0) {
      a--;
    }
    controller.value = TextEditingValue(
      text: text.replaceRange(a, b, ''),
      selection: TextSelection.collapsed(
          offset: a > text.length - (b - a) ? text.length - (b - a) : a),
    );
    controller.onSelfEdit?.call();
    app.select(made.id);
  }

  /// **The first click into a box selects a picture it lands on** — the
  /// same as a click on one once the box is open (`_EditImage.onPick`). Only
  /// a click ON the picture: one beside it on its line is a caret after it.
  ///
  /// The picture stands on its line's first code unit, so that one character's
  /// box is exactly where it is drawn.
  bool _pickPictureAt(int at, Offset tapGlobal) {
    final pic = controller.pictureAround(at);
    if (pic == null) return false;
    final st = _editableState();
    if (st == null) return false;
    try {
      final r = st.renderEditable;
      if (!r.hasSize) return false;
      final local = r.globalToLocal(tapGlobal);
      final hit = r
          .getBoxesForSelection(
              TextSelection(baseOffset: pic.start, extentOffset: pic.start + 1))
          .any((b) => b.toRect().contains(local));
      if (!hit) return false;
    } catch (_) {
      return false;
    }
    controller.pickObject(pic.start, pic.end, pic.line);
    return true;
  }

  bool _enterMathOnFirstClickInside(int at, Offset tapGlobal) {
    if (_mathStart != null) return false; // one is already open
    final run = controller.mathRunNear(at);
    if (run == null || at >= run.end) return false;
    enterInlineMath(run.start, run.end, run.inner,
        atStart: false, tapGlobal: tapGlobal);
    return true;
  }

  /// **A click past an equation that ENDS its line steps into it.**
  ///
  /// The owner: *"clicking on the end of a text box doesnt at the moment
  /// automatically put me into the maths editor."* Clicking in the blank space
  /// to the right of a trailing equation, or below the last line, put the
  /// caret at `run.end` and stopped there — while ArrowLeft from that exact
  /// offset had always stepped inside. Same caret, same run, two answers.
  ///
  /// **The "it ends the line" test is the load-bearing part.** In
  /// `$y=3x$ and more` the seam after the equation is an ordinary caret
  /// position that has to stay one, or the words after an equation become
  /// untypable. Only when there is nothing after it but the end of the line
  /// is the click unambiguous — there is nowhere else it could have meant.
  ///
  /// Escape is still one key away, and lands the caret back at `run.end` with
  /// the editor closed, so a person who wants to keep writing can.
  ///
  /// [tapGlobal] is the click that caused this, when there was one — the
  /// FIRST click on a paragraph that was not yet being edited never reaches
  /// `InlineMathAtom`'s own tap (a closed block draws read-only Markdown,
  /// with no equation widget to click on yet); this is the only place left
  /// that still knows where that click actually landed, for a trailing
  /// equation the click landed ON rather than past.
  bool _enterMathOnTapAtLineEnd({Offset? tapGlobal}) {
    if (_mathStart != null) return false; // one is already open
    final sel = controller.selection;
    if (!sel.isValid || !sel.isCollapsed) return false;
    final at = sel.baseOffset;
    final run = controller.mathRunNear(at);
    if (run == null || at != run.end) return false;
    final t = controller.text;
    if (run.end != t.length && t.codeUnitAt(run.end) != 0x0A) return false;
    enterInlineMath(run.start, run.end, run.inner,
        atStart: false, tapGlobal: tapGlobal);
    return true;
  }

  /// An equation the visual tree cannot hold, edited as source in a small
  /// anchored panel - the only surviving overlay (v0.20 A.5).
  void _openSourcePanel(int start, int end, String latex) {
    final ctx = _lastContext;
    if (ctx == null || !ctx.mounted) return;
    final box = _focus.context?.findRenderObject() as RenderBox?;
    final anchor = box == null || !box.hasSize
        ? const Rect.fromLTWH(0, 0, 1, 1)
        : box.localToGlobal(Offset.zero) & box.size;
    var current = end;
    EquationSourcePanel.show(
      ctx,
      anchor: anchor,
      latex: latex,
      onChanged: (next) {
        final tidy = next.trim();
        final written = tidy.isEmpty ? '' : '\$$tidy\$';
        // Re-derived when possible: an edit the panel did not make (undo
        // under the open panel) leaves `current` stale, and a write against
        // a stale end lands on the words AFTER the equation.
        final run = controller.mathRunNear(start);
        final stop = run != null && run.start == start ? run.end : current;
        controller.replaceMathAt(start, stop, tidy);
        current = start + written.length;
        onChanged(controller.text);
      },
      onDone: () => _focus.requestFocus(),
    );
  }

  /// The most recent context this session built in — the only handle it has on
  /// an `Overlay`, since a session is not a widget.
  BuildContext? _lastContext;

  /// Needed only so the in-place equation editor can register with the
  /// toolbar's Maths tab — the session itself never reads the model.
  final AppState app;
  final LiveMarkdownController controller;
  final ValueChanged<String> onChanged;
  final FocusNode _focus = _ParagraphFocusNode();

  /// Debounce so a check runs between keystrokes, not on each one. Checking a
  /// block is sub-millisecond once the dictionary is resident, but re-styling
  /// the whole span tree mid-word makes typing feel busy.
  Timer? _spellDebounce;

  /// Grammar findings for the text as last checked, kept for the right-click
  /// menu (which needs their message and fixes, not just where they are).
  List<TextFinding> _grammarFindings = const [];

  /// The misspellings as last checked, with their suggestions (see above).
  List<TextFinding> _spellingFindings = const [];

  // ── No red flash on the word being typed ─────────────────────────────────
  //
  // `didnt` is underlined for the moment between its last letter and the space
  // that finishes it, and then the space fixes it: a red line that appears and
  // vanishes. A word is only wrong once it is FINISHED, so while the person is
  // typing, the word the caret is at the end of is left alone. It is marked as
  // soon as the caret leaves it (a space, a click elsewhere), if it is still
  // wrong by then.

  /// The text the findings below were found in, and the old word list's ranges
  /// (it attaches no findings).
  String _checkedText = '';
  List<TextRange> _fallbackRanges = const [];

  /// Whether the person has typed in this box since it opened. Opening a note
  /// and putting the caret at the end of a word that was already wrong must
  /// still show the line.
  bool _typed = false;
  int _lastCaret = -1;
  bool _watchingCaret = false;

  /// The red marks to show now: every misspelling, except the word the caret is
  /// still at the end of while it is being typed.
  List<TextRange> _visibleSpelling() {
    final all = _spellingFindings.isEmpty
        ? _fallbackRanges
        : [
            for (final f in _spellingFindings)
              TextRange(start: f.start, end: f.end)
          ];
    final sel = controller.selection;
    final caret = sel.isValid && sel.isCollapsed ? sel.baseOffset : -1;
    if (!_typed || caret < 0) return all;
    return [for (final r in all) if (r.end != caret) r];
  }

  void _onCaretMoved() {
    final sel = controller.selection;
    final caret = sel.isValid && sel.isCollapsed ? sel.baseOffset : -1;
    if (caret == _lastCaret) return;
    _lastCaret = caret;
    // Findings for text that has since changed would land on the wrong
    // letters: wait for the check that follows the edit.
    if (_disposed || controller.text != _checkedText) return;
    final next = _visibleSpelling();
    final now = controller.misspellings;
    if (next.length == now.length) {
      var same = true;
      for (var i = 0; i < next.length; i++) {
        if (next[i] != now[i]) {
          same = false;
          break;
        }
      }
      if (same) return;
    }
    controller.misspellings = next;
  }

  void _scheduleSpellCheck({Duration delay = const Duration(milliseconds: 300)}) {
    if (!_watchingCaret) {
      _watchingCaret = true;
      controller.addListener(_onCaretMoved);
    }
    final dialect = app.writingDialect;
    final spelling = spellCheckEnabled;
    final grammar = app.grammarCheckEnabled;
    // Load the checker in the background now, so that neither the first
    // underline nor the first automatic fix has to wait for it.
    if (dialect != null) unawaited(OnoteText.warmUp(dialect));
    // Nothing to do, or not English: show nothing. A language the checker does
    // not know must never be underlined with English's rules.
    if (dialect == null || (!spelling && !grammar)) {
      controller.misspellings = const [];
      controller.grammarMarks = const [];
      controller.punctuationMarks = const [];
      _grammarFindings = const [];
      _spellingFindings = const [];
      return;
    }
    _spellDebounce?.cancel();
    _spellDebounce = Timer(delay, () async {
      final text = controller.text;
      final result = await WritingChecker.check(text,
          dialect: dialect, spelling: spelling, grammar: grammar);
      // The session may have been disposed while the checker ran, and the
      // person may have kept typing: an answer for text that is gone would
      // underline the wrong letters.
      if (_disposed || controller.text != text) return;
      // What was ignored in Review writing stays ignored here too.
      bool kept(TextFinding f) => !app.isWritingIgnored(blockId, text, f);
      final spelled = [for (final f in result.spellingFindings) if (kept(f)) f];
      final flagged = [for (final f in result.grammar) if (kept(f)) f];
      _checkedText = text;
      _fallbackRanges = result.spelling;
      _spellingFindings = spelled;
      _grammarFindings = flagged;
      controller.misspellings = _visibleSpelling();
      // Grammar and punctuation are drawn differently (a double line and a
      // dotted one), the same way the review panel tells them apart.
      controller.grammarMarks = [
        for (final f in flagged)
          if (ReviewCategory.of(f) != ReviewCategory.punctuation)
            TextRange(start: f.start, end: f.end)
      ];
      controller.punctuationMarks = [
        for (final f in flagged)
          if (ReviewCategory.of(f) == ReviewCategory.punctuation)
            TextRange(start: f.start, end: f.end)
      ];
    });
  }

  /// The last automatic fix, while Backspace can still take it back; and the
  /// words the person has put back as typed, which are not fixed again.
  AutoFix? _lastFix;
  final Set<String> _keepAsTyped = {};

  /// Backspace straight after a fix: put the word back as it was typed, keep
  /// the character that finished it, and remember the word. True when it did.
  bool _undoAutoFix() {
    final fix = _lastFix;
    if (fix == null || _disposed) return false;
    _lastFix = null;
    final v = controller.value;
    // Only straight after the fix: nothing typed, caret not moved.
    if (v.text != fix.value.text ||
        !v.selection.isCollapsed ||
        v.selection.baseOffset != fix.value.selection.baseOffset) {
      return false;
    }
    _keepAsTyped.add(fix.original.toLowerCase());
    _dismissNotice();
    _hintAfterUndo(fix.isCapital);
    controller.value = fix.before.copyWith(composing: TextRange.empty);
    onChanged(controller.text);
    _scheduleSpellCheck(delay: const Duration(milliseconds: 10));
    _armRedo(
        undone: fix.value, current: controller.value, key: fix.original.toLowerCase());
    return true;
  }

  /// Taking back an automatic capital is the one moment a hint is offered: a
  /// tip with a button to turn capitals off. Rare by rule (`HintLedger`).
  void _hintAfterUndo(bool capital) {
    if (!capital || !app.autoCapitalizeEnabled) return;
    if (!app.hints.taken(kHintCapitals)) return;
    final ctx = _lastContext;
    if (ctx == null || !ctx.mounted) return;
    final l = L.of(ctx);
    showHint(ctx, text: l.hintCapitalsText, action: l.hintTurnOff, onAction: () {
      app.setAutoCapitalize(false);
      app.hints.answered(kHintCapitals);
    });
  }

  /// After an automatic fix is taken back, Redo puts it back. The fix's undo is
  /// not a step on the app's stack, so without this Redo was dead after it:
  /// whatever undo has just done, redo has to be there to do it again. Only
  /// while the text is exactly as the undo left it.
  void _armRedo(
      {required TextEditingValue undone,
      required TextEditingValue current,
      required String key}) {
    app.autoFixRedo = () {
      if (_disposed) return false;
      final v = controller.value;
      if (v.text != current.text ||
          v.selection.baseOffset != current.selection.baseOffset) {
        return false;
      }
      _keepAsTyped.remove(key);
      controller.value = undone.copyWith(composing: TextRange.empty);
      onChanged(controller.text);
      _scheduleSpellCheck(delay: const Duration(milliseconds: 10));
      return true;
    };
  }

  // ── "I changed that word": the marker under an automatic fix ────────────

  FixNotice? _notice;
  OverlayEntry? _noticeEntry;
  final ValueNotifier<Offset?> _noticeAt = ValueNotifier<Offset?>(null);
  bool _noticeWatching = false;

  /// A fix has just been made. Shown once the text has the fix in it (this is
  /// called while the field is still working out the edit).
  void _noticeFix(AutoFix f) {
    _dismissNotice();
    final notice = FixNotice(
      start: f.start,
      typed: f.typed,
      put: f.put,
      keepKey: f.original.toLowerCase(),
      textAtFix: f.value.text,
    );
    _notice = notice;
    if (!_noticeWatching) {
      _noticeWatching = true;
      controller.addListener(_onNoticeText);
      app.canvas.addListener(_onNoticeMoved);
      _focus.addListener(_onNoticeFocus);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || _notice != notice) return;
      if (!notice.stillWanted(controller.text, controller.selection)) {
        _dismissNotice();
        return;
      }
      controller.fixedMarks = [TextRange(start: notice.start, end: notice.end)];
      _placeNotice();
    });
    // The post-frame callback needs a frame to run in.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _onNoticeText() {
    final n = _notice;
    if (n == null) return;
    if (!n.stillWanted(controller.text, controller.selection)) {
      _dismissNotice();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _placeNotice());
  }

  void _onNoticeMoved() {
    if (_notice == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _placeNotice());
  }

  void _onNoticeFocus() {
    if (!_focus.hasFocus) _dismissNotice();
  }

  /// Put the marker under the fixed word, in the overlay.
  void _placeNotice() {
    final n = _notice;
    final ctx = _lastContext;
    if (_disposed || n == null || ctx == null || !ctx.mounted) return;
    final st = _editableState();
    final overlay = Overlay.maybeOf(ctx);
    if (st == null || overlay == null) return;
    try {
      final r = st.renderEditable;
      if (!r.hasSize || n.start > controller.text.length) return;
      final local = r.getLocalRectForCaret(TextPosition(offset: n.start));
      final g = r.localToGlobal(Offset(local.left, local.bottom));
      final box = overlay.context.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final o = box.globalToLocal(g);
      // Inside the window: never half off the right-hand edge.
      final maxLeft = (box.size.width - 160).clamp(0.0, double.infinity);
      _noticeAt.value = Offset(o.dx.clamp(4.0, maxLeft), o.dy + 3);
      if (_noticeEntry == null) {
        final entry = OverlayEntry(
          builder: (_) => ValueListenableBuilder<Offset?>(
            valueListenable: _noticeAt,
            builder: (context, at, _) {
              final cur = _notice;
              if (at == null || cur == null) return const SizedBox.shrink();
              return Stack(children: [
                Positioned(
                  left: at.dx,
                  top: at.dy,
                  child: FixNoticeChip(typed: cur.typed, onTap: _revertNotice),
                ),
              ]);
            },
          ),
        );
        overlay.insert(entry);
        _noticeEntry = entry;
      }
    } catch (_) {
      // No layout yet, or the field went away between frames: no marker.
    }
  }

  /// Put the word back as it was typed, and do not change it again.
  void _revertNotice() {
    final n = _notice;
    if (n == null || _disposed) return;
    final text = controller.text;
    if (!n.stillWanted(text, controller.selection) ||
        text.substring(n.start, n.end) != n.put) {
      _dismissNotice();
      return;
    }
    final caret = controller.selection.baseOffset;
    final delta = n.typed.length - n.put.length;
    final before = controller.value;
    _keepAsTyped.add(n.keepKey);
    _lastFix = null;
    _hintAfterUndo(n.put != n.typed && n.put.toLowerCase() == n.typed.toLowerCase());
    _dismissNotice();
    controller.value = TextEditingValue(
      text: text.replaceRange(n.start, n.end, n.typed),
      selection: TextSelection.collapsed(offset: caret >= n.end ? caret + delta : caret),
    );
    onChanged(controller.text);
    _armRedo(undone: before, current: controller.value, key: n.keepKey);
    _scheduleSpellCheck(delay: const Duration(milliseconds: 10));
    _focus.requestFocus();
  }

  void _dismissNotice() {
    if (_notice == null && _noticeEntry == null) return;
    _notice = null;
    _noticeAt.value = null;
    try {
      _noticeEntry?.remove();
      _noticeEntry?.dispose();
    } catch (_) {}
    _noticeEntry = null;
    if (_noticeWatching) {
      _noticeWatching = false;
      controller.removeListener(_onNoticeText);
      app.canvas.removeListener(_onNoticeMoved);
      _focus.removeListener(_onNoticeFocus);
    }
    if (!_disposed && controller.fixedMarks.isNotEmpty) {
      controller.fixedMarks = const [];
    }
  }

  /// Check the text a session opens with, without waiting for a keystroke.
  void scheduleInitialSpellCheck() =>
      _scheduleSpellCheck(delay: const Duration(milliseconds: 50));

  // ── List keystrokes (list_editing.dart) ─────────────────────────────────
  //
  // Enter continues the list, Enter on an empty item leaves it, Tab nests and
  // Shift+Tab un-nests, Backspace at the start of an item unwraps it. Before
  // this the field had no key handling at all beyond Alt+X, so the single
  // most common thing anyone does while taking notes — bullet, Enter, Tab —
  // did nothing, and Tab actually left the text box.
  //
  // Intercepted here rather than in an input formatter because Tab never
  // reaches the field as text, and because the embedder composes a character
  // only for a key the framework reports UNHANDLED — which is what lets
  // `handled` suppress the newline the field would otherwise insert.

  /// Commit a programmatic edit the way a keystroke would: the field's own
  /// `onChanged` never fires for one, so the block would otherwise render the
  /// change and never save it.
  void _applyEdit(TextEditingValue next) {
    controller.value = next;
    onChanged(next.text);
    _scheduleSpellCheck(delay: const Duration(milliseconds: 10));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // Gate ONE of three (v0.20 B.2.6): while an inline equation holds the
    // keyboard, every keystroke that bubbles up here was already offered to
    // the equation and declined - it belongs to nobody else in this session.
    // Above the Alt+X check on purpose: Alt+X would otherwise rewrite the
    // code point at the HOST caret while the person is inside an equation.
    if (inlineChildFocused) return KeyEventResult.ignored;
    if (isAltXChord(event) && _applyAltX()) return KeyEventResult.handled;
    // A REPEAT counts. Holding Enter on `- item` fires one down event and
    // then repeats, and skipping those let the field insert plain newlines
    // between the handled ones — stranding a bare `- ` marker mid-run.
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final hw = HardwareKeyboard.instance;
    // **Ctrl+K — the chord everything else uses for a link.**
    //
    // Handled HERE rather than in the shell's global handler because this is
    // where the controller and its `onChanged` both are, and a link is an edit
    // to the buffer that has to be saved like any other. The shell's handler
    // runs first and passes on anything it does not claim, so a table cell —
    // whose own Shortcuts sit BELOW this node and therefore see the key before
    // it does — still gets to answer for itself.
    if ((hw.isControlPressed || hw.isMetaPressed) &&
        !hw.isAltPressed &&
        event.logicalKey == LogicalKeyboardKey.keyK) {
      final ctx = _lastContext;
      if (ctx != null && ctx.mounted) {
        unawaited(runLinkFlow(ctx, controller, pages: _linkablePages())
            .then((changed) {
          if (changed) onChanged(controller.text);
        }));
      }
      return KeyEventResult.handled;
    }
    // Out of the words of a shape, into a new one. Not on a Mac, where Cmd with
    // an arrow key goes to the end of the line.
    if (hw.isControlPressed &&
        !hw.isMetaPressed &&
        !hw.isAltPressed &&
        !hw.isShiftPressed &&
        defaultTargetPlatform != TargetPlatform.macOS &&
        app.blockById(app.editingBlockId ?? '')?.type == BlockType.shape &&
        _leaveWords(event, add: true)) {
      return KeyEventResult.handled;
    }
    // A chord is somebody else's (Ctrl+B, Ctrl+Enter, the canvas nudges).
    if (hw.isControlPressed || hw.isMetaPressed || hw.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final k = event.logicalKey;
    // **The OneNote-style pending caret** (owner: click the canvas, and
    // arrow keys should navigate the page). A block a click just opened
    // with nothing typed into it yet has no content for a caret to move
    // through, so a plain arrow key SLIDES THE BOX ITSELF around the page
    // instead — the exact thing Ctrl+arrow already does for a selected
    // block (`AppShell._nudge`), reused here via `app.navigateNudge`
    // without needing Ctrl, since there is no text caret for a plain arrow
    // to belong to yet. The first real keystroke clears
    // `pendingEmptyBlockId` (see `TextBlockView`'s `onChanged`), so this
    // never fires again once the person has actually started writing.
    if (!part &&
        !hw.isShiftPressed &&
        app.pendingEmptyBlockId == app.editingBlockId) {
      final nudge = app.navigateNudge;
      if (nudge != null) {
        final dx = switch (k) {
          LogicalKeyboardKey.arrowLeft => -1.0,
          LogicalKeyboardKey.arrowRight => 1.0,
          _ => 0.0,
        };
        final dy = switch (k) {
          LogicalKeyboardKey.arrowUp => -1.0,
          LogicalKeyboardKey.arrowDown => 1.0,
          _ => 0.0,
        };
        if ((dx != 0 || dy != 0) && nudge(dx, dy, fine: false)) {
          return KeyEventResult.handled;
        }
      }
    }
    // Writing over a shape without having gone into its words: the arrow keys
    // are the diagram's (`AppShell._canvasKeys`). Enter goes in.
    if (!part && app.flowThroughId != null) {
      if (k == LogicalKeyboardKey.arrowLeft ||
          k == LogicalKeyboardKey.arrowRight ||
          k == LogicalKeyboardKey.arrowUp ||
          k == LogicalKeyboardKey.arrowDown) {
        return KeyEventResult.ignored;
      }
      if (k == LogicalKeyboardKey.enter ||
          k == LogicalKeyboardKey.numpadEnter) {
        app.flowThroughId = null;
      }
    }
    if (!hw.isShiftPressed &&
        (app.blockById(app.editingBlockId ?? '')?.type.isFlow ?? false) &&
        _leaveWords(event, add: false)) {
      return KeyEventResult.handled;
    }
    // The caret crossing an equation steps INSIDE it, one step, from either
    // side (v0.20 B.4). Only a plain arrow: Shift+arrow selects OVER the
    // equation as a unit, which is its own correct behaviour (E.4).
    if (!hw.isShiftPressed && k == LogicalKeyboardKey.arrowLeft) {
      if (_enterMathAtEdge(fromRight: true)) return KeyEventResult.handled;
      if (_enterAtomAtEdge(fromRight: true)) return KeyEventResult.handled;
      return KeyEventResult.ignored;
    }
    if (!hw.isShiftPressed && k == LogicalKeyboardKey.arrowRight) {
      if (_enterMathAtEdge(fromRight: false)) return KeyEventResult.handled;
      if (_enterAtomAtEdge(fromRight: false)) return KeyEventResult.handled;
      return KeyEventResult.ignored;
    }
    final TextEditingValue? next;
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      next = hw.isShiftPressed
          ? handleListShiftEnter(controller.value)
          : handleListEnter(controller.value);
    } else if (k == LogicalKeyboardKey.tab) {
      // **Before the list engine**, which takes any line as one to indent —
      // so asking it first would mean never asking this at all. It declines
      // for a list line, for the start of a line and for a line that already
      // holds a table, which is exactly where indent and nesting belong.
      if (!hw.isShiftPressed && startInlineTable(onlyAfterText: true)) {
        return KeyEventResult.handled;
      }
      next = handleListTab(controller.value, outdent: hw.isShiftPressed);
      // Tab is ALWAYS consumed inside a text box, even when the engine
      // declines to change anything — Shift+Tab at the left margin, or Tab
      // on a list's first item, which has no parent to nest under. Falling
      // through returns `ignored`, and Flutter's focus traversal then moves
      // the caret out of the box entirely: the exact behaviour this handler
      // exists to remove, reappearing on the one keystroke that declines.
      if (next == null) return KeyEventResult.handled;
    } else if (k == LogicalKeyboardKey.backspace) {
      // Straight after an automatic fix, Backspace takes the fix back (and only
      // the fix): the word returns as typed and is not fixed again.
      if (!hw.isShiftPressed && _undoAutoFix()) return KeyEventResult.handled;
      // Backspace at an equation's right edge steps INSIDE it (v0.20 B.5) -
      // the default would eat the closing dollar nobody can see and revert
      // the whole equation to source, the exact defect class markerAwareDelete
      // exists to prevent for `**bold**`.
      if (!hw.isShiftPressed && _enterMathAtEdge(fromRight: true)) {
        return KeyEventResult.handled;
      }
      // The list unwrap first — it owns the start of a list item's body, which
      // is a different position from any marker edge.
      next = hw.isShiftPressed
          ? null
          : handleListBackspace(controller.value) ??
              controller.markerAwareDelete(controller.value, forward: false);
    } else if (k == LogicalKeyboardKey.delete) {
      // Delete at an equation's left edge is Backspace's mirror: step in.
      if (!hw.isShiftPressed && _enterMathAtEdge(fromRight: false)) {
        return KeyEventResult.handled;
      }
      // Delete has no list behaviour, only the marker edges. See
      // LiveMarkdownController.markerAwareDelete for why the default is wrong
      // now that the markers cannot be seen.
      next = hw.isShiftPressed
          ? null
          : controller.markerAwareDelete(controller.value, forward: true);
    } else {
      return KeyEventResult.ignored;
    }
    if (next == null) return KeyEventResult.ignored;
    _applyEdit(next);
    return KeyEventResult.handled;
  }

  bool _disposed = false;

  /// Set by the host from app state; a plain field so the session doesn't need
  /// a reference to AppState.
  bool spellCheckEnabled = true;

  @override
  TextEditingController? get commandController => controller;

  @override
  Offset? pendingCaretGlobal;

  @override
  String get text => controller.text;

  @override
  set text(String value) {
    if (controller.text != value) controller.text = value;
  }

  @override
  bool get canTakeRemote {
    if (_disposed || inlineChildFocused) return false;
    final composing = controller.value.composing;
    return !(composing.isValid && !composing.isCollapsed);
  }

  /// Through `value`, never `text`: `text` resets the selection and the
  /// composing range, which is the caret jump this exists to avoid.
  @override
  void takeRemoteText(String value) {
    final was = controller.value;
    final splice = spliceBetween(was.text, value);
    if (splice == null) return;
    int at(int o) => o < 0 ? o : mapThroughSplice(splice, o);
    final sel = was.selection;
    controller.value = TextEditingValue(
      text: value,
      selection: sel.isValid
          ? sel.copyWith(
              baseOffset: at(sel.baseOffset), extentOffset: at(sel.extentOffset))
          : sel,
    );
  }

  /// Reach the live [EditableTextState] that owns our focus node.
  ///
  /// **Upwards, and that is the whole trick.** `EditableText.build` wraps its
  /// content in `Focus(focusNode: widget.focusNode, …)` — the Focus is built
  /// *inside* EditableText — so the node's context sits BELOW the state, and
  /// walking down from it can never find it. Searching downwards silently
  /// returned null every time, which is why the caret kept landing at the end
  /// of the block: with no offset to place, `EditableText` fell through to
  /// `_adjustedSelectionWhenFocused`, whose documented behaviour is "place
  /// cursor at the end if the selection is invalid when we receive focus".
  ///
  /// This is the one place the engine leans on Flutter's internal widget
  /// composition, which is why every caller treats a null answer as "don't
  /// know" rather than an error.
  @override
  bool pasteFromClipboard() {
    final st = _editableState();
    if (st == null) return false;
    // The field's own paste action: formatters, undo and selection handling
    // as though the keystroke had reached it (see the base declaration).
    st.pasteText(SelectionChangedCause.keyboard);
    return true;
  }

  EditableTextState? _editableState() {
    final ctx = _focus.context;
    // `mounted` is load-bearing: an ancestor walk from a deactivated element
    // asserts, and this runs from a post-frame callback that can fire after
    // the block has been rebuilt out from under us.
    if (ctx == null || !ctx.mounted) return null;
    EditableTextState? found;
    ctx.visitAncestorElements((e) {
      if (e is StatefulElement && e.state is EditableTextState) {
        found = e.state as EditableTextState;
        return false;
      }
      return true;
    });
    return found;
  }

  /// **Known imprecision, by construction.** The point comes from a click on
  /// the READ-ONLY view, where Markdown markers are gone, and is resolved
  /// against the EDIT view, where they are present (dimmed, or collapsed to a
  /// hairline). On a plain line the two layouts are identical and the caret
  /// lands exactly where you clicked; on a line with markers it can be off by
  /// their width. Every live-Markdown editor has this, and the alternative —
  /// teaching `MarkdownView` to report source offsets — is a much larger piece
  /// of machinery than the error justifies. Worth knowing before someone files
  /// it as the "caret at the end" bug again; that one was a different thing
  /// entirely (see [_editableState]).
  @override
  int? offsetAtGlobal(Offset globalPosition) {
    final st = _editableState();
    if (st == null) return null;
    try {
      final r = st.renderEditable;
      if (!r.hasSize) return null;
      return r.getPositionForPoint(globalPosition).offset;
    } catch (_) {
      // No layout yet, or the field went away between frames.
      return null;
    }
  }

  /// Whether the caret is as far [way] as the words go. Never while letters
  /// are being put together, when the arrow keys pick from a list.
  bool _leaveWords(KeyEvent event, {required bool add}) {
    final way = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => FlowSide.left,
      LogicalKeyboardKey.arrowRight => FlowSide.right,
      LogicalKeyboardKey.arrowUp => FlowSide.top,
      LogicalKeyboardKey.arrowDown => FlowSide.bottom,
      _ => null,
    };
    final leave = app.leaveWords;
    if (part ||
        app.flowThroughId != null ||
        way == null ||
        leave == null ||
        !_noMoreWords(way)) {
      return false;
    }
    // One held down stops at the end of them.
    if (event is KeyDownEvent) leave(way, add: add);
    return true;
  }

  bool _noMoreWords(FlowSide way) {
    final v = controller.value, sel = v.selection;
    if (!sel.isValid ||
        !sel.isCollapsed ||
        v.composing.isValid && !v.composing.isCollapsed) {
      return false;
    }
    if (way == FlowSide.left) return sel.start == 0;
    if (way == FlowSide.right) return sel.end == v.text.length;
    final r = _editableState()?.renderEditable;
    if (r == null || !r.hasSize) return false;
    double line(int at) => r.getLocalRectForCaret(TextPosition(offset: at)).center.dy;
    final end = way == FlowSide.top ? 0 : v.text.length;
    return (line(sel.start) - line(end)).abs() < 2;
  }

  @override
  Rect? caretRectGlobal() {
    // **The follower stands down while an inline child has the keyboard.**
    //
    // Two reports, one week, same feature. First: the view chased the
    // PARAGRAPH's stale caret while a cell was being typed into, so the page
    // yanked about on every letter. Answering with the cell's own caret
    // instead fixed the aim and made the outcome worse — *"when i added a new
    // row it did it and kicked the carret out, however then if i tried to
    // navigate back into that bottom row either by arrows or clicking into it,
    // it would just kick me out again."*
    //
    // Which is the honest lesson: the aim was never the problem. Getting it
    // RIGHT is what turned "no scroll, because the paragraph's caret happened
    // to be comfortable" into "a real scroll", and a canvas moving under a
    // table takes the caret with it. I could not reproduce that in a test —
    // not with a link in a cell, not with a row made low on a tall page, not
    // with the scroll genuinely running — so I am not going to keep guessing
    // at it from inside the thing it breaks.
    //
    // So: no scroll at all while a cell holds the keyboard. The cost is that
    // typing into a cell near the bottom of the window does not bring itself
    // into view, which is exactly what v1.0.0 did, because a table was a block
    // and there was no cell to follow. The gain is a table that can be typed
    // in.
    //
    // The rect itself was easy and is not kept: the focused descendant's own
    // `EditableText`, found from `FocusManager.instance.primaryFocus` — whose
    // `Focus` sits INSIDE the `EditableText` that knows where the caret is, so
    // `findAncestorStateOfType` reaches it. Written down rather than left in
    // the file, because code nothing calls is not a head start.
    if (inlineChildFocused) return null;
    final st = _editableState();
    if (st == null) return null;
    try {
      final r = st.renderEditable;
      if (!r.hasSize) return null;
      final sel = controller.selection;
      if (!sel.isValid) return null;
      final local = r.getLocalRectForCaret(
          TextPosition(offset: sel.extentOffset, affinity: sel.affinity));
      return local.shift(r.localToGlobal(Offset.zero));
    } catch (_) {
      // No layout yet, or the field went away between frames — the same
      // degradation offsetAtGlobal makes, for the same reasons.
      return null;
    }
  }

  @override
  void setSelection(int base, int extent) {
    final n = controller.text.length;
    controller.selection = TextSelection(
      baseOffset: base.clamp(0, n),
      extentOffset: extent.clamp(0, n),
    );
  }

  @override
  Widget build(BuildContext context, TextSurface s) {
    controller.dark = s.dark;
    // The only handle a session — which is not a widget — has on an Overlay,
    // for the inline equation editor to anchor itself in.
    _lastContext = context;
    // Focus is claimed post-frame: the host decides *that* a block is being
    // edited, but the field only exists after this build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_focus.context == null) return;
      // Place the caret where the click landed BEFORE taking focus.
      // EditableText's focus handler only overwrites an INVALID selection, so
      // setting a valid one first survives — and without this the caret always
      // jumped to the END of the block, so clicking into the middle of a
      // paragraph put you somewhere else.
      final want = pendingCaretGlobal;
      if (want != null) {
        pendingCaretGlobal = null;
        final at = offsetAtGlobal(want);
        if (at != null && _pickPictureAt(at, want)) {
          // A click on a picture selects it, on the first click as on any
          // other: the box was closed, so its own tap never ran.
        } else if (at != null) {
          controller.selection = TextSelection.collapsed(offset: at);
          // The first click into a block that was not being edited comes
          // through here rather than through `InlineMathAtom`'s own tap — a
          // closed block draws read-only Markdown, with no equation widget
          // to click on yet, so this is the only place left that knows
          // where the click actually landed. Tried in order: a click that
          // resolved to somewhere INSIDE a run opens it wherever that is;
          // one that resolved to exactly its trailing seam only opens it
          // when the seam is unambiguous (see _enterMathOnTapAtLineEnd).
          if (!_enterMathOnFirstClickInside(at, want)) {
            _enterMathOnTapAtLineEnd(tapGlobal: want);
          }
        }
      }
      // **Unless an inline child has it**, or is in the middle of taking it.
      // This runs after every build, and its job is to claim the keyboard for
      // a block that has just been opened for editing. A table rebuilding its
      // cells looks exactly like that for one frame — nothing focused inside
      // a field that is being edited — and claiming it there is how the caret
      // ended up beside a table instead of in the row that had just been made.
      //
      // **And unless somebody else's field is being typed into.** Running
      // after every build makes this a standing claim rather than the one-off
      // it reads as, and the running app rebuilds constantly — so clicking
      // into the "evaluate at value" field put the caret there and the next
      // rebuild took it straight back: *"it will move the caret into it as if
      // it was going to edit it, but then it will just dispear from it and
      // the other box never looses focus."*
      //
      // A `BlockType.substitute` is not in `_editableType`, so tapping its
      // field never makes it the editing block and this paragraph stays the
      // editing block — which is why being the editing block is not the test.
      // The test is whether the keyboard is actually going spare.
      if (!_focus.hasFocus && !inlineChildFocused && _keyboardIsGoingSpare) {
        _focus.requestFocus();
      }
    });
    return Padding(
      padding: s.inset,
      child: Focus(
        // Chords are intercepted above the field so they run before the
        // character would be typed — the embedder only composes text for a
        // key the framework reported unhandled. Returning `ignored` when no
        // rule applies keeps every other key available to whoever wants it.
        onKeyEvent: _onKey,
        child: LayoutBuilder(builder: (context, cons) {
          // The hanging indent for wrapped list lines has to know the width
          // the field's paragraph will be laid out at, and it has to know it
          // in the SAME frame or a resize would draw the indent against last
          // frame's wrap points — a gap in the middle of a line, which is far
          // worse than no indent. LayoutBuilder builds its child during
          // layout, so this assignment lands before `buildTextSpan` runs.
          // A plain field, never a notifying setter: this runs inside layout.
          controller.layoutWidth = cons.maxWidth.isFinite
              ? cons.maxWidth - kEditorCaretMargin
              : null;
          return _field(context, s);
        }),
      ),
    );
  }

  /// **On a Mac (and the web), `readOnly` would take the keyboard, not give it
  /// away.**
  ///
  /// Everywhere else a read-only field drops its keyboard connection, which is
  /// what [_field] relies on to hand the keyboard to a card, a cell or an
  /// equation inside this paragraph. On macOS and the web Flutter keeps a
  /// read-only field connected, so its text can be selected through the
  /// system (`EditableTextState._shouldCreateInputConnection`), and on those
  /// two it also RECONNECTS a read-only field that has focus every time it is
  /// rebuilt (`didUpdateWidget`: `oldWidget.readOnly && _hasFocus`, with no
  /// look at the new value). This paragraph "has focus" while anything inside
  /// it does, and it is rebuilt whenever the card in it changes. So: the first
  /// letter reached the card, the paragraph was rebuilt, took the keyboard,
  /// and every letter after that went to a read-only field and vanished, while
  /// Arrows and Backspace (key events, which follow the focus) still worked.
  /// *"i can only type one character at a time ... it doesnt register any key
  /// presses"*, on a 2014 MacBook Air, 28 November 2026.
  ///
  /// There, read-only is not set at all. It never closed the connection there
  /// in the first place, so nothing is lost; the caret and the keys are still
  /// switched off by [inlineChildFocused] (`showCursor`, `_onKey`), and the
  /// paragraph's own connection only comes back when it asks for the focus
  /// itself.
  static bool get _readOnlyKeepsKeyboard =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.macOS;

  Widget _field(BuildContext context, TextSurface s) => ListenableBuilder(
      // The host keeps focus while an inline equation is edited (the field is
      // its focus DESCENDANT), so without this the paragraph blinks a second
      // caret right next to the equation's own.
      // `_focus` itself is in here because [inlineChildFocused] now asks it:
      // a node is notified when it stops being the primary focus and when it
      // becomes it again, which is precisely when this field's caret, its key
      // handling and its keyboard have to change hands.
      listenable: Listenable.merge([_focus, _mathFocus, _atomFocus]),
      builder: (context, _) {
        return _textField(
            context, s, inlineChildFocused && !_readOnlyKeepsKeyboard);
      });

  Widget _textField(BuildContext context, TextSurface s, bool readOnly) =>
      TextField(
      controller: controller,
      focusNode: _focus,
      textAlign: s.align,
      // Fires ONCE, after the caret has been placed, and never for a tap
      // that landed on the equation itself (that one is the atom's own
      // gesture, which wins the arena). See [_enterMathOnTapAtLineEnd].
      onTap: () {
        // **A tap on the sentence is a tap OUT of the table.**
        //
        // `EditableText.requestKeyboard` asks for focus only when the field
        // does NOT already have it — and a host's `FocusNode.hasFocus` is
        // true the whole time a cell holds the keyboard, because the cell is
        // its descendant. So the paragraph never asked, the cell kept the
        // caret, and clicking back into the sentence did nothing at all.
        //
        // Nothing else needs doing here: the tap has already put the
        // paragraph's own caret where it landed.
        if (_focus.hasFocus && !_focus.hasPrimaryFocus) {
          _focus.requestFocus();
        }
        _enterMathOnTapAtLineEnd();
      },
      showCursor: !inlineChildFocused,
      // **And the keyboard itself, not only the caret.**
      //
      // A cell is a real `TextField` nested inside this one, and a nested
      // `EditableText` does not make its host give anything up: the host's
      // `FocusNode.hasFocus` stays TRUE while a descendant holds the primary
      // focus, so as far as the host is concerned it is still the field being
      // typed into and it holds its platform text-input connection open. Two
      // clients, one keyboard, and which one the next character reaches is
      // then a question of attach ORDER — which nothing here controls.
      //
      // `readOnly` closes that connection (`_shouldCreateInputConnection` in
      // EditableText), and reopens it when the cell hands the keyboard back.
      // This is the third gate, after the key handler and the caret: the
      // first two decide who ACTS on a keystroke, and this one decides who
      // receives it at all.
      // Not on a Mac or the web, where it does the opposite: see
      // [_readOnlyKeepsKeyboard].
      readOnly: readOnly,
      maxLines: null,
      style: s.baseStyle,
      // NON-FORCED strut, explicitly. TextField's default when none is
      // given is `StrutStyle.fromTextStyle(style, forceStrutHeight: true)`,
      // and a forced strut makes every line box EXACTLY the base height —
      // per-span metrics are discarded, so the controller's 22px heading
      // style was being measured and then thrown away. That is most of why
      // "the text slightly compresses during editing": headings physically
      // could not be taller than a body line. Non-forced keeps the strut as
      // a minimum (empty and marker-only lines hold their height) while a
      // taller span grows its line, same as the read renderer.
      strutStyle:
          StrutStyle.fromTextStyle(s.baseStyle, forceStrutHeight: false),
      cursorColor: Theme.of(context).colorScheme.primary,
      inputFormatters: [
        const WrapSelectionFormatter(),
        // Maths pasted into a paragraph arrives as maths. See the file
        // header for why this is a formatter and not a key handler.
        const MathPasteFormatter(),
        // Ctrl+B et al with nothing selected queue a style rather than
        // touching existing text (AppState.wrapSelection) — this is what
        // makes the queue real: it wraps the very next thing typed.
        _PendingStyleFormatter(app, s.block.id),
        // LAST, and it has to be: the formatter above is what turns "bold"
        // into `**bold**` with the caret parked inside the closing markers,
        // and this one is what stops the very next space from taking that
        // apart in front of the person. It needs to see the wrapped text.
        EmphasisGuardFormatter(app, s.block.id),
        // After everything else, on the text as it will actually be: a
        // certain typo or a missing capital, fixed as the word is finished.
        // English only; see auto_writing.dart.
        AutoWritingFormatter(
          enabled: () => app.writingDialect != null,
          autoCorrect: () => app.autoCorrectEnabled,
          autoCapitalize: () => app.autoCapitalizeEnabled,
          correct: (w) {
            // A list of spellings that are wrong in every context, not the
            // checker's nearest word: see autocorrect_table.dart.
            if (app.writingDialect == null ||
                learnedWords.contains(w.toLowerCase())) {
              return null;
            }
            return autocorrectFor(w);
          },
          keep: _keepAsTyped,
          onFix: (f) {
            _lastFix = f;
            if (f.isCapital) app.hints.chance(kHintCapitals);
            // Ctrl+Z straight after this takes back just this fix.
            app.autoFixUndo = _undoAutoFix;
            // And a marker under the word says it was changed, with a way back
            // for as long as it is still fresh.
            _noticeFix(f);
          },
        ),
      ],
      decoration: InputDecoration(
        isDense: true,
        // Zero, not the dense default: InputDecorator otherwise adds 8px
        // of vertical padding that the read renderer does not have, so
        // every block grew 8px on entering edit and shrank back on exit.
        // The block's own inset already provides the breathing room.
        contentPadding: s.align == TextAlign.start
            ? EdgeInsets.zero
            : EdgeInsets.only(left: kCentredInset.left),
        border: InputBorder.none,
        // The rest of the borderless set, because the themed
        // InputDecorationTheme's enabledBorder would otherwise win over
        // this one and put an outline round every text block.
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        hintText: s.hintText,
        hintStyle:
            TextStyle(color: context.surfaces.textDisabled, fontSize: 13),
      ),
      // Spell suggestions on right-click. Flutter's own spell-check menu
      // is unreachable here (see spell/spell_checker.dart for why), so the
      // corrections are spliced into the standard adaptive menu instead of
      // replacing it — cut/copy/paste must keep working.
      contextMenuBuilder: (context, editable) {
        // **One menu, not two.** `MathField` answers the right button on a
        // raw `Listener`, which never enters the gesture arena — so the same
        // press also opened the paragraph's cut/copy/paste toolbar over the
        // top of the answer's own menu, offering actions that act on the
        // SENTENCE. A block equation has no such second menu; this is the
        // same rule, stated the same way as the caret is two lines up.
        if (inlineChildFocused) return const SizedBox.shrink();
        final items = [...editable.contextMenuButtonItems];
        final extra = _spellMenuItems(context, editable);
        // A shape is written in most of the time it is chosen: what a right
        // click is for there is the diagram, unless a word needs mending.
        final box = app.blockById(blockId);
        if (box != null && box.type.isFlow && extra.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!editable.mounted) return;
            final at = editable.contextMenuAnchors.primaryAnchor;
            editable.hideToolbar();
            showBlockMenu(editable.context, app, box, at, writing: editable);
          });
          return const SizedBox.shrink();
        }
        final picture = _pictureMenuItems(context, editable);
        final link = _linkMenuItems(context, editable);
        // The block menu's clothes, so the two menus a right-click can
        // produce are one object with two contents — see
        // [onoteTextContextMenu].
        return onoteTextContextMenu(
            context, editable, [
          ...picture,
          ...link,
          ...extra,
          ...items,
          ..._caseMenuItems(context, editable),
          ..._diagramMenuItems(context, editable),
        ],
            suggestions: _suggestionItems);
      },
      onChanged: (v) {
        onChanged(v);
        _typed = true;
        _scheduleSpellCheck();
      });

  /// **"Save image as…" for a picture sitting IN the sentence.**
  ///
  /// The block menu offers this for a picture that is a block of its own, and
  /// that covers the rarer shape: a drop only makes a block when it misses
  /// every text box. Ctrl+V at the caret, a drop onto a box and Insert ▸ Image
  /// all splice `![](sha256:…)` into a paragraph instead, and for those the
  /// picture is characters in THIS field — so this menu is the only one that
  /// can see it, and the right-click that opens this menu has already put the
  /// caret on it.
  ///
  /// Empty when the caret is not on a picture, which is nearly always, so the
  /// menu looks exactly as it always did.
  List<ContextMenuButtonItem> _pictureMenuItems(
      BuildContext context, EditableTextState editable) {
    final ref = _pictureUnderMenu(editable);
    if (ref == null) return const [];
    return [
      ContextMenuButtonItem(
        label: L.of(context).menuSavePicture,
        onPressed: () {
          editable.hideToolbar();
          // An in-flow reference records no mime — it is the hash and nothing
          // else — so the name is worked out from the bytes themselves.
          unawaited(savePictureBytes(
            context,
            app.blob(ref.hash),
            notHereYet: L.of(context).pictureNotHere,
          ));
        },
      ),
    ];
  }

  /// **The picture this menu is about**, which is the one the pointer is on
  /// rather than the one the caret happens to be beside.
  ///
  /// The owner: *"To be able to save an image, i need to be both in editing
  /// mode and have the cursor on the image… while in editing but with the
  /// cursor else where should bring up the option to save the image."*
  ///
  /// The caret was the only thing asked, on the reasoning that a right-click
  /// in a text field puts the caret where you clicked. It does — unless what
  /// you clicked is a picture, because a picture is a `WidgetSpan` with its
  /// own resize grip and its own gestures, and the field never sees the
  /// press. So the click position is resolved to a text offset directly, and
  /// the caret is consulted only as a fallback for a menu opened from the
  /// keyboard.
  ({int start, int end, String hash})? _pictureUnderMenu(
      EditableTextState editable) {
    final text = controller.text;
    final at = editable.contextMenuAnchors.primaryAnchor;
    final hit = editable.renderEditable.getPositionForPoint(at);
    final under = pictureRefAt(text, hit.offset.clamp(0, text.length));
    if (under != null) return under;
    final sel = controller.selection;
    if (!sel.isValid) return null;
    return pictureRefAt(text, sel.baseOffset.clamp(0, text.length));
  }

  /// Every other page in this notebook, for the dialog's "or link to a page"
  /// half. Empty is a perfectly good answer — the section simply does not
  /// appear — which is what a brand-new notebook shows.
  List<PageChoice> _linkablePages() => pageChoices(app);

  /// **"Edit link…", and only when there is a link to edit.**
  ///
  /// The owner: *"rightclicking the link should also give me an option to edit
  /// link, which brings up the same popup. That option should not appear if i
  /// have not already linked text."* `linkSiteAt` answers both halves — it
  /// reports an EDIT only when the caret is inside an existing link — so the
  /// condition here and the behaviour of Ctrl+K cannot drift apart.
  List<ContextMenuButtonItem> _linkMenuItems(
      BuildContext context, EditableTextState editable) {
    final site = linkSiteAt(controller.text, controller.selection);
    if (!site.ok || !site.isEdit) return const [];
    return [
      ContextMenuButtonItem(
        label: L.of(context).linkTitleEdit,
        onPressed: () {
          editable.hideToolbar();
          unawaited(
              runLinkFlow(context, controller, pages: _linkablePages())
                  .then((changed) {
            if (changed) onChanged(controller.text);
          }));
        },
      ),
      // **The other direction of the window/link pair.**
      //
      // The owner, having asked for a page window to be turnable into a link:
      // *"The option for the reverse should also be there when right clicking
      // a page link."* Which is right — they are the same intention at two
      // sizes, and you only find out which one you wanted by looking at it.
      //
      // Only for a PAGE link. `site.wiki` is recorded rather than guessed from
      // the target, because a page id is opaque and a guess about somebody's
      // data is a bug waiting for the one id that breaks it. A web address has
      // no window to become.
      // Not from a card's side: the window would go below the box, leaving
      // the card's words without the link they were written around.
      if (!part && site.wiki && (site.url?.isNotEmpty ?? false))
        ContextMenuButtonItem(
          label: L.of(context).menuShowAsWindow,
          onPressed: () async {
            editable.hideToolbar();
            // A page with a passcode asks for it first (bug 33).
            if (!await confirmWindowOnto(context, app, site.url!) ||
                !context.mounted) {
              return;
            }
            _showLinkAsWindow(site);
          },
        ),
    ];
  }

  /// Take the link out of the sentence and put a window below the box.
  ///
  /// Below rather than in place, because a window is a block and a link is
  /// some words: there is nowhere in a line of prose to put one. The host box
  /// keeps everything else that was written in it.
  void _showLinkAsWindow(LinkSite site) {
    final host = app.blockById(blockId);
    final pageId = site.url;
    if (host == null || pageId == null || app.node(pageId) == null) return;
    app.pushUndo();
    final next = controller.text.replaceRange(site.start, site.end, '');
    controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: site.start),
      composing: TextRange.empty,
    );
    onChanged(next); // a programmatic edit never fires the field's onChanged
    final at = app.belowBlock(host);
    final made = app.addBlock(Block(
      type: BlockType.embed,
      x: at.dx,
      y: at.dy,
      w: 380,
      content: PortalRef.contentFor(pageId),
    ));
    app.select(made.id);
  }

  /// The rows of the last spelling or grammar menu that are corrections, so the
  /// menu can set them apart from Cut, Copy and Paste.
  final Set<ContextMenuButtonItem> _suggestionItems = {};

  /// How many corrections one menu offers. More than this is a list to read
  /// rather than a quick fix, and the best are first.
  static const int _kMenuSuggestions = 5;

  /// Correction items for the word under the caret, plus "Add to dictionary".
  /// Empty when the click didn't land on a misspelling — the menu then looks
  /// exactly as it always did.
  List<ContextMenuButtonItem> _spellMenuItems(
      BuildContext context, EditableTextState editable) {
    _suggestionItems.clear();
    final text = controller.text;
    // **The word the pointer is on, not the one the caret was last left in.**
    // A right-click does not always move the caret before the menu is built
    // (the field may not even have focus yet), so asking the caret meant the
    // first right-click on a misspelling offered nothing but Paste and Select
    // all until the word had been left-clicked. The menu's own anchor is where
    // the press happened; the caret is only the answer for a menu opened from
    // the keyboard, where the two are the same place.
    int at;
    try {
      final anchor = editable.contextMenuAnchors.primaryAnchor;
      at = editable.renderEditable
          .getPositionForPoint(anchor)
          .offset
          .clamp(0, text.length);
    } catch (_) {
      final sel = controller.selection;
      if (!sel.isValid) return const [];
      at = sel.baseOffset.clamp(0, text.length);
    }

    /// Is this finding still true of the text as it is now? The marks are from
    /// the last check, which can be a moment behind the keyboard; a fix spliced
    /// in at stale offsets would damage the note, so a finding that no longer
    /// matches the characters it points at is not offered.
    bool current(TextFinding f) =>
        f.start >= 0 &&
        f.end <= text.length &&
        f.start < f.end &&
        text.substring(f.start, f.end) == f.word;

    void replaceRange(TextRange range, String replacement) {
      final next = text.replaceRange(range.start, range.end, replacement);
      controller.value = controller.value.copyWith(
        text: next,
        selection:
            TextSelection.collapsed(offset: range.start + replacement.length),
        composing: TextRange.empty,
      );
      onChanged(next); // a programmatic edit doesn't fire the field's onChanged
      _scheduleSpellCheck(delay: const Duration(milliseconds: 10));
      editable.hideToolbar();
    }

    List<ContextMenuButtonItem> spellingItems(
        TextRange range, String word, List<String> fixes) {
      final picks = [
        for (final s in WritingChecker.suggestionsFor(word, fixes: fixes)
            .take(_kMenuSuggestions))
          ContextMenuButtonItem(
              label: s.isEmpty ? L.of(context).reviewRemove : s,
              onPressed: () => replaceRange(range, s)),
      ];
      _suggestionItems.addAll(picks);
      return [
        ...picks,
        ContextMenuButtonItem(
          label: L.of(context).reviewAddToDictionary,
          onPressed: () {
            learnWord(word);
            _scheduleSpellCheck(delay: const Duration(milliseconds: 10));
            editable.hideToolbar();
          },
        ),
      ];
    }

    if (spellCheckEnabled) {
      // A misspelling under the caret (spelling wins over grammar on the same
      // words, as the underline does).
      for (final f in _spellingFindings) {
        if (at >= f.start && at <= f.end && current(f)) {
          return spellingItems(
              TextRange(start: f.start, end: f.end), f.word, f.fixes);
        }
      }
    }

    // A grammar finding: say what is wrong, then offer the fixes.
    for (final f in _grammarFindings) {
      if (at >= f.start && at <= f.end && current(f)) {
        final range = TextRange(start: f.start, end: f.end);
        return [
          // The reason, shown as a disabled row so it reads as a label.
          if (f.message.isNotEmpty)
            ContextMenuButtonItem(label: f.message, onPressed: null),
          for (final fix in f.fixes.toSet().take(_kMenuSuggestions))
            ContextMenuButtonItem(
                label: fix.isEmpty ? L.of(context).reviewRemove : fix,
                onPressed: () => replaceRange(range, fix)),
        ]..forEach((i) {
            if (i.onPressed != null) _suggestionItems.add(i);
          });
      }
    }

    // The old word list, but ONLY when it is the one doing the checking (no
    // native checker). When the native one is in charge, a word it accepts
    // must not get a "misspelled" menu because the old list has never heard of
    // it.
    if (!OnoteText.available && spellCheckEnabled) {
      final checker = SpellChecker.loaded;
      final range = checker?.misspelledAt(text, at);
      if (range != null) {
        return spellingItems(range, text.substring(range.start, range.end),
            const []);
      }
    }
    return const [];
  }

  /// Highlighted numbers or a list, drawn. Only there when something fits.
  List<ContextMenuButtonItem> _diagramMenuItems(
      BuildContext context, EditableTextState editable) {
    final sel = controller.selection;
    if (!sel.isValid || sel.isCollapsed || app.blockById(blockId) == null) {
      return const [];
    }
    final text = sel.textInside(controller.text);
    if (!wordsFit(text)) return const [];
    return [
      ContextMenuButtonItem(
        label: L.of(context).insertDiagram,
        onPressed: () {
          editable.hideToolbar();
          unawaited(diagramFromWords(editable.context, app, blockId, text));
        },
      ),
    ];
  }

  /// **"Change case"** for selected text: the same change as Ctrl+Shift+U
  /// (see `changeCase`), for anyone who looks in the menu first. Only with
  /// a selection; the shortcut also takes the word at the caret.
  List<ContextMenuButtonItem> _caseMenuItems(
      BuildContext context, EditableTextState editable) {
    final sel = controller.selection;
    if (!sel.isValid || sel.isCollapsed) return const [];
    final edit = changeCase(controller.text, sel.start, sel.end);
    if (edit == null) return const [];
    return [
      ContextMenuButtonItem(
        label: L.of(context).menuChangeCase,
        onPressed: () {
          controller.value = controller.value
              .copyWith(text: edit.text, composing: TextRange.empty);
          onChanged(edit.text);
          editable.hideToolbar();
        },
      ),
    ];
  }

  /// Convert the code point at the caret (or the selection) in place. Returns
  /// false when nothing applied, so the keystroke can fall through.
  bool _applyAltX() {
    final edit = applyAltX(controller.text, controller.selection);
    if (edit == null) return false;
    controller.value = controller.value.copyWith(
      text: edit.text,
      selection: edit.selection,
      composing: TextRange.empty,
    );
    // The field's own onChanged doesn't fire for a programmatic edit, so the
    // host has to be told or the change would never be persisted.
    onChanged(edit.text);
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    _hideDrop();
    _dropAt.dispose();
    _dismissNotice();
    _noticeAt.dispose();
    // The one exit path runs even on teardown, so Alt+= followed by clicking
    // a different block cannot leave an empty `$$` in the note.
    closeInlineMath(MathExit.done, reposition: false);
    EquationSourcePanel.dismiss();
    _lastContext = null;
    if (_watchingCaret) controller.removeListener(_onCaretMoved);
    _spellDebounce?.cancel();
    controller.removeListener(_maybeCloseOnCaretExit);
    controller.removeListener(_maybeCancelPendingStyle);
    controller.removeListener(app.ensureCaretVisible);
    controller.dispose();
    _focus.dispose();
    _mathFocus.dispose();
    _atomFocus.dispose();
  }
}
