import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'card_view.dart';
import 'inline_atom_view.dart' show InlineAtomHost;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'wrap_selection.dart';
import '../ui/onote_dialog.dart';

/// **An in-flow card is as wide as the paragraph it sits in**, and this tall.
///
/// v1.0.2 #7: *"A flashcard cannot be resized on its own — only the whole
/// box."* And resizing the box did nothing either: the card was a fixed
/// 420 x 132 in the editor whatever the box was, and up to 460 x 132-or-more
/// in the reading view — so the two did not even agree, and the card moved
/// when you clicked into its box. Insert ▸ Flashcard makes a text box that
/// holds one card, so a card that follows its box's width IS a card you can
/// resize, by the handle the box already has.
///
/// Fixed in height, and on purpose: a card turns over, and a height taken
/// from whichever face is showing would change the paragraph's height
/// mid-flip. Long text scrolls inside the face, as it always has. A text box
/// has only a width handle anyway — its height follows what is in it.
///
/// Both views ask this, with the width each lays its paragraph out at, which
/// is what keeps them in step. A size of the card's OWN, independent of its
/// box, would be a file-format decision, and not this one.
const double kInlineCardHeight = 132;

/// See [kInlineCardHeight]. [paragraphWidth] is null only before the first
/// layout, when the old fixed width is as good a guess as any.
///
/// [_kTailRoom] short of the full width, because in the editor the card is
/// a placeholder standing for the line's first character, and the rest of
/// the rest of the line trails it at a hairline size. A card exactly as wide
/// as the line leaves that tail nowhere to go: it wraps onto a line of its own
/// and the card sits lower in the editor than it does when read.
/// Measured: 7.3px lower at the full width, against the 4px it has always
/// sat lower by, which is the line's own metrics and a separate matter.
double inlineCardWidth(double? paragraphWidth) =>
    paragraphWidth == null || paragraphWidth <= _kTailRoom
        ? 420
        : paragraphWidth - _kTailRoom;

/// Room for the hidden source text that follows a card — about a third of a
/// pixel for a whole line, so two is ample. See [inlineCardWidth].
const double _kTailRoom = 2;

/// Ask for a new front and back. Returns null when cancelled.
///
/// **Only a fallback now.** A card in a paragraph is written on the card, in
/// place (`InlineCardWriter`), using the keyboard hand-over a table's cells
/// proved: the paragraph stands down while the card has the keyboard. This
/// dialog is what the pencil opens where no writer is supplied.
Future<({String front, String back})?> editCardDialog(
        BuildContext context, String front, String back) =>
    showOnoteDialog<({String front, String back})>(
      context: context,
      builder: (_) => _EditCardDialog(front: front, back: back),
    );

class _EditCardDialog extends StatefulWidget {
  const _EditCardDialog({required this.front, required this.back});
  final String front;
  final String back;

  @override
  State<_EditCardDialog> createState() => _EditCardDialogState();
}

class _EditCardDialogState extends State<_EditCardDialog> {
  late final _front = TextEditingController(text: widget.front);
  late final _back = TextEditingController(text: widget.back);

  @override
  void dispose() {
    _front.dispose();
    _back.dispose();
    super.dispose();
  }

  void _submit() =>
      Navigator.of(context).pop((front: _front.text, back: _back.text));

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
        // Ctrl+Enter (Cmd on a Mac) saves. Both fields are `maxLines: null`
        // so a card can hold several lines, which means plain Enter must go
        // on making them — and that left the dialog with NO keyboard way to
        // save at all: the `onSubmitted` that used to be on the answer field
        // could never fire on a multi-line field (phase-3 audit). Ctrl+Enter
        // is the "I'm done with this box" chord everywhere else it appears.
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter, control: true):
              _submit,
          const SingleActivator(LogicalKeyboardKey.enter, meta: true): _submit,
          const SingleActivator(LogicalKeyboardKey.numpadEnter, control: true):
              _submit,
        },
        child: _body(context),
      );

  Widget _body(BuildContext context) => AlertDialog(
        title: const Text('Edit card'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('QUESTION',
                  style:
                      OnoteType.overline.copyWith(color: OnoteColors.brass400)),
              const SizedBox(height: OnoteSpace.x2),
              TextField(
                controller: _front,
                autofocus: true,
                maxLines: null,
                style: OnoteType.ui.copyWith(fontSize: 15),
                inputFormatters: const [
                  WrapSelectionFormatter(
                      pairs: WrapSelectionFormatter.bracketPairs,
                      autoCloseFences: false)
                ],
                decoration: const InputDecoration(isDense: true),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: OnoteSpace.x5),
              Text('ANSWER',
                  style: OnoteType.overline.copyWith(color: OnoteColors.ink300)),
              const SizedBox(height: OnoteSpace.x2),
              TextField(
                controller: _back,
                maxLines: null,
                style: OnoteType.ui.copyWith(fontSize: 15),
                inputFormatters: const [
                  WrapSelectionFormatter(
                      pairs: WrapSelectionFormatter.bracketPairs,
                      autoCloseFences: false)
                ],
                decoration: const InputDecoration(isDense: true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          FilledButton(onPressed: _submit, child: const Text('Done')),
        ],
      );
}

/// **A card that is an object in a paragraph** (an inline atom of type `card`).
///
/// It reads its two sides from the note every time it is built, never from what
/// it was first made with, because the widget is cached per atom id and an edit
/// (or an undo, or a sync pull) changes the note underneath it. [read] returns
/// the live content; [revision] says when to look again.
///
/// **Written where it sits.** The pencil swaps the card for [writer], the same
/// on-card editor a box card has (each side the text box's own editor), inside
/// the paragraph, the way a table's cells are typed into inside it. The
/// owner: *"Existing cards are all in a paragraph … so they are all still
/// edited in the dialogue."* The dialog stays only for a host that cannot
/// supply a writer. Sides are stored as they were typed: a bracket or a
/// parenthesis in an answer is simply a character.
class InlineCardAtom extends StatefulWidget {
  const InlineCardAtom({
    super.key,
    required this.width,
    required this.read,
    required this.revision,
    this.onEdit,
    this.writer,
    this.takeWrite,
    this.openFromReading,
    this.imageResolver,
    this.objects,
  });

  /// The card's own objects (a code block in a side). See
  /// [InlineAtomHost.nestedIn].
  final InlineAtomHost? objects;

  /// A picture in a side, drawn from the notebook (see
  /// [InlineAtomHost.resolveImage]).
  final Uint8List? Function(String src)? imageResolver;

  /// Asked once, as the card mounts: should it open for writing straight
  /// away, and on which side? See [InlineAtomHost.takeCardWrite].
  final bool? Function()? takeWrite;

  /// The pencil while the box is only being read: open the box and this card.
  /// The pencil then shows on hover, as on a card in an open box.
  final void Function(bool back)? openFromReading;

  final double width;

  /// The card's current content, `{front, back, …}`.
  final Map<String, dynamic> Function() read;
  final Listenable? revision;

  /// Null when the note cannot be edited here (a window onto another page).
  final void Function(String front, String back)? onEdit;

  /// Builds the on-card editor, see [InlineAtomHost.cardWriter]. When null
  /// the pencil falls back to [editCardDialog].
  final Widget Function(
      {required bool startOnBack,
      required double minHeight,
      required VoidCallback onDone})? writer;

  @override
  State<InlineCardAtom> createState() => _InlineCardAtomState();
}

class _InlineCardAtomState extends State<InlineCardAtom> {
  /// Which side the pencil was pressed on, while the card is being written.
  bool? _writingBack;

  @override
  void initState() {
    super.initState();
    if (widget.writer != null) _writingBack = widget.takeWrite?.call();
  }

  void _edit(bool back, String front, String backText) {
    final open = widget.openFromReading;
    if (open != null) {
      open(back);
      return;
    }
    final writer = widget.writer;
    if (writer != null) {
      setState(() => _writingBack = back);
      return;
    }
    final onEdit = widget.onEdit;
    if (onEdit == null) return;
    unawaited(editCardDialog(context, front, backText).then((r) {
      if (r != null) onEdit(r.front, r.back);
    }));
  }

  @override
  Widget build(BuildContext context) {
    Widget body() {
      final c = widget.read();
      final front = '${c['front'] ?? ''}';
      final back = '${c['back'] ?? ''}';
      final writer = widget.writer;
      final writing = _writingBack;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: SizedBox(
          width: widget.width,
          // As tall as its taller side, never shorter than a card has always
          // been in a line of writing.
          child: writing != null && writer != null
              ? writer(
                  startOnBack: writing,
                  minHeight: kInlineCardHeight,
                  onDone: () {
                    if (mounted) setState(() => _writingBack = null);
                  })
              : CardFlip(
                  front: front,
                  back: back,
                  compact: true,
                  minHeight: kInlineCardHeight,
                  imageResolver: widget.imageResolver,
                  objects: widget.objects,
                  // The paragraph is open for editing whenever the pencil is
                  // offered.
                  pencilAlways: widget.onEdit != null,
                  // In a box being read the pencil shows on hover, like any
                  // card's; one press opens the box and the card.
                  onEdit: widget.onEdit == null &&
                          widget.openFromReading == null
                      ? null
                      : (side) => _edit(side, front, back),
                ),
        ),
      );
    }

    final rev = widget.revision;
    if (rev == null) return body();
    return ListenableBuilder(listenable: rev, builder: (_, __) => body());
  }
}
