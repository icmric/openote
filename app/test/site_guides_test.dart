// The website's guides (docs/server/17 §5): every page complete, nothing
// loaded from another site, and every button name a guide puts in bold is one
// the app really shows, so a renamed button cannot leave a guide behind.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final dir = Directory('../site/guides');
  final pages = dir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.html'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final arb = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map;
  // Each of the app's English texts, with a {placeholder} standing for any
  // name (*Connected to “My notes”*).
  final appWords = [
    for (final e in arb.entries)
      if (!e.key.toString().startsWith('@') && e.value is String)
        RegExp(
            '^${(e.value as String).split(RegExp(r'\{\w+\}')).map(RegExp.escape).join('.+')}\$')
  ];

  test('the pages are the ones tools/build_guides.py makes from docs/website',
      () async {
    // The guides are written in docs/website and built into site/guides, so
    // a hand edit to a built page, or a source changed without building,
    // shows here. Skipped where Python (with Pillow) isn't on the path.
    for (final py in ['python3', 'python']) {
      try {
        final r = await Process.run(py, ['../tools/build_guides.py', '--check']);
        if (r.exitCode == 0) return;
        if ('${r.stderr}'.contains('No module named')) {
          markTestSkipped('Pillow is not installed');
          return;
        }
        fail('${r.stdout}${r.stderr}');
      } on ProcessException {
        continue;
      }
    }
    markTestSkipped('Python is not installed');
  });

  test('there are guides', () => expect(pages.length, greaterThan(3)));

  for (final f in pages) {
    final name = f.uri.pathSegments.last;
    final html = f.readAsStringSync();

    test('$name: a title, a description, a canonical address and one h1', () {
      expect(RegExp(r'<title>[^<]{10,}</title>').hasMatch(html), isTrue);
      final desc = RegExp(r'<meta name="description" content="([^"]+)"')
          .firstMatch(html);
      expect(desc, isNotNull);
      // Long enough to say something, short enough to show in a search.
      expect(desc![1]!.length, inInclusiveRange(50, 170), reason: desc[1]);
      final slug = name == 'index.html' ? '' : name.replaceAll('.html', '');
      expect(
          html,
          contains(
              '<link rel="canonical" href="https://openote.org/guides/$slug">'));
      expect(RegExp('<h1[ >]').allMatches(html).length, 1);
      expect(html, contains('<html lang="en-AU">'));
    });

    test('$name: every picture has words and a size, and is on this site', () {
      for (final m in RegExp(r'<img [^>]*>').allMatches(html)) {
        final img = m[0]!;
        expect(img, contains('alt="'), reason: img);
        expect(RegExp(r'width="\d+" height="\d+"').hasMatch(img), isTrue,
            reason: img);
        final src = RegExp(r'src="([^"]+)"').firstMatch(img)![1]!;
        expect(src.startsWith('/') || src.startsWith('data:'), isTrue,
            reason: src);
        if (src.startsWith('/')) {
          expect(File('../site$src').existsSync(), isTrue, reason: src);
        }
      }
    });

    test('$name: nothing is loaded from another site', () {
      // Links to other sites are fine; anything the page itself loads is not.
      for (final m in RegExp(r'<(link|script|img|source|iframe)\b[^>]*>')
          .allMatches(html)) {
        final tag = m[0]!;
        if (tag.contains('rel="canonical"')) continue;
        for (final u in RegExp(r'(?:src|href|srcset)="([^"]+)"')
            .allMatches(tag)
            .map((x) => x[1]!)) {
          expect(u.startsWith('http'), isFalse, reason: tag);
        }
      }
    });

    test('$name: every link inside the site goes to a page that exists', () {
      for (final m in RegExp(r'href="(/[^"#]*)').allMatches(html)) {
        var p = m[1]!;
        if (p == '/' || p.startsWith('/#')) continue;
        if (p.endsWith('/')) p = '${p}index.html';
        final file = p.contains('.') ? '../site$p' : '../site$p.html';
        expect(File(file).existsSync(), isTrue, reason: p);
      }
    });

    test('$name: every button or screen name in bold is the app’s own', () {
      for (final m
          in RegExp(r'<span class="ui">([^<]+)</span>').allMatches(html)) {
        final w = m[1]!;
        // stays-english: a company's name, shown as it is in the app
        if (w == 'Cloudflare') continue;
        expect(appWords.any((r) => r.hasMatch(w)), isTrue,
            reason: '“$w” in $name is not a word the app shows');
      }
    });
  }
}
