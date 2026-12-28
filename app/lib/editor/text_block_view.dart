import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../model/block_metrics.dart'
    show kFlowFontPx, kFlowLineHeight, kTextBlockFontPx;
import '../export/onenote_import.dart' show oneNoteLineHeight;
import '../canvas/flow_view.dart' show flowAlign, flowInk;
import '../model/models.dart';
import '../model/inline_atom.dart';
import 'inline_table.dart';
import '../model/tags.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import 'onote_text_editor.dart';
import '../theme/tokens.dart';

/// Text block — the **host** for a text container, not an editor.
///
/// Everything text-engine-specific lives behind [OnoteEditors.active]
/// (ADR-0004): this class owns only the things that are the app's business and
/// would be identical under any engine — which block is being edited, the
/// undo checkpoint, focus/exit lifecycle, and the resolved type metrics.
///
/// The read-only/live split is the ADR-0004 multi-instance pattern: one session
/// exists at a time, created on entry and disposed on exit, so a 20-container
/// page pays for one editor and nineteen cheap renders.
///
/// Storage is an interim Markdown string in `content['text']`, NOT the spec's
/// structured `{nodes:[…]}` model (Data Model Spec §5.1). It's
/// forward-compatible via the unknown-field round-trip; the conversion, when it
/// happens, belongs in [OnoteTextEditor.serialize]/[OnoteTextEditor.deserialize]
/// rather than here.
class TextBlockView extends StatefulWidget {
  const TextBlockView({super.key, required this.block, required this.app});
  final Block block;
  final AppState app;

  static const double minAutoW = 200, maxAutoW = 640;

  /// **The ceiling for a box that carries an object rather than a sentence.**
  ///
  /// [maxAutoW] is a READING measure: past about 640px a line of prose is
  /// tiring to follow, so a paragraph stops widening and wraps instead. A
  /// table is not prose and cannot wrap. Squeezing one compresses real data
  /// into columns too narrow to read, which is what the owner met: *"when i
  /// add a new column, it makes the existing ones smaller, compressing the
  /// text"*. Adding a column made the table want more than 640, the box
  /// refused to grow past it, and `InlineTable` scaled every column down to
  /// fit the box it had been given.
  ///
  /// So a line carrying a table may push its box as wide as that table needs.
  /// The same 4000 every other width in the app is clamped to (a resize
  /// handle, a drag, `requestExtraWidth`): a table may be large, not
  /// unbounded.
  static const double maxObjectW = 4000;

  static String? _fontFamilyOf(String? font) => switch (font) {
        null || '' || 'sans' => 'Inter', // the bundled default face
        'serif' => 'Georgia', // legacy token
        'mono' => 'JetBrains Mono', // legacy token
        _ => font, // any system family name (font picker)
      };

  /// The base text style for a block. Static so the canvas layer can measure
  /// auto-width with the *exact* style the field will render with.
  ///
  /// `fontSize` (px) and `lineHeight` (multiplier) are optional per-block
  /// overrides — the OneNote importer sets them so imported boxes render at
  /// OneNote's metrics and absolutely-positioned neighbours line up (a box
  /// rendered shorter than the source leaves a phantom gap above the sibling
  /// below it).
  /// Letter spacing, pinned rather than inherited — and it has to be.
  ///
  /// The three paths that render or measure a text box each merge onto a
  /// DIFFERENT Material default: the read view's `Text` inherits
  /// `DefaultTextStyle` (bodyMedium, 0.25), a `TextField` merges onto
  /// `bodyLarge` (0.5), and `measureIntrinsicWidth` uses a bare `TextPainter`
  /// with no inheritance at all (0). So the same sentence was drawn at three
  /// different widths: letters visibly spread on entering edit, and the box
  /// was measured narrower than the field it had to hold, which is why lines
  /// wrapped that had no business wrapping.
  ///
  /// 0.25 keeps read mode looking exactly as it does today and brings the
  /// other two to meet it.
  static const double letterSpacing = 0.25;

  /// The resolved base style for a box's text.
  ///
  /// [onDocument] is [AppState.overDocument] — the box sits on an imported
  /// slide or picture, which brings its own (overwhelmingly light) background,
  /// so the default ink contrasts with THAT rather than with the page. The
  /// owner: *"when typing on a PDF, auto text colour should work like auto ink
  /// colour where it adjusts between black and white based on the PDF."* The
  /// pen has worked this way since the same report was made about ink; a
  /// chosen colour is never overridden, here or there.
  static TextStyle baseStyle(Block b,
          {required bool dark, bool onDocument = false, Color? ink}) =>
      TextStyle(
        fontSize: (b.content['fontSize'] as num?)?.toDouble() ??
            (b.type.isFlow ? kFlowFontPx : kTextBlockFontPx),
        height: _lineHeightOf(b),
        // A shape is made to fit its words, which are measured as they are.
        letterSpacing: b.type.isFlow ? 0 : letterSpacing,
        fontFamily: _fontFamilyOf(b.content['font'] as String?),
        // Imported boxes name their own family (Calibri, Consolas, …), which
        // bypasses the theme's fallback list — and a maths note is full of
        // characters an ordinary text font has no glyph for. Without this those
        // characters render as blank boxes.
        fontFamilyFallback: onoteFontFallback,
        color: onDocument
            ? OnoteColors.graphite900
            : (ink ?? (dark ? OnoteColors.moon100 : OnoteColors.graphite700)),
      );

  /// The line-height multiplier for a block, healing the legacy import value.
  ///
  /// Imported boxes store their pitch at import time, so notebooks brought
  /// across before the metric was measured carry the old `1.35` — 10.6% too
  /// tall, which is exactly the misalignment we fixed. Rather than make people
  /// re-import, treat that specific legacy value as "OneNote default pitch" and
  /// render it correctly. Any *other* stored value is honoured verbatim, so a
  /// deliberate choice is never overridden.
  static double _lineHeightOf(Block b) {
    final stored = (b.content['lineHeight'] as num?)?.toDouble();
    if (stored == null) return b.type.isFlow ? kFlowLineHeight : 1.5;
    if ((stored - _legacyImportLineHeight).abs() < 0.001) {
      return oneNoteLineHeight;
    }
    return stored;
  }

  static const _legacyImportLineHeight = 1.35;

  /// Inner padding for this box.
  ///
  /// Hand-authored boxes get a comfortable inset. **Imported** boxes get none:
  /// OneNote's stored offset is exactly where its first line starts, so an inset
  /// shifts every line down and right of the source — measured as a constant
  /// −8 u vertical / +10 u horizontal error against OneNote's own PDF. New
  /// imports set `inset: 0`; older ones are recognised by carrying an explicit
  /// `fontSize`, which only the importer writes per box.
  static EdgeInsets insetFor(Block b) {
    if (b.type.isFlow) return EdgeInsets.zero; // the shape leaves the room
    final explicit = (b.content['inset'] as num?)?.toDouble();
    if (explicit != null) {
      return EdgeInsets.all(explicit);
    }
    final imported = b.content['fontSize'] != null;
    return imported
        ? EdgeInsets.zero
        : const EdgeInsets.symmetric(horizontal: 10, vertical: 8);
  }

  /// The width a text box should render at. For auto-width boxes this is the
  /// intrinsic longest-line width (+ chrome + slack), clamped. Measured in the
  /// *parent* build pass (see BlockView) so the box widens in the SAME frame
  /// the text changes — no one-frame lag, so words never wrap before the box
  /// grows. Chrome = 2×10 content padding + borders + caret ≈ 26px; slack adds
  /// headroom for the glyph being typed. Manual resize (autoWidth == false)
  /// pins the stored width and skips measuring.
  static double autoWidth(Block b, {required bool dark}) {
    if (b.type != BlockType.text || b.content['autoWidth'] == false) return b.w;
    final (w, ceiling) = _measured(b, dark: dark);
    return (w + _chrome + _slack).clamp(minAutoW, ceiling).toDouble();
  }

  static const _chrome = 26.0, _slack = 18.0;

  /// The longest line of [b], and the widest a box may be for it.
  static (double, double) _measured(Block b, {required bool dark}) {
    // Memoised, because this now runs in READ mode too (see BlockView) and a
    // pan or a zoom rebuilds every visible block. Laying out a TextPainter per
    // block per frame is exactly the kind of per-frame work §7a.6 budgets
    // against; the key is everything the measurement depends on, so a cache
    // hit is always the right answer.
    //
    // `\u0000` as an ESCAPE, never as a literal NUL byte. Written literally
    // it makes ripgrep call this file binary and skip it — nine hundred lines
    // of view code invisible to every code search in the repo, including the
    // ones that go looking for bugs in it. Dart reads the two forms
    // identically. See `source_hygiene_test.dart`, which is the only thing
    // that can see the difference.
    final key = '${b.id}\u0000${b.content['text']}\u0000'
        '${b.content['fontSize']}\u0000${b.content['lineHeight']}\u0000'
        '${b.content['font']}\u0000$dark'
        // The atoms, by IDENTITY rather than by value: this key is built on
        // every frame for every visible block, and a table's payload printed
        // into it would be a kilobyte of garbage per block per frame. Every
        // write to an atom REPLACES the map (`InlineAtom.putIn`), so the
        // identity changes exactly when the content does — while a block
        // merely being dragged keeps the same map, and the same measurement.
        '\u0000${identityHashCode(b.content['atoms'])}';
    final hit = _autoWidthCache[key];
    if (hit != null) return hit;
    if (_autoWidthCache.length > 512) _autoWidthCache.clear();

    final engine = OnoteEditors.active;
    final style = baseStyle(b, dark: dark);
    final head = style.copyWith(fontWeight: FontWeight.w600);
    final atoms = InlineAtom.allIn(b.content);
    final full = engine.deserialize(b.content);
    // Everything on a line ADDS UP, and the widest line wins.
    //
    // Two things are being measured at once and they are measured differently.
    // The words are measured as text. An object — a table — is not text at
    // all: its reference is ninety characters of `![… — update Openote to see
    // it](onote://atom/<uuid>)` that the reader never sees, so measuring those
    // characters pins the box to its maximum, and ignoring them leaves it
    // blind to the thing standing in their place. So the references come out
    // and each object's own width goes back in where it was.
    //
    // Adding rather than taking the larger of the two is what stops a
    // sentence being pushed onto the line below its own table: `Results: `
    // followed by a table needs room for both, one after the other, which is
    // how they are drawn.
    var w = 0.0;
    // Raised only by a line that carries an object; see [maxObjectW].
    var ceiling = maxAutoW;
    var pos = 0;
    for (final line in full.split('\n')) {
      final lineStart = pos;
      pos += line.length + 1;
      // A picture on a line of its own is measured as nothing, as it always
      // has been: `![](sha256:<64 hex>)` is 80 characters of source that is
      // never drawn, and the picture itself is clamped to the box rather than
      // the box being stretched to the picture.
      final bare = withoutAtomRefs(line)
          .replaceAll(RegExp(r'^\s*!\[[^\]]*\]\([^)]*\)\s*$'), '');
      var lw = bare.isEmpty ? 0.0 : engine.measureIntrinsicWidth(bare, style);
      var carriesObject = false;
      for (final r in InlineAtom.referencesIn(full)) {
        if (r.start < lineStart || r.start >= lineStart + line.length) continue;
        final atom = atoms[r.id];
        if (atom == null || atom.type != 'table') continue;
        carriesObject = true;
        // A table narrower than it needs is drawn squeezed — the widget
        // scales its columns down to fit rather than overflowing — so the
        // failure this prevents is quiet and permanent rather than loud.
        lw += tableNaturalWidth(TableData.from(atom.content), head);
      }
      if (lw > w) w = lw;
      // This line cannot be narrowed by wrapping it, so the reading measure
      // does not apply. It is this LINE's width and not the table's on
      // purpose: `Results: ` followed by a table needs room for both, one
      // after the other, which is how they are drawn.
      if (carriesObject) {
        ceiling = math.max(ceiling, math.min(maxObjectW, lw + _chrome + _slack));
      }
    }
    return _autoWidthCache[key] = (w, ceiling);
  }

  /// How far across [b] its words go, whatever width it was made.
  static double wordsWidth(Block b) {
    final (words, _) = _measured(b, dark: false);
    return math.min(b.w, words + insetFor(b).horizontal);
  }

  /// Measurement cache for [autoWidth]; see the note there.
  static final Map<String, (double, double)> _autoWidthCache = {};

  @override
  State<TextBlockView> createState() => _TextBlockViewState();
}

class _TextBlockViewState extends State<TextBlockView> {
  /// Live only while this block is the one being edited. Nineteen unfocused
  /// containers hold no session, no controller and no focus node.
  OnoteEditSession? _session;
  bool _undoPushed = false;
  bool _wasEditing = false;

  /// When the last undo point was taken, so a BURST of typing is one step.
  ///
  /// It used to be exactly one point per editing session, latched until the
  /// box stopped being edited: click in, write two sentences, mistype one
  /// character in an equation, press Ctrl+Z, and the whole visit is gone —
  /// both sentences with it. That is the very defect `MathBlockView` was
  /// written to remove ("the punishment for a mistyped character was the
  /// whole thing you were writing"), and it was still live on this side, so
  /// an equation in a sentence and one in a box answered Ctrl+Z completely
  /// differently.
  ///
  /// Coalescing on TIME rather than keeping a second undo stack, for the same
  /// reason the block editor gives: the page already has one that syncs and
  /// persists, and two stacks means two chances to disagree about which one
  /// Ctrl+Z belongs to.
  int _lastUndoAt = 0;

  /// The same 700 ms the block equation editor uses. One number, one rule.
  static const int _undoGap = 700;

  void _pushUndoOnce() {
    final now = nowMs();
    if (!_undoPushed || now - _lastUndoAt > _undoGap) {
      widget.app.pushUndo();
      _undoPushed = true;
      _lastUndoAt = now;
    }
  }

  OnoteTextEditor get _engine => OnoteEditors.active;

  bool get editing => widget.app.editingBlockId == widget.block.id;

  /// F-3 fix: exit cleanup runs on the STATE transition (editing → not).
  ///
  /// [AppState.pendingEmptyBlockId] is set at the CLICK that opens a block
  /// (`BlockView._tap`/`PageCanvas._createTextAt`), not here: this widget's
  /// own `build` runs AFTER `BlockView`'s in the same frame, so setting it
  /// on an entry transition here would always be one frame too late for the
  /// chrome decision that already needed it. This only ever clears it, on
  /// the way out — belt and braces alongside the `onChanged` clear, for an
  /// exit that was never typed into at all (Escape, click away).
  void _handleExitTransition() {
    if (_wasEditing && !editing) {
      if (widget.app.pendingEmptyBlockId == widget.block.id) {
        widget.app.pendingEmptyBlockId = null;
      }
      _undoPushed = false;
      _lastUndoAt = 0;
      widget.app.clearActiveEditor(widget.block.id);
      _closeSession();
      final blockId = widget.block.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // A shape with nothing written in it is still a shape.
        if (widget.block.type.isFlow) return;
        if (_engine.deserialize(widget.block.content).trim().isEmpty) {
          widget.app.removeBlock(widget.block.id, recordUndo: false);
          return;
        }
        // A card typed or pasted the old way (`?[front](back)`) becomes a card
        // object now the box is finished with. Not while typing: a half-typed
        // line is not a card yet.
        widget.app.upgradeBlockCards(blockId);
      });
    }
    _wasEditing = editing;
  }

  void _closeSession() {
    _session?.dispose();
    _session = null;
  }

  OnoteEditSession _openSession() {
    final session = _rawSession();
    // Dragging an in-flow picture past the edge of its box widens the BOX
    // rather than stopping the picture. The engine cannot do this itself —
    // it may not write to the block — so it asks, and the answer is here.
    session.requestExtraWidth = (extra) {
      final b = widget.block;
      if (extra <= 0) return;
      // **Do not take an auto-width box away from somebody for one squeezed
      // frame.** A table asks for room the instant it is drawn narrower than
      // it wants, which happens for a frame whenever it grows — and the
      // measurement below it already accounts for tables, so the next frame
      // is wider anyway. Latching the box to a manual width on the strength
      // of that one frame turned an auto-sizing box into one that has to be
      // resized by hand ever after: the owner watched it "expand with the
      // typed text and not line wrap anything again until it hits its max
      // width", which is what a box does once it has stopped measuring
      // itself. Only a table that wants more than auto-width could ever give
      // it gets the latch.
      // The ceiling the MEASUREMENT would give this block, which for one
      // carrying a table is no longer the reading measure — see
      // [TextBlockView.maxObjectW]. Comparing against 640 here latched a wide
      // table's box to a manual width on the strength of one squeezed frame,
      // when the very next measurement would have given it the room.
      final measured = b.content.containsKey('atoms')
          ? TextBlockView.maxObjectW
          : TextBlockView.maxAutoW;
      if (b.content['autoWidth'] != false && b.w + extra <= measured) {
        return;
      }
      _pushUndoOnce();
      // Without this the next build measures the text and puts the width
      // straight back: `autoWidth` measurement deliberately ignores image
      // lines, so a box widened for a picture would snap shut every frame.
      // It is the same latch the manual resize handles set, and it is one-way
      // for the same reason — the box is now a size the user chose.
      b.content['autoWidth'] = false;
      // Same ceiling as a resize handle (block_view._resizeBy). A picture
      // cannot drag a box to a width the box could not be dragged to.
      b.w = (b.w + extra).clamp(80.0, 4000.0);
      widget.app.updateBlock(b);
      widget.app.markDirty();
    };
    return session;
  }

  OnoteEditSession _rawSession() => _engine.openSession(
        block: widget.block,
        app: widget.app,
        // Before the engine drops the payload of a deleted object, so Ctrl+Z
        // restores a snapshot that still has it (#64).
        beforeChange: _pushUndoOnce,
        onChanged: (v) {
          // The first real edit ends the OneNote-style pending caret: chrome
          // and arrow-key page navigation are for BEFORE typing starts, not
          // for a box that has since been typed into and emptied again.
          if (widget.app.pendingEmptyBlockId == widget.block.id) {
            widget.app.pendingEmptyBlockId = null;
          }
          _pushUndoOnce();
          // Tags record a line index, so a keystroke that adds or removes a
          // line moves every marker below it onto the wrong sentence — and
          // takes the flashcards derived from them with it. Rebase before the
          // new text lands, while both versions are still available, and carry
          // every moved line's review schedule across with it: a card is
          // identified by `blockId:line`, so a card that moves alone leaves its
          // schedule orphaned under a name nothing points at any more — or
          // worse, under the name of the card below it. EVERY line, not the
          // tags' lines: a card written as `?[…](…)` has no tag.
          final was = _engine.deserialize(widget.block.content);
          NoteTag.rebase(widget.block.content, was, v);
          widget.app.study
              .remapCardStates(widget.block.id, NoteTag.lineMoves(was, v));
          _engine.serialize(widget.block.content, v);
          widget.block.updatedAt = nowMs();
          // Width is measured in the parent build (lag-free); markDirty here
          // triggers that rebuild so the box grows in the same frame.
          widget.app.markDirty();
        },
      );

  @override
  void dispose() {
    // Hand the registration back BEFORE the controller dies. This is the path
    // a page or notebook switch takes: `BlockView` is keyed
    // `'<id>#<docRevision>'`, `selectPage` bumps `docRevision`, so the element
    // is replaced outright and the editing → not-editing transition in
    // [build] — the only other caller of the clear — never runs. AppState was
    // left holding a disposed controller for the rest of the session.
    final ctrl = _session?.commandController;
    if (ctrl != null) widget.app.releaseEditor(ctrl);
    _closeSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _handleExitTransition();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = TextSurface(
      block: widget.block,
      app: widget.app,
      baseStyle: TextBlockView.baseStyle(widget.block,
          dark: dark,
          // A shape brings its own ground with it, slide or no slide.
          onDocument: !widget.block.type.isFlow &&
              widget.app.overDocument(widget.block),
          ink: widget.block.type.isFlow
              ? flowInk(context, widget.block)
              : context.surfaces.textPrimary),
      inset: TextBlockView.insetFor(widget.block),
      dark: dark,
      // **Name first, then the marks.** The caret is already blinking here,
      // so "Type here" is the redundancy the owner named; and the four
      // pairs used to read syntax-first ("# heading"), which is the exact
      // inversion of the form they asked for everywhere else — `symbol
      // (\symbol)`, not `symbol — type \symbol`.
      //
      // Suppressed entirely while pending (OneNote-style, no box shown
      // yet): a hint describing marks the person cannot even see a BOX
      // to type them into is worse than nothing at all.
      align: widget.block.type.isFlow
          ? flowAlign(widget.block)
          : TextAlign.start,
      hintText: widget.block.type.isFlow ||
              widget.app.pendingEmptyBlockId == widget.block.id
          ? null
          : 'heading (#), list (-), task (- [ ]), bold (**)',
    );

    if (editing) {
      final session = _session ??= _openSession();
      // Keep the session in step with edits that bypassed it (undo, a checkbox
      // toggled while unfocused) — the block is the source of truth.
      session.text = _engine.deserialize(widget.block.content);
      // Register for command-bar formatting. An engine with its own selection
      // model reports no controller, and the buttons then stay disabled rather
      // than acting on a stale target.
      // Hand the caret target to the session before it builds; it consumes it
      // once, so the caret lands where the click did.
      session.pendingCaretGlobal ??= widget.app.pendingCaretGlobal;
      widget.app.pendingCaretGlobal = null;
      final ctrl = session.commandController;
      // Not while something INSIDE the paragraph has the keyboard. A card's
      // side registers itself, and this runs on every rebuild of the box: it
      // would hand Bold, the chords and Insert back to the paragraph while the
      // caret the person can see is in the card.
      // (A table cell does not register, so the paragraph stays registered
      // then, as it always has, and its own `inlineChildFocused` is what turns
      // the buttons off.)
      if (ctrl != null &&
          !(session.inlineChildFocused && widget.app.writingInCard)) {
        widget.app.setActiveEditor(ctrl, widget.block, _engine.textStorageKey,
            session: session);
      }
      return session.build(context, surface);
    }

    return _engine.buildReadOnly(context, surface);
  }
}
