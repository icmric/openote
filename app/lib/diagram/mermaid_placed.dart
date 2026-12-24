/// Mermaid whose words say where things go: who says what in which order, what
/// happened when, which square a thing is in.
///
/// These are put in their places here and not lined up by their arrows. How
/// big words will be is judged and not measured: a shape grows for its words,
/// so it only has to be near enough for nothing to touch.
part of 'mermaid.dart';

/// About how wide the longest line of [s] is.
double _wide(String s, [double px = kFlowFontPx]) {
  var most = 0.0;
  for (final line in s.replaceAll(RegExp(r'\*\*?'), '').split('\n')) {
    var w = 0.0;
    for (final c in line.runes) {
      w += c > 0x2e7f
          ? 1.02
          : c == 32 || 'iljtfrI.,:;!|()[]\''.runes.contains(c)
              ? .36
              : c == 109 || c == 119 || c == 77 || c == 87
                  ? .9
                  : c >= 65 && c <= 90
                      ? .72
                      : .59;
    }
    if (w > most) most = w;
  }
  return most * px;
}

/// About how tall [s] is, written in lines [room] wide.
double _tall(String s, double room) {
  var lines = 0;
  for (final line in s.split('\n')) {
    lines += math.max(1, (_wide(line) * 1.12 / math.max(12, room)).ceil());
  }
  return lines * kFlowFontPx * kFlowLineHeight;
}

/// A box for [s] no wider than [most].
Size _boxFor(String s, {double least = 100, double most = 200}) {
  final w = (_wide(s) + 32).clamp(least, most).roundToDouble();
  return Size(w, (_tall(s, w - 24) + 22).ceilToDouble());
}

final _note = RegExp(r'^acc(Title|Descr)\b');
const _bold = '**';

/// [s] in bold, a line at a time, as Markdown has it.
String _strong(String s) => [
      for (final l in s.split('\n')) l.trim().isEmpty ? l : '$_bold$l$_bold'
    ].join('\n');

// ── Sequence ─────────────────────────────────────────────────────────────

class _Sequence {
  final made = _Made();

  /// Those in it, from the left, and how each looks.
  final who = <String>[];
  final kinds = <String, String>{};

  /// What happens, a line at a time: who it is between, and what makes it once
  /// it is known where they stand.
  final steps = <({List<String> on, double wide, double tall, void Function(double) put})>[];
  final starts = <String, int>{}, ends = <String, int>{};
  final x = <String, double>{};

  static final _id = r'((?:(?!--?[>x)|/\\]|<<|->)[^:;,+\n])+?)';
  static final _said1 = RegExp('^$_id\\s*'
      r'(<<-->>|<<->>|-->>|->>|-->|->|--x|-x|--\)|-\))'
      '\\s*([+-]?)\\s*$_id\\s*(?::(.*))?\$');

  void person(String id) {
    if (id.isEmpty) throw const _NotRead();
    if (who.contains(id)) return;
    if (who.length >= 60) throw const _NotRead();
    who.add(id);
    made.shape(id);
  }

  DiagramPlan read(List<String> lines) {
    // What is open: a box round people, or a part of what is said.
    final open = <({String what, String said, int from, Set<String> on, List<(int, String)> parts})>[];
    final boxes = <({String said, String? color, List<String> of})>[];
    final parts = <({String what, String said, int from, int to, Set<String> on, List<(int, String)> parts, int deep})>[];
    final busy = <String, List<int>>{};
    final bars = <({String of, int from, int to, int deep})>[];
    double? number;
    var count = 0.0, by = 1.0;
    var title = '';

    void met(Iterable<String> ids) {
      for (final o in open) {
        o.on.addAll(ids);
      }
    }

    void rest(String id, {bool at = false}) {
      final b = busy[id];
      if (b == null || b.isEmpty) throw const _NotRead();
      final from = b.removeLast();
      bars.add((of: id, from: from, to: steps.length - 1, deep: b.length));
    }

    for (final raw in lines) {
      final s = raw.trim().replaceFirst(RegExp(r'\s*;$'), '');
      if (s.isEmpty || _note.hasMatch(s)) continue;
      final word = RegExp(r'^[a-zA-Z_]+').stringMatch(s) ?? '';
      final after = s.substring(word.length).trim();
      final said = _said1.firstMatch(s);
      if (said != null) {
        final a = said[1]!.trim(), b = said[4]!.trim();
        person(a);
        person(b);
        met([a, b]);
        if (number != null) count += number == count ? 0 : by;
        final words = [
          if (number != null) '${count == count.roundToDouble() ? count.round() : count}:',
          _said(said[5] ?? ''),
        ].where((t) => t.isNotEmpty).join(' ');
        if (number != null) number = double.nan;
        final how = said[2]!;
        if (said[3] == '+') (busy[b] ??= []).add(steps.length);
        final deepA = busy[a]?.length ?? 0, deepB = busy[b]?.length ?? 0;
        final self = a == b;
        final w = _wide(words), room = math.min(w, kFlowLabelWidth);
        steps.add((
          on: [a, b],
          wide: self ? room + 60 : room + 74,
          tall: math.max(self ? 34.0 : 0.0,
                  words.isEmpty ? 14.0 : _tall(words, kFlowLabelWidth)) +
              22,
          put: (y) => _arrow(a, b, y, words, how, deepA, deepB),
        ));
        if (steps.length > _kMost) throw const _NotRead();
        if (said[3] == '-') rest(a);
        continue;
      }
      switch (word) {
        case 'participant' || 'actor' || 'create':
          final new_ = word == 'create';
          final m = RegExp(r'^(?:(participant|actor)\s+)?(.+?)\s*(@\{.*\})?(?:\s+as\s+(.+))?$')
              .firstMatch(after);
          if (m == null) throw const _NotRead();
          final id = m[2]!.trim(), kind = m[1] ?? word;
          person(id);
          kinds[id] = RegExp(r'"?type"?\s*:\s*"?(\w+)').firstMatch(m[3] ?? '')?[1] ?? kind;
          final alias = m[4] ??
              RegExp(r'"?alias"?\s*:\s*"([^"]*)"').firstMatch(m[3] ?? '')?[1];
          if (alias != null) made.words[made.ids[id]!] = _said(alias);
          if (new_) starts[id] = steps.length;
          if (open.lastOrNull case (what: 'box', said: _, from: _, :final on, parts: _)) on.add(id);
        case 'destroy':
          person(after);
          ends[after] = steps.length;
        case 'activate':
          person(after);
          (busy[after] ??= []).add(math.max(0, steps.length - 1));
        case 'deactivate':
          rest(after);
        case 'autonumber':
          if (after == 'off') {
            number = null;
          } else {
            final n = [for (final t in after.split(RegExp(r'\s+'))) double.tryParse(t)];
            count = n.firstOrNull ?? count + 1;
            by = n.length > 1 ? n[1] ?? 1 : by;
            number = count;
          }
        case 'title':
          title = _said(after.replaceFirst(RegExp(r'^:\s*'), ''));
        case 'link' || 'links' || 'properties' || 'details':
          break;
        case 'Note' || 'note': // stays-english: Mermaid's own word
          final m = RegExp(r'^(right of|left of|over)\s+([^:]+?)\s*:(.*)$', caseSensitive: false)
              .firstMatch(after);
          if (m == null) throw const _NotRead();
          final on = [for (final t in m[2]!.split(',')) t.trim()];
          on.forEach(person);
          met(on);
          final words = _said(m[3]!), side = m[1]!.toLowerCase();
          final box = _boxFor(words, least: 90, most: on.length > 1 ? 260 : 180);
          steps.add((
            on: on,
            wide: side == 'over' ? (on.length > 1 ? box.width - 40 : 0) : box.width + 16,
            tall: box.height + 14,
            put: (y) => _jot(on, side, y, words, box),
          ));
        case 'box':
          final m = RegExp(r'^(rgba?\([^)]*\)|#[0-9a-fA-F]{3,8}\b|transparent\b|\w+)?\s*(.*)$').firstMatch(after)!;
          final tint = m[1] == null ? null : hexOf(m[1]!, 1);
          final plain = tint == null && m[1] != 'transparent';
          open.add((what: 'box', said: _said(plain ? after : m[2]!), from: boxes.length, on: {}, parts: const []));
          boxes.add((said: open.last.said, color: tint, of: []));
        case 'loop' || 'alt' || 'opt' || 'par' || 'par_over' || 'critical' || 'break' || 'rect':
          open.add((what: word, said: after, from: steps.length, on: {}, parts: []));
          if (word != 'rect') _gap(26);
        case 'else' || 'and' || 'option':
          final o = open.lastOrNull;
          if (o == null || o.what == 'box' || o.what == 'rect') throw const _NotRead();
          o.parts.add((steps.length, _said(after)));
          _gap(after.isEmpty ? 12 : 28);
        case 'end' when after.isEmpty:
          if (open.isEmpty) throw const _NotRead();
          final o = open.removeLast();
          if (o.what == 'box') {
            boxes[o.from].of.addAll(o.on);
          } else {
            parts.add((
              what: o.what, said: o.said, from: o.from, to: steps.length, //
              on: o.on, parts: o.parts, deep: open.length,
            ));
            _gap(10);
          }
        default:
          throw const _NotRead();
      }
    }
    if (open.isNotEmpty || who.isEmpty) throw const _NotRead();
    for (final MapEntry(key: id, value: b) in busy.entries) {
      while (b.isNotEmpty) {
        bars.add((of: id, from: b.removeLast(), to: steps.length - 1, deep: b.length));
      }
    }

    // Across: as far apart as what is said between them is long.
    final wide = [
      for (final id in who)
        (_wide(_wordsOf(id)) + 28).clamp(110.0, 200.0).roundToDouble()
    ];
    final head = [
      for (final (i, id) in who.indexed)
        _tall(_wordsOf(id), wide[i] - 24) + (_isBox(id) ? 24 : 66)
    ].reduce(math.max).ceilToDouble();
    final at = List.filled(who.length, wide.first / 2);
    for (var i = 1; i < who.length; i++) {
      at[i] = at[i - 1] + (wide[i - 1] + wide[i]) / 2 + 36;
      for (final s in steps) {
        if (s.on.isEmpty) continue;
        final on = [for (final id in s.on) who.indexOf(id)]..sort();
        final next = on.last + (on.first == on.last ? 1 : 0);
        if (next == i && on.first < i) {
          at[i] = math.max(at[i], at[on.first] + s.wide + 16);
        }
      }
    }
    for (final (i, id) in who.indexed) {
      x[id] = at[i];
    }

    // Down: one thing after another.
    final ys = <double>[];
    var y = head + 14;
    for (final (i, s) in steps.indexed) {
      // Somebody who only now comes in has a box to be put here.
      if (starts.containsValue(i)) y += head / 2;
      y += s.tall / 2;
      ys.add(y);
      y += s.tall / 2;
      if (starts.containsValue(i)) y += head / 2;
    }
    final bottom = y + 18;
    double yOf(int i) => ys.isEmpty ? head + 14 : ys[i.clamp(0, ys.length - 1)];
    double topOf(int i) => i < ys.length ? ys[i] - steps[i].tall / 2 : bottom - 18;

    for (final (i, id) in who.indexed) {
      final n = made.ids[id]!, kind = kinds[id];
      final top = starts[id] == null ? 0.0 : yOf(starts[id]!) - head / 2;
      final end = ends[id] == null ? bottom : yOf(ends[id]!) + 4;
      made
        ..kinds[n] = kind == 'database' ? FlowShape.data : FlowShape.step
        ..colours[n] = kPlacedColours[i % kPlacedColours.length]
        ..boxes[n] = Rect.fromLTRB(x[id]! - wide[i] / 2, top, x[id]! + wide[i] / 2,
            math.max(end, top + head + 20))
        ..extras[n] = {
          'layout': kLifelineLayout,
          'stem': head,
          if (!_isBox(id)) ...{
            'path': _figure(kind!, wide[i], head),
            'valign': 'bottom',
            'pad': [4, 3],
          },
        };
      if (ends[id] != null) {
        _sign('$id gone', const [[0, 0, 100, 100], [100, 0, 0, 100]],
            Rect.fromCenter(center: Offset(x[id]!, end), width: 16, height: 16), 'coral');
      }
    }
    for (final (i, b) in bars.indexed) {
      final n = made.shape('busy $i', kind: FlowShape.step, said: '');
      made
        ..colours[n] = made.colours[made.ids[b.of]!]
        ..boxes[n] = Rect.fromLTRB(x[b.of]! - 5 + b.deep * 4, yOf(b.from),
            x[b.of]! + 5 + b.deep * 4, math.max(yOf(b.to), yOf(b.from) + 14))
        ..extras[n] = const {'layout': kPlacedLayout, 'radius': 2};
    }
    for (final (i, s) in steps.indexed) {
      s.put(ys[i]);
    }
    // What goes round the others stands behind them.
    for (final (i, b) in boxes.indexed) {
      if (b.of.isEmpty) continue;
      final on = [for (final id in b.of) who.indexOf(id)]..sort();
      final n = made.shape('box $i', kind: FlowShape.frame, said: b.said);
      made
        ..colours[n] = ''
        ..boxes[n] = Rect.fromLTRB(at[on.first] - wide[on.first] / 2 - 12, b.said.isEmpty ? -12 : -34,
            at[on.last] + wide[on.last] / 2 + 12, bottom + 10)
        ..extras[n] = {
          'layout': kPlacedLayout,
          'align': 'center',
          if (b.color case final c?) ...{'fill': c, 'fillAlpha': .16, 'lineWidth': 0},
        };
    }
    parts.sort((a, b) => a.deep.compareTo(b.deep));
    for (final (i, p) in parts.indexed) {
      final on = [
        for (final id in p.on.isEmpty ? who : p.on) (x[id]!, wide[who.indexOf(id)])
      ]..sort((a, b) => a.$1.compareTo(b.$1));
      final deep = p.deep * 8.0;
      final r = Rect.fromLTRB(on.first.$1 - on.first.$2 / 2 - 14 + deep, topOf(p.from) - 2,
          on.last.$1 + on.last.$2 / 2 + 14 - deep, topOf(p.to) + 6);
      final tint = p.what == 'rect' ? hexOf(p.said.trim(), 1) : null;
      final n = made.shape('part $i',
          kind: FlowShape.frame,
          said: p.what == 'rect'
              ? ''
              : '$_bold${p.what.replaceFirst('_over', '')}$_bold ${_said(p.said)}'.trim());
      made
        ..colours[n] = ''
        ..boxes[n] = r
        ..extras[n] = {
          'layout': kPlacedLayout,
          'radius': 4,
          if (p.what == 'rect') ...{
            'lineWidth': 0,
            'fill': tint ?? 'soft',
            'fillAlpha': tint == null ? .1 : .3,
          },
        };
      for (final (j, (from, said)) in p.parts.indexed) {
        final top = topOf(from) + 1;
        _sign('part $i $j', const [[0, 0, 100, 0]],
            Rect.fromLTWH(r.left, top, r.width, 26), '',
            said: said, look: const {'dash': true, 'align': 'left', 'valign': 'top', 'pad': [10, 5]});
      }
    }
    final plan = made.plan(DiagramLayout.down);
    return title.isEmpty ? plan : plan.titled(title);
  }

  String _wordsOf(String id) => made.words[made.ids[id]!];

  bool _isBox(String id) =>
      const {'participant', 'database', 'collections', 'queue', null}.contains(kinds[id]);

  void _gap(double tall) =>
      steps.add((on: const [], wide: 0, tall: tall, put: (_) {}));

  /// A sign made of [lines].
  void _sign(String id, List<List<double>> lines, Rect r, String? color,
      {String said = '', Map<String, dynamic> look = const {}}) {
    final n = made.shape(id, kind: FlowShape.step, said: said);
    made
      ..colours[n] = color
      ..boxes[n] = r
      ..extras[n] = {'layout': kPlacedLayout, 'path': lines, 'fill': 'none', ...look};
  }

  /// Where [y] is on the line of [id], [off] from the middle of it.
  Offset _on(String id, double y, double off) {
    final r = made.boxes[made.ids[id]!]!;
    return Offset(.5 + off / r.width, (y - r.top) / r.height);
  }

  void _arrow(String a, String b, double y, String words, String how, int deepA, int deepB) {
    final from = made.ids[a]!, to = made.ids[b]!;
    final back = how.contains('--');
    final (start, end) = switch (how.replaceAll('--', '-')) {
      '<<->>' => (FlowTip.arrow, FlowTip.arrow),
      '->' => (FlowTip.none, FlowTip.none),
      '-x' => (FlowTip.none, FlowTip.cross),
      '-)' => (FlowTip.none, FlowTip.open),
      _ => (FlowTip.none, FlowTip.arrow),
    };
    final ends = _ends(start, end);
    if (a == b) {
      final off = deepA > 0 ? 5.0 + (deepA - 1) * 4 : 0.0;
      made.arrows.add(PlanArrow(from, to,
          words: words,
          leavesAt: _on(a, y - 11, off),
          arrivesAt: _on(a, y + 11, off),
          leaves: FlowSide.right,
          arrives: FlowSide.right,
          route: 'elbow',
          heads: ends.heads ?? 'end',
          dashed: back,
          // Its words are beside it: there is no room for them on it.
          extra: {
            ...?ends.extra,
            'label': [.5, math.min(_wide(words), kFlowLabelWidth) / 2 + 12, 0],
          }));
      return;
    }
    // From the edge of somebody busy, not the middle of them.
    final right = x[b]! > x[a]! ? 1 : -1;
    double off(int deep, int way) =>
        deep == 0 ? 0 : way > 0 ? 5.0 + (deep - 1) * 4 : -5.0;
    made.arrows.add(PlanArrow(from, to,
        words: words,
        leavesAt: _on(a, y, off(deepA, right)),
        arrivesAt: starts[b] != null && made.boxes[to]!.top + (made.extras[to]!['stem'] as double) > y
            // To the box of somebody who comes in with it.
            ? _on(b, y, -right * made.boxes[to]!.width / 2)
            : _on(b, y, off(deepB, -right)),
        route: 'straight',
        heads: ends.heads ?? 'end',
        dashed: back,
        extra: ends.extra));
  }

  void _jot(List<String> on, String side, double y, String words, Size box) {
    final xs = [for (final id in on) x[id]!]..sort();
    final w = math.max(box.width, xs.length > 1 ? xs.last - xs.first + 50 : 0.0);
    final left = switch (side) {
      'right of' => xs.last + 12,
      'left of' => xs.first - 12 - w,
      _ => (xs.first + xs.last) / 2 - w / 2,
    };
    final n = made.shape('note ${made.kinds.length}', kind: FlowShape.step, said: words);
    made
      ..colours[n] = 'brass'
      ..boxes[n] = Rect.fromLTWH(left, y - box.height / 2, w, box.height)
      ..extras[n] = const {'layout': kPlacedLayout, 'radius': 2};
  }

  /// The sign for a [kind] of somebody, over their name in a head [h] tall.
  static List<List<double>> _figure(String kind, double w, double h) {
    // It is 40 tall, from 4 under the top.
    final c = Offset(w / 2, 24);
    final p = Path();
    switch (kind) {
      case 'boundary':
        p
          ..moveTo(c.dx - 26, c.dy - 12)
          ..lineTo(c.dx - 26, c.dy + 12)
          ..moveTo(c.dx - 26, c.dy)
          ..lineTo(c.dx - 14, c.dy)
          ..addOval(Rect.fromCircle(center: c + const Offset(2, 0), radius: 16));
      case 'control':
        p
          ..addOval(Rect.fromCircle(center: c, radius: 16))
          ..moveTo(c.dx + 6, c.dy - 20)
          ..lineTo(c.dx, c.dy - 16)
          ..lineTo(c.dx + 6, c.dy - 11);
      case 'entity':
        p
          ..addOval(Rect.fromCircle(center: c, radius: 16))
          ..moveTo(c.dx - 16, c.dy + 19)
          ..lineTo(c.dx + 16, c.dy + 19);
      default:
        p
          ..addOval(Rect.fromCircle(center: c - const Offset(0, 12), radius: 8))
          ..moveTo(c.dx, c.dy - 4)
          ..lineTo(c.dx, c.dy + 9)
          ..moveTo(c.dx - 13, c.dy + 1)
          ..lineTo(c.dx + 13, c.dy + 1)
          ..moveTo(c.dx - 11, c.dy + 20)
          ..lineTo(c.dx, c.dy + 9)
          ..lineTo(c.dx + 11, c.dy + 20);
    }
    return flowPathIn(p, Rect.fromLTWH(0, 0, w, h));
  }
}

// ── Gantt ────────────────────────────────────────────────────────────────

/// In front of what is done, which has no look of its own.
const _doneMark = '✓ ';

PlanChart _gantt(List<String> lines) {
  var title = '', format = 'YYYY-MM-DD', friday = false, whole = false;
  final excluded = <String>{};
  final tasks = <({String name, String? id, String from, String to, bool done, bool moment})>[];
  final rows = <Object>[]; // A name of a part, or a place in tasks.
  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty || _note.hasMatch(s)) continue;
    final m = RegExp(r'^(title|dateFormat|axisFormat|tickInterval|todayMarker|excludes|includes'
            r'|weekday|weekend|section|displayMode|topAxis|inclusiveEndDates|click)\b\s*(.*)$')
        .firstMatch(s);
    if (m != null && !RegExp(r'^\w+\s*:').hasMatch(s)) {
      final v = m[2]!.trim();
      switch (m[1]!) {
        case 'title':
          title = _said(v);
        case 'dateFormat':
          format = v;
        case 'section':
          rows.add(_said(v));
        case 'excludes':
          excluded.addAll(v.toLowerCase().split(RegExp(r'[\s,]+')));
        case 'includes':
          if (v.isNotEmpty) throw const _NotRead();
        case 'weekend':
          friday = v == 'friday';
        case 'inclusiveEndDates':
          whole = true;
      }
      continue;
    }
    final at = s.indexOf(':');
    if (at <= 0) throw const _NotRead();
    final of = [for (final t in s.substring(at + 1).split(',')) t.trim()];
    final tags = <String>{};
    while (of.isNotEmpty && const {'done', 'active', 'crit', 'milestone', 'vert'}.contains(of.first)) {
      tags.add(of.removeAt(0));
    }
    if (of.isEmpty || of.length > 3 || of.last.isEmpty) throw const _NotRead();
    rows.add(tasks.length);
    tasks.add((
      name: _said(s.substring(0, at)),
      id: of.length == 3 ? of[0] : null,
      from: of.length == 1 ? '' : of[of.length - 2],
      to: of.last,
      done: tags.contains('done'),
      moment: tags.contains('milestone') || tags.contains('vert'),
    ));
    if (tasks.length > _kMost) throw const _NotRead();
  }
  if (tasks.isEmpty) throw const _NotRead();

  final byId = {
    for (final (i, t) in tasks.indexed) if (t.id != null) t.id!: i
  };
  double? day(String s) => _dayAs(s, format);
  bool off(double d) {
    if (excluded.isEmpty) return false;
    final t = dayAt(d.floorToDouble());
    const names = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
    return excluded.contains('weekends') &&
            (friday ? const {5, 6} : const {6, 7}).contains(t.weekday) ||
        excluded.contains(names[t.weekday - 1]) ||
        excluded.any((e) => _dayAs(e, format) == d.floorToDouble());
  }

  final when = List<(double, double)?>.filled(tasks.length, null);
  // One can be after another that is written further down.
  for (var left = tasks.length; left > 0;) {
    var did = 0;
    for (final (i, t) in tasks.indexed) {
      if (when[i] != null) continue;
      double? from;
      if (t.from.isEmpty) {
        from = i == 0 ? 0 : when[i - 1]?.$2;
        if (from == null) continue;
      } else if (t.from.startsWith('after ')) {
        final on = [
          for (final id in t.from.substring(6).trim().split(RegExp(r'\s+')))
            byId[id] ?? (throw const _NotRead())
        ];
        if (on.any((j) => when[j] == null)) continue;
        from = on.map((j) => when[j]!.$2).reduce(math.max);
      } else {
        from = day(t.from) ?? (throw const _NotRead());
      }
      double end;
      final long = RegExp(r'^(\d+(?:\.\d+)?)(ms|[smhdwMy])$').firstMatch(t.to);
      if (long != null) {
        final n = double.parse(long[1]!);
        final a = dayAt(from);
        double later(int months) =>
            DateTime.utc(a.year, a.month + months, a.day, a.hour, a.minute)
                .millisecondsSinceEpoch / Duration.millisecondsPerDay;
        end = switch (long[2]!) {
          'ms' => from + n / 86400000,
          's' => from + n / 86400,
          'm' => from + n / 1440,
          'h' => from + n / 24,
          'd' => from + n,
          'w' => from + n * 7,
          'M' => later(n.round()),
          _ => later(n.round() * 12),
        };
        // Days nobody works do not count.
        var at = from;
        for (var i = 0; at < end - 1e-9 && i < 20000; i++, at++) {
          if (off(at)) end++;
        }
      } else if (t.to.startsWith('until ')) {
        final on = [
          for (final id in t.to.substring(6).trim().split(RegExp(r'\s+')))
            byId[id] ?? (throw const _NotRead())
        ];
        if (on.any((j) => when[j] == null)) continue;
        end = on.map((j) => when[j]!.$1).reduce(math.min);
      } else {
        end = (day(t.to) ?? (throw const _NotRead())) + (whole ? 1 : 0);
      }
      if (end < from) throw const _NotRead();
      when[i] = t.moment ? ((from + end) / 2, (from + end) / 2) : (from, end);
      did++;
      left--;
    }
    if (did == 0) throw const _NotRead(); // Each waits for the other.
  }
  return (
    kind: ChartKind.gantt,
    cells: [
      for (final r in rows)
        if (r is int)
          [
            '${tasks[r].done ? _doneMark : ''}${tasks[r].name}',
            _written(when[r]!.$1),
            _long(when[r]!.$1, when[r]!.$2),
          ]
        else
          ['$r', '', ''],
    ],
    title: title
  );
}

/// How long that is in days, or when it ends if that is in the middle of one.
String _long(double from, double to) {
  final days = to - from;
  return days == days.roundToDouble() || to == to.roundToDouble()
      ? _few(days)
      : _written(to);
}

String _few(double v) =>
    v.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '');

String _written(double day) {
  final t = dayAt((day * 1440).round() / 1440).toIso8601String();
  return t.substring(0, t.startsWith('00:00', 11) ? 10 : 16);
}

/// The day [s] says, written as [format] has it: `DD/MM/YYYY`.
double? _dayAs(String s, String format) {
  if (format == 'X' || format == 'x') {
    final n = int.tryParse(s);
    return n == null ? null : n / (format == 'X' ? 86400 : 86400000);
  }
  final names = <String>[];
  final escaped = format.replaceAllMapped(RegExp(r'[.*+?^${}()|\[\]\\]'), (m) => '\\${m[0]}');
  final pattern = escaped.replaceAllMapped(
      RegExp(r'YYYY|YY|MM?|DD?|HH?|mm?|ss?'), (m) {
    names.add(m[0]!);
    return m[0] == 'YYYY' ? r'(\d{4})' : m[0]!.length == 2 ? r'(\d{2})' : r'(\d{1,2})';
  });
  // A month by its name is in some language, and this is not a place to guess.
  if (pattern.replaceAll(r'\d', '').contains(RegExp('[A-SU-Za-su-z]'))) return null;
  final m = RegExp('^$pattern\$').firstMatch(s.trim());
  if (m == null) {
    // Mermaid takes a plain day whatever the format says.
    return format.contains('Y') ? dayIn(s) : null;
  }
  var y = 1970, mo = 1, d = 1, h = 0, mi = 0, se = 0;
  for (final (i, n) in names.indexed) {
    final v = int.parse(m[i + 1]!);
    switch (n[0]) {
      case 'Y':
        y = n.length == 2 ? 2000 + v : v;
      case 'M':
        mo = v;
      case 'D':
        d = v;
      case 'H':
        h = v;
      case 'm':
        mi = v;
      default:
        se = v;
    }
  }
  final t = DateTime.utc(y, mo, d, h, mi, se);
  if (t.month != mo || t.day != d) return null;
  return t.millisecondsSinceEpoch / Duration.millisecondsPerDay;
}

// ── Git ──────────────────────────────────────────────────────────────────

DiagramPlan _git(String rest, List<String> lines) {
  final way = rest.replaceAll(':', '').trim();
  if (!const {'', 'LR', 'TB', 'BT'}.contains(way)) throw const _NotRead();
  final across = way.isEmpty || way == 'LR';
  final branches = <String>['main'];
  final order = <String, double>{};
  final heads = <String, int?>{'main': null};
  final commits = <({String on, String said, String tag, bool merge, String type})>[];
  final joins = <(int, int, String, bool)>[];
  final ids = <String, int>{};
  var now = 'main';

  String? key(String s, String k) => switch (
          RegExp('\\b$k\\s*:\\s*(?:"([^"]*)"|(\\w+))').firstMatch(s)) {
        final m? => m[1] ?? m[2],
        _ => null,
      };
  int commit(String s, {bool merge = false}) {
    final id = key(s, 'id');
    commits.add((
      on: now,
      said: _said(key(s, 'msg') ?? id ?? RegExp(r'^\s*"([^"]*)"').firstMatch(s)?[1] ?? ''),
      tag: _said(key(s, 'tag') ?? ''),
      merge: merge,
      type: key(s, 'type') ?? 'NORMAL', // stays-english: Mermaid's own word
    ));
    if (commits.length > _kMost) throw const _NotRead();
    final i = commits.length - 1;
    if (heads[now] case final p?) {
      joins.add((p, i, commits[p].on == now ? now : now, false));
    }
    heads[now] = i;
    if (id != null) ids[id] = i;
    return i;
  }

  for (final raw in lines) {
    final s = raw.trim().replaceFirst(RegExp(r';$'), '');
    if (s.isEmpty || _note.hasMatch(s) || s == ':') continue;
    final m = RegExp(r'^(commit|branch|checkout|switch|merge|cherry-pick)\b\s*(.*)$').firstMatch(s);
    if (m == null) throw const _NotRead();
    final v = m[2]!;
    final name = RegExp(r'^("[^"]*"|\S+)').stringMatch(v)?.replaceAll('"', '') ?? '';
    switch (m[1]!) {
      case 'commit':
        commit(v);
      case 'branch':
        if (name.isEmpty || heads.containsKey(name)) throw const _NotRead();
        branches.add(name);
        heads[name] = heads[now];
        if (double.tryParse(key(v, 'order') ?? '') case final o?) order[name] = o;
        now = name;
      case 'merge':
        final from = heads[name];
        if (from == null || name == now) throw const _NotRead();
        final i = commit(v.substring(name.length), merge: true);
        joins.add((from, i, name, false));
      case 'cherry-pick':
        final from = ids[key(v, 'id')];
        if (from == null) throw const _NotRead();
        final i = commit('tag: "${key(v, 'tag') ?? ''}"');
        joins.add((from, i, commits[from].on, true));
      default:
        if (!heads.containsKey(name)) throw const _NotRead();
        now = name;
    }
  }
  if (commits.isEmpty) throw const _NotRead();

  // Those with a place of their own come after those without, as they do there.
  final lanes = [...branches]..sort((a, b) {
      double at(String n) => order[n] ?? (n == 'main' ? 0 : branches.indexOf(n) / 1000);
      return at(a).compareTo(at(b));
    });
  final made = _Made();
  final label = [for (final b in lanes) _wide(b) + 46].reduce(math.max).ceilToDouble();
  final widest = [for (final c in commits) _wide(c.said, 12)].reduce(math.max);
  final double step = across ? (widest + 18).clamp(64.0, 130.0) : 62.0;
  const dot = 24.0;
  final said = commits.any((c) => c.said.isNotEmpty) || commits.any((c) => c.tag.isNotEmpty);
  final double lane = across ? (said ? 96.0 : 72.0) : math.max(label, said ? 150.0 : 0.0) + 24;
  String colour(String b) => kPlacedColours[lanes.indexOf(b) % kPlacedColours.length];
  Offset at(int i) {
    final l = lanes.indexOf(commits[i].on) * lane;
    final n = way == 'BT' ? commits.length - 1 - i : i;
    return across ? Offset(label + 40 + i * step, l) : Offset(l, 70 + n * step);
  }

  for (final (i, c) in commits.indexed) {
    final n = made.shape('$i', kind: FlowShape.ellipse, said: '');
    made
      ..colours[n] = colour(c.on)
      ..boxes[n] = Rect.fromCenter(center: at(i), width: dot, height: dot)
      ..extras[n] = {
        'layout': kPlacedLayout,
        // One that brings another in is a ring, as is one that goes back.
        if (c.merge || c.type != 'NORMAL') ...{'fill': 'page', 'lineWidth': 4} else ...{ // stays-english: Mermaid's own word
          'fill': colour(c.on), 'lineWidth': 0, //
        },
        if (c.type == 'HIGHLIGHT') 'fill': 'brass', // stays-english: Mermaid's own word
      };
  }
  void words(int i, String s, bool under, String? color) {
    if (s.isEmpty) return;
    final n = made.shape('$i $under', kind: color == null ? FlowShape.words : FlowShape.start, said: s);
    final double w = color == null ? (across ? step - 4 : lane - 40) : _wide(s, 12) + 22;
    final h = (_wide(s, 12) * 1.08 / (w - 8)).ceil() * 16.0 + (color == null ? 4 : 8);
    final c = at(i);
    made
      ..colours[n] = color ?? ''
      ..boxes[n] = !across
          ? Rect.fromLTWH(c.dx + 18, c.dy + (under ? -h / 2 : -h / 2 - 24), w, h)
          : under
              ? Rect.fromLTWH(c.dx - w / 2, c.dy + 15, w, h)
              : Rect.fromLTWH(c.dx - w / 2, c.dy - 18 - h, w, h)
      ..extras[n] = {
        'layout': kPlacedLayout, 'fontSize': 12, 'pad': [2, 2], //
        if (!across) 'align': 'left',
      };
  }

  for (final (i, c) in commits.indexed) {
    words(i, c.said, true, null);
    words(i, c.tag, false, 'brass');
  }
  for (final (a, b, on, picked) in joins) {
    made.arrows.add(PlanArrow(a, b,
        color: colour(on),
        heads: 'none',
        route: commits[a].on == commits[b].on ? 'straight' : 'curve',
        dashed: picked,
        leaves: across ? FlowSide.right : way == 'BT' ? FlowSide.top : FlowSide.bottom,
        arrives: across ? FlowSide.left : way == 'BT' ? FlowSide.bottom : FlowSide.top,
        extra: {'lineWidth': picked ? 2 : 3}));
  }
  for (final b in lanes) {
    final first = commits.indexWhere((c) => c.on == b);
    if (first < 0) continue;
    final n = made.shape('branch $b', kind: FlowShape.start, said: b);
    final w = _wide(b) + 46, l = lanes.indexOf(b) * lane, c = at(first);
    // By the first of its own, where the line it came from has room beside it.
    made
      ..colours[n] = colour(b)
      ..boxes[n] = across
          ? Rect.fromLTWH(b == lanes.first && first == 0 || first == 0 ? 0 : math.max(0, c.dx - dot - step * .45 - w), l - 17, w, 34)
          : Rect.fromLTWH(l - w / 2, way == 'BT' ? 70 + (commits.length - 1) * step + 40 : 0, w, 34)
      ..extras[n] = const {'layout': kPlacedLayout};
    made.arrows.add(PlanArrow(n, made.ids['$first']!,
        color: colour(b), heads: 'none', route: 'straight', dashed: first != 0,
        extra: {'lineWidth': first == 0 ? 3 : 1.6}));
  }
  return made.plan(DiagramLayout.right);
}

// ── Along a line ─────────────────────────────────────────────────────────

/// Words over what is under them.
void _over(_Made made, String said, double left, double right, double bottom) {
  if (said.isEmpty) return;
  final w = right - left, h = _tall(said, w - 12) + 14;
  final n = made.shape('over ${made.kinds.length}', kind: FlowShape.words, said: _strong(said));
  made
    ..colours[n] = ''
    ..boxes[n] = Rect.fromLTWH(left, bottom - h, w, h)
    ..extras[n] = const {'layout': kPlacedLayout};
}

DiagramPlan _timeline(List<String> lines) {
  var title = '', part = '';
  final all = <({String when, List<String> what, String part})>[];
  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty || _note.hasMatch(s)) continue;
    if (RegExp(r'^(title|section)\s+(.*)$').firstMatch(s) case final m?) {
      m[1] == 'title' ? title = _said(m[2]!) : part = _said(m[2]!);
      continue;
    }
    // A colon ends what is before it only with a space after.
    final p = [for (final t in s.split(RegExp(r':(?=\s|$)'))) _said(t)];
    if (p.first.isEmpty) {
      if (all.isEmpty) throw const _NotRead();
      all.last.what.addAll(p.skip(1).where((t) => t.isNotEmpty));
    } else {
      all.add((when: p.first, what: [...p.skip(1).where((t) => t.isNotEmpty)], part: part));
    }
  }
  if (all.isEmpty || all.length > 300) throw const _NotRead();

  final made = _Made();
  const w = 180.0, step = 110.0, y = 0.0, gap = 46.0;
  final parts = [...{for (final e in all) e.part}];
  final long = 60 + all.length * step + 70;
  final line = made.shape('line', kind: FlowShape.step, said: '');
  final tops = <String, double>{};
  for (final (i, e) in all.indexed) {
    final words = [
      _strong(e.when),
      if (e.what.length == 1) e.what.single else for (final t in e.what) '- ${t.replaceAll('\n', ' ')}',
    ].join('\n');
    final h = _tall(words, w - 26) + (e.what.length > 1 ? 24 : 18);
    final color = kPlacedColours[(parts.length > 1 ? parts.indexOf(e.part) : i) % kPlacedColours.length];
    final n = made.shape('$i', kind: FlowShape.step, said: words);
    final up = i.isEven;
    made
      ..colours[n] = color
      ..boxes[n] = Rect.fromLTWH(i * step, up ? y - gap - h : y + gap, w, h)
      ..extras[n] = {'layout': kLineLayout, if (e.what.length > 1) ...{'align': 'left', 'pad': const [10, 6]}};
    if (up) tops[e.part] = math.min(tops[e.part] ?? 0, y - gap - h);
    made.arrows.add(PlanArrow(n, line,
        leavesAt: Offset(.5, up ? 1 : 0),
        arrivesAt: Offset((i * step + w / 2 + 20) / long, .5),
        color: color,
        heads: 'none',
        route: 'straight',
        extra: const {'tips': ['none', 'dot'], 'tipSize': 10}));
  }
  made
    ..colours[line] = ''
    ..boxes[line] = Rect.fromLTWH(-20, y - 7, long, 14)
    ..extras[line] = {'layout': kLineLayout, 'fill': 'none', 'path': lineWithTip(long)};
  final top = tops.values.fold(0.0, math.min) - 4;
  for (final (i, p) in parts.indexed) {
    final from = all.indexWhere((e) => e.part == p), to = all.lastIndexWhere((e) => e.part == p);
    _over(made, p, from * step + (i == 0 ? 0 : 35), (to + 1) * step + 40, top);
  }
  final plan = made.plan(DiagramLayout.right);
  return title.isEmpty ? plan : plan.titled(title);
}

DiagramPlan _journey(List<String> lines) {
  var title = '', part = '';
  final all = <({String what, double score, List<String> who, String part})>[];
  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty || _note.hasMatch(s)) continue;
    if (RegExp(r'^(title|section)\s+(.*)$').firstMatch(s) case final m?) {
      m[1] == 'title' ? title = _said(m[2]!) : part = _said(m[2]!);
      continue;
    }
    final m = RegExp(r'^(.+?)\s*:\s*(-?\d+(?:\.\d+)?)\s*(?::\s*(.*))?$').firstMatch(s);
    if (m == null) throw const _NotRead();
    all.add((
      what: _said(m[1]!),
      score: double.parse(m[2]!),
      who: [for (final t in (m[3] ?? '').split(',')) if (t.trim().isNotEmpty) _said(t)],
      part: part,
    ));
  }
  if (all.isEmpty || all.length > 300) throw const _NotRead();
  final made = _Made();
  const w = 140.0, step = 156.0;
  final words = [
    for (final e in all)
      [e.what, if (e.who.isNotEmpty) '*${e.who.join(', ')}*'].join('\n')
  ];
  final h = [for (final t in words) _tall(t, w - 24) + 18].reduce(math.max);
  final parts = [...{for (final e in all) e.part}];
  final dots = <int>[];
  for (final (i, e) in all.indexed) {
    final n = made.shape('$i', kind: FlowShape.step, said: words[i]);
    made
      ..colours[n] = kPlacedColours[parts.indexOf(e.part) % kPlacedColours.length]
      ..boxes[n] = Rect.fromLTWH(i * step, 0, w, h)
      ..extras[n] = const {'layout': kPlacedLayout};
    // From one, very bad, to five, very good.
    final c = e.score >= 4 ? 'fern' : e.score > 2 ? 'brass' : 'coral';
    final d = made.shape('dot $i', kind: FlowShape.ellipse, said: '');
    made
      ..colours[d] = c
      ..boxes[d] = Rect.fromLTWH(i * step + w / 2 - 9, h + 34 + (5 - e.score.clamp(0, 5)) * 30, 18, 18)
      ..extras[d] = {'layout': kPlacedLayout, 'lineWidth': 0, 'fill': c};
    made.arrows.add(PlanArrow(n, d,
        leavesAt: const Offset(.5, 1), arrivesAt: const Offset(.5, 0), //
        heads: 'none', route: 'straight', dashed: true, extra: const {'lineWidth': 1}));
    if (dots.isNotEmpty) {
      made.arrows.add(PlanArrow(dots.last, d,
          leaves: FlowSide.right, arrives: FlowSide.left, //
          heads: 'none', route: 'curve', extra: const {'lineWidth': 2}));
    }
    dots.add(d);
  }
  for (final p in parts) {
    _over(made, p, all.indexWhere((e) => e.part == p) * step,
        all.lastIndexWhere((e) => e.part == p) * step + w, -6);
  }
  final plan = made.plan(DiagramLayout.right);
  return title.isEmpty ? plan : plan.titled(title);
}

// ── Quadrants ────────────────────────────────────────────────────────────

DiagramPlan _quadrant(List<String> lines) {
  var title = '';
  final made = _Made(), squares = List.filled(4, '');
  (String, String) across = ('', ''), up = ('', '');
  final points = <(String, double, double, String, String?)>[];
  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty || _note.hasMatch(s)) continue;
    if (RegExp(r'^title\s+(.*)$').firstMatch(s) case final m?) {
      title = _said(m[1]!);
    } else if (RegExp(r'^([xy])-axis\s+(.*?)(?:\s*--+>\s*(.*))?$').firstMatch(s) case final m?) {
      final v = (_said(m[2]!), _said(m[3] ?? ''));
      m[1] == 'x' ? across = v : up = v;
    } else if (RegExp(r'^quadrant-([1-4])\s+(.*)$').firstMatch(s) case final m?) {
      squares[int.parse(m[1]!) - 1] = _said(m[2]!);
    } else if (RegExp(r'^classDef\s').hasMatch(s)) {
      made.styling(s);
    } else {
      final m = RegExp(r'^("[^"]*"|[^:]+?)\s*(?::::([\w-]+))?\s*:\s*\[\s*([\d.]+)\s*,\s*([\d.]+)\s*\]\s*(.*)$')
          .firstMatch(s);
      final x = double.tryParse(m?[3] ?? ''), y = double.tryParse(m?[4] ?? '');
      if (x == null || y == null || x > 1 || y > 1) throw const _NotRead();
      points.add((_said(m![1]!), x, y, m[5]!, m[2]));
    }
  }
  const w = 260.0, h = 190.0, gap = 6.0;
  // The first is at the top right, and they go round the other way to a clock.
  for (final (i, (x, y, c)) in const [
    (w + gap, 0.0, 'fern'), (0.0, 0.0, 'sky'), (0.0, h + gap, 'coral'), (w + gap, h + gap, 'brass'), //
  ].indexed) {
    final n = made.shape('square $i', kind: FlowShape.step, said: squares[i]);
    made
      ..colours[n] = c
      ..boxes[n] = Rect.fromLTWH(x, y, w, h)
      ..extras[n] = {
        'layout': kPlacedLayout, 'lineWidth': 0, 'radius': 4, //
        if (points.isNotEmpty) 'valign': 'top',
      };
  }
  const wide = 2 * w + gap, tall = 2 * h + gap;
  void axis(String id, Rect r, List<List<double>> path) {
    final n = made.shape(id, kind: FlowShape.step, said: '');
    made
      ..colours[n] = ''
      ..boxes[n] = r
      ..extras[n] = {'layout': kPlacedLayout, 'path': path, 'fill': 'none'};
  }

  axis('across', const Rect.fromLTWH(0, tall + 8, wide, 14), lineWithTip(wide));
  axis('up', const Rect.fromLTWH(-22, 0, 14, tall), [
    for (final run in lineWithTip(tall))
      [for (var i = 0; i < run.length; i += 2) ...[run[i + 1], 100 - run[i]]]
  ]);
  void name(String s, Rect r, {bool turned = false, String align = 'center'}) {
    if (s.isEmpty) return;
    final n = made.shape('name ${made.kinds.length}', kind: FlowShape.words, said: s);
    made
      ..colours[n] = ''
      ..boxes[n] = r
      ..extras[n] = {'layout': kPlacedLayout, if (turned) 'turn': 270 else 'align': align};
  }

  final low = math.max(_tall(across.$1, w - 20), _tall(across.$2, w - 20)) + 14;
  name(across.$1, Rect.fromLTWH(0, tall + 24, w, low));
  name(across.$2, Rect.fromLTWH(w + gap, tall + 24, w, low));
  name(up.$1, const Rect.fromLTWH(-58, h + gap, 32, h), turned: true);
  name(up.$2, const Rect.fromLTWH(-58, 0, 32, h), turned: true);
  for (final (i, (said, x, y, look, cls)) in points.indexed) {
    final css = {...?made.styles[cls], ..._css(look)};
    final r = double.tryParse(css['radius'] ?? '') ?? 6;
    final c = Offset(x * wide, (1 - y) * tall);
    final n = made.shape('point $i', kind: FlowShape.ellipse, said: '');
    final fill = css['color'] == null ? null : hexOf(css['color']!, 1);
    made
      ..colours[n] = fill ?? 'ink'
      ..boxes[n] = Rect.fromCircle(center: c, radius: r.clamp(3, 40))
      ..extras[n] = {'layout': kPlacedLayout, 'lineWidth': 0, 'fill': fill ?? 'ink'}
      ..together[n] = i;
    final t = made.shape('says $i', kind: FlowShape.words, said: said);
    final room = (_wide(said) + 34).clamp(50.0, 180.0);
    made
      ..colours[t] = ''
      ..boxes[t] = Rect.fromLTWH(c.dx - room / 2, c.dy + r - 2, room, _tall(said, room - 16) + 14)
      ..extras[t] = const {'layout': kPlacedLayout}
      ..together[t] = i;
  }
  final plan = made.plan(DiagramLayout.right);
  return title.isEmpty ? plan : plan.titled(title);
}

// ── Systems ──────────────────────────────────────────────────────────────

/// What a service's icon says it is.
(FlowShape, String) _partOf(String icon) {
  final n = icon.split(':').last.toLowerCase();
  if (RegExp('database|disk|storage|s3|sql|mongo|redis|dynamo|bucket').hasMatch(n)) {
    return (FlowShape.data, 'orchid');
  }
  if (RegExp('cloud|internet|web').hasMatch(n)) return (FlowShape.ellipse, 'sky');
  return (FlowShape.step, 'ink');
}

DiagramPlan _architecture(List<String> lines) {
  final made = _Made();
  final edges = <(int, int, String, String, FlowTip, FlowTip, String)>[];
  int known(String id) => made.ids[id] ?? (throw const _NotRead());
  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty || _note.hasMatch(s) || RegExp(r'^(title|align)\b').hasMatch(s)) continue;
    final m = RegExp(r'^(group|service|junction)\s+([\w-]+)\s*(?:\(([^)]*)\))?\s*(?:\[(.*?)\])?\s*(?:in\s+([\w-]+))?$')
        .firstMatch(s);
    if (m != null) {
      final inside = m[5] == null ? null : known(m[5]!);
      final (kind, color) = _partOf(m[3] ?? '');
      final i = made.shape(m[2]!,
          kind: switch (m[1]!) {
            'group' => FlowShape.frame,
            'junction' => FlowShape.jump,
            _ => kind,
          },
          said: m[1] == 'junction' ? '' : _said(m[4] ?? m[2]!),
          inside: inside);
      if (m[1] == 'service') made.colours[i] = color;
      if (m[1] == 'junction') {
        made
          ..sizes[i] = const Size(14, 14)
          ..extras[i] = const {'fill': 'soft', 'lineWidth': 0}
          ..colours[i] = '';
      }
      continue;
    }
    final e = RegExp(r'^([\w-]+)(\{group\})?:([LRTB])\s*(<)?(?:--|-\[(.*?)\]-)(>)?\s*([LRTB]):([\w-]+)(\{group\})?$')
        .firstMatch(s);
    if (e == null) throw const _NotRead();
    int end(String id, bool group) {
      final i = known(id);
      return group ? made.within[i] ?? (throw const _NotRead()) : i;
    }

    edges.add((
      end(e[1]!, e[2] != null), end(e[8]!, e[9] != null), e[3]!, e[7]!, //
      e[4] == null ? FlowTip.none : FlowTip.arrow,
      e[6] == null ? FlowTip.none : FlowTip.arrow, _said(e[5] ?? ''),
    ));
  }
  // The way most of them go. One that leaves by its left or its top goes to
  // what is before it.
  final level = edges.where((e) => 'LR'.contains(e.$3)).length * 2 >= edges.length;
  for (final (a, b, out, into, start, end, said) in edges) {
    final before = out == 'L' || out == 'T' && into != 'L' || into == 'R' && out != 'R';
    final ends = before ? _ends(end, start) : _ends(start, end);
    made.arrow(PlanArrow(before ? b : a, before ? a : b,
        words: said, heads: ends.heads, extra: ends.extra));
  }
  return made.plan(level ? DiagramLayout.right : DiagramLayout.down);
}

DiagramPlan _c4(List<String> lines) {
  final made = _Made(), inside = <int>[];
  var title = '';
  for (final raw in lines) {
    var s = raw.trim();
    if (s.isEmpty || _note.hasMatch(s) || RegExp(r'^(Update\w+|Show_\w+|LAYOUT_\w+)\(').hasMatch(s)) {
      continue;
    }
    if (RegExp(r'^title\s+(.*)$').firstMatch(s) case final m?) {
      title = _said(m[1]!);
      continue;
    }
    if (s == '}') {
      if (inside.isEmpty) throw const _NotRead();
      inside.removeLast();
      continue;
    }
    if (s == '{') continue;
    final m = RegExp(r'^(\w+)\s*\((.*)\)\s*(\{)?$').firstMatch(s);
    if (m == null) throw const _NotRead();
    final what = m[1]!;
    final p = [for (final t in _parts(m[2]!)) if (!t.trimLeft().startsWith(r'$')) t];
    if (p.isEmpty) throw const _NotRead();
    String at(int i) => i < p.length ? p[i] : '';
    if (RegExp(r'^(Bi)?Rel(_\w+)?$').hasMatch(what)) {
      final by = what == 'RelIndex' ? 1 : 0;
      final a = made.ids[at(by)], b = made.ids[at(by + 1)];
      if (a == null || b == null) throw const _NotRead();
      final back = what == 'Rel_Back';
      final ends = _ends(what.startsWith('Bi') ? FlowTip.arrow : FlowTip.none, FlowTip.arrow);
      made.arrow(PlanArrow(back ? b : a, back ? a : b,
          words: [at(by + 2), if (at(by + 3).isNotEmpty) '*[${at(by + 3)}]*'].join('\n'),
          heads: ends.heads,
          extra: ends.extra));
      continue;
    }
    final round = RegExp(r'Boundary$|^(Deployment_)?Node(_[LR])?$').hasMatch(what);
    if (!round && !RegExp(r'^(Person|System|Container|Component)(Db|Queue)?(_Ext)?$').hasMatch(what)) {
      throw const _NotRead();
    }
    // What it is made with comes before what it does, where it has both.
    final made_ = RegExp('^(Container|Component)').hasMatch(what) && !round;
    final i = made.shape(at(0),
        kind: round ? FlowShape.frame : what.contains('Db') ? FlowShape.data : FlowShape.step,
        said: round
            ? at(1)
            : [
                _strong(at(1).isEmpty ? at(0) : at(1)),
                if (made_ && at(2).isNotEmpty) '*[${at(2)}]*',
                if (at(made_ ? 3 : 2).isNotEmpty) at(made_ ? 3 : 2),
              ].join('\n'),
        inside: inside.lastOrNull);
    if (round) {
      made.extras[i] = const {'dash': true};
      if (m[3] == null) {
        // Its bracket is on the next line.
      }
      inside.add(i);
    } else {
      made.colours[i] = what.contains('_Ext')
          ? ''
          : what.startsWith('Person') ? 'sky' : what.contains('Db') ? 'orchid' : 'ink';
      if (what.startsWith('Person')) made.kinds[i] = FlowShape.start;
    }
  }
  if (inside.isNotEmpty) throw const _NotRead();
  final plan = made.plan(DiagramLayout.down);
  return title.isEmpty ? plan : plan.titled(title);
}

// ── Blocks ───────────────────────────────────────────────────────────────

class _Grid {
  _Grid(this.frame);
  final int? frame;
  int? columns;

  /// What is in it, in order: a shape, a grid, or nothing, and over how many
  /// columns.
  final cells = <(Object?, int)>[];
}

DiagramPlan _blocks(List<String> lines) {
  final flow = _Flow(), made = flow.made;
  final top = _Grid(null), open = [top];
  const gap = 16.0;
  final arrows = <int, String>{};
  for (final s in _Flow._statements(lines)) {
    if (s.isEmpty || _note.hasMatch(s) || RegExp(r'^title\b').hasMatch(s)) continue;
    if (RegExp(r'^columns\s+(\d+|auto)$').firstMatch(s) case final m?) {
      open.last.columns = int.tryParse(m[1]!);
      if (open.last.columns == 0) throw const _NotRead();
      continue;
    }
    if (s == 'end') {
      if (open.length < 2) throw const _NotRead();
      open.removeLast();
      continue;
    }
    if (RegExp(r'^(classDef|class|style)\s').hasMatch(s)) {
      made.styling(s);
      continue;
    }
    if (RegExp(r'^block(?=$|:|\s)').hasMatch(s)) {
      final m = RegExp(r'^block(?::([\w-]+)(?:\["([^"]*)"\])?(?::(\d+))?)?$').firstMatch(s);
      if (m == null) throw const _NotRead();
      final i = made.shape(m[1] ?? 'block ${made.kinds.length}',
          kind: FlowShape.frame, said: _said(m[2] ?? ''));
      final g = _Grid(i);
      open.last.cells.add((g, int.parse(m[3] ?? '1')));
      open.add(g);
      if (open.length > 40) throw const _NotRead();
      continue;
    }
    // Words in brackets can have anything in them.
    final bare = s.replaceAll(RegExp(r'"[^"]*"'), '""');
    if (RegExp(r'(--|==|-\.)').hasMatch(bare)) {
      final had = made.kinds.length;
      // A space along an arrow, `A space:3 --> B`, is nothing Mermaid has.
      flow._statement(s);
      for (var i = had; i < made.kinds.length; i++) {
        open.last.cells.add((i, 1));
      }
      continue;
    }
    for (var at = 0; at < s.length;) {
      if (s[at].trim().isEmpty) {
        at++;
        continue;
      }
      final none = RegExp(r'space(?::(\d+))?(?=\s|$)').matchAsPrefix(s, at);
      if (none != null) {
        open.last.cells.add((null, int.parse(none[1] ?? '1')));
        at = none.end;
        continue;
      }
      final id = RegExp(r'[\w-]+').matchAsPrefix(s, at);
      if (id == null) throw const _NotRead();
      at = id.end;
      final arrow = RegExp(r'<\["([^"]*)"\]>\(([\w, ]+)\)').matchAsPrefix(s, at);
      final int i;
      if (arrow != null) {
        i = made.shape(id[0]!, kind: FlowShape.step, said: _said(arrow[1]!));
        arrows[i] = arrow[2]!.trim();
        at = arrow.end;
      } else {
        final b = at < s.length ? _bracketed(s, at) : null;
        i = made.shape(id[0]!, kind: b?.$1, said: b?.$2);
        if (b != null) at = b.$3;
      }
      final span = RegExp(r':(\d+)').matchAsPrefix(s, at);
      if (span != null) at = span.end;
      if (at < s.length && s[at].trim().isNotEmpty) throw const _NotRead();
      final n = int.parse(span?[1] ?? '1');
      if (n < 1) throw const _NotRead();
      open.last.cells.add((i, n));
    }
  }
  if (open.length > 1 || made.kinds.isEmpty) throw const _NotRead();

  int across(_Grid g) => math.max(
      1, g.columns ?? g.cells.fold<int>(0, (n, c) => n + c.$2));
  // Where each cell is: which row, and which column it starts in.
  List<(Object?, int, int, int)> laid(_Grid g) {
    final n = across(g), out = <(Object?, int, int, int)>[];
    var row = 0, col = 0;
    for (final (what, span) in g.cells) {
      final w = math.min(span, n);
      if (col + w > n) {
        row++;
        col = 0;
      }
      out.add((what, row, col, w));
      col += w;
      if (what == null && span > n) {
        row += span ~/ n - 1;
      }
    }
    return out;
  }

  final sizes = <_Grid, Size>{}; // Of one of its cells.
  Size whole(_Grid g) {
    var one = const Size(90, 48);
    for (final (what, _, _, span) in laid(g)) {
      final s = switch (what) {
        final _Grid inner => whole(inner),
        final int i when arrows.containsKey(i) =>
          Size(math.max(70, _wide(made.words[i]) + 60), 60),
        final int i => () {
            final b = _boxFor(made.words[i], least: 80, most: 220);
            return switch (made.kinds[i]) {
              FlowShape.decision => Size(b.width * 1.5, b.height * 1.8),
              FlowShape.jump || FlowShape.ellipse =>
                Size.square(math.max(b.width, b.height) * 1.1),
              FlowShape.data => Size(b.width, b.height + 24),
              _ => b,
            };
          }(),
        _ => Size.zero,
      };
      one = Size(math.max(one.width, (s.width - gap * (span - 1)) / span),
          math.max(one.height, s.height));
    }
    sizes[g] = one;
    final rows = laid(g).fold(0, (n, c) => math.max(n, c.$2)) + 1, n = across(g);
    final name = g.frame != null && made.words[g.frame!].isNotEmpty ? 24.0 : 0.0;
    final edge = g.frame == null ? 0.0 : 24.0;
    return Size(n * one.width + (n - 1) * gap + edge,
        rows * one.height + (rows - 1) * gap + edge + name);
  }

  void put(_Grid g, Rect r) {
    final all = laid(g), n = across(g);
    final rows = all.fold(0, (m, c) => math.max(m, c.$2)) + 1;
    final name = g.frame != null && made.words[g.frame!].isNotEmpty ? 24.0 : 0.0;
    final edge = g.frame == null ? 0.0 : 12.0;
    final w = (r.width - 2 * edge - (n - 1) * gap) / n;
    final h = (r.height - 2 * edge - name - (rows - 1) * gap) / rows;
    for (final (what, row, col, span) in all) {
      var box = Rect.fromLTWH(r.left + edge + col * (w + gap),
          r.top + edge + name + row * (h + gap), w * span + gap * (span - 1), h);
      if (what is _Grid) {
        made
          ..boxes[what.frame!] = box
          ..extras[what.frame!] = {'layout': kPlacedLayout};
        put(what, box);
      } else if (what is int) {
        if (made.circles.contains(what) || made.kinds[what] == FlowShape.jump ||
            made.kinds[what] == FlowShape.ellipse) {
          box = Rect.fromCenter(
              center: box.center, width: box.shortestSide, height: box.shortestSide);
        }
        made
          ..boxes[what] = box
          ..extras[what] = {
            'layout': kPlacedLayout,
            if (arrows[what] case final way?) 'path': _blockArrow(way, box.size),
          };
      }
    }
  }

  put(top, Offset.zero & whole(top));
  if (made.boxes.length != made.kinds.length) throw const _NotRead();
  return made.plan(DiagramLayout.down);
}

/// A wide arrow filling a box of [size], pointing [way].
List<List<double>> _blockArrow(String way, Size size) {
  final to = way.split(RegExp(r'[\s,]+')).toSet();
  if (!const {'right', 'left', 'up', 'down', 'x', 'y'}.containsAll(to)) throw const _NotRead();
  final up = to.contains('up') || to.contains('y'), down = to.contains('down') || to.contains('y');
  final left = to.contains('left') || to.contains('x'), right = to.contains('right') || to.contains('x');
  final w = size.width, h = size.height;
  // The body is half as thick as the box, and a head is as long as that.
  final t = math.min(w, h) * .25, head = math.min(w, h) * .42;
  final c = Offset(w / 2, h / 2);
  final l = left ? head : (right || !(up || down) ? 0.0 : c.dx - t);
  final r = right ? w - head : (left ? w : c.dx + t);
  final u = up ? head : (down ? 0.0 : c.dy - t);
  final d = down ? h - head : (up ? h : c.dy + t);
  final sideways = left || right, standing = up || down;
  final p = Path();
  if (sideways) {
    p.addPolygon([
      if (left) ...[Offset(0, c.dy), Offset(l, 2), Offset(l, c.dy - t)] else Offset(l, c.dy - t),
      if (right) ...[Offset(r, c.dy - t), Offset(r, 2), Offset(w, c.dy), Offset(r, h - 2), Offset(r, c.dy + t)]
      else ...[Offset(r, c.dy - t), Offset(r, c.dy + t)],
      Offset(l, c.dy + t),
      if (left) Offset(l, h - 2),
    ], true);
  }
  if (standing) {
    final q = Path()
      ..addPolygon([
        if (up) ...[Offset(c.dx, 0), Offset(c.dx + head, u), Offset(c.dx + t, u)] else Offset(c.dx + t, u),
        if (down) ...[Offset(c.dx + t, d), Offset(c.dx + head, d), Offset(c.dx, h), Offset(c.dx - head, d), Offset(c.dx - t, d)]
        else ...[Offset(c.dx + t, d), Offset(c.dx - t, d)],
        Offset(c.dx - t, u),
        if (up) Offset(c.dx - head, u),
      ], true);
    return flowPathIn(sideways ? Path.combine(PathOperation.union, p, q) : q, Offset.zero & size);
  }
  return flowPathIn(p, Offset.zero & size);
}

// ── Writing ──────────────────────────────────────────────────────────────

String _plainWords(Block b) => plainTextOf('${b.content['text'] ?? ''}').trim();

/// [s] on one line, with nothing in it that means something to Mermaid.
String _safe(String s) => s.trim()
    .replaceAll('#', '#35;')
    .replaceAll(';', '#59;')
    .replaceAll('#35#59;', '#35;')
    .replaceAll('<', '#lt;')
    .replaceAll('>', '#gt;')
    .replaceAll(RegExp(r'\s*\n\s*'), '<br/>');

/// The lifelines in [blocks], and what is said between them, as Mermaid. Null
/// when there are none, or when some of it would be lost.
String? sequenceToMermaid(List<Block> blocks) {
  final shapes = [for (final b in blocks) if (b.type == BlockType.shape) b];
  final who = [
    for (final b in shapes)
      if (b.content['layout'] == kLifelineLayout) b
  ]..sort((a, b) => a.x.compareTo(b.x));
  if (who.isEmpty) return null;
  double mid(Block b) => b.x + b.w / 2;
  final heads = who.map((b) => b.y).reduce(math.min);
  final names = {for (final (i, b) in who.indexed) b.id: 'p${i + 1}'};
  Block nearest(double x) =>
      who.reduce((a, b) => (mid(a) - x).abs() <= (mid(b) - x).abs() ? a : b);

  // How far down each thing is, and which is first of those as far down.
  final said = <(double, int, String)>[];
  final frames = <(Rect, String)>[], groups = <(Rect, String)>[];
  final splits = <(Rect, String)>[];
  var title = '';
  for (final b in shapes) {
    if (names.containsKey(b.id)) continue;
    final r = flowRectOf(b), words = _plainWords(b);
    if (FlowShape.ofBlock(b) == FlowShape.frame) {
      if (r.top < heads) {
        groups.add((r, _safe(words)));
        continue;
      }
      final m = RegExp(r'^(loop|alt|opt|par|critical|break)\b\s*(.*)$', dotAll: true).firstMatch(words);
      final fill = rgbOf('${b.content['fill']}');
      frames.add((r, words.isEmpty && fill != null
          ? 'rect rgb(${fill >> 16 & 255}, ${fill >> 8 & 255}, ${fill & 255})'
          : m == null ? 'opt ${_safe(words)}' : '${m[1]} ${_safe(m[2]!)}'));
    } else if (b.content['path'] != null) {
      if (r.width < 20) continue; // The cross at the end of a line.
      splits.add((r, _safe(words)));
    } else if (words.isEmpty) {
      if (r.width > 30) return null;
      final n = names[nearest(r.center.dx).id];
      said
        ..add((r.top, 2, 'activate $n'))
        ..add((r.bottom, 3, 'deactivate $n'));
    } else if (r.bottom <= heads) {
      title = _safe(words);
    } else {
      final over = [
        for (final p in who) if (mid(p) > r.left && mid(p) < r.right) names[p.id]!
      ];
      final by = nearest(r.center.dx);
      said.add((r.center.dy, 1, 'Note ${switch (over.length) { // stays-english: Mermaid's own word
        0 => '${mid(by) < r.center.dx ? 'right' : 'left'} of ${names[by.id]}',
        1 => 'over ${over.single}',
        _ => 'over ${over.first},${over.last}',
      }}: ${_safe(words)}'));
    }
  }
  final byId = {for (final b in who) b.id: b};
  for (final c in blocks) {
    if (c.type != BlockType.connector) continue;
    final a = flowFrom(c), b = flowTo(c);
    final from = byId[a.id], to = byId[b.id];
    if (from == null || to == null) return null;
    final tips = FlowTips.of(c.content), line = c.content['dash'] == true ? '--' : '-';
    var (x, y) = (names[from.id]!, names[to.id]!);
    final how = switch ((tips.start, tips.end)) {
      (FlowTip.none, FlowTip.none) => '$line>',
      (FlowTip.none, FlowTip.cross) => '${line}x',
      (FlowTip.none, FlowTip.open) => '$line)',
      (FlowTip.none, _) => '$line>>',
      (_, FlowTip.none) => '$line>>',
      _ => '<<$line>>',
    };
    if (tips.end == FlowTip.none && tips.start != FlowTip.none) (x, y) = (y, x);
    said.add((from.y + (a.on?.dy ?? .5) * (from.h ?? 0), 1,
        '$x$how$y: ${_safe(_plainWords(c))}'));
  }

  // Somebody is busy from what is said at the end of the bar, near enough.
  for (final (i, s) in said.indexed) {
    if (s.$2 < 2) continue;
    final by = said.where((o) => o.$2 == 1 && (o.$1 - s.$1).abs() < 3).firstOrNull;
    if (by != null) said[i] = (by.$1, s.$2, s.$3);
  }

  // Frames open and close round what is in them, and one in another closes first.
  frames.sort((a, b) => b.$1.height.compareTo(a.$1.height));
  for (final (i, (r, words)) in frames.indexed) {
    for (final (o, _) in frames.take(i)) {
      if (r.top < o.bottom && r.bottom > o.bottom) return null;
      if (r.top < o.top && r.bottom > o.top) return null;
    }
    said
      ..add((r.top, -100 + i, words))
      ..add((r.bottom, 1000 - i, 'end'));
  }
  for (final (r, words) in splits) {
    final of = frames.where((f) => f.$1.top < r.top && f.$1.bottom > r.top).lastOrNull;
    final word = switch (of?.$2.split(' ').first) {
      'alt' => 'else',
      'par' => 'and',
      'critical' => 'option',
      _ => null,
    };
    if (word == null) return null;
    said.add((r.top, 0, '$word $words'));
  }
  final order = [...said.indexed]..sort((a, b) {
      final y = a.$2.$1.compareTo(b.$2.$1);
      if (y != 0) return y;
      final way = a.$2.$2 - b.$2.$2;
      return way != 0 ? way : a.$1 - b.$1;
    });

  final out = StringBuffer('sequenceDiagram\n');
  if (title.isNotEmpty) out.writeln('  title $title');
  String? group(Block b) => groups.where((g) => g.$1.contains(Offset(mid(b), b.y + 1))).firstOrNull?.$2;
  String? open;
  for (final b in who) {
    final g = group(b);
    if (g != open) {
      if (open != null) out.writeln('  end');
      if (g != null) out.writeln('  box transparent $g');
      open = g;
    }
    final words = _safe(_plainWords(b));
    out.writeln('  ${b.content['path'] == null ? 'participant' : 'actor'} '
        '${names[b.id]} as ${words.isEmpty ? '#8203;' : words}');
  }
  if (open != null) out.writeln('  end');
  for (final (_, (_, _, line)) in order) {
    out.writeln('  ${line.trimRight()}');
  }
  return '$out';
}

/// A plan of work as Mermaid. Null when it is not in days.
String? _planToMermaid(List<List<String>> cells, String title) {
  final (:tasks, :dated) = tasksIn(cells);
  if (!dated) return null;
  final timed = tasks.any((t) => [t.start, t.end].any((d) => d != null && d != d.roundToDouble()));
  String day(double d) {
    final s = DateTime.fromMillisecondsSinceEpoch(
            (d * Duration.millisecondsPerDay).round(), isUtc: true)
        .toIso8601String();
    return timed ? '${s.substring(0, 10)} ${s.substring(11, 16)}' : s.substring(0, 10);
  }

  String name(String s) => _safe(s).replaceAll(':', '#58;');
  return [
    'gantt',
    if (title.isNotEmpty) '  title ${_safe(title)}',
    '  dateFormat YYYY-MM-DD${timed ? ' HH:mm' : ''}',
    for (final t in tasks)
      if (t.start == null)
        '  section ${name(t.name)}'
      else
        '  ${name(t.name.replaceFirst(_doneMark, ''))} :'
            '${t.name.startsWith(_doneMark) ? 'done, ' : ''}'
            '${t.end == t.start ? 'milestone, ${day(t.start!)}, 0d' : '${day(t.start!)}, ${day(t.end!)}'}',
    '',
  ].join('\n');
}
