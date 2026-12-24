/// Reading and writing [draw.io](https://www.drawio.com) diagrams.
///
/// A file is `mxfile` holding a `diagram` for each page, each holding an
/// `mxGraphModel` of `mxCell`s, either as XML or squeezed (deflate, then
/// base64). draw.io can also put the whole of that inside a PNG or an SVG it
/// saves, which `diagram_file.dart` takes out.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:xml/xml.dart';

import '../canvas/drawing_view.dart' show paperTint;
import '../model/diagram_plan.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import 'loose.dart';

/// More than this, unpacked, is not a drawing anybody made.
const int kDiagramMost = 40 << 20;

// ── Reading ──────────────────────────────────────────────────────────────

/// The diagrams in [xml], one below another. Null when it is not draw.io's.
DiagramPlan? readDrawio(String xml) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(xml);
  } on XmlException {
    return null;
  }
  final root = doc.rootElement;
  final models = <XmlElement>[];
  if (root.name.local == 'mxGraphModel') {
    models.add(root);
  } else if (root.name.local == 'mxfile') {
    for (final d in root.findElements('diagram')) {
      final model = d.findElements('mxGraphModel').firstOrNull ??
          _unpacked(d.innerText.trim());
      if (model != null) models.add(model);
    }
  } else {
    return null;
  }
  final boxes = <LooseBox>[];
  final arrows = <LooseArrow>[];
  final lines = <PlanLine>[];
  var below = 0.0;
  for (final (i, m) in models.indexed) {
    final page = _Page(m, 'p$i/')..read();
    final r = page.bounds;
    if (r == null) continue;
    final by = Offset(-r.left, below - r.top);
    for (final b in page.boxes) {
      boxes.add(b..at = b.at.shift(by));
    }
    for (final a in page.arrows) {
      arrows.add(a
        ..start = a.start == null ? null : a.start! + by
        ..end = a.end == null ? null : a.end! + by);
    }
    for (final l in page.lines) {
      lines.add((
        points: [for (final p in l.points) p + by],
        color: l.color,
        width: l.width
      ));
    }
    below += r.height + 80;
  }
  return planOf(boxes, arrows, lines);
}

XmlElement? _unpacked(String text) {
  try {
    final xml = Uri.decodeComponent(utf8.decode(
        unpacked(base64.decode(text.replaceAll(RegExp(r'\s'), '')), raw: true)));
    return XmlDocument.parse(xml).rootElement;
  } catch (_) {
    return null; // Not packed this way, or cut short.
  }
}

/// [data] unpacked, up to [kDiagramMost]. Throws past that.
Uint8List unpacked(List<int> data, {bool raw = false}) {
  final sink = _Capped();
  ZLibDecoder(raw: raw).startChunkedConversion(sink)
    ..add(data)
    ..close();
  return sink.bytes.takeBytes();
}

/// Stops a small file from unpacking into something enormous.
class _Capped implements Sink<List<int>> {
  final bytes = BytesBuilder(copy: false);
  @override
  void add(List<int> data) {
    if (bytes.length + data.length > kDiagramMost) {
      throw const FormatException('too big');
    }
    bytes.add(data);
  }

  @override
  void close() {}
}

typedef _Cell = ({XmlElement cell, String value, Map<String, String> style});

class _Page {
  _Page(this.model, this.prefix);
  final XmlElement model;
  final String prefix;
  final cells = <String, _Cell>{};
  final boxes = <LooseBox>[];
  final arrows = <LooseArrow>[];
  final lines = <PlanLine>[];

  /// Rows of a table answer for the table: an arrow to one is an arrow to it.
  final standsFor = <String, String>{};

  Rect? get bounds {
    Rect? r;
    void add(Rect x) => r = r?.expandToInclude(x) ?? x;
    for (final b in boxes) {
      add(b.at);
    }
    for (final p in [
      for (final a in arrows) ...[a.start, a.end],
      for (final l in lines) ...l.points
    ]) {
      if (p != null) add(p & Size.zero);
    }
    return r;
  }

  void read() {
    for (final e in model.descendantElements) {
      final wrapped = e.name.local == 'UserObject' || e.name.local == 'object';
      final cell = wrapped
          ? e.findElements('mxCell').firstOrNull
          : e.name.local == 'mxCell' && e.getAttribute('id') != null
              ? e
              : null;
      final id = e.getAttribute('id');
      if (cell == null || id == null) continue;
      cells[id] = (
        cell: cell,
        value: e.getAttribute(wrapped ? 'label' : 'value') ?? '',
        style: _styleOf(cell.getAttribute('style') ?? ''),
      );
    }
    final under = <String, List<String>>{};
    for (final e in cells.entries) {
      if (e.value.cell.getAttribute('vertex') == '1') {
        (under[e.value.cell.getAttribute('parent') ?? ''] ??= []).add(e.key);
      }
    }
    final eaten = <String>{};
    for (final MapEntry(key: id, value: c) in cells.entries) {
      if (c.cell.getAttribute('vertex') != '1' ||
          eaten.contains(id) ||
          _hidden(id)) {
        continue;
      }
      final parent = cells[c.cell.getAttribute('parent')];
      if (parent?.cell.getAttribute('edge') == '1') continue; // its words
      final at = _placeOf(id);
      if (at == null) continue;
      final kids = under[id] ?? const [];
      if (_isTable(c, kids)) {
        void eat(String k) {
          eaten.add(k);
          standsFor[k] = id;
          (under[k] ?? const <String>[]).forEach(eat);
        }

        String row(String k) => [
              if (cells[k]!.value.isNotEmpty) _said(cells[k]!.value),
              for (final cell in under[k] ?? const <String>[])
                _said(cells[cell]!.value)
            ].where((t) => t.isNotEmpty).join(' ').replaceAll('\n', ' ');
        final rows = [for (final k in kids) row(k)]
          ..removeWhere((t) => t.isEmpty);
        kids.forEach(eat);
        final box = _box(id, c, at, FlowShape.entity);
        boxes.add(box..words = [_said(c.value).replaceAll('\n', ' '), ...rows].join('\n'));
        continue;
      }
      _shape(id, c, at, kids.isNotEmpty);
    }
    for (final MapEntry(key: id, value: c) in cells.entries) {
      if (c.cell.getAttribute('edge') == '1' && !_hidden(id)) _arrow(id, c);
    }
  }

  bool _hidden(String id) {
    String? at = id;
    for (var i = 0; at != null && i < 50; i++) {
      final c = cells[at]?.cell;
      if (c?.getAttribute('visible') == '0') return true;
      at = c?.getAttribute('parent');
    }
    return false;
  }

  static Map<String, String> _styleOf(String s) {
    final out = <String, String>{};
    for (final (i, p) in s.split(';').indexed) {
      final eq = p.indexOf('=');
      if (eq > 0) {
        out[p.substring(0, eq).trim()] = p.substring(eq + 1).trim();
      } else if (p.trim().isNotEmpty) {
        // A style by name: the first is the shape.
        if (i == 0) out[''] = p.trim();
        out.putIfAbsent(p.trim(), () => '1');
      }
    }
    return out;
  }

  static double? _num(String? s) {
    final v = double.tryParse(s ?? '');
    return v != null && v.isFinite && v.abs() < 1e6 ? v : null;
  }

  static XmlElement? _geometry(XmlElement cell) =>
      cell.findElements('mxGeometry').firstOrNull;

  /// Where a cell is on the page: its own place is from its parent's corner.
  Rect? _placeOf(String id) {
    final g = _geometry(cells[id]!.cell);
    if (g == null) return null;
    double n(XmlElement g, String k) => _num(g.getAttribute(k)) ?? 0;
    final w = n(g, 'width'), h = n(g, 'height');
    return _cornerOf(cells[id]!.cell.getAttribute('parent')) +
            Offset(n(g, 'x'), n(g, 'y')) &
        Size(math.max(w, 1), math.max(h, 1));
  }

  Offset _cornerOf(String? id) {
    var at = Offset.zero;
    for (var i = 0; i < 50; i++) {
      final c = cells[id]?.cell;
      if (c == null) break;
      if (c.getAttribute('vertex') == '1') {
        final g = _geometry(c);
        at += Offset(_num(g?.getAttribute('x')) ?? 0,
            _num(g?.getAttribute('y')) ?? 0);
      }
      id = c.getAttribute('parent');
    }
    return at;
  }

  /// A heading over rows, as a database's table is drawn.
  bool _isTable(_Cell c, List<String> kids) {
    if (kids.isEmpty) return false;
    if ((c.style['shape'] ?? c.style['']) == 'table') return true;
    return (c.style[''] == 'swimlane' || c.style['shape'] == 'swimlane') &&
        c.style['childLayout'] == 'stackLayout' &&
        kids.every((k) {
          final s = cells[k]!.style;
          return s[''] == 'text' ||
              s[''] == 'line' ||
              s['shape'] == 'partialRectangle' ||
              s['shape'] == 'tableRow';
        });
  }

  LooseBox _box(String id, _Cell c, Rect at, FlowShape kind) {
    final s = c.style;
    return LooseBox('$prefix$id', kind, at,
        words: _said(c.value),
        color: oneColour(s['strokeColor'], s['fillColor']),
        font: _fontOf(c.value) ?? _num(s['fontSize']) ?? 12,
        align: switch (s['align']) { 'left' => -1, 'right' => 1, _ => 0 },
        holds: s['container'] == '1' ||
            s[''] == 'swimlane' ||
            s['shape'] == 'swimlane');
  }

  /// The size most of a label is written in, when the label itself says.
  static double? _fontOf(String label) {
    final sizes = [
      for (final m in RegExp(r'font-size:\s*([\d.]+)px').allMatches(label))
        if (double.tryParse(m.group(1)!) case final v? when v > 4 && v < 200) v
    ]..sort();
    return sizes.isEmpty ? null : sizes[(sizes.length - 1) ~/ 2];
  }

  void _shape(String id, _Cell c, Rect at, bool holdsSome) {
    final s = c.style;
    final name = (s['shape'] ?? s[''] ?? '').toLowerCase();
    if (name == 'group' ||
        name.isEmpty &&
            holdsSome &&
            c.value.isEmpty &&
            s['strokeColor'] == 'none' &&
            (s['fillColor'] ?? 'none') == 'none') {
      return; // Nothing to see but what is in it.
    }
    if (name == 'line') {
      final down = at.height > at.width;
      lines.add((
        points: down
            ? [at.topCenter, at.bottomCenter]
            : [at.centerLeft, at.centerRight],
        color: oneColour(s['strokeColor'], null),
        width: _num(s['strokeWidth']) ?? 1.5,
      ));
      return;
    }
    // Written by us: exactly what it was.
    if (s['openote'] case final own?) {
      boxes.add(_box(id, c, at, FlowShape.of(own)));
      return;
    }
    final picture = _pictureIn(s, at.size);
    if (picture != null) {
      boxes.add(_box(id, c, at, FlowShape.words)
        ..picture = picture
        ..font = _num(s['fontSize']));
      return;
    }
    final stencil = s['resIcon'] ?? s['prIcon'] ?? s['grIcon'] ?? name;
    if (name.startsWith('mxgraph.') && s['grIcon'] == null) {
      final known = _stencil(name);
      if (known != null) {
        boxes.add(_box(id, c, at, known));
        return;
      }
      // Its picture is in draw.io, not in the file. What it is, in words, on
      // the nearest shape there is.
      final what = stencil.split('.').last.replaceAll('_', ' ').trim();
      final b = _box(id, c, at, _like(what))
        ..color = oneColour(s['fillColor'], s['strokeColor']);
      if (b.words.isEmpty) {
        b.words = what.isEmpty ? '' : what[0].toUpperCase() + what.substring(1);
      }
      // Its words were under it, with room to spare.
      if (at.width < 110) {
        b.at = Rect.fromCenter(
            center: at.center, width: 110, height: math.max(48, at.height));
      }
      boxes.add(b);
      return;
    }
    final plain = (s['strokeColor'] == 'none') &&
        (s['fillColor'] ?? 'none') == 'none';
    boxes.add(_box(
        id,
        c,
        at,
        switch (name) {
          'text' => FlowShape.words,
          'ellipse' ||
          'cloud' ||
          'umlactor' ||
          'actor' =>
            at.width < 70 && (at.width - at.height).abs() < 6
                ? FlowShape.jump
                : FlowShape.ellipse,
          'rhombus' => FlowShape.decision,
          'parallelogram' => FlowShape.io,
          'document' || 'note' || 'note2' => FlowShape.document,
          'cylinder' || 'cylinder2' || 'cylinder3' || 'datastore' =>
            FlowShape.data,
          'process' || 'process2' => FlowShape.sub,
          _ when plain => FlowShape.words,
          _
              when s['rounded'] == '1' &&
                  (_num(s['arcSize']) ?? 0) >= 40 =>
            FlowShape.start,
          _ => FlowShape.step,
        }));
  }

  static FlowShape? _stencil(String name) => switch (name.split('.').last) {
        'decision' => FlowShape.decision,
        'terminator' || 'start_1' || 'start_2' => FlowShape.start,
        'data' when name.contains('flowchart') => FlowShape.io,
        'document' || 'document2' => FlowShape.document,
        'database' || 'stored_data' || 'direct_data' => FlowShape.data,
        'predefined_process' => FlowShape.sub,
        'on-page_reference' => FlowShape.jump,
        'process' when name.contains('flowchart') => FlowShape.step,
        _ => null,
      };

  static FlowShape _like(String what) {
    final w = what.toLowerCase();
    if (RegExp(r'\b(s3|rds|db|sql|redis|disk)\b|database|dynamo|bucket|storage'
            r'|aurora|table|cache|warehouse|redshift|volume|file system')
        .hasMatch(w)) {
      return FlowShape.data;
    }
    if (RegExp(r'\b(users?|clients?|person|people|actor)\b').hasMatch(w)) {
      return FlowShape.ellipse;
    }
    return FlowShape.step;
  }

  static PlanPicture? _pictureIn(Map<String, String> s, Size size) {
    // `data:image/png,` and then base64: the usual `;base64` would end it.
    final m = RegExp(r'^data:image/([\w.+-]+)(?:;base64)?,(.+)$', dotAll: true)
        .firstMatch(s['image'] ?? '');
    if (m == null) return null;
    try {
      var data = m.group(2)!;
      if (data.contains('%')) data = Uri.decodeComponent(data);
      final bytes = data.trimLeft().startsWith('<')
          ? Uint8List.fromList(utf8.encode(data))
          : base64.decode(base64.normalize(data.trim()));
      return bytes.isEmpty ? null : (bytes: bytes, size: size);
    } on FormatException {
      return null;
    }
  }

  void _arrow(String id, _Cell c) {
    final s = c.style, g = _geometry(c.cell);
    final corner = _cornerOf(c.cell.getAttribute('parent'));
    Offset? point(String as) {
      for (final p in g?.findElements('mxPoint') ?? const <XmlElement>[]) {
        if (p.getAttribute('as') == as) {
          return corner +
              Offset(_num(p.getAttribute('x')) ?? 0,
                  _num(p.getAttribute('y')) ?? 0);
        }
      }
      return null;
    }

    String? on(String key) {
      var at = c.cell.getAttribute(key);
      at = standsFor[at] ?? at;
      return at != null && cells[at]?.cell.getAttribute('vertex') == '1'
          ? '$prefix$at'
          : null;
    }

    bool head(String k, String usual) {
      final v = s[k] ?? usual;
      return v != 'none' && v.isNotEmpty;
    }

    final words = [
      _said(c.value),
      for (final e in cells.entries)
        if (e.value.cell.getAttribute('parent') == id) _said(e.value.value)
    ].where((t) => t.isNotEmpty).join(' ');
    final first = head('startArrow', 'none'), last = head('endArrow', 'classic');
    final many = RegExp('ERmany|ERoneToMany|ERzeroToMany');
    final crow = many.hasMatch('${s['endArrow']}');
    final from = on('source'), to = on('target');
    final start = point('sourcePoint'), end = point('targetPoint');
    final turned = !crow &&
        (many.hasMatch('${s['startArrow']}') || first && !last);
    final edge = s['edgeStyle'] ?? s[''] ?? '';
    FlowSide? side(String k) {
      final x = _num(s['${k}X']), y = _num(s['${k}Y']);
      if (x == null || y == null) return null;
      if (y <= 0 && x > 0 && x < 1) return FlowSide.top;
      if (y >= 1 && x > 0 && x < 1) return FlowSide.bottom;
      if (x <= 0) return FlowSide.left;
      return x >= 1 ? FlowSide.right : null;
    }

    final a = LooseArrow(
        from: turned ? to : from,
        to: turned ? from : to,
        start: turned ? end : start,
        end: turned ? start : end,
        words: words,
        color: oneColour(s['strokeColor'], null),
        dashed: s['dashed'] == '1',
        route: s['curved'] == '1'
            ? 'curve'
            : edge.isEmpty || edge == 'none'
                ? 'straight'
                : 'elbow',
        heads: crow || many.hasMatch('${s['startArrow']}')
            ? 'many'
            : first && last && !'${s['endArrow']}'.startsWith('ER')
                ? 'both'
                : (first || last) &&
                        !'${s['endArrow']}${s['startArrow']}'.contains('ER')
                    ? 'end'
                    : 'none',
        leaves: side(turned ? 'entry' : 'exit'),
        arrives: side(turned ? 'exit' : 'entry'));
    if (a.from == null && a.start == null || a.to == null && a.end == null) {
      return;
    }
    // A line on nothing at either end was drawn, not joined.
    if (a.from == null && a.to == null && a.heads == 'none' && words.isEmpty) {
      final bends = [
        for (final arr in g?.findElements('Array') ?? const <XmlElement>[]) // stays-english: XML
          for (final p in arr.findElements('mxPoint'))
            corner +
                Offset(_num(p.getAttribute('x')) ?? 0,
                    _num(p.getAttribute('y')) ?? 0)
      ];
      lines.add((
        points: [a.start!, ...bends, a.end!],
        color: a.color,
        width: _num(s['strokeWidth']) ?? 1.5,
      ));
      return;
    }
    arrows.add(a);
  }
}

/// A label, which is often HTML, as Markdown: its lines, its bold, italics and
/// lists. The rest of how it looked is left behind.
String _said(String value) {
  if (!value.contains('<') && !value.contains('&')) return value.trim();
  var t = value.replaceAll(RegExp(r'[\r\n]+'), ' ');
  String tag(String names) => '<(?:$names)(?:\\s[^>]*)?>';
  t = t
      .replaceAll(RegExp(r'<(style|script)[^>]*>.*?</\1>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<br\s*/?>|</(div|p|h\d|tr|ul|ol)>', caseSensitive: false), '\n')
      .replaceAll(RegExp(tag('div|p|h\\d'), caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<hr[^>]*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(tag('li'), caseSensitive: false), '\n- ')
      .replaceAll(RegExp(r'</t[dh]>', caseSensitive: false), ' ');
  for (final (names, mark) in const [('b|strong', '**'), ('i|em', '*')]) {
    t = t.replaceAllMapped(
        RegExp('<(?:$names)(?:\\s[^>]*)?>(.*?)</(?:$names)>',
            caseSensitive: false, dotAll: true), (m) {
      final inside = m.group(1)!;
      final bare = inside.trim();
      // Marks round nothing, or over a line's end, would be read as stars.
      if (bare.isEmpty || bare.contains('\n')) return inside;
      final at = inside.indexOf(bare);
      return '${inside.substring(0, at)}$mark$bare$mark'
          '${inside.substring(at + bare.length)}';
    });
  }
  t = _unescaped(t.replaceAll(RegExp('<[^>]*>'), ''));
  return [
    for (final l in t.split('\n'))
      if (l.trim().isNotEmpty) l.trim().replaceAll(RegExp(r'[ \u00a0]+'), ' ')
  ].join('\n');
}

String _unescaped(String t) => t.replaceAllMapped(
        RegExp(r'&(#x?[0-9a-fA-F]{1,6}|\w{2,8});'), (m) {
      final n = m.group(1)!;
      if (n.startsWith('#')) {
        final v = n.startsWith('#x') || n.startsWith('#X')
            ? int.tryParse(n.substring(2), radix: 16)
            : int.tryParse(n.substring(1));
        return v == null || v < 32 || v > 0x10ffff || v >= 0xd800 && v < 0xe000
            ? ' '
            : String.fromCharCode(v);
      }
      return const {
            'nbsp': ' ', 'lt': '<', 'gt': '>', 'amp': '&', 'quot': '"', //
            'apos': "'", 'mdash': '—', 'ndash': '–', 'hellip': '…',
            'rarr': '→', 'larr': '←', 'bull': '•', 'middot': '·',
          }[n] ??
          m.group(0)!;
    });

// ── Writing ──────────────────────────────────────────────────────────────

/// The shapes and arrows among [of] as a draw.io file. [pictures] are drawn in
/// the place of the boxes they are named for: a chart, which draw.io has none
/// of.
String writeDrawio(List<Block> of,
    {Map<String, Uint8List> pictures = const {}}) {
  final out = XmlBuilder();
  final named = {
    for (final (i, b) in of.indexed) b.id: 'n${i + 2}',
  };
  String hex(String tint) => '#${[
        for (final v in [paperTint(tint).r, paperTint(tint).g, paperTint(tint).b])
          (v * 255).round().toRadixString(16).padLeft(2, '0')
      ].join()}';
  String line(Block b) => hex('${b.content['color'] ?? ''}'.isEmpty
      ? 'soft'
      : '${b.content['color']}');
  String words(Block b) => const HtmlEscape(HtmlEscapeMode.element)
      .convert(plainTextOf('${b.content['text'] ?? ''}').trim())
      .replaceAll('\n', '<br>');
  String n(double v) => v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  String fill(Block b) {
    final c = paperTint('${b.content['color'] ?? ''}'.isEmpty
        ? 'page'
        : '${b.content['color']}');
    final p = paperTint('page');
    final on = Color.alphaBlend(c.withValues(alpha: .14), p);
    return '#${[
      for (final v in [on.r, on.g, on.b])
        (v * 255).round().toRadixString(16).padLeft(2, '0')
    ].join()}';
  }

  final shapes = [
    for (final b in of)
      if (b.type == BlockType.shape || pictures.containsKey(b.id)) b
  ]..sort((a, b) => a.z.compareTo(b.z));
  out.element('mxfile', attributes: {'host': 'Openote'}, nest: () {
    // stays-english: the app's name
    out.element('diagram', attributes: {'id': 'openote', 'name': 'Openote'},
        nest: () {
      out.element('mxGraphModel', attributes: {'grid': '1', 'page': '0'},
          nest: () {
        out.element('root', nest: () {
          out.element('mxCell', attributes: {'id': '0'});
          out.element('mxCell', attributes: {'id': '1', 'parent': '0'});
          void cell(Block b, Map<String, String> more, void Function() nest) =>
              out.element('mxCell',
                  attributes: {'id': named[b.id]!, 'parent': '1', ...more},
                  nest: nest);
          for (final b in shapes) {
            final r = flowRectOf(b);
            final picture = pictures[b.id];
            final kind = FlowShape.ofBlock(b);
            final style = picture != null
                ? 'shape=image;imageAspect=0;image=data:image/png,'
                    '${base64Encode(picture)};'
                : '${switch (kind) {
                    FlowShape.start => 'rounded=1;arcSize=50;',
                    FlowShape.step => 'rounded=1;arcSize=12;',
                    FlowShape.decision => 'rhombus;',
                    FlowShape.io =>
                      'shape=parallelogram;perimeter=parallelogramPerimeter;'
                          'fixedSize=1;',
                    FlowShape.document => 'shape=document;boundedLbl=1;',
                    FlowShape.data => 'shape=cylinder3;boundedLbl=1;size=12;',
                    FlowShape.sub => 'shape=process;',
                    FlowShape.jump || FlowShape.ellipse => 'ellipse;',
                    FlowShape.entity => 'rounded=1;arcSize=4;align=left;'
                        'verticalAlign=top;spacingLeft=6;',
                    FlowShape.words => 'text;strokeColor=none;fillColor=none;',
                    FlowShape.frame => 'rounded=1;arcSize=2;fillColor=none;'
                        'align=left;verticalAlign=top;spacingLeft=6;'
                        'container=0;pointerEvents=0;',
                  }}openote=${kind.wire};whiteSpace=wrap;html=1;'
                    'fontFamily=Inter;'
                    'fontSize=${n((b.content['fontSize'] as num?)?.toDouble() ?? 14)};'
                    '${flowIsHollow(kind) ? '' : 'fillColor=${fill(b)};'}'
                    '${flowHasOutline(kind) ? 'strokeColor=${line(b)};strokeWidth=1.6;' : ''}';
            cell(b, {
              'value': picture == null ? words(b) : '',
              'style': style,
              'vertex': '1',
            }, () {
              out.element('mxGeometry', attributes: {
                'x': n(r.left), 'y': n(r.top), //
                'width': n(r.width), 'height': n(r.height), 'as': 'geometry',
              });
            });
          }
          final has = {for (final b in shapes) b.id};
          final scene = flowSceneOf(of);
          for (final c in of) {
            if (c.type != BlockType.connector) continue;
            final from = flowFrom(c), to = flowTo(c), path = scene.pathOf(c);
            String side(String k, FlowSide? s) => switch (s) {
                  FlowSide.top => '${k}X=0.5;${k}Y=0;',
                  FlowSide.right => '${k}X=1;${k}Y=0.5;',
                  FlowSide.bottom => '${k}X=0.5;${k}Y=1;',
                  FlowSide.left => '${k}X=0;${k}Y=0.5;',
                  null => '',
                };
            final style = '${switch (FlowRoute.of(c.content['route'])) {
              FlowRoute.elbow =>
                'edgeStyle=orthogonalEdgeStyle;rounded=1;jettySize=auto;',
              FlowRoute.curve => 'edgeStyle=orthogonalEdgeStyle;curved=1;',
              FlowRoute.straight => 'edgeStyle=none;',
            }}${switch (FlowHeads.of(c.content['heads'])) {
              FlowHeads.end => 'endArrow=block;',
              FlowHeads.both => 'endArrow=block;startArrow=block;',
              FlowHeads.none => 'endArrow=none;',
              FlowHeads.many => 'endArrow=ERmany;',
            }}${c.content['dash'] == true ? 'dashed=1;' : ''}'
                '${side('exit', path.fromSide)}${side('entry', path.toSide)}'
                'html=1;fontFamily=Inter;fontSize=14;strokeWidth=1.6;'
                'strokeColor=${line(c)};';
            cell(c, {
              'value': words(c),
              'style': style,
              'edge': '1',
              if (has.contains(from.id)) 'source': named[from.id]!,
              if (has.contains(to.id)) 'target': named[to.id]!,
            }, () {
              out.element('mxGeometry',
                  attributes: {'relative': '1', 'as': 'geometry'}, nest: () {
                for (final (on, at, name) in [
                  (from.id, from.at, 'sourcePoint'),
                  (to.id, to.at, 'targetPoint'),
                ]) {
                  if (has.contains(on)) continue;
                  out.element('mxPoint', attributes: {
                    'x': n(at.dx), 'y': n(at.dy), 'as': name, //
                  });
                }
              });
            });
          }
        });
      });
    });
  });
  return '${out.buildDocument().toXmlString(pretty: true, indent: '  ')}\n';
}
