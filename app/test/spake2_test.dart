// SPAKE2 against a separate implementation (tool/make_spake2_vectors.py), and
// the messages it must refuse.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/spake2.dart';

Uint8List hex(String h) => Uint8List.fromList(
    [for (var i = 0; i < h.length; i += 2) int.parse(h.substring(i, i + 2), radix: 16)]);

void main() {
  final cases = (jsonDecode(
          File('test/fixtures/spake2_vectors.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();

  test('gives the messages and keys the Python package gives', () {
    expect(cases.length, greaterThan(10));
    for (final c in cases) {
      final a = Spake2(
          password: utf8.encode(c['passwordA'] as String),
          first: true,
          idFirst: utf8.encode(c['idA'] as String),
          idSecond: utf8.encode(c['idBofA'] as String),
          debugSecret: BigInt.parse(c['secretA'] as String));
      final b = Spake2(
          password: utf8.encode(c['passwordB'] as String),
          first: false,
          idFirst: utf8.encode(c['idA'] as String),
          idSecond: utf8.encode(c['idB'] as String),
          debugSecret: BigInt.parse(c['secretB'] as String));
      expect(a.message, hex(c['messageA'] as String));
      expect(b.message, hex(c['messageB'] as String));
      expect(a.finish(b.message), hex(c['keyA'] as String));
      expect(b.finish(a.message), hex(c['keyB'] as String));
      final same = c['passwordA'] == c['passwordB'] && c['idB'] == c['idBofA'];
      expect(c['keyA'] == c['keyB'], same);
    }
  });

  Spake2 side(bool first) => Spake2(
      password: utf8.encode('4XH9T'),
      first: first,
      idFirst: const [1],
      idSecond: const [2]);

  test('two fresh runs agree, and never repeat a message', () {
    final a = side(true), b = side(false);
    expect(a.finish(b.message), b.finish(a.message));
    expect(side(true).message, isNot(side(true).message));
  });

  test('refuses points that are not in the group, and its own message', () {
    final bad = <Uint8List>[
      Uint8List(32), // order 4
      Uint8List(31),
      Uint8List.fromList([1, ...List.filled(31, 0)]), // the zero point
      // -1: order 2
      hex('ecffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f'),
      // order 8
      hex('26e8958fc2b227b045c3f489f2ef98f0d5dfac05d3c63339b13802886d53fc05'),
      hex('c7176a703d4dd84fba3c0b760d10670f2a2053fa2c39ccc64ec7fd7792ac037a'),
      // y not below p
      hex('eeffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f'),
      hex('0200000000000000000000000000000000000000000000000000000000000000'),
    ];
    for (final m in bad) {
      expect(() => side(true).finish(m), throwsA(isA<Spake2Refused>()));
    }
    final a = side(true);
    expect(() => a.finish(a.message), throwsA(isA<Spake2Refused>()));
  });

  test('is used once', () {
    final a = side(true), b = side(false);
    a.finish(b.message);
    expect(() => a.finish(b.message), throwsStateError);
  });
}
