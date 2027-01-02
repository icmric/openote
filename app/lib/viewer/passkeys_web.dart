/// The browser's passkeys (WebAuthn), for the web page that manages a server.
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../sync/passkeys.dart';
import '../core/bytes.dart' show b64url, unb64url;

class WebPasskeys implements Passkeys {
  /// Null where the browser has none: an old browser, or a page that was not
  /// loaded over https.
  static WebPasskeys? here() => web.window.isSecureContext &&
          web.window.has('PublicKeyCredential') &&
          // A passkey belongs to a name, never to a bare address.
          !RegExp(r'^[\d.]+$|:').hasMatch(web.window.location.hostname)
      ? WebPasskeys()
      : null;

  static JSArrayBuffer _in(String s) =>
      Uint8List.fromList(unb64url(s)).buffer.toJS;
  static String _out(JSArrayBuffer b) => b64url(b.toDart.asUint8List());

  static JSObject _named(String id) => JSObject()
    ..['type'] = 'public-key'.toJS
    ..['id'] = _in(id);

  /// The browser says no the same way for cancelled, timed out and none here.
  Future<web.PublicKeyCredential> _asked(
      JSPromise<web.Credential?> Function() ask) async {
    final web.Credential? c;
    try {
      c = await ask().toDart;
    } on Object {
      throw PasskeyNotUsed();
    }
    if (c == null) throw PasskeyNotUsed();
    return c as web.PublicKeyCredential;
  }

  @override
  Future<Map<String, String>> use(String challenge, List<String> ids) async {
    final key = JSObject()
      ..['challenge'] = _in(challenge)
      ..['timeout'] = 60000.toJS
      ..['userVerification'] = 'required'.toJS
      ..['allowCredentials'] = [for (final i in ids) _named(i)].toJS;
    final c = await _asked(() => web.window.navigator.credentials.get(
        (JSObject()..['publicKey'] = key) as web.CredentialRequestOptions));
    final r = c.response as web.AuthenticatorAssertionResponse;
    return {
      'id': _out(c.rawId),
      'authData': _out(r.authenticatorData),
      'clientData': _out(r.clientDataJSON),
      'signature': _out(r.signature),
    };
  }

  @override
  Future<Map<String, String>> make(Map<String, dynamic> start) async {
    final user = start['user'] as Map;
    final rp = start['rp'] as Map;
    final key = JSObject()
      ..['challenge'] = _in(start['challenge'] as String)
      ..['timeout'] = 60000.toJS
      ..['rp'] = {'id': rp['id'], 'name': rp['name']}.jsify()
      ..['user'] = (JSObject()
        ..['id'] = _in(user['id'] as String)
        ..['name'] = '${user['name']}'.toJS
        ..['displayName'] = '${user['displayName']}'.toJS)
      // ES256, and RS256 for older Windows devices.
      ..['pubKeyCredParams'] = [
        {'type': 'public-key', 'alg': -7},
        {'type': 'public-key', 'alg': -257},
      ].jsify()
      ..['attestation'] = 'none'.toJS
      ..['excludeCredentials'] =
          [for (final i in start['exclude'] as List) _named('$i')].toJS
      // Kept with the address, so it can sign in with nothing typed.
      ..['authenticatorSelection'] = {
        'residentKey': 'required',
        'requireResidentKey': true,
        'userVerification': 'required',
      }.jsify();
    final c = await _asked(() => web.window.navigator.credentials.create(
        (JSObject()..['publicKey'] = key) as web.CredentialCreationOptions));
    final r = c.response as web.AuthenticatorAttestationResponse;
    final spki = r.getPublicKey();
    if (spki == null) throw PasskeyNotUsed();
    return {
      'authData': _out(r.getAuthenticatorData()),
      'clientData': _out(r.clientDataJSON),
      'publicKey': _out(spki),
    };
  }
}
