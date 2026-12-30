/// **Largest files**: what the notebook's files are, page by page, biggest
/// first (owner, 30 December 2026: *"almost 100 MB of files, but I have no idea
/// what comprises it"*; design board `history-size/largest-files-design`).
///
/// Reads only. A row is a page; a click opens it. Two groups hold what no page
/// shows: the recycle bin, and files nothing names. A drawing keeps every save,
/// so the earlier saves are listed on their own line rather than hidden in a
/// page's total.
library;

import 'package:flutter/material.dart';

import '../l10n/formats.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../store/largest_files.dart';
import '../store/space_scan.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';

enum _Show { all, drawings, pictures, files }

/// The colour of a kind of file: the bar's own colours (style guide §3.8), so
/// the list and the bar read as one thing.
Color spaceKindColor(BuildContext context, SpaceKind k) => switch (k) {
      SpaceKind.drawing => sectionColorIn(context, 'sky'),
      _ => sectionColorIn(context, 'fern'),
    };

/// Opens the list for [notebookId]. [rows] and [onOpenPage] are what the app
/// supplies; they are parameters so the window is drawn and tested without a
/// notebook.
Future<void> showLargestFiles(BuildContext context, AppState app,
        String notebookId) =>
    showLargestFilesWith(context,
        rows: app.largestFiles(notebookId),
        onOpenPage: (pageId) async {
          await app.selectNotebook(notebookId);
          await app.selectPage(pageId);
        });

Future<void> showLargestFilesWith(BuildContext context,
        {required Future<List<LargestRow>> rows,
        required Future<void> Function(String pageId) onOpenPage}) =>
    showOnoteDialog<void>(
      context: context,
      builder: (ctx) => _LargestFilesDialog(rows: rows, onOpenPage: onOpenPage),
    );

class _LargestFilesDialog extends StatefulWidget {
  const _LargestFilesDialog({required this.rows, required this.onOpenPage});
  final Future<List<LargestRow>> rows;
  final Future<void> Function(String pageId) onOpenPage;

  @override
  State<_LargestFilesDialog> createState() => _LargestFilesDialogState();
}

class _LargestFilesDialogState extends State<_LargestFilesDialog> {
  _Show _show = _Show.all;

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

  Widget _row(BuildContext context, LargestRow r, int biggest,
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
    ]);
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
          future: widget.rows,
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
                                  _row(context, rows[i], _bytesOf(rows.first),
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
