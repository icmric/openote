/// **A touchpad's two fingers, told apart: moving, or pinching.**
///
/// Flutter reports both in the same event, and on Windows the movement it
/// reports during a pinch is mostly the pinch itself: Direct Manipulation
/// scales its content about the cursor, and the shift that takes comes along
/// as if the fingers had moved. Zooming about the cursor and then adding that
/// shift does it twice, so the page slides towards the cursor as it shrinks
/// and away from it as it grows.
///
/// So a sample is one or the other. A changed scale is a pinch, and zooming
/// about the cursor is all it asks for; the same scale as last time is an
/// ordinary move.
library;

import 'dart:ui' show Offset;

import 'package:flutter/gestures.dart' show PointerPanZoomUpdateEvent;

class TrackpadPinch {
  double _scale = 1;

  /// Two fingers came down.
  void start() => _scale = 1;

  /// What [e] asks for: how many times larger than at the last sample, or null
  /// when the fingers only moved, and then by how much.
  ({double? by, Offset pan}) read(PointerPanZoomUpdateEvent e) {
    if (e.scale <= 0 || e.scale == _scale) return (by: null, pan: e.panDelta);
    final by = e.scale / _scale;
    _scale = e.scale;
    return (by: by, pan: Offset.zero);
  }
}

/// **Two fingers on a screen, as one pinch.** Every finger that is down is
/// told to it; once two are, [scale] is how many times further apart they are
/// than when the second came down and [focal] is the point between them.
class TouchPinch {
  final Map<int, Offset> _at = {};
  double _start = 0;

  /// True while two fingers are down.
  bool get active => _at.length == 2;

  void down(int pointer, Offset at) {
    _at[pointer] = at;
    if (_at.length == 2) _start = _gap();
  }

  void move(int pointer, Offset at) {
    if (_at.containsKey(pointer)) _at[pointer] = at;
  }

  void up(int pointer) => _at.remove(pointer);

  double _gap() {
    final p = _at.values.toList();
    return (p[0] - p[1]).distance;
  }

  /// How far apart the two are now, against when they began. One while the
  /// fingers have not moved apart or together, or the start was too close to
  /// measure.
  double get scale => !active || _start < 8 ? 1 : _gap() / _start;

  /// The point between the two fingers.
  Offset get focal {
    final p = _at.values.toList();
    return (p[0] + p[1]) / 2;
  }
}
