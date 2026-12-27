/// **Making a notebook: a name, and a ready-made layout or none.**
///
/// Three layouts to begin with (owner, 25 Dec 2026): Blank, Class and Project.
/// A layout is only a few starter sections, written once; nothing links back
/// to it afterwards. The list is data ([NotebookLayout]) so that layouts an
/// admin or a team lead makes later can sit beside these three.
library;

import 'package:flutter/material.dart';

import '../features.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import 'choice_card.dart';
import 'notebook_details.dart' show detailsHeading;
import 'onote_dialog.dart';

/// One ready-made layout: its name, and the names of its sections.
class NotebookLayout {
  const NotebookLayout(this.id, this.name, this.sections);

  /// Stable, for tests and for saving a person's choice.
  final String id;
  final String name;
  final List<String> sections;
}

/// The built-in layouts, named in the person's language.
List<NotebookLayout> builtInLayouts(L l) => [
      NotebookLayout('blank', l.layoutBlank, const []),
      // The Class layout is a class feature: parked for launch (lib/features.dart).
      if (Features.classes)
        NotebookLayout('class', l.layoutClass,
            [l.layoutSecLessons, l.layoutSecHomework, l.layoutSecRevision]),
      NotebookLayout('project', l.layoutProject,
          [l.layoutSecNotes, l.layoutSecTasks, l.layoutSecDecisions]),
    ];

/// What the dialog gives back.
class NewNotebookChoice {
  const NewNotebookChoice(this.title, this.layout);
  final String title;
  final NotebookLayout layout;
}

/// Asks for a name and a layout. Null when cancelled or the name is empty.
Future<NewNotebookChoice?> promptNewNotebook(
        BuildContext context, AppState app) =>
    showOnoteDialog<NewNotebookChoice>(
        context: context, builder: (_) => _NewNotebookDialog(app));

/// Makes the notebook the person asked for and opens it. The one place a
/// notebook is started from a name, so every menu does the same thing.
Future<bool> createNotebookFromPrompt(
    BuildContext context, AppState app) async {
  final c = await promptNewNotebook(context, app);
  if (c == null) return false;
  await app.createNotebook(c.title, sections: c.layout.sections);
  return true;
}

class _NewNotebookDialog extends StatefulWidget {
  const _NewNotebookDialog(this.app);
  final AppState app;

  @override
  State<_NewNotebookDialog> createState() => _NewNotebookDialogState();
}

class _NewNotebookDialogState extends State<_NewNotebookDialog> {
  final _name = TextEditingController();
  String _layoutId = 'blank';
  // Layouts an admin or team lead added on a server, after the three built in.
  List<CustomLayout> _custom = const [];

  @override
  void initState() {
    super.initState();
    widget.app.customLayouts().then((v) {
      if (mounted) setState(() => _custom = v);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  List<NotebookLayout> _all(L l) => [
        ...builtInLayouts(l),
        for (final c in _custom) NotebookLayout(c.id, c.name, c.sections),
      ];

  void _done(List<NotebookLayout> layouts) {
    final t = _name.text.trim();
    if (t.isEmpty) return;
    Navigator.pop(context,
        NewNotebookChoice(t, layouts.firstWhere((x) => x.id == _layoutId)));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final layouts = _all(l);
    return dialogOrPage(context,
      title: Text(l.nbNewTitle),
      content: DialogBody(width: 380, children: [
        TextField(
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(hintText: l.nbNameHint),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        detailsHeading(context, l.layoutStartWith),
        const SizedBox(height: 6),
        RadioGroup<String>(
          groupValue: _layoutId,
          onChanged: (v) {
            if (v != null) setState(() => _layoutId = v);
          },
          child: Column(children: [
            for (final x in layouts)
              ChoiceCard<String>(
                tileKey: ValueKey('layout-${x.id}'),
                value: x.id,
                selected: _layoutId == x.id,
                title: x.name,
                line: x.sections.isEmpty
                    ? l.layoutBlankLine
                    : x.sections.join(' · '),
              ),
          ]),
        ),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _name.text.trim().isEmpty ? null : () => _done(layouts),
            child: Text(l.nbCreate)),
      ],
    );
  }
}
