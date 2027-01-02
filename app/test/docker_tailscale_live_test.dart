// The whole Tailscale way in, with the real Tailscale program in a real Docker
// container and a stand-in for Tailscale's service (see the note in
// docs/server/24-docker-from-the-app.md). Skipped unless told where it is.
@TestOn('linux')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/docker_setup.dart';
import 'package:openote/sync/docker_tailscale.dart';

void main() {
  final standIn = Platform.environment['ONOTE_TAILSCALE_STANDIN'];

  Future<String> ctl(String path) async =>
      (await Process.run('curl', ['-s', '--noproxy', '*', '$standIn/$path']))
          .stdout as String;
  Future<ProcessResult> visit(String host, String path,
          [List<String> more = const []]) =>
      Process.run('curl', [
        '-s', '-m', '40', '--noproxy', '*',
        '--cacert', Platform.environment['ONOTE_TAILSCALE_ROOT']!,
        '--resolve', '$host:9443:127.0.0.1',
        ...more, 'https://$host:9443$path',
      ]);

  test('signed in, made public, restarted, and only the server to be reached',
      () async {
    final dir = await Directory.systemTemp.createTemp('openote-ts-live-');
    addTearDown(() => dir.delete(recursive: true));
    final ip = Platform.environment['ONOTE_TAILSCALE_IP'] ?? '172.17.0.1';
    final way = TailscaleFunnel(
        device: 'openote-tslive',
        page: 'http://$ip:9100',
        controlServer: 'http://$ip:9100',
        image: 'mirror.gcr.io/$dockerTailscaleImage',
        extraRun: [
          '-v', '${Platform.environment['ONOTE_TAILSCALE_CA']}:/ca.pem:ro',
          '-e', 'SSL_CERT_FILE=/ca.pem',
          '-e', 'TS_DEBUG_ACME_DIRECTORY_URL=https://$ip:14000/dir',
        ]);
    var permission = 'not asked';
    late DockerSetup s;
    s = DockerSetup(
        runner: const _Mirror(),
        module: await File('assets/server/openote-server-node.mjs').readAsBytes(),
        directory: dir,
        name: 'openote-tslive',
        wayIn: way,
        known: (h) async => (jsonDecode(await ctl('dns-query?name=$h'))['Answer'] as List).isNotEmpty,
        discover: (o) async {
          final r = await visit(Uri.parse(o).host, '/.well-known/openote');
          try { return jsonDecode(r.stdout as String) as Map; } on Object { return null; }
        });
    Future<void> clean() async {
      for (final c in ['server', 'tunnel']) {
        await Process.run('docker', ['rm', '-f', 'openote-tslive-$c']);
      }
      for (final v in ['data', 'tailscale']) {
        await Process.run('docker', ['volume', 'rm', 'openote-tslive-$v']);
      }
      await Process.run('docker', ['network', 'rm', 'openote-tslive-net']);
    }
    await clean();
    if (Platform.environment['ONOTE_KEEP'] == null) addTearDown(clean);

    Future<TailscaleStatus> until(bool Function(TailscaleStatus) ok) async {
      for (var i = 0; i < 60; i++) {
        final now = await way.status(s);
        if (ok(now)) return now;
        await Future<void>.delayed(const Duration(milliseconds: 500)); // sleep-ok: a real program
      }
      final t = await way.status(s);
      fail('Tailscale stopped at ${t.state} ${t.link} ${t.host} ${t.ends}');
    }

    await s.run(until: DockerStep.download);
    await way.start(s);
    final ask = await until((t) => t.link != null);
    expect(ask.state, TailscaleState.signIn);
    await ctl('signin?url=${Uri.encodeQueryComponent(ask.link!)}');
    final inn = await until((t) => t.state == TailscaleState.ready);
    expect(inn.host, 'openote-tslive.stand-in.ts.net');
    expect(inn.mayOpen, isFalse);
    expect((await visit(inn.host!, '/')).exitCode, isNot(0), reason: 'nothing is public yet');
    permission = await way.permissionPage(s) ?? 'none';
    expect(permission, 'none', reason: 'a page somewhere else is never opened');
    await ctl('funnel');
    await until((t) => t.mayOpen);

    await s.run();
    expect(s.waitingForSetup, isTrue);
    expect(s.origin, 'https://openote-tslive.stand-in.ts.net');

    // Another device in the same network gets the same one door.
    expect(
        await Future.wait([
          for (final port in const [22, 80, 2375, 5000, 5252, 8080, 8443, 10000])
            ctl('neighbour?host=${inn.host}&port=$port')
        ]),
        everyElement('closed'));
    expect(await ctl('neighbour?host=${inn.host}&port=443'), startsWith('open'));

    // Restarting Docker brings it back by itself, still signed in.
    await Process.run('docker', ['restart', '-t', '2', s.tunnelName]);
    await until((t) => t.state == TailscaleState.ready);
    Map? back;
    for (var i = 0; i < 20 && back == null; i++) {
      final r = await visit(inn.host!, "/.well-known/openote"); try { back = jsonDecode(r.stdout as String) as Map; } on Object { await Future<void>.delayed(const Duration(seconds: 1)); // sleep-ok: a real program
      }
    }
    expect(back?['state'], 'setup');

    // Signed out by Tailscale after its time: asked to sign in again, and
    // the same address is there.
    await ctl('expire?in=-1m');
    final again = await until((t) => t.state == TailscaleState.signIn && t.link != null);
    await ctl('signin?url=${Uri.encodeQueryComponent(again.link!)}');
    final same = await until((t) => t.state == TailscaleState.ready);
    expect(same.host, inn.host);

    // What a visitor says about where they come from never reaches the
    // server: a listener in its place hears only what Tailscale wrote.
    await Process.run('docker', ['rm', '-f', s.serverName]);
    await Process.run('docker', [
      'run', '-d', '--name', s.serverName, '--network', s.networkName,
      '--entrypoint', 'sh', 'mirror.gcr.io/$dockerTailscaleImage', '-c',
      r"while true; do printf 'HTTP/1.0 200 OK\r\n\r\n' | nc -l -p 8080; done",
    ]);
    await visit(inn.host!, '/heard', [
      '-H', 'X-Forwarded-For: 198.51.100.66',
      '-H', 'X-Forwarded-For: 198.51.100.67',
      '-H', 'Tailscale-User-Login: admin@example.org',
    ]);
    final heard =
        (await Process.run('docker', ['logs', s.serverName])).stdout as String;
    expect(heard, contains('GET /heard'));
    expect(heard, contains('X-Forwarded-For: 203.0.113.7'));
    expect(heard, isNot(contains('198.51.100')));
    expect(heard, isNot(contains('admin@example.org')));

    await way.leave(s);
    expect(await s.labelOf(s.tunnelName), isNull);
  }, skip: standIn == null ? 'needs the stand-in' : false, timeout: const Timeout(Duration(minutes: 5)));
}

/// Docker Hub's images by way of a mirror.
class _Mirror extends SystemRunner {
  const _Mirror();
  static String _m(String a) => a == dockerNodeImage ? 'mirror.gcr.io/library/$a' : a;
  @override
  Future<RunResult> run(String exe, List<String> args,
          {Map<String, String> env = const {}, Duration timeout = const Duration(minutes: 5)}) =>
      super.run(exe, args.map(_m).toList(), env: env, timeout: timeout);
}
