/// **The** inline Markdown grammar, and the only copy of it.
///
/// It used to exist twice — once in `md_render.inlineSpans` for reading and
/// once in `LiveMarkdownController._inline` for writing — as two hand-kept
/// alternations with hand-numbered capture groups. They disagreed in four
/// places, so text visibly changed shape every time the caret left a block:
/// `_italic_` was emphasis while typing and plain text when read, `####` was
/// a heading in one and hashes in the other. Worse, neither had a `***`
/// branch, so `***bold italic***` matched the `**` branch as `***bold
/// italic**` and rendered bold with a stray asterisk — exactly the imported
/// bold+italic bug, and reachable without importing anything by pressing
/// Ctrl+B then Ctrl+I.
///
/// Both renderers now scan with [mdInlineRe] and switch on [classifyInline],
/// so a branch added here reaches reading and writing in the same commit.
library;

/// What an inline match turned out to be.
enum MdInline {
  /// `![alt](onote://atom/<id>)` — a table, and later anything else that is
  /// not text, living inside a sentence. The payload is in the host block's
  /// `content.atoms`; this is only the reference. See [_atom].
  atom,
  wikiLink,
  extLink,
  bareUrl,
  math,

  /// `$$inner$$` — BOTH dollar pairs are part of the match, so the live editor
  /// draws one atom where the read renderer draws its centred line. Before
  /// this the inline form took only the INNER pair and left a literal stray
  /// dollar on each side the moment the caret entered the block — measured:
  /// a 65px centred equation collapsing to dollar + 21px atom + dollar.
  mathDisplay,

  /// `$ x $` — one space of padding each side, accepted ONLY when the inner
  /// run carries a backslash command. Money never contains a backslash; the
  /// guard is the same narrowness rule MathClipboard.looksLikeMaths applies,
  /// for the same reason (v0.20 $.5).
  mathPadded,

  /// `$$` with nothing between: an equation the person has started
  /// but not yet written into. Drawn as the same empty box they already
  /// see inside a half-filled fraction.
  mathEmpty,
  colour,
  boldItalic,
  bold,
  italic,
  code,
  strike,
  highlight,

  /// A highlight in a chosen colour: `{{=RRGGBB text}}`.
  ///
  /// The colour span's shape (`{{#RRGGBB text}}`) with `=` where `#` is, so
  /// the two differ in one character and nothing about the length rules, the
  /// optional alpha or the branch order changes. `==x==` stays and means the
  /// default yellow: it is in notes already and every other Markdown tool
  /// understands it.
  highlightColour,
  underline,
  subscript,
  superscript,
}

/// One classified match: what it is, and where its markers are.
///
/// [openLen]/[closeLen] let the live editor emit `marker + inner + marker` as
/// three substrings of the source, which is how it hides markers without
/// changing the character count the caret walks.
class MdMatch {
  const MdMatch({
    required this.kind,
    required this.openLen,
    required this.closeLen,
    required this.inner,
    this.label,
    this.target,
  });

  final MdInline kind;
  final int openLen;
  final int closeLen;

  /// The styled text between the markers.
  final String inner;

  /// Wiki/external link label; null otherwise.
  final String? label;

  /// Link id/url, or the colour's hex digits.
  final String? target;
}

// Ordering is load-bearing. An alternation tries its branches left to right at
// each position, so `***` MUST precede `**`, which must precede `*` — that is
// the whole fix for bold+italic. The flanking guards are the other half: they
// stop `2 * 3 * 4` from italicising " 3 " (a marker may not sit against a
// space) and stop `snake_case_name` and `a_1` from losing their underscores
// (an underscore marker may not sit against a word character, which is
// CommonMark's own rule and why `**` is the safe emphasis marker mid-word).
const String _bi = r'(\*\*\*(?![\s*])(.+?)(?<![\s*])\*\*\*)';
// `___both___`, the underscore spelling of the same thing — what bold wrapped
// round italic comes out as when both are written with underscores. Without it
// `__` claimed the outer pair and left `_both_` on the page. Same flanking
// rule as the other underscore forms, so `snake___case` is left alone.
const String _biU =
    r'((?<![\w\\])___(?![\s_])(.+?)(?<![\s_])___(?![\w]))';
const String _b = r'(\*\*(?![\s*])(.+?)(?<![\s*])\*\*)';
const String _i = r'(\*(?![\s*])(.+?)(?<![\s*])\*)';
const String _bU = r'((?<![\w\\])__(?![\s_])(.+?)(?<![\s_])__(?![\w]))';
const String _iU = r'((?<![\w\\])_(?![\s_])(.+?)(?<![\s_])_(?![\w]))';
// **A run at the edge of a run made of the same character.** Italicising
// the last word of a bold phrase writes `**big *word***`, and the closing
// `**` then sits against the italic's `*` — which the flanking rule above
// forbids, so plain bold stopped one star early and left `big *word*` with a
// stray asterisk on the page. Measured: 25 of 176 "a run inside part of
// another" cases broke, every one of them a same-character edge. These name
// the shape outright: the outer run's text, then a whole inner run flush
// against its closer (or opener). Tried BEFORE the plain forms of the same
// kind, so they win where they apply and nothing else changes where they do
// not. Each keeps the plain form's two groups — the whole match, then the
// text inside — so no group number elsewhere moves.
const String _bItEnd =
    r'(\*\*(?![\s*])((?:(?!\*\*)[^\n])*?\*(?![\s*])[^*\n]+?(?<![\s*])\*)\*\*)';
const String _bItStart =
    r'(\*\*(\*(?![\s*])[^*\n]+?(?<![\s*])\*(?:(?!\*\*)[^\n])*?(?<![\s*]))\*\*)';
const String _iBEnd =
    r'(\*(?![\s*])((?:(?!\*)[^\n])*?\*\*(?![\s*])[^*\n]+?(?<![\s*])\*\*)\*(?!\*))';
const String _iBStart =
    r'(\*(\*\*(?![\s*])[^*\n]+?(?<![\s*])\*\*(?:(?!\*)[^\n])*?(?<![\s*]))\*(?!\*))';
// The underscore spellings, with the same word-boundary rule as `__u__`.
const String _bUItEnd =
    r'((?<![\w\\])__(?![\s_])((?:(?!__)[^\n])*?(?<![\w\\])_(?![\s_])[^_\n]+?(?<![\s_])_)__(?![\w]))';
const String _bUItStart =
    r'((?<![\w\\])__(_(?![\s_])[^_\n]+?(?<![\s_])_(?![\w])(?:(?!__)[^\n])*?(?<![\s_]))__(?![\w]))';
const String _iUBEnd =
    r'((?<![\w\\])_(?![\s_])((?:(?!_)[^\n])*?(?<![\w\\])__(?![\s_])[^_\n]+?(?<![\s_])__)_(?![\w]))';
const String _iUBStart =
    r'((?<![\w\\])_(__(?![\s_])[^_\n]+?(?<![\s_])__(?![\w])(?:(?!_)[^\n])*?(?<![\s_]))_(?![\w]))';
// A subscript at the edge of a strike-through: `~~big ~word~~~`.
// Both need real text beside the subscript: a bare `~~~x~~~` stays refused,
// because `~~~` is how a code fence starts and the Ctrl+~ ladder stops at two.
const String _sSubEnd = r'(~~((?!~)(?:(?!~~)[^\n])+?~(?!~)[^\s~]+~)~~)';
const String _sSubStart = r'(~~(~(?!~)[^\s~]+~(?:(?!~~)[^\n])+?(?<!~))~~)';
const String _code = r'(`(.+?)`)';
const String _strike = r'(~~(.+?)~~)';
const String _high = r'(==(.+?)==)';
const String _under = r'(\+\+(.+?)\+\+)';
// Pandoc's subscript and superscript: `H~2~O`, `x^2^`.
//
// TWO rules, and both are load-bearing.
//
// 1. `~~` must stay strikethrough. A single tilde is a PREFIX of the double
//    one — the same shape as `*` inside `**`, which is the collision that
//    once rendered `***bold italic***` as bold plus a stray asterisk.
//    Answered twice over, because it is cheap:
//      * the inner class EXCLUDES `~`, so a subscript can neither begin on
//        the second tilde of a pair nor swallow one. This is what actually
//        does the work — a subscript branch simply cannot match anywhere
//        inside `~~struck~~`;
//      * and `_strike` sits BEFORE `_sub` in `_order`, so even if the inner
//        class were ever loosened, `~~…~~` still wins at the position it
//        starts on. `(?!~)` on both markers is the same belt on the outside.
//    Either one alone holds today; the test that proves the collision has to
//    break BOTH to make it fail, which is the honest thing to say about it.
//
// 2. The inner text may contain NO whitespace (`[^\s~]+`, `[^\s^]+`) — this
//    is Pandoc's own rule and it is what keeps ordinary prose literal. A
//    flanking guard alone is not enough: with a lazy `.+?` inner,
//    "3^2 = 9 and 4^2 = 16" matches `^2 = 9 and 4^` (the closing caret is
//    flanked by digits on both sides) and eats half the sentence. Forbidding
//    the space kills that, and with it "~5 to ~10", "a ~ b" and `~/Documents
//    ~/Downloads`. A lone `~` or `^` with no partner on its own side of a
//    space is simply a tilde or a caret, which is what people type.
// A sub- or superscript is one token — no spaces — EXCEPT that it may hold a
// coloured run, whose syntax has a space in it: colouring a superscript 2
// gives `^{{#e53935 2}}^`, and without this the `^` were left as text.
// Non-capturing throughout, so no group number moves.
/// A colour or highlight run, as something else's inner text may contain it
/// — `x^{{#e53935 2}}^` and `H~{{=F7E27A 2}}~O`. Either kind: they differ in
/// one character and a subscript cannot tell them apart.
const String _colourToken =
    r'\{\{[#=][0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})? [^\s{}]+\}\}';
const String _sub = r'(~(?!~)((?:' + _colourToken + r'|[^\s~])+)~(?!~))';
const String _sup = r'(\^((?:' + _colourToken + r'|[^\s^])+)\^)';
// Maths, with Pandoc's flanking rule — the opening `$` must be followed by a
// non-space, the closing one preceded by a non-space and NOT followed by a
// digit. Without those three guards the pattern eats money: measured against
// the old `(\$([^$\n]+?)\$)`, "coffee is $5 and lunch is $10 today" matched
// `$5 and lunch is $` and set a person's lunch order as an equation. Every
// guard earns its place — the trailing `(?!\d)` is the one that rejects the
// price pair specifically, since "5 and lunch is" ends in a non-space and
// would otherwise satisfy the rest.
const String _math = r'(\$([^\s$\n](?:[^$\n]*[^\s$\n])?)\$(?!\d))';

// An equation that is EMPTY — the two dollars Alt+= writes at the caret before
// the person has typed anything into it.
//
// It has to be part of the grammar, because the live editor draws whatever the
// grammar finds and shows anything it does not find as literal source: two
// dollar signs appearing mid-sentence, which is exactly the "random things
// popup" a person who has never heard of Markdown should never meet.
//
// The trailing guard keeps it off a display equation — in `$$x$$` the pair at
// index 0 is followed by `x`, so this declines and `_math` takes `$x$` as
// before. The empty capture group is what gives the classifier an inner of
// `''`, which is how every consumer recognises "nothing here yet".
const String _mathEmpty = r'((?<!\$)\$()\$(?![^\s]))';

// Both pairs consumed — see [MdInline.mathDisplay]. The inner guards are
// `_math`'s own (non-space at both ends, no trailing digit), so the money
// rule holds here too.
const String _mathDisplay =
    r'(\$\$([^\s\$\n](?:[^\$\n]*[^\s\$\n])?)\$\$(?!\d))';

// One space of padding, backslash-guarded — see [MdInline.mathPadded].
const String _mathPadded =
    r'(\$ ([^\$\n]*\\[a-zA-Z]+[^\$\n]*) \$)';
// **A colour run may hold one coloured run.** Recolouring part of a coloured
// phrase writes `{{#c1 big {{#c2 word}}}}`, and with a plain lazy body the
// FIRST `}}` closed the outer run, leaving `big {{#c2 word` and a stray `}}`.
// The body is now a sequence of either a whole inner colour run, tried first,
// or any character that does not start `}}`. One level, which is what the
// toolbar can produce; the inner run's own text may not contain `}}`.
const String _colour =
    r'(\{\{#([0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?) ' + _braceBody + r'\}\})';

/// The body of a `{{…}}` run: either ONE whole nested run of either kind, or
/// any character that does not start `}}`.
///
/// **Either kind**, so a colour may hold a highlight and a highlight a
/// colour: highlighting a word that is already coloured writes
/// `{{=hex {{#hex word}}}}`, and a body that only allowed its own kind
/// stopped at the inner run's `}}` — the outer run then did not match at all
/// and its braces were drawn as text, which is the failure GitHub #17 was
/// about. Measured by `style_combinations_test`: both orders, which it checks
/// for every pair of styles.
///
/// One level, which is what the toolbar can produce; the inner run's own text
/// may not contain `}}`.
const String _braceBody =
    r'((?:\{\{[#=][0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})? (?:(?!\}\})[^\n])+\}\}'
    r'|(?!\}\})[^\n])+?)';

/// `{{=RRGGBB text}}` — [_colour]'s shape, `=` for `#`, and the same
/// one-level body so that highlighting part of a highlighted phrase reads
/// whole rather than closing on the first `}}`.
const String _highColour =
    r'(\{\{=([0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?) ' + _braceBody + r'\}\})';

const String _wiki = r'(\[\[([^\]|]+)(?:\|([^\]]+))?\]\])';

/// **An inline atom: a thing that is not text, living in a sentence.**
///
/// `![2x3 table](onote://atom/<uuid>)`, with the payload in the host block's
/// own `content.atoms` (v0.19 §B). Deliberately the `![…](…)` shape the image
/// dialect already uses and deliberately CommonMark, so a foreign reader
/// shows the alt text rather than a syntax error, and so the two renderers
/// share one branch instead of drifting apart the way bold and italic once
/// did.
///
/// `onote://` is already ours — `md_common.markdownInline` exports wiki-links
/// as `[title](onote://page/id)` — and `_link` below matches only `https?:`,
/// `mailto:` and `file:`, so nothing else can claim this.
const String _atom =
    r'(!\[([^\]]*)\]\(onote://atom/(' + atomIdPattern + r')\))';

/// What an atom id may look like, in ONE place.
///
/// Openote's own ids are UUIDv7 and would be satisfied by hex and hyphens
/// alone, but an id that came from somewhere else must still round-trip
/// rather than have its reference read as literal text, so this is as wide as
/// it can be while still ending at the closing bracket. Shared with
/// `InlineAtom`, which builds the same reference: two copies of this drifting
/// apart is how the editor and the renderer once disagreed about bold.
const String atomIdPattern = r'[A-Za-z0-9_.\-]{1,64}';
const String _link = r'(\[([^\]\[]+)\]\((https?://[^)\s]+|mailto:[^)\s]+|file:///[^)\s]+)\))';
// Last: an explicit `[label](url)` must win at the same position, and the
// lookbehind keeps a bare URL from firing mid-word or on the `(url)` half of
// a link the scanner has already stepped over.
const String _bare = r'((?:^|(?<=[\s(<]))(https?://[^\s)\]<]+))';

/// Group numbers, derived once from the order above rather than counted by
/// hand — miscounting them is what made the two old copies so fragile.
const _order = <MapEntry<MdInline, int>>[
  // FIRST, and it costs nothing: an atom opens with `!` and nothing else in
  // this grammar does, so it can never be in contention at the same offset.
  MapEntry(MdInline.atom, 3), // outer, alt, id
  MapEntry(MdInline.wikiLink, 3), // outer, label, id
  MapEntry(MdInline.extLink, 3), // outer, label, url
  MapEntry(MdInline.colour, 3), // outer, hex, text
  MapEntry(MdInline.highlightColour, 3), // outer, hex, text
  MapEntry(MdInline.boldItalic, 2),
  MapEntry(MdInline.bold, 2),
  MapEntry(MdInline.italic, 2),
  MapEntry(MdInline.underline, 2), // ++u++ before __u__ can claim it
  MapEntry(MdInline.strike, 2),
  MapEntry(MdInline.highlight, 2),
  // AFTER strike: `~~` must beat `~`, exactly as `**` beats `*` above.
  MapEntry(MdInline.subscript, 2),
  MapEntry(MdInline.superscript, 2),
  MapEntry(MdInline.code, 2),
  // Display first: at the same offset `$$x$$` must be read whole, or the
  // single-dollar form takes the inner pair and strands a dollar each side.
  MapEntry(MdInline.mathDisplay, 2),
  MapEntry(MdInline.math, 2),
  MapEntry(MdInline.mathPadded, 2),
  // AFTER the filled form, so `$x$` always wins where it can.
  MapEntry(MdInline.mathEmpty, 2),
  MapEntry(MdInline.bareUrl, 2),
];

/// Every way a kind can be written, tried in this order. Each alternative
/// carries exactly the kind's group count (see [_order]), so a kind with
/// several simply occupies that many times its groups in [mdInlineRe].
List<String> _alternativesFor(MdInline k) => switch (k) {
      MdInline.boldItalic => const [_bi, _biU],
      MdInline.bold => const [_bItEnd, _bItStart, _bUItEnd, _bUItStart, _b, _bU],
      MdInline.italic => const [_iBEnd, _iBStart, _iUBEnd, _iUBStart, _i, _iU],
      MdInline.strike => const [_sSubEnd, _sSubStart, _strike],
      _ => [_patternFor(k)],
    };

String _patternFor(MdInline k) => switch (k) {
      MdInline.atom => _atom,
      MdInline.wikiLink => _wiki,
      MdInline.extLink => _link,
      MdInline.colour => _colour,
      MdInline.highlightColour => _highColour,
      MdInline.boldItalic => _bi,
      MdInline.bold => _b,
      MdInline.italic => _i,
      MdInline.underline => _under,
      MdInline.strike => _strike,
      MdInline.highlight => _high,
      MdInline.subscript => _sub,
      MdInline.superscript => _sup,
      MdInline.code => _code,
      MdInline.math => _math,
      MdInline.mathDisplay => _mathDisplay,
      MdInline.mathPadded => _mathPadded,
      MdInline.mathEmpty => _mathEmpty,
      MdInline.bareUrl => _bare,
    };

/// Marker widths, by kind. `-1` means "work it out from the match".
int _openLen(MdInline k) => switch (k) {
      MdInline.boldItalic => 3,
      MdInline.bold || MdInline.strike || MdInline.highlight => 2,
      MdInline.underline => 2,
      MdInline.italic || MdInline.code || MdInline.math => 1,
      MdInline.mathEmpty => 1,
      // The opening '$$' / '$ ' and their mirrored closers.
      MdInline.mathDisplay || MdInline.mathPadded => 2,
      MdInline.subscript || MdInline.superscript => 1,
      _ => -1,
    };

/// The one scanner. Built by joining the ordered branch patterns, so the
/// group indices below are computed, never counted.
final InlineScanner mdInlineRe = InlineScanner._(
    RegExp(_inlineSource), RegExp(_boundedSource(_inlineSource)));

final String _inlineSource = [
  for (final e in _order) ..._alternativesFor(e.key)
].join('|');

/// A line longer than this is read by [InlineScanner] in two parts. Under it the
/// pattern is the one written above, so what an ordinary paragraph looks like
/// cannot have changed.
const int kLongLine = 3000;

/// **The same pattern, with a limit on how far a run is looked for.**
///
/// Every run is looked for from its opener to its closer, and an opener with
/// no closer is looked for to the end of the line. Anyone who can write in a
/// shared notebook can therefore put a line of nothing but openers in it, and
/// the time to read it grows with the square of its length: forty thousand
/// characters of `{{#112233 ` kept the app busy for 37 seconds each time the
/// page was drawn, counted or searched. This pattern looks no further than
/// [kLongRun] characters (a colour run's inner run, [kLongInner]); [_scan]
/// then finds the longer runs that really are closed.
String _boundedSource(String source) {
  var s = source
      .replaceAll(r'(.+?)', '(.{1,$kLongRun}?)')
      .replaceAll(r'(?:(?!\}\})[^\n])+\}\}', '(?:(?!\\}\\})[^\\n]){1,$kLongInner}\\}\\}')
      .replaceAll(r'|(?!\}\})[^\n])+?)', '|(?!\\}\\})[^\\n]){1,$kLongRun}?)')
      .replaceAll(r'[^\]|]+)', '[^\\]|]{1,$kLongRun})')
      .replaceAll(r'(?:\|([^\]]+))?', '(?:\\|([^\\]]{1,$kLongRun}))?')
      .replaceAll(r'[^*\n]+?', '[^*\\n]{1,$kLongRun}?')
      .replaceAll(r'[^_\n]+?', '[^_\\n]{1,$kLongRun}?');
  s = s.replaceAllMapped(RegExp(r'\[\^\\n\]\)\*\?'), (_) => '[^\\n]){0,$kLongRun}?');
  return s;
}

/// How far the quick pattern looks for a closer.
const int kLongRun = 200;

/// How far it looks inside a colour run for the run nested in it.
const int kLongInner = 50;

/// What a long line may cost the second look, in steps. It is a count and not
/// a time, so the same line is always read the same way.
const int kLongWork = 4000000;

/// [mdInlineRe]: the pattern for an ordinary line, and for a long line a
/// quick one followed by a look at the few places where a longer run may start.
///
/// **A line of up to [kLongLine] characters is read with the pattern as it
/// always was.** A longer one is read in two parts that together give exactly
/// what that pattern would, for a run of any length: the quick pattern (which
/// gives up on a run when its closer is further than [kLongRun]) finds the
/// next run that is near, and each place before it that could open a run is
/// tried with the full pattern, because only a long run can start there.
///
/// Trying a place costs up to the rest of the line (and for a `{{` run, that
/// many times the runs nested in it). A place with no closer after it is not
/// tried, and the cost of the others is counted before each try: when a
/// hostile line has used up [kLongWork] the remaining long runs are shown as
/// typed, the same every time. Ordinary long lines, even a whole page as one
/// line or one run of a million characters, stay well inside it.
class InlineScanner {
  InlineScanner._(this._usual, this._quick);
  final RegExp _usual;
  final RegExp _quick;

  /// The character that must come after an opener for a run to close, by the
  /// opener's first character. `h` (a bare address) needs none.
  static const Map<String, String> _closer = {
    '*': '*', '_': '_', '+': '+', '~': '~', '=': '=', '{': '}', '[': ']',
    '!': ']', r'$': r'$', '^': '^', '`': '`', 'h': '',
  };

  bool _long(String s) {
    var run = 0;
    for (var i = 0; i < s.length; i++) {
      if (s.codeUnitAt(i) == 10) {
        run = 0;
      } else if (++run > kLongLine) {
        return true;
      }
    }
    return false;
  }

  Iterable<RegExpMatch> allMatches(String input, [int start = 0]) =>
      _long(input) ? _scan(input, start) : _usual.allMatches(input, start);

  Iterable<RegExpMatch> _scan(String input, int start) sync* {
    var at = start;
    var work = kLongWork;
    // The line being looked at: where it ends, the last place each closer
    // character is on it, and where its `{{` are.
    var lineFrom = -1, lineEnd = -1;
    final last = <String, int>{};
    final braces = <int>[];
    void enter(int i) {
      if (i >= lineFrom && i < lineEnd) return;
      lineFrom = input.lastIndexOf('\n', i) + 1;
      final e = input.indexOf('\n', i);
      lineEnd = e < 0 ? input.length : e;
      last.clear();
      braces.clear();
      for (var k = lineFrom; k < lineEnd; k++) {
        final c = input[k];
        if (_closer.containsKey(c) || c == '}' || c == ']') last[c] = k;
        if (c == '{' && k + 1 < lineEnd && input[k + 1] == '{') braces.add(k);
      }
    }

    int nestedAfter(int i) {
      var lo = 0, hi = braces.length;
      while (lo < hi) {
        final mid = (lo + hi) >> 1;
        if (braces[mid] <= i) {
          lo = mid + 1;
        } else {
          hi = mid;
        }
      }
      return braces.length - lo;
    }

    RegExpMatch? next;
    var nextFrom = -1;
    while (at <= input.length) {
      if (nextFrom < 0 || (next != null && next.start < at)) {
        next = _first(_quick, input, at);
        nextFrom = at;
      }
      final stop = next?.start ?? input.length;
      RegExpMatch? long;
      for (var i = at; i <= stop && i < input.length; i++) {
        final c = input[i];
        final want = _closer[c];
        if (want == null) continue;
        enter(i);
        if (c == 'h') {
          if (!input.startsWith('http', i)) continue;
        } else if ((last[want] ?? -1) <= i) {
          continue; // nothing after it can close it
        }
        final cost = (lineEnd - i) * (c == '{' ? 1 + nestedAfter(i) : 8);
        if (cost > work) continue;
        final m = _usual.matchAsPrefix(input, i) as RegExpMatch?;
        if (m != null) {
          work -= (m.end - i) * (c == '{' ? 1 + nestedAfter(i) : 8);
          long = m;
          break;
        }
        work -= cost;
      }
      final m = long ?? next;
      if (m == null) return;
      yield m;
      at = m.end > m.start ? m.end : m.end + 1;
      if (at > input.length) return;
      // A quick match still ahead stays good; one inside a long run is dropped
      // at the top of the loop.
    }
  }

  RegExpMatch? _first(RegExp re, String input, int at) {
    for (final m in re.allMatches(input, at)) {
      return m;
    }
    return null;
  }

  RegExpMatch? firstMatch(String input) {
    for (final m in allMatches(input)) {
      return m;
    }
    return null;
  }

  bool hasMatch(String input) => firstMatch(input) != null;
}

/// For the test: the pattern of an ordinary line, and the bounded one of a long line.
RegExp get usualInlineRe => RegExp(_inlineSource);
RegExp get boundedInlineRe => RegExp(_boundedSource(_inlineSource));

/// Where each kind's outer group starts, in the same computed order.
final Map<MdInline, int> _groupBase = () {
  final m = <MdInline, int>{};
  var g = 1;
  for (final e in _order) {
    m[e.key] = g;
    // A kind with several alternatives (asterisk and underscore spellings,
    // the edge shapes) occupies that many times its group count.
    final mult = _alternativesFor(e.key).length;
    g += e.value * mult;
  }
  return m;
}();

/// Classify a match produced by [mdInlineRe].
///
/// Never returns null: every branch of the alternation is covered here, which
/// is what stops a renderer falling through to somebody else's `else` and
/// dereferencing a group that did not participate.
MdMatch classifyInline(RegExpMatch m) {
  for (final e in _order) {
    final g = _groupBase[e.key]!;
    // Each alternative in turn, in the order [_alternativesFor] lists them.
    final alts = _alternativesFor(e.key).length;
    for (var alt = 0; alt < alts; alt++) {
      final base = g + alt * e.value;
      if (m.group(base) == null) continue;
      switch (e.key) {
        case MdInline.atom:
          // `inner` is the ALT TEXT, because that is what a renderer with no
          // atom of that id — an older build, an export, a foreign reader —
          // should show. `target` is the id the payload is under.
          return MdMatch(
              kind: e.key,
              openLen: 2, // '!['
              closeLen: 0,
              inner: m.group(base + 1)!,
              label: m.group(base + 1),
              target: m.group(base + 2));
        case MdInline.wikiLink:
          return MdMatch(
              kind: e.key,
              openLen: 2,
              closeLen: 2,
              inner: m.group(base + 1)!,
              label: m.group(base + 1),
              target: m.group(base + 2));
        case MdInline.extLink:
          return MdMatch(
              kind: e.key,
              openLen: 1,
              closeLen: 0,
              inner: m.group(base + 1)!,
              label: m.group(base + 1),
              target: m.group(base + 2));
        case MdInline.colour:
        case MdInline.highlightColour:
          final hex = m.group(base + 1)!;
          return MdMatch(
              kind: e.key,
              openLen: hex.length + 4, // '{{#' or '{{=', the hex, and a space
              closeLen: 2,
              inner: m.group(base + 2)!,
              target: hex);
        case MdInline.bareUrl:
          return MdMatch(
              kind: e.key,
              openLen: 0,
              closeLen: 0,
              inner: m.group(base + 1)!,
              target: m.group(base + 1));
        default:
          final len = _openLen(e.key);
          return MdMatch(
              kind: e.key,
              openLen: len,
              closeLen: len,
              inner: m.group(base + 1)!);
      }
    }
  }
  // Unreachable while every branch is listed in `_order`; a plain span is a
  // safer failure than an exception inside a paint.
  return MdMatch(
      kind: MdInline.bold, openLen: 0, closeLen: 0, inner: m.group(0)!);
}

/// **Which runs can hold other runs** — and therefore which inner text is
/// scanned again rather than drawn as it stands.
///
/// GitHub #17: *"I'm unable to use more than one text formatting at the same
/// time. I'd like to make a word bold and change its color."* Neither renderer
/// looked inside a run, so the outer style applied and the inner one's markers
/// were left on the page as text — `**{{#e53935 word}}**` drew a bold
/// `{{#e53935 word}}`. Measured across 117 outer/inner pairs before this
/// existed: 12 drew correctly when read and 2 in the editor, so it was every
/// combination rather than colour, italic-inside-bold included.
///
/// Asked by BOTH renderers and by the editor's caret table, which have to
/// agree exactly: a run the renderer opens but the caret table does not would
/// leave its markers invisible and walkable.
///
/// Not code (its text is literal, by CommonMark and by intent), not maths or
/// atoms (drawn as one object), not bare URLs, and not wiki links, whose label
/// is a page's title. An external link's words can carry styling, because
/// bolding part of a link is something the toolbar will do.
bool inlineKindNests(MdInline k) => switch (k) {
      MdInline.bold ||
      MdInline.italic ||
      MdInline.boldItalic ||
      MdInline.underline ||
      MdInline.strike ||
      MdInline.highlight ||
      MdInline.highlightColour ||
      MdInline.colour ||
      MdInline.subscript ||
      MdInline.superscript ||
      MdInline.extLink =>
        true,
      _ => false,
    };

/// How many runs deep the renderers and the caret table will look.
///
/// Every level is strictly shorter than the one around it, so the walk ends
/// regardless; the cap is for a pathological line, not for prose, where two
/// levels is already unusual. ONE constant for all three walkers, because a
/// renderer that looked one level deeper than the caret table would hide
/// markers the caret did not know were there. Past it, inner text is drawn as
/// it stands — what every level did before.
const int kInlineNestDepth = 4;

// ── Line grammar ──────────────────────────────────────────────────────────
//
// The other half of the drift. `md_render` accepted only `-` as a bullet
// while the live editor accepted `-` and `*`, so `* item` greyed out like a
// real marker as you typed it and came back as literal text the moment you
// clicked away. See editor/list_editing.dart for the parser these feed.

final RegExp mdHeadingRe = RegExp(r'^(#{1,3})( +)');
final RegExp mdCheckboxRe = RegExp(r'^([ \t]*)[-*+] \[( |x|X)\]\s?(.*)$');
final RegExp mdBulletRe = RegExp(r'^([ \t]*)[-*+][ \t]+(.*)$');
final RegExp mdNumberedRe = RegExp(r'^([ \t]*)(\d{1,9})[.)][ \t]+(.*)$');
final RegExp mdQuoteRe = RegExp(r'^>\s?(.*)$');
final RegExp mdDividerRe = RegExp(r'^\s*([-*_])(\s*\1){2,}\s*$');

/// **Every equation in a piece of Markdown**, as (where it starts, where it
/// ends, and the LaTeX inside).
///
/// A standalone walk over [mdInlineRe], for the things that must read a
/// paragraph's maths without a live editor open on it — re-working answers
/// after the angle mode changes, for one. The live editor has its own copy of
/// this walk over the buffer it is editing; this is the same grammar for text
/// at rest.
Iterable<({int start, int end, String latex})> mathRunsIn(String text) sync* {
  for (final m in mdInlineRe.allMatches(text)) {
    final c = classifyInline(m);
    if (c.kind != MdInline.math &&
        c.kind != MdInline.mathDisplay &&
        c.kind != MdInline.mathPadded) {
      continue;
    }
    yield (start: m.start, end: m.end, latex: c.inner.trim());
  }
}

/// The same run with a new equation in it, dollars and all.
String replaceMathRun(String text, ({int start, int end, String latex}) run,
    String latex) {
  final full = text.substring(run.start, run.end);
  var d = 0;
  while (d < full.length && full.codeUnitAt(d) == 0x24) {
    d++;
  }
  final wrap = r'$' * (d == 0 ? 1 : d);
  return text.replaceRange(run.start, run.end, 'wrapLATEXwrap'
      .replaceFirst('wrap', wrap)
      .replaceFirst('LATEX', latex)
      .replaceFirst('wrap', wrap));
}


/// **How much of a link is the address, and how much is the words.**
///
/// [MdMatch.openLen] and [MdMatch.closeLen] record what the READ renderer
/// needs, and for the two link shapes that is not the whole of the marker:
/// `extLink` says `[` and nothing else, leaving `](https://…)` unaccounted
/// for, and `wikiLink` says `[[` and `]]` while `|<page-id>` sits between the
/// label and the closer. The live editor emits `marker + inner + marker` as
/// three substrings of the source, so an incomplete pair cannot cover the
/// match — which is why links were the last inline kinds left as legible
/// source, and the one place where clicking into a sentence still changed what
/// it said.
///
/// This is the completed pair, derived from the match rather than stored, so
/// there is one answer rather than a second table to keep in step.
///
/// **Null the moment the arithmetic does not add up**, and that is the whole
/// safety story: the caller falls back to drawing the source, exactly as it
/// did before. A grammar change can therefore cost the live form of a link,
/// but it can never cost the coverage invariant that keeps every caret offset
/// in a paragraph exactly where the buffer says it is.
({int openLen, int closeLen})? linkMarkers(
    MdInline kind, String? label, String full) {
  final open = switch (kind) {
    MdInline.extLink => 1, // '['
    MdInline.wikiLink => 2, // '[['
    _ => -1,
  };
  if (open < 0 || label == null) return null;
  final close = full.length - open - label.length;
  // A closer of nothing would mean the label ran to the end of the match,
  // which no link shape can do — both of them end in a bracket.
  if (close <= 0) return null;
  // And the label really does sit where the arithmetic says. Cheap, and it is
  // what turns "probably" into "proven" for the substring the caller emits.
  if (full.length < open + label.length) return null;
  if (full.substring(open, open + label.length) != label) return null;
  return (openLen: open, closeLen: close);
}
