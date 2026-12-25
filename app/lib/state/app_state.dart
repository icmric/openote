/// What the app knows and everything it can change: the open notebook, its
/// sections and pages, the open page's boxes, undo, saving and syncing.
///
/// Screens read [AppState] and call it; they never write to a notebook
/// themselves. It is large because so much meets here, and it is being split: a
/// part with its own subject lives in its own file beside this one
/// (`chart_ops.dart`, `own_devices_state.dart` and others). Put something new in
/// such a file, not here.
library;

import 'dart:async';
import 'chart_ops.dart';
import 'dart:convert';
import 'dart:io' hide Directory, File, FileMode, FileStat,
    FileSystemEntity, FileSystemEntityType, FileSystemException,
    OSError, RandomAccessFile;

import '../store/fs.dart';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:flutter/material.dart'; // ThemeMode + widgets
import 'package:path/path.dart' as p;
import 'package:super_clipboard/super_clipboard.dart'
    show Formats, SystemClipboard;

import '../canvas/align_guides.dart';
import '../canvas/canvas_controller.dart';
import '../canvas/ink_shapes.dart';
import '../core/startup_args.dart' show joinLinkParts;
import '../core/engine.dart';
import '../core/ids.dart';
import '../core/onote_ffi.dart';
import '../core/text_fold.dart';
import '../core/secret_store.dart';
import '../core/open_target.dart'
    show isOpenoteWorkingCopy, notebookFolderNamedBy;
import '../editor/live_markdown_controller.dart' show LiveMarkdownController;
import '../editor/onote_text_editor.dart';
import '../export/block_clipboard.dart' show writeBlocksToSystemClipboard;
import '../export/md_common.dart' show plainLine;
import '../export/onenote_import.dart' show oneNoteLineHeight;
import '../l10n/l10n.dart';
import '../model/block_metrics.dart';
import '../model/diagram_walk.dart';
import '../model/flowchart.dart';
import '../model/history.dart';
import '../model/inline_atom.dart';
import '../math/active_math.dart';
import '../math/evaluate.dart';
import '../math/linear_math.dart';
import '../export/import_job.dart';
import '../onenote/graph_auth.dart';
import '../onenote/graph_client.dart';
import '../onenote/graph_import.dart';
import '../onenote/unfinished_import.dart';
import '../onenote/graph_links.dart';
import '../model/models.dart';
import 'class_sidebar.dart';
import '../model/table_conversion.dart';
import '../store/database.dart'
    show NotebookFileMissing, NotebookFileProblem, notebookFileProblem;
import '../core/bytes.dart' show sha256Hex;
import '../store/history_store.dart';
import '../sync/default_backup_switch.dart';
import '../sync/device_label.dart';
import '../sync/format_gate.dart';
import '../store/media_gc.dart';
import '../store/media_store.dart';
import '../ink/ink_codec.dart';
import '../ink/ink_storage.dart';
import '../sync/materializer.dart';
import '../sync/earlier_versions.dart';
import '../sync/git_sync.dart';
import '../editor/inline_table.dart' show tableColumnWidths;
import '../editor/case_toggle.dart' show changeCase, wordAt;
import '../editor/list_editing.dart';
import '../core/pen_buttons.dart';
import '../markdown/md_syntax.dart';
import '../api/mcp_connect.dart';
import '../code/code_runner.dart' show kCodeRunWarningVersion;
import '../markdown/md_cards.dart';
import '../model/card_upgrade.dart';
import '../api/mcp_server.dart';
import '../update/app_update.dart';
import '../sync/github_api.dart';
import '../store/repository.dart';
import '../math/math_editor.dart';
import '../theme/section_palette.dart';
import '../theme/appearances.dart';
import '../theme/tokens.dart';
import '../core/onote_text.dart' show EnglishDialect, TextFinding;
import '../spell/writing_language.dart';
import 'ui_scale.dart';
import 'notebook_search.dart';
import 'page_protection.dart';
import '../model/tags.dart';
import '../spell/spell_checker.dart';
import '../spell/review_marks.dart' show reviewColor;
import '../spell/writing_review.dart';
import 'hint_ledger.dart';
import 'own_devices_state.dart';
import 'planner_state.dart';
import 'study_state.dart';
import '../sync/device_identity.dart';
import '../sync/device_seq.dart';
import '../sync/folder_bridge.dart';
import '../sync/server_account.dart';
import '../sync/server_archive_auto.dart';
import '../sync/server_setup.dart' show newRecoveryCode;
import '../sync/server_bridge.dart';
import '../sync/server_client.dart'
    show ServerProblem, ServerSession, reconnectWait;
import '../sync/server_import.dart';
import '../sync/server_inbox.dart' show ServerNotebookState;
import '../sync/server_presence.dart' show HereNow, Presence;
import '../sync/server_blocks.dart';
import '../sync/server_sharing.dart';
import '../sync/server_wire.dart' show serverOrigin;
import '../sync/folder_publish.dart';
import '../sync/folder_watch.dart';
import '../sync/saf_folder.dart';
import '../sync/op.dart';
import '../sync/op_log.dart';
import '../sync/page_snapshot.dart';
import '../sync/pull_pipeline.dart';
import '../sync/remote_apply.dart';
import '../sync/undo_rebase.dart';
import '../sync/cloud_folders.dart';
import '../sync/mirrors.dart';
import '../sync/sync_recorder.dart';
import '../sync/version_choices.dart';

enum Tool { select, text, pen, highlighter, eraser, lasso }

/// How the eraser removes ink (INK-6).
enum EraserMode {
  /// Rub points out; surviving runs split into new strokes. The precise mode.
  area,

  /// Any touched stroke is removed whole — OneNote's default, and the fast way
  /// to delete a scribbled-out word.
  stroke;

  // The names live in `lib/l10n/labels.dart` as `EraserModeLabel.label(L)`.
}

/// Whether a finger draws when an ink tool is selected (INK-1 / INK-4).
enum TouchDrawing {
  /// Draw with touch only on a machine where **no pen has ever been used**.
  /// The default: a touch-only tablet can still ink (INK-1), and anybody who
  /// has ever picked up a pen here gets a finger that navigates instead of a
  /// palm that draws.
  auto,

  /// Always draw with touch, even with a stylus present.
  always,

  /// Never draw with touch; fingers only pan and pinch. OneNote's strict
  /// behaviour, and what Openote used to do unconditionally.
  never;

  // The names live in `lib/l10n/labels.dart` as `TouchDrawingLabel.label(L)`:
  // a `const` enum cannot take a `BuildContext`, and a getter that silently
  // returns English is the one thing `l10n_test.dart` cannot see.
}

/// A right-hand panel's width: where it starts, and how far it can be dragged
/// either way (style guide §7c). Review writing starts a little wider, because
/// each item carries a sentence and its suggestions.
double kPanelDefaultWidth(SidePanelKind k) =>
    k == SidePanelKind.review ? 340 : 320;
const double kPanelMin = 280;
const double kPanelMax = 560;

/// The least width the page keeps beside a panel. Narrower than this and the
/// panel is drawn as a sheet over the lower part of the window instead.
const double kPanelMinCanvas = 460;

/// A panel sheet's height as a share of the window, where it starts and how
/// far it can be dragged. Never so tall that the page above it goes.
const double kPanelSheetDefault = 0.5;
const double kPanelSheetMin = 0.25;
const double kPanelSheetMax = 0.8;

/// The panels that can occupy the right-hand slot (style guide §7c).
///
/// An enum rather than five booleans, so "which panel is open" has exactly one
/// answer and cannot be five contradictory ones.
enum SidePanelKind {
  study,
  planner,
  tags,
  outline,
  links,
  // Every spelling, grammar and punctuation suggestion on the page. Drawn as a
  // side panel on a wide window and as a sheet over the lower half of a narrow
  // one.
  review;

  // The names, which the toggle's tooltip and the panel's header both say,
  // are in `lib/l10n/labels.dart` as `SidePanelKindLabel.label(L)`.
}

/// One tagged line, as the rollup and the planner both need it.
///
/// A typedef over a record rather than a class: it carries no behaviour, and
/// three call sites had already written the field list out by hand — which is
/// how [blockId] came to be missing from it for as long as nothing needed to
/// write back to the tag. Naming it means adding a field is one edit.
typedef TaggedLine = ({
  String pageId,
  String pageTitle,
  String blockId,
  NoteTag tag,
  String text,
});

/// What came of being handed a notebook file from outside the app — the
/// command line, or a double-click in the file manager.
enum OpenNotebookOutcome {
  /// It is on screen now.
  opened,

  /// It was already the notebook on screen. Nothing to do but come to the
  /// front.
  alreadyOpen,

  /// It came from outside the workspace, so Openote took a copy — and the
  /// user has to be told, because their edits now go to the copy.
  copiedIn,

  /// Nothing at that path.
  notFound,

  /// Something at that path, but not one of our notebooks.
  notANotebook,

  /// It should have worked and didn't. [OpenNotebookResult.details] carries
  /// the technical reason.
  failed,
}

/// The answer to "open this notebook", in the words the app will actually use.
///
/// Two fields on purpose. [message] is the whole story for the person reading
/// it and contains no path, no exception and no jargon; [details] is the path
/// and the raw error, which the UI puts behind an Advanced fold. A stack trace
/// on screen is the failure mode this type exists to prevent.
/// Work in progress that closing the window would cut short, such as a long
/// copy of a video into the notebook ([AppState.holdExit]).
class ExitHold {
  const ExitHold({required this.ask, required this.stop});

  /// Asks the person; true means stop it and close.
  final Future<bool> Function() ask;

  /// Stops the work and returns once it has cleaned up after itself.
  final Future<void> Function() stop;
}

/// A restore was planned against a history that has since moved on
/// ([AppState.applyRestore] wrote nothing).
class RestoreStale implements Exception {
  const RestoreStale();
}

/// The open page as JSON text: its props, and each block in order. What an
/// undo step takes another device's change against (`undo_rebase.dart`).
typedef _PageTexts = ({String page, List<({String id, String json})> blocks});

/// What became of an Undo after a restore ([AppState.undoRestore]).
enum UndoRestore {
  done,

  /// Someone changed the same things since the restore, so nothing was done.
  changedSince,

  /// It couldn't be worked out from the history, so nothing was done.
  failed,
}

class OpenNotebookResult {
  const OpenNotebookResult(this.outcome, this.message, {this.details});

  final OpenNotebookOutcome outcome;

  /// One or two plain sentences. Safe to show to anybody.
  final String message;

  /// The path, and the exception when there was one. Never shown unless asked
  /// for.
  final String? details;

  /// True when the notebook the user named is now the open one.
  bool get ok =>
      outcome == OpenNotebookOutcome.opened ||
      outcome == OpenNotebookOutcome.alreadyOpen ||
      outcome == OpenNotebookOutcome.copiedIn;
}

/// Something Openote could not write down, in the words it will actually use.
///
/// The same three-part split as [OpenNotebookResult], for the same reason: a
/// person reading `FileSystemException: ... errno = 13` learns nothing they
/// can act on. [short] is the status-bar chip, [message] says what happened
/// and what to do about it, and [details] is the raw error — behind an
/// Advanced fold, never on the bar.
///
/// [toString] deliberately returns [message], so that any surface which
/// interpolates a problem into a string still cannot leak an exception.
class SaveProblem {
  /// A problem in words given here. For the few that carry someone else's
  /// sentence (the notebook list's lock) or exist only for a test.
  const SaveProblem(
      {required String short, required String message, this.details})
      : kind = null,
        count = 0,
        _short = short,
        _message = message;

  /// One of the problems Openote knows how to say in every language.
  const SaveProblem.of(SaveProblemKind this.kind,
      {this.count = 0, this.details, String? message})
      : _short = null,
        _message = message;

  /// Which problem this is, when it is one [shortIn] and [messageIn] can
  /// translate. Null for a problem built from words.
  final SaveProblemKind? kind;

  /// How many things it is about, for the kinds that count (missing pictures).
  final int count;

  final String? _short;
  final String? _message;

  /// The exception, for the Advanced fold and for a bug report.
  final String? details;

  /// A few words for the status bar. No path, no exception. In English; a
  /// screen says [shortIn] instead.
  String get short => shortIn(_english);

  /// One to three plain sentences: what happened, what it costs, what to do.
  /// In English, for logs and tests; a screen says [messageIn] instead.
  String get message => messageIn(_english);

  static final L _english = lookupL(const Locale('en'));

  /// [short] in the language of [l].
  String shortIn(L l) => switch (kind) {
        null => _short!,
        SaveProblemKind.notAdded => l.saveProblemNotAddedShort,
        SaveProblemKind.notOnDrive => l.saveProblemNotOnDriveShort,
        SaveProblemKind.notRecorded => l.saveProblemNotRecordedShort,
        SaveProblemKind.pageNotSaved => l.saveProblemPageShort,
        SaveProblemKind.picturesMissing => l.saveProblemPicturesShort,
        SaveProblemKind.listLocked => l.saveProblemListLockedShort,
        SaveProblemKind.madeByNewer => l.saveProblemNewerShort,
        SaveProblemKind.listNotSaved => l.saveProblemListShort,
      };

  /// [message] in the language of [l]. A message given in words — the lock's
  /// own sentence — is said as it was given.
  String messageIn(L l) =>
      _message ??
      switch (kind!) {
        SaveProblemKind.notAdded => l.saveProblemNotAdded,
        SaveProblemKind.notOnDrive => l.syncDriveFailedBody,
        SaveProblemKind.notRecorded => l.saveProblemNotRecorded,
        SaveProblemKind.pageNotSaved => l.saveProblemPage,
        SaveProblemKind.picturesMissing => l.saveProblemPictures(count),
        SaveProblemKind.madeByNewer => l.saveProblemNewer,
        SaveProblemKind.listNotSaved => l.saveProblemList,
        SaveProblemKind.listLocked => l.saveProblemListLocked,
      };

  @override
  String toString() => message;
}

/// The problems [SaveProblem.of] can name, each with its words in every
/// language in `lib/l10n`.
enum SaveProblemKind {
  notAdded,
  notOnDrive,
  notRecorded,
  pageNotSaved,
  picturesMissing,
  listLocked,
  madeByNewer,
  listNotSaved,
}

/// Why a notebook was not taken off this computer
/// ([AppState.removeNotebookFromThisComputer]); the manager says each in words.
/// Why a notebook can only be read, for the line above its page
/// ([AppState.readOnlyWhy]).
enum ReadOnlyWhy {
  /// The person may view it but not change it.
  viewOnly,

  /// They were removed from it, or the device was signed out.
  noAccess,

  /// Another copy of Openote is using this device's place on the server.
  takenOver,

  /// It moved to the server from a cloud folder this device wrote in, and
  /// this device cannot carry on its earlier edits there.
  movedHere,

  /// This device changed since it joined.
  otherId,

  /// Anything else: a newer format, an archived or paused notebook.
  other,
}

enum RemoveRefusal { notFound, notInCloud, lastNotebook, unsaved, unsent }

/// Why other devices' changes are not being watched for
/// ([AppState.notWatchingReason]); the Sync dialog says each in words.
enum NotWatchingReason {
  logDisabled,
  switchedOff,
  noNotebook,
  noLog,
  noOpsFolder,
  unwatchable,
}

/// How many steps Shift with the arrow keys has gone, across and down, through
/// the looks of the things [on].
typedef LookKeys = ({String on, int across, int down});

/// App-wide state. Deliberately simple (ChangeNotifier) for the MVP; the
/// domain layer beneath it is what carries forward.
class AppState extends ChangeNotifier
    implements StudyDocument, PlannerDocument, OwnDevicesHost {
  AppState(this._repo, {DocumentEngine? engine})
      : engine = engine ?? _selectEngine(_repo) {
    // Forwarded, not replaced. Every surface listens to `AppState`, so the
    // extraction must not change who wakes up when a card is graded — the
    // point of E3 is to give state an owner, not to renegotiate rebuilds in
    // the same pass. Narrowing a listener to `app.study` is now possible and
    // is a separate, checkable change.
    study.addListener(notifyListeners);
  }

  final Repository _repo;
  final DocumentEngine engine;

  /// Use the Rust core when its native library is linked, else the pure-Dart
  /// engine. Chosen once at construction — the app depends only on the seam.
  static DocumentEngine _selectEngine(Repository repo) {
    final core = OnoteCore.instance;
    return core != null ? RustEngine(repo, core) : MirrorEngine(repo);
  }

  // ── Storage facade ───────────────────────────────────────────────────
  //
  // `_repo` is private, and these are the only ways into it from outside this
  // class. That is not tidiness. ADR-0006 puts an append-only operation log
  // underneath persistence, and a log is only correct if it observes *every*
  // mutation — the failure mode of a second write path is not a crash but a
  // log that is quietly incomplete, which surfaces much later as a device that
  // won't converge. One funnel now is what makes "rebuild the container from
  // the log and compare" a usable check later.
  //
  // Widgets previously reached `app.repo` directly for blob reads inside
  // `build()`, and both importers wrote through it and then hand-patched
  // `app.nodes` — so any invariant on `nodes` was silently bypassed by import.

  /// Bytes of a blob in the current notebook, or null.
  Uint8List? blob(String hash) {
    final nb = notebookId;
    if (nb == null) return null;
    final bytes = _repo.getBlob(nb, hash);
    // A notebook read from a Drive folder holds its text and not its pictures:
    // a picture the page needs is fetched now, in the background, and the view
    // that is showing a placeholder is told when it arrives.
    if (bytes == null) _bridgeFor(nb)?.want(hash, _bytesMayHaveArrived);
    return bytes;
  }

  /// **Bumped when bytes that were not readable a moment ago may be now.**
  ///
  /// The two halves of a blob travel separately: an op carries the hash, mime
  /// and size, and the bytes arrive as their own file in the shared folder.
  /// So a page routinely opens holding a reference to a picture whose bytes
  /// are still in flight, and [blob] answers null for it — correctly, and
  /// only for the moment.
  ///
  /// Nothing told the picture when that moment passed. A view that had read
  /// null once kept its placeholder until its State was destroyed outright —
  /// a page switch, a pull bumping `docRevision`, or a restart — which is the
  /// shape of the report this exists to fix: *"I sometimes can't see the
  /// imported images on the canvas. They usually load after a minute or two
  /// or after restarting openote."* A minute or two is the git cycle; the
  /// restart is the restart.
  ///
  /// A counter rather than a stream of hashes because the question a view has
  /// is not "did MY bytes arrive" but "is it worth asking again", and the
  /// cheap honest answer to that is "something landed since you last looked".
  /// See `ImageBlockView`, which re-reads only when this has moved — a blob
  /// read is synchronous and megabytes wide, so retrying on every rebuild
  /// would reinstate the page-switch stall its deferred queue exists to stop.
  int get blobRevision => _blobRevision;
  int _blobRevision = 0;

  /// Say that bytes arrived, for a test.
  ///
  /// The real callers are a pull, a repair pass and the held-blob sweep —
  /// none of which a widget test can drive without a second device and a
  /// folder full of half-delivered files. This is the event itself, so the
  /// test exercises the same path the app does rather than a stand-in.
  @visibleForTesting
  void debugBytesArrived() => _bytesMayHaveArrived();

  void _bytesMayHaveArrived() {
    // **Guarded, because every caller is asynchronous.** A pull, a repair pass
    // and a retry timer all reach here, and all of them can land after the
    // notebook was closed or the app torn down — where `notifyListeners`
    // throws. The counter still moves: a view built afterwards should see that
    // something arrived, and it costs nothing to say so.
    _blobRevision++;
    if (!_disposed) notifyListeners();
  }

  /// Store bytes in the current notebook, returning the content hash.
  String addBlob(Uint8List bytes, String mime) =>
      importBlob(notebookId!, bytes, mime);

  /// [addBlob] for the interactive routes — paste, drag-and-drop, the Insert
  /// menu — returning null instead of throwing when the bytes could not be
  /// written.
  ///
  /// `writeBlob` throws synchronously on a full disk, a read-only folder or a
  /// cloud directory that is offline, and every one of those used to escape
  /// into a fire-and-forget async gap: the paste simply did nothing, with not
  /// a word on screen. Losing the thing the user just added is the one
  /// failure that must be VISIBLE, so it surfaces through [saveError] — the
  /// same plain-words status-bar chip every other write failure uses — and
  /// the caller skips creating a block that would reference bytes nothing
  /// holds.
  String? tryAddBlob(Uint8List bytes, String mime) {
    try {
      final hash = addBlob(bytes, mime);
      if (_blobWriteError != null) {
        // The write path works again; a stale notice would outlive the
        // problem it described.
        _blobWriteError = null;
        notifyListeners();
      }
      return hash;
    } catch (e) {
      debugPrint('[openote] could not store pasted/dropped bytes: $e');
      _blobWriteError =
          SaveProblem.of(SaveProblemKind.notAdded, details: '$e');
      notifyListeners();
      return null;
    }
  }

  /// The last failed paste/drop, until one succeeds. See [tryAddBlob].
  SaveProblem? _blobWriteError;

  /// Every notebook in the workspace (registry order).
  List<NotebookRef> get notebooks => _repo.notebooks;

  /// The open notebook's registry entry.
  NotebookRef get currentNotebook =>
      _repo.notebooks.firstWhere((n) => n.id == notebookId);

  /// Read a page of the current notebook without making it the active page —
  /// used by exporters, which walk every page in turn.
  @override
  PageData readPage(String id) => _repo.readPage(notebookId!, id);

  @override
  PageData readPageShared(String id) => _repo.readPageShared(notebookId!, id);

  @override
  Set<String> pageIdsWithTags() => notebookId == null
      ? const {}
      : _repo.pageIdsWithTags(notebookId!).toSet();

  @override
  Set<String> pageIdsWithCards() => notebookId == null
      ? const {}
      : _repo.pageIdsWithCards(notebookId!).toSet();

  @override
  Set<String> allBlockIds({Set<String>? onPages}) => notebookId == null
      ? const {}
      : _repo.allBlockIds(notebookId!, onPages: onPages);

  /// Search across the notebooks in the sidebar, for the search box.
  late final NotebookSearch search = NotebookSearch(this, _repo);

  /// Re-read the tree from storage into [nodes], bumping [nodesRevision].
  /// Replaces the `app.nodes = repo.loadNodes(id)` line that used to be copied
  /// at every mutation site, importers included.
  void reloadNodes() {
    _binItems = null;
    if (notebookId != null) nodes = _repo.loadNodes(notebookId!);
  }

  /// How many things are in the recycle bin right now: deleted notebooks, and
  /// the deleted pages, sections and groups of the open one. The navigator
  /// shows it on the bin, so it is asked for on every redraw; the count of
  /// items is therefore kept until the tree is reloaded, which is what every
  /// delete, restore and purge does, rather than asked of the store each time.
  int get binCount {
    if (notebookId == null) return trashedNotebooks.length;
    _binItems ??= _repo.loadDeletedNodes(notebookId!).length;
    return _binItems! + trashedNotebooks.length;
  }

  int? _binItems;

  // ── Read access to ANY notebook, for the external API (spec 14) ───────
  //
  // The API resolves ids across the whole workspace; the open notebook is
  // answered from live state by the tools layer, these read the store.

  List<TreeNode> readNodesOf(String nb) => _repo.loadNodes(nb);

  PageData readPageOf(String nb, String pageId) => _repo.readPage(nb, pageId);

  /// Bytes of a blob in ANY notebook, or null (for moving content between
  /// notebooks; [blob] is the open notebook's, with its fetch-on-demand).
  Uint8List? blobOf(String nb, String hash) => _repo.getBlob(nb, hash);

  /// Every node [nb] holds a row for, in its recycle bin or not.
  Set<String> nodeIdsIn(String nb) => _repo.nodeIdsIn(nb);

  /// **A picture that was already gone**, so moving the words that name it
  /// loses nothing: [nb] is not in a cloud or shared folder (where a missing
  /// picture may still be on its way from another device), and there is no
  /// file for it and no copy in the notebook file. A file that is there but
  /// cannot be read is NOT this: that one could still be lost.
  ///
  /// Found on the owner's edge-case page (1 Dec): a text box holding
  /// `![a picture](sha256:000…)`, a picture that never had any bytes, stopped
  /// a whole merge however many real pictures were removed.
  bool pictureGoneForGood(String nb, String hash) =>
      !livesInSharedFolder(nb) && _repo.blobAbsentEverywhere(nb, hash);

  /// The workspace folder, where a new notebook is made. A merge into a new
  /// notebook measures the room left here.
  String get workspacePath => _repo.workspaceDir.path;

  /// The notebook whose tree holds [nodeId], or null. Ids are unique, so this
  /// is what lets a dragged section say where it came from.
  String? notebookOfNode(String nodeId) {
    for (final n in _repo.notebooks) {
      if (treeOf(n.id).any((t) => t.id == nodeId)) return n.id;
    }
    return null;
  }

  List<({String pageId, String snippet})> searchPagesOf(
          String nb, String query) =>
      _repo.searchPageContent(nb, query);

  // ── The MCP server (spec 14): AI tools reading and writing notes ──────

  McpServer? _mcpServer;
  bool mcpEnabled = false;
  String? mcpToken;
  int? mcpPort;
  String? mcpError;

  /// Whether the server actually bound — not whether it was asked to. The
  /// AI dialog says "Ready" off this, and only this.
  bool get mcpListening => _mcpServer?.running ?? false;

  /// When an AI helper last reached the server; see [McpServer.lastRequest].
  /// Null until the server has been started at least once.
  ValueListenable<DateTime?>? get mcpLastRequest => _mcpServer?.lastRequest;

  /// Hand the app a server a test has already started, **without** going
  /// through [setMcpEnabled] — which rewrites the `openote` entry in every
  /// AI client config on the machine running the test.
  @visibleForTesting
  void debugUseMcpServer(McpServer server) {
    _mcpServer = server;
    mcpEnabled = true;
    mcpPort = server.port;
    notifyListeners();
  }

  /// Turn the local MCP server on or off. Off is the default forever; on
  /// generates a bearer token once and binds 127.0.0.1 (spec 14 §4). The
  /// chosen port persists so pasted client configs stay valid.
  Future<void> setMcpEnabled(bool on) async {
    mcpError = null;
    if (!on) {
      mcpEnabled = false;
      await _mcpServer?.stop();
      _repo.setSetting('mcp', {'enabled': false, 'token': mcpToken});
      notifyListeners();
      return;
    }
    mcpToken ??= '${newId()}${newId()}'.replaceAll('-', '');
    _mcpServer ??= McpServer(this);
    try {
      mcpPort = await _mcpServer!
          .start(token: mcpToken!, preferredPort: mcpPort ?? 27191);
      mcpEnabled = true;
      _repo.setSetting(
          'mcp', {'enabled': true, 'token': mcpToken, 'port': mcpPort});
      // Keep any connection the user made current — the port can move
      // when another app holds it. No-op for everyone who never pressed
      // Connect.
      refreshConnectedClients(port: mcpPort!, token: mcpToken!);
    } catch (e) {
      mcpEnabled = false;
      mcpError = '$e';
    }
    notifyListeners();
  }

  /// Update-through-app: set when launch found a newer release. The
  /// command bar shows its button off this; null means current or the
  /// check failed (offline etc.), which deliberately look identical.
  UpdateInfo? updateAvailable;

  Future<void> checkForAppUpdate() async {
    final u = await fetchLatestUpdate();
    if (u == null) return;
    updateAvailable = u;
    notifyListeners();
  }

  /// Restore the server on launch when the user left it on.
  Future<void> _restoreMcp() async {
    final s = _repo.getSetting('mcp');
    if (s is! Map) return;
    mcpToken = s['token'] as String?;
    mcpPort = (s['port'] as num?)?.toInt();
    if (s['enabled'] == true) await setMcpEnabled(true);
  }

  // ── Passcode gating (interim; ADR-0008 designs the real thing) ────────
  //
  // A lock on the app's doors, NOT on the file. See page_protection.dart for
  // what that does and does not mean; the wording there is the wording the
  // user is shown.

  String _protectKey(String nodeId) => 'protect:${notebookId ?? ''}:$nodeId';

  /// Cheap "is anything protected at all" check, so the common notebook pays
  /// nothing on the search and page-open paths.
  bool get _anyProtection => _protectedIds.isNotEmpty;
  final Set<String> _protectedIds = {};

  /// Unlocked subtree roots → when the unlock expires (null = this session).
  final Map<String, DateTime?> _unlocked = {};

  /// Unlocked subtree roots for **this visit to the open page** — what
  /// [UnlockPolicy.always] ("Every time it is opened") grants.
  ///
  /// It needs a home of its own because that policy's unlock must not be
  /// cached past the page it was given for, and because the gate is read at
  /// BUILD time, not on the click: `isLocked` decides what the page area
  /// renders every frame (see `_LockedPage` in app_shell). An unlock that is
  /// recorded nowhere is therefore an unlock that never happened — picking
  /// "Every time it is opened" made the node permanently unopenable, the
  /// right passcode included, from the day the feature shipped. Cleared
  /// alongside [_windowUnlocks] when the open page changes.
  final Set<String> _visitUnlocks = {};

  /// Bumped whenever the set of locked nodes could have changed. Caches that
  /// filter on [isLocked] must include it in their key, or they answer from
  /// before the lock.
  int _gateRevision = 0;

  @override
  int get gateRevision => _gateRevision;

  @override
  bool isPageLocked(String pageId) => isLocked(pageId);

  /// Re-read which nodes are protected, for the notebook that is open now.
  ///
  /// **Every entry point that changes which notebook is open must call this.**
  /// It shipped in 0.4.2 with no caller in the app at all — only tests — so
  /// `_protectedIds` was empty on every cold start, `_anyProtection` was false,
  /// and the gate evaporated: locked pages opened with no prompt, their titles
  /// and content came back in search, and the context menu offered to lock the
  /// page *again*, overwriting the stored record without ever asking for the
  /// old passcode. The record was in workspace.json the whole time; nothing
  /// read it. The test that was supposed to catch this built a fresh AppState
  /// and then called this method BY HAND, which is exactly the line production
  /// was missing — so it passed while the feature did not work.
  ///
  /// The unlock cache is cleared too: unlocks are keyed by node id, ids are
  /// unique per notebook, and carrying them across a notebook switch would
  /// mean an unlock granted in one notebook silently applying in another.
  void reloadProtection() {
    _protectedIds.clear();
    _unlocked.clear();
    _visitUnlocks.clear();
    _windowUnlocks.clear();
    if (notebookId == null) return;
    final prefix = 'protect:${notebookId!}:';
    for (final k in _repo.settingKeys()) {
      if (k.startsWith(prefix)) _protectedIds.add(k.substring(prefix.length));
    }
    _gateRevision++;
  }

  ProtectionRecord? protectionFor(String nodeId) => _protectedIds.contains(nodeId)
      ? ProtectionRecord.fromJson(_repo.getSetting(_protectKey(nodeId)))
      : null;

  /// The nearest protected ancestor of [nodeId], itself included — the node
  /// whose passcode actually governs it. Null when nothing above it is
  /// protected.
  ///
  /// The walk is [ProtectionTree]'s, shared with the AI helpers' door so the
  /// two can never disagree about which pages a passcode covers — including
  /// the subpage rule, which is the part that has gone wrong before.
  String? governingNode(String nodeId) {
    if (!_anyProtection) return null;
    return ProtectionTree(nodes, _protectedIds.contains).governing(nodeId);
  }

  /// **Every node with a passcode on it in notebook [nb]** — open or not.
  ///
  /// The AI helpers' door reaches every notebook in the workspace, and
  /// [governingNode] knows only the open one: [_protectedIds] is loaded per
  /// notebook switch. So this reads the records themselves, which live in
  /// workspace settings for every notebook at once.
  Set<String> protectedNodeIdsOf(String nb) {
    final prefix = 'protect:$nb:';
    return {
      for (final k in _repo.settingKeys())
        if (k.startsWith(prefix)) k.substring(prefix.length)
    };
  }

  /// Is [nodeId] currently hidden behind a passcode?
  bool isLocked(String nodeId) {
    final root = governingNode(nodeId);
    if (root == null) return false;
    if (_visitUnlocks.contains(root)) return false;
    if (!_unlocked.containsKey(root)) return true;
    final until = _unlocked[root];
    if (until == null) return false; // session-length unlock
    if (DateTime.now().isBefore(until)) return false;
    _unlocked.remove(root); // expired
    _gateRevision++;
    return true;
  }

  /// Try [passcode] against the node governing [nodeId]. Returns false — and
  /// changes nothing — when it does not match.
  bool unlockNode(String nodeId, String passcode) {
    final root = governingNode(nodeId);
    if (root == null) return true;
    final rec = protectionFor(root);
    if (rec == null || !rec.matches(passcode)) return false;
    final d = rec.policy.duration;
    // `always` lasts for this visit only — it is not cached, so opening any
    // other page covered by the same passcode asks again — but it does have
    // to be recorded somewhere, or the lock screen simply rebuilds itself.
    if (rec.policy == UnlockPolicy.always) {
      _visitUnlocks.add(root);
    } else {
      _unlocked[root] = d == null ? null : DateTime.now().add(d);
    }
    _gateRevision++;
    notifyListeners();
    return true;
  }

  /// Put a passcode on [nodeId]. Everything beneath it inherits.
  void protectNode(String nodeId, String passcode, UnlockPolicy policy) {
    _repo.setSetting(
        _protectKey(nodeId), newProtection(passcode, policy).toJson());
    _protectedIds.add(nodeId);
    _unlocked.remove(nodeId);
    _visitUnlocks.remove(nodeId);
    _gateRevision++;
    notifyListeners();
  }

  /// Take the passcode off [nodeId] — only for someone who can supply it.
  bool unprotectNode(String nodeId, String passcode) {
    final rec = protectionFor(nodeId);
    if (rec == null) return true;
    if (!rec.matches(passcode)) return false;
    _repo.setSetting(_protectKey(nodeId), null);
    _protectedIds.remove(nodeId);
    _unlocked.remove(nodeId);
    _visitUnlocks.remove(nodeId);
    _gateRevision++;
    notifyListeners();
    return true;
  }

  /// Forget every unlock now — the "Lock now" action, and what shutdown does.
  void lockAll() {
    if (_unlocked.isEmpty && _visitUnlocks.isEmpty && _windowUnlocks.isEmpty) {
      return;
    }
    _unlocked.clear();
    _visitUnlocks.clear();
    _windowUnlocks.clear();
    _gateRevision++;
    notifyListeners();
  }

  // ── Windows onto pages with a passcode (v1.0.2 bug 33) ──────────────────
  //
  // A page window draws its source live, and nothing asked about the
  // passcode: drag a locked page from the navigator onto any other page and
  // its contents were there. The owner's rule for the fix: *"it requires a
  // passcode to be able to view it before we insert/select a portion of the
  // page to show, then require it again every time the page is opened to
  // unlock the view."*
  //
  // So a window keeps its own unlocks, separate from [_unlocked], and they
  // last for one visit to the page the window is on. Unlocking the section
  // in the navigator does not open its windows elsewhere, and opening a
  // window does not unlock the section: the two are different doors.

  /// Passcode roots whose pages windows may show, on this visit to the page
  /// they are on. Keyed by root, so one passcode opens every window onto the
  /// pages it covers.
  final Set<String> _windowUnlocks = {};

  /// **Whether a window may show page [sourcePageId] now.**
  ///
  /// Always for a page with no passcode over it, and for the page you are
  /// looking at — a window onto part of its own page shows nothing you cannot
  /// already see beside it.
  bool windowShows(String sourcePageId) {
    if (sourcePageId == pageId) return true;
    if (node(sourcePageId) == null) {
      // In the recycle bin, a page is out of the tree, so nothing says which
      // section it sat in — and that section may have a passcode. Unable to
      // tell, a window shows one only where nothing in the notebook has one.
      return !_anyProtection;
    }
    final root = governingNode(sourcePageId);
    return root == null || _windowUnlocks.contains(root);
  }

  /// Try [passcode] for the windows onto [sourcePageId], for the rest of this
  /// visit to the open page. Returns false — and changes nothing — when it
  /// does not match.
  bool unlockWindowsOnto(String sourcePageId, String passcode) {
    final root = governingNode(sourcePageId);
    if (root == null) return true;
    final rec = protectionFor(root);
    if (rec == null || !rec.matches(passcode)) return false;
    _windowUnlocks.add(root);
    _gateRevision++;
    notifyListeners();
    return true;
  }

  /// The name the passcode prompt for a window onto [sourcePageId] shows: the
  /// thing whose passcode it is, which may be the section rather than the page.
  String windowLockTitle(String sourcePageId) {
    final root = governingNode(sourcePageId) ?? sourcePageId;
    final t = nodes.where((n) => n.id == root).firstOrNull?.title.trim() ?? '';
    return t.isEmpty ? strings.deckThisPage : t;
  }

  // ── Git as a sync transport (PLANNING: "git/github integration") ──────
  //
  // The engine is sync/git_sync.dart; this is the part that decides WHEN.

  String _gitKey(String nb) => 'git:$nb';

  bool _gitEnabled = false;
  String? _gitRemote;
  String? _gitSshKey;
  Timer? _gitDebounce;

  /// Is this notebook backed by a git remote?
  bool get gitEnabled => _gitEnabled;
  String? get gitRemote => _gitRemote;

  /// **The SSH private key this notebook authenticates with**, or null for
  /// whatever the machine's agent and `~/.ssh/config` already offer.
  ///
  /// Per notebook, like the remote and unlike the GitHub account, because that
  /// is the shape of the need it answers (issue #10): *"if you have a separate
  /// git user (eg on self hosted Forgejo) for your notes"*. The notes go to one
  /// server as one identity while everything else on the machine keeps using
  /// the default key.
  String? get gitSshKey => _gitSshKey;

  /// What the last cycle did, for the dialog. Null until one has run.
  String? gitStatus;

  /// Whether [gitStatus] says something went wrong.
  bool gitFailed = false;

  /// Whether the last sync was refused although an account is connected, so
  /// connecting again is what to offer.
  bool githubRejected = false;

  void _gitSay(String? words, {bool failed = false}) {
    gitStatus = words;
    gitFailed = failed;
  }
  bool gitBusy = false;

  /// Whether git exists on this machine at all. Null until asked.
  bool? gitAvailable;

  Future<void> checkGitAvailable() async {
    gitAvailable = await GitSync.gitExecutable() != null;
    notifyListeners();
  }

  /// Re-read this notebook's git settings.
  ///
  /// Called from EVERY notebook-open path, and there are two — `_loadNotebook`
  /// and `init`, which opens the last notebook inline rather than through it.
  /// Wiring only one is precisely how the passcode gate came to evaporate on
  /// restart in 0.4.2; the same trap was waiting here.
  void reloadGit() {
    // The account is global and the remote is per notebook, but they are
    // reloaded together so there is only ONE thing every open path has to
    // remember to call. Two reload methods and two call sites is four chances
    // to wire three of them, which is the shape the passcode bug had.
    reloadGitHub();
    _gitEnabled = false;
    _gitRemote = null;
    _gitSshKey = null;
    githubRejected = false;
    _gitSay(null);
    _gitDebounce?.cancel();
    if (notebookId == null) return;
    final raw = _repo.getSetting(_gitKey(notebookId!));
    if (raw is! Map) return;
    _gitEnabled = raw['enabled'] == true;
    _gitRemote = raw['remote'] as String?;
    _gitSshKey = raw['sshKey'] as String?;
  }

  Future<void> setGitEnabled(bool on, {String? remote}) async {
    if (notebookId == null) return;
    _gitEnabled = on;
    if (remote != null) _gitRemote = remote.trim().isEmpty ? null : remote.trim();
    _persistGitSettings();
    if (on) {
      final git = _git;
      await git.init();
      if (_gitRemote != null) await git.setRemote(_gitRemote!);
      // Before the first sync, not after: the cycle commits whatever is in the
      // directory, and a notebook that has just become shared has all of its
      // blob bytes still inside the container. Pushing first would send op logs
      // referencing pictures that are not there.
      materialiseBlobsIfShared(notebookId!);
      await syncGitNow();
    }
    // The dot, the chip and the storage figures all read a status memoised for
    // five seconds; without this they keep saying "this computer only" for a
    // moment after the user has just watched a push succeed.
    _invalidateSyncStatus();
    notifyListeners();
  }

  // ── A GitHub account, connected once ─────────────────────────────────
  //
  // "I want to be able to create and push my notebook to github from within
  // the app, no extra steps required outside the app."
  //
  // The account is stored GLOBALLY rather than per notebook, because it is a
  // property of the person, not of the notes: connect once and every notebook
  // can be published. The per-notebook part is the remote, above.

  static const _githubKey = 'github';

  /// Where the GitHub API lives. Only tests move it, and they move it at a
  /// real local server — the restart path is the one that has broken in this
  /// codebase before (`reloadProtection` shipped with no caller), so it is
  /// worth being able to exercise end to end rather than by inspection.
  static String debugGitHubBase = 'https://api.github.com';

  /// Where the token itself lives: the OS password store, under this key,
  /// via [SecretStore]. **Never in `workspace.json`** — task #73 is that it
  /// used to be, in clear text, and [reloadGitHub] still scrubs that shape.
  static const _githubSecret = 'github';

  String? _githubToken;
  String? _githubLogin;

  /// The in-flight move of a legacy clear-text token out of `workspace.json`,
  /// if [reloadGitHub] found one. Exposed so a test can await the scrub
  /// instead of polling the file.
  Future<void>? debugGitHubScrub;

  /// The connected account's username, or null when none is connected.
  String? get githubLogin => _githubLogin;
  bool get githubConnected => _githubToken != null && _githubToken!.isNotEmpty;

  /// This notebook's working tree, authenticated if an account is connected.
  ///
  /// Every git call goes through here so that connecting an account is enough
  /// to make ordinary background syncs authenticate too — otherwise the
  /// create-and-push button would work and the timer that runs a minute later
  /// would start failing, which is the worst of both.
  GitSync get _git => GitSync(currentNotebook.logDirPath,
      token: _githubToken, sshKey: _gitSshKey);

  /// This notebook's git settings row, or no row at all when there is nothing
  /// left worth remembering.
  ///
  /// One writer, so the remote, the key and the enabled flag can never
  /// disagree about whether the row should exist.
  void _persistGitSettings() {
    _repo.setSetting(
        _gitKey(notebookId!),
        _gitEnabled || _gitRemote != null || _gitSshKey != null
            ? {
                'enabled': _gitEnabled,
                'remote': _gitRemote,
                if (_gitSshKey != null) 'sshKey': _gitSshKey,
              }
            : null);
  }

  /// Point this notebook's git at a particular SSH key, or back at the
  /// machine's default. See [gitSshKey].
  ///
  /// Stored in the notebook's settings and NEVER in `.git/config`: that file
  /// is inside the replicated directory, so a path that is right here is wrong
  /// on every other machine the notebook reaches.
  ///
  /// **Writes the setting and stops.** Routing this through [setGitEnabled] —
  /// which is where it started, to share the writer — meant that choosing a
  /// key silently ran `git init`, rewrote `.gitignore`, made a commit and
  /// pushed. Changing which key you sign in with is not a reason to sync, and
  /// the dialog has a Sync now button an inch away for when it is.
  void setGitSshKey(String? path) {
    if (notebookId == null) return;
    final v = path?.trim();
    _gitSshKey = v == null || v.isEmpty ? null : v;
    _persistGitSettings();
    notifyListeners();
  }

  void reloadGitHub() {
    final raw = _repo.getSetting(_githubKey);
    if (raw is! Map) {
      _githubToken = null;
      _githubLogin = null;
      return;
    }
    _githubLogin = raw['login'] as String?;
    final legacy = raw['token'] as String?;
    if (legacy != null && legacy.isNotEmpty) {
      // A workspace written before 0.8: the token is sitting in
      // `workspace.json` in clear text. Keep it usable right now, and move it
      // where it belongs — the scrub rewrites the file (and its backup)
      // without the token, so this branch runs at most once per workspace.
      _githubToken = legacy;
      debugGitHubScrub = _scrubLegacyGitHubToken(legacy)..ignore();
    } else {
      _githubToken = SecretStore.read(_githubSecret);
      // A login with no key behind it must not read as "signed in" anywhere —
      // `githubConnected` would say false while dialogs showed the name.
      if (_githubToken == null) _githubLogin = null;
    }
  }

  /// Move a clear-text token out of `workspace.json` and into the OS store.
  ///
  /// The order is store-first, scrub-always: even if the store refuses the
  /// token (no store on this machine), the clear-text copy still goes —
  /// leaving it would keep the exact exposure this exists to end. The user is
  /// then signed out at the next start and reconnects, at which point
  /// [connectGitHub] explains what is missing in plain words.
  Future<void> _scrubLegacyGitHubToken(String token) async {
    await SecretStore.write(_githubSecret, token);
    _repo.setSetting(
        _githubKey, {if (_githubLogin != null) 'login': _githubLogin});
    await _repo.flushSettingsScrub();
  }

  /// Check a token and remember it if GitHub accepts it.
  ///
  /// Verified BEFORE it is stored, so "connected" never means "we kept a
  /// string you pasted and will find out it was wrong at the next push".
  /// Returns null on success, or a message to show.
  Future<String?> connectGitHub(String token) async {
    final t = token.trim();
    if (t.isEmpty) return strings.gitPasteToken;
    final login =
        await GitHubApi(t, baseUrl: debugGitHubBase, words: strings).login();
    if (login == null) return strings.gitTokenRejected;
    // Into the OS password store, never into a file. If this machine has no
    // store to offer, the answer is "not saved", said plainly — a clear-text
    // file is not a fallback (task #73).
    final kept = await SecretStore.write(_githubSecret, t);
    if (!kept) {
      return [
        strings.gitTokenNotSaved,
        if (Platform.isLinux) strings.gitTokenNotSavedLinux,
      ].join(' ');
    }
    _githubToken = t;
    _githubLogin = login;
    // The refusal on screen was about the token just replaced.
    if (githubRejected) _gitSay(null);
    githubRejected = false;
    // Only the LOGIN goes in the workspace file — it is the display name, not
    // a secret. The token's absence here is load-bearing and pinned by test.
    _repo.setSetting(_githubKey, {'login': login});
    notifyListeners();
    return null;
  }

  void disconnectGitHub() {
    _githubToken = null;
    _githubLogin = null;
    githubRejected = false;
    SecretStore.delete(_githubSecret);
    _repo.setSetting(_githubKey, null);
    notifyListeners();
  }

  // ── A notebook in a Drive folder (Android) ──────────────────────────────
  //
  // Read through Android's folder picker: the logs are copied into this
  // device's own sync directory (so everything that reads them is unchanged)
  // and the pictures come down on demand. See `sync/folder_bridge.dart` and
  // `docs/planning/android.md`.

  static String _folderKey(String nb) => 'folderSync:$nb';

  final Map<String, FolderBridge> _folderBridges = {};
  final Map<String, DateTime> _folderPulledAt = {};

  /// What was last said about sending this phone's changes to the Drive folder:
  /// null when all is well or nothing is waiting. The changes themselves are
  /// always safe on this phone first; this is only about the second copy.
  static const SaveProblem _folderNotSent =
      SaveProblem.of(SaveProblemKind.notOnDrive);

  /// Per notebook: did the last send fail?
  final Map<String, bool> _folderSendFailed = {};

  /// How the last send went, for the status line and for tests.
  String? folderPushSummary;

  Timer? _folderPushTimer;
  Timer? _folderTicker;

  /// Send this device's changes: to a Drive folder a few seconds after the
  /// writing stops (many edits move the timer out; one send follows), and to
  /// a server **while** the writing goes on.
  ///
  /// A server notebook sends a moment after the first edit and then as often
  /// as the server's pace allows, so the other person sees words arrive as
  /// they are typed (owner, 17 Dec 2026: "not sending an update while typing
  /// at all"). The timer is not moved out by later edits; they ride along.
  void scheduleFolderPush() {
    final nb = notebookId;
    if (nb == null) return;
    final server = isServerNotebook(nb);
    if (!server && !isFolderNotebook(nb)) return;
    if (server) {
      if (_folderPushTimer?.isActive ?? false) return;
      _folderPushTimer = Timer(kServerSendAfter, () => unawaited(pushFolderNow(nb)));
      return;
    }
    _folderPushTimer?.cancel();
    // A Drive folder is slow to write: wait for a pause.
    _folderPushTimer =
        Timer(const Duration(seconds: 8), () => unawaited(pushFolderNow(nb)));
  }

  /// How long after an edit a server notebook starts sending. Short, so a
  /// word appears on the other screen while the next is typed; the bridge
  /// keeps to the server's pace from there.
  static const kServerSendAfter = Duration(milliseconds: 500);

  /// Send now. Never throws; a failure is remembered, shown quietly, and tried
  /// again on the next change or tick. Does nothing for a notebook that is not
  /// in a Drive folder, or that this build cannot safely write to.
  Future<void> pushFolderNow([String? notebook]) async {
    final nb = notebook ?? notebookId;
    if (nb == null || _disposed) return;
    final bridge = _bridgeFor(nb);
    if (bridge == null || notebookIsReadOnly(nb)) return;
    // Nothing is sent from a notebook that has not been read in all the way: what
    // this device would send is a diff against an old page.
    if (_needsFirstFold(nb)) return;
    try {
      // What is in memory goes to the log first; then the log goes up.
      if (nb == notebookId) await flushSave();
      final r = await bridge.push();
      folderPushSummary = r.toString();
      _folderCheckedAt[nb] = DateTime.now();
      if (r.anything) debugPrint('[openote/folder] pushed: $r');
      if (_folderSendFailed.remove(nb) == true) notifyListeners();
    } catch (e) {
      debugPrint('[openote/folder] push failed: $e');
      if (_folderSendFailed[nb] != true) {
        _folderSendFailed[nb] = true;
        notifyListeners();
      }
    }
  }

  /// Look for the other devices' changes in the open notebook's Drive folder
  /// now (on coming back to the app). Never throws.
  Future<void> pullFolderNow() async {
    final nb = notebookId;
    if (nb == null || !isFolderNotebook(nb)) return;
    await _pullFolder(nb, force: true);
  }

  /// While a Drive-folder notebook is open: look for the other devices' changes
  /// and send ours, every half minute. Started once, by the first pull, and it
  /// follows whichever notebook is open then: it used to be tied to the first one
  /// it was started for, so with two Drive notebooks the second was never looked
  /// at between edits.
  void _startFolderTicker() {
    if (_folderTicker != null || _disposed) return;
    _folderTicker = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (_disposed) return;
      final nb = notebookId;
      if (nb == null || !isFolderNotebook(nb)) return;
      await _pullFolder(nb, force: true);
      await pushFolderNow(nb);
    });
  }

  /// Whether the last send of [nb]'s changes to its Drive folder failed.
  bool folderSendFailed(String nb) => _folderSendFailed[nb] == true;

  /// When [nb]'s Drive folder was last reached and found to have everything this
  /// phone has (or was given it). Null until the first time.
  DateTime? folderCheckedAt(String nb) => _folderCheckedAt[nb];
  final Map<String, DateTime> _folderCheckedAt = {};

  /// What the Drive folder is called, when it is known (a notebook made here and
  /// put in Drive), for the sync card.
  String? folderName(String nb) {
    final raw = _repo.getSetting(_folderKey(nb));
    final n = raw is Map ? raw['name'] : null;
    return n is String && n.isNotEmpty ? n : null;
  }

  /// **Put the open notebook, which lives on this phone, into a Drive folder.**
  ///
  /// [tree] is what Android's folder picker returned. A folder for the notebook
  /// is made inside it and filled (see `folder_publish.dart`), the notebook is
  /// recorded as living there, and from then on it is kept up to date the same
  /// way a notebook opened from Drive is. Returns null on success, or a message
  /// to show. Never throws. The notebook on this phone is not changed.
  Future<String?> putNotebookInFolder(
    String tree, {
    void Function(String stage)? onProgress,
    @visibleForTesting FolderApi? pickedForTest,
    @visibleForTesting FolderApi Function(String root)? atRootForTest,
  }) async {
    if (pickedForTest == null && !safAvailable) {
      return 'This is only on Android.'; // stays-english: no screen reaches it
    }
    final nb = notebookId;
    final ref = nb == null
        ? null
        : _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    if (nb == null || ref == null) {
      return strings.driveOpenFirst;
    }
    if (isFolderNotebook(nb)) return strings.driveAlready;
    try {
      onProgress?.call(strings.driveSaving);
      await flushSave();
      final logDir = Directory(ref.logDirPath);
      final store = OpLogStore(logDir)
        ..ensureInitialised(
            notebookId: nb, title: ref.title, words: strings);
      final local = store.readManifest();
      final shared = local['notebookId'] is String &&
              (local['notebookId'] as String).isNotEmpty
          ? local['notebookId'] as String
          : nb;
      final published = await publishNotebookToFolder(
        words: strings,
        pickedForTest ?? SafFolder(tree),
        logDir: logDir,
        title: ref.title,
        notebookId: shared,
        // The notebook's current name, in case it was renamed since the folder
        // for it was first made on this phone.
        manifest: {...local, 'notebookId': shared, 'title': ref.title},
        onStage: onProgress,
      );
      _repo.setSetting(_folderKey(nb), {
        'tree': tree,
        'root': published.root,
        'notebookId': shared,
        'name': published.name,
        // Made here: there is no one else's history to read in first.
        'folded': true,
      });
      _folderBridges[nb] = FolderBridge(
          folder: atRootForTest != null
              ? atRootForTest(published.root)
              : SafFolder(tree, root: published.root),
          logDirPath: ref.logDirPath,
          ownDevice: localDeviceId());
      _folderPulledAt[nb] = DateTime.now();
      _folderSendFailed.remove(nb);
      _folderCheckedAt[nb] = DateTime.now();
      _startFolderTicker();
      _invalidateSyncStatus();
      notifyListeners();
      return null;
    } on PublishProblem catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('[openote/folder] could not publish: $e');
      return strings.driveAddFailed;
    }
  }

  bool isFolderNotebook(String nb) => _repo.getSetting(_folderKey(nb)) is Map;

  /// **A Drive-folder notebook whose history has not yet been folded in all the
  /// way.** Until it has, its pages in this device's container are only what the
  /// first part of the fold got to, and a page opened then is an OLD page: the
  /// open-time repairs (a table block becoming a table in its paragraph) run on
  /// it and write the result with a newer clock than the real, later edits, which
  /// then lose to it everywhere. So while this is true nothing is opened for
  /// editing and nothing is sent: see [selectPage] and [pushFolderNow].
  bool _needsFirstFold(String nb) {
    final raw = _repo.getSetting(_folderKey(nb));
    return raw is Map && raw['folded'] != true;
  }

  void _markFolded(String nb) {
    final raw = _repo.getSetting(_folderKey(nb));
    if (raw is Map && raw['folded'] != true) {
      _repo.setSetting(_folderKey(nb), {...raw.cast<String, dynamic>(), 'folded': true});
    }
  }

  /// A pull that actually ran. [syncPull] answers "0" at once, without folding
  /// anything, when another pull (of any notebook) is running; for a first fold
  /// that answer is a lie by omission, so wait for the lane and then pull.
  Future<int> _syncPullComplete(String nb) async {
    for (var i = 0; i < 1200 && _pulling && !_disposed; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return syncPull(nb);
  }

  NotebookBridge? _bridgeFor(String nb) {
    final have = _folderBridges[nb];
    if (have != null) return have;
    if (isServerNotebook(nb)) return _serverBridgeFor(nb);
    final raw = _repo.getSetting(_folderKey(nb));
    if (raw is! Map || !safAvailable) return null;
    final tree = raw['tree'];
    final dir = _repo.notebooks.where((n) => n.id == nb).firstOrNull?.logDir;
    if (tree is! String || dir == null) return null;
    final root = raw['root'];
    return _folderBridges[nb] = FolderBridge(
        folder: SafFolder(tree, root: root is String ? root : null),
        logDirPath: dir,
        ownDevice: localDeviceId());
  }

  /// Bring the folder's logs down, at most every twenty seconds. Never throws:
  /// a provider that is slow or away must not stop the notebook opening.
  Future<void> _pullFolder(String nb, {bool force = false}) async {
    final bridge = _bridgeFor(nb);
    if (bridge == null) return;
    final last = _folderPulledAt[nb];
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 20)) {
      return;
    }
    _folderPulledAt[nb] = DateTime.now();
    _startFolderTicker();
    try {
      // A time limit: a provider that never answers must not keep a notebook
      // "opening" for ever, nor hold up every pull that comes after it.
      final r = await bridge.pull().timeout(const Duration(seconds: 90));
      debugPrint('[openote/folder] pulled: $r');
    } catch (e) {
      debugPrint('[openote/folder] pull failed: $e');
    }
  }

  /// Open a notebook that lives in a Drive folder the person has chosen.
  ///
  /// The same shape as [joinNotebookFromGit]: pull into this device's own log
  /// directory, adopt it, select it, replay. Returns null on success, or a
  /// message to show. Never throws. **Reads only: nothing is written to the
  /// folder.**
  Future<String?> joinNotebookFromFolder(String tree,
      {String? rootDoc,
      void Function(String stage)? onProgress,
      @visibleForTesting FolderApi? folderForTest}) async {
    if (folderForTest == null && !safAvailable) {
      return 'This is only on Android.'; // stays-english: no screen reaches it
    }
    final FolderApi folder = folderForTest ?? SafFolder(tree, root: rootDoc);
    onProgress?.call(strings.openFolderLooking);
    final List<SafEntry> root;
    try {
      root = await folder.list();
    } catch (e) {
      return strings.openFolderUnreadable;
    }
    if (!root.any((e) => e.dir && e.name == 'ops')) {
      return strings.openFolderNotNotebook;
    }
    var title = strings.defaultNotebookName;
    String? knownId;
    final mf = root.where((e) => !e.dir && e.name == 'manifest.json').firstOrNull;
    if (mf != null) {
      try {
        final j = jsonDecode(utf8.decode(await folder.read(mf.id)));
        if (j is Map) {
          final t = j['title'];
          if (t is String && t.trim().isNotEmpty) title = t.trim();
          final i = j['notebookId'];
          if (i is String && i.isNotEmpty) knownId = i;
        }
      } catch (_) {
        // The name is cosmetic; the logs are the notebook.
      }
    }
    // Already here? Open that one rather than read a second copy.
    if (knownId != null) {
      for (final n in _repo.notebooks) {
        final raw = _repo.getSetting(_folderKey(n.id));
        if (raw is Map && raw['notebookId'] == knownId) {
          await selectNotebook(n.id);
          return null;
        }
      }
    }

    final into = _repo.freeLogDirPath(title);
    final bridge = FolderBridge(
        folder: folder, logDirPath: into, ownDevice: localDeviceId());
    onProgress?.call(strings.openFolderReading);
    try {
      Directory(into).createSync(recursive: true);
      final r = await bridge.pull(includeOwn: true);
      debugPrint('[openote/folder] first pull: $r');
    } catch (e) {
      try {
        final d = Directory(into);
        if (d.existsSync()) d.deleteSync(recursive: true);
      } catch (_) {}
      return strings.openFolderReadFailed('$e');
    }

    onProgress?.call(strings.navOpening);
    final ref = await _repo.adoptLogDirectory(into, title: title);
    _repo.setSetting(
        _folderKey(ref.id), {'tree': tree, 'root': rootDoc, 'notebookId': knownId});
    _folderBridges[ref.id] = bridge;
    _folderPulledAt[ref.id] = DateTime.now();
    // **The whole history is folded in BEFORE the notebook is shown.** Selecting
    // it first started the open-time fold in the background and let the page
    // load while that was half done, so the page opened was an old one, was
    // repaired, and was written back with a newer clock than the real edits (nine
    // tables went back to where they were first imported). The person is looking
    // at a progress dialog anyway; the work is the same, only the order is safe.
    _startOpening(ref.id);
    try {
      await _syncPullComplete(ref.id);
      _markFolded(ref.id);
      await selectNotebook(ref.id);
      reloadNodes();
      await _loadNotebook();
    } finally {
      _doneOpening(ref.id);
    }
    notifyListeners();
    return null;
  }

  // ── A notebook on an Openote Server ─────────────────────────────────────
  //
  // Kept in `<workspace>/servers/<org>/<notebook>.onotebook`, an ordinary log
  // folder the server bridge fills (docs/server/13-app-sync-plan.md). The
  // setting `serverSync:<nb>` says which server and notebook it is.

  static String _serverKey(String nb) => 'serverSync:$nb';

  final Map<String, ServerBridge> _serverBridges = {};
  final Map<String, ServerAccount> _serverAccounts = {};

  bool isServerNotebook(String nb) => _repo.getSetting(_serverKey(nb)) is Map;

  /// What this person may do in server notebook [nb] (`read`, `write` or
  /// `manage`), as the server last said; null when it is not one, or not
  /// known yet.
  String? serverLevel(String nb) {
    if (!isServerNotebook(nb)) return null;
    final dir = notebookLogDir(nb);
    return dir == null ? null : ServerNotebookState.load(dir).level;
  }

  /// Every server this device has joined or asked to join.
  List<ServerAccount> serverAccounts() {
    for (final a in ServerAccount.all(_repo.workspaceDir.path)) {
      _serverAccounts.putIfAbsent(a.org, () => a);
    }
    _serverAccountsRead = true;
    final all = _serverAccounts.values.toList();
    if (all.any((a) => a.state == JoinState.approved)) {
      _watchJoinAsks();
      _watchArchiveCopies();
    }
    return all;
  }

  // ── People asking to join a notebook this person shares (§7k) ───────────

  List<JoinAsk> _joinAsks = const [];
  final Set<String> _joinAsksHidden = {};
  List<BlockAlert> _blockAlerts = const [];
  Timer? _joinAskTimer;
  Timer? _archiveTimer;
  Timer? _archiveSoon;

  String _archiveKey(String org) => 'serverArchiveAuto.$org';

  /// The folder copy kept for [org] (docs/server/05 §8b), or null when off.
  ArchiveAuto? archiveAuto(String org) =>
      ArchiveAuto.fromJson(_repo.getSetting(_archiveKey(org)));

  /// Turns the copy in a folder on for [org] and returns the key the files
  /// are locked with, to show once. The same key is kept here so each night's
  /// copy can be made without asking; losing this device's copy of it is why
  /// the person is told to keep their own.
  Future<String> startArchiveCopies(ServerAccount a, String folder) async {
    final key = newRecoveryCode();
    _repo.setSetting(
        _archiveKey(a.org), ArchiveAuto(folder: folder, key: key).toJson());
    _watchArchiveCopies();
    unawaited(runArchiveCopies());
    notifyListeners();
    return key;
  }

  void stopArchiveCopies(String org) {
    _repo.setSetting(_archiveKey(org), null);
    notifyListeners();
  }

  void _watchArchiveCopies() {
    if (_archiveTimer != null || _disposed) return;
    _archiveTimer = Timer.periodic(
        const Duration(minutes: 30), (_) => unawaited(runArchiveCopies()));
    _archiveSoon =
        Timer(const Duration(minutes: 2), () => unawaited(runArchiveCopies()));
  }

  bool _archiving = false;

  /// Keeps how a copy went, unless it was turned off or set up anew while it
  /// was being saved: that choice is newer than this one.
  void _keepArchive(String org, ArchiveAuto was, ArchiveAuto now) {
    if (_disposed || archiveAuto(org)?.key != was.key) return;
    _repo.setSetting(_archiveKey(org), now.toJson());
  }

  /// Saves a copy for every server whose copy is due. A problem (the folder
  /// gone, the server away) is kept for the window to say, never thrown.
  Future<void> runArchiveCopies() async {
    if (_disposed || _archiving) return;
    _archiving = true;
    try {
      for (final a in _serverAccounts.values.toList()) {
        final cur = archiveAuto(a.org);
        if (cur == null || !a.isAdmin || a.state != JoinState.approved) continue;
        final now = DateTime.now();
        if (!archiveDue(cur, now)) continue;
        try {
          await saveArchiveCopy(
              call: a.manage,
              setting: cur,
              orgName: a.orgName,
              now: now);
          _keepArchive(
              a.org,
              cur,
              cur.copy(
                  lastAt: now.millisecondsSinceEpoch, clearProblem: true));
        } on ServerProblem catch (e) {
          _keepArchive(a.org, cur, cur.copy(problem: e.code));
        } on FileSystemException {
          _keepArchive(a.org, cur, cur.copy(problem: 'folder'));
        }
      }
    } finally {
      _archiving = false;
      if (!_disposed) notifyListeners();
    }
  }
  bool _joinAsksReading = false;

  /// How often the servers are asked who is waiting. One small call per
  /// server, so a request shows within two minutes wherever the owner is.
  static const joinAskEvery = Duration(minutes: 2);

  /// For the screenshots: requests without a server.
  @visibleForTesting
  set debugJoinAsks(List<JoinAsk> asks) => _joinAsks = asks;

  /// Who is waiting to be let into a notebook this person shares and has
  /// here, oldest first, less any set aside with Not now.
  List<JoinAsk> get joinAsks => [
        for (final a in _joinAsks)
          if (!_joinAsksHidden.contains(a.request.id)) a
      ];

  /// For the screenshots and tests: blocks without a server.
  @visibleForTesting
  set debugBlockAlerts(List<BlockAlert> alerts) {
    _blockAlerts = alerts;
    notifyListeners();
  }

  /// Servers this person runs where someone guessed at codes until they were
  /// blocked, that they have not put away yet.
  List<BlockAlert> get blockAlerts => [
        for (final a in _blockAlerts)
          if (a.block.at.millisecondsSinceEpoch > _blocksSeen(a.account.org)) a
      ];

  String _blocksSeenKey(String org) => 'serverBlocksSeen.$org';

  int _blocksSeen(String org) {
    final v = _repo.getSetting(_blocksSeenKey(org));
    return v is int ? v : 0;
  }

  /// Put the card away. Kept, so it does not come back when the app opens
  /// again; a later block shows a new one.
  void dismissBlockAlert(BlockAlert a) {
    _repo.setSetting(
        _blocksSeenKey(a.account.org), a.block.at.millisecondsSinceEpoch);
    notifyListeners();
  }

  /// Lift the blocks on networks at [a]'s server. False when it could not be
  /// reached or refused; the card stays.
  Future<bool> liftBlocks(BlockAlert a) async {
    try {
      await a.account
          .manage('POST', '/api/v1/org/limits/clear', body: a.block.liftBody);
    } on ServerProblem {
      return false;
    }
    dismissBlockAlert(a);
    return true;
  }

  /// The newest block at a server this person runs, or null.
  Future<BlockAlert?> _blockAt(ServerAccount a) async {
    if (!a.isAdmin) return null;
    try {
      final got = ServerBlocks.fromJson(await a
          .manage('GET', '/api/v1/org/limits')
          .timeout(const Duration(seconds: 15)));
      return got.blocks.isEmpty
          ? null
          : BlockAlert(a, got.blocks.first, got.open);
    } on Object catch (e) {
      // A server from before this says not found: nothing to tell.
      if (e is! ServerProblem && e is! TimeoutException) {
        debugPrint('[openote/server] blocks: $e');
      }
      for (final x in _blockAlerts) {
        if (x.account.org == a.org) return x;
      }
      return null;
    }
  }

  void _watchJoinAsks() {
    if (_joinAskTimer != null || _disposed) return;
    _joinAskTimer =
        Timer.periodic(joinAskEvery, (_) => unawaited(refreshJoinAsks()));
    scheduleMicrotask(() => unawaited(refreshJoinAsks()));
  }

  /// Ask each server who is waiting. A server that cannot be reached keeps
  /// what was known from it, so a card does not flicker away while offline.
  Future<void> refreshJoinAsks() async {
    if (_disposed || _joinAsksReading) return;
    _joinAsksReading = true;
    try {
      final here = <String, NotebookRef>{};
      for (final n in _repo.notebooks) {
        final s = _repo.getSetting(_serverKey(n.id));
        if (s is Map && s['org'] is String && s['notebook'] is String) {
          here['${s['org']}/${s['notebook']}'] = n;
        }
      }
      final found = <JoinAsk>[];
      final blocked = <BlockAlert>[];
      for (final a in _serverAccounts.values.toList()) {
        if (a.state != JoinState.approved) continue;
        if (await _blockAt(a) case final b?) blocked.add(b);
        try {
          final j = await a
              .manage('GET', '/api/v1/org/requests')
              .timeout(const Duration(seconds: 15));
          found.addAll(joinAsksIn(a, j, here));
        } on Object catch (e) {
          if (e is! ServerProblem && e is! TimeoutException) {
            debugPrint('[openote/server] who is waiting: $e');
          }
          found.addAll(_joinAsks.where((x) => x.account.org == a.org));
        }
      }
      unawaited(bringOwnNotebooks());
      found.sort((x, y) => x.request.at.compareTo(y.request.at));
      if (_disposed) return;
      String shown() => [
            ..._joinAsks.map((x) => x.request.id),
            ..._blockAlerts.map((x) =>
                '${x.account.org}${x.block.at}${x.block.active}${x.open}')
          ].join(',');
      final before = shown();
      _joinAsks = found;
      _blockAlerts = blocked;
      if (shown() != before) {
        notifyListeners();
      }
    } finally {
      _joinAsksReading = false;
    }
  }

  /// Let [ask]'s person in, or decline them. False when the server could not
  /// be reached or refused; the card stays.
  Future<bool> answerJoinAsk(JoinAsk ask, bool yes) async {
    try {
      await NotebookSharing(ask.account, ask.notebook)
          .answer(ask.request.id, yes);
    } on ServerProblem {
      return false;
    }
    _joinAsks = [
      for (final x in _joinAsks)
        if (x.request.id != ask.request.id) x
    ];
    notifyListeners();
    return true;
  }

  /// Not now: the card goes on this device until the app opens again. The
  /// request still waits in Share.
  void hideJoinAsk(JoinAsk ask) {
    _joinAsksHidden.add(ask.request.id);
    notifyListeners();
  }

  bool _serverAccountsRead = false;

  /// What to fill in when a server asks for a name: this device's own name
  /// when it has a real one (ideapad), otherwise nothing. A name given on one
  /// server is not copied to the next: a person may want a different one
  /// there, and a name from an old device must not follow them around.
  String get serverPersonName {
    // The name typed in Settings first (what other people see this device as),
    // otherwise the system's own name, which is also what Settings starts with.
    final typed = _repo.getSetting(_typedComputerNameKey) as String?;
    if (typed != null && typed.trim().isNotEmpty) return typed.trim();
    try {
      return DeviceLabels.hostLabel(Platform.localHostname) ?? '';
    } catch (_) {
      return '';
    }
  }

  ServerAccount? _serverAccount(String org) {
    final have = _serverAccounts[org];
    if (have != null || _serverAccountsRead) return have;
    serverAccounts();
    return _serverAccounts[org];
  }

  /// The server [account] moved: carry on at [address] once it has proved it
  /// is the same organisation (see [ServerAccount.changeAddress]). Every
  /// connection of this server's notebooks is closed first (each sends what
  /// it still holds unsent, which stays in the notebook's own log whatever
  /// happens) and made again, at the new address, the next time it is
  /// needed. Throws [ServerProblem]; nothing changes then.
  Future<void> changeServerAddress(
      ServerAccount account, String address) async {
    final mine = [
      for (final nb in _serverBridges.keys.toList())
        if ((_repo.getSetting(_serverKey(nb)) as Map?)?['org'] == account.org)
          nb
    ];
    for (final nb in mine) {
      await _dropServerBridge(nb);
    }
    await account.changeAddress(address);
    notifyListeners();
  }

  /// The bridge of server notebook [nb], made the first time it is asked for.
  ServerBridge? _serverBridgeFor(String nb) {
    final have = _serverBridges[nb];
    if (have != null) return have;
    final raw = _repo.getSetting(_serverKey(nb));
    if (raw is! Map) return null;
    final org = raw['org'];
    final notebook = raw['notebook'];
    if (org is! String || notebook is! String) return null;
    final account = _serverAccount(org);
    if (account == null) return null;
    // A notebook moved to a server keeps its own folder (14 §3.4); one
    // brought in from a server lives in the account's folder.
    final String dir;
    try {
      dir = notebookLogDir(nb) ?? account.notebookDir(notebook);
    } on ServerProblem {
      return null;
    }
    return _serverBridges[nb] = ServerBridge(
      link: AccountLink(account),
      notebook: notebook,
      logDirPath: dir,
      serverDevice: account.device,
      ownDevice: localDeviceId,
      onArrived: () {
        if (_disposed) return;
        unawaited(() async {
          await syncPull(nb);
          // A pull can write this device's own edits: the open page's, put
          // together with what arrived. Sent now; left for the next edit,
          // both people typing in one box were left with different words.
          if (!_disposed) await _serverBridges[nb]?.push();
        }());
      },
      onChanged: () {
        if (_disposed) return;
        _heldPageCache.remove(nb);
        _invalidateSyncStatus();
        notifyListeners();
      },
      onPresence: () {
        if (!_disposed) presenceTick.value++;
      },
      holdOwnLog: () => _holdOwnLog(nb),
      releaseOwnLog: (seq) => _releaseOwnLog(nb, seq),
    );
  }

  /// **This device's own log, written in from the server** (a notebook moved
  /// there from a cloud folder this device had written in; see
  /// `ServerInbox.adopting`). Nothing may append to that log meanwhile, so no
  /// recorder is open on it, exactly as during an import. Refused when the
  /// open recorder has written anything, or an import holds the files.
  bool _holdOwnLog(String nb) {
    if (_disposed || _importingNotebooks.contains(nb)) return false;
    final r = _recorders[nb];
    if (r != null && r.lastWritten.seq > 0) return false;
    _importingNotebooks.add(nb);
    _recorders.remove(nb);
    return true;
  }

  /// The log now ends at [seq]: remember that, as an import does, so the
  /// next recorder does not take the new lines for another writer's; open it
  /// again; and have the next pull write what those lines changed into the
  /// container, which never had them.
  Future<void> _releaseOwnLog(String nb, int seq) async {
    rememberImportedSeq(nb, seq);
    // A replay that started before the hold read the log as it was: let it
    // finish and be thrown away (it lost the race while the hold stood).
    final inFlight = _recorderWarms[nb];
    if (inFlight != null) {
      try {
        await inFlight;
      } on Object catch (_) {}
    }
    _importingNotebooks.remove(nb);
    _recorders.remove(nb);
    _invalidateSyncStatus();
    if (_disposed) return;
    final r = await warmRecorder(nb);
    r?.ownLogArrived();
  }

  /// Keep a live connection for the open server notebook only: one socket per
  /// open notebook (docs/server/06 §4). Others catch up when they are opened.
  void _followServerNotebook(String open) {
    for (final e in _serverBridges.entries) {
      if (e.key != open) unawaited(e.value.stop());
    }
    if (isServerNotebook(open)) _serverBridgeFor(open)?.start();
  }

  /// Close server notebook [nb]'s connection and forget its bridge, for a
  /// notebook that is leaving this device's list (binned, discarded or purged).
  /// Left running, the bridge kept a socket open and went on writing what
  /// arrived into the folder of a notebook no longer shown. A notebook brought
  /// back from the bin makes a new bridge the first time it is asked for.
  Future<void> _dropServerBridge(String nb) async {
    final bridge = _serverBridges.remove(nb);
    if (bridge != null) await bridge.stop();
  }

  /// Where server notebook [nb]'s connection stands, or null for a notebook
  /// that is not on a server.
  ServerLinkState? serverLinkState(String nb) =>
      isServerNotebook(nb) ? _serverBridgeFor(nb)?.linkState : null;

  /// Whether server notebook [nb] was closed with changes the server does
  /// not hold yet (so its dot must not say synced).
  bool serverUnsent(String nb) =>
      isServerNotebook(nb) && (_serverBridgeFor(nb)?.unsentAtStop ?? false);

  final Map<String, ({int at, String? page})> _heldPageCache = {};

  /// The page of server notebook [nb] with a file the server would not take
  /// (too big for it, or for the room left), or null. Everything else still
  /// syncs. Null too once no page here uses the file.
  String? serverHeldFilePage(String nb) {
    if (!isServerNotebook(nb)) return null;
    final held = _serverBridgeFor(nb)?.heldFiles ?? const <String>{};
    if (held.isEmpty) return null;
    // Asked for every row of the sidebar at every paint.
    final kept = _heldPageCache[nb];
    if (kept != null && nowMs() - kept.at < 5000) return kept.page;
    final page = _repo.pageUsingBlob(nb, held)?.title;
    _heldPageCache[nb] = (at: nowMs(), page: page);
    return page;
  }

  /// Whether a page of [nb], in the recycle bin or not, uses a file that is
  /// only on this device: the notebook may not leave it then.
  bool _holdsOnlyCopy(String nb) {
    final held = _serverBridgeFor(nb)?.heldFiles ?? const <String>{};
    return held.isNotEmpty &&
        _repo.pageUsingBlob(nb, held, orInBin: true) != null;
  }

  /// Why sending (or the connection) stopped for server notebook [nb].
  ServerProblemKind? serverProblem(String nb) =>
      isServerNotebook(nb) ? _serverBridgeFor(nb)?.problem : null;

  /// Ask to join a server. Returns the account (pending or approved) or
  /// throws [ServerProblem], whose code the screen puts in its own words.
  Future<ServerAccount> joinServer(
      {required String address,
      required String? code,
      required String name,
      String? memberId,
      String? email,
      String? org,
      String? orgKey,
      Map<String, dynamic>? waitingFor}) async {
    final a = await ServerAccount.join(
        workspace: _repo.workspaceDir.path,
        address: address,
        code: code,
        name: name,
        memberId: memberId,
        email: email,
        waitingFor: waitingFor,
        onlyOrg: org,
        orgKey: orgKey,
        label: thisComputerName,
        device: localDeviceId());
    _serverAccounts[a.org] = a;
    return a;
  }

  /// The person's own devices: the list, adding one, and what they ask each
  /// other (docs/server/28).
  OwnDevicesState get ownDevices =>
      _ownDevices ??= OwnDevicesState(this, _repo.workspaceDir.path)
        ..addListener(notifyListeners);
  OwnDevicesState? _ownDevices;

  @override
  String get thisDeviceName => thisComputerName;

  /// Joins a server one of the person's own devices let this one into.
  @override
  Future<ServerAccount> joinLetIn(
          {required String address,
          required String org,
          required String orgKey}) =>
      joinServer(
          address: address,
          code: null,
          name: thisComputerName,
          org: org,
          orgKey: orgKey);

  /// **What does [code] join** at the server at [address]? Only ever the
  /// server the code is for: see [ServerAccount.lookup].
  Future<ServerLookup> lookupServerCode(String address, String code) =>
      ServerAccount.lookup(
          address: address, code: code, device: localDeviceId());

  /// **Sign in with Google or Microsoft** on the server at [address]: starts
  /// it for this device. The caller opens [ServerSignIn.url], asks
  /// [ServerSignIn.poll], and joins with the code it gets.
  Future<ServerSignIn> beginServerSignIn(String address) =>
      ServerAccount.beginSignIn(
          address: address, device: localDeviceId(), label: thisComputerName);

  final _serverJoinWatches = <String, Future<JoinState>>{};

  /// **Wait for a join request to be answered**, then bring the notebooks in.
  /// One wait per server however often it is asked (the dialog and the app
  /// both listen to the same one). Keeps asking while the app is open; a
  /// failure to reach the server is waited out, never taken as an answer.
  Future<JoinState> watchServerJoin(ServerAccount a) =>
      _serverJoinWatches[a.org] ??= () async {
        try {
          var wait = 0;
          var answer = a.state;
          while (!_disposed && a.waiting) {
            try {
              answer = await a.waitForAnswer();
              wait = 0;
            } on ServerProblem catch (e) {
              if (e.code == 'no_key') return answer;
              await Future<void>.delayed(
                  reconnectWait(++wait, retryAfter: e.retryAfter)); // sleep-ok: the server is away
            }
          }
          if (!_disposed &&
              a.state == JoinState.approved &&
              answer == JoinState.approved) {
            try {
              await addServerNotebooks(a, joined: true);
            } on ServerProblem catch (e) {
              // Tried again the next time the app starts.
              debugPrint('[openote/server] bringing notebooks in: ${e.code}');
            }
            if (!_disposed) notifyListeners();
          }
          return answer;
        } finally {
          _serverJoinWatches.remove(a.org);
        }
      }();

  /// Requests asked before the app last closed are waited on again.
  void _resumeServerJoins() {
    ownDevices.poke();
    for (final a in serverAccounts()) {
      if (a.waiting) unawaited(watchServerJoin(a));
      // Classes and notebooks made since the app last ran, and classes that
      // ended, so the sidebar's headings are up to date (docs/server/19).
      if (a.state == JoinState.approved) {
        unawaited(() async {
          try {
            await addServerNotebooks(a);
          } catch (e) {
            debugPrint('[openote/server] class refresh: $e');
          }
        }());
      }
    }
  }

  /// How the connection to [account] stands, for the Servers list: that of
  /// the open notebook, when it is on that server; null when none of its
  /// notebooks is open (only the open notebook keeps a connection,
  /// docs/server/06 §4).
  ServerLinkState? serverAccountLinkState(ServerAccount account) {
    final open = notebookId;
    if (open == null) return null;
    final raw = _repo.getSetting(_serverKey(open));
    if (raw is! Map || raw['org'] != account.org) return null;
    return serverLinkState(open);
  }

  /// The organisation server notebook [nb] is on, or null.
  String? serverOrgName(String nb) {
    final raw = _repo.getSetting(_serverKey(nb));
    if (raw is! Map || raw['org'] is! String) return null;
    return _serverAccount(raw['org'] as String)?.orgName;
  }

  /// The account notebook [nb]'s server belongs to, or null.
  ServerAccount? serverAccountOf(String nb) {
    final raw = _repo.getSetting(_serverKey(nb));
    if (raw is! Map || raw['org'] is! String) return null;
    return _serverAccount(raw['org'] as String);
  }

  // ── Classes in the sidebar (docs/server/19, owner 5 December) ─────────

  final Map<String, ClassNotebookInfo?> _classInfo = {};

  /// Where server notebook [nb] sits in a class, or null when it is not in
  /// one (or not on a server). Read from its own `server.json`, which the
  /// bridge keeps, and kept until the next sync change.
  ClassNotebookInfo? classInfoOf(String nb) => _classInfo.putIfAbsent(nb, () {
        if (debugClassInfo != null) return debugClassInfo!(nb);
        final raw = _repo.getSetting(_serverKey(nb));
        if (raw is! Map || raw['space'] is! String || raw['org'] is! String) {
          return null;
        }
        final dir = notebookLogDir(nb);
        final st = dir == null ? null : ServerNotebookState.load(dir);
        return ClassNotebookInfo(
          spaceKey: '${raw['org']}/${raw['space']}',
          kind: st?.kind,
          level: st?.level ?? 'read',
          ended: raw['ended'] == true || st?.state == 'archived',
        );
      });

  /// The class [key] (`<org>/<space>`) as this device last heard of it. A
  /// class no longer in the server's list still has a name here, from the
  /// `spacesSeen` setting, and is marked ended.
  ClassSpace? classSpace(String key) {
    if (debugClassSpace != null) return debugClassSpace!(key);
    final slash = key.indexOf('/');
    if (slash < 0) return null;
    final org = key.substring(0, slash), id = key.substring(slash + 1);
    final a = _serverAccount(org);
    final live = a?.spaces.where((s) => s['id'] == id).firstOrNull;
    final seen = (_repo.getSetting(_spacesSeenKey) as Map?)?[key];
    final s = live ?? (seen is Map ? seen : null);
    if (s == null || s['name'] is! String) return null;
    return ClassSpace(
      key: key,
      name: s['name'] as String,
      color: s['color'] as String?,
      lead: s['role'] == 'lead',
      ended: live == null,
    );
  }

  /// For screenshots and tests: classes without a server.
  @visibleForTesting
  ClassNotebookInfo? Function(String nb)? debugClassInfo;
  @visibleForTesting
  ClassSpace? Function(String key)? debugClassSpace;

  static const _spacesSeenKey = 'serverSpacesSeen';
  static const _classFoldKey = 'classFolded';

  /// The notebooks column sorted into the person's own and each class.
  SidebarLayout get sidebarLayout => layoutSidebar(shownNotebooks,
      infoOf: classInfoOf, spaceOf: classSpace);

  /// Classes this device asked to join and is still waiting on: the title
  /// and who decides, for the sidebar's waiting line.
  List<({String title, String? approver})> get waitingClasses => [
        for (final a in serverAccounts())
          if (a.waiting && a.waitingFor?['title'] is String)
            (
              title: a.waitingFor!['title'] as String,
              approver: a.waitingFor!['approver'] as String?
            )
      ];

  bool isClassFolded(String key) =>
      ((_repo.getSetting(_classFoldKey) as List?) ?? const []).contains(key);

  void setClassFolded(String key, bool folded) {
    final list = [
      ...((_repo.getSetting(_classFoldKey) as List?) ?? const [])
          .whereType<String>()
          .where((k) => k != key),
      if (folded) key,
    ];
    _repo.setSetting(_classFoldKey, list.isEmpty ? null : list);
    navRevision++;
    notifyListeners();
  }

  /// Fold every notebook in [block], and the class with them.
  void foldClass(ClassBlock block) {
    for (final n in [...block.notebooks, ...block.students, ...block.groups]) {
      if (isNotebookUnfolded(n.id)) setNotebookUnfolded(n.id, false);
    }
  }

  /// Hide all of [block]'s notebooks from the sidebar (Manage shows them).
  void hideClass(ClassBlock block) {
    for (final n in [...block.notebooks, ...block.students, ...block.groups]) {
      if (n.id != notebookId) setNotebookHidden(n.id, true);
    }
  }

  /// The class block the open notebook is a person's work in, for the
  /// teacher's next-person strip; null otherwise.
  ClassBlock? get openStudentClass {
    final nb = notebookId;
    if (nb == null) return null;
    final info = classInfoOf(nb);
    if (info == null || info.kind != 'part') return null;
    for (final b in sidebarLayout.classes) {
      if (b.students.any((n) => n.id == nb)) return b;
    }
    return null;
  }

  /// Open [person]'s work at the page with the same title as the one open
  /// now, or at their first page (docs/server/19 §3).
  Future<void> openStudentAtSamePage(NotebookRef student) async {
    final open = pageId == null ? null : node(pageId!);
    final title = open?.title.trim().toLowerCase();
    await selectNotebook(student.id);
    setNotebookUnfolded(student.id, true);
    if (title == null || title.isEmpty) return;
    final match = nodes
        .where((n) =>
            n.kind == NodeKind.page && n.title.trim().toLowerCase() == title)
        .firstOrNull;
    if (match != null) await selectPage(match.id);
  }

  /// The notebooks column widens once, the first time a class appears, when
  /// the person has never set its width themselves (docs/server/19 §1).
  void _widenForClasses() {
    if (_repo.getSetting('navSectionsW') != null) return;
    if (navSectionsW >= kClassColumnWidth) return;
    navSectionsW = kClassColumnWidth;
    _repo.setSetting('navSectionsW', navSectionsW);
  }

  /// Keep [session]'s classes, and mark this server's class notebooks that are
  /// no longer listed as ended. Nothing on the device is removed (owner,
  /// 5 December): an ended class stays, read-only, until the person leaves.
  void _keepClasses(ServerAccount account, ServerSession session) {
    account.keepSpaces(session.spaces);
    final seen = Map<String, dynamic>.from(
        (_repo.getSetting(_spacesSeenKey) as Map?) ?? const {});
    for (final s in session.spaces) {
      if (s['id'] is String) seen['${account.org}/${s['id']}'] = s;
    }
    _repo.setSetting(_spacesSeenKey, seen);
    final listed = <String, Map<String, dynamic>>{
      for (final n in session.notebooks)
        if (n['id'] is String) n['id'] as String: n
    };
    for (final n in [..._repo.notebooks]) {
      final raw = _repo.getSetting(_serverKey(n.id));
      if (raw is! Map || raw['org'] != account.org) continue;
      final serverId = raw['notebook'];
      final now = listed[serverId];
      final next = Map<String, dynamic>.from(raw);
      if (now != null) {
        if (now['space'] is String) next['space'] = now['space'];
        next.remove('ended');
      } else if (next['space'] is String) {
        next['ended'] = true;
      }
      if (next.toString() != raw.toString()) {
        _repo.setSetting(_serverKey(n.id), next);
      }
    }
    if (session.spaces.isNotEmpty) _widenForClasses();
    _classInfo.clear();
    navRevision++;
  }

  /// **Bring [account]'s notebooks onto this device** that belong here, and
  /// note the rest. A notebook comes onto a device only when that device
  /// joins it (owner, 19 Dec 2026: "They shouldn't automatically be
  /// added"): [joined] is true right after a join on this device, when the
  /// notebooks this person newly has are what they joined. A class's
  /// notebooks still come with the class. Everything else stays on the
  /// server, listed in the server window with Add to this device. Returns
  /// how many were added. Throws [ServerProblem] when the server cannot be
  /// asked; a notebook that cannot be read in all the way is not added (it
  /// is tried again next time).
  ///
  /// **Their own devices are one person** (owner, 25 Dec 2026): the
  /// notebooks this person made themselves come onto every device, as they
  /// are made, and a device just added with a device code gets everything it
  /// is on here ([joined]). Hiding one here, with Remove from this device, is not
  /// passed on. Notebooks shared with them later still wait to be added.
  @override
  Future<int> addServerNotebooks(ServerAccount account,
      {bool joined = false,
      void Function(String title)? onNotebook}) async {
    final session = await account.ensureSession(again: true);
    final known = _serverNotebooksHere(account);
    _keepClasses(account, session);
    await _syncNames(account, session);
    final seen = account.seen;
    var added = 0;
    for (final n in session.notebooks) {
      final id = n['id'];
      if (id is! String || known.contains(id)) continue;
      if (n['state'] == 'deleted') continue;
      final inClass = n['space'] is String;
      // With no list yet: right after the first join here, everything is
      // what was joined; otherwise (an account from before this was added)
      // what is there is already on the devices that had it.
      final fresh = seen == null ? joined : !seen.contains(id);
      // A notebook this person made on another of their devices comes too
      // (owner, 25 Dec 2026): their devices are one person. One they hid here
      // with Remove from this device was seen before, so it stays away.
      final own = n['mine'] == true && fresh;
      if (!inClass && !((joined && fresh) || own)) continue;
      if (await _addServerNotebook(account, n, onNotebook: onNotebook)) {
        added++;
      }
    }
    account.keepSeen([
      for (final n in session.notebooks)
        if (n['id'] is String) n['id'] as String
    ]);
    _invalidateSyncStatus();
    notifyListeners();
    return added;
  }

  final _ownSweep = <String, DateTime>{};

  /// **One person on all their devices**: every so often, brings onto this
  /// device the notebooks this person made on another of their devices
  /// ([addServerNotebooks] picks them out). Each server is asked at most
  /// every ten minutes, and a server that cannot be reached is left for next
  /// time.
  Future<void> bringOwnNotebooks() async {
    for (final a in serverAccounts()) {
      if (_disposed || a.state != JoinState.approved) continue;
      final last = _ownSweep[a.org];
      if (last != null &&
          DateTime.now().difference(last) < const Duration(minutes: 10)) {
        continue;
      }
      _ownSweep[a.org] = DateTime.now();
      try {
        await addServerNotebooks(a);
      } on Object catch (e) {
        debugPrint('[openote/server] own notebooks: $e');
      }
    }
  }

  /// The ids, on [account]'s server, of the server notebooks on this device
  /// (the recycle bin's included).
  Set<String> _serverNotebooksHere(ServerAccount account) => <String>{
        for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks])
          if (_repo.getSetting(_serverKey(n.id)) case {'org': final String o, 'notebook': final String id}
              when o == account.org)
            id
      };

  /// The id on its server of server notebook [nb] here, or null.
  String? serverNotebookId(String nb) => switch (_repo.getSetting(_serverKey(nb))) {
        {'notebook': final String id} => id,
        _ => null,
      };

  /// Whether server notebook [serverId] is on this device.
  bool hasServerNotebook(ServerAccount account, String serverId) =>
      _serverNotebooksHere(account).contains(serverId);

  /// **Add to this device**: server notebook [serverId], which this person
  /// may open, filled from the server before it is listed. True when it was
  /// added (or was here already).
  Future<bool> addServerNotebook(ServerAccount account, String serverId) async {
    if (hasServerNotebook(account, serverId)) return true;
    final session = await account.ensureSession(again: true);
    final n = session.notebooks.firstWhere((x) => x['id'] == serverId,
        orElse: () => const <String, dynamic>{});
    if (n.isEmpty || n['state'] == 'deleted') return false;
    final ok = await _addServerNotebook(account, n);
    account.keepSeen([serverId]);
    _invalidateSyncStatus();
    notifyListeners();
    return ok;
  }

  static const _serverFolderKey = 'serverFolder:';

  /// The folder server notebook [id] had here before Remove from this device,
  /// when it is not the account's own (a notebook that was moved to the
  /// server keeps the folder it had). It must be found again: this device's
  /// own log is in it, and without that log the server would hold more of it
  /// than this device does, which stops all sending.
  String? _keptServerFolder(String id) {
    final dir = _repo.getSetting('$_serverFolderKey$id');
    if (dir is! String || !Directory(dir).existsSync()) return null;
    return ServerNotebookState.load(dir).notebook == id ? dir : null;
  }

  Future<bool> _addServerNotebook(ServerAccount account, Map<String, dynamic> n,
      {void Function(String title)? onNotebook}) async {
    final id = n['id'] as String;
    final title = (n['title'] is String && (n['title'] as String).trim().isNotEmpty)
        ? (n['title'] as String).trim()
        : strings.defaultNotebookName;
    onNotebook?.call(title);
    final String dir;
    try {
      dir = _keptServerFolder(id) ?? account.notebookDir(id);
    } on ServerProblem {
      return false;
    }
    OpLogStore(Directory(dir))
        .ensureInitialised(notebookId: id, title: title, words: strings);
    final st = ServerNotebookState.load(dir)
      ..notebook = id
      ..title = title
      ..kind = n['kind'] as String?
      ..level = n['level'] as String? ?? 'read'
      ..state = n['state'] as String? ?? 'active';
    st.save();
    final ref = await _repo.adoptLogDirectory(dir, title: title);
    _repo.setSetting(_serverKey(ref.id), {
      'org': account.org,
      'notebook': id,
      if (n['space'] is String) 'space': n['space'],
    });
    // **Read in all the way before it is listed or opened**, for the reason
    // joinNotebookFromFolder gives: a page opened half-folded is an old page.
    final bridge = _serverBridgeFor(ref.id);
    if (bridge != null) {
      bridge.start();
      await bridge.caughtUp(timeout: const Duration(seconds: 60));
      await _syncPullComplete(ref.id);
      if (notebookId != ref.id) unawaited(bridge.stop());
    }
    return true;
  }

  /// The servers a notebook can be moved to (docs/server/14 §3.4): every one
  /// this device has joined where this person may add notebooks (the owner,
  /// or anyone once the owner allows it). Personal servers come first, then
  /// the rest, each by name, so a person with several servers chooses where
  /// it goes. A server that does not take personal notebooks refuses, and the
  /// move says so.
  List<ServerAccount> moveTargets() {
    final all = [
      for (final a in serverAccounts())
        if (a.state == JoinState.approved && a.mayAddNotebooks) a
    ];
    all.sort((x, y) {
      final p = (x.kind == 'personal' ? 0 : 1) - (y.kind == 'personal' ? 0 : 1);
      return p != 0
          ? p
          : x.orgName.toLowerCase().compareTo(y.orgName.toLowerCase());
    });
    return all;
  }

  /// Whether notebook [nb] can be moved to a server: one kept on this device,
  /// or one in a cloud folder, which then leaves that folder on this device
  /// ([moveNotebookToServer]). A Drive folder notebook or one that syncs
  /// through git is not offered it (14 §3.4).
  bool canMoveToServer(String nb) {
    if (isServerNotebook(nb) || isFolderNotebook(nb)) return false;
    final git = _repo.getSetting(_gitKey(nb));
    if (git is Map && git['enabled'] == true) return false;
    return notebookLogDir(nb) != null;
  }

  /// The cloud folder notebook [nb] syncs through, by name, when moving it to
  /// a server would take it out of one: what the move's question names.
  String? moveToServerLeaves(String nb) {
    final dir = notebookLogDir(nb);
    if (dir == null) return null;
    return cloudFolderContaining(dir, also: _syncRoots)?.name;
  }

  /// **Forget server [account] on this device** (docs/server/15 B1). This
  /// device signs itself out on the server when it can reach it; each of the
  /// server's notebooks becomes an ordinary notebook in the folder it is in
  /// now; then the account file is moved aside and the key dropped. Nothing
  /// in any notebook is deleted. Returns how many notebooks it kept.
  Future<int> forgetServer(ServerAccount account) async {
    var signedOut = account.state != JoinState.approved;
    if (account.state == JoinState.approved) {
      try {
        await account
            .manage('DELETE', '/api/v1/me/devices/${account.device}')
            .timeout(const Duration(seconds: 10));
        signedOut = true;
      } catch (e) {
        // Away, or another organisation now: the server's admin can still
        // remove this device. Forgetting here goes ahead either way.
        debugPrint('[openote/server] signing out of ${account.org}: $e');
      }
    }
    var kept = 0;
    for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks]) {
      final raw = _repo.getSetting(_serverKey(n.id));
      if (raw is! Map || raw['org'] != account.org) continue;
      final bridge = _serverBridges.remove(n.id);
      if (bridge != null) await bridge.stop();
      _repo.setSetting(_serverKey(n.id), null);
      kept++;
    }
    // Not signed out: the key stays, so joining this server again can sign
    // this device out first and then join as new.
    account.forget(keepKey: !signedOut);
    _serverAccounts.remove(account.org);
    _serverJoinWatches.remove(account.org);
    _invalidateSyncStatus();
    notifyListeners();
    return kept;
  }

  /// The account already joined at [address], if any: for "this address now
  /// belongs to another organisation", where the old one can be forgotten.
  ServerAccount? serverAccountAt(String address) {
    final origin = serverOrigin(address);
    if (origin == null) return null;
    return serverAccounts().where((a) => a.origin == origin).firstOrNull;
  }

  /// The sharing of server notebook [nb], when this person may share it: its
  /// owner, on a personal server (docs/server/14 §3.2). Null otherwise.
  NotebookSharing? sharingFor(String nb) {
    final raw = _repo.getSetting(_serverKey(nb));
    if (raw is! Map) return null;
    final org = raw['org'], notebook = raw['notebook'];
    if (org is! String || notebook is! String) return null;
    final account = _serverAccount(org);
    if (account == null || account.kind != 'personal') return null;
    final dir = notebookLogDir(nb);
    if (dir == null || ServerNotebookState.load(dir).level != 'manage') {
      return null;
    }
    return NotebookSharing(account, notebook);
  }

  /// **Move notebook [nb] to [account]'s server** (docs/server/14 §3.4): a
  /// new notebook there, filled from this one, which then syncs through it.
  /// The notebook keeps its folder, its pages and its history on this device,
  /// and nothing is read back.
  ///
  /// Returns null when it moved, or the [ServerProblem] code. On any failure
  /// the notebook here is as it was, and the half-made one on the server goes
  /// to its bin.
  Future<String?> moveNotebookToServer(String nb, ServerAccount account,
      {void Function(int done, int all)? onProgress}) async {
    if (!canMoveToServer(nb)) return 'forbidden';
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    final dir = notebookLogDir(nb);
    if (ref == null || dir == null) return 'not_found';
    // Everything typed so far is in the log before the log is read.
    await flushSave();
    final id = newId();
    var made = false;
    try {
      await account.manage('POST', '/api/v1/notebooks',
          body: {'id': id, 'title': ref.title, 'kind': 'personal'});
      made = true;
      final result = await ServerImport(
        link: ImportAccountLink(account),
        notebook: id,
        store: OpLogStore(Directory(dir)),
        self: account.device,
      ).run(onProgress: onProgress);
      // **Out of a cloud folder, on this device only** (owner, 18 December
      // 2026: "Still allow it, but have a confirmation popup and say they
      // will need to manually share access again"). The notebook's folder is
      // copied beside the server's other notebooks and this device follows
      // the copy; the one in the cloud folder is left exactly as it was, for
      // whoever else uses it there. Two ways of syncing one folder at once
      // would have the cloud client and the server both writing the same
      // logs. A failed copy changes nothing here (the registry moves only
      // after every byte is checked) and lands in the catch below.
      var into = dir;
      if (cloudFolderContaining(dir, also: _syncRoots) != null) {
        into = await _relocateLog(nb, () => _repo.moveNotebookTo(nb, '',
            exactDir: account.notebookDir(id), keepSource: true));
        _invalidateSyncStatus();
        if (nb == notebookId) {
          await _loadNotebook();
          unawaited(_startWatching());
        }
      }
      // Only now does the folder know about the server: the next connection
      // finds it holds everything up to [lastPos] and reads nothing again.
      ServerNotebookState.load(into)
        ..notebook = id
        ..epoch = result.epoch
        ..have = result.lastPos
        ..sent = result.sent
        ..title = ref.title
        ..held = result.held
        ..kind = 'personal'
        ..level = 'manage'
        ..state = 'active'
        ..save();
      _repo.setSetting(_serverKey(nb), {'org': account.org, 'notebook': id});
    } catch (e) {
      // Anything at all: the folder is untouched, so the notebook is as it
      // was, and the half-made copy goes to the server's bin.
      if (e is! ServerProblem) debugPrint('[openote/server] move: $e');
      if (made) {
        try {
          await account.manage('DELETE', '/api/v1/notebooks/$id');
        } on ServerProblem catch (e2) {
          debugPrint('[openote/server] could not bin the half-moved notebook: ${e2.code}');
        }
      }
      return e is ServerProblem ? e.code : 'failed';
    }
    _invalidateSyncStatus();
    if (notebookId == nb) _followServerNotebook(nb);
    notifyListeners();
    return null;
  }

  /// Join a notebook from a git URL — the other half of publishing one.
  ///
  /// "I want to be able to create and push my notebook to github from within
  /// the app" has a second machine at the end of it, and this is that machine.
  /// Paste the URL, get the notebook.
  ///
  /// Returns null on success, or a message to show. Never throws.
  ///
  /// The order is: clone, register, select, turn git on, pull. Selecting
  /// BEFORE writing the git setting matters — [setGitEnabled] keys on
  /// `notebookId` and `_git` resolves `currentNotebook.logDirPath`, so doing
  /// it earlier would file the new notebook's remote under the old notebook's
  /// name and point the sync at the wrong directory.
  Future<String?> joinNotebookFromGit(String url,
      {void Function(String stage)? onProgress}) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return strings.joinGitPasteAddress;
    if (await GitSync.gitExecutable() == null) {
      return strings.syncGitMissing;
    }

    // Already here? Match on the remote recorded for each notebook, INCLUDING
    // ones whose git switch is currently off — turning it off keeps the
    // address on disk, so reading through `gitRemoteFor` would miss a notebook
    // the user had merely paused and clone a second ~100 MB copy beside it.
    for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks]) {
      final raw = _repo.getSetting(_gitKey(n.id));
      final known = raw is Map ? raw['remote'] : null;
      if (known is String && _sameRepo(known, trimmed)) {
        await selectNotebook(n.id);
        return null;
      }
    }

    onProgress?.call(strings.joinGitDownloading);
    // Named from the URL rather than the manifest, because the directory has
    // to exist before the manifest inside it can be read.
    final name = repoNameFor(_repoNameFromUrl(trimmed));
    final into = _repo.freeLogDirPath(name);
    final cloned =
        await GitSync.clone(trimmed, into, token: _githubToken);
    if (!cloned.ok) {
      try {
        final d = Directory(into);
        if (d.existsSync()) d.deleteSync(recursive: true);
      } catch (_) {
        // A half-clone left behind would make the next attempt fail with
        // "there is already something there", which reads as a different
        // problem than the one that actually happened.
      }
      return _explainClone(cloned.message);
    }

    // The manifest is the notebook's own name for itself, and it is better
    // than the repository's: someone's "Year 12 — Physics" became
    // "Year-12-Physics" on the way to GitHub, and this puts it back.
    var title = name;
    String? knownId;
    try {
      final mf = File(p.join(into, 'manifest.json'));
      if (mf.existsSync()) {
        final j = jsonDecode(mf.readAsStringSync());
        if (j is Map) {
          final t = j['title'];
          if (t is String && t.trim().isNotEmpty) title = t.trim();
          final i = j['notebookId'];
          if (i is String && i.isNotEmpty) knownId = i;
        }
      }
    } catch (_) {
      // A missing or unreadable manifest is not fatal — the logs are the
      // notebook, and the name is cosmetic.
    }
    if (knownId == null) {
      // Not an Openote notebook, or one from before manifests. Either way the
      // pull below would produce an empty notebook and no explanation.
      if (!Directory(p.join(into, 'ops')).existsSync()) {
        try {
          Directory(into).deleteSync(recursive: true);
        } catch (_) {}
        return strings.joinGitNotNotebook;
      }
    }

    onProgress?.call(strings.navOpening);
    final ref = await _repo.adoptLogDirectory(into, title: title);
    await selectNotebook(ref.id);
    // Git on, with the address it came from, so it keeps in step from here
    // without the user setting anything up. `setGitEnabled` runs a cycle,
    // which is the pull that materialises the notebook into its empty
    // container.
    await setGitEnabled(true, remote: trimmed);
    onProgress?.call(strings.openFolderReading);
    // Explicitly as well, because `setGitEnabled`'s cycle only folds what
    // `syncOnce` returns from and a fresh clone's ops are already on disk
    // before the first pull ever runs.
    await syncPull(ref.id);
    reloadNodes();
    await _loadNotebook();
    notifyListeners();
    return null;
  }

  /// Are these two URLs the same repository?
  ///
  /// Compared on host and path with the scheme, any `user@`, a `.git` suffix
  /// and case set aside, so `https://github.com/you/n.git`,
  /// `https://github.com/You/N`, and `git@github.com:you/n.git` are one
  /// notebook rather than three.
  static bool _sameRepo(String a, String b) => _repoKey(a) == _repoKey(b);

  static String _repoKey(String url) {
    var s = url.trim().toLowerCase();
    final scheme = s.indexOf('://');
    if (scheme >= 0) s = s.substring(scheme + 3);
    final at = s.indexOf('@');
    if (at >= 0) s = s.substring(at + 1);
    s = s.replaceFirst(':', '/');
    if (s.endsWith('.git')) s = s.substring(0, s.length - 4);
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  static String _repoNameFromUrl(String url) {
    final key = _repoKey(url);
    final slash = key.lastIndexOf('/');
    final last = slash >= 0 ? key.substring(slash + 1) : key;
    // stays-english: a folder name, for an address with nothing in it
    return last.isEmpty ? 'Notebook' : last;
  }

  /// Git's clone failures, in words that say what to do.
  String _explainClone(String message) {
    final m = message.toLowerCase();
    if (m.contains('authentication failed') ||
        m.contains('could not read username') ||
        m.contains('terminal prompts disabled')) {
      return strings.joinGitNeedsSignIn;
    }
    if (m.contains('repository not found') || m.contains('not found')) {
      return strings.joinGitNotFound;
    }
    if (m.contains('could not resolve host')) return strings.joinGitUnreachable;
    return strings.joinGitFetchFailed(message.split('\n').first);
  }

  /// Create a repository on GitHub for this notebook, and push it there.
  ///
  /// The whole point of the feature: one button, from an empty notebook to
  /// notes that exist somewhere other than this laptop. Returns null on
  /// success, or a message.
  ///
  /// Order matters. The repository is created FIRST and the remote set only
  /// once GitHub has confirmed it, because a remote pointing at a repository
  /// that does not exist is a notebook that reports a sync failure every
  /// minute forever.
  Future<String?> createGitHubRepo({bool private = true, String? name}) async {
    if (!githubConnected) return strings.gitConnectFirst;
    if (notebookId == null) return strings.gitOpenFirst;
    if (gitBusy) return null;
    gitBusy = true;
    _gitSay(strings.gitCreating);
    notifyListeners();
    try {
      final made = await GitHubApi(_githubToken!,
              baseUrl: debugGitHubBase, words: strings)
          .createRepo(
          name?.trim().isNotEmpty == true
              ? repoNameFor(name!)
              : repoNameFor(currentNotebook.title),
          private: private,
          description: strings.gitRepoDescription(currentNotebook.title));
      if (!made.ok) {
        _gitSay(made.error, failed: true);
        return made.error;
      }
      _gitEnabled = true;
      _gitRemote = made.cloneUrl;
      _repo.setSetting(
          _gitKey(notebookId!), {'enabled': true, 'remote': _gitRemote});
      final git = _git;
      await git.init();
      await git.setRemote(_gitRemote!);
      // The notebook is shared as of this line. Copy the blob bytes out before
      // the push, or the repository gets op logs referencing pictures it does
      // not contain.
      materialiseBlobsIfShared(notebookId!);
      _invalidateSyncStatus();
      _gitSay(strings.gitSending(made.fullName!));
      notifyListeners();
      await flushSave();
      // stays-english: a commit message
      final pushed = await git.syncOnce(message: 'Openote: ${currentNotebook.title}');
      if (!pushed.ok) {
        // The repository is real and the remote is set, so this is recoverable
        // by pressing Sync now — say so rather than leaving them wondering
        // whether to create another one.
        _gitSay(
            strings.gitCreatedNotSent(
                made.fullName!, pushed.message.split('\n').first),
            failed: true);
        return gitStatus;
      }
      _gitSay(strings.gitSent(made.fullName!));
      return null;
    } catch (e) {
      _gitSay(strings.gitCreateFailed('$e'), failed: true);
      return gitStatus;
    } finally {
      gitBusy = false;
      notifyListeners();
    }
  }

  /// Run one cycle now, and report what happened.
  ///
  /// Never throws: a sync failure is a message, not an exception. It is also
  /// never silent — a push that did not happen while the user believes their
  /// notes are safe elsewhere is the one outcome worth being loud about.
  /// Returns how many of the other devices' changes this cycle brought in, so
  /// a caller that asked for it by hand can say what happened.
  Future<int> syncGitNow() async {
    if (!_gitEnabled || notebookId == null || gitBusy) return 0;
    final nb = notebookId!;
    var folded = 0;
    gitBusy = true;
    notifyListeners();
    try {
      // The logs have to be on disk before they can be committed.
      await flushSave();
      // stays-english: a commit message
      final r = await _git.syncOnce(message: 'Openote: ${currentNotebook.title}');
      // **Fold in whatever the pull brought down.** Without this the cycle was
      // only half a sync: `git pull` wrote the other device's log files into
      // `ops/` and then nothing read them, so the notes arrived on disk and
      // stayed invisible. Worse than invisible — the recorder replays them at
      // the next launch WITHOUT writing them to the container, and the next
      // local save is diffed against that state, so an edit here can undo an
      // edit there.
      //
      // Unconditional, deliberately. `syncOnce` is pull → commit → push, and a
      // failure at the commit or the push says nothing about the pull that
      // already succeeded: those files are on disk either way, and refusing to
      // read them because a later step failed is how a merge gets lost.
      // `syncPull` is cheap when there is nothing pending — it reads the
      // watermark and returns 0.
      folded = await syncPull(nb);
      githubRejected =
          !r.ok && githubConnected && isGitSignInFailure(r.message);
      _gitSay(
          r.ok
              ? (folded > 0
                  ? strings.shellPulled(folded)
                  : strings.shellAlreadyUpToDate)
              : strings.gitSyncFailed(friendlyGitFailure(r.message,
                  connected: githubConnected, words: strings)),
          failed: !r.ok);
    } catch (e) {
      _gitSay(strings.gitSyncFailed('$e'), failed: true);
    } finally {
      gitBusy = false;
      _invalidateSyncStatus();
      notifyListeners();
    }
    return folded;
  }

  /// Ask for a sync once the user stops typing.
  ///
  /// Long — a minute — and deliberately so. Saving is debounced at 700ms
  /// because losing edits matters; a commit every 700ms would be a commit per
  /// sentence and a push per commit, which is noise on the remote and a
  /// network round trip while someone is mid-paragraph. A minute of quiet is
  /// a natural pause, and shutdown flushes anything still pending.
  void scheduleGitSync() {
    if (!_gitEnabled) return;
    _gitDebounce?.cancel();
    _gitDebounce = Timer(const Duration(seconds: 60), syncGitNow);
  }

  // ── Operation log (ADR-0006, shadow mode) ────────────────────────────
  //
  // Every mutation below also records an op into
  // `<Notebook>.onotebook/ops/<device>.oplog`, beside the `.onote`. The
  // container stays authoritative; the log is written alongside so that
  // "rebuild from the log and compare" is a check we can run today. When the
  // two agree consistently, the container can be demoted to a rebuildable
  // cache and the log becomes the synced artifact — at which point none of the
  // call sites below change.

  /// One recorder per notebook touched this session. Keyed because **imports
  /// write into a notebook that isn't the open one**, and a log that misses
  /// imported content is exactly the kind of quiet incompleteness this whole
  /// arrangement exists to catch.
  final Map<String, SyncRecorder> _recorders = {};

  /// Set false by tests that don't want log files written beside their fixture.
  static bool syncLogEnabled = true;

  /// Notebooks whose files another isolate currently owns.
  ///
  /// While the import writer isolate is running, it holds the notebook's
  /// container **and** appends to this device's op log inside its `.onotebook`.
  /// A recorder opened here would be a second writer on that same log file —
  /// which is the one thing ADR-0006's whole correctness argument forbids, and
  /// it is not hypothetical: the notebook manager draws a sync dot per row, and
  /// a sync dot asks for the device count, and the device count opens a
  /// recorder. Merely *listing* notebooks during an import would have done it.
  final Set<String> _importingNotebooks = {};

  /// Hand [nb]'s files to another isolate. Idempotent.
  void beginExclusiveImport(String nb) {
    _importingNotebooks.add(nb);
    _recorders.remove(nb);
    _repo.closeNotebook(nb);
  }

  /// Take them back after a **successful** import. The next read reopens the
  /// container; the log the writer wrote replays in the background so the first
  /// edit doesn't pay for it.
  void endExclusiveImport(String nb) {
    _importingNotebooks.remove(nb);
    _repo.closeNotebook(nb);
    _invalidateSyncStatus();
    // The import just wrote the biggest log this notebook will ever gain in
    // one sitting. Start its replay now, off-thread, so the recorder is ready
    // before the user's first edit — the alternative is a multi-second hitch
    // on the first keystroke into their freshly imported notes.
    unawaited(warmRecorder(nb));
  }

  /// Take them back after a **cancelled or failed** import, where the notebook
  /// is about to be discarded.
  ///
  /// Identical to [endExclusiveImport] except that it does not start a replay.
  /// Warming here raced the teardown: the replay's `announceDevice` rewrites
  /// `.onotebook/manifest.json`, and landing after the purge had deleted the
  /// directory recreated it — an orphaned `.onotebook` that no registry entry
  /// claims, which is exactly what the free-name search downstream trips over.
  void abandonExclusiveImport(String nb) {
    _importingNotebooks.remove(nb);
    _repo.closeNotebook(nb);
    _invalidateSyncStatus();
  }

  /// This installation's device id, minted on first use.
  ///
  /// The same value `DeviceIdentity.resolve` would settle on for a notebook with
  /// no log — which a brand-new import target always is, so the fork check has
  /// nothing to compare against and cannot fire. Public because the import
  /// writer isolate has no access to workspace settings and must be told, and
  /// because the folder watcher needs to know which log is its own without
  /// opening a recorder to ask.
  String localDeviceId() {
    final existing = _repo.getSetting(DeviceIdentity.settingsKey) as String?;
    if (existing != null && existing.isNotEmpty) return existing;
    final id = newId();
    _repo.setSetting(DeviceIdentity.settingsKey, id);
    return id;
  }

  /// Record how far the writer isolate got in [nb]'s log.
  ///
  /// Not optional. The seq lives in workspace settings, the isolate cannot write
  /// there, and a log that runs ahead of the remembered seq is precisely the
  /// signal `DeviceIdentity.resolve` reads as "another installation has been
  /// writing as us" — so skipping this would fork the device id on the next
  /// open of every imported notebook.
  void rememberImportedSeq(String nb, int seq) {
    if (seq <= 0) return;
    _rememberSeq(nb, seq);
  }

  /// Where [nb]'s last-written seq is remembered durably.
  ///
  /// **Local**, because the record only means anything as a claim about this
  /// installation — a copy inside the notebook would travel to a second one and
  /// agree with it. See `sync/device_seq.dart`.
  ///
  /// **And its own directory, not `.cache/<id>/`.** That one belongs to the
  /// container demotion, which treats anything in it as the leftovers of a
  /// migration that never committed: `Repository._settleDemotion` deletes it on
  /// every open of a notebook that is not demoted, and `demoteContainerToCache`
  /// clears it before it starts. Either would take the record with it.
  ///
  /// `findOrphanFiles` collects only `.onote`, `.onotebook` and stray WAL files,
  /// so this is invisible to it and cannot be offered to anybody as a leftover.
  DeviceSeqStore _seqStoreFor(String nb) => DeviceSeqStore(
      Directory(p.join(_repo.workspaceDir.path, '.devseq', nb)));

  /// The recorder for [nb], opening one **synchronously** if none exists.
  ///
  /// The synchronous open replays the whole log on the calling thread — half a
  /// second for a big imported notebook, and that is what froze the app at
  /// launch and at the end of every import. So the rules are now:
  ///
  /// - **Mutations** call this. They cannot wait, and an op that isn't recorded
  ///   is a hole in the log, so the hitch is the price of correctness — paid
  ///   almost never, because [warmRecorder] runs the replay in a background
  ///   isolate the moment a notebook is opened, imported or selected, and a
  ///   cache hit here is free.
  /// - **Status reads never call this.** [syncDeviceCount] lists log files with
  ///   a bare [OpLogStore]; the watcher takes paths, not a recorder. A read
  ///   that opened a recorder was the launch freeze.
  SyncRecorder? _recorderFor(String nb) {
    if (!syncLogEnabled) return null;
    if (_importingNotebooks.contains(nb)) return null;
    final existing = _recorders[nb];
    if (existing != null) return existing;
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    if (ref == null) return null;
    try {
      final r = SyncRecorder.open(
        notebookId: nb,
        notebookPath: ref.file,
        title: ref.title,
        seedTitle: !isServerNotebook(nb),
        logDir: ref.logDir,
        readSetting: _repo.getSetting,
        writeSetting: _repo.setSetting,
        seqOf: _seqStoreFor(nb).read,
        rememberSeq: _seqStoreFor(nb).write,
        // **Always, not only when the notebook looks shared** (v0.17 plan,
        // Step 5). `notebookIsShared` was a disk trade that quietly made the
        // log unable to rebuild the notebook it describes: measured on the
        // owner's real import, 378 of the 488 blobs its log names — 26.3 MB,
        // every one of them a PNG — had no bytes in `blobs/`, so a rebuild
        // produced a structurally perfect notebook (same=329 differing=0) with
        // 271 of 271 image blocks broken across 44 pages. Nothing on screen
        // said so, because a page that references a picture by hash is
        // byte-identical to the same page with its bytes intact.
        materialiseBlobs: true,
      );
      _recorders[nb] = r;
      r.onTakenOver = () => _ownLogTakenOver(nb, r);
      _noteOwnLogUnread(nb, r);
      _noteVersionChoices(nb, r);
      _backfillTree(nb, r);
      // Copy the container's blobs into `blobs/` — for a shared notebook that
      // is the whole point, and it is a no-op for a local-only one. In the
      // background either way: on a real imported notebook this is hundreds of
      // images, and doing it inline would stall the open.
      _startBlobBackfill(nb, r);
      _logError = null; // the log is reachable again
      _noteLogAhead(nb, r);
      return r;
    } catch (e) {
      // Shadow mode must never be able to break saving. The container is still
      // authoritative, so a log we cannot write is a degraded check, not lost
      // data — and failing the user's save to protect a shadow would be an
      // absurd trade. That half of the reasoning still holds; the SILENCE does
      // not, and never did.
      //
      // This is the first of three reachable ways a save stops being recorded
      // with nothing whatever on screen (v0.17 plan, Step 1): a full disk, a
      // permission error, a cloud client holding the file, or an `.oplog`
      // truncated inside a multi-byte character. Today the container catches
      // the fall. After the demotion it does not, and every one of them becomes
      // permanent loss the user was never told about. So: still never throw,
      // but always say so.
      // stays-english: a note for the log and Details, not a message
      _noteLogProblem('log unavailable for $nb', e);
      return null;
    }
  }

  /// Record that a notebook's change history could not be kept up to date.
  ///
  /// Never throws and never fails a save: the container is still authoritative,
  /// so the notes themselves are on disk. What they are not is *recorded* — so
  /// the message describes that consequence (other devices and backups fall
  /// behind) rather than reciting the exception, which is [SaveProblem.details]'
  /// job.
  ///
  /// Safe to call from a synchronous mutation path: `_recorderFor` already
  /// carries a "nothing that runs during a build may call it" invariant, so
  /// this notification can never land mid-frame.
  /// Another writer was found in this device's log for [nb]
  /// (`SyncRecorder.onTakenOver`): fork the device id and drop the recorder,
  /// so the next write replays the log and writes under the new id. The write
  /// that found it was refused; the save path records it again next time,
  /// because its base did not move.
  void _ownLogTakenOver(String nb, SyncRecorder r) {
    debugPrint('[openote/sync] another writer is using this device\'s id in '
        '$nb; continuing under a new one');
    DeviceIdentity.forkNow(
      writeSetting: _repo.setSetting,
      rememberSeq: (s) => _rememberSeq(nb, s),
    );
    if (identical(_recorders[nb], r)) _recorders.remove(nb);
  }

  // ── Two versions of a box (conflict copies, owner 3 December) ─────────

  final Map<String, List<BoxVersions>> _versionChoices = {};

  /// Boxes of the open notebook that two devices changed at the same time
  /// under one device's name, with versions that cannot be put together
  /// (`SyncRecorder.versionChoices`). The status bar offers the choice while
  /// this is not empty.
  List<BoxVersions> get versionChoices =>
      _versionChoices[notebookId] ?? const [];

  Future<void>? _versionLookup;

  /// The last look for boxes with two versions, for a test to wait on.
  @visibleForTesting
  Future<void> get debugVersionLookup => _versionLookup ?? Future.value();

  /// For the screenshots: a list as if two installs had written it.
  @visibleForTesting
  void debugSetVersionChoices(String nb, List<BoxVersions> found) {
    _versionChoices[nb] = found;
    notifyListeners();
  }

  /// Look again for boxes with two versions, after an open or a pull. Free
  /// when no two versions of one op were ever folded.
  void _noteVersionChoices(String nb, SyncRecorder r) {
    if (r.state.divergent.isEmpty && !_versionChoices.containsKey(nb)) return;
    _versionLookup = r.versionChoices().then((found) {
      if (_disposed || !identical(_recorders[nb], r)) return;
      if (found.isEmpty) {
        if (_versionChoices.remove(nb) == null) return;
      } else {
        _versionChoices[nb] = found;
      }
      notifyListeners();
    }, onError: (Object e) {
      // stays-english: a note for the log, not a message
      debugPrint('[openote/sync] could not list versions in $nb: $e');
    });
  }

  /// Keep what the person chose for each box: [keep] maps a box to the
  /// version to keep (null removes the box), and a box in [both] keeps its
  /// current version with the others beside it. Recorded as ordinary edits,
  /// then written into the notebook by a pull, which records any unsaved
  /// edit of the open page first.
  Future<void> keepVersions(String nb,
      {Map<BoxVersions, Map<String, dynamic>?> keep = const {},
      Set<BoxVersions> both = const {}}) async {
    final r = _recorderFor(nb);
    if (r == null) return;
    try {
      for (final c in both) {
        r.keepBoth(c);
      }
      for (final e in keep.entries) {
        r.keepVersion(e.key, e.value);
      }
    } catch (e) {
      // stays-english: a note for the log and Details, not a message
      _noteLogProblem('keeping a version in $nb', e);
      return;
    }
    await syncPull(nb);
    _noteVersionChoices(nb, r);
  }

  /// The record of the seq this device last wrote to [nb].
  void _rememberSeq(String nb, int seq) {
    _seqStoreFor(nb).write(seq);
    _repo.setSetting(DeviceIdentity.seqKey(nb), seq);
  }

  void _noteLogProblem(String where, Object e) {
    debugPrint('[openote/sync] $where: $e');
    _logError = SaveProblem.of(SaveProblemKind.notRecorded,
        details: '$where\n$e');
    if (!_disposed) notifyListeners();
  }

  /// A page save that could not be written to the notebook file at all.
  static SaveProblem _pageSaveFailed(Object e) =>
      SaveProblem.of(SaveProblemKind.pageNotSaved, details: '$e');

  /// In-flight background opens, so two callers don't replay the same log
  /// twice.
  final Map<String, Future<SyncRecorder?>> _recorderWarms = {};

  /// Open [nb]'s recorder with the replay in a background isolate, and install
  /// it when it lands. Safe to call eagerly and repeatedly.
  ///
  /// **The race, and why the loser is discarded.** A mutation can arrive while
  /// the background replay runs; `_recorderFor` then opens synchronously and
  /// *writes* (a seq, maybe ops). The warmed recorder's replayed state predates
  /// those writes, so installing it over the live one would re-issue sequence
  /// numbers the log already contains — two ops claiming one (device, seq) is
  /// the corruption the whole one-writer design exists to prevent. Hence: if a
  /// recorder exists by the time the warm lands, the warm is thrown away, and
  /// [SyncRecorder.openAsync] guarantees a discarded recorder has written
  /// nothing (its title seeding is deferred to the installer).
  Future<SyncRecorder?> warmRecorder(String nb) {
    if (_disposed || !syncLogEnabled || _importingNotebooks.contains(nb)) {
      return Future.value(null);
    }
    final existing = _recorders[nb];
    if (existing != null) return Future.value(existing);
    final inFlight = _recorderWarms[nb];
    if (inFlight != null) return inFlight;
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    if (ref == null) return Future.value(null);
    final f = _warmAndInstall(nb, ref);
    _recorderWarms[nb] = f;
    return f;
  }

  /// A notebook opened from its folder here for a second time (removed from
  /// this device, then added again): its new working file never had what this
  /// device wrote before, which a recorder otherwise takes as given.
  void _noteOwnLogUnread(String nb, SyncRecorder r) {
    if (_repo.getSetting('${Repository.ownLogUnreadKey}$nb') == true) {
      r.ownLogArrived();
    }
  }

  Future<SyncRecorder?> _warmAndInstall(String nb, NotebookRef ref) async {
    try {
      final r = await SyncRecorder.openAsync(
        notebookId: nb,
        notebookPath: ref.file,
        title: ref.title,
        logDir: ref.logDir,
        readSetting: _repo.getSetting,
        writeSetting: _repo.setSetting,
        seqOf: _seqStoreFor(nb).read,
        rememberSeq: _seqStoreFor(nb).write,
        // Unconditional, exactly as in `_recorderFor` — see the note there.
        materialiseBlobs: true,
      );
      final lostTheRace = _disposed ||
          _recorders.containsKey(nb) ||
          _importingNotebooks.contains(nb) ||
          !syncLogEnabled;
      final SyncRecorder? winner;
      if (lostTheRace) {
        winner = _recorders[nb]; // discard the unwritten warm
      } else {
        winner = r;
        _recorders[nb] = r;
        r.onTakenOver = () => _ownLogTakenOver(nb, r);
        _noteOwnLogUnread(nb, r);
        _noteVersionChoices(nb, r);
        if (!isServerNotebook(nb)) r.seedTitle(ref.title);
        _backfillTree(nb, r);
        _startBlobBackfill(nb, r);
        _logError = null; // the log is reachable again
        _noteLogAhead(nb, r);
      }
      // Either way: a notebook with no ops directory when `_startWatching` ran
      // left the watcher unstarted, and opening a recorder — this one or the
      // synchronous one that beat it — created that directory. Retry, or a
      // notebook shared in its first session would not auto-pull until the
      // next launch.
      if (winner != null && nb == notebookId && _watcher == null) {
        _startWatching();
      }
      return winner;
    } catch (e) {
      // Second of Step 1's three silent paths, and the one that swallows most
      // of them in practice: `flushSave` warms the recorder before it does
      // anything else, so this is where a log that cannot be opened is first
      // met on the save path.
      // stays-english: a note for the log and Details, not a message
      _noteLogProblem('background log open for $nb failed', e);
      return null;
    } finally {
      _recorderWarms.remove(nb);
    }
  }

  /// Whether this notebook's bytes need to exist anywhere but the container.
  ///
  /// True when it lives in a folder something else keeps in step, or when it has
  /// a mirror. Mirrors count because a plain mirror (`keepVersions == 0`) copies
  /// the `.onotebook` directory and **not** the container — so a mirror of a
  /// notebook with an empty `blobs/` would be a backup of a notebook with no
  /// images in it, which is worse than no backup because it looks like one.
  ///
  /// This is deliberately the same rule the sync dot draws, minus the device
  /// count — `SyncState.local` on screen means exactly "stored once on disk",
  /// so the user has a way to see which notebooks are paying for sync. It is
  /// recomputed rather than read from [syncStatus] because `syncStatus` asks how
  /// many devices have written here, which opens a recorder, which asks this.
  bool notebookIsShared(String nb) {
    if (mirrorsFor(nb).any((t) => !t.isDefault)) return true;
    // A server notebook is read by other devices from the start: its pictures
    // must be in `blobs/` for the bridge to send them.
    if (isServerNotebook(nb)) return true;
    // A git remote shares a notebook exactly as much as a cloud folder does,
    // and this did not know it. The consequence is the one the doc comment on
    // [materialiseBlobsIfShared] warns about: with this false the recorder
    // never copies blob BYTES into `blobs/`, so a git-only notebook pushed op
    // logs that referenced pictures the repository did not contain — and the
    // other device saw a notebook whose images were all missing. Text arrived;
    // everything else silently did not.
    if (gitRemoteFor(nb) != null) return true;
    final path = notebookLogDir(nb);
    if (path == null) return false;
    return cloudFolderContaining(path, also: _syncRoots) != null;
  }

  /// The git remote configured for [nb], for any notebook — not just the open
  /// one.
  ///
  /// [gitRemote] answers for the CURRENT notebook only, because `_gitRemote` is
  /// re-read by [reloadGit] on every open. Anything that asks about a notebook
  /// it does not have selected — the notebook list's sync dots, storage
  /// figures, blob materialisation for a background recorder — has to read the
  /// setting directly, or it gets the open notebook's answer for someone
  /// else's notebook.
  /// Put [nb] into the git-synced state without running git.
  ///
  /// For tests that need to render a git-synced notebook — which is the state
  /// that produced three null-assertion crashes — rather than to exercise git
  /// itself.
  @visibleForTesting
  void debugSetGitSetting(String nb, String remote) {
    _repo.setSetting(_gitKey(nb), {'enabled': true, 'remote': remote});
    if (nb == notebookId) reloadGit();
    _invalidateSyncStatus();
  }

  String? gitRemoteFor(String nb) {
    final raw = _repo.getSetting(_gitKey(nb));
    if (raw is! Map || raw['enabled'] != true) return null;
    final url = raw['remote'];
    return url is String && url.isNotEmpty ? url : null;
  }

  /// Make sure this notebook's blob bytes are on their way into `blobs/` now
  /// that it is shared.
  ///
  /// **Since Step 5 of the v0.17 plan the flag is unconditional**, so the
  /// flip below is a no-op on any recorder this build opened, and what remains
  /// is the *warm*: a notebook that has never had a recorder opened has never
  /// run a backfill either, and a mirror configured seconds later would copy
  /// out a `blobs/` that is still empty. The flip is kept rather than deleted
  /// because a recorder can still be constructed with the flag off — the
  /// import writer's config default, and the fixture shape the plan's matrix
  /// row B6 exists to test.
  ///
  /// Call after anything that can change [notebookIsShared] — moving a notebook
  /// into a sync folder, adding a mirror, remembering a sync root.
  ///
  /// The reverse transition is deliberately not handled: nothing here deletes
  /// bytes. Moving a notebook back out of a sync folder stops *new* blobs being
  /// written on the next open and leaves the existing ones, which is wave 1b's
  /// job (blob GC) and not something to do as a side effect of a move.
  void materialiseBlobsIfShared(String nb) {
    if (!syncLogEnabled || !notebookIsShared(nb)) return;
    final existing = _recorders[nb];
    if (existing == null) {
      // No recorder yet — a background open reads the new shared state and
      // backfills on install. Background, because this is called from sync
      // *UI actions* (add a mirror, choose a folder) and a synchronous open
      // of a big notebook's log would freeze the click that asked for it.
      unawaited(warmRecorder(nb));
      return;
    }
    if (existing.materialiseBlobs) return;
    existing.materialiseBlobs = true;
    _startBlobBackfill(nb, existing);
  }

  /// Record any node the container has and the log does not.
  ///
  /// **The log has to be able to rebuild the notebook, and it could not.**
  /// `Repository.createNotebook` seeds a first section and page straight into
  /// SQLite — no ops — so from the log's point of view every notebook has ever
  /// begun with a page that has no parent and a section that does not exist.
  /// The same is true of any notebook that predates the log entirely.
  ///
  /// Nothing noticed, because every existing way of reaching a second device
  /// byte-copies the container first, and the missing rows were always already
  /// there. Joining from a git URL is the first path where the log is the ONLY
  /// copy — and its first pull failed on the foreign key from the page to a
  /// section that had never been mentioned.
  ///
  /// Idempotent by construction: `SyncRecorder.node` diffs against replayed
  /// state, so a node the log already knows produces nothing. That makes this
  /// safe to run on every open, which is what heals notebooks made before this
  /// existed rather than only new ones.
  void _backfillTree(String nb, SyncRecorder r) {
    if (_disposed) return;
    try {
      final known = {for (final n in r.materialisedNodes()) n.id};
      // Parents first, so the ops replay into a tree rather than a pile.
      final missing = [
        for (final n in _repo.loadNodes(nb))
          if (!known.contains(n.id)) n
      ]..sort((a, b) => a.level.compareTo(b.level));
      if (missing.isEmpty) return;
      for (final n in missing) {
        r.node(n);
      }
      debugPrint('[openote/sync] recorded ${missing.length} node(s) the log '
          'had never been told about in $nb');
    } catch (e) {
      // Same rule as everywhere else in shadow mode: the container is
      // authoritative and a log we cannot write is a degraded check, never a
      // reason to fail what the user asked for.
      debugPrint('[openote/sync] tree backfill failed for $nb: $e');
    }
  }

  void _startBlobBackfill(String nb, SyncRecorder r) {
    if (_disposed || !r.materialiseBlobs) return;
    final f = r
        .backfillBlobs(
      // `containerBlob`, not `getBlob`: this is the copy OUT of the container,
      // and the ordinary read path now answers from `blobs/` first (v0.17
      // Step 6). Handed that, the backfill would read each file it is meant to
      // be creating and write it back over itself, and a blob the container
      // alone holds — the entire 378-of-488 hole this exists to close — would
      // never be seen.
      index: _repo.blobIndex(nb),
      read: (h) => _repo.containerBlob(nb, h),
    )
        .catchError((Object e) {
      // Third of Step 1's three silent paths, and the most expensive one.
      // `backfillBlobs` is what puts image BYTES into `blobs/`; a failure here
      // leaves a log that names pictures the folder does not contain, which on
      // another device is a notebook whose images are all missing, and after
      // the demotion is the only copy of those bytes. A spike stopped this at
      // 100 of 488 blobs and the migration still printed MIGRATION COMPLETE —
      // 193 image blocks across 40 pages destroyed, `integrity_check` ok.
      // Returning 0 to a `debugPrint` made that indistinguishable from
      // "nothing to copy".
      // stays-english: a note for the log and Details, not a message
      _noteLogProblem('blob backfill for $nb stopped', e);
      return 0;
    }).then((copied) async {
      // **The backfill's completion is asserted, not inferred** (v0.17 plan,
      // Step 5). Returning without throwing proves nothing: `backfillBlobs`
      // returns 0 when it was not allowed to look, skips any hash that already
      // has a file whatever that file contains, and a container row it cannot
      // read is a `continue`. The only honest answer comes from re-reading
      // `blobs/` and re-hashing it.
      if (_disposed) return copied;
      try {
        await proveBlobsPatiently(nb);
      } catch (e) {
        // This proof half had no handler of its own, and the chain is awaited
        // by nobody unless a mirror is waiting on it — so a throw here was an
        // UNHANDLED async error. Under `flutter test` that fails whichever
        // test happens to be running when it lands (the Windows CI runner is
        // slow enough to lose the race against teardown on most pushes; six
        // unrelated tests went red for it), and in the app it is a crash
        // report for background work nobody asked to keep.
        //
        // The common cause is the notebook legitimately LEAVING mid-proof —
        // purged, moved in Explorer, its workspace torn down — which makes
        // the proof moot, not failed: there is nothing left to prove ABOUT.
        // Only a notebook still present and readable gets the "Saved, but not
        // recorded" report the backfill half above already uses.
        bool gone;
        try {
          final refs = _repo.notebooks.where((n) => n.id == nb).toList();
          gone = _disposed ||
              e is NotebookFileMissing ||
              refs.isEmpty ||
              !File(refs.single.file).existsSync();
        } catch (_) {
          gone = true; // the check itself failing is the strongest "gone"
        }
        if (gone) {
          debugPrint('[openote/sync] blob proof for $nb stopped: $e');
        } else {
          // stays-english: a note for the log and Details, not a message
          _noteLogProblem('blob proof for $nb stopped', e);
        }
      }
      return copied;
    });
    // Kept so a mirror run can wait for it. Without that, configuring a backup
    // on a notebook whose blobs have never been materialised would copy out a
    // `blobs/` that is still filling — a backup with most of the images missing,
    // taken at the exact moment the user is watching to see that it worked.
    _blobBackfills[nb] = f;
    unawaited(f.whenComplete(() {
      if (identical(_blobBackfills[nb], f)) _blobBackfills.remove(nb);
    }));
  }

  final Map<String, Future<int>> _blobBackfills = {};

  /// Record what [SyncRecorder.proveBlobs] found, and tell the user if the
  /// notebook's second copy of its pictures is not complete.
  ///
  /// Per notebook, like [_logAhead] rather than like [_logError]: a clean proof
  /// of one notebook must not clear a hole reported in another, and the user
  /// can only act on the one they are looking at.
  /// How long to keep quiet, and for how many more tries, before telling
  /// somebody a picture is missing.
  ///
  /// **A hole found on the first pass is usually not a hole.** Every cheap
  /// cause is transient and fixes itself: a cloud client that has not
  /// downloaded the file yet, a files-on-demand placeholder that has not
  /// hydrated, a file locked for the second the client is writing it. The
  /// expensive cause — bytes that are genuinely gone — is the only one worth
  /// a sentence as alarming as the one below, and it is the only one that
  /// survives being asked again.
  ///
  /// Each retry is a full repair pass, not just a second look: it re-reads
  /// the container, re-scans for a file a cloud client renamed, and sees
  /// whatever has arrived in the folder since. So this is "run the repairs
  /// again before frightening anybody", spread over about twenty seconds.
  @visibleForTesting
  static List<Duration> blobProofPatience = const [
    Duration(seconds: 3),
    Duration(seconds: 15),
  ];

  final Map<String, Timer> _blobRetries = {};
  final Map<String, int> _blobAttempts = {};

  void _cancelBlobRetry(String nb) {
    _blobRetries.remove(nb)?.cancel();
    _blobAttempts.remove(nb);
  }

  void _noteBlobProof(String nb, BlobProof proof, {bool mayRetry = false}) {
    if (proof.repaired.isNotEmpty) {
      // Worth a line even though nothing is wrong any more: Openote's own
      // writes are temp+rename and cannot tear, so a wrong-bytes or missing
      // file means something ELSE touched the folder — a cloud client, a
      // bad disk, an antivirus quarantine, a restore from a broken backup,
      // a person tidying it by hand — and that tends to recur.
      // **Only the sources that actually contributed.** This used to read
      // "N of them from a copy a cloud client had renamed, the rest from the
      // notebook file" unconditionally, which claims a remainder that is
      // usually zero: a renaming cloud client salvages every one of them, so
      // the real line said "3 of them … the rest from the notebook file" with
      // no rest. A diagnostic whose whole purpose is to mean something cannot
      // afford a clause that is false most of the time it prints.
      final fromContainer = proof.repaired.length - proof.salvaged.length;
      final where = [
        if (proof.salvaged.isNotEmpty)
          // stays-english: a note for the log and Details, not a message
          '${proof.salvaged.length} from a copy a cloud client had renamed',
        // stays-english: a note for the log, not a message
        if (fromContainer > 0) '$fromContainer from the notebook file',
      ].join(', ');
      debugPrint('[openote/sync] ${proof.repaired.length} blob file(s) in $nb '
          'were missing or held bytes that were not what their name said, '
          'and were rewritten${where.isEmpty ? '' : ' — $where'}'
          // stays-english: a note for the log, not a message
          '${proof.tidied > 0 ? ', and ${proof.tidied} redundant '
              '${proof.tidied == 1 ? 'copy' : 'copies'} of them '
              '${proof.tidied == 1 ? 'was' : 'were'} removed' : ''}');
      // Rewritten means readable. Whatever was showing a placeholder for one
      // of these can have another go.
      _bytesMayHaveArrived();
    }
    if (proof.ok) {
      _cancelBlobRetry(nb);
      _blobHole.remove(nb);
    } else {
      // Not a word yet. Ask again, with every repair the first pass had —
      // most of what looks like a hole at open is a cloud client that has not
      // finished, and saying so is worse than saying nothing.
      final attempt = _blobAttempts[nb] ?? 0;
      if (mayRetry && attempt < blobProofPatience.length) {
        _blobAttempts[nb] = attempt + 1;
        _blobRetries.remove(nb)?.cancel();
        _blobRetries[nb] = Timer(blobProofPatience[attempt], () async {
          _blobRetries.remove(nb);
          if (_disposed || notebookId == null) return;
          final r = _recorders[nb];
          if (r == null) return;
          try {
            _noteBlobProof(
                nb, await r.proveBlobs(read: (h) => _repo.containerBlob(nb, h)),
                mayRetry: true);
          } catch (_) {
            // The notebook left mid-retry, the folder went away. Nothing to
            // report and nothing to fix — the next open asks again.
          }
        });
        return;
      }
      _cancelBlobRetry(nb);
      // **Not "still fine on this computer."** That reassurance used to be
      // unconditional, but by the time either set here is non-empty, the
      // container has ALREADY been asked for good bytes and could not
      // supply them either — `missing` is only reported once `backfillBlobs`
      // has tried the container and failed (see [SyncRecorder.proveBlobs]'s
      // own doc comment), and `damaged` means the container's own copy was
      // tried as a repair source and was no better. Either way this
      // computer's own copy of the picture is the one that's gone; a
      // reassurance that named the wrong copy was worse than none, because
      // it told someone with a genuinely lost picture not to worry about it.
      _blobHole[nb] = SaveProblem.of(
        SaveProblemKind.picturesMissing,
        count: proof.holes,
        details: '$nb\n$proof\n'
            'missing: ${_someHashes(proof.missing)}\n'
            'unrepairable: ${_someHashes(proof.damaged)}',
      );
    }
    if (!_disposed) notifyListeners();
  }

  /// A few hashes for the Advanced fold — enough to look one up, never the
  /// whole list, which on a broken import is hundreds of lines.
  static String _someHashes(Set<String> hashes) =>
      hashes.isEmpty ? 'none' : hashes.take(5).join(', ');

  /// Notebooks whose blob bytes are not fully materialised, with the sentence
  /// to say about each. Empty is the invariant Steps 6 and 7 are gated on.
  final Map<String, SaveProblem> _blobHole = {};

  /// Prove that every blob this notebook's log names has bytes on disk **whose
  /// content really is what the name claims**, repairing from the container
  /// where it can.
  ///
  /// The proof the app runs by itself, which says nothing about a hole until
  /// it has run the repairs again a couple of times — see [blobProofPatience].
  ///
  /// [proveBlobBytes] is the impatient twin, for a caller that asked a direct
  /// question and is owed a direct answer: a migration deciding whether it may
  /// proceed cannot wait twenty seconds, and nobody is reading a sentence on
  /// its behalf.
  Future<void> proveBlobsPatiently(String nb) async {
    final r = _recorders[nb];
    if (r == null) return;
    // Once per notebook, the proof also clears copies a cloud client left
    // under other names (`<hash> (1).pdf`), not only after it has had to
    // repair something: copies left by a repair before the tidy existed were
    // otherwise kept for ever (backlog §1.12). Remembered, so a healthy
    // notebook never lists its blobs folder again.
    final tidied = _blobCopiesTidied;
    final tidyAll = !tidied.contains(nb);
    _noteBlobProof(
        nb,
        await r.proveBlobs(
            read: (h) => _repo.containerBlob(nb, h), tidyAll: tidyAll),
        mayRetry: true);
    if (tidyAll) _repo.setSetting(_kBlobCopiesTidied, [...tidied, nb]);
  }

  static const _kBlobCopiesTidied = 'blobCopiesTidied';

  /// Notebooks whose blobs folder has had its one full look for renamed
  /// copies.
  Set<String> get _blobCopiesTidied {
    final raw = _repo.getSetting(_kBlobCopiesTidied);
    return raw is List ? {for (final e in raw) if (e is String) e} : {};
  }

  /// The gate for the rest of the v0.17 storage work, exposed so a migration —
  /// and the tests that stand in for one — can refuse rather than proceed.
  /// Forces a synchronous log replay if no recorder is open; see
  /// [_recorderFor], and never call it during a build.
  Future<BlobProof> proveBlobBytes(String nb) async {
    final r = _recorderFor(nb);
    if (r == null) {
      return const BlobProof(
          checked: 0, missing: {}, repaired: {}, damaged: {});
    }
    // `containerBlob`: the repair replaces a blob file whose bytes are wrong,
    // and the ordinary read path would hand it that same wrong file to check
    // against itself — reporting an unrepairable blob while the container held
    // a perfect copy (v0.17 Step 6).
    final proof = await r.proveBlobs(read: (h) => _repo.containerBlob(nb, h));
    _noteBlobProof(nb, proof);
    return proof;
  }

  /// Wait for any in-flight blob materialisation for [nb]. Cheap when there is
  /// none, which is the common case.
  ///
  /// Waits through a recorder warm first: since materialisation rides the
  /// background open, the backfill a caller is asking about may not have
  /// STARTED yet — it starts when the warm installs. Without this, a mirror
  /// run right after "move to sync folder" saw nothing in flight and copied
  /// out a `blobs/` that was still empty.
  Future<void> awaitBlobBackfill(String nb) async {
    final w = _recorderWarms[nb];
    if (w != null) await w;
    final f = _blobBackfills[nb];
    if (f != null) await f;
  }

  /// Pull another device's changes into this notebook (ADR-0006 step 3).
  ///
  /// This is the moment sync exists: the transport is whatever put the other
  /// device's `.oplog` next to ours — a synced folder, a USB stick, rsync — and
  /// because each device only ever appends to its OWN log, there is nothing to
  /// resolve. Merging is reading: sort the union, apply, write the result.
  ///
  /// Returns the number of ops folded in.
  /// True while a pull is in flight.
  ///
  /// Guards re-entrancy: the watcher can fire again mid-pull (a cloud client
  /// writing a second log while we read the first), and two overlapping pulls
  /// would both read the same pending ops, both write them, and both advance
  /// the watermark — applying remote edits twice.
  bool _pulling = false;

  /// Set when a pull is requested while one is already running.
  ///
  /// Returning early on re-entrancy would **drop** that request: the watcher's
  /// debounce has already fired, so nothing else is going to ask again, and the
  /// other device's edits would sit unapplied until some later unrelated change
  /// happened to fire the watcher — possibly never, if they stopped typing.
  /// Auto-pull would then be "auto-pull, usually", which is worse than manual
  /// because nothing tells you it didn't happen.
  bool _pullAgain = false;

  /// [nodes], reordered so every node follows its parent.
  ///
  /// A stable topological sort: roots (and any node whose parent is not in the
  /// set — an orphan, which delete-wins can produce) come first, then each
  /// generation below. Cycles cannot happen through the app, but a hand-edited
  /// or truncated log could produce one, so anything still unplaced after the
  /// tree is exhausted is appended rather than dropped. Losing a node here
  /// would be worse than a foreign-key error: the error rolls back and retries,
  /// a silent drop does not.
  /// Nodes the log has deleted that a live node hangs from, directly or
  /// through other deleted ones (#67).
  static List<MatNode> _deletedParentsOfLive(SyncRecorder r) {
    final nodes = r.state.nodes;
    final out = <String, MatNode>{};
    for (final n in nodes.values) {
      if (n.deletedAt != null) continue;
      var parent = n.parentId;
      var depth = 0;
      while (parent != null && depth++ < nodes.length) {
        final p = nodes[parent];
        if (p == null) break;
        if (p.deletedAt != null) {
          if (out.containsKey(p.id)) break;
          out[p.id] = p;
        }
        parent = p.parentId;
      }
    }
    return out.values.toList();
  }

  /// Whether the log has [id] live: it and every node above it present and
  /// not deleted.
  static bool _liveInLog(SyncRecorder r, String id) {
    final nodes = r.state.nodes;
    var cur = nodes[id];
    var depth = 0;
    while (cur != null && depth++ <= nodes.length) {
      if (cur.deletedAt != null) return false;
      final parent = cur.parentId;
      if (parent == null) return true;
      cur = nodes[parent];
    }
    return false;
  }

  /// Rows in this recycle bin that the log has live: restored on another
  /// device (S6). Only rows the log knows, and only where no node above them
  /// is deleted, so a page that went in with its section stays with it.
  void _applyRemoteRestores(String nb, SyncRecorder r) {
    final back = [
      for (final id in _repo.deletedNodeStamps(nb).keys)
        if (_liveInLog(r, id)) id
    ];
    if (back.isEmpty) return;
    _repo.runInTransaction(nb, () => _repo.restoreRows(nb, back));
    _binItems = null;
  }

  /// Purges from other devices that the log still says are purged, made
  /// here too (S6). Never the open page, and never a node with something
  /// under it that the log still holds: the container would take that with
  /// it (the delete cascades), and it stays in the bin until it is purged in
  /// its own right. Nothing is guessed: a node this container has and the log
  /// never named is left alone.
  void _applyRemotePurges(String nb, SyncRecorder r, List<Op> pending) {
    final ids = <String>{
      ..._purgeLater.remove(nb) ?? const <String>{},
      for (final o in pending)
        if (o.kind == OpKind.nodePurge && o.map['id'] is String)
          o.map['id'] as String,
    };
    if (ids.isEmpty) return;
    final open = notebookId == nb ? pageId : null;
    for (final id in ids) {
      if (r.state.nodes.containsKey(id) || !_repo.hasNode(nb, id)) continue;
      final under = _repo.subtreeIds(nb, id);
      if (under.any((x) => x != id && r.state.nodes.containsKey(x))) continue;
      if (open != null && under.contains(open)) {
        (_purgeLater[nb] ??= <String>{}).add(id);
        continue;
      }
      _repo.runInTransaction(nb, () => _repo.purgeNode(nb, id));
      _binItems = null;
    }
  }

  /// Purges from another device that waited because the page was open.
  /// Tried again at the next pull, whether or not it brings anything.
  final Map<String, Set<String>> _purgeLater = {};

  /// The waiting purges for [nb], once the page they would take is no
  /// longer open.
  void _purgeWhatWaited(String nb, SyncRecorder r) {
    if (_purgeLater[nb]?.isNotEmpty != true) return;
    _applyRemotePurges(nb, r, const []);
    if (_purgeLater[nb]?.isEmpty ?? true) {
      reloadNodes();
      notifyListeners();
    }
  }

  /// **Put back what a purge on another device had not seen** (S6, ADR-0009
  /// §4, owner 3 Dec: the late work goes to the recycle bin, marked).
  ///
  /// [SyncRecorder.hiddenByPurge] names the nodes and pages under a purged
  /// node that this device changed after the purging device last saw it.
  /// Each is recorded again from this container (which still has it: the
  /// purge has not reached it yet), with the nodes above it the log no longer
  /// has, every page among them with its content, and the top of each such
  /// chain is deleted. So it is in the recycle bin on every device, with the
  /// bin saying why, and the purging device can purge it again; that second
  /// purge has seen it, so it stands. Returns whether anything was recorded.
  bool _repairAfterPurge(String nb, SyncRecorder r, List<Op> pending) {
    final hidden = r.hiddenByPurge(pending, (id) => _repo.subtreeIds(nb, id));
    if (hidden.isEmpty) return false;
    final rows = <String, ({TreeNode node, int? deletedAt})>{};
    final order = <String>[];
    for (final id in hidden) {
      final path = <String>[];
      String? cur = id;
      while (cur != null && !rows.containsKey(cur) && !path.contains(cur)) {
        final row = _repo.nodeRow(nb, cur);
        if (row == null) break;
        rows[cur] = row;
        path.add(cur);
        final parent = row.node.parentId;
        if (parent == null || r.state.nodes.containsKey(parent)) break;
        cur = parent;
      }
      order.addAll(path.reversed);
    }
    if (order.isEmpty) return false;
    for (final id in order) {
      final row = rows[id]!;
      r.node(row.node, afterPurge: true);
      if (row.node.kind == NodeKind.page) {
        final data = _repo.readPageStored(nb, id);
        r.recordEdit(
            before: PageSnapshot.empty(id),
            after: PageSnapshot.of(id, data.blocks, data.props));
      }
    }
    for (final id in order) {
      final parent = rows[id]!.node.parentId;
      if (parent != null && rows.containsKey(parent)) continue;
      r.nodeDeleted(id, at: rows[id]!.deletedAt ?? nowMs());
    }
    debugPrint('[openote/sync] put ${order.length} node(s) back in the '
        'recycle bin: changed here after another device deleted them for good');
    return true;
  }

  static List<MatNode> _parentsFirst(List<MatNode> nodes) {
    final byId = {for (final n in nodes) n.id: n};
    final out = <MatNode>[];
    final placed = <String>{};

    void place(MatNode n, int depth) {
      if (!placed.add(n.id)) return;
      final parent = n.parentId;
      // `depth` bounds the recursion in the presence of a cycle; the length of
      // the list is the deepest a valid tree can be.
      if (parent != null && byId.containsKey(parent) && depth < nodes.length) {
        place(byId[parent]!, depth + 1);
      }
      out.add(n);
    }

    for (final n in nodes) {
      place(n, 0);
    }
    return out;
  }

  // ── Housekeeping nobody has to know about ────────────────────────────
  //
  // "Realistically no one will notice any of this nor will they think about
  // running it."
  //
  // Correct, and it is the whole problem with a maintenance button: the people
  // whose notebooks need it are exactly the people who will never press it.
  // A notebook imported before handwriting became binary carries ~80 MB it
  // does not need, and its owner has no way to know.
  //
  // **Only work that is reversible in effect happens on its own.** Converting
  // ink rewrites a representation and loses nothing — the strokes come back
  // identically, which `ink_storage_test` asserts point by point. DELETING
  // anything does not qualify: leftover files and duplicate notebooks stay a
  // human decision, because the cost of being wrong is somebody's notes and
  // the cost of asking is one click.

  /// Notebooks this session has already finished with — completed a pass, or
  /// found nothing to do — so switching back and forth does not re-run
  /// anything. A DEFERRAL does not land here: the notebooks most in need of
  /// tidying are the actively used ones, which are exactly the ones where the
  /// user is mid-sentence when the timer fires. Marking them done on that
  /// evidence would disable the feature precisely on its target population.
  final Set<String> _housekept = {};

  Timer? _housekeepingTimer;
  Timer? _housekeepingNoteClear;

  /// The run in flight, so [settleBackgroundWork] can drain it — otherwise its
  /// late I/O lands charged to whichever test runs next.
  Future<void>? _housekeepingRun;

  /// When [nb] was last tidied, so a notebook with nothing to do is not
  /// examined on every single open.
  static String _housekeepingKey(String nb) => 'tidiedAt:$nb';

  void _scheduleHousekeeping(String nb,
      {Duration delay = const Duration(seconds: 20)}) {
    if (_disposed || _housekept.contains(nb)) return;
    _housekeepingTimer?.cancel();
    // Well after the notebook has finished opening. The open path already
    // costs a replay and a fold; adding a scan to it would make the thing
    // meant to be invisible the slowest part of launching.
    _housekeepingTimer = Timer(delay, () {
      final f = _runHousekeeping(nb);
      _housekeepingRun = f;
      unawaited(f.whenComplete(() {
        if (identical(_housekeepingRun, f)) _housekeepingRun = null;
      }));
    });
  }

  /// Try again in a few minutes: the fire moment was busy, not wrong.
  void _deferHousekeeping(String nb) {
    if (_disposed || notebookId != nb) return;
    _scheduleHousekeeping(nb, delay: const Duration(minutes: 3));
  }

  @visibleForTesting
  Future<void> runHousekeepingForTest(String nb) => _runHousekeeping(nb);

  Future<void> _runHousekeeping(String nb) async {
    if (_disposed || notebookId != nb || _housekept.contains(nb)) return;
    // Not while there are unsaved edits, not while a sync is mid-flight, not
    // while an import owns the log: the conversion rewrites pages, and a pull
    // rewrites pages from the log. Those two racing is exactly the bug that
    // made a manual conversion silently revert. Busy is a DEFERRAL — come
    // back when the typing stops — never a verdict on the notebook.
    if (_dirty || _pulling || _importingNotebooks.contains(nb)) {
      _deferHousekeeping(nb);
      return;
    }

    try {
      final last = (_repo.getSetting(_housekeepingKey(nb)) as num?)?.toInt();
      final now = nowMs();
      // A notebook with nothing to do is re-examined weekly, not hourly. The
      // check itself is one indexed LIKE query, but it is not free on a big
      // container and there is no reason to pay it every launch.
      if (last != null && now - last < const Duration(days: 7).inMilliseconds) {
        _housekept.add(nb);
        return;
      }

      // **Two jobs, one visit.** Handwriting that is still JSON, and tables
      // that are still blocks of their own. They share the schedule because
      // they share every constraint — rewrite whole pages, must fold first,
      // must yield the moment the user does anything — and because a second
      // timer would mean two background passes fighting for the same write
      // lock on the same notebook.
      final pages = inlineInkPageCount(nb);
      final tablePages = tableBlockPageCount(nb);
      if (pages == 0 && tablePages == 0) {
        _repo.setSetting(_housekeepingKey(nb), now);
        _housekept.add(nb);
        return;
      }

      // Not on a notebook this build may only READ. The pass would refuse
      // anyway — but it would refuse as a DEFERRAL, so the note would flash
      // up and the whole visit would be rescheduled every three minutes for
      // as long as the app stayed open on it.
      if (tablePages > 0 && !notebookIsReadOnly(nb)) {
        // Announced, like the ink job: a notebook quietly rewriting itself is
        // alarming if you happen to notice.
        housekeepingNote = strings.storageUpdatingTables;
        notifyListeners();
        final t = await convertTablesToInline(nb, unattended: true);
        if (_disposed) return;
        housekeepingNote = null;
        notifyListeners();
        if (t.deferred) {
          // It stepped aside. What it converted is durable; the clock is NOT
          // stamped and the session slot is NOT consumed, so the rest happens
          // once things go quiet.
          _deferHousekeeping(nb);
          return;
        }
      }

      if (pages == 0) {
        _repo.setSetting(_housekeepingKey(nb), nowMs());
        _housekept.add(nb);
        return;
      }

      // Announced, not silent. "Without requiring direct input" is not the
      // same as "without telling them": a notebook quietly rewriting itself is
      // alarming if you notice, and this is a change the user might reasonably
      // want to know happened.
      housekeepingNote = strings.storageShrinkingHandwriting;
      notifyListeners();

      final r = await convertInkToBinary(nb, unattended: true);
      if (_disposed) return;
      if (r.deferred) {
        // It stepped aside — the user typed, or another device's changes were
        // still folding. What it converted is durable; the clock is NOT
        // stamped and the session slot is NOT consumed, so the rest happens
        // once things go quiet.
        housekeepingNote = null;
        notifyListeners();
        _deferHousekeeping(nb);
        return;
      }
      _housekept.add(nb);
      _repo.setSetting(_housekeepingKey(nb), nowMs());
      // Only announced on the notebook it happened to: the note is app-global,
      // and a user who switched notebooks mid-run should not read another
      // notebook's result under this one's pages.
      housekeepingNote = r.converted > 0 && notebookId == nb
          ? strings.storageHandwritingShrunk
          : null;
      notifyListeners();
      // The note is information, not a task. It clears itself.
      if (housekeepingNote != null) {
        _housekeepingNoteClear?.cancel();
        _housekeepingNoteClear = Timer(const Duration(seconds: 12), () {
          if (_disposed) return;
          housekeepingNote = null;
          notifyListeners();
        });
      }
    } catch (e) {
      // Housekeeping must never be able to break using the app. An error is a
      // verdict (unlike busy): consume the slot rather than retry-looping all
      // session against the same failure.
      _housekept.add(nb);
      debugPrint('[openote/tidy] $nb: $e');
      housekeepingNote = null;
      if (!_disposed) notifyListeners();
    }
  }

  /// What background housekeeping is doing, for the status bar. Null when
  /// nothing is happening, which is almost always.
  String? housekeepingNote;

  /// Pull once the background replay has finished, without blocking the open.
  ///
  /// Separate from [syncPull] because that one warms the recorder itself and
  /// awaiting it here would reintroduce the startup stall. Failures are logged
  /// rather than thrown: this runs detached from any user action, and a
  /// notebook that cannot fold must still open.
  void _foldWhenWarm(String nb) {
    _opening[nb] = (_opening[nb] ?? 0) + 1;
    final Future<void> run = warmRecorder(nb).then<int>((r) async {
      // The user may have moved on to another notebook while this replayed.
      if (r == null || _disposed || notebookId != nb) return 0;
      final n = await _syncPullComplete(nb);
      // Folded all the way, with nothing failing: the notebook may be edited and
      // sent (a Drive-folder one waits for exactly this; see [_needsFirstFold]).
      _markFolded(nb);
      return n;
    }).catchError((Object e) {
      debugPrint('[openote/sync] open-time fold failed: $e');
      return 0;
    }).whenComplete(() => _doneOpening(nb));
    // Kept so [settleBackgroundWork] waits for it: it ends by marking the
    // notebook folded, which decides whether it may send, so a fold still
    // running is not "quiet".
    _foldRuns.add(run);
    unawaited(run.whenComplete(() => _foldRuns.remove(run)));
  }

  /// The open-time folds in flight; see [_foldWhenWarm].
  final Set<Future<void>> _foldRuns = {};

  /// Completed when [nb] has no opening in flight. See [_whenOpened].
  final Map<String, Completer<void>> _openingDone = {};

  /// Wait for [nb]'s opening to finish; at once when none is running.
  Future<void> _whenOpened(String nb) {
    if (!_opening.containsKey(nb)) return Future.value();
    return (_openingDone[nb] ??= Completer<void>()).future;
  }

  /// Whether the open page is waiting for its notebook to be read in.
  bool pageLoading = false;

  /// Notebooks being brought up to date on opening: the replay of their history
  /// and the folding in of what other devices wrote. How many openings are in
  /// flight for each.
  final Map<String, int> _opening = {};

  /// Whether the notebook on screen is still being read in. Until it is done
  /// the outline can be empty or short, and an empty outline must not look like
  /// an empty notebook: the screens say "Opening" instead of "no sections" and
  /// show a progress mark, so nobody mistakes a notebook that is on its way for
  /// a broken one.
  bool get openingNotebook {
    final nb = notebookId;
    return nb != null && _opening.containsKey(nb);
  }

  /// Say a notebook is being read in, for the work that is not
  /// [_foldWhenWarm] (joining one from a folder). Pair with [_doneOpening].
  /// A test says the open notebook is (or is no longer) being read in.
  /// Counted like a real opening, so an opening the app itself still has in
  /// flight neither ends the test's early nor is ended by it.
  @visibleForTesting
  void debugSetOpening(bool on) {
    final nb = notebookId!;
    if (on) {
      _startOpening(nb);
    } else {
      _doneOpening(nb);
    }
  }

  void _startOpening(String nb) {
    _opening[nb] = (_opening[nb] ?? 0) + 1;
    notifyListeners();
  }

  void _doneOpening(String nb) {
    final left = (_opening[nb] ?? 1) - 1;
    if (left <= 0) {
      _opening.remove(nb);
      _openingDone.remove(nb)?.complete();
    } else {
      _opening[nb] = left;
    }
    if (!_disposed) notifyListeners();
  }

  Future<int> syncPull(String nb) async {
    if (_pulling) {
      // Don't queue a second concurrent pull — two overlapping pulls would both
      // read the same pending ops and both advance the watermark, applying
      // remote edits twice. Record that another round is owed instead.
      _pullAgain = true;
      return 0;
    }
    _pulling = true;
    // Whatever this brings in, the navigator's kept tree for [nb] is stale.
    forgetTrees(nb);
    try {
      // A notebook that lives in a Drive folder: bring the other devices' logs
      // down first, so the replay below has them.
      await _pullFolder(nb);
      var total = 0;
      // Loop rather than recurse: a device syncing a burst of logs can keep
      // setting the flag, and each round must see the ops that landed during
      // the previous one.
      do {
        _pullAgain = false;
        // Warmed, not opened inline: a pull fires from the folder watcher on
        // the UI thread's event loop, and the first pull for a big notebook
        // would otherwise pay the whole replay right there. This path is
        // already async, so it can simply wait for the background open.
        final r = await warmRecorder(nb);
        if (r == null) break;
        // A blob file that landed AFTER its op folded is never named by any
        // later op, so this sweep — running on every pull, including the one
        // the folder watcher fires when the file itself arrives — is what
        // verifies it close to arrival instead of leaving it to its first
        // read. Free when nothing is held, which is the healthy steady state.
        final verified = _repo.verifyHeldBlobs(nb);
        if (verified > 0) {
          debugPrint('[openote/sync] $verified late blob file(s) verified '
              'against their name and released to the read path');
          // "Released to the read path" is exactly the event a picture
          // holding a placeholder is waiting for.
          _bytesMayHaveArrived();
        }
        // Awaited: the parse is paced now (see `OpLogStore.readDeviceFrom`),
        // so the ~1 s a first read of a 64.6 MB log costs is spent in ~8 ms
        // slices the window can paint and type between instead of one block.
        final pending = await r.pendingForeignOps(_repo.getSetting);
        // Pages can be behind with nothing new to read: the replay at open
        // folded ops the container never received (a pull that failed, or
        // one cut short by the app closing).
        if (pending.isEmpty && r.containerBehind.isEmpty && !r.treeBehind) {
          const unread = Repository.ownLogUnreadKey;
          if (_repo.getSetting('$unread$nb') != null) {
            _repo.setSetting('$unread$nb', null);
          }
          _purgeWhatWaited(nb, r);
          _syncLook(nb, r);
          _askName(nb, r);
          continue;
        }
        total += await _syncPullLocked(nb, r, pending);
        _syncLook(nb, r);
        _askName(nb, r);
        // A pull is the moment the folder gains files. Said unconditionally
        // rather than only for `blob.put` ops: the bytes are not carried BY
        // the op, so a picture whose op folded on an earlier cycle may be
        // exactly the one whose file has only now landed beside it.
        _bytesMayHaveArrived();
      } while (_pullAgain);
      return total;
    } finally {
      _pulling = false;
    }
  }

  /// Check the bytes of every blob these ops name, and put any file whose
  /// contents are not what its name says out of the read path's reach.
  ///
  /// **This used to copy those bytes into the container** — the two halves of a
  /// blob travel separately (an op carries hash, mime and size; the bytes go
  /// beside the log as `blobs/<sha256>`) and nothing re-joined them, so a page
  /// arrived referencing bytes the container did not hold and `blob_refs`'
  /// foreign key failed the whole pull. From v0.17 Step 6 there is nothing to
  /// copy: the shared folder's `blobs/` **is** this device's blob store, the
  /// read path answers from it directly, and the foreign key is gone.
  ///
  /// What is left is the check that copy was quietly performing. `putBlob`
  /// re-derived the hash from the bytes, so a truncated download stored itself
  /// under a different name and the page went on showing nothing. Reading
  /// straight from the file would instead *serve* those bytes — a corrupted
  /// picture rendered as if it were real.
  ///
  /// **Nothing here deletes — or renames — a file, and that is the decision
  /// everything else hangs off.** `blobs/` sits inside the replicated folder,
  /// so the cloud client mirrors whatever happens to it: this used to call
  /// `discardBlob` on a mismatch, and the deletion of one device's
  /// half-copied download replicated out and removed every other device's
  /// GOOD copy under that name — after Step 7 empties the container, that is
  /// permanent, all-device loss of the picture. (A rename is no better: it
  /// replicates too, and takes the canonical name away from everyone.) Local
  /// evidence gets local consequences only: the hash goes on the
  /// repository's held register, `getBlob` treats the file as absent and
  /// falls back to the container, and the file is put right by `proveBlobs`'
  /// repair — the one caller that holds verified replacement bytes — or by
  /// the cloud client finishing or re-delivering the copy, at which point the
  /// register releases it.
  ///
  /// A file that is present but cannot be READ (a lock, a dehydrated
  /// placeholder) is skipped outright: `blobBytesMatch` answers false for it,
  /// so treating "failed the check" as "bad" condemned perfectly good files.
  /// "Could not check" is not evidence of anything.
  ///
  /// A blob whose file has simply not arrived is **not** an error and must not
  /// fail the pull: a cloud client syncs the log and the blobs independently,
  /// so a reference routinely lands first. It IS put on the held register —
  /// once this op folds, nothing ever names the hash again, so a file landing
  /// later would be served all session without a single check. The register
  /// is swept by every later pull (the folder watcher fires one when the file
  /// lands) and consulted by `getBlob` before first serve.
  ///
  /// Returns how many files were found holding the wrong bytes.
  int _rejectBadForeignBlobs(String nb, SyncRecorder r, List<Op> pending) {
    var wrongBytes = 0;
    for (final op in pending) {
      if (op.kind != OpKind.blobPut) continue;
      // `Op.data` is Object? — a hand-edited or future log can put anything
      // here, and a malformed op must be skipped rather than crash the pull.
      final d = op.data;
      if (d is! Map) continue;
      final hash = d['hash'];
      if (hash is! String || hash.isEmpty) continue;
      if (!r.store.hasBlob(hash)) {
        _repo.holdBlobUntilVerified(nb, hash);
        continue; // not arrived yet — not an error
      }
      // `readBlob`, not `blobBytesMatch`: the latter folds "unreadable" into
      // its false, and this is the one caller that must tell them apart.
      final bytes = r.store.readBlob(hash);
      if (bytes == null) continue; // unreadable — could not check, not bad
      if (sha256Hex(bytes) == hash.replaceFirst('sha256:', '')) continue;
      _repo.holdBlobUntilVerified(nb, hash);
      wrongBytes++;
      debugPrint('[openote/sync] blob $hash does not match its bytes — '
          'held out of the read path; probably still copying, and the good '
          'copy stays safe on the device that wrote it');
    }
    return wrongBytes;
  }

  /// Pages written per transaction while a pull is applying.
  ///
  /// Measured at ~1.4 ms per `writePage` on a real fold, so eight is ~11 ms —
  /// inside a frame, with room for the frame itself.
  static const int _pullPageChunk = 8;

  /// Nodes written per transaction. `upsertNode` measured ~0.3 ms, so forty is
  /// the same ~12 ms budget.
  static const int _pullNodeChunk = 40;

  /// Run [work] over [items] in slices of [size], letting the app breathe
  /// between them.
  ///
  /// **A REAL delay, not `Duration.zero`.** Same reason as
  /// `SyncRecorder.backfillBlobs`: on Windows the UI isolate lives on the
  /// Win32 message loop, where posted messages outrank hardware input, so a
  /// zero-duration timer is work due immediately and the queue never goes idle
  /// — the window would still not answer the mouse. One millisecond lets it
  /// actually wait, which is when Win32 delivers input.
  static Future<void> _inChunks<T>(
      List<T> items, int size, void Function(List<T> slice) work) async {
    for (var i = 0; i < items.length; i += size) {
      work(items.sublist(i, math.min(i + size, items.length)));
      if (i + size < items.length) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
    }
  }

  /// Non-null while a pull is writing materialised pages into the container.
  ///
  /// The pull now yields, so a save CAN land in the middle of one — and a save
  /// writes the page as this device currently has it, which for a page the
  /// pull is about to rewrite means the container keeps the stale copy while
  /// the log keeps the remote's ops. The watermark advances anyway, so that
  /// page would stay wrong on this device until something rebuilt it. Saves
  /// wait for the gate instead of being dropped, so nothing is lost and
  /// `shutdown`'s flush still lands.
  Completer<void>? _applyingPull;

  /// Whether a pull is writing pages into the container right now. Lets a
  /// test land a save exactly inside that window (review finding C) instead
  /// of guessing it with a sleep.
  @visibleForTesting
  bool get debugPullIsWriting => _applyingPull != null;

  Future<int> _syncPullLocked(
      String nb, SyncRecorder r, List<Op> pending) async {
    // Flush first: a local edit still sitting in the debounce would otherwise
    // be overwritten by the materialised page we're about to write.
    await flushSave();

    // Async only for the materialiser's slow path (an op older than what a
    // key's tail holds), whose log read runs off the UI thread.
    final changed = await r.applyForeignAsync(pending);

    // **This device's work that a purge elsewhere had not seen** goes back,
    // into the recycle bin and marked, before the purge reaches this
    // container (S6, ADR-0009 §4). Recorded as ordinary ops, so every device
    // and every older build ends with it in the bin.
    final repaired = _repairAfterPurge(nb, r, pending);

    // **This device's edits another device's op hid** (S9, ADR-0009 §3): two
    // people in one box before either saw the other. The author merges its
    // edit back in with ordinary ops, before any page is written, so the
    // open page never shows its own text vanish. The pages it writes to are
    // behind, so the page phase writes the merged result.
    await r.repairHidden();

    // **Settle the bytes before the pages that reference them.**
    //
    // A blob op carries only hash/mime/size; the bytes travel as a
    // content-addressed file in the shared folder. Nothing was reading them
    // back, so an image made on another device arrived as a reference to
    // nothing — and not merely as a broken picture: `blob_refs.hash` was a
    // foreign key onto `blobs`, so `writePage` threw a constraint violation and
    // took the WHOLE pull down with it. One shared notebook with one image in
    // it stopped that device syncing at all.
    //
    // Both halves of that are now different. The bytes need no copying — from
    // v0.17 Step 6 the shared folder's `blobs/` IS this device's blob store —
    // and the foreign key is gone. What still has to happen before any page is
    // written is rejecting a file whose bytes are not what its name claims,
    // because the read path will otherwise hand those bytes to the screen.
    final badBlobs = _rejectBadForeignBlobs(nb, r, pending);

    // **Written in chunks, with the event loop let go between them.**
    //
    // "the app to fully lock up for 10-20s as it works". This was one
    // `runInTransaction` over every changed page, on the UI thread. Measured
    // on a 2,000-page fold from a 20 MB log: 2,842 ms in `writePage`, 588 ms
    // in `upsertNode`, and an event loop blocked solid for 3.2 s — and the
    // user's real log is three times that size, which is the reported 10-20 s
    // almost exactly. Nothing here got FASTER; it now happens in slices the
    // window can paint and type between.
    //
    // The order the single transaction enforced is kept by running the phases
    // in sequence instead, and each phase is still atomic:
    //
    //   1. nodes, parents before children;
    //   2. pages;
    //   3. deletions.
    //
    // Splitting them is safe because the watermark still advances only at the
    // very end, and every write here is idempotent (upsert, mirror replace,
    // soft-delete) — so a crash between phases re-applies the whole pull next
    // time rather than skipping it. That was already true of the blob copy
    // above, which has always run outside the transaction.
    _applyingPull = Completer<void>();
    // **THE PHASES DO NOT AGREE ABOUT WHICH NODES EXIST, AND THREE FOREIGN
    // KEYS POINT AT `nodes(id)`** — `nodes.parent_id`, `page_mirror.page_id`
    // and `blob_refs.page_id`. The node phase writes only LIVE nodes, while
    // both it and the page phase can carry rows naming a node it left out.
    // That is `SqliteException(787)`, a rolled-back slice, and an exception
    // that escapes the pull BEFORE the watermark moves — so the batch stays
    // pending and the NEXT pull replays it and throws in the same place.
    // Sync does not fail once, it fails for ever on that device, with nothing
    // on screen to say so. [rooted] is the running answer to "will this id
    // have a `nodes` row by the time the page phase runs", filled by the node
    // phase and consulted by the page phase.
    final rooted = <String>{};
    // Every page whose container copy is behind the log, not only those this
    // batch touched: the replay at open may have folded ops for pages the
    // container never received, and a save that merged with another device's
    // work leaves its page behind until now.
    final toWrite = {...changed.pages, ...r.containerBehind};
    var orphanNodes = 0;
    var orphanPages = 0;
    var unknownKinds = 0;
    try {
      // **Nodes before pages.** `page_mirror.page_id` is a foreign key onto
      // `nodes(id)` and every container runs with `PRAGMA foreign_keys=ON`, so
      // writing a page whose node row does not exist yet fails with SQLITE
      // constraint 787 — and `runInTransaction` rolls back, discarding the
      // whole phase rather than one row.
      //
      // It has never mattered because every existing way of getting a
      // notebook onto a second device copies the container first, so the node
      // rows are always already there and the tree ops are updates. A notebook
      // joined from a git URL has no container to copy — the log IS the
      // notebook — so its very first pull creates every node and every page at
      // once, and the order stops being an implementation detail.
      // `treeBehind`: this device's own log was written in from the server
      // (a notebook moved there from a cloud folder) and its tree has not
      // reached the container yet.
      final treeChanged = changed.treeChanged || repaired || r.treeBehind;
      if (treeChanged) {
        // PARENTS BEFORE CHILDREN. `nodes.parent_id` is a self-referencing
        // foreign key, so a page written before its section fails the same way
        // a page written before its node does — and rolls back the same whole
        // transaction. The materialised nodes come out in map order, which is
        // whatever order the ops happened to be replayed in.
        //
        // Same reason as the block above: on a container that already has the
        // tree these are all updates and order is irrelevant. On the empty
        // container a git join creates, every row is an insert.
        //
        // Chunked as one unit per slice rather than per node: a child whose
        // parent is in the SAME slice is fine (same transaction), and a child
        // whose parent was in an earlier slice is fine too (already
        // committed), because `_parentsFirst` never puts a child before its
        // parent in the list.
        //
        // **A LIVE NODE WHOSE PARENT IS NOT BEING WRITTEN CANNOT BE WRITTEN
        // EITHER.** `nodeDelete` marks exactly the node it names — the
        // materialiser does not cascade — so deleting a SECTION leaves that
        // section's pages live in the log's state, pointing at a parent
        // `liveNodes()` no longer returns. On a container that already holds
        // the section that is harmless: the row is there, merely soft-deleted,
        // and a foreign key does not care. A section created and deleted
        // inside ONE fold has no row at all, and `upsertNode` then fails
        // `nodes.parent_id` with SQLITE constraint 787 — observed on a batch
        // of upsert(section), upsert(page under it), delete(section).
        //
        // Dropping the child is what the delete already meant: the deleting
        // device soft-deletes the whole subtree (`softDeleteNode` walks the
        // descendants), so a page whose section is gone must not appear here
        // either. Nothing is stranded by it — this phase re-projects the
        // WHOLE live tree on every pull, not a delta, so a node dropped
        // because its parent had not arrived yet is written by the next pull
        // that touches the tree.
        final tree = <MatNode>[];
        // **A deleted node that a live one hangs from is written too, as
        // deleted** (#67). A page another device added under a section this
        // log has deleted used to be dropped as an orphan wherever the
        // section had no row (a device that joined later, or one where the
        // bin had emptied): the page was in the log and on no screen. Written
        // into the bin in the same statement, so it is never shown live; the
        // deletion phase then puts the page in the bin with the section.
        for (final n in _parentsFirst([
          ...r.materialisedNodes(),
          ..._deletedParentsOfLive(r),
        ])) {
          // **A KIND THIS BUILD DOES NOT KNOW IS LEFT ALONE, NOT MADE A PAGE.**
          // This loop used to end in `orElse: () => NodeKind.page`, which is
          // what turned the writer's `sectionGroup` into six pages per
          // notebook — and would flatten any future kind the same way, into a
          // row with a `page_mirror` foreign key and a `level`. Skipped here
          // rather than at the write below so `rooted` never claims a row that
          // was not written: the page phase reads `rooted` to decide whether a
          // mirror has a node to hang off, and a lie there is SQLITE
          // constraint 787, a rolled-back slice, and a device wedged for good.
          // The node is not lost — nothing deletes it, and the pull re-projects
          // the whole live tree every time, so a build that understands the
          // kind writes it (v0.17 plan, Step 3).
          if (nodeKindFromWire(n.kind) == null) {
            unknownKinds++;
            continue;
          }
          final parent = n.parentId;
          if (parent == null ||
              rooted.contains(parent) ||
              _repo.hasNode(nb, parent)) {
            rooted.add(n.id);
            tree.add(n);
          } else {
            orphanNodes++;
          }
        }
        await _inChunks(tree, _pullNodeChunk, (slice) {
          _repo.runInTransaction(nb, () {
            for (final n in slice) {
              final node = TreeNode(
                id: n.id,
                // Non-null by construction: the filter above dropped every
                // node whose kind this build cannot name.
                kind: nodeKindFromWire(n.kind)!,
                parentId: n.parentId,
                title: n.title,
                position: n.position,
                color: n.color,
                icon: n.icon,
                divider: n.divider,
                level: n.level,
                createdAt: n.createdAt == 0 ? null : n.createdAt,
              );
              final gone = n.deletedAt;
              if (gone != null) {
                _repo.upsertDeletedNode(nb, node, gone);
              } else {
                _repo.upsertNode(nb, node);
              }
            }
          });
        });
      }
      // One page at a time, record-then-write-then-receive in one turn
      // (`lib/sync/pull_pipeline.dart`), so a save cannot land between them.
      final through = PageWriteThrough(
        recorder: r,
        openPage: () => notebookId == nb ? pageId : null,
        recordOpenEdits: () => _recordOpenPageNow(nb, r),
        write: (pageId) {
          // **NO NODE ROW, NO MIRROR ROW.** `changed.pages` is every page an
          // op touched, which includes one CREATED AND DELETED inside this
          // same fold — and the phase above writes only live nodes, so that
          // page has no row and never will. `page_mirror.page_id` is a
          // foreign key onto `nodes(id)`, so the insert fails 787 and takes
          // the whole slice — every other page in it — down with it, then
          // wedges the device for good as described above. Observed on a
          // batch of upsert(page), blockSet, delete(page).
          //
          // Skipped rather than fixed by writing the deleted node too. The
          // end state is identical — the very next phase deletes it, and
          // `page_mirror` goes with it by cascade — but writing it would put
          // a node the log says is GONE into the tree, and the phases now
          // yield the event loop between slices, so that is a window the
          // user can see and anything failing after it makes the
          // resurrection permanent. Delete-LOSES is exactly what
          // `materialisedDeletedIds` exists to prevent, and a fix must not
          // reintroduce it to dodge a constraint. A page that is NOT deleted
          // is unaffected: its node is live, so it is in [rooted].
          //
          // Same shape and the same answer as `blob_refs` one level down in
          // `NotebookWriter.writePage`, which likewise records only what the
          // container actually holds.
          if (!rooted.contains(pageId) && !_repo.hasNode(nb, pageId)) {
            return false;
          }
          final mirror = r.materialisedPage(pageId);
          final blocks = [
            for (final b in (mirror['blocks'] as List? ?? const []))
              Block.fromJson((b as Map).cast<String, dynamic>())
          ];
          final props = PageProps.fromJson(
              (mirror['page'] as Map?)?.cast<String, dynamic>());
          _repo.writePage(nb, pageId, blocks, props);
          engine.pageRewritten(pageId);
          return true;
        },
        // In place, not `docRevision++`: the person may be typing (D5).
        receiveOpen: (pageId) => _applyRemote(pageId, _repo.readPage(nb, pageId)),
      );
      await _inChunks(toWrite.toList(), _pullPageChunk, (slice) {
        _repo.runInTransaction(nb, () => through.slice(slice));
      });
      // **Pages a save left behind while the pull ran.** Saves no longer wait
      // for the pull, so one can write its copy of a page the pull has already
      // written, without the other device's blocks; the recorder then marks
      // the page behind. Written again before the watermark moves: behind is
      // worked out from the watermark at the next open, so after a restart
      // nothing would remember it.
      for (var pass = 0; pass < 3 && r.containerBehind.isNotEmpty; pass++) {
        await _inChunks(r.containerBehind.toList(), _pullPageChunk, (slice) {
          _repo.runInTransaction(nb, () => through.slice(slice));
        });
      }
      orphanPages = through.orphans;
      if (treeChanged) {
        // **Restores and purges from other devices** (S6). Before, only
        // deletions reached this container: a page restored over there stayed
        // in this bin, and one purged over there stayed in it until the
        // thirty days ran out.
        _applyRemotePurges(nb, r, pending);
        _applyRemoteRestores(nb, r);
        // Deletions LAST, and this is the half that has to stay after the
        // pages: a node the log says is gone must leave the container, or a
        // remote delete would be silently ignored and "delete wins" would
        // become "delete loses". Running it before the page writes would let a
        // page write resurrect what the delete just removed. Soft-delete, so
        // it lands in the recycle bin exactly as a local delete would.
        // **Stamped with the log's instant, not this device's clock.** Writing
        // `nowMs()` here made two devices disagree about when a page had been
        // deleted — so its thirty-day retention expired at a different moment
        // on each — and left the container disagreeing with the very log it
        // was folded from.
        await _inChunks(r.materialisedDeletions(), _pullNodeChunk, (slice) {
          _repo.runInTransaction(nb, () {
            for (final (id, at) in slice) {
              _repo.softDeleteNode(nb, id, at: at);
            }
          });
        });
        r.treeBehind = false;
      }
    } finally {
      final gate = _applyingPull;
      _applyingPull = null;
      gate?.complete();
    }

    if (badBlobs > 0) {
      debugPrint('[openote/sync] held $badBlobs blob file(s) whose bytes '
          'were not what their name said out of the read path');
    }
    if (orphanNodes > 0 || orphanPages > 0) {
      // Said out loud because it is the only trace either skip leaves: what
      // used to happen here was a 787 that stopped this device syncing
      // permanently, so a line in the log is the difference between "we
      // deliberately left these out" and a silent hole.
      debugPrint('[openote/sync] skipped $orphanNodes node(s) and '
          '$orphanPages page(s) with no parent row in the container — '
          'deleted in this same batch, or their parent has not arrived yet');
    }
    if (unknownKinds > 0) {
      debugPrint('[openote/sync] left $unknownKinds node(s) alone — their kind '
          'was written by a newer version of Openote, and guessing "page" is '
          'how six section groups per notebook became pages');
    }

    // Watermark per device and resume mark per file (a conflict copy's too),
    // only after the writes landed: a crash mid-pull must re-apply rather
    // than skip.
    r.commitPulled(_repo.setSetting);

    // Re-read the tree. The open page was handed over in its own turn of the
    // page phase, with the user's edits recorded first (finding C): reloading
    // it here, after the writes, replaced whatever was typed meanwhile.
    reloadNodes();
    _noteVersionChoices(nb, r);
    lastSyncPull = pending.length;
    _invalidateSyncStatus();
    notifyListeners();
    return pending.length;
  }

  /// Ops folded in by the last [syncPull], for the status surface.
  int lastSyncPull = 0;

  // ── Cloud sync: a synced folder is the transport ─────────────────────

  /// Move a notebook's shared half into [targetDir] (a
  /// Drive/OneDrive/iCloud/Syncthing folder) so other devices see it. Returns
  /// the new `.onotebook` path.
  ///
  /// The `.onote` stays on this computer — see [Repository.moveNotebookTo] for
  /// why putting a WAL database in a replicated folder is the one thing this
  /// design exists to avoid.
  ///
  /// No OAuth and no tokens by design: those providers' desktop clients
  /// already present the cloud as a local folder, and one-writer-per-file
  /// means they never have to merge anything — which is the thing they do
  /// badly. See `sync/cloud_folders.dart` for the full reasoning.
  Future<String> moveNotebookToFolder(String nb, String targetDir) async {
    final path = await _relocateLog(nb, () => _repo.moveNotebookTo(nb, targetDir));
    // The user just told us this folder is where their notes sync. Remember
    // it, rather than re-guessing later from a list of well-known provider
    // paths that will not contain it.
    rememberSyncRoot(targetDir);
    _invalidateSyncStatus();
    // This notebook's images have been living only in the container. They are
    // about to be someone else's only copy, so write them out now rather than
    // whenever this notebook next happens to be opened.
    materialiseBlobsIfShared(nb);
    if (nb == notebookId) {
      await _loadNotebook();
      _startWatching();
    }
    notifyListeners();
    return path;
  }

  /// Points notebook [nb] at a new log directory made by [move], with the
  /// recorder and the folder watcher let go of the old one first and dropped
  /// again after, so nothing is written where nobody reads. The watcher is
  /// left stopped: the caller starts it once the notebook is reloaded.
  Future<String> _relocateLog(String nb, Future<String> Function() move) async {
    await flushSave();
    // **Let a recorder that is still warming finish first.** It was opened with
    // the OLD paths; installed after the removal below, it would write every
    // later edit into a log directory nobody reads, and the notebook would
    // look synced while nothing reached the folder. Found by the v1.0.3
    // "remove from this computer" test: a notebook moved straight after it
    // was made lost its next edit to the old folder.
    final warm = _recorderWarms[nb];
    if (warm != null) {
      try {
        await warm;
      } catch (_) {/* a failed warm installs nothing */}
    }
    // Drop the recorder: it holds the OLD path, and a stale log location would
    // silently write this device's ops somewhere nobody is looking.
    _recorders.remove(nb);
    // AWAITED, unlike everywhere else this is called: `moveNotebookTo` deletes
    // the old log directory, and on Windows that fails while the watcher still
    // holds a handle on it. The failure is swallowed there, which would leave
    // an orphaned `.onotebook` behind to collide with the next free-name
    // search — a silent, cumulative mess rather than an error.
    await _stopWatching();
    final String path;
    try {
      path = await move();
    } catch (_) {
      // Nothing moved: watch the old place again.
      unawaited(_startWatching());
      rethrow;
    }
    // And again now the move is done: a recorder that started warming DURING
    // the move read the old paths too. Whatever is open now is dropped, so
    // the next one is opened from the notebook's new place.
    for (var w = _recorderWarms[nb]; w != null; w = _recorderWarms[nb]) {
      try {
        await w;
      } catch (_) {/* a failed warm installs nothing */}
      if (identical(w, _recorderWarms[nb])) break;
    }
    _recorders.remove(nb);
    return path;
  }

  /// The cloud folder this notebook's **container** is sitting in, or null.
  ///
  /// Non-null only for notebooks an older build moved: until the v0.17 fix,
  /// sharing a notebook copied the `.onote` into the folder along with the
  /// logs, and a WAL SQLite database being replicated by a consumer sync client
  /// is the torn-database hazard ADR-0006 §2 describes. Nothing acts on this
  /// automatically — it is what the sync dialog offers a button for, and the
  /// user decides.
  CloudFolder? containerSyncFolder(String nb) {
    final path = notebookPath(nb);
    if (path == null) return null;
    return cloudFolderContaining(p.dirname(path), also: _syncRoots);
  }

  /// Copy this notebook's container back onto this computer and remove it from
  /// the cloud folder. The notes themselves — the `.onotebook` — do not move
  /// and keep syncing.
  Future<String> moveContainerOutOfSyncFolder(String nb) async {
    await flushSave();
    // The recorder holds the old container path, and `logDirPath` is about to
    // stop being derivable from it. Dropping it means the next mutation opens a
    // recorder that reads the registry fresh.
    _recorders.remove(nb);
    await _stopWatching();
    final path = await _repo.moveContainerOutOfSyncFolder(nb);
    _invalidateSyncStatus();
    if (nb == notebookId) {
      await _loadNotebook();
      _startWatching();
    }
    notifyListeners();
    return path;
  }

  // ── Mirrors and backups ──────────────────────────────────────────────

  /// Extra one-way destinations per notebook id.
  final Map<String, List<MirrorTarget>> _mirrors = {};

  List<MirrorTarget> mirrorsFor(String nb) => _mirrors[nb] ?? const [];

  void addMirror(String nb, MirrorTarget t) {
    _mirrors.putIfAbsent(nb, () => []).add(t);
    _saveMirrors();
    _invalidateSyncStatus();
    // BEFORE the first run: a mirror copies `.onotebook/`, so mirroring a
    // notebook whose blobs were never materialised would produce a copy with no
    // images in it. The backfill is async, so the first run can still beat it —
    // mirrors are incremental and the next run picks up what landed late.
    materialiseBlobsIfShared(nb);
    // Run once immediately: a mirror you have to wait for is one you don't
    // trust yet.
    unawaited(runMirrors(nb));
    notifyListeners();
  }

  /// Change how often a backup copies and how many copies it keeps. Takes
  /// effect at its next run; copies already over the new number are thinned
  /// then, not now.
  void updateMirror(String nb, String path,
      {int? keepVersions, Duration? every}) {
    final list = _mirrors[nb];
    if (list == null) return;
    final i = list.indexWhere((t) => t.path == path);
    if (i < 0) return;
    list[i] = list[i].copyWith(keepVersions: keepVersions, every: every);
    _saveMirrors();
    notifyListeners();
  }

  void removeMirror(String nb, String path) {
    _mirrors[nb]?.removeWhere((t) => t.path == path);
    _saveMirrors();
    _invalidateSyncStatus();
    notifyListeners();
  }

  // ── The default backup (restore plan, step C) ─────────────────────────
  //
  // Off until the person turns it on, with one switch (owner, 1 Dec 2026:
  // "backups should be off by default as most people wont want them, although
  // they should be super easy to turn on and off"). When on, copies go to a
  // folder beside the workspace's own: `<workspace>/.backups`. That is
  // outside every notebook and, the workspace being in the app's data
  // folder, outside every cloud folder (owner: "a default folder that just
  // works, outside the notebook and outside any cloud folder"). It shows in
  // the notebook's backups as *On this device*, with the same two dropdowns,
  // and can be removed like any other.

  /// Where default backups go, or null when that folder would be inside a
  /// cloud folder (a workspace kept in a synced Documents folder): then there
  /// is no default, rather than one that isn't what it says.
  String? get defaultBackupFolder {
    final dir = p.join(_repo.workspaceDir.path, '.backups');
    return cloudFolderContaining(dir, also: _syncRoots) == null ? dir : null;
  }

  /// Whether [nb] backs up on this device.
  bool backsUpOnThisDevice(String nb) => mirrorsFor(nb).any((t) => t.isDefault);

  /// Turn [nb]'s backup on this device on (five copies, one a day) or off.
  /// Off keeps the copies already made: they can still be restored.
  void setBackupOnThisDevice(String nb, bool on) {
    if (!on) {
      for (final t in mirrorsFor(nb).where((t) => t.isDefault).toList()) {
        removeMirror(nb, t.path);
      }
      return;
    }
    if (backsUpOnThisDevice(nb)) return;
    if (!_repo.notebooks.any((n) => n.id == nb)) return;
    final folder = defaultBackupFolder;
    if (folder == null) return;
    _mirrors.putIfAbsent(nb, () => []).add(MirrorTarget(
        path: folder,
        keepVersions: MirrorTarget.defaultBackupKeep,
        label: MirrorTarget.defaultLabel));
    _saveMirrors();
    notifyListeners();
    unawaited(runMirrors(nb, force: true));
  }

  static const _backupsGitDroppedKey = 'backupsGitDropped';

  /// Take the Git history out of every backup this device knows of (backups
  /// copied it until 1 Dec 2026). Marked done only when every folder was
  /// reached, so an unplugged drive is tried again next start.
  Future<void> _dropGitFromBackups() async {
    if (_disposed) return;
    final holders = <String>{};
    for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks]) {
      for (final b in _backupPlacesOf(n.id)) {
        holders.add(backupHolderOf(b.target, b.notebookDir));
      }
    }
    // The default folder is Openote's own: anything in it is a backup,
    // including those of notebooks this device no longer lists.
    final own = defaultBackupFolder;
    if (own != null) {
      try {
        for (final d in Directory(own).listSync().whereType<Directory>()) {
          holders.add(d.path);
        }
      } catch (_) {}
    }
    var failed = false;
    for (final h in holders) {
      if (_disposed) return;
      final r = await dropGitFromBackups(h);
      failed = failed || r.failed;
    }
    if (!failed && !_disposed) _repo.setSetting(_backupsGitDroppedKey, true);
  }

  void _saveMirrors() => _repo.setSetting('mirrors', {
        for (final e in _mirrors.entries)
          e.key: [for (final t in e.value) t.toJson()]
      });

  /// When each notebook's mirrors last ran, so saves don't trigger a copy
  /// storm. A mirror is a safety net, not a live replica.
  final Map<String, int> _lastMirrorRun = {};
  static const _mirrorMinGapMs = 60000;

  /// Copy [nb] out to its mirrors, at most once a minute.
  ///
  /// Callers usually fire and forget, so the run is also parked in
  /// [_mirrorRuns] where [awaitMirrorRun] can find it. Not bookkeeping for its
  /// own sake: a mirror run is file I/O against two directories, and one still
  /// in flight when a test's fixture is torn down throws a `PathNotFound` that
  /// gets charged to whichever test is running next. That exact shape produced
  /// an intermittent Windows CI failure once already.
  Future<void> runMirrors(String nb, {bool force = false}) {
    final f = _runMirrors(nb, force: force);
    _mirrorRuns[nb] = f;
    unawaited(f.whenComplete(() {
      if (identical(_mirrorRuns[nb], f)) _mirrorRuns.remove(nb);
    }));
    return f;
  }

  final Map<String, Future<void>> _mirrorRuns = {};

  /// Wait for any mirror run in flight for [nb]. Cheap when there is none.
  Future<void> awaitMirrorRun(String nb) async {
    final f = _mirrorRuns[nb];
    if (f != null) await f;
  }

  /// Wait for every background job this state has started — log replays, blob
  /// materialisations, mirror runs — to finish.
  ///
  /// These are all fire-and-forget by design: the UI must never wait on them.
  /// But "nobody waits" and "nobody can wait" are different, and the second is
  /// how late file I/O ends up landing after the directory it wants is gone —
  /// a log line at shutdown in the app, and in tests a failure charged to
  /// whichever test runs next.
  Future<void> settleBackgroundWork() async {
    // **A blob retry is dropped, not waited for.** It is a timer that has not
    // fired: nothing is in flight, so there is nothing to be consistent with,
    // and whoever is about to purge or move this folder should not wait
    // twenty seconds to find that out. Dropping it costs nothing — the next
    // open proves the notebook again — while keeping it would let a repair
    // write a blob, and `writeBlob` recreate `blobs/`, inside a directory
    // that is in the middle of being deleted. That is the recreated-husk
    // hazard `discardImportedNotebook` already warns about, by another door.
    for (final nb in _blobRetries.keys.toList()) {
      _cancelBlobRetry(nb);
    }
    // Each pass can start more work (a warm installs, which starts a
    // backfill), so drain until a pass finds nothing.
    for (var pass = 0; pass < 8; pass++) {
      final pending = <Future<void>>[
        ..._recorderWarms.values,
        ..._blobBackfills.values,
        ..._mirrorRuns.values,
        ..._autoPulls.values,
        ..._foldRuns,
        if (_housekeepingRun != null) _housekeepingRun!,
        if (_cardUpgradeRun != null) _cardUpgradeRun!,
      ];
      if (pending.isEmpty) return;
      await Future.wait(pending).catchError((_) => const <void>[]);
    }
  }

  Future<void> _runMirrors(String nb, {bool force = false}) async {
    final targets = mirrorsFor(nb);
    if (targets.isEmpty) return;
    final now = nowMs();
    if (!force && now - (_lastMirrorRun[nb] ?? 0) < _mirrorMinGapMs) return;
    _lastMirrorRun[nb] = now;
    // A mirror copies `.onotebook/`, so it must not start while that directory
    // is still being filled with the notebook's images.
    await awaitBlobBackfill(nb);
    final src = notebookLogDir(nb);
    if (src == null) return;
    final trouble = _mirrorTrouble.putIfAbsent(nb, () => <String, String>{});
    for (final t in targets) {
      try {
        // A backup decides for itself whether a copy is due (from the dates
        // in its folder); [force] is "Copy now".
        await mirrorNotebook(src, t,
            containerPath: notebookPath(nb),
            snapshot: (dest) => _repo.snapshotContainer(nb, dest),
            force: force);
        trouble.remove(t.path);
      } catch (e) {
        // A mirror is a convenience; a failing one (USB stick unplugged,
        // network share down) must never interfere with editing. It must,
        // however, be ADMITTED: this used to be a `debugPrint` and nothing
        // else, and the notebook went on wearing a "Backed up" badge for a
        // term of notes that were never copied anywhere.
        debugPrint('[openote/mirror] ${t.path} failed: $e');
        trouble[t.path] = '$e';
      }
    }
    lastMirrorAt = nowMs();
    // The badge is derived from this, and the status is cached.
    _syncStatusCache.remove(nb);
    notifyListeners();
  }

  /// What went wrong the last time each extra copy was made, by path.
  ///
  /// Empty for a target that worked, and for one that has not run yet —
  /// "not tried" is not "failed", and a notebook must not lose its badge
  /// between opening and the first run.
  final Map<String, Map<String, String>> _mirrorTrouble = {};

  Map<String, String> mirrorTroubleFor(String nb) =>
      _mirrorTrouble[nb] ?? const {};

  int lastMirrorAt = 0;

  /// The `.onotebook` directory for a notebook, which is what gets mirrored.
  String? notebookLogDir(String nb) =>
      _repo.notebooks.where((n) => n.id == nb).firstOrNull?.logDirPath;

  /// Pull automatically when another device's log changes. On by default —
  /// a sync you have to remember to click isn't sync.
  bool autoSync = true;

  /// Turn the folder watcher on or off.
  ///
  /// **Returns the Future, and turning it OFF is only true once that Future
  /// completes.** [OpFolderWatcher.stop] says so in bold and explains why: a
  /// `StreamSubscription.cancel()` is asynchronous, and on Windows the
  /// underlying `ReadDirectoryChangesW` handle is not released until it
  /// finishes — so between the call and the completion the watch is still
  /// live and can still deliver one more event, which re-arms the debounce
  /// and runs a pull.
  ///
  /// This used to discard that Future, which made "auto-sync is off" a
  /// statement about intent rather than about the operating system. It is
  /// what made `cloud_sync_test.dart`'s purge test flake **on Windows only**:
  /// the test turned both devices' watchers off, photographed the shared
  /// folder, purged, and photographed again — and on a starved runner the
  /// still-open watch fired in between, pulled, and appended to a log in that
  /// folder, so the purge was blamed for bytes it never wrote.
  ///
  /// The user-facing version of the same bug is worse than a flaky test: turn
  /// auto-sync off and immediately move or delete the notebook, and the delete
  /// races a handle that is still open. That is the exact failure the doc
  /// comment on `stop()` was written about.
  ///
  /// [notifyListeners] fires first, so a toggle in the UI still moves at once.
  Future<void> setAutoSync(bool v) {
    autoSync = v;
    _repo.setSetting('autoSync', v);
    final settled = v ? _startWatching() : _stopWatching();
    notifyListeners();
    return settled;
  }

  OpFolderWatcher? _watcher;

  // ── Is sync actually working? ────────────────────────────────────────
  //
  // Reported twice, and both times unanswerable from outside: "it seems like
  // that change doesnt really ever get reflected on the other machine". The
  // watcher either fires or it does not, the pull either finds ops or it does
  // not, and NONE of that was visible — so the only available diagnosis was
  // "press the button and see". These three fields turn that into a readout.

  /// When the watcher (or its poll) last decided something had changed.
  DateTime? lastForeignSignalAt;

  /// When a pull last completed, and what it found.
  DateTime? lastPullAt;

  /// Whether the folder watcher is armed for the open notebook.
  bool get watchingForChanges => _watcher?.isWatching ?? false;

  /// Why it is not armed, or null when it is. The Sync dialog puts it into
  /// words in the reader's language.
  ///
  /// Each of these is a real reason it has been off in practice, and none of
  /// them said anything to the user.
  NotWatchingReason? get notWatchingReason {
    if (watchingForChanges) return null;
    if (!syncLogEnabled) return NotWatchingReason.logDisabled;
    if (!autoSync) return NotWatchingReason.switchedOff;
    if (notebookId == null) return NotWatchingReason.noNotebook;
    final store = _bareLog(notebookId!);
    if (store == null) return NotWatchingReason.noLog;
    if (!store.opsDir.existsSync()) return NotWatchingReason.noOpsFolder;
    return NotWatchingReason.unwatchable;
  }

  /// Start watching, having first stopped whatever was watching before.
  ///
  /// Returns the Future the stop half needs — see [setAutoSync] for why a
  /// discarded one is not merely untidy.
  Future<void> _startWatching() {
    final stopped = _stopWatching();
    if (!autoSync || notebookId == null || !syncLogEnabled) return stopped;
    // Paths and a device id — NOT a recorder. Opening a recorder here replayed
    // the whole log on the UI thread during startup's first frame, which was
    // most of "the app is locked up for the first few seconds after
    // launching". The watcher only needs to know where the logs live and which
    // one is ours; the recorder is opened (in the background) when a foreign
    // change actually arrives, which is the earliest moment its replayed state
    // is needed.
    final store = _bareLog(notebookId!);
    if (store == null || !store.opsDir.existsSync()) return stopped;
    _watcher = OpFolderWatcher(
      opsDir: store.opsDir,
      ownDevice: localDeviceId(),
      onForeignChange: () {
        final nb = notebookId!;
        lastForeignSignalAt = DateTime.now();
        debugPrint('[openote/sync] a foreign log changed — pulling');
        // Fire-and-forget: a failed pull must not take down the watcher, and
        // the next change (or the manual button) retries anyway.
        //
        // **But parked in [_autoPulls], for the same reason [runMirrors]
        // parks its run.** Fire-and-forget is about who WAITS, not about who
        // CAN wait, and a pull is the longest-running writer into the shared
        // folder there is. Without this, stopping the watcher stopped future
        // events and said nothing about the pull already in flight — so
        // `settleBackgroundWork()` could report everything quiet while a pull
        // was still folding ops and advancing a watermark. That is a real
        // hazard on the two paths that ask precisely that question before
        // touching the folder (purge and move), and it is what failed the
        // purge test on windows-latest even after the watcher stop itself
        // was already being awaited.
        final Future<void> f = syncPull(nb).then<void>((n) async {
          lastPullAt = DateTime.now();
          debugPrint('[openote/sync] auto-pull folded $n op(s)');
          notifyListeners();
          // A pull is how the missing bytes ARRIVE. Without this, a notebook
          // that was told a picture was missing went on saying so until it
          // was closed and opened again, long after the file had landed.
          // Gated on there being something to clear, because the proof
          // re-hashes every blob in the notebook and no pull should pay that
          // when nothing is wrong.
          if (!_disposed && _blobHole.containsKey(nb)) {
            try {
              await proveBlobsPatiently(nb);
            } catch (_) {
              // The notebook left, the folder went away. The next pull or the
              // next open asks again.
            }
          }
        }).catchError((Object e) {
          debugPrint('[openote/sync] auto-pull failed: $e');
        });
        _autoPulls[nb] = f;
        unawaited(f.whenComplete(() {
          if (identical(_autoPulls[nb], f)) _autoPulls.remove(nb);
        }));
      },
    )..start();
    return stopped;
  }

  /// Auto-pulls the watcher has started, parked so they can be waited on.
  ///
  /// Keyed by notebook, and at most one entry per notebook because [syncPull]
  /// refuses to run two at once for the same one.
  final Map<String, Future<void>> _autoPulls = {};

  /// Stop the folder watcher, and wait for the work it already started.
  ///
  /// **Whoever is about to touch that directory must await this.** The rule
  /// was written for `moveNotebookToFolder`, which deletes the old log
  /// directory next — but it is the same rule for anything that is about to
  /// assert the folder did not change, or to delete a notebook out of it, and
  /// [setAutoSync] dropping this future is what made the shared-folder purge
  /// test flake on Windows. See `FolderWatch.stop` for why the cancel is
  /// asynchronous, and why Windows is where it shows.
  ///
  /// **Two things have to settle, not one.** Stopping the watch ends future
  /// events; it says nothing about a pull the watch has ALREADY fired, and
  /// that pull is the actual writer — it folds foreign ops and advances a
  /// watermark, both inside the folder the caller is about to move, purge or
  /// photograph. Awaiting only the handle release left that hole, and the
  /// purge test went on failing on windows-latest until [_autoPulls] closed
  /// it.
  ///
  /// `dispose` is the one place that legitimately cannot wait: it is
  /// synchronous by signature, and the process is going anyway.
  Future<void> _stopWatching() async {
    final w = _watcher;
    _watcher = null;
    await w?.stop();
    final pulls = _autoPulls.values.toList();
    if (pulls.isNotEmpty) {
      await Future.wait(pulls).catchError((_) => const <void>[]);
    }
  }

  /// Where this notebook lives, for the sync surface.
  String? notebookPath(String nb) =>
      _repo.notebooks.where((n) => n.id == nb).firstOrNull?.file;

  /// Devices that have written to this notebook, for the status surface.
  ///
  /// **Cached with a short TTL.** This is a synchronous directory listing, and
  /// the status bar that shows it rebuilds on every notify — i.e. every
  /// keystroke. Worse, once the notebook is in a cloud folder that listing hits
  /// a sync-client-backed (sometimes network) path, so uncached it cost
  /// milliseconds *per character typed*. The count changes only when another
  /// device appears, which is not a per-frame event.
  int syncDeviceCount(String nb) {
    final now = nowMs();
    final hit = _deviceCountCache[nb];
    if (hit != null && now - hit.at < 5000) return hit.count;
    // A bare store, NOT `_recorderFor`. The count is a directory listing
    // (0.24 ms); a recorder open replays the whole log (~0.5 s for a big
    // imported notebook) — and this is called from every sync dot's first
    // paint, which made launching the app and finishing an import freeze for
    // as long as the replay took. A status read must never pay a writer's
    // setup cost. (A side effect goes with it: painting a dot no longer
    // *creates* `.onotebook` directories for notebooks that had none.)
    // `activeDeviceIds`, NOT `deviceIds`. A listing of `ops/` counts every
    // identity that ever wrote, and nothing deletes a log — so a reinstall, a
    // restored backup or an identity fork each add one for ever and the number
    // only ever climbs. See `OpLogStore.activeDeviceIds`.
    final me = _repo.getSetting(DeviceIdentity.settingsKey) as String?;
    final n = _bareLog(nb)?.activeDeviceIds(alsoCount: me).length ?? 0;
    _deviceCountCache[nb] = (count: n, at: now);
    return n;
  }

  /// Read-only view of a notebook's log directory. No replay, no directory
  /// creation, no identity check — safe to call from paint.
  OpLogStore? _bareLog(String nb) {
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    if (ref == null) return null;
    return OpLogStore.forNotebook(ref.file, logDir: ref.logDir);
  }

  final Map<String, ({int count, int at})> _deviceCountCache = {};

  /// Drop [nb]'s cached device count, for a test that changes the logs under it.
  ///
  /// The cache holds for five seconds so that painting a dot does not list a
  /// directory on every frame, which means a test writing a log and asking again
  /// gets the stale answer and passes for the wrong reason.
  @visibleForTesting
  void invalidateDeviceCountForTest(String nb) => _deviceCountCache.remove(nb);

  /// Re-check sync status periodically, and notify only when it CHANGES.
  ///
  /// The second half of the grey-chip bug. Even with a folder remembered, the
  /// answer depends on the filesystem — a mirror target appears, a provider
  /// finishes mounting, a network share comes back — and none of those tell
  /// the app anything. The status was only ever recomputed as a side effect of
  /// something else calling `notifyListeners`, so a wrong answer could sit on
  /// screen for a whole session.
  ///
  /// Cheap because it notifies on *change*: the common case is one directory
  /// probe every 20 seconds that finds nothing new and repaints nothing. It
  /// also means this is not a substitute for [_invalidateSyncStatus] — user
  /// actions still update immediately; this is only for changes nobody told us
  /// about.
  Timer? _syncStatusPoll;

  void _startSyncStatusPolling() {
    _syncStatusPoll?.cancel();
    _syncStatusPoll =
        Timer.periodic(const Duration(seconds: 20), (_) => _pollSyncStatus());
  }

  /// Run one poll now — what the timer does, exposed so a test can drive it
  /// without waiting twenty seconds.
  @visibleForTesting
  void debugPollSyncStatus() => _pollSyncStatus();

  void _pollSyncStatus() {
    final nb = notebookId;
    if (nb == null) return;
    final before = syncStatus(nb);
    _invalidateSyncStatus();
    final after = syncStatus(nb);
    if (before.isSynced == after.isSynced &&
        before.devices == after.devices &&
        before.mirrors == after.mirrors &&
        before.folder?.path == after.folder?.path) {
      return;
    }
    notifyListeners();
  }

  /// Drop the cached count after something that can change it.
  void _invalidateSyncStatus() {
    _deviceCountCache.clear();
    _syncStatusCache.clear();
    _classInfo.clear();
  }

  final Map<String, ({SyncStatus status, int at})> _syncStatusCache = {};

  // ── Remembered sync folders ──────────────────────────────────────────

  /// Folders the user has told us are sync locations, by choosing one in
  /// "Choose a folder…" or by joining a notebook from one.
  ///
  /// **Why this is stored rather than detected.** `detectCloudFolders` probes
  /// ~15 well-known paths, which is a fine way to *offer* somewhere to sync and
  /// a bad way to *report* whether syncing is on. It says no to any folder not
  /// on the list — a self-hosted Nextcloud somewhere else, a relocated
  /// OneDrive, a Google Drive on an unexpected drive letter — and it also says
  /// no to a folder on the list that has not mounted yet, which is why the
  /// chip could come up grey after a restart and stay grey for the session.
  /// What the user chose is a fact; where a provider happens to have mounted
  /// two seconds after launch is a guess.
  final List<CloudFolder> _syncRoots = [];

  List<CloudFolder> get syncRoots => List.unmodifiable(_syncRoots);

  /// Record [dir] as a sync location. Idempotent.
  void rememberSyncRoot(String dir) {
    if (dir.trim().isEmpty) return;
    if (_syncRoots.any((f) => p.equals(f.path, dir))) return;
    _syncRoots.add(describeChosenFolder(dir));
    _persistSyncRoots();
    _invalidateSyncStatus();
    // Calling a folder a sync location can make notebooks already inside it
    // shared. Only the ones with a recorder open are re-checked here — the rest
    // get the right answer when theirs is opened, which the notebook list does
    // for all of them the moment it draws their sync dots.
    for (final nb in _recorders.keys.toList()) {
      materialiseBlobsIfShared(nb);
    }
    notifyListeners();
  }

  void _persistSyncRoots() => _repo.setSetting('syncRoots', [
        for (final f in _syncRoots)
          {'path': f.path, 'name': f.name, 'kind': f.kind.name}
      ]);

  /// Restore the remembered roots. Public and standalone, like `study.load()`
  /// and `planner.load()` — `init()` needs a widgets binding, and a test of
  /// what survives a restart should not need a whole application to ask.
  void loadSyncRoots() {
    final raw = _repo.getSetting('syncRoots');
    if (raw is! List) return;
    for (final e in raw) {
      if (e is! Map) continue;
      final path = e['path'];
      if (path is! String || path.isEmpty) continue;
      if (_syncRoots.any((f) => p.equals(f.path, path))) continue;
      _syncRoots.add(CloudFolder(
        name: e['name'] as String? ?? p.basename(path),
        path: path,
        kind: CloudKind.values.asNameMap()[e['kind']] ?? CloudKind.other,
      ));
    }
  }

  /// What to show the user about this notebook's sync state.
  ///
  /// Answers "where does this notebook live", not "how many devices have
  /// touched it" — those differ for the entire period between setting sync up
  /// and a second device appearing, which is precisely when the user is
  /// looking for confirmation that it worked.
  SyncStatus syncStatus(String nb) {
    final now = nowMs();
    final hit = _syncStatusCache[nb];
    if (hit != null && now - hit.at < 5000) return hit.status;

    // The LOG directory, not the container: a device that joined a shared
    // notebook keeps its container in the local workspace, so asking where the
    // container is told that device it wasn't syncing — while it was.
    final path = notebookLogDir(nb);
    final folder =
        path == null ? null : cloudFolderContaining(path, also: _syncRoots);
    final devices = syncDeviceCount(nb);
    final status = SyncStatus(
      folder: folder,
      devices: devices,
      // **Copies that WORKED**, not copies that were configured. A backup
      // pointed at an unplugged USB stick used to count here, and the dot,
      // the notebook list and the status bar all said "Backed up".
      // Not the default backup: it is on this same device, so it is no
      // protection against losing the device, and the dot must not say
      // "Backed up" for it.
      mirrors: mirrorsFor(nb)
          .where((t) =>
              !t.isDefault && !mirrorTroubleFor(nb).containsKey(t.path))
          .length,
      // Per notebook, not [gitRemote] — this is asked about every notebook in
      // the list, and the open one's remote is not their answer.
      gitRemote: gitRemoteFor(nb),
      driveFolder: isFolderNotebook(nb),
    );
    _syncStatusCache[nb] = (status: status, at: now);
    return status;
  }

  /// Measured sizes, kept a few minutes so "Files and space" can open already
  /// filled in (owner, 25 Nov: "prep it so it comes up instantly").
  final Map<String, ({Future<NotebookStorage> future, int at})> _storageCache =
      {};
  final Map<String, NotebookStorage> _storageDone = {};

  /// Where this notebook's container and logs actually are, with sizes.
  ///
  /// Cached for five minutes; pass [fresh] after anything that changes what
  /// the notebook takes (tidying, moving, deleting a video).
  Future<NotebookStorage> storageFor(String nb, {bool fresh = false}) {
    final hit = _storageCache[nb];
    if (!fresh && hit != null && nowMs() - hit.at < 300000) return hit.future;
    if (fresh) _storageDone.remove(nb);
    final f = _measureStorage(nb);
    _storageCache[nb] = (future: f, at: nowMs());
    f.then((v) {
      if (_storageCache[nb]?.future == f) _storageDone[nb] = v;
    }, onError: (_) {});
    return f;
  }

  /// The last finished measurement, if there is a recent one — so a screen can
  /// paint its figures on the first frame rather than after a "measuring…".
  NotebookStorage? storageIfReady(String nb) {
    final hit = _storageCache[nb];
    if (hit == null || nowMs() - hit.at >= 300000) return null;
    return _storageDone[nb];
  }

  /// Start measuring [nb] in the background and forget the answer to nobody.
  /// Called when a notebook's details open or change, a beat after the first
  /// frame, so it never delays what the person asked to see.
  void preloadStorage(String nb) {
    storageFor(nb).ignore();
  }

  Future<NotebookStorage> _measureStorage(String nb) async {
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull ??
        _repo.trashedNotebooks.where((n) => n.id == nb).firstOrNull;
    if (ref == null) {
      return const NotebookStorage(
          containerPath: '',
          containerBytes: 0,
          logPath: '',
          logBytes: 0,
          filesBytes: 0,
          mediaBytes: 0,
          logExists: false,
          containerCloud: null,
          logCloud: null);
    }
    final logPath = ref.logDirPath;
    final logDir = Directory(logPath);
    return NotebookStorage(
      containerPath: ref.file,
      containerBytes: _fileBytes(ref.file),
      logPath: logPath,
      logBytes: await _dirBytes(logDir),
      filesBytes: await _dirBytes(Directory(p.join(logPath, 'blobs'))),
      mediaBytes: MediaStore.totalBytes(ref),
      logExists: logDir.existsSync(),
      containerCloud: cloudFolderContaining(ref.file, also: _syncRoots),
      logCloud: cloudFolderContaining(logPath, also: _syncRoots),
    );
  }

  /// How many of [nb]'s pages still hold handwriting as inline JSON.
  ///
  /// Zero for a notebook that has none, or one already converted — which is
  /// what lets the UI offer the conversion only when there is something to
  /// gain, and say how much.
  int inlineInkPageCount(String nb) {
    try {
      return _repo.pageIdsWithInlineInk(nb).length;
    } catch (_) {
      return 0;
    }
  }

  // ── Tables move into the paragraph they belong to ────────────────────
  //
  // A table used to be a box of its own beside the writing; it is now a thing
  // INSIDE the writing, like an equation. Both draw identically — the same
  // widget, bound to two different places — so the conversion changes nothing
  // anybody can see, which is what made the owner's decision the right one:
  // *"lets just automatically update them all on open (or on update) so that
  // we dont end up with a staggered mess of mix and match table types"*.
  //
  // **The one thing it does change is what an OLDER build shows**, and that
  // cannot be helped from here: a build that has never heard of an atom draws
  // the reference as text. This build draws a box saying which version made
  // it (`inline_atom_view.dart`), which is the same courtesy in the direction
  // we can actually extend it.
  //
  // Everything about how this runs is borrowed from the ink conversion below,
  // because that one has already paid for the lessons: fold first or a pull
  // undoes the work, stop the watcher, one transaction per page, yield to the
  // user at the first sign of them doing anything, and never touch the page
  // they are looking at.

  /// How many pages still hold a table block. One indexed scan.
  int tableBlockPageCount(String nb) {
    try {
      return _repo.pageIdsWithTableBlocks(nb).length;
    } catch (_) {
      return 0;
    }
  }

  /// **The open page's tables, converted in memory, now.**
  ///
  /// The page somebody is looking at is the one page the background walk must
  /// not touch (its editor is live and its blocks are held in memory, not read
  /// from disk), and it is also the one page where converting is free: the
  /// blocks are already here. So it happens on the way in, from [selectPage],
  /// and the walk skips it.
  ///
  /// Undoable, and deliberately: `selectPage` has just cleared the stack, so
  /// this becomes its first entry and one Ctrl+Z puts the page back exactly as
  /// it was on disk. That is the same guarantee the field-code repair gives,
  /// and for the same reason — this is the one automatic path that rewrites
  /// something the user already owns.
  ///
  /// Returns how many tables moved.
  int convertOpenPageTables() {
    final nb = notebookId;
    if (nb == null || pageId == null) return 0;
    // Not into a notebook this build may only read, and not across a pull
    // that is rewriting these very blocks from the log.
    if (notebookIsReadOnly(nb) || _pulling) return 0;
    var done = 0;
    for (var i = 0; i < blocks.length; i++) {
      if (blocks[i].type != BlockType.table) continue;
      final out = tableBlockAsText(blocks[i],
          madeIn: kAppVersion,
          widthsIfNone: _impliedColumnWidths(blocks[i]));
      // Null is a REFUSAL, not a failure: the block stays a table block, which
      // still draws, still saves and still exports. Nothing is lost by
      // leaving it alone, and something might be by forcing it.
      if (out == null) continue;
      if (done == 0) pushUndo();
      blocks[i] = out;
      done++;
    }
    if (done > 0) markDirty();
    return done;
  }

  /// **The rest of the notebook**, in the order somebody would miss them:
  /// the section they are in, then everything else in tree order. The page
  /// they are ON is already done, in memory, by [convertOpenPageTables].
  ///
  /// [unattended] is the automatic path, and it behaves like a guest: the
  /// first sign of the user doing anything — typing, a pull, switching
  /// notebooks — stops the run where it stands. Every page already converted
  /// is durable on its own; the remainder is simply still to do.
  /// **The column widths a table block implied but never wrote down.**
  ///
  /// A table block is a box with a width, and a table with no widths of its
  /// own just filled it. An atom has no box — it sizes its columns from what
  /// is in them — so converting one loses the only record of how wide the
  /// table was. The owner: *"many pages end up slightly off when converting
  /// the tables."*
  ///
  /// The widths are the content's own proportions, scaled up to the width the
  /// block was. Proportions rather than equal shares because equal shares are
  /// a guess with a worse failure mode: a three-character column given a third
  /// of 620px looks wrong in a way a reader notices, and the content is the
  /// only evidence there is about what each column was for.
  ///
  /// Null whenever there is nothing to repair: a table that says what it
  /// wants, a block no wider than its contents, or a measurement that came
  /// back as nothing.
  List<double>? _impliedColumnWidths(Block b) {
    final d = TableData.from(b.content);
    if (d.colWidths.isNotEmpty || d.cols == 0) return null;
    // The block's own padding, per side — `_kBlockContentInset` in
    // table_block_view.dart, which is private to it.
    const inset = 8.0;
    final target = b.w - inset * 2;
    // A fixed style, because only the RATIOS survive the scaling below: the
    // table draws at whatever its paragraph uses, and measuring at 13 decides
    // proportions, not pixels.
    final natural = tableColumnWidths(d, const TextStyle(fontSize: 13));
    final total = natural.fold<double>(0, (a, c) => a + c);
    if (total <= 0 || !total.isFinite || !target.isFinite) return null;
    // Only ever WIDER. A block narrower than its own table is already drawing
    // it squeezed, and writing that squeeze down would make it permanent.
    if (target <= total + 1) return null;
    final k = target / total;
    return [for (final w in natural) w * k];
  }

  Future<TableConversionResult> convertTablesToInline(
    String nb, {
    bool unattended = false,
    void Function(int done, int total)? onProgress,
  }) async {
    if (notebookIsReadOnly(nb)) {
      return const TableConversionResult(
          pages: 0, tables: 0, refused: 0, deferred: true);
    }
    await flushSave();
    // **Catch up with the other devices FIRST.** A conversion reads each
    // page's container copy; a page whose copy is behind the log
    // ([SyncRecorder.containerBehind]) is converted after the pull has
    // written it, so the conversion works on everything the page holds.
    await syncPull(nb);
    final rec = await warmRecorder(nb);
    if (rec != null && rec.containerBehind.isNotEmpty) {
      return const TableConversionResult(
          pages: 0, tables: 0, refused: 0, deferred: true);
    }

    var candidates = _repo.pageIdsWithTableBlocks(nb);
    if (notebookId == nb && pageId != null) {
      candidates = [for (final p in candidates) if (p != pageId) p];
    }
    if (candidates.isEmpty) {
      return const TableConversionResult(pages: 0, tables: 0, refused: 0);
    }
    candidates = _tableConversionOrder(candidates);

    // A pull landing mid-run would rewrite pages from the log behind us.
    await _stopWatching();
    var pages = 0, tables = 0, refused = 0, aborted = false;
    try {
      for (var i = 0; i < candidates.length; i++) {
        if (unattended &&
            (_dirty ||
                _pulling ||
                notebookId != nb ||
                (rec?.containerBehind.contains(candidates[i]) ?? false))) {
          aborted = true;
          break;
        }
        final id = candidates[i];
        // **Re-checked, not just filtered once.** The page somebody is
        // looking at may have changed since the candidates were listed — they
        // opened one while the walk was working through the section. Its
        // blocks are held in memory by a live editor; rewriting the file
        // underneath them would be overwritten again by their next save, and
        // the page would flip between the two forms. [convertOpenPageTables]
        // has it covered anyway, on the way in.
        if (notebookId == nb && id == pageId) continue;
        try {
          final data = _repo.readPage(nb, id);
          var moved = 0;
          for (var k = 0; k < data.blocks.length; k++) {
            if (data.blocks[k].type != BlockType.table) continue;
            final out = tableBlockAsText(data.blocks[k],
                madeIn: kAppVersion,
                widthsIfNone:
                    _impliedColumnWidths(data.blocks[k]));
            if (out == null) {
              refused++;
              continue;
            }
            data.blocks[k] = out;
            moved++;
          }
          if (moved == 0) continue;
          // One transaction per page, so an interrupted run leaves a notebook
          // that is partly converted and entirely working — both forms draw,
          // save and export, which is the property that makes stopping safe.
          importBatch(nb, () => importPage(nb, id, data.blocks, data.props));
          pages++;
          tables += moved;
        } catch (e) {
          // One page that will not convert must not stop the others. It keeps
          // its table blocks, which still work in every respect.
          refused++;
          debugPrint('[openote/tables] could not convert $id: $e');
        }
        onProgress?.call(i + 1, candidates.length);
        // A REAL delay, not Duration.zero: a zero timer is itself work due
        // immediately, so the queue never goes idle — and idle is when
        // Windows lets the mouse and keyboard through.
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
    } finally {
      _startWatching();
    }
    if (pages > 0) {
      _invalidateSyncStatus();
      if (!_disposed) notifyListeners();
    }
    return TableConversionResult(
        pages: pages, tables: tables, refused: refused, deferred: aborted);
  }

  // ── Old one-line cards become card objects ─────────────────────────────
  //
  // A card written `?[front](back)` is turned into a card that is an object,
  // with an id of its own, so its review schedule follows it through any edit.
  // The rules, from the owner: it must never lose content, it must say nothing
  // and offer no undo, it must run quietly in the background without a stutter,
  // and it must look after the page somebody is on first, then its section,
  // then the rest, so the cards they are about to meet are already done.
  //
  // The conversion itself, and the proof that makes it safe to run unattended,
  // are in `model/card_upgrade.dart`. This is the same shape as the table walk
  // above, which has already paid for the lessons: fold first or a pull undoes
  // the work, stop the watcher, one transaction per page, step aside at the
  // first sign of the user doing anything, and never touch the open page.

  /// Notebooks whose old cards are still being upgraded.
  final Set<String> _cardUpgradePending = {};

  /// True while the open notebook's old cards are not all upgraded yet. Study
  /// waits on it, and the clean-up of review schedules does not run during it
  /// (see `StudyState._persistCardStates`).
  @override
  bool get cardUpgradePending {
    final nb = notebookId;
    return nb != null && _cardUpgradePending.contains(nb);
  }

  Timer? _cardUpgradeTimer;
  Timer? _backupTidyTimer;
  Future<void>? _cardUpgradeRun;

  /// A test says the open notebook's cards are (or are no longer) mid-upgrade.
  @visibleForTesting
  void debugSetCardUpgradePending(bool on) {
    final nb = notebookId!;
    if (on) {
      _cardUpgradePending.add(nb);
    } else {
      _cardUpgradePending.remove(nb);
    }
  }

  /// **The open page's old cards, upgraded in memory, now.**
  ///
  /// Free, because the blocks are already here, and it is why the background
  /// walk never has to touch the open page. Deliberately NOT undoable: nothing
  /// has changed that anybody can see, and a Ctrl+Z that quietly turned a
  /// card back into a line of punctuation would be the one surprising thing in
  /// the whole job.
  ///
  /// Returns how many cards were upgraded.
  int upgradeOpenPageCards() {
    final nb = notebookId;
    if (nb == null || pageId == null) return 0;
    if (notebookIsReadOnly(nb) || _pulling) return 0;
    var done = 0;
    final moves = <({String oldId, String newId})>[];
    for (var i = 0; i < blocks.length; i++) {
      final r = upgradeLegacyCards(blocks[i], madeIn: kAppVersion);
      // Null is a REFUSAL (or nothing to do): the block stays exactly as it
      // was, and every character of it is still on the page.
      if (r == null) continue;
      blocks[i] = r.block;
      moves.addAll(r.moves);
      done += r.converted;
    }
    if (done == 0) return 0;
    study.copyCardStates(moves);
    markDirty();
    return done;
  }

  /// Start (or restart) the quiet upgrade of [nb]'s other pages.
  ///
  /// Marks the notebook pending at once, so study and the schedule clean-up know
  /// not to trust an incomplete deck, and does the work a couple of seconds
  /// later, after the notebook has finished opening.
  void _scheduleCardUpgrade(String nb,
      {Duration delay = const Duration(seconds: 2)}) {
    if (_disposed) return;
    if (notebookIsReadOnly(nb)) {
      _cardUpgradePending.remove(nb);
      return;
    }
    try {
      if (_repo.pageIdsWithLegacyCardLines(nb).isEmpty) {
        _cardUpgradePending.remove(nb);
        return;
      }
    } catch (_) {
      return;
    }
    _cardUpgradePending.add(nb);
    _cardUpgradeTimer?.cancel();
    _cardUpgradeTimer = Timer(delay, () {
      final f = upgradeCardsInNotebook(nb, unattended: true).then((r) {
        if (_disposed) return;
        if (r.deferred) {
          // It stepped aside for the user. What it did is durable; try again
          // shortly, because study may be waiting on it.
          if (notebookId == nb) {
            _scheduleCardUpgrade(nb, delay: const Duration(seconds: 8));
          }
          return;
        }
        _cardUpgradePending.remove(nb);
        notifyListeners();
      }).catchError((Object e) {
        debugPrint('[openote/cards] upgrade of $nb stopped: $e');
        _cardUpgradePending.remove(nb);
      });
      _cardUpgradeRun = f;
      unawaited(f.whenComplete(() {
        if (identical(_cardUpgradeRun, f)) _cardUpgradeRun = null;
      }));
    });
  }

  /// **The rest of the notebook's old cards**, the section the person is in
  /// first, then everything else in tree order. The page they are ON is done in
  /// memory by [upgradeOpenPageCards].
  ///
  /// [unattended] is the automatic path: the first sign of the user doing
  /// anything stops the run where it stands, and everything already upgraded is
  /// durable on its own.
  Future<CardUpgradeResult> upgradeCardsInNotebook(
    String nb, {
    bool unattended = false,
    void Function(int done, int total)? onProgress,
  }) async {
    if (notebookIsReadOnly(nb)) {
      return const CardUpgradeResult(pages: 0, cards: 0, refused: 0);
    }
    await flushSave();
    // Catch up with the other devices FIRST, or this work is undone: a pull
    // rebuilds each page from the log, which still holds the old versions.
    await syncPull(nb);
    final rec = await warmRecorder(nb);
    if (rec != null && rec.containerBehind.isNotEmpty) {
      return const CardUpgradeResult(
          pages: 0, cards: 0, refused: 0, deferred: true);
    }

    var candidates = _repo.pageIdsWithLegacyCardLines(nb);
    if (notebookId == nb && pageId != null) {
      candidates = [for (final p in candidates) if (p != pageId) p];
    }
    if (candidates.isEmpty) {
      return const CardUpgradeResult(pages: 0, cards: 0, refused: 0);
    }
    candidates = _tableConversionOrder(candidates);

    await _stopWatching();
    var pages = 0, cards = 0, refused = 0, aborted = false;
    try {
      for (var i = 0; i < candidates.length; i++) {
        if (unattended &&
            (_dirty ||
                _pulling ||
                notebookId != nb ||
                (rec?.containerBehind.contains(candidates[i]) ?? false))) {
          aborted = true;
          break;
        }
        final id = candidates[i];
        // Re-checked, not just filtered once: they may have opened it since.
        if (notebookId == nb && id == pageId) continue;
        try {
          final data = _repo.readPage(nb, id);
          var moved = 0;
          final moves = <({String oldId, String newId})>[];
          for (var k = 0; k < data.blocks.length; k++) {
            final b = data.blocks[k];
            // A card box is always upgraded (into a text box holding it); a
            // text box only when it has an old card line in it.
            if (b.type != BlockType.flashcard) {
              if (b.type != BlockType.text) continue;
              final text = b.content['text'];
              if (text is! String || !text.contains('?[')) continue;
            }
            final r = upgradeLegacyCards(b, madeIn: kAppVersion);
            if (r == null) {
              // A look-alike, or a card the proof would not vouch for: left
              // exactly as it was.
              refused++;
              continue;
            }
            data.blocks[k] = r.block;
            moves.addAll(r.moves);
            moved += r.converted;
          }
          if (moved == 0) continue;
          // One transaction per page, so an interrupted run leaves a notebook
          // that is partly upgraded and entirely working.
          importBatch(nb, () => importPage(nb, id, data.blocks, data.props));
          // Carried after the page is safely written, never before.
          study.copyCardStates(moves);
          study.forgetClosedPages();
          pages++;
          cards += moved;
        } catch (e) {
          // One page that will not upgrade must not stop the others; it keeps
          // its cards as they were.
          refused++;
          debugPrint('[openote/cards] could not upgrade $id: $e');
        }
        onProgress?.call(i + 1, candidates.length);
        // A REAL delay, so the queue goes idle and the mouse and keyboard get
        // through (see the table walk).
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
    } finally {
      _startWatching();
    }
    if (pages > 0) {
      _invalidateSyncStatus();
      if (!_disposed) notifyListeners();
    }
    return CardUpgradeResult(
        pages: pages, cards: cards, refused: refused, deferred: aborted);
  }

  /// The order the background walks visit pages in, for the test that pins it.
  @visibleForTesting
  List<String> debugConversionOrder(List<String> candidates) =>
      _tableConversionOrder(candidates);

  /// Current section first, then everything else in tree order.
  List<String> _tableConversionOrder(List<String> candidates) {
    final order = {for (var i = 0; i < nodes.length; i++) nodes[i].id: i};
    final parents = {for (final n in nodes) n.id: n.parentId};
    int rank(String id) => parents[id] == activeSectionId ? 0 : 1;
    return [...candidates]..sort((a, b) {
        final r = rank(a).compareTo(rank(b));
        if (r != 0) return r;
        return (order[a] ?? 1 << 30).compareTo(order[b] ?? 1 << 30);
      });
  }

  /// Convert a notebook's existing ink from JSON to binary blobs.
  ///
  /// New handwriting has been binary since the storage boundary landed; this is
  /// for what is already on disk. On the real notebook that is 113 pages
  /// holding 63 MB of stroke JSON, in the container AND again in the operation
  /// log, and it comes out at 3.2 MB.
  ///
  /// **Page by page, each in its own transaction, and re-runnable.** A single
  /// transaction over 113 pages would hold a write lock for the whole
  /// conversion and roll the lot back on one bad page; this way an interrupted
  /// run leaves a notebook that is partly converted and entirely working, and
  /// running it again finishes the job. `toPersisted` is a no-op on a page that
  /// is already done, so there is nothing to track.
  ///
  /// Reported through [onProgress] so the caller can show it, because on a big
  /// notebook this is seconds rather than milliseconds.
  ///
  /// Returns the bytes reclaimed from the page mirror. The blobs themselves are
  /// new bytes on disk, so the honest figure is what [Repository.storageFor]
  /// says afterwards — this is the mirror's share, which is the large half.
  /// When [unattended] — the automatic housekeeping path — the run behaves
  /// like a guest rather than an owner: the open page is left alone (its ink
  /// converts anyway on the user's next save, through `flushSave`'s
  /// `persistAll`), the in-memory editor state is never touched, the VACUUM is
  /// deferred to shutdown, and the first sign of the user doing anything —
  /// typing, a pull, switching notebooks — stops the run where it stands.
  /// Every page already converted is durable on its own; the rest is simply
  /// still to do, reported as [InkConversionResult.deferred].
  Future<InkConversionResult> convertInkToBinary(
    String nb, {
    void Function(int done, int total)? onProgress,
    bool unattended = false,
  }) async {
    await flushSave();
    // **Catch up with the other devices FIRST, or this work is undone.**
    //
    // Reported as "it seemed to do something for about 45s before the spinner
    // just went away and the button returned back to saying 113 pages", with
    // nothing in the console — and it reproduces only on a notebook that is
    // actually syncing, which is why it worked perfectly on a copy.
    //
    // The mechanism: a pull rebuilds each changed page from the OP LOG
    // (`materialisedPage`), and the log still holds the pre-conversion giant
    // inline-ink `block.set` ops. Converting writes the small reference form
    // into the container and records a new, later `block.set` so the two
    // agree — EXCEPT that the recorder used to refuse to record anything while
    // another device's ops were waiting to be folded in (the old guard that
    // stopped a restart deleting the other device's work). So on a syncing
    // notebook the conversion silently recorded nothing, and the very next
    // pull materialised all 113 pages back to their inline form from the log.
    // Forty-five seconds, perfectly undone.
    //
    // Recording is no longer refused ([SyncRecorder.recordEdit] records only
    // what the conversion changed). Folding first still matters: it brings
    // every page's container copy up to date before it is converted.
    await syncPull(nb);
    final rec = await warmRecorder(nb);
    if (rec != null && rec.containerBehind.isNotEmpty) {
      // Still behind — another device's ops arrived during the fold. Refusing
      // is right: converting now would be thrown away again, and doing 45
      // seconds of work that silently reverts is the bug being fixed.
      return const InkConversionResult(
        candidates: 0,
        converted: 0,
        failed: 0,
        freed: 0,
        // stays-english: technical detail, shown only under Details
        firstError: 'there are changes from another device still to fold in. '
            'Try again in a moment.',
        deferred: true,
      );
    }
    // Only pages that actually contain inline strokes. A SQL prefilter, for
    // the same reason `pageIdsWithTags` uses one: decoding 328 pages to
    // discover that 215 have no ink is most of the work for none of the win.
    // `"strokes":[{` excludes empty arrays and already-converted pages.
    var candidates = _repo.pageIdsWithInlineInk(nb);
    if (unattended && notebookId == nb && pageId != null) {
      // **The page the user is looking at is not converted behind their back.**
      //
      // The manual path may rewrite it because the sync dialog is modal — no
      // editable surface is live, so nothing can race the re-read at the end.
      // Unattended, the editor IS live, and the only safe relationship to its
      // page is not to touch it. No coverage is lost: the moment the user
      // edits that page, `flushSave` converts its ink through `persistAll`
      // like any other save, and a page never edited again is caught by the
      // next weekly pass, by then no longer open.
      candidates = [for (final p in candidates) if (p != pageId) p];
    }
    if (candidates.isEmpty) {
      return const InkConversionResult(
          candidates: 0, converted: 0, failed: 0, freed: 0);
    }
    // A pull landing mid-conversion would rewrite pages from the log behind
    // us, exactly as above. The watcher is stopped for the duration and
    // restarted after; anything that arrives meanwhile is picked up by the
    // poll on the next tick. try/finally, because a run that escapes without
    // restarting the watcher leaves auto-pull silently off for the session.
    // AWAITED: "stopped" is only true once the handle is released, and a pull
    // that slips through in the meantime is exactly what this line exists to
    // prevent (see `setAutoSync`).
    await _stopWatching();

    var freed = 0, converted = 0, failed = 0;
    var aborted = false;
    String? firstError;
    try {
      for (var i = 0; i < candidates.length; i++) {
        if (unattended &&
            (_dirty ||
                _pulling ||
                notebookId != nb ||
                (rec?.containerBehind.contains(candidates[i]) ?? false))) {
          // The user did something — typed, pulled, switched notebooks. An
          // unattended run yields to all of it immediately: each converted
          // page is already durable (container write + recorded op), and the
          // remainder is picked up when things go quiet again.
          aborted = true;
          break;
        }
        final pageId = candidates[i];
        try {
          final before = _repo.pageJsonBytes(nb, pageId);
          final data = _repo.readPage(nb, pageId);
          final out = InkStorage.persistAll(
              data.blocks, (bytes) => importBlob(nb, bytes, inkMimeType),
              inkVersion: _inkWriteVersion(nb));
          if (identical(out, data.blocks)) {
            // Nothing to convert on a page the prefilter matched. That is not
            // an error, but it IS the silent outcome the user saw — the run
            // took 45 seconds and reported nothing — so it is counted, not
            // shrugged off.
            failed++;
            // stays-english: a note for the log and Details, not a message
            firstError ??= 'a page matched the search but held no convertible '
                'handwriting';
            continue;
          }
          _repo.writePage(nb, pageId, out, data.props);
          // The log has to learn the new shape too, or a rebuild would still
          // produce the old giant blocks and the two would disagree. The
          // before is the stored copy this conversion read (D1).
          _recorderFor(nb)?.recordEdit(
              before: PageSnapshot.of(pageId, data.stored, data.props),
              after: PageSnapshot.of(pageId, out, data.props));
          freed += before - _repo.pageJsonBytes(nb, pageId);
          converted++;
        } catch (e) {
          // One unconvertible page must not stop the other 112. It keeps its
          // inline strokes, which still render and still save — but a `catch`
          // that only writes to a console nobody is watching is how this came
          // back as "it did something for 45s and nothing happened".
          failed++;
          firstError ??= '$e';
          debugPrint('[openote/ink] could not convert $pageId: $e');
        }
        onProgress?.call(i + 1, candidates.length);
        // Yield between pages: the largest single block is ~40 ms of encode,
        // and a tight loop over 113 of them is four seconds of frozen window.
        // A REAL delay, not Duration.zero — a zero timer is itself posted work
        // due immediately, so the queue never goes idle, and idle is when
        // Windows lets mouse and keyboard through (same reasoning as the blob
        // backfill and `repairWholeNotebook`).
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
    } finally {
      _startWatching(); // whatever arrived meanwhile is picked up next tick
    }
    if (unattended) {
      // The mirror shrank but the file keeps its high-water mark until a
      // VACUUM — seconds of synchronous IO that must not land on the UI
      // isolate while someone is mid-sentence. Deferred to shutdown, where
      // there is no interface left to freeze.
      if (converted > 0) _repo.setSetting('vacuumPending:$nb', true);
    } else {
      // Manual runs VACUUM immediately: the user pressed the button and is
      // watching a spinner in a modal dialog, so the cost is one they asked
      // for and the shrink is visible the moment the dialog updates.
      _repo.reclaimFreeSpace(nb);
    }
    if (!unattended && pageId != null && notebookId == nb && !_dirty) {
      // The open page's blocks are pre-conversion in memory; refresh them so
      // the editor and the container agree. Manual-only (unattended excluded
      // the open page above) and only while CLEAN: if a save failed earlier,
      // `_dirty` is still true and `blocks` holds the user's unsaved work —
      // overwriting it from disk here would discard edits without a trace.
      // Skipping is safe either way: the next `flushSave` converts whatever
      // it is handed through `persistAll`.
      final data = await engine.loadPage(nb, pageId!);
      _receivePage(pageId!, data);
      docRevision++;
    }
    _invalidateSyncStatus();
    notifyListeners();
    return InkConversionResult(
      candidates: candidates.length,
      converted: converted,
      failed: failed,
      freed: freed,
      firstError: firstError,
      deferred: aborted,
    );
  }

  /// Compact a notebook's container and hand back the bytes. See
  /// [Repository.reclaimFreeSpace].
  ///
  /// Saves are flushed first — VACUUM on a database with pending work in the
  /// write-ahead log does that work twice.
  Future<SpaceReclaim> reclaimFreeSpace(String nb) async {
    await flushSave();
    final r = _repo.reclaimFreeSpace(nb);
    if (r.freed > 0) notifyListeners();
    return r;
  }

  /// Remove the notebook file's second copy of every picture and drawing
  /// (v0.17 Step 7), keeping the copy in the notebook's own folder.
  ///
  /// **The gate that has to be here rather than in [Repository].** Step 5's
  /// proof is the log-side half, it lives on [SyncRecorder], and — this is the
  /// part that decides the ordering — **its repair source is the container**.
  /// A blob file holding the wrong bytes is discarded and rewritten from the
  /// `blobs` table, which is precisely what the next paragraph deletes. So the
  /// proof runs first, on a notebook that can still be repaired, and a notebook
  /// that cannot be proved is never reclaimed.
  ///
  /// A missing recorder is a refusal, not a pass. [proveBlobBytes] answers
  /// `checked: 0` with empty sets when the log will not open, and `ok` on that
  /// is `true` — a notebook whose log is broken would otherwise sail through
  /// the strictest gate in the plan by having nothing to check.
  Future<BlobReclaim> reclaimContainerBlobs(String nb) async {
    await flushSave();
    if (notebookIsReadOnly(nb)) {
      return BlobReclaim(refusal: strings.storageNeedsUpdate);
    }
    // The backfill is what puts the bytes in `blobs/` in the first place;
    // reclaiming while it is still running would be measuring a hole it is in
    // the middle of filling.
    await awaitBlobBackfill(nb);
    final r = await warmRecorder(nb);
    if (r == null) {
      return BlobReclaim(
          refusal: strings.storageNoFolder,
          details: 'no SyncRecorder for the notebook; see the save problem '
              'reported separately');
    }
    final proof = await proveBlobBytes(nb);
    if (!proof.ok) {
      return BlobReclaim(
          refusal: strings.storagePicturesNotSafe(proof.holes),
          details: '$proof\n'
              'missing: ${_someHashes(proof.missing)}\n'
              'unrepairable: ${_someHashes(proof.damaged)}');
    }
    final out = await _repo.reclaimContainerBlobs(nb);
    if (out.done) notifyListeners();
    return out;
  }

  /// Put the notebook file's copies back — Step 7's inverse, and the answer for
  /// anyone who hits a problem in the field.
  Future<BlobRefill> refillContainerBlobs(String nb) async {
    await flushSave();
    final out = await _repo.refillContainerBlobs(nb);
    notifyListeners();
    return out;
  }

  /// Build this notebook's working file again from its saved history
  /// (v0.17 Step 8 item 1) — *"rebuild this notebook from its history"*.
  ///
  /// **The gates that have to be here rather than in [Repository].** The
  /// repository can see the container and the folder; only this layer can make
  /// the log-side proof run *first*, and the ordering is the whole safety
  /// argument, exactly as it is for [reclaimContainerBlobs]:
  ///
  ///  * [proveBlobBytes] repairs a damaged blob file **from the container**,
  ///    and the container is what this replaces. After the swap there is
  ///    nothing left to repair from, so the proof has to happen while the
  ///    notebook can still be mended.
  ///  * A missing recorder is a refusal, not a pass. [proveBlobBytes] answers
  ///    `checked: 0` with empty sets when the log will not open and `ok` on that
  ///    is `true` — so a notebook whose folder is broken would otherwise clear
  ///    the strictest gate in the plan by having nothing to check, and be
  ///    rebuilt from a history nobody could read.
  ///
  /// On success the derived history index is thrown away rather than migrated.
  /// `block_authors` and `recent_deletions` live in the container this call has
  /// just replaced, and both are folds of the log — so the honest repair is to
  /// forget how far the fold got and let the next [refreshHistory] re-derive
  /// them, which is the same recovery `_catchUpHistory` already takes when it
  /// cannot trust an offset.
  Future<ContainerRebuild> rebuildContainerFromLog(String nb) async {
    await flushSave();
    if (notebookIsReadOnly(nb)) {
      return ContainerRebuild(refusal: strings.storageNeedsUpdate);
    }
    // The backfill is what puts the bytes in `blobs/`; rebuilding while it is
    // still running would measure a hole it is in the middle of filling.
    await awaitBlobBackfill(nb);
    final r = await warmRecorder(nb);
    if (r == null) {
      return ContainerRebuild(
          refusal: strings.storageNoFolder,
          details: 'no SyncRecorder for the notebook; see the save problem '
              'reported separately');
    }
    final proof = await proveBlobBytes(nb);
    if (!proof.ok) {
      return ContainerRebuild(
          refusal: strings.storagePicturesNotSafe(proof.holes),
          details: '$proof\n'
              'missing: ${_someHashes(proof.missing)}\n'
              'unrepairable: ${_someHashes(proof.damaged)}');
    }
    final out = await _repo.rebuildContainerFromLog(nb);
    if (!out.done) return out;

    // The container the index lived in is gone. Forget the offsets so the fold
    // starts from the beginning of every log, and drop the in-memory copy so
    // nothing serves rows that no longer have a table under them.
    final store = _bareLog(nb);
    if (store != null) {
      for (final dev in store.deviceIds()) {
        _repo.setSetting(_historyOffsetKey(nb, dev), null);
      }
    }
    _histories.remove(nb);

    reloadNodes();
    final key = openKey;
    final pid = pageId;
    if (nb == notebookId && pid != null) {
      final data = await engine.loadPage(nb, pid);
      if (stillOpen(key)) {
        _receivePage(pid, data);
        docRevision++;
      }
    }
    notifyListeners();
    return out;
  }

  /// Whether this notebook has already been changed over to the new storage
  /// (v0.17 Step 8), so the dialog can offer the right one of two buttons.
  bool notebookIsDemoted(String nb) {
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    return ref != null && _repo.isDemoted(ref);
  }

  /// Change this notebook over to the new storage — v0.17 Step 8's rename.
  ///
  /// **The gates that have to live here rather than in [Repository]**, the same
  /// two as [rebuildContainerFromLog] and for the same reason: only this layer
  /// can make the log-side proof run *first*, while the notebook can still be
  /// mended from the container.
  ///
  ///  * [proveBlobBytes] repairs a damaged blob file **from the container**, and
  ///    after this the container is a cache whose whole justification is that
  ///    the folder beside it holds the real bytes.
  ///  * A missing recorder is a refusal, not a pass. [proveBlobBytes] answers
  ///    `checked: 0` with empty sets when the log will not open, and `ok` on that
  ///    is `true` — so a notebook whose folder is broken would otherwise clear
  ///    the strictest gate by having nothing to check.
  Future<ContainerDemotion> demoteContainerToCache(String nb) async {
    await flushSave();
    if (notebookIsReadOnly(nb)) {
      return ContainerDemotion(refusal: strings.storageNeedsUpdate);
    }
    await awaitBlobBackfill(nb);
    final r = await warmRecorder(nb);
    if (r == null) {
      return ContainerDemotion(
          refusal: strings.storageNoFolder,
          details: 'no SyncRecorder for the notebook; see the save problem '
              'reported separately');
    }
    final proof = await proveBlobBytes(nb);
    if (!proof.ok) {
      return ContainerDemotion(
          refusal: strings.storagePicturesNotSafe(proof.holes),
          details: '$proof\n'
              'missing: ${_someHashes(proof.missing)}\n'
              'unrepairable: ${_someHashes(proof.damaged)}');
    }
    // Drop the recorder BEFORE the move: it holds the old container path, and
    // `logDirPath` is about to stop being derivable from it, so a stale one
    // would write this device's ops somewhere nobody is looking. Same reasoning
    // as [moveContainerOutOfSyncFolder].
    _recorders.remove(nb);
    await _stopWatching();
    // **And wait for background work already in flight.** Observed on a copy of
    // the owner's real 329-page notebook: a recorder warm started by an earlier
    // load was still running, its `_backfillTree` wrote to the container the
    // move had just replaced, and SQLite answered *"attempt to write a readonly
    // database"* — which Step 1 routes to the save-problem dialog, so a
    // successful migration would have shown the person an error about a file
    // that was fine.
    await settleBackgroundWork();
    final out = await _repo.demoteContainerToCache(nb);
    if (out.done && nb == notebookId) {
      await _loadNotebook();
      _startWatching();
    } else if (nb == notebookId) {
      _startWatching();
    }
    _invalidateSyncStatus();
    notifyListeners();
    return out;
  }

  /// Put a migrated notebook back the way it was — Step 8's inverse.
  Future<ContainerDemotion> undemoteContainerFromCache(String nb) async {
    await flushSave();
    _recorders.remove(nb);
    await _stopWatching();
    // See [demoteContainerToCache]: a warm still in flight would write to the
    // container this is about to replace.
    await settleBackgroundWork();
    final out = await _repo.undemoteContainerFromCache(nb);
    if (nb == notebookId) {
      await _loadNotebook();
      _startWatching();
    }
    _invalidateSyncStatus();
    notifyListeners();
    return out;
  }

  /// Notebooks that look like repeated imports of the same source.
  ///
  /// **Why this exists.** A real workspace held 586 MB, of which ~380 MB was
  /// FOUR copies of one OneNote notebook — imported repeatedly while getting
  /// the importer working. Nothing could have deduplicated them automatically:
  /// each import correctly mints fresh ids, so to the registry they are four
  /// unrelated notebooks. Only a person can say they are the same thing, and
  /// they cannot say it if nothing shows them.
  ///
  /// **The heuristic is deliberately narrow**, because the cost of a false
  /// positive is offering to delete someone's distinct notebook. A group
  /// requires the SAME page count, the SAME section count and a title that
  /// normalises to the same string — a real second term's notes will differ in
  /// page count almost immediately. Size is not part of the test (an import
  /// interrupted halfway would differ) and neither is creation time.
  ///
  /// Nothing here deletes anything. It returns groups; the manager shows them
  /// with sizes and lets the user choose, which is the only safe shape.
  List<DuplicateGroup> findDuplicateNotebooks() {
    /// Titles as a person compares them: "Eric - Computing Science
    /// Honoursonepkg-2" and "Eric - Computing Science Honours-2" are the same
    /// import twice, because the importer appends its own suffixes and the
    /// workspace appends `-2`, `-3` for name collisions.
    String key(NotebookRef n) {
      final counts = _repo.notebookCounts(n.id);
      var t = n.title.toLowerCase().trim();
      t = t.replaceAll(RegExp(r'(onepkg|\.one|\.onepkg)'), '');
      t = t.replaceAll(RegExp(r'[\s_-]*\(?copy\)?'), '');
      t = t.replaceAll(RegExp(r'[\s_-]*\d+$'), ''); // trailing -2, -3, " 2"
      t = t.replaceAll(RegExp(r'[^a-z0-9]+'), '');
      return '$t|${counts.sections}|${counts.pages}';
    }

    final groups = <String, List<NotebookRef>>{};
    for (final n in _repo.notebooks) {
      // A notebook with no pages is a fresh empty one, and every fresh empty
      // notebook would otherwise match every other.
      if (_repo.notebookCounts(n.id).pages == 0) continue;
      groups.putIfAbsent(key(n), () => []).add(n);
    }

    final out = <DuplicateGroup>[];
    for (final e in groups.entries) {
      if (e.value.length < 2) continue;
      final members = [
        for (final n in e.value)
          (
            ref: n,
            bytes: _fileBytes(n.file) + _dirBytesSync(Directory(n.logDirPath)),
          )
      ]..sort((a, b) => b.bytes.compareTo(a.bytes));
      out.add(DuplicateGroup(
        title: members.first.ref.title,
        pages: _repo.notebookCounts(members.first.ref.id).pages,
        members: [
          for (final m in members)
            DuplicateMember(
                id: m.ref.id,
                title: m.ref.title,
                bytes: m.bytes,
                // The one currently open is never the suggested casualty, and
                // neither is the largest — the biggest is the most likely to
                // be the complete import.
                isOpen: m.ref.id == notebookId)
        ],
      ));
    }
    out.sort((a, b) => b.reclaimable.compareTo(a.reclaimable));
    return out;
  }

  /// Notebook files on disk that no registry entry — live or trashed — claims.
  ///
  /// Looks in this workspace and one level into each detected cloud folder
  /// (plus its `Openote` subfolder), which is where the app's own flows put
  /// things. Deliberately not a whole-disk scan.
  Future<List<OrphanFile>> findOrphanFiles() async {
    // **Silent while a reclaim holds the workspace** (v0.17 Step 7). This scan
    // marks an unclaimed workspace `.onote` `safeToDelete: true`, and treats a
    // `-wal`/`-shm` whose `.onote` is absent as an orphan — which is exactly
    // the state a migration creates for its own duration. Offering a person
    // their own half-migrated notebook as a leftover to delete is the one way
    // this feature could destroy a notebook, so it returns nothing at all
    // rather than something filtered: a filter has to be right about every
    // path, and "nothing" cannot be wrong.
    if (_repo.reclaimInProgress) return const [];
    final claimed = <String>{};
    for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks]) {
      claimed
        ..add(p.canonicalize(n.file))
        ..add(p.canonicalize(n.logDirPath));
    }

    final roots = <(String, bool)>[(_repo.workspaceDir.path, true)];
    for (final f in detectCloudFolders()) {
      roots
        ..add((f.path, false))
        ..add((p.join(f.path, 'Openote'), false));
    }

    final out = <OrphanFile>[];
    final seen = <String>{};
    for (final (root, isWorkspace) in roots) {
      final dir = Directory(root);
      if (!dir.existsSync()) continue;
      try {
        for (final e in dir.listSync(followLinks: false)) {
          final ext = p.extension(e.path).toLowerCase();
          final isLog = e is Directory && ext == '.onotebook';
          final isContainer = e is File && ext == '.onote';
          // A `-wal` or `-shm` whose database is gone. SQLite leaves both
          // behind if a container is deleted while they exist, and then
          // nothing ever looks at them again — the real workspace had a 32 KB
          // `-shm` and a `-wal` for a notebook that no longer exists. They are
          // only ever orphans when the `.onote` is absent; a live pair belongs
          // to a working database and deleting it would be destructive.
          final isStrayWal = e is File &&
              (ext == '.onote-wal' || ext == '.onote-shm') &&
              !File('${p.withoutExtension(e.path)}.onote').existsSync();
          if (!isLog && !isContainer && !isStrayWal) continue;
          final canon = p.canonicalize(e.path);
          if (claimed.contains(canon) || !seen.add(canon)) continue;
          out.add(OrphanFile(
            path: e.path,
            bytes:
                isLog ? await _dirBytes(Directory(e.path)) : _fileBytes(e.path),
            isLog: isLog,
            safeToDelete: isWorkspace,
          ));
        }
      } catch (_) {
        // An unreadable folder (offline placeholders, permissions) must not
        // break the scan of the others.
      }
    }
    out.sort((a, b) => b.bytes.compareTo(a.bytes));
    return out;
  }

  /// Delete orphans, and ONLY ones marked safe. Returns the bytes reclaimed.
  Future<int> deleteOrphans(Iterable<OrphanFile> files) async {
    var freed = 0;
    for (final f in files) {
      if (!f.safeToDelete) continue; // never a shared folder; see [OrphanFile]
      try {
        if (f.isLog) {
          Directory(f.path).deleteSync(recursive: true);
        } else {
          File(f.path).deleteSync();
        }
        freed += f.bytes;
      } catch (_) {/* locked or gone; report what actually went */}
    }
    return freed;
  }

  /// Videos and recordings in [nb] that nothing points at any more.
  ///
  /// **User-initiated, never automatic, and that is a rule rather than a
  /// preference.** The housekeeping note above states it: only work that is
  /// reversible in effect happens on its own, and deleting does not qualify —
  /// "the cost of being wrong is somebody's notes and the cost of asking is
  /// one click". So this is a button, next to the two that already reclaim
  /// space, and it shows what it found before anything goes.
  ///
  /// Refuses outright — reclaiming nothing and saying so — while the notebook
  /// is in any state where the container and the log do not yet agree about
  /// what exists:
  ///
  ///  * unsaved edits, where a block naming a video is in memory only;
  ///  * a sync in flight or an import owning the log, either of which is
  ///    actively rewriting the pages being scanned;
  ///  * another device's operations not yet written into the container
  ///    ([SyncRecorder.containerBehind]). This is the guard that matters
  ///    most: a video whose only reference is an op the container has not
  ///    been given is a video the scan would call unused.
  Future<VideoSweep> findUnusedVideos(String nb) async {
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    if (ref == null) return const VideoSweep();
    if (_dirty || _pulling || _importingNotebooks.contains(nb)) {
      return VideoSweep(refusal: strings.storageStillSaving);
    }
    final rec = await warmRecorder(nb);
    if (rec != null && rec.containerBehind.isNotEmpty) {
      return VideoSweep(refusal: strings.storageChangesArriving);
    }
    // The ten notable deletions are a garbage-collection root (source 3 in
    // [_volatileMediaText]) and they are read out of `_histories[nb]` — which
    // in a fresh session has simply not been loaded yet. `?? const {}` there
    // silently answered "no pins", so a pinned, recently-deleted video was
    // reported reclaimable, and "Put it back" afterwards would have restored
    // a block naming a file this sweep had already deleted. Load the real
    // pins before the sweep consults them — and if the history cannot be
    // loaded, refuse: sweeping with pins we could not read is sweeping with
    // pins we invented.
    if (syncLogEnabled && (_bareLog(nb)?.opsDir.existsSync() ?? false)) {
      NotebookHistory? history;
      try {
        history = await refreshHistory(nb);
      } catch (_) {
        history = null; // loading threw; refused below for the same reason
      }
      if (history == null) {
        return VideoSweep(refusal: strings.storageDeletionsUnreadable);
      }
    }
    return MediaGc.sweep(
      ref: ref,
      cannotRead: strings.storagePartUnreadable,
      containerText: () => _repo.everyStoredPageText(nb),
      liveText: () => _volatileMediaText(nb),
      // Our own log is the history of how this container got here, not a set
      // of live references — see `MediaGc._eliminateInFiles`. Every other
      // device's log is still read whole.
      ownDevice: rec?.device.id,
    );
  }

  /// Everything holding page content that is NOT in the container or the log.
  ///
  /// Each of these has been the whole of a video's existence at some moment:
  /// the undo stack is how an accidental delete is taken back, the clipboard
  /// survives switching notebook, [blocks] is the only copy during the save
  /// debounce, and a template saved by a build that still had page templates
  /// lives in the workspace rather than in any notebook at all — so it is a
  /// reference the container knows nothing about.
  Iterable<String> _volatileMediaText(String nb) sync* {
    if (notebookId == nb) {
      yield _snapshot().encode();
      for (final e in [..._undo, ..._redo]) {
        yield e is PageStep ? e.encode() : e as String;
      }
    }
    final clip = _blockClipboard;
    if (clip != null) yield clip;
    // **Page templates are gone, and this root is not.** Nothing writes the
    // setting any more (see the commit that removed them), but what is
    // already in the workspace was NOT deleted with the feature — a template
    // saved from a page with a video on it still names that video's file, and
    // collecting it would quietly hollow out the one copy of somebody's
    // recording. Reading it costs a map lookup on a path that already reads
    // several. Not scoped to one notebook: a template could be applied into
    // any of them.
    final t = _repo.getSetting('templates');
    if (t is Map) yield jsonEncode(t);
    // **The ten notable deletions are a garbage-collection root** (v0.17 plan,
    // Step 8a). `blob_refs` is rebuilt from CURRENT page content on every save
    // (`NotebookWriter.writePage`), so a deleted video's file becomes
    // collectable the moment the page saves — and "put it back" would then
    // return a page with a hole in it. Bounded and explicit at ten, where
    // `page_versions` pinned media by accident and for ever.
    final pinned = _histories[nb]?.pinnedNames ?? const <String>{};
    if (pinned.isNotEmpty) yield pinned.join('\n');
  }

  /// Delete the videos [files] names. Returns the bytes actually recovered.
  Future<int> deleteUnusedVideos(Iterable<UnusedVideo> files) async =>
      MediaGc.reclaim(files);

  int _fileBytes(String path) {
    try {
      final f = File(path);
      return f.existsSync() ? f.lengthSync() : 0;
    } catch (_) {
      return 0;
    }
  }

  /// [_dirBytes] without the await, for callers that are already synchronous.
  ///
  /// Only used by the duplicates scan, which walks a handful of directories in
  /// response to a click. The async version stays the default for anything
  /// that might touch a big tree while the user is typing.
  int _dirBytesSync(Directory dir) {
    if (!dir.existsSync()) return 0;
    var total = 0;
    try {
      for (final e in dir.listSync(recursive: true, followLinks: false)) {
        if (e is File) {
          try {
            total += e.lengthSync();
          } catch (_) {/* vanished mid-walk */}
        }
      }
    } catch (_) {/* unreadable; report what we counted */}
    return total;
  }

  Future<int> _dirBytes(Directory dir) async {
    if (!dir.existsSync()) return 0;
    var total = 0;
    try {
      await for (final e in dir.list(recursive: true, followLinks: false)) {
        if (e is File) {
          try {
            total += e.lengthSync();
          } catch (_) {/* vanished mid-walk */}
        }
      }
    } catch (_) {/* unreadable; report what we counted */}
    return total;
  }

  /// Blobs the log references but whose bytes are not yet in `blobs/`.
  ///
  /// Empty means a rebuild from the log could reconstruct this notebook's
  /// content in full, not merely its structure — the distinction that decides
  /// whether the container is safe to demote to a cache.
  /// **Forces a synchronous log replay** if no recorder is open — this is a
  /// diagnostic, not a paint-path read. Nothing that runs during a build may
  /// call it; see [_recorderFor].
  Set<String> syncMissingBlobs(String nb) =>
      _recorderFor(nb)?.missingBlobs() ?? const {};

  /// Materialise this notebook's blob bytes into `blobs/`, and wait for it.
  ///
  /// This is "prepare this notebook for sync", stated outright: it turns
  /// [SyncRecorder.materialiseBlobs] on whether or not the notebook looks
  /// shared, because asking for it *is* the intent. The automatic paths
  /// ([materialiseBlobsIfShared] and the recorder's own open) go through the
  /// same machinery without the override.
  Future<int> syncBackfillBlobs(String nb) async {
    final r = _recorderFor(nb);
    if (r == null) return 0;
    r.materialiseBlobs = true;
    return r.backfillBlobs(
      // Container-only, for the reason given in [_startBlobBackfill].
      index: _repo.blobIndex(nb),
      read: (h) => _repo.containerBlob(nb, h),
    );
  }

  /// Upsert a node and record it. Every tree mutation funnels through here.
  ///
  /// A read-only notebook gets [n] straight back, unwritten. Callers all
  /// re-read the tree from the container afterwards ([reloadNodes]), so the
  /// section or page they thought they added simply never appears — which is
  /// what "Openote is showing you this notebook without changing it" means.
  TreeNode _putNode(String nb, TreeNode n) {
    if (notebookIsReadOnly(nb)) return n;
    final saved = _repo.upsertNode(nb, n);
    _recorderFor(nb)?.node(saved);
    return saved;
  }

  // ── Import write path ────────────────────────────────────────────────
  //
  // Importers write in bulk, into a notebook that may not be the open one, and
  // outside the interactive edit path. They still go through here rather than
  // touching the repository, for the reason above. The `import` prefix marks
  // them as the bulk path — an interactive edit must never use them, because
  // they deliberately skip autosave, undo and selection handling.

  /// Create a node during import. Returns the stored node.
  TreeNode importNode(String nb, TreeNode n) => _putNode(nb, n);

  /// Write a page's blocks during import.
  void importPage(String nb, String pageId, List<Block> blocks, PageProps p) =>
      _writePage(nb, pageId, blocks, p);

  /// Write a whole page to the notebook and its history, for a page that is
  /// not being edited on screen: an import, a restore.
  ///
  /// **Ink goes to its stored shape here, as in [flushSave].** A page read
  /// with [readPage] has each stroke as its own block still pointing at the
  /// whole drawing, and written like that every one of them opens all of it.
  void _writePage(String nb, String pageId, List<Block> blocks, PageProps p) {
    final stored = InkStorage.persistAll(
        blocks, (bytes) => importBlob(nb, bytes, inkMimeType),
        inkVersion: _inkWriteVersion(nb));
    final rec = _recorderFor(nb);
    // The container copy this write replaces is the "before": the change
    // recorded is what this write did to it, never what the container lacks
    // that the replay holds (D1).
    final before = rec == null ? null : _storedSnapshot(nb, pageId);
    _repo.writePage(nb, pageId, stored, p);
    if (rec != null && before != null) {
      rec.recordEdit(before: before, after: PageSnapshot.of(pageId, stored, p));
    }
  }

  /// Store a blob during import (images pulled out of a `.one` file).
  String importBlob(String nb, Uint8List bytes, String mime) {
    final hash = _repo.putBlob(nb, bytes, mime);
    // **Deliberately does NOT say the bytes arrived.** It is the one write
    // that never rescues a placeholder, and the one that would cost most if
    // it tried: every local route stores the bytes BEFORE creating the block
    // that names them — a drop, a paste, the Insert menu and the OneNote
    // importer all do — so no view is ever waiting on one of these.
    //
    // And it runs in bulk. `flushSave` persists every ink stroke through here
    // on the debounce, and an import writes one per picture, so notifying
    // from here would fire a rebuild per blob — during a save, while someone
    // is drawing — and each rebuild would send every missing image back to
    // the disk. Exactly the storm `blobRevision` exists to avoid.
    // The op records only the hash, mime and size; the bytes are written to
    // `blobs/<sha256>` — content-addressed and immutable, so they need no merge
    // logic and can be fetched lazily (ADR-0006 §3). Putting megabytes of image
    // into an append-only log would make it unbounded and unreadable.
    _recorderFor(nb)?.blob(hash, mime, bytes.length, bytes);
    return hash;
  }

  /// Hard-delete a node during import — used to clear a partially seeded
  /// notebook before re-seeding it, never on user data.
  void importPurgeNode(String nb, String id) {
    _repo.purgeNode(nb, id);
    _recorderFor(nb)?.nodePurged(id);
  }

  /// The tree of any notebook, open or not.
  List<TreeNode> importNodes(String nb) => _repo.loadNodes(nb);

  /// Run [body] as ONE transaction. Import writes hundreds of pages; without
  /// this each would pay its own commit.
  T importBatch<T>(String nb, T Function() body) =>
      _repo.runInTransaction(nb, body);

  /// Create the notebook an import targets. Unlike [createNotebook] this does
  /// not switch to it or flush the current page: the importer builds the whole
  /// notebook first and only then calls [selectNotebook], which flushes. The
  /// asymmetry is deliberate — switching mid-import would show the user a
  /// half-built notebook — and it is safe only because of that later switch.
  Future<NotebookRef> importCreateNotebook(String title) =>
      _repo.createNotebook(title);

  /// Point a freshly imported notebook's own cross-references at itself.
  ///
  /// Returns how many pages were changed. Run once, after the whole import,
  /// for the reason in `onenote/graph_links.dart`: a link on the first page
  /// routinely points at the last one.
  ///
  /// Only pages that actually contain a `onenote:` link are read and written —
  /// on a real notebook that is a handful out of hundreds, and reading every
  /// page back to change nothing would cost more than the import did.
  int relinkImportedPages(String nb, Map<String, String> pageIdsByOneNoteId) {
    if (pageIdsByOneNoteId.isEmpty) return 0;
    var changed = 0;
    for (final pageId in pageIdsByOneNoteId.values) {
      final data = _repo.readPage(nb, pageId);
      var touched = false;
      final blocks = <Block>[];
      for (final b in data.blocks) {
        final text = b.content['text'] as String?;
        if (text == null || !hasOneNoteLink(text)) {
          blocks.add(b);
          continue;
        }
        final next = relinkMarkdown(text, pageIdsByOneNoteId);
        if (next == text) {
          blocks.add(b);
          continue;
        }
        touched = true;
        blocks.add(b..content['text'] = next);
      }
      if (!touched) continue;
      importPage(nb, pageId, blocks, data.props);
      changed++;
    }
    return changed;
  }

  /// Bring a notebook over from OneNote, over the internet.
  ///
  /// Starts a background job and returns immediately: the import writes a
  /// section at a time, so the notebook fills in on screen while the person
  /// carries on. Everything difficult lives in `onenote/` — this is the seam
  /// the UI presses, and it exists so a dialog never has to hold a Graph
  /// client or a token.
  /// Start bringing [notebook] in. Returns the job, or null when another
  /// import is still running. [queueIndex] and [queueTotal] say which of
  /// several ticked notebooks this is (`export/onenote_queue.dart`), for the
  /// card's title.
  Future<ImportJob?> importFromOneNoteCloud({
    required GraphAuth auth,
    required GraphNotebook notebook,
    int queueIndex = 0,
    int queueTotal = 1,
  }) async {
    final job = ImportJob.startFromCloud(this, notebook.name,
        (sink, onProgress, shouldCancel) async {
      final client = GraphClient(token: auth.accessToken, words: strings);
      try {
        return await importNotebookFromGraph(
          client: client,
          notebookId: notebook.id,
          sink: sink,
          onProgress: onProgress,
          shouldCancel: shouldCancel,
        );
      } finally {
        client.close();
      }
    }, graphNotebookId: notebook.id);
    job
      ?..queueIndex = queueIndex
      ..queueTotal = queueTotal;
    return job;
  }

  // ── An import that stopped before it finished ──────────────────────────

  String _unfinishedKey(String nb) => 'onenote.unfinished:$nb';

  /// What is left of an import that stopped early, or null.
  UnfinishedImport? unfinishedImportFor(String nb) =>
      UnfinishedImport.fromJson(_repo.getSetting(_unfinishedKey(nb)));

  /// Every notebook holding a half-finished import.
  ///
  /// Read at startup so a notebook that was mid-import when the app was closed
  /// still says so when it comes back — which is most of the point. An import
  /// interrupted by quitting is exactly the case somebody would otherwise
  /// never be told about.
  List<(String, UnfinishedImport)> unfinishedImports() => [
        for (final n in _repo.notebooks)
          if (unfinishedImportFor(n.id) case final u?) (n.id, u),
      ];

  void recordUnfinishedImport(String nb, UnfinishedImport u) {
    _repo.setSetting(_unfinishedKey(nb), u.toJson());
    notifyListeners();
  }

  /// Forget it. Called when the import finishes, and when somebody dismisses
  /// the reminder for good.
  void clearUnfinishedImport(String nb) {
    _repo.setSetting(_unfinishedKey(nb), null);
    notifyListeners();
  }

  /// **Finish an unfinished import without being asked, when it is safe to.**
  ///
  /// Four conditions, all of which have to hold, and each of which is there
  /// because the alternative is worse than not finishing at all:
  ///
  ///   * **Nobody stopped it.** [UnfinishedImport.mayRetryAt] refuses for ever
  ///     on a record somebody cancelled. An app that quietly restarts the
  ///     thing you just stopped is worse than one that forgets.
  ///   * **Long enough has passed.** An hour — see [kUnfinishedRetryAfter].
  ///     Trying again straight away is how a throttled account stays
  ///     throttled.
  ///   * **Nothing else is importing.** Two imports at once would halve each
  ///     other's speed and confuse every surface that reports on them.
  ///   * **There is still a sign-in.** Resuming must never pop a Microsoft
  ///     login window at somebody who is in the middle of writing; if the
  ///     credential has gone, the reminder stays and waits to be pressed.
  ///
  /// Returns the notebook it started on, or null if it did nothing — which is
  /// the ordinary case and is not a failure.
  Future<String?> maybeResumeUnfinishedImport({DateTime? now}) async {
    if (ImportJob.current != null && !ImportJob.current!.isFinished) {
      return null;
    }
    final at = now ?? DateTime.now();
    for (final (nb, u) in unfinishedImports()) {
      if (!u.mayRetryAt(at)) continue;
      final auth = GraphAuth(words: strings);
      if (!auth.hasStoredSignIn) continue;
      await resumeOneNoteImport(auth: auth, nb: nb);
      return nb;
    }
    return null;
  }

  /// Pick up where an unfinished import left off.
  ///
  /// Writes into the notebook that already exists rather than making another,
  /// and skips every page the earlier run wrote — so a page somebody has since
  /// edited is left exactly as they left it.
  Future<void> resumeOneNoteImport({
    required GraphAuth auth,
    required String nb,
  }) async {
    final u = unfinishedImportFor(nb);
    if (u == null) return;
    ImportJob.startFromCloud(this, u.notebookName,
        (sink, onProgress, shouldCancel) async {
      final client = GraphClient(token: auth.accessToken, words: strings);
      try {
        return await importNotebookFromGraph(
          client: client,
          notebookId: u.graphNotebookId,
          sink: sink,
          onProgress: onProgress,
          shouldCancel: shouldCancel,
          skipPageIds: u.donePageIds.toSet(),
          seedLinks: u.linkMap,
          // The notebook is the person's already; its sections are not a
          // starter to clear away (#58).
          purgeStarter: false,
        );
      } finally {
        client.close();
      }
    }, graphNotebookId: u.graphNotebookId, intoNotebook: nb, resuming: u);
  }

  /// Shared so toolbar/shortcuts can drive zoom (style guide §8.2).
  final canvas = CanvasController();

  /// RepaintBoundary key for whole-page capture (PDF export).
  final canvasKey = GlobalKey();

  // Workspace / navigation
  @override
  String? notebookId;

  List<TreeNode> _nodes = [];

  /// The current notebook's tree, ordered by position.
  @override
  List<TreeNode> get nodes => _nodes;
  set nodes(List<TreeNode> v) {
    _nodes = v;
    nodesRevision++;
  }

  /// Bumped whenever the tree changes shape *or* a node's rendered fields
  /// change. The navigator memoises its widget subtree on this, so typing in a
  /// page no longer rebuilds every section and page tile (§7a.6).
  @override
  int nodesRevision = 0;

  /// Call after mutating a [TreeNode] in place (rename, indent) — those don't
  /// replace the list, so the setter above wouldn't notice.
  void bumpNodes() => nodesRevision++;

  @override
  String? pageId;

  /// **Which page is open, as a value to carry across an `await`.**
  ///
  /// Anything that reads, picks or copies something slowly and then writes it
  /// into "the open page" took the page it started on for granted. Capture
  /// this before the first await and ask [stillOpen] before writing: the same
  /// notebook and the same page, by exact id.
  ({String? notebook, String? page}) get openKey =>
      (notebook: notebookId, page: pageId);

  /// Whether the page [key] named is still the open one.
  bool stillOpen(({String? notebook, String? page}) key) =>
      key.page != null && key == openKey;

  /// The notebook [pageId] was opened in, set by [selectPage]. A save of the
  /// open page is only ever written there: `notebookId` can change under a
  /// page that has not been replaced yet. Null where something set [pageId]
  /// itself (a test), which keeps the old behaviour.
  String? _openPageNotebookId;
  final Set<String> collapsedGroups = {};

  // Navigator (§7b, two-column): the focused section fills the pages pane.
  @override
  String? activeSectionId;

  TreeNode? get activeSection => node(activeSectionId);

  // ── Navigator layout state ──────────────────────────────────────────
  //
  // Two independent widths rather than one split: sections and pages are
  // separate columns now (the OneNote shape), so each keeps its own size and
  // neither steals from the other when resized.

  double navSectionsW = 136; // sections column, px; fits the headings
  double navPagesW = 168; // pages column, px
  bool navCollapsed = false; // the whole navigator as a 44px rail

  /// **The sections column alone, folded away.**
  ///
  /// The owner: *"i want to be able to colapse the section bar to provide
  /// extra space"*. [navCollapsed] already folds the WHOLE navigator to a
  /// 44px rail, which is a different thing: it takes the page list with it,
  /// and the page list is what you are reading while you write. This takes
  /// only the column you are not looking at, and the navigator keeps the
  /// width it no longer spends on it — which is where the extra space comes
  /// from.
  bool navSectionsCollapsed = false;

  /// The Home surface (favourites + recents) shown in the pages pane.
  /// Transient by design: selecting any page returns the pane to that page's
  /// section, so Home behaves like a springboard rather than a place you can
  /// get stuck in. Deliberately a BOOLEAN beside a real [activeSectionId], not
  /// a sentinel section id — every consumer of activeSectionId (study scoping,
  /// exam plans, deck counts) stays correct with zero special-casing.
  bool navHome = false;

  /// Bumped when navigator-only state changes that nothing else observes —
  /// favourites, collapse toggles, Home. The navigator memo in AppShell keys
  /// on it; leaving one of these out is how a stale (not broken, just frozen)
  /// navigator ships.
  int navRevision = 0;

  void setNavSectionsW(double v) {
    navSectionsW = v.clamp(96, 220);
    _repo.setSetting('navSectionsW', navSectionsW);
    notifyListeners();
  }

  void setNavPagesW(double v) {
    navPagesW = v.clamp(140, 320);
    _repo.setSetting('navPagesW', navPagesW);
    notifyListeners();
  }

  void toggleNavCollapsed() {
    navCollapsed = !navCollapsed;
    _repo.setSetting('navCollapsed', navCollapsed);
    notifyListeners();
  }

  void toggleNavSectionsCollapsed() {
    navSectionsCollapsed = !navSectionsCollapsed;
    _repo.setSetting('navSectionsCollapsed', navSectionsCollapsed);
    // The navigator memo keys on this; without it the column folds away and
    // the pane it left behind keeps yesterday's width until something else
    // happens to rebuild it.
    navRevision++;
    notifyListeners();
  }

  void openHome() {
    navHome = true;
    navRevision++;
    notifyListeners();
  }

  /// Which page each section was last on, so browsing sections never loses
  /// your place. Keys are '<notebookId>:<sectionId>' because settings are
  /// workspace-scoped (same reasoning as favourites).
  final Map<String, String> _sectionLastPage = {};

  void _rememberSectionPage(String sectionId, String pageId) {
    _sectionLastPage['$notebookId:$sectionId'] = pageId;
    _repo.setSetting('sectionLastPage', _sectionLastPage);
  }

  /// A section's pages, in navigator order.
  ///
  /// One query rather than the same `where` written out at each call site — it
  /// was open-coded in three places, and "the pages of a section, in the order
  /// the navigator shows them" is exactly the thing a section-wide export or
  /// sort has to agree with the navigator about.
  List<TreeNode> pagesOf(String sectionId) => [
        for (final n in nodes)
          if (n.kind == NodeKind.page && n.parentId == sectionId) n
      ];

  /// Focus a section (the pages pane shows its pages). When the current page
  /// isn't inside the section, return to the page you were last on THERE —
  /// falling back to the first page only for a section never visited.
  ///
  /// The remembered page is what makes flicking between sections
  /// non-destructive: jumping to the *first* page every time meant merely
  /// looking at another section threw away your place in it, which OneNote
  /// gets right and users notice immediately.
  /// Awaitable, because `selectPage` only commits `pageId` after an awaited
  /// flush — fire-and-forget here let two quick section clicks interleave
  /// their page loads and land on the loser's page.
  Future<void> activateSection(String id) async {
    navHome = false;
    activeSectionId = id;
    final cur = node(pageId);
    if (cur == null || cur.parentId != id) {
      final remembered = node(_sectionLastPage['$notebookId:$id']);
      final target = (remembered != null && remembered.parentId == id)
          ? remembered
          : pagesOf(id).firstOrNull;
      if (target != null) {
        await selectPage(target.id); // sets activeSectionId + notifies
        return;
      }
    }
    notifyListeners();
  }

  // Page content
  @override
  List<Block> blocks = [];
  PageProps pageProps = PageProps();

  /// **The open page as the editor last received it** (sync-core-rework.md
  /// D1, D3): what it loaded, or what its last recorded save wrote. A save
  /// records the difference between this and [blocks], so only what the user
  /// changed reaches the log, whatever other devices have done to the page
  /// meanwhile. Null with no page open.
  @visibleForTesting
  PageSnapshot? editorBase;

  /// The ink blob layout notebook [nb] may write: version 2 (per-stroke
  /// fields) only once every device that writes to it reads it, else 1.
  /// Without a log there is no other device, but nothing to gain either.
  int _inkWriteVersion(String nb) => _recorderFor(nb)?.inkWriteVersion ?? 1;

  /// The open page as a save writes it: ink persisted to its blob, and a
  /// detached copy, so the engine and the recorder see the same revision even
  /// if the user edits mutable blocks while the engine's future is pending.
  ({List<Block> blocks, PageProps props}) _storedForm(String nb, String id) {
    final persisted = InkStorage.persistAll(
        blocks, (bytes) => importBlob(nb, bytes, inkMimeType),
        inkVersion: _inkWriteVersion(nb));
    final snapshot = jsonDecode(pageMirrorJson(id, persisted, pageProps))
        as Map<String, dynamic>;
    return (
      blocks: [
        for (final b in snapshot['blocks'] as List)
          Block.fromJson(b as Map<String, dynamic>)
      ],
      props: PageProps.fromJson(snapshot['page'] as Map<String, dynamic>),
    );
  }

  /// The pull's step 1 for the open page: record the editor's unsaved edits
  /// now, synchronously, against what it was given. True when there was
  /// nothing to record or it was recorded; false leaves the page to the save.
  bool _recordOpenPageNow(String nb, SyncRecorder r) {
    final id = pageId;
    if (!_dirty || id == null || notebookIsReadOnly(nb)) return true;
    try {
      final revision = _saveRevision;
      final stored = _storedForm(nb, id);
      final base = editorBase;
      r.recordEdit(
          before: (base != null && base.pageId == id)
              ? base
              : _storedSnapshot(nb, id),
          after: PageSnapshot.of(id, stored.blocks, stored.props));
      // The page is written from the replay next, which now holds the edit.
      _dirty = _saveRevision != revision;
      return true;
    } catch (e) {
      // stays-english: a note for the log and Details, not a message
      _noteLogProblem('recording the open page before a pull failed', e);
      return false;
    }
  }

  /// The container's copy of a page, in the stored shape, as a snapshot.
  PageSnapshot _storedSnapshot(String nb, String pid) {
    final d = _repo.readPageStored(nb, pid);
    return PageSnapshot.of(pid, d.blocks, d.props);
  }

  /// Hand the editor a page read from the container, with its [editorBase].
  void _receivePage(String pid, PageData data) {
    blocks = data.blocks;
    pageProps = data.props;
    editorBase = PageSnapshot.of(pid, data.stored, data.props);
    _parkedRemote.clear();
    keptDeletedBoxId = null;
  }

  /// **A box another device deleted while it was being typed in here**, kept
  /// (owner, 4 December: say so). The status bar says it while the person is
  /// still in that box; leaving the box ends it.
  String? keptDeletedBoxId;

  /// **Another device's copy of the open page, taken in place**
  /// (sync-core-rework.md D5). What the pull does instead of [_receivePage] and
  /// `docRevision++`, which rebuilt every block and lost the caret.
  ///
  /// The pull recorded this editor's unsaved edits first, so [data] already
  /// holds them: taking it loses nothing, except where a widget keeps state
  /// outside its block. Those blocks are held ([_holdsRemote]) and their copy
  /// parked until the gesture ends ([_releaseHeldRemote]).
  void _applyRemote(String pid, PageData data) {
    final nb = notebookId;
    final was = _pageTexts();
    final r = reconcileBlocks(
      current: blocks,
      incoming: data.blocks,
      held: _holdsRemote,
      // Being edited here: kept, and re-added by the next save, rather than
      // taken from under the person typing in it.
      keepWhenRemoved: (b) => b.id == editingBlockId,
      taken: _showTaken,
    );
    blocks = r.blocks;
    pageProps = data.props;
    var base = PageSnapshot.of(pid, data.stored, data.props);
    final entries = <String, String?>{for (final id in r.kept) id: null};
    if (r.parked.isNotEmpty && nb != null) {
      // The base of a held block is the editor's own copy: exactly what the
      // pull just recorded, so the next save records only newer typing.
      final stored = _storedForm(nb, pid).blocks;
      final storedIncoming = {for (final b in data.stored) b.id: b};
      for (final e in r.parked.entries) {
        final mine = stored.firstWhere((b) => b.id == e.key);
        final theirs = storedIncoming[e.key]!;
        entries[e.key] = canonicalJson(mine.toJson());
        _parkedRemote[e.key] = (
          base: canonicalJson(blockById(e.key)!.toJson()),
          incoming: e.value,
          incomingStored: canonicalJson(theirs.toJson()),
        );
      }
    }
    if (entries.isNotEmpty) base = base.withBlocks(entries);
    editorBase = base;
    for (final id in r.changed) {
      _remoteRevisions[id] = remoteRevisionOf(id) + 1;
    }
    if (r.removed.isNotEmpty) {
      selectedIds.removeAll(r.removed);
      if (r.removed.contains(selectedBlockId)) {
        selectedBlockId = selectedIds.firstOrNull;
      }
      if (r.removed.contains(lastEditedBlockId)) lastEditedBlockId = null;
    }
    if (r.kept.isNotEmpty) {
      // stays-english: a note for the log, not a message
      debugPrint('[openote/sync] kept ${r.kept.length} box(es) removed on '
          'another device while being edited here; the next save puts them '
          'back');
      keptDeletedBoxId = r.kept.first;
      markDirty();
    }
    _rebaseSteps(was);
    contentRevision++;
    notifyListeners();
  }

  /// The open text box shows a block just taken in place, caret kept.
  void _showTaken(Block b) {
    final ed = activeEditor;
    final session = activeSession;
    if (ed == null || session == null || _activeWrite != null) return;
    if (!identical(ed.block, b) && ed.block.id != b.id) return;
    final text = b.content[ed.contentKey];
    if (text is String) session.takeRemoteText(text);
  }

  /// Another device's copies of blocks held back while a gesture holds them:
  /// the editor's copy when it was held (the merge base), the incoming copy,
  /// and that copy in the stored shape (the editor base once it is taken).
  final Map<String, ({String base, Block incoming, String incomingStored})>
      _parkedRemote = {};

  /// The block whose resize handle is being dragged, if any.
  String? resizingBlockId;
  void setResizing(String? id) {
    if (resizingBlockId == id) return;
    resizingBlockId = id;
    if (id == null) _releaseHeldRemote();
  }

  /// **Whether [b] keeps state outside the block just now**, so another
  /// device's copy must wait (D5): it is being dragged or resized, or edited
  /// by anything but a text box that can take the change in place (an IME
  /// composition, a table cell or inline maths inside it, an equation, a
  /// code cell, a card side).
  bool _holdsRemote(Block b) {
    if (draggingBlock && _carried.contains(b.id)) return true;
    if (resizingBlockId == b.id) return true;
    if (editingBlockId != b.id) return false;
    final ed = activeEditor, session = activeSession;
    final inPlace = ed != null &&
        session != null &&
        _activeWrite == null &&
        ed.block.id == b.id &&
        session.canTakeRemote;
    return !inPlace;
  }

  /// **Take the parked copies whose gesture has ended.** Called on explicit
  /// events only (the editor's text or caret changing, which is how a
  /// composition ends; selection; drag end; resize end), never on a timer.
  ///
  /// Each is merged (base: the editor's copy when it was held; mine: the
  /// editor's copy now; theirs: the incoming one), so typing done meanwhile is
  /// kept. The editor base then moves to the incoming copy, and the page is
  /// dirty when the merge differs from it, so the save records that typing.
  void _releaseHeldRemote() {
    if (_parkedRemote.isEmpty) return;
    // The page before the first copy is taken, for the undo steps. Encoded
    // only once something is taken: this runs on every keystroke while a
    // copy waits.
    _PageTexts? was;
    var any = false;
    for (final id in _parkedRemote.keys.toList()) {
      final b = blockById(id);
      if (b == null) {
        _parkedRemote.remove(id);
        continue;
      }
      if (_holdsRemote(b)) continue;
      if (!any) was = _pageTexts();
      final p = _parkedRemote.remove(id)!;
      final theirs = p.incoming.toJson();
      final merged = (mergeJson(jsonDecode(p.base), b.toJson(), theirs) as Map)
          .cast<String, dynamic>();
      final next = Block.fromJson(merged);
      if (b.takeFrom(next)) {
        _showTaken(b);
      } else {
        blocks = [for (final o in blocks) o.id == id ? next : o];
      }
      final base = editorBase;
      if (base != null) {
        editorBase = base.withBlocks({id: p.incomingStored});
      }
      _remoteRevisions[id] = remoteRevisionOf(id) + 1;
      if (canonicalJson(merged) != canonicalJson(theirs)) _dirty = true;
      any = true;
    }
    if (!any) return;
    _rebaseSteps(was);
    contentRevision++;
    if (_dirty) {
      markDirty();
    } else {
      notifyListeners();
    }
  }

  /// The block with this id on the open page, or null.
  ///
  /// Anything holding a `Block` across frames is holding a stale one the
  /// moment an undo or a sync pull rebuilds the page from JSON, so the things
  /// that outlive a build — an inline atom's write path, for one — look the
  /// block up by id instead of capturing it.
  Block? blockById(String id) {
    for (final b in blocks) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// **Where a cut table's payload waits to be pasted.**
  ///
  /// Cutting an atom's reference takes the text and leaves the payload
  /// behind; pasting it somewhere else arrives with nothing but an id. So a
  /// payload whose reference has gone is remembered here for the rest of the
  /// session, and any reference that turns up without one is filled in from
  /// it. Without this, cut-and-paste of a table would paste an empty box —
  /// the one outcome a table must never have.
  ///
  /// Bounded, and lost when the app closes: this is a clipboard, not storage.
  /// The payload it holds is a copy of one that was already written to disk,
  /// so nothing here is the only copy of anything.
  final Map<String, InlineAtom> _atomMorgue = {};

  void rememberAtom(InlineAtom atom) {
    // The oldest go first, never the lot: a paste hands every object it
    // carries through here at once, and clearing the store part-way through
    // would drop the ones handed in before the clear.
    _atomMorgue.remove(atom.id);
    while (_atomMorgue.length >= 1024) {
      _atomMorgue.remove(_atomMorgue.keys.first);
    }
    _atomMorgue[atom.id] = atom;
  }

  /// The payload for [id], for a reference that turned up without one.
  ///
  /// Two places to look, and both are needed:
  ///
  /// * what was CUT — a payload left behind when its reference was taken away;
  /// * what is still on the PAGE — because copy-and-paste leaves the original
  ///   exactly where it was, so nothing was ever cut and the morgue is empty.
  ///   Without this, copying a table and pasting it two lines down gave a
  ///   reference to nothing.
  ///
  /// The same id then appears in two blocks, which is harmless: a payload is
  /// stored per block, so the two copies are separate tables from the moment
  /// either is edited.
  ///
  /// **Inside cards too.** A card keeps its own objects (a table, a code
  /// block), so a table copied out of a card's side and pasted into a
  /// paragraph, or the other way, is found wherever it came from: an object
  /// is the same thing in either place.
  InlineAtom? recallAtom(String id) {
    final kept = _atomMorgue[id];
    if (kept != null) return kept;
    for (final b in blocks) {
      final top = InlineAtom.allIn(b.content);
      final found = top[id];
      if (found != null) return found;
      for (final a in top.values) {
        if (a.type != 'card') continue;
        final inner = InlineAtom.allIn(a.content)[id];
        if (inner != null) return inner;
      }
    }
    return null;
  }

  /// The cell a click landed in, on a table that was being read rather than
  /// edited. Consumed once by the table as it opens, so the caret lands where
  /// the pointer was instead of the box opening and waiting to be clicked a
  /// second time.
  ({String blockId, String atomId, int row, int col})? pendingAtomCell;

  ({int row, int col})? takePendingAtomCell(String blockId, String atomId) {
    final p = pendingAtomCell;
    if (p == null || p.blockId != blockId || p.atomId != atomId) return null;
    pendingAtomCell = null;
    return (row: p.row, col: p.col);
  }

  /// **A card to open for writing as its box opens**, consumed once by the
  /// card as it mounts in the box's editor. Set by the pencil on a card whose
  /// box is only being read (so one press opens the box AND the card, the same
  /// as a card in an open box), by Insert ▸ Flashcard, and by an undo made
  /// while a card was being written (which rebuilds the box).
  ({String blockId, String atomId, bool back})? pendingCardWrite;

  /// The card being written right now, kept up to date by the card's writer,
  /// so an undo can open it again. Null when no card is being written.
  ({String blockId, String atomId})? cardBeingWritten;

  /// True when [pendingCardWrite] names this card; consumes it. The side to
  /// open on, or null.
  bool? takePendingCardWrite(String blockId, String atomId) {
    final p = pendingCardWrite;
    if (p == null || p.blockId != blockId || p.atomId != atomId) return null;
    pendingCardWrite = null;
    return p.back;
  }

  /// Open the card [atomId] in [blockId] for writing, opening the box too.
  void writeCard(String blockId, String atomId, {bool back = false}) {
    pendingCardWrite = (blockId: blockId, atomId: atomId, back: back);
    select(blockId, edit: true);
  }

  // Selection (CANVAS-7: single + multi)
  final Set<String> selectedIds = {};
  String? selectedBlockId; // primary (gets handles/chrome)
  String? editingBlockId;

  /// **The last box somebody was actually writing in**, which outlives the
  /// caret leaving it.
  ///
  /// [editingBlockId] is null the moment focus goes anywhere else — a
  /// toolbar button, the ribbon — which is exactly when something needs to
  /// know where the work was. See `insertAnchor`: the owner asked for a new
  /// block to land *"where the cursor is or below the last edited text box"*,
  /// and by the time the Insert button has been pressed the cursor is on the
  /// Insert button.
  ///
  /// Cleared with the page, since a block id from another page names nothing
  /// here.
  String? lastEditedBlockId;

  /// Where a new block should go when nobody said: just below [b], lined up
  /// with its left edge.
  ///
  /// The gap is the same 12px the align guides settle to, so a block put here
  /// looks placed rather than dropped.
  Offset belowBlock(Block b) => Offset(b.x, blockRect(b).bottom + 12);

  /// The block a new one should be placed under, or null to fall back to the
  /// middle of the view. Never names a block on another page: [blockById]
  /// only looks at the open one.
  Block? get insertNeighbour =>
      blockById(editingBlockId ?? selectedBlockId ?? lastEditedBlockId ?? '');

  /// The block a click just created — or opened — with nothing in it and
  /// nothing typed since: OneNote-style, a caret is live and ready to type,
  /// but the box's own chrome (border, move bar, resize handles) stays
  /// hidden until the first keystroke, and arrow keys slide the box itself
  /// around the page instead of moving a caret through content that
  /// doesn't exist yet. Set at the CLICK that opens the block
  /// (`BlockView._tap` / `PageCanvas._createTextAt`), before `select()`
  /// notifies, so the very first build already sees it; cleared on the
  /// first edit, or when editing ends.
  String? pendingEmptyBlockId;

  /// The shape or arrow being written in by typing over it: the arrow keys
  /// still draw the diagram and do not move the caret, as in a spreadsheet's
  /// cell. Enter, or a click in the words, goes into them and ends it.
  String? flowThroughId;

  /// Where an arrow being joined by keyboard comes from, and the shape it
  /// would go to if Enter were pressed now.
  final flowJoin = ValueNotifier<({String from, String to})?>(null);

  /// How far Shift with the arrow keys has gone through the looks of what is
  /// chosen, for the strips that show it. Null when none are showing.
  final lookKeys = ValueNotifier<LookKeys?>(null);

  /// Move the selected block(s) by a step in one direction — the canvas's
  /// own Ctrl+arrow nudge, reused so a [pendingEmptyBlockId] block's PLAIN
  /// arrow keys slide it around the page (there is no content yet for
  /// Ctrl to distinguish "move" from). Wired once by AppShell; returns
  /// false when there is nothing selected to move.
  bool Function(double dx, double dy, {required bool fine})? navigateNudge;

  /// Bumped when block content changes from OUTSIDE its own editor widgets
  /// (undo/redo, page load) so views rebuild from model state. Every block
  /// widget is keyed by it, so a bump rebuilds them all: another device's
  /// change does NOT bump it (see [contentRevision] and [_applyRemote]).
  @override
  int get docRevision => _docRevision;
  set docRevision(int v) {
    _docRevision = v;
    contentRevision++;
  }

  int _docRevision = 0;

  /// **Bumped whenever the open page's content may have changed from outside
  /// its editors**: every [docRevision] bump, and another device's change
  /// taken in place (sync-core-rework.md D5), which leaves [docRevision]
  /// alone so nobody's caret is lost. Caches of what the page holds key on
  /// this, not on [docRevision].
  @override
  int contentRevision = 0;

  /// How many times another device's change has been taken into each block
  /// in place. Part of the canvas's decoded-stroke key: the other device's
  /// ink op need not move `updatedAt` here, and moving it locally would be
  /// recorded as an edit nobody made.
  int remoteRevisionOf(String blockId) => _remoteRevisions[blockId] ?? 0;
  final Map<String, int> _remoteRevisions = {};

  /// Measured render sizes of auto-height blocks (runtime only; used for
  /// culling, marquee hit-testing, and content bounds).
  final Map<String, Size> renderSizes = {};

  /// **A two-finger pinch is under way, so blocks stand down.**
  ///
  /// A finger dragged over a box pans the page (v1.0.2 bug 8) and the box's
  /// own `Listener` does that panning, because the box claimed the pointer
  /// and the canvas never sees it. With a second finger down that is a second
  /// navigation fighting the pinch — one finger panning at screen speed while
  /// the other zooms — which is the owner's *"it getting confused with
  /// multiple inputs and just registering one or the other as it jumps all
  /// over the place"*.
  ///
  /// Set by `PageCanvas` for the life of the gesture. Not a notifier: it is
  /// read inside a pointer handler that is already running, and a rebuild per
  /// finger-down would be a cost with nothing to show.
  bool pinching = false;

  /// Pointer ids claimed by block widgets this gesture, so the canvas-level
  /// handler ignores them (see BlockView / PageCanvas).
  final Set<int> claimedPointers = {};

  // Canvas settings
  Tool tool = Tool.select;
  bool snapToGrid = true; // on by default; the grid only shows while dragging

  /// Held down mid-drag to invert [snapToGrid] for THIS drag only.
  ///
  /// "if im in grid mode, holding down ctrl while moving puts that one in free
  /// form and leaves the rest in their grid pattern, but as soon as i release
  /// it it goes back to grid, and vice versa."
  ///
  /// Set by the canvas from the live keyboard on every pointer move, so a
  /// modifier pressed or released PART WAY through a drag takes effect
  /// immediately rather than at the moment the drag began. It is deliberately
  /// a plain flag rather than a keyboard read in here: the state layer has no
  /// business knowing about hardware, and a settable flag is what makes the
  /// behaviour testable without simulating key events.
  bool snapOverride = false;

  /// Whether placement snaps right now — the mode plus any live override.
  /// Every drag-time decision reads THIS, never [snapToGrid] directly.
  bool get effectiveSnap => snapOverride ? !snapToGrid : snapToGrid;
  /// **The pen's colour, stored as the colour and not as a place in a list.**
  ///
  /// It was an index into a fixed palette, which is exactly why there was no
  /// way to add a colour: `2` means nothing without the list it counts into,
  /// and a list somebody can extend makes every stored index a guess. A hex
  /// string means the same thing wherever it is read, which is what lets the
  /// swatches, the full picker and the eyedropper all set the same field.
  ///
  /// `auto` is a real value, not a missing one: it is the default ink, which
  /// resolves when it is DRAWN — dark on a light page, light on a dark one,
  /// and dark again over a picture that brings its own background. See
  /// `InkPainter.autoFor`.
  String penInk = 'auto';

  /// The highlighter keeps its own, because they are not interchangeable: a
  /// highlighter colour used as ink is unreadable and ink used as a
  /// highlighter is a blackout.
  String highlighterInk = '#F7E27A';

  /// What the tool in hand will draw with.
  String get inkColor => tool == Tool.highlighter ? highlighterInk : penInk;

  void setInkColor(String hex) {
    if (tool == Tool.highlighter) {
      highlighterInk = hex;
    } else {
      penInk = hex;
    }
    notifyListeners();
  }

  double penSize = 2.5;

  /// True while the pen's button is held and the app can see it.
  ///
  /// On [AppState] rather than inside the canvas so the toolbar can SAY so.
  /// The owner's report was that the button did nothing, and "nothing" covers
  /// two very different faults — the app not seeing the button, and the app
  /// seeing it and not acting. The eraser lighting up while the button is
  /// down tells those apart without anybody reading a log.
  bool penErasing = false;

  void setPenErasing(bool v) {
    if (penErasing == v) return;
    penErasing = v;
    notifyListeners();
  }

  /// **The shape the pen draws instead of following the hand**, or null for
  /// freehand — which is what it is nearly all of the time.
  ///
  /// Issue #10: *"Drawing diagrams with a mouse is really difficult without
  /// the simple shapes."* Nearly everyone using Openote is on a school laptop
  /// with a trackpad rather than a tablet with a stylus, so a straight line is
  /// not a nicety for them; it is the difference between a diagram and a mess.
  ///
  /// **A modifier on the pen, not a tool of its own.** The owner: *"all i want
  /// is to be able to draw diagrams and what not with the pen."* Drawn that
  /// way it keeps the colour, the size, the highlighter and the eraser exactly
  /// as they are — a shape is a stroke, so everything that already understands
  /// ink understands shapes without being told they exist. A sixth entry in
  /// [Tool] would instead have meant a new case anywhere a tool is compared,
  /// and a pen whose colour swatches vanished when you picked a rectangle.
  ///
  /// Not persisted. Shapes are for a diagram, not for a way of working, and
  /// finding the pen still stuck on Rectangle tomorrow morning would read as a
  /// fault rather than as a memory.
  InkShape? inkShape;

  void setInkShape(InkShape? s) {
    if (inkShape == s) return;
    inkShape = s;
    // Choosing a shape is choosing to draw, the way taking a colour off the
    // page is: without this, picking Rectangle while the select tool is in
    // hand puts a control on screen that does nothing until you also find the
    // pen. Chosen rather than automatic, so reaching for the mouse does not
    // undo it (see [toolWasAutomatic]).
    if (s != null && tool != Tool.pen && tool != Tool.highlighter) {
      setTool(Tool.pen);
    }
    notifyListeners();
  }

  /// True while the next click on the page picks a colour off it rather than
  /// doing what it usually would.
  bool pickingInkColor = false;

  void setPickingInkColor(bool v) {
    if (pickingInkColor == v) return;
    pickingInkColor = v;
    notifyListeners();
  }

  // ── Tags (TEXT-5) ────────────────────────────────────────────────────

  /// Apply or remove [kind] on the line the caret is in, for the block being
  /// edited (or the selected one).
  ///
  /// Toggling is per (line, kind): applying the same tag to the same line
  /// removes it, which is what a toolbar button that shows its own state has
  /// to do.
  void toggleTagOnSelection(TagKind kind, {int? line}) {
    final b = blocks
        .where((x) => x.id == (editingBlockId ?? selectedBlockId))
        .firstOrNull;
    if (b == null || b.type != BlockType.text) return;
    // A tag belongs to a LINE of the box's own text. With the caret in a
    // card's side the line would be the side's, written onto the box as if it
    // were the box's: a card side takes no tags.
    if (writingInCard) return;
    final idx = line ?? _caretLine(b);
    pushUndo();
    // Only the first match goes: tags this version cannot read stay as stored.
    var removed = false;
    final had = NoteTag.updateWhere(b.content, (t) {
      if (removed) return false;
      return removed = t.line == idx && t.kind == kind && t.rawKind == null;
    }, (_) => null);
    if (!had) {
      NoteTag.append(
          b.content,
          NoteTag(
              kind: kind,
              line: idx,
              checked: kind == TagKind.todo ? false : null));
    }
    updateBlock(b);
    // **No `docRevision++`.** Every block widget is keyed by it, so bumping it
    // threw the text box away and built a new one — with a fresh controller,
    // an invalid selection, and the caret at the very END of the paragraph.
    // A person who pressed Ctrl+1 mid-sentence to mark the line asked for a
    // tag, not to be moved. The same fix, for the same reason, as the
    // degrees/radians button above; a tag lives in `content['tags']`, not in
    // the text, so a plain notify redraws the gutter marker.
    notifyListeners();
  }

  /// Flip a to-do tag's completion.
  void setTagChecked(String blockId, int line, bool checked) {
    final b = blocks.where((x) => x.id == blockId).firstOrNull;
    if (b == null) return;
    pushUndo();
    NoteTag.updateWhere(b.content, (t) => t.line == line && t.kind == TagKind.todo,
        (t) => t.copyWith(checked: checked));
    updateBlock(b);
    docRevision++;
    notifyListeners();
  }

  /// Change one tag, on any page of the open notebook.
  ///
  /// **Not open-page-only, and that is the point.** The planner lists tasks
  /// from the whole notebook, so ticking one or re-dating it must not depend on
  /// which page happens to be loaded. Routing it through `selectPage` instead
  /// was the first attempt and it is worse twice over: it yanks the reader to
  /// another page for a checkbox, and — because `selectPage` reloads the block
  /// list from storage — an edit made in the same turn is thrown away by the
  /// load that follows it.
  ///
  /// [change] is given the matching tag and returns its replacement, so the
  /// caller says *what* changes and this says *where*. Returns whether anything
  /// did.
  bool _updateTag(String pageId_, String blockId, int line, TagKind kind,
      NoteTag Function(NoteTag) change,
      {Object? kindKey}) {
    final nb = notebookId;
    if (nb == null) return false;

    // [kindKey] tells two unrecognised kinds on one line apart, which [kind]
    // (both `custom`) cannot. Without it the first match is the only one.
    bool test(NoteTag t) =>
        t.line == line &&
        t.kind == kind &&
        (kindKey == null || t.kindKey == kindKey);

    if (pageId_ == pageId) {
      final b = blocks.where((x) => x.id == blockId).firstOrNull;
      if (b == null) return false;
      if (!NoteTag.listFrom(b.content).any(test)) return false;
      pushUndo();
      NoteTag.updateWhere(b.content, test, change);
      updateBlock(b);
      docRevision++;
      notifyListeners();
      return true;
    }

    // A closed page: read it, change it, write it back through the bulk path —
    // the same route `repairWholeNotebook` takes. No undo entry, because undo
    // is scoped to the open page and pushing one here would make Ctrl+Z restore
    // a page the user is not looking at.
    final data = readPage(pageId_);
    final b = data.blocks.where((x) => x.id == blockId).firstOrNull;
    if (b == null) return false;
    if (!NoteTag.updateWhere(b.content, test, change)) return false;
    importBatch(nb, () => importPage(nb, pageId_, data.blocks, data.props));
    docRevision++;
    notifyListeners();
    return true;
  }

  /// Give a tag a due day, or (with null) take it away (v0.5 stage 2).
  @override
  bool setTagDue(String blockId, int line, TagKind kind, DateTime? day,
          {String? pageId, Object? kindKey}) =>
      _updateTag(pageId ?? this.pageId ?? '', blockId, line, kind,
          (t) => t.withDue(day),
          kindKey: kindKey);

  /// Tick a to-do off, wherever in the notebook it lives.
  bool setTagCheckedOn(
          String pageId_, String blockId, int line, bool checked) =>
      _updateTag(pageId_, blockId, line, TagKind.todo,
          (t) => t.copyWith(checked: checked));

  /// Tags on the caret's line, so the toolbar can show which are active.
  Set<TagKind> tagsAtCaret() {
    final b = blocks
        .where((x) => x.id == (editingBlockId ?? selectedBlockId))
        .firstOrNull;
    if (b == null || b.type != BlockType.text) return const {};
    final idx = _caretLine(b);
    return {
      for (final t in NoteTag.listFrom(b.content))
        if (t.line == idx) t.kind
    };
  }

  /// The text block a tag action applies to: the one being edited, else the
  /// one selected. Public because the tag menu needs to ask what is under the
  /// caret before it can offer to change it — the same block [tagsAtCaret]
  /// already answers about.
  Block? caretBlock() {
    final b = blocks
        .where((x) => x.id == (editingBlockId ?? selectedBlockId))
        .firstOrNull;
    return b != null && b.type == BlockType.text ? b : null;
  }

  /// Which line of [caretBlock] the caret is on. 0 when nothing is being
  /// edited, matching where a tag would land.
  int caretLineIndex() {
    final b = caretBlock();
    return b == null ? 0 : _caretLine(b);
  }

  /// Which line the caret sits on, so a tag lands where the user is looking.
  /// Falls back to line 0 when nothing is being edited (a tag applied to a
  /// merely-selected block is a tag on its first line).
  int _caretLine(Block b) {
    final ctl =
        activeEditor?.block.id == b.id ? activeEditor?.controller : null;
    final text = b.content['text'] as String? ?? '';
    if (ctl == null || !ctl.selection.isValid) return 0;
    final at = ctl.selection.baseOffset.clamp(0, text.length);
    return '\n'.allMatches(text.substring(0, at)).length;
  }

  /// Every tagged line in the notebook, for the find-tags rollup.
  ///
  /// Scans page mirrors rather than a maintained index: same reasoning as
  /// notebook-wide search — one source of truth beats an index that can drift.
  /// "Until it measurably hurts" arrived, though, with the first big imported
  /// notebook — so the scan is now narrowed twice *without* becoming an index:
  /// a SQL prefilter finds the pages that can possibly carry a tag (most
  /// cannot), and a decoded-page cache in the repository means a rebuild
  /// re-decodes only pages that changed. See `Repository.readPageShared`.
  ({String key, List<TaggedLine> tags})? _allTagsCache;

  @override
  List<TaggedLine> allTags() {
    if (notebookId == null) return const [];
    // `_gateRevision` is in the key because the answer depends on which pages
    // are locked, and locking or unlocking changes neither the document nor
    // the node revision. Without it, a page unlocked mid-session would keep
    // its tags hidden until some unrelated edit happened to bump the key.
    final key =
        '$notebookId#$contentRevision#$nodesRevision#$pageId#$_gateRevision';
    final cached = _allTagsCache;
    if (cached != null && cached.key == key) return cached.tags;
    final tagged = _repo.pageIdsWithTags(notebookId!).toSet();
    final out = <TaggedLine>[];
    for (final n in nodes.where((n) => n.kind == NodeKind.page)) {
      // The rollup quotes the text of every tagged line, so an unguarded scan
      // reprints a locked page's contents in the tags panel and the planner's
      // agenda — the gate walked around by the app that offers it.
      if (isLocked(n.id)) continue;
      // The open page's in-memory blocks are fresher than the container — and
      // it is also the one page the prefilter must not exclude, since its
      // unsaved edits may carry tags the stored JSON does not.
      if (n.id != pageId && !tagged.contains(n.id)) continue;
      final blocksOf = n.id == pageId
          ? blocks
          : _repo.readPageShared(notebookId!, n.id).blocks;
      for (final b in blocksOf) {
        if (b.type != BlockType.text) continue;
        final tags = NoteTag.listFrom(b.content);
        if (tags.isEmpty) continue;
        final lines = (b.content['text'] as String? ?? '').split('\n');
        for (final t in tags) {
          out.add((
            pageId: n.id,
            pageTitle: n.title,
            blockId: b.id,
            tag: t,
            // Plain, not raw: every consumer of this is a SUMMARY — the
            // tags rollup and the planner's agenda — and neither runs the
            // Markdown renderer, so a to-do written as a bullet showed up
            // as "- Finish tutorial 4", dash included.
            text: t.line < lines.length ? plainLine(lines[t.line]) : '',
          ));
        }
      }
    }
    _allTagsCache = (key: key, tags: out);
    return out;
  }

  bool get showTagsPanel => openPanel == SidePanelKind.tags;
  // ── Study: flashcards, scheduling, stats (E3 — see study_state.dart) ──

  /// Cards, schedules, streaks and the exam countdown.
  ///
  /// Extracted in the E3 pass. `AppState` still forwards its notifications
  /// (see the constructor), so every existing listener keeps working exactly
  /// as it did — but the state itself now has an owner, and the next study
  /// feature has somewhere to go that is not this file.
  late final StudyState study = StudyState(this,
      readSetting: _repo.getSetting, writeSetting: _repo.setSetting);

  bool get showStudyPanel => openPanel == SidePanelKind.study;
  void toggleStudyPanel() => togglePanel(SidePanelKind.study);

  // ── The planner: dates, reminders, timetable (v0.5) ──────────────────

  /// Everything you have a date for, in one place.
  ///
  /// Owns the reminder store and the calendar subscription; **borrows**
  /// everything else. Exam dates stay in [study] and a task's deadline stays on
  /// its tag, because the agenda is a lens rather than a second store — see
  /// `planner_state.dart`.
  late final PlannerState planner = PlannerState(this, study,
      readSetting: _repo.getSetting, writeSetting: _repo.setSetting)
    ..addListener(notifyListeners);

  // ── The right-hand panel slot (style guide §7c) ──────────────────────

  /// Which panel occupies the single right-hand slot, or null for none.
  ///
  /// **One slot, one panel** — the five panels were independent booleans, so
  /// all five could be open at once: 1,360px of chrome on a Row, which leaves
  /// the canvas nothing on a 1366px laptop. No workflow was found that needs
  /// two at a time, and one-at-a-time is also the task-pane model a OneNote
  /// switcher already expects.
  ///
  /// The old `show*Panel` fields are now getters over this, so every existing
  /// call site keeps working and there is only one piece of state to be wrong.
  SidePanelKind? openPanel;

  /// Open [kind], replacing whatever was there. Idempotent.
  void showPanel(SidePanelKind kind) {
    if (openPanel == kind) return;
    openPanel = kind;
    notifyListeners();
  }

  void closePanel() {
    if (openPanel == null) return;
    openPanel = null;
    notifyListeners();
  }

  /// Open [kind], or close it if it is already the open one — what a toolbar
  /// toggle does.
  void togglePanel(SidePanelKind kind) =>
      openPanel == kind ? closePanel() : showPanel(kind);

  /// **The three views of the page you are on, behind one button.**
  ///
  /// The owner: *"I think we can probably combine page tags, outline, and
  /// linked to/from into a single button up there to reduce clutter. Some sort
  /// of page overview thing."*
  ///
  /// They are one question asked three ways — *what is on this page, and what
  /// is it attached to* — and three separate toggles in the toolbar made you
  /// choose the answer before you had asked the question. One button opens the
  /// last one you looked at; the panel's own header switches between them,
  /// which is a step you take having already seen something.
  static const pageOverviewKinds = [
    SidePanelKind.outline,
    SidePanelKind.tags,
    SidePanelKind.links,
  ];

  /// Which of the three the button opens. Not persisted: it is a "carry on
  /// from where you were" within a sitting, and the outline is the right thing
  /// to land on the first time — it is the only one of the three that is never
  /// empty on a page with anything written on it.
  SidePanelKind pageOverviewKind = SidePanelKind.outline;

  bool get showPageOverview =>
      openPanel != null && pageOverviewKinds.contains(openPanel);

  void showPageOverviewAs(SidePanelKind kind) {
    assert(pageOverviewKinds.contains(kind));
    pageOverviewKind = kind;
    showPanel(kind);
  }

  void togglePageOverview() {
    if (showPageOverview) {
      closePanel();
    } else {
      showPanel(pageOverviewKind);
    }
  }

  bool get showPlannerPanel => openPanel == SidePanelKind.planner;
  void togglePlannerPanel() => togglePanel(SidePanelKind.planner);

  /// Open the planner (idempotent) — what a "see all your dates" affordance
  /// elsewhere in the app should call.
  void openPlanner() => showPanel(SidePanelKind.planner);

  // ── Favourites & recents (ORG-10) ────────────────────────────────────
  //
  // Keys are '<notebookId>:<pageId>'. Settings are WORKSPACE-scoped, so a bare
  // page id would collide across notebooks and dangle after one is deleted.

  final Set<String> _favourites = {};
  final List<String> _recents = [];

  static const _recentsCap = 20;

  String _pageKey(String pageId, [String? nb]) => '${nb ?? notebookId}:$pageId';

  bool isFavourite(String pageId) => _favourites.contains(_pageKey(pageId));

  /// Favourite page ids in THIS notebook, in tree order.
  List<TreeNode> favouritePages() => [
        for (final n in nodes)
          if (n.kind == NodeKind.page && _favourites.contains(_pageKey(n.id))) n
      ];

  void toggleFavourite(String pageId) {
    final k = _pageKey(pageId);
    _favourites.contains(k) ? _favourites.remove(k) : _favourites.add(k);
    _repo.setSetting('favourites', _favourites.toList());
    navRevision++; // the Home pane renders favourites; nothing else changes
    notifyListeners();
  }

  /// Recently visited pages in this notebook, most recent first.
  List<TreeNode> recentPages({int max = 8}) {
    final out = <TreeNode>[];
    for (final k in _recents) {
      final parts = k.split(':');
      if (parts.length != 2 || parts[0] != notebookId) continue;
      final n = node(parts[1]);
      if (n != null) out.add(n);
      if (out.length >= max) break;
    }
    return out;
  }

  void _recordRecent(String pageId) {
    final k = _pageKey(pageId);
    _recents.remove(k);
    _recents.insert(0, k);
    if (_recents.length > _recentsCap) {
      _recents.removeRange(_recentsCap, _recents.length);
    }
    _repo.setSetting('recentPages', _recents);
  }

  /// Sort a section's pages by title or by last edit (ORG-8).
  ///
  /// Subpages move WITH their parent: a page carries the deeper-level pages
  /// that follow it, or sorting would silently reparent every subpage in the
  /// section to whatever landed above it. Dividers stay put, and the pages
  /// between two of them are sorted among themselves.
  void sortSection(String sectionId, {required bool byTitle}) {
    final pages = pagesOf(sectionId);
    if (pages.length < 2) return;
    // Group each top-level page with its contiguous deeper-level run.
    final groups = <List<TreeNode>>[];
    for (final p in pages) {
      if (p.level == 0 || groups.isEmpty) {
        groups.add([p]);
      } else {
        groups.last.add(p);
      }
    }
    final parts = <List<List<TreeNode>>>[];
    for (final g in groups) {
      if (parts.isEmpty || g.first.dividerLabel != null) parts.add([]);
      parts.last.add(g);
    }
    for (final part in parts) {
      final top = part.first.first;
      part.sort((a, b) => byTitle
          ? a.first.title.toLowerCase().compareTo(b.first.title.toLowerCase())
          : b.first.updatedAt.compareTo(a.first.updatedAt));
      _giveDivider(top, part.first.first);
    }
    var seq = nowMs();
    for (final g in parts.expand((p) => p)) {
      for (final n in g) {
        n.position = 'a${(seq++).toString().padLeft(15, '0')}';
        _putNode(notebookId!, n);
      }
    }
    reloadNodes();
    notifyListeners();
  }

  /// Spell check (TEXT-11): the red underline. English only — the checker has
  /// no other language, so [writingDialect] being null switches it off, and
  /// non-English dictionaries are a recorded follow-up (backlog §1.16).
  bool spellCheckEnabled = true;

  // ── Writing help: grammar, autocorrect, capitals, and which English ─────
  //
  // All four are about ENGLISH. The checker (`rust/onote_text`) has no other
  // language, so every one of them is gated on [writingDialect], which is null
  // whenever the person is not writing English. None of them runs, or changes a
  // letter, in German, French, Spanish, Italian, Portuguese or Chinese.

  /// Underline grammar and wording as well as spelling. On by default.
  bool grammarCheckEnabled = true;

  /// Fix small, sure typos as a word is finished (`teh` → `the`). On by default.
  bool autoCorrectEnabled = true;

  /// Capitalise the first word of a sentence and a lone `i`. On by default.
  bool autoCapitalizeEnabled = true;

  /// Which one-line hints have been shown, and when the next may be (see
  /// `hint_ledger.dart`).
  late final HintLedger hints =
      HintLedger(read: _repo.getSetting, write: _repo.setSetting);

  /// One of [kSpellLanguages]. `system` follows the computer, which is how
  /// Australian English is found without asking.
  String spellLanguage = 'system';

  /// The language the computer is set to. A seam for tests; the app reads the
  /// platform's.
  Locale Function() systemLocale =
      () => WidgetsBinding.instance.platformDispatcher.locale;

  /// The English the person writes, or null when it is not English (or they
  /// said so with *Other language*). Null switches every writing helper off.
  EnglishDialect? get writingDialect =>
      resolveWritingDialect(spellLanguage, systemLocale());

  void setGrammarCheck(bool v) {
    grammarCheckEnabled = v;
    _repo.setSetting('grammarCheck', v);
    docRevision++; // re-open the editing session so it shows at once
    notifyListeners();
  }

  void setAutoCorrect(bool v) {
    autoCorrectEnabled = v;
    _repo.setSetting('autoCorrect', v);
    notifyListeners();
  }

  void setAutoCapitalize(bool v) {
    autoCapitalizeEnabled = v;
    _repo.setSetting('autoCapitalize', v);
    notifyListeners();
  }

  void setSpellLanguage(String v) {
    if (!kSpellLanguages.contains(v)) return;
    spellLanguage = v;
    _repo.setSetting('spellLanguage', v);
    docRevision++;
    notifyListeners();
  }

  // ── Review writing ───────────────────────────────────────────────────────

  /// The page-wide look at spelling, grammar and punctuation. Made the first
  /// time anything asks for it (the status bar does, on a computer that writes
  /// English), so an app that never shows it never starts it.
  WritingReview get review =>
      _review ??= WritingReview(this, check: reviewChecker);
  WritingReview? _review;

  /// A stand-in for the checker, for tests. Set before the first use of
  /// [review]; null means the real one.
  @visibleForTesting
  WritingCheck? reviewChecker;

  /// The word Review writing is on, for the text box [blockId] to light up in
  /// the page; null for every other box, and for all of them while the panel is
  /// closed. Looked up from the open card, so it follows it (next, accept,
  /// ignore) with nothing to keep in step.
  ({TextRange range, String word, Color color})? reviewMarkFor(String blockId) {
    if (openPanel != SidePanelKind.review || _review == null) return null;
    final item = _review!.current;
    // Only on the box's own text: a word in a card's side is not at that
    // place in the box's text, and lighting it there would light the wrong
    // letters.
    if (item == null || item.blockId != blockId || item.piece != blockId) {
      return null;
    }
    final f = item.finding;
    return (
      range: TextRange(start: f.start, end: f.end),
      word: f.word,
      color: reviewColor(item.category),
    );
  }

  /// How wide each right-hand panel is, remembered per panel. Each is dragged
  /// by its left edge, like the navigator's columns (see `SidePanel`).
  final Map<SidePanelKind, double> _panelW = {};

  double panelWidth(SidePanelKind k) => _panelW[k] ?? kPanelDefaultWidth(k);

  /// While dragging: follows the pointer, nothing written yet.
  void dragPanelWidth(SidePanelKind k, double v) {
    _panelW[k] = v.clamp(kPanelMin, kPanelMax).toDouble();
    refresh();
  }

  /// The drag has ended: remember where it stopped.
  void setPanelWidth(SidePanelKind k, double v) {
    _panelW[k] = v.clamp(kPanelMin, kPanelMax).toDouble();
    _repo.setSetting('panelW.${k.name}', _panelW[k]);
    refresh();
  }

  /// How tall a panel is when it rises from the bottom as a sheet (a window
  /// too narrow to keep the page beside it), as a share of the window's height
  /// so it still fits when the window changes. One share for every panel, so
  /// switching panels does not make the page jump. Dragged by the bar on top.
  double panelSheetShare = kPanelSheetDefault;

  void dragPanelSheetShare(double v) {
    panelSheetShare = v.clamp(kPanelSheetMin, kPanelSheetMax).toDouble();
    refresh();
  }

  void setPanelSheetShare(double v) {
    panelSheetShare = v.clamp(kPanelSheetMin, kPanelSheetMax).toDouble();
    _repo.setSetting('panelSheetShare', panelSheetShare);
    refresh();
  }

  /// Open the Review writing panel, or close it. Does nothing when the person
  /// is not writing English: there is no such panel for them.
  void toggleReview() {
    if (openPanel == SidePanelKind.review) {
      closePanel();
      return;
    }
    if (!review.available) return;
    showPanel(SidePanelKind.review);
    review.noteChanged(soon: true);
  }

  /// Suggestions the person has said to leave alone, each remembered for a word
  /// in a place: the text box, the words, and a few letters before them. Kept
  /// with the workspace, not the notebook: it is about how someone writes.
  final Set<String> writingIgnored = <String>{};

  String _ignoreKey(String blockId, String text, TextFinding f) {
    final s = f.start.clamp(0, text.length);
    final from = s - 12 < 0 ? 0 : s - 12;
    return '$blockId|${f.word}|${text.substring(from, s)}';
  }

  bool isWritingIgnored(String blockId, String text, TextFinding f) =>
      writingIgnored.isNotEmpty &&
      writingIgnored.contains(_ignoreKey(blockId, text, f));

  /// Remember to leave [f] alone in this place. Old ones fall off the end
  /// after a few hundred, so the list cannot grow for ever.
  void ignoreWriting(String blockId, String text, TextFinding f) {
    writingIgnored.add(_ignoreKey(blockId, text, f));
    while (writingIgnored.length > 500) {
      writingIgnored.remove(writingIgnored.first);
    }
    _repo.setSetting('writingIgnored', writingIgnored.toList());
    docRevision++; // open editors drop the underline
    notifyListeners();
  }

  // ── Interface size ───────────────────────────────────────────────────────

  /// How much the whole window is zoomed: one of [kUiScales], 1.0 by default.
  ///
  /// Remembered across launches. It is a preference about the screen, so it is
  /// a setting like the theme, not a property of any notebook.
  double uiScale = 1.0;

  /// What [uiScale] currently comes to in this window. Smaller than [uiScale]
  /// when the window is too small for the chosen size (see `effectiveUiScale`),
  /// which is what lets Settings say so. Written by the zoom host; not state.
  double effectiveUiScale = 1.0;

  /// The zoom host listens to this, so a change repaints the window without
  /// rebuilding the app (which would throw away every page and dialog).
  final ValueNotifier<double> uiScaleNotifier = ValueNotifier(1.0);

  /// Whether the seasonal decorations (a small hat at Christmas) may show.
  /// On by default; Settings ▸ Appearance turns the layer off.
  bool festiveDecorations = true;

  void setFestiveDecorations(bool on) {
    if (festiveDecorations == on) return;
    festiveDecorations = on;
    _repo.setSetting('festiveDecorations', on);
    notifyListeners();
  }

  void setUiScale(double v) {
    if (!kUiScales.contains(v)) return;
    uiScale = v;
    uiScaleNotifier.value = v;
    _repo.setSetting('uiScale', v);
    notifyListeners();
  }

  /// The newest version of the "code is not sandboxed" warning the person has
  /// dismissed with its tick box (0 = never). One app-wide setting, not one per
  /// language or notebook (backlog §1.20). The warning's version is bumped with
  /// each runnable language added (`kCodeRunWarningVersion`), so a dismissal of
  /// an older warning asks once more.
  int codeRunWarningDismissed = 0;

  bool get codeRunWarningSilenced =>
      codeRunWarningDismissed >= kCodeRunWarningVersion;

  void silenceCodeRunWarning() {
    codeRunWarningDismissed = kCodeRunWarningVersion;
    _repo.setSetting('codeRunWarning', kCodeRunWarningVersion);
  }

  /// Degrees or radians, for every equation in the app.
  ///
  /// Degrees by default, which is what a school calculator does and what the
  /// year-10 bar asks for; a university student flips it once and it stays
  /// flipped. In DEGREES an angle carrying a π is still read as radians,
  /// because nobody writes `sin(π/6)` meaning degrees — see [AngleMode].
  AngleMode get angleMode => mathAngleMode;

  void setAngleMode(AngleMode v) {
    if (v == mathAngleMode) return;
    final was = mathAngleMode;
    mathAngleMode = v;
    _repo.setSetting('angleMode', v == AngleMode.radians ? 'rad' : 'deg');
    // **Every answer on the page is worked out again.**
    //
    // It used to leave them alone, and the owner accepted that — but what it
    // actually leaves behind is a number that is simply WRONG, in a grey
    // panel that says the app worked it out, directly under a button that now
    // says the opposite. `sin(30)= ` answers 0.5; press RAD and the panel
    // still reads 0.5, which is the degrees answer.
    //
    // Pressing the button IS the command, so this is not the app changing
    // something nobody asked for. Only answers whose value actually depends
    // on the mode move, it takes one undo step, and answers on other pages
    // are re-worked when those pages are opened and edited.
    reworkAnswersForAngleMode(writtenIn: was);
    // **And the equation being written, which that pass deliberately skips.**
    //
    // Its editor holds the live tree and would write the old one back on the
    // next keystroke; a paragraph treats a rewrite from outside as a foreign
    // edit and closes the equation. So the open one is asked to do its own —
    // and, for one inside a sentence, its neighbours in the same paragraph,
    // which nothing else can reach. Here rather than in the row that has the
    // button, so every route to this method behaves the same.
    activeMath?.rework?.call(was);
    // **A plain notify, and deliberately NOT `docRevision++`.**
    //
    // `docRevision` means "the stored content was replaced wholesale" —
    // a page load, a sync pull, an undo. Every block on the canvas is keyed
    // by it (`page_canvas.dart`), so bumping it destroys and rebuilds the
    // whole page. Pressing DEG while writing an equation therefore disposed
    // the equation editor mid-edit and took the caret with it: the owner,
    // *"it kicks me out of the equation and i have to click on it again to
    // start editing again"*. A notify redraws the page perfectly well, and
    // the equation you are writing keeps the keyboard.
    //
    // Proved by `math_angle_focus_test.dart`: with the bump in place, an
    // equation being written INSIDE A SENTENCE is torn out from under the
    // person — the paragraph's editing session goes with the block, so the
    // equation, the caret and the next keystroke are all lost. A block
    // equation survived only because it re-autofocuses on the way back,
    // which is luck rather than design.
    notifyListeners();
  }

  /// Work out every answer on this page again. Returns how many changed.
  ///
  /// Deliberately a whole-page pass at the moment of the press rather than a
  /// check on every repaint: it is one command, it is undoable, and the
  /// alternative is asking the calculator the same question of every answer
  /// sixty times a second for ever.
  ///
  /// [writtenIn] is the mode the answers ON THE PAGE were worked out in.
  /// It is needed to READ them: an answer showing three figures is recognised
  /// by asking the working what it comes to and seeing which rounding matches,
  /// and asking in the new mode gets a different number, so nothing matches
  /// and the person's choice of figures is thrown away by the very pass that
  /// exists to keep the page honest.
  int reworkAnswersForAngleMode({AngleMode? writtenIn}) {
    var changed = 0;
    var undone = false;
    void once() {
      if (undone) return;
      pushUndo();
      undone = true;
    }

    for (final b in blocks) {
      // **Never the block being edited.** Its editor holds the live tree and
      // would write the old one back on the next keystroke; a text block's
      // session treats a rewrite from outside as a foreign edit and closes
      // the equation. The open equation refreshes ITSELF, through
      // `ActiveMathEditor.refresh` — which is also what keeps the caret,
      // the whole point of not bumping `docRevision` here.
      if (b.id == editingBlockId) continue;
      if (b.type == BlockType.math) {
        final latex = b.content['latex'] as String? ?? '';
        if (!latex.contains('boxed')) continue;
        final e = _openWritten(latex, writtenIn);
        if (e == null) continue;
        if (!e.refreshAnswers()) continue;
        once();
        b.content['latex'] = e.latex;
        b.content.remove('linearSource');
        b.updatedAt = nowMs();
        changed++;
      } else if (b.type == BlockType.text) {
        final text = b.content['text'] as String? ?? '';
        if (!text.contains('boxed')) continue;
        var out = text;
        // Backwards, so an earlier run's offsets are still good after a
        // later one has been rewritten.
        for (final run in mathRunsIn(text).toList().reversed) {
          if (!run.latex.contains('boxed')) continue;
          final e = _openWritten(run.latex, writtenIn);
          if (e == null || !e.refreshAnswers()) continue;
          out = replaceMathRun(out, run, e.latex);
          changed++;
        }
        if (out == text) continue;
        once();
        b.content['text'] = out;
        b.updatedAt = nowMs();
      }
    }
    if (changed > 0) {
      markDirty();
      // NO `docRevision++`: every block widget is keyed by it, so bumping it
      // would destroy the equation being written and take the caret with it
      // — the defect this release opened with. A notify is enough, because
      // every block reads its content on every build.
      notifyListeners();
    }
    return changed;
  }

  /// Read an equation as it stood in [writtenIn], then hand it back.
  ///
  /// `MathEditor.open` works out how many figures each answer is showing by
  /// evaluating the working, so it has to evaluate it in the mode the digits
  /// were written in. Swapped and restored on the spot, with nothing awaited
  /// in between.
  MathEditor? _openWritten(String latex, AngleMode? writtenIn) {
    if (writtenIn == null) return MathEditor.open(latex);
    final now = mathAngleMode;
    mathAngleMode = writtenIn;
    try {
      return MathEditor.open(latex);
    } finally {
      mathAngleMode = now;
    }
  }

  void setSpellCheck(bool v) {
    spellCheckEnabled = v;
    _repo.setSetting('spellCheck', v);
    // Re-open the editing session so the change is visible immediately rather
    // than at the next block.
    docRevision++;
    notifyListeners();
  }

  /// Eraser behaviour (INK-6). Session-scoped like tool/penSize — a mode, not
  /// a preference.
  EraserMode eraserMode = EraserMode.area;

  void setEraserMode(EraserMode m) {
    eraserMode = m;
    notifyListeners();
  }

  /// Whether a finger draws (INK-1). Until 2026-07-27 every touch was routed to
  /// pan unconditionally, which meant ink was unreachable on a touch-only
  /// tablet — palm rejection implemented as "fingers never draw" rather than
  /// "fingers don't draw *while a pen is in use*".
  /// **Whether a pen has ever been used on this machine.**
  ///
  /// Persisted, because it is a question about the hardware rather than the
  /// minute: *"it should never use regular touch to draw when a pen has been
  /// used."* See [touchShouldDraw], which used to ask whether one had been
  /// seen in the last two seconds — shorter than the pause between two words.
  bool penSeenHere = false;

  /// Said once, the first time a stylus reports itself.
  void notePenSeen() {
    if (penSeenHere) return;
    penSeenHere = true;
    _repo.setSetting('penSeenHere', true);
    notifyListeners();
  }

  /// What a press of the pen's side button does. See [PenButtons].
  /// Defaults to the lasso, which is what the barrel does in OneNote — and
  /// the button a driver calls the eraser erases through its own flag, so the
  /// two no longer collide on one meaning.
  PenButtonAction penButton = PenButtonAction.lasso;
  void setPenButton(PenButtonAction v) {
    penButton = v;
    _repo.setSetting('penButton', v.name);
    notifyListeners();
  }

  /// **Hold the pen still to erase** (issue #34): a pen held still on the
  /// page for a moment, before it has moved, becomes the eraser until it is
  /// lifted. On by default; Settings ▸ Pen and touch turns it off.
  bool holdToErase = true;
  void setHoldToErase(bool v) {
    holdToErase = v;
    _repo.setSetting('holdToErase', v);
    notifyListeners();
  }

  /// **Scribble to erase** (issue #53): a quick back-and-forth scribble over
  /// existing writing erases the strokes it crosses. Off by default, because
  /// shading and hatching look like a scribble too.
  bool scribbleToErase = false;
  void setScribbleToErase(bool v) {
    scribbleToErase = v;
    _repo.setSetting('scribbleToErase', v);
    notifyListeners();
  }

  /// **Hold still at the end of a stroke for a neat shape.** On by default;
  /// Settings ▸ Pen and touch turns it off.
  bool holdForShape = true;
  void setHoldForShape(bool v) {
    holdForShape = v;
    _repo.setSetting('holdForShape', v);
    notifyListeners();
  }

  /// **Neaten every shape as it is drawn**, with no holding. Off until chosen
  /// on the Draw tab, because a big round letter is a circle too.
  bool autoShapes = false;
  void setAutoShapes(bool v) {
    autoShapes = v;
    _repo.setSetting('autoShapes', v);
    // Choosing it is choosing to draw, as picking a shape is, and to draw by
    // hand.
    if (v) {
      inkShape = null;
      if (tool != Tool.pen && tool != Tool.highlighter) setTool(Tool.pen);
    }
    notifyListeners();
  }

  TouchDrawing touchDrawing = TouchDrawing.auto;

  void setTouchDrawing(TouchDrawing v) {
    touchDrawing = v;
    _repo.setSetting('touchDrawing', v.name);
    notifyListeners();
  }

  /// Bringing a pen NEAR the page switches to inking (PLANNING.md: "auto
  /// detect when a pen is in proximity of the page and always assume to use
  /// it for inking rather than selecting"). Only ever switches FROM the
  /// select tool, and once per approach of the pen — so choosing Select (or
  /// anything else) while the pen hovers sticks until the pen leaves and
  /// comes back, which is the "unless the user specifically selects another
  /// option" half of the ask.
  /// **No longer a choice.** Bringing the pen to the page switches to
  /// inking, always. The toggle was there for people who use a pen as a
  /// pointer, but a setting that has one sensible value is a question nobody
  /// wanted asked: the pen already has a tail for erasing and a button for
  /// erasing, and the tool bar is one click away for the rest.
  ///
  /// Nothing consults a flag any more — [PageCanvas] simply switches.

  /// True when the selection is ink and can therefore be recoloured (INK-7).
  /// Whether the canvas should float a Delete above what is selected.
  ///
  /// **Only for more than one thing.** A selected block puts a cross on its
  /// own move bar, so a single selection was offering two ways to delete one
  /// thing a few pixels apart — reported of the commonest case there is:
  /// "when im editing a text box we have a bin button and the cross button,
  /// and the bin button makes it feel messy".
  ///
  /// A multiple selection keeps it, and needs it: the cross belongs to the
  /// PRIMARY block alone and says nothing about the others, so the floating
  /// button is the only control that means "all of this".
  ///
  /// **Unless the one thing has no bar to put a cross on**, which is the case
  /// the button was built for in the first place: ink on a tablet, where there
  /// is no Delete key either. A stroke is its own block and ink is painted
  /// rather than built, so there is no move bar anywhere on it — and the same
  /// goes for a box while a drawing tool is in hand, since a block shows no
  /// chrome at all then. The owner, lassoing: *"When one or more items are
  /// selected with the lasso, it should have that little delete icon like we
  /// have when selecting multiple boxes."*
  ///
  /// Both halves of that used to be impossible and are not any more: a loop
  /// round one stroke selects one block, and letting go of a side button
  /// hands the pen back without dropping the selection.
  ///
  /// **Never while the eraser is in hand**, whatever is selected: that tool's
  /// whole job is to take things away by pointing at them, and a button
  /// floating in the way of the pointer is worse than no button.
  bool get showSelectionDelete {
    if (selectedIds.isEmpty || tool == Tool.eraser) return false;
    if (selectedIds.length > 1) return true;
    if (inkToolInHand) return true;
    // Nor has a flowchart's shape a bar, or its arrow a box at all.
    final type = blockById(selectedIds.first)?.type;
    return type == BlockType.ink || (type?.isFlow ?? false);
  }

  /// Whether the tool in hand draws, which is also the question "does
  /// anything on the page show its own chrome right now" — a block goes inert
  /// and loses its bar while one of these is held, so that the pen can write
  /// over it. One definition, because three of them drifting apart is how a
  /// box ends up with no way to delete it.
  bool get inkToolInHand =>
      tool == Tool.pen || tool == Tool.highlighter || tool == Tool.eraser;

  bool get hasInkSelection =>
      blocks.any((b) => selectedIds.contains(b.id) && b.type == BlockType.ink);

  /// Recolour every stroke in the selected ink blocks.
  ///
  /// Completes the lasso story: gathering, moving and deleting worked, but a
  /// lassoed diagram couldn't be changed — and recolouring after the fact is
  /// most of why you'd lasso a diagram at all. Resizing came free once blocks
  /// gained ink-scaling handles.
  void recolorSelectedInk(String hex) {
    if (!hasInkSelection) return;
    pushUndo();
    for (final b in blocks) {
      if (!selectedIds.contains(b.id) || b.type != BlockType.ink) continue;
      final strokes = b.content['strokes'];
      if (strokes is! List) continue;
      for (final raw in strokes) {
        if (raw is Map) raw['color'] = hex;
      }
      b.updatedAt = nowMs();
    }
    markDirty();
    docRevision++;
    notifyListeners();
  }

  /// Guides to draw while dragging (CANVAS-7), and the snap they imply.
  ///
  /// A notifier of their own, so the guide layer repaints as they move without
  /// the page being rebuilt: a guide's ends follow the box being dragged, so
  /// they change on every pointer sample while anything lines up.
  final ValueNotifier<List<AlignGuide>> alignGuideList = ValueNotifier(const []);
  List<AlignGuide> get alignGuides => alignGuideList.value;
  Offset _pendingSnap = Offset.zero;

  // ── A drag, painted rather than written (v1.0.2 bug 31) ───────────────
  //
  // Dragging used to write every pointer sample into the blocks and notify,
  // so every block on the page rebuilt once per sample — measured at 13.5 ms
  // a sample with one box selected on an 80-block page, and ink was
  // re-decoded and re-tessellated as well, since its coordinates moved. Now a
  // drag only accumulates [dragOffset]; the selected blocks, their ink, the
  // dashed ink box and the guides follow it at paint time, and the blocks are
  // written once, on release ([settleSelected]).

  /// How far the selection has been dragged since the drag began and has not
  /// yet been written into the blocks. Zero outside a drag.
  final ValueNotifier<Offset> dragOffset = ValueNotifier(Offset.zero);

  /// A diagram being gone through one shape at a time. Null when none is.
  final ValueNotifier<DiagramWalk?> diagramWalk = ValueNotifier(null);

  /// Is [b] carried by the drag in progress? A locked block never is: the
  /// selection moves without it, as it always has.
  bool movesWithDrag(Block b) =>
      draggingBlock && !b.locked && _carried.contains(b.id);

  /// What moves when the selection does: it, and what is in any frame in it.
  Set<String> _carriedNow() => {
        ...selectedIds,
        for (final f in blocks)
          if (f.type == BlockType.shape &&
              selectedIds.contains(f.id) &&
              FlowShape.ofBlock(f) == FlowShape.frame)
            for (final b in inFrame(f, blocks)) b.id
      };

  /// [_carriedNow] as it was when the drag in progress began.
  Set<String> _carried = const {};

  /// Where [b] is drawn: its position, plus whatever a drag in progress has
  /// carried it and not yet written.
  Offset livePosition(Block b) =>
      Offset(b.x, b.y) + (movesWithDrag(b) ? dragOffset.value : Offset.zero);

  /// Where the moving part of the selection is right now, including what the
  /// drag has not written yet.
  Rect? _liveSelectionRect() {
    Rect? out;
    final off = dragOffset.value;
    for (final b in blocks.where((b) => selectedIds.contains(b.id))) {
      // An arrow follows its shapes, so it is never what is being lined up.
      if (b.type == BlockType.connector) continue;
      final r = movesWithDrag(b) ? blockRect(b).shift(off) : blockRect(b);
      out = out == null ? r : out.expandToInclude(r);
    }
    return out;
  }

  /// Write the drag into the blocks, once. True when there was anything to
  /// write.
  bool _commitDrag() {
    final off = dragOffset.value;
    if (off == Offset.zero) return false;
    for (final b in blocks.where((b) => _carried.contains(b.id))) {
      if (!b.locked) moveBy(b, off.dx, off.dy);
    }
    // After the blocks, so the frame that drops the paint-time shift is the
    // frame that has them in their new place.
    dragOffset.value = Offset.zero;
    return true;
  }

  /// Recompute guides for the current selection against its neighbours.
  ///
  /// [scale] converts the fixed screen-pixel tolerance into page units, so the
  /// guide feels equally sticky at every zoom — a fixed page-unit threshold is
  /// unreachable zoomed out and glue-like zoomed in.
  void updateAlignGuides(double scale) {
    if (selectedIds.isEmpty || snapToGrid) {
      // Snap-to-grid already decides placement; two competing snaps fight.
      if (alignGuides.isNotEmpty) {
        alignGuideList.value = const [];
        _pendingSnap = Offset.zero;
      }
      return;
    }
    final moving = _liveSelectionRect();
    if (moving == null) return;
    final others = [
      for (final b in blocks)
        if (!selectedIds.contains(b.id) && b.type != BlockType.connector)
          blockRect(b)
    ];
    final r = findAlignment(moving, others, threshold: 7.0 / scale);
    alignGuideList.value = r.guides;
    _pendingSnap = r.offset;
  }

  /// Apply the snap the guides promised, on drag end.
  ///
  /// Deliberately at the END rather than live: nudging mid-drag makes the
  /// block jitter against the pointer, which reads as the app fighting you.
  void applyAlignSnap() {
    if (_pendingSnap != Offset.zero) {
      moveSelectedBy(_pendingSnap.dx, _pendingSnap.dy);
      _pendingSnap = Offset.zero;
    }
    alignGuideList.value = const [];
  }

  /// **The rectangle a block occupies**, for selection, hit-testing, the
  /// alignment guides and deciding what is on top of what.
  ///
  /// [aspectHeight] before the measured height because a picture's own
  /// proportions are known the moment it is added, while the measurement
  /// arrives a frame after layout — so a slide was reckoned to be a
  /// sixty-pixel strip for exactly as long as it took anybody to click on it.
  ///
  /// One copy, because there were two: the canvas had this formula and the
  /// alignment guides had it without the aspect fallback, which is the same
  /// sixty-pixel bug in a place nobody had reported it from yet.
  Rect blockRect(Block b) => b.type == BlockType.connector
      // An arrow is wherever its shapes are, whatever its box says.
      ? flow.pathOf(b).bounds
      : Rect.fromLTWH(b.x, b.y, b.w,
          b.h ?? aspectHeight(b) ?? renderSizes[b.id]?.height ?? 60);

  FlowScene? _flow;

  /// The page's flowchart shapes and where the arrows between them run, as
  /// written (a drag in progress is the canvas's business, see `FlowLayer`).
  FlowScene get flow =>
      _flow = FlowScene.of(blocks, blockRect, was: _flow);

  /// Whether [b] brings its own background: an imported picture, a PDF page.
  static bool isDocument(Block b) =>
      b.type == BlockType.image ||
      (b.type == BlockType.file && b.content['mime'] == 'application/pdf');

  /// Page-space rectangles of every such box.
  List<Rect> get documentRects => [
        for (final b in blocks)
          if (isDocument(b)) blockRect(b),
      ];

  /// **Whether [b] sits on top of one of those**, so that what is `auto`
  /// about it should contrast with the document rather than with the page.
  ///
  /// The rule and its reasoning belong to `InkPainter.overDocument`, which
  /// has asked it per stroke since the report that *"automatic white ink is
  /// also invisible on white documents in dark mode"*. Text asks it too now:
  /// *"when typing on a PDF, auto text colour should work like auto ink
  /// colour where it adjusts between black and white based on the PDF."*
  ///
  /// The block's CENTRE decides, as a stroke's midpoint does: a box mostly on
  /// the slide reads as being on the slide, and half a box changing colour
  /// would be worse than either answer.
  bool overDocument(Block b) {
    if (b.type == BlockType.image || b.type == BlockType.file) return false;
    final at = blockRect(b).center;
    for (final r in documentRects) {
      if (r.contains(at)) return true;
    }
    return false;
  }

  // True while a block is being dragged — the canvas shows a faint grid then.
  bool draggingBlock = false;
  void setDragging(bool v) {
    if (draggingBlock == v) return;
    // A drag that ends without being settled — a pointer cancel, a pinch
    // taking over — still leaves the selection where it was dragged to, as it
    // did when every sample was written straight into the blocks.
    if (!v && _commitDrag()) markDirty();
    draggingBlock = v;
    _carried = v ? _carriedNow() : const {};
    if (!v) _releaseHeldRemote();
    notifyListeners();
  }

  // Collapse state (OneNote-style hierarchy folding). Sections no longer
  // collapse — the stacked navigator shows one section's pages at a time, so
  // the old per-section collapse set had no readers once the tree layout went.
  final Set<String> collapsedPages = {};

  void togglePageCollapsed(String id) {
    collapsedPages.contains(id)
        ? collapsedPages.remove(id)
        : collapsedPages.add(id);
    navRevision++; // lengths can alias (one collapse + one expand); this can't
    _rememberCollapsed();
    notifyListeners();
  }

  // ── UI chrome state (Phase 2) ──────────────────────────────────────────

  ThemeMode themeMode = ThemeMode.system;
  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _repo.setSetting('themeMode', m.name); // persist (§7a.5)
    notifyListeners();
  }

  /// The appearance in each slot, from the built-in catalogue
  /// ([appearances]). [themeMode] says which slot is showing; these say what
  /// each slot is. Each defaults to its family's first entry, which is what
  /// the app has always opened in.
  OnoteAppearance lightAppearance = appearanceById(null, Brightness.light);
  OnoteAppearance darkAppearance = appearanceById(null, Brightness.dark);

  /// Choose an appearance by id: it takes the slot its family names. Returns
  /// false and changes nothing for an id this build does not ship, so a
  /// settings string from a different version cannot leave the app holding an
  /// appearance it cannot paint with.
  /// Whether Openote follows the computer's light/dark setting.
  bool get matchesComputer => themeMode == ThemeMode.system;

  /// The appearance on screen, given the computer's brightness [platform].
  OnoteAppearance shownAppearance(Brightness platform) => switch (themeMode) {
        ThemeMode.light => lightAppearance,
        ThemeMode.dark => darkAppearance,
        ThemeMode.system =>
          platform == Brightness.dark ? darkAppearance : lightAppearance,
      };

  /// Turn "match my computer" on or off. Turning it off keeps what is on
  /// screen: the look shown for [platform] becomes the one choice.
  void setMatchComputer(bool on, Brightness platform) {
    if (on == matchesComputer) return;
    if (on) {
      setThemeMode(ThemeMode.system);
    } else {
      setThemeMode(shownAppearance(platform).brightness == Brightness.dark
          ? ThemeMode.dark
          : ThemeMode.light);
    }
  }

  /// Pick a look from the gallery. It fills its slot; and when Openote is not
  /// following the computer, it is also the one showing, so the mode moves
  /// to its family.
  void chooseAppearance(OnoteAppearance a) {
    setAppearance(a.id);
    if (!matchesComputer) {
      setThemeMode(
          a.brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light);
    }
  }

  bool setAppearance(String id) {
    final a = appearances.where((x) => x.id == id).firstOrNull;
    if (a == null) return false;
    final light = a.brightness == Brightness.light;
    if (identical(a, light ? lightAppearance : darkAppearance)) return true;
    if (light) {
      lightAppearance = a;
    } else {
      darkAppearance = a;
    }
    _repo.setSetting(light ? 'appearanceLight' : 'appearanceDark', a.id);
    notifyListeners();
    return true;
  }

  /// The language, when the person has picked one; **null means follow the
  /// computer**, which is the default and what almost everybody wants.
  ///
  /// Null is not "English". Handing `MaterialApp.locale` a null makes Flutter
  /// resolve against the OS's preferred-language list, so an app installed on
  /// a Chinese-language machine opens in Chinese with nothing to set up — and
  /// falls back to English only when it has nothing better. Storing "en" here
  /// by default would pin every install to English and quietly undo that.
  ///
  /// The override exists because the OS language and the language you want to
  /// study in are not always the same, and because a translation in progress
  /// is sometimes worse than the English it replaces.
  Locale? uiLocale;

  void setUiLocale(Locale? l) {
    uiLocale = l;
    // The tag, not the object: `Locale.toString()` gives `zh_Hant_TW`, which
    // `parseLocale` reads back. Storing null REMOVES the setting rather than
    // writing "null", so a workspace that never chose reads as never chose.
    _repo.setSetting('uiLocale', l?.toLanguageTag());
    notifyListeners();
  }

  /// See [onoteParseLocale].
  static Locale? parseLocale(String? tag) => onoteParseLocale(tag);

  /// The words in the app's language, for what is made without a screen.
  L get strings => onoteStrings(uiLocale);

  /// The text/code editor currently mounted & editing, registered by its view
  /// so command-bar formatting can act on the live selection.
  ({
    TextEditingController controller,
    Block block,
    String contentKey
  })? activeEditor;

  /// The same editor as [activeEditor], through the engine seam.
  ///
  /// The canvas needs two things a bare controller can't give it: where a
  /// screen point lands in the text, and a way to extend the selection. Both
  /// live on the session, so the pointer handling in `block_view.dart` can
  /// place the caret where you clicked and drag-select from the first gesture
  /// without knowing how the engine lays text out.
  OnoteEditSession? activeSession;

  void setActiveEditor(TextEditingController c, Block b, String key,
      {OnoteEditSession? session, ValueChanged<String>? write}) {
    activeEditor = (controller: c, block: b, contentKey: key);
    if (session != null) activeSession = session;
    _activeWrite = write;
    // Watch the caret so the toolbar can light up. Nothing rebuilt when the
    // selection moved, so any caret-derived state was stale by construction —
    // which is why there was never any point computing it before.
    if (!identical(c, _watchedEditor)) {
      _watchedEditor?.removeListener(_onEditorChanged);
      _watchedEditor = c..addListener(_onEditorChanged);
      _lastMarks = null;
    }
    // No notify: called during build; enablement rides the select() notify.
  }

  TextEditingController? _watchedEditor;
  Set<MdInline>? _lastMarks;

  /// How the registered editor's text is saved, when it is not simply
  /// `block.content[contentKey]`: a side of a card that sits inside a
  /// paragraph lives in that paragraph's object map, under the card's id.
  ValueChanged<String>? _activeWrite;

  /// Notify ONLY when the set of active marks actually changed. A rebuild of
  /// the shell per keystroke would be far more expensive than the one-line
  /// scan that decides whether it is needed.
  void _onEditorChanged() {
    // A composition ending, or the keyboard leaving a cell inside the box,
    // shows here first. After the frame: this runs inside the controller's
    // own notification, before the field has handed the text to the block.
    if (_parkedRemote.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) _releaseHeldRemote();
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
    final now = marksAtCaret();
    final was = _lastMarks;
    if (was != null && was.length == now.length && was.containsAll(now)) return;
    _lastMarks = now;
    // Post-frame: this fires from inside the controller's own notification,
    // which can land during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      notifyListeners();
    });
  }

  void clearActiveEditor(String blockId) {
    if (activeEditor?.block.id == blockId) {
      activeEditor = null;
      activeSession = null;
      _activeWrite = null;
      _watchedEditor?.removeListener(_onEditorChanged);
      _watchedEditor = null;
      _lastMarks = null;
    }
  }

  /// Give the registration back when [c] is about to be disposed.
  ///
  /// **Keyed on the controller, not the block id**, and that difference is the
  /// bug it fixes. [clearActiveEditor] is called from the editing → not-editing
  /// transition in `build`, where the block id is the right question. A page or
  /// notebook switch never reaches that transition: `BlockView` is keyed
  /// `'<id>#<docRevision>'` and `selectPage` bumps `docRevision`, so every
  /// block's element is thrown away wholesale and only `State.dispose` runs.
  /// The session — and the `TextEditingController` inside it — was disposed
  /// there while `activeEditor` and `_watchedEditor` went on pointing at it.
  ///
  /// A disposed controller reads fine ([marksAtCaret] only looks at `value`),
  /// so nothing complained; the WRITERS are where it bites. Insert ▸ Image and
  /// the card button gate on `activeEditor != null` alone, so either one,
  /// pressed after switching notebooks and before clicking into a new box,
  /// called `notifyListeners` on a dead controller: "A TextEditingController
  /// was used after being disposed".
  ///
  /// Identity also settles the ordering. Flutter builds the new page's editor
  /// (which registers) BEFORE it disposes the old page's, so by the time the
  /// old one lets go the registration has already moved on — matching on the
  /// block id would have been checking the wrong question, and matching on
  /// "something is registered" would clear the live editor. `identical` cannot
  /// be wrong either way.
  void releaseEditor(TextEditingController c) {
    if (identical(_watchedEditor, c)) {
      // Safe on a disposed notifier: `removeListener` is explicitly allowed
      // after dispose, precisely so a listener's owner can outlive it.
      c.removeListener(_onEditorChanged);
      _watchedEditor = null;
      _lastMarks = null;
    }
    if (identical(activeEditor?.controller, c)) {
      activeEditor = null;
      activeSession = null;
      _activeWrite = null;
    }
  }

  /// Where the click that is about to open an editor landed. Consumed once by
  /// the session on its first build.
  Offset? pendingCaretGlobal;

  /// **Save what the active editor's controller now holds.**
  ///
  /// For an edit made straight to the controller — a link inserted by Ctrl+K
  /// from the Insert menu, say — where the field's own `onChanged` never fires
  /// because nothing was typed. The same commit [insertTextAtActiveCursor]
  /// makes, without the insert.
  void commitActiveEditor() {
    _commitActiveEditor();
    notifyListeners();
  }

  void _commitActiveEditor() {
    final ae = activeEditor;
    if (ae == null) return;
    final now = ae.controller.text;
    final write = _activeWrite;
    if (write != null) {
      write(now);
      markDirty();
      return;
    }
    // **Tags and review schedules follow their lines, here too.** Typing does
    // this in `TextBlockView.onChanged`; a programmatic insert never fires
    // the field's `onChanged`, so it came through here and wrote the text
    // alone. A tag records a line INDEX and a flashcard is `blockId:line`, so
    // pasting three lines above a reviewed card moved the card and left its
    // history under the name of whatever is now on that line — the exact
    // swap fixed for typing, by the same two calls.
    if (ae.block.type == BlockType.text) {
      final was = ae.block.content[ae.contentKey] as String? ?? '';
      if (was != now) {
        NoteTag.rebase(ae.block.content, was, now);
        study.remapCardStates(ae.block.id, NoteTag.lineMoves(was, now));
      }
      // **Objects follow the text here too**, as they do when typing (the
      // session's own save): a reference that arrived without its object (a
      // paste) is given it from the store, and one taken away is put aside.
      // A card's side does the same through its own save (see `write`).
      if (now.contains(InlineAtom.scheme) ||
          ae.block.content.containsKey('atoms')) {
        reconcileAtoms(ae.block.content, now,
            remember: rememberAtom, recall: recallAtom);
      }
    }
    ae.block.content[ae.contentKey] = now;
    ae.block.updatedAt = nowMs();
    markDirty();
  }

  /// True when the block being edited is a text box (enables the Home-tab
  /// formatting buttons immediately, independent of child build order).
  bool get canFormatText {
    final id = editingBlockId;
    if (id == null) return false;
    if (_writesMarkdown(activeEditor?.block, id)) {
      return !(activeSession?.inlineChildFocused ?? false);
    }
    // **Not while something inside the paragraph has the keyboard.** An
    // equation being written, or a cell of a table being typed into: the
    // caret the user can see is in there, and [wrapSelection] would act on
    // the paragraph's own — invisible, somewhere else, and leaving a queued
    // style to fire on the next word they type OUT here.
    //
    // A table used to be a block of its own, so this returned false for it on
    // the block type alone; a table inside a paragraph made the paragraph the
    // answer, and this is what keeps it honest.
    if (activeSession?.inlineChildFocused ?? false) return false;
    return blocks.where((b) => b.id == id).firstOrNull?.type == BlockType.text;
  }

  /// **Is this registered editor one that writes Markdown?** A text box, or
  /// one side of a card (the card registers each side under `front` / `back`).
  ///
  /// The Home buttons, the chords and Insert all act on [activeEditor], and
  /// they used to ask "is it a text box?". A card's sides are written the same
  /// way, so they ask this instead, and a code box (whose `**` is
  /// multiplication) is still refused. [id], when given, must also be the box
  /// being edited, so a registration left over from the box you just left
  /// is not mistaken for this one.
  static bool _writesMarkdown(Block? b, [String? id]) {
    if (b == null) return false;
    if (id != null && b.id != id) return false;
    return b.type == BlockType.text || b.type == BlockType.flashcard;
  }

  /// True only for a text box (not a card side): the things that belong to a
  /// LINE of a text box (tags, "make this line a card") and to the box's own
  /// type (its font and size) stay off while a card's side is being written.
  bool get inTextBox {
    final id = editingBlockId;
    if (id == null || !canFormatText || writingInCard) return false;
    return blocks.where((b) => b.id == id).firstOrNull?.type == BlockType.text;
  }

  /// Redraw the chrome — the command bar, the block handles — because
  /// something changed that only they read. Not a document change: nothing
  /// here marks the page dirty or touches the undo stack.
  void refreshChrome() => notifyListeners();

  /// Insert text at the caret of the active editor (e.g. a page link inline).
  ///
  /// [recordUndo] false folds the insert into an undo step the caller has
  /// already pushed — see [pasteBlocksIntoText], which has to change the
  /// block's `atoms` in the same step.
  ///
  /// **Text and caret go in together, in ONE value assignment.** Setting
  /// `.text` first makes the selection invalid (Flutter's own setter does
  /// that), and the controller's guards read the selection: with none,
  /// `_keepObjectLinesWhole` cannot shift the caret past a line break it had
  /// to insert and `_snapOutOfHiddenMarkers` stands down entirely, so a
  /// second assignment of the caret landed it at an offset computed against
  /// the pre-guard text. Pasting a box ending in a picture left the caret
  /// INSIDE the picture's reference — one keystroke from the hash appearing
  /// in the note, which is the thing those guards exist to prevent.
  void insertTextAtActiveCursor(String s, {bool recordUndo = true}) {
    final ae = activeEditor;
    if (ae == null) return;
    final c = ae.controller;
    final sel = c.selection;
    final at = sel.isValid ? sel.start : c.text.length;
    final end = sel.isValid ? sel.end : c.text.length;
    if (recordUndo) pushUndo();
    c.value = TextEditingValue(
      text: c.text.replaceRange(at, end, s),
      selection: TextSelection.collapsed(offset: at + s.length),
    );
    _commitActiveEditor();
    notifyListeners();
  }

  /// True while a side of a card is being written: the registered editor is a
  /// card's `front` or `back`, in the box being edited. The box is the card
  /// itself, or the paragraph a card sits in.
  bool get writingInCard {
    final ae = activeEditor;
    return ae != null &&
        (ae.contentKey == 'front' || ae.contentKey == 'back') &&
        ae.block.id == editingBlockId;
  }

  /// **An equation in the writing, at the caret** — a paragraph or a card's
  /// side alike, the one way both do it. Nothing selected: the equation
  /// editor opens there. Words selected: they are wrapped in `$…$`, so they
  /// stay where they are and are drawn as maths, one click from the editor.
  ///
  /// False when no writing is being edited (or the selection is only
  /// spaces), and the caller makes an equation block instead. In a card it is
  /// never false: a card has no "below" for a block to go.
  bool insertMathAtCaret() {
    final ae = activeEditor;
    if (ae == null || !_writesMarkdown(ae.block, editingBlockId)) return false;
    final c = ae.controller;
    final sel = c.selection;
    if (sel.isValid &&
        sel.isCollapsed &&
        (activeSession?.startInlineMath() ?? false)) {
      return true;
    }
    final seed = sel.isValid && !sel.isCollapsed
        ? c.text.substring(sel.start, sel.end).trim()
        : '';
    if (seed.isEmpty && !writingInCard) return false;
    insertTextAtActiveCursor('\$$seed\$');
    if (seed.isEmpty) {
      c.selection = TextSelection.collapsed(offset: c.selection.baseOffset - 1);
    }
    return true;
  }

  /// **A code block, at the caret of the card side being written**, on lines of
  /// its own, with the caret inside it. False when no card is being written.
  ///
  /// **The page's own code block**, not fenced text: the owner, *"It should be
  /// identical to using it on the main canvas as it is the same button so
  /// therefore should behave the same here."* It is a code object kept inside
  /// the card (its sides refer to it the way a paragraph refers to a table),
  /// drawn by the same `CodeCell` a code block on the page is, and it takes
  /// the keyboard as it appears. It starts in the language last picked, as a
  /// new code block on the page does. Exports write it as fenced code.
  ///
  /// Only a card in a box being written (every card, now that a card is
  /// always an object in a text box); a card box left unconverted in a
  /// notebook that cannot be written gets the fenced text it always did.
  bool insertCodeInCard() {
    if (!writingInCard) return false;
    final ae = activeEditor!;
    final code = InlineAtom(
      id: newId(),
      type: 'code',
      content: {'language': lastCodeLanguage, 'source': ''},
    );
    pushUndo();
    // It takes the keyboard as it appears, ready to type into.
    pendingAtomCell = (blockId: ae.block.id, atomId: code.id, row: 0, col: 0);
    // The one way an object goes into writing (`insertObject`), through the
    // card's own object host: the same path a table takes.
    if (activeSession?.insertObject(code, alt: 'code') ?? false) return true;
    pendingAtomCell = null;
    // A side that cannot hold objects: the fenced text it always had.
    final c = ae.controller;
    final sel = c.selection;
    final at = sel.isValid ? sel.start : c.text.length;
    final lead = at == 0 || c.text[at - 1] == '\n' ? '' : '\n';
    insertTextAtActiveCursor('$lead```\n\n```\n', recordUndo: false);
    c.selection = TextSelection.collapsed(offset: at + lead.length + 4);
    return true;
  }

  // ── Text colour (inline {{#RRGGBB text}}) ──────────────────────────────

  /// **The two colours Ctrl+Shift+C flicks between**, most recent first.
  ///
  /// The owner: *"ctrl + shift + c does flick it back to the last colour,
  /// however pressing it again doesnt then do the other colour. The usecase
  /// for that shortcut was being able to flick between colours when writing
  /// some text where i want to set the colour of a couple words, but not
  /// every word."*
  ///
  /// So the shortcut swaps rather than toggling colour against no-colour. It
  /// reads what the selection already has and applies the OTHER one, which
  /// alternates however many times it is pressed. `'auto'` is one of the two
  /// — and it is [prevColor]'s starting value, so out of the box the flick is
  /// between the last colour and the default, which is the "a couple of words,
  /// not every word" case.
  String lastColor = 'C63838'; // the chosen text colour; default red

  /// The one before [lastColor]. Only [applyTextColor] moves it, so flicking
  /// does not reorder the pair under the person's fingers.
  String prevColor = 'auto';
  final List<String> customColors = []; // recent/custom, persisted
  /// Keep [hex] at the front of *My colours* (the colour picker's own
  /// colours, for this workspace). A colour already there moves to the front
  /// rather than appearing twice; past sixteen (two rows) the oldest makes way.
  void rememberCustomColor(String hex) {
    customColors.remove(hex);
    customColors.insert(0, hex);
    while (customColors.length > kMyColoursMax) {
      customColors.removeLast();
    }
    _repo.setSetting('customColors', customColors);
    notifyListeners();
  }

  /// How many colours *My colours* keeps.
  static const kMyColoursMax = 16;

  /// Take [hex] out of *My colours*, returning where it was (for Undo), or
  /// -1 when it was not there. Text already in the colour keeps it: only the
  /// swatch goes.
  int forgetCustomColor(String hex) {
    final at = customColors.indexOf(hex);
    if (at < 0) return -1;
    customColors.removeAt(at);
    _repo.setSetting('customColors', customColors);
    notifyListeners();
    return at;
  }

  /// Undo for [forgetCustomColor]: [hex] back where it was.
  void restoreCustomColor(String hex, int at) {
    if (customColors.contains(hex)) return;
    customColors.insert(at.clamp(0, customColors.length), hex);
    while (customColors.length > kMyColoursMax) {
      customColors.removeLast();
    }
    _repo.setSetting('customColors', customColors);
    notifyListeners();
  }

  /// The selection without invisible markers at its ends — see
  /// [LiveMarkdownController.visibleSelection]. Any other controller (a code
  /// block) has no hidden markers, and its selection is already what it is.
  static (int, int) _visible(TextEditingController c, int s, int e) {
    if (c is! LiveMarkdownController || s == e) return (s, e);
    final r = c.visibleSelection(s, e);
    return (r.start, r.end);
  }

  /// **The run of [kind] whose visible text is exactly [s, e)**, at any
  /// depth — or null when the selection is not, by itself, such a run.
  ///
  /// [kind] is `colour` or `highlightColour`: the two are written the same
  /// way (`{{#hex …}}` and `{{=hex …}}`) and want exactly the same search,
  /// so they share it. Looking for one never finds the other, which is what
  /// lets a word be coloured AND highlighted, each changed on its own.
  ///
  /// Descends the way [_runAround] does for the other marks: a colour run is
  /// found whatever is nested inside it or around it. "Exactly" is judged on
  /// what can be seen: the colour's inner text, less any invisible markers at
  /// its own ends, must be the selection — so `{{#c **word**}}` with `word`
  /// selected is that colour run, and `{{#c big word}}` with `word` selected
  /// is not, and gets a colour of its own inside it.
  static ({int open, int innerStart, int innerEnd, int end})? _colourRunFor(
      TextEditingController c, String t, int s, int e,
      [MdInline kind = MdInline.colour]) {
    final lineStart = lineStartOf(t, s);
    final lineEnd = math.max(lineStart, lineEndOf(t, e));
    ({int open, int innerStart, int innerEnd, int end})? found;
    void walk(String scan, int base, int depth) {
      for (final m in mdInlineRe.allMatches(scan)) {
        final k = classifyInline(m);
        if (!inlineKindNests(k.kind) || k.kind == MdInline.extLink) continue;
        final innerStart = base + m.start + k.openLen;
        final innerEnd = base + m.end - k.closeLen;
        if (s < innerStart || e > innerEnd) continue;
        if (k.kind == kind) {
          final (vs, ve) = _visible(c, innerStart, innerEnd);
          if (vs == s && ve == e) {
            // Keep the innermost: it is the colour on the screen.
            found = (
              open: base + m.start,
              innerStart: innerStart,
              innerEnd: innerEnd,
              end: base + m.end
            );
          }
        }
        if (depth < kInlineNestDepth) {
          walk(k.inner, innerStart, depth + 1);
        }
      }
    }

    walk(t.substring(lineStart, lineEnd), lineStart, 0);
    return found;
  }

  // Matches a whole wrapper as the entire selection: {{#hex inner}} for a
  // colour, {{=hex inner}} for a highlight.
  static final _wholeRunRe = {
    for (final sigil in ['#', '='])
      sigil: RegExp(
          '^\\{\\{$sigil([0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?) (.*)\\}\\}\$',
          dotAll: true)
  };

  /// **Colour the selection**, or clear it back to the default with
  /// `'auto'`.
  ///
  /// `'auto'` is the sentinel the pen already uses ([penInk]): not a
  /// colour, but "whatever contrasts with what it is drawn on". It is
  /// what the picker's Automatic entry returns, because *"its not
  /// imedietley clear how to set it to the auto colour"* — there was no
  /// way at all, and no way back off a colour except undo.
  void applyTextColor(String hex, {bool remember = true}) {
    // A flick is not a choice: it leaves the pair exactly as it is, so
    // the toolbar goes on showing the colour somebody picked and
    // pressing the chord again comes back here with the same two to
    // swap between.
    if (remember && activeEditor != null) {
      if (!_sameColour(hex, lastColor)) prevColor = lastColor;
      lastColor = hex;
    }
    _applyBraceRun(hex, sigil: '#', kind: MdInline.colour);
  }

  /// **Highlight the selection in [hex]**, or clear it with `'auto'`.
  ///
  /// Found while fixing GitHub #17 rather than reported: text colour has a
  /// full picker and the highlighter was one hard-coded yellow, for an app
  /// whose owner says *"Colour is a really important thing to me that we get
  /// right"* and whose people highlight to triage a reading list.
  ///
  /// `==x==` still means the default yellow — it is in notes already and
  /// every other Markdown tool understands it — and a chosen colour is
  /// `{{=RRGGBB text}}`, the colour span's own shape with `=` for `#`. So
  /// this is [applyTextColor] with one character changed, and the two share
  /// every case below: re-highlight rather than nest, clear by taking the
  /// markers away, and a selection that spans a whole wrapper rewritten in
  /// place.
  void applyHighlightColor(String hex, {bool remember = true}) {
    if (remember && activeEditor != null && hex != 'auto') lastHighlight = hex;
    _applyBraceRun(hex, sigil: '=', kind: MdInline.highlightColour);
  }

  /// The highlight colour the picker opens on. Not
  /// `lastColor`'s pair: a highlight and an ink colour that chased each other
  /// would be two features fighting over one field.
  String lastHighlight = 'F7E27A';

  /// The body of [applyTextColor] and [applyHighlightColor]. [sigil] is the
  /// character after `{{` and [kind] the run it makes, which are the only
  /// two things that differ.
  void _applyBraceRun(String hex,
      {required String sigil, required MdInline kind}) {
    final ae = activeEditor;
    if (ae == null) return;
    // `{{#…}}` in a code cell is not a colour, it is somebody's source.
    // The same guard [wrapSelection] carries, for the same reason.
    if (!_writesMarkdown(ae.block)) {
      notifyListeners();
      return;
    }
    final c = ae.controller;
    final sel = c.selection;
    if (!sel.isValid || sel.isCollapsed) {
      notifyListeners();
      return;
    }
    final t = c.text;
    final (s, e) = _visible(c, math.min(sel.baseOffset, sel.extentOffset),
        math.max(sel.baseOffset, sel.extentOffset));
    if (s == e) {
      notifyListeners();
      return;
    }

    // Re-colour, don't nest (user report): a selection that already IS a
    // coloured run gets its colour replaced, never a second run inside it.
    //
    // **Found by descending**, through whatever other runs sit between the
    // selection and the colour. `{{#c **word**}}` has bold markers in the
    // way, and the old check — the colour's opener immediately before the
    // selection — did not see that colour at all, so recolouring a bold red
    // word wrapped a second colour inside the first. Found by descending through whatever other runs
    // sit between the selection and the colour — `{{#c **word**}}` has bold
    // markers in the way, and the old check, which looked only immediately
    // before the selection, did not see the colour at all.
    // Clearing is the same search with the markers taken away instead of
    // rewritten, which is why it is a branch here rather than a command of
    // its own: "no colour" has to find the run it is removing exactly as
    // precisely as a recolour does.
    final clearing = hex == 'auto';
    final run = _colourRunFor(c, t, s, e, kind);
    if (run != null) {
      pushUndo();
      if (clearing) {
        final openLen = run.innerStart - run.open;
        c.text = t
            .replaceRange(run.innerEnd, run.end, '')
            .replaceRange(run.open, run.innerStart, '');
        c.selection =
            TextSelection(baseOffset: s - openLen, extentOffset: e - openLen);
      } else {
        final newOpen = '{{$sigil$hex ';
        c.text = t.replaceRange(run.open, run.innerStart, newOpen);
        final shift = newOpen.length - (run.innerStart - run.open);
        c.selection =
            TextSelection(baseOffset: s + shift, extentOffset: e + shift);
      }
      _commitActiveEditor();
      notifyListeners();
      return;
    }

    // Case B: the selection spans an ENTIRE wrapper — {{#oldhex inner}} —
    // e.g. selecting the coloured word including its markers. Rewrite it.
    final whole = _wholeRunRe[sigil]!.firstMatch(t.substring(s, e));
    if (whole != null) {
      pushUndo();
      final inner = whole.group(2)!;
      if (clearing) {
        c.text = t.replaceRange(s, e, inner);
        c.selection =
            TextSelection(baseOffset: s, extentOffset: s + inner.length);
      } else {
        c.text = t.replaceRange(s, e, '{{$sigil$hex $inner}}');
        final openLen = hex.length + 4; // '{{' + sigil + hex + ' '
        c.selection = TextSelection(
            baseOffset: s + openLen, extentOffset: s + openLen + inner.length);
      }
      _commitActiveEditor();
      notifyListeners();
      return;
    }

    // Case C: fresh selection — wrap it. Unless the request was to clear,
    // in which case there is nothing here to clear and nothing to do.
    if (clearing) {
      notifyListeners();
      return;
    }
    pushUndo();
    final selText = t.substring(s, e);
    c.text = t.replaceRange(s, e, '{{$sigil$hex $selText}}');
    final openLen = hex.length + 4; // '{{' + sigil + hex + ' '
    c.selection = TextSelection(
        baseOffset: s + openLen, extentOffset: s + openLen + selText.length);
    _commitActiveEditor();
    notifyListeners();
  }

  /// The colour the whole selection already carries, or null when it has
  /// none — or when the selection spans more than one, which is what stops a
  /// flick deciding on behalf of two.
  String? get _selectionColor => _selectionRunHex(MdInline.colour);

  /// The highlight colour the whole selection carries, or null. What the
  /// toolbar's highlight button shows, and what tells it whether there is a
  /// highlight to take off.
  String? get selectionHighlight => _selectionRunHex(MdInline.highlightColour);

  String? _selectionRunHex(MdInline kind) {
    final ae = activeEditor;
    if (ae == null) return null;
    final c = ae.controller;
    final sel = c.selection;
    if (!sel.isValid || sel.isCollapsed) return null;
    final t = c.text;
    final (s, e) = _visible(c, math.min(sel.baseOffset, sel.extentOffset),
        math.max(sel.baseOffset, sel.extentOffset));
    final run = _colourRunFor(c, t, s, e, kind);
    if (run == null) return null;
    // '{{' + the sigil + the hex + ' '
    return t.substring(run.open + 3, run.innerStart - 1);
  }

  /// **Is the selection highlighted at all** — in a colour, or with the
  /// plain `==x==` the toolbar button has always written?
  /// Either kind, from the ONE scan the toolbar already does for every other
  /// button: [marksAtCaret] descends and records each kind it passes, so a
  /// highlight nested inside a colour lights the button like anything else.
  /// Asking [selectionHighlight] as well would be a second line scan on
  /// every build of the command bar, which is keyed on this.
  bool get selectionIsHighlighted {
    final marks = marksAtCaret();
    return marks.contains(MdInline.highlight) ||
        marks.contains(MdInline.highlightColour);
  }

  /// The highlighter button: highlight in [lastHighlight], or take the
  /// highlight off if there is one.
  ///
  /// No chord of its own — Ctrl+= is subscript, and the marker ladders are
  /// the grammar's (see [markerChordLadders]), so `==` still toggles a plain
  /// highlight from the keyboard exactly as it did.
  ///
  /// One button for both, because "highlight this" and "stop highlighting
  /// this" are the same intention and nobody looks for two controls. The
  /// plain `==x==` form is toggled by the mark machinery that has always
  /// handled it, so a note written before colours came along toggles off
  /// exactly as it used to.
  void toggleHighlight() {
    if (marksAtCaret().contains(MdInline.highlight)) {
      wrapSelection('==');
      return;
    }
    applyHighlightColor(selectionHighlight != null ? 'auto' : lastHighlight);
  }

  /// Two colours differing only in case or a leading `#` are one colour.
  static bool _sameColour(String a, String b) =>
      a.replaceFirst('#', '').toLowerCase() ==
      b.replaceFirst('#', '').toLowerCase();

  /// The "flick" hotkey: swap the selection between the last two colours.
  ///
  /// Not a toggle against no-colour, which only ever did one of the two
  /// things somebody flicking wants. Out of the box the pair is your colour
  /// and Automatic, which is the "a couple of words, not every word" case.
  /// See [lastColor].
  void toggleTextColor() {
    final current = _selectionColor ?? 'auto';
    applyTextColor(_sameColour(current, lastColor) ? prevColor : lastColor,
        remember: false);
  }

  /// **Ctrl+Shift+U — the selection to UPPERCASE, and back to lowercase.**
  ///
  /// Uppercase when any letter is lowercase, lowercase when all of it already
  /// is uppercase, so one chord walks the text round (see [changeCase]). With
  /// nothing selected it acts on the word the caret is in or against, and
  /// the caret stays where it was. Link addresses, equations, code and
  /// colour codes are not words and are left as they are.
  void toggleCase() {
    final ae = activeEditor;
    if (ae == null || !_writesMarkdown(ae.block)) return;
    final c = ae.controller;
    final sel = c.selection;
    if (!sel.isValid) return;
    final t = c.text;
    var s = math.min(sel.baseOffset, sel.extentOffset);
    var e = math.max(sel.baseOffset, sel.extentOffset);
    if (s == e) {
      final w = wordAt(t, s);
      if (w == null) return;
      (s, e) = w;
    }
    final r = changeCase(t, s, e);
    if (r == null) return;
    pushUndo();
    c.value = c.value.copyWith(text: r.text, selection: sel);
    _commitActiveEditor();
    notifyListeners();
  }

  // ── Text-box font family (box-level) ───────────────────────────────────

  void setActiveBlockFont(String font) {
    final id = editingBlockId;
    if (id == null) return;
    final b = blocks.where((x) => x.id == id).firstOrNull;
    if (b == null || b.type != BlockType.text) return;
    pushUndo();
    // Any system family name; '' or 'sans' = default. Legacy 'serif'/'mono'
    // map in the view.
    if (font.isEmpty || font == 'sans') {
      b.content.remove('font');
    } else {
      b.content['font'] = font;
    }
    updateBlock(b);
  }

  /// The font size of the text block being edited, in logical px, or null when
  /// it uses the default. Imported OneNote boxes carry an explicit size.
  double? get activeBlockFontSize {
    final id = editingBlockId;
    if (id == null) return null;
    final b = blocks.where((x) => x.id == id).firstOrNull;
    if (b == null || b.type != BlockType.text) return null;
    return (b.content['fontSize'] as num?)?.toDouble();
  }

  /// Set (or clear, with null) the font size of the text block being edited
  /// (TEXT-1). Sizes are offered in points and stored in the page's 120-dpi px.
  void setActiveBlockFontSize(double? pt) {
    final id = editingBlockId;
    if (id == null) return;
    final b = blocks.where((x) => x.id == id).firstOrNull;
    if (b == null || b.type != BlockType.text) return;
    pushUndo();
    if (pt == null) {
      b.content.remove('fontSize');
      b.content.remove('lineHeight');
    } else {
      b.content['fontSize'] = pt * 120.0 / 72.0;
      // Keep OneNote's pitch so a resized box still lines up with its
      // neighbours (see `oneNoteLineHeight`).
      b.content['lineHeight'] = oneNoteLineHeight;
    }
    updateBlock(b);
  }

  // ── New-page title flow ────────────────────────────────────────────────

  String? pendingTitleEdit; // page whose title should auto-focus on show

  /// Enter pressed in the title → drop into the first body text box.
  void startBodyFromTitle() {
    final pos = smartTextPosition(const Offset(pageLeftMargin, contentTop));
    final b = addBlock(Block(
        type: BlockType.text,
        x: pos.dx,
        y: pos.dy,
        w: 320,
        content: {'text': ''}));
    // **The same box a click on the page makes**, which is what Enter from
    // the title is asking for. The owner: *"it opens up a box which has the
    // old hints for md in it, it should be the same as normally clicking
    // elsewhere."* It was the same box in every respect but this one flag,
    // and the flag is what holds the chrome and the `heading (#), list (-)…`
    // hint back until something is actually typed. Set BEFORE [select]
    // notifies, for the reason `PageCanvas._createTextAt` gives: any later
    // and the border flashes on for exactly one frame.
    pendingEmptyBlockId = b.id;
    select(b.id, edit: true);
  }

  /// Queued by a style chord (Ctrl+B/I, command bar) pressed with a
  /// collapsed caret and nothing to toggle off — see [wrapSelection]. Nothing
  /// is written to the buffer for this: the NEXT thing typed at
  /// [pendingMarkAt] in [pendingMarkBlockId] is wrapped in these marks in one
  /// step (`_PendingStyleFormatter` in live_markdown_engine.dart), becoming a
  /// real run the existing hidden-marker machinery already knows how to
  /// extend. Kept here rather than on the controller because the chord is
  /// engine-agnostic (ADR-0004) even though only the live-markdown engine
  /// currently acts on it.
  Set<String> pendingMarks = {};
  int? pendingMarkAt;
  String? pendingMarkBlockId;

  /// Where the caret is expected to be while the queue waits, which is the
  /// anchor until something is typed.
  ///
  /// It is not always the anchor, because an IME composes IN the buffer: a
  /// person typing Japanese has `ん` in the text and the caret past it before
  /// any of it is committed. Without somewhere to record that, the "the caret
  /// left, so the queue is stale" rule would fire on the first keystroke of
  /// every composed word and the style would silently never apply.
  int? pendingMarkCaret;

  static bool _allSame(String m, String ch) =>
      m.isNotEmpty && m.split('').every((x) => x == ch);

  /// How many of [ch] the queue is already holding — the rung [cycleMarker]
  /// is standing on when there is no text to read one from.
  int _queuedWidth(String ch) {
    var n = 0;
    for (final m in pendingMarks) {
      if (_allSame(m, ch)) n += m.length;
    }
    return n;
  }

  /// What a queued mark will BE once something is typed inside it.
  ///
  /// Asked of the grammar with a one-character probe rather than looked up in
  /// a table, which is the same measurement [markerChordLadders] is built
  /// from — so `_x_` and `*x*` answer alike, and `***` answers bold-italic
  /// rather than nothing. A table here would need its own entry for every
  /// spelling of every mark, and `_` has none.
  static MdInline? _kindOfMark(String m) {
    final probe = '${m}x$m';
    final hit = mdInlineRe.firstMatch(probe);
    if (hit == null || hit.start != 0 || hit.end != probe.length) return null;
    return classifyInline(hit).kind;
  }

  /// **Keep a style going across the space that just ended its run.**
  ///
  /// A marker may not sit against a space, so `**big **` is not bold and never
  /// can be — the space has to go outside the run (`EmphasisGuardFormatter`).
  /// That alone would stop the bold dead at the space bar, which the owner
  /// found immediately: *"if i bold and press space now it just doesnt keep
  /// the bolding, so if i tried to type multiple words in bold it wouldnt."*
  ///
  /// Re-arming the same queue Ctrl+B uses is what carries it on: the next word
  /// is wrapped as its own run, and `mergeRunAtCaret` folds the two back into
  /// one. What the person sees is bold that simply kept going.
  void carryStyleOn(Set<String> marks,
      {required String blockId, required int at}) {
    if (marks.isEmpty) return;
    pendingMarks = {...marks};
    pendingMarkAt = at;
    pendingMarkCaret = at;
    pendingMarkBlockId = blockId;
    notifyListeners();
  }

  /// **The language the last code block was set to**, which is what the next
  /// one starts in.
  ///
  /// The owner: *"it should still default to plain text, however it should
  /// ideally automatically set the language to the last set one."* Somebody
  /// writing up a practical is writing up one language, and picking Python
  /// out of the menu for the ninth block in a row is nine picks that say the
  /// same thing.
  ///
  /// Plain text is still the FALLBACK — it is what this holds until a real
  /// choice is made, and a block that was never given a language does not set
  /// it. Only an explicit pick from the menu counts: a language the app
  /// GUESSED from the source is not somebody saying what they are writing,
  /// and letting a guess steer the next block would spread one bad guess
  /// across a page.
  ///
  /// Kept per workspace rather than per notebook: it is a fact about the
  /// person, not about the notes.
  String lastCodeLanguage = 'text';

  /// The languages picked lately, newest first, for the top of the language
  /// picker. Same rule as [lastCodeLanguage]: only a pick from the menu
  /// counts.
  List<String> recentCodeLanguages = const [];

  /// How many the picker's Recent shows.
  static const int kRecentCodeLanguages = 4;

  /// The diagrams put on a page lately, by [DiagramKind] name, newest first:
  /// Recent in the Diagram window.
  List<String> recentDiagrams = const [];

  void rememberDiagram(String kind) {
    recentDiagrams =
        [kind, ...recentDiagrams.where((r) => r != kind)].take(4).toList();
    _repo.setSetting('recentDiagrams', recentDiagrams);
  }

  void rememberCodeLanguage(String id) {
    final recent = [id, ...recentCodeLanguages.where((r) => r != id)]
        .take(kRecentCodeLanguages)
        .toList();
    if (recent.join(',') != recentCodeLanguages.join(',')) {
      recentCodeLanguages = recent;
      _repo.setSetting('recentCodeLanguages', recent);
    }
    if (id == lastCodeLanguage) return;
    lastCodeLanguage = id;
    _repo.setSetting('lastCodeLanguage', id);
  }

  /// Cancel a queued style: the caret moved, or something other than a plain
  /// insertion happened at the queued spot.
  void clearPendingMarks() {
    if (pendingMarks.isEmpty && pendingMarkAt == null) return;
    pendingMarks = {};
    pendingMarkAt = null;
    pendingMarkCaret = null;
    pendingMarkBlockId = null;
    notifyListeners();
  }

  /// Toggle-wrap the live selection with markers (Ctrl+B/I, command bar).
  ///
  /// Three behaviours:
  ///
  /// * **A caret with no selection sets the style for what you TYPE NEXT**,
  ///   like a word processor's Bold button — it used to format the WORD the
  ///   caret sat in instead, which meant Ctrl+B while finishing a sentence
  ///   bolded the word you'd just typed rather than the one you were about
  ///   to. See [pendingMarks].
  /// * **Toggling off works from INSIDE a run**, not only when the selection
  ///   exactly equals it. Before, a caret inside bold text and Ctrl+B nested
  ///   a second empty pair and everything typed after came out un-bold.
  /// * A code cell is left alone: Markdown markers are not source code.
  void wrapSelection(String mark, [String? closeMark]) {
    final ae = activeEditor;
    if (ae == null) return;
    // `**` means multiplication in a code cell, not bold. This used to inject
    // literal Markdown into somebody's source.
    if (!_writesMarkdown(ae.block)) return;
    final c = ae.controller;
    final sel = c.selection;
    if (!sel.isValid) return;
    final close = closeMark ?? mark;
    final t = c.text;
    var s = math.min(sel.baseOffset, sel.extentOffset);
    var e = math.max(sel.baseOffset, sel.extentOffset);
    (s, e) = _visible(c, s, e);

    if (s == e) {
      // Ask about the CARET first, before expanding to a word. `_` is a word
      // character, so the word around the caret in `__bold__` is the whole
      // thing INCLUDING its markers — which no longer sits inside the run,
      // so the toggle missed and wrapped it again as `**__bold__**`.
      final atCaret = _runAround(t, s, s, mark);
      if (atCaret != null) {
        // **At the END of the run this means "stop", not "undo".** Typing a
        // bold word leaves the caret against the closing marker, and pressing
        // the chord again there is how everybody turns bold OFF for what
        // comes next — reported as "pressing the hotkey again after typing
        // out the text will unbold it, which is wrong". So step over the
        // markers instead of removing them: the word keeps its bold, the
        // caret lands outside the run, and the next letter is plain.
        //
        // Anywhere strictly INSIDE the run still un-formats it, which is the
        // only way to take formatting off without selecting it first — the
        // markers cannot be seen, so there is nothing to delete by hand.
        if (s == atCaret.close) {
          c.selection =
              TextSelection.collapsed(offset: atCaret.close + atCaret.strip);
          notifyListeners();
          return;
        }
        pushUndo();
        final inner =
            t.substring(atCaret.open + atCaret.strip, atCaret.close);
        c.value = TextEditingValue(
          text: t.replaceRange(
              atCaret.open, atCaret.close + atCaret.strip, inner),
          selection: TextSelection.collapsed(
              offset: (s - atCaret.strip).clamp(0, t.length)),
          composing: TextRange.empty,
        );
        _commitActiveEditor();
        notifyListeners();
        return;
      }
      // A caret standing inside the OPPOSITE mark swaps that run rather than
      // queueing anything: `~^x^~` reads as neither, and "no, make it the
      // other one" is what the press means from in there. Falls through to
      // the shared swap below rather than repeating it.
      final opp = _oppositeMark[mark];
      if (opp == null || _runAround(t, s, s, opp) == null) {
        // Nothing to un-format and nothing selected: don't touch existing
        // text. Queue the mark so the next insertion right here gets wrapped
        // in it — pressing the SAME chord again before typing anything
        // cancels the queue, like toggling the button back off.
        if (pendingMarkBlockId != ae.block.id || pendingMarkAt != s) {
          pendingMarks = {};
          pendingMarkAt = s;
          pendingMarkBlockId = ae.block.id;
        }
        pendingMarkCaret = s;
        if (opp != null) pendingMarks.remove(opp);
        if (!pendingMarks.remove(mark)) pendingMarks.add(mark);
        if (pendingMarks.isEmpty) {
          pendingMarkAt = null;
          pendingMarkCaret = null;
          pendingMarkBlockId = null;
        }
        notifyListeners();
        return;
      }
    } else {
      // Shrink the selection off its own whitespace and newlines. A marker
      // may not sit against a space (that is the flanking rule that keeps
      // `2 * 3 * 4` literal), and the grammar is line-based, so wrapping
      // " word " or a selection spanning two lines would emit markers no
      // renderer can ever match — permanently visible asterisks, which is
      // the bug this whole command was rewritten to stop producing.
      while (s < e && RegExp(r'\s').hasMatch(t[s])) {
        s++;
      }
      while (e > s && RegExp(r'\s').hasMatch(t[e - 1])) {
        e--;
      }
      final nl = t.substring(s, e).indexOf('\n');
      if (nl >= 0) {
        // Multi-line: format each line's own text, so every marker pair
        // opens and closes on one line.
        _wrapEachLine(c, s, e, mark, close);
        return;
      }
      if (s == e) return;
    }

    // Sub and super are mutually exclusive on the same text. Nesting them
    // would emit `~^x^~`, which the grammar reads as neither (the inner run
    // is never re-scanned), so the markers would be visible forever — the
    // same failure the whole command was rewritten to stop producing.
    // Applying one over the other therefore SWAPS the run's markers, which is
    // also what a person means by "no, make it the other one".
    final opposite = _oppositeMark[mark];
    if (opposite != null) {
      final other = _runAround(t, s, e, opposite);
      if (other != null) {
        pushUndo();
        final inner = t.substring(other.open + other.strip, other.close);
        c.value = TextEditingValue(
          text: t.replaceRange(
              other.open, other.close + other.strip, '$mark$inner$close'),
          selection: TextSelection(
              baseOffset: other.open + mark.length,
              extentOffset: other.open + mark.length + inner.length),
          composing: TextRange.empty,
        );
        _commitActiveEditor();
        notifyListeners();
        return;
      }
    }

    pushUndo();
    // Ask the GRAMMAR what encloses this range rather than searching for the
    // marker characters. `*` is a prefix of `**`, so a plain string search
    // found the inner asterisk of a bold run and "un-italicised" it — the
    // caret inside `**word**` plus Ctrl+I produced `*word*`.
    final run = _runAround(t, s, e, mark);
    if (run != null) {
      final inner = t.substring(run.open + run.strip, run.close);
      c.value = TextEditingValue(
        text: t.replaceRange(run.open, run.close + run.strip, inner),
        selection: TextSelection(
            baseOffset: (s - run.strip).clamp(0, t.length),
            extentOffset: (e - run.strip).clamp(0, t.length)),
        composing: TextRange.empty,
      );
    } else {
      final wrapped = _wrapRun(t.substring(s, e), mark, close);
      c.value = TextEditingValue(
        text: t.replaceRange(s, e, wrapped),
        selection: TextSelection(
            baseOffset: s + mark.length,
            extentOffset: s + wrapped.length - close.length),
        composing: TextRange.empty,
      );
    }
    _commitActiveEditor();
    notifyListeners();
  }

  /// Wrap each line of a multi-line selection separately, skipping blanks
  /// and keeping each line's own leading/trailing space outside the markers.
  void _wrapEachLine(
      TextEditingController c, int s, int e, String mark, String close) {
    final t = c.text;
    final region = t.substring(s, e);
    final out = <String>[];
    for (final line in region.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        out.add(line);
        continue;
      }
      final lead = line.substring(0, line.indexOf(trimmed[0]));
      final tail = line.substring(lead.length + trimmed.length);
      out.add('$lead${_wrapRun(trimmed, mark, close)}$tail');
    }
    final next = out.join('\n');
    c.value = TextEditingValue(
      text: t.replaceRange(s, e, next),
      selection: TextSelection(baseOffset: s, extentOffset: s + next.length),
      composing: TextRange.empty,
    );
    _commitActiveEditor();
    notifyListeners();
  }

  static const _markKinds = <String, MdInline>{
    '**': MdInline.bold,
    '*': MdInline.italic,
    '++': MdInline.underline,
    '~~': MdInline.strike,
    '`': MdInline.code,
    '==': MdInline.highlight,
    '~': MdInline.subscript,
    '^': MdInline.superscript,
  };

  /// The mark that must come OFF when this one goes on. Only sub/superscript
  /// have one: nothing else in the grammar is mutually exclusive.
  static const _oppositeMark = <String, String>{'~': '^', '^': '~'};

  /// Marks whose grammar forbids whitespace between the markers — see the
  /// long note on `_sub`/`_sup` in markdown/md_syntax.dart.
  static const _noSpaceMarks = <String>{'~', '^'};

  /// Wrap [s] in [mark]…[close], one pair per WORD when the mark cannot span
  /// a space.
  ///
  /// Selecting two words and pressing Ctrl+= would otherwise write
  /// `~hello world~`, which no renderer matches — permanently visible tildes,
  /// exactly the bug class this command exists to avoid. `~hello~ ~world~`
  /// looks identical on the page and actually renders.
  static String _wrapRun(String s, String mark, String close) =>
      _noSpaceMarks.contains(mark)
          ? s.replaceAllMapped(
              RegExp(r'\S+'), (m) => '$mark${m.group(0)}$close')
          : '$mark$s$close';

  /// [pendingMarks] applied to a freshly typed [s], with where the caret then
  /// belongs — the one-shot half of the WYSIWYG toggle.
  ///
  /// It lives here beside [_wrapRun] rather than in the input formatter that
  /// calls it, because every rule about where a marker may legally sit is
  /// here: a run opens and closes on ONE line, a marker may not sit against
  /// whitespace, and `~`/`^` take one pair per word. A second copy of those
  /// in the formatter is how the two would drift apart.
  ///
  /// Returns null when there is nothing the grammar can wrap, which is the
  /// formatter's signal to drop the queue and let the keystroke through.
  ({String text, int caret})? applyPendingMarks(String s) {
    if (pendingMarks.isEmpty || s.isEmpty || s.contains('\n')) return null;
    final lead = s.length - s.trimLeft().length;
    final trail = s.length - s.trimRight().length;
    // Whitespace alone: `** **` matches nothing, so there is no wrap to make.
    if (lead + trail >= s.length) return null;
    final core = s.substring(lead, s.length - trail);
    // Pasted text can arrive with its own spaces around it. They stay OUTSIDE
    // the markers — that is the flanking rule, and `** hi **` is the same
    // permanently-visible-asterisks bug by another route.
    var wrapped = core;
    var open = 0;
    for (final m in pendingMarks) {
      wrapped = _wrapRun(wrapped, m, m);
      open += m.length;
    }
    // One pair per word leaves every run already closed, so the caret goes
    // after the lot; a single run is still open, so it goes INSIDE, which is
    // what makes the next keystroke extend the run rather than follow it.
    final perWord = pendingMarks.any(_noSpaceMarks.contains) &&
        RegExp(r'\s').hasMatch(core);
    return (
      text: s.substring(0, lead) + wrapped + s.substring(s.length - trail),
      caret: lead + (perWord ? wrapped.length : open + core.length),
    );
  }

  /// The run of [mark]'s kind enclosing [s]..[e], with how many characters to
  /// strip from each end to remove exactly that mark.
  ///
  /// Stripping is kind-aware: turning bold off inside `***word***` removes
  /// two asterisks a side and leaves `*word*` still italic, rather than
  /// removing the lot.
  static ({int open, int close, int strip})? _runAround(
      String t, int s, int e, String mark) {
    final want = _markKinds[mark];
    if (want == null) return null;
    final lineStart = lineStartOf(t, s);
    final lineEnd = math.max(lineStart, lineEndOf(t, e));
    var scan = t.substring(lineStart, lineEnd);
    var base = lineStart;
    var lo = s - lineStart, hi = e - lineStart;
    // DESCEND. `allMatches` only yields outermost runs, so with the caret in
    // the `it` of `**bold *it* end**` the italic was never seen: the bold run
    // was skipped for being the wrong kind and the toggle wrapped `it` a
    // second time, producing `**bold **it** end**` — which then re-reads as
    // one bold run with a literal `**` inside it and two visible asterisks.
    // Re-scanning the enclosing match's inner text finds the nested one.
    for (var depth = 0; depth < 8; depth++) {
      MdMatch? enclosing;
      RegExpMatch? enclosingMatch;
      for (final m in mdInlineRe.allMatches(scan)) {
        final c = classifyInline(m);
        final isBoth = c.kind == MdInline.boldItalic &&
            (want == MdInline.bold || want == MdInline.italic);
        final innerStart = m.start + c.openLen, innerEnd = m.end - c.closeLen;
        if (lo < innerStart || hi > innerEnd) continue;
        if (c.kind == want || isBoth) {
          // `***` minus bold is `*`; minus italic is `**`.
          final strip = isBoth ? (want == MdInline.bold ? 2 : 1) : c.openLen;
          return (
            open: base + m.start + (isBoth ? c.openLen - strip : 0),
            close: base + innerEnd,
            strip: strip,
          );
        }
        enclosing = c;
        enclosingMatch = m;
        break;
      }
      if (enclosing == null || enclosingMatch == null) return null;
      // Step inside it and look again.
      final innerStart = enclosingMatch.start + enclosing.openLen;
      base += innerStart;
      lo -= innerStart;
      hi -= innerStart;
      scan = enclosing.inner;
      if (lo < 0 || hi > scan.length) return null;
    }
    return null;
  }

  // ── Ctrl + a marker character ─────────────────────────────────────────────

  /// Which characters the marker chord accepts, and how far each one goes.
  ///
  /// The keys are the characters `cycleMarker` answers to; the value is every
  /// marker WIDTH the grammar will accept for that character, smallest first.
  ///
  /// It is MEASURED, not typed out. For every printable ASCII character we
  /// wrap a probe word in one to four copies and keep the widths that come
  /// back from [mdInlineRe] as a single run covering the whole string with
  /// markers exactly that wide. So the chord's alphabet and its ceiling come
  /// from the same grammar both renderers use, and a branch added to
  /// markdown/md_syntax.dart reaches this chord in the commit that adds it —
  /// which is the entire reason that file exists (it replaced two hand-kept
  /// copies of the grammar that had drifted apart in four places).
  ///
  /// What it measures today, and why each ladder stops where it does:
  ///
  /// * `*` → 1, 2, 3 — italic, bold, bold+italic. A fourth is refused because
  ///   `****x****` cannot match: `_bi`'s `(?![\s*])` sees a fourth asterisk
  ///   and fails at offset 0, so the leftmost match starts at offset 1 and
  ///   leaves a stray asterisk at each end. That is the product owner's own
  ///   "it won't accept the last one".
  /// * `_` → 1, 2 — the underscore spelling of italic and bold. No `___`
  ///   branch exists, and `_bU`'s `(?<![\w\\])` refuses to start on the
  ///   second underscore of a run.
  /// * `~` → 1, 2 — the interesting one: the ladder crosses TWO marks,
  ///   subscript then strikethrough. That is not a compromise, it is what
  ///   "add one more marker" literally does — `~x~` plus a tilde a side IS
  ///   `~~x~~`. A third is refused (`~~~x~~~` closes one tilde early).
  /// * `^` → 1 superscript, `` ` `` → 1 code, `$` → 1 inline maths. Each
  ///   caps at one because its inner class excludes its own marker.
  /// * `=` → 2 highlight and `+` → 2 underline: ladders that START at two,
  ///   because `=x=` and `+x+` are not marks at all. One press therefore has
  ///   to write both characters, or none.
  static final Map<String, List<int>> markerChordLadders = _measureLadders();

  static Map<String, List<int>> _measureLadders() {
    // One word character. Short enough that the match either covers the whole
    // probe or obviously does not, and word-shaped so the flanking guards
    // (`(?![\s*])`) and the no-whitespace rule on `~`/`^` are both satisfied —
    // a probe with a space in it would report `~` as having no ladder at all.
    const probe = 'x';
    final out = <String, List<int>>{};
    for (var code = 0x21; code <= 0x7e; code++) {
      final ch = String.fromCharCode(code);
      final widths = <int>[];
      // Four, so the width ABOVE the highest legal one is always tried: the
      // ceiling has to be observed failing, not assumed.
      for (var n = 1; n <= 4; n++) {
        final mark = ch * n;
        final s = '$mark$probe$mark';
        final m = mdInlineRe.firstMatch(s);
        // `firstMatch` is leftmost, so `m.start != 0` is exactly the
        // `****x****` failure — the grammar found emphasis, but one asterisk
        // in, with punctuation left over on both sides.
        if (m == null || m.start != 0 || m.end != s.length) continue;
        final c = classifyInline(m);
        // …and these three are the rest of the ceilings: `~~~x~~~` matches
        // `~~~x~~` so `m.end` is short, `` ``x`` `` closes on the second
        // backtick, and a link or colour match has mismatched marker widths.
        if (c.openLen == n && c.closeLen == n && c.inner == probe) {
          widths.add(n);
        }
      }
      if (widths.isNotEmpty) out[ch] = widths;
    }
    return out;
  }

  /// The outermost run around [s]..[e] whose markers are made of [ch], plus
  /// the TOTAL marker width of every enclosing run made of [ch].
  ///
  /// The total, and not just the outermost run's own width, is what makes the
  /// ladder safe. The caret inside the `it` of `**bold *it* end**` already
  /// carries three asterisks a side, and a fourth would write
  /// `**bold **it** end**` — which the grammar re-reads as one bold run with a
  /// literal `**` inside it, i.e. two asterisks the person can see and cannot
  /// get rid of. Counting three there is what refuses that press.
  ///
  /// Separate from [_runAround] on purpose: that one answers "is this exact
  /// MARK on", using the `_markKinds` table, and has no entry for `_` at all;
  /// this one answers "how many of this CHARACTER am I inside", which is the
  /// only question a ladder can be built from.
  static ({int start, int end, int openLen, int closeLen, int total})?
      _markerRunAround(String t, int s, int e, String ch) {
    final lineStart = lineStartOf(t, s);
    final lineEnd = math.max(lineStart, lineEndOf(t, e));
    var scan = t.substring(lineStart, lineEnd);
    var base = lineStart;
    var lo = s - lineStart, hi = e - lineStart;
    int? outStart, outEnd, outOpen, outClose;
    var total = 0;
    // Descend exactly as _runAround and marksAtCaret do: `allMatches` yields
    // only outermost runs, so a nested one is invisible without re-scanning
    // the enclosing match's inner text.
    for (var depth = 0; depth < 8; depth++) {
      MdMatch? enclosing;
      RegExpMatch? em;
      for (final m in mdInlineRe.allMatches(scan)) {
        final c = classifyInline(m);
        if (lo < m.start + c.openLen || hi > m.end - c.closeLen) continue;
        enclosing = c;
        em = m;
        break;
      }
      if (enclosing == null || em == null) break;
      final open = enclosing.openLen;
      // Symmetric markers only, and made of this character: a link's `](url)`
      // tail and a colour's `{{#rrggbb ` head are not ladders.
      if (open > 0 &&
          open == enclosing.closeLen &&
          scan.substring(em.start, em.start + open) == ch * open) {
        total += open;
        outStart ??= base + em.start;
        outEnd ??= base + em.end;
        outOpen ??= open;
        outClose ??= enclosing.closeLen;
      }
      final innerStart = em.start + open;
      base += innerStart;
      lo -= innerStart;
      hi -= innerStart;
      scan = enclosing.inner;
      if (lo < 0 || hi > scan.length) break;
    }
    if (outStart == null) return null;
    return (
      start: outStart,
      end: outEnd!,
      openLen: outOpen!,
      closeLen: outClose!,
      total: total,
    );
  }

  /// Ctrl + a Markdown marker character: style what gets typed next in that
  /// marker, and press it again to add a layer, as far as the grammar goes.
  /// With a selection it wraps the selection, and with the caret inside a run
  /// it widens that run — both where they always were.
  ///
  /// Returns **false** when [ch] is not a marker character the grammar uses,
  /// which is how the shell knows to leave that keystroke completely alone.
  /// A chord that swallowed every Ctrl+punctuation would take Ctrl+letter
  /// accelerators and dead keys away from the field.
  ///
  /// The progression is deliberately NOT read from the text on screen: the
  /// markers are invisible in the editor, so "press again for bold" has to be
  /// decided from the grammar's own view of what encloses the caret, the same
  /// way [marksAtCaret] lights the toolbar.
  bool cycleMarker(String ch) {
    final ladder = markerChordLadders[ch];
    if (ladder == null) return false;
    final ae = activeEditor;
    // Recognised, but nowhere to put it. Still handled: the alternative is a
    // stray marker character landing in a code cell, where `**` is
    // multiplication and not bold — the same reason wrapSelection refuses.
    if (ae == null || !_writesMarkdown(ae.block)) return true;
    final c = ae.controller;
    final sel = c.selection;
    if (!sel.isValid) return true;
    final t = c.text;
    final run = _markerRunAround(t, sel.start, sel.end, ch);
    // Nothing selected and no run to climb: the ladder is climbed in the
    // QUEUE rather than in the text, so this chord means "what I type next"
    // exactly as Ctrl+B now does ([pendingMarks]). The rung it is standing
    // on is however many of this character are already queued.
    final onQueue = run == null &&
        sel.isCollapsed &&
        pendingMarkBlockId == ae.block.id &&
        pendingMarkAt == sel.start;
    final have = run?.total ?? (onQueue ? _queuedWidth(ch) : 0);
    var next = -1;
    for (final w in ladder) {
      if (w > have) {
        next = w;
        break;
      }
    }
    // Top of the ladder: do nothing, and specifically do not write the
    // markers anyway. A marker pair no renderer matches is punctuation the
    // person can see and cannot delete in one press — the whole bug class
    // wrapSelection was rewritten to stop producing.
    if (next < 0) return true;
    if (run == null) {
      // A real selection is wrapped where it sits. Handed to wrapSelection,
      // which already owns selection trimming, the multi-line case, the
      // per-word wrap for marks that cannot span a space and the
      // sub/superscript swap — a second copy of any of that is precisely how
      // this chord would drift away from Ctrl+B.
      if (!sel.isCollapsed) {
        wrapSelection(ch * next);
        return true;
      }
      // A bare caret climbs the queue instead, one rung per press.
      if (pendingMarkBlockId != ae.block.id || pendingMarkAt != sel.start) {
        pendingMarks = {};
        pendingMarkAt = sel.start;
        pendingMarkBlockId = ae.block.id;
      }
      pendingMarkCaret = sel.start;
      pendingMarks.removeWhere((m) => _allSame(m, ch));
      pendingMarks.add(ch * next);
      notifyListeners();
      return true;
    }
    pushUndo();
    final inner = t.substring(run.start + run.openLen, run.end - run.closeLen);
    final mark = ch * next;
    final text = t.replaceRange(run.start, run.end, '$mark$inner$mark');
    // The caret keeps its own character. Only the OPENING marker grew ahead of
    // it — the run encloses the selection, so the caret is always past that
    // marker and never inside it.
    final shift = next - run.openLen;
    c.value = TextEditingValue(
      text: text,
      selection: TextSelection(
        baseOffset: (sel.baseOffset + shift).clamp(0, text.length),
        extentOffset: (sel.extentOffset + shift).clamp(0, text.length),
      ),
      composing: TextRange.empty,
    );
    _commitActiveEditor();
    notifyListeners();
    return true;
  }

  /// Which inline marks apply at the caret — what lights the toolbar up.
  ///
  /// With markers collapsed to nothing, the buttons are the ONLY thing that
  /// can tell a person whether the next thing they type will be bold, which
  /// is why "just have it appear in the toolbar as on" is the whole ask.
  Set<MdInline> marksAtCaret() {
    final ae = activeEditor;
    if (ae == null || !_writesMarkdown(ae.block)) return const {};
    final sel = ae.controller.selection;
    if (!sel.isValid) return const {};
    final t = ae.controller.text;
    final lineStart = t.lastIndexOf('\n', sel.start > 0 ? sel.start - 1 : 0) + 1;
    var lineEnd = t.indexOf('\n', sel.end);
    if (lineEnd < 0) lineEnd = t.length;
    if (lineStart > lineEnd) return const {};
    var scan = t.substring(lineStart, lineEnd);
    var lo = sel.start - lineStart, hi = sel.end - lineStart;
    final out = <MdInline>{};
    // Descend, so a mark NESTED inside another still lights its button — the
    // italic in `**bold *it* end**` read as off the instant you applied it.
    for (var depth = 0; depth < 8; depth++) {
      MdMatch? inner;
      var innerAt = -1;
      for (final m in mdInlineRe.allMatches(scan)) {
        final c = classifyInline(m);
        final s0 = m.start + c.openLen, e0 = m.end - c.closeLen;
        if (lo < s0 || hi > e0) continue;
        out.add(c.kind);
        inner = c;
        innerAt = s0;
        break;
      }
      if (inner == null) break;
      lo -= innerAt;
      hi -= innerAt;
      scan = inner.inner;
      if (lo < 0 || hi > scan.length) break;
    }
    // Bold+italic lights BOTH buttons — it is both, and a person pressing
    // Ctrl+B on it expects the bold to come off.
    if (out.contains(MdInline.boldItalic)) {
      out..add(MdInline.bold)..add(MdInline.italic);
    }
    // A queued style (nothing typed since Ctrl+B) lights the button too —
    // otherwise the one moment this exists to serve, right after pressing
    // it, is the one moment the toolbar shows nothing changed.
    if (pendingMarkBlockId == ae.block.id &&
        pendingMarkAt == sel.start &&
        sel.isCollapsed) {
      for (final m in pendingMarks) {
        final kind = _kindOfMark(m);
        if (kind == null) continue;
        out.add(kind);
        // Same rule as above: queued `***` is both, and both buttons say so.
        if (kind == MdInline.boldItalic) {
          out..add(MdInline.bold)..add(MdInline.italic);
        }
      }
    }
    return out;
  }

  /// Turn the selected lines into a list of [kind], or back into prose.
  ///
  /// Routed through the list engine rather than pasting a literal prefix, so
  /// it keeps indentation (`  item` became `-   item` before, losing the
  /// level), swaps a marker instead of stacking one (the bullet button used
  /// to destroy a checkbox), numbers a new ordered list 1, 2, 3 instead of
  /// writing `1. ` onto every line, and leaves the caret with its words
  /// instead of teleporting it to the end of the region.
  void toggleList(ListKind kind) {
    final ae = activeEditor;
    if (ae == null || !_writesMarkdown(ae.block)) return;
    final c = ae.controller;
    if (!c.selection.isValid) return;
    pushUndo();
    c.value = toggleListOverSelection(c.value, kind);
    _commitActiveEditor();
    notifyListeners();
  }

  /// Toggle a line prefix (headings, quotes) on the selected lines.
  void toggleLinePrefix(String prefix, {bool exclusive = true}) {
    final ae = activeEditor;
    if (ae == null || !_writesMarkdown(ae.block)) return;
    final c = ae.controller;
    final sel = c.selection;
    if (!sel.isValid) return;
    pushUndo();
    final t = c.text;
    final s = math.min(sel.baseOffset, sel.extentOffset);
    final e = math.max(sel.baseOffset, sel.extentOffset);
    // `lineStartOf`, not a hand-rolled lastIndexOf: with the caret at offset
    // 0 of text beginning with a newline, the old arithmetic produced a start
    // AFTER the end and `substring` threw a RangeError on the spot.
    final lineStart = lineStartOf(t, s);
    final lineEnd = math.max(lineStart, lineEndOf(t, e));
    final region = t.substring(lineStart, lineEnd);
    final stripRe = exclusive
        ? RegExp(r'^(#{1,3} |- \[[ xX]\] |[-*] |\d+\. |> )')
        : RegExp('^${RegExp.escape(prefix)}');
    final lines = region.split('\n');
    final allHave = lines.every((l) => l.startsWith(prefix));
    final out = [
      for (final l in lines)
        allHave
            ? l.substring(prefix.length)
            : '$prefix${l.replaceFirst(stripRe, '')}'
    ].join('\n');
    c.text = t.replaceRange(lineStart, lineEnd, out);
    c.selection = TextSelection.collapsed(
        offset: math.min(lineStart + out.length, c.text.length));
    _commitActiveEditor();
    notifyListeners();
  }

  /// The style of the caret's line, as its Markdown prefix: `# `, `## `,
  /// `### `, `> `, or '' for normal text. What the Style field shows.
  String lineStyleAtCaret() {
    final ae = activeEditor;
    if (ae == null || !_writesMarkdown(ae.block)) return '';
    final c = ae.controller;
    if (!c.selection.isValid) return '';
    final t = c.text;
    final at = math.min(c.selection.baseOffset, c.selection.extentOffset)
        .clamp(0, t.length);
    final line = t.substring(lineStartOf(t, at), lineEndOf(t, at));
    final h = mdHeadingRe.firstMatch(line);
    if (h != null) return '${h.group(1)} ';
    if (line.startsWith('> ')) return '> ';
    return '';
  }

  /// Set the selected lines to one style from the Style menu: [prefix] is
  /// `# `, `## `, `### `, `> `, or '' for normal text.
  ///
  /// A menu SETS where a button toggles: choosing Heading 2 on a line that is
  /// already Heading 2 leaves it so, rather than taking it off as
  /// [toggleLinePrefix] would.
  void setLineStyle(String prefix) {
    if (prefix.isEmpty) {
      final current = lineStyleAtCaret();
      if (current.isNotEmpty) toggleLinePrefix(current);
      return;
    }
    if (lineStyleAtCaret() == prefix) return;
    toggleLinePrefix(prefix);
  }

  /// **A line across the page, below the caret's line** (`---`).
  ///
  /// On an empty line the line goes there instead, so pressing it on a blank
  /// line does not leave a gap above the rule. The caret lands on the line
  /// after it, ready to carry on writing.
  void insertLineBelow() {
    final ae = activeEditor;
    if (ae == null || !_writesMarkdown(ae.block)) return;
    final c = ae.controller;
    if (!c.selection.isValid) return;
    final t = c.text;
    final at = math.max(c.selection.baseOffset, c.selection.extentOffset)
        .clamp(0, t.length);
    final ls = lineStartOf(t, at);
    final le = lineEndOf(t, at);
    final empty = t.substring(ls, le).trim().isEmpty;
    final hasNext = le < t.length;
    final String text;
    final int caret;
    if (empty) {
      text = t.replaceRange(ls, le, hasNext ? '---' : '---\n');
      caret = ls + 4;
    } else {
      text = t.replaceRange(le, le, hasNext ? '\n---' : '\n---\n');
      caret = le + 5;
    }
    pushUndo();
    c.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: caret.clamp(0, text.length)),
      composing: TextRange.empty,
    );
    _commitActiveEditor();
    notifyListeners();
  }

  /// The marks Clear formatting takes off. Not code, links, maths or the
  /// objects in a line: those are what the words ARE, not how they look.
  static const _clearable = <MdInline>{
    MdInline.colour,
    MdInline.boldItalic,
    MdInline.bold,
    MdInline.italic,
    MdInline.strike,
    MdInline.highlight,
    MdInline.highlightColour,
    MdInline.underline,
    MdInline.subscript,
    MdInline.superscript,
  };

  /// **Clear formatting**: every mark and colour off the selection, or off
  /// the word the caret is in. The words stay exactly as they were; only the
  /// markers around them go. A run that is partly selected is cleared whole,
  /// because a run cannot be split without writing new markers.
  ///
  /// Returns false when there was nothing to clear.
  bool clearFormatting() {
    final ae = activeEditor;
    if (ae == null || !_writesMarkdown(ae.block)) return false;
    final c = ae.controller;
    if (!c.selection.isValid) return false;
    var t = c.text;
    var s = math.min(c.selection.baseOffset, c.selection.extentOffset)
        .clamp(0, t.length);
    var e = math.max(c.selection.baseOffset, c.selection.extentOffset)
        .clamp(0, t.length);
    final collapsed = s == e;
    var changed = false;
    // A run opens and closes on one line, so the lines the selection covers
    // hold every run it can touch. One run at a time, outermost first, until
    // none is left: taking off `**` can uncover an `*` inside it.
    for (var guard = 0; guard < 400; guard++) {
      final ls = lineStartOf(t, s);
      final le = lineEndOf(t, e);
      ({int a, int z, MdMatch k})? hit;
      for (final m in mdInlineRe.allMatches(t.substring(ls, le))) {
        final k = classifyInline(m);
        if (!_clearable.contains(k.kind)) continue;
        final a = ls + m.start, z = ls + m.end;
        final touches = collapsed ? a <= s && s <= z : a < e && z > s;
        if (touches) {
          hit = (a: a, z: z, k: k);
          break;
        }
      }
      if (hit == null) break;
      final (:a, :z, :k) = hit;
      final inner = t.substring(a + k.openLen, z - k.closeLen);
      t = t.replaceRange(a, z, inner);
      int shift(int p) => p <= a
          ? p
          : p >= z
              ? p - k.openLen - k.closeLen
              : (p - k.openLen).clamp(a, a + inner.length);
      s = shift(s);
      e = shift(e);
      changed = true;
    }
    pendingMarks = {};
    pendingMarkAt = null;
    pendingMarkCaret = null;
    pendingMarkBlockId = null;
    if (!changed) {
      notifyListeners();
      return false;
    }
    pushUndo();
    c.value = TextEditingValue(
      text: t,
      selection: TextSelection(baseOffset: s, extentOffset: e),
      composing: TextRange.empty,
    );
    _commitActiveEditor();
    notifyListeners();
    return true;
  }

  // ── Block clipboard (internal, Ctrl+C/X/V when not typing) ────────────

  String? _blockClipboard;

  /// The notebook the block clipboard was filled in. Its pictures, PDFs and
  /// ink live there, so a paste anywhere else carries them across
  /// ([_carryClipboardBlobs]).
  String? _blockClipboardNotebook;

  /// What a block copy put on the clipboard, as JSON. For the test that
  /// checks an inline table travels WITH its block — the payload lives in the
  /// block's own content, so it either rides along or it is lost.
  @visibleForTesting
  String? get debugBlockClipboard => _blockClipboard;
  bool get canPasteBlocks => _blockClipboard != null;

  /// **The app's own paste into the writing being edited** — cut boxes as the
  /// objects they are, a picture as a picture — set by the shell. Returns
  /// false when it is plain text after all, and the field pastes it itself.
  /// A card's side answers its own editing keys (see `OwnEditingKeys`), so
  /// without asking this its Ctrl+V only ever pasted plain text: a code block
  /// cut from the page arrived as Markdown.
  bool Function()? pasteIntoWriting;

  /// When the block clipboard was filled (ms since epoch), and what the
  /// SYSTEM clipboard's plain text was at that same moment. Together they
  /// let a canvas Ctrl+V answer "which clipboard is newer?" — the OS cannot
  /// be asked when its text arrived, but if at paste time it still holds the
  /// very text it held when the blocks were copied, that text is the OLDER
  /// of the two. Without this, cutting an equation block and pressing Ctrl+V
  /// resurrected the `$…$` its own Ctrl+C had left on the system clipboard
  /// earlier, instead of bringing back the block just cut.
  int _blockClipboardAt = 0;
  Future<String?>? _systemTextWhenCopied;

  /// Reads the system clipboard's plain text for the newer-clipboard check.
  /// A function field so tests can stand in a fake — the test harness has no
  /// real clipboard to read.
  @visibleForTesting
  Future<String?> Function() readSystemClipboardText = _systemPlainText;

  static Future<String?> _systemPlainText() async {
    // Defensive to the bone: this runs as a side effect of COPYING, and a
    // clipboard that cannot be read (a headless test, a platform channel not
    // yet up, another app holding the clipboard open on Windows) must never
    // turn Ctrl+C into an error. A null snapshot only means the
    // newer-clipboard check stands down and the old paste order applies.
    try {
      final clipboard = SystemClipboard.instance;
      if (clipboard == null) return null; // unsupported platform
      final reader = await clipboard.read();
      if (!reader.canProvide(Formats.plainText)) return null;
      return await reader.readValue(Formats.plainText);
    } catch (_) {
      return null;
    }
  }

  void copySelectedBlocks() {
    if (selectedIds.isEmpty) return;
    copyBlocks([
      for (final b in blocks)
        // An arrow between two copied shapes comes with them, chosen or not:
        // a marquee round a chart is about the chart.
        if (selectedIds.contains(b.id) ||
            (b.type == BlockType.connector &&
                selectedIds.contains(flowFrom(b).id) &&
                selectedIds.contains(flowTo(b).id)))
          standaloneCopy(b)
    ]);
  }

  /// [b] as it can be put down somewhere else. An arrow is written with both
  /// ends where they are now, because a paste may not bring its shapes.
  Block standaloneCopy(Block b) {
    if (b.type != BlockType.connector || !blocks.contains(b)) return b;
    final path = flow.pathOf(b);
    return framedArrow(
        Block.fromJson(
            jsonDecode(jsonEncode(b.toJson())) as Map<String, dynamic>),
        path);
  }

  /// Put [copied] on the clipboard, as Openote's own boxes and as text for
  /// other apps: the selection, or a box from an earlier version. Pasting
  /// gives them new ids, so a copy never answers for the original.
  void copyBlocks(List<Block> copied) {
    if (copied.isEmpty) return;
    _blockClipboard = jsonEncode([for (final b in copied) b.toJson()]);
    _blockClipboardNotebook = notebookId;
    _blockClipboardAt = DateTime.now().millisecondsSinceEpoch;
    // Kept as a Future rather than its value: Ctrl+X → Ctrl+V can land
    // before the clipboard write completes, and the paste decision awaits the
    // snapshot instead of racing it.
    //
    // **What the system clipboard holds right after this copy.** The blocks
    // are written there as Markdown and HTML, so the text IS the snapshot and
    // nothing has to be read back. Only when nothing could be written (no text
    // form, no clipboard) does the snapshot fall back to reading whatever is
    // there, which is the case the older-clipboard check was built for.
    final snapshot = () async {
      final written = await writeBlocksToSystemClipboard(this, copied);
      return written ?? await readSystemClipboardText();
    }();
    _systemTextWhenCopied = snapshot;
    notifyListeners();
  }

  /// Completes once a copy's write to the system clipboard has finished, so a
  /// paste that follows straight after reads the copy and not what was there.
  Future<void> settleBlockClipboard() async {
    try {
      await _systemTextWhenCopied;
    } catch (_) {}
  }

  /// Should a canvas Ctrl+V paste OUR copied blocks instead of the plain
  /// text the system clipboard offers right now?
  ///
  /// True only when the blocks are the newer of the two: the system still
  /// holds exactly what it held when the blocks were copied, so nothing has
  /// been copied since and a paste means the blocks. Text that differs from
  /// the snapshot must have arrived AFTER the copy, and fresh text — like a
  /// fresh screenshot — is what the person most recently chose, so it wins.
  Future<bool> blockClipboardIsNewer(String? systemTextNow) async {
    if (_blockClipboard == null || _blockClipboardAt == 0) return false;
    final snapshot = _systemTextWhenCopied;
    if (snapshot == null) return false;
    return _sameClipboardText(systemTextNow, await snapshot);
  }

  /// Line endings and trailing space differ between what was written and what
  /// the platform hands back; the words do not.
  static bool _sameClipboardText(String? a, String? b) {
    if (a == null || b == null) return a == b;
    String n(String s) => s.replaceAll('\r\n', '\n').trim();
    return n(a) == n(b);
  }

  void cutSelectedBlocks() {
    copySelectedBlocks();
    removeSelected();
  }

  /// **What the copied boxes read as inside a paragraph**, or null when one
  /// of them has no writing to put there.
  ///
  /// The owner: *"if i cut a box, begin editing another box and attempt to
  /// paste it within another box, it just pastes whatever is in my clipboard.
  /// Id ideally like it to paste the contents of that box into the box im
  /// currently editing."*
  ///
  /// So a box pasted into a box becomes its writing: a paragraph's own text
  /// (tables and pictures included), a code box as a fence, an equation as
  /// `$$…$$`, a picture as its reference on a line of its own. Several boxes
  /// paste in the order they sit on the page, blank line between, which is
  /// how they read down the page already.
  ///
  /// **Null for a box with nothing to write**: handwriting, a graph, a board,
  /// a page window, an attachment, a flashcard. There is no honest text for
  /// those, and pasting the ones that do have text while quietly dropping the
  /// rest would lose work. ALL or nothing — the caller says so and pastes
  /// them on the canvas instead, which is where they can go.
  ///
  /// Atoms get fresh ids (Data Model §2 rule 3: an import mints), because the
  /// payload is copied into the destination block beside its reference.
  ({String text, Map<String, dynamic> atoms})? blockClipboardAsText() {
    final raw = _blockClipboard;
    if (raw == null) return null;
    final List<Block> list;
    try {
      list = [
        for (final j in (jsonDecode(raw) as List))
          Block.fromJson((j as Map).cast<String, dynamic>())
      ];
    } catch (_) {
      return null;
    }
    if (list.isEmpty) return null;
    // Reading order, the same sort the Markdown projection uses.
    list.sort((a, b) {
      final dy = a.y.compareTo(b.y);
      return dy != 0 ? dy : a.x.compareTo(b.x);
    });
    final atoms = <String, dynamic>{};
    final parts = <String>[];
    for (final b in list) {
      final part = _blockAsText(b, atoms);
      if (part == null) return null;
      if (part.trim().isNotEmpty) parts.add(part.trimRight());
    }
    if (parts.isEmpty) return null;
    return (text: parts.join('\n\n'), atoms: atoms);
  }

  /// One box's writing, collecting any atoms into [atoms] under fresh ids.
  /// Null when the box has none.
  String? _blockAsText(Block b, Map<String, dynamic> atoms) {
    switch (b.type) {
      case BlockType.text:
        var text = b.content['text'] as String? ?? '';
        for (final a in InlineAtom.allIn(b.content).values) {
          final fresh = newId();
          atoms[fresh] = a.copyWith(id: fresh).toJson();
          text = text.replaceAll(
              '${InlineAtom.scheme}${a.id}', '${InlineAtom.scheme}$fresh');
        }
        return text;
      case BlockType.code:
        // **The code block itself**, not fenced text: the same object a card
        // holds, drawn by the same view, with its language and any output.
        // So a code block cut from the page and pasted into a card (or into a
        // paragraph) is still that code block.
        final fresh = newId();
        atoms[fresh] = InlineAtom(
          id: fresh,
          type: 'code',
          content: Map<String, dynamic>.of(b.content),
        ).toJson();
        return InlineAtom(id: fresh, type: 'code', content: const {})
            .reference('code');
      case BlockType.math:
        final latex = b.content['latex'] as String? ?? '';
        return latex.isEmpty ? '' : '\$\$\n$latex\n\$\$';
      case BlockType.image:
        // The in-flow form, which is the one shape a picture has on a page.
        final blob = b.content['blob'] as String? ?? '';
        if (blob.isEmpty) return '';
        final w = b.w.round(), h = (b.h ?? 0).round();
        final size = h > 0 ? ' =${w}x$h' : '';
        return '![]($blob$size)';
      case BlockType.table:
        // A table BLOCK is the importer's shape; the app converts it to a
        // paragraph carrying an atom on open, and that is what to paste.
        final asText = tableBlockAsText(b, madeIn: kAppVersion);
        return asText == null ? null : _blockAsText(asText, atoms);
      case BlockType.flashcard:
        // A card box (until its page is upgraded) pastes as the card object
        // it is about to become, not as its Markdown.
        final asText = upgradeCardBox(b, madeIn: kAppVersion);
        return asText == null ? null : _blockAsText(asText.block, atoms);
      case BlockType.ink:
      case BlockType.graph:
      case BlockType.chart:
      case BlockType.board:
      case BlockType.embed:
      case BlockType.file:
      case BlockType.substitute:
      case BlockType.frame:
      // A flowchart is a drawing. Its words alone would lose what joins them.
      case BlockType.shape:
      case BlockType.connector:
        return null;
      case BlockType.unknown:
        // A box written by a NEWER Openote. Its `rawType` and content are
        // carried through untouched (Data Model §3.2), and inventing text for
        // something we cannot read would be the one way to lose it — so this
        // refuses, and the caller pastes it on the canvas, where it survives.
        return null;
    }
  }

  /// **Paste the copied boxes INTO the paragraph being edited**, as writing.
  /// False when there is nothing to paste or one of them has no text form
  /// ([blockClipboardAsText]), so the caller can fall back.
  bool pasteBlocksIntoText() {
    final ae = activeEditor;
    if (ae == null || ae.block.type != BlockType.text) return false;
    final projected = blockClipboardAsText();
    if (projected == null) return false;
    _carryClipboardBlobs(_blockClipboard!);
    // ONE undo step for the whole paste, and it is taken BEFORE the atoms are
    // written. It used to be taken inside the insert, which runs after — so
    // the snapshot Ctrl+Z restored already contained the pasted payloads, and
    // undo gave back the text while leaving a table's or a picture's data
    // behind in the block for good.
    pushUndo();
    // The objects go to the store, and the save that follows the insert puts
    // each beside the reference that names it, wherever the writing keeps
    // its objects: the paragraph's map, or the card's own when the caret is
    // in a card. One rule for both, the one typing and pasting text follow.
    var text = projected.text;
    for (final e in projected.atoms.entries) {
      final a = InlineAtom.fromJson(e.value);
      if (a == null) continue;
      if (a.type == 'card' && writingInCard) {
        // **A card pasted into a card arrives as its words**, question then
        // answer: a card never holds a card, and a reference left with
        // nothing behind it would read "update Openote to see the card". Its
        // own objects (a code block, a table) come with it, through the store.
        final r = InlineAtom.rangeIn(text, a.id);
        if (r != null) {
          final words = [a.content['front'], a.content['back']]
              .map((s) => '${s ?? ''}'.trim())
              .where((s) => s.isNotEmpty)
              .join('\n');
          text = text.replaceRange(r.start, r.end, words);
        }
        InlineAtom.allIn(a.content).values.forEach(rememberAtom);
        continue;
      }
      rememberAtom(a);
    }
    insertTextAtActiveCursor(text, recordUndo: false);
    return true;
  }

  /// **A paste into another notebook brings its pictures with it.**
  ///
  /// A copied box names its picture, PDF or handwriting by hash, and the bytes
  /// live in the notebook it was copied in. Pasted into a different notebook,
  /// the box named bytes nothing there held: a blank where the picture was,
  /// on this computer and on every device the notebook syncs to. So before the
  /// boxes land, every blob they name that this notebook lacks is copied over
  /// from the source — content-addressed, so the hash, and every reference to
  /// it, stays the same.
  ///
  /// Best effort per blob: a source notebook that has since been removed, or
  /// bytes it never had, leave that one picture as blank as it was before
  /// rather than refusing the paste.
  void _carryClipboardBlobs(String raw) {
    final from = _blockClipboardNotebook;
    final to = notebookId;
    if (from == null || to == null || from == to) return;
    final wanted = <String, String>{}; // bare hash -> mime
    void want(Object? h, String mime) {
      if (h is! String || h.isEmpty) return;
      wanted.putIfAbsent(h.replaceFirst('sha256:', '').toLowerCase(), () => mime);
    }
    try {
      for (final j in (jsonDecode(raw) as List)) {
        final c = ((j as Map)['content'] as Map?)?.cast<String, dynamic>();
        if (c == null) continue;
        final mime = c['mime'];
        want(c['blob'], mime is String ? mime : 'application/octet-stream');
        want(c['pdf'], 'application/pdf');
        for (final ref in InkStorage.refsOf(c)) {
          want(ref, inkMimeType);
        }
      }
    } catch (_) {
      return; // not ours to repair; the paste itself will say no
    }
    // Pictures inside text, a table's cells or any other payload are written
    // as `sha256:<hex>` wherever they sit.
    for (final m in _sha256Ref.allMatches(raw)) {
      want(m.group(1), 'application/octet-stream');
    }
    for (final e in wanted.entries) {
      try {
        if (_repo.getBlob(to, e.key) != null) continue;
        final bytes = _repo.getBlob(from, e.key);
        if (bytes == null) continue;
        importBlob(to, bytes, e.value);
      } catch (err) {
        debugPrint('[openote] could not carry blob ${e.key} across: $err');
      }
    }
  }

  static final _sha256Ref = RegExp(r'sha256:([0-9a-fA-F]{64})');

  /// **Where a paste puts the box, so the grip is under the pointer.** The move
  /// bar is the 16px strip ABOVE a box (from `y - 16` to `y`), and its grip is
  /// 12px in from the box's left edge. Putting the box's own corner on the
  /// pointer left the bar above it, so the hand had to move up before it could
  /// grab; this puts the box 8px below the pointer and 12px to its left, which
  /// is the middle of the grip. Paste, then drag, in one motion.
  static const double pasteBarOffset = 8;
  static const double pasteGripOffset = 12;

  /// Where a paste with no usable pointer goes: the spot the first box takes on
  /// an empty page, otherwise the left margin a small gap under the lowest box
  /// so nothing overlaps.
  Offset _pasteDefaultOrigin() {
    if (blocks.isEmpty) return const Offset(pageLeftMargin, contentTop);
    var bottom = contentTop;
    for (final b in blocks) {
      final h = b.h ?? renderSizes[b.id]?.height ?? estimatedHeight(b);
      if (b.y + h > bottom) bottom = b.y + h;
    }
    return Offset(pageLeftMargin, bottom + gridSize * 2);
  }

  /// The pointer in page coordinates, or null when it is outside the canvas or
  /// not known — the caller then uses the default placement.
  Offset? pointerOnPage() {
    final p = canvas.pointer;
    final v = canvas.viewport;
    if (p == null || v.isEmpty) return null;
    if (p.dx < 0 || p.dy < 0 || p.dx > v.width || p.dy > v.height) return null;
    final page = canvas.screenToPage(p);
    if (page.dx < 0 || page.dy < 0 || page.dx > pageProps.pageWidth) {
      return null;
    }
    return page;
  }

  void pasteBlocks({Offset? at}) {
    final raw = _blockClipboard;
    if (raw == null) return;
    pushUndo();
    _carryClipboardBlobs(raw);
    final list = (jsonDecode(raw) as List)
        .map((j) => Block.fromJson((j as Map).cast<String, dynamic>()))
        .toList();
    // **Where the paste lands.** At [at] when there is one — the pointer — with
    // the group's top-left there, so the move bar sits under the pointer and
    // the paste can be dragged on from where the hand already is. Without one,
    // under the lowest box at the left margin (or where the first box goes on
    // an empty page). Either way the boxes keep their positions RELATIVE to
    // each other: they used to be pinned to one point, which stacked a
    // multi-box paste into a single pile.
    final target = at == null
        ? _pasteDefaultOrigin()
        : Offset(at.dx - pasteGripOffset, at.dy + pasteBarOffset);
    _putCopies(list, target);
  }

  /// Put boxes that came from somewhere else on the page, as copies with their
  /// top-left at [at]. One step of undo.
  void putCopies(List<Block> list, Offset at) {
    if (list.isEmpty) return;
    pushUndo();
    _putCopies(list, at);
  }

  void _putCopies(List<Block> list, Offset target) {
    // Fresh identities (Data Model §2 rule 3), offset placement. The clone
    // goes THROUGH toJson/fromJson rather than a hand-picked constructor
    // call: rebuilding field-by-field silently dropped everything the
    // hand-picking forgot — rotation, z, frameId, and worst, `rawType` +
    // `unknownFields`, so pasting a block a NEWER build had written
    // destroyed its type on the spot (the exact loss Block.rawType exists
    // to prevent). The format is the copy, the way it is the API.
    var minX = double.infinity, minY = double.infinity;
    for (final src in list) {
      if (src.x < minX) minX = src.x;
      if (src.y < minY) minY = src.y;
    }
    // Not snapped: the paste lands exactly where the pointer put it, because
    // a snap of up to half a grid square is enough to move the grip out from
    // under the hand. The default origin is the left margin and stays there.
    final shift = Offset(target.dx - minX, target.dy - minY);
    final newIds = <String>[];
    final oldToNew = <String, String>{};
    // One map for the whole paste, so blocks that shared a group still share
    // one afterwards.
    final oldToNewGroup = <String, String>{};
    for (final src in list) {
      final fresh = Block.fromJson({
        ...jsonDecode(jsonEncode(src.toJson())) as Map<String, dynamic>,
        'id': newId(),
      });
      // A `groupId` is a link WITHIN the pasted selection, so rule 3 remaps it
      // rather than carrying it: the copies become their own group. Carried
      // verbatim — which is what cloning through `toJson` does by default —
      // they would join the group they were copied from, and the next drag of
      // the original would walk the copies across the page with it. Copy part
      // of a group and the paste is a group of just that part.
      final g = fresh.groupId;
      if (g != null) fresh.groupId = oldToNewGroup.putIfAbsent(g, newId);
      fresh.x = src.x + shift.dx;
      fresh.y = src.y + shift.dy;
      if (fresh.type == BlockType.ink) {
        final dx = fresh.x - src.x, dy = fresh.y - src.y;
        for (final sj in (fresh.content['strokes'] as List)) {
          final m = (sj as Map);
          m['id'] = newId();
          m['x'] = [for (final v in (m['x'] as List)) (v as num) + dx];
          m['y'] = [for (final v in (m['y'] as List)) (v as num) + dy];
        }
      }
      shiftFlowEnds(fresh, shift.dx, shift.dy);
      clampBlockToPage(fresh);
      blocks.add(fresh);
      newIds.add(fresh.id);
      oldToNew[src.id] = fresh.id;
    }
    _relinkGraphs(oldToNew);
    // Pasting one member of a group gives it a fresh id nothing else shares,
    // which is a group of one — not a group.
    _tidyGroups();
    selectMany(newIds);
    markDirty();
  }

  /// Keeps a graph or substitute block pointing at the equation it was made
  /// from when that equation is copied or cut.
  ///
  /// Two cases that want opposite answers. COPY an equation together with its
  /// graph and the copy must follow the COPY — otherwise changing the new
  /// numbers moves nothing, and changing the old ones quietly rewrites the new
  /// graph as well. CUT an equation and paste it back and its graph, still
  /// sitting on the page, is pointing at an id that no longer exists, so the
  /// paste adopts it. Copying a graph on its OWN is left alone on purpose:
  /// two windows onto one equation is a thing people do want. A substitute
  /// block follows the exact same rule — it is the graph's sibling for one
  /// point rather than a curve.
  void _relinkGraphs(Map<String, String> oldToNew) =>
      relinkGraphsIn(blocks, oldToNew);

  /// [_relinkGraphs] over any list of blocks: a page copy relinks the copy's
  /// own blocks before they are written.
  static void relinkGraphsIn(List<Block> blocks, Map<String, String> oldToNew) {
    if (oldToNew.isEmpty) return;
    relinkFlow(blocks, oldToNew);
    final live = {for (final b in blocks) b.id};
    final pasted = oldToNew.values.toSet();
    for (final b in blocks) {
      final key = switch (b.type) {
        BlockType.graph || BlockType.substitute => 'from',
        // A chart and the table it follows, the same.
        BlockType.chart => 'table',
        _ => null,
      };
      if (key == null) continue;
      final from = b.content[key];
      if (from is! String) continue;
      final now = oldToNew[from];
      if (now == null) continue;
      if (pasted.contains(b.id) || !live.contains(from)) {
        b.content[key] = now;
      }
    }
  }

  // ── Z-order (context menu) ─────────────────────────────────────────────

  void bringToFront(String id) {
    final b = blocks.where((b) => b.id == id).firstOrNull;
    if (b == null || blocks.isEmpty) return;
    pushUndo();
    b.z = blocks.map((e) => e.z).reduce(math.max) + 1;
    updateBlock(b);
  }

  void sendToBack(String id) {
    final b = blocks.where((b) => b.id == id).firstOrNull;
    if (b == null || blocks.isEmpty) return;
    pushUndo();
    b.z = blocks.map((e) => e.z).reduce(math.min) - 1;
    updateBlock(b);
  }

  // True while the in-page title field is focused (suppresses tool shortcuts).
  bool titleEditing = false;
  void setTitleEditing(bool v) {
    titleEditing = v;
    notifyListeners();
  }

  // Find (TEXT-7)
  bool findOpen = false;
  String findQuery = '';
  List<String> findMatches = [];
  int findIndex = 0;

  // Save & undo
  Timer? _saveDebounce;
  bool _dirty = false;
  int _saveRevision = 0;
  Future<void>? _saveInFlight;
  bool get hasUnsavedChanges => _dirty;
  /// Undo and redo steps: a [PageStep] for the open page, a JSON string for
  /// a step on the tree (a node made, deleted or moved, a notebook binned, a
  /// merge).
  final List<Object> _undo = [];
  final List<Object> _redo = [];
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty || autoFixRedo != null;

  /// Puts back the automatic fix that Ctrl+Z has just taken back (see
  /// `_LiveMarkdownSession._armRedo`). Redo asks it first; it declines, and is
  /// spent, once the text has moved on.
  bool Function()? autoFixRedo;

  // ── Document engine (Rust core, optional) ─────────────────────────────

  /// Human-readable label for the active engine, shown in the status bar
  /// ("Rust core vX" or "Dart engine").
  String get engineLabel => engine.label;

  /// Content hash of the most recently saved page (Rust core only); drives the
  /// status-bar chip. Null on the pure-Dart engine.
  String? get pageContentHash => engine.lastSavedHash;

  /// Bring the workspace up.
  ///
  /// [notebookPath], when given, is the notebook Openote was launched to open
  /// — `openote Physics.onote`, or a double-click on it in the file manager.
  /// It is resolved HERE, in front of the last-session restore, rather than by
  /// opening the last notebook and switching afterwards: switching would open
  /// two notebooks' worth of pages and replay two op logs to show one of them,
  /// and the user would watch the wrong notebook appear first.
  Future<void> init({String? notebookPath}) async {
    // Session restore (§7a.5): theme, custom colours, per-page views, last loc.
    final tm = _repo.getSetting('themeMode') as String?;
    if (tm != null) themeMode = ThemeMode.values.asNameMap()[tm] ?? themeMode;
    // An id this build does not know (a newer Openote wrote it), or one that
    // belongs to the other slot, falls back to that slot's default rather
    // than crashing — appearanceById's own rule, same as themeMode above.
    lightAppearance = appearanceById(
        _repo.getSetting('appearanceLight') as String?, Brightness.light);
    darkAppearance = appearanceById(
        _repo.getSetting('appearanceDark') as String?, Brightness.dark);
    uiLocale = parseLocale(_repo.getSetting('uiLocale') as String?);
    final nsw = _repo.getSetting('navSectionsW');
    if (nsw is num) navSectionsW = nsw.toDouble().clamp(96, 220);
    for (final k in SidePanelKind.values) {
      // Review writing was the first panel that could be resized, and kept its
      // width under a name of its own; read that if there is nothing newer.
      final w = _repo.getSetting('panelW.${k.name}') ??
          (k == SidePanelKind.review ? _repo.getSetting('reviewPanelW') : null);
      if (w is num) {
        _panelW[k] = w.toDouble().clamp(kPanelMin, kPanelMax).toDouble();
      }
    }
    final rss = _repo.getSetting('panelSheetShare') ??
        _repo.getSetting('reviewSheetShare');
    if (rss is num) {
      panelSheetShare =
          rss.toDouble().clamp(kPanelSheetMin, kPanelSheetMax).toDouble();
    }
    final npw = _repo.getSetting('navPagesW');
    if (npw is num) navPagesW = npw.toDouble().clamp(140, 320);
    final nc = _repo.getSetting('navCollapsed');
    if (nc is bool) navCollapsed = nc;
    final nsc = _repo.getSetting('navSectionsCollapsed');
    if (nsc is bool) navSectionsCollapsed = nsc;
    final lcl = _repo.getSetting('lastCodeLanguage');
    if (lcl is String && lcl.isNotEmpty) lastCodeLanguage = lcl;
    final rd = _repo.getSetting('recentDiagrams');
    if (rd is List) recentDiagrams = rd.whereType<String>().take(4).toList();
    final rcl = _repo.getSetting('recentCodeLanguages');
    if (rcl is List) {
      recentCodeLanguages = [
        for (final r in rcl)
          if (r is String && r.isNotEmpty) r
      ].take(kRecentCodeLanguages).toList();
    } else if (lastCodeLanguage != 'text') {
      // Before Recent existed only the last pick was kept; it starts the list.
      recentCodeLanguages = [lastCodeLanguage];
    }
    loadCollapsedState();
    final slp = _repo.getSetting('sectionLastPage');
    if (slp is Map) {
      slp.forEach((k, v) {
        if (k is String && v is String) _sectionLastPage[k] = v;
      });
    }
    final as = _repo.getSetting('autoSync');
    if (as is bool) autoSync = as;
    final sc = _repo.getSetting('spellCheck');
    if (sc is bool) spellCheckEnabled = sc;
    final gc = _repo.getSetting('grammarCheck');
    if (gc is bool) {
      grammarCheckEnabled = gc;
    } else if (sc is bool && !sc) {
      // Someone who switched spell check OFF before grammar existed asked for no
      // underlines at all. Grammar is new, so it follows that choice until they
      // say otherwise, rather than arriving switched on under them.
      grammarCheckEnabled = false;
    }
    final ac = _repo.getSetting('autoCorrect');
    if (ac is bool) autoCorrectEnabled = ac;
    final acap = _repo.getSetting('autoCapitalize');
    if (acap is bool) autoCapitalizeEnabled = acap;
    final sl = _repo.getSetting('spellLanguage');
    if (sl is String && kSpellLanguages.contains(sl)) spellLanguage = sl;
    final fd = _repo.getSetting('festiveDecorations');
    if (fd is bool) festiveDecorations = fd;
    final us = _repo.getSetting('uiScale');
    if (us is num && kUiScales.contains(us.toDouble())) {
      uiScale = us.toDouble();
      uiScaleNotifier.value = uiScale;
    }
    final crw = _repo.getSetting('codeRunWarning');
    if (crw is int) codeRunWarningDismissed = crw;
    final am = _repo.getSetting('angleMode');
    mathAngleMode = am == 'rad' ? AngleMode.radians : AngleMode.degrees;
    onboardingSeen = _repo.getSetting('onboardingSeen') == true;
    // Personal dictionary: workspace-scoped and deliberately NOT synced — one
    // person's jargon shouldn't become everyone's on a shared notebook.
    final lw = _repo.getSetting('learnedWords');
    if (lw is List) loadLearnedWords(lw.cast<String>());
    final wi = _repo.getSetting('writingIgnored');
    if (wi is List) writingIgnored.addAll(wi.whereType<String>());
    onLearnedChanged = (words) => _repo.setSetting('learnedWords', words);
    final mi = _repo.getSetting('mirrors');
    if (mi is Map) {
      var moved = false;
      mi.forEach((k, v) {
        if (v is! List) return;
        final list = <MirrorTarget>[];
        for (final t in v) {
          final m = MirrorTarget.fromJson(t);
          if (m == null) continue;
          if (isUntouchedOldDefault(m, t)) {
            moved = true;
            list.add(m.copyWith(
                keepVersions: MirrorTarget.defaultBackupKeep,
                every: MirrorTarget.defaultBackupEvery));
          } else {
            list.add(m);
          }
        }
        _mirrors['$k'] = list;
      });
      if (moved) _saveMirrors();
    }
    // Backups no longer carry the Git history; take it out of the ones that
    // did. In the background, after start-up, until it has finished once.
    // Not in the test suite (`default_backup_switch.dart`), so no test ends
    // with this timer pending.
    if (backupTidyOn && _repo.getSetting(_backupsGitDroppedKey) != true) {
      _backupTidyTimer = Timer(const Duration(seconds: 20),
          () => unawaited(_dropGitFromBackups()));
    }
    loadSyncRoots();
    _startSyncStatusPolling();
    study.load();
    planner.load();
    // Armed only once state is restored: the scheduler's first act is to catch
    // up on what came due while Openote was closed, and it can only know that
    // after the reminders have been read.
    planner.startScheduler();
    final fav = _repo.getSetting('favourites');
    if (fav is List) _favourites.addAll(fav.cast<String>());
    final rec = _repo.getSetting('recentPages');
    if (rec is List) _recents.addAll(rec.cast<String>());
    penSeenHere = _repo.getSetting('penSeenHere') == true;
    final pb = _repo.getSetting('penButton') as String?;
    if (pb != null) {
      penButton = PenButtonAction.values.asNameMap()[pb] ?? penButton;
    }
    final sbi = _repo.getSetting('sidebarIcons');
    if (sbi is bool) sidebarIcons = sbi;
    keepRunning = _repo.getSetting('keepRunning') == true;
    keepRunningNoted = _repo.getSetting('keepRunningNoted') == true;
    final hte = _repo.getSetting('holdToErase');
    if (hte is bool) holdToErase = hte;
    final ste = _repo.getSetting('scribbleToErase');
    if (ste is bool) scribbleToErase = ste;
    final hfs = _repo.getSetting('holdForShape');
    if (hfs is bool) holdForShape = hfs;
    final aus = _repo.getSetting('autoShapes');
    if (aus is bool) autoShapes = aus;
    final td = _repo.getSetting('touchDrawing') as String?;
    if (td != null) {
      touchDrawing = TouchDrawing.values.asNameMap()[td] ?? touchDrawing;
    }
    final pp = _repo.getSetting('penProximity');
    // `penProximity` was a stored setting and is now always on. Read and
    // discarded rather than left to rot in the file: a value nothing consults
    // is a trap for the next person to read this.
    if (pp is bool) {
      // ignore: dead_code
    }
    // Detached: binding a port must never gate the app opening.
    unawaited(_restoreMcp());
    unawaited(checkForAppUpdate());
    final cc = _repo.getSetting('customColors');
    if (cc is List) customColors.addAll(cc.cast<String>());
    final vm = _repo.getSetting('viewMemory');
    if (vm is Map) {
      vm.forEach((k, v) {
        if (v is List && v.length == 3) {
          _viewMemory[k as String] = [for (final x in v) (x as num).toDouble()];
        }
      });
    }
    final lp = _repo.getSetting('lastPageByNotebook');
    if (lp is Map) {
      lp.forEach((k, v) {
        if (k is String && v is String) _lastPageOf[k] = v;
      });
    }
    final lastNb = _repo.getSetting('lastNotebook') as String?;
    // A workspace with no notebooks at all shouldn't happen — Repository.open
    // seeds one — but `first` on an empty list throws, which would turn an
    // odd registry into a startup that shows only an error screen. Making one
    // is always better than refusing to start.
    if (_repo.notebooks.isEmpty) await _repo.createNotebook(strings.defaultNotebookName);
    // A notebook named on the command line beats the last session's. Placed
    // after `loadSyncRoots` above, because adopting a notebook out of a synced
    // folder records that folder — and before the choice below, because being
    // handed a notebook IS the choice.
    String? asked;
    if (notebookPath != null && joinLinkParts(notebookPath.trim()) != null) {
      // Launched by an `openote://join` link: the app comes up as it was and
      // the shell asks to join once it is drawn.
      pendingJoinLink = joinLinkParts(notebookPath.trim());
    } else if (notebookPath != null && isOpenoteFilePath(notebookPath.trim())) {
      // Launched by double-clicking an Openote file: the app comes up as it
      // was, and the shell opens the file as a new notebook once it is drawn.
      pendingOpenoteFile = notebookPath.trim();
    } else if (notebookPath != null && notebookPath.trim().isNotEmpty) {
      // Through [_resolveHandedPath], NOT [_resolveNotebookFile]: cold start
      // must open exactly what a double-click into a running app would.
      // Feeding the raw path to the container sniff is how launching Openote
      // by double-clicking a notebook folder's pointer file — the association
      // Windows actually has — was told "That file isn't an Openote notebook"
      // about the user's own notebook, while a running app opened it fine.
      final resolved = await _resolveHandedPath(notebookPath);
      asked = resolved.ref?.id;
      // A path that could not be opened must not end the launch: the app comes
      // up on the last notebook, and the shell says what happened to the one
      // that was asked for. Refusing to start because a shortcut points at a
      // moved file is the silent-no-op's louder cousin.
      pendingOpenNotice = resolved.problem ??
          (resolved.copied
              ? _copiedInNotice(resolved.ref!, notebookPath)
              : null);
    }
    notebookId = asked ??
        (_repo.notebooks.any((n) => n.id == lastNb)
            ? lastNb!
            : _repo.notebooks.first.id);
    // **One unreadable notebook must not be the end of the app.**
    //
    // Everything below assumes the chosen notebook opens: the recycle-bin
    // sweep, `reloadNodes`, the page load. When it does not — a container on a
    // drive that has gone, a file another program is holding, an I/O error the
    // operating system will not explain — the whole launch used to die on the
    // first of them, on an error screen offering nothing but the stack. The
    // notes were never in danger and the OTHER notebooks were all fine; the
    // app simply refused to open.
    //
    // So: try the notebook, and if the container will not answer, say so in
    // words and fall back to one that will. Landing in a working notebook with
    // a notice beats a dead window every time, and `pendingOpenNotice` is the
    // surface that already exists for exactly this sentence.
    final trouble = notebookOpenProblem(notebookId!);
    if (trouble != null) {
      final stuck = notebookId!;
      final fallback = _repo.notebooks
          .where((n) => n.id != stuck)
          .map((n) => n.id)
          .where((id) => _repo.notebookOpenError(id) == null)
          .firstOrNull;
      pendingOpenNotice ??= trouble;
      // Null is a legitimate answer: every notebook is unreadable, which is
      // its own (rare, alarming) story. The shell already draws the empty
      // state, and the notice says why it is empty — which is strictly more
      // than a crash said.
      notebookId = fallback;
      if (fallback != null) _repo.setSetting('lastNotebook', fallback);
    }
    if (notebookId == null) {
      nodes = const [];
      return;
    }
    // Clear out anything that has outlived the recycle-bin retention window.
    //
    // **Never fatal.** This is housekeeping: it deletes rows that are already
    // past thirty days, and skipping it costs exactly one launch's worth of
    // tidiness because the next launch runs it again. It was unguarded, so a
    // notebook whose container would not open took the whole app down with a
    // raw `SqliteException` on a screen with no way forward — reported from a
    // real build, where the app could not start at all because a sweep of the
    // recycle bin failed. The rule the handed-path branch above already states
    // ("a path that could not be opened must not end the launch") is the same
    // rule here, and it applies far more obviously to a chore nobody asked
    // for.
    try {
      await _repo.purgeExpiredNotebooks(scopeFor: _scopeForRemoval);
    } catch (e) {
      debugPrint('[openote/store] could not purge expired notebooks: $e');
    }
    try {
      _repo.purgeExpiredNodes(notebookId!);
    } catch (e) {
      debugPrint('[openote/store] could not purge expired nodes: $e');
    }
    reloadNodes();
    // Startup does NOT go through _loadNotebook — it opens the last notebook
    // inline — so the gate has to be rehydrated here as well. Both paths, or
    // the lock is only as good as which door you came in by.
    reloadProtection();
    reloadGit();
    // Replay the open notebook's log in a background isolate, starting now.
    // This used to happen synchronously inside `_startWatching` on the first
    // frame — for a freshly imported notebook that is a multi-megabyte log,
    // and it was most of "the app is locked up for the first few seconds
    // after launching".
    unawaited(warmRecorder(notebookId!));
    // **A notebook in a Drive folder is brought up to date on launch, the way
    // switching to it does.** Only switching did: opening the app straight onto
    // one looked at the folder never (the first pull is what starts the half
    // minute round of looking and sending), and showed nothing to say it was
    // being read. Marked as opening before the first frame, so the screens say
    // so. Left to the notebooks in a Drive folder: that is where the first look
    // is a trip to another server.
    final nbStart = notebookId!;
    final startsInFolder = isFolderNotebook(nbStart);
    if (startsInFolder) _foldWhenWarm(nbStart);
    // Watch for other devices once the notebook is open.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_startWatching());
      if (_disposed) return;
      _followServerNotebook(nbStart);
      _resumeServerJoins();
    });
    final firstPage = selectPage(_pageToOpenIn(nbStart,
        orElse: _repo.getSetting('lastPage') as String?));
    if (startsInFolder && _needsFirstFold(nbStart)) {
      // A joined notebook that was never read in all the way (the app was closed
      // in the middle of joining) waits for that to finish before it shows a
      // page, and the launch must not wait on a server for it: the screens show
      // "opening" meanwhile.
      unawaited(firstPage.catchError((Object e) {
        debugPrint('[openote/folder] first page: $e');
      }));
    } else {
      await firstPage;
    }
  }

  // ── Per-page view memory (§7a.5) ───────────────────────────────────────

  final Map<String, List<double>> _viewMemory = {};

  List<double>? viewFor(String id) => _viewMemory[id];

  /// Record the current view as [id]'s remembered one.
  ///
  /// The same thing leaving a page does, reachable by name so a test can open
  /// a page already scrolled — which is the one state in which an unmeasured
  /// block can be culled and stay culled. See `PageCanvas._cullRect`.
  @visibleForTesting
  void rememberViewForTest(String id) =>
      _viewMemory[id] = [canvas.scale, canvas.offset.dx, canvas.offset.dy];

  void _rememberView() {
    final id = pageId;
    if (id == null) return;
    _viewMemory[id] = [canvas.scale, canvas.offset.dx, canvas.offset.dy];
    if (_viewMemory.length > 300) _viewMemory.remove(_viewMemory.keys.first);
  }

  void _persistSession() {
    _repo.setSetting('viewMemory', _viewMemory);
    _repo.setSetting('lastNotebook', notebookId);
    _repo.setSetting('lastPage', pageId);
    final nb = notebookId, pid = pageId;
    if (nb != null && pid != null) _lastPageOf[nb] = pid;
    // A notebook that has been removed has nowhere to be returned to.
    _lastPageOf.removeWhere((id, _) => !notebooks.any((n) => n.id == id));
    _repo.setSetting('lastPageByNotebook', Map.of(_lastPageOf));
  }

  /// **The page each notebook was left on**, by notebook id.
  ///
  /// v1.0.2 #14: *"The last open page is not remembered when switching
  /// notebooks, though it survives closing the app."* Because there was ONE
  /// place for it. `lastPage` is a single workspace setting: startup read it,
  /// but a switch never did — [_loadNotebook] opened the first page — and
  /// that first page was then saved over it. So leaving a notebook forgot
  /// where you were in it, and only the notebook open at shutdown was
  /// remembered, because it was the only one that ever got to write last.
  ///
  /// Collapsed pages and section groups never had this problem: they are
  /// sets of node ids, ids are unique across notebooks, and nothing clears
  /// them on a switch.
  final Map<String, String> _lastPageOf = {};

  /// Where to open [nb]: the page it was left on while that is still a live
  /// page in it, then [orElse] on the same terms, then its first page.
  ///
  /// Asked of [nodes], so a page deleted or moved to another notebook since
  /// is simply not found, and the notebook opens at its top.
  String? _pageToOpenIn(String nb, {String? orElse}) {
    bool live(String? id) =>
        id != null && nodes.any((n) => n.id == id && n.kind == NodeKind.page);
    final remembered = _lastPageOf[nb];
    if (live(remembered)) return remembered;
    if (live(orElse)) return orElse;
    return nodes.where((n) => n.kind == NodeKind.page).firstOrNull?.id;
  }

  Future<void> _loadNotebook() async {
    reloadNodes();
    // The single funnel every notebook-open goes through — startup, switching,
    // creating, joining — which is why the gate is rehydrated HERE rather than
    // in init(). Before any page is selected: `selectPage` below loads a
    // page's blocks, and it must not load a locked one into an app that has
    // forgotten the lock exists.
    reloadProtection();
    reloadGit();
    // Fold in anything that arrived while this notebook was closed.
    //
    // Nothing did this before, on any path: the watcher only reports files
    // that change while it is running, so another device's log that landed
    // overnight was replayed into the recorder's memory at open and never
    // written to the container. The page then rendered without it, and the
    // next save was diffed against state the container did not have — see the
    // guard in `SyncRecorder.page`, which stops that being destructive.
    //
    // NOT awaited, deliberately. The replay is documented at ~0.5s for a big
    // imported notebook, and it was moved off this path precisely because it
    // was most of "the app is locked up for the first few seconds after
    // launching". `_syncPullLocked` bumps `docRevision` and reloads the open
    // page when it lands, so the content appears a moment later rather than
    // the whole window waiting for it.
    _foldWhenWarm(notebookId!);
    _scheduleHousekeeping(notebookId!);
    // The rest of this notebook's old one-line cards, quietly, nearest first.
    _scheduleCardUpgrade(notebookId!);
    // Re-point the folder watcher at THIS notebook's ops directory.
    //
    // It was armed once at startup and never moved. The retry that could have
    // moved it is guarded on `_watcher == null`, so once startup had armed it
    // on the first notebook it stayed there for the rest of the session —
    // every other notebook's incoming changes went unnoticed until the app was
    // restarted with that one open. `_startWatching` stops the old watcher
    // first, so calling it unconditionally is safe.
    _startWatching();
    // Reset the focused section for the new notebook (selectPage refines it).
    activeSectionId =
        nodes.where((n) => n.kind == NodeKind.section).firstOrNull?.id;
    // Back where you left it — see [_lastPageOf].
    await selectPage(_pageToOpenIn(notebookId!));
  }

  /// **Leaving the open page, before anything about the notebook changes.**
  ///
  /// The empty box the person was in is dropped and the page saved while
  /// `notebookId` still names the notebook the page belongs to. Done after
  /// `notebookId` changed (as `selectPage` does it), the drop marked the old
  /// page dirty and the save wrote `(new notebook, old page id)`.
  /// Save the open page on the way out. False when it could not be saved:
  /// the caller then stays where it is (#66).
  Future<bool> _leaveOpenPage() async {
    _dropEmptyBoxBeingEdited();
    _rememberView();
    return _savedForLeaving();
  }

  /// **#66: a page whose save failed is not left behind.** Leaving replaces
  /// [blocks], and the unsaved page with them; the next successful save (of
  /// the new page) then cleared the error and said "Saved". So leaving is
  /// refused while the page is unsaved and its save failed, as exit is; the
  /// status bar already says why, and the next attempt saves again first.
  Future<bool> _savedForLeaving() async {
    await flushSave();
    if (_dirty && _pageSaveError != null) {
      notifyListeners();
      return false;
    }
    return true;
  }

  Future<void> selectNotebook(String id) async {
    if (!await _leaveOpenPage()) return;
    // The one being left is drawn from its own file now; read it afresh.
    forgetTrees();
    notebookId = id;
    _followServerNotebook(id);
    // Replay this notebook's log in the background now, so the first edit
    // finds a ready recorder instead of paying the replay synchronously.
    unawaited(warmRecorder(id));
    await _loadNotebook();
    // **A backup missed while Openote was closed is taken now**, if one is
    // due and the notebook changed since (restore plan, step C). Backups are
    // otherwise taken on a save, which a notebook only read never has.
    unawaited(runMirrors(id));
    notifyListeners();
  }

  Future<void> createNotebook(String title) async {
    await flushSave();
    // Picked before the notebook exists, so it is the next colour after the
    // ones already in use rather than after its own.
    final colour = nextNotebookColour;
    final ref = await _repo.createNotebook(title);
    setNotebookColour(ref.id, colour);
    await selectNotebook(ref.id);
  }

  /// Whether the welcome flow has run for this workspace.
  bool onboardingSeen = false;
  void markOnboardingSeen() {
    if (onboardingSeen) return;
    onboardingSeen = true;
    _repo.setSetting('onboardingSeen', true);
  }

  // ── Opening a notebook Openote was HANDED (task 43) ───────────────────
  //
  // Two doors, one funnel: `openote path/to/notebook.onote` from a terminal,
  // and a double-click on a `.onote` in the file manager. The second is the
  // one the audience uses — "a year 10 person wont know … how to run a
  // command in their terminal" — so every answer below is a sentence, not an
  // exception. The technical half (which path, which error) goes in
  // [OpenNotebookResult.details], which the UI keeps behind an Advanced fold.

  /// The notice the shell still has to show about a notebook we were handed:
  /// null on the happy path, because a notebook that opened is its own
  /// confirmation. Cleared by whoever displays it.
  /// Why [nb]'s container will not open, in words, or null when it opens fine.
  ///
  /// The sentences matter as much as the check. A person who reads
  /// `SqliteException(1546): disk I/O error` learns nothing they can act on,
  /// and that is exactly what a real build put in front of one — full screen,
  /// on launch, with the app refusing to start at all. So: name the notebook,
  /// give the causes that are actually likely on a desktop, say what Openote
  /// did about it, and say plainly that the writing is safe — because it is.
  /// The container is a working copy the op log can rebuild; the notes live in
  /// the `.onotebook` folder beside it.
  OpenNotebookResult? notebookOpenProblem(String nb) {
    final e = _repo.notebookOpenError(nb);
    if (e == null) return null;
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    final title = ref?.title ?? strings.navUntitled;
    if (e is NotebookFileMissing) {
      return OpenNotebookResult(
          OpenNotebookOutcome.notFound, strings.openMissing(title),
          details: _openFailureDetails(ref?.file, e));
    }
    return OpenNotebookResult(
        OpenNotebookOutcome.failed, strings.openBusy(title),
        details: _openFailureDetails(ref?.file, e));
  }

  /// The exception, plus what the files it names actually look like right now.
  ///
  /// **Written for the person who has to diagnose this, which is usually the
  /// person it happened to.** "disk I/O error" says nothing on its own; a
  /// container of 0 bytes, or a `-wal` larger than the notebook, or a missing
  /// `.onotebook` folder beside it, each say something quite specific — and
  /// asking a user to go and measure those by hand is asking most of them to
  /// give up. Behind the Advanced fold, so nobody sees it who did not ask.
  static String _openFailureDetails(String? file, Object e) {
    final out = StringBuffer('$e');
    if (file == null) return out.toString();
    out.write('\n\n$file');
    for (final suffix in const ['', '-wal', '-shm']) {
      final f = File('$file$suffix');
      // `statSync` rather than `existsSync` + `lengthSync`: a file that
      // exists but cannot be measured is itself a finding, and two calls
      // could disagree about a file being replaced underneath them.
      try {
        final st = f.statSync();
        out.write(st.type == FileSystemEntityType.notFound
            // stays-english: file diagnostics, under Details
            ? '\n  ${suffix.isEmpty ? '.onote' : suffix}: not there'
            // stays-english: file diagnostics, under Details
            : '\n  ${suffix.isEmpty ? '.onote' : suffix}: ${st.size} B, '
                'modified ${st.modified.toIso8601String()}, mode ${st.modeString()}');
      } catch (err) {
        out.write('\n  ${suffix.isEmpty ? '.onote' : suffix}: unreadable ($err)');
      }
    }
    final logs = Directory('${p.withoutExtension(file)}.onotebook');
    out.write(logs.existsSync()
        // stays-english: file diagnostics, under Details
        ? '\n  .onotebook: present — the writing is here'
        : '\n  .onotebook: MISSING');
    return out.toString();
  }

  /// True once, the first time it is asked, when the list of notebooks was
  /// damaged at start-up and rebuilt (`Repository.workspaceRepaired`). The
  /// shell says so in a toast: "Your notebook list was automatically
  /// repaired". Its four recovery notes were written and never shown.
  bool takeListRepaired() {
    if (!_repo.workspaceRepaired) return false;
    _repo.workspaceRepaired = false;
    return true;
  }

  OpenNotebookResult? pendingOpenNotice;

  /// Open the notebook stored at [path], switching to it if it is one of ours
  /// and adopting it if it is not.
  ///
  /// Never throws for a bad path: the caller is a command line or a
  /// double-click, and both deserve an answer rather than a crash.
  /// An Openote file (`.openote`) we were handed, waiting for the shell to
  /// open it as a new notebook and say, in the reader's language, what
  /// happened. Taken (and cleared) by the shell; see `app_shell.dart`.
  String? pendingOpenoteFile;

  /// Whether [path] names an Openote file rather than a notebook.
  static bool isOpenoteFilePath(String path) =>
      path.toLowerCase().endsWith('.openote');

  /// A server and code from an `openote://join` link, waiting for the shell
  /// to open Join with a code with them filled in. Taken by `app_shell.dart`.
  ({String address, String code})? pendingJoinLink;

  Future<OpenNotebookResult> openNotebookFile(String path) async {
    final link = joinLinkParts(path.trim());
    if (link != null) {
      pendingJoinLink = link;
      notifyListeners();
      return const OpenNotebookResult(OpenNotebookOutcome.opened, '');
    }
    if (isOpenoteFilePath(path)) {
      // Not a notebook to switch to: a file to open as a new one, which needs
      // the screen (a toast in the reader's language), so it is handed on.
      pendingOpenoteFile = path;
      notifyListeners();
      return const OpenNotebookResult(OpenNotebookOutcome.opened, '');
    }
    final resolved = await _resolveHandedPath(path);
    final problem = resolved.problem;
    if (problem != null) {
      pendingOpenNotice = problem;
      notifyListeners();
      return problem;
    }
    final ref = resolved.ref!;
    if (ref.id == notebookId) {
      // Not a failure and not worth a dialog — the notebook they asked for is
      // the one already on screen. Raising the window (the caller's job) is
      // the whole of the right response.
      return OpenNotebookResult(
          OpenNotebookOutcome.alreadyOpen, strings.openAlready(ref.title));
    }
    await selectNotebook(ref.id);
    if (!resolved.copied) {
      notifyListeners();
      return OpenNotebookResult(
          OpenNotebookOutcome.opened, strings.openDone(ref.title));
    }
    final result = _copiedInNotice(ref, path);
    pendingOpenNotice = result;
    notifyListeners();
    return result;
  }

  /// The one place this sentence is written.
  ///
  /// Both entry points — launch and hand-off — have to say it, and two copies
  /// of a user-facing sentence is two copies that drift. It is not decoration:
  /// a notebook opened from outside the workspace is COPIED in, so from that
  /// moment the file the user double-clicked stops receiving their edits.
  /// Saying nothing is how somebody emails a friend the original a week later
  /// and wonders where their work went.
  OpenNotebookResult _copiedInNotice(NotebookRef ref, String from) =>
      OpenNotebookResult(
          OpenNotebookOutcome.copiedIn,
          strings.openCopied(ref.title),
          details: 'Opened: $from\nCopy: ${ref.file}');

  /// What a path Openote was handed MEANS — the one answer for both doors.
  ///
  /// Cold start (`init(notebookPath:)`) and hand-off ([openNotebookFile]) used
  /// to answer this question separately, and only the hand-off knew about
  /// notebook folders and working copies. So double-clicking
  /// `Open this notebook.onotelink` with Openote closed said *"That file isn't
  /// an Openote notebook"* — about the user's own notebook — because the cold
  /// path fed the pointer file straight to the container sniff; and
  /// `openote D:\backup\cache.onote` at cold start adopted a picture-less
  /// clone of Openote's own working copy, bypassing the refusal the hand-off
  /// path has always made. Resolution lives HERE, once; the callers keep only
  /// what genuinely differs between them (switching notebooks and showing the
  /// notice now, versus recording it for the shell to show after startup).
  Future<({NotebookRef? ref, OpenNotebookResult? problem, bool copied})>
      _resolveHandedPath(String path) async {
    // ── v0.17 Step 8b: what arrives here is no longer always a container ────
    //
    // Since decision 2 ("register the folder instead") the thing a person
    // double-clicks is the `.onotebook` DIRECTORY, or the pointer file inside
    // it. Without this branch the sniff below answers `notAFile` and the app
    // says "That's a folder, not a notebook, so there is nothing to open" —
    // about the notebook itself.
    final folder = notebookFolderNamedBy(path);
    if (folder != null) {
      try {
        // Idempotent: a folder already in the registry comes back as the
        // entry it already has, and one in the recycle bin is restored rather
        // than cloned. Nothing is ever `copiedIn` here — the folder they
        // double-clicked IS the notebook and goes on receiving their edits,
        // which is the whole reason the association moved onto it.
        final ref =
            await _repo.adoptLogDirectory(folder, title: _titleOfLogDir(folder));
        // Joining a notebook from a folder is a moment the user tells us
        // where their sync lives — this device's logs go into that folder, so
        // it is a sync root by definition.
        rememberSyncRoot(p.dirname(folder));
        // The container an adopt creates is EMPTY; only the pull makes it a
        // notebook. Pulled here, before any caller switches to it, so that a
        // cold start and a hand-off both deliver notes rather than a blank
        // sidebar that looks exactly like a join that silently failed.
        await syncPull(ref.id);
        return (ref: ref, problem: null, copied: false);
      } catch (e) {
        return (
          ref: null,
          problem: OpenNotebookResult(
              OpenNotebookOutcome.failed, strings.onboardingOpenFailed,
              details: '$folder\n\n$e'),
          copied: false
        );
      }
    }
    // The container is a working copy nobody should be able to open by hand.
    // After Step 7 its `blobs` table is empty, so a clone of one is a notebook
    // with every picture missing that still passes `integrity_check` — and the
    // sniff below would call it a notebook, because a cache satisfies the
    // SQLite magic and the `application_id` exactly as a notebook does.
    if (isOpenoteWorkingCopy(path)) {
      return (
        ref: null,
        problem: OpenNotebookResult(
            OpenNotebookOutcome.notANotebook, strings.openWorkingFile,
            details: path),
        copied: false
      );
    }
    return _resolveNotebookFile(path);
  }

  /// Turn a container path into a registry entry, registering or copying as
  /// required. Callers want [_resolveHandedPath], which answers the folder,
  /// pointer-file and working-copy shapes first — this is its final step.
  ///
  /// `copied` says the notebook was taken INTO the workspace rather than found
  /// there, which is a fact the user has to be told: their edits stop going to
  /// the file they double-clicked.
  Future<({NotebookRef? ref, OpenNotebookResult? problem, bool copied})>
      _resolveNotebookFile(String path) async {
    // Absolute and normalised before anything compares it. `p.equals` against
    // the registry, `p.isWithin` against the workspace and the sniff below all
    // want a real path, and a relative one reaches here whenever the request
    // came from the hand-off file rather than from `notebookPathFromArgs`.
    final abs = p.normalize(p.absolute(path));

    // Ours already? Then nothing is copied, nothing is validated and nothing
    // is created — we just go there. This branch is the common case (the
    // user's notebooks live in the workspace folder), and it has to come
    // FIRST: the notebook that is open right now has its header change
    // sitting in an un-checkpointed WAL, so sniffing it would be the one
    // reading that could call a real notebook a stranger.
    final known = _repo.notebookAt(abs);
    if (known != null) {
      if (_repo.trashedNotebooks.any((n) => n.id == known.id)) {
        // Double-clicking a notebook you deleted is a restore request. The
        // alternative — "that notebook is in the recycle bin" — is a dead end
        // for a user who has the file right in front of them.
        await _repo.restoreNotebook(known.id);
      }
      return (ref: known, problem: null, copied: false);
    }

    final problem = notebookFileProblem(abs);
    if (problem != null) {
      return (ref: null, problem: _describeProblem(problem, abs), copied: false);
    }

    try {
      if (p.isWithin(_repo.workspaceDir.path, abs)) {
        return (
          ref: await _repo.adoptWorkspaceNotebook(abs),
          problem: null,
          copied: false
        );
      }
      final ref = await _repo.openExistingNotebook(abs);
      // Only when the shared log directory is really there. `openExistingNotebook`
      // always POINTS `logDir` at a sibling `.onotebook`, and the onboarding
      // flow — where the user has just browsed to their Drive folder — then
      // records that folder as a sync location. Reaching the same call by
      // double-clicking a notebook a friend emailed would record ~/Downloads
      // as "where my notes sync", which is a lie the sync chip would then
      // repeat every launch.
      if (Directory('${p.withoutExtension(abs)}.onotebook').existsSync()) {
        rememberSyncRoot(p.dirname(abs));
      }
      return (ref: ref, problem: null, copied: true);
    } catch (e) {
      return (
        ref: null,
        problem: OpenNotebookResult(
            OpenNotebookOutcome.failed, strings.onboardingOpenFailed,
            details: '$abs\n\n$e'),
        copied: false
      );
    }
  }

  /// One sentence per way this can go wrong, in the words the app will say.
  OpenNotebookResult _describeProblem(NotebookFileProblem problem, String path) {
    final (outcome, message) = switch (problem) {
      NotebookFileProblem.missing => (
          OpenNotebookOutcome.notFound,
          strings.openGone
        ),
      NotebookFileProblem.notAFile => (
          OpenNotebookOutcome.notANotebook,
          strings.openFolderNotNotebook
        ),
      NotebookFileProblem.unreadable => (
          OpenNotebookOutcome.failed,
          strings.openUnreadable
        ),
      NotebookFileProblem.notANotebook => (
          OpenNotebookOutcome.notANotebook,
          strings.openNotNotebook
        ),
    };
    return OpenNotebookResult(outcome, message, details: path);
  }

  /// Open a `.onote` that already exists on disk — the second-device flow.
  Future<void> openExistingNotebook(String path) async {
    await flushSave();
    // **A `.onotebook` DIRECTORY IS THE NORMAL SHAPE FROM v0.17 ON.** Sharing a
    // notebook now moves only the logs into the folder and leaves the container
    // on the machine that made it (v0.17 plan, Step 4), so what the second
    // device is handed is a directory, not a file. `openExistingNotebook` in
    // the repository cannot serve it — it byte-copies a container — and
    // `adoptLogDirectory` is exactly the path a git clone already uses: create
    // the container empty here and let the first pull fill it in.
    final NotebookRef ref;
    if (Directory(path).existsSync() && p.extension(path) == '.onotebook') {
      ref = await _repo.adoptLogDirectory(path, title: _titleOfLogDir(path));
    } else {
      ref = await _repo.openExistingNotebook(path);
    }
    // Joining a notebook from a folder is the other moment the user tells us
    // where their sync lives — this device's logs go into that folder, so it
    // is a sync root by definition.
    rememberSyncRoot(p.dirname(path));
    await selectNotebook(ref.id);
    // The container an adopt creates is EMPTY; only the pull makes it a
    // notebook. `selectNotebook` alone would show a blank sidebar and look
    // exactly like a join that silently failed.
    await syncPull(ref.id);
    reloadNodes();
    await _loadNotebook();
    notifyListeners();
  }

  /// The name a shared log directory gives itself, or its folder name.
  ///
  /// The manifest is the notebook's own name for itself and it is better than
  /// the directory's: the same reasoning as the git-clone path, where "Year
  /// 12 — Physics" came back as "Year-12-Physics" from the repository name.
  String _titleOfLogDir(String path) {
    try {
      final mf = File(p.join(path, 'manifest.json'));
      if (mf.existsSync()) {
        final j = jsonDecode(mf.readAsStringSync());
        if (j is Map) {
          final t = j['title'];
          if (t is String && t.trim().isNotEmpty) return t.trim();
        }
      }
    } catch (_) {
      // A missing or unreadable manifest is not fatal — the logs are the
      // notebook, and the name is cosmetic.
    }
    return p.basenameWithoutExtension(path);
  }

  Future<void> renameNotebook(String id, String title) async {
    await _repo.renameNotebook(id, title);
    if (!isServerNotebook(id)) {
      _recorderFor(id)?.notebookMeta({'title': title});
    } else if (serverLevel(id) == 'manage') {
      _repo.setSetting('$_nbNamePendingKey$id', title);
      unawaited(_sendName(id));
    }
    notifyListeners();
  }

  // ----- a server notebook's name
  //
  // The server holds it (its list of notebooks), and only someone who manages
  // the notebook may change it for everyone; anyone else's rename stays on
  // their device. The log's title is not the name here: each device of an
  // older app writes its own there at every start, so an old name would come
  // back. A change of it is only a sign to ask the server.

  /// The name picked here that the server has not been told yet.
  static const _nbNamePendingKey = 'nbNamePending:';

  /// The server's name for the notebook, as last taken over.
  static const _nbNameSeenKey = 'nbNameSeen:';

  /// The log titles already asked about, by notebook.
  final Map<String, String> _nameAsked = {};

  Future<void> _sendName(String nb) async {
    final account = serverAccountOf(nb);
    final id = serverNotebookId(nb);
    final name = _repo.getSetting('$_nbNamePendingKey$nb');
    if (account == null || id == null || name is! String) return;
    try {
      await account.manage(
          'PATCH', // stays-english: an HTTP method
          '/api/v1/notebooks/$id',
          body: {'title': name});
    } on ServerProblem catch (e) {
      debugPrint('[openote/server] renaming $id: ${e.code}');
      // Refused for good: the name stays on this device. Anything else is
      // sent again the next time the server's list is read.
      const no = {'forbidden', 'not_found', 'bad_request'};
      if (no.contains(e.code) && !_disposed) _nameSent(nb, name);
      return;
    }
    if (_disposed) return;
    _repo.setSetting('$_nbNameSeenKey$nb', name);
    _nameSent(nb, name);
    // After the server knows it: the other devices see this and ask.
    _recorderFor(nb)?.notebookMeta({'title': name});
    unawaited(pushFolderNow(nb));
  }

  void _nameSent(String nb, String name) {
    final key = '$_nbNamePendingKey$nb';
    // Renamed again meanwhile: that one is on its way too.
    if (_repo.getSetting(key) == name) _repo.setSetting(key, null);
  }

  /// Take over the names in [session]'s list that changed since this device
  /// last saw them, and send any picked here that has not been sent.
  Future<void> _syncNames(ServerAccount account, ServerSession session) async {
    final names = {
      for (final n in session.notebooks)
        if (n case {'id': final String id, 'title': final String t}
            when t.trim().isNotEmpty)
          id: t.trim()
    };
    for (final n in [..._repo.notebooks]) {
      if (!identical(serverAccountOf(n.id), account)) continue;
      final name = names[serverNotebookId(n.id)];
      if (name == null) continue;
      if (_repo.getSetting('$_nbNamePendingKey${n.id}') != null) {
        unawaited(_sendName(n.id));
        continue;
      }
      final key = '$_nbNameSeenKey${n.id}';
      final dir = notebookLogDir(n.id);
      final seen = _repo.getSetting(key) ??
          (dir == null ? null : ServerNotebookState.load(dir).title);
      if (seen == name) continue;
      _repo.setSetting(key, name);
      // Never seen before, so whether it changed is not known: only noted.
      if (seen == null || n.title == name) continue;
      await _repo.renameNotebook(n.id, name);
      navRevision++;
      notifyListeners();
    }
  }

  /// The log of [nb] carries a title other than its name here: somebody may
  /// have renamed it, so the server is asked, once for each title.
  void _askName(String nb, SyncRecorder r) {
    final t = r.state.meta['title'];
    final here = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    if (t is! String || here == null || t == here.title) return;
    if (!isServerNotebook(nb) || _nameAsked[nb] == t) return;
    _nameAsked[nb] = t;
    final account = serverAccountOf(nb);
    if (account == null) return;
    unawaited(() async {
      try {
        final session = await account.ensureSession(again: true);
        if (!_disposed) await _syncNames(account, session);
      } catch (e) {
        debugPrint('[openote/server] name: $e');
        _nameAsked.remove(nb);
      }
    }());
  }

  /// Duplicate a notebook (contents included) without switching to it.
  Future<NotebookRef> duplicateNotebook(String id) async {
    await flushSave(); // the copy is a byte copy — settle pending writes first
    final colour = nextNotebookColour;
    final ref = await _repo.duplicateNotebook(id);
    // The copy is told apart by its colour too: the next one on the wheel.
    setNotebookColour(ref.id, colour);
    notifyListeners();
    return ref;
  }

  /// **Open one dated copy from a backup folder as a new notebook**, without
  /// switching to it. The backup itself is only read.
  ///
  /// Null when the copy holds no notebook file (a backup taken before backups
  /// carried one has only the history), or a picture it lists is missing.
  /// Nothing is guessed in either case.
  Future<NotebookRef?> openBackupAsNewNotebook(String copyDir, String title) async {
    // Unpacked into the workspace's own scratch space, never into the backup.
    final scratch = Directory(p.join(
        _repo.workspaceDir.path, '.cache', 'restore-${newId()}'));
    try {
      final unpacked = await unpackBackup(copyDir, scratch.path);
      if (unpacked == null) return null;
      final colour = nextNotebookColour;
      final ref = await _repo.adoptCopyAsNewNotebook(
          container: unpacked.container, logDir: unpacked.logDir, title: title);
      setNotebookColour(ref.id, colour);
      notifyListeners();
      return ref;
    } finally {
      try {
        if (scratch.existsSync()) await scratch.delete(recursive: true);
      } catch (_) {}
    }
  }

  /// The backup folders of the open notebook that hold copies of it: each
  /// `<backup folder>/<Name>.onotebook`.
  /// Every backup folder on this device that holds at least one dated copy,
  /// for *Restore a backup* (owner, 1 Dec 2026). The notebooks' own backups,
  /// in the bin too, and everything in the default backup folder, which also
  /// holds the copies of notebooks deleted for good: restoring one of those
  /// is what a backup is for.
  List<String> backupFoldersWithCopies() {
    final out = <String>{};
    for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks]) {
      for (final b in _backupPlacesOf(n.id)) {
        out.add(backupHolderOf(b.target, b.notebookDir));
      }
    }
    final own = defaultBackupFolder;
    if (own != null) {
      try {
        for (final d in Directory(own).listSync().whereType<Directory>()) {
          out.add(d.path);
        }
      } catch (_) {}
    }
    return [
      for (final h in out)
        if (datedCopiesIn(h).isNotEmpty) h
    ]..sort((a, b) => p.basename(a).toLowerCase().compareTo(p.basename(b).toLowerCase()));
  }

  List<String> backupFoldersOfOpenNotebook() {
    final nb = notebookId;
    if (nb == null) return const [];
    return [
      for (final b in _backupPlacesOf(nb))
        if (backupCountOf(b.target, b.notebookDir, notebookId: nb) > 0)
          backupHolderOf(b.target, b.notebookDir)
    ];
  }

  /// The folder holding [nb]'s dated copies in the backup at [targetPath],
  /// with how many there are. For the backup's own row in the notebook's
  /// details, where a whole notebook is restored from (owner, 1 Dec 2026:
  /// there was no way to find it).
  ({String holder, int count})? backupCopiesAt(String nb, String targetPath) {
    for (final b in _backupPlacesOf(nb)) {
      if (b.target != targetPath) continue;
      return (
        holder: backupHolderOf(b.target, b.notebookDir),
        count: backupCountOf(b.target, b.notebookDir, notebookId: nb),
      );
    }
    return null;
  }

  ({int sections, int pages}) notebookCounts(String id) =>
      _repo.notebookCounts(id);

  /// Set by [deleteNotebook] when it said no because a server notebook has
  /// changes the server does not hold yet (not because it is the last one).
  bool deleteWasUnsent = false;

  /// Soft-delete a notebook to the recycle bin. Refuses the last one (there's
  /// always somewhere to be). Returns false if it couldn't (only notebook).
  Future<bool> deleteNotebook(String id) async {
    deleteWasUnsent = false;
    if (_repo.notebooks.length <= 1) return false;
    // A server notebook goes to the bin only once the server holds every
    // change made here: the bin empties after 30 days, and then this device's
    // copy is the only one of anything unsent. Same check as Remove from this
    // device.
    if (isServerNotebook(id)) {
      await warmRecorder(id);
      await settleBackgroundWork();
      if (id == notebookId) {
        await flushSave();
        await settleBackgroundWork();
      }
      final bridge = _serverBridgeFor(id);
      if (bridge == null ||
          !await bridge.everythingSent() ||
          _holdsOnlyCopy(id)) {
        deleteWasUnsent = true;
        return false;
      }
    }
    await _leaveOpenPage();
    // **Away from it first, then into the bin.** The other way round left a
    // moment, while the bin was being written, in which the open notebook was
    // one no longer listed: any frame drawn then (the Study and Planner
    // badges, the recycle bin's count) asked it for data and threw, and the
    // window flashed overflow stripes. Found merging notebooks (1 Dec).
    if (id == notebookId) {
      notebookId = _repo.notebooks.firstWhere((n) => n.id != id).id;
      await _loadNotebook();
      _followServerNotebook(notebookId!);
    }
    await _dropServerBridge(id);
    await _repo.trashNotebook(id);
    notifyListeners();
    return true;
  }

  List<NotebookRef> get trashedNotebooks => _repo.trashedNotebooks;

  /// How long trashed items live before auto-deletion (recycle-bin retention).
  int get recycleRetentionDays => Repository.recycleRetentionDays;

  /// Sweep expired recycle-bin entries (notebooks + the current notebook's
  /// nodes). Runs at startup and whenever the recycle bin is opened.
  Future<void> purgeExpiredTrash() async {
    // A notebook whose days run out is deleted permanently, so its backups go
    // too, unless it was only being taken off this device. Where they are is
    // read first, while the notebooks are still listed.
    final before = {
      for (final n in _repo.trashedNotebooks)
        if (_scopeForRemoval(n) != PurgeScope.thisComputerOnly)
          n.id: _backupPlacesOf(n.id)
    };
    await _repo.purgeExpiredNotebooks(scopeFor: _scopeForRemoval);
    final left = {for (final n in _repo.trashedNotebooks) n.id};
    for (final e in before.entries) {
      if (!left.contains(e.key)) await _deleteBackups(e.key, e.value);
    }
    if (notebookId != null) _repo.purgeExpiredNodes(notebookId!);
    _binItems = null;
    notifyListeners();
  }

  /// How far removing [ref] for good reaches when the person did not say.
  ///
  /// A notebook in a shared folder is only ever taken off this computer unless
  /// they explicitly chose "Delete everywhere": the clock running out on the
  /// recycle bin, or a plain "delete permanently", must not remove what other
  /// devices are using.
  PurgeScope _scopeForRemoval(NotebookRef ref) => livesInSharedFolder(ref.id)
      ? PurgeScope.thisComputerOnly
      : PurgeScope.auto;

  /// Whether [id] lives in a shared folder — a cloud folder (Drive, OneDrive,
  /// Dropbox, iCloud…) or any folder another device has written its own log
  /// into — as opposed to this computer's own workspace.
  ///
  /// Asked of live and recycled notebooks alike, and before the click: it
  /// decides whether "delete" is one question or two.
  bool livesInSharedFolder(String id) =>
      cloudNameOf(id) != null || _repo.purgeKeepsSharedFolder(id);

  /// The name of the cloud folder notebook [id] is in, or null when it is in
  /// none Openote knows of. Answers for recycled notebooks too.
  String? cloudNameOf(String id) {
    final ref = [..._repo.notebooks, ..._repo.trashedNotebooks]
        .where((n) => n.id == id)
        .firstOrNull;
    if (ref == null) return null;
    return cloudFolderContaining(ref.logDirPath, also: _syncRoots)?.name;
  }

  Future<void> restoreNotebook(String id) async {
    await _repo.restoreNotebook(id);
    notifyListeners();
  }

  // ── A notebook's colour, whether it is shown, and its place (v1.0.3) ──
  //
  // Owner, 25 Nov: each notebook has its own colour on the eight-colour wheel
  // the sections use, picked for it when it is made; it can be hidden from
  // the sidebar (hiding changes nothing else: it stays open and syncing); and
  // notebooks stay in the order the person puts them, with no pins.

  /// A workspace setting by key, for a screen that keeps a small preference
  /// of its own (the folders the notebook manager does not look in).
  Object? settingValue(String key) => _repo.getSetting(key);

  /// Store a workspace setting; null removes it.
  void setSettingValue(String key, Object? value) {
    _repo.setSetting(key, value);
    notifyListeners();
  }

  static const _nbColourKey = 'nbColour:';
  static const _nbHiddenKey = 'nbHidden';
  static const _nbOrderKey = 'nbOrder';

  /// [nb]'s colour token on the section wheel.
  ///
  /// The notebook's manifest first, so a colour chosen on one device reaches
  /// the others; then this workspace's own record (a notebook with no shared
  /// log yet); then a colour from its place in the list, so a notebook made
  /// before colours existed still has one, steadily.
  String notebookColour(String nb) {
    final store = _bareLog(nb);
    final shared = store?.readManifest()['colour'];
    if (shared is String && _sectionColors.contains(shared)) return shared;
    final local = _repo.getSetting('$_nbColourKey$nb');
    if (local is String && _sectionColors.contains(local)) return local;
    final i = _repo.notebooks.indexWhere((n) => n.id == nb);
    return _sectionColors[(i < 0 ? 0 : i) % _sectionColors.length];
  }

  /// Give [nb] a colour. Kept in this workspace always, and in the notebook's
  /// manifest when it has one, so other devices see it too. A manifest that
  /// cannot be written (a read-only folder) leaves the local colour standing.
  void setNotebookColour(String nb, String token) {
    if (!_sectionColors.contains(token)) return;
    _repo.setSetting('$_nbColourKey$nb', token);
    final store = _bareLog(nb);
    final m = store?.readManifest() ?? const <String, dynamic>{};
    if (store != null && m.isNotEmpty) {
      // A manifest that will not take it leaves the local colour standing.
      store.writeManifest({...m, 'colour': token});
    }
    _shareLook(nb, {'colour': token});
    notifyListeners();
  }

  static const _nbIconKey = 'nbIcon:';

  /// The icon picked for [nb] (`theme/item_icons.dart`), or null for the
  /// notebook's own. Kept where its colour is: the manifest first, so every
  /// device shows the same one, then this workspace.
  String? notebookIcon(String nb) {
    final shared = _bareLog(nb)?.readManifest()['icon'];
    final token = shared is String ? shared : _repo.getSetting('$_nbIconKey$nb');
    return token is String && token.isNotEmpty ? token : null;
  }

  void setNotebookIcon(String nb, String? token) {
    _repo.setSetting('$_nbIconKey$nb', token);
    final store = _bareLog(nb);
    final m = store?.readManifest() ?? const <String, dynamic>{};
    if (store != null && m.isNotEmpty) {
      store.writeManifest({...m, 'icon': token ?? ''});
    }
    _shareLook(nb, {'icon': token ?? ''});
    navRevision++;
    notifyListeners();
  }

  /// **A server does not carry the manifest**, so on a server notebook its
  /// colour and icon go in the log as well, beside its title
  /// (`notebook.meta`). Someone who may only read keeps theirs on this device.
  void _shareLook(String nb, Map<String, dynamic> look) {
    if (!isServerNotebook(nb) || notebookIsReadOnly(nb)) return;
    _recorderFor(nb)?.notebookMeta(look);
    unawaited(pushFolderNow(nb));
  }

  static const _nbLookKey = 'nbLook:';

  /// Bring server notebook [nb]'s colour and icon in line with its log.
  ///
  /// What the log says is taken over once, when it changes, so a reader's own
  /// choice stays until somebody picks a new one. A notebook whose look was
  /// picked before logs carried it (or before it moved to the server) has
  /// none there yet: the device of someone who manages it writes it once.
  void _syncLook(String nb, SyncRecorder r) {
    if (!isServerNotebook(nb)) return;
    final log = {
      for (final k in const ['colour', 'icon'])
        if (r.state.meta[k] case final String v when v.length <= 64) k: v
    };
    final was = _repo.getSetting('$_nbLookKey$nb');
    final taken = was is Map ? was : const {};
    final fresh = {
      for (final e in log.entries)
        if (taken[e.key] != e.value) e.key: e.value
    };
    if (fresh['colour'] case final c? when !_sectionColors.contains(c)) {
      fresh.remove('colour'); // a newer build's colour: not guessed at
    }
    if (fresh.isNotEmpty) {
      final store = _bareLog(nb);
      final m = store?.readManifest() ?? const <String, dynamic>{};
      if (store != null && m.isNotEmpty) store.writeManifest({...m, ...fresh});
      if (fresh['colour'] case final c?) _repo.setSetting('$_nbColourKey$nb', c);
      if (fresh['icon'] case final i?) _repo.setSetting('$_nbIconKey$nb', i);
      _repo.setSetting('$_nbLookKey$nb', {...taken, ...fresh});
      navRevision++;
      notifyListeners();
    }
    if (serverLevel(nb) != 'manage' || notebookIsReadOnly(nb)) return;
    final m = _bareLog(nb)?.readManifest() ?? const <String, dynamic>{};
    final mine = {
      if (!r.state.meta.containsKey('colour'))
        if (m['colour'] ?? _repo.getSetting('$_nbColourKey$nb')
            case final String c when _sectionColors.contains(c))
          'colour': c,
      if (!r.state.meta.containsKey('icon'))
        if (m['icon'] ?? _repo.getSetting('$_nbIconKey$nb')
            case final String i when i.isNotEmpty)
          'icon': i,
    };
    if (mine.isEmpty) return;
    r.notebookMeta(mine);
    unawaited(_serverBridges[nb]?.push());
  }

  /// Closing the window leaves Openote running, so sync and reminders carry on
  /// (`core/background_run.dart`). Off until somebody turns it on (owner, 23
  /// December).
  bool keepRunning = false;

  void setKeepRunning(bool on) {
    keepRunning = on;
    _repo.setSetting('keepRunning', on);
    notifyListeners();
  }

  /// Whether the note shown the first time that happens has been seen.
  bool keepRunningNoted = false;

  void noteKeepRunning() {
    keepRunningNoted = true;
    _repo.setSetting('keepRunningNoted', true);
  }

  /// Icons beside the names in the sidebar. Off, a thin line of colour takes
  /// their place.
  bool sidebarIcons = true;

  void setSidebarIcons(bool on) {
    sidebarIcons = on;
    _repo.setSetting('sidebarIcons', on);
    navRevision++;
    notifyListeners();
  }

  /// The colour a notebook made now would take: the next on the wheel after
  /// the colours already in use, as a new section does.
  String get nextNotebookColour {
    final used = [for (final n in _repo.notebooks) notebookColour(n.id)];
    if (used.isEmpty) return _sectionColors.first;
    final last = _sectionColors.indexOf(used.last);
    return _sectionColors[(last + 1) % _sectionColors.length];
  }

  /// Is [nb] hidden from the sidebar? (It is still open and syncing.)
  bool isNotebookHidden(String nb) =>
      ((_repo.getSetting(_nbHiddenKey) as List?) ?? const []).contains(nb);

  void setNotebookHidden(String nb, bool hidden) {
    final list = [
      ...((_repo.getSetting(_nbHiddenKey) as List?) ?? const [])
          .whereType<String>()
          .where((id) => id != nb),
      if (hidden) nb,
    ];
    _repo.setSetting(_nbHiddenKey, list.isEmpty ? null : list);
    // Nothing left hidden: the peek ends too, so the next hide starts hidden.
    if (list.isEmpty) revealHidden = false;
    navRevision++;
    notifyListeners();
  }

  // ── Several notebooks in the sidebar (v1.0.3, S11 stage 1) ─────────────
  //
  // Every shown notebook is a folding row in the navigator with its sections
  // inside. The one that holds the selected section is the open one, and
  // `notebookId` stays a single value: clicking a section in another
  // notebook opens that notebook through the ordinary path.

  static const _nbTreeOpenKey = 'nbTreeOpen';

  /// The other notebooks' trees, read from their own files and kept until
  /// something says they have changed.
  final Map<String, List<TreeNode>> _trees = {};

  /// [nb]'s sections and groups for the navigator. The open notebook's are
  /// the live [nodes]; another's are read once and kept. A notebook whose
  /// file will not open shows as empty rather than taking the navigator down.
  List<TreeNode> treeOf(String nb) {
    if (nb == notebookId) return nodes;
    final kept = _trees[nb];
    if (kept != null) return kept;
    try {
      return _trees[nb] = _repo.loadNodes(nb);
    } catch (_) {
      // Not kept: a file that would not open this time (held for a moment by
      // a cloud drive) must not leave the notebook empty until something
      // else clears the cache.
      return const <TreeNode>[];
    }
  }

  /// Forget the kept trees, so the next draw reads them afresh (after a
  /// switch, a pull, a rename or a delete).
  void forgetTrees([String? nb]) {
    nb == null ? _trees.clear() : _trees.remove(nb);
  }

  /// Is [nb] unfolded in the navigator? The open notebook starts unfolded.
  bool isNotebookUnfolded(String nb) {
    final raw = _repo.getSetting(_nbTreeOpenKey);
    if (raw is! List) return nb == notebookId;
    return raw.contains(nb);
  }

  void setNotebookUnfolded(String nb, bool open) {
    final raw = _repo.getSetting(_nbTreeOpenKey);
    final now = raw is List
        ? raw.whereType<String>().toSet()
        : {if (notebookId != null) notebookId!};
    open ? now.add(nb) : now.remove(nb);
    _repo.setSetting(_nbTreeOpenKey, now.toList());
    navRevision++;
    notifyListeners();
  }

  /// Show the hidden notebooks in the navigator (dimmed), or tuck them away
  /// again. For this session only: hiding is the setting, this is a peek.
  bool revealHidden = false;

  void setRevealHidden(bool on) {
    revealHidden = on;
    navRevision++;
    notifyListeners();
  }

  /// The notebooks the navigator shows, in the person's order.
  List<NotebookRef> get shownNotebooks => [
        for (final n in orderedNotebooks)
          if (revealHidden || !isNotebookHidden(n.id) || n.id == notebookId) n
      ];

  /// Open [pageId] in [nb], switching notebook first when it is another.
  Future<void> openPageIn(String nb, String pageId) async {
    if (nb != notebookId) {
      await selectNotebook(nb);
      // Still in the one before: its page would not save, and it says so.
      if (nb != notebookId) return;
      setNotebookUnfolded(nb, true);
    }
    await selectPage(pageId);
  }

  /// Open [sectionId] in [nb], switching notebook first when it is another.
  Future<void> openSectionIn(String nb, String sectionId) async {
    if (nb != notebookId) {
      await selectNotebook(nb);
      setNotebookUnfolded(nb, true);
    }
    await activateSection(sectionId);
  }


  /// The notebooks, in the person's own order. One order, shared by the
  /// sidebar and the notebook manager. A notebook not yet placed goes at the
  /// end, in the order the workspace lists it.
  List<NotebookRef> get orderedNotebooks {
    final order = ((_repo.getSetting(_nbOrderKey) as List?) ?? const [])
        .whereType<String>()
        .toList();
    final all = _repo.notebooks;
    int rank(NotebookRef n) {
      final i = order.indexOf(n.id);
      return i < 0 ? order.length + all.indexOf(n) : i;
    }

    return [...all]..sort((a, b) => rank(a).compareTo(rank(b)));
  }

  /// Move [nb] to [index] in [orderedNotebooks].
  void moveNotebookTo(String nb, int index) {
    final ids = [for (final n in orderedNotebooks) n.id];
    final was = ids.indexOf(nb);
    ids.remove(nb);
    final at = index.clamp(0, ids.length);
    final rows = notebookRows..remove(nb);
    // Beside the notebook it was dropped on, on that side of any divider:
    // just under the one above it when it came from above, and just over the
    // one below it otherwise.
    if (was < at || at == ids.length) {
      rows.insert(at == 0 ? 0 : rows.indexOf(ids[at - 1]) + 1, nb);
    } else {
      rows.insert(rows.indexOf(ids[at]), nb);
    }
    _setNotebookRows(rows);
  }

  // Dividers between notebooks (issue #117). The order of the notebooks is
  // this device's own, so what stands between them is too: a divider is an
  // entry in that order, which [orderedNotebooks] passes over.
  static const _rowDivider = 'divider:';

  static bool isNotebookDivider(String row) => row.startsWith(_rowDivider);

  /// What divider [row] says; empty for a plain line.
  static String notebookDividerLabel(String row) =>
      row.substring(row.indexOf(':', _rowDivider.length) + 1);

  static String _notebookDivider(String id, String label) =>
      '$_rowDivider$id:${label.trim()}';

  /// The notebooks column from the top: notebook ids, with the dividers where
  /// they stand among them.
  List<String> get notebookRows {
    final order = ((_repo.getSetting(_nbOrderKey) as List?) ?? const [])
        .whereType<String>()
        .toList();
    final ids = [for (final n in orderedNotebooks) n.id];
    final here = ids.toSet();
    return [
      for (final r in order)
        if (isNotebookDivider(r) || here.remove(r)) r,
      for (final id in ids)
        if (here.contains(id)) id,
    ];
  }

  void addNotebookDivider(String aboveNb) {
    final rows = notebookRows;
    final at = rows.indexOf(aboveNb);
    if (at < 0) return;
    _setNotebookRows(rows..insert(at, _notebookDivider(newId(), '')));
  }

  /// Give divider [row] a label, or none with an empty one.
  void labelNotebookDivider(String row, String label) {
    final rows = notebookRows;
    final at = rows.indexOf(row);
    if (at < 0) return;
    final id = row.substring(
        _rowDivider.length, row.indexOf(':', _rowDivider.length));
    rows[at] = _notebookDivider(id, label);
    _setNotebookRows(rows);
  }

  void removeNotebookDivider(String row) =>
      _setNotebookRows(notebookRows..remove(row));

  /// Drop [row], a notebook or a divider, on [target]: past it when it came
  /// from above, before it otherwise.
  void moveNotebookRow(String row, String target) {
    final rows = notebookRows;
    final from = rows.indexOf(row), to = rows.indexOf(target);
    if (from < 0 || to < 0 || from == to) return;
    rows
      ..removeAt(from)
      ..insert(to, row);
    _setNotebookRows(rows);
  }

  void _setNotebookRows(List<String> rows) {
    _repo.setSetting(_nbOrderKey, rows);
    // The navigator is drawn from a memo that only a new revision unsettles;
    // without this the order changed and nothing showed it until a click.
    navRevision++;
    notifyListeners();
  }

  /// Take a notebook that lives in a cloud folder off this computer.
  ///
  /// Owner, 25 Nov: *"it should always ensure all changes are saved before
  /// removing itself, this shouldnt be told to the user, it should just be
  /// done"*. So the work is saved and sent first, and if that cannot be done
  /// the notebook stays and the reason comes back: failing safe means never
  /// removing the one copy of an edit that has not reached the folder.
  ///
  /// Nothing in the cloud folder is touched, and it goes past the recycle bin:
  /// it is still in the folder, and appears under *Found in your cloud* where
  /// Open brings it back. Returns null when done.
  ///
  /// A server notebook goes the same way once the server holds every change
  /// made on this device ([ServerBridge.everythingSent]): it stays on the
  /// server, and the server window offers Add to this device. It is not
  /// brought back by itself (owner, 19 Dec 2026).
  Future<RemoveRefusal?> removeNotebookFromThisComputer(String id) async {
    if (!_repo.notebooks.any((n) => n.id == id)) return RemoveRefusal.notFound;
    if (isServerNotebook(id)) return _removeServerNotebookHere(id);
    if (!livesInSharedFolder(id)) return RemoveRefusal.notInCloud;
    if (_repo.notebooks.length <= 1) return RemoveRefusal.lastNotebook;
    // The change log is what reaches the folder, and its recorder may still
    // be warming (or back-filling what was saved before it was ready). Have
    // it ready and caught up before anything is judged saved.
    await warmRecorder(id);
    await settleBackgroundWork();
    if (id == notebookId) {
      await flushSave();
      await settleBackgroundWork();
      if (hasUnsavedChanges || saveError != null) return RemoveRefusal.unsaved;
      if (_gitEnabled && _gitRemote != null) {
        await syncGitNow();
        if (gitFailed) return RemoveRefusal.unsent;
      }
    }
    if (isFolderNotebook(id)) {
      await pushFolderNow(id);
      if (folderSendFailed(id)) return RemoveRefusal.unsent;
    }
    if (id == notebookId) {
      final next = orderedNotebooks.firstWhere((n) => n.id != id);
      await selectNotebook(next.id);
    }
    final warm = _recorderWarms[id];
    if (warm != null) {
      try {
        await warm;
      } catch (_) {/* a failed warm is not this operation's problem */}
    }
    _recorders.remove(id);
    await _repo.trashNotebook(id);
    await _repo.purgeNotebook(id, scope: PurgeScope.thisComputerOnly);
    setNotebookHidden(id, false);
    _invalidateSyncStatus();
    notifyListeners();
    return null;
  }

  Future<RemoveRefusal?> _removeServerNotebookHere(String id) async {
    if (_repo.notebooks.length <= 1) return RemoveRefusal.lastNotebook;
    await warmRecorder(id);
    await settleBackgroundWork();
    if (id == notebookId) {
      await flushSave();
      await settleBackgroundWork();
      if (hasUnsavedChanges || saveError != null) return RemoveRefusal.unsaved;
    }
    final bridge = _serverBridgeFor(id);
    if (bridge == null ||
        !await bridge.everythingSent() ||
        _holdsOnlyCopy(id)) {
      return RemoveRefusal.unsent;
    }
    if (id == notebookId) {
      final next = orderedNotebooks.firstWhere((n) => n.id != id);
      await selectNotebook(next.id);
    }
    final warm = _recorderWarms[id];
    if (warm != null) {
      try {
        await warm;
      } catch (_) {/* a failed warm is not this operation's problem */}
    }
    _recorders.remove(id);
    await bridge.stop();
    _serverBridges.remove(id);
    _repo.setSetting('$_serverFolderKey${bridge.notebook}', notebookLogDir(id));
    await _repo.trashNotebook(id);
    // The log folder stays (thisComputerOnly), so adding it here again
    // starts from what this device already read.
    await _repo.purgeNotebook(id, scope: PurgeScope.thisComputerOnly);
    setNotebookHidden(id, false);
    _invalidateSyncStatus();
    notifyListeners();
    return null;
  }

  /// Delete a recycled notebook for good.
  ///
  /// For a notebook in a shared folder this takes it off THIS computer and
  /// leaves the folder alone; only [deleteNotebookEverywhere] removes it from
  /// the folder.
  Future<void> purgeNotebook(String id) async {
    final shared = livesInSharedFolder(id);
    final scope = shared ? PurgeScope.thisComputerOnly : PurgeScope.auto;
    // Taken off this device only, the notebook still exists, so its backups
    // stay. Otherwise it is gone, and they go with it.
    final backups = shared ? null : _backupPlacesOf(id);
    await _repo.purgeNotebook(id, scope: scope);
    if (backups != null) await _deleteBackups(id, backups);
    _invalidateSyncStatus();
    notifyListeners();
  }

  /// Delete a notebook from the shared folder as well as from this computer,
  /// so no device is left with it. The caller has asked twice.
  ///
  /// Straight past the recycle bin: the files in the folder cannot come back
  /// from this machine's bin, and a bin entry that pretended otherwise would
  /// be the same false promise this change exists to remove. Returns false
  /// only for the last notebook (there is always somewhere to be).
  Future<bool> deleteNotebookEverywhere(String id) async {
    // Already in the recycle bin (deleting from there): nothing to move.
    if (!_repo.trashedNotebooks.any((n) => n.id == id) &&
        !await deleteNotebook(id)) {
      return false;
    }
    await purgeNotebookEverywhere(id);
    return true;
  }

  /// The second half of [deleteNotebookEverywhere], for a notebook that is
  /// already in the recycle bin.
  Future<void> purgeNotebookEverywhere(String id) async {
    // Same care as [discardImportedNotebook]: a background replay still
    // running writes into the folder on its way through and would recreate
    // what is about to be removed.
    final warm = _recorderWarms[id];
    if (warm != null) {
      try {
        await warm;
      } catch (_) {/* a failed warm is not this operation's problem */}
    }
    _recorders.remove(id);
    await _dropServerBridge(id);
    final backups = _backupPlacesOf(id);
    await _repo.purgeNotebook(id, scope: PurgeScope.everywhere);
    await _deleteBackups(id, backups);
    _invalidateSyncStatus();
    notifyListeners();
  }

  /// Where [id]'s backups are: each backup folder it has, with its notebook
  /// folder's name. Read BEFORE the notebook goes, because afterwards nothing
  /// can say where its folder was.
  List<({String target, String notebookDir})> _backupPlacesOf(String id) {
    final ref = [..._repo.notebooks, ..._repo.trashedNotebooks]
        .where((n) => n.id == id)
        .firstOrNull;
    if (ref == null) return const [];
    return [
      for (final t in mirrorsFor(id))
        if (t.isBackup) (target: t.path, notebookDir: ref.logDirPath)
    ];
  }

  /// The backups deleting [id] permanently would delete: how many, and the
  /// folders they are in. For the question that asks first.
  ({int count, List<String> folders}) backupsToDeleteWith(String id) {
    var count = 0;
    final folders = <String>[];
    for (final b in _backupPlacesOf(id)) {
      final n = backupCountOf(b.target, b.notebookDir, notebookId: id);
      if (n == 0) continue;
      count += n;
      folders.add(backupHolderOf(b.target, b.notebookDir));
    }
    return (count: count, folders: folders);
  }

  /// Delete [id]'s backups and forget where they went. Never throws: the
  /// notebook is already gone, and a backup folder that is unplugged keeps
  /// what it has rather than stopping the rest.
  Future<void> _deleteBackups(
      String id, List<({String target, String notebookDir})> places) async {
    for (final b in places) {
      try {
        await deleteBackupsOf(b.target, b.notebookDir, notebookId: id);
      } catch (e) {
        debugPrint('[openote/mirror] could not delete backups in ${b.target}: $e');
      }
    }
    if (_mirrors.remove(id) != null) _saveMirrors();
  }

  /// Whether deleting [id] for good leaves the shared folder alone, because
  /// other devices keep their notes there too. Drives the wording of the
  /// confirmation — see [Repository.purgeKeepsSharedFolder].
  bool purgeKeepsSharedFolder(String id) => _repo.purgeKeepsSharedFolder(id);

  /// The sentence a "delete permanently?" confirmation needs to add, or null
  /// when its plain promise is the whole truth.
  ///
  /// "and all its pages will be removed for good" is what both recycle bins
  /// say, and for a notebook joined from a shared folder it is wrong in the
  /// direction that frightens people: the notes are still on the other
  /// computer, and this only ever removed this machine's copy. Said before the
  /// click, not discovered afterwards. No mention of logs, devices ids or
  /// folders-with-a-dot — "your other devices" is the thing the user has.
  String? purgeCaveat(String id, L l) =>
      purgeKeepsSharedFolder(id) ? l.navBinKeepsCloudCopy : null;

  /// Throw away a notebook that was never the user's — the half-built target of
  /// a cancelled or crashed import. Not the recycle bin: see
  /// [Repository.discardNotebook].
  Future<void> discardImportedNotebook(String id) async {
    _importingNotebooks.remove(id);
    // Settle any background replay FIRST. It writes the manifest on its way
    // through, so deleting the directory out from under one leaves the
    // recreated husk behind.
    final warm = _recorderWarms[id];
    if (warm != null) {
      try {
        await warm;
      } catch (_) {/* a failed warm is not this operation's problem */}
    }
    _recorders.remove(id);
    // **Look away before it is gone.**
    //
    // Deleting a notebook that is still the selected one leaves `notebookId`
    // naming something that no longer exists, and the next rebuild of the
    // sidebar header — `notebooks.firstWhere((n) => n.id == notebookId)` —
    // throws `Bad state: No element` and takes the whole chrome down with it.
    //
    // Latent for as long as this method has existed, and reachable only since
    // the cloud import began OPENING the notebook the moment it is created so
    // somebody can watch their pages arrive. A `.onepkg` import never selects
    // one until Open is pressed, so a failed import there had nothing to
    // strand. Progressive import turned an old unreachable bug into a crash
    // on the ordinary failure path.
    if (notebookId == id) {
      final other = _repo.notebooks.where((n) => n.id != id).firstOrNull;
      if (other != null) {
        await selectNotebook(other.id);
      } else {
        notebookId = null;
        pageId = null;
        nodes = [];
        blocks = [];
      }
    }
    await _dropServerBridge(id);
    await _repo.discardNotebook(id);
    _invalidateSyncStatus();
    notifyListeners();
  }

  /// An empty text box the person was in when they left: clicking the page
  /// makes one, and leaving by any other route than closing its editor (a click
  /// on another page or section) never gave it the cleanup that closing does,
  /// so it was saved as a stray empty box.
  void _dropEmptyBoxBeingEdited() {
    for (final id in {editingBlockId, pendingEmptyBlockId, selectedBlockId}) {
      if (id == null) continue;
      final b = blocks.where((b) => b.id == id).firstOrNull;
      if (b == null || b.type != BlockType.text) continue;
      final text = (b.content['text'] as String? ?? '').trim();
      if (text.isEmpty && tablesIn(b.content).isEmpty) {
        removeBlock(id, recordUndo: false);
      }
    }
    pendingEmptyBlockId = null;
  }

  Future<void> selectPage(String? id) async {
    // Only when actually leaving: reselecting the same page keeps what is there.
    if (id != pageId) _dropEmptyBoxBeingEdited();
    _rememberView(); // keep your place when flicking between pages (§7a.5)
    if (!await _savedForLeaving() && id != pageId) return;
    // A window onto a locked page asks again on every visit (bug 33), and so
    // does a page whose passcode is set to "Every time it is opened".
    if (id != pageId) {
      _windowUnlocks.clear();
      _visitUnlocks.clear();
    }
    pageId = id;
    _openPageNotebookId = id == null ? null : notebookId;
    select(null);
    _keepTreeStepsOnly();
    renderSizes.clear();
    // A block id from the page you just left names nothing on this one.
    lastEditedBlockId = null;
    findMatches = [];
    findQuery = '';
    if (id == null) {
      blocks = [];
      pageProps = PageProps();
      editorBase = null;
    } else {
      // A Drive-folder notebook not yet read in all the way has only an old page
      // to show: wait, with the page area saying so, rather than open it, repair
      // it, and write the repair back over what is really there.
      final nbNow = notebookId!;
      if (_needsFirstFold(nbNow) && _opening.containsKey(nbNow)) {
        blocks = [];
        pageProps = PageProps();
        pageLoading = true;
        notifyListeners();
        try {
          await _whenOpened(nbNow);
        } finally {
          pageLoading = false;
        }
        if (!stillOpen((notebook: nbNow, page: id))) return;
      }
      final loading = (notebook: notebookId, page: id);
      final data = await engine.loadPage(notebookId!, id);
      // Another page (or notebook) was chosen while this one was read: its
      // blocks are not for the page that is open now.
      if (!stillOpen(loading)) return;
      _receivePage(id, data);
      _repairImportedFieldCodes();
      // A table on the page you just opened becomes a table in the paragraph
      // it belongs to, here and now. See [convertOpenPageTables]: it is free
      // (the blocks are in memory), it is undoable, and it is why the
      // background walk never has to touch the open page.
      convertOpenPageTables();
      // And its old one-line cards, the same way: in memory, here and now.
      upgradeOpenPageCards();
      // Heal a page whose content sits under the title band (§7f). Marked
      // dirty only when something actually moved, so merely opening pages
      // does not rewrite the notebook.
      if (repairTitleBandOverlap() > 0) markDirty();
      // Keep the navigator's focused section in sync with the open page, and
      // remember it as the section's place so activateSection can come back
      // here. Selecting a page also leaves Home — the pane shows the
      // destination's siblings, which is what "I went somewhere" looks like.
      navHome = false;
      final parent = nodes.where((n) => n.id == id).firstOrNull?.parentId;
      if (parent != null) {
        activeSectionId = parent;
        _rememberSectionPage(parent, id);
      }
      _recordRecent(id);
    }
    docRevision++;
    _persistSession();
    notifyListeners();
  }

  /// Heal Word/OneNote field codes left in an already-imported page.
  ///
  /// The importer emitted a hyperlink as raw Word field scaffolding —
  /// `﷟HYPERLINK "https://…"` sitting next to the words it was attached to,
  /// unclickable. Fixing the importer does nothing for notes imported before
  /// the fix, and asking a person to re-import a term's notes to get their
  /// links back is not a fix. So a page repairs itself the first time it is
  /// opened.
  ///
  /// Cost on a clean page is one substring test per text block over text that
  /// is already in memory — no database read, no allocation, nothing written.
  /// The conversion itself is the Rust importer's own, over FFI, so there is
  /// exactly one parser rather than two that drift apart.
  /// Heal one page's blocks in place. Returns how many blocks changed.
  ///
  /// Shared by the on-open repair and the whole-notebook one so the two can
  /// never diverge — an imported page must end up identical whichever route
  /// reached it.
  int _healBlocks(List<Block> blocks, OnoteCore core) {
    String? repair(String text) {
      if (!textNeedsFieldRepair(text)) return null;
      final fixed = core.repairFieldCodes(text);
      return (fixed == text || fixed.isEmpty) ? null : fixed;
    }

    var changed = 0;
    for (final b in blocks) {
      if (b.type == BlockType.table) {
        final rows = b.content['cells'];
        if (rows is! List) continue;
        var touched = false;
        final out = <List<String>>[];
        for (final row in rows) {
          final cells = <String>[];
          for (final c in (row is List ? row : const [])) {
            final text = c?.toString() ?? '';
            final fixed = repair(text);
            if (fixed != null) touched = true;
            cells.add(fixed ?? text);
          }
          out.add(cells);
        }
        if (touched) {
          b.content['cells'] = out;
          b.updatedAt = nowMs();
          changed++;
        }
        continue;
      }
      final text = b.content['text'];
      if (text is! String) continue;
      final fixed = repair(text);
      if (fixed != null) {
        b.content['text'] = fixed;
        b.updatedAt = nowMs();
        changed++;
      }
    }
    return changed;
  }

  /// Heal EVERY page in the notebook, not just the ones you happen to open.
  ///
  /// The on-open repair is lazy by design — it costs nothing on a clean page
  /// — but on a notebook imported before the importer was fixed that means
  /// hundreds of pages keep their `﷟HYPERLINK "…"` junk and their needless
  /// `$…$` until the day you next visit them. This is the "just fix all of
  /// it" button, and it is worth having as an explicit action rather than a
  /// startup cost nobody asked for.
  ///
  /// Yields between chunks so a 300-page notebook doesn't freeze the window,
  /// and commits per chunk so an interruption keeps what it already fixed.
  Future<({int pages, int blocks})> repairWholeNotebook({
    void Function(int done, int total)? onProgress,
  }) async {
    final core = OnoteCore.instance;
    final nb = notebookId;
    if (core == null || nb == null) return (pages: 0, blocks: 0);
    await flushSave();

    final pages = nodes.where((n) => n.kind == NodeKind.page).toList();
    var healedPages = 0, healedBlocks = 0, done = 0;
    const chunk = 12;

    for (var start = 0; start < pages.length; start += chunk) {
      // Another notebook is open: `readPage` below reads the open one, so
      // going on would heal this notebook's pages with the other's.
      if (notebookId != nb) break;
      final end = (start + chunk).clamp(0, pages.length);
      importBatch(nb, () {
        for (var i = start; i < end; i++) {
          final n = pages[i];
          // The open page is already in memory and owns unsaved edits.
          final data =
              n.id == pageId ? PageData(blocks, pageProps) : readPage(n.id);
          final changed = _healBlocks(data.blocks, core);
          if (changed == 0) continue;
          healedPages++;
          healedBlocks += changed;
          importPage(nb, n.id, data.blocks, data.props);
        }
      });
      done = end;
      onProgress?.call(done, pages.length);
      // Real delay: UI-isolate loop; a zero timer never lets the Windows
      // message loop go idle, and idle is when input gets through.
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }

    // The open page's blocks may have been rewritten in place above.
    docRevision++;
    notifyListeners();
    return (pages: healedPages, blocks: healedBlocks);
  }

  void _repairImportedFieldCodes() {
    final core = OnoteCore.instance;
    if (core == null) return; // Dart-only build: leave the text untouched.

    // Worked out on a COPY first, so the undo checkpoint below captures the
    // page as it was on disk rather than as it will be.
    final before = [for (final b in blocks) Block.fromJson(b.toJson())];
    if (_healBlocks(before, core) == 0) return;

    // Undoable. This is the one automatic path that rewrites text the user
    // already owns, and it runs the moment a page opens — without a checkpoint
    // there is no way back if the conversion reads a paragraph wrong. The
    // stack was cleared by `selectPage` just above, so this becomes its first
    // entry: one Ctrl+Z restores exactly what was on disk.
    pushUndo();
    _healBlocks(blocks, core);
    // Save through the normal funnel so the op log records it and the change
    // reaches other devices — a repair that only ever ran locally would have
    // to run again on every one of them.
    markDirty();
  }

  // ── Simplified version history (v0.17 plan, Step 8a) ───────────────────
  //
  // `pageVersions()` and `restoreVersion()` used to live here, over the
  // `page_versions` table. Decision 1 replaced them with what is below; see the
  // note in `Repository` for why the reads went with the writes.
  //
  // Who last changed each block you can see, and the last ten notable
  // deletions. Both are folds of ops the app already writes — no new op kind,
  // not one new byte in any log, nothing new synced. See `model/history.dart`.

  final Map<String, NotebookHistory> _histories = {};
  final Map<String, Future<void>> _historyCatchUps = {};

  static String _historyOffsetKey(String nb, String device) =>
      'historyAt:$nb:$device';

  /// The index as it stands, without going to disk. Null before the first
  /// [refreshHistory] — a caller that needs it fresh awaits that instead.
  NotebookHistory? historyOf(String nb) => _histories[nb];

  /// Fold whatever has been appended to any log since this index last looked.
  ///
  /// Cheap by construction: [HistoryCatchUp] reads from a stored byte offset,
  /// so an ordinary autosave costs the one line it just wrote. Coalesced,
  /// because the save path and an open dialog can both ask at once.
  /// Why the change list could not be read, or null when it could.
  ///
  /// Cleared on every successful fold, so a notebook that recovers stops
  /// apologising.
  final Map<String, String> _historyTrouble = {};

  String? historyTroubleFor(String? nb) =>
      nb == null ? null : _historyTrouble[nb];

  Future<NotebookHistory?> refreshHistory(String nb) async {
    if (!syncLogEnabled) return null;
    final store = _bareLog(nb);
    if (store == null || !store.opsDir.existsSync()) return null;
    final inFlight = _historyCatchUps[nb];
    if (inFlight != null) {
      await inFlight;
      return _histories[nb];
    }
    final f = _catchUpHistory(nb, store);
    _historyCatchUps[nb] = f;
    try {
      await f;
    } finally {
      _historyCatchUps.remove(nb);
    }
    return _histories[nb];
  }

  Future<void> _catchUpHistory(String nb, OpLogStore store) async {
    final h = _histories.putIfAbsent(nb, () => _repo.loadHistory(nb));
    try {
      _historyTrouble.remove(nb);
      await HistoryCatchUp.run(
        store: store,
        history: h,
        offsetOf: (dev) =>
            (_repo.getSetting(_historyOffsetKey(nb, dev)) as num?)?.toInt() ?? 0,
        remember: (dev, at) => _repo.setSetting(_historyOffsetKey(nb, dev), at),
      );
      if (h.hasPendingWrites) _repo.flushHistory(nb, h);
      // Free, and only here: the label is what turns a device id into a name,
      // and doing it on the save path means a person never meets a question
      // about it at first run.
      // **A name the person typed follows them to a new device id.** An id is
      // replaced when another installation has been writing as this one (two
      // builds on one notebook, as a developer does), and the name lived in
      // the old id's file, so it came back as the machine's default. It is
      // remembered here, on this installation, and put back.
      final typed = _repo.getSetting(_typedComputerNameKey) as String?;
      if (typed != null &&
          typed.isNotEmpty &&
          DeviceLabels.labelOf(store, localDeviceId()) == null) {
        DeviceLabels.set(store, localDeviceId(), typed);
      }
      DeviceLabels.ensureNamed(store, localDeviceId(), words: strings);
      // And which formats this build reads, so the notebook knows when every
      // device can read a newer one (ADR-0009 §5).
      FormatGate.announce(store, localDeviceId());
    } catch (e) {
      // **Start over rather than limp.** Both tables are derived, so the
      // repair for "we do not know how far we got" is to forget the offsets
      // and re-fold from the beginning — which costs one log read and cannot
      // lose a note. Carrying on from a half-advanced offset is the one
      // outcome that would leave the index permanently missing ops.
      debugPrint('[openote/history] rebuilding the change list: $e');
      for (final dev in store.deviceIds()) {
        _repo.setSetting(_historyOffsetKey(nb, dev), null);
      }
      _histories.remove(nb);
      // **Remembered, so the dialog does not call this "nothing".** With the
      // tables dropped, `pageAuthors()` returns an empty map and
      // `recentDeletions()` an empty list, and the change dialog then told a
      // person "Nothing recorded for this page yet" and offered no way to
      // put back the page they had just deleted. That dialog's own opening
      // comment says an empty list reading as "nothing was recorded" is "the
      // one thing this must never say wrongly", and this was the path that
      // made it say exactly that.
      _historyTrouble[nb] = '$e';
    }
  }

  /// The last ten notable deletions, newest first.
  List<NotableDeletion> recentDeletions() =>
      notebookId == null ? const [] : (_histories[notebookId]?.deletions ?? const []);

  static const _typedComputerNameKey = 'typedComputerName';

  /// The name each device goes by in [nb]'s manifest. Absent means unnamed,
  /// which the interface renders as *"another computer"* and never as an id.
  Map<String, String> deviceLabels(String nb) {
    final store = _bareLog(nb);
    return store == null ? const {} : DeviceLabels.read(store);
  }

  /// True when [device] is another of this person's own devices on [nb]'s
  /// server (by the server's own list of their devices). Their edits are the
  /// person's own, not somebody else's (owner, 25 Dec 2026).
  bool isMyOtherDevice(String nb, String device) {
    if (device == localDeviceId()) return false;
    final raw = _repo.getSetting(_serverKey(nb));
    final org = raw is Map ? raw['org'] : null;
    if (org is! String) return false;
    // The ids come from the server's own list of this person's devices, never
    // from names: two people can share a name.
    final devices = _serverAccount(org)?.session?.raw['devices'];
    final mine = devices is Map ? devices['mine'] : null;
    if (mine is! List) return false;
    return mine.any((d) => d is Map && d['id'] == device && d['this'] != true);
  }

  /// What other people in this notebook see this computer called.
  String thisComputerLabel(String nb) {
    final store = _bareLog(nb);
    if (store == null) return DeviceLabels.defaultLabel(strings);
    return DeviceLabels.labelOf(store, localDeviceId()) ??
        DeviceLabels.defaultLabel(strings);
  }

  /// This computer's name, as the notebook you are in has it (they all have
  /// the same one once it is set from Settings).
  String get thisComputerName => notebookId == null
      ? DeviceLabels.defaultLabel(strings)
      : thisComputerLabel(notebookId!);

  /// Name this computer in every notebook here. False when any notebook's
  /// manifest could not be written; the others keep the new name.
  bool setThisComputerName(String label) {
    _repo.setSetting(_typedComputerNameKey, label.trim());
    var ok = true;
    for (final n in _repo.notebooks) {
      if (_bareLog(n.id) == null) continue;
      ok = setThisComputerLabel(n.id, label) && ok;
    }
    return ok;
  }

  /// Rename this computer. False when the manifest could not be written.
  bool setThisComputerLabel(String nb, String label) {
    final store = _bareLog(nb);
    if (store == null) return false;
    final ok = DeviceLabels.set(store, localDeviceId(), label);
    if (ok) notifyListeners();
    return ok;
  }

  // ── Earlier versions (restore plan, steps B and D) ────────────────────
  //
  // The window reads the history off the UI thread (`sync/earlier_versions`)
  // and gets back plain data: the moments, what differs, and the edits that
  // would put it back. Carrying those out is here, through the same writes
  // every other edit uses, so a restore reaches other devices and stays in
  // the history like any change.

  /// The versions of [id] in the open notebook, newest first, or null when it
  /// has no history to read.
  ///
  /// [gap] splits the stretches of work; only a test changes it.
  Future<VersionList?> earlierVersionsOf(String id,
      {@visibleForTesting Duration? gap}) async {
    final nb = notebookId;
    final store = nb == null ? null : _bareLog(nb);
    if (nb == null || store == null || !store.opsDir.existsSync()) return null;
    await flushSave();
    return listVersions(store.dir.path, id, gapMs: gap?.inMilliseconds);
  }

  /// [id] as it was at [cut], compared with now, or null with no history.
  Future<VersionView?> earlierVersion(String id, VersionCut cut) async {
    final nb = notebookId;
    final store = nb == null ? null : _bareLog(nb);
    if (nb == null || store == null || !store.opsDir.existsSync()) return null;
    await flushSave();
    // Every page in scope as the notebook holds it, for the check that the
    // history reproduces it before anything is offered. **As stored**: read
    // with its strokes opened out, no page with handwriting ever matched.
    final pages = <String, String>{};
    for (final pid in _livePagesUnder(id)) {
      final data = _repo.readPageStored(nb, pid);
      pages[pid] =
          canonicalJson(containerPageMirror(pid, data.blocks, data.props));
    }
    return compareVersion(
      logDir: store.dir.path,
      targetId: id,
      cut: cut,
      existing: _repo.nodeIdsIn(nb),
      inBin: {for (final d in _repo.loadDeletedNodes(nb)) d.id},
      containerPages: pages,
      // What the container has folded, not a replay to now: otherwise any
      // other device's op not written through yet makes the check refuse.
      through: _foldedThrough(nb, store),
    );
  }

  /// [id] if it is a page, and every live page under it.
  Iterable<String> _livePagesUnder(String id) sync* {
    final kids = <String, List<TreeNode>>{};
    for (final n in nodes) {
      if (n.parentId != null) kids.putIfAbsent(n.parentId!, () => []).add(n);
    }
    if (node(id)?.kind == NodeKind.page) yield id;
    final stack = [id];
    while (stack.isNotEmpty) {
      for (final c in kids[stack.removeLast()] ?? const <TreeNode>[]) {
        if (c.kind == NodeKind.page) yield c.id;
        stack.add(c.id);
      }
    }
  }

  /// **Carry out a restore** planned by [earlierVersion]: all of it, or one
  /// row or box. Returns the moment just before it and where it ended in the
  /// history, for [undoRestore], or null when nothing could be written (a
  /// read-only notebook).
  ///
  /// **[plannedAt] is the `nowCut` of the view the steps came from.** A restore
  /// writes whole pages, so steps made against an older "now" would write over
  /// whatever arrived since (a card synced while the window was open). When the
  /// history has moved on, nothing is written and [RestoreStale] is thrown: the
  /// caller shows the person the comparison again. `before` is read here, after
  /// the pending edit is flushed, never taken from the view: undoing back to
  /// the view's moment would take everything since with it.
  ///
  /// No undo step is pushed: the notice's Undo restores the same things to
  /// how they were just before ([undoRestore]), which works across pages
  /// where the page-scoped undo stack can't.
  Future<({VersionCut before, VersionCut after})?> applyRestore(
      List<RestoreStep> steps,
      {VersionCut? plannedAt}) async {
    final nb = notebookId;
    if (nb == null || notebookIsReadOnly(nb) || steps.isEmpty) return null;
    await flushSave();
    final store = _bareLog(nb);
    final tip = store == null
        ? null
        : await historyTip(store.dir.path, through: _foldedThrough(nb, store));
    if (tip == null) return null;
    if (plannedAt != null && tip != plannedAt) throw const RestoreStale();
    // Box edits on one page are gathered, so the page is written once.
    // As stored, because a box in the history is a box as stored.
    final edited = <String, (List<Block>, PageProps)>{};
    (List<Block>, PageProps) pageOf(String pid) {
      final hit = edited[pid];
      if (hit != null) return hit;
      final data = _repo.readPageStored(nb, pid);
      return edited[pid] = (List<Block>.of(data.blocks), data.props);
    }

    // Opened out and put back by the save, as any page is, which also rights
    // handwriting an older version saved twice over (see [InkStorage]).
    void write(String pid, List<Block> blocks, PageProps props) => _writePage(
        nb,
        pid,
        InkStorage.workingAll(blocks, (h) => _repo.getBlob(nb, h)),
        props);

    final touched = <String>{};
    for (final s in steps) {
      switch (s) {
        case BackFromBin(:final id):
          _recordRestored(nb, _repo.restoreNode(nb, id));
        case PutNode(:final node):
          // A kind this build doesn't know is left as it is.
          if (_nodeFromHistory(node) case final n?) _putNode(nb, n);
        case PutPage(:final pageId, :final blocks, :final props):
          write(pageId, [for (final b in blocks) Block.fromJson(b)],
              PageProps.fromJson(props));
          edited.remove(pageId);
          touched.add(pageId);
        case PutBox(:final pageId, :final block):
          final (list, _) = pageOf(pageId);
          list.removeWhere((b) => b.id == block['id']);
          list.add(Block.fromJson(block));
          touched.add(pageId);
        case DropBox(:final pageId, :final blockId):
          final (list, _) = pageOf(pageId);
          list.removeWhere((b) => b.id == blockId);
          touched.add(pageId);
        case ToBin(:final id):
          // Added since: to the recycle bin, never away.
          final at = nowMs();
          _repo.softDeleteNode(nb, id, at: at);
          _recorderFor(nb)?.nodeDeleted(id, at: at);
      }
    }
    for (final e in edited.entries) {
      write(e.key, e.value.$1, e.value.$2);
    }
    _binItems = null;
    reloadNodes();
    final open = pageId;
    if (open != null && !nodes.any((n) => n.id == open)) {
      await selectPage(
          nodes.where((n) => n.kind == NodeKind.page).firstOrNull?.id);
    } else if (open != null && touched.contains(open)) {
      await selectPage(open); // read back what was just written
    }
    notifyListeners();
    final w = _recorderFor(nb)?.lastWritten;
    return w == null
        ? null
        : (before: tip, after: VersionCut(w.lamport, w.device, w.seq));
  }

  /// Per other device, the seq the container has folded to (see
  /// [earlierVersion]).
  Map<String, int> _foldedThrough(String nb, OpLogStore store) => {
        for (final dev in store.deviceIds())
          if (_repo.getSetting(SyncRecorder.foreignSeqKey(nb, dev))
              case final num seen)
            dev: seen.toInt(),
      };

  /// **Undo a restore**: put back what [applyRestore] changed, as it was at
  /// [before] (the moment before it). [after] is where the restore ended, and
  /// [item] the row or box that was restored, or null for all.
  ///
  /// **Refuses when anyone has changed those things since** (the result is
  /// [UndoRestore.changedSince], and nothing is written). On a notebook
  /// several people write in, a classmate may have edited the page after you
  /// restored it, and putting it back to before your restore would quietly
  /// take their edit away too.
  Future<UndoRestore> undoRestore(
      String targetId, VersionCut before, VersionCut after,
      {String? item}) async {
    final since = await earlierVersion(targetId, after);
    if (since == null || !since.rebuilt) return UndoRestore.failed;
    final touched = item == null ? since.all : since.perItem[item];
    if (touched != null && touched.isNotEmpty) return UndoRestore.changedSince;
    final view = await earlierVersion(targetId, before);
    if (view == null || !view.rebuilt) return UndoRestore.failed;
    final steps = item == null ? view.all : view.perItem[item];
    if (steps == null || steps.isEmpty) return UndoRestore.failed;
    try {
      return await applyRestore(steps, plannedAt: view.nowCut) == null
          ? UndoRestore.failed
          : UndoRestore.done;
    } on RestoreStale {
      return UndoRestore.changedSince;
    }
  }

  /// **Restore as a copy**: [targetId] as it was in [view], beside the
  /// original under [name], with new ids throughout. Nothing that is there
  /// now changes. Returns the copy's id.
  Future<String?> restoreVersionAsCopy(
      String targetId, VersionView view, String name) async {
    final nb = notebookId;
    final root = view.thenNodes[targetId];
    final original = node(targetId);
    if (nb == null || notebookIsReadOnly(nb) || root == null || original == null) {
      return null;
    }
    await flushSave();
    final live = {
      for (final e in view.thenNodes.entries)
        if (e.value['deletedAt'] == null) e.key: e.value
    };
    // Parents before children, in the order they had.
    final order = <String>[targetId];
    for (var i = 0; i < order.length; i++) {
      final kids = [
        for (final e in live.entries)
          if (e.value['parentId'] == order[i]) e.key
      ]..sort((a, b) =>
          '${live[a]!['position']}'.compareTo('${live[b]!['position']}'));
      order.addAll(kids);
    }
    final ids = {for (final id in order) id: newId()};
    // At the end of where the original is, everything inside it in its order.
    var seq = nowMs();
    String? firstPage;
    for (final id in order) {
      final n = live[id]!;
      final copy = _nodeFromHistory({
        ...n,
        'id': ids[id],
        'parentId': id == targetId ? original.parentId : ids[n['parentId']],
        if (id == targetId) 'title': name,
        'position': 'a${(seq++).toString().padLeft(15, '0')}',
        'createdAt': null,
      }, copy: true);
      if (copy == null) continue;
      _putNode(nb, copy);
      if (copy.kind != NodeKind.page) continue;
      firstPage ??= copy.id;
      final page = view.thenPages[id];
      final oldToNew = <String, String>{};
      final blocks = [
        for (final b in (page?['blocks'] as List?) ?? const [])
          // A new id for every box, as Duplicate gives: a box's id is what a
          // reminder or a flashcard's history holds it by.
          Block.fromJson({
            ...(b as Map).cast<String, dynamic>(),
            'id': oldToNew['${b['id']}'] = newId(),
          })
      ];
      // Graphs and arrows name other boxes on the page by id.
      relinkGraphsIn(blocks, oldToNew);
      _writePage(nb, copy.id, blocks,
          PageProps.fromJson((page?['props'] as Map?)?.cast<String, dynamic>()));
    }
    _copyOwnProtection(targetId, ids[targetId]!);
    reloadNodes();
    if (firstPage != null) await selectPage(firstPage);
    notifyListeners();
    return ids[targetId];
  }

  /// A sidebar node from the history's form of one (`MatNode.toJson`), or
  /// null for a kind this build doesn't know.
  static TreeNode? _nodeFromHistory(Map<String, dynamic> j,
      {bool copy = false}) {
    final kind = nodeKindFromWire('${j['kind']}');
    final id = j['id'];
    if (kind == null || id is! String) return null;
    return TreeNode(
      id: id,
      kind: kind,
      parentId: j['parentId'] as String?,
      title: j['title'] as String? ?? '',
      position: j['position'] as String? ?? 'a0',
      color: j['color'] as String?,
      // Empty, not null: going back to a time before the icon takes it off.
      icon: j['icon'] as String? ?? '',
      // Where the dividers are is not part of what is put back: the one above
      // this page then may stand above another now. Null leaves it alone.
      divider: copy ? j['divider'] as String? : null,
      level: (j['level'] as num?)?.toInt() ?? 0,
      createdAt: (j['createdAt'] as num?)?.toInt(),
    );
  }

  // ── Moving blocks about ────────────────────────────────────────────────

  /// Shift an ink block's strokes with its box, by (dx, dy). Stroke
  /// coordinates are page-absolute (Ink Spec §3), so moving the block alone
  /// leaves the drawing where it was. Nothing for any other block, or for no
  /// move. Strokes are parallel `x` and `y` lists, not point pairs.
  ///
  /// The one place this arithmetic lives — a drag ([moveSelectedBy]), a
  /// clamp ([clampBlockToPage]) and the title-band repair all move ink, and
  /// each once had its own copy, or none.
  ///
  /// Through [InkStorage.strokesOf], because a block whose blob has not
  /// arrived carries no working list, and an unchecked cast threw out of the
  /// middle of a drag — leaving the blocks it had already reached moved, the
  /// rest not, and `notifyListeners` never called.
  void _translateInk(Block b, double dx, double dy) {
    if (b.type != BlockType.ink || (dx == 0 && dy == 0)) return;
    for (final sj in InkStorage.strokesOf(b.content)) {
      final m = sj as Map;
      final xs = m['x'], ys = m['y'];
      if (dx != 0 && xs is List) m['x'] = [for (final v in xs) (v as num) + dx];
      if (dy != 0 && ys is List) m['y'] = [for (final v in ys) (v as num) + dy];
    }
    // The canvas caches decoded strokes by `id#updatedAt`; bump it so the
    // painted ink follows the block instead of lagging until a reload.
    b.updatedAt = nowMs();
  }

  /// Move a box and whatever in it is written in page coordinates.
  ///
  /// An arrow moves only by its loose ends. The joined ones follow their
  /// shapes, and writing them would be a change to the arrow that nobody
  /// made: one that could win over somebody else's new label.
  void moveBy(Block b, double dx, double dy) {
    if (b.type == BlockType.connector) {
      if (shiftFlowEnds(b, dx, dy, looseIn: flow)) {
        b.updatedAt = nowMs();
      }
      return;
    }
    b.x += dx;
    b.y += dy;
    _translateInk(b, dx, dy);
  }

  // ── Page-surface geometry (CANVAS-1 v0.3) ──────────────────────────────

  static const double defaultPageHeight = 1400;
  static const double pageGrowMargin = 240;
  // In-page title band + left writing margin (OneNote-like page).
  static const double pageLeftMargin = 44;
  static const double titleBandHeight = 84; // title + date live here
  static const double contentTop = titleBandHeight + 8;

  /// Content-only extent (right & bottom edges), for page growth & fit.
  ({double right, double bottom}) contentExtent() {
    var right = pageLeftMargin, bottom = contentTop;
    for (final b in blocks) {
      if (b.type == BlockType.connector) {
        final r = blockRect(b);
        right = math.max(right, r.right);
        bottom = math.max(bottom, r.bottom);
        continue;
      }
      final bh = b.h ?? renderSizes[b.id]?.height ?? estimatedHeight(b);
      if (b.x + b.w > right) right = b.x + b.w;
      if (b.y + bh > bottom) bottom = b.y + bh;
    }
    return (right: right, bottom: bottom);
  }

  /// A height for a block that has neither a stored one nor a measured one.
  ///
  /// `renderSizes` is only written by blocks that actually built, and the
  /// canvas culls everything outside the viewport — so a long note further
  /// down the page reports nothing at all. A flat 60px guess for it made
  /// [contentExtent] report a bottom edge ABOVE the real content, which is the
  /// wrong direction for every caller: the page stops growing early, fit-to-
  /// content clips, and anything that appends "below the last box" lands on
  /// top of the user's writing.
  ///
  /// The estimate lives in `model/block_metrics.dart`, per type: code from its
  /// line count, a table from its rows, and a paragraph's inline tables from
  /// their own size rather than as the one line of text their reference is.
  /// It errs high where it must guess — a gap is a nit, an overlap hides
  /// somebody's writing.
  double estimatedHeight(Block b) => estimateBlockHeight(b);

  /// Content-based page size (used off-view, e.g. export). The on-screen page
  /// additionally grows to fill the viewport — computed in the canvas widget.
  Size pageSize() {
    final e = contentExtent();
    if (pageProps.isPaged) {
      // A sheet does not grow sideways, ever — that is what makes it a sheet.
      // It grows DOWNWARD by whole sheets, so the surface is always a whole
      // number of pages and a page break never lands in the middle of nothing.
      final paper = pageProps.paper;
      final sheets = math.max(1, (e.bottom / paper.height).ceil());
      return Size(paper.width, paper.height * sheets);
    }
    return Size(
      math.max(pageProps.pageWidth, e.right + pageGrowMargin),
      math.max(defaultPageHeight, e.bottom + pageGrowMargin),
    );
  }

  /// How many sheets the current page occupies. 1 in canvas mode, where the
  /// idea does not apply.
  int get sheetCount {
    if (!pageProps.isPaged) return 1;
    return math.max(
        1, (contentExtent().bottom / pageProps.paper.height).ceil());
  }

  /// The writing area of a sheet: the paper minus its margins.
  ///
  /// The left margin matches the canvas's own [pageLeftMargin] so text sits in
  /// the same place in both modes and switching does not shift a word.
  static const double sheetMargin = 64;

  ({double left, double top, double width}) sheetTextArea() {
    final paper = pageProps.paper;
    return (
      left: sheetMargin,
      top: contentTop,
      width: paper.width - sheetMargin * 2,
    );
  }

  /// Turn the current page into a sheet, or back into open canvas.
  ///
  /// Switching TO paged does the thing that makes page mode usable at all:
  /// "in page mode i think text boxes shouldnt be the default, it should be
  /// like a regular text/md editor. Basically ends up being just one really
  /// big box." So a page with nothing on it gets that one box, and a page with
  /// existing boxes keeps them — reflowing somebody's freeform layout into a
  /// column is a destructive guess, and the boxes are still theirs to move.
  void setPageLayout(String layout, {String? paper, bool? landscape}) {
    pushUndo();
    pageProps.layout = layout;
    if (paper != null) pageProps.paperSize = paper;
    if (landscape != null) pageProps.landscape = landscape;
    if (pageProps.isPaged) {
      _ensureSheetBody();
      // Every box is pulled inside the sheet: one left outside the paper is
      // content the user cannot see and will not find.
      for (final b in blocks) {
        clampBlockToPage(b);
      }
    }
    docRevision++;
    markDirty(); // which notifies
  }

  /// The one big box a paged page writes into, created if it is not there.
  ///
  /// Recognised by geometry rather than by a flag: it is the full-width text
  /// block at the top of the sheet. That means an imported or hand-made page
  /// that already looks like a document is treated as one, and it means
  /// nothing new has to be stored to know which box is "the body".
  Block? _ensureSheetBody() {
    final area = sheetTextArea();
    final existing = sheetBody();
    if (existing != null) return existing;
    if (blocks.isNotEmpty) return null; // their layout, not ours to replace
    final b = Block(
      type: BlockType.text,
      x: area.left,
      y: area.top,
      w: area.width,
      // The width is the sheet's, not the text's — a document body is a
      // column, and auto-width would shrink it to the longest line.
      content: {'text': '', 'autoWidth': false},
    );
    blocks.add(b);
    return b;
  }

  /// The body box of a paged page, or null when the page is a free layout.
  Block? sheetBody() {
    if (!pageProps.isPaged) return null;
    final area = sheetTextArea();
    for (final b in blocks) {
      if (b.type != BlockType.text) continue;
      if ((b.x - area.left).abs() > 24) continue;
      if ((b.w - area.width).abs() > 24) continue;
      return b;
    }
    return null;
  }

  /// OneNote-style intelligent placement: create near the click, but align to
  /// the writing margin and to nearby content instead of landing pixel-exact.
  Offset smartTextPosition(Offset click) {
    const alignX = 56.0; // snap-to-left-edge threshold
    const alignY = 22.0; // snap-to-neighbour threshold
    final contentBlocks = blocks.where((b) => b.type != BlockType.ink).toList();

    // Empty page, clicked anywhere up top → the standard top-left spot.
    if (contentBlocks.isEmpty && click.dy < contentTop + 220) {
      return const Offset(pageLeftMargin, contentTop);
    }

    // X: snap to the writing margin or a nearby block's left edge.
    final xs = <double>[pageLeftMargin, ...contentBlocks.map((b) => b.x)];
    var x = click.dx;
    var bestX = double.infinity;
    for (final cx in xs) {
      if ((cx - click.dx).abs() < (bestX - click.dx).abs()) bestX = cx;
    }
    x = (bestX - click.dx).abs() < alignX
        ? bestX
        : math.max(click.dx, pageLeftMargin);

    // Y: snap just under a nearby block, or align with a block's top.
    var y = math.max(click.dy - 12, contentTop);
    final ys = <double>[];
    for (final b in contentBlocks) {
      final bh = b.h ?? renderSizes[b.id]?.height ?? 60;
      ys
        ..add(b.y)
        ..add(b.y + bh + 14);
    }
    var bestY = double.infinity;
    for (final cy in ys) {
      if ((cy - y).abs() < (bestY - y).abs()) bestY = cy;
    }
    if (bestY.isFinite && (bestY - y).abs() < alignY) y = bestY;

    return Offset(math.max(x, pageLeftMargin), math.max(y, contentTop));
  }

  Rect contentBounds() {
    if (blocks.isEmpty) return Rect.fromLTWH(0, 0, pageProps.pageWidth, 400);
    var r = Rect.zero;
    var first = true;
    for (final b in blocks) {
      final bh = b.h ?? renderSizes[b.id]?.height ?? 60;
      final br = Rect.fromLTWH(b.x, b.y, b.w, bh);
      r = first ? br : r.expandToInclude(br);
      first = false;
    }
    return r;
  }

  /// Content never above/left of the page origin (CANVAS-1 v0.3), and never
  /// underneath the title band (style guide §7f).
  ///
  /// The band is drawn as a `Positioned` overlay in the same coordinate space
  /// as the blocks, so a block placed above [contentTop] renders *through* the
  /// page title — the two strike each other out and neither is readable. The
  /// band already declared its height ([titleBandHeight]); nothing enforced it.
  /// The title is part of the page's layout, so the layout is where it is
  /// reserved.
  ///
  /// **A clamp is a move**, and handwriting has to come with it (v1.0.2 bug
  /// 20, GitHub #20). A stroke's points are page-absolute (Ink Spec §3), so
  /// setting an ink box's `x`/`y` here moved the box and left the drawing
  /// where it was — the dashed outline jumped below the title band, or back
  /// inside the sheet, and the strokes stayed put. That is the reported
  /// "the selection box moves but the content does not", and since a box and
  /// strokes that disagree re-fit the next time anything measures them,
  /// likely the "things jump after deleting something" too.
  void clampBlockToPage(Block b) {
    if (b.type == BlockType.connector) return; // it goes where its shapes go
    final x0 = b.x, y0 = b.y;
    if (b.x < 0) b.x = 0;
    if (b.y < contentTop) b.y = contentTop;
    if (pageProps.isPaged) {
      // On a sheet the right edge is real. A box dragged past it is content
      // the user cannot see and will not print, so it is pulled back inside —
      // and narrowed first if it is simply too wide to fit at all. Never
      // handwriting: its box is the extent of its strokes, so a narrower box
      // over the same strokes is one that lies about them. Too wide to fit,
      // it is pinned to the margin and runs off the right as it was drawn.
      final paper = pageProps.paper;
      final maxW = paper.width - sheetMargin * 2;
      if (b.w > maxW && b.type != BlockType.ink) b.w = maxW;
      final maxX = paper.width - sheetMargin - b.w;
      if (b.x > maxX) b.x = math.max(sheetMargin, maxX);
      if (b.x < sheetMargin) b.x = sheetMargin;
    }
    _translateInk(b, b.x - x0, b.y - y0);
  }

  /// Push imported or legacy blocks out from under the title band.
  ///
  /// [clampBlockToPage] only runs on blocks the user moves. A page that
  /// arrived from the OneNote importer — or that was written before the band
  /// reserved its space — can already have content up there, and healing it on
  /// open is the same shape as `_repairImportedFieldCodes`.
  ///
  /// Returns how many blocks moved, so the caller can decide whether the page
  /// is dirty. The whole page shifts **together** when anything is above the
  /// band, rather than each stray block being clamped onto the same line: a
  /// note's blocks are positioned relative to each other, and collapsing two of
  /// them onto one y would destroy that.
  int repairTitleBandOverlap() {
    var top = double.infinity;
    for (final b in blocks) {
      // **Ink never triggers this.** A stroke's coordinates are page-absolute
      // and its block's box is DERIVED from them (`_refitInkBounds`), so a
      // pen mark anywhere near the top of the page was dragging every text
      // box, picture and equation down with it — up to 92px, saved before
      // anybody saw it, and out of reach of Ctrl+Z because opening a page
      // clears the undo stack. Drawing at the top of a page is not a defect
      // to heal; it is drawing.
      // Nor does an arrow, whose place is its shapes' and not its box's.
      if (b.type == BlockType.ink || b.type == BlockType.connector) continue;
      if (b.y < top) top = b.y;
    }
    if (top == double.infinity || top >= contentTop) return 0;
    final shift = contentTop - top;
    var moved = 0;
    for (final b in blocks) {
      if (b.type == BlockType.ink) {
        // If ink IS moved it must be moved properly: the strokes are absolute,
        // so shifting only the box walks the selection away from the drawing.
        _translateInk(b, 0, shift);
      }
      shiftFlowEnds(b, 0, shift);
      b.y += shift;
      moved++;
    }
    return moved;
  }

  // ── Tree ops ───────────────────────────────────────────────────────────

  /// New sections take these in turn. Sections that already exist are never
  /// touched: this only decides what a section made from now on starts with.
  static final _sectionColors = [for (final h in sectionPalette) h.token];

  /// [afterId] (a section's own menu, owner 1 Dec: "anywhere in a notebook
  /// section list i right click id like to be able to create a new section
  /// and have it inserted there") puts it just below that section, in its
  /// group.
  ///
  /// [nameIt] opens the new row's name for typing; the sidebar's buttons and
  /// menus ask for it. Anything else (the phone layout, a script) does not, so
  /// no name field opens later in a window that did not ask.
  Future<void> addSection(
      {String? groupId, String? afterId, bool nameIt = false}) async {
    final count = nodes.where((n) => n.kind == NodeKind.section).length;
    // A new section goes just below the one being worked in, and into its
    // group if it is in one, rather than at the very end of the notebook. An
    // explicit [groupId] (made from a group's own menu) goes at that group's end.
    final asked = afterId == null ? null : node(afterId);
    final here = groupId != null
        ? null
        : (asked?.kind == NodeKind.section ? asked : activeSection);
    final into = groupId ?? (here?.kind == NodeKind.section ? here?.parentId : null);
    final n = _putNode(
        notebookId!,
        TreeNode(
            kind: NodeKind.section,
            parentId: into,
            title: strings.defaultSectionName(count + 1),
            color: _sectionColors[count % _sectionColors.length],
            position: _nextPosition()));
    // A name nobody chose is a name to change: the row opens for typing, as a
    // new group's does (owner, 1 Dec: "have the carret in the section title
    // box"). Set before the row is first drawn, which happens during the page
    // switch below.
    if (nameIt) sectionToRename = n.id;
    reloadNodes();
    if (here != null && here.kind == NodeKind.section) {
      reorderNode(n.id, here.id, after: true, undoable: false);
    }
    // The section and its first page are one step: undo takes both away. The
    // page's title is not opened for typing: the section's name is.
    await addPage(sectionId: n.id, recordUndo: false, focusTitle: false);
    pushCreateUndo(n.id);
  }

  /// The section the navigator should open for renaming the next time it
  /// draws that row, then forget; see [groupToRename].
  String? sectionToRename;

  /// [afterId], a group or a section, puts the new group just below that
  /// group, or below the group that section is in. Groups are only ever at
  /// the top (`model/tree_shape.dart`), so from a loose section it goes last
  /// among the groups, which is where a new one always went.
  void addSectionGroup({String? afterId}) {
    final count = nodes.where((n) => n.kind == NodeKind.sectionGroup).length;
    final g = _putNode(
        notebookId!,
        TreeNode(
            kind: NodeKind.sectionGroup,
            title: strings.defaultGroupName(count + 1),
            position: _nextPosition()));
    reloadNodes();
    final at = afterId == null ? null : node(afterId);
    final besideGroup = at?.kind == NodeKind.sectionGroup
        ? at
        : (at?.parentId == null ? null : node(at!.parentId!));
    if (besideGroup != null && besideGroup.kind == NodeKind.sectionGroup) {
      reorderNode(g.id, besideGroup.id, after: true, undoable: false);
    }
    // A name nobody chose is a name to change: open it for typing.
    groupToRename = g.id;
    pushCreateUndo(g.id);
    notifyListeners();
  }

  /// The group the navigator should open for renaming the next time it draws
  /// that row, then forget. Set when a group is made, so "Group 1" arrives
  /// already selected for typing over rather than as a name to hunt for.
  String? groupToRename;

  /// The colour the next section made will take, so the "New section" row in
  /// the plus menu can show it before anyone clicks.
  String get nextSectionColorToken {
    final count = nodes.where((n) => n.kind == NodeKind.section).length;
    // Sections flow on from the notebook's own colour (owner, 25 Nov): a
    // notebook in Fern starts its sections at Fern and runs round the wheel.
    final start = notebookId == null
        ? 0
        : _sectionColors.indexOf(notebookColour(notebookId!));
    return _sectionColors[(start + count) % _sectionColors.length];
  }

  /// A new page beside the one you are on — never one of its children, and
  /// never above them.
  ///
  /// It used to append at the end of the section with `level: 0`, which went
  /// wrong in two ways. Positions are lexicographic keys, and the importer
  /// mints them from a millisecond base (`onenote_import.dart`), so a new
  /// page's key is not reliably after an imported page's — land between a
  /// parent and its sub-pages at level 0 and those sub-pages become YOURS,
  /// because nesting is "the contiguous following run of deeper pages". That
  /// is the reported "it transfers the sub pages to this new page". And a page
  /// made while reading page 3 of 50 belongs near page 3, not at the bottom.
  ///
  /// So the position is not guessed. The section's pages are put in the order
  /// they should be in and renumbered — the same thing `sortSection` does, and
  /// bounded the same way, by the number of pages in one section.
  /// **The shape of the page a new page is filed next to.**
  ///
  /// A page's shape is its [PageProps] — ruling or grid, grid size, width,
  /// and whether it is a boundless canvas or a sheet of paper. A new page
  /// takes it from [filedAfter], the page it is being inserted beneath, or
  /// from the last page already in the section when it is going at the end.
  ///
  /// **Why from the neighbour rather than from the page on screen.** Only the
  /// paper size and orientation were ever carried over, and they were taken
  /// from whatever page you happened to be looking at — so setting a section
  /// to grid paper did nothing for the next page in it, while adding a page
  /// to Maths straight after reading an essay in English dragged the essay's
  /// shape across. Pages live in sections, so the neighbour is the honest
  /// source: set your Maths pages to grid once and new Maths pages are grid,
  /// with nothing to configure and no setting to find.
  ///
  /// This is what replaced page templates for the LAYOUT half of the job
  /// ([duplicatePage] is the other half): the shape applies itself instead of
  /// being asked for, which is the only version of it that costs no clicks.
  ///
  /// Null when the section has no pages yet — then the defaults are right.
  Future<PageProps?> _shapeToInherit(
      String sectionId, TreeNode? filedAfter) async {
    final nb = notebookId;
    if (nb == null) return null;
    final existing = pagesOf(sectionId);
    final src = filedAfter ?? (existing.isEmpty ? null : existing.last);
    if (src == null) return null;
    // The open page's props are the ones on the SCREEN, which can be newer
    // than the ones on disk — the shape may have been changed a moment ago.
    final from =
        src.id == pageId ? pageProps : (await engine.loadPage(nb, src.id)).props;
    // A copy: `PageProps` is mutable, and the new page must not share the
    // object the page it was modelled on is still using.
    return PageProps.fromJson(from.toJson());
  }

  /// Give the page just created in [sectionId] the shape of its neighbour.
  ///
  /// Written BEFORE the page is opened, so [selectPage] loads it the way it
  /// loads any other page's and nothing has to be marked dirty.
  Future<void> _inheritShape(String sectionId, TreeNode? filedAfter,
      String newPageId) async {
    // The notebook the page was made in, read before the wait: another may be
    // open by the time the neighbour's shape has been read.
    final nb = notebookId!;
    final shape = await _shapeToInherit(sectionId, filedAfter);
    if (shape != null) importPage(nb, newPageId, const <Block>[], shape);
  }

  Future<void> addPage(
      {String? sectionId, bool recordUndo = true, bool focusTitle = true}) async {
    sectionId ??= sectionOf(pageId) ??
        nodes.where((n) => n.kind == NodeKind.section).firstOrNull?.id;
    if (sectionId == null) return;

    final siblings = pagesOf(sectionId);
    final at = siblings.indexWhere((p) => p.id == pageId);
    final current = at < 0 ? null : siblings[at];

    final n = TreeNode(
      kind: NodeKind.page,
      parentId: sectionId,
      title: strings.defaultPageName,
      // A sibling of what you are on: from a sub-page you get another
      // sub-page, at the same indent, under the same parent.
      level: current?.level ?? 0,
      position: _nextPosition(),
    );

    if (current == null) {
      _putNode(notebookId!, n);
    } else {
      // Skip past everything indented BENEATH the current page, so the new
      // page lands after its whole subtree and cannot come between a parent
      // and its children.
      var after = at;
      while (after + 1 < siblings.length &&
          siblings[after + 1].level > current.level) {
        after++;
      }
      final ordered = [...siblings]..insert(after + 1, n);
      var seq = nowMs();
      for (final p in ordered) {
        p.position = 'a${(seq++).toString().padLeft(15, '0')}';
        _putNode(notebookId!, p);
      }
    }

    // The shape of the page it is filed next to — see [_shapeToInherit]. A
    // notebook you are writing an essay in should not drop back to open
    // canvas every time you start the next page, and a section you set to
    // grid paper should stay grid paper.
    final madeIn = notebookId;
    await _inheritShape(sectionId, current, n.id);
    // A notebook switched to meanwhile is not the one this page is in.
    if (notebookId != madeIn) return;
    reloadNodes();
    await selectPage(n.id);
    if (pageProps.isPaged) {
      // A sheet needs its body box, and its blocks pulled inside the paper.
      // That is [setPageLayout]'s work, not a property assignment's.
      setPageLayout('paged',
          paper: pageProps.paperSize, landscape: pageProps.landscape);
    }
    // Cursor lands in the title (OneNote behaviour), unless the page came
    // with a new section, whose name is the one to type.
    if (focusTitle) pendingTitleEdit = n.id;
    // After the page switch, which clears the stack (see [deleteNode]).
    if (recordUndo) pushCreateUndo(n.id);
    notifyListeners();
  }

  /// A new page indented one level UNDER the one you are on.
  ///
  /// The deliberate version of what [addPage] must never do by accident. It
  /// takes no children from the current page — it is inserted directly beneath
  /// it, ahead of any existing sub-pages, so those stay where they were.
  Future<void> addSubpage() async {
    final current = pageId == null ? null : node(pageId!);
    if (current == null || current.kind != NodeKind.page) return addPage();
    final sectionId = current.parentId;
    if (sectionId == null) return addPage();

    final siblings = pagesOf(sectionId);
    final at = siblings.indexWhere((p) => p.id == current.id);
    if (at < 0) return addPage();

    final n = TreeNode(
      kind: NodeKind.page,
      parentId: sectionId,
      title: strings.defaultPageName,
      // Clamped to the same 0..2 the indent action allows; a page already at
      // the deepest level gets a sibling rather than an illegal fourth level.
      level: (current.level + 1).clamp(0, 2),
      position: _nextPosition(),
    );
    final ordered = [...siblings]..insert(at + 1, n);
    var seq = nowMs();
    for (final p in ordered) {
      p.position = 'a${(seq++).toString().padLeft(15, '0')}';
      _putNode(notebookId!, p);
    }
    // From the page it is filed under, for the same reason as [addPage].
    final madeIn = notebookId;
    await _inheritShape(sectionId, current, n.id);
    // A notebook switched to meanwhile is not the one this page is in.
    if (notebookId != madeIn) return;
    reloadNodes();
    await selectPage(n.id);
    if (pageProps.isPaged) {
      setPageLayout('paged',
          paper: pageProps.paperSize, landscape: pageProps.landscape);
    }
    pendingTitleEdit = n.id;
    pushCreateUndo(n.id);
    notifyListeners();
  }

  /// **Copy a page — everything on it — to a new page just below it.**
  ///
  /// The honest version of what page templates were reaching for. A layout
  /// you want again is a page you keep, and copying one needs no new noun, no
  /// picker and no preview, because you are looking at the thing you are
  /// about to copy. The owner on templates: *"at the moment they really arent
  /// that helpful at all, i havent personally used them beyond basic testing,
  /// and i think in their current format they arent actually useful to really
  /// anyone."*
  ///
  /// Sub-pages are NOT copied: this is one page, filed after the source's
  /// whole subtree so it can never land between a page and its children.
  /// Returns the copy's id, or null when there was nothing to copy.
  Future<String?> duplicatePage(String pageId) async {
    final nb = notebookId;
    final src = node(pageId);
    final sectionId = src?.parentId;
    if (nb == null ||
        src == null ||
        src.kind != NodeKind.page ||
        sectionId == null) {
      return null;
    }
    // The source is usually the page being looked at, and its last keystroke
    // may still be sat on the save debounce. Copy what is on the SCREEN, not
    // what was last written to disk.
    await flushSave();
    final data = await engine.loadPage(nb, pageId);

    final siblings = pagesOf(sectionId);
    final at = siblings.indexWhere((p) => p.id == pageId);
    if (at < 0) return null;
    final copy = TreeNode(
      kind: NodeKind.page,
      // The same words [Repository.duplicateNotebook] uses, so the two things
      // in this app that duplicate are named the same way.
      title: strings.defaultCopyName(src.title),
      parentId: sectionId,
      color: src.color,
      icon: src.icon,
      level: src.level,
      position: _nextPosition(),
    );
    // Past everything indented beneath the source, the rule [addPage] follows.
    var after = at;
    while (after + 1 < siblings.length &&
        siblings[after + 1].level > src.level) {
      after++;
    }
    final ordered = [...siblings]..insert(after + 1, copy);
    var seq = nowMs();
    for (final p in ordered) {
      p.position = 'a${(seq++).toString().padLeft(15, '0')}';
      _putNode(nb, p);
    }

    // **A new id for every block.** A block id is the handle that a reminder,
    // a flashcard's review history and a link hold a block by, so a copy that
    // reused them would answer for the original — two pages laying claim to
    // one review schedule. Blob references are copied AS THEY ARE: the bytes
    // are content-addressed, so a picture is shared rather than stored twice.
    final oldToNew = <String, String>{};
    final copied = [
      for (final b in data.blocks)
        Block.fromJson({...b.toJson(), 'id': oldToNew[b.id] = newId()})
    ];
    // A graph or substitute block names the equation it was made from by id.
    // Without this the copy's graph followed the ORIGINAL page's equation:
    // edit the numbers on the copy and its graph did not move.
    relinkGraphsIn(copied, oldToNew);
    importPage(nb, copy.id, copied, data.props);

    _copyOwnProtection(pageId, copy.id);

    reloadNodes();
    await selectPage(copy.id);
    pendingTitleEdit = copy.id; // the first thing anybody does is name it
    notifyListeners();
    return copy.id;
  }

  /// **A locked page must not launder into an unlocked copy.** A passcode on
  /// the section above is inherited for free, because a lock is resolved by
  /// walking UP from the page — but one on [from] itself has to come along to
  /// [to]. The copy is exactly as unlocked as the source is at this moment,
  /// which is the honest answer: reading the source is what you just did.
  void _copyOwnProtection(String from, String to) {
    final own = protectionFor(from);
    if (own == null) return;
    _repo.setSetting(_protectKey(to), own.toJson());
    _protectedIds.add(to);
    if (_unlocked.containsKey(from)) {
      _unlocked[to] = _unlocked[from];
    }
    // **Except under "Every time it is opened", where the copy asks.** That
    // policy's unlock lives in [_visitUnlocks] and lasts one visit, and the
    // `selectPage` that follows a copy is a visit to a different page — so
    // there is nothing to carry, and carrying it would be carrying it past
    // the one thing it is scoped to. The sentence above is about the three
    // CACHED policies; this is the fourth behaving as it says on the dialog.
    _gateRevision++;
  }

  void renameNode(String id, String title) {
    final n = node(id);
    if (n == null) return; // deleted while a menu was open
    n.title = title;
    _putNode(notebookId!, n);
    bumpNodes();
    notifyListeners();
  }

  /// The colour tokens a section can be given, in picker order: the same eight
  /// new sections cycle through. A section with no token (made before sections
  /// cycled) renders as `ink`, the app's own colour.
  static final List<String?> sectionColorTokens = _sectionColors;

  /// Recolour a section.
  ///
  /// The colour chip has always been rendered but only ever *written* by the
  /// OneNote importer, so on a notebook you started yourself every section was
  /// the same colour with no way to change it — a control that looks
  /// interactive and isn't.
  void setNodeColor(String id, String? token) {
    final n = node(id);
    if (n == null) return; // deleted while a menu was open
    n.color = token;
    _putNode(notebookId!, n);
    bumpNodes();
    notifyListeners();
  }

  /// Give a section or page an icon, or null for its own again. See
  /// [TreeNode.icon] for why taking one off is stored as empty.
  void setNodeIcon(String id, String? token) {
    final n = node(id);
    if (n == null || (n.icon ?? '') == (token ?? '')) return;
    n.icon = token ?? '';
    _putNode(notebookId!, n);
    bumpNodes();
    notifyListeners();
  }

  // ── Dividers between pages (issue #117) ────────────────────────────────

  /// Put a divider above page [id] saying [label] (empty: a plain line), or
  /// take the one there off with null.
  void setPageDivider(String id, String? label) {
    final n = node(id);
    if (n == null || n.kind != NodeKind.page || n.dividerLabel == label?.trim()) {
      return;
    }
    final before = _placesAround(n, n.parentId);
    n.divider = TreeNode.dividerOf(label);
    _putNode(notebookId!, n);
    _pushPlacesUndo(before);
    bumpNodes();
    notifyListeners();
  }

  /// Drag the divider above page [fromId] to above or below page [targetId],
  /// in the same section. Below the last page there is nothing for it to
  /// divide, so it stays where it was; and so it does where one already is.
  void movePageDivider(String fromId, String targetId, {required bool after}) {
    final from = node(fromId), target = node(targetId);
    if (from?.dividerLabel == null || target?.parentId != from!.parentId) return;
    // Above whichever top-level page starts there: a divider is not drawn
    // inside a page's subpages, where folding would hide it.
    final tops = [
      for (final p in pagesOf(from.parentId!))
        if (p.level == 0 || p.id == targetId) p
    ];
    var at = tops.indexWhere((p) => p.id == targetId);
    if (at < 0) return;
    if (after) at++;
    while (at > 0 && at < tops.length && tops[at].level > 0) {
      after ? at++ : at--;
    }
    if (at >= tops.length) return;
    final before = _placesAround(from, from.parentId);
    if (!_giveDivider(from, tops[at])) return;
    _pushPlacesUndo(before);
    bumpNodes();
    notifyListeners();
  }

  /// Hand [from]'s divider to [to]. False when [to] has one of its own, which
  /// is never written over.
  bool _giveDivider(TreeNode from, TreeNode to) {
    if (from.dividerLabel == null || to.dividerLabel != null || from == to) {
      return false;
    }
    to.divider = from.divider;
    from.divider = '';
    _putNode(notebookId!, to);
    _putNode(notebookId!, from);
    return true;
  }

  /// Page [n] is about to leave its place, with its subpages when [withRun]:
  /// the divider above it stays where it is, above the page that moves up.
  /// With nothing left below it (or another divider right there) it goes along,
  /// so a label somebody typed is never lost. Returns the page that took it.
  TreeNode? _leaveDivider(TreeNode n, {bool withRun = true}) {
    if (n.kind != NodeKind.page || n.dividerLabel == null) return null;
    final siblings = pagesOf(n.parentId!);
    var at = siblings.indexWhere((p) => p.id == n.id) + 1;
    if (at == 0) return null;
    while (withRun && at < siblings.length && siblings[at].level > n.level) {
      at++;
    }
    if (at >= siblings.length) return null;
    return _giveDivider(n, siblings[at]) ? siblings[at] : null;
  }

  /// Deleted page → the page its divider was left with, so bringing the page
  /// back puts it under its divider again.
  final Map<String, String> _dividerLeftWith = {};

  void _takeDividerBack(String restored) {
    final left = _dividerLeftWith.remove(restored);
    final n = node(restored), holder = node(left);
    if (n == null || holder == null || n.parentId != holder.parentId) return;
    if (_giveDivider(holder, n)) bumpNodes();
  }

  /// Subpage indent (ORG-6): level 0..2.
  void indentPage(String id, int delta) {
    final n = node(id);
    if (n == null || n.kind != NodeKind.page) return;
    // A subpage folds away with its page, and must not take a divider with it.
    if (delta > 0) _leaveDivider(n);
    n.level = (n.level + delta).clamp(0, 2);
    _putNode(notebookId!, n);
    bumpNodes();
    notifyListeners();
  }

  /// Reorder among siblings (ORG-2, menu-driven for MVP).
  /// Drop [movingId] immediately before or after [targetId] among its siblings
  /// (ORG-2).
  ///
  /// Rebuilds every sibling's position rather than inventing a key between two
  /// neighbours: the position scheme is `'a' + padded-ms`, so there is no
  /// guaranteed gap between adjacent keys, and manufacturing one would collide
  /// eventually. Rewriting the run is O(siblings) and always correct.
  ///
  /// Subpages travel with their parent, for the same reason section sorting
  /// does it: the navigator renders hierarchy from contiguous runs, so moving
  /// a page without its children silently reparents them.
  void reorderNode(String movingId, String targetId,
      {required bool after, bool undoable = true}) {
    final moving = node(movingId), target = node(targetId);
    if (moving == null || target == null || movingId == targetId) return;
    if (moving.kind != target.kind) return;

    // The moving node is counted even when it comes from another parent (a
    // section dragged into a group at a chosen row): it is re-parented below.
    final siblings = nodes
        .where((s) =>
            s.kind == moving.kind &&
            (s.parentId == target.parentId || s.id == movingId))
        .toList();
    if (siblings.isEmpty) return;

    // Group each top-level entry with the deeper-level run that follows it.
    final groups = <List<TreeNode>>[];
    for (final s in siblings) {
      if (s.level == 0 || groups.isEmpty) {
        groups.add([s]);
      } else {
        groups.last.add(s);
      }
    }
    final movingGroup =
        groups.where((g) => g.any((n) => n.id == movingId)).firstOrNull;
    if (movingGroup == null) return;
    // Dropping a page onto its own subpage would try to nest it inside itself.
    if (movingGroup.any((n) => n.id == targetId) &&
        movingGroup.first.id != targetId) {
      return;
    }
    final before = _placesAround(moving, target.parentId);
    _leaveDivider(movingGroup.first);
    groups.remove(movingGroup);
    final targetGroup =
        groups.where((g) => g.any((n) => n.id == targetId)).firstOrNull;
    final at = targetGroup == null
        ? groups.length
        : groups.indexOf(targetGroup) + (after ? 1 : 0);
    groups.insert(at.clamp(0, groups.length), movingGroup);
    // Just above the first page under a divider is still under the divider.
    if (!after && targetGroup != null) {
      _giveDivider(targetGroup.first, movingGroup.first);
    }

    // Re-parent in case the page came from another section.
    if (moving.parentId != target.parentId) {
      moving.parentId = target.parentId;
    }
    var seq = nowMs();
    for (final g in groups) {
      for (final n in g) {
        n.position = 'a${(seq++).toString().padLeft(15, '0')}';
        _putNode(notebookId!, n);
      }
    }
    if (undoable) _pushPlacesUndo(before);
    reloadNodes();
    notifyListeners();
  }

  /// **Send [id] to the end of the list it is in.**
  ///
  /// The owner: *"if i drop it anywhere in the column below the existing
  /// pages, it should move it to the bottom."* Which is what dropping
  /// something in the space under a list means everywhere else — and until
  /// now meant nothing at all here, because the only drop targets were the
  /// rows themselves and there is no row down there to hit.
  ///
  /// Not [reorderNode] against the last row, for two reasons. A page dropped
  /// past the end of the list is a TOP-LEVEL page by the act of putting it
  /// there, so a subpage dragged down here is promoted rather than left as an
  /// orphan indented under nothing. And the last row is often a subpage, so
  /// "after the last row" and "at the end of the list" are different places.
  ///
  /// [into] re-parents on the way, for a section dropped below every group:
  /// it belongs to the notebook now, not to whichever group it came out of.
  void moveNodeToEnd(String id, {String? into, bool reparent = false}) {
    final n = node(id);
    if (n == null) return;
    final before = _placesAround(n, reparent ? into : n.parentId);
    _leaveDivider(n, withRun: false);
    if (reparent) n.parentId = into;
    // A page that lands at the end of a section's list is a page of that
    // section, not a subpage of whatever used to be above it.
    if (n.kind == NodeKind.page) n.level = 0;
    // One millisecond past the latest sibling rather than simply "now": two
    // drops inside the same millisecond would otherwise tie, and a tie is
    // decided by whatever the id sort does, which is not what was asked for.
    var last = nowMs();
    for (final s in nodes) {
      if (s.kind != n.kind || s.parentId != n.parentId || s.id == n.id) {
        continue;
      }
      final v = int.tryParse(s.position.replaceFirst('a', ''));
      if (v != null && v >= last) last = v + 1;
    }
    n.position = 'a${last.toString().padLeft(15, '0')}';
    _putNode(notebookId!, n);
    _pushPlacesUndo(before);
    reloadNodes();
    notifyListeners();
  }

  void moveNode(String id, int delta) {
    final n = node(id);
    if (n == null) return;
    final siblings = nodes
        .where((s) => s.kind == n.kind && s.parentId == n.parentId)
        .toList();
    final i = siblings.indexWhere((s) => s.id == id);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= siblings.length) return;
    final other = siblings[j];
    final before = _placesAround(n, n.parentId);
    final tmp = n.position;
    n.position = other.position;
    other.position = tmp;
    // A divider keeps its place, so the two trade that as well.
    if (n.divider != other.divider) {
      final d = n.divider ?? '';
      n.divider = other.divider ?? '';
      other.divider = d;
    }
    _putNode(notebookId!, n);
    _putNode(notebookId!, other);
    _pushPlacesUndo(before);
    reloadNodes();
    notifyListeners();
  }

  void moveSectionToGroup(String sectionId, String? groupId) {
    final n = node(sectionId);
    if (n == null || n.kind != NodeKind.section) return;
    final before = _placesAround(n, groupId);
    n.parentId = groupId;
    _putNode(notebookId!, n);
    _pushPlacesUndo(before);
    reloadNodes();
    notifyListeners();
  }

  // ── Undo for a move within the notebook ────────────────────────────────
  //
  // Owner, 1 Dec: "ctrl + z doesnt undo a group move". Reordering pushed a
  // snapshot of the open PAGE, which says nothing about where sections,
  // groups or pages sit, so Ctrl+Z restored the page and left the order as it
  // was; Move up and Move down pushed nothing at all. This records where the
  // moved thing and its neighbours were, and where they went.

  static const _kPlaces = 'places';

  /// Where [moving] and everything of its kind beside it (in its list now,
  /// and in [intoParent]'s) are: id, parent, position, level, divider.
  List<List<Object?>> _placesAround(TreeNode moving, String? intoParent) => [
        for (final n in nodes)
          if (n.kind == moving.kind &&
              (n.id == moving.id ||
                  n.parentId == moving.parentId ||
                  n.parentId == intoParent))
            [n.id, n.parentId, n.position, n.level, n.divider]
      ];

  /// Record a move as one step, from [before] to how those nodes are now.
  void _pushPlacesUndo(List<List<Object?>> before) {
    final after = [
      for (final e in before)
        if (_byId(e[0] as String) case final n?)
          [n.id, n.parentId, n.position, n.level, n.divider]
    ];
    _undo.add(jsonEncode({
      _kPlaces: {'nb': notebookId, 'before': before, 'after': after}
    }));
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
    undoSerial++;
  }

  TreeNode? _byId(String id) => nodes.where((n) => n.id == id).firstOrNull;

  static Map<String, dynamic>? _placesOf(Object entry) {
    if (entry is! String || !entry.startsWith('{"$_kPlaces"')) return null;
    return ((jsonDecode(entry) as Map<String, dynamic>)[_kPlaces] as Map)
        .cast<String, dynamic>();
  }

  /// Put the nodes named in [m]'s [which] list back where it says.
  void _applyPlaces(Map<String, dynamic> m, String which) {
    if (m['nb'] != notebookId) return;
    for (final e in (m[which] as List).cast<List>()) {
      final n = _byId(e[0] as String);
      if (n == null) continue;
      n
        ..parentId = e[1] as String?
        ..position = e[2] as String
        ..level = (e[3] as num).toInt()
        ..divider = e[4] as String? ?? (n.divider == null ? null : '');
      _putNode(notebookId!, n);
    }
    reloadNodes();
    navRevision++;
    notifyListeners();
  }

  /// **Drop one section on another to group them.**
  ///
  /// Two loose sections become the two members of a new group, which takes the
  /// place of the one that was dropped on and opens for renaming. When the one
  /// dropped on is already in a group there is nothing to make: the other joins
  /// that group. The two keep the order they already had, so nothing is
  /// shuffled by the act of grouping them.
  ///
  /// Returns the group the two now share, or null when nothing happened (the
  /// same section twice, something that is not a section, a read-only notebook).
  String? groupSectionsTogether(String movingId, String targetId) {
    final a = node(movingId), b = node(targetId);
    if (a == null || b == null || a.id == b.id) return null;
    if (a.kind != NodeKind.section || b.kind != NodeKind.section) return null;
    if (notebookIsReadOnly(notebookId!)) return null;
    final existing = b.parentId;
    if (existing != null) {
      // Into the group AT the row it was dropped on (just below it), not at the
      // group's far end: the drop said where, and a second drag to put it there
      // was the complaint. [reorderNode] also moves it across groups.
      reorderNode(a.id, b.id, after: true);
      return existing;
    }
    pushUndo();
    final count = nodes.where((n) => n.kind == NodeKind.sectionGroup).length;
    final g = _putNode(
        notebookId!,
        TreeNode(
            kind: NodeKind.sectionGroup,
            title: strings.defaultGroupName(count + 1),
            position: b.position));
    a.parentId = g.id;
    b.parentId = g.id;
    _putNode(notebookId!, a);
    _putNode(notebookId!, b);
    reloadNodes();
    groupToRename = g.id;
    notifyListeners();
    return g.id;
  }

  /// **Make a group around one section** — *Move to group ▸ New group* (#18).
  ///
  /// The group takes the section's place in the list and the section goes
  /// into it, so nothing moves on screen but the indent; the group's name
  /// opens for typing, as any new group's does. Returns the group, or null
  /// when nothing happened.
  ///
  /// No "made a group" undo step, as with [groupSectionsTogether]: undoing a
  /// made group deletes it, and this one is made with a section inside, which
  /// would go to the recycle bin with it.
  String? groupSectionAlone(String sectionId) {
    final s = node(sectionId);
    if (s == null || s.kind != NodeKind.section) return null;
    if (notebookIsReadOnly(notebookId!)) return null;
    final count = nodes.where((n) => n.kind == NodeKind.sectionGroup).length;
    // Top level, always: the navigator draws groups at the top level only.
    // A section already in a group leaves it, and the new group stands where
    // that group does.
    final at = node(s.parentId)?.position ?? s.position;
    final g = _putNode(
        notebookId!,
        TreeNode(
            kind: NodeKind.sectionGroup,
            title: strings.defaultGroupName(count + 1),
            position: at));
    s.parentId = g.id;
    _putNode(notebookId!, s);
    reloadNodes();
    groupToRename = g.id;
    notifyListeners();
    return g.id;
  }

  TreeNode? node(String? id) =>
      id == null ? null : nodes.where((n) => n.id == id).firstOrNull;

  // ── Recycle bin (ORG-7) ────────────────────────────────────────────────

  List<({String id, String kind, String title, int deletedAt})>
      deletedNodes() => _repo.loadDeletedNodes(notebookId!);

  Future<void> restoreDeleted(String id) async {
    if (notebookIsReadOnly(notebookId!)) return;
    // Restore is the ONLY thing that clears a delete (ADR-0006 §6a.3). An edit
    // must never resurrect a deleted node, or "delete wins" would silently
    // become "whichever device wrote last wins".
    _recordRestored(notebookId!, _repo.restoreNode(notebookId!, id));
    reloadNodes();
    _takeDividerBack(id);
    notifyListeners();
  }

  /// Tell the log every node a restore took out of the recycle bin (S6). The
  /// container restores the subtree and the ancestors; a restore recorded
  /// for the one node named left the rest in the bin on every other device.
  void _recordRestored(String nb, List<String> ids) {
    final r = _recorderFor(nb);
    if (r == null) return;
    for (final id in ids) {
      r.nodeRestored(id);
    }
    // What is still in the bin here and the log now has live: a page that
    // went in with its section stays in the bin when only a page beside it
    // is restored (which brings the section back). The log only knew it as
    // "under a deleted section", so it says so now, at the same instant.
    for (final e in _repo.deletedNodeStamps(nb).entries) {
      if (_liveInLog(r, e.key)) r.nodeDeleted(e.key, at: e.value);
    }
  }

  /// Whether [id] is in the recycle bin because another device had deleted
  /// it for good while this or another device was still changing it (S6,
  /// ADR-0009 §4). The bin says so on its row.
  bool deletedAfterPurgeElsewhere(String id) {
    final nb = notebookId;
    if (nb == null) return false;
    return _recorders[nb]?.state.nodes[id]?.afterPurge ?? false;
  }

  void purgeDeleted(String id) {
    if (notebookIsReadOnly(notebookId!)) return;
    // **Still in the bin?** "Delete permanently" asks first, and the answer
    // can arrive after the item was restored (Ctrl+Z behind the dialog,
    // another device, a sync). `purgeNode` ends in an unconditional DELETE,
    // so without this a restored page was destroyed (#105). The check lives
    // here and not in `NotebookWriter.purgeNode`, because the importer purges
    // live, seeded nodes through that.
    if (!_repo.loadDeletedNodes(notebookId!).any((d) => d.id == id)) return;
    // Every node the purge took, not only the one named (S6): the container
    // cascades to the subtree, and a purge recorded for the section alone
    // left its pages in the log, live under a parent that no longer exists.
    final r = _recorderFor(notebookId!);
    for (final gone in _repo.purgeNode(notebookId!, id).reversed) {
      r?.nodePurged(gone);
    }
    _binItems = null;
    notifyListeners();
  }

  // ── Backlinks (TEXT-8) ─────────────────────────────────────────────────

  /// Page outline panel (TEXT-10).
  bool get showTocPanel => openPanel == SidePanelKind.outline;
  /// Headings on the current page, in reading order, for the outline panel.
  ///
  /// Cached on the same key as the links panel: without it, the panel rescans
  /// every block's Markdown on each notify — i.e. per keystroke — which is the
  /// exact cost the memoised navigator exists to avoid.
  ({
    String key,
    List<({String blockId, int level, String text})> items
  })? _tocCache;

  List<({String blockId, int level, String text})> pageOutline() {
    final key = '$pageId#$contentRevision';
    final cached = _tocCache;
    if (cached != null && cached.key == key) return cached.items;
    final items = <({String blockId, int level, String text})>[];
    final ordered = [...blocks.where((b) => b.type == BlockType.text)]
      ..sort((a, b) => a.y.compareTo(b.y));
    for (final b in ordered) {
      final text = b.content['text'];
      if (text is! String) continue;
      for (final line in text.split('\n')) {
        final m = RegExp(r'^(#{1,3})\s+(.+)$').firstMatch(line.trimLeft());
        if (m == null) continue;
        items.add((
          blockId: b.id,
          level: m.group(1)!.length,
          text: m.group(2)!.trim(),
        ));
      }
    }
    _tocCache = (key: key, items: items);
    return items;
  }

  bool get showLinksPanel => openPanel == SidePanelKind.links;
  // The links panel is rebuilt on every notify while it's open, and both of
  // these are expensive: one is a synchronous SQLite query on the UI thread, the
  // other scans every text block. Cache them against (page, docRevision,
  // nodesRevision) so a keystroke doesn't re-run either.
  ({String key, List<TreeNode> back, List<TreeNode> out})? _linkCache;
  static final _outgoingLinkRe = RegExp(r'\[\[([^\]|]+)(?:\|([^\]]+))?\]\]');

  void _ensureLinks() {
    final key = '$pageId#$contentRevision#$nodesRevision#${_dirty ? 1 : 0}';
    if (_linkCache?.key == key) return;
    final back = pageId == null
        ? <TreeNode>[]
        : _repo
            .backlinkPageIds(notebookId!, pageId!)
            .map(node)
            .whereType<TreeNode>()
            .toList();
    // Outgoing: `[[Title|id]]` resolves by id, a bare `[[Title]]` by title —
    // the panel used to ignore the bare form entirely.
    final out = <String, TreeNode>{};
    for (final b in blocks.where((b) => b.type == BlockType.text)) {
      for (final m
          in _outgoingLinkRe.allMatches(b.content['text'] as String? ?? '')) {
        final target =
            m.group(2) != null ? node(m.group(2)) : pageByTitle(m.group(1)!);
        if (target != null) out[target.id] = target;
      }
    }
    _linkCache = (key: key, back: back, out: out.values.toList());
  }

  List<TreeNode> backlinksForCurrent() {
    _ensureLinks();
    return _linkCache!.back;
  }

  /// Outgoing wiki-links found in the current page's text blocks.
  List<TreeNode> outgoingLinksForCurrent() {
    _ensureLinks();
    return _linkCache!.out;
  }

  List<TreeNode> get pages =>
      nodes.where((n) => n.kind == NodeKind.page).toList();

  TreeNode? pageByTitle(String title) {
    final t = title.trim().toLowerCase();
    return pages.where((p) => p.title.trim().toLowerCase() == t).firstOrNull;
  }

  /// Resolve a wiki-link target (EMBED-1): prefer the stable id, fall back to
  /// title match, and navigate.
  void openWikiLink(String label, String? id) {
    final target =
        (id != null && node(id) != null) ? id : pageByTitle(label)?.id;
    if (target != null) selectPage(target);
  }

  /// Insert a page-link (EMBED-1) as a new text block referencing the target
  /// by stable id: `[[Title|id]]`.
  void insertPageLink(String targetPageId) {
    final target = node(targetPageId);
    if (target == null) return;
    final pos = smartTextPosition(const Offset(pageLeftMargin, contentTop));
    final b = addBlock(Block(
      type: BlockType.text,
      x: pos.dx,
      y: pos.dy,
      w: 320,
      content: {'text': '[[${target.title}|${target.id}]]'},
    ));
    select(b.id);
  }

  /// Drag a page into another section (ORG-2): reparent, level 0, append.
  void movePageToSection(String pageId, String sectionId) {
    final n = node(pageId);
    final s = node(sectionId);
    if (n == null || n.kind != NodeKind.page || s?.kind != NodeKind.section) {
      return;
    }
    _leaveDivider(n, withRun: false);
    n
      ..parentId = sectionId
      ..level = 0
      ..position = _nextPosition();
    _putNode(notebookId!, n);
    reloadNodes();
    notifyListeners();
  }

  /// Drag a page onto another page → make it a subpage (ORG-6): same section,
  /// indented one level deeper, positioned right after the target.
  void makeSubpageOf(String pageId, String targetPageId) {
    if (pageId == targetPageId) return;
    final n = node(pageId);
    final target = node(targetPageId);
    if (n == null || target == null || target.kind != NodeKind.page) return;
    _leaveDivider(n, withRun: false);
    n
      ..parentId = target.parentId
      ..level = (target.level + 1).clamp(0, 2)
      // Sorts after the target (target.position is a prefix) and before its
      // next sibling; the full-millisecond suffix keeps repeated drops unique.
      ..position = '${target.position}m${nowMs().toString().padLeft(15, '0')}';
    _putNode(notebookId!, n);
    reloadNodes();
    notifyListeners();
  }

  void toggleGroupCollapsed(String id) {
    collapsedGroups.contains(id)
        ? collapsedGroups.remove(id)
        : collapsedGroups.add(id);
    navRevision++;
    _rememberCollapsed();
    notifyListeners();
  }

  /// **What is folded away stays folded away across a restart.**
  ///
  /// The owner: *"it should remeber what groups are closed and open (both page
  /// and section) when closing and opening the app."* Both sets were session
  /// state, so a navigator somebody had tidied into three visible sections
  /// came back fully unfolded every morning — and re-folding it is exactly the
  /// work they did the collapsing to avoid.
  ///
  /// Stored as ids rather than as anything positional: a page moved, renamed
  /// or re-parented keeps its id, so it keeps its state. An id that no longer
  /// names anything is simply never asked about, and is dropped the next time
  /// this writes.
  void _rememberCollapsed() {
    _repo.setSetting('collapsedPages', collapsedPages.toList());
    _repo.setSetting('collapsedGroups', collapsedGroups.toList());
  }

  /// The other half of [_rememberCollapsed], read at startup.
  ///
  /// Public because it is a real seam rather than a test hook: restoring the
  /// navigator's folds is one named step of bringing the workspace up, and
  /// [init] does far too much else (schedulers, sync polling, a widget
  /// binding) to be the only way to reach it.
  void loadCollapsedState() {
    for (final (key, into) in [
      ('collapsedPages', collapsedPages),
      ('collapsedGroups', collapsedGroups),
    ]) {
      final v = _repo.getSetting(key);
      if (v is List) into.addAll(v.whereType<String>());
    }
  }

  Future<void> deleteNode(String id, {bool record = true}) async {
    // Deleting is a write like any other. A notebook we can only half read is
    // the last place to be removing things from — see [notebookIsReadOnly].
    if (notebookIsReadOnly(notebookId!)) return;
    // **One clock reading, used twice.** The container and the log each used to
    // take their own, so a delete that straddled a millisecond boundary was
    // recorded at two different times — invisible until a rebuild compared
    // them, and then it refused at random on any notebook with a page in the
    // recycle bin. It also gave the thirty-day retention promise two different
    // start instants for the same deletion.
    final at = nowMs();
    // Asked BEFORE the delete, because afterwards the node is out of the tree
    // and nothing left can say which section it belonged to.
    final neighbour = _pageToLandOnAfterDeleting(id);
    if (node(id) case final going?) {
      final kept = _leaveDivider(going, withRun: false);
      if (kept != null) _dividerLeftWith[id] = kept.id;
    }
    _repo.softDeleteNode(notebookId!, id, at: at);
    _recorderFor(notebookId!)?.nodeDeleted(id, at: at);
    reloadNodes();
    if (pageId == id || !nodes.any((n) => n.id == pageId)) {
      await selectPage(neighbour ??
          nodes.where((n) => n.kind == NodeKind.page).firstOrNull?.id);
    }
    // AFTER the page switch, and it has to be: [selectPage] clears the undo
    // stack, so a step pushed before this line is the one thing Ctrl+Z would
    // never find — which is precisely the bug this exists to close.
    if (record) pushNodeUndo(id);
    notifyListeners();
  }

  /// [deleteNode] for ANY notebook — the external API's delete (spec 14).
  ///
  /// The open notebook goes through [deleteNode] itself, so the navigator,
  /// the page switch and Ctrl+Z all behave exactly as for a click. Any other
  /// notebook gets the same soft delete and the same op, minus the UI: it is
  /// in that notebook's recycle bin, recoverable for the usual thirty days.
  Future<void> deleteNodeIn(String nb, String id) async {
    if (nb == notebookId) return deleteNode(id);
    if (notebookIsReadOnly(nb)) return;
    final at = nowMs();
    _repo.softDeleteNode(nb, id, at: at);
    _recorderFor(nb)?.nodeDeleted(id, at: at);
  }

  /// Where to go once [id] is deleted: its neighbour in the SAME section.
  ///
  /// Deleting a page used to drop you on the first page of the notebook,
  /// wherever that was — reported as "rather than keeping me within the
  /// section and just bumping me up one, it instead bumps me out of the
  /// section group entirely ... i assume its just going to section 0 as a
  /// default". It was: the fallback took the first page in the whole tree,
  /// which is only ever the right answer by accident.
  ///
  /// Upwards first, because the page above is the one that slides into the
  /// place the deleted one had, and looking up is what deleting the bottom of
  /// a list means everywhere else. Downwards when there is nothing above.
  ///
  /// Null when the section is about to have no pages left at all, and for a
  /// section or a group, where landing somewhere else is the only option —
  /// the caller's old fallback still covers both.
  String? _pageToLandOnAfterDeleting(String id) {
    final going = nodes.where((n) => n.id == id).firstOrNull;
    if (going == null || going.kind != NodeKind.page) return null;
    final section = going.parentId;
    if (section == null) return null;
    // Pages carry their nesting as a LEVEL and are all parented to the
    // section, so a subpage of the deleted page is not deleted with it and is
    // a perfectly good place to land.
    final siblings = pagesOf(section);
    final at = siblings.indexWhere((p) => p.id == id);
    if (at < 0) return null;
    if (at > 0) return siblings[at - 1].id;
    if (at + 1 < siblings.length) return siblings[at + 1].id;
    return null;
  }

  String? sectionOf(String? page) =>
      nodes.where((n) => n.id == page).firstOrNull?.parentId;

  // Append-ordered position key. Time-based (siblings sort by creation), padded
  // to a fixed width so lexicographic == numeric order. NOT the CRDT
  // fractional-index of Data Model Spec §1 — that lands with the Loro engine;
  // until then reorder is swap-based ([moveNode]) and insert-after-target uses a
  // suffix ([makeSubpageOf]), neither of which needs true between-key insertion.
  // (The old `% 1e8` truncation wrapped every ~28h, letting new nodes sort
  // before old ones — fixed by keeping the full millisecond value.)
  String _nextPosition() => 'a${nowMs().toString().padLeft(15, '0')}';

  // ── Undo / redo (page-scoped snapshots) ────────────────────────────────

  /// The open page as an undo step. Shares the block strings of the step on
  /// top of the stack where they have not changed.
  PageStep _snapshot() {
    PageStep? previous;
    for (final e in _undo.reversed) {
      if (e is PageStep) {
        previous = e;
        break;
      }
    }
    return PageStep.of(
      pageProps.toJson(),
      [for (final b in blocks) (id: b.id, json: b.toJson())],
      previous: previous,
    );
  }

  /// **Every page step takes another device's change** as the editor takes
  /// it (D6, S5, #61): undo then takes back only what the person did. See
  /// `lib/sync/undo_rebase.dart`. [before] is the page as the editor held it
  /// just before the change ([_pageTexts]).
  void _rebaseSteps(_PageTexts? before) {
    if (before == null) return;
    final change = RemoteChange.between(
      pageBefore: before.page,
      before: before.blocks,
      pageAfter: jsonEncode(pageProps.toJson()),
      after: [for (final b in blocks) (id: b.id, json: jsonEncode(b.toJson()))],
    );
    if (change.isEmpty) return;
    for (final e in [..._undo, ..._redo]) {
      if (e is PageStep) e.rebase(change);
    }
  }

  /// The open page as text, for [_rebaseSteps], or null when no page step is
  /// on either stack (nothing to rebase, so nothing is encoded).
  _PageTexts? _pageTexts() {
    if (!_undo.any((e) => e is PageStep) && !_redo.any((e) => e is PageStep)) {
      return null;
    }
    return (
      page: jsonEncode(pageProps.toJson()),
      blocks: [for (final b in blocks) (id: b.id, json: jsonEncode(b.toJson()))],
    );
  }

  void _restore(PageStep step) {
    pageProps = PageProps.fromJson(step.pageJson);
    final restored = [for (final j in step.blockJson) Block.fromJson(j)];
    final wasEditing = editingBlockId;
    // A card being written in the box reopens with it, on the side that was
    // showing, if the undo left the card there. The owner deleted a picture
    // in a card, pressed Ctrl+Z and was thrown out of the card.
    final writing = cardBeingWritten;
    if (writing != null && writing.blockId == wasEditing) {
      final still = restored
          .where((b) => b.id == writing.blockId)
          .any((b) => InlineAtom.allIn(b.content).containsKey(writing.atomId));
      if (still) {
        pendingCardWrite = (
          blockId: writing.blockId,
          atomId: writing.atomId,
          back: activeEditor?.contentKey == 'back',
        );
      }
    }
    _carryCardSchedules(blocks, restored);
    blocks = restored;
    selectedIds.clear();
    selectedBlockId = null;
    // **Undo while you are writing keeps the caret in the box.** Ctrl+Z
    // inside a box is this stack's step now (see the keyboard map: the
    // field's own history cannot be trusted against a controller that
    // rewrites its own value), and a step that threw you out of the box you
    // were typing in would make it unusable for the thing Ctrl+Z is most
    // used for. The box reopens seeded from the restored block —
    // `TextBlockView.build` re-seeds `session.text` from the block on every
    // build for exactly this, and `docRevision` below replaces the element
    // so it does.
    editingBlockId = restored.any(
            (b) => b.id == wasEditing && b.type == BlockType.text)
        ? wasEditing
        : null;
    if (editingBlockId != null) {
      // The same three fields [select] sets together, because the rest of the
      // app reads them as a set: `BlockView.selected` is
      // `selectedIds.contains(id)`, so naming the block without putting it in
      // there leaves a box that is being typed into and is not selected —
      // no move bar, no handles, and the command bar speaking for nothing.
      selectedIds.addAll(groupMembers(editingBlockId!));
      selectedBlockId = editingBlockId;
    }
    docRevision++;
    markDirty(); // which notifies
  }

  /// **Flashcard schedules follow their lines through undo and redo.**
  ///
  /// A schedule is filed under `blockId:line`, and the edit being undone
  /// moved it with its line (`StudyState.remapCardStates`). Undo puts the
  /// text and its tags back, which live in the block, and left the schedules
  /// where the edit had put them — so Enter above two reviewed cards and then
  /// Ctrl+Z swapped their histories. The same matching in reverse, box by box,
  /// puts them back.
  void _carryCardSchedules(List<Block> from, List<Block> to) {
    final was = {
      for (final b in from)
        if (b.type == BlockType.text) b.id: b.content['text'] as String? ?? ''
    };
    for (final b in to) {
      if (b.type != BlockType.text) continue;
      final before = was[b.id];
      if (before == null) continue;
      final after = b.content['text'] as String? ?? '';
      study.remapCardStates(b.id, NoteTag.lineMoves(before, after));
    }
  }

  void pushUndo() {
    undoSerial++;
    autoFixRedo = null; // a fresh action ends what could be redone
    _undo.add(_snapshot());
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
  }

  /// An undo step for something that happened to the TREE rather than to the
  /// page — deleting a section or a page.
  ///
  /// Undo was page-scoped: [_snapshot] captures this page's props and blocks
  /// and nothing else, and [selectPage] clears the stack outright. So the one
  /// action in the whole app that takes a section away had no undo at all, and
  /// Ctrl+Z after it did nothing — reported as "the whole section at the
  /// moment appears to be gone", which is exactly how a recoverable delete
  /// feels when the key everybody reaches for first says nothing happened.
  ///
  /// Pushed as an entry the stack already knows how to carry (a JSON string),
  /// so the two kinds of step keep their order relative to each other.
  void pushNodeUndo(String nodeId) {
    _undo.add(jsonEncode({_kRestoreNode: nodeId}));
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
  }

  /// A section or group was moved to another notebook: Ctrl+Z puts the
  /// original back from its recycle bin and sends the copy to the other
  /// notebook's. Redo does it the other way. An edit made to the copy since
  /// stays in that recycle bin, so nothing is lost either way.
  void pushMoveUndo(
      {required String fromNb, required String toNb, required String nodeId}) {
    _undo.add(jsonEncode({
      _kSwapNode: {
        'restore': [fromNb, nodeId],
        'delete': [toNb, nodeId],
      }
    }));
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
  }

  static const _kSwapNode = 'swapNode';

  /// A whole notebook was moved to the recycle bin: Ctrl+Z brings it back (and
  /// opens it again if it was the one open), redo bins it again. Pushed after
  /// the switch to another notebook that deleting the open one causes, and
  /// kept across notebook switches ([_keepTreeStepsOnly]).
  static const _kTrashNotebook = 'trashNotebook';

  void pushNotebookUndo(String id, {required bool wasOpen}) {
    _undo.add(jsonEncode({
      _kTrashNotebook: {'id': id, 'open': wasOpen}
    }));
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
  }

  static Map<String, dynamic>? _notebookStepOf(Object entry) {
    if (entry is! String || !entry.startsWith('{"$_kTrashNotebook"')) return null;
    return ((jsonDecode(entry) as Map<String, dynamic>)[_kTrashNotebook] as Map)
        .cast<String, dynamic>();
  }

  /// What the "Moved notebook" notice's **Undo** presses: the same step as
  /// Ctrl+Z while it is still on top, a plain restore once the stack moved on.
  void undoNotebookDelete(String id) {
    if (_undo.isNotEmpty && _notebookStepOf(_undo.last)?['id'] == id) {
      undo();
      return;
    }
    unawaited(restoreNotebook(id));
  }

  static Map<String, dynamic>? _swapOf(Object entry) {
    if (entry is! String || !entry.startsWith('{"$_kSwapNode"')) return null;
    return ((jsonDecode(entry) as Map<String, dynamic>)[_kSwapNode] as Map)
        .cast<String, dynamic>();
  }

  /// Bring one node back and send its twin away, restoring FIRST so there is
  /// never a moment with neither.
  Future<void> _runSwap(Map<String, dynamic> m) async {
    final r = (m['restore'] as List).cast<String>();
    final d = (m['delete'] as List).cast<String>();
    await _restoreNodeIn(r[0], r[1]);
    await _binNodeIn(d[0], d[1]);
    forgetTrees();
    navRevision++;
    notifyListeners();
  }

  /// [id] back out of [nb]'s recycle bin, without an undo step of its own.
  Future<void> _restoreNodeIn(String nb, String id) async {
    if (nb == notebookId) {
      await restoreDeleted(id);
    } else if (!notebookIsReadOnly(nb)) {
      _recordRestored(nb, _repo.restoreNode(nb, id));
    }
  }

  /// [id] into [nb]'s recycle bin, without an undo step of its own.
  Future<void> _binNodeIn(String nb, String id) async {
    if (nb == notebookId) {
      await deleteNode(id, record: false);
    } else {
      await deleteNodeIn(nb, id);
    }
  }

  /// **A whole merge, as one step** (`export/notebook_merge.dart`).
  ///
  /// [moves] are `[from, to, nodeId]` for every section and group that moved,
  /// [groups] `[notebook, groupId]` for the groups the merge made, [binned]
  /// `[notebookId, wasOpen]` for the emptied notebooks it sent to the recycle
  /// bin, and [created] the notebook it made, if it made one. Ctrl+Z brings
  /// the old notebooks back with their sections; redo merges again. Kept
  /// across notebook switches, as a notebook put in the bin is.
  static const _kMerge = 'merge';

  void pushMergeUndo({
    required List<List<String>> moves,
    required List<List<String>> groups,
    required List<List<Object>> binned,
    String? created,
  }) {
    _undo.add(jsonEncode({
      _kMerge: {
        'moves': moves,
        'groups': groups,
        'binned': binned,
        'created': created,
      }
    }));
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
  }

  /// What the "Merged" notice's **Undo** presses: the merge, while it is
  /// still the last thing done. After something else, Ctrl+Z reaches it in
  /// its turn; the button does nothing rather than undo something else.
  void undoLastMerge() {
    if (_undo.isNotEmpty && _mergeOf(_undo.last) != null) undo();
  }

  static Map<String, dynamic>? _mergeOf(Object entry) {
    if (entry is! String || !entry.startsWith('{"$_kMerge"')) return null;
    return ((jsonDecode(entry) as Map<String, dynamic>)[_kMerge] as Map)
        .cast<String, dynamic>();
  }

  /// Take a merge back: the old notebooks out of the bin first, so their
  /// sections have somewhere to come back to, then each section back home,
  /// then the groups and the notebook the merge made, which are empty by then.
  Future<void> _undoMerge(Map<String, dynamic> m) async {
    final binned = (m['binned'] as List).cast<List>();
    for (final b in binned) {
      final id = b[0] as String;
      if (trashedNotebooks.any((n) => n.id == id)) await restoreNotebook(id);
    }
    for (final mv in (m['moves'] as List).cast<List>().reversed) {
      await _restoreNodeIn(mv[0] as String, mv[2] as String);
      await _binNodeIn(mv[1] as String, mv[2] as String);
    }
    for (final g in (m['groups'] as List).cast<List>()) {
      await _binNodeIn(g[0] as String, g[1] as String);
    }
    final created = m['created'] as String?;
    if (created != null) await deleteNotebook(created);
    final open = binned.where((b) => b[1] == true).firstOrNull;
    if (open != null) await selectNotebook(open[0] as String);
    forgetTrees();
    navRevision++;
    notifyListeners();
  }

  /// Take back a merge that has not been recorded as a step: its own check
  /// found something it would have hidden (`notebook_merge.dart`).
  Future<void> takeBackMerge({
    required List<List<String>> moves,
    required List<List<String>> groups,
    required List<List<Object>> binned,
    String? created,
  }) =>
      _undoMerge({
        'moves': moves,
        'groups': groups,
        'binned': binned,
        'created': created,
      });

  /// Merge again, after an undo: the same steps forwards.
  Future<void> _redoMerge(Map<String, dynamic> m) async {
    final created = m['created'] as String?;
    if (created != null && trashedNotebooks.any((n) => n.id == created)) {
      await restoreNotebook(created);
    }
    for (final g in (m['groups'] as List).cast<List>()) {
      await _restoreNodeIn(g[0] as String, g[1] as String);
    }
    for (final mv in (m['moves'] as List).cast<List>()) {
      await _restoreNodeIn(mv[1] as String, mv[2] as String);
      await _binNodeIn(mv[0] as String, mv[2] as String);
    }
    for (final b in (m['binned'] as List).cast<List>()) {
      await deleteNotebook(b[0] as String);
    }
    forgetTrees();
    navRevision++;
    notifyListeners();
  }

  static String _swapEntry(Map<String, dynamic> m) => jsonEncode({
        _kSwapNode: {'restore': m['delete'], 'delete': m['restore']}
      });

  /// Marks an undo entry as "put this node back" rather than "restore this
  /// page". A page snapshot has no such key, so the two never collide.
  static const _kRestoreNode = 'restoreNode';

  /// Counts every [pushUndo]. An editor that keeps its own "one undo step for
  /// this visit" (the card) reads it to see whether somebody else — the Home
  /// buttons, an insert — has already taken that step, so one action is not
  /// recorded twice.
  int undoSerial = 0;

  /// The mirror step: this node was just MADE, so undo takes it away (into the
  /// recycle bin, where it can be got back) and redo brings it back.
  static const _kCreatedNode = 'createdNode';

  void pushCreateUndo(String nodeId) {
    _undo.add(jsonEncode({_kCreatedNode: nodeId}));
    if (_undo.length > 100) _undo.removeAt(0);
    _redo.clear();
  }

  static String? _createdOf(Object entry) {
    if (entry is! String || !entry.startsWith('{"$_kCreatedNode"')) return null;
    return (jsonDecode(entry) as Map<String, dynamic>)[_kCreatedNode] as String?;
  }

  /// Is [entry] a step on the tree — a node made or deleted — rather than a
  /// snapshot of one page?
  static bool _isTreeStep(Object entry) =>
      entry is String &&
      (entry.startsWith('{"$_kCreatedNode"') ||
      entry.startsWith('{"$_kRestoreNode"') ||
      entry.startsWith('{"$_kSwapNode"') ||
      entry.startsWith('{"$_kTrashNotebook"') ||
      entry.startsWith('{"$_kMerge"') ||
      entry.startsWith('{"$_kPlaces"'));

  /// The notebook the undo and redo stacks belong to.
  String? _undoNotebook;

  /// What a page switch does to undo and redo.
  ///
  /// A page snapshot belongs to the page it was taken on, so it goes. A tree
  /// step does not: it names a node, and the node is the same wherever the
  /// person is standing. They were all cleared together, so a section made
  /// from one page could not be taken back from the next — found in the
  /// owner's 16 November trial, where making a section is exactly the moment
  /// a page switch follows. Kept in their order, so the steps still come back
  /// in the order they were done. A different NOTEBOOK clears everything:
  /// its nodes are not this one's.
  void _keepTreeStepsOnly() {
    if (notebookId != _undoNotebook) {
      // Its nodes are not this one's, but a notebook put in the bin still is
      // what it was, wherever the person is standing.
      bool notANotebookStep(Object e) =>
          _notebookStepOf(e) == null && _mergeOf(e) == null;
      _undo.removeWhere(notANotebookStep);
      _redo.removeWhere(notANotebookStep);
      _undoNotebook = notebookId;
      return;
    }
    _undo.removeWhere((e) => !_isTreeStep(e));
    _redo.removeWhere((e) => !_isTreeStep(e));
  }

  /// Run a tree step that changes the open page, then put the stacks back as
  /// they were around it: switching page clears them, and that must not cost
  /// the person the rest of their undo history or their redo.
  void _treeStep(Future<void> Function() step,
      {required List<Object> undo, required List<Object> redo}) {
    void putBack() {
      _undo
        ..clear()
        ..addAll(undo);
      _redo
        ..clear()
        ..addAll(redo);
      notifyListeners();
    }

    unawaited(step().then((_) => putBack(), onError: (Object e, StackTrace st) {
      // A step that failed must not leave the person without their undo
      // history; the failure is still reported.
      putBack();
      Zone.current.handleUncaughtError(e, st);
    }));
  }

  /// Takes back the automatic fix the person has just been given, when there
  /// is one still to take back (see `_LiveMarkdownSession._undoAutoFix`).
  ///
  /// Registered by the box that made the fix and used ONCE: the first Ctrl+Z
  /// after a fix undoes the fix and nothing else, which is what every word
  /// processor does and what the stack's burst-sized steps could not. If the
  /// person has typed or moved since, the callback reports false and Ctrl+Z is
  /// the ordinary undo.
  bool Function()? autoFixUndo;

  void undo() {
    final fixUndo = autoFixUndo;
    autoFixUndo = null;
    if (fixUndo != null && fixUndo()) {
      notifyListeners();
      return;
    }
    if (_undo.isEmpty) return;
    final entry = _undo.removeLast();
    final node = _nodeOf(entry);
    if (node != null) {
      _redo.add(entry);
      unawaited(restoreDeleted(node));
      return;
    }
    final made = _createdOf(entry);
    if (made != null) {
      _treeStep(() => deleteNode(made, record: false),
          undo: [..._undo], redo: [..._redo, entry]);
      return;
    }
    final swap = _swapOf(entry);
    if (swap != null) {
      _treeStep(() => _runSwap(swap),
          undo: [..._undo], redo: [..._redo, _swapEntry(swap)]);
      return;
    }
    final merge = _mergeOf(entry);
    if (merge != null) {
      _treeStep(() => _undoMerge(merge),
          undo: [..._undo], redo: [..._redo, entry]);
      return;
    }
    final places = _placesOf(entry);
    if (places != null) {
      _redo.add(entry);
      _applyPlaces(places, 'before');
      return;
    }
    final nbStep = _notebookStepOf(entry);
    if (nbStep != null) {
      final id = nbStep['id'] as String;
      // Gone from the bin (emptied, or already back): nothing to take back.
      if (!trashedNotebooks.any((n) => n.id == id)) {
        notifyListeners();
        return;
      }
      _treeStep(() async {
        await restoreNotebook(id);
        if (nbStep['open'] == true) await selectNotebook(id);
      }, undo: [..._undo], redo: [..._redo, entry]);
      return;
    }
    _redo.add(_snapshot());
    _restore(entry as PageStep);
  }

  void redo() {
    final fixRedo = autoFixRedo;
    autoFixRedo = null;
    if (fixRedo != null && fixRedo()) {
      notifyListeners();
      return;
    }
    if (_redo.isEmpty) return;
    final entry = _redo.removeLast();
    final node = _nodeOf(entry);
    if (node != null) {
      // Let [deleteNode] record the undo step itself: it is the only thing
      // that knows when the page switch it may do has finished clearing the
      // stack, and a step pushed before that is a step Ctrl+Z never sees.
      // It also clears the REDO stack on the way through, as a fresh action
      // should — but this is not a fresh action, so whatever was still
      // redoable stays redoable.
      final rest = [..._redo];
      unawaited(deleteNode(node).then((_) {
        _redo
          ..clear()
          ..addAll(rest);
        notifyListeners();
      }));
      return;
    }
    final swap = _swapOf(entry);
    if (swap != null) {
      _treeStep(() => _runSwap(swap),
          undo: [..._undo, _swapEntry(swap)], redo: [..._redo]);
      return;
    }
    final merge = _mergeOf(entry);
    if (merge != null) {
      _treeStep(() => _redoMerge(merge),
          undo: [..._undo, entry], redo: [..._redo]);
      return;
    }
    final places = _placesOf(entry);
    if (places != null) {
      _undo.add(entry);
      _applyPlaces(places, 'after');
      return;
    }
    final nbStep = _notebookStepOf(entry);
    if (nbStep != null) {
      final id = nbStep['id'] as String;
      // Only when it is there to bin and is not the last one left.
      if (!_repo.notebooks.any((n) => n.id == id) ||
          _repo.notebooks.length <= 1) {
        notifyListeners();
        return;
      }
      _treeStep(() async {
        await deleteNotebook(id);
      }, undo: [..._undo, entry], redo: [..._redo]);
      return;
    }
    final made = _createdOf(entry);
    if (made != null) {
      _treeStep(() async {
        await restoreDeleted(made);
        // Back where the person can see it: a section opens on its first page.
        final n = nodes.where((x) => x.id == made).firstOrNull;
        final target = n == null
            ? null
            : n.kind == NodeKind.page
                ? n.id
                : n.kind == NodeKind.section
                    ? pagesOf(n.id).firstOrNull?.id
                    : null;
        if (target != null) await selectPage(target);
      }, undo: [..._undo, entry], redo: [..._redo]);
      return;
    }
    _undo.add(_snapshot());
    _restore(entry as PageStep);
  }

  /// Take back one node's deletion — what the "Deleted section X" snackbar's
  /// **Undo** presses.
  ///
  /// Routed through the undo stack whenever that delete is still the top of
  /// it, so the button and Ctrl+Z are the SAME action rather than two that
  /// disagree afterwards about what is left to take back. It falls back to a
  /// plain restore when the stack has moved on, because the button is still
  /// on screen and must still work.
  void undoNodeDelete(String id) {
    if (_undo.isNotEmpty && _nodeOf(_undo.last) == id) {
      undo();
      return;
    }
    unawaited(restoreDeleted(id));
  }

  /// The node a tree-step entry names, or null when it is a page snapshot.
  static String? _nodeOf(Object entry) {
    // A page step is not a string at all.
    if (entry is! String || !entry.startsWith('{"$_kRestoreNode"')) return null;
    return (jsonDecode(entry) as Map<String, dynamic>)[_kRestoreNode] as String?;
  }

  // ── Selection & block ops ──────────────────────────────────────────────

  // Snap step comes from the page's own grid (Data Model Spec §3), so a page's
  // stored gridSize actually drives placement instead of being dead state.
  double get gridSize => pageProps.gridSize;
  double snap(double v) => effectiveSnap ? (v / gridSize).round() * gridSize : v;

  /// The equation editor that has the keyboard, so the toolbar's **Maths** tab
  /// can drive it (v0.18 §5.2, revised).
  ///
  /// The palette began docked inside the equation's own box. The owner's
  /// verdict — *"this isnt great. I want them in the bar up the top like it is
  /// in onenote"* — and they are right for a reason worth writing down: a
  /// palette inside the box competes with the equation for the space the
  /// person is actually looking at, and it moves every time the equation
  /// grows. A contextual toolbar tab stays put.
  ///
  /// Both placements register here: an equation block on the page, and the
  /// in-place editor an equation inside a sentence opens as.
  ActiveMathEditor? activeMath;

  /// Symbols reached for lately, newest first, at most twelve. Shown at the top
  /// of the symbol panel so the θ a person used a minute ago is one click
  /// away rather than eight categories away.
  ///
  /// Session-scoped on purpose for now: it is a convenience, and persisting it
  /// would put a new key in the workspace file for something nobody misses
  /// across a restart. Seeded with what a person reaches for first.
  final List<String> recentMathIds = [
    'pi', 'degree', 'pm', 'leq', 'theta',
  ];

  void noteMathUse(String id) {
    recentMathIds.remove(id);
    recentMathIds.insert(0, id);
    if (recentMathIds.length > 12) recentMathIds.removeLast();
  }

  /// Registered from the equation editor's `build`, so — like [setActiveEditor]
  /// — it must NOT notify. The rebuild that reveals the tab rides the
  /// `select(edit: true)` notify that opened the editor in the first place.
  void setActiveMath(ActiveMathEditor m) => activeMath = m;

  /// Called when an equation editor closes. [owner] identifies the caller so a
  /// teardown arriving *after* the next editor has already registered cannot
  /// unregister its successor — the classic dispose-order bug.
  void clearActiveMath(Object owner) {
    if (activeMath?.owner == owner) {
      activeMath = null;
      notifyListeners();
    }
  }

  /// Put a new equation on the page, open for editing (task #79).
  ///
  /// THE way an equation is created. It existed in three copies — Alt+= in the
  /// shell, Insert ▸ Equation in the command bar, and the right-click menu —
  /// each with its own idea of the box's size and its own literal content map.
  /// One of them already carried a `linearSource` the others didn't, which is
  /// the kind of drift that ends with two routes producing subtly different
  /// blocks.
  ///
  /// [at] is the block's top-left in page coordinates. [seed] is text the
  /// person had selected when they pressed Alt+= — the words come WITH them
  /// rather than being left behind.
  /// A card on the page, in a box of its own, opened ready to be written.
  ///
  /// The fallback for the Home row's card button when there is no line to
  /// turn into a card. It used to live on the Insert ribbon as its own
  /// entry, which meant two buttons with the same icon on two different tabs
  /// doing two different things; the ribbon's copy is gone and this is where
  /// its one unique behaviour went.
  ///
  /// **A text box holding one card**, the one kind of card there is (the
  /// owner: *"i want one that is inserted to be just inserting a box then
  /// inserting it into that, so people can type next to it"*). It lands where
  /// you click, opens, and the card opens on its question side. Never the old
  /// `?[front](back)` line, and never a card box (`BlockType.flashcard`, which
  /// pages may still have until they are opened and upgraded).
  Block insertFlashcard({Offset? at}) {
    final where = at ??
        canvas.screenToPage(
            Offset(canvas.viewport.width / 2, canvas.viewport.height / 2));
    final pos = smartTextPosition(where);
    final atom = InlineAtom(
      id: newId(),
      type: 'card',
      content: {'front': '', 'back': '', 'madeIn': kAppVersion},
    );
    final content = <String, dynamic>{
      'text': atom.reference(cardReferenceAlt),
      // As wide as a card has always been; a box measured from its writing
      // would shrink to nothing around a card.
      'autoWidth': false,
    };
    InlineAtom.putIn(content, atom);
    final b = addBlock(Block(
      type: BlockType.text,
      x: pos.dx,
      y: pos.dy,
      w: 400,
      content: content,
    ));
    writeCard(b.id, atom.id);
    return b;
  }

  /// True when the card is all a box holds (nothing written beside it).
  /// Finishing such a card finishes the box too.
  bool isSoleCard(String blockId) {
    final b = blockById(blockId);
    if (b == null || b.type != BlockType.text) return false;
    final text = b.content['text'];
    if (text is! String) return false;
    final refs = InlineAtom.referencesIn(text);
    if (refs.length != 1) return false;
    if (InlineAtom.allIn(b.content)[refs.single.id]?.type != 'card') {
      return false;
    }
    return text.replaceRange(refs.single.start, refs.single.end, '').trim().isEmpty;
  }

  /// **A card typed or pasted the old way becomes a card object when the box
  /// is finished with.** Called as editing leaves a box. Done then, not on every
  /// keystroke, because a line that is half-typed (`?[What is`) is not yet a
  /// card and must not be touched. Returns how many cards were made.
  int upgradeBlockCards(String blockId) {
    final nb = notebookId;
    if (nb == null || notebookIsReadOnly(nb) || _pulling) return 0;
    final i = blocks.indexWhere((b) => b.id == blockId);
    if (i < 0) return 0;
    // A card pasted as Markdown (`<details class="onote-card">`, the form
    // every export writes, from another app or an export) is a card again,
    // read by the same reader Markdown import uses.
    var made = 0;
    final b = blocks[i];
    final text = b.content['text'];
    if (b.type == BlockType.text &&
        text is String &&
        text.contains('onote-card')) {
      final r = atomizeDetailsCards(text, madeIn: kAppVersion);
      if (r.atoms.isNotEmpty) {
        // Tags record a line, and a card of several lines becomes one.
        NoteTag.rebase(b.content, text, r.text);
        for (final a in r.atoms) {
          InlineAtom.putIn(b.content, a);
        }
        b.content['text'] = r.text;
        b.updatedAt = nowMs();
        made += r.atoms.length;
      }
    }
    final r = upgradeLegacyCards(blocks[i], madeIn: kAppVersion);
    if (r == null) {
      if (made > 0) markDirty();
      return made;
    }
    blocks[i] = r.block;
    study.copyCardStates(r.moves);
    markDirty();
    return made + r.converted;
  }

  // ── Graphs (v0.23 §5) ────────────────────────────────────────

  /// **Draw this equation.**
  ///
  /// The owner: *"have it insert a graph, not touching the written equation
  /// but inserting a new graph element on the page which i can move around
  /// seperatley but is still tied to that equation."*
  ///
  /// So: a new block beside the equation, carrying its own copy of the latex
  /// AND a note of where the latex came from. [from] is the id of the maths
  /// BLOCK it follows; leave it null for an equation that has no id of its
  /// own — one inside a sentence — and the graph is simply a graph of what
  /// it was given.
  /// [fromLatex] marks an equation INSIDE A SENTENCE, which has no id of its
  /// own. The link is anchored to what the equation SAYS rather than to where
  /// it sits, because where it sits is a character offset that every
  /// keystroke in the paragraph moves. See [pushInlineEquationToGraphs].
  Block insertGraph(
      {required String latex, String? from, String? fromLatex, Offset? at}) {
    final near = from == null
        ? null
        : blocks.where((b) => b.id == from).firstOrNull;
    // Beside the equation, not on top of it: to its right if there is room on
    // the page, underneath it otherwise.
    final where = at ??
        (near == null
            ? canvas.screenToPage(Offset(
                canvas.viewport.width / 2, canvas.viewport.height / 2))
            : Offset(near.x + near.w + 24, near.y));
    final b = addBlock(Block(
      type: BlockType.graph,
      x: where.dx,
      y: where.dy,
      w: 360,
      h: 260,
      content: {
        'latex': latex.trim(),
        if (from != null) 'from': from,
        if (fromLatex != null) 'fromLatex': fromLatex.trim(),
        'fitY': true,
      },
    ));
    select(b.id);
    return b;
  }

  /// Every graph on this page that follows the maths BLOCK [equationId].
  Iterable<Block> graphsFollowing(String equationId) => blocks.where((b) =>
      b.type == BlockType.graph &&
      b.content['from'] == equationId &&
      b.content['fromLatex'] == null);

  /// Every graph that follows one particular equation inside a sentence.
  Iterable<Block> graphsFollowingInline(String blockId, String latex) {
    final want = latex.trim();
    return blocks.where((b) =>
        b.type == BlockType.graph &&
        b.content['from'] == blockId &&
        b.content['fromLatex'] == want);
  }

  /// **Keep the graphs in step with an equation inside a sentence.**
  ///
  /// Anchored to the equation's own text, not to its position: a paragraph's
  /// offsets shift on every keystroke, and an index into "the nth equation"
  /// drifts the moment one is added or removed. [was] is what the graph is
  /// currently following, [now] is what it should follow from here.
  bool pushInlineEquationToGraphs(String blockId, String was, String now) {
    if (was.trim() == now.trim()) return false;
    // **Two graphs following the same words in the same sentence cannot both
    // be this equation's.**
    //
    // A link into a sentence is anchored to the equation's TEXT, because a
    // paragraph's offsets shift on every keystroke; the price is that two
    // equations reading the same thing are the same thing as far as the link
    // can tell. Moving both would rewrite a graph the person never touched,
    // so neither moves. The other half of this — an equation that has
    // TRANSIENTLY grown into another one's text — is caught in the engine,
    // which is the only place that can see the sentence as it stands this
    // keystroke.
    final following = graphsFollowingInline(blockId, was).toList();
    if (following.length > 1) return false;
    var changed = false;
    for (final g in following) {
      g.content['latex'] = now.trim();
      g.content['fromLatex'] = now.trim();
      g.updatedAt = nowMs();
      _refitGraph(g);
      changed = true;
    }
    if (changed) notifyListeners();
    return changed;
  }

  /// **Auto-fit whenever the equation actually changes**, not just when the
  /// graph is first drawn. Reported: "the scale in the graph doesnt auto
  /// update to better fit the graph when it changes" — `fitY` goes false
  /// (see [GraphBlockView._setView]) the moment a person pans or zooms by
  /// hand, which is correct for *looking around a stable curve*, but it also
  /// meant the window they chose for `y=3x+10` stayed put, unrefitted, once
  /// they rewrote it as `y=x^2` or `y=\sin x` — often showing nothing
  /// recognisable at all. The equation changing is exactly the moment a
  /// fixed window stops being a choice and starts being stale, so this is
  /// the same reset `GraphBlockView._reset` makes on a double-tap, run
  /// automatically the instant a followed equation is edited. A person who
  /// re-pans afterwards keeps that window until the NEXT edit, same as ever.
  void _refitGraph(Block g) {
    g.content.remove('view');
    g.content['fitY'] = true;
  }

  /// The link colour for one equation inside a sentence, or null.
  ///
  /// Same rule as [graphLinkHighlight]: there must be a link, and one end of
  /// it must be the thing being looked at. Here that means the graph is
  /// selected, or this is the equation currently open for editing.
  Color? inlineGraphTint(String blockId, String latex, {bool editing = false}) {
    final linked = graphsFollowingInline(blockId, latex);
    if (linked.isEmpty) return null;
    if (editing) return kGraphLinkColour;
    return linked.any((g) => selectedIds.contains(g.id))
        ? kGraphLinkColour
        : null;
  }

  /// **Keep the graphs in step with the equation they follow.**
  ///
  /// Called from the maths block's own commit, so a graph redraws as the
  /// equation is typed — which is what the owner asked for: *"if i then
  /// update it to y = 2x+6 that change is reflected in the graph."*
  ///
  /// Redraws only when something actually moved: a keystroke that changes no
  /// graph must not rebuild the page.
  bool pushEquationToGraphs(String equationId, String latex) {
    var changed = false;
    for (final g in graphsFollowing(equationId)) {
      if (g.content['latex'] == latex) continue;
      g.content['latex'] = latex;
      g.updatedAt = nowMs();
      _refitGraph(g);
      changed = true;
    }
    if (changed) notifyListeners();
    return changed;
  }

  /// **The colour that says these two are the same thing**, or null when
  /// there is nothing to say.
  ///
  /// The owner: *"when i click on the graph, it has a border of some colour
  /// … and the linked equation gets its background highlighted to that
  /// colour … This should work both ways … however should ONLY EVER be
  /// visible when one is clicked AND there is a linked graph."*
  ///
  /// Both halves are in the condition: there must be a link, and one END of
  /// it must be selected. DERIVED, never stored — a tint written into
  /// `content['bg']` is the person's own chosen fill, and would be
  /// permanent, would dirty the page and would sync.
  Color? graphLinkHighlight(Block b) {
    final selected = selectedIds;
    if (selected.isEmpty) return null;
    if (b.type == BlockType.graph) {
      final from = b.content['from'];
      if (from is! String) return null;
      final eq = blocks.where((x) => x.id == from).firstOrNull;
      if (eq == null) return null; // the equation is gone: no link to show
      return (selected.contains(b.id) || selected.contains(eq.id))
          ? kGraphLinkColour
          : null;
    }
    if (b.type == BlockType.math) {
      final linked = graphsFollowing(b.id).toList();
      if (linked.isEmpty) return null;
      if (selected.contains(b.id)) return kGraphLinkColour;
      return linked.any((g) => selected.contains(g.id))
          ? kGraphLinkColour
          : null;
    }
    return null;
  }

  // ── Substitutions ────────────────────────────────────────────

  /// **Plug a number into this equation.**
  ///
  /// The graph's sibling for a single point rather than a curve: a small
  /// block beside the equation, carrying its own copy of the latex and a
  /// note of where it came from — the same shape [insertGraph] uses, so
  /// "draw the graph" and "evaluate at a value" behave identically to a
  /// person, and a substitute block keeps itself in step with its equation
  /// the same way a graph does.
  Block insertSubstitute(
      {required String latex, String? from, String? fromLatex, Offset? at}) {
    final near = from == null
        ? null
        : blocks.where((b) => b.id == from).firstOrNull;
    final where = at ??
        (near == null
            ? canvas.screenToPage(Offset(
                canvas.viewport.width / 2, canvas.viewport.height / 2))
            : Offset(near.x + near.w + 24, near.y));
    final b = addBlock(Block(
      type: BlockType.substitute,
      x: where.dx,
      y: where.dy,
      w: 260,
      content: {
        'latex': latex.trim(),
        if (from != null) 'from': from,
        if (fromLatex != null) 'fromLatex': fromLatex.trim(),
        'value': '',
      },
    ));
    select(b.id);
    return b;
  }

  /// Every substitute block on this page that follows the maths BLOCK
  /// [equationId]. See [graphsFollowing] — same rule, other block type.
  Iterable<Block> substitutesFollowing(String equationId) => blocks.where((b) =>
      b.type == BlockType.substitute &&
      b.content['from'] == equationId &&
      b.content['fromLatex'] == null);

  /// Every substitute block that follows one particular equation inside a
  /// sentence. See [graphsFollowingInline] — same rule, other block type.
  Iterable<Block> substitutesFollowingInline(String blockId, String latex) {
    final want = latex.trim();
    return blocks.where((b) =>
        b.type == BlockType.substitute &&
        b.content['from'] == blockId &&
        b.content['fromLatex'] == want);
  }

  /// **Keep the substitute blocks in step with an equation inside a
  /// sentence.** See [pushInlineEquationToGraphs] — same rule, other block
  /// type: no window to refit, just the latex the value gets plugged into.
  bool pushInlineEquationToSubstitutes(String blockId, String was, String now) {
    if (was.trim() == now.trim()) return false;
    final following = substitutesFollowingInline(blockId, was).toList();
    if (following.length > 1) return false;
    var changed = false;
    for (final s in following) {
      s.content['latex'] = now.trim();
      s.content['fromLatex'] = now.trim();
      s.updatedAt = nowMs();
      changed = true;
    }
    if (changed) notifyListeners();
    return changed;
  }

  /// **Keep the substitute blocks in step with the equation they follow.**
  /// See [pushEquationToGraphs] — same rule, other block type.
  bool pushEquationToSubstitutes(String equationId, String latex) {
    var changed = false;
    for (final s in substitutesFollowing(equationId)) {
      if (s.content['latex'] == latex) continue;
      s.content['latex'] = latex;
      s.updatedAt = nowMs();
      changed = true;
    }
    if (changed) notifyListeners();
    return changed;
  }

  /// **A new table: a paragraph carrying one.**
  ///
  /// Every route that makes a table comes through here — the Insert ribbon, a
  /// dropped CSV, a pasted spreadsheet — so a table made today is already in
  /// the shape a table made yesterday is being converted INTO. Two creation
  /// paths would mean the notebook drifting apart faster than the conversion
  /// puts it together, which is precisely the "staggered mess of mix and match
  /// table types" this is all meant to avoid.
  Block insertTable({
    required Offset at,
    List<List<String>>? cells,
    double? width,
  }) {
    final data = TableData(
      cells: cells ??
          [
            [strings.tableHeader, strings.tableHeader],
            ['', ''],
          ],
      colWidths: const [],
    );
    final atom = InlineAtom(
      id: newId(),
      type: 'table',
      content: {...data.toContent(), 'madeIn': kAppVersion},
    );
    final content = <String, dynamic>{
      'text': atom.reference(TableData.referenceAlt)
    };
    InlineAtom.putIn(content, atom);
    final b = addBlock(Block(
      type: BlockType.text,
      x: at.dx,
      y: at.dy,
      w: width ?? 360,
      content: content,
    ));
    // The caret goes in the first cell, not in the paragraph beside it: you
    // asked for a table because you are about to fill one in.
    pendingAtomCell =
        (blockId: b.id, atomId: atom.id, row: 0, col: 0);
    select(b.id, edit: true);
    return b;
  }

  Block insertEquation({required Offset at, String seed = ''}) {
    final b = addBlock(Block(
      type: BlockType.math,
      x: at.dx,
      y: at.dy,
      w: 360,
      content: {
        'latex': seed.isEmpty ? '' : linearToLatex(seed),
        'linearSource': seed,
      },
    ));
    select(b.id, edit: true);
    return b;
  }

  void _snapShape(Block b) {
    final c = blockRect(b).center;
    b
      ..x += snap(c.dx) - c.dx
      ..y += snap(c.dy) - c.dy;
  }

  /// [exact] leaves the box where it was put, grid or no grid: the next shape
  /// of a flowchart lines up with the one before it.
  Block addBlock(Block b, {bool recordUndo = true, bool exact = false}) {
    if (recordUndo) pushUndo();
    if (b.type == BlockType.shape) {
      if (!exact) _snapShape(b);
    } else if (!exact) {
      b
        ..x = snap(b.x)
        ..y = snap(b.y);
    }
    b
      ..placement = snapToGrid ? 'snapped' : 'free'
      ..z = blocks.isEmpty
          ? 0
          : b.type == BlockType.shape && FlowShape.ofBlock(b) == FlowShape.frame
              // Behind what it goes round.
              ? blocks.map((e) => e.z).reduce(math.min) - 1
              : blocks.map((e) => e.z).reduce(math.max) + 1;
    clampBlockToPage(b);
    blocks.add(b);
    markDirty(); // which notifies
    return b;
  }

  /// A shape's words came out taller than the shape, which has grown round
  /// them. Not an edit of its own: it is saved with whatever caused it.
  void fitShape(Block b, double height) {
    b.h = height;
    notifyListeners(); // its arrows meet its line, wherever that is now
  }

  void updateBlock(Block b) {
    b.updatedAt = nowMs();
    markDirty(); // which notifies
  }

  /// Lock or unlock every slide that came out of the same PDF, wherever in
  /// the notebook it landed. Returns how many changed.
  ///
  /// An import gives each slide a page of its own, so "unlock this one" is
  /// forty right-clicks on a forty-page deck: *"if they want to make changes
  /// to every page that would quickly become annoying if they have to right
  /// click and unlock each page individually."* (Issue #20.)
  ///
  /// Every slide of one import already carries the same `content['pdf']`
  /// hash, so that is the link — no new field, and it works on decks imported
  /// before this existed.
  ///
  /// **Undo covers the page being looked at and no other**, because a
  /// snapshot is per page. The way back is the same menu item, whose label
  /// has flipped to say so.
  int setPdfLocked(String pdfRef, {required bool locked}) {
    final nb = notebookId;
    if (nb == null || pdfRef.isEmpty) return 0;
    var changed = 0;
    // The page in front of the person is held in memory and may have edits
    // that are not on disk yet, so it is changed there and left to the
    // ordinary save.
    for (final b in blocks) {
      if (_relock(b, pdfRef, locked)) changed++;
    }
    for (final id in _repo.pageIdsContaining(nb, pdfRef)) {
      if (id == pageId) continue; // done above, from memory
      final data = _repo.readPage(nb, id);
      var touched = false;
      for (final b in data.blocks) {
        if (_relock(b, pdfRef, locked)) {
          touched = true;
          changed++;
        }
      }
      if (touched) importPage(nb, id, data.blocks, data.props);
    }
    if (changed > 0) {
      markDirty();
      notifyListeners();
    }
    return changed;
  }

  static bool _relock(Block b, String pdfRef, bool locked) {
    if (b.content['pdf'] != pdfRef || b.locked == locked) return false;
    if (locked) {
      b.content['locked'] = true;
    } else {
      b.content.remove('locked');
    }
    b.updatedAt = nowMs();
    return true;
  }

  /// [ids], and every arrow joined to one of them: an arrow to a shape that
  /// is gone points at nothing.
  Set<String> _withArrows(Set<String> ids) => {
        ...ids,
        for (final c in blocks)
          if (ids.any((id) => flowTouches(c, id))) c.id,
      };

  void removeBlock(String id, {bool recordUndo = true}) {
    if (recordUndo) pushUndo();
    final gone = _withArrows({id});
    blocks.removeWhere((b) => gone.contains(b.id));
    selectedIds.removeAll(gone);
    if (gone.contains(selectedBlockId)) {
      selectedBlockId = selectedIds.firstOrNull;
    }
    if (gone.contains(editingBlockId)) editingBlockId = null;
    _tidyGroups();
    markDirty(); // which notifies
  }

  void removeSelected() {
    if (selectedIds.isEmpty) return;
    pushUndo();
    final gone = _withArrows(selectedIds);
    blocks.removeWhere((b) => gone.contains(b.id));
    selectedIds.clear();
    selectedBlockId = null;
    editingBlockId = null;
    _tidyGroups();
    markDirty(); // which notifies
  }

  /// Duplicate with FRESH ids (Data Model Spec §2 rule 3).
  void duplicateBlock(String id) {
    final src = blocks.where((b) => b.id == id).firstOrNull;
    if (src == null) return;
    pushUndo();
    // Through the format, the way paste does. Naming the fields here dropped
    // every one the list forgot: `rawType` and `unknownFields` (a newer
    // build's block came back as `unknown`), `rotation`, `z`, `access` and
    // `frameId`.
    final fresh = Block.fromJson({
      ...jsonDecode(jsonEncode(standaloneCopy(src).toJson()))
          as Map<String, dynamic>,
      'id': newId(),
      'createdAt': nowMs(),
      // No `groupId`, and deliberately: the copy is a new thing, not another
      // member of what it was copied from. Joining the original's group would
      // make the next drag of that group carry the duplicate off with it.
      'groupId': null,
      'x': src.x + 24,
      'y': src.y + 24,
    });
    if (fresh.type == BlockType.ink) {
      for (final sj in (fresh.content['strokes'] as List)) {
        (sj as Map)['id'] = newId();
      }
    }
    // A copied arrow stands on its own: joined to the same shapes it would lie
    // exactly on top of the first.
    relinkFlow([fresh], {src.id: fresh.id});
    shiftFlowEnds(fresh, 24, 24);
    addBlock(fresh, recordUndo: false); // snaps + clamps fresh.x/y to final pos
    if (fresh.type == BlockType.ink) {
      // Translate strokes to the block's FINAL (snapped/clamped) position so the
      // duplicate's ink renders under its new rect, not on top of the original.
      final dx = fresh.x - src.x, dy = fresh.y - src.y;
      for (final sj in (fresh.content['strokes'] as List)) {
        final m = (sj as Map);
        m['x'] = [for (final v in (m['x'] as List)) (v as num) + dx];
        m['y'] = [for (final v in (m['y'] as List)) (v as num) + dy];
      }
      fresh.updatedAt = nowMs(); // refresh the canvas stroke cache key
    }
    select(fresh.id);
  }

  // ── Groups (CANVAS-7) ───────────────────────────────────────────────────
  //
  // A group is a membership relation and nothing else: no bounds, no label,
  // no place in the paint order (see [Block.groupId]). Everything that acts
  // on a selection — the drag, Delete, copy, cut — already works off
  // [selectedIds], so the whole feature is one rule applied in one place:
  // **a selection is closed over groups.** Nothing downstream needs to know
  // groups exist.

  /// Every block sharing [id]'s group, [id] included — just `{id}` when it is
  /// in no group, which is the common case and costs a single lookup.
  Set<String> groupMembers(String id) {
    final g = blocks.where((b) => b.id == id).firstOrNull?.groupId;
    if (g == null) return {id};
    return {
      for (final b in blocks)
        if (b.groupId == g) b.id
    };
  }

  /// [ids] grown to whole groups. Partial selection of a group is the one
  /// state that must not exist: it would let a drag carry half of something
  /// that was joined precisely so it would move as one.
  Set<String> _groupClosure(Iterable<String> ids) {
    final want = ids.toSet();
    final groups = {
      for (final b in blocks)
        if (b.groupId != null && want.contains(b.id)) b.groupId!
    };
    if (groups.isEmpty) return want; // nothing grouped — the usual answer
    for (final b in blocks) {
      if (groups.contains(b.groupId)) want.add(b.id);
    }
    return want;
  }

  /// The selected blocks a group could be made from. A locked block is left
  /// out: it is the page behind the notes rather than a thing on it, and a
  /// member that refuses to move is a group that cannot be dragged.
  List<Block> _groupableSelection() => [
        for (final b in blocks)
          if (selectedIds.contains(b.id) && !b.locked) b
      ];

  /// Is there a group to be made out of what is selected?
  ///
  /// False once the selection is exactly one whole group, because the answer
  /// then is Ungroup — and because selection is group-closed, "every member
  /// shares one id" is the same statement as "this is that group entire".
  bool get canGroup {
    final members = _groupableSelection();
    if (members.length < 2) return false;
    final g = members.first.groupId;
    return g == null || members.any((b) => b.groupId != g);
  }

  bool get canUngroup =>
      blocks.any((b) => selectedIds.contains(b.id) && b.groupId != null);

  /// Join the selection into one group.
  ///
  /// A selection spanning two existing groups **merges** them rather than
  /// nesting one inside the other: one id per block is what keeps "select the
  /// group" a lookup instead of a tree walk, and a merge is what somebody who
  /// drew a box round both of them was asking for.
  void groupSelected({bool undo = true}) {
    if (!canGroup) return;
    if (undo) pushUndo();
    final g = newId();
    for (final b in _groupableSelection()) {
      b.groupId = g;
      b.updatedAt = nowMs();
    }
    markDirty(); // which notifies
  }

  void ungroupSelected() {
    if (!canUngroup) return;
    pushUndo();
    for (final b in blocks) {
      if (!selectedIds.contains(b.id) || b.groupId == null) continue;
      b.groupId = null;
      b.updatedAt = nowMs();
    }
    markDirty(); // which notifies
  }

  /// Drop a `groupId` only one block still carries.
  ///
  /// A group is a relation between blocks, so a lone survivor is not in one.
  /// Left alone it would be a block that answers "select the group" with
  /// itself and offers Ungroup for a thing nothing is grouped with. Called
  /// wherever blocks leave the page.
  void _tidyGroups() {
    final count = <String, int>{};
    for (final b in blocks) {
      final g = b.groupId;
      if (g != null) count[g] = (count[g] ?? 0) + 1;
    }
    for (final b in blocks) {
      if (b.groupId != null && count[b.groupId] == 1) {
        b.groupId = null;
        b.updatedAt = nowMs();
      }
    }
  }

  void select(String? id, {bool edit = false, bool additive = false}) {
    // The caret token is for the selection being made RIGHT NOW. Expiring it
    // here rather than trusting one widget type to consume it means a click
    // that never opens a text editor can't leave it lying around for the next
    // one — which showed up as a caret landing at a point on another block.
    if (!edit) pendingCaretGlobal = null;
    flowThroughId = null;
    flowJoin.value = null;
    if (id == null) {
      selectedIds.clear();
      selectedBlockId = null;
      editingBlockId = null;
    } else if (additive) {
      // Shift-click toggles the whole group. Taking a group out of a
      // selection one member at a time would leave exactly the partial
      // selection [_groupClosure] exists to prevent.
      final g = groupMembers(id);
      if (selectedIds.containsAll(g)) {
        selectedIds.removeAll(g);
      } else {
        selectedIds.addAll(g);
      }
      selectedBlockId = selectedIds.contains(id) ? id : selectedIds.firstOrNull;
      editingBlockId = null;
    } else {
      selectedIds
        ..clear()
        ..addAll(groupMembers(id));
      // The block that was clicked stays the primary one, not whichever
      // member happens to come first: the object row and the inspector speak
      // for the thing under the pointer.
      selectedBlockId = id;
      editingBlockId = edit ? id : null;
      // Remembered here rather than where the caret lands, because this is
      // the one call every route into a block goes through.
      if (edit) lastEditedBlockId = id;
    }
    // Editing moved on: a block another device changed meanwhile takes it now.
    _releaseHeldRemote();
    if (keptDeletedBoxId != null && editingBlockId != keptDeletedBoxId) {
      keptDeletedBoxId = null;
    }
    notifyListeners();
  }

  void selectMany(Iterable<String> ids) {
    flowThroughId = null;
    flowJoin.value = null;
    selectedIds
      ..clear()
      // A marquee that catches half a group takes all of it: the box was
      // drawn round things, and a group is one of them.
      ..addAll(_groupClosure(ids));
    selectedBlockId = selectedIds.firstOrNull;
    editingBlockId = null;
    notifyListeners();
  }

  /// Move every selected block by a page-space delta (ink blocks translate
  /// their stroke coordinates — Ink Spec §3, coordinates are page-absolute).
  ///
  /// A locked block stays where it is and does not stop the rest: a slide
  /// that joined the selection used to be carried off the page with the notes
  /// written on it.
  void moveSelectedBy(double dx, double dy) {
    // During a drag, only remembered: see [dragOffset]. A keyboard nudge, with
    // no drag in progress, writes straight away as it always has.
    if (draggingBlock) {
      dragOffset.value += Offset(dx, dy);
      return;
    }
    final carried = _carriedNow();
    for (final b in blocks.where((b) => carried.contains(b.id))) {
      if (!b.locked) moveBy(b, dx, dy);
    }
    markDirty(); // which notifies
  }

  /// Snap + clamp all selected at drag end. Ongoing left-margin alignment:
  /// if a block lands near the invisible writing margin, tuck it to the
  /// margin so everything stays neat (matches the smart initial placement).
  void settleSelected() {
    _commitDrag();
    for (final b in blocks.where((b) => selectedIds.contains(b.id))) {
      if (b.locked) continue; // never moved, so nothing to settle
      if (b.type == BlockType.connector) continue;
      if (b.type == BlockType.shape) {
        // By its middle, so shapes of different widths line up in a column,
        // and never tucked to the margin, which would pull one out of it.
        _snapShape(b);
        b.placement = effectiveSnap ? 'snapped' : 'free';
      } else if (b.type != BlockType.ink) {
        if ((b.x - pageLeftMargin).abs() < 26) {
          b.x = pageLeftMargin;
        } else if (effectiveSnap) {
          b.x = snap(b.x);
        }
        if (effectiveSnap) b.y = snap(b.y);
        // The block records the mode it was actually DROPPED in, so one box
        // pulled out of the grid stays out and everything else stays in.
        b.placement = effectiveSnap ? 'snapped' : 'free';
      }
      clampBlockToPage(b);
    }
    markDirty(); // which notifies
  }

  /// **Whether the tool in hand was picked up by the app or by the person.**
  ///
  /// The owner: *"we shouldnt have defined drawing and other modes that the
  /// user has to manually switch between, always take all inputs other than
  /// pen as they already are, but automatically switch to inking when a pen
  /// comes close to the screen … but then switch back for other inputs."*
  ///
  /// So the switch has to work both ways, and the flag is what makes that
  /// safe. A tool the app reached for on seeing a pen is the app's to put
  /// back down when the pen goes away; a tool somebody CHOSE from the
  /// toolbar is theirs, and is not taken off them because they reached for
  /// the mouse — which is the only thing that keeps drawing with a mouse
  /// possible for anyone without a pen.
  bool toolWasAutomatic = false;

  /// **Choosing a tool drops the selection; being handed one does not.**
  ///
  /// Picking up the pen from the toolbar means you are done with whatever was
  /// selected, so it clears — that much has always been right. But the pen
  /// hands the tool round by itself, in three places (a pen coming into
  /// range, and a side button borrowing a tool and giving it back), and those
  /// are the same gesture from the user's side rather than a new decision.
  ///
  /// It was the GIVING BACK that showed it: lasso with the side button, let
  /// go, and the pen came back through here and threw away the selection the
  /// lasso had just made. The owner: *"it doesnt seem to hold the selection
  /// after releasing the button. I suspect this is because it puts it right
  /// into draw mode again, this isnt what it should do."*
  ///
  /// So an automatic hand-off leaves the selection alone, and what to do with
  /// it is decided where the next press lands — inside it moves it, outside
  /// clears it and draws. See `PageCanvas._selectionTakes`.
  /// **Picking up a drawing tool puts the keyboard down.**
  ///
  /// A tool the user CHOSE clears the selection outright, which ends editing
  /// with it. An AUTOMATIC switch — the pen announcing itself by hovering,
  /// `PageCanvas._stylusProximity` — deliberately does not, because a
  /// selection somebody made must survive a pen coming and going.
  ///
  /// But it took the open editor with it, and that is a different thing. The
  /// owner: *"if i taped on the screen previously so there is the cursor but
  /// no text in the box, if i start drawing the cursor stays flashing and the
  /// outline of the box goes dashed."* Both from this: `editingBlockId`
  /// survived, so the field kept focus and the caret went on blinking in a
  /// box nobody could type into; and the box stayed selected, so
  /// `PageCanvas` drew its dashed box round it — which it does round
  /// everything selected while a drawing tool is in hand, because a block's
  /// own chrome is suppressed then and the dashes are the only thing left
  /// saying what a drag would pick up.
  ///
  /// [inkToolInHand] already states the rule this broke, in its own doc: *"a
  /// block goes inert and loses its bar while one of these is held, so that
  /// the pen can write over it."* A box with a live caret is not inert. So
  /// the editor closes, and an empty box — the one in the report — then
  /// clears itself away on the exit transition exactly as it does for every
  /// other way of leaving one.
  ///
  /// **And the selection that came with it closes too, which is not the same
  /// as dropping a selection.** `select(id, edit: true)` puts the box being
  /// typed into in `selectedIds` as a consequence of opening the editor, not
  /// because anybody picked it up. That distinction decides what the pen's
  /// first stroke does: `PageCanvas._selectionTakes` implements the owner's
  /// rule that *"whenever something on the page is selected (such that it is
  /// moveable, NOT when in editing mode) then pen should act as regular touch
  /// input, moving the selected items when dragged"* — so leaving the box
  /// "selected" after closing its editor would make the first stroke drawn
  /// inside the paragraph you had just been writing in pick the paragraph up
  /// and drag it. Which is right for a box somebody clicked once, and wrong
  /// for one they had a caret in. A real selection — made with no editor open
  /// — is untouched, which is what the `automatic` branch exists for.
  void setTool(Tool t, {bool automatic = false}) {
    tool = t;
    toolWasAutomatic = automatic && t != Tool.select;
    if (t != Tool.select && !automatic) {
      select(null);
    } else if (inkToolInHand && editingBlockId != null) {
      // [inkToolInHand] reads [tool], which is already `t` — so it is false
      // for Select, and the pen LEAVING (also automatic) is not a second way
      // to close a box: by then the keyboard is what is back in hand.
      select(null);
    }
    notifyListeners();
  }

  void toggleSnap() {
    snapToGrid = !snapToGrid;
    notifyListeners();
  }

  void setBackground(String bg) {
    pushUndo();
    pageProps.background = bg;
    markDirty(); // which notifies
  }

  void refresh() => notifyListeners();

  // ── Find (TEXT-7, current page) ────────────────────────────────────────

  void toggleFind() {
    findOpen = !findOpen;
    if (!findOpen) {
      findQuery = '';
      findMatches = [];
    }
    notifyListeners();
  }

  void setFindQuery(String q) {
    findQuery = q;
    findMatches = q.isEmpty
        ? []
        : [
            for (final b in blocks)
              if (containsIgnoringCase(_blockText(b), q)) b.id
          ];
    findIndex = 0;
    if (findMatches.isNotEmpty) _jumpToMatch();
    notifyListeners();
  }

  void findNext(int dir) {
    if (findMatches.isEmpty) return;
    findIndex = (findIndex + dir) % findMatches.length;
    if (findIndex < 0) findIndex += findMatches.length;
    _jumpToMatch();
    notifyListeners();
  }

  void _jumpToMatch() => jumpToBlock(findMatches[findIndex]);

  /// Replace text in the matched blocks (TEXT-7).
  ///
  /// Replaces in the *text-bearing* content field per block type, so replacing
  /// in a code block edits its source and not its language tag. Case-sensitive
  /// matching is deliberately not offered yet — find is case-insensitive, and a
  /// replace that matched differently from the find that found it would be a
  /// trap.
  ///
  /// Returns the number of occurrences replaced.
  int replaceAll(String find, String replacement, {bool onlyCurrent = false}) {
    if (find.isEmpty) return 0;
    final targets = onlyCurrent
        ? (findMatches.isEmpty
            ? const <String>[]
            : [findMatches[findIndex.clamp(0, findMatches.length - 1)]])
        : findMatches;
    if (targets.isEmpty) return 0;
    pushUndo();
    var count = 0;

    /// One pass over one piece of text. Returns the text and how many times
    /// the needle was in it.
    ///
    /// Positions come from [caseInsensitiveMatches], in the text itself. They
    /// used to come from `src.toLowerCase()`, which is longer than `src` when
    /// it holds a Turkish `İ`, so every replace after one landed a character
    /// off: a letter cut, half the word left behind.
    (String, int) swap(String src) {
      final hits = caseInsensitiveMatches(src, find);
      if (hits.isEmpty) return (src, 0);
      final out = StringBuffer();
      var i = 0;
      for (final (start, end) in hits) {
        out
          ..write(src.substring(i, start))
          ..write(replacement);
        i = end;
      }
      out.write(src.substring(i));
      return (out.toString(), hits.length);
    }

    for (final id in targets) {
      final b = blocks.where((x) => x.id == id).firstOrNull;
      if (b == null) continue;
      if (b.type == BlockType.text) {
        count += _replaceInParagraph(b, swap);
        continue;
      }
      final key = switch (b.type) {
        BlockType.code => 'source',
        BlockType.shape || BlockType.connector => 'text',
        _ => null,
      };
      if (key == null) continue;
      final (out, n) = swap(b.content[key] as String? ?? '');
      count += n;
      if (n > 0) b.content[key] = out;
    }
    if (count > 0) {
      markDirty();
      docRevision++;
      // Re-run the search: the replaced text may no longer match, and leaving
      // stale matches would let a second Replace All hit blocks that no longer
      // contain the needle.
      setFindQuery(findQuery);
    }
    return count;
  }

  /// **Replace inside a paragraph without touching its machinery.**
  ///
  /// An atom reference is left exactly as it is, and the reason is not
  /// tidiness: replacing "o" with "0" across a page would otherwise rewrite
  /// `onote://atom/<id>` in every paragraph that carries a table, breaking
  /// every reference and stranding every payload behind it. Find and Replace
  /// is a page-wide, one-click, undo-once operation — precisely the shape of
  /// thing that must not be able to do that.
  ///
  /// The table's CELLS are replaced in, which they never were before: a table
  /// was a block of its own and this method skipped those entirely.
  int _replaceInParagraph(Block b, (String, int) Function(String) swap) {
    var count = 0;
    final src = b.content['text'] as String? ?? '';
    final out = StringBuffer();
    var last = 0;
    for (final r in InlineAtom.referencesIn(src)) {
      final (text, n) = swap(src.substring(last, r.start));
      out.write(text);
      count += n;
      out.write(src.substring(r.start, r.end)); // verbatim, always
      last = r.end;
    }
    final (tail, n) = swap(src.substring(last));
    out.write(tail);
    count += n;
    if (count > 0) b.content['text'] = out.toString();

    for (final atom in InlineAtom.allIn(b.content).values) {
      if (atom.type != 'table') continue;
      final table = TableData.from(atom.content);
      var touched = 0;
      final cells = [
        for (final row in table.cells)
          [
            for (final cell in row)
              () {
                final (text, n) = swap(cell);
                touched += n;
                return text;
              }()
          ]
      ];
      if (touched == 0) continue;
      count += touched;
      InlineAtom.putIn(
          b.content,
          InlineAtom(
              id: atom.id,
              type: atom.type,
              content: {
                ...atom.content,
                ...TableData(cells: cells, colWidths: table.colWidths)
                    .toContent(),
              }));
    }
    return count;
  }

  // ── Other people on the page (spec 15 §10, style guide §7m) ─────────────

  /// Ticks when someone else moves, arrives or leaves on a server notebook.
  /// The page's presence layer listens to it, so a pointer moving repaints
  /// that layer and nothing else.
  final ValueNotifier<int> presenceTick = ValueNotifier(0);

  /// For the screenshots: people on the page without a server.
  @visibleForTesting
  List<Presence>? debugOthersOnPage;

  /// Everyone else on the open page of the open notebook.
  List<Presence> othersOnPage() {
    final debug = debugOthersOnPage;
    if (debug != null) return debug;
    final nb = notebookId, page = pageId;
    if (nb == null || page == null) return const [];
    final b = _serverBridges[nb];
    if (b == null) return const [];
    final here = [
      for (final p in b.others.values)
        if (p.page == page) p
    ];
    if (here.isEmpty) return here;
    // The server names the person, so two devices of one person (or two of
    // anyone's) would wear the same tag. Where that happens the device's own
    // name, the one it was given in this notebook, tells them apart.
    final own = b.personNameOf(b.serverDevice);
    final labels = deviceLabels(nb);
    String? person(Presence p) => b.personNameOf(p.device) ?? p.name;
    return [
      for (final p in here)
        () {
          final who = person(p);
          final label = labels[p.device];
          if (who == null || label == null) return p;
          final shared = who == own ||
              here.any((o) => o.device != p.device && person(o) == who);
          if (!shared) return p;
          return p.named('$who ($label)');
        }()
    ];
  }

  /// Where this device is, sent to the open notebook's server, if it has one.
  void _reportHere({String? box, double? bx, double? by, double? h,
      required Offset at, Offset? pointer}) {
    final nb = notebookId, page = pageId;
    if (nb == null || page == null || !isServerNotebook(nb)) return;
    final b = _serverBridges[nb];
    if (b == null) return;
    final size = canvas.pageSize;
    final w = size == null || size.width <= 0 ? 1.0 : size.width;
    final hh = size == null || size.height <= 0 ? 1.0 : size.height;
    b.here(HereNow(
      page: page,
      box: box,
      x: at.dx / w,
      y: at.dy / hh,
      bx: bx,
      by: by,
      h: h,
      px: box == null ? at.dx : pointer?.dx,
      py: box == null ? at.dy : pointer?.dy,
    ));
  }

  /// The caret, at [global] on screen, in the box being edited.
  void _reportCaret(Rect global) {
    _caretHere = null;
    final id = editingBlockId;
    final origin = canvas.viewportOrigin?.call();
    if (id == null || origin == null) return;
    final b = blocks.where((b) => b.id == id).firstOrNull;
    if (b == null) return;
    final top = canvas.screenToPage(global.topLeft - origin);
    _caretHere = (
      box: id,
      bx: top.dx - b.x,
      by: top.dy - b.y,
      h: global.height / canvas.scale,
      at: top,
    );
    _reportHere(
        box: id, bx: _caretHere!.bx, by: _caretHere!.by, h: _caretHere!.h,
        at: top);
  }

  /// The last caret reported, so a pointer that moves while it shows can be
  /// sent along with it.
  ({String box, double bx, double by, double h, Offset at})? _caretHere;

  /// The pointer moved over the page, at [pagePos] in page units. While a
  /// box is being written in, the caret says where this person is instead.
  void notePointer(Offset pagePos) {
    final c = _caretHere;
    if (editingBlockId != null) {
      // The caret stays, and the pointer shows beside it until typing starts
      // again (the next caret report sends the caret alone).
      if (c != null && c.box == editingBlockId) {
        _reportHere(
            box: c.box, bx: c.bx, by: c.by, h: c.h, at: c.at,
            pointer: pagePos);
      }
      return;
    }
    _reportHere(at: pagePos);
  }

  /// Keep the caret in sight while somebody writes.
  ///
  /// Called on every keystroke and every caret move, so it does as little as
  /// possible: the decision of whether anything is needed at all belongs to
  /// [CanvasController.revealGlobalRect], and is one rectangle comparison.
  ///
  /// **Deferred to the end of the frame**, and coalesced to one check per
  /// frame however many notifications arrive. The caret's rectangle is asked
  /// of a render object, and at the moment a keystroke lands the field is
  /// still holding the layout from BEFORE it — a check run there would chase
  /// the previous line for ever, always one keystroke behind.
  bool _caretRevealScheduled = false;
  void ensureCaretVisible() {
    if (_caretRevealScheduled) return;
    _caretRevealScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _caretRevealScheduled = false;
      final r = activeSession?.caretRectGlobal();
      // Where other people see this caret: read against the view it was
      // drawn in, before the reveal below may move that view.
      if (r != null) _reportCaret(r);
      if (r != null) canvas.revealGlobalRect(r);
    });
  }

  /// Select a block and centre the view on it. Shared by find and the page
  /// outline so both behave identically.
  void jumpToBlock(String id, {bool smooth = false}) {
    final b = blocks.where((b) => b.id == id).firstOrNull;
    if (b == null) return;
    selectedIds
      ..clear()
      ..add(id);
    selectedBlockId = id;
    editingBlockId = null;
    final at = blockRect(b).center;
    smooth ? canvas.glideTo(at) : canvas.centerOn(at);
    notifyListeners();
  }

  /// What a block SAYS, for find to match against.
  ///
  /// For a paragraph that carries a table: the prose without the atom
  /// reference in it, and the table's cells with it. A table's words were
  /// never findable while a table was a block of its own (this returned the
  /// empty string for one), and the reference was never words at all.
  String _blockText(Block b) => switch (b.type) {
        BlockType.text => () {
            final text = withoutAtomRefs(b.content['text'] as String? ?? '');
            final tables = tablesIn(b.content);
            if (tables.isEmpty) return text;
            return [
              text,
              for (final t in tables)
                for (final row in t.cells) row.join(' ')
            ].join('\n');
          }(),
        BlockType.code => b.content['source'] as String? ?? '',
        BlockType.shape || BlockType.connector => '${b.content['text'] ?? ''}',
        BlockType.math =>
          '${b.content['latex'] ?? ''} ${b.content['linearSource'] ?? ''}',
        _ => '',
      };

  // ── Persistence ────────────────────────────────────────────────────────

  /// **And this notifies**, so a caller must not. Thirteen of them did, which
  /// is one spare rebuild of everything on the page per edit — and per POINTER
  /// SAMPLE on the one path that calls this in a loop, [moveSelectedBy].
  void markDirty() {
    followTables();
    _dirty = true;
    _saveRevision++;
    // Cheap counter, not a rebuild: it lets the open page's flashcards be
    // rederived once per edit, so tagging a line produces a card immediately
    // instead of only after you navigate away.
    study.noteContentChanged();
    _review?.noteChanged();
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 700), flushSave);
    // "Would need to all be automated by default as most people wont remeber
    // to save and push changes." Every edit pushes the git timer out, so a
    // cycle runs once writing stops rather than in the middle of a sentence.
    scheduleGitSync();
    scheduleFolderPush();
    notifyListeners();
  }

  /// The last save failure, or null when everything the app owes the disk has
  /// landed. Surfaced in the status bar — a silent failed save used to read as
  /// "Saved".
  ///
  /// **Several sources, one surface, in order of how much they cost the
  /// user.** [_pageSaveError] is the container write, and means the notes on
  /// screen are not on disk. [_blobWriteError] means a paste or drop's bytes
  /// never landed anywhere — the thing just added is not in the notebook.
  /// [_logError] is the operation log — the notes ARE on disk but the history
  /// other devices and backups read from is behind. The registry lock means
  /// the notebook *list* cannot be written, so a rename or a new notebook
  /// will not survive a restart.
  ///
  /// They are separate fields rather than one because they are cleared by
  /// different events: a successful page save must not wipe a log failure it
  /// knows nothing about, which is what a single field did.
  SaveProblem? get saveError {
    final locked = _repo.registryReadOnly;
    // The read-only notice comes FIRST. It is the only one of the four that
    // says "nothing you type will be kept"; reporting a failed write underneath
    // it would describe a symptom of it as if it were a separate problem.
    final nb = notebookId;
    return (nb == null ? null : _logAhead[nb]) ??
        (nb != null && _folderSendFailed[nb] == true ? _folderNotSent : null) ??
        _pageSaveError ??
        _workspaceSaveError ??
        // A paste or drop whose bytes never landed anywhere. As costly as a
        // failed page save — the thing the user just added is simply not in
        // the notebook — and nothing else on screen would ever mention it.
        _blobWriteError ??
        _logError ??
        // Below the two write failures and above the registry lock: the notes
        // themselves are safe on this computer, so this is not a lost save —
        // but it is the one that costs a picture on the OTHER device, silently,
        // and nothing else on screen would ever mention it.
        (nb == null ? null : _blobHole[nb]) ??
        (locked == null
            ? null
            : SaveProblem.of(SaveProblemKind.listLocked,
                details: locked.details));
  }

  SaveProblem? _pageSaveError;
  SaveProblem? _workspaceSaveError;
  SaveProblem? _logError;

  /// Notebooks whose history has moved past what this build can read, with the
  /// sentence to say about each. Populated the moment a recorder is installed;
  /// see [_noteLogAhead].
  final Map<String, SaveProblem> _logAhead = {};

  /// Whether Openote is only *showing* [nb] rather than changing it.
  ///
  /// True when the notebook's log contains operations written under an
  /// envelope this build cannot decode — a newer format version, or an
  /// encrypted payload. Everything the user can already see stays on screen;
  /// what stops is writing, because every op this device would append is a
  /// diff against a replay that is missing whatever those operations did.
  bool notebookIsReadOnly(String nb) =>
      _logAhead.containsKey(nb) || (_serverBridgeFor(nb)?.readOnly ?? false);

  /// Why [nb] can only be read, for the line above its page: null when it
  /// can be changed. The server's own problem comes first, because it says
  /// what to do; a person who may only view it comes next.
  ReadOnlyWhy? readOnlyWhy(String nb) {
    if (!notebookIsReadOnly(nb)) return null;
    final bridge = _serverBridgeFor(nb);
    if (bridge != null && !_logAhead.containsKey(nb)) {
      switch (bridge.problem) {
        case ServerProblemKind.noAccess:
          return ReadOnlyWhy.noAccess;
        case ServerProblemKind.takenOver:
          return ReadOnlyWhy.takenOver;
        case ServerProblemKind.movedHere:
          return ReadOnlyWhy.movedHere;
        case ServerProblemKind.otherId:
          return ReadOnlyWhy.otherId;
        default:
          break;
      }
      final level = bridge.state.level;
      if (level != 'write' && level != 'manage') return ReadOnlyWhy.viewOnly;
    }
    return ReadOnlyWhy.other;
  }

  /// Put [nb] into the read-only state a log from a newer build produces,
  /// without needing one. For the tests that check what this build refuses to
  /// write while it is only showing a notebook.
  @visibleForTesting
  void debugMarkReadOnly(String nb) => _logAhead[nb] = const SaveProblem(
        short: 'Read-only (test)',
        message: 'Marked read-only by a test.',
      );

  /// Look at a freshly opened recorder and decide whether its notebook is
  /// readable but not writable.
  ///
  /// The message deliberately never says "envelope", "op", "v2" or
  /// "encryption" — the audience is a year 10 person, and the version numbers
  /// live in [SaveProblem.details] behind the Advanced fold, exactly as
  /// `open_notice_dialog.dart` and `save_problem_dialog.dart` do it.
  void _noteLogAhead(String nb, SyncRecorder r) {
    final ahead = r.unsupportedOps;
    if (ahead.isEmpty) {
      if (_logAhead.remove(nb) != null && !_disposed) notifyListeners();
      return;
    }
    final versions = {for (final op in ahead) op.version}.toList()..sort();
    final encs = {
      for (final op in ahead)
        if (op.encryption != 'none') op.encryption
    }.toList()
      ..sort();
    _logAhead[nb] = SaveProblem.of(
      SaveProblemKind.madeByNewer,
      details: 'the log holds ${ahead.length} operation(s) this build cannot '
          'apply\n'
          'envelope version(s): ${versions.join(', ')} — this build writes '
          '$opWriteVersion and understands up to $opFormatVersion\n'
          'payload encryption: ${encs.isEmpty ? 'none' : encs.join(', ')}',
    );
    if (!_disposed) notifyListeners();
  }

  /// Join a save already in flight, including edits made while it awaited I/O.
  Future<void> flushSave() {
    _saveDebounce?.cancel();
    return _saveInFlight ??= _drainSaves();
  }

  Future<void> _drainSaves() async {
    try {
      do {
        await _flushSaveOnce();
      } while (_dirty &&
          !_saveHeldBack &&
          _pageSaveError == null &&
          pageId != null &&
          notebookId != null &&
          !notebookIsReadOnly(notebookId!));
    } finally {
      _saveDebounce?.cancel();
      _saveInFlight = null;
    }
  }

  /// A save that must wait: the page is still arriving (`blocks` is `[]` under
  /// a `pageId` already set, and saving would write an empty page over the real
  /// one), or the open page belongs to a notebook other than [notebookId] and
  /// must never be written into it. The page stays dirty in memory.
  bool get _saveHeldBack =>
      pageLoading ||
      (_openPageNotebookId != null && _openPageNotebookId != notebookId);

  Future<void> _flushSaveOnce() async {
    _saveDebounce?.cancel();
    if (!_dirty || pageId == null || notebookId == null) return;
    // A page still on its way in is `blocks == []` under a `pageId` already
    // set: saving now would write an empty page over the real one.
    if (_saveHeldBack) return;
    // **No waiting for a pull** (sync-core-rework.md D3). What a save records
    // depends only on what the editor was given ([editorBase]), and the pull
    // records the open page's edits itself before it rewrites that page.
    // Keep `_dirty` TRUE until the write actually lands: clearing it first meant
    // a throwing save (disk full, DB locked) left the page marked clean and the
    // status bar claiming "Saved" while the change was never persisted.
    final id = pageId!, nb = notebookId!;
    // What the editor received, captured before anything awaits: a page load
    // or a pull landing meanwhile replaces [editorBase], and this save's
    // edits were made against the copy that was there when it began.
    final base = editorBase;
    // Read-only: the container is a cache of the log, and writing this page
    // into it while the log holds ops we cannot read would make the cache
    // disagree with the only authority there is. `_dirty` stays true so the
    // message keeps its "not kept" promise honest rather than the status bar
    // quietly reading "Saved". See [notebookIsReadOnly].
    if (notebookIsReadOnly(nb)) return;
    try {
      // Warm the recorder BEFORE anything that would open it synchronously.
      //
      // Both the ink persist below (through `importBlob`) and the recording at
      // the end reach for `_recorderFor`, which replays the whole operation log
      // on the calling thread when none is installed — 1,936 ms on a real
      // 64.6 MB log. Getting it here, off-thread, means neither of them ever
      // triggers that. Null when the log is disabled or unavailable, which is
      // exactly what those call sites already handle.
      final rec = await warmRecorder(nb);
      // **Ink becomes bytes here, once, for both destinations.**
      //
      // The container and the op log must agree, and they only agree if they
      // are handed the SAME blocks: the recorder diffs what it is given
      // against its replayed state, so persisting the ref form to the
      // container while recording the inline form would make every save look
      // like a whole-page change and put the 3 MB straight back into the log.
      //
      // Through `importBlob`, not `_repo.putBlob` — the latter writes only the
      // container's `blobs` table and emits no `blob.put`, which would leave
      // the log holding refs it cannot resolve. That is invisible locally and
      // total on another device.
      final revision = _saveRevision;
      final (blocks: toSave, :props) = _storedForm(nb, id);
      // A page the editor was handed without [_receivePage] (a test, a path
      // that sets [blocks] itself) has no base: the container copy this save
      // replaces is the nearest thing to what it was shown.
      final before = (base != null && base.pageId == id)
          ? base
          : _storedSnapshot(nb, id);
      // The engine owns persistence: version snapshot (throttled, SYNC-8) + the
      // mirror write, plus content-hash change-detection on the Rust engine (a
      // save whose hash is unchanged is skipped). See RustEngine/MirrorEngine.
      await engine.savePage(nb, id, toSave, props);
      _dirty = _saveRevision != revision;
      _pageSaveError = null;
      // Record AFTER the container write succeeds, so the log never claims a
      // change the notebook doesn't have. The reverse order would be worse than
      // useless: rebuild-from-log would then differ from the container on every
      // failed save, and the divergence would look like a recording bug rather
      // than the disk error it is.
      //
      // The recorder diffs against its replayed state, so an autosave that
      // changed one block appends one op, not the whole page.
      // **Awaited, not `_recorderFor`.** That opens the recorder
      // SYNCHRONOUSLY when none is installed yet, which means reading and
      // JSON-decoding the whole operation log on the calling thread — measured
      // at **1,936 ms** on a real 64.6 MB log, paid by the first save after
      // launch. Since a page is marked dirty simply by being opened (the
      // title-band repair), that first save is usually the first page switch,
      // and it froze the window for two seconds for no reason the user could
      // see.
      //
      // `warmRecorder` does the same replay in a background isolate and hands
      // the result over, so the wait is off the UI thread. It is safe to await
      // here specifically because the container write above has already
      // succeeded — the log is a shadow of it, and recording a moment later
      // changes nothing about what is durable.
      //
      // Guarded separately from the container write above, because the two
      // failures cost the user completely different things. The page is
      // already durable by the time this runs, so an append that throws must
      // NOT report "changes kept in memory" (they are not in memory, they are
      // saved) and must not leave the page dirty for a retry that would rewrite
      // a container that is already correct.
      final after = PageSnapshot.of(id, toSave, props);
      try {
        // **What the user did, not what the replay lacks** (D1): the diff is
        // between what the editor received and what it saves now.
        rec?.recordEdit(before: before, after: after);
        // The recording landed, so whatever stopped the last one has cleared.
        // Without this the message is sticky: a cloud client holding the file
        // for one second would keep saying "not recorded" all session.
        if (rec != null) _logError = null;
        // The next save diffs from here. Only after the recording landed: a
        // failed one leaves the base where it was, so the next save records
        // this edit too instead of losing it from the log.
        if (identical(editorBase, base) && pageId == id) {
          editorBase = after;
          // A held block's parked copy was diffed against the old base. The
          // recording just merged it into the log and marked the page behind,
          // so the next pull brings it again, against this base.
          _parkedRemote.clear();
        }
      } catch (e) {
        // stays-english: a note for the log and Details, not a message
        _noteLogProblem('recording the save of $id failed', e);
      }
      // Fold the line that save just appended into the change list (v0.17
      // plan, Step 8a). It reads from a stored byte offset, so this is the
      // ops that were written and nothing else — never a re-scan — and it is
      // best-effort inside: a derived index must never fail a save.
      await refreshHistory(nb);
      // Throttled inside; a mirror is a safety net, not a live replica.
      unawaited(runMirrors(nb));
    } catch (e) {
      // Stay dirty so the next edit (or exit flush) retries, and tell the user.
      _pageSaveError = _pageSaveFailed(e);
      notifyListeners();
      return;
    }
    // Keep session state fresh so closing the app never loses your place.
    _rememberView();
    _persistSession();
    notifyListeners();
  }

  /// Persist everything before the process goes away (window close, logout).
  /// Awaited by the app's [AppLifecycleListener]; without it, up to one debounce
  /// interval of edits was silently lost on every close.
  ///
  /// **Throws if what is on screen could not be written** (unless [force]),
  /// and the caller then keeps the window open so the person hears about it;
  /// see [requestExit], which is what the window's close button uses, and which
  /// also gives a way out when the disk will not recover.
  Future<void> shutdown({bool force = false}) async {
    do {
      await _shutdownOnce(force: force);
      // Workspace I/O and the final sync yield too. An edit made during them
      // must receive the same save check before the caller can close us.
    } while (_saveInFlight != null || (!force && _hasUnsavedWork));
  }

  /// Is there an edit on screen that a save WOULD keep, if it worked?
  ///
  /// Not simply `_dirty`. A page in a notebook Openote is only showing (its log
  /// is from a newer build, see [notebookIsReadOnly]) is dirty for good, by
  /// design, and so is an edit made with no page open to receive it. Treating
  /// those as "unsaved work" made closing the window impossible for ever: the
  /// close was refused, and nothing the person could do would ever satisfy it.
  bool get _hasUnsavedWork {
    final nb = notebookId;
    return _dirty && pageId != null && nb != null && !notebookIsReadOnly(nb);
  }

  /// When a close was last refused for a failed save, for [requestExit].
  DateTime? _exitRefusedAt;

  ExitHold? _exitHold;

  /// Register (or, with null, clear) work that closing the window would cut
  /// short. See [ExitHold]. Clearing only takes effect for the hold that is
  /// current, so a late clear cannot remove a newer one.
  void holdExit(ExitHold? hold, {ExitHold? release}) {
    if (hold == null && release != null && !identical(_exitHold, release)) {
      return;
    }
    _exitHold = hold;
  }

  /// Closing now would cut a copy short, so [requestExit] would ask.
  bool get exitWouldAsk => _exitHold != null;

  /// Write what is on screen now. False when an edit could not be saved.
  Future<bool> saveNow() async {
    try {
      await flushSave();
    } catch (_) {
      // Reported in the status bar, like any save that fails.
    }
    return !_hasUnsavedWork;
  }

  /// The clock [requestExit] uses; a test sets it.
  @visibleForTesting
  DateTime Function() clockForTest = DateTime.now;

  /// The window's close request: true when Openote may exit.
  ///
  /// A close first tries to save. If that fails (the disk is full, the file is
  /// locked) it is **refused once**, with the reason in the status bar and the
  /// way out in it ("close the window again"), because closing silently would
  /// throw away the person's last edit. A second, deliberate close then leaves
  /// without it: the only other way out of a disk that will not recover is to
  /// kill the process, which loses the same edit with less warning.
  ///
  /// "Deliberate" means at least 1.5 s after the refusal (a double-click on the
  /// close button must not count as both) and within a minute of it (a refusal
  /// from long ago is not consent to leave now). If the disk comes back in
  /// between, the retry simply saves and leaves, and nothing is lost.
  Future<bool> requestExit() async {
    // **A copy that closing would cut short is asked about first.** The person
    // may keep copying (the window stays open) or stop it and leave; the copy
    // removes its half-written file when it stops.
    final hold = _exitHold;
    if (hold != null) {
      if (!await hold.ask()) return false;
      await hold.stop();
    }
    try {
      await shutdown();
      _exitRefusedAt = null;
      return true;
    } catch (_) {
      final now = clockForTest();
      final before = _exitRefusedAt;
      final deliberate = before != null &&
          now.difference(before) >= const Duration(milliseconds: 1500) &&
          now.difference(before) <= const Duration(minutes: 1);
      if (deliberate) {
        _exitRefusedAt = null;
        try {
          await shutdown(force: true);
        } catch (_) {
          // Leaving is the point; whatever else failed has been reported.
        }
        return true;
      }
      _exitRefusedAt = now;
      notifyListeners();
      return false;
    }
  }

  Future<void> _shutdownOnce({required bool force}) async {
    _saveDebounce?.cancel();
    _gitDebounce?.cancel();
    _housekeepingTimer?.cancel();
    _cardUpgradeTimer?.cancel();
    _backupTidyTimer?.cancel();
    await flushSave();
    // Keep the live document available for retry. The exit listener cancels
    // the close request, leaving the existing save-error surface visible.
    if (!force && _hasUnsavedWork) {
      throw StateError('Cannot exit with unsaved changes');
    }
    // The VACUUMs unattended housekeeping owed. A container the ink migration
    // shrank keeps its high-water mark until one runs, and a full VACUUM is
    // seconds of synchronous IO — unacceptable on a timer while someone is
    // writing, invisible on the way out because there is no interface left to
    // freeze. One shot per flag; a flag for a since-deleted notebook clears
    // harmlessly (reclaimFreeSpace returns 0 for an unknown id).
    final compacted = <String>{};
    for (final key in _repo.settingKeys()) {
      if (!key.startsWith('vacuumPending:')) continue;
      final nb = key.substring('vacuumPending:'.length);
      try {
        _repo.reclaimFreeSpace(nb);
        compacted.add(nb);
      } catch (_) {}
      _repo.setSetting(key, null);
    }
    // And any notebook opened this run whose file is now largely empty space
    // (deleted pages, a moved section, old drawings): the same compaction, on
    // the same way out, only when it's worth the seconds.
    try {
      for (final nb in _repo.notebooksWorthCompacting()) {
        if (compacted.contains(nb)) continue;
        try {
          _repo.reclaimFreeSpace(nb);
        } catch (_) {}
      }
    } catch (_) {}
    _rememberView();
    _persistSession();
    try {
      await _repo.flushWorkspace(); // settle the debounced registry write
      _workspaceSaveError = null;
    } catch (e) {
      _workspaceSaveError =
          SaveProblem.of(SaveProblemKind.listNotSaved, details: '$e');
      notifyListeners();
      if (!force) rethrow;
    }
    // One last cycle on the way out, so closing the lid is not a lost push.
    // Guarded like the save above: exit must never be blocked by a network.
    if (_gitEnabled) {
      try {
        await syncGitNow();
      } catch (_) {}
    }
  }

  /// Drop a pending debounced save without writing it.
  ///
  /// Only for tests: a widget test runs in a fake-async zone where the save's
  /// disk I/O would never complete, and leaving the timer armed fails the
  /// test's own "no pending timers" invariant.
  @visibleForTesting
  void cancelPendingSave() {
    _saveDebounce?.cancel();
    _gitDebounce?.cancel();
    _folderPushTimer?.cancel();
    _folderTicker?.cancel();
    _folderTicker = null;
    // Housekeeping arms timers too (the post-open delay, the deferral retry,
    // the note clear), and a fake-async widget test that loaded a notebook
    // would otherwise end with one still pending.
    _housekeepingTimer?.cancel();
    _cardUpgradeTimer?.cancel();
    _backupTidyTimer?.cancel();
    _housekeepingNoteClear?.cancel();
    _review?.cancelPending();
    // And navigating (selectPage → _persistSession) arms the repository's
    // debounced workspace write, which is the same shape of pending timer.
    _repo.cancelPendingWorkspaceWrite();
  }

  /// Set by [dispose]. Background work started before disposal checks this
  /// before touching anything, because a replay or a backfill can land after
  /// the repository it wants is closed — in the app that is a harmless log
  /// line at shutdown, in tests it is late I/O charged to whichever test runs
  /// next, which is the shape of an intermittent CI failure already fixed once.
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    presenceTick.dispose();
    flowJoin.dispose();
    lookKeys.dispose();
    _joinAskTimer?.cancel();
    _ownDevices?.dispose();
    _archiveTimer?.cancel();
    _archiveSoon?.cancel();
    _folderPushTimer?.cancel();
    _folderTicker?.cancel();
    for (final b in _serverBridges.values) {
      unawaited(b.stop());
    }
    for (final a in _serverAccounts.values) {
      a.client.close();
    }
    _review?.dispose();
    _review = null;
    // The caret watcher outlives nothing. A widget test builds and tears down
    // an AppState per case, and a listener left on a controller from the last
    // one is a leak that only shows up as a confusing failure in the next.
    _watchedEditor?.removeListener(_onEditorChanged);
    _watchedEditor = null;
    _stopWatching();
    for (final t in _blobRetries.values) {
      t.cancel();
    }
    _blobRetries.clear();
    unawaited(_mcpServer?.stop());
    _housekeepingTimer?.cancel();
    _cardUpgradeTimer?.cancel();
    _backupTidyTimer?.cancel();
    _housekeepingNoteClear?.cancel();
    _syncStatusPoll?.cancel();
    _saveDebounce?.cancel();
    // The planner owns a Timer. A `late final` touched here is constructed
    // just to be torn down, which costs nothing; a live timer left behind
    // keeps the isolate awake, which does.
    planner.dispose();
    canvas.dispose();
    _repo.dispose();
    super.dispose();
  }
}

/// Where one notebook's bytes actually are.
///
/// Exists because "is this syncing?" was being answered by inference and the
/// answer was wrong: a notebook can sit in the workspace with its logs beside
/// it while copies of it sit in a cloud folder, and the app happily reported
/// the copies' existence as sync. The only honest answer names the two paths
/// and says which of them a cloud client can see.
class NotebookStorage {
  const NotebookStorage({
    required this.containerPath,
    required this.containerBytes,
    required this.logPath,
    required this.logBytes,
    this.filesBytes = 0,
    required this.mediaBytes,
    required this.logExists,
    required this.containerCloud,
    required this.logCloud,
  });

  final String containerPath;
  final int containerBytes;
  final String logPath;

  /// Everything in the log folder: the changes, and the pictures, files and
  /// videos the notebook holds. **Not a log to clear** — the owner's point,
  /// 25 Nov: shown as one "sync log" figure it looked like waste, when most
  /// of it is the notebook's pictures.
  final int logBytes;

  /// The part of [logBytes] that is pictures, PDFs and attached files.
  final int filesBytes;

  /// The part of [logBytes] that is the record of every change, which is
  /// what history and sync are read from.
  int get changesBytes =>
      (logBytes - filesBytes - mediaBytes).clamp(0, logBytes);

  /// The part of [logBytes] that is video and recordings. Broken out because
  /// it is the part that can be gigabytes, and a line labelled "sync log"
  /// carrying three of them would be actively misleading.
  final int mediaBytes;
  final bool logExists;

  /// The detected cloud folder each half lives in, if any.
  final CloudFolder? containerCloud;
  final CloudFolder? logCloud;

  /// **The logs are what sync.** The container is a local cache by design
  /// (ADR-0006 §3), so a container in Drive without its logs there is not
  /// sync — it is a stray copy being re-uploaded on every save.
  bool get syncs => logCloud != null;

  int get totalBytes => containerBytes + logBytes;
}

/// A `.onote` or `.onotebook` on disk that no registry entry claims.
/// What a run of [AppState.convertInkToBinary] actually did.
///
/// It used to return a byte count, and a byte count cannot distinguish "there
/// was nothing to do" from "every page failed" — which is precisely the report
/// this exists to answer: *"it seemed to do something for about 45s before the
/// spinner just went away and the button returned back to saying 113 pages. No
/// error in the console."*
/// What a pass of [AppState.upgradeCardsInNotebook] did.
class CardUpgradeResult {
  const CardUpgradeResult({
    required this.pages,
    required this.cards,
    required this.refused,
    this.deferred = false,
  });

  /// Pages rewritten, and cards turned into objects.
  final int pages, cards;

  /// Blocks left exactly as they were: a look-alike, or a card the proof would
  /// not vouch for. Not an error.
  final int refused;

  /// The run stepped aside (the user typed, a pull was mid-flight). What it did
  /// is durable; the rest is still to do.
  final bool deferred;
}

/// What a pass of [AppState.convertTablesToInline] did.
class TableConversionResult {
  const TableConversionResult({
    required this.pages,
    required this.tables,
    required this.refused,
    this.deferred = false,
  });

  /// Pages rewritten, and tables moved into the paragraph.
  final int pages, tables;

  /// Tables left exactly as they were, because the conversion could not prove
  /// itself identical. Not an error: a table block still works.
  final int refused;

  /// The run stepped aside — the user typed, a pull was mid-flight, the
  /// notebook changed. What it converted is durable; the rest is still to do.
  final bool deferred;

  bool get didNothing => pages == 0 && tables == 0;
}

class InkConversionResult {
  const InkConversionResult({
    required this.candidates,
    required this.converted,
    required this.failed,
    required this.freed,
    this.firstError,
    this.deferred = false,
  });

  /// Pages the search offered.
  final int candidates;

  /// Pages actually rewritten.
  final int converted;

  /// Pages that matched but produced nothing — an error, or no convertible
  /// handwriting after all.
  final int failed;

  /// Bytes the page mirror lost.
  final int freed;

  /// The first thing that went wrong, for showing. Null when nothing did.
  final String? firstError;

  /// The run stepped aside rather than finishing — the notebook was behind
  /// another device, or (unattended) the user started typing mid-run. Whatever
  /// it did convert is durable; the rest is simply still to do. Distinct from
  /// failure because the right response is "try again later", not "give up",
  /// and distinct from success because the caller must NOT record the notebook
  /// as tidied.
  final bool deferred;

  /// A run that tried and changed nothing: the one result Free up space
  /// reports ("Couldn't shrink handwriting", with [firstError] under Details).
  /// A deferral is not one: it steps aside and runs again later.
  bool get didNothing => converted == 0 && candidates > 0 && !deferred;
}

/// One notebook inside a [DuplicateGroup].
class DuplicateMember {
  const DuplicateMember({
    required this.id,
    required this.title,
    required this.bytes,
    required this.isOpen,
  });

  final String id;
  final String title;

  /// Container plus log directory — what deleting this would actually return.
  final int bytes;

  /// The notebook currently open. Never proposed as the one to delete.
  final bool isOpen;
}

/// Notebooks that look like the same thing imported more than once.
///
/// See [AppState.findDuplicateNotebooks] for the heuristic and why it is
/// deliberately narrow.
class DuplicateGroup {
  const DuplicateGroup({
    required this.title,
    required this.pages,
    required this.members,
  });

  final String title;
  final int pages;

  /// Largest first, so `members.first` is the most likely complete import.
  final List<DuplicateMember> members;

  /// What would come back if every copy but the largest went.
  ///
  /// The largest, not the oldest or the open one: an import interrupted part
  /// way through is smaller than a complete one, and keeping the biggest is
  /// the choice that cannot lose pages.
  int get reclaimable =>
      members.skip(1).fold(0, (sum, m) => sum + m.bytes);
}

class OrphanFile {
  const OrphanFile({
    required this.path,
    required this.bytes,
    required this.isLog,
    required this.safeToDelete,
  });

  final String path;
  final int bytes;
  final bool isLog;

  /// True only inside this workspace, where nothing else can be using it.
  ///
  /// An orphan in a SHARED folder is never safe: it may be another device's
  /// notebook that this machine has simply never joined, and deleting it
  /// would destroy data this device never owned. Those are listed for the
  /// user to judge, never deleted for them.
  final bool safeToDelete;
}

/// What the UI needs to know about a notebook's sync state.
class SyncStatus {
  const SyncStatus({
    required this.folder,
    required this.devices,
    required this.mirrors,
    this.gitRemote,
    this.driveFolder = false,
  });

  /// True when the notebook is kept in step with a Google Drive folder reached
  /// through Android's folder picker (it has no path the app can see, so
  /// [folder] cannot say so).
  final bool driveFolder;

  /// The detected cloud folder the notebook lives in, or null when it is only
  /// on this machine.
  final CloudFolder? folder;

  /// How many devices have written a log here (this one included).
  final int devices;

  /// Configured one-way mirror/backup destinations.
  final int mirrors;

  /// The git remote this notebook pushes to, or null.
  ///
  /// A second way of being synced, added after the first. Every indicator in
  /// the app derived "is this notebook safe somewhere else" from [folder]
  /// alone, so a notebook being pushed to GitHub every minute read as "on this
  /// computer only" — which is both wrong and the exact opposite of
  /// reassuring.
  final String? gitRemote;

  /// Is a copy of these notes kept somewhere else, live?
  ///
  /// Both routes count. They are not the same mechanism — a cloud folder is
  /// continuous and a git remote is a minute behind — but the question this
  /// answers is "if this laptop died, are the notes gone", and for that the
  /// two are the same answer. The distinction is carried by [where] and by the
  /// tooltip, not by pretending one of them does not exist.
  bool get isSynced => folder != null || gitRemote != null || driveFolder;

  /// Synced through a cloud folder specifically. The chooser and the storage
  /// rows still ask this, because those are about a FOLDER.
  bool get isFolderSynced => folder != null || driveFolder;

  bool get hasOtherDevices => devices > 1;

  /// The remote's host and path, for showing. `github.com/you/notes`.
  ///
  /// Trimmed of the scheme, any `user@` and the `.git` suffix, because the
  /// full clone URL is longer than the space every caller has and the
  /// interesting part is the middle.
  String? get gitLabel {
    final url = gitRemote;
    if (url == null) return null;
    var s = url.trim();
    final scheme = s.indexOf('://');
    if (scheme >= 0) s = s.substring(scheme + 3);
    final at = s.indexOf('@');
    // `git@github.com:you/notes.git` — SSH remotes put the colon where a path
    // separator belongs, and leaving it makes the label read like a port.
    if (at >= 0) s = s.substring(at + 1);
    s = s.replaceFirst(':', '/');
    if (s.endsWith('.git')) s = s.substring(0, s.length - 4);
    if (s.endsWith('/')) s = s.substring(0, s.length - 1);
    return s.isEmpty ? null : s;
  }

  /// Where the notes live, in as few words as fit. Null when nowhere else.
  String? get where =>
      folder?.name ?? (driveFolder ? 'Google Drive' : null) ?? gitLabel;

  /// The chip label: where the notes go.
  ///
  /// The folder's own **name**, not its kind: for a detected provider the two
  /// are the same, but "OneDrive (work)" and a folder the user chose
  /// themselves both lose their identity if this reports the kind — the second
  /// would read "Folder", which tells the user nothing about where their notes
  /// went.
  String label(L l) {
    if (!isSynced) {
      return mirrors > 0 ? l.syncStatusBackedUp : l.nbmThisComputerOnly;
    }
    // `where`, not `folder!.name` — a git-only notebook is synced and has no
    // folder, and the bang would have thrown the moment git started counting.
    return where ?? l.navNotebookSynced;
  }

  IconData get icon {
    if (!isSynced) {
      return mirrors > 0 ? Icons.backup_outlined : Icons.cloud_off_outlined;
    }
    // A distinct glyph for git, because "where are my notes" has a different
    // answer and the icon is the first thing read.
    if (folder == null && !driveFolder) return Icons.commit;
    return Icons.cloud_done_outlined;
  }
}
