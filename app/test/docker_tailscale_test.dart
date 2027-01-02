// Reaching a Docker server through Tailscale: what Tailscale's program is told
// and what its answers turn into, against a fake Docker command. Nothing is
// run and no Tailscale account is used. The same with the real program is
// docker_tailscale_live_test.dart.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/platform_open.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/docker_setup.dart';
import 'package:openote/sync/docker_tailscale.dart';
import 'package:openote/sync/pending_server.dart';
import 'package:openote/ui/setup_server_dialog.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

const _host = 'openote.tail4f2a.ts.net';

class _Fake implements CommandRunner {
  final calls = <List<String>>[];
  final containers = <String, String>{};
  Map<String, Object?> says = {'BackendState': 'NoState'};
  String funnelSays = '';
  int funnelExit = 0;

  /// What the program says it offers; null for what it was asked to.
  Map<String, Object?>? offers;

  void signedIn({bool mayOpen = false, String host = '$_host.'}) => says = {
        'BackendState': 'Running',
        'CurrentTailnet': {'Name': 'alex@example.org'},
        'Self': {
          'DNSName': host,
          'KeyExpiry': '2027-07-01T00:00:00Z',
          'CapMap': mayOpen ? {'funnel': null, 'https': null} : {'x': null},
        }
      };

  List<List<String>> get cli => [
        for (final c in calls)
          if (c.first == 'exec') c.sublist(c.indexOf('tailscale') + 2)
      ];

  @override
  Future<void> launch(String exe, List<String> args) async {}

  @override
  Future<RunResult> run(String exe, List<String> args,
      {Map<String, String> env = const {},
      Duration timeout = const Duration(minutes: 5)}) async {
    calls.add(args);
    RunResult ok([String out = '']) => (exit: 0, out: out, err: '');
    switch (args.first) {
      case 'version':
        return ok('27.0.1');
      case 'inspect':
        final c = containers[args.last];
        return c == null ? (exit: 1, out: '', err: 'no') : ok(c);
      case 'rm':
        containers.remove(args.last);
      case 'run' when args.contains('--name'):
        containers[args[args.indexOf('--name') + 1]] =
            args[args.indexOf('--label') + 1].split('=').last;
      case 'exec':
        final c = args.sublist(args.indexOf('tailscale') + 2);
        if (c.first == 'status') return ok(jsonEncode(says));
        if (c.first == 'funnel' && c[1] == 'status') {
          return ok(jsonEncode(offers ??
              {
                'TCP': {
                  '443': {'HTTPS': true}
                },
                'Web': {
                  '$_host:443': {
                    'Handlers': {
                      '/': {'Proxy': 'http://t-server:8080'}
                    }
                  }
                },
                'AllowFunnel': {'$_host:443': true},
              }));
        }
        if (c.first == 'funnel') {
          return (exit: funnelExit, out: funnelSays, err: '');
        }
    }
    return ok();
  }
}

void main() {
  late Directory dir;
  late _Fake docker;
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('openote-tailscale-test-');
    docker = _Fake();
  });
  tearDown(() => dir.delete(recursive: true));

  (DockerSetup, TailscaleFunnel) make() {
    final way = TailscaleFunnel();
    return (
      DockerSetup(
          runner: docker,
          module: Uint8List(1),
          directory: dir,
          name: 't',
          wayIn: way,
          known: (_) async => true,
          discover: (_) async => {'state': 'setup'}),
      way
    );
  }

  test('its program is locked down and no key is ever handed to it', () async {
    final (s, way) = make();
    await way.start(s);
    final run = docker.calls.lastWhere((c) => c.contains('t-tunnel'));
    for (final flag in [
      '--read-only',
      'ALL',
      'no-new-privileges:true',
      '1000:1000',
      '--tun=userspace-networking',
      'TS_DISABLE_TAILDROP=true',
      '--no-logs-no-support',
      dockerTailscaleImage,
    ]) {
      expect(run, contains(flag));
    }
    for (final never in ['-p', '--publish', '--privileged', '--cap-add']) {
      expect(run, isNot(contains(never)));
    }
    expect(docker.calls.expand((c) => c).join(' ').toLowerCase(),
        isNot(contains('authkey')));
    expect(dockerTailscaleImage, contains('@sha256:'));
  });

  test('signing in: the page is asked for, and only Tailscale\'s is opened',
      () async {
    final (s, way) = make();
    docker.says = {'BackendState': 'NeedsLogin', 'AuthURL': ''};
    expect((await way.status(s)).link, isNull);
    expect((await way.status(s)).state, TailscaleState.signIn);
    final ups = docker.cli.where((c) => c.first == 'up').toList();
    expect(ups, hasLength(1), reason: 'asked once, not at every look');
    expect(ups.single,
        containsAll(['--hostname=openote', '--ssh=false', '--force-reauth']));
    for (final (url, ok) in [
      ('https://login.tailscale.com/a/1b2c', true),
      ('http://login.tailscale.com/a/1b2c', false),
      ('https://login.tailscale.com.evil.example/a/1', false),
      ('https://login.tailscale.com@evil.example/a/1', false),
      ('https://x@login.tailscale.com/a/1', false),
      ('file:///etc/passwd', false),
    ]) {
      docker.says = {'BackendState': 'NeedsLogin', 'AuthURL': url};
      expect((await way.status(s)).link, ok ? url : isNull, reason: url);
    }
    docker.says = {'BackendState': 'NeedsMachineAuth'};
    expect((await way.status(s)).state, TailscaleState.approval);
  });

  test('the address is Tailscale\'s own, and anything odd is not an address',
      () async {
    final (s, way) = make();
    docker.signedIn();
    final now = await way.status(s);
    expect(now.host, _host);
    expect(now.network, 'alex@example.org');
    expect(now.mayOpen, isFalse);
    expect(now.ends, DateTime.utc(2027, 7));
    for (final odd in ['', 'openote.', 'evil.example.', 'a b.x.ts.net.']) {
      docker.signedIn(host: odd);
      expect(await way.address(s), isNull, reason: odd);
    }
    docker.says = {};
    expect((await way.status(s)).state, TailscaleState.starting);
  });

  test('a whole setup: public only at the end, and only the server', () async {
    final (s, way) = make();
    docker.signedIn(mayOpen: true);
    await way.start(s);
    await s.run();
    expect(s.origin, 'https://$_host');
    final order = docker.calls.map((c) => c.join(' ')).toList();
    final server = order.indexWhere((c) => c.contains('--name t-server'));
    final open = order.indexWhere((c) => c.contains('funnel --bg'));
    expect(server, greaterThan(-1));
    expect(open, greaterThan(server));
    expect(order[open], endsWith('--https=443 http://t-server:8080'));
    expect(order[server], contains('OPENOTE_ADDRESS=https://$_host'));
  });

  test('more offered than the server is closed again, and said', () async {
    final (s, way) = make();
    docker.signedIn(mayOpen: true);
    docker.offers = {
      'TCP': {
        '443': {'HTTPS': true},
        '22': {'TCPForward': 'host:22'}
      },
      'AllowFunnel': {'$_host:443': true}
    };
    await way.start(s);
    await expectLater(
        s.run(),
        throwsA(
            isA<DockerProblem>().having((e) => e.code, 'code', 'not_open')));
    expect(docker.cli.last, ['serve', 'reset']);
  });

  test('not signed in: no server is started', () async {
    final (s, way) = make();
    docker.says = {'BackendState': 'NeedsLogin', 'AuthURL': ''};
    await way.start(s);
    await expectLater(s.run(), throwsA(isA<DockerProblem>()));
    expect(docker.containers.keys, isNot(contains('t-server')));
  });

  test('a container that is not ours is never touched', () async {
    final (s, way) = make();
    docker.containers['t-tunnel'] = '';
    await expectLater(way.start(s),
        throwsA(isA<DockerProblem>().having((e) => e.code, 'code', 'taken')));
    await way.leave(s);
    expect(docker.containers, {'t-tunnel': ''});
    expect(docker.cli, isEmpty);
  });

  test('the page to allow it comes from Tailscale or not at all', () async {
    final (s, way) = make();
    docker.funnelExit = 143;
    docker.funnelSays = '\nFunnel is not enabled on your tailnet.\n'
        'To enable, visit:\n\n'
        '         https://login.tailscale.com/f/funnel?node=abc\n\n';
    expect(await way.permissionPage(s),
        'https://login.tailscale.com/f/funnel?node=abc');
    docker.funnelSays = 'visit https://evil.example/f/funnel';
    expect(await way.permissionPage(s), isNull);
  });

  test('an unfinished server remembers how it is reached', () async {
    final list = PendingServers(dir.path);
    await list.save(PendingServer(
        id: 'a',
        via: 'docker',
        through: 'tailscale',
        worker: 'openote-tailscale',
        serverName: 'n',
        adminName: 'm',
        personal: true,
        together: false));
    expect(list.load().single.through, 'tailscale');
    await list.remove('a');
  });

  testWidgets('on screen: nothing is public before Make public, and going '
      'back signs the device out', (tester) async {
    if (!haveSqlite) return markTestSkipped('no sqlite here');
    final opened = <String>[];
    PlatformOpen.debugHandOff = (t) async {
      opened.add(t);
      return true;
    };
    addTearDown(() => PlatformOpen.debugHandOff = null);
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, (_) async => dir.path);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, null));

    late AppState app;
    late Repository repo;
    await tester.runAsync(() async {
      repo = await Repository.openAt(
          await Directory('${dir.path}/notes').create());
      app = AppState(repo);
    });
    docker.says = {
      'BackendState': 'NeedsLogin',
      'AuthURL': 'https://login.tailscale.com/a/1b2c'
    };
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testApp(
        Scaffold(body: SetupServerDialog(app: app, debugRunner: docker))));
    Future<void> see(Finder f) async {
      for (var i = 0; i < 100 && f.evaluate().isEmpty; i++) {
        await tester.runAsync(() async {
          // sleep-ok: real files, looked at again until they are there
          await Future<void>.delayed(const Duration(milliseconds: 20));
        });
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(f, findsOneWidget);
    }

    final l = L.of(tester.element(find.byType(SetupServerDialog)));
    await see(find.text('Docker'));
    await tester.enterText(find.byType(TextField).at(0), 'Notes');
    await tester.enterText(find.byType(TextField).at(1), 'Alex');
    await tester.tap(find.text('Docker'));
    await tester.pump();
    await tester.tap(find.text('Tailscale'));
    await tester.pump();
    await tester.ensureVisible(find.text(l.commonNext));
    await tester.tap(find.text(l.commonNext));
    await see(find.text(l.tsSignIn));
    expect(opened, isEmpty);
    await tester.tap(find.text(l.tsSignIn));
    expect(opened, ['https://login.tailscale.com/a/1b2c']);

    docker.signedIn(mayOpen: true);
    await see(find.text('https://$_host'));
    expect(find.text(l.tsPublicBody), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(docker.cli.where((c) => c.first == 'funnel'), isEmpty);
    expect(docker.containers.keys, ['openote-tailscale-tunnel']);

    await tester.tap(find.text(l.commonBack));
    await see(find.text(l.serverRunsOn));
    await tester.pump();
    expect(docker.cli.last, ['logout']);
    expect(docker.containers, isEmpty);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
    repo.dispose();
  });
}
