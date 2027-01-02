import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../markdown/md_render.dart'
    show indentPx, inlineLinkStyle, inlineRunStyle, kBulletGutter;
import '../core/picture_bytes.dart';
import '../core/pointer_claims.dart';
import '../math/math_view.dart' show mathStyleIn;
import '../markdown/md_syntax.dart';
import '../model/inline_atom.dart';
import '../spell/review_marks.dart';
import '../spell/writing_review.dart' show ReviewCategory;
import 'inline_atom_view.dart';
import 'inline_math_editor.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart' show OnoteSurfaces;

export 'wrap_selection.dart' show WrapSelectionFormatter;

/// The horizontal room `RenderEditable` keeps for the caret and takes off the
/// width it lays the paragraph out at (`_kCaretGap` 1.0 + the default
/// `cursorWidth` 2.0). Anyone predicting where the field will wrap has to
/// subtract it: laying out at the field's full width predicted the wrong line
/// breaks for this block — `- alpha bravo charlie …` in a 200px box breaks at
/// offsets 14/22/33/46 in the field and 14/28/41 at 200px flat.
const double kEditorCaretMargin = 3.0;

/// A [TextEditingController] that renders Markdown **as you type** (TEXT-2/4):
/// the moment a construct closes (e.g. the second `*` of `**bold**`) the text
/// styles and its markers collapse away — **and stay away**. The caret moving
/// back into a styled run no longer reveals its markers.
///
/// That is a deliberate change of character, from "live Markdown" towards
/// "rich text that happens to save as Markdown", and it is what the product
/// owner asked for: "if they click on a bold word and suddenly **** appears
/// around it, this will be quite offputting" — most people taking notes have
/// never heard of Markdown. Three things carry the consequences:
///
/// * **Removing formatting** is `AppState.wrapSelection` (Ctrl+B and the
///   toolbar), which already toggles a run off from a bare caret inside it.
///   That is the word-processor model and it is now the only route, because
///   there are no markers left to delete by hand.
/// * **Caret arithmetic is untouched**, and that is the whole reason this is
///   safe: a hidden marker is still laid out, at 0.01px, so every character of
///   the buffer still occupies exactly one position in the paragraph. Visible
///   and source offsets have never diverged and still do not. What hiding
///   *does* cost is dead keystrokes — arrowing across an invisible `**` looked
///   like the caret had stopped — so [_snapOutOfHiddenMarkers] steps the caret
///   over a marker run in whichever direction it was already travelling.
/// * **Editing at the edges** would otherwise leave half a marker behind
///   (Backspace after `**bold**` used to produce `**bold*`, which un-bolds the
///   word and prints two asterisks). [markerAwareDelete] answers that.
///
/// The raw text buffer is unchanged — only the *rendering* transforms — so the
/// stored Markdown stays exactly what the user typed. Every code path is
/// guarded by a coverage check: if span-building ever fails to reproduce the
/// text verbatim, it falls back to an unstyled span, so editing can never
/// corrupt or desync.
class LiveMarkdownController extends TextEditingController {
  LiveMarkdownController({super.text, required bool dark}) : _dark = dark;

  /// Light or dark, set by the engine on every build.
  ///
  /// A setter rather than a field because the atom cache keys on what an atom
  /// was built FROM, and an atom is built from a style this decides. Without
  /// the clear, switching theme left every picture, card and equation drawn
  /// in the old one until its text happened to move.
  bool get dark => _dark;
  set dark(bool v) {
    if (_dark == v) return;
    _dark = v;
    _atomCache.clear();
  }

  bool _dark;

  /// Resolves an in-flow image reference (`sha256:<hash>`) to bytes, so the
  /// picture is shown WHILE the block is being edited and not only after the
  /// caret leaves it. Null, or a reference this cannot resolve, falls back to
  /// the dimmed source text — which is all this editor used to do.
  Uint8List? Function(String src)? imageResolver;

  /// Called after the controller has rewritten its own text, which an image
  /// resize and an inline-equation edit both do. A programmatic edit never
  /// fires `TextField.onChanged`, so without this the change would draw
  /// correctly and then never be saved.
  VoidCallback? onSelfEdit;

  /// A person clicked an equation sitting in a sentence. Offsets are into the
  /// buffer and cover the whole `$…$`; the rect is in global coordinates, for
  /// anchoring the editor, and `tapGlobal` is the click itself, also global —
  /// where the caret lands once the equation opens. Null leaves inline
  /// equations as plain drawings, which is what a read-only surface wants.
  void Function(int start, int end, String latex, Rect anchor, Offset tapGlobal)?
      onMathTap;

  /// **What this block's inline atoms are, and what they may do.**
  ///
  /// Null on a surface with no note behind it (a preview, a test), and an
  /// atom then draws as its alt text — which is exactly what a renderer that
  /// cannot draw it should show.
  InlineAtomHost? atomHost;

  /// **Does this equation have a graph worth pointing at right now?**
  ///
  /// Supplied by the session, which is the only thing here that can reach the
  /// page. Asked per equation and answered with a colour or null, so the
  /// controller never learns what a graph is.
  Color? Function(String latex)? graphLinkTint;

  /// The buffer offset of the opening dollar of the equation being edited IN
  /// PLACE, or null when none is. While set, the math branch of
  /// [buildTextSpan] mounts [mathEditorBuilder] instead of the read-only atom,
  /// so the equation is edited exactly where it sits in the sentence
  /// (v0.20 §B.2).
  int? editingMathAt;

  /// Builds the live equation editor for the span at [editingMathAt]. Owned
  /// by the session — the SPAN is rebuilt on every keystroke, so nothing that
  /// must survive one may live in the widget this returns.
  Widget Function(String latex, TextStyle base)? mathEditorBuilder;

  /// Rebuild the span tree without a text change. Entering and leaving
  /// in-place equation editing changes what the span SHOWS, not what the
  /// buffer HOLDS, and nothing else tells the field to re-ask for spans.
  void refreshSpans() => notifyListeners();

  /// The `\$…\$` (or bare `\$\$`) whose SOURCE range contains [offset],
  /// edges included — or null. `start` is the opening dollar, `end` one past
  /// the closing one, `inner` the LaTeX between. The session's caret-crossing
  /// and Backspace-at-the-edge rules are built on this.
  ({int start, int end, String inner})? mathRunNear(int offset) {
    for (final r in _runs()) {
      if (r.kind != MdRunKind.math) continue;
      final s = r.start - 1; // the run records the HIDDEN remainder
      if (offset >= s && offset <= r.end) {
        // The inner sheds however many dollars wrap it — one for $x$, two
        // for the display form — so what reaches MathEditor.open is LaTeX,
        // never delimiters. An inner cannot itself contain a dollar (the
        // grammar forbids it), so trimming is exact.
        final full = text.substring(s, r.end);
        var a = 0, b = full.length;
        while (a < b && full.codeUnitAt(a) == 0x24) {
          a++;
        }
        while (b > a && full.codeUnitAt(b - 1) == 0x24) {
          b--;
        }
        return (start: s, end: r.end, inner: full.substring(a, b).trim());
      }
    }
    return null;
  }

  /// Replace the `$…$` at [start]..[end] with [latex], or remove it when
  /// [latex] is empty. Used by the inline equation editor, which cannot go
  /// through the field: the field never sees a keystroke aimed at a
  /// `WidgetSpan`.
  void replaceMathAt(int start, int end, String latex,
      {bool keepEmptyPair = false, int? caretAt, int dollars = 1}) {
    // `start == end` is LEGITIMATE: it means the equation is currently
    // zero-length, which is exactly what happens the moment a person clears
    // the card to retype. Rejecting it left the caller's idea of where the
    // equation was running ahead of the buffer, so the next keystroke wrote
    // over the words AFTER the equation instead of replacing it — reported as
    // "emptying an inline equation then typing again eats the words after it".
    // Only a genuinely inverted or out-of-range span is refused.
    if (start < 0 || end > text.length || start > end) return;
    final tidy = latex.trim();
    // [keepEmptyPair]: while the equation is being edited IN PLACE, an
    // emptied one must stay `$$` — removing the dollars would unmount the
    // very editor the person is typing into. The pair is swept on close.
    final wrap = r'$' * dollars;
    final next = tidy.isEmpty
        ? (keepEmptyPair ? '\$\$' : '')
        : '$wrap$tidy$wrap';
    value = TextEditingValue(
      text: text.replaceRange(start, end, next),
      selection: TextSelection.collapsed(offset: caretAt ?? (start + next.length)),
      composing: TextRange.empty,
    );
    onSelfEdit?.call();
  }

  /// Ask the host to widen the block by [extra] logical pixels — see
  /// `OnoteEditSession.requestExtraWidth`. Null means the box cannot grow, and
  /// a picture then clamps to it exactly as it did before.
  void Function(double extra)? requestExtraWidth;

  /// A picture being dragged to another place (#121). The session decides
  /// where it lands; the controller only says which line was picked up.
  void Function(int lineStart, int lineEnd, String line, PictureDrag phase,
      Offset global)? onPictureDrag;

  /// Resolved blobs, so a repaint per keystroke is not a SQLite read per
  /// keystroke. A miss is never cached: the bytes may still be arriving from a
  /// sync, and a notebook the user never leaves would remember the gap forever.
  final Map<String, Uint8List> _blobCache = {};

  Uint8List? _resolveImage(String src) {
    final hit = _blobCache[src];
    if (hit != null) return hit;
    final bytes = imageResolver?.call(src);
    if (bytes != null) _blobCache[src] = bytes;
    return bytes;
  }

  /// Rewrite the ` =WxH` suffix of the image reference occupying
  /// [lineStart]..[lineEnd]. [was] is the line as it read when the drag began.
  ///
  /// The offsets are captured at span-build time and used at drag-end, so they
  /// can be stale — another block's save, an undo, a paste. Rather than trust
  /// them, this re-reads the range and does nothing at all unless it still
  /// holds the same line. A resize that quietly lands on the wrong text would
  /// be a corruption; a resize that quietly does nothing is a lost drag.
  void resizeImageLine(
      int lineStart, int lineEnd, String was, double w, double h) {
    if (lineStart < 0 || lineEnd > text.length || lineStart > lineEnd) return;
    if (text.substring(lineStart, lineEnd) != was) return;
    final m = _imageLineRe.firstMatch(was);
    if (m == null) return;
    final next = '${m.group(1)}![${m.group(2)}](${m.group(3)} '
        '=${w.round()}x${h.round()})';
    if (next == was) return;

    final delta = next.length - was.length;
    int adj(int o) => o <= lineStart
        ? o
        : (o >= lineEnd ? o + delta : lineStart + next.length);
    final sel = selection;
    value = TextEditingValue(
      text: text.replaceRange(lineStart, lineEnd, next),
      selection: sel.isValid
          ? TextSelection(
              baseOffset: adj(sel.baseOffset), extentOffset: adj(sel.extentOffset))
          : sel,
      composing: TextRange.empty,
    );
    onSelfEdit?.call();
  }

  // The inline grammar lives in markdown/md_syntax.dart, shared with the read
  // renderer. `#{1,3}`, not `#{1,6}`: the reader draws three levels, so a
  // fourth hash used to look like a heading while typing and print its hashes
  // when read.
  static final _inlineRe = mdInlineRe;
  static final _headingRe = mdHeadingRe;

  /// The same line shapes md_render gives extra vertical room to — kept
  /// textually in step with `_reCheckbox` / `_reQuote` there.
  static final _checkboxLineRe = RegExp(r'^([ 	]*)[-*+] \[( |x|X)\]');
  static final _quoteLineRe = RegExp(r'^>\s?');

  /// **The two dialects share a shape, and only the scheme tells them apart.**
  ///
  /// `![alt](sha256:…)` is a picture and `![alt](onote://atom/…)` is a table,
  /// and [_imageLineRe] matches BOTH. A table on a line of its own — which is
  /// where a converted table and a newly inserted one both are — was therefore
  /// being taken for a picture whose blob could not be found, and drawn as its
  /// own dim reference text.
  ///
  /// The inline grammar has always drawn this distinction (`md_syntax.dart`,
  /// and `inline_atom_test.dart` pins it); this is the LINE grammar, which has
  /// its own copy, and the copy did not know.
  static bool _isAtomRef(String src) => src.startsWith(InlineAtom.scheme);

  /// A whole line that is nothing but an image reference — the in-flow form
  /// (Data Model §5.1). Line-anchored to match the renderer exactly, so what
  /// the editor draws is precisely what read mode turns into a picture.
  /// Groups: 1 indent, 2 alt, 3 src, 4 width, 5 height.
  static final _imageLineRe =
      RegExp(r'^(\s*)!\[([^\]]*)\]\(([^)\s]+)(?:\s+=(\d+)x(\d+))?\)\s*$');
  // Every marker the reader honours — `+` and `1)` were missing, so those
  // lines were styled as prose while typing and as lists when read.
  // The gap is `[ \t]+`, matching the shared line grammar. Demanding exactly
  // ONE space made a tab-gapped or double-spaced list line prose to the
  // editor and a list to the reader and to the key engine — so it still
  // jumped sideways on click-in, and Enter continued a list the editor did
  // not believe existed.
  static final _prefixRe = RegExp(
      r'^([ \t]*)([-*+] \[[ xX]\][ \t]+|[-*+][ \t]+|\d{1,9}[.)][ \t]+|>[ \t]?)');

  /// The width the field lays its paragraph out at, or null while it is not
  /// known. Set by the engine from the field's own constraints, less
  /// [kEditorCaretMargin]; null simply turns the hanging indent off, which is
  /// exactly how this file behaved before it existed.
  double? layoutWidth;

  // ── Inline runs, scanned once per text ───────────────────────────────────
  //
  // The same scan [_inline] performs, hoisted so the caret logic and the
  // deletion helper agree with the renderer by construction rather than by
  // inspection. `live_hidden_markers_test.dart` cross-checks the ranges this
  // returns against the spans `buildTextSpan` actually draws at a hairline, so
  // the two cannot drift apart unnoticed.
  String? _runsFor;
  List<_MdRun>? _runsCache;

  /// Every inline construct whose markers this controller HIDES, in source
  /// offsets. Links, bare URLs and `$math$` are excluded because [_inline]
  /// deliberately leaves those legible (`openLen = closeLen = 0`).
  List<_MdRun> _runs([String? of]) {
    final t = of ?? text;
    if (_runsFor == t) return _runsCache!;
    final out = <_MdRun>[];
    var pos = 0;
    for (final line in t.split('\n')) {
      _lineRuns(line, pos, out);
      pos += line.length + 1;
    }
    _runsFor = t;
    return _runsCache = out;
  }

  /// The source ranges the user cannot see: the marker characters of every
  /// styled run. Public so `live_hidden_markers_test.dart` can hold it against
  /// the spans [buildTextSpan] actually draws at a hairline — the caret logic
  /// and the renderer have to agree about what is invisible, and the only way
  /// to keep two scans of the same grammar honest is to compare them.
  List<TextRange> hiddenMarkerRanges([String? of]) => [
        for (final r in _runs(of)) ...[
          if (r.openLen > 0)
            TextRange(start: r.start, end: r.start + r.openLen),
          if (r.closeLen > 0) TextRange(start: r.end - r.closeLen, end: r.end),
        ]
      ];

  /// **[s, e) without the invisible markers at either end** — the
  /// characters somebody actually selected.
  ///
  /// Markers have no width, so a drag across a word can start or end on
  /// either side of them: over `{{#e53935 **w**}}` the same visible selection
  /// can arrive as 0–17, 10–15 or 12–13. The toolbar's toggles look for the
  /// run AROUND a selection, and only the last of those is inside anything —
  /// so un-bolding a red bold word, picked out by dragging, bolded it a second
  /// time instead. Asking here first makes all three the same selection.
  ///
  /// Style markers only. An equation or a table is drawn as one object
  /// standing on its first character with the rest hidden, and shrinking into
  /// that hidden tail would cut its source in half.
  TextRange visibleSelection(int s, int e) {
    final marks = [
      for (final r in _runs())
        if (r.kind == MdRunKind.marker) ...[
          if (r.openLen > 0) TextRange(start: r.start, end: r.start + r.openLen),
          if (r.closeLen > 0) TextRange(start: r.end - r.closeLen, end: r.end),
        ]
    ];
    bool hidden(int i) => marks.any((m) => i >= m.start && i < m.end);
    var a = s, b = e;
    while (a < b && hidden(a)) {
      a++;
    }
    while (b > a && hidden(b - 1)) {
      b--;
    }
    return TextRange(start: a, end: b);
  }

  static void _lineRuns(String line, int lineStart, List<_MdRun> out) {
    if (line.isEmpty) return;
    // Whole-line constructs are drawn as one object with the rest of the
    // source trailing hidden; they have no inline runs of their own.
    final imgLine = _imageLineRe.firstMatch(line);
    if (imgLine != null && !_isAtomRef(imgLine.group(3)!)) return;
    var from = 0;
    final h = _headingRe.firstMatch(line);
    if (h != null) {
      from = h.end;
    } else if (!mdDividerRe.hasMatch(line)) {
      final p = _prefixRe.firstMatch(line);
      if (p != null) from = p.end;
    }
    _inlineRuns(line.substring(from), lineStart + from, out, 0);
  }

  /// One level of [_lineRuns]: the same levels [_inline] draws, asked through
  /// the same [_opens], so the caret is told about every hidden marker the
  /// renderer hides — including those of a run inside another run.
  static void _inlineRuns(
      String sub, int regionStart, List<_MdRun> out, int depth) {
    for (final m in _inlineRe.allMatches(sub)) {
      final c = classifyInline(m);
      // An inline equation is drawn as ONE object, so everything after the
      // code unit it stands on — `frac{1}{2}$` and all — is invisible. The
      // caret has to cross the whole of it in one step, or a person pressing
      // Left inside their own sentence gets twelve dead keystrokes. Recorded
      // as a single hidden span from just after the object to the end.
      if (c.kind == MdInline.math ||
          c.kind == MdInline.mathDisplay ||
          c.kind == MdInline.mathPadded ||
          c.kind == MdInline.mathEmpty) {
        out.add((
          start: regionStart + m.start + 1,
          end: regionStart + m.end,
          openLen: m.end - m.start - 1,
          closeLen: 0,
          kind: MdRunKind.math,
        ));
        continue;
      }
      // An atom is drawn as ONE object standing on the reference's first
      // character, so the other forty-odd characters of
      // `![3x2 table](onote://atom/0198…)` are invisible. The caret crosses
      // the whole of it in one step, exactly as it does an equation —
      // otherwise Left inside a sentence gives forty dead keystrokes.
      if (c.kind == MdInline.atom) {
        out.add((
          start: regionStart + m.start + 1,
          end: regionStart + m.end,
          openLen: m.end - m.start - 1,
          closeLen: 0,
          kind: MdRunKind.atom,
        ));
        continue;
      }
      // **A link hides its address, so the caret must be told about it.**
      //
      // This is the same marker run everything else gets, and registering it
      // here is what buys the whole of the behaviour: `_snapOutOfHiddenMarkers`
      // steps the caret across `](https://…)` in one press instead of through
      // sixty invisible characters, and `markerAwareDelete` makes Backspace at
      // either edge mean what it means everywhere else. Leaving links out of
      // this table was the reason the old code had to leave their source
      // visible — the objection in its own comment was "the caret walking
      // through characters nobody can see", and that machinery is the answer
      // to it. It arrived after the comment did.
      if (c.kind == MdInline.wikiLink || c.kind == MdInline.extLink) {
        final mk = linkMarkers(c.kind, c.label, sub.substring(m.start, m.end));
        if (mk == null) continue; // drawn as source; nothing is hidden
        out.add((
          start: regionStart + m.start,
          end: regionStart + m.end,
          openLen: mk.openLen,
          closeLen: mk.closeLen,
          kind: MdRunKind.marker,
        ));
        if (_opens(c.kind, mk.openLen, mk.closeLen, depth)) {
          _inlineRuns(c.label!, regionStart + m.start + mk.openLen, out,
              depth + 1);
        }
        continue;
      }
      // A bare URL is its own label: there is nothing to hide, and hiding
      // half of it would leave the caret walking through the other half.
      if (c.kind == MdInline.bareUrl) continue;
      if (c.openLen <= 0 && c.closeLen <= 0) continue;
      out.add((
        start: regionStart + m.start,
        end: regionStart + m.end,
        openLen: c.openLen,
        closeLen: c.closeLen,
        kind: MdRunKind.marker,
      ));
      if (_opens(c.kind, c.openLen, c.closeLen, depth)) {
        _inlineRuns(c.inner, regionStart + m.start + c.openLen, out, depth + 1);
      }
    }
  }

  /// Does a run of [kind] get its inner text walked again, at [depth]?
  ///
  /// Asked by the renderer and by the caret table alike, so they cannot
  /// disagree. A link only opens when its address is actually hidden
  /// (both markers known): drawn as source, its words are source too.
  static bool _opens(MdInline kind, int openLen, int closeLen, int depth) =>
      depth < kInlineNestDepth &&
      inlineKindNests(kind) &&
      (kind != MdInline.extLink || (openLen > 0 && closeLen > 0));

  @override
  set value(TextEditingValue newValue) {
    super.value = _snapOutOfHiddenMarkers(
        _keepObjectLinesWhole(_guardObjects(newValue)));
  }

  String? _objectsFor;
  List<({int start, int end})>? _objectsCache;

  /// **The spans that are drawn as ONE object**, in source offsets.
  ///
  /// A table, an inline equation, an in-flow picture and a flashcard are the
  /// same trick: one widget stands on the construct's FIRST code unit and the
  /// rest of the source trails behind it at a hairline, so the paragraph keeps
  /// exactly as many code units as the buffer and not one caret offset moves.
  ///
  /// What that costs is this. Every offset from that first character to the
  /// end of the construct is laid out in the SAME place - hard against the
  /// object's right edge - so a click beside a table, or Left from just past
  /// it, lands the caret at `start + 1`, which looks like "after the table"
  /// and is in fact between the `!` and the `[`. The next keystroke splices a
  /// character into the reference, it stops matching, and the table is
  /// replaced by forty characters of its own URL.
  ///
  /// So an object has exactly two legal caret positions: before it and after
  /// it. [_snapOutOfHiddenMarkers] keeps the caret to those two, and
  /// [_guardObjects] is the floor under that for anything that arrives
  /// without a caret ever having been there.
  List<({int start, int end})> _objectRanges([String? of]) {
    final t = of ?? text;
    if (_objectsFor == t) return _objectsCache!;
    final out = <({int start, int end})>[];
    for (final r in _runs(t)) {
      // The run records the HIDDEN remainder, so the object itself starts one
      // character earlier - on the code unit its widget stands on.
      //
      // **Equations are deliberately not in here.** They are drawn with the
      // same trick and they have the same hole, but an equation is OPENED by
      // putting the caret inside it: the session's own editor writes at
      // offsets between the dollars, and the click that opens one resolves to
      // an offset inside the run. Fencing that off does not protect an
      // equation, it stops anybody editing one. The distinction that matters
      // is further down in [_guardObjects]: a mangled equation is still all
      // of its own data, sitting there to be typed back into shape, while a
      // mangled atom reference is a pointer to a payload nothing can reach.
      if (r.kind == MdRunKind.atom) {
        out.add((start: r.start - 1, end: r.end));
      }
    }
    // Pictures and flashcards take a whole line and are not in `_runs` at all
    // - `_lineRuns` returns before it reaches them. They are drawn with the
    // same placeholder arithmetic and have exactly the same hole.
    out.addAll(_lineObjects(t));
    _objectsFor = t;
    return _objectsCache = out;
  }

  /// **The objects that take a whole line** — an in-flow picture, and a card
  /// written into the prose — as ranges covering the whole line, indent
  /// included. Each is drawn only while its reference is the whole of its
  /// line, which is what [_keepObjectLinesWhole] protects.
  static List<({int start, int end})> _lineObjects(String t) {
    final out = <({int start, int end})>[];
    var pos = 0;
    for (final line in t.split('\n')) {
      final img = _imageLineRe.firstMatch(line);
      if (img != null && !_isAtomRef(img.group(3)!)) {
        out.add((start: pos + img.start, end: pos + img.end));
      }
      pos += line.length + 1;
    }
    return out;
  }

  /// **A picture, or a card, keeps its line to itself** — whatever arrives
  /// beside it.
  ///
  /// Both are drawn only while their reference is the whole of its line, so
  /// text that lands next to one turns it back into its source: a hash where
  /// the picture was. Typing just after a picture, deleting a selection up to
  /// one so that its line joins the line above, pasting a copied picture into
  /// the middle of a sentence — each broke it the same way. So an edit that
  /// leaves one sharing its line is given the line break that keeps it whole:
  /// what was typed after a picture goes on the next line, what was typed
  /// before it on the line above, and a line that would have joined it stays
  /// where it was.
  ///
  /// Two cases, both narrow on purpose, because this runs on every edit:
  ///
  ///  * an object that was **already a whole line**, right beside the edit;
  ///  * an edit that inserted **exactly one picture reference** — a paste of
  ///    one that was copied, which is what selecting a picture is for.
  ///
  /// Never anything else. A note opened with a reference in mid-sentence — an
  /// import, an older build — is left exactly as it was written, and an edit
  /// that rewrites an object's inside (a picture resized, a card retyped)
  /// leaves it a whole line and so is not touched either.
  TextEditingValue _keepObjectLinesWhole(TextEditingValue next) {
    final a = value.text, b = next.text;
    if (a == b) return next;
    // The edit, as "a[p, ea) became b[p, eb)" — the same reading as
    // [_guardObjects].
    final shorter = a.length < b.length ? a.length : b.length;
    var p = 0;
    while (p < shorter && a.codeUnitAt(p) == b.codeUnitAt(p)) {
      p++;
    }
    var ea = a.length, eb = b.length;
    while (ea > p && eb > p && a.codeUnitAt(ea - 1) == b.codeUnitAt(eb - 1)) {
      ea--;
      eb--;
    }

    // Where a line break goes, in b.
    final breaks = <int>{};
    void isolate(int rs, int re) {
      final ls = rs == 0 ? 0 : b.lastIndexOf('\n', rs - 1) + 1;
      var le = b.indexOf('\n', re);
      if (le < 0) le = b.length;
      if (b.substring(ls, rs).trim().isNotEmpty) breaks.add(rs);
      if (b.substring(re, le).trim().isNotEmpty) breaks.add(re);
    }

    // 1. A whole-line object the edit happened right beside.
    for (final o in _lineObjects(a)) {
      final before = ea <= o.start; // the edit is above or to the left of it
      final after = p >= o.end; //    ...or below or to the right
      if (!before && !after) continue; // it reached inside — not this rule's
      if (p != o.end && ea != o.start) continue; // not right beside it
      final shift = before ? eb - ea : 0;
      final rs = o.start + shift, re = o.end + shift;
      if (re > b.length || b.substring(rs, re) != a.substring(o.start, o.end)) {
        continue;
      }
      isolate(rs, re);
    }

    // 2. Exactly one picture reference, pasted.
    final inserted = b.substring(p, eb);
    final trimmed = inserted.trim();
    if (trimmed.isNotEmpty && !trimmed.contains('\n')) {
      final m = _imageLineRe.firstMatch(trimmed);
      if (m != null && !_isAtomRef(m.group(3)!)) {
        final rs = p + inserted.indexOf(trimmed);
        isolate(rs, rs + trimmed.length);
      }
    }
    if (breaks.isEmpty) return next;

    // Right to left, so each insertion leaves the offsets before it alone. A
    // caret exactly at a break stays before it: typed text in front of a
    // picture keeps the caret at the end of that text, on the line above.
    var text = b;
    int past(int o) {
      var n = o;
      for (final at in breaks) {
        if (o > at) n++;
      }
      return n;
    }

    for (final at in breaks.toList()..sort((x, y) => y.compareTo(x))) {
      text = text.replaceRange(at, at, '\n');
    }
    final sel = next.selection;
    final comp = next.composing;
    return TextEditingValue(
      text: text,
      selection: sel.isValid
          ? sel.copyWith(
              baseOffset: past(sel.baseOffset),
              extentOffset: past(sel.extentOffset))
          : sel,
      composing: comp.isValid
          ? TextRange(start: past(comp.start), end: past(comp.end))
          : comp,
    );
  }

  /// **Select the picture at [lineStart]..[lineEnd]**, whole — what clicking
  /// one does, so it can be copied, cut or deleted like anything else that is
  /// selected. [was] is the line as it read when the picture was drawn; the
  /// offsets can be stale by the time a click lands, and a selection quietly
  /// placed on the wrong text would be worse than none.
  void pickObject(int lineStart, int lineEnd, String was) {
    if (lineStart < 0 || lineEnd > text.length || lineStart > lineEnd) return;
    if (text.substring(lineStart, lineEnd) != was) return;
    selection = TextSelection(baseOffset: lineStart, extentOffset: lineEnd);
  }

  /// The whole-line picture at text offset [at], or null — for a first click
  /// into a box that lands on one.
  ({int start, int end, String line})? pictureAround(int at) {
    for (final o in _lineObjects(text)) {
      if (at < o.start || at > o.end) continue;
      final line = text.substring(o.start, o.end);
      final img = _imageLineRe.firstMatch(line);
      if (img == null || _isAtomRef(img.group(3)!)) return null; // a card
      return (start: o.start, end: o.end, line: line);
    }
    return null;
  }

  /// **An edit may never land inside an object.**
  ///
  /// The owner, on typing beside a table: *"it seems to insert it into the
  /// thing that renders the table so the hash comes up and the table
  /// disapears. This is very bad, this should never be able to ever happen"*.
  /// Quite right, and it is not a display glitch: the reference stops
  /// matching, so the payload is stranded with nothing pointing at it and the
  /// URL appears in the sentence. A note has lost its table.
  ///
  /// Keeping the caret out (above) is the fix for typing. This is the floor
  /// under it, because an edit can arrive at an offset no caret ever visited
  /// - a paste over a selection dragged through half a reference, an IME
  /// composition, a platform update against a selection one frame stale. It
  /// sits in `set value` rather than in an input formatter so that there is
  /// one door to guard rather than one per path.
  ///
  /// An insertion inside an object is moved AFTER it, which is where it looked
  /// like it was going. An edit that would eat PART of one takes the whole
  /// object instead: half a reference is worse than no reference, and an undo
  /// brings a table back where a broken URL cannot be turned back into one.
  ///
  /// **Atom references only, and that is not timidity.** An equation, a
  /// picture and a flashcard are written in their own source: the text IS the
  /// data, their own editors rewrite the inside of it on purpose (an equation
  /// retyped, a picture dragged to a new `=WxH`, a card's answer changed), and
  /// a mangled one is visible and can be typed back into shape. An atom
  /// reference is the opposite — it is a POINTER, its payload lives somewhere
  /// the text cannot reach, and nothing in the app ever writes inside one. A
  /// character spliced into it orphans the payload for good. So the caret is
  /// kept out of all four (above), and this last resort guards the one where
  /// there is no legitimate interior edit to be told apart from an accident.
  TextEditingValue _guardObjects(TextEditingValue next) {
    final a = value.text, b = next.text;
    if (a == b) return next;
    if (!a.contains(InlineAtom.scheme)) return next;
    final objs = InlineAtom.referencesIn(a)
        .map((r) => (start: r.start, end: r.end))
        .toList();
    if (objs.isEmpty) return next;
    // The edit, as "a[p, ea) became b[p, eb)".
    final shorter = a.length < b.length ? a.length : b.length;
    var p = 0;
    while (p < shorter && a.codeUnitAt(p) == b.codeUnitAt(p)) {
      p++;
    }
    var ea = a.length, eb = b.length;
    while (ea > p && eb > p && a.codeUnitAt(ea - 1) == b.codeUnitAt(eb - 1)) {
      ea--;
      eb--;
    }
    // **A deletion that lines up with whole objects is not an edit inside
    // one.** Every reference begins with `!`, so removing one that has a `!`
    // right after it (or right before it) reads, from both ends, as eating the
    // reference's tail and leaving its head: the common prefix runs one
    // character into the object. Widening that "edit" to the whole object then
    // ate the neighbouring `!` as well (#91). If some deletion of exactly the
    // length that went, starting a little earlier, turns the old text into the
    // new one and cuts no object, that is what happened.
    final gone = a.length - b.length;
    if (gone > 0 && _removesWholeObjects(a, b, p, gone, objs)) return next;
    for (final o in objs) {
      if (!(p > o.start && p < o.end) && !(ea > o.start && ea < o.end)) {
        continue;
      }
      final inserted = b.substring(p, eb);
      if (p == ea) {
        // **Where the caret says it went beats where the characters say.**
        // Comparing from both ends is ambiguous when the typed character is
        // already there: typing an exclamation mark just BEFORE a table reads
        // as an insertion one place to the right, which is inside it. The
        // selection knows better, so it gets the casting vote - but only when
        // it describes an edit that genuinely produces this text.
        final sel = next.selection;
        if (sel.isValid && sel.isCollapsed) {
          final q = sel.baseOffset - inserted.length;
          if (q >= 0 &&
              q != p &&
              q <= a.length &&
              q + inserted.length <= b.length &&
              !(q > o.start && q < o.end) &&
              a.replaceRange(q, q, b.substring(q, q + inserted.length)) == b) {
            return next;
          }
        }
        final at = o.end;
        return next.copyWith(
          text: a.replaceRange(at, at, inserted),
          selection: TextSelection.collapsed(offset: at + inserted.length),
          composing: TextRange.empty,
        );
      }
      final from = p < o.start ? p : o.start;
      final to = ea > o.end ? ea : o.end;
      return next.copyWith(
        text: a.replaceRange(from, to, inserted),
        selection: TextSelection.collapsed(offset: from + inserted.length),
        composing: TextRange.empty,
      );
    }
    return next;
  }

  /// True when [b] is [a] with [gone] characters removed from some start
  /// `s <= p` (every `s` the common prefix allows, looking back at most
  /// [gone] places and a bounded few more) and neither end of that removal
  /// falls inside one of [objs].
  static bool _removesWholeObjects(String a, String b, int p, int gone,
      List<({int start, int end})> objs) {
    final lowest = (p - gone - 8) < 0 ? 0 : p - gone - 8;
    for (var s = p; s >= lowest; s--) {
      if (a.substring(s + gone) != b.substring(s)) continue;
      final e = s + gone;
      final cuts = objs.any((o) =>
          (s > o.start && s < o.end) || (e > o.start && e < o.end));
      if (!cuts) return true;
    }
    return false;
  }

  /// Step a caret that has landed *between* the characters of an invisible
  /// marker out to the near edge, in the direction it was already moving.
  ///
  /// Without this, hiding the markers turned arrow keys into dead keystrokes:
  /// Left from the end of `**bold**` moved the caret from 8 to 7 to 6 with no
  /// visible change, because those two `*` are laid out at 0.01px. Two presses
  /// that appear to do nothing is exactly the kind of thing the owner's
  /// complaint was about.
  ///
  /// Only a MOVE is snapped, never an edit: after a keystroke the caret has to
  /// stay precisely where the edit put it, or a half-typed `**bold*` would
  /// have its caret yanked somewhere the next character does not belong.
  TextEditingValue _snapOutOfHiddenMarkers(TextEditingValue next) {
    final sel = next.selection;
    final old = value;
    if (!sel.isValid || !old.selection.isValid) return next;
    if (old.text != next.text) return next;
    final rs = _runs(next.text);
    final objs = _objectRanges(next.text);
    if (rs.isEmpty && objs.isEmpty) return next;

    int fix(int off, int from) {
      if (from == off) return off;
      // **An object is all or nothing**, and its two ends are the only places
      // a caret may be. Its own run below records only the HIDDEN remainder -
      // from `start + 1` - which left `start + 1` itself looking like an edge
      // when it is in fact the inside of the reference: between the `!` and
      // the `[`, where one keystroke ends a table. See [_objectRanges].
      for (final o in objs) {
        if (off > o.start && off < o.end) {
          return from < off ? o.end : o.start;
        }
      }
      for (final r in rs) {
        if (r.kind == MdRunKind.atom) continue;
        for (final edge in [
          (r.start, r.start + r.openLen),
          (r.end - r.closeLen, r.end),
        ]) {
          if (off > edge.$1 && off < edge.$2) {
            return from < off ? edge.$2 : edge.$1;
          }
        }
      }
      return off;
    }

    final base = fix(sel.baseOffset, old.selection.baseOffset);
    final extent = fix(sel.extentOffset, old.selection.extentOffset);
    if (base == sel.baseOffset && extent == sel.extentOffset) return next;
    return next.copyWith(
        selection: TextSelection(
            baseOffset: base,
            extentOffset: extent,
            affinity: sel.affinity,
            isDirectional: sel.isDirectional));
  }

  /// Backspace or Delete at the edge of a run whose markers cannot be seen.
  /// Returns null when the platform's own behaviour is already right.
  ///
  /// With the markers visible this needed no help — you could see the `*` you
  /// were about to delete. With them hidden, the default is actively wrong in
  /// three ways, and each one is a reported-class bug waiting to happen:
  ///
  /// * Backspace with the caret just past `**bold**` deleted the last `*`,
  ///   leaving `**bold*`: the word silently un-bolds AND two asterisks appear.
  ///   It deletes the last *visible* character instead — the `d`.
  /// * Backspace with the caret at the start of the word (just inside the
  ///   invisible `**`) ate the second `*`, same damage. It deletes the
  ///   character before the whole run instead, which is what "backspace at the
  ///   start of a word" means in every word processor.
  /// * Emptying a run left `****` behind — four visible asterisks that no
  ///   renderer matches. Deleting the last character of the inner text now
  ///   takes the markers with it.
  ///
  /// Delete (forward) is the mirror of all three.
  ///
  /// **And runs nest** (GitHub #17), so markers sit side by side: the end of
  /// `**{{#e53935 word}}**` is `}}` then `**`, both invisible. Asking one run
  /// at a time, the bold run's "last character before my closer" was the
  /// colour's `}`, and Backspace broke the colour. So the caret first steps
  /// over EVERY hidden marker beside it, the visible character beyond them is
  /// the one deleted, and if that empties runs — one, or several nested — the
  /// outermost emptied run goes whole.
  TextEditingValue? markerAwareDelete(TextEditingValue v,
      {required bool forward}) {
    final sel = v.selection;
    if (!sel.isValid || !sel.isCollapsed) return null;
    final at = sel.baseOffset;
    final t = v.text;
    // **An atom is one thing.** Backspace just after a table deletes the
    // table, not the last character of its id: a half-eaten reference would
    // spill `![3x2 table](onote://atom/0198…` into the paragraph as literal
    // text and strand the payload behind it. The run records the HIDDEN
    // remainder, so the reference itself starts one character earlier.
    for (final r in _runs(t)) {
      if (r.kind != MdRunKind.atom) continue;
      final from = r.start - 1;
      if (!forward && at == r.end) return _spliced(v, from, r.end);
      if (forward && at == from) return _spliced(v, from, r.end);
    }
    // **And a picture, or a card, standing on its line is one thing too.**
    // Backspace just after one took the `)` off the end of its reference,
    // which stopped it matching: the picture went and its hash appeared in
    // its place. The owner: *"pressing backspace here should delete the whole
    // thing."* Delete just before one is the mirror. The line it stood on
    // stays, empty, the way a paragraph does when a picture is deleted.
    for (final o in _lineObjects(t)) {
      if (o.end <= o.start) continue;
      if (!forward && at == o.end) return _spliced(v, o.start, o.end);
      if (forward && at == o.start) return _spliced(v, o.start, o.end);
    }
    final runs = [
      for (final r in _runs(t))
        if (r.kind == MdRunKind.marker) r
    ];
    if (runs.isEmpty) return null;
    final marks = [
      for (final r in runs) ...[
        if (r.openLen > 0) (start: r.start, end: r.start + r.openLen),
        if (r.closeLen > 0) (start: r.end - r.closeLen, end: r.end),
      ]
    ];

    // Step over every hidden marker between the caret and the next visible
    // character, in the direction of the delete.
    var p = at;
    var skipped = false;
    for (var moved = true; moved;) {
      moved = false;
      for (final m in marks) {
        if (forward ? (m.start == p && m.end > p) : (m.end == p && m.start < p)) {
          p = forward ? m.end : m.start;
          skipped = moved = true;
          break;
        }
      }
    }
    if (forward ? p >= t.length : p <= 0) return null; // nothing to delete

    // The visible character itself.
    final d0 = forward ? p : _prevBoundary(t, p);
    final d1 = forward ? _nextBoundary(t, p) : p;

    // The outermost run that deleting it would leave with nothing to show —
    // its markers go with it, and so does every run nested inside.
    ({int start, int end})? emptied;
    for (final r in runs) {
      final innerStart = r.start + r.openLen;
      final innerEnd = r.end - r.closeLen;
      if (d0 < innerStart || d1 > innerEnd) continue;
      var shown = innerEnd - innerStart;
      for (final m in marks) {
        if (m.start >= innerStart && m.end <= innerEnd) shown -= m.end - m.start;
      }
      if (shown - (d1 - d0) > 0) continue;
      if (emptied == null || r.end - r.start > emptied.end - emptied.start) {
        emptied = (start: r.start, end: r.end);
      }
    }
    if (emptied != null) return _spliced(v, emptied.start, emptied.end);
    // Nothing hidden in the way and nothing emptied: the platform's own
    // delete is already right.
    if (!skipped) return null;
    return forward ? _spliced(v, d0, d1, keep: at) : _spliced(v, d0, d1);
  }

  /// Surrogate-pair-safe neighbours: `**bold🙂**` must not lose half an emoji.
  static int _prevBoundary(String t, int at) {
    if (at <= 0) return 0;
    final i = at - 1;
    if (i > 0 && t.codeUnitAt(i) >= 0xDC00 && t.codeUnitAt(i) <= 0xDFFF) {
      return i - 1;
    }
    return i;
  }

  static int _nextBoundary(String t, int at) {
    if (at >= t.length) return t.length;
    final i = at + 1;
    final c = t.codeUnitAt(at);
    if (c >= 0xD800 && c <= 0xDBFF && i < t.length) return i + 1;
    return i;
  }

  static TextEditingValue _spliced(TextEditingValue v, int from, int to,
          {int? keep}) =>
      TextEditingValue(
        text: v.text.replaceRange(from, to, ''),
        selection: TextSelection.collapsed(offset: keep ?? from),
        composing: TextRange.empty,
      );

  @override
  TextSpan buildTextSpan(
      {required BuildContext context,
      TextStyle? style,
      required bool withComposing}) {
    final base = style ?? const TextStyle();
    final full = text;

    // Don't interfere with IME composition — render raw while composing.
    if (withComposing && value.composing.isValid && !value.composing.isCollapsed) {
      return TextSpan(text: full, style: base);
    }

    final lo = selection.isValid ? math.min(selection.baseOffset, selection.extentOffset) : -1;
    final hi = selection.isValid ? math.max(selection.baseOffset, selection.extentOffset) : -1;

    try {
      final children = <InlineSpan>[];
      var pos = 0;
      final lines = full.split('\n');
      for (var i = 0; i < lines.length; i++) {
        _buildLine(lines[i], pos, base, lo, hi, children);
        pos += lines[i].length;
        if (i < lines.length - 1) {
          children.add(const TextSpan(text: '\n'));
          pos += 1;
        }
      }
      final root = TextSpan(style: base, children: children);
      // Safety net: verify exact text coverage.
      final buf = StringBuffer();
      void collect(InlineSpan s) {
        // A placeholder is asked what source text it stands for, so a picture
        // drawn in place of its reference is still proven — character for
        // character — to be the reference and nothing else.
        if (s is _SourceSpan) {
          buf.write(s.source);
        } else if (s is TextSpan) {
          if (s.text != null) buf.write(s.text);
          final ch = s.children;
          if (ch != null) ch.forEach(collect);
        }
      }

      collect(root);
      if (buf.toString() == full) {
        final done = (misspellings.isEmpty &&
                grammarMarks.isEmpty &&
                punctuationMarks.isEmpty &&
                fixedMarks.isEmpty)
            ? root
            : _underlineMisspellings(root, lo, hi);
        return _hangWrappedListLines(done, full, base);
      }
    } catch (_) {/* fall through */}
    return TextSpan(text: full, style: base);
  }

  /// Misspelled ranges, in raw-text offsets. Set by the editing session; see
  /// `spell/spell_checker.dart` for why the underlines are merged here rather
  /// than through Flutter's own spell-check pipeline.
  List<TextRange> _misspellings = const [];
  List<TextRange> get misspellings => _misspellings;
  set misspellings(List<TextRange> v) {
    if (identical(v, _misspellings)) return;
    _misspellings = v;
    notifyListeners();
  }

  /// Grammar and wording findings, in raw-text offsets: the blue line, set
  /// beside the red one for spelling. Where the two overlap, spelling wins —
  /// a misspelled word is the first thing to fix, and the grammar finding
  /// around it often disappears once it is.
  List<TextRange> _grammarMarks = const [];
  List<TextRange> get grammarMarks => _grammarMarks;
  set grammarMarks(List<TextRange> v) {
    if (identical(v, _grammarMarks)) return;
    _grammarMarks = v;
    notifyListeners();
  }

  /// Punctuation findings: the dotted line, in its own colour.
  List<TextRange> _punctuationMarks = const [];
  List<TextRange> get punctuationMarks => _punctuationMarks;
  set punctuationMarks(List<TextRange> v) {
    if (identical(v, _punctuationMarks)) return;
    _punctuationMarks = v;
    notifyListeners();
  }

  /// A word the app has just corrected by itself, marked quietly for as long as
  /// the "put it back" marker is up. Lowest of the four: a real finding on the
  /// same word shows as that.
  List<TextRange> _fixedMarks = const [];
  List<TextRange> get fixedMarks => _fixedMarks;
  set fixedMarks(List<TextRange> v) {
    if (identical(v, _fixedMarks)) return;
    _fixedMarks = v;
    notifyListeners();
  }

  // The styles are `spell/review_marks.dart`'s, shared with the review panel.
  static final _misspellingStyle = reviewUnderline(ReviewCategory.spelling);
  static final _grammarStyle = reviewUnderline(ReviewCategory.grammar);
  static final _punctuationStyle = reviewUnderline(ReviewCategory.punctuation);

  /// Re-split the finished span tree at misspelling boundaries and merge the
  /// wavy underline in.
  ///
  /// Deliberately a post-pass over the completed tree rather than a change to
  /// the line builder: it consumes and re-emits exactly the same characters in
  /// the same order, so the coverage invariant checked above cannot be broken
  /// by a boundary bug — the worst case is a wrongly-placed underline, never
  /// corrupted text.
  TextSpan _underlineMisspellings(TextSpan root, int caretLo, int caretHi) {
    // A word being typed must not flash red mid-word, so the range under the
    // caret is left alone until the caret leaves it.
    final spell = [
      for (final r in _misspellings)
        if (!(caretLo >= r.start && caretHi <= r.end)) r
    ];
    final gram = [
      for (final r in _grammarMarks)
        if (!(caretLo >= r.start && caretHi <= r.end)) r
    ];
    final punct = [
      for (final r in _punctuationMarks)
        if (!(caretLo >= r.start && caretHi <= r.end)) r
    ];
    // Not hidden under the caret: the word was just fixed, and the caret is
    // right behind it.
    final fixed = [..._fixedMarks];
    final ranges = [...spell, ...gram, ...punct, ...fixed];
    if (ranges.isEmpty) return root;

    var offset = 0;
    InlineSpan walk(InlineSpan span) {
      // Placeholders pass through untouched — but their SOURCE length still
      // has to be counted, or every misspelling after a picture would be
      // underlined some characters to the left of the word it belongs to.
      // (Filtering these out instead, which is what this did, deleted the
      // picture from the tree the moment the block contained a typo.)
      if (span is _SourceSpan) {
        offset += span.source.length;
        return span;
      }
      if (span is! TextSpan) return span;
      final text = span.text;
      final children = span.children;
      if (text == null) {
        return TextSpan(
          style: span.style,
          children: children?.map(walk).toList(),
        );
      }
      final start = offset;
      offset += text.length;
      // Hidden marker spans render at 0.1px — an underline there is noise.
      final hidden = (span.style?.fontSize ?? 99) <= 1;
      final overlapping = hidden
          ? const <TextRange>[]
          : [
              for (final r in ranges)
                if (r.start < start + text.length && r.end > start) r
            ];
      if (overlapping.isEmpty) {
        return TextSpan(
            text: text,
            style: span.style,
            children: children?.map(walk).toList());
      }
      // Cut points inside this span, in order.
      final cuts = <int>{0, text.length};
      for (final r in overlapping) {
        cuts.add((r.start - start).clamp(0, text.length));
        cuts.add((r.end - start).clamp(0, text.length));
      }
      final points = cuts.toList()..sort();
      final pieces = <InlineSpan>[];
      for (var i = 0; i < points.length - 1; i++) {
        final a = points[i], b = points[i + 1];
        if (a == b) continue;
        bool covers(List<TextRange> rs) => rs.any((r) =>
            r.start <= start + a &&
            r.end >= start + b &&
            overlapping.contains(r));
        final mark = covers(spell)
            ? _misspellingStyle
            : covers(gram)
                ? _grammarStyle
                : covers(punct)
                    ? _punctuationStyle
                    : covers(fixed)
                        ? correctedUnderline
                        : null;
        pieces.add(TextSpan(
          text: text.substring(a, b),
          style: mark != null
              ? (span.style ?? const TextStyle()).merge(mark)
              : span.style,
        ));
      }
      return TextSpan(
        style: span.style,
        children: [...pieces, ...?children?.map(walk)],
      );
    }

    return walk(root) as TextSpan;
  }

  // ── Hanging indent for WRAPPED list lines ────────────────────────────────
  //
  // "if i have a dotpoint that goes over multiple lines when its in view mode
  // it renders properly where both lines start at the same indent, however
  // when editing the second (and further) lines push all the way left to the
  // edge of the box, this shouldnt happen."
  //
  // The read renderer gets this free: a list line there is a Row of
  // [gutter, Expanded(Text)], so every wrapped line lands on the body indent.
  // The editor is ONE paragraph inside one TextField, and Flutter has no
  // per-paragraph hanging indent — `dart:ui`'s ParagraphStyle carries no
  // text-indent at all, and a leading span per wrapped line is impossible
  // because nobody knows where the wraps are until after layout.
  //
  // So the wraps are worked out first, and then made to hang with two moves
  // per wrapped line. Both matter, and the first one alone does NOT work:
  //
  //  1. The SPACE the line wrapped on becomes a `hang`-wide empty box. A
  //     WidgetSpan is exactly one code unit — the same trick the bullet gutter
  //     and the in-flow picture already use — so the paragraph keeps precisely
  //     as many code units as the buffer and not one caret offset moves.
  //  2. The last character of the PREVIOUS line gets extra trailing letter
  //     spacing, sized so that box can no longer fit at the end of that line.
  //
  // Without (2) the box simply sits in the slack at the end of the previous
  // line and nothing is indented. That was measured, not guessed: standing the
  // wrapped line's first CHARACTER in a `hang + charWidth` box — the obvious
  // approach — produced line starts of 14/23/34/46 where the true wraps were
  // 14/22/33/46, i.e. every box but the first was dragged back onto the line
  // above, taking one letter of the following word with it and leaving a 22px
  // hole before it. An object is a break opportunity like any other; the only
  // way to keep it off the previous line is to leave it no room there.
  //
  // The padding in (2) is invisible: it is trailing advance on the last
  // character of a line, with nothing drawn after it, and it is sized to leave
  // the line exactly `hang - 0.5` px short of full, so it can never push that
  // line's last word onto the next one.
  //
  // Everything is verified against a real layout before it is drawn — an
  // indent in the middle of a sentence is far worse than no indent — and any
  // item that cannot be made to hang cleanly (a word longer than the whole
  // line, so it wraps mid-word with no space to stand a box on) is left
  // exactly as it was rather than being half-done.

  /// One item's plan: which spaces become gutters, and which characters carry
  /// the trailing padding that keeps those gutters off the line above.
  static const double _kHangEpsilon = 0.5;

  /// Steps the hanging-indent pass has taken (spans visited, keys probed). A
  /// test compares a short list with one four times as long, which is how a
  /// pass that rescans everything per item is told from one that does not.
  @visibleForTesting
  static int debugHangSteps = 0;

  TextSpan _hangWrappedListLines(TextSpan root, String full, TextStyle base) {
    final width = layoutWidth;
    if (width == null || width <= 0) return root;

    final bodies = <_ListBody>[];
    var pos = 0;
    for (final line in full.split('\n')) {
      final p = mdDividerRe.hasMatch(line) ? null : _prefixRe.firstMatch(line);
      if (p != null && _markerGlyph(p.group(2)!) != null) {
        final hang = math.max(
            indentPx(p.group(1)!.length, base.fontSize), kBulletGutter);
        // A gutter that leaves no room for words would wrap one character per
        // line. Better to leave a very narrow box flush than unreadable.
        if (width - hang >= 48) {
          bodies.add((from: pos + p.end, to: pos + line.length, hang: hang));
        }
      }
      pos += line.length + 1;
    }
    if (bodies.isEmpty) return root;

    // One layout to find out whether anything wraps at all. The overwhelmingly
    // common block has no wrapped list line, and this is the only measurement
    // it pays for.
    final plain = _dimensioned(root, base);
    final firstPass = _visualLineStarts(root, plain, width);

    final gutters = <int, double>{};
    final pads = <int, double>{};
    // [firstPass] is in order, so "does a line start inside this item" is two
    // binary searches rather than a scan of every line per item.
    final index = _SpanIndex.of(root);
    for (final b in bodies) {
      if (!_anyIn(firstPass, b.from, b.to)) continue;
      _planItem(index, full, b, width, base, gutters, pads);
    }
    if (gutters.isEmpty) return root;

    // Verify against a real layout, and keep only what actually hangs. An
    // item whose gutter did not land at the start of a visual line is dropped
    // whole, so a bullet is never half-indented.
    for (var pass = 0; pass < 3 && gutters.isNotEmpty; pass++) {
      final built = _applyHangs(root, gutters, pads, base);
      final starts = _visualLineStarts(built.tree, built.dims, width).toSet();
      final bad = gutters.keys.where((g) => !starts.contains(g)).toSet();
      if (bad.isEmpty) return built.tree;
      for (final b in bodies) {
        if (bad.any((g) => g > b.from && g <= b.to)) {
          gutters.removeWhere((g, _) => g > b.from && g <= b.to);
          pads.removeWhere((k, _) => k >= b.from && k <= b.to);
        }
      }
    }
    return root;
  }

  /// Work out one list item's gutters and padding, or leave [gutters] and
  /// [pads] untouched if it cannot hang cleanly.
  void _planItem(_SpanIndex root, String full, _ListBody b, double width,
      TextStyle base, Map<int, double> gutters, Map<int, double> pads) {
    final avail = width - b.hang;
    final part = _slice(root, b.from, b.to, base);
    final tp = TextPainter(
        text: part.tree, textDirection: TextDirection.ltr, maxLines: null)
      ..setPlaceholderDimensions(part.dims)
      ..layout(maxWidth: avail);
    final starts = <int>[];
    for (final m in tp.computeLineMetrics()) {
      final y = math.max(0.0, m.baseline - 1);
      starts.add(tp.getLineBoundary(tp.getPositionForOffset(Offset(0, y))).start);
    }

    final myGutters = <int, double>{};
    final myPads = <int, double>{};
    for (var i = 1; i < starts.length; i++) {
      final at = b.from + starts[i]; // source offset of the wrapped line
      // The line has to have wrapped ON a space, or there is nothing to stand
      // the gutter box on. A word longer than the line breaks mid-word; that
      // item keeps today's flush-left behaviour rather than half of one.
      if (at - 1 < b.from || full[at - 1] != ' ') {
        tp.dispose();
        return;
      }
      // The last character with ink on the line above, and where it ends.
      var q = at - 2;
      while (q >= b.from && full[q] == ' ') {
        q--;
      }
      if (q < b.from) {
        tp.dispose();
        return;
      }
      final boxes = tp.getBoxesForSelection(
          TextSelection(baseOffset: q - b.from, extentOffset: q - b.from + 1));
      if (boxes.isEmpty) {
        tp.dispose();
        return;
      }
      final endX = boxes.last.right;
      // Leave the line too full for a `hang`-wide box, and no fuller: the
      // padding is trailing advance, so a line padded to `avail - hang + ε`
      // still holds every word it held before.
      final pad = avail - b.hang - endX + _kHangEpsilon;
      if (pad > 0) myPads[q] = pad;
      myGutters[at - 1] = b.hang;
    }
    tp.dispose();
    gutters.addAll(myGutters);
    pads.addAll(myPads);
  }

  /// Placeholder sizes for a tree with nothing injected.
  List<PlaceholderDimensions> _dimensioned(TextSpan root, TextStyle base) {
    final dims = <PlaceholderDimensions>[];
    final fs = base.fontSize ?? 14;
    void walk(InlineSpan s) {
      if (s is _SourceSpan) {
        dims.add(_dimOf(s, fs));
        return;
      }
      if (s is TextSpan) s.children?.forEach(walk);
    }

    walk(root);
    return dims;
  }

  static PlaceholderDimensions _dimOf(_SourceSpan s, double fs) =>
      PlaceholderDimensions(
        // Only the WIDTH steers line breaking; height and baseline move a line
        // box up and down and cannot change where it breaks, so a nominal
        // height here costs the prediction nothing.
        size: Size(s.width ?? 0, fs),
        alignment: s.alignment,
        baseline: s.baseline,
        baselineOffset: fs * 0.8,
      );

  /// Rebuild [root] with a gutter box at each offset in [gutters] and extra
  /// trailing advance on each character in [pads].
  ///
  /// Deliberately a post-pass over the finished tree, exactly like
  /// [_underlineMisspellings] and for the same reason: it consumes and re-emits
  /// the same characters in the same order, so the coverage invariant cannot be
  /// broken by a boundary bug here.
  ({TextSpan tree, List<PlaceholderDimensions> dims}) _applyHangs(
      TextSpan root,
      Map<int, double> gutters,
      Map<int, double> pads,
      TextStyle base) {
    final dims = <PlaceholderDimensions>[];
    final fs = base.fontSize ?? 14;
    var off = 0;
    // Every offset that gets a gutter or padding, in order, so each span finds
    // its own by binary search instead of scanning them all.
    final keys = _SortedKeys([...gutters.keys, ...pads.keys]);

    InlineSpan walk(InlineSpan span) {
      if (span is _SourceSpan) {
        dims.add(_dimOf(span, fs));
        off += span.source.length;
        return span;
      }
      if (span is! TextSpan) return span;
      final t = span.text;
      final kids = span.children;
      if (t == null) {
        return TextSpan(style: span.style, children: kids?.map(walk).toList());
      }
      final start = off;
      off += t.length;
      final hits = <int>{
        ...keys.within(start, start + t.length),
      }.toList();
      debugHangSteps += 1 + hits.length;
      if (hits.isEmpty) {
        return TextSpan(
            text: t, style: span.style, children: kids?.map(walk).toList());
      }
      final pieces = <InlineSpan>[];
      var cut = 0;
      for (final a in hits) {
        final i = a - start;
        if (i > cut) {
          pieces.add(TextSpan(text: t.substring(cut, i), style: span.style));
        }
        final st = span.style ?? base;
        if (gutters.containsKey(a)) {
          final sp = _SourceSpan(
            source: t.substring(i, i + 1),
            width: gutters[a],
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: SizedBox(width: gutters[a], height: fs),
          );
          dims.add(_dimOf(sp, fs));
          pieces.add(sp);
        } else {
          pieces.add(TextSpan(
              text: t.substring(i, i + 1),
              style: st.copyWith(
                  letterSpacing: (st.letterSpacing ?? 0) + pads[a]!)));
        }
        cut = i + 1;
      }
      if (cut < t.length) {
        pieces.add(TextSpan(text: t.substring(cut), style: span.style));
      }
      return TextSpan(
          style: span.style, children: [...pieces, ...?kids?.map(walk)]);
    }

    return (tree: walk(root) as TextSpan, dims: dims);
  }

  /// The spans covering source offsets [from]..[to], flattened.
  ///
  /// Used to measure ONE list item's body on its own, at the width its every
  /// visual line will really have. Flattening is safe here because every leaf
  /// this controller emits already carries a complete style — nothing relies on
  /// inheriting from a parent span.
  ({TextSpan tree, List<PlaceholderDimensions> dims}) _slice(
      _SpanIndex index, int from, int to, TextStyle base) {
    final dims = <PlaceholderDimensions>[];
    final out = <InlineSpan>[];
    final fs = base.fontSize ?? 14;
    // Start at the first leaf that reaches [from] (binary search) and stop at
    // the first that starts at or after [to]: an item costs its own spans, not
    // the whole block's.
    for (var k = index.firstReaching(from); k < index.leaves.length; k++) {
      final leaf = index.leaves[k];
      if (leaf.at >= to) break;
      debugHangSteps++;
      final span = leaf.span;
      if (span is _SourceSpan) {
        if (leaf.at >= from) {
          out.add(span);
          dims.add(_dimOf(span, fs));
        }
      } else if (span is TextSpan) {
        final t = span.text!;
        final a = math.max(leaf.at, from), b = math.min(leaf.at + t.length, to);
        if (b > a) {
          out.add(TextSpan(
              text: t.substring(a - leaf.at, b - leaf.at), style: span.style));
        }
      }
    }
    return (tree: TextSpan(style: base, children: out), dims: dims);
  }

  /// True when some entry of [sorted] is in (from, to].
  static bool _anyIn(List<int> sorted, int from, int to) {
    var lo = 0, hi = sorted.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (sorted[mid] > from) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    debugHangSteps++;
    return lo < sorted.length && sorted[lo] <= to;
  }

  /// Which source offset starts each visual line, at [width].
  List<int> _visualLineStarts(
      TextSpan tree, List<PlaceholderDimensions> dims, double width) {
    final tp = TextPainter(
        text: tree, textDirection: TextDirection.ltr, maxLines: null)
      ..setPlaceholderDimensions(dims)
      ..layout(maxWidth: width);
    final out = <int>[];
    for (final m in tp.computeLineMetrics()) {
      final y = math.max(0.0, m.baseline - 1);
      out.add(tp.getLineBoundary(tp.getPositionForOffset(Offset(0, y))).start);
    }
    tp.dispose();
    return out;
  }


  /// Text that is laid out but must occupy no space.
  ///
  /// `letterSpacing` and `wordSpacing` are added PER CHARACTER in logical
  /// pixels and are not scaled by `fontSize`, so shrinking the font alone left
  /// the base style's 0.25px per character intact — which over the ~25
  /// characters of an image reference is about one character of visible gap.
  /// That was the picture "sitting about 1 char width from the left edge", and
  /// the same phantom width is what pushed a full-width picture onto the next
  /// line. Both have to be zeroed, not just the size.
  /// **An atom widget is built once per identity, never once per keystroke.**
  ///
  /// Rebuilding the paragraph is cheap — `buildTextSpan` itself is under a
  /// millisecond — but rebuilding the WIDGETS inside it is not, and every
  /// keystroke rebuilds the whole span tree. Measured on this machine before
  /// this cache existed, per keystroke in one block: 20 equations 129.6 ms,
  /// 40 equations 227.0 ms, 100 equations 561.7 ms, against 16.5 ms for the
  /// same block with none. Forty equations is an ordinary page of maths
  /// notes, and a fifth of a second per character is not typing.
  ///
  /// Handing back the SAME widget instance does two things: the subtree is
  /// not constructed, and Flutter's own `Element.update` sees an identical
  /// widget and skips rebuilding beneath it. It also keeps the atom's State
  /// alive, so a drag in progress or a player's position survives a keystroke
  /// elsewhere in the block.
  ///
  /// **The key must name everything the widget was built from — including
  /// any offset its callbacks captured.** A cached atom whose `onEdit` closed
  /// over a stale `lineStart` would write to the wrong place, which is a
  /// corrupted note rather than a slow one. That is why the offsets are in
  /// every key below, and it is also the limit of this cache: typing BEFORE
  /// an atom moves it and rebuilds it, while typing after it does not. The
  /// common case — writing at the end of a block — keeps every atom above the
  /// caret. Stable ids (v0.19 Step 1) are what lift that limit, by letting
  /// the callbacks stop capturing offsets at all.
  Widget _atom(String key, Widget Function() build) {
    final hit = _atomCache[key];
    if (hit != null) return hit;
    // Bounded rather than cleared on every edit: an entry is only garbage
    // once its key can never recur, and the key moves with the text, so a
    // long editing session in a picture-heavy block would otherwise grow it
    // without limit. 256 is far more atoms than a block has.
    if (_atomCache.length > 256) _atomCache.clear();
    return _atomCache[key] = build();
  }

  final Map<String, Widget> _atomCache = {};

  /// How many atoms are held, for the test that pins the bound.
  @visibleForTesting
  int get debugAtomCacheSize => _atomCache.length;

  TextStyle _hidden(TextStyle base) => base.copyWith(
        color: const Color(0x00000000),
        fontSize: 0.01,
        letterSpacing: 0,
        wordSpacing: 0,
      );
  TextStyle _dim(TextStyle base) =>
      base.copyWith(color: OnoteColors.graphite400);

  /// What the read renderer draws in the gutter for this marker, or null for
  /// a shape that keeps its literal prefix (a quote, which has its own rail).
  ///
  /// A checkbox shows its state as a box, so a task looks the same whether or
  /// not the caret is in it — the completed-task strikethrough used to vanish
  /// the moment you clicked in.
  static String? _markerGlyph(String marker) {
    if (marker.startsWith('>')) return null;
    final m = marker.trimRight();
    if (m.endsWith(']')) return m.contains(RegExp('[xX]')) ? '☑' : '☐';
    if (RegExp(r'^\d').hasMatch(m)) return m; // `12.` keeps its number
    return '•';
  }

  void _buildLine(String line, int lineStart, TextStyle base, int lo, int hi,
      List<InlineSpan> out) {
    final lineEnd = lineStart + line.length;
    final onLine = lo >= 0 && hi >= lineStart && lo <= lineEnd;

    // An in-flow image reference, drawn as the picture itself.
    //
    // The obvious way to do this — swap the line for a WidgetSpan — desyncs
    // every selection offset, because N characters of raw text become the one
    // U+FFFC code unit a placeholder occupies. So the line keeps its length:
    // its first N-1 characters are emitted at a hairline size and the last one
    // is what the placeholder stands for. N code units of source, N code units
    // laid out, and the coverage check above proves it on every keystroke.
    //
    // What this costs: the reference is no longer legible or comfortably
    // selectable while editing. That was the complaint — a hash where a
    // picture should be — and the caret still walks the line, so backspacing
    // into it breaks the reference and the source reappears, which is its own
    // explanation of what just happened.
    final img = _imageLineRe.firstMatch(line);
    if (img != null && !_isAtomRef(img.group(3)!)) {
      // Dim and monospace, so a reference standing in for a picture reads as a
      // placeholder rather than as writing. Used both when there are no bytes
      // and when the bytes turn out not to be an image.
      final refStyle = _dim(base).copyWith(
          fontFamily: 'JetBrains Mono',
          fontFamilyFallback: onoteFontFallback,
          fontSize: (base.fontSize ?? 14) * 0.85);
      final bytes = _resolveImage(img.group(3)!);
      // Selected whole — by a click on it, or a drag across it — so it can be
      // drawn as selected: a selection highlight is painted UNDER a
      // placeholder, where a picture covers it entirely.
      final sel = selection;
      final picked = sel.isValid &&
          !sel.isCollapsed &&
          sel.start <= lineStart &&
          sel.end >= lineEnd;
      if (bytes != null && line.isNotEmpty) {
        // The placeholder goes FIRST and stands for the line's first
        // character; the rest of the reference trails behind it, hidden. The
        // other way round — hidden run first — put every one of those
        // characters between the left edge and the picture, and no amount of
        // shrinking makes N characters occupy exactly nothing. Leading with
        // the picture makes flush-left exact rather than merely close, and
        // leaves the unavoidable remainder somewhere it cannot be seen.
        out.add(_SourceSpan(
          source: line.substring(0, 1),
          alignment: PlaceholderAlignment.top,
          // `bytes.length` in the key, not the bytes: a blob that arrives
          // after a first draw has to replace the placeholder, and comparing
          // the buffers themselves would cost more than rebuilding.
          child: _atom(
              'img|$lineStart|$lineEnd|$onLine|$picked|${bytes.length}|$line',
              () => _EditImage(
                    // Keyed by line so the drag state belongs to THIS
                    // picture, and is dropped if the text above it moves and
                    // the offsets go stale.
                    key: ValueKey('${img.group(3)}@$lineStart'),
                    bytes: bytes,
                    width: double.tryParse(img.group(4) ?? ''),
                    height: double.tryParse(img.group(5) ?? ''),
                    indent: indentPx(img.group(1)!.length, base.fontSize),
                    selected: onLine,
                    picked: picked,
                    onPick: () => pickObject(lineStart, lineEnd, line),
                    onDrag: (phase, global) => onPictureDrag
                        ?.call(lineStart, lineEnd, line, phase, global),
                    onNeedWidth: requestExtraWidth,
                    label: line,
                    labelStyle: refStyle,
                    onResize: (w, h) =>
                        resizeImageLine(lineStart, lineEnd, line, w, h),
                  )),
        ));
        out.add(TextSpan(text: line.substring(1), style: _hidden(base)));
        return;
      }
      // No bytes — a blob still syncing, or one that never arrived. The
      // reference stays as text so it can be read, fixed or cut out.
      out.add(TextSpan(text: line, style: refStyle));
      return;
    }

    // ── Vertical parity with the read renderer (md_render.dart) ──
    //
    // The two renderers are one text box to the user, so their line boxes must
    // agree or the text visibly shifts on every edit-mode entry and exit. The
    // read side expresses extra room as per-line *padding*, which a TextField
    // cannot have — but a line's box is fontSize × height, so the same pixels
    // can be bought with a height multiplier. Each adjustment below mirrors a
    // specific padding in md_render._renderLine; change one only with the
    // other, and edit_view_metrics_test.dart holds the two within 1px.
    final baseFs = base.fontSize ?? 14;
    final baseH = base.height ?? 1.5;
    if (_checkboxLineRe.hasMatch(line)) {
      // Read draws a 17px checkbox icon with 3px top padding, so its row is
      // at least 20px however small the font.
      final minH = 20.0 / baseFs;
      if (minH > baseH) base = base.copyWith(height: minH);
    } else if (_quoteLineRe.hasMatch(line)) {
      // Read gives a quote a 2px margin above and below.
      base = base.copyWith(height: baseH + 4.0 / baseFs);
    }

    // **A line across the page** (`---`, `***`, `___`), drawn as the line
    // itself unless the caret is on it, when the source shows so it can be
    // edited or deleted. Same placeholder trick as a picture: the rule stands
    // for the first character and the rest trails hidden, so no offset moves.
    // 12px tall, the read renderer's `Divider(height: 12)`, so the box does
    // not change height on entering or leaving it.
    if (mdDividerRe.hasMatch(line) && line.trim().isNotEmpty) {
      final w = layoutWidth;
      final ruleBase = base.copyWith(height: 12.0 / baseFs);
      if (onLine || w == null || w <= 0) {
        out.add(TextSpan(text: line, style: _dim(ruleBase.copyWith(height: baseH))));
        return;
      }
      out.add(_SourceSpan(
        source: line.substring(0, 1),
        width: w - 2,
        alignment: PlaceholderAlignment.middle,
        child: _atom(
            'rule|$w|$dark',
            () => SizedBox(
                  width: w - 2,
                  height: 12,
                  child: Center(
                    child: Container(
                      height: 1,
                      // The read renderer's divider colour (the theme's
                      // `dividerColor` is the surfaces' border).
                      color: (dark ? OnoteSurfaces.dark : OnoteSurfaces.light)
                          .border,
                    ),
                  ),
                )),
      ));
      out.add(TextSpan(text: line.substring(1), style: _hidden(ruleBase)));
      return;
    }

    // Heading: markers collapse when the caret isn't on the line.
    final h = _headingRe.firstMatch(line);
    if (h != null) {
      final level = math.min(h.group(1)!.length, 3);
      // Same sizes and weight as the read renderer — it used to be 23/19/16.5
      // at w700 against read's 22/18.5/16 at w600, so the glyphs themselves
      // changed shape on entering edit.
      const sizes = [22.0, 18.5, 16.0];
      final size = sizes[level - 1];
      // Read pads a heading with top 6 + bottom 2 (top 0 on the first line).
      final extra = lineStart == 0 ? 2.0 : 8.0;
      final cStyle = base.copyWith(
          fontSize: size,
          fontWeight: FontWeight.w600,
          height: (size * baseH + extra) / size,
          color: dark ? OnoteColors.moon0 : OnoteColors.graphite900);
      final prefix = line.substring(0, h.end);
      out.add(TextSpan(text: prefix, style: onLine ? _dim(base) : _hidden(base)));
      _inline(line.substring(h.end), lineStart + h.end, cStyle, out);
      return;
    }

    // ── List lines: the marker HANGS, exactly as it does when reading ──
    //
    // The read renderer indents a list line by `indentPx(spaces)` and then
    // hangs its bullet in a 22px gutter, so the body starts at
    // `max(indent, 22)`. This used to emit the raw prefix as dimmed literal
    // text — about 9px for `- ` — so every bulleted line jumped ~13px
    // sideways on click-in, and every nesting level added 36.75px when
    // reading against 8.94px (two literal spaces) when writing: 27.81px of
    // drift per level. That was the reported "large amount of content
    // movement with dot points".
    //
    // The fix uses the placeholder trick this file already relies on for
    // pictures and cards: a WidgetSpan occupies ONE code unit, so it stands
    // for the prefix's FIRST character and the rest trails hidden. The line
    // keeps exactly as many code units as the source, so not one caret
    // offset moves — the coverage check above proves it on every keystroke.
    // A divider is not a list, however much `- - -` looks like one to a
    // bullet regex. It drew a bullet while editing and a horizontal rule
    // when read.
    final p = mdDividerRe.hasMatch(line) ? null : _prefixRe.firstMatch(line);
    if (p != null) {
      final prefix = line.substring(0, p.end);
      final indent = indentPx(p.group(1)!.length, base.fontSize);
      final marker = p.group(2)!;
      // A quote keeps its own rail in the read renderer, so only the three
      // list shapes hang. Anything else falls back to the literal prefix.
      final glyph = _markerGlyph(marker);
      if (glyph != null) {
        final bodyStart = math.max(indent, kBulletGutter);
        // BASELINE alignment, not `top`: a top-aligned placeholder is laid
        // out against the top of the font and the line's half-leading sits
        // above it, which grew every list line by 5-12px and broke the
        // vertical parity these renderers already had. Sitting the glyph on
        // the text baseline keeps the line box exactly the height the text
        // alone would have made it.
        out.add(_SourceSpan(
          source: prefix.substring(0, 1),
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          // Declared, so the wrap predictor above knows this gutter's width
          // without laying the widget out.
          width: bodyStart,
          child: SizedBox(
            width: bodyStart,
            child: Padding(
              padding: EdgeInsets.only(
                  left: (bodyStart - kBulletGutter).clamp(0.0, double.infinity)),
              child: Text(glyph,
                  maxLines: 1,
                  style: base.copyWith(color: OnoteColors.graphite500)),
            ),
          ),
        ));
        out.add(TextSpan(text: prefix.substring(1), style: _hidden(base)));
        // A DONE task keeps its strikethrough and its grey while the caret is
        // in it. Drawing only the ticked box meant a completed task lost both
        // the moment you clicked on the line — the comment above claimed the
        // parity that this line actually provides.
        final done = glyph == '☑';
        _inline(
            line.substring(p.end),
            lineStart + p.end,
            done
                ? base.copyWith(
                    decoration: TextDecoration.lineThrough,
                    color: OnoteColors.graphite400)
                : base,
            out);
        return;
      }
      out.add(TextSpan(text: prefix, style: _dim(base)));
      _inline(line.substring(p.end), lineStart + p.end, base, out);
      return;
    }

    _inline(line, lineStart, base, out);
  }

  /// One level of a line's inline runs. [depth] counts the runs [sub] is
  /// inside: a run that can hold others ([inlineKindNests]) hands its inner
  /// text back to this with its own style added — GitHub #17, where
  /// `**{{#e53935 word}}**` drew a bold `{{#e53935 word}}`. The caret table
  /// ([_lineRuns]) walks the same levels, so every marker drawn hidden here is
  /// one the caret knows to step over.
  void _inline(String sub, int regionStart, TextStyle cBase,
      List<InlineSpan> out,
      [int depth = 0, Set<MdInline> within = const {}]) {
    var last = 0;
    for (final m in _inlineRe.allMatches(sub)) {
      if (m.start > last) {
        out.add(TextSpan(text: sub.substring(last, m.start), style: cBase));
      }
      // One classifier, shared with the read renderer (markdown/md_syntax.dart)
      // — the two used to carry hand-numbered copies of the alternation and
      // disagreed about `***both***`, `_italic_` and `snake_case`.
      final c = classifyInline(m);

      // **A table, drawn where it sits.**
      //
      // Same placeholder arithmetic as the equation below and the pictures
      // above: the widget stands for the reference's FIRST character and the
      // other forty-odd characters of `![3x2 table](onote://atom/0198…)`
      // trail behind it at a hairline. The paragraph keeps exactly as many
      // code units as the buffer, so not one caret offset moves, and the
      // coverage check proves it again on every keystroke.
      if (c.kind == MdInline.atom) {
        final full = sub.substring(m.start, m.end);
        final id = c.target!;
        final host = atomHost;
        out.add(_SourceSpan(
          source: full.substring(0, 1),
          // MIDDLE, not baseline: a table is an object in the line rather
          // than a word on it, and a table following half a sentence reads
          // as centred against that sentence. On its own line — where nearly
          // every table is — the two are the same thing.
          alignment: PlaceholderAlignment.middle,
          // The KEY is what makes a table affordable: it holds the atom's
          // id, not its contents, so typing in a cell does not rebuild the
          // table the cell is in, and typing in the paragraph does not
          // either. Editability and the box's width DO change what is built,
          // so they are in it.
          child: _atom(
            'atom|$id|${host?.editable}|${layoutWidth?.round()}',
            // **Keyed on the atom's id, which is the only stable thing here.**
            //
            // A `WidgetSpan`'s child is an ordinary widget in an ordinary
            // list, and an UNKEYED one is matched by position. The spans
            // around this atom are rebuilt constantly and change in number —
            // pressing Tab rewrites the whole line from `Element` to
            // `![2x2 table](onote://atom/…)` in one go — so the element under
            // this span was being matched against a different widget and
            // thrown away. A table's `State` holds its cells' focus nodes, so
            // throwing it away detaches the node the caret is in: the caret
            // then falls past the table's own scope (deactivating an element
            // sets `canRequestFocus = false` on it) and out to the route's.
            //
            // Which is what the owner's trace looks like — the pursuit
            // SUCCEEDED, the caret reached the cell, and the next line showed
            // it on `_ModalScopeState Focus Scope`.
            //
            // **UNPROVEN.** Six attempts to reproduce that in a test have
            // failed, and a test asserting this element survives a reshaped
            // paragraph passed with the key removed — so it is not the
            // demonstration it looked like, and was deleted rather than kept
            // as decoration. This key is here on principle and precedent, not
            // on evidence: matching an atom by position is wrong whatever is
            // causing the report.
            //
            // The card and the picture beside this one were keyed from the
            // start, on their line offsets. An atom has something better: an
            // id that survives the text moving under it.
            () => KeyedSubtree(
              key: ValueKey('atom-$id'),
              child: inlineAtomWidget(
                host: host,
                id: id,
                alt: c.inner,
                style: cBase,
                dark: dark,
                maxWidth: layoutWidth,
              ),
            ),
          ),
        ));
        out.add(TextSpan(text: full.substring(1), style: _hidden(cBase)));
        last = m.end;
        continue;
      }

      // Maths stays MATHS while the sentence around it is being edited.
      //
      // It used to drop back to `$\frac{1}{2}$` the moment the caret entered
      // the box — the same defect as `**` appearing around a bold word, and
      // worse, because a fraction is unrecognisable as source. The equation is
      // drawn as ONE object standing in for the opening `$`; the rest of the
      // source trails at a hairline behind it, so the paragraph keeps exactly
      // as many code units as the buffer and not one caret offset moves. The
      // same placeholder trick as the pictures, the cards and the list gutter.
      if (c.kind == MdInline.math ||
          c.kind == MdInline.mathDisplay ||
          c.kind == MdInline.mathPadded ||
          c.kind == MdInline.mathEmpty) {
        final full = sub.substring(m.start, m.end);
        final from = regionStart + m.start, to = regionStart + m.end;
        final tap = onMathTap;
        // In-place editing: THIS equation is the one being written, so the
        // span carries the live editor instead of the drawing. Same source
        // accounting, same baseline — the paragraph cannot tell the
        // difference, which is the whole invariant (v0.20 §B.2).
        final editingHere = from == editingMathAt && mathEditorBuilder != null;
        // ONE scaled style, handed to both the drawing and the live editor.
        // Maths is drawn at the same size wherever it sits (`mathStyleIn`),
        // and the two must be given the identical style or the equation
        // changes size the moment you click into it.
        final mBase = mathStyleIn(cBase);
        out.add(_SourceSpan(
          source: full.substring(0, 1),
          // BASELINE: an equation mid-sentence sits on the sentence's
          // baseline like a word, and the line — only that line — grows to
          // fit it. Measured and argued at length in md_render.dart, which
          // draws the read-mode half the same way; the two have to agree or
          // the text jumps on click-in.
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          // The live editor is never cached: it owns the keyboard and its
          // own state, and handing back a stale one would be handing back a
          // stale equation.
          child: editingHere
              ? mathEditorBuilder!(c.inner, mBase)
              : _atom(
                  'math|$from|$to|${c.inner}|${graphLinkTint?.call(c.inner)}',
                  () => InlineMathAtom(
                        latex: c.inner,
                        style: mBase,
                        linkTint: graphLinkTint?.call(c.inner),
                        onTap: tap == null
                            ? null
                            : (rect, tapGlobal) =>
                                tap(from, to, c.inner, rect, tapGlobal),
                      )),
        ));
        out.add(TextSpan(text: full.substring(1), style: _hidden(cBase)));
        last = m.end;
        continue;
      }

      var openLen = c.openLen, closeLen = c.closeLen;
      final TextStyle inner;
      switch (c.kind) {
        case MdInline.atom:
          // Handled above, as one object. Listed to keep the switch total.
          openLen = closeLen = 0;
          inner = cBase;
        case MdInline.mathEmpty:
        case MdInline.mathDisplay:
        case MdInline.mathPadded:
          // Handled above with the filled form; listed to keep the switch
          // total.
          openLen = closeLen = 0;
          inner = cBase;
        // **One rule for what a run looks like, shared with the reading view**
        // (`inlineRunStyle`). Each renderer used to hold its own copy, which is
        // how bold came to be w700 here and w600 there. Here [cBase] is
        // absolute, so it is both the style to build on and the resolved one.
        // A sub- or superscript still shifts its ink with a shadow rather than
        // a placeholder, so the character count — and every caret offset — is
        // untouched.
        case MdInline.boldItalic:
        case MdInline.bold:
        case MdInline.italic:
        case MdInline.code:
        case MdInline.strike:
        case MdInline.subscript:
        case MdInline.superscript:
        case MdInline.highlight:
        case MdInline.underline:
        case MdInline.colour:
        case MdInline.highlightColour:
          inner = inlineRunStyle(c, cBase,
              resolved: cBase, dark: dark, within: within);
        case MdInline.wikiLink:
        case MdInline.extLink:
          // **A link is its words, not its address** — the same change of
          // character bold and an equation already make when the caret arrives.
          // It was the last inline kind without one, so clicking into a
          // sentence made `[the docs](https://…/a/very/long/path)` unfold in
          // the middle of it and the line re-wrap around sixty characters
          // nobody wrote.
          //
          // Colour and underline are the READ renderer's own (`_ExternalLink`),
          // because the two renderers are one text box to the person looking
          // at them. Underline costs no width, so the "nothing moves when you
          // click into it" measurement holds.
          //
          // `linkMarkers` returns null if the arithmetic cannot be proven, and
          // then this behaves exactly as it did before: source, legible,
          // nothing hidden. There is no third outcome.
          final linkMk =
              linkMarkers(c.kind, c.label, sub.substring(m.start, m.end));
          openLen = linkMk?.openLen ?? 0;
          closeLen = linkMk?.closeLen ?? 0;
          final linkInk = dark ? OnoteColors.ink300 : OnoteColors.ink600;
          // Underlined ON TOP of any line already there — a link inside
          // struck-through text keeps the strike — and only when its address
          // is actually hidden.
          inner = linkMk == null
              ? cBase.copyWith(color: linkInk)
              : inlineLinkStyle(cBase, linkInk, cBase, within: within);
        case MdInline.bareUrl:
        case MdInline.math: // handled above; listed to keep the switch total
          // A bare URL is already its own label — there is nothing to hide,
          // and hiding half of it would leave the caret walking through the
          // other half.
          openLen = closeLen = 0;
          inner = cBase.copyWith(
              color: dark ? OnoteColors.ink300 : OnoteColors.ink600);
      }

      // ALWAYS hidden. This used to be `reveal ? _dim : _hidden`, where
      // `reveal` meant "the caret touches this run" — so clicking on a bold
      // word made `**` appear around it, which is the second defect this file
      // was rewritten for. See the class comment for what carries the
      // consequences (Ctrl+B to un-format, caret snapping, marker-aware
      // Backspace).
      final markStyle = _hidden(cBase);
      final full = sub.substring(m.start, m.end);
      final body = full.substring(openLen, full.length - closeLen);
      // open marker + inner + close marker — substrings guarantee coverage,
      // and so does the walk inside: it emits nothing but pieces of [body].
      out.add(TextSpan(text: full.substring(0, openLen), style: markStyle));
      if (_opens(c.kind, openLen, closeLen, depth)) {
        _inline(body, regionStart + m.start + openLen, inner, out, depth + 1,
            {...within, c.kind});
      } else {
        out.add(TextSpan(text: body, style: inner));
      }
      out.add(TextSpan(
          text: full.substring(full.length - closeLen), style: markStyle));
      last = m.end;
    }
    if (last < sub.length) {
      out.add(TextSpan(text: sub.substring(last), style: cBase));
    }
  }
}

/// A [WidgetSpan] that remembers the source text it stands in for.
///
/// The whole reason a picture can appear inside a live-editing TextField at
/// all: the coverage check and the misspelling pass both need to know how many
/// characters of the raw buffer this one placeholder accounts for, and a plain
/// WidgetSpan cannot tell them.
class _SourceSpan extends WidgetSpan {
  const _SourceSpan({
    required this.source,
    required super.child,
    this.width,
    super.alignment,
    super.baseline,
  });

  /// The raw text this placeholder was emitted in place of.
  final String source;

  /// How wide this placeholder will lay out, when that is knowable without a
  /// layout pass — the list gutter and the hanging-indent stand-ins both are.
  /// Null for a picture or a card, whose size depends on bytes we would have
  /// to decode; the wrap predictor treats those as zero-width, which is
  /// harmless because `\n` is a HARD break, so no line's wrapping can be
  /// affected by a placeholder on a different line.
  final double? width;
}

/// What a hidden-marker run stands for. Backspace at a marker edge and
/// Backspace at an equation's edge are different operations — one splices
/// text, the other steps INSIDE the equation (v0.20 §B.5) — and telling them
/// apart by the shape of the offsets was one refactor away from wrong.
enum MdRunKind { marker, math, atom }

/// One inline construct with hidden markers, in source offsets.
typedef _MdRun = ({int start, int end, int openLen, int closeLen, MdRunKind kind});

/// A list line's body region and the x its text should start on.
typedef _ListBody = ({int from, int to, double hang});

/// The smallest a picture may be dragged. Below this the handle is most of the
/// image and there is no way back out.
const double _kMinImageWidth = 48;

/// An in-flow image as it appears WHILE the block is being edited: the picture,
/// a corner handle to resize it, and an outline when the caret is on its line.
///
/// Sizing deliberately mirrors `md_render._renderLine` exactly — the same
/// `BoxFit.contain`, the same top-left anchor, the same 4px of vertical room
/// only when there is no explicit size, the same 640px cap only when there is
/// not. The two renderers are one text box to the user, so a picture that
/// moved or resized on entering edit mode would be the bug this feature was
/// meant to remove.
///
/// One gap survives, knowingly: `PlaceholderAlignment.top` aligns the picture
/// with the top of the FONT, and the line's half-leading sits above that, so
/// edit mode is a few pixels taller than read mode per image line. The only
/// lever that removes it is the field-wide strut, and flattening that would
/// break the parity of every other line shape. Pinned in
/// inline_image_edit_test.dart so it cannot quietly grow.
class _EditImage extends StatefulWidget {
  const _EditImage({
    super.key,
    required this.bytes,
    required this.width,
    required this.height,
    required this.indent,
    required this.selected,
    this.picked = false,
    this.onPick,
    this.onDrag,
    required this.label,
    required this.labelStyle,
    required this.onResize,
    required this.onNeedWidth,
  });

  final Uint8List bytes;

  /// The ` =WxH` suffix, if the reference carries one.
  final double? width, height;
  final double indent;
  final bool selected;

  /// Selected whole, as text is: drawn tinted, the way a selected picture is
  /// everywhere else.
  final bool picked;

  /// A click on the picture. It selects the picture, so Ctrl+C, Ctrl+X and
  /// Delete act on it — what a click on a picture does everywhere else. The
  /// field never sees this press (a placeholder has its own gestures), so the
  /// caret would otherwise not move at all.
  final VoidCallback? onPick;

  /// The picture itself being dragged (#121): where the pointer is, and which
  /// part of the drag this is.
  final void Function(PictureDrag phase, Offset global)? onDrag;

  /// The raw reference, shown if the bytes turn out not to be an image.
  final String label;
  final TextStyle labelStyle;
  final void Function(double w, double h) onResize;

  /// Ask the host for more room. Null when the box cannot grow.
  final void Function(double extra)? onNeedWidth;

  @override
  State<_EditImage> createState() => _EditImageState();
}

class _EditImageState extends State<_EditImage> {
  final _imgKey = GlobalKey();

  /// Live size during a drag. Held here rather than written to the buffer on
  /// every pointer move so the drag is one edit, not a hundred — a hundred
  /// would be a hundred undo entries and a hundred saves.
  double? _dragW, _dragH;
  double _aspect = 1;

  /// The widest this picture may be dragged: the text box itself, minus any
  /// indent. Read from our own incoming constraints rather than through a
  /// LayoutBuilder, because a placeholder inside an editable paragraph is also
  /// laid out during intrinsic-size passes, where a LayoutBuilder cannot go.
  double _maxWidth() {
    final box = context.findRenderObject() as RenderBox?;
    final c = box?.constraints;
    if (c == null || !c.maxWidth.isFinite) return 640;
    final avail = c.maxWidth - widget.indent;
    return avail > _kMinImageWidth ? avail : 640;
  }

  void _startDrag() {
    // The current size is read off the render tree rather than computed from
    // the image's natural dimensions, which would need an async decode. What
    // is on screen is what the user grabbed.
    final box = _imgKey.currentContext?.findRenderObject() as RenderBox?;
    final size = (box != null && box.hasSize) ? box.size : null;
    if (size == null || size.width <= 0 || size.height <= 0) return;
    final w = widget.width, h = widget.height;
    _aspect = (w != null && h != null && h > 0) ? w / h : size.width / size.height;
    // The drag starts from the STORED width when there is one, not from the
    // size on screen: a picture whose `=WxH` is wider than its box is drawn
    // clamped, and starting from the clamped size would shrink it the moment
    // it was touched.
    final from = (w != null && w > 0) ? w : size.width;
    _wanted = from;
    setState(() {
      _dragW = from;
      _dragH = from / _aspect;
    });
  }

  /// Where the pointer has asked the picture to be, ignoring what will fit.
  ///
  /// Tracked separately from [_dragW] because the two diverge whenever the box
  /// is the limit: the pointer keeps going, the picture cannot, and the box is
  /// asked to catch up. Accumulating deltas into the CLAMPED width instead
  /// would silently swallow every pixel of overshoot, so dragging out and back
  /// would not return to where it started.
  double? _wanted;

  void _updateDrag(Offset delta) {
    if (_dragW == null) return;
    final wanted = (_wanted ?? _dragW!) + delta.dx;
    _wanted = wanted;
    final avail = _maxWidth();
    // Push past the edge and the BOX grows, rather than the picture stopping.
    // The request is for the shortfall only; the host owns Block.w and the
    // chrome between it and this placeholder's constraints.
    if (wanted > avail) widget.onNeedWidth?.call(wanted - avail);
    // Still clamped to what is available THIS frame. The growth lands on the
    // next one, and until it does, drawing wider than the box would mean
    // writing a `=WxH` the picture is not actually rendered at — the text and
    // the picture would disagree about a number the user can see.
    final next =
        wanted.clamp(_kMinImageWidth, math.max(_kMinImageWidth, avail)) as double;
    setState(() {
      _dragW = next;
      _dragH = next / _aspect;
    });
  }


  void _endDrag() {
    final w = _dragW, h = _dragH;
    // Cleared and committed in the same frame: the rebuild the commit causes
    // carries the new size, so the picture never flashes back to the old one.
    setState(() {
      _dragW = _dragH = null;
      _wanted = null;
    });
    if (w != null && h != null && h > 0) widget.onResize(w, h);
  }

  /// Set when the bytes are not a picture at all — a truncated sync, a bad
  /// import, a reference to something that was never an image.
  bool _undecodable = false;

  @override
  Widget build(BuildContext context) {
    if (_undecodable) {
      // Same answer as a blob that is missing entirely: show the reference, so
      // there is something to see, fix or cut out rather than a blank gap.
      return Padding(
        padding: EdgeInsets.only(left: widget.indent),
        child: Text(widget.label, style: widget.labelStyle),
      );
    }
    final w = _dragW ?? widget.width;
    final h = _dragH ?? widget.height;
    final sized = w != null || h != null;
    // Raster or SVG, decided by the bytes, through the one helper the
    // read-only renderer uses too — a drawing that appeared while you typed
    // and vanished when you clicked away would be the two of them disagreeing.
    final image = pictureFromBytes(widget.bytes,
        key: _imgKey,
        width: w,
        height: h,
        onUndecodable: () {
          if (mounted) setState(() => _undecodable = true);
        });
    return Padding(
      padding: EdgeInsets.only(
          left: widget.indent, top: sized ? 0 : 4, bottom: sized ? 0 : 4),
      child: Stack(
        children: [
          RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              _PictureRecognizer:
                  GestureRecognizerFactoryWithHandlers<_PictureRecognizer>(
                _PictureRecognizer.new,
                (r) => r
                  ..onTap = widget.onPick
                  ..onDrag = widget.onDrag,
              ),
            },
            child: Container(
              // A foreground decoration, so the outline costs no layout: with
              // a real border the picture would shift a pixel every time the
              // caret entered its line.
              foregroundDecoration: widget.picked
                  ? BoxDecoration(
                      color: (DefaultSelectionStyle.of(context).selectionColor ??
                              OnoteColors.brass400)
                          .withValues(alpha: .35),
                      border: Border.all(color: OnoteColors.brass400, width: 2))
                  : widget.selected
                      ? BoxDecoration(
                          border: Border.all(
                              color:
                                  OnoteColors.brass400.withValues(alpha: .85)))
                      : null,
              child: sized
                  ? image
                  : ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: image,
                    ),
            ),
          ),
          Positioned(right: 0, bottom: 0, child: _handle()),
        ],
      ),
    );
  }

  /// The corner grip.
  ///
  /// **It claims the pointer the moment it goes down**, before any movement.
  /// It used to claim on the first movement, which was already earlier than a
  /// pan would — but the field's own tap and selection recognisers were still
  /// in the arena for the press itself, and they moved the caret on it, so a
  /// resize flicked the picture between selected and not as the caret came
  /// and went. The owner: *"when scaling the image gets repeatedly selected
  /// and unselected … i think its because the cursor is still trying to select
  /// stuff while i click and drag"*. A grip that exists for one purpose and is
  /// 18px across can afford to be certain on press.
  Widget _handle() => MouseRegion(
        cursor: SystemMouseCursors.resizeUpLeftDownRight,
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            _GripRecognizer: GestureRecognizerFactoryWithHandlers<
                _GripRecognizer>(
              _GripRecognizer.new,
              (r) => r
                ..onStart = _startDrag
                ..onMove = _updateDrag
                ..onDone = _endDrag,
            ),
          },
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: OnoteColors.brass400.withValues(alpha: .92),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(6)),
            ),
            child: const Icon(Icons.south_east, size: 12, color: Colors.white),
          ),
        ),
      );
}

/// Which part of a picture's drag a report is.
enum PictureDrag { start, update, end, cancel }

/// **A press on the picture itself.** Wins on press, like the resize grip, so
/// the field never starts selecting text under it. Let go within a few pixels
/// and it was a click ([onTap]); go further and it is a drag ([onDrag]).
class _PictureRecognizer extends OneSequenceGestureRecognizer {
  VoidCallback? onTap;
  void Function(PictureDrag phase, Offset global)? onDrag;
  Offset? _down;
  int? _pointer;
  bool _dragging = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
    _pointer = event.pointer;
    _down = event.position;
    _dragging = false;
    PointerClaims.claim(event.pointer);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      if (!_dragging && (event.position - _down!).distance > 6) {
        _dragging = true;
        onDrag?.call(PictureDrag.start, _down!);
      }
      if (_dragging) onDrag?.call(PictureDrag.update, event.position);
    } else if (event is PointerUpEvent) {
      if (_dragging) {
        onDrag?.call(PictureDrag.end, event.position);
      } else {
        onTap?.call();
      }
      _finish();
      stopTrackingPointer(event.pointer);
    } else if (event is PointerCancelEvent) {
      if (_dragging) onDrag?.call(PictureDrag.cancel, event.position);
      _finish();
      stopTrackingPointer(event.pointer);
    }
  }

  void _finish() {
    final p = _pointer;
    if (p != null) PointerClaims.release(p);
    _pointer = null;
    _dragging = false;
  }

  @override
  void rejectGesture(int pointer) {
    _finish();
    super.rejectGesture(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'picture drag';
}

/// **A drag that wins on press.** Accepts the pointer as it goes down, so no
/// other recogniser under it (the text field's tap and selection) ever acts on
/// the press, then reports every movement and the release. A cancelled drag
/// still reports done: snapping back would lose work for no visible reason.
class _GripRecognizer extends OneSequenceGestureRecognizer {
  VoidCallback? onStart;
  ValueChanged<Offset>? onMove;
  VoidCallback? onDone;
  bool _active = false;
  int? _pointer;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
    _active = true;
    // The box's own drag-select is a raw listener the arena cannot stop.
    _pointer = event.pointer;
    PointerClaims.claim(event.pointer);
    onStart?.call();
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      onMove?.call(event.localDelta);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _finish();
      stopTrackingPointer(event.pointer);
    }
  }

  void _finish() {
    final p = _pointer;
    if (p != null) PointerClaims.release(p);
    _pointer = null;
    if (!_active) return;
    _active = false;
    onDone?.call();
  }

  @override
  void rejectGesture(int pointer) {
    _finish();
    super.rejectGesture(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'picture resize grip';
}


// WrapSelectionFormatter moved to wrap_selection.dart, where every content
// editor can reach it without importing this whole controller — the export
// keeps existing importers compiling.

/// **The in-flow picture whose reference covers [offset], or null.**
///
/// A picture in a sentence is `![](sha256:…)` alone on its line — ordinary
/// characters in the block's own Markdown, not a block of its own. Three of
/// the four ways a picture reaches a page produce this shape (Ctrl+V at the
/// caret, a drop onto a text box, Insert ▸ Image), so it is the common one,
/// and anything offering to act on "the picture" has to be able to find it.
///
/// Deliberately here rather than beside the menu that asks. [_imageLineRe] is
/// the LINE grammar, and this file owns it; the last time a second copy of
/// that knowledge existed, the copy did not know that `onote://atom/…` shares
/// the `![…](…)` shape and every table on its own line was drawn as a broken
/// picture. One reader, one answer.
///
/// Returns the range the whole reference occupies — the caller needs it to
/// know what it would be acting on — and the blob hash. Null for a line that
/// is not a picture, for a table's atom reference, and for any source that is
/// not a stored blob (an `http://` image is not ours to write out).
({int start, int end, String hash})? pictureRefAt(String text, int offset) {
  if (offset < 0) return null;
  var pos = 0;
  for (final line in text.split('\n')) {
    final end = pos + line.length;
    // `<=` so a caret snapped to either edge of the reference still finds it:
    // a click on the picture resolves inside the run, and
    // `_snapOutOfHiddenMarkers` then pushes it to one end or the other.
    if (offset <= end) {
      if (offset < pos) return null;
      final m = LiveMarkdownController._imageLineRe.firstMatch(line);
      if (m == null) return null;
      final src = m.group(3)!;
      if (LiveMarkdownController._isAtomRef(src)) return null;
      if (!src.startsWith('sha256:')) return null;
      return (start: pos + m.start, end: pos + m.end, hash: src);
    }
    pos = end + 1;
  }
  return null;
}

/// **Why Ctrl+K declines.**
///
/// Each of these is a place where splicing `[…](…)` into the buffer would
/// produce something the grammar cannot read back — so the answer is a
/// sentence to the person rather than an edit they did not ask for. A link
/// that silently does not render is a worse outcome than a link that was
/// politely refused, because the first one is only discovered later, in a note
/// somebody was relying on.
enum LinkBlocked {
  /// No caret at all. Nothing to attach to and nowhere to put it.
  noCaret,

  /// A selection that crosses a line. The inline grammar is scanned per line,
  /// so a match spanning one could never be drawn — it would be written into
  /// the note and then read back as literal brackets.
  lines,

  /// A picture, a table or a flashcard. All three are ALL-OR-NOTHING: their
  /// reference is a pointer to a payload held elsewhere, and a bracket spliced
  /// into one stops it matching, which strands the payload and spills forty
  /// characters of URL into the sentence.
  object,

  /// Inside an equation, where `[` and `]` are LaTeX rather than a link.
  maths,

  /// The words already carry a bracket, which `[label](url)` cannot hold —
  /// the label is `[^\]\[]+` by construction.
  bracket,

  /// Inside some other inline run — bold, code, a colour. Neither renderer
  /// re-scans the inside of a run, so a link placed there would be correct
  /// Markdown that this editor draws as its own source. Refusing is the
  /// honest answer until nesting is real.
  nested,
}

/// **Where a link would go, or why it cannot go anywhere.**
///
/// One answer to the question "what does Ctrl+K act on", asked by the
/// paragraph, by a table cell, and by the right-click menu — so that the three
/// of them cannot disagree about what is safe.
class LinkSite {
  const LinkSite.at(this.start, this.end, this.label,
      {this.url, this.wiki = false})
      : blocked = null;
  const LinkSite.no(this.blocked)
      : start = -1,
        end = -1,
        label = '',
        url = null,
        wiki = false;

  /// The range the link will replace. For an edit, the whole existing link.
  final int start, end;

  /// The words that will be the label — empty when the caret had nothing to
  /// attach to, which is what makes the dialog ask for display text.
  final String label;

  /// The address already there. Non-null means this is an edit, not an insert.
  final String? url;

  /// True when the link being edited is the `[[Title|page-id]]` form. Recorded
  /// rather than guessed from whether the target has a colon in it: a page id
  /// is opaque, and a guess about somebody's data is a bug waiting for the one
  /// id that breaks it.
  final bool wiki;

  final LinkBlocked? blocked;

  bool get ok => blocked == null;
  bool get isEdit => url != null;

  /// Same place, same words: what [runLinkFlow] compares after its dialog to
  /// know the text it meant has not moved.
  @override
  bool operator ==(Object other) =>
      other is LinkSite &&
      other.start == start &&
      other.end == end &&
      other.label == label &&
      other.url == url &&
      other.wiki == wiki &&
      other.blocked == blocked;

  @override
  int get hashCode => Object.hash(start, end, label, url, wiki, blocked);
}

/// **What Ctrl+K would act on at [sel], and whether it may.**
///
/// The rules, in the owner's words: *"If text is highlighted it should insert
/// the link onto that, if nothing is highlighted but the cursor is pressed up
/// against a word it should do it for that (if there is a space between the
/// cursor and word DONT fill it on there), and if it cannot insert it on
/// existing text, add a field to add display text."*
///
/// Deliberately here, beside the other readers of this grammar, and pure so
/// that every refusal above can be proven by a test rather than argued for in
/// a comment. The safety rules are not a nicety: a table's reference and a
/// picture's are pointers, and the cost of splicing a bracket into one is a
/// payload nothing can reach again.
LinkSite linkSiteAt(String text, TextSelection sel) {
  if (!sel.isValid) return const LinkSite.no(LinkBlocked.noCaret);
  final t = text;
  final lo = sel.start.clamp(0, t.length), hi = sel.end.clamp(0, t.length);
  if (t.substring(lo, hi).contains('\n')) {
    return const LinkSite.no(LinkBlocked.lines);
  }

  final lineStart = lo == 0 ? 0 : t.lastIndexOf('\n', lo - 1) + 1;
  var lineEnd = t.indexOf('\n', lo);
  if (lineEnd < 0) lineEnd = t.length;
  final line = t.substring(lineStart, lineEnd);

  // A line that IS an object — a picture — has no prose to link.
  final img = LiveMarkdownController._imageLineRe.firstMatch(line);
  if (img != null) return const LinkSite.no(LinkBlocked.object);

  // Everything the grammar already knows is on this line, in buffer offsets.
  // An existing link WINS: Ctrl+K inside one means edit it, which is the
  // behaviour every other editor has trained people to expect.
  LinkBlocked? clash;
  for (final m in mdInlineRe.allMatches(line)) {
    final c = classifyInline(m);
    final s = lineStart + m.start, e = lineStart + m.end;
    final overlaps = lo < e && hi > s;
    final inside = lo >= s && hi <= e;
    if (c.kind == MdInline.extLink || c.kind == MdInline.wikiLink) {
      if (inside) {
        return LinkSite.at(s, e, c.label ?? c.inner,
            url: c.target ?? '', wiki: c.kind == MdInline.wikiLink);
      }
      if (overlaps) clash ??= LinkBlocked.nested;
      continue;
    }
    if (!overlaps) continue;
    clash ??= switch (c.kind) {
      MdInline.atom => LinkBlocked.object,
      MdInline.math ||
      MdInline.mathDisplay ||
      MdInline.mathPadded ||
      MdInline.mathEmpty =>
        LinkBlocked.maths,
      // A bare URL is already a link; wrapping one in another is not something
      // to guess at on somebody's behalf.
      MdInline.bareUrl => LinkBlocked.nested,
      _ => LinkBlocked.nested,
    };
  }
  if (clash != null) return LinkSite.no(clash);

  // A character that can be part of a word. Brackets are excluded because the
  // label cannot hold them, so a word carrying one is caught here rather than
  // by producing a link that does not match.
  bool word(int i) {
    if (i < 0 || i >= t.length) return false;
    final ch = t[i];
    return ch.trim().isNotEmpty && !'[]()'.contains(ch);
  }

  var s = lo, e = hi;
  if (lo == hi) {
    // Pressed up against a word on either side, and nothing when there is a
    // gap. A caret with space around it has nothing to label.
    if (word(lo - 1) || word(lo)) {
      while (word(s - 1)) {
        s--;
      }
      while (word(e)) {
        e++;
      }
      // Sentence punctuation belongs to the writer, not to the address — the
      // same rule the bare-URL renderer already applies at the other end.
      const edge = '.,;:!?"\'';
      while (e > s && edge.contains(t[e - 1])) {
        e--;
      }
      while (s < e && edge.contains(t[s])) {
        s++;
      }
    }
  }

  final label = t.substring(s, e);
  if (label.contains('[') || label.contains(']')) {
    return const LinkSite.no(LinkBlocked.bracket);
  }
  return LinkSite.at(s, e, label);
}

/// A URL the link grammar can hold.
///
/// `_link` reads `[^)\s]+`, so a close bracket or a space inside an address
/// would end the match early and leave the tail of somebody's URL sitting in
/// their sentence as text. Both are legal in a real URL — Wikipedia is full of
/// the first — so they are percent-encoded rather than refused, and so is a `%`
/// that is not already the start of an encoded character. Everything
/// else is left exactly as typed: an address that has been "helpfully"
/// rewritten is the kind of thing that fails months later.
String encodeLinkTarget(String url) => url
    .trim()
    .replaceAll(RegExp(r'%(?![0-9A-Fa-f]{2})'), '%25')
    .replaceAll(' ', '%20')
    .replaceAll('\t', '%09')
    .replaceAll('(', '%28')
    .replaceAll(')', '%29');

/// The edit Ctrl+K makes: [site] becomes `[label](url)`, caret after it.
///
/// [wiki] writes the `[[Title|page-id]]` form instead, for a link to another
/// page in the notebook. Both shapes go through here so that "what does
/// inserting a link do to the buffer" has one answer — and so that a page link
/// made this way is found again by [linkSiteAt], and can therefore be edited
/// and removed with the same two keystrokes as any other.
({String text, TextSelection selection}) applyLink(
    String text, LinkSite site,
    {required String label, required String url, bool wiki = false}) {
  // `[[|id]]` matches nothing — the wiki label is `[^\]|]+` — so a page link
  // with no words falls back to the page's own id rather than being written
  // as something no renderer will read.
  final ref = wiki
      ? '[[${label.isEmpty ? url : label}|$url]]'
      : '[$label](${encodeLinkTarget(url)})';
  return (
    text: text.replaceRange(site.start, site.end, ref),
    selection: TextSelection.collapsed(offset: site.start + ref.length),
  );
}

/// The edit "Remove link" makes: the words stay, the address goes.
({String text, TextSelection selection}) removeLink(String text, LinkSite site) {
  return (
    text: text.replaceRange(site.start, site.end, site.label),
    selection:
        TextSelection.collapsed(offset: site.start + site.label.length),
  );
}


/// The leaves of a span tree with the source offset each starts at, in order.
/// Built once per pass; [_slice] binary-searches it for each list item.
class _SpanIndex {
  _SpanIndex._(this.leaves);

  final List<({int at, int length, InlineSpan span})> leaves;

  static _SpanIndex of(TextSpan root) {
    final out = <({int at, int length, InlineSpan span})>[];
    var off = 0;
    void walk(InlineSpan span) {
      if (span is _SourceSpan) {
        out.add((at: off, length: span.source.length, span: span));
        off += span.source.length;
        return;
      }
      if (span is! TextSpan) return;
      final t = span.text;
      if (t != null) {
        out.add((at: off, length: t.length, span: span));
        off += t.length;
      }
      span.children?.forEach(walk);
    }

    walk(root);
    return _SpanIndex._(out);
  }

  /// The first leaf whose end is after [from].
  int firstReaching(int from) {
    var lo = 0, hi = leaves.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (leaves[mid].at + leaves[mid].length > from) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    return lo;
  }
}

/// Source offsets, sorted, with a range query.
class _SortedKeys {
  _SortedKeys(Iterable<int> keys) : _keys = (keys.toSet().toList()..sort());

  final List<int> _keys;

  /// Offsets in [from, to), in order.
  Iterable<int> within(int from, int to) sync* {
    var lo = 0, hi = _keys.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_keys[mid] >= from) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    for (var k = lo; k < _keys.length && _keys[k] < to; k++) {
      yield _keys[k];
    }
  }
}
