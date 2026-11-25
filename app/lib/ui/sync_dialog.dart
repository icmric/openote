/// Sync, mirrors and backups — where a notebook's files live.
///
/// The whole mechanism is one idea: put the notebook where a sync client can
/// already see it. No sign-in, no permissions grant, no account, and nothing
/// exposed to the network by Openote.
///
/// The dialog has two faces, because "not set up yet" and "set up" are
/// different questions. Showing the folder chooser to someone who already
/// picked a folder reads as though nothing happened — which is exactly what it
/// did read as.
library;

import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/platform_open.dart';
import '../l10n/formats.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/git_sync.dart' show isSshRemote;
import '../store/media_gc.dart' show VideoSweep;
import '../store/repository.dart'
    show BlobReclaim, ContainerDemotion, SpaceReclaim;
import '../sync/cloud_folders.dart';
import '../sync/github_api.dart';
import '../sync/mirrors.dart';
import '../sync/saf_folder.dart' show SafFolder, safAvailable;
import '../theme/onote_theme.dart';
import 'device_class.dart' show isTouchPlatform;
import 'notebook_manager.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'toast.dart';

Future<void> showSyncDialog(BuildContext context, AppState app) async {
  final nb = app.notebookId;
  if (nb == null) return;
  await showOnoteDialog<void>(
    context: context,
    builder: (_) => _SyncDialog(app: app, notebookId: nb),
  );
}

/// What a cloud folder's own app needs setting, in the reader's language, or
/// null when it needs nothing. The settings named are the cloud app's own,
/// so Openote can only say where they are.
String? cloudCaveat(L l, CloudKind kind) => switch (kind) {
      CloudKind.googleDrive => l.cloudCaveatGoogleDrive,
      CloudKind.oneDrive => l.cloudCaveatOneDrive,
      CloudKind.iCloud => l.cloudCaveatICloud,
      CloudKind.dropbox => l.cloudCaveatDropbox,
      CloudKind.syncthing || CloudKind.nextcloud => l.cloudCaveatSelfHosted,
      CloudKind.other => null,
    };

/// Why changes are not being watched for, in words.
String _whyNotWatching(L l, NotWatchingReason why) => switch (why) {
      NotWatchingReason.logDisabled => l.syncWhyNotLogOff,
      NotWatchingReason.switchedOff => l.syncWhyNotSwitchedOff,
      NotWatchingReason.noNotebook => l.syncWhyNotNoNotebook,
      NotWatchingReason.noLog => l.syncWhyNotNoLog,
      NotWatchingReason.noOpsFolder => l.syncWhyNotNoOps,
      NotWatchingReason.unwatchable => l.syncWhyNotUnwatchable,
    };

/// The foldable halves of the dialog.
enum _Pane { git, mirrors, storage }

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

/// How tall the Sync dialog's body may grow in a window [windowHeight] tall:
/// most of it, less the title and the buttons, and never less than enough to
/// read a group without scrolling.
@visibleForTesting
double syncDialogBodyHeight(double windowHeight) =>
    (windowHeight * 0.8 - 170).clamp(260.0, double.infinity).toDouble();

class _SyncDialog extends StatefulWidget {
  const _SyncDialog({required this.app, required this.notebookId});
  final AppState app;
  final String notebookId;

  @override
  State<_SyncDialog> createState() => _SyncDialogState();
}

class _SyncDialogState extends State<_SyncDialog> {
  AppState get app => widget.app;
  String get nb => widget.notebookId;

  late List<CloudFolder> _folders = detectCloudFolders();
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
  static const String _chooserButton = 'the folder picker';

  /// Show the folder chooser even when already synced — "move this somewhere
  /// else" is a real thing to want.
  bool _changing = false;

  /// Which of the folded sections is open, if any. One at a time: the whole
  /// point is that the dialog is short enough to read.
  _Pane? _open;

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
            Text(l.syncMovedCaveatNote(folderName),
                style: TextStyle(
                    fontSize: 12, color: context.surfaces.textSecondary)),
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

  static const String _driveButton = 'put in drive';
  static const String _nowButton = 'send now';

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
                label: Text(l.syncChooseDriveFolder),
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
        color: (failed ? OnoteColors.danger : OnoteColors.success)
            .withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(failed ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
                size: 18,
                color: failed ? OnoteColors.danger : OnoteColors.success),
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
        nb, MirrorTarget(path: dir, keepVersions: backup ? 10 : 0));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final status = app.syncStatus(nb);
    final path = app.notebookPath(nb);
    // A notebook synced through git is still not in a cloud folder, so the
    // folder chooser is still the answer to a question it has not been asked.
    final drive = _onPhone;
    final showChooser = !drive && (!status.isFolderSynced || _changing);

    return AlertDialog(
      title: Row(children: [
        Icon(status.icon, size: 18, color: status.isSynced ? OnoteColors.success : null),
        const SizedBox(width: 8),
        // Given only the room that is left, so a narrow screen shortens the
        // words rather than running them off the side.
        Flexible(
          child: Text(status.isSynced ? l.syncTitleSyncing : l.syncTitleSetUp,
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ]),
      content: SizedBox(
        // #42: "small and crowded". 480 by 460 was a small part of a
        // 1920 by 1025 window, so the width grew and the height became a share
        // of the window: a big screen shows the whole thing, a small one
        // scrolls. A phone's narrower dialog clamps the width on its own.
        width: 560,
        // **Bounded.** This was a SingleChildScrollView with no height
        // constraint, so on a synced notebook with git on, two backups and the
        // storage figures open it measured well over a viewport — the dialog
        // filled the window and every answer was somewhere in a long scroll.
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: syncDialogBodyHeight(MediaQuery.sizeOf(context).height)),
          // **Listening.** Nothing here subscribed to AppState: every value it
          // reads — the status, gitStatus, gitBusy — was a snapshot refreshed
          // only by an explicit setState after a click. A sync that finished
          // on the 60-second timer, or a status written by a background push,
          // updated the state and left this dialog showing the old one.
          child: ListenableBuilder(
            listenable: app,
            builder: (context, _) => DialogScrollBody(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // `isFolderSynced`, not `isSynced`. This card is about a FOLDER
              // — it names one, and it offers "move it elsewhere" — and since
              // git started counting as synced, a git-only notebook reached it
              // with no folder to name. Same null assertion that took the
              // status chip down.
              // On a phone the cloud is a folder in Google Drive reached through
              // Android's own picker, so the card for that stands where the
              // computer's folder chooser would.
              if (drive) _driveCard(status),
              if (!drive && status.isFolderSynced) _linkedCard(status, path),
              if (!drive && status.isFolderSynced) const SizedBox(height: 4),
              if (!drive) _containerInCloudCard(),
              if (!drive && !status.isFolderSynced)
                Text(
                  l.syncIntro,
                  style: const TextStyle(fontSize: 13, height: 1.45),
                ),
              if (showChooser) ...[
                const Divider(height: 22),
                if (_changing)
                  Text(l.syncMoveElsewhereHeading,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                if (_folders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l.syncNoCloudFolders,
                      style: const TextStyle(fontSize: 12, height: 1.4),
                    ),
                  )
                else
                  ..._folders.map(_folderTile),
                const SizedBox(height: 6),
                Row(children: [
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _chooseFolder,
                    icon: const Icon(Icons.folder_open, size: 18),
                    label: _spinning(_busyButton == _chooserButton,
                        Text(l.syncChooseFolder)),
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
                const SizedBox(height: 12),
                Text(_error!,
                    style:
                        const TextStyle(fontSize: 12, color: OnoteColors.danger)),
              ],
              const SizedBox(height: 12),
              _ComputerNameField(app: app, notebookId: nb),
              // ── The rest, folded away until asked for.
              //
              // These four are separate questions — "where are the files",
              // "keep it in git", "make me copies", "check for changes on my
              // own" — and only one of them is ever the reason someone opened
              // this. Stacked open they were four screens of controls and
              // prose above the fold, which is what "very cluttered and hard
              // to read" describes. One opens at a time.
              const Divider(height: 22),
              // Git and extra copies go to places a phone has no way to reach
              // (a program, a folder path), so on a phone they are not offered
              // rather than offered and failing.
              if (!drive)
              _Disclosure(
                icon: Icons.commit,
                title: l.syncGitTitle,
                // The subtitle answers the question without opening anything,
                // which is most of what a collapsed section is for.
                subtitle: app.gitEnabled
                    ? (app.gitRemote == null
                        ? l.syncGitLocalOnly
                        : SyncStatus(
                                folder: null,
                                devices: 1,
                                mirrors: 0,
                                gitRemote: app.gitRemote)
                            .gitLabel!)
                    : l.commonOff,
                open: _open == _Pane.git,
                onTap: () => setState(
                    () => _open = _open == _Pane.git ? null : _Pane.git),
                child: _GitSection(app: app),
              ),
              if (!drive)
              _Disclosure(
                icon: Icons.folder_copy_outlined,
                title: l.syncCopiesTitle,
                subtitle: app.mirrorsFor(nb).isEmpty
                    ? l.syncCopiesNone
                    : l.syncCopiesCount(app.mirrorsFor(nb).length),
                open: _open == _Pane.mirrors,
                onTap: () => setState(() =>
                    _open = _open == _Pane.mirrors ? null : _Pane.mirrors),
                child: _mirrorSection(),
              ),
              _Disclosure(
                icon: Icons.sd_storage_outlined,
                title: l.syncFilesTitle,
                subtitle: l.syncFilesSubtitle,
                open: _open == _Pane.storage,
                onTap: () => setState(() =>
                    _open = _open == _Pane.storage ? null : _Pane.storage),
                child: _StorageSection(app: app, notebookId: nb),
              ),
              const Divider(height: 12),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: app.autoSync,
                onChanged: _busy
                    ? null
                    : (v) {
                        // setAutoSync notifies listeners itself; wrapping it in
                        // setState would notify during a build.
                        //
                        // Deliberately not awaited HERE: the toggle must move
                        // under the finger, and it notifies before the watcher
                        // has finished stopping. Anything that goes on to
                        // touch the folder must await it instead — the future
                        // exists for exactly that, and dropping it everywhere
                        // is what broke on Windows.
                        unawaited(app.setAutoSync(v));
                        setState(() {});
                      },
                title: Text(l.syncAutoPull,
                    style: const TextStyle(fontSize: 13)),
                subtitle: Text(l.syncAutoPullHint,
                    style: const TextStyle(fontSize: 11)),
              ),
              // **Say whether it is actually working.**
              //
              // Reported twice: "it seems like that change doesnt really ever
              // get reflected on the other machine". Whether the watcher was
              // armed, whether anything had arrived, and whether a pull had
              // run were all invisible — so the only way to diagnose it was to
              // press the button and guess. A switch that claims to watch
              // should be able to say that it is.
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 4),
                child: Row(children: [
                  Icon(
                      app.watchingForChanges
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 14,
                      color: app.watchingForChanges
                          ? OnoteColors.success
                          : OnoteColors.danger),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      app.watchingForChanges
                          ? [
                              l.syncWatching,
                              app.lastForeignSignalAt == null
                                  ? l.syncNothingArrived
                                  : l.syncLastChangeSeen(
                                      timeAgo(l, app.lastForeignSignalAt!)),
                              if (app.lastPullAt != null)
                                l.syncLastPull(timeAgo(l, app.lastPullAt!),
                                    app.lastSyncPull),
                            ].join(' ')
                          : l.syncNotWatching(_whyNotWatching(
                              l, app.notWatchingReason!)),
                      style: TextStyle(
                          fontSize: 11,
                          height: 1.35,
                          color: context.surfaces.textSecondary),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 6),
              // The old version of this ended "Openote never talks to a
              // server itself … nothing is exposed to the network by
              // Openote". That was true when folder sync was the only route
              // and it stopped being true the moment git and the GitHub API
              // shipped. A privacy claim that has quietly become false is
              // worse than no claim at all.
              if (!drive)
              Text(
                l.syncOwnServer,
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
            ],
          ),
            ),
          ),
        ),
      ),
      actions: [
        // Reported: adding a notebook is hard to find. This dialog is where
        // people arrive when they are thinking about *where their notebooks
        // live*, so "add another one" belongs in the same thought — even
        // though the manager is the surface that owns it. One Row, because
        // AlertDialog.actions is an OverflowBar and a Spacer there throws.
        Row(children: [
          // Given the room that is left, so that on a phone the two buttons share
          // the width instead of running off the side of the dialog.
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.library_add_outlined, size: 18),
                label: Text(l.syncAddNotebook,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                onPressed: _busy
                    ? null
                    : () async {
                        final navigator = Navigator.of(context);
                        final ctx = context;
                        navigator.pop();
                        if (ctx.mounted) await showNotebookManager(ctx, app);
                      },
              ),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: Text(l.commonClose),
          ),
        ]),
      ],
    );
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
        color: OnoteColors.danger.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.warning_amber_rounded,
                size: 16, color: OnoteColors.danger),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l.syncWorkingFileTitle(folder.name),
                  style: OnoteType.uiStrong),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            l.syncWorkingFileBody(folder.name),
            style: const TextStyle(fontSize: 12.5, height: 1.45),
          ),
          const SizedBox(height: 8),
          Row(children: [
            FilledButton.icon(
              onPressed: _busy ? null : _moveContainerOut,
              icon: const Icon(Icons.drive_file_move_outline, size: 18),
              label: Text(l.syncMoveWorkingFileOut(folder.name)),
            ),
          ]),
          if (path != null)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              title: Text(l.commonDetailsAdvanced,
                  style: const TextStyle(fontSize: 12.5)),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: SelectableText(
                    '$path\n\n${l.syncWorkingFileDetails}',
                    style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontFamilyFallback: onoteFontFallback,
                        fontSize: 11),
                  ),
                ),
              ],
            ),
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
        color: OnoteColors.success.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(_iconFor(folder.kind), size: 16, color: OnoteColors.success),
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
        ],
      ),
    );
  }

  /// Mirrors and backups: a second copy, one way, never read back.
  Widget _mirrorSection() {
    final targets = app.mirrorsFor(nb);
    final l = L.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // No heading: the disclosure row that opened this is still on screen
        // directly above and already says "Extra copies", in the same size and
        // the same weight.
        const SizedBox(height: 2),
        Text(
          l.syncMirrorsIntro,
          style: TextStyle(
              fontSize: 12, height: 1.4, color: context.surfaces.textSecondary),
        ),
        const SizedBox(height: 6),
        for (final t in targets)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            leading: Icon(t.isBackup ? Icons.history : Icons.copy_all_outlined,
                size: 18),
            title: Text(p.basename(t.path), style: const TextStyle(fontSize: 13)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${t.isBackup ? l.syncBackupKeeps(t.keepVersions) : l.syncMirror} · ${t.path}',
                  style: const TextStyle(fontSize: 11),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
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
        Row(children: [
          TextButton.icon(
            onPressed: _busy ? null : () => _addMirror(backup: false),
            icon: const Icon(Icons.copy_all_outlined, size: 16),
            label: Text(l.syncAddMirror, style: const TextStyle(fontSize: 12)),
          ),
          TextButton.icon(
            onPressed: _busy ? null : () => _addMirror(backup: true),
            icon: const Icon(Icons.history, size: 16),
            label: Text(l.syncAddBackup, style: const TextStyle(fontSize: 12)),
          ),
          if (targets.isNotEmpty)
            TextButton(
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
              child: Text(l.syncRunNow, style: const TextStyle(fontSize: 12)),
            ),
        ]),
      ],
    );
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
class _StorageSection extends StatefulWidget {
  const _StorageSection({required this.app, required this.notebookId});
  final AppState app;
  final String notebookId;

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
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.syncWhereLives,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        FutureBuilder<NotebookStorage>(
          future: _storage,
          builder: (_, snap) {
            final s = snap.data;
            if (s == null) {
              return Text(l.syncMeasuring,
                  style: TextStyle(
                      fontSize: 12, color: context.surfaces.textSecondary));
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row(l.syncRowNotes, s.containerPath, s.containerBytes,
                    s.containerCloud, isContainer: true),
                const SizedBox(height: 6),
                _row(l.syncRowLog, s.logPath, s.logBytes, s.logCloud,
                    missing: !s.logExists),
                // Said separately because it is the number that can be
                // gigabytes: a video copied into the notebook lives in the
                // sync log directory, so without this line three hours of
                // lectures read as "sync log · 4.1 GB".
                if (s.mediaBytes > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 92, top: 2),
                    child: Text(l.syncMediaIncluded(_bytes(s.mediaBytes)),
                        style: TextStyle(
                            fontSize: 11,
                            color: context.surfaces.textSecondary)),
                  ),
                const SizedBox(height: 8),
                Text(
                  s.syncs
                      ? l.syncStateSyncs(s.logCloud!.name)
                      : s.containerCloud != null
                          ? l.syncStateHalf(s.containerCloud!.name)
                          : app.gitRemoteFor(widget.notebookId) != null
                              // Git is a second way of being somewhere else,
                              // and this used to flatly deny it — telling
                              // someone whose notes had just been pushed to
                              // GitHub that they were on this computer only.
                              ? l.syncStateGit(
                                  app.gitRemoteFor(widget.notebookId)!)
                              : l.syncStateLocal,
                  style: const TextStyle(fontSize: 12, height: 1.4),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        // Reclaiming space, which is not the same job as finding leftovers.
        // Deleting a big import frees SQLite pages, but the FILE keeps its
        // high-water mark and the write-ahead log keeps whatever it grew to —
        // measured at 742 free pages and a 4 MB WAL on a real notebook. There
        // was no way to ask for either back.
        Row(children: [
          TextButton.icon(
            onPressed: _reclaiming
                ? null
                : () async {
                    setState(() => _reclaiming = true);
                    // Off the frame: VACUUM rewrites the whole database.
                    final r = await Future(
                        () => app.reclaimFreeSpace(widget.notebookId));
                    if (!mounted) return;
                    setState(() {
                      _reclaiming = false;
                      _reclaimed = r;
                      _storage = app.storageFor(widget.notebookId);
                    });
                  },
            icon: _reclaiming
                ? const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.compress, size: 16),
            label: Text(
                _reclaiming
                    ? l.syncCompacting
                    : _reclaimed == null
                        ? l.syncReclaimSpace
                        // "Could not run" is no longer spelled the same as
                        // "nothing to do": a compaction that died on a full
                        // disk or a locked file used to say "Nothing to
                        // reclaim" and the user had no way to tell.
                        : !_reclaimed!.ran
                            ? l.syncCouldNotTidy
                            : _reclaimed!.freed == 0
                                ? l.syncNothingToReclaim
                                : l.syncReclaimed(_bytes(_reclaimed!.freed)),
                style: TextStyle(
                    fontSize: 12,
                    color: _reclaimed?.ran == false ? OnoteColors.danger : null)),
          ),
          if (_orphans == null)
            TextButton.icon(
              onPressed: () => setState(
                  () => _orphans = app.findOrphanFiles()),
              icon: const Icon(Icons.cleaning_services_outlined, size: 16),
              label: Text(l.syncFindLeftovers,
                  style: const TextStyle(fontSize: 12)),
            ),
        ]),
        // Converting handwriting is offered only when there is handwriting to
        // convert, and it says how much: an action whose effect nobody can see
        // beforehand reads as a risk rather than a saving. New ink has been
        // binary since v0.11; this is for pages written before it.
        if (_inkPages == null)
          const SizedBox.shrink()
        else if (_inkPages! > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(children: [
              TextButton.icon(
                onPressed: _converting
                    ? null
                    : () async {
                        setState(() {
                          _converting = true;
                          _inkResult = null;
                        });
                        final r =
                            await app.convertInkToBinary(widget.notebookId);
                        if (!mounted) return;
                        setState(() {
                          _converting = false;
                          _inkResult = r;
                          _inkPages =
                              app.inlineInkPageCount(widget.notebookId);
                          _storage = app.storageFor(widget.notebookId);
                        });
                      },
                icon: _converting
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.gesture, size: 16),
                label: Text(
                    _converting
                        ? l.syncConvertingInk
                        : l.syncShrinkInk(_inkPages!),
                    style: const TextStyle(fontSize: 12)),
              ),
              if (_inkResult != null)
                Expanded(
                  child: Text(_inkResult!.describe(_bytes),
                      style: TextStyle(
                          fontSize: 11,
                          height: 1.35,
                          // A run that changed nothing is not good news, and
                          // showing it in the same grey as a success is how it
                          // went unnoticed for 45 seconds.
                          color: _inkResult!.didNothing
                              ? OnoteColors.danger
                              : context.surfaces.textSecondary)),
                ),
            ]),
          ),
        // Offered only on a notebook that HAS videos, for the same reason the
        // handwriting button is: an action whose effect nobody can see
        // beforehand reads as a risk rather than a saving.
        //
        // A button, not automatic housekeeping, and that is the rule stated at
        // the top of `AppState`'s housekeeping section — only work that is
        // reversible in effect happens on its own, and deleting does not
        // qualify, because "the cost of being wrong is somebody's notes and
        // the cost of asking is one click".
        FutureBuilder<NotebookStorage>(
          future: _storage,
          builder: (_, snap) {
            if ((snap.data?.mediaBytes ?? 0) == 0 && _videos == null) {
              return const SizedBox.shrink();
            }
            if (_videos != null) return _videoList();
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton.icon(
                onPressed: () => setState(
                    () => _videos = app.findUnusedVideos(widget.notebookId)),
                icon: const Icon(Icons.videocam_off_outlined, size: 16),
                label: Text(l.syncCheckVideos,
                    style: const TextStyle(fontSize: 12)),
              ),
            );
          },
        ),
        _tidyPictures(),
        _storageUpgrade(),
        if (_orphans != null) _orphanList(),
      ],
    );
  }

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
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: _upgrading
                ? null
                : (done ? _confirmUndoUpgrade : _confirmUpgrade),
            icon: _upgrading
                ? const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(done ? Icons.undo : Icons.upgrade, size: 16),
            label: Text(
                _upgrading
                    ? l.syncWorking
                    : done
                        ? l.syncStorageUndo
                        : l.syncStorageUpdate,
                style: const TextStyle(fontSize: 12)),
          ),
          if (r != null)
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 4),
              child: Text(
                  r.done
                      ? (done ? l.syncStorageUpdated : l.syncStorageReverted)
                      : r.refusal!,
                  style: TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      color: r.done
                          ? context.surfaces.textSecondary
                          : OnoteColors.danger)),
            ),
          if (r?.details != null)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              title: Text(L.of(context).commonDetailsAdvanced,
                  style: const TextStyle(fontSize: 12.5)),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: SelectableText(r!.details!,
                      style: const TextStyle(
                          fontFamily: 'JetBrains Mono', fontSize: 11)),
                ),
              ],
            ),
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
              child: Text(l.syncNotNow)),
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
      _storage = app.storageFor(widget.notebookId);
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
      _storage = app.storageFor(widget.notebookId);
    });
  }

  bool _reclaiming = false;
  SpaceReclaim? _reclaimed;

  bool _tidying = false;
  BlobReclaim? _tidied;

  /// The button that removes the notebook file's second copy of every picture
  /// (v0.17 Step 7), and the sentence that goes with whatever happened.
  ///
  /// **This is the only control in Openote that deletes bytes on purpose**, so
  /// the copy is written to the same rule as the rest of the app — plain words,
  /// no jargon, technical detail folded away — with one addition: it says what
  /// is removed *and* what is kept, before it is pressed, because "reclaim
  /// space" tells a student nothing about what they are about to lose.
  ///
  /// Refusals are shown in exactly the same place as successes, in full. Every
  /// gate exists because something without it destroyed real data, and a
  /// refusal a user cannot read is a bug report that never gets filed.
  Widget _tidyPictures() {
    final r = _tidied;
    final l = L.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: _tidying ? null : _confirmTidyPictures,
            icon: _tidying
                ? const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.photo_library_outlined, size: 16),
            label: Text(
                _tidying ? l.syncCheckingPictures : l.syncTidyPictures,
                style: const TextStyle(fontSize: 12)),
          ),
          if (r != null)
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 4),
              child: Text(
                  r.done
                      ? l.syncPicturesDone(_bytes(r.freed), r.checked)
                      : r.refusal!,
                  style: TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      color: r.done
                          ? context.surfaces.textSecondary
                          : OnoteColors.danger)),
            ),
          if (r?.details != null)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              title: Text(L.of(context).commonDetailsAdvanced,
                  style: const TextStyle(fontSize: 12.5)),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: SelectableText(r!.details!,
                      style: const TextStyle(
                          fontFamily: 'JetBrains Mono', fontSize: 11)),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _confirmTidyPictures() async {
    final l = L.of(context);
    final ok = await showOnoteDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.syncTidyTitle),
        content: Text(
          l.syncTidyBody,
          style: const TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.syncRemoveExtraCopy)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _tidying = true;
      _tidied = null;
    });
    final out = await app.reclaimContainerBlobs(widget.notebookId);
    if (!mounted) return;
    setState(() {
      _tidying = false;
      _tidied = out;
      _storage = app.storageFor(widget.notebookId);
    });
  }

  /// The video sweep, once asked for. Null until the user presses the button —
  /// scanning reads every page, every saved version and every device's log,
  /// which is not work to do on the chance the dialog gets opened.
  Future<VideoSweep>? _videos;

  bool _converting = false;
  InkConversionResult? _inkResult;

  /// How many pages still hold handwriting as JSON.
  ///
  /// Counted once in [initState] and again after a conversion — not in
  /// `build`. It is a LIKE scan over the page mirror, and the section now sits
  /// inside a `ListenableBuilder`, so a per-build query would run it on every
  /// notifyListeners the app makes.
  int? _inkPages;

  @override
  void initState() {
    super.initState();
    _inkPages = app.inlineInkPageCount(widget.notebookId);
  }

  Widget _row(String label, String path, int bytes, CloudFolder? cloud,
      {bool isContainer = false, bool missing = false}) {
    final l = L.of(context);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        width: 62,
        child: Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: .4,
                color: context.surfaces.textSecondary)),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                      ? OnoteColors.success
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
        tooltip: l.syncOpenContainingFolder,
        // Both branches were broken, for one reason: `PlatformOpen.file`
        // refuses a directory, and `path` here is a directory when this row is
        // the log folder, while `p.dirname` makes one when it is the
        // container. See the note on the "Open folder" button above.
        onPressed: () async {
          final dir = isContainer ? p.dirname(path) : path;
          final messenger = ScaffoldMessenger.of(context);
          if (await PlatformOpen.folder(dir)) return;
          messenger.showToast(SnackBar(content: Text(l.syncCouldNotOpen(dir))));
        },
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
              TextButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        final freed = await app.deleteUnusedVideos(s.unused);
                        if (!mounted) return;
                        setState(() {
                          _busy = false;
                          _videos =
                              app.findUnusedVideos(widget.notebookId);
                          _storage = app.storageFor(widget.notebookId);
                        });
                        ScaffoldMessenger.of(context).showToast(
                            SnackBar(content: Text(l.syncFreed(_bytes(freed)))));
                      },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: Text(
                    l.syncDeleteVideos(
                        s.unused.length, _bytes(s.freeableBytes)),
                    style: const TextStyle(fontSize: 12)),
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
          final safeBytes = safe.fold<int>(0, (a, o) => a + o.bytes);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.syncLeftovers(list.length),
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
              if (safe.isNotEmpty)
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          final freed = await app.deleteOrphans(safe);
                          if (!mounted) return;
                          setState(() {
                            _busy = false;
                            _orphans = app.findOrphanFiles();
                            _storage = app.storageFor(widget.notebookId);
                          });
                          ScaffoldMessenger.of(context).showToast(SnackBar(
                              content:
                                  Text(l.syncReclaimedToast(_bytes(freed)))));
                        },
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: Text(
                      l.syncDeleteLeftovers(safe.length, _bytes(safeBytes)),
                      style: const TextStyle(fontSize: 12)),
                ),
            ],
          );
        },
      );
}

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
                      color: app.gitStatus!.startsWith('Could not')
                          ? OnoteColors.danger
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
              TextButton(
                onPressed: _pickSshKey,
                child: Text(
                    app.gitSshKey == null ? l.syncGitOtherKey : l.syncGitChange,
                    style: const TextStyle(fontSize: 12)),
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
          Row(children: [
            TextButton.icon(
              onPressed: app.gitBusy
                  ? null
                  : () async {
                      await app.setGitEnabled(true, remote: _remote.text);
                      if (mounted) setState(() {});
                    },
              icon: app.gitBusy
                  ? const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync, size: 16),
              label: Text(app.gitBusy ? l.syncGitSyncing : l.syncGitSyncNow,
                  style: const TextStyle(fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            app.githubConnected
                ? l.syncGitSignedIn(app.githubLogin ?? '')
                : l.syncGitNoPassword,
            style: TextStyle(
                fontSize: 11, height: 1.4, color: context.surfaces.textSecondary),
          ),
        ],
      ],
    );
  }
}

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
  const _GitHubPublish({required this.app, required this.onDone});
  final AppState app;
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
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.surfaces.chrome2,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: context.surfaces.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          if (!connected && !_pasting)
            Text(
              l.syncGhIntro,
              style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: context.surfaces.textSecondary),
            ),
          if (!connected && !_pasting) ...[
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () async {
                // **Only move on if the browser actually opened.** The result
                // was discarded, so a machine with no registered browser
                // flipped straight to "paste your token here" — asking for
                // something the student had never been shown how to get.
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
              },
              icon: const Icon(Icons.open_in_new, size: 15),
              label: Text(l.syncGhConnect, style: const TextStyle(fontSize: 12)),
            ),
          ],
          if (!connected && _pasting) ...[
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
          if (connected) ...[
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
                        : OnoteColors.danger),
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
                onPressed: _busy
                    ? null
                    : () {
                        app.disconnectGitHub();
                        setState(() {});
                      },
                child: Text(l.syncGhSignOut, style: const TextStyle(fontSize: 12)),
              ),
            ]),
          ],
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(_error!,
                style: const TextStyle(
                    fontSize: 11, height: 1.4, color: OnoteColors.danger)),
          ],
        ],
      ),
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
class _ComputerNameField extends StatefulWidget {
  const _ComputerNameField({required this.app, required this.notebookId});
  final AppState app;
  final String notebookId;

  @override
  State<_ComputerNameField> createState() => _ComputerNameFieldState();
}

class _ComputerNameFieldState extends State<_ComputerNameField> {
  // Owned by this State and disposed with it. Building the controller in the
  // parent and disposing it beside an `await` is the defect
  // `dialog_controller_lifetime_test.dart` exists for: the route is popped but
  // its exit transition has not finished, so the field is still mounted and
  // still rebuilding against a dead controller.
  late final TextEditingController _c = TextEditingController(
      text: widget.app.thisComputerLabel(widget.notebookId));
  String? _problem;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final ok =
        widget.app.setThisComputerLabel(widget.notebookId, _c.text);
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
                    const TextStyle(fontSize: 11, color: OnoteColors.danger)),
          ],
        ],
      );
}
