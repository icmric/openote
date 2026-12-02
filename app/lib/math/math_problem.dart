// Why a graph, a calculation or a formula has no answer.
//
// The maths code reports a kind of problem, never a sentence: a code such as
// `oneEquals` or `unknown:c`, carried in the `error` of an [EvalResult],
// [GraphSource] or [SubstituteSource]. [mathProblemIn] words it in the
// reader's language where it is shown, so the same notebook reads right on
// every device and the calculator never holds English.
import '../l10n/l10n.dart';

enum MathProblem {
  nothingToGraph,
  nothingToWorkOut,
  cantWorkOutYet,
  oneEquals,
  verticalNeedsNumber,
  xBothSides,
  startWithY,
  verticalNoValue,
  cantRead,
  cantWorkOut,
  oneSide,
  logBase,
  factorial,
  oneLetterLeft,
  tooDeep,
  endsEarly,
  notInEquation,

  /// A bracket or bar that never closed. Argument: the mark, `)` or `|`.
  missing,

  /// Something out of place. Argument: what was found.
  unexpected,

  /// Digits that are not a number. Argument: the digits.
  badNumber,
  /// `1,000`: a thousand or one. Arguments: as written, without the comma,
  /// then with a point.
  commaGroup,

  /// A function written without its brackets. Argument: its name.
  needsBrackets,

  /// A function given too few numbers. Arguments: its name, then how many.
  needsNumbers,

  /// A name with no value. Argument: the name. The code starts `unknown`,
  /// which [compileFunction] matches on.
  unknown,

  /// One value field's problem. Arguments: the field's name, then the code.
  inField;

  /// The code as stored. Several arguments are joined with `|`.
  String code([List<String> args = const []]) =>
      args.isEmpty ? name : '$name:${args.join('|')}';
}

/// [stored] in [l]'s words. Anything that is not a known code is shown as it
/// is, rather than guessed at.
String mathProblemIn(L l, String stored) {
  final colon = stored.indexOf(':');
  final head = colon < 0 ? stored : stored.substring(0, colon);
  final arg = colon < 0 ? '' : stored.substring(colon + 1);
  final kind = MathProblem.values.where((k) => k.name == head).firstOrNull;
  if (kind == null) return stored;
  // The first argument, and the rest after the first `|`.
  final bar = arg.indexOf('|');
  final first = bar < 0 ? arg : arg.substring(0, bar);
  final rest = bar < 0 ? '' : arg.substring(bar + 1);
  return switch (kind) {
    MathProblem.nothingToGraph => l.mathNothingToGraph,
    MathProblem.nothingToWorkOut => l.mathNothingToWorkOut,
    MathProblem.cantWorkOutYet => l.mathCantWorkOutYet,
    MathProblem.oneEquals => l.mathOneEquals,
    MathProblem.verticalNeedsNumber => l.mathVerticalNeedsNumber,
    MathProblem.xBothSides => l.mathXBothSides,
    MathProblem.startWithY => l.mathStartWithY,
    MathProblem.verticalNoValue => l.mathVerticalNoValue,
    MathProblem.cantRead => l.mathCantRead,
    MathProblem.cantWorkOut => l.mathCantWorkOut,
    MathProblem.oneSide => l.mathOneSide,
    MathProblem.logBase => l.mathLogBase,
    MathProblem.factorial => l.mathFactorial,
    MathProblem.oneLetterLeft => l.mathOneLetterLeft,
    MathProblem.tooDeep => l.mathTooDeep,
    MathProblem.endsEarly => l.mathEndsEarly,
    MathProblem.notInEquation => l.mathNotInEquation,
    MathProblem.missing => l.mathMissing(arg),
    MathProblem.unexpected => l.mathUnexpected(arg),
    MathProblem.badNumber => l.mathBadNumber(arg),
    MathProblem.commaGroup => () {
        final parts = arg.split('|');
        return parts.length == 3
            ? l.mathCommaGroup(parts[0], parts[1], parts[2])
            : stored;
      }(),
    MathProblem.needsBrackets => l.mathNeedsBrackets(arg),
    MathProblem.needsNumbers =>
      l.mathNeedsNumbers(first, int.tryParse(rest) ?? 0),
    MathProblem.unknown => l.mathUnknownName(arg),
    MathProblem.inField => '$first: ${mathProblemIn(l, rest)}',
  };
}
