/// Inflate untrusted bytes with a ceiling on the output.
///
/// A deflate stream can expand by about 1032 times, so a few megabytes can ask
/// for gigabytes. Anything that inflates bytes someone else sent (an ink blob,
/// an entry of a zip) goes through here with the most it may legitimately
/// hold; going past it throws a [FormatException] instead of growing.
///
/// Natively the limit is enforced while inflating, chunk by chunk. In the
/// browser demo the platform's inflate cannot be interrupted, so the limit is
/// checked after the fact there.
library;

export 'limited_inflate_native.dart'
    if (dart.library.js_interop) 'limited_inflate_web.dart';
