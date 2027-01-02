/// **The web viewer** (docs/server/27): the app built for a browser, opened
/// from a share link, reading one shared notebook and nothing else. Built with
/// `flutter build web -t lib/main_viewer.dart --base-href /web/` and served by
/// each Openote Server itself. The link's code travels in the address's
/// fragment (`/web/#482916`), which a browser never sends to any server.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:web/web.dart' as web;

import 'core/secret_store.dart';
import 'viewer/passkeys_web.dart';
import 'viewer/viewer_mode.dart';
import 'l10n/l10n.dart';
import 'main.dart' show OpenoteApp;
import 'state/app_state.dart';
import 'sync/server_account.dart';
import 'store/fs.dart';
import 'viewer/panel_gate.dart';
import 'viewer/remembered.dart';
import 'viewer/signin_trip.dart';
import 'store/repository.dart';
import 'store/sqlite_backend.dart';
import 'theme/appearances.dart';
import 'viewer/viewer_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final managing = web.window.location.pathname == '/manage';
  final given = managing ? _decoded(Uri.base.fragment) : '';
  // The one-time secret leaves the address bar before anything else happens.
  if (managing) web.window.history.replaceState(null, '', '/manage');
  await initSqlite();
  if (managing) return _manage(given);
  // The key this page makes to prove who it is lives in memory and goes with
  // the tab. Remembering it across visits is a later, separate choice.
  // A link in the address means a new visit and a new request; without one,
  // a browser the person chose to remember picks up where it left off.
  final frag = _decoded(Uri.base.fragment);
  final fresh = frag.isNotEmpty;
  final remembered = fresh ? null : await loadRemembered();
  // Coming back from Google or Microsoft: the page's own key, kept in this
  // tab while it was away, is put back before anything asks for it.
  final signinSecret = frag.startsWith('signin=') ? frag.substring(7) : '';
  SecretStore.keepInMemory(seed: {
    ...?remembered?.secrets,
    if (signinSecret.isNotEmpty) ...tripSeed(),
  });
  inWebViewer = true;
  final repo = await Repository.open(seedDemo: false);
  if (remembered != null) {
    _restoreAccounts(repo.workspaceDir.path, remembered.accounts);
  }
  final app = AppState(repo);
  await app.init();
  final returning = signinSecret.isEmpty ? null : takeTrip(signinSecret);
  runApp(_Viewer(app: app, resume: remembered != null, returning: returning));
}

/// The page that manages the server this was loaded from (docs/server/31). What
/// a remembered browser kept for reading a notebook is not looked at.
Future<void> _manage(String secret) async {
  SecretStore.keepInMemory();
  inWebViewer = true;
  inServerPanel = true;
  final repo = await Repository.open(seedDemo: false);
  final app = AppState(repo);
  await app.init();
  runApp(MaterialApp(
    title: 'Openote',
    localizationsDelegates: kOnoteLocalizations,
    supportedLocales: kOnoteLocales,
    localeListResolutionCallback: onoteResolveLocale,
    debugShowCheckedModeBanner: false,
    theme: defaultThemes().light,
    darkTheme: defaultThemes().dark,
    home: PanelGate(
        app: app,
        address: Uri.base.origin,
        passkeys: WebPasskeys.here(),
        token: RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(secret) ? secret : null,
        browser: app.thisComputerName),
  ));
}

/// The fragment as typed: `662%205193` is `662 5193`, which the code reader
/// accepts as it does anywhere else.
String _decoded(String f) {
  try {
    return Uri.decodeComponent(f).trim();
  } on FormatException {
    return '';
  }
}

/// This page's account records (they hold no secret), by organisation id.
Map<String, String> _accountRecords(String workspace) {
  final out = <String, String>{};
  for (final a in ServerAccount.all(workspace)) {
    if (a.origin != Uri.base.origin || a.state != JoinState.approved) continue;
    final f = File(p.join(
        ServerAccount.serversDir(workspace).path, a.org, 'account.json'));
    if (f.existsSync()) out[a.org] = f.readAsStringSync();
  }
  return out;
}

void _restoreAccounts(String workspace, Map<String, String> records) {
  records.forEach((org, text) {
    // The folder name is the organisation id and nothing else: a stored name
    // with a slash in it is never written.
    if (!RegExp(r'^[0-9a-f-]{36}$').hasMatch(org)) return;
    // Without the list of notebooks it had seen, so the notebook comes in
    // again as it did the first time: this page has none of them yet.
    final String record;
    try {
      final j = jsonDecode(text);
      if (j is! Map) return;
      record = jsonEncode({...j}..remove('seen'));
    } on FormatException {
      return;
    }
    final dir = Directory(p.join(ServerAccount.serversDir(workspace).path, org))
      ..createSync(recursive: true);
    File(p.join(dir.path, 'account.json')).writeAsStringSync(record);
  });
}

class _Viewer extends StatefulWidget {
  const _Viewer(
      {required this.app, required this.resume, required this.returning});
  final AppState app;

  /// A browser the person chose to remember: no request to make, just the
  /// notebook to bring back.
  final bool resume;

  /// Just back from Google or Microsoft.
  final ViewerReturn? returning;

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  bool _open = false;

  /// Whether this browser is remembered, so that a server taking its access
  /// away (or the person forgetting the server) also forgets the browser.
  bool _remembering = false;

  /// The code from `/web/#482916`; the server is the page's own address.
  late final String _whole = Uri.base.fragment.isEmpty ||
          _decoded(Uri.base.fragment).startsWith('signin=')
      ? ''
      : _decoded(Uri.base.fragment);

  /// A view link is `/web/#482916.<secret>`: the code, then the secret that
  /// lets people view without asking.
  late final String _code = _whole.split('.').first;
  late final String? _token = RegExp(r'^[^.]+\.([A-Za-z0-9_-]{43})$')
      .firstMatch(_whole)
      ?.group(1);

  /// Hands the link to the Openote app (the address it registers). A browser may ask first, and cannot say
  /// whether the app is there; with no app nothing happens, and this page stays.
  void _openInApp() {
    final code = _code.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    web.window.location.href =
        'openote://join?server=${Uri.encodeComponent(web.window.location.origin)}&code=$code${_token == null ? '' : '&token=$_token'}';
  }

  void _getApp() =>
      web.window.open('https://openote.org/download', '_blank', 'noopener');

  @override
  void initState() {
    super.initState();
    _remembering = widget.resume;
    widget.app.addListener(_onApp);
  }

  @override
  void dispose() {
    widget.app.removeListener(_onApp);
    super.dispose();
  }

  void _onApp() {
    if (!_remembering) return;
    final stillIn = widget.app.serverAccounts().any(
        (a) => a.origin == Uri.base.origin && a.state == JoinState.approved);
    if (!stillIn) {
      _remembering = false;
      unawaited(forgetRemembered());
    }
  }

  Future<void> _openNotebook(String id, {required bool remember}) async {
    await widget.app.selectNotebook(id);
    // The page's own empty starter notebook is not part of what was shared:
    // it lives only in this tab, so it goes.
    for (final n in List.of(widget.app.notebooks)) {
      if (n.id != id && widget.app.serverNotebookId(n.id) == null) {
        if (await widget.app.deleteNotebook(n.id)) {
          await widget.app.purgeNotebook(n.id);
        }
      }
    }
    if (remember) {
      _remembering = true;
      await saveRemembered(Remembered(SecretStore.sessionSnapshot(),
          _accountRecords(widget.app.workspacePath)));
    }
    // The code did its work: it leaves the address bar and the history, where
    // it would otherwise sit for whoever looks at this screen or this browser
    // later.
    web.window.history.replaceState(null, '', web.window.location.pathname);
    if (mounted) setState(() => _open = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_open) return OpenoteApp(app: widget.app);
    return MaterialApp(
      title: 'Openote',
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      localeListResolutionCallback: onoteResolveLocale,
      debugShowCheckedModeBanner: false,
      theme: defaultThemes().light,
      darkTheme: defaultThemes().dark,
      home: widget.resume
          ? _Resume(
              app: widget.app,
              onOpen: (id) => _openNotebook(id, remember: false),
              onGiveUp: () async {
                await forgetRemembered();
                web.window.location.reload();
              })
          : ViewerGate(
              app: widget.app,
              address: Uri.base.origin,
              code: _code,
              token: _token,
              returning: widget.returning,
              goToProvider: goToProvider,
              onOpenApp: _code.isEmpty ? null : _openInApp,
              onGetApp: _getApp,
              onOpen: (id, {required remember}) =>
                  _openNotebook(id, remember: remember)),
    );
  }
}

/// A remembered browser coming back: the notebook is fetched again from the
/// server, and opened once it is here. If it does not come (the server took
/// the access away, or is gone), the browser is forgotten and the page starts
/// again from nothing.
class _Resume extends StatefulWidget {
  const _Resume(
      {required this.app, required this.onOpen, required this.onGiveUp});
  final AppState app;
  final void Function(String id) onOpen;
  final Future<void> Function() onGiveUp;

  @override
  State<_Resume> createState() => _ResumeState();
}

class _ResumeState extends State<_Resume> {
  Timer? _tick, _giveUp;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 300), (_) => _look());
    _giveUp = Timer(const Duration(seconds: 45), () {
      if (_done) return;
      _done = true;
      unawaited(widget.onGiveUp());
    });
    // The server is asked for the notebook again, as on the first visit.
    for (final a in widget.app.serverAccounts()) {
      if (a.state == JoinState.approved) {
        unawaited(widget.app
            .addServerNotebooks(a, joined: true)
            .then<void>((_) {}, onError: (_) {}));
      }
    }
    _look();
  }

  void _look() {
    if (_done) return;
    for (final n in widget.app.notebooks) {
      if (widget.app.serverNotebookId(n.id) != null) {
        _done = true;
        widget.onOpen(n.id);
        return;
      }
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _giveUp?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
      body: Center(
          child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4))));
}
