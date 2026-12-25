/// A notebook's details, in the notebook manager: its name, colour, where it
/// lives, sync, the files, and the actions on it (v1.0.3, S10).
///
/// This was the Sync dialog. Its cards, folds and tools are the same code;
/// what changed is that they belong to whichever notebook is chosen in the
/// manager rather than only to the open one, and sit in one layout for every
/// notebook: the name, the colour, where it lives, two folds, one row of
/// actions with the recycle bin always last.
///
/// The whole sync mechanism is still one idea: put the notebook where a sync
/// client can already see it. No sign-in, no account, nothing exposed to the
/// network by Openote.
library;

import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/platform_open.dart';
import '../l10n/formats.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/git_sync.dart' show isSshRemote;
import '../store/media_gc.dart' show VideoSweep;
import '../store/repository.dart' show ContainerDemotion;
import '../sync/cloud_folders.dart';
import '../sync/github_api.dart';
import '../sync/mirrors.dart';
import '../sync/saf_folder.dart' show SafFolder, safAvailable;
import '../model/models.dart' show NotebookRef;
import '../theme/section_palette.dart';
import 'compact_choice.dart';
import 'device_class.dart' show isTouchPlatform;
import 'export_dialog.dart';
import 'merge_dialog.dart';
import 'icon_tap.dart';
import '../sync/server_sharing.dart' show NotebookSharing;
import 'server_window.dart' show showServerWindow;
import '../sync/server_bridge.dart' show ServerLinkState;
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'move_to_server_dialog.dart';
import 'share_dialog.dart';
import 'sync_dot.dart' show SyncDot, serverTooltip;
import 'toast.dart';
import 'advanced_details.dart';
import 'backups_dialog.dart' show showBackupsOf;

/// "Every 6 hours", "Every 2 days", "Every week": the largest whole unit.
String backupEveryLabel(L l, Duration d) {
  if (d.inDays >= 7 && d.inDays % 7 == 0 && d.inHours % 24 == 0) {
    return l.backupEveryWeeks(d.inDays ~/ 7);
  }
  if (d.inHours >= 24 && d.inHours % 24 == 0) return l.backupEveryDays(d.inDays);
  if (d.inMinutes % 60 == 0 && d.inHours >= 1) {
    return l.backupEveryHours(d.inHours);
  }
  return l.backupEveryMinutes(d.inMinutes < 1 ? 1 : d.inMinutes);
}

/// What a cloud folder's own app needs setting, in the reader's language, or
/// null when it needs nothing. The settings named are the cloud app's own on
/// this system, so Openote can only say where they are. Where it does not know
/// the menu's name it says what to do without naming one.
String? cloudCaveat(L l, CloudKind kind) {
  final windows = defaultTargetPlatform == TargetPlatform.windows;
  final mac = defaultTargetPlatform == TargetPlatform.macOS;
  String other() => l.cloudCaveatOther(kind.label);
  return switch (kind) {
    CloudKind.googleDrive => windows
        ? l.cloudCaveatGoogleDrive
        : mac
            ? l.cloudCaveatGoogleDriveMac
            : other(),
    CloudKind.oneDrive => windows
        ? l.cloudCaveatOneDrive
        : mac
            ? l.cloudCaveatOneDriveMac
            : other(),
    // On Windows the menu item is the system's, the same as OneDrive's.
    CloudKind.iCloud => mac
        ? l.cloudCaveatICloud
        : windows
            ? l.cloudCaveatOneDrive
            : other(),
    CloudKind.dropbox => windows || mac ? l.cloudCaveatDropbox : other(),
    CloudKind.syncthing || CloudKind.nextcloud || CloudKind.other => null,
  };
}

/// Why changes are not being watched for, in words.
String _whyNotWatching(L l, NotWatchingReason why) => switch (why) {
      NotWatchingReason.logDisabled ||
      NotWatchingReason.switchedOff ||
      NotWatchingReason.noNotebook =>
        l.syncNotWatching,
      NotWatchingReason.noLog ||
      NotWatchingReason.noOpsFolder =>
        l.syncWatchingAfterSave,
      NotWatchingReason.unwatchable => l.syncWatchFailed,
    };

/// The button that opens a folder picker to put the notebook anywhere, for a
/// test that must find it without going through its label.
@visibleForTesting
const chooseFolderKey = ValueKey('nbd.chooseFolder');

/// The details' folds.
enum _Pane { files, advanced }

/// A section header that stands on its own, and its contents when opened.
///
/// Not an `ExpansionTile`: that draws its own dividers and its own padding,
/// animates a chevron on the wrong side, and cannot show a value beside the
/// title without fighting its `subtitle` slot. What is needed here is a row
/// that answers the question when closed — "Sync with git · github.com/you/n"
/// — so that opening it is a choice rather than the only way to find out.
class _Disclosure extends StatelessWidget {
  const _Disclosure({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.open,
    required this.onTap,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool open;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
            child: Row(children: [
              Icon(icon, size: 16, color: s.textSecondary),
              const SizedBox(width: 8),
              Flexible(
                flex: 3,
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              // Flexible, because a remote address and a folder name are both
              // user data of unbounded length in a fixed-width dialog.
              Flexible(
                flex: 2,
                child: Text(subtitle,
                    style: TextStyle(fontSize: 12, color: s.textSecondary),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    textAlign: TextAlign.right),
              ),
              const SizedBox(width: 4),
              Icon(open ? Icons.expand_less : Icons.expand_more,
                  size: 18, color: s.textSecondary),
            ]),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
            child: child,
          ),
        Divider(height: 1, color: s.border),
      ],
    );
  }
}

/// One notebook's details. [onGone] is called when the notebook has left the
/// list (moved to the recycle bin, or taken off this computer), and
/// [onSelect] when another notebook should be shown (a copy just made).
class NotebookDetails extends StatefulWidget {
  const NotebookDetails({
    super.key,
    required this.app,
    required this.notebookId,
    this.onGone,
    this.onSelect,
  });
  final AppState app;
  final String notebookId;
  final VoidCallback? onGone;
  final ValueChanged<String>? onSelect;

  @override
  State<NotebookDetails> createState() => _NotebookDetailsState();
}

class _NotebookDetailsState extends State<NotebookDetails> {
  AppState get app => widget.app;
  String get nb => widget.notebookId;

  late List<CloudFolder> _folders = detectCloudFolders();

  /// Measure this notebook's size in the background, a beat after the panel
  /// has appeared, so "Files and space" is ready before it is opened and
  /// nothing here waits for it (owner, 25 Nov). Again whenever another
  /// notebook is shown.
  void _preload() {
    final id = nb;
    _preloadTimer?.cancel();
    _preloadTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted && id == nb) app.preloadStorage(id);
    });
  }

  Timer? _preloadTimer;

  @override
  void initState() {
    super.initState();
    _preload();
  }

  @override
  void dispose() {
    _preloadTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(NotebookDetails old) {
    super.didUpdateWidget(old);
    if (old.notebookId != widget.notebookId) _preload();
  }

  bool _busy = false;
  String? _error;

  /// Which button the current [_busy] belongs to, so a spinner turns on the
  /// one that was pressed and on no other.
  ///
  /// `_busy` on its own cannot answer that — three separate actions in this
  /// dialog raise it — so a spinner keyed to it would turn on "Choose a
  /// folder…" while the *working file* was being moved out of the cloud
  /// folder, pointing at something nobody pressed.
  ///
  /// A detected folder's path names its "Use" button. The picker uses
  /// [_chooserButton] instead of the path it came back with, so that choosing
  /// a folder that happens to also be a detected one cannot light up two.
  String? _busyButton;
  // stays-english: an id, never shown
  static const String _chooserButton = 'the folder picker';

  /// Show the folder chooser even when already synced — "move this somewhere
  /// else" is a real thing to want.
  bool _changing = false;

  /// Which folds are open. Any number at once: opening one never closes
  /// another (owner, 25 Nov).
  final Set<_Pane> _open = {};

  /// Move the notebook into [dir], with the spinner on [button] — the control
  /// that started it, defaulting to the folder tile that names this folder.
  Future<void> _moveTo(String dir, {String? subfolder, String? button}) async {
    setState(() {
      _busy = true;
      _busyButton = button ?? dir;
      _error = null;
    });
    try {
      final target = subfolder == null ? dir : p.join(dir, subfolder);
      // Remember what the user actually PICKED, before the move records the
      // subfolder it created inside it. Both work for "is this synced?", but
      // the pick is the one with a name worth showing — "Nextcloud", not
      // "Openote".
      app.rememberSyncRoot(dir);
      final path = await app.moveNotebookToFolder(nb, target);
      if (!mounted) return;
      setState(() {
        _changing = false;
        _folders = detectCloudFolders();
      });
      // **A cloud with a caveat gets a dialog, not a snack bar.**
      //
      // The caveat is the one thing the reader has to act on, and it has to be
      // done in ANOTHER application — so a message that disappears after seven
      // seconds is the wrong shape for it. The owner, having missed it
      // entirely in the card's fine print: *"We should probably make it a bit
      // clearer when people sync to a cloud folder to turn on offline access
      // (like a lot clearer, potentially even make a popup confirming that its
      // been moved and saying to turn that on…)"*.
      //
      // Openote cannot do it for them. There is no API for the Google Drive or
      // OneDrive desktop client's offline flag; it is a setting in that
      // client's own interface, so the best this can do is say so clearly and
      // open the folder.
      final l = L.of(context);
      final moved = app.syncStatus(nb).folder;
      final caveat = moved == null ? null : cloudCaveat(l, moved.kind);
      if (caveat == null) {
        ScaffoldMessenger.of(context).showToast(SnackBar(
          duration: const Duration(seconds: 7),
          content: Text(l.syncMovedToast(path)),
        ));
      } else {
        await _offlineAccessDialog(moved!.name, caveat, path);
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      // **The spinner cannot outlive the work**, on any way out of here —
      // including the `return` above, and including a throw from the snack bar
      // rather than from the move. A spinner still turning next to the red
      // failure line says the app is still trying when it has already given
      // up, which is a worse lie than the silence this replaced.
      if (mounted) {
        setState(() {
          _busy = false;
          _busyButton = null;
        });
      }
    }
  }

  /// Said once, where it cannot be missed, at the moment it becomes true.
  Future<void> _offlineAccessDialog(
      String folderName, String caveat, String path) async {
    if (!mounted) return;
    final l = L.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.syncMovedTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.syncMovedBody(folderName)),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.cloud_off_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(caveat,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
            const SizedBox(height: 10),
            SelectableText(path,
                style: TextStyle(
                    fontSize: 11, color: context.surfaces.textSecondary)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              // The folder itself, so the setting is one right-click away.
              if (await PlatformOpen.folder(path)) return;
              if (!ctx.mounted) return;
              ScaffoldMessenger.of(ctx)
                  .showToast(SnackBar(content: Text(l.syncCouldNotOpen(path))));
            },
            child: Text(l.syncOpenFolder),
          ),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l.syncGotIt)),
        ],
      ),
    );
  }

  Future<void> _chooseFolder() async {
    // No spinner while the OS picker is up: nothing is happening yet, and the
    // native dialog is the feedback. It starts when the move does.
    final dir = await getDirectoryPath(
        confirmButtonText: L.of(context).syncPickerConfirm);
    if (dir != null) {
      await _moveTo(dir, subfolder: 'Openote', button: _chooserButton);
    }
  }

  // ── Google Drive, on a phone ─────────────────────────────────────────────

  /// Whether this is a phone or tablet, where the cloud is a Drive folder
  /// reached through Android's own picker (no sign-in).
  bool get _onPhone => safAvailable && isTouchPlatform;

  // stays-english: ids, never shown
  static const String _driveButton = 'put in drive';
  static const String _nowButton = 'send now'; // stays-english: an id

  /// What the work in progress is on, in words.
  String? _stage;

  /// Pick a folder in Drive and put this notebook in it. The card above the
  /// button says what to choose, so there is no second screen of explanation
  /// before Android's own.
  Future<void> _putInDrive() async {
    String? tree;
    try {
      tree = await SafFolder.pick();
    } catch (_) {
      if (mounted) {
        setState(() => _error = L.of(context).syncPhonePickerFailed);
      }
      return;
    }
    if (tree == null || !mounted) return;
    setState(() {
      _busy = true;
      _busyButton = _driveButton;
      _error = null;
      _stage = L.of(context).syncStarting;
    });
    String? problem;
    try {
      problem = await app.putNotebookInFolder(tree, onProgress: (s) {
        if (mounted) setState(() => _stage = s);
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyButton = null;
          _stage = null;
        });
      }
    }
    if (!mounted) return;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    ScaffoldMessenger.of(context).showToast(SnackBar(
        duration: const Duration(seconds: 6),
        content: Text(L.of(context).syncDriveDone)));
  }

  /// Look for the other devices' changes and send this phone's, now.
  Future<void> _sendNow() async {
    setState(() {
      _busy = true;
      _busyButton = _nowButton;
      _error = null;
    });
    try {
      await app.pullFolderNow();
      await app.pushFolderNow();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyButton = null;
        });
      }
    }
  }

  /// The one card a phone shows for the cloud: how to put the notebook in Drive,
  /// or that it is there and whether it is up to date.
  Widget _driveCard(SyncStatus status) {
    final s = context.surfaces;
    final l = L.of(context);
    final linked = app.isFolderNotebook(nb);
    Widget working(String text) => Row(children: [
          const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2)),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ]);

    if (!linked) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.cloud_upload_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(l.syncDriveKeepTitle, style: OnoteType.uiStrong)),
            ]),
            const SizedBox(height: 6),
            Text(
              l.syncDriveKeepBody,
              style: const TextStyle(fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 10),
            if (_busyButton == _driveButton)
              working(_stage ?? l.syncWorking)
            else
              FilledButton.icon(
                onPressed: _busy ? null : _putInDrive,
                icon: const Icon(Icons.folder_open_outlined, size: 18),
                label: Text(l.openFolderChoose),
              ),
          ],
        ),
      );
    }

    final failed = app.folderSendFailed(nb);
    final checked = app.folderCheckedAt(nb);
    final name = app.folderName(nb);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (failed ? context.surfaces.danger : context.surfaces.success)
            .withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(failed ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
                size: 18,
                color: failed ? context.surfaces.danger : context.surfaces.success),
            const SizedBox(width: 8),
            Expanded(
                child: Text(failed ? l.syncNotOnDriveYet : l.syncInGoogleDrive,
                    style: OnoteType.uiStrong)),
          ]),
          if (name != null) ...[
            const SizedBox(height: 2),
            Text(name,
                style: TextStyle(fontSize: 12, color: s.textSecondary),
                overflow: TextOverflow.ellipsis),
          ],
          const SizedBox(height: 6),
          Text(
            failed
                ? l.syncDriveFailedBody
                : checked == null
                    ? l.syncCheckingDrive
                    : l.syncDriveAllIn(timeAgo(l, checked)),
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 4),
          Text(
            status.hasOtherDevices
                ? l.syncDevicesEdited(status.devices)
                : l.syncDriveOpenOnComputer,
            style: TextStyle(fontSize: 12, height: 1.35, color: s.textSecondary),
          ),
          const SizedBox(height: 10),
          if (_busyButton == _nowButton)
            working(l.syncCheckingDrive)
          else
            OutlinedButton.icon(
              onPressed: _busy ? null : _sendNow,
              icon: const Icon(Icons.sync, size: 18),
              label: Text(l.syncCheckDriveNow),
            ),
        ],
      ),
    );
  }

  Future<void> _addMirror({required bool backup}) async {
    final dir = await getDirectoryPath(
        confirmButtonText: backup
            ? L.of(context).syncBackUpHere
            : L.of(context).syncMirrorHere);
    if (dir == null || !mounted) return;
    app.addMirror(
        nb,
        MirrorTarget(
            path: dir,
            keepVersions: backup ? MirrorTarget.defaultBackupKeep : 0));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // **Listening.** Every value here (the status, gitStatus, gitBusy) is
    // written by background work too — a sync that finished on its timer, a
    // push — so the pane listens rather than showing a snapshot from the click.
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final ref = app.orderedNotebooks.where((n) => n.id == nb).firstOrNull;
        if (ref == null) return const SizedBox.shrink();
        final status = app.syncStatus(nb);
        // A notebook synced through git is still not in a cloud folder, so the
        // folder chooser is still the answer to a question it has not been
        // asked.
        final drive = _onPhone;
        // A server notebook lives on its server (style guide §7j): it is not
        // moved to a folder, and git does not touch it.
        final server = app.isServerNotebook(nb);
        final showChooser =
            !drive && !server && (!status.isFolderSynced || _changing);
        final shared = app.livesInSharedFolder(nb);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _NameHeading(app: app, notebook: ref),
            const SizedBox(height: 10),
            _ColourSwatches(app: app, notebookId: nb),
            const SizedBox(height: 12),
            // `isFolderSynced`, not `isSynced`: this card is about a FOLDER —
            // it names one and offers to move it — and a git-only notebook has
            // no folder to name.
            if (server) _serverCard()
            else ...[
              if (drive) _driveCard(status),
              if (!drive && status.isFolderSynced) _linkedCard(status, null),
              if (!drive && !status.isFolderSynced) _onlyHereCard(),
              if (!drive) _containerInCloudCard(),
            ],
            if (showChooser) ...[
              const SizedBox(height: 6),
              if (_changing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(l.syncMoveElsewhere,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              if (_folders.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(l.syncNoCloudFolders,
                      style: const TextStyle(fontSize: 12, height: 1.4)),
                )
              else
                ..._folders.map(_folderTile),
              const SizedBox(height: 6),
              Row(children: [
                OutlinedButton.icon(
                  key: chooseFolderKey,
                  onPressed: _busy ? null : _chooseFolder,
                  icon: const Icon(Icons.dns_outlined, size: 16),
                  label: _spinning(_busyButton == _chooserButton,
                      Text(l.nbdDifferentFolder)),
                ),
                if (_changing) ...[
                  const SizedBox(width: 8),
                  TextButton(
                      onPressed: () => setState(() => _changing = false),
                      child: Text(l.commonCancel)),
                ],
              ]),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!,
                  style:
                      TextStyle(fontSize: 12, color: context.surfaces.danger)),
            ],
            const SizedBox(height: 10),
            Divider(height: 1, color: context.surfaces.border),
            // **Folds that never close each other** (owner, 25 Nov): opening
            // one leaves the others as they were, so nothing moves that the
            // person did not ask to move.
            // **Files and space**: what it takes, by kind, and the tidying
            // tools; then the backup copies. Advanced keeps only git, your own
            // server, the exact paths and the storage update, each under its
            // own small heading (owner, 25 Nov: "a lot in a small space").
            _Disclosure(
              icon: Icons.folder_outlined,
              title: l.nbdSpaceTitle,
              subtitle: '',
              open: _open.contains(_Pane.files),
              onTap: () => _toggle(_Pane.files),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StorageSection(
                    app: app,
                    notebookId: nb,
                    part: _StoragePart.space,
                    actions: [
                      if (!drive && !server)
                        detailsAction(
              context,
                          icon: Icons.drive_file_move_outline,
                          label: l.nbdMoveFolder,
                          onPressed: _busy
                              ? null
                              : () => setState(() => _changing = true),
                        ),
                    ],
                  ),
                  if (!drive) ...[
                    const SizedBox(height: 14),
                    detailsHeading(context, l.nbdBackups),
                    _mirrorSection(),
                  ],
                ],
              ),
            ),
            _Disclosure(
              icon: Icons.tune,
              title: l.nbdAdvanced,
              subtitle: '',
              open: _open.contains(_Pane.advanced),
              onTap: () => _toggle(_Pane.advanced),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!drive && !server) ...[
                    detailsHeading(context, l.syncGitTitle),
                    // Git runs only for the notebook you are working in
                    // (owner, 25 Nov), so it is offered only there.
                    if (nb == app.notebookId)
                      _GitSection(app: app)
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(l.nbdGitOpenFirst,
                            style: TextStyle(
                                fontSize: 12,
                                color: context.surfaces.textSecondary)),
                      ),
                    const SizedBox(height: 14),
                    detailsHeading(context, l.nbdServerHeading),
                    // The old version of this ended "Openote never talks to a
                    // server itself". That stopped being true when git and
                    // the GitHub API shipped; a privacy claim that has
                    // quietly become false is worse than none.
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(l.nbdOwnServer,
                          style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: context.surfaces.textSecondary)),
                    ),
                    const SizedBox(height: 14),
                  ],
                  detailsHeading(context, l.nbdLocations),
                  const SizedBox(height: 4),
                  _StorageSection(
                      app: app, notebookId: nb, part: _StoragePart.locations),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // One row of actions, always in the same order, the recycle bin
            // always last on the right (owner, 25 Nov: it must not move
            // between a cloud notebook and one only on this computer).
            LayoutBuilder(builder: (context, c) {
              final others = [
                OutlinedButton.icon(
                  onPressed: _busy ? null : _duplicate,
                  icon: const Icon(Icons.copy_all_outlined, size: 16),
                  label: Text(l.nbDuplicate),
                ),
                // The whole notebook, in the one export dialog, for any
                // notebook: another one is opened for the length of the
                // dialog and you are put back after.
                OutlinedButton.icon(
                  key: const ValueKey('nbd-export'),
                  onPressed: _busy
                      ? null
                      : () => showExportDialogForNotebook(context, app, nb),
                  icon: const Icon(Icons.ios_share_outlined, size: 16),
                  label: Text(l.navMenuExport),
                ),
                // Into another notebook, as one group (owner, 1 Dec). Only
                // when there is another notebook to merge with.
                if (app.notebooks.length >= 2)
                  OutlinedButton.icon(
                    key: const ValueKey('nbd-merge'),
                    onPressed: _busy
                        ? null
                        : () => showMergeDialog(context, app, from: nb),
                    icon: const Icon(Icons.merge_type, size: 16),
                    label: Text(l.mergeButton),
                  ),
                if (shared || app.isServerNotebook(nb))
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _askRemove,
                    icon: const Icon(Icons.cloud_off_outlined, size: 16),
                    label: Text(l.nbRemoveFromComputer),
                  ),
              ];
              final bin = OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: context.surfaces.danger),
                onPressed: _busy ? null : _askBin,
                icon: const Icon(Icons.delete_outline, size: 16),
                label: Text(l.nbMoveToBin),
              );
              // Narrow: the bin takes a line of its own, still on the right,
              // rather than squeezing the others.
              if (c.maxWidth < 460) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(spacing: 8, runSpacing: 8, children: others),
                    const SizedBox(height: 8),
                    Align(alignment: Alignment.centerRight, child: bin),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                      child: Wrap(spacing: 8, runSpacing: 8, children: others)),
                  const SizedBox(width: 8),
                  bin,
                ],
              );
            }),
          ],
        );
      },
    );
  }

  void _toggle(_Pane p) => setState(() {
        if (!_open.remove(p)) _open.add(p);
      });

  /// The card for a notebook that is only here: where it is not, and that the
  /// folders below are how to change that.
  /// Where a server notebook lives and what this person may do in it.
  Widget _serverCard() {
    final l = L.of(context);
    final s = context.surfaces;
    // Only the notebook's owner, on a "Just me" server, shares it (§7k).
    final sharing = app.sharingFor(nb);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: s.chrome2,
        border: Border.all(color: s.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.dns_outlined, size: 18, color: s.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The dot, the server's name and, for a server admin, a gear
              // to that server's settings. One line says where it lives and
              // whether it works; words only when something is wrong
              // (owner, 20 Dec 2026: "Connected to" repeated "On").
              Row(children: [
                SyncDot(app: app, notebookId: nb),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                      l.serverOn(app.serverOrgName(nb) ?? l.serverHeading),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                if (app.serverAccountOf(nb) case final account?
                    when account.isAdmin)
                  IconTap(
                    icon: Icons.settings_outlined,
                    label: l.serverSettingsTip,
                    onPressed: () => showServerWindow(context, app, account),
                  ),
              ]),
              if (app.serverLinkState(nb) != ServerLinkState.connected &&
                  app.serverLinkState(nb) != ServerLinkState.idle) ...[
                const SizedBox(height: 4),
                Text(serverTooltip(app, nb, l),
                    style: TextStyle(
                        fontSize: 12, height: 1.35, color: s.textPrimary)),
              ],
              const SizedBox(height: 2),
              // What this device may do: the owner is told so in three
              // words rather than shown "Can edit" (owner, 20 Dec 2026).
              FutureBuilder<bool>(
                // Only the owner is told "You own it"; a manager who was
                // given the notebook manages it (owner, 20 Dec 2026).
                future: sharing == null ? null : _isOwner(sharing),
                builder: (context, owner) => Text(
                    switch (app.serverLevel(nb)) {
                      _ when app.notebookIsReadOnly(nb) => l.serverCanView,
                      'manage' when sharing != null && owner.data == true =>
                        l.serverYouOwn,
                      'manage' => l.serverYouManage,
                      _ => l.serverCanEdit,
                    },
                    style: TextStyle(
                        fontSize: 12, height: 1.35, color: s.textSecondary)),
              ),
              if (sharing != null) ...[
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: () => showShareDialog(context, sharing, _title),
                  icon: const Icon(Icons.person_add_alt, size: OnoteIcon.sm),
                  label: Text(l.shareButton),
                ),
              ],
            ],
          ),
        ),
      ]),
    );
  }

  Future<bool>? _ownerAsked;

  /// Whether this person owns the notebook on its server, asked once.
  Future<bool> _isOwner(NotebookSharing sharing) => _ownerAsked ??= () async {
        try {
          final st = await sharing.load();
          return st.people.any((p) => p.owner && p.id == sharing.account.person);
        } catch (_) {
          return false;
        }
      }();

  String get _title =>
      app.orderedNotebooks.where((n) => n.id == nb).firstOrNull?.title ?? '';

  Widget _onlyHereCard() {
    final l = L.of(context);
    final s = context.surfaces;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: s.chrome2,
        border: Border.all(color: s.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.computer_outlined, size: 18, color: s.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.nbmThisComputerOnly,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(l.nbdOnlyHereHint,
                  style: TextStyle(
                      fontSize: 12, height: 1.35, color: s.textSecondary)),
              // A "Just me" server here: the notebook can sync through it (§7k).
              if (_moveToServerButton() case final move?) ...[
                const SizedBox(height: 8),
                move,
              ],
            ],
          ),
        ),
      ]),
    );
  }

  Future<void> _duplicate() async {
    setState(() => _busy = true);
    try {
      final copy = await app.duplicateNotebook(nb);
      if (mounted) widget.onSelect?.call(copy.id);
    } catch (e) {
      if (mounted) _toast(L.of(context).nbdDuplicateFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String msg) => ScaffoldMessenger.maybeOf(context)
      ?.showToast(SnackBar(content: Text(msg)));

  /// The service a synced notebook lives in, for the sentences that name it.
  String _service() =>
      app.syncStatus(nb).folder?.name ?? L.of(context).nbdYourCloud;

  Future<void> _askRemove() async {
    final l = L.of(context);
    final title = app.orderedNotebooks.firstWhere((n) => n.id == nb).title;
    // A server notebook stays on its server; Servers adds it back.
    final server = app.isServerNotebook(nb)
        ? (app.serverOrgName(nb) ?? l.serverHeading)
        : null;
    final ok = await confirmAction(context,
        title: l.nbRemoveSharedTitle(title),
        body: server != null
            ? l.nbdRemoveServerBody(server)
            : l.nbdRemoveBody(_service()),
        confirm: l.nbRemoveFromComputer);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final refusal = await app.removeNotebookFromThisComputer(nb);
    if (!mounted) return;
    setState(() => _busy = false);
    if (refusal == null) {
      widget.onGone?.call();
      return;
    }
    _toast(switch (refusal) {
      RemoveRefusal.lastNotebook => l.nbdOnlyNotebook,
      RemoveRefusal.unsaved => l.nbdRefuseUnsaved,
      RemoveRefusal.unsent => server != null
          ? l.nbdRefuseUnsentServer(server)
          : l.nbdRefuseUnsent(_service()),
      RemoveRefusal.notInCloud || RemoveRefusal.notFound => l.nbdRefuseNotCloud,
    });
  }

  Future<void> _askBin() async {
    final l = L.of(context);
    final title = app.orderedNotebooks.firstWhere((n) => n.id == nb).title;
    final ok = await confirmAction(context,
        title: l.nbdBinTitle(title),
        body: app.livesInSharedFolder(nb)
            ? l.nbdBinBodyShared(app.recycleRetentionDays, _service())
            : l.nbdBinBody(app.recycleRetentionDays),
        confirm: l.nbMoveToBin,
        danger: true);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final done = await app.deleteNotebook(nb);
    if (!mounted) return;
    setState(() => _busy = false);
    if (done) {
      widget.onGone?.call();
    } else {
      _toast(app.deleteWasUnsent
          ? l.nbdRefuseUnsentServer(app.serverOrgName(nb) ?? l.serverHeading)
          : l.nbdOnlyNotebook);
    }
  }

  /// The "you are already set up" card. Answering "where is it, is anything
  /// else using it, and how do I change it" in one glance is the whole job —
  /// re-offering the folder chooser instead read as "nothing happened".
  /// One button for a notebook an older build moved bodily into the cloud
  /// folder — the working file and all.
  ///
  /// **Nothing here happens on its own.** The file is in the user's Drive, and
  /// Openote does not move or delete things in someone's cloud folder without
  /// being asked. So this is an offer, in plain words, with the reason a year
  /// 10 student can act on ("a sync app can damage it") and every technical
  /// word — WAL, SQLite, container, torn database — behind Advanced, matching
  /// `open_notice_dialog.dart` and `save_problem_dialog.dart`.
  Widget _containerInCloudCard() {
    final folder = app.containerSyncFolder(nb);
    if (folder == null) return const SizedBox.shrink();
    final path = app.notebookPath(nb);
    final l = L.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: context.surfaces.danger.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.warning_amber_rounded,
                size: 16, color: context.surfaces.danger),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l.syncWorkingFileTitle(folder.name),
                  style: OnoteType.uiStrong),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            l.syncWorkingFileBody,
            style: const TextStyle(fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: 8),
          Row(children: [
            FilledButton.icon(
              onPressed: _busy ? null : _moveContainerOut,
              icon: const Icon(Icons.drive_file_move_outline, size: 18),
              label: Text(l.syncMoveWorkingFileOut),
            ),
          ]),
          if (path != null)
            AdvancedDetails('$path\n\n${l.syncWorkingFileDetails}'),
        ],
      ),
    );
  }

  Future<void> _moveContainerOut() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.moveContainerOutOfSyncFolder(nb);
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showToast(SnackBar(
        duration: const Duration(seconds: 6),
        content: Text(L.of(context).syncWorkingFileMoved),
      ));
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '$e';
        });
      }
    }
  }

  /// **Move to my server**, when there is a "Just me" server here and the
  /// notebook can go to it: kept on this device, or in a cloud folder (§7k).
  Widget? _moveToServerButton() {
    if (app.moveTargets().isEmpty || !app.canMoveToServer(nb)) return null;
    return OutlinedButton.icon(
      onPressed:
          _busy ? null : () => showMoveToServerDialog(context, app, nb, _title),
      icon: const Icon(Icons.dns_outlined, size: OnoteIcon.sm),
      label: Text(L.of(context).serverMoveButton),
    );
  }

  Widget _linkedCard(SyncStatus status, String? _) {
    final folder = status.folder!;
    // **The log directory, not the container.**
    //
    // This card is about the folder the notebook SYNCS through, and that is
    // the `.onotebook` — which is what `status.folder` was derived from
    // (`isFolderSynced` asks `cloudFolderContaining(notebookLogDir(nb))`).
    // It used to show `notebookPath`, the `.onote` container, and once a
    // notebook is demoted that lives in a local cache instead: *"It says that
    // its in the google drive folder, but then provides a link to a local
    // folder which is kinda confusing. The google drive folder has the folder
    // with all the blobs and everything, however the local one just has the
    // .onote files."* Both statements were true and they were about different
    // directories. The container has its own card below.
    final path = app.notebookLogDir(nb);
    final l = L.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: context.surfaces.success.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(_iconFor(folder.kind), size: 16, color: context.surfaces.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l.syncInYourFolder(folder.name),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 4),
          if (path != null)
            SelectableText(path,
                style: TextStyle(
                    fontSize: 11, color: context.surfaces.textSecondary)),
          const SizedBox(height: 2),
          Text(
            status.hasOtherDevices
                ? l.syncDevicesEdited(status.devices)
                : l.syncNoOtherDevice,
            style:
                const TextStyle(fontSize: 12, height: 1.35),
          ),
          if (cloudCaveat(l, folder.kind) case final caveat?) ...[
            const SizedBox(height: 6),
            Text(caveat,
                style: TextStyle(
                    fontSize: 11, height: 1.35, color: context.surfaces.textSecondary)),
          ],
          const SizedBox(height: 6),
          Row(children: [
            if (path != null)
              TextButton.icon(
                // `folder`, not `file` — and the folder ITSELF, not its
                // parent. `PlatformOpen.file` checks `File(path).existsSync()`,
                // which is false for a directory, so this silently did nothing.
                // The `false` is surfaced now too: a button that cannot say it
                // failed is indistinguishable from one that is broken, which
                // is precisely how this went unnoticed.
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  if (await PlatformOpen.folder(path)) return;
                  messenger.showToast(
                      SnackBar(content: Text(l.syncCouldNotOpen(path))));
                },
                icon: const Icon(Icons.folder_open, size: 16),
                label: Text(l.syncOpenFolder,
                    style: const TextStyle(fontSize: 12)),
              ),
            TextButton.icon(
              onPressed: _busy ? null : () => setState(() => _changing = true),
              icon: const Icon(Icons.drive_file_move_outline, size: 16),
              label: Text(l.syncMoveElsewhere,
                  style: const TextStyle(fontSize: 12)),
            ),
          ]),
          if (_moveToServerButton() case final move?) ...[
            const SizedBox(height: 4),
            move,
          ],
        ],
      ),
    );
  }

  /// Mirrors and backups: a second copy, one way, never read back.
  ///
  /// A backup row has two dropdowns, how often and how many (owner,
  /// 27 November 2026: "be able to adjust how often it keeps backups … how many
  /// backups are kept too in case they want like 2-3 backups only due to the
  /// size").
  Widget _mirrorSection() {
    final targets = app.mirrorsFor(nb);
    final l = L.of(context);
    final own = targets.where((t) => t.isDefault).firstOrNull;
    final ownCopies = app.defaultBackupFolder == null
        ? null
        : app.backupCopiesAt(nb, app.defaultBackupFolder!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // No heading: the disclosure row that opened this is still on screen
        // directly above and already says "Extra copies", in the same size and
        // the same weight.
        const SizedBox(height: 4),
        // **The backup on this device: one switch.** Off until turned on
        // (owner, 1 Dec 2026: "most people wont want them, although they
        // should be super easy to turn on and off"). Off keeps the copies
        // already made, so Restore stays while there are any.
        if (app.defaultBackupFolder != null) ...[
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.history, size: 18),
            title: Text(l.backupOnThisDevice,
                style: const TextStyle(fontSize: 13)),
            value: own != null,
            onChanged: (on) => app.setBackupOnThisDevice(nb, on),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 40),
            child: Wrap(spacing: 12, children: [
              if (own != null) ..._backupChoices(own),
              if (ownCopies != null && ownCopies.count > 0)
                TextButton(
                  onPressed: () => showBackupsOf(context, app, ownCopies.holder),
                  child: Text(l.navRestore),
                ),
            ]),
          ),
          if (app.mirrorTroubleFor(nb)[own?.path] case final why?)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 40),
              child: Text(
                l.syncMirrorUnreachable(why),
                style: TextStyle(
                    fontSize: 11, color: Theme.of(context).colorScheme.error),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        for (final t in targets)
          if (!t.isDefault || app.defaultBackupFolder == null)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            leading: Icon(t.isBackup ? Icons.history : Icons.copy_all_outlined,
                size: 18),
            // The one every notebook gets is named for where it is, not for
            // a folder nobody chose.
            title: Text(t.isDefault ? l.backupOnThisDevice : p.basename(t.path),
                style: const TextStyle(fontSize: 13)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${t.isBackup ? l.syncBackup : l.syncMirror} · ${t.path}',
                  style: const TextStyle(fontSize: 11),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                // How often, and how many: the spread between the copies
                // follows from these (`backupsToRemove`), so there is no
                // third setting for it.
                if (t.isBackup)
                  Wrap(spacing: 12, children: [
                    ..._backupChoices(t),
                    // **The way back.** A whole notebook is restored from
                    // here, as a new notebook beside this one; before this it
                    // was only reachable by browsing to the backup folder
                    // (owner, 1 Dec 2026).
                    if (app.backupCopiesAt(nb, t.path) case final c?
                        when c.count > 0)
                      TextButton(
                        onPressed: () => showBackupsOf(context, app, c.holder),
                        child: Text(l.navRestore),
                      ),
                  ]),
                // **Whether it is actually working.** This row used to say
                // only where the copy was meant to go; a target that had
                // never once succeeded looked exactly like one that always
                // did.
                if (app.mirrorTroubleFor(nb)[t.path] case final why?)
                  Text(
                    l.syncMirrorUnreachable(why),
                    style: TextStyle(
                        fontSize: 11, color: Theme.of(context).colorScheme.error),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.close, size: 16),
              tooltip: l.syncRemoveCopy,
              visualDensity: VisualDensity.compact,
              onPressed: () {
                app.removeMirror(nb, t.path);
                setState(() {});
              },
            ),
          ),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 6, children: [
          detailsAction(
              context,
            icon: Icons.copy_all_outlined,
            label: l.syncAddMirror,
            tooltip: l.syncAddMirrorTip,
            onPressed: _busy ? null : () => _addMirror(backup: false),
          ),
          detailsAction(
              context,
            icon: Icons.history,
            label: l.syncAddBackup,
            tooltip: l.syncAddBackupTip,
            onPressed: _busy ? null : () => _addMirror(backup: true),
          ),
          if (targets.isNotEmpty)
            detailsAction(
              context,
              icon: Icons.sync,
              label: l.syncRunNow,
              onPressed: _busy
                  ? null
                  : () async {
                      // **It says what happened.** It used to give no
                      // feedback of any kind, in either direction, so a
                      // student could not tell a copy that worked from one
                      // that silently failed.
                      setState(() => _busy = true);
                      await app.runMirrors(nb, force: true);
                      if (!mounted) return;
                      setState(() => _busy = false);
                      final bad = app.mirrorTroubleFor(nb);
                      final messenger = ScaffoldMessenger.maybeOf(context);
                      messenger?.showToast(SnackBar(
                        content: Text(bad.isEmpty
                            ? l.syncCopiedTo(targets.length)
                            : l.syncCopiesUnreachable(
                                bad.length, targets.length)),
                      ));
                    },
            ),
        ]),
      ],
    );
  }

  /// How often, and how many: the spread between the copies follows from
  /// these (`backupsToRemove`), so there is no third setting for it.
  List<Widget> _backupChoices(MirrorTarget t) {
    final l = L.of(context);
    return [
      compactChoice<Duration>(
        context,
        MirrorTarget.backupEveryChoices,
        t.every,
        (v) => app.updateMirror(nb, t.path, every: v),
        (v) => backupEveryLabel(l, v),
      ),
      compactChoice<int>(
        context,
        MirrorTarget.backupKeepChoices,
        t.keepVersions,
        (v) => app.updateMirror(nb, t.path, keepVersions: v),
        l.backupKeepCopies,
      ),
    ];
  }

  /// [label], with a spinner turning in the middle of it while [working].
  ///
  /// Reported: "poor feedback given when selecting a cloud folder to sync
  /// with… as the process can sometimes take some time for larger notebooks a
  /// spinner icon where the select button was would be great". Greying the
  /// button was all it did, and a greyed button with nothing moving is not
  /// distinguishable from an app that has frozen.
  ///
  /// **The label keeps its place in the layout** — it still measures, it just
  /// does not paint — so the button is exactly the size it was at rest.
  /// Swapping the text out for the 13px spinner would shrink the button under
  /// the pointer and shuffle the row beside it, and a dialog rearranging
  /// itself while you wait reads as a second thing going wrong.
  static Widget _spinning(bool working, Widget label) => working
      ? Stack(
          alignment: Alignment.center,
          children: [
            Opacity(opacity: 0, child: label),
            // 13 at stroke 2, the size every other spinner in this file uses.
            const SizedBox(
                width: 13,
                height: 13,
                child: CircularProgressIndicator(strokeWidth: 2)),
          ],
        )
      : label;

  Widget _folderTile(CloudFolder f) {
    final caveat = cloudCaveat(L.of(context), f.kind);
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(_iconFor(f.kind), size: 20),
      title: Text(f.label, style: const TextStyle(fontSize: 13)),
      subtitle: Text(
        caveat ?? f.path,
        style: const TextStyle(fontSize: 11, height: 1.3),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: TextButton(
        onPressed: _busy ? null : () => _moveTo(f.path, subfolder: 'Openote'),
        child: _spinning(_busyButton == f.path,
            Text(L.of(context).syncUse, style: const TextStyle(fontSize: 12))),
      ),
    );
  }
}

/// Where this notebook's bytes are, said plainly — and what else is lying
/// around that nothing points at.
///
/// The reason this exists: a notebook can sit on this machine with its logs
/// beside it while old copies of it sit in a cloud folder, and every surface
/// in the app read that as "synced". It wasn't. Naming the two paths is the
/// only answer that can't mislead.
enum _StoragePart { space, locations }

class _StorageSection extends StatefulWidget {
  const _StorageSection(
      {required this.app,
      required this.notebookId,
      required this.part,
      this.actions = const []});
  final AppState app;
  final String notebookId;

  /// Which half: what it takes and the tidying tools (Files and space), or
  /// the exact paths and the storage update (Advanced).
  final _StoragePart part;

  /// More buttons beside Open folder (Move to another folder…).
  final List<Widget> actions;

  @override
  State<_StorageSection> createState() => _StorageSectionState();
}

class _StorageSectionState extends State<_StorageSection> {
  AppState get app => widget.app;
  late Future<NotebookStorage> _storage = app.storageFor(widget.notebookId);
  Future<List<OrphanFile>>? _orphans;
  bool _busy = false;

  /// A size in the reader's language.
  String _bytes(int n) => formatBytes(L.of(context), n);

  @override
  Widget build(BuildContext context) =>
      widget.part == _StoragePart.space ? _space(context) : _locations(context);

  /// **Files and space** (owner, 25 Nov): what the notebook takes, by the
  /// kinds of thing in it rather than by file — one figure called "sync log"
  /// read as waste to clear, when most of it was the notebook's pictures —
  /// then the ways to make it smaller.
  Widget _space(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<NotebookStorage>(
          future: _storage,
          initialData: app.storageIfReady(widget.notebookId),
          builder: (_, snap) {
            final st = snap.data;
            if (st == null) {
              return Text(l.syncMeasuring,
                  style: TextStyle(fontSize: 12, color: s.textSecondary));
            }
            // Every part is a colour, and none is grey: a grey stretch reads as
            // free space, and the pages are usually the biggest part (owner,
            // 26 Nov). Ink for what you wrote, fern for the pictures and
            // files you added, brass for the one heavy kind, and ink's pale
            // tint for the changes kept for sync, which belong to the pages.
            // Style guide §3.8.
            final ink = sectionColorIn(context, 'ink');
            final parts = [
              (l.nbdPartFiles, st.filesBytes, sectionColorIn(context, 'fern'),
                  l.nbdPartFilesTip),
              (l.nbdPartVideos, st.mediaBytes, sectionColorIn(context, 'brass'),
                  l.nbdPartVideosTip),
              (l.nbdPartChanges, st.changesBytes, ink.withValues(alpha: .45),
                  l.nbdPartChangesTip),
              (l.nbdPartPages, st.containerBytes, ink, l.nbdPartPagesTip),
            ].where((x) => x.$2 > 0).toList();
            final total = parts.fold<int>(0, (a, x) => a + x.$2);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Only the half-synced case is said here: whether it syncs at
                // all is the card at the top, and saying it twice was most of
                // the text this fold used to have.
                if (st.containerCloud != null && !st.syncs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              size: 16, color: context.surfaces.danger),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                                l.nbdHalfSynced(st.containerCloud!.name),
                                style: const TextStyle(
                                    fontSize: 12, height: 1.35)),
                          ),
                        ]),
                  ),
                Text(l.nbdSpaceTotal(_bytes(total)),
                    key: const ValueKey('nbd-space-total'),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                if (total > 0)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: SizedBox(
                      key: const ValueKey('nbd-space-bar'),
                      height: 6,
                      // Stretch: a ColoredBox with no child is as tall as the
                      // least it is allowed, which in a centred Row is nothing
                      // — the bar was there and 0 px high.
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        for (final x in parts)
                          Expanded(
                            // At least a sliver, so a small part is seen.
                            flex: (x.$2 * 1000 ~/ total).clamp(12, 1000),
                            child: ColoredBox(color: x.$3),
                          ),
                      ]),
                    ),
                  ),
                const SizedBox(height: 6),
                for (final x in parts)
                  Tooltip(
                    message: x.$4,
                    child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: x.$3,
                            borderRadius: BorderRadius.circular(2)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(x.$1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                      Text(_bytes(x.$2),
                          style: TextStyle(
                              fontSize: 12, color: s.textSecondary)),
                    ]),
                  )),
                const SizedBox(height: 4),
                Text(l.nbdSpaceKeep,
                    style: TextStyle(
                        fontSize: 11, height: 1.35, color: s.textSecondary)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  detailsAction(
              context,
                    icon: Icons.folder_open_outlined,
                    label: l.syncOpenFolder,
                    onPressed: () => _openFolder(st.logPath),
                  ),
                  ...widget.actions,
                ]),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        detailsHeading(context, l.nbdTidyUp),
        const SizedBox(height: 6),
        // One kind of button for every tool, side by side; what each one found
        // or did is said underneath, in the order of the buttons.
        // **One button** (owner, 25 Nov: three of them "all sorta reclaim
        // space"). It does the safe, automatic things in order; the two jobs
        // that need a person's say-so — videos and leftover files — are looked
        // for afterwards and listed below, each with its own delete.
        Wrap(spacing: 6, runSpacing: 6, children: [
          detailsAction(
              context,
            key: const ValueKey('nbd-free-up'),
            icon: Icons.compress,
            label: _freeing ? l.nbdFreeingUp : l.nbdFreeUp,
            busy: _freeing,
            onPressed: _confirmFreeUp,
          ),
        ]),
        for (final r in _freeResults) ...[
          _result(r.text, bad: r.bad),
          if (r.details != null) _details(r.details!),
        ],
        if (_videos != null) _videoList(),
        if (_orphans != null) _orphanList(),
      ],
    );
  }

  /// **Exact locations** and the storage update, under Advanced: the two
  /// paths, for the person who wants to see them, and the one-time update.
  Widget _locations(BuildContext context) {
    final l = L.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<NotebookStorage>(
          future: _storage,
          initialData: app.storageIfReady(widget.notebookId),
          builder: (_, snap) {
            final st = snap.data;
            if (st == null) {
              return Text(l.syncMeasuring,
                  style: TextStyle(
                      fontSize: 12, color: context.surfaces.textSecondary));
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row(l.nbdLocFile, st.containerPath, st.containerBytes,
                    st.containerCloud, isContainer: true),
                const SizedBox(height: 6),
                _row(l.nbdLocFolder, st.logPath, st.logBytes, st.logCloud,
                    missing: !st.logExists),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        detailsHeading(context, l.nbdStorageHeading),
        _storageUpgrade(),
      ],
    );
  }

  Future<void> _openFolder(String dir) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = L.of(context);
    if (await PlatformOpen.folder(dir)) return;
    messenger.showToast(SnackBar(content: Text(l.syncCouldNotOpen(dir))));
  }

  /// What a tool found or did, under the row of tools.
  Widget _result(String text, {bool bad = false}) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(text,
            style: TextStyle(
                fontSize: 11,
                height: 1.35,
                color: bad ? context.surfaces.danger : context.surfaces.textSecondary)),
      );

  Widget _details(String details) => AdvancedDetails(details);


  bool _upgrading = false;
  ContainerDemotion? _upgraded;

  /// The one door to v0.17 Step 8's rename, in both directions.
  ///
  /// **Opt-in, and it stays opt-in.** Nothing runs this on open. Decision 4 of
  /// the plan ships macOS with no human pass, so a one-way v1 → v2 migration
  /// will run for the first time on a platform nobody has driven by hand; the
  /// answer is that the student picks the moment, the app runs indefinitely
  /// without it, and if a problem is ever reported the advice can be "don't
  /// press it yet" rather than "we already did".
  ///
  /// The button that comes back is the inverse, in the same place, because a
  /// rollback nobody can find is not a rollback.
  Widget _storageUpgrade() {
    final done = app.notebookIsDemoted(widget.notebookId);
    final r = _upgraded;
    final l = L.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          detailsAction(
              context,
            icon: done ? Icons.undo : Icons.upgrade,
            busy: _upgrading,
            onPressed: done ? _confirmUndoUpgrade : _confirmUpgrade,
            label: _upgrading
                ? l.syncWorking
                : done
                    ? l.syncStorageUndo
                    : l.syncStorageUpdate,
          ),
          if (r != null)
            _result(
                r.done
                    ? (done ? l.syncStorageUpdated : l.syncStorageReverted)
                    : r.refusal!,
                bad: !r.done),
          if (r?.details != null) _details(r!.details!),
        ],
      ),
    );
  }

  /// The one dialog the plan asks for: honest about what changes, what is kept,
  /// and that it cannot be undone from inside the app.
  ///
  /// Every sentence is a fact about this notebook rather than about the storage
  /// design. No "container", no "SQLite", no "user_version", no file extension —
  /// all of that is in the Advanced fold, which is where the jargon rule
  /// (PLANNING, year-10 bar) puts it.
  Future<void> _confirmUpgrade() async {
    final l = L.of(context);
    final ok = await showOnoteDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.syncUpdateTitle),
        content: DialogScrollBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.syncUpdateBody,
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.syncUpdateIt)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _upgrading = true;
      _upgraded = null;
    });
    final out = await app.demoteContainerToCache(widget.notebookId);
    if (!mounted) return;
    setState(() {
      _upgrading = false;
      _upgraded = out;
      _storage = app.storageFor(widget.notebookId, fresh: true);
    });
  }

  Future<void> _confirmUndoUpgrade() async {
    final l = L.of(context);
    final ok = await showOnoteDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.syncUndoTitle),
        content: Text(
          l.syncUndoBody,
          style: const TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.syncPutBack)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _upgrading = true;
      _upgraded = null;
    });
    final out = await app.undemoteContainerFromCache(widget.notebookId);
    if (!mounted) return;
    setState(() {
      _upgrading = false;
      _upgraded = out;
      _storage = app.storageFor(widget.notebookId, fresh: true);
    });
  }

  bool _freeing = false;
  List<({String text, bool bad, String? details})> _freeResults = const [];

  /// **Free up space**, the one tidy-up button. It is also the only control in
  /// Openote that deletes bytes on purpose (the notebook file's second copy of
  /// every picture, v0.17 Step 7), so it says what happens, and what is kept,
  /// before it runs; and a refusal from any step is shown in full where a
  /// success would be, without stopping the steps that can still run.
  ///
  /// The order matters: the picture step ends with its own compaction, the
  /// handwriting step shrinks pages, and the final compaction collects both.
  Future<void> _confirmFreeUp() async {
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.nbdFreeUpTitle,
        body: l.nbdFreeUpBody,
        confirm: l.nbdFreeUp);
    if (!ok || !mounted) return;
    setState(() {
      _freeing = true;
      _freeResults = const [];
      _videos = null;
      _orphans = null;
    });
    final nb = widget.notebookId;
    var freed = 0;
    final out = <({String text, bool bad, String? details})>[];

    final pics = await app.reclaimContainerBlobs(nb);
    if (pics.done) {
      freed += pics.freed;
    } else {
      out.add((text: pics.refusal ?? l.syncCouldNotTidy, bad: true,
          details: pics.details));
    }
    if (app.inlineInkPageCount(nb) > 0) {
      final ink = await app.convertInkToBinary(nb);
      freed += ink.freed;
      // A run that changed nothing is not good news; say so.
      if (ink.didNothing) {
        out.add((
          text: l.storageShrinkFailed,
          bad: true,
          details: ink.firstError
        ));
      }
    }
    // Off the frame: VACUUM rewrites the whole database.
    final space = await Future(() => app.reclaimFreeSpace(nb));
    if (space.ran) {
      freed += space.freed;
    } else {
      // "Could not run" is not spelled the same as "nothing to do".
      out.add((text: l.syncCouldNotTidy, bad: true, details: space.details));
    }
    if (!mounted) return;
    final storage = app.storageFor(nb, fresh: true);
    final st = await storage;
    if (!mounted) return;
    setState(() {
      _freeing = false;
      _storage = storage;
      _freeResults = [
        (
          text: freed > 0 ? l.syncFreed(_bytes(freed)) : l.nbdFreeUpNothing,
          bad: false,
          details: null
        ),
        ...out,
      ];
      // Then look for the things only a person can decide about.
      if (st.mediaBytes > 0) _videos = app.findUnusedVideos(nb);
      _orphans = app.findOrphanFiles();
    });
  }

  /// The video sweep, once asked for. Null until the user presses the button —
  /// scanning reads every page, every saved version and every device's log,
  /// which is not work to do on the chance the dialog gets opened.
  Future<VideoSweep>? _videos;

  Widget _row(String label, String path, int bytes, CloudFolder? cloud,
      {bool isContainer = false, bool missing = false}) {
    final l = L.of(context);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600)),
            SelectableText(path,
                style: const TextStyle(fontSize: 11, height: 1.3)),
            Row(children: [
              Icon(
                  missing
                      ? Icons.help_outline
                      : cloud != null
                          ? Icons.cloud_done_outlined
                          : Icons.computer_outlined,
                  size: 16,
                  color: cloud != null
                      ? context.surfaces.success
                      : context.surfaces.textSecondary),
              const SizedBox(width: 4),
              Text(
                missing
                    ? l.syncNotCreatedYet
                    : '${cloud?.name ?? l.syncThisComputer} · ${_bytes(bytes)}',
                style: TextStyle(
                    fontSize: 11, color: context.surfaces.textSecondary),
              ),
            ]),
          ],
        ),
      ),
      IconButton(
        icon: const Icon(Icons.folder_open, size: 16),
        visualDensity: VisualDensity.compact,
        tooltip: l.syncOpenFolder,
        // Both branches were broken, for one reason: `PlatformOpen.file`
        // refuses a directory, and `path` here is a directory when this row is
        // the log folder, while `p.dirname` makes one when it is the
        // container. See the note on the "Open folder" button above.
        onPressed: () => _openFolder(isContainer ? p.dirname(path) : path),
      ),
    ]);
  }

  /// What the sweep found, in the words a fifteen-year-old reads once.
  ///
  /// No counts of references, no mention of logs, devices or snapshots: the
  /// only two things the reader needs are how much space this is and what
  /// would go. The caveat says what is being kept in terms of things they have
  /// — a page, the bin, a template, another computer — because that is the
  /// question anyone about to press Delete is actually asking.
  Widget _videoList() => FutureBuilder<VideoSweep>(
        future: _videos,
        builder: (_, snap) {
          final l = L.of(context);
          final s = snap.data;
          if (s == null) {
            return Text(l.syncLookingThroughNotes,
                style: TextStyle(
                    fontSize: 12, color: context.surfaces.textSecondary));
          }
          if (s.refusal != null) {
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(s.refusal!,
                  style: const TextStyle(fontSize: 12, height: 1.35)),
            );
          }
          if (s.unused.isEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(l.syncVideosAllUsed,
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: context.surfaces.textSecondary)),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                  '${l.syncVideosUnused(s.unused.length)}  ·  '
                  '${_bytes(s.freeableBytes)}',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              for (final v in s.unused.take(8))
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(children: [
                    Icon(Icons.movie_outlined,
                        size: 16, color: context.surfaces.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('${v.name}  ·  ${_bytes(v.bytes)}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11)),
                    ),
                  ]),
                ),
              const SizedBox(height: 4),
              Text(
                l.syncVideosCaveat,
                style: TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: context.surfaces.textSecondary),
              ),
              const SizedBox(height: 6),
              detailsAction(
              context,
                danger: true,
                icon: Icons.delete_outline,
                busy: _busy,
                onPressed: () async {
                        setState(() => _busy = true);
                        final freed = await app.deleteUnusedVideos(s.unused);
                        if (!mounted) return;
                        setState(() {
                          _busy = false;
                          _videos =
                              app.findUnusedVideos(widget.notebookId);
                          _storage = app.storageFor(widget.notebookId, fresh: true);
                        });
                        ScaffoldMessenger.of(context).showToast(
                            SnackBar(content: Text(l.syncFreed(_bytes(freed)))));
                      },
                label: l.syncDeleteVideos,
              ),
            ],
          );
        },
      );

  Widget _orphanList() => FutureBuilder<List<OrphanFile>>(
        future: _orphans,
        builder: (_, snap) {
          final l = L.of(context);
          final list = snap.data;
          if (list == null) {
            return Text(l.syncLooking,
                style:
                    TextStyle(fontSize: 12, color: context.surfaces.textSecondary));
          }
          if (list.isEmpty) {
            return Text(l.syncNoLeftovers,
                style:
                    TextStyle(fontSize: 12, color: context.surfaces.textSecondary));
          }
          final safe = list.where((o) => o.safeToDelete).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${l.syncLeftovers(list.length)}  ·  '
                  '${_bytes(list.fold<int>(0, (a, o) => a + o.bytes))}',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              for (final o in list.take(8))
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(children: [
                    Icon(o.isLog ? Icons.history : Icons.description_outlined,
                        size: 16, color: context.surfaces.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('${p.basename(o.path)}  ·  ${_bytes(o.bytes)}'
                          '${o.safeToDelete ? '' : '  ·  ${l.syncSharedFolder}'}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11)),
                    ),
                  ]),
                ),
              const SizedBox(height: 4),
              // Only workspace files are ever deleted from here: a leftover in
              // a SHARED folder may be another device's notebook this machine
              // has never joined, and removing it would destroy data this
              // device never owned.
              Text(
                l.syncLeftoversCaveat,
                style: TextStyle(
                    fontSize: 11, height: 1.35, color: context.surfaces.textSecondary),
              ),
              if (safe.isNotEmpty) ...[
                const SizedBox(height: 6),
                detailsAction(
              context,
                  danger: true,
                  icon: Icons.delete_outline,
                  busy: _busy,
                  onPressed: () async {
                          setState(() => _busy = true);
                          final freed = await app.deleteOrphans(safe);
                          if (!mounted) return;
                          setState(() {
                            _busy = false;
                            _orphans = app.findOrphanFiles();
                            _storage = app.storageFor(widget.notebookId, fresh: true);
                          });
                          ScaffoldMessenger.of(context).showToast(SnackBar(
                              content:
                                  Text(l.syncFreed(_bytes(freed)))));
                        },
                  label: l.syncDeleteLeftovers,
                ),
              ],
            ],
          );
        },
      );
}

/// **The one kind of button in a notebook's details** (owner, 25 Nov: the
/// styling there was mixed). Outlined, an icon and words; a spinner in place
/// of the icon while [busy], and pressing does nothing then. [danger] for the
/// ones that delete.
Widget detailsAction(
  BuildContext context, {
  Key? key,
  required IconData icon,
  required String label,
  required VoidCallback? onPressed,
  bool busy = false,
  bool danger = false,
  String? tooltip,
}) {
  final button = OutlinedButton.icon(
      key: key,
      style: danger
          ? OutlinedButton.styleFrom(foregroundColor: context.surfaces.danger)
          : null,
      onPressed: busy ? null : onPressed,
      icon: busy
          ? const SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(icon, size: 16),
      label: Text(label),
    );
  return tooltip == null ? button : Tooltip(message: tooltip, child: button);
}

/// A small heading inside a fold: the same uppercase label everywhere in the
/// notebook's details.
Widget detailsHeading(BuildContext context, String text) => Text(
    text.toUpperCase(),
    style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: .4,
        color: context.surfaces.textSecondary));

IconData _iconFor(CloudKind k) => switch (k) {
      CloudKind.googleDrive => Icons.add_to_drive,
      CloudKind.oneDrive => Icons.cloud_outlined,
      CloudKind.iCloud => Icons.cloud_queue,
      CloudKind.dropbox => Icons.inventory_2_outlined,
      CloudKind.syncthing || CloudKind.nextcloud => Icons.dns_outlined,
      CloudKind.other => Icons.folder_outlined,
    };

/// Notebooks already sitting in a cloud folder, found by looking rather than
/// by asking.
///
/// The single most useful thing onboarding can do on a second machine is
/// notice the notebook that is already there. Scans one level under each
/// detected cloud folder plus an `Openote` subfolder — deep enough to find
/// what the sync dialog itself creates, shallow enough not to walk somebody's
/// whole Drive.
///
/// **A `.onote` is only offered when its `.onotebook` is beside it — and a
/// lone `.onotebook` is offered on its own.**
///
/// Reported: "there were a bunch of files left over in the folder from deleted
/// notebooks … which meant that when i was running through the setup process
/// it thought there were several notebooks which didnt actually exist." That
/// is this list, and it was trusting a filename. A notebook another device
/// shares through a folder ALWAYS arrives as a pair — `moveNotebookTo` copies
/// the container and the log directory together — so a lone container is
/// never something to join. It is a leftover, and on the real machine there
/// was one 35.9 MB of it, offered beside the live notebook under a name one
/// character different.
///
/// The lone-directory case is the normal one from v0.17 on: sharing a notebook
/// moves the `.onotebook` into the folder and deliberately leaves the container
/// on the machine that made it (v0.17 plan, Step 4). Without this the second
/// device would find nothing at all in a folder that is syncing perfectly well.
/// It still has to *look* like a notebook — `manifest.json` or an `ops/`
/// directory — so an ordinary folder someone named `.onotebook` is not offered.
///
/// Checked by looking rather than by opening: the candidate lives in someone's
/// Drive, and opening a SQLite file to interrogate it writes to it (schema
/// DDL, a `-wal`, a `-shm`) — scanning for leftovers must not create any.
///
/// [searchIn] replaces the detected folders, for tests — the real ones are
/// this machine's actual Drive and OneDrive, which no test may write into.
List<({String name, String path, CloudFolder folder})> findExistingNotebooks({
  List<CloudFolder>? searchIn,
}) {
  final out = <({String name, String path, CloudFolder folder})>[];
  final seen = <String>{};
  for (final cloud in searchIn ?? detectCloudFolders()) {
    for (final root in [cloud.path, p.join(cloud.path, 'Openote')]) {
      final dir = Directory(root);
      if (!dir.existsSync()) continue;
      try {
        for (final e in dir.listSync(followLinks: false)) {
          if (e is Directory && p.extension(e.path) == '.onotebook') {
            // Its container's device is the one that shares it; if that device
            // is running an older build the `.onote` is beside it and the
            // branch below offers that instead, so this must not double up.
            if (File('${p.withoutExtension(e.path)}.onote').existsSync()) {
              continue;
            }
            if (!File(p.join(e.path, 'manifest.json')).existsSync() &&
                !Directory(p.join(e.path, 'ops')).existsSync()) {
              continue;
            }
            if (!seen.add(e.path)) continue;
            out.add((
              name: p.basenameWithoutExtension(e.path),
              path: e.path,
              folder: cloud
            ));
            continue;
          }
          if (e is! File || p.extension(e.path) != '.onote') continue;
          if (!Directory('${p.withoutExtension(e.path)}.onotebook')
              .existsSync()) {
            continue;
          }
          if (!seen.add(e.path)) continue;
          out.add((
            name: p.basenameWithoutExtension(e.path),
            path: e.path,
            folder: cloud
          ));
        }
      } catch (_) {
        // An unreadable cloud folder (offline placeholder, permissions) must
        // not break onboarding.
      }
    }
  }
  return out;
}

/// Backing a notebook with a git remote.
///
/// Shown to everyone but honest about who it is for: it needs git installed
/// and a repository you already have somewhere. On a machine without git it
/// says so and offers nothing, rather than presenting a switch that cannot
/// work.
///
/// The wording avoids the word "backup". This IS a backup in every practical
/// sense, but calling it one invites people to rely on it before they have
/// checked that the remote is reachable, and the failure mode of a backup
/// nobody verified is the worst one there is.
class _GitSection extends StatefulWidget {
  const _GitSection({required this.app});
  final AppState app;

  @override
  State<_GitSection> createState() => _GitSectionState();
}

class _GitSectionState extends State<_GitSection> {
  late final TextEditingController _remote =
      TextEditingController(text: widget.app.gitRemote ?? '');

  Future<void> _pickSshKey() async {
    // **Opened at `~/.ssh`, where the key is.** It is a hidden folder on every
    // platform Openote runs on, so a picker starting anywhere else asks
    // somebody to type a path they cannot see — which is the sort of technical
    // errand this dialog exists to spare them. Falls back to the picker's own
    // default if the folder is not there.
    final home = Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'];
    final ssh = home == null ? null : p.join(home, '.ssh');
    final file = await openFile(
        initialDirectory:
            ssh != null && Directory(ssh).existsSync() ? ssh : null);
    if (file == null) return;
    var path = file.path;
    // **A `.pub` is the wrong half, and picking it is the obvious mistake.**
    // The two files sit side by side with almost the same name, and the one
    // people have seen — the one they paste into a server — is the public
    // one. ssh needs the private key. Where the private counterpart is right
    // there, take it and say nothing: there is no other thing they could have
    // meant, and a failed sync two minutes later explains itself far worse.
    if (path.endsWith('.pub')) {
      final private = path.substring(0, path.length - 4);
      if (File(private).existsSync()) {
        path = private;
      } else if (mounted) {
        ScaffoldMessenger.of(context).showToast(
            SnackBar(content: Text(L.of(context).syncGitPublicKey)));
        return;
      }
    }
    widget.app.setGitSshKey(path);
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    if (widget.app.gitAvailable == null) {
      widget.app.checkGitAvailable();
    }
  }

  @override
  void dispose() {
    _remote.dispose();
    super.dispose();
  }

  AppState get app => widget.app;

  /// An example address, not words: the same in every language.
  static const _exampleRemote = 'https://github.com/you/my-notes.git';

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final available = app.gitAvailable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Same as "Extra copies": the disclosure row above says this already.
        const SizedBox(height: 4),
        Text(
          available == false ? l.syncGitMissing : l.syncGitIntro,
          style: TextStyle(
              fontSize: 12, height: 1.4, color: context.surfaces.textSecondary),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(l.syncGitSwitch, style: const TextStyle(fontSize: 13)),
          subtitle: app.gitStatus == null
              ? null
              : Text(app.gitStatus!,
                  style: TextStyle(
                      fontSize: 11,
                      color: app.gitFailed
                          ? context.surfaces.danger
                          : context.surfaces.textSecondary)),
          value: app.gitEnabled,
          onChanged: available == false || app.gitBusy
              ? null
              : (v) async {
                  await app.setGitEnabled(v, remote: _remote.text);
                  if (mounted) setState(() {});
                },
        ),
        if (app.gitEnabled) ...[
          if (app.gitRemote == null) ...[
            const SizedBox(height: 4),
            _GitHubPublish(
                app: app,
                publish: true,
                onDone: () => setState(() {
                      // The field below is about to become the visible record
                      // of where this notebook lives; it must not still be
                      // showing the empty box the repository was created from.
                      _remote.text = app.gitRemote ?? _remote.text;
                    })),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Divider(color: context.surfaces.border)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(l.syncGitOrExisting,
                    style: TextStyle(
                        fontSize: 11, color: context.surfaces.textSecondary)),
              ),
              Expanded(child: Divider(color: context.surfaces.border)),
            ]),
          ],
          const SizedBox(height: 4),
          TextField(
            controller: _remote,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              isDense: true,
              labelText: l.syncGitRemoteLabel,
              hintText: _exampleRemote,
              helperText: l.syncGitRemoteHelper,
              helperMaxLines: 2,
            ),
            onSubmitted: (v) async {
              await app.setGitEnabled(true, remote: v);
              if (mounted) setState(() {});
            },
            onChanged: (_) => setState(() {}),
          ),
          // **Only for an SSH address.** Most people sync to GitHub over
          // https and will never have heard of a key file; putting the
          // control in front of them is the kind of technical noise this
          // dialog exists to keep out. It appears exactly when the address
          // they have typed is one ssh will handle.
          if (isSshRemote(_remote.text.isEmpty
              ? (app.gitRemote ?? '')
              : _remote.text)) ...[
            const SizedBox(height: 10),
            Row(children: [
              Icon(Icons.key_outlined,
                  size: 15, color: context.surfaces.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  app.gitSshKey == null
                      ? l.syncGitUsualKey
                      : p.basename(app.gitSshKey!),
                  style: const TextStyle(fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              detailsAction(
              context,
                icon: Icons.file_open_outlined,
                onPressed: _pickSshKey,
                label: app.gitSshKey == null
                    ? l.syncGitOtherKey
                    : l.syncGitChange,
              ),
              if (app.gitSshKey != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 15),
                  visualDensity: VisualDensity.compact,
                  tooltip: l.syncGitUsualKeyBack,
                  onPressed: () {
                    app.setGitSshKey(null);
                    setState(() {});
                  },
                ),
            ]),
            Text(
              l.syncGitKeyNote,
              style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: context.surfaces.textSecondary),
            ),
          ],
          const SizedBox(height: 8),
          detailsAction(
              context,
            icon: Icons.sync,
            busy: app.gitBusy,
            label: app.gitBusy ? l.syncGitSyncing : l.syncGitSyncNow,
            onPressed: () async {
              await app.setGitEnabled(true, remote: _remote.text);
              if (mounted) setState(() {});
            },
          ),
          if (!app.githubConnected) ...[
            const SizedBox(height: 4),
            Text(
              l.syncGitNoPassword,
              style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: context.surfaces.textSecondary),
            ),
          ],
        ],
        // The account, wherever the card above is not already offering it:
        // messages send people here to connect, with git on or off. Signing
        // out stays possible on a device that has lost git.
        if (!(app.gitEnabled && app.gitRemote == null) &&
            (available != false || app.githubConnected)) ...[
          const SizedBox(height: 8),
          _GitHubPublish(
              app: app, publish: false, onDone: () => setState(() {})),
        ],
      ],
    );
  }
}

/// The GitHub account, and with [publish] creating the repository too.
///
/// Creating the repository, without leaving the app.
///
/// "I want to be able to create and push my notebook to github from within the
/// app, no extra steps required outside the app."
///
/// One thing genuinely cannot move inside, and it is worth being straight
/// about which: GitHub only issues tokens on its own site, so connecting an
/// account is a visit to one page, once. Everything on either side of that —
/// naming the repository, creating it, pointing the notebook at it, the first
/// push and every sync afterwards — happens here. The button opens the page
/// with the right scope already ticked so there is nothing to get wrong on it
/// but the copying.
class _GitHubPublish extends StatefulWidget {
  const _GitHubPublish(
      {required this.app, required this.publish, required this.onDone});
  final AppState app;

  /// The card for a notebook with no repository yet. Without it, only the
  /// account: connect, or who is signed in and signing out.
  final bool publish;

  /// Called once the account is connected or signed out, or the repository
  /// is made.
  final VoidCallback onDone;

  @override
  State<_GitHubPublish> createState() => _GitHubPublishState();
}

class _GitHubPublishState extends State<_GitHubPublish> {
  late final TextEditingController _name =
      TextEditingController(text: repoNameFor(widget.app.currentNotebook.title));
  final TextEditingController _token = TextEditingController();

  /// Private unless the user says otherwise. These are somebody's notes, and a
  /// public repository of a student's coursework created by a default nobody
  /// read is not a mistake to make on their behalf.
  bool _private = true;
  bool _busy = false;
  String? _error;
  bool _pasting = false;

  @override
  void dispose() {
    _name.dispose();
    _token.dispose();
    super.dispose();
  }

  AppState get app => widget.app;

  Future<void> _connect() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final problem = await app.connectGitHub(_token.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = problem;
      if (problem == null) {
        _pasting = false;
        _token.clear(); // it is stored now; no reason to keep it on screen
      }
    });
    if (problem == null) widget.onDone();
  }

  void _signOut() {
    app.disconnectGitHub();
    setState(() {});
    widget.onDone();
  }

  Future<void> _openTokenPage() async {
    final l = L.of(context);
    // **Only move on if the browser actually opened.** The result was
    // discarded, so a machine with no registered browser flipped straight to
    // "paste your token here" — asking for something the student had never
    // been shown how to get.
    final messenger = ScaffoldMessenger.maybeOf(context);
    final opened = await PlatformOpen.url(GitHubApi.tokenPage);
    if (!mounted) return;
    if (!opened) {
      messenger?.showToast(SnackBar(
        content: Text(l.syncGhNoBrowser(GitHubApi.tokenPage)),
        duration: const Duration(seconds: 10),
      ));
      return;
    }
    setState(() => _pasting = true);
  }

  Future<void> _create() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final problem =
        await app.createGitHubRepo(private: _private, name: _name.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = problem;
    });
    if (problem == null) widget.onDone();
  }

  /// What a GitHub token starts with: a hint, not words.
  static const _tokenHint = 'ghp_…';

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final connected = app.githubConnected;
    final publish = widget.publish;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (publish) ...[
          Row(children: [
            const Icon(Icons.cloud_upload_outlined, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(l.syncGhTitle,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
            ),
            if (connected)
              Text(app.githubLogin!,
                  style: TextStyle(
                      fontSize: 11, color: context.surfaces.textSecondary)),
          ]),
          const SizedBox(height: 8),
        ],
        if (publish && !connected && !_pasting)
          Text(
            l.syncGhIntro,
            style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: context.surfaces.textSecondary),
          ),
        if (publish && !connected && !_pasting) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _openTokenPage,
            icon: const Icon(Icons.open_in_new, size: 15),
            label: Text(l.syncGhConnect, style: const TextStyle(fontSize: 12)),
          ),
        ],
        if (!publish && connected && !_pasting) ...[
          Text(
            l.syncGitSignedIn(app.githubLogin ?? ''),
            style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: context.surfaces.textSecondary),
          ),
          const SizedBox(height: 4),
        ],
        if (!publish && !_pasting)
          Wrap(spacing: 8, runSpacing: 4, children: [
            // Also offered when signed in but refused: a new token replaces
            // the old one.
            if (!connected || app.githubRejected)
              detailsAction(
              context,
                icon: Icons.open_in_new,
                label: l.syncGhConnect,
                onPressed: _openTokenPage,
              ),
            if (connected)
              TextButton(
                onPressed: _busy ? null : _signOut,
                child: Text(l.syncGhSignOut),
              ),
          ]),
        if (_pasting) ...[
          Text(
            l.syncGhPasteSteps,
            style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: context.surfaces.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _token,
            autofocus: true,
            // Obscured because a token is a password in every way that
            // matters, and this dialog gets opened while screen sharing.
            obscureText: true,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              isDense: true,
              labelText: l.syncGhPasteLabel,
              hintText: _tokenHint,
            ),
            onSubmitted: (_) => _connect(),
          ),
          const SizedBox(height: 6),
          Row(children: [
            FilledButton(
              onPressed: _busy ? null : _connect,
              child: Text(_busy ? l.syncGhChecking : l.syncGhConnectButton,
                  style: const TextStyle(fontSize: 12)),
            ),
            TextButton(
              onPressed: _busy ? null : () => setState(() => _pasting = false),
              child: Text(l.commonCancel, style: const TextStyle(fontSize: 12)),
            ),
          ]),
        ],
        if (publish && connected && !_pasting) ...[
          TextField(
            controller: _name,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              isDense: true,
              labelText: l.syncGhRepoName,
            ),
          ),
          const SizedBox(height: 2),
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _private,
            onChanged: _busy ? null : (v) => setState(() => _private = v ?? true),
            title: Text(l.syncGhPrivate, style: const TextStyle(fontSize: 12)),
            subtitle: Text(
              _private ? l.syncGhPrivateYes : l.syncGhPublicWarn,
              style: TextStyle(
                  fontSize: 11,
                  color: _private
                      ? context.surfaces.textSecondary
                      : context.surfaces.danger),
            ),
          ),
          Row(children: [
            FilledButton.icon(
              onPressed: _busy || app.gitBusy ? null : _create,
              icon: _busy || app.gitBusy
                  ? const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.add, size: 15),
              label: Text(_busy || app.gitBusy ? l.syncWorking : l.syncGhCreate,
                  style: const TextStyle(fontSize: 12)),
            ),
            const Spacer(),
            TextButton(
              onPressed: _busy ? null : _signOut,
              child: Text(l.syncGhSignOut, style: const TextStyle(fontSize: 12)),
            ),
          ]),
        ],
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(_error!,
              style: TextStyle(
                  fontSize: 11, height: 1.4, color: context.surfaces.danger)),
        ],
      ],
    );
    if (!publish) return body;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.surfaces.chrome2,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: context.surfaces.border),
      ),
      child: body,
    );
  }
}

/// What other people in this notebook see this computer called.
///
/// **The one genuinely new thing the simplified version history needs**
/// (v0.17 plan, Step 8a). Attribution comes free out of the log — every op
/// already carries the device that wrote it — but a device id is a uuid, and
/// *"last changed by 019fdff4-8c31-7a2e-…"* is worse than saying nothing at
/// all. One field, in the words a question would be asked in, and a default
/// that means nobody has to answer it at first run.
///
/// **The sentence underneath is not decoration.** In a folder-shared notebook
/// `manifest.json` is a synced file, so this name really is visible to everyone
/// in the notebook, and someone typing their own name into it deserves to know
/// that before they do rather than after.
///
/// **One name for this computer, in Settings ▸ Connections** (owner, 25 Nov):
/// it names the computer, not a notebook, so it is set once and written into
/// every notebook here.
class ComputerNameField extends StatefulWidget {
  const ComputerNameField({super.key, required this.app});
  final AppState app;

  @override
  State<ComputerNameField> createState() => _ComputerNameFieldState();
}

class _ComputerNameFieldState extends State<ComputerNameField> {
  // Owned by this State and disposed with it. Building the controller in the
  // parent and disposing it beside an `await` is the defect
  // `dialog_controller_lifetime_test.dart` exists for: the route is popped but
  // its exit transition has not finished, so the field is still mounted and
  // still rebuilding against a dead controller.
  late final TextEditingController _c = TextEditingController(
      text: widget.app.thisComputerName);
  String? _problem;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final ok = widget.app.setThisComputerName(_c.text);
    setState(() => _problem = ok
        ? null
        : L.of(context).syncNameSaveFailed);
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _c,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              isDense: true,
              labelText: L.of(context).syncNameLabel,
            ),
            onEditingComplete: _save,
            onTapOutside: (_) => _save(),
          ),
          const SizedBox(height: 4),
          Text(
            L.of(context).syncNameNote,
            style: TextStyle(
                fontSize: 11, height: 1.35, color: context.surfaces.textSecondary),
          ),
          if (_problem != null) ...[
            const SizedBox(height: 4),
            Text(_problem!,
                style:
                    TextStyle(fontSize: 11, color: context.surfaces.danger)),
          ],
        ],
      );
}

/// The notebook's name as the heading of its details; click it to rename.
///
/// The pointer over it is the text cursor, because a click starts typing, and
/// Enter or a click elsewhere keeps the new name. An empty name is refused by
/// keeping the old one.
class _NameHeading extends StatefulWidget {
  const _NameHeading({required this.app, required this.notebook});
  final AppState app;
  final NotebookRef notebook;

  @override
  State<_NameHeading> createState() => _NameHeadingState();
}

class _NameHeadingState extends State<_NameHeading> {
  final _ctl = TextEditingController();
  bool _editing = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _start() {
    _ctl.text = widget.notebook.title;
    _ctl.selection =
        TextSelection(baseOffset: 0, extentOffset: _ctl.text.length);
    setState(() => _editing = true);
  }

  Future<void> _commit() async {
    if (!_editing) return;
    final v = _ctl.text.trim();
    setState(() => _editing = false);
    if (v.isEmpty || v == widget.notebook.title) return;
    await widget.app.renameNotebook(widget.notebook.id, v);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final app = widget.app;
    final id = widget.notebook.id;
    final hidden = app.isNotebookHidden(id);
    const style = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
    return Row(children: [
      Expanded(
        child: _editing
            ? TextField(
                controller: _ctl,
                autofocus: true,
                style: style,
                decoration: const InputDecoration(isDense: true),
                onSubmitted: (_) => _commit(),
                onTapOutside: (_) => _commit(),
              )
            : Semantics(
                button: true,
                label: l.nbRename,
                child: MouseRegion(
                  cursor: SystemMouseCursors.text,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _start,
                    child: Text(widget.notebook.title,
                        style: style,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
      ),
      const SizedBox(width: 6),
      // The eye: shown in the sidebar or hidden from it. Hiding changes
      // nothing else — the notebook stays open and syncing.
      IconButton(
        tooltip: hidden ? l.nbdShow : l.nbdHide,
        isSelected: hidden,
        icon: Icon(hidden ? Icons.visibility_off_outlined
            : Icons.visibility_outlined, size: 18),
        onPressed: () => app.setNotebookHidden(id, !hidden),
      ),
    ]);
  }
}

/// The notebook's colour: the eight on the wheel the sections use. Its
/// icon and its row take it, and its new sections start from it.
class _ColourSwatches extends StatelessWidget {
  const _ColourSwatches({required this.app, required this.notebookId});
  final AppState app;
  final String notebookId;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final current = app.notebookColour(notebookId);
    // The chosen one carries a tick, so colour is never the only sign of
    // which it is (style guide §9).
    return Wrap(spacing: 4, runSpacing: 4, children: [
      for (final h in sectionPalette)
        IconTap(
          icon: h.token == current ? Icons.check_circle : Icons.circle,
          label: l.nbdColour(colourName(l, h.token)),
          size: 22,
          width: 32,
          height: 32,
          color: sectionColorIn(context, h.token),
          onPressed: () => app.setNotebookColour(notebookId, h.token),
        ),
    ]);
  }
}

/// A colour on the wheel, by name, in the reader's language.
String colourName(L l, String token) => switch (token) {
      'coral' => l.colourCoral,
      'brass' => l.colourBrass,
      'lime' => l.colourLime,
      'fern' => l.colourFern,
      'sky' => l.colourSky,
      'ink' => l.colourInk,
      'orchid' => l.colourOrchid,
      'rose' => l.colourRose,
      _ => token,
    };

/// **Pull changes automatically**, and whether it is actually working. One
/// switch for every notebook, so it lives in Settings ▸ Connections (owner,
/// 25 Nov) rather than in one notebook's details.
class PullChangesSetting extends StatelessWidget {
  const PullChangesSetting({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final l = L.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tooltip(
                message: l.syncAutoPullHint,
                child: SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: app.autoSync,
                  // Deliberately not awaited here: the switch must move under
                  // the finger. Anything that goes on to touch the folder
                  // awaits `setAutoSync` itself.
                  onChanged: (v) => unawaited(app.setAutoSync(v)),
                  title:
                      Text(l.syncAutoPull, style: const TextStyle(fontSize: 13)),
                ),
              ),
              // **Say whether it is actually working.** Reported twice: a
              // change "doesnt really ever get reflected on the other
              // machine", and nothing said whether the watcher was armed.
              Row(children: [
                Icon(
                    app.watchingForChanges
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 14,
                    color: app.watchingForChanges
                        ? context.surfaces.success
                        : context.surfaces.danger),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    !app.watchingForChanges
                        ? _whyNotWatching(l, app.notWatchingReason!)
                        : app.lastForeignSignalAt == null
                            ? l.syncNoChanges
                            : l.syncLastChangeSeen(
                                timeAgo(l, app.lastForeignSignalAt!)),
                    style: TextStyle(
                        fontSize: 11,
                        height: 1.35,
                        color: context.surfaces.textSecondary),
                  ),
                ),
              ]),
            ],
          );
        },
      );
}
