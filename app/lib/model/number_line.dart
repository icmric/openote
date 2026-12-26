/// A number line: what its numbers say, how it is ruled, and how both change
/// when somebody writes over one of them.
///
/// It is made of the same shapes and arrows as any other diagram. `line` says
/// which part each is: the line itself (`axis`), a `number` under it, a `point`
/// on it, the `span` between two of those, or the `value` over a point that is
/// between two numbers. On the axis, `scale` is where the numbers start and how
/// far apart they are.
library;

import 'dart:ui';

import 'models.dart';

/// How far down its box the line is, how tall that box is, and how far apart
/// two numbers are to begin with.
const kLineDown = 36.0, kLineTall = 80.0, kLineGap = 64.0;

/// The fewest and the most numbers one has.
const kLeastNumbers = 2, kMostNumbers = 41;

/// The steps there are to choose from.
const kLineSteps = [0.1, 0.25, 0.5, 1.0, 2.0, 5.0, 10.0, 100.0];

/// How the part between two points looks.
const kSpanLook = {'line': 'span', 'lineWidth': 6};

class LineScale {
  const LineScale(this.from, this.step, this.count, {this.comma = false});

  /// The first number, how much more the next one is, and how many there are.
  final double from, step;
  final int count;

  /// Whether somebody here writes 0,5 and not 0.5.
  final bool comma;

  static LineScale? of(Block axis) {
    final s = axis.content['scale'];
    if (s is! Map) return null;
    final from = s['from'], step = s['step'], n = s['n'];
    if (from is! num || step is! num || n is! num || step <= 0 || n < 1) {
      return null;
    }
    return LineScale(from.toDouble(), step.toDouble(), n.toInt(),
        comma: s['comma'] == true);
  }

  Map<String, dynamic> toJson() => {
        'from': _tidy(from),
        'step': _tidy(step),
        'n': count,
        if (comma) 'comma': true,
      };

  /// What the [tick]th number is, from 0. In between two, what is there.
  double at(double tick) => from + step * tick;

  String say(double v) {
    final s = '${_tidy(v.abs())}';
    return '${v < 0 && s != '0' ? '−' : ''}${comma ? s.replaceAll('.', ',') : s}';
  }

  LineScale copyWith({double? from, double? step, int? count, bool? comma}) =>
      LineScale(from ?? this.from, step ?? this.step, count ?? this.count,
          comma: comma ?? this.comma);

  /// The scale once the [tick]th number has been written over with [v]. Where 0
  /// is on the line it stays where it is, or else the first number does, and
  /// the rest are as far apart as that makes them. Where that would be nothing
  /// anybody counts in, they all move along instead.
  LineScale written(int tick, double v) {
    final zero = -from / step;
    final on = zero.round();
    final hold = (zero - on).abs() < 1e-6 && on >= 0 && on < count && on != tick
        ? on
        : 0;
    if (tick != hold) {
      final apart = (v - at(hold.toDouble())) / (tick - hold);
      if (apart > 0 && (apart * 100 - (apart * 100).round()).abs() < 1e-6) {
        return copyWith(step: apart, from: at(hold.toDouble()) - apart * hold);
      }
    }
    return copyWith(from: v - step * tick);
  }

  static num _tidy(double v) {
    final r = double.parse(v.toStringAsFixed(4));
    return r == r.roundToDouble() ? r.round() : r;
  }
}

/// The number [s] is, in any way people write one: −3, 0,5 or 1/2. Null for
/// anything else, such as a letter.
double? numberIn(String s) {
  final t = s.trim().replaceAll(RegExp('[−–]'), '-').replaceAll(',', '.');
  final parts = t.split('/');
  if (parts.length > 2) return null;
  final a = double.tryParse(parts.first.trim());
  final b = parts.length == 1 ? 1.0 : double.tryParse(parts.last.trim());
  if (a == null || b == null || b == 0) return null;
  final v = a / b;
  return v.isFinite && v.abs() < 1e9 ? v : null;
}

/// The line itself, in hundredths of a box [wide] across and [tall] down: an
/// arrowhead at each end and a mark for each of [count] numbers.
List<List<double>> numberLinePath(double wide, double tall, int count) {
  double x(double v) => v / wide * 100;
  double y(double v) => v / tall * 100;
  const mid = kLineDown;
  return [
    [0, y(mid), 100, y(mid)],
    [x(wide - 8), y(mid - 7), 100, y(mid), x(wide - 8), y(mid + 7)],
    [x(8), y(mid - 7), 0, y(mid), x(8), y(mid + 7)],
    for (var i = 1; i <= count; i++)
      [100 * i / (count + 1), y(mid - 6), 100 * i / (count + 1), y(mid + 6)],
  ];
}

/// Where the number under the line at [x] goes. [line] is the line's box.
Rect numberBox(Rect line, double x, Size size) => Rect.fromCenter(
    center: Offset(x, line.top + kLineDown + 24),
    width: size.width,
    height: size.height);
