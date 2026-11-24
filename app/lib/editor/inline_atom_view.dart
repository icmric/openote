import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/inline_atom.dart';
import '../theme/onote_theme.dart';
import 'flashcard_view.dart';
import 'inline_table.dart';
import 'live_markdown_controller.dart' show kEditorCaretMargin;
import 'nested_field.dart';

/// **Everything an inline atom needs from the note it is sitting in.**
///
/// One object rather than a handful of loose callbacks on the controller,
/// because the read renderer needs the same set and two lists of hooks that
/// have to stay in step are two lists that will not. The host is supplied by
/// whoever knows the block — the editing session, or the read view — and
/// nothing below this line knows what a `Block` or an `AppState` is.
class InlineAtomHost {
  const InlineAtomHost({
    required this.atoms,
    required this.write,
    required this.editable,
    this.revision,
    this.onKeyboard,
    this.onExit,
    this.onOpen,
    this.takeInitialCell,
    this.onNeedWidth,
    this.rememberCell,
    this.linkPages,
    this.undo,
    this.redo,
    this.onWikiLink,
    this.cardWriter,
    this.takeCardWrite,
    this.openCard,
    this.resolveImage,
    this.codeView,
    this.add,
  });

  /// **Put a new object where this host keeps them**: the paragraph's object
  /// map, or a card's own. The one way an object is made (a table started
  /// with Tab or Insert, a code block inserted into a card), so a table in a
  /// card is the very same table as one in a paragraph, made by the same
  /// code. The caller puts the reference in the text straight after. Null
  /// where nothing can be made (a surface that is only read).
  final void Function(InlineAtom atom)? add;

  /// A picture's bytes from the notebook, for a picture inside an atom (a
  /// card's side). Null where there is no notebook to look in: the picture is
  /// then drawn as missing, never as its source.
  final Uint8List? Function(String src)? resolveImage;

  /// Whether this card should open for writing as it mounts, and on which
  /// side (true for the answer); null for no. Consumed once, by the card that
  /// mounts (see [takeInitialCell] for why not the one that is built).
  final bool? Function(String id)? takeCardWrite;

  /// The pencil on a card whose box is only being read: open the box and the
  /// card together. Null where there is nothing to open (a window onto
  /// another page).
  final void Function(String id, bool back)? openCard;

  /// **Draws a code block** (an atom of type `code`, inside a card's side):
  /// the page's own code view, which needs the app, so it is supplied by
  /// whoever has one. [content] reads it fresh; [write] saves it; [editable]
  /// says whether it can be typed into here; [focusNow] asks it to take the
  /// keyboard as it appears (it was just inserted). Null: drawn as the plain
  /// fenced code it would export as.
  final Widget Function({
    required Map<String, dynamic> Function() content,
    required void Function(Map<String, dynamic> c, {required bool pushUndo})
        write,
    required bool editable,
    required bool focusNow,
    void Function(bool holding)? onKeyboard,
    VoidCallback? onExit,
  })? codeView;

  /// **The objects inside the card [id]**: the same host, pointed at the
  /// card's own object map rather than the paragraph's. A card's side refers
  /// to its objects (a code block) exactly as a paragraph refers to a table,
  /// and they are saved inside the card, through this host's [write].
  ///
  /// Card-only hooks are not carried in: there is no card inside a card.
  /// [onKeyboard] and [onExit] are the side's own (the side being written is
  /// what hands the keyboard to a code block and gets it back).
  InlineAtomHost nestedIn(
    String id, {
    void Function(bool holding)? onKeyboard,
    void Function(String id)? onExit,
  }) {
    Map<String, dynamic>? card() => atoms()[id]?.content;
    return InlineAtomHost(
      atoms: () {
        final c = card();
        return c == null ? const {} : InlineAtom.allIn(c);
      },
      write: (nid, content, {required bool pushUndo}) {
        final c = card();
        if (c == null) return;
        final was = InlineAtom.allIn(c)[nid];
        // Only an object that is there: a write never brings one back.
        if (was == null) return;
        final next = Map<String, dynamic>.of(c);
        InlineAtom.putIn(
            next, InlineAtom(id: nid, type: was.type, content: content));
        write(id, next, pushUndo: pushUndo);
      },
      add: add == null
          ? null
          : (a) {
              final c = card();
              if (c == null) return;
              final next = Map<String, dynamic>.of(c);
              InlineAtom.putIn(next, a);
              write(id, next, pushUndo: false);
            },
      editable: editable,
      revision: revision,
      onKeyboard: onKeyboard,
      onExit: onExit,
      takeInitialCell: takeInitialCell,
      undo: undo,
      redo: redo,
      onWikiLink: onWikiLink,
      linkPages: linkPages,
      resolveImage: resolveImage,
      codeView: codeView,
    );
  }

  /// **A card in this paragraph, being written where it sits.**
  ///
  /// Built by whoever knows the app (`blockAtomHost`), because each side is
  /// the text box's own editor and that needs the app. [onDone] is called
  /// when the writing ends (the tick, Esc, or a click elsewhere in the
  /// paragraph). Null where the note cannot be written here.
  final Widget Function(String id,
      {required bool startOnBack,
      required double minHeight,
      required VoidCallback onDone})? cardWriter;

  /// The atoms this block is carrying, read fresh. Never a snapshot: an atom
  /// widget is built once per id and then handed back unchanged for as long
  /// as its id is unchanged, so anything it cached at construction would be
  /// what it showed for ever.
  final Map<String, InlineAtom> Function() atoms;

  /// Save a new payload for [id]. [pushUndo] false continues the undo step
  /// the previous write opened, which is what makes a sentence typed into a
  /// cell one step rather than forty.
  final void Function(String id, Map<String, dynamic> content,
      {required bool pushUndo}) write;

  /// Whether an atom accepts typing at all. False on every read surface, and
  /// false while the note is read-only — a version-gated notebook must not be
  /// editable through a table cell when it is not editable anywhere else.
  final bool editable;

  /// Notifies when the block may have changed underneath the atom.
  final Listenable? revision;

  /// An atom took or gave up the keyboard.
  final void Function(bool holding)? onKeyboard;

  /// Give the keyboard back to the paragraph, with the caret just after the
  /// atom's own reference. Offset-free on purpose: the atom is cached and its
  /// offsets move under it, so the host looks its reference up by id.
  final void Function(String id)? onExit;

  /// Somebody clicked inside an atom that is only being read.
  final void Function(String id, int row, int col)? onOpen;

  /// The cell a click (or Tab) asked for, consumed ONCE — so re-entering the
  /// block later does not jump to where the pointer was a quarter of an hour
  /// ago.
  ///
  /// Called by the atom that MOUNTS, not by the one that is built: an atom
  /// widget can be constructed and thrown away without ever reaching the
  /// tree — the span builder runs whenever the field rebuilds — and a
  /// discarded widget that had already taken the request would leave the
  /// real one with nothing to do, and the caret wherever it happened to be.
  final ({int row, int col})? Function(String id)? takeInitialCell;

  /// The atom wants more room than the box has.
  final void Function(double total)? onNeedWidth;

  /// **The page's own undo stack**, for the changes a cell's text history
  /// cannot know about — a row, a column, a dragged width. See
  /// [TableBinding.undo]. Null on a read surface.
  final VoidCallback? undo;
  final VoidCallback? redo;

  /// **Follow a page link that is inside an atom.**
  ///
  /// The owner: *"If a link is on text in a table, clicking it will enter
  /// editing mode for the table rather than following the link."* A cell
  /// being read draws its text through the same inline renderer the
  /// paragraph does — but it was calling it without this, so a page link in
  /// a cell had no tap handler at all and the cell's own "open me for
  /// editing" tap was the only one left to answer.
  ///
  /// Null on a surface with nowhere to navigate to, where a link is drawn
  /// and inert.
  final void Function(String label, String? id)? onWikiLink;

  /// Every other page in the notebook, for the link dialog's "or link to a
  /// page" half. Null on a surface with no notebook behind it — a preview, a
  /// test — and the dialog simply does not offer that half.
  final List<({String id, String title})> Function()? linkPages;

  /// **Where the caret was, said on the way out.**
  ///
  /// An atom widget can be torn down and built again in the same frame — the
  /// block's whole subtree is replaced whenever its key changes, which a page
  /// switch, an undo and a sync pull all do — and the focus goes with it. The
  /// atom that mounts in its place has no way to know, so the one going out
  /// leaves a note. The host throws it away at the end of the frame if nobody
  /// picked it up, because then it was a real close and not a rebuild, and a
  /// caret that jumped into a cell the next time you opened the block would
  /// be its own bug.
  final void Function(String id, int row, int col)? rememberCell;
}

/// **One atom, drawn — the same widget wherever it is drawn.**
///
/// Called by the live editor's span builder and by the read renderer, so a
/// table cannot look one way while the caret is in the paragraph and another
/// way when it is not. That single shape-change was the defect this whole
/// piece of work exists to remove.
///
/// [alt] is the CommonMark fallback text from the reference itself, and it is
/// what is drawn when there is nothing else honest to draw.
Widget inlineAtomWidget({
  required InlineAtomHost? host,
  required String id,
  required String alt,
  required TextStyle style,
  required bool dark,
  double? maxWidth,
}) {
  final atom = host?.atoms()[id];
  if (atom == null) {
    // No payload. An older export, a reference pasted from somewhere the
    // payload could not follow, or a block still arriving from a sync. The
    // alt text is the whole point of the alt text.
    return Text(alt, style: style.copyWith(color: OnoteColors.graphite400));
  }
  if (atom.type == 'card') {
    final h = host!;
    return InlineCardAtom(
      // The editor hands over the field's own width and the read view the whole
      // paragraph's, which is the caret margin wider. Taking the margin off the
      // reading side is what keeps the card exactly as wide either way, so it
      // does not move when you click into its box.
      width: inlineCardWidth(maxWidth == null || h.editable
          ? maxWidth
          : maxWidth - kEditorCaretMargin),
      read: () => (h.atoms()[id] ?? atom).content,
      revision: h.revision,
      imageResolver: h.resolveImage,
      objects: h.nestedIn(id),
      writer: h.editable && h.cardWriter != null
          ? ({required startOnBack, required minHeight, required onDone}) =>
              h.cardWriter!(id,
                  startOnBack: startOnBack,
                  minHeight: minHeight,
                  onDone: onDone)
          : null,
      takeWrite: h.takeCardWrite == null ? null : () => h.takeCardWrite!(id),
      openFromReading: !h.editable && h.openCard != null
          ? (back) => h.openCard!(id, back)
          : null,
      onEdit: h.editable
          ? (front, back) {
              final live = h.atoms()[id] ?? atom;
              h.write(
                  id,
                  {
                    // Whatever else the payload carries (the version that
                    // made it, anything a newer build added) is kept.
                    ...live.content,
                    'front': front,
                    'back': back,
                  },
                  pushUndo: true);
            }
          : null,
    );
  }
  if (atom.type == 'code') {
    final h = host!;
    return _InlineCode(
      key: ValueKey('code-$id'),
      host: h,
      id: id,
      fallback: atom,
      maxWidth: maxWidth,
      style: style,
    );
  }
  if (atom.type != 'table') {
    // A type this build has never heard of — which means a NEWER build made
    // it. Not a corrupt note, and emphatically not something to overwrite.
    return _NewerVersion(
        madeIn: atom.content['madeIn'] as String?,
        style: style,
        dark: dark,
        maxWidth: maxWidth);
  }
  final h = host!;
  return InlineTable(
    binding: TableBinding(
      read: () {
        final live = h.atoms()[id];
        return TableData.from(live?.content ?? atom.content);
      },
      write: (next, {required bool pushUndo}) {
        final live = h.atoms()[id] ?? atom;
        h.write(
            id,
            {
              // Everything the payload was carrying that is not the table —
              // the version that made it, and anything a newer build put
              // there — is kept. A save that dropped a field it did not
              // understand would quietly delete the other device's work.
              ...live.content,
              ...next.toContent(),
            },
            pushUndo: pushUndo);
      },
      onNeedWidth: h.onNeedWidth,
      undo: h.undo,
      redo: h.redo,
    ),
    editable: h.editable,
    style: style,
    dark: dark,
    revision: h.revision,
    maxWidth: maxWidth,
    onKeyboard: h.onKeyboard,
    onExit: h.onExit == null ? null : () => h.onExit!(id),
    onOpen: h.onOpen == null ? null : (r, c) => h.onOpen!(id, r, c),
    rememberCell:
        h.rememberCell == null ? null : (r, c) => h.rememberCell!(id, r, c),
    takeInitialCell: () => h.takeInitialCell?.call(id),
    linkPages: h.linkPages,
    onWikiLink: h.onWikiLink,
  );
}

/// **A box where the thing should be, saying what to do about it.**
///
/// The owner, on what another of their devices should show for a table this
/// build cannot draw: *"if we have the data lets draw out a box the size of
/// the table which says that the table has been created on version x, update
/// openote to view"*. This is that box, and it is drawn for any atom type
/// this build does not know — which is the same problem seen from the other
/// side, and the only side a build can actually do anything about.
///
/// It draws the box rather than nothing precisely because the payload is
/// still there and still syncing: what is missing is a way to READ it, not
/// the data. Nothing here writes, so an old build cannot damage a new one's
/// work by looking at it.
/// **A code block inside a card's side**: the page's own code view, as wide as
/// the side, reading its content from the card every time it is built.
///
/// Takes the keyboard once as it mounts when it was just inserted (the host
/// says so through [InlineAtomHost.takeInitialCell], asked by the widget that
/// mounts, not by one that is merely built).
class _InlineCode extends StatefulWidget {
  const _InlineCode({
    super.key,
    required this.host,
    required this.id,
    required this.fallback,
    required this.style,
    this.maxWidth,
  });

  final InlineAtomHost host;
  final String id;
  final InlineAtom fallback;
  final TextStyle style;
  final double? maxWidth;

  @override
  State<_InlineCode> createState() => _InlineCodeState();
}

class _InlineCodeState extends State<_InlineCode> {
  late final bool _focusNow =
      widget.host.takeInitialCell?.call(widget.id) != null;

  Map<String, dynamic> _content() =>
      (widget.host.atoms()[widget.id] ?? widget.fallback).content;

  @override
  Widget build(BuildContext context) {
    final h = widget.host;
    final view = h.codeView;
    Widget body() {
      if (view == null) {
        // Nothing to draw the real thing with: the fenced code it exports as.
        final c = _content();
        return Text('```${c['language'] ?? ''}\n${c['source'] ?? ''}\n```',
            style: widget.style.copyWith(fontFamily: 'JetBrains Mono'));
      }
      // A field inside a card's side, inside a paragraph: its keys are its
      // own (see [OwnEditingKeys]).
      return OwnEditingKeys(
       child: view(
        content: _content,
        write: (c, {required pushUndo}) =>
            h.write(widget.id, c, pushUndo: pushUndo),
        editable: h.editable,
        focusNow: _focusNow,
        onKeyboard: h.onKeyboard,
        onExit: h.onExit == null ? null : () => h.onExit!(widget.id),
       ),
      );
    }

    final w = widget.maxWidth;
    final rev = h.revision;
    final child = rev == null
        ? body()
        : ListenableBuilder(listenable: rev, builder: (_, __) => body());
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: w == null || !w.isFinite
          ? child
          : SizedBox(width: w - kEditorCaretMargin, child: child),
    );
  }
}

class _NewerVersion extends StatelessWidget {
  const _NewerVersion({
    required this.madeIn,
    required this.style,
    required this.dark,
    this.maxWidth,
  });

  final String? madeIn;
  final TextStyle style;
  final bool dark;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final line = madeIn == null
        ? l.atomNewerVersionUnknown
        : l.atomNewerVersion(madeIn!);
    final ink = dark ? OnoteColors.moon300 : OnoteColors.graphite500;
    return Container(
      width: maxWidth == null ? 280 : (maxWidth! < 280 ? maxWidth : 280),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(
            color: dark ? OnoteColors.night300 : OnoteColors.paper300),
        borderRadius: BorderRadius.circular(4),
        color: dark ? OnoteColors.night100 : OnoteColors.paper100,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(line, style: style.copyWith(color: ink)),
          Text(l.atomUpdateToView,
              style: style.copyWith(
                  color: ink, fontSize: (style.fontSize ?? 14) * 0.9)),
        ],
      ),
    );
  }
}
