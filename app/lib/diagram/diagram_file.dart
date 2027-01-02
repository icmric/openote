/// Diagrams from files and from words, whichever app they are from: one way
/// in for a file that is dropped, picked or pasted, and one way out.
library;

import 'dart:convert';
import 'dart:io' show ZLibCodec;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show ValueNotifier;

import 'package:crypto/crypto.dart';

import '../core/emf.dart' show pngSum;
import '../model/diagram_plan.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../state/chart_ops.dart';
import '../state/flowchart_ops.dart';
import '../store/repository.dart' show Repository;
import 'drawio.dart';
import 'excalidraw.dart';
import 'json_canvas.dart';
import 'loose.dart' show DiagramTooBig;
import 'mermaid.dart';
import 'visio.dart';

/// What was in a file: a plan, a chart, or Openote's own boxes.
sealed class DiagramRead {
  const DiagramRead();
}

class PlanRead extends DiagramRead {
  const PlanRead(this.plan);
  final DiagramPlan plan;
}

class ChartRead extends DiagramRead {
  const ChartRead(this.chart);
  final PlanChart chart;
}

class BoxesRead extends DiagramRead {
  const BoxesRead(this.blocks, this.pictures);
  final List<Block> blocks;

  /// The pictures in them, by hash.
  final Map<String, Uint8List> pictures;
}

/// Counts the drawings that were kept as a file because they hold too much to
/// read; the window says so each time it goes up.
final ValueNotifier<int> diagramKeptAsFile = ValueNotifier(0);

/// The files that only ever hold a diagram.
const kDiagramFiles = {
  'drawio', 'dio', 'excalidraw', 'canvas', 'mmd', 'mermaid', 'vsdx', 'vsdm' //
};

/// The diagram in the file [bytes] called [name], or null when there is none
/// Openote can read. A PNG or an SVG has one when the app that saved it put
/// it there.
DiagramRead? readDiagram(Uint8List bytes, String name) {
  if (bytes.length > kDiagramMost) return null;
  final ext = name.split('.').last.toLowerCase();
  try {
    if (_isPng(bytes)) return _inPng(bytes);
    if (ext == 'vsdx' || ext == 'vsdm') return _plan(readVisio(bytes));
    if (!kDiagramFiles.contains(ext) && !const {'svg', 'xml'}.contains(ext)) {
      return null;
    }
    final text = utf8.decode(bytes, allowMalformed: true).replaceFirst('\ufeff', '');
    if (ext == 'canvas') return _plan(readJsonCanvas(text));
    if (ext == 'svg' || ext == 'xml' && text.contains('<svg')) {
      return _inSvg(text);
    }
    return readDiagramText(text, sure: ext == 'mmd' || ext == 'mermaid');
  } on DiagramTooBig {
    diagramKeptAsFile.value++;
    return null;
  } catch (_) {
    // A file is somebody else's: whatever is wrong with it, it is then kept
    // as a file.
    return null;
  }
}

/// The diagram in [text], which can be draw.io's XML, Excalidraw's JSON (what
/// it puts on the clipboard, too) or Mermaid. With [sure], somebody has said
/// that it is one.
DiagramRead? readDiagramText(String text, {bool sure = false}) {
  try {
    return _readDiagramText(text, sure);
  } on DiagramTooBig {
    diagramKeptAsFile.value++;
    return null;
  }
}

DiagramRead? _readDiagramText(String text, bool sure) {
  final t = text.trimLeft();
  if (t.startsWith('<')) {
    return t.contains(RegExp('<mxfile|<mxGraphModel')) ? _plan(readDrawio(t)) : null;
  }
  if (t.startsWith('{')) {
    return t.contains('"excalidraw') ? _plan(readExcalidraw(t)) : null;
  }
  final fenced = t.startsWith(RegExp(r'(```+|~~~+)[ \t]*mermaid'));
  if (!sure && !fenced && !looksLikeMermaid(t)) return null;
  return switch (readMermaid(t)) {
    final DiagramPlan p => _plan(p),
    final PlanChart c => ChartRead(c),
    _ => null,
  };
}

DiagramRead? _plan(DiagramPlan? p) =>
    p == null || p.isEmpty ? null : PlanRead(p);

extension DiagramFileOps on AppState {
  /// Put what was read on the page with its top-left at [at].
  void insertRead(DiagramRead read, Offset at) {
    switch (read) {
      case PlanRead():
        insertPlan(read.plan, at);
      case ChartRead(chart: final c):
        final b = insertChart(c.kind, c.cells, at);
        if (c.title.isNotEmpty) {
          b.content['title'] = c.title;
          updateBlock(b);
        }
      case BoxesRead():
        for (final e in read.pictures.entries) {
          tryAddBlob(e.value, Repository.sniffMime(e.value));
        }
        putCopies(read.blocks, at);
    }
  }
}

// ── Openote's own, inside a picture ──────────────────────────────────────

final _packer = ZLibCodec(level: 9);
final _pictureIn = RegExp(r'sha256:([0-9a-f]{64})');

/// [of] and the pictures in them, as one word for a file to carry.
String carriedBy(List<Block> of, Uint8List? Function(String hash) blob) {
  final boxes = [for (final b in of) b.toJson()];
  for (final b in boxes) {
    // The table a chart follows is not in the file.
    if (b['content'] case final Map c when b['type'] == BlockType.chart.name) {
      b['content'] = {...c}
        ..remove('table')
        ..remove('atom');
    }
  }
  final said = jsonEncode(boxes);
  return base64Encode(_packer.encode(utf8.encode(jsonEncode({
    'v': 1,
    'blocks': boxes,
    'pictures': {
      for (final h in {for (final m in _pictureIn.allMatches(said)) m.group(1)!})
        if (blob(h) case final p?) h: base64Encode(p),
    },
  }))));
}

DiagramRead? _carried(String word) {
  final j = jsonDecode(utf8.decode(unpacked(base64.decode(word.trim()))));
  if (j is! Map || j['v'] != 1) return null;
  final blocks = <Block>[];
  for (final b in j['blocks'] as List) {
    final block = Block.fromJson((b as Map).cast<String, dynamic>());
    // Nothing but what a diagram is made of comes out of a picture.
    if (!block.type.isFlow && block.type != BlockType.chart) return null;
    blocks.add(block);
  }
  final pictures = <String, Uint8List>{};
  for (final e in (j['pictures'] as Map? ?? const {}).entries) {
    final p = base64.decode('${e.value}');
    if ('${sha256.convert(p)}' == e.key) pictures['${e.key}'] = p;
  }
  return blocks.isEmpty ? null : BoxesRead(blocks, pictures);
}

// ── SVG ──────────────────────────────────────────────────────────────────

String _unescaped(String s) => s
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAllMapped(RegExp(r'&#(x[0-9a-fA-F]+|\d+);'), (m) {
      final n = m.group(1)!;
      return String.fromCharCode(n.startsWith('x')
          ? int.parse(n.substring(1), radix: 16)
          : int.parse(n));
    })
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');

DiagramRead? _inSvg(String svg) {
  final own = RegExp(r'<openote:diagram[^>]*>([^<]+)<').firstMatch(svg);
  if (own != null) return _carried(own.group(1)!);
  final from = svg.indexOf('<svg');
  if (from < 0) return null;
  final head = RegExp(r'''\scontent=("[^"]*"|'[^']*')''')
      .firstMatch(svg.substring(from, _endOfTag(svg, from)));
  if (head != null) {
    final c = head.group(1)!;
    return _plan(readDrawio(_unescaped(c.substring(1, c.length - 1))));
  }
  final scene = RegExp(r'<!-- payload-start -->(.*?)<!-- payload-end -->', dotAll: true)
      .firstMatch(svg);
  if (scene != null && svg.contains('excalidraw')) {
    return _excalidrawIn(utf8.decode(base64.decode(scene.group(1)!.trim())));
  }
  return null;
}

/// Where the tag that starts at [at] ends: a `>` in quotes is not it.
int _endOfTag(String s, int at) {
  String? quote;
  for (var i = at; i < s.length; i++) {
    final c = s[i];
    if (quote != null) {
      if (c == quote) quote = null;
    } else if (c == '"' || c == "'") {
      quote = c;
    } else if (c == '>') {
      return i;
    }
  }
  return s.length;
}

/// What Excalidraw puts in a picture: its JSON, usually squeezed, with each
/// byte written as one character.
DiagramRead? _excalidrawIn(String text) {
  final j = jsonDecode(text);
  if (j is! Map) return null;
  if (j['encoded'] is! String) return _plan(readExcalidraw(text));
  var bytes = latin1.encode(j['encoded'] as String);
  if (j['compressed'] == true) bytes = unpacked(bytes);
  return _plan(readExcalidraw(utf8.decode(bytes)));
}

// ── PNG ──────────────────────────────────────────────────────────────────

const _pngHead = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
const _ownName = 'openote';

bool _isPng(Uint8List b) =>
    b.length > 8 && [for (var i = 0; i < 8; i++) b[i] == _pngHead[i]].every((x) => x);

/// The named pieces of writing in a PNG.
Iterable<(String, Uint8List)> _wordsInPng(Uint8List png) sync* {
  final at = ByteData.sublistView(png);
  for (var i = 8; i + 12 <= png.length;) {
    final n = at.getUint32(i);
    final kind = latin1.decode(png.sublist(i + 4, i + 8));
    if (kind == 'IEND' || i + 12 + n > png.length) return;
    if (kind == 'tEXt' || kind == 'zTXt' || kind == 'iTXt') {
      final d = Uint8List.sublistView(png, i + 8, i + 8 + n);
      final end = d.indexOf(0);
      if (end > 0) {
        final name = latin1.decode(d.sublist(0, end));
        if (const {_ownName, 'mxfile', 'mxGraphModel', 'application/vnd.excalidraw+json'}
            .contains(name)) {
          yield (
            name,
            switch (kind) {
              'tEXt' => Uint8List.sublistView(d, end + 1),
              'zTXt' => unpacked(Uint8List.sublistView(d, end + 2)),
              _ => () {
                  final lang = d.indexOf(0, end + 3), key = d.indexOf(0, lang + 1);
                  final rest = Uint8List.sublistView(d, key + 1);
                  return d[end + 1] == 1 ? unpacked(rest) : rest;
                }(),
            }
          );
        }
      }
    }
    i += 12 + n;
  }
}

DiagramRead? _inPng(Uint8List png) {
  for (final (name, data) in _wordsInPng(png)) {
    switch (name) {
      case _ownName:
        return _carried(latin1.decode(data));
      case 'application/vnd.excalidraw+json':
        return _excalidrawIn(utf8.decode(data, allowMalformed: true));
      default:
        final t = utf8.decode(data, allowMalformed: true);
        return _plan(readDrawio(t.startsWith('<') ? t : Uri.decodeComponent(t)));
    }
  }
  return null;
}

/// [png] with [word] in it, where nothing draws it.
Uint8List pngCarrying(Uint8List png, String word) {
  if (!_isPng(png)) return png;
  final data = [...latin1.encode('tEXt$_ownName'), 0, ...latin1.encode(word)];
  final sum = ByteData(4)..setUint32(0, pngSum(data));
  final size = ByteData(4)..setUint32(0, data.length - 4);
  // Straight after the first piece, which says how big the picture is.
  final at = 8 + 12 + ByteData.sublistView(png).getUint32(8);
  return Uint8List.fromList([
    ...png.take(at),
    ...size.buffer.asUint8List(),
    ...data,
    ...sum.buffer.asUint8List(),
    ...png.skip(at),
  ]);
}
