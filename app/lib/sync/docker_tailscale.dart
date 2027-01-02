/// **Reaching a Docker server through Tailscale**
/// (docs/server/24-docker-from-the-app.md): the address comes from Tailscale
/// Funnel, so no domain is needed and the people who use the server install
/// nothing.
///
/// Tailscale's own program runs in a container beside the server, as a device
/// of its own in the person's Tailscale network. A Tailscale already on this
/// device is neither needed nor touched. The person signs in at Tailscale in
/// their browser: Openote never sees a key or a password, and there is no key
/// to paste. What is kept is the sign-in Tailscale makes for that one device,
/// in a Docker volume only its container reads.
///
/// Only the server is let in: one address, one port (443), to one container.
/// The device offers no remote sign-in, no file sharing and no way on to the
/// rest of this device's network, and the traffic is unlocked only here, not
/// at Tailscale. Nothing is public before [open], which the person asks for
/// after seeing the address.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'docker_setup.dart';

/// Tailscale's own image, pinned by its digest so what runs is what was
/// tested.
const dockerTailscaleImage =
    'tailscale/tailscale:v1.104.7@sha256:72c1e19e0aedca96b8533bbb0b4368564410ff20b17e53b804eb6c1f04a31be4';

/// Where a person looks after their Tailscale devices.
const tailscaleDevicesPage = 'https://login.tailscale.com/admin/machines';

enum TailscaleState {
  /// The program is starting, or has not said yet.
  starting,

  /// The person has to sign in, at [TailscaleStatus.link].
  signIn,

  /// Signed in, but the network's admin has to let the device in.
  approval,

  /// In the network.
  ready,
}

/// What Tailscale's program says about itself.
class TailscaleStatus {
  const TailscaleStatus(this.state,
      {this.link, this.host, this.network, this.mayOpen = false, this.ends});
  final TailscaleState state;

  /// The page to sign in at; null until there is one.
  final String? link;

  /// The server's address name (`openote.tail4f2a.ts.net`).
  final String? host;

  /// The network's own name: usually the account's email address.
  final String? network;

  /// Whether this network already lets this device be reached from outside.
  final bool mayOpen;

  /// When Tailscale will sign the device out; null when it never does.
  final DateTime? ends;
}

class TailscaleFunnel implements DockerWayIn {
  TailscaleFunnel(
      {this.device = 'openote',
      this.page = 'https://login.tailscale.com',
      @visibleForTesting this.controlServer,
      @visibleForTesting this.extraRun = const [],
      @visibleForTesting this.image = dockerTailscaleImage,
      this.askAgain = const Duration(seconds: 20)});

  /// What the device is called in the person's network, and the first part of
  /// the address. Never this device's own name: the address is public.
  final String device;

  /// The only place a link from the program may lead. Anything else it says
  /// is never opened.
  final String page;

  /// A stand-in for Tailscale's service, in tests only.
  final String? controlServer;
  final List<String> extraRun;
  final String image;
  final Duration askAgain;

  static const _socket = '--socket=/tmp/tailscaled.sock';

  @override
  List<String> get images => [image];

  String _volume(DockerSetup s) => '${s.name}-tailscale';

  DateTime? _asked;

  /// Starts Tailscale's program, or leaves ours running. Nothing is public
  /// by this: it is only a program waiting to be signed in.
  Future<void> start(DockerSetup s) async {
    final c = s.tunnelName;
    await s.ownOrFree(c);
    await s.ensureNetwork();
    await s.handOver(_volume(s));
    // Replaced, never updated in place: the sign-in is in the volume.
    await s.docker(['rm', '-f', c]);
    final r = await s.docker([
      ...s.hardened(c),
      '--tmpfs',
      '/tmp',
      '--user',
      '1000:1000',
      '-v',
      '${_volume(s)}:/state',
      '-e',
      'TS_DISABLE_TAILDROP=true',
      ...extraRun,
      '--entrypoint',
      'tailscaled',
      image,
      '--statedir=/state',
      '--state=/state/tailscaled.state',
      _socket,
      // No network card of its own: it can pass visitors on to the server
      // and has no way to join this device to anything.
      '--tun=userspace-networking',
      // What the program does is not sent to Tailscale.
      '--no-logs-no-support',
    ]);
    if (r.exit != 0) throw DockerProblem('run', s.lastDetail);
    _asked = null;
  }

  Future<RunResult> _cli(DockerSetup s, List<String> args,
          {int seconds = 30, bool leave = false}) =>
      s.docker([
        'exec',
        if (leave) '-d',
        s.tunnelName,
        if (!leave) ...['timeout', '$seconds'],
        'tailscale',
        _socket,
        ...args,
      ], timeout: Duration(seconds: seconds + 15));

  /// What the program says now. Asks it for a page to sign in at when it
  /// needs one and has none.
  Future<TailscaleStatus> status(DockerSetup s) async {
    final r = await _cli(s, ['status', '--json', '--peers=false']);
    Object? j;
    try {
      j = jsonDecode(r.out);
    } on FormatException {
      j = null;
    }
    if (j is! Map) return const TailscaleStatus(TailscaleState.starting);
    // stays-english: a word of Tailscale's own answers
    switch (j['BackendState']) {
      // stays-english: a word of Tailscale's own answers
      case 'NeedsLogin' || 'Stopped':
        final link = _linkIn('${j['AuthURL'] ?? ''}');
        if (link == null) await _askToSignIn(s);
        return TailscaleStatus(TailscaleState.signIn, link: link);
      // stays-english: a word of Tailscale's own answers
      case 'NeedsMachineAuth':
        return const TailscaleStatus(TailscaleState.approval);
      // stays-english: a word of Tailscale's own answers
      case 'Running':
        // stays-english: a word of Tailscale's own answers
        final self = j['Self'];
        if (self is! Map) break;
        final name = '${self['DNSName'] ?? ''}';
        final host =
            name.endsWith('.') ? name.substring(0, name.length - 1) : name;
        // Not a name people outside can look up: nothing to offer.
        if (!RegExp(r'^[a-z0-9-]+\.[a-z0-9.-]+\.ts\.net$').hasMatch(host)) {
          break;
        }
        final caps = self['CapMap'];
        final net = j['CurrentTailnet'];
        return TailscaleStatus(TailscaleState.ready,
            host: host,
            // stays-english: a word of Tailscale's own answers
            network: net is Map ? net['Name'] as String? : null,
            mayOpen: caps is Map &&
                caps.containsKey('funnel') &&
                caps.containsKey('https'),
            ends: DateTime.tryParse('${self['KeyExpiry'] ?? ''}'));
    }
    return const TailscaleStatus(TailscaleState.starting);
  }

  Future<void> _askToSignIn(DockerSetup s) async {
    final last = _asked;
    if (last != null && DateTime.now().difference(last) < askAgain) return;
    _asked = DateTime.now();
    // Left running: it ends by itself once the person has signed in. Each
    // thing a device may be told to do is named and turned off, so nothing
    // from an earlier sign-in is carried in.
    await _cli(
        s,
        [
          'up',
          '--reset',
          // Without this a sign-in that ran out is never asked for again.
          '--force-reauth',
          '--hostname=$device',
          '--accept-dns=false',
          '--accept-routes=false',
          '--ssh=false',
          if (controlServer != null) '--login-server=$controlServer',
        ],
        leave: true);
  }

  /// The page at Tailscale in what the program printed, or null.
  String? _linkIn(String text) {
    for (final m in RegExp(r'https?://\S+').allMatches(text)) {
      final u = Uri.tryParse(m[0]!);
      if (u != null && u.origin == page && u.userInfo.isEmpty) return m[0];
    }
    return null;
  }

  static String _target(DockerSetup s) => 'http://${s.serverName}:8080';

  Future<RunResult> _funnel(DockerSetup s, int seconds) => _cli(
      s, ['funnel', '--bg', '--yes', '--https=443', _target(s)],
      seconds: seconds);

  /// The page where the person lets this device be reached from outside, or
  /// null when Tailscale gives none. Only after the person asked to.
  Future<String?> permissionPage(DockerSetup s) async {
    // The program prints the page, then waits for the answer: it is stopped
    // there, and [status] says when it has been given.
    final r = await _funnel(s, 8);
    return _linkIn('${r.out}\n${r.err}');
  }

  @override
  Future<String?> address(DockerSetup s) async {
    final now = await status(s);
    return now.state == TailscaleState.ready ? now.host : null;
  }

  @override
  Future<void> open(DockerSetup s) async {
    // Nothing else is ever offered from this device.
    await _cli(s, ['serve', 'reset']);
    final r = await _funnel(s, 60);
    if (r.exit != 0) throw DockerProblem('not_open', s.lastDetail);
    if (!await _onlyTheServer(s)) {
      await _cli(s, ['serve', 'reset']);
      throw DockerProblem('not_open', s.lastDetail);
    }
  }

  /// Whether what is public is the server, whole, and nothing else.
  Future<bool> _onlyTheServer(DockerSetup s) async {
    final r = await _cli(s, ['funnel', 'status', '--json']);
    final at = '${s.hostname}:443';
    try {
      return jsonEncode(jsonDecode(r.out)) ==
          // stays-english: Tailscale's own answer, whole
          '{"TCP":{"443":{"HTTPS":true}},"Web":{"$at":{"Handlers":'
              '{"/":{"Proxy":"${_target(s)}"}}}},"AllowFunnel":{"$at":true}}';
    } on FormatException {
      return false;
    }
  }

  /// Signs this device out of Tailscale and takes its program away: the
  /// person went back, or wants another account. The server is not touched.
  Future<void> leave(DockerSetup s) async {
    if (await s.labelOf(s.tunnelName) != s.name) return;
    await _cli(s, ['logout'], seconds: 15);
    await s.docker(['rm', '-f', s.tunnelName]);
  }
}
