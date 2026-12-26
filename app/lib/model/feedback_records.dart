/// The records a lead's feedback is kept as (feedback design, 25 Dec 2026): notes, marks and the result of a hand-in.
/// They live in a member's Feedback notebook, never in the member's own pages.
///
/// **These shapes are stored, so they are versioned and forgiving.** Every record carries `v`. A reader keeps the
/// fields it does not know and writes them back, and an anchor or decision from a later build is read as "other"
/// rather than refused, so adding a kind later never means rewriting what is already stored.
library;

/// Where a note sits on a page. The page it belongs to is on the note itself.
class FeedbackAnchor {
  const FeedbackAnchor(
    this.type, {
    this.block,
    this.from,
    this.to,
    this.quote,
    this.strokes,
    this.fields = const {},
  });

  /// 'page' (the whole page), 'block' (one box), 'text' (words in a text box), 'ink' (strokes of an ink box),
  /// or the name a later build gave a kind of its own.
  final String type;
  final String? block;

  /// For 'text': the stretch of the text as it was handed in.
  final int? from;
  final int? to;

  /// The words the note was on, kept so the note is never lost when the words are rewritten.
  final String? quote;

  /// For 'ink': the strokes it points at.
  final List<String>? strokes;

  /// Fields this build does not know, kept as they are.
  final Map<String, dynamic> fields;

  static const _known = {'type', 'block', 'from', 'to', 'quote', 'strokes'};

  Map<String, dynamic> toJson() => {
    ...fields,
    'type': type,
    if (block != null) 'block': block,
    if (from != null) 'from': from,
    if (to != null) 'to': to,
    if (quote != null) 'quote': quote,
    if (strokes != null) 'strokes': strokes,
  };

  factory FeedbackAnchor.fromJson(Object? j) {
    if (j is! Map) return const FeedbackAnchor('page');
    return FeedbackAnchor(
      j['type'] is String ? j['type'] as String : 'page',
      block: j['block'] as String?,
      from: (j['from'] as num?)?.toInt(),
      to: (j['to'] as num?)?.toInt(),
      quote: j['quote'] as String?,
      strokes: (j['strokes'] as List?)?.whereType<String>().toList(),
      fields: {
        for (final e in j.entries)
          if (!_known.contains(e.key)) e.key as String: e.value,
      },
    );
  }
}

/// A note, a suggestion or marking ink, on a page of a member's work.
class FeedbackNote {
  const FeedbackNote({
    required this.id,
    required this.kind,
    required this.page,
    required this.anchor,
    required this.by,
    required this.at,
    this.text = '',
    this.replace,
    this.done = false,
    this.fields = const {},
  });
  final String id;

  /// 'note', 'suggest' or 'pen', or a kind a later build added.
  final String kind;
  final String page;
  final FeedbackAnchor anchor;
  final String by;
  final int at;
  final String text;

  /// For a suggestion: the words to use in place of the anchor's.
  final String? replace;
  final bool done;
  final Map<String, dynamic> fields;

  static const version = 1;
  static const _known = {
    'v',
    'id',
    'kind',
    'page',
    'anchor',
    'by',
    'at',
    'text',
    'replace',
    'done',
  };

  Map<String, dynamic> toJson() => {
    ...fields,
    'v': version,
    'id': id,
    'kind': kind,
    'page': page,
    'anchor': anchor.toJson(),
    'by': by,
    'at': at,
    if (text.isNotEmpty) 'text': text,
    if (replace != null) 'replace': replace,
    if (done) 'done': true,
  };

  /// Null when this is not a note at all.
  static FeedbackNote? fromJson(Object? j) {
    if (j is! Map || j['id'] is! String || j['page'] is! String) return null;
    return FeedbackNote(
      id: j['id'] as String,
      kind: j['kind'] is String ? j['kind'] as String : 'note',
      page: j['page'] as String,
      anchor: FeedbackAnchor.fromJson(j['anchor']),
      by: j['by'] as String? ?? '',
      at: (j['at'] as num?)?.toInt() ?? 0,
      text: j['text'] as String? ?? '',
      replace: j['replace'] as String?,
      done: j['done'] == true,
      fields: {
        for (final e in j.entries)
          if (!_known.contains(e.key)) e.key as String: e.value,
      },
    );
  }
}

/// What a lead decided about a handed-in page. A word from a later build reads as [other] and is written back as it was.
enum FeedbackDecision {
  pending('pending'),
  approved('approved'),
  changesNeeded('changes_needed'),
  rejected('rejected'),
  other('');

  const FeedbackDecision(this.word);
  final String word;

  static FeedbackDecision of(String? w) => values.firstWhere(
    (d) => d != other && d.word == w,
    orElse: () => w == null || w.isEmpty ? pending : other,
  );
}

/// The marks given for one question: [got] out of [of].
class FeedbackMark {
  const FeedbackMark(this.block, this.got, this.of);

  /// The question's box (a block of the page).
  final String block;
  final double got;
  final double of;

  /// Full marks, half marks and none: what the one-click buttons give.
  factory FeedbackMark.full(String block, double of) =>
      FeedbackMark(block, of, of);
  factory FeedbackMark.half(String block, double of) =>
      FeedbackMark(block, of / 2, of);
  factory FeedbackMark.none(String block, double of) =>
      FeedbackMark(block, 0, of);

  Map<String, dynamic> toJson() => {'block': block, 'got': got, 'of': of};

  static FeedbackMark? fromJson(Object? j) {
    if (j is! Map || j['block'] is! String) return null;
    final got = (j['got'] as num?)?.toDouble();
    final of = (j['of'] as num?)?.toDouble();
    if (got == null || of == null || got < 0 || of < 0) return null;
    return FeedbackMark(j['block'] as String, got, of);
  }
}

/// The result of one hand-in of a page: marks, a decision, both or neither, and whether it has been sent.
class FeedbackResult {
  const FeedbackResult({
    required this.page,
    required this.handIn,
    this.marks = const [],
    this.decision,
    this.decisionWord,
    this.sent = false,
    this.fields = const {},
  });
  final String page;

  /// Which hand-in of this page it is for (the first is 1).
  final int handIn;
  final List<FeedbackMark> marks;
  final FeedbackDecision? decision;

  /// The decision's word when it is one this build does not know, so it is written back unchanged.
  final String? decisionWord;
  final bool sent;
  final Map<String, dynamic> fields;

  static const version = 1;
  static const _known = {'v', 'page', 'handIn', 'marks', 'decision', 'sent'};

  /// The total, and what it is out of. Marks given twice for one question count once, the last one.
  ({double got, double of}) get total {
    final last = {for (final m in marks) m.block: m};
    var got = 0.0;
    var of = 0.0;
    for (final m in last.values) {
      got += m.got;
      of += m.of;
    }
    return (got: got, of: of);
  }

  Map<String, dynamic> toJson() => {
    ...fields,
    'v': version,
    'page': page,
    'handIn': handIn,
    if (marks.isNotEmpty) 'marks': [for (final m in marks) m.toJson()],
    if (decision != null)
      'decision': decision == FeedbackDecision.other
          ? (decisionWord ?? '')
          : decision!.word,
    if (sent) 'sent': true,
  };

  static FeedbackResult? fromJson(Object? j) {
    if (j is! Map || j['page'] is! String) return null;
    final word = j['decision'] as String?;
    final d = word == null ? null : FeedbackDecision.of(word);
    return FeedbackResult(
      page: j['page'] as String,
      handIn: (j['handIn'] as num?)?.toInt() ?? 1,
      marks: [
        for (final m in (j['marks'] as List? ?? const []))
          if (FeedbackMark.fromJson(m) case final mark?) mark,
      ],
      decision: d,
      decisionWord: d == FeedbackDecision.other ? word : null,
      sent: j['sent'] == true,
      fields: {
        for (final e in j.entries)
          if (!_known.contains(e.key)) e.key as String: e.value,
      },
    );
  }
}
