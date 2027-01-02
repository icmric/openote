/// **People**, for a server's admins: opened from the server window
/// (docs/server/07 §3 B2, B3; plan item 3).
///
/// Who is waiting to be let in (staff and class requests) with **Let in** and
/// **Decline**; the **join code for staff** on a School or Business server;
/// and everyone on the server with their roles. **Open** shows one person:
/// an admin gives and takes roles there (making or unmaking an admin is
/// confirmed), and **Suspend** / **Resume** is there too. A server with no
/// roles has the three choices and Suspend on the row.
/// Someone whose role lets them look after people sees the same list and
/// gives no roles.
/// Every change is sent to the server and the list then shows what the
/// server says.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../l10n/planner_words.dart';
import '../sync/device_label.dart';
import '../sync/server_blocks.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/tokens.dart';
import 'alert_popup.dart'
    show UnblockButton, blockText, blockWhen, unblockedText;
import 'compact_choice.dart';
import 'onote_dialog.dart';
import 'server_activity_dialog.dart' show approvalText;
import 'toast.dart';
import 'server_calls.dart';
import 'server_collections.dart';
import 'server_roles.dart';

Future<void> showServerPeopleDialog(
        BuildContext context, ServerAccount account) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerPeopleDialog(
          kind: account.kind,
          origin: account.origin,
          me: account.person,
          call: account.manage,
          isAdmin: account.isAdmin,
          looksAfter: account.may('people.manage')),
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
      this.blocks = const [],
      this.roles,
      this.collections = const []});
  final List<Map<String, dynamic>> people;
  final List<Map<String, dynamic>> requests;

  /// Changes of admin waiting for another admin to agree.
  final List<Map<String, dynamic>> proposals;

  /// Big actions a new admin asked for, waiting for an established admin.
  final List<Map<String, dynamic>> approvals;

  /// Whether this admin is established, so may agree to them.
  final bool canApprove;

  /// The roles of this server, or null where it has none: then a person is
  /// one of three things, chosen on their row.
  final ServerRoles? roles;

  /// The collections roles open, for an admin.
  final List<ServerCollection> collections;

  /// Networks blocked now for wrong join codes.
  final List<ServerBlock> blocks;

  /// The staff code's short form, null when there is none yet. Not used on
  /// a personal server.
  final String? staffCode;
}

class ServerPeopleDialog extends StatefulWidget {
  const ServerPeopleDialog(
      {super.key,
      required this.kind,
      required this.origin,
      required this.me,
      required this.call,
      this.isAdmin = true,
      this.looksAfter = true,
      this.debugListing});

  /// `school`, `business` or `personal`.
  final String kind;
  final String origin;

  /// This person's id on the server: their own role is not changed here.
  final String? me;
  final ManageCall call;

  /// Whether the one looking is an admin: only an admin gives roles, makes the
  /// staff code and answers other admins.
  final bool isAdmin;

  /// Whether they see everyone (`people.manage`). Without it there are only
  /// the people waiting for a team they may let into.
  final bool looksAfter;
  final PeopleListing? debugListing;

  @override
  State<ServerPeopleDialog> createState() => _ServerPeopleDialogState();
}

class _ServerPeopleDialogState extends State<ServerPeopleDialog>
    with ServerCalls {
  PeopleListing? _list;

  /// What the person typed in the search box, and the role chosen to show
  /// (null is everyone).
  String _search = '';
  String? _role;

  bool get _personal => widget.kind == 'personal';

  @override
  void initState() {
    super.initState();
    _list = widget.debugListing;
    if (_list == null) run(_load);
  }

  Future<void> _load() async {
    // Everyone, a page at a time: a search that only saw the first hundred
    // would say "no one" about the rest.
    final everyone = <Object?>[];
    String? after;
    for (var page = 0; widget.looksAfter && page < 200; page++) {
      final got = await widget.call('GET',
          after == null ? '/api/v1/org/people' : '/api/v1/org/people?after=$after');
      everyone.addAll(got['items'] as List? ?? const []);
      after = got['next'] as String?;
      if (after == null) break;
    }
    final people = <String, dynamic>{'items': everyone};
    final reqs = await widget.call('GET', '/api/v1/org/requests');
    final roles =
        _personal || !widget.looksAfter ? null : await ServerRoles.read(widget.call);
    final collections = roles == null || !widget.isAdmin
        ? const <ServerCollection>[]
        : await readCollections(widget.call);
    // Only admins may ask for these.
    var proposals = const <Map<String, dynamic>>[];
    try {
      final got = widget.isAdmin
          ? await widget.call('GET', '/api/v1/org/proposals')
          : const <String, dynamic>{};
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
      final got = widget.isAdmin
          ? await widget.call('GET', '/api/v1/org/approvals')
          : const <String, dynamic>{};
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
      if (widget.isAdmin) {
        blocks = ServerBlocks.fromJson(
                await widget.call('GET', '/api/v1/org/limits'))
            .blocks
            .where((b) => b.active)
            .toList();
      }
    } on ServerProblem {
      // A server from before this: nothing to show.
    }
    String? staff;
    if (!_personal && widget.isAdmin) {
      final codes = await widget.call('GET', '/api/v1/org/codes');
      for (final c in (codes['items'] as List? ?? const [])) {
        if (c is Map && c['scope'] == 'staff' && c['state'] == 'active') {
          staff = c['short'] as String?;
        }
      }
    }
    if (!mounted) return;
    setState(() {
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
        roles: roles,
        collections: collections,
      );
    });
  }

  /// Does something here, then shows how things stand after it.
  Future<void> _act(String key, Future<void> Function() work) =>
      run(key: key, () async {
        await work();
        await _load();
      });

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
    final busy = isBusy(id);
    final name = x['name'] as String? ?? '';
    final mine = x['mine'] == true;
    return DialogRow(// The confirm window's question, as a statement.
        (x['role'] == 'suspend'
                ? l.serverSuspendTitle(name)
                : x['role'] == 'admin'
                    ? l.serverMakeAdminTitle(name)
                    : l.serverUnmakeAdminTitle(name))
            .replaceAll(RegExp(r'[?？]$'), ''), lines: [l.serverProposalBy(x['by'] as String? ?? '')], actions: [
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
    final busy = isBusy(id);
    final mine = x['mine'] == true;
    final by = x['by'] as String? ?? '';
    final target = x['target'] as String? ?? '';
    final label = approvalText(l, x['label'] as String? ?? '');
    Future<void> decide(String what, {bool trust = false}) => _act(
        id,
        () => widget.call('POST', '/api/v1/org/approvals/$id/$what',
            body: trust ? const {'trust': true} : const {}));
    return DialogRow(target.isEmpty
            ? label
            : '$label: $target', lines: [// stays-english: a colon between two names
        l.serverProposalBy(by)], actions: [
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
        dateIn(l, day));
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

  /// Opens one person: their roles, and suspending them.
  Future<void> _openPerson(Map<String, dynamic> p, ServerRoles roles) async {
    final done = await showOnoteDialog<PersonDone>(
        context: context,
        builder: (_) => PersonRolesDialog(
            call: widget.call,
            person: p,
            roles: roles,
            isMe: p['id'] == widget.me,
            canGive: widget.isAdmin,
            collections: _list?.collections ?? const []));
    if (!mounted) return;
    switch (done) {
      case PersonDone.admin:
        await _setRole(p, p['role'] == 'admin' ? 'member' : 'admin');
      case PersonDone.suspend:
        await _suspend(p);
      case null:
        await run(_load);
    }
  }

  Widget _request(L l, Map<String, dynamic> r) {
    final id = r['id'] as String;
    final busy = isBusy(id);
    final kind = DeviceLabels.kindOf(l, r['platform'] as String? ?? '');
    return DialogRow(r['name'] as String? ?? '', lines: [[r['scope'] == 'staff' ? l.serverAskedStaff : l.serverAskedTeam, kind]
            .whereType<String>()
            .join(' · ')], actions: [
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

  /// Who the search and the role choice leave: a name, an email or a member
  /// ID that contains what was typed, and the chosen role.
  List<Map<String, dynamic>> _matching(PeopleListing list) {
    final q = _search.trim().toLowerCase();
    return [
      for (final p in list.people)
        if ((_role == null || _rolesOf(list, p).contains(_role)) &&
            (q.isEmpty ||
                [p['name'], p['email'], p['memberId']].any(
                    (v) => v is String && v.toLowerCase().contains(q))))
          p
    ];
  }

  List<String> _rolesOf(PeopleListing list, Map<String, dynamic> p) =>
      list.roles == null
          ? [p['role'] as String? ?? 'member']
          : rolesOfPerson(p);

  /// A role's name here, whether the server has roles or only the three.
  String _nameOf(L l, PeopleListing list, String role) =>
      list.roles?.title(l, role) ?? _roleName(l, role);

  /// The search box and the role choices, once there are enough people for
  /// them to help.
  List<Widget> _filters(L l, PeopleListing list) {
    if (list.people.length < 5) return const [];
    final held = <String>{for (final p in list.people) ..._rolesOf(list, p)};
    // In the order the server lists them, Admin first.
    final roles = list.roles == null
        ? (held.toList()..sort())
        : [
            for (final id in ['admin', for (final r in list.roles!.items) r.id])
              if (held.contains(id)) id
          ];
    return [
      TextField(
        decoration: InputDecoration(
            hintText: l.serverPeopleSearchHint,
            prefixIcon: const Icon(Icons.search, size: OnoteIcon.md),
            isDense: true),
        onChanged: (v) => setState(() => _search = v),
      ),
      if (roles.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Wrap(spacing: 6, runSpacing: 4, children: [
            ChoiceChip(
                label: Text(l.serverPeopleAllRoles),
                selected: _role == null,
                onSelected: (_) => setState(() => _role = null)),
            for (final r in roles)
              ChoiceChip(
                  label: Text(_nameOf(l, list, r)),
                  selected: _role == r,
                  onSelected: (_) => setState(() => _role = r)),
          ]),
        ),
    ];
  }

  Widget _person(L l, Map<String, dynamic> p) {
    final id = p['id'] as String;
    final role = p['role'] as String? ?? 'member';
    final mine = id == widget.me;
    final suspended = p['status'] == 'suspended';
    final busy = isBusy(id);
    final ask = _askLine(l, p);
    final roles = _list?.roles;
    final canTrust = ask != null && !mine && (_list?.canApprove ?? false);
    return DialogRow(p['name'] as String? ?? '', lines: [[
          p['email'],
          if (roles != null)
            rolesOfPerson(p).map((r) => roles.title(l, r)).join(', '),
          suspended ? l.serverSuspended : ask,
          if (p['web'] == true) l.deviceBrowser,
        ].whereType<String>().where((x) => x.isNotEmpty).join(' · ')], actions: [
          if (canTrust)
            Tooltip(
              message: l.serverTrustTip,
              child: TextButton(
                  onPressed: busy ? null : () => _trust(p),
                  child: Text(l.serverTrust)),
            ),
          if (roles != null)
            OutlinedButton(
                onPressed: busy ? null : () => _openPerson(p, roles),
                child: Text(l.commonOpen))
          else if (mine || _personal)
            Text(_roleName(l, role),
                style: OnoteType.small.quiet(context))
          else
            compactChoice<String>(
                context, const ['admin', 'lead', 'member'], role, (v) {
              if (!busy && v != role) _setRole(p, v);
            }, (v) => _roleName(l, v)),
          if (!mine && roles == null) ...[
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
    final shown = list == null ? const <Map<String, dynamic>>[] : _matching(list);
    return dialogOrPage(context,
      title: Text(l.sharePeople),
      content: DialogBody(
        width: 520,
        loading: list == null && error == null,
        error: error,
        children: [
          if (list != null) ...[
            if (list.requests.isNotEmpty) ...[
              DialogHeading(l.shareWaiting),
              ...list.requests.map((r) => _request(l, r)),
            ],
            if (list.approvals.isNotEmpty) ...[
              DialogHeading(l.serverApprovalsHeading),
              ...list.approvals
                  .map((x) => _approval(l, x, list.canApprove)),
            ],
            if (list.proposals.isNotEmpty) ...[
              DialogHeading(l.serverProposalsHeading),
              ...list.proposals.map((x) => _proposal(l, x)),
            ],
            if (!_personal && widget.isAdmin) ...[
              DialogHeading(l.serverInviteHeading),
              DialogRow(code ?? l.serverStaffNoCode, lines: [l.serverStaffCodeHint], actions: [
                if (code != null) ...[
                  TextButton.icon(
                      onPressed: () => _copy(code),
                      icon: const Icon(Icons.copy, size: OnoteIcon.sm),
                      label: Text(l.commonCopy)),
                  TextButton(
                      onPressed:
                          isBusy('staff') ? null : _newStaffCode,
                      child: Text(l.shareNewCode)),
                ] else
                  OutlinedButton(
                      onPressed:
                          isBusy('staff') ? null : _newStaffCode,
                      child: Text(l.shareMakeCode)),
              ]),
            ],
            for (final b in list.blocks)
              DialogRow(blockText(l, b), lines: [blockWhen(context, b)], actions: [
                if (b.canLift)
                  UnblockButton(b,
                      onPressed: isBusy('unblock')
                          ? null
                          : () => _unblock(b)),
              ]),
            if (widget.looksAfter) ...[
              DialogHeading(l.sharePeople),
              ..._filters(l, list),
              ...shown.map((p) => _person(l, p)),
            ] else if (list.requests.isEmpty)
              Text(l.serverNoOneWaiting, style: OnoteType.ui.quiet(context)),
            if (shown.isEmpty && list.people.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(l.serverPeopleNone,
                      style: OnoteType.ui.quiet(context))),
          ],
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
