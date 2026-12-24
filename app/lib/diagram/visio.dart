/// Reading [Visio](https://learn.microsoft.com/openspecs/sharepoint_protocols/ms-vsdx)
/// drawings: `.vsdx`, and `.vsdm`, whose macros are never looked at.
///
/// A file is a zip of XML. Every shape is a sheet of named cells in inches,
/// with up being more. One that says nothing about a cell has it from the
/// master it is made from, and after that from a style. What a cell comes to
/// is written beside its formula, so no formula is worked out here.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../core/emf.dart';
import '../core/picture_bytes.dart' show looksWhole;
import '../model/diagram_plan.dart';
import '../model/drawing.dart' show Dash;
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import 'drawio.dart' show kDiagramMost, unpacked;
import 'loose.dart';
import 'said.dart';

/// The diagrams in the file [bytes], one page below another. Null when it is
/// not Visio's.
DiagramPlan? readVisio(Uint8List bytes) {
  final file = _File(bytes);
  final pages = file.xml('visio/pages/pages.xml');
  if (pages == null) return null;
  final behind = <String, XmlElement>{};
  final fronts = <XmlElement>[];
  for (final p in pages.childElements) {
    if (p.name.local != 'Page') continue;
    if (p.getAttribute('Background') == '1') {
      behind[p.getAttribute('ID') ?? ''] = p;
    } else {
      fronts.add(p);
    }
  }
  final boxes = <LooseBox>[];
  final arrows = <LooseArrow>[];
  var below = 0.0;
  var order = 0;
  for (final (i, p) in fronts.indexed) {
    final page = _Page(file, 'p$i/', order);
    // What is on the page behind this one, and behind that.
    final under = <XmlElement>[p];
    while (under.length < 5) {
      final b = behind[under.last.getAttribute('BackPage')];
      if (b == null || under.contains(b)) break;
      under.add(b);
    }
    for (final (k, u) in under.reversed.indexed) {
      page.read(u, '$k/');
    }
    final r = page.bounds;
    if (r == null) continue;
    final by = Offset(-r.left, below - r.top);
    for (final b in page.boxes) {
      boxes.add(b..at = b.at.shift(by));
    }
    for (final a in page.arrows) {
      arrows.add(a
        ..start = a.start! + by
        ..bends = [for (final p in a.bends!) p + by]
        ..end = a.end! + by);
    }
    below += r.height + 80;
    order = page._order;
  }
  return planOf(boxes, arrows);
}

const _px = 96.0;

/// The files in the zip, and what all the pages share.
class _File {
  _File(Uint8List bytes) : _zip = ZipDecoder().decodeBytes(bytes);
  final Archive _zip;
  var _left = kDiagramMost;
  final _parsed = <String, XmlElement?>{};

  final _pictures = <String, Uint8List?>{};

  /// The picture in the file called [name], as something that can be shown.
  Uint8List? picture(String name) => _pictures.putIfAbsent(name, () {
        final b = bytes(name);
        if (b == null) return null;
        final drawn = emfAsSvg(b);
        final known = RegExp(r'\.(png|jpe?g|gif|bmp|svg|webp)$').hasMatch(name.toLowerCase());
        return drawn ?? (known && looksWhole(b) ? b : null);
      });

  Uint8List? bytes(String name) {
    final f = _zip.findFile(name);
    if (f == null || !f.isFile) return null;
    final raw = f.rawContent?.getStream(decompress: false).toUint8List();
    if (raw == null) return null;
    final out = switch (f.compression) {
      CompressionType.none => raw,
      CompressionType.deflate => unpacked(raw, raw: true),
      _ => null,
    };
    // Many files that are each small enough can still be far too much.
    if ((_left -= out?.length ?? 0) < 0) throw const FormatException('too big');
    return out;
  }

  XmlElement? xml(String name) => _parsed.putIfAbsent(name, () {
        final b = bytes(name);
        if (b == null) return null;
        try {
          return XmlDocument.parse(_text(b)).rootElement;
        } on XmlException {
          return null;
        }
      });

  static String _text(Uint8List b) {
    if (b.length > 1 && (b[0] == 0xff && b[1] == 0xfe || b[0] == 0xfe && b[1] == 0xff)) {
      final little = b[0] == 0xff;
      return String.fromCharCodes([
        for (var i = 2; i + 1 < b.length; i += 2)
          little ? b[i] | b[i + 1] << 8 : b[i] << 8 | b[i + 1]
      ]);
    }
    return utf8.decode(b, allowMalformed: true).replaceFirst('\ufeff', '');
  }

  /// What `r:id` [id] in the file [from] is.
  String? related(String from, String? id) {
    final cut = from.lastIndexOf('/');
    final dir = from.substring(0, cut);
    final rels = xml('$dir/_rels/${from.substring(cut + 1)}.rels');
    for (final r in rels?.childElements ?? const <XmlElement>[]) {
      if (r.getAttribute('Id') != id || r.getAttribute('TargetMode') == 'External') {
        continue;
      }
      final to = r.getAttribute('Target') ?? '';
      if (to.startsWith('/')) return to.substring(1);
      final parts = dir.split('/');
      for (final p in to.split('/')) {
        if (p == '..' && parts.isNotEmpty) {
          parts.removeLast();
        } else if (p != '.' && p != '..') {
          parts.add(p);
        }
      }
      return parts.join('/');
    }
    return null;
  }

  String? inPart(XmlElement of, String from) => related(
      from,
      of.childElements
          .where((e) => e.name.local == 'Rel')
          .firstOrNull
          ?.attributes
          .where((a) => a.name.local == 'id')
          .firstOrNull
          ?.value);

  late final _document = xml('visio/document.xml');
  Iterable<XmlElement> _all(String group, String each) =>
      _document?.childElements
          .where((e) => e.name.local == group)
          .expand((e) => e.childElements)
          .where((e) => e.name.local == each) ??
      const [];
  late final styles = {
    for (final s in _all('StyleSheets', 'StyleSheet')) s.getAttribute('ID') ?? '': s
  };
  late final fonts = {
    for (final f in _all('FaceNames', 'FaceName'))
      f.getAttribute('ID') ?? f.getAttribute('IX') ?? '': f.getAttribute('NameU') ?? ''
  };
  late final _colours = {
    for (final (i, c) in _usual.split(' ').indexed) '$i': c,
    for (final c in _all('Colors', 'ColorEntry'))
      if (hexOf(c.getAttribute('RGB')) case final rgb?) c.getAttribute('IX') ?? '': rgb,
  };
  static const _usual = '000000 FFFFFF FF0000 00FF00 0000FF FFFF00 FF00FF 00FFFF ' // stays-english: colours
      '800000 008000 000080 808000 800080 008080 C0C0C0 E6E6E6 CDCDCD B3B3B3 '
      '9A9A9A 808080 666666 4D4D4D 333333 1A1A1A';

  String? colour(String? v) => _colours[v] ?? (v?.startsWith('#') == true ? hexOf(v) : null);

  late final theme = _Theme(xml('visio/theme/theme1.xml'));

  /// The shapes of each master, by their ids, and the file they are in.
  final _masters = <String, _Master?>{};
  _Master? master(String? id) => id == null
      ? null
      : _masters.putIfAbsent(id, () {
          const all = 'visio/masters/masters.xml';
          for (final m in xml(all)?.childElements ?? const <XmlElement>[]) {
            if (m.getAttribute('ID') != id) continue;
            final from = inPart(m, all);
            final root = from == null ? null : xml(from);
            if (root == null) return null;
            return _Master(from!, m.getAttribute('NameU') ?? m.getAttribute('Name') ?? '', {
              for (final s in root.descendantElements)
                if (s.name.local == 'Shape') s.getAttribute('ID') ?? '': s
            }, _shapesIn(root).firstOrNull);
          }
          return null;
        });
}

class _Master {
  _Master(this.from, this.name, this.shapes, this.first);
  final String from, name;
  final Map<String, XmlElement> shapes;
  final XmlElement? first;
}

List<XmlElement> _shapesIn(XmlElement of) => [
      for (final all in of.childElements)
        if (all.name.local == 'Shapes')
          for (final s in all.childElements)
            if (s.name.local == 'Shape' && s.getAttribute('Del') != '1') s
    ];

/// The colours a drawing's look is made of, for a cell that only says that it
/// has the theme's.
class _Theme {
  _Theme(XmlElement? theme) {
    if (theme == null) return;
    String? rgb(XmlElement? of) => of == null
        ? null
        : hexOf(of.descendantElements
            .map((e) => switch (e.name.local) {
                  'srgbClr' => e.getAttribute('val'),
                  'sysClr' => e.getAttribute('lastClr'),
                  _ => null,
                })
            .nonNulls
            .firstOrNull);
    XmlElement? one(String name) =>
        theme.descendantElements.where((e) => e.name.local == name).firstOrNull;
    for (final e in one('clrScheme')?.childElements ?? const <XmlElement>[]) {
      if (rgb(e) case final c?) _named[e.name.local] = c;
    }
    _named['bkgnd'] = rgb(one('bkgnd')) ?? 'FFFFFF'; // stays-english: a colour
    for (final v in one('variationClrSchemeLst')?.childElements ?? const <XmlElement>[]) {
      _more.add([for (final c in v.childElements) rgb(c)]);
    }
    for (final v in one('variationStyleSchemeLst')?.childElements ?? const <XmlElement>[]) {
      _styles.add([
        for (final s in v.childElements) int.tryParse(s.getAttribute('fillIdx') ?? '') ?? 1
      ]);
    }
    List<XmlElement> list(XmlElement? under, String name) => [
          ...?under?.descendantElements
              .where((e) => e.name.local == name)
              .firstOrNull
              ?.childElements
        ];
    // The first is for shapes, and the second for what joins them.
    _fills = list(theme, 'fillStyleLst');
    _lines = (list(one('fmtScheme'), 'lnStyleLst'), list(one('fmtConnectorScheme'), 'lnStyleLst'));
    _words = (list(theme, 'fontStyles'), list(theme, 'connectorFontStyles'));
    _ends = (list(theme, 'fmtSchemeLineStyles'), list(theme, 'fmtConnectorSchemeLineStyles'));
    font = one('minorFont')
        ?.childElements
        .where((e) => e.name.local == 'latin')
        .firstOrNull
        ?.getAttribute('typeface');
  }
  final _named = <String, String>{};
  final _more = <List<String?>>[];
  final _styles = <List<int>>[];
  var _fills = const <XmlElement>[];
  (List<XmlElement>, List<XmlElement>) _lines = const ([], []), _words = _none, _ends = _none;
  static const _none = (<XmlElement>[], <XmlElement>[]);
  String? font;

  static const _order = [
    'dk1', 'lt1', 'accent1', 'accent2', 'accent3', 'accent4', 'accent5', //
    'accent6', 'bkgnd'
  ];

  /// The colour a `QuickStyle…Color` cell of [n] means.
  String? colour(int n, int variation) => n >= 100
      ? _more.elementAtOrNull(variation)?.elementAtOrNull(n - 100) ??
          _named['accent1']
      : _named[_order.elementAtOrNull(n) ?? ''];

  /// Which style a `QuickStyle…Matrix` cell of [n] means.
  int _style(int n, int variation) => n >= 100
      ? _styles.elementAtOrNull(variation)?.elementAtOrNull(n - 100) ?? 1
      : n;

  static XmlElement? _pick((List<XmlElement>, List<XmlElement>) of, bool joins, int n) {
    final all = joins && of.$2.isNotEmpty ? of.$2 : of.$1;
    return n < 0 || all.isEmpty ? null : all[math.min(n, all.length - 1)];
  }

  String? fill(int n, (int, int) variation, int style) => _as(
      _pick((_fills, const []), false, _style(style, variation.$2) - 1), colour(n, variation.$1));

  String? line(int n, (int, int) variation, int style, bool joins) => _as(
      _pick(_lines, joins, _style(style, variation.$2) - 1)
          ?.childElements
          .where((e) => e.name.local.endsWith('Fill'))
          .firstOrNull,
      colour(n, variation.$1));

  String? words(int n, (int, int) variation, int style, bool joins) =>
      _as(_pick(_words, joins, _style(style, variation.$2) - 1), colour(n, variation.$1));

  /// How thick a line is, in inches.
  double? weight((int, int) variation, int style, bool joins) {
    final w = _num(
        _pick(_lines, joins, _style(style, variation.$2) - 1)?.getAttribute('w'));
    return w == null ? null : w / 914400;
  }

  /// What else a line has: its `end`, its `endSize`, its `pattern`.
  double? more(String what, (int, int) variation, int style, bool joins) =>
      _num(_pick(_ends, joins, _style(style, variation.$2))
          ?.childElements
          .firstOrNull
          ?.getAttribute(what));

  /// [style] with [own] where it says that the shape's own colour goes.
  String? _as(XmlElement? style, String? own) {
    if (style == null) return own;
    if (style.name.local == 'noFill') return null;
    // One that runs from colour to colour is what is in the middle of it.
    final all = [
      for (final e in style.descendantElements)
        if (e.name.local == 'srgbClr' || e.name.local == 'schemeClr') e
    ];
    if (all.isEmpty) return own;
    final e = all[all.length ~/ 2];
    final val = e.getAttribute('val');
    var c = rgbOf(e.name.local == 'srgbClr' ? val : val == 'phClr' ? own : _named[val]);
    if (c == null) return own;
    for (final m in e.childElements) {
      final by = (double.tryParse(m.getAttribute('val') ?? '') ?? 100000) / 100000;
      c = switch (m.name.local) {
        'tint' => _mixed(c!, 0xFFFFFF, by),
        'shade' || 'lumMod' => _mixed(c!, 0, by),
        'lumOff' => _mixed(c!, 0xFFFFFF, 1 - by),
        _ => c,
      };
    }
    return _hex(c!);
  }
}

int _mixed(int a, int b, double of) {
  int n(int s) => ((a >> s & 255) * of + (b >> s & 255) * (1 - of)).round().clamp(0, 255);
  return n(16) << 16 | n(8) << 8 | n(0);
}

String _hex(int c) => c.toRadixString(16).padLeft(6, '0').toUpperCase();

double? _num(String? s) {
  final v = s == null ? null : double.tryParse(s);
  return v == null || !v.isFinite || v.abs() > 1e6 ? null : v;
}

/// The cells, or the sections, that [e] has of its own.
final _cells = Expando<Map<String, XmlElement>>();
Map<String, XmlElement> _cellsOf(XmlElement e) => _cells[e] ??= {
      for (final c in e.childElements)
        if (c.name.local == 'Cell') c.getAttribute('N') ?? '': c
    };
final _sections = Expando<Map<(String, String), XmlElement>>();
Map<(String, String), XmlElement> _sectionsOf(XmlElement e) => _sections[e] ??= {
      for (final c in e.childElements)
        if (c.name.local == 'Section') (c.getAttribute('N') ?? '', c.getAttribute('IX') ?? '0'): c
    };
String _keyOf(XmlElement row) => row.getAttribute('IX') ?? row.getAttribute('N') ?? '';
final _rows = Expando<Map<String, XmlElement>>();
Map<String, XmlElement> _rowsOf(XmlElement? s) => s == null
    ? const {}
    : _rows[s] ??= {
        for (final r in s.childElements) if (r.name.local == 'Row') _keyOf(r): r
      };

/// One shape on a page: what it says, over what its master and styles say.
class _Sheet {
  _Sheet(this.file, this.own, this.master, this.from, this._page);
  final _File file;
  final XmlElement own;

  /// The shape in a master that this one is made from.
  final XmlElement? master;

  /// The file that says what this one's pictures are.
  final (String, String?) from;

  /// Which of its theme's looks the page has.
  final (int, int) _page;

  late final _from = [own, if (master case final m?) m];

  /// The style sheets for [kind] of cell, nearest first.
  Iterable<XmlElement> _styles(String kind) sync* {
    for (final s in _from) {
      var id = s.getAttribute(kind);
      for (var i = 0; i < 20 && id != null; i++) {
        final style = file.styles[id];
        if (style == null) break;
        yield style;
        final next = style.getAttribute(kind);
        if (next == id) break;
        id = next;
      }
    }
  }

  static String _kindOf(String cell) => cell.startsWith(RegExp('Line|Begin|End|Round'))
      ? 'LineStyle'
      : cell.startsWith('Fill')
          ? 'FillStyle'
          : 'TextStyle';

  XmlElement? cell(String n) {
    for (final s in _from) {
      if (_cellsOf(s)[n] case final c?) return c;
    }
    for (final s in _styles(_kindOf(n))) {
      if (_cellsOf(s)[n] case final c?) return c;
    }
    return null;
  }

  String? value(String n) => cell(n)?.getAttribute('V');
  double? number(String n) {
    final v = value(n);
    return v == 'Themed' ? _themed(n) : _num(v);
  }

  int _quick(String what) => number('QuickStyle$what')?.round() ?? 100;
  late final _joins = number('QuickStyleType') == 2;
  late final (int, int) _look = () {
    int of(String n, int page) => switch (number(n)?.round()) {
          final v? when v < 4 => v,
          _ => page,
        };
    return (of('VariationColorIndex', _page.$1), of('VariationStyleIndex', _page.$2));
  }();

  double? _themed(String n) {
    double? more(String what) =>
        file.theme.more(what, _look, _quick('LineMatrix'), _joins);
    return switch (n) {
      'LineWeight' => file.theme.weight(_look, _quick('LineMatrix'), _joins),
      'LinePattern' => more('pattern'),
      'BeginArrow' => more('start'),
      'EndArrow' => more('end'),
      'BeginArrowSize' => more('startSize'),
      'EndArrowSize' => more('endSize'),
      'Rounding' => more('rndg'),
      _ => null,
    };
  }

  String? themedLine() =>
      file.theme.line(_quick('LineColor'), _look, _quick('LineMatrix'), _joins);
  String? themedFill() => file.theme.fill(_quick('FillColor'), _look, _quick('FillMatrix'));
  String? themedWords() =>
      file.theme.words(_quick('FontColor'), _look, _quick('FontMatrix'), _joins);
  bool on(String n) => (number(n) ?? 0) != 0;

  /// A cell in a [row] of a section of words' looks.
  String? inRow(String section, String row, String n) {
    for (final s in _from) {
      final rows = _rowsOf(_sectionsOf(s)[(section, '0')]);
      if (rows[row] != null) {
        if (_cellsOf(rows[row]!)[n]?.getAttribute('V') case final v?) return v;
      }
    }
    for (final s in _styles('TextStyle')) {
      final r = _rowsOf(_sectionsOf(s)[(section, '0')])['0'];
      if (r == null) continue;
      if (_cellsOf(r)[n]?.getAttribute('V') case final v?) return v;
    }
    return null;
  }

  late final double width = number('Width') ?? 0, height = number('Height') ?? 0;

  /// How much bigger than its master it is.
  double _grown(bool across) {
    final m = master;
    if (m == null) return 1;
    final was = _num(_cellsOf(m)[across ? 'Width' : 'Height']?.getAttribute('V'));
    return was == null || was == 0 ? 1 : (across ? width : height) / was;
  }

  /// Its outline, as pieces in its own inches.
  late final List<_Piece> pieces = () {
    final keys = <String>[];
    for (final s in _from.reversed) {
      for (final (n, ix) in _sectionsOf(s).keys) {
        if (n == 'Geometry' && !keys.contains(ix)) keys.add(ix);
      }
    }
    return [
      for (final ix in keys)
        if (_piece([for (final s in _from) if (_sectionsOf(s)[('Geometry', ix)] case final g?) g]) case final p?) p
    ];
  }();

  _Piece? _piece(List<XmlElement> said) {
    if (said.isEmpty || said.first.getAttribute('Del') == '1') return null;
    bool flag(String n) {
      for (final s in said) {
        if (_cellsOf(s)[n]?.getAttribute('V') case final v?) return v == '1';
      }
      return false;
    }

    if (flag('NoShow')) return null;
    final rows = <String>[];
    for (final s in said) {
      for (final k in _rowsOf(s).keys) {
        if (!rows.contains(k)) rows.add(k);
      }
    }
    if (rows.every((r) => int.tryParse(r) != null)) {
      rows.sort((a, b) => int.parse(a).compareTo(int.parse(b)));
    }
    final to = _Tracer(width, height);
    for (final k in rows) {
      final of = [for (final s in said) if (_rowsOf(s)[k] case final r?) r];
      if (of.first.getAttribute('Del') == '1') continue;
      final type = of.map((r) => r.getAttribute('T')).nonNulls.firstOrNull;
      if (type == null) continue;
      XmlElement? at(String n) {
        for (final r in of) {
          if (_cellsOf(r)[n] case final c?) return c;
        }
        return null;
      }

      double n(String name) {
        final c = at(name);
        final v = _num(c?.getAttribute('V')) ?? 0;
        if (c == null || _isOwn(c)) return v;
        // One of the master's, which was worked out for its size.
        final how = c.getAttribute('F') ?? '';
        if (how.contains('Width')) return v * _grown(true);
        if (how.contains('Height')) return v * _grown(false);
        return v;
      }

      to.row(type, n, at('E')?.getAttribute('V') ?? at('A')?.getAttribute('V') ?? '');
    }
    if (to.runs.every((r) => r.length < 2)) return null;
    return _Piece([for (final r in to.runs) if (r.length > 1) r],
        filled: !flag('NoFill'), lined: !flag('NoLine'), curved: to.curved);
  }

  bool _isOwn(XmlElement cell) => cell.ancestorElements.any((e) => identical(e, own));

  /// Whether it is a line from one place to another.
  late final bool isLine = cell('BeginX') != null && cell('EndX') != null;

  /// The sheet that end is stuck to.
  String? stuck(bool first) {
    final sheet = RegExp(r'Sheet\.(\d+)!');
    for (final n in first ? const ['BegTrigger', 'BeginX'] : const ['EndTrigger', 'EndX']) {
      final m = sheet.firstMatch(_cellsOf(own)[n]?.getAttribute('F') ?? '');
      if (m != null) return m.group(1);
    }
    return null;
  }

  XmlElement? get words {
    for (final s in _from) {
      for (final e in s.childElements) {
        if (e.name.local == 'Text') return e;
      }
    }
    return null;
  }

  /// The file its picture is in. Null when it has none, and empty when that is
  /// nowhere to be found.
  String? get picture {
    var any = false;
    for (final s in _from) {
      for (final e in s.childElements) {
        if (e.name.local != 'ForeignData') continue;
        any = true;
        final in0 = identical(s, own) ? from.$1 : from.$2;
        if (in0 == null) continue;
        if (file.inPart(e, in0) case final part?) return part;
      }
    }
    return any ? '' : null;
  }

  String? user(String row, [String cell = 'Value']) {
    for (final s in _from) {
      final r = _rowsOf(_sectionsOf(s)[('User', '0')])[row];
      if (r == null) continue;
      if (_cellsOf(r)[cell]?.getAttribute('V') case final v?) return v;
    }
    return null;
  }
}

class _Piece {
  _Piece(this.runs, {required this.filled, required this.lined, required this.curved});
  final List<List<Offset>> runs;
  final bool filled, lined, curved;
}

/// Follows the rows of an outline.
class _Tracer {
  _Tracer(this.w, this.h);
  final double w, h;
  final runs = <List<Offset>>[];
  var curved = false;
  var _points = 0;

  Offset get _at => runs.isEmpty ? Offset.zero : runs.last.last;
  void _to(Offset p) {
    if (runs.isEmpty) runs.add([Offset.zero]);
    if (++_points > 20000) throw const FormatException('too much');
    runs.last.add(p);
  }

  void _curve(Offset Function(double t) at, int steps) {
    curved = true;
    for (var i = 1; i <= steps; i++) {
      _to(at(i / steps));
    }
  }

  void _cubic(Offset a, Offset b, Offset to) {
    final p = _at;
    _curve((t) {
      final u = 1 - t;
      return p * (u * u * u) + a * (3 * u * u * t) + b * (3 * u * t * t) + to * (t * t * t);
    }, 16);
  }

  /// To [to] by way of [by], along a circle that is [stretch] times as long
  /// one way as the other, turned by [turn].
  void _arc(Offset by, Offset to, double turn, double stretch) {
    if (stretch.abs() < 1e-6) stretch = 1;
    final cos = math.cos(turn), sin = math.sin(turn);
    Offset flat(Offset p) =>
        Offset((p.dx * cos + p.dy * sin) / stretch, -p.dx * sin + p.dy * cos);
    Offset back(Offset p) {
      final x = p.dx * stretch;
      return Offset(x * cos - p.dy * sin, x * sin + p.dy * cos);
    }

    final a = flat(_at), b = flat(by), c = flat(to);
    final d = 2 * (a.dx * (b.dy - c.dy) + b.dx * (c.dy - a.dy) + c.dx * (a.dy - b.dy));
    if (d.abs() < 1e-9) {
      _to(to);
      return;
    }
    double sq(Offset p) => p.dx * p.dx + p.dy * p.dy;
    final o = Offset(
        (sq(a) * (b.dy - c.dy) + sq(b) * (c.dy - a.dy) + sq(c) * (a.dy - b.dy)) / d,
        (sq(a) * (c.dx - b.dx) + sq(b) * (a.dx - c.dx) + sq(c) * (b.dx - a.dx)) / d);
    final r = (a - o).distance;
    double on(Offset p) => math.atan2(p.dy - o.dy, p.dx - o.dx);
    final start = on(a);
    double after(double x) => (x - start) % (2 * math.pi);
    var sweep = after(on(c));
    if (after(on(b)) > sweep) sweep -= 2 * math.pi;
    final steps = (sweep.abs() / (math.pi / 16)).ceil().clamp(2, 40);
    _curve(
        (t) => t == 1
            ? to
            : back(o + Offset.fromDirection(start + sweep * t, r)),
        steps);
  }

  static List<double> _listed(String s) => [
        for (final p in s.substring(s.indexOf('(') + 1).replaceAll(')', '').split(','))
          _num(p.trim()) ?? 0
      ];

  void _nurbs(Offset to, double nextKnot, double lastWeight, double knot, double weight,
      String said) {
    final l = _listed(said);
    if (!said.toUpperCase().contains('NURBS') || l.length < 4) {
      _to(to);
      return;
    }
    final last = l[0], p = l[1].round().clamp(1, 8);
    Offset at(double x, double y) =>
        Offset(l[2] == 0 ? x * w : x, l[3] == 0 ? y * h : y);
    final points = [_at], weights = [weight], knots = [knot];
    for (var i = 4; i + 3 < l.length; i += 4) {
      points.add(at(l[i], l[i + 1]));
      knots.add(l[i + 2]);
      weights.add(l[i + 3]);
    }
    points.add(to);
    weights.add(lastWeight);
    knots.add(nextKnot);
    while (knots.length < points.length + p + 1) {
      knots.add(last);
    }
    if (points.length <= p) {
      _to(to);
      return;
    }
    final from = knots[p], end = knots[points.length];
    Offset on(double t) {
      final u = from + (end - from) * t;
      var k = p;
      while (k < points.length - 1 && u >= knots[k + 1]) {
        k++;
      }
      final d = [
        for (var j = 0; j <= p; j++) (points[j + k - p] * weights[j + k - p], weights[j + k - p])
      ];
      for (var r = 1; r <= p; r++) {
        for (var j = p; j >= r; j--) {
          final a = knots[j + k - p], b = knots[j + 1 + k - r];
          final f = b == a ? 0.0 : (u - a) / (b - a);
          d[j] = (
            d[j - 1].$1 * (1 - f) + d[j].$1 * f,
            d[j - 1].$2 * (1 - f) + d[j].$2 * f
          );
        }
      }
      return d[p].$2 == 0 ? to : d[p].$1 / d[p].$2;
    }

    if (end <= from) {
      _to(to);
      return;
    }
    _curve((t) => t == 1 ? to : on(t), (points.length * 6).clamp(8, 200));
  }

  void row(String type, double Function(String) n, String said) {
    final rel = type.startsWith('Rel');
    Offset p(String x, String y) =>
        rel ? Offset(n(x) * w, n(y) * h) : Offset(n(x), n(y));
    final to = p('X', 'Y');
    switch (type) {
      case 'MoveTo' || 'RelMoveTo':
        runs.add([to]);
      case 'LineTo' || 'RelLineTo' || 'SplineStart' || 'SplineKnot':
        _to(to);
      case 'ArcTo':
        final d = to - _at, bow = n('A');
        if (d.distance < 1e-9 || bow.abs() < 1e-6) {
          _to(to);
        } else {
          _arc((_at + to) / 2 + Offset(d.dy, -d.dx) / d.distance * bow, to, 0, 1);
        }
      case 'EllipticalArcTo' || 'RelEllipticalArcTo':
        _arc(p('A', 'B'), to, n('C'), n('D'));
      case 'RelCubBezTo':
        _cubic(p('A', 'B'), p('C', 'D'), to);
      case 'RelQuadBezTo':
        final a = p('A', 'B'), from = _at;
        _cubic(from + (a - from) * (2 / 3), to + (a - to) * (2 / 3), to);
      case 'Ellipse':
        final a = p('A', 'B') - to, b = p('C', 'D') - to;
        runs.add([to + a]);
        _curve((t) => to + a * math.cos(t * 2 * math.pi) + b * math.sin(t * 2 * math.pi), 48);
        runs.last.last = runs.last.first;
      case 'PolylineTo':
        final l = _listed(said);
        for (var i = 2; i + 1 < l.length; i += 2) {
          _to(Offset(l[0] == 0 ? l[i] * w : l[i], l[1] == 0 ? l[i + 1] * h : l[i + 1]));
        }
        _to(to);
      case 'NURBSTo':
        _nurbs(to, n('A'), n('B'), n('C'), n('D'), said);
    }
  }
}

/// Where a shape's own inches are on the page.
class _Place {
  const _Place(this.a, this.b, this.c, this.d, this.e, this.f);
  final double a, b, c, d, e, f;
  Offset call(Offset p) =>
      Offset(a * p.dx + c * p.dy + e, b * p.dx + d * p.dy + f);

  /// Something in this one, turned, turned over, and moved.
  _Place of(_Sheet s, [double wide = 1, double high = 1]) {
    final turn = s.number('Angle') ?? 0;
    final fx = s.on('FlipX') ? -1.0 : 1.0, fy = s.on('FlipY') ? -1.0 : 1.0;
    final cos = math.cos(turn), sin = math.sin(turn);
    final x = s.number('LocPinX') ?? s.width / 2, y = s.number('LocPinY') ?? s.height / 2;
    final px = (s.number('PinX') ?? 0) * wide, py = (s.number('PinY') ?? 0) * high;
    final m = _Place(cos * fx * wide, sin * fx * wide, -sin * fy * high, cos * fy * high,
        px - (cos * fx * wide * x - sin * fy * high * y),
        py - (sin * fx * wide * x + cos * fy * high * y));
    return _Place(
        a * m.a + c * m.b, b * m.a + d * m.b, //
        a * m.c + c * m.d, b * m.c + d * m.d,
        a * m.e + c * m.f + e, b * m.e + d * m.f + f);
  }

  /// How far round what is written along [turn] in it is, clockwise.
  double turned(double turn) {
    final o = this(Offset.zero), p = this(Offset.fromDirection(turn));
    return (p - o).direction;
  }
}

class _Page {
  _Page(this.file, this.prefix, this._order);
  final _File file;
  final String prefix;
  final boxes = <LooseBox>[];
  final arrows = <LooseArrow>[];

  /// The box for each sheet, for what is stuck to it.
  final _boxFor = <String, String>{};
  final _late = <void Function()>[];
  final _hidden = <String>{};
  var _variation = (0, 0);
  int _order;
  var _count = 0;
  var _part = '';

  Rect? get bounds {
    Rect? r;
    for (final x in [
      for (final b in boxes) b.at,
      for (final a in arrows)
        for (final p in [a.start!, ...a.bends!, a.end!]) p & Size.zero,
    ]) {
      r = r?.expandToInclude(x) ?? x;
    }
    return r;
  }

  void read(XmlElement page, String part) {
    _part = part;
    final from = file.inPart(page, 'visio/pages/pages.xml');
    final root = from == null ? null : file.xml(from);
    if (root == null) return;
    final sheet = page.childElements.where((e) => e.name.local == 'PageSheet').firstOrNull;
    double cell(String n, double or) =>
        sheet == null ? or : _num(_cellsOf(sheet)[n]?.getAttribute('V')) ?? or;
    final drawn = cell('DrawingScale', 1);
    final k = _px * (drawn <= 0 ? 1 : cell('PageScale', 1) / drawn);
    int look(String n) => cell(n, 0).round().clamp(0, 3);
    _variation = (look('VariationColorIndex'), look('VariationStyleIndex'));
    _hidden
      ..clear()
      ..addAll([
        if (sheet != null)
          for (final r in _rowsOf(_sectionsOf(sheet)[('Layer', '0')]).entries)
            if (_cellsOf(r.value)['Visible']?.getAttribute('V') == '0') r.key
      ]);
    _boxFor.clear();
    final ends = <String, List<String?>>{};
    for (final c in root.descendantElements) {
      if (c.name.local != 'Connect') continue;
      final end = switch (c.getAttribute('FromCell')) {
        'BeginX' => 0,
        'EndX' => 1,
        _ => null,
      };
      if (end == null) continue;
      (ends[c.getAttribute('FromSheet') ?? ''] ??= [null, null])[end] =
          c.getAttribute('ToSheet');
    }
    for (final s in _shapesIn(root)) {
      _shape(s, null, _Place(k, 0, 0, -k, 0, 0), from!, ends, null, 0);
    }
    // An arrow can be to a shape that comes after it.
    for (final f in _late) {
      f();
    }
    _late.clear();
  }

  void _shape(XmlElement e, _Master? within, _Place on, String from,
      Map<String, List<String?>> ends, Object? group, int depth,
      [double wide = 1, double high = 1]) {
    if (depth > 30 || e.getAttribute('Type') == 'Guide') return;
    if (++_count > 20000) throw const FormatException('too many');
    final own = file.master(e.getAttribute('Master'));
    final m = own ?? within;
    final shape = own != null
        ? own.shapes[e.getAttribute('MasterShape')] ?? own.first
        : m?.shapes[e.getAttribute('MasterShape')];
    final s = _Sheet(file, e, shape, (from, m?.from), _variation);
    final layers = (s.value('LayerMember') ?? '').split(';').where((l) => l.isNotEmpty);
    if (layers.isNotEmpty && layers.every(_hidden.contains)) return;
    final id = '$prefix$_part${e.getAttribute('ID') ?? ''}'
        '${depth > 0 && group != null ? '.$_count' : ''}';
    final place = on.of(s, wide, high);
    var kids = _shapesIn(e);
    var kidsFrom = from;
    var kidsIn = m;
    var grown = (1.0, 1.0);
    if (kids.isEmpty && shape != null && _shapesIn(shape).isNotEmpty) {
      // It has what is in its master, as it is there.
      kids = _shapesIn(shape);
      kidsFrom = m!.from;
      kidsIn = null;
      grown = (s._grown(true), s._grown(false));
    }
    final name = own?.name ?? e.getAttribute('NameU') ?? e.getAttribute('Name') ?? '';
    if (kids.isEmpty) {
      _draw(s, id, name, place, ends, group);
      return;
    }
    // Something made of pieces is picked up as one. Shapes that somebody has
    // grouped are still shapes of their own.
    final holds = s.user('msvStructureType') == 'Container';
    final inside = [
      for (final k in kids) k,
      for (final k in kids)
        for (final d in k.descendantElements) if (d.name.local == 'Shape') d
    ];
    final said = inside
        .where((k) => k.childElements
            .any((t) => t.name.local == 'Text' && t.innerText.trim().isNotEmpty))
        .length;
    final one = group ??
        (said < 2 && !holds && !inside.any((k) => k.getAttribute('Master') != null)
            ? id
            : null);
    final before = boxes.length;
    void rest() {
      for (final k in kids) {
        _shape(k, kidsIn, place, kidsFrom, ends, one, depth + 1, grown.$1, grown.$2);
      }
    }

    final front = s.number('DisplayMode') == 2;
    if (front) rest();
    _draw(s, id, name, place, ends, one, holds: holds, lateWords: () {
      if (!front) rest();
    });
    // What is stuck to it is stuck to the biggest thing in it.
    final key = e.getAttribute('ID') ?? '';
    if (!_boxFor.containsKey(key)) {
      LooseBox? most;
      for (final b in boxes.skip(before)) {
        if (b.isWords || b.open) continue;
        if (most == null ||
            b.at.width * b.at.height > most.at.width * most.at.height) {
          most = b;
        }
      }
      if (most != null) _boxFor[key] = most.id;
    }
  }

  /// Put [s] down, with what is over it but under its words from [lateWords].
  void _draw(_Sheet s, String id, String name, _Place place,
      Map<String, List<String?>> ends, Object? group,
      {bool holds = false, void Function()? lateWords}) {
    final weight = (s.number('LineWeight') ?? .01) * _px;
    final width = weight.clamp(.3, 60).toDouble();
    final line = s.number('LinePattern') == 0 || weight <= 0 ? null : _line(s);
    final pieces = s.pieces;
    final fills = s.number('FillPattern') != 0 && pieces.any((p) => p.filled);
    final key = s.own.getAttribute('ID') ?? '';

    if (s.isLine && !(fills && _isSolid(pieces)) ||
        !fills && group == null && pieces.length == 1 && _tips(s) != null) {
      final stuck = ends[key];
      final a = stuck?[0] ?? s.stuck(true), b = stuck?[1] ?? s.stuck(false);
      final tips = _tips(s);
      final words = _words(s);
      if (a != null || b != null || tips != null || words.isNotEmpty) {
        _arrow(s, place, pieces, a, b, tips, words, line, width);
        lateWords?.call();
        return;
      }
    }

    final fill = fills ? _fill(s) : null;
    final dash = _dash(s, width);
    Rect? at;
    LooseBox? main;
    final order = _order++;
    List<List<Offset>> placed(_Piece p) =>
        [for (final r in p.runs) [for (final q in r) place(q)]];
    final solid = [for (final p in pieces) if (fill != null && p.filled) p];
    final bare = [for (final p in pieces) if (!solid.contains(p) && p.lined) p];
    final round = (s.number('Rounding') ?? 0) * _px;
    if (solid.isNotEmpty) {
      final runs = [for (final p in solid) ...placed(p)];
      final r = _around(runs);
      final edged = line != null && solid.every((p) => p.lined);
      main = _known(runs, r, round, name, id) ??
          LooseBox(id, _kindOf(name) ?? FlowShape.step, r,
              path: [for (final q in runs) flowRunIn(_rounded(q, round), r)]);
      main
        ..fill = fill
        ..alpha = 1 - (s.number('FillForegndTrans') ?? 0).clamp(0, 1)
        ..line = edged ? line : null;
      at = r;
      if (line != null && !edged) {
        bare.insertAll(0, [for (final p in solid) if (p.lined) p]);
      }
    }
    final lines = line == null ? <List<Offset>>[] : [for (final p in bare) ...placed(p)];
    LooseBox? drawn;
    if (lines.isNotEmpty) {
      final r = _around(lines);
      // An outline with nothing in it is still a box.
      final whole = main == null && bare.length == 1 && _isSolid(bare)
          ? _known(lines, r, round, name, id)
          : null;
      if (whole != null) {
        main = whole..line = line;
        at = r;
      } else {
        drawn = LooseBox(main == null ? id : '$id/line', FlowShape.words, r,
            path: [for (final q in lines) flowRunIn(_rounded(q, round), r)],
            open: true, line: line);
        at ??= r;
      }
    }
    for (final b in [if (main != null) main, if (drawn != null) drawn]) {
      b
        ..width = width
        ..dash = dash
        ..order = order
        ..group = group ?? (main != null && drawn != null ? id : null);
    }
    main?.holds = holds;

    final whole = _around([
      [for (final p in [Offset.zero, Offset(s.width, 0), Offset(s.width, s.height), Offset(0, s.height)]) place(p)]
    ]);
    if (s.picture case final part?) {
      final bytes = file.picture(part);
      main = (bytes != null
          ? (LooseBox(id, FlowShape.words, whole)..picture = (bytes: bytes, size: whole.size))
          : missingPicture(id, whole, bare: _words(s).isNotEmpty))
        ..order = order
        ..group = group;
      at = whole;
    }

    final words = _words(s);
    void put(LooseBox b) {
      boxes.add(b);
      _boxFor[key] ??= b.id;
    }

    if (words.isEmpty) {
      if (main != null) put(main);
      if (drawn != null) put(drawn);
      lateWords?.call();
      return;
    }
    // Where its words go, which can be anywhere.
    final wide = s.number('TxtWidth') ?? s.width, tall = s.number('TxtHeight') ?? s.height;
    final pin = Offset(s.number('TxtPinX') ?? s.width / 2, s.number('TxtPinY') ?? s.height / 2);
    final loc = Offset(s.number('TxtLocPinX') ?? wide / 2, s.number('TxtLocPinY') ?? tall / 2);
    final turn = s.number('TxtAngle') ?? 0;
    final cos = math.cos(turn), sin = math.sin(turn);
    Offset spot(double x, double y) {
      final d = Offset(x, y) - loc;
      return place(pin + Offset(d.dx * cos - d.dy * sin, d.dx * sin + d.dy * cos));
    }

    final round0 = place.turned(turn);
    final quarter = (math.sin(round0)).abs() > .7;
    final corners = [spot(0, 0), spot(wide, 0), spot(wide, tall), spot(0, tall)];
    final level = math.sin(2 * round0).abs() < .1;
    final mid = (corners[0] + corners[2]) / 2;
    final scale = (place(const Offset(1, 0)) - place(Offset.zero)).distance;
    final room = level
        ? _around([corners])
        : Rect.fromCenter(center: mid, width: wide.abs() * scale, height: tall.abs() * scale);
    final first = s.inRow('Paragraph', _firstRow(s), 'HorzAlign');
    final align = switch (_num(first)?.round()) { 0 || 3 => -1, 2 => 1, _ => 0 };
    final valign = switch (s.number('VerticalAlign')?.round()) { 0 => -1, 2 => 1, _ => 0 };
    double margin(String n) => (s.number('${n}Margin') ?? 0) * _px;
    final pad = Offset(
        align > 0 ? margin('Right') : margin('Left'), // stays-english: Visio's names
        valign == 0 ? 0 : valign < 0 ? margin('Top') : margin('Bottom')); // stays-english: Visio's names
    LooseBox look(LooseBox b) => b
      ..words = markdownOf(words)
      ..text = colourOf(words) ?? '000000' // stays-english: a colour
      ..font = words.first.size
      ..lineHeight = 1.2
      ..mono = words.every((l) => l.mono || l.words.isEmpty)
      ..align = align
      ..valign = valign
      ..turned = quarter || s.number('TextDirection') == 1;
    final by = _apart(s);
    final same = main != null &&
        main.picture == null &&
        !main.standsIn &&
        at != null &&
        lateWords == null &&
        (room.center - at.center).distance < 3 &&
        (room.width - at.width).abs() < math.max(8, at.width * .12) &&
        (room.height - at.height).abs() < math.max(8, at.height * .12);
    if (same) {
      final held = main;
      putSaid(boxes, look(held)..pad = pad, words, by: by, slack: 1.05);
      _boxFor[key] ??= held.id;
      if (drawn != null) put(drawn);
      return;
    }
    if (main != null) put(main);
    if (drawn != null) put(drawn);
    lateWords?.call();
    final t = LooseBox(main == null && drawn == null ? id : '$id/words', FlowShape.words, room,
        order: _order++, group: group);
    putSaid(boxes, look(t)..pad = pad, words, by: by, slack: 1.05);
    if (group != null) {
      for (final b in boxes.reversed) {
        if (!b.id.startsWith(t.id)) break;
        b.group = group;
      }
    }
    if (main == null && drawn == null) _boxFor[key] ??= id;
  }

  static bool _isSolid(List<_Piece> all) => all.any((p) =>
      p.runs.any((r) => r.length > 3 && (r.first - r.last).distance < .01));

  static Rect _around(List<List<Offset>> runs) {
    var r = runs.first.first & Size.zero;
    for (final p in runs.expand((r) => r)) {
      r = r.expandToInclude(p & Size.zero);
    }
    return r;
  }

  /// The shape of ours that [runs] is, when it is exactly that.
  static LooseBox? _known(List<List<Offset>> runs, Rect r, double round, String name, String id) {
    if (runs.length != 1 || r.shortestSide < 2) return null;
    final run = <Offset>[];
    for (final p in runs.first) {
      if (run.isEmpty || (p - run.last).distance > .2) run.add(p);
    }
    if (run.length > 1 && (run.first - run.last).distance < .5) {
      run.removeLast();
    } else if (run.length != 4) {
      return null;
    }
    final c = r.center, a = r.width / 2, b = r.height / 2;
    if (run.length > 10 &&
        run.every((p) {
          final x = (p.dx - c.dx) / a, y = (p.dy - c.dy) / b;
          return (math.sqrt(x * x + y * y) - 1).abs() < .02;
        })) {
      return LooseBox(id, FlowShape.ellipse, r);
    }
    if (run.length == 4 &&
        [r.topCenter, r.centerRight, r.bottomCenter, r.centerLeft]
            .every((m) => run.any((p) => (p - m).distance < 1))) {
      return LooseBox(id, FlowShape.decision, r);
    }
    // How far in from a corner the line along the top starts.
    final top = [for (final p in run) if ((p.dy - r.top).abs() < .3) p.dx];
    if (top.length < 2) return null;
    final corner = math.max(0.0, top.reduce(math.min) - r.left);
    if (corner > r.shortestSide / 2 + 1) return null;
    for (final p in run) {
      // Every point is on the edge of a box whose corners are that round.
      final dx = math.max(0.0, (p.dx - c.dx).abs() - (a - corner));
      final dy = math.max(0.0, (p.dy - c.dy).abs() - (b - corner));
      final off = corner < .5
          ? math.min(((p.dx - c.dx).abs() - a).abs(), ((p.dy - c.dy).abs() - b).abs())
          : dx > 0 && dy > 0
              ? (Offset(dx, dy).distance - corner).abs()
              : math.min((dx - corner).abs(), (dy - corner).abs());
      if (off > math.max(.6, corner * .08)) return null;
    }
    if (corner < .5 &&
        ![r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]
            .every((m) => run.any((p) => (p - m).distance < .6))) {
      return null;
    }
    final by = math.max(corner, math.min(round, r.shortestSide / 2));
    final kind = _kindOf(name);
    if (by > r.height / 2 - 1 && r.width > r.height) return LooseBox(id, FlowShape.start, r);
    return LooseBox(
        id, kind == FlowShape.sub ? FlowShape.sub : FlowShape.step, r, radius: by);
  }

  /// What a shape with a name of its own is for.
  static FlowShape? _kindOf(String name) {
    final n = name.toLowerCase().replaceFirst(RegExp(r'[. ]\d+$'), '');
    return switch (n) {
      'data' || 'external data' => FlowShape.io,
      'document' || 'multiple documents' => FlowShape.document,
      'database' || 'stored data' || 'direct data' => FlowShape.data,
      'subprocess' || 'predefined process' => FlowShape.sub,
      _ => null,
    };
  }

  /// [run] with its corners as round as [by].
  static List<Offset> _rounded(List<Offset> run, double by) {
    if (by < .5 || run.length < 3 || run.length > 40) return run;
    final closed = (run.first - run.last).distance < .5;
    final p = closed ? run.sublist(0, run.length - 1) : run;
    final out = <Offset>[];
    for (var i = 0; i < p.length; i++) {
      if (!closed && (i == 0 || i == p.length - 1)) {
        out.add(p[i]);
        continue;
      }
      final a = p[(i - 1) % p.length], q = p[i], b = p[(i + 1) % p.length];
      final la = (a - q).distance, lb = (b - q).distance;
      if (la < .01 || lb < .01) continue;
      final r = math.min(by, math.min(la, lb) / 2);
      final from = q + (a - q) / la * r, to = q + (b - q) / lb * r;
      for (var k = 0; k <= 5; k++) {
        final t = k / 5, u = 1 - t;
        out.add(from * (u * u) + q * (2 * u * t) + to * (t * t));
      }
    }
    if (closed && out.isNotEmpty) out.add(out.first);
    return out;
  }

  // ── Looks ──────────────────────────────────────────────────────────────

  String? _line(_Sheet s) {
    final v = s.value('LineColor');
    final c = file.colour(v) ??
        (v == 'Themed' ? s.themedLine() : null) ??
        '000000'; // stays-english: a colour
    final clear = (s.number('LineColorTrans') ?? 0).clamp(0.0, 1.0);
    return clear > .98 ? null : hexOf(c, 1 - clear);
  }

  String? _fill(_Sheet s) {
    final pattern = s.number('FillPattern')?.round() ?? 1;
    if ((s.number('FillForegndTrans') ?? 0) > .98) return null;
    final v = s.value('FillForegnd');
    final front = file.colour(v);
    if (v == 'Themed' && front == null) {
      return s.themedFill();
    }
    final c = front ?? 'FFFFFF'; // stays-english: a colour
    if (s.on('FillGradientEnabled')) {
      // One that runs from colour to colour is what is in the middle of it.
      final stops = [
        for (final e in s._from)
          for (final r in _rowsOf(_sectionsOf(e)[('FillGradient', '0')]).values)
            if (file.colour(_cellsOf(r)['GradientStopColor']?.getAttribute('V')) case final c?) c
      ];
      if (stops.isNotEmpty) return stops[stops.length ~/ 2];
    }
    if (pattern < 2) return c;
    final back = rgbOf(file.colour(s.value('FillBkgnd'))) ?? 0xFFFFFF;
    return _hex(_mixed(rgbOf(c)!, back, pattern < 25 ? .4 : .5));
  }

  /// Its dashes are as many times the line's own width.
  static Dash? _dash(_Sheet s, double width) {
    final n = s.number('LinePattern')?.round() ?? 1;
    if (n < 2) return null;
    final by = math.max(width, .75);
    return switch (n) {
      3 || 10 || 17 || 23 => (math.max(.1, by * .5), by * 3),
      4 || 5 || 6 || 7 || 8 => (by * 6, by * 3),
      9 || 11 || 12 || 13 || 14 || 15 => (by * 3, by * 2),
      16 || 18 || 19 || 20 || 21 || 22 => (by * 9, by * 4),
      _ => (by * 5, by * 3),
    };
  }

  static FlowTips? _tips(_Sheet s) {
    FlowTip tip(String end) => switch (s.number(end)?.round() ?? 0) {
          < 1 => FlowTip.none,
          1 || 3 || 7 || 12 => FlowTip.open,
          9 || 23 => FlowTip.bar,
          10 => FlowTip.dot,
          11 || 22 => FlowTip.diamond,
          14 || 15 || 16 || 17 || 18 || 19 => FlowTip.hollow,
          20 || 41 || 42 => FlowTip.hollowDot,
          21 => FlowTip.hollowDiamond,
          24 => FlowTip.one,
          25 || 26 => FlowTip.onlyOne,
          27 => FlowTip.many,
          28 => FlowTip.oneMany,
          29 => FlowTip.zeroMany,
          30 => FlowTip.zeroOne,
          _ => FlowTip.arrow,
        };
    final a = tip('BeginArrow'), b = tip('EndArrow');
    if (a == FlowTip.none && b == FlowTip.none) return null;
    final size = s.number(b == FlowTip.none ? 'BeginArrowSize' : 'EndArrowSize')?.round() ?? 2;
    final w = (s.number('LineWeight') ?? .01) * _px;
    return FlowTips(a, b,
        const [4.0, 5.5, 7.5, 9.5, 12.0, 16.0, 22.0][size.clamp(0, 6)] + w * 1.5);
  }

  static double _apart(_Sheet s) {
    final v = _num(s.inRow('Paragraph', '0', 'SpLine')) ?? -1.2;
    return v < 0 ? (-v * 1.0).clamp(.8, 3) : 1.2;
  }

  static String _firstRow(_Sheet s) =>
      s.words?.childElements.where((e) => e.name.local == 'pp').firstOrNull?.getAttribute('IX') ??
      '0';

  List<SaidLine> _words(_Sheet s) {
    final of = s.words;
    if (of == null || s.on('HideText') || of.innerText.trim().isEmpty) return const [];
    SaidLook look(String row) {
      String? cell(String n) => s.inRow('Character', row, n);
      final style = _num(cell('Style'))?.round() ?? 0;
      final said = cell('Font') ?? '';
      final font = said == 'Themed' ? file.theme.font ?? '' : file.fonts[said] ?? said;
      final v = cell('Color');
      return (
        // Visio's usual letters are smaller than ours of the same size.
        size: ((_num(cell('Size')) ?? .125) * _px * (font.startsWith('Calibri') ? .9 : 1))
            .clamp(4, 200)
            .toDouble(),
        color: file.colour(v) ??
            (v == 'Themed'
                ? _onFill(s, s.themedWords())
                : null),
        bold: style & 1 != 0,
        italic: style & 2 != 0,
        under: style & 4 != 0,
        mono: RegExp('mono|courier|consol', caseSensitive: false)
            .hasMatch(font),
      );
    }

    var row = '0', para = '0';
    final lines = <SaidLine>[];
    var now = <(String, SaidLook)>[];
    var how = look('0');
    var caps = _num(s.inRow('Character', '0', 'Case')) == 1;
    void line() {
      if (now.every((r) => r.$1.trim().isEmpty)) {
        lines.add(blankLine(how.size));
      } else {
        final bullet = (_num(s.inRow('Paragraph', para, 'Bullet')) ?? 0) > 0;
        lines.add(saidLine([if (bullet) ('• ', now.first.$2), ...now], 0));
      }
      now = [];
    }

    void walk(XmlNode n, int depth) {
      if (n is XmlText || n is XmlCDATA) {
        final parts = (n.value ?? '').replaceAll(RegExp('\r\n?|\u2028|\u2029'), '\n').split('\n');
        for (final (i, t) in parts.indexed) {
          if (i > 0) line();
          if (t.isNotEmpty) {
            now.add((caps ? t.toUpperCase() : t.replaceAll('\t', '  '), how));
          }
        }
      } else if (n is XmlElement && depth < 8) {
        switch (n.name.local) {
          case 'cp':
            row = n.getAttribute('IX') ?? '0';
            how = look(row);
            caps = _num(s.inRow('Character', row, 'Case')) == 1;
          case 'pp':
            para = n.getAttribute('IX') ?? '0';
        }
        for (final c in n.children) {
          walk(c, depth + 1);
        }
      }
    }

    walk(of, 0);
    if (now.isNotEmpty) line();
    while (lines.isNotEmpty && lines.last.words.isEmpty) {
      lines.removeLast();
    }
    while (lines.isNotEmpty && lines.first.words.isEmpty) {
      lines.removeAt(0);
    }
    return lines;
  }

  /// [colour] where it can be read on [s], and otherwise black or white.
  String? _onFill(_Sheet s, String? colour) {
    final fill = s.number('FillPattern') == 0 || s.pieces.every((p) => !p.filled)
        ? 'FFFFFF' // stays-english: a colour
        : _fill(s) ?? 'FFFFFF'; // stays-english: a colour
    final on = tintLight(fill);
    if (colour != null && (tintLight(colour) - on).abs() > .3) return colour;
    return on < .45 ? 'FFFFFF' : '000000'; // stays-english: colours
  }

  // ── Arrows ─────────────────────────────────────────────────────────────

  void _arrow(_Sheet s, _Place place, List<_Piece> pieces, String? a, String? b,
      FlowTips? tips, List<SaidLine> words, String? line, double width) {
    var run = <Offset>[];
    for (final p in pieces) {
      if (p.runs.first.length > run.length) run = p.runs.first;
    }
    run = [for (final p in run) place(p)];
    if (run.length < 2) {
      // It is always in the space its shape is in, where that is not turned.
      final from = (s.number('BeginX') ?? 0, s.number('BeginY') ?? 0);
      final to = (s.number('EndX') ?? 0, s.number('EndY') ?? 0);
      final dx = to.$1 - from.$1, dy = to.$2 - from.$2;
      final o = place(Offset.zero);
      run = [o, o + Offset(dx, -dy) * _px];
    }
    final curved = pieces.any((p) => p.curved) && run.length > 3;
    final at = [run.first];
    for (var i = 1; i < run.length; i++) {
      if ((run[i] - at.last).distance > .5) at.add(run[i]);
    }
    if (at.length < 2) return;
    // Points along a straight line say nothing.
    if (!curved) {
      for (var i = at.length - 2; i > 0; i--) {
        final u = at[i] - at[i - 1], v = at[i + 1] - at[i];
        if ((u.dx * v.dy - u.dy * v.dx).abs() < .01 * u.distance * v.distance &&
            u.dx * v.dx + u.dy * v.dy > 0) {
          at.removeAt(i);
        }
      }
    }
    final square = [for (var i = 1; i < at.length; i++) at[i] - at[i - 1]]
        .every((d) => d.dx.abs() < .6 || d.dy.abs() < .6);
    (double, Offset)? label;
    if (words.isNotEmpty) {
      final wide = s.number('TxtWidth') ?? s.width, tall = s.number('TxtHeight') ?? s.height;
      final pin =
          Offset(s.number('TxtPinX') ?? s.width / 2, s.number('TxtPinY') ?? s.height / 2);
      final loc = Offset(
          s.number('TxtLocPinX') ?? wide / 2, s.number('TxtLocPinY') ?? tall / 2);
      final turn = s.number('TxtAngle') ?? 0;
      final d = Offset(wide / 2, tall / 2) - loc;
      final mid = place(pin +
          Offset(d.dx * math.cos(turn) - d.dy * math.sin(turn),
              d.dx * math.sin(turn) + d.dy * math.cos(turn)));
      final (t, on) = _nearest(at, mid);
      label = (t, mid - on);
    }
    final order = _order++;
    final round = (s.number('Rounding') ?? 0) * _px;
    _late.add(() {
      arrows.add(LooseArrow(
          from: _boxFor[a],
          to: _boxFor[b],
          start: at.first,
          end: at.last,
          bends: at.sublist(1, at.length - 1),
          words: markdownOf(words),
          color: line ?? 'FFFFFF', // stays-english: a colour
          width: width,
          text: colourOf(words) ?? '000000', // stays-english: a colour
          font: words.firstOrNull?.size,
          label: label,
          tips: tips ?? const FlowTips(FlowTip.none, FlowTip.none),
          route: curved ? 'curve' : square && at.length > 2 ? 'elbow' : 'straight',
          radius: round,
          dash: _dash(s, width),
          order: order));
    });
  }

  /// How far along [run] the point nearest [p] is, and where that is.
  static (double, Offset) _nearest(List<Offset> run, Offset p) {
    var all = 0.0;
    for (var i = 1; i < run.length; i++) {
      all += (run[i] - run[i - 1]).distance;
    }
    var best = (0.5, run.first), least = double.infinity, gone = 0.0;
    for (var i = 1; i < run.length; i++) {
      final d = run[i] - run[i - 1], l = d.distance;
      if (l == 0) continue;
      final t = (((p - run[i - 1]).dx * d.dx + (p - run[i - 1]).dy * d.dy) / (l * l))
          .clamp(0.0, 1.0);
      final q = run[i - 1] + d * t;
      if ((q - p).distance < least) {
        least = (q - p).distance;
        best = ((gone + l * t) / all, q);
      }
      gone += l;
    }
    return best;
  }
}
