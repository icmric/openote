/// **Activity**, for a server's admins: who did what, newest first
/// (docs/server/23 §9).
///
/// The server keeps every admin action in a log it cannot edit or empty. This
/// window shows the newest entries in plain words, checks on this device that
/// the log is whole and signed by the server's own key, and can save the whole
/// log to a file for an investigation.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../export/save_where.dart';
import '../l10n/l10n.dart';
import '../l10n/planner_words.dart';
import '../store/atomic_write.dart' show atomicWriteBytes;
import '../sync/server_account.dart';
import '../sync/server_audit.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'server_mail_dialog.dart' show showServerMailDialog;
import 'toast.dart';
import 'server_calls.dart';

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
      'roles' => l.serverApprovalRoles,
      'signin.custom' => l.serverApprovalSigninCustom,
      'signin.custom.off' => l.serverApprovalSigninCustomOff,
      'signin.orgs' => l.serverApprovalSigninOrgs,
      _ => l.serverApprovalOther,
    };

/// One log entry as a sentence. An action the app has no words for says
/// that something changed, never a guess.
@visibleForTesting
String activityText(L l, AuditEntry e, Map<String, String> names) {
  final who = e.actor == null ? l.serverActServer : (names[e.actor] ?? l.serverActSomeone);
  final d = e.detail;
  final a = e.action;
  String name() => '${d['title'] ?? ''}';
  return switch (a) {
    'notebook.create' => l.serverActNotebookCreate(who, name()),
    'notebook.delete' => l.serverActNotebookDelete(who, name()),
    'person.role' || 'person.roles' => l.serverActRole(who),
    'role.create' ||
    'role.update' ||
    'role.delete' ||
    'role.default' ||
    'signin.rules' =>
      l.serverActRoles(who),
    'notebook.agree' => l.serverActAgree(who),
    'person.suspend' => l.serverActSuspend(who),
    'person.resume' => l.serverActResume(who),
    'join.approve' => l.serverActJoin(who),
    'person.rename' => l.serverActRename(who),
    // Nobody yet: the one asking is not on the server.
    'join.request' => l.serverActJoinAsk(
        e.actor == null ? l.serverActSomeone : who),
    'join.decline' => l.serverActJoinDecline(who),
    'code.make' => l.serverActCode(who),
    'code.pause' => l.serverActCodePause(who),
    'code.resume' => l.serverActCodeResume(who),
    'device.code' => l.serverActCodeDevice(who),
    'person.sign-in-code' => l.serverActCodePerson(who),
    'notebook.share.add' => l.serverActShare(who),
    'notebook.share.level' => l.serverActShareChange(who),
    'notebook.share.remove' => l.serverActShareRemove(who),
    'notebook.share.stop' => l.serverActShareStop(who),
    'notebook.grants' => l.serverActAccess(who),
    'notebook.discover' => l.serverActDiscover(who),
    'notebook.web' when d['on'] == true => l.serverActWebOn(who),
    'notebook.web' when d['on'] == false => l.serverActWebOff(who),
    'link.expiry.set' => l.serverActLinkEnds(who),
    'link.passcode.new' ||
    'link.passcode.set' =>
      l.serverActLinkPasscode(who),
    'link.passcode.locked' => l.serverActLinkBlocked,
    'link.viewers.start' => l.serverActLinkViewed,
    'notebook.update' when d['title'] == true => l.serverActNotebookRename(who),
    'notebook.update' when d['state'] == 'archived' =>
      l.serverActNotebookArchive(who),
    'notebook.update' when d['state'] == 'active' =>
      l.serverActNotebookBack(who),
    'notebook.collection' => l.serverActNotebookMove(who),
    'space.create' => l.serverActTeamCreate(who),
    'space.update' => l.serverActTeamChange(who),
    'space.archive' => l.serverActTeamArchive(who),
    'space.restore' => l.serverActTeamBack(who),
    'space.delete' => l.serverActTeamDelete(who),
    'space.handover' => l.serverActTeamHandover(who),
    'space.collection' => l.serverActTeamMove(who),
    'space.member-add' => l.serverActTeamAdd(who),
    'space.member-update' => l.serverActTeamRole(who),
    'space.member-remove' => l.serverActTeamRemove(who),
    'space.leave' => l.serverActTeamLeave(who),
    'collection.create' => l.serverActCollectionCreate(who),
    'collection.update' => l.serverActCollectionChange(who),
    'collection.delete' => l.serverActCollectionDelete(who),
    'device.revoke' => l.serverActDevice(who),
    'org.sessions-end-all' => l.serverActSignedOutAll(who),
    'server.backup' => l.serverActBackup(who),
    'server.restore' => l.serverActRestore(who),
    'server.backup-key' => l.serverActBackupKey(who),
    'server.restore-failed' => l.serverActRestoreFailed(who),
    'server.export' || 'org.archive' => l.serverActExport(who),
    'server.updates-settings' => l.serverActUpdateAuto(who),
    'server.update-started' => l.serverActUpdateStart(who),
    'server.update.installed' when d['version'] is String =>
      l.serverActUpdated(d['version'] as String),
    'server.update.installed' => l.serverActUpdate(who),
    'server.update.failed' => l.serverActUpdateFailed,
    'org.setup' => l.serverActSetup(who),
    'org.recovery' => l.serverActRecovery,
    'org.restored' => l.serverActFromArchive,
    'audit.carried' => l.serverActLogKept,
    'audit.carry-skipped' => l.serverActLogNotKept,
    'signin' => l.serverActSignedIn(who),
    'signin.create' => l.serverActSignedInNew(who),
    'signin.link' => l.serverActSigninLink(who),
    'signin.unlink' => l.serverActSigninUnlink(who),
    'signin.config' || 'signin.off' => l.serverActSignin(who),
    'signin.custom' => l.serverActSigninCustom(who),
    'signin.custom.off' => l.serverActSigninCustomOff(who),
    'signin.orgs' => l.serverActSigninOrgs(who),
    'admin.request' =>
      l.serverActRequest(who, approvalText(l, '${d['what'] ?? ''}')),
    'admin.request.approved' => l.serverActAgreed(who),
    'admin.request.failed' ||
    'admin.request.void' =>
      l.serverActRequestFailed(who),
    'admin.request.decline' ||
    'admin.decline' =>
      l.serverActDeclined(who),
    'admin.request.withdraw' ||
    'admin.withdraw' =>
      l.serverActWithdraw(who),
    'admin.propose' => l.serverActPropose(who),
    'admin.trust' => l.serverActTrust(who),
    'org.settings' => l.serverActSettings(who),
    'panel.sign-in' => l.serverActWebIn(who),
    'panel.sign-out' => l.serverActWebOut(who),
    'passkey.add' => l.serverActPasskeyAdd(who),
    'passkey.remove' => l.serverActPasskeyRemove(who),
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
    'server.rollback-kept' => l.serverActRollbackKept,
    'offsite.set' || 'offsite.off' || 'offsite.now' => l.serverActOffsite(who),
    'offsite.failed' => l.serverActOffsiteFailed,
    'server.limits-cleared' => l.serverActUnblocked(who),
    _ => l.serverActOther(who),
  };
}

/// The person [e] was done to, when the log says and it is not who did it.
String? _personOf(AuditEntry e) {
  final d = e.detail;
  final id = switch (e.action) {
    'space.handover' => d['to'],
    _ when d['person'] is String => d['person'],
    _ when e.target.startsWith('person:') => e.target.substring(7),
    _ => null,
  };
  return id is String && id != e.actor ? id : null;
}

/// Who or what [e] was about, or null when the log doesn't say or the app
/// doesn't know the name.
@visibleForTesting
String? activityAbout(L l, AuditEntry e, Map<String, String> names) {
  final d = e.detail;
  final name = switch (e.action) {
    'role.create' ||
    'role.update' ||
    'role.delete' ||
    'collection.create' ||
    'collection.update' ||
    'collection.delete' =>
      d['name'],
    // `admin.request` says it in its own sentence.
    'admin.request.approved' ||
    'admin.request.failed' ||
    'admin.request.void' ||
    'admin.request.decline' ||
    'admin.request.withdraw' =>
      d['what'] is String ? approvalText(l, d['what'] as String) : null,
    _ => names[_personOf(e)],
  };
  return name is String && name.isNotEmpty ? name : null;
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

class _ServerActivityDialogState extends State<ServerActivityDialog>
    with ServerCalls {
  List<AuditEntry>? _entries;
  Map<String, String> _names = const {};
  AuditCheck? _check;

  /// Checking, saving and alerts are for admins. A role can let someone read
  /// the log.
  bool get _admin => widget.account?.isAdmin ?? true;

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
    run(_load);
  }

  Future<void> _load() async {
    final entries = await _audit.latest();
    // The log says who did it, and who it was about. An older server leaves
    // some out, and an admin may ask for the first hundred people there.
    final names = <String, String>{
      for (final e in entries) ...{
        if (e.actor != null && e.actorName != null) e.actor!: e.actorName!,
        ...e.names,
      }
    };
    if (_admin &&
        entries.any((e) => [e.actor, _personOf(e)]
            .any((id) => id != null && !names.containsKey(id)))) {
      final people = await widget.account!.manage('GET', '/api/v1/org/people');
      for (final p in (people['items'] as List? ?? const [])) {
        if (p is Map) names.putIfAbsent('${p['id']}', () => '${p['name']}');
      }
    }
    if (!mounted) return;
    setState(() {
      _names = names;
      _entries = entries;
    });
    if (!_admin) return;
    final check = await _audit.check();
    if (mounted) setState(() => _check = check);
  }

  Future<void> _save() async {
    // stays-english: a file name
    final to = await chooseSaveLocation(suggestedName: 'openote-activity.json');
    if (to == null || !mounted) return;
    await run(key: 'save', () async {
      try {
        final text = await _audit.exportFile();
        await atomicWriteBytes(to.path, utf8.encode(text));
        final saved = await finishSave(to.path);
        if (mounted && saved != null) {
          ScaffoldMessenger.of(context).showToast(
              SnackBar(content: Text(L.of(context).serverActivitySaved)));
        }
      } on FileSystemException {
        if (mounted) {
          setState(() => error = L.of(context).serverErrGeneric);
        }
      }
    });
  }

  Widget _status(L l) {
    final c = _check;
    final s = context.surfaces;
    if (c == null) {
      return Text(l.serverActivityChecking,
          style: OnoteType.small.copyWith(color: s.textSecondary));
    }
    if (c.intact) {
      return Text(l.serverActivityIntact(c.upTo.toString()),
          style: OnoteType.small.copyWith(color: s.textSecondary));
    }
    final text = switch (c.problem) {
      'changed' => l.serverActivityChanged,
      'signature' => l.serverActivitySignature,
      _ => l.serverActivityCut,
    };
    return Text(text,
        style: OnoteType.small.danger(context));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final entries = _entries;
    final page = InPage.of(context);
    return dialogOrPage(context,
      title: Text(l.serverActivityTitle),
      content: SizedBox(
        width: page ? double.infinity : 560,
        height: page ? double.infinity : 420,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (_admin) ...[
            _status(l),
            const SizedBox(height: 8),
          ],
          Expanded(
            child: entries == null
                ? (error == null
                    ? const Center(
                        child: WorkingRing())
                    : const SizedBox.shrink())
                : entries.isEmpty
                    ? Text(l.serverActivityEmpty,
                        style: OnoteType.small.copyWith(color: s.textSecondary))
                    : ListView.builder(
                        itemCount: entries.length,
                        itemBuilder: (_, i) {
                          final e = entries[i];
                          final time = dateTimeIn(
                              l, DateTime.fromMillisecondsSinceEpoch(e.at));
                          final about = activityAbout(l, e, _names);
                          final when = about == null
                              ? time
                              : l.serverActAbout(about, time);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(activityText(l, e, _names),
                                      style: OnoteType.ui),
                                  Text(
                                      e.inBrowser
                                          ? '$when · ${l.serverActInBrowser}'
                                          : when,
                                      style: OnoteType.caption.copyWith(
                                              color: s.textSecondary)),
                                ]),
                          );
                        }),
          ),
          if (error != null) DialogError(error!, top: 8),
        ]),
      ),
      actions: [
        if (_admin) Tooltip(
          message: l.serverMailTip,
          child: TextButton(
              onPressed: widget.account == null
                  ? () {}
                  : () => showServerMailDialog(context, widget.account!),
              child: Text(l.serverMailButton)),
        ),
        if (_admin) OutlinedButton(
            onPressed: isBusy('save') ? null : _save,
            child: Text(l.serverActivitySave)),
        if (!page)
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonClose)),
      ],
    );
  }
}
