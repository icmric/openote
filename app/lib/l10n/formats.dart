/// Sizes and "how long ago", in the reader's language.
///
/// One place for each, so the notebook manager, the Sync dialog and anything
/// after them say "48 MB" and "2 min ago" the same way — and so a French
/// reader gets "48 Mo" with a decimal comma rather than an English unit.
library;

import 'package:intl/intl.dart';

import 'gen/app_localizations.dart';

/// [n] bytes as B, KB, MB or GB, with one decimal from MB up.
String formatBytes(L l, int n) {
  String num(double v, int decimals) =>
      NumberFormat.decimalPatternDigits(locale: l.localeName, decimalDigits: decimals)
          .format(v);
  const k = 1024;
  if (n < k) return l.sizeBytes('$n');
  if (n < k * k) return l.sizeKB(num(n / k, 0));
  if (n < k * k * k) return l.sizeMB(num(n / (k * k), 1));
  return l.sizeGB(num(n / (k * k * k), 2));
}

/// How long ago [t] was: "just now", "12 s ago", "4 min ago", "3 h ago".
/// For use inside a sentence that names what happened then.
String timeAgo(L l, DateTime t, {DateTime? now}) {
  final s = (now ?? DateTime.now()).difference(t).inSeconds;
  if (s < 2) return l.agoJustNow;
  if (s < 60) return l.agoSeconds(s);
  if (s < 3600) return l.agoMinutes(s ~/ 60);
  return l.agoHours(s ~/ 3600);
}

/// Writes a number the reader's way, with no more decimals than it needs:
/// the scale of a chart and what is on it.
String Function(double) decimalsIn(L l) {
  final f = NumberFormat.decimalPattern(l.localeName)
    ..maximumFractionDigits = 2;
  final fine = NumberFormat.decimalPattern(l.localeName)
    ..maximumSignificantDigits = 3;
  final huge = NumberFormat.scientificPattern(l.localeName);
  return (v) {
    final a = v.abs();
    if (a >= 1e9 || (a > 0 && a < 1e-5)) return huge.format(v);
    return a > 0 && a < .1 ? fine.format(v) : f.format(v);
  };
}

/// Writes a day the reader's way, short enough for a scale: "5 Jan". With
/// [hour], the time.
String Function(DateTime, {bool hour}) daysIn(L l) {
  try {
    final day = DateFormat.MMMd(l.localeName), time = DateFormat.Hm(l.localeName);
    return (t, {hour = false}) => (hour ? time : day).format(t);
  } on Exception {
    // The names of the months come with the first window. Before it, as when
    // something is saved with none open, a day is written the one way that is
    // the same everywhere.
    return (t, {hour = false}) =>
        t.toIso8601String().substring(hour ? 11 : 5, hour ? 16 : 10);
  }
}
