/// LaTeX → editing tree (plan: v0.18 §8.1).
///
/// Every equation Openote has ever stored is a LaTeX string — typed, pasted,
/// or decoded out of a OneNote file by the Rust importer. The visual editor
/// works on a tree, so this is the door between them.
///
/// **The honesty rule.** This parser knows a bounded set of commands, and it
/// says so when it meets something outside that set instead of guessing.
/// A guess here would be the worst possible failure: the student opens an
/// imported equation, the editor silently drops the half it didn't recognise,
/// and the first keystroke saves the damage. When [parseLatex] reports
/// `ok == false` the block opens in the LaTeX view instead, with the source
/// intact — which is exactly what v0.18 §6.6 promises.
library;

import 'math_inventory.dart';
import 'math_tree.dart';

class MathParseResult {
  const MathParseResult.ok(this.root)
      : supported = true,
        unknown = null;
  const MathParseResult.unsupported(this.unknown) : root = null, supported = false;

  final MRow? root;
  final bool supported;

  /// The command that stopped us, for the "not in the visual editor" notice.
  final String? unknown;
}

/// Commands that are plain symbols — safe to carry as one atom. Built from the
/// inventory (so anything a button can insert can also be re-opened) plus the
/// ones only imports and hand-written LaTeX produce.
final Set<String> _knownSymbols = () {
  final out = <String>{};
  // Whatever the inventory can emit, this can read back — INCLUDING symbols
  // buried in a structure's slots. `\sum` only ever appears as the base of a
  // script, so a top-level-only scan silently refused every summation the app
  // itself had written.
  void collect(MNode n) {
    if (n is MSym && n.tex.startsWith('\\')) out.add(n.tex);
    // `contentSlots`, not `slots`: an n-ary's operator sign lives in a row the
    // caret deliberately cannot enter, so a navigable-only walk drops \sum,
    // \int, \prod and \lim — and the app then refused to re-open equations it
    // had written itself. Same failure as the original top-level-only scan,
    // one level further in.
    for (final slot in n.contentSlots) {
      for (final child in slot.children) {
        collect(child);
      }
    }
  }

  for (final item in mathItems) {
    item.build().forEach(collect);
  }
  out.addAll([
    // Spacing and punctuation the importer and latex_compat emit.
    r'\,', r'\;', r'\:', r'\!', r'\ ', r'\quad', r'\qquad',
    r'\{', r'\}', r'\|', r'\%', r'\&', r'\#', r'\_', r'\$',
    r'\ldots', r'\cdots', r'\vdots', r'\ddots', r'\dots',
    // Relations and operators outside the palette but common in notes.
    r'\ne', r'\le', r'\ge', r'\lneq', r'\gneq', r'\prec', r'\succ',
    r'\subseteq', r'\supseteq', r'\supset', r'\sqsubset',
    r'\uparrow', r'\downarrow', r'\Uparrow', r'\Downarrow',
    r'\longrightarrow', r'\longleftarrow', r'\longleftrightarrow',
    r'\implies', r'\impliedby', r'\iff', r'\gets',
    r'\ast', r'\star', r'\circ', r'\bullet', r'\otimes', r'\ominus',
    r'\wedge', r'\vee', r'\lnot', r'\top', r'\bot',
    r'\aleph', r'\ell', r'\Re', r'\Im', r'\wp', r'\imath', r'\jmath',
    r'\prime', r'\backslash', r'\surd', r'\infty',
    r'\rightarrow', r'\Rightarrow', r'\leftarrow', r'\Leftarrow',
    r'\leftrightarrow', r'\Leftrightarrow', r'\rightleftharpoons',
    r'\epsilon', r'\vartheta', r'\varphi', r'\varsigma', r'\varrho',
    r'\varepsilon', r'\varpi',
    // Style switches that carry no structure of their own.
    r'\displaystyle', r'\textstyle', r'\scriptstyle', r'\limits', r'\nolimits',
  ]);
  return out;
}();

/// Single-argument wrappers that become an accent node.
const _accents = {
  r'\hat', r'\bar', r'\vec', r'\dot', r'\ddot', r'\tilde', r'\overline',
  r'\widehat', r'\widetilde', r'\check', r'\breve', r'\acute', r'\grave',
};

/// Single-argument wrappers we keep verbatim as one atom (`\mathbb{R}`).
const _fontWrappers = {
  r'\mathbb', r'\mathrm', r'\mathbf', r'\mathit', r'\mathcal', r'\mathfrak',
  r'\mathsf', r'\mathtt', r'\boldsymbol', r'\operatorname',
};

/// What [MathParseResult.unknown] holds when brackets nest past the limit. A
/// marker, not words: the editor says it as [MathProblem.tooDeep].
const String kParseTooDeep = 'tooDeep';

// stays-english: LaTeX environment names
const _matrixEnvs = {'pmatrix', 'bmatrix', 'vmatrix', 'Vmatrix', 'Bmatrix', 'matrix', 'cases'};

/// Delimiters `\left`/`\right` accept.
const _delims = {
  '(', ')', '[', ']', '|', '.', '/', '<', '>',
  r'\{', r'\}', r'\|', r'\langle', r'\rangle',
  r'\lvert', r'\rvert', r'\lVert', r'\rVert',
  r'\lfloor', r'\rfloor', r'\lceil', r'\rceil', r'\vert', r'\Vert',
  r'\uparrow', r'\downarrow',
};

MathParseResult parseLatex(String source) {
  // This file promises that anything it cannot read comes back as
  // `unsupported` and opens in the LaTeX view with the source intact. A
  // throw anywhere in the parse (a half-typed equation reaching a spot no
  // one thought of) keeps that promise too (#77).
  final p = _Parser(_dropDanglingSpace(_strip(source)));
  try {
    final row = p.parseRow(depth: 0);
    if (p.unknown != null) return MathParseResult.unsupported(p.unknown);
    if (!p.atEnd) return MathParseResult.unsupported(p.rest);
    return MathParseResult.ok(row);
  } on RangeError {
    return MathParseResult.unsupported(p.rest);
  } on StateError {
    return MathParseResult.unsupported(p.rest);
  }
}

/// A space at the end of an equation is written `\ `, and storing the
/// equation trims it to a backslash on its own — which is not a command, and
/// would send an ordinary `\sqrt[3]{8} ` off to the LaTeX view on reload.
/// The space was the last thing typed and means nothing at the end, so it
/// goes.
String _dropDanglingSpace(String s) {
  var t = s;
  while (t.endsWith(r'\') && !t.endsWith(r'\\')) {
    t = t.substring(0, t.length - 1).trimRight();
  }
  return t;
}

/// `$x$` and `$$x$$` still arrive from Markdown-shaped imports, and a stray
/// pair of dollars is not a reason to refuse the whole equation.
String _strip(String s) {
  var t = s.trim();
  for (final d in [r'$$', r'$']) {
    if (t.length > 2 * d.length && t.startsWith(d) && t.endsWith(d)) {
      t = t.substring(d.length, t.length - d.length).trim();
      break;
    }
  }
  return t;
}

MClass classOf(String tex) {
  if (tex.length == 1) {
    final c = tex.codeUnitAt(0);
    if (c >= 48 && c <= 57) return MClass.digit;
    if ((c >= 65 && c <= 90) || (c >= 97 && c <= 122)) return MClass.letter;
    switch (tex) {
      case '+' || '-' || '*' || '/' || '±':
        return MClass.op;
      case '=' || '<' || '>':
        return MClass.rel;
      case '(' || '[':
        return MClass.open;
      case ')' || ']':
        return MClass.close;
    }
    return MClass.other;
  }
  for (final item in mathItems) {
    for (final n in item.build()) {
      if (n is MSym && n.tex == tex) return n.cls;
    }
  }
  return MClass.other;
}

class _Parser {
  _Parser(this.s);

  final String s;
  int i = 0;
  String? unknown;

  bool get atEnd => i >= s.length;
  String get rest => s.substring(i.clamp(0, s.length), (i + 12).clamp(0, s.length));

  void _fail(String what) => unknown ??= what;

  /// The `]` that closes a root's index, counting the brackets and braces
  /// passed on the way so a root written inside another root's index does
  /// not end it early.
  int _closingBracket(int from) {
    var braces = 0;
    var brackets = 0;
    for (var k = from; k < s.length; k++) {
      final c = s[k];
      if (c == r'\') {
        k++; // `\]` and its like are one token, not a bracket
        continue;
      }
      if (c == '{') {
        braces++;
      } else if (c == '}') {
        if (braces > 0) braces--;
      } else if (c == '[') {
        brackets++;
      } else if (c == ']') {
        if (braces == 0 && brackets == 0) return k;
        if (brackets > 0) brackets--;
      }
    }
    return -1;
  }

  /// Parses until a token that belongs to the caller (`}`, `&`, `\\`,
  /// `\right`, `\end`) or the end of the input.
  MRow parseRow({required int depth, String? stopAt}) {
    final row = MRow();
    while (!atEnd && unknown == null) {
      final c = s[i];
      if (c == '}' || c == '&') break;
      // A comma (or a `;`, when the values have decimal commas) separates
      // one argument of a call from the next; anywhere else it is an
      // ordinary character and this is null.
      if (c == stopAt) break;
      if (c == r'\' && (_peekCmd() == r'\\' || _peekCmd() == r'\right' || _peekCmd() == r'\end')) {
        break;
      }
      if (depth > 40) {
        _fail(kParseTooDeep);
        break;
      }
      _parseOne(row, depth);
    }
    return row;
  }

  String _peekCmd() {
    // Past the end there is no command (#77): callers peek after reading
    // `\left(` or `\begin{x}` with nothing following.
    if (i >= s.length || s[i] != r'\') return '';
    if (i + 1 < s.length && s[i + 1] == r'\') return r'\\';
    var j = i + 1;
    while (j < s.length && _isAlpha(s.codeUnitAt(j))) {
      j++;
    }
    // A lone backslash at the very end: hand back the one character rather
    // than reading off the end of the string. Trimming an equation that ends
    // in a space leaves exactly this, and it used to throw all the way out of
    // MathEditor.open — past the promise this file makes, which is that
    // anything it cannot read comes back as `unsupported` and opens in the
    // LaTeX view with the source intact.
    if (j == i + 1) {
      return i + 2 <= s.length ? s.substring(i, i + 2) : s.substring(i);
    }
    return s.substring(i, j);
  }

  String _readCmd() {
    final c = _peekCmd();
    i += c.length;
    return c;
  }

  void _skipSpace() {
    while (i < s.length && (s[i] == ' ' || s[i] == '\n' || s[i] == '\t')) {
      i++;
    }
  }

  /// The next `{…}` group, or a single token if the argument is unbraced
  /// (`\frac12` and `x^2` are both legal LaTeX).
  MRow _argument(int depth) {
    _skipSpace();
    if (atEnd) return MRow();
    if (s[i] == '{') {
      i++;
      final r = parseRow(depth: depth + 1);
      if (!atEnd && s[i] == '}') {
        i++;
      } else {
        _fail('unclosed {');
      }
      return r;
    }
    final one = MRow();
    _parseOne(one, depth + 1);
    return one;
  }

  String _rawBraced() {
    _skipSpace();
    if (atEnd || s[i] != '{') return '';
    var d = 0;
    final start = ++i;
    while (i < s.length) {
      if (s[i] == '{') d++;
      if (s[i] == '}') {
        if (d == 0) break;
        d--;
      }
      i++;
    }
    final out = s.substring(start, i);
    if (i < s.length) i++;
    return out;
  }

  String? _readDelimToken() {
    _skipSpace();
    if (atEnd) return null;
    if (s[i] == r'\') {
      final c = _peekCmd();
      if (_delims.contains(c)) {
        i += c.length;
        return c;
      }
      return null;
    }
    final ch = s[i];
    if (_delims.contains(ch)) {
      i++;
      return ch;
    }
    return null;
  }

  void _parseOne(MRow row, int depth) {
    final c = s[i];

    if (c == ' ' || c == '\n' || c == '\t') {
      i++;
      return;
    }
    if (c == '{') {
      // A bare group: its contents join this row, because the tree has real
      // slots and no group node.
      //
      // But WHERE it began is remembered, because one thing does still
      // depend on the grouping: a script that follows takes the whole group
      // as its base. `{16}^{2}` — which is exactly how this editor stores
      // `16²` — was read as `1` then `6²`, so every power with more than
      // one character in its base came back WRONG the first time the note
      // was reopened: 16² became 36, 10⁸ became 0, and 1000×1.05³ became
      // 125000. Silent, and in the student's saved work.
      final startedAt = row.length;
      i++;
      final inner = parseRow(depth: depth + 1);
      if (!atEnd && s[i] == '}') {
        i++;
      } else {
        _fail('unclosed {');
      }
      row.addAll(inner.drain());
      _groupRow = row;
      _groupFrom = startedAt;
      _groupEnd = row.length;
      return;
    }
    if (c == '^' || c == '_') {
      i++;
      final content = _argument(depth);
      _attachScript(row, isSup: c == '^', content: content, depth: depth);
      return;
    }
    if (c != r'\') {
      i++;
      row.add(MSym(c, cls: classOf(c)));
      return;
    }

    // A command.
    final cmd = _readCmd();
    switch (cmd) {
      case r'\frac' || r'\dfrac' || r'\tfrac':
        final n = _argument(depth);
        final d = _argument(depth);
        row.add(MFrac(num: n, den: d));
        return;
      case r'\boxed':
        // An answer the app worked out (see [MAnswer]). Reading it back as an
        // answer rather than as ordinary digits is what makes the box, and
        // the decimal/fraction toggle, survive a save and reload.
        //
        // `\boxed` ONLY. `\fbox` was here too and had to go: the tree can
        // only write one of them back, so opening and saving an imported
        // equation silently rewrote the student's `\fbox{a+b}` into
        // `\boxed{a+b}` — the exact "never silently reshaped" rule this
        // parser exists to keep. Unrecognised, it goes to the LaTeX view with
        // its source intact.
        //
        // A `\boxed` a student wrote themselves IS taken as an answer, and
        // that is accepted: the box means the same thing either way, and the
        // only consequence is that a click can rewrite 0.75 as 3/4 — a
        // change of form, never of value, and reversible with a second
        // click.
        row.add(MAnswer(content: _argument(depth)));
        return;
      case r'\binom' || r'\dbinom' || r'\tbinom':
        row.add(MBinom(top: _argument(depth), bottom: _argument(depth)));
        return;
      case r'\sqrt':
        _skipSpace();
        MRow? deg;
        if (!atEnd && s[i] == '[') {
          i++;
          // `]` is an ordinary character to [parseRow] — it would run straight
          // past the degree and off the end of the equation — so the degree is
          // cut out by hand and parsed on its own.
          // Counting the brackets on the way matters: a root inside a
          // root's index carries a `]` of its own, and stopping at the first
          // one rebuilt somebody's equation as a different one, silently.
          final close = _closingBracket(i);
          if (close < 0) {
            _fail('unclosed [');
            return;
          }
          final sub = _Parser(s.substring(i, close));
          deg = sub.parseRow(depth: depth + 1);
          // Whatever the index could not read, this equation cannot read
          // either. Saying so opens the block in the LaTeX view with every
          // character intact, instead of quietly dropping the awkward part.
          if (sub.unknown != null) {
            _fail(sub.unknown!);
            return;
          }
          if (!sub.atEnd) {
            _fail(sub.rest);
            return;
          }
          i = close + 1;
        }
        row.add(MSqrt(radicand: _argument(depth), degree: deg));
        return;
      case r'\text' || r'\textrm' || r'\textbf' || r'\textit' || r'\mbox':
        row.add(MText(_rawBraced()));
        return;
      case r'\left':
        final left = _readDelimToken();
        if (left == null) {
          _fail(r'\left');
          return;
        }
        final body = parseRow(depth: depth + 1);
        if (_peekCmd() != r'\right') {
          _fail(r'\right');
          return;
        }
        _readCmd();
        final right = _readDelimToken();
        if (right == null) {
          _fail(r'\right');
          return;
        }
        row.add(MDelim(left: left, right: right, body: body));
        return;
      case r'\begin':
        final env = _rawBraced();
        if (!_matrixEnvs.contains(env)) {
          _fail('\\begin{$env}');
          return;
        }
        row.add(_matrix(env, depth));
        return;
      case r'\end':
        _fail(r'\end');
        return;
      default:
        if (_accents.contains(cmd)) {
          row.add(MAccent(cmd: cmd, base: _argument(depth)));
          return;
        }
        if (_fontWrappers.contains(cmd)) {
          final arg = _rawBraced();
          // **A multi-argument call comes back as one node**, so its empty
          // boxes survive a save and a reopen. Only the names that REQUIRE
          // more than one argument, and only when a bracket follows: a
          // hand-written `\mathrm{gcd}` on its own is still a symbol,
          // and `\sin \left(x \right)` is untouched because `sin` is not on
          // the list.
          if (cmd == r'\mathrm' &&
              kCallFunctions.containsKey(arg) &&
              _peekCmd() == r'\left') {
            final call = _tryCall(arg, depth);
            if (call != null) {
              row.add(call);
              return;
            }
          }
          row.add(MSym('$cmd{$arg}',
              cls: cmd == r'\operatorname' ? MClass.func : MClass.letter));
          return;
        }
        if (cmd == r'\not') {
          // `\not` negates whatever follows and the pair is ONE symbol to the
          // inventory (`\not\subset` is ⊄). Splitting them would re-serialise
          // to something that still draws but no longer matches the table.
          final next = _peekCmd();
          if (next.length > 1 && _knownSymbols.contains('$cmd$next')) {
            i += next.length;
            row.add(MSym('$cmd$next', cls: classOf('$cmd$next')));
            return;
          }
        }
        if (_knownSymbols.contains(cmd)) {
          row.add(MSym(cmd, cls: classOf(cmd)));
          return;
        }
        _fail(cmd);
    }
  }

  /// `\left( a,b \right)` after a call's name, split on top-level commas.
  ///
  /// Returns null and rewinds when it is not that after all, so a name on the
  /// list followed by something else still parses as it always did.
  MCall? _tryCall(String name, int depth) {
    final save = i;
    _readCmd(); // \left
    final open = _readDelimToken();
    if (open != '(') {
      i = save;
      return null;
    }
    // `;` first: `max(2,5;3)` is two values with a decimal comma. Then `,`,
    // which is how every call without a decimal comma is written.
    final from = i;
    var args = <MRow>[];
    for (final sep in const [';', ',']) {
      i = from;
      args = <MRow>[];
      while (true) {
        args.add(parseRow(depth: depth + 1, stopAt: sep));
        if (!atEnd && s[i] == sep) {
          i++;
          continue;
        }
        break;
      }
      if (args.length == (kCallFunctions[name] ?? -1)) break;
    }
    if (_peekCmd() != r'\right') {
      i = save;
      return null;
    }
    _readCmd();
    final close = _readDelimToken();
    if (close != ')') {
      i = save;
      return null;
    }
    // **As many boxes as the function takes, and no more.**
    //
    // A comma typed inside the first box of a `gcd(  ,  )` grew a third box
    // on reopen — one the template never promised, that nothing can remove,
    // and that either changes the answer (gcd, lcm, max and min reduce over
    // all of them) or is silently ignored (nCr, nPr). [kCallFunctions] is the
    // one place the palette, the reader and the calculator agree on how many
    // there are, so a shape that disagrees with it is not this call at all:
    // it rewinds and reads as the plain symbols it looks like.
    if (args.length != (kCallFunctions[name] ?? -1)) {
      i = save;
      return null;
    }
    return MCall(name: name, args: args);
  }

  MNode _matrix(String env, int depth) {
    final rows = <List<MRow>>[];
    var current = <MRow>[];
    while (true) {
      if (unknown != null) break;
      final cell = parseRow(depth: depth + 1);
      current.add(cell);
      _skipSpace();
      if (atEnd) {
        _fail('\\end{$env}');
        break;
      }
      if (s[i] == '&') {
        i++;
        continue;
      }
      final cmd = _peekCmd();
      if (cmd == r'\\') {
        i += 2;
        rows.add(current);
        current = <MRow>[];
        continue;
      }
      if (cmd == r'\end') {
        _readCmd();
        final got = _rawBraced();
        if (got != env) _fail('\\end{$got}');
        rows.add(current);
        break;
      }
      _fail('\\end{$env}');
      break;
    }
    if (rows.isEmpty) rows.add([MRow()]);
    // A trailing `\\` leaves an empty final row; the student didn't ask for it.
    if (rows.length > 1 &&
        rows.last.length == 1 &&
        rows.last.first.isEmpty) {
      rows.removeLast();
    }
    return MMatrix(env: env, cells: rows);
  }

  /// Where the most recent `{…}` group landed in the row it joined, so a
  /// script that follows can take the whole of it as its base. Only trusted
  /// while the group is still the LAST thing in that row.
  ///
  /// The marker is scoped to the row it was made in (#76): a group in one
  /// fraction slot or matrix cell must not make a script in the next one
  /// swallow what happens to sit at the same offsets.
  MRow? _groupRow;
  int _groupFrom = -1;
  int _groupEnd = -1;

  void _attachScript(MRow row,
      {required bool isSup, required MRow content, required int depth}) {
    MScript target;
    if (row.children.isNotEmpty && row.children.last is MScript) {
      final last = row.children.last as MScript;
      final free = isSup ? last.sup == null : last.sub == null;
      if (free) {
        target = last;
      } else {
        target = MScript(base: MRow([row.removeAt(row.length - 1)]));
        row.add(target);
      }
    } else {
      final base = MRow();
      // A group that is still the last thing in the row IS the base, all of
      // it — see the note on `{` in [_parseOne].
      //
      // `<=` and not `<`, because an EMPTY group is a base too: `{}^{\circ}`
      // is how a degree sign is written, and reading it as a superscript on
      // the digit before it split the number in half — `30.00°` came back as
      // `30.0` followed by `0°`, which no longer reads as a number, so the
      // figures the student chose were lost on the next keystroke.
      if (identical(_groupRow, row) &&
          _groupEnd == row.length &&
          _groupFrom >= 0 &&
          _groupFrom <= row.length) {
        while (row.length > _groupFrom) {
          base.insert(0, row.removeAt(row.length - 1));
        }
      } else if (row.children.isNotEmpty) {
        base.add(row.removeAt(row.length - 1));
      }
      target = MScript(base: base);
      row.add(target);
    }
    final slot = isSup ? target.ensureSup() : target.ensureSub();
    slot.addAll(content.drain());
    _foldDegree(row, target);
  }

  /// `{}^{\circ}` is the degree sign, and the palette writes it as ONE atom.
  /// Read back as an empty-based superscript it became a second spelling of
  /// the same symbol, and the two had to be kept in step everywhere they were
  /// recognised — which they were not: the figures a student chose for an
  /// angle answer were remembered in one spelling and lost in the other. One
  /// degree sign, as [mathItemsById] intends.
  void _foldDegree(MRow row, MScript s) {
    if (s.sub != null || s.base.children.isNotEmpty) return;
    final sup = s.sup;
    if (sup == null || sup.children.length != 1) return;
    final only = sup.children.first;
    if (only is! MSym || only.tex != r'\circ') return;
    final at = row.children.indexOf(s);
    if (at < 0) return;
    row.removeAt(at);
    row.insert(at, MSym(r'{}^{\circ}'));
  }
}

bool _isAlpha(int c) =>
    (c >= 65 && c <= 90) || (c >= 97 && c <= 122);
