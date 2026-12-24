/// **Activity**, for a server's admins: who did what, newest first
/// (docs/server/23 §9).
///
/// The server keeps every admin action in a log it cannot edit or empty. This
/// window shows the newest entries in plain words, checks on this device that
/// the log is whole and signed by the server's own key, and can save the whole
/// log to a file for an investigation.
library;

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../sync/server_account.dart';
import '../sync/server_audit.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';
import 'server_mail_dialog.dart' show showServerMailDialog;
import 'toast.dart';

Future<void> showServerActivityDialog(
        BuildContext context, ServerAccount account) =>
    showOnoteDialog<void>(
        context: context, builder: (_) => ServerActivityDialog(account));

/// The words for a big action a new admin asked for, by the server's code.
String approvalText(L l, String code) => switch (code) {
      'notebook.delete' => l.serverApprovalNotebookDelete,
      'space.archive' => l.serverApprovalSpaceArchive,
      'backup.restore' => l.serverApprovalBackupRestore,
      'backup.key' => l.serverApprovalBackupKey,
      'server.export' => l.serverApprovalServerExport,
      'server.update' => l.serverApprovalServerUpdate,
      'server.updates-settings' => l.serverApprovalUpdatesSettings,
      'signin.config' => l.serverApprovalSigninConfig,
      'signin.off' => l.serverApprovalSigninOff,
      'limits' => l.serverApprovalLimits,
      'mail.config' => l.serverApprovalMailConfig,
      'mail.off' => l.serverApprovalMailOff,
      'server.rollback' => l.serverRollbackTitle,
      'offsite.set' => l.serverOffsiteButton,
      'offsite.off' => l.serverApprovalOffsiteOff,
      _ => l.serverApprovalOther,
    };

/// One log entry as a sentence. An action the app has no words for says
/// that something changed, never a guess.
@visibleForTesting
String activityText(L l, AuditEntry e, Map<String, String> names) {
  final who = e.actor == null ? l.serverActServer : (names[e.actor] ?? '');
  final d = e.detail;
  final a = e.action;
  String name() => '${d['title'] ?? ''}';
  return switch (a) {
    'notebook.create' => l.serverActNotebookCreate(who, name()),
    'notebook.delete' => l.serverActNotebookDelete(who, name()),
    'person.role' || 'admin.propose' => l.serverActRole(who),
    'person.suspend' => l.serverActSuspend(who),
    'person.resume' => l.serverActResume(who),
    'join.approve' => l.serverActJoin(who),
    'code.make' ||
    'device.code' ||
    'person.sign-in-code' =>
      l.serverActCode(who),
    'device.revoke' => l.serverActDevice(who),
    'org.sessions-end-all' => l.serverActSignedOutAll(who),
    'server.backup' => l.serverActBackup(who),
    'server.restore' => l.serverActRestore(who),
    'server.backup-key' => l.serverActBackupKey(who),
    'server.export' => l.serverActExport(who),
    'server.updates-settings' ||
    'server.update-started' ||
    'server.update.install' =>
      l.serverActUpdate(who),
    'signin.config' ||
    'signin.off' ||
    'signin.create' ||
    'signin.link' ||
    'signin.unlink' =>
      l.serverActSignin(who),
    'admin.request' =>
      l.serverActRequest(who, approvalText(l, '${d['what'] ?? ''}')),
    'admin.request.approved' => l.serverActAgreed(who),
    'admin.request.decline' ||
    'admin.request.withdraw' =>
      l.serverActDeclined(who),
    'admin.trust' => l.serverActTrust(who),
    'org.settings' => l.serverActSettings(who),
    'join.blocked' when d['what'] == 'recovery' => l.serverActBlockedRecovery,
    'join.blocked' when d['what'] == 'device' => l.serverActBlockedDevice,
    'join.blocked' => l.serverActBlocked,
    'server.limits-cleared' when d['device'] != null =>
      l.serverActUnblockedDevice(who),
    'mail.set' || 'mail.off' => l.serverActMail(who),
    // Undone with the setup and recovery codes, no one is signed in.
    'server.rollback' => l.serverActRollback(who),
    'server.rollback-asked' => l.serverActRequest(who, l.serverRollbackTitle),
    'server.rollback-failed' => l.serverActRollbackFailed,
    'offsite.set' || 'offsite.off' || 'offsite.now' => l.serverActOffsite(who),
    'offsite.failed' => l.serverActOffsiteFailed,
    'server.limits-cleared' => l.serverActUnblocked(who),
    _ => l.serverActOther(who),
  };
}

class ServerActivityDialog extends StatefulWidget {
  const ServerActivityDialog(this.account,
      {super.key, this.debugEntries, this.debugNames, this.debugCheck});

  /// The account, or null when the screenshot test hands in the answer.
  final ServerAccount? account;

  /// What the screenshot test shows in place of asking the server.
  @visibleForTesting
  final List<AuditEntry>? debugEntries;
  @visibleForTesting
  final Map<String, String>? debugNames;
  @visibleForTesting
  final AuditCheck? debugCheck;

  @override
  State<ServerActivityDialog> createState() => _ServerActivityDialogState();
}

class _ServerActivityDialogState extends State<ServerActivityDialog> {
  List<AuditEntry>? _entries;
  Map<String, String> _names = const {};
  AuditCheck? _check;
  String? _error;
  bool _saving = false;

  ServerAudit get _audit => ServerAudit(widget.account!);

  @override
  void initState() {
    super.initState();
    if (widget.debugEntries != null) {
      _entries = widget.debugEntries;
      _names = widget.debugNames ?? const {};
      _check = widget.debugCheck;
      return;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final people = await widget.account!.manage('GET', '/api/v1/org/people');
      final names = {
        for (final p in (people['items'] as List? ?? const []))
          if (p is Map) '${p['id']}': '${p['name']}'
      };
      final entries = await _audit.latest();
      if (!mounted) return;
      setState(() {
        _names = names;
        _entries = entries;
      });
      final check = await _audit.check();
      if (mounted) setState(() => _check = check);
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    }
  }

  Future<void> _save() async {
    // stays-english: a file name
    final loc = await getSaveLocation(suggestedName: 'openote-activity.json');
    if (loc == null || !mounted) return;
    setState(() => _saving = true);
    try {
      final text = await _audit.exportFile();
      await File(loc.path).writeAsString(text);
      if (mounted) {
        ScaffoldMessenger.of(context).showToast(
            SnackBar(content: Text(L.of(context).serverActivitySaved)));
      }
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    } on FileSystemException {
      if (mounted) {
        setState(() => _error = L.of(context).serverErrGeneric);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _status(L l) {
    final c = _check;
    final s = context.surfaces;
    if (c == null) {
      return Text(l.serverActivityChecking,
          style: TextStyle(fontSize: 12, color: s.textSecondary));
    }
    if (c.intact) {
      return Text(l.serverActivityIntact(c.upTo.toString()),
          style: TextStyle(fontSize: 12, color: s.textSecondary));
    }
    final text = switch (c.problem) {
      'changed' => l.serverActivityChanged,
      'signature' => l.serverActivitySignature,
      _ => l.serverActivityCut,
    };
    return Text(text,
        style: const TextStyle(
            fontSize: 12, height: 1.4, color: OnoteColors.danger));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final locale = Localizations.localeOf(context).toString();
    final entries = _entries;
    return AlertDialog(
      title: Text(l.serverActivityTitle),
      content: SizedBox(
        width: 560,
        height: 420,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _status(l),
          const SizedBox(height: 8),
          Expanded(
            child: entries == null
                ? (_error == null
                    ? const Center(
                        child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)))
                    : const SizedBox.shrink())
                : entries.isEmpty
                    ? Text(l.serverActivityEmpty,
                        style: TextStyle(fontSize: 12, color: s.textSecondary))
                    : ListView.builder(
                        itemCount: entries.length,
                        itemBuilder: (_, i) {
                          final e = entries[i];
                          final when = DateFormat.yMMMd(locale).add_jm().format(
                              DateTime.fromMillisecondsSinceEpoch(e.at,
                                      isUtc: true)
                                  .toLocal());
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(activityText(l, e, _names),
                                      style: const TextStyle(fontSize: 13)),
                                  Text(when,
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: s.textSecondary)),
                                ]),
                          );
                        }),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!,
                  style: const TextStyle(
                      fontSize: 12, height: 1.4, color: OnoteColors.danger)),
            ),
        ]),
      ),
      actions: [
        Tooltip(
          message: l.serverMailTip,
          child: TextButton(
              onPressed: widget.account == null
                  ? () {}
                  : () => showServerMailDialog(context, widget.account!),
              child: Text(l.serverMailButton)),
        ),
        OutlinedButton(
            onPressed: _saving ? null : _save,
            child: Text(l.serverActivitySave)),
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}
