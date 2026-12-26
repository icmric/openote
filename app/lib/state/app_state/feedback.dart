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
    final id = _feedbackPageId(nb, page);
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
  bool markQuestion(String nb, String page, int handIn, FeedbackMark mark) {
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
      sent: cur?.sent ?? false,
      fields: cur?.fields ?? const {},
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
  });

  /// The member's notebook and the page in it.
  final String nb;
  final String page;
  final int handIn;

  /// This device's copy of the team's leads-only Drafts notebook, where marks wait, and of the member's Feedback
  /// notebook, where they are sent.
  final String drafts;
  final String feedback;
}

MarkingTarget? _marking;

extension AppMarking on AppState {
  /// The page being marked, or null.
  MarkingTarget? get markingTarget => _marking;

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
      String nb, String page, int handIn) async {
    try {
      final r = await account.manage('POST', '/api/v1/spaces/$spaceId/feedback/$person');
      final feedback = r['feedback'], drafts = r['drafts'];
      if (feedback is! String || drafts is! String) return false;
      if (!await addServerNotebook(account, feedback)) return false;
      if (!await addServerNotebook(account, drafts)) return false;
      final f = _localOfServerNotebook(feedback), d = _localOfServerNotebook(drafts);
      if (f == null || d == null) return false;
      _marking = MarkingTarget(
          nb: nb, page: page, handIn: handIn, drafts: d, feedback: f);
      showPanel(SidePanelKind.marking);
      return true;
    } catch (_) {
      return false;
    }
  }

  void closeMarking() {
    _marking = null;
    if (openPanel == SidePanelKind.marking) togglePanel(SidePanelKind.marking);
  }

  /// The boxes of the page being marked that carry a worth: the questions.
  List<Block> markingQuestions() {
    final t = _marking;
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
    final t = _marking;
    if (t == null) return null;
    return feedbackOf(t.drafts, t.page)
        .results
        .where((r) => r.handIn == t.handIn)
        .firstOrNull;
  }

  /// Whether what was marked has been sent. The member's own copy is the record of that.
  bool markingSent() {
    final t = _marking;
    if (t == null) return false;
    return feedbackOf(t.feedback, t.page)
        .results
        .any((r) => r.handIn == t.handIn && r.sent);
  }

  /// A lead gives [got] marks for question [block]. Kept in the drafts.
  bool markingGive(String block, double got, double of) {
    final t = _marking;
    if (t == null) return false;
    return markQuestion(t.drafts, t.page, t.handIn, FeedbackMark(block, got, of));
  }

  /// **Send**: what is in the drafts goes to the member's Feedback notebook, where they can read it. True when it
  /// was written; marks are never dropped from the drafts, so a failed send can be tried again.
  bool markingSend() {
    final t = _marking;
    final d = markingDraft();
    if (t == null || d == null) return false;
    final sent = FeedbackResult(
        page: d.page,
        handIn: d.handIn,
        marks: d.marks,
        decision: d.decision,
        decisionWord: d.decisionWord,
        sent: true,
        fields: d.fields);
    final notes = feedbackOf(t.drafts, t.page).notes;
    return saveFeedback(t.feedback, t.page, results: [sent], notes: notes);
  }
}

extension AppMarkingDebug on AppState {
  /// For tests: marks [t] as the page being marked, without a server.
  @visibleForTesting
  void debugMarking(MarkingTarget t) {
    _marking = t;
    showPanel(SidePanelKind.marking);
  }
}
