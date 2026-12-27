/// What the words in a flowchart work out: `total = total + n`, `Input n`,
/// `n > 5?`.
///
/// It is a small language of its own, and only sums and words can be done in
/// it. Nothing outside the chart can be read or changed, so running a chart
/// somebody else made is as safe as looking at it. Words that are not in it are
/// left as words, and a question it cannot answer is left for the person.
///
/// The words it knows are in all seven languages at once: a chart written in
/// one of them runs whatever language Openote is in.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'diagram_walk.dart';
import 'flowchart.dart';
import 'models.dart';
import 'page_stats.dart' show plainTextOf;

// ── Words ────────────────────────────────────────────────────────────────

/// Between letters of any language, which `\b` is not.
const _a = r'(?<![\p{L}\p{N}_])', _z = r'(?![\p{L}\p{N}_])';

RegExp _start(String words, String cjk) => RegExp(
    '^(?:(?:$words)$_z|(?:$cjk))\\s*:?\\s*',
    unicode: true,
    caseSensitive: false);

final _inputs = _start(
    'input|read|get|enter|ask(?: for)?|eingabe|eingeben|lies|lesen|einlesen|leer|lee|'
        'entrada|pedir|introducir|introduce|lire|saisir|entrer|demander|entrée|leggi|leggere|'
        'inserisci|inserire|chiedi|input|ler|leia|pedir|digite|digitar',
    '输入|读取|讀取|輸入');
final _outputs = _start(
    'output|print|show|display|write|ausgabe|ausgeben|zeige|anzeigen|drucke|schreibe|'
        'escribir|escribe|mostrar|muestra|imprimir|imprime|salida|afficher|affiche|écrire|'
        'écris|imprimer|sortie|stampa|stampare|scrivi|mostra|visualizza|escrever|escreva|'
        'mostre|imprima|exibir|exiba|saída',
    '输出|打印|显示|輸出|顯示');
final _asks = _start(
    'is|are|does|if|ist|sind|wenn|falls|es|si|est|se|è|é', '是否|是|如果|若');

/// What says an answer, on an arrow.
const _yes = {
  'yes', 'y', 'true', 'ja', 'j', 'wahr', 'sí', 'si', 'verdadero', 'oui', 'o', //
  'vrai', 'sì', 'vero', 's', 'sim', 'verdadeiro', '是', '真', '对', '✓', '✔',
};
const _no = {
  'no', 'n', 'false', 'nein', 'falsch', 'falso', 'non', 'faux', 'não', //
  'nao', '否', '假', '不', '不是', '✗', '✘', '×',
};
const _else = {
  'else', 'otherwise', 'other', 'default', 'sonst', 'andere', 'otro', 'si no', //
  'sinon', 'autre', 'altrimenti', 'altro', 'senão', 'outro', '否则', '其他',
};

const _ands = {'and', 'und', 'y', 'et', 'e', '且', '并且', '和'};
const _ors = {'or', 'oder', 'o', 'ou', '或', '或者'};
const _nots = {'not', 'nicht', 'no', 'non', 'não', '非'};
const _trues = {'true', 'wahr', 'verdadero', 'vrai', 'vero', 'verdadeiro', '真'};
const _falses = {'false', 'falsch', 'falso', 'faux', '假'};

/// Ways of writing a sign in words, the longest first.
final _signs = [
  for (final (sign, words) in const [
    ('!=', 'is not equal to|not equal to|does not equal|ungleich|distinto de|différent de|diverso da|diferente de|不等于'),
    ('>=', 'greater than or equal to|more than or equal to|at least|größer (?:oder )?gleich|größer als oder gleich|mindestens|'
        'mayor o igual (?:que|a)|supérieur ou égal à|maggiore o uguale a|maior ou igual a|大于等于|大于或等于'),
    ('<=', 'less than or equal to|at most|kleiner (?:oder )?gleich|kleiner als oder gleich|höchstens|menor o igual (?:que|a)|'
        'inférieur ou égal à|minore o uguale a|menor ou igual a|小于等于|小于或等于'),
    ('>', 'greater than|more than|bigger than|größer als|mayor que|supérieur à|plus grand que|maggiore di|maior (?:do )?que|大于'),
    ('<', 'less than|smaller than|fewer than|kleiner als|menor que|inférieur à|plus petit que|minore di|menor (?:do )?que|小于'),
    ('==', 'equal to|equals|gleich|igual a|égal à|uguale a|等于'),
  ])
    (sign, RegExp('$_a(?:$words)$_z', unicode: true, caseSensitive: false))
];
final _signsCjk = [
  for (final (sign, words) in const [
    ('!=', '不等于'), ('>=', '大于等于|大于或等于'), ('<=', '小于等于|小于或等于'), //
    ('>', '大于'), ('<', '小于'), ('==', '等于'),
  ])
    (sign, RegExp(words))
];

/// `x is > 5`, once the words for the sign are the sign.
final _isSign = RegExp(
    '$_a(?:is|are|ist|sind|es|est|è|é|是)$_z\\s*(?=[<>=!≤≥≠])',
    unicode: true, caseSensitive: false);

/// Ways of saying `x = e` and `x = x + e`. `x` and `e` are where those are.
final _sets = [
  for (final (sign, words) in const [
    ('=', '(?:set|let|make) X (?:to|be|equal to|=) E'),
    ('=', 'set[zs]e? X (?:auf|=) E'),
    ('=', '(?:poner|pon|asignar|asigna|establecer) X (?:a|en|=) E'),
    ('=', '(?:asignar|asigna) E a X'),
    ('=', '(?:mettre|mets|fixer) X (?:à|=) E'),
    ('=', '(?:imposta|impostare|poni|porre) X (?:a|=) E'),
    ('=', '(?:definir|defina|atribuir) X (?:para|como|=) E'),
    ('=', '(?:设|将|把) ?X ?(?:设为|设置为|为|=) ?E'),
    ('+', '(?:add|addiere|sumar|suma|ajouter|ajoute|aggiungi|aggiungere|somar|some|adicionar) '
        'E (?:to|zu|a|à|ao) X'),
    ('-', '(?:subtract|take|subtrahiere|restar|resta|soustraire|retirer|retire|sottrai|sottrarre|subtrair|subtraia) '
        'E (?:from|von|a|de|da|do) X'),
    ('+', '(?:increase|erhöhe|aumentar|aumenta|augmenter|augmente|aumente) X (?:by|um|en|de|di|em) E'),
    ('-', '(?:decrease|reduce|verringere|disminuir|disminuye|diminuer|diminue|diminuisci|diminuir|diminua) '
        'X (?:by|um|en|de|di|em) E'),
    ('+', 'X ?加 ?E'),
    ('-', 'X ?减 ?E'),
  ])
    (
      sign,
      RegExp(
          '^${words.replaceFirst('X', r'(?<x>[\p{L}_][\p{L}\p{N}_ ]*?)').replaceFirst('E', '(?<e>.+)').replaceAll(' ', r'\s+').replaceAll(r'\s+?', r'\s*').replaceAll(r'_\s+]', '_ ]')}\$',
          unicode: true,
          caseSensitive: false)
    )
];

// ── Sums ─────────────────────────────────────────────────────────────────

/// Why a step could not be done. [name] is what has no value yet, or null.
@immutable
class FlowTrouble implements Exception {
  const FlowTrouble([this.name]);
  final String? name;
}

class _Unread implements Exception {
  const _Unread();
}

/// How [name] is looked up: the same however it is written.
String flowName(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

sealed class FlowSum {
  const FlowSum();
  Object value(Map<String, Object> vars);

  /// The names it needs a value for.
  Iterable<String> get names;
}

/// A number, some words, or true or false.
class FlowIs extends FlowSum {
  const FlowIs(this.of);
  final Object of;
  @override
  Object value(Map<String, Object> vars) => of;
  @override
  Iterable<String> get names => const [];
}

class FlowVar extends FlowSum {
  const FlowVar(this.name);
  final String name;
  @override
  Object value(Map<String, Object> vars) =>
      vars[flowName(name)] ?? (throw FlowTrouble(name));
  @override
  Iterable<String> get names => [name];
}

class FlowList extends FlowSum {
  const FlowList(this.of);
  final List<FlowSum> of;
  @override
  Object value(Map<String, Object> vars) =>
      List<Object>.unmodifiable([for (final e in of) e.value(vars)]);
  @override
  Iterable<String> get names => of.expand((e) => e.names);
}

/// One of a list, the first being 0.
class FlowAt extends FlowSum {
  const FlowAt(this.list, this.at);
  final FlowSum list, at;
  @override
  Object value(Map<String, Object> vars) {
    final l = list.value(vars), i = _place(at.value(vars));
    if (l is List<Object> && i < l.length) return l[i];
    if (l is String && i < l.length) return l[i];
    throw const FlowTrouble();
  }

  @override
  Iterable<String> get names => list.names.followedBy(at.names);
}

int _place(Object v) => v is double && v >= 0 && v < 1e6 && v == v.roundToDouble()
    ? v.toInt()
    : throw const FlowTrouble();

double _num(Object v) => v is double ? v : throw const FlowTrouble();
bool _bool(Object v) => v is bool ? v : throw const FlowTrouble();

/// [op] is `-` or `not`.
class FlowOne extends FlowSum {
  const FlowOne(this.op, this.of);
  final String op;
  final FlowSum of;
  @override
  Object value(Map<String, Object> vars) {
    final v = of.value(vars);
    return op == '-' ? -_num(v) : !_bool(v);
  }

  @override
  Iterable<String> get names => of.names;
}

class FlowTwo extends FlowSum {
  const FlowTwo(this.op, this.a, this.b);
  final String op;
  final FlowSum a, b;

  @override
  Object value(Map<String, Object> vars) {
    if (op == 'and') return _bool(a.value(vars)) && _bool(b.value(vars));
    if (op == 'or') return _bool(a.value(vars)) || _bool(b.value(vars));
    return apply(op, a.value(vars), b.value(vars));
  }

  static Object apply(String op, Object x, Object y) {
    switch (op) {
      case '==':
        return _same(x, y);
      case '!=':
        return !_same(x, y);
      case '<' || '>' || '<=' || '>=':
        final c = x is String && y is String
            ? x.compareTo(y)
            : _num(x).compareTo(_num(y));
        return switch (op) { '<' => c < 0, '>' => c > 0, '<=' => c <= 0, _ => c >= 0 };
      case '+' when x is String || y is String:
        final s = flowText(x) + flowText(y);
        return s.length > 10000 ? throw const FlowTrouble() : s;
    }
    final m = _num(x), n = _num(y);
    if (n == 0 && const {'/', '%', 'div'}.contains(op)) throw const FlowTrouble();
    final v = switch (op) {
      '+' => m + n,
      '-' => m - n,
      '*' => m * n,
      '/' => m / n,
      // What is left goes the way of what it is divided by, as in Python.
      '%' => m - n * (m / n).floorToDouble(),
      'div' => (m / n).floorToDouble(),
      _ => math.pow(m, n).toDouble(),
    };
    return v.isFinite ? v : throw const FlowTrouble();
  }

  static bool _same(Object x, Object y) =>
      x is List<Object> && y is List<Object> ? listEquals(x, y) : x == y;

  @override
  Iterable<String> get names => a.names.followedBy(b.names);
}

class FlowCall extends FlowSum {
  const FlowCall(this.name, this.of);
  final String name;
  final List<FlowSum> of;

  /// What can be asked for, by the names it goes by, and with how many things.
  static const known = <String, (String, int, int)>{
    'sqrt': ('sqrt', 1, 1), 'root': ('sqrt', 1, 1), 'wurzel': ('sqrt', 1, 1), //
    'raiz': ('sqrt', 1, 1), 'raíz': ('sqrt', 1, 1), 'racine': ('sqrt', 1, 1),
    'radice': ('sqrt', 1, 1), 'abs': ('abs', 1, 1), 'round': ('round', 1, 1),
    'int': ('int', 1, 1), 'floor': ('floor', 1, 1), 'ceil': ('ceil', 1, 1),
    'ceiling': ('ceil', 1, 1), 'min': ('min', 2, 99), 'max': ('max', 2, 99),
    'len': ('len', 1, 1), 'length': ('len', 1, 1), 'random': ('random', 0, 2),
    'rand': ('random', 0, 2), 'randint': ('random', 2, 2), 'str': ('str', 1, 1),
  };

  static final _dice = math.Random();

  @override
  Object value(Map<String, Object> vars) {
    final v = [for (final e in of) e.value(vars)];
    if (name == 'str') return flowText(v[0]);
    if (name == 'len') {
      return switch (v[0]) {
        final String s => s.length.toDouble(),
        final List<Object> l => l.length.toDouble(),
        _ => throw const FlowTrouble(),
      };
    }
    final n = [for (final x in v) _num(x)];
    switch (name) {
      case 'sqrt':
        return n[0] < 0 ? throw const FlowTrouble() : math.sqrt(n[0]);
      case 'abs':
        return n[0].abs();
      case 'round':
        return (n[0] + .5).floorToDouble();
      case 'int':
        return n[0].truncateToDouble();
      case 'floor':
        return n[0].floorToDouble();
      case 'ceil':
        return n[0].ceilToDouble();
      case 'min':
        return n.reduce(math.min);
      case 'max':
        return n.reduce(math.max);
      default:
        if (n.isEmpty) return _dice.nextDouble();
        final from = n.length == 1 ? 1.0 : n[0], to = n.last;
        if (from != from.roundToDouble() || to != to.roundToDouble() ||
            to < from || to - from > 1e9) {
          throw const FlowTrouble();
        }
        return from + _dice.nextInt((to - from).toInt() + 1);
    }
  }

  @override
  Iterable<String> get names => of.expand((e) => e.names);
}

/// [v] as it is shown.
String flowText(Object v) => switch (v) {
      final double d when d == d.roundToDouble() && d.abs() < 1e15 =>
        '${d.toInt()}',
      // A sum of tenths is not quite what it says, and nobody asked.
      final double d => '${double.parse(d.toStringAsPrecision(12))}',
      final List<Object> l => '[${l.map(flowText).join(', ')}]',
      _ => '$v',
    };

/// What was typed in, as a number if it is one.
Object flowTyped(String s) {
  final t = s.trim();
  return RegExp(r'^[+-]?(\d+([.,]\d+)?|[.,]\d+)$').hasMatch(t)
      ? double.parse(t.replaceFirst(',', '.'))
      : t;
}

// ── Reading ──────────────────────────────────────────────────────────────

enum _T { number, text, name, sign }

typedef _Token = (_T, String);

const _open = {'"': '"', "'": "'", '“': '”', '„': '“', '‘': '’', '«': '»', '「': '」'};

final _word = RegExp(r'[\p{L}_][\p{L}\p{N}_]*', unicode: true);
final _digits = RegExp(r'\d+(?:\.\d+)?|\.\d+');
final _sign = RegExp(r':=|<-|\+\+|--|\+=|-=|\*=|/=|==|!=|<>|<=|>=|=<|\*\*|&&|\|\||//|[-+*/%^=<>()\[\],!←≤≥≠×÷·−–⋅²³]');

const _same = {
  '<>': '!=', '≠': '!=', '≤': '<=', '≥': '>=', '=<': '<=', '×': '*', '·': '*', //
  '⋅': '*', '÷': '/', '−': '-', '–': '-', '**': '^', '&&': 'and', '||': 'or',
  '//': 'div', ':=': '←',
};

List<_Token> _tokens(String s) {
  final out = <_Token>[];
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c.trim().isEmpty) {
      i++;
      continue;
    }
    if (_open[c] case final close?) {
      final end = s.indexOf(close, i + 1);
      if (end < 0) throw const _Unread();
      out.add((_T.text, s.substring(i + 1, end)));
      i = end + 1;
      continue;
    }
    if (_digits.matchAsPrefix(s, i) case final m?) {
      i = m.end;
      // 3x is not a number, and not a name.
      if (_word.matchAsPrefix(s, i) != null) throw const _Unread();
      out.add((_T.number, m[0]!));
      continue;
    }
    if (_word.matchAsPrefix(s, i) case final m?) {
      out.add((_T.name, m[0]!));
      i = m.end;
      continue;
    }
    if (_sign.matchAsPrefix(s, i) case final m?) {
      out.add((_T.sign, _same[m[0]!] ?? m[0]!));
      i = m.end;
      continue;
    }
    throw const _Unread();
  }
  if (out.length > 400) throw const _Unread();
  return out;
}

class _Reader {
  _Reader(this.t);
  final List<_Token> t;
  int i = 0;
  int deep = 0;

  bool get done => i >= t.length;
  String? get sign => !done && t[i].$1 == _T.sign ? t[i].$2 : null;
  String? get word => !done && t[i].$1 == _T.name ? t[i].$2.toLowerCase() : null;

  bool take(String s) {
    if (sign != s) return false;
    i++;
    return true;
  }

  void need(String s) {
    if (!take(s)) throw const _Unread();
  }

  FlowSum whole() {
    final e = either();
    if (!done) throw const _Unread();
    return e;
  }

  FlowSum either() {
    if (++deep > 60) throw const _Unread();
    var a = both();
    while (sign == 'or' || _ors.contains(word)) {
      i++;
      a = FlowTwo('or', a, both());
    }
    deep--;
    return a;
  }

  FlowSum both() {
    var a = compared();
    while (sign == 'and' || _ands.contains(word)) {
      i++;
      a = FlowTwo('and', a, compared());
    }
    return a;
  }

  FlowSum compared() {
    // `not a > b` is about all of it.
    if (_isNot) {
      i++;
      if (++deep > 60) throw const _Unread();
      final e = FlowOne('not', compared());
      deep--;
      return e;
    }
    var a = added();
    FlowSum? all;
    while (const {'=', '==', '!=', '<', '>', '<=', '>='}.contains(sign)) {
      final op = t[i++].$2, b = added();
      final one = FlowTwo(op == '=' ? '==' : op, a, b);
      // 0 < x < 10
      all = all == null ? one : FlowTwo('and', all, one);
      a = b;
    }
    return all ?? a;
  }

  bool get _isNot {
    if (sign == '!') return true;
    if (!_nots.contains(word) || i + 1 >= t.length) return false;
    final (kind, s) = t[i + 1];
    return kind != _T.sign || s == '(' || s == '!';
  }

  FlowSum added() {
    var a = timesed();
    while (sign == '+' || sign == '-') {
      a = FlowTwo(t[i++].$2, a, timesed());
    }
    return a;
  }

  FlowSum timesed() {
    var a = signed();
    while (true) {
      final op = switch (sign) {
        '*' || '/' || '%' || 'div' => sign!,
        _ => switch (word) { 'mod' || 'modulo' => '%', 'div' => 'div', _ => null },
      };
      if (op == null) return a;
      i++;
      a = FlowTwo(op, a, signed());
    }
  }

  FlowSum signed() {
    if (take('-')) {
      if (++deep > 60) throw const _Unread();
      final e = FlowOne('-', signed());
      deep--;
      return e;
    }
    take('+');
    var a = single();
    if (take('²')) return FlowTwo('^', a, const FlowIs(2.0));
    if (take('³')) return FlowTwo('^', a, const FlowIs(3.0));
    if (take('^')) a = FlowTwo('^', a, signed());
    return a;
  }

  /// A name can be more than one word, up to one that joins two things.
  String name() {
    final words = <String>[];
    while (word != null && !(words.isNotEmpty && _joins(word!))) {
      words.add(t[i++].$2);
    }
    if (words.isEmpty || words.length > 4) throw const _Unread();
    return words.join(' ');
  }

  static bool _joins(String w) =>
      _ands.contains(w) || _ors.contains(w) || w == 'mod' || w == 'modulo' || w == 'div';

  FlowSum single() {
    if (done) throw const _Unread();
    final (kind, s) = t[i];
    FlowSum e;
    switch (kind) {
      case _T.number:
        i++;
        e = FlowIs(double.parse(s));
      case _T.text:
        i++;
        e = FlowIs(s);
      case _T.sign:
        if (take('(')) {
          e = either();
          need(')');
        } else if (take('[')) {
          final of = <FlowSum>[];
          while (!take(']')) {
            if (of.isNotEmpty) need(',');
            of.add(either());
          }
          e = FlowList(of);
        } else {
          throw const _Unread();
        }
      case _T.name:
        final n = name();
        final call = FlowCall.known[n.toLowerCase()];
        if (call != null && take('(')) {
          final of = <FlowSum>[];
          while (!take(')')) {
            if (of.isNotEmpty) need(',');
            of.add(either());
          }
          if (of.length < call.$2 || of.length > call.$3) throw const _Unread();
          e = FlowCall(call.$1, of);
        } else if (_trues.contains(n.toLowerCase())) {
          e = const FlowIs(true);
        } else if (_falses.contains(n.toLowerCase())) {
          e = const FlowIs(false);
        } else {
          e = FlowVar(n);
        }
    }
    while (take('[')) {
      e = FlowAt(e, either());
      need(']');
    }
    return e;
  }
}

/// What a step does.
sealed class FlowDo {
  const FlowDo();
  Iterable<String> get needs;
}

/// [name] becomes [to], or one of the list called that does, the one [at].
class FlowSet extends FlowDo {
  const FlowSet(this.name, this.to, {this.at});
  final String name;
  final FlowSum? at;
  final FlowSum to;
  @override
  Iterable<String> get needs =>
      [...to.names, if (at != null) ...[name, ...at!.names]];
}

/// The person is asked for [name].
class FlowAsk extends FlowDo {
  const FlowAsk(this.name, [this.asked]);
  final String name;

  /// What is asked, where that is said.
  final String? asked;
  @override
  Iterable<String> get needs => const [];
}

/// [of] are shown, on one line.
class FlowSay extends FlowDo {
  const FlowSay(this.of, this.words);
  final List<FlowSum> of;

  /// What to show if [of] is not about anything in the chart: just words.
  final String? words;
  @override
  Iterable<String> get needs => of.expand((e) => e.names);
}

/// Words that say no more to a computer than to do them.
class FlowNote extends FlowDo {
  const FlowNote(this.words, {this.wrong = false});
  final String words;

  /// It looks like a sum, and is not one that can be read.
  final bool wrong;
  @override
  Iterable<String> get needs => const [];
}

/// [s] cut where [at] is, but not within quotes.
List<String> _cut(String s, String at) {
  final out = <String>[];
  var from = 0;
  String? close;
  for (var i = 0; i < s.length; i++) {
    if (close != null) {
      if (s[i] == close) close = null;
    } else if (at.contains(s[i])) {
      out.add(s.substring(from, i));
      from = i + 1;
    } else if (_open[s[i]] case final c? when s.indexOf(c, i + 1) > 0) {
      close = c;
    }
  }
  return out..add(s.substring(from));
}

/// [s] with [change] made to what is not in quotes.
String _outside(String s, String Function(String) change) {
  final out = StringBuffer();
  var from = 0;
  for (var i = 0; i < s.length; i++) {
    final c = _open[s[i]];
    final end = c == null ? -1 : s.indexOf(c, i + 1);
    if (end < 0) continue;
    out
      ..write(change(s.substring(from, i)))
      ..write(s.substring(i, end + 1));
    i = end;
    from = end + 1;
  }
  return '${out..write(change(s.substring(from)))}';
}

/// `3,5` is three and a half to most of the world. Not within brackets, where
/// it is two things, and not `1,000`, which could be either.
String _points(String s) => s.contains(RegExp(r'[(\[]'))
    ? s
    : s.replaceAllMapped(RegExp(r'(?<![\d.,])(\d+),(\d+)(?![\d.,])'),
        (m) => m[2]!.length == 3 ? m[0]! : '${m[1]}.${m[2]}');

FlowSum _sum(String s) => _Reader(_tokens(_outside(s, _points))).whole();

FlowSum? _maybe(String s) {
  try {
    return _sum(s);
  } on _Unread {
    return null;
  }
}

/// The question [s] asks, or null.
FlowSum? _question(String s) {
  var t = s.trim().replaceFirst(RegExp(r'\s*[?？]+$'), '').replaceFirst(RegExp(r'^[¿]\s*'), '');
  t = _outside(t, (u) {
    for (final (sign, words) in _signsCjk) {
      u = u.replaceAll(words, ' $sign ');
    }
    for (final (sign, words) in _signs) {
      u = u.replaceAll(words, ' $sign ');
    }
    return u.replaceAll(_isSign, ' ');
  });
  final bare = t.replaceFirst(_asks, '');
  return (bare.isEmpty || bare == t ? null : _maybe(bare)) ?? _maybe(t);
}

final _call = RegExp(
    r'^(?:(?:int|float|str|num|number)\s*\(\s*)?input\s*\((.*?)\)\s*\)?$',
    caseSensitive: false);

/// What one line of a step does.
FlowDo _line(String s) {
  FlowDo set(String x, String how, String e) => FlowSet(
      x.trim(),
      how == '=' ? _sum(e) : FlowTwo(how, FlowVar(x.trim()), _sum(e)));
  try {
    for (final (how, words) in _sets) {
      if (words.firstMatch(s) case final m?) {
        final e = _maybe(m.namedGroup('e')!), x = _maybe(m.namedGroup('x')!);
        if (e != null && x is FlowVar) return set(m.namedGroup('x')!, how, m.namedGroup('e')!);
      }
    }
    if (_inputs.firstMatch(s) case final m? when m.end < s.length) {
      final r = _Reader(_tokens(s.substring(m.end).replaceFirst(RegExp(r'[.?？。]+$'), '')));
      String? asked;
      if (!r.done && r.t.first.$1 == _T.text) {
        asked = r.t[r.i++].$2;
        r.take(',');
      }
      if (r.t.every((t) => t.$1 != _T.sign || t.$2 == ',')) {
        final n = r.name();
        // Input a, b is two lines: [_does] cut it at the comma.
        if (r.done) return FlowAsk(n, asked);
      }
    }
  } on _Unread {
    // It may be something else yet.
  }
  if (_outputs.firstMatch(s) case final m? when m.end < s.length) {
    var rest = s.substring(m.end).trim();
    // print(x)
    final round = _maybe(rest);
    if (round != null) return FlowSay([round], _unquoted(rest));
    if (rest.startsWith('(') && rest.endsWith(')')) {
      rest = rest.substring(1, rest.length - 1);
    }
    final of = [for (final p in _cut(rest, ',')) _maybe(p)];
    return of.contains(null)
        ? FlowSay([FlowIs(rest)], null)
        : FlowSay([for (final e in of) e!], _unquoted(rest));
  }
  try {
    final r = _Reader(_tokens(_outside(s, _points)));
    if (_asks.hasMatch(s) && !RegExp(r'^\S+\s*[=←]').hasMatch(s)) throw const _Unread();
    final n = r.name();
    FlowSum? at;
    if (r.take('[')) {
      at = r.either();
      r.need(']');
    }
    final now = at == null ? FlowVar(n) as FlowSum : FlowAt(FlowVar(n), at);
    final how = r.sign;
    r.i++;
    switch (how) {
      case '=' || '←' || '<-':
        final eq = s.indexOf(RegExp(r'=|←|<-'));
        if (_call.firstMatch(s.substring(eq).replaceFirst(RegExp(r'^(=|←|<-)\s*'), ''))
            case final m? when at == null) {
          final asked = _maybe(m[1]!);
          return FlowAsk(n, asked is FlowIs ? flowText(asked.of) : null);
        }
        return FlowSet(n, r.whole(), at: at);
      case '+=' || '-=' || '*=' || '/=':
        return FlowSet(n, FlowTwo(how![0], now, r.whole()), at: at);
      case '++' || '--' when r.done:
        return FlowSet(n, FlowTwo(how![0], now, const FlowIs(1.0)), at: at);
    }
  } on _Unread {
    // Not a sum.
  }
  final signed = _outside(s, (t) => RegExp(r'[=←]|\+\+|--').hasMatch(t) ? '\u0000' : '')
      .contains('\u0000');
  return FlowNote(s, wrong: signed);
}

String _unquoted(String s) {
  final t = s.trim();
  return t.length > 1 && _open[t[0]] == t[t.length - 1]
      ? t.substring(1, t.length - 1)
      : t;
}

List<FlowDo> _does(String words) {
  final out = <FlowDo>[];
  for (final raw in _cut(words, ';\n')) {
    final s = raw.trim();
    if (s.isEmpty) continue;
    // Input a, b
    final m = _inputs.firstMatch(s);
    final many = m == null ? const <String>[] : s.substring(m.end)
        .split(RegExp('\\s*,\\s*|\\s+(?:${_ands.join('|')})\\s+', caseSensitive: false));
    if (many.length > 1 && many.every((w) => RegExp(r'^[\p{L}_][\p{L}\p{N}_]*$', unicode: true).hasMatch(w))) {
      out.addAll([for (final w in many) FlowAsk(w)]);
    } else {
      out.add(_line(s));
    }
  }
  return out;
}

// The same words are read over and over: before a menu opens, and each time the
// page is drawn with a diagram chosen.
final _doneBefore = <String, List<FlowDo>>{};
final _askedBefore = <String, FlowSum?>{};

T _once<T>(Map<String, T> before, String s, T Function(String) read) {
  if (before.length > 4000) before.clear();
  return before.containsKey(s) ? before[s] as T : before[s] = read(s);
}

List<FlowDo> _done(String s) => _once(_doneBefore, s, _does);
FlowSum? _asked(String s) => _once(_askedBefore, s, _question);

// ── A chart ──────────────────────────────────────────────────────────────

/// When one way out of a question is the one.
sealed class FlowWhen {
  const FlowWhen();
}

/// When the answer is yes, or when it is no.
class FlowIf extends FlowWhen {
  const FlowIf(this.yes);
  final bool yes;
}

/// When the answer compares so with [to].
class FlowCase extends FlowWhen {
  const FlowCase(this.op, this.to);
  final String op;
  final FlowSum to;
}

class FlowElse extends FlowWhen {
  const FlowElse();
}

/// A shape of a chart: what it does, and how one goes on from it.
class CodePart {
  CodePart(this.id, this.words, this.does, this.asks, this.ways, this.when);
  final String id, words;
  final List<FlowDo> does;

  /// What it asks, if it does and that can be worked out.
  final FlowSum? asks;
  final List<WayOn> ways;

  /// When each of [ways] is taken. Null when the person has to say.
  final List<FlowWhen>? when;
}

/// How far a run has got: what has a value, and what has been shown.
@immutable
class FlowState {
  const FlowState._(this.vars, this.names, this.said, this.done, this.trouble);
  static const none = FlowState._({}, {}, null, 0, null);

  /// By [flowName]. Never changed once made.
  final Map<String, Object> vars;

  /// How each of [vars] was written first.
  final Map<String, String> names;
  final FlowSaid? said;

  /// How much of the step it is at is done. Less than all when it waits.
  final int done;
  final FlowTrouble? trouble;
}

/// What was shown last, and what before it.
class FlowSaid {
  const FlowSaid(this.line, this.before);
  final String line;
  final FlowSaid? before;

  /// The last [most] lines, in order.
  static List<String> last(FlowSaid? s, int most) {
    final out = <String>[];
    for (var x = s; x != null && out.length < most; x = x.before) {
      out.add(x.line);
    }
    return out.reversed.toList();
  }
}

class FlowProgram {
  FlowProgram._(this.start, this.parts);
  final String start;

  /// Every shape that can be got to from the start.
  final Map<String, CodePart> parts;

  /// The chart in [blocks] that begins at [start]. Null when nothing in it can
  /// be worked out, so it can only be gone through.
  static FlowProgram? of(List<Block> blocks, String start) {
    final shapes = {
      for (final b in blocks) if (b.type == BlockType.shape) b.id: b
    };
    // Nearly every diagram stops here, and this is asked before a menu opens.
    if (!shapes.values.any((b) => _once(_codeBefore, '${b.content['text']}', _maybeCode.hasMatch))) {
      return null;
    }
    final all = allWaysOn(blocks);
    String said(Block b) => plainTextOf('${b.content['text'] ?? ''}').trim();
    final parts = <String, CodePart>{};
    final next = [start];
    while (next.isNotEmpty) {
      final id = next.removeLast();
      final b = shapes[id];
      if (b == null || parts.containsKey(id)) continue;
      if (parts.length >= 1000) return null;
      final ways = all[id] ?? const <WayOn>[];
      final words = _source(b);
      final question = ways.length > 1 || FlowShape.ofBlock(b) == FlowShape.decision;
      final quiet = const {FlowShape.start, FlowShape.jump}.contains(FlowShape.ofBlock(b));
      final asks = question ? _asked(words.replaceAll('\n', ' ')) : null;
      parts[id] = CodePart(
          id,
          said(b),
          question || quiet ? const [] : _done(words),
          asks,
          ways,
          asks == null ? null : _whens([for (final w in ways) _source(w.arrow)]));
      next.addAll([for (final w in ways) w.to.id]);
    }

    // What gets a value from something that itself makes sense.
    final asked = <String>{
      for (final p in parts.values) ...[
        for (final d in p.does) ...d.needs.map(flowName),
        ...?p.asks?.names.map(flowName),
      ]
    };
    var known = <String>{};
    Set<String> made(Set<String> known) => {
          for (final p in parts.values)
            for (final d in p.does)
              if (d is FlowAsk && asked.contains(flowName(d.name)) ||
                  d is FlowSet && d.needs.every((n) => known.contains(flowName(n))))
                flowName(d is FlowAsk ? d.name : (d as FlowSet).name)
        };
    // From nothing up: `mood = better mood` never gets going.
    for (var i = 0; i <= parts.length; i++) {
      final more = made(known);
      if (more.length == known.length) break;
      known = more;
    }
    bool sound(FlowSum e) => e.names.every((n) => known.contains(flowName(n)));
    final runs = known.isNotEmpty ||
        parts.values.any((p) =>
            p.when != null && sound(p.asks!) ||
            p.does.any((d) =>
                d is FlowSay && d.words != null && d.of.every(sound) &&
                // Show 3 is a sum. Show "Hello" by itself is nothing to run.
                d.of.any((e) => e is! FlowIs)));
    if (!runs) return null;

    // What is left of the words that only looked like something.
    FlowDo plain(FlowDo d) => switch (d) {
          FlowAsk(:final name) when !known.contains(flowName(name)) =>
            d.asked == null ? FlowNote(name) : d,
          FlowSay(:final words?) when !d.of.every(sound) &&
                  d.of.every((e) => e is FlowVar || e is FlowIs) &&
                  !d.of.any((e) => e is FlowVar && known.contains(flowName(e.name))) =>
            FlowSay([FlowIs(words)], null),
          _ => d,
        };
    return FlowProgram._(start, {
      for (final p in parts.values)
        p.id: CodePart(
            p.id,
            p.words,
            [for (final d in p.does) plain(d)],
            // A question about something that is not in the chart is for the
            // person.
            p.asks != null && sound(p.asks!) ? p.asks : null,
            p.ways,
            p.asks != null && sound(p.asks!) ? p.when : null)
    });
  }

  static final _codeBefore = <String, bool>{};
  static final _maybeCode = RegExp(r'[=←<>≤≥≠]|\+\+|--|\d|' // sums
      '${_inputs.pattern.substring(1)}|${_outputs.pattern.substring(1)}|'
      '${[for (final (_, w) in _signs) w.pattern].join('|')}|'
      '${[for (final (_, w) in _signsCjk) w.pattern].join('|')}|'
      r'(?:set|let|add|setze|asignar|poner|mettre|imposta|definir|[设将把加减])',
      unicode: true, caseSensitive: false);

  /// The words of [b] with the marks that make them look some way gone, but
  /// not a star between two numbers.
  static String _source(Block b) {
    final t = '${b.content['text'] ?? ''}'.trim();
    final math = RegExp(r'[\p{L}\p{N}_)\]]\s*\*{1,2}\s*[\p{L}\p{N}_(]', unicode: true);
    final kept = t.replaceAllMapped(
        RegExp(r'(\*{1,3}|__|~~|`|==)(?=\S)(.+?)(?<=\S)\1(?![\p{L}\p{N}_*])', unicode: true),
        (m) => m.start == 0 || t[m.start - 1].trim().isEmpty ? m[2]! : m[0]!);
    // At the start of a line, > would be a quotation.
    return math.hasMatch(t) || t.contains(RegExp(r'[_\[]|^\s*>', multiLine: true))
        ? kept.replaceAll(RegExp(r'\\(?=[^\p{L}\p{N}\s])', unicode: true), '')
        : plainTextOf(kept).trim();
  }

  static List<FlowWhen>? _whens(List<String> labels) {
    if (labels.length < 2) return labels.isEmpty ? null : const [FlowElse()];
    final out = <FlowWhen?>[
      for (final raw in labels)
        switch (raw.trim().toLowerCase().replaceFirst(RegExp(r'[.!:]$'), '')) {
          final s when _yes.contains(s) => const FlowIf(true),
          final s when _no.contains(s) => const FlowIf(false),
          final s when _else.contains(s) => const FlowElse(),
          '' => null,
          _ => _caseOf(raw.trim()),
        }
    ];
    // One with nothing on it is for whatever the others are not.
    if (out.where((w) => w == null).length > 1) return null;
    if (out.whereType<FlowElse>().isNotEmpty && out.contains(null)) return null;
    if (out.whereType<FlowElse>().length > 1) return null;
    final when = [for (final w in out) w ?? const FlowElse()];
    final ifs = when.whereType<FlowIf>();
    if (ifs.length > 2 || ifs.length == 2 && ifs.first.yes == ifs.last.yes) return null;
    // Yes, no and 7 are not answers to one question.
    if (ifs.isNotEmpty && when.any((w) => w is FlowCase)) return null;
    return when;
  }

  static final _compared = RegExp(r'^(<=|>=|=<|==|!=|<>|[<>=≤≥≠])\s*(.+)$');

  static FlowWhen? _caseOf(String s) {
    final m = _compared.firstMatch(s);
    if (m != null) {
      final to = _maybe(m[2]!);
      final op = _same[m[1]!] ?? m[1]!;
      return to is FlowIs || to is FlowOne && to.of is FlowIs
          ? FlowCase(op == '=' ? '==' : op, to!)
          : null;
    }
    final to = _maybe(s);
    return to is FlowIs || to is FlowOne && to.of is FlowIs
        ? FlowCase('==', to!)
        // A on an arrow is the letter A.
        : FlowCase('==', FlowIs(_unquoted(s)));
  }

  // ── Running ──

  /// The state on getting to the shape [id] from [was].
  FlowState into(String id, FlowState was) =>
      _on(id, FlowState._(was.vars, was.names, was.said, 0, null));

  /// The state once what it waits for at [id] is [typed].
  FlowState told(String id, FlowState was, String typed) {
    final ask = waitsFor(id, was);
    if (ask == null) return was;
    return _on(id, _with(was, ask.name, flowTyped(typed), was.done + 1));
  }

  /// What the person is asked for at [id], if anything.
  FlowAsk? waitsFor(String id, FlowState s) {
    final does = parts[id]?.does ?? const <FlowDo>[];
    if (s.trouble != null || s.done >= does.length) return null;
    final d = does[s.done];
    return d is FlowAsk ? d : null;
  }

  FlowState _with(FlowState s, String name, Object v, int done) {
    final k = flowName(name);
    return FlowState._({...s.vars, k: v},
        s.names.containsKey(k) ? s.names : {...s.names, k: name}, s.said, done, null);
  }

  FlowState _on(String id, FlowState s) {
    final does = parts[id]?.does ?? const <FlowDo>[];
    try {
      while (s.done < does.length) {
        final d = does[s.done];
        switch (d) {
          case FlowAsk():
            return s;
          case FlowSet(at: null):
            s = _with(s, d.name, d.to.value(s.vars), s.done + 1);
          case FlowSet(at: final at?):
            final list = FlowVar(d.name).value(s.vars), i = _place(at.value(s.vars));
            // One past the end is one more.
            if (list is! List<Object> || i > list.length || i >= 10000) {
              throw const FlowTrouble();
            }
            final to = d.to.value(s.vars);
            s = _with(s, d.name,
                List<Object>.unmodifiable([...list.take(i), to, ...list.skip(i + 1)]),
                s.done + 1);
          case FlowSay():
            final line = [for (final e in d.of) flowText(e.value(s.vars))].join(' ');
            s = FlowState._(s.vars, s.names, FlowSaid(line, s.said), s.done + 1, null);
          case FlowNote(wrong: true):
            throw const FlowTrouble();
          case FlowNote():
            s = FlowState._(s.vars, s.names, s.said, s.done + 1, null);
        }
      }
      return s;
    } on FlowTrouble catch (t) {
      return FlowState._(s.vars, s.names, s.said, s.done, t);
    }
  }

  /// The way on from [id]. [ask] when the person has to say, and why if it
  /// should have been worked out.
  ({WayOn? way, bool ask, FlowTrouble? trouble}) onward(String id, FlowState s) {
    final p = parts[id];
    if (p == null || p.ways.isEmpty) return (way: null, ask: false, trouble: null);
    if (p.ways.length == 1) return (way: p.ways.single, ask: false, trouble: null);
    if (p.asks == null || p.when == null) return (way: null, ask: true, trouble: null);
    try {
      final v = p.asks!.value(s.vars);
      int? other;
      final fits = <int>[];
      for (final (i, w) in p.when!.indexed) {
        switch (w) {
          case FlowElse():
            other = i;
          case FlowIf(:final yes):
            if (_bool(v) == yes) fits.add(i);
          case FlowCase(:final op, :final to):
            final x = to.value(const {});
            // More than a word is not a mistake, it is just not this one.
            if (op != '==' && op != '!=' && x.runtimeType != v.runtimeType) continue;
            if (FlowTwo.apply(op, v, x) == true) fits.add(i);
        }
      }
      final i = fits.length == 1 ? fits.single : fits.isEmpty ? other : null;
      return (way: i == null ? null : p.ways[i], ask: i == null, trouble: null);
    } on FlowTrouble catch (t) {
      return (way: null, ask: true, trouble: t);
    }
  }
}
