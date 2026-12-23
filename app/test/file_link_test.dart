// Links in notes to files and folders on this device (issue #117). Note text is
// untrusted, so most of this is about what is refused.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/core/file_link.dart';
import 'package:openote/core/platform_open.dart';
import 'package:openote/editor/live_markdown_controller.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/markdown/md_render.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/link_dialog.dart';

void main() {
  FileLink? win(String url) => FileLink.parse(url, windows: true);
  FileLink? nix(String url) => FileLink.parse(url, windows: false);

  group('what may be named', () {
    test('a path on a drive, there and back', () {
      const path = r'D:\Uni\Slides (2026)\week 1 – é 100%.pdf';
      final link = FileLink.ofPath(path, windows: true)!;
      expect(link.url, isNot(matches(r'[\s()]')),
          reason: 'the link grammar ends an address there');
      expect(win(link.url)!.path, path);
      expect(link.name, 'week 1 – é 100%.pdf');
      expect(link.folder, r'D:\Uni\Slides (2026)');
      expect(nix(FileLink.ofPath('/home/me/a b.pdf', windows: false)!.url)!.path,
          '/home/me/a b.pdf');
    });

    test('never another computer', () {
      for (final url in [
        'file://evil.example/share/week1.pdf',
        'file:////evil.example/share/week1.pdf',
        'file://///evil.example/share/week1.pdf',
        'file:///%5C%5Cevil.example/share/week1.pdf',
        'file:///%2F%2Fevil.example/share/week1.pdf',
        'file:///%5C%5C%3F%5CUNC%5Cevil.example%5Cshare',
        'file:///%5C%5C.%5CC:%5Cx',
        r'file:\\evil.example\share\x',
      ]) {
        expect(win(url), isNull, reason: url);
        expect(nix(url)?.path.startsWith('//') ?? false, isFalse, reason: url);
      }
      expect(FileLink.ofPath(r'\\server\share\a.pdf', windows: true), isNull);
    });

    test('a link from another kind of device says what is missing', () {
      expect(FileLink.nameElsewhere('file:///home/sam/week1.pdf'), 'week1.pdf');
      expect(FileLink.nameElsewhere('file:///D:/Uni/week1.pdf'), 'week1.pdf');
      expect(FileLink.nameElsewhere('file://evil.example/a.pdf'), isNull);
    });

    test('nothing malformed', () {
      for (final url in [
        'file:///D:/a.pdf%00.exe',
        'file:///D:/a.txt:hidden.exe',
        'file:///D:relative',
        'file:///D:/a.pdf?x=1',
        'https://example.com/a.pdf',
        'javascript:alert(1)',
        '',
      ]) {
        expect(win(url), isNull, reason: url);
      }
    });

    test('a file link is not opened by the ordinary link opener', () {
      expect(PlatformOpen.isOpenableUrl('file:///D:/a.pdf'), isFalse);
    });
  });

  group('on this device', () {
    late Directory tmp;
    final opened = <String>[];
    setUp(() {
      tmp = Directory.systemTemp.createTempSync('onote_filelink_');
      opened.clear();
      PlatformOpen.debugHandOff = (t) async {
        opened.add(t);
        return true;
      };
    });
    tearDown(() {
      PlatformOpen.debugHandOff = null;
      tmp.deleteSync(recursive: true);
    });

    String make(String name) =>
        (File(p.join(tmp.path, name))..writeAsStringSync('x')).path;
    FileLink link(String path) =>
        FileLink.ofPath(path, windows: Platform.isWindows)!;

    test('programs and scripts are never opened', () async {
      for (final n in [
        'a.exe', 'a.BAT', 'a.lnk', 'a.ps1', 'a.py', 'a.chm', 'a.sh', //
        'a.desktop', 'a.iso', 'week1.pdf.exe', 'a.settingcontent-ms',
      ]) {
        final l = link(make(n));
        expect(l.look(), FileLinkState.runs, reason: n);
        expect(await l.open(), isFalse, reason: n);
      }
      // The same whether or not it is here, so the answer gives nothing away.
      expect(link(p.join(tmp.path, 'gone.exe')).look(), FileLinkState.runs);
      // A Mac app is a folder.
      final app = Directory(p.join(tmp.path, 'Tool.app'))..createSync();
      expect(link(app.path).look(), FileLinkState.runs);
      expect(opened, isEmpty);
    });

    test('Windows drops the dots and spaces that hide an extension', () {
      expect(PlatformOpen.isExecutableName('a.exe.'), isTrue);
      expect(PlatformOpen.isExecutableName('a.exe . .'), isTrue);
      expect(
          FileLink.ofPath(r'D:\x\Slides.{645FF040-5081-101B-9F08-00AA002F954E}',
                  windows: true)!
              .look(),
          FileLinkState.runs);
    });

    test('a shortcut to a program, or a program with no extension', () async {
      if (Platform.isWindows) return;
      final script = make('run.sh');
      final alias = Link(p.join(tmp.path, 'week1.pdf'))..createSync(script);
      expect(link(alias.path).look(), FileLinkState.runs);
      final bare = make('README');
      expect(link(bare).look(), FileLinkState.file);
      Process.runSync('chmod', ['+x', bare]);
      expect(link(bare).look(), FileLinkState.runs);
    });

    test('a file, a folder, and one that is not here', () async {
      final f = link(make('week1.pdf'));
      expect(f.look(), FileLinkState.file);
      expect(await f.open(), isTrue);
      expect(link(tmp.path).look(), FileLinkState.folder);
      File(f.path).deleteSync();
      expect(f.look(), FileLinkState.missing);
      expect(await f.open(), isFalse, reason: 'looked at again on opening');
      expect(opened, [f.path]);
    });

    Future<void> note(WidgetTester t, String text) async {
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        home: Scaffold(body: MarkdownView(
            text: text, baseStyle: const TextStyle(fontSize: 14))),
      ));
      await t.pumpAndSettle();
    }

    // The test's own platform, so `supported` is what a real app says.
    final here = TargetPlatformVariant.only(switch (Platform.operatingSystem) {
      'windows' => TargetPlatform.windows,
      'macos' => TargetPlatform.macOS,
      _ => TargetPlatform.linux,
    });

    testWidgets('a click asks, and only Open opens it', (t) async {
      final f = link(make('week1.pdf'));
      await note(t, 'See [slides](${f.url}) now');
      for (final answer in ['Cancel', 'Open']) {
        await t.tap(find.textContaining('slides'));
        await t.pumpAndSettle();
        expect(find.text('Open “week1.pdf”?'), findsOneWidget);
        expect(find.text('From ${f.folder} on this device'), findsOneWidget);
        expect(opened, isEmpty);
        await t.tap(find.text(answer));
        await t.pumpAndSettle();
      }
      expect(opened, [f.path]);
    }, variant: here);

    testWidgets('a program is refused without a question', (t) async {
      final f = link(make('week1.exe'));
      await note(t, '[slides](${f.url})');
      await t.tap(find.textContaining('slides'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Links can’t open programs or scripts.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(opened, isEmpty);
      await t.pump(const Duration(seconds: 6));
    }, variant: here);

    testWidgets('editing one shows the path, which cannot be typed over',
        (t) async {
      final f = link(make('week1.pdf'));
      LinkChoice? got;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () async => got = await showLinkDialog(c,
                  label: 'slides', target: f.url),
              child: const Text('go'),
            ),
          ),
        ),
      ));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      expect(find.text(f.path), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget, reason: 'the words');
      await t.tap(find.text('Update'));
      await t.pumpAndSettle();
      expect(got!.target, f.url);

      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.close));
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));
      // Typing a path does not make a link.
      await t.enterText(
          find.byType(TextField).last, FileLink.ofPath(tmp.path)!.url);
      await t.tap(find.text('Update'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    }, variant: here);
  });

  test('an address that is already encoded is not encoded again', () {
    expect(encodeLinkTarget('https://x.test/a%20b'), 'https://x.test/a%20b');
    expect(encodeLinkTarget('https://x.test/100%'), 'https://x.test/100%25');
  });
}
