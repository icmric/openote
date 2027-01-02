/// **Server updates**: for a server's admins, from Settings ▸ Connections ▸
/// Servers (docs/server/20-updates.md).
///
/// Says which version the server runs and whether a newer one is ready, and
/// offers **Check for updates**, **Update now** and the **Update the server
/// automatically** switch. Everything shown is what the server answered:
/// nothing is guessed, and an install is the server's own (it backs up
/// first and goes back by itself if the new version does not start).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/platform_open.dart';
import '../l10n/l10n.dart';
import '../l10n/planner_words.dart';
import '../sync/cloudflare_setup.dart' show builtInServer;
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerClient, ServerProblem;
import '../sync/viewer_bundle.dart' show devViewerCommand;
import '../theme/tokens.dart';
import '../update/app_update.dart' show compareVersions;
import 'onote_dialog.dart';
import 'server_calls.dart';

/// [onSetUpAgain] runs Set up a server again (for a server on Cloudflare);
/// this dialog closes first.
Future<void> showServerUpdatesDialog(
        BuildContext context, ServerAccount account,
        {VoidCallback? onSetUpAgain}) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerUpdatesDialog(
        orgName: account.orgName,
        origin: account.origin,
        call: account.manage,
        onSetUpAgain: onSetUpAgain,
      ),
    );

class ServerUpdatesDialog extends StatefulWidget {
  const ServerUpdatesDialog(
      {super.key,
      required this.orgName,
      required this.origin,
      required this.call,
      this.onSetUpAgain,
      this.debugAnswer,
      this.debugViewer});

  /// The server's name, which the server asks for when automatic updates
  /// are turned off (the person has just confirmed it here).
  final String orgName;
  final String origin;
  final ManageCall call;

  /// Set up a server once more with the same Cloudflare account, which puts
  /// the server this app carries in place and keeps everything on it. Only
  /// offered for an address on Cloudflare (`workers.dev`): it is how a server
  /// set up before self-updating is updated, and how a test build is tried.
  final VoidCallback? onSetUpAgain;

  /// For the screenshots and tests: show this instead of asking the server.
  final Map<String, dynamic>? debugAnswer;
  final bool? debugViewer;

  @override
  State<ServerUpdatesDialog> createState() => _ServerUpdatesDialogState();
}

const _path = '/api/v1/org/updates';
const _running = {'queued', 'downloading', 'installing'};

class _ServerUpdatesDialogState extends State<ServerUpdatesDialog>
    with ServerCalls {
  Map<String, dynamic>? _a;

  /// Whether this server carries the web viewer; null until asked (or when it could not be).
  bool? _viewer;

  Timer? _poll;

  /// The version of the server this app carries and can put in place.
  String? _appVersion;

  /// Why the server's own look for a newer release failed, when it did. While
  /// this is set nothing says "up to date": that was never found out.
  ServerProblem? _checkFail;

  /// The technical line under a failed check: there for support, one tap away.
  bool _showDetails = false;

  /// Whether the look on opening has finished.
  bool _looked = false;

  @override
  void initState() {
    super.initState();
    _a = widget.debugAnswer;
    _viewer = widget.debugViewer;
    _looked = widget.debugAnswer != null;
    if (widget.onSetUpAgain != null) {
      unawaited(builtInServer().then((b) {
        if (mounted && b != null && b.version.isNotEmpty) {
          setState(() => _appVersion = b.version);
        }
      }));
    }
    if (_a == null) unawaited(_open());
    if (widget.onSetUpAgain != null && _viewer == null) {
      unawaited(_askViewer());
    }
  }

  /// Opening the window looks for an update by itself, so the admin has one
  /// button to press at most: *Update* (owner, 20 Dec 2026: "very obtuse").
  Future<void> _open() async {
    await _ask(() => widget.call('GET', _path));
    if (!mounted || _installing || _a == null) return;
    if (_available == null && _blocked == null) await _check();
    if (mounted) setState(() => _looked = true);
  }

  /// The server's look for a newer release. A failure is kept to be said
  /// (with what the server answered), not turned into "up to date".
  Future<void> _check() async {
    setState(() {
      _checkFail = null;
      _showDetails = false;
    });
    try {
      final a = await widget.call('POST', '$_path/check');
      if (mounted) setState(() => _a = a);
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _checkFail = e);
    }
  }

  /// The viewer answers `/web/` with its page; a server without one answers 404.
  Future<void> _askViewer() async {
    final c = ServerClient(widget.origin);
    try {
      final r = await c.hasViewer();
      if (mounted) setState(() => _viewer = r);
    } on Object {
      // Not reached: say nothing rather than guess.
    } finally {
      c.close();
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  String? get _phase => (_a?['state'] as Map?)?['phase'] as String?;
  bool get _installing => _running.contains(_phase);
  Map? get _available => _a?['available'] as Map?;
  String? get _blocked => _a?['canInstall'] as String?;

  /// Whether the server carries the web viewer: what it says, else what asking
  /// its web address found, else not known.
  bool? get _hasViewer =>
      _a?['viewer'] is bool ? _a!['viewer'] as bool : _viewer;
  String? get _checkedAt => ((_a?['state'] as Map?)?['checkedAt'])?.toString();

  /// The version this server runs, as it said.
  String get _serverVersion => _a?['version'] as String? ?? '';

  /// Whether the server this app carries is newer than the one running, so
  /// the app can put it in place by signing in to Cloudflare. Never when it
  /// is the same or older (no going back), and only for a Cloudflare server.
  bool get _appNewer {
    final mine = _appVersion;
    if (mine == null || _serverVersion.isEmpty || !_cloudflare) return false;
    if (widget.onSetUpAgain == null || _installing) return false;
    final theirs = _available?['version'] as String?;
    final top = theirs != null && compareVersions(theirs, _serverVersion) > 0
        ? theirs
        : _serverVersion;
    return compareVersions(mine, top) > 0;
  }

  Future<void> _ask(Future<Map<String, dynamic>> Function() go) async {
    await run(() async {
      final a = await go();
      if (mounted) setState(() => _a = a);
    });
    _keepAsking();
  }

  void _keepAsking() {
    _poll?.cancel();
    if (!mounted || !_installing || widget.debugAnswer != null) return;
    _poll = Timer(const Duration(seconds: 5), () async {
      try {
        final a = await widget.call('GET', _path);
        if (mounted) setState(() => _a = a);
      } on ServerProblem {
        // While it installs the server restarts, so a missed answer is
        // expected: keep saying it is installing and ask again.
      }
      _keepAsking();
    });
  }

  Future<void> _install(String version) async {
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.serverUpdatesInstallTitle(version),
        body: l.serverUpdatesInstallBody,
        confirm: l.updateNow);
    if (!ok || !mounted) return;
    await _ask(() => widget.call('POST', '$_path/install'));
  }

  Future<void> _setAuto(bool on) async {
    final l = L.of(context);
    if (!on) {
      final ok = await confirmAction(context,
          title: l.serverUpdatesAutoOffTitle,
          body: l.serverUpdatesAutoOffBody,
          confirm: l.serverUpdatesAutoOff);
      if (!ok || !mounted) return;
    }
    // stays-english: an HTTP method, never shown
    await _ask(() => widget.call('PATCH', _path, body: {
          'auto': on,
          if (!on) 'confirm': widget.orgName,
        }));
  }

  /// A Cloudflare server that holds no Cloudflare access, so it is updated
  /// from here by signing in (a server made by sign-in never holds any).
  bool get _bySignIn =>
      widget.onSetUpAgain != null &&
      (_blocked == 'no_key' || _blocked == 'set_up_again');

  /// Updated from this app by signing in: it holds no Cloudflare access, or
  /// this app carries a newer server than it runs.
  bool get _viaApp => _bySignIn || _appNewer;

  /// Whether this is a Cloudflare server: on workers.dev, or one the server
  /// itself says is updated by signing in.
  bool get _cloudflare =>
      _a?['platform'] == 'cloudflare' ||
      _bySignIn ||
      (Uri.tryParse(widget.origin)?.host ?? '').endsWith('.workers.dev');

  String? _blockedText(L l) => switch (_blocked) {
        null when _appNewer => l.serverUpdatesSignIn,
        null => null,
        'no_key' ||
        'set_up_again' when widget.onSetUpAgain != null =>
          l.serverUpdatesSignIn,
        'set_up_again' => l.serverUpdatesSetUpAgain,
        _ => l.serverUpdatesCannot,
      };

  String _statusText(L l) {
    final version = _a?['version'] as String? ?? '';
    final to = ((_a?['state'] as Map?)?['to'] as String?) ??
        _available?['version'] as String? ??
        '';
    if (_installing) return l.serverUpdatesInstalling(to);
    final ready = _available?['version'] as String?;
    return switch (_phase) {
      'failed' ||
      'rolled_back' when ready != null =>
        l.serverUpdatesFailed(version),
      _ when _appNewer => l.serverUpdatesReady(_appVersion!),
      _ when ready != null => l.serverUpdatesReady(ready),
      // Never "up to date" unless the server really looked.
      _ when _checkFail != null => l.serverUpdatesCheckFailed,
      // A server that cannot check on its own says why below, and is not
      // called up to date for it.
      _ when _blocked != null => '',
      _ when _checkedAt == null => _looked ? l.serverUpdatesCheckFailed : '',
      _ => l.serverUpdatesUpToDate,
    };
  }

  /// When the version that is ready came out, only when the server said so
  /// (a release made before the date was added says nothing, and nothing is
  /// guessed).
  String? _releasedText(L l) {
    final day = DateTime.tryParse(_available?['released'] as String? ?? '');
    if (day == null || _available?['version'] == null || _installing) {
      return null;
    }
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(day.year, day.month, day.day))
        .inDays;
    return l.serverUpdatesReleased(dateIn(l, day), days < 0 ? 0 : days);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final a = _a;
    final body = OnoteType.ui.quiet(context);
    final ready = _available?['version'] as String?;
    final blocked = _blockedText(l);
    final canInstall = a != null &&
        ready != null &&
        _blocked == null &&
        !_installing &&
        !_appNewer;
    final page = InPage.of(context);
    return dialogOrPage(
      context,
      title: Text(l.serverUpdatesTitle),
      content: DialogBody(
        width: 440,
        loading: a == null && error == null,
        error: error,
        children: [
          if (a != null) ...[
            Text(l.serverUpdatesVersion(a['version'] as String? ?? ''),
                style: OnoteType.uiStrong),
            const SizedBox(height: 4),
            Row(children: [
              if (_installing) ...[
                const WorkingRing(size: 14),
                const SizedBox(width: 8),
              ],
              Expanded(child: Text(_statusText(l), style: body)),
            ]),
            if (_checkFail case final f?) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                    onPressed: () =>
                        setState(() => _showDetails = !_showDetails),
                    child: Text(l.commonDetails)),
              ),
              if (_showDetails)
                SelectableText(l.serverErrDetails(f.said), style: body),
            ],
            if (_releasedText(l) case final released?) ...[
              const SizedBox(height: 2),
              Text(released, style: body),
            ],
            if (blocked != null) ...[
              const SizedBox(height: 8),
              Text(blocked, style: body),
            ],
            const SizedBox(height: 12),
            DialogSwitch(
              title: l.serverSetupAutoUpdate,
              value: a['auto'] == true,
              onChanged: isBusy() || _blocked != null ? null : _setAuto,
            ),
          ],
          Tooltip(
            message: l.serverPageTip,
            child: TextButton.icon(
                onPressed: () => PlatformOpen.url('${widget.origin}/status'),
                icon: const Icon(Icons.open_in_new, size: OnoteIcon.sm),
                label: Text(l.serverPage)),
          ),
          if (_hasViewer == false &&
              widget.onSetUpAgain != null &&
              _cloudflare) ...[
            const SizedBox(height: 8),
            Text(l.serverNoViewer, style: body),
            if (devViewerCommand() != null)
              Text(
                  'Development build: run ${devViewerCommand()} to build the viewer.', // stays-english: for developers, never translated
                  style: body),
            Tooltip(
              message: l.serverAddViewerTip,
              child: TextButton.icon(
                  onPressed: _installing
                      ? null
                      : () {
                          if (!page) Navigator.pop(context);
                          widget.onSetUpAgain!();
                        },
                  icon: const Icon(Icons.public, size: OnoteIcon.sm),
                  label: Text(l.serverAddViewer)),
            ),
          ],
          if (widget.onSetUpAgain != null && _cloudflare && !_viaApp)
            Tooltip(
              message: l.serverSetUpAgainTip,
              child: TextButton.icon(
                  onPressed: _installing
                      ? null
                      : () {
                          if (!page) Navigator.pop(context);
                          widget.onSetUpAgain!();
                        },
                  icon: const Icon(Icons.dns_outlined, size: OnoteIcon.sm),
                  label: Text(l.serverSetUpAgain)),
            ),
          // Development builds only: put this app's own server version and
          // viewer on the server again, even when it is not newer.
          if (widget.onSetUpAgain != null && devViewerCommand() != null)
            TextButton.icon(
                onPressed: _installing
                    ? null
                    : () {
                        if (!page) Navigator.pop(context);
                        widget.onSetUpAgain!();
                      },
                icon: const Icon(Icons.build_outlined, size: OnoteIcon.sm),
                label: const Text(
                    'Reinstall this version (development build)')), // stays-english: for developers, never translated
        ],
      ),
      actions: [
        if (_viaApp) ...[
          if (!page)
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.updateNotNow)),
          FilledButton(
              onPressed: _installing
                  ? null
                  : () {
                      if (!page) Navigator.pop(context);
                      widget.onSetUpAgain!();
                    },
              child: Text(l.serverUpdateSignInButton)),
        ] else if (canInstall) ...[
          if (!page)
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.updateNotNow)),
          FilledButton(
              onPressed: isBusy() ? null : () => _install(ready),
              child: Text(l.updateNow)),
        ] else ...[
          // Nothing to install: the check has already run on opening, so
          // looking again is a quiet choice, and Done is the main one.
          TextButton(
              onPressed:
                  isBusy() || _installing || a == null || _blocked != null
                      ? null
                      : () => _check(),
              child: Text(l.settingsCheckUpdates)),
          if (!page)
            FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.commonDone)),
        ],
      ],
    );
  }
}
