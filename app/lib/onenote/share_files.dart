/// **Personal-account notebooks: the files behind a share link.**
///
/// For a notebook on a personal OneDrive, Microsoft's documented
/// `GET /shares/{encoded link}/driveItem` opens the link for a signed-in
/// person, and the notebook is a folder of real `.one` files that the existing
/// importer already reads. This asks for a **separate, read-only file
/// permission** ([kShareFileScopes]); the work or school route never does.
///
/// Built and tested against a stand-in for Microsoft's documented answers. It
/// has not met a real personal notebook yet.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'graph_problem.dart';
import 'share_link.dart';

/// What the file route asks for, and only when it is used. No
/// `offline_access`: this sign-in is not remembered.
const List<String> kShareFileScopes = ['Files.Read'];

/// One file of the notebook.
class ShareFile {
  const ShareFile(
      {required this.path, required this.size, required this.downloadUrl});

  /// Relative, `/`-joined, made only of safe names.
  final String path;
  final int size;
  final String downloadUrl;
}

/// The listing of a shared notebook.
class SharedNotebookFiles {
  const SharedNotebookFiles({required this.name, required this.files});
  final String name;
  final List<ShareFile> files;
}

class ShareFilesException implements Exception {
  ShareFilesException(this.problem, {this.step});
  final GraphProblem problem;

  /// Which step failed and why, in short technical words for the Details
  /// line. Never holds the link or a file name.
  final String? step;
  @override
  String toString() => problem.name;
}

/// OneNote's own folder of deleted pages: never part of the notebook.
bool isOneNoteBin(String folderName) =>
    folderName.toLowerCase() == 'onenote_recyclebin';

const int kShareMaxFiles = 2000;
const int kShareMaxFileBytes = 256 * 1024 * 1024;
const int kShareMaxTotalBytes = 4 * 1024 * 1024 * 1024;

/// A file or folder name that is safe to create on this device.
String? safeShareName(String name) {
  final n = name.trim();
  if (n.isEmpty || n == '.' || n == '..' || n.length > 200) return null;
  if (n.contains(RegExp(r'[\\/:*?"<>|\x00-\x1f]'))) return null;
  return n;
}

class ShareFilesClient {
  ShareFilesClient({required this.token, HttpClient? client})
      : _client = client ?? HttpClient();

  final Future<String> Function() token;
  final HttpClient _client;

  static const _root = 'https://graph.microsoft.com/v1.0';

  /// Test seam: `(status, json body)` for a Graph URL.
  @visibleForTesting
  static Future<(int, String)> Function(String url)? debugGet;

  /// Test seam: the bytes behind a download address.
  @visibleForTesting
  static Future<(int, List<int>)> Function(String url)? debugDownload;

  void close() => _client.close(force: true);

  /// List the notebook behind [link]. Throws [ShareFilesException].
  Future<SharedNotebookFiles> list(ParsedShareLink link) async {
    final enc = encodeShareUrl(link.url);
    final root = await _json('$_root/shares/$enc/driveItem'
        r'?$select=id,name,package,folder,parentReference');
    if ((root['package'] as Map?)?['type'] != 'oneNote') {
      // A link to something that is not a notebook.
      throw ShareFilesException(GraphProblem.linkNotOpenable);
    }
    final driveId = (root['parentReference'] as Map?)?['driveId'] as String?;
    final id = root['id'] as String?;
    final name = safeShareName((root['name'] as String?) ?? '') ?? 'OneNote';
    final files = <ShareFile>[];
    var total = 0;

    Future<void> walk(String childrenUrl, String prefix, int depth) async {
      if (depth > 8) return;
      for (final item in await _all(childrenUrl)) {
        final nm = safeShareName((item['name'] as String?) ?? '');
        if (nm == null) continue;
        if (item['folder'] is Map) {
          if (depth == 0 && isOneNoteBin(nm)) continue;
          final cid = item['id'] as String?;
          if (cid == null || driveId == null) continue;
          await walk('$_root/drives/$driveId/items/$cid/children',
              '$prefix$nm/', depth + 1);
        } else if (nm.toLowerCase().endsWith('.one')) {
          final url = item['@microsoft.graph.downloadUrl'] as String?;
          final size = (item['size'] as num?)?.toInt() ?? 0;
          final dl = url == null ? null : Uri.tryParse(url);
          // Only Microsoft's own https addresses are fetched.
          if (dl == null || dl.scheme != 'https' || size > kShareMaxFileBytes) {
            continue;
          }
          total += size;
          if (files.length >= kShareMaxFiles || total > kShareMaxTotalBytes) {
            throw ShareFilesException(GraphProblem.linkNotOpenable);
          }
          files.add(ShareFile(path: '$prefix$nm', size: size, downloadUrl: url!));
        }
      }
    }

    await walk('$_root/shares/$enc/driveItem/children', '', 0);
    if (id == null || files.isEmpty) {
      throw ShareFilesException(GraphProblem.linkNotOpenable);
    }
    return SharedNotebookFiles(name: name, files: files);
  }

  /// Fetch every file into [into], an empty folder the caller made.
  Future<void> download(SharedNotebookFiles nb, Directory into,
      {void Function(int done, int total)? onProgress,
      bool Function()? shouldCancel}) async {
    var done = 0;
    for (final f in nb.files) {
      if (shouldCancel?.call() ?? false) throw ShareFilesException(GraphProblem.stopped);
      final dest = File(p.joinAll([into.path, ...f.path.split('/')]));
      if (!p.isWithin(into.path, dest.path)) continue;
      await dest.parent.create(recursive: true);
      final bytes = await _bytes(f.downloadUrl);
      await dest.writeAsBytes(bytes);
      onProgress?.call(++done, nb.files.length);
    }
  }

  Future<List<int>> _bytes(String url) async {
    final fake = debugDownload;
    if (fake != null) {
      final (s, b) = await fake(url);
      if (s != 200) throw ShareFilesException(GraphProblem.readFailed);
      return b;
    }
    try {
      // Microsoft's download addresses are already authorised: no token goes.
      final req = await _client.getUrl(Uri.parse(url));
      final res = await req.close().timeout(const Duration(minutes: 5));
      if (res.statusCode != 200) {
        throw ShareFilesException(GraphProblem.readFailed);
      }
      final out = BytesBuilder(copy: false);
      await for (final c in res) {
        out.add(c);
        if (out.length > kShareMaxFileBytes) {
          throw ShareFilesException(GraphProblem.readFailed);
        }
      }
      return out.takeBytes();
    } on SocketException {
      throw ShareFilesException(GraphProblem.unreachable);
    } on TimeoutException {
      throw ShareFilesException(GraphProblem.unreachable);
    }
  }

  Future<List<Map<String, dynamic>>> _all(String firstUrl) async {
    final out = <Map<String, dynamic>>[];
    String? next = firstUrl;
    var pages = 0;
    while (next != null && pages++ < 200) {
      final j = await _json(next);
      for (final v in (j['value'] as List? ?? const [])) {
        if (v is Map<String, dynamic>) out.add(v);
      }
      next = j['@odata.nextLink'] as String?;
      // Follow only Graph's own paging addresses.
      if (next != null && !next.startsWith('$_root/')) next = null;
    }
    return out;
  }

  Future<Map<String, dynamic>> _json(String url) async {
    final (status, body) = await _get(url);
    if (status == 200) {
      try {
        final j = jsonDecode(body);
        if (j is Map<String, dynamic>) return j;
      } on FormatException {
        // falls through
      }
      throw ShareFilesException(GraphProblem.unreadableReply);
    }
    throw ShareFilesException(switch (status) {
      401 => GraphProblem.signedOut,
      400 || 404 => GraphProblem.linkNotOpenable,
      403 => GraphProblem.notebookRefused,
      429 || >= 500 => GraphProblem.busy,
      _ => GraphProblem.readFailed,
    });
  }

  Future<(int, String)> _get(String url) async {
    final fake = debugGet;
    if (fake != null) return fake(url);
    try {
      final req = await _client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${await token()}');
      final res = await req.close().timeout(const Duration(seconds: 60));
      final body = await res.transform(utf8.decoder).join();
      return (res.statusCode, body);
    } on SocketException {
      throw ShareFilesException(GraphProblem.unreachable);
    } on TimeoutException {
      throw ShareFilesException(GraphProblem.unreachable);
    }
  }
}
