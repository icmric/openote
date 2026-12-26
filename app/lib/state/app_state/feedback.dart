// Where a lead's feedback is kept on this device (feedback design, 25 Dec 2026).
//
// Feedback is never written into a member's own pages. It goes in the member's Feedback notebook, one page for each
// handed-in page, one box for each record. The boxes are of a kind older builds do not know, so they keep them and
// never draw them. Sync, history and the recycle bin are the notebook's own: nothing here is a second store.
part of '../app_state.dart';

/// The box type name feedback records are stored under.
const feedbackBlockType = 'feedback';

/// The section feedback pages sit in, inside a Feedback notebook.
const _feedbackSection = 'Feedback';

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
