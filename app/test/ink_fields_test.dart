// S9 (ADR-0009 §6): per-stroke fields, in JSON and in the ink blob (layout
// version 2), with fields this build does not know kept and written back.
//
// The decode corpus in test/fixtures/ink_layout/ holds blobs and the strokes
// they must give, so a web viewer can check itself against the same bytes.
// To add a case, add it below and run
//   ONOTE_WRITE_CONFORMANCE=1 flutter test test/ink_fields_test.dart
// which writes only files that do not exist yet.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/ink/ink_codec.dart';
import 'package:openote/model/models.dart';

const _dir = 'test/fixtures/ink_layout';

Stroke pen(double x, {Map<String, Object?> fields = const {}}) => Stroke(
      id: 'not-stored',
      tool: 'pen',
      colorHex: '#224466',
      size: 2,
      x: [x, x + 4, x + 8],
      y: [10, 12, 15],
      p: [0.5, 0.6, 0.7],
      strokeStart: 1700000000000 + x.toInt(),
      fields: fields,
    );

Uint8List enc(List<Stroke> s, {int version = 1}) =>
    InkCodec.encode(s, originX: 0, originY: 0, version: version);

List<Stroke> dec(Uint8List b) => InkCodec.decode(b, originX: 0, originY: 0);

/// A stroke as the corpus states it: what a reader must give, ids aside.
Map<String, dynamic> shown(Stroke s) => s.toJson()..remove('id');

/// A version 2 blob with one tag no build knows yet (tag 9), written by hand
/// from [enc]'s bytes: the reader must keep it.
Uint8List withUnknownTag() {
  final base = enc([
    pen(0, fields: {'by': 'dev-a'})
  ], version: 2);
  // Undeflated (small), so the fields are the last bytes: count 1, tag 1,
  // length 5, "dev-a". Replace with count 2 and add tag 9, length 2, 0x2A 0x2B.
  expect(base[5], 0, reason: 'small blobs are not deflated');
  final tail = [1, 1, 5, ...utf8.encode('dev-a')];
  final at = base.length - tail.length;
  expect(base.sublist(at), tail);
  return Uint8List.fromList([
    ...base.sublist(0, at),
    2, 1, 5, ...utf8.encode('dev-a'), 9, 2, 0x2A, 0x2B,
  ]);
}

final Map<String, (String, Uint8List Function())> _cases = {
  'v1_plain': (
    'Layout 1, as every build writes it: no per-stroke fields.',
    () => enc([pen(0), pen(20)]),
  ),
  'v2_fields': (
    'Layout 2: the device that drew a stroke, when it was added, and another field kept as JSON.',
    () => enc([
          pen(0, fields: {'by': 'dev-a', 'at': 1700000000123}),
          pen(20),
          pen(40, fields: {'by': 'dev-b', 'note': 'kept'}),
        ], version: 2),
  ),
  'v2_unknown_tag': (
    'Layout 2 with a tag this build does not know: kept as #9 in base64, and written back unchanged.',
    withUnknownTag,
  ),
};

void main() {
  test('fields ride in JSON, and unknown keys are kept', () {
    final s = Stroke.fromJson({
      ...pen(0).toJson(),
      'by': 'dev-a',
      'at': 5,
      'fromTheFuture': {'x': 1}
    });
    expect(s.fields, {
      'by': 'dev-a',
      'at': 5,
      'fromTheFuture': {'x': 1}
    });
    expect(s.toJson()['fromTheFuture'], {'x': 1});
  });

  test('layout 2 is written only when allowed and some stroke has a field',
      () {
    final plain = [pen(0), pen(20)];
    expect(enc(plain, version: 2), enc(plain),
        reason: 'nothing to add: the bytes, and the name, stay the same');
    final marked = [
      pen(0, fields: {'by': 'dev-a'})
    ];
    expect(enc(marked)[4], 1, reason: 'the gate is closed: layout 1');
    expect(dec(enc(marked)).single.fields, isEmpty);
    expect(enc(marked, version: 2)[4], 2);
  });

  test('layout 2 gives back every field, and a big one deflates', () {
    final strokes = [
      for (var i = 0; i < 60; i++)
        pen(i * 10.0, fields: {'by': 'dev-${i % 3}', 'at': 1700000000000 + i})
    ];
    final bytes = enc(strokes, version: 2);
    expect(bytes[5], 1, reason: 'deflated');
    final back = dec(bytes);
    for (var i = 0; i < 60; i++) {
      expect(back[i].fields, strokes[i].fields);
    }
  });

  test('a tag no build knows is kept, and written back byte for byte', () {
    final bytes = withUnknownTag();
    final back = dec(bytes);
    expect(back.single.fields, {'by': 'dev-a', '#9': base64.encode([0x2A, 0x2B])});
    expect(enc(back, version: 2), bytes);
  });

  test('a blob claiming more fields than it holds is refused', () {
    final bytes = withUnknownTag();
    final cut = Uint8List.sublistView(bytes, 0, bytes.length - 3);
    expect(() => dec(cut), throwsFormatException);
  });

  // ── The decode corpus ──────────────────────────────────────────────────
  final write = Platform.environment['ONOTE_WRITE_CONFORMANCE'] == '1';
  for (final e in _cases.entries) {
    test('decode corpus: ${e.key}', () {
      final f = File(p.join(_dir, '${e.key}.json'));
      if (write && !f.existsSync()) {
        final bytes = e.value.$2();
        f
          ..parent.createSync(recursive: true)
          ..writeAsStringSync('${const JsonEncoder.withIndent('  ').convert({
                'about': e.value.$1,
                'origin': [0, 0],
                'bytes': base64.encode(bytes),
                'strokes': [for (final s in dec(bytes)) shown(s)],
              })}\n');
      }
      expect(f.existsSync(), isTrue,
          reason: 'run with ONOTE_WRITE_CONFORMANCE=1 to write a new case');
      final c = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final bytes = base64.decode(c['bytes'] as String);
      expect(jsonEncode([for (final s in dec(bytes)) shown(s)]),
          jsonEncode(c['strokes']));
      // And what this build writes for them is the same bytes.
      expect(enc(dec(bytes), version: 2), bytes);
    });
  }
}
