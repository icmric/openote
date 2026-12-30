/// **Largest files**: what the notebook's files are, page by page, biggest
/// first (owner, 30 December 2026: *"almost 100 MB of files, but I have no idea
/// what comprises it"*; design board `history-size/largest-files-design`).
///
/// Reads only. A row is a page; a click opens it. Two groups hold what no page
/// shows: the recycle bin, and files nothing names. A drawing keeps every save,
/// so the earlier saves are listed on their own line rather than hidden in a
/// page's total.
library;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';

import '../l10n/formats.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import 'icon_tap.dart';
import '../store/largest_files.dart';
import '../store/space_scan.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'sidebar.dart' show showRecycleBin;

enum _Show { all, drawings, pictures, files }

/// The colour of a kind of file: the bar's own colours (style guide §3.8), so
/// the list and the bar read as one thing.
Color spaceKindColor(BuildContext context, SpaceKind k) => switch (k) {
      SpaceKind.drawing => sectionColorIn(context, 'sky'),
      _ => sectionColorIn(context, 'fern'),
    };

/// What the list can do to the notebook. Absent in a harness that only draws.
class LargestFilesHooks {
  const LargestFilesHooks({
    required this.canDelete,
    required this.shared,
    required this.onServer,
    required this.plan,
    required this.run,
    required this.earlierSaves,
    this.onGoTo,
    this.onOpenBin,
  });

  /// False on a notebook this person may only read.
  final bool canDelete;

  /// The notebook is shared: a delete goes for everyone.
  final bool shared;

  /// The notebook syncs through a server, which keeps its own copy for now.
  final bool onServer;

  final FileDeletePlan Function(Map<String, int> sizes) plan;
  final Future<FileDeleteResult> Function(Map<String, int> sizes) run;
  final Future<Map<String, int>> Function() earlierSaves;

  /// Take the person to a page, and to one box on it when that is known.
  final Future<void> Function(String pageId, String? blockId)? onGoTo;

  /// Open the recycle bin.
  final Future<void> Function()? onOpenBin;
}

/// Opens the list for [notebookId]. [load] and [onOpenPage] are what the app
/// supplies; they are parameters so the window is drawn and tested without a
/// notebook.
Future<void> showLargestFiles(
        BuildContext context, AppState app, String notebookId) =>
    showLargestFilesWith(context,
        load: () => app.largestFiles(notebookId),
        onOpenPage: (pageId) async {
          await app.selectNotebook(notebookId);
          await app.selectPage(pageId);
        },
        hooks: LargestFilesHooks(
          canDelete: !app.notebookIsReadOnly(notebookId),
          shared: app.notebookIsShared(notebookId),
          onServer: app.storedFilesOnServer(notebookId),
          plan: (sizes) => app.planFileDelete(notebookId, sizes),
          run: (sizes) => app.deleteStoredFiles(notebookId, sizes),
          earlierSaves: () => app.deletableEarlierSaves(notebookId),
          onGoTo: (pageId, blockId) async {
            await app.selectNotebook(notebookId);
            await app.selectPage(pageId);
            if (blockId != null) {
              // The page may still be loading: wait for the box, then select it
              // so it is ready to move or delete.
              for (var i = 0; i < 40; i++) {
                if (app.blocks.any((b) => b.id == blockId)) break;
                await Future<void>.delayed(const Duration(milliseconds: 50));
              }
              app.jumpToBlock(blockId, smooth: true);
            }
          },
          onOpenBin: () async {
            await app.selectNotebook(notebookId);
            if (context.mounted) await showRecycleBin(context, app);
          },
        ));

Future<void> showLargestFilesWith(BuildContext context,
        {required Future<List<LargestRow>> Function() load,
        required Future<void> Function(String pageId) onOpenPage,
        LargestFilesHooks? hooks,
        @visibleForTesting bool Function(LargestRow)? startOpen}) =>
    showOnoteDialog<void>(
      context: context,
      builder: (ctx) => _LargestFilesDialog(
          load: load, onOpenPage: onOpenPage, hooks: hooks, startOpen: startOpen),
    );

class _LargestFilesDialog extends StatefulWidget {
  const _LargestFilesDialog(
      {required this.load,
      required this.onOpenPage,
      this.hooks,
      this.startOpen});
  final bool Function(LargestRow)? startOpen;
  final Future<List<LargestRow>> Function() load;
  final Future<void> Function(String pageId) onOpenPage;
  final LargestFilesHooks? hooks;

  @override
  State<_LargestFilesDialog> createState() => _LargestFilesDialogState();
}

class _LargestFilesDialogState extends State<_LargestFilesDialog> {
  _Show _show = _Show.all;
  late Future<List<LargestRow>> _rows = widget.load();

  @override
  void initState() {
    super.initState();
    final open = widget.startOpen;
    if (open != null) {
      _rows.then((rows) {
        if (!mounted) return;
        setState(() => _expanded.addAll(
            [for (var i = 0; i < rows.length; i++) if (open(rows[i])) i]));
      });
    }
  }
  final Set<int> _expanded = {};
  bool _busy = false;
  String? _said;

  /// The bytes of [r] this filter shows.
  int _bytesOf(LargestRow r) => switch (_show) {
        _Show.all => r.bytes,
        _Show.drawings => r.bytesByKind[SpaceKind.drawing] ?? 0,
        _Show.pictures => r.bytesByKind[SpaceKind.picture] ?? 0,
        _Show.files => (r.bytesByKind[SpaceKind.pdf] ?? 0) +
            (r.bytesByKind[SpaceKind.other] ?? 0),
      };

  Future<void> _open(LargestRow r) async {
    final id = r.pageId;
    if (id == null) return;
    Navigator.pop(context);
    await widget.onOpenPage(id);
  }

  String _what(L l, LargestRow r) {
    int n(SpaceKind k) => r.countByKind[k] ?? 0;
    final parts = [
      if (n(SpaceKind.drawing) > 0)
        (r.group == LargestGroup.earlierDrawings
            ? l.lfSaves(n(SpaceKind.drawing))
            : l.lfDrawingSaves(n(SpaceKind.drawing))),
      if (n(SpaceKind.picture) > 0) l.lfPictureCount(n(SpaceKind.picture)),
      if (n(SpaceKind.pdf) > 0) l.lfPdfCount(n(SpaceKind.pdf)),
      if (n(SpaceKind.other) > 0) l.lfFileCount(n(SpaceKind.other)),
    ];
    return parts.join(', ');
  }

  Widget _row(BuildContext context, LargestRow r, int biggest, int index,
      {bool first = false}) {
    final l = L.of(context);
    final s = context.surfaces;
    final bytes = _bytesOf(r);
    final title = switch (r.group) {
      LargestGroup.page => r.title.isEmpty ? l.defaultPageName : r.title,
      LargestGroup.recycleBin => l.lfBin,
      LargestGroup.earlierDrawings => l.lfEarlier,
      LargestGroup.unused => l.lfUnused,
    };
    final second = switch (r.group) {
      LargestGroup.page => [
          if (r.section.isNotEmpty) r.section,
          _what(l, r),
        ].join(' · '),
      LargestGroup.recycleBin => [l.lfBinPages(r.pages), _what(l, r)].join(' · '),
      LargestGroup.earlierDrawings => l.lfEarlierNote,
      LargestGroup.unused => l.lfUnusedNote,
    };
    final icon = switch (r.group) {
      LargestGroup.page => (r.bytesByKind[SpaceKind.drawing] ?? 0) * 2 > r.bytes
          ? Icons.draw_outlined
          : (r.bytesByKind[SpaceKind.pdf] ?? 0) * 2 > r.bytes
              ? Icons.picture_as_pdf_outlined
              : Icons.image_outlined,
      LargestGroup.recycleBin => Icons.delete_outline,
      LargestGroup.earlierDrawings => Icons.history,
      LargestGroup.unused => Icons.link_off,
    };
    final clickable = r.group == LargestGroup.page;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(children: [
        Icon(icon, size: OnoteIcon.md, color: s.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.uiStrong),
                Text(second,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.caption.copyWith(color: s.textSecondary)),
              ]),
        ),
        const SizedBox(width: 10),
        SizedBox(width: 110, child: _miniBar(context, r, bytes, biggest)),
        SizedBox(
          width: 76,
          child: Text(formatBytes(l, bytes),
              textAlign: TextAlign.end, style: OnoteType.small),
        ),
        SizedBox(width: 40, child: _trailing(context, r, index)),
      ]),
    );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (!first) Divider(height: 1, color: s.border),
      clickable
          ? InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              onTap: () => _open(r),
              child: row)
          : row,
      if (_expanded.contains(index)) ..._fileLines(context, r),
    ]);
  }

  /// The files a row can delete: not drawings a page still shows, and nothing
  /// in the recycle bin (empty it, or restore the page, first).
  List<BlobEntry> _deletable(LargestRow r) => switch (r.group) {
        LargestGroup.page || LargestGroup.unused => [
            for (final f in r.files)
              if (f.kind != SpaceKind.drawing) f
          ],
        _ => const [],
      };

  /// Whether a row opens out into lines of its own.
  bool _hasFold(LargestRow r) => switch (r.group) {
        LargestGroup.page => r.files.isNotEmpty,
        LargestGroup.recycleBin => r.binPages.isNotEmpty,
        LargestGroup.unused => _deletable(r).isNotEmpty,
        LargestGroup.earlierDrawings => false,
      };

  Widget _trailing(BuildContext context, LargestRow r, int index) {
    final l = L.of(context);
    if (widget.hooks == null) return const SizedBox.shrink();
    if (r.group == LargestGroup.earlierDrawings) {
      return IconTap(
          icon: Icons.delete_outline,
          label: l.lfDelete,
          color: context.surfaces.danger,
          onPressed: _busy || !widget.hooks!.canDelete ? null : _deleteEarlier);
    }
    if (!_hasFold(r)) return const SizedBox.shrink();
    final open = _expanded.contains(index);
    return IconTap(
        icon: open ? Icons.expand_less : Icons.expand_more,
        label: open ? l.lfHideFiles : l.lfShowFiles,
        onPressed: () =>
            setState(() => open ? _expanded.remove(index) : _expanded.add(index)));
  }

  IconData _kindIcon(SpaceKind k) => switch (k) {
        SpaceKind.pdf => Icons.picture_as_pdf_outlined,
        SpaceKind.picture => Icons.image_outlined,
        SpaceKind.drawing => Icons.draw_outlined,
        SpaceKind.other => Icons.insert_drive_file_outlined,
      };

  /// One line under a row: icon, name, size, then what can be done.
  Widget _line(BuildContext context,
      {required IconData icon,
      required String name,
      required int bytes,
      required List<Widget> actions}) {
    final l = L.of(context);
    final s = context.surfaces;
    return Container(
      color: s.textPrimary.withValues(alpha: .04),
      padding: const EdgeInsets.fromLTRB(44, 4, 12, 4),
      child: Row(children: [
        Icon(icon, size: OnoteIcon.sm, color: s.textSecondary),
        const SizedBox(width: 8),
        Expanded(
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: OnoteType.small)),
        Text(formatBytes(l, bytes),
            style: OnoteType.small.copyWith(color: s.textSecondary)),
        const SizedBox(width: 12),
        ...actions,
      ]),
    );
  }

  /// The lines under a row, each with something the person can do.
  List<Widget> _fileLines(BuildContext context, LargestRow r) {
    final l = L.of(context);
    final s = context.surfaces;
    final hooks = widget.hooks!;
    Widget goTo(String? page, String? box) => TextButton(
        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
        onPressed: page == null || hooks.onGoTo == null
            ? null
            : () async {
                final go = hooks.onGoTo!;
                Navigator.pop(context);
                await go(page, box);
              },
        child: Text(l.lfGoTo));
    Widget delete(VoidCallback? onTap) => OutlinedButton(
        style: OutlinedButton.styleFrom(
            foregroundColor: s.danger, visualDensity: VisualDensity.compact),
        onPressed: _busy || !hooks.canDelete ? null : onTap,
        child: Text(l.lfDelete));
    String name(SpaceKind k) => switch (k) {
          SpaceKind.pdf => l.lfOnePdf,
          SpaceKind.picture => l.lfOnePicture,
          SpaceKind.drawing => l.lfOneDrawing,
          SpaceKind.other => l.lfOneFile,
        };

    switch (r.group) {
      case LargestGroup.page:
        final earlier = {for (final e in r.earlierHere) e.hash};
        return [
          for (final f in r.files)
            if (!earlier.contains(f.hash))
              _line(context,
                  icon: _kindIcon(f.kind),
                  name: name(f.kind),
                  bytes: f.bytes,
                  actions: [
                    goTo(r.pageId, r.boxOf[f.hash]),
                    // A drawing a page shows is the page's own ink: erasing it
                    // is done on the page.
                    if (f.kind != SpaceKind.drawing) ...[
                      const SizedBox(width: 8),
                      delete(() => _deleteOne(f)),
                    ],
                  ]),
          if (earlier.isNotEmpty)
            _line(context,
                icon: Icons.history,
                name: l.lfEarlierThis,
                bytes: r.earlierHere.fold(0, (a, e) => a + e.bytes),
                actions: [delete(() => _deleteEarlierOf(r))]),
        ];
      case LargestGroup.recycleBin:
        return [
          for (final b in r.binPages)
            _line(context,
                icon: Icons.delete_outline,
                name: b.title.isEmpty ? l.defaultPageName : b.title,
                bytes: b.bytes,
                actions: [
                  TextButton(
                      style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact),
                      onPressed: hooks.onOpenBin == null
                          ? null
                          : () async {
                              final open = hooks.onOpenBin!;
                              Navigator.pop(context);
                              await open();
                            },
                      child: Text(l.lfOpenBin)),
                ]),
        ];
      case LargestGroup.unused:
        return [
          for (final f in _deletable(r))
            _line(context,
                icon: _kindIcon(f.kind),
                name: name(f.kind),
                bytes: f.bytes,
                actions: [delete(() => _deleteOne(f))]),
        ];
      case LargestGroup.earlierDrawings:
        return const [];
    }
  }

  /// What every question adds about who else loses the file.
  String _where(L l) => [
        if (widget.hooks!.shared) l.lfDeleteShared,
        if (widget.hooks!.onServer) l.lfDeleteServer,
      ].join(' ');

  Future<void> _deleteOne(BlobEntry f) async {
    final l = L.of(context);
    final hooks = widget.hooks!;
    final plan = hooks.plan({f.hash: f.bytes});
    if (plan.isEmpty) {
      setState(() => _said = l.lfDeleteRefused);
      return;
    }
    final body = [
      l.lfDeleteWhat(formatBytes(l, plan.bytes)),
      if (plan.pages > 0) l.lfDeleteFromPages(plan.pages, plan.pageNames.join(', ')),
      l.lfDeleteHistory,
      _where(l),
      l.lfDeleteNoUndo,
    ].where((x) => x.isNotEmpty).join(' ');
    final ok = await confirmAction(context,
        title: l.lfDeleteTitle, body: body, confirm: l.lfDelete, danger: true);
    if (!ok || !mounted) return;
    await _run({f.hash: f.bytes});
  }

  /// Delete one page's earlier saves (the ones old enough, see
  /// [hooks.earlierSaves]).
  Future<void> _deleteEarlierOf(LargestRow r) async {
    final l = L.of(context);
    final hooks = widget.hooks!;
    setState(() => _busy = true);
    final all = await hooks.earlierSaves();
    if (!mounted) return;
    setState(() => _busy = false);
    final mine = {
      for (final e in r.earlierHere)
        if (all.containsKey(e.hash)) e.hash: all[e.hash]!
    };
    if (mine.isEmpty) {
      setState(() => _said = l.lfEarlierNone);
      return;
    }
    final size = mine.values.fold(0, (a, b) => a + b);
    final body = [
      l.lfEarlierPageBody(formatBytes(l, size)),
      _where(l),
      l.lfDeleteNoUndo,
    ].where((x) => x.isNotEmpty).join(' ');
    final ok = await confirmAction(context,
        title: l.lfEarlierTitle, body: body, confirm: l.lfDelete, danger: true);
    if (!ok || !mounted) return;
    await _run(mine);
  }

  Future<void> _deleteEarlier() async {
    final l = L.of(context);
    final hooks = widget.hooks!;
    setState(() => _busy = true);
    final sizes = await hooks.earlierSaves();
    if (!mounted) return;
    setState(() => _busy = false);
    if (sizes.isEmpty) {
      setState(() => _said = l.lfEarlierNone);
      return;
    }
    final size = sizes.values.fold(0, (a, b) => a + b);
    final body = [
      l.lfEarlierBody(formatBytes(l, size)),
      _where(l),
      l.lfDeleteNoUndo,
    ].where((x) => x.isNotEmpty).join(' ');
    final ok = await confirmAction(context,
        title: l.lfEarlierTitle, body: body, confirm: l.lfDelete, danger: true);
    if (!ok || !mounted) return;
    await _run(sizes);
  }

  Future<void> _run(Map<String, int> sizes) async {
    final l = L.of(context);
    setState(() {
      _busy = true;
      _said = null;
    });
    final r = await widget.hooks!.run(sizes);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _said = r.deleted == 0
          ? l.lfDeleteNothing
          : r.stuck > 0
              ? l.lfDeletedStuck(formatBytes(l, r.freed))
              : l.lfDeleted(formatBytes(l, r.freed));
      _rows = widget.load();
      _expanded.clear();
    });
  }

  /// The row's kinds side by side, in the bar's colours. The track is grey,
  /// the parts never are (style guide §3.8).
  Widget _miniBar(BuildContext context, LargestRow r, int shown, int biggest) {
    final s = context.surfaces;
    final parts = <(Color, int)>[
      (spaceKindColor(context, SpaceKind.drawing),
          _show == _Show.all || _show == _Show.drawings
              ? r.bytesByKind[SpaceKind.drawing] ?? 0
              : 0),
      (spaceKindColor(context, SpaceKind.picture),
          _show == _Show.all || _show == _Show.pictures
              ? r.bytesByKind[SpaceKind.picture] ?? 0
              : 0),
      (spaceKindColor(context, SpaceKind.pdf),
          _show == _Show.all || _show == _Show.files
              ? (r.bytesByKind[SpaceKind.pdf] ?? 0) +
                  (r.bytesByKind[SpaceKind.other] ?? 0)
              : 0),
    ].where((x) => x.$2 > 0).toList();
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Container(
        height: 6,
        color: s.border,
        alignment: Alignment.centerLeft,
        // As long as it is big beside the biggest row, in the kinds' colours.
        child: FractionallySizedBox(
          widthFactor: biggest <= 0 ? 0 : (shown / biggest).clamp(0.04, 1.0),
          // Stretch: a ColoredBox with no child is 0 px high in a centred Row.
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final x in parts)
              Expanded(
                  flex: x.$2.clamp(1, 1 << 30), child: ColoredBox(color: x.$1)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    return AlertDialog(
      title: Text(l.lfTitle),
      content: SizedBox(
        width: 560,
        child: FutureBuilder<List<LargestRow>>(
          future: _rows,
          builder: (_, snap) {
            final all = snap.data;
            if (all == null) {
              return Text(l.syncMeasuring,
                  style: OnoteType.small.copyWith(color: s.textSecondary));
            }
            final rows = [
              for (final r in all)
                if (_bytesOf(r) > 0) r
            ]..sort((a, b) => _bytesOf(b).compareTo(_bytesOf(a)));
            final total = rows.fold<int>(0, (a, r) => a + _bytesOf(r));
            return ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 460),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      SegmentedButton<_Show>(
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: WidgetStatePropertyAll(OnoteType.caption),
                        ),
                        segments: [
                          ButtonSegment(
                              value: _Show.all, label: Text(l.lfAll)),
                          ButtonSegment(
                              value: _Show.drawings,
                              label: Text(l.lfDrawings)),
                          ButtonSegment(
                              value: _Show.pictures,
                              label: Text(l.lfPictures)),
                          ButtonSegment(
                              value: _Show.files, label: Text(l.lfFiles)),
                        ],
                        selected: {_show},
                        onSelectionChanged: (v) =>
                            setState(() => _show = v.first),
                      ),
                      const Spacer(),
                      Text(l.lfTotal(formatBytes(l, total)),
                          style: OnoteType.caption
                              .copyWith(color: s.textSecondary)),
                    ]),
                    if (_said != null) ...[
                      const SizedBox(height: 8),
                      Text(_said!,
                          style: OnoteType.small
                              .copyWith(color: s.textSecondary)),
                    ],
                    const SizedBox(height: 10),
                    if (rows.isEmpty)
                      Text(l.lfEmpty,
                          style: OnoteType.small
                              .copyWith(color: s.textSecondary))
                    else
                      Flexible(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                              border: Border.all(color: s.border),
                              borderRadius: BorderRadius.circular(8)),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ListView(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              children: [
                                for (var i = 0; i < rows.length; i++)
                                  _row(context, rows[i], _bytesOf(rows.first), i,
                                      first: i == 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ]),
            );
          },
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonClose)),
      ],
    );
  }
}
