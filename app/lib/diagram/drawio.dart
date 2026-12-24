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

import '../canvas/drawing_view.dart' show measureWords;
import '../core/picture_bytes.dart' show looksWhole;
import '../model/diagram_plan.dart';
import '../model/drawing.dart' show Dash, Tint, tracedPath;
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import 'drawio_shapes.dart';
import 'loose.dart';
import 'saved.dart';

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
  final ink = <PlanLine>[];
  var below = 0.0;
  String? back;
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
        ..bends = a.bends?.map((p) => p + by).toList()
        ..end = a.end == null ? null : a.end! + by);
    }
    for (final l in page.ink) {
      ink.add((
        points: [for (final p in l.points) p + by],
        color: l.color,
        width: l.width
      ));
    }
    if (i == 0) back = hexOf(m.getAttribute('background'));
    below += r.height + 80;
  }
  return planOf(boxes, arrows, page: back, lines: ink);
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

typedef _Cell = ({XmlElement cell, String value, String raw, Map<String, String> style});


class _Page {
  _Page(this.model, this.prefix);
  final XmlElement model;
  final String prefix;
  final cells = <String, _Cell>{};
  final boxes = <LooseBox>[];
  final arrows = <LooseArrow>[];

  /// Lines drawn by hand in Openote.
  final ink = <PlanLine>[];

  /// Rows of a table answer for the table: an arrow to one is an arrow to it.
  final standsFor = <String, String>{};

  /// Where each cell is, and its place back to front.
  final places = <String, Rect>{};
  late final order = {for (final (i, id) in cells.keys.indexed) id: i * 2};

  Rect? get bounds {
    Rect? r;
    void add(Rect x) => r = r?.expandToInclude(x) ?? x;
    for (final b in boxes) {
      add(b.at);
    }
    for (final p in [
      for (final a in arrows) ...[a.start, ...?a.bends, a.end],
      for (final l in ink) ...l.points,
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
        raw: cell.getAttribute('style') ?? '',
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
              if (cells[k]!.value.isNotEmpty) _said(cells[k]!),
              for (final cell in under[k] ?? const <String>[])
                _said(cells[cell]!)
            ].where((t) => t.isNotEmpty).join(' ').replaceAll('\n', ' ');
        final rows = [
          for (final k in kids)
            if (row(k) case final r when r.isNotEmpty) (r, _placeOf(k)!.height)
        ];
        kids.forEach(eat);
        final head = _num(c.style['startSize']) ?? 23;
        final box = _box(id, c, at, FlowShape.entity);
        // Its name and its rows are lines of one piece of writing, as far
        // apart as its rows were.
        final each = rows.isEmpty
            ? head
            : rows.map((r) => r.$2).reduce((a, b) => a + b) / rows.length;
        boxes.add(box
          ..words = [
            _said(c).replaceAll('\n', ' '),
            for (final r in rows) r.$1
          ].join('\n')
          ..align = -1
          ..valign = -1
          ..pad = Offset(6, math.max(0, head - each) * .8)
          ..lineHeight = each / (box.font ?? 12)
          ..band = head
          ..bandFill = box.fill
          ..fill = _colour(c.style['swimlaneFillColor'], 'none', 1) ??
              (c.style['fillColor'] == 'none' ? null : 'FFFFFF')); // stays-english: a colour
        places[id] = at;
        continue;
      }
      places[id] = at;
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

  static const _styles = {
    'image', 'text', 'label', 'ellipse', 'rhombus', 'triangle', 'swimlane', //
    'group', 'line',
  };

  static Map<String, String> _styleOf(String s) {
    final out = <String, String>{};
    for (final (i, p) in s.split(';').indexed) {
      final eq = p.indexOf('=');
      if (eq > 0) {
        out[p.substring(0, eq).trim()] = p.substring(eq + 1).trim();
      } else if (p.trim().isNotEmpty) {
        // A style by name: the first is the shape, or else one that is known.
        if (i == 0 || !out.containsKey('') && _styles.contains(p.trim())) {
          out[''] = p.trim();
        }
        out.putIfAbsent(p.trim(), () => '1');
      }
    }
    return out;
  }

  /// What Openote wrote of [c], while nobody has changed it since.
  static Map<String, dynamic>? _ownIn(_Cell c, String sum) {
    final own = c.style['openoteOwn'];
    if (own == null) return null;
    try {
      final j = jsonDecode(utf8.decode(base64.decode(own)));
      return j is Map<String, dynamic> &&
              j['sum'] == sum &&
              j['content'] is Map<String, dynamic>
          ? j
          : null;
    } on FormatException {
      return null;
    }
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
    return _cornerOf(cells[id]!.cell.getAttribute('parent')) + _cornerIn(cells[id]!.cell) &
        Size(math.max(w, 1), math.max(h, 1));
  }

  Offset _cornerOf(String? id) {
    var at = Offset.zero;
    for (var i = 0; i < 50; i++) {
      final c = cells[id]?.cell;
      if (c == null) break;
      if (c.getAttribute('vertex') == '1') {
        at += _cornerIn(c);
      }
      id = c.getAttribute('parent');
    }
    return at;
  }

  /// Where a cell's corner is from its parent's, which can be said as a part
  /// of the parent's size and so far from there.
  Offset _cornerIn(XmlElement cell) {
    final g = _geometry(cell);
    double n(XmlElement? g, String k) => _num(g?.getAttribute(k)) ?? 0;
    final at = Offset(n(g, 'x'), n(g, 'y'));
    final parent = cells[cell.getAttribute('parent')]?.cell;
    if (g?.getAttribute('relative') != '1' ||
        parent == null ||
        parent.getAttribute('vertex') != '1') {
      return at;
    }
    final on = _geometry(parent);
    final off = g!
        .findElements('mxPoint')
        .where((p) => p.getAttribute('as') == 'offset')
        .firstOrNull;
    return Offset(at.dx * n(on, 'width') + n(off, 'x'),
        at.dy * n(on, 'height') + n(off, 'y'));
  }

  /// A heading over rows, as a database's table is drawn.
  bool _isTable(_Cell c, List<String> kids) {
    if (kids.isEmpty) return false;
    if ((c.style['shape'] ?? c.style['']) == 'table') {
      // With more across than a name and what it is, it is a grid.
      return kids.every((k) =>
          cells.values
              .where((o) => o.cell.getAttribute('parent') == k)
              .length <=
          2);
    }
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

  /// A colour from a style, over white paper. [usual] is what draw.io takes it
  /// to be when it is left out, or left to be the usual.
  static String? _colour(String? s, String usual, double opacity) {
    var t = s == null || s.isEmpty || s == 'inherit' ? usual : s;
    // One for a light page and one for a dark.
    final both = RegExp(r'^light-dark\(([^,]+(?:\([^)]*\))?),').firstMatch(t);
    if (both != null) t = both.group(1)!;
    return hexOf(t, opacity);
  }

  /// Its dashes are as many times the line's own width.
  static Dash? _dash(Map<String, String> s, double width) {
    if (s['dashed'] != '1') return null;
    final p = [
      for (final v in (s['dashPattern'] ?? '3 3').trim().split(RegExp(r'\s+')))
        _num(v) ?? 3
    ];
    final by = s['fixDash'] == '1' ? 1.0 : math.max(width, .5);
    // Its lines end square, and ours round, which is longer.
    return (
      math.max(.1, p[0] * by - width),
      (p.length > 1 ? p[1] : p[0]) * by + width
    );
  }

  static double _opacity(Map<String, String> s, String of) =>
      (_num(s['opacity']) ?? 100) / 100 * (_num(s['${of}Opacity']) ?? 100) / 100;

  /// [c]'s words by the lines they are on, with how each looks.
  LooseBox _box(String id, _Cell c, Rect at, FlowShape kind) {
    final s = c.style;
    final plain = const {'text', 'image', 'label', 'group'}.contains(s['']) &&
        s[''] != 'label';
    final line = _num(s['strokeWidth']) ?? 1;
    final b = LooseBox('$prefix$id', kind, at,
        order: order[id]!,
        fill: _colour(s['fillColor'] == 'default' ? '#ffffff' : s['fillColor'],
            plain ? 'none' : '#ffffff', 1),
        alpha: _opacity(s, 'fill') * alphaOf(s['fillColor']),
        line: line == 0
            ? null
            : _colour(s['strokeColor'] == 'default' ? '#000000' : s['strokeColor'], plain ? 'none' : '#000000', _opacity(s, 'stroke')),
        width: line,
        dash: _dash(s, line),
        holds: s['container'] == '1' && s['childLayout'] == null && kind == FlowShape.step ||
            s[''] == 'swimlane' ||
            s['shape'] == 'swimlane');
    if (kind == FlowShape.step || kind == FlowShape.frame || kind == FlowShape.words) {
      final part = _num(s['arcSize']);
      b.radius = s['rounded'] != '1'
          ? 0
          : s['absoluteArcSize'] == '1'
              ? (part ?? 20) / 2
              : kind == FlowShape.frame
                  ? (_num(s['startSize']) ?? 23) * (part ?? 15) * 3 / 100
                  : at.shortestSide * (part ?? 15) / 100;
    }
    final said = _Label.of(c);
    final first = said.lines.firstOrNull;
    b
      ..words = said.markdown
      ..text = said.color ?? _colour(s['fontColor'], '#000000', _opacity(s, 'text'))
      ..font = first?.size ?? _num(s['fontSize']) ?? 12
      ..lineHeight = _lineHeight(c.value)
      ..mono = first?.mono ?? false
      ..align = switch (s['align'] ?? (s[''] == 'text' ? 'left' : null)) {
        'left' => -1,
        'right' => 1,
        _ => 0,
      }
      ..valign = switch (s['verticalAlign'] ?? (s[''] == 'text' ? 'top' : null)) {
        'top' => -1,
        'bottom' => 1,
        _ => 0,
      };
    final all = _num(s['spacing']) ?? 2;
    double room(String k) => all + (_num(s['spacing$k']) ?? 0);
    if (b.kind == FlowShape.step || b.kind == FlowShape.words || b.kind == FlowShape.frame) {
      b.pad = Offset(
          b.align > 0 ? room('Right') : room('Left'), // stays-english: draw.io's names
          b.valign == 0 ? 0 : b.valign < 0 ? room('Top') : room('Bottom')); // stays-english: draw.io's names
    }
    return b;
  }

  /// How far apart the lines of [value] are, as so many times its letters.
  static double _lineHeight(String value) {
    final by = _num(RegExp(r'line-height:\s*([\d.]+)\s*[;\x22\x27]')
        .firstMatch(value)
        ?.group(1));
    return by == null || by < .8 || by > 3 ? 1.2 : by;
  }

  /// Put [b] down. What it says is a box of its own where it is outside the
  /// shape, or in more than one size.
  void _add(LooseBox b, _Cell c) {
    final s = c.style;
    final side = s['labelPosition'], over = s['verticalLabelPosition'];
    final said = _Label.of(c);
    boxes.add(b);
    if (b.words.isEmpty) return;
    final out = Offset(side == 'left' ? -1 : side == 'right' ? 1 : 0,
        over == 'top' ? -1 : over == 'bottom' ? 1 : 0);
    final sizes = {for (final l in said.lines) (l.size, l.mono || l.words.isEmpty && b.mono)};
    if (out == Offset.zero && !b.isWords && sizes.length < 2 && !said.lines.any((l) => l.rule)) return;
    final by = _lineHeight(c.value);
    double tall(_Line l) => l.rule ? 6 : l.strut * by;
    double wide(_Line l) =>
        l.mono
            ? plainTextOf(l.words).trim().length * l.size * .6
            : measureWords(plainTextOf(l.words).trim(), l.size, l.bold);
    // What is much too long for its line runs on to others.
    int rows(_Line l) => out != Offset.zero || wide(l) <= b.at.width * 1.15
        ? 1
        : (wide(l) / math.max(b.at.width - 8, 8)).ceil();
    final high = said.lines.fold(0.0, (h, l) => h + tall(l) * rows(l) + l.under);
    final pad = b.pad ?? const Offset(2, 2);
    final at = b.at.translate(b.at.width * out.dx, b.at.height * out.dy);
    var y = switch (out.dy != 0 ? -out.dy.sign : b.valign) {
      -1 => at.top + math.max(pad.dy, 2),
      1 => at.bottom - high - math.max(pad.dy, 2),
      _ => at.center.dy - high / 2,
    };
    final align = out.dx != 0 ? -out.dx.toInt() : b.align;
    final id = b.id;
    if (b.isWords && b.picture == null) {
      boxes.remove(b); // Its words are all there is of it.
    } else {
      b
        ..words = ''
        ..group = id;
    }
    final alone = b.isWords && b.picture == null;
    // Lines of one size together.
    var first = true;
    for (var i = 0; i < said.lines.length;) {
      final l = said.lines[i];
      if (l.rule) {
        final r = Rect.fromLTWH(at.left, y + 2.5, at.width, 1);
        boxes.add(LooseBox('$id/$i', FlowShape.words, r,
            path: [[0, 0, 100, 0]], open: true, line: b.line ?? '808080',
            order: b.order + 1, group: id));
        y += tall(l);
        i++;
        continue;
      }
      if (l.words.isEmpty) {
        y += tall(l) + l.under;
        i++;
        continue;
      }
      var k = i + 1;
      while (k < said.lines.length &&
          said.lines[k - 1].under == 0 &&
          said.lines[k].strut == l.strut &&
          !said.lines[k].rule &&
          said.lines[k].size == l.size &&
          said.lines[k].mono == l.mono &&
          said.lines[k].color == l.color) {
        k++;
      }
      final run = said.lines.sublist(i, k);
      final w = math.max(8.0, run.map(wide).reduce(math.max));
      var h = run.fold(0.0, (h, l) => h + tall(l) * rows(l));
      // What would not fit across is left to run on in the shape's own width.
      final fits = out != Offset.zero || w <= at.width * 1.15;
      // These letters are wider than most, so it can be a line longer here. It
      // is made to fit where it did there, when it nearly does.
      final left = at.bottom - y;
      if (!fits && h > left && h * .7 < left) h = left;
      final x = switch (align) {
        -1 => at.left + pad.dx,
        1 => at.right - pad.dx - w,
        _ => at.center.dx - w / 2,
      };
      boxes.add(LooseBox(alone && first ? id : '$id/$i', FlowShape.words,
          fits ? Rect.fromLTWH(x, y, w, h) : Rect.fromLTWH(at.left, y, at.width, h),
          words: [for (final l in run) l.words].join('\n'),
          text: l.color ?? b.text,
          font: l.size,
          lineHeight: l.strut * by / l.size,
          mono: l.mono,
          align: align,
          valign: fits ? 0 : -1,
          pad: fits ? null : Offset(pad.dx, 0),
          order: b.order + 1,
          // On its own it can go in a shape that it is over.
          group: alone && run.length == said.lines.length ? null : id));
      first = false;
      y += h + run.last.under;
      i = k;
    }
  }

  void _shape(String id, _Cell c, Rect at, bool holdsSome) {
    final s = c.style;
    final name = (s['shape'] ?? s[''] ?? '').toLowerCase();
    if (s['openote'] == 'part') return; // Drawn by the shape it is part of.
    if (s['openote'] == 'ink') {
      ink.add((
        points: [at.center, at.center],
        color: _inkOf(s['fillColor']),
        width: at.width
      ));
      return;
    }
    if (name == 'group' ||
        name.isEmpty &&
            holdsSome &&
            c.value.isEmpty &&
            s['strokeColor'] == 'none' &&
            (s['fillColor'] ?? 'none') == 'none') {
      return; // Nothing to see but what is in it.
    }
    // Written by us, and as it was then: exactly what it is.
    if (_ownIn(c, _sumOf(c.raw, c.value)) case final own?) {
      final content = own['content'] as Map<String, dynamic>;
      final kind = FlowShape.of(content['shape']);
      final by = SavedShape.insetOf(
          FlowLook.of(Block(type: BlockType.shape, x: 0, y: 0, content: content)));
      boxes.add(LooseBox('$prefix$id', kind, at.inflate(by),
          order: order[id]!, words: '${content['text'] ?? ''}', group: own['group'])
        ..keep = content);
      return;
    }
    if (name == 'line') {
      final down = s['direction'] == 'south' || s['direction'] == 'north';
      final b = _box(id, c, at, FlowShape.words)
        ..words = ''
        ..fill = null
        ..line = _colour(s['strokeColor'], '#000000', _opacity(s, 'stroke'))
        ..path = down ? [[50, 0, 50, 100]] : [[0, 50, 100, 50]]
        ..open = true;
      boxes.add(b);
      return;
    }
    final picture = _pictureIn(s, at.size);
    if (picture != null) {
      _add(
          _box(id, c, at, FlowShape.words)
            ..picture = picture
            ..fill = null
            ..line = null,
          c);
      return;
    }
    if (name == 'umllifeline') {
      // A box, and a line down from it. An arrow is to the line.
      final head = math.min(at.height, _num(s['size']) ?? 40);
      final b = _box(id, c, at.topLeft & Size(at.width, head), FlowShape.step)
        ..holds = false;
      boxes.add(LooseBox('$prefix$id/line', FlowShape.words,
          Rect.fromLTWH(at.center.dx - .5, at.top + head, 1, at.height - head),
          path: [[50, 0, 50, 100]], open: true, dash: _dash(const {'dashed': '1'}, b.width),
          line: b.line, width: b.width, order: b.order, group: b.id));
      boxes.add(b..group = b.id);
      return;
    }
    if (name == 'partialrectangle') {
      final b = _box(id, c, at, FlowShape.words);
      bool side(String k) => s[k] != '0';
      final edges = [
        if (side('top')) [0.0, 0.0, 100.0, 0.0],
        if (side('right')) [100.0, 0.0, 100.0, 100.0],
        if (side('bottom')) [0.0, 100.0, 100.0, 100.0],
        if (side('left')) [0.0, 0.0, 0.0, 100.0],
      ];
      if (edges.isNotEmpty && b.line != null) {
        boxes.add(LooseBox('${b.id}/edge', FlowShape.words, at,
            path: edges, open: true, line: b.line, width: b.width, order: b.order,
            group: b.id));
        b.group = b.id;
      }
      _add(b..line = null, c);
      return;
    }
    if (name == 'swimlane') {
      final head = _num(s['startSize']) ?? 23, side = s['horizontal'] == '0';
      final b = _box(id, c, at, FlowShape.frame);
      boxes.add(b
        ..band = head
        ..bandFill = b.fill
        ..fill = _colour(s['swimlaneFillColor'], 'none', 1)
        ..turned = side
        ..valign = 0);
      return;
    }
    // An icon that is not in the file, only where to find it.
    final linked = name == 'image' ? calledAfter(s['image'] ?? '') : null;
    if (name == 'image' && linked == null) {
      final b = _box(id, c, at, FlowShape.step);
      final said = b.words.isNotEmpty;
      final out = s['verticalLabelPosition'] != null || s['labelPosition'] != null;
      final frame = missingPicture(b.id, at, bare: said && !out);
      _add(b
        ..path = frame.path
        ..standsIn = frame.standsIn
        ..radius = null
        ..fill = frame.fill
        ..line = frame.line, c);
      return;
    }
    final stencil = linked ?? s['resIcon'] ?? s['prIcon'] ?? s['grIcon'] ?? name;
    if (linked != null || name.startsWith('mxgraph.')) {
      final known = linked != null ? null : _stencil(name);
      if (known != null) {
        _add(_box(id, c, at, known), c);
        return;
      }
      // Its picture is in draw.io, not in the file. What it is, in words, on
      // the nearest shape there is.
      final what = stencil.split('.').last.replaceAll('_', ' ').trim();
      final called = what.isEmpty ? '' : what[0].toUpperCase() + what.substring(1);
      if (s['grIcon'] != null || name.contains('.group')) {
        // Something that goes round others, with its icon in its corner.
        final b = _box(id, c, at, FlowShape.step)
          ..holds = true
          ..radius = 0;
        b.fill = _colour(s['fillColor'], 'none', _opacity(s, 'fill'));
        _add(b, c);
        return;
      }
      final b = _box(id, c, at, _like(what));
      if (b.line == null || b.fill == null) b.line ??= b.fill ?? '808080';
      if (b.kind == FlowShape.step) b.radius = math.min(6, at.shortestSide / 8);
      if (b.words.isEmpty) {
        boxes.add(b
          ..words = called
          ..text = null
          ..font = math.min(b.font ?? 12, 12));
        return;
      }
      final under = s['verticalLabelPosition'] != null || s['labelPosition'] != null;
      _add(b, c);
      // What it is goes in it when its name is outside it.
      if (under && at.width >= 36) {
        boxes.add(LooseBox('${b.id}/is', FlowShape.words, at.deflate(3),
            words: called, font: 8, lineHeight: 1.1, order: b.order + 1, group: b.id,
            text: b.fill != null && tintLight(b.fill!) < .3 ? 'FFFFFF' : null)); // stays-english: a colour
      }
      return;
    }
    final line = s['strokeColor'] == 'none';
    final plain = (line || name == 'text' && s['strokeColor'] == null) &&
        (s['fillColor'] ?? (name == 'text' ? 'none' : '')) == 'none';
    final kind = switch (name) {
      // Changed since Openote saved it, but still that shape.
      _ when s['openote'] != null => FlowShape.of(s['openote']),
      'text' when plain => FlowShape.words,
      'ellipse' => at.width < 70 && (at.width - at.height).abs() < 6
          ? FlowShape.jump
          : FlowShape.ellipse,
      'rhombus' => FlowShape.decision,
      'parallelogram' => FlowShape.io,
      'document' => FlowShape.document,
      'cylinder' || 'cylinder2' || 'cylinder3' || 'datastore' => FlowShape.data,
      'process' || 'process2' => FlowShape.sub,
      _ when plain => FlowShape.words,
      _ when s['rounded'] == '1' && (_num(s['arcSize']) ?? 0) >= 40 => FlowShape.start,
      _ => FlowShape.step,
    };
    final b = _box(id, c, at, kind);
    if (drawioOutline(name, at.size, s) case final outline?) {
      b
        ..path = flowPathIn(outline, Offset.zero & at.size)
        ..pad ??= Offset(4, name == 'document' ? 4 : 0);
      if (kind == FlowShape.data) {
        b.pad = null; // Its words are under its lid.
      }
    }
    if (_num(s['rotation']) case final turn? when turn % 360 != 0) _turn(b, turn);
    if (s['horizontal'] == '0' && b.path == null) b.turned = true;
    _add(b, c);
  }

  /// [b] turned [by] degrees about its middle.
  static void _turn(LooseBox b, double by) {
    final c = b.at.center, a = by * math.pi / 180;
    final cos = math.cos(a), sin = math.sin(a);
    Offset to(Offset p) =>
        c +
        Offset((p.dx - c.dx) * cos - (p.dy - c.dy) * sin,
            (p.dx - c.dx) * sin + (p.dy - c.dy) * cos);
    final quarter = (by % 180 - 90).abs() < 5;
    final r = Rect.fromCenter(center: c, width: b.at.height, height: b.at.width);
    if (b.isWords) {
      if (!quarter) return;
      b
        ..at = r
        ..turned = true;
      return;
    }
    final look = FlowLook.of(Block(type: BlockType.shape, x: 0, y: 0, content: {
      'shape': b.kind.wire,
      if (b.path != null) 'path': b.path,
      if (b.radius != null) 'radius': b.radius,
    }));
    final runs = [
      for (final run in tracedPath(look.outline(b.at)))
        [for (final p in run.points) to(p), if (run.closed) to(run.points.first)]
    ];
    var box = runs.first.first & Size.zero;
    for (final p in runs.expand((r) => r)) {
      box = box.expandToInclude(p & Size.zero);
    }
    b
      ..at = box
      ..path = [for (final run in runs) flowRunIn(run, box)]
      ..turned = quarter;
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
      return looksWhole(bytes) ? (bytes: bytes, size: size) : null;
    } on FormatException {
      return null;
    } on ArgumentError {
      return null; // A `%` with nothing after it.
    }
  }

  void _arrow(String id, _Cell c) {
    final s = c.style, g = _geometry(c.cell);
    final corner = _cornerOf(c.cell.getAttribute('parent'));
    Offset at(XmlElement p) =>
        corner +
        Offset(_num(p.getAttribute('x')) ?? 0, _num(p.getAttribute('y')) ?? 0);
    Offset? point(String as) {
      for (final p in g?.findElements('mxPoint') ?? const <XmlElement>[]) {
        if (p.getAttribute('as') == as) return at(p);
      }
      return null;
    }

    final bends = [
      for (final arr in g?.findElements('Array') ?? const <XmlElement>[]) // stays-english: XML
        for (final p in arr.findElements('mxPoint')) at(p)
    ];

    final run = s['openote'] == 'ink' ? _both(point) : null;
    if (run != null) {
      ink.add((
        points: [run.$1, ...bends, run.$2],
        color: _inkOf(s['strokeColor']),
        width: _num(s['strokeWidth']) ?? 1
      ));
      return;
    }

    // The cell an end is on, and the box that is drawn for it.
    String? cellOf(String key) {
      final at = c.cell.getAttribute(key);
      return at != null && cells[at]?.cell.getAttribute('vertex') == '1' ? at : null;
    }

    final byId = {for (final b in boxes) b.id: b};
    LooseBox? boxOf(String? cell) =>
        cell == null ? null : byId['$prefix${standsFor[cell] ?? cell}'];
    final source = cellOf('source'), target = cellOf('target');
    final a = boxOf(source), b = boxOf(target);
    // An end on a group, which is not drawn, is at its edge.
    final rA = source == null ? null : _placeOf(source);
    final rB = target == null ? null : _placeOf(target);

    /// The exact place a style gives an end.
    Offset? fixed(String k, Rect? r, LooseBox? on) {
      final x = _num(s['${k}X']), y = _num(s['${k}Y']);
      if (x == null || y == null || r == null) return null;
      var p = r.topLeft +
          Offset(x * r.width + (_num(s['${k}Dx']) ?? 0),
              y * r.height + (_num(s['${k}Dy']) ?? 0));
      if (_isLine(on, r)) return Offset(r.center.dx, p.dy);
      final kind = on?.kind;
      if (s['${k}Perimeter'] != '0' &&
          const {FlowShape.ellipse, FlowShape.jump, FlowShape.decision}.contains(kind) &&
          (p - r.center).distance > 1) {
        p = rimToward(kind!, r, p);
      }
      return p;
    }

    Offset rim(LooseBox? on, Rect r, Offset to) => _isLine(on, r)
        ? Offset(r.center.dx, to.dy.clamp(r.top, r.bottom).toDouble())
        : rimToward(on?.kind ?? FlowShape.step, r, to);

    final edge = s['edgeStyle'] ?? s[''] ?? '';
    final straight = edge.isEmpty || edge == 'none' || edge == 'edgeStyle=none';
    final loose0 = point('sourcePoint'), loose1 = point('targetPoint');
    var start = fixed('exit', rA, a) ?? (rA == null ? loose0 : null);
    var end = fixed('entry', rB, b) ?? (rB == null ? loose1 : null);
    if (start == null && rA == null || end == null && rB == null) return;
    var route = straight ? 'straight' : 'elbow';
    List<Offset>? way;
    if (straight) {
      start ??= rim(a, rA!, bends.firstOrNull ?? end ?? _middle(b, rB!, rA));
      end ??= rim(b, rB!, bends.lastOrNull ?? start);
      way = bends;
    } else if (edge.startsWith('entityRelation')) {
      // It comes out level for a way at each end: towards the other one, or
      // on the right where they are above one another.
      bool left(Offset? at, Rect? r, Rect? other) => at != null && r != null
          ? (at.dx - r.left).abs() < (at.dx - r.right).abs()
          : r != null && other != null && other.right < r.left;
      final l0 = left(start, rA, rB), l1 = left(end, rB, rA);
      start ??= l0 ? rA!.centerLeft : rA!.centerRight;
      end ??= l1 ? rB!.centerLeft : rB!.centerRight;
      if (l0 == l1) {
        final x = l0
            ? math.min(start.dx, end.dx) - 30
            : math.max(start.dx, end.dx) + 30;
        way = [Offset(x, start.dy), Offset(x, end.dy)];
      } else {
        final a = start.translate(l0 ? -30 : 30, 0), b = end.translate(l1 ? -30 : 30, 0);
        final mid = (start.dy + end.dy) / 2;
        way = (a.dx < b.dx) == l0
            ? [a, Offset(a.dx, mid), Offset(b.dx, mid), b]
            : [a, b];
      }
    } else if (bends.isNotEmpty) {
      (start, way, end) = _square(start, rA, bends, end, rB,
          upright: edge.startsWith('elbow') && s['elbow'] == 'vertical');
    }
    if (s['curved'] == '1') {
      if (way == null) {
        route = 'curve';
      } else if (way.isNotEmpty) {
        way = _rounded([start!, ...way, end!]);
        way = way.sublist(1, way.length - 1);
        route = 'curve';
      }
    }

    if (start != null && end != null) {
      // Written by us, with both ends and every bend where they were.
      final own = _ownIn(c, _sumOf(c.raw, c.value));
      final mine = own == null
          ? null
          : savedArrow(own, [start, ...bends, end],
              from: a?.id, to: b?.id, order: order[id]!);
      if (mine != null) {
        arrows.add(mine);
        return;
      }
    }

    // Words, on it and beside it.
    final all = [
      if (c.value.isNotEmpty) (c, g),
      for (final e in cells.entries)
        if (e.value.cell.getAttribute('parent') == id &&
            e.value.cell.getAttribute('vertex') == '1' &&
            e.value.value.isNotEmpty)
          (e.value, _geometry(e.value.cell))
    ];
    (double, Offset) place(XmlElement? g) {
      final off = g == null
          ? null
          : g.findElements('mxPoint').where((p) => p.getAttribute('as') == 'offset').firstOrNull;
      final t = g?.getAttribute('relative') == '1'
          ? ((_num(g?.getAttribute('x')) ?? 0) / 2 + .5).clamp(0.0, 1.0)
          : .5;
      final up = g?.getAttribute('relative') == '1' ? _num(g?.getAttribute('y')) ?? 0 : 0.0;
      var by = Offset(_num(off?.getAttribute('x')) ?? 0, _num(off?.getAttribute('y')) ?? 0);
      if (up != 0) {
        final d = way == null
            ? const Offset(1, 0)
            : _wayAt([start!, ...way, end!], t);
        by += Offset(d.dy * up, -d.dx * up);
      }
      return (t, by);
    }

    var said = all.firstOrNull;
    final known = way != null && start != null && end != null;
    if (all.length > 1 && known) {
      // The one in the middle is the arrow's. The others stand where they are.
      final run = [start, ...way, end];
      final by = [...all]..sort((a, b) =>
          (place(a.$2).$1 - .5).abs().compareTo((place(b.$2).$1 - .5).abs()));
      said = by.first;
      for (final (i, (cell, g)) in by.skip(1).indexed) {
        final (t, off) = place(g);
        final label = _box(id, cell, Rect.zero, FlowShape.words);
        final w = label.words
            .split('\n')
            .map((l) => measureWords(plainTextOf(l).trim(), label.font!, false))
            .reduce(math.max);
        final h = label.font! * 1.2 * label.words.split('\n').length;
        final p = _pointAt(run, t) + off;
        // Words at an end are written away from it, unless they say.
        final x = switch (cell.style['align']) {
          'left' => p.dx + w / 2 + 2,
          'right' => p.dx - w / 2 - 2,
          _ => p.dx,
        };
        final y = switch (cell.style['verticalAlign']) {
          'top' => p.dy + h / 2 + 2,
          'bottom' => p.dy - h / 2 - 2,
          _ => p.dy,
        };
        boxes.add(LooseBox('$prefix$id/said$i', FlowShape.words,
            Rect.fromCenter(center: Offset(x, y), width: math.max(8, w), height: h),
            words: label.words, text: label.text, font: label.font,
            lineHeight: 1.2, order: order[id]!, group: '$prefix$id/said$i'));
      }
    }
    final label = said == null ? null : _box(id, said.$1, Rect.zero, FlowShape.words);
    final words = known || all.length < 2
        ? label?.words ?? ''
        : [for (final (c, _) in all) _said(c)].join(' ');

    var first = _tip(s['startArrow'] ?? 'none', s['startFill'] != '0');
    var last = _tip(s['endArrow'] ?? 'classic', s['endFill'] != '0');
    final width = _num(s['strokeWidth']) ?? 1;
    final crows = const {FlowTip.many, FlowTip.oneMany, FlowTip.zeroMany};
    final turned = !crows.contains(last) &&
        (crows.contains(first) || first != FlowTip.none && last == FlowTip.none);
    final asked = (_num(s[last == FlowTip.none ? 'startSize' : 'endSize']) ?? 6) + width;
    final tip = last == FlowTip.none ? first : last;
    FlowSide? side(String k) {
      final x = _num(s['${k}X']), y = _num(s['${k}Y']);
      return x == null || y == null ? null : FlowSide.nearest(Offset(x, y));
    }

    final (t, off) = said == null ? (.5, Offset.zero) : place(said.$2);
    if (turned) (first, last) = (last, first);
    final leaves = side('exit'), arrives = side('entry');
    arrows.add(LooseArrow(
        order: order[id]!,
        from: turned ? b?.id : a?.id,
        to: turned ? a?.id : b?.id,
        start: turned ? end : start,
        end: turned ? start : end,
        bends: turned ? way?.reversed.toList() : way,
        words: words,
        text: label?.text,
        font: label?.font,
        label: said == null ? null : (turned ? 1 - t : t, off),
        color: _colour(s['strokeColor'], '#000000', _opacity(s, 'stroke')),
        width: width,
        dash: _dash(s, width),
        radius: s['rounded'] == '0' ? 0 : (_num(s['arcSize']) ?? 20) / 2,
        route: route,
        leaves: turned ? arrives : leaves,
        arrives: turned ? leaves : arrives,
        tips: FlowTips(
            first,
            last,
            (asked *
                        (tip == FlowTip.diamond || tip == FlowTip.hollowDiamond
                            ? .55
                            : 1.15))
                    .clamp(4, 40)
                    .toDouble())));
  }

  /// The colour of a line drawn by hand. Null for the page's own.
  static String? _inkOf(String? s) => switch (_colour(s, '#000000', 1)) {
        final c? when '#$c'.toLowerCase() != paperHex(Tint.text) => c,
        _ => null,
      };

  static (Offset, Offset)? _both(Offset? Function(String) point) =>
      switch ((point('sourcePoint'), point('targetPoint'))) {
        (final a?, final b?) => (a, b),
        _ => null,
      };

  /// Whether [on] is the line under a box, which an arrow is to the middle of.
  bool _isLine(LooseBox? on, Rect r) =>
      on != null && byLine.contains(on.id) && r.height > on.at.height + 1;
  late final byLine = {
    for (final b in boxes)
      if (b.id.endsWith('/line')) b.id.substring(0, b.id.length - 5)
  };

  Offset _middle(LooseBox? on, Rect r, Rect? from) => _isLine(on, r)
      ? Offset(r.center.dx, from?.center.dy ?? r.center.dy)
      : r.center;
}

/// A line of level and upright pieces by way of [bends], as draw.io draws one:
/// an end with no place of its own is where the line comes straight in.
(Offset, List<Offset>, Offset) _square(
    Offset? start, Rect? a, List<Offset> bends, Offset? end, Rect? b,
    {bool upright = false}) {
  // Where a line to [p] leaves [r], and whether it leaves up or down.
  (Offset, bool) out(Offset? at, Rect? r, Offset p) {
    if (at != null) {
      if (r == null) return (at, (p.dy - at.dy).abs() > (p.dx - at.dx).abs());
      final on = Offset((at.dx - r.left) / r.width, (at.dy - r.top) / r.height);
      return (at, FlowSide.nearest(on).out.dx == 0);
    }
    if (p.dx > r!.left && p.dx < r.right) {
      return (Offset(p.dx, p.dy < r.center.dy ? r.top : r.bottom), true);
    }
    if (p.dy > r.top && p.dy < r.bottom) {
      return (Offset(p.dx < r.center.dx ? r.left : r.right, p.dy), false);
    }
    return upright
        ? (Offset(r.center.dx, p.dy < r.center.dy ? r.top : r.bottom), true)
        : (Offset(p.dx < r.center.dx ? r.left : r.right, r.center.dy), false);
  }

  final (p0, up0) = out(start, a, bends.first);
  final (p1, up1) = out(end, b, bends.last);
  final run = <Offset>[p0];
  var up = up0;
  void to(Offset q, {bool? arriving}) {
    final p = run.last;
    final dx = (q.dx - p.dx).abs(), dy = (q.dy - p.dy).abs();
    if (dx < 1 || dy < 1) {
      if (dx + dy < 1) return;
      run.add(q);
      up = dx < dy;
      return;
    }
    final first = arriving == null ? up : !arriving;
    run
      ..add(first ? Offset(p.dx, q.dy) : Offset(q.dx, p.dy))
      ..add(q);
    up = !first;
  }

  for (final q in bends) {
    to(q);
  }
  to(p1, arriving: up1);
  return (p0, run.sublist(1, math.max(1, run.length - 1)), p1);
}

/// [run] as draw.io curves it: through the middles between its points.
List<Offset> _rounded(List<Offset> run) {
  if (run.length < 3) return run;
  final out = [run.first];
  var from = run.first;
  for (var i = 1; i + 1 < run.length; i++) {
    final to = i + 2 == run.length ? run.last : (run[i] + run[i + 1]) / 2;
    for (var k = 1; k <= 8; k++) {
      final t = k / 8, u = 1 - t;
      out.add(from * (u * u) + run[i] * (2 * u * t) + to * (t * t));
    }
    from = to;
  }
  return out;
}

/// The point [t] of the way along [run], and which way it goes there.
Offset _pointAt(List<Offset> run, double t) => _on(run, t).$1;
Offset _wayAt(List<Offset> run, double t) => _on(run, t).$2;
(Offset, Offset) _on(List<Offset> run, double t) {
  var left = 0.0;
  for (var i = 1; i < run.length; i++) {
    left += (run[i] - run[i - 1]).distance;
  }
  left *= t;
  for (var i = 1; i < run.length; i++) {
    final d = run[i] - run[i - 1];
    if (d.distance >= left - .001 && d.distance > 0) {
      return (run[i - 1] + d / d.distance * left, d / d.distance);
    }
    left -= d.distance;
  }
  return (run.last, const Offset(1, 0));
}

FlowTip _tip(String name, bool filled) => switch (name) {
      'none' || '' => FlowTip.none,
      'open' || 'openThin' || 'openAsync' || 'async' => FlowTip.open,
      'oval' || 'circle' => filled ? FlowTip.dot : FlowTip.hollowDot,
      'diamond' || 'diamondThin' => filled ? FlowTip.diamond : FlowTip.hollowDiamond,
      'dash' || 'baseDash' => FlowTip.bar,
      'cross' => FlowTip.cross,
      'ERone' => FlowTip.one,
      'ERmandOne' => FlowTip.onlyOne,
      'ERmany' => FlowTip.many,
      'ERoneToMany' => FlowTip.oneMany,
      'ERzeroToOne' => FlowTip.zeroOne,
      'ERzeroToMany' => FlowTip.zeroMany,
      _ => filled ? FlowTip.arrow : FlowTip.hollow,
    };

/// One line of a label, as Markdown, with what is the same all along it.
/// [color] is null for the label's own.
typedef _Line = ({
  String words,
  double size,
  String? color,
  bool bold,
  bool mono,
  bool rule,

  /// The size of letter it is as tall as, and the room kept under it.
  double strut,
  double under
});

/// A label, which is often HTML: its lines, with their bold, italics, colours
/// and sizes.
class _Label {
  _Label(this.lines);
  final List<_Line> lines;

  static final _made = Expando<_Label>();
  static _Label of(_Cell c) => _made[c.cell] ??= _read(c.value, c.style);

  /// The colour of all of it, when it is one.
  late final String? color =
      lines.every((l) => l.words.isEmpty || l.color == lines.first.color)
          ? lines.firstOrNull?.color
          : null;

  String get markdown => [
        for (final l in lines)
          if (!l.rule)
            l.color == color || l.color == null || l.words.isEmpty
                ? l.words
                : '{{#${l.color!.toLowerCase()} ${l.words}}}'
      ].join('\n').trim();

  static _Label _read(String value, Map<String, String> style) {
    // draw.io's own style for a swimlane is bold.
    final how = int.tryParse(
            style['fontStyle'] ?? (style[''] == 'swimlane' ? '1' : '')) ??
        0;
    final base = (
      size: _Page._num(style['fontSize']) ?? 12,
      color: null as String?,
      bold: how & 1 != 0,
      italic: how & 2 != 0,
      under: how & 4 != 0,
      mono: _mono(style['fontFamily']),
    );
    final out = <_Line>[];
    var now = <(String, _Look)>[];
    // Small letters in a paragraph of bigger ones are as far apart as those.
    var strut = base.size;
    // Room between a paragraph and what is above it.
    var gap = false;
    void line({bool always = false}) {
      while (now.isNotEmpty && now.last.$1.trim().isEmpty) {
        now.removeLast();
      }
      while (now.isNotEmpty && now.first.$1.trim().isEmpty) {
        now.removeAt(0);
      }
      if (now.isNotEmpty || always) {
        if (gap && out.isNotEmpty) out.add(_blank(base.size));
        gap = false;
      }
      if (now.isNotEmpty) {
        out.add(_lineOf(now, strut));
      } else if (always && out.isNotEmpty) {
        out.add(_blank(out.last.size));
      }
      now = [];
    }

    if (style['html'] != '1' && !value.contains(RegExp('<|&'))) {
      for (final l in value.trim().split('\n')) {
        now.add((l, base));
        line(always: true);
      }
      return _Label(out);
    }
    final stack = <(String, _Look, double, double)>[];
    var look = base, skip = 0;
    for (final m in RegExp(r'<(/?)([a-zA-Z][\w:]*)([^>]*)>|<!--.*?-->|<|[^<]+', dotAll: true)
        .allMatches(value)) {
      final tag = m.group(2)?.toLowerCase();
      if (tag == null) {
        if (skip > 0 || m.group(0)!.startsWith('<!--')) continue;
        final t = _unescaped(m.group(0)!.replaceAll(RegExp(r'[\r\n\t ]+'), ' '))
            .replaceAll('\u00a0', ' ');
        if (t.isNotEmpty) now.add((t, look));
        continue;
      }
      final closing = m.group(1) == '/', more = m.group(3)!;
      final block = const {'div', 'p', 'tr', 'ul', 'ol', 'li', 'table', 'pre', //
          'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'blockquote'}.contains(tag);
      if (tag == 'style' || tag == 'script') {
        skip += closing ? -1 : 1;
        continue;
      }
      if (tag == 'br') {
        line(always: now.isEmpty);
        continue;
      }
      if (tag == 'hr') {
        line();
        out.add((
          words: '',
          size: base.size,
          color: null,
          bold: false,
          mono: false,
          rule: true,
          strut: base.size,
          under: 0.0
        ));
        continue;
      }
      if (block) line();
      if (tag == 'p' || tag == 'ul' || tag == 'ol' || RegExp(r'^h\d').hasMatch(tag)) {
        gap = gap || !more.contains(RegExp(r'margin:\s*0')) && !closing || closing && tag != 'ul' && tag != 'ol';
      }
      if (closing) {
        if (tag == 'td' || tag == 'th') now.add((' ', look));
        final i = stack.lastIndexWhere((e) => e.$1 == tag);
        if (i >= 0) {
          final (_, was, tall, under) = stack[i];
          look = was;
          strut = tall;
          stack.removeRange(i, stack.length);
          if (under > 0 && out.isNotEmpty) {
            final l = out.removeLast();
            out.add((
              words: l.words,
              size: l.size,
              color: l.color,
              bold: l.bold,
              mono: l.mono,
              rule: l.rule,
              strut: l.strut,
              under: math.max(l.under, under)
            ));
          }
        }
        continue;
      }
      if (more.trimRight().endsWith('/')) continue;
      final under = RegExp(r'margin-bottom:\s*([\d.]+)px').firstMatch(more);
      stack.add((
        tag, look, strut, //
        block && under != null ? double.tryParse(under.group(1)!) ?? 0 : 0
      ));
      if (tag == 'li') now.add(('• ', look));
      look = _within(look, tag, more);
      if (block) strut = look.size;
    }
    line();
    // One look all along is the label's own.
    return _Label(out);
  }

  static bool _mono(String? font) =>
      RegExp('mono|courier|consol', caseSensitive: false).hasMatch(font ?? '');

  static _Line _blank(double size) => (
        words: '',
        size: size,
        color: null,
        bold: false,
        mono: false,
        rule: false,
        strut: size,
        under: 0.0
      );

  static _Look _within(_Look on, String tag, String more) {
    String? attr(String k) =>
        RegExp('\\b$k\\s*=\\s*("[^"]*"|\'[^\']*\'|[^\\s>]+)', caseSensitive: false)
            .firstMatch(more)
            ?.group(1)
            ?.replaceAll(RegExp('^["\']|["\']\$'), '');
    final css = _unescaped(attr('style') ?? '');
    String? rule(String k) =>
        RegExp('(?:^|;)\\s*$k\\s*:\\s*([^;]+)', caseSensitive: false)
            .firstMatch(css)
            ?.group(1)
            ?.trim();
    final heading = switch (tag) {
      'small' => 1 / 1.2, 'big' => 1.2, 'sub' || 'sup' => 1 / 1.2,
      'h1' => 2.0, 'h2' => 1.5, 'h3' => 1.17, 'h5' => .83, 'h6' => .67, //
      _ => 1.0,
    };
    var size = on.size * heading;
    final px = RegExp(r'^([\d.]+)(px|pt|em)?').firstMatch(rule('font-size') ?? '');
    if (px != null) {
      final v = double.tryParse(px.group(1)!) ?? 0;
      final to = switch (px.group(2)) {
        'pt' => v * 4 / 3,
        'em' => v * on.size,
        _ => v,
      };
      if (to >= 4 && to < 200) size = to;
    } else if (tag == 'font') {
      final n = int.tryParse(attr('size') ?? '');
      if (n != null) {
        size = const [10.0, 13.0, 16.0, 18.0, 24.0, 32.0, 48.0][(n - 1).clamp(0, 6)];
      }
    }
    final colour = _Page._colour(
        rule('color') ?? (tag == 'font' ? attr('color') : null), 'none', 1);
    final weight = rule('font-weight');
    return (
      size: size,
      color: colour ?? on.color,
      bold: weight != null
          ? weight.startsWith('bold') || (int.tryParse(weight) ?? 400) >= 600
          : on.bold || tag == 'b' || tag == 'strong' || tag == 'th' || RegExp(r'^h\d').hasMatch(tag),
      italic: rule('font-style') == 'italic' || on.italic || tag == 'i' || tag == 'em',
      under: (rule('text-decoration') ?? '').contains('underline') || on.under || tag == 'u',
      mono: on.mono ||
          tag == 'code' ||
          tag == 'pre' ||
          _mono(rule('font-family') ?? attr('face')),
    );
  }

  static _Line _lineOf(List<(String, _Look)> runs, double strut) {
    // What most of it is, is the line's. A word of another colour says so.
    final most = <Object?, int>{}, sizes = <double, int>{};
    for (final (t, l) in runs) {
      most[l.color] = (most[l.color] ?? 0) + t.trim().length;
      sizes[l.size] = (sizes[l.size] ?? 0) + t.trim().length;
    }
    T top<T>(Map<T, int> m) =>
        m.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    final colour = top(most) as String?, size = top(sizes);
    final joined = <(String, _Look)>[];
    for (final (t, l) in runs) {
      if (joined.isNotEmpty && joined.last.$2 == l) {
        joined.last = (joined.last.$1 + t, l);
      } else {
        joined.add((t, l));
      }
    }
    final out = StringBuffer();
    for (final (i, (t, l)) in joined.indexed) {
      final bare = t.trim();
      if (bare.isEmpty) {
        out.write(t.isEmpty ? '' : ' ');
        continue;
      }
      var w = i == 0 ? plainly(bare) : plainly('.$bare').substring(1);
      final list = i == 0 && w.startsWith('• ');
      if (list) w = w.substring(2);
      if (l.under) w = '<u>$w</u>';
      if (l.italic) w = '*$w*';
      if (l.bold) w = '**$w**';
      if (l.color != colour && l.color != null) w = '{{#${l.color!.toLowerCase()} $w}}';
      if (list) w = '• $w';
      if (t.startsWith(' ')) out.write(' ');
      out.write(w);
      if (t.endsWith(' ')) out.write(' ');
    }
    return (
      words: out.toString().trim().replaceAll(RegExp(' +'), ' '),
      size: size,
      color: colour,
      bold: runs.first.$2.bold,
      mono: runs.every((r) => r.$2.mono),
      rule: false,
      strut: sizes.keys.fold(strut, math.max),
      under: 0.0,
    );
  }
}

typedef _Look = ({
  double size, String? color,
  bool bold,
  bool italic,
  bool under,
  bool mono
});

String _said(_Cell c) => _Label.of(c).markdown;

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

String _n(double v) {
  final t = v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return t == '-0' ? '0' : t;
}

/// What [b] says as draw.io's HTML: bold, italics, underlines and colours, and
/// the rest of its marks gone.
String _html(Block b) {
  // Letters no font has stand for the tags while the other marks are taken out.
  const bold = '\uE000', italic = '\uE001', under = '\uE002', end = '\uE008';
  final colours = <String>[];
  String marked(String l) => l
      .replaceAllMapped(RegExp(r'\*\*(?=\S)(.+?)\*\*'), (m) => '$bold${m[1]}$end')
      .replaceAllMapped(
          RegExp(r'(?<!\*)\*(?=[^\s*\u2060])([^*]+)\*(?!\*)'), (m) => '$italic${m[1]}$end')
      .replaceAllMapped(RegExp(r'<u>(.*?)</u>'), (m) => '$under${m[1]}$end')
      .replaceAllMapped(RegExp(r'\{\{#([0-9a-fA-F]{6}) ([^{}]*)\}\}'), (m) {
        if (colours.length > 200) return m[2]!;
        colours.add(m[1]!);
        return '${String.fromCharCode(0xE100 + colours.length - 1)}${m[2]}$end';
      });
  final out = StringBuffer(), open = <String>[];
  final lines = '${b.content['text'] ?? ''}'.trim().split('\n');
  for (final (i, l) in lines.indexed) {
    if (RegExp(r'^\s*-{3,}\s*$').hasMatch(l)) {
      out.write('<hr size="1">');
      continue;
    }
    if (i > 0 && !'$out'.endsWith('<hr size="1">')) out.write('<br>');
    final words = const HtmlEscape(HtmlEscapeMode.element)
        .convert(unmarked(marked(l), (t) => plainTextOf(t).trim()));
    for (final c in words.runes) {
      final (String tag, String close)? as = switch (c) {
        0xE000 => ('<b>', '</b>'),
        0xE001 => ('<i>', '</i>'),
        0xE002 => ('<u>', '</u>'),
        >= 0xE100 && < 0xE200 when c - 0xE100 < colours.length => (
            '<font color="#${colours[c - 0xE100]}">',
            '</font>'
          ),
        _ => null,
      };
      if (as != null) {
        out.write(as.$1);
        open.add(as.$2);
      } else if (c == 0xE008) {
        if (open.isNotEmpty) out.write(open.removeLast());
      } else {
        // Two spaces together are one in HTML.
        c == 0x20 && out.toString().endsWith(' ')
            ? out.write('&nbsp;')
            : out.writeCharCode(c);
      }
    }
    while (open.isNotEmpty) {
      out.write(open.removeLast());
    }
  }
  return out.toString();
}

/// `stencil(…)`: the outline of [s] as a shape of its own.
String _stencilOf(SavedShape s) {
  final runs = StringBuffer();
  for (final r in s.outline) {
    for (final (i, p) in r.points.indexed) {
      final on = partOf(s.at, p) * 100;
      runs.write('<${i == 0 ? 'move' : 'line'} x="${_n(on.dx)}" y="${_n(on.dy)}"/>');
    }
    if (r.closed) runs.write('<close/>');
  }
  final xml = '<shape w="100" h="100" aspect="variable" strokewidth="inherit">'
      '<background><path>$runs</path></background>'
      '<foreground><${s.closed ? 'fillstroke' : 'stroke'}/></foreground></shape>';
  final packed = ZLibEncoder(raw: true).convert(utf8.encode(Uri.encodeComponent(xml)));
  return 'stencil(${base64Encode(packed)})';
}

/// draw.io's name for [t], and whether it is filled.
(String, bool) _tipName(FlowTip t) => switch (t) {
      FlowTip.none => ('none', true),
      FlowTip.arrow => ('block', true),
      FlowTip.open => ('open', true),
      FlowTip.hollow => ('block', false),
      FlowTip.diamond => ('diamondThin', true),
      FlowTip.hollowDiamond => ('diamondThin', false),
      FlowTip.dot => ('oval', true),
      FlowTip.hollowDot => ('oval', false),
      FlowTip.bar => ('baseDash', true),
      FlowTip.cross => ('cross', true),
      FlowTip.one => ('ERone', true),
      FlowTip.onlyOne => ('ERmandOne', true),
      FlowTip.many => ('ERmany', true),
      FlowTip.oneMany => ('ERoneToMany', true),
      FlowTip.zeroOne => ('ERzeroToOne', true),
      FlowTip.zeroMany => ('ERzeroToMany', true),
    };

/// A cell's own words for what it is, as [_Page] reads them back: [content],
/// and what everything another app could change came to when it was written.
String _ownOf(Map<String, dynamic> content, String sum,
        [Map<String, Object> more = const {}]) =>
    base64Encode(utf8.encode(jsonEncode({
      'sum': sum,
      ...more,
      'content': content,
    })));

/// What [_ownOf]'s `sum` is of a cell: how it looks and what it says.
String _sumOf(String style, String value) => sumOf([
      for (final p in style.split(';'))
        if (p.isNotEmpty && !p.startsWith('openote')) p,
      value,
    ].join('\u0000'));

/// The shapes and arrows among [of] as a draw.io file. [pictures] are drawn in
/// the place of the boxes they are named for: a chart, which draw.io has none
/// of.
String writeDrawio(List<Block> of,
    {Map<String, Uint8List> pictures = const {}}) {
  final out = XmlBuilder();
  final named = {
    for (final (i, b) in of.indexed) b.id: 'n${i + 2}',
  };
  final shapes = [
    for (final b in of)
      if (b.type == BlockType.shape || pictures.containsKey(b.id)) b
  ]..sort((a, b) => a.z.compareTo(b.z));
  final saved = {
    for (final b in shapes)
      if (!pictures.containsKey(b.id)) b.id: SavedShape(b)
  };

  void cell(String id, Map<String, String> more, void Function() nest,
          {String parent = '1'}) =>
      out.element('mxCell', attributes: {'id': id, 'parent': parent, ...more}, nest: nest);
  void place(Rect r) => out.element('mxGeometry', attributes: {
        'x': _n(r.left), 'y': _n(r.top), //
        'width': _n(r.width), 'height': _n(r.height), 'as': 'geometry',
      });
  void point(Offset p, [String? as]) => out.element('mxPoint', attributes: {
        'x': _n(p.dx), 'y': _n(p.dy), if (as != null) 'as': as, //
      });
  String dashes(Dash? d, double width) {
    if (d == null) return '';
    final (on, off) = squareDash(d, width);
    return 'dashed=1;fixDash=1;dashPattern=${_n(on)} ${_n(off)};';
  }

  void shape(Block b, SavedShape s) {
    final look = s.look, at = s.at, kind = s.kind;
    final side = (s.box.width - look.textRoom(s.box.size)) / 2;
    final own = s.kind == FlowShape.words && !look.hasOwnPath;
    // How far its words are from the edges they are against.
    final w = s.wordsAt, turned = look.turned;
    final round = s.radius;
    final name = switch (kind) {
      _ when look.hasOwnPath => 'shape=${_stencilOf(s)};',
      _ when look.band != null && (kind == FlowShape.frame) =>
        'swimlane;startSize=${_n(look.band!)};collapsible=0;'
            '${turned ? 'horizontal=0;' : ''}'
            'swimlaneFillColor=${s.fill ?? 'none'};',
      FlowShape.decision => 'rhombus;',
      FlowShape.io => 'shape=parallelogram;perimeter=parallelogramPerimeter;fixedSize=1;'
          'size=${_n(math.min(16, at.width * .14))};',
      FlowShape.document =>
        'shape=document;boundedLbl=0;size=${_n(math.min(1, 2 * math.min(14, at.height * .16) / at.height))};',
      FlowShape.data => 'shape=cylinder3;boundedLbl=0;size=${_n(math.min(16, at.height * .16))};',
      FlowShape.sub =>
        'shape=process;size=${(math.min(16, at.width * .14) * .8 / at.width).toStringAsFixed(4)};',
      FlowShape.jump || FlowShape.ellipse => 'ellipse;',
      FlowShape.words => 'text;',
      _ => '',
    };
    final band = look.band != null && kind == FlowShape.frame;
    final fill = band ? s.bandFill ?? 'none' : s.fill ?? 'none';
    var style = '$name'
        '${kind == FlowShape.start && !look.hasOwnPath ? 'rounded=1;arcSize=50;' : round == null || round <= 0 ? 'rounded=0;' : band ? 'rounded=1;arcSize=${_n(round * 100 / 3 / look.band!)};' : 'rounded=1;absoluteArcSize=1;arcSize=${_n(round * 2)};'}'
        // Words by themselves have no box to keep to.
        'whiteSpace=${own && s.lines.length <= '\n'.allMatches('${b.content['text']}'.trim()).length + 1 ? 'nowrap' : 'wrap'};html=1;'
        'fillColor=$fill;${s.alpha < 1 ? 'fillOpacity=${_n(s.alpha * 100)};' : ''}'
        '${s.line == null ? 'strokeColor=none;' : 'strokeColor=${s.line};strokeWidth=${_n(look.width)};${dashes(look.dash, look.width)}'}'
        'fontFamily=${s.mono ? 'Courier New' : 'Helvetica'};fontSize=${_n(s.font)};fontColor=${s.text};' // stays-english: fonts
        '${band ? 'fontStyle=0;' : ''}'
        'align=${const ['left', 'center', 'right'][look.align + 1]};'
        'verticalAlign=${const ['top', 'middle', 'bottom'][look.valign + 1]};spacing=0;';
    if (turned) {
      if (!band) style += 'horizontal=0;';
    } else if (!own || look.align != 0) {
      style += switch (look.align) {
        -1 => 'spacingLeft=${_n(math.max(0, w.left - at.left))};',
        1 => 'spacingRight=${_n(math.max(0, at.right - w.right))};',
        _ => side < 1 ? '' : 'spacingLeft=${_n(side)};spacingRight=${_n(side)};',
      };
      style += switch (band ? 0 : look.valign) {
        // draw.io leaves this much of its own over and under words.
        -1 => 'spacingTop=${_n(w.top - at.top - 5)};',
        1 => 'spacingBottom=${_n(at.bottom - w.bottom - 1)};',
        _ => (w.center.dy - at.center.dy).abs() < .5 || band
            ? ''
            : 'spacingTop=${_n((w.center.dy - at.center.dy) * 2)};',
      };
    }
    if (kind == FlowShape.frame && !band) {
      style += 'container=0;${s.fill == null ? 'pointerEvents=0;' : ''}';
    }
    // draw.io's lines are nearer together than ours.
    final said = _html(b), id = named[b.id]!;
    final value = said.isEmpty || s.lineHeight == 1.2
        ? said
        : '<div style="line-height:${_n(s.lineHeight)}">$said</div>';
    style += 'openote=${kind.wire};'
        'openoteOwn=${_ownOf(b.content, _sumOf(style, value), {if (b.groupId != null) 'group': b.groupId!})};';
    cell(id, {'value': value, 'style': style, 'vertex': '1'}, () => place(at));
    // What draw.io's own shape has not got, as parts of it.
    void part(int i, Rect r, String look) => cell('$id-$i', {
          'value': '',
          'style': '${look}pointerEvents=0;connectable=0;openote=part;',
          'vertex': '1',
        }, () {
          out.element('mxGeometry', attributes: {
            'x': _n((r.left - at.left) / at.width), 'y': _n((r.top - at.top) / at.height), //
            'width': _n(r.width), 'height': _n(r.height),
            'relative': '1', 'as': 'geometry',
          });
        }, parent: id);
    if (look.hasOwnPath) return;
    if (!band && s.band.isNotEmpty) {
      var r = s.band.first.points.first & Size.zero;
      for (final p in s.band.first.points) {
        r = r.expandToInclude(p & Size.zero);
      }
      part(1, r, '${kind == FlowShape.jump || kind == FlowShape.ellipse ? 'ellipse;' : ''}'
          'fillColor=${s.bandFill};strokeColor=none;');
    }
    if (kind == FlowShape.entity && s.line != null) {
      for (final (i, l) in s.inner.indexed) {
        part(2 + i, Rect.fromLTRB(at.left, l.points.first.dy - 1, at.right, l.points.first.dy + 1),
            'line;strokeWidth=${_n(look.width)};fillColor=none;strokeColor=${s.line};');
      }
    }
  }

  final scene = flowSceneOf(of);
  void arrow(Block c) {
    final from = flowFrom(c), to = flowTo(c), path = scene.pathOf(c);
    final look = ArrowLook.of(c), route = FlowRoute.of(c.content['route']);
    // Exactly where each end is on what it is on.
    String on(String k, FlowEnd e, Offset p) {
      final s = saved[e.id];
      final r = s?.at ?? (named.containsKey(e.id) && pictures.containsKey(e.id)
          ? flowRectOf(shapes.firstWhere((b) => b.id == e.id))
          : null);
      if (r == null) return '';
      final at = partOf(r, p);
      return '${k}X=${at.dx.toStringAsFixed(4)};${k}Y=${at.dy.toStringAsFixed(4)};'
          '${k}Dx=0;${k}Dy=0;${k}Perimeter=0;';
    }

    final pts = path.points;
    var way = pts.sublist(1, pts.length - 1);
    if (route == FlowRoute.curve) {
      if (c.content['bends'] == null && pts.length == 25) {
        // The two points draw.io's own curve comes nearest to it by.
        final a = pts[0], b = pts[8], d = pts[16], e = pts[24];
        final c0 = (a * -5 + b * 18 - d * 9 + e * 2) / 6;
        final c1 = (a * 2 - b * 9 + d * 18 - e * 5) / 6;
        way = [a + (c0 - a) * .75, e + (c1 - e) * .75];
      } else {
        final each = math.max(1, (way.length / 24).ceil());
        way = [for (final (i, p) in way.indexed) if (i % each == each ~/ 2) p];
      }
    }
    final (first, full0) = _tipName(look.tips.start);
    final (last, full1) = _tipName(look.tips.end);
    double size(FlowTip t) => switch (t) {
          FlowTip.diamond || FlowTip.hollowDiamond => look.tips.size * 1.8,
          FlowTip.arrow || FlowTip.hollow || FlowTip.open =>
            math.max(1, look.tips.size / 1.15 - look.width),
          FlowTip.dot || FlowTip.hollowDot => look.tips.size - look.width,
          _ => 10,
        };
    var style = '${switch (route) {
      FlowRoute.elbow => 'edgeStyle=orthogonalEdgeStyle;'
          '${look.radius == 0 ? 'rounded=0;' : 'rounded=1;arcSize=${_n((look.radius ?? 8) * 2)};'}',
      FlowRoute.curve => 'edgeStyle=none;curved=1;',
      FlowRoute.straight => 'edgeStyle=none;rounded=0;',
    }}'
        'endArrow=$last;${full1 ? '' : 'endFill=0;'}endSize=${_n(size(look.tips.end))};'
        'startArrow=$first;${full0 ? '' : 'startFill=0;'}startSize=${_n(size(look.tips.start))};'
        '${dashes(look.dash, look.width)}'
        '${on('exit', from, path.start)}${on('entry', to, path.end)}'
        'html=1;fontFamily=Helvetica;fontSize=${_n((c.content['fontSize'] as num?)?.toDouble() ?? 14)};'
        'fontColor=${paperHex(look.text)};labelBackgroundColor=${paperHex(look.under)};'
        'strokeWidth=${_n(look.width)};strokeColor=${paperHex(look.line)};';
    final value = _html(c);
    final label = c.content['label'];
    final off = value.isEmpty ? Offset.zero : look.labelAt(path) - path.along(_labelT(label));
    final content = {...c.content}..remove('from')..remove('to');
    style += 'openote=arrow;openoteOwn=${_ownOf(content, _sumOf(style, value), {
      ...endsOf(from, to),
      'along': alongOf([path.start, ...way, path.end]),
    })};';
    cell(named[c.id]!, {
      'value': value,
      'style': style,
      'edge': '1',
      if (named.containsKey(from.id)) 'source': named[from.id]!,
      if (named.containsKey(to.id)) 'target': named[to.id]!,
    }, () {
      out.element('mxGeometry', attributes: {
        if (value.isNotEmpty) 'x': _n(_labelT(label) * 2 - 1),
        'relative': '1', 'as': 'geometry', //
      }, nest: () {
        point(path.start, 'sourcePoint');
        point(path.end, 'targetPoint');
        if (way.isNotEmpty) {
          out.element('Array', attributes: {'as': 'points'}, // stays-english: XML
              nest: () => way.forEach(point));
        }
        if (off.distance > .5) point(off, 'offset');
      });
    });
  }

  out.element('mxfile', attributes: {'host': 'Openote'}, nest: () {
    // stays-english: the app's name
    out.element('diagram', attributes: {'id': 'openote', 'name': 'Openote'},
        nest: () {
      out.element('mxGraphModel', attributes: {'grid': '1', 'page': '0'},
          nest: () {
        out.element('root', nest: () {
          out.element('mxCell', attributes: {'id': '0'});
          out.element('mxCell', attributes: {'id': '1', 'parent': '0'});
          final arrows = [for (final b in of) if (b.type == BlockType.connector) b];
          final under = flowArrowsAt(shapes);
          for (final (i, b) in shapes.indexed) {
            if (i == under) arrows.forEach(arrow);
            if (saved[b.id] case final s?) {
              shape(b, s);
              continue;
            }
            cell(named[b.id]!, {
              'value': '',
              'style': 'shape=image;imageAspect=0;image=data:image/png,'
                  '${base64Encode(pictures[b.id]!)};',
              'vertex': '1',
            }, () => place(flowRectOf(b)));
          }
          if (under >= shapes.length) arrows.forEach(arrow);
          for (final (i, (_, pts, colour, width)) in inkIn(of).indexed) {
            if (dotOf(pts, width) case final dot?) {
              cell('ink$i', {
                'value': '',
                'style': 'ellipse;fillColor=$colour;strokeColor=none;openote=ink;',
                'vertex': '1',
              }, () => place(dot));
              continue;
            }
            final each = math.max(1, (pts.length / 400).ceil());
            cell('ink$i', {
              'value': '',
              'style': 'edgeStyle=none;endArrow=none;startArrow=none;rounded=0;html=1;'
                  'strokeWidth=${_n(width)};strokeColor=$colour;openote=ink;',
              'edge': '1',
            }, () {
              out.element('mxGeometry',
                  attributes: {'relative': '1', 'as': 'geometry'}, nest: () {
                point(pts.first, 'sourcePoint');
                point(pts.last, 'targetPoint');
                out.element('Array', attributes: {'as': 'points'}, // stays-english: XML
                    nest: () {
                  for (var k = each; k < pts.length - 1; k += each) {
                    point(pts[k]);
                  }
                });
              });
            });
          }
        });
      });
    });
  });
  return '${out.buildDocument().toXmlString(pretty: true, indent: '  ')}\n';
}

double _labelT(Object? label) => label is List && label.length == 3 && label[0] is num
    ? (label[0] as num).toDouble().clamp(0.0, 1.0)
    : .5;
