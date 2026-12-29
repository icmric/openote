/// A dotted + at every way in and out of a logic gate that nothing is on, while
/// the diagram is pointed at or any of it is chosen. A press puts a switch or a
/// lamp there. Under the handles of what is chosen ([FlowHandles]).
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/diagram_kinds.dart';
import '../model/flow_look.dart' show kFlowLine;
import '../model/flow_parts.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../state/diagram_blocks.dart' show wholeIds;
import '../state/flowchart_ops.dart';
import '../theme/tokens.dart';
import 'canvas_controller.dart';
import 'flow_view.dart';
import 'resize_handle.dart' show kHandleDevices;

/// How far off a diagram the pointer can be and still be pointing at it, on
/// the page: over where the + are.
const double _kNear = 100;

class GateEnds extends StatefulWidget {
  const GateEnds({super.key, required this.app, required this.controller});
  final AppState app;
  final CanvasController controller;

  @override
  State<GateEnds> createState() => _GateEndsState();
}

typedef _Gates = ({Set<String> ids, Rect bounds, List<GateEnd> ends});

class _GateEndsState extends State<GateEnds> {
  Offset? _pointer; // screen
  (String, String)? _hot; // gate and way
  int _over = -1;

  AppState get app => widget.app;
  CanvasController get c => widget.controller;

  (String, List<_Gates>)? _was;

  /// The diagrams of logic gates on the page, and what is open in each.
  List<_Gates> _all() {
    final key = '${app.pageId} ${app.blocks.length} ${app.docRevision}';
    if (_was?.$1 == key) return _was!.$2;
    final seen = <String>{}, out = <_Gates>[];
    for (final b in app.blocks) {
      if (b.type != BlockType.shape ||
          diagramKindOf(b) != DiagramKind.logicGates ||
          seen.contains(b.id)) {
        continue;
      }
      final ids = wholeIds(app.blocks, [b]);
      seen.addAll(ids);
      final has = [for (final o in app.blocks) if (ids.contains(o.id)) o];
      final ends = app.openGateEnds(has);
      if (ends.isEmpty) continue;
      out.add((
        ids: ids,
        bounds: [
          for (final o in has) if (o.type == BlockType.shape) app.blockRect(o),
          for (final e in ends) e.at,
        ].reduce((a, b) => a.expandToInclude(b)),
        ends: ends,
      ));
    }
    _was = (key, out);
    return out;
  }

  int _pointedAt(List<_Gates> all) {
    if (_pointer == null) return -1;
    final p = c.screenToPage(_pointer!);
    return all.indexWhere((g) => g.bounds.inflate(_kNear).contains(p));
  }

  void _moved(Offset? to) {
    _pointer = to;
    final now = _pointedAt(_all());
    if (now != _over) setState(() => _over = now);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([app, app.logicPlay]),
      builder: (context, _) {
        if (app.draggingBlock || app.logicPlay.value != null || c.viewport == Size.zero) {
          return const SizedBox.shrink();
        }
        final all = _all();
        if (all.isEmpty) return const SizedBox.shrink();
        _over = _pointedAt(all);
        final ends = [
          for (final (i, g) in all.indexed)
            if (i == _over || app.selectedIds.any(g.ids.contains)) ...g.ends
        ];
        return MouseRegion(
          opaque: false,
          onHover: (e) => _moved(e.localPosition),
          onExit: (_) => _moved(null),
          child: Stack(clipBehavior: Clip.none, children: [
            if (ends.isNotEmpty)
              Positioned.fill(child: IgnorePointer(child: _drawn(context, ends))),
            for (final e in ends) _press(context, e),
          ]),
        );
      });

  (String, String) _nameOf(GateEnd e) => (e.gate, '${e.port}');

  Widget _drawn(BuildContext context, List<GateEnd> ends) {
    final primary = Theme.of(context).colorScheme.primary;
    return ClipRect(
      child: CustomPaint(
        painter: _EndsPainter(
          c.matrix,
          [
            for (final e in ends)
              if (app.blockById(e.gate) case final gate?)
                (
                  end: e,
                  hot: _hot == _nameOf(e),
                  line: flowRoute(
                      e.out
                          ? FlowSpot.on(FlowShape.step, app.blockRect(gate), null, e.port)
                          : FlowSpot.on(FlowShape.step, e.at, null, const Offset(1, .5)),
                      e.out
                          ? FlowSpot.on(FlowShape.step, e.at, null, const Offset(0, .5))
                          : FlowSpot.on(FlowShape.step, app.blockRect(gate), null, e.port),
                      FlowRoute.elbow),
                ),
          ],
          primary,
          context.surfaces.canvas,
          Theme.of(context).colorScheme.onPrimary,
        ),
      ),
    );
  }

  Widget _press(BuildContext context, GateEnd e) {
    final r = Rect.fromPoints(c.pageToScreen(e.at.topLeft), c.pageToScreen(e.at.bottomRight));
    final at = Rect.fromCenter(
        center: r.center,
        width: r.width < 26 ? 26 : r.width,
        height: r.height < 26 ? 26 : r.height);
    final l = L.of(context), name = _nameOf(e);
    return Positioned.fromRect(
      key: ValueKey('gate-end-${e.gate}-${e.out ? 'out' : e.port.dy}'),
      rect: at,
      child: Listener(
        onPointerDown: (p) => app.claimedPointers.add(p.pointer),
        child: Tooltip(
          message: flowPartName(l, e.out ? FlowPart.gateOut : FlowPart.gateIn),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hot = name),
            onExit: (_) => setState(() {
              if (_hot == name) _hot = null;
            }),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              supportedDevices: kHandleDevices,
              onTap: () {
                _hot = null;
                app.addGateEnd(e);
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _EndsPainter extends CustomPainter {
  _EndsPainter(this.matrix, this.ends, this.color, this.ground, this.ink);
  final Matrix4 matrix;
  final List<({GateEnd end, bool hot, FlowPath line})> ends;
  final Color color, ground, ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..transform(matrix.storage);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = kFlowLine
      ..color = color;
    for (final e in ends) {
      final r = e.end.at;
      final box = Path()
        ..addRRect(RRect.fromRectAndRadius(
            r, Radius.circular(e.end.out ? r.height / 2 : 7)));
      if (e.hot) {
        canvas.drawPath(box, Paint()..color = color);
      } else {
        canvas.drawPath(box, Paint()..color = ground);
      }
      _dotted(canvas, box, pen);
      _dotted(canvas, Path()..addPolygon(e.line.points, false), pen);
      final plus = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2
        ..color = e.hot ? ink : color;
      canvas
        ..drawLine(r.center - const Offset(5, 0), r.center + const Offset(5, 0), plus)
        ..drawLine(r.center - const Offset(0, 5), r.center + const Offset(0, 5), plus);
    }
    canvas.restore();
  }

  static void _dotted(Canvas canvas, Path path, Paint pen) {
    for (final m in path.computeMetrics()) {
      for (var at = 0.0; at < m.length; at += 7) {
        canvas.drawPath(m.extractPath(at, at + 4), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_EndsPainter old) => true;
}
