/// Everything about studying your notes, owned by one object (E3).
///
/// **Why this is its own file.** `AppState` had grown to twenty-seven sections
/// and ~3,200 lines, not because any one of them was badly written but because
/// there was nowhere else for state to land — so every feature added another
/// section, and `notifyListeners` offered a rebuild of all of it to everyone.
/// The 2026-08 review named the three most separable clusters; this is the
/// first, and the one that had just grown again for the exam countdown.
///
/// **The coupling is stated rather than assumed.** A deck is derived from the
/// document — the notebook's pages, the open page's blocks, and the revision
/// counters that say when either changed — so this cannot be a free-standing
/// object. Instead of reaching into `AppState`, it depends on [StudyDocument]:
/// eight members, all of which `AppState` already had. That is the whole
/// surface, it is checked by the compiler, and it makes this class testable
/// against a fake document rather than a whole application.
///
/// Settings arrive as two callbacks for the same reason, and by the same
/// precedent the sync recorder already set: what this needs from the
/// repository is "read a key, write a key", not a database.
library;

import 'package:flutter/foundation.dart';

import '../model/models.dart';
import '../study/flashcards.dart';
import '../study/study_stats.dart';

/// The slice of the open document a deck is derived from.
///
/// Deliberately read-only. Study state observes the document and never edits
/// it: the cards are a *view* of the notes, which is the scope guard the
/// flashcard model was built around, and it is worth having the type system
/// hold that line rather than a comment.
/// Getters throughout, so the read-only intent is enforced rather than
/// described — a field here would let study code assign to the document.
abstract interface class StudyDocument {
  /// The open notebook, or null when none is.
  String? get notebookId;

  /// The open notebook's tree, ordered by position.
  List<TreeNode> get nodes;

  /// The open page, or null.
  String? get pageId;

  /// The focused section — what "this section" means to a study surface.
  String? get activeSectionId;

  /// The open page's blocks, live in memory.
  List<Block> get blocks;

  /// Read a *closed* page from storage. Editors use this; it hands out fresh
  /// objects that are safe to mutate.
  PageData readPage(String id);

  /// Read a *closed* page through the repository's shared decoded cache.
  /// **Read-only** — the result is shared with every other caller. The deck
  /// build is exactly the kind of caller this exists for: it revisits the
  /// same unchanged pages on every rebuild.
  PageData readPageShared(String id);

  /// Ids of pages whose stored content can carry tags — a cheap SQL prefilter,
  /// not a maintained index (see `Repository.pageIdsWithTags`). Cards only
  /// ever come from tagged lines, so pages outside this set need not be read
  /// at all, which is most of them.
  Set<String> pageIdsWithTags();

  /// Ids of pages that can hold a card by ANY route: a tag, a card on a line,
  /// a card in a paragraph, or a card block. What the deck is built from;
  /// [pageIdsWithTags] alone left out every closed page whose cards had no tag.
  Set<String> pageIdsWithCards();

  /// True while this notebook's old-form cards are still being turned into
  /// card objects. See [StudyState._persistCardStates].
  bool get cardUpgradePending;

  /// Every block id in the notebook, from a raw scan of the stored JSON.
  /// May over-collect (a lookalike string in note text); must never miss a
  /// real block. Exists so [StudyState]'s prune guard does not force a full
  /// decode of every page. With [onPages], only those pages' blocks.
  Set<String> allBlockIds({Set<String>? onPages});

  /// Bumped when a page's stored content is replaced wholesale (undo, version
  /// restore, sync pull).
  int get docRevision;

  /// Bumped whenever the open page's content changed from outside its
  /// editors, including another device's change taken in place.
  int get contentRevision;

  /// Bumped when the tree changes shape or a node's rendered fields change.
  int get nodesRevision;

  /// Is this page behind a passcode right now?
  ///
  /// The deck reads the TEXT of every tagged line, so without this a locked
  /// page's questions and definitions are dealt straight onto a flashcard —
  /// content the app has just refused to show on the page itself.
  bool isPageLocked(String pageId);

  /// Bumped whenever the answer to [isPageLocked] could have changed, so the
  /// deck cache does not serve a deck built before the lock.
  int get gateRevision;
}

class StudyState extends ChangeNotifier {
  StudyState(
    this._doc, {
    required Object? Function(String key) readSetting,
    required void Function(String key, Object? value) writeSetting,
  })  : _read = readSetting,
        _write = writeSetting;

  final StudyDocument _doc;
  final Object? Function(String) _read;
  final void Function(String, Object?) _write;

  /// Scheduling state per card id. Workspace-scoped and **not synced**: when
  /// you should review is personal, and pushing it through the op log would
  /// make one person's review schedule everyone's on a shared notebook.
  final Map<String, CardState> _cardStates = {};

  /// Reviews per local calendar day (P1). Workspace-wide and **not** per
  /// notebook: a streak is a fact about the student's week, not about one
  /// subject, and splitting it per notebook would mean a diligent week spent
  /// across three modules showed as three broken streaks.
  final StudyDays _studyDays = {};

  /// Exam day per section, keyed `'<notebookId>:<sectionId>'` → `'yyyy-mm-dd'`.
  ///
  /// Workspace settings rather than the node envelope, matching where card
  /// schedules and favourites already live. The node envelope would put the
  /// date in the op log, i.e. push *your* exam date onto everyone sharing a
  /// group notebook — and the format is frozen at v1, so adding a field there
  /// is a format decision rather than a feature. If it should ever be shared,
  /// that is the migration; nothing here forecloses it.
  ///
  /// A `yyyy-mm-dd` string, not an epoch: an exam is a day in a calendar, and
  /// an instant would land on the wrong side of midnight for anyone whose
  /// timezone shifts between setting it and reading it back.
  final Map<String, String> _examDates = {};

  /// Optional clock time per section, same key → `'HH:mm'` (24-hour).
  ///
  /// **A separate map, not a richer value in [_examDates].** Two reasons, and
  /// the second is the load-bearing one:
  ///
  /// 1. Every existing setting file already holds `'yyyy-mm-dd'` strings, and a
  ///    separate key means old data keeps loading with no migration and no
  ///    "what if this one is the new shape" branch in [load].
  /// 2. **The date and the time are used for different things.** The countdown,
  ///    the revision plan and the day bucketing are all *day* arithmetic and
  ///    must stay that way — an exam at 09:00 is not "today" for eight hours
  ///    fewer than an exam at 17:00. The time is presentation and alerting
  ///    only. Keeping it in its own map makes it structurally impossible for a
  ///    caller to accidentally do day maths on an instant.
  ///
  /// An entry here without a matching [_examDates] entry is meaningless and is
  /// dropped on load.
  final Map<String, String> _examTimes = {};

  /// Closed-page cards, keyed by scope.
  ///
  /// **This cache is not an optimisation, it is a correctness-of-experience
  /// fix.** Building a deck reads and JSON-decodes *every page in the
  /// notebook* from SQLite. The study button lives in the command bar, which
  /// rebuilds on every notify — i.e. every keystroke — so an uncached deck
  /// meant ~324 database reads per character typed on a real notebook, and the
  /// app crawled. Any widget that shows a count must go through here.
  ///
  /// A **map**, not one slot, because several scopes are asked for in the same
  /// frame: the deck picker shows this-page / this-section / whole-notebook
  /// counts side by side, and `_persistCardStates` prunes against the whole
  /// notebook while the panel is scoped to a section. With one slot those
  /// alternating keys evict each other, so every single call would re-read the
  /// entire notebook — the exact regression the cache exists to prevent, with
  /// the cache still nominally in place. Bounded because scopes are few and a
  /// stale entry costs memory for a deck nobody is looking at.
  final Map<String, List<Flashcard>> _deckCache = {};
  static const _deckCacheMax = 6;

  /// Every block id the last whole-notebook deck build walked past.
  ///
  /// Needed because card scheduling is stored per WORKSPACE while a deck is
  /// per NOTEBOOK: without knowing which ids belong to the notebook in front
  /// of us, pruning "everything not in this deck" deletes every other
  /// notebook's review history. See [_persistCardStates].
  Set<String> _notebookBlockIds = const {};

  /// The OPEN page's cards, held separately from [_deckCache].
  ///
  /// Two caches rather than one, because the two halves go stale for different
  /// reasons and cost wildly different amounts to rebuild. Closed pages come
  /// from SQLite and only change structurally; the open page changes on every
  /// keystroke but is already in memory. Merging them into one key meant either
  /// re-reading the whole notebook per character (the regression) or a tagged
  /// line producing no card until you navigated away (the bug).
  ({String key, List<Flashcard> cards})? _liveDeckCache;

  /// Bumped whenever the open page's content changes, so the live half of the
  /// deck rebuilds — once per edit, not once per widget rebuild.
  int _contentRevision = 0;

  /// Bumped whenever anything this object owns changes — a card's schedule, an
  /// exam date — so surfaces built on it can key a cache off it.
  ///
  /// Exam dates count, and that is not cosmetic: the planner's agenda is cached
  /// on this counter, so a `setExamDate` that only notified would repaint a
  /// panel that then rebuilt the *same cached agenda* and showed no date at
  /// all.
  int studyRevision = 0;

  /// The open page was edited.
  ///
  /// A method rather than a public counter: what `AppState.markDirty` knows is
  /// "the page changed", and how finely this class chooses to rebuild from that
  /// is nobody else's business. Deliberately does **not** notify — it is called
  /// on every keystroke, and `markDirty` is already notifying.
  void noteContentChanged() => _contentRevision++;

  /// Restore persisted state. Called once, from `AppState.init`.
  void load() {
    final cs = _read('cardStates');
    if (cs is Map) {
      cs.forEach((k, v) => _cardStates['$k'] = CardState.fromJson(v));
    }
    final sd = _read('studyDays');
    if (sd is Map) {
      sd.forEach((k, v) {
        final n = (v as num?)?.toInt() ?? 0;
        if (n > 0 && parseDayKey('$k') != null) _studyDays['$k'] = n;
      });
    }
    final ex = _read('examDates');
    if (ex is Map) {
      ex.forEach((k, v) {
        if (v is String && parseDayKey(v) != null) _examDates['$k'] = v;
      });
    }
    final et = _read('examTimes');
    if (et is Map) {
      et.forEach((k, v) {
        // Only for a section that actually has a date — a stray time would
        // otherwise sit in the file for ever with nothing to attach to.
        if (v is String && _parseClock(v) != null && _examDates.containsKey('$k')) {
          _examTimes['$k'] = v;
        }
      });
    }
  }

  /// `'HH:mm'` → minutes past midnight, or null if it is not that.
  static int? _parseClock(String s) {
    final parts = s.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 60 + m;
  }

  // ── The deck ──────────────────────────────────────────────────────────

  /// Every card in a scope, in page order.
  ///
  /// Scope narrows outward-in: [pageId] beats [sectionId] beats the whole
  /// notebook. Pages ARE the deck structure — a lecture page is a deck without
  /// anyone having to build one.
  List<Flashcard> deck({String? sectionId, String? pageId}) {
    if (_doc.notebookId == null) return const [];
    final openId = _doc.pageId;
    bool inScope(TreeNode n) =>
        n.kind == NodeKind.page &&
        (pageId == null || n.id == pageId) &&
        (sectionId == null || n.parentId == sectionId);

    // Closed pages. nodesRevision covers pages added/renamed/removed;
    // docRevision covers a page's stored content being replaced wholesale.
    final key = '${_doc.notebookId}#$sectionId#$pageId'
        '#${_doc.contentRevision}#${_doc.nodesRevision}#$openId'
        '#${_doc.gateRevision}';
    var stored = _deckCache[key];
    if (stored == null) {
      // A revision bumped: every entry keyed on the old one is dead weight.
      if (_deckCache.length >= _deckCacheMax) _deckCache.clear();
      final out = <Flashcard>[];
      // The prefilter is what makes opening the study tab on a big notebook
      // instant instead of a multi-second decode of every page: a page that
      // holds no tag, no card line, no card object and no card block cannot
      // contribute one, and most pages of a real notebook hold none. It used to
      // ask for tags alone, which silently dropped every closed page whose
      // cards were written any other way.
      final tagged = _doc.pageIdsWithCards();
      for (final n in _doc.nodes.where(inScope)) {
        if (n.id == openId) continue; // the live half, below
        if (!tagged.contains(n.id)) continue;
        if (_doc.isPageLocked(n.id)) continue;
        final page = _doc.readPageShared(n.id).blocks;
        for (final b in page) {
          out.addAll(cardsFromBlock(b, n.id, n.title, page: page));
        }
      }
      // Only the unscoped build sees the whole notebook, so only it may
      // answer "does this block belong to us?". The id set comes from a raw
      // scan rather than from the decode loop above — which no longer visits
      // untagged pages — and a scan can only OVER-collect (a lookalike string
      // in someone's notes), which errs in the safe direction: an extra id
      // keeps a dead card's schedule a little longer, a missing one deletes a
      // living card's history.
      if (sectionId == null && pageId == null) {
        // Only the pages the loop above could have read cards from: live and
        // unlocked. A locked or binned page's cards are not in the deck, so
        // its block ids must not count as "ours", or grading anywhere prunes
        // its review history (#68).
        final readable = {
          for (final n in _doc.nodes)
            if (n.kind == NodeKind.page && !_doc.isPageLocked(n.id)) n.id
        };
        _notebookBlockIds = _doc.allBlockIds(onPages: readable)
          ..addAll(_doc.blocks.map((b) => b.id));
      }
      _deckCache[key] = stored = out;
    }

    final open =
        _doc.nodes.where((n) => n.id == openId && inScope(n)).firstOrNull;
    if (open == null) return stored;
    // _contentRevision covers edits; docRevision covers the block list being
    // replaced under us — an undo, a version restore, a sync pull.
    final liveKey =
        '${open.id}#${open.title}#$_contentRevision#${_doc.contentRevision}';
    var live = _liveDeckCache?.key == liveKey ? _liveDeckCache!.cards : null;
    if (live == null) {
      final out = <Flashcard>[];
      for (final b in _doc.blocks) {
        out.addAll(cardsFromBlock(b, open.id, open.title,
            page: _doc.blocks));
      }
      _liveDeckCache = (key: liveKey, cards: live = out);
    }
    if (live.isEmpty) return stored;
    if (stored.isEmpty) return live;
    return [...stored, ...live];
  }

  /// Scheduling state for a card. **Read-only**: a card that has never been
  /// graded must not be written just because something asked about it, or the
  /// settings blob grows with every card the student merely looked at.
  CardState cardState(String cardId) => _cardStates[cardId] ?? CardState();

  /// Cards for one sitting.
  ///
  /// [StudyMode.due] is the real schedule: what spaced repetition says you
  /// should see, most-overdue first, capped so a session ends — a deck of 400
  /// with no cap is a wall a student bounces off.
  ///
  /// [StudyMode.cram] ignores the schedule entirely and shuffles. It exists
  /// because "I want to go over this again" is the single most common thing a
  /// student wants the night before an exam, and a review app that answers it
  /// with "nothing due" is useless to them.
  List<Flashcard> sessionCards({
    String? sectionId,
    String? pageId,
    StudyMode mode = StudyMode.due,
    int max = 40,
  }) {
    final all = deck(sectionId: sectionId, pageId: pageId);
    if (mode == StudyMode.cram) {
      final shuffled = [...all]..shuffle();
      return shuffled.length <= max ? shuffled : shuffled.sublist(0, max);
    }
    final now = nowMs();
    final due = [
      for (final c in all)
        if (cardState(c.id).isDue(now)) c
    ]..sort((a, b) => cardState(a.id).dueAt.compareTo(cardState(b.id).dueAt));
    return due.length <= max ? due : due.sublist(0, max);
  }

  /// Record a grade.
  ///
  /// [schedule] false is cram mode: going over a card early must not push its
  /// real due date out, or a night of cramming silently wipes weeks of
  /// spacing. Getting one WRONG still counts — that is information about the
  /// card regardless of why you were looking at it.
  void gradeCard(String cardId, Grade g, {bool schedule = true}) {
    // Counted BEFORE the cram-mode early return, and that placement is the
    // decision: an hour of practice the night before an exam is the most
    // studying a student will do all term, and a streak that ignored it would
    // punish them for the one session that mattered most. What is recorded
    // here is "you sat down and worked", which is true in both modes; the
    // schedule is what practice leaves alone.
    _recordReview();
    if (!schedule && g != Grade.again) {
      studyRevision++;
      notifyListeners();
      return;
    }
    final s = _cardStates.putIfAbsent(cardId, CardState.new);
    applyGrade(s, g, nowMs());
    _persistCardStates();
    studyRevision++;
    notifyListeners();
  }

  /// Carry review schedules across when a block's lines move — [moved] is
  /// `NoteTag.lineMoves` of the edit, every line that came through it.
  ///
  /// A card's identity is `blockId:line` — chosen because it survives edits to
  /// other lines with no extra bookkeeping — so a line moving *renames its
  /// card*. Without this the schedule is orphaned under the old name and the
  /// next prune deletes it: press Enter above a card and weeks of spacing are
  /// gone, from a keystroke that changed nothing about the card.
  ///
  /// **Every line, not only tagged ones** (v1.0.2 bug 16). This was fed the
  /// TAGS' moves, and a card written in the prose (`?[…](…)`) has no tag: one
  /// line typed above two of them moved the first onto the second's id, so
  /// it took the second's schedule, the second started over, and the first's
  /// own history was left for the prune.
  ///
  /// Removed first, then re-added, so a run of lines shifting by one can't
  /// overwrite each other on the way past. **And every destination is
  /// cleared**, schedule or not: whatever was filed there belonged to a line
  /// that has itself moved (and is carried) or is gone. Overwriting only when
  /// the arriving card had a schedule meant a card never reviewed moved onto
  /// the deleted line's id and inherited its history.
  void remapCardStates(String blockId, Map<int, int> moved) {
    if (moved.isEmpty) return;
    final carried = <String, CardState>{};
    var changed = false;
    for (final e in moved.entries) {
      if (e.key == e.value) continue;
      final s = _cardStates.remove('$blockId:${e.key}');
      if (s != null) {
        carried['$blockId:${e.value}'] = s;
        changed = true;
      }
    }
    for (final e in moved.entries) {
      if (e.key == e.value) continue;
      if (_cardStates.remove('$blockId:${e.value}') != null) changed = true;
    }
    if (!changed) return;
    _cardStates.addAll(carried);
    _writeCardStates();
    studyRevision++;
  }

  /// A closed page was rewritten behind the deck's back (the upgrade of old
  /// cards does this), so what it remembers about closed pages is out of date.
  ///
  /// Deliberately not a bump of the page revision every block widget is keyed
  /// by: that would rebuild the editor somebody may be typing in.
  void forgetClosedPages() {
    _deckCache.clear();
    studyRevision++;
    notifyListeners();
  }

  /// **Carry review schedules onto the cards that replaced them.**
  ///
  /// Each move says: the card that used to be `oldId` is now `newId`. The
  /// schedule is COPIED, never moved, so there is no instant at which a card's
  /// history is held nowhere, and a schedule the new id already has is never
  /// overwritten (this device may have studied the new card already, or another
  /// run of the same upgrade may have got there first). Returns how many were
  /// carried.
  int copyCardStates(List<({String oldId, String newId})> moves) {
    var n = 0;
    for (final m in moves) {
      final was = _cardStates[m.oldId];
      if (was == null || _cardStates.containsKey(m.newId)) continue;
      _cardStates[m.newId] = was.copy();
      n++;
    }
    if (n == 0) return 0;
    _writeCardStates();
    studyRevision++;
    return n;
  }

  /// Forget every schedule in a scope. Returns how many were cleared.
  int resetDeck({String? sectionId, String? pageId}) {
    var n = 0;
    for (final c in deck(sectionId: sectionId, pageId: pageId)) {
      if (_cardStates.remove(c.id) != null) n++;
    }
    if (n == 0) return 0;
    _persistCardStates();
    studyRevision++;
    notifyListeners();
    return n;
  }

  void _writeCardStates() => _write('cardStates',
      {for (final e in _cardStates.entries) e.key: e.value.toJson()});

  void _persistCardStates() {
    // Prune as we write: a card id is `blockId:line`, so untagging a line
    // strands its schedule forever otherwise, and this blob is loaded on every
    // start.
    //
    // **Scoped to this notebook, and that is not a detail.** The blob is
    // workspace-wide but a deck is per notebook, so pruning "everything not in
    // this deck" deleted every OTHER notebook's review history the first time
    // you graded a card after switching — a term of spaced repetition gone,
    // silently, with no undo. An entry is only removed when we can see that
    // its block is one of ours and no longer produces that card.
    //
    // The deliberate leak: a card whose block was DELETED is not in
    // `_notebookBlockIds` either, so its state survives. Keeping a few dead
    // rows costs bytes; guessing wrong costs somebody their schedule.
    // **Not while cards are still being brought up to date.** A page that has
    // not been reached yet holds its cards in the old form, which the deck does
    // not read, so "not in the deck" would mean "not upgraded yet" and the
    // clean-up would delete the review history of every card the upgrade is
    // about to carry across. Writing the schedules is still done; only the
    // removal waits.
    if (_doc.cardUpgradePending) {
      _writeCardStates();
      return;
    }
    final alive = {for (final c in deck()) c.id};
    final mine = _notebookBlockIds;
    _cardStates.removeWhere((k, _) {
      if (alive.contains(k)) return false;
      final cut = k.lastIndexOf(':');
      return mine.contains(cut < 0 ? k : k.substring(0, cut));
    });
    _writeCardStates();
  }

  /// Counts for the Study badge: (reviews due now, total).
  ///
  /// **Reviews only**: a card never studied is "due" from the moment it is made
  /// (`dueAt == 0`), and counting those lit the badge with every card the
  /// person wrote. The badge is a reminder that a review they started has come
  /// round again (owner, 25 Nov), so new cards are left out here; the study
  /// panel still offers them.
  (int, int) deckCounts({String? sectionId}) {
    final s = deckStats(sectionId: sectionId);
    return (s.due - s.unseen, s.total);
  }

  /// Everything a study surface needs to say something useful.
  ///
  /// [nextDueAt] is what turns "Nothing due" — a dead end that reads like the
  /// feature is broken — into "All caught up, next card in 6h".
  ({int due, int total, int unseen, int? nextDueAt}) deckStats(
      {String? sectionId, String? pageId}) {
    final all = deck(sectionId: sectionId, pageId: pageId);
    final now = nowMs();
    var due = 0, unseen = 0;
    int? next;
    for (final c in all) {
      final s = cardState(c.id);
      if (s.dueAt == 0) unseen++;
      if (s.isDue(now)) {
        due++;
      } else if (next == null || s.dueAt < next) {
        next = s.dueAt;
      }
    }
    return (due: due, total: all.length, unseen: unseen, nextDueAt: next);
  }

  // ── Stats and the exam countdown (P1) ─────────────────────────────────

  /// Add one to today's tally.
  void _recordReview([DateTime? now]) {
    final today = now ?? DateTime.now();
    _studyDays.update(dayKey(today), (n) => n + 1, ifAbsent: () => 1);
    // Pruned on write rather than on read: the map is loaded once per launch
    // and read on every panel build, so paying for the scan at the point it
    // changes keeps it off the surface that repaints.
    final kept = pruneStudyDays(_studyDays, today);
    if (kept.length != _studyDays.length) {
      _studyDays
        ..clear()
        ..addAll(kept);
    }
    _write('studyDays', _studyDays);
  }

  /// Cards graded today, in every notebook.
  int reviewsToday([DateTime? now]) =>
      _studyDays[dayKey(now ?? DateTime.now())] ?? 0;

  /// Consecutive days studied, ending today or yesterday (see [studyStreak]).
  int studyStreakDays([DateTime? now]) =>
      studyStreak(_studyDays, now ?? DateTime.now());

  /// Reviews on each of the last [days] days, oldest first.
  List<int> studyActivity({int days = 14, DateTime? now}) =>
      activityBars(_studyDays, now ?? DateTime.now(), n: days);

  /// True once there is any history at all — the surface stays hidden until
  /// there is something to show, so a first-time user isn't greeted by a row
  /// of zeroes telling them they have done nothing.
  bool get hasStudyHistory => _studyDays.isNotEmpty;

  String _examKey(String sectionId) => '${_doc.notebookId}:$sectionId';

  /// The exam day set for a section, if any.
  DateTime? examDate(String? sectionId) {
    if (sectionId == null || _doc.notebookId == null) return null;
    final s = _examDates[_examKey(sectionId)];
    return s == null ? null : parseDayKey(s);
  }

  /// The time of day set for a section's exam, if any, as minutes past
  /// midnight. Null means the exam is a day with no stated hour.
  int? examMinuteOfDay(String? sectionId) {
    if (sectionId == null || _doc.notebookId == null) return null;
    final s = _examTimes[_examKey(sectionId)];
    return s == null ? null : _parseClock(s);
  }

  /// The exam as a moment, when a time is set — otherwise the same as
  /// [examDate] (local midnight).
  ///
  /// Callers that are *displaying* the exam want this. Callers doing day
  /// arithmetic — the countdown, the revision plan, the agenda bucket — want
  /// [examDate], and the two are deliberately different methods so that choice
  /// is made rather than inherited.
  DateTime? examAt(String? sectionId) {
    final day = examDate(sectionId);
    if (day == null) return null;
    final mins = examMinuteOfDay(sectionId);
    if (mins == null) return day;
    return DateTime(day.year, day.month, day.day, mins ~/ 60, mins % 60);
  }

  /// Set or (with null) clear a section's exam day.
  ///
  /// **Clearing the date clears the time too.** A time with no date is not a
  /// state the model has a meaning for, and leaving one behind would make
  /// "clear it and set it again" silently restore an hour the user had not
  /// re-chosen.
  void setExamDate(String sectionId, DateTime? date) {
    if (_doc.notebookId == null) return;
    final key = _examKey(sectionId);
    if (date == null) {
      final hadTime = _examTimes.remove(key) != null;
      if (_examDates.remove(key) == null && !hadTime) return;
      if (hadTime) _write('examTimes', _examTimes);
    } else {
      final v = dayKey(date);
      if (_examDates[key] == v) return;
      _examDates[key] = v;
    }
    _write('examDates', _examDates);
    studyRevision++;
    notifyListeners();
  }

  /// Set or (with null) clear the clock time on a section's exam.
  ///
  /// A no-op when that section has no exam date: the time is an attribute of
  /// the date, not a thing in its own right.
  void setExamTime(String sectionId, int? minuteOfDay) {
    if (_doc.notebookId == null) return;
    final key = _examKey(sectionId);
    if (!_examDates.containsKey(key)) return;
    if (minuteOfDay == null) {
      if (_examTimes.remove(key) == null) return;
    } else {
      final m = minuteOfDay.clamp(0, 24 * 60 - 1);
      final v = '${(m ~/ 60).toString().padLeft(2, '0')}:'
          '${(m % 60).toString().padLeft(2, '0')}';
      if (_examTimes[key] == v) return;
      _examTimes[key] = v;
    }
    _write('examTimes', _examTimes);
    studyRevision++;
    notifyListeners();
  }

  /// The countdown for a deck, or null when that section has no exam set.
  ///
  /// Scoped to one section on purpose. A per-day target computed across a
  /// whole notebook would be counting three subjects' cards towards one
  /// subject's exam — see [nextExam] for what the whole-notebook view says
  /// instead, which is context rather than a plan.
  ExamPlan? examPlanFor({String? sectionId, String? pageId, DateTime? now}) {
    final id = sectionId ?? _doc.activeSectionId;
    final exam = examDate(id);
    if (exam == null) return null;
    final s = deckStats(sectionId: sectionId, pageId: pageId);
    return examPlan(
      exam: exam,
      today: now ?? DateTime.now(),
      unseen: s.unseen,
      total: s.total,
    );
  }

  /// The soonest exam still ahead in this notebook, with the section it
  /// belongs to. What the whole-notebook scope shows: still a reason to open
  /// the panel, without pretending a mixed deck has one revision plan.
  ///
  /// **Two passes, and the second one runs once.** Finding the soonest date is
  /// free — it reads a map of strings. Counting a deck is not: it walks every
  /// page of a section out of SQLite, and the deck cache holds six entries
  /// before clearing itself. Costing a deck per exam-dated section would
  /// therefore evict the cache on a panel that rebuilds with every keystroke,
  /// which is precisely the regression the cache was added to stop.
  ({TreeNode section, ExamPlan plan})? nextExam([DateTime? now]) {
    if (_doc.notebookId == null) return null;
    final today = now ?? DateTime.now();
    TreeNode? soonest;
    DateTime? soonestDate;
    var bestLeft = 0;
    for (final n in _doc.nodes) {
      if (n.kind != NodeKind.section) continue;
      final d = examDate(n.id);
      if (d == null) continue;
      final left = daysBetween(today, d);
      if (left < 0) continue;
      if (soonest != null && left >= bestLeft) continue;
      soonest = n;
      soonestDate = d;
      bestLeft = left;
    }
    if (soonest == null) return null;
    final s = deckStats(sectionId: soonest.id);
    return (
      section: soonest,
      plan: ExamPlan(
          date: soonestDate!, daysLeft: bestLeft, unseen: s.unseen, total: s.total),
    );
  }
}
