// Hand-outs (Eric, 25 Dec 2026): a team lead hands a page of the team's material out, and each member's OWN
// device makes its own copy in My work. Nothing here writes into anyone else's notebook: the copy is written
// by the device of the person who owns it, and the device then tells the server how it is going.
part of '../app_state.dart';

// The hand-outs this device's person holds, by the id of their copy's page, with the account to tell.
final _myHandouts = <String, ({HandoutForMe handout, ServerAccount account})>{};

/// Blocks on [page] that were added (true) or changed (false) after hand-in, while a lead looks at that copy.
/// Marks run out after ten minutes, so a page opened later is never found still marked.
class LateMarks {
  const LateMarks(this.page, this.late, this.until);
  final String page;
  final Map<String, bool> late;
  final DateTime until;
}

LateMarks? _lateMarks;

/// A page being shown as it was handed in, with what changed after (feedback design, 25 Dec 2026). Never stored.
class HandInShown {
  const HandInShown(this.nb, this.page, this.view, this.now, this.until);
  final String nb;
  final String page;
  final HandInView view;

  /// The boxes as they are now, by id.
  final Map<String, Block> now;
  final DateTime until;
}

HandInShown? _handInShown;

/// The page shown as handed in, when [page] is it and the view has not run out; null otherwise.
HandInShown? handInShownFor(String? page) {
  final s = _handInShown;
  if (s == null || page == null || s.page != page) return null;
  if (DateTime.now().isAfter(s.until)) {
    _handInShown = null;
    return null;
  }
  return s;
}

/// The stretches of box [blockId]'s text added after hand-in, to tint on the page; empty for any other box.
List<TextRange> lateRangesFor(String? page, String blockId) {
  final c = handInShownFor(page)?.view.changeOf(blockId);
  if (c == null ||
      c.kind != HandInChangeKind.edited ||
      c.removedFrom.isNotEmpty) {
    return const [];
  }
  return [for (final r in c.addedIn) TextRange(start: r.start, end: r.end)];
}

/// How [blockId] on [page] should be marked: true added, false changed, null not marked.
bool? lateMarkOf(String? page, String blockId) {
  final m = _lateMarks;
  if (m == null || page == null || m.page != page) return null;
  if (DateTime.now().isAfter(m.until)) {
    _lateMarks = null;
    return null;
  }
  return m.late[blockId];
}

/// For screenshots: marks [late] blocks of [page] as if a lead had asked to see them.
@visibleForTesting
void debugMarkLate(String page, Map<String, bool> late) => _lateMarks =
    LateMarks(page, late, DateTime.now().add(const Duration(minutes: 10)));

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
bool _marksBack = false;
String? _marksBackPage;
String? _marksBackNb;

/// The page exactly as it is handed in, as the bytes kept for the hand-in (feedback design, 25 Dec 2026). Versioned,
/// so a later build can still read one made now.
Uint8List handedInPageBytes(String page, PageData data) =>
    Uint8List.fromList(utf8.encode(jsonEncode({
      'v': 1,
      'page': page,
      'props': data.props.toJson(),
      'blocks': [for (final b in data.blocks) b.toJson()],
    })));

extension AppHandouts on AppState {
  /// The id the server knows local notebook [nb] by.
  String? serverNotebookIdOf(String nb) {
    final raw = _repo.getSetting(AppState._serverKey(nb));
    return raw is Map && raw['notebook'] is String
        ? raw['notebook'] as String
        : null;
  }

  /// Opens the page whose marks have just come back, in its own notebook, with the Feedback panel beside it.
  Future<void> showMarksBack() async {
    final nb = _marksBackNb, page = _marksBackPage;
    if (nb == null || page == null) return;
    await selectNotebook(nb);
    await selectPage(page);
    showFeedbackPanel();
  }

  bool get hasMarksBackPage => _marksBackPage != null;

  /// True once after marks come back, for the one message that says so.
  bool takeMarksBack() {
    final v = _marksBack;
    _marksBack = false;
    return v;
  }

  /// Starts [collectHandouts] after the current step, once at a time.
  void _collectHandoutsSoon() {
    if (_collectingHandouts) return;
    _collectingHandouts = true;
    Future<void>.delayed(const Duration(seconds: 3), () async {
      try {
        await collectHandouts();
        await collectHeldWork();
        startTeamNotebooks();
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
      return _copyPageInto(
          from: from, source: source, to: to, sectionId: section.id, origin: true);
    }
    return _copyPageInto(
        from: from, source: source, to: to, sectionId: null, replace: id, origin: true);
  }

  /// The one place a page is copied between notebooks: new ids for every block, graphs re-pointed at them. Adds a
  /// page under [sectionId] (keeping its sub-page level), or, with [replace], swaps that page's contents only.
  String _copyPageInto({
    required String from,
    required TreeNode source,
    required String to,
    String? sectionId,
    String? replace,
    bool keepLevel = false,
    bool origin = false,
  }) {
    final data = _repo.readPage(from, source.id);
    final oldToNew = <String, String>{};
    final copied = [
      for (final b in data.blocks)
        // `origin` says which block of the handout this came from, so a lead's review can tell what the member
        // added or changed. It rides in the block's unknown fields: older builds keep it and ignore it. Only a
        // hand-out copy has one; a class import does not.
        Block.fromJson({
          ...b.toJson(),
          'id': oldToNew[b.id] = newId(),
          if (origin) 'origin': {'p': source.id, 'b': b.id},
        })
    ];
    AppState.relinkGraphsIn(copied, oldToNew);
    var id = replace;
    if (id == null) {
      final page = _putNode(
          to,
          TreeNode(
              kind: NodeKind.page,
              title: source.title,
              parentId: sectionId,
              color: source.color,
              icon: source.icon,
              level: keepLevel ? source.level : 0,
              position: _nextPosition()));
      id = page.id;
    }
    importBatch(to, () => importPage(to, id!, copied, data.props));
    if (to == notebookId) reloadNodes();
    _changed();
    return id;
  }

  /// What is on the copy's page right now, as one short fingerprint.
  String? _handoutFingerprint(String nb, String page) {
    try {
      final data = _repo.readPage(nb, page);
      return sha1
          .convert(utf8.encode(jsonEncode([for (final b in data.blocks) b.toJson()])))
          .toString();
    } catch (_) {
      return null;
    }
  }

  String _blockPrint(Block b) =>
      sha1.convert(utf8.encode(jsonEncode(b.toJson()))).toString().substring(0, 12);

  /// Every block of a page with a short fingerprint, as sent at hand-in.
  Map<String, String>? _handoutSnapshot(String nb, String page) {
    try {
      if (!_repo.loadNodes(nb).any((n) => n.id == page)) return null;
      return {
        for (final b in _repo.readPage(nb, page).blocks) b.id: _blockPrint(b)
      };
    } catch (_) {
      return null;
    }
  }

  /// What was added to, or changed on, page [page] of notebook [nb] since [snapshot] (a hand-in). Empty when
  /// nothing; null when the page is not on this device.
  List<({bool added, String preview})>? lateWork(
      String nb, String page, Map<String, dynamic> snapshot) {
    final List<Block> blocks;
    try {
      // A page that is not here reads as empty: say "not here", never "nothing changed".
      if (!_repo.loadNodes(nb).any((n) => n.id == page)) return null;
      blocks = _repo.readPage(nb, page).blocks;
    } catch (_) {
      return null;
    }
    return [
      for (final b in blocks)
        if (snapshot[b.id] == null || snapshot[b.id] != _blockPrint(b))
          (
            added: snapshot[b.id] == null,
            preview: (b.content['text'] ?? b.content['latex'] ?? b.type.name)
                .toString()
                .split('\n')
                .first
          )
    ];
  }

  /// The kept copy of the page as handed in (the latest hand-in in [person]'s list entry), set against the page on
  /// this device now. Null when there is no kept copy, it cannot be fetched or read, or the page is not here: never a
  /// guess at what was handed in.
  Future<HandInView?> handedInViewOf(String nb, String page,
      ServerAccount account, Map<String, dynamic> person) async {
    final subs = person['submissions'];
    if (subs is! List || subs.isEmpty || subs.last is! Map) return null;
    final last = (subs.last as Map).cast<String, dynamic>();
    final notebook = last['notebook'], file = last['file'];
    if (notebook is! String || file is! String) return null;
    try {
      if (!_repo.loadNodes(nb).any((n) => n.id == page)) return null;
      await account.ensureSession();
      final bytes = await AccountLink(account).getFile(notebook, file);
      if (bytes == null) return null;
      return readHandInView(bytes, _repo.readPage(nb, page).blocks);
    } catch (_) {
      return null;
    }
  }

  /// One line for each change, for the list a lead reads before opening the page.
  List<({HandInChangeKind kind, String preview})> handInList(
      HandInView view, String nb, String page) {
    final now = {for (final b in _repo.readPage(nb, page).blocks) b.id: b};
    final was = {for (final b in view.submitted) b.id: b};
    String line(Block? b) => b == null
        ? ''
        : (b.content['text'] ?? b.content['latex'] ?? b.type.name)
            .toString()
            .split('\n')
            .first;
    return [
      for (final c in view.changes)
        (kind: c.kind, preview: line(now[c.blockId] ?? was[c.blockId]))
    ];
  }

  /// Opens a member's copy as it was handed in: boxes edited since show as they were, boxes taken out are back,
  /// words added to a box are tinted, and new boxes are marked. The page is not changed and cannot be: while it is
  /// shown this way the notebook reads as view only, so nothing shown here can be saved over the member's work.
  Future<bool> showHandedInPage(String nb, String page, HandInView view) async {
    final now = <String, Block>{};
    try {
      for (final b in _repo.readPage(nb, page).blocks) {
        now[b.id] = b;
      }
    } catch (_) {
      return false;
    }
    final until = DateTime.now().add(const Duration(minutes: 10));
    _lateMarks = LateMarks(
        page,
        {
          for (final c in view.changes)
            if (c.kind == HandInChangeKind.added)
              c.blockId: true
            else if (!_wordsOnly(c))
              c.blockId: false
        },
        until);
    await selectNotebook(nb);
    await selectPage(page);
    // Set after the page is chosen, which clears any earlier one.
    _handInShown = HandInShown(nb, page, view, now, until);
    final submittedIds = {for (final b in view.submitted) b.id};
    blocks = [
      for (final s in view.submitted)
        switch (view.changeOf(s.id)) {
          null => now[s.id] ?? s,
          final c when _wordsOnly(c) => now[s.id] ?? s,
          _ => s,
        },
      for (final b in now.values)
        if (!submittedIds.contains(b.id)) b,
    ];
    _changed();
    return true;
  }

  /// Whether the only change to this box is words added, which show in place on the box as it is now.
  bool _wordsOnly(HandInChange c) =>
      c.kind == HandInChangeKind.edited &&
      c.removedFrom.isEmpty &&
      c.addedIn.isNotEmpty;

  /// The notebook of a member of the class [spaceKey] that this device holds, found by the member's name.
  String? memberNotebookOf(String spaceKey, String name) {
    for (final block in sidebarLayout.classes) {
      if (block.space.key != spaceKey) continue;
      return block.students.where((n) => n.title == name).firstOrNull?.id;
    }
    return null;
  }

  String _handoutBaseKey(String handout) => 'handoutBase:$handout';

  /// The hand-out whose copy is page [page], when this person may hand it in (not locked, hand-in is on).
  HandoutForMe? handoutOfPage(String page) {
    if (!Features.classes) return null;
    final h = _myHandouts[page]?.handout;
    return h != null && h.handIn ? h : null;
  }

  /// Sends a page of the person's own to [reviewer], a lead of their team, and hands it in. From then on it is an
  /// ordinary hand-out for one person: decided, sent back with changes asked for, handed in again. Nothing is
  /// kept on this device unless the server accepted it, so a failure leaves the page as it was.
  Future<bool> sendForReview({
    required String nb,
    required String page,
    required String title,
    required String spaceId,
    required String reviewer,
    required ServerAccount account,
  }) async {
    if (handoutOfPage(page) != null) return false;
    try {
      final r = await account.manage('POST', '/api/v1/spaces/$spaceId/reviews',
          body: {'page': page, 'title': title, 'reviewer': reviewer});
      final h = HandoutForMe.fromJson({
        ...r,
        'mine': {'state': 'collected', 'version': r['version'], 'page': page},
      });
      _myHandouts[page] = (handout: h, account: account);
    } catch (_) {
      return false;
    }
    return handInPage(nb, page);
  }

  /// Hands in the copy on [page]: the server is told, and what is on the page now becomes what was handed in,
  /// so anything done afterwards shows as changed.
  Future<bool> handInPage(String nb, String page) async {
    final mine = _myHandouts[page];
    if (mine == null || !mine.handout.handIn) return false;
    final print = _handoutFingerprint(nb, page);
    try {
      // First the page as it is now, stored in this person's own notebook. If it cannot be stored the page is not
      // handed in: the hand-in must always have something to show what was handed in.
      final remote = serverNotebookIdOf(nb);
      if (remote == null) return false;
      final bytes = handedInPageBytes(page, _repo.readPage(nb, page));
      final file = sha256.convert(bytes).toString();
      await AccountLink(mine.account)
          .putFile(remote, file, bytes, mime: 'application/json');
      await mine.account.manage('PUT', '/api/v1/handouts/${mine.handout.id}/copy',
          body: {
            'state': 'handed_in',
            'version': mine.handout.mineVersion ?? mine.handout.version,
            'page': page,
            'submission': {'file': file},
            if (_handoutSnapshot(nb, page) case final snap?) 'snapshot': snap,
          });
    } catch (_) {
      return false;
    }
    if (print != null) {
      _repo.setSetting(_handoutBaseKey(mine.handout.id), {'hash': print});
    }
    _collectHandoutsSoon();
    return true;
  }

  /// Tells the server about a copy edited since it was collected (working) or handed in (changed).
  Future<void> _reportHandoutProgress(String nb, HandoutForMe h,
      ServerAccount account) async {
    final page = h.minePage;
    final state = h.mineState;
    if (page == null || state == null) return;
    final now = _handoutFingerprint(nb, page);
    if (now == null) return;
    final raw = _repo.getSetting(_handoutBaseKey(h.id));
    if (raw is! Map || raw['hash'] is! String) {
      // The first look: what is here is where it started.
      _repo.setSetting(_handoutBaseKey(h.id), {'hash': now});
      return;
    }
    final edited = raw['hash'] != now;
    final wanted = switch (state) {
      'collected' when edited => 'working',
      'returned' when edited => 'working',
      'handed_in' when edited => 'changed',
      'changed' when !edited => 'handed_in',
      _ => null,
    };
    if (wanted == null) return;
    await account.manage('PUT', '/api/v1/handouts/${h.id}/copy',
        body: {'state': wanted, 'version': h.mineVersion ?? h.version, 'page': page});
  }

  /// A hand-out that has just come back marked says so once on this device. The first look at a hand-out only
  /// records where it stands, so opening the app after being away does not announce old marks.
  void _noteMarksBack(HandoutForMe h, String nb) {
    final key = 'handoutSeen:${h.id}';
    final before = _repo.getSetting(key);
    final now = h.mineState;
    if (now == null || before == now) return;
    _repo.setSetting(key, now);
    if (before != null && now == 'returned') {
      _marksBack = true;
      _marksBackPage = h.minePage;
      _marksBackNb = nb;
      _changed();
    }
  }

  /// A member's device: collect the hand-outs waiting for this person from every team they are in. Quiet: a
  /// problem leaves the hand-out waiting, which a lead sees as "waiting", never as "not started".
  Future<int> collectHandouts() async {
    // Parked for launch (lib/features.dart): nothing is collected, and nothing already collected is changed.
    if (!Features.classes) return 0;
    var made = 0;
    // First what leads have sent, so a hand-out that has come back finds its feedback already here.
    await pullFeedbackNotebooks();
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
          if (h.minePage != null) {
            _myHandouts[h.minePage!] = (handout: h, account: account);
            _noteMarksBack(h, mine.id);
            if (!h.needsCopy) await _reportHandoutProgress(mine.id, h, account);
          }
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
          final base = _handoutFingerprint(mine.id, page);
          if (base != null) {
            _repo.setSetting(_handoutBaseKey(h.id), {'hash': base});
          }
          made++;
        }
      } catch (_) {
        // Leave it waiting; the next sync tries again.
      }
    }
    return made;
  }
}
