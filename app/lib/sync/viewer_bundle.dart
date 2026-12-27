/// **The web viewer's files, from the signed release**
/// (docs/server/27). The viewer is about 40 MB, so the installers do not
/// carry it: the release has it as one zip, listed in the signed
/// `SHA256SUMS`, and the app fetches it when it puts a server on Cloudflare.
/// A zip that is not listed, or whose hash is not the listed one, is never
/// used. Anything wrong ends in null: the server is then made without a web
/// viewer (and keeps one it already has), which is safe and says so.
library;

import 'dart:convert';
import 'dart:io' show Directory, File;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:path/path.dart' as p;

import '../update/app_update.dart' show fetchSmallFile;
import '../update/release_signature.dart';

const _kReleases =
    'https://api.github.com/repos/icmric/openote/releases?per_page=30';

/// Cloudflare takes no file over 25 MiB (20,000 files on the free plan), and a viewer has some hundreds: about 650 with the Chinese, Japanese and Korean font slices.
const kViewerMaxFile = 25 * 1024 * 1024;
const kViewerMaxFiles = 2000;
const kViewerMaxTotal = 200 * 1024 * 1024;

/// The folder `tools/dev.ps1` built the viewer into, passed to a development
/// build as `--dart-define=OPENOTE_DEV_VIEWER=<folder>`; null in a release and
/// whenever the build was started without it.
String? devViewerFolder() {
  if (kReleaseMode) return null;
  const dir = String.fromEnvironment('OPENOTE_DEV_VIEWER');
  return dir.isEmpty ? null : dir;
}

/// What a development build tells the person when it has no viewer to give a
/// server: the one command that makes it. Null in a release.
String? devViewerCommand() => kReleaseMode
    // stays-english: a command line for developers, never translated
    ? null
    // stays-english: a command line for developers, never translated
    : r'.\tools\dev.ps1';

/// The viewer as files in [dir], read like a zip's (same limits), or null.
Map<String, Uint8List>? viewerFilesFromFolder(String dir) {
  try {
    final out = <String, Uint8List>{};
    var total = 0;
    for (final e
        in Directory(dir).listSync(recursive: true, followLinks: false)) {
      if (e is! File) continue;
      final rel = p.relative(e.path, from: dir).replaceAll('\\', '/');
      final bytes = e.readAsBytesSync();
      if (bytes.length > kViewerMaxFile) return null;
      total += bytes.length;
      if (total > kViewerMaxTotal || out.length >= kViewerMaxFiles) return null;
      out['/$rel'] = bytes;
    }
    return out.containsKey('/index.html') ? out : null;
  } catch (_) {
    return null;
  }
}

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
    // A development build (never a release: the define is not in one, and
    // `kReleaseMode` is true there) takes the viewer the person built on this
    // device with tools/dev.ps1, unsigned, because they built it from the code
    // they are running. Released builds never look here.
    if (fetch == null) {
      final dev = devViewerFolder();
      if (dev != null) return viewerFilesFromFolder(dev);
    }
    final raw = await get(_kReleases, 4 << 20);
    if (raw == null) return null;
    final json = jsonDecode(utf8.decode(raw));
    if (json is! List) return null;
    // A real release that carries a viewer first; failing that, the newest
    // development one (a pre-release the owner published with the same signing
    // key, so a build made from the repo can have a viewer before any release
    // does). Every one is checked against signed sums just the same.
    ({String zipName, String zipUrl, String sumsUrl, String sigUrl})? pick(
        bool pre) {
      for (final r in json.whereType<Map>()) {
        if (r['draft'] == true || (r['prerelease'] == true) != pre) continue;
        String? zipName, zipUrl, sumsUrl, sigUrl;
        for (final a in (r['assets'] is List ? r['assets'] as List : const [])
            .whereType<Map>()) {
          final n = '${a['name']}';
          final u = a['browser_download_url'];
          if (u is! String) continue;
          if (RegExp(r'^openote-viewer-[0-9A-Za-z.+-]{1,64}\.zip$')
              .hasMatch(n)) {
            zipName = n;
            zipUrl = u;
          } else if (n == 'SHA256SUMS') {
            sumsUrl = u;
          } else if (n == 'SHA256SUMS.sig') {
            sigUrl = u;
          }
        }
        if (zipName != null &&
            zipUrl != null &&
            sumsUrl != null &&
            sigUrl != null) {
          return (
            zipName: zipName,
            zipUrl: zipUrl,
            sumsUrl: sumsUrl,
            sigUrl: sigUrl
          );
        }
      }
      return null;
    }

    final found = pick(false) ?? pick(true);
    if (found == null) return null;
    final zipName = found.zipName;
    final zipUrl = found.zipUrl;
    final sumsUrl = found.sumsUrl;
    final sigUrl = found.sigUrl;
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
