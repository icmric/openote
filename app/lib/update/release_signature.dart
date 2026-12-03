/// Release signatures (#89). The updater trusts a download only when the
/// release's `SHA256SUMS` carries a valid Ed25519 signature from one of the
/// keys below, and the installer's hash is listed in that file. The trust is
/// in the key, not in GitHub: anyone who can edit a release can swap an
/// installer and its hash file, but not sign.
///
/// The scheme and the key policy are in `packaging/signing/README.md`.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:pinenacl/ed25519.dart' show Signature, VerifyKey;

/// The raw 32-byte public keys the app trusts: the main key and the spare
/// (`packaging/signing/*.pub.pem`; `app_update_test.dart` fails the build if
/// these drift from the files). A signature from either is accepted, so an
/// update signed with the spare can move installs to new keys.
final List<Uint8List> kReleaseSigningKeys = [
  _hex('b0895f599996aa70cc5173df5b841a8886c0541621fbd000749863b1742814a1'),
  _hex('f23fc56fe826957ceab0fdd662e938c5182a007b355180e9e32f5fa3c6d9f89a'),
];

Uint8List _hex(String s) => Uint8List.fromList(
    [for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)]);

/// True when [signature] (a raw 64-byte Ed25519 signature) is valid over the
/// exact bytes of [sums] under one of [keys]. False for anything else,
/// including a wrong length or a malformed key; it never throws.
bool verifyReleaseSignature(Uint8List sums, Uint8List signature,
    {List<Uint8List>? keys}) {
  if (signature.length != 64) return false;
  for (final k in keys ?? kReleaseSigningKeys) {
    try {
      if (VerifyKey(k).verify(signature: Signature(signature), message: sums)) {
        return true;
      }
    } catch (_) {
      // pinenacl throws on a bad signature; try the next key.
    }
  }
  return false;
}

final _reSumLine = RegExp(r'^([0-9a-fA-F]{64}) [ *](.+)$');

/// The SHA-256 listed for [fileName] in a `sha256sum`-format [sums], or null
/// when it is not listed (or listed twice with different hashes, which no
/// honest release does).
String? digestListedFor(String sums, String fileName) {
  String? found;
  for (final raw in const LineSplitter().convert(sums)) {
    final m = _reSumLine.firstMatch(raw.trimRight());
    if (m == null || m.group(2) != fileName) continue;
    final d = m.group(1)!.toLowerCase();
    if (found != null && found != d) return null;
    found = d;
  }
  return found;
}

/// The digest the installer [fileName] must have, but only if [sums] is
/// signed by a trusted key and lists it. Null otherwise: the caller refuses.
String? verifiedInstallerDigest(
    Uint8List sums, Uint8List signature, String fileName,
    {List<Uint8List>? keys}) {
  if (!verifyReleaseSignature(sums, signature, keys: keys)) return null;
  String text;
  try {
    text = utf8.decode(sums);
  } catch (_) {
    return null;
  }
  return digestListedFor(text, fileName);
}
