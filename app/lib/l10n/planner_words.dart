/// The planner's dates and times in the reader's language.
///
/// `formatClock` in `lib/planner/agenda.dart` is the English clock these use.
/// `planner_words_test` holds the English they must say, word for word.
library;

import '../planner/agenda.dart';
import '../planner/calendar_fetch.dart' show CalendarProblem;
import '../study/study_stats.dart' show daysBetween;
import 'l10n.dart';
import 'study_words.dart' show shortDateIn;

/// A clock time: `4pm`, `4:30pm` in English, as the planner always wrote it;
/// the 24-hour `16:30` everywhere else, which is how each of the other
/// languages writes a time.
String clockIn(L l, DateTime t) => l.localeName == 'en'
    ? formatClock(t)
    : '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

/// [relativeWhen], said in [l]: `today`, `tomorrow`, `in 3 days`, `2 days
/// ago`, or the clock time for something timed today.
String relativeWhenIn(L l, DatedItem item, DateTime now) {
  final days = daysBetween(now, item.when);
  if (days == 0 && !item.allDay) return clockIn(l, item.when);
  return switch (days) {
    0 => l.countdownToday,
    1 => l.countdownTomorrow,
    -1 => l.countdownYesterday,
    < 0 => l.countdownDaysAgo(-days),
    _ => l.whenInDays(days),
  };
}

/// `plannerWhen`, said in [l]: relative inside a fortnight, a date beyond.
String plannerWhenIn(L l, DatedItem it, DateTime now) {
  final days = daysBetween(now, it.when);
  if (days > 14) return shortDateIn(l, it.when, now);
  return relativeWhenIn(l, it, now);
}

/// `Thu 5 Aug` — the heading form, where the weekday is the useful part.
String dayFullIn(L l, DateTime d) {
  final days = l.weekdaysShort.split(',');
  final months = l.monthsShort.split(',');
  return l.dateDayFull(
    days.length == 7 ? days[d.weekday - 1] : '',
    '${d.day}',
    months.length == 12 ? months[d.month - 1] : '${d.month}',
  );
}

/// `Mon 3 Nov 2026`: the date under a page's title, which keeps its year
/// because a page outlives the year it was written in.
String dayFullYearIn(L l, DateTime d) {
  final days = l.weekdaysShort.split(',');
  final months = l.monthsShort.split(',');
  return l.dateDayFullYear(
    days.length == 7 ? days[d.weekday - 1] : '',
    '${d.day}',
    months.length == 12 ? months[d.month - 1] : '${d.month}',
    '${d.year}',
  );
}

/// `25 Dec 2026`: a day on its own, with its year. **Day, month, year** in
/// English too (owner, 25 Dec 2026), which is why nothing in the app asks
/// `intl` or Flutter for an English date: both answer "Dec 25, 2026".
/// `date_style_test` fails when something does.
String dateIn(L l, DateTime d) {
  final months = l.monthsShort.split(',');
  return l.dateDayMonthYear('${d.day}',
      months.length == 12 ? months[d.month - 1] : '${d.month}', '${d.year}');
}

/// `25 Dec 2026, 3:21am`: a moment, for a list of what happened when.
String dateTimeIn(L l, DateTime t) => '${dateIn(l, t)}, ${clockIn(l, t)}';

/// The clock time alone for today, the date before that: when somebody asked
/// for something.
String askedWhenIn(L l, DateTime t, {DateTime? now}) =>
    daysBetween(now ?? DateTime.now(), t) == 0 ? clockIn(l, t) : dateIn(l, t);

/// The clock time alone for today, both before that: when something happened
/// that is matched to what else went on then.
String momentIn(L l, DateTime t, {DateTime? now}) =>
    daysBetween(now ?? DateTime.now(), t) == 0
        ? clockIn(l, t)
        : dateTimeIn(l, t);

/// The weekday alone, `Thu`, for something within the coming week.
String weekdayShortIn(L l, DateTime d) {
  final days = l.weekdaysShort.split(',');
  return days.length == 7 ? days[d.weekday - 1] : '';
}

/// The month grid's heading: `Aug 2026`.
String monthYearIn(L l, int month, int year) {
  final months = l.monthsShort.split(',');
  return l.planMonthYear(
      months.length == 12 ? months[month - 1] : '$month', '$year');
}

/// One letter a day, Monday first, for the grid's column heads.
List<String> weekdayInitialsIn(L l) {
  final d = l.weekdayInitials.split(',');
  return d.length == 7 ? d : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
}

extension AgendaBucketWords on AgendaBucket {
  /// The heading.
  String titleIn(L l) => switch (this) {
        AgendaBucket.overdue => l.agendaOverdue,
        AgendaBucket.today => l.agendaToday,
        AgendaBucket.tomorrow => l.agendaTomorrow,
        AgendaBucket.thisWeek => l.agendaThisWeek,
        AgendaBucket.later => l.agendaLater,
        AgendaBucket.done => l.agendaDone,
      };
}

/// Why a calendar would not load, in the reader's language.
///
/// [stored] is what the subscription keeps: a [CalendarProblem] code, with
/// its number after a colon. A sentence stored by an older Openote, before
/// the codes, is shown as it is rather than guessed at.
String calendarProblemIn(L l, String stored) {
  final colon = stored.indexOf(':');
  final name = colon < 0 ? stored : stored.substring(0, colon);
  final n = colon < 0 ? null : int.tryParse(stored.substring(colon + 1));
  final problem = CalendarProblem.values.asNameMap()[name];
  if (problem == null) return stored;
  return switch (problem) {
    CalendarProblem.noAddress => l.calNoAddress,
    CalendarProblem.unreadableFile => l.calUnreadableFile,
    CalendarProblem.notAddress => l.calNotAddress,
    CalendarProblem.tooBig => l.calTooBig('${n ?? 16}'),
    CalendarProblem.notCalendar => l.calNotCalendar,
    CalendarProblem.needsPassword => l.calNeedsPassword,
    CalendarProblem.notFound => l.calNotFound,
    CalendarProblem.busy => l.calBusy,
    CalendarProblem.serverProblem => l.calServerProblem,
    CalendarProblem.status => n == null ? l.calUnknown : l.calStatus('$n'),
    CalendarProblem.unreachable => l.calUnreachable,
    CalendarProblem.insecure => l.calInsecure,
    CalendarProblem.timeout => l.calTimeout,
    CalendarProblem.unfinished => l.calUnfinished,
    CalendarProblem.unknown => l.calUnknown,
  };
}
