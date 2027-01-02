/// **Roles** on an organisation's server (docs/server/30-roles.md; style guide
/// §7h-4): a name, what it lets someone do, and the collections it opens. A
/// person can hold several and they only add up.
///
/// [RolesPage] is the list and what new people get, for admins. A role opens
/// in [RoleDialog]; a person's roles in [PersonRolesDialog]. The server
/// decides everything again: what is shown here is only what it said.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/tokens.dart';
import 'compact_choice.dart';
import 'onote_dialog.dart';
import 'server_calls.dart';
import 'server_collections.dart';

/// A collection a role opens, and how far (`read` or `write`).
typedef RoleOpens = ({String collection, String level});

/// One role, as the server sent it. Someone who is not an admin is told only
/// its name and how many hold it.
class ServerRole {
  ServerRole.fromJson(Map j)
      : id = j['id'] as String? ?? '',
        name = j['name'] as String?,
        people = (j['people'] as num?)?.toInt() ?? 0,
        removable = j['removable'] == true,
        can = {
          for (final t in (j['can'] as List? ?? const []))
            if (t is String) t
        },
        opens = [
          for (final o in (j['opens'] as List? ?? const []))
            if (o is Map && o['collection'] is String)
              (
                collection: o['collection'] as String,
                level: o['level'] == 'write' ? 'write' : 'read'
              )
        ];

  final String id;

  /// Null for one that came with the server and was not renamed: the app says
  /// it in the reader's language.
  final String? name;
  final int people;
  final bool removable;
  final Set<String> can;
  final List<RoleOpens> opens;

  String title(L l) => roleName(l, id, name);
}

/// What a role is called: [name] when someone gave it one, else this app's
/// word for a role the server came with.
String roleName(L l, String id, String? name) =>
    name ??
    switch (id) {
      'admin' => l.serverRoleAdmin,
      'manager' => l.roleManager,
      'lead' => l.serverRoleLead,
      'member' => l.serverRoleMember,
      'guest' => l.roleGuest,
      _ => '',
    };

/// What someone with [role] is called on a [kind] of server. A personal server
/// has only its owner and their guests.
String roleNameOn(L l, String? kind, String role) => switch ((kind, role)) {
      ('personal', 'admin') => l.serverRoleOwner,
      ('personal', _) => l.serverRoleGuest,
      (_, 'admin' || 'lead') => roleName(l, role, null),
      _ => l.serverRoleMember,
    };

/// Every role on a server.
class ServerRoles {
  ServerRoles.fromJson(Map<String, dynamic> j)
      : items = [
          for (final x in (j['items'] as List? ?? const []))
            if (x is Map && x['id'] is String) ServerRole.fromJson(x)
        ],
        newPeople = j['default'] as String?,
        admins = (j['admins'] as num?)?.toInt() ?? 0,
        ticks = [
          for (final t in (j['permissions'] as List? ?? const []))
            if (t is String) t
        ];

  /// Reads them, or null on a server that has none (a personal one, or one
  /// from before roles). Throws any other [ServerProblem].
  static Future<ServerRoles?> read(ManageCall call) async {
    try {
      final j = await call('GET', '/api/v1/org/roles');
      final roles = ServerRoles.fromJson(j);
      // A server with roles always has at least Team lead and Member.
      return roles.items.isEmpty ? null : roles;
    } on ServerProblem catch (e) {
      if (e.code == 'not_found' || e.code == 'forbidden') return null;
      rethrow;
    }
  }

  final List<ServerRole> items;

  /// The role new people get, by id; null for someone who is not told.
  final String? newPeople;
  final int admins;

  /// What can be ticked on this server.
  final List<String> ticks;

  String title(L l, String id) =>
      roleName(l, id, items.where((r) => r.id == id).firstOrNull?.name);
}

/// A tick in words, and a tooltip where the words need one. Null for a tick
/// this app does not know: it is not shown, and saving leaves it as it was.
({String label, String? tip})? roleTick(L l, String id) => switch (id) {
      'notebooks.make' => (label: l.roleMakeNotebooks, tip: null),
      'notebooks.share' => (label: l.roleShareNotebooks, tip: null),
      'teams.make' => (label: l.roleMakeTeams, tip: null),
      'teams.run' => (label: l.roleRunTeams, tip: l.roleRunTeamsTip),
      'members.edit' => (label: l.roleMemberPages, tip: null),
      'collections.arrange' => (label: l.roleArrange, tip: null),
      'layouts.shared' => (label: l.roleLayouts, tip: null),
      'people.see' => (label: l.roleSeePeople, tip: null),
      'people.letIn' => (label: l.roleLetIn, tip: null),
      'people.manage' => (
          label: l.roleManagePeople,
          tip: l.roleManagePeopleTip
        ),
      'activity.see' => (label: l.roleActivity, tip: null),
      _ => null,
    };

String _level(L l, String level) =>
    level == 'write' ? l.serverCanEdit : l.serverCanView;

/// A collection's name, after the one it is inside.
String _collectionName(List<ServerCollection> all, String id) {
  final c = all.where((x) => x.id == id).firstOrNull;
  final up = all.where((x) => x.id == c?.parent).firstOrNull;
  return [if (up != null) up.name, c?.name ?? ''].join(' / ');
}

/// Ticks in two columns, or one when there is no room. With [onChanged] null
/// they say what someone can do and cannot be pressed.
class RoleTicks extends StatelessWidget {
  const RoleTicks(this.ids, {super.key, this.on = const {}, this.onChanged});
  final List<String> ids;
  final Set<String> on;
  final void Function(String id, bool on)? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final change = onChanged;
    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth < 420 ? box.maxWidth : box.maxWidth / 2;
      return Wrap(children: [
        for (final id in ids)
          if (roleTick(l, id) case final t?)
            SizedBox(
              width: width,
              child: change == null
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Icon(Icons.check,
                            size: OnoteIcon.sm,
                            color: context.surfaces.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(child: Text(t.label, style: OnoteType.ui)),
                      ]),
                    )
                  : _tip(
                      t.tip,
                      CheckboxListTile(
                        value: on.contains(id),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(t.label, style: OnoteType.ui),
                        onChanged: (v) => change(id, v == true),
                      )),
            ),
      ]);
    });
  }

  static Widget _tip(String? tip, Widget child) =>
      tip == null ? child : Tooltip(message: tip, child: child);
}

// ------------------------------------------------------------------ the list

/// What the page shows, read from the server.
typedef RolesListing = ({
  ServerRoles roles,
  List<ServerCollection> collections,
  List<({String domain, String role})> rules,
});

class RolesPage extends StatefulWidget {
  const RolesPage({super.key, required this.call, this.debugListing});
  final ManageCall call;

  /// For the screenshots: show this instead of asking the server.
  final RolesListing? debugListing;

  @override
  State<RolesPage> createState() => _RolesPageState();
}

class _RolesPageState extends State<RolesPage> with ServerCalls {
  late RolesListing? _list = widget.debugListing;

  @override
  void initState() {
    super.initState();
    if (_list == null) run(_load);
  }

  Future<void> _load() async {
    final roles = await ServerRoles.read(widget.call);
    if (roles == null) throw ServerProblem('upgrade_required');
    final collections = await readCollections(widget.call);
    final rules = await widget.call('GET', '/api/v1/org/sign-in/rules');
    if (!mounted) return;
    setState(() => _list = (
          roles: roles,
          collections: collections,
          rules: _rulesOf(rules),
        ));
  }

  static List<({String domain, String role})> _rulesOf(
          Map<String, dynamic> j) =>
      [
        for (final x in (j['items'] as List? ?? const []))
          if (x is Map && x['domain'] is String && x['role'] is String)
            (domain: x['domain'] as String, role: x['role'] as String)
      ];

  Future<void> _act(Future<void> Function() work) => run(() async {
        await work();
        await _load();
      });

  Future<void> _open(ServerRole? role, {ServerRole? copyOf}) async {
    final list = _list!;
    final done = await showOnoteDialog<RoleDone>(
        context: context,
        builder: (_) => RoleDialog(
            call: widget.call,
            ticks: list.roles.ticks,
            collections: list.collections,
            role: role,
            copyOf: copyOf));
    if (done == null || !mounted) return;
    await run(_load);
    if (done == RoleDone.copy && mounted) await _open(null, copyOf: role);
  }

  // stays-english: the names of HTTP methods, never shown
  Future<void> _putRules(List<({String domain, String role})> rules) =>
      _act(() => widget.call('PUT', '/api/v1/org/sign-in/rules', body: {
            'items': [
              for (final r in rules) {'domain': r.domain, 'role': r.role}
            ]
          }));

  Future<void> _addRule() async {
    final l = L.of(context);
    final domain = await promptForText(context,
        title: l.roleAfterAt,
        okLabel: l.serverAddMenu,
        hintText: 'school.edu'); // stays-english: an example address
    if (domain == null || !mounted) return;
    await _putRules([
      ..._list!.rules,
      (domain: domain, role: _list!.roles.newPeople ?? 'member')
    ]);
  }

  /// Everything but Admin, which is only ever given by hand.
  Widget _choice(L l, String current, void Function(String) set) {
    final roles = _list!.roles;
    return compactChoice<String>(
        context, [for (final r in roles.items) r.id], current, (v) {
      if (!isBusy() && v != current) set(v);
    }, (v) => roles.title(l, v));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final list = _list;
    return DialogBody(
      width: 520,
      stretch: true,
      loading: list == null && error == null,
      error: error,
      children: [
        if (list != null) ...[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
                onPressed: isBusy() ? null : () => _open(null),
                icon: const Icon(Icons.add, size: OnoteIcon.md),
                label: Text(l.roleNew)),
          ),
          DialogRow(l.serverRoleAdmin, lines: [
            [l.rolePeople(list.roles.admins), l.roleEverything].join(' · ')
          ]),
          for (final r in list.roles.items)
            DialogRow(r.title(l), lines: [
              [
                l.rolePeople(r.people),
                for (final o in r.opens)
                  _collectionName(list.collections, o.collection),
              ].join(' · ')
            ], actions: [
              OutlinedButton(
                  onPressed: isBusy() ? null : () => _open(r),
                  child: Text(l.commonOpen)),
            ]),
          DialogHeading(l.roleNewGet),
          for (final (i, rule) in list.rules.indexed)
            DialogSplit(
              words: Text('@${rule.domain}', style: OnoteType.ui),
              actions: [
                _choice(
                    l,
                    rule.role,
                    (v) => _putRules(
                        [...list.rules]..[i] = (domain: rule.domain, role: v))),
                IconButton(
                    tooltip: l.shareRemove,
                    onPressed: isBusy()
                        ? null
                        : () => _putRules([...list.rules]..removeAt(i)),
                    icon: const Icon(Icons.close, size: OnoteIcon.sm)),
              ],
            ),
          DialogSplit(
            words: Text(
                list.rules.isEmpty ? l.serverPeopleAllRoles : l.roleAnyoneElse,
                style: OnoteType.ui),
            actions: [
              _choice(
                  l,
                  list.roles.newPeople ?? 'member',
                  (v) => _act(() => widget.call(
                      'PUT', '/api/v1/org/roles/default',
                      body: {'role': v}))),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
                onPressed: isBusy() ? null : _addRule,
                child: Text(l.roleAddAddress)),
          ),
          if (list.rules.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(l.roleAddressNote,
                  style: OnoteType.caption.quiet(context)),
            ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ one role

/// How the window of one role closed: something was saved or deleted, or the
/// person wants a new role that starts as this one.
enum RoleDone { changed, copy }

/// Makes a role, or changes [role].
class RoleDialog extends StatefulWidget {
  const RoleDialog(
      {super.key,
      required this.call,
      required this.ticks,
      required this.collections,
      this.role,
      this.copyOf});
  final ManageCall call;

  /// What can be ticked on this server.
  final List<String> ticks;
  final List<ServerCollection> collections;

  /// Null to make a new one, which starts as [copyOf] when there is one.
  final ServerRole? role;
  final ServerRole? copyOf;

  @override
  State<RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends State<RoleDialog> with ServerCalls {
  final _name = TextEditingController();
  late final ServerRole? _from = widget.role ?? widget.copyOf;

  /// Kept whole, so a tick this app has no words for is never lost.
  late final Set<String> _can = {...?_from?.can};
  late final List<RoleOpens> _opens = [...?_from?.opens];
  String? _shown;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shown == null) {
      _shown = widget.role?.title(L.of(context)) ?? '';
      _name.text = _shown!;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  static bool _same(Iterable<Object> a, Iterable<Object> b) =>
      a.toSet().containsAll(b) && b.toSet().containsAll(a);

  /// Only what was changed is sent: a role nobody touched keeps following the
  /// server's settings, and its name keeps being said in everyone's language.
  Map<String, Object?> get _changes {
    final r = widget.role;
    final name = _name.text.trim();
    return {
      if (r == null || name != _shown) 'name': name,
      if (r == null || !_same(_can, r.can)) 'can': [..._can],
      if (r == null || !_same(_opens, r.opens))
        'opens': [
          for (final o in _opens) {'collection': o.collection, 'level': o.level}
        ],
    };
  }

  Future<void> _save() async {
    final r = widget.role;
    final body = _changes;
    if (body.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final ok = await run(() => r == null
        ? widget.call('POST', '/api/v1/org/roles', body: body)
        // stays-english: an HTTP method, never shown
        : widget.call('PATCH', '/api/v1/org/roles/${r.id}', body: body));
    if (ok && mounted) Navigator.pop(context, RoleDone.changed);
  }

  Future<void> _delete() async {
    final l = L.of(context);
    final r = widget.role!;
    final yes = await confirmAction(context,
        title: l.roleDeleteTitle(r.title(l)),
        body: l.roleDeleteBody,
        confirm: l.roleDelete,
        danger: true);
    if (!yes || !mounted) return;
    final ok =
        await run(() => widget.call('DELETE', '/api/v1/org/roles/${r.id}'));
    if (ok && mounted) Navigator.pop(context, RoleDone.changed);
  }

  Widget _openRow(L l, int i) {
    final o = _opens[i];
    return DialogSplit(
      words: Text(_collectionName(widget.collections, o.collection),
          style: OnoteType.uiStrong),
      actions: [
        compactChoice<String>(
            context,
            const ['read', 'write'],
            o.level,
            (v) => setState(
                () => _opens[i] = (collection: o.collection, level: v)),
            (v) => _level(l, v)),
        IconButton(
            tooltip: l.shareRemove,
            onPressed: () => setState(() => _opens.removeAt(i)),
            icon: const Icon(Icons.close, size: OnoteIcon.sm)),
      ],
    );
  }

  Widget _addCollection(L l) {
    final left = [
      for (final c in widget.collections)
        if (!_opens.any((o) => o.collection == c.id))
          (id: c.id, name: _collectionName(widget.collections, c.id))
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return Align(
      alignment: Alignment.centerLeft,
      child: MenuAnchor(
        builder: (context, controller, _) => OutlinedButton(
            onPressed: left.isEmpty
                ? null
                : () =>
                    controller.isOpen ? controller.close() : controller.open(),
            child: Text(l.roleAddCollection)),
        menuChildren: [
          for (final c in left)
            MenuItemButton(
                onPressed: () => setState(
                    () => _opens.add((collection: c.id, level: 'read'))),
                child: Text(c.name)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final role = widget.role;
    final note = OnoteType.caption.quiet(context);
    return dialogOrPage(
      context,
      title: Text(role == null ? l.roleNew : _shown ?? ''),
      onSubmit: isBusy() || _name.text.trim().isEmpty ? null : _save,
      content: DialogBody(
        width: 480,
        stretch: true,
        error: error,
        children: [
          TextField(
            controller: _name,
            autofocus: role == null,
            maxLength: 60,
            decoration: InputDecoration(
                isDense: true, hintText: l.roleNameHint, counterText: ''),
            onChanged: (_) => setState(() {}),
          ),
          DialogHeading(l.roleCan),
          RoleTicks(widget.ticks,
              on: _can,
              onChanged: (id, on) =>
                  setState(() => on ? _can.add(id) : _can.remove(id))),
          DialogHeading(l.roleOpens),
          for (var i = 0; i < _opens.length; i++) _openRow(l, i),
          if (widget.collections.isEmpty)
            Text(l.roleNoCollections, style: note)
          else
            _addCollection(l),
          if (_opens.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(l.roleOwnNote, style: note),
          ],
        ],
      ),
      actions: [
        // On a phone the two pairs go under each other.
        SizedBox(
          width: double.infinity,
          child: Wrap(alignment: WrapAlignment.spaceBetween, children: [
            Wrap(spacing: 4, children: [
              if (role != null)
                TextButton(
                    onPressed: isBusy()
                        ? null
                        : () => Navigator.pop(context, RoleDone.copy),
                    child: Text(l.roleCopy)),
              if (role != null && role.removable)
                TextButton(
                    style: TextButton.styleFrom(
                        foregroundColor: context.surfaces.danger),
                    onPressed: isBusy() ? null : _delete,
                    child: Text(l.roleDelete)),
            ]),
            Wrap(spacing: 8, children: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.commonCancel)),
              FilledButton(
                  onPressed:
                      isBusy() || _name.text.trim().isEmpty ? null : _save,
                  child: Text(l.serverSignInSave)),
            ]),
          ]),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- one person

/// What the list of people does after a person's window closes.
enum PersonDone { admin, suspend }

/// One person: their roles, and what those come to. Each press is sent at
/// once and the window then shows what the server says.
class PersonRolesDialog extends StatefulWidget {
  const PersonRolesDialog(
      {super.key,
      required this.call,
      required this.person,
      required this.roles,
      required this.isMe,
      required this.canGive,
      this.collections = const []});
  final ManageCall call;

  /// As the list of people has them.
  final Map<String, dynamic> person;
  final ServerRoles roles;
  final bool isMe;

  /// Whether the one looking gives roles: an admin.
  final bool canGive;
  final List<ServerCollection> collections;

  @override
  State<PersonRolesDialog> createState() => _PersonRolesDialogState();
}

class _PersonRolesDialogState extends State<PersonRolesDialog>
    with ServerCalls {
  late List<String> _has = rolesOfPerson(widget.person);

  bool get _admin => _has.contains('admin');

  Future<void> _toggle(String id) => run(() async {
        final next = [..._has];
        next.contains(id) ? next.remove(id) : next.add(id);
        final r = await widget.call(
            // stays-english: an HTTP method, never shown
            'PUT',
            '/api/v1/org/people/${widget.person['id']}/roles',
            body: {'roles': next});
        final got = r['roles'];
        if (got is! List) throw ServerProblem('bad_answer');
        if (mounted) setState(() => _has = [...got.whereType<String>()]);
      });

  Widget _chip(L l, String id, String name) => FilterChip(
        label: Text(name),
        selected: _has.contains(id),
        onSelected:
            isBusy() || !widget.canGive || (id == 'admin' && widget.isMe)
                ? null
                : (_) => id == 'admin'
                    ? Navigator.pop(context, PersonDone.admin)
                    : _toggle(id),
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final p = widget.person;
    final held = [
      for (final r in widget.roles.items)
        if (_has.contains(r.id)) r
    ];
    final can = {for (final r in held) ...r.can};
    // The furthest any of their roles goes, and which role that is.
    final opens = <String, ({String level, ServerRole role})>{};
    for (final r in held) {
      for (final o in r.opens) {
        if (o.level == 'write' || !opens.containsKey(o.collection)) {
          opens[o.collection] = (level: o.level, role: r);
        }
      }
    }
    final email = p['email'] as String? ?? '';
    final suspended = p['status'] == 'suspended';
    return dialogOrPage(
      context,
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p['name'] as String? ?? ''),
        if (email.isNotEmpty)
          Text(email,
              style: OnoteType.small
                  .quiet(context)
                  .copyWith(fontWeight: FontWeight.normal)),
      ]),
      content: DialogBody(
        width: 440,
        stretch: true,
        error: error,
        children: [
          DialogHeading(l.serverRoles),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _chip(l, 'admin', l.serverRoleAdmin),
            for (final r in widget.roles.items) _chip(l, r.id, r.title(l)),
          ]),
          if (_admin || can.isNotEmpty) ...[
            DialogHeading(l.roleCan),
            if (_admin)
              Text(l.roleEverything, style: OnoteType.ui)
            else
              RoleTicks([
                for (final t in widget.roles.ticks)
                  if (can.contains(t)) t
              ]),
          ],
          if (opens.isNotEmpty) ...[
            DialogHeading(l.roleOpens),
            for (final o in opens.entries)
              DialogRow(_collectionName(widget.collections, o.key), lines: [
                l.roleFrom(o.value.role.title(l))
              ], actions: [
                Text(_level(l, o.value.level),
                    style: OnoteType.small.quiet(context)),
              ]),
          ],
        ],
      ),
      actions: [
        Row(children: [
          // Someone who looks after people is refused an admin, so is not
          // offered one.
          if (!widget.isMe && (widget.canGive || !_admin))
            TextButton(
                onPressed: isBusy()
                    ? null
                    : () => Navigator.pop(context, PersonDone.suspend),
                child: Text(suspended ? l.serverResume : l.serverSuspend)),
          const Spacer(),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonDone)),
        ]),
      ],
    );
  }
}

/// The ids of the roles a person in the server's list holds.
List<String> rolesOfPerson(Map<String, dynamic> p) => switch (p['roles']) {
      final List r => [...r.whereType<String>()],
      _ => [p['role'] as String? ?? 'member'],
    };
