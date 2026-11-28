/// **Month and day names, and the order they go in, in the reader's language.**
///
/// One place, so the page's date, the due dates in a note and, as their
/// sections are done, Study and the planner all say a date the same way. The
/// names and orders are the ones Flutter's own date picker uses: its
/// translations load them for every language the app offers, so nothing here
/// is a list of month names kept by hand.
///
/// English is written the Australian way: *Monday 3 November 2026*, *3 Nov*.
library;

import 'package:intl/intl.dart' show DateFormat;

import 'l10n.dart';

String _localeOf(L l) => l.localeName == 'en' ? 'en_AU' : l.localeName;

DateFormat _format(L l, String skeleton) {
  try {
    return DateFormat(skeleton, _localeOf(l));
  } catch (_) {
    // The language's dates were not loaded, which only happens where Flutter's
    // own translations are left out (a test). English names, not none.
    return DateFormat(skeleton, 'en');
  }
}

/// `Mon`, `Mo.`, `周一`.
String weekdayShortIn(L l, DateTime d) =>
    _format(l, DateFormat.ABBR_WEEKDAY).format(d);

/// `3 Nov`, `3. Nov.`, `11月3日`.
String dayMonthShortIn(L l, DateTime d) =>
    _format(l, DateFormat.ABBR_MONTH_DAY).format(d);

/// `Monday 3 November 2026`, `Montag, 3. November 2026`, `2026年11月3日星期一`.
String longDateIn(L l, DateTime d) =>
    _format(l, DateFormat.YEAR_MONTH_WEEKDAY_DAY).format(d);
