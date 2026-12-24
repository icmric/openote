import 'save_where.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../core/escape_html.dart';
import '../markdown/md_cards.dart';
import '../math/substitute.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import 'md_common.dart';

/// Open-format exporters (OPEN-5/6/7): the "glass box" promise made real.
///
/// * [exportPageJsonCanvas] exports the current page as a single
///   [JSON Canvas](https://jsoncanvas.org) file (Obsidian-compatible).
/// * [exportPageInkML] exports the current page's ink as W3C InkML.
///
/// Freeform layout flattens to reading order (top→bottom, then left→right) for
/// the Markdown projection; the JSON keeps exact coordinates (File Format Spec
/// §8: page.json is the fidelity path, page.md the convenience one).

// ── Single-page JSON Canvas (OPEN-6) ──────────────────────────────────────

Future<String?> exportPageJsonCanvas(AppState app) async {
  if (app.pageId == null) return null;
  await app.flushSave();
  final page = app.nodes.firstWhere((n) => n.id == app.pageId);
  return saveBytesAs(
    suggestedName: '${safeFilename(page.title)}.canvas',
    acceptedTypeGroups: const [
      XTypeGroup(label: 'JSON Canvas', extensions: ['canvas'])
    ],
    bytes: Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent('  ')
        .convert(_jsonCanvas(app.blocks, 'assets')))),
  );
}

// ── Single-page InkML (OPEN-7) ────────────────────────────────────────────

Future<String?> exportPageInkML(AppState app) async {
  if (app.pageId == null) return null;
  await app.flushSave();
  final inkml = _inkML(app.blocks);
  final page = app.nodes.firstWhere((n) => n.id == app.pageId);
  return saveBytesAs(
    suggestedName: '${safeFilename(page.title)}.inkml',
    acceptedTypeGroups: const [
      XTypeGroup(label: 'InkML', extensions: ['inkml', 'xml'])
    ],
    bytes: Uint8List.fromList(utf8.encode(inkml ?? _emptyInkML())),
  );
}

// ── Builders (pure; unit-testable) ────────────────────────────────────────

/// [_jsonCanvas], for tests.
@visibleForTesting
Map<String, dynamic> openJsonCanvasOf(List<Block> blocks,
        {String assetPrefix = 'assets'}) =>
    _jsonCanvas(blocks, assetPrefix);

/// Map blocks to a JSON Canvas document (https://jsoncanvas.org/spec/1.0/).
/// [assetPrefix] is the POSIX-relative path from the output file to `assets/`.
Map<String, dynamic> _jsonCanvas(List<Block> blocks, String assetPrefix) {
  final nodes = <Map<String, dynamic>>[];
  final edges = <Map<String, dynamic>>[];
  final scene = flowSceneOf(blocks);
  for (final b in blocks) {
    final x = b.x.round();
    final y = b.y.round();
    final w = b.w.round().clamp(1, 100000);
    final h = (b.h ?? 60).round().clamp(1, 100000);
    switch (b.type) {
      case BlockType.text:
        nodes.add({
          'id': b.id,
          'type': 'text',
          // JSON Canvas has no atom, so a table travels as the GFM table it
          // projects to. A node holding `onote://atom/…` would be a hole in
          // the file for every reader but this one.
          'text': expandAtoms(b.content['text'] as String? ?? '', b.content),
          'x': x, 'y': y, 'width': w, 'height': h,
        });
      case BlockType.flashcard:
        // JSON Canvas has no card, so it travels as the text of both sides.
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': cardToMarkdown(b.content['front'] as String? ?? '',
              b.content['back'] as String? ?? ''),
          'x': x,
          'y': y,
          'width': w,
          'height': h,
        });
      case BlockType.chart:
        // Its numbers, which is what a reader can do something with.
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': [
            if ('${b.content['title'] ?? ''}'.trim() case final t
                when t.isNotEmpty)
              '**$t**',
            tableToMarkdown(b.content['cells']),
          ].join('\n\n'),
          'x': x,
          'y': y,
          'width': w,
          'height': h,
        });
      case BlockType.graph:
        // JSON Canvas has no curve, so a graph travels as the text of its
        // equation. Better a readable node than a hole in the file.
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': 'Graph of \$${b.content['latex'] ?? ''}\$',
          'x': x,
          'y': y,
          'width': w,
          'height': h,
        });
      case BlockType.substitute:
        // Same reasoning as a graph: a substitute block travels as the text
        // of its equation and, when there is one, the value plugged into it.
        final slatex = b.content['latex'] as String? ?? '';
        final snode = substituteProjection(b.content);
        String stext;
        if (snode == null) {
          stext = 'Evaluate \$$slatex\$';
        } else {
          stext = 'Evaluate \$$slatex\$ at ${snode.given}: ${snode.answer}';
        }
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': stext,
          'x': x,
          'y': y,
          'width': w,
          'height': h,
        });
      case BlockType.shape:
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': '${b.content['text'] ?? ''}',
          'x': x,
          'y': y,
          'width': w,
          'height': flowRectOf(b).height.round(),
        });
      case BlockType.connector:
        // An edge joins two nodes; one with a loose end cannot be written.
        final from = flowFrom(b).id, to = flowTo(b).id;
        if (!scene.has(from) || !scene.has(to)) break;
        final path = scene.pathOf(b);
        final heads = FlowHeads.of(b.content['heads']);
        final text = '${b.content['text'] ?? ''}'.trim();
        edges.add({
          'id': b.id,
          'fromNode': from,
          'fromSide': path.fromSide!.name,
          'fromEnd': heads == FlowHeads.both ? 'arrow' : 'none',
          'toNode': to,
          'toSide': path.toSide!.name,
          'toEnd': heads == FlowHeads.none ? 'none' : 'arrow',
          if (text.isNotEmpty) 'label': text,
        });
      case BlockType.math:
        final latex = b.content['latex'] as String? ?? '';
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': latex.isEmpty ? '' : '\$\$$latex\$\$',
          'x': x,
          'y': y,
          'width': w,
          'height': h,
        });
      case BlockType.code:
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': codeToMarkdown(b.content),
          'x': x,
          'y': y,
          'width': w,
          'height': h,
        });
      case BlockType.table:
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': tableToMarkdown(b.content['cells']),
          'x': x,
          'y': y,
          'width': w,
          'height': h,
        });
      case BlockType.image:
        final hash =
            (b.content['blob'] as String? ?? '').replaceFirst('sha256:', '');
        final mime = b.content['mime'] as String? ?? 'image/png';
        final ext = extensionForMime(mime);
        nodes.add({
          'id': b.id,
          'type': 'file',
          'file': '$assetPrefix/$hash.$ext',
          'x': x,
          'y': y,
          'width': w,
          'height': h,
        });
      default:
        break; // ink/file/embed have no JSON Canvas equivalent
    }
  }
  return {'nodes': nodes, 'edges': edges};
}

/// Build a W3C InkML document from every ink stroke on the page, or null if
/// the page has no ink. Channels X Y F (F = pressure, 0..1).
String? _inkML(List<Block> blocks) {
  final strokes = <Stroke>[];
  for (final b in blocks.where((b) => b.type == BlockType.ink)) {
    for (final sj in (b.content['strokes'] as List? ?? const [])) {
      strokes.add(Stroke.fromJson((sj as Map).cast<String, dynamic>()));
    }
  }
  if (strokes.isEmpty) return null;

  final buf = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<ink xmlns="http://www.w3.org/2003/InkML">')
    ..writeln('  <definitions>')
    ..writeln('    <inkSource xml:id="openote">')
    ..writeln('      <traceFormat>')
    ..writeln('        <channel name="X" type="decimal"/>')
    ..writeln('        <channel name="Y" type="decimal"/>')
    ..writeln('        <channel name="F" type="decimal" min="0" max="1"/>')
    ..writeln('        <channel name="T" type="integer" units="ms"/>')
    ..writeln('      </traceFormat>')
    ..writeln('    </inkSource>');
  // One brush per distinct (tool,color,size,opacity).
  final brushes = <String, String>{}; // key -> brush id
  for (final s in strokes) {
    final key = '${s.tool}|${s.colorHex}|${s.size}|${s.opacity}';
    brushes.putIfAbsent(key, () {
      final id = 'br${brushes.length + 1}';
      buf
        ..writeln('    <brush xml:id="$id">')
        ..writeln('      <brushProperty name="tool" value="${_xml(s.tool)}"/>')
        ..writeln(
            '      <brushProperty name="color" value="${_xml(s.colorHex)}"/>')
        ..writeln('      <brushProperty name="width" value="${s.size}"/>')
        ..writeln('      <brushProperty name="opacity" value="${s.opacity}"/>')
        ..writeln('    </brush>');
      return id;
    });
  }
  buf.writeln('  </definitions>');
  for (final s in strokes) {
    final key = '${s.tool}|${s.colorHex}|${s.size}|${s.opacity}';
    final brushRef = brushes[key];
    final pts = <String>[];
    for (var i = 0; i < s.x.length; i++) {
      final pr = i < s.p.length ? s.p[i] : 1.0;
      final t = i < s.t.length ? s.t[i] : 0;
      pts.add('${_num(s.x[i])} ${_num(s.y[i])} ${_num(pr)} $t');
    }
    buf.writeln('  <trace brushRef="#$brushRef">${pts.join(', ')}</trace>');
  }
  buf.writeln('</ink>');
  return buf.toString();
}

String _emptyInkML() => '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<ink xmlns="http://www.w3.org/2003/InkML"/>\n';

String _num(double v) {
  final r = (v * 100).roundToDouble() / 100; // 2 dp, drop trailing zeros
  return r == r.roundToDouble() ? r.toInt().toString() : r.toString();
}

String _xml(String s) => escapeHtml(s);
