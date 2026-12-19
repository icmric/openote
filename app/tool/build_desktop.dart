// `flutter build <windows|linux> ...`, without the plugin download that
// keeps breaking it.
//
// `printing` fetches pdfium from a GitHub release while CMake runs, through
// DownloadProject.cmake into the build folder, and does not retry: a failed
// fetch is "Build step for pdfium failed". Between 1 and 2 December 2026 this
// and media_kit's libmpv download (gone since 18 December, when Windows began
// playing video through its own engine) were four of the five red CI runs on
// v1.0.3, and a first fix that only re-ran the build failed three times in 50
// seconds: GitHub's file host was refusing the runner for minutes at a time,
// not for one request. So a build that fails with that message has its
// half-download removed and runs again, with longer and longer waits. Any
// other failure is reported at once, unchanged, so a real build error is
// never retried into hiding.
//
// From app/:  dart run tool/build_desktop.dart windows --release
import 'dart:convert';
import 'dart:io';

/// Waits before each retry of the whole build.
const _buildWaits = [
  Duration(seconds: 30),
  Duration(seconds: 90),
  Duration(seconds: 180)
];

/// What a broken third-party download looks like, and nothing else.
const _downloadFailures = [
  'Build step for pdfium failed',
];

Future<void> main(List<String> args) async {
  if (args.isEmpty || !{'windows', 'linux'}.contains(args.first)) {
    stderr.writeln('usage: dart run tool/build_desktop.dart '
        '<windows|linux> [flutter build options]');
    exit(64);
  }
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
    await Future<void>.delayed(wait);
  }
}

/// pdfium's half-downloads. Nothing else in the build folder is touched, so
/// the retry is still incremental.
void _clearDownloads(Directory build) {
  if (!build.existsSync()) return;
  for (final e in build.listSync(recursive: true, followLinks: false)) {
    final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final isPdfium = e is Directory && name.startsWith('pdfium-');
    if (!isPdfium) continue;
    try {
      e.deleteSync(recursive: true);
      stdout.writeln('  removed ${e.path}');
    } on FileSystemException {
      // Already gone with a parent folder removed earlier in this walk.
    }
  }
}
