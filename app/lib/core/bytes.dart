/// The two ways bytes are written as text here: a SHA-256 that names them, and
/// base64 that can go in an address.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// The SHA-256 of [bytes] in lower-case hex. A picture or a stroke is stored
/// under this name, so the same bytes have the same name on every device
/// (ADR-0006 §3).
String sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

/// Base64url with no padding (spec 15 §2.1).
String b64url(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

/// Reads what [b64url] wrote.
Uint8List unb64url(String s) =>
    base64Url.decode(s + '=' * ((4 - s.length % 4) % 4));
