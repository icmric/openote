/// Windows' own kind of picture, a metafile (`.emf`), as an SVG. Office keeps
/// drawings in them, and nothing else can show one.
///
/// A metafile is a list of the calls that drew it. Only the ones that leave a
/// mark are followed; the newer ones some files have as well say the same
/// again. What cannot be followed is left out.
library;

import 'dart:convert';
import 'dart:io' show ZLibCodec;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

bool looksLikeEmf(Uint8List b) =>
    b.length > 88 &&
    ByteData.sublistView(b).getUint32(0, Endian.little) == 1 &&
    ByteData.sublistView(b).getUint32(40, Endian.little) == 0x464D4520;

/// [emf] as an SVG. Null when it is not a metafile, or draws nothing that can
/// be shown.
Uint8List? emfAsSvg(Uint8List emf) {
  if (!looksLikeEmf(emf)) return null;
  try {
    final svg = _Player(emf).play();
    return svg == null ? null : Uint8List.fromList(utf8.encode(svg));
  } on RangeError {
    return null; // Cut short, or it says that something is where nothing is.
  } on FormatException {
    return null;
  }
}

/// A way of changing places: `x' = a x + c y + e`, `y' = b x + d y + f`.
class _Move {
  const _Move(this.a, this.b, this.c, this.d, this.e, this.f);
  static const none = _Move(1, 0, 0, 1, 0, 0);
  final double a, b, c, d, e, f;
  Offset call(Offset p) => Offset(a * p.dx + c * p.dy + e, b * p.dx + d * p.dy + f);
  _Move then(_Move n) => _Move(
      a * n.a + b * n.c, a * n.b + b * n.d, //
      c * n.a + d * n.c, c * n.b + d * n.d,
      e * n.a + f * n.c + n.e, e * n.b + f * n.d + n.f);
}

typedef _Pen = ({int? color, double width, int dash});
typedef _Font = ({double height, bool bold, bool italic, double turn});

/// What is set while drawing. Kept and put back as a whole.
class _Set {
  _Set();
  _Set.from(_Set s)
      : world = s.world,
        mode = s.mode,
        windowAt = s.windowAt,
        windowBy = s.windowBy,
        viewAt = s.viewAt,
        viewBy = s.viewBy,
        pen = s.pen,
        brush = s.brush,
        font = s.font,
        words = s.words,
        align = s.align,
        winding = s.winding,
        clip = s.clip,
        at = s.at;
  var world = _Move.none;
  var mode = 1;
  var windowAt = Offset.zero, viewAt = Offset.zero;
  var windowBy = const Offset(1, 1), viewBy = const Offset(1, 1);
  _Pen pen = (color: 0, width: 0, dash: 0);
  int? brush = 0xFFFFFF;
  _Font font = (height: 12, bold: false, italic: false, turn: 0);
  var words = 0, align = 0;
  var winding = false;
  String? clip;
  var at = Offset.zero;

  Offset call(Offset p) {
    final q = world(p);
    if (mode == 1) return q - windowAt + viewAt;
    final x = windowBy.dx == 0 ? 1.0 : viewBy.dx / windowBy.dx;
    final y = windowBy.dy == 0 ? 1.0 : viewBy.dy / windowBy.dy;
    return Offset((q.dx - windowAt.dx) * x + viewAt.dx, (q.dy - windowAt.dy) * y + viewAt.dy);
  }

  /// How much bigger a length is on the picture.
  double get scale {
    final o = this(Offset.zero);
    return ((this(const Offset(1, 0)) - o).distance + (this(const Offset(0, 1)) - o).distance) / 2;
  }
}

class _Player {
  _Player(this.bytes) : data = ByteData.sublistView(bytes);
  final Uint8List bytes;
  final ByteData data;
  final out = StringBuffer();
  final defs = StringBuffer();
  var now = _Set();
  final kept = <_Set>[];
  final things = <int, Object?>{};

  /// The path being made, which is drawn when it is done.
  StringBuffer? path;
  String made = '';
  var clips = 0;
  var marks = 0;

  int i(int at) => data.getInt32(at, Endian.little);
  int u(int at) => data.getUint32(at, Endian.little);
  double f(int at) => data.getFloat32(at, Endian.little);
  Offset p(int at) => Offset(i(at).toDouble(), i(at + 4).toDouble());
  Offset p16(int at) => Offset(data.getInt16(at, Endian.little).toDouble(),
      data.getInt16(at + 2, Endian.little).toDouble());
  int rgb(int at) => bytes[at] << 16 | bytes[at + 1] << 8 | bytes[at + 2];

  static String n(double v) {
    if (!v.isFinite) return '0';
    final t = v.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
    return t == '-0' ? '0' : t;
  }

  static String hex(int c) => '#${c.toRadixString(16).padLeft(6, '0')}';
  String to(Offset p) {
    final q = now(p);
    return '${n(q.dx)} ${n(q.dy)}';
  }

  String? play() {
    // How big it is, in hundredths of a millimetre, and what that is here.
    final wide = u(72) / math.max(1, u(80)) / 100, high = u(76) / math.max(1, u(84)) / 100;
    var box = [i(24) * wide, i(28) * high, i(32) * wide, i(36) * high];
    if (box[2] - box[0] < 1 || box[3] - box[1] < 1) {
      box = [for (var k = 0; k < 4; k++) i(8 + k * 4).toDouble()];
    }
    if (box[2] - box[0] < .5 || box[3] - box[1] < .5) return null;
    for (var at = 0, count = 0; at + 8 <= bytes.length; count++) {
      final type = u(at), size = u(at + 4);
      if (size < 8 || at + size > bytes.length || type == 14 || count > 200000) break;
      record(type, at, size);
      if (out.length > 20 << 20) return null;
      at += size;
    }
    if (marks == 0) return null;
    return '<svg xmlns="http://www.w3.org/2000/svg" ' // stays-english: SVG
        'viewBox="${n(box[0])} ${n(box[1])} ${n(box[2] - box[0])} ${n(box[3] - box[1])}" '
        'width="${n(box[2] - box[0])}" height="${n(box[3] - box[1])}">'
        '<defs>$defs</defs>$out</svg>';
  }

  void record(int type, int at, int size) {
    // The points of a run: where they start, how many, and whether they are
    // written small.
    List<Offset> points(int from, int count, bool small) {
      if (count < 0 || count > size) throw const FormatException('too many');
      return [
        for (var k = 0; k < count; k++) small ? p16(from + k * 4) : p(from + k * 8)
      ];
    }

    switch (type) {
      case 9:
        now.windowBy = p(at + 8);
      case 10:
        now.windowAt = p(at + 8);
      case 11:
        now.viewBy = p(at + 8);
      case 12:
        now.viewAt = p(at + 8);
      case 17:
        now.mode = u(at + 8);
      case 19:
        now.winding = u(at + 8) == 2;
      case 22:
        now.align = u(at + 8);
      case 24:
        now.words = rgb(at + 8);
      case 27:
        now.at = p(at + 8);
        path?.write('M${to(now.at)}');
      case 33:
        if (kept.length < 200) kept.add(_Set.from(now));
      case 34:
        for (var k = i(at + 8).abs(); k > 0 && kept.isNotEmpty; k--) {
          now = kept.removeLast();
        }
      case 35:
        now.world = move(at + 8);
      case 36:
        final by = move(at + 8);
        now.world = switch (u(at + 32)) {
          1 => _Move.none,
          2 => by.then(now.world),
          3 => now.world.then(by),
          4 => by,
          _ => now.world,
        };
      case 37:
        final id = u(at + 8);
        pick(id >= 0x80000000 ? _stock(id & 0xff) : things[id]);
      case 38:
        final style = u(at + 12);
        things[u(at + 8)] = (
          color: style & 15 == 5 ? null : rgb(at + 24),
          width: i(at + 16).abs().toDouble(),
          dash: style & 15
        );
      case 39:
        // Lines and pictures to fill with are as good as their colour.
        things[u(at + 8)] = (brush: u(at + 12) == 1 ? null : rgb(at + 16));
      case 95:
        final style = u(at + 28);
        things[u(at + 8)] = (
          color: style & 15 == 5 || u(at + 36) == 1 ? null : rgb(at + 40),
          width: u(at + 32).toDouble(),
          dash: style & 15
        );
      case 40:
        things.remove(u(at + 8));
      case 82:
        things[u(at + 8)] = (
          height: i(at + 12).abs().toDouble(),
          bold: i(at + 28) >= 600,
          italic: bytes[at + 32] != 0,
          turn: i(at + 20) / 10
        );
      case 54:
        final to0 = p(at + 8);
        if (path != null) {
          path!.write('L${to(to0)}');
        } else {
          draw('M${to(now.at)}L${to(to0)}', fill: false);
        }
        now.at = to0;
      case 2 || 3 || 4 || 5 || 6 || 85 || 86 || 87 || 88 || 89:
        final small = type > 80, kind = small ? type - 83 : type;
        poly(kind, points(at + 28, u(at + 24), small));
      case 7 || 8 || 90 || 91:
        final small = type > 80, many = u(at + 24);
        if (many > size) throw const FormatException('too many');
        final d = StringBuffer();
        var from = at + 32 + many * 4;
        for (var k = 0; k < many; k++) {
          final c = u(at + 32 + k * 4);
          run(d, points(from, c, small), close: type == 8 || type == 91);
          from += c * (small ? 4 : 8);
        }
        mark('$d', fill: type == 8 || type == 91);
      case 42 || 43 || 44:
        final a = p(at + 8), b = p(at + 16);
        final r = type == 42
            ? Offset((b.dx - a.dx).abs(), (b.dy - a.dy).abs())
            : type == 44
                ? p(at + 24)
                : Offset.zero;
        mark(round(a, b, r / 2));
      case 45 || 46 || 47:
        mark(arc(p(at + 8), p(at + 16), p(at + 24), p(at + 32), type), fill: type != 45);
      case 59:
        path = StringBuffer();
      case 60:
        made = '${path ?? ''}';
        path = null;
      case 61:
        path?.write('Z');
      case 62:
        draw(made, line: false);
      case 63:
        draw(made);
      case 64:
        draw(made, fill: false);
      case 30:
        final a = p(at + 8), b = p(at + 16);
        clip(round(a, b, Offset.zero));
      case 67:
        clip(made);
      case 75:
        now.clip = null;
      case 76:
        picture(at, p(at + 24), p(at + 32), 84, blend: false);
      case 77:
        picture(at, p(at + 24), p(at + 32), 84, blend: false);
      case 114:
        picture(at, p(at + 24), p(at + 32), 84, blend: true);
      case 81:
        picture(at, p(at + 24), p(at + 72), 48, blend: false);
      case 84:
        words(at);
    }
  }

  _Move move(int at) =>
      _Move(f(at), f(at + 4), f(at + 8), f(at + 12), f(at + 16), f(at + 20));

  static Object? _stock(int id) => switch (id) {
        0 => (brush: 0xFFFFFF),
        1 => (brush: 0xC0C0C0),
        2 => (brush: 0x808080),
        3 => (brush: 0x404040),
        4 => (brush: 0),
        5 => (brush: null),
        6 => (color: 0xFFFFFF, width: 0.0, dash: 0),
        7 => (color: 0, width: 0.0, dash: 0),
        8 => (color: null, width: 0.0, dash: 5),
        _ => null,
      };

  void pick(Object? thing) {
    switch (thing) {
      case final _Pen p:
        now.pen = p;
      case final ({int? brush}) b:
        now.brush = b.brush;
      case final _Font f:
        now.font = f;
    }
  }

  void run(StringBuffer d, List<Offset> of, {bool close = false, bool curve = false}) {
    if (of.isEmpty) return;
    d.write('M${to(of.first)}');
    for (var k = 1; k < of.length; k++) {
      d.write('${curve ? (k % 3 == 1 ? 'C' : ' ') : 'L'}${to(of[k])}');
    }
    if (close) d.write('Z');
  }

  void poly(int kind, List<Offset> of) {
    if (of.isEmpty) return;
    // From where it is, or from where it says.
    if (kind == 5 || kind == 6) of = [now.at, ...of];
    final curve = kind == 2 || kind == 5;
    if (curve) of = of.sublist(0, (of.length - 1) ~/ 3 * 3 + 1);
    final d = StringBuffer();
    run(d, of, close: kind == 3, curve: curve);
    if (kind == 5 || kind == 6) now.at = of.last;
    if (path != null && (kind == 5 || kind == 6)) {
      // It goes on from what is there.
      path!.write('$d'.substring('M${to(of.first)}'.length));
      return;
    }
    mark('$d', fill: kind == 3);
  }

  /// A box from [a] to [b] with corners as round as [r].
  String round(Offset a, Offset b, Offset r) {
    if (r.dx <= 0 || r.dy <= 0) {
      final d = StringBuffer();
      run(d, [a, Offset(b.dx, a.dy), b, Offset(a.dx, b.dy)], close: true);
      return '$d';
    }
    final x0 = math.min(a.dx, b.dx), x1 = math.max(a.dx, b.dx);
    final y0 = math.min(a.dy, b.dy), y1 = math.max(a.dy, b.dy);
    final rx = math.min(r.dx, (x1 - x0) / 2), ry = math.min(r.dy, (y1 - y0) / 2);
    const k = .4477;
    String c(double ax, double ay, double bx, double by, double x, double y) =>
        'C${to(Offset(ax, ay))} ${to(Offset(bx, by))} ${to(Offset(x, y))}';
    String l(double x, double y) => 'L${to(Offset(x, y))}';
    return 'M${to(Offset(x0 + rx, y0))}${l(x1 - rx, y0)}'
        '${c(x1 - rx * k, y0, x1, y0 + ry * k, x1, y0 + ry)}${l(x1, y1 - ry)}'
        '${c(x1, y1 - ry * k, x1 - rx * k, y1, x1 - rx, y1)}${l(x0 + rx, y1)}'
        '${c(x0 + rx * k, y1, x0, y1 - ry * k, x0, y1 - ry)}${l(x0, y0 + ry)}'
        '${c(x0, y0 + ry * k, x0 + rx * k, y0, x0 + rx, y0)}Z';
  }

  /// Round an ellipse, against the clock, from the way to [from] to the way to
  /// [until].
  String arc(Offset a, Offset b, Offset from, Offset until, int type) {
    final c = (a + b) / 2;
    final rx = math.max((b.dx - a.dx).abs() / 2, .001), ry = math.max((b.dy - a.dy).abs() / 2, .001);
    double on(Offset p) => math.atan2((p.dy - c.dy) / ry, (p.dx - c.dx) / rx);
    final start = on(from);
    var sweep = (on(until) - start) % (2 * math.pi) - 2 * math.pi;
    if (sweep.abs() < 1e-6) sweep = -2 * math.pi;
    final d = StringBuffer();
    run(
        d,
        [
          if (type == 47) c,
          for (var k = 0; k <= 32; k++)
            c + Offset(math.cos(start + sweep * k / 32) * rx, math.sin(start + sweep * k / 32) * ry)
        ],
        close: type != 45);
    return '$d';
  }

  /// Draw [d], or add it to the path being made.
  void mark(String d, {bool fill = true}) =>
      path != null ? path!.write(d) : draw(d, fill: fill);

  void draw(String d, {bool fill = true, bool line = true}) {
    final brush = fill ? now.brush : null, pen = line ? now.pen : null;
    if (d.isEmpty || brush == null && pen?.color == null) return;
    marks++;
    out.write('<path d="$d" fill="${brush == null ? 'none' : hex(brush)}"');
    if (brush != null && !now.winding) out.write(' fill-rule="evenodd"');
    if (pen?.color case final c?) {
      final w = math.max(pen!.width * now.scale, 1.0);
      out.write(' stroke="${hex(c)}" stroke-width="${n(w)}" stroke-linejoin="round"');
      final dash = switch (pen.dash) { 1 => [4, 2], 2 => [1, 2], 3 => [4, 2, 1, 2], 4 => [4, 2, 1, 2, 1, 2], _ => null };
      if (dash != null) {
        out.write(' stroke-dasharray="${[for (final v in dash) n(v * w)].join(' ')}"');
      }
    }
    out.write('${_clipped()}/>');
  }

  String _clipped() => now.clip == null ? '' : ' clip-path="url(#${now.clip})"';

  void clip(String d) {
    if (d.isEmpty || clips > 2000) return;
    now.clip = 'c${clips++}';
    defs.write('<clipPath id="${now.clip}"><path d="$d"/></clipPath>');
  }

  /// A picture at [a], [by] big, that is said to be somewhere by what is
  /// [where] into it.
  void picture(int at, Offset a, Offset by, int where, {required bool blend}) {
    final info = u(at + where), infoSize = u(at + where + 4);
    final bits = u(at + where + 8), bitsSize = u(at + where + 12);
    final p0 = now(a), p1 = now(a + by);
    final x = math.min(p0.dx, p1.dx), y = math.min(p0.dy, p1.dy);
    final w = (p1.dx - p0.dx).abs(), h = (p1.dy - p0.dy).abs();
    if (info == 0 || bits == 0 || infoSize < 40 || bitsSize == 0) {
      // Only filling the space.
      final how = u(at + 40);
      final c = switch (how) { 0xF00021 => now.brush, 0x42 => 0, 0xFF0062 => 0xFFFFFF, _ => null };
      if (type(at) == 76 && c != null) {
        marks++;
        out.write('<path d="${round(a, a + by, Offset.zero)}" fill="${hex(c)}"${_clipped()}/>');
      }
      return;
    }
    final bmi = Uint8List.sublistView(bytes, at + info, at + info + infoSize);
    final px = Uint8List.sublistView(bytes, at + bits, at + bits + bitsSize);
    final made = _png(bmi, px, blend) ?? _bmp(bmi, px);
    marks++;
    out.write('<image x="${n(x)}" y="${n(y)}" width="${n(w)}" height="${n(h)}" '
        'preserveAspectRatio="none" href="data:image/${made.$1};base64,${base64Encode(made.$2)}"${_clipped()}/>');
  }

  int type(int at) => u(at);

  static (String, Uint8List) _bmp(Uint8List info, Uint8List bits) {
    final h = ByteData(14)
      ..setUint16(0, 0x4D42, Endian.little)
      ..setUint32(2, 14 + info.length + bits.length, Endian.little)
      ..setUint32(10, 14 + info.length, Endian.little);
    return ('bmp', Uint8List.fromList([...h.buffer.asUint8List(), ...info, ...bits]));
  }

  /// Whole colours as a PNG, which keeps what can be seen through.
  static (String, Uint8List)? _png(Uint8List info, Uint8List bits, bool blend) {
    final d = ByteData.sublistView(info);
    final w = d.getInt32(4, Endian.little), tall = d.getInt32(8, Endian.little);
    final h = tall.abs(), deep = d.getUint16(14, Endian.little);
    if (deep != 24 && deep != 32 || d.getUint32(16, Endian.little) != 0) return null;
    if (w <= 0 || h == 0 || w > 20000 || h > 20000 || w * h > 40000000) {
      throw const FormatException('too big');
    }
    final each = deep ~/ 8, row = (w * each + 3) & ~3;
    if (row * h > bits.length) return null;
    // Without anything in it, how solid it is was never written.
    var solid = !blend;
    if (blend) {
      solid = true;
      for (var k = 3; k < row * h && each == 4; k += 4) {
        if (bits[k] != 0) {
          solid = false;
          break;
        }
      }
    }
    final raw = Uint8List((w * 4 + 1) * h);
    var o = 0;
    for (var y = 0; y < h; y++) {
      o++;
      var s = (tall > 0 ? h - 1 - y : y) * row;
      for (var x = 0; x < w; x++, s += each) {
        final a = solid || each == 3 ? 255 : bits[s + 3];
        int c(int v) => a == 0 ? 0 : math.min(255, v * 255 ~/ a);
        raw[o++] = c(bits[s + 2]);
        raw[o++] = c(bits[s + 1]);
        raw[o++] = c(bits[s]);
        raw[o++] = a;
      }
    }
    final out = BytesBuilder()
      ..add(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
    void piece(String name, List<int> data) {
      final all = [...latin1.encode(name), ...data];
      out
        ..add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List())
        ..add(all)
        ..add((ByteData(4)..setUint32(0, pngSum(all))).buffer.asUint8List());
    }

    piece('IHDR', [
      ...(ByteData(8)..setUint32(0, w)..setUint32(4, h)).buffer.asUint8List(),
      8, 6, 0, 0, 0 //
    ]);
    piece('IDAT', ZLibCodec().encode(raw));
    piece('IEND', const []);
    return ('png', out.takeBytes());
  }

  void words(int at) {
    final count = u(at + 44), from = u(at + 48);
    if (count == 0 || from == 0 || count > 10000) return;
    final said = String.fromCharCodes([
      for (var k = 0; k < count; k++) data.getUint16(at + from + k * 2, Endian.little)
    ]).replaceAll(RegExp(r'[\x00-\x1f]'), '');
    if (said.trim().isEmpty) return;
    final f = now.font, high = f.height * now.scale;
    var p = now(this.p(at + 36));
    // Where it is written from: the top of it, unless it says.
    if (now.align & 24 == 0) p = p.translate(0, high * .8);
    if (now.align & 24 == 8) p = p.translate(0, -high * .2);
    final anchor = switch (now.align & 6) { 6 => 'middle', 2 => 'end', _ => 'start' };
    marks++;
    out.write('<text x="${n(p.dx)}" y="${n(p.dy)}" font-family="Inter" font-size="${n(high * .85)}" '
        'fill="${hex(now.words)}" text-anchor="$anchor"'
        '${f.bold ? ' font-weight="bold"' : ''}${f.italic ? ' font-style="italic"' : ''}'
        '${f.turn == 0 ? '' : ' transform="rotate(${n(-f.turn)} ${n(p.dx)} ${n(p.dy)})"'}${_clipped()}>'
        '${const HtmlEscape(HtmlEscapeMode.element).convert(said)}</text>');
  }
}

/// The sum a piece of a PNG ends with.
int pngSum(List<int> data) {
  var c = 0xffffffff;
  for (final b in data) {
    c ^= b;
    for (var i = 0; i < 8; i++) {
      c = c.isOdd ? 0xedb88320 ^ (c >> 1) : c >> 1;
    }
  }
  return c ^ 0xffffffff;
}
