// The web viewer's files come from the signed release, and from nowhere else
// (docs/server/27): a zip that is not listed in the signed sums, or does not
// match, is never put on a server.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:pinenacl/ed25519.dart' show SigningKey;

import 'package:openote/sync/viewer_bundle.dart';

Uint8List zipOf(Map<String, String> files) {
  final a = Archive();
  files.forEach((n, c) => a.addFile(ArchiveFile.bytes(n, utf8.encode(c))));
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  group('unpacking', () {
    test('a viewer has its files by path, with an index.html', () {
      final f = viewerFilesFrom(
          zipOf({'index.html': '<html>', 'assets/a.json': '{}'}))!;
      expect(f.keys.toSet(), {'/index.html', '/assets/a.json'});
    });

    test(
        'the real viewer, with its font slices, is about 650 files and still fits',
        () {
      final files = {
        'index.html': '<html>',
        for (var i = 0; i < 700; i++) 'fonts/notosanssc/v1/s$i.woff2': 'x$i',
      };
      expect(viewerFilesFrom(zipOf(files))?.length, 701);
    });

    test(
        'a zip without index.html, or with a path that climbs out, is no viewer',
        () {
      expect(viewerFilesFrom(zipOf({'main.js': 'x'})), isNull);
      expect(viewerFilesFrom(zipOf({'index.html': 'x', '../evil.js': 'x'})),
          isNull);
      expect(
          viewerFilesFrom(zipOf({'index.html': 'x', 'a//b.js': 'x'})), isNull);
      expect(viewerFilesFrom(Uint8List.fromList([1, 2, 3])), isNull);
    });
  });

  group('a viewer built on this device (development builds only)', () {
    test('its folder reads like a zip, and one without index.html is none', () {
      final d = Directory.systemTemp.createTempSync('openote-devviewer-');
      addTearDown(() => d.deleteSync(recursive: true));
      expect(viewerFilesFromFolder(d.path), isNull);
      File('${d.path}/index.html').writeAsStringSync('<html>');
      Directory('${d.path}/fonts/a').createSync(recursive: true);
      File('${d.path}/fonts/a/f.woff2').writeAsStringSync('x');
      expect(viewerFilesFromFolder(d.path)!.keys.toSet(),
          {'/index.html', '/fonts/a/f.woff2'});
      expect(viewerFilesFromFolder('${d.path}/nothing'), isNull);
    });

    test('a test run has no such folder, and fetching is not changed by it',
        () {
      expect(devViewerFolder(), isNull);
    });
  });

  group('fetching', () {
    final signer = SigningKey.generate();
    final keys = [Uint8List.fromList(signer.verifyKey)];
    final zip = zipOf({'index.html': '<html>'});
    const name = 'openote-viewer-1.0.5.zip';

    Future<Uint8List?> Function(String, int) release(
        {Uint8List? zipBytes,
        String? sumsFor,
        bool badSig = false,
        bool pre = false}) {
      final sums = Uint8List.fromList(utf8.encode(
          '${crypto.sha256.convert(sumsFor == null ? zip : utf8.encode(sumsFor))}  $name\n'));
      return (url, max) async {
        if (url.contains('/releases')) {
          return Uint8List.fromList(utf8.encode(jsonEncode([
            {
              'prerelease': pre,
              'assets': [
                for (final n in [name, 'SHA256SUMS', 'SHA256SUMS.sig'])
                  {'name': n, 'browser_download_url': 'https://x.test/$n'}
              ]
            }
          ])));
        }
        if (url.endsWith('/SHA256SUMS')) return sums;
        if (url.endsWith('.sig')) {
          return badSig
              ? Uint8List(64)
              : Uint8List.fromList(signer.sign(sums).signature);
        }
        return zipBytes ?? zip;
      };
    }

    test('a listed, signed zip is unpacked', () async {
      final f = await fetchViewerFiles(fetch: release(), keys: keys);
      expect(f!.keys, ['/index.html']);
    });

    test('a bad signature, or a zip that is not the listed one, gives nothing',
        () async {
      expect(await fetchViewerFiles(fetch: release(badSig: true), keys: keys),
          isNull);
      expect(
          await fetchViewerFiles(
              fetch: release(zipBytes: zipOf({'index.html': 'swapped'})),
              keys: keys),
          isNull);
    });

    test(
        'a development pre-release with a signed viewer is used when no release has one',
        () async {
      final f = await fetchViewerFiles(fetch: release(pre: true), keys: keys);
      expect(f!.keys, ['/index.html']);
    });

    test('only the release signing keys are trusted', () async {
      expect(await fetchViewerFiles(fetch: release()), isNull);
    });
  });
}
