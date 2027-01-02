// The UI screenshot harness — renders the real app shell to PNGs.
//
// This exists because the 2026-08 UI review found that every layout defect the
// app had shipped was invisible to state tests and to reading the code; the
// review was only possible once the shell could be *looked at*. The harness
// renders real states (a seeded notebook, panels open, light and dark) at a
// real desktop size with the real bundled fonts, and writes PNGs to
// `test/goldens/`.
//
// **Not a golden test.** Font rasterisation differs per machine, so committed
// goldens would fail everywhere but the machine that made them. The images are
// review artifacts, not assertions — `test/goldens/` is gitignored, and the
// suite is skipped unless explicitly asked for:
//
//     ONOTE_SCREENSHOTS=1 flutter test test/ui_screenshots_test.dart --update-goldens
//
// **Load every bundled face here.** A face the harness does not load renders
// as tofu, and tofu is easy to misread as a UI defect — the first review of
// these images recorded the study panel's mono keyboard hints ("Ctrl+3") as
// skeleton placeholder bars, which they never were. Math symbols (∧ ∨) still
// box because they come from the *OS* fallback chain (`onoteFontFallback`),
// which no test environment has. That one is a known artifact, not an app bug.
import 'package:openote/state/chart_ops.dart';
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/chart.dart';
import 'dart:async' show Completer, unawaited;
import 'dart:convert' show jsonEncode;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'dart:ui' show CheckedState, Tristate;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:path/path.dart' as p;
import 'package:openote/core/file_link.dart';
import 'package:openote/editor/code_language_picker.dart';
import 'package:openote/store/free_space.dart';
import 'package:openote/onenote/graph_client.dart';
import 'package:openote/onenote/graph_auth.dart';
import 'package:openote/onenote/graph_problem.dart';
import 'package:openote/onenote/link_browser.dart';
import 'package:openote/onenote/share_files.dart';
import 'package:openote/core/secret_store.dart';
import 'package:openote/features.dart';
import 'package:openote/ui/dock_layout.dart';
import 'package:openote/ui/export_dialog.dart';
import 'package:openote/ui/file_link_dialog.dart';
import 'package:openote/ui/first_close_note.dart';
import 'package:openote/ui/link_dialog.dart';
import 'package:openote/ui/backups_dialog.dart' show showBackupsOf;
import 'package:openote/ui/largest_files_dialog.dart' show showLargestFilesWith, LargestFilesHooks;
import 'package:openote/store/largest_files.dart';
import 'package:openote/store/space_scan.dart';
import 'package:openote/ui/onenote_cloud_dialog.dart';
import 'package:openote/ui/new_notebook_dialog.dart';
import 'package:openote/ui/class_found_dialog.dart';
import 'package:openote/ui/send_class_dialog.dart';
import 'package:openote/ui/save_layout_dialog.dart';
import 'package:openote/onenote/class_notebook.dart';
import 'package:openote/ui/merge_dialog.dart';
import 'package:openote/ui/two_versions_dialog.dart';
import 'package:openote/sync/version_choices.dart';
import 'package:openote/sync/pending_server.dart';
import 'package:openote/ui/recover_server_dialog.dart';
import 'package:openote/core/onote_text.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/model/handin_view.dart';
import 'package:openote/model/feedback_records.dart';
import 'package:openote/model/tags.dart';
import 'package:openote/editor/text_block_view.dart';
import 'package:openote/export/import_job.dart';
import 'package:openote/export/import_status.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/class_sidebar.dart';
import 'package:openote/ui/icon_colour_panel.dart';
import 'package:openote/ui/sidebar.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/earlier_versions.dart';
import 'package:openote/sync/mirrors.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/theme/appearances.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/diagram/mermaid.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/diagram_walk.dart';
import 'package:openote/diagram/diagram_file.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/state/diagram_blocks.dart' show isPlaced;
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/ui/diagram_picker.dart';
import 'package:openote/ui/flow_choices.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/device_class.dart' show debugTouchPlatform;
import 'package:openote/ui/earlier_versions_dialog.dart';
import 'package:openote/ui/onote_dialog.dart';
import 'package:openote/ui/notebook_manager.dart';
import 'package:openote/ui/onboarding.dart';
import 'package:openote/ui/join_git_dialog.dart';
import 'package:openote/ui/join_server_dialog.dart';
import 'package:openote/ui/move_to_server_dialog.dart';
import 'package:openote/ui/server_browser_section.dart';
import 'package:openote/ui/server_signin_dialog.dart';
import 'package:openote/ui/share_dialog.dart';
import 'package:openote/ui/server_roles.dart';
import 'package:openote/sync/server_audit.dart';
import 'package:openote/ui/server_activity_dialog.dart';
import 'package:openote/ui/server_mail_dialog.dart';
import 'package:openote/ui/server_people_dialog.dart';
import 'package:openote/ui/server_backups_dialog.dart';
import 'package:openote/ui/server_updates_dialog.dart';
import 'package:openote/ui/change_address_dialog.dart';
import 'package:openote/ui/server_notebooks.dart';
import 'package:openote/ui/server_collections.dart';
import 'package:openote/ui/server_window.dart';
import 'package:openote/ui/server_add_menu.dart' show showRecoverChoiceDialog;
import 'package:openote/ui/server_overview_page.dart' show OverviewFacts;
import 'package:openote/ui/servers_dialog.dart';
import 'package:openote/ui/setup_server_dialog.dart';
import 'package:openote/sync/server_blocks.dart';
import 'package:openote/sync/server_sharing.dart';
import 'package:openote/ui/open_notebook.dart';
import 'package:openote/ui/open_notice_dialog.dart';
import 'package:openote/ui/phone_shell.dart';
import 'package:openote/ui/protect_dialog.dart';
import 'package:openote/ui/search_results.dart';
import 'package:openote/ui/settings_dialog.dart';
import 'package:openote/ui/ui_scale_host.dart';

import 'support/fake_server_account.dart';
import 'support/fonts.dart';
import 'support/sqlite.dart';
import 'support/wait.dart';
import 'package:openote/sync/server_presence.dart';
import 'package:openote/state/own_devices_state.dart' show SignedOut;
import 'package:openote/sync/own_devices.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/ui/add_device_dialog.dart';
import 'package:openote/ui/your_devices_dialog.dart';
import 'package:openote/ui/page_list.dart';
import 'package:openote/core/system_fonts.dart';
import 'package:openote/ui/font_picker.dart';

final bool _enabled = Platform.environment['ONOTE_SCREENSHOTS'] == '1';

Future<void> _loadFonts() => loadTestFonts();

/// The open notebook's latest change: a version to come back to.
VersionCut _lastChange(AppState app) => VersionCut.of(
    OpLogStore(Directory(app.notebookLogDir(app.notebookId!)!)).readAll().last);

/// A list of times for a screenshot: the version at [cut] yesterday, and two
/// older ones, so the list looks as it would after a few days' work.
VersionList _fakeTimes(AppState app, VersionCut cut) {
  final now = DateTime.now();
  final y = DateTime(now.year, now.month, now.day - 1, 14, 15);
  VersionPoint at(DateTime start, int minutes, {bool made = false}) =>
      VersionPoint(
          startMs: start.millisecondsSinceEpoch,
          endMs: start.add(Duration(minutes: minutes)).millisecondsSinceEpoch,
          devices: [app.localDeviceId()],
          cut: cut,
          pages: 2,
          made: made);
  return VersionList([
    at(y, 45),
    at(y.subtract(const Duration(hours: 5)), 40),
    at(y.subtract(const Duration(days: 4)), 85, made: true),
  ]);
}

/// The chart on the design board: getting ready on the day of an exam.
List<Block> _morning() {
  Block shape(String id, FlowShape k, double x, double y, String text) =>
      Block(
          id: id,
          type: BlockType.shape,
          x: x,
          y: y,
          w: k.size.width,
          h: k.size.height,
          content: {
            'shape': k.wire,
            'text': text,
            'color': k.color,
          });
  Block arrow(String from, String to, {String text = '', String? side}) =>
      Block(type: BlockType.connector, x: 0, y: 0, content: {
        'from': {'id': from, 'x': 0, 'y': 0, if (side != null) 'side': side},
        'to': {'id': to, 'x': 0, 'y': 0},
        'text': text,
      });
  return [
    shape('alarm', FlowShape.start, 315, 130, 'Alarm rings'),
    shape('exam', FlowShape.decision, 300, 226, 'Exam today?'),
    shape('snooze', FlowShape.step, 555, 251, 'Snooze'),
    shape('pack', FlowShape.step, 315, 382, 'Pack calculator'),
    shape('room', FlowShape.io, 311, 486, 'Check the room'),
    shape('go', FlowShape.start, 315, 590, 'Go to exam'),
    shape('doc', FlowShape.document, 555, 382, 'Seat list'),
    shape('db', FlowShape.data, 570, 500, 'Results'),
    shape('sub', FlowShape.sub, 760, 390, 'Getting dressed'),
    shape('jump', FlowShape.jump, 800, 510, 'A'),
    arrow('alarm', 'exam'),
    arrow('exam', 'snooze', text: 'No'),
    arrow('snooze', 'alarm', side: 'top'),
    arrow('exam', 'pack', text: 'Yes'),
    arrow('pack', 'room'),
    arrow('room', 'go'),
    arrow('room', 'doc'),
  ];
}

/// Pages to choose from, under two sections.
final List<PageChoice> _somePages = [
  for (final (i, (section, title)) in const [
    ('Lectures', 'Week 1'),
    ('Lectures', 'Week 2'),
    ('Lectures', 'Week 3'),
    ('Labs', 'Pendulum'),
    ('Labs', 'Circuits'),
  ].indexed)
    (
      id: '$i',
      title: title,
      section: section,
      level: title == 'Week 2' ? 1 : 0,
      locked: title == 'Pendulum',
      here: false
    ),
];

Future<void> _showLargestFilesMadeUp(
    BuildContext c, bool Function(LargestRow) open) async {
      String h(int n) => n.toRadixString(16).padLeft(64, '0');
      final nodes = {
        's1': const SpaceNode(id: 's1', kind: 'section', title: 'Linear algebra'),
        's2': const SpaceNode(id: 's2', kind: 'section', title: 'Physics'),
        'p1': const SpaceNode(
            id: 'p1', kind: 'page', title: 'Lecture slides week 2', parentId: 's1'),
        'p2': const SpaceNode(
            id: 'p2', kind: 'page', title: 'Lab photos', parentId: 's2'),
        'p3': const SpaceNode(
            id: 'p3', kind: 'page', title: 'Revision map', parentId: 's1'),
        'p4': const SpaceNode(
            id: 'p4', kind: 'page', title: 'Old', parentId: 's1', deleted: true),
      };
      final entries = [
        BlobEntry(h(1), 39171110, SpaceKind.pdf),
        BlobEntry(h(2), 21863220, SpaceKind.pdf),
        for (var i = 0; i < 6; i++) BlobEntry(h(10 + i), 1100000, SpaceKind.picture),
        for (var i = 0; i < 40; i++) BlobEntry(h(100 + i), 90000, SpaceKind.drawing),
        BlobEntry(h(300), 800000, SpaceKind.picture),
        BlobEntry(h(301), 120000, SpaceKind.other),
      ];
      final refs = <String, Set<String>>{
        h(1): {'p1'},
        h(2): {'p1'},
        for (var i = 0; i < 6; i++) h(10 + i): {'p2'},
        for (var i = 0; i < 4; i++) h(100 + i): {'p3'},
        h(300): {'p4'},
      };
      // Older saves of the Revision map's drawings, found in the logs.
      final earlierPage = {for (var i = 4; i < 20; i++) h(100 + i): 'p3'};
      unawaited(showLargestFilesWith(c,
          load: () async => buildLargestFiles(
              entries: entries,
              refs: refs,
              nodes: nodes,
              earlierPage: earlierPage),
          onOpenPage: (_) async {},
          startOpen: open,
          hooks: LargestFilesHooks(
            canDelete: true,
            shared: true,
            onServer: true,
            plan: (_) => const FileDeletePlan(
                hashes: [],
                bytes: 0,
                pages: 0,
                pageNames: [],
                refusedPages: [],
                refusedHashes: {}),
            run: (_) async => const FileDeleteResult(
                deleted: 0, freed: 0, pages: 0),
            earlierSaves: () async => const {},
            onGoTo: (_, __) async {},
            onOpenBin: () async {},
          )));
}

/// The OneNote window with a link pasted and the import under way.
Future<void> _linkShot(WidgetTester t, AppState app, BuildContext c,
    {required bool stops}) async {
  debugLinkSession = () => _ShotLink(stops);
  addTearDown(() => debugLinkSession = null);
  unawaited(showOneNoteCloudDialog(c, app));
  await t.pumpAndSettle();
  await t.enterText(find.byKey(const ValueKey('onenote-link')),
      'https://x.sharepoint.com/:o:/g/a/b');
  await t.tap(find.byKey(const ValueKey('onenote-link-go')));
  await t.pump(const Duration(milliseconds: 100));
}

class _ShotLink implements PublicLinkSession {
  _ShotLink(this.stops);
  final bool stops;

  @override
  Future<PublicNotebook> open(Uri link,
      {PublicLinkStageCallback? onStage}) async {
    if (stops) throw ShareFilesException(GraphProblem.linkStalled);
    onStage?.call(PublicLinkStage.downloading,
        done: 13,
        total: 26,
        bytes: 96 * 1024 * 1024,
        totalBytes: 177 * 1024 * 1024);
    return Completer<PublicNotebook>().future;
  }

  @override
  Future<void> download(PublicNotebook nb, Directory into,
      {void Function(int done, int total)? onProgress,
      void Function(ShareFile file, File saved)? onFile,
      void Function(int bytes)? onBytes}) async {}

  @override
  Future<void> close() async {}
}

void main() {
  var haveSqlite = false;
  setUpAll(() async {
    if (!_enabled) return;
    haveSqlite = initSqliteForTests();
    await _loadFonts();
  });

  /// A believable student notebook: three pages, tags, a due date, an exam.
  /// [more] are extra empty notebooks, made here with the rest because a
  /// notebook made after the app is on screen waits on a save the test's
  /// clock never lets finish.
  Future<AppState> seed(WidgetTester tester,
      {List<String> more = const []}) async {
    late AppState app;
    late Repository repo;
    final tmp = Directory.systemTemp.createTempSync('onote_shot_');
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await tester.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Discrete Maths');
      for (final m in more) {
        await repo.createNotebook(m);
      }
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
      var pos = 0;
      TreeNode page(String title) => app.importNode(
          nb.id,
          TreeNode(
              kind: NodeKind.page,
              parentId: section,
              title: title,
              position: 'a${(++pos).toString().padLeft(3, '0')}'));
      final p1 = page('Week 1 — Propositional logic');
      page('Week 2 — Predicates and quantifiers');
      page('Week 3 — Proof techniques');
      final b1 = Block(type: BlockType.text, x: 40, y: 100, w: 520, content: {
        'text': '# Propositional logic\n'
            'A proposition is a statement that is either true or false.\n\n'
            '- Conjunction: p ∧ q\n'
            '- Disjunction: p ∨ q\n'
            '- Negation: ¬p\n\n'
            'What is a tautology?\n'
            '  A formula true under every valuation.'
      });
      NoteTag.writeInto(b1.content, [
        NoteTag(kind: TagKind.question, line: 7),
        NoteTag(kind: TagKind.todo, line: 3, checked: false, due: '2026-08-07'),
      ]);
      final b2 = Block(type: BlockType.text, x: 40, y: 420, w: 520, content: {
        'text': 'Finish tutorial 4 before the lab\n'
            'Remember: De Morgan — ¬(p ∧ q) = ¬p ∨ ¬q'
      });
      NoteTag.writeInto(b2.content, [
        NoteTag(kind: TagKind.todo, line: 0, checked: false),
        NoteTag(kind: TagKind.remember, line: 1),
      ]);
      app.importPage(nb.id, p1.id, [b1, b2], PageProps());
      app.reloadNodes();
      await app.selectPage(p1.id);
      app.study.setExamDate(
          section, DateTime.now().add(const Duration(days: 14)));
    });
    return app;
  }

  // 1 normally; 2 while the guide pictures are drawn, so they stay sharp on the website.
  var guideScale = 1.0;

  // The picture of [key] at [guideScale] pixels to a logical pixel, written where the golden would go. The golden
  // comparer always draws at one, which is too soft for a picture on the website.
  Future<void> saveScaled(WidgetTester t, GlobalKey key, String name) async {
    final boundary =
        t.renderObject(find.byKey(key)) as RenderRepaintBoundary;
    await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: guideScale);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('test/goldens/$name.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<void> shot(WidgetTester tester, AppState app, Brightness b,
      String name,
      {OnoteAppearance? appearance, Size size = const Size(1440, 900)}) async {
    tester.view.physicalSize = size * guideScale;
    tester.view.devicePixelRatio = guideScale;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      localeListResolutionCallback: onoteResolveLocale,
      // The harness mounts its own MaterialApp, so it has to honour the
      // language the same way `main.dart` does — otherwise a screenshot
      // "in Spanish" is a screenshot in English.
      locale: app.uiLocale,
      theme: b == Brightness.light && appearance != null
          ? appearance.buildTheme()
          : onoteTheme(Brightness.light),
      darkTheme: b == Brightness.dark && appearance != null
          ? appearance.buildTheme()
          : onoteTheme(Brightness.dark),
      themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(key: key, child: AppShell(app: app)),
    ));
    // Twice past the chained save debounces (700ms autosave → 400ms settings).
    for (var i = 0; i < 2; i++) {
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();
    }
    if (guideScale != 1) return saveScaled(tester, key, name);
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/$name.png'));
  }

  Future<void> run(WidgetTester tester, String name,
      {Brightness brightness = Brightness.light,
      OnoteAppearance? appearance,
      void Function(AppState app)? arrange}) async {
    if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await seed(tester);
    arrange?.call(app);
    await shot(tester, app, brightness, name, appearance: appearance);
  }

  // **Other people on the page** (style guide §7m): Ann writing in the first
  // box, her box outlined and her tag open as she starts, and Ben's pointer
  // with its tag shut until someone hovers over it.
  for (final b in Brightness.values) {
    testWidgets('presence ${b.name}', (t) async {
      await run(t, 'presence_${b.name}', brightness: b, arrange: (app) {
        final box = app.blocks.first;
        final page = app.pageId!;
        final now = DateTime.now();
        app.debugOthersOnPage = [
          Presence(
              device: 'ann',
              name: 'Ann Lee',
              page: page,
              box: box.id,
              x: 0,
              y: 0,
              bx: 236,
              by: 58,
              h: 21,
              at: now.add(const Duration(minutes: 1))),
          Presence(
              device: 'ben',
              name: 'Ben Carter',
              page: page,
              x: 0,
              y: 0,
              px: 640,
              py: 330,
              at: now.add(const Duration(minutes: 1))),
        ];
      });
    });
  }

  // **Someone asking to join a shared notebook** (style guide §7k): the card
  // in the corner, where the owner is.
  for (final b in Brightness.values) {
    testWidgets('join ask ${b.name}', (t) async {
      await run(t, 'join_ask_${b.name}', brightness: b, arrange: (app) {
        final ws = Directory.systemTemp.createTempSync('onote_shot_ask_');
        addTearDown(() => ws.deleteSync(recursive: true));
        const org = '0198f3c2-0000-7000-8000-00000000e001';
        final d = Directory('${ws.path}/servers/$org')
          ..createSync(recursive: true);
        File('${d.path}/account.json').writeAsStringSync(jsonEncode({
          'origin': 'https://notes.example.workers.dev',
          'org': org,
          'device': '0198f3c2-0000-7000-8000-00000000d001',
          'name': 'Eric',
          'state': 'pending',
        }));
        final account = ServerAccount.all(ws.path).single;
        final now = DateTime.now();
        app.debugJoinAsks = [
          JoinAsk(
              account: account,
              notebook: '0198f3c2-0000-7000-8000-00000000b001',
              localId: app.notebookId!,
              title: 'Discrete Maths',
              request: ShareRequest.fromJson({
                'id': 'r1',
                'name': 'Kim Ng',
                'level': 'write',
                'created': DateTime(now.year, now.month, now.day, 9, 2)
                    .millisecondsSinceEpoch,
              })),
        ];
      });
    });
  }

  // **The person's own devices in the corner** (style guide §7j-2).
  for (final b in Brightness.values) {
    testWidgets('own device cards ${b.name}', (t) async {
      AppState? shown;
      await run(t, 'own_device_cards_${b.name}', brightness: b, arrange: (app) {
        shown = app;
        _myDevices(app);
        final own = app.ownDevices.list;
        own.asks['a'] = {
          'from': own.all.first.id,
          'org': _homeOrg,
          'key': '',
          'at': 0
        };
        own.notes.add({
          'id': 'n',
          'kind': 'added',
          'name': 'Old laptop',
          'link': own.all.last.id
        });
      });
      // Signed in to a server, the app keeps asking it who is waiting.
      shown?.dispose();
    });
  }

  // **Someone guessed at a server's codes until it blocked them** (style
  // guide §7k): the card its admins see.
  for (final (b, device) in [
    for (final b in Brightness.values)
      for (final device in [false, true]) (b, device)
  ]) {
    final name = device ? 'server_block_device' : 'server_block';
    testWidgets('${name.replaceAll('_', ' ')} ${b.name}', (t) async {
      await run(t, '${name}_${b.name}', brightness: b, arrange: (app) {
        final ws = Directory.systemTemp.createTempSync('onote_shot_block_');
        addTearDown(() => ws.deleteSync(recursive: true));
        const org = '0198f3c2-0000-7000-8000-00000000e001';
        final d = Directory('${ws.path}/servers/$org')
          ..createSync(recursive: true);
        File('${d.path}/account.json').writeAsStringSync(jsonEncode({
          'origin': 'https://notes.riverside.example',
          'org': org,
          'orgName': 'Riverside High School',
          'device': '0198f3c2-0000-7000-8000-00000000d001',
          'name': 'Eric',
          'role': 'admin',
          'state': 'pending',
        }));
        final now = DateTime.now();
        app.debugBlockAlerts = [
          BlockAlert(
              ServerAccount.all(ws.path).single,
              ServerBlock(
                  at: now,
                  until: DateTime(now.year, now.month, now.day, 15, 40),
                  tries: device ? 10 : 40,
                  network: '203.0.113.5',
                  device: device ? 'ab12' : null,
                  deviceName: device ? 'Lab PC 4' : '',
                  person: device ? 'Sam Lee' : null,
                  active: true),
              const ['Year 10 Physics', 'Chess club']),
        ];
      });
    });
  }

  // **Classes in the sidebar** (docs/server/19, owner 5 December): a student
  // with a class, and a teacher with a student's work open.
  for (final b in Brightness.values) {
    for (final teacher in [false, true]) {
      final who = teacher ? 'teacher' : 'student';
      testWidgets('class sidebar $who ${b.name}', (t) async {
        if (!_enabled) {
          return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
        }
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final names = teacher
            ? ['Planning', 'Material', 'Shared', 'Aisha Rahman', 'Ben Carter',
               'Tom Nguyen', 'Group 2']
            : ['Recipes', 'Material', 'Shared', 'Group 3'];
        final app = await seed(t, more: names);
        await t.runAsync(() async {
          final open = app.notebooks.firstWhere((n) => n.id == app.notebookId);
          if (teacher) await app.renameNotebook(open.id, 'Sam Lee');
          String? kind(NotebookRef n) => switch (n.title) {
                'Material' => 'material',
                'Shared' => 'shared',
                'Group 2' || 'Group 3' => 'group',
                'Planning' || 'Recipes' => null,
                _ => 'part',
              };
          final byId = {for (final n in app.notebooks) n.id: n};
          app.debugClassInfo = (id) {
            final n = byId[id];
            final k = n == null ? null : kind(n);
            if (k == null) return null;
            return ClassNotebookInfo(
                spaceKey: 'o/physics',
                kind: k,
                level: teacher ? 'manage' : (k == 'material' ? 'read' : 'write'));
          };
          app.debugClassSpace = (key) => ClassSpace(
              key: key, name: 'Year 10 Physics', color: 'sky', lead: teacher);
          if (teacher) app.setClassFolded('o/physics#students-open', true);
          app.navSectionsW = kClassColumnWidth;
        });
        await shot(t, app, b, 'class_sidebar_${who}_${b.name}');
      });
    }
  }

  // **Marking** (feedback design, 25 Dec 2026): a lead marks a member's handed-in page beside it.
  for (final (b, lang, size, tag) in [
    for (final b in Brightness.values) (b, 'en', const Size(1440, 900), ''),
    // The longest words, in a narrow window: the buttons beside a question must never be cut off.
    for (final b in Brightness.values) (b, 'it', const Size(1000, 700), '_it_narrow'),
    for (final b in Brightness.values) (b, 'de', const Size(1000, 700), '_de_narrow'),
  ]) {
    testWidgets('marking${tag.isEmpty ? '' : tag} ${b.name}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t, more: ['Drafts', 'Feedback']);
      if (lang != 'en') app.uiLocale = Locale(lang);
      await t.runAsync(() async {
        final nbs = app.notebooks;
        final home = nbs.firstWhere((n) => n.title == 'Discrete Maths').id;
        final drafts = nbs.firstWhere((n) => n.title == 'Drafts').id;
        final feedback = nbs.firstWhere((n) => n.title == 'Feedback').id;
        final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
        final qs = [
          Block(type: BlockType.text, x: 40, y: 60, w: 520, content: {
            'text': '1. What is a tautology?\nA formula true under every valuation.'
          })
            ..worth = 4,
          Block(type: BlockType.text, x: 40, y: 200, w: 520, content: {
            'text': '2. Simplify p AND (p OR q).\nIt is p.'
          })
            ..worth = 2,
          Block(type: BlockType.text, x: 40, y: 320, w: 520, content: {
            'text': '3. State De Morgan\'s law.\nNot (p and q) is not p or not q.'
          })
            ..worth = 4,
        ];
        app.debugPurpose(drafts, 'drafts');
        app.debugPurpose(feedback, 'feedback');
        app.importPage(home, page, qs, PageProps());
        app.markQuestion(drafts, page, 1, FeedbackMark.full(qs[0].id, 4));
        app.markQuestion(drafts, page, 1, FeedbackMark.half(qs[2].id, 4));
        await app.selectPage(page);
        app.debugMarking(MarkingTarget(
            nb: home, page: page, handIn: 1, drafts: drafts, feedback: feedback));
      });
      await shot(t, app, b, 'marking${tag}_${b.name}', size: size);
    });
  }

  // **Notes, decisions and the member's own Feedback panel** on a worksheet of three questions (feedback design,
  // 25 Dec 2026).
  for (final b in Brightness.values) {
    for (final who in ['lead', 'business', 'member']) {
      testWidgets('feedback $who ${b.name}', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t, more: ['Drafts', 'Feedback']);
        await t.runAsync(() async {
          final nbs = app.notebooks;
          final home = nbs.firstWhere((n) => n.title == 'Discrete Maths').id;
          final drafts = nbs.firstWhere((n) => n.title == 'Drafts').id;
          final feedback = nbs.firstWhere((n) => n.title == 'Feedback').id;
          app.debugPurpose(drafts, 'drafts');
          app.debugPurpose(feedback, 'feedback');
          final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
          app.renameNode(page, who == 'business' ? 'Launch plan' : 'Doppler worksheet');
          Block q(String id, double y, String text, double? worth) => Block(
              id: id, type: BlockType.text, x: 60, y: y, w: 520, content: {'text': text})
            ..worth = worth;
          final handedIn = who == 'business'
              ? [q('p1', 120, 'We will launch in the spring and finish the pilot by June.', null)]
              : [
                  q('q1', 110, 'Q1. Why does the pitch rise as an ambulance comes closer?\nThe waves bunch up, so the frequency is higher.', 4),
                  q('q2', 250, 'Q2. What is the speed of sound in air?\nAbout 340 m/s.', 2),
                  q('q3', 390, 'Q3. Name the effect.\nThe Doppler effect.', 4),
                ];
          app.importPage(home, page, handedIn, PageProps());
          await app.selectPage(page);
          final bytes = handedInPageBytes(page, app.readPageOf(home, page));
          final target = MarkingTarget(
              nb: home, page: page, handIn: 1, drafts: drafts, feedback: feedback,
              who: 'Ana Silva', place: (at: 3, of: 28), next: () async {});
          if (who == 'lead') {
            // After hand-in the student added a line to question 1.
            final now = [
              Block.fromJson({
                ...handedIn[0].toJson(),
                'content': {'text': '${handedIn[0].content['text']} It also gets quieter once it has passed.'}
              }),
              handedIn[1],
              handedIn[2],
            ];
            app.importPage(home, page, now, PageProps());
            await app.showHandedInPage(
                home, page, readHandInView(bytes, app.readPageOf(home, page).blocks)!);
            app.debugMarking(target);
            app.markingGive('q1', 4, 4);
            app.markingGive('q2', 1, 2);
            app.setPageSelection('About 340 m/s');
            app.feedbackAddNote('Say what temperature.');
            app.setPageSelection('');
            app.selectedBlockId = 'q3';
            app.feedbackAddNote('Good. Say who found it.');
          } else if (who == 'business') {
            app.debugMarking(target);
            app.selectedBlockId = 'p1';
            app.setPageSelection('in the spring');
            app.feedbackAddNote('Which spring?', instead: 'in September');
            app.setPageSelection('');
            app.markingDecide(FeedbackDecision.changesNeeded);
          } else {
            app.debugMarking(target);
            app.markingGive('q1', 4, 4);
            app.markingGive('q2', 1, 2);
            app.markingGive('q3', 3, 4);
            app.setPageSelection('About 340 m/s');
            app.feedbackAddNote('Say what temperature.', instead: 'About 343 m/s at 20 degrees');
            app.setPageSelection('');
            app.markingSend();
            app.closeMarking();
            await app.selectPage(page);
            app.showFeedbackPanel();
          }
        });
        await shot(t, app, b, 'feedback_${who}_${b.name}');
      });
    }
  }

  // **A page shown as it was handed in**, with the chip in the header (feedback design, 25 Dec 2026).
  for (final b in Brightness.values) {
    testWidgets('handed in ${b.name}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      await t.runAsync(() async {
        final nb = app.notebooks.first.id;
        final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
        final one = Block(id: 'q1', type: BlockType.text, x: 40, y: 120, w: 520, content: {
          'text': 'The pitch rises as the source moves closer.'
        });
        final two = Block(id: 'q2', type: BlockType.text, x: 40, y: 180, w: 520, content: {
          'text': 'The wave speed is 340 m/s.'
        });
        app.importPage(nb, page, [one, two], PageProps());
        final bytes = handedInPageBytes(page, app.readPageOf(nb, page));
        // After hand-in: words added to one box, another box reworded, and a new box.
        final added = Block.fromJson({
          ...one.toJson(),
          'content': {'text': 'The pitch rises as the source moves closer and the waves bunch up.'}
        });
        final reworded = Block.fromJson({
          ...two.toJson(),
          'content': {'text': 'The wave speed is 343 m/s.'}
        });
        final fresh = Block(id: 'q3', type: BlockType.text, x: 40, y: 300, w: 520, content: {
          'text': 'Extra: this is the Doppler effect.'
        });
        app.importPage(nb, page, [added, reworded, fresh], PageProps());
        await app.selectPage(page);
        final view = readHandInView(bytes, app.readPageOf(nb, page).blocks)!;
        await app.showHandedInPage(nb, page, view);
      });
      await shot(t, app, b, 'handed_in_${b.name}');
    });
  }

  // **Icons, colours and search across notebooks** (issue #117, 23 December).
  for (final b in Brightness.values) {
    for (final what in
        ['icons', 'plain', 'panel', 'emoji', 'search', 'dividers']) {
      testWidgets('sidebar $what ${b.name}', (t) async {
        if (!_enabled) {
          return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
        }
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t, more: ['Recipes', 'Travel']);
        await t.runAsync(() async {
          final nbs = app.notebooks;
          app.setNotebookIcon(nbs[0].id, 'school');
          app.setNotebookIcon(nbs[1].id, 'food');
          final sections =
              app.nodes.where((n) => n.kind == NodeKind.section).toList();
          app.setNodeIcon(sections.first.id, 'science');
          final pages =
              app.nodes.where((n) => n.kind == NodeKind.page).toList();
          app.setNodeIcon(pages.first.id, 'function');
          app.setNodeColor(pages.first.id, 'rose');
          if (pages.length > 1) app.setNodeIcon(pages[1].id, 'e:🧪');
          app.setSidebarIcons(what != 'plain');
          if (what == 'dividers') {
            app.addNotebookDivider(nbs[1].id);
            app.addNotebookDivider(nbs[2].id);
            app.labelNotebookDivider(
                app.notebookRows.firstWhere(AppState.isNotebookDivider),
                'Home');
            app.setPageDivider(pages.last.id, 'Assignments');
            if (pages.length > 1) app.setPageDivider(pages[1].id, '');
          }
        });
        final name = 'sidebar_${what}_${b.name}';
        if (what == 'icons' || what == 'plain' || what == 'dividers') {
          return shot(t, app, b, name);
        }
        await shot(t, app, b, 'sidebar_icons_${b.name}');
        if (what == 'search') {
          await t.enterText(
              find.descendant(
                  of: find.byType(Sidebar), matching: find.byType(TextField)),
              'the');
          await t.pump();
          await t.pump(const Duration(milliseconds: 200));
          await pumpUntil(t, () => find.descendant(of: find.byType(SearchResults), matching: find.byType(ListView)).evaluate().isNotEmpty,
              what: 'search results');
        } else {
          final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
          unawaited(showIconAndColour(t.element(find.byType(Sidebar)),
              iconTargetFor(app, page), const Offset(230, 150)));
          await t.pumpAndSettle();
          if (what == 'emoji') {
            await t.tap(find.bySemanticsLabel('Emoji').first);
            await t.pumpAndSettle();
          }
        }
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'));
      });
    }
  }

  // **The box and its bar, chosen** (owner, 1 Dec 2026: the bar "isnt formed
  // to the box at all"). One outline round both, the bar a tint inside it.
  for (final b in Brightness.values) {
    testWidgets('box chosen ${b.name}',
        (t) => run(t, 'box_chosen_${b.name}',
            brightness: b,
            arrange: (app) => app.select(app.blocks
                .firstWhere((x) => x.type == BlockType.text)
                .id)));
  }
  // **What a member added or changed after handing in**, marked on their page for the lead.
  for (final b in Brightness.values) {
    testWidgets('late work marked ${b.name}',
        (t) => run(t, 'handout_late_${b.name}', brightness: b, arrange: (app) {
              final texts = app.blocks
                  .where((x) => x.type == BlockType.text)
                  .toList();
              debugMarkLate(app.pageId!, {
                if (texts.isNotEmpty) texts.first.id: false,
                for (final x in texts.skip(1).take(1)) x.id: true,
              });
            }));
  }
  // **What each diagram starts as**, three to a page, with words in.
  for (final b in Brightness.values) {
    for (final (i, some) in const [
      [DiagramKind.mindMap, DiagramKind.orgChart, DiagramKind.decisionTree],
      [DiagramKind.conceptMap, DiagramKind.familyTree, DiagramKind.cycle],
      [DiagramKind.database, DiagramKind.classes, DiagramKind.state],
      [DiagramKind.network, DiagramKind.foodWeb, DiagramKind.flowchart],
      [DiagramKind.process, DiagramKind.timeline, DiagramKind.criticalPath],
      [DiagramKind.journey, DiagramKind.venn, DiagramKind.quadrant],
      [DiagramKind.swot, DiagramKind.fishbone, DiagramKind.sequence],
      [DiagramKind.system, DiagramKind.logicGates, DiagramKind.git],
      [DiagramKind.circuit, DiagramKind.forces, DiagramKind.rays],
      [DiagramKind.energyLevels, DiagramKind.pedigree, DiagramKind.punnett],
      [DiagramKind.numberLine],
    ].indexed) {
      testWidgets('diagrams $i ${b.name}', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t);
        app.blocks = [];
        for (final (j, k) in some.indexed) {
          app.insertDiagram(k, Offset(j.isOdd ? 600 : 30, j < 2 ? 40 : 400));
        }
        const words = ['Water', 'Rain', 'Rivers', 'Sea', 'Clouds', 'Ice'];
        for (final (n, s) in [
          for (final x in app.blocks)
            // Not over a sign: only where somebody would write.
            if (x.type == BlockType.shape &&
                (!isPlaced(x) ||
                    x.content['text'] == '' &&
                        x.w > 50 &&
                        x.h! > 40 &&
                        FlowShape.ofBlock(x) != FlowShape.words))
              x
        ].indexed) {
          s.content['text'] = FlowShape.ofBlock(s) == FlowShape.entity
              ? 'Student\nid\nname\nyear'
              : words[n % words.length];
        }
        app.select(null);
        await shot(t, app, b, 'diagrams_${i}_${b.name}');
      });
    }
  }

  // **Added to with the arrow keys**: a timeline, a fishbone and a sequence.
  for (final b in Brightness.values) {
    testWidgets('diagrams grown ${b.name}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      app.blocks = [];
      final line = app.insertDiagram(DiagramKind.timeline, const Offset(30, 30));
      app.addFlowShape(app.addFlowShape(line, FlowSide.right)!, FlowSide.right);
      app.insertDiagram(DiagramKind.fishbone, const Offset(30, 290));
      final bone = app.blocks.lastWhere((x) =>
          x.type == BlockType.shape && x.content['color'] == 'brass');
      app.addFlowShape(app.addFlowShape(bone, FlowSide.right)!, FlowSide.right);
      final who = app.insertDiagram(DiagramKind.sequence, const Offset(840, 290));
      app.addFlowShape(who, FlowSide.bottom)!.content['text'] = 'Ask again';
      app.addFlowShape(who, FlowSide.right);
      app.select(null);
      await shot(t, app, b, 'diagrams_grown_${b.name}');
    });
  }

  // **A flowchart that is run**: waiting for an answer, at a question with its
  // code open, and one that says something that has no value.
  for (final b in Brightness.values) {
    for (final what in ['asks', 'code', 'wrong']) {
      testWidgets('diagram run $what ${b.name}', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t);
        app.blocks = [];
        app.insertPlan(
            readMermaid('flowchart TD\n a([Start]) --> n[/Input n/]\n'
                ' n --> t["total = 0<br/>i = 1"]\n t --> q{"i <= n?"}\n'
                ' q -->|Yes| s["total = total + ${what == 'wrong' ? 'item' : 'i'}<br/>Print i, total<br/>i = i + 1"]\n'
                ' s --> q\n q -->|No| p[/Print total/]\n p --> z([End])')! as DiagramPlan,
            const Offset(260, 20));
        app.select(null);
        await shot(t, app, b, 'diagram_run_${what}_${b.name}');
        app.walkDiagram([app.blocks.first]);
        Future<void> settle() async {
          for (var i = 0; i < 8; i++) {
            await t.pump(const Duration(milliseconds: 100));
          }
        }

        await settle();
        await t.tap(find.bySemanticsLabel('Next'));
        await settle();
        if (what != 'asks') {
          await t.enterText(find.byType(TextField).last, '3');
          await t.testTextInput.receiveAction(TextInputAction.done);
          await settle();
          if (what == 'wrong') {
            await t.tap(find.byTooltip('Run to the end'));
          } else {
            for (var i = 0; i < 4; i++) {
              await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
              await settle();
            }
            await t.tap(find.byTooltip('Code'));
          }
          await settle();
        }
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/diagram_run_${what}_${b.name}.png'));
      });
    }
  }

  // **Every kind of chart**, as it arrives, and one following a table with its
  // buttons, and one with its numbers open.
  for (final b in Brightness.values) {
    for (final (i, some) in [
      ChartKind.values.sublist(0, 6),
      ChartKind.values.sublist(6, 12),
      ChartKind.values.sublist(12),
    ].indexed) {
      testWidgets('charts $i ${b.name}', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t);
        app.blocks = [];
        for (final (j, k) in some.indexed) {
          app.insertChart(
              k,
              chartStarter(k, (n) => String.fromCharCode(64 + n),
                  (n) => 'Series $n'),
              Offset(20 + (j % 3) * 340, 20 + (j ~/ 3) * 280))
            ..w = 320
            ..h = 250;
        }
        app.select(null);
        await shot(t, app, b, 'charts_${i}_${b.name}');
      });
    }
    for (final what in ['following', 'numbers']) {
      testWidgets('chart $what ${b.name}', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t);
        const cells = [
          ['', 'Score'],
          ['Maths', '95'],
          ['Physics', '74'],
          ['English', '65'],
          ['Art', '88'],
        ];
        final atom = InlineAtom(
            id: 't1', type: 'table', content: {'cells': cells});
        app.blocks = [
          Block(id: 'box', type: BlockType.text, x: 40, y: 60, w: 260, content: {
            'text': 'Results\n\n${atom.reference('table')}\n',
            'autoWidth': false,
            'atoms': {'t1': atom.toJson()},
          })
        ];
        final c = app.insertChart(ChartKind.bar, cells, const Offset(380, 60),
            from: what == 'following' ? (block: 'box', atom: 't1') : null);
        if (what == 'numbers') app.select(c.id, edit: true);
        await shot(t, app, b, 'chart_${what}_${b.name}');
      });
    }
  }

  // **One from another app**: frames, words on their own, and what it can be
  // saved as.
  for (final b in Brightness.values) {
    testWidgets('diagram from a file ${b.name}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      app.blocks = [];
      app.insertRead(
          readDiagramText('flowchart LR\n'
              ' user([Student]) --> web\n'
              ' subgraph School\n web[Website] --> ok{Signed in?}\n'
              ' ok -->|Yes| marks[(Marks)]\n ok -->|No| in[Sign in]\n end\n'
              ' marks -.-> note@{shape: text, label: "Backed up each night"}')!,
          const Offset(20, 40));
      app.select(app.blocks.firstWhere((x) => x.content['text'] == 'Website').id);
      await shot(t, app, b, 'diagram_file_${b.name}');
      final l = lookupL(const Locale('en'));
      await t.tapAt(t.getCenter(find.text('Website').first),
          buttons: kSecondaryButton);
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/diagram_file_menu_${b.name}.png'));
      await t.tap(find.text(l.expSave));
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/diagram_file_save_${b.name}.png'));
    });
  }

  // **Studying one**: its words as flashcards, asked and answered.
  for (final b in Brightness.values) {
    testWidgets('diagram study ${b.name}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      app.blocks = [];
      app.insertRead(
          readDiagramText('flowchart TD\n sea([Sea]) --> up[Evaporation]\n'
              ' up --> sky[Condensation]\n sky --> rain{Cold enough?}\n'
              ' rain -->|Yes| snow[Snow]\n rain -->|No| wet[Rain]\n'
              ' snow --> river[(Rivers)]\n wet --> river')!,
          const Offset(20, 40));
      final all = app.cardShapes([app.blocks.first]);
      app.setShapeCards(all, true);
      app.select(null);
      app.showPanel(SidePanelKind.study);
      await shot(t, app, b, 'diagram_study_${b.name}');
      final l = lookupL(const Locale('en'));
      await t.tap(find.widgetWithText(FilledButton, l.studyReview));
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/diagram_study_asked_${b.name}.png'));
      await t.tap(find.textContaining(l.studyShowAnswer));
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/diagram_study_answer_${b.name}.png'));
    });
  }

  // **Stepping through one**: a single way on, and a choice.
  for (final b in Brightness.values) {
    for (final what in ['next', 'choice']) {
      testWidgets('diagram walk $what ${b.name}', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t);
        app.blocks = _morning();
        await shot(t, app, b, 'diagram_walk_${what}_${b.name}');
        app.walkDiagram([
          app.blocks.firstWhere((x) => x.type == BlockType.shape)
        ]);
        while (what == 'choice' &&
            waysOn(app.blocks, app.diagramWalk.value!.at).length == 1) {
          app.diagramWalk.value = app.diagramWalk.value!
              .along(waysOn(app.blocks, app.diagramWalk.value!.at).single);
        }
        await t.pumpAndSettle();
        await expectLater(find.byType(AppShell),
            matchesGoldenFile('goldens/diagram_walk_${what}_${b.name}.png'));
      });
    }
  }

  // **A flowchart** (style guide §7n): the design board's own chart, with one
  // shape chosen, then with an arrow chosen and its list open.
  for (final b in Brightness.values) {
    for (final what in ['shape', 'colours', 'arrow', 'typing']) {
      testWidgets('flowchart $what ${b.name}', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t);
        final chart = _morning();
        app.blocks = chart;
        app.select(chart
            .firstWhere((x) => what == 'arrow'
                ? x.content['text'] == 'No'
                : x.content['text'] == 'Pack calculator')
            .id);
        if (what == 'shape') {
          await shot(t, app, b, 'flowchart_${what}_${b.name}');
          return;
        }
        if (what == 'typing') app.select(app.selectedBlockId, edit: true);
        await shot(t, app, b, 'flowchart_${what}_${b.name}');
        if (what == 'typing') return;
        final l = lookupL(const Locale('en'));
        await t.tap(find.descendant(
            of: find.byType(FlowBar),
            matching:
                find.byTooltip(what == 'arrow' ? l.flowRoute : l.navColour)));
        await t.pumpAndSettle();
        await expectLater(find.byType(AppShell),
            matchesGoldenFile('goldens/flowchart_${what}_open_${b.name}.png'));
      });
    }
  }

  // **The same by keyboard**: the strips that Shift with the arrow keys bring
  // out, half way through a press and still, and an arrow being joined.
  for (final b in Brightness.values) {
    for (final what in ['shape', 'arrow', 'chart', 'join']) {
      testWidgets('look keys $what ${b.name}', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t);
        app.blocks = _morning();
        app.select(app.blocks
            .firstWhere((x) => what == 'arrow'
                ? x.content['text'] == 'No'
                : x.content['text'] == 'Pack calculator')
            .id);
        if (what == 'chart') {
          app.blocks = [];
          app.insertChart(
              ChartKind.bar,
              const [
                ['', '2024', '2025'],
                ['Maths', '82', '88'],
                ['Physics', '74', '71'],
                ['English', '61', '69'],
              ],
              const Offset(160, 200));
        }
        await shot(t, app, b, 'look_keys_${what}_${b.name}');
        final hold = what == 'join'
            ? LogicalKeyboardKey.controlLeft
            : LogicalKeyboardKey.shiftLeft;
        await t.sendKeyDownEvent(hold);
        await t.sendKeyEvent(what == 'join'
            ? LogicalKeyboardKey.keyJ
            : LogicalKeyboardKey.arrowRight);
        await t.sendKeyUpEvent(hold);
        await t.pump();
        await t.pump(const Duration(milliseconds: 50));
        await expectLater(find.byType(AppShell),
            matchesGoldenFile('goldens/look_keys_${what}_mid_${b.name}.png'));
        await t.pump(const Duration(milliseconds: 400));
        await expectLater(find.byType(AppShell),
            matchesGoldenFile('goldens/look_keys_${what}_${b.name}.png'));
        await t.pump(const Duration(seconds: 3));
        app.cancelPendingSave();
      });
    }
  }
  testWidgets('shell light', (t) => run(t, 'shell_light'));
  testWidgets('shell dark',
      (t) => run(t, 'shell_dark', brightness: Brightness.dark));
  // The catalogue's other looks, so each can be judged by eye.
  for (final id in ['midnight', 'high-contrast-light', 'high-contrast-dark']) {
    final a = appearances.firstWhere((x) => x.id == id);
    testWidgets('shell $id',
        (t) => run(t, 'shell_${id.replaceAll("-", "_")}', brightness: a.brightness, appearance: a));
  }
  // Zoomed in, so the page is bigger than the window both ways.
  testWidgets('page zoomed in', (t) => run(t, 'page_zoomed_in', arrange: (a) {
        a.addBlock(Block(
            type: BlockType.graph,
            x: 560,
            y: 330,
            w: 360,
            h: 240,
            content: {'latex': r'y=\sin(x)'}));
        a.canvas.setZoom(1.6);
      }));
  testWidgets('study panel',
      (t) => run(t, 'shell_study', arrange: (a) => a.toggleStudyPanel()));
  testWidgets('planner panel',
      (t) => run(t, 'shell_planner', arrange: (a) => a.togglePlannerPanel()));
  testWidgets('tags panel',
      (t) => run(t, 'shell_tags', arrange: (a) => a.togglePanel(SidePanelKind.tags)));

  // **The command row, every tab, at three widths** (§7a.2c): wide enough
  // for every name, the names off (44px), and narrow enough to fold into
  // More. Home is shown with a text box open, so its controls are live.
  // German too, for the longest words: each named command is as wide as
  // its name, so the names go sooner and nothing is cut off.
  for (final (lang, w) in [('en', 1440.0), ('en', 1100.0), ('en', 900.0), ('de', 1440.0)]) {
    for (final tab in ['Home', 'Insert', 'Draw', 'Page', 'Equation']) {
      testWidgets('command row $tab ${w.round()} $lang', (t) async {
        if (!_enabled) {
          return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
        }
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t);
        app.markOnboardingSeen();
        if (lang != 'en') app.setUiLocale(Locale(lang));
        final words = lookupL(Locale(lang));
        final tabName = switch (tab) {
          'Insert' => words.barTabInsert,
          'Draw' => words.barTabDraw,
          'Page' => words.barTabPage,
          _ => tab,
        };
        final maths = Block(
            type: BlockType.math,
            x: 620,
            y: 140,
            w: 300,
            content: {'latex': 'x^2+1'});
        app.addBlock(maths, recordUndo: false);
        t.view.physicalSize = Size(w, 700);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final key = GlobalKey();
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: kOnoteLocalizations,
          supportedLocales: kOnoteLocales,
          locale: app.uiLocale,
          theme: onoteTheme(Brightness.light),
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(key: key, child: AppShell(app: app)),
        ));
        for (var i = 0; i < 2; i++) {
          await t.pump(const Duration(milliseconds: 800));
          await t.pumpAndSettle();
        }
        if (tab == 'Equation') {
          app.select(maths.id, edit: true);
        } else {
          app.select(
              app.blocks.firstWhere((b) => b.type == BlockType.text).id,
              edit: true);
          await t.pump(const Duration(milliseconds: 100));
          if (tab != 'Home') await t.tap(find.text(tabName).first);
        }
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 200));
        }
        app.refreshChrome();
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 200));
        }
        app.cancelPendingSave();
        await expectLater(find.byKey(key),
            matchesGoldenFile('goldens/row_${tab.toLowerCase()}_${w.round()}'
                '${lang == 'en' ? '' : '_$lang'}.png'));
      });
    }
  }

  // **The colour picker** (§7a.3): Home's text colour arrow, the panel as it
  // drops, and with the wheel open; in German, and in dark.
  for (final (name, lang, dark, wheel) in const [
    ('picker_text', 'en', false, false),
    ('picker_wheel', 'en', false, true),
    ('picker_wheel_dark', 'en', true, true),
    ('picker_wheel_de', 'de', false, true),
    ('picker_highlight', 'en', false, false),
  ]) {
    testWidgets('colour picker $name', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      if (lang != 'en') app.uiLocale = Locale(lang);
      app.rememberCustomColor('1F7A8C');
      app.rememberCustomColor('B5523B');
      app.rememberCustomColor('8A6FD1');
      t.view.physicalSize = const Size(1440, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        locale: app.uiLocale,
        theme: onoteTheme(Brightness.light),
        darkTheme: onoteTheme(Brightness.dark),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        debugShowCheckedModeBanner: false,
        // Around the navigator, so the panel's own route is in the picture.
        builder: (_, child) => RepaintBoundary(key: key, child: child),
        home: AppShell(app: app),
      ));
      for (var i = 0; i < 2; i++) {
        await t.pump(const Duration(milliseconds: 800));
        await t.pumpAndSettle();
      }
      app.select(app.blocks.firstWhere((b) => b.type == BlockType.text).id,
          edit: true);
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      app.refreshChrome();
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      // The arrows of Text colour and Highlight are the row's first two
      // small drop-downs after the Style and Size fields' own.
      final l = lookupL(Locale(lang));
      final split = find.ancestor(
          of: find.byIcon(name == 'picker_highlight'
              ? Icons.border_color
              : Icons.format_color_text),
          matching: find.byType(Row));
      await t.tap(find.descendant(
          of: split.first, matching: find.byIcon(Icons.arrow_drop_down)));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      if (wheel) {
        await t.tap(find.text(l.colourMore));
        await t.pump(const Duration(milliseconds: 200));
        await t.enterText(find.byType(TextField).last, '1F7A8C');
        // The glide (150ms) starts on the next frame, and ends on a later one.
        await t.pump();
        await t.pump(const Duration(milliseconds: 200));
      }
      app.cancelPendingSave();
      await expectLater(
          find.byKey(key), matchesGoldenFile('goldens/$name.png'));
    });
  }

  // The import progress card, mid-import and completed — states that only
  // exist while a real .onepkg is streaming in, so a screenshot is the only
  // way to review them.
  testWidgets('import progress card', (t) async {
    if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await seed(t);
    final job = ImportJob.debugCreate(app, 'Discrete Maths.onepkg')
      ..state = ImportJobState.writing
      ..status = const ImportStatus(ImportStage.writingSection,
          name: 'Week 6 — Graphs')
      ..pagesDone = 118
      ..pagesTotal = 324;
    ImportJob.current = job;
    addTearDown(() => ImportJob.current = null);
    // Not `shot`: its pumpAndSettle never settles while the card's progress
    // indicators animate — which they do for as long as the import runs, by
    // design. Pump fixed frames instead.
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(key: key, child: AppShell(app: app)),
    ));
    for (var i = 0; i < 2; i++) {
      await t.pump(const Duration(milliseconds: 800));
    }
    await expectLater(
        find.byKey(key), matchesGoldenFile('goldens/import_running.png'));

    job
      ..state = ImportJobState.done
      ..status = const ImportStatus(ImportStage.fileImported,
          arrival: (pages: 324, images: 372, strokes: 64616, tags: 0));
    job.debugNotify();
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    await expectLater(
        find.byKey(key), matchesGoldenFile('goldens/import_done.png'));
  });

  // The alert popup, which has no other way to be reviewed: it only appears
  // when a reminder comes due, and it appears over whatever you were doing.
  testWidgets('alert popup', (t) async {
    if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await seed(t);
    app.planner.reminders.add(
        text: 'Send the group the week 3 notes',
        at: DateTime.now().subtract(const Duration(minutes: 3)));
    app.planner.startScheduler();
    await shot(t, app, Brightness.light, 'alert_popup');
  });

  // The chrome in another language, because a translation that overflows a
  // toolbar is invisible to every assertion in the suite. Spanish is the
  // longest of the six on the words that matter (Configuraciones, Sincronizar,
  // Insertar), so it is the one that would break first.
  testWidgets('shell in Spanish', (t) async {
    if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await seed(t);
    app.setUiLocale(const Locale('es'));
    await shot(t, app, Brightness.light, 'shell_spanish');
  });

  // The welcome flow, which is drawn rather than written and therefore cannot
  // be reviewed any other way — reading `_CanvasStoryPainter` tells you what
  // it paints, not whether it reads. One image per step; the first is caught
  // at the frame its animation rests on.
  for (final step in [0, 1, 2]) {
    testWidgets('onboarding step $step', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      const key = ValueKey('onboarding-shot');
      t.view.physicalSize = const Size(1100, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          localizationsDelegates: kOnoteLocalizations,
          supportedLocales: kOnoteLocales,
          debugShowCheckedModeBanner: false,
          theme: onoteTheme(Brightness.light),
          home: Scaffold(
            body: Builder(
              builder: (c) => TextButton(
                  onPressed: () => showOnboarding(c, app),
                  child: const Text('open')),
            ),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pump(const Duration(milliseconds: 450));
      await t.pumpAndSettle();
      for (var i = 0; i < step; i++) {
        await t.tap(find.text('Next'));
        await t.pumpAndSettle();
      }
      await expectLater(
          find.byKey(key), matchesGoldenFile('goldens/onboarding_$step.png'));
      app.cancelPendingSave();
    });
  }

  // ── The navigator (S7): groups, the plus menu, the bin, a drag in flight ──
  //
  // Drawn at a small window so the navigator is most of the picture, and with
  // the boundary ABOVE the navigator's overlay, so menus, the bin's panel and
  // the drag pill are in the image.
  Future<GlobalKey> mountNav(WidgetTester t, AppState app, Brightness b,
      {Size size = const Size(900, 640)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(b),
      darkTheme: onoteTheme(Brightness.dark),
      themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(key: key, child: child),
      home: AppShell(app: app),
    ));
    for (var i = 0; i < 2; i++) {
      await t.pump(const Duration(milliseconds: 800));
      await t.pumpAndSettle();
    }
    return key;
  }

  Future<void> snap(WidgetTester t, GlobalKey key, String name) =>
      expectLater(find.byKey(key), matchesGoldenFile('goldens/$name.png'));

  for (final b in [Brightness.light, Brightness.dark]) {
    testWidgets('navigator states ${b.name}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      await t.runAsync(() async {
        for (var i = 0; i < 4; i++) {
          await app.addSection();
        }
        final secs =
            app.nodes.where((n) => n.kind == NodeKind.section).toList();
        app.groupSectionsTogether(secs[2].id, secs[3].id);
        app.groupToRename = null;
        final pages =
            app.nodes.where((n) => n.kind == NodeKind.page).toList();
        await app.deleteNode(pages.last.id);
        await app.deleteNode(secs.last.id);
        await app.selectPage(
            app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
      });
      final key = await mountNav(t, app, b);
      await snap(t, key, 'nav_${b.name}_resting');

      // The plus beside the section list.
      await t.tap(find.byKey(const ValueKey('nav-add-section')));
      await t.pumpAndSettle();
      await snap(t, key, 'nav_${b.name}_plus_menu');
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();

      // The bin's panel.
      await t.tap(find.text('Recycle bin'));
      await t.pumpAndSettle();
      await snap(t, key, 'nav_${b.name}_bin');
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();

      // A section's right-click menu.
      final loose = app.nodes
          .where((n) => n.kind == NodeKind.section && n.parentId == null)
          .toList();
      expect(loose.length, greaterThanOrEqualTo(2));
      await t.tap(find.text(loose.first.title).first,
          buttons: kSecondaryButton);
      await t.pumpAndSettle();
      await snap(t, key, 'nav_${b.name}_row_menu');
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();

      // A section carried over the middle of another: "Group together".
      final from = find.text(loose.first.title).first;
      final to = find.text(loose.last.title).first;
      final g = await t.startGesture(t.getCenter(from));
      await g.moveBy(const Offset(0, 6));
      await t.pump();
      await g.moveTo(t.getCenter(to));
      await t.pump();
      await snap(t, key, 'nav_${b.name}_drag_group');
      await g.moveTo(t.getTopLeft(to) + const Offset(20, -6));
      await t.pump();
      await snap(t, key, 'nav_${b.name}_drag_above');
      await g.cancel();
      await t.pumpAndSettle();
      app.cancelPendingSave();
    });
  }

  // Narrow navigators: the places row gives up its words, then its numbers'
  // place, then everything but the icons.
  for (final w in [150.0, 190.0, 232.0]) {
    testWidgets('navigator places at ${w.toInt()}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      await t.runAsync(() async {
        final pages =
            app.nodes.where((n) => n.kind == NodeKind.page).toList();
        await app.deleteNode(pages.last.id);
        await app.selectPage(pages.first.id);
      });
      app.navSectionsCollapsed = true;
      app.navPagesW = w;
      final key = await mountNav(t, app, Brightness.light);
      await snap(t, key, 'nav_places_${w.toInt()}');
      app.cancelPendingSave();
    });
  }

  // ── The phone layout: the page, and the drawer ─────────────────────────────
  for (final drawer in [false, true]) {
    testWidgets('phone ${drawer ? 'drawer' : 'page'}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      app.systemLocale = () => const Locale('en', 'AU');
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(top: 36, bottom: 20);
      t.view.viewPadding = const FakeViewPadding(top: 36, bottom: 20);
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(key: key, child: child),
        home: AppShell(app: app),
      ));
      for (var i = 0; i < 2; i++) {
        await t.pump(const Duration(milliseconds: 800));
        await t.pumpAndSettle();
      }
      if (drawer) {
        t.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
        await t.pumpAndSettle();
      }
      await expectLater(find.byKey(key),
          matchesGoldenFile('goldens/phone_${drawer ? 'drawer' : 'page'}.png'));
      app.cancelPendingSave();
    });
  }

  for (final which in ['Insert', 'format']) {
    testWidgets('phone sheet $which', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      app.systemLocale = () => const Locale('en', 'AU');
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(top: 36, bottom: 20);
      t.view.viewPadding = const FakeViewPadding(top: 36, bottom: 20);
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(key: key, child: child),
        home: AppShell(app: app),
      ));
      for (var i = 0; i < 2; i++) {
        await t.pump(const Duration(milliseconds: 800));
        await t.pumpAndSettle();
      }
      if (which == 'Insert') {
        await t.tap(find.text('Insert'));
      } else {
        await t.tap(find.byIcon(Icons.text_format));
      }
      await t.pumpAndSettle();
      await expectLater(find.byKey(key),
          matchesGoldenFile('goldens/phone_sheet_$which.png'));
      app.cancelPendingSave();
    });
  }

  // ── Every phone and tablet screen, light and dark ─────────────────────────
  Future<void> device(
    WidgetTester t,
    String name,
    Size size, {
    Brightness b = Brightness.light,
    bool touch = true,
    Future<void> Function(WidgetTester t, AppState app, BuildContext shell)? act,
    List<String> more = const [],
    String lang = 'en',
    double scale = 1.0,
  }) async {
    final app = await seed(t, more: more);
    app.systemLocale = () => const Locale('en', 'AU');
    if (lang != 'en') app.uiLocale = Locale(lang);
    if (scale != 1.0) app.setUiScale(scale);
    final tablet = size.shortestSide >= 600;
    final pad = tablet
        ? const FakeViewPadding(top: 24, bottom: 16)
        : const FakeViewPadding(top: 36, bottom: 20);
    t.view.physicalSize = size * guideScale;
    t.view.devicePixelRatio = guideScale;
    t.view.padding = pad;
    t.view.viewPadding = pad;
    addTearDown(t.view.reset);
    if (touch) debugTouchPlatform = true;
    try {
      final key = GlobalKey();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        locale: lang == 'en' ? null : Locale(lang),
        theme: onoteTheme(b),
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(
            key: key, child: UiScaleHost(app: app, child: child!)),
        home: AppShell(app: app),
      ));
      for (var i = 0; i < 2; i++) {
        await t.pump(const Duration(milliseconds: 800));
        await t.pumpAndSettle();
      }
      if (act != null) {
        await act(t, app, t.element(find.byType(AppShell)));
        await t.pumpAndSettle();
      }
      if (guideScale != 1) {
        await saveScaled(t, key, name);
        // Let go of the page and then the app, so no timer of it outlives the test.
        await t.pumpWidget(const SizedBox());
        app.dispose();
        return;
      }
      await expectLater(find.byKey(key), matchesGoldenFile('goldens/$name.png'));
    } finally {
      debugTouchPlatform = null;
    }
    app.cancelPendingSave();
    // An app on an approved server keeps asking it things until it is closed.
    await t.pumpWidget(const SizedBox());
    app.dispose();
  }

  Future<void> openDrawer(WidgetTester t, AppState app, BuildContext c) async {
    t.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await t.pumpAndSettle();
  }

  final screens = <String, (Size, Brightness, Future<void> Function(WidgetTester, AppState, BuildContext)?)>{
    'phone_page_dark': (const Size(390, 844), Brightness.dark, null),
    'phone_drawer_dark': (const Size(390, 844), Brightness.dark, openDrawer),
    'phone_drawer_recent': (const Size(390, 844), Brightness.light,
        (t, app, c) async {
      await openDrawer(t, app, c);
      await t.tap(find.byKey(const ValueKey('phone-nav-recent')));
    }),
    'phone_drawer_search': (const Size(390, 844), Brightness.light,
        (t, app, c) async {
      await openDrawer(t, app, c);
      await t.enterText(
          find.descendant(
              of: find.byType(PhoneNavigator), matching: find.byType(TextField)),
          'a');
    }),
    'phone_sheet_Page': (const Size(390, 844), Brightness.light,
        (t, app, c) async => await t.tap(find.text('Page'))),
    'phone_sheet_Share': (const Size(390, 844), Brightness.light,
        (t, app, c) async {
      await t.tap(find.text('Insert'));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.ios_share));
    }),
    'phone_notebooks': (const Size(390, 844), Brightness.light,
        (t, app, c) async {
      unawaited(showNotebookManager(c, app));
    }),
    'phone_landscape': (const Size(844, 390), Brightness.light, null),
    'tablet_landscape': (const Size(1280, 800), Brightness.light, null),
    'tablet_landscape_dark': (const Size(1280, 800), Brightness.dark, null),
    'tablet_portrait': (const Size(800, 1280), Brightness.light, null),
    'tablet_portrait_drawer': (const Size(800, 1280), Brightness.light, openDrawer),
  };
  for (final e in screens.entries) {
    testWidgets('screen ${e.key}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await device(t, e.key, e.value.$1, b: e.value.$2, act: e.value.$3);
    });
  }

  // ── Desktop dialogs (#41, #42) ─────────────────────────────────────────────
  //
  // The two reports were about dialogs: buttons drawn too thin to aim at, and a
  // cramped Sync window whose scroll bar sat on its controls. Rendered with a
  // mouse rather than touch, at the reporter's own window size and a small
  // laptop's, so the comfort pass can be looked at rather than assumed.
  final dialogs = <String, Future<void> Function(WidgetTester, AppState, BuildContext)>{
    'notebooks': (t, app, c) async => unawaited(showNotebookManager(c, app)),
    // A team is one named group in Manage notebooks as well (Eric, 25 Dec 2026).
    'manage-team': (t, app, c) async {
      final byId = {for (final n in app.notebooks) n.id: n};
      app.debugClassInfo = (id) {
        final k = switch (byId[id]?.title) {
          'Team material' => 'material',
          'Shared' => 'shared',
          _ => null,
        };
        return k == null
            ? null
            : ClassNotebookInfo(spaceKey: 'o/physics', kind: k, level: 'write');
      };
      app.debugClassSpace = (key) => ClassSpace(
          key: key, name: 'Year 10 Physics', color: 'sky', lead: false);
      app.navSectionsW = kClassColumnWidth;
      app.setClassFolded('o/physics#students-open', false);
      await t.pumpAndSettle();
      unawaited(showNotebookManager(c, app));
    },
    'sync': (t, app, c) async => unawaited(showNotebookManager(c, app, focusId: app.notebookId)),
    // Both folds open: Files and space, and Advanced (owner, 25 Nov).
    'sync-folds': (t, app, c) async {
      unawaited(showNotebookManager(c, app, focusId: app.notebookId));
      await t.pumpAndSettle();
      for (final fold in ['Files and space', 'Advanced']) {
        await t.ensureVisible(find.text(fold));
        await t.pumpAndSettle();
        await t.tap(find.text(fold));
        await t.pumpAndSettle();
      }
      // The measuring moves only as frames are pumped, so wait in steps until
      // the line under the sizes is there.
      for (var i = 0;
          i < 30 && find.text(app.strings.nbdSpaceKeep).evaluate().isEmpty;
          i++) {
        // sleep-ok: the sizes are measured on the real disk, outside fake time.
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Files and space'));
    },
    'sync-advanced': (t, app, c) async {
      // Answered here so the section does not go looking for git itself.
      app.gitAvailable = true;
      unawaited(showNotebookManager(c, app, focusId: app.notebookId));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Advanced'));
      await t.pumpAndSettle();
      await t.tap(find.text('Advanced'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(app.strings.syncGhConnect));
    },
    // Earlier versions of the open page: one box reworded since, one removed.
    // Guide pictures: Export, and the recycle bin with a deleted page in it.
    'guide-export': (t, app, c) async => unawaited(showExportDialog(c, app)),
    'guide-bin': (t, app, c) async {
      final pages = app.nodes.where((n) => n.kind == NodeKind.page).toList();
      await t.runAsync(() => app.deleteNode(pages.last.id));
      await t.pumpAndSettle();
      await t.tap(find.text(app.strings.navRecycleBin));
      await t.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
    },
    'versions-page': (t, app, c) async {
      final pid = app.pageId!;
      final view = await t.runAsync(() async {
        final cut = _lastChange(app);
        final texts = app.blocks.where((b) => b.type == BlockType.text).toList();
        texts.first.content['text'] = 'Reworded since: ${texts.first.content['text']}';
        if (texts.length > 1) app.blocks.remove(texts.last);
        app.markDirty();
        await app.flushSave();
        return app.earlierVersion(pid, cut);
      });
      unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => EarlierVersionsWindow(
          app: app,
          node: app.node(pid)!,
          messenger: ScaffoldMessenger.of(c),
          debugList: _fakeTimes(app, view!.cut),
          debugView: view,
        ),
      ));
    },
    // Earlier versions of a section: a page edited and one added since.
    'versions-section': (t, app, c) async {
      final section = app.node(app.pageId)!.parentId!;
      final view = await t.runAsync(() async {
        final cut = _lastChange(app);
        app.blocks.add(Block(
            type: BlockType.text, x: 60, y: 900, content: {'text': 'Added later'}));
        app.markDirty();
        await app.flushSave();
        // Through the import path: a new page, and none of the interactive
        // timers `addPage` starts, which outlive a screenshot.
        final nb = app.notebookId!;
        final added = app.importNode(
            nb,
            TreeNode(
                kind: NodeKind.page,
                parentId: section,
                title: 'Week 4 — Recurrences',
                position: 'zzz'));
        app.importPage(nb, added.id, [], PageProps());
        app.reloadNodes();
        return app.earlierVersion(section, cut);
      });
      await t.pumpAndSettle();
      unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => EarlierVersionsWindow(
          app: app,
          node: app.node(section)!,
          messenger: ScaffoldMessenger.of(c),
          debugList: _fakeTimes(app, view!.cut),
          debugView: view,
        ),
      ));
    },
    // A backup row with its two dropdowns, how often and how many.
    'sync-backup': (t, app, c) async {
      final nb = app.notebookId!;
      final dir = await t.runAsync(
          () => Directory.systemTemp.createTemp('onote_shot_backup_'));
      addTearDown(() => dir!.delete(recursive: true).catchError((_) => dir));
      app.addMirror(
          nb,
          MirrorTarget(
              path: dir!.path,
              keepVersions: MirrorTarget.defaultBackupKeep,
              every: const Duration(hours: 6)));
      // The copy itself is not waited for: this shows the row, and the copy
      // runs file work that the test's fake clock never lets finish.
      unawaited(showNotebookManager(c, app, focusId: nb));
      await t.pumpAndSettle();
      // The copies are at the foot of Files and space.
      await t.ensureVisible(find.text(app.strings.nbdSpaceTitle));
      await t.pumpAndSettle();
      await t.tap(find.text(app.strings.nbdSpaceTitle));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(app.strings.syncAddBackup));
      await t.pumpAndSettle();
    },
    'settings': (t, app, c) async => unawaited(showSettingsDialog(c, app)),
    'settings-connections': (t, app, c) async {
      unawaited(showSettingsDialog(c, app));
      await t.pumpAndSettle();
      await t.tap(find.text(app.strings.settingsConnections));
    },
    'open-git': (t, app, c) async => unawaited(showJoinFromGitDialog(c, app)),
    // Joining a server (style guide §7j), its three steps.
    'server-join': (t, app, c) async => unawaited(showJoinServerDialog(c, app)),
    // On two servers already: which one the code is for.
    'server-join-known': (t, app, c) async {
      // Not approved, or the app starts asking it for join requests.
      _twoServers(app, first: 'pending');
      unawaited(showJoinServerDialog(c, app));
    },
    // The same with a server chosen, and with more servers than fit.
    'server-join-chosen': (t, app, c) async {
      _twoServers(app);
      unawaited(showOnoteDialog<void>(
          context: c,
          builder: (_) => JoinServerDialog(
              app: app,
              debugProvider: '',
              debugNotebooks: const (
                mine: [
                  ServerNotebook(id: 'n2', title: 'Holidays', level: 'manage'),
                  ServerNotebook(
                      id: 'n1', title: 'Recipes', level: 'manage', here: true),
                ],
                toJoin: [
                  ServerNotebook(
                      id: 'n4',
                      title: 'Book club',
                      owner: 'Sam',
                      joinLevel: 'read',
                      open: true),
                  ServerNotebook(
                      id: 'n5',
                      title: 'Family history',
                      owner: 'Lou',
                      joinLevel: 'write'),
                ]
              ))));
      await t.pumpAndSettle();
      await t.tap(find.text("Eric's notebooks"));
    },
    'server-join-many': (t, app, c) async {
      for (var i = 1; i <= 12; i++) {
        File('${app.workspacePath}/servers/org-$i/account.json')
          ..createSync(recursive: true)
          ..writeAsStringSync(jsonEncode({
            'origin': 'https://notes$i.example',
            'org': 'org-$i',
            'orgName': i < 3 ? 'Chess club' : 'Class server $i',
            'kind': 'school',
            'device': 'dev',
            'name': 'Eric',
            'state': 'pending',
          }));
      }
      unawaited(showJoinServerDialog(c, app));
      await t.pumpAndSettle();
      await t.tap(find.text('Class server 10'));
    },
    'server-join-details': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) =>
            JoinServerDialog(app: app, debugFound: _physicsLookup()))),
    'server-join-waiting': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => JoinServerDialog(
            app: app, debugFound: _physicsLookup(), debugWaiting: true))),
    // Join, on a server that also lets people sign in with Google or Microsoft.
    'server-join-signin': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => JoinServerDialog(app: app, debugProvider: 'google'))),
    'server-join-signing-in': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => JoinServerDialog(
            app: app, debugProvider: 'google', debugSigningIn: true))),
    // Account sign-in: an admin has connected Google; the person's own account is linked.
    'server-signin-settings': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => ServerSignInDialog(
            origin: 'https://notes.school.example',
            isAdmin: true,
            call: (m, p, {body}) async => {},
            debugAnswer: {
              'provider': 'google',
              'tenant': '',
              'clientId': '1234567890-abc.apps.googleusercontent.com',
              'hasSecret': true,
              'domains': ['school.example'],
              'required': true,
              'redirect': 'https://notes.school.example/auth/callback',
              'linked': [
                {'provider': 'google', 'email': 'ms.patel@school.example'}
              ],
            }))),
    'server-join-notebook': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) =>
            JoinServerDialog(app: app, debugFound: _recipesLookup()))),
    'share': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => ShareDialog(
            sharing: _NoServer(),
            title: 'Recipes',
            debugState: ShareState.fromJson({
              'codes': [
                {'id': 'c1', 'short': '482 9167', 'level': 'read', 'mode': 'approve'},
              ],
              'people': [
                {'person': 'p0', 'name': 'Eric', 'level': 'manage', 'owner': true},
                {'person': 'p1', 'name': 'Kim Nguyen', 'level': 'write', 'owner': false},
                {'person': 'p2', 'name': 'Sam', 'level': 'read', 'owner': false},
              ],
              'requests': [
                {'id': 'r1', 'name': 'Lou', 'level': 'read',
                  'created': DateTime.now().millisecondsSinceEpoch},
              ],
              'discover': {'level': 'read', 'mode': 'approve'},
            })))),
    // Share with More options open: the code to read out, the web, who can find it.
    'share-more': (t, app, c) async {
      unawaited(showOnoteDialog<void>(
          context: c,
          builder: (_) => ShareDialog(
              sharing: _NoServer(),
              title: 'Maths Term 3',
              debugState: ShareState.fromJson({
                'codes': [
                  {'id': 'c1', 'short': '482 9167', 'level': 'read', 'mode': 'approve'},
                ],
                'people': [
                  {'person': 'p0', 'name': 'Eric', 'level': 'manage', 'owner': true},
                ],
                'web': {'on': true, 'allowed': true},
                'requests': [],
              }))));
      await t.pumpAndSettle();
      await t.tap(find.text(app.strings.shareMoreOptions));
    },
    // Share, the menu behind a person: View, Edit, and the tick under Edit.
    'share-person-menu': (t, app, c) async {
      unawaited(showOnoteDialog<void>(
          context: c,
          builder: (_) => ShareDialog(
              sharing: _NoServer(),
              title: 'Recipes',
              debugState: ShareState.fromJson({
                'codes': [
                  {'id': 'c1', 'short': 'K7QM-2XPA', 'level': 'read', 'mode': 'approve'},
                ],
                'people': [
                  {'person': 'p0', 'name': 'Eric', 'level': 'manage', 'owner': true},
                  {'person': 'p1', 'name': 'Kim Nguyen', 'level': 'manage', 'owner': false},
                  {'person': 'p2', 'name': 'Sam', 'level': 'read', 'owner': false},
                ],
                'requests': [],
              }))));
      await t.pumpAndSettle();
      await t.tap(find.text(app.strings.serverCanManage));
    },
    // Ready-made layouts and the class notebook import (Eric, 26 Dec 2026).
    'layout-new-notebook': (t, app, c) async =>
        unawaited(promptNewNotebook(c, app, offerImport: true)),
    'layout-class-found': (t, app, c) async => unawaited(confirmClassNotebook(
        c,
        detectClassNotebook(const [
          '_Collaboration Space',
          '_Content Library',
          '_Teacher Only',
          'Sam Chen',
          'Priya Nair',
          'Alex Wong'
        ])!)),
    'layout-send-class': (t, app, c) async {
      _twoServers(app);
      for (final g in const [
        '_Collaboration Space',
        '_Content Library',
        '_Teacher Only',
        'Sam Chen',
        'Priya Nair',
        'Alex Wong'
      ]) {
        app.addSectionGroup();
        final id = app.nodes
            .lastWhere((n) => n.kind == NodeKind.sectionGroup)
            .id;
        app.renameNode(id, g);
      }
      await t.pump();
      unawaited(showSendClassDialog(c, app, app.notebookId ?? '',
          debugTeams: [
            (
              account: app.serverAccounts().first,
              spaceId: 'sp1',
              name: 'Year 10 Science'
            )
          ],
          debugPeople: const [
            ServerPerson(id: 'p1', name: 'Sam Chen'),
            ServerPerson(id: 'p2', name: 'Priya Nair'),
            ServerPerson(id: 'p3', name: 'Alex Wong'),
          ]));
    },
    'layout-save': (t, app, c) async {
      _twoServers(app);
      unawaited(showSaveLayoutDialog(c, app, app.notebookId ?? ''));
    },
    'server-setup': (t, app, c) async =>
        unawaited(showSetupServerDialog(c, app)),
    'server-setup-where': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 5))),
    'server-setup-cf-key': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 6))),
    'server-setup-cf-working': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 7))),
    'server-finish': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, finish: true))),
    'server-setup-docker-check': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 10))),
    'server-setup-docker-missing': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 13))),
    'server-setup-docker-key': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 11))),
    'server-setup-docker-working': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 12))),
    'server-setup-first': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 14))),
    'server-setup-about': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 2))),
    'server-setup-recovery': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(
            app: app,
            debugStep: 3,
            debugRecovery: 'K7QM-2XPA-9RTB-4WCE-H8NV-3JDF'))),
    'server-setup-updated': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 8))),
    'server-setup-ready': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => SetupServerDialog(app: app, debugStep: 4))),
    'servers': (t, app, c) async => unawaited(showServersDialog(c, app)),
    'servers-recover': (t, app, c) async =>
        unawaited(showRecoverChoiceDialog(c, app)),
    // A setup that stopped part way, listed beside a finished server.
    'servers-not-finished': (t, app, c) async {
      _twoServers(app);
      await t.runAsync(() => app.savePendingServer(PendingServer(
          id: 'abc',
          worker: 'notes',
          serverName: 'Eric’s notebooks',
          adminName: 'Eric',
          personal: false,
          together: false,
          origin: 'https://notes.example.org')));
      unawaited(showServersDialog(c, app));
    },
    'server-recover': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c, builder: (_) => RecoverServerDialog(app: app))),
    'server-recover-new': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => RecoverServerDialog(
            app: app, debugNew: 'K7QM-2XPA-9RTB-4WCE-H8NV-3JDF'))),
    // Two servers joined: one approved, one still waiting for an answer.
    'servers-joined': (t, app, c) async {
      _twoServers(app);
      unawaited(showServersDialog(c, app));
    },
    // Adding a device, step by step on both devices, and Your devices (§7j-2).
    'add-device': (t, app, c) async {
      _myDevices(app);
      unawaited(showOnoteDialog<void>(
          context: c,
          builder: (_) => AddDeviceDialog(app: app, debug: (
                code: 'K7Q-4XH-9TP',
                waits: true,
                found: null,
                done: false,
                signIn: null
              ))));
    },
    'add-device-older': (t, app, c) async {
      _twoServers(app);
      unawaited(showOnoteDialog<void>(
          context: c,
          builder: (_) => AddDeviceDialog(app: app, debug: (
                code: '7HMV-Q2KD',
                waits: false,
                found: null,
                done: false,
                signIn: 'google'
              ))));
    },
    for (final done in [false, true])
      'add-device-${done ? 'done' : 'yours'}': (t, app, c) async {
        _myDevices(app);
        unawaited(showOnoteDialog<void>(
            context: c,
            builder: (_) => AddDeviceDialog(app: app, debug: (
                  code: 'K7Q-4XH-9TP',
                  waits: true,
                  found: _card('Study desktop', 2),
                  done: done,
                  signIn: null
                ))));
      },
    for (final waiting in [false, true])
      'add-device-join-${waiting ? 'wait' : 'who'}': (t, app, c) async {
        app.setThisComputerName('Study desktop');
        unawaited(showOnoteDialog<void>(
            context: c,
            builder: (_) => JoinServerDialog(
                app: app,
                debugWaiting: waiting,
                debugPerson: (
                  card: _card('Ideapad', 1, 'macos'),
                  person: 'Eric',
                  server: 'Home'
                ))));
      },
    'add-device-list': (t, app, c) async {
      _myDevices(app);
      unawaited(showYourDevicesDialog(c, app));
    },
    'add-device-none': (t, app, c) async {
      app.setThisComputerName('Ideapad');
      unawaited(showYourDevicesDialog(c, app));
    },
    'add-device-remove': (t, app, c) async {
      _myDevices(app);
      final all = app.ownDevices.entries();
      final d = all.firstWhere((e) => e.name == 'Study desktop');
      unawaited(showOnoteDialog<void>(
          context: c,
          builder: (_) =>
              RemoveDeviceDialog(d, added: app.ownDevices.addedByIt(d))));
    },
    'add-device-removed': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => RemovedDeviceDialog(
            name: 'Study desktop',
            servers: const {'a': 'Home', 'b': 'Riverside', 'c': 'Work'},
            remove: () async => const {
                  'a': SignedOut.yes,
                  'b': SignedOut.away,
                  'c': SignedOut.notHere,
                }))),
    'server-window': (t, app, c) async =>
        _serverWindowShot(app, c, ServerWindowPage.notebooks),
    'server-window-teams': (t, app, c) async =>
        _serverWindowShot(app, c, ServerWindowPage.notebooks, school: true),
    'server-window-account': (t, app, c) async =>
        _serverWindowShot(app, c, ServerWindowPage.account),
    'server-window-people': (t, app, c) async =>
        _serverWindowShot(app, c, ServerWindowPage.people, school: true),
    'server-window-overview': (t, app, c) async => _serverWindowShot(
        app, c, ServerWindowPage.overview,
        school: true,
        overview: OverviewFacts(updates: const {
          'version': '1.1.4',
          'available': {'version': '1.2.0'}
        }, backups: {
          'supported': true,
          'last': {
            'ok': true,
            'at': DateTime(2027, 1, 2, 2, 10).millisecondsSinceEpoch,
            'bytes': 4200000
          }
        }, people: 14)),
    'server-window-overview-well': (t, app, c) async => _serverWindowShot(
        app, c, ServerWindowPage.overview,
        overview: OverviewFacts(updates: const {
          'version': '1.1.4'
        }, backups: {
          'supported': true,
          'last': {
            'ok': true,
            'at': DateTime(2027, 1, 2, 2, 10).millisecondsSinceEpoch,
            'bytes': 4200000
          }
        }, people: 2)),
    'server-window-server': (t, app, c) async =>
        _serverWindowShot(app, c, ServerWindowPage.server),
    'server-roles': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => AlertDialog(
            title: Text(app.strings.serverRoles),
            content: RolesPage(call: _noCall, debugListing: (
              roles: _roles,
              collections: _collections,
              rules: const [
                (domain: 'staff.riverside.example', role: 'lead'),
                (domain: 'student.riverside.example', role: 'guest'),
              ]
            ))))),
    'server-role': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => RoleDialog(
            call: _noCall,
            ticks: _roles.ticks,
            collections: _collections,
            role: _roles.items.last))),
    'server-role-new': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => RoleDialog(
            call: _noCall, ticks: _roles.ticks, collections: const []))),
    'server-person': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => PersonRolesDialog(
            call: _noCall,
            person: const {
              'id': 'p2',
              'name': 'Mr Okafor',
              'email': 'okafor@staff.riverside.example',
              'role': 'lead',
              'roles': ['lead', 'maths'],
              'status': 'active'
            },
            roles: _roles,
            isMe: false,
            canGive: true,
            collections: _collections))),
    'server-people-roles': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => ServerPeopleDialog(
            kind: 'organisation',
            origin: 'https://notes.riverside.example',
            me: 'me',
            call: _noCall,
            debugListing: PeopleListing(roles: _roles, people: const [
              {'id': 'me', 'name': 'Ms Patel', 'email': 'patel@staff.riverside.example', 'role': 'admin', 'roles': ['admin'], 'status': 'active'},
              {'id': 'p2', 'name': 'Mr Okafor', 'email': 'okafor@staff.riverside.example', 'role': 'lead', 'roles': ['lead', 'maths'], 'status': 'active'},
              {'id': 'p3', 'name': 'Sam Lee', 'role': 'member', 'roles': ['member'], 'status': 'active'},
              {'id': 'p4', 'name': 'Kim Nguyen', 'role': 'member', 'roles': ['guest'], 'status': 'suspended'},
              {'id': 'p5', 'name': 'Dev Rao', 'role': 'member', 'roles': ['maths'], 'status': 'active'},
            ], requests: const [], staffCode: 'K7QM-2XPA')))),
    'server-share-roles': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) =>
            ShareDialog(sharing: _NoOrgServer(), title: 'Fractions'))),
    'server-people': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => ServerPeopleDialog(
            kind: 'school',
            origin: 'https://notes.riverside.example',
            me: 'me',
            call: (m, p, {body}) async => throw UnimplementedError(),
            debugListing: PeopleListing(people: [
              {'id': 'me', 'name': 'Ms Patel', 'role': 'admin', 'status': 'active'},
              {'id': 'p2', 'name': 'Mr Okafor', 'role': 'lead', 'status': 'active'},
              {'id': 'p3', 'name': 'Sam Lee', 'role': 'member', 'status': 'active'},
              {'id': 'p4', 'name': 'Kim Nguyen', 'role': 'member', 'status': 'suspended'},
              {
                'id': 'p5',
                'name': 'Dev Rao',
                'role': 'admin',
                'status': 'active',
                'askUntil': DateTime(2026, 12, 30).millisecondsSinceEpoch
              },
            ], approvals: [
              {
                'id': 'a1',
                'by': 'Dev Rao',
                'label': 'notebook.delete',
                'target': 'Year 9 maths',
                'mine': false
              },
            ], canApprove: true, requests: [
              {'id': 'r1', 'scope': 'staff', 'name': 'Lou Brown'},
              {'id': 'r2', 'scope': 'space', 'name': 'Ari Chen'},
            ], staffCode: 'K7QM-2XPA')))),
    'server-activity': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => ServerActivityDialog(null,
            debugEntries: [
              for (final (i, e) in [
                ('p5', 'admin.request', '{"what":"signin.orgs"}'),
                ('p2', 'notebook.share.add', '{"person":"p4"}'),
                ('me', 'space.member-add', '{"person":"p5"}'),
                ('me', 'collection.create', '{"name":"Science"}'),
                ('me', 'person.sign-in-code', '{"person":"p4"}'),
                ('p4', 'person.rename', '{}'),
                ('me', 'server.update-started', '{}'),
              ].indexed)
                AuditEntry({
                  'id': 7 - i,
                  'at': DateTime(2026, 12, 23, 9 - i).millisecondsSinceEpoch,
                  'actor': e.$1,
                  'action': e.$2,
                  'target': 't',
                  'detail': e.$3,
                })
            ],
            debugNames: const {
              'me': 'Ms Patel',
              'p2': 'Mr Okafor',
              'p4': 'Ann Lee',
              'p5': 'Dev Rao'
            },
            debugCheck: const AuditCheck.ok(7, 0)))),
    'server-mail': (t, app, c) async {
      unawaited(showOnoteDialog<void>(
          context: c,
          builder: (_) => ServerMailDialog(
              (m, p, {body}) async => {'configured': false})));
      await t.pumpAndSettle();
      await t.enterText(
          find.descendant(
              of: find.byType(ServerMailDialog),
              matching: find.byType(TextField)).first,
          'office@gmail.com');
    },
    'server-mail-other': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => ServerMailDialog((m, p, {body}) async => {
              'configured': true,
              'address': 'office@riverside.example',
              'host': 'smtp.riverside.example',
              'port': 587,
              'user': 'office',
              'to': ['alex@riverside.example', 'it@riverside.example'],
              'last': {
                'at': DateTime(2026, 12, 23, 9).millisecondsSinceEpoch,
                'ok': false
              },
            }))),
    // Managing in a browser, turned on, with two browsers signed in (docs/server/31).
    'server-browser': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => AlertDialog(
            title: Text(L.of(c).serverHeading),
            content: SizedBox(
                width: 560,
                child: ServerBrowserSection(
                    account: _serverAccount(app, school: true),
                    debugAnswer: {
                      'can': true,
                      'allowed': true,
                      'items': [
                        for (final (who, browser, hour) in const [
                          ('Eric', 'Firefox', 9),
                          ('Maya Cohen', 'Edge', 8),
                        ])
                          {
                            'device': browser,
                            'person': who,
                            'name': who,
                            'label': browser,
                            'lastSeen': DateTime(2027, 1, 2, hour, 41)
                                .millisecondsSinceEpoch,
                          }
                      ],
                    }))))),
    'server-updates': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => ServerUpdatesDialog(
            orgName: "Eric's notebooks",
            origin: 'https://notes.example.workers.dev',
            call: (m, p, {body}) async => throw UnimplementedError(),
            debugAnswer: const {
              'auto': true,
              'time': '03:00',
              'version': '1.0.0',
              'available': {'version': '1.1.0', 'urgent': false, 'notes': ''},
              'history': [],
              'state': {'phase': 'idle'},
              'canInstall': null,
            }))),
    'font': (t, app, c) async {
      // Read first: the window waits for the device's list of fonts.
      await t.runAsync(SystemFonts.families);
      unawaited(showFontPicker(c));
    },
    // A link to a file on this device: making one, and the question a click
    // asks (issue #117).
    for (final (name, open) in <(String, void Function(BuildContext))>[
      ('first-close', showFirstCloseNote),
      ('link', (c) => showLinkDialog(c, label: 'slides')),
      ('link-page', (c) => showLinkDialog(c, label: 'slides', pages: _somePages)),
      ('link-file', (c) => showLinkDialog(c,
          label: 'slides', target: 'file:///home/sam/Uni/Slides/week1.pdf')),
      ('link-file-open', (c) => openFileLink(
          c, Uri.file(p.absolute('pubspec.yaml')).toString())),
    ])
      name: (t, app, c) async {
        FileLink.debugSupported = true;
        addTearDown(() => FileLink.debugSupported = null);
        open(c);
      },
    // Cloudflare's server: its history to go back to, and the copy elsewhere.
    'server-go-back': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => ServerBackupsDialog(
            orgName: "Eric's notebooks",
            copies: ArchiveCopies(
                current: () => null, start: (_) async => '', stop: () {}),
            call: (m, p, {body}) async => p.startsWith('/api/v1/org/rollback')
                ? {
                    'available': true,
                    'earliest':
                        DateTime(2026, 11, 24).millisecondsSinceEpoch,
                    'latest': DateTime(2026, 12, 23).millisecondsSinceEpoch,
                  }
                : p.startsWith('/api/v1/org/offsite')
                    ? {'configured': false}
                    : p.startsWith('/api/v1/org/backups')
                        ? {'supported': false}
                        : {
                            'auto': true,
                            'time': '03:00',
                            'version': '1.0.0',
                            'available': null,
                            'history': [],
                            'state': {'phase': 'idle'},
                            'canInstall': null,
                          }))),
    for (final code in [false, true])
      code ? 'server-copy-code' : 'server-copy-place': (t, app, c) async {
        unawaited(showOnoteDialog<void>(
            context: c,
            builder: (_) => ServerBackupsDialog(
                orgName: "Eric's notebooks",
                call: (m, p, {body}) async => switch (p) {
                      '/api/v1/org/offsite' => {
                          'configured': false,
                          'kinds': ['s3', 'webdav', 'google', 'microsoft']
                        },
                      '/api/v1/org/offsite/sign-in' => {
                          'state': 'waiting',
                          'code': 'GQVQ-JKEC',
                          'url': 'https://www.google.com/device',
                          'interval': 500
                        },
                      '/api/v1/org/rollback' => {'available': false},
                      '/api/v1/org/backups' => {'supported': false},
                      _ => {
                          'auto': true,
                          'time': '03:00',
                          'version': '1.0.0',
                          'available': null,
                          'history': [],
                          'state': {'phase': 'idle'},
                          'canInstall': null,
                        }
                    })));
        await t.pumpAndSettle();
        final l = L.of(c);
        final button =
            find.widgetWithText(OutlinedButton, l.serverOffsiteButton);
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField).last, "Eric's notebooks");
        await t.pump();
        if (code) {
          await t.tap(find.widgetWithText(FilledButton, l.serverOffsiteSignIn));
          await t.pump();
          await t.pump(const Duration(milliseconds: 300));
          addTearDown(() => t.pumpWidget(const SizedBox()));
        }
      },
    'server-backups': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => ServerBackupsDialog(
            orgName: "Eric's notebooks",
            call: (m, p, {body}) async => p.startsWith('/api/v1/org/backups')
                ? {
                    'supported': true,
                    'time': '02:00',
                    'keep': 14,
                    'last': {
                      'ok': true,
                      'at': DateTime(2026, 12, 22, 2).millisecondsSinceEpoch,
                      'bytes': 41 * 1024 * 1024,
                      'check': {'ok': true, 'databases': 3, 'files': 2},
                    },
                    'key': {
                      'set': true,
                      'at': DateTime(2026, 12, 22).millisecondsSinceEpoch
                    },
                    'list': [
                      {
                        'name': 'nightly-20261222-020000',
                        'at': DateTime(2026, 12, 22, 2).millisecondsSinceEpoch,
                        'encrypted': true
                      }
                    ],
                  }
                : {
                    'auto': true,
                    'time': '03:00',
                    'version': '1.0.0',
                    'available': null,
                    'history': [],
                    'state': {'phase': 'idle'},
                    'canInstall': null,
                  }))),
    'server-address': (t, app, c) async {
      final ws = Directory.systemTemp.createTempSync('onote_shot_address_');
      Directory('${ws.path}/servers/org1').createSync(recursive: true);
      File('${ws.path}/servers/org1/account.json').writeAsStringSync(jsonEncode({
        'origin': 'https://old.example',
        'org': 'org1',
        'device': 'dev1',
        'state': 'approved',
      }));
      final account = ServerAccount.all(ws.path).single;
      unawaited(showOnoteDialog<void>(
          context: c,
          builder: (_) => ChangeAddressDialog(app: app, account: account)));
    },
    'move-to-server': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => MoveToServerDialog(
            title: 'Kitchen',
            targets: [
              MoveTarget(
                  name: "Eric's notebooks",
                  address: 'notes.example.workers.dev',
                  move: (_) async => null)
            ],
            debugProgress: 0.4))),
    'move-to-server-choose': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => MoveToServerDialog(
            title: 'Kitchen',
            targets: [
              MoveTarget(
                  name: "Eric's notebooks",
                  address: 'openote.alex.workers.dev',
                  move: (_) async => null),
              MoveTarget(
                  name: "Eric's notebooks",
                  address: 'openote-2.alex.workers.dev',
                  move: (_) async => null),
              MoveTarget(
                  name: 'Riverside High School',
                  address: 'riverside.example.org',
                  move: (_) async => null),
              MoveTarget(
                  name: 'Chess club',
                  address: 'chess.example.org',
                  move: (_) async => null),
            ]))),
    'move-to-server-cloud': (t, app, c) async => unawaited(showOnoteDialog<void>(
        context: c,
        builder: (_) => MoveToServerDialog(
            title: 'Kitchen',
            targets: [
              MoveTarget(
                  name: "Eric's notebooks",
                  address: 'notes.example.workers.dev',
                  move: (_) async => null)
            ],
            leaves: 'Google Drive'))),
    'open-folder': (t, app, c) async => unawaited(openNotebookFromFolder(c, app,
        messenger: ScaffoldMessenger.of(c))),
    'open-notice': (t, app, c) async => unawaited(showOpenNotebookNotice(
        c,
        OpenNotebookResult(
            OpenNotebookOutcome.failed, app.strings.openBusy('Biology 101'),
            details: 'details'))),
    'lock': (t, app, c) async =>
        unawaited(askNewPasscode(c, 'Week 3')),
    // Two versions of a box (conflict copies, 3 December): the status bar's
    // link under it, Keep both chosen.
    'two-versions': (t, app, c) async {
      Map<String, dynamic> box(String text) => {
            'id': 'v',
            'type': 'text',
            'x': 0,
            'y': 0,
            'content': {'text': text}
          };
      app.debugSetVersionChoices(app.notebookId!, [
        BoxVersions(
            pageId: app.pageId!,
            blockId: 'v',
            current: box('Momentum is mass times velocity, p = mv.'),
            others: [box('Momentum is mass times velocity. Conserved in a closed system.')]),
      ]);
      await t.pumpAndSettle();
      unawaited(showTwoVersionsDialog(c, app));
    },
    // Merging notebooks: opened from the open notebook, a second ticked,
    // into a new notebook with its name typed.
    'merge': (t, app, c) async {
      FreeSpace.overrideForTest = (_) => 1 << 40;
      addTearDown(() => FreeSpace.overrideForTest = null);
      unawaited(showMergeDialog(c, app, from: app.notebookId));
      await t.pumpAndSettle();
      await t.tap(find.descendant(
          of: find.byType(MergeDialog), matching: find.text('Chemistry')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('merge-name')), 'Year 12');
      // A blinking cursor never lets the picture settle.
      FocusManager.instance.primaryFocus?.unfocus();
    },
    // The OneNote window's first screen: a file, or signing in, and which
    // accounts can sign in.
    'onenote': (t, app, c) async => unawaited(showOneNoteCloudDialog(c, app)),
    // A pasted link being brought in, and one Microsoft stopped answering.
    'onenote-link-progress': (t, app, c) async =>
        _linkShot(t, app, c, stops: false),
    'onenote-link-stopped': (t, app, c) async =>
        _linkShot(t, app, c, stops: true),
    // Add notebook, open: one OneNote item, and Restore a backup.
    'add-notebook': (t, app, c) async {
      unawaited(showNotebookManager(c, app));
      await t.pumpAndSettle();
      await t.tap(find.text(app.strings.nbmAdd));
    },
    // Add notebook, Import: where a notebook can come from.
    'add-notebook-import': (t, app, c) async {
      unawaited(showNotebookManager(c, app));
      await t.pumpAndSettle();
      await t.tap(find.text(app.strings.nbmAdd));
      await t.pumpAndSettle();
      await t.tap(find.text(app.strings.nbmImport));
    },
    // Restoring a notebook: its dates, each with Restore.
    'restore-backup': (t, app, c) async {
      final dir = await t.runAsync(
          () => Directory.systemTemp.createTemp('onote_shot_restore_'));
      addTearDown(() => dir!.delete(recursive: true).catchError((_) => dir));
      final holder = '${dir!.path}${Platform.pathSeparator}Biology 101.onotebook';
      for (final d in const ['2026-11-30_093000', '2026-11-28_164500',
          '2026-11-21_101500']) {
        Directory('$holder${Platform.pathSeparator}$d')
            .createSync(recursive: true);
      }
      unawaited(showBackupsOf(c, app, holder));
    },
    // Largest files: made-up pages, sizes and files.
    'largest-files': (t, app, c) =>
        _showLargestFilesMadeUp(c, (r) => r.pageId == 'p3'),
    'largest-files-bin': (t, app, c) => _showLargestFilesMadeUp(
        c, (r) => r.group == LargestGroup.recycleBin),
    // The OneNote list with two ticked and One notebook chosen.
    'onenote-several': (t, app, c) async {
      SecretStore.debugBackend = {'onenote.graph.refresh': 'GOOD'};
      GraphAuth.debugTokenEndpoint =
          (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
      GraphClient.debugFetch = (url) async => (
            200,
            '{"value":[{"id":"nb1","displayName":"Physics"},'
                '{"id":"nb2","displayName":"History"},'
                '{"id":"nb3","displayName":"English"}]}',
            <String, String>{}
          );
      addTearDown(() {
        SecretStore.debugBackend = null;
        GraphAuth.debugTokenEndpoint = null;
        GraphClient.debugFetch = null;
      });
      unawaited(showOneNoteCloudDialog(c, app));
      await t.pumpAndSettle();
      await t.tap(find.textContaining(app.strings.oneNoteCloudContinue));
      await t.pumpAndSettle();
      await t.tap(find.text('Physics'));
      await t.tap(find.text('History'));
      await t.pumpAndSettle();
      await t.tap(find.text(app.strings.oneNoteAsOne));
      await t.pumpAndSettle();
      await t.enterText(
          find.byKey(const ValueKey('onenote-merge-name')), 'Year 12');
      // A blinking cursor never lets the picture settle.
      FocusManager.instance.primaryFocus?.unfocus();
    },
    // The code language picker: Recent above the groups.
    'code-language': (t, app, c) async {
      unawaited(showCodeLanguagePicker(c,
          current: 'python', recent: const ['python', 'sql', 'cpp']));
      await t.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
    },
    // The Diagram window: Recent, then every kind by its picture.
    'diagram': (t, app, c) async {
      unawaited(showDiagramPicker(c, recent: const ['flowchart', 'database']));
      await t.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
    },
    for (final (name, down) in const [('below', 620.0), ('end', 3000.0)])
      'diagram-$name': (t, app, c) async {
        unawaited(showDiagramPicker(c));
        await t.pumpAndSettle();
        await t.drag(find.byType(ListView).last, Offset(0, -down));
        await t.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
      },
    'diagram-search': (t, app, c) async {
      unawaited(showDiagramPicker(c));
      await t.pumpAndSettle();
      await t.enterText(
          find.descendant(
              of: find.byType(DiagramPicker), matching: find.byType(TextField)),
          'tree');
      await t.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
    },
    // The same picker while searching: one list, the top row tinted.
    'code-language-search': (t, app, c) async {
      unawaited(showCodeLanguagePicker(c, current: 'text'));
      await t.pumpAndSettle();
      await t.enterText(
          find.descendant(
              of: find.byType(CodeLanguagePicker),
              matching: find.byType(TextField)),
          'java');
      await t.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
    },
  };
  for (final d in dialogs.entries) {
    for (final size in const [Size(1920, 1025), Size(1366, 768)]) {
      testWidgets('dialog ${d.key} ${size.width.toInt()}', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        await device(t, 'dialog_${d.key}_${size.width.toInt()}', size,
            touch: false,
            act: d.value,
            more: d.key == 'merge'
                ? const ['Chemistry', 'School']
                : d.key == 'manage-team'
                    ? const ['Team material', 'Shared']
                    : const []);
      });
    }
  }

  for (final k in const [
    'server-setup', 'server-setup-where', 'server-setup-first', 'server-setup-cf-key',
    'server-setup-cf-working', 'server-setup-about', 'server-setup-recovery',
    'server-setup-ready', 'server-finish', 'servers', 'servers-recover',
    'server-recover', 'server-window', 'server-window-overview',
    'server-window-people', 'server-window-account', 'server-window-server',
    'server-window-teams', 'server-roles', 'server-role', 'server-role-new',
    'server-person', 'server-people', 'server-activity', 'server-browser',
    'server-go-back', 'server-backups', 'server-updates', 'server-mail',
    'server-signin-settings', 'server-address', 'share', 'share-more',
    'diagram', 'diagram-search', 'layout-save', 'layout-new-notebook',
    'server-join', 'add-device', 'add-device-list',
  ]) {
    for (final b in Brightness.values) {
      testWidgets('guidepic $k ${b.name}', (t) async {
        if (!_enabled) return markTestSkipped('x');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        // As in a release: the Class layout is parked.
        final was = Features.classes;
        guideScale = 2;
        if (k == 'layout-new-notebook') Features.classes = false;
        try {
          await device(t, 'guidepic_${k}_${b.name}', const Size(1366, 768),
              b: b, touch: false, act: dialogs[k], more: const []);
        } finally {
          Features.classes = was;
          guideScale = 1;
        }
      });
    }
  }
  // Panels: tags on the right, the planner along the bottom.
  for (final b in Brightness.values) {
    testWidgets('guidepic panels ${b.name}', (t) async {
      guideScale = 2;
      addTearDown(() => guideScale = 1);
      await run(t, 'guidepic_panels_${b.name}', brightness: b, arrange: (a) {
        a.movePanel(SidePanelKind.tags, DockEdge.right);
        a.movePanel(SidePanelKind.planner, DockEdge.bottom);
      });
    });
  }
  for (final k in const ['guide-export','guide-bin','versions-page','add-notebook-import','onenote','sync-backup','restore-backup']) {
    testWidgets('guidepic $k', (t) async {
      if (!_enabled) return markTestSkipped('x');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      guideScale = 2;
      addTearDown(() => guideScale = 1);
      for (final b in Brightness.values) {
        await device(t, 'guidepic_${k}_${b.name}', const Size(1366, 768), b: b,
            touch: false, act: dialogs[k], more: const []);
      }
    });
  }
  testWidgets('dialog manage-team dark', (t) async {
    if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await device(t, 'dialog_manage-team_dark', const Size(1366, 768),
        b: Brightness.dark,
        touch: false,
        act: dialogs['manage-team']!,
        more: const ['Team material', 'Shared']);
  });

  // The server screens on a phone (390 x 844, touch): they must fit and not
  // overflow. Pictures in goldens/dialog_<name>_phone.png.
  for (final d in dialogs.entries.where((d) =>
      d.key.startsWith('server') ||
      d.key.startsWith('add-device') ||
      d.key.startsWith('diagram') ||
      d.key == 'share' ||
      d.key == 'share-more')) {
    testWidgets('dialog ${d.key} phone', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await device(t, 'dialog_${d.key}_phone', const Size(390, 844),
          touch: true, act: d.value, more: const []);
    });
  }

  // The server screens where words run long and room is short: German and
  // French, dark, in a small window and at a larger size. A screen that does
  // not fit fails here with an overflow, before anyone meets it.
  for (final d in dialogs.entries.where((d) => d.key.startsWith('server'))) {
    for (final (lang, dark, size, scale) in const [
      ('de', true, Size(900, 600), 1.0),
      ('fr', false, Size(800, 560), 1.5),
    ]) {
      testWidgets('dialog ${d.key} $lang ${size.width.toInt()} x$scale', (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        await device(t, 'dialog_${d.key}_${lang}_small', size,
            b: dark ? Brightness.dark : Brightness.light,
            touch: false,
            act: d.value,
            lang: lang,
            scale: scale);
      });
    }
  }

  // Keyboard only: Tab must reach something in every server dialog, must not
  // get stuck on one control, and Escape must close it (a dialog that is busy
  // working is left out). Each focused control must have a size to draw a
  // focus ring on.
  for (final d in dialogs.entries.where((d) => d.key.startsWith('server') &&
      !d.key.contains('window') && !d.key.contains('working') &&
      !d.key.contains('signing-in'))) {
    testWidgets('keyboard ${d.key}', (t) async {
      final shows = d.key == 'server-join-chosen' || d.key == 'server-setup-about';
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await device(t, 'kbd_${d.key}', const Size(1100, 760), touch: false,
          act: (t, app, c) async {
        await d.value(t, app, c);
        await t.pump(const Duration(milliseconds: 400));
        final seen = <FocusNode>{};
        for (var i = 0; i < 40; i++) {
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pump(const Duration(milliseconds: 50));
          final f = FocusManager.instance.primaryFocus;
          if (f != null) {
            seen.add(f);
            final box = f.context?.findRenderObject();
            if (box is RenderBox && f.context != null && f.canRequestFocus) {
              expect(box.size.isEmpty, isFalse, reason: '${d.key}: focused a zero-size thing');
            }
          }
        }
        final controls = [
          FilledButton,
          TextButton,
          OutlinedButton,
          TextField,
        ].fold<int>(0, (n, type) {
          final inside = find.descendant(
              of: find.byType(Dialog).last, matching: find.byType(type));
          return n +
              inside.evaluate().where((e) {
                final w = e.widget;
                return w is ButtonStyleButton ? w.onPressed != null : true;
              }).length;
        });
        expect(seen.length, greaterThanOrEqualTo(controls == 0 ? 0 : controls == 1 ? 1 : 2),
            reason: '${d.key}: Tab goes nowhere or is trapped ($controls controls)');
        if (shows) {
          // A picture of where focus sits after a few Tabs.
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pump(const Duration(milliseconds: 100));
          return;
        }
        // A tooltip a focused control is showing takes the first Escape, as
        // it should; the second closes the dialog.
        final open = find.byType(Dialog).evaluate().length;
        for (var i = 0; i < open + 1 && find.byType(Dialog).evaluate().isNotEmpty; i++) {
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
          await t.pump(const Duration(milliseconds: 1200));
        }
        // The copy-to-another-place windows are made so that a stray key or
        // click cannot close them halfway; they have a Cancel to Tab to.
        if (!d.key.startsWith('server-copy')) expect(find.byType(Dialog).evaluate().length, lessThanOrEqualTo(open - 1),
            reason: '${d.key}: Escape did not close it');
      });
    });
  }

  // Screen readers: every button, switch and text box in the server screens
  // has a spoken name (its label, its tooltip or, for a box, its label or
  // hint), in every language. An icon-only button without a tooltip is the
  // usual way to fail.
  for (final lang in const ['en', 'de', 'es', 'fr', 'it', 'pt', 'zh']) {
    testWidgets('spoken names $lang', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final missing = <String>[];
      for (final d in dialogs.entries.where((d) =>
          d.key.startsWith('server') &&
          !d.key.contains('working') &&
          !d.key.contains('signing-in'))) {
        await device(t, 'names_${d.key}', const Size(1100, 760),
            touch: false, lang: lang, act: (t, app, c) async {
          final handle = t.ensureSemantics();
          await d.value(t, app, c);
          await t.pump(const Duration(milliseconds: 600));
          final root = t.binding.pipelineOwner.semanticsOwner?.rootSemanticsNode;
          void walk(SemanticsNode n) {
            final data = n.getSemanticsData();
            final hidden = data.flagsCollection.isHidden;
            final named = data.label.trim().isNotEmpty ||
                data.tooltip.trim().isNotEmpty ||
                (data.flagsCollection.isTextField &&
                    (data.hint.trim().isNotEmpty || data.value.trim().isNotEmpty));
            final f = data.flagsCollection;
            final interactive = f.isButton ||
                f.isTextField ||
                f.isToggled != Tristate.none ||
                f.isChecked != CheckedState.none;
            // The round radio inside a choice tile is read as the tile, which
            // carries the name: a named ancestor that is itself a control.
            var inNamedControl = false;
            for (var a = n.parent; a != null; a = a.parent) {
              final ad = a.getSemanticsData();
              final af = ad.flagsCollection;
              if (ad.label.trim().isNotEmpty &&
                  (af.isButton ||
                      af.isChecked != CheckedState.none ||
                      af.isToggled != Tristate.none)) {
                inNamedControl = true;
              }
            }
            if (!hidden && interactive && !named && !inNamedControl) {
              missing.add('$lang ${d.key}: ${n.rect.size} ${f.isTextField ? 'text box' : f.isButton ? 'button' : 'switch'}');
            }
            n.visitChildren((k) {
              walk(k);
              return true;
            });
          }
          if (root != null) walk(root);
          handle.dispose();
        });
      }
      expect(missing.toSet().toList(), isEmpty,
          reason: 'controls without a spoken name:\n${missing.toSet().join('\n')}');
    });
  }

  // ── The marker under a word the app corrected ──────────────────────────────
  for (final b in [Brightness.light, Brightness.dark]) {
    testWidgets('autocorrect marker ${b.name}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      app.systemLocale = () => const Locale('en', 'AU');
      final blk = Block(
          id: 'fx',
          type: BlockType.text,
          x: 0,
          y: 0,
          w: 380,
          content: {
            'text': 'We went to the lab and I think we dont',
            'autoWidth': false
          });
      app.editingBlockId = 'fx';
      t.view.physicalSize = const Size(460, 150);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(b),
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(key: key, child: child),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
                width: 380, child: TextBlockView(block: blk, app: app)),
          ),
        ),
      ));
      await t.showKeyboard(find.byType(TextField));
      const before = 'We went to the lab and I think we dont';
      t.testTextInput.updateEditingValue(const TextEditingValue(
          text: before, selection: TextSelection.collapsed(offset: before.length)));
      await t.pump();
      t.testTextInput.updateEditingValue(const TextEditingValue(
          text: '$before ',
          selection: TextSelection.collapsed(offset: before.length + 1)));
      await t.pump();
      await t.pump();
      await t.pump();
      await expectLater(
          find.byKey(key), matchesGoldenFile('goldens/autocorrect_marker_${b.name}.png'));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
      app.cancelPendingSave();
    });
  }

  // ── The hint after an automatic capital is taken back ─────────────────────
  for (final b in [Brightness.light, Brightness.dark]) {
    testWidgets('capital hint ${b.name}', (t) async {
      if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await seed(t);
      app.systemLocale = () => const Locale('en', 'AU');
      final blk = Block(
          id: 'fx',
          type: BlockType.text,
          x: 0,
          y: 0,
          w: 380,
          content: {'text': 'We went to the lab', 'autoWidth': false});
      app.editingBlockId = 'fx';
      t.view.physicalSize = const Size(560, 200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(b),
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(key: key, child: child),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
                width: 380, child: TextBlockView(block: blk, app: app)),
          ),
        ),
      ));
      await t.showKeyboard(find.byType(TextField));
      const before = 'We went to the lab. then';
      t.testTextInput.updateEditingValue(const TextEditingValue(
          text: before, selection: TextSelection.collapsed(offset: before.length)));
      await t.pump();
      t.testTextInput.updateEditingValue(const TextEditingValue(
          text: '$before ',
          selection: TextSelection.collapsed(offset: before.length + 1)));
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.backspace);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('hint-toast')), findsOneWidget);
      await expectLater(
          find.byKey(key), matchesGoldenFile('goldens/capital_hint_${b.name}.png'));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
      app.cancelPendingSave();
    });
  }

  // ── Review writing: the panel on a wide window, the sheet on a tall one ──
  for (final narrow in [false, true]) {
    for (final b in [Brightness.light, Brightness.dark]) {
      testWidgets('review writing ${narrow ? 'sheet' : 'panel'} ${b.name}',
          (t) async {
        if (!_enabled) return markTestSkipped('set ONOTE_SCREENSHOTS=1 to render');
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await seed(t);
        await t.runAsync(() async {
          final blk = app.blocks.firstWhere((x) => x.type == BlockType.text);
          blk.content['text'] = 'The lecture covered how cells recieve signals '
              'from outside. Its a process called signalling, and their are '
              'three main types.\n\nRemember to check definately before the '
              'exam, but we seperated the samples anyway .';
          app.docRevision++;
          await OnoteText.warmUp(EnglishDialect.australian);
          app.systemLocale = () => const Locale('en', 'AU');
          await app.review.refresh();
        });
        t.view.physicalSize = narrow ? const Size(900, 1200) : const Size(1440, 900);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final key = GlobalKey();
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: kOnoteLocalizations,
          supportedLocales: kOnoteLocales,
          theme: onoteTheme(b),
          darkTheme: onoteTheme(Brightness.dark),
          themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
          debugShowCheckedModeBanner: false,
          builder: (c, child) => RepaintBoundary(key: key, child: child),
          home: AppShell(app: app),
        ));
        for (var i = 0; i < 2; i++) {
          await t.pump(const Duration(milliseconds: 800));
          await t.pumpAndSettle();
        }
        app.toggleReview();
        await t.pumpAndSettle();
        app.review.openFirst();
        await t.pumpAndSettle();
        await expectLater(find.byKey(key),
            matchesGoldenFile('goldens/review_${narrow ? 'sheet' : 'panel'}_${b.name}.png'));
        app.cancelPendingSave();
      });
    }
  }
}

/// What a class code answers with, as spec 15 §5.1 draws it.
ServerLookup _recipesLookup() =>
    ServerLookup.fromAnswer('https://notes.example', {
      'scope': 'notebook',
      'org': "Eric's notebooks",
      'notebook': {'title': 'Recipes', 'owner': 'Eric'},
      'level': 'read',
      'mode': 'approve',
      'open': true,
    });

/// The Share dialog's screenshot is drawn from a fixed answer; nothing is sent.
/// The server window on [page], for a personal server or, with [school], an
/// organisation's with two teams.
/// What the server behind the window answers, so that no page is drawn with an
/// error in place of what it holds.
FakeServerAccount _windowAccount({required bool school}) {
  int at(int day, int hour) =>
      DateTime(2027, 1, day, hour).millisecondsSinceEpoch;
  final updates = {
    'auto': true,
    'time': '03:00',
    'version': '1.1.6',
    'available': null,
    'history': const [],
    'state': {'phase': 'idle', 'checkedAt': at(2, 3)},
    'canInstall': null,
    'viewer': true,
  };
  return FakeServerAccount(
      kind: school ? 'school' : 'personal',
      orgName: school ? 'Riverside High School' : "Eric's notebooks",
      origin: 'https://notes.example.workers.dev',
      spaces: school
          ? const [
              {'id': 's1', 'name': 'Year 10 Physics'},
              {'id': 's2', 'name': 'Year 10 Maths'},
            ]
          : const [],
      answers: {
        '/api/v1/org/updates': updates,
        '/api/v1/org/updates/check': updates,
        '/api/v1/org/backups': {
          'supported': true,
          'time': '02:00',
          'keep': 14,
          'last': {
            'ok': true,
            'at': at(2, 2),
            'bytes': 41 * 1024 * 1024,
            'check': {'ok': true, 'databases': 3, 'files': 2},
          },
          'key': {'set': true, 'at': at(1, 9)},
          'list': const [],
        },
        '/api/v1/org/panels': {'can': true, 'allowed': false, 'items': const []},
        '/api/v1/org/signin': {
          'provider': null,
          'redirect': 'https://notes.example.workers.dev/auth/callback',
        },
        '/api/v1/org/requests': const {
          'items': [
            {'id': 'r1', 'scope': 'staff', 'name': 'Lou Brown', 'platform': 'windows'},
            {'id': 'r2', 'scope': 'space', 'name': 'Ari Chen', 'platform': 'macos'},
            {'id': 'r3', 'scope': 'space', 'name': 'Noa Levi', 'platform': 'linux'},
          ]
        },
        '/api/v1/org/codes': const {
          'items': [
            {'scope': 'staff', 'state': 'active', 'short': 'K7QM-2XPA'}
          ]
        },
        '/api/v1/org/people': const {
          'items': [
            {'id': 'p1', 'name': 'Ms Patel', 'role': 'admin', 'roles': ['admin'], 'status': 'active'},
            {'id': 'p2', 'name': 'Mr Okafor', 'role': 'lead', 'roles': ['lead', 'maths'], 'status': 'active'},
            {'id': 'p3', 'name': 'Sam Lee', 'role': 'member', 'roles': ['member'], 'status': 'active'},
            {'id': 'p4', 'name': 'Kim Nguyen', 'role': 'member', 'roles': ['guest'], 'status': 'suspended'},
            {'id': 'p5', 'name': 'Dev Rao', 'role': 'member', 'roles': ['maths'], 'status': 'active'},
          ]
        },
        if (school) '/api/v1/org/roles': _rolesAnswer,
      });
}

void _serverWindowShot(AppState app, BuildContext c, ServerWindowPage page,
    {bool school = false, OverviewFacts? overview}) {
  final a = _windowAccount(school: school);
  unawaited(showOnoteDialog<void>(
      context: c,
      builder: (_) => ServerWindow(
          app: app,
          account: a,
          page: page,
          debugOverview: overview,
          debugListing: ServerListing(mine: [
            const ServerNotebook(
                id: 'n1', title: 'Recipes', level: 'manage', here: true),
            ServerNotebook(
                id: 'n2',
                title: 'Holidays',
                level: 'manage',
                collection: school ? 'c1' : null),
            if (school) ...const [
              ServerNotebook(
                  id: 'n6',
                  title: 'Team material',
                  level: 'read',
                  space: 's1'),
              ServerNotebook(
                  id: 'n7', title: 'Shared', level: 'write', space: 's1'),
              ServerNotebook(
                  id: 'n8', title: 'My work', level: 'write', space: 's1'),
            ] else
              const ServerNotebook(
                  id: 'n3',
                  title: 'Garden plans',
                  owner: 'Kim Nguyen',
                  level: 'write',
                  here: true),
          ], collections: school
              ? const [ServerCollection(id: 'c1', name: 'Year 10')]
              : const [], toJoin: const [
            ServerNotebook(
                id: 'n4',
                title: 'Book club',
                owner: 'Sam',
                joinLevel: 'read',
                open: true),
            ServerNotebook(
                id: 'n5',
                title: 'Family history',
                owner: 'Lou',
                joinLevel: 'write',
                waiting: true),
          ],
              waiting: school ? 3 : null,
              othersMayAdd: school ? null : false,
              shareGb: school ? null : 5,
              devicesUsed: 1,
              maxDevices: school ? 1 : 10,
              selfAddSetting: school ? false : true,
              maxEditable: true))));
}

class _NoServer implements ShareActions {
  @override
  String get address => 'https://notes.example';
  @override
  String? get me => 'p0';
  @override
  bool get links => true;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnsupportedError('no server');
}

/// The same on an organisation's server, which shares by name.
class _NoOrgServer extends _NoServer {
  @override
  bool get links => false;

  @override
  Future<List<({String id, String? name})>> roles() async =>
      const [(id: 'lead', name: null), (id: 'maths', name: 'Maths staff')];

  @override
  Future<List<({String id, String name})>> teams() async => const [];

  @override
  Future<ShareState> load() async => ShareState.fromJson(const {
        'codes': [],
        'people': [
          {'person': 'p0', 'name': 'Eric', 'level': 'manage', 'owner': true},
          {'person': 'p1', 'name': 'Kim Nguyen', 'level': 'write', 'owner': false},
        ],
        'roles': [
          {'role': 'lead', 'name': null, 'level': 'read', 'agreed': 'read', 'via': 'share', 'people': 6},
          {'role': 'maths', 'name': 'Maths staff', 'level': 'write', 'agreed': null, 'via': 'collection', 'people': 4},
        ],
        'requests': [],
      });
}

/// The roles of Riverside High School, with one it made itself.
final _roles = ServerRoles.fromJson(_rolesAnswer);

const _rolesAnswer = <String, dynamic>{
  'default': 'member',
  'admins': 2,
  'permissions': [
    'notebooks.make', 'notebooks.share', 'teams.make', 'teams.run',
    'collections.arrange', 'layouts.shared', 'people.see', 'people.letIn',
    'people.manage', 'activity.see', //
  ],
  'items': [
    {'id': 'manager', 'name': null, 'people': 1, 'removable': true,
      'can': ['notebooks.make', 'notebooks.share', 'teams.make', 'people.manage'], 'opens': []},
    {'id': 'lead', 'name': null, 'people': 6, 'removable': false,
      'can': ['notebooks.make', 'notebooks.share', 'teams.make'], 'opens': []},
    {'id': 'member', 'name': null, 'people': 41, 'removable': false,
      'can': ['notebooks.make'], 'opens': []},
    {'id': 'guest', 'name': null, 'people': 0, 'removable': true, 'can': [], 'opens': []},
    {'id': 'maths', 'name': 'Maths staff', 'people': 4, 'removable': true,
      'can': ['notebooks.make', 'people.see'],
      'opens': [
        {'collection': 'c2', 'level': 'write'},
        {'collection': 'c3', 'level': 'read'},
      ]},
  ],
};

const _collections = [
  ServerCollection(id: 'c1', name: 'Year 9'),
  ServerCollection(id: 'c2', name: 'Maths', parent: 'c1'),
  ServerCollection(id: 'c3', name: 'Resources'),
];

Future<Map<String, dynamic>> _noCall(String m, String p, {Object? body}) =>
    throw UnimplementedError();

/// One server joined and one still waiting for an answer.
void _twoServers(AppState app, {String first = 'approved'}) {
  final accounts = [
        {
          'origin': 'https://notes.example.workers.dev',
          'org': 'org-a',
          'orgName': "Eric's notebooks",
          'kind': 'personal',
          'device': 'dev-a',
          'name': 'Eric',
          'state': first,
          'role': 'admin',
        },
        {
          'origin': 'https://notes.riverside.example',
          'org': 'org-b',
          'orgName': 'Riverside High School',
          'kind': 'school',
          'device': 'dev-b',
          'name': 'Eric',
          'state': 'pending',
        },
      ];
      for (final a in accounts) {
        File('${app.workspacePath}/servers/${a['org']}/account.json')
          ..createSync(recursive: true)
          ..writeAsStringSync(jsonEncode(a));
      }
}

ServerLookup _physicsLookup() =>
    ServerLookup.fromAnswer('https://notes.school.example', {
      'scope': 'space',
      'org': 'Riverside High School',
      'space': {
        'name': 'Year 10 Physics',
        'color': 'fern',
        'leads': ['Ms Patel']
      },
      'mode': 'approve',
      'needs': {
        'memberId': {'pattern': r'^[0-9]{7}$', 'example': '1234567'},
        'email': false
      },
      'open': true,
    });

const _homeOrg = '0198f3c2-0000-7000-8000-00000000e001',
    _riverOrg = '0198f3c2-0000-7000-8000-00000000e002',
    _workOrg = '0198f3c2-0000-7000-8000-00000000e003';

DeviceCard _card(String name, int n, [String platform = 'windows']) =>
    DeviceCard(
        name: name,
        platform: platform,
        device: '0198f3c2-0000-7000-8000-00000000d00$n',
        link: '$n' * 43,
        box: '$n' * 43);

/// This device, “Ideapad”, on two servers, and two others of the person's.
void _myDevices(AppState app) {
  app.setThisComputerName('Ideapad');
  for (final (org, name, kind) in [
    (_homeOrg, 'Home', 'personal'),
    (_riverOrg, 'Riverside', 'organisation')
  ]) {
    File('${app.workspacePath}/servers/$org/account.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(jsonEncode({
        'origin': 'https://${name.toLowerCase()}.example.com',
        'org': org,
        'orgName': name,
        'kind': kind,
        'device': app.localDeviceId(),
        'name': 'Eric',
        'state': 'approved',
        'role': name == 'Home' ? 'admin' : 'member',
      }));
  }
  final list = app.ownDevices.list;
  final desktop = _card('Study desktop', 2);
  list.put(OwnDevice(desktop, servers: {_homeOrg: 'Home'}), at: 1);
  list.put(
      OwnDevice(_card('Old laptop', 3, 'linux'),
          addedBy: desktop.link,
          servers: {_homeOrg: 'Home', _workOrg: 'Work'}),
      at: 1);
}

/// An admin's account on a server, written into the test's own workspace.
ServerAccount _serverAccount(AppState app, {required bool school}) {
  File('${app.workspacePath}/servers/org-a/account.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode({
      'origin': 'https://notes.example.workers.dev',
      'org': 'org-a',
      'orgName': school ? 'Riverside High School' : "Eric's notebooks",
      'kind': school ? 'school' : 'personal',
      'device': 'dev-a',
      'name': 'Eric',
      'state': 'approved',
      'role': 'admin',
      if (school)
        'spaces': [
          {'id': 's1', 'name': 'Year 10 Physics'},
          {'id': 's2', 'name': 'Year 10 Maths'},
        ],
    }));
  return app.serverAccounts().firstWhere((x) => x.org == 'org-a');
}
