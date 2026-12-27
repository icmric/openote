import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/ui/dock_layout.dart';

void main() {
  test('a side edge shows one thing at a time', () {
    final d = DockLayout<String>();
    d.dock('study', DockEdge.right);
    d.dock('planner', DockEdge.right);
    expect(d.shown(DockEdge.right), 'planner');
    expect(d.edgeOf('study'), isNull);
  });

  test('two side panels and the bottom open together', () {
    final d = DockLayout<String>()
      ..dock('outline', DockEdge.left)
      ..dock('study', DockEdge.right)
      ..dock('tags', DockEdge.bottom)
      ..dock('links', DockEdge.bottom);
    expect(d.open, ['outline', 'study', 'links']);
    expect(d.tabs(DockEdge.bottom), ['tags', 'links']);
  });

  test('moving an item leaves its old edge', () {
    final d = DockLayout<String>()
      ..dock('tags', DockEdge.bottom)
      ..dock('links', DockEdge.bottom)
      ..dock('links', DockEdge.left);
    expect(d.tabs(DockEdge.bottom), ['tags']);
    expect(d.shown(DockEdge.bottom), 'tags');
    expect(d.shown(DockEdge.left), 'links');
  });

  test('saved layout round-trips and drops unknown names', () {
    final d = DockLayout<String>()
      ..dock('a', DockEdge.left)
      ..dock('b', DockEdge.bottom);
    final back = DockLayout.fromJson<String>(
        d.toJson((s) => s), (n) => n == 'a' || n == 'b' ? n : null);
    expect(back.shown(DockEdge.left), 'a');
    expect(back.shown(DockEdge.bottom), 'b');
    final gone = DockLayout.fromJson<String>(d.toJson((s) => s), (n) => null);
    expect(gone.open, isEmpty);
    expect(DockLayout.fromJson<String>('junk', (n) => n).open, isEmpty);
  });

  test('an item saved on two edges keeps one', () {
    final d = DockLayout<String>(edges: {
      DockEdge.left: ['x'],
      DockEdge.right: ['x'],
    }, shown: {
      DockEdge.right: 'x'
    });
    expect(d.edgeOf('x'), DockEdge.left);
    expect(d.shown(DockEdge.right), isNull);
  });

  test('snap zones', () {
    const area = Size(1000, 600);
    expect(dockEdgeAt(const Offset(500, 300), area), isNull);
    expect(dockEdgeAt(const Offset(990, 300), area), DockEdge.right);
    expect(dockEdgeAt(const Offset(5, 300), area), DockEdge.left);
    expect(dockEdgeAt(const Offset(990, 590), area), DockEdge.bottom);
    expect(dockZone(DockEdge.right, area).right, 1000);
  });
}
