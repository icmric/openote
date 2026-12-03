// Update-through-app: the pure halves. Version comparison, release-JSON
// parsing (the network wrapper is a thin shell around these), and the
// drift guard — kAppVersion IS pubspec's version, enforced here rather
// than remembered.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/update/app_update.dart';
import 'package:openote/update/release_signature.dart';
import 'package:pinenacl/ed25519.dart' show SigningKey;

void main() {
  group('compareVersions', () {
    test('orders plainly and numerically', () {
      expect(compareVersions('0.7.0', '0.6.2'), greaterThan(0));
      expect(compareVersions('0.6.2', '0.7.0'), lessThan(0));
      expect(compareVersions('0.7.0', '0.7.0'), 0);
      // Numeric, not lexicographic: 0.10 beats 0.9.
      expect(compareVersions('0.10.0', '0.9.9'), greaterThan(0));
    });

    test('tolerates v-prefix, +build, and missing segments', () {
      expect(compareVersions('v0.7.0', '0.7.0'), 0);
      expect(compareVersions('0.7.0+12', '0.7.0'), 0);
      expect(compareVersions('0.7', '0.7.0'), 0);
      expect(compareVersions('1.0', '0.9.9'), greaterThan(0));
    });
  });

  group('parseLatestRelease', () {
    Map<String, dynamic> release(String tag,
            {List<String> assets = const [],
            bool draft = false,
            bool prerelease = false}) =>
        {
          'tag_name': tag,
          'draft': draft,
          'prerelease': prerelease,
          'html_url': 'https://github.com/icmric/openote/releases/tag/$tag',
          'body': 'notes for $tag',
          'assets': [
            for (final a in assets)
              {
                'name': a,
                'browser_download_url': 'https://example.com/$a',
              }
          ],
        };

    test('newer release with an installer: full auto-update offer', () {
      final u = parseLatestRelease(
          current: '0.6.2',
          json: release('v0.7.0', assets: [
            'openote-0.7.0.zip',
            'openote-0.7.0-windows-x64-setup.exe',
            'openote_0.7.0_amd64.deb',
          ]));
      expect(u, isNotNull);
      expect(u!.version, '0.7.0');
      expect(u.windowsSetupUrl,
          'https://example.com/openote-0.7.0-windows-x64-setup.exe');
      expect(u.notes, contains('v0.7.0'));
    });

    test('same or older: nothing to offer', () {
      expect(parseLatestRelease(current: '0.7.0', json: release('v0.7.0')),
          isNull);
      expect(parseLatestRelease(current: '0.8.0', json: release('v0.7.0')),
          isNull);
    });

    test('drafts and prereleases are never offered', () {
      expect(
          parseLatestRelease(
              current: '0.6.2', json: release('v0.7.0', draft: true)),
          isNull);
      expect(
          parseLatestRelease(
              current: '0.6.2', json: release('v0.7.0', prerelease: true)),
          isNull);
    });

    test('no installer asset: page URL still offered, no auto path', () {
      final u = parseLatestRelease(
          current: '0.6.2',
          json: release('v0.7.0', assets: ['openote-0.7.0.tar.gz']));
      expect(u, isNotNull);
      expect(u!.windowsSetupUrl, isNull);
      expect(u.pageUrl, contains('releases'));
    });
  });

  test('kAppVersion matches pubspec.yaml — the constant cannot drift', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final m = RegExp(r'^version:\s*([0-9.]+)\+?', multiLine: true)
        .firstMatch(pubspec);
    expect(m, isNotNull, reason: 'pubspec.yaml has no version line?');
    expect(kAppVersion, m!.group(1),
        reason: 'bump kAppVersion in update/app_update.dart with pubspec');
  });

  group('a hostile release (#90)', () {
    test('a tag that is not a plain version offers nothing', () {
      for (final tag in [
        r'v9.0.0\..\..\evil',
        'v9.0.0/../../evil',
        'v9.0.0 evil',
        'v9.0.0;calc',
        'v${'9' * 80}',
      ]) {
        expect(
            parseLatestRelease(
                current: '1.0.0', json: {'tag_name': tag, 'assets': []}),
            isNull,
            reason: tag);
      }
      expect(
          parseLatestRelease(
              current: '1.0.0', json: {'tag_name': 'v1.2.3-rc.1+b5'}),
          isNotNull);
    });

    test('a download that stalls mid-body ends and leaves no file', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        req.response.contentLength = 1000;
        req.response.add(List.filled(100, 1));
        await req.response.flush();
        // ...and then nothing, for good.
      });
      final dir = Directory.systemTemp.createTempSync('onote-upd-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final target = '${dir.path}/setup.exe';
      final file = await downloadUpdate(
              'http://127.0.0.1:${server.port}/x', target,
              stall: const Duration(milliseconds: 300))
          .timeout(const Duration(seconds: 5));
      expect(file, isNull);
      expect(File(target).existsSync(), isFalse);
    });
  });

  group('checksum of the installer', () {
    test('the signed sums beside the installer are found', () {
      final u = parseLatestRelease(current: '1.0.0', json: {
        'tag_name': 'v1.0.1',
        'assets': [
          {
            'name': 'openote-1.0.1-windows-x64-setup.exe',
            'browser_download_url': 'https://example.com/a-setup.exe'
          },
          {
            'name': 'SHA256SUMS',
            'browser_download_url': 'https://example.com/SHA256SUMS'
          },
          {
            'name': 'SHA256SUMS.sig',
            'browser_download_url': 'https://example.com/SHA256SUMS.sig'
          },
        ],
      })!;
      expect(u.windowsSetupUrl, 'https://example.com/a-setup.exe');
      expect(u.windowsSetupName, 'openote-1.0.1-windows-x64-setup.exe');
      expect(u.sumsUrl, 'https://example.com/SHA256SUMS');
      expect(u.sumsSigUrl, 'https://example.com/SHA256SUMS.sig');
    });

    test('the old per-installer checksum is no longer a way to verify', () {
      final u = parseLatestRelease(current: '1.0.0', json: {
        'tag_name': 'v1.0.1',
        'assets': [
          {
            'name': 'openote-1.0.1-windows-x64-setup.exe',
            'browser_download_url': 'https://example.com/a-setup.exe'
          },
          {
            'name': 'openote-1.0.1-windows-x64-setup.exe.sha256',
            'browser_download_url': 'https://example.com/a-setup.exe.sha256'
          },
        ],
      })!;
      expect(u.sumsUrl, isNull);
      expect(u.sumsSigUrl, isNull);
    });

    test('the checksum file is never mistaken for the installer', () {
      final u = parseLatestRelease(current: '1.0.0', json: {
        'tag_name': 'v1.0.1',
        'assets': [
          {
            'name': 'openote-1.0.1-windows-x64-setup.exe.sha256',
            'browser_download_url': 'https://example.com/sum'
          },
        ],
      })!;
      expect(u.windowsSetupUrl, isNull);
    });

    test('a file matches only its own digest', () async {
      final dir = Directory.systemTemp.createTempSync('onote_sum_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final f = File('${dir.path}/x.bin')..writeAsBytesSync([1, 2, 3]);
      final good = sha256.convert([1, 2, 3]).toString();
      expect(await fileMatchesSha256(f, good), isTrue);
      expect(await fileMatchesSha256(f, good.toUpperCase()), isTrue);
      expect(await fileMatchesSha256(f, '0' * 64), isFalse,
          reason: 'a different file must not pass');
      expect(await fileMatchesSha256(File('${dir.path}/missing'), good), isFalse);
    });
  });

  group('release signature (#89)', () {
    // A throwaway keypair: the real private key is never in the repo.
    final signer = SigningKey.generate();
    final keys = [Uint8List.fromList(signer.verifyKey)];
    const name = 'openote-1.0.4-windows-x64-setup.exe';
    final digest = sha256.convert([1, 2, 3]).toString();
    final sums = Uint8List.fromList(utf8.encode(
        '${'a' * 64}  openote-1.0.4.zip\n$digest  $name\n'));
    Uint8List sign(Uint8List m) =>
        Uint8List.fromList(signer.sign(m).signature);
    final info = UpdateInfo(
      version: '1.0.4',
      pageUrl: 'https://example.com',
      windowsSetupUrl: 'https://example.com/$name',
      windowsSetupName: name,
      sumsUrl: 'https://example.com/SHA256SUMS',
      sumsSigUrl: 'https://example.com/SHA256SUMS.sig',
    );

    Future<String?> run(
            {Uint8List? sumsBytes, Uint8List? sig, UpdateInfo? i}) =>
        fetchVerifiedInstallerSha256(i ?? info,
            keys: keys,
            fetch: (url) async =>
                url.endsWith('.sig') ? (sig ?? sign(sums)) : (sumsBytes ?? sums));

    test('a signed file that lists the installer gives its digest', () async {
      expect(await run(), digest);
    });

    test('a bad signature is refused', () async {
      final bad = sign(sums)..[0] ^= 1;
      expect(await run(sig: bad), isNull);
    });

    test('sums edited after signing are refused', () async {
      final edited = Uint8List.fromList(
          utf8.encode(utf8.decode(sums).replaceFirst(digest, 'b' * 64)));
      expect(await run(sumsBytes: edited, sig: sign(sums)), isNull);
    });

    test('a signature from another key is refused', () async {
      final other = SigningKey.generate();
      final sig = Uint8List.fromList(other.sign(sums).signature);
      expect(await run(sig: sig), isNull);
    });

    test('a wrong-length signature is refused, not thrown', () async {
      expect(await run(sig: Uint8List(10)), isNull);
      expect(await run(sig: Uint8List(0)), isNull);
    });

    test('a validly signed file that does not list the installer is refused',
        () async {
      final other = UpdateInfo(
          version: '1.0.4',
          pageUrl: 'x',
          windowsSetupName: 'something-else-setup.exe',
          sumsUrl: info.sumsUrl,
          sumsSigUrl: info.sumsSigUrl);
      expect(await run(i: other), isNull);
    });

    test('a release without signed sums, or an unreachable one, is refused',
        () async {
      final unsigned = UpdateInfo(
          version: '1.0.4',
          pageUrl: 'x',
          windowsSetupName: name,
          sumsUrl: info.sumsUrl);
      expect(await run(i: unsigned), isNull);
      expect(
          await fetchVerifiedInstallerSha256(info,
              keys: keys, fetch: (_) async => null),
          isNull);
    });

    test('a signature made by the release workflow (OpenSSL) verifies', () {
      // `openssl pkeyutl -sign -rawin` over these exact bytes, with a
      // throwaway key: proves pinenacl accepts what CI produces.
      Uint8List hex(String h) => Uint8List.fromList([
            for (var i = 0; i < h.length; i += 2)
              int.parse(h.substring(i, i + 2), radix: 16)
          ]);
      final sums = Uint8List.fromList(utf8.encode(
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'
          '  openote-9.9.9-windows-x64-setup.exe\n'));
      final key = [
        hex('57a3392c143ae7f4052924bff0b4f823804af7490e36fa81c1090bb8e2257eb1')
      ];
      final sig = hex(
          '6b8faca8cda58d311937875f8e451734ba0c5051292eaa7329108d2e59aada26'
          'd842c836c813e6fb7b0b7b40748166431b2b2862af07f1bc7ad64657773b7503');
      expect(verifyReleaseSignature(sums, sig, keys: key), isTrue);
      expect(verifyReleaseSignature(sums, sig), isFalse,
          reason: 'not signed by the real keys');
      final tampered = Uint8List.fromList(sums)..[0] ^= 1;
      expect(verifyReleaseSignature(tampered, sig, keys: key), isFalse);
    });

    test('the keys built in are the ones in packaging/signing', () {
      String raw(String file) {
        final pem = File('../packaging/signing/$file').readAsStringSync();
        final b64 = pem.split('\n').firstWhere(
            (l) => l.isNotEmpty && !l.startsWith('-----'));
        return base64
            .decode(b64)
            .sublist(12)
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join();
      }

      String hex(Uint8List k) =>
          k.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      expect([for (final k in kReleaseSigningKeys) hex(k)], [
        raw('openote-signing.pub.pem'),
        raw('openote-spare.pub.pem'),
      ]);
    });
  });
}
