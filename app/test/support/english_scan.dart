// Finds English written into Dart source, for `english_text_ratchet_test.dart`.
//
// It reads the source the way the compiler splits it (comments, all four quote
// styles, raw strings, `${…}` interpolation, literals joined end to end)
// instead of matching lines, because most of the sentences the first ratchet
// missed were multi-line, or built far from the widget that shows them.

/// One message: a string literal, or several written side by side.
class ScannedText {
  ScannedText(this.text, this.line, this.before, this.raw);

  /// The words, with every interpolation shown as `{}`.
  String text;

  /// The line it starts on, from 1.
  final int line;

  /// The code in front of it, without comments, for telling where it goes.
  final String before;

  /// Written `r'…'`, which in this app means a pattern or a path.
  final bool raw;
}

/// Every string literal in [source], in the order it starts.
List<ScannedText> scanDartStrings(String source) {
  final scan = _Scanner(source);
  scan.code(0, stopAtBrace: false);
  return scan.out;
}

class _Scanner {
  _Scanner(this.s);
  final String s;
  final out = <ScannedText>[];

  /// The code seen so far, comments dropped and each literal shown as `""`.
  final _code = StringBuffer();

  /// The literal the next one would join, while only space separates them.
  ScannedText? _open;

  int _line = 1;
  int _counted = 0;

  int _lineAt(int i) {
    while (_counted < i) {
      if (s.codeUnitAt(_counted) == 10) _line++;
      _counted++;
    }
    return _line;
  }

  String _tail() {
    final all = _code.toString();
    return all.length <= 120 ? all : all.substring(all.length - 120);
  }

  /// Reads code from [i]. With [stopAtBrace], returns after the `}` that closes
  /// an interpolation.
  int code(int i, {required bool stopAtBrace}) {
    var depth = 0;
    while (i < s.length) {
      final c = s[i];
      if (s.startsWith('//', i)) {
        final end = s.indexOf('\n', i);
        i = end < 0 ? s.length : end;
        continue;
      }
      if (s.startsWith('/*', i)) {
        var nest = 1;
        i += 2;
        while (i < s.length && nest > 0) {
          if (s.startsWith('/*', i)) {
            nest++;
            i += 2;
          } else if (s.startsWith('*/', i)) {
            nest--;
            i += 2;
          } else {
            i++;
          }
        }
        continue;
      }
      final raw = c == 'r' &&
          i + 1 < s.length &&
          (s[i + 1] == "'" || s[i + 1] == '"') &&
          (i == 0 || !_isWordChar(s[i - 1]));
      if (raw || c == "'" || c == '"') {
        i = literal(raw ? i + 1 : i, raw: raw);
        continue;
      }
      if (c == '{') depth++;
      if (c == '}') {
        if (depth == 0 && stopAtBrace) return i + 1;
        depth--;
      }
      if (c.trim().isNotEmpty) _open = null;
      _code.write(c);
      i++;
    }
    return i;
  }

  /// Reads the literal whose opening quote is at [i]; returns what follows it.
  int literal(int i, {required bool raw}) {
    final line = _lineAt(i);
    final before = _tail();
    final joins = _open;
    final q = s[i];
    final triple = s.startsWith('$q$q$q', i);
    final end = triple ? '$q$q$q' : q;
    i += end.length;
    // Listed where it starts, ahead of any literal inside its interpolations.
    final item = joins ?? ScannedText('', line, before, raw);
    if (joins == null) out.add(item);
    final text = StringBuffer();
    while (i < s.length && !s.startsWith(end, i)) {
      final c = s[i];
      if (!raw && c == r'\' && i + 1 < s.length) {
        final n = s[i + 1];
        text.write(n == 'n' || n == 't' ? ' ' : n);
        i += 2;
        continue;
      }
      if (!raw && c == r'$' && i + 1 < s.length) {
        if (s[i + 1] == '{') {
          text.write('{}');
          // Literals inside an interpolation are read on their own.
          final saved = _code.length;
          _open = null;
          i = code(i + 2, stopAtBrace: true);
          assert(_code.length >= saved);
          continue;
        }
        if (_isWordStart(s[i + 1])) {
          text.write('{}');
          i += 2;
          while (i < s.length && _isWordChar(s[i])) {
            i++;
          }
          continue;
        }
      }
      text.write(c);
      i++;
    }
    item.text += text.toString();
    _open = item;
    _code.write('""');
    return i + end.length;
  }

  static bool _isWordStart(String c) => RegExp('[A-Za-z_]').hasMatch(c);
  static bool _isWordChar(String c) => RegExp('[A-Za-z0-9_]').hasMatch(c);
}

/// A place whose words reach the screen, so even one word counts there.
final _screen =
    RegExp(r'(?:\b(?:Text|SelectableText|TextSpan)\(\s*(?:text:\s*)?'
        r'|\b(?:label|labelText|title|hintText|helperText|tooltip|message|'
        r'semanticLabel|semanticsLabel|confirmButtonText|subtitle|'
        r'errorText|counterText|prefixText|suffixText)\s*:\s*'
        r'(?:const\s+)?(?:Text\(\s*)?)$');

/// Words for whoever is reading a log, which stay in English.
final _developer =
    RegExp(r'\b(?:debugPrint|print|assert|StateError|ArgumentError|'
        r'UnsupportedError|UnimplementedError|AssertionError)\(\s*$');

final _directive =
    RegExp(r'(?:^|[;}])\s*(?:import|export|part|library)\b[^;]*$');

/// A literal being looked for in other text, not shown.
final _matching =
    RegExp(r'(?:\b(?:contains|startsWith|endsWith|replaceFirst|RegExp)\('
        r'|\benvironment\[)\s*$');

/// A technical detail kept beside a message: under *Details*, in English.
final _detail = RegExp(r'\bdetails?\s*:\s*$');

/// SQL, markup, log lines and request headers: text, but not English.
final _notProse = RegExp(r'^\s*(?:(?:SELECT|INSERT|UPDATE|DELETE|CREATE|'
    r'PRAGMA|ALTER|DROP|BEGIN|COMMIT|ROLLBACK|VACUUM|ATTACH|DETACH|REPLACE|'
    r'SAVEPOINT|RELEASE|WITH)\b|<|# |\[openote|Bearer )');

/// Two words in a row, the first starting a sentence.
final _sentence =
    RegExp(r'^[\W\d{}]*[A-Z][a-z’' "'" r']*[,:;]?\s+[A-Za-z“"({]');

/// Three plain words in a row, wherever they are: the middle of a sentence.
final _run = RegExp(r'[a-z]{2,},?\s+[a-z’' "'" r']+,?\s+[a-z]{2,}');

/// One word on its own, written as a name or a label would be, or a heading
/// typed in capitals. Five capitals at least: shorter ones are codes.
final _lone = RegExp(r'^(?:[A-Z][a-z]{2,}|[A-Z]{5,})[….?!]?$');

/// Whether [item] is English somebody using the app could read.
bool isEnglishForTheReader(ScannedText item, {Set<String> names = const {}}) {
  if (_directive.hasMatch(item.before)) return false;
  if (_developer.hasMatch(item.before)) return false;
  if (_matching.hasMatch(item.before)) return false;
  if (_detail.hasMatch(item.before)) return false;
  final text = item.text.trim();
  if (names.contains(text)) return false;
  final words = text.replaceAll('{}', ' ');
  if (!RegExp('[A-Za-z]{2,}').hasMatch(words)) return false;
  if (_screen.hasMatch(item.before)) return true;
  if (item.raw || _notProse.hasMatch(text)) return false;
  if (_lone.hasMatch(text)) return true;
  return _sentence.hasMatch(text) || _run.hasMatch(words);
}
