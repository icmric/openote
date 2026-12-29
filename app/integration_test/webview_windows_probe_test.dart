// Temporary: does the hidden browser window work on Windows the way the link import needs?
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('hidden browser window on this system', () async {
    final sw = Stopwatch()..start();
    void say(String s) => File('probe_steps.txt').writeAsStringSync('STEP ${sw.elapsedMilliseconds} ms: $s\n', mode: FileMode.append, flush: true);

    final server = await HttpServer.bind('127.0.0.1', 0);
    server.listen((req) {
      if (req.uri.path == '/data') {
        req.response
          ..headers.contentType = ContentType.json
          ..write('{"value":[1,2,3]}');
      } else {
        req.response
          ..headers.contentType = ContentType.html
          ..write('<html><body>hello</body></html>');
      }
      req.response.close();
    });
    final base = 'http://127.0.0.1:${server.port}';

    say('available: ${await WebviewWindow.isWebviewAvailable()}');
    final dir = Directory.systemTemp.createTempSync('onote_probe_');
    Webview view;
    try {
      view = await WebviewWindow.create(
        configuration: CreateConfiguration(
          openHidden: true,
          windows: WindowsWebviewOptions(
              userDataFolder: p.join(dir.path, 'profile'),
              denyCameraAndMicrophone: true),
        ),
      ).timeout(const Duration(seconds: 60));
    } on Object catch (e) {
      say('create FAILED: ${e.runtimeType} $e');
      rethrow;
    }
    say('created');

    final urls = <String>[];
    await view.setOnUrlRequestCallback((u) {
      urls.add(u.length > 60 ? u.substring(0, 60) : u);
      return true;
    });
    final got = Completer<String>();
    view.addJavaScriptMessageHandler('onote', (m) {
      say('message: data=${m.data} origin=${m.origin} url=${m.url}');
      if (!got.isCompleted) got.complete('${m.data}');
    });

    view.navigationState.addListener(() {
      say('navigation: ${Uri.tryParse(view.navigationState.value.url ?? '')?.host} '
          'loading=${view.navigationState.value.isLoading}');
    });
    await view.launch('$base/');
    say('launched');
    for (var i = 0; i < 40 && urls.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    say('url callback saw: $urls');
    await Future<void>.delayed(const Duration(seconds: 2));

    say('typeof bridge: ${await view.evaluateJavaScript("typeof window.desktopWebview")}');
    say('title/location: ${await view.evaluateJavaScript("location.href")}');
    say('fetch: ${await view.evaluateJavaScript("fetch('/data',{credentials:'include'}).then(r=>r.status).catch(e=>String(e))")}');
    await view.evaluateJavaScript(
        "window.desktopWebview.postMessage('onote', JSON.stringify({k:'hi'})); null;");
    try {
      say('message arrived: ${await got.future.timeout(const Duration(seconds: 10))}');
    } on TimeoutException {
      say('message did NOT arrive');
    }

    // A real https page on an allowed host: does it load, and what does the window report?
    urls.clear();
    await view.launch('https://1drv.ms/');
    await Future<void>.delayed(const Duration(seconds: 20));
    say('https callback saw: $urls');
    say('https location host: ${await view.evaluateJavaScript("location.host")}');
    say('https bridge: ${await view.evaluateJavaScript("typeof window.desktopWebview")}');

    await view.close();
    await server.close(force: true);
    try {
      dir.deleteSync(recursive: true);
    } on Object {
      // best effort
    }
    say('done');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
