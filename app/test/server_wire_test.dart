// The server's wire format in the app, against the same vectors the server
// passes (docs/specs/vectors/15/, spec 15 §17). Step 7a of
// docs/server/13-app-sync-plan.md.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/core/bytes.dart';
import 'package:openote/sync/server_wire.dart';

Map<String, dynamic> _vectors(String name) => jsonDecode(File(
        p.join(Directory.current.path, '..', 'docs', 'specs', 'vectors', '15',
            '$name.json'))
    .readAsStringSync()) as Map<String, dynamic>;

List<Map<String, dynamic>> _cases(Map<String, dynamic> v) =>
    (v['cases'] as List).cast<Map<String, dynamic>>();

Uint8List _hex(String h) => Uint8List.fromList(
    [for (var i = 0; i < h.length; i += 2) int.parse(h.substring(i, i + 2), radix: 16)]);

void main() {
  group('frames (spec 15 §6.1)', () {
    final v = _cases(_vectors('frames'));

    test('every valid case decodes to its header and body', () {
      var checked = 0;
      for (final c in v) {
        if (c['valid'] == false) continue;
        final bytes = unb64url(c['frame'] as String? ?? c['stream'] as String);
        final frames = decodeFrames(bytes);
        if (c.containsKey('header')) {
          expect(frames, hasLength(1), reason: c['name'] as String);
          expect(frames.single.header, c['header'], reason: c['name'] as String);
          final body = c['body'] as String?;
          expect(b64url(frames.single.body), body ?? '',
              reason: c['name'] as String);
        }
        checked++;
      }
      expect(checked, greaterThanOrEqualTo(4));
    });

    test('a frame the app makes is byte for byte the vector', () {
      final c = v.firstWhere((c) => c['name'] == 'push with a deflated batch');
      final header = c['header'] as Map<String, dynamic>;
      final made = encodeFrame(header, unb64url(c['body'] as String));
      expect(b64url(made), c['frame']);
    });

    test('every invalid case is refused with the right error', () {
      var checked = 0;
      for (final c in v) {
        if (c['valid'] != false) continue;
        final bytes = unb64url(c['frame'] as String? ?? c['stream'] as String);
        expect(
            () => decodeFrames(bytes),
            throwsA(isA<WireError>().having(
                (e) => e.code, 'code', c['error'] ?? anything)),
            reason: c['name'] as String);
        checked++;
      }
      expect(checked, 3);
    });
  });

  group('batches (spec 15 §7.1)', () {
    final v = _cases(_vectors('batches'));

    test('each codec gives back the lines, and the digest is of the body', () {
      for (final c in v) {
        final body = unb64url(c['body'] as String);
        final lines = decodeBatch(c['codec'] as String, body);
        expect(lines, hasLength(c['lines'] ?? lines.length));
        final first = jsonDecode(lines.first) as Map;
        expect(first['seq'], c['firstSeq']);
        expect(b64url(sha256Bytes(body)), c['digest']);
      }
    });

    test('what the app deflates inflates to the same lines', () {
      final lines = [
        for (var i = 0; i < 500; i++) '{"seq":$i,"text":"Résumé ✓ $i"}'
      ];
      for (final deflate in [true, false]) {
        final b = encodeBatch(lines, deflate: deflate);
        expect(b.codec, deflate ? 'jsonl+deflate' : 'jsonl');
        expect(decodeBatch(b.codec, b.body), lines);
        expect(b.digest, b64url(sha256Bytes(b.body)));
      }
    });

    test('a body that inflates past the limit is refused, not held', () {
      final big = encodeBatch(['{"x":"${'a' * 200000}"}']);
      expect(big.body.length, lessThan(2000));
      expect(() => decodeBatch(big.codec, big.body, limit: 100000),
          throwsA(isA<WireError>().having((e) => e.code, 'code', 'too_large')));
    });

    test('unknown codecs, garbage and a missing last newline are refused', () {
      expect(() => decodeBatch('jsonl+zstd', Uint8List(3)),
          throwsA(isA<WireError>()));
      expect(() => decodeBatch('jsonl+deflate', Uint8List.fromList([1, 2, 3])),
          throwsA(isA<WireError>()));
      expect(
          () => decodeBatch(
              'jsonl', Uint8List.fromList(utf8.encode('{"seq":1}'))),
          throwsA(isA<WireError>()));
      expect(() => encodeBatch(['a\nb']), throwsA(isA<WireError>()));
    });
  });

  group('segments (spec 15 §8)', () {
    final v = _cases(_vectors('segments'));
    test('a good segment gives its batches; a bad one is refused', () {
      for (final c in v) {
        final file = unb64url(c['file'] as String);
        final digest = b64url(sha256Bytes(file));
        if (c['valid'] == false) {
          expect(() => decodeSegment(file, digest), throwsA(isA<WireError>()),
              reason: c['name'] as String);
        } else {
          final frames = decodeSegment(file, digest);
          expect(frames.map((f) => f.type).toSet(), {'batch'});
          if (c['positions'] is List) {
            expect(frames.map((f) => f.header['pos']).toList(), c['positions']);
          }
        }
      }
    });

    test('a segment that does not match its digest is refused', () {
      final file = unb64url(_cases(_vectors('segments')).first['file'] as String);
      expect(() => decodeSegment(file, b64url(sha256Bytes([1]))),
          throwsA(isA<WireError>()
              .having((e) => e.code, 'code', 'digest_mismatch')));
    });
  });

  group('keys and signatures (spec 15 §3.2, §4.3)', () {
    final v = _vectors('signatures');
    final key = DeviceKey.fromSeed(_hex(v['seed'] as String));

    test('the seed gives the vector public key', () {
      expect(b64url(key.publicKey), v['publicKey']);
    });

    test('signed requests: the text, the header and the signature match', () {
      for (final r
          in (v['requests'] as List).cast<Map<String, dynamic>>()) {
        if (r['valid'] == false) continue;
        final body = utf8.encode(r['body'] as String? ?? '');
        final text = signedRequestText(v['origin'] as String,
            r['method'] as String, r['path'] as String, r['time'] as int, body);
        expect(text, r['signedText'], reason: r['name'] as String);
        expect(
            signatureHeader(key, v['device'] as String, v['origin'] as String,
                r['method'] as String, r['path'] as String, r['time'] as int, body),
            r['header'],
            reason: r['name'] as String);
      }
    });

    test('the session challenge text and signature match', () {
      final s = v['session'] as Map<String, dynamic>;
      final text = sessionText(v['origin'] as String, s['nonce'] as String);
      expect(text, s['signedText']);
      expect(b64url(key.sign(utf8.encode(text))), s['signature']);
      expect(
          DeviceKey.verify(key.publicKey, utf8.encode(text),
              unb64url(s['signature'] as String)),
          isTrue);
    });

    test('a new key survives being kept as its seed', () {
      final k = DeviceKey.generate();
      final again = DeviceKey.fromSeed(k.seed);
      expect(again.publicKey, k.publicKey);
      expect(k.seed, hasLength(32));
      expect(k.publicKey, hasLength(32));
    });
  });

  test('a token says when it runs out, past 2038 too', () {
    for (final c in _cases(_vectors('tokens'))) {
      final t = c['token'] as String?;
      if (t == null || c['valid'] != true) continue;
      expect(tokenExpires(t), (c['payload'] as Map)['exp']);
    }
    expect(tokenExpires('nonsense'), isNull);
  });

  group('addresses', () {
    test('https is the default, and the port only when not standard', () {
      expect(serverOrigin('notes.school.example'), 'https://notes.school.example');
      expect(serverOrigin(' HTTPS://Notes.School.Example:443/ '),
          'https://notes.school.example');
      expect(serverOrigin('https://notes.example:8443/x'),
          'https://notes.example:8443');
    });

    test('plain http only for this device and private networks', () {
      expect(serverOrigin('http://127.0.0.1:8787'), 'http://127.0.0.1:8787');
      expect(serverOrigin('http://localhost:8787'), 'http://localhost:8787');
      expect(serverOrigin('http://192.168.1.20:8787'), 'http://192.168.1.20:8787');
      expect(serverOrigin('http://172.20.0.5'), 'http://172.20.0.5');
      expect(serverOrigin('http://172.40.0.5'), isNull);
      expect(serverOrigin('http://notes.school.example'), isNull);
      expect(serverOrigin('ftp://notes.example'), isNull);
      expect(serverOrigin('https://user:pw@notes.example'), isNull);
      expect(serverOrigin(''), isNull);
    });

    test('codes: any case, one dash or space', () {
      expect(normaliseCode('kq7m-2xhp'), 'KQ7M2XHP');
      expect(normaliseCode('KQ7M 2XHP'), 'KQ7M2XHP');
      expect(normaliseCode('KQ7M2XH'), isNull);
      expect(normaliseCode('KQ7M-2XH0'), isNull);
      expect(normaliseCode('482 916'), '482916');
      expect(normaliseCode('482-916'), '482916');
      expect(normaliseCode('482916'), '482916');
      expect(normaliseCode('48291'), isNull);
      expect(normaliseCode('482 9167'), '4829167');
      expect(normaliseCode('482 9166'), isNull); // the check digit is wrong
      expect(normaliseCode('428 9167'), isNull); // two digits swapped
    });
  });
}
