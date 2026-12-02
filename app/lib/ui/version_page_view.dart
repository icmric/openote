/// **A page as it was**, for *Earlier versions* (restore plan, B and D;
/// design board, Restore 2).
///
/// Drawn read-only by the same views a window onto another page uses
/// ([PortalContent]). Over it, when *Show changes* is on, each box that
/// differs from now has an outline and a label with its own **Restore**:
/// solid when it changed since, dashed when it was removed since, and the
/// label always says which, so colour is never the only sign.
///
/// **Right-click a box** (or press and hold on a touch screen) for **Copy**,
/// which puts it on the clipboard to paste anywhere, and **Restore box**,
/// when it differs from now.
///
/// **Zoom** (owner, 1 Dec 2026: on a wide page "the content becomes super
/// small and it is hard to see what is what"): it opens fitted to the width,
/// and Ctrl+scroll, a pinch, Ctrl+= / Ctrl+- / Ctrl+0 and the − 100% + in
/// the corner zoom it; scrolling, both ways, reaches the rest.
library;

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../canvas/portal_view.dart';
import '../ink/ink_storage.dart';
import '../l10n/l10n.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../sync/earlier_versions.dart';
import '../theme/tokens.dart';
import 'icon_tap.dart';
import 'keyboard_map.dart' show keysIn;

class VersionPageView extends StatelessWidget {
  const VersionPageView({
    super.key,
    required this.app,
    required this.view,
    required this.pageId,
    required this.showChanges,
    required this.restored,
    required this.enabled,
    required this.onRestore,
    required this.onUndo,
  });

  final AppState app;
  final VersionView view;
  final String pageId;
  final bool showChanges;

  /// Boxes restored in this window, whose label now offers Undo.
  final Set<String> restored;

  /// False while something is being done, or when the notebook can't be
  /// changed: every Restore and Undo is greyed out.
  final bool enabled;

  final void Function(String boxId) onRestore;
  final void Function(String boxId) onUndo;

  /// Room above the page for the first box's label.
  static const double _top = 24;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final page = view.thenPages[pageId];
    final blocks = [
      for (final b in (page?['blocks'] as List?) ?? const [])
        _drawable(Block.fromJson((b as Map).cast<String, dynamic>()))
    ];
    final differs = {for (final d in view.boxes) d.id: d};
    final source = PortalSource.ofBlocks(blocks);
    final rect = portalExtentOf(app, blocks);
    return _ZoomScroll(
      content: Size(rect.width, rect.height + _top),
      decoration: BoxDecoration(
        color: s.canvas,
        border: Border.all(color: s.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 0,
          top: _top,
          child: IgnorePointer(
            child: PortalContent(
                app: app, source: source, rect: rect, chain: [pageId]),
          ),
        ),
        // Under the labels, so their buttons still take a click.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onSecondaryTapUp: (d) => _boxMenu(
                context, blocks, differs, d.localPosition, d.globalPosition),
            onLongPressStart: (d) => _boxMenu(
                context, blocks, differs, d.localPosition, d.globalPosition),
          ),
        ),
        if (showChanges)
          for (final b in blocks)
            if (differs[b.id] case final d?) _mark(context, b, d),
      ]),
    );
  }

  /// The history holds handwriting as it is stored. Its strokes are read out
  /// to be drawn, and the box keeps its id, which is what the labels go by.
  Block _drawable(Block b) => b.type != BlockType.ink
      ? b
      : Block.fromJson(b.toJson()
        ..['content'] = InkStorage.toWorking(b.content, app.blob));

  Rect _rectOf(Block b) =>
      Rect.fromLTWH(b.x, b.y + _top, b.w, b.h ?? app.estimatedHeight(b));

  /// Copy, and Restore box when it differs, for the box under [at].
  Future<void> _boxMenu(BuildContext context, List<Block> blocks,
      Map<String, BoxDiff> differs, Offset at, Offset global) async {
    final hits = blocks.where((b) => _rectOf(b).contains(at)).toList()
      ..sort((a, b) => b.z.compareTo(a.z));
    final b = hits.firstOrNull;
    if (b == null) return;
    final l = L.of(context);
    final canRestore =
        enabled && differs.containsKey(b.id) && !restored.contains(b.id);
    final choice = await showMenu<String>(
      context: context,
      position:
          RelativeRect.fromLTRB(global.dx, global.dy, global.dx, global.dy),
      items: [
        PopupMenuItem(
          value: 'copy',
          child: Row(children: [
            const Icon(Icons.copy_outlined, size: 18),
            const SizedBox(width: 12),
            Text(l.commonCopy),
          ]),
        ),
        if (canRestore)
          PopupMenuItem(
            value: 'restore',
            child: Row(children: [
              const Icon(Icons.history, size: 18),
              const SizedBox(width: 12),
              Text(l.versionsRestoreBox),
            ]),
          ),
      ],
    );
    switch (choice) {
      case 'copy':
        app.copyBlocks([b]);
      case 'restore':
        onRestore(b.id);
    }
  }

  /// The outline and label on one box that differs, with its own Restore.
  Widget _mark(BuildContext context, Block b, BoxDiff d) {
    final l = L.of(context);
    final scheme = Theme.of(context).colorScheme;
    final done = restored.contains(d.id);
    final colour = done ? context.surfaces.textSecondary : scheme.primary;
    final r = _rectOf(b);
    return Positioned(
      left: r.left - 4,
      top: r.top - 26,
      width: r.width + 8,
      height: r.height + 30,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 0,
          right: 0,
          top: 22,
          bottom: 0,
          child: IgnorePointer(
            child: CustomPaint(
              painter: _OutlinePainter(colour,
                  dashed: d.change == VersionChange.removed),
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          child: Container(
            padding: const EdgeInsets.only(left: 8, right: 2),
            decoration: BoxDecoration(
                color: colour, borderRadius: BorderRadius.circular(4)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(
                  done
                      ? l.versionsRestored
                      : d.change == VersionChange.removed
                          ? l.versionsRemoved
                          : l.versionsChanged,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimary)),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.onPrimary,
                  minimumSize: const Size(0, 22),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  // From the theme's text, so it keeps the app's font.
                  textStyle: Theme.of(context).textTheme.labelSmall!.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline),
                ),
                onPressed: !enabled
                    ? null
                    : done
                        ? () => onUndo(d.id)
                        : () => onRestore(d.id),
                child: Text(done ? l.navUndo : l.navRestore),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// A box's outline: solid when it changed since, dashed when it was removed
/// since.
class _OutlinePainter extends CustomPainter {
  _OutlinePainter(this.colour, {required this.dashed});
  final Color colour;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final r =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    if (!dashed) {
      canvas.drawRRect(r, paint);
      return;
    }
    final path = Path()..addRRect(r);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_OutlinePainter old) =>
      old.colour != colour || old.dashed != dashed;
}

/// A page drawn at a zoom the reader picks, scrolled both ways.
///
/// [child] is laid out at [content]'s size and scaled. It opens **fitted to
/// the width** (never above 100 %), as the view always was; a zoom chosen
/// since is kept until *Fit* (the percentage, or Ctrl+0) puts it back.
class _ZoomScroll extends StatefulWidget {
  const _ZoomScroll({
    required this.content,
    required this.decoration,
    required this.child,
  });

  final Size content;
  final Decoration decoration;
  final Widget child;

  @override
  State<_ZoomScroll> createState() => _ZoomScrollState();
}

class _ZoomScrollState extends State<_ZoomScroll> {
  static const double _pad = 14;
  static const double _min = .1, _max = 4;
  static const double _step = 1.2;

  final _h = ScrollController();
  final _v = ScrollController();
  final _focus = FocusNode(debugLabel: 'earlier version');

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
    final h = _h.hasClients ? _h.offset : 0.0;
    final v = _v.hasClients ? _v.offset : 0.0;
    final k = next / from;
    setState(() => _zoom = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_h.hasClients) {
        _h.jumpTo(((h + at.dx - _pad) * k - at.dx + _pad)
            .clamp(0.0, _h.position.maxScrollExtent));
      }
      if (_v.hasClients) {
        _v.jumpTo(((v + at.dy - _pad) * k - at.dy + _pad)
            .clamp(0.0, _v.position.maxScrollExtent));
      }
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
                onPointerPanZoomStart: (_) => _panZoomFrom = _scale,
                onPointerPanZoomUpdate: (e) {
                  if ((e.scale - 1).abs() > .01) {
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
                    borderRadius: BorderRadius.circular(8),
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
                                  borderRadius: BorderRadius.circular(6)),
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
