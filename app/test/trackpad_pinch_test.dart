// The two ways a viewer is pinched: two fingers on a touchpad, and two on a
// screen. Each becomes one zoom about a point, and nothing else.
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/trackpad_pinch.dart';

void main() {
  group('touchpad', () {
    test('a changed scale is a pinch, and the shift with it is dropped', () {
      final p = TrackpadPinch()..start();
      final e = PointerPanZoomUpdateEvent(
          position: const Offset(300, 200),
          pan: const Offset(40, 30),
          panDelta: const Offset(40, 30),
          scale: 1.5);
      final r = p.read(e);
      expect(r.by, closeTo(1.5, 1e-9));
      expect(r.pan, Offset.zero,
          reason: 'on Windows that shift already stands for the zoom');
    });

    test('the same scale is an ordinary two-finger move', () {
      final p = TrackpadPinch()..start();
      final e = PointerPanZoomUpdateEvent(
          position: const Offset(300, 200),
          pan: const Offset(10, 5),
          panDelta: const Offset(10, 5));
      final r = p.read(e);
      expect(r.by, isNull);
      expect(r.pan, const Offset(10, 5));
    });
  });

  group('touch', () {
    test('one finger is not a pinch', () {
      final t = TouchPinch()..down(1, const Offset(100, 100));
      expect(t.active, isFalse);
      expect(t.scale, 1);
    });

    test('two fingers moving apart zoom in about the point between them', () {
      final t = TouchPinch()
        ..down(1, const Offset(100, 100))
        ..down(2, const Offset(200, 100));
      expect(t.active, isTrue);
      expect(t.scale, 1);
      t
        ..move(1, const Offset(50, 100))
        ..move(2, const Offset(250, 100));
      expect(t.scale, closeTo(2, 1e-9));
      expect(t.focal, const Offset(150, 100));
    });

    test('together they zoom out, and lifting one ends the pinch', () {
      final t = TouchPinch()
        ..down(1, const Offset(0, 0))
        ..down(2, const Offset(100, 0))
        ..move(2, const Offset(50, 0));
      expect(t.scale, closeTo(.5, 1e-9));
      t.up(2);
      expect(t.active, isFalse);
      expect(t.scale, 1);
    });

    test('fingers that began on top of each other give no wild scale', () {
      final t = TouchPinch()
        ..down(1, const Offset(100, 100))
        ..down(2, const Offset(101, 100))
        ..move(2, const Offset(400, 100));
      expect(t.scale, 1);
    });
  });
}
