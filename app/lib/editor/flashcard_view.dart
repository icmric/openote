import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../markdown/md_render.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'wrap_selection.dart';
import '../ui/onote_dialog.dart';

/// The card itself: two faces and the turn between them.
///
/// Presentation only — it takes two strings and knows nothing about blocks,
/// Markdown or storage. That is what lets the same card appear in three
/// places: as a block on the page, as a line inside a paragraph in read mode,
/// and as a placeholder inside the live editor. A card that looked different
/// depending on which of those you were looking at would not read as one
/// object.
///
/// **The flip is the design.** A card that swaps its text is a label changing;
/// a card that turns over is an object you are holding. The rotation is about
/// the vertical axis with perspective set so it reads as a card rather than a
/// rectangle being squashed.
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
/// box, would mean storing one in the `?[front](back)` line — a file-format
/// decision, and not this one.
const double kInlineCardHeight = 132;

/// See [kInlineCardHeight]. [paragraphWidth] is null only before the first
/// layout, when the old fixed width is as good a guess as any.
///
/// [_kTailRoom] short of the full width, because in the editor the card is
/// a placeholder standing for the line's first character, and the rest of
/// the `?[front](back)` source trails it at a hairline size. A card exactly
/// as wide as the line leaves that tail nowhere to go: it wraps onto a line
/// of its own and the card sits lower in the editor than it does when read.
/// Measured: 7.3px lower at the full width, against the 4px it has always
/// sat lower by, which is the line's own metrics and a separate matter.
double inlineCardWidth(double? paragraphWidth) =>
    paragraphWidth == null || paragraphWidth <= _kTailRoom
        ? 420
        : paragraphWidth - _kTailRoom;

/// Room for the hidden source text that follows a card — about a third of a
/// pixel for a whole line, so two is ample. See [inlineCardWidth].
const double _kTailRoom = 2;

class FlipCard extends StatefulWidget {
  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    this.trailing,
    this.compact = false,
  });

  final String front;
  final String back;

  /// An extra control on the face — the block form puts its edit button here.
  /// In flow there is nothing: you edit the card by editing the line.
  final Widget? trailing;

  /// The in-flow form, which sits among paragraphs and must not shout.
  final bool compact;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  /// Created in [initState], NOT as a `late final` initialiser: a lazily
  /// created controller first touched in `dispose()` asserts, because the
  /// element is deactivated by then and the ticker looks up an ancestor.
  late final AnimationController _flip;

  @override
  void initState() {
    super.initState();
    _flip = AnimationController(vsync: this, duration: OnoteMotion.large);
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  bool get _showingBack => _flip.value >= 0.5;

  void _toggle() {
    if (_flip.isCompleted || _flip.velocity > 0) {
      _flip.reverse();
    } else {
      _flip.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _flip,
      builder: (context, _) {
        final angle = Curves.easeInOut.transform(_flip.value) * math.pi;
        return Transform(
          key: const ValueKey('flashcard-flip'),
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateY(angle),
          child: _showingBack
              // Un-mirror the back: the rotation that brought it round would
              // otherwise lay it out reversed.
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(math.pi),
                  child: _face(dark, back: true),
                )
              : _face(dark, back: false),
        );
      },
    );
  }

  Widget _face(bool dark, {required bool back}) {
    final text = back ? widget.back : widget.front;
    final accent = back ? OnoteColors.ink300 : OnoteColors.brass400;
    final pad = widget.compact ? OnoteSpace.x4 : OnoteSpace.x6;
    return Container(
      decoration: BoxDecoration(
        color: dark ? OnoteColors.night100 : Colors.white,
        borderRadius: OnoteRadius.xlAll,
        border: Border.all(color: accent.withValues(alpha: .55), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .35 : .08),
            blurRadius: widget.compact ? 6 : 10,
            offset: Offset(0, widget.compact ? 2 : 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: _toggle,
          child: Stack(
            children: [
              // The accent stripe is what answers "which side am I looking at"
              // without reading a word.
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(width: widget.compact ? 4 : 5, color: accent),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(pad + OnoteSpace.x4, pad, pad, pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize:
                      widget.compact ? MainAxisSize.min : MainAxisSize.max,
                  children: [
                    // Flexible, ellipsised: a card follows its box's width
                    // now, and a narrow box must not overflow the label
                    // into a yellow-and-black bar.
                    Row(
                      children: [
                        Flexible(
                          child: Text(back ? 'ANSWER' : 'QUESTION',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  OnoteType.overline.copyWith(color: accent)),
                        ),
                        const Spacer(),
                        if (widget.trailing != null) widget.trailing!,
                      ],
                    ),
                    const SizedBox(height: OnoteSpace.x3),
                    Flexible(
                      child: SingleChildScrollView(
                        child: _faceText(text, back: back, dark: dark),
                      ),
                    ),
                    const SizedBox(height: OnoteSpace.x3),
                    Row(
                      children: [
                        const Icon(Icons.autorenew,
                            size: 12, color: OnoteColors.graphite400),
                        const SizedBox(width: OnoteSpace.x2),
                        Flexible(
                          child: Text(back ? 'Go back' : 'Reveal',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: OnoteType.caption
                                  .copyWith(color: OnoteColors.graphite400)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The face's text, through the shared inline renderer rather than a bare
  /// [Text]: a card that asks `What is $\frac{d}{dx}x^2$?` used to show its
  /// raw backslashes — on a study card, the single most natural place for
  /// maths in the whole app (open finding since v0.18 §13.6). The deck reader
  /// always passed the dollars through; only the drawing was missing.
  Widget _faceText(String text, {required bool back, required bool dark}) {
    final style = OnoteType.ui.copyWith(
      fontSize: widget.compact ? 14 : 16,
      height: 1.4,
    );
    if (text.trim().isEmpty) {
      return Text(
        back ? 'No answer yet' : 'No question yet',
        style: style.copyWith(
            color: OnoteColors.graphite400, fontStyle: FontStyle.italic),
      );
    }
    return Text.rich(TextSpan(children: inlineSpans(text, style, dark)),
        style: style);
  }
}

/// Ask for a new front and back. Returns null when cancelled.
///
/// A dialog rather than fields on the card itself, and that is deliberate: an
/// in-flow card lives inside a `TextField`'s span tree, and putting editable
/// fields in there means two editors competing for focus and a caret that
/// belongs to neither. The block form can afford inline fields because it is a
/// block; this one cannot.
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
/// The edit is the same dialog as ever (see [editCardDialog] for why a field
/// cannot live in a paragraph). What differs from the old line form is that the
/// sides are now stored as they were typed: nothing is stripped, so a bracket
/// or a parenthesis in an answer is simply a character.
class InlineCardAtom extends StatelessWidget {
  const InlineCardAtom({
    super.key,
    required this.width,
    required this.read,
    required this.revision,
    this.onEdit,
  });

  final double width;

  /// The card's current content, `{front, back, …}`.
  final Map<String, dynamic> Function() read;
  final Listenable? revision;

  /// Null when the note cannot be edited here (a window onto another page).
  final void Function(String front, String back)? onEdit;

  @override
  Widget build(BuildContext context) {
    Widget body() {
      final c = read();
      final front = '${c['front'] ?? ''}';
      final back = '${c['back'] ?? ''}';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: SizedBox(
          width: width,
          height: kInlineCardHeight,
          child: FlipCard(
            front: front,
            back: back,
            compact: true,
            trailing: onEdit == null
                ? null
                : Builder(
                    builder: (ctx) => IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 14),
                      color: OnoteColors.graphite400,
                      tooltip: 'Edit this card',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 24, minHeight: 24),
                      onPressed: () async {
                        final r = await editCardDialog(ctx, front, back);
                        if (r != null) onEdit!(r.front, r.back);
                      },
                    ),
                  ),
          ),
        ),
      );
    }

    final rev = revision;
    if (rev == null) return body();
    return ListenableBuilder(listenable: rev, builder: (_, __) => body());
  }
}
