/// The strips that come out beside what is chosen while Shift and the arrow
/// keys go through how it looks: what left and right change along the top,
/// colours down the side. The one in force stays in the middle and the rest
/// slide past it, so what the next press brings is already in view.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../canvas/canvas_controller.dart';
import '../canvas/flow_handles.dart' show kFlowBarGap, kFlowPlusGap;
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'flow_choices.dart';

/// How long they stay after the last press.
const Duration kLookStay = Duration(milliseconds: 1400);

/// What the strips are about, as [LookKeys.on] says it.
String lookKey(Iterable<String> ids) => (ids.toList()..sort()).join(' ');

const double _across = 52, _down = 36, _thick = 48;

class LookStrips extends StatefulWidget {
  const LookStrips({super.key, required this.app, required this.controller});
  final AppState app;
  final CanvasController controller;

  @override
  State<LookStrips> createState() => _LookStripsState();
}

class _LookStripsState extends State<LookStrips> {
  Timer? _out;

  /// Kept while they fade.
  LookKeys? _last;

  /// Which time out this is: each starts from its own first press.
  int _run = 0;
  bool _showing = false;

  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    app.lookKeys.addListener(_pressed);
  }

  @override
  void didUpdateWidget(LookStrips old) {
    super.didUpdateWidget(old);
    if (old.app != app) {
      old.app.lookKeys.removeListener(_pressed);
      app.lookKeys.addListener(_pressed);
    }
  }

  @override
  void dispose() {
    app.lookKeys.removeListener(_pressed);
    _out?.cancel();
    super.dispose();
  }

  void _pressed() {
    _out?.cancel();
    final now = app.lookKeys.value;
    if (now != null) {
      if (!_showing || _last?.on != now.on) _run++;
      _last = now;
      _out = Timer(kLookStay, () => app.lookKeys.value = null);
    }
    _showing = now != null;
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ListenableBuilder(
          listenable: Listenable.merge([app, app.lookKeys, widget.controller]),
          builder: (context, _) => _strips(context),
        ),
      );

  Widget _strips(BuildContext context) {
    final last = _last, c = widget.controller;
    if (last == null ||
        c.viewport == Size.zero ||
        last.on != lookKey(app.selectedIds)) {
      return const SizedBox.shrink();
    }
    final chosen = [
      for (final b in app.blocks)
        if (app.selectedIds.contains(b.id)) b
    ];
    final looks = lookChoices(context, app, chosen);
    if (looks == null) return const SizedBox.shrink();
    Rect? page;
    for (final b in chosen) {
      final r = b.type == BlockType.connector
          ? Rect.fromCenter(
              center: app.flow.pathOf(b).middle, width: 60, height: 20)
          : app.blockRect(b);
      page = page?.expandToInclude(r) ?? r;
    }
    final at = Rect.fromPoints(
        c.pageToScreen(page!.topLeft), c.pageToScreen(page.bottomRight));
    final vp = c.viewport;
    double within(double v, double size, double room) =>
        v.clamp(4.0, math.max(4.0, room - size - 4)).toDouble();
    const wide = 5 * _across + 8, tall = 5 * _down + 8;
    // Where the bar for it is, which makes way.
    final top = within(at.top - kFlowBarGap - _thick, _thick, vp.height);
    const out = kFlowPlusGap + 18;
    final start = within(at.center.dx - wide / 2, wide, vp.width);
    // Beside a shape. An arrow is short, and what it leads to is beside it: by
    // the end of the other strip then.
    final arrows = chosen.every((b) => b.type == BlockType.connector);
    final right = arrows ? start + wide + 6 : at.right + out;
    final left = right + _thick <= vp.width - 4
        ? right
        : arrows
            ? start - 6 - _thick
            : at.left - out - _thick;
    final middle = arrows ? top + _thick / 2 : at.center.dy;
    return AnimatedOpacity(
      opacity: _showing ? 1 : 0,
      duration: OnoteMotion.of(
          context, _showing ? OnoteMotion.micro : OnoteMotion.large),
      child: Stack(key: ValueKey(_run), children: [
        Positioned(
          left: start,
          top: top,
          child: looks.across == null
              ? const SizedBox.shrink()
              : _Strip(looks.across!, last.across, axis: Axis.horizontal),
        ),
        Positioned(
          left: within(left, _thick, vp.width),
          top: within(
              arrows
                  ? middle - tall / 2
                  // Not over the other in a corner.
                  : math.max(middle - tall / 2, top + _thick + 6),
              tall,
              vp.height),
          child: _Strip(looks.down, last.down, axis: Axis.vertical),
        ),
      ]),
    );
  }
}

class _Strip extends StatelessWidget {
  const _Strip(this.of, this.steps, {required this.axis});
  final FlowChoices of;

  /// How far it has been moved since it came out.
  final int steps;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final across = axis == Axis.horizontal;
    final cell = across ? _across : _down;
    final n = of.items.length;
    final on = of.items.indexWhere((i) => i.on);
    final scheme = Theme.of(context).colorScheme;
    final long = 5 * cell;
    return _PopOut(
        child: FlowPanel(
      child: SizedBox(
        width: across ? long : _thick - 8,
        height: across ? _thick - 8 : long,
        child: Stack(children: [
          if (on >= 0)
            Positioned(
              left: across ? 2 * cell : 0,
              top: across ? 0 : 2 * cell,
              width: across ? cell : _thick - 8,
              height: across ? _thick - 8 : cell,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: .13),
                  border: Border.all(color: scheme.primary, width: 1.5),
                  borderRadius: OnoteRadius.mdAll,
                ),
              ),
            ),
          Positioned.fill(
            child: ClipRect(
              child: TweenAnimationBuilder<double>(
                // From where it was, so that the first press moves it too.
                tween: Tween(begin: 0, end: steps.toDouble()),
                duration: OnoteMotion.of(context, OnoteMotion.standard),
                curve: OnoteMotion.curve,
                builder: (context, at, _) {
                  final off = at - steps; // from where it is going, in cells
                  return Stack(children: [
                    for (var i = off.floor() - 3; i <= off.ceil() + 3; i++)
                      _item(context, of.items[(math.max(on, 0) + i) % n],
                          i - off, cell, across, scheme),
                  ]);
                },
              ),
            ),
          ),
        ]),
      ),
    ));
  }

  Widget _item(BuildContext context, FlowChoice c, double from, double cell,
      bool across, ColorScheme scheme) {
    final near = (1 - from.abs()).clamp(0.0, 1.0);
    final at = (2 + from) * cell;
    return Positioned(
      left: across ? at : 0,
      top: across ? 0 : at,
      width: across ? cell : _thick - 8,
      height: across ? _thick - 8 : cell,
      child: Opacity(
        opacity: (1 - .22 * from.abs()).clamp(.3, 1),
        child: Transform.scale(
          scale: .86 + .2 * near,
          child: Center(
            child: IconTheme(
              data: IconThemeData(
                  size: 24,
                  color: Color.lerp(
                      context.surfaces.textSecondary, scheme.primary, near)),
              child: SizedBox(
                  width: across ? 40 : 26,
                  height: 28,
                  child: Center(child: c.icon)),
            ),
          ),
        ),
      ),
    );
  }
}

/// [child], come up out of what it is about.
class _PopOut extends StatelessWidget {
  const _PopOut({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: OnoteMotion.of(context, OnoteMotion.standard),
        curve: OnoteMotion.curve,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.scale(scale: .92 + .08 * t, child: child),
        ),
        child: child,
      );
}
