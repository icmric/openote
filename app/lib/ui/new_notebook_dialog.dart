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
import '../core/capabilities.dart';
import '../state/app_state.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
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
  const NewNotebookChoice(this.title, this.layout) : importInstead = false;
  const NewNotebookChoice.import()
      : title = '',
        layout = const NotebookLayout('blank', '', []),
        importInstead = true;
  final String title;
  final NotebookLayout layout;

  /// The person pressed *Import a notebook* rather than naming a new one.
  final bool importInstead;
}

/// Asks for a name and a layout. Null when cancelled or the name is empty.
/// With [offerImport] the window also has the way to bring one in.
Future<NewNotebookChoice?> promptNewNotebook(BuildContext context, AppState app,
        {bool offerImport = false}) =>
    showOnoteDialog<NewNotebookChoice>(
        context: context,
        builder: (_) => _NewNotebookDialog(app, offerImport: offerImport));

/// Makes the notebook the person asked for and opens it. The one place a
/// notebook is started from a name, so every menu does the same thing.
/// [onImport] is what *Import a notebook* does; without it the button is not
/// shown.
Future<bool> createNotebookFromPrompt(BuildContext context, AppState app,
    {Future<void> Function()? onImport}) async {
  final c = await promptNewNotebook(context, app,
      offerImport: onImport != null && Capabilities.has(Capability.localFiles));
  if (c == null) return false;
  if (c.importInstead) {
    await onImport!();
    return false;
  }
  await app.createNotebook(c.title, sections: c.layout.sections);
  return true;
}

class _NewNotebookDialog extends StatefulWidget {
  const _NewNotebookDialog(this.app, {required this.offerImport});
  final AppState app;
  final bool offerImport;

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

  /// The tiles, three to a row, or one under the other in a narrow window.
  Widget _tiles(L l, List<NotebookLayout> layouts) {
    final narrow = InPage.of(context) || MediaQuery.sizeOf(context).width < 640;
    Widget tile(NotebookLayout x) => _LayoutTile(
          key: ValueKey('layout-${x.id}'),
          layout: x,
          line: x.sections.isEmpty ? l.layoutBlankLine : x.sections.join(' · '),
          selected: _layoutId == x.id,
          onTap: () => setState(() => _layoutId = x.id),
        );
    if (narrow) {
      return Column(children: [
        for (final x in layouts)
          Padding(
              padding: const EdgeInsets.only(bottom: OnoteSpace.x3),
              child: tile(x)),
      ]);
    }
    const perRow = 3;
    return Column(children: [
      for (var i = 0; i < layouts.length; i += perRow)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : OnoteSpace.x4),
          child: IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var j = i; j < i + perRow; j++) ...[
                if (j > i) const SizedBox(width: OnoteSpace.x4),
                // A short last row keeps the tiles their size. Fewer than
                // three in all share the width.
                if (j < layouts.length)
                  Expanded(child: tile(layouts[j]))
                else if (layouts.length > perRow)
                  const Expanded(child: SizedBox()),
              ],
            ]),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final layouts = _all(l);
    return dialogOrPage(
      context,
      title: Text(l.nbNewTitle),
      actionsAlignment:
          widget.offerImport ? MainAxisAlignment.spaceBetween : null,
      onSubmit: _name.text.trim().isEmpty ? null : () => _done(layouts),
      content: DialogBody(width: 620, children: [
        detailsHeading(context, l.nbNameLabel),
        const SizedBox(height: OnoteSpace.x2),
        TextField(
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(
              border: const OutlineInputBorder(), hintText: l.nbNameHint),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: OnoteSpace.x5),
        detailsHeading(context, l.layoutStartWith),
        const SizedBox(height: OnoteSpace.x3),
        _tiles(l, layouts),
      ]),
      actions: [
        if (widget.offerImport)
          OutlinedButton.icon(
              key: const ValueKey('new-notebook-import'),
              onPressed: () =>
                  Navigator.pop(context, const NewNotebookChoice.import()),
              icon: const Icon(Icons.download_outlined, size: OnoteIcon.md),
              label: Text(l.importNotebookTitle)),
        Row(mainAxisSize: MainAxisSize.min, children: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonCancel)),
          const SizedBox(width: OnoteSpace.x3),
          FilledButton(
              onPressed:
                  _name.text.trim().isEmpty ? null : () => _done(layouts),
              child: Text(l.nbCreate)),
        ]),
      ],
    );
  }
}

/// One layout, as a card with a small picture of its sections.
class _LayoutTile extends StatelessWidget {
  const _LayoutTile(
      {super.key,
      required this.layout,
      required this.line,
      required this.selected,
      required this.onTap});
  final NotebookLayout layout;
  final String line;
  final bool selected;
  final VoidCallback onTap;

  /// The colours of the little picture: one bar for each section.
  List<String> get _bars => layout.id == 'class'
      ? const ['ink', 'brass', 'fern', 'rose', 'sky']
      : const ['ink', 'fern', 'rose', 'brass', 'sky'];

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final n = layout.sections.length.clamp(0, _bars.length);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: .10)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: OnoteRadius.lgAll,
          side: BorderSide(
              color: selected ? scheme.primary : s.border,
              width: selected ? 2 : 1),
        ),
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: OnoteRadius.lgAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(OnoteSpace.x5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.all(OnoteSpace.x3),
                    decoration: BoxDecoration(
                      color: s.raised,
                      borderRadius: OnoteRadius.mdAll,
                      border: Border.all(color: s.border),
                    ),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < (n == 0 ? 1 : n); i++) ...[
                            if (i > 0) const SizedBox(width: OnoteSpace.x2),
                            Expanded(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: n == 0
                                      ? s.chrome2
                                      : sectionColorIn(context, _bars[i])
                                          .withValues(alpha: .45),
                                  borderRadius: OnoteRadius.smAll,
                                ),
                              ),
                            ),
                          ],
                        ]),
                  ),
                ),
                const SizedBox(height: OnoteSpace.x3),
                Text(layout.name, style: OnoteType.uiStrong),
                const SizedBox(height: OnoteSpace.x1),
                Text(line,
                    style: OnoteType.caption.copyWith(color: s.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
