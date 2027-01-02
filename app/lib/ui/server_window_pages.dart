/// The pages of a server's window (style guide §7h-3, docs/server window
/// design, 25 December 2026): **Notebooks** and **Account** for everyone;
/// **Overview**, **People** and **Server** for admins, and People for whoever a
/// role lets look after people.
///
/// Each page is a column of rows: a name and one line on the left, what can be
/// done on the right. Everything shown is what the server answered just now.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../state/own_devices_state.dart' show OwnDevicesState;
import '../sync/cloudflare_setup.dart' show workerNameOfAddress;
import '../sync/server_account.dart';
import '../sync/server_sharing.dart' show NotebookSharing, ShareRequest;
import '../theme/tokens.dart';
import '../viewer/viewer_mode.dart';
import 'add_device_dialog.dart' show showAddDeviceDialog;
import 'compact_choice.dart';
import 'join_ask_row.dart';
import 'join_server_dialog.dart' show showJoinServerDialog;
import 'onote_dialog.dart';
import 'server_activity_dialog.dart' show ServerActivityDialog;
import 'server_backups_dialog.dart' show ArchiveCopies, ServerBackupsDialog;
import 'server_browser_section.dart';
import 'server_mail_dialog.dart' show showServerMailDialog;
import 'server_collections.dart';
import 'server_notebooks.dart';
import 'server_people_dialog.dart' show ServerPeopleDialog;
import 'server_roles.dart' show RolesPage, roleName;
import 'server_team_page.dart';
import 'server_signin_dialog.dart' show ServerSignInDialog, showServerSignInDialog;
import 'server_updates_dialog.dart' show ServerUpdatesDialog;
import 'setup_server_dialog.dart' show showSetupServerDialog;
import 'new_notebook_dialog.dart';
import 'toast.dart';
import 'your_devices_dialog.dart' show showYourDevicesDialog;

/// What the window shows, read from the server.

/// Someone who asked for one notebook, and which (its id on the server).
typedef NotebookAsk = ({String notebook, ShareRequest request});

class ServerListing {
  const ServerListing(
      {required this.mine,
      required this.toJoin,
      this.othersMayAdd,
      this.shareGb,
      this.devicesUsed = 0,
      this.maxDevices,
      this.maxEditable = false,
      this.selfAddSetting,
      this.collections = const [],
      this.waiting,
      this.asked = const []});
  final List<ServerNotebook> mine;

  /// How many people wait on **People** to be let in; null when not known.
  final int? waiting;

  /// Who asked for one of this person's notebooks. They are answered on
  /// **Notebooks**, never on People.
  final List<NotebookAsk> asked;

  /// How many people wait for an answer on [page], so that a line or a dot
  /// never leads to a page that does not show them.
  int waitingOn(ServerWindowPage page) => switch (page) {
        ServerWindowPage.people => waiting ?? 0,
        ServerWindowPage.notebooks => asked.length,
        _ => 0,
      };

  /// The collections this person may see.
  final List<ServerCollection> collections;
  final List<ServerNotebook> toJoin;

  /// How many devices this person uses here, and how many one person may (an
  /// admin can change that when [maxEditable]). A web browser is not counted.
  final int devicesUsed;
  final int? maxDevices;
  final bool maxEditable;

  /// Whether people may add their own devices, for an admin; null for others.
  final bool? selfAddSetting;

  /// The owner's setting on a personal server; null when this person does
  /// not manage it.
  final bool? othersMayAdd;

  /// The space each person shared with may use, in gigabytes (admin of a personal server), or null.
  final int? shareGb;
}

/// The pages, in the order they are listed: first the ones [everyone] has.
/// The app's window and the web page that manages a server both show these.
enum ServerWindowPage {
  notebooks(everyone: true),
  account(everyone: true),
  overview,
  people,
  server;

  const ServerWindowPage({this.everyone = false});
  final bool everyone;
}

/// What a page may ask of the window that holds it.
abstract interface class ServerPageHost {
  /// Shows another page of the window.
  void openPage(ServerWindowPage page);

  AppState get app;
  ServerAccount get account;
  ServerListing? get listing;

  /// The sign-in the server offers (`google` or `microsoft`), when it does.
  String? get signInProvider;
  bool isBusy([String? key]);

  /// Does something, then shows how things stand after it.
  Future<void> act(String key, Future<void> Function() work);

  /// One server setting, changed by an admin.
  Future<void> setting(String key, Object value);
  Future<void> renameMe();
  Future<void> reload();
}

/// The name at the top of a page.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: OnoteType.uiStrong.copyWith(fontSize: 15));
}

/// A row on a page: [title], one line under it, and what can be done.
class PageRow extends StatelessWidget {
  const PageRow(this.title, {super.key, this.hint, this.action});
  final String title;
  final String? hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) => DialogSplit(
        wide: true,
        words: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: OnoteType.uiStrong),
          if (hint != null && hint!.isNotEmpty)
            Text(hint!, style: OnoteType.caption.quiet(context)),
        ]),
        actions: [if (action != null) action!],
      );
}

/// A Standard button at the end of a row, with a short tooltip saying how.
Widget rowButton(String label, VoidCallback? onPressed, {String? tip}) {
  final b = OutlinedButton(onPressed: onPressed, child: Text(label));
  return tip == null ? b : Tooltip(message: tip, child: b);
}

/// The page's name, then its rows.
class PageFrame extends StatelessWidget {
  const PageFrame(
      {super.key,
      required this.title,
      required this.children,
      this.error,
      this.onRetry});
  final String title;
  final List<Widget> children;
  final String? error;

  /// Asks again; shown under [error] when there is one.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PageTitle(title),
          ...children,
          if (error case final e?) DialogError(e),
          if (error != null && onRetry != null)
            TextButton(
                onPressed: onRetry,
                child: Text(L.of(context).serverTryAgain)),
        ]),
      );
}

// ---------------------------------------------------------------- Notebooks

/// The notebooks this person can open or join: search, **Add**, then the ones
/// outside any team, each team's under its name, and the ones to join last.
class NotebooksPage extends StatefulWidget {
  const NotebooksPage(
      {super.key, required this.host, this.error, this.onRetry});
  final ServerPageHost host;
  final String? error;

  /// Reads the list again; null when it is here or asking again cannot help.
  final VoidCallback? onRetry;

  @override
  State<NotebooksPage> createState() => _NotebooksPageState();
}

class _NotebooksPageState extends State<NotebooksPage> {
  String _search = '';

  /// The team open on this page, or null for the list.
  String? _team;

  /// The collections folded shut.
  final _folded = <String>{};

  /// Whether this person arranges collections: an organisation's admins and
  /// whoever a role lets.
  bool get _arranges =>
      _h.account.may('collections.arrange') && _h.account.kind != 'personal';

  ServerPageHost get _h => widget.host;

  bool _matches(ServerNotebook n) =>
      _search.isEmpty || n.title.toLowerCase().contains(_search.toLowerCase());

  Widget _row(ServerNotebook n) => ServerNotebookRow(n,
      onGet: _h.isBusy(n.id)
          ? null
          : () => _h.act(
              n.id, () => getServerNotebook(context, _h.app, _h.account, n)));

  /// A new notebook, started here and kept on this server from the beginning.
  Future<void> _newNotebook() async {
    final l = L.of(context);
    final m = ScaffoldMessenger.maybeOf(context);
    final choice = await promptNewNotebook(context, _h.app);
    if (choice == null || !mounted) return;
    await _h.act('new', () async {
      await _h.app.createNotebook(choice.title, sections: choice.layout.sections);
      final id = _h.app.notebookId;
      if (id == null) return;
      final problem = await _h.app.moveNotebookToServer(id, _h.account);
      if (problem != null) {
        m?.showToast(SnackBar(content: Text(l.serverErrOffline)));
      }
    });
  }

  /// Whether this person may be offered **New team**: admins and team leads
  /// of an organisation (the server says no to anyone it does not allow).
  bool get _mayMakeTeams =>
      _h.account.kind != 'personal' &&
      _h.account.may('teams.make');

  Widget _addMenu(L l) {
    final a = _h.account;
    return MenuAnchor(
      builder: (context, controller, _) => FilledButton.tonalIcon(
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.add, size: OnoteIcon.md),
        label: Text(l.serverAddMenu),
      ),
      menuChildren: [
        if (a.mayAddNotebooks && !inServerPanel)
          MenuItemButton(
              leadingIcon: const Icon(Icons.note_add_outlined, size: OnoteIcon.sm),
              onPressed: _h.isBusy('new') ? null : _newNotebook,
              child: Text(l.nbmNewEmpty)),
        if (_arranges)
          MenuItemButton(
              leadingIcon: const Icon(Icons.create_new_folder_outlined, size: OnoteIcon.sm),
              onPressed: _newCollection,
              child: Text(l.serverNewCollection)),
        if (_mayMakeTeams)
          MenuItemButton(
              leadingIcon: const Icon(Icons.groups_outlined, size: OnoteIcon.sm),
              onPressed: () async {
                final made = await showNewTeamDialog(context, a,
                    teams: a.spaces.length, app: _h.app);
                if (made && mounted) {
                  await a.ensureSession(again: true);
                  await _h.reload();
                }
              },
              child: Text(l.serverNewTeam)),
        if (!inServerPanel)
          MenuItemButton(
            leadingIcon: const Icon(Icons.vpn_key_outlined, size: OnoteIcon.sm),
            onPressed: () async {
              await showJoinServerDialog(context, _h.app,
                  messenger: ScaffoldMessenger.maybeOf(context));
              if (mounted) await _h.reload();
            },
            child: Text(l.serverJoinTitle)),
      ],
    );
  }

  Future<void> _newCollection({String? inside}) async {
    final l = L.of(context);
    final name = await promptForText(context,
        title: l.serverNewCollection,
        okLabel: l.nbCreate,
        hintText: l.serverCollectionNameHint);
    if (name == null || !mounted) return;
    await _h.act(
        'collection',
        () => _h.account.manage('POST', '/api/v1/collections',
            body: {'name': name, if (inside != null) 'parent': inside}));
  }

  Future<void> _renameCollection(ServerCollection c) async {
    final l = L.of(context);
    final name = await promptForText(context,
        title: l.navMenuRename, okLabel: l.navMenuRename, hintText: c.name);
    if (name == null || !mounted) return;
    await _h.act(
        'collection',
        // stays-english: the name of an HTTP method
        () => _h.account.manage('PATCH', '/api/v1/collections/${c.id}',
            body: {'name': name}));
  }

  Future<void> _deleteCollection(ServerCollection c) => _h.act('collection',
      () => _h.account.manage('DELETE', '/api/v1/collections/${c.id}'));

  /// Puts a notebook (`notebooks`) or a team (`spaces`) in a collection.
  Future<void> _move(String kind, String id, String? current) async {
    final to = await showMoveToCollection(
        context, _h.listing?.collections ?? const [], current);
    if (to == null || !mounted) return;
    await _h.act(
        'collection',
        () => _h.account.manage('PUT', '/api/v1/$kind/$id/collection',
            body: {'collection': to.isEmpty ? null : to}));
  }

  /// [row] with, for an admin, the button that moves it into a collection.
  Widget _movable(Widget row, String kind, String id, String? current) {
    if (!_arranges) return row;
    return Row(children: [
      Expanded(child: row),
      IconButton(
          tooltip: L.of(context).serverMoveTo,
          onPressed: () => _move(kind, id, current),
          icon: const Icon(Icons.drive_file_move_outlined, size: OnoteIcon.sm)),
    ]);
  }

  Widget _collectionHeading(ServerCollection c) {
    final l = L.of(context);
    final shut = _folded.contains(c.id);
    return Row(children: [
      Expanded(
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: () => setState(() => shut ? _folded.remove(c.id) : _folded.add(c.id)),
          child: Row(children: [
            Icon(shut ? Icons.chevron_right : Icons.expand_more,
                size: OnoteIcon.sm, color: context.surfaces.textSecondary),
            const SizedBox(width: 4),
            Expanded(child: DialogHeading(c.name)),
          ]),
        ),
      ),
      if (_arranges)
        MenuAnchor(
          builder: (context, controller, _) => IconButton(
              onPressed: () =>
                  controller.isOpen ? controller.close() : controller.open(),
              icon: const Icon(Icons.more_horiz, size: OnoteIcon.sm)),
          menuChildren: [
            if (c.parent == null)
              MenuItemButton(
                  onPressed: () => _newCollection(inside: c.id),
                  child: Text(l.serverNewCollection)),
            MenuItemButton(
                onPressed: () => _renameCollection(c),
                child: Text(l.navMenuRename)),
            MenuItemButton(
                onPressed: () => _deleteCollection(c),
                child: Text(l.serverCollectionDelete)),
          ],
        ),
    ]);
  }

  String? _teamCollection(String id) {
    for (final t in _h.account.spaces) {
      if (t['id'] == id) return t['collection'] as String?;
    }
    return null;
  }

  /// Who waits for an answer about a notebook: people who asked for one, then
  /// this person's own notebooks that a role would open because of the
  /// collection they are in (closed until they let it in).
  List<Widget> _asks(L l, ServerListing list) => [
        if (list.asked.isNotEmpty || list.mine.any((n) => n.asks.isNotEmpty))
          DialogHeading(l.shareWaiting),
        for (final x in list.asked)
          JoinAskRow(
              name: x.request.name,
              lines: [
                list.mine.where((n) => n.id == x.notebook).firstOrNull?.title ?? '',
                joinAskLine(l, x.request),
              ],
              onAnswer: _h.isBusy(x.request.id)
                  ? null
                  : (yes) => _h.act(
                      x.request.id,
                      () => NotebookSharing(_h.account, x.notebook)
                          .answer(x.request.id, yes))),
        for (final n in list.mine)
          for (final ask in n.asks)
            DialogRow(n.title, lines: [
              [
                roleName(l, ask.role, ask.name),
                ask.level == 'write' ? l.serverCanEdit : l.serverCanView,
              ].join(' · ')
            ], actions: [
              OutlinedButton(
                  onPressed: _h.isBusy(n.id)
                      ? null
                      : () => _h.act(
                          n.id,
                          () => NotebookSharing(_h.account, n.id)
                              .agree(ask.role, ask.level)),
                  child: Text(l.shareLetIn)),
            ]),
      ];

  /// What sits at one place in the tree: with [col] null the top, otherwise
  /// that collection's own teams and notebooks, then the collections inside it.
  /// While searching, or on a server with none, it is one flat list.
  List<Widget> _tree(ServerListing list, List<ServerNotebook> mine,
      Map<String, String> teams) {
    final flat = _search.isNotEmpty || list.collections.isEmpty;
    List<Widget> items(String? col) {
      final w = <Widget>[];
      for (final n in mine) {
        if (teams.containsKey(n.space)) continue;
        if (!flat && n.collection != col) continue;
        w.add(_movable(_row(n), 'notebooks', n.id, n.collection));
      }
      for (final t in teams.entries) {
        if (!mine.any((n) => n.space == t.key)) continue;
        if (!flat && _teamCollection(t.key) != col) continue;
        w.add(_movable(_teamHeading(t.key, t.value), 'spaces', t.key,
            _teamCollection(t.key)));
        w.addAll(mine.where((n) => n.space == t.key).map(_row));
      }
      return w;
    }

    if (flat) return items(null);
    final known = {for (final c in list.collections) c.id};
    List<Widget> level(String? parent) {
      final w = <Widget>[];
      final inner = list.collections.where((c) =>
          parent == null ? (c.parent == null || !known.contains(c.parent)) : c.parent == parent);
      for (final c in inner) {
        w.add(_collectionHeading(c));
        if (!_folded.contains(c.id)) {
          w.add(Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [...items(c.id), ...level(c.id)])));
        }
      }
      return w;
    }

    return [...items(null), ...level(null)];
  }

  /// A team's name over its notebooks; opens the team.
  Widget _teamHeading(String id, String name) => InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: () => setState(() => _team = id),
        child: Row(children: [
          Expanded(child: DialogHeading(name)),
          Icon(Icons.chevron_right,
              size: OnoteIcon.sm, color: context.surfaces.textSecondary),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final list = _h.listing;
    final teams = <String, String>{
      for (final t in _h.account.spaces)
        if (t['id'] is String) t['id'] as String: (t['name'] as String?) ?? ''
    };
    final mine = [...?list?.mine.where(_matches)];
    final join = [...?list?.toJoin.where(_matches)];
    final open = _team;
    if (open != null && teams.containsKey(open)) {
      return TeamPage(
          host: _h,
          spaceId: open,
          name: teams[open]!,
          notebooks: [...?list?.mine.where((n) => n.space == open)],
          onBack: () => setState(() => _team = null),
          row: _row);
    }
    return PageFrame(
        title: l.nbTitle,
        error: widget.error,
        onRetry: widget.onRetry,
        children: [
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search, size: OnoteIcon.sm),
                hintText: l.serverSearchNotebooks),
            onChanged: (v) => setState(() => _search = v.trim()),
          ),
        ),
        const SizedBox(width: 8),
        _addMenu(l),
      ]),
      if (list != null) ...[
        if (list.mine.isEmpty && list.toJoin.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(l.serverNoNotebooks,
                style: OnoteType.small.copyWith(color: s.textSecondary)),
          )
        else if (mine.isEmpty && join.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(l.serverSearchNone,
                style: OnoteType.small.copyWith(color: s.textSecondary)),
          ),
        ..._asks(l, list),
        ..._tree(list, mine, teams),
        if (join.isNotEmpty) ...[
          DialogHeading(l.serverNotebooksToJoin),
          ...join.map(_row),
        ],
      ],
    ]);
  }
}

// ------------------------------------------------------------------ Account

/// This person's own things on the server: name, devices, sign-in.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.host, this.error});
  final ServerPageHost host;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final list = host.listing;
    final a = host.account;
    return PageFrame(title: l.serverPageAccount, error: error, children: [
      if (list != null) ...[
        DialogHeading(l.serverYourName),
        Row(children: [
          Expanded(
              child: Text(a.name.isEmpty ? '–' : a.name, style: OnoteType.ui)),
          TextButton(
              onPressed: host.isBusy('name') ? null : host.renameMe,
              child: Text(l.navMenuRename)),
        ]),
        DialogHeading(l.serverYourDevices),
        Row(children: [
          Expanded(
            child: list.maxDevices == null
                ? const SizedBox.shrink()
                : Text(l.serverDevicesUsed(list.devicesUsed, list.maxDevices!),
                    style: OnoteType.ui),
          ),
          if (!inServerPanel) ...[
          rowButton(l.commonOpen, () async {
            await showYourDevicesDialog(context, host.app);
            await host.reload();
          }),
          const SizedBox(width: 8),
          FilledButton.tonal(
              onPressed: () async {
                await showAddDeviceDialog(context, host.app, account: a);
                await host.reload();
              },
              child: Text(l.serversAddDevice)),
          ],
        ]),
        if (OwnDevicesState.crossServer && !inServerPanel)
          DialogSwitch(
            title: l.yourDevicesHide,
            hint: l.yourDevicesHideHint,
            value: host.app.ownDevices.isHidden(a.org),
            onChanged: (v) {
              host.app.ownDevices.setHidden(a.org, v);
              host.reload();
            },
          ),
        // An admin has these on Server in the app, with everyone else's.
        if (inServerPanel || !a.isAdmin)
          ServerBrowserSection(account: a, own: true),
        if (host.signInProvider != null && !a.isAdmin) ...[
          const SizedBox(height: 8),
          PageRow(l.serverSignInButton,
              hint: l.serverSignInButtonTip,
              action: rowButton(l.commonOpen,
                  () => showServerSignInDialog(context, a))),
        ],
      ],
    ]);
  }
}

// ------------------------------------------------------------- Admin pages

/// A line between two parts of a page that hold several headings each, so it
/// is clear which belong together.
class PageDivider extends StatelessWidget {
  const PageDivider({super.key});

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Divider(height: 1, color: context.surfaces.border));
}

/// One section of a longer page: a heading, then a page-sized view that is as
/// tall as what it holds (the page around it scrolls).
class _Section extends StatelessWidget {
  const _Section(this.heading, this.child);
  final String? heading;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (heading != null) DialogHeading(heading!),
        InPage(child: InSection(child: child)),
      ]);
}

/// A page of two views of one thing, chosen with a row of choices (the
/// dialogs they hold are shown as pages, without a frame or Done).
class _Tabbed extends StatefulWidget {
  const _Tabbed({required this.title, required this.tabs});
  final String title;

  /// Name and view, in order.
  final List<(String, Widget Function())> tabs;

  @override
  State<_Tabbed> createState() => _TabbedState();
}

class _TabbedState extends State<_Tabbed> {
  int _at = 0;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageTitle(widget.title),
        const SizedBox(height: 8),
        Wrap(spacing: 6, children: [
          for (var i = 0; i < widget.tabs.length; i++)
            ChoiceChip(
              label: Text(widget.tabs[i].$1),
              selected: i == _at,
              onSelected: (_) => setState(() => _at = i),
            ),
        ]),
        const SizedBox(height: 8),
        // A key for each view, so its own state starts again when chosen.
        Expanded(
            child: InPage(
                key: ValueKey(_at), child: widget.tabs[_at].$2())),
      ]);
}

/// **People**: who is waiting and who is here (search by name, email or
/// member ID, filter by role), then how people sign in. **Roles** and
/// **Activity** are the other views. Each shows only to whoever may use it.
class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key, required this.host});
  final ServerPageHost host;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final a = host.account;
    return _Tabbed(title: l.sharePeople, tabs: [
      if (a.may('people.manage') || a.may('people.letIn')) (
        l.sharePeople,
        () => DialogScrollBody(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Section(
                        null,
                        ServerPeopleDialog(
                            kind: a.kind,
                            origin: a.origin,
                            me: a.person,
                            isAdmin: a.isAdmin,
                            looksAfter: a.may('people.manage'),
                            call: a.manage)),
                    // Signing in through an organisation is for organisations: a
                    // personal server shares by code and link, and says nothing of it.
                    if (a.isAdmin && a.kind != 'personal') ...[
                      const PageDivider(),
                      _Section(
                          l.serverSignInHeading,
                          ServerSignInDialog(
                              origin: a.origin,
                              isAdmin: a.isAdmin,
                              call: a.manage)),
                    ],
                  ]),
            )
      ),
      if (a.isAdmin && a.hasRoles)
        (l.serverRoles, () => RolesPage(call: a.manage)),
      if (a.may('activity.see'))
        (l.serverActivityButton, () => ServerActivityDialog(a)),
    ]);
  }
}

/// **Server**: updates, backups and safety, in reading order. What most
/// servers never change is folded under **More**.
class ServerPage extends StatefulWidget {
  const ServerPage({super.key, required this.host});
  final ServerPageHost host;

  @override
  State<ServerPage> createState() => _ServerPageState();
}

class _ServerPageState extends State<ServerPage> {
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final host = widget.host;
    final a = host.account;
    final app = host.app;
    return DialogScrollBody(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageTitle(l.serverHeading),
        _Section(
            l.serverUpdatesButton,
            ServerUpdatesDialog(
                orgName: a.orgName,
                origin: a.origin,
                call: a.manage,
                onSetUpAgain: inServerPanel ? null : () => showSetupServerDialog(context, app,
                    updateName: workerNameOfAddress(a.origin),
                    updateHost: workerNameOfAddress(a.origin) == null
                        ? Uri.tryParse(a.origin)?.host
                        : null))),
        const PageDivider(),
        _Section(
            l.serverBackupsHeading,
            ServerBackupsDialog(
                orgName: a.orgName,
                call: a.manage,
                copies: ArchiveCopies(
                    current: () => app.archiveAuto(a.org),
                    start: (folder) => app.startArchiveCopies(a, folder),
                    stop: () => app.stopArchiveCopies(a.org)))),
        const PageDivider(),
        ServerBrowserSection(account: a),
        DialogHeading(l.serverSafetyHeading),
        PageRow(l.serverMailButton,
            hint: l.serverMailTip,
            action: rowButton(
                l.commonOpen, () => showServerMailDialog(context, a))),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
              onPressed: () => setState(() => _more = !_more),
              icon: Icon(_more ? Icons.expand_less : Icons.expand_more,
                  size: OnoteIcon.sm),
              label: Text(l.serversMore)),
        ),
        if (_more) ...advancedRows(context, host),
      ]),
    );
  }
}

/// What most servers never change (the rows under **More** on the Server page).
List<Widget> advancedRows(BuildContext context, ServerPageHost host) {
  final l = L.of(context);
  final list = host.listing;
  if (list == null) return const [];
  return [
    Text(l.serverAdvancedLead, style: OnoteType.small.quiet(context)),
    if (list.maxDevices != null && list.maxEditable)
      PageRow(l.serverDevicesMaxTitle,
          hint: l.serverDevicesMaxTip,
          action: compactChoice<int>(
              context,
              {1, 2, 3, 5, 10, 15, 20, list.maxDevices!}.toList()..sort(),
              list.maxDevices!,
              (v) => host.setting('devices.max', v),
              (v) => l.serverDevicesEach(v))),
    // The number above is the whole control. This switch shows only where
    // it is off today, so its admin can still see it and turn it on.
    if (list.selfAddSetting == false)
      DialogSwitch(
        title: l.serverDevicesSelfAdd,
        hint: l.serverDevicesSelfAddHint,
        value: false,
        onChanged:
            host.isBusy('settings') ? null : (v) => host.setting('devices.selfAdd', v),
      ),
    if (list.othersMayAdd != null)
      DialogSwitch(
        title: l.serverOthersMayAdd,
        hint: l.serverOthersMayAddHint,
        value: list.othersMayAdd!,
        onChanged: host.isBusy('settings')
            ? null
            : (v) => host.setting('personal.othersMayAdd', v),
      ),
    if (list.shareGb != null)
      PageRow(l.serverShareSpace,
          hint: l.serverShareSpaceTip,
          action: compactChoice<int>(
              context,
              {1, 2, 5, 10, 20, 50, 100, list.shareGb!}.toList()..sort(),
              list.shareGb!,
              (v) => host.setting('storage.limit.member', v * 1000000000),
              (v) => l.serverSpaceEach(v))),
  ];
}
