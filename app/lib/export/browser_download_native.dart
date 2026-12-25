/// The native half of [browserDownload]: there is no browser, so nothing is
/// downloaded and the caller writes a file as it always did.
library;

import 'dart:typed_data';

Future<bool> browserDownload(String name, Uint8List bytes, String mime) async =>
    false;
