// Where a lead's feedback is kept on this device (feedback design, 25 Dec 2026).
//
// Feedback is never written into a member's own pages. It goes in the member's Feedback notebook, one page for each
// handed-in page, one box for each record. The boxes are of a kind older builds do not know, so they keep them and
// never draw them. Sync, history and the recycle bin are the notebook's own: nothing here is a second store.
part of '../app_state.dart';

/// The box type name feedback records are stored under.
const feedbackBlockType = 'feedback';

/// The section feedback pages sit in, inside a Feedback notebook.
const _feedbackSection = 'Feedback'; // stays-english: a stored name, never shown

/// What is on file for one handed-in page.
class FeedbackOf {
  const FeedbackOf(this.notes, this.results);
  final List<FeedbackNote> notes;

  /// Newest hand-in last.
  final List<FeedbackResult> results;

  FeedbackResult? get latest => results.isEmpty ? null : results.last;
}

extension AppFeedback on AppState {
  String _feedbackPageTitle(String page) => 'for $page';

  String? _feedbackPageId(String nb, String page, {bool create = false}) {
    final nodes = _repo.loadNodes(nb);
    final title = _feedbackPageTitle(page);
    final found = nodes
        .where((n) => n.kind == NodeKind.page && n.title == title)
        .firstOrNull;
    if (found != null) return found.id;
    if (!create || notebookIsReadOnly(nb)) return null;
    var section = nodes
        .where((n) => n.kind == NodeKind.section && n.title == _feedbackSection)
        .firstOrNull;
    section ??= _putNode(
        nb,
        TreeNode(
            kind: NodeKind.section,
            title: _feedbackSection,
            color: 'brass',
            position: _nextPosition()));
    return _putNode(
            nb,
            TreeNode(
                kind: NodeKind.page,
                title: title,
                parentId: section.id,
                level: 0,
                position: _nextPosition()))
        .id;
  }

  Block _feedbackBlock(String id, Map<String, dynamic> record) =>
      Block.fromJson({
        'id': id,
        'type': feedbackBlockType,
        'x': 0,
        'y': 0,
        'content': record,
      });

  /// Everything on file for [page] in the Feedback notebook [nb]. Records this build cannot read are skipped here
  /// and kept in the notebook as they are.
  FeedbackOf feedbackOf(String nb, String page) {
    final String? id;
    try {
      id = _feedbackPageId(nb, page);
    } catch (_) {
      // A notebook still being brought onto this device has nothing to read yet.
      return const FeedbackOf([], []);
    }
    if (id == null) return const FeedbackOf([], []);
    final notes = <FeedbackNote>[];
    final results = <FeedbackResult>[];
    for (final b in _repo.readPage(nb, id).blocks) {
      if (b.rawType != feedbackBlockType) continue;
      if (b.id.startsWith('result:')) {
        if (FeedbackResult.fromJson(b.content) case final r?) results.add(r);
      } else if (FeedbackNote.fromJson(b.content) case final n?) {
        notes.add(n);
      }
    }
    results.sort((a, b) => a.handIn.compareTo(b.handIn));
    notes.sort((a, b) => a.at.compareTo(b.at));
    return FeedbackOf(notes, results);
  }

  /// Adds or replaces records on [page]'s feedback page. Returns false when the notebook cannot be written, so a
  /// caller never says "saved" for feedback that was not.
  bool saveFeedback(String nb, String page,
      {List<FeedbackNote> notes = const [],
      List<FeedbackResult> results = const [],
      List<String> removeNotes = const []}) {
    final id = _feedbackPageId(nb, page, create: true);
    if (id == null) return false;
    final data = _repo.readPage(nb, id);
    final byId = {for (final b in data.blocks) b.id: b};
    for (final r in removeNotes) {
      byId.remove(r);
    }
    for (final n in notes) {
      byId[n.id] = _feedbackBlock(n.id, n.toJson());
    }
    for (final r in results) {
      final key = 'result:${r.page}:${r.handIn}';
      byId[key] = _feedbackBlock(key, r.toJson());
    }
    importBatch(nb, () => importPage(nb, id, byId.values.toList(), data.props));
    _changed();
    return true;
  }

  /// A lead gives a mark for one question: it replaces any earlier mark for that box.
  bool markQuestion(String nb, String page, int handIn, FeedbackMark mark,
      {Map<String, dynamic> extra = const {}}) {
    final cur = feedbackOf(nb, page).results.where((r) => r.handIn == handIn).firstOrNull;
    final next = FeedbackResult(
      page: page,
      handIn: handIn,
      marks: [
        for (final m in cur?.marks ?? const <FeedbackMark>[])
          if (m.block != mark.block) m,
        mark,
      ],
      decision: cur?.decision,
      decisionWord: cur?.decisionWord,
      // A new mark is not sent yet, even when the earlier ones were.
      sent: false,
      fields: {...?cur?.fields, ...extra},
    );
    return saveFeedback(nb, page, results: [next]);
  }
}

/// What a lead is marking: whose page, which hand-in, and where the work waits and goes.
class MarkingTarget {
  const MarkingTarget({
    required this.nb,
    required this.page,
    required this.handIn,
    required this.drafts,
    required this.feedback,
    this.tell,
    this.account,
    this.who = '',
    this.place,
    this.next,
  });

  /// The member's notebook and the page in it.
  final String nb;
  final String page;
  final int handIn;

  /// This device's copy of the team's leads-only Drafts notebook, where marks wait, and of the member's Feedback
  /// notebook, where they are sent.
  final String drafts;
  final String feedback;

  /// How to tell the member their marks are back: the server call that hands the copy back. Null when there is
  /// nobody to tell (a test).
  final Future<void> Function()? tell;

  /// The server this team is on, and the member's name, kept with a draft so Send all can send it from any page.
  final ServerAccount? account;
  final String who;

  /// Where this member is in the hand-in list (1-based) and how many there are, and a way to open the next.
  final ({int at, int of})? place;
  final Future<void> Function()? next;
}

/// What each app is marking. Per app, never shared: two apps in one process (a test, or later two windows) must
/// never see each other's marking.
final _markingOf = Expando<MarkingTarget>('marking');
final _selectionOf = Expando<String>('selection');

/// Feedback notebooks (by local id) with something not yet on the server, and what to do once it is there. Kept per
/// app, tried again every fifteen seconds until delivered.
final _outboxOf = Expando<Map<String, Future<void> Function()?>>('feedback outbox'); // stays-english: a debug name
final _outboxTimerOf = Expando<Timer>('feedback outbox timer'); // stays-english: a debug name

extension AppMarking on AppState {
  /// What to do once [feedback] has been delivered: tell the member, if this is the page being marked.
  Future<void> Function()? _marking2tell(String feedback) {
    final t = _markingOf[this];
    return t != null && t.feedback == feedback ? t.tell : null;
  }

  /// Whether [nb] is a member's Feedback notebook or a team's Drafts notebook. They are kept out of the sidebar and
  /// every list of notebooks: nobody writes in them by hand.
  bool isFeedbackNotebook(String nb) {
    final p = _repo.getSetting('${AppState._purposeKey}$nb');
    return p == 'feedback' || p == 'drafts';
  }

  /// The page being marked, or null.
  MarkingTarget? get markingTarget => _markingOf[this];

  String? _localOfServerNotebook(String serverId) {
    for (final n in _repo.notebooks) {
      if (serverNotebookId(n.id) == serverId) return n.id;
    }
    return null;
  }

  /// Starts marking [page] of [nb] for member [person] of team [spaceId]: makes sure their Feedback notebook and
  /// the team's Drafts notebook exist and are on this device, then opens the panel. False when it cannot be done,
  /// so a lead is never shown a panel that would lose their marks.
  Future<bool> openMarking(ServerAccount account, String spaceId, String person,
      String nb, String page, int handIn,
      {String? handout,
      String who = '',
      ({int at, int of})? place,
      Future<void> Function()? next}) async {
    if (!Features.classes) return false;
    try {
      final r = await account.manage('POST', '/api/v1/spaces/$spaceId/feedback/$person');
      final feedback = r['feedback'], drafts = r['drafts'];
      if (feedback is! String || drafts is! String) return false;
      if (!await addServerNotebook(account, feedback)) return false;
      if (!await addServerNotebook(account, drafts)) return false;
      final f = _localOfServerNotebook(feedback), d = _localOfServerNotebook(drafts);
      if (f == null || d == null) return false;
      _repo.setSetting('${AppState._purposeKey}$f', 'feedback');
      _repo.setSetting('${AppState._purposeKey}$d', 'drafts');
      _markingOf[this] = MarkingTarget(
          nb: nb,
          page: page,
          handIn: handIn,
          drafts: d,
          feedback: f,
          account: account,
          who: who,
          place: place,
          next: next,
          tell: handout == null
              ? null
              : () async {
                  // The server moves the copy to "returned", which the member's device announces. A copy that
                  // is not handed in cannot be returned, and that is fine: they still read it in their notebook.
                  try {
                    await account.manage('PUT', '/api/v1/handouts/$handout/people/$person');
                  } on ServerProblem {
                    // Quiet: the marks are sent either way.
                  }
                });
      showPanel(SidePanelKind.marking);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Opens the member's Feedback panel for the page they are on.
  void showFeedbackPanel() {
    if (Features.classes) showPanel(SidePanelKind.feedback);
  }

  void closeMarking() {
    _markingOf[this] = null;
    if (openPanel == SidePanelKind.marking) togglePanel(SidePanelKind.marking);
  }

  /// The boxes of the page being marked that carry a worth: the questions.
  List<Block> markingQuestions() {
    final t = _markingOf[this];
    if (t == null) return const [];
    try {
      return [
        for (final b in _repo.readPage(t.nb, t.page).blocks)
          if ((b.worth ?? 0) > 0) b
      ];
    } catch (_) {
      return const [];
    }
  }

  /// The marks as they stand in the drafts: not seen by the member until sent.
  FeedbackResult? markingDraft() {
    final t = _markingOf[this];
    if (t == null) return null;
    return feedbackOf(t.drafts, t.page)
        .results
        .where((r) => r.handIn == t.handIn)
        .firstOrNull;
  }

  /// A lead gives [got] marks for question [block]. Kept in the drafts.
  bool markingGive(String block, double got, double of) {
    final t = _markingOf[this];
    if (t == null) return false;
    // `to` is where Send puts it: the member's Feedback notebook, by its id on the server, so Send all can find it
    // again from any page.
    final to = serverNotebookId(t.feedback);
    return markQuestion(t.drafts, t.page, t.handIn, FeedbackMark(block, got, of),
        extra: {if (to != null) 'to': to, if (t.who.isNotEmpty) 'who': t.who});
  }

  /// Whether what is in the drafts has been sent: false again as soon as another mark is given.
  bool markingSent() => markingDraft()?.sent ?? false;

  /// **Send**: what is in the drafts goes to the member's Feedback notebook, where they can read it. True when it
  /// was written; marks are never dropped from the drafts, so a failed send can be tried again.
  bool markingSend() {
    final t = _markingOf[this];
    if (t == null) return false;
    // Notes alone, with no marks or decision, are sent too.
    final d = markingDraft() ??
        FeedbackResult(
            page: t.page,
            handIn: t.handIn,
            fields: {if (serverNotebookId(t.feedback) case final to?) 'to': to});
    return _sendDraft(t.drafts, t.feedback, d);
  }

  /// Whether what a lead sent to [feedback] is still waiting to go to the server: the lead's panel says so.
  bool markingWaiting(String feedback) => _outboxOf[this]?.containsKey(feedback) ?? false;

  /// **Brings one hidden notebook up to date with the server, both ways**, even though it is not the open notebook
  /// (only the open notebook keeps a connection): connect, read what is there, send what is here, disconnect. True
  /// when nothing of ours is left unsent. Never throws; offline is just "not yet".
  Future<bool> syncFeedbackNotebook(String nb) async {
    final bridge = _serverBridgeFor(nb);
    if (bridge == null) return false;
    try {
      bridge.start();
      await bridge.caughtUp(timeout: const Duration(seconds: 15));
      await _syncPullComplete(nb);
      await bridge.push();
      if (notebookId != nb) await bridge.stop();
      return notebookId == nb ? true : !bridge.unsentAtStop;
    } catch (_) {
      return false;
    }
  }

  /// Sends the notebooks in [nbs], then runs [after] (telling the member). Whatever is not delivered is kept and
  /// tried again until it is, so a connection lost halfway loses nothing and sends nothing twice: the log is
  /// append-only and the server keeps what it has already been given.
  void _deliver(List<String> all, Future<void> Function()? after) {
    // Only server notebooks have anywhere to go.
    final nbs = [for (final n in all) if (isServerNotebook(n)) n];
    if (nbs.isEmpty) return;
    final box = _outboxOf[this] ??= {};
    box[nbs.first] = nbs.first == all.first ? after : null;
    for (final n in nbs.skip(1)) {
      box.putIfAbsent(n, () => null);
    }
    _changed();
    Future<void> attempt() async {
      for (final n in List.of(box.keys)) {
        if (await syncFeedbackNotebook(n)) {
          final done = box.remove(n);
          // The member is told only once their notebook has what was sent.
          if (done != null) {
            try {
              await done();
            } catch (_) {}
          }
        }
      }
      if (box.isEmpty) {
        _outboxTimerOf[this]?.cancel();
        _outboxTimerOf[this] = null;
      }
      _changed();
    }

    unawaited(attempt());
    _outboxTimerOf[this] ??= Timer.periodic(const Duration(seconds: 15), (_) {
      if (_disposed) {
        _outboxTimerOf[this]?.cancel();
        return;
      }
      unawaited(attempt());
    });
  }

  /// A member's device: bring each Feedback notebook up to date, so what a lead sent arrives without anyone opening
  /// the notebook (nobody does: it is not in the sidebar).
  Future<void> pullFeedbackNotebooks() async {
    if (!Features.classes) return;
    for (final n in List.of(_repo.notebooks)) {
      if (_repo.getSetting('${AppState._purposeKey}${n.id}') == 'feedback' &&
          !markingWaiting(n.id)) {
        await syncFeedbackNotebook(n.id);
      }
    }
  }

  bool _sendDraft(String drafts, String feedback, FeedbackResult d) {
    final sent = FeedbackResult(
        page: d.page,
        handIn: d.handIn,
        marks: d.marks,
        decision: d.decision,
        decisionWord: d.decisionWord,
        sent: true,
        fields: d.fields);
    final notes = feedbackOf(drafts, d.page).notes;
    if (!saveFeedback(feedback, d.page, results: [sent], notes: notes)) {
      return false;
    }
    // The draft keeps its marks, now said to be sent.
    final ok = saveFeedback(drafts, d.page, results: [sent]);
    _deliver([feedback, drafts], _marking2tell(feedback));
    return ok;
  }

  /// **Send all**: every draft in the team's Drafts notebook that has not been sent goes to its member. A member's
  /// notebook that is not on this device yet is fetched first. Whatever cannot be sent stays a draft, and is
  /// returned by name so the lead is told who is waiting, never left to think everything went.
  Future<({int sent, List<String> waiting})> markingSendAll() async {
    final t = _markingOf[this];
    if (t == null) return (sent: 0, waiting: const <String>[]);
    var sent = 0;
    final waiting = <String>[];
    for (final n in _repo.loadNodes(t.drafts)) {
      if (n.kind != NodeKind.page || !n.title.startsWith('for ')) continue;
      final page = n.title.substring(4);
      for (final d in feedbackOf(t.drafts, page).results) {
        if (d.sent || d.marks.isEmpty) continue;
        final to = d.fields['to'];
        var local = to is String ? _localOfServerNotebook(to) : null;
        if (local == null && to is String && t.account != null) {
          try {
            if (await addServerNotebook(t.account!, to)) {
              local = _localOfServerNotebook(to);
              if (local != null) _repo.setSetting('${AppState._purposeKey}$local', 'feedback');
            }
          } catch (_) {}
        }
        if (local != null && _sendDraft(t.drafts, local, d)) {
          sent++;
        } else {
          final who = d.fields['who'];
          waiting.add(who is String && who.isNotEmpty ? who : d.page);
        }
      }
    }
    return (sent: sent, waiting: waiting);
  }

  // ── What is on a page, for the person reading it ─────────────────────────

  /// Where the feedback for [page] is read from: the lead's drafts while they are marking it, else the member's own
  /// Feedback notebook, found by what is on file for the page. Null when there is none.
  ({String nb, bool lead})? feedbackSourceFor(String page) {
    if (!Features.classes) return null;
    final t = _markingOf[this];
    if (t != null && t.page == page) return (nb: t.drafts, lead: true);
    try {
      for (final n in _repo.notebooks) {
        if (_repo.getSetting('${AppState._purposeKey}${n.id}') != 'feedback') continue;
        final f = feedbackOf(n.id, page);
        if (f.notes.isNotEmpty || f.results.isNotEmpty) return (nb: n.id, lead: false);
      }
    } catch (_) {
      // Not knowing is shown as no feedback, never a guess.
    }
    return null;
  }

  /// A member only sees what was sent. A lead sees their drafts.
  FeedbackOf feedbackShown(String page) {
    final src = feedbackSourceFor(page);
    if (src == null) return const FeedbackOf([], []);
    return feedbackOf(src.nb, page);
  }

  /// A lead adds a note to the page being marked, on the selected box when one is, else on the page. With [words]
  /// and [instead] it is a suggestion: the member can press Use this. Kept in the drafts until Send.
  bool feedbackAddNote(String text, {String words = '', String instead = ''}) {
    final t = _markingOf[this];
    if (t == null || (text.trim().isEmpty && instead.isEmpty)) return false;
    // Words selected on the page are the words, unless others were typed.
    if (words.isEmpty) words = pageSelection;
    var box = selectedBlockId;
    if (words.isNotEmpty) {
      try {
        box = _repo
                .readPage(t.nb, t.page)
                .blocks
                .where((b) => '${b.content['text'] ?? ''}'.contains(words))
                .firstOrNull
                ?.id ??
            box;
      } catch (_) {}
    }
    final suggest = words.isNotEmpty && instead.isNotEmpty && box != null;
    final to = serverNotebookId(t.feedback);
    final note = FeedbackNote(
      id: newId(),
      kind: suggest ? 'suggest' : 'note',
      page: t.page,
      anchor: box == null
          ? const FeedbackAnchor('page')
          : words.isNotEmpty
              ? FeedbackAnchor('text', block: box, quote: words)
              : FeedbackAnchor('block', block: box),
      by: t.account?.name ?? '',
      at: nowMs(),
      text: text.trim(),
      replace: suggest ? instead : null,
      fields: {if (to != null) 'to': to},
    );
    final ok = saveFeedback(t.drafts, t.page, notes: [note]);
    // A new note means what was sent is out of date.
    final cur = markingDraft();
    if (ok && cur != null && cur.sent) {
      saveFeedback(t.drafts, t.page, results: [
        FeedbackResult(
            page: cur.page, handIn: cur.handIn, marks: cur.marks, decision: cur.decision,
            decisionWord: cur.decisionWord, sent: false, fields: cur.fields)
      ]);
    }
    return ok;
  }

  bool feedbackRemoveNote(String id) {
    final t = _markingOf[this];
    return t != null && saveFeedback(t.drafts, t.page, removeNotes: [id]);
  }

  /// A lead's decision on the page being marked (business: Approved, Changes needed, Rejected, or back to Pending).
  bool markingDecide(FeedbackDecision d) {
    final t = _markingOf[this];
    if (t == null) return false;
    final cur = markingDraft();
    final to = serverNotebookId(t.feedback);
    final next = FeedbackResult(
      page: t.page,
      handIn: t.handIn,
      marks: cur?.marks ?? const [],
      decision: d,
      sent: false,
      fields: {...?cur?.fields, if (to != null) 'to': to, if (t.who.isNotEmpty) 'who': t.who},
    );
    return saveFeedback(t.drafts, t.page, results: [next]);
  }

  /// Whether a suggestion has been taken: the box now says what was suggested. Read from the page, so the lead sees
  /// Used or Open after a resubmit without the member having to write anywhere the lead can read.
  bool suggestionUsed(String nb, FeedbackNote n) {
    final id = n.anchor.block, r = n.replace;
    if (id == null || r == null) return false;
    try {
      final b = _repo.readPage(nb, n.page).blocks.where((b) => b.id == id).firstOrNull;
      return b != null && '${b.content['text'] ?? ''}'.contains(r);
    } catch (_) {
      return false;
    }
  }

  /// **Use this**: the suggestion is made on the member's own page, as their own edit. It can be undone like one.
  bool feedbackUse(FeedbackNote n) {
    final q = n.anchor.quote, r = n.replace, id = n.anchor.block;
    if (q == null || r == null || id == null) return false;
    final b = blocks.where((b) => b.id == id).firstOrNull;
    final text = b?.content['text'];
    if (b == null || text is! String || !text.contains(q) || notebookIsReadOnly(notebookId ?? '')) {
      return false;
    }
    pushUndo();
    b.content['text'] = text.replaceFirst(q, r);
    updateBlock(b);
    return true;
  }

  /// A note the member has ticked off. Theirs alone: kept on their device, never sent, so the lead's record of what
  /// they said is never changed by the person reading it.
  bool feedbackDone(String noteId) => _repo.getSetting('feedbackDone:$noteId') == true;

  void feedbackSetDone(String noteId, bool done) {
    _repo.setSetting('feedbackDone:$noteId', done ? true : null);
    _changed();
  }

  /// The questions of a page with what each got, in page order: what the member reads as "Question 1: 3 of 4".
  List<({int number, Block block, FeedbackMark? mark})> questionMarks(String nb, String page, FeedbackResult? r) {
    try {
      final byBlock = {for (final m in r?.marks ?? const <FeedbackMark>[]) m.block: m};
      final qs = [for (final b in _repo.readPage(nb, page).blocks) if ((b.worth ?? 0) > 0) b];
      return [for (var i = 0; i < qs.length; i++) (number: i + 1, block: qs[i], mark: byBlock[qs[i].id])];
    } catch (_) {
      return const [];
    }
  }

  /// The words selected on the page being marked, for a note or suggestion on them.
  String get pageSelection => _selectionOf[this] ?? '';

  void setPageSelection(String? text) {
    final v = (text ?? '').trim();
    if (v == pageSelection || _markingOf[this] == null) return;
    _selectionOf[this] = v;
    _changed();
  }

  /// The stretches of box [blockId] that notes on this page are about, found in the words as they are on the page
  /// now. A note whose words are no longer there marks nothing and is never moved to somewhere else.
  List<TextRange> notedRangesFor(String? page, String blockId) {
    if (page == null) return const [];
    final notes = feedbackShown(page).notes;
    if (notes.isEmpty) return const [];
    final text = blocks.where((b) => b.id == blockId).firstOrNull?.content['text'];
    if (text is! String) return const [];
    final out = <TextRange>[];
    for (final n in notes) {
      final q = n.anchor.quote;
      if (n.anchor.block != blockId || q == null || q.isEmpty) continue;
      final at = text.indexOf(q);
      if (at >= 0) out.add(TextRange(start: at, end: at + q.length));
    }
    return out;
  }

  /// Whether a note is about the whole of box [blockId] and not words in it. Such a note tints the box's edge.
  bool notedWholeBox(String? page, String blockId) {
    if (page == null) return false;
    for (final n in feedbackShown(page).notes) {
      final q = n.anchor.quote;
      if (n.anchor.block == blockId && (q == null || q.isEmpty)) return true;
    }
    return false;
  }

  /// Scrolls to and selects the box a note is on.
  void feedbackShow(FeedbackNote n) {
    final id = n.anchor.block;
    if (id != null) jumpToBlock(id, smooth: true);
  }

  /// **Resubmit**: the member hands the page in again. Their copy is the page they are looking at.
  Future<bool> feedbackResubmit(String nb, String page) => handInPage(nb, page);
}

extension AppMarkingDebug on AppState {
  /// For tests: marks [t] as the page being marked, without a server.
  @visibleForTesting
  void debugResetMarking() => _markingOf[this] = null;

  @visibleForTesting
  void debugPurpose(String nb, String purpose) =>
      _repo.setSetting('${AppState._purposeKey}$nb', purpose);

  @visibleForTesting
  void debugMarking(MarkingTarget t) {
    _markingOf[this] = t;
    showPanel(SidePanelKind.marking);
  }
}
