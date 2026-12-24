/// The outlines of draw.io's own shapes that Openote has none like, worked out
/// from their names and settings as draw.io does, so that they look the same.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// The shape [name] in a box as big as [s], with [style]'s settings: its
/// outline, and after it any lines inside. Null for one not known here.
Path? drawioOutline(String name, Size s, Map<String, String> style) {
  final w = s.width, h = s.height;
  double set(String k, double usual) =>
      double.tryParse(style[k] ?? '')?.clamp(0, 10000).toDouble() ?? usual;
  // A size is a part of the shape, or a length once `fixedSize` says so.
  double size(double part, double fixed, double of, {bool isFixed = false}) {
    final given = double.tryParse(style['size'] ?? '');
    if (isFixed || style['fixedSize'] == '1') {
      return math.min(of, given ?? fixed);
    }
    return of * (given ?? part).clamp(0, 1);
  }

  final p = Path();
  void run(List<Offset> pts, {bool close = true}) => p.addPolygon(pts, close);
  switch (name) {
    case 'hexagon':
      final k = math.min(size(.25, 20, w), w / 2);
      run([Offset(k, 0), Offset(w - k, 0), Offset(w, h / 2), Offset(w - k, h),
        Offset(k, h), Offset(0, h / 2)]);
    case 'trapezoid':
      final k = math.min(size(.2, 20, w), w / 2);
      run([Offset(0, h), Offset(k, 0), Offset(w - k, 0), Offset(w, h)]);
    case 'parallelogram':
      final k = size(.2, 20, w);
      run([Offset(0, h), Offset(k, 0), Offset(w, 0), Offset(w - k, h)]);
    case 'triangle' || 'mxgraph.basic.acute_triangle':
      run([Offset.zero, Offset(w, h / 2), Offset(0, h)]);
    case 'step':
      final k = size(.2, 20, w);
      run([Offset.zero, Offset(w - k, 0), Offset(w, h / 2), Offset(w - k, h),
        Offset(0, h), Offset(k, h / 2)]);
    case 'note' || 'note2':
      final k = math.min(set('size', 30), math.min(w, h));
      run([Offset.zero, Offset(w - k, 0), Offset(w, k), Offset(w, h), Offset(0, h)]);
      run([Offset(w - k, 0), Offset(w - k, k), Offset(w, k)], close: false);
    case 'card':
      final k = math.min(set('size', 30), math.min(w, h));
      run([Offset(k, 0), Offset(w, 0), Offset(w, h), Offset(0, h), Offset(0, k)]);
    case 'folder' || 'umlframe':
      final frame = name == 'umlframe';
      final tw = math.min(w, set(frame ? 'width' : 'tabWidth', 60));
      final th = math.min(h, set(frame ? 'height' : 'tabHeight', frame ? 30 : 20));
      if (frame) {
        run([Offset.zero, Offset(w, 0), Offset(w, h), Offset(0, h)]);
        run([Offset(0, th), Offset(tw - 10, th), Offset(tw, th - 10), Offset(tw, 0)],
            close: false);
      } else if (style['tabPosition'] == 'left') {
        run([Offset.zero, Offset(tw, 0), Offset(tw, th), Offset(w, th), Offset(w, h),
          Offset(0, h)]);
        run([Offset(0, th), Offset(tw, th)], close: false);
      } else {
        run([Offset(w - tw, 0), Offset(w, 0), Offset(w, h), Offset(0, h),
          Offset(0, th), Offset(w - tw, th)]);
        run([Offset(w - tw, th), Offset(w, th)], close: false);
      }
    case 'cube':
      final k = math.min(set('size', 20), math.min(w, h));
      run([Offset.zero, Offset(w - k, 0), Offset(w, k), Offset(w, h), Offset(k, h),
        Offset(0, h - k)]);
      run([Offset(k, h), Offset(k, k), Offset.zero], close: false);
      run([Offset(k, k), Offset(w, k)], close: false);
    case 'tape':
      final k = size(.4, 20, h) / 2, y = 1.4 * k;
      p
        ..moveTo(0, k)
        ..quadraticBezierTo(w / 4, k + y, w / 2, k)
        ..quadraticBezierTo(w * .75, k - y, w, k)
        ..lineTo(w, h - k)
        ..quadraticBezierTo(w * .75, h - k - y, w / 2, h - k)
        ..quadraticBezierTo(w / 4, h - k + y, 0, h - k)
        ..close();
    case 'document':
      final k = size(.3, 20, h);
      p
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h - k / 2)
        ..quadraticBezierTo(w * .75, h - k * 1.4, w / 2, h - k / 2)
        ..quadraticBezierTo(w / 4, h + k * .4, 0, h - k / 2)
        ..close();
    case 'cylinder' || 'cylinder2' || 'cylinder3':
      final e = math.min(h / 2,
          name == 'cylinder' ? math.min(40.0, h / 5) : set('size', 15));
      final lid = style['lid'] != '0';
      p
        ..moveTo(0, e)
        ..arcToPoint(Offset(w, e), radius: Radius.elliptical(w / 2, e))
        ..lineTo(w, h - e)
        ..arcToPoint(Offset(0, h - e), radius: Radius.elliptical(w / 2, e))
        ..close();
      if (lid) {
        p
          ..moveTo(w, e)
          ..arcToPoint(Offset(0, e), radius: Radius.elliptical(w / 2, e));
      }
    case 'datastore':
      final e = math.min(h / 2, (h / 8).roundToDouble());
      p
        ..moveTo(0, e)
        ..arcToPoint(Offset(w, e), radius: Radius.elliptical(w / 2, e))
        ..lineTo(w, h - e)
        ..arcToPoint(Offset(0, h - e), radius: Radius.elliptical(w / 2, e))
        ..close();
      for (final y in [e, e * 1.5, e * 2]) {
        p
          ..moveTo(w, y)
          ..arcToPoint(Offset(0, y), radius: Radius.elliptical(w / 2, e));
      }
    case 'cloud':
      p
        ..moveTo(.25 * w, .25 * h)
        ..cubicTo(.05 * w, .25 * h, 0, .5 * h, .16 * w, .55 * h)
        ..cubicTo(0, .66 * h, .18 * w, .9 * h, .31 * w, .8 * h)
        ..cubicTo(.4 * w, h, .7 * w, h, .8 * w, .8 * h)
        ..cubicTo(w, .8 * h, w, .6 * h, .875 * w, .5 * h)
        ..cubicTo(w, .3 * h, .8 * w, .1 * h, .625 * w, .2 * h)
        ..cubicTo(.5 * w, .05 * h, .3 * w, .05 * h, .25 * w, .25 * h)
        ..close();
    case 'umlactor':
      final r = Rect.fromLTWH(w / 4, 0, w / 2, h / 4);
      p.addOval(r);
      run([Offset(w / 2, h / 4), Offset(w / 2, h * 2 / 3)], close: false);
      run([Offset(0, h / 3), Offset(w, h / 3)], close: false);
      run([Offset(0, h), Offset(w / 2, h * 2 / 3), Offset(w, h)], close: false);
    case 'actor':
      final third = w * 2 / 6;
      p
        ..moveTo(0, h)
        ..cubicTo(0, 3 * h / 5, 0, 2 * h / 5, w / 2, 2 * h / 5)
        ..cubicTo(w / 2 - third, 2 * h / 5, w / 2 - third, 0, w / 2, 0)
        ..cubicTo(w / 2 + third, 0, w / 2 + third, 2 * h / 5, w / 2, 2 * h / 5)
        ..cubicTo(w, 2 * h / 5, w, 3 * h / 5, w, h)
        ..close();
    case 'process' || 'process2':
      final k = size(.1, 20, w);
      run([Offset.zero, Offset(w, 0), Offset(w, h), Offset(0, h)]);
      run([Offset(k, 0), Offset(k, h)], close: false);
      run([Offset(w - k, 0), Offset(w - k, h)], close: false);
    case 'internalstorage':
      final dx = set('dx', 20), dy = set('dy', 20);
      run([Offset.zero, Offset(w, 0), Offset(w, h), Offset(0, h)]);
      run([Offset(0, dy), Offset(w, dy)], close: false);
      run([Offset(dx, 0), Offset(dx, h)], close: false);
    case 'manualinput':
      final k = math.min(h, set('size', 30));
      run([Offset(0, h), Offset(0, k), Offset(w, 0), Offset(w, h)]);
    case 'offpageconnector':
      final k = size(.375, 20, h);
      run([Offset.zero, Offset(w, 0), Offset(w, h - k), Offset(w / 2, h),
        Offset(0, h - k)]);
    case 'delay':
      final k = math.min(w, h / 2);
      p
        ..moveTo(0, 0)
        ..lineTo(w - k, 0)
        ..quadraticBezierTo(w, 0, w, h / 2)
        ..quadraticBezierTo(w, h, w - k, h)
        ..lineTo(0, h)
        ..close();
    case 'display':
      final k = size(.25, 20, w);
      p
        ..moveTo(0, h / 2)
        ..lineTo(k, 0)
        ..lineTo(w - math.min(w, h / 2), 0)
        ..quadraticBezierTo(w, 0, w, h / 2)
        ..quadraticBezierTo(w, h, w - math.min(w, h / 2), h)
        ..lineTo(k, h)
        ..close();
    case 'datastorage':
      final k = size(.1, 20, w);
      p
        ..moveTo(k, 0)
        ..lineTo(w, 0)
        ..quadraticBezierTo(w - k * 2, h / 2, w, h)
        ..lineTo(k, h)
        ..quadraticBezierTo(k - k * 2, h / 2, k, 0)
        ..close();
    case 'looplimit':
      final k = math.min(w / 2, math.min(h, set('size', 20)));
      run([Offset(k, 0), Offset(w - k, 0), Offset(w, k * .8), Offset(w, h),
        Offset(0, h), Offset(0, k * .8)]);
    case 'callout':
      final k = math.min(h, set('size', 30)), base = set('base', 20);
      final at = w * set('position', .5).clamp(0.0, 1.0);
      final tip = w * set('position2', .5).clamp(0.0, 1.0);
      run([Offset.zero, Offset(w, 0), Offset(w, h - k),
        Offset(math.min(w, at + base), h - k), Offset(tip, h),
        Offset(math.max(0, at), h - k), Offset(0, h - k)]);
    case 'corner':
      final dx = math.min(w, set('dx', 20)), dy = math.min(h, set('dy', 20));
      run([Offset.zero, Offset(w, 0), Offset(w, dy), Offset(dx, dy), Offset(dx, h),
        Offset(0, h)]);
    case 'tee':
      final dx = math.min(w, set('dx', 20)), dy = math.min(h, set('dy', 20));
      run([Offset.zero, Offset(w, 0), Offset(w, dy), Offset((w + dx) / 2, dy),
        Offset((w + dx) / 2, h), Offset((w - dx) / 2, h), Offset((w - dx) / 2, dy),
        Offset(0, dy)]);
    case 'singlearrow' || 'doublearrow':
      final aw = h * set('arrowWidth', .3).clamp(0.0, 1.0);
      final as = w * set('arrowSize', .2).clamp(0.0, 1.0);
      final t = (h - aw) / 2, b = t + aw;
      run(name == 'singlearrow'
          ? [Offset(0, t), Offset(w - as, t), Offset(w - as, 0), Offset(w, h / 2),
              Offset(w - as, h), Offset(w - as, b), Offset(0, b)]
          : [Offset(0, h / 2), Offset(as, 0), Offset(as, t), Offset(w - as, t),
              Offset(w - as, 0), Offset(w, h / 2), Offset(w - as, h),
              Offset(w - as, b), Offset(as, b), Offset(as, h)]);
    case 'or' || 'xor':
      final x = name == 'xor' ? w / 2 : 0.0;
      p
        ..moveTo(0, 0)
        ..quadraticBezierTo(w, 0, w, h / 2)
        ..quadraticBezierTo(w, h, 0, h);
      if (x > 0) p.quadraticBezierTo(x, h / 2, 0, 0);
      p.close();
    case 'doubleellipse' || 'endstate':
      final m = math.min(set('margin', 4), math.min(w, h) / 3);
      p
        ..addOval(Offset.zero & s)
        ..addOval((Offset.zero & s).deflate(m));
    case 'component' || 'module':
      final jw = set('jettyWidth', 20), jh = set('jettyHeight', 10);
      final x = jw / 2, y0 = .3 * h - jh / 2, y1 = .7 * h - jh / 2;
      run([Offset(x, 0), Offset(w, 0), Offset(w, h), Offset(x, h)]);
      for (final y in [y0, y1]) {
        run([Offset(0, y), Offset(jw, y), Offset(jw, y + jh), Offset(0, y + jh)]);
      }
    case 'umlentity' || 'umlboundary' || 'umlcontrol' || 'umldestroy':
      switch (name) {
        case 'umldestroy':
          run([Offset.zero, Offset(w, h)], close: false);
          run([Offset(w, 0), Offset(0, h)], close: false);
        case 'umlentity':
          p.addOval(Offset.zero & s);
          run([Offset(w / 8, h), Offset(w * 7 / 8, h)], close: false);
        case 'umlboundary':
          p.addOval(Rect.fromLTWH(w / 6, 0, w * 5 / 6, h));
          run([Offset(0, h / 4), Offset(0, h * 3 / 4)], close: false);
          run([Offset(0, h / 2), Offset(w / 6, h / 2)], close: false);
        default:
          p.addOval(Rect.fromLTWH(0, h / 8, w, h * 7 / 8));
          run([Offset(w * 5 / 8, 0), Offset(w * 3 / 8, h / 8), Offset(w * 5 / 8, h / 4)],
              close: false);
      }
    case 'sumellipse' || 'orellipse':
      p.addOval(Offset.zero & s);
      final k = name == 'sumellipse' ? .145 : 0.0;
      if (k > 0) {
        run([Offset(w * k, h * k), Offset(w * (1 - k), h * (1 - k))], close: false);
        run([Offset(w * (1 - k), h * k), Offset(w * k, h * (1 - k))], close: false);
      } else {
        run([Offset(0, h / 2), Offset(w, h / 2)], close: false);
        run([Offset(w / 2, 0), Offset(w / 2, h)], close: false);
      }
    default:
      return null;
  }
  // Drawn facing another way.
  final turn = switch (style['direction']) {
    'south' => 1,
    'west' => 2,
    'north' => 3,
    _ => 0,
  };
  if (turn == 0) return p;
  // Turned in the box it is in, which it was worked out for the other way up.
  if (turn.isOdd) {
    final across = drawioOutline(name, Size(h, w), {...style}..remove('direction'))!;
    return across.transform(_turned(turn, w, h));
  }
  return p.transform(_turned(2, w, h));
}

/// Quarter turns clockwise, back into a box [w] by [h].
Float64List _turned(int quarters, double w, double h) {
  final (a, b, c, d, x, y) = switch (quarters) {
    1 => (0.0, 1.0, -1.0, 0.0, w, 0.0),
    2 => (-1.0, 0.0, 0.0, -1.0, w, h),
    _ => (0.0, -1.0, 1.0, 0.0, 0.0, h),
  };
  return Float64List.fromList(
      [a, b, 0, 0, c, d, 0, 0, 0, 0, 1, 0, x, y, 0, 1]);
}
