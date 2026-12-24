/// Reading and writing [JSON Canvas](https://jsoncanvas.org/spec/1.0/), which
/// is what Obsidian keeps a canvas in: cards with Markdown in them, groups
/// round them and lines between their sides.
///
/// The format has no kinds of shape. The Advanced Canvas plugin has, and what
/// it writes beside the rest (`styleAttributes`) is read and written too: an
/// app that does not know it shows a card.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../model/diagram_plan.dart';
import '../model/drawing.dart' show Dash;
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import 'loose.dart';
import 'saved.dart';

/// The six colours that have a number, as Obsidian shows them, and the grey of
/// what has none.
const _colours = ['C0C0C0', 'E93147', 'EC7500', 'E0AC00', '08B94E', '00BFBC', '7852EE']; // stays-english: colours

String? _colour(Object? c) => c is! String || c.isEmpty
    ? null
    : RegExp(r'^[1-6]$').hasMatch(c)
        ? _colours[int.parse(c)]
        : hexOf(c);

const _wide = 2.0, _font = 16.0;

/// The canvas in [text]. Null when it is not one.
DiagramPlan? readJsonCanvas(String text) {
  final Object? j;
  try {
    j = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (j is! Map || j['nodes'] is! List && j['edges'] is! List) return null;
  List<Map> all(Object? of) => [if (of is List) for (final e in of) if (e is Map) e];
  double? n(Object? v) => v is num && v.isFinite && v.abs() < 1e6 ? v.toDouble() : null;

  final nodes = all(j['nodes']), edges = all(j['edges']);
  final boxes = <LooseBox>[];
  final places = <String, Rect>{};
  for (final (i, e) in nodes.indexed) {
    final x = n(e['x']), y = n(e['y']);
    if (x == null || y == null) continue;
    final id = '${e['id'] ?? 'n$i'}';
    if (places.containsKey(id)) continue;
    final r = Rect.fromLTWH(x, y, math.max(1, (n(e['width']) ?? 250).abs()),
        math.max(1, (n(e['height']) ?? 60).abs()));
    places[id] = r;
    final own = _ownIn(e);
    if (own != null && own['sum'] == _sumOf(e)) {
      final content = (own['content'] as Map).cast<String, dynamic>();
      boxes.add(LooseBox(id, FlowShape.of(content['shape']), _exact(own['at'], r),
          words: '${content['text'] ?? ''}', group: own['group'], order: nodes.length + i)
        ..keep = content);
      continue;
    }
    boxes.addAll(_node(e, id, r, i, nodes.length));
  }

  final arrows = <LooseArrow>[];
  for (final e in edges) {
    final from = '${e['fromNode']}', to = '${e['toNode']}';
    final a = places[from], b = places[to];
    if (a == null || b == null) continue;
    FlowSide? side(Object? s) => FlowSide.values.asNameMap()[s];
    var leaves = side(e['fromSide']), arrives = side(e['toSide']);
    // Over the groups, and under the cards.
    final order = nodes.length;
    final own = _ownIn(e);
    if (own != null && own['sum'] == _sumOf(e)) {
      final [f, t] = [
        for (final k in const ['from', 'to'])
          FlowEnd.of(own[k] is Map ? {...own[k] as Map} : null)
      ];
      arrows.add(LooseArrow(
          from: from, to: to, leaves: f.side, arrives: t.side, order: order)
        ..onStart = f.on
        ..onEnd = t.on
        ..keep = (own['content'] as Map).cast<String, dynamic>());
      continue;
    }
    final style = e['styleAttributes'] is Map ? e['styleAttributes'] as Map : const {};
    FlowTip tip(Object? end, bool usual) {
      if (!(end == null ? usual : end == 'arrow')) return FlowTip.none;
      return switch (style['arrow']) {
        'triangle-outline' => FlowTip.hollow,
        'thin-triangle' || 'halved-triangle' => FlowTip.open,
        'diamond' => FlowTip.diamond,
        'diamond-outline' => FlowTip.hollowDiamond,
        'circle' => FlowTip.dot,
        'circle-outline' => FlowTip.hollowDot,
        'blunt' => FlowTip.bar,
        _ => FlowTip.arrow,
      };
    }

    final tips = FlowTips(tip(e['fromEnd'], false), tip(e['toEnd'], true));
    final label = '${e['label'] ?? ''}'.trim();
    final loop = from == to ? _loop(a, leaves, arrives) : null;
    arrows.add(LooseArrow(
        from: from,
        to: to,
        start: loop?.first,
        bends: loop?.sublist(1, loop.length - 1),
        end: loop?.last,
        leaves: leaves,
        arrives: arrives,
        words: plainly(label),
        text: label.isEmpty ? null : '222222',
        font: label.isEmpty ? null : _font,
        color: _colour(e['color']) ?? _colours.first,
        width: 3,
        dash: _dash('${style['path']}'),
        radius: 0,
        route: loop != null
            ? 'elbow'
            : switch (style['pathfindingMethod']) {
                'square' || 'a-star' => 'elbow',
                'direct' => 'straight',
                _ => 'curve',
              },
        tips: tips,
        order: order));
  }
  return planOf(boxes, arrows);
}

Dash? _dash(String name) => switch (name) {
      'dotted' => (3, 6),
      'dashed' || 'short-dashed' => (8, 8),
      'long-dashed' => (16, 10),
      _ => null,
    };

/// Out of one side of [r] and into another, round the outside.
List<Offset> _loop(Rect r, FlowSide? leaves, FlowSide? arrives) {
  final a = leaves ?? FlowSide.right, b = arrives ?? FlowSide.bottom;
  Offset on(FlowSide s, double by) =>
      r.center +
      Offset(s.out.dx * r.width / 2 - s.out.dy * by, s.out.dy * r.height / 2 + s.out.dx * by);
  final by = a == b ? math.min(20.0, r.shortestSide / 4) : 0.0;
  final from = on(a, -by), to = on(b, by);
  final p = from + a.out * 40, q = to + b.out * 40;
  if (a == b) return [from, p, q, to];
  if (a.out + b.out == Offset.zero) {
    // To the side across from it: past the end of one of the other two.
    final past = Offset(a.out.dy.abs() * (r.width / 2 + 40), -a.out.dx.abs() * (r.height / 2 + 40));
    return [from, p, p + past, q + past, q, to];
  }
  return [from, p, a.out.dx == 0 ? Offset(q.dx, p.dy) : Offset(p.dx, q.dy), q, to];
}

Iterable<LooseBox> _node(Map e, String id, Rect r, int i, int many) {
  final colour = _colour(e['color']);
  final style = e['styleAttributes'] is Map ? e['styleAttributes'] as Map : const {};
  if (e['type'] == 'group') {
    final label = '${e['label'] ?? ''}'.trim();
    return [
      LooseBox(id, FlowShape.frame, r.deflate(_wide / 2),
          line: colour ?? _colours.first,
          fill: colour,
          alpha: .1,
          width: _wide,
          radius: 8,
          holds: true,
          order: i,
          group: label.isEmpty ? null : id),
      if (label.isNotEmpty)
        // Its name is over it, not in it.
        LooseBox('$id-name', FlowShape.words,
            Rect.fromLTWH(r.left, r.top - 34, math.max(r.width, 40), 30),
            words: plainly(label),
            text: colour ?? '5C5C5C', // stays-english: a colour
            font: 20, lineHeight: 1.5, align: -1, order: i, group: id),
    ];
  }
  final shape = switch (style['shape']) {
    'pill' => FlowShape.start,
    'diamond' => FlowShape.decision,
    'parallelogram' => FlowShape.io,
    'circle' => FlowShape.ellipse,
    'predefined-process' => FlowShape.sub,
    'document' => FlowShape.document,
    'database' => FlowShape.data,
    _ => FlowShape.step,
  };
  final bare = style['border'] == 'invisible';
  final box = LooseBox(id, shape, r.deflate(_wide / 2),
      // Nothing is seen through a card.
      fill: colour == null ? 'FFFFFF' : hexOf(colour, .07), // stays-english: a colour
      line: bare ? null : colour ?? _colours.first,
      width: _wide,
      dash: _dash('${style['border']}'),
      radius: shape == FlowShape.step ? 8 : null,
      text: '222222',
      font: _font,
      lineHeight: 1.5,
      order: many + 1 + i);
  void named(String words) => box
    ..words = words
    ..align = 0;
  switch (e['type']) {
    case 'file':
      final file = '${e['file'] ?? ''}'.split(RegExp(r'[/\\]')).last;
      final part = '${e['subpath'] ?? ''}'.replaceAll(RegExp(r'^#\^?'), '').trim();
      // What is in it is in another file, so its name is what there is.
      if (RegExp(r'\.(png|jpe?g|gif|bmp|svg|webp|avif)$', caseSensitive: false).hasMatch(file)) {
        return [
          missingPicture(id, r, order: many + 1 + i, bare: true)
            ..words = plainly(file)
            ..text = '5C5C5C' // stays-english: a colour
            ..font = _font
            ..valign = 1
        ];
      }
      named(plainly([
        file.replaceFirst(RegExp(r'\.md$'), ''),
        if (part.isNotEmpty) part,
      ].join('\n')));
    case 'link':
      named('${e['url'] ?? ''}'.trim());
    default:
      final (:words, :picture) = _fromMarkdown('${e['text'] ?? ''}');
      if (picture != null) {
        return [
          LooseBox(id, FlowShape.words, r,
              words: words,
              picture: (bytes: picture, size: r.size),
              order: many + 1 + i)
        ];
      }
      final centre = style['textAlign'] == 'center' || shape != FlowShape.step;
      box
        ..words = words
        ..align = style['textAlign'] == 'right' ? 1 : centre ? 0 : -1;
      if (!centre) {
        box
          ..valign = -1
          ..pad = Offset(math.min(24, r.width / 8), math.min(18, r.height * .3));
      }
  }
  return [box];
}

/// Where Openote had it to a part of a pixel, while it is still there.
Rect _exact(Object? was, Rect r) {
  if (was is List && was.length == 4 && was.every((v) => v is num && v.isFinite)) {
    final [x, y, w, h] = [for (final v in was) (v as num).toDouble()];
    return Rect.fromLTWH(x.round() == r.left ? x : r.left, y.round() == r.top ? y : r.top,
        w.round() == r.width ? w : r.width, h.round() == r.height ? h : r.height);
  }
  return r;
}

Map? _ownIn(Map e) {
  final o = e['openote'];
  return o is Map && o['content'] is Map ? o : null;
}

/// What another app could change of [e], where it is and how big it is apart.
String _sumOf(Map e) => sumOf(jsonEncode([
      for (final k in const [
        'type', 'text', 'label', 'color', 'fromEnd', 'toEnd', //
        'fromSide', 'toSide', 'fromNode', 'toNode'
      ])
        '${e[k] ?? ''}',
      e['styleAttributes'],
    ]));

// ── Words ────────────────────────────────────────────────────────────────

/// Code and equations, where a `\` is only that.
final _asIs = RegExp(r'```.*?```|`[^`\n]*`|\$\$.*?\$\$|\$[^$\n]+\$', dotAll: true);

String _around(String s, String Function(String) change) {
  final out = StringBuffer();
  var at = 0;
  for (final m in _asIs.allMatches(s)) {
    out
      ..write(change(s.substring(at, m.start)))
      ..write(m[0]);
    at = m.end;
  }
  return '$out${change(s.substring(at))}';
}

final _picture = RegExp(r'!\[[^\]]*\]\((data:image/[^)\s]+)\)');

/// Obsidian's Markdown as Openote's, and the first picture that is itself in
/// it.
({String words, Uint8List? picture}) _fromMarkdown(String text) {
  Uint8List? picture;
  text = text.replaceAll('\r\n', '\n').replaceAllMapped(_picture, (m) {
    picture ??= pictureIn(m[1]!);
    return '';
  });
  final words = _around(
      text,
      (s) => s
          // A file that is shown there is a name here.
          .replaceAllMapped(RegExp(r'!\[\[([^\]|#]+)[^\]]*\]\]'), (m) => plainly(m[1]!.split('/').last))
          .replaceAllMapped(RegExp(r'!\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!)
          .replaceAllMapped(RegExp('</?u>'), (_) => '++')
          .replaceAll(RegExp(r'<br\s*/?>'), '\n')
          .replaceAll(RegExp('%%.*?%%', dotAll: true), '')
          .replaceAllMapped(RegExp(r'\\([\\`*_{}\[\]()#+\-.!~=$|<>^])'), (m) => kept(m[1]!)));
  return (words: words.trim(), picture: picture);
}

/// [words] as Obsidian writes them.
String _toMarkdown(String words) => _around(
    words,
    (s) => escaped(s
        .replaceAllMapped(RegExp(r'\{\{#[0-9a-fA-F]{6} (.*?)\}\}'), (m) => m[1]!)
        .replaceAllMapped(RegExp(r'\+\+(?=\S)(.+?)\+\+(?![\ufeff])'), (m) => '<u>${m[1]}</u>'))).trim();

// ── Writing ──────────────────────────────────────────────────────────────

/// The shape [b] as a node. With [own], what it is here is written beside it,
/// so that it can come back as it was. [picture] stands in for what a card
/// cannot show.
Map<String, Object?> canvasNodeOf(Block b, {bool own = false, Uint8List? picture}) {
  final r = flowRectOf(b);
  final kind = b.type == BlockType.shape ? FlowShape.ofBlock(b) : FlowShape.words;
  final node = <String, Object?>{
    'id': b.id,
    'type': kind == FlowShape.frame && picture == null ? 'group' : 'text',
    'x': r.left.round(),
    'y': r.top.round(),
    'width': math.max(1, r.width.round()),
    'height': math.max(1, r.height.round()),
  };
  if (picture != null) {
    return {
      ...node,
      'text': '![](data:image/png;base64,${base64Encode(picture)})',
      'styleAttributes': {'border': 'invisible'},
    };
  }
  final s = SavedShape(b), words = '${b.content['text'] ?? ''}';
  if (kind == FlowShape.frame) {
    final name = plainWordsOf(b).replaceAll('\n', ' ');
    if (name.isNotEmpty) node['label'] = name;
  } else {
    node['text'] = _toMarkdown(words);
  }
  // The shapes' own default is a colour as well, and it is part of the look.
  if (kind != FlowShape.words && '${b.content['color'] ?? ''}'.isNotEmpty) {
    if (s.line ?? s.fill case final c?) node['color'] = c;
  }
  final style = {
    if (switch (kind) {
      FlowShape.start => 'pill',
      FlowShape.decision => 'diamond',
      FlowShape.io => 'parallelogram',
      FlowShape.jump || FlowShape.ellipse => 'circle',
      FlowShape.sub => 'predefined-process',
      FlowShape.document => 'document',
      FlowShape.data => 'database',
      _ => null,
    }
        case final shape?)
      'shape': shape,
    if (kind == FlowShape.words || s.line == null && kind != FlowShape.frame)
      'border': 'invisible'
    else if (s.look.dash case final d?)
      'border': d.$1 < 4 ? 'dotted' : 'dashed',
    if (kind != FlowShape.frame && s.look.align >= 0)
      'textAlign': s.look.align == 0 ? 'center' : 'right',
  };
  if (style.isNotEmpty) node['styleAttributes'] = style;
  if (own) {
    node['openote'] = {
      'sum': _sumOf(node),
      'content': b.content,
      'at': [r.left, r.top, r.width, r.height],
      if (b.groupId != null) 'group': b.groupId,
    };
  }
  return node;
}

/// The arrow [c] as an edge. Null when an end of it is on nothing, which the
/// format cannot say.
Map<String, Object?>? canvasEdgeOf(Block c, FlowScene scene, {bool own = false}) {
  final from = flowFrom(c), to = flowTo(c);
  if (!scene.has(from.id) || !scene.has(to.id)) return null;
  final path = scene.pathOf(c), look = ArrowLook.of(c);
  final text = plainWordsOf(c).replaceAll('\n', ' ');
  final tips = look.tips;
  final edge = <String, Object?>{
    'id': c.id,
    'fromNode': from.id,
    'fromSide': path.fromSide!.name,
    'fromEnd': tips.start == FlowTip.none ? 'none' : 'arrow',
    'toNode': to.id,
    'toSide': path.toSide!.name,
    'toEnd': tips.end == FlowTip.none ? 'none' : 'arrow',
    if (text.isNotEmpty) 'label': text,
    if ('${c.content['color'] ?? ''}'.isNotEmpty) 'color': paperHex(look.line),
  };
  if (!own) return edge;
  final tip = tips.end == FlowTip.none ? tips.start : tips.end;
  final style = {
    if (look.dash case final d?) 'path': d.$1 < 4 ? 'dotted' : 'short-dashed',
    if (switch (FlowRoute.of(c.content['route'])) {
      FlowRoute.elbow => 'square',
      FlowRoute.straight => 'direct',
      _ => null,
    }
        case final way?)
      'pathfindingMethod': way,
    if (switch (tip) {
      FlowTip.hollow => 'triangle-outline',
      FlowTip.open => 'thin-triangle',
      FlowTip.diamond => 'diamond',
      FlowTip.hollowDiamond => 'diamond-outline',
      FlowTip.dot => 'circle',
      FlowTip.hollowDot => 'circle-outline',
      FlowTip.bar || FlowTip.cross => 'blunt',
      _ => null,
    }
        case final head?)
      'arrow': head,
  };
  if (style.isNotEmpty) edge['styleAttributes'] = style;
  edge['openote'] = {
    'sum': _sumOf(edge),
    'content': {...c.content}..remove('from')..remove('to'),
    'from': c.content['from'],
    'to': c.content['to'],
  };
  return edge;
}

/// Whether a canvas can hold all of the diagram [of]: every arrow has to have
/// something at both its ends, and the format has no drawing by hand.
bool canvasHolds(List<Block> of) {
  final ids = {for (final b in of) if (b.type != BlockType.connector) b.id};
  return ids.isNotEmpty &&
      of.every((b) => switch (b.type) {
            BlockType.connector =>
              ids.contains(flowFrom(b).id) && ids.contains(flowTo(b).id),
            BlockType.shape || BlockType.chart => true,
            _ => false,
          });
}

/// The shapes and arrows among [of] as a canvas. [pictures] stand in for the
/// boxes they are named for, such as a chart.
String writeJsonCanvas(List<Block> of, {Map<String, Uint8List> pictures = const {}}) {
  final scene = flowSceneOf(of);
  final shapes = [
    for (final b in of)
      if (b.type == BlockType.shape || pictures.containsKey(b.id)) b
  ]..sort((a, b) => a.z.compareTo(b.z));
  bool under(Block b) =>
      b.type == BlockType.shape && FlowShape.ofBlock(b) == FlowShape.frame;
  return const JsonEncoder.withIndent('\t').convert({
    'nodes': [
      // The first is at the back.
      for (final b in [...shapes.where(under), ...shapes.where((b) => !under(b))])
        canvasNodeOf(b, own: true, picture: pictures[b.id])
    ],
    'edges': [
      for (final c in of)
        if (c.type == BlockType.connector)
          if (canvasEdgeOf(c, scene, own: true) case final e?) e
    ],
  });
}
