/// **What a OneNote class notebook turned out to be**, shown before anything
/// is saved so a wrong guess is caught by the person who knows the notebook.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../onenote/class_notebook.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';

/// True when the person wants it imported.
Future<bool> confirmClassNotebook(
    BuildContext context, ClassNotebookShape shape) async {
  final l = L.of(context);
  final students = shape.students;
  final shown = students.take(8).toList();
  final more = students.length - shown.length;
  final ok = await showOnoteDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.classFoundTitle),
      content: DialogBody(width: 380, children: [
        Text(l.classFoundParts),
        const SizedBox(height: 8),
        Text(l.classFoundStudents(students.length),
            style: OnoteType.uiStrong),
        if (shown.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(shown.join(' · ') + (more > 0 ? ' · +$more' : ''),
              style: OnoteType.caption
                  .copyWith(color: ctx.surfaces.textSecondary)),
        ],
        const SizedBox(height: 12),
        Text(l.classFoundNote),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.nbmImport)),
      ],
    ),
  );
  return ok == true;
}
