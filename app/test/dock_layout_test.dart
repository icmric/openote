import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/ui/dock_layout.dart';

void main() {
  test('an edge holds several things and shows them all', () {
    final d = DockLayout<String>();
    d.dock('study', DockEdge.right);
    d.dock('planner', DockEdge.right);
    expect(d.items(DockEdge.right), ['study', 'planner']);
    expect(d.open, ['study', 'planner']);
  });

  test('every edge can hold several, and they open together', () {
    final d = DockLayout<String>()
      ..dock('outline', DockEdge.left)
      ..dock('study', DockEdge.right)
      ..dock('tags', DockEdge.bottom)
      ..dock('links', DockEdge.bottom);
    expect(d.open, ['outline', 'study', 'tags', 'links']);
    expect(d.items(DockEdge.bottom), ['tags', 'links']);
  });

  test('docking at a place puts it there', () {
    final d = DockLayout<String>()
      ..dock('a', DockEdge.bottom)
      ..dock('b', DockEdge.bottom)
      ..dock('c', DockEdge.bottom, index: 1);
    expect(d.items(DockEdge.bottom), ['a', 'c', 'b']);
  });

  test('moving an item leaves its old edge', () {
    final d = DockLayout<String>()
      ..dock('tags', DockEdge.bottom)
      ..dock('links', DockEdge.bottom)
      ..dock('links', DockEdge.left);
    expect(d.items(DockEdge.bottom), ['tags']);
    expect(d.items(DockEdge.left), ['links']);
  });

  test('saved layout round-trips and drops unknown names', () {
    final d = DockLayout<String>()
      ..dock('a', DockEdge.left)
      ..dock('b', DockEdge.bottom);
    final back = DockLayout.fromJson<String>(
        d.toJson((s) => s), (n) => n == 'a' || n == 'b' ? n : null);
    expect(back.items(DockEdge.left), ['a']);
    expect(back.items(DockEdge.bottom), ['b']);
    final gone = DockLayout.fromJson<String>(d.toJson((s) => s), (n) => null);
    expect(gone.open, isEmpty);
    expect(DockLayout.fromJson<String>('junk', (n) => n).open, isEmpty);
  });

  test('an item saved on two edges keeps one', () {
    final d = DockLayout<String>(edges: {
      DockEdge.left: ['x'],
      DockEdge.right: ['x'],
    });
    expect(d.edgeOf('x'), DockEdge.left);
    expect(d.items(DockEdge.right), isEmpty);
  });

  test('snap zones', () {
    const area = Size(1000, 600);
    expect(dockEdgeAt(const Offset(500, 300), area), isNull);
    expect(dockEdgeAt(const Offset(990, 300), area), DockEdge.right);
    expect(dockEdgeAt(const Offset(5, 300), area), DockEdge.left);
    expect(dockEdgeAt(const Offset(990, 590), area), DockEdge.bottom);
    // Easy to reach: a share of the area, not a few pixels.
    expect(dockEdgeAt(const Offset(870, 300), area), DockEdge.right);
    expect(dockEdgeAt(const Offset(120, 300), area), DockEdge.left);
    expect(dockEdgeAt(const Offset(500, 480), area), DockEdge.bottom);
    expect(dockEdgeAt(const Offset(700, 300), area), isNull);
    expect(dockZone(DockEdge.right, area).right, 1000);
  });

  test('a window docks by its leading edge, wherever it was grabbed', () {
    const area = Size(1000, 600);
    // Grabbed in the middle: the pointer is 300 from the right, far from the
    // zone, but the window's right edge is already in it.
    const window = Rect.fromLTWH(560, 100, 400, 300);
    const pointer = Offset(760, 250);
    expect(dockEdgeAt(pointer, area), isNull);
    expect(
        dockEdgeForWindow(window, pointer, (x: 1, y: 0), area), DockEdge.right);
    // Going the other way the right edge means nothing; the left one leads.
    expect(dockEdgeForWindow(window, pointer, (x: -1, y: 0), area), isNull);
    expect(
        dockEdgeForWindow(const Rect.fromLTWH(40, 100, 400, 300),
            const Offset(240, 250), (x: -1, y: 0), area),
        DockEdge.left);
    // Dragged down, the bottom edge leads.
    expect(
        dockEdgeForWindow(const Rect.fromLTWH(300, 250, 400, 300),
            const Offset(500, 400), (x: 0, y: 1), area),
        DockEdge.bottom);
    // Not leaning either way: the pointer decides, as for a panel.
    expect(dockEdgeForWindow(window, pointer, (x: 0, y: 0), area), isNull);
    // Going up gives no top dock to reach for.
    expect(
        dockEdgeForWindow(const Rect.fromLTWH(300, 250, 400, 300),
            const Offset(500, 400), (x: 0, y: -1), area),
        isNull);
  });

  test('the edge a window was just pulled from is slow to catch it again', () {
    const area = Size(1600, 800);
    // Low down, 120 px up from the bottom, and 300 px in from the right.
    const p = Offset(1300, 680);
    expect(dockEdgeAt(p, area), DockEdge.bottom);
    expect(dockEdgeAt(p, area, reluctant: DockEdge.bottom), isNull,
        reason: 'the bottom no longer reaches this far up');
    // Near a corner the side wins over the bottom it came from.
    expect(
        dockEdgeAt(const Offset(1500, 700), area, reluctant: DockEdge.bottom),
        DockEdge.right);
    // Right at the bottom it still docks.
    expect(dockEdgeAt(const Offset(800, 795), area, reluctant: DockEdge.bottom),
        DockEdge.bottom);
    // Other edges are as they were.
    expect(
        dockEdgeAt(const Offset(1500, 400), area, reluctant: DockEdge.bottom),
        DockEdge.right);
  });
}
