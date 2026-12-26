// The tree of sections and pages: adding, renaming, moving, dividers, undoing a
// move, and the recycle bin.
part of '../app_state.dart';

extension AppPageTree on AppState {
  /// [afterId] (a section's own menu, owner 1 Dec: "anywhere in a notebook
  /// section list i right click id like to be able to create a new section
  /// and have it inserted there") puts it just below that section, in its
  /// group.
  ///
  /// [nameIt] opens the new row's name for typing; the sidebar's buttons and
  /// menus ask for it. Anything else (the phone layout, a script) does not, so
  /// no name field opens later in a window that did not ask.
  Future<void> addSection(
      {String? groupId,
      String? afterId,
      bool nameIt = false,
      String? title}) async {
    final count = nodes.where((n) => n.kind == NodeKind.section).length;
    // A new section goes just below the one being worked in, and into its
    // group if it is in one, rather than at the very end of the notebook. An
    // explicit [groupId] (made from a group's own menu) goes at that group's end.
    final asked = afterId == null ? null : node(afterId);
    final here = groupId != null
        ? null
        : (asked?.kind == NodeKind.section ? asked : activeSection);
    final into = groupId ?? (here?.kind == NodeKind.section ? here?.parentId : null);
    final n = _putNode(
        notebookId!,
        TreeNode(
            kind: NodeKind.section,
            parentId: into,
            title: title ?? strings.defaultSectionName(count + 1),
            color: AppState._sectionColors[count % AppState._sectionColors.length],
            position: _nextPosition()));
    // A name nobody chose is a name to change: the row opens for typing, as a
    // new group's does (owner, 1 Dec: "have the carret in the section title
    // box"). Set before the row is first drawn, which happens during the page
    // switch below.
    if (nameIt) sectionToRename = n.id;
    reloadNodes();
    if (here != null && here.kind == NodeKind.section) {
      reorderNode(n.id, here.id, after: true, undoable: false);
    }
    // The section and its first page are one step: undo takes both away. The
    // page's title is not opened for typing: the section's name is.
    await addPage(sectionId: n.id, recordUndo: false, focusTitle: false);
    pushCreateUndo(n.id);
  }

  /// **A ready-made layout's sections**, in a notebook just made: the notebook's
  /// own first section takes the first name and the rest follow, each with its
  /// first page. Nothing is written for an empty list.
  Future<void> _startSections(List<String> names) async {
    if (names.isEmpty) return;
    final first = nodes.firstWhere((n) => n.kind == NodeKind.section);
    renameNode(first.id, names.first);
    for (final name in names.skip(1)) {
      await addSection(title: name);
    }
    // Back on the first one, where a person starts.
    final firstPage = nodes.firstWhere(
        (n) => n.kind == NodeKind.page && n.parentId == first.id);
    await selectPage(firstPage.id);
  }

  /// [afterId], a group or a section, puts the new group just below that
  /// group, or below the group that section is in. Groups are only ever at
  /// the top (`model/tree_shape.dart`), so from a loose section it goes last
  /// among the groups, which is where a new one always went.
  void addSectionGroup({String? afterId}) {
    final count = nodes.where((n) => n.kind == NodeKind.sectionGroup).length;
    final g = _putNode(
        notebookId!,
        TreeNode(
            kind: NodeKind.sectionGroup,
            title: strings.defaultGroupName(count + 1),
            position: _nextPosition()));
    reloadNodes();
    final at = afterId == null ? null : node(afterId);
    final besideGroup = at?.kind == NodeKind.sectionGroup
        ? at
        : (at?.parentId == null ? null : node(at!.parentId!));
    if (besideGroup != null && besideGroup.kind == NodeKind.sectionGroup) {
      reorderNode(g.id, besideGroup.id, after: true, undoable: false);
    }
    // A name nobody chose is a name to change: open it for typing.
    groupToRename = g.id;
    pushCreateUndo(g.id);
    _changed();
  }

  /// The colour the next section made will take, so the "New section" row in
  /// the plus menu can show it before anyone clicks.
  String get nextSectionColorToken {
    final count = nodes.where((n) => n.kind == NodeKind.section).length;
    // Sections flow on from the notebook's own colour (owner, 25 Nov): a
    // notebook in Fern starts its sections at Fern and runs round the wheel.
    final start = notebookId == null
        ? 0
        : AppState._sectionColors.indexOf(notebookColour(notebookId!));
    return AppState._sectionColors[(start + count) % AppState._sectionColors.length];
  }

  /// A new page beside the one you are on — never one of its children, and
  /// never above them.
  ///
  /// It used to append at the end of the section with `level: 0`, which went
  /// wrong in two ways. Positions are lexicographic keys, and the importer
  /// mints them from a millisecond base (`onenote_import.dart`), so a new
  /// page's key is not reliably after an imported page's — land between a
  /// parent and its sub-pages at level 0 and those sub-pages become YOURS,
  /// because nesting is "the contiguous following run of deeper pages". That
  /// is the reported "it transfers the sub pages to this new page". And a page
  /// made while reading page 3 of 50 belongs near page 3, not at the bottom.
  ///
  /// So the position is not guessed. The section's pages are put in the order
  /// they should be in and renumbered — the same thing `sortSection` does, and
  /// bounded the same way, by the number of pages in one section.
  /// **The shape of the page a new page is filed next to.**
  ///
  /// A page's shape is its [PageProps] — ruling or grid, grid size, width,
  /// and whether it is a boundless canvas or a sheet of paper. A new page
  /// takes it from [filedAfter], the page it is being inserted beneath, or
  /// from the last page already in the section when it is going at the end.
  ///
  /// **Why from the neighbour rather than from the page on screen.** Only the
  /// paper size and orientation were ever carried over, and they were taken
  /// from whatever page you happened to be looking at — so setting a section
  /// to grid paper did nothing for the next page in it, while adding a page
  /// to Maths straight after reading an essay in English dragged the essay's
  /// shape across. Pages live in sections, so the neighbour is the honest
  /// source: set your Maths pages to grid once and new Maths pages are grid,
  /// with nothing to configure and no setting to find.
  ///
  /// This is what replaced page templates for the LAYOUT half of the job
  /// ([duplicatePage] is the other half): the shape applies itself instead of
  /// being asked for, which is the only version of it that costs no clicks.
  ///
  /// Null when the section has no pages yet — then the defaults are right.
  Future<PageProps?> _shapeToInherit(
      String sectionId, TreeNode? filedAfter) async {
    final nb = notebookId;
    if (nb == null) return null;
    final existing = pagesOf(sectionId);
    final src = filedAfter ?? (existing.isEmpty ? null : existing.last);
    if (src == null) return null;
    // The open page's props are the ones on the SCREEN, which can be newer
    // than the ones on disk — the shape may have been changed a moment ago.
    final from =
        src.id == pageId ? pageProps : (await engine.loadPage(nb, src.id)).props;
    // A copy: `PageProps` is mutable, and the new page must not share the
    // object the page it was modelled on is still using.
    return PageProps.fromJson(from.toJson());
  }

  /// Give the page just created in [sectionId] the shape of its neighbour.
  ///
  /// Written BEFORE the page is opened, so [selectPage] loads it the way it
  /// loads any other page's and nothing has to be marked dirty.
  Future<void> _inheritShape(String sectionId, TreeNode? filedAfter,
      String newPageId) async {
    // The notebook the page was made in, read before the wait: another may be
    // open by the time the neighbour's shape has been read.
    final nb = notebookId!;
    final shape = await _shapeToInherit(sectionId, filedAfter);
    if (shape != null) importPage(nb, newPageId, const <Block>[], shape);
  }

  Future<void> addPage(
      {String? sectionId, bool recordUndo = true, bool focusTitle = true}) async {
    sectionId ??= sectionOf(pageId) ??
        nodes.where((n) => n.kind == NodeKind.section).firstOrNull?.id;
    if (sectionId == null) return;

    final siblings = pagesOf(sectionId);
    final at = siblings.indexWhere((p) => p.id == pageId);
    final current = at < 0 ? null : siblings[at];

    final n = TreeNode(
      kind: NodeKind.page,
      parentId: sectionId,
      title: strings.defaultPageName,
      // A sibling of what you are on: from a sub-page you get another
      // sub-page, at the same indent, under the same parent.
      level: current?.level ?? 0,
      position: _nextPosition(),
    );

    if (current == null) {
      _putNode(notebookId!, n);
    } else {
      // Skip past everything indented BENEATH the current page, so the new
      // page lands after its whole subtree and cannot come between a parent
      // and its children.
      var after = at;
      while (after + 1 < siblings.length &&
          siblings[after + 1].level > current.level) {
        after++;
      }
      final ordered = [...siblings]..insert(after + 1, n);
      var seq = nowMs();
      for (final p in ordered) {
        p.position = 'a${(seq++).toString().padLeft(15, '0')}';
        _putNode(notebookId!, p);
      }
    }

    // The shape of the page it is filed next to — see [_shapeToInherit]. A
    // notebook you are writing an essay in should not drop back to open
    // canvas every time you start the next page, and a section you set to
    // grid paper should stay grid paper.
    final madeIn = notebookId;
    await _inheritShape(sectionId, current, n.id);
    // A notebook switched to meanwhile is not the one this page is in.
    if (notebookId != madeIn) return;
    reloadNodes();
    await selectPage(n.id);
    if (pageProps.isPaged) {
      // A sheet needs its body box, and its blocks pulled inside the paper.
      // That is [setPageLayout]'s work, not a property assignment's.
      setPageLayout('paged',
          paper: pageProps.paperSize, landscape: pageProps.landscape);
    }
    // Cursor lands in the title (OneNote behaviour), unless the page came
    // with a new section, whose name is the one to type.
    if (focusTitle) pendingTitleEdit = n.id;
    // After the page switch, which clears the stack (see [deleteNode]).
    if (recordUndo) pushCreateUndo(n.id);
    _changed();
  }

  /// A new page indented one level UNDER the one you are on.
  ///
  /// The deliberate version of what [addPage] must never do by accident. It
  /// takes no children from the current page — it is inserted directly beneath
  /// it, ahead of any existing sub-pages, so those stay where they were.
  Future<void> addSubpage() async {
    final current = pageId == null ? null : node(pageId!);
    if (current == null || current.kind != NodeKind.page) return addPage();
    final sectionId = current.parentId;
    if (sectionId == null) return addPage();

    final siblings = pagesOf(sectionId);
    final at = siblings.indexWhere((p) => p.id == current.id);
    if (at < 0) return addPage();

    final n = TreeNode(
      kind: NodeKind.page,
      parentId: sectionId,
      title: strings.defaultPageName,
      // Clamped to the same 0..2 the indent action allows; a page already at
      // the deepest level gets a sibling rather than an illegal fourth level.
      level: (current.level + 1).clamp(0, 2),
      position: _nextPosition(),
    );
    final ordered = [...siblings]..insert(at + 1, n);
    var seq = nowMs();
    for (final p in ordered) {
      p.position = 'a${(seq++).toString().padLeft(15, '0')}';
      _putNode(notebookId!, p);
    }
    // From the page it is filed under, for the same reason as [addPage].
    final madeIn = notebookId;
    await _inheritShape(sectionId, current, n.id);
    // A notebook switched to meanwhile is not the one this page is in.
    if (notebookId != madeIn) return;
    reloadNodes();
    await selectPage(n.id);
    if (pageProps.isPaged) {
      setPageLayout('paged',
          paper: pageProps.paperSize, landscape: pageProps.landscape);
    }
    pendingTitleEdit = n.id;
    pushCreateUndo(n.id);
    _changed();
  }

  /// **Copy a page — everything on it — to a new page just below it.**
  ///
  /// The honest version of what page templates were reaching for. A layout
  /// you want again is a page you keep, and copying one needs no new noun, no
  /// picker and no preview, because you are looking at the thing you are
  /// about to copy. The owner on templates: *"at the moment they really arent
  /// that helpful at all, i havent personally used them beyond basic testing,
  /// and i think in their current format they arent actually useful to really
  /// anyone."*
  ///
  /// Sub-pages are NOT copied: this is one page, filed after the source's
  /// whole subtree so it can never land between a page and its children.
  /// Returns the copy's id, or null when there was nothing to copy.
  Future<String?> duplicatePage(String pageId) async {
    final nb = notebookId;
    final src = node(pageId);
    final sectionId = src?.parentId;
    if (nb == null ||
        src == null ||
        src.kind != NodeKind.page ||
        sectionId == null) {
      return null;
    }
    // The source is usually the page being looked at, and its last keystroke
    // may still be sat on the save debounce. Copy what is on the SCREEN, not
    // what was last written to disk.
    await flushSave();
    final data = await engine.loadPage(nb, pageId);

    final siblings = pagesOf(sectionId);
    final at = siblings.indexWhere((p) => p.id == pageId);
    if (at < 0) return null;
    final copy = TreeNode(
      kind: NodeKind.page,
      // The same words [Repository.duplicateNotebook] uses, so the two things
      // in this app that duplicate are named the same way.
      title: strings.defaultCopyName(src.title),
      parentId: sectionId,
      color: src.color,
      icon: src.icon,
      level: src.level,
      position: _nextPosition(),
    );
    // Past everything indented beneath the source, the rule [addPage] follows.
    var after = at;
    while (after + 1 < siblings.length &&
        siblings[after + 1].level > src.level) {
      after++;
    }
    final ordered = [...siblings]..insert(after + 1, copy);
    var seq = nowMs();
    for (final p in ordered) {
      p.position = 'a${(seq++).toString().padLeft(15, '0')}';
      _putNode(nb, p);
    }

    // **A new id for every block.** A block id is the handle that a reminder,
    // a flashcard's review history and a link hold a block by, so a copy that
    // reused them would answer for the original — two pages laying claim to
    // one review schedule. Blob references are copied AS THEY ARE: the bytes
    // are content-addressed, so a picture is shared rather than stored twice.
    final oldToNew = <String, String>{};
    final copied = [
      for (final b in data.blocks)
        Block.fromJson({...b.toJson(), 'id': oldToNew[b.id] = newId()})
    ];
    // A graph or substitute block names the equation it was made from by id.
    // Without this the copy's graph followed the ORIGINAL page's equation:
    // edit the numbers on the copy and its graph did not move.
    AppState.relinkGraphsIn(copied, oldToNew);
    importPage(nb, copy.id, copied, data.props);

    _copyOwnProtection(pageId, copy.id);

    reloadNodes();
    await selectPage(copy.id);
    pendingTitleEdit = copy.id; // the first thing anybody does is name it
    _changed();
    return copy.id;
  }

  /// **A locked page must not launder into an unlocked copy.** A passcode on
  /// the section above is inherited for free, because a lock is resolved by
  /// walking UP from the page — but one on [from] itself has to come along to
  /// [to]. The copy is exactly as unlocked as the source is at this moment,
  /// which is the honest answer: reading the source is what you just did.
  void _copyOwnProtection(String from, String to) {
    final own = protectionFor(from);
    if (own == null) return;
    _repo.setSetting(_protectKey(to), own.toJson());
    _protectedIds.add(to);
    if (_unlocked.containsKey(from)) {
      _unlocked[to] = _unlocked[from];
    }
    // **Except under "Every time it is opened", where the copy asks.** That
    // policy's unlock lives in [_visitUnlocks] and lasts one visit, and the
    // `selectPage` that follows a copy is a visit to a different page — so
    // there is nothing to carry, and carrying it would be carrying it past
    // the one thing it is scoped to. The sentence above is about the three
    // CACHED policies; this is the fourth behaving as it says on the dialog.
    _gateRevision++;
  }

  void renameNode(String id, String title) {
    final n = node(id);
    if (n == null) return; // deleted while a menu was open
    n.title = title;
    _putNode(notebookId!, n);
    bumpNodes();
    _changed();
  }

  /// Recolour a section.
  ///
  /// The colour chip has always been rendered but only ever *written* by the
  /// OneNote importer, so on a notebook you started yourself every section was
  /// the same colour with no way to change it — a control that looks
  /// interactive and isn't.
  void setNodeColor(String id, String? token) {
    final n = node(id);
    if (n == null) return; // deleted while a menu was open
    n.color = token;
    _putNode(notebookId!, n);
    bumpNodes();
    _changed();
  }

  /// Give a section or page an icon, or null for its own again. See
  /// [TreeNode.icon] for why taking one off is stored as empty.
  void setNodeIcon(String id, String? token) {
    final n = node(id);
    if (n == null || (n.icon ?? '') == (token ?? '')) return;
    n.icon = token ?? '';
    _putNode(notebookId!, n);
    bumpNodes();
    _changed();
  }

  /// Put a divider above page [id] saying [label] (empty: a plain line), or
  /// take the one there off with null.
  void setPageDivider(String id, String? label) {
    final n = node(id);
    if (n == null || n.kind != NodeKind.page || n.dividerLabel == label?.trim()) {
      return;
    }
    final before = _placesAround(n, n.parentId);
    n.divider = TreeNode.dividerOf(label);
    _putNode(notebookId!, n);
    _pushPlacesUndo(before);
    bumpNodes();
    _changed();
  }

  /// Drag the divider above page [fromId] to above or below page [targetId],
  /// in the same section. Below the last page there is nothing for it to
  /// divide, so it stays where it was; and so it does where one already is.
  void movePageDivider(String fromId, String targetId, {required bool after}) {
    final from = node(fromId), target = node(targetId);
    if (from?.dividerLabel == null || target?.parentId != from!.parentId) return;
    // Above whichever top-level page starts there: a divider is not drawn
    // inside a page's subpages, where folding would hide it.
    final tops = [
      for (final p in pagesOf(from.parentId!))
        if (p.level == 0 || p.id == targetId) p
    ];
    var at = tops.indexWhere((p) => p.id == targetId);
    if (at < 0) return;
    if (after) at++;
    while (at > 0 && at < tops.length && tops[at].level > 0) {
      after ? at++ : at--;
    }
    if (at >= tops.length) return;
    final before = _placesAround(from, from.parentId);
    if (!_giveDivider(from, tops[at])) return;
    _pushPlacesUndo(before);
    bumpNodes();
    _changed();
  }

  /// Hand [from]'s divider to [to]. False when [to] has one of its own, which
  /// is never written over.
  bool _giveDivider(TreeNode from, TreeNode to) {
    if (from.dividerLabel == null || to.dividerLabel != null || from == to) {
      return false;
    }
    to.divider = from.divider;
    from.divider = '';
    _putNode(notebookId!, to);
    _putNode(notebookId!, from);
    return true;
  }

  /// Page [n] is about to leave its place, with its subpages when [withRun]:
  /// the divider above it stays where it is, above the page that moves up.
  /// With nothing left below it (or another divider right there) it goes along,
  /// so a label somebody typed is never lost. Returns the page that took it.
  TreeNode? _leaveDivider(TreeNode n, {bool withRun = true}) {
    if (n.kind != NodeKind.page || n.dividerLabel == null) return null;
    final siblings = pagesOf(n.parentId!);
    var at = siblings.indexWhere((p) => p.id == n.id) + 1;
    if (at == 0) return null;
    while (withRun && at < siblings.length && siblings[at].level > n.level) {
      at++;
    }
    if (at >= siblings.length) return null;
    return _giveDivider(n, siblings[at]) ? siblings[at] : null;
  }

  void _takeDividerBack(String restored) {
    final left = _dividerLeftWith.remove(restored);
    final n = node(restored), holder = node(left);
    if (n == null || holder == null || n.parentId != holder.parentId) return;
    if (_giveDivider(holder, n)) bumpNodes();
  }

  /// Subpage indent (ORG-6): level 0..2.
  void indentPage(String id, int delta) {
    final n = node(id);
    if (n == null || n.kind != NodeKind.page) return;
    // A subpage folds away with its page, and must not take a divider with it.
    if (delta > 0) _leaveDivider(n);
    n.level = (n.level + delta).clamp(0, 2);
    _putNode(notebookId!, n);
    bumpNodes();
    _changed();
  }

  /// Reorder among siblings (ORG-2, menu-driven for MVP).
  /// Drop [movingId] immediately before or after [targetId] among its siblings
  /// (ORG-2).
  ///
  /// Rebuilds every sibling's position rather than inventing a key between two
  /// neighbours: the position scheme is `'a' + padded-ms`, so there is no
  /// guaranteed gap between adjacent keys, and manufacturing one would collide
  /// eventually. Rewriting the run is O(siblings) and always correct.
  ///
  /// Subpages travel with their parent, for the same reason section sorting
  /// does it: the navigator renders hierarchy from contiguous runs, so moving
  /// a page without its children silently reparents them.
  void reorderNode(String movingId, String targetId,
      {required bool after, bool undoable = true}) {
    final moving = node(movingId), target = node(targetId);
    if (moving == null || target == null || movingId == targetId) return;
    if (moving.kind != target.kind) return;

    // The moving node is counted even when it comes from another parent (a
    // section dragged into a group at a chosen row): it is re-parented below.
    final siblings = nodes
        .where((s) =>
            s.kind == moving.kind &&
            (s.parentId == target.parentId || s.id == movingId))
        .toList();
    if (siblings.isEmpty) return;

    // Group each top-level entry with the deeper-level run that follows it.
    final groups = <List<TreeNode>>[];
    for (final s in siblings) {
      if (s.level == 0 || groups.isEmpty) {
        groups.add([s]);
      } else {
        groups.last.add(s);
      }
    }
    final movingGroup =
        groups.where((g) => g.any((n) => n.id == movingId)).firstOrNull;
    if (movingGroup == null) return;
    // Dropping a page onto its own subpage would try to nest it inside itself.
    if (movingGroup.any((n) => n.id == targetId) &&
        movingGroup.first.id != targetId) {
      return;
    }
    final before = _placesAround(moving, target.parentId);
    _leaveDivider(movingGroup.first);
    groups.remove(movingGroup);
    final targetGroup =
        groups.where((g) => g.any((n) => n.id == targetId)).firstOrNull;
    final at = targetGroup == null
        ? groups.length
        : groups.indexOf(targetGroup) + (after ? 1 : 0);
    groups.insert(at.clamp(0, groups.length), movingGroup);
    // Just above the first page under a divider is still under the divider.
    if (!after && targetGroup != null) {
      _giveDivider(targetGroup.first, movingGroup.first);
    }

    // Re-parent in case the page came from another section.
    if (moving.parentId != target.parentId) {
      moving.parentId = target.parentId;
    }
    var seq = nowMs();
    for (final g in groups) {
      for (final n in g) {
        n.position = 'a${(seq++).toString().padLeft(15, '0')}';
        _putNode(notebookId!, n);
      }
    }
    if (undoable) _pushPlacesUndo(before);
    reloadNodes();
    _changed();
  }

  /// **Send [id] to the end of the list it is in.**
  ///
  /// The owner: *"if i drop it anywhere in the column below the existing
  /// pages, it should move it to the bottom."* Which is what dropping
  /// something in the space under a list means everywhere else — and until
  /// now meant nothing at all here, because the only drop targets were the
  /// rows themselves and there is no row down there to hit.
  ///
  /// Not [reorderNode] against the last row, for two reasons. A page dropped
  /// past the end of the list is a TOP-LEVEL page by the act of putting it
  /// there, so a subpage dragged down here is promoted rather than left as an
  /// orphan indented under nothing. And the last row is often a subpage, so
  /// "after the last row" and "at the end of the list" are different places.
  ///
  /// [into] re-parents on the way, for a section dropped below every group:
  /// it belongs to the notebook now, not to whichever group it came out of.
  void moveNodeToEnd(String id, {String? into, bool reparent = false}) {
    final n = node(id);
    if (n == null) return;
    final before = _placesAround(n, reparent ? into : n.parentId);
    _leaveDivider(n, withRun: false);
    if (reparent) n.parentId = into;
    // A page that lands at the end of a section's list is a page of that
    // section, not a subpage of whatever used to be above it.
    if (n.kind == NodeKind.page) n.level = 0;
    // One millisecond past the latest sibling rather than simply "now": two
    // drops inside the same millisecond would otherwise tie, and a tie is
    // decided by whatever the id sort does, which is not what was asked for.
    var last = nowMs();
    for (final s in nodes) {
      if (s.kind != n.kind || s.parentId != n.parentId || s.id == n.id) {
        continue;
      }
      final v = int.tryParse(s.position.replaceFirst('a', ''));
      if (v != null && v >= last) last = v + 1;
    }
    n.position = 'a${last.toString().padLeft(15, '0')}';
    _putNode(notebookId!, n);
    _pushPlacesUndo(before);
    reloadNodes();
    _changed();
  }

  void moveNode(String id, int delta) {
    final n = node(id);
    if (n == null) return;
    final siblings = nodes
        .where((s) => s.kind == n.kind && s.parentId == n.parentId)
        .toList();
    final i = siblings.indexWhere((s) => s.id == id);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= siblings.length) return;
    final other = siblings[j];
    final before = _placesAround(n, n.parentId);
    final tmp = n.position;
    n.position = other.position;
    other.position = tmp;
    // A divider keeps its place, so the two trade that as well.
    if (n.divider != other.divider) {
      final d = n.divider ?? '';
      n.divider = other.divider ?? '';
      other.divider = d;
    }
    _putNode(notebookId!, n);
    _putNode(notebookId!, other);
    _pushPlacesUndo(before);
    reloadNodes();
    _changed();
  }

  void moveSectionToGroup(String sectionId, String? groupId) {
    final n = node(sectionId);
    if (n == null || n.kind != NodeKind.section) return;
    final before = _placesAround(n, groupId);
    n.parentId = groupId;
    _putNode(notebookId!, n);
    _pushPlacesUndo(before);
    reloadNodes();
    _changed();
  }

  /// Where [moving] and everything of its kind beside it (in its list now,
  /// and in [intoParent]'s) are: id, parent, position, level, divider.
  List<List<Object?>> _placesAround(TreeNode moving, String? intoParent) => [
        for (final n in nodes)
          if (n.kind == moving.kind &&
              (n.id == moving.id ||
                  n.parentId == moving.parentId ||
                  n.parentId == intoParent))
            [n.id, n.parentId, n.position, n.level, n.divider]
      ];

  /// Record a move as one step, from [before] to how those nodes are now.
  void _pushPlacesUndo(List<List<Object?>> before) {
    final after = [
      for (final e in before)
        if (_byId(e[0] as String) case final n?)
          [n.id, n.parentId, n.position, n.level, n.divider]
    ];
    _undo.add(jsonEncode({
      AppState._kPlaces: {'nb': notebookId, 'before': before, 'after': after}
    }));
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
    undoSerial++;
  }

  TreeNode? _byId(String id) => nodes.where((n) => n.id == id).firstOrNull;

  /// Put the nodes named in [m]'s [which] list back where it says.
  void _applyPlaces(Map<String, dynamic> m, String which) {
    if (m['nb'] != notebookId) return;
    for (final e in (m[which] as List).cast<List>()) {
      final n = _byId(e[0] as String);
      if (n == null) continue;
      n
        ..parentId = e[1] as String?
        ..position = e[2] as String
        ..level = (e[3] as num).toInt()
        ..divider = e[4] as String? ?? (n.divider == null ? null : '');
      _putNode(notebookId!, n);
    }
    reloadNodes();
    navRevision++;
    _changed();
  }

  /// **Drop one section on another to group them.**
  ///
  /// Two loose sections become the two members of a new group, which takes the
  /// place of the one that was dropped on and opens for renaming. When the one
  /// dropped on is already in a group there is nothing to make: the other joins
  /// that group. The two keep the order they already had, so nothing is
  /// shuffled by the act of grouping them.
  ///
  /// Returns the group the two now share, or null when nothing happened (the
  /// same section twice, something that is not a section, a read-only notebook).
  String? groupSectionsTogether(String movingId, String targetId) {
    final a = node(movingId), b = node(targetId);
    if (a == null || b == null || a.id == b.id) return null;
    if (a.kind != NodeKind.section || b.kind != NodeKind.section) return null;
    if (notebookIsReadOnly(notebookId!)) return null;
    final existing = b.parentId;
    if (existing != null) {
      // Into the group AT the row it was dropped on (just below it), not at the
      // group's far end: the drop said where, and a second drag to put it there
      // was the complaint. [reorderNode] also moves it across groups.
      reorderNode(a.id, b.id, after: true);
      return existing;
    }
    pushUndo();
    final count = nodes.where((n) => n.kind == NodeKind.sectionGroup).length;
    final g = _putNode(
        notebookId!,
        TreeNode(
            kind: NodeKind.sectionGroup,
            title: strings.defaultGroupName(count + 1),
            position: b.position));
    a.parentId = g.id;
    b.parentId = g.id;
    _putNode(notebookId!, a);
    _putNode(notebookId!, b);
    reloadNodes();
    groupToRename = g.id;
    _changed();
    return g.id;
  }

  /// **Make a group around one section** — *Move to group ▸ New group* (#18).
  ///
  /// The group takes the section's place in the list and the section goes
  /// into it, so nothing moves on screen but the indent; the group's name
  /// opens for typing, as any new group's does. Returns the group, or null
  /// when nothing happened.
  ///
  /// No "made a group" undo step, as with [groupSectionsTogether]: undoing a
  /// made group deletes it, and this one is made with a section inside, which
  /// would go to the recycle bin with it.
  String? groupSectionAlone(String sectionId) {
    final s = node(sectionId);
    if (s == null || s.kind != NodeKind.section) return null;
    if (notebookIsReadOnly(notebookId!)) return null;
    final count = nodes.where((n) => n.kind == NodeKind.sectionGroup).length;
    // Top level, always: the navigator draws groups at the top level only.
    // A section already in a group leaves it, and the new group stands where
    // that group does.
    final at = node(s.parentId)?.position ?? s.position;
    final g = _putNode(
        notebookId!,
        TreeNode(
            kind: NodeKind.sectionGroup,
            title: strings.defaultGroupName(count + 1),
            position: at));
    s.parentId = g.id;
    _putNode(notebookId!, s);
    reloadNodes();
    groupToRename = g.id;
    _changed();
    return g.id;
  }

  TreeNode? node(String? id) =>
      id == null ? null : nodes.where((n) => n.id == id).firstOrNull;

  // ── Recycle bin (ORG-7) ────────────────────────────────────────────────

  List<({String id, String kind, String title, int deletedAt})>
      deletedNodes() => _repo.loadDeletedNodes(notebookId!);

  Future<void> restoreDeleted(String id) async {
    if (notebookIsReadOnly(notebookId!)) return;
    // Restore is the ONLY thing that clears a delete (ADR-0006 §6a.3). An edit
    // must never resurrect a deleted node, or "delete wins" would silently
    // become "whichever device wrote last wins".
    _recordRestored(notebookId!, _repo.restoreNode(notebookId!, id));
    reloadNodes();
    _takeDividerBack(id);
    _changed();
  }

  /// Tell the log every node a restore took out of the recycle bin (S6). The
  /// container restores the subtree and the ancestors; a restore recorded
  /// for the one node named left the rest in the bin on every other device.
  void _recordRestored(String nb, List<String> ids) {
    final r = _recorderFor(nb);
    if (r == null) return;
    for (final id in ids) {
      r.nodeRestored(id);
    }
    // What is still in the bin here and the log now has live: a page that
    // went in with its section stays in the bin when only a page beside it
    // is restored (which brings the section back). The log only knew it as
    // "under a deleted section", so it says so now, at the same instant.
    for (final e in _repo.deletedNodeStamps(nb).entries) {
      if (AppState._liveInLog(r, e.key)) r.nodeDeleted(e.key, at: e.value);
    }
  }

  /// Whether [id] is in the recycle bin because another device had deleted
  /// it for good while this or another device was still changing it (S6,
  /// ADR-0009 §4). The bin says so on its row.
  bool deletedAfterPurgeElsewhere(String id) {
    final nb = notebookId;
    if (nb == null) return false;
    return _recorders[nb]?.state.nodes[id]?.afterPurge ?? false;
  }

  void purgeDeleted(String id) {
    if (notebookIsReadOnly(notebookId!)) return;
    // **Still in the bin?** "Delete permanently" asks first, and the answer
    // can arrive after the item was restored (Ctrl+Z behind the dialog,
    // another device, a sync). `purgeNode` ends in an unconditional DELETE,
    // so without this a restored page was destroyed (#105). The check lives
    // here and not in `NotebookWriter.purgeNode`, because the importer purges
    // live, seeded nodes through that.
    if (!_repo.loadDeletedNodes(notebookId!).any((d) => d.id == id)) return;
    // Every node the purge took, not only the one named (S6): the container
    // cascades to the subtree, and a purge recorded for the section alone
    // left its pages in the log, live under a parent that no longer exists.
    final r = _recorderFor(notebookId!);
    for (final gone in _repo.purgeNode(notebookId!, id).reversed) {
      r?.nodePurged(gone);
    }
    _binItems = null;
    _changed();
  }
}
