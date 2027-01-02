/// **Server backups**: for a server's admins, from its window in Settings ▸
/// Connections ▸ Servers (docs/server/05-backups.md).
///
/// Everything that keeps a copy of the server or goes back to one: the
/// host's own nightly backups, its history, one file with everything on it,
/// and the copies kept in a folder on this device and in another place. Each
/// part is shown only where the host has it, and every line is what the
/// server said: nothing is guessed.
library;

import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../export/save_where.dart';
import '../l10n/formats.dart' show formatBytes;
import '../l10n/l10n.dart';
import '../l10n/planner_words.dart';
import '../store/fs.dart' as fsx;
import '../sync/server_account.dart';
import '../sync/server_archive.dart';
import '../sync/server_archive_auto.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_setup.dart' show newRecoveryCode;
import '../theme/onote_theme.dart';
import '../viewer/viewer_mode.dart';
import '../theme/tokens.dart';
import 'choice_card.dart';
import 'code_from_file.dart';
import 'keep_code.dart';
import 'onote_dialog.dart';
import 'pick_when.dart';
import 'server_calls.dart';
import 'server_offsite_dialog.dart';
import 'toast.dart';

Future<void> showServerBackupsDialog(
        BuildContext context, ServerAccount account,
        {ArchiveCopies? copies}) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerBackupsDialog(
          orgName: account.orgName, call: account.manage, copies: copies),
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

class ServerBackupsDialog extends StatefulWidget {
  const ServerBackupsDialog(
      {super.key, required this.orgName, required this.call, this.copies});

  /// The server's name, typed by the person before anything is replaced.
  final String orgName;
  final ManageCall call;

  /// The folder copy; null where this window cannot keep one (a test).
  final ArchiveCopies? copies;

  @override
  State<ServerBackupsDialog> createState() => _ServerBackupsDialogState();
}

class _ServerBackupsDialogState extends State<ServerBackupsDialog>
    with ServerCalls {
  /// What `GET /api/v1/org/backups` said; null until asked, and `supported`
  /// is false on a host that keeps none (Cloudflare).
  Map<String, dynamic>? _b;

  /// What `GET /api/v1/org/rollback` said (Cloudflare servers keep a history).
  Map<String, dynamic>? _rb;

  /// What `GET /api/v1/org/offsite` said: the copy kept in another place.
  Map<String, dynamic>? _of;

  /// Whether every part has been asked about once.
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    await Future.wait([_seeBackups(), _askRollback(), _askOffsite()]);
    if (mounted) setState(() => _asked = true);
  }

  @override
  void dispose() {
    for (final t in _looks.values) {
      t.cancel();
    }
    super.dispose();
  }

  final _looks = <Future<void> Function(), Timer>{};

  /// Asks again in a moment, while something the server does is under way.
  void _lookAgain(Future<void> Function() ask) {
    if (!mounted) return;
    _looks[ask]?.cancel();
    _looks[ask] = Timer(const Duration(seconds: 5), ask);
  }

  String _when(int ms) =>
      dateTimeIn(L.of(context), DateTime.fromMillisecondsSinceEpoch(ms));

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

  Future<void> _backUpNow() => run(() async {
        final b = await widget.call('POST', '/api/v1/org/backups/now');
        if (mounted) setState(() => _b = b);
        if (b['running'] != null) _lookAgain(_seeBackups);
      });

  Future<void> _askRollback() async {
    try {
      final r = await widget.call('GET', '/api/v1/org/rollback');
      if (mounted) setState(() => _rb = r);
      if (r['running'] == true) _lookAgain(_askRollback);
    } on ServerProblem {
      /* an older server has no history to go back to: the part stays hidden */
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

  /// One of the copy's own buttons.
  Future<void> _offsiteCall(String method, String path) => run(() async {
        final r = await widget.call(method, path);
        if (mounted) setState(() => _of = r);
        if (r['running'] == true) _lookAgain(_askOffsite);
      });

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
        : clockIn(l, DateTime(2000, 1, 1, int.parse(time.group(1)!),
            int.parse(time.group(2)!)));
    final worked = last?['ok'] == true;
    final running = b['running'];
    final idle = !isBusy() && running == null;
    return [
      const SizedBox(height: 16),
      Text(l.serverBackupsHeading,
          style: OnoteType.uiStrong),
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
            ? body.copyWith(color: context.surfaces.danger)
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
              : body.copyWith(color: context.surfaces.danger),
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
            style: body.copyWith(color: context.surfaces.danger)),
      ],
      const SizedBox(height: 10),
      Text(l.serverBackupKeyRow,
          style: OnoteType.uiStrong),
      const SizedBox(height: 2),
      Text(
          (b['key'] as Map?)?['set'] == true
              ? l.serverBackupKeySet(
                  dateIn(l, DateTime.fromMillisecondsSinceEpoch(
                      (b['key'] as Map)['at'] as int? ?? 0)))
              : l.serverBackupKeyNone,
          style: body),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (!inServerPanel)
          OutlinedButton(
            onPressed: idle ? _makeKey : null,
            child: Text((b['key'] as Map?)?['set'] == true
                ? l.serverBackupKeyNew
                : l.serverBackupKeyMake)),
        OutlinedButton(
            onPressed: !idle
                ? null
                : _backUpNow,
            child: Text(l.serverBackupNow)),
        if (!inServerPanel && ((b['list'] as List?) ?? const []).isNotEmpty)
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
    await showOnoteDialog<void>(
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

  /// Makes a backup key and shows it once (board B8). Done waits for the tick.
  Future<void> _makeKey() async {
    String? key;
    await run(() async {
      key = (await widget.call('POST', '/api/v1/org/backups/key'))['key']
          as String?;
    });
    if (key == null || !mounted) return;
    final l = L.of(context);
    await showKeyOnce(context,
        code: key!,
        title: l.serverBackupKeyTitle,
        body: l.serverBackupKeyBody,
        warn: l.serverBackupKeyWarn);
    if (mounted) await _seeBackups();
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
          style: OnoteType.uiStrong),
      const SizedBox(height: 4),
      Text(l.serverRollbackBody(30), style: body),
      if (last != null) ...[
        const SizedBox(height: 4),
        Text(l.serverRollbackLast(_when(last['to'] as int), '${last['by']}'),
            style: body),
        if (last['kept'] == true)
          Text(
              l.serverRollbackKept(
                  dateIn(l, DateTime.fromMillisecondsSinceEpoch(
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
                onPressed: isBusy() ? null : _goBackWindow,
                child: Text(l.serverRollbackButton))),
    ];
  }

  Future<void> _goBackWindow() async {
    await showOnoteDialog<void>(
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
            style: OnoteType.uiStrong),
        const SizedBox(height: 4),
        Text(l.serverArchiveBody, style: body),
        const SizedBox(height: 8),
        if (isBusy('archive'))
          Text(l.serverArchiveSaving, style: body)
        else
          Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                  onPressed: isBusy() ? null : _saveArchive,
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
                ? body.copyWith(color: context.surfaces.danger)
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
                  onPressed: isBusy() ? null : _startCopies,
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
    await showKeyOnce(context,
        code: key,
        title: L.of(context).serverArchiveKeyTitle,
        body: L.of(context).serverArchiveAutoKeyBody,
        warn: L.of(context).serverArchiveKeyWarn);
    if (mounted) setState(() {});
  }

  /// Makes an archive key and shows it once, then asks where to save the
  /// file and writes it page by page. The key is made here and never kept.
  Future<void> _saveArchive() async {
    final l = L.of(context);
    final key = newRecoveryCode();
    await showKeyOnce(context,
        code: key,
        title: l.serverArchiveKeyTitle,
        body: l.serverArchiveKeyBody,
        warn: l.serverArchiveKeyWarn);
    if (!mounted) return;
    // stays-english: a file name
    final to = await chooseSaveLocation(suggestedName: 'openote-archive.jsonl');
    if (to == null || !mounted) return;
    await run(key: 'archive', () async {
      try {
        await saveArchive(call: widget.call, key: key, out: fsx.File(to.path));
        final saved = await finishSave(to.path);
        if (mounted && saved != null) {
          ScaffoldMessenger.of(context)
              .showToast(SnackBar(content: Text(l.serverArchiveSaved)));
        }
      } on FileSystemException {
        if (mounted) setState(() => error = l.serverErrGeneric);
      }
    });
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
                ? body.copyWith(color: context.surfaces.danger)
                : body),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (signedOut)
            OutlinedButton(
                onPressed: isBusy() ? null : _offsiteWindow,
                child: Text(l.serverOffsiteSignInAgain))
          else
            OutlinedButton(
                onPressed: isBusy() || (running && o['waiting'] != true)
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
                onPressed: isBusy() ? null : _offsiteWindow,
                child: Text(l.serverOffsiteButton))),
    ];
  }

  Future<void> _offsiteWindow() async {
    await showOnoteDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => OffsiteDialog(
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

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final body = OnoteType.ui.quiet(context);
    return dialogOrPage(context,
      title: Text(l.serverBackupsTitle),
      content: DialogBody(
        width: 440,
        loading: !_asked,
        error: error,
        children: !_asked
            ? const []
            : [
                ..._backups(l, body),
                ..._goBack(l, body),
                // A file with everything on it is saved in the app only.
                if (!inServerPanel) ..._archive(l, body),
              ],
      ),
      actions: [
        if (!InPage.of(context))
          FilledButton(
              onPressed: () => Navigator.pop(context),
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

class _RestoreBackupDialogState extends State<_RestoreBackupDialog>
    with ServerCalls {
  /// The newest one that was found whole.
  late String _pick =
      (widget.backups.where((b) => b['bad'] != true).firstOrNull ??
          widget.backups.first)['name'] as String;
  final _key = TextEditingController();
  final _typed = TextEditingController();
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
        error = L.of(context).serverCodeFileNone;
      } else {
        error = null;
        _key.text = code;
      }
    });
  }

  bool get _locked =>
      widget.backups.firstWhere((b) => b['name'] == _pick)['encrypted'] == true;

  @override
  String problemText(L l, ServerProblem e) => e.code != 'bad_request'
      ? super.problemText(l, e)
      : e.extra['reason'] == 'abandoned_time'
          ? l.serverErrPutAside
          : e.extra['field'] == 'key'
          ? l.serverBackupRestoreErrKey
          : l.serverBackupRestoreErrName;

  Future<void> _run() => run(() async {
        final r =
            await widget.call('POST', '/api/v1/org/backups/restore', body: {
          'name': _pick,
          if (_locked) 'key': _key.text.trim(),
          'confirm': _typed.text.trim(),
        });
        if (mounted) setState(() => _restarting = r['restarting'] == true);
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = OnoteType.ui.copyWith(height: 1.45, color: s.textSecondary);
    final started = _restarting;
    final ready = !isBusy() &&
        _typed.text.trim() == widget.orgName &&
        (!_locked || _key.text.trim().isNotEmpty);
    return AlertDialog(
      title: Text(l.serverBackupRestoreTitle),
      content: DialogBody(
        width: 440,
        error: error,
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
                    if (v != null && !isBusy()) setState(() => _pick = v);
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
                    enabled: !isBusy(),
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
                        onPressed: isBusy() ? null : _openKey,
                        child: Text(l.serverCodeOpenFile)),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _typed,
                  enabled: !isBusy(),
                  decoration: InputDecoration(
                      isDense: true,
                      labelText: l.serverBackupRestoreType(widget.orgName)),
                  onChanged: (_) => setState(() {}),
                ),
              ],
      ),
      actions: started != null
          ? [
              FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.commonDone)),
            ]
          : [
              TextButton(
                  onPressed: isBusy() ? null : () => Navigator.pop(context),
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

class _GoBackDialogState extends State<_GoBackDialog> with ServerCalls {
  late DateTime _at = DateTime.fromMillisecondsSinceEpoch(widget.latest)
      .subtract(const Duration(hours: 1));
  final _typed = TextEditingController();
  bool _started = false;

  DateTime get _first => DateTime.fromMillisecondsSinceEpoch(widget.earliest);
  DateTime get _last => DateTime.fromMillisecondsSinceEpoch(widget.latest);

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  bool get _inside => !_at.isBefore(_first) && _at.isBefore(_last);

  Future<void> _pickDay() async {
    final at = await pickDay(context, _at, first: _first, last: _last);
    if (at != null && mounted) setState(() => _at = at);
  }

  Future<void> _pickTime() async {
    final at = await pickTime(context, _at);
    if (at != null && mounted) setState(() => _at = at);
  }

  @override
  String problemText(L l, ServerProblem e) => e.code == 'bad_request'
      ? (e.extra['reason'] == 'abandoned_time'
          ? l.serverErrPutAside
          : l.serverRollbackErr)
      : super.problemText(l, e);

  Future<void> _run() => run(() async {
        await widget.call('POST', '/api/v1/org/rollback', body: {
          'at': _at.millisecondsSinceEpoch,
          'confirm': _typed.text.trim(),
        });
        if (mounted) setState(() => _started = true);
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = OnoteType.ui.copyWith(height: 1.45, color: s.textSecondary);
    final ready = !isBusy() && _inside && _typed.text.trim() == widget.orgName;
    return AlertDialog(
      title: Text(l.serverRollbackTitle),
      content: DialogBody(
        width: 440,
        error: error,
        children: _started
            ? [Text(l.serverRollbackStarted, style: prose)]
            : [
                Text(l.serverRollbackWarn, style: prose),
                const SizedBox(height: 8),
                Text(l.serverRollbackBack, style: prose),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(
                      onPressed: isBusy() ? null : _pickDay,
                      child: Text(l.serverRollbackDay)),
                  OutlinedButton(
                      onPressed: isBusy() ? null : _pickTime,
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
                  enabled: !isBusy(),
                  decoration: InputDecoration(
                      isDense: true,
                      labelText: l.serverBackupRestoreType(widget.orgName)),
                  onChanged: (_) => setState(() {}),
                ),
              ],
      ),
      actions: _started
          ? [
              FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.commonDone)),
            ]
          : [
              TextButton(
                  onPressed: isBusy() ? null : () => Navigator.pop(context),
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

