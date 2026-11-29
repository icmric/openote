/// **The export dialog** (v1.0.3 S12, drawn on the canvas as *Export*): one
/// dialog for a page, a section, a group or the whole notebook, opened from
/// the ribbon, every right-click menu in the navigator and the notebook
/// manager, with what you were pointing at already chosen.
///
/// Scope across the top; then three formats, PDF first and chosen, each with
/// one short line; the page-only formats under *More formats for one page*;
/// Print beside the buttons for a page or section. The work itself is
/// `export/export_request.dart`.
library;

import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../export/export_request.dart';
import '../export/md_common.dart';
import '../export/open_export.dart';
import '../export/pdf_export.dart';
import '../export/print_page.dart';
import '../export/save_where.dart';
import '../l10n/formats.dart';
import '../l10n/l10n.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'toast.dart';

/// Open the export dialog on [nodeId] (a page, section or group), or on the
/// page being looked at when null. [scope] picks the starting choice; it
/// follows the node's kind when not given.
Future<void> showExportDialog(BuildContext context, AppState app,
    {String? nodeId, ExportScope? scope}) async {
  final id = nodeId ?? app.pageId;
  final node = id == null ? null : app.nodes.where((n) => n.id == id).firstOrNull;
  final start = scope ??
      switch (node?.kind) {
        NodeKind.page => ExportScope.page,
        NodeKind.section => ExportScope.section,
        NodeKind.sectionGroup => ExportScope.group,
        null => ExportScope.notebook,
      };
  await showOnoteDialog<void>(
    context: context,
    builder: (_) => _ExportDialog(app: app, node: node, scope: start),
  );
}

/// Export a notebook that may not be the open one.
///
/// The export reads the notebook that is open, so another one is opened for
/// the length of the dialog and the person is put back where they were
/// afterwards (the notebook and the page): a visit, not a move (owner,
/// 25 Nov: it should not leave you in the other notebook).
Future<void> showExportDialogForNotebook(
    BuildContext context, AppState app, String notebookId) async {
  final cameFrom = app.notebookId;
  final cameTo = app.pageId;
  final visiting = notebookId != cameFrom;
  if (visiting) await app.selectNotebook(notebookId);
  if (!context.mounted) return;
  try {
    await showExportDialog(context, app, scope: ExportScope.notebook);
  } finally {
    if (visiting && cameFrom != null) {
      await app.selectNotebook(cameFrom);
      if (cameTo != null && app.node(cameTo) != null) {
        await app.selectPage(cameTo);
      }
    }
  }
}

/// The product's name, for the file chooser's type list: a name, not words.
const _openoteName = 'Openote';

/// The zip format's name in a file chooser, the same in every language.
const _zipName = 'zip';

/// Ask for an Openote file and open it as a new notebook, saying what
/// happened in words.
Future<void> openOpenoteCopyWithFeedback(
    ScaffoldMessengerState messenger, AppState app) async {
  final file = await openFile(acceptedTypeGroups: const [
    XTypeGroup(label: _openoteName, extensions: [openoteCopyExtension]),
  ]);
  if (file == null) return;
  await openOpenoteFileWithFeedback(messenger, app, file.path);
}

/// Open the Openote file at [path] as a new notebook, saying what happened.
/// What a double-click on one in the file manager ends in, too.
Future<void> openOpenoteFileWithFeedback(
    ScaffoldMessengerState messenger, AppState app, String path) async {
  final l = L.of(messenger.context);
  final arrived = await importOpenoteCopy(app, path);
  final title = app.notebooks
      .where((n) => n.id == arrived.notebookId)
      .firstOrNull
      ?.title;
  messenger.showToast(SnackBar(
    content: Text(switch (arrived.refusal) {
      null => l.copyArrived(title ?? ''),
      CopyRefusal.unreadable => l.copyUnreadable,
      CopyRefusal.newer => l.copyNewer,
      CopyRefusal.empty => l.copyEmpty,
    }),
    duration: const Duration(seconds: 6),
  ));
}

class _ExportDialog extends StatefulWidget {
  const _ExportDialog(
      {required this.app, required this.node, required this.scope});
  final AppState app;
  final TreeNode? node;
  final ExportScope scope;

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  AppState get app => widget.app;
  late ExportScope _scope = widget.scope == ExportScope.pageGroup
      ? ExportScope.page
      : widget.scope;
  late bool _wholeGroup = widget.scope == ExportScope.pageGroup;
  ExportFormat _format = ExportFormat.pdf;
  bool _more = false;

  /// Markdown as a folder of files rather than a zip.
  bool _asFolder = false;

  /// About how big the file will be, worked out in the background for the
  /// formats that carry the pictures; keyed by what it was worked out for, so
  /// a change of choice starts it again and an old answer is never shown.
  String? _sizeKey;
  Future<int?>? _size;

  /// (done, total) while writing; null at rest.
  (int, int)? _progress;
  bool _cancel = false;

  /// The page, section and group this dialog was opened on, as far as each
  /// exists: a page is in a section, which may be in a group.
  TreeNode? _of(NodeKind kind) {
    var cur = widget.node;
    final byId = {for (final n in app.nodes) n.id: n};
    while (cur != null) {
      if (cur.kind == kind) return cur;
      cur = byId[cur.parentId];
    }
    return null;
  }

  List<(ExportScope, String)> _scopes(L l) => [
        if (_of(NodeKind.page) != null) (ExportScope.page, l.expScopePage),
        if (_of(NodeKind.section) != null)
          (ExportScope.section, l.expScopeSection),
        if (_of(NodeKind.sectionGroup) != null)
          (ExportScope.group, l.expScopeGroup),
        (ExportScope.notebook, l.expScopeNotebook),
      ];

  ExportPlan get _plan {
    final scope = _scope == ExportScope.page && _wholeGroup
        ? ExportScope.pageGroup
        : _scope;
    final node = switch (_scope) {
      ExportScope.page || ExportScope.pageGroup => _of(NodeKind.page),
      ExportScope.section => _of(NodeKind.section),
      ExportScope.group => _of(NodeKind.sectionGroup),
      ExportScope.notebook => null,
    };
    return planExport(app, scope, node?.id);
  }

  /// The size of [plan] as a [_format] file, started once per choice.
  Future<int?> _sizeFor(ExportPlan plan) {
    final key = '${plan.scope.name}/${plan.title}/${plan.pages.length}/'
        '${_format.name}';
    if (key != _sizeKey || _size == null) {
      _sizeKey = key;
      _size = estimateExportBytes(app, plan, isStale: () => _sizeKey != key);
    }
    return _size!;
  }

  Future<void> _save() async {
    final l = L.of(context);
    final plan = _plan;
    if (plan.isEmpty) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ext = _format.extension;
    final folder = _format == ExportFormat.markdown && _asFolder;
    String dest;
    if (folder) {
      // A folder of files: pick where, and it is made there under the
      // notebook's name, or the next free one. Never written into one that
      // is already there.
      final parent = await chooseExportFolder(confirmButtonText: l.expSave);
      if (parent == null || !mounted) return;
      final base = safeFilename(plan.title, fallback: 'openote');
      dest = p.join(parent, base);
      for (var n = 2; Directory(dest).existsSync(); n++) {
        dest = p.join(parent, '$base ($n)');
      }
    } else {
      final spot = await chooseSaveLocation(
        suggestedName: '${safeFilename(plan.title, fallback: 'openote')}.$ext',
        acceptedTypeGroups: [
          XTypeGroup(
              label: switch (_format) {
                ExportFormat.pdf => l.expPdf,
                ExportFormat.markdown => _zipName,
                ExportFormat.openote => l.expOpenote,
              },
              extensions: [ext])
        ],
      );
      if (spot == null || !mounted) return;
      dest = spot.path;
      if (!dest.toLowerCase().endsWith('.$ext')) dest = '$dest.$ext';
    }
    setState(() {
      _progress = (0, plan.pages.length);
      _cancel = false;
    });
    try {
      final out = await runExport(app, plan, _format, dest,
          asFolder: folder,
          onProgress: (done, total) {
            if (mounted) setState(() => _progress = (done, total));
          },
          isCancelled: () => _cancel);
      if (!mounted) return;
      if (out.cancelled) {
        setState(() => _progress = null);
        return;
      }
      final shown = await finishSave(out.path);
      if (mounted) Navigator.of(context).pop();
      if (shown == null) return;
      final lines = [
        l.barExportedTo(shown),
        if (out.locked > 0) l.expLockedOut(out.locked),
        if (out.missingFiles > 0) l.expMissing,
        if (out.pictured > 0) l.expPagesPictured(out.pictured),
        if (out.notExported > 0) l.expPagesNotExported(out.notExported),
      ];
      messenger?.showToast(SnackBar(
        content: Text(lines.join('\n')),
        duration: Duration(seconds: lines.length > 1 ? 8 : 4),
      ));
    } catch (e) {
      if (mounted) setState(() => _progress = null);
      messenger?.showToast(SnackBar(
        content: Text(l.barSaveFailed('$e')),
        duration: const Duration(seconds: 6),
      ));
    }
  }

  /// One of the page-only formats from before, on the page this dialog is
  /// on. Each saves through its own Save dialog, as it always did.
  Future<void> _single(Future<String?> Function(AppState) run) async {
    final l = L.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final page = _of(NodeKind.page);
    if (page == null) return;
    Navigator.of(context).pop();
    final cameFrom = app.pageId;
    try {
      if (app.pageId != page.id) await app.selectPage(page.id);
      final path = await run(app);
      if (path != null) {
        messenger?.showToast(SnackBar(content: Text(l.barExportedTo(path))));
      }
    } catch (e) {
      messenger?.showToast(SnackBar(
        content: Text(l.barSaveFailed('$e')),
        duration: const Duration(seconds: 6),
      ));
    } finally {
      // A visit, not a move: come back to the page you were on.
      if (cameFrom != null && app.pageId != cameFrom) {
        await app.selectPage(cameFrom);
      }
    }
  }

  Future<void> _print() async {
    final page = _of(NodeKind.page);
    final section = _of(NodeKind.section);
    Navigator.of(context).pop();
    if (_scope == ExportScope.section && section != null) {
      await printSection(app, section.id);
    } else if (page != null) {
      final cameFrom = app.pageId;
      if (app.pageId != page.id) await app.selectPage(page.id);
      await printCurrentPage(app);
      if (cameFrom != null && app.pageId != cameFrom) {
        await app.selectPage(cameFrom);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final plan = _plan;
    final busy = _progress != null;
    final page = _of(NodeKind.page);
    final group = page == null ? null : pageGroupOf(app, page.id);
    final notebook = app.notebooks
            .where((n) => n.id == app.notebookId)
            .firstOrNull
            ?.title ??
        '';
    final formats = [
      (ExportFormat.pdf, l.expPdf, l.expPdfLine),
      (ExportFormat.markdown, l.expMd, l.expMdLine),
      (ExportFormat.openote, l.expOpenote, l.expOpenoteLine),
    ];
    return AlertDialog(
      title: Text(l.expTitle),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<ExportScope>(
                key: const ValueKey('export-scope'),
                showSelectedIcon: false,
                segments: [
                  for (final (sc, name) in _scopes(l))
                    ButtonSegment(value: sc, label: Text(name)),
                ],
                selected: {_scope},
                onSelectionChanged: busy
                    ? null
                    : (v) => setState(() => _scope = v.first),
              ),
              const SizedBox(height: 10),
              // What it is: the name, and how many pages.
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(
                  color: s.chrome2,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: s.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(
                        [
                          l.expPages(plan.pages.length),
                          if (_scope != ExportScope.notebook) notebook,
                        ].join(' · '),
                        overflow: TextOverflow.ellipsis,
                        style:
                            TextStyle(fontSize: 11, color: s.textSecondary)),
                  ],
                ),
              ),
              // A page with subpages, or one of them: the whole group, as
              // one (owner, 25 Nov).
              if (_scope == ExportScope.page && group != null)
                CheckboxListTile(
                  key: const ValueKey('export-whole-group'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _wholeGroup,
                  onChanged: busy
                      ? null
                      : (v) => setState(() => _wholeGroup = v ?? false),
                  title: Text(l.expWholePageGroup(group.length),
                      style: const TextStyle(fontSize: 13)),
                ),
              const SizedBox(height: 8),
              Text(l.expNow,
                  style: TextStyle(fontSize: 12, color: s.textSecondary)),
              const SizedBox(height: 6),
              RadioGroup<ExportFormat>(
                groupValue: _format,
                onChanged: (v) {
                  if (!busy && v != null) setState(() => _format = v);
                },
                child: Column(children: [
                  for (final (f, name, line) in formats)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: _format == f
                            ? scheme.primary.withValues(alpha: .10)
                            : Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                              color: _format == f ? scheme.primary : s.border),
                        ),
                        child: RadioListTile<ExportFormat>(
                          key: ValueKey('export-format-${f.name}'),
                          value: f,
                          dense: true,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          title: Text(name,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600)),
                          subtitle: Text(line,
                              style: TextStyle(
                                  fontSize: 11, color: s.textSecondary)),
                        ),
                      ),
                    ),
                ]),
              ),
              if (_format == ExportFormat.markdown)
                CheckboxListTile(
                  key: const ValueKey('export-md-folder'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _asFolder,
                  onChanged: busy
                      ? null
                      : (v) => setState(() => _asFolder = v ?? false),
                  title: Text(l.expMdFolder,
                      style: const TextStyle(fontSize: 13)),
                ),
              // How big it will be, for the formats that carry the pictures.
              // The line's place is kept while it is worked out, so nothing
              // below it jumps when the figure arrives.
              if (_format != ExportFormat.pdf && !plan.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 2),
                  child: FutureBuilder<int?>(
                    future: _sizeFor(plan),
                    builder: (_, snap) => Text(
                        snap.data == null
                            ? l.syncMeasuring
                            : l.expSizeAbout(formatBytes(l, snap.data!)),
                        key: const ValueKey('export-size'),
                        style:
                            TextStyle(fontSize: 11, color: s.textSecondary)),
                  ),
                ),
              if (plan.locked > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(children: [
                    Icon(Icons.lock_outline, size: 14, color: s.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(l.expLockedOut(plan.locked),
                          style: TextStyle(
                              fontSize: 11, color: s.textSecondary)),
                    ),
                  ]),
                ),
              if (plan.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(l.expNothing,
                      style: const TextStyle(
                          fontSize: 12, color: OnoteColors.danger)),
                ),
              if (_scope == ExportScope.page && page != null) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: busy ? null : () => setState(() => _more = !_more),
                    icon: AnimatedRotation(
                      turns: _more ? .25 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(Icons.chevron_right, size: 18),
                    ),
                    label: Text(l.expMore),
                  ),
                ),
                if (_more)
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Wrap(spacing: 6, runSpacing: 6, children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.image_outlined, size: 16),
                        label: Text(l.barExportPdfPicture),
                        onPressed: busy ? null : () => _single(exportPagePdf),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.hub_outlined, size: 16),
                        label: Text(l.barExportCanvas),
                        onPressed:
                            busy ? null : () => _single(exportPageJsonCanvas),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.gesture, size: 16),
                        label: Text(l.barExportInk),
                        onPressed: busy ? null : () => _single(exportPageInkML),
                      ),
                    ]),
                  ),
              ],
              if (_progress case (final done, final total)?) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                    value: total == 0 ? null : done / total),
                const SizedBox(height: 4),
                Text(l.expWorking(done, total),
                    style: TextStyle(fontSize: 11, color: s.textSecondary)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (!busy &&
            (_scope == ExportScope.page || _scope == ExportScope.section))
          TextButton.icon(
            icon: const Icon(Icons.print_outlined, size: 16),
            label: Text(l.barExportPrint),
            onPressed: _print,
          ),
        TextButton(
          onPressed: busy
              ? () => _cancel = true
              : () => Navigator.of(context).pop(),
          child: Text(l.commonCancel),
        ),
        FilledButton.icon(
          key: const ValueKey('export-save'),
          icon: const Icon(Icons.ios_share_outlined, size: 16),
          label: Text(l.expSave),
          onPressed: busy || plan.isEmpty ? null : _save,
        ),
      ],
    );
  }
}
