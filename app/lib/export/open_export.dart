import 'save_where.dart';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../markdown/md_cards.dart';
import '../math/substitute.dart';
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
  final location = await chooseSaveLocation(
    suggestedName: '${safeFilename(page.title)}.canvas',
    acceptedTypeGroups: const [
      XTypeGroup(label: 'JSON Canvas', extensions: ['canvas'])
    ],
  );
  if (location == null) return null;
  await File(location.path).writeAsString(
      const JsonEncoder.withIndent('  ').convert(_jsonCanvas(app.blocks, 'assets')));
  return finishSave(location.path);
}

// ── Single-page InkML (OPEN-7) ────────────────────────────────────────────

Future<String?> exportPageInkML(AppState app) async {
  if (app.pageId == null) return null;
  await app.flushSave();
  final inkml = _inkML(app.blocks);
  final page = app.nodes.firstWhere((n) => n.id == app.pageId);
  final location = await chooseSaveLocation(
    suggestedName: '${safeFilename(page.title)}.inkml',
    acceptedTypeGroups: const [
      XTypeGroup(label: 'InkML', extensions: ['inkml', 'xml'])
    ],
  );
  if (location == null) return null;
  await File(location.path)
      .writeAsString(inkml ?? _emptyInkML());
  return finishSave(location.path);
}

// ── Builders (pure; unit-testable) ────────────────────────────────────────

class _Markdown {
  _Markdown(this.text, this.assets);
  final String text;
  final Map<String, String> assets; // hash -> relative asset path
}

/// [_pageMarkdown]'s text alone, for tests — this open-format projection is
/// built separately from `markdown_export.dart`'s `pageMarkdownOf` (the file
/// exporter's own, differently-worded one), so covering one does not cover
/// the other; a block silently falling through this switch is exactly how
/// `board` once went missing from a whole release of exports.
@visibleForTesting
String openPageMarkdownOf(String title, List<Block> blocks,
        {String assetPrefix = 'assets'}) =>
    _pageMarkdown(title, blocks, assetPrefix).text;

/// Build the page's Markdown projection. [assetPrefix] is the POSIX-relative
/// path from the page folder to the shared `assets/` dir; image links use it.
/// The returned `assets` map (hash → "hash.ext") is collected by the caller and
/// written once into the shared store.
_Markdown _pageMarkdown(String title, List<Block> blocks, String assetPrefix) {
  final ordered = [...blocks]..sort((a, b) {
      final dy = a.y.compareTo(b.y);
      return dy != 0 ? dy : a.x.compareTo(b.x);
    });
  final buf = StringBuffer('# $title\n\n');
  final assets = <String, String>{};
  var inkCount = 0;
  for (final b in ordered) {
    switch (b.type) {
      case BlockType.text:
        buf.writeln(markdownInline(
                expandAtoms(b.content['text'] as String? ?? '', b.content))
            .trimRight());
        buf.writeln();
      case BlockType.flashcard:
        buf.writeln(cardToMarkdown(b.content['front'] as String? ?? '',
            b.content['back'] as String? ?? ''));
        buf.writeln();
      case BlockType.math:
        final latex = b.content['latex'] as String? ?? '';
        if (latex.isNotEmpty) buf.writeln('\$\$\n$latex\n\$\$\n');
      case BlockType.graph:
        // A curve has no Markdown, so what travels is the equation it is
        // a curve OF — written as an equation on its own line, which a
        // re-import can do something with. A missing case here writes
        // nothing at all, which is how `board` was left out of this file
        // for a whole release.
        final gtex = b.content['latex'] as String? ?? '';
        if (gtex.isNotEmpty) {
          buf.writeln('Graph of:\n\n\$\$\n$gtex\n\$\$\n');
        }
      case BlockType.substitute:
        // Same reasoning as a graph: what travels is the equation, plus
        // whatever value was last plugged into it.
        final stex = b.content['latex'] as String? ?? '';
        final sat = substituteProjection(b.content);
        if (stex.isNotEmpty) {
          if (sat == null) {
            buf.writeln('Evaluate:\n\n\$\$\n$stex\n\$\$\n');
          } else {
            buf.writeln('Evaluate:\n\n\$\$\n$stex\n\$\$\n\nat '
                '${sat.given}: ${sat.answer}\n');
          }
        }
      case BlockType.code:
        final lang = b.content['language'] as String? ?? '';
        buf.writeln('```$lang\n${b.content['source'] ?? ''}\n```\n');
      case BlockType.image:
        final hash =
            (b.content['blob'] as String? ?? '').replaceFirst('sha256:', '');
        if (hash.isNotEmpty) {
          final mime = b.content['mime'] as String? ?? 'image/png';
          final ext = extensionForMime(mime);
          assets[hash] = '$hash.$ext';
          buf.writeln('![image]($assetPrefix/$hash.$ext)\n');
        }
      case BlockType.table:
        final table = tableToMarkdown(b.content['cells']);
        if (table.isNotEmpty) {
          buf.writeln(table);
          buf.writeln();
        }
      case BlockType.ink:
        inkCount += (b.content['strokes'] as List?)?.length ?? 0;
      default:
        break;
    }
  }
  if (inkCount > 0) {
    buf.writeln('> _This page also contains $inkCount ink strokes '
        '(see page.inkml for the vector data)._');
  }
  return _Markdown(buf.toString(), assets);
}

/// [_jsonCanvas], for tests.
@visibleForTesting
Map<String, dynamic> openJsonCanvasOf(List<Block> blocks,
        {String assetPrefix = 'assets'}) =>
    _jsonCanvas(blocks, assetPrefix);

/// Map blocks to a JSON Canvas document (https://jsoncanvas.org/spec/1.0/).
/// [assetPrefix] is the POSIX-relative path from the output file to `assets/`.
Map<String, dynamic> _jsonCanvas(List<Block> blocks, String assetPrefix) {
  final nodes = <Map<String, dynamic>>[];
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
          'x': x, 'y': y, 'width': w, 'height': h,
        });
      case BlockType.graph:
        // JSON Canvas has no curve, so a graph travels as the text of its
        // equation. Better a readable node than a hole in the file.
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': 'Graph of \$${b.content['latex'] ?? ''}\$',
          'x': x, 'y': y, 'width': w, 'height': h,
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
          stext =
              'Evaluate \$$slatex\$ at ${snode.given}: ${snode.answer}';
        }
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': stext,
          'x': x, 'y': y, 'width': w, 'height': h,
        });
      case BlockType.math:
        final latex = b.content['latex'] as String? ?? '';
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': latex.isEmpty ? '' : '\$\$$latex\$\$',
          'x': x, 'y': y, 'width': w, 'height': h,
        });
      case BlockType.code:
        final lang = b.content['language'] as String? ?? '';
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': '```$lang\n${b.content['source'] ?? ''}\n```',
          'x': x, 'y': y, 'width': w, 'height': h,
        });
      case BlockType.table:
        nodes.add({
          'id': b.id,
          'type': 'text',
          'text': tableToMarkdown(b.content['cells']),
          'x': x, 'y': y, 'width': w, 'height': h,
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
          'x': x, 'y': y, 'width': w, 'height': h,
        });
      default:
        break; // ink/file/embed have no JSON Canvas equivalent
    }
  }
  return {'nodes': nodes, 'edges': <Map<String, dynamic>>[]};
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
        ..writeln('      <brushProperty name="color" value="${_xml(s.colorHex)}"/>')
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

String _emptyInkML() =>
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<ink xmlns="http://www.w3.org/2003/InkML"/>\n';

String _num(double v) {
  final r = (v * 100).roundToDouble() / 100; // 2 dp, drop trailing zeros
  return r == r.roundToDouble() ? r.toInt().toString() : r.toString();
}

String _xml(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

