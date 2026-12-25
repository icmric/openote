/// Choosing when: a day, a time of day, or a little later.
///
/// Every screen that asks for a date or time goes through here, so they all
/// open where they should, never ask for a day outside what is allowed, and
/// change only the part that was chosen.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';

/// Asks for a day between [first] and [last]. The answer keeps [at]'s time of
/// day; null when it was cancelled.
///
/// [at] may be outside the two: something overdue can be given a new day. The
/// picker then opens on the nearest day it allows, which it would otherwise
/// refuse to open at all.
Future<DateTime?> pickDay(BuildContext context, DateTime at,
    {required DateTime first,
    required DateTime last,
    String? help,
    String? confirm}) async {
  final from = DateUtils.dateOnly(first), to = DateUtils.dateOnly(last);
  final day = DateUtils.dateOnly(at);
  final d = await showDatePicker(
    context: context,
    initialDate: day.isBefore(from)
        ? from
        : day.isAfter(to)
            ? to
            : day,
    firstDate: from,
    lastDate: to,
    helpText: help,
    confirmText: confirm,
  );
  return d == null
      ? null
      : DateTime(d.year, d.month, d.day, at.hour, at.minute);
}

/// Asks for a time of day. The answer keeps [at]'s day; null when it was
/// cancelled.
Future<DateTime?> pickTime(BuildContext context, DateTime at,
    {String? help}) async {
  final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(at),
      helpText: help);
  return t == null
      ? null
      : DateTime(at.year, at.month, at.day, t.hour, t.minute);
}

/// **Snooze**, on a reminder that is due.
///
/// A nudge you cannot postpone is one you dismiss and forget, which is the
/// failure mode that makes people turn reminders off entirely.
class SnoozeMenu extends StatelessWidget {
  const SnoozeMenu({super.key, required this.onSnooze, this.iconOnly = false});

  final void Function(Duration) onSnooze;

  /// For a narrow row: the clock alone, with the word in its tooltip.
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return MenuAnchor(
      builder: (context, menu, _) {
        void toggle() => menu.isOpen ? menu.close() : menu.open();
        const icon = Icon(Icons.snooze, size: OnoteIcon.sm);
        return iconOnly
            ? IconButton(
                icon: icon,
                tooltip: l.planSnooze,
                visualDensity: VisualDensity.compact,
                onPressed: toggle)
            : TextButton.icon(
                icon: icon, label: Text(l.planSnooze), onPressed: toggle);
      },
      menuChildren: [
        for (final (label, later) in [
          (l.planSnooze10, const Duration(minutes: 10)),
          (l.planSnoozeHour, const Duration(hours: 1)),
          (l.planSnooze3Hours, const Duration(hours: 3)),
          (l.planSnoozeTomorrow, const Duration(days: 1)),
        ])
          MenuItemButton(onPressed: () => onSnooze(later), child: Text(label)),
      ],
    );
  }
}
