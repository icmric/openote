import 'package:flutter/material.dart';

import '../theme/onote_theme.dart';
import 'code_languages.dart';

/// Dependency-free syntax highlighter (CODE-1). A single-pass tokenizer that
/// classifies comments, strings, numbers, keywords and types across a set of
/// common languages. Deliberately small and self-contained — no external
/// grammar package — so it always compiles and stays fast for note-sized
/// snippets. Swappable for re_highlight later without touching call sites.
List<TextSpan> highlightCode(String src, String language, bool dark) {
  // Through the registry, so an imported ```c++ or ```javascript fence gets
  // the same colours a pick from the menu would.
  final cfg = _langs[languageFor(language).id] ?? _defaultCfg;

  final kwStyle = TextStyle(color: dark ? OnoteColors.ink300 : OnoteColors.ink600);
  final typeStyle =
      TextStyle(color: dark ? const Color(0xFFA78BFA) : const Color(0xFF6A4BC0));
  // **Strings are warm, comments are green** — the arrangement every editor
  // anybody has used shares, and the reason it is worth matching is that the
  // two are the tokens you scan for. Openote had strings green and comments
  // grey, so a comment read as "dimmed code" rather than as prose. Moving
  // comments to green alone would have put them in the same hue as strings
  // and made them LESS distinct, not more; the pair only works as a pair.
  final strStyle =
      TextStyle(color: dark ? const Color(0xFFCE9178) : const Color(0xFFA31515));
  final numStyle =
      TextStyle(color: dark ? OnoteColors.brass400 : OnoteColors.brass700);
  // Not VS Code's exact greens: #6A9955 on this darker code surface measures
  // 4.55:1, which passes AA by two hundredths and leaves nothing for a
  // display that is not the one it was checked on. These are the same hue,
  // moved until they had some room — 5.4:1 dark, 5.6:1 light, against the
  // code block's own background rather than the page's.
  final comStyle = TextStyle(
      color: dark ? const Color(0xFF74A860) : const Color(0xFF156915),
      fontStyle: FontStyle.italic);

  final spans = <TextSpan>[];
  final buf = StringBuffer();
  TextStyle? cur;
  void flush() {
    if (buf.isNotEmpty) {
      spans.add(TextSpan(text: buf.toString(), style: cur));
      buf.clear();
    }
  }

  void emit(String s, TextStyle? style) {
    if (style != cur) {
      flush();
      cur = style;
    }
    buf.write(s);
  }

  final n = src.length;
  var i = 0;
  while (i < n) {
    final c = src.codeUnitAt(i);

    // Preprocessor line: #include, #define, #pragma, #region. The directive
    // reads as the keyword it is, and an #include's <header> as a string —
    // without this the first line of every C and C++ snippet is grey.
    if (cfg.preproc && c == 0x23 && _lineBlankBefore(src, i)) {
      var j = i + 1;
      while (j < n && _isIdChar(src.codeUnitAt(j))) {
        j++;
      }
      final directive = src.substring(i + 1, j);
      emit(src.substring(i, j), kwStyle);
      i = j;
      if (directive == 'include') {
        var k = i;
        while (k < n && (src.codeUnitAt(k) == 0x20 || src.codeUnitAt(k) == 0x09)) {
          k++;
        }
        final close = k < n && src.codeUnitAt(k) == 0x3C ? src.indexOf('>', k) : -1;
        if (close > 0 && close < _toEol(src, k)) {
          emit(src.substring(i, k), null);
          emit(src.substring(k, close + 1), strStyle);
          i = close + 1;
        }
      }
      continue;
    }
    // A line opening with [Attribute] — C#'s [Serializable], [TestMethod].
    if (cfg.attributes && c == 0x5B && _lineBlankBefore(src, i)) {
      final close = src.lastIndexOf(']', _toEol(src, i));
      if (close > i) {
        emit(src.substring(i, close + 1), typeStyle);
        i = close + 1;
        continue;
      }
    }
    // Line comment: // or (hash langs) #
    if (cfg.cLike && c == 0x2F && i + 1 < n && src.codeUnitAt(i + 1) == 0x2F) {
      final j = _toEol(src, i);
      emit(src.substring(i, j), comStyle);
      i = j;
      continue;
    }
    if (cfg.hash && c == 0x23) {
      final j = _toEol(src, i);
      emit(src.substring(i, j), comStyle);
      i = j;
      continue;
    }
    if (cfg.dashComment &&
        c == 0x2D &&
        i + 1 < n &&
        src.codeUnitAt(i + 1) == 0x2D) {
      final j = _toEol(src, i);
      emit(src.substring(i, j), comStyle);
      i = j;
      continue;
    }
    // Block comment /* ... */
    if (cfg.cLike && c == 0x2F && i + 1 < n && src.codeUnitAt(i + 1) == 0x2A) {
      var j = i + 2;
      while (j + 1 < n &&
          !(src.codeUnitAt(j) == 0x2A && src.codeUnitAt(j + 1) == 0x2F)) {
        j++;
      }
      j = (j + 1 < n) ? j + 2 : n;
      emit(src.substring(i, j), comStyle);
      i = j;
      continue;
    }
    // String: " ' `
    if (c == 0x22 || c == 0x27 || c == 0x60) {
      var j = i + 1;
      while (j < n) {
        final cj = src.codeUnitAt(j);
        if (cj == 0x5C) {
          j += 2;
          continue;
        } // backslash escape
        if (cj == c) {
          j++;
          break;
        }
        if (cj == 0x0A && c != 0x60) break; // unterminated non-backtick
        j++;
      }
      if (j > n) j = n;
      emit(src.substring(i, j), strStyle);
      i = j;
      continue;
    }
    // Number
    if (_isDigit(c)) {
      var j = i;
      while (j < n && _isNumChar(src.codeUnitAt(j))) {
        j++;
      }
      emit(src.substring(i, j), numStyle);
      i = j;
      continue;
    }
    // Identifier / keyword
    if (_isIdStart(c)) {
      var j = i;
      while (j < n && _isIdChar(src.codeUnitAt(j))) {
        j++;
      }
      final word = src.substring(i, j);
      // `std::`, `Solver::run` — whatever is being scoped INTO is a type,
      // which is how C++ reads without a symbol table.
      final style = cfg.keywords.contains(word)
          ? kwStyle
          : cfg.types.contains(word) ||
                  (cfg.scopeOp && src.startsWith('::', j)) ||
                  (cfg.llBuiltins && _isLlBuiltin(word))
              ? typeStyle
              // A built-in constant reads as the literal it stands for —
              // `TRUE`, `PI`, `ZERO_VECTOR` are values, like `1` and `0.5`.
              : cfg.capsConstants && _isAllCaps(word)
                  ? numStyle
                  : null;
      emit(word, style);
      i = j;
      continue;
    }
    emit(src[i], null);
    i++;
  }
  flush();
  return spans;
}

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
bool _isIdStart(int c) =>
    (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A) || c == 0x5F || c == 0x24;
bool _isIdChar(int c) => _isIdStart(c) || _isDigit(c);

class _LangCfg {
  const _LangCfg(
    this.keywords, {
    this.types = const {},
    this.cLike = true,
    this.hash = false,
    this.dashComment = false,
    this.preproc = false,
    this.scopeOp = false,
    this.attributes = false,
    this.llBuiltins = false,
    this.capsConstants = false,
  });
  final Set<String> keywords;
  final Set<String> types;
  final bool cLike;
  final bool hash;
  final bool dashComment;

  /// `#include`, `#define`, `#region` at the start of a line.
  final bool preproc;

  /// `Name::` scopes into a type.
  final bool scopeOp;

  /// `[Attribute]` on its own line.
  final bool attributes;

  /// LSL: `llSay` and the rest of `ll` + capital are built-in functions,
  /// coloured as types.
  final bool llBuiltins;

  /// LSL: an ALL_CAPS word is a built-in constant, coloured as a number.
  final bool capsConstants;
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
  }),
  'python': const _LangCfg({
    'and', 'as', 'assert', 'async', 'await', 'break', 'class', 'continue',
    'def', 'del', 'elif', 'else', 'except', 'False', 'finally', 'for', 'from',
    'global', 'if', 'import', 'in', 'is', 'lambda', 'None', 'nonlocal', 'not',
    'or', 'pass', 'raise', 'return', 'True', 'try', 'while', 'with', 'yield',
    'self', 'match', 'case'
  }, cLike: false, hash: true),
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
  }),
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
  }, hash: true, scopeOp: true),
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
  'sql': const _LangCfg({
    'SELECT', 'FROM', 'WHERE', 'INSERT', 'INTO', 'VALUES', 'UPDATE', 'SET',
    'DELETE', 'CREATE', 'TABLE', 'DROP', 'ALTER', 'JOIN', 'LEFT', 'RIGHT',
    'INNER', 'OUTER', 'ON', 'GROUP', 'BY', 'ORDER', 'HAVING', 'LIMIT', 'AS',
    'AND', 'OR', 'NOT', 'NULL', 'PRIMARY', 'KEY', 'FOREIGN', 'REFERENCES',
    'INDEX', 'DISTINCT', 'COUNT', 'select', 'from', 'where', 'insert', 'update',
    'delete', 'create', 'table', 'join', 'and', 'or', 'not', 'null'
  }, cLike: false, dashComment: true, hash: false),
  'bash': const _LangCfg({
    'if', 'then', 'else', 'elif', 'fi', 'for', 'while', 'do', 'done', 'case',
    'esac', 'function', 'in', 'return', 'echo', 'export', 'local', 'read',
    'cd', 'exit'
  }, cLike: false, hash: true),
  'yaml': const _LangCfg({'true', 'false', 'null', 'yes', 'no'},
      cLike: false, hash: true),
  'json': const _LangCfg({'true', 'false', 'null'}, cLike: false),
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
  'html': const _LangCfg({}),
  'css': const _LangCfg({}),
  'text': _defaultCfg,
};
