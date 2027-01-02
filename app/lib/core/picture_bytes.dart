/// **One place that decides what a picture's bytes are**, and one widget that
/// draws them whichever they are.
///
/// A picture in a note is a reference to a blob — `![](sha256:…)` — and the
/// reference says nothing about the format, deliberately: it is a hash, and a
/// hash of a PNG looks exactly like a hash of an SVG. So the bytes are asked.
///
/// Two renderers draw in-flow pictures, the editing one and the read-only one,
/// and the PDF exporter draws them a third way. They have to agree about what
/// a blob is, or a drawing that appears while you type vanishes when you click
/// away — which is the shape of bug after bug in this file's history. Hence
/// one sniff and one widget, used by both of the Flutter two.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:xml/xml.dart';

import 'picture_size.dart';

/// Whether these bytes are an SVG document.
///
/// **Sniffed rather than taken from the blob's recorded MIME type**, because
/// the reference in the text carries no MIME type at all and the store's copy
/// is one indirection away from the thing being drawn. The bytes are the
/// thing. A raster's magic number is unambiguous and none of them can begin
/// with an angle bracket, so a positive test for the markup is safe.
///
/// Only the start is read — an SVG may legally open with an XML declaration, a
/// doctype, a comment or a byte-order mark before the `<svg` element, and a
/// kilobyte is far more than any of those need.
bool looksLikeSvg(Uint8List bytes) {
  final n = bytes.length < 1024 ? bytes.length : 1024;
  // The ASCII bytes of "<svg", which is all that is being looked for: an SVG
  // is UTF-8 (or UTF-16 with a BOM, where the element name still appears as
  // these bytes interleaved with nulls — hence the second pass).
  const needle = [0x3C, 0x73, 0x76, 0x67]; // '<' 's' 'v' 'g'
  bool at(int i, int step) {
    for (var k = 0; k < needle.length; k++) {
      final j = i + k * step;
      if (j >= n || (bytes[j] | 0x20) != (needle[k] | 0x20)) return false;
    }
    return true;
  }

  for (var i = 0; i < n; i++) {
    if (at(i, 1)) return true;
    if (at(i, 2)) return true; // UTF-16LE
  }
  return false;
}

/// The outline of what stands in for a picture that cannot be shown at [r]: a
/// frame with a small landscape in it, or for [bare] the frame alone. It says
/// the same in every language.
List<List<Offset>> missingPictureLines(Rect r, {bool bare = false}) {
  final side = math.min(28.0, r.shortestSide * .55);
  final icon = Rect.fromCenter(center: r.center, width: side, height: side * .75);
  Offset p(double x, double y) =>
      Offset(icon.left + icon.width * x, icon.top + icon.height * y);
  return [
    [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft, r.topLeft],
    if (!bare && side >= 6) ...[
      [p(0, 1), p(.36, .3), p(.58, .7), p(.72, .5), p(1, 1), p(0, 1)],
      [
        for (var i = 0; i <= 12; i++)
          p(.76, .14) + Offset.fromDirection(i * math.pi / 6, side * .1)
      ],
    ],
  ];
}

/// [missingPictureLines] on a page.
class MissingPicture extends StatelessWidget {
  const MissingPicture({super.key, this.width, this.height});
  final double? width, height;

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size(width ?? height ?? 120, height ?? width ?? 80),
      painter: _MissingPainter(Theme.of(context).colorScheme.outline));
}

class _MissingPainter extends CustomPainter {
  const _MissingPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    for (final run in missingPictureLines((Offset.zero & size).deflate(.5))) {
      canvas.drawPath(Path()..addPolygon(run, true), line);
    }
  }

  @override
  bool shouldRepaint(_MissingPainter old) => old.color != color;
}

/// Whether [bytes] are a picture that is all there, as far as can be told
/// without drawing it. A kind that is not known here gets the benefit of the
/// doubt only if it could be one: words never are.
bool looksWhole(Uint8List bytes) {
  if (bytes.length < 16) return false;
  if (looksLikeSvg(bytes)) {
    try {
      return XmlDocument.parse(utf8.decode(bytes, allowMalformed: true))
              .rootElement
              .name
              .local ==
          'svg';
    } on XmlException {
      return false;
    }
  }
  if (bytes[0] == 0x89 && bytes[1] == 0x50) {
    // A PNG is pieces that say how long they are, up to one called IEND.
    final data = ByteData.sublistView(bytes);
    for (var at = 8; at + 12 <= bytes.length;) {
      if (data.getUint32(at + 4) == 0x49454e44) return true;
      at += 12 + data.getUint32(at);
    }
    return false;
  }
  return bytes.take(64).any((b) => b < 9);
}

final _svgs = Expando<Uint8List>();

/// The SVG [bytes] as the renderer can draw them. Excalidraw writes a mask
/// with nothing in it, `<mask/>`, and `flutter_svg` takes that as the start of
/// one and hides the rest of the drawing.
Uint8List svgToDraw(Uint8List bytes) => _svgs[bytes] ??= () {
      final text = utf8.decode(bytes, allowMalformed: true);
      final out = text.replaceAll(RegExp(r'<(mask|metadata)[^>]*/>'), '');
      return out.length == text.length ? bytes : utf8.encode(out);
    }();

/// A picture from [bytes], raster or vector.
///
/// The arguments are the ones both call sites already passed to
/// `Image.memory`: a null [width] or [height] means "natural size, capped by
/// whatever the parent allows", which is what a picture with no stored
/// `=WxH` has always done.
///
/// [onUndecodable] is called after the frame when a raster cannot be decoded,
/// so the caller can show the reference instead of a [MissingPicture]. An SVG that
/// cannot be parsed takes the same route through `SvgPicture`'s own error
/// handling.
Widget pictureFromBytes(
  Uint8List bytes, {
  Key? key,
  double? width,
  double? height,
  BoxFit fit = BoxFit.contain,
  Alignment alignment = Alignment.topLeft,
  VoidCallback? onUndecodable,
}) {
  if (looksLikeSvg(bytes)) {
    return SvgPicture.memory(
      svgToDraw(bytes),
      key: key,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      // A drawing that fails to parse is reported the same way a raster that
      // fails to decode is, so a broken file looks the same whichever it is.
      errorBuilder: (_, __, ___) {
        if (onUndecodable != null) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => onUndecodable());
        }
        return MissingPicture(width: width, height: height);
      },
    );
  }
  // A few thousand bytes can stand for a picture of gigabytes once drawn: one
  // that says it is enormous is shown as one that cannot be drawn.
  if (pictureTooBig(bytes)) {
    if (onUndecodable != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onUndecodable());
    }
    return MissingPicture(width: width, height: height);
  }
  return Image.memory(
    bytes,
    key: key,
    width: width,
    height: height,
    fit: fit,
    alignment: alignment,
    gaplessPlayback: true,
    errorBuilder: (_, __, ___) {
      if (onUndecodable != null) {
        // The decode fails asynchronously, so the swap has to wait for the
        // frame that is already building.
        WidgetsBinding.instance.addPostFrameCallback((_) => onUndecodable());
      }
      return MissingPicture(width: width, height: height);
    },
  );
}
