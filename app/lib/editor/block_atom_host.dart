import 'package:flutter/foundation.dart' show Uint8List;
import '../ui/diagram_from.dart';
import 'package:flutter/widgets.dart';

import '../model/inline_atom.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import 'card_view.dart';
import 'code_cell.dart';
import 'inline_atom_view.dart';

/// **The bridge between an inline atom and the note it lives in.**
///
/// `InlineAtomHost` deliberately knows nothing about `Block` or `AppState`, so
/// that the widgets below it can be built and tested with no app at all. This
/// is the one file that joins the two, and both the read view and the editing
/// session build their host through it — a second copy would be a second
/// answer to what saving a cell means.
///
/// **Nothing here captures a `Block`.** An undo or a sync pull rebuilds the
/// page's blocks from JSON, and an atom widget outlives that: it is
/// constructed once per id and handed back unchanged for as long as its id is
/// unchanged. A captured block would quietly become a detached object that
/// accepts writes nobody will ever see again.
InlineAtomHost blockAtomHost(
  AppState app,
  String blockId, {
  required bool editable,
  void Function(bool holding)? onKeyboard,
  void Function(String id)? onExit,
  void Function(String id, int row, int col)? onOpen,
  void Function(double total)? onNeedWidth,
}) =>
    InlineAtomHost(
      atoms: () {
        final b = app.blockById(blockId);
        return b == null ? const {} : InlineAtom.allIn(b.content);
      },
      write: (id, content, {required bool pushUndo}) {
        final b = app.blockById(blockId);
        if (b == null) return;
        if (pushUndo) app.pushUndo();
        final was = InlineAtom.allIn(b.content)[id];
        InlineAtom.putIn(
            b.content,
            InlineAtom(
                id: id, type: was?.type ?? 'table', content: content));
        b.updatedAt = nowMs();
        app.markDirty();
      },
      editable: editable,
      // The app itself: an undo, a sync pull or the same note open in a
      // second view all announce themselves this way, and an atom that did
      // not listen would show yesterday's table until its text happened to
      // move.
      revision: app,
      onKeyboard: onKeyboard,
      onExit: onExit,
      onOpen: onOpen,
      onNeedWidth: onNeedWidth,
      // The page's own stack, reached from inside a cell when the cell's own
      // history has nothing left — which is how Ctrl+Z takes back a row.
      undo: app.undo,
      redo: app.redo,
      diagram: (context, id, cells) => diagramFromTable(
          context, app, (block: blockId, atom: id), cells),
      // A page link in a cell follows, the same as one in the sentence
      // around it.
      onWikiLink: app.openWikiLink,
      // A card is written where it sits only from the live editor: the read
      // view has no keyboard to hand over.
      cardWriter: !editable
          ? null
          : (id, {required startOnBack, required minHeight, required onDone}) =>
              InlineCardWriter(
                app: app,
                blockId: blockId,
                atomId: id,
                startOnBack: startOnBack,
                minHeight: minHeight,
                onDone: onDone,
                onKeyboard: onKeyboard,
                onExit: onExit,
              ),
      resolveImage: (src) {
        if (app.notebookId == null || !src.startsWith('sha256:')) return null;
        return app.blob(src);
      },
      codeView: codeViewFor(app),
      add: !editable
          ? null
          : (a) {
              final b = app.blockById(blockId);
              if (b != null) InlineAtom.putIn(b.content, a);
            },
      takeCardWrite: !editable
          ? null
          : (id) => app.takePendingCardWrite(blockId, id),
      // The box is only being read: the pencil opens it and the card.
      openCard: editable || app.notebookIsReadOnly(app.notebookId ?? '')
          ? null
          : (id, back) => app.writeCard(blockId, id, back: back),
      takeInitialCell: (id) => app.takePendingAtomCell(blockId, id),
      // Read fresh each time the dialog opens: a page added or renamed since
      // the block was mounted must be in the list, and this widget is built
      // once per atom id and then kept.
      linkPages: () => [
            for (final p in app.pages)
              if (p.id != app.pageId) (id: p.id, title: p.title)
          ],
      rememberCell: (id, row, col) {
        app.pendingAtomCell =
            (blockId: blockId, atomId: id, row: row, col: col);
        // Good for THIS frame only. A table that is being rebuilt mounts
        // again within it and takes the note; one that is being closed does
        // not, and the note must not survive to surprise whoever opens the
        // block next.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final p = app.pendingAtomCell;
          if (p != null && p.blockId == blockId && p.atomId == id) {
            app.pendingAtomCell = null;
          }
        });
      },
    );

/// Keep a block's payloads and its references in step after the text changed.
///
/// Returns true when the block's content was altered, which the caller must
/// then save. See [reconcileAtoms]: deleting a reference drops its payload
/// (and remembers it), and a reference that arrives without one — a paste —
/// gets it back.
bool reconcileBlockAtoms(AppState app, String blockId, String text) {
  final b = app.blockById(blockId);
  if (b == null) return false;
  // The overwhelming majority of blocks have no atoms and never will. One
  // substring test keeps this off the per-keystroke path for all of them.
  if (!text.contains(InlineAtom.scheme) && !b.content.containsKey('atoms')) {
    return false;
  }
  return reconcileAtoms(b.content, text,
      remember: app.rememberAtom, recall: app.recallAtom);
}

/// **A host for a block being looked at rather than edited.**
///
/// A window onto another page (`portal_view.dart`) draws blocks that are not
/// on the open page at all, so there is no id to look up and nothing this
/// view is allowed to change: every callback on a window is a read. The
/// table inside is drawn, and it is inert.
InlineAtomHost readingAtomHost(Block block,
        {Uint8List? Function(String src)? resolveImage, AppState? app}) =>
    readingObjectsHost(() => InlineAtom.allIn(block.content),
        resolveImage: resolveImage, app: app);

/// **Objects that are only being looked at** — a window's paragraph, a card in
/// the study panel. Drawn as they are anywhere else (a table, a code block,
/// a picture), and nothing can change them here: no writes, no Run.
InlineAtomHost readingObjectsHost(Map<String, InlineAtom> Function() objects,
        {Uint8List? Function(String src)? resolveImage, AppState? app}) =>
    InlineAtomHost(
      atoms: objects,
      resolveImage: resolveImage,
      codeView: app == null ? null : codeViewFor(app, canRun: false),
      write: (_, __, {required bool pushUndo}) {},
      editable: false,
    );

/// **A card inside a paragraph, being written where it sits.**
///
/// The same [CardEditor] a box card uses, each side the text box's own editor,
/// mounted in the paragraph in the card's place. Its sides are saved into the
/// card's object in the paragraph's object map, under the card's id, and
/// nowhere else: the paragraph's text and its other objects are never touched.
///
/// The keyboard is handed over the way a table cell takes it: the paragraph is
/// told ([onKeyboard]) so it stands down (no second caret, no second text
/// input), and given back when the writing ends, with the caret just after
/// the card ([onExit]) when it ended from the keyboard.
///
/// **Nothing here captures the block** (see [blockAtomHost]): it is looked up
/// by id at every read and every write, so an undo or a sync that rebuilds the
/// page's blocks is followed, not written past.
class InlineCardWriter extends StatefulWidget {
  const InlineCardWriter({
    super.key,
    required this.app,
    required this.blockId,
    required this.atomId,
    required this.startOnBack,
    required this.minHeight,
    required this.onDone,
    this.onKeyboard,
    this.onExit,
  });

  final AppState app;
  final String blockId;
  final String atomId;
  final bool startOnBack;
  final double minHeight;
  final VoidCallback onDone;
  final void Function(bool holding)? onKeyboard;
  final void Function(String id)? onExit;

  @override
  State<InlineCardWriter> createState() => _InlineCardWriterState();
}

class _InlineCardWriterState extends State<InlineCardWriter> {
  AppState get app => widget.app;

  /// How many undo steps had been taken when writing began, so the first
  /// change can tell whether an Insert or a Home button already took the step
  /// for it (the same rule a box card follows).
  late final int _undoSerialAtOpen = app.undoSerial;
  bool _undoPushed = false;
  bool _holding = false;

  // After the frame, both ways: the paragraph rebuilds when it is told, and
  // being told in the middle of a build is not allowed.
  @override
  void initState() {
    super.initState();
    app.cardBeingWritten = (blockId: widget.blockId, atomId: widget.atomId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _hold(true);
    });
  }

  @override
  void dispose() {
    final w = app.cardBeingWritten;
    if (w != null && w.blockId == widget.blockId && w.atomId == widget.atomId) {
      app.cardBeingWritten = null;
    }
    if (_holding) {
      final tell = widget.onKeyboard;
      _holding = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => tell?.call(false));
    }
    super.dispose();
  }

  void _hold(bool holding) {
    if (_holding == holding) return;
    _holding = holding;
    widget.onKeyboard?.call(holding);
  }

  InlineAtom? _atom() {
    final b = app.blockById(widget.blockId);
    return b == null ? null : InlineAtom.allIn(b.content)[widget.atomId];
  }

  /// Write both sides into the card's own object. Does nothing when the card
  /// is no longer there (deleted, or undone away while it was open): a write
  /// must never bring back a card somebody removed.
  void _save(String front, String back, {required bool pushUndo}) {
    final b = app.blockById(widget.blockId);
    if (b == null) return;
    final was = InlineAtom.allIn(b.content)[widget.atomId];
    if (was == null) return;
    if (was.content['front'] == front && was.content['back'] == back) return;
    // **A card never holds itself.** Its own reference in a side is the
    // paragraph's text arriving where the card's should be (the owner saw
    // "the current flashcard inside a new flashcard"): refuse the write and
    // keep what the card had.
    final self = '${InlineAtom.scheme}${widget.atomId}';
    if (front.contains(self) || back.contains(self)) return;
    if (pushUndo) app.pushUndo();
    // Whatever else the card carries (the version that made it, its own
    // objects, anything a newer build added) is kept.
    final next = {...was.content, 'front': front, 'back': back};
    // **The card's own objects follow its two sides**, as a paragraph's
    // follow its text: one neither side refers to any more is put aside (and
    // comes back if its reference does, by undo or paste). Both sides at
    // once, so deleting a code block from the question can never drop one the
    // answer still shows.
    final both = '$front\n$back';
    if (next.containsKey('atoms') || both.contains(InlineAtom.scheme)) {
      reconcileAtoms(next, both,
          remember: app.rememberAtom,
          // Never a card inside a card: a card pasted into a side stays a
          // reference with nothing behind it, never a nested card.
          recall: (id) {
            final a = app.recallAtom(id);
            return a == null || a.type == 'card' ? null : a;
          });
    }
    InlineAtom.putIn(
        b.content, was.copyWith(content: next));
    b.updatedAt = nowMs();
    app.markDirty();
  }

  void _changed(String front, String back) {
    final first = !_undoPushed;
    _undoPushed = true;
    _save(front, back,
        pushUndo: first && app.undoSerial == _undoSerialAtOpen);
  }

  /// A side saved from outside its field (Insert, a Home button). Whoever
  /// called this has already taken the undo step.
  void _write(bool back, String text) {
    final c = _atom()?.content ?? const {};
    _save(back ? '${c['front'] ?? ''}' : text, back ? text : '${c['back'] ?? ''}',
        pushUndo: false);
  }

  /// Finished from the card itself (the tick, Esc): the caret goes back into
  /// the paragraph just after the card.
  ///
  /// A card that is all its box holds has nothing beside it to go back to:
  /// finishing it finishes the box, the same as Escape does.
  void _done() {
    _hold(false);
    widget.onDone();
    if (app.isSoleCard(widget.blockId)) {
      app.select(null);
      return;
    }
    widget.onExit?.call(widget.atomId);
  }

  /// The keyboard went back to the paragraph (a click in its words): stop
  /// writing the card, and leave the caret where the click put it.
  void _left() {
    _hold(false);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final block = app.blockById(widget.blockId);
    final c = _atom()?.content;
    if (block == null || c == null) {
      // The card is gone from under us: nothing to write into.
      WidgetsBinding.instance.addPostFrameCallback((_) => _left());
      return const SizedBox.shrink();
    }
    return CardEditor(
      front: '${c['front'] ?? ''}',
      back: '${c['back'] ?? ''}',
      startOnBack: widget.startOnBack,
      minHeight: widget.minHeight,
      onChanged: _changed,
      onDone: _done,
      onFocusReturned: _left,
      app: app,
      block: block,
      write: _write,
      objects: ({required onKeyboard, required onExit}) =>
          blockAtomHost(app, widget.blockId, editable: true).nestedIn(
              widget.atomId,
              onKeyboard: onKeyboard,
              onExit: onExit),
      imageResolver: (src) {
        if (app.notebookId == null || !src.startsWith('sha256:')) return null;
        return app.blob(src);
      },
    );
  }
}

/// **The page's code view, for a code block inside a card's side** (see
/// [InlineAtomHost.codeView]): the very same [CodeCell] a code block on the
/// page is, saved through the card. [canRun] false where a run's output would
/// have nowhere to go (a window onto another page, the study panel).
Widget Function({
  required Map<String, dynamic> Function() content,
  required void Function(Map<String, dynamic> c, {required bool pushUndo})
      write,
  required bool editable,
  required bool focusNow,
  void Function(bool holding)? onKeyboard,
  VoidCallback? onExit,
}) codeViewFor(AppState app, {bool canRun = true}) =>
    ({
      required content,
      required write,
      required editable,
      required focusNow,
      onKeyboard,
      onExit,
    }) =>
        CodeCell(
          app: app,
          binding: CodeBinding(
            read: content,
            write: (c, {required pushUndo, required typing}) =>
                write(c, pushUndo: pushUndo),
          ),
          editing: editable,
          canRun: canRun,
          // A code object only ever sits inside a card's side today, on the
          // card's raised face.
          raised: true,
          focusOnMount: focusNow,
          onFocusChange: onKeyboard,
          onExit: onExit,
        );
