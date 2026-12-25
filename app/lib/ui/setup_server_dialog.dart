/// **Set up a server**: a new Openote Server, set up from the app (style
/// guide §7j; docs/server/14 §3.5).
///
/// First where the server runs: on Cloudflare, made from here with an access
/// key (docs/server/16), or a server the person already has. Then, in one
/// dialog like Join with a code: the address and the setup code (skipped on
/// Cloudflare, where the app made both), then what the server is (Just me, School or Business), its
/// name and the person's, then the recovery code, shown once. Then this
/// device joins as the server's first admin, and a last step says what to do
/// next (docs/server/15 B4).
library;

import 'dart:async';
import 'dart:io' show Directory;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/platform_open.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/viewer_bundle.dart';
import '../sync/cloudflare_setup.dart';
import '../sync/docker_setup.dart';
import '../sync/server_account.dart' show JoinState;
import '../sync/server_address.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_setup.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'choice_card.dart';
import 'icon_tap.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'keep_code.dart';
import 'notebook_manager.dart' show showNotebookManager;
import 'onote_dialog.dart';
import 'restore_archive_dialog.dart';
import 'servers_dialog.dart'
    show AddDeviceDialog, DeviceCode, forgetServer, shownAddress;

/// [updateName]: Set up again from a server's own window: the Worker of that
/// server (its name, from its address) is updated, and nothing else.
Future<void> showSetupServerDialog(BuildContext context, AppState app,
    {ScaffoldMessengerState? messenger,
    String? updateName,
    bool finish = false}) async {
  await showOnoteDialog<void>(
    context: context,
    builder: (_) =>
        SetupServerDialog(app: app, updateName: updateName, finish: finish),
  );
}

/// [updated]: Set up a server run again for a Cloudflare server already set
/// up. Its Worker was updated in place (same name, same data and sign-ins),
/// which is how a server from before self-updates gets its new version.
enum _Step {
  where,
  cfKey,
  cfServer,
  cfWorking,
  code,
  about,
  recovery,
  ready,
  updated,
  dkCheck,
  dkKey,
  dkWorking
}

enum _Where { cloudflare, docker, own }

class SetupServerDialog extends StatefulWidget {
  const SetupServerDialog(
      {super.key,
      required this.app,
      this.updateName,
      this.finish = false,
      this.debugStep,
      this.debugRecovery});
  final AppState app;

  /// The Worker to update (Set up again on one server); null for a setup that
  /// may make a new one.
  final String? updateName;

  /// Finish a server that is running and waiting for its setup code (one a
  /// helper started): opens on the address and code, makes nothing new.
  final bool finish;

  /// For the screenshots: open on this step (2, 3 or 4; 5 where, 6 the key
  /// checked, 7 setting up), with this code.
  final int? debugStep;
  final String? debugRecovery;

  @override
  State<SetupServerDialog> createState() => _SetupServerDialogState();
}

class _SetupServerDialogState extends State<SetupServerDialog> {
  final _address = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _you = TextEditingController();
  var _step = _Step.code;
  var _kind = ServerKind.personal;

  /// Whether members of an organisation see each other's work and share links
  /// (Eric, 25 Dec): the careful answer, apart, unless asked for.
  bool _together = false;

  /// A new server asks who it is for before it is made, so nothing is asked
  /// after the slow part. One that already exists (Finish a server) asks
  /// after the address and code, as before.
  bool _aboutFirst = false;
  late final String _recovery = widget.debugRecovery ?? newRecoveryCode();
  ServerSetup? _setup;

  /// The new server's address, and how to ask it for an Add a device code,
  /// once this device has joined it.
  ({String origin, Future<DeviceCode> Function() ask})? _joined;
  bool _saved = false;

  /// The server updates itself unless the admin turns this off (Eric, 18 Dec).
  bool _autoUpdate = true;
  bool _busy = false;
  String? _error;
  String? _errorCode;

  // Cloudflare (docs/server/16). The key lives only in this field and in the
  // server's own secret: never saved on this device.
  final _key = TextEditingController();
  var _where = _Where.cloudflare;

  /// Which server a Cloudflare setup is for, once the account has some:
  /// the name of one to update, or empty for a new one (with [_cfName]).
  String _serverChoice = '';
  final _cfName = TextEditingController();
  ({Uint8List module, String version})? _built;
  bool _builtLoaded = false;
  CloudflareSetup? _cf;
  Timer? _keyWait;
  bool _checking = false;
  CloudflareStep? _cfFailed;

  // Docker (docs/server/24). The key is used once, to make the tunnel and the
  // web address, and is never kept.
  ({Uint8List module, String version})? _dkBuilt;
  DockerSetup? _dk;
  DockerState? _dkState;
  Timer? _dkPoll;
  bool _dkOpened = false;
  DockerStep? _dkFailed;
  String _dkFailCode = '';
  List<({String id, String name})> _zones = const [];
  ({String id, String name})? _zone;
  final _prefix = TextEditingController(text: 'notes');

  /// Whether the account's domains have been asked for, and whether the key
  /// may not see them (a key made before own addresses existed).
  bool _zonesLoaded = false;
  bool _noDomainRights = false;

  @override
  void initState() {
    super.initState();
    _step = switch (widget.debugStep) {
      2 => _Step.about,
      3 => _Step.recovery,
      4 => _Step.ready,
      5 || 6 => _Step.values[widget.debugStep! - 5],
      7 => _Step.cfWorking,
      8 => _Step.updated,
      9 => _Step.cfServer,
      10 || 13 => _Step.dkCheck,
      11 => _Step.dkKey,
      12 => _Step.dkWorking,
      _ => widget.finish ? _Step.code : _Step.where,
    };
    // The name given on another server here, so it is typed once.
    _you.text = widget.app.serverPersonName;
    if (widget.debugStep == 4) {
      // stays-english: a made-up name for the screenshots
      _name.text = 'Eric’s notebooks';
      _joined = (
        // stays-english: a made-up address for the screenshots
        origin: 'https://notes.example.workers.dev',
        ask: () async => (code: '7HMV-Q2KD', expires: null, replaces: null),
      );
    }
    if (widget.debugStep != null && widget.debugStep! >= 5) {
      // stays-english: a made-up version for the screenshots
      _built = (module: Uint8List(0), version: '1.0.0');
      _dkBuilt = (module: Uint8List(0), version: '1.0.0');
      _builtLoaded = true;
      if (widget.debugStep! >= 10) _debugDocker();
      if (widget.debugStep! >= 6 && widget.debugStep! < 10) _debugCloudflare();
      return;
    }
    // A build without the server inside it offers only a server the person
    // already has (plan 16 §4), said up front, not failing late.
    Future.wait([builtInServer(), builtInDockerServer()]).then((r) {
      if (!mounted) return;
      final b = r[0];
      final d = r[1];
      setState(() {
        _built = b;
        _dkBuilt = d;
        _builtLoaded = true;
        if (b == null && d == null) {
          _where = _Where.own;
          if (_step == _Step.where) _step = _Step.code;
        } else if (b == null) {
          _where = _Where.docker;
        }
      });
      // The token pasted earlier in this session: checked again, not asked.
      final kept = CloudflareTokenStore.token;
      if (b != null && kept != null) {
        _key.text = kept;
        _checkKey(kept);
      }
    });
  }

  void _debugDocker() {
    final step = widget.debugStep!;
    _dkState = step == 13 ? DockerState.missing : DockerState.off;
    if (step < 11) return;
    // stays-english: a made-up account for the screenshots
    const a = CloudflareAccount('0', 'Alex’s Account');
    _cf = CloudflareSetup(api: CloudflareApi(''), module: Uint8List(0))
      ..accounts = const [a]
      ..account = a
      ..done.add(CloudflareStep.check);
    _key.text = 'x' * 40;
    // stays-english: made-up web addresses for the screenshots
    _zones = const [
      (id: '1', name: 'example.org'),
      (id: '2', name: 'alex.dev')
    ];
    _zone = _zones.first;
    if (step == 12) {
      _dk = DockerSetup(
          runner: const SystemRunner(),
          module: Uint8List(0),
          directory: Directory.systemTemp)
        ..done.addAll([DockerStep.docker, DockerStep.download])
        ..running = DockerStep.server;
    }
  }

  void _debugCloudflare() {
    _key.text = 'x' * 40;
    // stays-english: a made-up account for the screenshots
    const a = CloudflareAccount('0', 'Alex’s Account');
    _cf = CloudflareSetup(api: CloudflareApi(''), module: _built!.module)
      ..accounts = const [a]
      ..account = a
      ..done.add(CloudflareStep.check);
    if (widget.debugStep == 7) {
      _cf!
        ..done.add(CloudflareStep.name)
        ..running = CloudflareStep.upload;
    }
    if (widget.debugStep == 8) {
      _cf!.origin = 'https://openote.alex.workers.dev';
    }
    if (widget.debugStep == 9) {
      _cf!
        ..servers = const ['openote']
        ..workerNames = const ['openote', 'blog']
        ..subdomain = 'alex';
      _cfName.text = 'openote-2';
    }
  }

  @override
  void dispose() {
    _keyWait?.cancel();
    _dkPoll?.cancel();
    for (final c in [_address, _code, _name, _you, _key, _cfName, _prefix]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
      _errorCode = null;
    });
    try {
      await f();
    } on ServerProblem catch (e) {
      if (mounted) {
        setState(() {
          _error = serverProblemText(L.of(context), e);
          _errorCode = e.code;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() => _run(() async {
        final s = await ServerSetup.at(_address.text);
        // A server waiting to be set up is never one this device joined: an
        // account at this address is an older server there, and joining the
        // new one would be refused after setup, with its code lost. Said now,
        // with Forget beside it (docs/server/15 B1).
        if (widget.app.serverAccountAt(_address.text) != null) {
          throw ServerProblem('wrong_server');
        }
        await s.checkCode(_code.text);
        if (!mounted) return;
        setState(() {
          _setup = s;
          _step = _Step.about;
        });
      });

  /// The server's language for its own pages, from the app's.
  String _locale() {
    final code = Localizations.localeOf(context).languageCode;
    return const ['de', 'es', 'fr', 'it', 'pt', 'zh'].contains(code)
        ? code
        : 'en-AU';
  }

  Future<void> _finish() => _run(() async {
        final s = _setup!;
        final done = await s.finish(
            code: _code.text,
            kind: _kind,
            name: _name.text,
            adminName: _you.text,
            recoveryCode: _recovery,
            locale: _locale(),
            together: _kind == ServerKind.organisation && _together,
            autoUpdate: _autoUpdate);
        // This device is the server's first admin: it joins as any device
        // does, with the sign-in code the server made for it.
        final a = await widget.app.joinServer(
            address: done.address, code: done.code, name: _you.text.trim());
        await widget.app.addServerNotebooks(a, joined: true);
        if (mounted) {
          setState(() {
            _joined = (origin: a.origin, ask: a.addDeviceCode);
            _step = _Step.ready;
          });
        }
      });

  String _cfText(L l, CloudflareProblem e) => switch (e.code) {
        'bad_name' => l.cfErrNameBad,
        'bad_key' => l.cfErrBadKey,
        'no_rights' => l.cfErrNoRights,
        'no_account' => l.cfErrNoAccount,
        'taken' => l.cfErrTaken(_cf?.name ?? 'openote'),
        'address_taken' => l.addrTakenTry(addressHost(
                '${finishAddressPrefix(_prefix.text)}-2', _zone?.name) ??
            ''),
        'not_ready' => l.cfErrNotReady,
        'offline' => l.cfErrOffline,
        'newer' => l.cfErrNewer,
        _ => l.cfErrRefused,
      };

  /// Checks a pasted key a moment after the typing stops, so the person
  /// sees straight away which account it works with, or what is wrong.
  void _keyChanged(String _) {
    _keyWait?.cancel();
    setState(() {
      _cf = null;
      _error = null;
    });
    final key = _key.text.trim();
    if (key.length < 20) return;
    _keyWait = Timer(const Duration(milliseconds: 500), () => _checkKey(key));
  }

  Future<void> _checkKey(String key) async {
    final cf = CloudflareSetup(
        api: CloudflareApi(key),
        module: _built!.module,
        name: widget.updateName ?? 'openote',
        version: _built!.version);
    setState(() => _checking = true);
    try {
      await cf.checkKey();
      await CloudflareTokenStore.save(key);
      if (mounted && _key.text.trim() == key) {
        setState(() => _cf = cf);
        if (cf.account != null) _loadZones(cloudflare: true);
      }
    } on CloudflareProblem catch (e) {
      if (e.code == 'bad_key' || e.code == 'no_rights') {
        CloudflareTokenStore.forget();
      }
      if (mounted && _key.text.trim() == key) {
        setState(() => _error = _cfText(L.of(context), e));
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  /// After the token: an account with Openote servers already is asked which
  /// to update, or to make another (the address name chosen); one without, or
  /// Set up again on one server, goes straight on.
  String? _existingNote;

  Future<void> _afterKey() async {
    final cf = _cf!;
    if (widget.updateName != null) return _runCloudflare();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await cf.findServers();
    } on CloudflareProblem catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _cfText(L.of(context), e);
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    final a = _cfAddress!;
    // An own address is looked at before anything is set up: one in use by
    // something else stops here, and one that is already an Openote server of
    // this account is offered as an update instead.
    String? existing;
    if (a.host != null) {
      try {
        final r = await cf.checkAddress(a.zoneId!, a.host!);
        if (r.state == AddressState.taken) {
          if (mounted) {
            setState(() => _error = _cfText(L.of(context),
                CloudflareProblem('address_taken')));
          }
          return;
        }
        existing = r.owner;
      } on CloudflareProblem {
        // The key may not see domains: the run itself still never overwrites.
      }
    }
    if (!mounted) return;
    if (cf.servers.isEmpty) {
      cf
        ..name = a.name
        ..hostname = a.host
        ..zoneId = a.zoneId;
      return _runCloudflare();
    }
    setState(() {
      _serverChoice = existing ?? '';
      _existingNote = existing != null && a.host != null
          ? L.of(context).addrExistingServer(a.host!)
          : null;
      _cfName.text = nextFreeWorkerName(cf.workerNames);
      _step = _Step.cfServer;
    });
  }

  /// The problem with the address name typed for a new server, or null.
  String? _cfNameProblem(L l) {
    final n = _cfName.text.trim();
    if (!validWorkerName(n)) return l.cfErrNameBad;
    if (_cf!.workerNames.contains(n)) return l.cfErrNameTaken(n);
    return null;
  }

  Future<void> _runChosen() {
    final cf = _cf!;
    if (_serverChoice.isEmpty) {
      final a = _cfAddress!;
      cf
        ..name = a.host == null ? _cfName.text.trim() : a.name
        ..hostname = a.host
        ..zoneId = a.zoneId
        ..mustBeNew = true;
    } else {
      cf
        ..name = _serverChoice
        ..hostname = null
        ..zoneId = null
        ..mustBeNew = false;
    }
    return _runCloudflare();
  }

  /// Runs (or carries on) the setup on Cloudflare, then goes on to the
  /// steps every server has, with the address and setup code filled in.
  Future<void> _runCloudflare() async {
    final cf = _cf!;
    setState(() {
      _step = _Step.cfWorking;
      _cfFailed = null;
      _error = null;
    });
    try {
      // The web viewer comes from the signed release, once, and only when this
      // run is not already past uploading. Without one (offline, or a release
      // without it) the server is made as it was and works without a viewer.
      if (cf.viewer == null && !cf.done.contains(CloudflareStep.upload)) {
        cf.viewer = await fetchViewerFiles();
      }
      await cf.run(onStep: (_) {
        if (mounted) setState(() {});
      });
      if (!cf.waitingForSetup) {
        // Set up already: the Worker was updated in place, keeping its data
        // and everyone's sign-in. Said as what it is, not as a failure.
        if (mounted) setState(() => _step = _Step.updated);
        return;
      }
      final s = await ServerSetup.atNew(cf.origin!, cf.setupCode!,
          wait: const Duration(minutes: 3));
      if (!mounted) return;
      setState(() {
        _address.text = cf.origin!;
        _code.text = cf.setupCode!;
        _setup = s;
        _step = _aboutFirst ? _Step.recovery : _Step.about;
      });
    } on CloudflareProblem catch (e) {
      if (mounted) {
        setState(() {
          _cfFailed = cf.running ?? CloudflareStep.ready;
          _error = _cfText(L.of(context), e);
        });
      }
    } on ServerProblem catch (e) {
      if (mounted) {
        setState(() {
          _cfFailed = CloudflareStep.ready;
          _error = serverProblemText(L.of(context), e);
        });
      }
    }
  }

  // ---- Docker (docs/server/24-docker-from-the-app.md)

  Future<Directory> _dkFolder() async => Directory(
      p.join((await getApplicationSupportDirectory()).path, 'docker-server'));

  /// Looks for Docker and carries on by itself when it is ready: it is not
  /// there yet when this screen first appears, and the person installs or
  /// opens it while the screen waits. Opens Docker once when it is installed
  /// but not running.
  Future<void> _dockerCheck() async {
    final probe = DockerSetup(
        runner: const SystemRunner(),
        module: _dkBuilt!.module,
        directory: await _dkFolder());
    _dkOpened = false;
    _dkState = null;
    if (!mounted) return;
    setState(() => _step = _Step.dkCheck);
    _dkPoll?.cancel();
    Future<void> tick() async {
      final state = await probe.detect();
      if (!mounted || _step != _Step.dkCheck) return;
      setState(() => _dkState = state);
      if (state == DockerState.ready) {
        setState(() => _step = _Step.dkKey);
        return;
      }
      if (state == DockerState.off && !_dkOpened) {
        _dkOpened = true;
        await probe.start();
      }
      _dkPoll = Timer(const Duration(seconds: 2), tick);
    }

    await tick();
  }

  String _dkText(L l, Object e) {
    if (e is CloudflareProblem) {
      return e.code == 'no_rights' ? l.dkErrNoRights : _cfText(l, e);
    }
    return switch ((e as DockerProblem).code) {
      'pull' => l.dkErrPull,
      'taken' => l.dkErrTaken(e.detail),
      'not_ready' => l.dkErrNotReady,
      'files' => l.dkErrFiles,
      'no_docker' || 'docker_off' => l.dkErrOff,
      _ => l.dkErrRun,
    };
  }

  void _dkKeyChanged(String _) {
    _keyWait?.cancel();
    setState(() {
      _cf = null;
      _zones = const [];
      _zone = null;
      _error = null;
    });
    final key = _key.text.trim();
    if (key.length < 20) return;
    _keyWait = Timer(const Duration(milliseconds: 500), () => _dkCheckKey(key));
  }

  Future<void> _dkCheckKey(String key) async {
    final cf = CloudflareSetup(
        api: CloudflareApi(key), module: Uint8List(0), name: 'openote');
    setState(() => _checking = true);
    try {
      await cf.checkKey();
      if (!mounted || _key.text.trim() != key) return;
      setState(() => _cf = cf);
      if (cf.account != null) await _loadZones();
    } on CloudflareProblem catch (e) {
      if (mounted && _key.text.trim() == key) {
        setState(() => _error = _cfText(L.of(context), e));
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  /// The web addresses the account has, to choose where the server goes. On
  /// Cloudflare a key that cannot see them just leaves workers.dev (and says
  /// how to make a key that can); on Docker they are needed.
  Future<void> _loadZones({bool cloudflare = false}) async {
    final cf = _cf!;
    setState(() {
      _zonesLoaded = false;
      _noDomainRights = false;
    });
    try {
      final z = await cf.api.zones(cf.account!.id);
      if (!cloudflare && z.isNotEmpty) {
        await cf.api.checkTunnelRights(cf.account!.id, z.first.id);
      }
      if (cloudflare) cf.subdomain = await cf.api.subdomain(cf.account!.id);
      if (mounted) {
        setState(() {
          _zones = z;
          _zone = z.isEmpty ? null : z.first;
          _zonesLoaded = true;
        });
      }
    } on CloudflareProblem catch (e) {
      if (!mounted) return;
      if (cloudflare && (e.code == 'no_rights' || e.code == 'bad_answer')) {
        setState(() {
          _zones = const [];
          _zone = null;
          _zonesLoaded = true;
          _noDomainRights = true;
        });
        return;
      }
      setState(() => _error = _cfText(L.of(context), e));
    }
  }

  /// The web address the server will have on Docker, or null when it is not
  /// complete.
  String? get _host => addressHost(_prefix.text, _zone?.name);

  /// What is typed for a Cloudflare server, once it is complete: the Worker's
  /// name, and the own address with its domain (null on workers.dev).
  ({String name, String? host, String? zoneId})? get _cfAddress {
    final prefix = finishAddressPrefix(_prefix.text);
    final zone = _zone;
    if (!_zonesLoaded) return null;
    if (zone == null) {
      return validWorkerName(prefix)
          ? (name: prefix, host: null, zoneId: null)
          : null;
    }
    final host = addressHost(prefix, zone.name);
    if (host == null) return null;
    return (
      name: nextFreeWorkerName(_cf!.workerNames,
          base: workerNameForPrefix(prefix)),
      host: host,
      zoneId: zone.id
    );
  }

  /// Runs (or carries on) the setup on Docker, then goes on to the steps
  /// every server has, with the address and setup code filled in.
  Future<void> _runDocker() async {
    final cf = _cf!;
    final dk = _dk ??= DockerSetup(
        runner: const SystemRunner(),
        module: _dkBuilt!.module,
        version: _dkBuilt!.version,
        directory: await _dkFolder(),
        api: cf.api,
        account: cf.account!.id,
        zoneId: _zone!.id,
        hostname: _host);
    if (!mounted) return;
    setState(() {
      _step = _Step.dkWorking;
      _dkFailed = null;
      _error = null;
    });
    try {
      await dk.run(onStep: (_) {
        if (mounted) setState(() {});
      });
      if (!dk.waitingForSetup) {
        if (mounted) setState(() => _step = _Step.updated);
        return;
      }
      final s = await ServerSetup.atNew(dk.origin!, dk.setupCode!);
      if (!mounted) return;
      setState(() {
        _address.text = dk.origin!;
        _code.text = dk.setupCode!;
        _setup = s;
        _step = _aboutFirst ? _Step.recovery : _Step.about;
      });
    } on Object catch (e) {
      if (!mounted) return;
      final l = L.of(context);
      if (e is DockerProblem || e is CloudflareProblem) {
        setState(() {
          _dkFailed = dk.running ?? DockerStep.ready;
          _dkFailCode =
              e is DockerProblem ? e.code : (e as CloudflareProblem).code;
          _error = _dkText(l, e);
        });
      } else if (e is ServerProblem) {
        setState(() {
          _dkFailed = DockerStep.ready;
          _error = serverProblemText(l, e);
        });
      } else {
        rethrow;
      }
    }
  }

  /// Brings an archive onto this new server instead of setting it up empty.
  Future<void> _restore() async {
    final ok = await showRestoreArchiveDialog(context,
        setup: _setup!, code: _code.text);
    if (ok && mounted) Navigator.pop(context);
  }

  /// The address a person gives their server: what they type, then a domain
  /// from their Cloudflare account, and the full address they make.
  Widget _addressPicker(L l, {required bool cloudflare}) {
    final s = context.surfaces;
    final small = TextStyle(fontSize: 12, height: 1.4, color: s.textSecondary);
    final prefix = finishAddressPrefix(_prefix.text);
    final zone = _zone;
    final onWorkersDev = cloudflare && zone == null;
    final ok = onWorkersDev
        ? validWorkerName(prefix)
        : validAddressPrefix(prefix, zone: zone?.name ?? '');
    final host = onWorkersDev ? null : addressHost(prefix, zone?.name);
    final sub = _cf?.subdomain;
    final full = host != null
        ? 'https://$host'
        : (onWorkersDev && ok && sub != null
            ? 'https://$prefix.$sub.workers.dev'
            : null);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
        controller: _prefix,
        autocorrect: false,
        enableSuggestions: false,
        style: OnoteType.mono.copyWith(fontSize: 13),
        inputFormatters: [
          TextInputFormatter.withFunction((o, n) {
            final c = cleanAddressPrefix(n.text);
            return n.copyWith(
                text: c,
                selection: TextSelection.collapsed(
                    offset: math.min(n.selection.end, c.length)),
                composing: TextRange.empty);
          }),
        ],
        decoration: InputDecoration(
            isDense: true,
            labelText: l.dkAddressName,
            errorText: prefix.isEmpty || ok ? null : l.addrErrBad),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<({String id, String name})?>(
        initialValue: _zone,
        isExpanded: true,
        isDense: true,
        decoration: InputDecoration(isDense: true, labelText: l.dkAddressZone),
        items: [
          for (final z in _zones)
            DropdownMenuItem(value: z, child: Text('.${z.name}')),
          if (cloudflare)
            // stays-english: Cloudflare's free address
            const DropdownMenuItem(value: null, child: Text('.workers.dev')),
        ],
        onChanged: (z) => setState(() => _zone = z),
      ),
      if (full != null && ok)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(l.cfAddressIs(full), style: small),
        ),
      if (!cloudflare && tunnelNeedsPaidCertificate(prefix))
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(l.addrDeepTunnel,
              style: small.copyWith(color: OnoteColors.warning)),
        ),
      if (cloudflare && _noDomainRights)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(l.addrNoDomains, style: small),
        ),
    ]);
  }

  /// On from the first question: to the key (Cloudflare), to finding Docker,
  /// or to the address and code of a server somebody else made.
  void _whereNext() {
    if (_where == _Where.docker) {
      // The Docker token is its own: nothing carried over
      // from a Cloudflare token pasted earlier.
      _key.clear();
      _cf = null;
      _zones = const [];
      _zone = null;
      _dockerCheck();
    } else {
      final kept = CloudflareTokenStore.token;
      if (_where == _Where.cloudflare && _key.text.isEmpty && kept != null) {
        _key.text = kept;
        _checkKey(kept);
      }
      setState(
          () => _step = _where == _Where.cloudflare ? _Step.cfKey : _Step.code);
    }
  }

  /// One next step on the ready screen: what, why, and its button.
  Widget _next(IconData icon, String title, String body, String button,
      VoidCallback onPressed) {
    final s = context.surfaces;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
          color: s.chrome2,
          border: Border.all(color: s.border),
          borderRadius: OnoteRadius.mdAll),
      child: Row(children: [
        Icon(icon, size: OnoteIcon.md, color: s.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text(body,
                style: TextStyle(
                    fontSize: 12, height: 1.4, color: s.textSecondary)),
          ]),
        ),
        const SizedBox(width: 8),
        OutlinedButton(onPressed: onPressed, child: Text(button)),
      ]),
    );
  }

  /// One numbered step of D2: a number in a circle, a heading, then its body.
  Widget _numbered(int n, String heading, List<Widget> body) {
    final s = context.surfaces;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              shape: BoxShape.circle, border: Border.all(color: s.border)),
          child: Text('$n',
              style: TextStyle(fontSize: 11, color: s.textSecondary)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(heading,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            ...body,
          ]),
        ),
      ]),
    );
  }

  /// One line of D3: a tick when done, a spinner while running, a warning
  /// where it stopped, an empty circle when still to come.
  Widget _cfLine(CloudflareStep step, String text) {
    final cf = _cf;
    final failed = _cfFailed == step;
    return _progressLine(cf?.done.contains(step) ?? false, failed,
        !failed && cf?.running == step, text);
  }

  Widget _dkLine(DockerStep step, String text) {
    final dk = _dk;
    final failed = _dkFailed == step;
    return _progressLine(dk?.done.contains(step) ?? false, failed,
        !failed && dk?.running == step, text);
  }

  Widget _progressLine(bool done, bool failed, bool running, String text) {
    final s = context.surfaces;
    final Widget mark = done
        ? const Icon(Icons.check_circle,
            size: OnoteIcon.sm, color: OnoteColors.success)
        : failed
            ? const Icon(Icons.error_outline,
                size: OnoteIcon.sm, color: OnoteColors.danger)
            : running
                ? SizedBox(
                    width: 14,
                    height: 14,
                    // Still in the screenshots, which wait for stillness.
                    child: CircularProgressIndicator(
                        strokeWidth: 2,
                        value: widget.debugStep == null ? null : .3))
                : Icon(Icons.radio_button_unchecked,
                    size: OnoteIcon.sm, color: s.textDisabled);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        SizedBox(width: 18, child: Center(child: mark)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  fontSize: 13,
                  color: done || running || failed
                      ? s.textPrimary
                      : s.textSecondary)),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final old = _errorCode == 'wrong_server'
        ? widget.app.serverAccountAt(_address.text)
        : null;
    final error = _error == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_error!,
                  style: const TextStyle(
                      fontSize: 12, height: 1.4, color: OnoteColors.danger)),
              if (old != null)
                TextButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (await forgetServer(context, widget.app, old) &&
                                mounted) {
                              setState(() {
                                _error = null;
                                _errorCode = null;
                              });
                            }
                          },
                    child: Text(l.serversForgetOld)),
            ]),
          );

    final String title;
    final List<Widget> body;
    final List<Widget> actions;
    final small = TextStyle(fontSize: 11, height: 1.45, color: s.textDisabled);
    switch (_step) {
      case _Step.where:
        title = l.serverSetupTitle;
        body = [
          Text(l.serverWhereBody, style: prose),
          const SizedBox(height: 16),
          RadioGroup<_Where>(
            groupValue: _where,
            onChanged: (v) {
              if (v != null) setState(() => _where = v);
            },
            child: Column(children: [
              if (_built != null)
                ChoiceCard<_Where>(
                    value: _Where.cloudflare,
                    selected: _where == _Where.cloudflare,
                    // stays-english: a company's name
                    title: 'Cloudflare',
                    line: l.serverWhereCloudflareHint),
              if (_dkBuilt != null)
                ChoiceCard<_Where>(
                    value: _Where.docker,
                    selected: _where == _Where.docker,
                    // stays-english: a program's name
                    title: 'Docker',
                    line: l.serverWhereDockerHint),
              if (_built == null && _dkBuilt == null)
                ChoiceCard<_Where>(
                    value: _Where.own,
                    selected: _where == _Where.own,
                    title: l.serverWhereOwn,
                    line: l.serverWhereOwnHint),
            ]),
          ),
          const SizedBox(height: 8),
          Text(l.serverWhereNote, style: small),
        ];
        actions = [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonCancel)),
          FilledButton(
              onPressed: !_builtLoaded
                  ? null
                  : () {
                      if (_where != _Where.own) {
                        setState(() {
                          _aboutFirst = true;
                          _step = _Step.about;
                        });
                      } else {
                        _whereNext();
                      }
                    },
              child: Text(l.commonNext)),
        ];
      case _Step.cfKey:
        final cf = _cf;
        title = l.cfConnectTitle;
        body = [
          _numbered(1, l.cfMakeKey, [
            Text(l.cfMakeKeyBody, style: prose),
            const SizedBox(height: 8),
            OutlinedButton.icon(
                onPressed: () =>
                    PlatformOpen.url(cloudflareKeyLink().toString()),
                icon: const Icon(Icons.open_in_new, size: OnoteIcon.sm),
                label: Text(l.cfOpen)),
          ]),
          _numbered(2, l.cfPasteKey, [
            TextField(
              controller: _key,
              autofocus: widget.debugStep == null,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              style: OnoteType.mono.copyWith(fontSize: 13),
              decoration: InputDecoration(
                  isDense: true,
                  labelText: l.cfKey,
                  suffixIcon: _checking
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2)))
                      : null),
              onChanged: _keyChanged,
            ),
            if (CloudflareTokenStore.token != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                    onPressed: () => setState(() {
                          CloudflareTokenStore.forget();
                          _key.clear();
                          _cf = null;
                          _error = null;
                        }),
                    child: Text(l.cfForgetToken)),
              ),
            if (cf != null && cf.accounts.length > 1) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<CloudflareAccount>(
                initialValue: cf.account,
                isDense: true,
                decoration:
                    InputDecoration(isDense: true, labelText: l.cfAccount),
                items: [
                  for (final a in cf.accounts)
                    DropdownMenuItem(value: a, child: Text(a.name)),
                ],
                onChanged: (a) {
                  setState(() => cf.account = a);
                  _loadZones(cloudflare: true);
                },
              ),
            ],
            if (cf?.account != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(children: [
                  const Icon(Icons.check_circle,
                      size: OnoteIcon.sm, color: OnoteColors.success),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(l.cfKeyWorks(cf!.account!.name),
                        style: const TextStyle(
                            fontSize: 12, color: OnoteColors.success)),
                  ),
                ]),
              ),
            error,
          ]),
          if (cf?.account != null && _zonesLoaded && widget.updateName == null)
            _numbered(
                3, l.dkPickAddress, [_addressPicker(l, cloudflare: true)]),
          Text(l.cfFree, style: small),
          const SizedBox(height: 6),
          Text(l.cfKeyNote, style: small),
        ];
        actions = [
          TextButton(
              onPressed: () => setState(() {
                    _step = _Step.where;
                    _error = null;
                  }),
              child: Text(l.commonBack)),
          FilledButton(
              onPressed: cf?.account == null ||
                      _busy ||
                      (widget.updateName == null && _cfAddress == null)
                  ? null
                  : _afterKey,
              child: Text(l.serverSetupFinish)),
        ];
      case _Step.cfServer:
        final cf = _cf!;
        final choosingNew = _serverChoice.isEmpty;
        final custom = _zone != null;
        final problem = choosingNew && !custom ? _cfNameProblem(l) : null;
        String addressOf(String n) =>
            cf.subdomain == null ? n : 'https://$n.${cf.subdomain}.workers.dev';
        title = l.cfServerTitle;
        body = [
          Text(l.cfServerBody, style: prose),
          if (_existingNote != null) ...[
            const SizedBox(height: 8),
            Text(_existingNote!, style: prose),
          ],
          const SizedBox(height: 16),
          RadioGroup<String>(
            groupValue: _serverChoice,
            onChanged: (v) {
              if (v != null) setState(() => _serverChoice = v);
            },
            child: Column(children: [
              ChoiceCard<String>(
                  value: '',
                  selected: choosingNew,
                  title: l.cfMakeNewServer,
                  line: l.cfMakeNewHint),
              for (final n in cf.servers)
                ChoiceCard<String>(
                    value: n,
                    selected: _serverChoice == n,
                    title: l.cfUpdateServer(n),
                    line: addressOf(n)),
            ]),
          ),
          if (choosingNew) ...[
            const SizedBox(height: 8),
            if (!custom)
              TextField(
                controller: _cfName,
                autocorrect: false,
                enableSuggestions: false,
                style: OnoteType.mono.copyWith(fontSize: 13),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9-]')),
                  TextInputFormatter.withFunction(
                      (o, n) => n.copyWith(text: n.text.toLowerCase())),
                ],
                decoration: InputDecoration(
                    isDense: true,
                    labelText: l.cfAddressName,
                    errorText: problem,
                    helperText: problem == null
                        ? l.cfAddressIs(addressOf(_cfName.text.trim()))
                        : null),
                onChanged: (_) => setState(() {}),
              ),
            const SizedBox(height: 12),
            Text(l.cfSameTokenNote, style: small),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                  onPressed: () => setState(() {
                        CloudflareTokenStore.forget();
                        _key.clear();
                        _cf = null;
                        _step = _Step.cfKey;
                      }),
                  child: Text(l.cfDifferentToken)),
            ),
          ],
          error,
        ];
        actions = [
          TextButton(
              onPressed: () => setState(() {
                    _step = _Step.cfKey;
                    _error = null;
                  }),
              child: Text(l.commonBack)),
          FilledButton(
              onPressed: problem != null ? null : _runChosen,
              child: Text(l.serverSetupFinish)),
        ];
      case _Step.cfWorking:
        final failed = _cfFailed != null;
        title = l.cfWorkingTitle;
        body = [
          _cfLine(CloudflareStep.check, l.cfStepCheck),
          _cfLine(CloudflareStep.name, l.cfStepName),
          _cfLine(CloudflareStep.upload, l.cfStepUpload(_built!.version)),
          _cfLine(CloudflareStep.address, l.cfStepAddress),
          _cfLine(CloudflareStep.ready, l.cfStepReady),
          const SizedBox(height: 10),
          if (!failed) Text(l.cfWorkingNote, style: prose),
          error,
        ];
        // Nothing to close while it runs: a step half done is carried on by
        // Try again, and nothing is deleted on failure (plan 16 §2).
        actions = [
          if (failed) ...[
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.commonCancel)),
            FilledButton(onPressed: _runCloudflare, child: Text(l.cfTryAgain)),
          ],
        ];
      case _Step.dkCheck:
        title = l.dkTitle;
        final state = _dkState;
        final found = state != null && state != DockerState.missing;
        body = [
          Text(
              state == DockerState.off
                  ? l.dkStarting
                  : state == DockerState.missing
                      ? l.dkMissing
                      : l.dkLooking,
              style: prose),
          const SizedBox(height: 12),
          _progressLine(found, false, state == null,
              found ? l.dkFoundLine : l.dkLookingLine),
          _progressLine(false, false, found, l.dkRunningLine),
        ];
        actions = [
          TextButton(
              onPressed: () {
                _dkPoll?.cancel();
                setState(() => _step = _Step.where);
              },
              child: Text(l.commonBack)),
          if (state == DockerState.missing)
            FilledButton.icon(
                onPressed: () => PlatformOpen.url(
                    'https://www.docker.com/products/docker-desktop/'),
                icon: const Icon(Icons.open_in_new, size: OnoteIcon.sm),
                label: Text(l.dkGet)),
        ];
      case _Step.dkKey:
        final cf = _cf;
        final host = _host;
        title = l.cfConnectTitle;
        body = [
          _numbered(1, l.cfMakeKey, [
            OutlinedButton.icon(
                onPressed: () =>
                    PlatformOpen.url(cloudflareTunnelKeyLink().toString()),
                icon: const Icon(Icons.open_in_new, size: OnoteIcon.sm),
                label: Text(l.cfOpen)),
          ]),
          _numbered(2, l.cfPasteKey, [
            TextField(
              controller: _key,
              autofocus: widget.debugStep == null,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              style: OnoteType.mono.copyWith(fontSize: 13),
              decoration: InputDecoration(
                  isDense: true,
                  labelText: l.cfKey,
                  suffixIcon: _checking
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2)))
                      : null),
              onChanged: _dkKeyChanged,
            ),
            if (cf != null && cf.accounts.length > 1) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<CloudflareAccount>(
                initialValue: cf.account,
                isDense: true,
                decoration:
                    InputDecoration(isDense: true, labelText: l.cfAccount),
                items: [
                  for (final a in cf.accounts)
                    DropdownMenuItem(value: a, child: Text(a.name)),
                ],
                onChanged: (a) {
                  setState(() => cf.account = a);
                  _loadZones();
                },
              ),
            ],
            error,
          ]),
          if (cf?.account != null)
            _numbered(3, l.dkPickAddress, [
              if (!_zonesLoaded)
                const SizedBox.shrink()
              else if (_zones.isEmpty)
                Text(l.dkNoZones, style: prose)
              else
                _addressPicker(l, cloudflare: false),
            ]),
          Text(l.dkKeyNote, style: small),
        ];
        actions = [
          TextButton(
              onPressed: () => setState(() {
                    _step = _Step.where;
                    _error = null;
                  }),
              child: Text(l.commonBack)),
          FilledButton(
              onPressed: host == null || _busy ? null : _runDocker,
              child: Text(l.serverSetupFinish)),
        ];
      case _Step.dkWorking:
        final failed = _dkFailed != null;
        title = l.cfWorkingTitle;
        body = [
          _dkLine(DockerStep.docker, l.dkStepDocker),
          _dkLine(DockerStep.download, l.dkStepDownload),
          _dkLine(DockerStep.server, l.dkStepServer),
          _dkLine(DockerStep.tunnel, l.dkStepTunnel),
          _dkLine(DockerStep.ready, l.dkStepReady),
          const SizedBox(height: 10),
          if (!failed) Text(l.cfWorkingNote, style: prose),
          error,
        ];
        actions = [
          if (failed) ...[
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.commonCancel)),
            FilledButton(
                onPressed: _dkFailCode == 'taken' || _dkFailCode == 'no_rights'
                    ? () => setState(() {
                          _dk = null;
                          _dkFailed = null;
                          _error = null;
                          if (_dkFailCode == 'no_rights') {
                            _key.clear();
                            _cf = null;
                          }
                          _step = _Step.dkKey;
                        })
                    : _runDocker,
                child: Text(_dkFailCode == 'taken'
                    ? l.dkChangeAddress
                    : _dkFailCode == 'no_rights'
                        ? l.cfDifferentToken
                        : l.cfTryAgain)),
          ],
        ];
      case _Step.code:
        title = widget.finish ? l.serverFinishTitle : l.serverSetupTitle;
        body = [
          if (!widget.finish) ...[
            Text(l.serverSetupBody, style: prose),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _address,
            enabled: !_busy,
            autofocus: true,
            style: OnoteType.mono.copyWith(fontSize: 13),
            decoration:
                InputDecoration(isDense: true, labelText: l.serverAddress),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            enabled: !_busy,
            style: OnoteType.mono.copyWith(fontSize: 13),
            decoration:
                InputDecoration(isDense: true, labelText: l.serverSetupCode),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _busy ? null : _check(),
          ),
          error,
        ];
        actions = [
          if (!widget.finish && (_built != null || _dkBuilt != null))
            TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _step = _Step.where;
                          _error = null;
                        }),
                child: Text(l.commonBack))
          else
            TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: Text(l.commonCancel)),
          FilledButton(
              onPressed: _busy ||
                      _address.text.trim().isEmpty ||
                      _code.text.trim().isEmpty
                  ? null
                  : _check,
              child: Text(l.commonNext)),
        ];
      case _Step.about:
        title = l.serverSetupAbout;
        body = [
          RadioGroup<ServerKind>(
            groupValue: _kind,
            onChanged: (v) {
              if (v != null && !_busy) setState(() => _kind = v);
            },
            child: Column(children: [
              for (final (k, name, line) in [
                (
                  ServerKind.personal,
                  l.serverKindJustMe,
                  l.serverKindJustMeHint
                ),
                (
                  ServerKind.organisation,
                  l.serverKindOrganisation,
                  l.serverKindOrganisationHint
                ),
              ])
                ChoiceCard<ServerKind>(
                    value: k, selected: _kind == k, title: name, line: line),
            ]),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            enabled: !_busy,
            autofocus: true,
            decoration: InputDecoration(
                isDense: true,
                labelText: l.serverSetupName,
                helperText: l.serverSetupNameHelp,
                helperMaxLines: 3),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _you,
            enabled: !_busy,
            decoration:
                InputDecoration(isDense: true, labelText: l.serverYourName),
            onChanged: (_) => setState(() {}),
          ),
          if (_kind == ServerKind.organisation) ...[
            const SizedBox(height: 16),
            Text(l.serverTogetherTitle,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            RadioGroup<bool>(
              groupValue: _together,
              onChanged: (v) {
                if (v != null && !_busy) setState(() => _together = v);
              },
              child: Column(children: [
                ChoiceCard<bool>(
                    value: false,
                    selected: !_together,
                    title: l.serverApart,
                    line: l.serverApartHint),
                ChoiceCard<bool>(
                    value: true,
                    selected: _together,
                    title: l.serverTogether,
                    line: l.serverTogetherHint),
              ]),
            ),
          ],
          if (!_aboutFirst) ...[
            const SizedBox(height: 12),
            _next(Icons.restore, l.serverRestoreRow, l.serverRestoreRowBody,
                l.serverRestoreButton, _restore),
          ],
          error,
        ];
        actions = [
          TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        // On Cloudflare the app made the address and code.
                        _step = _aboutFirst
                            ? _Step.where
                            : _cf != null
                                ? _Step.cfKey
                                : _Step.code;
                        _error = null;
                      }),
              child: Text(l.commonBack)),
          FilledButton(
              onPressed:
                  _busy || _name.text.trim().isEmpty || _you.text.trim().isEmpty
                      ? null
                      : _aboutFirst
                          ? _whereNext
                          : () => setState(() {
                                _step = _Step.recovery;
                                _error = null;
                              }),
              child: Text(l.commonNext)),
        ];
      case _Step.recovery:
        title = l.serverRecoveryTitle;
        body = [
          Text(l.serverRecoveryBody, style: prose),
          const SizedBox(height: 16),
          // In its own panel, as on the server's page (mockup S1): the one
          // thing on this step that must not be missed.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
                color: context.surfaces.chrome2,
                border: Border.all(color: context.surfaces.border),
                borderRadius: OnoteRadius.mdAll),
            child: SelectableText(_recovery,
                textAlign: TextAlign.center,
                style: OnoteType.mono.copyWith(
                    fontSize: 17,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          Center(
            child: KeepCodeButtons(
                code: _recovery,
                fileName: l.serverRecoveryFile,
                // As the server's own page writes it (`recoveryPanel`).
                text: '${l.serverRecoveryFile}: $_recovery\r\n'
                    '${l.serverAddress}: ${_setup?.origin ?? _address.text}\r\n',
                onSaved: () => setState(() => _saved = true)),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _saved,
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l.serverRecoverySaved,
                style: const TextStyle(fontSize: 13)),
            onChanged: _busy ? null : (v) => setState(() => _saved = v == true),
          ),
          // The server is made by now, so an archive can still go onto it.
          if (_aboutFirst) ...[
            const SizedBox(height: 12),
            _next(Icons.restore, l.serverRestoreRow, l.serverRestoreRowBody,
                l.serverRestoreButton, _restore),
          ],
          error,
        ];
        actions = [
          if (!_aboutFirst)
            TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _step = _Step.about;
                          _error = null;
                        }),
                child: Text(l.commonBack)),
          FilledButton(
              onPressed: _busy || !_saved ? null : _finish,
              child: Text(l.serverSetupFinish)),
        ];
      case _Step.ready:
        // Not only a toast: what to do next, said once (docs/server/15 B4).
        final name = _name.text.trim();
        title = l.serverSetupDone(name.isEmpty ? l.serverHeading : name);
        final joined = _joined;
        body = [
          Row(children: [
            const Icon(Icons.check_circle,
                size: OnoteIcon.md, color: OnoteColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                  _kind == ServerKind.personal
                      ? l.serverReadyJoined
                      : l.serverReadyOrg,
                  style: const TextStyle(fontSize: 13)),
            ),
          ]),
          if (joined != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: OnoteIcon.md + 8),
              child: Row(children: [
                Flexible(
                  child: SelectableText(shownAddress(joined.origin),
                      style: OnoteType.mono.copyWith(
                          fontSize: 12, color: context.surfaces.textSecondary)),
                ),
                const SizedBox(width: 4),
                IconTap(
                    icon: Icons.copy,
                    label: l.commonCopy,
                    onPressed: () => Clipboard.setData(
                        ClipboardData(text: shownAddress(joined.origin)))),
              ]),
            ),
          ],
          if (_dk != null) ...[
            const SizedBox(height: 12),
            Text(l.dkDeviceOn, style: prose),
          ],
          const SizedBox(height: 16),
          // What to do next, each with the button that does it (B4).
          if (_kind == ServerKind.personal)
            _next(Icons.drive_file_move_outline, l.serverReadyMoveTitle,
                l.serverReadyMoveBody, l.serverReadyOpen, () {
              final app = widget.app;
              final nav = Navigator.of(context);
              nav.pop();
              showNotebookManager(nav.context, app, focusId: app.notebookId);
            }),
          if (joined != null)
            _next(Icons.devices_outlined, l.serverReadyDeviceTitle,
                l.serverReadyDeviceBody, l.serversAddDevice, () {
              showOnoteDialog<void>(
                  context: context,
                  builder: (_) =>
                      AddDeviceDialog(origin: joined.origin, ask: joined.ask));
            }),
        ];
        actions = [
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonDone)),
        ];
      case _Step.updated:
        final at = _cf?.origin ?? _dk?.origin;
        final here = at != null &&
            widget.app
                .serverAccounts()
                .any((a) => a.origin == at && a.state == JoinState.approved);
        title = l.serverSetupUpdatedTitle;
        body = [
          Row(children: [
            const Icon(Icons.check_circle,
                size: OnoteIcon.md, color: OnoteColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                  l.serverSetupUpdatedBody(
                      _built?.version ?? _dkBuilt?.version ?? ''),
                  style: const TextStyle(fontSize: 13)),
            ),
          ]),
          if (at != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: OnoteIcon.md + 8),
              child: SelectableText(shownAddress(at),
                  style: OnoteType.mono.copyWith(
                      fontSize: 12, color: context.surfaces.textSecondary)),
            ),
          ],
          if (at != null && !here) ...[
            const SizedBox(height: 12),
            Text(l.serverSetupUpdatedJoin, style: prose),
          ],
        ];
        actions = [
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonDone)),
        ];
    }

    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: body,
          ),
        ),
      ),
      actions: actions,
    );
  }
}
