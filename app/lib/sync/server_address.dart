/// The web address a person gives their own server (docs/server/16 and 24): a
/// free part they type ("notes", or "notes.team"), then one of the domains in
/// their Cloudflare account, picked from a list. Pure text rules, no network.
library;

import 'cloudflare_setup.dart' show validWorkerName;

/// The most levels the typed part may have ("a.b.c" is three).
const maxAddressLevels = 4;

/// What a person typed as the free part, cleaned as they type: lower case,
/// spaces and other separators become a hyphen, anything that cannot be in a
/// web address is dropped, runs of dots or hyphens become one, and no part
/// starts with a hyphen. A trailing hyphen or dot is kept while typing, so
/// "my-" can become "my-notes"; [finishAddressPrefix] trims them.
String cleanAddressPrefix(String raw) {
  var s = raw.toLowerCase().replaceAll(RegExp(r'[\s_/\\]+'), '-');
  s = s.replaceAll(RegExp(r'[^a-z0-9.-]'), '');
  s = s.replaceAll(RegExp(r'\.{2,}'), '.').replaceAll(RegExp(r'-{2,}'), '-');
  s = s.replaceAll(RegExp(r'^[.-]+'), '').replaceAll(RegExp(r'\.-+'), '.');
  // Each part is at most 63 characters (a web address rule).
  s = s.split('.').map((p) => p.length > 63 ? p.substring(0, 63) : p).join('.');
  return s;
}

/// [cleanAddressPrefix] with nothing dangling at the ends: what is used.
String finishAddressPrefix(String raw) =>
    cleanAddressPrefix(raw).replaceAll(RegExp(r'[.-]+$'), '');

/// The first part of an address made from a server's [name]: cleaned for use
/// in an address and at most 30 characters. Null when the name has nothing an
/// address can hold (a name in another script, say).
String? addressPrefixFromName(String name) {
  var s = finishAddressPrefix(name.replaceAll('.', '-'));
  if (s.length > 30) s = finishAddressPrefix(s.substring(0, 30));
  return s.isEmpty ? null : s;
}

/// Whether [prefix] (finished) can be the free part of [zone]'s address.
bool validAddressPrefix(String prefix, {String zone = ''}) {
  if (prefix.isEmpty) return false;
  final parts = prefix.split('.');
  if (parts.length > maxAddressLevels) return false;
  if (!parts.every(validWorkerName)) return false;
  // The whole address is at most 253 characters.
  return zone.length + 1 + prefix.length <= 253;
}

/// The full host: "notes.example.com", or null while the parts do not make one.
String? addressHost(String prefix, String? zone) {
  final p = finishAddressPrefix(prefix);
  if (zone == null || !validAddressPrefix(p, zone: zone)) return null;
  return '$p.$zone';
}

/// How many levels the typed part has: "notes" is 1, "notes.team" is 2.
int addressLevels(String prefix) {
  final p = finishAddressPrefix(prefix);
  return p.isEmpty ? 0 : p.split('.').length;
}

/// The name for a Worker made for [prefix]: its parts joined with hyphens
/// (a Worker's name cannot hold a dot), at most 63 characters.
String workerNameForPrefix(String prefix) {
  var n = finishAddressPrefix(prefix).replaceAll('.', '-');
  if (n.length > 63) n = n.substring(0, 63).replaceAll(RegExp(r'-+$'), '');
  return n;
}

/// Whether a server reached through a Cloudflare tunnel at [prefix] needs
/// a paid certificate. Cloudflare's free certificate covers a domain and one
/// level below it; a Worker's own address gets its own certificate and does
/// not have this limit (Cloudflare documentation, checked 25 Dec 2026).
bool tunnelNeedsPaidCertificate(String prefix) => addressLevels(prefix) > 1;
