/// **The teacher's next-person strip** (docs/server/19 §3, owner 5 December).
///
/// While a teacher has one person's work open, a strip above the page says
/// whose it is and which of how many, with arrows that open the previous or
/// next person at the page with the same name (or their first page). It is
/// for marking: the same task, person after person. Chrome, not content:
/// `chrome` with a `border` under it, ink icons, no new colours. It renders
/// nothing for anyone else.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../features.dart';
import '../state/app_state.dart';
import '../state/class_sidebar.dart';
import '../theme/tokens.dart';
import 'icon_tap.dart';

class StudentStrip extends StatelessWidget {
  const StudentStrip({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    if (!Features.classes) return const SizedBox.shrink();
    final block = app.openStudentClass;
    final open = app.notebookId;
    if (block == null || open == null) return const SizedBox.shrink();
    final l = L.of(context);
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final students = block.students;
    final i = students.indexWhere((n) => n.id == open);
    if (i < 0) return const SizedBox.shrink();
    final prev = neighbourStudent(students, open, -1);
    final next = neighbourStudent(students, open, 1);
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
          color: s.chrome, border: Border(bottom: BorderSide(color: s.border))),
      child: Row(children: [
        IconTap(
          icon: Icons.chevron_left,
          label: l.teamPrevMember,
          size: OnoteIcon.md,
          color: scheme.primary,
          onPressed:
              prev == null ? null : () => app.openStudentAtSamePage(prev),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(students[i].title,
              overflow: TextOverflow.ellipsis,
              style: OnoteType.small.copyWith(
                      fontWeight: FontWeight.w600, color: s.textPrimary)),
        ),
        const SizedBox(width: 8),
        Text(l.teamMemberOf(i + 1, students.length),
            style: OnoteType.caption.copyWith(color: s.textSecondary)),
        const SizedBox(width: 4),
        IconTap(
          icon: Icons.chevron_right,
          label: l.teamNextMember,
          size: OnoteIcon.md,
          color: scheme.primary,
          onPressed:
              next == null ? null : () => app.openStudentAtSamePage(next),
        ),
      ]),
    );
  }
}
