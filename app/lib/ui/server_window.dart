/// **A server**: opened from Settings ▸ Connections ▸ Servers (docs/server/14
/// §3.6, 07 §3).
///
/// One window with a list of pages down its left (style guide §7h-3):
/// **Notebooks** and **Account** for everyone, then, under *For admins*,
/// **Overview**, **People** and **Server**. The bottom bar is only **Done**. Notebooks are brought onto a device only when asked for
/// here, or when this device joins them (owner, 19 December 2026).
///
/// Everything shown is what the server answered just now; nothing is guessed.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_sharing.dart' show ShareRequest;
import '../theme/section_palette.dart' show sectionColorIn;
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'server_calls.dart';
import 'server_collections.dart';
import 'server_notebooks.dart';
import 'server_window_pages.dart';
import 'server_overview_page.dart';
import 'servers_dialog.dart' show serverRoleName, shownAddress;

export 'server_window_pages.dart' show ServerListing, ServerWindowPage;

Future<void> showServerWindow(
        BuildContext context, AppState app, ServerAccount account,
        {ServerWindowPage? page}) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerWindow(app: app, account: account, page: page),
    );

class ServerWindow extends StatefulWidget {
  const ServerWindow(
      {super.key,
      required this.app,
      required this.account,
      this.debugListing,
      this.debugOverview,
      this.onSignOut,
      this.page});
  final AppState app;
  final ServerAccount account;

  /// For the screenshots: show this instead of asking the server.
  final ServerListing? debugListing;
  final OverviewFacts? debugOverview;

  /// Given on the web page that manages a server (docs/server/31): the window
  /// then fills the page, with *Sign out* in place of *Done*.
  final VoidCallback? onSignOut;

  /// The page it opens on: an admin's first page is Overview, anyone else's
  /// Notebooks.
  final ServerWindowPage? page;

  @override
  State<ServerWindow> createState() => _ServerWindowState();
}

class _ServerWindowState extends State<ServerWindow>
    with ServerCalls
    implements ServerPageHost {
  ServerListing? _list;
  late ServerWindowPage _page = widget.page ??
      (widget.account.isAdmin
          ? ServerWindowPage.overview
          : ServerWindowPage.notebooks);

  String? _signIn;

  @override
  ServerAccount get account => widget.account;
  @override
  AppState get app => widget.app;
  @override
  ServerListing? get listing => _list;
  @override
  String? get signInProvider => _signIn;

  ServerAccount get _a => widget.account;

  @override
  void initState() {
    super.initState();
    _list = widget.debugListing;
    if (_list == null) {
      run(_load);
      ServerAccount.signInProvider(_a.origin).then((p) {
        if (mounted) setState(() => _signIn = p);
      });
    }
  }

  /// How long the list may take before the window says the server did not
  /// answer.
  static const _listWait = Duration(seconds: 20);

  Future<void> _load() async {
    // A server that does not answer would otherwise leave the spinner turning
    // for a full minute. Only this list is limited: it is read, never written.
    final l = await _read().timeout(_listWait,
        onTimeout: () => throw ServerProblem('offline'));
    if (mounted) setState(() => _list = l);
  }

  @override
  Future<void> reload() => run(_load);

  @override
  void openPage(ServerWindowPage page) => setState(() {
        _page = page;
        error = null;
      });

  Future<ServerListing> _read() async {
    final notebooks = await readServerNotebooks(widget.app, _a);
    bool? othersMayAdd;
    int? shareGb;
    bool? selfAddSetting;
    if (_a.isAdmin) {
      final s = await _a.manage('GET', '/api/v1/org/settings');
      if (_a.kind == 'personal') {
        final v = (s['personal.othersMayAdd'] as Map?)?['value'];
        if (v is bool) othersMayAdd = v;
        final m = (s['storage.limit.member'] as Map?)?['value'];
        // Whole gigabytes, as the server counts them; a server that has no limit shows no choice.
        if (m is int && m >= 1000000000) shareGb = (m / 1000000000).round();
      }
      final v = (s['devices.selfAdd'] as Map?)?['value'];
      if (v is bool) selfAddSetting = v;
    }
    // Everyone is asked this: the server tells each person only of those they
    // may answer, and anyone can own a notebook someone asked for.
    int? waiting;
    var asked = const <NotebookAsk>[];
    try {
      final r = await _a.manage('GET', '/api/v1/org/requests');
      final items = (r['items'] as List? ?? const []).whereType<Map>();
      asked = [
        for (final x in items)
          if (x['scope'] == 'notebook')
            (notebook: x['notebook'] as String? ?? '', request: ShareRequest.fromJson(x))
      ];
      waiting = items.length - asked.length;
    } on ServerProblem {
      waiting = null; // not known is not "none": nothing is shown
    }
    final mineDevices = await _a.manage('GET', '/api/v1/me/devices');
    final collections =
        _a.kind == 'personal' ? const <ServerCollection>[] : await readServerCollections(_a);
    return ServerListing(
        collections: collections,
        waiting: waiting,
        asked: asked,
        mine: notebooks.mine,
        toJoin: notebooks.toJoin,
        othersMayAdd: othersMayAdd,
        shareGb: shareGb,
        devicesUsed: (mineDevices['items'] as List? ?? const [])
            .where((d) => d is Map && d['platform'] != 'web')
            .length,
        maxDevices: mineDevices['max'] as int?,
        maxEditable: _a.isAdmin,
        selfAddSetting: selfAddSetting);
  }

  @override
  Future<void> act(String key, Future<void> Function() work) =>
      run(key: key, () async {
        await work();
        await _load();
      });

  @override
  Future<void> setting(String key, Object value) => act('settings', () {
        // stays-english: an HTTP method, never shown
        return _a.manage('PATCH', '/api/v1/org/settings', body: {key: value});
      });

  @override
  Future<void> renameMe() async {
    final l = L.of(context);
    final v = await promptForText(context,
        title: l.serverYourName, okLabel: l.navMenuRename, hintText: _a.name);
    if (v == null || !mounted) return;
    await act('name', () => _a.renameMe(v));
  }

  /// Whether this person has page [p]. The server decides again what they may
  /// do on it.
  bool _shows(ServerWindowPage p) => switch (p) {
        _ when p.everyone => true,
        // Each view on it shows only to whoever may use it.
        ServerWindowPage.people => const [
            'people.manage',
            'people.letIn',
            'activity.see'
          ].any(_a.may),
        _ => _a.isAdmin,
      };

  List<ServerWindowPage> get _pages =>
      ServerWindowPage.values.where(_shows).toList();

  String _name(L l, ServerWindowPage p) => switch (p) {
        ServerWindowPage.notebooks => l.nbTitle,
        ServerWindowPage.account => l.serverPageAccount,
        ServerWindowPage.overview => l.serverPageOverview,
        ServerWindowPage.people => l.sharePeople,
        ServerWindowPage.server => l.serverHeading,
      };

  IconData _icon(ServerWindowPage p) => switch (p) {
        ServerWindowPage.notebooks => Icons.book_outlined,
        ServerWindowPage.account => Icons.person_outline,
        ServerWindowPage.overview => Icons.space_dashboard_outlined,
        ServerWindowPage.people => Icons.group_outlined,
        ServerWindowPage.server => Icons.dns_outlined,
      };

  Widget _body() => switch (_page) {
        ServerWindowPage.notebooks => NotebooksPage(
            host: this,
            error: error,
            // Someone paused may be let back in, so only a removed device
            // has nothing to ask again for.
            onRetry: _list == null && !deviceOut ? reload : null),
        ServerWindowPage.account => AccountPage(host: this, error: error),
        ServerWindowPage.overview =>
          ServerOverviewPage(host: this, debugFacts: widget.debugOverview),
        ServerWindowPage.people => PeoplePage(host: this),
        ServerWindowPage.server => ServerPage(host: this),
      };

  Widget _tile(L l, ServerWindowPage p) {
    final scheme = Theme.of(context).colorScheme;
    final on = p == _page;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: on ? scheme.primary.withValues(alpha: .12) : Colors.transparent,
        borderRadius: OnoteRadius.mdAll,
        child: InkWell(
          borderRadius: OnoteRadius.mdAll,
          mouseCursor: SystemMouseCursors.click,
          onTap: () => openPage(p),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(children: [
              Icon(_icon(p),
                  size: OnoteIcon.sm,
                  color: on ? scheme.primary : context.surfaces.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_name(l, p),
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.ui.copyWith(
                        color: on ? scheme.primary : null,
                        fontWeight: on ? FontWeight.w600 : null)),
              ),
              if ((_list?.waitingOn(p) ?? 0) > 0)
                Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: sectionColorIn(context, 'brass'),
                        shape: BoxShape.circle)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _rail(L l) {
    final everyone = _pages.where((p) => p.everyone);
    final admins = _pages.where((p) => !p.everyone);
    return SizedBox(
      width: 168,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final p in everyone) _tile(l, p),
        // Someone a role lets look after people is not an admin, and is not
        // told they are one.
        if (_a.isAdmin)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 4),
            // A personal server has one owner: "for admins" means nothing to them.
            child: _a.kind == 'personal'
                ? const SizedBox(height: 4)
                : Text(l.serverRailAdmins,
                    style: OnoteType.caption.quiet(context)),
          ),
        for (final p in admins) _tile(l, p),
      ]),
    );
  }

  /// Under about 600 px the list of pages is one row of choices above the page.
  Widget _strip(L l) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Wrap(spacing: 6, runSpacing: 4, children: [
          for (final p in _pages)
            ChoiceChip(
              label: Text(_name(l, p)),
              selected: p == _page,
              onSelected: (_) => openPage(p),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final name = _a.orgName.isEmpty ? shownAddress(_a.origin) : _a.orgName;
    final words = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(name, overflow: TextOverflow.ellipsis),
      Text(
          [
            shownAddress(_a.origin),
            if (serverRoleName(l, _a) != null) serverRoleName(l, _a)!,
          ].join(' · '),
          style: OnoteType.small.copyWith(
              fontWeight: FontWeight.normal, color: s.textSecondary)),
    ]);
    final pages = LayoutBuilder(builder: (context, box) {
      final body = Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Overview says the same itself.
          if (_page != ServerWindowPage.overview)
            for (final p in _pages)
              if (p != _page)
                if (_list?.waitingOn(p) case final n? when n > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      Expanded(
                          child: Text(l.serverWaitingStrip(n),
                              style: OnoteType.small
                                  .copyWith(color: s.textSecondary))),
                      TextButton(
                          onPressed: () => openPage(p),
                          child: Text(l.serverWaitingOpen)),
                    ]),
                  ),
          Expanded(
            child: _list == null && error == null
                ? const DialogLoading()
                : _body(),
          ),
        ]),
      );
      if (box.maxWidth < 600) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _strip(l),
          Expanded(child: body),
        ]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _rail(l),
        VerticalDivider(width: 24, color: s.border),
        Expanded(child: body),
      ]);
    });
    if (widget.onSignOut case final out?) {
      return Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                      child: DefaultTextStyle.merge(
                          style: Theme.of(context).textTheme.titleLarge,
                          child: words)),
                  const SizedBox(width: 16),
                  OutlinedButton(onPressed: out, child: Text(l.serverSignOut)),
                ]),
                const SizedBox(height: 24),
                Expanded(child: pages),
              ]),
            ),
          ),
        ),
      );
    }
    return AlertDialog(
      title: words,
      content: SizedBox(
        width: math.min(760.0, MediaQuery.sizeOf(context).width - 96),
        height: math.min(480.0, MediaQuery.sizeOf(context).height * .6),
        child: pages,
      ),
      actions: [
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}
