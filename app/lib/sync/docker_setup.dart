/// **Setting up an Openote Server on Docker from the app**
/// (docs/server/18-docker-plan.md; docs/server/24-docker-from-the-app.md).
///
/// The server program built into the app is put in a folder and run in a plain
/// Node container made from Docker's own public image, so nothing has to be
/// published for this to work. The container is hardened as the compose file
/// is (non-root, read-only, no extra rights), keeps its data in a Docker
/// volume, and starts again when Docker does. For an address that works from
/// anywhere, one other program runs beside it, a [DockerWayIn]: Cloudflare's
/// tunnel here, or Tailscale's (docker_tailscale.dart). Nothing on the router
/// is touched. Never deletes anything: a container, volume, tunnel or
/// address that is not this setup's own is `taken` and left alone.
///
/// Every step can be run again: a run carries on from the first step not
/// done, and a server already running keeps its data and its sign-ins.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/services.dart' show rootBundle;

import '../core/bytes.dart';
import '../store/atomic_write.dart';
import 'cloudflare_setup.dart'
    show CloudflareApi, CloudflareProblem, validWorkerName;

/// The Node image the server runs in: the one the Dockerfile pins, by its
/// digest, so what runs is exactly what was tested. A test keeps the two
/// in step.
const dockerNodeImage =
    'node:22.23.5-alpine3.24@sha256:1314fb30ec37592d5845e5a160d522c0e680972aa534549940b8d73bde88481a';

/// The tunnel program's image. Cloudflare's own, pinned by version.
const dockerTunnelImage = 'cloudflare/cloudflared:2026.3.0';

/// A failure, as a code the screen turns into words.
class DockerProblem implements Exception {
  DockerProblem(this.code, [this.detail = '']);

  /// `no_docker` (not installed), `docker_off` (installed, not running),
  /// `pull` (an image would not download), `taken` (a container, tunnel or
  /// address of this name is not ours), `port`, `run` (a container would not
  /// start), `not_ready` (the server did not answer from outside in time),
  /// `files` (the server program could not be written).
  final String code;

  /// Docker's own words, for the log only.
  final String detail;

  @override
  // stays-english: a note for the log, not a message
  String toString() => 'DockerProblem($code)';
}

/// What a command printed and how it ended.
typedef RunResult = ({int exit, String out, String err});

/// Runs a program. Replaced in tests.
abstract class CommandRunner {
  /// [env] adds to the environment: how a secret reaches a container without
  /// being written in a command line other programs can list.
  Future<RunResult> run(String exe, List<String> args,
      {Map<String, String> env = const {},
      Duration timeout = const Duration(minutes: 5)});

  /// Starts a program and leaves it running (Docker Desktop's window).
  Future<void> launch(String exe, List<String> args);
}

class SystemRunner implements CommandRunner {
  const SystemRunner();

  @override
  Future<RunResult> run(String exe, List<String> args,
      {Map<String, String> env = const {},
      Duration timeout = const Duration(minutes: 5)}) async {
    try {
      final r = await Process.run(exe, args,
              environment: env,
              runInShell: false,
              stdoutEncoding: utf8,
              stderrEncoding: utf8)
          .timeout(timeout);
      return (exit: r.exitCode, out: '${r.stdout}', err: '${r.stderr}');
    } on ProcessException {
      // stays-english: a note for the log, not a message
      return (exit: 127, out: '', err: 'not found');
    } on TimeoutException {
      // stays-english: a note for the log, not a message
      return (exit: 124, out: '', err: 'timed out');
    }
  }

  @override
  Future<void> launch(String exe, List<String> args) async {
    await Process.start(exe, args, mode: ProcessStartMode.detached);
  }
}

enum DockerState { missing, off, ready }

/// The steps of a setup, in order.
enum DockerStep { docker, download, server, tunnel, ready }

/// Where Docker Desktop puts its command, which a program started before it
/// was installed does not have on its path yet.
const _windowsDocker =
    r'C:\Program Files\Docker\Docker\resources\bin\docker.exe';
const _windowsDesktop = r'C:\Program Files\Docker\Docker\Docker Desktop.exe';
const _macDocker = '/usr/local/bin/docker';
const _macDockerApp = '/Applications/Docker.app/Contents/Resources/bin/docker';

/// The server program built into the app for Docker, checked against its
/// recorded hash; null when this build does not carry it.
Future<({Uint8List module, String version})?> builtInDockerServer(
    {Future<ByteData> Function(String key)? load}) async {
  final get = load ?? rootBundle.load;
  try {
    final about = jsonDecode(utf8.decode(
        (await get('assets/server/openote-server-node.json'))
            .buffer
            .asUint8List())) as Map;
    final data = await get('assets/server/openote-server-node.mjs');
    final module =
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    if (crypto.sha256.convert(module).toString() != about['sha256']) {
      return null;
    }
    return (module: module, version: about['version'] as String? ?? '');
  } catch (_) {
    return null;
  }
}

/// Whether [name] can name this setup: lower-case letters, digits and
/// hyphens (it becomes part of the container, network and volume names).
bool validDockerName(String name) => validWorkerName(name) && name.length <= 40;

/// Whether [label] can be the first part of the server's web address.
bool validAddressLabel(String label) => validWorkerName(label);

/// How a server on Docker is reached from outside. The server's own port is
/// never opened on the device: the only way to it is the one container a way
/// in runs beside it, always named [DockerSetup.tunnelName], so a server has
/// one way in and never two. Another way to reach a server is another of
/// these.
abstract class DockerWayIn {
  /// The images it needs, downloaded with the server's.
  List<String> get images;

  /// The server's full address name, known before the server starts (it is
  /// told its own address). Null when there is none.
  Future<String?> address(DockerSetup setup);

  /// Lets people in from outside. The server is running by now.
  Future<void> open(DockerSetup setup);
}

class DockerSetup {
  DockerSetup({
    required this.runner,
    required this.module,
    required this.directory,
    this.version,
    this.name = 'openote',
    this.mustBeNew = false,
    this.api,
    this.account,
    this.zoneId,
    this.hostname,
    DockerWayIn? wayIn,
    Random? random,
    this.readyWait = const Duration(minutes: 3),
    this.readyEvery = const Duration(seconds: 3),
    this.knownWait = const Duration(seconds: 45),
    Future<Map?> Function(String origin)? discover,
    Future<bool> Function(String host)? known,
    String? dockerExe,
    String? os,
  })  : wayIn = wayIn ?? CloudflareTunnel(api, account, zoneId, hostname),
        _random = random ?? Random.secure(),
        _discover = discover ?? ((o) => api!.discover(o)),
        _known =
            known ?? ((h) async => api == null || await api.addressKnown(h)),
        _docker = dockerExe,
        _os = os ?? Platform.operatingSystem;

  final CommandRunner runner;

  /// The server program (the Node build).
  final Uint8List module;

  /// A folder of the app's own where the program is written for the
  /// container to read.
  final Directory directory;
  final String? version;

  /// Names the container, network, volume and tunnel (`<name>-server`...).
  String name;

  /// A new server was asked for: a container of this name is never updated
  /// in its place.
  bool mustBeNew;

  /// Cloudflare, for the web address. Null for a server reached another way.
  final CloudflareApi? api;
  final String? account;
  final String? zoneId;

  /// The server's full web address name (`notes.example.org`). Known from the
  /// start on Cloudflare; on Tailscale, once the person has signed in.
  String? hostname;

  /// How it is reached from outside: Cloudflare's tunnel unless told.
  final DockerWayIn wayIn;
  final Random _random;
  final Duration readyWait, readyEvery, knownWait;
  final Future<Map?> Function(String origin) _discover;
  final Future<bool> Function(String host) _known;
  final String _os;
  String? _docker;

  final done = <DockerStep>{};
  DockerStep? running;

  /// The server's address once known, and the setup code it was given.
  String? origin;
  String? setupCode;

  /// Whether the server answered as waiting to be set up. False on a re-run
  /// of one already set up: then it is joined with a code instead.
  bool waitingForSetup = false;

  /// Docker's words for the last failure, for the log only.
  String lastDetail = '';

  String get serverName => '$name-server';
  String get tunnelName => '$name-tunnel';
  String get networkName => '$name-net';
  String get volumeName => '$name-data';
  File get _file => File('${directory.path}${Platform.pathSeparator}$name'
      '${Platform.pathSeparator}openote-server.mjs');

  /// Runs one Docker command.
  Future<RunResult> docker(List<String> args,
      {Map<String, String> env = const {},
      Duration timeout = const Duration(minutes: 5)}) async {
    final r =
        await runner.run(_docker ?? 'docker', args, env: env, timeout: timeout);
    if (r.exit != 0) lastDetail = '${r.err}${r.out}'.trim();
    return r;
  }

  /// What Docker is doing on this device: not there, there but not running,
  /// or ready. Looks where Docker Desktop puts its command when the usual
  /// place has none.
  Future<DockerState> detect() async {
    final candidates = <String>[
      _docker ?? 'docker',
      if (_os == 'windows') _windowsDocker,
      if (_os == 'macos') ...[_macDocker, _macDockerApp],
    ];
    var found = false;
    for (final exe in candidates) {
      final r = await runner.run(
          exe, ['version', '--format', '{{.Server.Version}}'],
          timeout: const Duration(seconds: 20));
      if (r.exit == 127) continue;
      _docker = exe;
      found = true;
      if (r.exit == 0 && r.out.trim().isNotEmpty) return DockerState.ready;
      // The command is there; the engine is not answering.
      break;
    }
    return found ? DockerState.off : DockerState.missing;
  }

  /// Opens Docker Desktop. Returns false where this device has no app to
  /// open (Linux: the person starts the service).
  Future<bool> start() async {
    try {
      switch (_os) {
        case 'windows':
          await runner.launch(_windowsDesktop, const []);
          return true;
        case 'macos':
          // stays-english: the name of the program to open
          await runner.launch('open', ['-a', 'Docker']);
          return true;
      }
    } on Object {
      return false;
    }
    return false;
  }

  /// Run every step not done yet, telling [onStep] as each starts. With
  /// [until], only as far as that step.
  Future<void> run(
      {void Function(DockerStep step)? onStep, DockerStep? until}) async {
    for (final step in DockerStep.values) {
      if (until != null && step.index > until.index) break;
      if (done.contains(step)) continue;
      running = step;
      onStep?.call(step);
      switch (step) {
        case DockerStep.docker:
          switch (await detect()) {
            case DockerState.missing:
              throw DockerProblem('no_docker');
            case DockerState.off:
              throw DockerProblem('docker_off');
            case DockerState.ready:
              break;
          }
        case DockerStep.download:
          await _writeProgram();
          for (final image in [dockerNodeImage, ...wayIn.images]) {
            final r = await docker(['pull', image],
                timeout: const Duration(minutes: 15));
            if (r.exit != 0) throw DockerProblem('pull', lastDetail);
          }
        case DockerStep.server:
          await _server();
        case DockerStep.tunnel:
          await wayIn.open(this);
        case DockerStep.ready:
          // A name looked up before it exists is remembered as missing by
          // the person's own DNS, for up to half an hour, so this device
          // first asks for it once Cloudflare says it is there. Only a
          // wait: where that cannot be asked, setup carries on.
          final known = DateTime.now().add(knownWait);
          while (!await _known(hostname!) && DateTime.now().isBefore(known)) {
            await Future<void>.delayed(
                readyEvery); // sleep-ok: a new address takes a moment
          }
          final end = DateTime.now().add(readyWait);
          Map? about;
          while ((about = await _discover(origin!)) == null) {
            if (DateTime.now().isAfter(end)) {
              throw DockerProblem('not_ready', await _logs());
            }
            await Future<void>.delayed(
                readyEvery); // sleep-ok: a new address takes a moment
          }
          final state = about!['state'];
          if (state is! String) throw DockerProblem('not_ready');
          waitingForSetup = state == 'setup';
      }
      done.add(step);
    }
    running = null;
  }

  Future<void> _writeProgram() async {
    try {
      final f = _file;
      await f.parent.create(recursive: true);
      await atomicWriteBytes(f.path, module);
    } on Object catch (e) {
      throw DockerProblem('files', '$e');
    }
  }

  static const _labelKey = 'org.openote.setup';

  /// The label of a container, or null when there is no such container.
  Future<String?> labelOf(String container) async {
    final r = await docker([
      'inspect',
      '--format',
      '{{index .Config.Labels "$_labelKey"}}',
      container
    ]);
    if (r.exit != 0) return null;
    return r.out.trim();
  }

  /// The network this setup's own containers share with nothing else.
  Future<void> ensureNetwork() async {
    final n = await docker(['network', 'inspect', networkName]);
    if (n.exit == 0) return;
    final c = await docker(['network', 'create', networkName]);
    if (c.exit != 0) throw DockerProblem('run', lastDetail);
  }

  /// A new volume belongs to root, and nothing here runs as root: [volume] is
  /// handed over first (the one thing run with that right, for one command,
  /// with every other right dropped). Safe to repeat.
  Future<void> handOver(String volume) async {
    final own = await docker([
      'run',
      '--rm',
      '--user',
      'root',
      '--cap-drop',
      'ALL',
      '--cap-add',
      // stays-english: a Linux capability name
      'CHOWN',
      '--network',
      'none',
      '-v',
      '$volume:/data',
      dockerNodeImage,
      'chown',
      '1000:1000',
      '/data',
    ]);
    if (own.exit != 0) throw DockerProblem('run', lastDetail);
  }

  /// How every container of a setup is started: named and labelled as its
  /// own, on its own network, started again with Docker, its files read-only
  /// and every extra right dropped.
  List<String> hardened(String container) => [
        'run',
        '-d',
        '--name',
        container,
        '--label',
        '$_labelKey=$name',
        '--restart',
        'unless-stopped',
        '--network',
        networkName,
        '--read-only',
        '--cap-drop',
        'ALL',
        '--security-opt',
        'no-new-privileges:true',
      ];

  /// Stops here unless [container] is free or this setup's own.
  Future<void> ownOrFree(String container) async {
    final label = await labelOf(container);
    if (label != null && label != name) {
      throw DockerProblem('taken', container);
    }
  }

  Future<void> _server() async {
    final existing = await labelOf(serverName);
    var ours = false;
    if (existing != null) {
      if (existing != name) throw DockerProblem('taken', serverName);
      if (mustBeNew && !_started) throw DockerProblem('taken', serverName);
      ours = true;
    }
    await ensureNetwork();
    await handOver(volumeName);
    // A server of ours is replaced and restarted on the same volume, so its
    // data and sign-ins are kept. A new setup code goes in either way: it
    // matters only while the server waits to be set up, and a run again of
    // one that never finished has lost the old one.
    hostname = await wayIn.address(this);
    final address = hostname == null ? null : 'https://$hostname';
    // stays-english: a note for the log, not a message
    if (address == null) throw DockerProblem('run', 'no address');
    if (ours) await docker(['rm', '-f', serverName]);
    setupCode = b64url(List<int>.generate(24, (_) => _random.nextInt(256)));
    origin = address;
    final r = await docker([
      ...hardened(serverName),
      '--tmpfs',
      '/tmp',
      '--user',
      'node',
      '-v',
      '$volumeName:/data',
      '-v',
      '${_file.path}:/app/openote-server.mjs:ro',
      '-e',
      'OPENOTE_ADDRESS=$address',
      '-e',
      'OPENOTE_PORT=8080',
      // The tunnel program in front adds the client's address; nothing else
      // can reach this port (it is not published).
      // A server made here is for one person or a small group on a device
      // that does other things: two processes (the front and one for the
      // notebooks), not one for every core.
      '-e',
      'OPENOTE_PROCESSES=2',
      '-e',
      'OPENOTE_TRUST_PROXY=true',
      '-e',
      'OPENOTE_SETUP_TOKEN',
      dockerNodeImage,
      'node',
      '--disable-warning=ExperimentalWarning',
      '/app/openote-server.mjs',
    ], env: {
      'OPENOTE_SETUP_TOKEN': setupCode!
    });
    if (r.exit != 0) throw DockerProblem('run', lastDetail);
    _started = true;
  }

  bool _started = false;

  /// The last lines the server said, for the log of a failure.
  Future<String> _logs() async {
    final r = await docker(['logs', '--tail', '20', serverName],
        timeout: const Duration(seconds: 20));
    return '${r.out}${r.err}'.trim();
  }
}

/// Reached through Cloudflare: a tunnel and a web address in the person's own
/// account. [api] is null when a setup is carried on without signing in.
class CloudflareTunnel implements DockerWayIn {
  CloudflareTunnel(this.api, this.account, this.zoneId, this.hostname);
  final CloudflareApi? api;
  final String? account, zoneId, hostname;

  @override
  List<String> get images => [if (api != null) dockerTunnelImage];

  @override
  Future<String?> address(DockerSetup setup) async => hostname;

  @override
  Future<void> open(DockerSetup setup) async {
    final a = api;
    // Carried on with no sign-in: what was made before is used as it is.
    if (a == null) return;
    final acct = account;
    final zone = zoneId;
    final host = hostname;
    final tunnelName = setup.tunnelName;
    if (acct == null || zone == null || host == null) {
      // stays-english: a note for the log, not a message
      throw DockerProblem('run', 'no address');
    }
    await setup.ownOrFree(tunnelName);
    final String id;
    try {
      id = await a.tunnelId(acct, tunnelName) ??
          await a.makeTunnel(acct, tunnelName);
      await a.tunnelRoute(acct, id, host, 'http://${setup.serverName}:8080');
      await a.tunnelAddress(zone, host, id);
    } on CloudflareProblem catch (e) {
      if (e.code == 'taken') throw DockerProblem('taken', host);
      rethrow;
    }
    final token = await a.tunnelToken(acct, id);
    await setup.docker(['rm', '-f', tunnelName]);
    // The token reaches the program through the environment, not a command
    // line other programs on this device can list.
    final r = await setup.docker([
      ...setup.hardened(tunnelName),
      '-e',
      'TUNNEL_TOKEN',
      dockerTunnelImage,
      'tunnel',
      '--no-autoupdate',
      'run',
    ], env: {
      'TUNNEL_TOKEN': token
    });
    if (r.exit != 0) throw DockerProblem('run', setup.lastDetail);
  }
}
