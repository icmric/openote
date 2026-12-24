/// **The web viewer** (docs/server/27): the app built for a browser, opened
/// from a share link, reading one shared notebook and nothing else. Built with
/// `flutter build web -t lib/main_viewer.dart --base-href /web/` and served by
/// each Openote Server itself. The link's code travels in the address's
/// fragment (`/web/#482916`), which a browser never sends to any server.
library;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'core/secret_store.dart';
import 'viewer/viewer_mode.dart';
import 'l10n/l10n.dart';
import 'main.dart' show OpenoteApp;
import 'state/app_state.dart';
import 'store/repository.dart';
import 'store/sqlite_backend.dart';
import 'theme/appearances.dart';
import 'viewer/viewer_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSqlite();
  // The key this page makes to prove who it is lives in memory and goes with
  // the tab. Remembering it across visits is a later, separate choice.
  SecretStore.keepInMemory();
  inWebViewer = true;
  final repo = await Repository.open(seedDemo: false);
  final app = AppState(repo);
  await app.init();
  runApp(_Viewer(app: app));
}

class _Viewer extends StatefulWidget {
  const _Viewer({required this.app});
  final AppState app;

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  bool _open = false;

  /// The code from `/web/#482916`; the server is the page's own address.
  late final String _code = _decoded(Uri.base.fragment);

  /// The fragment as typed: `662%205193` is `662 5193`, which the code
  /// reader accepts as it does anywhere else.
  static String _decoded(String f) {
    try {
      return Uri.decodeComponent(f).trim();
    } on FormatException {
      return '';
    }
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
      home: ViewerGate(
        app: widget.app,
        address: Uri.base.origin,
        code: _code,
        onOpen: (id) async {
          await widget.app.selectNotebook(id);
          // The page's own empty starter notebook is not part of what was
          // shared: it lives only in this tab, so it goes.
          for (final n in List.of(widget.app.notebooks)) {
            if (n.id != id && widget.app.serverNotebookId(n.id) == null) {
              if (await widget.app.deleteNotebook(n.id)) {
                await widget.app.purgeNotebook(n.id);
              }
            }
          }
          // The code did its work: it leaves the address bar and the history,
          // where it would otherwise sit for whoever looks at this screen or
          // this browser later.
          web.window.history
              .replaceState(null, '', web.window.location.pathname);
          if (mounted) setState(() => _open = true);
        },
      ),
    );
  }
}
