// A person's own devices across servers (docs/server/28): what they tell each
// other through a server that reads, changes, holds back and repeats it, and
// that a device only gets onto a server when one already there said yes.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/secret_store.dart';
import 'package:openote/state/own_devices_state.dart';
import 'package:openote/sync/device_code.dart';
import 'package:openote/sync/own_devices.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';

import 'support/fake_server.dart';

String _id(int n) => '0198f3c2-0000-7000-8000-${'$n'.padLeft(12, '0')}';

class _Device implements OwnDevicesHost {
  _Device(this.name, this.id, this.dir, this.servers);
  final String name, id, dir;
  final List<FakeServer> servers;
  final accounts = <String, ServerAccount>{};
  late final state = OwnDevicesState(this, dir)..debugClient = client;
  int notebooks = 0;

  ServerClient client(String origin) =>
      servers.firstWhere((s) => s.origin == origin).client(origin);
  T run<T>(T Function() f) => onDevice(name, f);
  Future<ServerAccount> join(FakeServer s) => run(() async => accounts[s.org] =
      await ServerAccount.join(
          workspace: dir, address: s.origin, code: '482 9167', name: 'Eric', device: id, label: name, clientFor: client));

  @override
  Future<int> addServerNotebooks(ServerAccount a, {bool joined = false}) async =>
      notebooks++;
  @override
  Future<ServerAccount> joinLetIn(
          {required String address, required String org, required String orgKey}) async =>
      accounts[org] = await ServerAccount.join(
          workspace: dir, address: address, code: null, onlyOrg: org, orgKey: orgKey, name: name, device: id, label: name, clientFor: client);
  @override
  String localDeviceId() => id;
  @override
  List<ServerAccount> serverAccounts() => accounts.values.toList();
  @override
  String get thisDeviceName => name;
}

void main() {
  late Directory root;
  late FakeServer home, work;
  late _Device laptop, desk;
  late List<_Device> all;

  _Device device(String name, int n) {
    final d = _Device(name, _id(n), '${root.path}/$name', [home, work]);
    all.add(d);
    return d;
  }

  Future<void> add(_Device old, _Device fresh, FakeServer s) async {
    final p = await old.run(() => old.state.open(old.accounts[s.org]!));
    final found = old.run(p.wait);
    final d = await fresh.run(
        () => fresh.state.meet(s.origin, DeviceCode9.parse(p.code.shown)!));
    final asked = fresh.run(() => fresh.state.askToBeAdded(d));
    await old.run(() async => old.state.accept(p, (await found)!));
    expect(await asked, isTrue);
    await fresh.run(() => fresh.state.finish(d));
  }

  /// Every device looks for messages until nothing more moves.
  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      for (final d in all) {
        await d.run(d.state.tick);
      }
      await pumpEventQueue(times: 50);
    }
  }

  setUp(() async {
    OwnDevicesState.crossServer = true;
    SecretStore.debugBackend = DeviceSecrets();
    root = Directory.systemTemp.createTempSync('onote_own_');
    all = [];
    home = FakeServer('0198f3c2-7b1e-7cc3-9f10-3d2a8c41e901', 'Home');
    work = FakeServer('0198f3c2-7b1e-7cc3-9f10-3d2a8c41e902', 'Work',
        host: 'work.example');
    laptop = device('Ideapad', 1);
    desk = device('Study desktop', 2);
    await laptop.join(home);
    await laptop.join(work);
    await add(laptop, desk, home);
    await settle();
  });
  tearDown(() {
    for (final d in all) {
      d.state.dispose();
    }
    SecretStore.debugBackend = null;
    root.deleteSync(recursive: true);
  });

  test('the new device is on one server, and offered the other', () {
    expect(home.people[desk.id], 'Eric');
    expect(work.people.containsKey(desk.id), isFalse);
    expect(desk.state.offers().map((o) => (o.name, o.on.single)),
        [('Work', 'Ideapad')]);
    expect(laptop.state.offers(), isEmpty);
  });

  test('Join, then Allow', () async {
    await desk.run(() => desk.state.want(work.org));
    await settle();
    expect(work.people.containsKey(desk.id), isFalse); // nobody said yes yet
    final ask = laptop.state.asks().single;
    expect((ask.device, ask.account.orgName), ('Study desktop', 'Work'));
    expect(await laptop.run(() => laptop.state.answer(ask.id, true)), isNull);
    await settle();
    expect(work.people[desk.id], 'Eric');
    expect(desk.accounts[work.org]!.state, JoinState.approved);
    expect(desk.notebooks, 1);
    expect(desk.state.otherServers(), isEmpty);
    expect(desk.state.notes().single.kind, 'joined');
    // The server between them learnt nothing about the other one.
    for (final b in home.seen) {
      expect(b.contains('Work') || b.contains(work.org) || b.contains('work.example'),
          isFalse);
    }
  });

  test('signed out of one server, it stays on the other', () async {
    await add(laptop, desk, work);
    await settle();
    await laptop.run(laptop.state.refresh);
    DeviceEntry there() => laptop.state
        .entries()
        .firstWhere((e) => e.device == desk.id);
    final on = laptop.state.canSignOutOf(there());
    expect({for (final a in on) a.org}, {home.org, work.org});
    final a = on.firstWhere((a) => a.org == work.org);
    expect(await laptop.run(() => laptop.state.signOutOf(there(), a)), isTrue);
    expect(work.people.containsKey(desk.id), isFalse);
    expect(home.people.containsKey(desk.id), isTrue);
    expect(there().servers.keys, [home.org]);
    // On one server only, Remove device is what does it.
    expect(laptop.state.canSignOutOf(there()), isEmpty);
  });

  test('Not now, and it can be asked again', () async {
    await desk.run(() => desk.state.want(work.org));
    await settle();
    await laptop.run(
        () => laptop.state.answer(laptop.state.asks().single.id, false));
    await settle();
    expect(desk.state.otherServers().single.state, WantState.refused);
    expect(work.grants, isEmpty);
    await desk.run(() => desk.state.want(work.org));
    await settle();
    expect(laptop.state.asks(), hasLength(1));
  });

  test('Add to “Work”, pressed on the laptop, asks nobody again', () async {
    laptop.run(() => laptop.state.offer(
        laptop.state.list.all.single, laptop.accounts[work.org]!));
    await settle();
    expect(work.people[desk.id], 'Eric');
    expect(laptop.state.asks(), isEmpty);
    // The offer was for once.
    expect(laptop.state.list.offers, isEmpty);
  });

  test('a hidden server is not named, and not given when asked for', () async {
    laptop.run(() => laptop.state.setHidden(work.org, true));
    await settle();
    expect(desk.state.otherServers(), isEmpty);
    desk.state.list.all.single.servers[work.org] = 'Work'; // it guessed
    await desk.run(() => desk.state.want(work.org));
    await settle();
    expect(laptop.state.asks(), isEmpty);
    expect(desk.state.wantState(work.org), WantState.notThere);
  });

  test('a server cannot make, change, repeat or turn round a message', () async {
    await desk.run(() => desk.state.want(work.org));
    await desk.run(desk.state.tick);
    final real = home.mail.lastWhere((m) => m.to == laptop.id);
    await settle();
    final id = laptop.state.asks().single.id;
    await laptop.run(() => laptop.state.answer(id, false));
    await settle();
    // Repeated: nothing is asked again.
    home.mail.add((id: 9001, from: desk.id, to: laptop.id, body: real.body));
    // Changed, and from a device it invented.
    final bad = real.body.replaceRange(400, 401, real.body[400] == 'A' ? 'B' : 'A');
    home.mail.add((id: 9002, from: desk.id, to: laptop.id, body: bad));
    home.mail.add((id: 9003, from: _id(9), to: laptop.id, body: real.body));
    // Sent back to who wrote it.
    home.mail.add((id: 9004, from: laptop.id, to: desk.id, body: real.body));
    await settle();
    expect(laptop.state.asks(), isEmpty);
    expect(desk.state.asks(), isEmpty);
    expect(home.mail, isEmpty);
    expect(work.grants, isEmpty);
  });

  test('an answer nobody asked for joins nothing', () async {
    // The other device is the attacker here: it says yes to a thing never
    // asked, and to another server than was asked for.
    final evil = FakeServer('0198f3c2-7b1e-7cc3-9f10-3d2a8c41e9ff', 'Evil',
        host: 'evil.example');
    all.last.servers.add(evil);
    await desk.run(() => desk.state.want(work.org));
    final ask = desk.state.list.wants[work.org]!['id'] as String;
    for (final (org, a) in [(evil.org, ask), (work.org, _id(77)), (work.org, ask)]) {
      laptop.state.list.outbox.add({
        'to': laptop.state.list.all.single.id, 'type': 'answer', 'id': '$org$a', 'at': DateTime.now().millisecondsSinceEpoch,
        'data': {'org': org, 'ask': a, 'state': 'yes', 'address': evil.origin, 'orgKey': evil.orgKey},
      });
    }
    await settle();
    expect(evil.people, isEmpty);
    expect(desk.accounts.keys, [home.org]);
  });

  test('a third device is made known to the others, and removed from all',
      () async {
    final old = device('Old laptop', 3);
    await add(desk, old, home);
    await settle();
    final note = laptop.state.notes().single;
    expect((note.kind, note.name), ('added', 'Old laptop'));
    // The one just added is told quietly, and offered the laptop's server.
    expect(old.state.notes(), isEmpty);
    expect(old.state.offers().single.name, 'Work');
    final row = laptop.state.entries().singleWhere((e) => e.name == 'Old laptop');
    expect(row.addedBy, 'Study desktop');
    expect(laptop.state.addedByIt(laptop.state.entries().singleWhere((e) => e.name == 'Study desktop')).single.name, 'Old laptop');

    // Removed on the laptop: signed out, and the desktop forgets it too.
    final done = await laptop.run(() => laptop.state.remove(row));
    expect(done, {home.org: SignedOut.yes});
    expect(home.people.containsKey(old.id), isFalse);
    await settle();
    expect(desk.state.entries().map((e) => e.name), ['Study desktop', 'Ideapad']);
    // Nothing it says is heard any more.
    await old.run(() => old.state.want(work.org));
    await settle();
    expect(laptop.state.asks(), isEmpty);
  });

  test('signed out elsewhere, and a server kept that quiet: not let in',
      () async {
    await laptop.run(() async {
      final d = laptop.state.list.all.single;
      d.servers[work.org] = 'Work';
      laptop.state.list.save();
    });
    // It is on Work by the laptop's own list, and Work says it is not.
    final third = FakeServer('0198f3c2-7b1e-7cc3-9f10-3d2a8c41e903', 'Club',
        host: 'club.example');
    laptop.servers.add(third);
    desk.servers.add(third);
    await laptop.join(third);
    await settle();
    await desk.run(() => desk.state.want(third.org));
    await settle();
    final ask = laptop.state.asks().single;
    await laptop.run(() => laptop.state.answer(ask.id, true));
    await settle();
    expect(third.grants, isEmpty);
    expect(desk.state.wantState(third.org), WantState.signedOut);
  });

  test('removed while a server is away: signed out when it is back', () async {
    final d = laptop.state.entries().last;
    home.away = true;
    expect(await laptop.run(() => laptop.state.remove(d)),
        {home.org: SignedOut.away});
    expect(home.people.containsKey(desk.id), isTrue);
    home.away = false;
    await laptop.run(laptop.state.tick);
    expect(home.people.containsKey(desk.id), isFalse);
    expect(laptop.state.list.signOuts, isEmpty);
  });

  test('a device already on the server can still be made known', () async {
    final other = device('Third', 4);
    await other.join(home); // the older way: no keys swapped
    await settle();
    expect(laptop.state.list.all, hasLength(1));
    await laptop.run(laptop.state.refresh);
    expect(laptop.state.entries().last.own, isNull);
    await add(laptop, other, home);
    expect(home.grants, isEmpty);
    await settle();
    expect(other.state.offers().single.name, 'Work');
  });

  test('Allow waits while a server that has to be asked is away', () async {
    await desk.run(() => desk.state.want(work.org));
    await settle();
    final ask = laptop.state.asks().single.id;
    home.away = true;
    expect(await laptop.run(() => laptop.state.answer(ask, true)), 'unasked');
    expect(work.grants, isEmpty);
    expect(laptop.state.asks().single.unasked, ['Home']);
    home.away = false;
    expect(await laptop.run(() => laptop.state.answer(ask, true)), isNull);
    expect(laptop.state.asks(), isEmpty);
    await settle();
    expect(work.people[desk.id], 'Eric');
  });

  test('word of a removal that comes late does not undo adding it again',
      () async {
    final d = laptop.state.list.all.single;
    laptop.state.list.remove(d.id, at: d.addedAt! - 1000);
    expect(laptop.state.list.all, [d]);
    laptop.state.list.remove(d.id, at: d.addedAt! + 1000);
    expect(laptop.state.list.all, isEmpty);
  });

  test('a server the other device is not on hears nothing about it', () async {
    work.seen.clear();
    await desk.run(() => desk.state.want(work.org));
    await settle();
    expect(work.asked.where((a) => a.contains('/me/mail')), isEmpty);
    expect(work.seen, isEmpty);
  });

  test('a hidden server is not offered to a device', () {
    final d = laptop.state.list.all.single;
    expect(laptop.state.canOffer(d).single.org, work.org);
    laptop.run(() => laptop.state.setHidden(work.org, true));
    expect(laptop.state.canOffer(d), isEmpty);
  });

  test('a cancelled question leaves no card, and one is not kept for ever',
      () async {
    await desk.run(() => desk.state.want(work.org));
    await settle();
    expect(laptop.state.asks(), hasLength(1));
    desk.run(() => desk.state.cancelWant(work.org));
    await settle();
    expect(laptop.state.asks(), isEmpty);
    // Cancelled before it was sent, it is never sent.
    home.seen.clear();
    await desk.run(() async {
      final asked = desk.state.want(work.org);
      desk.state.list.outbox.clear();
      await asked;
    });
    await settle();
    laptop.state.list.asks.values.single['at'] =
        DateTime.now().subtract(const Duration(days: 15)).millisecondsSinceEpoch;
    await laptop.run(laptop.state.tick);
    expect(laptop.state.asks(), isEmpty);
  });

  test('one device cannot change the keys another is known by', () async {
    final old = device('Old laptop', 3);
    await add(desk, old, home);
    await settle();
    final known = laptop.state.list.byDevice(old.id)!.card;
    laptop.state.list.notes.clear();
    desk.state.list.outbox.add({
      'to': desk.state.list.all.firstWhere((d) => d.card.device == laptop.id).id,
      'type': 'added', 'id': 'changed', 'at': DateTime.now().millisecondsSinceEpoch,
      'data': {'card': {...known.toJson(), 'link': 'A' * 43, 'box': 'B' * 43}, 'servers': {home.org: 'Home'}},
    });
    await settle();
    expect(laptop.state.list.byDevice(old.id)!.card.link, known.link);
    expect(laptop.state.notes(), isEmpty);
  });

  test('a server that only names the right key is not joined', () async {
    final real = work.orgKey;
    final fake = FakeServer(work.org, 'Work', host: 'work-login.example')
      ..claims = real;
    desk.servers.add(fake);
    await expectLater(
        desk.run(() => desk.joinLetIn(
            address: fake.origin, org: work.org, orgKey: real)),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'wrong_server')));
    expect(fake.people, isEmpty);
    expect(desk.accounts.keys, [home.org]);
  });

  test('releases: nothing about other servers is said', () async {
    OwnDevicesState.crossServer = false;
    home.seen.clear();
    final n = device('New', 5);
    await add(laptop, n, home);
    await settle();
    expect(home.mail, isEmpty);
    expect(n.state.otherServers(), isEmpty);
    expect(laptop.state.entries().map((e) => e.name), contains('New'));
  });

  test('a list that cannot be read is left alone', () {
    final f = File('${root.path}/x/servers/devices.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{ half');
    final l = OwnDevices('${root.path}/x');
    expect(l.damaged, isTrue);
    l.save();
    expect(f.readAsStringSync(), '{ half');
  });
}
