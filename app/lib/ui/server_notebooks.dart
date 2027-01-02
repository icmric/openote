/// **A server's notebooks, as one person sees them**: the ones they can open
/// and the ones anyone on the server can find, each with what can be done
/// about it here. Shown in the server's own window and in Join with a code
/// (style guide §7j).
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/tokens.dart';
import '../viewer/viewer_mode.dart';
import 'onote_dialog.dart';
import 'toast.dart';
import 'server_calls.dart';

/// One notebook on a server.
class ServerNotebook {
  const ServerNotebook(
      {required this.id,
      required this.title,
      this.owner,
      this.level,
      this.here = false,
      this.joinLevel,
      this.open = false,
      this.waiting = false,
      this.space,
      this.collection,
      this.sharedBy,
      this.sharedAt,
      this.asks = const []});

  final String id;
  final String title;
  final String? owner;

  /// Who shared it with this person (or let them in), and when, as the
  /// server says. A notebook given in the last week and not yet on this
  /// device is marked new.
  final String? sharedBy;
  final DateTime? sharedAt;

  bool get isNew =>
      !here &&
      level != null &&
      sharedAt != null &&
      DateTime.now().difference(sharedAt!) < const Duration(days: 7);

  /// The roles that would open this person's own notebook because of its
  /// collection, once they let them in ([name] null for the app's own word).
  final List<({String role, String? name, String level})> asks;

  /// The team it belongs to, when it is a team's notebook.
  final String? space;

  /// The collection it is in, when it is in one (a team's notebooks go with their team).
  final String? collection;

  /// What this person has of it (`read`, `write`, `manage`), null when they
  /// can only find it.
  final String? level;
  final bool here;

  /// For one they can find: what joining gives, whether anyone is let in at
  /// once ([open]), and whether they asked and wait for the owner.
  final String? joinLevel;
  final bool open;
  final bool waiting;
}

/// The notebooks a person can open, and the ones they can only find.
typedef ServerNotebooks = ({
  List<ServerNotebook> mine,
  List<ServerNotebook> toJoin
});

/// Asks [a]'s server, by title. Throws [ServerProblem].
Future<ServerNotebooks> readServerNotebooks(
    AppState app, ServerAccount a) async {
  final session = await a.ensureSession(again: true);
  app.rememberClasses(a, session);
  final found = await a.discoverable();
  final mine = <ServerNotebook>[];
  for (final n in session.notebooks) {
    final id = n['id'];
    if (id is! String || n['state'] == 'deleted') continue;
    final f = found.where((x) => x['id'] == id).firstOrNull;
    mine.add(ServerNotebook(
        id: id,
        title: n['title'] as String? ?? '',
        owner: f?['owner'] as String?,
        level: n['level'] as String? ?? 'read',
        space: n['space'] as String?,
        collection: n['collection'] as String?,
        sharedBy: n['sharedBy'] as String?,
        sharedAt: n['sharedAt'] is int && (n['sharedAt'] as int) > 0
            ? DateTime.fromMillisecondsSinceEpoch(n['sharedAt'] as int)
            : null,
        asks: [
          for (final x in (n['asks'] as List? ?? const []))
            if (x is Map && x['role'] is String)
              (
                role: x['role'] as String,
                name: x['name'] as String?,
                level: x['level'] == 'write' ? 'write' : 'read'
              )
        ],
        here: app.hasServerNotebook(a, id)));
  }
  final toJoin = [
    for (final x in found)
      if (x['have'] == null)
        ServerNotebook(
            id: x['id'] as String,
            title: x['title'] as String? ?? '',
            owner: x['owner'] as String?,
            joinLevel: x['level'] as String? ?? 'read',
            open: x['mode'] == 'open',
            waiting: x['waiting'] == true)
  ];
  int byTitle(ServerNotebook x, ServerNotebook y) =>
      x.title.toLowerCase().compareTo(y.title.toLowerCase());
  return (mine: mine..sort(byTitle), toJoin: toJoin..sort(byTitle));
}

/// Brings [n] onto this device, joining it first when this person can only
/// find it, and says so. Throws [ServerProblem].
Future<void> getServerNotebook(BuildContext context, AppState app,
    ServerAccount a, ServerNotebook n) async {
  final m = ScaffoldMessenger.maybeOf(context);
  final l = L.of(context);
  if (n.level == null && !await a.joinDiscoverable(n.id)) {
    // The app keeps asking, and brings it in when its owner lets them in.
    app.watchServerJoin(a).ignore();
    return;
  }
  if (await app.addServerNotebook(a, n.id)) {
    m?.showToast(SnackBar(
        content: Text(n.level == null
            ? l.serverJoined(n.title)
            : l.serverAddedToDevice(n.title))));
  }
}

/// One notebook, with the button that brings it here. [onGet] is null while
/// that is under way. When it is narrow the button is its icon alone.
class ServerNotebookRow extends StatelessWidget {
  const ServerNotebookRow(this.n, {super.key, required this.onGet});

  final ServerNotebook n;
  final VoidCallback? onGet;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final mine = n.level != null;
    final level = switch (n.level ?? n.joinLevel) {
      'manage' => l.shareOwner,
      'write' => l.serverCanEdit,
      _ => l.serverCanView,
    };
    final state = n.here
        ? l.serverOnThisDevice
        : n.waiting
            ? l.serverWaitingFor(n.owner ?? l.serverWaiting)
            : null;
    final action = mine
        ? l.serverAddToDevice
        : n.open
            ? l.serverJoinNow
            : l.serverAsk;
    return LayoutBuilder(builder: (context, box) {
      final narrow = box.maxWidth < 330;
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(children: [
          Icon(Icons.book_outlined, size: OnoteIcon.md, color: s.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.title,
                  overflow: TextOverflow.ellipsis, style: OnoteType.uiStrong),
              Text(
                  [
                    if (n.isNew) l.serverNewShared,
                    if (n.sharedBy != null)
                      l.serverSharedBy(n.sharedBy!)
                    else if (n.owner != null && n.level != 'manage')
                      n.owner!,
                    level,
                  ].join(' · '),
                  overflow: TextOverflow.ellipsis,
                  style: OnoteType.caption.copyWith(color: s.textSecondary)),
            ]),
          ),
          const SizedBox(width: 8),
          // The page that manages a server brings no notebook anywhere.
          if (inServerPanel)
            const SizedBox.shrink()
          else if (state != null)
            narrow
                ? SizedBox(
                    width: 40,
                    child: Tooltip(
                        message: state,
                        child: Icon(
                            n.here ? Icons.check : Icons.hourglass_empty,
                            semanticLabel: state,
                            size: OnoteIcon.md,
                            color: s.textSecondary)))
                : Text(state,
                    style: OnoteType.small.copyWith(color: s.textSecondary))
          else if (narrow)
            SizedBox(
              width: 40,
              child: IconButton(
                  onPressed: onGet,
                  tooltip: action,
                  icon: Icon(
                      mine
                          ? Icons.download_outlined
                          : n.open
                              ? Icons.login
                              : Icons.front_hand_outlined,
                      size: OnoteIcon.md)),
            )
          else
            OutlinedButton(onPressed: onGet, child: Text(action)),
        ]),
      );
    });
  }
}

/// The notebooks on [account]'s server that this person can see, the ones not
/// on this device first. Nothing at all when there are none. A long list
/// scrolls on its own.
class ServerNotebookList extends StatefulWidget {
  const ServerNotebookList(
      {super.key,
      required this.app,
      required this.account,
      this.onGot,
      this.debugNotebooks});

  final AppState app;
  final ServerAccount account;

  /// Called once a notebook was added, joined or asked for.
  final VoidCallback? onGot;

  /// For the screenshots and tests: these, without asking the server.
  final ServerNotebooks? debugNotebooks;

  @override
  State<ServerNotebookList> createState() => _ServerNotebookListState();
}

class _ServerNotebookListState extends State<ServerNotebookList>
    with ServerCalls {
  late ServerNotebooks? _list = widget.debugNotebooks;

  @override
  void initState() {
    super.initState();
    if (_list == null) run(_load);
  }

  Future<void> _load() async {
    final got = await readServerNotebooks(widget.app, widget.account);
    if (mounted) setState(() => _list = got);
  }

  Future<void> _get(ServerNotebook n) => run(key: n.id, () async {
        await getServerNotebook(context, widget.app, widget.account, n);
        widget.onGot?.call();
        if (mounted && widget.debugNotebooks == null) await _load();
      });

  @override
  Widget build(BuildContext context) {
    final list = _list;
    final rows = [
      if (list != null) ...[
        ...list.mine.where((n) => !n.here),
        ...list.toJoin,
        ...list.mine.where((n) => n.here),
      ]
    ];
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (list == null && error == null) const DialogLoading(),
          if (rows.isNotEmpty)
            ConstrainedBox(
              // Four rows and part of the next, so it shows there is more.
              constraints: const BoxConstraints(maxHeight: 200),
              child: SingleChildScrollView(
                child: Column(children: [
                  for (final n in rows)
                    ServerNotebookRow(n,
                        key: ValueKey(n.id),
                        onGet: isBusy(n.id) ? null : () => _get(n)),
                ]),
              ),
            ),
          if (error != null) DialogError(error!, top: 8),
        ]);
  }
}
