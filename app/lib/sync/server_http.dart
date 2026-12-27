/// The platform half of [ServerClient]'s plumbing: `createServerHttp()` is
/// `dart:io` on every build that has it, and the browser's `fetch` in a web
/// build. See `server_http_types.dart`.
library;

export 'server_http_types.dart';
export 'server_http_native.dart'
    if (dart.library.js_interop) 'server_http_web.dart';
