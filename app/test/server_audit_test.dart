import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/bytes.dart';
import 'package:openote/sync/server_audit.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_wire.dart';

/// A stand-in server log: a chain built the way the server builds it, and a
/// head signed with a key that plays the organisation's.
class _Log {
  _Log(this.key);
  final DeviceKey key;
  final entries = <Map<String, Object?>>[];

  void add(String action, {String detail = '{}'}) {
    final prev = entries.isEmpty ? genesis : entries.last['hash'] as String;
    final e = <String, Object?>{
      'id': entries.length + 1,
      'at': 1000 + entries.length,
      'actor': 'p1',
      'device': 'd1',
      'action': action,
      'target': 't',
      'detail': detail,
      'prev': prev,
    };
    e['hash'] = sha256Hex(utf8.encode(AuditEntry(e).hashed));
    entries.add(e);
  }

  Map<String, dynamic> head({String? signWith}) {
    final last = entries.last;
    final text =
        'openote-audit-v1\n${last['id']}\n${last['hash']}\n${last['at']}';
    return {
      'n': last['id'],
      'hash': last['hash'],
      'at': last['at'],
      'key': b64url(key.publicKey),
      'signature': b64url(key.sign(utf8.encode(signWith ?? text))),
    };
  }

  Future<Map<String, dynamic>> call(String method, String path) async {
    final after = int.parse(RegExp(r'after=(\d+)').firstMatch(path)!.group(1)!);
    final items = entries.where((e) => (e['id'] as int) > after).toList();
    return {'items': items, 'more': false, 'head': head()};
  }
}

void main() {
  late Directory dir;
  late DeviceKey org;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('audit');
    org = DeviceKey.generate();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  ServerAudit audit(_Log log) => ServerAudit.with_(
      call: log.call, dir: dir, orgKey: b64url(org.publicKey));

  test('a whole log checks out, and only the new part is read next time',
      () async {
    final log = _Log(org)
      ..add('notebook.create')
      ..add('person.role');
    final a = audit(log);
    final first = await a.check();
    expect(first.intact, isTrue);
    expect(first.upTo, 2);
    expect(first.newEntries, 2);
    log.add('server.backup');
    final next = await a.check();
    expect(next.intact, isTrue);
    expect(next.newEntries, 1);
  });

  test('a changed entry is found', () async {
    final log = _Log(org)
      ..add('notebook.create')
      ..add('notebook.delete');
    log.entries[1]['target'] = 'someone else';
    final r = await audit(log).check();
    expect(r.intact, isFalse);
    expect(r.problem, 'changed');
  });

  test('a row taken out of the middle is found as a cut', () async {
    final log = _Log(org)
      ..add('a.b')
      ..add('c.d')
      ..add('e.f');
    log.entries.removeAt(1);
    final r = await audit(log).check();
    expect(r.intact, isFalse);
    expect(r.problem, 'cut');
  });

  test('an entry with its hash blanked is found as changed', () async {
    final log = _Log(org)
      ..add('a.b')
      ..add('c.d')
      ..add('e.f');
    log.entries[1]['hash'] = null;
    final r = await audit(log).check();
    expect(r.intact, isFalse);
    expect(r.problem, 'changed');
  });

  test('a row missing between what was held and what is new is found',
      () async {
    final log = _Log(org)
      ..add('a.b')
      ..add('c.d');
    final a = audit(log);
    await a.check();
    log
      ..add('e.f')
      ..add('g.h');
    log.entries.removeAt(2);
    final r = await a.check();
    expect(r.intact, isFalse);
    expect(r.problem, 'cut');
  });

  test('entries from before the chain started, without hashes, are allowed',
      () async {
    final log = _Log(org)..add('a.b');
    log.entries.insert(0, {
      'id': 0,
      'at': 1,
      'actor': null,
      'device': null,
      'action': 'old.entry',
      'target': 't',
      'detail': '{}',
      'prev': null,
      'hash': null,
    });
    final r = await audit(log).check();
    expect(r.intact, isTrue);
    expect(r.newEntries, 1);
  });

  test('a log cut back to before what this device saw is found', () async {
    final log = _Log(org)
      ..add('a.b')
      ..add('c.d')
      ..add('e.f');
    final a = audit(log);
    expect((await a.check()).upTo, 3);
    log.entries.removeLast();
    final r = await a.check();
    expect(r.intact, isFalse);
    expect(r.problem, 'cut');
  });

  test('a rewritten start that no longer joins up is found', () async {
    final log = _Log(org)
      ..add('a.b')
      ..add('c.d');
    final a = audit(log);
    await a.check();
    // Someone rebuilds entry 2 with a different past, hashes and all.
    final other = _Log(org)
      ..add('x.y')
      ..add('c.d');
    log.entries
      ..clear()
      ..addAll(other.entries);
    log.add('e.f');
    final r = await a.check();
    expect(r.intact, isFalse);
  });

  test('a head signed by another key is found', () async {
    final log = _Log(org)..add('a.b');
    final a = ServerAudit.with_(
        call: (m, p) async => {
              'items': log.entries,
              'more': false,
              'head': _Log(DeviceKey.generate())
                  .also((l) => l.entries.addAll(log.entries))
                  .head(),
            },
        dir: dir,
        orgKey: b64url(org.publicKey));
    final r = await a.check();
    expect(r.intact, isFalse);
    expect(r.problem, 'signature');
  });

  test('the file an admin saves holds every entry and the head', () async {
    final log = _Log(org)
      ..add('a.b')
      ..add('c.d');
    final text = await audit(log).exportFile();
    final j = jsonDecode(text) as Map;
    expect(j['format'], 'openote-audit-1');
    expect((j['entries'] as List).length, 2);
    expect((j['head'] as Map)['n'], 2);
  });

  test('an entry is read as words from its facts', () {
    final e = AuditEntry({
      'id': 1,
      'at': 1,
      'actor': 'p1',
      'action': 'notebook.delete',
      'target': 'notebook:n',
      'detail': '{"title":"Maths"}',
    });
    expect(e.detail['title'], 'Maths');
    expect(ServerProblem('needs_approval').code, 'needs_approval');
  });
}

extension<T> on T {
  T also(void Function(T) f) {
    f(this);
    return this;
  }
}
