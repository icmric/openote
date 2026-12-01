// The website's and README's pictures, taken from the real app shell.
//
// What each one shows and where it goes is docs/planning/screenshots.md. They
// come from the screenshot notebook alone, in a workspace of its own, so no
// other notebook's name can appear, and every release can take them again:
//
//     ONOTE_SITE_SHOTS=<folder to write to> \
//     ONOTE_SITE_NOTEBOOK=<packed .onote> flutter test test/site_screenshots_test.dart
//
// ONOTE_SITE_CLOUD may name an empty folder to stand for a cloud drive in the
// sync picture, so the path on screen is one worth showing.
//
// The notebook is a packed file with its pictures inside
// (pack_demo_notebook_test), or a workspace notebook with its folder beside it.
// Either way it is copied, and the original is never opened.
// Pdfium does not run under `flutter test` (support/pdfium.dart), so a PDF
// page is drawn from `pdf-pages/<hash>_<page>.png` beside the notebook.
// Skipped unless asked for.
import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/block_view.dart';
import 'package:openote/core/secret_store.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/media/pdf_pages.dart';
import 'package:openote/model/models.dart';
import 'package:openote/onenote/graph_auth.dart';
import 'package:openote/onenote/graph_client.dart';
import 'package:openote/spell/spell_checker.dart' show learnWord;
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/cloud_folders.dart';
import 'package:openote/sync/earlier_versions.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/theme/appearances.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/earlier_versions_dialog.dart';
import 'package:openote/ui/notebook_manager.dart';
import 'package:openote/ui/onenote_cloud_dialog.dart';
import 'package:openote/ui/onote_dialog.dart';

import 'support/sqlite.dart';
import 'support/wait.dart';

final String? _out = Platform.environment['ONOTE_SITE_SHOTS'];
final String? _from = Platform.environment['ONOTE_SITE_NOTEBOOK'];

const _size = Size(1440, 900);
const _ratio = 2.0;

Future<void> _loadFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  Future<void> file(String family, String path) async {
    final f = File(path);
    if (!f.existsSync()) return;
    final loader = FontLoader(family)
      ..addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
    await loader.load();
  }

  // What is drawn with no font named (a graph's numbers) takes the system's,
  // which under test is a face of solid squares.
  await file('FlutterTest', r'C:\Windows\Fonts\segoeui.ttf');
  await file('Segoe UI', r'C:\Windows\Fonts\segoeui.ttf');
  // The system faces the app falls back to for symbols.
  await file('Segoe UI Symbol', r'C:\Windows\Fonts\seguisym.ttf');
  await file('Cambria Math', r'C:\Windows\Fonts\cambria.ttc');
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    await file('MaterialIcons',
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  }
}

/// The `.onotebook` folder that sits beside a `.onote`.
String _beside(String onote) =>
    '${onote.substring(0, onote.length - '.onote'.length)}.onotebook';

void _copyFolder(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final e in from.listSync()) {
    final name = e.uri.pathSegments.lastWhere((x) => x.isNotEmpty);
    final target = '${to.path}${Platform.pathSeparator}$name';
    if (e is Directory) {
      _copyFolder(e, Directory(target));
    } else if (e is File) {
      e.copySync(target);
    }
  }
}

void main() {
  final enabled = _out != null && _from != null;
  var haveSqlite = false;
  setUpAll(() async {
    if (!enabled) return;
    haveSqlite = initSqliteForTests();
    await _loadFonts();
    // Words a student would have added to their dictionary.
    for (final w in ['OneNote', 'Ribosomes', 'ribosome']) {
      learnWord(w);
    }
    Directory(_out!).createSync(recursive: true);
  });

  /// The screenshot notebook, copied into an empty workspace.
  Future<AppState> open(WidgetTester t) async {
    late AppState app;
    late Repository repo;
    final tmp = Directory.systemTemp.createTempSync('onote_site_');
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await t.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final copy = '${tmp.path}${Platform.pathSeparator}First Year.onote';
      File(_from!).copySync(copy);
      for (final side in ['-wal', '-shm']) {
        final f = File('$_from$side');
        if (f.existsSync()) f.copySync('$copy$side');
      }
      final folder = Directory(_beside(_from!));
      if (folder.existsSync()) _copyFolder(folder, Directory(_beside(copy)));
      final ref = await repo.adoptWorkspaceNotebook(copy, title: 'First Year');
      app = AppState(repo)..notebookId = ref.id;
      app.systemLocale = () => const Locale('en', 'AU');
      app.markOnboardingSeen();
      app.reloadNodes();

      // The demo's old section group is not part of a student's notebook.
      for (final g
          in app.nodes.where((n) => n.kind == NodeKind.sectionGroup).toList()) {
        for (final s in app.nodes.where((n) => n.parentId == g.id).toList()) {
          app.moveSectionToGroup(s.id, null);
        }
        await app.deleteNode(g.id, record: false);
      }
      final start = app.nodes.firstWhere((n) => n.title == 'Start here');
      final biology = app.nodes.firstWhere((n) => n.title == 'Biology');
      app.reorderNode(start.id, biology.id, after: false, undoable: false);

      app.study.setExamDate(
          app.nodes.firstWhere((n) => n.title == 'Calculus').id,
          DateTime.now().add(const Duration(days: 21)));
    });
    final pages = Directory('${File(_from!).parent.path}/pdf-pages');
    if (pages.existsSync()) {
      for (final f in pages.listSync().whereType<File>()) {
        final name = f.uri.pathSegments.last.replaceAll('.png', '');
        final at = name.lastIndexOf('_');
        PdfPages.debugSeed('sha256:${name.substring(0, at)}',
            int.parse(name.substring(at + 1)), f.readAsBytesSync());
      }
    }
    return app;
  }

  Future<void> visit(WidgetTester t, AppState app, String title) async {
    final page = app.nodes
        .firstWhere((n) => n.kind == NodeKind.page && n.title == title);
    await t.runAsync(() => app.selectPage(page.id));
  }

  /// Let saves, timers and picture decoding finish.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 2; i++) {
      await t.pump(const Duration(milliseconds: 800));
      await t.pumpAndSettle();
    }
    for (final e in find.byType(Image).evaluate().toList()) {
      await t.runAsync(() => precacheImage((e.widget as Image).image, e));
    }
    await t.pumpAndSettle();
  }

  /// The spell-check button finishes its first look, so it isn't mid-spin.
  Future<void> checked(WidgetTester t, AppState app) async {
    await pumpUntil(t, () => !app.review.available || app.review.checked,
        what: 'the writing check');
    await settle(t);
  }

  Future<GlobalKey> mount(WidgetTester t, AppState app,
      {Brightness b = Brightness.light,
      OnoteAppearance? appearance,
      Size size = _size}) async {
    t.view.physicalSize = size * _ratio;
    t.view.devicePixelRatio = _ratio;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    final theme = appearance?.buildTheme();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      localeListResolutionCallback: onoteResolveLocale,
      locale: const Locale('en', 'AU'),
      theme: theme ?? onoteTheme(Brightness.light),
      darkTheme: theme ?? onoteTheme(Brightness.dark),
      themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(key: key, child: child),
      home: AppShell(app: app),
    ));
    await settle(t);
    await checked(t, app);
    return key;
  }

  Future<ui.Image> capture(WidgetTester t, GlobalKey key) async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image =
        (await t.runAsync(() => boundary.toImage(pixelRatio: _ratio)))!;
    // The status bar's engine badge is in debug builds only, which a test is
    // and a release isn't: painted out with the bar's own colour.
    final badge = find.ancestor(
        of: find.textContaining('Rust core'), matching: find.byType(Tooltip));
    if (badge.evaluate().isEmpty) return image;
    final r = t.getRect(badge.first).inflate(3);
    final pixels = (await t
        .runAsync(() => image.toByteData(format: ui.ImageByteFormat.rawRgba)))!;
    final at = ((r.center.dy * _ratio).round() * image.width +
            ((r.left - 4) * _ratio).round()) *
        4;
    final bar = Color.fromARGB(255, pixels.getUint8(at),
        pixels.getUint8(at + 1), pixels.getUint8(at + 2));
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..drawImage(image, Offset.zero, Paint());
    canvas.drawRect(
        Rect.fromLTRB(r.left * _ratio, r.top * _ratio, r.right * _ratio,
            r.bottom * _ratio),
        Paint()..color = bar);
    return (await t.runAsync(
        () => recorder.endRecording().toImage(image.width, image.height)))!;
  }

  Future<void> write(WidgetTester t, ui.Image image, String name) async {
    await t.runAsync(() async {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  /// The whole window, or just [crop] of it (in logical pixels).
  Future<void> save(WidgetTester t, GlobalKey key, String name,
      [Rect? crop]) async {
    var image = await capture(t, key);
    if (crop != null) {
      final r = crop.intersect(
          Offset.zero & Size(image.width / _ratio, image.height / _ratio));
      final from = Rect.fromLTRB(
          r.left * _ratio, r.top * _ratio, r.right * _ratio, r.bottom * _ratio);
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImageRect(image, from, Offset.zero & from.size,
          Paint()..filterQuality = FilterQuality.high);
      image = (await t.runAsync(() => recorder
          .endRecording()
          .toImage(from.width.round(), from.height.round())))!;
    }
    await write(t, image, name);
  }

  /// Every box on the page, with a margin.
  Rect boxes(WidgetTester t, [double pad = 16]) {
    Rect? all;
    for (final e in find.byType(BlockView).evaluate()) {
      final r = t.getRect(find.byElementPredicate((x) => x == e));
      all = all == null ? r : all.expandToInclude(r);
    }
    return all!.inflate(pad);
  }

  Rect dialogRect(WidgetTester t) => t.getRect(find
      .descendant(of: find.byType(Dialog).last, matching: find.byType(Material))
      .first);

  void shot(
      String name, Future<void> Function(WidgetTester t, Brightness b) body) {
    for (final b in Brightness.values) {
      testWidgets('$name ${b.name}', (t) async {
        if (!enabled) {
          return markTestSkipped(
              'set ONOTE_SITE_SHOTS and ONOTE_SITE_NOTEBOOK to render');
        }
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        // Tests draw shadows as black outlines unless told otherwise.
        debugDisableShadows = false;
        try {
          await body(t, b);
        } finally {
          debugDisableShadows = true;
        }
      });
    }
  }

  shot('1 hero', (t, b) async {
    final app = await open(t);
    await visit(t, app, 'Cell structure');
    final key = await mount(t, app, b: b);
    await save(t, key, '01-hero-${b.name}');
    app.cancelPendingSave();
  });

  shot('2 earlier versions', (t, b) async {
    final app = await open(t);
    await visit(t, app, 'Cell structure');
    final pid = app.pageId!;
    final view = await t.runAsync(() async {
      // The page as it is goes into the history, then today's edits.
      final data = app.readPage(pid);
      app.importPage(app.notebookId!, pid, data.blocks, data.props);
      final log = OpLogStore(Directory(app.notebookLogDir(app.notebookId!)!));
      final cut = VersionCut.of(log.readAll().last);
      final notes = app.blocks.firstWhere((x) =>
          x.type == BlockType.text &&
          '${x.content['text']}'.startsWith('## What each part'));
      notes.content['text'] = '## What each part does\n'
          '- **Nucleus** holds the DNA\n'
          '- **Mitochondria** make energy';
      notes.updatedAt = nowMs();
      app.blocks.removeWhere((x) => x.type == BlockType.math);
      app.markDirty();
      await app.flushSave();
      return app.earlierVersion(pid, cut);
    });
    final key = await mount(t, app, b: b);
    final now = DateTime.now();
    final y = DateTime(now.year, now.month, now.day - 1, 14, 15);
    VersionPoint at(DateTime start, int minutes) => VersionPoint(
        startMs: start.millisecondsSinceEpoch,
        endMs: start.add(Duration(minutes: minutes)).millisecondsSinceEpoch,
        devices: [app.localDeviceId()],
        cut: view!.cut,
        pages: 1,
        made: false);
    final shell = t.element(find.byType(AppShell));
    unawaited(showOnoteDialog<void>(
      context: shell,
      builder: (_) => EarlierVersionsWindow(
        app: app,
        node: app.node(pid)!,
        messenger: ScaffoldMessenger.of(shell),
        debugList: VersionList([
          at(y, 45),
          at(y.subtract(const Duration(hours: 5)), 40),
          at(y.subtract(const Duration(days: 4)), 85),
        ]),
        debugView: view,
      ),
    ));
    await settle(t);
    // One box's own menu, to show a single change coming back.
    final removed = find.descendant(
        of: find.byType(EarlierVersionsWindow),
        matching: find.textContaining('Golgi body', findRichText: true));
    if (removed.evaluate().isNotEmpty) {
      await t.tapAt(t.getCenter(removed.first), buttons: kSecondaryButton);
      await settle(t);
    }
    await save(
        t, key, '02-earlier-versions-${b.name}', dialogRect(t).inflate(16));
    app.cancelPendingSave();
  });

  shot('3 maths', (t, b) async {
    final app = await open(t);
    await visit(t, app, 'Integration');
    final key = await mount(t, app, b: b);
    app.select(app.blocks.firstWhere((x) => x.type == BlockType.math).id,
        edit: true);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await save(t, key, '03-maths-${b.name}', boxes(t));
    app.cancelPendingSave();
  });

  shot('4 code', (t, b) async {
    final app = await open(t);
    await visit(t, app, 'Pendulum lab');
    final key = await mount(t, app, b: b);
    await save(t, key, '04-code-${b.name}', boxes(t));
    app.cancelPendingSave();
  });

  shot('6 flashcards', (t, b) async {
    final app = await open(t);
    await visit(t, app, 'Cell structure');
    app.toggleStudyPanel();
    final key = await mount(t, app, b: b);
    final study = find.text(app.strings.studyReview);
    if (study.evaluate().isNotEmpty) {
      await t.tap(study.first);
      await settle(t);
    }
    await save(t, key, '06-flashcards-${b.name}');
    app.cancelPendingSave();
  });

  shot('7 board and planner', (t, b) async {
    final app = await open(t);
    await visit(t, app, 'Assessment plan');
    app.togglePlannerPanel();
    final key = await mount(t, app, b: b);
    await save(t, key, '07-board-planner-${b.name}');
    app.cancelPendingSave();
  });

  shot('8 pen', (t, b) async {
    final app = await open(t);
    await visit(t, app, 'Welcome to Openote');
    final key = await mount(t, app, b: b);
    await t.tap(find.text(app.strings.barTabDraw).first);
    await settle(t);
    await t.tap(find.text('Pen').first);
    await settle(t);
    await save(t, key, '08-pen-${b.name}');
    app.cancelPendingSave();
  });

  shot('9 onenote import', (t, b) async {
    SecretStore.debugBackend = {'onenote.graph.refresh': 'GOOD'};
    GraphAuth.debugTokenEndpoint =
        (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
    GraphClient.debugFetch = (url) async => (
          200,
          '{"value":[{"id":"nb1","displayName":"Biology"},'
              '{"id":"nb2","displayName":"Calculus"},'
              '{"id":"nb3","displayName":"Physics"},'
              '{"id":"nb4","displayName":"High school"}]}',
          <String, String>{}
        );
    addTearDown(() {
      SecretStore.debugBackend = null;
      GraphAuth.debugTokenEndpoint = null;
      GraphClient.debugFetch = null;
    });
    final app = await open(t);
    await visit(t, app, 'Cell structure');
    final key = await mount(t, app, b: b);
    unawaited(showOneNoteCloudDialog(t.element(find.byType(AppShell)), app));
    await settle(t);
    await t.tap(find.textContaining(app.strings.oneNoteCloudContinue));
    await settle(t);
    for (final name in ['Biology', 'Calculus', 'Physics']) {
      await t.tap(find
          .descendant(of: find.byType(Dialog), matching: find.text(name))
          .first);
    }
    await settle(t);
    await save(
        t, key, '09-onenote-import-${b.name}', dialogRect(t).inflate(16));
    app.cancelPendingSave();
  });

  shot('10 your folder', (t, b) async {
    final app = await open(t);
    await visit(t, app, 'Cell structure');
    final named = Platform.environment['ONOTE_SITE_CLOUD'];
    final drive = named != null
        ? Directory(named)
        : Directory.systemTemp.createTempSync('onote_site_drive_');
    final folder = Directory('${drive.path}${Platform.pathSeparator}Openote');
    addTearDown(() {
      debugCloudFolders = null;
      try {
        (named != null ? folder : drive).deleteSync(recursive: true);
      } catch (_) {}
    });
    debugCloudFolders = [
      CloudFolder(
          name: 'Google Drive', path: drive.path, kind: CloudKind.googleDrive)
    ];
    await t.runAsync(() async {
      folder.createSync(recursive: true);
      await app.moveNotebookToFolder(app.notebookId!, folder.path);
      app.setBackupOnThisDevice(app.notebookId!, true);
    });
    final key = await mount(t, app, b: b, size: const Size(1440, 1100));
    unawaited(showNotebookManager(t.element(find.byType(AppShell)), app,
        focusId: app.notebookId));
    await settle(t);
    await t.tap(find.text(app.strings.nbdSpaceTitle));
    // The sizes are measured on the real disk.
    await pumpUntil(
        t, () => find.text(app.strings.nbdSpaceKeep).evaluate().isNotEmpty,
        what: 'the notebook sizes');
    await settle(t);
    await save(t, key, '10-notebook-${b.name}', dialogRect(t).inflate(16));
    app.cancelPendingSave();
  });

  testWidgets('11 themes', (t) async {
    if (!enabled) {
      return markTestSkipped(
          'set ONOTE_SITE_SHOTS and ONOTE_SITE_NOTEBOOK to render');
    }
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    final slices = <ui.Image>[];
    for (final id in [
      'light',
      'night-ink',
      'midnight',
      'high-contrast-light'
    ]) {
      final a = appearances.firstWhere((x) => x.id == id);
      final app = await open(t);
      // A page of text, a table and code, where each look shows.
      await visit(t, app, 'Pendulum lab');
      final key = await mount(t, app, b: a.brightness, appearance: a);
      slices.add(await capture(t, key));
      app.cancelPendingSave();
      await t.pumpWidget(const SizedBox());
    }
    final w = slices.first.width.toDouble(), h = slices.first.height.toDouble();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const lean = 150.0 * _ratio;
    double edge(int i) => w * i / slices.length;
    for (var i = 0; i < slices.length; i++) {
      final left = i == 0 ? -lean : edge(i);
      final right = i == slices.length - 1 ? w + lean : edge(i + 1);
      canvas.save();
      canvas.clipPath(Path()
        ..moveTo(left + lean, 0)
        ..lineTo(right + lean, 0)
        ..lineTo(right - lean, h)
        ..lineTo(left - lean, h)
        ..close());
      canvas.drawImage(slices[i], Offset.zero, Paint());
      canvas.restore();
    }
    final image = (await t.runAsync(
        () => recorder.endRecording().toImage(w.round(), h.round())))!;
    await write(t, image, '11-themes');
    debugDisableShadows = true;
  });
}
