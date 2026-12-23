/// What a page says, for searching (issue #117).
///
/// Read from the page's saved form, and only from what a person can see on it:
/// scanning the raw JSON, as search used to, found field names and picture
/// hashes too ("text" matched every page in the notebook) and had no preview
/// to show for an equation.
///
/// No Flutter and no app state: it runs on another isolate.
library;

import 'dart:convert';

import '../markdown/md_syntax.dart' show mathRunsIn;
import '../model/inline_atom.dart' show tablesIn;
import '../model/page_stats.dart' show plainTextOf;

/// Where on a page some text is.
enum TextKind { text, equation, code, file, tag }

/// One thing a page says. For a tag, [tag] is its stored name and [text] the
/// line it is on.
typedef PagePiece = ({TextKind kind, String text, String? tag});

/// Everything to be found on the page saved as [json], in page order. A page
/// that will not read gives nothing: a search must not fail over one page.
List<PagePiece> pageText(String json) {
  final out = <PagePiece>[];
  void add(TextKind kind, Object? text, {String? tag}) {
    if (text is String && text.trim().isNotEmpty) {
      out.add((kind: kind, text: text.trim(), tag: tag));
    }
  }

  void prose(Object? markdown) {
    if (markdown is! String || markdown.isEmpty) return;
    add(TextKind.text, plainTextOf(markdown));
    if (markdown.contains(r'$')) {
      for (final m in mathRunsIn(markdown)) {
        add(TextKind.equation, m.latex);
      }
    }
  }

  void table(Object? cells) {
    if (cells is! List) return;
    for (final row in cells) {
      if (row is List) prose(row.whereType<String>().join('  '));
    }
  }

  try {
    final blocks = (jsonDecode(json) as Map)['blocks'];
    if (blocks is! List) return out;
    for (final b in blocks) {
      if (b is! Map) continue;
      final raw = b['content'];
      if (raw is! Map) continue;
      final c = raw.cast<String, dynamic>();
      prose(c['text']);
      for (final t in tablesIn(c)) {
        table(t.cells);
      }
      table(c['cells']);
      prose(c['front']);
      prose(c['back']);
      if (c['columns'] case final List columns) {
        for (final col in columns.whereType<Map>()) {
          prose(col['title']);
          if (col['cards'] case final List cards) cards.forEach(prose);
        }
      }
      // An imported PDF page's hidden words, so a lecture is found by them
      // even though the page shows a picture.
      add(TextKind.text, c['sourceText']);
      add(TextKind.equation, c['latex']);
      add(TextKind.code, c['source']);
      add(TextKind.file, c['name']);

      final tags = c['tags'] ?? b['tags'];
      if (tags is! List) continue;
      final lines = c['text'] is String
          ? (c['text'] as String).split('\n')
          : const <String>[];
      for (final t in tags.whereType<Map>()) {
        final line = t['line'];
        final on = line is int && line >= 0 && line < lines.length
            ? plainTextOf(lines[line]).trim()
            : '';
        final name = t['label'] ?? t['kind'];
        if (name is! String) continue;
        out.add((
          kind: TextKind.tag,
          text: on.isEmpty ? name : on,
          tag: name,
        ));
      }
    }
  } catch (_) {
    // Half-read is still worth having.
  }
  return out;
}

/// A line of [text] around [at], for a result's preview.
String previewAround(String text, int at, int length) {
  final start = (at - 30).clamp(0, text.length);
  final end = (at + length + 50).clamp(0, text.length);
  final s = text.substring(start, end).replaceAll(RegExp(r'\s+'), ' ').trim();
  return '${start > 0 ? '…' : ''}$s${end < text.length ? '…' : ''}';
}
