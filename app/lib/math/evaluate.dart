/// Numeric evaluation of the linear-math input (the "compute" half of MATH-7).
///
/// **Why this exists, in one line:** OneNote charges a Microsoft 365 Education
/// subscription for math answers. We own the input grammar end to end, so
/// evaluating what the student typed costs us a few hundred lines and is free
/// forever.
///
/// Deliberately a **calculator, not a CAS**: arithmetic, powers, roots, trig,
/// logs, factorials, constants, and a few common functions. No symbolic
/// algebra, no step-by-step, no equation solving — those are a genuinely deep
/// well (Vision §9 keeps "a math solver" as a non-goal), and this is the
/// honest 80% for a first-year problem set at a fraction of the cost.
///
/// Operates on the **linear source** the user typed (`2+3*4`, `sqrt(16)`,
/// `sin(pi/2)`), not the LaTeX projection: the linear form is unambiguous and
/// already parsed by the same grammar the renderer uses.
library;

import 'dart:math' as math;

import 'math_problem.dart';

/// What an answer *is*, when it can only be one thing.
///
/// The owner: *"give units when it could only be that unit, like with
/// deg/rad"*. An inverse trig function hands back an ANGLE, and an angle with
/// no unit on it is ambiguous the moment the mode is switched -- 30 and
/// 0.5236 are the same answer written two ways, and nothing on the page says
/// which. Everything else is [EvalUnit.none]: a ratio, a length, a count.
/// `sin 30` is 0.5, and 0.5 of nothing in particular.
enum EvalUnit { none, degrees, radians }

/// The significant figures an answer carries when nobody has said otherwise.
///
/// Ten, which is what a Casio fx-82 shows. It used to be twelve, and twelve
/// is enough to leak the floating point underneath: `cos 45` came back as
/// `0.707106781187`, where the calculator on the desk beside it says
/// `0.7071067812`.
const int kDefaultSigFigs = 10;

/// The result of evaluating an expression, or why it couldn't be.
class EvalResult {
  const EvalResult.ok(this.value,
      {this.unit = EvalUnit.none, this.decimalComma = false})
      : error = null,
        isOk = true;
  const EvalResult.err(this.error)
      : value = 0,
        unit = EvalUnit.none,
        decimalComma = false,
        isOk = false;

  /// True when the working wrote its decimals with a comma (`2,5`), so the
  /// answer is written the same way. [display] itself always uses a point:
  /// it is read back as a number in several places.
  final bool decimalComma;

  final double value;
  final String? error;
  final bool isOk;

  /// What the answer is, when it can only be one thing. See [EvalUnit].
  final EvalUnit unit;

  /// A human-facing rendering: integers without a decimal point, everything
  /// else trimmed of trailing zeros. `0.1+0.2` should read `0.3`, not
  /// `0.30000000000000004` — binary floating point is not the student's
  /// problem.
  String get display => _write(kDefaultSigFigs, pad: false);

  /// The answer at exactly [figures] significant figures, trailing zeros and
  /// all -- `0.500`, not `0.5`.
  ///
  /// The zeros are not decoration. They are how a calculator says "three
  /// figures", and they are how this app remembers the student's choice: the
  /// digits ARE the setting, so a 3 s.f. answer survives being saved, closed
  /// and reopened without a scrap of metadata riding alongside it.
  String displayAt(int figures) => _write(figures, pad: true);

  String _write(int figures, {required bool pad}) {
    if (!isOk) return error ?? 'error';
    if (value.isNaN) return 'undefined';
    // **Zero reads as zero.** `sin(180)` lands on 1.22e-16 and `cos(90)` on
    // 6.1e-17 — the answer is nought, and a student shown
    // "1.22464679915e-16" has been handed floating point as if it were
    // maths. Every school calculator does this, and the cost is that a real
    // answer below a millionth of a millionth is called zero, which is not a
    // number a notebook calculator is asked for.
    if (value != 0 && value.abs() < 1e-12) return '0';
    if (value.isInfinite) return value.isNegative ? '-∞' : '∞';
    final f = figures.clamp(1, 15);
    var s = value.toStringAsPrecision(f);
    if (s.contains('e')) {
      // Far too big or far too small to write out. The mantissa is trimmed
      // either way -- `6.02000000000e+23` is noise, not precision.
      final at = s.indexOf('e');
      var m = s.substring(0, at);
      if (m.contains('.') && !pad) {
        m = m.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
      }
      return m + s.substring(at);
    }
    if (!pad) {
      // A whole number reads as a whole number: `4`, never `4.000000000`.
      final rounded = double.parse(s);
      if (rounded == rounded.roundToDouble() && rounded.abs() < 1e15) {
        return rounded.toStringAsFixed(0);
      }
      if (s.contains('.')) {
        s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
      }
    }
    return s;
  }

  @override
  String toString() => isOk ? display : 'error: $error';
}

/// Evaluate a linear-math expression.
///
/// Returns an error result rather than throwing: this runs while the user is
/// typing, and half-written input is the normal case, not an exception.
EvalResult evaluateLinear(String input) {
  final src = input.trim();
  if (src.isEmpty) return EvalResult.err(MathProblem.nothingToWorkOut.code());
  // An equation, not an expression — we evaluate, we don't solve.
  if (src.contains('=')) {
    return EvalResult.err(MathProblem.oneSide.code());
  }
  try {
    final p = _Parser(src);
    final expr = p.parseExpression();
    p.skipSpace();
    if (!p.atEnd) return EvalResult.err(MathProblem.unexpected.code([p.rest]));
    return EvalResult.ok(
      expr(const <String, double>{}),
      decimalComma: p.usedDecimalComma,
      unit: !p.angleOut
          ? EvalUnit.none
          : mathAngleMode == AngleMode.degrees
              ? EvalUnit.degrees
              : EvalUnit.radians,
    );
  } on _EvalError catch (e) {
    return EvalResult.err(e.message);
  } catch (_) {
    return EvalResult.err(MathProblem.cantWorkOut.code());
  }
}

/// A compiled expression. Give it the variables it needs, get a number.
///
/// **Why the grammar builds one of these rather than a number.** A curve is
/// several hundred samples, redrawn on every keystroke because the owner
/// asked for exactly that: *"it would be cool to see the graph change as i
/// type."* Parsing the source once per sample was measured at 33 times the
/// cost of calling a closure — most of a frame for a single curve — so the
/// parse happens once and the closure is what the painter calls.
///
/// It costs the calculator nothing: [evaluateLinear] builds the same closure
/// and calls it once with no variables bound.
typedef MathExpr = double Function(Map<String, double> vars);

/// A function of one variable, ready to plot, or the reason there isn't one.
class CompiledMath {
  const CompiledMath.ok(this.at, {required this.variable})
      : error = null,
        isOk = true;
  const CompiledMath.err(this.error)
      : at = null,
        variable = 'x',
        isOk = false;

  /// The value at a point. Returns NaN where the curve has no value there —
  /// a gap the painter simply does not draw through, which is the honest
  /// picture of `1/x` at zero and of `sqrt(x)` to the left of it.
  final double Function(double)? at;

  /// The name the curve is a function OF.
  final String variable;

  final String? error;
  final bool isOk;
}

/// Compile `3x + 10` (or the right-hand side of `y = 3x + 10`) into something
/// a painter can call several hundred times without noticing.
///
/// [variable] is bound on every call; every OTHER name still has to be
/// something the calculator knows, so `3x + c` is refused with `unknown "c"`
/// rather than silently drawing the curve for c = 0.
CompiledMath compileFunction(String input, {String variable = 'x'}) {
  final src = input.trim();
  if (src.isEmpty) return CompiledMath.err(MathProblem.nothingToWorkOut.code());
  if (src.contains('=')) {
    return CompiledMath.err(MathProblem.oneSide.code());
  }
  final MathExpr expr;
  try {
    final p = _Parser(src);
    expr = p.parseExpression();
    p.skipSpace();
    if (!p.atEnd) return CompiledMath.err(MathProblem.unexpected.code([p.rest]));
  } on _EvalError catch (e) {
    return CompiledMath.err(e.message);
  } catch (_) {
    return CompiledMath.err(MathProblem.cantRead.code());
  }

  final vars = <String, double>{variable: 0};
  double at(double x) {
    vars[variable] = x;
    try {
      return expr(vars);
    } on _EvalError {
      // A factorial of a half, a log of a negative: no value HERE, which is
      // a gap in the curve rather than a failure of the whole thing.
      return double.nan;
    } catch (_) {
      return double.nan;
    }
  }

  // **Ask it a question before promising it works.** A name the calculator
  // has never heard of only complains when it is reached, so an expression
  // like `3z + 1` would compile happily and then draw nothing at all. Three
  // probes, and the message the student gets is the one the calculator would
  // have given them.
  try {
    for (final probe in const [0.0, 1.0, -1.0]) {
      vars[variable] = probe;
      expr(vars);
    }
  } on _EvalError catch (e) {
    if (e.message.startsWith('unknown')) return CompiledMath.err(e.message);
  } catch (_) {
    // Anything else is a gap at those particular points, not a refusal.
  }
  return CompiledMath.ok(at, variable: variable);
}

/// A formula of however many names it mentions, ready to be given values.
///
/// [CompiledMath]'s sibling, and deliberately not an extension of it. A curve
/// is a function of ONE variable by definition — that is what makes `at` a
/// `double Function(double)` and what the painter samples — so widening it
/// would have made every graph carry a map it has no use for. A formula is
/// the other shape: `A = l*w` is not a curve, it is two numbers in and one
/// out, and until now this app had no way to say that at all.
class CompiledFormula {
  const CompiledFormula.ok(this.call, {required this.variables})
      : error = null,
        isOk = true;
  const CompiledFormula.err(this.error)
      : call = null,
        variables = const [],
        isOk = false;

  /// Give it a value for every name in [variables], get a number. Returns NaN
  /// where the formula has no value for those particular numbers — `sqrt` of
  /// a negative, a log of zero — which is a gap rather than a failure of the
  /// formula itself, the same rule [CompiledMath.at] follows.
  final double Function(Map<String, double> values)? call;

  /// Every name this formula needs a value for, **in the order they are
  /// written**. That order is not cosmetic: it is the order the fields appear
  /// in, and a student reading `v = u + a*t` expects to be asked for u, then
  /// a, then t.
  final List<String> variables;

  final String? error;
  final bool isOk;
}

/// **Compile [input] without being told what its variable is called.**
///
/// [compileFunction] has to be told, and binds exactly one name — which is
/// why, measured rather than assumed, NOTHING but `x` worked: `F=m*a`,
/// `v=u+a*t`, `A=l*w` and `c=sqrt(a^2+b^2)` were every one of them refused
/// with `unknown "m"`, `unknown "u"`, `unknown "l"`, `unknown "a"`. The
/// owner's report: *"its unable to handle multi variable stuff at the
/// moment."*
///
/// ## How the names are found
///
/// There is no tree to walk. A [MathExpr] is a closure — that is the whole
/// design, because a curve is several hundred samples and re-parsing per
/// sample measured 33 times the cost — so nothing here can be inspected.
///
/// What it CAN do is complain. An unbound name throws [_UnknownName] the
/// moment it is reached, so the formula is run, the name it asks for is bound,
/// and it is run again until it stops asking. Each pass gets one name further,
/// in evaluation order, which for this grammar is the order they are written.
///
/// The alternative was a list of every function and constant the parser knows,
/// to subtract from the letters in the source. That list already exists, twice
/// (`_functions`, `_constants`, plus `log2`-style names built by pattern), and
/// a third copy that drifted would start asking students for a value of `sin`.
/// Asking the parser is asking the one authority there is.
///
/// Bound to 1 rather than 0 while probing, because 0 is the value that makes
/// `1/c` infinite and `log(c)` a gap, and a formula that goes NaN mid-walk
/// stops telling us about the names further along it.
CompiledFormula compileFormula(String input) {
  final src = input.trim();
  if (src.isEmpty) return CompiledFormula.err(MathProblem.nothingToWorkOut.code());
  if (src.contains('=')) {
    return CompiledFormula.err(MathProblem.oneSide.code());
  }
  final MathExpr expr;
  try {
    final p = _Parser(src);
    expr = p.parseExpression();
    p.skipSpace();
    if (!p.atEnd) return CompiledFormula.err(MathProblem.unexpected.code([p.rest]));
  } on _EvalError catch (e) {
    return CompiledFormula.err(e.message);
  } catch (_) {
    return CompiledFormula.err(MathProblem.cantRead.code());
  }

  final found = <String>[];
  final probe = <String, double>{};
  // One pass per name, and a formula cannot need more names than it has
  // characters — so this cannot run away even if the grammar grows a shape
  // that asks for the same name twice.
  for (var pass = 0; pass <= src.length; pass++) {
    try {
      expr(probe);
      break;
    } on _UnknownName catch (e) {
      if (probe.containsKey(e.name)) break; // asked twice: nothing learnt
      found.add(e.name);
      probe[e.name] = 1;
    } on _EvalError catch (e) {
      // A real complaint about the maths rather than about a name — `3!!`,
      // a function given too few arguments. The student gets the parser's
      // own words, which is what they would have got at the calculator.
      return CompiledFormula.err(e.message);
    } catch (_) {
      // A gap at these particular numbers. Nothing more to learn by
      // probing, and the formula is still a formula.
      break;
    }
  }

  double call(Map<String, double> values) {
    try {
      return expr(values);
    } on _EvalError {
      return double.nan;
    } catch (_) {
      return double.nan;
    }
  }

  return CompiledFormula.ok(call, variables: List.unmodifiable(found));
}

/// Every name [input] needs a value for, in the order they are written.
///
/// Empty when it needs none — a formula that is already just a number — and
/// empty when it cannot be read at all, which the caller distinguishes with
/// [compileFormula] when it needs to.
List<String> freeVariables(String input) => compileFormula(input).variables;

class _EvalError implements Exception {
  _EvalError(this.message);
  final String message;
}

/// A name with no value bound to it, carrying the name itself.
///
/// The message is the code `unknown:c` ([MathProblem.unknown]), which
/// [compileFunction] matches on by its start — but [freeVariables]
/// needs the name back out, and reading it out of the sentence again would be
/// a contract held together by a regular expression.
class _UnknownName extends _EvalError {
  _UnknownName(this.name) : super(MathProblem.unknown.code([name]));
  final String name;
}

/// Recursive-descent parser over the linear grammar's numeric subset.
///
/// Precedence, lowest first: `+ -` · `* / × ÷ ·` and implicit multiplication ·
/// unary `-` · `^` (right-associative) · postfix `!` · atoms.
/// What a comma between two digits means where the parser is.
enum _Comma {
  /// A decimal comma, `2,5`, unless it could be a thousands group.
  decimal,

  /// A decimal comma, said so by the `;` between the values of this list.
  stated,

  /// Between the values of a list written with commas, `max(2,5)`.
  separator,
}

class _Parser {
  _Parser(this.s);
  final String s;
  int i = 0;

  /// **Both ways of writing a decimal are read.** `2.5` and `2,5` are the
  /// same number, and a list of values takes `,` between them or, when its
  /// decimals have commas, `;`: `max(2.5, 3)` and `max(2,5; 3)`, the way
  /// German, French and Spanish school maths and spreadsheets write it.
  /// No language setting decides it; the `;` does.
  _Comma _comma = _Comma.decimal;

  /// Set when a comma was read as a decimal point anywhere in the input.
  bool usedDecimalComma = false;

  /// True when the value just produced is an ANGLE -- an inverse trig result,
  /// with nothing done to it since that would make it something else.
  ///
  /// Deliberately narrow. `asin(0.5)` is an angle; `asin(0.5)+1` is a number
  /// with an angle somewhere in its past, and labelling that "degrees" would
  /// be a guess. Every operation that combines two values clears it; a minus
  /// sign and a bracket do not, because neither changes what the thing IS.
  bool angleOut = false;

  bool get atEnd => i >= s.length;
  String get rest => s.substring(i);

  void skipSpace() {
    while (i < s.length && (s[i] == ' ' || s[i] == '\t')) {
      i++;
    }
  }

  bool _eat(String token) {
    skipSpace();
    if (s.startsWith(token, i)) {
      i += token.length;
      return true;
    }
    return false;
  }

  MathExpr parseExpression() {
    var left = _parseTerm();
    while (true) {
      skipSpace();
      if (_eat('+')) {
        final l = left, r = _parseTerm();
        left = (v) => l(v) + r(v);
        angleOut = false;
      } else if (_eat('−') || _eat('-')) {
        final l = left, r = _parseTerm();
        left = (v) => l(v) - r(v);
        angleOut = false;
      } else {
        return left;
      }
    }
  }

  MathExpr _parseTerm() {
    var left = _parseUnary();
    while (true) {
      skipSpace();
      if (_eat('*') || _eat('×') || _eat('·')) {
        final l = left, r = _parseUnary();
        left = (v) => l(v) * r(v);
        angleOut = false;
      } else if (_eat('/') || _eat('÷')) {
        final l = left, r = _parseUnary();
        // ±∞ / NaN are reported by [EvalResult.display]
        left = (v) => l(v) / r(v);
        angleOut = false;
      } else if (_eatWord('mod')) {
        // **A remainder, written between its two numbers**, which is how a
        // textbook writes it and what the palette's button inserts. Binds
        // like a multiplication, so `10 + 17 mod 5` is 10 + (17 mod 5) = 12.
        final l = left, r = _parseUnary();
        left = (v) {
          final a = l(v), b = r(v);
          return a - b * (a / b).floorToDouble();
        };
        angleOut = false;
      } else if (_startsImplicitProduct()) {
        // `2pi`, `3(x+1)`, `2sqrt(9)` — the way people actually write maths.
        final l = left, r = _parseUnary();
        left = (v) => l(v) * r(v);
        angleOut = false;
      } else {
        return left;
      }
    }
  }

  /// An operator spelled as a WORD, taken only when the whole word is there:
  /// `mod` in `17 mod 5`, never the `mod` at the front of a variable called
  /// `mode`.
  bool _eatWord(String word) {
    skipSpace();
    if (!s.startsWith(word, i)) return false;
    final after = i + word.length;
    if (after < s.length && _isLetter(s[after])) return false;
    i = after;
    return true;
  }

  /// True when the next token can only continue a product: a name, an opening
  /// bracket, or a constant. Deliberately NOT a digit — `2 3` is a typo, and
  /// silently reading it as 6 would hide it.
  bool _startsImplicitProduct() {
    skipSpace();
    if (atEnd) return false;
    final c = s[i];
    return c == '(' || _isLetter(c);
  }

  MathExpr _parseUnary() {
    skipSpace();
    if (_eat('-') || _eat('−')) {
      final r = _parseUnary();
      return (v) => -r(v);
    }
    if (_eat('+')) return _parseUnary();
    return _parsePower();
  }

  MathExpr _parsePower() {
    final base = _parsePostfix();
    skipSpace();
    if (_eat('^')) {
      // Right-associative: 2^3^2 is 2^(3^2) = 512.
      final exp = _parseUnary();
      angleOut = false;
      return (v) => _power(base(v), exp(v));
    }
    return base;
  }

  MathExpr _parsePostfix() {
    var v = _parseAtom();
    while (true) {
      skipSpace();
      if (i < s.length && s[i] == '!') {
        i++;
        angleOut = false;
        final inner = v;
        v = (e) => _factorial(inner(e));
      } else if (i < s.length && s[i] == '%') {
        // **A per cent, not a remainder.** `%` was an infix modulo, so a
        // student writing `25% of 80` got either an error or — worse, and
        // silently — `20 % 3 = 2`. Per cent is a year-7 operation on this
        // palette; the remainder is not on it at all.
        i++;
        angleOut = false;
        final inner = v;
        v = (e) => inner(e) / 100;
      } else if (i < s.length && s[i] == '°') {
        // `30°` IS an angle in degrees, whatever the surrounding rule — the
        // student said so, and so does the ring this app writes on an angle
        // answer.
        //
        // **In degrees mode there is nothing to convert.** That is the whole
        // of it, and getting it wrong was expensive: the ring used to mean
        // "turn this into radians" unconditionally, so the app's own answer
        // `sin⁻¹(0.5) = 30°`, carried into the next line as `+10=`, came
        // back 10.52359878 instead of 40. A Casio in DEG gives 40; in RAD it
        // gives 10.5235…, and so does this now.
        //
        // Read at CALL time, like [_outAngle], so a graph compiled once and
        // redrawn after a mode switch is drawn in the mode that is on now.
        i++;
        final inner = v;
        v = (e) => mathAngleMode == AngleMode.degrees
            ? inner(e)
            : inner(e) * math.pi / 180;
      } else {
        return v;
      }
    }
  }

  MathExpr _parseAtom() {
    skipSpace();
    if (atEnd) throw _EvalError(MathProblem.endsEarly.code());

    if (_eat('(')) {
      final v = parseExpression();
      if (!_eat(')')) throw _EvalError(MathProblem.missing.code([')']));
      return v;
    }
    // |x| absolute value.
    if (_eat('|')) {
      final v = parseExpression();
      if (!_eat('|')) throw _EvalError(MathProblem.missing.code(['|']));
      angleOut = false;
      return (e) => v(e).abs();
    }
    if (_eat('√')) {
      angleOut = false;
      final v = _parseUnary();
      return (e) => math.sqrt(v(e));
    }

    final c = s[i];
    if (_isDigit(c) || c == '.') return _parseNumber();
    if (_isLetter(c)) return _parseNameOrCall();
    throw _EvalError(MathProblem.unexpected.code([c]));
  }

  MathExpr _parseNumber() {
    final start = i;
    var commas = 0;
    while (i < s.length) {
      final c = s[i];
      if (_isDigit(c) || c == '.') {
        i++;
      } else if (c == ',' &&
          _comma != _Comma.separator &&
          i + 1 < s.length &&
          _isDigit(s[i + 1])) {
        commas++;
        i++;
      } else {
        break;
      }
    }
    final mantissa = s.substring(start, i);
    // Exponent form: 1e-3, 2.5E6.
    if (i < s.length && (s[i] == 'e' || s[i] == 'E')) {
      final save = i;
      i++;
      if (i < s.length && (s[i] == '+' || s[i] == '-')) i++;
      if (i < s.length && _isDigit(s[i])) {
        while (i < s.length && _isDigit(s[i])) {
          i++;
        }
      } else {
        i = save; // `2e` is 2 × e, not a malformed exponent
      }
    }
    var written = s.substring(start, i);
    if (commas > 0) {
      // One mark per number: `1,000,000` and `1.000,5` are thousands
      // groups, which this calculator does not read.
      if (commas > 1 || mantissa.contains('.')) {
        throw _EvalError(MathProblem.badNumber.code([written]));
      }
      // **`1,000` is not guessed at.** It is a thousand to some readers and
      // one to others, and nothing on the page says which. A list that uses
      // `;` has said so, and so has `0,125` or `2,50`.
      if (_comma == _Comma.decimal &&
          RegExp(r'^[1-9][0-9]{0,2},[0-9]{3}$').hasMatch(mantissa)) {
        throw _EvalError(MathProblem.commaGroup.code([
          mantissa,
          mantissa.replaceFirst(',', ''),
          mantissa.replaceFirst(',', '.'),
        ]));
      }
      written = written.replaceFirst(',', '.');
      usedDecimalComma = true;
    }
    final v = double.tryParse(written);
    if (v == null) throw _EvalError(MathProblem.badNumber.code([s.substring(start, i)]));
    angleOut = false;
    return (_) => v;
  }

  MathExpr _parseNameOrCall() {
    final start = i;
    while (i < s.length && (_isLetter(s[i]) || _isDigit(s[i]))) {
      i++;
    }
    // Folded for the LOOKUP — `SIN(x)` is sin — but the spelling is kept for
    // the variable case below, where it is the student's own and is about to
    // be printed back to them beside a field. `V = I*R` asking for `i` and
    // `r` reads like a different formula from the one they wrote.
    final raw = s.substring(start, i);
    final name = raw.toLowerCase();

    // Constant?
    final k = _constants[name];
    if (k != null) {
      angleOut = false;
      return (_) => k;
    }

    skipSpace();

    // **A function that needs more than one thing.** `gcd(12, 18)`,
    // `mod(7, 3)`, `nCr(5, 2)`. Commas exist in the grammar only here: an
    // argument list is the one place in school maths where a comma separates
    // two numbers rather than grouping the digits of one.
    final many = _callFunctions[name];
    if (many != null) {
      if (atEnd || s[i] != '(') {
        throw _EvalError(MathProblem.needsBrackets.code([name]));
      }
      i++;
      // `;` anywhere between this call's brackets means its values are
      // parted by `;` and its decimals may have commas.
      final sep = _listUsesSemicolons() ? ';' : ',';
      final outer = _comma;
      _comma = sep == ';' ? _Comma.stated : _Comma.separator;
      final parts = <MathExpr>[];
      try {
        parts.add(parseExpression());
        skipSpace();
        while (!atEnd && s[i] == sep) {
          i++;
          parts.add(parseExpression());
          skipSpace();
        }
        if (!_eat(')')) throw _EvalError(MathProblem.missing.code([')']));
      } finally {
        _comma = outer;
      }
      if (parts.length < many.min) {
        throw _EvalError(MathProblem.needsNumbers.code([name, '${many.min}']));
      }
      angleOut = false;
      final run = many.run;
      return (v) => run([for (final p in parts) p(v)]);
    }

    // A log to an explicit base: `log2(8)`, `log10(100)`, `log5(125)`.
    // Written as the name plus the base, which is what the subscript form
    // projects to — and what a Casio prints as log₅(125).
    final based = RegExp(r'^log([0-9]+)$').firstMatch(name);
    if (based != null) {
      final b = double.parse(based.group(1)!);
      if (b <= 0 || b == 1) throw _EvalError(MathProblem.logBase.code());
      final inner = _readOneArgument();
      angleOut = false;
      final lnb = math.log(b);
      return (v) => math.log(inner(v)) / lnb;
    }

    // Function call: name(...) or name x (as in `sin x`).
    final fn = _functions[name];
    if (fn == null) {
      // **A name the table has never heard of.** At the calculator it is an
      // error, exactly as it always was; while GRAPHING it is the variable —
      // `x` in `y = 3x + 10` — and is only known when the curve is drawn.
      // Deferring the complaint to that moment is what lets one grammar
      // serve both, and the message is unchanged either way.
      return (v) {
        // The folded name second, so every existing caller — all of which
        // bind a name they folded themselves — keeps working unchanged.
        final bound = v[raw] ?? v[name];
        if (bound == null) throw _UnknownName(raw);
        return bound;
      };
    }
    final givesAngle = _givesAngle.contains(name);

    // **A BRACKETED argument belongs to the function alone.** `sin(2)^2` was
    // reading as `sin(2^2)` = sin 4 = -0.7568, because the argument was taken
    // with `_parseUnary`, which swallows a following `^`. Returning the call's
    // value at atom level lets `_parsePower` apply the `^` to the ANSWER,
    // which is what every calculator and every textbook means.
    //
    // The bracket-LESS form keeps the old reading on purpose: `sin x^2` does
    // mean sin(x squared) in school notation, and there is no bracket there
    // to say otherwise.
    if (!atEnd && s[i] == '(') {
      i++;
      final from = i;
      final inner = parseExpression();
      if (!_eat(')')) throw _EvalError(MathProblem.missing.code([')']));
      final src = s.substring(from, i - 1);
      angleOut = givesAngle;
      return (v) => _outAngle(givesAngle, fn(_asAngle(name, inner(v), src)));
    }
    final from = i;
    final arg = _parseUnary();
    final src = s.substring(from, i);
    angleOut = givesAngle;
    return (v) => _outAngle(givesAngle, fn(_asAngle(name, arg(v), src)));
  }

  /// Whether a `;` stands between the brackets this call opened, at their
  /// own level: `max(2,5; 3)` but not `max(f(1;2), 3)`.
  bool _listUsesSemicolons() {
    var depth = 0;
    for (var j = i; j < s.length; j++) {
      final c = s[j];
      if (c == '(') {
        depth++;
      } else if (c == ')') {
        if (depth == 0) return false;
        depth--;
      } else if (c == ';' && depth == 0) {
        return true;
      }
    }
    return false;
  }

  /// One argument, bracketed or not — the same rule the ordinary call path
  /// uses, lifted out so the based-log family can share it.
  MathExpr _readOneArgument() {
    if (!atEnd && s[i] == '(') {
      i++;
      final v = parseExpression();
      if (!_eat(')')) throw _EvalError(MathProblem.missing.code([')']));
      return v;
    }
    return _parseUnary();
  }

  /// **The functions that need more than one number.**
  ///
  /// Deliberately short, and each one is on a school calculator: a Casio
  /// fx-82 AU PLUS II or its fx-991 sibling has GCD, LCM, the remainder, and
  /// nCr and nPr. Anything a single argument can express is NOT here —
  /// `sin`, `log`, `sqrt` all take one thing and asking for a comma would be
  /// an invented ceremony.
  static final Map<String, ({int min, double Function(List<double>) run})>
      _callFunctions = {
    'gcd': (min: 2, run: (a) => a.reduce(_gcd)),
    'lcm': (min: 2, run: (a) => a.reduce(_lcm)),
    // The REMAINDER, and the sign follows the divisor the way it does in
    // every language a student is likely to meet next: mod(-7, 3) is 2.
    'mod': (min: 2, run: (a) => a[0] - a[1] * (a[0] / a[1]).floorToDouble()),
    'max': (min: 2, run: (a) => a.reduce((x, y) => x > y ? x : y)),
    'min': (min: 2, run: (a) => a.reduce((x, y) => x < y ? x : y)),
    'ncr': (min: 2, run: (a) => _choose(a[0], a[1])),
    'npr': (min: 2, run: (a) => _permute(a[0], a[1])),
  };

  static double _gcd(double a, double b) {
    var x = a.abs().roundToDouble(), y = b.abs().roundToDouble();
    while (y > 0.5) {
      final t = x % y;
      x = y;
      y = t;
    }
    return x;
  }

  static double _lcm(double a, double b) {
    final g = _gcd(a, b);
    if (g == 0) return 0;
    return (a.abs() * b.abs() / g).roundToDouble();
  }

  // **Both loops stop at the first infinity** (#75). They used to count up to
  // `r` whatever it was, so `nPr(1e12, 1e11)` ran a hundred billion steps on
  // the UI isolate. A double overflows within about 170 factors of size 170 or
  // more, and a factor is at least `n / 2` for the first half of the walk, so
  // once an answer is not a double the loop is done: it has taken at most a
  // few hundred steps for `nPr` and (with the shorter side, below) at most
  // about a thousand for `nCr`. For a small `n` the loop ends at `n` anyway.

  static double _choose(double n, double r) {
    if (n.isNaN || r.isNaN || n < 0 || r < 0 || r > n) return double.nan;
    // C(n, r) = C(n, n - r) for a whole n: walk the shorter side. (A fractional
    // n has no such symmetry, so it keeps its own walk.)
    var k = r.roundToDouble();
    if (n == n.roundToDouble()) {
      final other = n - k;
      if (other >= 0 && other < k) k = other;
    }
    var out = 1.0;
    for (var j = 0.0; j < k; j++) {
      out = out * (n - j) / (j + 1);
      if (out.isInfinite) return out;
    }
    return out.roundToDouble();
  }

  static double _permute(double n, double r) {
    if (n.isNaN || r.isNaN || n < 0 || r < 0 || r > n) return double.nan;
    final k = r.roundToDouble();
    var out = 1.0;
    for (var j = 0.0; j < k; j++) {
      out *= n - j;
      if (out.isInfinite) return out;
    }
    return out;
  }

  /// Trigonometry, and every function that takes an ANGLE.
  static const Set<String> _takesAngle = {
    'sin', 'cos', 'tan', 'sec', 'csc', 'cot',
  };

  /// Functions that hand an angle BACK.
  static const Set<String> _givesAngle = {'asin', 'acos', 'atan'};

  /// **An angle is in degrees unless it says otherwise.**
  ///
  /// The owner, on finding `sin(30)` answering -0.988: *"i dont think the sin
  /// and cosine … are calculating properly, they are definitley giving the
  /// wrong results. I also didnt test it, but id like it to be able to handle
  /// radians (i.e. being able to put \pi in there)."* A year-10 student
  /// writing `sin(30)` means thirty degrees, and every school calculator
  /// agrees; the maths library underneath means radians, and nothing said so.
  ///
  /// The rule is one sentence: **degrees, unless the angle contains π or the
  /// word `rad`.** A degree sign is not on that list: in degrees mode `30°`
  /// is thirty degrees and this is what converts it, and in radians mode the
  /// ring has already done its own converting.
  /// Nobody writes `sin(π/6)` meaning degrees, so the π in the angle is the
  /// student telling us which they meant — which is exactly what was asked
  /// for. The inverses give an angle BACK in degrees, so `sin⁻¹(0.5)` is 30
  /// and `sin⁻¹(sin(30))` comes home.
  /// **Degrees out, because degrees go in.** `sin⁻¹(0.5)` is 30, and
  /// `sin⁻¹(sin(30))` comes home.
  ///
  /// Read when the answer is WORKED OUT rather than when the expression was
  /// read, so a graph compiled once and redrawn after a mode switch is drawn
  /// in the mode that is on now.
  static double _outAngle(bool givesAngle, double v) =>
      givesAngle && mathAngleMode == AngleMode.degrees
          ? v * 180 / math.pi
          : v;

  static double _asAngle(String fn, double value, String src) {
    if (!_takesAngle.contains(fn)) return value;
    if (mathAngleMode == AngleMode.radians) return value;
    if (src.contains('pi') ||
        src.contains('\u03c0') ||
        src.contains('rad')) {
      return value; // the angle itself said radians
    }
    return value * math.pi / 180;
  }

  /// `x^y`, with the odd roots of negative numbers that `math.pow` refuses.
  ///
  /// `(-8)^(1/3)` returned NaN, so `y = x^(1/3)` — a standard curve-sketching
  /// exercise — showed `undefined` for every negative x. `math.pow` is right
  /// that there is no PRINCIPAL real root, but school maths means the real
  /// one: when the exponent is p/q with q odd, the odd root exists and its
  /// sign follows p. `cbrt` in the function table has had this branch all
  /// along (`x < 0 ? -pow(-x, 1/3) : …`); `^` never got it.
  static double _power(double base, double exp) {
    if (base >= 0 || exp == exp.roundToDouble()) {
      return math.pow(base, exp).toDouble();
    }
    final r = rationalOf(exp);
    if (r != null && r.den.isOdd) {
      final mag = math.pow(-base, exp).toDouble();
      return r.num.isOdd ? -mag : mag;
    }
    // A genuinely complex result. NaN reads as "undefined", which is honest.
    return double.nan;
  }

  static double _factorial(double v) {
    if (v < 0 || v != v.roundToDouble()) {
      throw _EvalError(MathProblem.factorial.code());
    }
    if (v > 170) return double.infinity; // beyond double range anyway
    var out = 1.0;
    for (var n = 2; n <= v.toInt(); n++) {
      out *= n;
    }
    return out;
  }

  static bool _isDigit(String c) => c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39;
  static bool _isLetter(String c) {
    final u = c.codeUnitAt(0);
    return (u >= 0x41 && u <= 0x5A) ||
        (u >= 0x61 && u <= 0x7A) ||
        // Greek letters are variables in maths, but π and e are constants and
        // are handled by name; anything else here is an unknown symbol.
        u == 0x3C0;
  }

  static const Map<String, double> _constants = {
    'pi': math.pi,
    'π': math.pi,
    'e': math.e,
    'tau': math.pi * 2,
    'phi': 1.618033988749895,
    'inf': double.infinity,
  };

  static final Map<String, double Function(double)> _functions = {
    'sqrt': math.sqrt,
    'cbrt': (x) => x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble(),
    'abs': (x) => x.abs(),
    'sin': math.sin,
    'cos': math.cos,
    'tan': math.tan,
    'asin': math.asin,
    'acos': math.acos,
    'atan': math.atan,
    'sinh': (x) => (math.exp(x) - math.exp(-x)) / 2,
    'cosh': (x) => (math.exp(x) + math.exp(-x)) / 2,
    'tanh': (x) {
      final a = math.exp(x), b = math.exp(-x);
      return (a - b) / (a + b);
    },
    'ln': math.log,
    'log': (x) => math.log(x) / math.ln10, // log = base 10, as in school
    'log2': (x) => math.log(x) / math.ln2,
    'log10': (x) => math.log(x) / math.ln10,
    'exp': math.exp,
    'floor': (x) => x.floorToDouble(),
    'ceil': (x) => x.ceilToDouble(),
    'round': (x) => x.roundToDouble(),
    'sign': (x) => x.sign,
    // Degrees, because a first-year problem set is as likely to be in degrees
    // as radians and getting it silently wrong is worse than not offering it.
    'rad': (x) => x * math.pi / 180,
    'deg': (x) => x * 180 / math.pi,
  };
}

/// The fraction a decimal really is, or null when it is not a tidy one.
///
/// Continued fractions (the standard best-rational-approximation walk): each
/// step takes the whole part and recurses on the reciprocal of what is left,
/// which produces the convergents in order of increasing denominator. The
/// first convergent that reproduces [v] to within [eps] is the answer, and
/// the walk gives up past [maxDen].
///
/// Used for two things that turn out to be the same question: showing an
/// answer as `1/2` instead of `0.5`, and knowing whether a negative number
/// raised to a fractional power has a real odd root.
///
/// A WHOLE number returns null on purpose — `5` has no fraction worth
/// showing, and the answer chip uses that null to know it must not offer a
/// toggle that would do nothing.
({int num, int den})? rationalOf(double v,
    {int maxDen = 10000, double eps = 1e-9}) {
  if (!v.isFinite) return null;
  if (v == v.roundToDouble()) return null; // a whole number is not a fraction
  final mag = v.abs();
  // Outside this band there is no fraction worth showing: a millionth is
  // better read as a decimal, and above a billion the first convergent is
  // always floor(v)/1, which is not a fraction at all.
  if (mag < 1e-6 || mag > 1e9) return null;
  final neg = v < 0;
  var x = mag;
  // p/q are the convergents; the recurrence is the textbook one.
  var p0 = 0, q0 = 1, p1 = 1, q1 = 0;
  for (var step = 0; step < 40; step++) {
    final a = x.floor();
    final p2 = a * p1 + p0, q2 = a * q1 + q0;
    if (q2 > maxDen) break;
    p0 = p1;
    q0 = q1;
    p1 = p2;
    q1 = q2;
    // **A denominator of 1 is not an answer.** The FIRST convergent is
    // always floor(|v|)/1, so float noise — `1/6` six times lands on
    // 0.9999999999999999 — used to be accepted as `1/1`, and the student
    // read "one over one" where the answer is 1. The doc above promises a
    // whole number returns null; this is what keeps that promise for the
    // values that are only ALMOST whole.
    if (q1 > 1 && (p1 / q1 - mag).abs() <= eps * (mag < 1 ? 1 : mag)) {
      return (num: neg ? -p1 : p1, den: q1);
    }
    final frac = x - a;
    if (frac.abs() < 1e-12) break;
    x = 1 / frac;
  }
  return null;
}

/// Which way an angle is measured.
enum AngleMode {
  /// `sin(30)` is a half — what a school calculator does, and the default.
  /// An angle carrying a π (or a degree sign, or `rad`) is still read as
  /// radians, because nobody writes `sin(π/6)` meaning degrees.
  degrees,

  /// `sin(30)` is −0.988. What a university student, or anyone past the
  /// unit circle, expects. A degree sign still forces degrees.
  radians,
}

/// The mode in force, app-wide.
///
/// A global, deliberately, and it is the same call `OnoteEditors._active`
/// makes for the editor engine: the evaluator is a pure function reached
/// from a dozen places — the answer chip, the `= ` keystroke, the toggle,
/// and soon the grapher — and threading one setting through every one of
/// them would put a parameter in a dozen signatures to say a thing that is
/// true of the whole app at once. [AppState.setAngleMode] owns it.
AngleMode mathAngleMode = AngleMode.degrees;
