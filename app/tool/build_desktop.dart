// `flutter build <windows|linux> ...`, without the plugin downloads that
// keep breaking it.
//
// Two plugins fetch a prebuilt library from a GitHub release while CMake runs,
// and neither retries:
//
//  * media_kit_libs_windows_video downloads libmpv and ANGLE to
//    build/windows/x64/*.7z and checks each one's MD5 only straight after
//    downloading it. A download cut short fails with "Integrity check failed",
//    and the broken file is left behind, where the next run trusts it.
//  * printing downloads pdfium through DownloadProject.cmake into the build
//    folder. A failed fetch is "Build step for pdfium failed".
//
// Between 1 and 2 December 2026 these were four of the five red CI runs on
// v1.0.3, and a first fix that only re-ran the build failed three times in 50
// seconds: GitHub's file host was refusing the runner for minutes at a time,
// not for one request. So:
//
//  1. On Windows, libmpv and ANGLE are fetched HERE first, with patient
//     retries, checked against the MD5 the plugin itself names, and put where
//     the plugin looks. It finds them and downloads nothing. A file already
//     there with the wrong MD5 is replaced.
//  2. A build that still fails with one of the two messages above has its
//     half-downloads removed and runs again, with longer and longer waits.
//     Any other failure is reported at once, unchanged, so a real build error
//     is never retried into hiding.
//
// From app/:  dart run tool/build_desktop.dart windows --release
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Waits before each retry of the whole build.
const _buildWaits = [
  Duration(seconds: 30),
  Duration(seconds: 90),
  Duration(seconds: 180)
];

/// Waits before each retry of one archive's download.
const _fetchWaits = [
  Duration(seconds: 10),
  Duration(seconds: 30),
  Duration(seconds: 60),
  Duration(seconds: 120),
  Duration(seconds: 180),
];

/// What a broken third-party download looks like, and nothing else.
const _downloadFailures = [
  'Integrity check failed',
  'Build step for pdfium failed',
];

Future<void> main(List<String> args) async {
  if (args.isEmpty || !{'windows', 'linux'}.contains(args.first)) {
    stderr.writeln('usage: dart run tool/build_desktop.dart '
        '<windows|linux> [flutter build options]');
    exit(64);
  }
  if (args.first == 'windows') await _prefetchMediaKit();
  // Fetch and stop: for trying the fetch on its own.
  if (args.contains('--fetch-only')) exit(0);

  final flutter = Platform.isWindows ? 'flutter.bat' : 'flutter';
  for (var attempt = 0;; attempt++) {
    final out = StringBuffer();
    final p = await Process.start(flutter, ['build', ...args]);
    final done = Future.wait([
      p.stdout.transform(utf8.decoder).forEach((s) {
        stdout.write(s);
        out.write(s);
      }),
      p.stderr.transform(utf8.decoder).forEach((s) {
        stderr.write(s);
        out.write(s);
      }),
    ]);
    final code = await p.exitCode;
    await done;
    if (code == 0) exit(0);

    final seen = _downloadFailures.where(out.toString().contains).toList();
    if (seen.isEmpty || attempt == _buildWaits.length) exit(code);

    final wait = _buildWaits[attempt];
    // GitHub's annotation syntax; plain text anywhere else.
    stdout.writeln('::warning::A plugin download failed during the build '
        '(${seen.join(', ')}). Clearing it and trying again in '
        '${wait.inSeconds} s, ${attempt + 2} of ${_buildWaits.length + 1}.');
    _clearDownloads(Directory('build'));
    if (args.first == 'windows') await _prefetchMediaKit();
    await Future<void>.delayed(wait);
  }
}

/// libmpv and ANGLE, put where media_kit's CMake looks before it downloads.
///
/// The names, addresses and MD5s are read from the plugin's own CMakeLists,
/// so an upgrade of the plugin is followed without anyone editing this. If
/// they cannot be read, nothing is fetched and the plugin downloads as it
/// always has.
Future<void> _prefetchMediaKit() async {
  final cmake =
      _pluginFile('media_kit_libs_windows_video', 'windows/CMakeLists.txt');
  if (cmake == null) {
    stdout.writeln('::warning::media_kit_libs_windows_video not found; '
        'its archives are left to its own download.');
    return;
  }
  final text = cmake.readAsStringSync();
  String? value(String name) =>
      RegExp('set\\($name "([^"]+)"\\)').firstMatch(text)?.group(1);
  for (final lib in ['LIBMPV', 'ANGLE']) {
    final file = value(lib);
    final url = value('${lib}_URL')?.replaceAll('\${$lib}', file ?? '');
    final md5sum = value('${lib}_MD5');
    if (file == null || url == null || md5sum == null || url.contains(r'${')) {
      stdout.writeln('::warning::Could not read $lib from the media_kit '
          'plugin; it is left to its own download.');
      continue;
    }
    await _fetch(url, md5sum, File('build/windows/x64/$file'));
  }
}

/// [url] into [to], unless it is already there with [md5sum].
Future<void> _fetch(String url, String md5sum, File to) async {
  if (to.existsSync() && _md5(to) == md5sum) return;
  if (to.existsSync()) to.deleteSync();
  to.parent.createSync(recursive: true);
  final part = File('${to.path}.part');
  for (var attempt = 0;; attempt++) {
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 30);
      try {
        final res = await (await client.getUrl(Uri.parse(url))).close();
        if (res.statusCode != 200) {
          await res.drain<void>();
          throw HttpException('HTTP ${res.statusCode}');
        }
        await res.pipe(part.openWrite());
      } finally {
        client.close(force: true);
      }
      final got = _md5(part);
      if (got != md5sum) throw StateError('MD5 $got, expected $md5sum');
      part.renameSync(to.path);
      stdout.writeln('Fetched ${to.path}');
      return;
    } catch (e) {
      if (part.existsSync()) part.deleteSync();
      if (attempt == _fetchWaits.length) {
        // The build will try once more itself and say what went wrong.
        stdout.writeln('::warning::Could not fetch $url: $e');
        return;
      }
      final wait = _fetchWaits[attempt];
      stdout.writeln('Fetching ${to.path} failed ($e); '
          'trying again in ${wait.inSeconds} s.');
      await Future<void>.delayed(wait);
    }
  }
}

String _md5(File f) => md5.convert(f.readAsBytesSync()).toString();

/// [relative] inside the resolved copy of [package], from package_config.
File? _pluginFile(String package, String relative) {
  final config = File('.dart_tool/package_config.json');
  if (!config.existsSync()) return null;
  final json = jsonDecode(config.readAsStringSync()) as Map<String, dynamic>;
  for (final p in (json['packages'] as List).cast<Map<String, dynamic>>()) {
    if (p['name'] != package) continue;
    var root = Uri.parse(p['rootUri'] as String);
    if (!root.isAbsolute) root = config.parent.uri.resolveUri(root);
    // A folder without its trailing slash would lose its last part in resolve.
    if (!root.path.endsWith('/')) root = root.replace(path: '${root.path}/');
    final f = File.fromUri(root.resolve(relative));
    return f.existsSync() ? f : null;
  }
  return null;
}

/// The plugins' half-downloads: media_kit's archives and pdfium's download
/// folders. Nothing else in the build folder is touched, so the retry is still
/// incremental.
void _clearDownloads(Directory build) {
  if (!build.existsSync()) return;
  for (final e in build.listSync(recursive: true, followLinks: false)) {
    final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final isArchive = e is File &&
        (name.startsWith('mpv-dev-') || name == 'ANGLE.7z') &&
        name.endsWith('.7z');
    final isPdfium = e is Directory && name.startsWith('pdfium-');
    if (!isArchive && !isPdfium) continue;
    try {
      e.deleteSync(recursive: true);
      stdout.writeln('  removed ${e.path}');
    } on FileSystemException {
      // Already gone with a parent folder removed earlier in this walk.
    }
  }
}
