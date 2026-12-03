// Handwriting duplicated many times made a page crawl once (the demo
// notebook: 20 strokes became 400, then 8,000). The cause is fixed at the
// source (ink_off_screen_save_test.dart); these hold the two things around it:
// a page that already has exact repeats is put right as it is read, without
// touching a stroke that is different, and the multiplying never starts again.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/ink/ink_codec.dart';
import 'package:openote/ink/ink_storage.dart';
import 'package:openote/model/models.dart';

void main() {
  Stroke stroke(double x, {String color = '#211F1B', double size = 2}) =>
      Stroke(
        tool: 'pen',
        colorHex: color,
        size: size,
        x: [x, x + 10, x + 20],
        y: [100, 105, 110],
        p: const [1, 1, 1],
        t: const [0, 1, 2],
      );

  Block ink(List<Stroke> strokes, {bool loose = false}) => Block(
        type: BlockType.ink,
        x: 0,
        y: 0,
        content: {
          'strokes': [for (final s in strokes) s.toJson()],
          if (loose) 'loose': true,
        },
      );

  late Map<String, Uint8List> store;
  String put(Uint8List bytes) {
    final hash = 'sha256:${bytes.length}:'
        '${bytes.fold<int>(7, (a, v) => (a * 31 + v) & 0xffffff)}';
    store[hash] = bytes;
    return hash;
  }

  setUp(() => store = {});

  int strokeCount(List<Block> blocks) => blocks
      .where((b) => b.type == BlockType.ink)
      .fold(0, (n, b) => n + ((b.content['strokes'] as List?)?.length ?? 0));

  group('the cap is per blob and fails safe', () {
    test('a blob over the cap blanks that block only, and keeps its reference',
        () {
      final big = ink([for (var i = 0; i < 200; i++) stroke(i * 30.0)]);
      final small = ink([stroke(5)]);
      final saved = InkStorage.persistAll([big, small], put);
      final old = InkCodec.maxPayloadBytes;
      addTearDown(() => InkCodec.maxPayloadBytes = old);
      InkCodec.maxPayloadBytes = 64; // below the big blob, above the small
      final opened =
          InkStorage.workingAll(saved, (h) => store[h]);
      expect(opened, hasLength(2));
      final blanked = opened.firstWhere((b) => b.id == big.id);
      expect((blanked.content['strokes'] as List), isEmpty);
      expect(blanked.content['ink'], isNotNull,
          reason: 'the reference survives, so nothing is lost');
      // And saved again it is written back as the reference it was.
      final again = InkStorage.persistAll(opened, put);
      final back = again.firstWhere((b) => b.id == big.id);
      expect(back.content['ink'], saved.firstWhere((b) => b.id == big.id).content['ink']);
      expect(back.content['strokes'], isNull);
    });
  });

  group('exact repeats are collapsed as the page is read', () {
    test('forty copies of one drawing open as one', () {
      final one = ink([for (var i = 0; i < 5; i++) stroke(i * 30.0)]);
      final copies = [
        for (var i = 0; i < 40; i++) Block.fromJson(one.toJson()..['id'] = 'c$i')
      ];
      final opened = InkStorage.workingAll(copies, (h) => store[h]);
      expect(strokeCount(opened), 5);
      expect(opened, hasLength(1));
    });

    test('loose strokes repeated are collapsed to one each', () {
      final a = ink([stroke(0)], loose: true);
      final b = ink([stroke(50)], loose: true);
      final page = [
        a,
        b,
        Block.fromJson(a.toJson()..['id'] = 'a2'),
        Block.fromJson(b.toJson()..['id'] = 'b2'),
        Block.fromJson(a.toJson()..['id'] = 'a3'),
      ];
      expect(strokeCount(InkStorage.workingAll(page, (h) => store[h])), 2);
    });

    test('a stroke that differs in any way is never touched', () {
      final base = ink([stroke(0)]);
      Block variant(Stroke s, String id) =>
          Block.fromJson((ink([s])).toJson()..['id'] = id);
      final page = [
        base,
        variant(stroke(0, color: '#FF0000'), 'v1'), // colour
        variant(stroke(0, size: 3), 'v2'), // size
        variant(stroke(0.5), 'v3'), // position
        Block.fromJson(base.toJson()
          ..['id'] = 'v4'
          ..['x'] = 40), // the same strokes, somewhere else
      ];
      expect(InkStorage.workingAll(page, (h) => store[h]), hasLength(5));
    });

    test('a page with nothing repeated comes back as the same list', () {
      final page = [ink([stroke(0)]), ink([stroke(50)])];
      expect(identical(InkStorage.workingAll(page, (h) => store[h]), page),
          isTrue);
    });
  });

  group('saving a closed page over and over does not multiply it', () {
    List<Block> cycle(List<Block> stored) => InkStorage.persistAll(
        InkStorage.workingAll(stored, (h) => store[h]), put);

    test('loose strokes, groups and a mix, ten times', () {
      var page = InkStorage.persistAll([
        ink([for (var i = 0; i < 20; i++) stroke(i * 30.0)], loose: true),
        ink([for (var i = 0; i < 6; i++) stroke(i * 11.0 + 1)]),
        ink([stroke(500)]),
      ], put);
      int count(List<Block> stored) =>
          strokeCount(InkStorage.workingAll(stored, (h) => store[h]));
      final before = count(page);
      expect(before, 27);
      for (var i = 0; i < 10; i++) {
        page = cycle(page);
        expect(count(page), before, reason: 'cycle $i');
      }
    });
  });
}
