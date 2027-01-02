@Timeout(Duration(minutes: 30))
library;

// Timing probe, not a check: a big notebook syncing through a REAL local
// Openote Server while the app is used (docs/speed round, "while a big sync
// runs"). Skipped unless PROBE_SYNC is set.
//
//   PROBE_SYNC=setup  PROBE_SERVER=http://127.0.0.1:8791 PROBE_SETUP=<token>
//       PROBE_A=<workspace folder to put on the server (a COPY)>
//       PROBE_B=<empty folder for the second device> PROBE_KEYS=<folder>
//     joins A, puts its first notebook on the server, adds B as the same
//     person's second device, lets B download it, and writes both devices'
//     key stores to PROBE_KEYS/A and PROBE_KEYS/B (one file per key, for the
//     stand-in secret-tool in /root/fakebin2).
//   PROBE_SYNC=load PROBE_B=... PROBE_KEYS=... PROBE_SECONDS=60
//     reopens B and keeps writing pages (some with long ink) for that long,
//     which the app on A has to take in as it runs.
//
// Throwaway data only: a copy of a probe notebook, a local server with an
// empty data folder, a stand-in key store. Never a real notebook or account.
import 'dart:collection';
import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/secret_store.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/device_code.dart';
import 'package:openote/sync/server_setup.dart';

import 'support/sqlite.dart';

final _mode = Platform.environment['PROBE_SYNC'];

class _Secrets extends MapBase<String, String> {
  final all = <String, Map<String, String>>{};
  Map<String, String> get _mine =>
      all.putIfAbsent(Zone.current[#device] as String? ?? '', () => {});
  @override
  String? operator [](Object? key) => _mine[key];
  @override
  void operator []=(String key, String value) => _mine[key] = value;
  @override
  void clear() => _mine.clear();
  @override
  Iterable<String> get keys => _mine.keys;
  @override
  String? remove(Object? key) => _mine.remove(key);
}

T _on<T>(String name, T Function() run) =>
    runZoned(run, zoneValues: {#device: name});

String _hex(String s) =>
    utf8.encode(s).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void _dump(String dir, Map<String, String> m) {
  Directory(dir).createSync(recursive: true);
  for (final e in m.entries) {
    File('$dir/${_hex(e.key)}').writeAsStringSync(e.value);
  }
}

Map<String, String> _load(String dir) => {
      for (final f in Directory(dir).listSync().whereType<File>())
        utf8.decode([
          for (var i = 0; i < f.uri.pathSegments.last.length; i += 2)
            int.parse(f.uri.pathSegments.last.substring(i, i + 2), radix: 16)
        ]): f.readAsStringSync()
    };

Future<void> _until(bool Function() ok, {int seconds = 60, String what = ''}) async {
  for (var i = 0; i < seconds * 10 && !ok(); i++) {
    // sleep-ok: waiting on a real local server
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(ok(), isTrue, reason: what);
}

void main() {
  final skip = _mode == null ? 'PROBE_SYNC not set' : null;
  setUpAll(() {
    if (_mode != null) initSqliteForTests();
  });

  test('set up a server, put the notebook on it, add a second device',
      () async {
    if (_mode != 'setup') return;
    final env = Platform.environment;
    final server = env['PROBE_SERVER']!, setupCode = env['PROBE_SETUP']!;
    final keys = env['PROBE_KEYS']!;
    final secrets = _Secrets();
    SecretStore.debugBackend = secrets;
    addTearDown(() => SecretStore.debugBackend = null);
    final setup = await ServerSetup.at(server);
    await setup.checkCode(setupCode);
    final made = await setup.finish(
        code: setupCode,
        kind: ServerKind.personal,
        name: 'Probe',
        adminName: 'Eric',
        recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2',
        locale: 'en',
        autoUpdate: false);

    final repoA = await Repository.openAt(Directory(env['PROBE_A']!));
    final a = AppState(repoA)..spellCheckEnabled = false;
    final accA = await _on('A', () async {
      final acc = await a.joinServer(
          address: made.address, code: made.code, name: 'Eric');
      final nb = repoA.notebooks.first.id;
      await a.selectNotebook(nb);
      final sw = Stopwatch()..start();
      expect(await a.moveNotebookToServer(nb, acc), isNull);
      // ignore: avoid_print
      print('PROBE put the notebook on the server: ${sw.elapsedMilliseconds} ms');
      return acc;
    });

    final repoB = await Repository.openAt(Directory(env['PROBE_B']!));
    final b = AppState(repoB)..spellCheckEnabled = false;
    final p = await _on('A', () => a.ownDevices.open(accA));
    final found = _on('A', p.wait);
    final met = await _on(
        'B', () => b.ownDevices.meet(server, DeviceCode9.parse(p.code.shown)!));
    final asked = _on('B', () => b.ownDevices.askToBeAdded(met));
    final f = (await found)!;
    await _on('A', () => a.ownDevices.accept(p, f));
    expect(await asked, isTrue);
    final accB = await _on('B', () => b.ownDevices.finish(met));
    final sw = Stopwatch()..start();
    await _on('B', () => b.addServerNotebooks(accB, joined: true));
    final nbB = repoB.notebooks.firstWhere((n) => b.isServerNotebook(n.id)).id;
    await _on('B', () => b.selectNotebook(nbB));
    await _until(() {
      b.reloadNodes();
      return b.nodes.length > 100;
    }, seconds: 600, what: 'B has the pages');
    // ignore: avoid_print
    print('PROBE second device has ${b.nodes.length} rows after '
        '${sw.elapsedMilliseconds} ms');
    _dump('$keys/A', secrets.all['A']!);
    _dump('$keys/B', secrets.all['B']!);
    for (final x in [a, b]) {
      x.cancelPendingSave();
      x.dispose();
    }
  }, skip: skip, timeout: const Timeout(Duration(minutes: 20)));

  test('the second device keeps writing', () async {
    if (_mode != 'load') return;
    // The app's own start-up needs the binding; the test binding would answer every request with 400.
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    SecretStore.debugBackend = _load('${env['PROBE_KEYS']}/B');
    addTearDown(() => SecretStore.debugBackend = null);
    final repo = await Repository.openAt(Directory(env['PROBE_B']!));
    final app = AppState(repo)..spellCheckEnabled = false;
    await app.init();
    final nb = repo.notebooks.firstWhere((n) => app.isServerNotebook(n.id)).id;
    await app.selectNotebook(nb);
    final seconds = int.parse(env['PROBE_SECONDS'] ?? '60');
    final end = DateTime.now().add(Duration(seconds: seconds));
    var n = 0;
    while (DateTime.now().isBefore(end)) {
      await app.addPage(focusTitle: false);
      app.renameNode(app.pageId!, 'Load $n');
      app.blocks = [
        for (var i = 0; i < 30; i++)
          Block(
              type: BlockType.text,
              x: 40,
              y: 100.0 + i * 60,
              w: 500,
              content: {'text': 'Line $i of load page $n, with some words.'}),
        if (n % 5 == 0)
          Block(type: BlockType.ink, x: 40, y: 3000, w: 900, h: 2000, content: {
            'strokes': [
              for (var k = 0; k < 800; k++)
                {
                  'id': 'l$n-$k',
                  'x': [for (var j = 0; j < 12; j++) 50.0 + (k % 80) * 10 + j],
                  'y': [for (var j = 0; j < 12; j++) 3000.0 + (k ~/ 80) * 9 + j * 0.5],
                }
            ]
          }),
      ];
      app.markDirty();
      await app.flushSave();
      n++;
      // sleep-ok: pace of a person writing quickly
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
    await app.pushFolderNow(nb);
    // ignore: avoid_print
    print('PROBE load wrote $n pages in $seconds s');
    app.cancelPendingSave();
    app.dispose();
  }, skip: skip, timeout: const Timeout(Duration(minutes: 20)));
}
