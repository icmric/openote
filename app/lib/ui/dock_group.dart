import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'dock_layout.dart';

/// Everything docked on one edge: a row along the bottom, a column down a side,
/// each panel with a divider to drag between it and the next, and one handle on
/// the edge facing the page that sets how big the whole group is.
///
/// Sizes: [extent] is the width of a side group or the height of the bottom
/// one. [weights] are how the length is shared out between the panels.
class DockGroup extends StatelessWidget {
  const DockGroup({
    super.key,
    required this.edge,
    required this.extent,
    required this.children,
    required this.weights,
    required this.onWeights,
    required this.onExtentBy,
    required this.onExtentEnd,
  });

  final DockEdge edge;
  final double extent;
  final List<Widget> children;
  final List<double> weights;
  final void Function(List<double> weights) onWeights;

  /// The handle moved by this much, positive to make the group bigger.
  final void Function(double delta) onExtentBy;
  final VoidCallback onExtentEnd;

  static const double _grip = 5;
  static const double _minPanel = 120;

  bool get _bottom => edge == DockEdge.bottom;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    Widget divider(int i, double unit) => MouseRegion(
          cursor: _bottom
              ? SystemMouseCursors.resizeColumn
              : SystemMouseCursors.resizeRow,
          child: GestureDetector(
            key: ValueKey('dock-divider-$i'),
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate:
                _bottom ? (d) => _drag(i, d.delta.dx, unit) : null,
            onVerticalDragUpdate:
                _bottom ? null : (d) => _drag(i, d.delta.dy, unit),
            child: Container(
              width: _bottom ? _grip : null,
              height: _bottom ? null : _grip,
              alignment: Alignment.center,
              color: s.chrome,
              child: _bottom
                  ? Container(width: 1, color: s.border)
                  : Container(height: 1, color: s.border),
            ),
          ),
        );

    final body = LayoutBuilder(builder: (context, c) {
      final total = _bottom ? c.maxWidth : c.maxHeight;
      final sum = weights.fold<double>(0, (a, b) => a + b);
      final unit = (total - _grip * (children.length - 1)) / sum;
      return Flex(
        direction: _bottom ? Axis.horizontal : Axis.vertical,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) divider(i - 1, unit),
            Expanded(
              flex: (weights[i] * 1000).round().clamp(1, 1 << 30),
              child: ClipRect(child: children[i]),
            ),
          ],
        ],
      );
    });

    if (_bottom) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        MouseRegion(
          cursor: SystemMouseCursors.resizeRow,
          child: GestureDetector(
            key: const ValueKey('panel-sheet-resize'),
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: (d) => onExtentBy(-d.delta.dy),
            onVerticalDragEnd: (_) => onExtentEnd(),
            child: Container(
              height: _grip,
              alignment: Alignment.center,
              color: s.chrome,
              child: Container(height: 1, color: s.border),
            ),
          ),
        ),
        SizedBox(height: extent, child: body),
      ]);
    }
    final onLeft = edge == DockEdge.left;
    final handle = MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        key: const ValueKey('panel-resize'),
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (d) =>
            onExtentBy(onLeft ? d.delta.dx : -d.delta.dx),
        onHorizontalDragEnd: (_) => onExtentEnd(),
        child: Container(
          width: _grip,
          alignment: Alignment.center,
          color: s.chrome,
          child: Container(width: 1, color: s.border),
        ),
      ),
    );
    final panel = Container(width: extent, color: s.chrome, child: body);
    return Row(
        mainAxisSize: MainAxisSize.min,
        children: onLeft ? [panel, handle] : [handle, panel]);
  }

  void _drag(int i, double delta, double unit) {
    if (unit <= 0) return;
    final w = [...weights];
    final min = _minPanel / unit;
    var d = delta / unit;
    // Neither neighbour goes below the floor.
    d = d.clamp(min - w[i], w[i + 1] - min).toDouble();
    if (min > w[i] && min > w[i + 1]) return;
    w[i] += d;
    w[i + 1] -= d;
    onWeights(w);
  }
}

/// Slides an edge's group in and out, like a window snapping into place: the
/// group grows from the edge it sits on and shrinks back into it. [child] is
/// null when the edge holds nothing.
class DockSlide extends StatelessWidget {
  const DockSlide({super.key, required this.edge, required this.child});

  final DockEdge edge;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final bottom = edge == DockEdge.bottom;
    final end = edge != DockEdge.left;
    return AnimatedSwitcher(
      duration: OnoteMotion.of(context, OnoteMotion.large),
      switchInCurve: OnoteMotion.curve,
      switchOutCurve: OnoteMotion.curve.flipped,
      layoutBuilder: (current, previous) => Stack(
        alignment: bottom
            ? Alignment.bottomCenter
            : end
                ? Alignment.centerRight
                : Alignment.centerLeft,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, animation) => SizeTransition(
        axis: bottom ? Axis.vertical : Axis.horizontal,
        alignment: bottom
            ? Alignment.bottomCenter
            : end
                ? Alignment.centerRight
                : Alignment.centerLeft,
        sizeFactor: animation,
        child: child,
      ),
      child: child == null
          ? const SizedBox.shrink(key: ValueKey('dock-empty'))
          : KeyedSubtree(key: const ValueKey('dock-group'), child: child!),
    );
  }
}
