/// Passkeys, as the web page that manages a server uses them (docs/server/31).
/// The browser has them; this is what the rest of the app asks it for, so the
/// page can be tested without one.
library;

abstract interface class Passkeys {
  /// Whether the browser would ask right now. Some do so only just after a
  /// press.
  bool get ready;

  /// Asks for a passkey, checked with a fingerprint, face or PIN, to sign
  /// [challenge]; one of [ids], or with none named any saved for this server.
  /// Answers `id`, `authData`, `clientData` and `signature`.
  /// Throws [PasskeyNotUsed] when the person cancels or has none.
  Future<Map<String, String>> use(String challenge, List<String> ids);

  /// Makes one from what the server's `me/passkeys/start` gave. Answers
  /// `authData`, `clientData` and `publicKey`.
  Future<Map<String, String>> make(Map<String, dynamic> start);
}

class PasskeyNotUsed implements Exception {}

/// This device already has a passkey for the server.
class PasskeyKnown extends PasskeyNotUsed {}

/// The header that carries a passkey's word for one change.
Map<String, String> passkeyHeader(Map<String, String> a) => {
      'Openote-Passkey':
          [a['id'], a['authData'], a['clientData'], a['signature']].join('.')
    };
