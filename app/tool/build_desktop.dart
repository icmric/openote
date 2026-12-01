// `flutter build <windows|linux> ...`, tried again when a plugin's own
// download breaks, and only then.
//
// Two plugins fetch a prebuilt library from a GitHub release while CMake runs,
// and neither retries:
//
//  * media_kit_libs_windows_video downloads libmpv to
//    build/windows/x64/mpv-dev-*.7z and checks its MD5. A download cut short
//    fails with "Integrity check failed", and the broken file is left behind,
//    so a plain re-run fails the same way.
//  * printing downloads pdfium through DownloadProject.cmake into the build
//    folder. A failed fetch is "Build step for pdfium failed".
//
// Between 1 and 2 December 2026 these were four of the five red CI runs on
// v1.0.3: nothing in Openote had changed. So a build that fails with one of
// those two messages has the half-download removed and runs again, up to
// three tries in all. Any other failure is reported at once, unchanged, so a
// real build error is never retried into hiding.
//
// From app/:  dart run tool/build_desktop.dart windows --release
import 'dart:convert';
import 'dart:io';

const _tries = 3;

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
  final flutter = Platform.isWindows ? 'flutter.bat' : 'flutter';
  for (var attempt = 1;; attempt++) {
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
    if (seen.isEmpty || attempt == _tries) exit(code);

    // GitHub's annotation syntax; plain text anywhere else.
    stdout.writeln('::warning::A plugin download failed during the build '
        '(${seen.join(', ')}). Clearing it and trying again, '
        '${attempt + 1} of $_tries.');
    _clearDownloads(Directory('build'));
    await Future<void>.delayed(Duration(seconds: 15 * attempt));
  }
}

/// The half-downloaded libmpv archive and pdfium's download folders. Nothing
/// else in the build folder is touched, so the retry is still incremental.
void _clearDownloads(Directory build) {
  if (!build.existsSync()) return;
  for (final e in build.listSync(recursive: true, followLinks: false)) {
    final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final isMpvArchive =
        e is File && name.startsWith('mpv-dev-') && name.endsWith('.7z');
    final isPdfium = e is Directory && name.startsWith('pdfium-');
    if (!isMpvArchive && !isPdfium) continue;
    try {
      e.deleteSync(recursive: true);
      stdout.writeln('  removed ${e.path}');
    } on FileSystemException {
      // Already gone with a parent folder removed earlier in this walk.
    }
  }
}
