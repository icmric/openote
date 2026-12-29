/// Playing with a diagram of logic gates: press what goes in to turn it on and
/// off, and every wire and gate that comes on lights up, through to what comes
/// out. The card at the foot of the page has the same, and its truth table.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../model/flow_look.dart';
import '../model/flow_parts.dart';
import '../model/logic_run.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import '../state/app_state.dart';
import '../state/flowchart_ops.dart';
import '../theme/section_palette.dart' show sectionColorIn;
import '../theme/tokens.dart';
import '../ui/keyboard_map.dart' show keysIn;
import 'canvas_controller.dart';
import 'flow_view.dart';

class LogicPlayView extends StatefulWidget {
  const LogicPlayView({super.key, required this.app, required this.controller});
  final AppState app;
  final CanvasController controller;

  @override
  State<LogicPlayView> createState() => _LogicPlayViewState();
}

class _LogicPlayViewState extends State<LogicPlayView> {
  final _focus = FocusNode(debugLabel: 'logic play');
  bool _table = false;

  AppState get app => widget.app;
  CanvasController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    app.logicPlay.addListener(_moved);
    _moved();
  }

  @override
  void dispose() {
    app.logicPlay.removeListener(_moved);
    _focus.dispose();
    super.dispose();
  }

  void _moved() {
    if (app.logicPlay.value == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_focus.hasFocus) _focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([app, app.logicPlay]),
      builder: (context, _) {
        final play = app.logicPlay.value;
        if (play == null) return const SizedBox.shrink();
        final start = play.page == app.pageId ? app.blockById(play.start) : null;
        final all = start == null ? const <Block>[] : app.wholeDiagram([start]);
        final run = LogicRun.of(all);
        if (run == null) {
          // Another page, or there is nothing left of it to play with.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (app.logicPlay.value == play) app.logicPlay.value = null;
          });
          return const SizedBox.shrink();
        }
        // As it is now, whatever has been changed since.
        final at = run.solve(play.on, play.values);
        return Stack(children: [
          Positioned.fill(
            child: IgnorePointer(
                child: CustomPaint(painter: _lit(context, all, run, at))),
          ),
          for (final id in run.inputs) _press(context, play, run, id),
          Positioned(
            left: 12,
            right: 12,
            bottom: 16,
            child: Center(child: _card(context, play, run, at)),
          ),
        ]);
      });

  void _turn(LogicPlay play, LogicRun run, String id) {
    final on = {...play.on};
    if (!on.remove(id)) on.add(id);
    app.logicPlay.value = play.turned(run, on);
  }

  String _nameOf(String id, int i) {
    final b = app.blockById(id);
    final said = plainTextOf('${b?.content['text'] ?? ''}').split('\n').first.trim();
    return said.isEmpty ? '${i + 1}' : said;
  }

  /// How far off [b] the 1 or 0 for it is: clear of an outline.
  double _clear(Block b) => FlowPart.of(b) == FlowPart.words ? 8 : 17;

  Rect _onScreen(Rect r) =>
      Rect.fromPoints(c.pageToScreen(r.topLeft), c.pageToScreen(r.bottomRight));

  /// One of the inputs, on the page.
  Widget _press(BuildContext context, LogicPlay play, LogicRun run, String id) {
    final r = _onScreen(app.blockRect(app.blockById(id)!)).inflate(6);
    // Wide enough to press, with the number that is drawn beside it.
    final at = Rect.fromLTRB(r.left - 24, r.top, r.right, r.bottom);
    return Positioned.fromRect(
      rect: at,
      child: Listener(
        onPointerDown: (e) => app.claimedPointers.add(e.pointer),
        child: Semantics(
          button: true,
          toggled: play.on.contains(id),
          label: _nameOf(id, run.inputs.indexOf(id)),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _turn(play, run, id),
            ),
          ),
        ),
      ),
    );
  }

  _LitPainter _lit(BuildContext context, List<Block> all, LogicRun run,
      Map<String, bool?> at) {
    final primary = Theme.of(context).colorScheme.primary;
    final by = {for (final b in all) b.id: b};
    // On is the app's colour, but for a gate or a wire that has its own.
    Color lit(Block b) => flowGlow(context, b) ?? primary;
    final wires = [
      for (final w in run.wires)
        if (at[w.from] == true)
          () {
            final wire = by[w.arrow]!;
            final a = flowArrow(
                context, app.flow.lookOf(wire), app.flow.pathOf(wire));
            final color = flowGlow(context, wire) ?? lit(by[w.from]!);
            return (
              path: a.path,
              tips: a.tips,
              dash: a.dash,
              color: color,
              under: a.under,
              width: math.max(3.0, a.width),
              radius: a.radius,
              halo: color.withValues(alpha: .26),
            );
          }(),
    ];
    return _LitPainter(
      matrix: Matrix4.identity()
        ..translateByDouble(c.offset.dx, c.offset.dy, 0, 1)
        ..scaleByDouble(c.scale, c.scale, 1, 1),
      wires: wires,
      gates: [
        for (final b in all)
          if (at[b.id] == true &&
              b.type == BlockType.shape &&
              FlowPart.of(b) != FlowPart.words)
            (
              FlowLook.of(b).outline(app.blockRect(b)),
              // A lamp that is on is lit up.
              FlowPart.of(b) == FlowPart.gateOut
                  ? flowGlow(context, b) ?? sectionColorIn(context, 'brass')
                  : lit(b),
            ),
      ],
      color: primary,
      signs: [
        for (final (ids, left) in [(run.inputs, true), (run.outputs, false)])
          for (final id in ids)
            (
              at: left
                  ? app.blockRect(by[id]!).centerLeft - Offset(_clear(by[id]!), 0)
                  : app.blockRect(by[id]!).centerRight + Offset(_clear(by[id]!), 0),
              on: at[id],
            ),
      ],
      off: context.surfaces.textSecondary,
      ground: context.surfaces.canvas,
      ink: Theme.of(context).colorScheme.onPrimary,
    );
  }

  Widget _card(BuildContext context, LogicPlay play, LogicRun run,
      Map<String, bool?> at) {
    final l = L.of(context), s = context.surfaces;
    final table = run.table;
    return Focus(
      focusNode: _focus,
      onKeyEvent: (_, e) {
        // An input's own letter turns it over, and so does its number.
        if (e is! KeyDownEvent ||
            HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed ||
            HardwareKeyboard.instance.isAltPressed) {
          return KeyEventResult.ignored;
        }
        final key = (e.character ?? e.logicalKey.keyLabel).toUpperCase();
        final named = key.trim().isEmpty
            ? -1
            : [for (final (i, id) in run.inputs.indexed) _nameOf(id, i).toUpperCase()]
                .indexOf(key);
        final n = named >= 0 ? named : (int.tryParse(key) ?? 0) - 1;
        if (n < 0 || n >= run.inputs.length) return KeyEventResult.ignored;
        _turn(app.logicPlay.value ?? play, run, run.inputs[n]);
        return KeyEventResult.handled;
      },
      child: Listener(
        onPointerDown: (e) => app.claimedPointers.add(e.pointer),
        onPointerPanZoomStart: (e) => app.claimedPointers.add(e.pointer),
        onPointerPanZoomEnd: (e) => app.claimedPointers.remove(e.pointer),
        child: Material(
          elevation: 3,
          color: s.raised,
          shape: RoundedRectangleBorder(
              borderRadius: OnoteRadius.lgAll,
              side: BorderSide(color: s.border)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final (i, id) in run.inputs.indexed)
                        _Bit(
                          name: _nameOf(id, i),
                          on: play.on.contains(id),
                          onTap: () => _turn(play, run, id),
                        ),
                      Icon(Icons.arrow_forward,
                          size: OnoteIcon.lg, color: s.textSecondary),
                      for (final (i, id) in run.outputs.indexed)
                        _Bit(name: _nameOf(id, i), on: at[id]),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (table != null)
                  IconButton(
                    icon: const Icon(Icons.table_chart_outlined, size: OnoteIcon.lg),
                    isSelected: _table,
                    tooltip: l.logicTable,
                    onPressed: () => setState(() => _table = !_table),
                  ),
                IconButton(
                  icon: const Icon(Icons.close, size: OnoteIcon.lg),
                  tooltip: keysIn(l, '${l.commonClose} (Esc)'),
                  onPressed: () => app.logicPlay.value = null,
                ),
              ]),
              if (_table && table != null) ...[
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: math.max(90, c.viewport.height * .4)),
                  child: SingleChildScrollView(
                      child: _truth(context, play, run, table)),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  Widget _truth(BuildContext context, LogicPlay play, LogicRun run,
      List<({List<bool> into, List<bool?> out})> table) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    Widget cell(String t, {bool strong = false, bool rule = false, Color? color}) =>
        Container(
          alignment: Alignment.center,
          constraints: const BoxConstraints(minWidth: 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: rule
              ? BoxDecoration(border: Border(left: BorderSide(color: s.border)))
              : null,
          child: Text(t,
              style: OnoteType.ui.copyWith(
                  color: color ?? s.textPrimary,
                  fontWeight: strong ? FontWeight.w600 : null)),
        );
    String said(bool? v) => v == null ? '?' : v ? '1' : '0';
    return Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      children: [
        TableRow(
          decoration:
              BoxDecoration(border: Border(bottom: BorderSide(color: s.border))),
          children: [
            for (final (i, id) in run.inputs.indexed)
              cell(_nameOf(id, i), strong: true),
            for (final (i, id) in run.outputs.indexed)
              cell(_nameOf(id, i), strong: true, rule: i == 0),
          ],
        ),
        for (final row in table)
          TableRow(
            // The one it is at now.
            decoration: BoxDecoration(
                color: [
              for (final (i, id) in run.inputs.indexed)
                row.into[i] == play.on.contains(id)
            ].every((v) => v)
                    ? scheme.primary.withValues(alpha: .13)
                    : null),
            children: [
              for (final v in row.into) cell(said(v)),
              for (final (i, v) in row.out.indexed)
                cell(said(v),
                    strong: true,
                    rule: i == 0,
                    color: v == true ? scheme.primary : null),
            ],
          ),
      ],
    );
  }
}

/// A name and whether it is on. With [onTap] it can be turned over.
class _Bit extends StatelessWidget {
  const _Bit({required this.name, required this.on, this.onTap});
  final String name;
  final bool? on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final lit = on == true;
    final body = Container(
      constraints: const BoxConstraints(minHeight: 38, minWidth: 54, maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: lit ? scheme.primary.withValues(alpha: .13) : null,
        borderRadius: OnoteRadius.mdAll,
        border: Border.all(
            color: lit
                ? scheme.primary
                : onTap == null
                    ? Colors.transparent
                    : s.borderStrong,
            width: lit ? 1.5 : 1),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: OnoteType.title.copyWith(color: s.textPrimary)),
        ),
        const SizedBox(width: 8),
        Text(on == null ? '?' : lit ? '1' : '0',
            style: OnoteType.title
                .copyWith(color: lit ? scheme.primary : s.textSecondary)),
      ]),
    );
    if (onTap == null) return Semantics(value: '$on', child: body);
    return Semantics(
      toggled: lit,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: OnoteRadius.mdAll,
        onTap: onTap,
        child: body,
      ),
    );
  }
}

class _LitPainter extends CustomPainter {
  _LitPainter(
      {required this.matrix,
      required this.wires,
      required this.gates,
      required this.color,
      required this.signs,
      required this.off,
      required this.ground,
      required this.ink});
  final Matrix4 matrix;
  final List<FlowArrow> wires;
  final List<(Path, Color)> gates;
  final List<({Offset at, bool? on})> signs;
  final Color color, off, ground, ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..transform(matrix.storage);
    FlowArrowPainter(wires).paint(canvas, size);
    for (final (g, color) in gates) {
      canvas
        ..drawPath(
            g,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 11
              ..strokeJoin = StrokeJoin.round
              ..color = color.withValues(alpha: .26))
        ..drawPath(g, Paint()..color = color.withValues(alpha: .2))
        ..drawPath(
            g,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..strokeJoin = StrokeJoin.round
              ..color = color);
    }
    for (final s in signs) {
      final lit = s.on == true;
      canvas
        ..drawCircle(s.at, 9, Paint()..color = lit ? color : ground)
        ..drawCircle(
            s.at,
            9,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = lit ? color : off);
      final t = TextPainter(
          text: TextSpan(
              text: s.on == null ? '?' : lit ? '1' : '0',
              style: OnoteType.small.copyWith(
                  color: lit ? ink : off, fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr)
        ..layout();
      t.paint(canvas, s.at - Offset(t.width / 2, t.height / 2));
      t.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LitPainter old) => true;
}
