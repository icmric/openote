/// **A OneNote share link, read before anything is sent anywhere.**
///
/// The person pastes a link. Openote works out which kind it is so it can pick
/// the route (see `docs/planning/onenote-share-link.md`), and refuses anything
/// that is not plainly a Microsoft address before a token ever goes near it.
///
/// A share link is a **credential** for read access to someone's notebook, so
/// nothing here logs it, stores it or puts it in an error message.
library;

import 'dart:convert';

/// Which kind of Microsoft account owns the notebook.
enum ShareLinkKind {
  /// OneDrive for a personal account: `1drv.ms`, `onedrive.live.com`.
  personal,

  /// Microsoft 365 for work or school: `<name>.sharepoint.com`.
  workOrSchool,
}

/// A link that passed the checks.
class ParsedShareLink {
  const ParsedShareLink(this.url, this.kind);

  /// Always `https`, no user info, no port, no fragment.
  final Uri url;
  final ShareLinkKind kind;
}

/// Read what was pasted. Null when it is not a link Openote will use.
///
/// Accepts the plain address and the `onenote:` form OneNote itself copies.
/// The host must be exactly a Microsoft one: a look-alike such as
/// `sharepoint.com.example.org` or `evil-1drv.ms` is refused.
ParsedShareLink? parseShareLink(String pasted) {
  var text = pasted.trim();
  if (text.length > 2048) return null;
  if (text.toLowerCase().startsWith('onenote:')) {
    text = text.substring('onenote:'.length);
  }
  final uri = Uri.tryParse(text);
  if (uri == null || uri.scheme.toLowerCase() != 'https') return null;
  if (uri.userInfo.isNotEmpty) return null;
  if (uri.hasPort && uri.port != 443) return null;
  final host = uri.host.toLowerCase();
  final ShareLinkKind kind;
  if (host == '1drv.ms' || host == 'onedrive.live.com') {
    kind = ShareLinkKind.personal;
  } else if (host.endsWith('.sharepoint.com') &&
      host.length > '.sharepoint.com'.length) {
    kind = ShareLinkKind.workOrSchool;
  } else {
    return null;
  }
  return ParsedShareLink(uri.removeFragment().replace(port: null), kind);
}

/// The form Graph's `/shares/{id}` takes: `u!` and the unpadded base64url of
/// the address (Microsoft's documented encoding).
String encodeShareUrl(Uri url) {
  final b64 = base64Url.encode(utf8.encode(url.toString())).replaceAll('=', '');
  return 'u!$b64';
}
