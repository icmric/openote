/// **Merge notebooks** (v1.0.3, owner 1 Dec; board *Merging notebooks*).
///
/// One dialog in four states: choose (what goes where), merging (a bar),
/// done, and nothing merged (the check before the first move found a problem).
/// Opened from a notebook's right-click menu in the sidebar and from the
/// notebook's details on the Notebooks screen, with that notebook ticked.
/// The work is `export/notebook_merge.dart`.
library;

import 'package:flutter/material.dart';

import '../export/notebook_merge.dart';
import '../l10n/formats.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'choice_card.dart';
import 'notebook_details.dart' show detailsHeading;
import 'onote_dialog.dart';

/// Open the merge dialog, with [from] already ticked.
Future<void> showMergeDialog(BuildContext context, AppState app,
        {String? from}) =>
    showOnoteDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MergeDialog(app: app, from: from),
    );

enum _Step { choose, merging, done, failed }

class MergeDialog extends StatefulWidget {
  const MergeDialog({super.key, required this.app, this.from});
  final AppState app;
  final String? from;

  @override
  State<MergeDialog> createState() => _MergeDialogState();
}

class _MergeDialogState extends State<MergeDialog> {
  AppState get app => widget.app;

  final Set<String> _ticked = {};

  /// Null is *A new notebook*.
  String? _into;
  bool _asGroups = true;
  final _name = TextEditingController();

  _Step _step = _Step.choose;
  MergeProgress? _progress;
  bool _cancel = false;
  MergeOutcome? _outcome;

  /// The notebooks named in the done screen, kept from the moment Merge was
  /// pressed (the merged ones are in the recycle bin by then).
  String _targetTitle = '';

  @override
  void initState() {
    super.initState();
    final from = widget.from;
    if (from != null && whyNotMergeable(app, from) == null) _ticked.add(from);
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  List<NotebookRef> get _all => app.orderedNotebooks;

  List<NotebookRef> get _chosen => [
        for (final n in _all)
          if (_ticked.contains(n.id) && n.id != _into) n
      ];

  bool get _canMerge =>
      _chosen.isNotEmpty && (_into != null || _name.text.trim().isNotEmpty);

  Future<void> _merge() async {
    _targetTitle = _into == null
        ? _name.text.trim()
        : _all.firstWhere((n) => n.id == _into).title;
    setState(() {
      _step = _Step.merging;
      _cancel = false;
      _progress = null;
    });
    final r = await mergeNotebooks(
      app,
      sources: [for (final n in _chosen) n.id],
      intoId: _into,
      newTitle: _into == null ? _name.text.trim() : null,
      asGroups: _asGroups,
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
      shouldCancel: () => _cancel,
    );
    if (!mounted) return;
    if (r.targetTitle.isNotEmpty) _targetTitle = r.targetTitle;
    setState(() {
      _outcome = r;
      _step = r.nothingMoved && r.refusal != null ? _Step.failed : _Step.done;
    });
  }

  Future<void> _openTarget() async {
    final id = _outcome?.targetId;
    Navigator.of(context).pop();
    if (id != null && app.notebooks.any((n) => n.id == id)) {
      await app.selectNotebook(id);
    }
  }

  Future<void> _openProblemPage() async {
    final r = _outcome;
    Navigator.of(context).pop();
    final nb = r?.problemNotebookId;
    final page = r?.problemPageId;
    if (nb == null || page == null) return;
    if (app.notebookId != nb) await app.selectNotebook(nb);
    await app.selectPage(page);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return switch (_step) {
      _Step.choose => _choose(l),
      _Step.merging => _merging(l),
      _Step.done => _done(l),
      _Step.failed => _failed(l),
    };
  }

  // ── Choose ────────────────────────────────────────────────────────────

  Widget _choose(L l) {
    final s = context.surfaces;
    final chosen = _chosen;
    final names = [for (final n in chosen) n.title];
    final cloud = [
      for (final n in chosen)
        if (app.cloudNameOf(n.id) != null) n.title
    ];
    final targets = [
      for (final n in _all)
        if (!_ticked.contains(n.id) && whyNotMergeable(app, n.id) == null) n
    ];
    return AlertDialog(
      title: Text(l.mergeTitle),
      content: SizedBox(
        width: 520,
        child: DialogScrollBody(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              detailsHeading(context, l.mergeBringIn),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: s.border),
                ),
                child: Column(children: [
                  for (final n in _all) _sourceRow(l, n),
                ]),
              ),
              const SizedBox(height: 14),
              detailsHeading(context, l.mergeInto),
              const SizedBox(height: 6),
              DropdownButtonFormField<String?>(
                key: const ValueKey('merge-into'),
                initialValue: _into,
                isExpanded: true,
                decoration: const InputDecoration(
                    isDense: true, border: OutlineInputBorder()),
                items: [
                  DropdownMenuItem<String?>(
                      value: null, child: Text(l.mergeNewNotebook)),
                  for (final n in targets)
                    DropdownMenuItem<String?>(
                        value: n.id,
                        child: Text(n.title, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _into = v),
              ),
              if (_into == null) ...[
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('merge-name'),
                  controller: _name,
                  decoration: InputDecoration(
                      isDense: true,
                      border: const OutlineInputBorder(),
                      hintText: l.mergeNameHint),
                ),
              ],
              const SizedBox(height: 14),
              detailsHeading(context, l.mergeArrange),
              const SizedBox(height: 6),
              RadioGroup<bool>(
                groupValue: _asGroups,
                onChanged: (v) {
                  if (v != null) setState(() => _asGroups = v);
                },
                child: Column(children: [
                  ChoiceCard<bool>(
                    tileKey: const ValueKey('merge-as-groups'),
                    value: true,
                    selected: _asGroups,
                    title: l.mergeAsGroups,
                    line: l.mergeAsGroupsLine,
                  ),
                  ChoiceCard<bool>(
                    tileKey: const ValueKey('merge-loose'),
                    value: false,
                    selected: !_asGroups,
                    title: l.mergeLoose,
                    line: l.mergeLooseLine,
                  ),
                ]),
              ),
              if (cloud.isNotEmpty)
                _say(Icons.cloud_outlined,
                    l.mergeCloud(cloud.length, listIn(l, cloud)),
                    colour: context.surfaces.warning),
              if (names.isNotEmpty)
                _say(
                    Icons.info_outline,
                    l.mergeToBin(names.length, listIn(l, names),
                        app.recycleRetentionDays)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.commonCancel),
        ),
        FilledButton.icon(
          key: const ValueKey('merge-go'),
          onPressed: _canMerge ? _merge : null,
          icon: const Icon(Icons.merge_type, size: 18),
          label: Text(l.mergeButton),
        ),
      ],
    );
  }

  Widget _sourceRow(L l, NotebookRef n) {
    final s = context.surfaces;
    final why = whyNotMergeable(app, n.id);
    final isTarget = n.id == _into;
    final counts = app.notebookCounts(n.id);
    final detail = switch (why) {
      MergeRefusal.importing => l.mergeWhyImporting,
      MergeRefusal.readOnly => l.mergeWhyReadOnly,
      _ => isTarget
          ? l.mergeIntoThis
          : l.mergeCounts(counts.sections, counts.pages),
    };
    final cloud = app.cloudNameOf(n.id);
    final enabled = why == null && !isTarget;
    return CheckboxListTile(
      key: ValueKey('merge-from-${n.id}'),
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
      value: enabled && _ticked.contains(n.id),
      onChanged: enabled
          ? (v) => setState(() {
                v == true ? _ticked.add(n.id) : _ticked.remove(n.id);
              })
          : null,
      title: Text(n.title,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle:
          Text(detail, style: TextStyle(fontSize: 11, color: s.textSecondary)),
      secondary: cloud == null
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.cloud_outlined, size: 14, color: s.textSecondary),
              const SizedBox(width: 4),
              Text(cloud,
                  style: TextStyle(fontSize: 11, color: s.textSecondary)),
            ]),
    );
  }

  Widget _say(IconData icon, String text, {Color? colour}) {
    final s = context.surfaces;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: colour ?? s.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(fontSize: 12, color: s.textSecondary)),
        ),
      ]),
    );
  }

  // ── Merging ───────────────────────────────────────────────────────────

  Widget _merging(L l) {
    final s = context.surfaces;
    final p = _progress;
    final total = p?.total ?? 0;
    return AlertDialog(
      title: Text(l.mergeWorkingTitle(_targetTitle)),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(p?.notebook ?? '',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                  value: total == 0 ? null : p!.done / total),
            ),
            const SizedBox(height: 6),
            if (total > 0)
              Text(l.mergeWorkingLine(p!.done, total),
                  style: TextStyle(fontSize: 12, color: s.textSecondary)),
            _say(Icons.info_outline, l.mergeWorkingNote),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _cancel ? null : () => setState(() => _cancel = true),
          child: Text(l.commonCancel),
        ),
      ],
    );
  }

  // ── Done ──────────────────────────────────────────────────────────────

  Widget _done(L l) {
    final r = _outcome!;
    final days = app.recycleRetentionDays;
    final open =
        r.targetId != null && app.notebooks.any((n) => n.id == r.targetId);
    return AlertDialog(
      title: Text(r.merged.isEmpty && r.left.isEmpty
          ? l.mergeFailedTitle
          : l.mergeDoneTitle),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (r.merged.isNotEmpty) ...[
              _say(
                  Icons.check_circle_outline,
                  _asGroups
                      ? l.mergeDoneGroups(
                          r.merged.length, listIn(l, r.merged), _targetTitle)
                      : l.mergeDoneLoose(listIn(l, r.merged), _targetTitle),
                  colour: OnoteColors.success),
              _say(Icons.delete_outline, l.mergeDoneBin(r.merged.length, days)),
            ],
            if (r.left.isNotEmpty)
              _say(Icons.info_outline, l.mergeDoneLeft(listIn(l, r.left))),
            if (r.refusal == MergeRefusal.failed && r.problemNotebook != null)
              _say(Icons.warning_amber_rounded,
                  l.mergeDoneProblem(r.problemNotebook!),
                  colour: context.surfaces.warning),
            if (r.merged.isEmpty && r.left.isEmpty && r.cancelled)
              _say(Icons.info_outline, l.mergeCancelledNothing),
          ],
        ),
      ),
      actions: [
        if (open) ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.commonClose),
          ),
          FilledButton(
            key: const ValueKey('merge-open'),
            onPressed: _openTarget,
            child: Text(l.mergeOpen(_targetTitle)),
          ),
        ] else
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.commonClose),
          ),
      ],
    );
  }

  // ── Nothing merged ────────────────────────────────────────────────────

  Widget _failed(L l) {
    final r = _outcome!;
    final nb = r.problemNotebook ?? '';
    final page = r.problemNotebookId != null && r.problemPageId != null
        ? pageTitleIn(app, r.problemNotebookId!, r.problemPageId!)
        : '';
    final (main, hint) = switch (r.refusal) {
      MergeRefusal.unreadable => (
          l.mergeUnreadable(nb, page),
          l.mergeUnreadableHint(nb)
        ),
      MergeRefusal.noRoom => (
          l.mergeNoRoom(formatBytes(l, r.neededBytes)),
          null
        ),
      MergeRefusal.cannotMeasure => (l.mergeCannotMeasure, null),
      MergeRefusal.importing => (l.mergeImportingRefusal(nb), null),
      MergeRefusal.readOnly => (l.mergeReadOnlyRefusal(nb), null),
      MergeRefusal.failed => (l.mergeDoneProblem(nb), null),
      _ => (l.mergeCancelledNothing, null),
    };
    return AlertDialog(
      title: Text(l.mergeFailedTitle),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _say(Icons.warning_amber_rounded, main,
                colour: context.surfaces.warning),
            if (hint != null) _say(Icons.info_outline, hint),
          ],
        ),
      ),
      actions: [
        if (r.refusal == MergeRefusal.unreadable && r.problemPageId != null)
          TextButton(
            onPressed: _openProblemPage,
            child: Text(l.mergeOpenPage),
          ),
        FilledButton(
          key: const ValueKey('merge-back'),
          onPressed: () => setState(() => _step = _Step.choose),
          child: Text(l.commonBack),
        ),
      ],
    );
  }
}
