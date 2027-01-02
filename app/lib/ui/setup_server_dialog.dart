/// **Set up a server**: a new Openote Server, set up from the app (style
/// guide §7j; docs/server/14 §3.5).
///
/// First where the server runs: on Cloudflare, made from here with an access
/// key (docs/server/16), or a server the person already has. Then, in one
/// dialog like Join with a code: the address and the setup code (skipped on
/// Cloudflare, where the app made both), then what the server is (Personal or
/// Organisation), its name and the person's, then the recovery code, shown once. Then this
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

import '../core/bytes.dart' show b64url;
import '../core/platform_open.dart';
import '../l10n/l10n.dart';
import '../l10n/planner_words.dart' show dateIn;
import '../state/app_state.dart';
import '../sync/viewer_bundle.dart';
import '../sync/cloudflare_oauth.dart';
import '../sync/cloudflare_setup.dart';
import '../sync/docker_setup.dart';
import '../sync/docker_tailscale.dart';
import '../sync/pending_server.dart';
import 'recover_server_dialog.dart' show showRecoverServerDialog;
import '../sync/server_account.dart' show JoinState, ServerAccount;
import '../sync/server_carry_on.dart';
import '../sync/server_address.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_setup.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'choice_card.dart';
import 'icon_tap.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'keep_code.dart';
import 'add_device_dialog.dart' show showAddDeviceDialog;
import 'notebook_manager.dart' show showNotebookManager;
import 'onote_dialog.dart';
import 'submit_on_enter.dart';
import 'restore_archive_dialog.dart';
import 'servers_dialog.dart' show ServerErrorNote, shownAddress;

/// [updateName]: Set up again from a server's own window: the Worker of that
/// server (its name, from its address) is updated, and nothing else.
/// [updateHost]: the same for a server on its own domain, whose Worker is
/// found by its address after signing in.
Future<void> showSetupServerDialog(BuildContext context, AppState app,
    {ScaffoldMessengerState? messenger,
    String? updateName,
    String? updateHost,
    PendingServer? resume,
    bool finish = false}) async {
  await showOnoteDialog<void>(
    context: context,
    builder: (_) => SetupServerDialog(
        app: app,
        updateName: updateName,
        updateHost: updateHost,
        finish: finish,
        resume: resume),
  );
}

/// [updated]: Set up a server run again for a Cloudflare server already set
/// up. Its Worker was updated in place (same name, same data and sign-ins),
/// which is how a server from before self-updates gets its new version.
enum _Step {
  where,
  cfKey,
  cfWorking,
  code,
  about,
  recovery,
  ready,
  updated,
  dkCheck,
  dkKey,
  dkTailscale,
  dkWorking
}

enum _Where { cloudflare, docker, own }

/// How a server on Docker is reached from outside.
enum _Through { cloudflare, tailscale }

/// What one step of the window shows.
typedef _StepParts = ({String title, List<Widget> body, List<Widget> actions});

class SetupServerDialog extends StatefulWidget {
  const SetupServerDialog(
      {super.key,
      required this.app,
      this.updateName,
      this.updateHost,
      this.finish = false,
      this.resume,
      this.debugStep,
      this.debugRecovery,
      this.debugRunner = const SystemRunner()});
  final AppState app;

  /// The Worker to update (Set up again on one server); null for a setup that
  /// may make a new one.
  final String? updateName;
  final String? updateHost;

  /// Finish a server that is running and waiting for its setup code (one a
  /// helper started): opens on the address and code, makes nothing new.
  final bool finish;

  /// A setup that stopped part way, carried on from where it stopped.
  final PendingServer? resume;

  /// For the screenshots: open on this step (2, 3 or 4; 5 where, 6 the key
  /// checked, 7 setting up), with this code.
  final int? debugStep;
  final String? debugRecovery;

  /// Runs Docker's command. Replaced in tests.
  final CommandRunner debugRunner;

  @override
  State<SetupServerDialog> createState() => _SetupServerDialogState();
}

class _SetupServerDialogState extends State<SetupServerDialog> {
  final _address = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _you = TextEditingController();

  /// The server's name box: it keeps the caret when the kind is chosen.
  final _nameFocus = FocusNode();

  /// Whether the person has typed in the address box themselves. Until they
  /// have, it follows the server's name; once they have, it is theirs.
  bool _prefixEdited = false;

  /// The first part of the address, from the server's name: cleaned for use
  /// in an address and kept short. Left as it was when the name has nothing
  /// an address can hold, or when the person has typed their own.
  void _followName() {
    if (_prefixEdited) return;
    final s = addressPrefixFromName(_name.text);
    if (s != null) _prefix.text = s;
    _addrProblem = null;
  }

  var _step = _Step.code;
  var _kind = ServerKind.personal;

  /// Whether members of an organisation see each other's work and share links
  /// (Eric, 25 Dec): the careful answer, apart, unless asked for.
  bool _together = false;

  /// A new server asks who it is for before it is made, so nothing is asked
  /// after the slow part. One that already exists (Finish a server) asks
  /// after the address and code, as before.
  bool _aboutFirst = false;
  late String _recovery = widget.debugRecovery ?? newRecoveryCode();
  ServerSetup? _setup;

  /// The new server, once this device has joined it (no account only in the
  /// screenshots).
  ({String origin, ServerAccount? account})? _joined;
  bool _saved = false;

  /// The server updates itself unless the admin turns this off (Eric, 18 Dec).
  bool _busy = false;
  String? _error;
  String? _errorCode;

  /// Set when a stopped setup kept no codes: offers the recovery code.
  String? _lostAddress;

  // Cloudflare (docs/server/16). The key lives only in this field and in the
  // server's own secret: never saved on this device.
  var _where = _Where.cloudflare;

  ({Uint8List module, String version})? _built;
  bool _builtLoaded = false;
  CloudflareSetup? _cf;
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

  // Tailscale, the other way to a Docker server. Nothing is public until the
  // person asks for it, with the address in front of them.
  var _through = _Through.cloudflare;
  TailscaleFunnel? _ts;
  TailscaleStatus? _tsNow;
  Timer? _tsPoll;

  /// The sign-in page was opened; public access was asked for.
  bool _tsOpened = false, _tsAsked = false;

  /// A setup carried on: the person already said yes to this address.
  bool _tsGoOn = false;

  /// The page where public access is allowed.
  String? _tsAllowPage;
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
      10 || 13 => _Step.dkCheck,
      11 => _Step.dkKey,
      12 => _Step.dkWorking,
      15 || 16 || 17 => _Step.dkTailscale,
      18 => _Step.about,
      19 => _Step.ready,
      14 => _Step.about,
      // A new server opens on its questions: who it is for, its name, yours,
      // and where it runs (style guide §7h, 2 January 2027).
      _ => widget.finish ? _Step.code : _Step.about,
    };
    // (For the screenshots, the steps a new server goes through, as in use.)
    if (!widget.finish &&
        !_updating &&
        !const {2, 5, 8}.contains(widget.debugStep)) {
      _aboutFirst = true;
    }
    // The name given on another server here, so it is typed once.
    _you.text = widget.app.serverPersonName;
    if (widget.debugStep == 4 || widget.debugStep == 19) {
      // stays-english: a made-up name for the screenshots
      _name.text = 'Eric’s notebooks';
      _joined = (
        origin: widget.debugStep == 19
            // stays-english: a made-up address for the screenshots
            ? 'https://openote.tail4f2a.ts.net'
            // stays-english: a made-up address for the screenshots
            : 'https://notes.example.workers.dev',
        account: null,
      );
    }
    final back = widget.resume;
    if (back != null) {
      _pendingRec = back;
      _aboutFirst = true;
      _kind = back.personal ? ServerKind.personal : ServerKind.organisation;
      _together = back.together;
      _name.text = back.serverName;
      _you.text = back.adminName;
      _recovery = back.recoveryCode ?? '';
      _saved = back.recoverySaved;
      _step = _Step.cfWorking;
      if (back.via == 'docker') _where = _Where.docker;
      if (back.through == 'tailscale') _through = _Through.tailscale;
    }
    if (widget.debugStep != null && widget.debugStep! >= 5) {
      // stays-english: a made-up version for the screenshots
      _built = (module: Uint8List(0), version: '1.0.0');
      _dkBuilt = (module: Uint8List(0), version: '1.0.0');
      _builtLoaded = true;
      if (widget.debugStep! >= 10 && widget.debugStep! != 14) _debugDocker();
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
          if (_step == _Step.about && _aboutFirst && _pendingRec == null) {
            // Nothing to make here: a server that already exists is finished.
            _aboutFirst = false;
            _step = _Step.code;
          }
        } else if (b == null) {
          _where = _Where.docker;
        }
      });
      if (_pendingRec != null) {
        unawaited(_resume());
        return;
      }
    });
  }

  void _debugDocker() {
    final step = widget.debugStep!;
    _where = _Where.docker;
    if (step >= 15) {
      _through = _Through.tailscale;
      if (step == 18) return;
      _dk = DockerSetup(
          runner: widget.debugRunner,
          module: Uint8List(0),
          directory: Directory.systemTemp)
        ..done.addAll([DockerStep.docker, DockerStep.download]);
      _tsNow = step == 15
          // stays-english: a made-up page for the screenshots
          ? const TailscaleStatus(TailscaleState.signIn, link: 'https://x')
          : TailscaleStatus(TailscaleState.ready,
              // stays-english: a made-up address for the screenshots
              host: 'openote.tail4f2a.ts.net',
              // stays-english: a made-up account for the screenshots
              network: 'alex@example.org',
              ends: DateTime(2027, 7, 1));
      if (step == 17) {
        _tsAsked = true;
        // stays-english: a made-up page for the screenshots
        _tsAllowPage = 'https://x';
      }
      return;
    }
    _dkState = step == 13 ? DockerState.missing : DockerState.off;
    if (step < 11) return;
    // stays-english: a made-up account for the screenshots
    const a = CloudflareAccount('0', 'Alex’s Account');
    _cf = CloudflareSetup(api: CloudflareApi(''), module: Uint8List(0))
      ..accounts = const [a]
      ..account = a
      ..done.add(CloudflareStep.check);
    // stays-english: made-up web addresses for the screenshots
    _zones = const [
      (id: '1', name: 'example.org'),
      (id: '2', name: 'alex.dev')
    ];
    _zone = _zones.first;
    if (step == 12) {
      _dk = DockerSetup(
          runner: widget.debugRunner,
          module: Uint8List(0),
          directory: Directory.systemTemp)
        ..done.addAll([DockerStep.docker, DockerStep.download])
        ..running = DockerStep.server;
    }
  }

  void _debugCloudflare() {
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
  }

  @override
  void dispose() {
    _oauth?.cancel();
    _dkPoll?.cancel();
    _tsPoll?.cancel();
    // Closed before anything was public: the new device is signed out again.
    if (_step == _Step.dkTailscale) unawaited(_leaveTailscale());
    for (final c in [_address, _code, _name, _you, _prefix]) {
      c.dispose();
    }
    _nameFocus.dispose();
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

  // ---- A setup that can be carried on (docs/server/16): the record is kept
  // on this device before the first change is made in the hosting account.

  /// This setup's record, once made (or the one being carried on).
  PendingServer? _pendingRec;
  CarryOn? _carry;
  ServerAccount? _account;

  /// A recovery code that replaced the one made here: shown again, to be
  /// kept, once the device is in.
  bool _afterJoin = false;

  Future<void> _keepPending() async {
    final p = _pendingRec;
    if (p != null) await widget.app.savePendingServer(p);
  }

  /// Makes the record the first time, before Cloudflare is touched.
  Future<void> _startPending(CloudflareSetup cf) async {
    if (_pendingRec != null || _updating || !_aboutFirst) {
      return;
    }
    final setup = b64url(
        List<int>.generate(24, (_) => math.Random.secure().nextInt(256)));
    cf.setupCode = setup;
    await _makePending(
        via: 'cloudflare',
        worker: cf.name,
        accountId: cf.account?.id,
        hostname: cf.hostname,
        zoneId: cf.zoneId,
        setupCode: setup);
  }

  Future<void> _makePending(
      {required String via,
      String through = 'cloudflare',
      required String worker,
      String? accountId,
      String? hostname,
      String? zoneId,
      String? origin,
      String? setupCode}) async {
    _pendingRec = PendingServer(
        id: b64url(
            List<int>.generate(9, (_) => math.Random.secure().nextInt(256))),
        via: via,
        through: through,
        worker: worker,
        accountId: accountId,
        serverName: _name.text.trim(),
        adminName: _you.text.trim(),
        personal: _kind == ServerKind.personal,
        together: _kind == ServerKind.organisation && _together,
        origin: origin,
        hostname: hostname,
        zoneId: zoneId,
        setupCode: setupCode,
        recoveryCode: _recovery);
    await _keepPending();
  }

  Future<void> _keepRecovery(String code) async {
    _recovery = code;
    final p = _pendingRec;
    if (p != null) {
      p.recoveryCode = code;
      p.recoverySaved = false;
      await _keepPending();
    }
    if (mounted) setState(() => _saved = false);
  }

  Future<void> _finish() => _run(() async {
        final p = _pendingRec;
        if (p != null && !p.recoverySaved) {
          p.recoverySaved = true;
          await _keepPending();
        }
        try {
          if (_account == null) {
            final c = _carry ??= CarryOn(
                address: _address.text,
                setupCode: _code.text.trim().isEmpty ? null : _code.text.trim(),
                recoveryCode: _recovery,
                kind: _kind,
                name: _name.text,
                adminName: _you.text,
                locale: _locale(),
                together: _kind == ServerKind.organisation && _together)
              ..kept = _keepRecovery;
            // This device is the server's first admin: it joins as any device
            // does, with the sign-in code the server made for it.
            final r = await c.run((address, code) => widget.app.joinServer(
                address: address, code: code, name: _you.text.trim()));
            _account = r.joined;
            if (r.newRecoveryCode != null) _afterJoin = true;
          }
          await widget.app.addServerNotebooks(_account!, joined: true);
          if (_afterJoin && !_saved) {
            // The recovery code made here was replaced to get in: the new one
            // is the only way back, so it is shown and kept first.
            if (mounted) setState(() => _step = _Step.recovery);
            return;
          }
          await _complete();
        } on ServerProblem {
          rethrow;
        } on Object catch (e) {
          // A slow or dropped connection: said as that, and trying again
          // carries on from where this stopped.
          debugPrint('[openote/setup] finishing failed: $e');
          throw ServerProblem('offline');
        }
      });

  /// The last step: the server is set up and this device is in.
  Future<void> _complete() async {
    final p = _pendingRec;
    if (p != null) await widget.app.removePendingServer(p.id);
    _pendingRec = null;
    // A new server has a notebook of its own to write in straight away.
    final account = _account;
    if (account != null) {
      await widget.app.ensureStarterNotebook(account);
    }
    if (!mounted) return;
    setState(() {
      _joined = (origin: _account!.origin, account: _account);
      _step = _Step.ready;
    });
    if (_ts != null && _dk != null) unawaited(_followTailscale());
  }

  /// Carries on a setup that stopped: if the server already answers it needs
  /// nothing from Cloudflare; otherwise Cloudflare's key is asked for again.
  Future<void> _resume() async {
    final p = _pendingRec!;
    setState(() {
      _busy = false;
      _error = null;
      _cfFailed = null;
    });
    final origin = p.origin;
    if (origin != null) {
      final probe = CloudflareApi('');
      Map? about;
      try {
        about = await probe.discover(origin);
      } finally {
        probe.close();
      }
      if (about != null && about['state'] is String) {
        _address.text = origin;
        _code.text = p.setupCode ?? '';
        if (p.recoveryCode == null) {
          // Nothing to carry on with, said plainly.
          if (mounted) {
            setState(() {
              _step = _Step.where;
              _error = L.of(context).serverNotFinishedLost;
              _lostAddress = origin;
            });
          }
          return;
        }
        await _afterCloudflare(p);
        return;
      }
    }
    if (p.via == 'docker') {
      await _resumeDocker(p);
      return;
    }
    // Carried on by signing in again: nothing was kept.
    if (mounted) setState(() => _step = _Step.cfKey);
  }

  /// On to the recovery code if it is not yet kept, or straight to joining.
  Future<void> _afterCloudflare(PendingServer p) async {
    if (!mounted) return;
    if (p.recoverySaved) {
      setState(() => _step = _Step.cfWorking);
      await _finish();
    } else {
      setState(() => _step = _Step.recovery);
    }
  }

  String _cfText(L l, CloudflareProblem e) {
    final text = switch (e.code) {
      'bad_name' => l.cfErrNameBad,
      'bad_key' => l.cfErrSignInEnded,
      'no_rights' => l.cfErrNoRightsSignIn,
      'no_account' => l.cfErrNoAccount,
      'taken' => l.cfErrTaken(_cf?.name ?? 'openote'),
      'address_taken' => l.addrTakenTry(
          addressHost('${finishAddressPrefix(_prefix.text)}-2', _zone?.name) ??
              ''),
      'not_ready' => l.cfErrNotReady,
      'offline' => l.cfErrOffline,
      'newer' => l.cfErrNewer,
      _ => l.cfErrRefused,
    };
    // Cloudflare's own words, so a refusal can be told from another.
    final said = e.said;
    return said == null ? text : '$text\n${l.cfSignInSaid(said)}';
  }

  CloudflareOAuth? _oauth;

  /// A token an earlier version saved was removed when this opened: said once.
  late final bool _forgotToken = CloudflareTokenStore.forgetSaved();

  /// Sign in to Cloudflare in the browser, then carry on as with a key.
  Future<void> _signInCloudflare({bool docker = false}) async {
    final l = L.of(context);
    final oauth = _oauth = CloudflareOAuth();
    setState(() {
      _error = null;
      _checking = true;
    });
    try {
      final need = docker
          ? kCloudflareDockerScopes
          : _updating
              ? kCloudflareUpdateScopes
              : kCloudflareSetupScopes;
      // A sign-in kept on this device is used without asking; an ended one
      // is simply asked for again.
      CloudflareGrant? grant;
      try {
        grant = await CloudflareSession(oauth: oauth).quiet(need);
      } on CloudflareSignInException {
        grant = null;
      }
      if (grant == null) {
        grant = await oauth.signIn(scopes: need, words: (
          done: l.graphPageSignedIn,
          failed: l.graphPageFailed,
          doneBody: l.graphPageBack,
          failedBody: l.graphPageClose,
          open: l.signInPageOpen
        ));
        // Only the operating system's password storage; none, none kept.
        await CloudflareSession.remember(grant);
        if (mounted) setState(() {});
      }
      if (docker) {
        await _dkCheckKey(grant.accessToken);
      } else {
        await _checkKey(grant.accessToken);
      }
      // An update has nothing more to ask when the account is plain: it goes
      // on by itself.
      if (mounted &&
          !docker &&
          _updating &&
          _cf?.account != null &&
          _step == _Step.cfKey) {
        unawaited(_afterKey());
      }
    } on CloudflareSignInException catch (e) {
      if (mounted && e.problem != CloudflareSignInProblem.unfinished) {
        final said = e.details;
        setState(() => _error = e.problem == CloudflareSignInProblem.offline
            ? l.cfErrOffline
            : e.problem == CloudflareSignInProblem.noBrowser
                ? l.cfErrNoBrowser
                : said == null || said.isEmpty
                    ? l.cfErrRefused
                    : '${l.cfErrRefused}\n${l.cfSignInSaid(said)}');
      }
    } finally {
      if (identical(_oauth, oauth)) _oauth = null;
      if (mounted) setState(() => _checking = false);
    }
  }

  /// Forget the sign-in here and end it at Cloudflare; the next one asks again.
  Future<void> _signOutCloudflare() async {
    setState(() => _checking = true);
    await CloudflareSession().signOut();
    if (!mounted) return;
    setState(() {
      _cf = null;
      _error = null;
      _checking = false;
    });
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
      // The sign-in is used for this setup and thrown away.
      if (mounted) {
        setState(() => _cf = cf);
        final back = _pendingRec;
        if (back != null && widget.resume != null) {
          // Carrying a setup on: the same Worker, address and codes as before.
          cf
            ..name = back.worker
            ..hostname = back.hostname
            ..zoneId = back.zoneId
            ..mustBeNew = false
            ..setupCode = back.setupCode;
          if (back.accountId != null) {
            for (final a in cf.accounts) {
              if (a.id == back.accountId) cf.account = a;
            }
          }
          unawaited(_runCloudflare());
          return;
        }
        if (cf.account != null) _loadZones(cloudflare: true);
      }
    } on CloudflareProblem catch (e) {
      if (mounted) {
        setState(() => _error = _cfText(L.of(context), e));
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  /// Whether this is an update of a server that is there, not a new one.
  bool get _updating => widget.updateName != null || widget.updateHost != null;

  /// After the token: the address is checked and the server made.
  String? _addrProblem;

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
    // Updating a server from its own page: the Worker is the one at its
    // address, found here, and nothing new is made.
    final host = widget.updateHost;
    if (host != null) {
      String? owner;
      try {
        owner = await cf.api.workerOfHost(cf.account!.id, host);
      } on CloudflareProblem catch (e) {
        if (mounted) setState(() => _error = _cfText(L.of(context), e));
        return;
      }
      if (!mounted) return;
      if (owner == null || !cf.servers.contains(owner)) {
        setState(() => _error = L.of(context).cfErrNotFoundHere);
        return;
      }
      cf
        ..name = owner
        ..hostname = null
        ..zoneId = null
        ..mustBeNew = false;
      return _runCloudflare();
    }
    // Setup always makes a new server, at the address typed: used exactly, or
    // refused here beside the box with a free one to try. Nothing in the
    // account is ever replaced.
    final prefix = finishAddressPrefix(_prefix.text);
    try {
      final plan = await cf.planNew(prefix, zone: _zone);
      cf
        ..name = plan.name
        ..hostname = plan.hostname
        ..zoneId = plan.zoneId
        ..mustBeNew = true;
    } on CloudflareProblem catch (e) {
      if (!mounted) return;
      final l = L.of(context);
      setState(() {
        if (e.code == 'name_taken') {
          _addrProblem = l.addrNameTakenTry(prefix, e.suggestion ?? '');
        } else if (e.code == 'address_taken') {
          _addrProblem = e.suggestion == null
              ? l.addrTakenNoneFree
              : l.addrTakenTry(e.suggestion!);
        } else {
          _error = _cfText(l, e);
        }
      });
      return;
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
        // Never finish without it quietly: the person chooses to go on, or
        // tries again (the setup stops here before anything is uploaded).
        if (cf.viewer == null) {
          final l = L.of(context);
          final goOn = await confirmAction(context,
              title: l.viewerMissingTitle,
              body: devViewerCommand() == null
                  ? l.viewerMissingBody
                  // stays-english: for developers, never translated
                  : '${l.viewerMissingBody}\n\nThis is a development build. In the Openote folder, run ${devViewerCommand()} to build the viewer and start the app again.',
              confirm: l.viewerMissingGoOn);
          if (!goOn) {
            if (mounted) {
              setState(() {
                _cfFailed = CloudflareStep.ready;
                _error = l.viewerMissingTitle;
              });
            }
            return;
          }
        }
      }
      // Kept on this device before the first change in the account, so
      // nothing that goes wrong after this can lose the server.
      await _startPending(cf);
      await cf.run(onStep: (_) {
        final p = _pendingRec;
        if (cf.origin != null && p != null && p.origin != cf.origin) {
          p.origin = cf.origin;
          unawaited(_keepPending());
        }
        if (mounted) setState(() {});
      });
      final rec = _pendingRec;
      if (rec != null && cf.origin != null && rec.origin != cf.origin) {
        rec.origin = cf.origin;
        await _keepPending();
      }
      if (rec != null && !cf.waitingForSetup) {
        // Already set up: by an earlier try of this very setup, whose
        // answer was lost. Carried on with the recovery code.
        _address.text = cf.origin!;
        _code.text = cf.setupCode ?? rec.setupCode ?? '';
        await _afterCloudflare(rec);
        return;
      }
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
        runner: widget.debugRunner,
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
        if (_through == _Through.tailscale) {
          unawaited(_startTailscale());
        } else {
          setState(() => _step = _Step.dkKey);
        }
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
      'not_open' => l.tsErrOpen,
      'no_docker' || 'docker_off' => l.dkErrOff,
      _ => l.dkErrRun,
    };
  }

  // ---- Tailscale (docs/server/24)

  /// Whether a server answers at [o], asked with no key.
  static Future<Map?> _answers(String o) async {
    final probe = CloudflareApi('');
    try {
      return await probe.discover(o);
    } finally {
      probe.close();
    }
  }

  /// Whether [host] can be looked up yet, asked of public DNS with no key.
  static Future<bool> _lookedUp(String host) async {
    final probe = CloudflareApi('');
    try {
      return await probe.addressKnown(host);
    } finally {
      probe.close();
    }
  }

  /// Gets Tailscale's program running beside where the server will be, then
  /// follows what it says. Nothing is public by this.
  Future<void> _startTailscale({PendingServer? resume}) async {
    _tsPoll?.cancel();
    setState(() {
      _step = _Step.dkTailscale;
      _tsNow = null;
      _tsOpened = false;
      _tsAsked = false;
      _tsGoOn = resume != null;
      _tsAllowPage = null;
      _dkFailed = null;
      _error = null;
    });
    final way = _ts ??= TailscaleFunnel();
    try {
      final dk = _dk ??= DockerSetup(
          runner: widget.debugRunner,
          module: _dkBuilt!.module,
          version: _dkBuilt!.version,
          directory: await _dkFolder(),
          // Its own name: a server reached through Cloudflare on this device
          // is another server, and is never touched.
          name: resume?.worker ?? 'openote-tailscale',
          wayIn: way,
          // Tailscale says a new name can take ten minutes.
          knownWait: const Duration(minutes: 2),
          readyWait: const Duration(minutes: 10),
          known: _lookedUp,
          discover: _answers);
      await dk.run(
          until: DockerStep.download,
          onStep: (_) {
            if (mounted) setState(() {});
          });
      if (!_onTailscale) return;
      await way.start(dk);
      if (!_onTailscale) {
        await _leaveTailscale();
        return;
      }
      await _followTailscale();
    } on DockerProblem catch (e) {
      if (mounted) {
        setState(() {
          _dkFailed = DockerStep.download;
          _error = _dkText(L.of(context), e);
        });
      }
    }
  }

  bool get _onTailscale => mounted && _step == _Step.dkTailscale;

  Future<void> _followTailscale() async {
    final dk = _dk;
    if (dk == null) return;
    final now = await _ts!.status(dk);
    if (!mounted || !identical(dk, _dk)) return;
    if (_step == _Step.ready) {
      // The reminder goes once the sign-in no longer runs out.
      if (now.state == TailscaleState.ready) setState(() => _tsNow = now);
    } else if (_step == _Step.dkTailscale) {
      setState(() => _tsNow = now);
      if ((_tsAsked || _tsGoOn) && now.mayOpen) {
        await _openTailscale();
        return;
      }
    } else {
      return;
    }
    _tsPoll = Timer(const Duration(seconds: 2), _followTailscale);
  }

  /// The person asked for the address to be public. Where their network has
  /// not allowed that yet, Tailscale's own page to allow it is opened.
  Future<void> _makePublic() async {
    setState(() {
      _tsAsked = true;
      _error = null;
    });
    if (_tsNow?.mayOpen ?? false) {
      _tsPoll?.cancel();
      await _openTailscale();
      return;
    }
    final page = await _ts!.permissionPage(_dk!);
    if (!_onTailscale || (_tsNow?.mayOpen ?? false)) return;
    if (page == null) {
      setState(() {
        _tsAsked = false;
        _error = L.of(context).tsErrNoPage;
      });
      return;
    }
    setState(() => _tsAllowPage = page);
    await PlatformOpen.url(page);
  }

  Future<void> _openTailscale() async {
    final host = _tsNow!.host;
    _dk!.hostname = host;
    final p = _pendingRec;
    if (p != null) {
      p.origin = 'https://$host';
      await _keepPending();
      if (!_onTailscale) return;
    }
    await _runDocker();
  }

  /// Signs the new device out of Tailscale again, unless a server made
  /// earlier is being reached through it.
  Future<void> _leaveTailscale() async {
    final dk = _dk, way = _ts;
    _dk = null;
    if (dk == null || way == null) return;
    if (_pendingRec != null || await dk.labelOf(dk.serverName) != null) return;
    await way.leave(dk);
  }

  Future<void> _backFromTailscale({bool again = false}) async {
    _tsPoll?.cancel();
    setState(() {
      _error = null;
      _tsNow = null;
      if (!again) _step = _Step.about;
    });
    await _leaveTailscale();
    if (!mounted) return;
    if (again) await _startTailscale();
  }

  /// Tailscale: signing in, then what becomes public and the button for it.
  _StepParts _dkTailscaleStep(L l) {
    final prose = _prose(context);
    final small = _small(context);
    final s = context.surfaces;
    final now = _tsNow;
    final host = now?.host;
    final signedIn = now?.state == TailscaleState.ready && host != null;
    final device = host?.split('.').first ?? _ts?.device ?? 'openote';
    final body = <Widget>[
      if (now == null || now.state == TailscaleState.starting) ...[
        if (!signedIn) Text(l.tsBody, style: prose),
        const SizedBox(height: 8),
        _progressLine(false, _dkFailed != null, _dkFailed == null, l.tsGetting),
      ] else if (now.state == TailscaleState.signIn) ...[
        Text(l.tsBody, style: prose),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
              onPressed: now.link == null
                  ? null
                  : () {
                      setState(() => _tsOpened = true);
                      PlatformOpen.url(now.link!);
                    },
              child: Text(l.tsSignIn)),
        ),
        if (_tsOpened || now.link == null) ...[
          const SizedBox(height: 8),
          _progressLine(false, false, true, l.tsWaiting),
        ],
      ] else if (now.state == TailscaleState.approval) ...[
        Text(l.tsApproval(device), style: prose),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
              onPressed: () => PlatformOpen.url(tailscaleDevicesPage),
              child: Text(l.tsOpen)),
        ),
      ] else if (signedIn) ...[
        Row(children: [
          Icon(Icons.check_circle, size: OnoteIcon.sm, color: s.success),
          const SizedBox(width: 6),
          Expanded(
            // stays-english: a company's name
            child: Text(l.tsSignedIn(now.network ?? 'Tailscale'),
                style: OnoteType.small.copyWith(color: s.success)),
          ),
          TextButton(
              onPressed:
                  _tsAsked ? null : () => _backFromTailscale(again: true),
              child: Text(l.cfSignOut)),
        ]),
        const SizedBox(height: 12),
        Text(l.tsPublicTitle, style: OnoteType.uiStrong),
        const SizedBox(height: 6),
        // stays-english: an address
        SelectableText('https://$host',
            style: OnoteType.mono.copyWith(fontSize: 13)),
        const SizedBox(height: 6),
        Text(l.tsPublicBody, style: prose),
        if (_tsAsked && _error == null) ...[
          const SizedBox(height: 12),
          if (_tsAllowPage != null) Text(l.tsAllow, style: prose),
          _progressLine(false, false, true, l.tsWaiting),
          if (_tsAllowPage case final page?)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                  onPressed: () => PlatformOpen.url(page),
                  child: Text(l.tsOpen)),
            ),
        ],
      ],
      _errorNote(),
      const SizedBox(height: 12),
      Text(l.tsPlan, style: small),
    ];
    final actions = <Widget>[
      TextButton(onPressed: _backFromTailscale, child: Text(l.commonBack)),
      if (_dkFailed != null)
        FilledButton(onPressed: _startTailscale, child: Text(l.cfTryAgain))
      else if (signedIn)
        FilledButton(
            onPressed: _tsAsked ? null : _makePublic,
            child: Text(l.tsMakePublic)),
    ];
    return (title: l.tsTitle, body: body, actions: actions);
  }

  Future<void> _dkCheckKey(String key) async {
    final cf = CloudflareSetup(
        api: CloudflareApi(key), module: Uint8List(0), name: 'openote');
    setState(() => _checking = true);
    try {
      await cf.checkKey();
      if (!mounted) return;
      setState(() => _cf = cf);
      if (cf.account != null) await _loadZones();
    } on CloudflareProblem catch (e) {
      if (mounted) setState(() => _error = _cfText(L.of(context), e));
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

  Future<DockerSetup> _newDocker() async {
    final cf = _cf!;
    return DockerSetup(
        runner: widget.debugRunner,
        module: _dkBuilt!.module,
        version: _dkBuilt!.version,
        directory: await _dkFolder(),
        api: cf.api,
        account: cf.account!.id,
        zoneId: _zone!.id,
        hostname: _host);
  }

  /// Carries a Docker setup on: the same container, tunnel and address, with
  /// the key if this device still has it (without one, only what is already
  /// made is used again).
  Future<void> _resumeDocker(PendingServer p) async {
    if (p.through == 'tailscale') {
      await _startTailscale(resume: p);
      return;
    }
    if (mounted) setState(() => _step = _Step.dkWorking);
    // Nothing is kept to sign in with: only what is already made is used.
    _dk = DockerSetup(
        runner: widget.debugRunner,
        module: _dkBuilt!.module,
        version: _dkBuilt!.version,
        directory: await _dkFolder(),
        name: p.worker,
        account: p.accountId,
        zoneId: p.zoneId,
        hostname: p.hostname,
        discover: _answers);
    await _runDocker();
  }

  /// Runs (or carries on) the setup on Docker, then goes on to the steps
  /// every server has, with the address and setup code filled in.
  Future<void> _runDocker() async {
    final dk = _dk ??= await _newDocker();
    if (!mounted) return;
    setState(() {
      _step = _Step.dkWorking;
      _dkFailed = null;
      _error = null;
    });
    try {
      // Kept on this device before the first change (the address is known
      // up front on Docker), like the Cloudflare setup.
      if (_pendingRec == null && !_updating && _aboutFirst) {
        await _makePending(
            via: 'docker',
            through: _through.name,
            worker: dk.name,
            accountId: dk.account,
            hostname: dk.hostname,
            zoneId: dk.zoneId,
            origin: dk.hostname == null ? null : 'https://${dk.hostname}');
      }
      Future<void> keepCode() async {
        final p = _pendingRec;
        if (p != null && dk.setupCode != null && p.setupCode != dk.setupCode) {
          p.setupCode = dk.setupCode;
          await _keepPending();
        }
      }

      try {
        await dk.run(onStep: (_) {
          unawaited(keepCode());
          if (mounted) setState(() {});
        });
      } finally {
        await keepCode();
      }
      final rec = _pendingRec;
      if (rec != null && !dk.waitingForSetup) {
        // Already set up: by an earlier try of this very setup. Carried on
        // with the recovery code.
        _address.text = dk.origin!;
        _code.text = dk.setupCode ?? rec.setupCode ?? '';
        await _afterCloudflare(rec);
        return;
      }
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
    final small = OnoteType.small.copyWith(color: s.textSecondary);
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
            errorText: prefix.isEmpty || ok ? _addrProblem : l.addrErrBad),
        onChanged: (_) => setState(() {
          _prefixEdited = true;
          _addrProblem = null;
        }),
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
      _cf = null;
      _zones = const [];
      _zone = null;
      _dk = null;
      _dockerCheck();
    } else {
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
            Text(title, style: OnoteType.uiStrong),
            Text(body, style: OnoteType.small.copyWith(color: s.textSecondary)),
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
              style: OnoteType.caption.copyWith(color: s.textSecondary)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(heading, style: OnoteType.uiStrong),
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
        ? Icon(Icons.check_circle,
            size: OnoteIcon.sm, color: context.surfaces.success)
        : failed
            ? Icon(Icons.error_outline,
                size: OnoteIcon.sm, color: context.surfaces.danger)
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
              style: OnoteType.ui.copyWith(
                  color: done || running || failed
                      ? s.textPrimary
                      : s.textSecondary)),
        ),
      ]),
    );
  }

  TextStyle _prose(BuildContext context) => OnoteType.ui
      .copyWith(height: 1.45, color: context.surfaces.textSecondary);

  TextStyle _small(BuildContext context) => OnoteType.caption
      .copyWith(height: 1.45, color: context.surfaces.textDisabled);

  /// What went wrong, under the fields.
  Widget _errorNote() => ServerErrorNote(
        app: widget.app,
        error: _error,
        code: _errorCode,
        address: _address.text,
        busy: _busy,
        onForgot: () => setState(() {
          _error = null;
          _errorCode = null;
        }),
      );

  /// Which account, when the token reaches more than one.
  List<Widget> _accountChoice(L l, {required bool cloudflare}) {
    final cf = _cf;
    if (cf == null || cf.accounts.length < 2) return const [];
    return [
      const SizedBox(height: 12),
      DropdownButtonFormField<CloudflareAccount>(
        initialValue: cf.account,
        isDense: true,
        decoration: InputDecoration(isDense: true, labelText: l.cfAccount),
        items: [
          for (final a in cf.accounts)
            DropdownMenuItem(value: a, child: Text(a.name)),
        ],
        onChanged: (a) {
          setState(() => cf.account = a);
          _loadZones(cloudflare: cloudflare);
        },
      ),
    ];
  }

  /// Where the server runs.
  _StepParts _whereStep(L l) {
    final prose = _prose(context);
    final small = _small(context);
    final title = l.serverSetupTitle;
    final body = <Widget>[
      Text(l.serverWhereBody, style: prose),
      const SizedBox(height: 16),
      if (_lostAddress != null) ...[
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
              onPressed: () {
                final nav = Navigator.of(context);
                final address = _lostAddress;
                nav.pop();
                showRecoverServerDialog(nav.context, widget.app,
                    address: address);
              },
              child: Text(l.serversRecoverCodeTitle)),
        ),
        const SizedBox(height: 16),
      ],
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
    final actions = <Widget>[
      TextButton(
          onPressed: () => Navigator.pop(context), child: Text(l.commonCancel)),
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
    return (title: title, body: body, actions: actions);
  }

  /// Cloudflare: the token, the account and the address.
  _StepParts _cfKeyStep(L l) {
    final prose = _prose(context);
    final small = _small(context);
    final cf = _cf;
    final title = l.cfConnectTitle;
    final body = <Widget>[
      if (_forgotToken) ...[
        Text(l.cfTokenForgotten, style: small),
        const SizedBox(height: 12),
      ],
      Text(l.cfSignInBody, style: prose),
      const SizedBox(height: 8),
      if (cf?.account == null)
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
              onPressed: _checking ? null : _signInCloudflare,
              child: Text(l.cfSignIn)),
        )
      else
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(children: [
            Icon(Icons.check_circle,
                size: OnoteIcon.sm, color: context.surfaces.success),
            const SizedBox(width: 6),
            Expanded(
              child: Text(l.cfKeyWorks(cf!.account!.name),
                  style: OnoteType.small
                      .copyWith(color: context.surfaces.success)),
            ),
            if (CloudflareSession.remembered)
              TextButton(
                  onPressed: _checking ? null : _signOutCloudflare,
                  child: Text(l.cfSignOut)),
          ]),
        ),
      if (_checking) ...[
        const SizedBox(height: 8),
        const WorkingRing(size: 14),
      ],
      ..._accountChoice(l, cloudflare: true),
      _errorNote(),
      const SizedBox(height: 12),
      if (cf?.account != null && _zonesLoaded && !_updating)
        _numbered(1, l.dkPickAddress, [_addressPicker(l, cloudflare: true)]),
      Text(l.cfFree, style: small),
    ];
    final actions = <Widget>[
      TextButton(
          onPressed: () => setState(() {
                _step = _Step.about;
                _error = null;
              }),
          child: Text(l.commonBack)),
      FilledButton(
          onPressed:
              cf?.account == null || _busy || (!_updating && _cfAddress == null)
                  ? null
                  : _afterKey,
          child: Text(l.serverSetupFinish)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Cloudflare: setting it up, a line for each thing done.
  _StepParts _cfWorkingStep(L l) {
    final prose = _prose(context);
    final failed = _cfFailed != null;
    final title = l.cfWorkingTitle;
    final body = <Widget>[
      _cfLine(CloudflareStep.check, l.cfStepCheckSignIn),
      _cfLine(CloudflareStep.name, l.cfStepName),
      _cfLine(CloudflareStep.upload, l.cfStepUpload(_built!.version)),
      _cfLine(CloudflareStep.address, l.cfStepAddress),
      _cfLine(CloudflareStep.ready, l.cfStepReady),
      const SizedBox(height: 10),
      if (!failed) Text(l.cfWorkingNote, style: prose),
      _errorNote(),
    ];
    // Nothing to close while it runs: a step half done is carried on by
    // Try again, and nothing is deleted on failure (plan 16 §2).
    final actions = <Widget>[
      if (failed) ...[
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(onPressed: _runCloudflare, child: Text(l.cfTryAgain)),
      ],
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Docker: whether it is here and running.
  _StepParts _dkCheckStep(L l) {
    final prose = _prose(context);
    final title = l.dkTitle;
    final state = _dkState;
    final found = state != null && state != DockerState.missing;
    final body = <Widget>[
      Text(
          state == DockerState.off
              ? l.dkStarting
              : state == DockerState.missing
                  ? l.dkMissing
                  : l.dkLooking,
          style: prose),
      const SizedBox(height: 12),
      _progressLine(
          found, false, state == null, found ? l.dkFoundLine : l.dkLookingLine),
      _progressLine(false, false, found, l.dkRunningLine),
    ];
    final actions = <Widget>[
      TextButton(
          onPressed: () {
            _dkPoll?.cancel();
            setState(() => _step = _Step.about);
          },
          child: Text(l.commonBack)),
      if (state == DockerState.missing)
        FilledButton.icon(
            onPressed: () => PlatformOpen.url(
                'https://www.docker.com/products/docker-desktop/'),
            icon: const Icon(Icons.open_in_new, size: OnoteIcon.sm),
            label: Text(l.dkGet)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Docker: the token and the address the server gets.
  _StepParts _dkKeyStep(L l) {
    final prose = _prose(context);
    final small = _small(context);
    final cf = _cf;
    final host = _host;
    final title = l.cfConnectTitle;
    final body = <Widget>[
      if (_forgotToken) ...[
        Text(l.cfTokenForgotten, style: small),
        const SizedBox(height: 12),
      ],
      Text(l.cfSignInBody, style: prose),
      const SizedBox(height: 8),
      if (cf?.account == null)
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
              onPressed:
                  _checking ? null : () => _signInCloudflare(docker: true),
              child: Text(l.cfSignIn)),
        )
      else
        Row(children: [
          Icon(Icons.check_circle,
              size: OnoteIcon.sm, color: context.surfaces.success),
          const SizedBox(width: 6),
          Expanded(
            child: Text(l.cfKeyWorks(cf!.account!.name),
                style:
                    OnoteType.small.copyWith(color: context.surfaces.success)),
          ),
          if (CloudflareSession.remembered)
            TextButton(
                onPressed: _checking ? null : _signOutCloudflare,
                child: Text(l.cfSignOut)),
        ]),
      if (_checking) ...[
        const SizedBox(height: 8),
        const WorkingRing(size: 14),
      ],
      ..._accountChoice(l, cloudflare: false),
      _errorNote(),
      const SizedBox(height: 12),
      if (cf?.account != null)
        _numbered(1, l.dkPickAddress, [
          if (!_zonesLoaded)
            const SizedBox.shrink()
          else if (_zones.isEmpty)
            Text(l.dkNoZones, style: prose)
          else
            _addressPicker(l, cloudflare: false),
        ]),
    ];
    final actions = <Widget>[
      TextButton(
          onPressed: () => setState(() {
                _step = _Step.about;
                _error = null;
              }),
          child: Text(l.commonBack)),
      FilledButton(
          onPressed: host == null || _busy ? null : _runDocker,
          child: Text(l.serverSetupFinish)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Docker: setting it up, a line for each thing done.
  _StepParts _dkWorkingStep(L l) {
    final prose = _prose(context);
    final failed = _dkFailed != null;
    final cloudflare = _through == _Through.cloudflare;
    final title = l.cfWorkingTitle;
    final body = <Widget>[
      _dkLine(DockerStep.docker, l.dkStepDocker),
      _dkLine(DockerStep.download, l.dkStepDownload),
      _dkLine(DockerStep.server, l.dkStepServer),
      _dkLine(DockerStep.tunnel, l.dkStepTunnel),
      _dkLine(DockerStep.ready, l.dkStepReady),
      const SizedBox(height: 10),
      if (!failed)
        Text(
            cloudflare ? l.cfWorkingNote : l.tsWorkingNote,
            style: prose),
      _errorNote(),
    ];
    final actions = <Widget>[
      if (failed) ...[
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: cloudflare &&
                    (_dkFailCode == 'taken' || _dkFailCode == 'no_rights')
                ? () => setState(() {
                      _dk = null;
                      _dkFailed = null;
                      _error = null;
                      if (_dkFailCode == 'no_rights') {
                        _cf = null;
                      }
                      _step = _Step.dkKey;
                    })
                : _runDocker,
            child: Text(cloudflare && _dkFailCode == 'taken'
                ? l.dkChangeAddress
                : _dkFailCode == 'no_rights'
                    ? l.cfDifferentToken
                    : l.cfTryAgain)),
      ],
    ];
    return (title: title, body: body, actions: actions);
  }

  /// A server that is already running: its address and setup code.
  _StepParts _codeStep(L l) {
    final prose = _prose(context);
    final title = widget.finish ? l.serverFinishTitle : l.serverSetupTitle;
    final body = <Widget>[
      if (!widget.finish) ...[
        Text(l.serverSetupBody, style: prose),
        const SizedBox(height: 16),
      ],
      TextField(
        controller: _address,
        enabled: !_busy,
        autofocus: true,
        style: OnoteType.mono.copyWith(fontSize: 13),
        decoration: InputDecoration(isDense: true, labelText: l.serverAddress),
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
      _errorNote(),
    ];
    final actions = <Widget>[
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
          onPressed:
              _busy || _address.text.trim().isEmpty || _code.text.trim().isEmpty
                  ? null
                  : _check,
          child: Text(l.commonNext)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Who the server is for, its name and the person's.
  /// Where it runs, a quiet choice on the first screen: Cloudflare unless
  /// the person says their own device. Only when this build can make both.
  List<Widget> _whereChoice(L l) => [
        if (_built != null)
          ..._chips<_Where>(
              l.serverRunsOn,
              const [
                // stays-english: a company's name
                (_Where.cloudflare, 'Cloudflare'),
                // stays-english: a program's name
                (_Where.docker, 'Docker'),
              ],
              _where,
              (w) => _where = w,
              _where == _Where.docker
                  ? l.serverWhereDockerHint
                  : l.serverWhereCloudflareHint),
        if (_where == _Where.docker)
          ..._chips<_Through>(
              l.dkThrough,
              const [
                // stays-english: a company's name
                (_Through.cloudflare, 'Cloudflare'),
                // stays-english: a company's name
                (_Through.tailscale, 'Tailscale'),
              ],
              _through,
              (t) => _through = t,
              _through == _Through.tailscale
                  ? l.dkThroughTailscaleHint
                  : l.dkThroughCloudflareHint),
      ];

  /// A heading, its choices as chips, and a line about the one chosen.
  List<Widget> _chips<T>(String heading, List<(T, String)> options, T chosen,
          void Function(T) choose, String hint) =>
      [
        const SizedBox(height: 16),
        Text(heading, style: OnoteType.uiStrong),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: [
          for (final (v, name) in options)
            ChoiceChip(
              label: Text(name),
              selected: chosen == v,
              onSelected: _busy ? null : (_) => setState(() => choose(v)),
            ),
        ]),
        const SizedBox(height: 4),
        Text(hint, style: _small(context)),
      ];

  /// How far along a new server is: a thin bar of steps over the window's
  /// words, five on Cloudflare and six on Docker. Left out of what is not a
  /// new server (finishing one, updating one).
  Widget? _stepBar() {
    if (!_aboutFirst || _updating) return null;
    final docker = _where == _Where.docker;
    final at = switch (_step) {
      _Step.about => 1,
      _Step.cfKey => 2,
      _Step.dkCheck => 2,
      _Step.dkKey => 3,
      _Step.dkTailscale => 3,
      _Step.cfWorking => 3,
      _Step.dkWorking => 4,
      _Step.recovery => docker ? 5 : 4,
      _Step.ready => docker ? 6 : 5,
      _ => 0,
    };
    if (at == 0) return null;
    final total = docker ? 6 : 5;
    final s = context.surfaces;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        for (var i = 1; i <= total; i++)
          Expanded(
            child: Container(
              height: 3,
              margin: EdgeInsets.only(right: i == total ? 0 : 4),
              decoration: BoxDecoration(
                  color: i <= at ? Theme.of(context).colorScheme.primary : s.border,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
      ]),
    );
  }

  _StepParts _aboutStep(L l) {
    final title = _aboutFirst ? l.serverSetupTitle : l.serverSetupAbout;
    final body = <Widget>[
      RadioGroup<ServerKind>(
        groupValue: _kind,
        onChanged: (v) {
          if (v == null || _busy) return;
          setState(() => _kind = v);
          // The choice takes the focus; the caret goes back to the name.
          _nameFocus.requestFocus();
        },
        child: Column(children: [
          for (final (k, name, line) in [
            (
              ServerKind.personal,
              l.serverKindPersonal,
              l.serverKindPersonalHint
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
        focusNode: _nameFocus,
        enabled: !_busy,
        autofocus: true,
        decoration: InputDecoration(
            isDense: true,
            labelText: l.serverSetupName,
            helperText: l.serverSetupNameHelp),
        onChanged: (_) => setState(_followName),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _you,
        enabled: !_busy,
        decoration: InputDecoration(isDense: true, labelText: l.serverYourName),
        onChanged: (_) => setState(() {}),
      ),
      if (_kind == ServerKind.organisation) ...[
        const SizedBox(height: 16),
        Text(l.serverTogetherTitle, style: OnoteType.uiStrong),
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
      if (_aboutFirst && _dkBuilt != null) ..._whereChoice(l),
      if (_aboutFirst) ...[
        const SizedBox(height: 8),
        Text(l.serverWhereNote, style: _small(context)),
      ],
      if (!_aboutFirst) ...[
        const SizedBox(height: 12),
        _next(Icons.restore, l.serverRestoreRow, l.serverRestoreRowBody,
            l.serverRestoreButton, _restore),
      ],
      _errorNote(),
    ];
    final actions = <Widget>[
      TextButton(
          onPressed: _busy
              ? null
              : _aboutFirst
                  ? () => Navigator.pop(context)
                  : () => setState(() {
                        // On Cloudflare the app made the address and code.
                        _step = _cf != null ? _Step.cfKey : _Step.code;
                        _error = null;
                      }),
          child: Text(_aboutFirst ? l.commonCancel : l.commonBack)),
      FilledButton(
          onPressed: _busy ||
                  (_aboutFirst && !_builtLoaded) ||
                  _name.text.trim().isEmpty ||
                  _you.text.trim().isEmpty
              ? null
                  : _aboutFirst
                      ? _whereNext
                      : () => setState(() {
                            _step = _Step.recovery;
                            _error = null;
                          }),
          child: Text(l.commonNext)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// The recovery file's suggested name: the server's name, then
  /// `-openote-recovery-code`, with anything a file name may not hold taken
  /// out. Without a usable server name, the plain name.
  String _recoveryFileName(L l) {
    final n = _name.text
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ')
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'^[-.]+|[-.]+$'), '');
    if (n.isEmpty) return l.serverRecoveryFile;
    final cut = n.length > 60 ? n.substring(0, 60) : n;
    // stays-english: the suggested name of a file
    return '$cut-openote-recovery-code';
  }

  /// The recovery code, shown once.
  _StepParts _recoveryStep(L l) {
    final prose = _prose(context);
    final title = l.serverRecoveryTitle;
    final body = <Widget>[
      Text(_afterJoin ? l.serverRecoveryNewBody : l.serverRecoveryBody,
          style: prose),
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
                fontSize: 17, letterSpacing: 1.5, fontWeight: FontWeight.w600)),
      ),
      const SizedBox(height: 10),
      Center(
        child: KeepCodeButtons(
            code: _recovery,
            fileName: _recoveryFileName(l),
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
        title: Text(l.serverRecoverySaved, style: OnoteType.ui),
        onChanged: _busy ? null : (v) => setState(() => _saved = v == true),
      ),
      // The server is made by now, so an archive can still go onto it.
      if (_aboutFirst) ...[
        const SizedBox(height: 12),
        _next(Icons.restore, l.serverRestoreRow, l.serverRestoreRowBody,
            l.serverRestoreButton, _restore),
      ],
      _errorNote(),
    ];
    final actions = <Widget>[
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
          onPressed: _busy || !_saved
              ? null
              : _afterJoin
                  ? () => _run(_complete)
                  : _finish,
          child: Text(l.serverSetupFinish)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Done, with what to do next.
  _StepParts _readyStep(L l) {
    final prose = _prose(context);
    // Not only a toast: what to do next, said once (docs/server/15 B4).
    final name = _name.text.trim();
    final title = l.serverSetupDone(name.isEmpty ? l.serverHeading : name);
    final joined = _joined;
    final body = <Widget>[
      Row(children: [
        Icon(Icons.check_circle,
            size: OnoteIcon.md, color: context.surfaces.success),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
              _kind == ServerKind.personal
                  ? l.serverReadyJoined
                  : l.serverReadyOrg,
              style: OnoteType.ui),
        ),
      ]),
      if (joined != null) ...[
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: OnoteIcon.md + 8),
          child: Row(children: [
            Flexible(
              child: SelectableText(shownAddress(joined.origin),
                  style: OnoteType.mono.quiet(context)),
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
      if (_tsNow case TailscaleStatus(:final ends?, :final host?)
          when _through == _Through.tailscale)
        _next(
            Icons.schedule,
            l.tsEndsTitle,
            l.tsEndsBody(host.split('.').first, dateIn(l, ends.toLocal())),
            l.tsOpen,
            () => PlatformOpen.url(tailscaleDevicesPage)),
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
          showAddDeviceDialog(context, widget.app, account: joined.account);
        }),
    ];
    final actions = <Widget>[
      FilledButton(
          onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// A server that was there already is up to date.
  _StepParts _updatedStep(L l) {
    final prose = _prose(context);
    final at = _cf?.origin ?? _dk?.origin;
    final here = at != null &&
        widget.app
            .serverAccounts()
            .any((a) => a.origin == at && a.state == JoinState.approved);
    final title = l.serverSetupUpdatedTitle;
    final body = <Widget>[
      Row(children: [
        Icon(Icons.check_circle,
            size: OnoteIcon.md, color: context.surfaces.success),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
              l.serverSetupUpdatedBody(
                  _built?.version ?? _dkBuilt?.version ?? ''),
              style: OnoteType.ui),
        ),
      ]),
      if (at != null) ...[
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: OnoteIcon.md + 8),
          child: SelectableText(shownAddress(at),
              style: OnoteType.mono.quiet(context)),
        ),
      ],
      if (at != null && !here) ...[
        const SizedBox(height: 12),
        Text(l.serverSetupUpdatedJoin, style: prose),
      ],
    ];
    final actions = <Widget>[
      FilledButton(
          onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
    ];

    return (title: title, body: body, actions: actions);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final (:title, :body, :actions) = switch (_step) {
      _Step.where => _whereStep(l),
      _Step.cfKey => _cfKeyStep(l),
      _Step.cfWorking => _cfWorkingStep(l),
      _Step.dkCheck => _dkCheckStep(l),
      _Step.dkKey => _dkKeyStep(l),
      _Step.dkTailscale => _dkTailscaleStep(l),
      _Step.dkWorking => _dkWorkingStep(l),
      _Step.code => _codeStep(l),
      _Step.about => _aboutStep(l),
      _Step.recovery => _recoveryStep(l),
      _Step.ready => _readyStep(l),
      _Step.updated => _updatedStep(l),
    };
    return SubmitOnEnter(
      onSubmit: SubmitOnEnter.mainOf(context, actions),
      child: AlertDialog(
        title: Text(title),
        content: DialogBody(
          width: 440,
          children: [if (_stepBar() case final bar?) bar, ...body],
        ),
        actions: actions,
      ),
    );
  }
}
