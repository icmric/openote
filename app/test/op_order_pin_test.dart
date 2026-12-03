// The last tie-break of the total order is portable (sync-core-progress.md,
// "Conflict copies are merged"): two different ops under one
// `(lamport, device, seq)` order by the SHA-256 of their log lines, compared
// byte by byte. Any reader (this app on any Dart version, or a server in
// TypeScript) must get this order from these lines. The hashes and the order
// below are pinned: if this test fails, the order changed, and every notebook
// with two installs writing as one device would replay differently.
import 'package:crypto/crypto.dart';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';

String _line(String text) =>
    '{"v":1,"dev":"twin","seq":2,"lc":7,"ts":0,"enc":"none","op":"block.set",'
    '"d":{"pageId":"p","block":{"id":"b","type":"text",'
    '"content":{"text":"$text"}}}}';

/// SHA-256 of each line's UTF-8 bytes, worked out outside Dart.
const _pinned = {
  'left': 'a6e82bb6be6d52deaf693644cb67019b7cc035c6d5d89e9c4335d4655d767602',
  'right': '0d8269f8562598cea0b7ab2938b2c42a6211234487bad1c8cddc06f5e80566cb',
  'Größe ✓': '4324420aa565a14bd8ff91019f0159b72525d89cae545ac0bdd38a9e631b97dd',
};

String _text(Op o) =>
    ((o.map['block'] as Map)['content'] as Map)['text'] as String;

void main() {
  test('the pinned hashes are the SHA-256 of the lines', () {
    for (final e in _pinned.entries) {
      expect(sha256.convert(utf8.encode(_line(e.key))).toString(), e.value);
    }
  });

  test('ops under one stamp order by the SHA-256 of their lines', () {
    for (final order in [
      ['left', 'right', 'Größe ✓'],
      ['Größe ✓', 'left', 'right'],
      ['right', 'Größe ✓', 'left'],
    ]) {
      final ops = [for (final t in order) Op.decode(_line(t))!]
        ..sort(Op.compare);
      expect([for (final o in ops) _text(o)], ['right', 'Größe ✓', 'left']);
    }
  });

  test('a line read with a carriage return is the same op', () {
    final a = Op.decode(_line('left'))!;
    final b = Op.decode('${_line('left')}\r')!;
    expect(Op.compare(a, b), 0);
    expect(Op.compare(b, Op.decode(_line('right'))!), greaterThan(0));
  });

  test('every arrival order replays to the op with the highest hash', () {
    for (final order in [
      ['left', 'right', 'Größe ✓'],
      ['right', 'left', 'Größe ✓'],
      ['Größe ✓', 'right', 'left'],
    ]) {
      final m = Materializer();
      for (final t in order) {
        m.apply(Op.decode(_line(t))!);
      }
      final box = m.pages['p']!.blocks['b']!;
      expect((box['content'] as Map)['text'], 'left');
    }
  });

  test('an op made here orders as the line it is written as', () {
    final made = Op(
        device: 'twin',
        seq: 2,
        lamport: 7,
        timestamp: 0,
        kind: OpKind.blockSet,
        data: {
          'pageId': 'p',
          'block': {
            'id': 'b',
            'type': 'text',
            'content': {'text': 'left'}
          }
        });
    expect(made.encode(), _line('left'));
    expect(Op.compare(made, Op.decode(_line('left'))!), 0);
    expect(Op.compare(made, Op.decode(_line('right'))!), greaterThan(0));
  });

  // ADR-0009 §7: nothing that decides which ops are one op rests on the Dart
  // VM's string hash. Sets of ops compare the lines themselves.
  test('two ops under one stamp are two entries in a set of stamps', () {
    final a = Op.decode(_line('left'))!;
    final b = Op.decode(_line('right'))!;
    final again = Op.decode('${_line('left')}\r')!;
    final seen = <OpStamp>{stampOf(a)};
    expect(seen.add(stampOf(b)), isTrue);
    expect(seen.add(stampOf(again)), isFalse);
    expect(stampOf(a).line, a.line);
  });
}
