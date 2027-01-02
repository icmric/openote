import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../core/capabilities.dart';
import '../export/import_job.dart';
import '../export/md_import.dart';
import '../export/onenote_import.dart';
import '../l10n/formats.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart' show importArrivalIn;
import '../model/models.dart';
import '../state/app_state.dart';
import '../sync/cloud_folders.dart';
import '../theme/onote_theme.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'export_dialog.dart' show openOpenoteCopyWithFeedback;
import 'join_git_dialog.dart';
import 'join_server_dialog.dart';
import 'server_add_menu.dart' show showRecoverChoiceDialog;
import 'setup_server_dialog.dart';
import 'notebook_details.dart';
import 'onenote_cloud_dialog.dart';
import 'icon_tap.dart';
import 'item_marks.dart';
import 'onote_dialog.dart';
import 'route_card.dart';
import 'backups_dialog.dart' show showRestoreBackup;
import 'open_notebook.dart';
import 'new_notebook_dialog.dart';
import 'sidebar.dart' show showRecycleBin;
import 'toast.dart';

/// The notebook manager (v1.0.3, S10): every notebook on the left, the chosen
/// one's details on the right.
///
/// **Why list and details.** Starting to sync a notebook, and changing
/// anything about one, used to be spread over the row's icons, a separate Sync
/// dialog that only knew the open notebook, and the notebook bar's menu; the
/// foot was six buttons. Now one list, one details pane for whichever notebook
/// is chosen, and a quiet foot.
///
/// **Narrow windows** (below [notebookManagerSideBySide]) show one pane at a
/// time: the list, and a tap opens the details with a back arrow. Back, the
/// system back button and Esc return to the list; Esc on the list closes it.
/// Same panes, same words, one set of code.
Future<void> showNotebookManager(BuildContext context, AppState app,
    {String? focusId}) async {
  // The window opens first. Clearing out what has outlived the recycle bin is
  // disk work, and it used to run before anything appeared; it now runs behind
  // the open window and the list updates when it finishes.
  final shown = showOnoteDialog<void>(
    context: context,
    builder: (_) => _NotebookManager(app: app, focusId: focusId),
  );
  unawaited(app.purgeExpiredTrash().catchError((Object _) {}));
  await shown;
}

/// The dialog width at which list and details sit side by side.
const notebookManagerSideBySide = 620.0;

/// How tall the manager may grow in a window [windowHeight] tall: most of it,
/// and never so little that a group cannot be read without scrolling.
@visibleForTesting
double notebookManagerHeight(double windowHeight) =>
    (windowHeight * 0.85 - 60).clamp(320.0, 760.0).toDouble();

/// Folders a person has unticked in *Where Openote looks for notebooks*.
const _lookSkipKey = 'nbLookSkip';

class _NotebookManager extends StatefulWidget {
  const _NotebookManager({required this.app, this.focusId});
  final AppState app;
  final String? focusId;

  @override
  State<_NotebookManager> createState() => _NotebookManagerState();
}

/// A notebook in a cloud folder that this computer has not opened.
typedef _Found = ({String name, String path, CloudFolder folder});

class _NotebookManagerState extends State<_NotebookManager> {
  AppState get app => widget.app;

  /// The notebook whose details are shown.
  late String? _sel = widget.focusId ?? app.notebookId;

  /// On a narrow window: whether the details are showing instead of the list.
  late bool _drilled = widget.focusId != null;

  /// Notebooks found in cloud folders, or null while still looking.
  List<_Found>? _found;
  String? _opening;

  @override
  void initState() {
    super.initState();
    // After the first frame, so opening the manager never waits on a folder
    // listing; a folder that cannot be read is skipped, and if looking fails
    // the section is simply absent (fail safe: v1.0.2 bug 5).
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  List<CloudFolder> _allRoots() {
    final out = <CloudFolder>[];
    for (final f in [...detectCloudFolders(), ...app.syncRoots]) {
      if (out.any((o) => p.equals(o.path, f.path))) continue;
      out.add(f);
    }
    return out;
  }

  Set<String> get _skipped =>
      {...((app.settingValue(_lookSkipKey) as List?) ?? const []).whereType<String>()};

  /// Looks through the cloud folders for notebooks that are not on this
  /// device. Reading folders is disk work, and on a cloud drive it can be
  /// slow, so it runs off the window's thread and the list fills in when it
  /// is done; the manager is already open and usable meanwhile.
  Future<void> _look() async {
    if (!mounted) return;
    List<_Found> found;
    try {
      final skip = _skipped;
      final roots =
          _allRoots().where((f) => !skip.contains(f.path)).toList();
      final mine = {
        for (final n in app.notebooks) ...[
          p.normalize(n.file),
          p.normalize(n.logDirPath),
        ]
      };
      final all = await findExistingNotebooksOffThread(searchIn: roots);
      found = all
          .where((f) => !mine.contains(p.normalize(f.path)) &&
              !mine.contains(p.normalize('${p.withoutExtension(f.path)}.onotebook')))
          .toList();
    } catch (_) {
      found = const [];
    }
    if (!mounted) return;
    setState(() => _found = found);
  }

  void _select(String id) => setState(() {
        _sel = id;
        _drilled = true;
      });

  Future<void> _openFound(_Found f) async {
    setState(() => _opening = f.path);
    final messenger = ScaffoldMessenger.of(context);
    final l = L.of(context);
    try {
      await app.openExistingNotebook(f.path);
      if (!mounted) return;
      setState(() {
        _opening = null;
        _sel = app.notebookId;
      });
      _look();
    } catch (e) {
      if (!mounted) return;
      setState(() => _opening = null);
      messenger.showToast(SnackBar(content: Text(l.onboardingOpenFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final size = MediaQuery.sizeOf(context);
    final phone = size.width < notebookManagerSideBySide + 48;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final notebooks = app.orderedNotebooks;
        if (_sel == null || !notebooks.any((n) => n.id == _sel)) {
          _sel = app.notebookId ?? notebooks.firstOrNull?.id;
        }
        return Dialog(
          insetPadding: phone
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          shape: phone ? const RoundedRectangleBorder() : null,
          child: SizedBox(
            width: phone ? size.width : 940,
            height: phone ? size.height : notebookManagerHeight(size.height),
            child: LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth >= notebookManagerSideBySide;
              final list = _ListPane(
                app: app,
                selected: wide ? _sel : null,
                found: _found,
                opening: _opening,
                onSelect: _select,
                onOpenFound: _openFound,
                onLooks: _showLooks,
                onClose: () => Navigator.pop(context),
              );
              final details = _sel == null
                  ? const SizedBox.shrink()
                  : NotebookDetails(
                      key: ValueKey(_sel),
                      app: app,
                      notebookId: _sel!,
                      onGone: () => setState(() {
                        _sel = app.notebookId;
                        _drilled = false;
                        _look();
                      }),
                      onSelect: _select,
                    );
              if (wide) {
                return Row(crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(width: 300, child: list),
                      VerticalDivider(width: 1, color: context.surfaces.border),
                      Expanded(child: _DetailsFrame(child: details)),
                    ]);
              }
              // One at a time. Back (the arrow, the system's, Esc) returns to
              // the list; on the list Esc closes the dialog as usual.
              if (!_drilled) return list;
              return PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop) setState(() => _drilled = false);
                },
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape): () =>
                        setState(() => _drilled = false),
                  },
                  child: Focus(
                    autofocus: true,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 6, 8, 0),
                        child: Row(children: [
                          IconButton(
                            tooltip: l.commonBack,
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => setState(() => _drilled = false),
                          ),
                        ]),
                      ),
                      Expanded(child: _DetailsFrame(child: details)),
                    ]),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }

  /// *Where Openote looks for notebooks*: a tick per folder. Unticking only
  /// stops the looking; nothing in the folder changes.
  Future<void> _showLooks() async {
    await showOnoteDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setInner) {
        final l = L.of(ctx);
        final skip = _skipped;
        final roots = _allRoots();
        return AlertDialog(
          title: Text(l.nbmWhereLooks),
          content: DialogBody(
            width: 460,
            children: [
              Text(l.nbmLooksIntro,
                  style: OnoteType.small.copyWith(
                          color: ctx.surfaces.textSecondary)),
              const SizedBox(height: 8),
              for (final f in roots)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: !skip.contains(f.path),
                  onChanged: (v) {
                    final next = {...skip};
                    v == true ? next.remove(f.path) : next.add(f.path);
                    app.setSettingValue(
                        _lookSkipKey, next.isEmpty ? null : next.toList());
                    setInner(() {});
                  },
                  title: Text(f.label, style: OnoteType.ui),
                  subtitle: Text(f.path,
                      style: OnoteType.caption,
                      overflow: TextOverflow.ellipsis),
                ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () async {
                  final dir = await getDirectoryPath();
                  if (dir == null) return;
                  app.rememberSyncRoot(dir);
                  setInner(() {});
                },
                icon: const Icon(Icons.add, size: OnoteIcon.sm),
                label: Text(l.nbmAddFolder),
              ),
            ],
          ),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(ctx), child: Text(l.commonDone)),
          ],
        );
      }),
    );
    if (mounted) _look();
  }
}

/// The details pane's scrolling frame and padding.
class _DetailsFrame extends StatelessWidget {
  const _DetailsFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DialogScrollBody(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: child,
        ),
      );
}

/// The list: your notebooks, then what was found in your clouds, then a quiet
/// foot (Recycle bin, Check notebooks) and *Add a notebook*.
class _ListPane extends StatelessWidget {
  const _ListPane({
    required this.app,
    required this.selected,
    required this.found,
    required this.opening,
    required this.onSelect,
    required this.onOpenFound,
    required this.onLooks,
    required this.onClose,
  });

  final AppState app;
  final String? selected;
  final List<_Found>? found;
  final String? opening;
  final ValueChanged<String> onSelect;
  final ValueChanged<_Found> onOpenFound;
  final VoidCallback onLooks;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final layout = app.sidebarLayout;
    final inTeam = {
      for (final b in layout.classes)
        for (final n in [...b.notebooks, ...b.students, ...b.groups]) n.id
    };
    final own = [
      for (final n in app.orderedNotebooks)
        if (!inTeam.contains(n.id)) n
    ];
    final groups = <String, List<_Found>>{};
    for (final f in found ?? const <_Found>[]) {
      (groups[f.folder.label] ??= []).add(f);
    }
    Widget heading(String text, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.fromLTRB(10, 12, 6, 4),
          child: Row(children: [
            Expanded(
              child: Text(text.toUpperCase(),
                  style: OnoteType.overline.copyWith(color: s.textSecondary)),
            ),
            if (trailing != null) trailing,
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Row(children: [
          Text(l.nbTitle, style: OnoteType.uiStrong.copyWith(fontSize: 16)),
          const Spacer(),
          IconButton(
            tooltip: l.commonClose,
            icon: const Icon(Icons.close, size: OnoteIcon.md),
            onPressed: onClose,
          ),
        ]),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.symmetric(horizontal: 6),
            children: [
          heading(l.nbmOnThisComputer),
          // **Your order, by dragging** (owner, 25 Nov): the handle on the
          // left with a mouse, press and hold anywhere on a touch screen. One
          // order, shared with the sidebar; nothing moves on its own.
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            // The new place is given with the moved one already taken out. The list shown is the person's
            // own notebooks (a team's are under its name below), so the place is found in the whole order.
            onReorderItem: (from, to) {
              final moved = own[from];
              final rest = [for (final n in own) if (n.id != moved.id) n];
              final whole = [
                for (final n in app.orderedNotebooks)
                  if (n.id != moved.id) n
              ];
              app.moveNotebookTo(
                  moved.id,
                  to < rest.length
                      ? whole.indexWhere((n) => n.id == rest[to].id)
                      : whole.length);
            },
            children: [
              for (final (i, nb) in own.indexed)
                ReorderableDelayedDragStartListener(
                  key: ValueKey('mgr-nb-${nb.id}'),
                  index: i,
                  child: _NotebookRow(
                    app: app,
                    notebook: nb,
                    index: i,
                    selected: nb.id == selected,
                    colour: sectionColorIn(context, app.notebookColour(nb.id)),
                    onTap: () => onSelect(nb.id),
                  ),
                ),
            ],
          ),
          // A team is one named group wherever its notebooks are listed (docs/server/19).
          for (final block in layout.classes) ...[
            heading(block.space.name),
            for (final nb in [...block.notebooks, ...block.students, ...block.groups])
              _NotebookRow(
                app: app,
                notebook: nb,
                selected: nb.id == selected,
                colour: sectionColorIn(context, app.notebookColour(nb.id)),
                onTap: () => onSelect(nb.id),
              ),
          ],
          if (groups.isNotEmpty || found != null)
            heading(l.nbmFound,
                trailing: IconButton(
                  tooltip: l.nbmWhereLooks,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.settings_outlined,
                      size: OnoteIcon.sm, color: s.textSecondary),
                  onPressed: onLooks,
                )),
          for (final g in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
              child: Row(children: [
                Icon(Icons.cloud_outlined, size: OnoteIcon.mark, color: s.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(g.key,
                      overflow: TextOverflow.ellipsis,
                      style:
                          OnoteType.caption.copyWith(color: s.textSecondary)),
                ),
              ]),
            ),
            for (final f in g.value)
              _FoundRow(
                found: f,
                opening: opening == f.path,
                onOpen: opening == null ? () => onOpenFound(f) : null,
              ),
          ],
        ]),
      ),
      Divider(height: 1, color: s.border),
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
        child: Wrap(children: [
          TextButton.icon(
            icon: const Icon(Icons.delete_outline, size: OnoteIcon.sm),
            label: Text(l.navRecycleBin),
            onPressed: () => showRecycleBin(context, app),
          ),
          TextButton.icon(
            icon: const Icon(Icons.healing_outlined, size: OnoteIcon.sm),
            label: Text(l.nbmCheck),
            onPressed: () => _checkNotebooks(context, app),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
        child: _AddNotebookButton(app: app, onAdded: onSelect),
      ),
    ]);
  }
}

class _NotebookRow extends StatelessWidget {
  const _NotebookRow({
    required this.app,
    required this.notebook,
    this.index,
    required this.selected,
    required this.colour,
    required this.onTap,
  });
  final AppState app;
  final NotebookRef notebook;

  /// Its place in the list, for the drag handle; null for a row that is not dragged (a team's).
  final int? index;
  final bool selected;
  final Color colour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final status = app.syncStatus(notebook.id);
    final hidden = app.isNotebookHidden(notebook.id);
    // A server notebook lives on its server, whatever folder holds its copy
    // here (style guide §7j).
    final server = app.isServerNotebook(notebook.id);
    final where = server
        ? (app.serverOrgName(notebook.id) ?? l.serverHeading)
        : status.folder?.name ??
            (status.gitLabel != null ? l.syncGitTitle : null);
    // A hidden notebook is a subtly greyed row with the eye-off mark: still
    // fully here, only kept out of the sidebar.
    return Opacity(
      opacity: hidden ? .6 : 1,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: OnoteRadius.lgAll,
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              color: selected ? scheme.primary.withValues(alpha: .12) : null,
              borderRadius: OnoteRadius.lgAll,
            ),
            // IntrinsicHeight so the handle's zone can run the full height
            // of the row: the handle and everything left of it grabs, with
            // the grab hand over all of it (owner, 25 Nov). A 16 px glyph
            // alone was too small a target to find the hand on.
            child: IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
              if (index == null)
                const SizedBox(width: 6)
              else
              ReorderableDragStartListener(
                index: index!,
                child: MouseRegion(
                  key: ValueKey('mgr-grab-${notebook.id}'),
                  cursor: SystemMouseCursors.grab,
                  opaque: true,
                  child: Semantics(
                    label: l.nbmDragToReorder,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 4, 0),
                      child: Icon(Icons.drag_indicator,
                          size: OnoteIcon.sm, color: s.textSecondary),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 7, 8, 7),
                  child: Row(children: [
              NotebookMark(app: app, notebookId: notebook.id, colour: colour),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(notebook.title,
                        overflow: TextOverflow.ellipsis,
                        style: OnoteType.ui.copyWith(
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500)),
                    Row(children: [
                      Icon(
                          where == null
                              ? Icons.computer_outlined
                              : server
                                  ? Icons.dns_outlined
                                  : Icons.cloud_outlined,
                          size: OnoteIcon.mark,
                          color: where == null
                              ? s.textSecondary
                              : context.surfaces.success),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(where ?? l.nbmThisComputerOnly,
                            overflow: TextOverflow.ellipsis,
                            style: OnoteType.caption.copyWith(
                                    color: s.textSecondary)),
                      ),
                    ]),
                  ],
                ),
              ),
              // The eye is the way back, as in the sidebar: a click shows the
              // notebook there again (owner, 26 Nov).
              if (hidden)
                Tooltip(
                  message: l.nbdShow,
                  child: IconTap(
                    icon: Icons.visibility_off_outlined,
                    label: l.nbdShow,
                    size: OnoteIcon.sm,
                    width: 26,
                    height: 26,
                    color: s.textSecondary,
                    onPressed: () => app.setNotebookHidden(notebook.id, false),
                  ),
                ),
                  ]),
                ),
              ),
            ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _FoundRow extends StatelessWidget {
  const _FoundRow(
      {required this.found, required this.opening, required this.onOpen});
  final _Found found;
  final bool opening;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // The row opens it too: there is no separate page for a notebook not yet
    // opened here (owner, 25 Nov).
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: OnoteRadius.lgAll,
        onTap: onOpen,
        child: Padding(
          // The same height as a notebook row above, so the found ones read
          // as a list and not a squeeze (owner, 25 Nov).
          padding: const EdgeInsets.fromLTRB(10, 9, 6, 9),
          child: Row(children: [
            Expanded(
              child: Text(found.name,
                  overflow: TextOverflow.ellipsis,
                  style: OnoteType.ui),
            ),
            if (opening)
              const Padding(
                padding: EdgeInsets.all(8),
                child: WorkingRing(size: 14),
              )
            else
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact),
                onPressed: onOpen,
                child: Text(l.commonOpen),
              ),
          ]),
        ),
      ),
    );
  }
}

/// *Add a notebook*: one button, one menu of the things you do once (new,
/// open from a folder, and the imports).
class _AddNotebookButton extends StatelessWidget {
  const _AddNotebookButton({required this.app, required this.onAdded});
  final AppState app;
  final ValueChanged<String> onAdded;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    MenuItemButton item(IconData icon, String label, VoidCallback? run,
            {Capability needs = Capability.localFiles}) =>
        MenuItemButton(
          leadingIcon: Icon(icon, size: OnoteIcon.sm),
          onPressed: Capabilities.has(needs) ? run : null,
          child: Text(label),
        );
    // Everything an import needs is taken BEFORE the manager closes: an
    // import handed the context of a popped route finds every `mounted` guard
    // false and silently does nothing (how the .onepkg import once broke).
    void closeThen(
        Future<void> Function(ScaffoldMessengerState, BuildContext) run) {
      final messenger = ScaffoldMessenger.of(context);
      final root = Navigator.of(context, rootNavigator: true).context;
      Navigator.pop(context);
      unawaited(run(messenger, root));
    }

    return MenuAnchor(
      builder: (context, controller, _) => FilledButton.tonalIcon(
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.add, size: OnoteIcon.md),
        label: Text(l.nbmAdd),
      ),
      menuChildren: [
        item(Icons.note_add_outlined, l.nbmNewEmpty, () async {
          if (!await createNotebookFromPrompt(context, app,
              onImport: () async {
            if (context.mounted) {
              await showImportNotebook(context, app, closeCurrent: true);
            }
          })) {
            return;
          }
          if (app.notebookId != null) onAdded(app.notebookId!);
        }),
        // One Import: its window lists where a notebook can come from, so
        // this menu stays to three choices (owner, 20 Dec 2026).
        item(Icons.download_outlined, l.nbmImport,
            () => showImportNotebook(context, app, closeCurrent: true)),
        const Divider(height: 8),
        // Joining a server is adding its notebooks (style guide §7j).
        item(Icons.vpn_key_outlined, l.serverJoinTitle,
            () => closeThen((m, c) => showJoinServerDialog(c, app, messenger: m))),
        item(Icons.dns_outlined, l.serverSetupTitle,
            () => closeThen((m, c) => showSetupServerDialog(c, app, messenger: m))),
        item(Icons.restore, l.serversRecover,
            () => closeThen((m, c) => showRecoverChoiceDialog(c, app))),
      ],
    );
  }
}

enum _ImportFrom { folder, copy, backup, oneNote, markdown, git }

/// The Import window, then whatever was picked. [closeCurrent] closes the
/// window this was opened over (the notebook manager) before starting.
///
/// Everything an import needs is taken BEFORE that window closes: an import
/// handed the context of a popped route finds every `mounted` guard false and
/// silently does nothing (how the .onepkg import once broke).
Future<void> showImportNotebook(BuildContext context, AppState app,
    {bool closeCurrent = false}) async {
  final messenger = ScaffoldMessenger.of(context);
  final root = Navigator.of(context, rootNavigator: true).context;
  final from = await showOnoteDialog<_ImportFrom>(
      context: context, builder: (_) => const _ImportDialog());
  if (from == null || !context.mounted) return;
  if (closeCurrent) Navigator.pop(context);
  switch (from) {
    case _ImportFrom.folder:
      unawaited(openNotebookFromFolder(root, app, messenger: messenger));
    case _ImportFrom.copy:
      unawaited(openOpenoteCopyWithFeedback(messenger, app));
    case _ImportFrom.backup:
      unawaited(showRestoreBackup(root, app));
    case _ImportFrom.oneNote:
      unawaited(showOneNoteCloudDialog(root, app));
    case _ImportFrom.markdown:
      unawaited(importMarkdownWithFeedback(messenger, app));
    case _ImportFrom.git:
      unawaited(showJoinFromGitDialog(root, app, messenger: messenger));
  }
}

/// *Import*: where the notebook is coming from. One window instead of a long
/// menu, so Add notebook stays three choices.
class _ImportDialog extends StatelessWidget {
  const _ImportDialog();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    Widget row(IconData icon, String label, String line, _ImportFrom from,
            {Capability needs = Capability.localFiles}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: OnoteSpace.x3),
          child: RouteCard(
            icon: icon,
            title: label,
            body: line,
            enabled: Capabilities.has(needs),
            onTap: () => Navigator.pop(context, from),
          ),
        );
    return AlertDialog(
      title: Text(l.importNotebookTitle),
      content: DialogBody(
        width: 480,
        stretch: true,
        children: [
          Text(l.importWhere,
              style: OnoteType.small
                  .copyWith(color: context.surfaces.textSecondary)),
          const SizedBox(height: OnoteSpace.x5),
          detailsHeading(context, l.importFromApp),
          const SizedBox(height: OnoteSpace.x3),
          row(Icons.library_books_outlined, l.nbmOneNote, l.importOneNoteLine,
              _ImportFrom.oneNote,
              needs: Capability.onenoteImport),
          row(Icons.drive_folder_upload_outlined, l.nbImportMarkdown,
              l.importMarkdownLine, _ImportFrom.markdown),
          const SizedBox(height: OnoteSpace.x3),
          detailsHeading(context, l.importFromOpenote),
          const SizedBox(height: OnoteSpace.x3),
          row(Icons.folder_open_outlined, l.openFolderTitle, l.importFolderLine,
              _ImportFrom.folder),
          row(Icons.file_open_outlined, l.nbmOpenCopy, l.importCopyLine,
              _ImportFrom.copy),
          row(Icons.history, l.nbmRestoreBackup, l.importBackupLine,
              _ImportFrom.backup),
          row(Icons.cloud_download_outlined, l.nbImportGit, l.importGitLine,
              _ImportFrom.git),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
      ],
    );
  }
}

/// *Check notebooks*: mend the open notebook's pages, then point out repeated
/// imports of the same notebook, which only a person can say are the same.
Future<void> _checkNotebooks(BuildContext context, AppState app) async {
  await _repairWithProgress(context, app);
  if (!context.mounted) return;
  final dupes = app.findDuplicateNotebooks();
  if (dupes.isEmpty) return;
  await showOnoteDialog<void>(
    context: context,
    builder: (ctx) => _DuplicatesDialog(app: app, groups: dupes),
  );
}

class _DuplicatesDialog extends StatefulWidget {
  const _DuplicatesDialog({required this.app, required this.groups});
  final AppState app;
  final List<DuplicateGroup> groups;

  @override
  State<_DuplicatesDialog> createState() => _DuplicatesDialogState();
}

class _DuplicatesDialogState extends State<_DuplicatesDialog> {
  String? _busy;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    String size(int n) => formatBytes(l, n);
    return AlertDialog(
      title: Text(l.nbDuplicates),
      content: DialogBody(
        width: 480,
        children: [
          // Said explicitly, because "delete the duplicates" is a
          // frightening sentence unless the safest one is named.
          Text(l.nbDuplicatesHint,
              style: OnoteType.small.copyWith(color: s.textSecondary)),
          for (final g in widget.groups) ...[
            const SizedBox(height: 10),
            Text(
                l.nbDuplicateGroup(g.members.length, g.title, size(g.reclaimable)),
                style: OnoteType.small),
            for (final m in g.members.where(
                (m) => widget.app.notebooks.any((n) => n.id == m.id)))
              Row(children: [
                Icon(
                    m == g.members.first
                        ? Icons.star_outline
                        : Icons.content_copy_outlined,
                    size: OnoteIcon.sm,
                    color: s.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                      [
                        '${m.title} · ${size(m.bytes)}',
                        if (m == g.members.first) l.nbmKeepLargest,
                        if (m.isOpen) l.nbmOpenNow,
                      ].join(' · '),
                      style: OnoteType.caption,
                      overflow: TextOverflow.ellipsis),
                ),
                if (m != g.members.first && !m.isOpen)
                  TextButton(
                    onPressed: _busy != null
                        ? null
                        : () async {
                            setState(() => _busy = m.id);
                            await widget.app.deleteNotebook(m.id);
                            if (mounted) setState(() => _busy = null);
                          },
                    child: Text(l.nbMoveToBin),
                  ),
              ]),
          ],
        ],
      ),
      actions: [
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}

/// What someone chose when asked to remove, for good, a notebook that lives in
/// a shared folder.
enum SharedRemoval { cancel, thisComputer, everywhere }

/// The question for a notebook in a shared folder that is being deleted from
/// the recycle bin: it can leave this computer only (the usual meaning) or be
/// deleted from the folder, and the person has to pick.
///
/// "Delete everywhere" is never one click: it asks a second time, in its own
/// dialog, because nothing brings those files back.
///
/// [service] is the cloud folder it is in, or null when Openote knows of none,
/// in which case it must not promise the notebook under *Found in your cloud*.
Future<SharedRemoval> askSharedRemoval(BuildContext context, NotebookRef nb,
    {required String? service, BackupsToDelete? backups}) async {
  final r = await showOnoteDialog<SharedRemoval>(
    context: context,
    builder: (ctx) {
      final l = L.of(ctx);
      return AlertDialog(
        title: Text(l.nbRemoveSharedTitle(nb.title)),
        // Taken off this device only, the notebook still exists, so its
        // backups are kept, and the question says so when there are any.
        content: Text([
          service == null ? l.nbRemoveElsewhereBody : l.nbdRemoveBody(service),
          if ((backups?.count ?? 0) > 0) l.binBackupsStay,
        ].join(' ')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, SharedRemoval.cancel),
              child: Text(l.commonCancel)),
          TextButton(
              style: TextButton.styleFrom(foregroundColor: context.surfaces.danger),
              onPressed: () => Navigator.pop(ctx, SharedRemoval.everywhere),
              child: Text(l.nbDeleteEverywhere)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, SharedRemoval.thisComputer),
              child: Text(l.nbRemoveFromComputer)),
        ],
      );
    },
  );
  if (r != SharedRemoval.everywhere) return r ?? SharedRemoval.cancel;
  if (!context.mounted) return SharedRemoval.cancel;
  return await confirmDeleteEverywhere(context, nb.title, backups: backups)
      ? SharedRemoval.everywhere
      : SharedRemoval.cancel;
}

/// The backups that deleting a notebook permanently takes with it
/// (`AppState.backupsToDeleteWith`).
typedef BackupsToDelete = ({int count, List<String> folders});

/// The sentence naming them, or null when there are none.
String? backupsGoTooLine(L l, BackupsToDelete? b) =>
    b == null || b.count == 0
        ? null
        : l.binBackupsGoToo(b.count, b.folders.join(', '));

/// The second, separate "are you sure" before a notebook is deleted from its
/// shared folder.
Future<bool> confirmDeleteEverywhere(BuildContext context, String title,
    {BackupsToDelete? backups}) async {
  final ok = await showOnoteDialog<bool>(
    context: context,
    builder: (ctx) {
      final l = L.of(ctx);
      return AlertDialog(
        title: Text(l.nbDeleteEverywhereTitle(title)),
        content: Text([
          l.nbDeleteEverywhereBody,
          if (backupsGoTooLine(l, backups) case final b?) b,
        ].join('\n\n')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.commonCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: OnoteColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.nbDeleteEverywhere),
          ),
        ],
      );
    },
  );
  return ok == true;
}


// ── Import entry points ────────────────────────────────────────────────────
// These live here because the notebook manager is the single surface that owns
// notebook-level actions, importing included.

/// Import a `.onepkg` as a new notebook — as a background job.
///
/// This used to be a modal that owned the app for the whole import; the job
/// (see `import_job.dart`) is the same work, chunked, with a floating card
/// for progress and honesty about partial imports at the end. The completion
/// message lives on the card now, so nothing here waits for anything.
/// **Takes a messenger, not a `BuildContext`, on purpose.** The background job
/// needs no context, so there is nothing here that a dead route can stop —
/// which is the structural half of the fix for the import that silently did
/// nothing. `ScaffoldMessengerState` lives above the navigator, so it is still
/// good long after whichever dialog started the import has gone.
Future<void> importOneNotePackageWithFeedback(
    ScaffoldMessengerState messenger, AppState app,
    {Future<XFile?> Function()? pickFile}) async {
  // Through the MESSENGER's context, not a dialog's: this function
  // deliberately takes no `BuildContext` (see above), and the messenger lives
  // above the navigator, so its context is still good.
  final l = L.of(messenger.context);
  final file = await (pickFile?.call() ??
      openFile(acceptedTypeGroups: [
        XTypeGroup(label: l.nbOnePkgFileType, extensions: const ['onepkg'])
      ]));
  if (file == null) return;
  try {
    final job = ImportJob.start(app, p.basename(file.name), file.path);
    _say(
        messenger,
        job == null ? l.nbImportBusy : l.nbImportStarted);
  } on OneNoteUnavailable {
    _say(messenger, l.onboardingNoNativeCore, seconds: 8);
  } catch (e) {
    _say(messenger, l.nbReadFileFailed('$e'));
  }
}

/// **One picker for a file exported from OneNote**: a whole notebook
/// (`.onepkg`) comes in as a new notebook, a section (`.one`) into the open
/// one. Owner, 1 Dec 2026: one OneNote item in the menu, not three, as its
/// window already asks whether to use a file or to sign in.
///
/// [context] must outlive the caller (the root navigator's), as for
/// [importOneNoteSectionWithFeedback].
Future<void> importOneNoteExportWithFeedback(
    BuildContext context, AppState app, ScaffoldMessengerState messenger,
    {Future<XFile?> Function()? pickFile}) async {
  final l = L.of(messenger.context);
  final file = await (pickFile?.call() ??
      openFile(acceptedTypeGroups: [
        XTypeGroup(
            label: l.nbOneNoteFileType, extensions: const ['onepkg', 'one'])
      ]));
  if (file == null) return;
  if (p.extension(file.name).toLowerCase() == '.one') {
    if (!context.mounted) return;
    await importOneNoteSectionWithFeedback(context, app,
        messenger: messenger, chosen: file);
  } else {
    await importOneNotePackageWithFeedback(messenger, app,
        pickFile: () async => file);
  }
}

/// Import a single `.one` section into the current notebook.
///
/// Still modal: a section is small, and its parse now happens in an isolate
/// with the decode work, so the dialog is short-lived. [context] must be one
/// that outlives the caller — the root navigator's, not a dialog's — or the
/// progress dialog silently does not appear. [messenger] carries the result
/// even if that context has gone by the time the import finishes.
Future<void> importOneNoteSectionWithFeedback(BuildContext context, AppState app,
    {ScaffoldMessengerState? messenger, XFile? chosen}) async {
  final m = messenger ?? ScaffoldMessenger.of(context);
  final l = L.of(context);
  try {
    final count = await importOneNoteFile(app,
        progressContext: context, chosen: chosen);
    if (count == null) return;
    _say(
        m,
        count == 0
            ? l.nbOneFileEmpty
            : l.nbImportedFromOneNote(
                importArrivalIn(l, (
                  pages: count,
                  images: lastImportedImages,
                  strokes: lastImportedStrokes,
                  tags: lastImportedTags,
                )),
                _strokeNote(l)));
  } on OneNoteUnavailable {
    _say(m, l.onboardingNoNativeCore, seconds: 8);
  }
}

/// Import a folder of Markdown (Obsidian-style) as a new section.
Future<void> importMarkdownWithFeedback(
    ScaffoldMessengerState messenger, AppState app) async {
  // **It says what it is doing while it does it.** A vault of a few hundred
  // notes is seconds of work, and there was nothing on screen for any of it.
  final l = L.of(messenger.context);
  final progress = ValueNotifier<String>(l.nbReadingFolder);
  int? count;
  try {
    count = await importMarkdownFolder(
      app,
      onProgress: (done) => progress.value = l.nbImportedPagesProgress(done),
    );
  } catch (e) {
    progress.dispose();
    _say(messenger, l.nbReadFolderFailed('$e'), seconds: 8);
    return;
  }
  progress.dispose();
  if (count == null) return;
  _say(messenger,
      count == 0 ? l.nbNoMarkdown : l.nbImportedPages(count));
}

/// Show a snackbar through a messenger that cannot go stale.
void _say(ScaffoldMessengerState m, String msg, {int seconds = 4}) =>
    m.showToast(
        SnackBar(content: Text(msg), duration: Duration(seconds: seconds)));

/// One sentence when the parser dropped undecodable ink (~0.02 % of strokes on
/// the reference notebook). The notes LOOK complete when a stroke vanishes,
/// which is exactly why it has to be said out loud.
/// What arrived, in the switcher's own terms (P5).
String _strokeNote(L l) => lastDroppedStrokes == 0 ? '' : l.nbSomeInkLeftOut;

/// "Repair" — heal every page of the open notebook at once.
///
/// The on-open repair is lazy on purpose (a clean page pays nothing), but a
/// notebook imported before the importer was fixed keeps its `﷟HYPERLINK`
/// junk and its needless `$…$` on every page you have not happened to visit.
/// This is the explicit "just fix all of it" pass, with a live count because
/// on a 300-page notebook it is seconds rather than milliseconds.
Future<void> _repairWithProgress(BuildContext context, AppState app) async {
  final l = L.of(context);
  final progress = ValueNotifier<String>(l.nbCheckingPages);
  var open = false;
  if (context.mounted) {
    open = true;
    showOnoteDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(children: [
          const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.6)),
          const SizedBox(width: 16),
          Expanded(
            child: ValueListenableBuilder<String>(
              valueListenable: progress,
              builder: (_, t, __) => Text(t),
            ),
          ),
        ]),
      ),
    );
  }
  try {
    final r = await app.repairWholeNotebook(
      onProgress: (done, total) =>
          progress.value = l.nbCheckingPageProgress(done, total),
    );
    if (open && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      open = false;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showToast(SnackBar(
      duration: const Duration(seconds: 5),
      content: Text(r.pages == 0
          ? l.nbNothingToRepair
          : l.nbRepaired(
              l.nbRepairedBoxes(r.blocks), l.nbRepairedPages(r.pages))),
    ));
  } catch (e) {
    if (open && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showToast(SnackBar(content: Text(l.nbRepairFailed('$e'))));
    }
  } finally {
    progress.dispose();
  }
}
