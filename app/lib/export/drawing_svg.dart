/// A [Drawing] as an SVG file.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import '../canvas/drawing_view.dart' show paperTint;
import '../model/drawing.dart';
import '../store/repository.dart' show Repository;

/// [carried] is put in the file where nothing draws it, for Openote to read
/// back.
String drawingToSvg(Drawing d, {String? carried, String? title}) {
  final w = _n(d.size.width), h = _n(d.size.height);
  final out = StringBuffer(
      '<svg xmlns="http://www.w3.org/2000/svg" width="$w" height="$h" '
      'viewBox="0 0 $w $h" font-family="Inter, \'Segoe UI\', Roboto, '
      'Helvetica, Arial, sans-serif">\n');
  if (title != null && title.isNotEmpty) {
    out.writeln('<title>${_text(title)}</title>');
  }
  if (carried != null) {
    out.writeln('<metadata><openote:diagram xmlns:openote='
        '"https://openote.org/diagram">$carried</openote:diagram></metadata>');
  }
  for (final m in d.marks) {
    switch (m) {
      case PathMark():
        final path = _path(m.path);
        if (path.isEmpty) continue;
        out.write('<path d="$path" fill="');
        out.write(m.fill == null ? 'none' : _hex(m.fill!));
        out.write('"');
        if (m.fill != null && m.alpha < 1) {
          out.write(' fill-opacity="${_n(m.alpha)}"');
        }
        if (m.stroke case final s?) {
          out.write(' stroke="${_hex(s)}" stroke-width="${_n(m.width)}" '
              'stroke-linecap="round" stroke-linejoin="round"');
          if (m.dash case (final on, final off)) {
            out.write(' stroke-dasharray="${_n(on)} ${_n(off)}"');
          }
        }
        out.writeln('/>');
      case WordMark():
        final x = _n(m.at.dx), y = _n(m.at.dy);
        out.write('<text x="$x" y="$y" font-size="${_n(m.size)}" '
            'fill="${_hex(m.color)}" dominant-baseline="central"');
        if (m.align != -1) {
          out.write(' text-anchor="${m.align == 0 ? 'middle' : 'end'}"');
        }
        if (m.bold) out.write(' font-weight="600"');
        if (m.turn != 0) {
          out.write(' transform="rotate(${_n(m.turn * 180 / math.pi)} $x $y)"');
        }
        out.writeln('>${_text(m.words)}</text>');
      case PictureMark():
        out.writeln('<image x="${_n(m.at.left)}" y="${_n(m.at.top)}" '
            'width="${_n(m.at.width)}" height="${_n(m.at.height)}" '
            'href="data:${Repository.sniffMime(m.png)};base64,${base64Encode(m.png)}"/>');
    }
  }
  out.write('</svg>\n');
  return out.toString();
}

String _path(Path p) {
  final out = StringBuffer();
  for (final (:points, :closed) in tracedPath(p)) {
    if (points.isEmpty) continue;
    for (final (i, o) in points.indexed) {
      out.write('${i == 0 ? 'M' : 'L'}${_n(o.dx)} ${_n(o.dy)}');
    }
    if (closed) out.write('Z');
  }
  return out.toString();
}

String _n(double v) {
  final t = v.toStringAsFixed(2);
  return t.contains('.')
      ? t.replaceFirst(RegExp(r'\.?0+$'), '').replaceFirst(RegExp(r'^-0$'), '0')
      : t;
}

String _hex(String tint) {
  final c = paperTint(tint);
  String two(double v) =>
      (v * 255).round().toRadixString(16).padLeft(2, '0');
  return '#${two(c.r)}${two(c.g)}${two(c.b)}';
}

/// What XML cannot hold at all is dropped; the rest is escaped.
String _text(String t) => const HtmlEscape(HtmlEscapeMode.element)
    .convert(t.replaceAll(RegExp('[\u0000-\u0008\u000b\u000c\u000e-\u001f\ufffe\uffff]'), ''));
