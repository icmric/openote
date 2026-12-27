/// A chart: numbers in rows and columns, and which way they are drawn.
///
/// ```jsonc
/// "content": {
///   "kind": "bar",
///   "cells": [["", "Score"], ["Maths", "82"]],   // its OWN copy, always
///   "table": "0198…",                            // the table it follows
///   "title": "Term 2",
///   "xTitle": "Subject", "yTitle": "Score",      // else what the table says
///   "colors": {"Maths": "rose"}                  // of one part, by its name
/// }
/// ```
///
/// The cells are the same shape as a table's ([TableData]). While the table
/// named is on the page they are kept the same as it; once it is gone the
/// chart is what it last was.
library;

import 'dart:math' as math;

import 'diagram_kinds.dart' show AnyDiagram;
import 'inline_atom.dart' show TableData;
import 'models.dart';
import 'page_stats.dart' show plainTextOf;

/// The names are stored: never change one once released.
enum ChartKind implements AnyDiagram {
  bar,
  line,
  pie,
  scatter,
  stacked,
  area,
  histogram,
  box,
  radar,
  heatmap,
  treemap,
  sankey,
  pyramid,
  funnel,
  gantt;

  static ChartKind of(Object? wire) => values.asNameMap()[wire] ?? bar;
}

/// The colours of a chart, in order: neighbours tell apart in both themes, and
/// for somebody who does not see every colour. Worked out, not chosen by eye;
/// do not reorder.
const List<String> kChartColours = [
  'ink', 'fern', 'orchid', 'brass', 'rose', 'lime', 'sky', 'coral', //
];

/// The colours of a chart that starts with [first], in the same order: the
/// list is a ring, so what is next to what stays the same.
List<String> chartColours(Object? first) {
  final i = first is String ? kChartColours.indexOf(first) : -1;
  return i <= 0
      ? kChartColours
      : [...kChartColours.skip(i), ...kChartColours.take(i)];
}

/// [col] is the column of the table it is, and [comma] how that writes a number.
typedef Series = ({String name, List<double?> values, int col, bool comma});

/// The numbers in a table, and the words beside them.
class ChartData {
  const ChartData(this.labels, this.series, this.numbers,
      {this.before = '', this.after = '', this.across = '', this.rowOf = const []});

  /// What is written over [labels].
  final String across;

  /// The row of the table each of [labels] is in.
  final List<int> rowOf;

  /// One for each row.
  final List<String> labels;

  /// The columns drawn against [labels].
  final List<Series> series;

  /// Every column of numbers, one used for the labels included.
  final List<Series> numbers;

  /// What every number has in front and behind: a currency, a percent sign.
  final String before, after;

  int get rows => labels.length;
  bool get isEmpty => rows == 0 || series.isEmpty;

  static ChartData of(List<List<String>> raw) {
    final rows = [
      for (final (i, r) in raw.indexed)
        if (r.any((c) => c.trim().isNotEmpty)) i
    ];
    final cells = [
      for (final i in rows) [for (final c in raw[i]) _plain(c)]
    ];
    if (cells.isEmpty) return const ChartData([], [], []);
    final cols = cells.fold(0, (m, r) => math.max(m, r.length));
    String at(int r, int c) => c < cells[r].length ? cells[r][c] : '';

    // Which columns hold numbers, leaving the first row out: it may be names.
    final comma = List.filled(cols, false);
    bool numeric(int c, int from) {
      var yes = 0, no = 0;
      for (var r = from; r < cells.length; r++) {
        final t = at(r, c);
        if (t.isEmpty) continue;
        numberIn(t, comma: comma[c]) == null ? no++ : yes++;
      }
      return yes > 0 && yes >= no;
    }

    for (var c = 0; c < cols; c++) {
      comma[c] = _usesComma([for (var r = 0; r < cells.length; r++) at(r, c)]);
    }
    final rest = cells.length > 1 ? 1 : 0;
    var number = [
      for (var c = 0; c < cols; c++)
        if (numeric(c, rest)) c
    ];
    // The first row is names when it has none of the numbers, or when only
    // its corner is empty: a row of years over their columns.
    final header = cells.length > 1 &&
        (number.isEmpty ||
            number.every(
                (c) => numberIn(at(0, c), comma: comma[c]) == null) ||
            (at(0, 0).isEmpty && !number.contains(0)));
    if (!header) {
      number = [
        for (var c = 0; c < cols; c++)
          if (numeric(c, 0)) c
      ];
    }
    final first = header ? 1 : 0;
    final n = cells.length - first;

    int? labelCol;
    for (var c = 0; c < cols && labelCol == null; c++) {
      if (number.contains(c)) continue;
      for (var r = first; r < cells.length; r++) {
        if (at(r, c).isNotEmpty) labelCol = c;
      }
    }
    Series column(int c) => (
          name: header ? at(0, c) : '',
          values: [
            for (var r = first; r < cells.length; r++)
              numberIn(at(r, c), comma: comma[c])
          ],
          col: c,
          comma: comma[c],
        );
    final numbers = [for (final c in number) column(c)];
    var drawn = number;
    if (labelCol == null && number.length > 1 && _steps(numbers.first.values)) {
      // Years, or 1 2 3: what the others are drawn against.
      labelCol = number.first;
      drawn = number.sublist(1);
    }
    String shared(String Function(String) part) {
      final all = {
        for (final c in drawn)
          for (var r = first; r < cells.length; r++)
            if (numberIn(at(r, c), comma: comma[c]) != null) part(at(r, c))
      };
      return all.length == 1 ? all.single : '';
    }

    return ChartData(
      [
        for (var r = 0; r < n; r++)
          labelCol == null ? '${r + 1}' : at(r + first, labelCol)
      ],
      [for (final c in drawn) column(c)],
      numbers,
      across: header && labelCol != null ? at(0, labelCol) : '',
      rowOf: rows.sublist(first),
      before: shared((t) => _before.firstMatch(t)?.group(1) ?? ''),
      after: shared((t) => _after.firstMatch(t)?.group(1) ?? ''),
    );
  }

  static bool _steps(List<double?> v) {
    if (v.length < 2 || v.contains(null)) return false;
    for (var i = 1; i < v.length; i++) {
      if (v[i]! <= v[i - 1]!) return false;
    }
    return true;
  }

  static final _before = RegExp(r'^[-−–]?\s*([$€£¥₹₩₽])');
  static final _after = RegExp(r'\d\s*(%|°C|°F|°|[$€£¥₹₩₽])$');

  /// Written the way half the world does, 1.234,5, in any of a column.
  static bool _usesComma(List<String> cells) => cells.any((c) =>
      RegExp(r'^\D*\d{1,3}(\.\d{3})+,\d+\D*$').hasMatch(c) ||
      RegExp(r'^\D*\d+,(\d{1,2}|\d{4,})\D*$').hasMatch(c));

  static String _plain(String cell) {
    final t = cell.trim();
    return t.isEmpty || _bare.hasMatch(t) ? t : plainTextOf(t).trim();
  }

  static final _bare = RegExp(r'^[\w .,%$€£¥+-]*$');
}

/// The number a cell holds, or null when it is blank or words. A unit is
/// allowed only where it cannot be anything else: a currency, a percent sign,
/// degrees.
double? numberIn(String cell, {bool comma = false}) {
  final t = cell.trim();
  if (t.isEmpty || t.length > 40) return null;
  final m = _number.firstMatch(t);
  if (m == null) return null;
  var digits = m.group(2)!.replaceAll(RegExp(r"[\s\u00a0\u202f'’]"), '');
  if (comma) {
    digits = digits.replaceAll('.', '').replaceAll(',', '.');
  } else {
    digits = digits.replaceAll(',', '');
  }
  final v = double.tryParse('$digits${m.group(3) ?? ''}');
  // Past any use, and past what its square can be held in.
  if (v == null || !(v.abs() < 1e100)) return null;
  final minus = m.group(1)!.contains(RegExp('[-−–]')) ||
      t.startsWith('(') && t.endsWith(')');
  return minus ? -v : v;
}

/// [cell] with [v] for its number, and what is round the number as it was.
String withNumber(String cell, double v, {bool comma = false}) {
  final t = ChartData._plain(cell);
  final m = _number.firstMatch(t);
  final sign = (m?.group(1) ?? '').replaceAll(RegExp(r'[+\-−–\s]'), '');
  final after = RegExp(r'(\s*(?:%|°C|°F|°|[$€£¥₹₩₽]))\)?$').firstMatch(t)?.group(1) ?? '';
  var n = numberText(v.abs(), most: comma ? 2 : 10);
  if (comma) n = n.replaceAll('.', ',');
  return '${v < 0 && n != '0' ? '-' : ''}$sign$n$after';
}

/// [v] as a cell holds it, with no more than [most] places.
String numberText(double v, {int most = 10}) {
  final t = v.toStringAsFixed(most);
  return t.contains('.') ? t.replaceFirst(RegExp(r'\.?0+$'), '') : t;
}

final _number = RegExp(
    r"^\(?([+\-−–]?\s*[$€£¥₹₩₽]?\s*[+\-−–]?)\s*"
    r"(\d[\d.,\s\u00a0\u202f'’]*|\.\d+)([eE][+-]?\d+)?"
    r"\s*(?:%|°C|°F|°|[$€£¥₹₩₽])?\)?$");

/// The kinds [cells] can be drawn as, the likeliest first. Empty when there
/// are no numbers to draw.
List<ChartKind> chartsFor(List<List<String>> cells) {
  // from, to, how much
  final d = ChartData.of(cells);
  final plan = [if (tasksIn(cells).dated) ChartKind.gantt];
  if (d.isEmpty) return plan;
  final one = d.series.length == 1;
  final values = [
    for (final s in d.series)
      for (final v in s.values)
        if (v != null) v
  ];
  // A part of a whole cannot be less than nothing.
  final parts = values.every((v) => v >= 0) && values.any((v) => v > 0);
  final many = values.length > 1;
  return [
    ...plan,
    ChartKind.bar,
    if (many) ChartKind.line,
    if (one && parts && many) ChartKind.pie,
    if (d.numbers.length > 1 && d.rows > 1) ChartKind.scatter,
    if (!one && parts) ChartKind.stacked,
    if (many) ChartKind.area,
    if (one && d.rows > 4) ChartKind.histogram,
    if (d.rows > 3) ChartKind.box,
    if (d.rows > 2 && parts) ChartKind.radar,
    if (!one && d.rows > 1) ChartKind.heatmap,
    if (one && parts && many) ChartKind.treemap,
    if (flowsIn(cells).length > 1) ChartKind.sankey,
    if (one && parts && many) ChartKind.pyramid,
    if (one && parts && many) ChartKind.funnel,
  ];
}

typedef Flow = ({String from, String to, double much});

/// Rows of "from, to, how much". Empty when the cells are not that.
List<Flow> flowsIn(List<List<String>> cells) {
  final out = <Flow>[];
  for (final (i, r) in cells.indexed) {
    if (r.length < 3 || r.every((c) => c.trim().isEmpty)) continue;
    final from = ChartData._plain(r[0]), to = ChartData._plain(r[1]);
    final much = numberIn(r[2], comma: ChartData._usesComma([r[2]]));
    if (much == null && i == 0) continue; // names over the columns
    if (from.isEmpty ||
        to.isEmpty ||
        from == to ||
        much == null ||
        numberIn(from) != null ||
        numberIn(to) != null) {
      return const [];
    }
    if (much > 0) out.add((from: from, to: to, much: much));
  }
  return out;
}

/// One line of a plan of work: when it starts and ends, in days, or neither for
/// the name of the part of it that the lines under it are. [row] is the row of
/// the table that says so.
typedef Task = ({String name, double? start, double? end, int row});

/// Rows of "what, start, how long". The start is a number or a day written
/// `2026-02-28`, and then how long is in days, or is the last day. Any other
/// way of writing a day could be read as two different ones, so is not read.
({List<Task> tasks, bool dated}) tasksIn(List<List<String>> cells) {
  final out = <Task>[];
  bool? dated;
  for (final (i, r) in cells.indexed) {
    if (r.every((c) => c.trim().isEmpty)) continue;
    String at(int c) => c < r.length ? ChartData._plain(r[c]) : '';
    final day = dayIn(at(1)), last = dayIn(at(2));
    final from = day ?? numberIn(at(1), comma: ChartData._usesComma([at(1)]));
    final many = numberIn(at(2), comma: ChartData._usesComma([at(2)]));
    if (from == null) {
      final bare = at(1).isEmpty && at(2).isEmpty;
      if (bare && at(0).isNotEmpty) {
        out.add((name: at(0), start: null, end: null, row: i));
      } else if (i > 0) {
        return const (tasks: [], dated: false);
      }
      continue; // Names over the columns.
    }
    dated ??= day != null;
    if (dated != (day != null)) return const (tasks: [], dated: false);
    final end = last != null && dated
        ? last + (last == last.roundToDouble() ? 1 : 0)
        : from + (many ?? 0);
    out.add((name: at(0), start: from, end: math.max(from, end), row: i));
  }
  if (dated == null) return const (tasks: [], dated: false);
  return (tasks: out, dated: dated);
}

final _day = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2}))?$');

/// The day [t] says, counted from the first of 1970, or null.
double? dayIn(String t) {
  final m = _day.firstMatch(t.trim());
  if (m == null) return null;
  int n(int i) => int.parse(m.group(i) ?? '0');
  final at = DateTime.utc(n(1), n(2), n(3), n(4), n(5));
  if (at.month != n(2) || at.day != n(3)) return null; // The 31st of June.
  return at.millisecondsSinceEpoch / Duration.millisecondsPerDay;
}

/// [day] as a cell holds it, which [dayIn] reads.
String dayText(double day) {
  final t = dayAt((day * 1440).round() / 1440).toIso8601String();
  return t.substring(0, t.startsWith('00:00', 11) ? 10 : 16);
}

DateTime dayAt(double day) => DateTime.fromMillisecondsSinceEpoch(
    (day * Duration.millisecondsPerDay).round(),
    isUtc: true);

/// The rows a piece of writing holds, when every line of it is a name and a
/// number: "Maths: 82", "Maths 82", or cells with tabs between. Null when any
/// line is something else.
List<List<String>>? cellsInText(String text) {
  final lines = [
    for (final l in text.split('\n'))
      if (l.trim().isNotEmpty) l
  ];
  if (lines.length < 2 || lines.length > 500) return null;
  final out = <List<String>>[];
  for (final l in lines) {
    if (l.contains('\t')) {
      out.add([for (final c in l.split('\t')) c.trim()]);
      continue;
    }
    final t = l.replaceFirst(_marker, '').trim();
    final m = _named.firstMatch(t);
    if (m == null || numberIn(m.group(2)!) == null) return null;
    out.add([m.group(1)!.trim(), m.group(2)!.trim()]);
  }
  final d = ChartData.of(out);
  return d.isEmpty ? null : out;
}

final _marker = RegExp(r'^\s*(?:[-*+•]|\d+[.)])\s+(?:\[[ xX]\]\s+)?');
final _named = RegExp(
    r'^(.*?[^\s\d:=,;–—-])\s*(?::|=|,|;|–|—|\s-\s|\s)\s*([-−+($€£¥]*\d[^A-Za-z]*)$');

ChartData chartData(Block b) => ChartData.of(TableData.from(b.content).cells);

/// What a new chart of [kind] starts with, when it is not made from anything:
/// numbers to type over, and [row] and [column] to name them by.
List<List<String>> chartStarter(
    ChartKind kind, String Function(int) row, String Function(int) column) {
  List<List<String>> table(List<List<num>> v) => [
        ['', for (var c = 0; c < v.first.length; c++) column(c + 1)],
        for (final (r, line) in v.indexed)
          [row(r + 1), for (final n in line) '$n'],
      ];
  return switch (kind) {
    ChartKind.bar || ChartKind.treemap => table([[8], [12], [5], [9]]),
    ChartKind.pie => table([[45], [30], [25]]),
    ChartKind.line || ChartKind.area => table([[4, 2], [7, 5], [6, 8], [10, 9]]),
    ChartKind.stacked => table([[4, 3, 2], [5, 4, 3], [3, 5, 4]]),
    ChartKind.scatter => [
        ['x', 'y'],
        for (final (x, y) in [(3, 2), (1, 1), (4, 5), (2, 2.5), (6, 6), (5, 4.5)])
          ['$x', '$y'],
      ],
    ChartKind.histogram => [
        [column(1)],
        for (final v in [3, 5, 6, 6, 7, 7, 8, 8, 8, 9, 9, 10, 11, 13]) ['$v'],
      ],
    ChartKind.box => [
        [column(1), column(2), column(3)],
        for (final r in [[4, 6, 5], [6, 7, 8], [7, 9, 9], [8, 10, 12], [11, 14, 13]])
          [for (final v in r) '$v'],
      ],
    ChartKind.radar => table([[4, 3], [3, 5], [5, 4], [2, 4], [4, 2]]),
    ChartKind.heatmap => table([[1, 4, 7, 3], [2, 6, 9, 5], [1, 3, 5, 2]]),
    ChartKind.sankey => [
        for (final (a, b, v) in [(1, 3, 5), (1, 4, 3), (2, 4, 4), (2, 5, 2)])
          [row(a), row(b), '$v'],
      ],
    ChartKind.pyramid => table([[1], [2], [3], [4]]),
    ChartKind.funnel => table([[100], [60], [35], [12]]),
    ChartKind.gantt => [
        for (final (i, (from, long)) in const [(0, 3), (2, 4), (5, 3), (8, 2)].indexed)
          [row(i + 1), '$from', '$long'],
      ],
  };
}

/// Whether [k] has two axes to write along.
bool hasAxes(ChartKind k) => const {
      ChartKind.bar, ChartKind.stacked, ChartKind.line, ChartKind.area, //
      ChartKind.scatter, ChartKind.histogram, ChartKind.box, ChartKind.heatmap,
    }.contains(k);

/// What is written along a chart's axes: what somebody typed there, or what
/// the table says.
({String across, String up}) axisTitles(
        Map<String, dynamic> content, ChartData d) =>
    (
      across: '${content['xTitle'] ?? d.across}'.trim(),
      up: '${content['yTitle'] ?? (d.series.length == 1 ? d.series.single.name : '')}'
          .trim(),
    );

/// The colours of one part each that [content] has, by the part's name.
Map<String, String> partColours(Map<String, dynamic> content) => {
      if (content['colors'] case final Map m)
        for (final e in m.entries) '${e.key}': '${e.value}'
    };

/// A part that has been given another name keeps its colour: [content]'s
/// colours, once [was] says [now].
void carryColours(Map<String, dynamic> content, List<List<String>> was,
    List<List<String>> now) {
  final colours = partColours(content);
  if (colours.isEmpty || was.length != now.length) return;
  final names = {for (final r in now) for (final c in r) ChartData._plain(c)};
  var changed = false;
  for (final (r, row) in was.indexed) {
    if (row.length != now[r].length) return;
    for (final (c, cell) in row.indexed) {
      final old = ChartData._plain(cell), to = ChartData._plain(now[r][c]);
      if (old == to || to.isEmpty || names.contains(old)) continue;
      if (colours.remove(old) case final colour?) {
        colours[to] = colour;
        changed = true;
      }
    }
  }
  if (changed) content['colors'] = colours;
}
