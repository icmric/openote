@Timeout(Duration(minutes: 4))
library;

// Two app devices syncing a notebook through a REAL Openote Server running on
// this machine (step 7e of docs/server/13-app-sync-plan.md). Skipped unless
// a fresh local server is given:
//
//   cd server/packages/host-cloudflare
//   npx wrangler dev --port 8788 --persist-to <empty temp folder> \
//     --var SETUP_TOKEN:e2e-setup-token-not-secret --var SESSION_KEY:k1:<43 base64url chars>
//   ONOTE_TEST_SERVER=http://127.0.0.1:8788 \
//     ONOTE_TEST_SETUP=e2e-setup-token-not-secret flutter test test/server_e2e_test.dart
//
// Easiest: server/tools/live-server-tests.sh starts a fresh server for every
// test, with class features on (OPENOTE_CLASS_FEATURES=1, which the class tests
// need: without it "set up, join" fails with bad_request on class teams).
//
// The Node host (Docker) works the same: start
// server/packages/host-node/dist/openote-server.mjs with OPENOTE_ADDRESS,
// OPENOTE_PORT, OPENOTE_DATA (an empty temp folder), OPENOTE_SETUP_TOKEN and
// OPENOTE_SESSION_KEY (see its README), then run as above.
//
// A server is set up once, so each test needs its own fresh server: run one
// at a time with --plain-name "set up, join", --plain-name "moves to",
// --plain-name "same box", --plain-name "a cloud folder",
// --plain-name "my other device", --plain-name "your devices:",
// --plain-name "discoverable:", --plain-name "roles:", --plain-name "hand-outs:", "class import:" and
// --plain-name "built into the app". Run the
// last against the bundle in app/assets/server (wrangler dev with that file
// as main, no bundling), so what Set up on Cloudflare uploads is what is
// tested.
//
// Temp workspaces only, a test key store, a local server with throwaway data.
// Never a real notebook, a real cloud folder (a stand-in folder in the
// test's own temp folder at most) or a real Cloudflare account.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/core/secret_store.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/own_devices_state.dart' show SignedOut;
import 'package:openote/store/repository.dart';
import 'package:openote/sync/cloudflare_setup.dart';
import 'package:openote/sync/device_code.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_audit.dart';
import 'package:openote/sync/server_bridge.dart';
import 'package:openote/sync/server_client.dart' show ServerProblem;
import 'package:openote/sync/server_inbox.dart';
import 'package:openote/sync/server_setup.dart';
import 'package:openote/ui/server_notebooks.dart';
import 'package:openote/ui/server_roles.dart';

import 'support/fake_server.dart' show DeviceSecrets, onDevice;
import 'support/sqlite.dart';

// From the environment, or --dart-define on an Android device (which has no
// environment to give: `integration_test/server_android_test.dart`).
const _defServer = String.fromEnvironment('ONOTE_TEST_SERVER');
const _defSetup = String.fromEnvironment('ONOTE_TEST_SETUP');
final _server = Platform.environment['ONOTE_TEST_SERVER'] ??
    (_defServer.isEmpty ? null : _defServer);
final _setup = Platform.environment['ONOTE_TEST_SETUP'] ??
    (_defSetup.isEmpty ? null : _defSetup);

Future<Map<String, dynamic>> _post(String path, Object body) async {
  final c = HttpClient();
  try {
    final r = await c.postUrl(Uri.parse('$_server$path'));
    r.headers
      ..contentType = ContentType.json
      ..set('Accept', 'application/json');
    r.write(jsonEncode(body));
    final res = await r.close();
    final text = await utf8.decodeStream(res);
    expect(res.statusCode, inInclusiveRange(200, 299), reason: text);
    return jsonDecode(text) as Map<String, dynamic>;
  } finally {
    c.close();
  }
}

Future<void> _until(bool Function() ok, {int seconds = 30, String what = ''}) async {
  for (var i = 0; i < seconds * 10 && !ok(); i++) {
    // sleep-ok: waiting on a real server
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(ok(), isTrue, reason: what);
}

/// Cutting the network is done by the script that runs this test: it stops the server when asked and starts it
/// again on the same data, so devices see a real outage. Without the script these just wait and fail.
Future<void> _cutNetwork() async {
  final dir = Platform.environment['ONOTE_TEST_CUT'];
  if (dir == null) fail('ONOTE_TEST_CUT is not set: run this test with test/support/e2e_cut_server.sh (it stops and starts the local server when the test asks)');
  File('$dir/cut').writeAsStringSync('x');
  await _until(() => File('$dir/cut-done').existsSync(), what: 'server stopped');
}

Future<void> _restoreNetwork() async {
  final dir = Platform.environment['ONOTE_TEST_CUT']!;
  File('$dir/restore').writeAsStringSync('x');
  await _until(() => File('$dir/restored').existsSync(), seconds: 60, what: 'server started');
}

// The same four minutes as the library annotation above, for a runner that
// does not read it (the device run, integration_test/server_android_test.dart).
const _long = Timeout(Duration(minutes: 4));

void main() {
  final skip = _server == null || _setup == null
      ? 'needs ONOTE_TEST_SERVER and ONOTE_TEST_SETUP (a fresh local server)'
      : null;
  late Directory root;
  setUpAll(() {
    initSqliteForTests();
    SecretStore.debugBackend = {};
  });
  tearDownAll(() => SecretStore.debugBackend = null);
  setUp(() => root = Directory.systemTemp.createTempSync('onote_e2e_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  final repos = <String, Repository>{};
  Future<AppState> device(String name) async {
    final dir = Directory('${root.path}/$name')..createSync();
    final repo = repos[name] = await Repository.openAt(dir);
    final app = AppState(repo)..spellCheckEnabled = false;
    addTearDown(() {
      app.cancelPendingSave();
      app.dispose();
    });
    return app;
  }

  test(
      'set up, join and approve, then a page, its words and a picture go '
      'from one device to the other live, and back', () async {
    // The server is set up; its first admin joins from device A.
    final setup = await _post('/setup', {
      'code': _setup,
      'kind': 'school',
      'name': 'Riverside',
      'timeZone': 'Australia/Sydney',
      'updatesTime': '00:00',
      'adminName': 'Alex',
      'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
      'saved': true,
    });
    final a = await device('A');
    final accA = await a.joinServer(
        address: _server!, code: setup['code'] as String, name: 'Alex');
    expect(accA.state, JoinState.approved);

    // A makes a class; B asks to join it with the class code, A approves.
    final space = await accA.manage('POST', '/api/v1/spaces',
        body: {'name': 'Physics', 'color': 'teal', 'layout': 'class'});
    final code = (space['code'] as Map)['short'] as String;
    final b = await device('B');
    final accB = await b.joinServer(address: _server!, code: code, name: 'Sam');
    expect(accB.state, JoinState.pending);
    expect(accB.device, isNot(accA.device));
    final pending = await accA.manage('GET', '/api/v1/org/requests');
    final req = (pending['items'] as List).single as Map;
    expect(req['name'], 'Sam');
    await accA
        .manage('POST', '/api/v1/org/requests/${req['id']}/approve', body: {});
    expect(await accB.waitForAnswer(), JoinState.approved);

    await accA.manage('PATCH', '/api/v1/org/settings',
        body: {'storage.limit.member': 1000000});

    // Both bring their notebooks in: the class's shared notebook is one.
    expect(await a.addServerNotebooks(accA), greaterThanOrEqualTo(1));
    expect(await b.addServerNotebooks(accB), greaterThanOrEqualTo(1));
    String shared(String who, AppState app) => repos[who]!
        .notebooks
        .firstWhere((n) =>
            app.isServerNotebook(n.id) &&
            ServerNotebookState.load(n.logDir!).kind == 'shared')
        .id;
    final nbA = shared('A', a);
    final nbB = shared('B', b);

    // A writes a page with words and a picture.
    await a.selectNotebook(nbA);
    await b.selectNotebook(nbB);
    await a.addSection(nameIt: false);
    final pageId = a.pageId!;
    a.renameNode(pageId, 'Waves');
    final bytes =
        Uint8List.fromList(List<int>.generate(4000, (i) => (i * 7) % 251));
    final hash = repos['A']!.putBlob(nbA, bytes, 'image/png');
    a.blocks = [
      Block(
          id: 't1',
          type: BlockType.text,
          x: 0,
          y: 0,
          content: {'text': 'big O'}),
      Block(
          id: 'i1',
          type: BlockType.image,
          x: 0,
          y: 100,
          content: {'hash': hash, 'mime': 'image/png'}),
    ];
    a.markDirty();
    await a.flushSave();
    await _until(() => a.serverLinkState(nbA) == ServerLinkState.connected);
    await a.pushFolderNow(nbA);

    // B gets it live: the page, the words, and the picture on demand.
    await _until(() {
      b.reloadNodes();
      return b.nodes.any((n) => n.id == pageId && n.title == 'Waves');
    });
    await b.selectPage(pageId);
    expect(b.blocks.firstWhere((x) => x.id == 't1').content['text'], 'big O');
    b.blob(hash); // asks for it in the background
    await _until(() => b.blob(hash) != null);
    expect(b.blob(hash), bytes);

    // And back: B changes the words, A sees it.
    b.blocks = [
      for (final x in b.blocks)
        x.id == 't1'
            ? Block(
                id: 't1',
                type: BlockType.text,
                x: 0,
                y: 0,
                content: {'text': 'big O, small o'})
            : x
    ];
    b.markDirty();
    await b.flushSave();
    await b.pushFolderNow(nbB);
    await _until(() {
      final t = repos['A']!.readPage(nbA, pageId).blocks;
      return t.any((x) => x.content['text'] == 'big O, small o');
    });
    expect(a.serverProblem(nbA), isNull);
    expect(b.serverProblem(nbB), isNull);

    // The notebook's own colour and icon go too, both ways.
    a.setNotebookColour(nbA, 'rose');
    a.setNotebookIcon(nbA, 'science');
    await _until(() =>
        b.notebookColour(nbB) == 'rose' && b.notebookIcon(nbB) == 'science');
    b.setNotebookIcon(nbB, null);
    await _until(() => a.notebookIcon(nbA) == null);
    expect(a.notebookColour(nbA), 'rose');

    // A file with no room for it on the server (a member has 1 MB here)
    // stays on B, said on its page, and the words around it still arrive.
    final big =
        Uint8List.fromList(List<int>.generate(1200000, (i) => (i * 13) % 253));
    final bigHash = repos['B']!.putBlob(nbB, big, 'application/pdf');
    b.blocks = [
      ...b.blocks,
      Block(id: 'f1', type: BlockType.file, x: 0, y: 200, content: {
        'blob': bigHash,
        'name': 'Worksheet.pdf',
        'mime': 'application/pdf',
        'size': big.length,
      }),
      Block(
          id: 't2',
          type: BlockType.text,
          x: 0,
          y: 300,
          content: {'text': 'after the file'}),
    ];
    b.markDirty();
    await b.flushSave();
    await b.pushFolderNow(nbB);
    await _until(() => repos['A']!
        .readPage(nbA, pageId)
        .blocks
        .any((x) => x.content['text'] == 'after the file'));
    expect(b.serverProblem(nbB), isNull);
    await _until(() => b.serverHeldFilePage(nbB) == 'Waves');
  }, skip: skip, timeout: _long);

  test(
      'the server built into the app, once Cloudflare has it, answers as '
      'waiting and is set up from the app with the code the app made',
      () async {
    // Cloudflare's own steps run against a fake (cloudflare_setup_test); here
    // the upload and address are done, and the rest runs for real, as the
    // dialog runs it.
    final cf = CloudflareSetup(
        api: CloudflareApi('not-a-key'),
        module: Uint8List(0),
        readyEvery: const Duration(milliseconds: 200))
      ..account = const CloudflareAccount('a', 'Eric’s Account')
      ..done.addAll([
        CloudflareStep.check,
        CloudflareStep.name,
        CloudflareStep.upload,
        CloudflareStep.address
      ])
      ..origin = _server
      ..setupCode = _setup;
    await cf.run();
    expect(cf.waitingForSetup, isTrue);
    final setup = await ServerSetup.at(cf.origin!);
    await setup.checkCode(cf.setupCode!);
    final made = await setup.finish(
        code: cf.setupCode!,
        kind: ServerKind.personal,
        name: 'Eric notebooks',
        adminName: 'Eric',
        recoveryCode: newRecoveryCode(),
        locale: 'en-AU');
    final a = await device('A');
    final acc = await a.joinServer(
        address: made.address, code: made.code, name: 'Eric');
    expect(acc.kind, 'personal');
    await a.createNotebook('Kitchen');
    await a.addSection(nameIt: false);
    final nb = a.notebookId!;
    expect(await a.moveNotebookToServer(nb, acc), isNull);
    expect(a.isServerNotebook(nb), isTrue);

    // Running the Cloudflare steps again on a server already set up makes no
    // new code: the dialog then says it is set up already.
    final again =
        CloudflareSetup(api: CloudflareApi('not-a-key'), module: Uint8List(0))
          ..account = const CloudflareAccount('a', 'Eric’s Account')
          ..done.addAll(CloudflareStep.values.take(4))
          ..origin = _server;
    await again.run();
    expect(again.waitingForSetup, isFalse);
    expect(again.setupCode, isNull);
  }, skip: skip, timeout: _long);

  // An Organisation server, set up from the app as a person would
  // (the Personal one is covered above): the first admin joins, the server
  // is the kind asked for, it is offered as somewhere a notebook can go, and
  // moving a notebook there either works or says why not. Run one at a time:
  // each needs its own fresh server (--plain-name "an Organisation server").
  for (final kind in [ServerKind.organisation]) {
    final word = 'Organisation';
    test(
        'a $word server set up from the app: its first admin joins, and it is '
        'offered when a notebook is moved', () async {
      final setup = await ServerSetup.at(_server!);
      await setup.checkCode(_setup!);
      final made = await setup.finish(
          code: _setup!,
          kind: kind,
          name: '$word test',
          adminName: 'Alex',
          recoveryCode: newRecoveryCode(),
          locale: 'en-AU');
      final a = await device('A');
      final acc = await a.joinServer(
          address: made.address, code: made.code, name: 'Alex');
      expect(acc.kind, kind.name);
      expect(acc.state, JoinState.approved);
      expect(a.moveTargets().map((x) => x.org), contains(acc.org));

      await a.createNotebook('Kitchen');
      await a.addSection(nameIt: false);
      final nb = a.notebookId!;
      final result = await a.moveNotebookToServer(nb, acc);
      // A server that takes personal notebooks takes this one; one that does
      // not says so by a code, and the notebook here is untouched.
      if (result == null) {
        expect(a.isServerNotebook(nb), isTrue);
      } else {
        expect(a.isServerNotebook(nb), isFalse, reason: result);
      }
      // Signed in by now: the first person is the server's admin.
      expect(acc.isAdmin, isTrue);
      // The person renames themselves; the server and a fresh sign-in agree.
      await acc.renameMe('Alexandra');
      expect(acc.name, 'Alexandra');
      await acc.ensureSession(again: true);
      expect(acc.name, 'Alexandra');
      // ignore: avoid_print
      print('$word: moving a notebook answered ${result ?? 'moved'}');
    }, skip: skip, timeout: _long);
  }

  // The starter notebook of a new server. Run one at a time, each on a fresh
  // server: --plain-name "starter: made once" and --plain-name "starter: kept".
  Future<({AppState a, ServerAccount acc})> startedServer() async {
    final setup = await ServerSetup.at(_server!);
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.personal,
        name: 'Eric notebooks',
        adminName: 'Eric',
        recoveryCode: newRecoveryCode());
    final a = await device('A');
    final acc = await a.joinServer(
        address: made.address, code: made.code, name: 'Eric');
    return (a: a, acc: acc);
  }

  test(
      'starter: made once, however often asked, and gone when the person '
      'moves their own notebook on and the starter is untouched', () async {
    final (:a, :acc) = await startedServer();
    final before = a.notebooks.length;
    expect(await a.ensureStarterNotebook(acc), isTrue);
    expect(await a.ensureStarterNotebook(acc), isTrue);
    expect(await a.ensureStarterNotebook(acc), isTrue);
    expect(a.notebooks.length, before + 1, reason: 'one starter, not three');
    final starter = a.notebooks.last.id;
    expect(a.isServerNotebook(starter), isTrue);
    final onServer = ServerNotebookState.load(a.notebookLogDir(starter)!)
        .notebook!;
    await acc.manage('GET', '/api/v1/notebooks/$onServer/sharing');

    // Their own notebook goes on: the starter leaves the list and the server.
    await a.createNotebook('Kitchen');
    await a.addSection(nameIt: false);
    final mine = a.notebookId!;
    expect(await a.moveNotebookToServer(mine, acc), isNull);
    expect(a.notebooks.any((n) => n.id == starter), isFalse);
    expect(a.isServerNotebook(mine), isTrue);
    await expectLater(acc.manage('GET', '/api/v1/notebooks/$onServer/sharing'),
        throwsA(isA<ServerProblem>()));
    // And it is never made again.
    expect(await a.ensureStarterNotebook(acc), isFalse);
  }, skip: skip, timeout: _long);

  test(
      'starter: kept when something was written in it, even after the person '
      'moves their own notebook on', () async {
    final (:a, :acc) = await startedServer();
    expect(await a.ensureStarterNotebook(acc), isTrue);
    final starter = a.notebooks.last.id;
    final onServer = ServerNotebookState.load(a.notebookLogDir(starter)!)
        .notebook!;
    await a.selectNotebook(starter);
    await a.addSection(nameIt: false);
    await _until(() => ServerNotebookState.load(a.notebookLogDir(starter)!).sent > 1);

    await a.createNotebook('Kitchen');
    await a.addSection(nameIt: false);
    final mine = a.notebookId!;
    expect(await a.moveNotebookToServer(mine, acc), isNull);
    expect(a.notebooks.any((n) => n.id == starter), isTrue);
    await acc.manage('GET', '/api/v1/notebooks/$onServer/sharing');
  }, skip: skip, timeout: _long);

  test(
      'a notebook on this device moves to a personal server, keeps its '
      'pages, and someone it is shared with gets it and writes back', () async {
    // Set up from the app, as Set up a server does: no hand-made calls.
    final setup = await ServerSetup.at(_server!);
    await expectLater(
        setup.checkCode('not-the-code'),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'bad_setup_code')));
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.personal,
        name: 'Eric notebooks',
        adminName: 'Eric',
        recoveryCode: newRecoveryCode());
    await expectLater(
        ServerSetup.at(_server!),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'already_set_up')));
    final a = await device('A');
    final accA = await a.joinServer(
        address: made.address, code: made.code, name: 'Eric');
    expect(accA.kind, 'personal');
    expect(a.moveTargets().map((x) => x.org), [accA.org]);

    // A notebook made here before there was a server, with a picture.
    await a.createNotebook('Kitchen');
    await a.addSection(nameIt: false);
    final nb = a.notebookId!;
    final pageId = a.pageId!;
    a.renameNode(pageId, 'Recipes');
    final bytes =
        Uint8List.fromList(List<int>.generate(3000, (i) => (i * 3) % 251));
    final hash = repos['A']!.putBlob(nb, bytes, 'image/png');
    a.blocks = [
      Block(
          id: 't1',
          type: BlockType.text,
          x: 0,
          y: 0,
          content: {'text': 'pancakes'}),
      Block(
          id: 'i1',
          type: BlockType.image,
          x: 0,
          y: 100,
          content: {'hash': hash, 'mime': 'image/png'}),
    ];
    a.markDirty();
    await a.flushSave();
    expect(a.canMoveToServer(nb), isTrue);

    expect(await a.moveNotebookToServer(nb, accA), isNull);
    expect(a.isServerNotebook(nb), isTrue);
    expect(a.canMoveToServer(nb), isFalse);
    final st = ServerNotebookState.load(a.notebookLogDir(nb)!);
    expect(st.level, 'manage');
    expect(st.have, greaterThan(0));
    // The next connection finds nothing to read again and nothing taken over.
    await _until(() => a.serverLinkState(nb) == ServerLinkState.connected);
    expect(a.serverProblem(nb), isNull);
    expect(ServerNotebookState.load(a.notebookLogDir(nb)!).have, st.have);

    // Shared with Kim, who is let straight in, and gets the whole notebook.
    final code = await accA.manage(
        'POST', '/api/v1/notebooks/${st.notebook}/codes',
        body: {'level': 'write', 'mode': 'open'});
    final b = await device('B');
    final accB = await b.joinServer(
        address: _server!, code: code['short'] as String, name: 'Kim');
    expect(accB.state, JoinState.approved);
    expect(await b.addServerNotebooks(accB, joined: true), 1);
    final nbB =
        repos['B']!.notebooks.firstWhere((n) => b.isServerNotebook(n.id)).id;
    await b.selectNotebook(nbB);
    b.reloadNodes();
    expect(b.nodes.any((n) => n.id == pageId && n.title == 'Recipes'), isTrue);
    await b.selectPage(pageId);
    expect(
        b.blocks.firstWhere((x) => x.id == 't1').content['text'], 'pancakes');
    b.blob(hash);
    await _until(() => b.blob(hash) != null);
    expect(b.blob(hash), bytes);

    // Kim writes; it reaches the notebook that moved.
    b.blocks = [
      for (final x in b.blocks)
        x.id == 't1'
            ? Block(
                id: 't1',
                type: BlockType.text,
                x: 0,
                y: 0,
                content: {'text': 'pancakes and syrup'})
            : x
    ];
    b.markDirty();
    await b.flushSave();
    await _until(() => b.serverLinkState(nbB) == ServerLinkState.connected);
    await b.pushFolderNow(nbB);
    await _until(() {
      final t = repos['A']!.readPage(nb, pageId).blocks;
      return t.any((x) => x.content['text'] == 'pancakes and syrup');
    });
    expect(a.serverProblem(nb), isNull);
    expect(b.serverProblem(nbB), isNull);

    // Lou is shared Can view with a code the owner answers, cannot write,
    // and is removed.
    final sharing = a.sharingFor(nb)!;
    expect(b.sharingFor(nbB), isNull); // only the owner shares
    final view = (await sharing.makeCode('read')).codeFor('read')!;
    expect(view.open, isFalse);
    final c = await device('C');
    final accC =
        await c.joinServer(address: _server!, code: view.short, name: 'Lou');
    expect(accC.state, JoinState.pending);
    final asked = await sharing.load();
    expect(asked.requests.map((r) => r.name), ['Lou']);
    await sharing.answer(asked.requests.single.id, true);
    expect(await c.watchServerJoin(accC), JoinState.approved);
    final nbC =
        repos['C']!.notebooks.firstWhere((n) => c.isServerNotebook(n.id)).id;
    await c.selectNotebook(nbC);
    expect(c.notebookIsReadOnly(nbC), isTrue);
    await _until(() => c.serverLinkState(nbC) == ServerLinkState.connected);
    final lou =
        (await sharing.load()).people.firstWhere((p) => p.name == 'Lou');
    expect(lou.level, 'read');
    await sharing.remove(lou.id);
    await _until(() => c.serverProblem(nbC) == ServerProblemKind.noAccess);
    expect((await sharing.load()).people.map((p) => p.name), ['Eric', 'Kim']);

    // Eric adds a second device of his own with Add a device: no approval,
    // the same person, and the notebook arrives (docs/server/15 B2).
    final second = await accA.addDeviceCode();
    expect(second.replaces, isNull);
    final d = await device('D');
    final accD =
        await d.joinServer(address: _server!, code: second.code, name: 'Eric');
    expect(accD.state, JoinState.approved);
    // The notebooks Eric made come onto his new device by themselves (owner,
    // 25 Dec 2026): his devices are one person.
    expect(await d.addServerNotebooks(accD, joined: true), 1);
    expect(
        await d.addServerNotebook(
            accD, accD.session!.notebooks.single['id'] as String),
        isTrue);
    expect(accD.person, accA.person);

    // Kim bins the notebook while it is open: its connection closes with it.
    // It went on running, and writing what arrived into a notebook no longer
    // shown (review of 1.0.4).
    await b.createNotebook('Spare'); // the last notebook cannot be binned
    await b.selectNotebook(nbB);
    await _until(() => b.serverLinkState(nbB) == ServerLinkState.connected);
    expect(await b.deleteNotebook(nbB), isTrue);
    expect(b.serverLinkState(nbB), ServerLinkState.idle);

    // Lou forgets the server: the notebook stays on her device as an
    // ordinary one, every page still there (docs/server/15 B1).
    final dirC = c.notebookLogDir(nbC)!;
    // The devices in this test share one key store, so Lou's Forget drops
    // Eric's key too: it is put back for him after.
    final shared = SecretStore.read(ServerAccount.keyName(accC.org))!;
    expect(await c.forgetServer(accC), 1);
    await SecretStore.write(ServerAccount.keyName(accC.org), shared);
    expect(c.isServerNotebook(nbC), isFalse);
    expect(c.notebookIsReadOnly(nbC), isFalse);
    expect(c.serverAccounts(), isEmpty);
    expect(c.notebookLogDir(nbC), dirC);
    expect(repos['C']!.readPage(nbC, pageId).blocks.map((x) => x.id),
        contains('t1'));

    // Lou joins again with a new code, as if she had never joined (owner,
    // 18 Dec 2026). Forget signed this device out, and that is no bar.
    final back =
        (await sharing.makeCode('write', open: true)).codeFor('write')!;
    final accC2 =
        await c.joinServer(address: _server!, code: back.short, name: 'Lou');
    expect(accC2.state, JoinState.approved);
    expect(accC2.device, accC.device, reason: 'the same install');
    expect(await c.addServerNotebooks(accC2, joined: true), 1);
    expect(c.isServerNotebook(nbC), isTrue, reason: 'the copy she kept');
    await c.selectNotebook(nbC);
    await _until(() => c.serverLinkState(nbC) == ServerLinkState.connected);
    expect(c.notebookIsReadOnly(nbC), isFalse);
    expect(c.serverProblem(nbC), isNull);
  }, skip: skip, timeout: _long);

  test(
      'a notebook in a cloud folder goes to a server and leaves that folder '
      'on this device only', () async {
    final setup = await ServerSetup.at(_server!);
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.personal,
        name: 'Eric notebooks',
        adminName: 'Eric',
        recoveryCode: newRecoveryCode());
    final a = await device('A');
    final accA = await a.joinServer(
        address: made.address, code: made.code, name: 'Eric');
    await a.createNotebook('Garden');
    await a.addSection(nameIt: false);
    final nb = a.notebookId!;
    final pageId = a.pageId!;
    a.blocks = [
      Block(
          id: 't1',
          type: BlockType.text,
          x: 0,
          y: 0,
          content: {'text': 'tomatoes'}),
    ];
    a.markDirty();
    await a.flushSave();
    // A stand-in cloud folder inside this test's own temporary folder.
    final cloud = Directory(p.join(root.path, 'Cloud'))..createSync();
    final inCloud = await a.moveNotebookToFolder(nb, cloud.path);
    expect(a.moveToServerLeaves(nb), isNotNull);
    expect(a.canMoveToServer(nb), isTrue);

    expect(await a.moveNotebookToServer(nb, accA), isNull);
    expect(a.isServerNotebook(nb), isTrue);
    final here = a.notebookLogDir(nb)!;
    expect(p.isWithin(cloud.path, here), isFalse, reason: 'left the folder');
    expect(a.moveToServerLeaves(nb), isNull);
    // The copy in the cloud folder is left as it was, for anyone using it.
    expect(Directory(inCloud).existsSync(), isTrue);
    final before = Directory(inCloud)
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => '${f.path}:${f.lengthSync()}')
        .toSet();
    await _until(() => a.serverLinkState(nb) == ServerLinkState.connected);
    expect(a.serverProblem(nb), isNull);
    expect(a.notebookIsReadOnly(nb), isFalse);

    // Typing now goes to the server, not into the cloud folder.
    await a.selectPage(pageId);
    a.blocks = [
      Block(
          id: 't1',
          type: BlockType.text,
          x: 0,
          y: 0,
          content: {'text': 'tomatoes and beans'}),
    ];
    a.markDirty();
    await a.flushSave();
    await a.pushFolderNow(nb);
    final after = Directory(inCloud)
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => '${f.path}:${f.lengthSync()}')
        .toSet();
    expect(after, before);

    final st = ServerNotebookState.load(here);
    final code = await accA.manage(
        'POST', '/api/v1/notebooks/${st.notebook}/codes',
        body: {'level': 'write', 'mode': 'open'});
    final b = await device('B');
    final accB = await b.joinServer(
        address: _server!, code: code['short'] as String, name: 'Kim');
    expect(await b.addServerNotebooks(accB, joined: true), 1);
    final nbB =
        repos['B']!.notebooks.firstWhere((n) => b.isServerNotebook(n.id)).id;
    await b.selectNotebook(nbB);
    await _until(() => repos['B']!
        .readPage(nbB, pageId)
        .blocks
        .any((x) => x.content['text'] == 'tomatoes and beans'));
  }, skip: skip, timeout: _long);

  test(
      'old log with holes: the notebook moves, goes on syncing, and can be '
      'removed and added again', () async {
    final setup = await ServerSetup.at(_server!);
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.personal,
        name: 'Eric notebooks',
        adminName: 'Eric',
        recoveryCode: newRecoveryCode());

    Future<void> write(AppState app, String text) async {
      app.blocks = [
        Block(
            id: 't1',
            type: BlockType.text,
            x: 0,
            y: 0,
            content: {'text': text}),
      ];
      app.markDirty();
      await app.flushSave();
    }

    // Made here, then a line goes missing from its log while the app is
    // closed, as in every log an app before 1.0.4 wrote.
    final dir = Directory('${root.path}/A')..createSync();
    final repo = await Repository.openAt(dir);
    final first = AppState(repo)..spellCheckEnabled = false;
    await first.createNotebook('Comp sci');
    await first.addSection(nameIt: false);
    final nb = first.notebookId!;
    final pageId = first.pageId!;
    await write(first, 'one');
    await write(first, 'one two');
    final logDir = first.notebookLogDir(nb)!;
    await first.flushSave();
    final wrote = first.localDeviceId();
    await repo.flushWorkspace();
    first.dispose();
    repo.dispose();
    final log =
        Directory(p.join(logDir, 'ops')).listSync().whereType<File>().single;
    final lines = log.readAsLinesSync();
    final gone = lines.indexWhere((l) => l.contains('"text":"one"'));
    expect(gone, greaterThan(0));
    log.writeAsStringSync('${([...lines]..removeAt(gone)).join('\n')}\n');

    final a = await device('A');
    final accA = await a.joinServer(
        address: made.address, code: made.code, name: 'Eric');
    expect(accA.device, wrote);
    await a.selectNotebook(nb);
    expect(await a.moveNotebookToServer(nb, accA), isNull);
    await _until(() => a.serverLinkState(nb) == ServerLinkState.connected);
    expect(a.serverProblem(nb), isNull);

    // Another device gets it, and what is written after the move.
    final add = await accA.addDeviceCode();
    final b = await device('B');
    final accB =
        await b.joinServer(address: _server!, code: add.code, name: 'x');
    final id = a.serverNotebookId(nb)!;
    expect(await b.addServerNotebook(accB, id), isTrue);
    final nbB =
        repos['B']!.notebooks.firstWhere((n) => b.isServerNotebook(n.id)).id;
    await b.selectNotebook(nbB);
    bool has(String who, String nb, String text) => repos[who]!
        .readPage(nb, pageId)
        .blocks
        .any((x) => x.content['text'] == text);
    await _until(() => has('B', nbB, 'one two'));
    await a.selectPage(pageId);
    await write(a, 'one two three');
    await a.pushFolderNow(nb);
    await _until(() => has('B', nbB, 'one two three'));
    expect(a.serverProblem(nb), isNull);

    // Removed from the device that wrote it, and added again: it still syncs
    // both ways.
    await a.createNotebook('Another'); // the last one cannot be removed
    expect(await a.removeNotebookFromThisComputer(nb), isNull);
    expect(await a.addServerNotebook(accA, id), isTrue);
    final again =
        repos['A']!.notebooks.firstWhere((n) => a.isServerNotebook(n.id)).id;
    await a.selectNotebook(again);
    await _until(() => has('A', again, 'one two three'));
    await _until(() => a.serverProblem(again) == null);
    expect(a.notebookIsReadOnly(again), isFalse);
    await a.selectPage(pageId);
    await write(a, 'four');
    await a.pushFolderNow(again);
    await _until(() => has('B', nbB, 'four'));
  }, skip: skip, timeout: _long);

  test(
      'your devices: added with a code the server never sees, known to each '
      'other, and removed', () async {
    final before = SecretStore.debugBackend;
    SecretStore.debugBackend = DeviceSecrets();
    addTearDown(() => SecretStore.debugBackend = before);
    final setup = await ServerSetup.at(_server!);
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.personal,
        name: 'Home',
        adminName: 'Eric',
        recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2',
        locale: 'en',
        autoUpdate: false);
    final a = await onDevice('A', () => device('A'));
    final accA = await onDevice('A', () async {
      final acc = await a.joinServer(
          address: made.address, code: made.code, name: 'Eric');
      await a.createNotebook('Comp sci');
      await a.addSection(nameIt: false);
      expect(await a.moveNotebookToServer(a.notebookId!, acc), isNull);
      return acc;
    });

    Future<AppState> add(String name) async {
      final p = await onDevice('A', () => a.ownDevices.open(accA));
      final found = onDevice('A', p.wait);
      final d = await onDevice(name, () => device(name));
      // Wrong letters first, then the right ones.
      final wrong = DeviceCode9.parse([
        for (final c in 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'.split(''))
          '${p.code.locator}${p.code.secret == 'AAAAA' ? 'BBBBB' : 'AAAAA'}$c'
      ].firstWhere((c) => DeviceCode9.parse(c) != null))!;
      await expectLater(
          onDevice(name, () => d.ownDevices.meet(_server!, wrong)),
          throwsA(isA<ServerProblem>()
              .having((e) => e.code, 'code', 'wrong_code')));
      final met = await onDevice(name,
          () => d.ownDevices.meet(_server!, DeviceCode9.parse(p.code.shown)!));
      expect((met.old.person, met.old.server), ('Eric', 'Home'));
      final asked = onDevice(name, () => d.ownDevices.askToBeAdded(met));
      final f = (await found)!;
      expect(f.card.device, d.localDeviceId());
      await onDevice('A', () => a.ownDevices.accept(p, f));
      expect(await asked, isTrue);
      final acc = await onDevice(name, () => d.ownDevices.finish(met));
      expect(acc.state, JoinState.approved);
      expect(await onDevice(name, () => d.addServerNotebooks(acc, joined: true)),
          1);
      expect(acc.person, accA.person);
      return d;
    }

    final b = await add('B');
    final c = await add('C');
    // Each is told of the other by the one that added them.
    for (var i = 0; i < 40 && b.ownDevices.list.all.length < 2; i++) {
      for (final (n, d) in [('A', a), ('B', b), ('C', c)]) {
        await onDevice(n, d.ownDevices.tick);
      }
    }
    expect(b.ownDevices.list.all.map((d) => d.card.device).toSet(),
        {a.localDeviceId(), c.localDeviceId()});
    expect(b.ownDevices.notes().single.kind, 'added');

    // A second server, which only A is on: B asks, A allows, and B is on it
    // as the same person with the notebook there. C, which nobody answered
    // for, stays off it.
    final other = Platform.environment['ONOTE_TEST_SERVER_2'] ?? '';
    if (other.isNotEmpty) {
      final setup2 = await ServerSetup.at(other);
      await setup2.checkCode(_setup!);
      final made2 = await setup2.finish(
          code: _setup!,
          kind: ServerKind.personal,
          name: 'Work',
          adminName: 'Eric',
          recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ3',
          locale: 'en',
          autoUpdate: false);
      final work = await onDevice('A', () async {
        final acc = await a.joinServer(
            address: made2.address, code: made2.code, name: 'Eric');
        await a.createNotebook('Payroll');
        await a.addSection(nameIt: false);
        expect(await a.moveNotebookToServer(a.notebookId!, acc), isNull);
        return acc;
      });
      Future<void> rounds(bool Function() done) async {
        for (var i = 0; i < 40 && !done(); i++) {
          await onDevice('A', a.ownDevices.tick);
          await onDevice('B', b.ownDevices.tick);
        }
        expect(done(), isTrue);
      }

      await rounds(() => b.ownDevices.otherServers().isNotEmpty);
      expect(b.ownDevices.otherServers().single.name, 'Work');
      expect(b.serverAccounts(), hasLength(1), reason: 'never by itself');
      await onDevice('B', () => b.ownDevices.want(work.org));
      await rounds(() => a.ownDevices.asks().isNotEmpty);
      final ask = a.ownDevices.asks().single;
      expect(await onDevice('A', () => a.ownDevices.answer(ask.id, true)),
          isNull);
      await rounds(() => b.serverAccounts().length == 2);
      final onWork =
          b.serverAccounts().firstWhere((s) => s.org == work.org);
      expect((onWork.state, onWork.person), (JoinState.approved, work.person));
      expect(c.serverAccounts(), hasLength(1));
    }

    // Removed on A: signed out there, and B forgets it.
    final row = a.ownDevices
        .entries()
        .firstWhere((e) => e.device == c.localDeviceId());
    expect(await onDevice('A', () => a.ownDevices.remove(row)),
        {accA.org: SignedOut.yes});
    for (var i = 0; i < 40 && b.ownDevices.list.all.length > 1; i++) {
      await onDevice('A', a.ownDevices.tick);
      await onDevice('B', b.ownDevices.tick);
    }
    expect(b.ownDevices.list.all.single.card.device, a.localDeviceId());
    final accC = c.serverAccounts().single;
    await expectLater(
        onDevice('C', () => accC.ensureSession(again: true)),
        throwsA(isA<ServerProblem>()));
  }, skip: skip, timeout: _long);

  test(
      'my other device wrote in the cloud folder: after the move it carries on '
      'its own edits on the server, and they show', () async {
    final setup = await ServerSetup.at(_server!);
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.personal,
        name: 'Eric notebooks',
        adminName: 'Eric',
        recoveryCode: newRecoveryCode());
    final a = await device('A');
    final accA = await a.joinServer(
        address: made.address, code: made.code, name: 'Eric');
    await a.createNotebook('Garden');
    await a.addSection(nameIt: false);
    final nb = a.notebookId!;
    final pageId = a.pageId!;
    a.blocks = [
      Block(
          id: 't1',
          type: BlockType.text,
          x: 0,
          y: 0,
          content: {'text': 'tomatoes'}),
    ];
    a.markDirty();
    await a.flushSave();
    // Picked before there was a server: it goes with the notebook.
    a.setNotebookIcon(nb, 'nature');
    final cloud = Directory(p.join(root.path, 'Cloud'))..createSync();
    final inCloud = await a.moveNotebookToFolder(nb, cloud.path);
    await a.setAutoSync(false);

    // The laptop opens it from the cloud folder and writes a page of its own.
    final l = await device('L');
    await l.openExistingNotebook(inCloud);
    await l.setAutoSync(false);
    final nbL = repos['L']!.notebooks.firstWhere((n) => n.title == 'Garden').id;
    if (l.notebookId != nbL) await l.selectNotebook(nbL);
    await l.syncPull(nbL);
    await l.addPage(focusTitle: false);
    final laptopPage = l.pageId!;
    l.renameNode(laptopPage, 'Seeds');
    l.blocks = [
      Block(
          id: 'l1',
          type: BlockType.text,
          x: 0,
          y: 0,
          content: {'text': 'beans'}),
    ];
    l.markDirty();
    await l.flushSave();
    await a.syncPull(nb);

    expect(await a.moveNotebookToServer(nb, accA), isNull);
    await _until(() => a.serverLinkState(nb) == ServerLinkState.connected);

    // The laptop joins the same server as Eric's next device.
    final add = await accA.addDeviceCode();
    final accL =
        await l.joinServer(address: _server!, code: add.code, name: 'ignored');
    expect(accL.state, JoinState.approved);
    // The notebook Eric made comes onto his next device by itself (owner,
    // 25 Dec 2026).
    expect(await l.addServerNotebooks(accL, joined: true), 1);
    expect(
        await l.addServerNotebook(
            accL, accL.session!.notebooks.single['id'] as String),
        isTrue);
    final onServer =
        repos['L']!.notebooks.firstWhere((n) => l.isServerNotebook(n.id)).id;
    await l.selectNotebook(onServer);
    await _until(
        () => l.serverLinkState(onServer) == ServerLinkState.connected);
    await _until(() => l.serverProblem(onServer) == null);
    expect(l.notebookIsReadOnly(onServer), isFalse);
    // Its own earlier page is there, words and all.
    await _until(() => repos['L']!
        .readPage(onServer, laptopPage)
        .blocks
        .any((x) => x.content['text'] == 'beans'));
    l.reloadNodes();
    expect(
        l.nodes.any((n) => n.id == laptopPage && n.title == 'Seeds'), isTrue);
    expect(
        repos['L']!
            .readPage(onServer, pageId)
            .blocks
            .any((x) => x.content['text'] == 'tomatoes'),
        isTrue);

    await _until(() => l.notebookIcon(onServer) == 'nature');

    // Renamed on one device, it is renamed on the other while both are open.
    String named(String who, String id) =>
        repos[who]!.notebooks.firstWhere((n) => n.id == id).title;
    await a.renameNotebook(nb, 'Allotment');
    await _until(() => named('L', onServer) == 'Allotment');
    await l.renameNotebook(onServer, 'Back garden');
    await _until(() => named('A', nb) == 'Back garden');
    // An older app writes the name it knows into the log at every start. That
    // is not a rename.
    const old = '0198f3c2-0000-7000-8000-00000000d0ff';
    OpLogStore(Directory(a.notebookLogDir(nb)!)).appendLines(old, [
      jsonEncode({
        'v': 1,
        'dev': old,
        'seq': 1,
        'lc': 1000000,
        'ts': 1796083200000,
        'enc': 'none',
        'op': 'notebook.meta',
        'd': {'title': 'Garden'},
      }),
    ]);
    await a.syncPull(nb);
    expect((await a.warmRecorder(nb))?.state.meta['title'], 'Garden');
    // sleep-ok: nothing should happen, so there is nothing to wait for
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(named('A', nb), 'Back garden');

    // It writes on, and Eric's first device gets it.
    await l.selectPage(laptopPage);
    l.blocks = [
      Block(
          id: 'l1',
          type: BlockType.text,
          x: 0,
          y: 0,
          content: {'text': 'beans and peas'}),
    ];
    l.markDirty();
    await l.flushSave();
    await l.pushFolderNow(onServer);
    await a.selectNotebook(nb);
    await _until(() => repos['A']!
        .readPage(nb, laptopPage)
        .blocks
        .any((x) => x.content['text'] == 'beans and peas'));
    expect(l.serverProblem(onServer), isNull);
  }, skip: skip, timeout: _long);

  test(
      'forgotten while the server could not be told: joining again signs the '
      'device out first, then joins as new', () async {
    final setup = await ServerSetup.at(_server!);
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.personal,
        name: 'Eric notebooks',
        adminName: 'Eric',
        recoveryCode: newRecoveryCode());
    final a = await device('A');
    final accA = await a.joinServer(
        address: made.address, code: made.code, name: 'Eric');
    await a.createNotebook('Shared');
    await a.addSection(nameIt: false);
    final nb = a.notebookId!;
    await a.flushSave();
    expect(await a.moveNotebookToServer(nb, accA), isNull);
    final sharing = a.sharingFor(nb)!;
    final code =
        (await sharing.makeCode('write', open: true)).codeFor('write')!;
    final b = await device('B');
    final accB =
        await b.joinServer(address: _server!, code: code.short, name: 'Kim');
    expect(accB.state, JoinState.approved);
    await accB.ensureSession();
    // As forgetServer does when the server can't be reached.
    accB.forget(keepKey: true);
    final again =
        await b.joinServer(address: _server!, code: code.short, name: 'Kim');
    expect(again.state, JoinState.approved);
    expect(again.person, isNot(accB.person), reason: 'joined as new');
    expect(await b.addServerNotebooks(again, joined: true), 1);
  }, skip: skip, timeout: _long);

  test(
      'roles: an admin makes one, it opens a collection and a shared notebook, '
      'and the app says what each person may do', () async {
    final setup = await ServerSetup.at(_server!);
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.organisation,
        name: 'Riverside',
        adminName: 'Alex',
        recoveryCode: newRecoveryCode());
    final a = await device('A');
    final admin = await a.joinServer(
        address: made.address, code: made.code, name: 'Alex');
    await admin.ensureSession(again: true);
    expect(admin.hasRoles, isTrue);
    final team = await admin.manage('POST', '/api/v1/spaces', body: {
      'name': 'Maths',
      'color': 'teal',
      'layout': 'team',
      'joinMode': 'open'
    });
    final code = (team['code'] as Map)['short'] as String;
    final k = await device('K'), m = await device('M');
    final kim = await k.joinServer(address: _server!, code: code, name: 'Kim');
    final mo = await m.joinServer(address: _server!, code: code, name: 'Mo');
    await kim.ensureSession(again: true);
    await mo.ensureSession(again: true);
    expect(mo.may('people.manage'), isFalse);

    // The list, a new role, and giving it.
    final before = (await ServerRoles.read(admin.manage))!;
    expect(before.items.map((r) => r.id), ['manager', 'lead', 'member', 'guest']);
    expect(before.newPeople, 'member');
    await admin.manage('PATCH', '/api/v1/org/roles/member',
        body: {'can': ['notebooks.make', 'notebooks.share']});
    final collection = await admin
        .manage('POST', '/api/v1/collections', body: {'name': 'Resources'});
    final role = ServerRole.fromJson(
        await admin.manage('POST', '/api/v1/org/roles', body: {
      'name': 'Maths staff',
      'can': ['people.manage'],
      'opens': [
        {'collection': collection['id'], 'level': 'write'}
      ]
    }));
    expect(role.opens.single, (collection: collection['id'], level: 'write'));
    final given = await admin.manage(
        'PUT', '/api/v1/org/people/${mo.person}/roles',
        body: {'roles': [role.id]});
    expect(given['roles'], [role.id]);
    await mo.ensureSession(again: true);
    expect(mo.may('people.manage'), isTrue);
    expect(mo.may('notebooks.make'), isFalse);
    final people = await mo.manage('GET', '/api/v1/org/people');
    expect(
        (people['items'] as List)
            .cast<Map<String, dynamic>>()
            .where((x) => x['id'] == mo.person)
            .map(rolesOfPerson)
            .single,
        [role.id]);

    // Kim shares a notebook with the role by name, and takes it back.
    await k.createNotebook('Fractions');
    await k.addSection(nameIt: false);
    final nb = k.notebookId!;
    await k.flushSave();
    await kim.ensureSession(again: true);
    expect(await k.moveNotebookToServer(nb, kim), isNull);
    final sharing = k.sharingFor(nb)!;
    expect(sharing.links, isFalse);
    expect((await sharing.roles()).map((r) => r.id), contains(role.id));
    Future<String?> moHas() async => (await mo.ensureSession(again: true))
        .notebooks
        .where((n) => n['id'] == sharing.notebook)
        .firstOrNull?['level'] as String?;
    var st = await sharing.addRole(role.id, 'read');
    expect(st.roles.single.level, 'read');
    expect(st.roles.single.waits, isFalse);
    expect(await moHas(), 'read');
    await sharing.setLevel('role:${role.id}', 'write');
    expect(await moHas(), 'write');
    st = await sharing.remove('role:${role.id}');
    expect(st.roles, isEmpty);
    expect(await moHas(), isNull);

    // In a collection the role opens it stays shut until Kim lets it in.
    await admin.manage('PUT', '/api/v1/notebooks/${sharing.notebook}/collection',
        body: {'collection': collection['id']});
    expect(await moHas(), isNull);
    final asks = (await readServerNotebooks(k, kim))
        .mine
        .firstWhere((n) => n.id == sharing.notebook)
        .asks;
    expect(asks, [(role: role.id, name: 'Maths staff', level: 'write')]);
    expect((await sharing.load()).roles.single.waits, isTrue);
    st = await sharing.agree(role.id, 'write');
    expect(st.roles.single.waits, isFalse);
    expect(await moHas(), 'write');
    await sharing.agree(role.id, null);
    expect(await moHas(), isNull);

    // Who did what, with names, for whoever reads the activity.
    final log = await ServerAudit(admin).latest();
    expect(log.firstWhere((e) => e.action == 'notebook.agree').actorName, 'Kim');

    // What is refused is said in its own words.
    Future<String?> reason(Future<Object?> f) async {
      try {
        await f;
        return null;
      } on ServerProblem catch (e) {
        return e.extra['reason'] as String? ?? e.extra['field'] as String?;
      }
    }

    expect(
        await reason(mo.manage(
            'POST', '/api/v1/org/people/${admin.person}/suspend', body: {})),
        'outranked');
    expect(
        await reason(admin.manage('POST', '/api/v1/org/roles',
            body: {'name': 'maths STAFF'})),
        'taken');
    await admin.manage('PUT', '/api/v1/org/roles/default',
        body: {'role': role.id});
    expect(
        await reason(admin.manage('DELETE', '/api/v1/org/roles/${role.id}')),
        'in_use');
    expect(
        await reason(admin.manage('PUT', '/api/v1/org/sign-in/rules', body: {
          'items': [
            {'domain': 'nope', 'role': 'member'}
          ]
        })),
        'domain');
  }, skip: skip, timeout: _long);

  test(
      'discoverable: someone already on the server finds a second notebook and '
      'adds it, and nothing comes onto a device by itself', () async {
    final setup = await ServerSetup.at(_server!);
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.personal,
        name: 'Eric notebooks',
        adminName: 'Eric',
        recoveryCode: newRecoveryCode());
    final a = await device('A');
    final accA = await a.joinServer(
        address: made.address, code: made.code, name: 'Eric');
    await a.createNotebook('Recipes');
    await a.addSection(nameIt: false);
    final recipes = a.notebookId!;
    await a.flushSave();
    expect(await a.moveNotebookToServer(recipes, accA), isNull);
    await a.createNotebook('Holidays');
    await a.addSection(nameIt: false);
    final holidays = a.notebookId!;
    await a.flushSave();
    expect(await a.moveNotebookToServer(holidays, accA), isNull);

    // Kim joins with Recipes' code, and gets Recipes only.
    final code = (await a.sharingFor(recipes)!.makeCode('write', open: true))
        .codeFor('write')!;
    final b = await device('B');
    final accB =
        await b.joinServer(address: _server!, code: code.short, name: 'Kim');
    expect(await b.addServerNotebooks(accB, joined: true), 1);
    expect(await accB.discoverable(), isEmpty, reason: 'Holidays is private');

    // Eric makes Holidays discoverable; Kim sees it and joins it.
    final hol = a.sharingFor(holidays)!;
    expect((await hol.setDiscover(true, open: true)).discover,
        (level: 'read', open: true, audience: null));
    final found = await accB.discoverable();
    expect(found.map((x) => x['title']), ['Holidays']);
    final id = found.single['id'] as String;
    expect(await accB.joinDiscoverable(id), isTrue);
    expect(await b.addServerNotebook(accB, id), isTrue);
    expect(b.hasServerNotebook(accB, id), isTrue);

    // Remove from this device: gone here, still on the server, added back.
    final here = repos['B']!
        .notebooks
        .firstWhere((n) => b.serverNotebookId(n.id) == id)
        .id;
    expect(await b.removeNotebookFromThisComputer(here), isNull);
    expect(b.hasServerNotebook(accB, id), isFalse);
    expect(await b.addServerNotebooks(accB), 0, reason: 'not by itself');
    expect(await b.addServerNotebook(accB, id), isTrue);
    expect(b.hasServerNotebook(accB, id), isTrue);

    // Kim's next device gets neither by itself.
    final c = await device('C');
    final dev = await accB.addDeviceCode();
    final accC =
        await c.joinServer(address: _server!, code: dev.code, name: 'Kim');
    expect(await c.addServerNotebooks(accC), 0);
    expect(c.hasServerNotebook(accC, id), isFalse);
  }, skip: skip, timeout: _long);

  test(
      'two people type in the same box at once and both end with the same '
      'words', () async {
    final setup = await ServerSetup.at(_server!);
    await setup.checkCode(_setup!);
    final made = await setup.finish(
        code: _setup!,
        kind: ServerKind.personal,
        name: 'Eric notebooks',
        adminName: 'Eric',
        recoveryCode: newRecoveryCode());
    final a = await device('A');
    final accA = await a.joinServer(
        address: made.address, code: made.code, name: 'Eric');
    await a.createNotebook('Shared');
    await a.addSection(nameIt: false);
    final nb = a.notebookId!;
    final pageId = a.pageId!;
    a.blocks = [
      Block(
          id: 't1', type: BlockType.text, x: 0, y: 0, content: {'text': 'one'}),
    ];
    a.markDirty();
    await a.flushSave();
    expect(await a.moveNotebookToServer(nb, accA), isNull);
    final st = ServerNotebookState.load(a.notebookLogDir(nb)!);
    final code = await accA.manage(
        'POST', '/api/v1/notebooks/${st.notebook}/codes',
        body: {'level': 'write', 'mode': 'open'});
    final b = await device('B');
    final accB = await b.joinServer(
        address: _server!, code: code['short'] as String, name: 'Kim');
    expect(await b.addServerNotebooks(accB, joined: true), 1);
    final nbB =
        repos['B']!.notebooks.firstWhere((n) => b.isServerNotebook(n.id)).id;
    await a.selectNotebook(nb);
    await b.selectNotebook(nbB);
    await a.selectPage(pageId);
    await b.selectPage(pageId);
    await _until(() =>
        a.serverLinkState(nb) == ServerLinkState.connected &&
        b.serverLinkState(nbB) == ServerLinkState.connected);

    // The one whose words lose puts the two together when the other's
    // arrive. That was written but not sent until its next edit, and the
    // other device kept only its own words (review of 1.0.4).
    Block typed(Block x, String text) => x.id == 't1'
        ? Block(
            id: 't1', type: BlockType.text, x: 0, y: 0, content: {'text': text})
        : x;
    a.blocks = [for (final x in a.blocks) typed(x, 'one plus A')];
    a.markDirty();
    b.blocks = [for (final x in b.blocks) typed(x, 'one plus B')];
    b.markDirty();
    await a.flushSave();
    await b.flushSave();
    String t1(String who, String n) => repos[who]!
        .readPage(n, pageId)
        .blocks
        .firstWhere((x) => x.id == 't1')
        .content['text'] as String;
    await _until(() =>
        t1('A', nb) == t1('B', nbB) &&
        t1('A', nb).contains('A') &&
        t1('A', nb).contains('B'));
  }, skip: skip, timeout: _long);
  test(
      'hand-outs: a lead hands a page out, the member\'s own device copies it, '
      'reports on it, hands it in, and the lead sees what came after', () async {
    final setup = await _post('/setup', {
      'code': _setup,
      'kind': 'school',
      'name': 'Riverside',
      'timeZone': 'Australia/Sydney',
      'updatesTime': '00:00',
      'adminName': 'Alex',
      'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
      'saved': true,
    });
    final a = await device('A');
    final accA = await a.joinServer(
        address: _server!, code: setup['code'] as String, name: 'Alex');
    final space = await accA.manage('POST', '/api/v1/spaces',
        body: {'name': 'Physics', 'color': 'teal', 'layout': 'class'});
    final spaceId = space['id'] as String;
    final code = (space['code'] as Map)['short'] as String;
    final b = await device('B');
    final accB = await b.joinServer(address: _server!, code: code, name: 'Sam');
    final req = ((await accA.manage('GET', '/api/v1/org/requests'))['items'] as List).single as Map;
    await accA.manage('POST', '/api/v1/org/requests/${req['id']}/approve', body: {});
    expect(await accB.waitForAnswer(), JoinState.approved);
    await a.addServerNotebooks(accA);
    await b.addServerNotebooks(accB);
    String nbOf(String who, AppState app, String kind) => repos[who]!
        .notebooks
        .firstWhere((n) =>
            app.isServerNotebook(n.id) &&
            ServerNotebookState.load(n.logDir!).kind == kind)
        .id;
    final material = nbOf('A', a, 'material');

    // The lead writes a page in the team's material.
    await a.selectNotebook(material);
    await a.addSection(nameIt: false);
    final pageId = a.pageId!;
    a.renameNode(pageId, 'Lab 1');
    a.blocks = [
      Block(id: 't1', type: BlockType.text, x: 0, y: 0, content: {'text': 'Measure the swing.'}),
    ];
    a.markDirty();
    await a.flushSave();
    await _until(() => a.serverLinkState(material) == ServerLinkState.connected);
    await a.pushFolderNow(material);
    final bMaterial = nbOf('B', b, 'material');
    await b.selectNotebook(bMaterial);
    await _until(() {
      b.reloadNodes();
      return repos['B']!.loadNodes(bMaterial).any((n) => n.id == pageId);
    });

    // Hand it out to everyone.
    final h = await accA.manage('POST', '/api/v1/spaces/$spaceId/handouts', body: {
      'notebook': a.serverNotebookIdOf(material),
      'page': pageId,
      'title': 'Lab 1',
    });

    // Before B's device collects it, the lead sees "waiting", never "not started".
    var board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    expect(((board['people'] as List).single as Map)['state'], 'waiting');

    // B's own device makes the copy in its own My work, and says so.
    await _until(() => b.sidebarLayout.classes.isNotEmpty);
    expect(await b.collectHandouts(), 1);
    final mine = nbOf('B', b, 'part');
    final copy = repos['B']!
        .loadNodes(mine)
        .firstWhere((n) => n.kind == NodeKind.page && n.title == 'Lab 1');
    expect(repos['B']!.readPage(mine, copy.id).blocks.single.content['text'],
        'Measure the swing.');
    board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    expect(((board['people'] as List).single as Map)['state'], 'collected');
    // A second pass makes nothing more.
    expect(await b.collectHandouts(), 0);

    // The member works on it, then hands it in.
    await b.selectNotebook(mine);
    await b.selectPage(copy.id);
    b.blocks = [
      ...b.blocks,
      Block(id: 'w1', type: BlockType.text, x: 0, y: 100, content: {'text': 'My answer.'}),
    ];
    b.markDirty();
    await b.flushSave();
    await b.collectHandouts();
    Future<String> stateOf() async {
      final r = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
      return ((r['people'] as List).single as Map)['state'] as String;
    }
    expect(await stateOf(), 'working');
    expect(b.handoutOfPage(copy.id)?.id, h['id']);
    expect(await b.handInPage(mine, copy.id), isTrue);
    expect(await stateOf(), 'handed_in');

    // Pages stay editable: what is done after hand-in shows as changed, and the lead can tell what.
    b.blocks = [
      ...b.blocks,
      Block(id: 'w2', type: BlockType.text, x: 0, y: 200, content: {'text': 'A late thought.'}),
    ];
    b.markDirty();
    await b.flushSave();
    await b.collectHandouts();
    expect(await stateOf(), 'changed');
    board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    final snap = ((board['people'] as List).single as Map)['snapshot'] as Map<String, dynamic>;
    final late = b.lateWork(mine, copy.id, snap)!;
    expect(late.map((w) => (w.added, w.preview)).toList(), [(true, 'A late thought.')]);
  }, skip: skip, timeout: _long);

  test(
      'class import: a class notebook goes to a team, a student\'s work is held for leads, '
      'and only the matched student\'s own device collects it', () async {
    final setup = await _post('/setup', {
      'code': _setup,
      'kind': 'school',
      'name': 'Riverside',
      'timeZone': 'Australia/Sydney',
      'updatesTime': '00:00',
      'adminName': 'Alex',
      'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
      'saved': true,
    });
    final a = await device('A');
    final accA = await a.joinServer(
        address: _server!, code: setup['code'] as String, name: 'Alex');
    final space = await accA.manage('POST', '/api/v1/spaces',
        body: {'name': 'Physics', 'color': 'teal', 'layout': 'class'});
    final spaceId = space['id'] as String;
    final code = (space['code'] as Map)['short'] as String;
    Future<(AppState, ServerAccount)> student(String id, String name) async {
      final d = await device(id);
      final acc = await d.joinServer(address: _server!, code: code, name: name);
      final reqs = (await accA.manage('GET', '/api/v1/org/requests'))['items'] as List;
      final req = reqs.firstWhere((r) => (r as Map)['name'] == name) as Map;
      await accA.manage('POST', '/api/v1/org/requests/${req['id']}/approve', body: {});
      expect(await acc.waitForAnswer(), JoinState.approved);
      await d.addServerNotebooks(acc);
      return (d, acc);
    }
    final (b, accB) = await student('B', 'Priya');
    final (c, accC) = await student('C', 'Sam');
    await a.addServerNotebooks(accA);

    // A class notebook as OneNote makes one, on the lead's device.
    final nb = (await repos['A']!.createNotebook('Physics from OneNote')).id;
    final r = repos['A']!;
    var pos = 0;
    String sec(String group, String title) {
      final g = r.loadNodes(nb).where((n) => n.title == group).firstOrNull ??
          r.upsertNode(nb, TreeNode(kind: NodeKind.sectionGroup, title: group, position: 'g${(pos++).toString().padLeft(3, '0')}'));
      final s = r.upsertNode(nb, TreeNode(kind: NodeKind.section, title: title, parentId: g.id, position: 's${(pos++).toString().padLeft(3, '0')}'));
      r.upsertNode(nb, TreeNode(kind: NodeKind.page, title: '$title page', parentId: s.id, position: 'p${(pos++).toString().padLeft(3, '0')}'));
      return s.id;
    }
    sec('_Content Library', 'Using the Content Library');
    sec('_Collaboration Space', 'Using the Collaboration Space');
    sec('_Teacher Only', 'Marking notes');
    sec('Priya', 'Homework');
    sec('Sam', 'Homework');
    final shape = a.classShapeOf(nb)!;
    expect(shape.students, ['Priya', 'Sam']);

    final members = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/members'))['items'] as List)
        .cast<Map>();
    String personOf(String name) =>
        members.firstWhere((m) => m['name'] == name)['person'] as String;

    // Sam is not matched yet. Priya is, because the lead said so.
    final sent = await a.sendClassToTeam(
      from: nb,
      shape: shape,
      account: accA,
      spaceId: spaceId,
      students: [
        ClassStudentTarget('Priya', personOf('Priya')),
        const ClassStudentTarget('Sam', null),
      ],
    );
    expect(sent.failed, isNull);
    // Run again: nothing is made twice.
    final again = await a.sendClassToTeam(
      from: nb,
      shape: shape,
      account: accA,
      spaceId: spaceId,
      students: [
        ClassStudentTarget('Priya', personOf('Priya')),
        const ClassStudentTarget('Sam', null),
      ],
    );
    expect(again.done, isEmpty);

    // The leads see both held notebooks.
    final held = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/held'))['items'] as List).cast<Map>();
    expect({for (final h in held) h['label']: h['state']}, {'Priya': 'matched', 'Sam': 'waiting'});

    // Sam, matched to nothing, is told of nothing.
    expect(((await accC.manage('GET', '/api/v1/spaces/$spaceId/held'))['items'] as List), isEmpty);
    expect(await c.collectHeldWork(), 0);

    // Priya's own device collects her work, once it has reached the server.
    await _until(() => b.sidebarLayout.classes.isNotEmpty);
    var collected = 0;
    for (var i = 0; i < 100 && collected == 0; i++) {
      collected = await b.collectHeldWork();
      // sleep-ok: the server counts a copy once its usage is reported, about a minute
      if (collected == 0) await Future<void>.delayed(const Duration(seconds: 2));
    }
    expect(collected, 1);
    String partOf(String who, AppState app) => repos[who]!
        .notebooks
        .firstWhere((n) =>
            app.isServerNotebook(n.id) &&
            ServerNotebookState.load(n.logDir!).kind == 'part')
        .id;
    final mine = partOf('B', b);
    final titles = repos['B']!
        .loadNodes(mine)
        .where((n) => n.kind == NodeKind.section)
        .map((n) => n.title)
        .toList();
    expect(titles, contains('Homework'));
    expect(await b.collectHeldWork(), 0);
    expect(repos['B']!.loadNodes(mine).where((n) => n.kind == NodeKind.section && n.title == 'Homework').length, 1);

    // The lead sees it collected. The team's material and shared notebooks got their parts.
    final after = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/held'))['items'] as List).cast<Map>();
    expect({for (final h in after) h['label']: h['state']}, {'Priya': 'collected', 'Sam': 'waiting'});
    // Sam's device never held Priya's work.
    expect(repos['C']!.notebooks.any((n) => n.title == 'Priya'), isFalse);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 6)));

  test(
      'team notebooks: a team made after joining is one named group in the '
      'sidebar, however its notebooks were brought in', () async {
    final setup = await _post('/setup', {
      'code': _setup,
      'kind': 'school',
      'name': 'Riverside',
      'timeZone': 'Australia/Sydney',
      'updatesTime': '00:00',
      'adminName': 'Alex',
      'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
      'saved': true,
    });
    final a = await device('A');
    final acc = await a.joinServer(
        address: _server!, code: setup['code'] as String, name: 'Alex');
    // The team is made AFTER this device joined, then its notebooks are added one at a time.
    final team = await acc.manage('POST', '/api/v1/spaces',
        body: {'name': 'Physics', 'color': 'sky', 'layout': 'class'});
    final session = await acc.ensureSession(again: true);
    final inTeam = [
      for (final n in session.notebooks)
        if (n['space'] == team['id']) n['id'] as String
    ];
    expect(inTeam, hasLength(2));
    for (final id in inTeam) {
      expect(await a.addServerNotebook(acc, id), isTrue);
    }
    final blocks = a.sidebarLayout.classes;
    expect(blocks, hasLength(1));
    expect(blocks.single.space.name, 'Physics');
    expect(blocks.single.notebooks, hasLength(2));
    expect(a.sidebarLayout.own, isEmpty,
        reason: 'the team\'s notebooks are not loose notebooks');
  }, skip: skip, timeout: _long);

  test(
      'feedback: marks, a note and a suggestion go from the lead to the member and back, '
      'and a draft or another person\'s feedback is never seen', () async {
    final setup = await _post('/setup', {
      'code': _setup,
      'kind': 'school',
      'name': 'Riverside',
      'timeZone': 'Australia/Sydney',
      'updatesTime': '00:00',
      'adminName': 'Alex',
      'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
      'saved': true,
    });
    final a = await device('A');
    final accA = await a.joinServer(
        address: _server!, code: setup['code'] as String, name: 'Alex');
    final space = await accA.manage('POST', '/api/v1/spaces',
        body: {'name': 'Physics', 'color': 'teal', 'layout': 'class'});
    final spaceId = space['id'] as String;
    final code = (space['code'] as Map)['short'] as String;
    final b = await device('B');
    final accB = await b.joinServer(address: _server!, code: code, name: 'Sam');
    final req = ((await accA.manage('GET', '/api/v1/org/requests'))['items'] as List).single as Map;
    await accA.manage('POST', '/api/v1/org/requests/${req['id']}/approve', body: {});
    expect(await accB.waitForAnswer(), JoinState.approved);
    await a.addServerNotebooks(accA);
    await b.addServerNotebooks(accB);
    String nbOf(String who, AppState app, String kind) => repos[who]!
        .notebooks
        .firstWhere((n) =>
            app.isServerNotebook(n.id) &&
            ServerNotebookState.load(n.logDir!).kind == kind)
        .id;
    final material = nbOf('A', a, 'material');

    // The lead writes a page in the team's material.
    await a.selectNotebook(material);
    await a.addSection(nameIt: false);
    final pageId = a.pageId!;
    a.renameNode(pageId, 'Lab 1');
    a.blocks = [
      Block(id: 't1', type: BlockType.text, x: 0, y: 0, content: {'text': 'Measure the swing.'})..worth = 4,
    ];
    a.markDirty();
    await a.flushSave();
    await _until(() => a.serverLinkState(material) == ServerLinkState.connected);
    await a.pushFolderNow(material);
    final bMaterial = nbOf('B', b, 'material');
    await b.selectNotebook(bMaterial);
    await _until(() {
      b.reloadNodes();
      return repos['B']!.loadNodes(bMaterial).any((n) => n.id == pageId);
    });

    // Hand it out to everyone.
    final h = await accA.manage('POST', '/api/v1/spaces/$spaceId/handouts', body: {
      'notebook': a.serverNotebookIdOf(material),
      'page': pageId,
      'title': 'Lab 1',
    });

    // Before B's device collects it, the lead sees "waiting", never "not started".
    var board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    expect(((board['people'] as List).single as Map)['state'], 'waiting');

    // B's own device makes the copy in its own My work, and says so.
    await _until(() => b.sidebarLayout.classes.isNotEmpty);
    expect(await b.collectHandouts(), 1);
    final mine = nbOf('B', b, 'part');
    final copy = repos['B']!
        .loadNodes(mine)
        .firstWhere((n) => n.kind == NodeKind.page && n.title == 'Lab 1');
    expect(repos['B']!.readPage(mine, copy.id).blocks.single.content['text'],
        'Measure the swing.');
    board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    expect(((board['people'] as List).single as Map)['state'], 'collected');
    // A second pass makes nothing more.
    expect(await b.collectHandouts(), 0);

    // The member works on it, then hands it in.
    await b.selectNotebook(mine);
    await b.selectPage(copy.id);
    b.blocks = [
      ...b.blocks,
      Block(id: 'w1', type: BlockType.text, x: 0, y: 100, content: {'text': 'My answer.'}),
    ];
    b.markDirty();
    await b.flushSave();
    await b.collectHandouts();
    Future<String> stateOf() async {
      final r = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
      return ((r['people'] as List).single as Map)['state'] as String;
    }
    expect(await stateOf(), 'working');
    expect(b.handoutOfPage(copy.id)?.id, h['id']);
    expect(await b.handInPage(mine, copy.id), isTrue);
    expect(await stateOf(), 'handed_in');

    // ── Marking: the lead's device ──────────────────────────────────────────
    await a.addServerNotebooks(accA);
    final key = '${accA.org}/$spaceId';
    await _until(() => a.memberNotebookOf(key, 'Sam') != null, what: 'step 1');
    final samNb = a.memberNotebookOf(key, 'Sam')!;
    await a.selectNotebook(samNb);
    await _until(() {
      a.reloadNodes();
      return repos['A']!.loadNodes(samNb).any((n) => n.id == copy.id);
    }, what: 'step 2');
    await _until(() => repos['A']!.readPage(samNb, copy.id).blocks.any((x) => x.worth == 4), what: 'step 3');
    board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    var person = ((board['people'] as List).single as Map).cast<String, dynamic>();
    expect((person['submissions'] as List), hasLength(1));
    expect(await a.openMarking(accA, spaceId, person['person'] as String, samNb, copy.id, 1,
        handout: h['id'] as String, who: 'Sam'), isTrue);
    final target = a.markingTarget!;
    final question = a.markingQuestions().single;
    expect(a.markingGive(question.id, 3, 4), isTrue);
    a.selectedBlockId = question.id;
    expect(a.feedbackAddNote('Be exact.'), isTrue);
    expect(a.feedbackAddNote('Name it.', words: 'swing', instead: 'pendulum swing'), isTrue);
    final suggestion = a.feedbackOf(target.drafts, copy.id).notes.last;

    // The marking notebooks are not in the lead's sidebar, and the member has no way to see a draft.
    expect(a.notebooks.any((n) => n.id == target.drafts || n.id == target.feedback), isFalse);
    await b.addServerNotebooks(accB);
    final bTitles = repos['B']!.notebooks.map((n) => n.title).toList();
    expect(bTitles.contains('Drafts'), isFalse);
    expect(b.feedbackShown(copy.id).notes, isEmpty);

    // ── Send: written here first, then delivered by the app itself ──
    expect(a.markingSend(), isTrue);
    expect(a.markingWaiting(target.feedback), isTrue, reason: 'says it is still going out');
    await _until(() => !a.markingWaiting(target.feedback), what: 'delivered');
    await b.addServerNotebooks(accB);
    await b.collectHandouts();
    await _until(() => b.feedbackShown(copy.id).notes.length == 2, what: 'member sees it', seconds: 15);
    final seen = b.feedbackShown(copy.id);
    expect(seen.latest!.sent, isTrue);
    expect(seen.latest!.total, (got: 3.0, of: 4.0));
    await _until(() => true, what: 'x');
    expect(await stateOf(), 'returned');
    expect(b.takeMarksBack() || b.hasMarksBackPage, isTrue);

    // ── The member uses the suggestion as their own edit, then resubmits ────
    await b.selectNotebook(mine);
    await b.selectPage(copy.id);
    final note = b.feedbackShown(copy.id).notes.firstWhere((n) => n.kind == 'suggest');
    expect(b.feedbackUse(note), isTrue);
    await b.flushSave();
    expect(b.blocks.firstWhere((x) => x.id == question.id).content['text'], 'Measure the pendulum swing.');
    expect(await b.handInPage(mine, copy.id), isTrue);
    await b.pushFolderNow(mine);
    board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    person = ((board['people'] as List).single as Map).cast<String, dynamic>();
    expect((person['submissions'] as List), hasLength(2));
    await a.selectNotebook(samNb);
    await _until(() => a.suggestionUsed(samNb, suggestion), what: 'step 6');

    // The second hand-in is marked on its own, and the first mark stays what it was.
    a.debugResetMarking();
    expect(await a.openMarking(accA, spaceId, person['person'] as String, samNb, copy.id, 2,
        handout: h['id'] as String, who: 'Sam'), isTrue);
    expect(a.markingGive(question.id, 4, 4), isTrue);
    expect(a.markingSend(), isTrue);
    expect(a.feedbackOf(target.drafts, copy.id).results.map((r) => r.handIn).toList(), [1, 2]);
  }, skip: skip, timeout: _long);
  test(
      'feedback offline: the network is cut during Send and during hand-in, and nothing is lost, doubled or half sent', () async {
    final setup = await _post('/setup', {
      'code': _setup,
      'kind': 'school',
      'name': 'Riverside',
      'timeZone': 'Australia/Sydney',
      'updatesTime': '00:00',
      'adminName': 'Alex',
      'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
      'saved': true,
    });
    final a = await device('A');
    final accA = await a.joinServer(
        address: _server!, code: setup['code'] as String, name: 'Alex');
    final space = await accA.manage('POST', '/api/v1/spaces',
        body: {'name': 'Physics', 'color': 'teal', 'layout': 'class'});
    final spaceId = space['id'] as String;
    final code = (space['code'] as Map)['short'] as String;
    final b = await device('B');
    final accB = await b.joinServer(address: _server!, code: code, name: 'Sam');
    final req = ((await accA.manage('GET', '/api/v1/org/requests'))['items'] as List).single as Map;
    await accA.manage('POST', '/api/v1/org/requests/${req['id']}/approve', body: {});
    expect(await accB.waitForAnswer(), JoinState.approved);
    await a.addServerNotebooks(accA);
    await b.addServerNotebooks(accB);
    String nbOf(String who, AppState app, String kind) => repos[who]!
        .notebooks
        .firstWhere((n) =>
            app.isServerNotebook(n.id) &&
            ServerNotebookState.load(n.logDir!).kind == kind)
        .id;
    final material = nbOf('A', a, 'material');

    // The lead writes a page in the team's material.
    await a.selectNotebook(material);
    await a.addSection(nameIt: false);
    final pageId = a.pageId!;
    a.renameNode(pageId, 'Lab 1');
    a.blocks = [
      Block(id: 't1', type: BlockType.text, x: 0, y: 0, content: {'text': 'Measure the swing.'})..worth = 4,
    ];
    a.markDirty();
    await a.flushSave();
    await _until(() => a.serverLinkState(material) == ServerLinkState.connected);
    await a.pushFolderNow(material);
    final bMaterial = nbOf('B', b, 'material');
    await b.selectNotebook(bMaterial);
    await _until(() {
      b.reloadNodes();
      return repos['B']!.loadNodes(bMaterial).any((n) => n.id == pageId);
    });

    // Hand it out to everyone.
    final h = await accA.manage('POST', '/api/v1/spaces/$spaceId/handouts', body: {
      'notebook': a.serverNotebookIdOf(material),
      'page': pageId,
      'title': 'Lab 1',
    });

    // Before B's device collects it, the lead sees "waiting", never "not started".
    var board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    expect(((board['people'] as List).single as Map)['state'], 'waiting');

    // B's own device makes the copy in its own My work, and says so.
    await _until(() => b.sidebarLayout.classes.isNotEmpty);
    expect(await b.collectHandouts(), 1);
    final mine = nbOf('B', b, 'part');
    final copy = repos['B']!
        .loadNodes(mine)
        .firstWhere((n) => n.kind == NodeKind.page && n.title == 'Lab 1');
    expect(repos['B']!.readPage(mine, copy.id).blocks.single.content['text'],
        'Measure the swing.');
    board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    expect(((board['people'] as List).single as Map)['state'], 'collected');
    // A second pass makes nothing more.
    expect(await b.collectHandouts(), 0);

    // The member works on it, then hands it in.
    await b.selectNotebook(mine);
    await b.selectPage(copy.id);
    b.blocks = [
      ...b.blocks,
      Block(id: 'w1', type: BlockType.text, x: 0, y: 100, content: {'text': 'My answer.'}),
    ];
    b.markDirty();
    await b.flushSave();
    await b.collectHandouts();
    Future<String> stateOf() async {
      final r = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
      return ((r['people'] as List).single as Map)['state'] as String;
    }
    expect(await stateOf(), 'working');
    expect(b.handoutOfPage(copy.id)?.id, h['id']);
    expect(await b.handInPage(mine, copy.id), isTrue);
    expect(await stateOf(), 'handed_in');

    // ── Marking: the lead's device ──────────────────────────────────────────
    await a.addServerNotebooks(accA);
    final key = '${accA.org}/$spaceId';
    await _until(() => a.memberNotebookOf(key, 'Sam') != null, what: 'step 1');
    final samNb = a.memberNotebookOf(key, 'Sam')!;
    await a.selectNotebook(samNb);
    await _until(() {
      a.reloadNodes();
      return repos['A']!.loadNodes(samNb).any((n) => n.id == copy.id);
    }, what: 'step 2');
    await _until(() => repos['A']!.readPage(samNb, copy.id).blocks.any((x) => x.worth == 4), what: 'step 3');
    board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    var person = ((board['people'] as List).single as Map).cast<String, dynamic>();
    expect((person['submissions'] as List), hasLength(1));
    expect(await a.openMarking(accA, spaceId, person['person'] as String, samNb, copy.id, 1,
        handout: h['id'] as String, who: 'Sam'), isTrue);
    final target = a.markingTarget!;
    final question = a.markingQuestions().single;
    expect(a.markingGive(question.id, 3, 4), isTrue);
    a.selectedBlockId = question.id;
    expect(a.feedbackAddNote('Be exact.'), isTrue);
    expect(a.feedbackAddNote('Name it.', words: 'swing', instead: 'pendulum swing'), isTrue);
    final suggestion = a.feedbackOf(target.drafts, copy.id).notes.last;

    // The marking notebooks are not in the lead's sidebar, and the member has no way to see a draft.
    expect(a.notebooks.any((n) => n.id == target.drafts || n.id == target.feedback), isFalse);
    await b.addServerNotebooks(accB);
    final bTitles = repos['B']!.notebooks.map((n) => n.title).toList();
    expect(bTitles.contains('Drafts'), isFalse);
    expect(b.feedbackShown(copy.id).notes, isEmpty);

    // ── The network goes while Send is under way ──
    await _cutNetwork();
    expect(a.markingSend(), isTrue);
    expect(a.markingWaiting(target.feedback), isTrue, reason: 'says it is still going out');
    await Future<void>.delayed(const Duration(seconds: 4)); // sleep-ok: the server is down
    expect(a.markingWaiting(target.feedback), isTrue);
    expect(b.feedbackShown(copy.id).notes, isEmpty, reason: 'nothing half sent');
    await _restoreNetwork();
    await _until(() => !a.markingWaiting(target.feedback), seconds: 90, what: 'delivered after the network came back');
    await b.addServerNotebooks(accB);
    await b.collectHandouts();
    await _until(() => b.feedbackShown(copy.id).notes.length == 2, what: 'member sees it', seconds: 20);
    // Exactly what was sent: two notes, one result, not doubled.
    final seen = b.feedbackShown(copy.id);
    expect(seen.notes, hasLength(2));
    expect(seen.results, hasLength(1));
    expect(seen.latest!.total, (got: 3.0, of: 4.0));
    expect(await stateOf(), 'returned');

    // ── The network goes while the member hands in again ──
    await b.selectNotebook(mine);
    await b.selectPage(copy.id);
    final note = seen.notes.firstWhere((n) => n.kind == 'suggest');
    expect(b.feedbackUse(note), isTrue);
    await b.flushSave();
    await _cutNetwork();
    expect(await b.handInPage(mine, copy.id), isFalse, reason: 'cannot hand in with no network, and says so');
    expect(b.blocks.firstWhere((x) => x.id == question.id).content['text'], 'Measure the pendulum swing.',
        reason: 'their edit is kept');
    await _restoreNetwork();
    await _until(() => b.serverLinkState(mine) == ServerLinkState.connected, seconds: 60, what: 'member reconnects');
    expect(await b.handInPage(mine, copy.id), isTrue);
    board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    person = ((board['people'] as List).single as Map).cast<String, dynamic>();
    expect((person['submissions'] as List), hasLength(2), reason: 'one more hand-in, not two');
    await b.pushFolderNow(mine);
    await a.selectNotebook(samNb);
    await _until(() => a.suggestionUsed(samNb, suggestion), seconds: 60, what: 'lead sees Used');
  }, skip: skip, timeout: _long);
  test(
      'feedback two members: each member sees only their own feedback, '
      'never a draft or anyone else\'s', () async {
    final setup = await _post('/setup', {
      'code': _setup,
      'kind': 'school',
      'name': 'Riverside',
      'timeZone': 'Australia/Sydney',
      'updatesTime': '00:00',
      'adminName': 'Alex',
      'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
      'saved': true,
    });
    final a = await device('A');
    final accA = await a.joinServer(address: _server!, code: setup['code'] as String, name: 'Alex');
    final space = await accA.manage('POST', '/api/v1/spaces', body: {'name': 'Physics', 'color': 'teal', 'layout': 'class'});
    final spaceId = space['id'] as String;
    final code = (space['code'] as Map)['short'] as String;
    final members = <String, AppState>{};
    final accounts = <String, ServerAccount>{};
    for (final who in ['Sam', 'Kim']) {
      final d = members[who] = await device(who);
      accounts[who] = await d.joinServer(address: _server!, code: code, name: who);
      final reqs = ((await accA.manage('GET', '/api/v1/org/requests'))['items'] as List).cast<Map>();
      await accA.manage('POST', '/api/v1/org/requests/${reqs.single['id']}/approve', body: {});
      expect(await accounts[who]!.waitForAnswer(), JoinState.approved);
    }
    await a.addServerNotebooks(accA);
    for (final who in members.keys) {
      await members[who]!.addServerNotebooks(accounts[who]!);
    }
    String nbOf(String who, AppState app, String kind) => repos[who]!
        .notebooks
        .firstWhere((n) => app.isServerNotebook(n.id) && ServerNotebookState.load(n.logDir!).kind == kind)
        .id;
    final material = nbOf('A', a, 'material');
    await a.selectNotebook(material);
    await a.addSection(nameIt: false);
    final pageId = a.pageId!;
    a.renameNode(pageId, 'Lab 1');
    a.blocks = [Block(id: 't1', type: BlockType.text, x: 0, y: 0, content: {'text': 'Measure the swing.'})..worth = 4];
    a.markDirty();
    await a.flushSave();
    await _until(() => a.serverLinkState(material) == ServerLinkState.connected);
    await a.pushFolderNow(material);
    for (final who in members.keys) {
      final nb = nbOf(who, members[who]!, 'material');
      await members[who]!.selectNotebook(nb);
      await _until(() {
        members[who]!.reloadNodes();
        return repos[who]!.loadNodes(nb).any((n) => n.id == pageId);
      }, what: '$who has the material');
    }
    final h = await accA.manage('POST', '/api/v1/spaces/$spaceId/handouts',
        body: {'notebook': a.serverNotebookIdOf(material), 'page': pageId, 'title': 'Lab 1'});
    final mine = <String, String>{};
    final copy = <String, String>{};
    for (final who in members.keys) {
      final d = members[who]!;
      await _until(() => d.sidebarLayout.classes.isNotEmpty, what: '$who sees the class');
      expect(await d.collectHandouts(), 1);
      mine[who] = nbOf(who, d, 'part');
      copy[who] = repos[who]!.loadNodes(mine[who]!).firstWhere((n) => n.kind == NodeKind.page && n.title == 'Lab 1').id;
      await d.selectNotebook(mine[who]!);
      await d.selectPage(copy[who]!);
      d.blocks = [...d.blocks, Block(id: 'w-$who', type: BlockType.text, x: 0, y: 100, content: {'text': 'Answer from $who.'})];
      d.markDirty();
      await d.flushSave();
      await d.collectHandouts();
      expect(await d.handInPage(mine[who]!, copy[who]!), isTrue);
    }

    // The lead marks each member's page and sends it.
    await a.addServerNotebooks(accA);
    final key = '${accA.org}/$spaceId';
    final board = ((await accA.manage('GET', '/api/v1/spaces/$spaceId/handouts'))['items'] as List).single as Map;
    final people = [for (final x in (board['people'] as List)) (x as Map).cast<String, dynamic>()];
    final marked = <String, ({String drafts, String feedback})>{};
    for (final who in members.keys) {
      await _until(() => a.memberNotebookOf(key, who) != null, what: 'lead has $who');
      final nb = a.memberNotebookOf(key, who)!;
      await a.selectNotebook(nb);
      await _until(() {
        a.reloadNodes();
        return repos['A']!.loadNodes(nb).any((n) => n.id == copy[who]);
      }, what: 'lead has $who page');
      await _until(() => repos['A']!.readPage(nb, copy[who]!).blocks.any((x) => x.worth == 4), what: 'worth arrived');
      final p = people.firstWhere((x) => x['name'] == who);
      expect(await a.openMarking(accA, spaceId, p['person'] as String, nb, copy[who]!, 1, handout: h['id'] as String, who: who), isTrue);
      final t = a.markingTarget!;
      marked[who] = (drafts: t.drafts, feedback: t.feedback);
      a.markingGive(a.markingQuestions().single.id, who == 'Sam' ? 3 : 1, 4);
      a.selectedBlockId = a.markingQuestions().single.id;
      a.feedbackAddNote('Private note for $who.');
      expect(a.markingSend(), isTrue);
    }
    expect(marked['Sam']!.feedback, isNot(marked['Kim']!.feedback), reason: 'one Feedback notebook for each member');
    expect(marked['Sam']!.drafts, marked['Kim']!.drafts, reason: 'one Drafts notebook for the team');
    for (final who in members.keys) {
      await _until(() => !a.markingWaiting(marked[who]!.feedback), seconds: 60, what: '$who feedback delivered');
    }

    // Each member sees their own, and nothing else.
    for (final who in members.keys) {
      final d = members[who]!;
      await d.addServerNotebooks(accounts[who]!);
      await d.collectHandouts();
      await _until(() => d.feedbackShown(copy[who]!).notes.length == 1, what: '$who sees feedback', seconds: 20);
      final seen = d.feedbackShown(copy[who]!);
      expect(seen.notes.single.text, 'Private note for $who.');
      expect(seen.latest!.total.got, who == 'Sam' ? 3.0 : 1.0);
      // Not in this device's notebooks at all: not a draft, not anyone else's feedback.
      final titles = repos[who]!.notebooks.where((n) => d.isFeedbackNotebook(n.id)).toList();
      expect(titles, hasLength(1), reason: 'only their own Feedback notebook is on their device');
      final other = who == 'Sam' ? 'Kim' : 'Sam';
      final session = await accounts[who]!.ensureSession(again: true);
      final ids = [for (final n in session.notebooks) n['id']];
      expect(ids.contains(a.serverNotebookId(marked[other]!.feedback)), isFalse, reason: 'the server does not even list it');
      expect(ids.contains(a.serverNotebookId(marked['Sam']!.drafts)), isFalse, reason: 'nor the drafts');
      // And no page of theirs mentions the other member's note.
      expect(d.feedbackShown(copy[who]!).notes.any((n) => n.text.contains(other)), isFalse);
    }
  }, skip: skip, timeout: _long);
}
