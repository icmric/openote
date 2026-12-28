import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'dock_layout.dart';

/// One panel in a [DockGroup]: who it is, how much of the edge it takes
/// compared with its neighbours, and what it shows.
class DockItem {
  const DockItem(this.id, this.weight, this.child);

  final Object id;
  final double weight;
  final Widget child;
}

/// Everything docked on one edge: a row along the bottom, a column down a side,
/// each panel with a divider to drag between it and the next, and one handle on
/// the edge facing the page that sets how big the whole group is.
///
/// Sizes: [extent] is the width of a side group or the height of the bottom
/// one. The items' weights are how the length is shared out between them.
///
/// While something is being dragged toward this edge, [dropIndex] is where it
/// would land: a slot of the right size opens there and the panels already
/// here slide over and shrink to make room, then glide back if the drag leaves.
class DockGroup extends StatefulWidget {
  const DockGroup({
    super.key,
    required this.edge,
    required this.extent,
    required this.items,
    required this.onWeights,
    required this.onWeightsEnd,
    required this.onExtentBy,
    required this.onExtentEnd,
    this.dropIndex,
  });

  final DockEdge edge;
  final double extent;
  final List<DockItem> items;
  final int? dropIndex;
  final void Function(List<double> weights) onWeights;
  final VoidCallback onWeightsEnd;

  /// The handle moved by this much, positive to make the group bigger.
  final void Function(double delta) onExtentBy;
  final VoidCallback onExtentEnd;

  @override
  State<DockGroup> createState() => DockGroupState();
}

class _Slot {
  const _Slot();
}

class DockGroupState extends State<DockGroup>
    with SingleTickerProviderStateMixin {
  static const double _grip = 7;

  /// The least a panel is made, down a side or along the bottom.
  static const double _minDown = 110;
  static const double _minAcross = 260;

  static const Object _slot = _Slot();

  late final AnimationController _ctl = AnimationController(
      vsync: this, duration: OnoteMotion.standard, value: 1);
  final Map<Object, GlobalKey> _keys = {};
  Map<Object, double> _from = {};
  Map<Object, double> _to = {};
  int _slotAt = 0;

  bool get _bottom => widget.edge == DockEdge.bottom;

  @override
  void initState() {
    super.initState();
    _to = _target(widget);
    _from = _to;
    _slotAt = widget.dropIndex ?? 0;
    _ctl.addListener(() => setState(() {}));
  }

  Map<Object, double> _target(DockGroup w) {
    final m = {for (final i in w.items) i.id: i.weight};
    final avg = m.isEmpty ? 1.0 : m.values.reduce((a, b) => a + b) / m.length;
    m[_slot] = w.dropIndex == null ? 0 : avg;
    return m;
  }

  Map<Object, double> _shown() {
    final t = OnoteMotion.curve.transform(_ctl.value);
    return {
      for (final k in {..._from.keys, ..._to.keys})
        k: (_from[k] ?? (k == _slot ? 0 : (_to[k] ?? 0))) * (1 - t) +
            (_to[k] ?? 0) * t,
    };
  }

  @override
  void didUpdateWidget(DockGroup old) {
    super.didUpdateWidget(old);
    final ids = widget.items.map((i) => i.id).toList();
    final oldIds = old.items.map((i) => i.id).toList();
    final animate = old.dropIndex != widget.dropIndex ||
        ids.length != oldIds.length ||
        !ids.every(oldIds.contains);
    final now = _shown();
    _to = _target(widget);
    if (widget.dropIndex != null) _slotAt = widget.dropIndex!;
    if (animate) {
      // A panel that has only just arrived grows from nothing.
      _from = {for (final k in _to.keys) k: now[k] ?? 0};
      _ctl.forward(from: 0);
    } else {
      _from = _to;
      _ctl.value = 1;
    }
    _keys.removeWhere((id, _) => !_to.containsKey(id));
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  /// Where [global] falls among the panels here, ignoring [exclude]: how many
  /// of them are before it along the edge.
  int indexAt(Offset global, {Object? exclude}) {
    var n = 0;
    for (final i in widget.items) {
      if (i.id == exclude) continue;
      final box = _keys[i.id]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) {
        n++;
        continue;
      }
      final c = box.localToGlobal(box.size.center(Offset.zero));
      if ((_bottom ? global.dx : global.dy) > (_bottom ? c.dx : c.dy)) n++;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final primary = Theme.of(context).colorScheme.primary;
    final shown = _shown();
    final entries = <(Object, Widget)>[
      for (final i in widget.items) (i.id, i.child),
    ];
    if ((shown[_slot] ?? 0) > 0.001) {
      entries.insert(
        _slotAt.clamp(0, entries.length),
        (
          _slot,
          Padding(
            padding: const EdgeInsets.all(OnoteSpace.x2),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: primary.withValues(alpha: OnoteAlpha.drag),
                border: Border.all(
                    color: primary.withValues(alpha: OnoteAlpha.borderOnTint),
                    width: 2),
                borderRadius: BorderRadius.circular(OnoteRadius.md),
              ),
            ),
          )
        ),
      );
    }

    final body = LayoutBuilder(builder: (context, c) {
      final total = _bottom ? c.maxWidth : c.maxHeight;
      final sum = entries.fold<double>(0, (a, e) => a + (shown[e.$1] ?? 0));
      final unit =
          (total - _grip * (entries.length - 1)) / (sum <= 0 ? 1 : sum);
      return Flex(
        direction: _bottom ? Axis.horizontal : Axis.vertical,
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0)
              _Grip(
                key: ValueKey('dock-divider-${i - 1}'),
                vertical: _bottom,
                onDelta: entries[i].$1 == _slot || entries[i - 1].$1 == _slot
                    ? null
                    : (d) => _drag(i - 1, d, unit),
                onEnd: widget.onWeightsEnd,
              ),
            Expanded(
              flex: ((shown[entries[i].$1] ?? 0) * 1000).round().clamp(1, 1 << 30),
              child: _Fit(
                bottom: _bottom,
                minLength: _bottom ? _minAcross : _minDown,
                child: KeyedSubtree(
                  key: _keys.putIfAbsent(entries[i].$1, () => GlobalKey()),
                  child: entries[i].$2,
                ),
              ),
            ),
          ],
        ],
      );
    });

    if (_bottom) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        _Grip(
          key: const ValueKey('panel-sheet-resize'),
          vertical: false,
          onDelta: (d) => widget.onExtentBy(-d),
          onEnd: widget.onExtentEnd,
        ),
        SizedBox(height: widget.extent, child: body),
      ]);
    }
    final onLeft = widget.edge == DockEdge.left;
    final handle = _Grip(
      key: const ValueKey('panel-resize'),
      vertical: true,
      onDelta: (d) => widget.onExtentBy(onLeft ? d : -d),
      onEnd: widget.onExtentEnd,
    );
    final panel = Container(width: widget.extent, color: s.chrome, child: body);
    return Row(
        mainAxisSize: MainAxisSize.min,
        children: onLeft ? [panel, handle] : [handle, panel]);
  }

  void _drag(int i, double delta, double unit) {
    final items = widget.items;
    if (i + 1 >= items.length || unit <= 0) return;
    final w = [for (final it in items) it.weight];
    final min = (_bottom ? _minAcross : _minDown) / unit;
    var d = delta / unit;
    if (min > w[i] && min > w[i + 1]) return;
    d = d.clamp(min - w[i], w[i + 1] - min).toDouble();
    w[i] += d;
    w[i + 1] -= d;
    widget.onWeights(w);
  }
}

/// Lays [child] out at no less than [minLength] along the edge while its slot
/// is squeezed smaller, clipping what does not fit, so a panel sliding in or
/// out is cut off rather than crushed.
class _Fit extends StatelessWidget {
  const _Fit(
      {required this.bottom, required this.minLength, required this.child});

  final bool bottom;
  final double minLength;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: LayoutBuilder(builder: (context, c) {
          final w = bottom && c.maxWidth < minLength ? minLength : c.maxWidth;
          final h = !bottom && c.maxHeight < minLength ? minLength : c.maxHeight;
          return OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: w,
            maxWidth: w,
            minHeight: h,
            maxHeight: h,
            child: child,
          );
        }),
      );
}

/// A divider or edge handle: a hairline that thickens and takes the ink colour
/// when the pointer is over it or it is being dragged. [vertical]: the line
/// runs up and down, so it is dragged sideways.
class _Grip extends StatefulWidget {
  const _Grip(
      {super.key, required this.vertical, this.onDelta, this.onEnd});

  final bool vertical;
  final void Function(double delta)? onDelta;
  final VoidCallback? onEnd;

  @override
  State<_Grip> createState() => _GripState();
}

class _GripState extends State<_Grip> {
  bool _hover = false;
  bool _drag = false;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final primary = Theme.of(context).colorScheme.primary;
    final lit = _hover || _drag;
    final v = widget.vertical;
    final line = AnimatedContainer(
      duration: OnoteMotion.micro,
      width: v ? (lit ? 3 : 1) : null,
      height: v ? null : (lit ? 3 : 1),
      color: lit ? primary.withValues(alpha: .7) : s.border,
    );
    return MouseRegion(
      cursor: widget.onDelta == null
          ? MouseCursor.defer
          : v
              ? SystemMouseCursors.resizeColumn
              : SystemMouseCursors.resizeRow,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: v ? (_) => setState(() => _drag = true) : null,
        onHorizontalDragUpdate:
            v ? (d) => widget.onDelta?.call(d.delta.dx) : null,
        onHorizontalDragEnd: v
            ? (_) {
                setState(() => _drag = false);
                widget.onEnd?.call();
              }
            : null,
        onVerticalDragStart: v ? null : (_) => setState(() => _drag = true),
        onVerticalDragUpdate:
            v ? null : (d) => widget.onDelta?.call(d.delta.dy),
        onVerticalDragEnd: v
            ? null
            : (_) {
                setState(() => _drag = false);
                widget.onEnd?.call();
              },
        child: Container(
          width: v ? DockGroupState._grip : null,
          height: v ? null : DockGroupState._grip,
          alignment: Alignment.center,
          color: s.chrome,
          child: line,
        ),
      ),
    );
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
