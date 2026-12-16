import 'package:flutter/material.dart';

import '../theme/onote_theme.dart';
import 'code_languages.dart';

/// Dependency-free syntax highlighter (CODE-1). A single-pass tokenizer that
/// classifies comments, strings, numbers, keywords and types across a set of
/// common languages. Deliberately small and self-contained — no external
/// grammar package — so it always compiles and stays fast for note-sized
/// snippets. Swappable for re_highlight later without touching call sites.
///
/// What differs between languages is data, not code: each language's
/// [_LangCfg] says how it writes comments, which quotes open a string and how
/// they escape, whether keywords care about case, and which extra characters
/// a name may hold. A new language is mostly its word lists.
List<TextSpan> highlightCode(String src, String language, bool dark) {
  // Through the registry, so an imported ```c++ or ```javascript fence gets
  // the same colours a pick from the menu would.
  final cfg = _langs[languageFor(language).id] ?? _defaultCfg;
  final p = _Painter(dark);
  if (cfg.markup) {
    _markup(p, src);
  } else if (cfg.asm) {
    _asm(p, src);
  } else {
    _code(p, src, cfg);
  }
  return p.finish();
}

/// The five colours, and the spans they are painted into. Shared by the
/// code and markup passes so a `<script>` inside HTML continues the same run
/// of spans rather than starting a second list.
class _Painter {
  _Painter(bool dark)
      : kw = TextStyle(color: dark ? OnoteColors.ink300 : OnoteColors.ink600),
        type = TextStyle(
            color: dark ? const Color(0xFFA78BFA) : const Color(0xFF6A4BC0)),
        // **Strings are warm, comments are green** — the arrangement every
        // editor anybody has used shares, and the reason it is worth matching
        // is that the two are the tokens you scan for. Openote had strings
        // green and comments grey, so a comment read as "dimmed code" rather
        // than as prose. Moving comments to green alone would have put them in
        // the same hue as strings and made them LESS distinct, not more; the
        // pair only works as a pair.
        str = TextStyle(
            color: dark ? const Color(0xFFCE9178) : const Color(0xFFA31515)),
        num = TextStyle(
            color: dark ? OnoteColors.brass400 : OnoteColors.brass700),
        // Not VS Code's exact greens: #6A9955 on this darker code surface
        // measures 4.55:1, which passes AA by two hundredths and leaves
        // nothing for a display that is not the one it was checked on. These
        // are the same hue, moved until they had some room — 5.4:1 dark, 5.6:1
        // light, against the code block's own background rather than the
        // page's.
        com = TextStyle(
            color: dark ? const Color(0xFF74A860) : const Color(0xFF156915),
            fontStyle: FontStyle.italic);

  final TextStyle kw, type, str, num, com;

  final List<TextSpan> _spans = [];
  final StringBuffer _buf = StringBuffer();
  TextStyle? _cur;

  void _flush() {
    if (_buf.isNotEmpty) {
      _spans.add(TextSpan(text: _buf.toString(), style: _cur));
      _buf.clear();
    }
  }

  void emit(String s, TextStyle? style) {
    if (s.isEmpty) return;
    if (style != _cur) {
      _flush();
      _cur = style;
    }
    _buf.write(s);
  }

  List<TextSpan> finish() {
    _flush();
    return _spans;
  }
}

// ── Code ──────────────────────────────────────────────────────────────────

void _code(_Painter p, String src, _LangCfg cfg) {
  final n = src.length;
  var i = 0;
  while (i < n) {
    final c = src.codeUnitAt(i);

    // Preprocessor line: #include, #define, #pragma, #region. The directive
    // reads as the keyword it is, and an #include's <header> as a string —
    // without this the first line of every C and C++ snippet is grey.
    if (cfg.preproc &&
        c == 0x23 &&
        _lineBlankBefore(src, i) &&
        _blockAt(src, i, cfg) == null) {
      var j = i + 1;
      while (j < n && _isIdChar(src.codeUnitAt(j))) {
        j++;
      }
      final directive = src.substring(i + 1, j);
      p.emit(src.substring(i, j), p.kw);
      i = j;
      if (directive == 'include') {
        var k = i;
        while (k < n && (src.codeUnitAt(k) == 0x20 || src.codeUnitAt(k) == 0x09)) {
          k++;
        }
        final close = k < n && src.codeUnitAt(k) == 0x3C ? src.indexOf('>', k) : -1;
        if (close > 0 && close < _toEol(src, k)) {
          p.emit(src.substring(i, k), null);
          p.emit(src.substring(k, close + 1), p.str);
          i = close + 1;
        }
      }
      continue;
    }
    // A line opening with [Attribute] — C#'s [Serializable], [TestMethod].
    if (cfg.attributes && c == 0x5B && _lineBlankBefore(src, i)) {
      final close = src.lastIndexOf(']', _toEol(src, i));
      if (close > i) {
        p.emit(src.substring(i, close + 1), p.type);
        i = close + 1;
        continue;
      }
    }
    // Block comments before line comments, for the languages whose block
    // opener starts with their line marker (Lua's `--[[`).
    final block = _blockAt(src, i, cfg);
    if (block != null) {
      final j = _blockEnd(src, i, block);
      p.emit(src.substring(i, j), p.com);
      i = j;
      continue;
    }
    if (_lineCommentAt(src, i, cfg)) {
      final j = _toEol(src, i);
      p.emit(src.substring(i, j), p.com);
      i = j;
      continue;
    }
    final op = _opKeywordAt(src, i, cfg);
    if (op > 0) {
      p.emit(src.substring(i, i + op), p.kw);
      i += op;
      continue;
    }
    if (cfg.css) {
      final j = _cssToken(p, src, i, cfg);
      if (j > i) {
        i = j;
        continue;
      }
    }
    if (cfg.backtickDirectives &&
        c == 0x60 &&
        i + 1 < n &&
        _isIdStart(src.codeUnitAt(i + 1))) {
      final j = _nameEnd(src, i + 1, cfg);
      p.emit(src.substring(i, j), p.kw);
      i = j;
      continue;
    }
    if (cfg.sizedNumbers && c == 0x27) {
      final j = _sizedTail(src, i);
      if (j > i) {
        p.emit(src.substring(i, j), p.num);
        i = j;
        continue;
      }
    }
    // MATLAB's transpose: `A'`, `x(1)'`, `B.'`.
    if (cfg.transposeQuote && c == 0x27 && i > 0 && _endsOperand(src.codeUnitAt(i - 1))) {
      p.emit("'", null);
      i++;
      continue;
    }
    // String, by this language's own quotes.
    if (cfg.quotes.contains(src[i])) {
      final j = _stringEnd(src, i, cfg);
      if (j > i) {
        p.emit(src.substring(i, j), p.str);
        i = j;
      } else {
        // A quote that opens nothing here: Rust's lifetime tick.
        p.emit(src[i], null);
        i++;
      }
      continue;
    }
    // Number
    if (_isDigit(c)) {
      var j = i;
      while (j < n && _isNumChar(src.codeUnitAt(j))) {
        j++;
      }
      if (cfg.sizedNumbers) j = _sizedTail(src, j);
      // A unit belongs to its number: `12px`, `1.5rem`, `50%`.
      if (cfg.css) {
        while (j < n && (_isLetter(src.codeUnitAt(j)) || src.codeUnitAt(j) == 0x25)) {
          j++;
        }
      }
      p.emit(src.substring(i, j), p.num);
      i = j;
      continue;
    }
    // Identifier / keyword
    if (_isIdStart(c)) {
      final j = _nameEnd(src, i, cfg);
      final word = src.substring(i, j);
      final key = cfg.caseInsensitive ? word.toLowerCase() : word;
      // `std::`, `Solver::run` — whatever is being scoped INTO is a type,
      // which is how C++ reads without a symbol table.
      final TextStyle? style;
      if (cfg.keywords.contains(key)) {
        style = p.kw;
      } else if (cfg.types.contains(key) ||
          (cfg.scopeOp && src.startsWith('::', j)) ||
          (cfg.llBuiltins && _isLlBuiltin(word))) {
        style = p.type;
      } else if (cfg.capitalisedTypes &&
          (_isUpper(word.codeUnitAt(0)) || word.codeUnitAt(0) == 0x5F)) {
        style = p.type;
      } else if (cfg.capsConstants && _isAllCaps(word)) {
        // A built-in constant reads as the literal it stands for — `TRUE`,
        // `PI`, `ZERO_VECTOR` are values, like `1` and `0.5`.
        style = p.num;
      } else if (cfg.css) {
        style = _cssWord(src, i, j) ? p.kw : null;
      } else {
        style = null;
      }
      p.emit(word, style);
      i = j;
      continue;
    }
    p.emit(src[i], null);
    i++;
  }
}

/// The end of the name starting at [i]: letters, digits, `_`, `$`, and the
/// language's own extras (`-` in CSS, `'` in Haskell).
int _nameEnd(String s, int i, _LangCfg cfg) {
  var j = i;
  while (j < s.length &&
      (_isIdChar(s.codeUnitAt(j)) ||
          (cfg.idChars.isNotEmpty && cfg.idChars.contains(s[j])))) {
    j++;
  }
  return j;
}

/// Does a line comment start at [i]? A marker made of letters (`REM`) only
/// counts as a whole word, so `REMAINDER` is not a comment.
bool _lineCommentAt(String s, int i, _LangCfg cfg) {
  for (final m in cfg.lineComments) {
    if (!_startsAt(s, i, m, cfg.caseInsensitive)) continue;
    if (_isLetter(m.codeUnitAt(0))) {
      if (i > 0 && _isIdChar(s.codeUnitAt(i - 1))) continue;
      final after = i + m.length;
      if (after < s.length && _isIdChar(s.codeUnitAt(after))) continue;
    }
    return true;
  }
  return false;
}

/// After a Verilog size: `'hFF`, `'sb1010`, `'0`. Returns the end, or [i]
/// when no base follows the tick.
int _sizedTail(String s, int i) {
  final n = s.length;
  if (i >= n || s.codeUnitAt(i) != 0x27) return i;
  var j = i + 1;
  if (j < n && (s[j] == 's' || s[j] == 'S')) j++;
  if (j < n && 'bBoOdDhH'.contains(s[j])) {
    j++;
  } else if (j < n && '01xXzZ'.contains(s[j]) && j == i + 1) {
    return j + 1; // '0, '1, 'x, 'z
  } else {
    return i;
  }
  final start = j;
  while (j < n && (_isIdChar(s.codeUnitAt(j)) || s.codeUnitAt(j) == 0x3F)) {
    j++;
  }
  return j > start ? j : i;
}

/// Can a value end with this character, so a `'` after it transposes?
bool _endsOperand(int c) =>
    _isIdChar(c) ||
    c == 0x29 || // )
    c == 0x5D || // ]
    c == 0x7D || // }
    c == 0x2E || // .
    c == 0x27; // '

/// The length of the symbol keyword at [i], or 0.
int _opKeywordAt(String s, int i, _LangCfg cfg) {
  for (final o in cfg.opKeywords) {
    if (s.startsWith(o, i)) return o.length;
  }
  return 0;
}

_Block? _blockAt(String s, int i, _LangCfg cfg) {
  for (final b in cfg.blockComments) {
    if (!s.startsWith(b.open, i)) continue;
    if (b.ownLine && !_aloneOnLine(s, i, b.open.length)) continue;
    return b;
  }
  return null;
}

/// Is the [len] characters at [i] all there is on its line, spaces apart?
bool _aloneOnLine(String s, int i, int len) {
  if (!_lineBlankBefore(s, i)) return false;
  final eol = _toEol(s, i);
  return s.substring(i + len, eol).trim().isEmpty;
}

/// Where the block comment opening at [i] ends: after its closer, or at the
/// end of the source if it never closes (it is still being typed).
int _blockEnd(String s, int i, _Block b) {
  var from = i + b.open.length;
  if (b.nested) {
    var depth = 1;
    while (from < s.length) {
      if (s.startsWith(b.close, from)) {
        depth--;
        from += b.close.length;
        if (depth == 0) return from;
      } else if (s.startsWith(b.open, from)) {
        depth++;
        from += b.open.length;
      } else {
        from++;
      }
    }
    return s.length;
  }
  while (true) {
    final e = s.indexOf(b.close, from);
    if (e < 0) return s.length;
    if (!b.ownLine || _aloneOnLine(s, e, b.close.length)) {
      return e + b.close.length;
    }
    from = e + 1;
  }
}

/// Where the string opening at [i] ends, or [i] itself when the quote opens
/// no string here.
int _stringEnd(String s, int i, _LangCfg cfg) {
  final n = s.length;
  final q = s.codeUnitAt(i);
  // A character literal only: one character or one escape, then the quote.
  if (cfg.charQuote && q == 0x27) {
    var j = i + 1;
    if (j < n && s.codeUnitAt(j) == 0x5C) {
      j += 2;
      // \u{1F600}, \x41: up to the closing quote, on this line.
      while (j < n && j - i < 12) {
        final cj = s.codeUnitAt(j);
        if (cj == 0x27 || cj == 0x0A) break;
        j++;
      }
    } else if (j < n && s.codeUnitAt(j) != 0x0A && s.codeUnitAt(j) != 0x27) {
      j += _isHighSurrogate(s.codeUnitAt(j)) ? 2 : 1;
    }
    return j < n && s.codeUnitAt(j) == 0x27 ? j + 1 : i;
  }
  // """docstring""" — runs over lines, to the matching three.
  if (cfg.tripleQuotes &&
      i + 2 < n &&
      s.codeUnitAt(i + 1) == q &&
      s.codeUnitAt(i + 2) == q) {
    var j = i + 3;
    while (j < n) {
      final cj = s.codeUnitAt(j);
      if (cj == 0x5C) {
        j += 2;
        continue;
      }
      if (cj == q &&
          j + 2 < n &&
          s.codeUnitAt(j + 1) == q &&
          s.codeUnitAt(j + 2) == q) {
        return j + 3;
      }
      j++;
    }
    return n;
  }
  final multiline = cfg.multiline.contains(s[i]);
  var j = i + 1;
  while (j < n) {
    final cj = s.codeUnitAt(j);
    if (cfg.escape == _Escape.backslash && cj == 0x5C) {
      j += 2;
      continue;
    }
    if (cj == q) {
      // VB and SQL write a quote inside a string as two.
      if (cfg.escape == _Escape.doubled && j + 1 < n && s.codeUnitAt(j + 1) == q) {
        j += 2;
        continue;
      }
      return j + 1;
    }
    if (cj == 0x0A && !multiline) return j; // unterminated: stops at the line
    j++;
  }
  return n;
}

// ── Assembly ──────────────────────────────────────────────────────────────

/// One mode for every instruction set a course uses (x86, MIPS, ARM, Little
/// Man Computer, the AQA and Cambridge sets), so no list of instructions is
/// needed: the first word of a line is the instruction. A word before it is
/// a label: `loop:`, or LMC's bare `loop LDA count`.
void _asm(_Painter p, String src) {
  var start = 0;
  while (true) {
    final nl = src.indexOf('\n', start);
    _asmLine(p, src.substring(start, nl < 0 ? src.length : nl));
    if (nl < 0) break;
    p.emit('\n', null);
    start = nl + 1;
  }
}

void _asmLine(_Painter p, String s) {
  final n = s.length;
  var i = 0;
  var operands = false; // past the instruction
  while (i < n) {
    final c = s.codeUnitAt(i);
    if (_isSpace(c)) {
      p.emit(s[i], null);
      i++;
      continue;
    }
    // `;` (NASM, LMC, AQA), `//` (ARM), and `#` (MIPS) unless it is an
    // immediate (`#5`, `#-1`, `#0x10`, `#'a'`).
    final hashImmediate = c == 0x23 &&
        i + 1 < n &&
        (_isDigit(s.codeUnitAt(i + 1)) ||
            s.codeUnitAt(i + 1) == 0x2D ||
            s.codeUnitAt(i + 1) == 0x2B ||
            s.codeUnitAt(i + 1) == 0x27);
    if (c == 0x3B || s.startsWith('//', i) || (c == 0x23 && !hashImmediate)) {
      p.emit(s.substring(i), p.com);
      return;
    }
    if (hashImmediate) {
      var j = i + 2;
      if (s.codeUnitAt(i + 1) == 0x27) {
        final close = s.indexOf("'", i + 2);
        j = close < 0 ? n : close + 1;
      } else {
        while (j < n && (_isIdChar(s.codeUnitAt(j)) || s.codeUnitAt(j) == 0x2E)) {
          j++;
        }
      }
      p.emit(s.substring(i, j), p.num);
      i = j;
      continue;
    }
    if (c == 0x22 || c == 0x27) {
      var j = i + 1;
      while (j < n && s.codeUnitAt(j) != c) {
        j += s.codeUnitAt(j) == 0x5C ? 2 : 1;
      }
      j = j < n ? j + 1 : n;
      p.emit(s.substring(i, j), p.str);
      i = j;
      operands = true;
      continue;
    }
    // `$5` and `0x1F`, `10h`, `0b101` are numbers; `$t0` and `%rax` are
    // registers.
    if (_isDigit(c) || (c == 0x24 && i + 1 < n && _isDigit(s.codeUnitAt(i + 1)))) {
      var j = i + 1;
      while (j < n && (_isIdChar(s.codeUnitAt(j)) || s.codeUnitAt(j) == 0x2E)) {
        j++;
      }
      p.emit(s.substring(i, j), p.num);
      i = j;
      continue;
    }
    if ((c == 0x24 || c == 0x25) && i + 1 < n && _isLetter(s.codeUnitAt(i + 1))) {
      var j = i + 1;
      while (j < n && _isIdChar(s.codeUnitAt(j))) {
        j++;
      }
      p.emit(s.substring(i, j), p.type);
      i = j;
      continue;
    }
    if (_isIdStart(c) || c == 0x2E) {
      var j = i + 1;
      while (j < n && (_isIdChar(s.codeUnitAt(j)) || s.codeUnitAt(j) == 0x2E)) {
        j++;
      }
      final word = s.substring(i, j);
      final lower = word.toLowerCase();
      final TextStyle? style;
      if (j < n && s.codeUnitAt(j) == 0x3A) {
        style = p.type; // label:
      } else if (!operands) {
        // A label when an instruction follows it. A word that spells an
        // instruction itself (LMC's `loop`) is a label only when the line
        // still has its operand after that, so `BRA loop` stays a branch.
        final next = _nextWord(s, j).toLowerCase();
        if (_asmInstructions.contains(next) &&
            (!_asmInstructions.contains(lower) ||
                _asmNoOperand.contains(next) ||
                _hasMoreAfterWord(s, j))) {
          style = p.type; // LMC's label before its instruction
        } else {
          style = p.kw;
          operands = true;
        }
      } else {
        style = _isAsmRegister(lower) ? p.type : null;
      }
      p.emit(word, style);
      i = j;
      continue;
    }
    p.emit(s[i], null);
    i++;
  }
}

String _nextWord(String s, int i) {
  var a = i;
  while (a < s.length && (s.codeUnitAt(a) == 0x20 || s.codeUnitAt(a) == 0x09)) {
    a++;
  }
  var b = a;
  while (b < s.length && (_isIdChar(s.codeUnitAt(b)) || s.codeUnitAt(b) == 0x2E)) {
    b++;
  }
  return s.substring(a, b);
}

/// Is there more than one word after [i] on this line, comments aside?
bool _hasMoreAfterWord(String s, int i) {
  var a = i;
  while (a < s.length && (s.codeUnitAt(a) == 0x20 || s.codeUnitAt(a) == 0x09)) {
    a++;
  }
  while (a < s.length && (_isIdChar(s.codeUnitAt(a)) || s.codeUnitAt(a) == 0x2E)) {
    a++;
  }
  final rest = s.substring(a).trimLeft();
  return rest.isNotEmpty && !rest.startsWith(';') && !rest.startsWith('//') &&
      !rest.startsWith('#');
}

/// Instructions that take nothing after them.
const _asmNoOperand = {'inp', 'out', 'hlt', 'halt', 'ret', 'syscall', 'nop', 'end'};

/// Only to tell a bare label from the instruction after it, so it need not
/// be complete: the instructions a label is most often written before.
const _asmInstructions = {
  // Little Man Computer.
  'lda', 'sta', 'add', 'sub', 'inp', 'out', 'hlt', 'brz', 'brp', 'bra', 'dat',
  // AQA and Cambridge, and ARM.
  'ldr', 'str', 'mov', 'cmp', 'b', 'beq', 'bne', 'bgt', 'blt', 'bl', 'bx',
  'and', 'orr', 'eor', 'mvn', 'lsl', 'lsr', 'halt', 'ldm', 'ldd', 'ldi',
  'ldx', 'jmp', 'jpe', 'jpn', 'end',
  // x86.
  'push', 'pop', 'call', 'ret', 'je', 'jne', 'jz', 'jnz', 'jg', 'jl', 'inc',
  'dec', 'int', 'syscall', 'lea', 'xor', 'or', 'nop', 'mul', 'div', 'loop',
  // MIPS.
  'li', 'la', 'lw', 'sw', 'addi', 'addu', 'jr', 'jal', 'j', 'move',
  // Data.
  'db', 'dw', 'dd', 'dq', 'resb', 'resw', 'resd', 'equ', 'times',
};

const _asmRegisters = {
  'eax', 'ebx', 'ecx', 'edx', 'esi', 'edi', 'esp', 'ebp', 'rax', 'rbx',
  'rcx', 'rdx', 'rsi', 'rdi', 'rsp', 'rbp', 'rip', 'ax', 'bx', 'cx', 'dx',
  'si', 'di', 'sp', 'bp', 'al', 'ah', 'bl', 'bh', 'cl', 'ch', 'dl', 'dh',
  'lr', 'pc', 'fp', 'xzr', 'wzr', 'acc', 'cs', 'ds', 'ss', 'es',
};

final _asmNumberedRegister = RegExp(r'^[rxwv]\d{1,2}[dwb]?$');

bool _isAsmRegister(String w) =>
    _asmRegisters.contains(w) || _asmNumberedRegister.hasMatch(w);

// ── CSS ───────────────────────────────────────────────────────────────────

/// `@media`, `!important`, `#id` and `.class` selectors, and `#fff`. Returns
/// where the token ends, or [i] when there is none here.
int _cssToken(_Painter p, String s, int i, _LangCfg cfg) {
  final n = s.length;
  final c = s.codeUnitAt(i);
  if (c == 0x40 && i + 1 < n && _isIdStart(s.codeUnitAt(i + 1))) {
    final j = _nameEnd(s, i + 1, cfg);
    p.emit(s.substring(i, j), p.kw);
    return j;
  }
  if (c == 0x21 && _startsAt(s, i, '!important', true)) {
    p.emit(s.substring(i, i + 10), p.kw);
    return i + 10;
  }
  if ((c == 0x23 || c == 0x2E) && i + 1 < n) {
    final next = s.codeUnitAt(i + 1);
    if (!_isIdStart(next) && !_isDigit(next) && next != 0x2D) return i;
    final j = _nameEnd(s, i + 1, cfg);
    if (_selectorAhead(s, i)) {
      p.emit(s.substring(i, j), p.type);
      return j;
    }
    if (c == 0x23) {
      // A colour: #fff, #1e40af.
      p.emit(s.substring(i, j), p.num);
      return j;
    }
  }
  return i;
}

/// A bare word in CSS: a property name before its `:`, or an element in a
/// selector (`body`, `h1`), but not a value (`red`, `bold`) nor the
/// `hover` of `a:hover`.
bool _cssWord(String s, int start, int end) {
  if (start > 0 && s.codeUnitAt(start - 1) == 0x3A) return false;
  if (_selectorAhead(s, start)) return true;
  var k = end;
  while (k < s.length && (s.codeUnitAt(k) == 0x20 || s.codeUnitAt(k) == 0x09)) {
    k++;
  }
  return k < s.length && s.codeUnitAt(k) == 0x3A;
}

/// Is [i] inside a selector — does a `{` come before the next `;` or `}`?
bool _selectorAhead(String s, int i) {
  for (var k = i; k < s.length; k++) {
    final c = s.codeUnitAt(k);
    if (c == 0x7B) return true;
    if (c == 0x3B || c == 0x7D) return false;
  }
  return false;
}

// ── Markup ────────────────────────────────────────────────────────────────

/// HTML: tag names as keywords, attribute names as types, their values as
/// strings, `<!-- -->` as comments, and the text between tags left plain, so
/// an apostrophe in a paragraph is not the start of a string. A `<script>`
/// or `<style>` body is coloured as the JavaScript or CSS it is.
void _markup(_Painter p, String s) {
  final n = s.length;
  var i = 0;
  while (i < n) {
    if (s.startsWith('<!--', i)) {
      final e = s.indexOf('-->', i + 4);
      final j = e < 0 ? n : e + 3;
      p.emit(s.substring(i, j), p.com);
      i = j;
      continue;
    }
    final c = s.codeUnitAt(i);
    if (c == 0x3C && i + 1 < n) {
      final c1 = s.codeUnitAt(i + 1);
      // <!DOCTYPE html>, <?xml … ?>
      if (c1 == 0x21 || c1 == 0x3F) {
        final e = s.indexOf('>', i);
        final j = e < 0 ? n : e + 1;
        p.emit(s.substring(i, j), p.kw);
        i = j;
        continue;
      }
      final closing = c1 == 0x2F;
      final at = closing ? i + 2 : i + 1;
      if (at < n && _isLetter(s.codeUnitAt(at))) {
        var j = at;
        while (j < n && _isTagChar(s.codeUnitAt(j))) {
          j++;
        }
        final name = s.substring(at, j).toLowerCase();
        p.emit(s.substring(i, at), null);
        p.emit(s.substring(at, j), p.kw);
        i = j;
        var ended = false, selfClosed = false;
        while (i < n) {
          final a = s.codeUnitAt(i);
          if (a == 0x3E) {
            p.emit('>', null);
            i++;
            ended = true;
            break;
          }
          if (a == 0x2F && i + 1 < n && s.codeUnitAt(i + 1) == 0x3E) {
            p.emit('/>', null);
            i += 2;
            ended = selfClosed = true;
            break;
          }
          // A tag that never closed: the next one starts here.
          if (a == 0x3C) break;
          if (a == 0x22 || a == 0x27) {
            final e = s.indexOf(String.fromCharCode(a), i + 1);
            final k = e < 0 ? n : e + 1;
            p.emit(s.substring(i, k), p.str);
            i = k;
            continue;
          }
          if (a == 0x3D) {
            p.emit('=', null);
            i++;
            // An unquoted value: <input type=text>
            var k = i;
            while (k < n && !_endsUnquoted(s.codeUnitAt(k))) {
              k++;
            }
            if (k > i) {
              p.emit(s.substring(i, k), p.str);
              i = k;
            }
            continue;
          }
          if (_isSpace(a)) {
            p.emit(s[i], null);
            i++;
            continue;
          }
          var k = i;
          while (k < n && !_endsAttrName(s.codeUnitAt(k))) {
            k++;
          }
          if (k == i) k++;
          p.emit(s.substring(i, k), p.type);
          i = k;
        }
        if (ended && !closing && !selfClosed &&
            (name == 'script' || name == 'style')) {
          final end = s.toLowerCase().indexOf('</$name', i);
          final stop = end < 0 ? n : end;
          if (stop > i) {
            _code(p, s.substring(i, stop), _langs[name == 'script' ? 'js' : 'css']!);
          }
          i = stop;
        }
        continue;
      }
    }
    // &amp; &nbsp; &#8212;
    if (c == 0x26) {
      var j = i + 1;
      while (j < n && j - i < 32 && (_isIdChar(s.codeUnitAt(j)) || s.codeUnitAt(j) == 0x23)) {
        j++;
      }
      if (j > i + 1 && j < n && s.codeUnitAt(j) == 0x3B) {
        p.emit(s.substring(i, j + 1), p.type);
        i = j + 1;
        continue;
      }
    }
    p.emit(s[i], null);
    i++;
  }
}

bool _isTagChar(int c) =>
    _isLetter(c) || _isDigit(c) || c == 0x2D || c == 0x3A || c == 0x5F || c == 0x2E;
bool _endsUnquoted(int c) => _isSpace(c) || c == 0x3E || c == 0x3C;
bool _endsAttrName(int c) =>
    _isSpace(c) || c == 0x3D || c == 0x3E || c == 0x2F || c == 0x22 || c == 0x27 || c == 0x3C;

// ── Characters ────────────────────────────────────────────────────────────

int _toEol(String s, int i) {
  var j = i;
  while (j < s.length && s.codeUnitAt(j) != 0x0A) {
    j++;
  }
  return j;
}

/// Is [i] the first non-blank character on its line? A `#` or `[` only starts
/// a directive or an attribute there — `a[0]` and `x #= 1` are not.
bool _lineBlankBefore(String s, int i) {
  for (var j = i - 1; j >= 0; j--) {
    final c = s.codeUnitAt(j);
    if (c == 0x0A) return true;
    if (c != 0x20 && c != 0x09) return false;
  }
  return true;
}

bool _startsAt(String s, int i, String m, bool ignoreCase) {
  if (!ignoreCase) return s.startsWith(m, i);
  if (i + m.length > s.length) return false;
  return s.substring(i, i + m.length).toLowerCase() == m.toLowerCase();
}

/// LSL's built-in functions are `ll` and a capital: `llSay`, `llOwnerSay`,
/// `llList2String`. A rule rather than the list, which runs to several
/// hundred names and grows with every Second Life release.
bool _isLlBuiltin(String w) =>
    w.length > 2 &&
    w.startsWith('ll') &&
    w.codeUnitAt(2) >= 0x41 &&
    w.codeUnitAt(2) <= 0x5A;

/// `TRUE`, `PI`, `NULL_KEY`, `PERMISSION_TAKE_CONTROLS`: two characters at
/// least, a capital first and no lower case. A lone `A` is a variable.
bool _isAllCaps(String w) {
  if (w.length < 2) return false;
  final first = w.codeUnitAt(0);
  if (first < 0x41 || first > 0x5A) return false;
  for (var k = 1; k < w.length; k++) {
    final c = w.codeUnitAt(k);
    if (c >= 0x61 && c <= 0x7A) return false;
  }
  return true;
}

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;
bool _isNumChar(int c) =>
    _isDigit(c) ||
    c == 0x2E ||
    c == 0x78 ||
    c == 0x58 ||
    (c >= 0x61 && c <= 0x66) ||
    (c >= 0x41 && c <= 0x46) ||
    c == 0x5F;
bool _isUpper(int c) => c >= 0x41 && c <= 0x5A;
bool _isLetter(int c) => _isUpper(c) || (c >= 0x61 && c <= 0x7A);
bool _isSpace(int c) => c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D;
bool _isHighSurrogate(int c) => c >= 0xD800 && c <= 0xDBFF;
bool _isIdStart(int c) => _isLetter(c) || c == 0x5F || c == 0x24;
bool _isIdChar(int c) => _isIdStart(c) || _isDigit(c);

// ── Languages ─────────────────────────────────────────────────────────────

/// How a language escapes its quote inside a string.
enum _Escape {
  /// `"a \" b"`: C, Python, JavaScript and most others.
  backslash,

  /// `'it''s'`: SQL and VB.NET write the quote twice.
  doubled,
}

/// A block comment's two ends.
class _Block {
  const _Block(this.open, this.close,
      {this.ownLine = false, this.nested = false});
  final String open;
  final String close;

  /// Haskell's `{- -}` and Racket's `#| |#` nest: an inner opener needs its
  /// own closer.
  final bool nested;

  /// MATLAB's `%{` and `%}` count only alone on their line; anywhere else
  /// they are an ordinary `%` comment.
  final bool ownLine;
}

const List<_Block> _cBlock = [_Block('/*', '*/')];

/// What the tokenizer needs to know about one language.
class _LangCfg {
  const _LangCfg(
    this.keywords, {
    this.types = const {},
    this.lineComments = const ['//'],
    this.blockComments = _cBlock,
    this.quotes = '"\'`',
    this.escape = _Escape.backslash,
    this.tripleQuotes = false,
    this.charQuote = false,
    this.caseInsensitive = false,
    this.idChars = '',
    this.preproc = false,
    this.scopeOp = false,
    this.attributes = false,
    this.markup = false,
    this.css = false,
    this.llBuiltins = false,
    this.capsConstants = false,
    this.opKeywords = const [],
    this.transposeQuote = false,
    this.asm = false,
    this.capitalisedTypes = false,
    this.sizedNumbers = false,
    this.backtickDirectives = false,
  });
  final Set<String> keywords;
  final Set<String> types;

  /// Markers that comment out the rest of the line: `//`, `#`, `--`. One
  /// made of letters (`REM`) counts only as a whole word.
  final List<String> lineComments;
  final List<_Block> blockComments;

  /// The characters that open a string: `"`, `'` and `` ` `` unless the
  /// language says otherwise (Visual Basic's `'` starts a comment). Only a
  /// backtick string runs over line breaks (a JavaScript template); any
  /// other stops at the end of its line, so one typed quote does not colour
  /// the rest of the cell.
  final String quotes;
  String get multiline => '`';
  final _Escape escape;

  /// `"""` and `'''` open a string that runs to the matching three:
  /// Python's docstrings, Dart's multi-line strings.
  final bool tripleQuotes;

  /// `'` opens only a one-character literal (`'a'`, `'\n'`), so Rust's
  /// `&'a str` is a lifetime, not a string to the end of the line.
  final bool charQuote;

  /// Keywords and types match in any case. Both sets are then written in
  /// lower case.
  final bool caseInsensitive;

  /// Characters a name may continue with besides letters, digits, `_` and
  /// `$`: `-` in CSS (`font-size`).
  final String idChars;

  /// `#include`, `#define`, `#region` at the start of a line.
  final bool preproc;

  /// `Name::` scopes into a type.
  final bool scopeOp;

  /// `[Attribute]` on its own line.
  final bool attributes;

  /// Tags and attributes rather than code: HTML.
  final bool markup;

  /// Property names, selectors, `@rules` and units: CSS.
  final bool css;

  /// LSL: `llSay` and the rest of `ll` + capital are built-in functions,
  /// coloured as types.
  final bool llBuiltins;

  /// LSL: an ALL_CAPS word is a built-in constant, coloured as a number.
  final bool capsConstants;

  /// Symbols that read as keywords: pseudocode's assignment arrow `←`, R's
  /// `<-` and pipes.
  final List<String> opKeywords;

  /// MATLAB: `'` straight after a name or a closing bracket is the
  /// transpose (`A'`), not the start of a string.
  final bool transposeQuote;

  /// Assembly, read a line at a time: label, instruction, operands.
  final bool asm;

  /// A word that starts with a capital or `_` is a type: Haskell's types
  /// and constructors, Prolog's variables.
  final bool capitalisedTypes;

  /// Verilog's sized numbers: `8'hFF`, `4'b1010`, `'0`.
  final bool sizedNumbers;

  /// Verilog's `` `define `` and `` `include ``.
  final bool backtickDirectives;
}

const _defaultCfg = _LangCfg({});

const _cKeywords = {
  'if', 'else', 'for', 'while', 'do', 'switch', 'case', 'default', 'break',
  'continue', 'return', 'goto', 'sizeof', 'typedef', 'struct', 'union', 'enum',
  'const', 'static', 'extern', 'void', 'inline', 'volatile', 'register'
};
const _cTypes = {
  'int', 'char', 'float', 'double', 'long', 'short', 'unsigned', 'signed',
  'bool', 'size_t', 'uint8_t', 'uint32_t', 'int64_t'
};

final Map<String, _LangCfg> _langs = {
  'dart': const _LangCfg({
    'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch',
    'class', 'const', 'continue', 'covariant', 'default', 'deferred', 'do',
    'dynamic', 'else', 'enum', 'export', 'extends', 'extension', 'external',
    'factory', 'false', 'final', 'finally', 'for', 'Function', 'get', 'hide',
    'if', 'implements', 'import', 'in', 'is', 'late', 'library', 'mixin', 'new',
    'null', 'on', 'operator', 'part', 'required', 'rethrow', 'return', 'sealed',
    'set', 'show', 'static', 'super', 'switch', 'sync', 'this', 'throw', 'true',
    'try', 'typedef', 'var', 'void', 'while', 'with', 'yield'
  }, types: {
    'int', 'double', 'num', 'bool', 'String', 'List', 'Map', 'Set', 'Object',
    'Widget', 'Future', 'Stream', 'void'
  }, tripleQuotes: true),
  'python': const _LangCfg({
    'and', 'as', 'assert', 'async', 'await', 'break', 'class', 'continue',
    'def', 'del', 'elif', 'else', 'except', 'False', 'finally', 'for', 'from',
    'global', 'if', 'import', 'in', 'is', 'lambda', 'None', 'nonlocal', 'not',
    'or', 'pass', 'raise', 'return', 'True', 'try', 'while', 'with', 'yield',
    'self', 'match', 'case'
  }, lineComments: ['#'], blockComments: [], tripleQuotes: true),
  'js': const _LangCfg({
    'async', 'await', 'break', 'case', 'catch', 'class', 'const', 'continue',
    'debugger', 'default', 'delete', 'do', 'else', 'export', 'extends', 'false',
    'finally', 'for', 'function', 'if', 'import', 'in', 'instanceof', 'let',
    'new', 'null', 'of', 'return', 'super', 'switch', 'this', 'throw', 'true',
    'try', 'typeof', 'var', 'void', 'while', 'with', 'yield'
  }),
  'ts': const _LangCfg({
    'abstract', 'any', 'as', 'async', 'await', 'boolean', 'break', 'case',
    'catch', 'class', 'const', 'continue', 'declare', 'default', 'else', 'enum',
    'export', 'extends', 'false', 'finally', 'for', 'function', 'if',
    'implements', 'import', 'in', 'interface', 'let', 'new', 'null', 'number',
    'private', 'protected', 'public', 'readonly', 'return', 'string', 'super',
    'switch', 'this', 'throw', 'true', 'try', 'type', 'typeof', 'var', 'void',
    'while', 'yield'
  }, types: {
    'string', 'number', 'boolean', 'any', 'void', 'unknown', 'never', 'Array'
  }),
  'rust': const _LangCfg({
    'as', 'async', 'await', 'break', 'const', 'continue', 'crate', 'dyn',
    'else', 'enum', 'extern', 'false', 'fn', 'for', 'if', 'impl', 'in', 'let',
    'loop', 'match', 'mod', 'move', 'mut', 'pub', 'ref', 'return', 'self',
    'Self', 'static', 'struct', 'super', 'trait', 'true', 'type', 'unsafe',
    'use', 'where', 'while'
  }, types: {
    'i8', 'i16', 'i32', 'i64', 'u8', 'u16', 'u32', 'u64', 'usize', 'isize',
    'f32', 'f64', 'bool', 'char', 'str', 'String', 'Vec', 'Option', 'Result'
  }, charQuote: true),
  'c': const _LangCfg(_cKeywords, types: _cTypes, preproc: true),
  // C++ over C: the tokens a student's snippet actually opens with —
  // `#include <iostream>`, `std::`, `nullptr`, `using namespace std`.
  'cpp': const _LangCfg({
    ..._cKeywords, 'class', 'public', 'private', 'protected', 'virtual',
    'namespace', 'using', 'template', 'typename', 'new', 'delete', 'this',
    'try', 'catch', 'throw', 'nullptr', 'true', 'false', 'auto', 'constexpr',
    'override', 'final', 'operator', 'friend', 'explicit', 'mutable',
    'noexcept', 'static_cast', 'dynamic_cast', 'const_cast', 'reinterpret_cast',
    'nullptr_t', 'concept', 'requires', 'co_await', 'co_return', 'co_yield'
  }, types: {
    ..._cTypes, 'string', 'vector', 'map', 'set', 'auto', 'std', 'wstring',
    'ostream', 'istream', 'pair', 'unique_ptr', 'shared_ptr', 'size_type'
  }, preproc: true, scopeOp: true),
  // C#: `var`, `async`, `string`, `namespace`, and attributes such as
  // `[Serializable]`, which the tokenizer colours by position.
  'csharp': const _LangCfg({
    'abstract', 'as', 'async', 'await', 'base', 'break', 'case', 'catch',
    'checked', 'class', 'const', 'continue', 'default', 'delegate', 'do',
    'else', 'enum', 'event', 'explicit', 'extern', 'false', 'finally', 'fixed',
    'for', 'foreach', 'get', 'goto', 'if', 'implicit', 'in', 'init',
    'interface', 'internal', 'is', 'lock', 'namespace', 'new', 'null',
    'operator', 'out', 'override', 'params', 'partial', 'private', 'protected',
    'public', 'readonly', 'record', 'ref', 'return', 'sealed', 'set', 'sizeof',
    'stackalloc', 'static', 'struct', 'switch', 'this', 'throw', 'true', 'try',
    'typeof', 'unchecked', 'unsafe', 'using', 'var', 'virtual', 'void',
    'volatile', 'where', 'while', 'yield'
  }, types: {
    'bool', 'byte', 'char', 'decimal', 'double', 'float', 'int', 'long',
    'object', 'sbyte', 'short', 'string', 'uint', 'ulong', 'ushort',
    'Console', 'String', 'Task', 'List', 'Dictionary', 'IEnumerable', 'Array',
    'DateTime', 'Exception'
  }, preproc: true, attributes: true),
  'php': const _LangCfg({
    'abstract', 'and', 'array', 'as', 'break', 'callable', 'case', 'catch',
    'class', 'clone', 'const', 'continue', 'declare', 'default', 'do', 'echo',
    'else', 'elseif', 'empty', 'enum', 'extends', 'final', 'finally', 'fn',
    'for', 'foreach', 'function', 'global', 'if', 'implements', 'include',
    'instanceof', 'interface', 'isset', 'list', 'match', 'namespace', 'new',
    'or', 'print', 'private', 'protected', 'public', 'readonly', 'require',
    'return', 'static', 'switch', 'throw', 'trait', 'try', 'unset', 'use',
    'var', 'while', 'yield', 'true', 'false', 'null'
  }, types: {
    'int', 'float', 'string', 'bool', 'array', 'object', 'mixed', 'void',
    'self', 'static'
  }, lineComments: ['//', '#'], scopeOp: true),
  'java': const _LangCfg({
    'abstract', 'assert', 'boolean', 'break', 'byte', 'case', 'catch', 'char',
    'class', 'const', 'continue', 'default', 'do', 'double', 'else', 'enum',
    'extends', 'final', 'finally', 'float', 'for', 'if', 'implements', 'import',
    'instanceof', 'int', 'interface', 'long', 'native', 'new', 'package',
    'private', 'protected', 'public', 'return', 'short', 'static', 'super',
    'switch', 'synchronized', 'this', 'throw', 'throws', 'try', 'void',
    'volatile', 'while', 'true', 'false', 'null', 'var'
  }, types: {'String', 'Integer', 'List', 'Map', 'Object', 'boolean', 'int'}),
  'kotlin': const _LangCfg({
    'as', 'break', 'class', 'continue', 'do', 'else', 'false', 'for', 'fun',
    'if', 'in', 'interface', 'is', 'null', 'object', 'package', 'return',
    'super', 'this', 'throw', 'true', 'try', 'typealias', 'val', 'var', 'when',
    'while', 'by', 'catch', 'constructor', 'data', 'finally', 'import',
    'override', 'private', 'public', 'internal', 'sealed', 'suspend', 'lateinit',
    'companion', 'init'
  }, types: {'Int', 'String', 'Boolean', 'List', 'Map', 'Double', 'Unit'}),
  'go': const _LangCfg({
    'break', 'case', 'chan', 'const', 'continue', 'default', 'defer', 'else',
    'fallthrough', 'for', 'func', 'go', 'goto', 'if', 'import', 'interface',
    'map', 'package', 'range', 'return', 'select', 'struct', 'switch', 'type',
    'var', 'nil', 'true', 'false'
  }, types: {'int', 'string', 'bool', 'byte', 'rune', 'float64', 'error'}),
  // SQL does not care about case — `select`, `Select` and `SELECT` are one
  // word — so the list is written once, in lower case, and matched in any.
  // A quote inside a string is written twice: 'it''s'.
  'sql': const _LangCfg({
    'select', 'from', 'where', 'insert', 'into', 'values', 'update', 'set',
    'delete', 'create', 'table', 'drop', 'alter', 'add', 'column', 'join',
    'left', 'right', 'inner', 'outer', 'full', 'cross', 'on', 'using', 'group',
    'by', 'order', 'having', 'limit', 'offset', 'as', 'and', 'or', 'not',
    'null', 'is', 'in', 'like', 'between', 'exists', 'primary', 'key',
    'foreign', 'references', 'index', 'unique', 'check', 'constraint',
    'default', 'distinct', 'all', 'union', 'intersect', 'except', 'case',
    'when', 'then', 'else', 'end', 'asc', 'desc', 'view', 'trigger', 'begin',
    'commit', 'rollback', 'transaction', 'with', 'if', 'replace',
    'autoincrement', 'true', 'false', 'count', 'sum', 'avg', 'min', 'max'
  }, types: {
    'int', 'integer', 'smallint', 'bigint', 'real', 'float', 'double',
    'decimal', 'numeric', 'text', 'char', 'varchar', 'boolean', 'date',
    'time', 'datetime', 'timestamp', 'blob'
  }, lineComments: ['--'], escape: _Escape.doubled, caseInsensitive: true),
  'bash': const _LangCfg({
    'if', 'then', 'else', 'elif', 'fi', 'for', 'while', 'do', 'done', 'case',
    'esac', 'function', 'in', 'return', 'echo', 'export', 'local', 'read',
    'cd', 'exit'
  }, lineComments: ['#'], blockComments: []),
  'yaml': const _LangCfg({'true', 'false', 'null', 'yes', 'no'},
      lineComments: ['#'], blockComments: []),
  'json': const _LangCfg({'true', 'false', 'null'},
      lineComments: [], blockComments: []),
  // LSL (#114). Events (`state_entry`, `touch_start`) are reserved names, so
  // they colour with the keywords; built-in functions and constants follow
  // the two rules above rather than lists.
  'lsl': const _LangCfg({
    'default', 'state', 'jump', 'return', 'if', 'else', 'for', 'do', 'while',
    'print',
    // Events.
    'state_entry', 'state_exit', 'touch_start', 'touch', 'touch_end',
    'collision_start', 'collision', 'collision_end', 'land_collision_start',
    'land_collision', 'land_collision_end', 'timer', 'listen', 'sensor',
    'no_sensor', 'control', 'at_target', 'not_at_target', 'at_rot_target',
    'not_at_rot_target', 'money', 'email', 'run_time_permissions', 'changed',
    'attach', 'dataserver', 'moving_start', 'moving_end', 'object_rez',
    'remote_data', 'http_response', 'http_request', 'link_message', 'on_rez',
    'path_update', 'transaction_result', 'experience_permissions',
    'experience_permissions_denied', 'linkset_data', 'game_control',
    'on_damage', 'final_damage', 'on_death'
  }, types: {
    'integer', 'float', 'string', 'key', 'vector', 'rotation', 'quaternion',
    'list'
  }, llBuiltins: true, capsConstants: true),
  // Visual Basic (.NET): `'` and REM start a comment, a quote inside a
  // string is written twice, and nothing cares about case.
  'vb': const _LangCfg({
    'addhandler', 'addressof', 'alias', 'and', 'andalso', 'as', 'byref',
    'byval', 'call', 'case', 'catch', 'cbool', 'cbyte', 'cchar', 'cdate',
    'cdbl', 'cdec', 'cint', 'class', 'clng', 'cobj', 'const', 'continue',
    'csng', 'cstr', 'ctype', 'declare', 'default', 'delegate', 'dim',
    'directcast', 'do', 'each', 'else', 'elseif', 'end', 'endif', 'enum',
    'erase', 'error', 'event', 'exit', 'false', 'finally', 'for', 'friend',
    'function', 'get', 'gettype', 'global', 'goto', 'handles', 'if',
    'implements', 'imports', 'in', 'inherits', 'interface', 'is', 'isnot',
    'let', 'lib', 'like', 'loop', 'me', 'mod', 'module', 'mustinherit',
    'mustoverride', 'mybase', 'myclass', 'namespace', 'narrowing', 'new',
    'next', 'not', 'nothing', 'notinheritable', 'notoverridable', 'of', 'on',
    'operator', 'option', 'optional', 'or', 'orelse', 'overloads',
    'overridable', 'overrides', 'paramarray', 'partial', 'private',
    'property', 'protected', 'public', 'raiseevent', 'readonly', 'redim',
    'removehandler', 'resume', 'return', 'select', 'set', 'shadows',
    'shared', 'static', 'step', 'stop', 'structure', 'sub', 'synclock',
    'then', 'throw', 'to', 'true', 'try', 'trycast', 'typeof', 'until',
    'using', 'when', 'while', 'widening', 'with', 'withevents', 'writeonly',
    'xor'
  }, types: {
    'boolean', 'byte', 'char', 'date', 'decimal', 'double', 'integer', 'long',
    'object', 'sbyte', 'short', 'single', 'string', 'uinteger', 'ulong',
    'ushort'
  },
      lineComments: ["'", 'rem'],
      blockComments: [],
      quotes: '"',
      escape: _Escape.doubled,
      caseInsensitive: true,
      preproc: true),
  // Exam-board pseudocode: NESA (HSC), Cambridge, OCR, AQA and AP. Its words
  // are keywords only in capitals, so a step written in plain English stays
  // plain; the closing words (`endif`, `endwhile`) count in lower case too,
  // because OCR writes them that way and English never does.
  'pseudocode': const _LangCfg({
    'BEGIN', 'END', 'IF', 'THEN', 'ELSE', 'ELSEIF', 'ENDIF', 'CASEWHERE',
    'CASE', 'OF', 'OTHERWISE', 'ENDCASE', 'SWITCH', 'ENDSWITCH', 'WHILE',
    'ENDWHILE', 'REPEAT', 'UNTIL', 'TIMES', 'FOR', 'EACH', 'IN', 'TO', 'STEP',
    'NEXT', 'ENDFOR', 'DO', 'LOOP', 'RETURN', 'RETURNS', 'DECLARE',
    'CONSTANT', 'INPUT', 'OUTPUT', 'DISPLAY', 'PRINT', 'READ', 'WRITE',
    'PROCEDURE', 'ENDPROCEDURE', 'FUNCTION', 'ENDFUNCTION', 'CALL', 'BYREF',
    'BYVAL', 'AND', 'OR', 'NOT', 'MOD', 'DIV', 'TRUE', 'FALSE', 'OPENFILE',
    'READFILE', 'WRITEFILE', 'CLOSEFILE', 'CLASS', 'ENDCLASS', 'NEW',
    // OCR and AQA write the closing words in lower case.
    'endif', 'elseif', 'endwhile', 'endfor', 'endswitch', 'endcase',
    'endprocedure', 'endfunction', 'endclass', 'casewhere', 'endsub'
  }, types: {
    'INTEGER', 'REAL', 'STRING', 'CHAR', 'BOOLEAN', 'ARRAY', 'DATE', 'RECORD'
  },
      blockComments: [],
      quotes: '"\'',
      opKeywords: ['←', '<-']),
  'asm': const _LangCfg({}, asm: true),
  // MATLAB and Octave. `%` comments, `%{ %}` blocks on their own lines, and
  // `'` is a string or a transpose depending on what comes before it.
  'matlab': const _LangCfg({
    'break', 'case', 'catch', 'classdef', 'continue', 'else', 'elseif', 'end',
    'for', 'function', 'global', 'if', 'otherwise', 'parfor', 'persistent',
    'return', 'spmd', 'switch', 'try', 'while', 'true', 'false', 'methods',
    'properties', 'events', 'enumeration'
  },
      lineComments: ['%'],
      blockComments: [_Block('%{', '%}', ownLine: true)],
      quotes: '"\'',
      escape: _Escape.doubled,
      transposeQuote: true),
  // R. A dot is part of a name (`data.frame`, `is.na`), and the arrows and
  // pipes read as keywords.
  'r': const _LangCfg({
    'function', 'if', 'else', 'for', 'while', 'repeat', 'in', 'next', 'break',
    'return', 'TRUE', 'FALSE', 'NULL', 'NA', 'NA_integer_', 'NA_real_',
    'NA_character_', 'Inf', 'NaN', 'library', 'require', 'T', 'F'
  },
      lineComments: ['#'],
      blockComments: [],
      quotes: '"\'',
      idChars: '.',
      opKeywords: ['<<-', '<-', '->>', '->', '|>', '%>%', '%in%']),
  // VHDL: `--` comments, no case, and `'` is a bit (`'0'`) or an attribute
  // (`clk'event`), never a string.
  'vhdl': const _LangCfg({
    'abs', 'access', 'after', 'alias', 'all', 'and', 'architecture', 'array',
    'assert', 'attribute', 'begin', 'block', 'body', 'buffer', 'bus', 'case',
    'component', 'configuration', 'constant', 'downto', 'else', 'elsif',
    'end', 'entity', 'exit', 'file', 'for', 'function', 'generate', 'generic',
    'if', 'impure', 'in', 'inout', 'is', 'label', 'library', 'loop', 'map',
    'mod', 'nand', 'new', 'next', 'nor', 'not', 'null', 'of', 'on', 'open',
    'or', 'others', 'out', 'package', 'port', 'procedure', 'process', 'pure',
    'range', 'record', 'rem', 'report', 'return', 'rol', 'ror', 'select',
    'severity', 'signal', 'shared', 'sla', 'sll', 'sra', 'srl', 'subtype',
    'then', 'to', 'type', 'until', 'use', 'variable', 'wait', 'when', 'while',
    'with', 'xnor', 'xor', 'true', 'false'
  }, types: {
    'std_logic', 'std_logic_vector', 'std_ulogic', 'std_ulogic_vector', 'bit',
    'bit_vector', 'boolean', 'integer', 'natural', 'positive', 'real', 'time',
    'string', 'character', 'unsigned', 'signed', 'ieee', 'std_logic_1164',
    'numeric_std', 'rising_edge', 'falling_edge'
  },
      lineComments: ['--'],
      quotes: '"\'',
      escape: _Escape.doubled,
      charQuote: true,
      caseInsensitive: true),
  // Verilog and SystemVerilog: C's comments, `` `define ``, and sized
  // numbers (`8'hFF`).
  'verilog': const _LangCfg({
    'always', 'always_comb', 'always_ff', 'always_latch', 'and', 'assign',
    'automatic', 'begin', 'case', 'casex', 'casez', 'default', 'defparam',
    'disable', 'else', 'end', 'endcase', 'endfunction', 'endgenerate',
    'endmodule', 'endtask', 'for', 'forever', 'function', 'generate',
    'genvar', 'if', 'initial', 'inout', 'input', 'localparam', 'module',
    'nand', 'negedge', 'nor', 'not', 'or', 'output', 'parameter', 'posedge',
    'repeat', 'signed', 'task', 'unsigned', 'while', 'xnor', 'xor'
  }, types: {
    'wire', 'reg', 'logic', 'integer', 'real', 'time', 'bit', 'byte', 'int',
    'tri', 'supply0', 'supply1', r'$display', r'$monitor', r'$finish',
    r'$stop', r'$time', r'$dumpfile', r'$dumpvars', r'$random', r'$write',
    r'$readmemh', r'$readmemb', r'$strobe'
  },
      quotes: '"',
      sizedNumbers: true,
      backtickDirectives: true),
  // Haskell: `--` and nesting `{- -}` comments, `'` inside names (`foldl'`),
  // and a capital starts a type or constructor.
  'haskell': const _LangCfg({
    'module', 'import', 'qualified', 'as', 'hiding', 'where', 'let', 'in',
    'case', 'of', 'data', 'type', 'newtype', 'class', 'instance', 'deriving',
    'do', 'if', 'then', 'else', 'infix', 'infixl', 'infixr', 'forall'
  },
      lineComments: ['--'],
      blockComments: [_Block('{-', '-}', nested: true)],
      quotes: '"\'',
      charQuote: true,
      idChars: "'",
      capitalisedTypes: true),
  // Prolog: `%` comments, and a capital or `_` starts a variable.
  'prolog': const _LangCfg({
    'is', 'not', 'true', 'false', 'fail', 'module', 'use_module', 'dynamic',
    'discontiguous', 'initialization'
  },
      lineComments: ['%'],
      quotes: '"\'',
      capitalisedTypes: true,
      opKeywords: [':-', '-->', '?-', '\\+', '->', '=..']),
  // Racket and Scheme: `;` and nesting `#| |#` comments, `'` quotes a datum
  // rather than a string, and names hold `-?!*<>=/` (`list->vector`).
  'racket': const _LangCfg({
    'define', 'define-values', 'define-syntax', 'define-struct', 'lambda',
    'let', 'let*', 'letrec', 'let-values', 'if', 'cond', 'else', 'case',
    'and', 'or', 'when', 'unless', 'begin', 'set!', 'quote', 'quasiquote',
    'unquote', 'require', 'provide', 'struct', 'match', 'for', 'for/list',
    'for/fold', 'do', 'delay', 'force', 'module', 'check-expect'
  },
      lineComments: [';'],
      blockComments: [_Block('#|', '|#', nested: true)],
      quotes: '"',
      idChars: '-?!*<>=/+:',
      preproc: true,
      opKeywords: ['#true', '#false', '#t', '#f']),
  'html': const _LangCfg({}, markup: true),
  'css': const _LangCfg({}, idChars: '-', css: true),
  'text': _defaultCfg,
};
