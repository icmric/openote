/// **Restore from an archive** (docs/server/05 §8): a new server that has
/// not been set up takes everything from an archive file instead of
/// starting empty. Nothing is replaced, because the server is empty.
///
/// The archive is the file an admin saved from the old server's updates
/// window; the key is the one shown then. This window only carries the
/// pages to the server, which opens them.
library;

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../store/fs.dart' as fsx;
import '../l10n/l10n.dart';
import '../sync/server_archive.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_setup.dart' show ServerSetup;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'code_from_file.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';

/// True when the archive was restored.
Future<bool> showRestoreArchiveDialog(BuildContext context,
        {required ServerSetup setup, required String code}) async =>
    await showOnoteDialog<bool>(
        context: context,
        builder: (_) => RestoreArchiveDialog(setup: setup, code: code)) ??
    false;

class RestoreArchiveDialog extends StatefulWidget {
  const RestoreArchiveDialog(
      {super.key, required this.setup, required this.code});

  /// The new server, already known to be waiting for its setup.
  final ServerSetup setup;

  /// Its setup code.
  final String code;

  @override
  State<RestoreArchiveDialog> createState() => _RestoreArchiveDialogState();
}

class _RestoreArchiveDialogState extends State<RestoreArchiveDialog> {
  final _key = TextEditingController();

  /// One archive file, or the numbered page files an off-server copy leaves
  /// (docs/server/05 §8c).
  List<XFile> _files = const [];
  bool _busy = false;
  String? _error;
  double? _progress;
  String? _done;

  @override
  void dispose() {
    _key.dispose();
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

  Future<void> _choose() async {
    final f = await openFiles();
    if (f.isNotEmpty && mounted) {
      setState(() => _files = [...f]..sort((a, b) => a.name.compareTo(b.name)));
    }
  }

  String _text(L l, ServerProblem e) {
    if (e.code == 'bad_request') {
      return e.extra['field'] == 'key'
          ? l.serverArchiveErrKey
          : l.serverArchiveErrDamaged;
    }
    if (e.code == 'archive_short') return l.serverArchiveErrShort;
    if (e.code == 'forbidden') return l.serverErrSetupCode;
    return serverProblemText(l, e);
  }

  Future<void> _run() async {
    final key = _key.text.trim();
    setState(() {
      _busy = true;
      _error = null;
      _progress = null;
    });
    try {
      final pages = await archivePages([for (final f in _files) fsx.File(f.path)]);
      if (pages.isEmpty) throw ServerProblem('bad_request');
      final name = await restoreArchive(
          files: pages,
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          nameNow: () async =>
              '${(await widget.setup.client.discover())['name'] ?? ''}',
          send: (line) => widget.setup.client
              .archiveImport(code: widget.code, key: key, line: line));
      if (mounted) setState(() => _done = name);
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = _text(L.of(context), e));
    } on FileSystemException {
      if (mounted) setState(() => _error = L.of(context).serverArchiveErrShort);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final done = _done;
    return AlertDialog(
      title: Text(l.serverRestoreTitle),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: done != null
              ? [Text(l.serverRestoreDone(done), style: prose)]
              : [
                  Text(l.serverRestoreBody, style: prose),
                  const SizedBox(height: 16),
                  Row(children: [
                    OutlinedButton(
                        onPressed: _busy ? null : _choose,
                        child: Text(l.serverRestoreChoose)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(_files.map((f) => f.name).join(', '),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13)),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _key,
                    enabled: !_busy,
                    enableSuggestions: false,
                    autocorrect: false,
                    style: OnoteType.mono.copyWith(fontSize: 13),
                    decoration: InputDecoration(
                        isDense: true, labelText: l.serverRestoreKey),
                    onChanged: (_) => setState(() => tidyPastedCode(_key)),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                        onPressed: _busy ? null : _openKey,
                        child: Text(l.serverCodeOpenFile)),
                  ),
                  if (_busy) ...[
                    const SizedBox(height: 12),
                    Text(l.serverRestoreWorking, style: prose),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: OnoteRadius.smAll,
                      child: LinearProgressIndicator(
                          value: _progress,
                          minHeight: 4,
                          backgroundColor: s.border,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                  ],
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
      actions: done != null
          ? [
              FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(l.commonDone)),
            ]
          : [
              TextButton(
                  onPressed: _busy ? null : () => Navigator.pop(context, false),
                  child: Text(l.commonCancel)),
              FilledButton(
                  onPressed: _busy || _files.isEmpty || _key.text.trim().isEmpty
                      ? null
                      : _run,
                  child: Text(l.serverRestoreButton)),
            ],
    );
  }
}
