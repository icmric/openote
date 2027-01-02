/// **The hidden browser window behind a pasted OneNote link.**
///
/// Only compiled where `dart:ffi` exists (see `link_browser_factory.dart`), so
/// the web viewer never meets the desktop plugin. The rules are in
/// `link_browser.dart`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;

import 'graph_problem.dart';
import 'link_browser.dart';
import 'share_files.dart';

PublicLinkSession newPublicLinkSession() => WebviewPublicLink();

/// The part that runs inside the page. It lists with the guest session
/// (same-origin `_api/v2.0`), keeps the download addresses in the page, and
/// sends every answer back as one JSON message named `onote`.
///
/// The answers are not pushed: WebView2 never delivers a message from the
/// notebook page (Doc.aspx) to the window's host, though every other page
/// does. So on every system the page keeps the answers in a queue and Openote
/// collects them with `drain()`, a few chunks at a time, so a big file is
/// never queued whole. One way for all three engines, and the one that was
/// proved on a real notebook.
const String _pageScript = r'''
(function () {
  if (window.__onote) return;
  const O = window.__onote = { files: [], q: [], curs: [], gots: {}, pull: !!window.__onotePull };
  const send = (o) => {
    if (O.pull) O.q.push(o);
    else window.desktopWebview.postMessage('onote', JSON.stringify(o));
  };
  const step = 524288;
  const chunk = (c) => {
    const part = c.buf.subarray(c.at, c.at + step);
    let s = '';
    for (let j = 0; j < part.length; j += 8192) s += String.fromCharCode.apply(null, part.subarray(j, j + 8192));
    c.at += step;
    return { k: 'chunk', tag: c.tag, i: c.n++, d: btoa(s) };
  };
  O.drain = () => {
    const out = O.q.splice(0);
    for (const tag of Object.keys(O.gots)) {
      const g = O.gots[tag];
      if (g.got !== g.sent) { g.sent = g.got; out.push({ k: 'fetch', tag: tag, got: g.got }); }
    }
    // Files come in side by side but go over to the app one at a time.
    const c = O.curs[0];
    if (c) {
      for (let k = 0; k < 8 && c.at < c.buf.length; k++) out.push(chunk(c));
      if (c.at >= c.buf.length) { out.push({ k: 'done', tag: c.tag, parts: c.n, bytes: c.buf.length }); O.curs.shift(); }
    }
    return JSON.stringify(out);
  };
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
      let buf;
      if (r.body && r.body.getReader && f.size > 0) {
        // Read it as it arrives, into one buffer of the listed size, so the
        // window can say how far it has got and holds the file only once.
        buf = new Uint8Array(f.size);
        const reader = r.body.getReader();
        let got = 0;
        for (;;) {
          const { done, value } = await reader.read();
          if (done) break;
          if (got + value.length > buf.length) throw new Error('size');
          buf.set(value, got);
          got += value.length;
          O.gots[tag] = { got: got, sent: -1 };
        }
        if (got !== buf.length) buf = buf.subarray(0, got);
      } else {
        buf = new Uint8Array(await r.arrayBuffer());
      }
      const c = { tag: tag, buf: buf, at: 0, n: 0 };
      delete O.gots[tag];
      if (O.pull) { O.curs.push(c); return; }
      while (c.at < buf.length) send(chunk(c));
      send({ k: 'done', tag: tag, parts: c.n, bytes: buf.length });
    } catch (e) { delete O.gots[tag]; send({ k: 'error', tag: tag, why: String(e && e.message || e) }); }
  };
})();
''';

/// The real thing: a hidden browser window.
/// Linux names the package to install; the other systems have it built in or
/// fail for reasons the person cannot fix by installing.
final GraphProblem _noBrowser = Platform.isLinux
    ? GraphProblem.noBrowserLinux
    : GraphProblem.noBrowserComponent;

class WebviewPublicLink implements PublicLinkSession {
  WebviewPublicLink({this.listTimeout = const Duration(seconds: 90)});

  final Duration listTimeout;
  Webview? _view;
  Directory? _profile;
  bool _signInSeen = false;
  final _messages = StreamController<Map<String, dynamic>>.broadcast();
  bool _closed = false;
  bool _pulling = false;
  final _clock = Stopwatch()..start();

  /// When the first three steps (opening, waiting, listing) must be done by:
  /// one limit for all of them, not one per step.
  late DateTime _end = DateTime.now().add(listTimeout);
  Duration _left() {
    final d = _end.difference(DateTime.now());
    return d < const Duration(seconds: 5) ? const Duration(seconds: 5) : d;
  }

  /// Whether the window got as far as any Microsoft page at all. If it never
  /// did, the step is stuck (nothing answered), not a link Microsoft refused.
  bool _reachedMicrosoft = false;
  GraphProblem get _stuckOrRefused => _signInSeen
      ? GraphProblem.linkNotPublic
      : _reachedMicrosoft
          ? GraphProblem.linkNotOpenable
          : GraphProblem.linkStalled;

  /// What the window did, for the Details line when something stops: the
  /// seconds each step happened at and the kind of address each page was on,
  /// never the address itself (it carries the organisation's name).
  final _trace = <String>[];
  void _note(String what) {
    if (_trace.length < 14) _trace.add('${_clock.elapsed.inSeconds}s $what');
  }

  String _why(String what) => '$what [${_trace.join(', ')}]';

  /// The kind of address, which says enough and names no one.
  String _kind(String host) {
    final h = host.toLowerCase();
    if (h == '1drv.ms') return '1drv.ms';
    if (h.endsWith('.sharepoint.com')) return 'sharepoint';
    if (h == 'onedrive.live.com' || h.endsWith('1drv.com')) return 'onedrive';
    if (isSignInHost(h)) return 'sign-in';
    final parts = h.split('.');
    return parts.length >= 2 ? parts.sublist(parts.length - 2).join('.') : h;
  }

  @override
  Future<PublicNotebook> open(Uri link,
      {PublicLinkStageCallback? onStage}) async {
    _end = DateTime.now().add(listTimeout);
    onStage?.call(PublicLinkStage.opening);
    if (!publicLinkBrowserSupported ||
        !(await WebviewWindow.isWebviewAvailable())) {
      throw ShareFilesException(_noBrowser,
          // stays-english: technical detail, under Details (advanced)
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
      throw ShareFilesException(_noBrowser,
          // stays-english: technical detail, under Details (advanced)
          step: 'opening: window ${e.runtimeType}');
    }
    _view = view;
    // stays-english: technical detail, under Details (advanced)
    _note('window ready');
    await view.setOnUrlRequestCallback((url) {
      final u = Uri.tryParse(url);
      if (u != null && u.scheme == 'http' && isAllowedPublicLinkUri(u)) {
        // stays-english: technical detail, under Details (advanced)
        _note('to test address');
        return true;
      }
      if (u == null || u.scheme != 'https') {
        // stays-english: technical detail, under Details (advanced)
        _note('blocked ${u?.scheme ?? 'unreadable'}');
        return u?.scheme == 'about';
      }
      if (isSignInHost(u.host)) {
        _signInSeen = true;
        // stays-english: technical detail, under Details (advanced)
        _note('sign-in page refused');
        return false;
      }
      final ok = isAllowedPublicLinkHost(u.host);
      // stays-english: technical detail, under Details (advanced)
      _note('${ok ? 'to' : 'blocked'} ${_kind(u.host)}');
      return ok;
    });
    view.addJavaScriptMessageHandler('onote', (m) {
      // Only Microsoft's own pages may speak to us.
      final host = m.url?.host ?? Uri.tryParse(m.origin)?.host ?? '';
      if (!isAllowedPublicLinkHost(host) &&
          !isAllowedPublicLinkUri(Uri(scheme: 'http', host: host))) {
        return;
      }
      final d = m.data;
      if (d is! String || d.length > 2 * 1024 * 1024) return;
      try {
        final j = jsonDecode(d);
        if (j is Map<String, dynamic>) _messages.add(j);
      } on Object {
        // ignore anything that is not ours
      }
    });
    onStage?.call(PublicLinkStage.waiting);
    await view.launch(link.toString());
    // stays-english: technical detail, under Details (advanced)
    _note('launched');
    // Wait for the document page that carries the notebook's address.
    final sourcedoc = await _waitForDocument(view);
    // stays-english: technical detail, under Details (advanced)
    _note('notebook page');
    await _waitForPageReady(view);
    // stays-english: technical detail, under Details (advanced)
    _note('page ready');
    onStage?.call(PublicLinkStage.listing);
    final first = _messages.stream
        .firstWhere((m) => m['k'] == 'list' || m['k'] == 'error')
        .timeout(_left());
    _startPull(view);
    await view.evaluateJavaScript(
        '$_script\nwindow.__onote.list(${jsonEncode(sourcedoc)}); null;');
    final Map<String, dynamic> answer;
    try {
      answer = await first;
    } on TimeoutException {
      throw ShareFilesException(_stuckOrRefused,
          // stays-english: technical detail, under Details (advanced)
          step: _why('listing: no answer from the page'));
    }
    if (answer['k'] != 'list') {
      final why =
          '${answer['why']}'.replaceAll(RegExp(r'[^A-Za-z0-9 _.:-]'), '');
      final refused = _signInSeen || why == 'refused';
      throw ShareFilesException(
          refused ? GraphProblem.linkNotPublic : GraphProblem.linkNotOpenable,
          // stays-english: technical detail, under Details (advanced)
          step: refused
              // stays-english: technical detail, under Details (advanced)
              ? _why('microsoft check: the guest session was refused')
              // stays-english: technical detail, under Details (advanced)
              : _why(
                  'listing: ${why.length > 60 ? why.substring(0, 60) : why}'));
    }
    return _readListing(answer);
  }

  /// Collects what the page has queued (see [_pageScript]). Only a Microsoft
  /// page on the address the window is on is read.
  ///
  /// It asks again at once while answers are coming, and rests a moment only
  /// when there was nothing: a fixed pause between asks was most of the time
  /// a big notebook took.
  void _startPull(Webview view) {
    if (_pulling) return;
    _pulling = true;
    unawaited(() async {
      while (!_closed) {
        var got = false;
        try {
          final u = Uri.tryParse(view.navigationState.value.url ?? '');
          if (u != null && isAllowedPublicLinkUri(u)) {
            final r = await view.evaluateJavaScript(
                // stays-english: script for the page, not text for the reader
                "(window.__onote && window.__onote.drain) ? window.__onote.drain() : '[]'");
            // A reply this big never happens (8 chunks of half a megabyte,
            // as text); one that does is refused out loud, not dropped.
            if (!_closed && r is String) {
              if (r.length > 24 * 1024 * 1024) {
                _messages.add({
                  'k': 'error',
                  // stays-english: technical detail, under Details (advanced)
                  'why': 'reply too big',
                });
              } else {
                final list = jsonDecode(r);
                if (list is List && list.isNotEmpty) {
                  got = true;
                  for (final j in list) {
                    if (j is Map<String, dynamic>) _messages.add(j);
                  }
                }
              }
            }
          }
        } on Object {
          // the page is between documents
        }
        await Future<void>.delayed(
            got ? Duration.zero : const Duration(milliseconds: 60));
      }
    }());
  }

  /// The script, with the Windows setting in front of it.
  String get _script =>
      // stays-english: script for the page, not text for the reader
      'window.__onotePull = true;\n$_pageScript';

  /// The address can change before the page has loaded. Wait until the
  /// notebook page is really the document, with the message channel in it.
  Future<void> _waitForPageReady(Webview view) async {
    final end = _end;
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
    throw ShareFilesException(_stuckOrRefused,
        // stays-english: technical detail, under Details (advanced)
        step: _why('opening: the notebook page never finished loading'));
  }

  /// Only the host of the page the window was on, for the Details line.
  String _lastHost(Webview v) {
    final h = Uri.tryParse(v.navigationState.value.url ?? '')?.host ?? '';
    return h.isEmpty ? 'none' : _kind(h);
  }

  Future<String> _waitForDocument(Webview view) async {
    final done = Completer<String>();
    var lastHost = '';
    void check() {
      final url = view.navigationState.value.url;
      if (url == null) return;
      final u = Uri.tryParse(url);
      if (u == null) return;
      if (u.host != lastHost) {
        lastHost = u.host;
        // stays-english: technical detail, under Details (advanced)
        _note('page on ${_kind(u.host)}');
        if (isAllowedPublicLinkHost(u.host)) _reachedMicrosoft = true;
      }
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
      return await done.future.timeout(_left());
    } on TimeoutException {
      throw ShareFilesException(_stuckOrRefused,
          // stays-english: technical detail, under Details (advanced)
          step: _signInSeen
              // stays-english: technical detail, under Details (advanced)
              ? _why('microsoft check: sent to a sign-in page')
              // stays-english: technical detail, under Details (advanced)
              : _why('opening: never reached the notebook page, last page '
                  // stays-english: technical detail, under Details (advanced)
                  '${_lastHost(view)}'));
    } finally {
      view.navigationState.removeListener(check);
    }
  }

  PublicNotebook _readListing(Map<String, dynamic> a) {
    final files = <ShareFile>[];
    final tocs = <ShareFile>[];
    var total = 0;
    for (final f in (a['files'] as List? ?? const [])) {
      if (f is! Map) continue;
      final path = f['path'];
      final size = f['size'];
      if (path is! String || size is! num) continue;
      final lower = path.toLowerCase();
      final isToc = lower.endsWith('/open notebook.onetoc2') ||
          lower == 'open notebook.onetoc2';
      if (!lower.endsWith('.one') && !isToc) continue;
      final parts = path.split('/');
      if (parts.any((s) => safeShareName(s) == null)) continue;
      // OneNote keeps the pages a person deleted in a folder of its own. They
      // are not part of the notebook.
      if (isOneNoteBin(parts.first)) continue;
      if (isToc) {
        if (size >= 0 && size <= 1024 * 1024 && tocs.length < 200) {
          tocs.add(ShareFile(path: path, size: size.toInt(), downloadUrl: ''));
        }
        continue;
      }
      if (size < 0 || size > kShareMaxFileBytes) continue;
      total += size.toInt();
      if (files.length >= kShareMaxFiles || total > kShareMaxTotalBytes) break;
      files.add(ShareFile(path: path, size: size.toInt(), downloadUrl: ''));
    }
    if (files.isEmpty) {
      throw ShareFilesException(GraphProblem.readFailed,
          // stays-english: technical detail, under Details (advanced)
          step: 'listing: no OneNote section files in the notebook');
    }
    final hidden = a['hidden'];
    return PublicNotebook(
      files: files,
      tocs: tocs,
      name: safeShareName((a['name'] as String?) ?? '') ?? 'OneNote',
      hiddenItems: hidden is int && hidden > 0 ? hidden : 0,
    );
  }

  @override
  Future<void> download(PublicNotebook nb, Directory into,
      {void Function(int done, int total)? onProgress,
      void Function(ShareFile file, File saved)? onFile,
      void Function(int bytes)? onBytes}) async {
    final view = _view;
    if (view == null) {
      throw ShareFilesException(GraphProblem.readFailed,
          // stays-english: technical detail, under Details (advanced)
          step: 'downloading: window closed');
    }
    // The page lists files in its own order, which is the order of [nb.files]
    // as long as skipped entries are accounted for: ask by path instead.
    final order = await view.evaluateJavaScript(
        'JSON.stringify(window.__onote.files.map(f => f.path))');
    final pageOrder = jsonDecode(order as String) as List;
    var done = 0;
    var bytesDone = 0;
    // What each file in flight has so far, by tag.
    final inFlight = <String, int>{};
    var lastMove = DateTime.now();
    void tell() => onBytes
        ?.call(bytesDone + inFlight.values.fold<int>(0, (a, b) => a + b));
    onProgress?.call(0, nb.files.length);

    Future<void> one(ShareFile f, bool isToc) async {
      final index = pageOrder.indexOf(f.path);
      if (index < 0) {
        throw ShareFilesException(GraphProblem.readFailed,
            // stays-english: technical detail, under Details (advanced)
            step: 'downloading: file not in the page list');
      }
      final dest = File(p.joinAll([into.path, ...f.path.split('/')]));
      dest.parent.createSync(recursive: true);
      final tag = '${DateTime.now().microsecondsSinceEpoch}-$index';
      final out = dest.openSync(mode: FileMode.write);
      var written = 0;
      var parts = -1;
      var seen = 0;
      var fetched = 0;
      final finished = Completer<void>();
      final started = Stopwatch()..start();
      inFlight[tag] = 0;
      // A file that stops coming is a stop, said soon, not a ten minute wait.
      // Any file moving counts: they come in side by side.
      final watch = Timer.periodic(const Duration(seconds: 5), (_) {
        if (finished.isCompleted) return;
        if (DateTime.now().difference(lastMove) > kLinkStallLimit) {
          finished.completeError(ShareFilesException(GraphProblem.linkStalled,
              // stays-english: technical detail, under Details (advanced)
              step: 'downloading: file ${index + 1} of ${nb.files.length} '
                  // stays-english: technical detail, under Details (advanced)
                  'stopped after $written of ${f.size} bytes'));
        }
      });
      final sub = _messages.stream.listen((m) {
        if (m['tag'] != tag) return;
        if (m['k'] == 'fetch') {
          // Bytes still coming in from Microsoft: that is movement.
          lastMove = DateTime.now();
          final got = (m['got'] as num?)?.toInt() ?? 0;
          if (got > fetched) fetched = got;
          inFlight[tag] = fetched > written ? fetched : written;
          tell();
          return;
        }
        if (m['k'] == 'chunk') {
          final d = m['d'];
          if (d is! String) return;
          final bytes = base64Decode(d);
          written += bytes.length;
          if (written > f.size + 1024) {
            if (!finished.isCompleted) {
              finished.completeError(ShareFilesException(
                  GraphProblem.readFailed,
                  // stays-english: technical detail, under Details (advanced)
                  step: 'downloading: file ${index + 1} larger than listed'));
            }
            return;
          }
          out.writeFromSync(bytes);
          seen++;
          lastMove = DateTime.now();
          inFlight[tag] = fetched > written ? fetched : written;
          tell();
        } else if (m['k'] == 'done') {
          parts = (m['parts'] as num?)?.toInt() ?? -1;
        } else if (m['k'] == 'error') {
          final why =
              '${m['why']}'.replaceAll(RegExp(r'[^A-Za-z0-9 _.:-]'), '');
          if (!finished.isCompleted) {
            finished.completeError(ShareFilesException(GraphProblem.readFailed,
                // stays-english: technical detail, under Details (advanced)
                step: 'downloading: file ${index + 1} of ${nb.files.length}: '
                    // stays-english: technical detail, under Details (advanced)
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
        await finished.future;
        if (written != f.size) {
          throw ShareFilesException(GraphProblem.readFailed,
              // stays-english: technical detail, under Details (advanced)
              step: 'downloading: file ${index + 1} came back '
                  // stays-english: technical detail, under Details (advanced)
                  '$written of ${f.size} bytes');
        }
      } finally {
        watch.cancel();
        await sub.cancel();
        out.closeSync();
        inFlight.remove(tag);
      }
      bytesDone += written;
      tell();
      // Sizes and times only: where a slow import spends its time. No names.
      // stays-english: technical detail for the log
      debugPrint('[openote/import] file ${index + 1}: ${written ~/ 1024} KB '
          // stays-english: technical detail for the log
          'in ${started.elapsedMilliseconds} ms');
      if (isToc) return;
      onFile?.call(f, dest);
      onProgress?.call(++done, nb.files.length);
    }

    // The small contents files first, then the big sections first, so the
    // slowest ones start at once and the last ones to finish are small.
    final queue = <(ShareFile, bool)>[
      for (final f in nb.tocs) (f, true),
      for (final f in ([...nb.files]..sort((a, b) => b.size.compareTo(a.size))))
        (f, false),
    ];
    var next = 0;
    Object? failure;
    Future<void> worker() async {
      while (failure == null && next < queue.length) {
        final (f, isToc) = queue[next++];
        try {
          await one(f, isToc);
        } on Object catch (e) {
          failure ??= e;
        }
      }
    }

    await Future.wait([for (var i = 0; i < kLinkParallel; i++) worker()]);
    if (failure != null) throw failure!;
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
