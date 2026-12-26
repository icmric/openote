// An unfinished server is kept on the device before the first change in the
// hosting account, and is still there after a restart (a new object reading
// the same folder). Files go only to a temporary folder.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/pending_server.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('onote_pending_'));
  tearDown(() => dir.deleteSync(recursive: true));

  PendingServer make(String id, {String via = 'cloudflare'}) => PendingServer(
      id: id,
      via: via,
      worker: 'notes',
      accountId: 'acct',
      serverName: 'Eric’s notebooks',
      adminName: 'Eric',
      personal: false,
      together: true,
      hostname: 'notes.example.org',
      zoneId: 'zone',
      origin: 'https://notes.example.org',
      setupCode: 'SETUPCODE',
      recoveryCode: 'RECOVERYCODE');

  test('kept, read back after a restart, with its secrets', () async {
    await PendingServers(dir.path).save(make('a'));
    final back = PendingServers(dir.path).load().single;
    expect(back.id, 'a');
    expect(back.worker, 'notes');
    expect(back.via, 'cloudflare');
    expect(back.personal, isFalse);
    expect(back.together, isTrue);
    expect(back.origin, 'https://notes.example.org');
    expect(back.setupCode, 'SETUPCODE');
    expect(back.recoveryCode, 'RECOVERYCODE');
    expect(back.recoverySaved, isFalse);
  });

  test('the secrets are never written to the plain file', () async {
    await PendingServers(dir.path).save(make('a'));
    final text = File('${dir.path}/pending-servers.json').readAsStringSync();
    expect(text, isNot(contains('SETUPCODE')));
    expect(text, isNot(contains('RECOVERYCODE')));
  });

  test('a changed record replaces itself; several are kept apart', () async {
    final list = PendingServers(dir.path);
    await list.save(make('a'));
    await list.save(make('b', via: 'docker'));
    final p = make('a')
      ..recoverySaved = true
      ..recoveryCode = 'NEWCODE';
    await list.save(p);
    final all = PendingServers(dir.path).load();
    expect(all.map((e) => e.id).toSet(), {'a', 'b'});
    final a = all.firstWhere((e) => e.id == 'a');
    expect(a.recoverySaved, isTrue);
    expect(a.recoveryCode, 'NEWCODE');
    expect(all.firstWhere((e) => e.id == 'b').via, 'docker');
  });

  test('removed means gone, secrets too', () async {
    final list = PendingServers(dir.path);
    await list.save(make('a'));
    await list.remove('a');
    expect(PendingServers(dir.path).load(), isEmpty);
    // A new record with no secrets does not find the old ones.
    await list.save(make('a')
      ..setupCode = null
      ..recoveryCode = null);
    final back = PendingServers(dir.path).load().single;
    expect(back.recoveryCode, isNull);
    expect(back.setupCode, isNull);
  });

  test('a file that cannot be read is no list, never an error', () {
    File('${dir.path}/pending-servers.json').writeAsStringSync('{not json');
    expect(PendingServers(dir.path).load(), isEmpty);
    File('${dir.path}/pending-servers.json')
        .writeAsStringSync('[1, {"id": "x"}, null]');
    expect(PendingServers(dir.path).load(), isEmpty);
  });
}
