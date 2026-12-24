/// Reading and writing [Excalidraw](https://excalidraw.com) drawings: JSON,
/// with a list of `elements` that say where they are.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../canvas/drawing_view.dart' show measureWords;
import '../core/picture_bytes.dart' show looksWhole;
import '../model/block_metrics.dart'
    show kFlowFontPx, kFlowLabelWidth, kFlowLineHeight;
import '../model/diagram_plan.dart';
import '../model/drawing.dart' show Dash, tracedPath;
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import 'loose.dart';
import 'saved.dart';

/// The drawing in [text], a file's or the clipboard's. Null when it is not
/// Excalidraw's.
DiagramPlan? readExcalidraw(String text) {
  final Object? j;
  try {
    j = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (j is! Map ||
      !const {'excalidraw', 'excalidraw/clipboard'}.contains(j['type']) ||
      j['elements'] is! List) {
    return null;
  }
  final files = j['files'] is Map ? j['files'] as Map : const {};
  final all = <String, Map>{};
  for (final (i, e) in (j['elements'] as List).indexed) {
    if (e is Map && e['isDeleted'] != true) all['${e['id'] ?? 'e$i'}'] = e;
  }
  double n(Object? v) =>
      v is num && v.isFinite && v.abs() < 1e6 ? v.toDouble() : 0;
  Rect at(Map e) {
    final w = n(e['width']), h = n(e['height']);
    final r = Rect.fromPoints(Offset(n(e['x']), n(e['y'])),
        Offset(n(e['x']) + w, n(e['y']) + h));
    return Rect.fromLTWH(
        r.left, r.top, math.max(1, r.width), math.max(1, r.height));
  }

  List<Offset> points(Map e) {
    final from = Offset(n(e['x']), n(e['y']));
    final raw = e['points'] is List ? e['points'] as List : const [];
    return _turned([
      for (final p in raw)
        if (p is List && p.length > 1) from + Offset(n(p[0]), n(p[1]))
    ], n(e['angle']));
  }

  // Words that say which shape or arrow they are of.
  final said = <String, Map>{};
  String wordsOf(Map e) =>
      '${e['originalText'] ?? e['text'] ?? ''}'.trim();
  for (final e in all.values) {
    final of = e['containerId'];
    if (e['type'] == 'text' && of is String && all.containsKey(of)) {
      said[of] = e;
    } else if (e['type'] == 'text' && _isPart(e)) {
      // Words of a shape of Openote's that only stand where they are.
      final id = '${e['id']}'.replaceFirst(RegExp(r'-t$'), '');
      if (all.containsKey(id)) said[id] = e;
    }
  }
  double opacity(Map e) => e['opacity'] is num ? n(e['opacity']) / 100 : 1;
  String? line(Map e) {
    final c = '${e['strokeColor'] ?? '#1e1e1e'}';
    return hexOf(c, opacity(e) * alphaOf(c));
  }
  // Hatching lets half of what is behind it through.
  String? fill(Map e) => hexOf('${e['backgroundColor'] ?? ''}');
  double through(Map e) =>
      opacity(e) *
      alphaOf('${e['backgroundColor'] ?? ''}') *
          switch (e['fillStyle']) {
            'hachure' || 'dots' || 'zigzag-line' || 'dashed' => .45,
            'cross-hatch' || 'zigzag' => .7,
            _ => 1,
          };
  double width(Map e) => e['strokeWidth'] is num ? n(e['strokeWidth']) : 1;
  Dash? dashes(Map e) => switch (e['strokeStyle']) {
        'dashed' => (8, 8 + width(e)),
        'dotted' => (1.5, 6 + width(e)),
        _ => null,
      };

  final boxes = <LooseBox>[];
  final arrows = <LooseArrow>[];
  final ink = <PlanLine>[];
  for (final (order, MapEntry(key: id, value: e)) in all.entries.indexed) {
    final turn = n(e['angle']);
    void writing(LooseBox b, Map t) {
      b
        ..words = plainly(wordsOf(t))
        ..text = hexOf('${t['strokeColor'] ?? '#1e1e1e'}', opacity(t))
        ..font = n(t['fontSize']) == 0 ? 20 : n(t['fontSize'])
        ..lineHeight = n(t['lineHeight']) == 0 ? 1.25 : n(t['lineHeight'])
        // Cascadia and Comic Shanns, for code.
        ..mono = const {3, 8}.contains(t['fontFamily'])
        ..align = switch (t['textAlign']) { 'center' => 0, 'right' => 1, _ => -1 };
    }

    void box(FlowShape kind, {bool holds = false, double? radius}) {
      var r = at(e);
      final own = _ownIn(e);
      if (_asSaved(e, all, said[id]) case final own?) {
        boxes.add(_mine(id, own, r, order));
        return;
      }
      final b = LooseBox(id, kind, r,
          fill: fill(e),
          alpha: through(e),
          line: line(e),
          width: width(e),
          dash: dashes(e),
          radius: radius,
          holds: holds,
          order: order);
      if (turn != 0) {
        // Its outline, turned, in the box that then goes round it.
        final edge = tracedPath(FlowLook.of(Block(
                type: BlockType.shape, x: 0, y: 0, content: {
              'shape': kind.wire,
              if (radius != null) 'radius': radius,
            })).outline(r)).first.points;
        final to = _turned([...edge, edge.first], turn, r.center);
        r = _round(to);
        b
          ..at = r
          ..path = [flowRunIn(to, r)];
      }
      if (said[id] case final t?) {
        writing(b, t);
        b
          ..valign = switch (t['verticalAlign']) { 'top' => -1, 'bottom' => 1, _ => 0 }
          ..pad = kind == FlowShape.step && turn == 0 ? const Offset(5, 5) : null;
      }
      if (own != null) {
        // Changed since Openote saved it, but still that shape. What is seen of
        // one Excalidraw has none of is a line drawn round it.
        final seen = all[own['drawn']] ?? e;
        b
          ..kind = FlowShape.of(own['shape'])
          ..fill = fill(seen)
          ..alpha = through(seen)
          ..line = line(seen)
          ..width = width(seen)
          ..dash = dashes(seen);
        if (own['content'] case {'path': final List path}) {
          b.path = [for (final run in path) if (run is List) [for (final v in run) if (v is num) v.toDouble()]];
        }
        if (b.kind != FlowShape.step) b.radius = null;
        if (flowTextFromTop(b.kind)) {
          b
            ..align = -1
            ..valign = -1;
        }
      }
      boxes.add(b);
    }

    switch (e['type']) {
      case _ when _isPart(e):
        continue; // Drawn by the shape it is part of.
      case 'rectangle' || 'iframe' || 'embeddable':
        final r = at(e), short = r.shortestSide;
        box(FlowShape.step,
            radius: switch (e['roundness']) {
              {'type': 3, 'value': final num v} => math.min(short / 4, v.toDouble()),
              {'type': 3} => math.min(short / 4, 32.0),
              {'type': _} => short / 4,
              _ => 0,
            });
        if (e['type'] != 'rectangle' && boxes.last.words.isEmpty) {
          boxes.last.words = '${e['link'] ?? ''}';
        }
      case 'diamond':
        box(FlowShape.decision);
      case 'ellipse':
        final r = at(e);
        box(r.width < 70 && (r.width - r.height).abs() < 6
            ? FlowShape.jump
            : FlowShape.ellipse);
      case 'frame' || 'magicframe':
        final r = at(e), name = '${e['name'] ?? ''}'.trim();
        boxes.add(LooseBox(id, FlowShape.frame, r,
            line: 'BBBBBB', width: 2, radius: 8, holds: true, order: order, // stays-english: a colour
            group: name.isEmpty ? null : id));
        if (name.isNotEmpty) {
          boxes.add(LooseBox('$id-name', FlowShape.words,
              Rect.fromLTWH(r.left, r.top - 22, math.min(r.width, 8.0 * name.length), 18),
              words: plainly(name), text: '999999', font: 14, align: -1,
              lineHeight: 1.25, order: order, group: id));
        }
      case 'text':
        final of = e['containerId'];
        // What is in it says it, unless it is of a kind that says nothing.
        if (of is String &&
            all.containsKey(of) &&
            !const {'image', 'line', 'freedraw', 'text', 'frame', 'magicframe'}
                .contains(all[of]!['type'])) {
          continue;
        }
        if (wordsOf(e).isEmpty) continue;
        final r = at(e);
        if (_asSaved(e, all, e) case final own?) {
          // Its box goes round them, and is as big as the page made it.
          boxes.add(_mine(id, own, r, order));
          continue;
        }
        final b = LooseBox(id, FlowShape.words, r, order: order);
        writing(b, e);
        // As its lines came out there. It can be in a box wider than they are.
        b.words = plainly('${e['text'] ?? wordsOf(e)}'.trim());
        final w = math.min(
            r.width,
            b.words
                .split('\n')
                .map((l) => measureWords(l, b.font!, false, mono: b.mono))
                .reduce(math.max));
        // Its fonts sit higher in their lines than ours.
        final up = switch (e['fontFamily']) {
          1 || 5 => .11,
          2 => .09,
          _ => 0.0,
        };
        b.at = Rect.fromLTWH(r.left + (r.width - w) * (b.align + 1) / 2,
            r.top - b.font! * up, w, r.height);
        if ((math.sin(turn).abs() - 1).abs() < .02) {
          b
            ..turned = true
            ..at = Rect.fromCenter(
                center: r.center, width: r.height, height: r.width + 8);
        }
        boxes.add(b);
      case 'image':
        final data = files[e['fileId']], r = at(e);
        final bytes = _picture(data is Map ? '${data['dataURL'] ?? ''}' : '');
        boxes.add(bytes == null
            ? missingPicture(id, r, order: order)
            : LooseBox(id, FlowShape.words, r,
                picture: (bytes: bytes, size: r.size), order: order));
      case 'arrow':
        final p = points(e);
        if (p.length < 2) continue;
        String? on(String k) {
          final b = e[k];
          final to = b is Map ? b['elementId'] : null;
          final t = all[to]?['type'];
          return t == null || t == 'arrow' || t == 'line' ? null : '$to';
        }

        FlowSide? side(String k, Offset p) {
          final t = all[on(k)];
          if (t == null) return null;
          final r = at(t);
          return FlowSide.nearest(Offset(
              (p.dx - r.left) / r.width, (p.dy - r.top) / r.height));
        }

        if (_asSaved(e, all, said[id]) case final own?) {
          final mine = savedArrow(own, p,
              from: on('startBinding'), to: on('endBinding'), order: order);
          if (mine != null) {
            arrows.add(mine);
            continue;
          }
        }
        var first = _tip('${e['startArrowhead'] ?? ''}');
        var last = _tip('${e['endArrowhead'] ?? ''}');
        var ends = ('startBinding', 'endBinding');
        var run = p;
        // One that only points back starts at its other end.
        final turned = _points(first) && !_points(last);
        if (turned) {
          (first, last) = (last, first);
          ends = (ends.$2, ends.$1);
          run = p.reversed.toList();
        }
        final near = (run[run.length - 2] - run.last).distance;
        final tip = last == FlowTip.none ? first : last;
        final most = switch (tip) {
          FlowTip.open => 25.0,
          FlowTip.diamond || FlowTip.hollowDiamond => 11.0,
          _ => 14.0,
        };
        final smooth = p.length > 2 && e['roundness'] != null && e['elbowed'] != true;
        final t = said[id];
        arrows.add(LooseArrow(
            order: order,
            from: on(ends.$1),
            to: on(ends.$2),
            start: run.first,
            end: run.last,
            bends: run.sublist(1, run.length - 1),
            leaves: side(ends.$1, run.first),
            arrives: side(ends.$2, run.last),
            words: t == null ? '' : plainly(wordsOf(t)),
            text: t == null ? null : hexOf('${t['strokeColor']}', opacity(t)),
            font: t == null ? null : n(t['fontSize']),
            label: t == null
                ? null
                : (.5, at(t).center - _along(smooth ? flowThrough(run) : run, .5)),
            color: line(e),
            width: width(e),
            dash: dashes(e),
            radius: e['elbowed'] == true ? 16 : 0,
            route: e['elbowed'] == true
                ? 'elbow'
                : smooth
                    ? 'curve'
                    : 'straight',
            tips: FlowTips(first, last,
                math.min(most, math.max(4, near * .5)))));
      case 'line':
        var p = points(e);
        if (p.length < 2) continue;
        final closed = p.length > 3 && (p.first - p.last).distance < 8;
        if (e['roundness'] != null) p = flowThrough(p);
        if (closed) p = [...p.take(p.length - 1), p.first];
        final r = _round(p);
        boxes.add(LooseBox(id, closed ? FlowShape.step : FlowShape.words, r,
            path: [flowRunIn(p, r)],
            open: !closed,
            fill: closed ? fill(e) : null,
            alpha: through(e),
            line: line(e),
            width: width(e),
            dash: dashes(e),
            order: order));
      case 'freedraw':
        final p = points(e);
        if (p.length < 2) continue;
        ink.add((
          points: p,
          color: switch (line(e)) {
            final c? when c != '1E1E1E' && c != '000000' => c,
            _ => null,
          },
          // It draws a pen as wide as four of its lines, thinner as it goes.
          width: (width(e) * 3.6).clamp(1, 40).toDouble(),
        ));
      case 'selection' || 'laser':
        continue; // Never part of the drawing.
      default:
        // Something newer than this. It is where it was, and says what it did.
        if (said[id] != null || at(e).shortestSide > 4) box(FlowShape.step, radius: 0);
    }
  }
  final state = j['appState'];
  return planOf(boxes, arrows,
      lines: ink,
      page: state is Map ? hexOf('${state['viewBackgroundColor'] ?? ''}') : null);
}

/// The picture in [url], when it is there and is one.
Uint8List? _picture(String url) {
  final comma = url.indexOf(',');
  if (comma < 0 || !url.startsWith('data:')) return null;
  final data = url.substring(comma + 1);
  try {
    final bytes = url.substring(0, comma).contains('base64')
        ? base64.decode(base64.normalize(data))
        : utf8.encode(Uri.decodeComponent(data));
    return looksWhole(bytes) ? bytes : null;
  } on FormatException {
    return null;
  } on ArgumentError {
    return null; // A `%` with nothing after it.
  }
}

FlowTip _tip(String name) => switch (name) {
      '' || 'null' => FlowTip.none,
      'triangle' => FlowTip.arrow,
      'triangle_outline' => FlowTip.hollow,
      'dot' || 'circle' => FlowTip.dot,
      'circle_outline' => FlowTip.hollowDot,
      'diamond' => FlowTip.diamond,
      'diamond_outline' => FlowTip.hollowDiamond,
      'bar' => FlowTip.bar,
      'crowfoot_one' || 'cardinality_one' => FlowTip.one,
      'cardinality_exactly_one' => FlowTip.onlyOne,
      'crowfoot_many' || 'cardinality_many' => FlowTip.many,
      'crowfoot_one_or_many' || 'cardinality_one_or_many' => FlowTip.oneMany,
      'cardinality_zero_or_one' => FlowTip.zeroOne,
      'cardinality_zero_or_many' => FlowTip.zeroMany,
      _ => FlowTip.open,
    };

/// Whether a line with [t] at one end alone goes to that end.
bool _points(FlowTip t) => const {
      FlowTip.arrow, FlowTip.open, FlowTip.hollow, //
      FlowTip.many, FlowTip.oneMany, FlowTip.zeroMany,
    }.contains(t);

Offset _along(List<Offset> run, double t) {
  var total = 0.0;
  for (var i = 1; i < run.length; i++) {
    total += (run[i] - run[i - 1]).distance;
  }
  var left = total * t;
  for (var i = 1; i < run.length; i++) {
    final d = (run[i] - run[i - 1]).distance;
    if (d >= left && d > 0) return Offset.lerp(run[i - 1], run[i], left / d)!;
    left -= d;
  }
  return run.last;
}

/// The box round [points], never quite flat.
Rect _round(List<Offset> points) {
  var r = points.first & Size.zero;
  for (final p in points) {
    r = r.expandToInclude(p & Size.zero);
  }
  return Rect.fromLTWH(
      r.left, r.top, math.max(1, r.width), math.max(1, r.height));
}

/// What Openote wrote on an element it saved: the shape it is there.
Map? _ownIn(Map e) {
  final c = e['customData'], o = c is Map ? c['openote'] : null;
  return o is Map ? o : null;
}

bool _isPart(Map e) => _ownIn(e)?['part'] == true;

/// The shape [own] is, where its outline or its words are at [r].
LooseBox _mine(String id, Map<String, dynamic> own, Rect r, int order) {
  final content = (own['content'] as Map).cast<String, dynamic>();
  final b = Block(type: BlockType.shape, x: 0, y: 0, content: content);
  final kind = FlowShape.ofBlock(b);
  if (own['box'] case [final num x, final num y, final num w, final num h]) {
    r = r.topLeft.translate(x.toDouble(), y.toDouble()) &
        Size(w.toDouble(), h.toDouble());
  } else {
    r = r.inflate(SavedShape.insetOf(FlowLook.of(b)));
  }
  return LooseBox(id, kind, r,
      order: order, words: '${content['text'] ?? ''}', group: own['group'])
    ..keep = content;
}

/// All Openote wrote of [e], while nobody has changed how it looks or what it
/// says since. [all] are the elements round it, and [said] its words.
Map<String, dynamic>? _asSaved(Map e, Map<String, Map> all, Map? said) {
  final own = _ownIn(e);
  if (own == null || own['content'] is! Map) return null;
  return own['sum'] == _sumOf(e, all[own['drawn']], said)
      ? own.cast<String, dynamic>()
      : null;
}

/// [points] turned by [by] about the middle of them all.
List<Offset> _turned(List<Offset> points, double by, [Offset? about]) {
  if (by == 0 || points.isEmpty) return points;
  var r = points.first & Size.zero;
  for (final p in points) {
    r = r.expandToInclude(p & Size.zero);
  }
  final c = about ?? r.center, cos = math.cos(by), sin = math.sin(by);
  return [
    for (final p in points)
      c +
          Offset((p.dx - c.dx) * cos - (p.dy - c.dy) * sin,
              (p.dx - c.dx) * sin + (p.dy - c.dy) * cos)
  ];
}

// ── Writing ──────────────────────────────────────────────────────────────

/// Excalidraw's name for [t].
String? _tipName(FlowTip t) => switch (t) {
      FlowTip.none => null,
      FlowTip.arrow => 'triangle',
      FlowTip.open => 'arrow',
      FlowTip.hollow => 'triangle_outline',
      FlowTip.diamond => 'diamond',
      FlowTip.hollowDiamond => 'diamond_outline',
      FlowTip.dot => 'circle',
      FlowTip.hollowDot => 'circle_outline',
      FlowTip.bar || FlowTip.cross => 'bar',
      // By their first names, which every version of it knows.
      FlowTip.one => 'crowfoot_one',
      FlowTip.onlyOne => 'cardinality_exactly_one',
      FlowTip.many => 'crowfoot_many',
      FlowTip.oneMany => 'crowfoot_one_or_many',
      FlowTip.zeroOne => 'cardinality_zero_or_one',
      FlowTip.zeroMany => 'cardinality_zero_or_many',
    };

/// What everything that another app could change of [e] comes to.
String _sumOf(Map e, [Map? drawn, Map? said]) => sumOf(jsonEncode([
      for (final (of, k) in [
        (e, 'type'), (e, 'strokeColor'), (e, 'backgroundColor'), //
        (e, 'strokeWidth'), (e, 'strokeStyle'), (e, 'opacity'), (e, 'angle'),
        (e, 'startArrowhead'), (e, 'endArrowhead'),
        (drawn, 'strokeColor'), (drawn, 'backgroundColor'),
        (drawn, 'strokeWidth'), (drawn, 'strokeStyle'), (drawn, 'opacity'),
        (said, 'originalText'), (said, 'fontSize'), (said, 'strokeColor'),
        (said, 'textAlign'), (said, 'fontFamily'),
      ])
        switch (of?[k]) {
          final num n => n.toStringAsFixed(3),
          null => '',
          final v => '$v',
        },
    ]));

/// The shapes and arrows among [of] as an Excalidraw file. [pictures] stand in
/// for the boxes they are named for, such as a chart.
String writeExcalidraw(List<Block> of,
    {Map<String, Uint8List> pictures = const {}}) {
  final elements = <Map<String, Object?>>[];
  var seed = 1;
  double n(double v) => (v * 100).roundToDouble() / 100;
  Map<String, Object?> element(String id, String type, Rect r) => {
        'id': id, 'type': type, //
        'x': n(r.left), 'y': n(r.top), 'width': n(r.width), 'height': n(r.height),
        'angle': 0, 'strokeColor': 'transparent', 'backgroundColor': 'transparent',
        'fillStyle': 'solid', 'strokeWidth': 1.6, 'strokeStyle': 'solid',
        'roughness': 0, 'opacity': 100, 'groupIds': <String>[],
        'frameId': null, 'roundness': null, 'seed': seed++, 'version': 1,
        'versionNonce': seed++, 'isDeleted': false,
        'boundElements': <Map<String, String>>[], 'updated': 1, 'link': null,
        'locked': false,
      };
  String dashes(Dash? d) => d == null
      ? 'solid'
      : d.$1 < 3
          ? 'dotted'
          : 'dashed';

  /// The words of [b]: [lines] in [r], or in the middle of it.
  Map<String, Object?> words(Block b, List<String> lines, Rect r,
      {required String colour, int align = 0, int valign = 0, String? of, double turn = 0}) {
    final size = (b.content['fontSize'] as num?)?.toDouble() ?? kFlowFontPx;
    final high = (b.content['lineHeight'] as num?)?.toDouble() ?? kFlowLineHeight;
    return {
      ...element('${b.id}-t', 'text', r),
      'angle': turn,
      'strokeColor': colour,
      'text': lines.join('\n'),
      'originalText': plainWordsOf(b),
      'fontSize': size,
      // Helvetica, or Cascadia for code.
      'fontFamily': b.content['font'] == 'mono' ? 3 : 2,
      'textAlign': const ['left', 'center', 'right'][align + 1],
      'verticalAlign': const ['top', 'middle', 'bottom'][valign + 1],
      'containerId': of, 'lineHeight': high, 'autoResize': of != null, //
    };
  }

  final shapes = [
    for (final b in of)
      if (b.type == BlockType.shape || pictures.containsKey(b.id)) b
  ]..sort((a, b) => a.z.compareTo(b.z));
  final saved = {
    for (final b in shapes)
      if (!pictures.containsKey(b.id)) b.id: SavedShape(b)
  };
  final arrows = [for (final b in of) if (b.type == BlockType.connector) b];
  final files = <String, Object?>{};
  List<Map<String, String>> bound(Block b, {required bool words}) => [
        if (words) {'id': '${b.id}-t', 'type': 'text'},
        for (final c in arrows)
          if (flowTouches(c, b.id)) {'id': c.id, 'type': 'arrow'},
      ];
  // A run of points as a line that is part of [b].
  Map<String, Object?> run(String id, List<Offset> pts) {
    final r = _round(pts);
    return {
      ...element(id, 'line', pts.first & r.size),
      'points': [
        for (final p in pts) [n(p.dx - pts.first.dx), n(p.dy - pts.first.dy)]
      ],
      'lastCommittedPoint': null, 'startBinding': null, 'endBinding': null, //
      'startArrowhead': null, 'endArrowhead': null, 'polygon': pts.first == pts.last,
    };
  }

  void shape(Block b, SavedShape s) {
    final look = s.look, at = s.at, kind = s.kind;
    final line = s.line ?? 'transparent';
    final fill = s.fill == null
        ? 'transparent'
        : s.alpha < 1
            ? '${s.fill}${(s.alpha * 255).round().toRadixString(16).padLeft(2, '0')}'
            : s.fill!;
    final inked = {
      'strokeColor': line,
      'strokeWidth': look.width == 0 ? 1.0 : look.width,
      'strokeStyle': dashes(look.dash),
    };
    // What it has a shape of its own for.
    final round = s.radius;
    final type = look.hasOwnPath
        ? null
        : switch (kind) {
            FlowShape.decision => 'diamond',
            FlowShape.jump || FlowShape.ellipse => 'ellipse',
            FlowShape.words => '',
            _ when round != null && round <= at.shortestSide / 4 + .01 => 'rectangle',
            _ => null,
          };
    final group = [
      '${b.id}-g',
      if (b.groupId != null) b.groupId!,
    ];
    final parts = <Map<String, Object?>>[];
    Map<String, Object?>? drawn;
    if (type == null) {
      for (final (i, r) in s.outline.indexed) {
        final pts = [...r.points, if (r.closed) r.points.first];
        final l = {
          ...run('${b.id}-$i', pts),
          ...inked,
          if (r.closed) 'backgroundColor': fill,
        };
        drawn ??= l;
        parts.add(l);
      }
    }
    for (final (i, r) in s.band.indexed) {
      parts.add({
        ...run('${b.id}-b$i', [...r.points, if (r.closed) r.points.first]),
        'backgroundColor': s.bandFill,
      });
    }
    for (final (i, r) in s.inner.indexed) {
      if (look.width > 0) parts.add({...run('${b.id}-i$i', r.points), ...inked, 'strokeStyle': 'solid'});
    }
    final lines = s.lines, w = s.wordsAt;
    Map<String, Object?>? said;
    if (lines.isNotEmpty) {
      final bold = kind == FlowShape.words && type != null;
      final wide = lines
          .map((l) => measureWords(l, s.font, false))
          .reduce(math.max);
      final long = Size(math.min(wide, w.longestSide + 40), lines.length * s.font * s.lineHeight);
      // Its letters sit higher in their lines than ours do.
      final r = look.turned
          ? Rect.fromCenter(center: w.center, width: long.width, height: long.height)
          : Offset(
                  switch (look.align) {
                    -1 => w.left,
                    1 => w.right - long.width,
                    _ => w.center.dx - long.width / 2,
                  },
                  w.top) &
              long;
      said = words(b, lines, r,
          colour: s.text,
          align: look.align,
          valign: look.valign,
          turn: look.turned ? math.pi * 1.5 : 0,
          // One that is kept to its own place would be put in the middle.
          of: bold || look.turned || look.band != null || flowTextFromTop(kind)
              ? null
              : b.id);
    }
    final own = {
      'openote': {
        'shape': kind.wire,
        if (drawn != null) 'drawn': drawn['id'],
        if (b.groupId != null) 'group': b.groupId,
        // Words alone are as big as they are, and not as their box is.
        if (type == '' && said != null)
          'box': [
            n(s.box.left - (said['x'] as double)),
            n(s.box.top - (said['y'] as double)),
            n(s.box.width),
            n(s.box.height),
          ],
        'content': b.content,
      }
    };
    if (type == '') {
      // Only words: they are what is joined to.
      if (said == null) return;
      elements.add({
        ...said,
        'groupIds': [if (b.groupId != null) b.groupId!],
        'boundElements': bound(b, words: false),
        'customData': own,
      });
      (own['openote'] as Map)['sum'] = _sumOf(elements.last, null, said);
      return;
    }
    final many = parts.isNotEmpty || said != null && said['containerId'] == null;
    final groups = many ? group : [if (b.groupId != null) b.groupId!];
    final e = {
      ...element(b.id, type ?? 'rectangle', at),
      if (type != null) ...{...inked, 'backgroundColor': fill},
      if (type == 'rectangle' && round! > 0) 'roundness': {'type': 3, 'value': n(round)},
      'groupIds': groups,
      'boundElements': bound(b, words: said?['containerId'] != null),
      'customData': own,
    };
    (own['openote'] as Map)['sum'] = _sumOf(e, drawn, said);
    Map<String, Object?> part(Map<String, Object?> p) => {
          ...p,
          'groupIds': groups,
          'customData': {
            'openote': {'part': true}
          },
        };
    // Words in a shape are kept just over it, so one that is only there to
    // have them and be joined to is over what is seen.
    if (type == null) {
      elements
        ..addAll(parts.map(part))
        ..add(e);
    } else {
      elements
        ..add(e)
        ..addAll(parts.map(part));
    }
    if (said != null) {
      elements.add(said['containerId'] == null ? part(said) : {...said, 'groupIds': groups});
    }
  }

  final scene = flowSceneOf(of);
  void arrow(Block c) {
    final path = scene.pathOf(c), look = ArrowLook.of(c);
    final from = flowFrom(c), to = flowTo(c);
    final route = FlowRoute.of(c.content['route']);
    var pts = path.points;
    if (route == FlowRoute.curve && pts.length > 5) {
      // It draws a smooth line through a few by itself.
      final each = math.max(1, (pts.length / 8).round());
      pts = [
        for (var i = 0; i < pts.length - each ~/ 2 - 1; i += each) pts[i],
        pts.last,
      ];
    }
    final r = _round(pts);
    Map<String, Object?>? binding(FlowEnd e, Offset p) {
      final s = saved[e.id];
      if (s == null && !pictures.containsKey(e.id)) return null;
      final box = s?.at ?? flowRectOf(shapes.firstWhere((b) => b.id == e.id));
      final on = partOf(box, p);
      return {
        'elementId': s?.kind == FlowShape.words && s?.look.hasOwnPath == false
            ? '${e.id}-t'
            : e.id,
        'focus': 0,
        'gap': 1,
        'fixedPoint': [
          for (final v in [on.dx, on.dy])
            // A half exactly is taken for not having been said.
            (v - .5).abs() < .0001 ? .5001 : (v * 10000).round() / 10000
        ],
      };
    }

    final square = route == FlowRoute.elbow && look.radius != 0;
    final lines = flowLinesOf(c, kFlowLabelWidth);
    // It writes on the middle of an arrow and nowhere else, so words that are
    // beside one stand there by themselves.
    final beside = lines.isNotEmpty &&
        (look.labelAt(path) - path.middle).distance > 4;
    final groups = [if (beside) '${c.id}-g'];
    final e = {
      ...element(c.id, 'arrow', pts.first & r.size),
      'strokeColor': paperHex(look.line),
      'strokeWidth': look.width,
      'strokeStyle': dashes(look.dash),
      'points': [
        for (final p in pts) [n(p.dx - pts.first.dx), n(p.dy - pts.first.dy)]
      ],
      'lastCommittedPoint': null,
      'startBinding': binding(from, path.start),
      'endBinding': binding(to, path.end),
      'startArrowhead': _tipName(look.tips.start),
      'endArrowhead': _tipName(look.tips.end),
      'elbowed': square,
      if (square) ...{
        'fixedSegments': null, 'startIsSpecial': null, 'endIsSpecial': null, //
      },
      if (route == FlowRoute.curve) 'roundness': {'type': 2},
      'groupIds': groups,
      'boundElements': bound(c, words: lines.isNotEmpty && !beside),
    };
    Map<String, Object?>? said;
    if (lines.isNotEmpty) {
      final size = (c.content['fontSize'] as num?)?.toDouble() ?? kFlowFontPx;
      final high = (c.content['lineHeight'] as num?)?.toDouble() ?? kFlowLineHeight;
      said = words(
          c,
          lines,
          Rect.fromCenter(
              center: look.labelAt(path),
              width: lines.map((l) => measureWords(l, size, false)).reduce(math.max),
              height: lines.length * size * high),
          colour: paperHex(look.text),
          of: beside ? null : c.id);
    }
    elements.add({
      ...e,
      'customData': {
        'openote': {
          'sum': _sumOf(e, null, said),
          'content': {...c.content}..remove('from')..remove('to'),
          ...endsOf(from, to),
          'along': alongOf(pts),
        }
      },
    });
    if (said != null) {
      elements.add({
        ...said,
        'groupIds': groups,
        if (beside) 'customData': {'openote': {'part': true}},
      });
    }
  }

  final under = flowArrowsAt(shapes);
  for (final (i, b) in shapes.indexed) {
    if (i == under) arrows.forEach(arrow);
    if (saved[b.id] case final s?) {
      shape(b, s);
      continue;
    }
    files[b.id] = {
      'mimeType': 'image/png',
      'id': b.id,
      'dataURL': 'data:image/png;base64,${base64Encode(pictures[b.id]!)}',
      'created': 1,
    };
    elements.add({
      ...element(b.id, 'image', flowRectOf(b)),
      'fileId': b.id, 'status': 'saved', 'scale': [1, 1], //
      'boundElements': bound(b, words: false),
    });
  }
  if (under >= shapes.length) arrows.forEach(arrow);
  for (final (i, (_, pts, colour, width)) in inkIn(of).indexed) {
    elements.add({
      ...run('ink$i', pts),
      'type': 'freedraw',
      'strokeColor': colour,
      'strokeWidth': n(width / 3.6),
      'pressures': <double>[],
      'simulatePressure': true,
    });
  }
  return const JsonEncoder.withIndent('  ').convert({
    'type': 'excalidraw',
    'version': 2,
    'source': 'https://openote.org',
    'elements': elements,
    'appState': {'viewBackgroundColor': '#ffffff', 'gridSize': null},
    'files': files,
  });
}
