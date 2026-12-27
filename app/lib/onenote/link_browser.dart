/// **Read a public OneNote link without signing in.**
///
/// A notebook shared as "Anyone with the link can view" opens for a guest in
/// a browser. This opens the pasted link in a hidden window of the device's
/// own browser engine (WebView2, WebKitGTK or WKWebView), lists the notebook's
/// `.one` files with the guest session Microsoft gives that window, and takes
/// them back into Openote. Nothing is signed in, so a notebook that asks for a
/// sign-in is refused, never worked around.
///
/// Rules this keeps:
///  * a fresh private profile each time, deleted afterwards, so no one's
///    sign-in is used or kept;
///  * the window may only go to Microsoft's OneDrive and SharePoint addresses;
///  * the pasted link is never logged or put in an error message.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'graph_problem.dart';
import 'share_files.dart';

/// What was found at a public link.
class PublicNotebook {
  const PublicNotebook(
      {required this.files, required this.name, required this.hiddenItems});

  /// The `.one` files the link shows, `/`-joined relative paths.
  final List<ShareFile> files;
  final String name;

  /// How many items the notebook holds that the link does not show, because
  /// they have their own permissions (the parts of a class notebook).
  final int hiddenItems;

  SharedNotebookFiles get asFiles => SharedNotebookFiles(name: name, files: files);
}

/// A way to list and fetch a public link. The app uses [WebviewPublicLink];
/// tests use a stand-in.
abstract class PublicLinkSession {
  Future<PublicNotebook> open(Uri link);

  /// Fetch every file of [nb] into [into], at the same relative paths.
  Future<void> download(PublicNotebook nb, Directory into,
      {void Function(int done, int total)? onProgress});

  /// Close the window and delete its private profile. Safe to call twice.
  Future<void> close();
}

/// Only these may be visited. Sign-in addresses are deliberately absent: a
/// link that leads there is not public.
bool isAllowedPublicLinkHost(String host) {
  final h = host.toLowerCase();
  return h == '1drv.ms' ||
      h == 'onedrive.live.com' ||
      h == '1drv.com' ||
      h.endsWith('.1drv.com') ||
      (h.endsWith('.sharepoint.com') && h.length > '.sharepoint.com'.length);
}

/// A Microsoft sign-in page: the link is not public.
bool isSignInHost(String host) {
  final h = host.toLowerCase();
  return h == 'login.microsoftonline.com' ||
      h == 'login.live.com' ||
      h == 'login.microsoft.com' ||
      h.endsWith('.login.microsoftonline.com');
}

/// Whether this device can open links this way.
bool get publicLinkBrowserSupported =>
    !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

/// The part that runs inside the page. It lists with the guest session
/// (same-origin `_api/v2.0`), keeps the download addresses in the page, and
/// sends every answer back as one JSON message named `onote`.
const String _pageScript = r'''
(function () {
  if (window.__onote) return;
  const send = (o) => window.desktopWebview.postMessage('onote', JSON.stringify(o));
  const O = window.__onote = { files: [] };
  const base = location.origin + location.pathname.replace(/\/_layouts.*$/, '');
  const api = async (u) => {
    const r = await fetch(u, { credentials: 'include', headers: { Accept: 'application/json' } });
    if (r.status === 401 || r.status === 403) throw new Error('refused');
    if (r.status !== 200) throw new Error('status');
    return r.json();
  };
  const page = async (u) => {
    const out = [];
    while (u) { const j = await api(u); out.push(...(j.value || [])); u = j['@odata.nextLink'] || null; }
    return out;
  };
  O.list = async (sd) => {
    try {
      const id = decodeURIComponent(sd).replace(/[{}]/g, '');
      const root = await api(base + '/_api/v2.0/drive/items/' + id);
      let hidden = 0;
      const walk = async (itemId, prefix, depth, declared) => {
        const kids = await page(base + '/_api/v2.0/drive/items/' + itemId + '/children');
        if (typeof declared === 'number' && declared > kids.length) hidden += declared - kids.length;
        for (const it of kids) {
          if (it.folder) {
            if (depth < 6) await walk(it.id, prefix + it.name + '/', depth + 1, it.folder.childCount);
          } else {
            O.files.push({ path: prefix + it.name, size: it.size, url: it['@content.downloadUrl'] });
          }
        }
      };
      await walk(id, '', 0, root.folder && root.folder.childCount);
      send({ k: 'list', name: root.name || '', hidden: hidden,
             files: O.files.map((f) => ({ path: f.path, size: f.size })) });
    } catch (e) { send({ k: 'error', why: String(e && e.message || e) }); }
  };
  O.get = async (i, tag) => {
    try {
      const f = O.files[i];
      const r = await fetch(f.url, { credentials: 'include' });
      if (!r.ok) throw new Error('status');
      const buf = new Uint8Array(await r.arrayBuffer());
      const step = 524288;
      let n = 0;
      for (let at = 0; at < buf.length; at += step) {
        const part = buf.subarray(at, at + step);
        let s = '';
        for (let j = 0; j < part.length; j += 8192) s += String.fromCharCode.apply(null, part.subarray(j, j + 8192));
        send({ k: 'chunk', tag: tag, i: n++, d: btoa(s) });
      }
      send({ k: 'done', tag: tag, parts: n, bytes: buf.length });
    } catch (e) { send({ k: 'error', tag: tag, why: String(e && e.message || e) }); }
  };
})();
''';

/// The real thing: a hidden browser window.
class WebviewPublicLink implements PublicLinkSession {
  WebviewPublicLink({this.listTimeout = const Duration(seconds: 90)});

  final Duration listTimeout;
  Webview? _view;
  Directory? _profile;
  bool _signInSeen = false;
  final _messages = StreamController<Map<String, dynamic>>.broadcast();
  bool _closed = false;

  @override
  Future<PublicNotebook> open(Uri link) async {
    if (!publicLinkBrowserSupported ||
        !(await WebviewWindow.isWebviewAvailable())) {
      throw ShareFilesException(GraphProblem.noBrowserComponent,
          step: 'opening: no browser engine');
    }
    _profile = Directory.systemTemp.createTempSync('onote_link_');
    final Webview view;
    try {
      view = await WebviewWindow.create(
        configuration: CreateConfiguration(
          openHidden: true,
          windows: WindowsWebviewOptions(
              userDataFolder: p.join(_profile!.path, 'profile'),
              denyCameraAndMicrophone: true),
        ),
      );
    } on Object catch (e) {
      await close();
      throw ShareFilesException(GraphProblem.noBrowserComponent,
          step: 'opening: window ${e.runtimeType}');
    }
    _view = view;
    await view.setOnUrlRequestCallback((url) {
      final u = Uri.tryParse(url);
      if (u == null || u.scheme != 'https') return u?.scheme == 'about';
      if (isSignInHost(u.host)) {
        _signInSeen = true;
        return false;
      }
      return isAllowedPublicLinkHost(u.host);
    });
    view.addJavaScriptMessageHandler('onote', (m) {
      // Only Microsoft's own pages may speak to us.
      final host = m.url?.host ?? Uri.tryParse(m.origin)?.host ?? '';
      if (!isAllowedPublicLinkHost(host)) return;
      final d = m.data;
      if (d is! String || d.length > 2 * 1024 * 1024) return;
      try {
        final j = jsonDecode(d);
        if (j is Map<String, dynamic>) _messages.add(j);
      } on Object {
        // ignore anything that is not ours
      }
    });
    await view.launch(link.toString());
    // Wait for the document page that carries the notebook's address.
    final sourcedoc = await _waitForDocument(view);
    await _waitForPageReady(view);
    final first = _messages.stream
        .firstWhere((m) => m['k'] == 'list' || m['k'] == 'error')
        .timeout(listTimeout);
    await view.evaluateJavaScript(
        '$_pageScript\nwindow.__onote.list(${jsonEncode(sourcedoc)}); null;');
    final Map<String, dynamic> answer;
    try {
      answer = await first;
    } on TimeoutException {
      throw ShareFilesException(
          _signInSeen ? GraphProblem.linkNotPublic : GraphProblem.linkNotOpenable,
          step: 'listing: no answer from the page');
    }
    if (answer['k'] != 'list') {
      final why = '${answer['why']}'.replaceAll(RegExp(r'[^A-Za-z0-9 _.:-]'), '');
      final refused = _signInSeen || why == 'refused';
      throw ShareFilesException(
          refused ? GraphProblem.linkNotPublic : GraphProblem.linkNotOpenable,
          step: refused
              ? 'microsoft check: the guest session was refused'
              : 'listing: ${why.length > 60 ? why.substring(0, 60) : why}');
    }
    return _readListing(answer);
  }

  /// The address can change before the page has loaded. Wait until the
  /// notebook page is really the document, with the message channel in it.
  Future<void> _waitForPageReady(Webview view) async {
    final end = DateTime.now().add(listTimeout);
    while (DateTime.now().isBefore(end)) {
      try {
        final r = await view.evaluateJavaScript(
            "(typeof window.desktopWebview === 'object' && "
            "location.pathname.toLowerCase().endsWith('/doc.aspx')) ? 'ready' : 'no'");
        if (r == 'ready') return;
      } on Object {
        // the page is between documents
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    throw ShareFilesException(
        _signInSeen ? GraphProblem.linkNotPublic : GraphProblem.linkNotOpenable,
        step: 'opening: the notebook page never finished loading');
  }

  /// Only the host of the page the window was on, for the Details line.
  String _lastHost(Webview v) {
    final h = Uri.tryParse(v.navigationState.value.url ?? '')?.host ?? '';
    return isAllowedPublicLinkHost(h) ? h.split('.').skip(1).join('.') : 'other';
  }

  Future<String> _waitForDocument(Webview view) async {
    final done = Completer<String>();
    void check() {
      final url = view.navigationState.value.url;
      if (url == null) return;
      final u = Uri.tryParse(url);
      if (u == null) return;
      final sd = u.queryParameters['sourcedoc'];
      if (u.path.toLowerCase().endsWith('/doc.aspx') &&
          sd != null &&
          !done.isCompleted) {
        done.complete(sd);
      }
    }

    view.navigationState.addListener(check);
    check();
    try {
      return await done.future.timeout(listTimeout);
    } on TimeoutException {
      throw ShareFilesException(
          _signInSeen ? GraphProblem.linkNotPublic : GraphProblem.linkNotOpenable,
          step: _signInSeen
              ? 'microsoft check: sent to a sign-in page'
              : 'opening: never reached the notebook page, last page '
                  '${_lastHost(view)}');
    } finally {
      view.navigationState.removeListener(check);
    }
  }

  PublicNotebook _readListing(Map<String, dynamic> a) {
    final files = <ShareFile>[];
    var total = 0;
    for (final f in (a['files'] as List? ?? const [])) {
      if (f is! Map) continue;
      final path = f['path'];
      final size = f['size'];
      if (path is! String || size is! num) continue;
      if (!path.toLowerCase().endsWith('.one')) continue;
      final parts = path.split('/');
      if (parts.any((s) => safeShareName(s) == null)) continue;
      if (size < 0 || size > kShareMaxFileBytes) continue;
      total += size.toInt();
      if (files.length >= kShareMaxFiles || total > kShareMaxTotalBytes) break;
      files.add(ShareFile(path: path, size: size.toInt(), downloadUrl: ''));
    }
    if (files.isEmpty) {
      throw ShareFilesException(GraphProblem.readFailed,
          step: 'listing: no OneNote section files in the notebook');
    }
    final hidden = a['hidden'];
    return PublicNotebook(
      files: files,
      name: safeShareName((a['name'] as String?) ?? '') ?? 'OneNote',
      hiddenItems: hidden is int && hidden > 0 ? hidden : 0,
    );
  }

  @override
  Future<void> download(PublicNotebook nb, Directory into,
      {void Function(int done, int total)? onProgress}) async {
    final view = _view;
    if (view == null) {
      throw ShareFilesException(GraphProblem.readFailed,
          step: 'downloading: window closed');
    }
    // The page lists files in its own order, which is the order of [nb.files]
    // as long as skipped entries are accounted for: ask by path instead.
    final order = await view.evaluateJavaScript(
        'JSON.stringify(window.__onote.files.map(f => f.path))');
    final pageOrder = jsonDecode(order as String) as List;
    var done = 0;
    onProgress?.call(0, nb.files.length);
    for (final f in nb.files) {
      final index = pageOrder.indexOf(f.path);
      if (index < 0) {
        throw ShareFilesException(GraphProblem.readFailed,
            step: 'downloading: file not in the page list');
      }
      final dest = File(p.joinAll([into.path, ...f.path.split('/')]));
      dest.parent.createSync(recursive: true);
      final tag = '${DateTime.now().microsecondsSinceEpoch}-$index';
      final out = dest.openSync(mode: FileMode.write);
      var written = 0;
      var parts = -1;
      var seen = 0;
      final finished = Completer<void>();
      final sub = _messages.stream.listen((m) {
        if (m['tag'] != tag) return;
        if (m['k'] == 'chunk') {
          final d = m['d'];
          if (d is! String) return;
          final bytes = base64Decode(d);
          written += bytes.length;
          if (written > f.size + 1024) {
            if (!finished.isCompleted) {
              finished.completeError(ShareFilesException(GraphProblem.readFailed,
                  step: 'downloading: file ${index + 1} larger than listed'));
            }
            return;
          }
          out.writeFromSync(bytes);
          seen++;
        } else if (m['k'] == 'done') {
          parts = (m['parts'] as num?)?.toInt() ?? -1;
        } else if (m['k'] == 'error') {
          final why = '${m['why']}'.replaceAll(RegExp(r'[^A-Za-z0-9 _.:-]'), '');
          if (!finished.isCompleted) {
            finished.completeError(ShareFilesException(GraphProblem.readFailed,
                step: 'downloading: file ${index + 1} of ${nb.files.length}: '
                    '${why.length > 60 ? why.substring(0, 60) : why}'));
          }
        }
        if (parts >= 0 && seen == parts && !finished.isCompleted) {
          finished.complete();
        }
      });
      try {
        await view.evaluateJavaScript(
            'window.__onote.get($index, ${jsonEncode(tag)}); null;');
        await finished.future.timeout(const Duration(minutes: 10));
        if (written != f.size) {
          throw ShareFilesException(GraphProblem.readFailed,
              step: 'downloading: file ${index + 1} came back '
                  '$written of ${f.size} bytes');
        }
      } on TimeoutException {
        throw ShareFilesException(GraphProblem.unreachable,
            step: 'downloading: file ${index + 1} timed out');
      } finally {
        await sub.cancel();
        out.closeSync();
      }
      onProgress?.call(++done, nb.files.length);
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    final view = _view;
    _view = null;
    try {
      await view?.close();
      await view?.onClose.timeout(const Duration(seconds: 5));
    } on Object {
      // closing is best effort
    }
    try {
      // macOS and Linux keep the private data in the engine: wipe it.
      if (view != null && !Platform.isWindows) await WebviewWindow.clearAll();
    } on Object {
      // best effort
    }
    try {
      _profile?.deleteSync(recursive: true);
    } on Object {
      // best effort; it is in the system temporary folder
    }
    await _messages.close();
  }
}
