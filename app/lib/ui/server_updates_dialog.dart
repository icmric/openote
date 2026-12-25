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
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../store/fs.dart' as fsx;
import '../l10n/formats.dart' show formatBytes;
import '../l10n/l10n.dart';
import '../core/platform_open.dart';
import '../sync/server_account.dart';
import '../sync/server_archive.dart';
import '../sync/server_archive_auto.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_setup.dart' show newRecoveryCode;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'code_from_file.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'choice_card.dart';
import 'keep_code.dart';
import 'onote_dialog.dart';
import 'toast.dart';

/// [onSetUpAgain] runs Set up a server again (for a server on Cloudflare);
/// this dialog closes first.
Future<void> showServerUpdatesDialog(
        BuildContext context, ServerAccount account,
        {VoidCallback? onSetUpAgain, ArchiveCopies? copies}) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerUpdatesDialog(
        orgName: account.orgName,
        origin: account.origin,
        call: account.manage,
        onSetUpAgain: onSetUpAgain,
        copies: copies,
      ),
    );

/// The copy kept in a folder on this device (docs/server/05 §8b), as this
/// window sees it: what is set, turning it on (which returns the key to show
/// once) and off.
class ArchiveCopies {
  const ArchiveCopies(
      {required this.current, required this.start, required this.stop});
  final ArchiveAuto? Function() current;
  final Future<String> Function(String folder) start;
  final void Function() stop;
}

/// The server's management call: `(method, path, {body})`.
typedef ManageCall = Future<Map<String, dynamic>>
    Function(String method, String path, {Object? body});

class ServerUpdatesDialog extends StatefulWidget {
  const ServerUpdatesDialog(
      {super.key,
      required this.orgName,
      required this.origin,
      required this.call,
      this.onSetUpAgain,
      this.copies,
      this.debugAnswer});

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

  /// The folder copy; null where this window cannot keep one (a test).
  final ArchiveCopies? copies;

  /// For the screenshots and tests: show this instead of asking the server.
  final Map<String, dynamic>? debugAnswer;

  @override
  State<ServerUpdatesDialog> createState() => _ServerUpdatesDialogState();
}

const _path = '/api/v1/org/updates';
const _running = {'queued', 'downloading', 'installing'};

class _ServerUpdatesDialogState extends State<ServerUpdatesDialog> {
  Map<String, dynamic>? _a;

  /// What `GET /api/v1/org/backups` said; null until asked, and `supported`
  /// is false on a host that keeps none (Cloudflare).
  Map<String, dynamic>? _b;

  /// What `GET /api/v1/org/rollback` said (Cloudflare servers keep a history).
  Map<String, dynamic>? _rb;

  /// What `GET /api/v1/org/offsite` said: the copy kept in another place.
  Map<String, dynamic>? _of;
  String? _error;
  bool _busy = false;
  bool _archiving = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _a = widget.debugAnswer;
    if (_a == null) unawaited(_open());
  }

  /// Opening the window looks for an update by itself, so the admin has one
  /// button to press at most: *Update* (owner, 20 Dec 2026: "very obtuse").
  Future<void> _open() async {
    await _ask(() => widget.call('GET', _path));
    unawaited(_seeBackups());
    unawaited(_askRollback());
    unawaited(_askOffsite());
    if (!mounted || _installing || _blocked != null || _a == null) return;
    if (_available == null) {
      await _ask(() => widget.call('POST', '$_path/check'));
    }
  }

  Future<void> _askBackups(Future<Map<String, dynamic>> Function() go) async {
    try {
      final b = await go();
      if (mounted) setState(() => _b = b);
      if (b['running'] != null) _lookAgain(_seeBackups);
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    }
  }

  /// Looks at the backups again, while one is being made or opened. The server
  /// is away for a moment when a restore starts it again: then once more.
  Future<void> _seeBackups() async {
    try {
      final b = await widget.call('GET', '/api/v1/org/backups');
      if (mounted) setState(() => _b = b);
      if (b['running'] != null) _lookAgain(_seeBackups);
    } on ServerProblem catch (e) {
      if (e.offline || e.code == 'busy') _lookAgain(_seeBackups);
    }
  }

  Future<void> _askOffsite() async {
    try {
      final r = await widget.call('GET', '/api/v1/org/offsite');
      if (mounted) setState(() => _of = r);
      if (r['running'] == true) _lookAgain(_askOffsite);
    } on ServerProblem {
      /* an older server has no copy to another place: the part stays hidden */
    }
  }

  final _looks = <Future<void> Function(), Timer>{};

  /// Asks again in a moment, while something the server does is under way.
  void _lookAgain(Future<void> Function() ask) {
    if (!mounted) return;
    _looks[ask]?.cancel();
    _looks[ask] = Timer(const Duration(seconds: 5), ask);
  }

  /// One of the copy's own buttons.
  Future<void> _offsiteCall(String method, String path) async {
    try {
      final r = await widget.call(method, path);
      if (!mounted) return;
      setState(() {
        _of = r;
        _error = null;
      });
      if (r['running'] == true) _lookAgain(_askOffsite);
    } on ServerProblem catch (e) {
      if (mounted) {
        setState(() => _error = serverProblemText(L.of(context), e));
      }
    }
  }

  /// The copy to another place (docs/server/05 §8c): how it stands, and the window that sets it.
  List<Widget> _offsite(L l, TextStyle body) {
    final o = _of;
    if (o == null) return const [];
    final on = o['configured'] == true;
    final last = o['last'] as Map?;
    final running = o['running'] == true;
    final signedOut = !running && last?['error'] == 'signin';
    final where = switch (o['kind']) {
      'google' => l.serverOffsiteKindGoogle,
      'microsoft' => l.serverOffsiteKindOneDrive,
      _ => '${o['where']}',
    };
    return [
      const SizedBox(height: 12),
      Text(l.serverOffsiteBody, style: body),
      const SizedBox(height: 8),
      if (on) ...[
        Text(l.serverOffsiteWhere(where), style: body),
        Text(
            running
                ? (o['waiting'] == true
                    ? l.serverOffsiteTrying
                    : l.serverOffsiteRunning)
                : last == null
                    ? l.serverOffsiteNone
                    : last['ok'] == true
                        ? l.serverArchiveAutoLast(_when(last['at'] as int))
                        : signedOut
                            ? l.serverOffsiteErrSignIn
                            : last['error'] == 'full'
                                ? l.serverOffsiteErrFull
                                : l.serverOffsiteFailed(
                                    _when(last['at'] as int)),
            style: last != null && last['ok'] != true && !running
                ? body.copyWith(color: OnoteColors.danger)
                : body),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (signedOut)
            OutlinedButton(
                onPressed: _busy ? null : _offsiteWindow,
                child: Text(l.serverOffsiteSignInAgain))
          else
            OutlinedButton(
                onPressed: _busy || (running && o['waiting'] != true)
                    ? null
                    : () => _offsiteCall('POST', '/api/v1/org/offsite/now'),
                child: Text(l.serverOffsiteNow)),
          TextButton(
              onPressed: () => _offsiteCall('DELETE', '/api/v1/org/offsite'),
              child: Text(l.serverArchiveAutoStop)),
        ]),
      ] else
        Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
                onPressed: _busy ? null : _offsiteWindow,
                child: Text(l.serverOffsiteButton))),
    ];
  }

  Future<void> _offsiteWindow() async {
    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _OffsiteDialog(
            orgName: widget.orgName,
            kinds: [
              for (final k
                  in (_of?['kinds'] as List?) ?? const ['s3', 'webdav'])
                '$k'
            ],
            kind: _of?['kind'] as String?,
            call: widget.call));
    await _askOffsite();
  }

  Future<void> _askRollback() async {
    try {
      final r = await widget.call('GET', '/api/v1/org/rollback');
      if (mounted) setState(() => _rb = r);
      if (r['running'] == true) _lookAgain(_askRollback);
    } on ServerProblem {
      /* an older server has no history to go back to: the part stays hidden */
    }
  }

  /// "22 Dec, 2:00 am" in the person's own language.
  String _when(int ms) =>
      DateFormat.MMMd(Localizations.localeOf(context).toString())
          .add_jm()
          .format(DateTime.fromMillisecondsSinceEpoch(ms));

  /// The Backups part (docs/server/05 §5, board B9): only where the host keeps
  /// backups. Every line is what the server said; nothing is guessed.
  List<Widget> _backups(L l, TextStyle body) {
    final b = _b;
    if (b == null || b['supported'] != true) return const [];
    final last = b['last'] as Map?;
    final time =
        RegExp(r'^(\d\d):(\d\d)$').firstMatch(b['time'] as String? ?? '');
    final at = time == null
        ? (b['time'] as String? ?? '')
        : MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(
            hour: int.parse(time.group(1)!),
            minute: int.parse(time.group(2)!)));
    final worked = last?['ok'] == true;
    final running = b['running'];
    final idle = !_busy && running == null;
    return [
      const SizedBox(height: 16),
      Text(l.serverBackupsHeading,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text(
          '${l.serverBackupNightly(at)}. ${l.serverBackupKept(b['keep'] as int? ?? 14)}',
          style: body),
      const SizedBox(height: 2),
      Text(
        last == null
            ? l.serverBackupNone
            : worked
                ? l.serverBackupWorked(_when(last['at'] as int),
                    formatBytes(l, (last['bytes'] as num?)?.toInt() ?? 0))
                : l.serverBackupFailed(_when(last['at'] as int)),
        style: last != null && !worked
            ? body.copyWith(color: OnoteColors.danger)
            : body,
      ),
      if (worked && last?['check'] is Map) ...[
        const SizedBox(height: 2),
        Text(
          (last!['check'] as Map)['ok'] == true
              ? l.serverBackupChecked
              : l.serverBackupCheckFailed,
          style: (last['check'] as Map)['ok'] == true
              ? body
              : body.copyWith(color: OnoteColors.danger),
        ),
      ],
      if (running != null) ...[
        const SizedBox(height: 2),
        Text(
            running == 'restore'
                ? l.serverBackupOpening
                : l.serverBackupRunning,
            style: body),
      ] else if (b['restoreFailed'] == true) ...[
        const SizedBox(height: 2),
        Text(l.serverBackupRestoreFailed,
            style: body.copyWith(color: OnoteColors.danger)),
      ],
      const SizedBox(height: 10),
      Text(l.serverBackupKeyRow,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 2),
      Text(
          (b['key'] as Map?)?['set'] == true
              ? l.serverBackupKeySet(
                  DateFormat.yMMMd(Localizations.localeOf(context).toString())
                      .format(DateTime.fromMillisecondsSinceEpoch(
                          (b['key'] as Map)['at'] as int? ?? 0)))
              : l.serverBackupKeyNone,
          style: body),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton(
            onPressed: idle ? _makeKey : null,
            child: Text((b['key'] as Map?)?['set'] == true
                ? l.serverBackupKeyNew
                : l.serverBackupKeyMake)),
        OutlinedButton(
            onPressed: !idle
                ? null
                : () async {
                    setState(() => _busy = true);
                    await _askBackups(
                        () => widget.call('POST', '/api/v1/org/backups/now'));
                    if (mounted) setState(() => _busy = false);
                  },
            child: Text(l.serverBackupNow)),
        if (((b['list'] as List?) ?? const []).isNotEmpty)
          OutlinedButton(
              onPressed: idle ? _restoreBackup : null,
              child: Text(l.serverRestoreButton)),
      ]),
    ];
  }

  /// Restore a backup (docs/server/05 §5): says what is replaced, asks for the
  /// key of a locked backup and for the server's name, then the server opens
  /// and checks the backup before anything is touched.
  Future<void> _restoreBackup() async {
    final list = [
      for (final e in (_b?['list'] as List?) ?? const [])
        (e as Map).cast<String, dynamic>()
    ];
    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _RestoreBackupDialog(
            orgName: widget.orgName,
            backups: list,
            call: widget.call,
            when: _when));
    // It may still be opening the backup, or have found it damaged since.
    if (mounted) unawaited(_seeBackups());
  }

  /// The Go back part (docs/server/05 §5a): only where the host keeps the
  /// server's history (Cloudflare). What was kept aside is never offered here.
  List<Widget> _goBack(L l, TextStyle body) {
    final r = _rb;
    if (r == null || r['available'] != true) return const [];
    final last = r['last'] as Map?;
    return [
      const SizedBox(height: 16),
      Text(l.serverRollbackHeading,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text(l.serverRollbackBody(30), style: body),
      if (last != null) ...[
        const SizedBox(height: 4),
        Text(l.serverRollbackLast(_when(last['to'] as int), '${last['by']}'),
            style: body),
        if (last['kept'] == true)
          Text(
              l.serverRollbackKept(
                  DateFormat.yMMMd(Localizations.localeOf(context).toString())
                      .format(DateTime.fromMillisecondsSinceEpoch(
                          last['keptUntil'] as int))),
              style: body),
      ],
      const SizedBox(height: 8),
      if (r['running'] == true)
        Text(l.serverRollbackRunning, style: body)
      else
        Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
                onPressed: _busy ? null : _goBackWindow,
                child: Text(l.serverRollbackButton))),
    ];
  }

  Future<void> _goBackWindow() async {
    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _GoBackDialog(
            orgName: widget.orgName,
            earliest: _rb!['earliest'] as int,
            latest: _rb!['latest'] as int,
            call: widget.call,
            when: _when));
    if (mounted) _lookAgain(_askRollback);
  }

  /// The Archive part (docs/server/05 §8): one locked file with everything
  /// on the server, for setting up a new one. Offered on every host.
  List<Widget> _archive(L l, TextStyle body) => [
        const SizedBox(height: 16),
        Text(l.serverArchiveHeading,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(l.serverArchiveBody, style: body),
        const SizedBox(height: 8),
        if (_archiving)
          Text(l.serverArchiveSaving, style: body)
        else
          Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                  onPressed: _busy ? null : _saveArchive,
                  child: Text(l.serverArchiveSave))),
        ..._archiveFolder(l, body),
        ..._offsite(l, body),
      ];

  /// The copy in a folder (docs/server/05 §8b): on, with its last result, or off.
  List<Widget> _archiveFolder(L l, TextStyle body) {
    final c = widget.copies;
    if (c == null) return const [];
    final on = c.current();
    return [
      const SizedBox(height: 12),
      Text(l.serverArchiveAutoBody, style: body),
      const SizedBox(height: 8),
      if (on != null) ...[
        Text(l.serverArchiveAutoOn(on.folder), style: body),
        Text(
            on.problem != null
                ? l.serverArchiveAutoProblem
                : on.lastAt == null
                    ? l.serverArchiveAutoNone
                    : l.serverArchiveAutoLast(_when(on.lastAt!)),
            style: on.problem != null
                ? body.copyWith(color: OnoteColors.danger)
                : body),
        const SizedBox(height: 8),
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: () => setState(c.stop),
                child: Text(l.serverArchiveAutoStop))),
      ] else
        Align(
            alignment: Alignment.centerLeft,
            child: Tooltip(
              message: l.serverArchiveAutoTip,
              child: OutlinedButton(
                  onPressed: _busy ? null : _startCopies,
                  child: Text(l.serverArchiveAutoStart)),
            )),
    ];
  }

  Future<void> _startCopies() async {
    final c = widget.copies!;
    final dir = await getDirectoryPath();
    if (dir == null || !mounted) return;
    final key = await c.start(dir);
    if (!mounted) return;
    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _BackupKeyDialog(
            backupKey: key,
            title: L.of(context).serverArchiveKeyTitle,
            body: L.of(context).serverArchiveAutoKeyBody,
            warn: L.of(context).serverArchiveKeyWarn));
    if (mounted) setState(() {});
  }

  /// Makes an archive key and shows it once, then asks where to save the
  /// file and writes it page by page. The key is made here and never kept.
  Future<void> _saveArchive() async {
    final key = newRecoveryCode();
    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _BackupKeyDialog(
            backupKey: key,
            title: L.of(context).serverArchiveKeyTitle,
            body: L.of(context).serverArchiveKeyBody,
            warn: L.of(context).serverArchiveKeyWarn));
    if (!mounted) return;
    // stays-english: a file name
    final loc = await getSaveLocation(suggestedName: 'openote-archive.jsonl');
    if (loc == null || !mounted) return;
    setState(() {
      _archiving = true;
      _busy = true;
      _error = null;
    });
    try {
      await saveArchive(call: widget.call, key: key, out: fsx.File(loc.path));
      if (mounted) {
        ScaffoldMessenger.of(context).showToast(
            SnackBar(content: Text(L.of(context).serverArchiveSaved)));
      }
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    } on FileSystemException {
      if (mounted) {
        setState(() => _error = L.of(context).serverErrGeneric);
      }
    } finally {
      if (mounted) {
        setState(() {
          _archiving = false;
          _busy = false;
        });
      }
    }
  }

  /// Makes a backup key and shows it once (board B8). Done waits for the tick.
  Future<void> _makeKey() async {
    setState(() => _busy = true);
    String? key;
    try {
      key = (await widget.call('POST', '/api/v1/org/backups/key'))['key']
          as String?;
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    }
    if (mounted) setState(() => _busy = false);
    if (key == null || !mounted) return;
    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _BackupKeyDialog(
            backupKey: key!,
            title: L.of(context).serverBackupKeyTitle,
            body: L.of(context).serverBackupKeyBody,
            warn: L.of(context).serverBackupKeyWarn));
    if (mounted) {
      await _askBackups(() => widget.call('GET', '/api/v1/org/backups'));
    }
  }

  @override
  void dispose() {
    for (final t in _looks.values) {
      t.cancel();
    }
    _poll?.cancel();
    super.dispose();
  }

  String? get _phase => (_a?['state'] as Map?)?['phase'] as String?;
  bool get _installing => _running.contains(_phase);
  Map? get _available => _a?['available'] as Map?;
  String? get _blocked => _a?['canInstall'] as String?;

  Future<void> _ask(Future<Map<String, dynamic>> Function() go,
      {bool quiet = false}) async {
    if (!quiet) setState(() => _busy = true);
    try {
      final a = await go();
      if (!mounted) return;
      setState(() {
        _a = a;
        _error = null;
      });
    } on ServerProblem catch (e) {
      // While it installs the server restarts, so a missed answer is
      // expected: keep saying it is installing and ask again.
      if (mounted && !(quiet && _installing)) {
        setState(() => _error = serverProblemText(L.of(context), e));
      }
    } finally {
      if (mounted && !quiet) setState(() => _busy = false);
      _keepAsking();
    }
  }

  void _keepAsking() {
    _poll?.cancel();
    if (!mounted || !_installing || widget.debugAnswer != null) return;
    _poll = Timer(const Duration(seconds: 5),
        () => _ask(() => widget.call('GET', _path), quiet: true));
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

  String? _blockedText(L l) => switch (_blocked) {
        null => null,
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
      _ when ready != null => l.serverUpdatesReady(ready),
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
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .format(day);
    return l.serverUpdatesReleased(date, days < 0 ? 0 : days);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final a = _a;
    final body = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final ready = _available?['version'] as String?;
    final blocked = _blockedText(l);
    final canInstall =
        a != null && ready != null && _blocked == null && !_installing;
    return AlertDialog(
      title: Text(l.serverUpdatesTitle),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (a == null && _error == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                ),
              ),
            if (a != null) ...[
              Text(l.serverUpdatesVersion(a['version'] as String? ?? ''),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Row(children: [
                if (_installing) ...[
                  const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 8),
                ],
                Expanded(child: Text(_statusText(l), style: body)),
              ]),
              if (_releasedText(l) case final released?) ...[
                const SizedBox(height: 2),
                Text(released, style: body),
              ],
              if (blocked != null) ...[
                const SizedBox(height: 8),
                Text(blocked, style: body),
              ],
              const SizedBox(height: 12),
              SwitchListTile(
                value: a['auto'] == true,
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(l.serverSetupAutoUpdate,
                    style: const TextStyle(fontSize: 13)),
                onChanged: _busy || _blocked != null ? null : _setAuto,
              ),
              ..._backups(l, body),
              ..._goBack(l, body),
              ..._archive(l, body),
            ],
            Tooltip(
              message: l.serverPageTip,
              child: TextButton.icon(
                  onPressed: () => PlatformOpen.url('${widget.origin}/status'),
                  icon: const Icon(Icons.open_in_new, size: OnoteIcon.sm),
                  label: Text(l.serverPage)),
            ),
            if (widget.onSetUpAgain != null &&
                (Uri.tryParse(widget.origin)?.host ?? '')
                    .endsWith('.workers.dev'))
              Tooltip(
                message: l.serverSetUpAgainTip,
                child: TextButton.icon(
                    onPressed: _installing
                        ? null
                        : () {
                            Navigator.pop(context);
                            widget.onSetUpAgain!();
                          },
                    icon: const Icon(Icons.dns_outlined, size: OnoteIcon.sm),
                    label: Text(l.serverSetUpAgain)),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!,
                  style: const TextStyle(
                      fontSize: 12, height: 1.4, color: OnoteColors.danger)),
            ],
          ],
        )),
      ),
      actions: [
        if (canInstall) ...[
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.updateNotNow)),
          FilledButton(
              onPressed: _busy ? null : () => _install(ready),
              child: Text(l.updateNow)),
        ] else ...[
          // Nothing to install: the check has already run on opening, so
          // looking again is a quiet choice, and Done is the main one.
          TextButton(
              onPressed: _busy || _installing || a == null || _blocked != null
                  ? null
                  : () => _ask(() => widget.call('POST', '$_path/check')),
              child: Text(l.settingsCheckUpdates)),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonDone)),
        ],
      ],
    );
  }
}

/// The backup key, shown once (docs/server/05 §5, board B8).
class _BackupKeyDialog extends StatefulWidget {
  const _BackupKeyDialog(
      {required this.backupKey,
      required this.title,
      required this.body,
      required this.warn});
  final String backupKey;
  final String title;
  final String body;
  final String warn;

  @override
  State<_BackupKeyDialog> createState() => _BackupKeyDialogState();
}

class _BackupKeyDialogState extends State<_BackupKeyDialog> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.body, style: prose),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                  color: s.chrome2,
                  border: Border.all(color: s.border),
                  borderRadius: OnoteRadius.mdAll),
              child: SelectableText(widget.backupKey,
                  textAlign: TextAlign.center,
                  style: OnoteType.mono.copyWith(
                      fontSize: 15,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 10),
            Center(
              child: KeepCodeButtons(
                  code: widget.backupKey,
                  fileName: l.serverBackupKeyFile,
                  text: '${l.serverBackupKeyFile}: ${widget.backupKey}\r\n',
                  onSaved: () => setState(() => _saved = true)),
            ),
            const SizedBox(height: 8),
            Text(widget.warn, style: prose),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _saved,
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l.serverBackupKeySaved,
                  style: const TextStyle(fontSize: 13)),
              onChanged: (v) => setState(() => _saved = v == true),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
            onPressed: _saved ? () => Navigator.pop(context) : null,
            child: Text(l.commonDone)),
      ],
    );
  }
}

/// The window that restores one of the server's own backups.
class _RestoreBackupDialog extends StatefulWidget {
  const _RestoreBackupDialog(
      {required this.orgName,
      required this.backups,
      required this.call,
      required this.when});
  final String orgName;
  final List<Map<String, dynamic>> backups;
  final ManageCall call;
  final String Function(int) when;

  @override
  State<_RestoreBackupDialog> createState() => _RestoreBackupDialogState();
}

class _RestoreBackupDialogState extends State<_RestoreBackupDialog> {
  /// The newest one that was found whole.
  late String _pick =
      (widget.backups.where((b) => b['bad'] != true).firstOrNull ??
          widget.backups.first)['name'] as String;
  final _key = TextEditingController();
  final _typed = TextEditingController();
  bool _busy = false;
  String? _error;
  bool? _restarting;

  @override
  void dispose() {
    _key.dispose();
    _typed.dispose();
    super.dispose();
  }

  Future<void> _openKey() async {
    final code = await openCodeFile();
    if (code == null || !mounted) return;
    setState(() {
      if (code.isEmpty) {
        _error = L.of(context).serverCodeFileNone;
      } else {
        _error = null;
        _key.text = code;
      }
    });
  }

  bool get _locked =>
      widget.backups.firstWhere((b) => b['name'] == _pick)['encrypted'] == true;

  Future<void> _run() async {
    final l = L.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await widget.call('POST', '/api/v1/org/backups/restore', body: {
        'name': _pick,
        if (_locked) 'key': _key.text.trim(),
        'confirm': _typed.text.trim(),
      });
      if (mounted) setState(() => _restarting = r['restarting'] == true);
    } on ServerProblem catch (e) {
      if (mounted) {
        setState(() => _error = e.code == 'bad_request'
            ? (e.extra['field'] == 'key'
                ? l.serverBackupRestoreErrKey
                : l.serverBackupRestoreErrName)
            : serverProblemText(l, e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final started = _restarting;
    final ready = !_busy &&
        _typed.text.trim() == widget.orgName &&
        (!_locked || _key.text.trim().isNotEmpty);
    return AlertDialog(
      title: Text(l.serverBackupRestoreTitle),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: started != null
                ? [
                    Text(
                        started
                            ? l.serverBackupRestoreStarted
                            : l.serverBackupRestoreManual,
                        style: prose),
                  ]
                : [
                    Text(l.serverBackupRestoreBody, style: prose),
                    const SizedBox(height: 12),
                    RadioGroup<String>(
                      groupValue: _pick,
                      onChanged: (v) {
                        if (v != null && !_busy) setState(() => _pick = v);
                      },
                      child: Column(children: [
                        for (final b in widget.backups)
                          ChoiceCard<String>(
                              value: b['name'] as String,
                              selected: _pick == b['name'],
                              title: widget.when(b['at'] as int),
                              line: b['bad'] == true
                                  ? l.serverBackupBad
                                  : b['encrypted'] == true
                                      ? l.serverBackupLocked
                                      : ''),
                      ]),
                    ),
                    if (_locked) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _key,
                        enabled: !_busy,
                        enableSuggestions: false,
                        autocorrect: false,
                        style: OnoteType.mono.copyWith(fontSize: 13),
                        decoration: InputDecoration(
                            isDense: true, labelText: l.serverBackupRestoreKey),
                        onChanged: (_) => setState(() => tidyPastedCode(_key)),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                            onPressed: _busy ? null : _openKey,
                            child: Text(l.serverCodeOpenFile)),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _typed,
                      enabled: !_busy,
                      decoration: InputDecoration(
                          isDense: true,
                          labelText: l.serverBackupRestoreType(widget.orgName)),
                      onChanged: (_) => setState(() {}),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!,
                          style: const TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: OnoteColors.danger)),
                    ],
                  ],
          ),
        ),
      ),
      actions: started != null
          ? [
              FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.commonDone)),
            ]
          : [
              TextButton(
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  child: Text(l.commonCancel)),
              FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: OnoteColors.danger),
                  onPressed: ready ? _run : null,
                  child: Text(l.serverRestoreButton)),
            ],
    );
  }
}

/// Go back to an earlier time (Cloudflare): pick a day and time inside the
/// history, say what is replaced, ask for the server's name typed.
class _GoBackDialog extends StatefulWidget {
  const _GoBackDialog(
      {required this.orgName,
      required this.earliest,
      required this.latest,
      required this.call,
      required this.when});
  final String orgName;
  final int earliest;
  final int latest;
  final ManageCall call;
  final String Function(int) when;

  @override
  State<_GoBackDialog> createState() => _GoBackDialogState();
}

class _GoBackDialogState extends State<_GoBackDialog> {
  late DateTime _at = DateTime.fromMillisecondsSinceEpoch(widget.latest)
      .subtract(const Duration(hours: 1));
  final _typed = TextEditingController();
  bool _busy = false;
  bool _started = false;
  String? _error;

  DateTime get _first => DateTime.fromMillisecondsSinceEpoch(widget.earliest);
  DateTime get _last => DateTime.fromMillisecondsSinceEpoch(widget.latest);

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  bool get _inside => !_at.isBefore(_first) && _at.isBefore(_last);

  Future<void> _pickDay() async {
    final d = await showDatePicker(
        context: context,
        initialDate: _at.isBefore(_first) ? _first : _at,
        firstDate: DateTime(_first.year, _first.month, _first.day),
        lastDate: _last);
    if (d == null) return;
    setState(
        () => _at = DateTime(d.year, d.month, d.day, _at.hour, _at.minute));
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_at));
    if (t == null) return;
    setState(
        () => _at = DateTime(_at.year, _at.month, _at.day, t.hour, t.minute));
  }

  Future<void> _run() async {
    final l = L.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.call('POST', '/api/v1/org/rollback', body: {
        'at': _at.millisecondsSinceEpoch,
        'confirm': _typed.text.trim(),
      });
      if (mounted) setState(() => _started = true);
    } on ServerProblem catch (e) {
      if (mounted) {
        setState(() => _error = e.code == 'bad_request'
            ? l.serverRollbackErr
            : serverProblemText(l, e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final ready = !_busy && _inside && _typed.text.trim() == widget.orgName;
    return AlertDialog(
      title: Text(l.serverRollbackTitle),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _started
                ? [Text(l.serverRollbackStarted, style: prose)]
                : [
                    Text(l.serverRollbackWarn, style: prose),
                    const SizedBox(height: 8),
                    Text(l.serverRollbackBack, style: prose),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      OutlinedButton(
                          onPressed: _busy ? null : _pickDay,
                          child: Text(l.serverRollbackDay)),
                      OutlinedButton(
                          onPressed: _busy ? null : _pickTime,
                          child: Text(l.serverRollbackTime)),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                        l.serverRollbackAt(
                            widget.when(_at.millisecondsSinceEpoch)),
                        style: prose.copyWith(
                            fontWeight: FontWeight.w600, color: s.textPrimary)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _typed,
                      enabled: !_busy,
                      decoration: InputDecoration(
                          isDense: true,
                          labelText: l.serverBackupRestoreType(widget.orgName)),
                      onChanged: (_) => setState(() {}),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!,
                          style: const TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: OnoteColors.danger)),
                    ],
                  ],
          ),
        ),
      ),
      actions: _started
          ? [
              FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.commonDone)),
            ]
          : [
              TextButton(
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  child: Text(l.commonCancel)),
              FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: OnoteColors.danger),
                  onPressed: ready ? _run : null,
                  child: Text(l.serverRollbackButton)),
            ],
    );
  }
}

/// Copy to another place (docs/server/05 §8c): where the server puts a locked
/// copy of itself each day. The server tries the place before keeping it, and
/// shows the key once.
class _OffsiteDialog extends StatefulWidget {
  const _OffsiteDialog(
      {required this.orgName,
      required this.kinds,
      required this.call,
      this.kind});
  final String orgName;

  /// What this server can copy to; Google Drive and OneDrive need it to be
  /// known there.
  final List<String> kinds;

  /// The place set now, when it is being set again.
  final String? kind;
  final ManageCall call;

  @override
  State<_OffsiteDialog> createState() => _OffsiteDialogState();
}

class _OffsiteDialogState extends State<_OffsiteDialog> {
  late String _kind =
      _order.contains(widget.kind) ? widget.kind! : _order.first;

  /// The easiest first.
  late final _order = [
    for (final k in const ['google', 'microsoft', 's3', 'webdav'])
      if (widget.kinds.contains(k)) k
  ];
  bool get _drive => _kind == 'google' || _kind == 'microsoft';

  /// The code to type at Google's or Microsoft's page, while the server waits.
  Map<String, dynamic>? _code;
  Timer? _ask;
  final _url = TextEditingController();
  final _bucket = TextEditingController();
  final _region = TextEditingController();
  final _path = TextEditingController();
  final _user = TextEditingController();
  final _secret = TextEditingController();
  final _typed = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _ask?.cancel();
    for (final c in [_url, _bucket, _region, _path, _user, _secret, _typed]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _ready =>
      !_busy &&
      (_drive ||
          _url.text.trim().isNotEmpty &&
              _user.text.trim().isNotEmpty &&
              _secret.text.isNotEmpty &&
              (_kind != 's3' || _bucket.text.trim().isNotEmpty)) &&
      _typed.text.trim() == widget.orgName;

  /// Made here, so an admin whose request waits for another's yes has it too.
  final _key = newRecoveryCode();

  Future<void> _showKey() => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _BackupKeyDialog(
          backupKey: _key,
          title: L.of(context).serverArchiveKeyTitle,
          body: L.of(context).serverOffsiteKeyBody,
          warn: L.of(context).serverArchiveKeyWarn));

  Future<void> _signIn() async {
    final l = L.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await widget.call('POST', '/api/v1/org/offsite/sign-in', body: {
        'kind': _kind,
        'key': _key,
        'confirm': _typed.text.trim(),
      });
      if (!mounted) return;
      setState(() => _code = r);
      _askSoon();
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _askSoon() => _ask = Timer(
      Duration(seconds: (_code?['interval'] as num?)?.toInt() ?? 5), _askNow);

  Future<void> _askNow() async {
    final l = L.of(context);
    String? state;
    String? why;
    try {
      final r = await widget.call('GET', '/api/v1/org/offsite/sign-in');
      state = r['state'] as String?;
      why = r['why'] as String?;
    } on ServerProblem {
      /* no answer just now: the server still waits, so ask again */
    }
    if (!mounted) return;
    if (state == null || state == 'waiting') return _askSoon();
    if (state == 'done') {
      await _showKey();
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() {
      _code = null;
      _error = why == 'full'
          ? l.serverOffsiteErrFull
          : state == 'failed'
              ? l.serverOffsiteErrReach
              : l.serverOffsiteErrDeclined;
    });
  }

  Future<void> _run() async {
    final l = L.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.call('PUT', '/api/v1/org/offsite', body: {
        'kind': _kind,
        'url': _url.text.trim(),
        if (_kind == 's3') 'bucket': _bucket.text.trim(),
        if (_kind == 's3') 'region': _region.text.trim(),
        'path': _path.text.trim(),
        'user': _user.text.trim(),
        'secret': _secret.text,
        'key': _key,
        'confirm': _typed.text.trim(),
      });
      if (!mounted) return;
      await _showKey();
      if (mounted) Navigator.pop(context);
    } on ServerProblem catch (e) {
      // It starts once another admin says yes, and the key is shown only here.
      if (e.code == 'needs_approval' && mounted) await _showKey();
      if (mounted) {
        setState(() => _error = e.code == 'bad_request'
            // `why` is set when the place was tried. It does not say what
            // went wrong there, on purpose.
            ? (e.extra['why'] != null
                ? l.serverOffsiteErrReach
                : e.extra['field'] == 'url'
                    ? l.serverOffsiteErrUrl
                    : l.serverOffsiteErrField)
            : serverProblemText(l, e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label,
          {bool secret = false, bool mono = false}) =>
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TextField(
          controller: c,
          enabled: !_busy,
          obscureText: secret,
          enableSuggestions: false,
          autocorrect: false,
          style: mono ? OnoteType.mono.copyWith(fontSize: 13) : null,
          decoration: InputDecoration(isDense: true, labelText: label),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    if (_code != null) return _codeWindow(l, prose);
    return AlertDialog(
      title: Text(l.serverOffsiteButton),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.serverOffsiteHow, style: prose),
              const SizedBox(height: 10),
              RadioGroup<String>(
                groupValue: _kind,
                onChanged: (v) {
                  if (v != null && !_busy) setState(() => _kind = v);
                },
                child: Column(children: [
                  for (final k in _order)
                    ChoiceCard<String>(
                        value: k,
                        selected: _kind == k,
                        title: switch (k) {
                          'google' => l.serverOffsiteKindGoogle,
                          'microsoft' => l.serverOffsiteKindOneDrive,
                          's3' => l.serverOffsiteKindS3,
                          _ => l.serverOffsiteKindDav,
                        },
                        line: switch (k) {
                          'google' || 'microsoft' => l.serverOffsiteDriveHint,
                          's3' => l.serverOffsiteS3Hint,
                          _ => l.serverOffsiteDavHint,
                        }),
                ]),
              ),
              if (!_drive) ...[
                _field(_url, l.serverOffsiteAddress, mono: true),
                if (_kind == 's3') ...[
                  _field(_bucket, l.serverOffsiteBucket, mono: true),
                  _field(_region, l.serverOffsiteRegion, mono: true),
                ],
                _field(_path, l.serverOffsiteFolder, mono: true),
                _field(_user, l.serverOffsiteUser, mono: true),
                _field(_secret, l.serverOffsiteSecret, secret: true),
              ],
              _field(_typed, l.serverBackupRestoreType(widget.orgName)),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: const TextStyle(
                        fontSize: 12, height: 1.4, color: OnoteColors.danger)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _ready ? (_drive ? _signIn : _run) : null,
            child: Text(_drive ? l.serverOffsiteSignIn : l.serverOffsiteSave)),
      ],
    );
  }

  /// The code and the page to type it at. The server asks there whether it is
  /// done; the window closes by itself.
  Widget _codeWindow(L l, TextStyle prose) {
    final s = context.surfaces;
    final code = '${_code!['code']}';
    final url = Uri.tryParse('${_code!['url']}');
    return AlertDialog(
      title: Text(_kind == 'google'
          ? l.serverOffsiteKindGoogle
          : l.serverOffsiteKindOneDrive),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                l.serverOffsiteCodeHow(
                    url == null ? '' : '${url.host}${url.path}'),
                style: prose),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                  color: s.chrome2,
                  border: Border.all(color: s.border),
                  borderRadius: OnoteRadius.mdAll),
              child: Row(children: [
                const SizedBox(width: 40),
                Expanded(
                  child: SelectableText(code,
                      textAlign: TextAlign.center,
                      style: OnoteType.mono.copyWith(
                          fontSize: 22,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w600)),
                ),
                IconButton(
                    tooltip: l.commonCopy,
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: code)),
                    icon: const Icon(Icons.copy, size: OnoteIcon.sm)),
              ]),
            ),
            const SizedBox(height: 12),
            Text(l.serverOffsiteWaiting, style: prose),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: url?.scheme == 'https'
                ? () => unawaited(PlatformOpen.url(url.toString()))
                : null,
            child: Text(l.serverOffsiteOpenPage)),
      ],
    );
  }
}
