// Setting up on Docker from the app (docs/server/18, 24): every step against a
// fake Docker command and a fake Cloudflare API on this machine. No real
// Docker, no real account, no real key. Files go only to a temporary folder.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/cloudflare_setup.dart';
import 'package:openote/sync/docker_setup.dart';

const _acct = '0123456789abcdef0123456789abcdef';
const _zone = 'zone0123456789';

/// A fake `docker`: remembers containers and networks, and what each was
/// started with.
class _FakeDocker implements CommandRunner {
  final calls = <List<String>>[];
  final envs = <Map<String, String>>[];
  final containers = <String, Map<String, String>>{};
  final networks = <String>{};
  final launched = <String>[];
  bool engineOn = true;
  bool installed = true;
  bool failPull = false;

  /// Containers that exist but were made by something else.
  void foreign(String name) => containers[name] = {'org.openote.setup': ''};

  @override
  Future<void> launch(String exe, List<String> args) async {
    launched.add(exe);
    engineOn = true;
  }

  @override
  Future<RunResult> run(String exe, List<String> args,
      {Map<String, String> env = const {},
      Duration timeout = const Duration(minutes: 5)}) async {
    if (!installed) return (exit: 127, out: '', err: 'not found');
    calls.add(args);
    envs.add(env);
    RunResult ok([String out = '']) => (exit: 0, out: out, err: '');
    RunResult no(String err) => (exit: 1, out: '', err: err);
    switch (args.first) {
      case 'version':
        return engineOn ? ok('27.0.1\n') : no('cannot connect');
      case 'pull':
        return failPull ? no('pull access denied') : ok();
      case 'network':
        if (args[1] == 'inspect') {
          return networks.contains(args[2]) ? ok() : no('no such network');
        }
        networks.add(args[2]);
        return ok();
      case 'inspect':
        final c = containers[args.last];
        return c == null
            ? no('no such object')
            : ok('${c['org.openote.setup']}\n');
      case 'rm':
        containers.remove(args.last);
        return ok();
      case 'run':
        // A one-off command (handing over the data folder), not a container.
        if (!args.contains('--name')) return ok();
        final name = args[args.indexOf('--name') + 1];
        final label = args[args.indexOf('--label') + 1].split('=').last;
        containers[name] = {'org.openote.setup': label};
        return ok('abc123\n');
      case 'logs':
        return ok('listening\n');
    }
    return ok();
  }
}

/// A fake of the parts of Cloudflare's API a tunnel uses.
class _FakeCloudflare {
  late HttpServer server;
  final calls = <String>[];
  final tunnels = <String, String>{}; // name -> id
  final dns = <String, String>{}; // host -> content
  final routes = <String, String>{}; // tunnel id -> body
  String? clashingHost;
  bool noTunnelRights = false;

  String get base => 'http://127.0.0.1:${server.port}/client/v4';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> stop() => server.close(force: true);

  void _reply(HttpRequest r, Object? result, {int status = 200}) {
    r.response.statusCode = status;
    r.response.headers.contentType = ContentType.json;
    r.response.write(jsonEncode({
      'success': status < 300,
      'errors': [],
      'messages': [],
      'result': result
    }));
    r.response.close();
  }

  Future<void> _handle(HttpRequest r) async {
    final path = r.uri.path.replaceFirst('/client/v4', '');
    calls.add('${r.method} $path');
    final body = utf8.decode(
        (await r.fold<BytesBuilder>(BytesBuilder(), (b, c) => b..add(c)))
            .takeBytes());
    if (r.method == 'GET' && path == '/zones') {
      return _reply(r, [
        {'id': _zone, 'name': 'example.org', 'status': 'active'}
      ]);
    }
    if (path == '/accounts/$_acct/cfd_tunnel') {
      if (noTunnelRights) return _reply(r, null, status: 403);
      if (r.method == 'GET') {
        final n = r.uri.queryParameters['name'];
        return _reply(r, [
          if (tunnels[n] != null) {'id': tunnels[n], 'name': n}
        ]);
      }
      final n = (jsonDecode(body) as Map)['name'] as String;
      tunnels[n] = 'tun-${tunnels.length + 1}';
      return _reply(r, {'id': tunnels[n], 'name': n});
    }
    final t =
        RegExp('^/accounts/$_acct/cfd_tunnel/([^/]+)/(token|configurations)\$')
            .firstMatch(path);
    if (t != null) {
      if (t[2] == 'token') return _reply(r, 'token-for-${t[1]}');
      routes[t[1]!] = body;
      return _reply(r, {});
    }
    if (path == '/zones/$_zone/dns_records') {
      if (r.method == 'GET') {
        final h = r.uri.queryParameters['name'] ?? '';
        final have = dns[h] ?? (h == clashingHost ? 'somewhere-else' : null);
        return _reply(r, [
          if (have != null) {'name': h, 'content': have}
        ]);
      }
      final j = jsonDecode(body) as Map;
      dns[j['name'] as String] = j['content'] as String;
      return _reply(r, j);
    }
    _reply(r, null, status: 404);
  }
}

void main() {
  late Directory dir;
  late _FakeDocker docker;
  late _FakeCloudflare cf;
  var answers = <String, Map?>{};

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('openote-docker-test-');
    docker = _FakeDocker();
    cf = _FakeCloudflare();
    await cf.start();
    answers = {};
  });
  tearDown(() async {
    await cf.stop();
    await dir.delete(recursive: true);
  });

  DockerSetup make(
          {String name = 'openote',
          bool mustBeNew = false,
          bool tunnel = true,
          Future<bool> Function(String host)? known,
          Future<Map?> Function(String origin)? discover}) =>
      DockerSetup(
        runner: docker,
        module: Uint8List.fromList(utf8.encode('// the server')),
        directory: dir,
        name: name,
        mustBeNew: mustBeNew,
        api: tunnel ? CloudflareApi('k', base: cf.base) : null,
        account: _acct,
        zoneId: _zone,
        hostname: 'notes.example.org',
        random: Random(1),
        readyWait: const Duration(milliseconds: 200),
        readyEvery: const Duration(milliseconds: 20),
        knownWait: const Duration(milliseconds: 200),
        known: known ?? (_) async => true,
        discover: discover ?? (o) async => answers[o],
        os: 'windows',
      );

  test('Docker is seen as missing, off or ready, and Docker Desktop is opened',
      () async {
    docker.installed = false;
    expect(await make().detect(), DockerState.missing);
    docker.installed = true;
    docker.engineOn = false;
    final s = make();
    expect(await s.detect(), DockerState.off);
    expect(await s.start(), isTrue);
    expect(docker.launched.single, endsWith('Docker Desktop.exe'));
    expect(await s.detect(), DockerState.ready);
  });

  test('a whole setup: program written, containers hardened, address made',
      () async {
    answers['https://notes.example.org'] = {
      'state': 'setup',
      'server': '1.1.1'
    };
    final s = make();
    final seen = <DockerStep>[];
    await s.run(onStep: seen.add);
    expect(seen, DockerStep.values);
    expect(s.origin, 'https://notes.example.org');
    expect(s.waitingForSetup, isTrue);
    expect(s.setupCode, isNotNull);

    // The program is on disk for the container to read.
    final file = File('${dir.path}/openote/openote-server.mjs');
    expect(await file.readAsString(), '// the server');

    final run = docker.calls
        .firstWhere((c) => c.first == 'run' && c.contains('openote-server'));
    for (final flag in [
      '--read-only',
      '--cap-drop',
      'ALL',
      'no-new-privileges:true',
      '--user',
      'node'
    ]) {
      expect(run, contains(flag));
    }
    // Nothing is published to the network, and the setup code is never in
    // a command line.
    expect(run, isNot(contains('-p')));
    expect(run, isNot(contains('--publish')));
    expect(run.join(' '), isNot(contains(s.setupCode!)));
    expect(run, contains('OPENOTE_ADDRESS=https://notes.example.org'));
    expect(run, contains('OPENOTE_TRUST_PROXY=true'));
    expect(run, contains(dockerNodeImage));
    final envIndex = docker.calls.indexOf(run);
    expect(docker.envs[envIndex]['OPENOTE_SETUP_TOKEN'], s.setupCode);

    // The tunnel: made, routed to the server's own name inside Docker, and
    // its address made; its token went by environment.
    expect(cf.tunnels['openote-tunnel'], isNotNull);
    expect(cf.routes.values.single, contains('http://openote-server:8080'));
    expect(cf.dns['notes.example.org'],
        '${cf.tunnels['openote-tunnel']}.cfargotunnel.com');
    final tun = docker.calls
        .firstWhere((c) => c.first == 'run' && c.contains('openote-tunnel'));
    expect(tun.join(' '), isNot(contains('token-for')));
    expect(docker.envs[docker.calls.indexOf(tun)]['TUNNEL_TOKEN'],
        startsWith('token-for-'));
  });

  test(
      'Docker not installed or not running stops at the first step, nothing made',
      () async {
    docker.installed = false;
    await expectLater(
        make().run(),
        throwsA(
            isA<DockerProblem>().having((e) => e.code, 'code', 'no_docker')));
    docker.installed = true;
    docker.engineOn = false;
    await expectLater(
        make().run(),
        throwsA(
            isA<DockerProblem>().having((e) => e.code, 'code', 'docker_off')));
    expect(docker.containers, isEmpty);
    expect(cf.calls, isEmpty);
  });

  test('a failed download is said, and trying again carries on from there',
      () async {
    docker.failPull = true;
    final s = make();
    await expectLater(s.run(),
        throwsA(isA<DockerProblem>().having((e) => e.code, 'code', 'pull')));
    expect(s.done, {DockerStep.docker});
    docker.failPull = false;
    answers['https://notes.example.org'] = {'state': 'setup'};
    await s.run();
    expect(s.done.length, DockerStep.values.length);
  });

  test('a container or an address that is not ours is never touched', () async {
    docker.foreign('openote-server');
    await expectLater(make().run(),
        throwsA(isA<DockerProblem>().having((e) => e.code, 'code', 'taken')));
    expect(docker.containers['openote-server'], {'org.openote.setup': ''});
    expect(docker.calls.where((c) => c.first == 'rm'), isEmpty);

    docker.containers.clear();
    cf.clashingHost = 'notes.example.org';
    await expectLater(make().run(),
        throwsA(isA<DockerProblem>().having((e) => e.code, 'code', 'taken')));
    expect(cf.dns, isEmpty);
  });

  test('a new server is never made over an older one of the same name',
      () async {
    answers['https://notes.example.org'] = {'state': 'setup'};
    await make().run();
    await expectLater(make(mustBeNew: true).run(),
        throwsA(isA<DockerProblem>().having((e) => e.code, 'code', 'taken')));
  });

  test(
      'setting up again keeps the data: same volume, same tunnel, same address',
      () async {
    answers['https://notes.example.org'] = {'state': 'setup'};
    await make().run();
    final tunnel = cf.tunnels['openote-tunnel'];
    answers['https://notes.example.org'] = {'state': 'ready'};
    final again = make();
    await again.run();
    expect(again.waitingForSetup, isFalse);
    expect(cf.tunnels.length, 1);
    expect(cf.tunnels['openote-tunnel'], tunnel);
    final runs = docker.calls
        .where((c) => c.first == 'run' && c.contains('openote-server'));
    expect(runs.length, 2);
    for (final r in runs) {
      expect(r, contains('openote-data:/data'));
    }
    // No volume is ever removed.
    expect(docker.calls.where((c) => c.first == 'volume'), isEmpty);
  });

  test('a server that never answers says so, with what it logged', () async {
    final s = make();
    await expectLater(
        s.run(),
        throwsA(isA<DockerProblem>()
            .having((e) => e.code, 'code', 'not_ready')
            .having((e) => e.detail, 'detail', contains('listening'))));
    expect(s.done.contains(DockerStep.tunnel), isTrue);
  });

  test(
      'a token that cannot make tunnels is said when it is pasted, changing nothing',
      () async {
    final api = CloudflareApi('k', base: cf.base);
    await api.checkTunnelRights(_acct, _zone);
    expect(cf.tunnels, isEmpty);
    cf.noTunnelRights = true;
    await expectLater(
        api.checkTunnelRights(_acct, _zone),
        throwsA(isA<CloudflareProblem>()
            .having((e) => e.code, 'code', 'no_rights')));
    expect(cf.dns, isEmpty);
  });

  test('this device does not look the new address up before it exists',
      () async {
    var asked = 0;
    final order = <String>[];
    await make(known: (h) async {
      order.add('known $h');
      return ++asked == 3;
    }, discover: (o) async {
      order.add('discover');
      return {'state': 'setup'};
    }).run();
    expect(order, [
      for (var i = 0; i < 3; i++) 'known notes.example.org',
      'discover',
    ]);
  });

  test('a device that cannot ask whether the address exists still finishes',
      () async {
    answers['https://notes.example.org'] = {'state': 'setup'};
    final s = make(known: (_) async => false);
    await s.run();
    expect(s.waitingForSetup, isTrue);
  });

  test('whether an address exists is asked of DNS, without the token',
      () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final auth = <String?>[];
    server.listen((r) {
      auth.add(r.headers.value('Authorization'));
      final there = r.uri.queryParameters['name'] == 'there.example.org';
      r.response.headers.contentType = ContentType('application', 'dns-json');
      r.response.write(jsonEncode({
        'Status': there ? 0 : 3,
        if (there)
          'Answer': [
            {'data': '192.0.2.1'}
          ],
      }));
      r.response.close();
    });
    final api = CloudflareApi('k',
        base: cf.base, dns: 'http://127.0.0.1:${server.port}/dns-query');
    expect(await api.addressKnown('there.example.org'), isTrue);
    expect(await api.addressKnown('missing.example.org'), isFalse);
    expect(auth, [null, null]);
  });

  test('the pinned Node image is the one the Dockerfile uses', () {
    final docker =
        File('../server/packages/host-node/Dockerfile').readAsStringSync();
    expect(docker, contains('FROM $dockerNodeImage AS build'));
  });

  test('names that cannot name containers are refused', () {
    expect(validDockerName('openote'), isTrue);
    expect(validDockerName('Open Note'), isFalse);
    expect(validDockerName('a' * 41), isFalse);
    expect(validAddressLabel('notes'), isTrue);
    expect(validAddressLabel('-no'), isFalse);
  });
}
