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
