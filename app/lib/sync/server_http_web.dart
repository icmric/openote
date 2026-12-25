import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'server_client.dart' show LiveChannel;
import 'server_http_types.dart';

ServerHttp createServerHttp() => _WebHttp();

/// The browser's own `fetch`. Cookies are never sent or kept (`credentials:
/// omit`): the session is a bearer token the page holds, so another site
/// cannot ride on it. The browser decides about TLS and the address.
class _WebHttp implements ServerHttp {
  @override
  String get platform => 'web';

  @override
  bool get hasSockets => false;

  @override
  Future<HttpAnswer> send(String method, Uri url, Map<String, String> headers,
      List<int> body, Duration timeout) async {
    final abort = web.AbortController();
    final h = web.Headers();
    for (final e in headers.entries) {
      h.append(e.key, e.value);
    }
    final init = web.RequestInit(
      method: method,
      headers: h,
      redirect: 'manual',
      cache: 'no-store',
      credentials: 'omit',
      signal: abort.signal,
    );
    if (body.isNotEmpty) init.body = Uint8List.fromList(body).toJS;
    final timer = Timer(timeout, () => abort.abort());
    try {
      final res = await web.window.fetch(url.toString().toJS, init).toDart;
      final buf = await res.arrayBuffer().toDart;
      final hs = <String, String>{};
      for (final k in const ['content-type', 'retry-after']) {
        final v = res.headers.get(k);
        if (v != null) hs[k] = v;
      }
      return (
        status: res.status,
        headers: hs,
        body: buf.toDart.asUint8List(),
      );
    } finally {
      timer.cancel();
    }
  }

  @override
  Future<LiveChannel> openLive(
          Uri url, List<String> protocols, Map<String, String> headers) =>
      throw UnsupportedError('a browser follows a notebook by polling');

  @override
  void close() {}
}
