/// **The web viewer's files, from the signed release**
/// (docs/server/27). The viewer is about 40 MB, so the installers do not
/// carry it: the release has it as one zip, listed in the signed
/// `SHA256SUMS`, and the app fetches it when it puts a server on Cloudflare.
/// A zip that is not listed, or whose hash is not the listed one, is never
/// used. Anything wrong ends in null: the server is then made without a web
/// viewer (and keeps one it already has), which is safe and says so.
library;

import 'dart:convert';
import 'dart:io' show File, Platform;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as crypto;

import '../update/app_update.dart' show fetchSmallFile;
import '../update/release_signature.dart';

const _kLatestRelease =
    'https://api.github.com/repos/icmric/openote/releases/latest';

/// Cloudflare takes no file over 25 MiB (20,000 files on the free plan), and a viewer has some hundreds: about 650 with the Chinese, Japanese and Korean font slices.
const kViewerMaxFile = 25 * 1024 * 1024;
const kViewerMaxFiles = 2000;
const kViewerMaxTotal = 200 * 1024 * 1024;

/// The files of a viewer zip as `/path` to bytes, or null when the zip is not
/// a viewer: no `index.html`, a path that climbs out or hides, too many or
/// too large files.
Map<String, Uint8List>? viewerFilesFrom(Uint8List zip) {
  try {
    final archive = ZipDecoder().decodeBytes(zip);
    final out = <String, Uint8List>{};
    var total = 0;
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final name = f.name;
      final parts = name.split('/');
      if (name.startsWith('/') ||
          name.contains('\\') ||
          parts.any((p) => p.isEmpty || p == '.' || p == '..')) {
        return null;
      }
      final bytes = Uint8List.fromList(f.content as List<int>);
      if (bytes.length > kViewerMaxFile) return null;
      total += bytes.length;
      if (total > kViewerMaxTotal || out.length >= kViewerMaxFiles) return null;
      out['/$name'] = bytes;
    }
    return out.containsKey('/index.html') ? out : null;
  } catch (_) {
    return null;
  }
}

/// The viewer of the latest release, checked against its signed sums; null
/// when there is none, it cannot be fetched, or anything does not check out.
/// [fetch] and [keys] are for tests.
Future<Map<String, Uint8List>?> fetchViewerFiles(
    {Future<Uint8List?> Function(String url, int maxBytes)? fetch,
    List<Uint8List>? keys}) async {
  Future<Uint8List?> get(String url, int max) =>
      fetch != null ? fetch(url, max) : fetchSmallFile(url, maxBytes: max);
  try {
    // For trying a viewer before any release carries one: a person who sets
    // OPENOTE_VIEWER_ZIP to a zip on their own device is choosing to trust it
    // for their own server. Nothing in a release or a download is affected.
    final own =
        fetch == null ? Platform.environment['OPENOTE_VIEWER_ZIP'] : null;
    if (own != null && own.isNotEmpty) {
      return viewerFilesFrom(await File(own).readAsBytes());
    }
    final raw = await get(_kLatestRelease, 1 << 20);
    if (raw == null) return null;
    final json = jsonDecode(utf8.decode(raw));
    if (json is! Map || json['draft'] == true) return null;
    String? zipName, zipUrl, sumsUrl, sigUrl;
    for (final a in (json['assets'] is List ? json['assets'] as List : const [])
        .whereType<Map>()) {
      final n = '${a['name']}';
      final u = a['browser_download_url'];
      if (u is! String) continue;
      if (RegExp(r'^openote-viewer-[0-9A-Za-z.+-]{1,64}\.zip$').hasMatch(n)) {
        zipName = n;
        zipUrl = u;
      } else if (n == 'SHA256SUMS') {
        sumsUrl = u;
      } else if (n == 'SHA256SUMS.sig') {
        sigUrl = u;
      }
    }
    if (zipName == null ||
        zipUrl == null ||
        sumsUrl == null ||
        sigUrl == null) {
      return null;
    }
    final sums = await get(sumsUrl, 65536);
    final sig = await get(sigUrl, 65536);
    if (sums == null || sig == null) return null;
    final want = verifiedInstallerDigest(sums, sig, zipName, keys: keys);
    if (want == null) return null;
    final zip = await get(zipUrl, 64 * 1024 * 1024);
    if (zip == null) return null;
    if (crypto.sha256.convert(zip).toString() != want) return null;
    return viewerFilesFrom(zip);
  } catch (_) {
    return null;
  }
}
