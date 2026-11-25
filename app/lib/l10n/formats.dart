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
