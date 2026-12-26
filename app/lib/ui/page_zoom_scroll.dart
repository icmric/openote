/// **A page drawn at a zoom the reader picks**, for every view that shows a
/// page without editing it: *Earlier versions* and a notebook this device
/// can only read.
library;

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../canvas/trackpad_pinch.dart';
import '../theme/tokens.dart';
import 'icon_tap.dart';
import 'keyboard_map.dart' show keysIn;

/// A page drawn at a zoom the reader picks, scrolled both ways.
///
/// [child] is laid out at [content]'s size and scaled. It opens **fitted to
/// the width** (never above 100 %), as the view always was; a zoom chosen
/// since is kept until *Fit* (the percentage, or Ctrl+0) puts it back.
class PageZoomScroll extends StatefulWidget {
  const PageZoomScroll({
    super.key,
    required this.content,
    required this.decoration,
    required this.child,
  });

  final Size content;
  final Decoration decoration;
  final Widget child;

  @override
  State<PageZoomScroll> createState() => _PageZoomScrollState();
}

class _PageZoomScrollState extends State<PageZoomScroll> {
  static const double _pad = 14;
  static const double _min = .1, _max = 4;
  static const double _step = 1.2;

  final _h = ScrollController();
  final _v = ScrollController();
  final _focus = FocusNode(debugLabel: 'page zoom');

  /// The viewport, to turn a wheel event's position into its own.
  final _viewportKey = GlobalKey();

  /// Null while fitted to the width.
  double? _zoom;

  /// The fitted scale for the last width laid out.
  double _fit = 1;

  /// Where the viewport is, for zooming about a point in it.
  Size _viewport = Size.zero;

  // A two-finger pinch on a touch screen, followed by hand: the scroll views
  // take one finger, and a scale recogniser would fight them for it.
  final Map<int, Offset> _touches = {};
  double? _pinchFrom;
  double _pinchZoom = 1;

  // A trackpad pinch reports its scale from the gesture's start.
  double _panZoomFrom = 1;
  final _pinch = TrackpadPinch();

  /// Where the last zoom puts the page and what it was about, with where that
  /// left it once a frame has done it. The next can come before then, and the
  /// page's edges can keep it from getting there: one about the same place
  /// goes on from where it should be, or it would drift.
  ({Offset to, Offset about, Offset? got})? _last;

  Offset get _scrolled => Offset(
      _h.hasClients ? _h.offset : 0, _v.hasClients ? _v.offset : 0);

  double get _scale => _zoom ?? _fit;

  @override
  void dispose() {
    _h.dispose();
    _v.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Zoom to [to], keeping the page point under [about] (in the viewport;
  /// its middle when null) where it is.
  void _zoomTo(double to, [Offset? about]) {
    final from = _scale;
    final next = to.clamp(_min, _max);
    if ((next - from).abs() < 1e-4) return;
    final at = about ?? _viewport.center(Offset.zero);
    final last = _last;
    final waiting = last != null && last.got == null;
    final was = last != null &&
            (waiting ||
                last.got == _scrolled && (last.about - at).distance < 1)
        ? last.to
        : _scrolled;
    final k = next / from;
    setState(() => _zoom = next);
    const pad = Offset(_pad, _pad);
    _last = (to: (was + at - pad) * k - at + pad, about: at, got: null);
    if (waiting) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final (:to, :about, got: _) = _last!;
      if (_h.hasClients) {
        _h.jumpTo(to.dx.clamp(0.0, _h.position.maxScrollExtent));
      }
      if (_v.hasClients) {
        _v.jumpTo(to.dy.clamp(0.0, _v.position.maxScrollExtent));
      }
      _last = (to: to, about: about, got: _scrolled);
    });
  }

  void _fitWidth() => setState(() => _zoom = null);

  void _onSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final keys = HardwareKeyboard.instance;
    if (!keys.isControlPressed && !keys.isMetaPressed) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      final dy = e.scrollDelta.dy;
      if (dy == 0) return;
      final box = _viewportKey.currentContext?.findRenderObject();
      _zoomTo(_scale * (dy < 0 ? _step : 1 / _step),
          box is RenderBox ? box.globalToLocal(e.position) : null);
    });
  }

  void _onDown(PointerDownEvent e) {
    if (e.kind != PointerDeviceKind.touch) return;
    _touches[e.pointer] = e.localPosition;
    if (_touches.length == 2) {
      final p = _touches.values.toList();
      _pinchFrom = (p[0] - p[1]).distance;
      _pinchZoom = _scale;
    }
  }

  void _onMove(PointerMoveEvent e) {
    if (!_touches.containsKey(e.pointer)) return;
    _touches[e.pointer] = e.localPosition;
    final from = _pinchFrom;
    if (_touches.length != 2 || from == null || from < 1) return;
    final p = _touches.values.toList();
    _zoomTo(_pinchZoom * (p[0] - p[1]).distance / from, (p[0] + p[1]) / 2);
  }

  void _onUp(PointerEvent e) {
    _touches.remove(e.pointer);
    if (_touches.length < 2) _pinchFrom = null;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    return LayoutBuilder(builder: (context, box) {
      _viewport = box.biggest;
      _fit = math.min(1.0, (box.maxWidth - 2 * _pad) / widget.content.width);
      final scale = _scale;
      final page = Container(
        width: widget.content.width * scale,
        height: widget.content.height * scale,
        decoration: widget.decoration,
        child: FittedBox(
          alignment: Alignment.topLeft,
          fit: BoxFit.contain,
          child: SizedBox.fromSize(size: widget.content, child: widget.child),
        ),
      );
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.equal, control: true): () =>
              _zoomTo(_scale * _step),
          const SingleActivator(LogicalKeyboardKey.add, control: true): () =>
              _zoomTo(_scale * _step),
          const SingleActivator(LogicalKeyboardKey.minus, control: true): () =>
              _zoomTo(_scale / _step),
          const SingleActivator(LogicalKeyboardKey.digit0, control: true):
              _fitWidth,
          // Cmd on a Mac, as for every other Ctrl chord in the app.
          const SingleActivator(LogicalKeyboardKey.equal, meta: true): () =>
              _zoomTo(_scale * _step),
          const SingleActivator(LogicalKeyboardKey.add, meta: true): () =>
              _zoomTo(_scale * _step),
          const SingleActivator(LogicalKeyboardKey.minus, meta: true): () =>
              _zoomTo(_scale / _step),
          const SingleActivator(LogicalKeyboardKey.digit0, meta: true):
              _fitWidth,
        },
        child: Focus(
          focusNode: _focus,
          // Any press in the view, the corner's buttons too, gives it the
          // keys, so Ctrl+= / Ctrl+- / Ctrl+0 act on it.
          child: Listener(
            onPointerDown: (_) {
              if (!_focus.hasFocus) _focus.requestFocus();
            },
            child: Stack(children: [
              Listener(
                key: _viewportKey,
                onPointerDown: _onDown,
                onPointerMove: _onMove,
                onPointerUp: _onUp,
                onPointerCancel: _onUp,
                onPointerPanZoomStart: (_) {
                  _panZoomFrom = _scale;
                  _pinch.start();
                },
                onPointerPanZoomUpdate: (e) {
                  // The scroll views do the moving; a zoom ends theirs.
                  if (_pinch.read(e).by != null) {
                    _zoomTo(_panZoomFrom * e.scale, e.localPosition);
                  }
                },
                // Both bars on the viewport's own edges: the horizontal one
                // listens one level down, to the inner scroll view.
                child: Scrollbar(
                  controller: _h,
                  thumbVisibility: true,
                  notificationPredicate: (n) => n.depth == 1,
                  child: Scrollbar(
                    controller: _v,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      controller: _v,
                      padding: const EdgeInsets.all(_pad),
                      child: SingleChildScrollView(
                        controller: _h,
                        scrollDirection: Axis.horizontal,
                        // Ctrl+scroll is heard here, under the scroll views:
                        // the first to claim a wheel event has it, and they
                        // would claim it first from further out.
                        // It fills the view, so the wheel zooms over the
                        // margin round a short or narrow page as well.
                        child: Listener(
                          behavior: HitTestBehavior.translucent,
                          onPointerSignal: _onSignal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: math.max(0, box.maxWidth - 2 * _pad),
                              minHeight: math.max(0, box.maxHeight - 2 * _pad),
                            ),
                            child: Align(
                                alignment: Alignment.topLeft, child: page),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 18,
                bottom: 18,
                child: Container(
                  decoration: BoxDecoration(
                    color: s.raised,
                    border: Border.all(color: s.border),
                    borderRadius: OnoteRadius.lgAll,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconTap(
                          icon: Icons.remove,
                          label: l.objectRowZoomOut(keysIn(l, 'Ctrl+-')),
                          onPressed: scale <= _min + 1e-4
                              ? null
                              : () => _zoomTo(_scale / _step)),
                      Semantics(
                        label: l.objectRowZoomFit,
                        button: true,
                        excludeSemantics: true,
                        child: SizedBox(
                          width: 54,
                          height: 30,
                          child: TextButton(
                            onPressed: _zoom == null ? null : _fitWidth,
                            style: TextButton.styleFrom(
                              foregroundColor: s.textPrimary,
                              disabledForegroundColor: s.textPrimary,
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(54, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                  borderRadius: OnoteRadius.mdAll),
                            ),
                            child: Text(
                                l.objectRowZoomPercent((scale * 100).round()),
                                style: OnoteType.small),
                          ),
                        ),
                      ),
                      IconTap(
                          icon: Icons.add,
                          label: l.objectRowZoomIn(keysIn(l, 'Ctrl+=')),
                          onPressed: scale >= _max - 1e-4
                              ? null
                              : () => _zoomTo(_scale * _step)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
    });
  }
}
