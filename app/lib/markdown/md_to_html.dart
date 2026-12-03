/// A small Markdown-to-HTML converter, for the clipboard.
///
/// Word, Google Docs and Outlook paste `text/html` with its formatting; none of
/// them reads Markdown. This covers what [pageMarkdownOf] writes — headings,
/// paragraphs, emphasis, code, links, lists, quotes, rules, tables and
/// pictures — and nothing more. Anything else comes out as an escaped
/// paragraph, which pastes as the same words.
library;

import '../core/escape_html.dart';
import 'md_lex.dart';
import 'md_table.dart';

/// Convert [markdown]. [imageSrc] maps a picture's path in the Markdown to the
/// `src` to emit (a data URI, normally); returning null drops the picture.
String markdownToHtml(String markdown, {String? Function(String path)? imageSrc}) {
  final lines = markdown.replaceAll('\r\n', '\n').split('\n');
  final out = StringBuffer();
  var i = 0;

  String inline(String s) {
    // Code spans first, so their contents are not read as emphasis.
    final spans = <String>[];
    var t = s.replaceAllMapped(RegExp(r'`([^`]+)`'), (m) {
      spans.add('<code>${escapeHtml(m[1]!)}</code>');
      return '\u0000${spans.length - 1}\u0000';
    });
    t = escapeHtml(t);
    t = t.replaceAllMapped(RegExp(r'!\[([^\]]*)\]\(([^)\s]+)[^)]*\)'), (m) {
      final src = imageSrc?.call(m[2]!.replaceAll('&amp;', '&'));
      return src == null ? '' : '<img src="$src" alt="${m[1]}">';
    });
    t = t.replaceAllMapped(RegExp(r'\[([^\]]+)\]\(([^)\s]+)\)'), (m) {
      final href = m[2]!;
      final safe = RegExp(r'^(https?:|mailto:|#|\.{0,2}/|[\w.-]+/)',
              caseSensitive: false)
          .hasMatch(href);
      return safe ? '<a href="$href">${m[1]}</a>' : m[1]!;
    });
    t = t.replaceAllMapped(
        RegExp(r'\*\*(.+?)\*\*|__(.+?)__'), (m) => '<b>${m[1] ?? m[2]}</b>');
    t = t.replaceAllMapped(RegExp(r'(?<![*\w])\*([^*\n]+)\*(?!\*)|(?<![_\w])_([^_\n]+)_(?![_\w])'),
        (m) => '<i>${m[1] ?? m[2]}</i>');
    t = t.replaceAllMapped(RegExp(r'~~(.+?)~~'), (m) => '<s>${m[1]}</s>');
    return t.replaceAllMapped(
        RegExp('\u0000(\\d+)\u0000'), (m) => spans[int.parse(m[1]!)]);
  }

  while (i < lines.length) {
    final line = lines[i];
    if (line.trim().isEmpty) {
      i++;
      continue;
    }
    final fence = openFence(line);
    if (fence != null) {
      final e = fenceEnd(lines, i, fence);
      final body = lines.sublist(i + 1, e.closed ? e.end - 1 : e.end);
      i = e.end;
      out.write('<pre><code>${escapeHtml(body.join('\n'))}</code></pre>');
      continue;
    }
    if (line.trim() == r'$$') {
      final buf = <String>[];
      i++;
      while (i < lines.length && lines[i].trim() != r'$$') {
        buf.add(lines[i++]);
      }
      i++;
      out.write('<p>${escapeHtml(buf.join('\n'))}</p>');
      continue;
    }
    final h = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(line);
    if (h != null) {
      final n = h[1]!.length;
      out.write('<h$n>${inline(h[2]!)}</h$n>');
      i++;
      continue;
    }
    if (RegExp(r'^\s*([-*_])(\s*\1){2,}\s*$').hasMatch(line)) {
      out.write('<hr>');
      i++;
      continue;
    }
    final table = parsePipeTable(lines, i);
    if (table != null) {
      i += table.consumed;
      out.write('<table border="1" cellspacing="0" cellpadding="4"><tr>');
      for (final c in table.table.header) {
        out.write('<th>${inline(c)}</th>');
      }
      out.write('</tr>');
      for (final r in table.table.rows) {
        out.write('<tr>');
        for (final c in r) {
          out.write('<td>${inline(c)}</td>');
        }
        out.write('</tr>');
      }
      out.write('</table>');
      continue;
    }
    if (line.startsWith('>')) {
      final buf = <String>[];
      while (i < lines.length && lines[i].startsWith('>')) {
        buf.add(lines[i++].replaceFirst(RegExp(r'^>\s?'), ''));
      }
      out.write('<blockquote>${inline(buf.join(' '))}</blockquote>');
      continue;
    }
    final li = RegExp(r'^(\s*)([-*+]|\d+[.)])\s+(.*)$').firstMatch(line);
    if (li != null) {
      final ordered = RegExp(r'\d').hasMatch(li[2]!);
      out.write(ordered ? '<ol>' : '<ul>');
      while (i < lines.length) {
        final m = RegExp(r'^(\s*)([-*+]|\d+[.)])\s+(.*)$').firstMatch(lines[i]);
        if (m == null) break;
        out.write('<li>${inline(m[3]!)}</li>');
        i++;
      }
      out.write(ordered ? '</ol>' : '</ul>');
      continue;
    }
    final buf = <String>[line];
    i++;
    while (i < lines.length &&
        lines[i].trim().isNotEmpty &&
        !startsNewBlock(lines[i]) &&
        !lines[i].trimLeft().startsWith('|')) {
      buf.add(lines[i++]);
    }
    out.write('<p>${buf.map(inline).join('<br>')}</p>');
  }
  return out.toString();
}
