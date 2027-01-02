/// What [ServerClient] needs from the platform to talk to a server: one HTTP
/// call, and (where the platform has them) a live socket. The desktop and
/// Android builds use `dart:io` (`server_http_native.dart`); a browser has no
/// `dart:io`, so it uses `fetch` (`server_http_web.dart`) and has no raw
/// socket, which is why the web viewer follows a notebook by polling.
library;

import 'dart:typed_data';

import 'server_client.dart' show LiveChannel;

/// One answer: the status, a few headers (lower-cased names), the body.
typedef HttpAnswer = ({
  int status,
  Map<String, String> headers,
  Uint8List body
});

abstract interface class ServerHttp {
  /// The name this device gives the server (`windows`, `macos`, `linux`,
  /// `android`, `ios`, `web`).
  String get platform;

  /// True when a live WebSocket can be opened; false means follow a notebook
  /// by polling (`/since` and `/wait`, spec 15 §6.6).
  bool get hasSockets;

  /// Sends one request and reads the whole answer. Throws on a network
  /// failure or when [timeout] passes; never follows a redirect.
  Future<HttpAnswer> send(
    String method,
    Uri url,
    Map<String, String> headers,
    List<int> body,
    Duration timeout,
  );

  /// Opens the live socket. Only called when [hasSockets].
  Future<LiveChannel> openLive(
      Uri url, List<String> protocols, Map<String, String> headers);

  void close();
}

/// What a platform with a disk adds: an answer that is written to a file as it
/// arrives instead of being held in memory. Used for a file that may be larger
/// than anything else a server sends. A platform without one (the browser)
/// does not implement it, and the caller reads the answer into memory.
abstract interface class ServerHttpDownloads {
  /// Sends one request. An answer with status 200 is written to [toPath] and
  /// the returned body is empty; any other answer comes back whole, like
  /// [ServerHttp.send], and nothing is written. The answer is cut off, and
  /// [toPath] removed, when it is longer than the server said it would be, or
  /// longer than [most] when it did not say. Throws [ServerProblem]
  /// `bad_answer` for that.
  Future<HttpAnswer> download(String method, Uri url,
      Map<String, String> headers, Duration timeout, String toPath, int most);
}
