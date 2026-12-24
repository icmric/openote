/// Reading and writing [Excalidraw](https://excalidraw.com) drawings: JSON,
/// with a list of `elements` that say where they are.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../canvas/drawing_view.dart' show measureWords, paperTint;
import '../model/diagram_plan.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import 'loose.dart';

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
  final said = <String, String>{}, sizes = <String, double>{};
  String wordsOf(Map e) => '${e['originalText'] ?? e['text'] ?? ''}'.trim();
  for (final e in all.values) {
    final of = e['containerId'];
    if (e['type'] == 'text' && of is String && all.containsKey(of)) {
      said[of] = [if (said[of] case final had?) had, wordsOf(e)].join('\n');
      sizes[of] = n(e['fontSize']);
    }
  }

  final boxes = <LooseBox>[];
  final arrows = <LooseArrow>[];
  final lines = <PlanLine>[];
  for (final MapEntry(key: id, value: e) in all.entries) {
    final colour =
        oneColour('${e['strokeColor']}', '${e['backgroundColor']}');
    void box(FlowShape kind, {bool holds = false, String? words}) =>
        boxes.add(LooseBox(id, kind, at(e),
            words: words ?? said[id] ?? '',
            color: colour,
            font: sizes[id],
            holds: holds));
    switch (e['type']) {
      case 'rectangle' || 'iframe' || 'embeddable':
        final r = at(e);
        if (_solid(e) && (r.width < 3 || r.height < 3)) {
          lines.add((
            points: r.width > r.height
                ? [r.centerLeft, r.centerRight]
                : [r.topCenter, r.bottomCenter],
            color: colour,
            width: 1.5
          ));
        } else {
          box(FlowShape.step,
              words: e['type'] == 'rectangle' ? null : '${e['link'] ?? ''}');
        }
      case 'diamond':
        box(FlowShape.decision);
      case 'ellipse':
        final r = at(e);
        box(r.width < 70 && (r.width - r.height).abs() < 6
            ? FlowShape.jump
            : FlowShape.ellipse);
      case 'frame' || 'magicframe':
        box(FlowShape.frame, holds: true, words: '${e['name'] ?? ''}');
      case 'text':
        final of = e['containerId'];
        if (of is String && all.containsKey(of)) continue;
        if (wordsOf(e).isEmpty) continue;
        boxes.add(LooseBox(id, FlowShape.words, at(e),
            words: wordsOf(e),
            font: n(e['fontSize']),
            align: switch (e['textAlign']) { 'center' => 0, 'right' => 1, _ => -1 }));
      case 'image':
        final data = files[e['fileId']];
        final url = data is Map ? '${data['dataURL'] ?? ''}' : '';
        final comma = url.indexOf(',');
        if (comma < 0) continue;
        try {
          final bytes = url.substring(0, comma).contains('base64')
              ? base64.decode(base64.normalize(url.substring(comma + 1)))
              : Uint8List.fromList(
                  utf8.encode(Uri.decodeComponent(url.substring(comma + 1))));
          if (bytes.isEmpty) continue;
          final r = at(e);
          boxes.add(LooseBox(id, FlowShape.words, r,
              picture: (bytes: bytes, size: r.size)));
        } on FormatException {
          continue;
        }
      case 'arrow':
        final p = points(e);
        if (p.length < 2) continue;
        String? on(String k) {
          final b = e[k];
          final to = b is Map ? b['elementId'] : null;
          final t = all[to]?['type'];
          return t == null || t == 'arrow' || t == 'line' ? null : '$to';
        }

        String head(String k) => '${e[k] ?? ''}';
        final first = head('startArrowhead'), last = head('endArrowhead');
        bool many(String h) => h.contains('many');
        final turned = many(first) || first.isNotEmpty && last.isEmpty;
        // The side it is drawn from, which for a bent arrow is most of how it
        // goes.
        FlowSide? side(String k, Offset p) {
          final t = all[on(k)];
          if (t == null) return null;
          final r = at(t);
          final off = {
            FlowSide.top: (p.dy - r.top).abs(),
            FlowSide.right: (p.dx - r.right).abs(),
            FlowSide.bottom: (p.dy - r.bottom).abs(),
            FlowSide.left: (p.dx - r.left).abs(),
          };
          final near = off.entries.reduce((a, b) => b.value < a.value ? b : a);
          return near.value < 16 ? near.key : null;
        }

        final leaves = side('startBinding', p.first);
        final arrives = side('endBinding', p.last);
        arrows.add(LooseArrow(
            leaves: turned ? arrives : leaves,
            arrives: turned ? leaves : arrives,
            from: on(turned ? 'endBinding' : 'startBinding'),
            to: on(turned ? 'startBinding' : 'endBinding'),
            start: turned ? p.last : p.first,
            end: turned ? p.first : p.last,
            words: said[id] ?? '',
            color: colour,
            dashed: const {'dashed', 'dotted'}.contains(e['strokeStyle']),
            route: e['elbowed'] == true
                ? 'elbow'
                : p.length > 2 && e['roundness'] != null
                    ? 'curve'
                    : p.length > 2
                        ? 'elbow'
                        : 'straight',
            heads: many(first) || many(last)
                ? 'many'
                : first.isEmpty && last.isEmpty
                    ? 'none'
                    : first.isNotEmpty && last.isNotEmpty
                        ? 'both'
                        : 'end'));
      case 'line' || 'freedraw':
        final p = points(e);
        if (p.length < 2) continue;
        lines.add((
          points: p,
          color: colour,
          width: (n(e['strokeWidth']) == 0 ? 1.5 : n(e['strokeWidth']))
              .clamp(1, 12)
              .toDouble(),
        ));
    }
  }
  return planOf(boxes, arrows, lines);
}

bool _solid(Map e) => e['backgroundColor'] != 'transparent';

/// [points] turned by [by] about the middle of them all.
List<Offset> _turned(List<Offset> points, double by) {
  if (by == 0 || points.isEmpty) return points;
  var r = points.first & Size.zero;
  for (final p in points) {
    r = r.expandToInclude(p & Size.zero);
  }
  final c = r.center, cos = math.cos(by), sin = math.sin(by);
  return [
    for (final p in points)
      c +
          Offset((p.dx - c.dx) * cos - (p.dy - c.dy) * sin,
              (p.dx - c.dx) * sin + (p.dy - c.dy) * cos)
  ];
}

// ── Writing ──────────────────────────────────────────────────────────────

/// The shapes and arrows among [of] as an Excalidraw file. [pictures] stand in
/// for the boxes they are named for, such as a chart.
String writeExcalidraw(List<Block> of,
    {Map<String, Uint8List> pictures = const {}}) {
  String hex(Object? tint) {
    final c = paperTint('${tint ?? ''}'.isEmpty ? 'soft' : '$tint');
    return '#${[
      for (final v in [c.r, c.g, c.b])
        (v * 255).round().toRadixString(16).padLeft(2, '0')
    ].join()}';
  }

  String fill(Block b) {
    if ('${b.content['color'] ?? ''}'.isEmpty) return '#ffffff';
    final on = Color.alphaBlend(
        paperTint('${b.content['color']}').withValues(alpha: .14),
        paperTint('page'));
    return '#${[
      for (final v in [on.r, on.g, on.b])
        (v * 255).round().toRadixString(16).padLeft(2, '0')
    ].join()}';
  }

  final elements = <Map<String, Object?>>[];
  var seed = 1;
  Map<String, Object?> element(String id, String type, Rect r) => {
        'id': id, 'type': type, //
        'x': r.left, 'y': r.top, 'width': r.width, 'height': r.height,
        'angle': 0, 'strokeColor': '#1e1e1e', 'backgroundColor': 'transparent',
        'fillStyle': 'solid', 'strokeWidth': 1.5, 'strokeStyle': 'solid',
        'roughness': 0, 'opacity': 100, 'groupIds': <String>[],
        'frameId': null, 'roundness': null, 'seed': seed++, 'version': 1,
        'versionNonce': seed++, 'isDeleted': false,
        'boundElements': <Map<String, String>>[], 'updated': 1, 'link': null,
        'locked': false,
      };
  void words(Block b, Rect in_, {bool top = false, String? of}) {
    final t = plainTextOf('${b.content['text'] ?? ''}').trim();
    if (t.isEmpty) return;
    final size = (b.content['fontSize'] as num?)?.toDouble() ?? 14;
    final all = t.split('\n');
    final w = all.map((l) => measureWords(l, size, false)).reduce(math.max);
    final h = all.length * size * 1.25;
    final r = top
        ? Rect.fromLTWH(in_.left + 10, in_.top + 6, w, h)
        : Rect.fromCenter(center: in_.center, width: w, height: h);
    elements.add({
      ...element('${b.id}-t', 'text', r),
      'text': t, 'originalText': t, 'fontSize': size, 'fontFamily': 2,
      'textAlign': top ? 'left' : 'center',
      'verticalAlign': top ? 'top' : 'middle',
      'containerId': of, 'lineHeight': 1.25, 'autoResize': true, //
    });
  }

  final shapes = [
    for (final b in of)
      if (b.type == BlockType.shape || pictures.containsKey(b.id)) b
  ]..sort((a, b) => a.z.compareTo(b.z));
  final has = {for (final b in shapes) b.id: b};
  final arrows = [for (final b in of) if (b.type == BlockType.connector) b];
  final files = <String, Object?>{};
  List<Map<String, String>> bound(Block b, {required bool words}) => [
        if (words && '${b.content['text'] ?? ''}'.trim().isNotEmpty)
          {'id': '${b.id}-t', 'type': 'text'},
        for (final c in arrows)
          if (flowTouches(c, b.id)) {'id': c.id, 'type': 'arrow'},
      ];
  for (final b in shapes) {
    final r = flowRectOf(b);
    if (pictures[b.id] case final p?) {
      files[b.id] = {
        'mimeType': 'image/png',
        'id': b.id,
        'dataURL': 'data:image/png;base64,${base64Encode(p)}',
        'created': 1,
      };
      elements.add({
        ...element(b.id, 'image', r),
        'fileId': b.id, 'status': 'saved', 'scale': [1, 1], //
      });
      continue;
    }
    final kind = FlowShape.ofBlock(b);
    if (kind == FlowShape.words) {
      words(b, r);
      continue;
    }
    final top = flowTextFromTop(kind);
    elements.add({
      ...element(
          b.id,
          switch (kind) {
            FlowShape.decision => 'diamond',
            FlowShape.jump || FlowShape.ellipse || FlowShape.data => 'ellipse',
            _ => 'rectangle',
          },
          r),
      'strokeColor': hex(b.content['color']),
      'backgroundColor': flowIsHollow(kind) ? 'transparent' : fill(b),
      if (kind != FlowShape.decision && kind != FlowShape.sub)
        'roundness': {'type': 3},
      'boundElements': bound(b, words: !top),
    });
    words(b, r, top: top, of: top ? null : b.id);
  }
  final scene = flowSceneOf(of);
  for (final c in arrows) {
    final path = scene.pathOf(c);
    final line = path.line(FlowHeads.none);
    final m = line.computeMetrics().firstOrNull;
    if (m == null) continue;
    Offset on(double t) => m.getTangentForOffset(m.length * t)!.position;
    final route = FlowRoute.of(c.content['route']);
    final points = switch (route) {
      FlowRoute.straight => [on(0), on(1)],
      _ => [for (var i = 0; i <= 8; i++) on(i / 8)],
    };
    var r = points.first & Size.zero;
    for (final p in points) {
      r = r.expandToInclude(p & Size.zero);
    }
    Map<String, Object?>? binding(FlowEnd e) => has[e.id] == null
        ? null
        : {
            'elementId': FlowShape.ofBlock(has[e.id]!) == FlowShape.words
                ? '${e.id}-t'
                : e.id,
            'focus': 0,
            'gap': 1,
          };
    final heads = FlowHeads.of(c.content['heads']);
    elements.add({
      ...element(c.id, 'arrow', points.first & r.size),
      'strokeColor': hex(c.content['color']),
      'strokeStyle': c.content['dash'] == true ? 'dashed' : 'solid',
      'points': [
        for (final p in points) [p.dx - points.first.dx, p.dy - points.first.dy]
      ],
      'lastCommittedPoint': null,
      'startBinding': binding(flowFrom(c)),
      'endBinding': binding(flowTo(c)),
      'startArrowhead': heads == FlowHeads.both ? 'triangle' : null,
      'endArrowhead': switch (heads) {
        FlowHeads.none => null,
        FlowHeads.many => 'crowfoot_many',
        _ => 'triangle',
      },
      'elbowed': false,
      if (route == FlowRoute.curve) 'roundness': {'type': 2},
      'boundElements': bound(c, words: true),
    });
    words(c, Rect.fromCenter(center: path.middle, width: 0, height: 0),
        of: c.id);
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
