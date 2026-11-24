
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'card_view.dart';
import 'inline_atom_view.dart' show InlineAtomHost;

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
/// edited in the dialogue."* There is no dialog any more: a card in writing
/// is written in place, and a card in a box that is only being read opens the
/// box and the card together. Sides are stored as they were typed: a bracket
/// or a parenthesis in an answer is simply a character.
class InlineCardAtom extends StatefulWidget {
  const InlineCardAtom({
    super.key,
    required this.width,
    required this.read,
    required this.revision,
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

  /// Builds the on-card editor, see [InlineAtomHost.cardWriter]. Null where
  /// the card cannot be written here (with [openFromReading] null too, a
  /// window onto another page: no pencil at all).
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

  void _edit(bool back) {
    final open = widget.openFromReading;
    if (open != null) {
      open(back);
      return;
    }
    if (widget.writer != null) setState(() => _writingBack = back);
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
                  // In writing, the pencil is always there; in a box being
                  // read it shows on hover, and one press opens the box and
                  // the card.
                  pencilAlways: writer != null,
                  onEdit: writer == null && widget.openFromReading == null
                      ? null
                      : _edit,
                ),
        ),
      );
    }

    final rev = widget.revision;
    if (rev == null) return body();
    return ListenableBuilder(listenable: rev, builder: (_, __) => body());
  }
}
