/// When an earlier version or a backup was, in the reader's language:
/// `Yesterday, 3pm` as a heading, `yesterday, 3pm` inside a sentence (a name
/// is lower case there, style guide §11.3), `Mon 10 Mar, 5:25pm` further back.
library;

import 'l10n.dart';
import 'planner_words.dart' show clockIn, dayFullIn;

/// A day and a time.
String versionWhen(L l, DateTime t, {bool inSentence = false, DateTime? now}) =>
    l.versionsWhen(versionDay(l, t, inSentence: inSentence, now: now),
        clockIn(l, t));

/// `Today`, `Yesterday`, or `Mon 10 Mar`.
String versionDay(L l, DateTime t, {bool inSentence = false, DateTime? now}) {
  final n = now ?? DateTime.now();
  // UTC dates, not local midnights: the day the clocks go forward is 23
  // hours long, and `inDays` of 23 hours is 0, so yesterday read as Today.
  final days = DateTime.utc(n.year, n.month, n.day)
      .difference(DateTime.utc(t.year, t.month, t.day))
      .inDays;
  if (days == 0) return inSentence ? l.countdownToday : l.agendaToday;
  if (days == 1) return inSentence ? l.countdownYesterday : l.versionsYesterday;
  return dayFullIn(l, t);
}
