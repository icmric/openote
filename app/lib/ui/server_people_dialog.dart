/// **People**, for a server's admins: opened from the server window
/// (docs/server/07 §3 B2, B3; plan item 3).
///
/// Who is waiting to be let in (staff and class requests) with **Let in** and
/// **Decline**; the **join code for staff** on a School or Business server;
/// and everyone on the server with their role, which an admin changes
/// (making or unmaking an admin is confirmed), and **Suspend** / **Resume**.
/// Every change is sent to the server and the list then shows what the
/// server says.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../sync/device_label.dart';
import '../sync/server_blocks.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'alert_popup.dart'
    show UnblockButton, blockText, blockWhen, unblockedText;
import 'compact_choice.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';
import 'server_activity_dialog.dart' show approvalText;
import 'server_updates_dialog.dart' show ManageCall;
import 'toast.dart';

Future<void> showServerPeopleDialog(
        BuildContext context, ServerAccount account) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerPeopleDialog(
          kind: account.kind,
          origin: account.origin,
          me: account.person,
          call: account.manage),
    );

/// What the dialog shows, read from the server.
@visibleForTesting
class PeopleListing {
  const PeopleListing(
      {required this.people,
      required this.requests,
      this.staffCode,
      this.proposals = const [],
      this.approvals = const [],
      this.canApprove = false,
      this.blocks = const []});
  final List<Map<String, dynamic>> people;
  final List<Map<String, dynamic>> requests;

  /// Changes of admin waiting for another admin to agree.
  final List<Map<String, dynamic>> proposals;

  /// Big actions a new admin asked for, waiting for an established admin.
  final List<Map<String, dynamic>> approvals;

  /// Whether this admin is established, so may agree to them.
  final bool canApprove;

  /// Networks blocked now for wrong join codes.
  final List<ServerBlock> blocks;

  /// The staff code's short form, null when there is none yet. Not used on
  /// a "Just me" server.
  final String? staffCode;
}

class ServerPeopleDialog extends StatefulWidget {
  const ServerPeopleDialog(
      {super.key,
      required this.kind,
      required this.origin,
      required this.me,
      required this.call,
      this.debugListing});

  /// `school`, `business` or `personal`.
  final String kind;
  final String origin;

  /// This person's id on the server: their own role is not changed here.
  final String? me;
  final ManageCall call;
  final PeopleListing? debugListing;

  @override
  State<ServerPeopleDialog> createState() => _ServerPeopleDialogState();
}

class _ServerPeopleDialogState extends State<ServerPeopleDialog> {
  PeopleListing? _list;
  String? _error;
  final _busy = <String>{};

  bool get _personal => widget.kind == 'personal';

  @override
  void initState() {
    super.initState();
    _list = widget.debugListing;
    if (_list == null) _load();
  }

  Future<void> _load() async {
    try {
      final people = await widget.call('GET', '/api/v1/org/people');
      final reqs = await widget.call('GET', '/api/v1/org/requests');
      // Only admins see this dialog, and only admins may ask for these.
      var proposals = const <Map<String, dynamic>>[];
      try {
        final got = await widget.call('GET', '/api/v1/org/proposals');
        proposals = [
          for (final x in (got['items'] as List? ?? const []))
            if (x is Map) x.cast<String, dynamic>()
        ];
      } on ServerProblem {
        // A server from before this: nothing is waiting.
      }
      var approvals = const <Map<String, dynamic>>[];
      var canApprove = false;
      try {
        final got = await widget.call('GET', '/api/v1/org/approvals');
        approvals = [
          for (final x in (got['items'] as List? ?? const []))
            if (x is Map) x.cast<String, dynamic>()
        ];
        canApprove = got['canApprove'] == true;
      } on ServerProblem {
        // A server from before this: nothing is waiting.
      }
      var blocks = const <ServerBlock>[];
      try {
        blocks = ServerBlocks.fromJson(
                await widget.call('GET', '/api/v1/org/limits'))
            .blocks
            .where((b) => b.active)
            .toList();
      } on ServerProblem {
        // A server from before this: nothing to show.
      }
      String? staff;
      if (!_personal) {
        final codes = await widget.call('GET', '/api/v1/org/codes');
        for (final c in (codes['items'] as List? ?? const [])) {
          if (c is Map && c['scope'] == 'staff' && c['state'] == 'active') {
            staff = c['short'] as String?;
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _error = null;
        _list = PeopleListing(
          people: [
            for (final p in (people['items'] as List? ?? const []))
              if (p is Map && p['status'] != 'erased') p.cast<String, dynamic>()
          ]..sort((a, b) => '${a['name']}'
              .toLowerCase()
              .compareTo('${b['name']}'.toLowerCase())),
          // A share code's requests are answered in that notebook's Share.
          requests: [
            for (final r in (reqs['items'] as List? ?? const []))
              if (r is Map && r['scope'] != 'notebook')
                r.cast<String, dynamic>()
          ],
          staffCode: staff,
          proposals: proposals,
          approvals: approvals,
          canApprove: canApprove,
          blocks: blocks,
        );
      });
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    }
  }

  Future<void> _act(String key, Future<void> Function() work) async {
    setState(() {
      _busy.add(key);
      _error = null;
    });
    try {
      await work();
      await _load();
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }

  String _roleName(L l, String role) => switch ((widget.kind, role)) {
        ('personal', 'admin') => l.serverRoleOwner,
        ('personal', _) => l.serverRoleGuest,
        (_, 'admin') => l.serverRoleAdmin,
        (_, 'lead') => l.serverRoleLead,
        _ => l.serverRoleMember,
      };

  Future<void> _setRole(Map<String, dynamic> p, String role) async {
    final l = L.of(context);
    final name = p['name'] as String? ?? '';
    final adminChange = role == 'admin' || p['role'] == 'admin';
    if (adminChange) {
      final ok = await confirmAction(context,
          title: role == 'admin'
              ? l.serverMakeAdminTitle(name)
              : l.serverUnmakeAdminTitle(name),
          body:
              role == 'admin' ? l.serverMakeAdminBody : l.serverUnmakeAdminBody,
          confirm: l.serverChangeRole);
      if (!ok || !mounted) return;
    }
    var waiting = false;
    await _act(p['id'] as String, () async {
      final got =
          // stays-english: an HTTP method, never shown
          await widget.call('PATCH', '/api/v1/org/people/${p['id']}', body: {
        'role': role,
        // The server asks for the name when an admin is made or unmade.
        if (adminChange) 'confirm': name,
      });
      // With two or more admins, another must agree before it happens.
      waiting = got['proposal'] != null;
    });
    if (waiting && mounted) {
      ScaffoldMessenger.maybeOf(context)
          ?.showToast(SnackBar(content: Text(l.serverProposalSent)));
    }
  }

  Widget _proposal(L l, Map<String, dynamic> x) {
    final id = x['id'] as String;
    final busy = _busy.contains(id);
    final name = x['name'] as String? ?? '';
    final mine = x['mine'] == true;
    return _row(
        // The confirm window's question, as a statement.
        (x['role'] == 'suspend'
                ? l.serverSuspendTitle(name)
                : x['role'] == 'admin'
                    ? l.serverMakeAdminTitle(name)
                    : l.serverUnmakeAdminTitle(name))
            .replaceAll(RegExp(r'[?？]$'), ''),
        l.serverProposalBy(x['by'] as String? ?? ''),
        [
          if (mine)
            TextButton(
                onPressed: busy
                    ? null
                    : () => _act(
                        id,
                        () => widget.call(
                            'POST', '/api/v1/org/proposals/$id/decline',
                            body: const {})),
                child: Text(l.serverProposalWithdraw))
          else ...[
            OutlinedButton(
                onPressed: busy
                    ? null
                    : () => _act(
                        id,
                        () => widget.call(
                            'POST', '/api/v1/org/proposals/$id/agree',
                            body: const {})),
                child: Text(l.serverProposalAgree)),
            const SizedBox(width: 4),
            TextButton(
                onPressed: busy
                    ? null
                    : () => _act(
                        id,
                        () => widget.call(
                            'POST', '/api/v1/org/proposals/$id/decline',
                            body: const {})),
                child: Text(l.shareDecline)),
          ],
        ]);
  }

  Widget _approval(L l, Map<String, dynamic> x, bool canApprove) {
    final id = x['id'] as String;
    final busy = _busy.contains(id);
    final mine = x['mine'] == true;
    final by = x['by'] as String? ?? '';
    final target = x['target'] as String? ?? '';
    final label = approvalText(l, x['label'] as String? ?? '');
    Future<void> decide(String what, {bool trust = false}) => _act(
        id,
        () => widget.call('POST', '/api/v1/org/approvals/$id/$what',
            body: trust ? const {'trust': true} : const {}));
    return _row(
        target.isEmpty
            ? label
            : '$label: $target', // stays-english: a colon between two names
        l.serverProposalBy(by),
        [
          if (mine)
            TextButton(
                onPressed: busy ? null : () => decide('decline'),
                child: Text(l.serverProposalWithdraw))
          else if (canApprove) ...[
            Tooltip(
              message: l.serverApprovalAgreeTrustTip(by),
              child: TextButton(
                  onPressed: busy ? null : () => decide('approve', trust: true),
                  child: Text(l.serverApprovalAgreeTrust)),
            ),
            const SizedBox(width: 4),
            OutlinedButton(
                onPressed: busy ? null : () => decide('approve'),
                child: Text(l.serverProposalAgree)),
            const SizedBox(width: 4),
            TextButton(
                onPressed: busy ? null : () => decide('decline'),
                child: Text(l.shareDecline)),
          ],
        ]);
  }

  Future<void> _trust(Map<String, dynamic> p) => _act(
      p['id'] as String,
      () => widget
          .call('POST', '/api/v1/org/people/${p['id']}/trust', body: const {}));

  /// The day a new admin stops being asked, or null when they are not new.
  String? _askLine(L l, Map<String, dynamic> p) {
    final until = p['askUntil'];
    if (until is! int) return null;
    final day =
        DateTime.fromMillisecondsSinceEpoch(until, isUtc: true).toLocal();
    return l.serverNewAdminUntil(
        DateFormat.yMMMd(Localizations.localeOf(context).toString())
            .format(day));
  }

  Future<void> _suspend(Map<String, dynamic> p) async {
    final l = L.of(context);
    final suspended = p['status'] == 'suspended';
    if (!suspended) {
      final ok = await confirmAction(context,
          title: l.serverSuspendTitle(p['name'] as String? ?? ''),
          body: l.serverSuspendBody,
          confirm: l.serverSuspend,
          danger: true);
      if (!ok || !mounted) return;
    }
    var waiting = false;
    await _act(p['id'] as String, () async {
      final got = await widget.call('POST',
          '/api/v1/org/people/${p['id']}/${suspended ? 'resume' : 'suspend'}',
          body: const {});
      // Suspending an admin waits for another admin when there are two or more.
      waiting = got['proposal'] != null;
    });
    if (waiting && mounted) {
      ScaffoldMessenger.maybeOf(context)
          ?.showToast(SnackBar(content: Text(l.serverProposalSent)));
    }
  }

  Future<void> _newStaffCode() => _act(
      'staff',
      () => widget
          .call('POST', '/api/v1/org/codes', body: const {'scope': 'staff'}));

  Future<void> _unblock(ServerBlock b) async {
    final l = L.of(context);
    final m = ScaffoldMessenger.maybeOf(context);
    await _act('unblock', () async {
      await widget.call('POST', '/api/v1/org/limits/clear', body: b.liftBody);
      m?.showToast(SnackBar(content: Text(unblockedText(l, b))));
    });
  }

  Future<void> _copy(String code) async {
    final l = L.of(context);
    final m = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(
        text: l.serverStaffCopyText(
            widget.origin.replaceFirst(RegExp(r'^https?://'), ''), code)));
    m?.showToast(SnackBar(content: Text(l.shareCopied)));
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: Text(text,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.surfaces.textSecondary)),
      );

  Widget _row(String title, String line, List<Widget> end) {
    final s = context.surfaces;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            if (line.isNotEmpty)
              Text(line,
                  style: TextStyle(fontSize: 11, color: s.textSecondary)),
          ]),
        ),
        ...end,
      ]),
    );
  }

  Widget _request(L l, Map<String, dynamic> r) {
    final id = r['id'] as String;
    final busy = _busy.contains(id);
    final kind = DeviceLabels.kindOf(l, r['platform'] as String? ?? '');
    return _row(
        r['name'] as String? ?? '',
        [r['scope'] == 'staff' ? l.serverAskedStaff : l.serverAskedClass, kind]
            .whereType<String>()
            .join(' · '),
        [
          OutlinedButton(
              onPressed: busy
                  ? null
                  : () => _act(
                      id,
                      () => widget.call(
                          'POST', '/api/v1/org/requests/$id/approve',
                          body: const {})),
              child: Text(l.shareLetIn)),
          const SizedBox(width: 4),
          TextButton(
              onPressed: busy
                  ? null
                  : () => _act(
                      id,
                      () => widget.call(
                          'POST', '/api/v1/org/requests/$id/decline',
                          body: const {})),
              child: Text(l.shareDecline)),
        ]);
  }

  Widget _person(L l, Map<String, dynamic> p) {
    final id = p['id'] as String;
    final role = p['role'] as String? ?? 'member';
    final mine = id == widget.me;
    final suspended = p['status'] == 'suspended';
    final busy = _busy.contains(id);
    final ask = _askLine(l, p);
    final canTrust = ask != null && !mine && (_list?.canApprove ?? false);
    return _row(
        p['name'] as String? ?? '',
        [
          suspended ? l.serverSuspended : ask,
          if (p['web'] == true) l.deviceBrowser,
        ].whereType<String>().where((x) => x.isNotEmpty).join(' · '),
        [
          if (canTrust)
            Tooltip(
              message: l.serverTrustTip,
              child: TextButton(
                  onPressed: busy ? null : () => _trust(p),
                  child: Text(l.serverTrust)),
            ),
          if (mine || _personal)
            Text(_roleName(l, role),
                style: TextStyle(
                    fontSize: 12, color: context.surfaces.textSecondary))
          else
            compactChoice<String>(
                context, const ['admin', 'lead', 'member'], role, (v) {
              if (!busy && v != role) _setRole(p, v);
            }, (v) => _roleName(l, v)),
          if (!mine) ...[
            const SizedBox(width: 4),
            TextButton(
                onPressed: busy ? null : () => _suspend(p),
                child: Text(suspended ? l.serverResume : l.serverSuspend)),
          ],
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final list = _list;
    final code = list?.staffCode;
    return AlertDialog(
      title: Text(l.sharePeople),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (list == null && _error == null)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                      child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))),
                ),
              if (list != null) ...[
                if (list.requests.isNotEmpty) ...[
                  _heading(l.shareWaiting),
                  ...list.requests.map((r) => _request(l, r)),
                ],
                if (list.approvals.isNotEmpty) ...[
                  _heading(l.serverApprovalsHeading),
                  ...list.approvals
                      .map((x) => _approval(l, x, list.canApprove)),
                ],
                if (list.proposals.isNotEmpty) ...[
                  _heading(l.serverProposalsHeading),
                  ...list.proposals.map((x) => _proposal(l, x)),
                ],
                if (!_personal) ...[
                  _heading(l.serverStaffCode),
                  _row(code ?? l.serverStaffNoCode, l.serverStaffCodeHint, [
                    if (code != null) ...[
                      TextButton.icon(
                          onPressed: () => _copy(code),
                          icon: const Icon(Icons.copy, size: OnoteIcon.sm),
                          label: Text(l.commonCopy)),
                      TextButton(
                          onPressed:
                              _busy.contains('staff') ? null : _newStaffCode,
                          child: Text(l.shareNewCode)),
                    ] else
                      OutlinedButton(
                          onPressed:
                              _busy.contains('staff') ? null : _newStaffCode,
                          child: Text(l.shareMakeCode)),
                  ]),
                ],
                for (final b in list.blocks)
                  _row(blockText(l, b), blockWhen(context, b), [
                    if (b.canLift)
                      UnblockButton(b,
                          onPressed: _busy.contains('unblock')
                              ? null
                              : () => _unblock(b)),
                  ]),
                _heading(l.sharePeople),
                ...list.people.map((p) => _person(l, p)),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!,
                      style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: OnoteColors.danger)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}
