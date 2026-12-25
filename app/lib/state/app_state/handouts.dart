// Hand-outs (Eric, 25 Dec 2026): a team lead hands a page of the team's material out, and each member's OWN
// device makes its own copy in My work. Nothing here writes into anyone else's notebook: the copy is written
// by the device of the person who owns it, and the device then tells the server how it is going.
part of '../app_state.dart';

/// One hand-out as this device's person sees it.
class HandoutForMe {
  const HandoutForMe({
    required this.id,
    required this.title,
    required this.notebook,
    required this.page,
    required this.version,
    required this.handIn,
    required this.lock,
    this.mineState,
    this.mineVersion,
    this.minePage,
  });
  final String id;
  final String title;
  final String notebook;
  final String page;
  final int version;
  final bool handIn;
  final bool lock;
  final String? mineState;
  final int? mineVersion;
  final String? minePage;

  factory HandoutForMe.fromJson(Map<String, dynamic> j) {
    final mine = j['mine'];
    return HandoutForMe(
      id: j['id'] as String,
      title: j['title'] as String,
      notebook: j['notebook'] as String,
      page: j['page'] as String,
      version: (j['version'] as num).toInt(),
      handIn: j['handIn'] == true,
      lock: j['lock'] == true,
      mineState: mine is Map ? mine['state'] as String? : null,
      mineVersion: mine is Map ? (mine['version'] as num?)?.toInt() : null,
      minePage: mine is Map ? mine['page'] as String? : null,
    );
  }

  /// Nothing collected yet, or collected and untouched while the original moved on: this device makes the copy.
  /// A copy the person has started on is never replaced.
  bool get needsCopy =>
      mineState == null ||
      (mineState == 'collected' && (mineVersion ?? 0) < version);
}

bool _collectingHandouts = false;

extension AppHandouts on AppState {
  /// The id the server knows local notebook [nb] by.
  String? serverNotebookIdOf(String nb) {
    final raw = _repo.getSetting(AppState._serverKey(nb));
    return raw is Map && raw['notebook'] is String
        ? raw['notebook'] as String
        : null;
  }

  /// Starts [collectHandouts] after the current step, once at a time.
  void _collectHandoutsSoon() {
    if (_collectingHandouts) return;
    _collectingHandouts = true;
    Future<void>.delayed(const Duration(seconds: 3), () async {
      try {
        await collectHandouts();
      } finally {
        _collectingHandouts = false;
      }
    });
  }

  /// Copies page [pageId] of notebook [from] into [to], under the section named [sectionTitle] (made if it is not
  /// there yet). With [replace], that page's contents are swapped for the new ones and nothing else is made.
  /// Returns the id of the copy, or null when the source page is not on this device.
  /// Fail safe: it only ever adds a page, or replaces the page named in [replace].
  Future<String?> copyPageAcross({
    required String from,
    required String pageId,
    required String to,
    required String sectionTitle,
    String? replace,
  }) async {
    if (notebookIsReadOnly(to)) return null;
    final source = _repo.loadNodes(from).where((n) => n.id == pageId).firstOrNull;
    if (source == null || source.kind != NodeKind.page) return null;
    final data = _repo.readPage(from, pageId);
    final oldToNew = <String, String>{};
    final copied = [
      for (final b in data.blocks)
        Block.fromJson({...b.toJson(), 'id': oldToNew[b.id] = newId()})
    ];
    AppState.relinkGraphsIn(copied, oldToNew);
    final nodes = _repo.loadNodes(to);
    var id = replace;
    if (id == null || !nodes.any((n) => n.id == id && n.kind == NodeKind.page)) {
      var section = nodes
          .where((n) => n.kind == NodeKind.section && n.title == sectionTitle)
          .firstOrNull;
      section ??= _putNode(
          to,
          TreeNode(
              kind: NodeKind.section,
              title: sectionTitle,
              color: 'brass',
              position: _nextPosition()));
      final page = _putNode(
          to,
          TreeNode(
              kind: NodeKind.page,
              title: source.title,
              parentId: section.id,
              color: source.color,
              icon: source.icon,
              level: 0,
              position: _nextPosition()));
      id = page.id;
    }
    importBatch(to, () => importPage(to, id!, copied, data.props));
    if (to == notebookId) reloadNodes();
    _changed();
    return id;
  }

  /// A member's device: collect the hand-outs waiting for this person from every team they are in. Quiet: a
  /// problem leaves the hand-out waiting, which a lead sees as "waiting", never as "not started".
  Future<int> collectHandouts() async {
    var made = 0;
    for (final block in sidebarLayout.classes) {
      if (block.space.lead || block.space.ended) continue;
      final material =
          block.notebooks.where((n) => classInfoOf(n.id)?.kind == 'material').firstOrNull;
      final mine =
          block.notebooks.where((n) => classInfoOf(n.id)?.kind == 'part').firstOrNull;
      if (material == null || mine == null) continue;
      final account = serverAccountOf(mine.id);
      final slash = block.space.key.indexOf('/');
      if (account == null || slash < 0) continue;
      final spaceId = block.space.key.substring(slash + 1);
      try {
        final r = await account.manage('GET', '/api/v1/spaces/$spaceId/handouts');
        for (final raw in (r['items'] as List? ?? const [])) {
          final h = HandoutForMe.fromJson((raw as Map).cast<String, dynamic>());
          if (!h.needsCopy || h.notebook != serverNotebookIdOf(material.id)) {
            continue;
          }
          final page = await copyPageAcross(
              from: material.id,
              pageId: h.page,
              to: mine.id,
              sectionTitle: strings.handoutSectionName,
              replace: h.minePage);
          if (page == null) continue; // not on this device yet: still waiting
          await account.manage('PUT', '/api/v1/handouts/${h.id}/copy',
              body: {'state': 'collected', 'version': h.version, 'page': page});
          made++;
        }
      } catch (_) {
        // Leave it waiting; the next sync tries again.
      }
    }
    return made;
  }
}
