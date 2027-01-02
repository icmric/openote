/// What each kind of diagram is made of: the shapes that can be chosen for one
/// of its parts, and the symbols that are not simply a box.
///
/// A part is written on the shape in full (`path`, `fill`...) as well as by
/// name (`symbol`), so whatever only draws shapes draws it, and one from a
/// newer version still looks as it should. (Data Model Spec §4.3.)
library;

import 'dart:math' as math;
import 'dart:ui';

import 'diagram_kinds.dart';
import 'flow_look.dart';
import 'flowchart.dart';
import 'models.dart';

/// One thing a diagram can have in it. The names are stored: never change one
/// once released.
enum FlowPart {
  // ── A flowchart's ──
  start(FlowShape.start),
  step(FlowShape.step),
  decision(FlowShape.decision),
  io(FlowShape.io),
  document(FlowShape.document),
  data(FlowShape.data),
  sub(FlowShape.sub),
  jump(FlowShape.jump),
  ellipse(FlowShape.ellipse),
  entity(FlowShape.entity),
  words(FlowShape.words),
  frame(FlowShape.frame),

  // ── A circuit's: a line with something in the middle of it ──
  cell.wired(),
  battery.wired(),
  acSource.wired(),
  switchOpen.wired(),
  switchClosed.wired(),
  resistor.wired(),
  resistorZigzag.wired(),
  variableResistor.wired(),
  thermistor.wired(),
  ldr.wired(),
  lamp.wired(),
  diode.wired(),
  led.wired(),
  capacitor.wired(),
  inductor.wired(),
  fuse.wired(),
  motor.wired(),
  ammeter.wired(),
  voltmeter.wired(),
  ground.wired(),
  junction.symbol(Size(10, 10), FlowShape.ellipse),

  // ── Logic gates ──
  and.symbol(_gate, FlowShape.step, 'ink'),
  or.symbol(_gate, FlowShape.step, 'fern'),
  not.symbol(_gate, FlowShape.step, 'coral'),
  nand.symbol(_gate, FlowShape.step, 'sky'),
  nor.symbol(_gate, FlowShape.step, 'brass'),
  xor.symbol(_gate, FlowShape.step, 'orchid'),
  xnor.symbol(_gate, FlowShape.step, 'rose'),
  // What goes in to them, a switch, and what comes out, a lamp.
  gateIn.symbol(_signal, FlowShape.step),
  gateOut.symbol(_signal, FlowShape.step),

  // ── What light goes through, or comes back from ──
  convexLens.symbol(Size(32, 220), FlowShape.step, 'sky'),
  concaveLens.symbol(Size(32, 220), FlowShape.step, 'sky'),
  concaveMirror.symbol(Size(32, 220), FlowShape.step, 'sky'),
  convexMirror.symbol(Size(32, 220), FlowShape.step, 'sky'),
  planeMirror.symbol(Size(32, 220), FlowShape.step, 'sky'),

  // ── A pedigree's ──
  male.symbol(_person, FlowShape.step, 'ink'),
  maleCarrier.symbol(_person, FlowShape.step, 'ink'),
  maleHas.symbol(_person, FlowShape.step, 'ink'),
  female.symbol(_person, FlowShape.ellipse, 'ink'),
  femaleCarrier.symbol(_person, FlowShape.step, 'ink'),
  femaleHas.symbol(_person, FlowShape.ellipse, 'ink'),

  // ── A number line's ends ──
  pointIn.symbol(Size(24, 24), FlowShape.ellipse),
  pointOut.symbol(Size(24, 24), FlowShape.ellipse),
  pointOn.symbol(Size(24, 24), FlowShape.step),

  // ── A repository's ──
  commit.symbol(Size(24, 24), FlowShape.ellipse, 'ink'),
  merge.symbol(Size(24, 24), FlowShape.ellipse, 'ink'),

  // ── Where a state diagram begins and ends ──
  stateStart.symbol(Size(24, 24), FlowShape.jump, 'ink'),
  stateEnd.symbol(Size(24, 24), FlowShape.jump, 'ink'),

  // ── On a network: a picture with its name under it ──
  person.symbol(_thing, FlowShape.step, 'sky'),
  computer.symbol(_thing, FlowShape.step, 'sky'),
  laptop.symbol(_thing, FlowShape.step, 'sky'),
  phone.symbol(_thing, FlowShape.step, 'sky'),
  printer.symbol(_thing, FlowShape.step, 'sky'),
  server.symbol(_thing, FlowShape.step, 'orchid'),
  router.symbol(_thing, FlowShape.step, 'fern'),
  networkSwitch.symbol(_thing, FlowShape.step, 'fern'),
  firewall.symbol(_thing, FlowShape.step, 'coral'),
  cloud.symbol(_thing, FlowShape.step, 'ink');

  const FlowPart(this.kind)
      : _size = null,
        _color = null,
        wired = false;
  const FlowPart.symbol(Size this._size, this.kind, [String this._color = ''])
      : wired = false;
  const FlowPart.wired()
      : _size = const Size(100, 60),
        _color = '',
        kind = FlowShape.step,
        wired = true;

  final FlowShape kind;
  final Size? _size;
  final String? _color;

  /// In a line, with a wire at each end: it can be [turned].
  final bool wired;

  bool get isSymbol => _size != null;

  /// What it is given when it is new.
  String get color => _color ?? kind.color;

  /// How big a new one is, [turn] quarters round.
  Size sizeAt([int turn = 0]) =>
      wired && turn.isOdd ? const Size(100, 84) : _size ?? kind.size;

  static FlowPart ofShape(FlowShape s) =>
      values.firstWhere((p) => !p.isSymbol && p.kind == s);

  /// What [b] is. Null for a drawing of its own that is none of these.
  static FlowPart? of(Block b) {
    final named = values.asNameMap()[b.content['symbol']];
    if (named != null && named.isSymbol) return named;
    if (b.content['path'] != null) return null;
    return ofShape(FlowShape.ofBlock(b));
  }

  /// Whether it is a logic gate.
  bool get isGate => switch (this) {
        and || or || not || nand || nor || xor || xnor => true,
        _ => false,
      };

  /// Whether a line's [end] on it is on its way out, and not on one of its ways
  /// in. [first] is the end the line was drawn from, for one that does not say.
  /// A switch has only a way out, and a lamp only a way in. Null for anything
  /// that has no ways in and out of its own.
  bool? isWayOut(FlowEnd end, {required bool first}) {
    if (this == gateIn || this == gateOut) return this == gateIn;
    if (!isGate) return null;
    if (end.on case final on?) return on.dx > .6;
    return switch (end.side) {
      FlowSide.right => true,
      FlowSide.left => false,
      _ => first,
    };
  }

  /// How many quarters round [b] is.
  static int turnOf(Block b) =>
      b.content['quarter'] is int ? (b.content['quarter'] as int) % 4 : 0;

  /// Where a line can be joined to it, across and down its box: a gate's ways
  /// in, then its way out. Null for the middle of each side.
  List<Offset>? ports([int turn = 0]) {
    if (wired) {
      final ends = turn.isEven
          ? const [Offset(0, .72), Offset(1, .72)]
          : const [Offset(.2, 0), Offset(.2, 1)];
      final order = turn < 2 ? ends : ends.reversed.toList();
      return this == ground ? [order.first] : order;
    }
    return switch (this) {
      and || or || nand || nor || xor || xnor => const [
          Offset(0, .28), Offset(0, .72), Offset(1, .5), //
        ],
      not => const [Offset(0, .5), Offset(1, .5)],
      gateIn => const [Offset(1, .5)],
      gateOut => const [Offset(0, .5)],
      junction => const [Offset(.5, .5)],
      _ => null,
    };
  }

  /// What is written on a shape for it to be this one, in [color].
  Map<String, dynamic> look(String color, [int turn = 0]) {
    if (!isSymbol) return const {};
    final path = pathAt(turn);
    return {
      'symbol': name,
      if (turn != 0) 'quarter': turn,
      if (path != null) 'path': path,
      ...filling(color),
      ...switch (this) {
        // Its name is over it, or beside it where it is on its end.
        _ when wired => turn.isEven
            ? const {'valign': 'top', 'pad': [2, 0]}
            : const {'align': 'left', 'pad': [46, 0]},
        male || maleHas => const {'radius': 0},
        pointOut => const {'lineWidth': 2.4},
        gateIn => const {'radius': 7, 'pad': [2, 0]},
        gateOut => const {'radius': 15, 'pad': [2, 0]},
        _ when _size == _thing => const {'valign': 'bottom', 'pad': [2, 2]},
        _ => const {},
      },
    };
  }

  /// Where light meets it [t] of the way down, across its box: a curved mirror's
  /// front, and the middle of anything else.
  double surfaceAt(double t) => switch (this) {
        concaveMirror => .5 - .25 * (2 * t - 1) * (2 * t - 1),
        convexMirror => .5 + .25 * (2 * t - 1) * (2 * t - 1),
        _ => .5,
      };

  /// How it is filled when it is [color].
  Map<String, dynamic> filling(String color) => switch (this) {
        _ when wired => const {'fill': 'none'},
        planeMirror || concaveMirror || convexMirror => const {
            'fill': 'none', 'lineWidth': 2, //
          },
        convexLens || concaveLens => {'fill': color, 'fillAlpha': .2},
        male || female || pointOut || merge || gateIn || gateOut => const {
            'fill': 'page', //
          },
        maleCarrier || femaleCarrier || maleHas || femaleHas || pointIn || pointOn => {
            'fill': color.isEmpty ? 'text' : color,
          },
        junction || commit || stateStart => {
            'fill': color.isEmpty ? 'text' : color,
            'lineWidth': 0,
          },
        stateEnd => {'fill': 'page', 'bandFill': color.isEmpty ? 'text' : color},
        _ => {if (color.isNotEmpty) 'fill': color, 'fillAlpha': .14},
      };

  /// Its outline, in hundredths of its box. Null for its [kind]'s own.
  List<List<double>>? pathAt([int turn = 0]) {
    final size = sizeAt(turn);
    final at = _drawn[(this, turn)] ??= _draw(turn, size);
    return at;
  }

  /// It drawn small: the part of it that tells it from the others. Null for
  /// its [kind]'s own.
  Path? get icon => this == gateIn || this == gateOut
      ? (Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(this == gateIn ? 0 : 14, 0, 30, 30),
            Radius.circular(this == gateIn ? 7 : 15)))
        ..addPolygon(
            this == gateIn
                ? const [Offset(30, 15), Offset(44, 15)]
                : const [Offset(0, 15), Offset(14, 15)],
            false))
      : wired
      ? _wiredBody().$2
      : _body(kOptics.contains(this) ? const Size(32, 74) : sizeAt());

  List<List<double>>? _draw(int turn, Size size) {
    if (!wired) {
      final p = _body(size);
      return p == null ? null : flowPathIn(p, Offset.zero & size);
    }
    final along = turn.isEven ? size.width : size.height, half = along / 2;
    final (reach, body) = _wiredBody();
    final p = Path()..addPath(body, Offset.zero);
    if (this == ground) {
      p
        ..moveTo(-half, 0)
        ..lineTo(0, 0);
    } else if (reach < half) {
      p
        ..moveTo(-half, 0)
        ..lineTo(-reach, 0)
        ..moveTo(reach, 0)
        ..lineTo(half, 0);
    }
    // Turned about its own middle, and put where its wire goes.
    final to = turn.isEven
        ? Offset(half, size.height * .72)
        : Offset(size.width * .2, half);
    final c = const [1.0, 0.0, -1.0, 0.0][turn], s = const [0.0, 1.0, 0.0, -1.0][turn];
    // A letter is read the same way up whichever way its wire goes.
    final said = const {motor, ammeter, voltmeter}.contains(this);
    return [
      for (final r in flowRuns(p))
        flowRunIn([
          for (final o in r)
            to +
                (said && r.every((o) => o.distance < reach - 1)
                    ? o
                    : Offset(o.dx * c - o.dy * s, o.dx * s + o.dy * c)),
        ], Offset.zero & size),
    ];
  }

  /// What is in the middle of its wire, about (0, 0), and how far to each side
  /// of that the wire stops.
  (double, Path) _wiredBody() {
    final p = Path();
    void line(List<double> v, {bool close = false}) => p.addPolygon(
        [for (var i = 0; i < v.length; i += 2) Offset(v[i], v[i + 1])], close);
    void ring(double r) =>
        p.addOval(Rect.fromCircle(center: Offset.zero, radius: r));
    void box(double w, double h) =>
        p.addRect(Rect.fromCenter(center: Offset.zero, width: w, height: h));
    // An arrow, for light and for something that can be changed.
    void arrow(double x, double y, double tx, double ty) {
      line([x, y, tx, ty]);
      final d = Offset(x - tx, y - ty) / Offset(x - tx, y - ty).distance * 6.5;
      for (final a in const [.5, -.5]) {
        final o = Offset(d.dx * math.cos(a) - d.dy * math.sin(a),
            d.dx * math.sin(a) + d.dy * math.cos(a));
        line([tx, ty, tx + o.dx, ty + o.dy]);
      }
    }

    void diodeBody() {
      line([-9, -10, -9, 10, 9, 0], close: true);
      line([9, -10, 9, 10]);
      line([-9, 0, 9, 0]);
    }

    switch (this) {
      case cell:
        line([-4, -15, -4, 15]);
        line([4, -8, 4, 8]);
        return (4, p);
      case battery:
        line([-13, -15, -13, 15]);
        line([-5, -8, -5, 8]);
        line([5, -15, 5, 15]);
        line([13, -8, 13, 8]);
        return (13, p);
      case acSource:
        ring(17);
        line([for (var i = -10; i <= 10; i++) ...[i.toDouble(), -6 * math.sin(i * math.pi / 10)]]);
        return (17, p);
      case switchOpen || switchClosed:
        for (final x in const [-17.0, 17.0]) {
          p.addOval(Rect.fromCircle(center: Offset(x, 0), radius: 2.6));
        }
        line(this == switchOpen ? [-14.8, -1.4, 14, -17] : [-14.4, 0, 14.4, 0]);
        return (19.6, p);
      case resistor:
        box(42, 16);
        return (21, p);
      case resistorZigzag:
        line([-30, 0, -25, -12, -15, 12, -5, -12, 5, 12, 15, -12, 25, 12, 30, 0]);
        return (30, p);
      case variableResistor:
        box(42, 16);
        arrow(-20, 18, 20, -18);
        return (21, p);
      case thermistor:
        box(42, 16);
        line([-28, 16, -18, 16, 18, -16]);
        return (21, p);
      case ldr:
        box(42, 16);
        arrow(-18, -27, -7, -12);
        arrow(-5, -27, 6, -12);
        return (21, p);
      case lamp:
        ring(17);
        final d = 17 * math.sqrt1_2;
        line([-d, -d, d, d]);
        line([-d, d, d, -d]);
        return (17, p);
      case diode:
        diodeBody();
        return (9, p);
      case led:
        diodeBody();
        arrow(-2, -13, 7, -25);
        arrow(8, -13, 17, -25);
        return (9, p);
      case capacitor:
        line([-4, -14, -4, 14]);
        line([4, -14, 4, 14]);
        return (4, p);
      case inductor:
        p.moveTo(-26, 0);
        for (var i = 0; i < 4; i++) {
          p.arcToPoint(Offset(-13.0 + i * 13, 0),
              radius: const Radius.circular(6.5));
        }
        return (26, p);
      case fuse:
        box(40, 14);
        line([-20, 0, 20, 0]);
        return (20, p);
      case motor:
        ring(17);
        line([-7, 8, -7, -8, 0, 2, 7, -8, 7, 8]);
        return (17, p);
      case ammeter:
        ring(17);
        line([-7, 8, 0, -8, 7, 8]);
        line([-4.4, 2, 4.4, 2]);
        return (17, p);
      case voltmeter:
        ring(17);
        line([-7, -8, 0, 8, 7, -8]);
        return (17, p);
      case ground:
        line([0, -15, 0, 15]);
        line([6, -9, 6, 9]);
        line([12, -4, 12, 4]);
        return (0, p);
      default:
        return (0, p);
    }
  }

  /// What it is drawn as in a box as big as [s]. Null for its [kind]'s own.
  Path? _body(Size s) {
    final w = s.width, h = s.height, p = Path();
    void line(List<double> v, {bool close = false}) => p.addPolygon(
        [for (var i = 0; i < v.length; i += 2) Offset(v[i], v[i + 1])], close);
    void box(double x, double y, double w, double h, [double r = 2]) =>
        p.addRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h), Radius.circular(r)));
    // There and back, so that filling it fills nothing.
    void thin(List<Offset> pts) =>
        p.addPolygon([...pts, ...pts.reversed.skip(1)], true);
    void bubble() =>
        p.addOval(Rect.fromCircle(center: Offset(w - 4.5, h / 2), radius: 4.5));
    List<Offset> bow(double x) => [
          for (var i = 0; i <= 14; i++)
            Offset(x + 34 * (i / 14) * (1 - i / 14), h * i / 14),
        ];
    void orBody(double x, double to) {
      final mid = x + (to - x) * .66;
      p
        ..moveTo(x, 0)
        ..quadraticBezierTo(mid, 0, to, h / 2)
        ..quadraticBezierTo(mid, h, x, h)
        ..quadraticBezierTo(x + 17, h / 2, x, 0)
        ..close();
      for (final y in [h * .28, h * .72]) {
        thin([Offset(0, y), Offset(6.9, y)]);
      }
    }

    // What is behind a mirror: hatching.
    void mirror(double Function(double t) x) {
      thin([for (var i = 0; i <= 24; i++) Offset(x(i / 24), h * i / 24)]);
      final n = math.max(5, (h / 14).round());
      for (var i = 1; i < n; i++) {
        final y = h * i / n;
        thin([Offset(x(i / n), y), Offset(x(i / n) + 8, y - 7)]);
      }
    }

    switch (this) {
      case and || nand:
        final to = this == nand ? w - 9 : w;
        p
          ..moveTo(0, 0)
          ..lineTo(to - h / 2, 0)
          ..arcToPoint(Offset(to - h / 2, h), radius: Radius.circular(h / 2))
          ..lineTo(0, h)
          ..close();
        if (this == nand) bubble();
      case or:
        orBody(0, w);
      case nor:
        orBody(0, w - 9);
        bubble();
      case xor:
        orBody(8, w);
        thin(bow(0));
      case xnor:
        orBody(8, w - 9);
        thin(bow(0));
        bubble();
      case not:
        line([12, 4, 50, h / 2, 12, h - 4], close: true);
        p.addOval(Rect.fromCircle(center: Offset(54.5, h / 2), radius: 4.5));
        thin([Offset(0, h / 2), Offset(12, h / 2)]);
        thin([Offset(59, h / 2), Offset(w, h / 2)]);
      case convexLens:
        p
          ..moveTo(w / 2, 0)
          ..quadraticBezierTo(w * 1.5, h / 2, w / 2, h)
          ..quadraticBezierTo(-w / 2, h / 2, w / 2, 0)
          ..close();
      case concaveLens:
        p
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..quadraticBezierTo(w * .2, h / 2, w, h)
          ..lineTo(0, h)
          ..quadraticBezierTo(w * .8, h / 2, 0, 0)
          ..close();
      case planeMirror:
        mirror((t) => w / 2);
      case concaveMirror:
        mirror((t) => surfaceAt(t) * w);
      case convexMirror:
        mirror((t) => surfaceAt(t) * w);
      // Smaller than what there is to take hold of.
      case pointIn || pointOut:
        p.addOval(Rect.fromCircle(center: Offset(w / 2, h / 2), radius: 7));
      case pointOn:
        line([w / 2 - 6, h / 2 - 9, w / 2 + 9, h / 2, w / 2 - 6, h / 2 + 9], close: true);
      case maleCarrier:
        line([0, 0, w / 2, 0, w / 2, h, 0, h], close: true);
        thin([Offset(w / 2, 0), Offset(w, 0), Offset(w, h), Offset(w / 2, h)]);
      case femaleCarrier:
        p
          ..moveTo(w / 2, h)
          ..arcToPoint(Offset(w / 2, 0), radius: Radius.circular(w / 2))
          ..close();
        thin([
          for (var i = 0; i <= 24; i++)
            Offset(w / 2, h / 2) +
                Offset.fromDirection(-math.pi / 2 + math.pi * i / 24, w / 2),
        ]);
      case person:
        p
          ..addOval(const Rect.fromLTWH(43, 2, 24, 24))
          ..addPolygon([
            const Offset(28, 60),
            for (var i = 0; i <= 12; i++)
              const Offset(55, 54) +
                  Offset.fromDirection(math.pi + i * math.pi / 12, 24),
            const Offset(82, 60),
          ], true);
      case computer:
        box(27, 4, 56, 38, 4);
        line([48, 42, 45, 54, 65, 54, 62, 42], close: true);
        thin(const [Offset(38, 56), Offset(72, 56)]);
      case laptop:
        box(32, 8, 46, 34, 4);
        line([32, 42, 78, 42, 88, 54, 22, 54], close: true);
      case phone:
        box(41, 2, 28, 54, 5);
        thin(const [Offset(51, 49), Offset(59, 49)]);
      case printer:
        box(38, 4, 34, 16, 1);
        box(26, 20, 58, 24, 4);
        box(38, 36, 34, 20, 1);
      case server:
        for (var i = 0; i < 3; i++) {
          box(30, 3.0 + i * 18, 50, 16, 3);
          p.addOval(Rect.fromCircle(center: Offset(39, 11.0 + i * 18), radius: 2));
          thin([Offset(56, 11.0 + i * 18), Offset(72, 11.0 + i * 18)]);
        }
      case router:
        box(26, 32, 58, 22, 5);
        thin(const [Offset(38, 32), Offset(32, 8)]);
        thin(const [Offset(72, 32), Offset(78, 8)]);
        for (final x in const [38.0, 47.0]) {
          p.addOval(Rect.fromCircle(center: Offset(x, 43), radius: 2));
        }
      case networkSwitch:
        box(22, 12, 66, 38, 4);
        for (final (y, d) in const [(24.0, 1.0), (38.0, -1.0)]) {
          thin([Offset(55 - d * 20, y), Offset(55 + d * 20, y)]);
          thin([
            Offset(55 + d * 13, y - 5), Offset(55 + d * 20, y), //
            Offset(55 + d * 13, y + 5),
          ]);
        }
      case firewall:
        box(28, 4, 54, 50);
        for (var i = 1; i < 4; i++) {
          thin([Offset(28, 4 + i * 12.5), Offset(82, 4 + i * 12.5)]);
        }
        for (var i = 0; i < 4; i++) {
          for (final x in i.isEven ? const [55.0] : const [42.0, 68.0]) {
            thin([Offset(x, 4 + i * 12.5), Offset(x, 16.5 + i * 12.5)]);
          }
        }
      case cloud:
        p
          ..moveTo(34, 54)
          ..arcToPoint(const Offset(32, 29), radius: const Radius.circular(12.6))
          ..arcToPoint(const Offset(49, 15), radius: const Radius.circular(14))
          ..arcToPoint(const Offset(74, 24), radius: const Radius.circular(15))
          ..arcToPoint(const Offset(78, 54), radius: const Radius.circular(15.2))
          ..close();
      default:
        return null;
    }
    return p;
  }
}

const _gate = Size(70, 50);
const _signal = Size(30, 30);
const _person = Size(46, 46);
const _thing = Size(110, 84);

final _drawn = <(FlowPart, int), List<List<double>>?>{};

/// [path] as runs of points, each ending where it began if it is closed.
List<List<Offset>> flowRuns(Path path) => [
      for (final v in flowPathIn(path, const Rect.fromLTWH(0, 0, 100, 100)))
        [for (var i = 0; i + 1 < v.length; i += 2) Offset(v[i], v[i + 1])],
    ];

const _flowParts = [
  FlowPart.start, FlowPart.step, FlowPart.decision, FlowPart.io, //
  FlowPart.document, FlowPart.data, FlowPart.sub, FlowPart.jump,
  FlowPart.ellipse, FlowPart.entity, FlowPart.words, FlowPart.frame,
];
const _boxes = [
  FlowPart.step, FlowPart.start, FlowPart.ellipse, FlowPart.jump, //
  FlowPart.decision, FlowPart.words, FlowPart.frame,
];
const _circuit = [
  FlowPart.cell, FlowPart.battery, FlowPart.acSource, //
  FlowPart.switchOpen, FlowPart.switchClosed, FlowPart.fuse,
  FlowPart.resistor, FlowPart.resistorZigzag, FlowPart.variableResistor,
  FlowPart.thermistor, FlowPart.ldr, FlowPart.lamp,
  FlowPart.diode, FlowPart.led, FlowPart.capacitor,
  FlowPart.inductor, FlowPart.motor, FlowPart.ground,
  FlowPart.ammeter, FlowPart.voltmeter, FlowPart.junction,
];
const _gates = [
  FlowPart.and, FlowPart.or, FlowPart.not, FlowPart.nand, //
  FlowPart.nor, FlowPart.xor, FlowPart.xnor, FlowPart.gateIn, FlowPart.gateOut,
];
const kOptics = [
  FlowPart.convexLens, FlowPart.concaveLens, FlowPart.concaveMirror, //
  FlowPart.convexMirror, FlowPart.planeMirror,
];
const _people = [
  FlowPart.male, FlowPart.maleCarrier, FlowPart.maleHas, //
  FlowPart.female, FlowPart.femaleCarrier, FlowPart.femaleHas,
];
const _network = [
  FlowPart.computer, FlowPart.laptop, FlowPart.phone, FlowPart.printer, //
  FlowPart.server, FlowPart.data, FlowPart.router, FlowPart.networkSwitch,
  FlowPart.firewall, FlowPart.cloud, FlowPart.person, FlowPart.step,
  FlowPart.words, FlowPart.frame,
];

/// Where a line ends on [b], one of [isGateLetter] that is [w] wide: at the edge
/// of a switch or a lamp. In one that is only words, near them.
Offset gateLetterEnd(Block b, {required bool left, double? w}) {
  final in_ = FlowPart.of(b) == FlowPart.words ? 9.6 / (w ?? b.w) : 0.0;
  return Offset(left ? in_ : 1 - in_, .5);
}

/// Whether [b] is what goes in or comes out of a diagram of logic gates: a
/// switch, a lamp or, as they were first drawn, a letter by itself.
bool isGateLetter(Block b) =>
    b.type == BlockType.shape &&
    diagramKindOf(b) == DiagramKind.logicGates &&
    const {FlowPart.words, FlowPart.gateIn, FlowPart.gateOut}.contains(FlowPart.of(b));

/// Whether what a line carries goes the way it was drawn, from [a] to [b],
/// which are the parts its ends are on. Null where it joins two ways out, or
/// two ways in.
bool? wireGoesOn(FlowPart? a, FlowEnd from, FlowPart? b, FlowEnd to) {
  final oa = a?.isWayOut(from, first: true), ob = b?.isWayOut(to, first: false);
  if (oa != null && oa == ob) return null;
  return oa ?? !(ob ?? false);
}

/// What can be on a number line.
const kLinePoints = [FlowPart.pointIn, FlowPart.pointOut, FlowPart.pointOn];

/// The kind of diagram [b] is part of. Null for a flowchart, or for one that
/// came from somewhere else.
DiagramKind? diagramKindOf(Block b) => DiagramKind.of(b.content['diagram']);

/// What can be chosen for [b]: the parts of the kind of diagram it is in.
/// Empty where it is not one of several things it could be, such as the line
/// of a timeline.
List<FlowPart> partsFor(Block b) {
  // The line and its numbers are not points on it.
  if (b.content['line'] case final String r when r != 'point') return const [];
  // Nor is what light goes through anything but that.
  if (b.content['ray'] case final String r when r != 'optic') return const [];
  final part = FlowPart.of(b), kind = diagramKindOf(b);
  if (kind == null) {
    return b.content['layout'] == null || part != null ? _flowParts : const [];
  }
  final all = switch (kind) {
    DiagramKind.flowchart || DiagramKind.process => _flowParts,
    DiagramKind.circuit => _circuit,
    DiagramKind.logicGates => _gates,
    DiagramKind.rays => kOptics,
    DiagramKind.pedigree => _people,
    DiagramKind.network => _network,
    DiagramKind.system => const [
        FlowPart.step, FlowPart.person, FlowPart.data, FlowPart.ellipse, //
        FlowPart.phone, FlowPart.computer, FlowPart.cloud, FlowPart.server,
        FlowPart.words, FlowPart.frame,
      ],
    DiagramKind.numberLine => kLinePoints,
    DiagramKind.git => const [
        FlowPart.commit, FlowPart.merge, FlowPart.start, FlowPart.words, //
      ],
    DiagramKind.state => const [
        FlowPart.start, FlowPart.stateStart, FlowPart.stateEnd, //
        FlowPart.decision, FlowPart.words, FlowPart.frame,
      ],
    DiagramKind.database || DiagramKind.classes => const [
        FlowPart.entity, FlowPart.document, FlowPart.words, FlowPart.frame, //
      ],
    DiagramKind.decisionTree => const [
        FlowPart.decision, FlowPart.step, FlowPart.start, FlowPart.jump, //
        FlowPart.ellipse, FlowPart.words,
      ],
    DiagramKind.sequence => const [
        FlowPart.step, FlowPart.start, FlowPart.ellipse, FlowPart.data, //
      ],
    DiagramKind.forces => const [
        FlowPart.step, FlowPart.jump, FlowPart.ellipse, FlowPart.start, //
      ],
    DiagramKind.venn ||
    DiagramKind.quadrant ||
    DiagramKind.swot ||
    DiagramKind.punnett ||
    DiagramKind.energyLevels =>
      const <FlowPart>[],
    _ => _boxes,
  };
  // The line, the scale, a letter: not one of what can be chosen between.
  return all.contains(part) || isGateLetter(b) ? all : const [];
}

/// The places on [b], in page units, that an arrow can be joined at, and the
/// end of one that is.
List<({Offset at, FlowEnd end})> flowDocks(Block b, Rect r) {
  final ports = FlowPart.of(b)?.ports(FlowPart.turnOf(b));
  if (ports != null) {
    return [
      for (final p in ports)
        () {
          final at = r.topLeft + Offset(p.dx * r.width, p.dy * r.height);
          return (at: at, end: FlowEnd(id: b.id, at: at, on: p));
        }(),
    ];
  }
  if (isDrawnOnly(b)) return const [];
  final kind = FlowShape.ofBlock(b);
  return [
    for (final s in FlowSide.values)
      () {
        final at = flowAnchor(kind, r, s);
        return (at: at, end: FlowEnd(id: b.id, side: s, at: at));
      }(),
  ];
}

/// Whether [b] is a drawing with no part in what is joined to what.
bool isDrawnOnly(Block b) => FlowPart.of(b) == null && b.content['layout'] == null;
