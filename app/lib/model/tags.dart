/// Note tags (TEXT-5) — OneNote's signature organising feature, and the one
/// large subsystem Openote lacked entirely.
///
/// **The model is per-paragraph markers, not inline `#hashtags`.** That is
/// OneNote's model, and it is the right one here for a concrete reason: our
/// text is Markdown, where `#` already means heading. A hashtag dialect would
/// collide with the most common line prefix in the app.
///
/// A tag lives in the block envelope's `tags` list as
/// `{"kind": "todo", "line": 0, "checked": false, "label": "…"}` — `line` is
/// the 0-based line index within that block's text, so a tag survives edits to
/// other lines and travels with the block through the op log unchanged (tags
/// ride inside block content, so they need no new op kind).
///
/// A tag may also carry a `"due"` day (v0.5 §2). That key is **additive**: it
/// is written only when set, older readers ignore it, and the frozen v1 block
/// format is untouched. It is on the tag rather than in workspace settings
/// because a deadline is a property of the task — in a shared notebook the
/// group's deadline is the same deadline — which is the opposite of where a
/// *reminder* time belongs.
library;

import 'package:flutter/material.dart';

import '../study/study_stats.dart' show dayKey, parseDayKey;

/// The built-in tag set, mapped from OneNote's own built-ins so an imported
/// notebook keeps its meaning. Anything unrecognised becomes [custom] rather
/// than being dropped.
enum TagKind {
  todo('todo', Icons.check_box_outline_blank, Color(0xFF3B6FD2)),
  important('important', Icons.star, Color(0xFFE0A32E)),
  question('question', Icons.help_outline, Color(0xFF7A4FD2)),
  remember('remember', Icons.push_pin_outlined, Color(0xFFD23B7A)),
  definition('definition', Icons.menu_book_outlined, Color(0xFF2E8B72)),
  idea('idea', Icons.lightbulb_outline, Color(0xFFE07A2E)),
  critical('critical', Icons.priority_high, Color(0xFFD23B3B)),
  contact('contact', Icons.person_outline, Color(0xFF4F7A8B)),
  custom('custom', Icons.label_outline, Color(0xFF6B7280));

  const TagKind(this.key, this.icon, this.color);

  final String key;
  // Its name on screen is `TagKindLabel.label(L)` in `lib/l10n/labels.dart`.
  final IconData icon;
  final Color color;

  /// Unknown keys become [custom] — an imported tag we don't recognise must
  /// still be visible, never silently discarded.
  static TagKind parse(String? key) => TagKind.values
      .firstWhere((k) => k.key == key, orElse: () => TagKind.custom);

  /// Map one of OneNote's own tag names onto our set.
  ///
  /// Matched on the **label**, because that is what the file actually carries
  /// in a form we can read. OneNote also records an icon index, which would be
  /// locale-independent where this is not — a German notebook says "Aufgabe" —
  /// but there is no verified shape table and inventing one is how working
  /// imports get broken. A label we don't know becomes [custom] **keeping its
  /// name**, so a Dutch notebook's tags arrive intact and legible even though
  /// they aren't mapped; nothing is ever dropped.
  static TagKind fromOneNoteLabel(String label) {
    final l = label.trim().toLowerCase();
    if (l.startsWith('to do')) return TagKind.todo; // incl. "To Do priority 1"
    if (l.startsWith('important')) return TagKind.important;
    if (l.startsWith('question')) return TagKind.question;
    if (l.startsWith('remember')) return TagKind.remember;
    if (l.startsWith('definition')) return TagKind.definition;
    if (l.startsWith('idea')) return TagKind.idea;
    if (l.startsWith('critical')) return TagKind.critical;
    if (l.startsWith('contact')) return TagKind.contact;
    return TagKind.custom;
  }

  /// Tags offered in the picker. [custom] is the fallback for imports, not
  /// something a user picks by name.
  static List<TagKind> get pickable =>
      TagKind.values.where((k) => k != TagKind.custom).toList();
}

/// One tag applied to one line of one block.
class NoteTag {
  NoteTag({
    required this.kind,
    required this.line,
    this.checked,
    this.label,
    this.due,
    this.rawKind,
    this.extra = const {},
  });

  final TagKind kind;

  /// What the entry's `kind` actually held when it is not one of ours (a newer
  /// build's `deadline`, say). [kind] is [TagKind.custom] then, so the tag is
  /// still shown, and this is what [toJson] writes back, so it is never
  /// rewritten as `custom` by someone merely editing the line. Null for every
  /// kind we know.
  final Object? rawKind;

  /// Every key of the stored entry that this version does not read, written
  /// back untouched. Also holds a `due` that [parseDayKey] could not read,
  /// which stays invisible to the planner but is not destroyed.
  final Map<String, dynamic> extra;

  /// The kind as stored: tells two unrecognised kinds apart, which [kind]
  /// cannot (both are [TagKind.custom]).
  Object get kindKey => rawKind ?? kind.key;

  /// 0-based line index within the block's text.
  final int line;

  /// Completion state, for [TagKind.todo]. Null for kinds that aren't
  /// checkable — a distinction worth keeping, because "not a to-do" and
  /// "an unfinished to-do" render very differently.
  final bool? checked;

  /// The tag's own name when it came from an import and isn't a built-in.
  final String? label;

  /// The day this is due, as `'yyyy-mm-dd'`, or null for an undated tag.
  ///
  /// **A day, not an instant, and a string rather than an epoch** — the same
  /// decision `dayKey` records for exam dates and for the same reason. "Due
  /// Friday" does not become "due Thursday" because the device flew west, and
  /// an essay is due on a date rather than at midnight.
  ///
  /// Meaningful on any kind, not just [TagKind.todo]: "revisit this Question
  /// before Tuesday" is a real thing to want, and restricting the field would
  /// buy nothing except a rule to explain. What the planner does with each kind
  /// is the planner's business.
  final String? due;

  /// [due] parsed, or null when unset or malformed. A garbage date must not
  /// cost the tag — same tolerance as [fromJson].
  DateTime? get dueDate => due == null ? null : parseDayKey(due!);

  NoteTag copyWith({int? line, bool? checked}) => NoteTag(
        kind: kind,
        line: line ?? this.line,
        checked: checked ?? this.checked,
        label: label,
        due: due,
        rawKind: rawKind,
        extra: extra,
      );

  /// Set or (with null) clear the due day.
  ///
  /// A separate method rather than a `copyWith` parameter because `copyWith`
  /// cannot express "clear this" — `due: null` is indistinguishable from "leave
  /// it alone", and a re-date UI whose Clear button silently did nothing is
  /// exactly the bug that shape invites.
  NoteTag withDue(DateTime? day) => NoteTag(
        kind: kind,
        line: line,
        checked: checked,
        label: label,
        due: day == null ? null : dayKey(day),
        rawKind: rawKind,
        // An unreadable stored `due` is replaced or cleared along with it.
        extra: {
          for (final e in extra.entries)
            if (e.key != 'due') e.key: e.value
        },
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'kind': rawKind ?? kind.key,
        'line': line,
        if (checked != null) 'checked': checked,
        if (label != null) 'label': label,
        if (due != null) 'due': due,
      };

  static NoteTag? fromJson(Object? j) {
    if (j is! Map) return null;
    final line = (j['line'] as num?)?.toInt();
    if (line == null) return null;
    // A due date the planner cannot place is not shown, but it is kept in
    // [extra]: it can only have come from a newer build's format, and an edit
    // by this one must not be what destroys it.
    final rawDue = j['due'];
    final due =
        rawDue is String && parseDayKey(rawDue) != null ? rawDue : null;
    final kindValue = j['kind'];
    final kind = TagKind.parse(kindValue is String ? kindValue : null);
    // A kind of ours is recognised by its key; anything else (a newer kind, a
    // wrong type) is carried as it was found.
    final known = kindValue is String && kind.key == kindValue;
    // `checked` and `label` of the wrong type are not read, so they ride along.
    final checked = j['checked'] is bool ? j['checked'] as bool : null;
    final label = j['label'] is String ? j['label'] as String : null;
    return NoteTag(
      kind: kind,
      line: line,
      checked: checked,
      label: label,
      due: due,
      rawKind: known || (kindValue == null) ? null : kindValue,
      extra: {
        for (final e in j.entries)
          if (e.key is String && !_ownKeys.contains(e.key))
            e.key as String: e.value,
        if (due == null && j['due'] != null) 'due': j['due'],
        if (j['checked'] != null && checked == null) 'checked': j['checked'],
        if (j['label'] != null && label == null) 'label': j['label'],
      },
    );
  }

  static const _ownKeys = {'kind', 'line', 'checked', 'label', 'due'};

  /// Read a block's tag list. Tolerates absent/garbage entries — a malformed
  /// tag must not cost the block.
  static List<NoteTag> listFrom(Map<String, dynamic> content) {
    final raw = content['tags'];
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        if (fromJson(e) case final t?) t
    ];
  }

  /// A block's tags grouped by line, which is how the renderer needs them.
  static Map<int, List<NoteTag>> byLine(Map<String, dynamic> content) {
    final out = <int, List<NoteTag>>{};
    for (final t in listFrom(content)) {
      out.putIfAbsent(t.line, () => []).add(t);
    }
    return out;
  }

  /// Follow the tags when the text around them gains or loses lines.
  ///
  /// **A tag records a line INDEX**, which is what makes it survive edits to
  /// other lines and travel through the op log with no new op kind — but it
  /// also means pressing Enter above a tagged line silently moves the marker
  /// onto the wrong sentence. That is not cosmetic: `cardsFromBlock` reads
  /// `lines[tag.line]`, so a flashcard's question and answer quietly change
  /// while its id — `blockId:line` — stays the same, and the review schedule
  /// stays attached to a card that is now about something else.
  ///
  /// Rebasing off a common prefix/suffix of the two texts, so it is exact for
  /// the ordinary cases (typing a new line, deleting one, pasting a block of
  /// them) and a no-op for an edit that changes no line count. A tag on a line
  /// that was deleted outright goes with it.
  ///
  /// Returns the TAGS' old-line → new-line moves. Anything else keyed on a
  /// line number wants [lineMoves] instead, which reports every line: a
  /// card written in the prose (`?[…](…)`) has no tag, and asking this for
  /// its move was how its review schedule went to the card below it.
  static Map<int, int> rebase(
      Map<String, dynamic> content, String before, String after) {
    final shift = _shiftOf(before, after);
    if (shift == null) return const {};
    final (:head, :changedEnd, :delta) = shift;

    final moved = <int, int>{};
    updateWhere(content, (_) => true, (t) {
      if (t.line < head) return t; // above the edit: untouched
      if (t.line >= changedEnd) {
        final to = t.line + delta;
        moved[t.line] = to;
        // `copyWith` carries every field, the unread ones too. A rebuild from
        // named fields is the one place a tag field is silently lost: pressing
        // Enter above a dated task would clear its deadline, from a keystroke
        // that changed nothing about it.
        return t.copyWith(line: to);
      }
      // Inside a rewritten region: the line it marked is gone, and so is it.
      return null;
    });
    return moved;
  }

  /// **Where every line went**, for an edit that changed how many lines
  /// there are: old line → new line, for each line that came through the
  /// edit intact and moved.
  ///
  /// The same matching [rebase] uses for tags, for whatever else is filed
  /// under a line number — above all a flashcard's review schedule, which is
  /// stored under `blockId:line`. Lines above the edit stay where they are
  /// and are not listed; lines the edit rewrote did not come through intact
  /// and are not listed either.
  static Map<int, int> lineMoves(String before, String after) {
    final shift = _shiftOf(before, after);
    if (shift == null) return const {};
    final (:head, :changedEnd, :delta) = shift;
    final count = before.split('\n').length;
    return {for (var i = changedEnd; i < count; i++) i: i + delta};
  }

  /// The shape of an edit that changed the line count, or null for one that
  /// did not (every line index still points at itself).
  ///
  /// Unchanged lines at the top, then at the bottom; everything between
  /// them is the edit. [changedEnd] is exclusive, in the OLD numbering, and
  /// every line from it on moved by [delta].
  ///
  /// A PURE insertion leaves every old line intact, so the region it
  /// rewrote is empty — `changedEnd == head` — and everything from the
  /// insertion point moves down. Any other edit rewrote the lines in
  /// `[head, changedEnd)`, and something marking one of those no longer
  /// marks anything the user wrote: shifting it by [delta] would silently
  /// relocate it onto a line it never marked, which is worse than losing it.
  static ({int head, int changedEnd, int delta})? _shiftOf(
      String before, String after) {
    if (before == after) return null;
    final oldLines = before.split('\n');
    final newLines = after.split('\n');
    final delta = newLines.length - oldLines.length;
    if (delta == 0) return null;
    var head = 0;
    while (head < oldLines.length &&
        head < newLines.length &&
        oldLines[head] == newLines[head]) {
      head++;
    }
    var tail = 0;
    while (tail < oldLines.length - head &&
        tail < newLines.length - head &&
        oldLines[oldLines.length - 1 - tail] ==
            newLines[newLines.length - 1 - tail]) {
      tail++;
    }
    return (head: head, changedEnd: oldLines.length - tail, delta: delta);
  }

  /// **The one way to change tags that are already stored.** Every entry of
  /// `content['tags']` for which [test] holds is replaced by what [change]
  /// returns (null removes it). Every other entry, and every entry this
  /// version cannot read (no `line`, not a map), is kept exactly as stored, so
  /// a tag from a newer build survives an edit made by this one. Returns
  /// whether the list changed; when nothing matched, [content] is not touched.
  ///
  /// [change] returning its argument unchanged keeps the stored entry as is.
  static bool updateWhere(Map<String, dynamic> content,
      bool Function(NoteTag) test, NoteTag? Function(NoteTag) change) {
    final raw = content['tags'];
    if (raw is! List) return false;
    final out = <Object?>[];
    var changed = false;
    for (final e in raw) {
      final t = fromJson(e);
      if (t == null || !test(t)) {
        out.add(e);
        continue;
      }
      final next = change(t);
      if (identical(next, t)) {
        out.add(e);
        continue;
      }
      changed = true;
      if (next != null) out.add(next.toJson());
    }
    if (!changed) return false;
    _store(content, out);
    return true;
  }

  /// Add one tag after the stored ones, which stay as they are.
  static void append(Map<String, dynamic> content, NoteTag tag) {
    final raw = content['tags'];
    _store(content, [if (raw is List) ...raw, tag.toJson()]);
  }

  /// Write a whole tag list for a block that has none of its own: an import.
  /// Changing tags already on a block goes through [updateWhere] and
  /// [append], which keep what this version cannot read.
  static void writeInto(Map<String, dynamic> content, List<NoteTag> tags) =>
      _store(content, [for (final t in tags) t.toJson()]);

  /// Removing the key entirely when empty, so untagged blocks don't carry a
  /// dead field into every save and every op.
  static void _store(Map<String, dynamic> content, List<Object?> entries) {
    if (entries.isEmpty) {
      content.remove('tags');
    } else {
      content['tags'] = entries;
    }
  }
}
