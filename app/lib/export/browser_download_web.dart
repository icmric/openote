/// The web half of [browserDownload]: hands the bytes to the browser as a
/// download, the way any page saves a file (#49). The browser asks where, or
/// uses the person's Downloads folder, as they have set it.
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<bool> browserDownload(String name, Uint8List bytes, String mime) async {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url = web.URL.createObjectURL(blob);
  try {
    final a = web.HTMLAnchorElement()
      ..href = url
      ..download = name;
    web.document.body!.append(a);
    a.click();
    a.remove();
  } finally {
    // After the click has been handled.
    Future<void>.delayed(const Duration(seconds: 30))
        .then((_) => web.URL.revokeObjectURL(url));
  }
  return true;
}
