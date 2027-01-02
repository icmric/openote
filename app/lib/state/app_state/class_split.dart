// Copying a whole section between notebooks, and the held student work a class import leaves for each student's own
// device to collect (Eric, 26 Dec 2026). Fail safe: this only ever adds sections and pages. It never changes or
// removes anything that is already there.
part of '../app_state.dart';

extension AppClassSplit on AppState {
  /// Copies section [sectionId] of [from], with every page in order and each page's sub-page level, into [to].
  /// The new section is called [title] (the old name when null). Returns the new section's id, or null when the
  /// source is not on this device or [to] is read-only.
  Future<String?> copySectionAcross({
    required String from,
    required String sectionId,
    required String to,
    String? title,
  }) async {
    if (notebookIsReadOnly(to)) return null;
    final all = _repo.loadNodes(from);
    final source =
        all.where((n) => n.id == sectionId && n.kind == NodeKind.section).firstOrNull;
    if (source == null) return null;
    final section = _putNode(
        to,
        TreeNode(
            kind: NodeKind.section,
            title: title ?? source.title,
            color: source.color,
            icon: source.icon,
            position: _nextPosition()));
    final pages = all
        .where((n) => n.parentId == sectionId && n.kind == NodeKind.page)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    for (final p in pages) {
      _copyPageInto(
          from: from, source: p, to: to, sectionId: section.id, keepLevel: true);
    }
    if (to == notebookId) reloadNodes();
    return section.id;
  }

  /// The sections of [group] in [nb], whichever way they are nested inside it, in order.
  List<TreeNode> sectionsInGroup(String nb, String group) {
    final all = _repo.loadNodes(nb);
    final out = <TreeNode>[];
    void walk(String parent) {
      final kids = all.where((n) => n.parentId == parent).toList()
        ..sort((a, b) => a.position.compareTo(b.position));
      for (final k in kids) {
        if (k.kind == NodeKind.section) out.add(k);
        if (k.kind == NodeKind.sectionGroup) walk(k.id);
      }
    }
    walk(group);
    return out;
  }
}

/// Where one student's folder of a class notebook goes. [person] is set only when a lead has confirmed who the
/// student is. Never guessed.
class ClassStudentTarget {
  const ClassStudentTarget(this.group, this.person);
  final String group;
  final String? person;
}

/// What sending a class notebook to a team did, step by step.
class ClassSendResult {
  const ClassSendResult({required this.done, required this.failed});
  final List<String> done;

  /// The step that stopped it, null when everything went. Run it again: steps already done are skipped.
  final String? failed;
}

extension AppClassSend on AppState {
  String _classSendKey(String from, String spaceId) => 'classSend:$from:$spaceId';

  /// The local notebooks of team [spaceId] on this device, by kind (`material`, `shared`).
  String? _teamNotebook(String spaceId, String kind) {
    for (final block in sidebarLayout.classes) {
      if (!block.space.key.endsWith('/$spaceId')) continue;
      return block.notebooks
          .where((n) => classInfoOf(n.id)?.kind == kind)
          .firstOrNull
          ?.id;
    }
    return null;
  }

  /// Remembers the sections a new team's notebook of [kind] should start with. They are written by
  /// [startTeamNotebooks] once the notebook is on this device. A person who chose Blank never gets here.
  void planTeamStart(String spaceId, String kind, List<String> sections) {
    final all = ((_repo.getSetting('teamStart') as Map?) ?? const {}).cast<String, dynamic>();
    _repo.setSetting('teamStart', {
      ...all,
      spaceId: {'kind': kind, 'sections': sections}
    });
    _collectHandoutsSoon();
  }

  /// Writes the remembered starter sections into team notebooks that are on this device and still have no
  /// section at all. Fail safe: a notebook that already has anything in it is left alone, and the plan is dropped.
  void startTeamNotebooks() {
    final all = ((_repo.getSetting('teamStart') as Map?) ?? const {}).cast<String, dynamic>();
    if (all.isEmpty) return;
    final left = Map<String, dynamic>.of(all);
    for (final e in all.entries) {
      final plan = e.value as Map;
      final nb = _teamNotebook(e.key, plan['kind'] as String);
      if (nb == null) continue; // not here yet: try again next cycle
      left.remove(e.key);
      if (notebookIsReadOnly(nb)) continue;
      final has = _repo.loadNodes(nb).any((n) => n.kind == NodeKind.section);
      if (has) continue;
      for (final name in (plan['sections'] as List).cast<String>()) {
        final sec = _putNode(nb,
            TreeNode(kind: NodeKind.section, title: name, position: _nextPosition()));
        _putNode(nb,
            TreeNode(kind: NodeKind.page, title: '', parentId: sec.id, position: _nextPosition()));
      }
      if (nb == notebookId) reloadNodes();
    }
    _repo.setSetting('teamStart', left);
  }

  String? _localOfServer(String serverId) {
    for (final n in _repo.notebooks) {
      if (serverNotebookIdOf(n.id) == serverId) return n.id;
    }
    return null;
  }

  /// Makes a leads-only `group` notebook on the server, brings it onto this device and returns its local id.
  Future<({String server, String local})?> _makeGroupNotebook(
      ServerAccount account, String spaceId, String title) async {
    final server = newId();
    await account.manage('POST', '/api/v1/notebooks',
        body: {'id': server, 'title': title, 'kind': 'group', 'space': spaceId});
    if (!await addServerNotebook(account, server)) return null;
    final local = _localOfServer(server);
    return local == null ? null : (server: server, local: local);
  }

  /// Sends a class notebook that is on this device to team [spaceId] of [account].
  ///
  /// Content Library and the loose sections go to Team material, Collaboration Space to Shared, Teacher Only to a
  /// notebook for team leads only. Each student's folder goes to a leads-only notebook that is **held**: it stays
  /// there until a lead has confirmed who the student is, and then that person's own device copies it into their
  /// own My work. A student's work is never written into Team material or Shared.
  ///
  /// Only adds. Each step is remembered when it is done, so running it again after a stop skips what went through.
  /// Matches are made last, after the work has reached the server, so a student never collects half of it.
  Future<ClassSendResult> sendClassToTeam({
    required String from,
    required ClassNotebookShape shape,
    required ServerAccount account,
    required String spaceId,
    required List<ClassStudentTarget> students,
    void Function(String step)? onStep,
  }) async {
    final key = _classSendKey(from, spaceId);
    final done = <String>{
      ...((_repo.getSetting(key) as List?) ?? const []).whereType<String>()
    };
    final ran = <String>[];
    Future<bool> step(String name, Future<void> Function() body) async {
      if (done.contains(name)) return true;
      onStep?.call(name);
      try {
        await body();
      } catch (_) {
        return false;
      }
      done.add(name);
      ran.add(name);
      _repo.setSetting(key, done.toList());
      return true;
    }

    final all = _repo.loadNodes(from);
    final loose = all
        .where((n) => n.kind == NodeKind.section && n.parentId == null)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    String? groupId(String name) =>
        all.where((n) => n.kind == NodeKind.sectionGroup && n.title == name).firstOrNull?.id;

    // Section by section, each remembered, so a stop part way never copies a section twice.
    Future<void> copyAll(String into, Iterable<TreeNode> sections, String to) async {
      for (final s in sections) {
        final k = 'copy:$into:${s.id}';
        if (done.contains(k)) continue;
        final made = await copySectionAcross(from: from, sectionId: s.id, to: to);
        if (made == null) throw StateError('not copied');
        done.add(k);
        _repo.setSetting(key, done.toList());
      }
    }

    String? failed;
    final material = _teamNotebook(spaceId, 'material');
    final shared = _teamNotebook(spaceId, 'shared');
    if (material == null || shared == null) {
      return const ClassSendResult(done: [], failed: 'team');
    }
    final lib = shape.groupFor(ClassPart.contentLibrary);
    final collab = shape.groupFor(ClassPart.collaborationSpace);
    final teacher = shape.groupFor(ClassPart.teacherOnly);

    if (!await step('material', () => copyAll('material', [
          ...loose,
          if (lib != null) ...sectionsInGroup(from, groupId(lib)!),
        ], material))) {
      return ClassSendResult(done: ran, failed: 'material');
    }
    if (collab != null &&
        !await step('shared',
            () => copyAll('shared', sectionsInGroup(from, groupId(collab)!), shared))) {
      return ClassSendResult(done: ran, failed: 'shared');
    }
    if (teacher != null &&
        !await step('leads', () async {
          // Made once: a run that stopped half way carries on with the same notebook.
          final had = (_repo.getSetting('$key:made') as Map?)?['#leads'] as String?;
          var local = had == null ? null : _localOfServer(had);
          if (local == null) {
            final nb = await _makeGroupNotebook(account, spaceId, strings.teamLeadsOnly);
            if (nb == null) throw StateError('no notebook');
            _repo.setSetting('$key:made', {
              ...((_repo.getSetting('$key:made') as Map?) ?? const {}).cast<String, dynamic>(),
              '#leads': nb.server
            });
            local = nb.local;
          }
          await copyAll('leads', sectionsInGroup(from, groupId(teacher)!), local);
          if (!await _sendAll(local)) throw StateError('not sent');
        })) {
      return ClassSendResult(done: ran, failed: 'leads');
    }
    // The held notebook made for each student is remembered, so a run that stopped half way carries on with the same
    // notebook instead of making a second one.
    final madeKey = '$key:made';
    Map<String, dynamic> made() =>
        {...((_repo.getSetting(madeKey) as Map?) ?? const {}).cast<String, dynamic>()};
    for (final s in students) {
      final g = groupId(s.group);
      if (g == null) continue;
      var bad = !await step('made:${s.group}', () async {
        final nb = await _makeGroupNotebook(account, spaceId, s.group);
        if (nb == null) throw StateError('no notebook');
        _repo.setSetting(madeKey, {...made(), s.group: nb.server});
        await account.manage('POST', '/api/v1/notebooks/${nb.server}/held',
            body: {'label': s.group});
      });
      final server = made()[s.group] as String?;
      final local = server == null ? null : _localOfServer(server);
      if (!bad && local == null) bad = true;
      bad = bad ||
          !await step('copied:${s.group}',
              () => copyAll('student:${s.group}', sectionsInGroup(from, g), local!));
      // Reached the server before anyone is let in to collect it.
      bad = bad ||
          !await step('sent:${s.group}', () async {
            if (!await _sendAll(local!)) throw StateError('not sent');
          });
      if (!bad && s.person != null) {
        bad = !await step('matched:${s.group}', () async {
          await account.manage('PUT', '/api/v1/notebooks/$server/held/match',
              body: {'person': s.person});
        });
      }
      if (bad) failed ??= 'student:${s.group}';
    }
    return ClassSendResult(done: ran, failed: failed);
  }

  /// Whether everything written to local notebook [nb] is on the server.
  Future<bool> _sendAll(String nb) async {
    final bridge = _serverBridgeFor(nb);
    if (bridge == null) return false;
    for (var i = 0; i < 6; i++) {
      if (await bridge.everythingSent()) return true;
    }
    return false;
  }
}

extension AppHeldWork on AppState {
  /// A student's device: copy the work held for this person (imported from a class notebook, matched to them by a
  /// lead) into their own My work, then tell the server. Quiet: any problem leaves it waiting for the next try.
  ///
  /// Safe to repeat. Each section copied is remembered, so a dropped connection never leaves two copies, and the
  /// server is told only once the copy has reached it. The held notebook is left alone.
  Future<int> collectHeldWork() async {
    var collected = 0;
    for (final block in sidebarLayout.classes) {
      if (block.space.lead || block.space.ended) continue;
      final mine =
          block.notebooks.where((n) => classInfoOf(n.id)?.kind == 'part').firstOrNull;
      if (mine == null) continue;
      final account = serverAccountOf(mine.id);
      final slash = block.space.key.indexOf('/');
      final myServer = serverNotebookIdOf(mine.id);
      if (account == null || slash < 0 || myServer == null) continue;
      final spaceId = block.space.key.substring(slash + 1);
      try {
        final r = await account.manage('GET', '/api/v1/spaces/$spaceId/held');
        for (final raw in (r['items'] as List? ?? const [])) {
          final item = (raw as Map).cast<String, dynamic>();
          final heldId = item['notebook'] as String;
          var local = _localOfServer(heldId);
          if (local == null) {
            if (!await addServerNotebook(account, heldId)) continue;
            local = _localOfServer(heldId);
          }
          if (local == null) continue;
          final key = 'heldCopied:$heldId';
          final copied = <String>{
            ...((_repo.getSetting(key) as List?) ?? const []).whereType<String>()
          };
          final sections = _repo.loadNodes(local).where((n) => n.kind == NodeKind.section).toList()
            ..sort((a, b) => a.position.compareTo(b.position));
          var complete = true;
          for (final s in sections) {
            if (copied.contains(s.id)) continue;
            if (await copySectionAcross(from: local, sectionId: s.id, to: mine.id) == null) {
              complete = false;
              break;
            }
            copied.add(s.id);
            _repo.setSetting(key, copied.toList());
          }
          if (!complete || !await _sendAll(mine.id)) continue;
          await account.manage('PUT', '/api/v1/notebooks/$heldId/held/collected',
              body: {'part': myServer});
          collected++;
        }
      } catch (_) {
        // Waiting: the server refuses until the copy has reached it, and the next try asks again.
      }
    }
    return collected;
  }
}

extension AppClassLook on AppState {
  /// What notebook [nb] is, when it is a class notebook from OneNote: the shape of its top-level groups.
  ClassNotebookShape? classShapeOf(String nb) {
    if (!Features.classes) return null;
    final groups = _repo
        .loadNodes(nb)
        .where((n) => n.kind == NodeKind.sectionGroup && n.parentId == null)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    return detectClassNotebook([for (final g in groups) g.title]);
  }

  /// The teams this person leads whose notebooks are on this device, so a class can be sent to them.
  List<({ServerAccount account, String spaceId, String name})> leadTeams() => [
        for (final a in serverAccounts())
          for (final s in a.spaces)
            if (s['role'] == 'lead' &&
                s['id'] is String &&
                _teamNotebook(s['id'] as String, 'material') != null &&
                _teamNotebook(s['id'] as String, 'shared') != null)
              (account: a, spaceId: s['id'] as String, name: '${s['name'] ?? ''}')
      ];
}

/// A layout an admin or team lead added on a server.
class CustomLayout {
  const CustomLayout(this.id, this.name, this.sections);
  final String id;
  final String name;
  final List<String> sections;
}

extension AppLayouts on AppState {
  /// The layouts for new notebooks that this person's servers offer: those made for everyone and their own. Quiet:
  /// a server that does not answer offers none.
  Future<List<CustomLayout>> customLayouts() async {
    final out = <CustomLayout>[];
    for (final a in serverAccounts()) {
      if (a.state != JoinState.approved) continue;
      try {
        final r = await a.manage('GET', '/api/v1/layouts');
        for (final raw in (r['items'] as List? ?? const [])) {
          final m = (raw as Map).cast<String, dynamic>();
          if (m['kind'] != 'notebook') continue;
          out.add(CustomLayout('${a.org}:${m['id']}', '${m['name']}',
              [for (final s in (m['sections'] as List)) '$s']));
        }
      } catch (_) {}
    }
    return out;
  }

  /// The servers this person can save a layout to, and whether they may make one for everyone there.
  List<({ServerAccount account, bool mayShare})> layoutTargets() => [
        for (final a in serverAccounts())
          if (a.state == JoinState.approved && (a.role == 'lead' || a.may('layouts.shared')))
            (account: a, mayShare: a.may('layouts.shared'))
      ];

  /// The names of the sections at the top of notebook [nb], in order, for saving as a layout.
  List<String> topSectionNames(String nb) {
    final all = _repo.loadNodes(nb);
    final s = all.where((n) => n.kind == NodeKind.section && n.parentId == null).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    return [for (final x in s) x.title];
  }

  Future<bool> saveLayout(ServerAccount account,
      {required String name, required List<String> sections, required bool shared}) async {
    try {
      await account.manage('POST', '/api/v1/layouts',
          body: {'name': name, 'kind': 'notebook', 'sections': sections, 'shared': shared});
      return true;
    } catch (_) {
      return false;
    }
  }
}
