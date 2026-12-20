// Other people on a server notebook's page (spec 15 §10, style guide §7m):
// what is read from the server, what is sent, and at what pace.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/presence_layer.dart';
import 'package:openote/model/models.dart';
import 'package:openote/sync/server_presence.dart';

const _page = '0198f3c2-0000-7000-8000-0000000000a1';
const _box = '0198f3c2-0000-7000-8000-0000000000b1';

void main() {
  final now = DateTime(2026, 12, 19, 9);

  test('a here with no page or device is nothing, and nothing is guessed', () {
    expect(Presence.fromMessage({'device': 'd', 'x': 0, 'y': 0}, now: now),
        isNull);
    final p = Presence.fromMessage(
        {'device': 'd', 'page': _page, 'box': null, 'x': 3, 'y': -1},
        now: now)!;
    expect([p.x, p.y], [1, 0]);
    expect(p.isCaret, isFalse);
    expect(p.name, isNull);
  });

  test(
      'what is sent: only ids the server takes, places rounded and kept '
      'to the box or the page', () {
    expect(const HereNow(page: 'not-a-uuid', x: 0, y: 0).toMessage(), isNull);
    final caret = const HereNow(
            page: _page,
            box: _box,
            x: 0.5,
            y: 0.5,
            bx: 10.04,
            by: 3.96,
            h: 18,
            px: 1,
            py: 1)
        .toMessage()!;
    expect(caret['bx'], 10.0);
    expect(caret['by'], 4.0);
    // A pointer moved while the caret shows goes along with it.
    expect([caret['px'], caret['py']], [1.0, 1.0]);
    final typing = const HereNow(
            page: _page, box: _box, x: 0.5, y: 0.5, bx: 10, by: 4, h: 18)
        .toMessage()!;
    expect(typing.containsKey('px'), isFalse);
    // A box with an id of its own (imported) is sent as no box.
    final odd =
        const HereNow(page: _page, box: 'x', x: 0, y: 0, bx: 1, px: 5, py: 6)
            .toMessage()!;
    expect(odd['box'], isNull);
    expect(odd.containsKey('bx'), isFalse);
    expect([odd['px'], odd['py']], [5.0, 6.0]);
  });

  test(
      'the pace: at most one in the gap, the latest wins, nothing while '
      'still, and a repeat to stay present', () async {
    final sent = <Map<String, dynamic>>[];
    var up = false;
    final s = HereSender((m) {
      if (!up) return false;
      sent.add(m);
      return true;
    },
        gap: const Duration(milliseconds: 40),
        repeat: const Duration(milliseconds: 120));
    HereNow at(double x) => HereNow(page: _page, x: x, y: 0, px: x, py: 0);
    // Not connected yet: kept, and sent on connecting.
    s.here(at(0.1));
    expect(sent, isEmpty);
    up = true;
    s.connected();
    expect(sent.single['x'], 0.1);
    // Three moves inside the gap: one more message, the last place.
    s.here(at(0.2));
    s.here(at(0.3));
    s.here(at(0.4));
    expect(sent, hasLength(1));
    // sleep-ok: the gap, a real timer under test
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(sent, hasLength(2));
    expect(sent.last['x'], 0.4);
    // The same place again sends nothing.
    s.here(at(0.4));
    // sleep-ok: the gap, a real timer under test
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(sent, hasLength(2));
    // Still: the last place again after the repeat time.
    // sleep-ok: the repeat, a real timer under test
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(sent, hasLength(3));
    expect(sent.last['x'], 0.4);
    s.away();
    // sleep-ok: no repeat after away, a real timer under test
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(sent, hasLength(3));
    s.dispose();
  });

  test(
      'a caret follows its box; a pointer uses its page place, then the '
      'fractions', () {
    final block = Block(
        id: _box, type: BlockType.text, x: 100, y: 200, w: 300, content: {});
    final blocks = {_box: block};
    Presence p(Map<String, dynamic> m) => Presence.fromMessage(
        {'device': 'd', 'page': _page, 'x': 0.5, 'y': 0.25, ...m},
        now: now)!;
    expect(
        presencePlace(
            p({'box': _box, 'bx': 10, 'by': 5}), blocks, const Size(800, 1000)),
        const Offset(110, 205));
    expect(
        presencePlace(p({'px': 30, 'py': 40}), blocks, const Size(800, 1000)),
        const Offset(30, 40));
    // A box this device does not have: the fractions, not a guess.
    expect(
        presencePlace(p({'box': 'other', 'bx': 10, 'by': 5}), blocks,
            const Size(800, 1000)),
        const Offset(400, 250));
  });

  test("a person's colour is the same every time and one of the eight", () {
    final a = personHue('Ann Lee');
    expect(personHue('Ann Lee'), a);
    final many = {
      for (final n in ['Ann', 'Ben', 'Cal', 'Dee', 'Eve', 'Fay', 'Gus', 'Hal'])
        personHue(n)
    };
    expect(many.length, greaterThan(2));
  });
}
