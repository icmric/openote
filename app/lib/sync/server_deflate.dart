/// Raw DEFLATE for the batch codec: `dart:io` where there is one, the
/// `archive` package in a browser.
library;

export 'server_deflate_native.dart'
    if (dart.library.js_interop) 'server_deflate_web.dart';
