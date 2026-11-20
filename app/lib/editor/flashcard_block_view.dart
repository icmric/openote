import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/material.dart';

import '../model/models.dart';
import '../state/app_state.dart';
import 'card_view.dart';

/// A flashcard that is a box of its own on the page.
///
/// content: `{ front, back }`, each side Markdown, so a side can hold lines,
/// lists, bold, maths, code and a picture, the same as a text box.
///
/// **One look, wherever a card lives.** This draws the same [CardFlip] as a
/// card inside a paragraph and as the card in the study panel, so a card does
/// not look one way while you write it and another while you study it. The
/// card is as tall as its taller side and as wide as the box (set with the
/// handle every box has); the smaller side sits in the middle.
///
/// **Edited on the card.** The pencil (or a new card, which opens ready to
/// type) swaps the faces for [CardEditor]: a Question / Answer switch, a field
/// for the side showing, and a tick; Esc finishes too. It is saved as you type,
/// like every box, and the first change takes one undo step for the visit.
///
/// It is still in the study deck the moment both sides have something in them,
/// through `cardsFromBlock`, as a block card has always been.
class FlashcardBlockView extends StatefulWidget {
  const FlashcardBlockView({super.key, required this.block, required this.app});
  final Block block;
  final AppState app;

  @override
  State<FlashcardBlockView> createState() => _FlashcardBlockViewState();
}

class _FlashcardBlockViewState extends State<FlashcardBlockView> {
  bool _undoPushed = false;
  bool _startOnBack = false;

  String get _front => widget.block.content['front'] as String? ?? '';
  String get _back => widget.block.content['back'] as String? ?? '';
  bool get _editing => widget.app.editingBlockId == widget.block.id;

  Uint8List? _image(String src) {
    final nb = widget.app.notebookId;
    if (nb == null || !src.startsWith('sha256:')) return null;
    return widget.app.blob(src);
  }

  void _edit(bool back) {
    _startOnBack = back;
    _undoPushed = false;
    widget.app.select(widget.block.id, edit: true);
  }

  /// How many undo steps had been taken when this box opened for writing, so
  /// the first change can tell whether something else (a Home button, an
  /// insert) has already taken the step for it.
  int _undoSerialAtOpen = 0;
  bool _wasEditing = false;

  void _changed(String front, String back) {
    final b = widget.block;
    if (front == _front && back == _back) return;
    if (!_undoPushed) {
      // A Home button or an insert records its own step before it changes the
      // text; this one would be a second copy of the same step.
      if (widget.app.undoSerial == _undoSerialAtOpen) widget.app.pushUndo();
      _undoPushed = true;
    }
    b.content['front'] = front;
    b.content['back'] = back;
    b.updatedAt = nowMs();
    // Through the normal funnel, so the op log records it and the card reaches
    // the study deck on the next rebuild.
    widget.app.updateBlock(b);
    widget.app.markDirty();
  }

  /// Finished: leave the box, as if the pointer had gone elsewhere.
  void _done() {
    _undoPushed = false;
    widget.app.select(null);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.app.selectedBlockId == widget.block.id;
    if (_editing) {
      if (!_wasEditing) _undoSerialAtOpen = widget.app.undoSerial;
      _wasEditing = true;
      return CardEditor(
        // Rebuilt for a different block, never reused for another card.
        key: ValueKey('card-editor-${widget.block.id}'),
        front: _front,
        back: _back,
        startOnBack: _startOnBack,
        onChanged: _changed,
        onDone: _done,
        app: widget.app,
        block: widget.block,
        imageResolver: _image,
      );
    }
    _wasEditing = false;
    return CardFlip(
      front: _front,
      back: _back,
      selected: selected,
      imageResolver: _image,
      onEdit: _edit,
    );
  }
}
