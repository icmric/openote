import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../markdown/md_render.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import '../ui/icon_tap.dart';
import 'inline_atom_view.dart';
import 'live_markdown_controller.dart';
import 'nested_field.dart';
import 'onote_text_editor.dart';

/// **The flashcard: two sides, each one a box of Markdown, turned by a tap.**
///
/// Drawn the same wherever a card lives (a box of its own on the page, or an
/// object inside a paragraph) and in the study panel, so a card never looks
/// one way while you write it and another while you study it.
///
/// What a side can hold is what a text box can: lines, lists, bold, maths
/// (`$x^2$`, `$$…$$`), code, a picture. Whatever it holds sits in the middle of
/// the card, and **the two sides are always the same size**, the size of the
/// taller one, so turning the card over never moves anything around it.
///
/// The side is named in words (QUESTION, ANSWER) as well as by colour, so it
/// reads in greyscale and for anyone who cannot tell the two colours apart.
///
/// The pencil and the turn icon keep their places whether they are showing or
/// not, so nothing shifts as the pointer arrives.
class CardFlip extends StatefulWidget {
  const CardFlip({
    super.key,
    required this.front,
    required this.back,
    this.onEdit,
    this.selected = false,
    this.minHeight = 150,
    this.imageResolver,
    this.compact = false,
    this.leading,
    this.pencilAlways = false,
    this.revealed,
    this.onTurned,
    this.objects,
  });

  final String front;
  final String back;

  /// The card's own objects (a code block in a side), drawn where its sides
  /// refer to them. See [InlineAtomHost.nestedIn].
  final InlineAtomHost? objects;

  /// The pencil, told which side was showing. Null when this card cannot be
  /// edited here (a window onto another page, the study panel).
  final void Function(bool back)? onEdit;

  /// Drawn as the one being worked on: the border takes the accent.
  final bool selected;

  /// Never shorter than this, so a one-word card still reads as a card.
  final double minHeight;

  final Uint8List? Function(String src)? imageResolver;

  /// The smaller type used for a card sitting in a line of writing.
  final bool compact;

  /// Keep the pencil showing even when the pointer is not over the card: for a
  /// card in a paragraph that is open for editing, where the card itself is not
  /// what the pointer is on.
  final bool pencilAlways;

  /// Turned from outside: when this is set, the card follows it (the study
  /// panel's "Show answer" and Space turn the card this way). Left null, the
  /// card keeps its own state and only a tap turns it.
  final bool? revealed;

  /// Told when a TAP turned the card, so an owner that holds [revealed] can
  /// keep it in step.
  final ValueChanged<bool>? onTurned;

  /// Replaces the pencil with something else in its place (the study panel puts
  /// a jump to the note there).
  final Widget? leading;

  @override
  State<CardFlip> createState() => _CardFlipState();
}

class _CardFlipState extends State<CardFlip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip;
  bool _hover = false;

  @override
  void initState() {
    super.initState();
    // Created here, not as a lazy field: a controller first touched in
    // `dispose` asserts, because the element is already deactivated.
    _flip = AnimationController(vsync: this, duration: OnoteMotion.large);
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  bool get _showingBack => _flip.value >= 0.5;

  @override
  void didUpdateWidget(CardFlip old) {
    super.didUpdateWidget(old);
    final want = widget.revealed;
    if (want != null && want != old.revealed) {
      if (want) {
        _flip.forward();
      } else {
        _flip.reverse();
      }
    }
  }

  void _toggle() {
    final toBack = !(_flip.isCompleted || _flip.velocity > 0);
    if (toBack) {
      _flip.forward();
    } else {
      _flip.reverse();
    }
    widget.onTurned?.call(toBack);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggle,
        child: AnimatedBuilder(
          animation: _flip,
          builder: (context, _) {
            final angle = Curves.easeInOut.transform(_flip.value) * math.pi;
            final back = _showingBack;
            final card = _card(context, back: back, dark: dark);
            return Transform(
              key: const ValueKey('flashcard-flip'),
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(angle),
              // Un-mirror the back: the rotation that brought it round would
              // otherwise lay it out reversed.
              child: back
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()..rotateY(math.pi),
                      child: card)
                  : card,
            );
          },
        ),
      ),
    );
  }

  Widget _card(BuildContext context, {required bool back, required bool dark}) {
    final surfaces = context.surfaces;
    final accent = back ? _inkOf(dark) : _brassOf(dark);
    final label = back ? 'ANSWER' : 'QUESTION';
    final live = _hover || widget.selected || widget.pencilAlways;
    final pad = widget.compact ? 16.0 : 24.0;
    final ink = dark ? OnoteColors.moon100 : OnoteColors.graphite700;
    final style = OnoteType.ui.copyWith(
      fontSize: widget.compact ? 14 : 16,
      height: 1.5,
      color: ink,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.minHeight),
      child: Stack(
        // The two sides are laid out together and the taller one sets the
        // card's height; the shorter sits in the middle of it.
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: dark ? OnoteColors.night100 : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: widget.selected
                      ? Theme.of(context).colorScheme.primary
                      : accent.withValues(alpha: .62),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? .35 : .08),
                    blurRadius: widget.compact ? 6 : 10,
                    offset: Offset(0, widget.compact ? 2 : 3),
                  ),
                ],
              ),
            ),
          ),
          for (final isBack in const [false, true])
            Visibility(
              visible: isBack == back,
              maintainSize: true,
              maintainState: true,
              maintainAnimation: true,
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 38, pad, 24),
                child: _SideContent(
                  text: isBack ? widget.back : widget.front,
                  empty: isBack ? 'No answer yet' : 'No question yet',
                  style: style,
                  dark: dark,
                  imageResolver: widget.imageResolver,
                  objects: widget.objects,
                ),
              ),
            ),
          // The label and the pencil share a row, in a fixed place.
          Positioned(
            left: 14,
            right: 6,
            top: 4,
            height: 30,
            child: Row(
              children: [
                // Expanded, with no Spacer after it: a Flexible beside a
                // Spacer splits the free room between them, which put the
                // pencil in the middle of the card instead of at its corner.
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: OnoteType.overline.copyWith(
                          color: dark ? accent : _deepOf(accent),
                          fontWeight: FontWeight.w700,
                          letterSpacing: .8)),
                ),
                SizedBox(
                  width: 26,
                  height: 26,
                  child: widget.leading ??
                      (widget.onEdit == null
                          ? null
                          : Opacity(
                              opacity: live ? 1 : 0,
                              child: IgnorePointer(
                                ignoring: !live,
                                child: IconTap(
                                  key: const ValueKey('card-pencil'),
                                  icon: Icons.edit_outlined,
                                  size: 14,
                                  width: 26,
                                  height: 26,
                                  color: surfaces.textSecondary,
                                  label: 'Edit this side',
                                  onPressed: () => widget.onEdit!(back),
                                ),
                              ),
                            )),
                ),
              ],
            ),
          ),
          Positioned(
            right: 10,
            bottom: 8,
            child: Icon(Icons.autorenew,
                size: 14,
                color: surfaces.textSecondary.withValues(alpha: live ? 1 : .7)),
          ),
        ],
      ),
    );
  }
}

/// What a side shows: one short line is centred as a sentence; anything bigger
/// (lists, maths on its own line, code, a picture, several paragraphs) is laid
/// out as a text box lays it out, and the whole block sits in the middle.
class _SideContent extends StatelessWidget {
  const _SideContent({
    required this.text,
    required this.empty,
    required this.style,
    required this.dark,
    this.imageResolver,
    this.objects,
  });

  final String text;
  final String empty;
  final TextStyle style;
  final bool dark;
  final Uint8List? Function(String src)? imageResolver;
  final InlineAtomHost? objects;

  /// A single line of plain writing: no list, heading, quote, fence, table,
  /// picture or paragraph break.
  static bool _isSentence(String t) {
    final s = t.trim();
    if (s.isEmpty || s.contains('\n')) return false;
    return !RegExp(r'^(#{1,6}\s|[-*+]\s|\d+[.)]\s|>|```|~~~|\||!\[|\$\$)')
        .hasMatch(s);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final t = text.trim();
    if (t.isEmpty) {
      return Center(
        child: Text(empty,
            style: style.copyWith(
                color: s.textSecondary, fontStyle: FontStyle.italic)),
      );
    }
    if (_isSentence(t)) {
      return Center(
        child: Text.rich(
          TextSpan(children: inlineSpans(t, style, dark)),
          textAlign: TextAlign.center,
          style: style,
        ),
      );
    }
    return Center(
      child: MarkdownView(
        text: t,
        baseStyle: style,
        imageResolver: imageResolver,
        atomHost: objects,
      ),
    );
  }
}

/// The two side colours, for the theme in force. Gold for the question and
/// indigo for the answer, the pair the card has always had.
Color _brassOf(bool dark) =>
    dark ? OnoteColors.brass400 : const Color(0xFFC98A1B);
Color _inkOf(bool dark) => dark ? OnoteColors.ink300 : const Color(0xFF4A45D6);

/// A label colour dark enough to read as 11px type on a white card.
Color _deepOf(Color c) => Color.lerp(c, Colors.black, .35)!;

/// **Both sides of a card, being written, on the card.**
///
/// A small two-way switch at the top (QUESTION | ANSWER) takes the place of the
/// label, so a long answer can be reached without turning the card; a tick
/// finishes, and so does Esc. Each side is a field that styles Markdown as it
/// is typed, so bold, maths and lists look as they will once finished.
///
/// Nothing here saves on its own: [onChanged] reports every change and the
/// owner decides how to write it down.
class CardEditor extends StatefulWidget {
  const CardEditor({
    super.key,
    required this.front,
    required this.back,
    required this.onChanged,
    required this.onDone,
    this.minHeight = 150,
    this.startOnBack = false,
    this.app,
    this.block,
    this.imageResolver,
    this.write,
    this.onFocusReturned,
    this.objects,
  });

  /// The card's own objects, for the side being written: given the side's
  /// keyboard hand-over ([onKeyboard], [onExit]), returns the host its
  /// objects are drawn and saved through. See [InlineAtomHost.nestedIn].
  final InlineAtomHost Function(
      {required void Function(bool holding) onKeyboard,
      required void Function(String id) onExit})? objects;

  /// For a card written inside a paragraph: the keyboard went back to the
  /// paragraph around it (a click in its words), so the writing is over. Not
  /// called while switching sides, nor when the keyboard goes somewhere else
  /// entirely (a dialog, the equation panel), which comes back.
  final VoidCallback? onFocusReturned;

  final String front;
  final String back;
  final void Function(String front, String back) onChanged;
  final VoidCallback onDone;
  final double minHeight;
  final bool startOnBack;

  /// How a change made from outside the field (Insert, a Home button) saves
  /// the side being written, when it is not `block.content['front'|'back']`:
  /// a card inside a paragraph keeps its sides in the paragraph's object map.
  /// Told which side and its whole new text. See [AppState.setActiveEditor].
  final void Function(bool back, String text)? write;

  /// With these two, the side being written is **the active editor**, exactly
  /// as a text box is: the Home buttons (bold, lists, headings, colour),
  /// the keyboard chords (Ctrl+B and the rest) and Insert (equation, code,
  /// picture, link) all act on it, at the caret. Without them the card is a
  /// plain pair of fields, which is what a test or a preview wants.
  final AppState? app;
  final Block? block;

  /// Draws a picture reference (`![](sha256:…)`) in the side while it is being
  /// written, rather than showing its source.
  final Uint8List? Function(String src)? imageResolver;

  @override
  State<CardEditor> createState() => _CardEditorState();
}

class _CardEditorState extends State<CardEditor> {
  late bool _onBack = widget.startOnBack;

  // ── With an app: each side is the text box's own editor ─────────────────
  //
  // The owner: *"most of these ive encountered and fixed in the past already
  // with the content box. Cant we just insert one of our content boxes in
  // there rather than rebuilding it all again?"* Yes, and this is that. Each
  // side is an editing session from the same engine a text box uses (opened as
  // a PART of the box, see `OnoteTextEditor.openSession`), so list
  // continuation, Ctrl+B then type, the equation editor, pictures you can
  // resize, spelling and autocorrect are the text box's, not copies of them.

  final Map<bool, OnoteEditSession> _sessions = {};

  bool get _live => widget.app != null && widget.block != null;

  /// What a side holds now. **Read from the side's own editor whenever it has
  /// one**, never from a copy kept here: Insert and the Home buttons save a
  /// side without going through its `onChanged` (see `write`), so a copy
  /// would be stale, and the next keystroke on the OTHER side would report it
  /// and overwrite what was just inserted.
  String _text(bool back) =>
      _sessions[back]?.text ??
      (back ? _plainBack?.text : _plainFront?.text) ??
      (back ? widget.back : widget.front);

  /// Both sides, reported together: the owner saves a card as one thing.
  void _report() => widget.onChanged(_text(false), _text(true));

  OnoteEditSession _session(bool back) => _sessions[back] ??=
      OnoteEditors.active.openSession(
        block: widget.block!,
        app: widget.app!,
        text: back ? widget.back : widget.front,
        part: true,
        partObjects: widget.objects,
        onChanged: (_) => _report(),
      );

  // ── Without one (a preview or a screenshot): two plain fields ───────────

  LiveMarkdownController? _plainFront, _plainBack;

  @override
  void didUpdateWidget(CardEditor old) {
    super.didUpdateWidget(old);
    // Something else changed the card underneath (an undo, a sync): the side
    // follows it, the way a text box follows its block. A side's own edits
    // arrive here equal to what it holds, and setting the same text is a
    // no-op (see the session's `text` setter).
    _sessions[false]?.text = widget.front;
    _sessions[true]?.text = widget.back;
  }

  @override
  void dispose() {
    final app = widget.app;
    for (final s in _sessions.values) {
      // Give the registration back BEFORE the controller goes, so nothing acts
      // on a controller that no longer exists (see [AppState.releaseEditor]).
      final c = s.commandController;
      if (app != null && c != null) app.releaseEditor(c);
      s.dispose();
    }
    _plainFront?.dispose();
    _plainBack?.dispose();
    _frame.dispose();
    // The box the card sits in takes the buttons back (see `TextBlockView`).
    if (app != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => app.refreshChrome());
    }
    super.dispose();
  }

  /// Around both sides, so it has focus whenever either side (or anything in
  /// one, an equation being written) does. Never itself a stop.
  final FocusNode _frame =
      FocusNode(debugLabel: 'card', canRequestFocus: false, skipTraversal: true);

  /// Set while one side's field is replaced by the other's. For a frame or two
  /// nothing in the card holds the keyboard and the paragraph may get it back
  /// from the focus history, which is not the person leaving.
  bool _switching = false;

  void _show(bool back) {
    if (back == _onBack) return;
    _switching = true;
    setState(() => _onBack = back);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _switching = false);
    });
  }

  void _focusChanged(bool has) {
    final returned = widget.onFocusReturned;
    if (has || returned == null) return;
    // Decided a frame later, once the focus has settled where it is going.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _switching || _frame.hasFocus) return;
      final holder = FocusManager.instance.primaryFocus;
      // Back to the paragraph this card sits in: an ancestor of the card that
      // is a field, not merely the scope everything lives in.
      if (holder != null &&
          holder is! FocusScopeNode &&
          _frame.ancestors.contains(holder)) {
        returned();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final accent = _onBack ? _inkOf(dark) : _brassOf(dark);
    final ink = dark ? OnoteColors.moon100 : OnoteColors.graphite700;
    final style = OnoteType.ui.copyWith(fontSize: 16, height: 1.5, color: ink);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onDone,
      },
      child: Focus(
       focusNode: _frame,
       onFocusChange: _focusChanged,
       child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: widget.minHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? OnoteColors.night100 : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: primary, width: 2),
            boxShadow: [
              BoxShadow(
                  color: primary.withValues(alpha: .14),
                  spreadRadius: 3,
                  blurRadius: 0),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 0),
                child: Row(
                  children: [
                    // Shrinks rather than overflowing on a narrow card (one in
                    // a short paragraph is only as wide as the paragraph).
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _Switch(
                              onBack: _onBack,
                              accent: accent,
                              dark: dark,
                              onPick: _show),
                        ),
                      ),
                    ),
                    IconTap(
                      key: const ValueKey('card-done'),
                      icon: Icons.check,
                      size: 18,
                      width: 26,
                      height: 26,
                      color: primary,
                      label: 'Done',
                      onPressed: widget.onDone,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 22),
                // Three lines' room when empty, as the side always had, so a
                // new card reads as somewhere to write.
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                      minHeight: (style.fontSize! * style.height!) * 3),
                  child: KeyedSubtree(
                    key: ValueKey(
                        _onBack ? 'card-back-field' : 'card-front-field'),
                    child: _live
                        ? _liveField(context, _onBack, style, dark)
                        : _plainField(context, _onBack, style),
                  ),
                ),
              ),
            ],
          ),
        ),
       ),
      ),
    );
  }

  Widget _liveField(
      BuildContext context, bool back, TextStyle style, bool dark) {
    final app = widget.app!, block = widget.block!;
    final s = _session(back);
    final c = s.commandController;
    // The side showing is the one the Home buttons, the chords and Insert act
    // on — registered on every build, as a text box does, so it is still the
    // answer after anything else has rebuilt.
    if (c != null) {
      final write = widget.write;
      app.setActiveEditor(c, block, back ? 'back' : 'front',
          session: s, write: write == null ? null : (t) => write(back, t));
    }
    // A card in a paragraph is a field inside the paragraph's field: without
    // this the paragraph answers Backspace and the arrows for it. See
    // [OwnEditingKeys].
    return OwnEditingKeys(
     child: s.build(
      context,
      TextSurface(
        block: block,
        app: app,
        baseStyle: style.copyWith(fontFamilyFallback: onoteFontFallback),
        inset: EdgeInsets.zero,
        dark: dark,
        hintText: back ? 'Type the answer' : 'Type the question',
      ),
     ),
    );
  }

  Widget _plainField(BuildContext context, bool back, TextStyle style) {
    final c = back
        ? (_plainBack ??= LiveMarkdownController(text: widget.back, dark: false)
          ..imageResolver = widget.imageResolver)
        : (_plainFront ??=
            LiveMarkdownController(text: widget.front, dark: false)
              ..imageResolver = widget.imageResolver);
    return TextField(
      controller: c,
      autofocus: true,
      maxLines: null,
      style: style,
      onChanged: (_) => _report(),
      decoration: InputDecoration(
        isDense: true,
        filled: false,
        contentPadding: EdgeInsets.zero,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        hintText: back ? 'Type the answer' : 'Type the question',
        hintStyle: style.copyWith(color: context.surfaces.textSecondary),
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this.onBack,
    required this.accent,
    required this.dark,
    required this.onPick,
  });

  final bool onBack;
  final Color accent;
  final bool dark;
  final void Function(bool back) onPick;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final primary = Theme.of(context).colorScheme.primary;
    Widget seg(String label, bool back) {
      final on = onBack == back;
      return InkWell(
        key: ValueKey(back ? 'card-switch-answer' : 'card-switch-question'),
        // Flutter's default is the plain arrow on a desktop; see
        // `click_cursor_source_test.dart`.
        mouseCursor: WidgetStateMouseCursor.clickable,
        hoverColor: s.textSecondary.withValues(alpha: OnoteAlpha.selected),
        splashFactory: NoSplash.splashFactory,
        onTap: () => onPick(back),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 24,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(label,
              style: OnoteType.overline.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: .6,
                  color: on
                      ? Theme.of(context).colorScheme.onPrimary
                      : s.textSecondary)),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: s.border),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg('QUESTION', false),
        seg('ANSWER', true),
      ]),
    );
  }
}

