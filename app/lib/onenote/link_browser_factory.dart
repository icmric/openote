// The hidden browser where the platform has one, a refusal where it has not.
export 'link_browser_none.dart'
    if (dart.library.ffi) 'link_browser_webview.dart' show newPublicLinkSession;
