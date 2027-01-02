/// Starts Openote: opens the window, reads the settings, opens the last notebook,
/// and then shows the shell (`ui/app_shell.dart`).
///
/// When the notebooks folder can't be opened, the person gets a screen that says
/// what is wrong and what they can do, never an empty app.
library;

import 'dart:async' show unawaited;
import 'core/opened_links.dart';
import 'core/pen_buttons.dart';
import 'core/startup_trace.dart';
import 'ui/speed_script.dart';
import 'l10n/l10n.dart';
import 'l10n/labels.dart' show writeProblemIn;
import 'dart:io' show exit;

import 'store/fs.dart';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show BrowserContextMenu;

import 'package:pdfrx/pdfrx.dart';

import 'core/capabilities.dart';
import 'core/background_run.dart';
import 'core/single_instance.dart';
import 'core/startup_args.dart';
import 'media/video_playback.dart';
import 'state/app_state.dart';
import 'store/repository.dart';
import 'store/sqlite_backend.dart';
import 'theme/appearances.dart';
import 'theme/onote_theme.dart';
import 'ui/advanced_details.dart';
import 'ui/app_shell.dart';
import 'ui/first_close_note.dart';
import 'ui/toast.dart' show toastRoutes;
import 'ui/ui_scale_host.dart';
import 'theme/tokens.dart';

Future<void> main(List<String> args) async {
  StartupTrace.mark('main');
  WidgetsFlutterBinding.ensureInitialized();
  // The pen's buttons, which the Windows embedder does not report and the
  // runner reads off the window messages instead. A no-op everywhere else.
  PenButtons.listen();
  // The notebook we were launched to open: `openote Physics.onotebook`, or a
  // double-click in the file manager — on the notebook folder itself where the
  // shell will open one, and on the `Open this notebook.onotelink` inside it
  // everywhere else (v0.17 Step 8b). Parsed before anything else because the
  // single-instance hand-off below needs to know what to hand over, and it
  // hands over a path whether that path is a file or a directory. See
  // core/startup_args.dart, and core/open_target.dart for which of the two it
  // turned out to be.
  // Get SQLite ready before anything can ask for a database. A no-op on a
  // desktop build, where the library is linked; on the web it fetches and
  // instantiates sqlite3.wasm, which `Repository.open()` cannot wait for
  // because it opens synchronously once it starts.
  await initSqlite();
  StartupTrace.mark('sqlite ready');

  // The notebook we were launched to open: `openote Physics.onotebook`, or a
  // double-click in the file manager — on the notebook folder itself where the
  // shell will open one, and on the `Open this notebook.onotelink` inside it
  // everywhere else (v0.17 Step 8b). Parsed before anything else because the
  // single-instance hand-off below needs to know what to hand over, and it
  // hands over a path whether that path is a file or a directory. See
  // core/startup_args.dart, and core/open_target.dart for which of the two it
  // turned out to be.
  final requested = Capabilities.has(Capability.localFiles)
      ? (notebookPathFromArgs(args) ?? joinLinkFromArgs(args))
      : null;

  SingleInstance? instance;
  // **Everything from here to runApp is desktop-only**, and it is gated as one
  // block rather than call by call because it is one idea: a process, with
  // argv, that can be the second copy of itself. A browser tab is none of
  // those — there is no argv to parse, no lock to take, no window to raise,
  // and no `exit`. Skipping it is not a degraded mode, it is the absence of a
  // question.
  if (Capabilities.has(Capability.localFiles)) {
    // BEFORE runApp, and this ordering is the whole point: if another Openote
    // is already running on this workspace it takes the notebook and we exit
    // without ever painting. A window that appears and immediately vanishes
    // would be worse than either outcome.
    //
    // The cost is that the first frame now waits on resolving the workspace
    // folder and one file lock — a `mkdir` and an `open` — which is a few
    // milliseconds against the "the app takes ages to appear" work below.
    // There is no way to know whether this process is allowed to exist without
    // asking.
    var handedOver = false;
    try {
      final dir = await Repository.resolveWorkspaceDir();
      instance = await SingleInstance.claimAt(dir.path, openPath: requested);
      handedOver = instance == null;
    } catch (_) {
      // The workspace folder could not even be resolved. Say nothing here and
      // carry on: `Repository.open()` is about to fail the same way, and it
      // fails into the in-window error screen below instead of into a process
      // that dies with no window at all.
      instance = null;
    }
    // Outside the try on purpose. A null `instance` means "we handed over,
    // stop" on one path and "carry on without a claim" on the other, so the
    // decision is spelled with its own flag rather than left for a reader to
    // infer.
    if (handedOver) exit(0);
  }

  // pdfrx wires its own statics (asset loader, and the cache directory pdfium
  // needs for its font cache) inside this call. Its *widgets* do it implicitly
  // in initState, but Openote drives the document API directly and never
  // builds one — so without this, opening a PDF throws
  // "Pdfrx.getCacheDirectory is not set" before pdfium is even touched.
  // Must run on the root isolate, before any PDF work.
  // Skipped in the browser demo, and this one is about weight rather than
  // correctness: the call makes pdfrx fetch `pdfium.wasm` eagerly, 3.8 MB on
  // the first load, for a feature the demo greys out anyway because every PDF
  // route starts at a file picker. v0.11 already strips the same file out of
  // desktop releases for the same reason.
  if (Capabilities.has(Capability.localFiles)) pdfrxFlutterInitialize();
  // Resolve libmpv once, here, rather than the first time a block tries to
  // play something: on a Linux box without it, `MediaKit.ensureInitialized`
  // throws, and a throw inside a widget build is a red screen where a "you
  // need to install mpv-libs" card belongs. See media/video_playback.dart.
  // Awaited: on Windows this also resolves whether the downloaded engine is
  // present, and a page that renders its video cards before that answer is
  // known shows "needs the video player" to somebody who already has it.
  if (Capabilities.has(Capability.video)) await VideoPlayback.probe();
  // In a browser the page's own right-click menu opened on top of Openote's
  // (and a long press with a pen did the same), so the menu and the hold to
  // erase could not be reached (#47).
  if (kIsWeb) BrowserContextMenu.disableContextMenu();
  StartupTrace.watchPointers();
  StartupTrace.watchStalls();
  StartupTrace.mark('runApp');
  // Paint a window IMMEDIATELY; open the workspace behind it. Blocking runApp
  // on Repository.open + init left the window invisible until SQLite and the
  // restored page were fully loaded ("the app takes ages to appear").
  runApp(OpenoteBoot(notebookPath: requested, instance: instance));
}

/// Boots the workspace behind a lightweight splash, then swaps in the app.
/// Never fails invisibly: a startup error renders in-window (PLAT-9 in
/// spirit) instead of leaving a ghost process.
class OpenoteBoot extends StatefulWidget {
  const OpenoteBoot({super.key, this.notebookPath, this.instance});

  /// The notebook named on the command line, absolute — or null.
  final String? notebookPath;

  /// Our claim on this workspace, when we got one. Held here so it lives as
  /// long as the app and is released on the way out.
  final SingleInstance? instance;

  @override
  State<OpenoteBoot> createState() => _OpenoteBootState();
}

class _OpenoteBootState extends State<OpenoteBoot> {
  AppState? _app;
  (Object, StackTrace)? _error;
  _WorkspaceBlocked? _blocked;
  AppLifecycleListener? _lifecycle;

  /// Our claim on the workspace. It starts as the one `main` took and is
  /// replaced when the workspace turns out to live in another folder (#86).
  SingleInstance? _instance;

  @override
  void initState() {
    super.initState();
    _instance = widget.instance;
    _open();
  }

  Future<void> _open() async {
    try {
      // **Before opening anything.** A workspace inside a folder Windows
      // Defender guards is readable but not writable, so every check that asks
      // "is it there?" passes and the first save fails — which used to surface
      // as a SQLite error about a notebook that could not be read. Ask the
      // question that actually matters, once, and answer it in words.
      final dir = await Repository.resolveWorkspaceDir();
      final problem = Repository.workspaceWriteProblem(dir);
      if (problem != null) {
        final safer = await Repository.saferWorkspaceDir(dir);
        if (mounted) {
          setState(() => _blocked =
              _WorkspaceBlocked(dir: dir, safer: safer, problem: problem));
        }
        return;
      }
      // The claim must be on the folder that is really in use. After the copy
      // from a blocked folder it is not the one `main` claimed.
      if (_instance != null) {
        _instance = await SingleInstance.reclaimAt(_instance, dir.path);
        if (_instance == null) exit(0); // another Openote has this folder
      }
      // stays-english: a timing label, never shown
      StartupTrace.mark('boot: opening workspace');
      final repo = await Repository.open();
      // stays-english: a timing label, never shown
      StartupTrace.mark('boot: workspace open');
      final app = AppState(repo);
      await app.init(notebookPath: widget.notebookPath);
      // stays-english: a timing label, never shown
      StartupTrace.mark('boot: app state ready');
      // Every LATER double-click arrives here, as a request file the new
      // process left behind before exiting. See core/single_instance.dart.
      _instance?.listen(app.openNotebookFile);
      // On Android and macOS an opened `openote://join` link is not an argument.
      unawaited(OpenedLinks.start(app.openNotebookFile));
      // Persist before the process goes away. Autosave is debounced, so without
      // this the last edits before a window close were silently lost — and the
      // SQLite handles never got a clean close (no WAL checkpoint).
      _lifecycle = AppLifecycleListener(
        // A phone leaves the app without asking: send what is waiting for the
        // Drive folder now, not on the next timer; and look for what changed
        // elsewhere when it comes back.
        onInactive: () => unawaited(app.pushFolderNow(null, true)),
        onResume: () => unawaited(app.pullFolderNow()),
        onShow: () => _background?.shown(),
        onExitRequested: () async {
          // Saves first. If that fails, the window stays open ONCE, with the
          // reason in the status bar; a second, deliberate close leaves.
          // See AppState.requestExit for why it is not simply "refuse".
          if (!await app.requestExit()) {
            // The reason is on screen, so there has to be one.
            unawaited(_background?.comeBack());
            return AppExitResponse.cancel;
          }
          await _instance?.dispose();
          return AppExitResponse.exit;
        },
      );
      _background = BackgroundRun(app,
          askFirst: _askFirstClose,
          onHidden: (hidden) => _instance?.relaxed(hidden))
        ..start();
      if (mounted) setState(() => _app = app);
      // stays-english: a timing label, never shown
      StartupTrace.markNextFrame('first frame with the notebook');
      if (SpeedScript.wanted) unawaited(SpeedScript.run(app, _navigator));
    } catch (e, st) {
      if (mounted) setState(() => _error = (e, st));
    }
  }

  BackgroundRun? _background;

  Future<FirstClose?> _askFirstClose() async {
    final context = _navigator.currentContext;
    return context == null
        ? FirstClose.keepRunning
        : showFirstCloseNote(context);
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _background?.dispose();
    // Stops the request poll. The lock itself is released by the OS when the
    // process goes, so this is about not leaving a timer behind in a hot
    // reload rather than about correctness on exit.
    _instance?.dispose();
    _app?.dispose();
    super.dispose();
  }

  /// Copy the workspace somewhere writable, then carry on into the app.
  Future<String?> _moveWorkspace(_WorkspaceBlocked blocked) async {
    try {
      await Repository.copyWorkspaceTo(blocked.dir, blocked.safer!);
      if (mounted) setState(() => _blocked = null);
      await _open();
      return null;
    } catch (e) {
      return '$e';
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocked = _blocked;
    if (blocked != null) {
      return _BlockedWorkspace(blocked: blocked, onMove: _moveWorkspace);
    }
    final err = _error;
    if (err != null) return _StartupError(error: err.$1, stack: err.$2);
    final app = _app;
    if (app != null) return OpenoteApp(app: app);
    return MaterialApp(
      title: 'Openote',
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      localeListResolutionCallback: onoteResolveLocale,
      debugShowCheckedModeBanner: false,
      // These pre-AppState shells wear the registry's default pair — the same
      // two themes they have always worn, now resolved through the catalogue
      // rather than past it.
      theme: defaultThemes().light,
      darkTheme: defaultThemes().dark,
      home: const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_book_outlined, size: 42),
              SizedBox(height: 14),
              SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.4)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A workspace Openote can read but not write, and where it could go instead.
class _WorkspaceBlocked {
  const _WorkspaceBlocked(
      {required this.dir, required this.safer, required this.problem});

  /// Where the notebooks are now.
  final Directory dir;

  /// Somewhere nothing guards, or null when there is nowhere better.
  final Directory? safer;

  /// What went wrong. Worded on screen, in the reader's language.
  final WriteProblem problem;
}

/// **"Openote cannot save here"**, and one button that fixes it.
///
/// This screen exists because of what the old one said instead. A person
/// whose Documents folder is guarded by Windows Defender got a SQLite
/// exception and a stack trace about a notebook that could not be read — which
/// names neither the cause (an antivirus setting), the place (one folder), nor
/// anything they could do. The fix was two clicks away in Windows Security and
/// there was no way to know that from the screen.
///
/// So: say what is blocking, say where, and offer to move the notebooks
/// somewhere it does not apply. The manual route is spelled out underneath for
/// anyone who would rather keep their notes in Documents and allow Openote —
/// both are legitimate and the person picks.
class _BlockedWorkspace extends StatefulWidget {
  const _BlockedWorkspace({required this.blocked, required this.onMove});

  final _WorkspaceBlocked blocked;

  /// Returns null on success, or the failure in words.
  final Future<String?> Function(_WorkspaceBlocked) onMove;

  @override
  State<_BlockedWorkspace> createState() => _BlockedWorkspaceState();
}

class _BlockedWorkspaceState extends State<_BlockedWorkspace> {
  bool _moving = false;
  String? _failed;

  @override
  Widget build(BuildContext context) {
    final b = widget.blocked;
    return MaterialApp(
      title: 'Openote',
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      localeListResolutionCallback: onoteResolveLocale,
      debugShowCheckedModeBanner: false,
      // These pre-AppState shells wear the registry's default pair — the same
      // two themes they have always worn, now resolved through the catalogue
      // rather than past it.
      theme: defaultThemes().light,
      darkTheme: defaultThemes().dark,
      home: Builder(builder: (context) {
        final l = L.of(context);
        return Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.startBlockedTitle,
                        style: OnoteType.display),
                    const SizedBox(height: 10),
                    Text(writeProblemIn(l, b.problem)),
                    if (b.problem.kind == WriteProblemKind.failed)
                      AdvancedDetails(b.problem.detail),
                    const SizedBox(height: 10),
                    // Named plainly, because the next paragraph asks them to
                    // approve moving what is in it.
                    Text('${l.startNotebooksIn}\n${b.dir.path}',
                        style: OnoteType.small),
                    const SizedBox(height: 10),
                    Text(l.startNotesSafe),
                    const SizedBox(height: 18),
                    if (b.safer != null) ...[
                      FilledButton.icon(
                        onPressed: _moving
                            ? null
                            : () async {
                                setState(() {
                                  _moving = true;
                                  _failed = null;
                                });
                                final err = await widget.onMove(b);
                                if (mounted && err != null) {
                                  setState(() {
                                    _moving = false;
                                    _failed = err;
                                  });
                                }
                              },
                        icon: _moving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.drive_file_move_outlined,
                                size: OnoteIcon.md),
                        label: Text(
                            _moving ? l.startCopying : l.startCopyNotebooks),
                      ),
                      const SizedBox(height: 6),
                      // Said before they press it, not after: a copy that leaves
                      // the original behind is the safe choice here, and it is
                      // also the only one available — removing anything from a
                      // guarded folder is itself blocked.
                      Text(l.startCopiesTo(b.safer!.path),
                          style: OnoteType.small),
                    ],
                    if (_failed != null) ...[
                      const SizedBox(height: 12),
                      Text(l.startCopyFailed,
                          style: OnoteType.small),
                      AdvancedDetails(_failed!),
                    ],
                    const SizedBox(height: 22),
                    Text(l.startAllowHere,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(l.startAllowSteps,
                        style: OnoteType.ui),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.error, required this.stack});
  final Object error;
  final StackTrace stack;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Openote',
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      localeListResolutionCallback: onoteResolveLocale,
      theme: defaultThemes().light,
      home: Builder(builder: (context) {
        final l = L.of(context);
        return Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.startFailedTitle,
                        style: OnoteType.display),
                    const SizedBox(height: 8),
                    Text(l.startFailedBody),
                    const SizedBox(height: 16),
                    SelectableText('$error\n\n$stack',
                        style: OnoteType.mono.copyWith(
                                fontFamilyFallback: onoteFontFallback)),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class OpenoteApp extends StatefulWidget {
  const OpenoteApp({super.key, required this.app});
  final AppState app;

  @override
  State<OpenoteApp> createState() => _OpenoteAppState();
}

/// The app's own navigator, for a question asked from outside any page: what
/// closing the window does ([BackgroundRun]).
final _navigator = GlobalKey<NavigatorState>();

/// What the root MaterialApp's themes depend on besides the mode.
String _appearanceKey(AppState app) =>
    '${app.lightAppearance.id}/${app.darkAppearance.id}';

class _OpenoteAppState extends State<OpenoteApp> {
  ThemeMode? _builtMode;
  String? _builtAppearance;
  Locale? _builtLocale;
  Widget? _built;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.app,
      builder: (context, _) {
        // Rebuild the root MaterialApp ONLY when the theme mode or the
        // appearance changes. Content updates ride AppShell's own listener —
        // rebuilding the whole tree from the root on every notify (each
        // keystroke, drag frame) doubled per-frame build work.
        if (_built != null &&
            _builtMode == widget.app.themeMode &&
            _builtAppearance == _appearanceKey(widget.app) &&
            _builtLocale == widget.app.uiLocale) {
          return _built!;
        }
        _builtMode = widget.app.themeMode;
        _builtAppearance = _appearanceKey(widget.app);
        _builtLocale = widget.app.uiLocale;
        return _built = MaterialApp(
          navigatorKey: _navigator,
          navigatorObservers: [toastRoutes],
          title: 'Openote',
          localizationsDelegates: kOnoteLocalizations,
          supportedLocales: kOnoteLocales,
      localeListResolutionCallback: onoteResolveLocale,
          // **Null means follow the computer**, and null is the default.
          // Flutter then resolves against the OS's preferred-language list —
          // exact match, then language, then script — so Openote installed on
          // a Chinese machine opens in Chinese with nothing to set up, and
          // falls back to English only when it has nothing closer. A locale
          // is set here only when the person has picked one in Settings.
          locale: widget.app.uiLocale,
          debugShowCheckedModeBanner: false,
          // The catalogue: the light slot and the dark slot each hold the
          // appearance the person chose for it. The mode picks between them.
          theme: themesFor(widget.app.lightAppearance, widget.app.darkAppearance).light,
          darkTheme: themesFor(widget.app.lightAppearance, widget.app.darkAppearance).dark,
          themeMode: widget.app.themeMode, // Settings: Auto / Light / Dark
          // The interface size (Settings ▸ Appearance). Under the navigator, so
          // dialogs and menus grow with the window.
          builder: (context, child) => UiScaleHost(
              app: widget.app, child: child ?? const SizedBox.shrink()),
          home: AppShell(app: widget.app),
        );
      },
    );
  }
}
