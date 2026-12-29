/// Stepping through a diagram: everything but the way taken fades, and a card
/// at the foot of the page says where it has got to and offers the ways on.
///
/// The card stays in one place, so going on is pressing the same button again.
/// One way on is one button; a choice is a button for each, and none of them is
/// picked for anybody (owner, 24 Dec).
///
/// A flowchart with sums in it is run as it is gone through: the card then also
/// has what everything is now, what was shown, and the chart as code, and a
/// question that can be worked out has only the way that is right.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;

import '../editor/code_cell.dart' show codeIsDark;
import '../editor/code_highlight.dart';
import '../editor/key_chords.dart' show isShortcutChord;
import '../l10n/l10n.dart';
import '../markdown/md_render.dart' show MarkdownView;
import '../model/diagram_walk.dart';
import '../model/flow_code.dart';
import '../model/flow_look.dart';
import '../model/flow_python.dart';
import '../model/flowchart.dart' show FlowSide;
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import '../state/app_state.dart';
import '../state/flowchart_ops.dart';
import '../theme/onote_theme.dart' show onoteFontFallback;
import '../theme/tokens.dart';
import '../ui/keyboard_map.dart' show keysIn;
import 'canvas_controller.dart';
import 'flow_view.dart';

class DiagramWalkView extends StatefulWidget {
  const DiagramWalkView(
      {super.key, required this.app, required this.controller});
  final AppState app;
  final CanvasController controller;

  @override
  State<DiagramWalkView> createState() => _DiagramWalkViewState();
}

class _DiagramWalkViewState extends State<DiagramWalkView> {
  final _focus = FocusNode(debugLabel: 'diagram walk');
  final _card = GlobalKey();
  final _typed = TextEditingController();
  final _typing = FocusNode(debugLabel: 'walk-answer');
  bool _showCode = false;

  /// The ways an arrow key could have meant, where that was more than one, and
  /// the key. One of them has the focus, and its arrow is lit on the page.
  ({FlowSide key, List<String> ways})? _between;
  final Map<String, FocusNode> _buttons = {};

  FocusNode _buttonOf(WayOn way) => _buttons.putIfAbsent(
      way.arrow.id,
      () => FocusNode(debugLabel: 'way on')
        ..addListener(() {
          if (mounted) setState(() {});
        }));

  /// The way on whose button the keyboard is at.
  WayOn? _aimed(List<WayOn> ways) =>
      ways.where((w) => _buttons[w.arrow.id]?.hasFocus ?? false).firstOrNull;

  /// It went on for as long as it may without getting to an end.
  DiagramWalk? _stillGoing;

  // What the page said when it was last read, and what that comes to.
  (String, FlowProgram, FlowPython?)? _read;

  /// The chart as it is now, read again only when a word of it has changed.
  FlowProgram? _programOf(DiagramWalk walk) {
    if (walk.states == null) return null;
    final start = walk.steps.first.$2;
    final all = app.wholeDiagram([app.blockById(start)!]);
    final key = StringBuffer(start);
    for (final b in all) {
      key.write('\u0000${b.id}\u0001${b.content}');
    }
    if (_read?.$1 != '$key') {
      final run = FlowProgram.of(all, start);
      _read = run == null ? null : ('$key', run, null);
    }
    return _read?.$2;
  }

  FlowPython get _python {
    final (key, run, code) = _read!;
    final c = code ?? flowPython(run);
    _read = (key, run, c);
    return c;
  }

  AppState get app => widget.app;
  CanvasController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    app.diagramWalk.addListener(_moved);
    if (app.diagramWalk.value != null) _moved();
  }

  @override
  void dispose() {
    app.diagramWalk.removeListener(_moved);
    _focus.dispose();
    _typed.dispose();
    _typing.dispose();
    for (final f in _buttons.values) {
      f.dispose();
    }
    super.dispose();
  }

  /// A new step: the keys go to the card, and the shape comes into view.
  void _moved() {
    _between = null;
    _follow = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final walk = app.diagramWalk.value;
      if (!mounted || walk == null) return;
      _takeKeys(walk);
      final b = app.blockById(walk.at);
      if (b == null) return;
      final card = _card.currentContext?.size?.height ?? 0;
      final clear = Rect.fromLTRB(
              0, 0, c.viewport.width, c.viewport.height - card - 24)
          .deflate(12);
      final r = _onScreen(app.blockRect(b));
      if (r.left >= clear.left &&
          r.right <= clear.right &&
          r.top >= clear.top &&
          r.bottom <= clear.bottom) {
        return;
      }
      // To the middle of the page that shows, which is above the card.
      c.glideTo(app.blockRect(b).center + Offset(0, card / 2 / c.scale));
    });
  }

  /// The keys are the card's: its answer's, where it waits for one.
  void _takeKeys(DiagramWalk walk) =>
      (_asks(walk) == null ? _focus : _typing).requestFocus();

  FlowAsk? _asks(DiagramWalk walk) => walk.states == null
      ? null
      : _programOf(walk)?.waitsFor(walk.at, walk.state!);

  Rect _onScreen(Rect r) =>
      Rect.fromPoints(c.pageToScreen(r.topLeft), c.pageToScreen(r.bottomRight));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([app, app.diagramWalk]),
      builder: (context, _) {
        final was = app.diagramWalk.value;
        if (was == null) return const SizedBox.shrink();
        final walk = was.page == app.pageId ? was.on(app.blocks) : null;
        if (!identical(walk, was)) {
          // Another page, or something it went by was deleted.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (app.diagramWalk.value == was) app.diagramWalk.value = walk;
          });
        }
        if (walk == null) return const SizedBox.shrink();
        return Stack(children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _veil(context, walk)),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 16,
            child: Center(child: _cardFor(context, walk)),
          ),
        ]);
      });

  _VeilPainter _veil(BuildContext context, DiagramWalk walk) {
    // Each lights up in its own colour, and an arrow without one in that of the
    // shape it goes to.
    final plain = context.surfaces.textPrimary;
    Color lit(Block b) => flowGlow(context, b) ?? plain;
    final been = Path();
    for (final id in {for (final s in walk.steps) s.$2}) {
      final b = app.blockById(id)!;
      been.addPath(
          FlowLook.of(b).outline(app.blockRect(b).inflate(1)),
          Offset.zero);
    }
    final at = app.blockById(walk.at)!;
    final to = {
      for (final (arrow, shape) in walk.steps)
        if (arrow != null) arrow: app.blockById(shape)!
    };
    if (_aimed(waysOn(app.blocks, walk.at)) case final way?) {
      to[way.arrow.id] = way.to;
      been.addPath(
          FlowLook.of(way.to).outline(app.blockRect(way.to).inflate(1)),
          Offset.zero);
    }
    final went = [for (final id in to.keys) app.blockById(id)!];
    // The words on an arrow gone along are part of the way, and its line stops
    // for them.
    final words = Path();
    for (final a in went) {
      if (flowLabelRect(context, a, app.flow.pathOf(a)) case final r?) {
        words.addRect(r);
        been.addPath(Path()..addRect(r), Offset.zero);
      }
    }
    return _VeilPainter(
      matrix: Matrix4.identity()
        ..translateByDouble(c.offset.dx, c.offset.dy, 0, 1)
        ..scaleByDouble(c.scale, c.scale, 1, 1),
      veil: context.surfaces.canvas,
      been: been,
      words: words,
      at: FlowLook.of(at).outline(app.blockRect(at)),
      ring: lit(at),
      arrows: [
        for (final a in went)
          () {
            final v = flowArrow(context, app.flow.lookOf(a), app.flow.pathOf(a));
            return (
              path: v.path,
              tips: v.tips,
              dash: v.dash,
              color: flowGlow(context, a) ?? lit(to[a.id]!),
              under: v.under,
              width: math.max(2.4, v.width),
              radius: v.radius,
              halo: null,
            );
          }()
      ],
    );
  }

  void _go(WayOn way) {
    final walk = app.diagramWalk.value;
    if (walk != null) {
      app.diagramWalk.value = walk.along(way, _programOf(walk));
    }
  }

  void _tell(FlowProgram run) {
    final typed = _typed.text;
    final walk = app.diagramWalk.value;
    if (typed.trim().isEmpty || walk == null) return;
    _typed.clear();
    app.diagramWalk.value = walk.told(run, typed);
  }

  void _runOn(FlowProgram run) {
    final (:walk, :more) = app.diagramWalk.value!.onward(run);
    _stillGoing = more ? walk : null;
    app.diagramWalk.value = walk;
  }

  KeyEventResult _onKey(KeyEvent e, DiagramWalk walk, List<WayOn> ways) {
    if (e is! KeyDownEvent || _typing.hasFocus) return KeyEventResult.ignored;
    final k = e.logicalKey;
    // Words picked out of what was shown have the keys: an answer typed then
    // still goes into its field.
    final ch = e.character ?? '';
    if (_asks(walk) != null &&
        ch.trim().isNotEmpty &&
        ch.codeUnitAt(0) >= 0x20 &&
        !isShortcutChord(e)) {
      _typed.value = TextEditingValue(
          text: '${_typed.text}$ch',
          selection: TextSelection.collapsed(offset: _typed.text.length + 1));
      _typing.requestFocus();
      return KeyEventResult.handled;
    }
    final key = switch (k) {
      LogicalKeyboardKey.arrowLeft => FlowSide.left,
      LogicalKeyboardKey.arrowRight => FlowSide.right,
      LogicalKeyboardKey.arrowUp => FlowSide.top,
      LogicalKeyboardKey.arrowDown => FlowSide.bottom,
      _ => null,
    };
    if (key != null) {
      if (ways.length < 2 || !_choose(key, walk, ways)) {
        // Nothing that way: on is right or down, and back is the other two.
        final on = key == FlowSide.right || key == FlowSide.bottom;
        if (on && ways.length == 1) {
          _go(ways.single);
        } else if (!on && walk.back != null) {
          app.diagramWalk.value = walk.back;
        }
      }
    } else if (ways.length == 1 &&
        // On a button of the card, these press that button.
        _focus.hasPrimaryFocus &&
        (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.space)) {
      _go(ways.single);
    } else if (walk.back != null && k == LogicalKeyboardKey.backspace) {
      app.diagramWalk.value = walk.back;
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// Go the way [key] points. Where several do, the first press picks the
  /// straightest: across them the arrow keys go from one to the next, and the
  /// same key again, or Enter, goes. False with nothing that way.
  bool _choose(FlowSide key, DiagramWalk walk, List<WayOn> ways) {
    final aimed = _aimed(ways), between = _between;
    if (aimed != null && between != null && between.ways.contains(aimed.arrow.id)) {
      if (key == between.key) {
        _go(aimed);
        return true;
      }
      if (key != between.key.opposite) {
        // In the order they lie in, and one on top of another in its turn.
        double along(WayOn w) {
          final c = app.blockRect(w.to).center;
          return c.dx * key.out.dx.abs() + c.dy * key.out.dy.abs();
        }

        final row = [
          for (final w in ways) if (between.ways.contains(w.arrow.id)) w
        ];
        final order = [...row.indexed]..sort((a, b) {
            final d = along(a.$2).compareTo(along(b.$2));
            return d != 0 ? d : a.$1 - b.$1;
          });
        final by = key.out.dx + key.out.dy > 0 ? 1 : -1;
        final i = order.indexWhere((w) => w.$2.arrow.id == aimed.arrow.id) + by;
        if (i >= 0 && i < order.length) {
          _buttonOf(order[i].$2).requestFocus();
          return true;
        }
      }
    }
    final at = app.blockById(walk.at);
    if (at == null) return true;
    final some = waysToward(
        key,
        [
          for (final w in ways)
            if (aimed == null ||
                between == null ||
                !between.ways.contains(w.arrow.id) ||
                key == between.key.opposite)
              w
        ],
        app.blockRect(at),
        app.flow,
        app.blockRect,
        walk.at);
    if (some.isEmpty) {
      return aimed != null && between != null && key != between.key.opposite;
    }
    if (some.length == 1) {
      _go(some.single);
      return true;
    }
    _between = (key: key, ways: [for (final w in some) w.arrow.id]);
    _buttonOf(some.first).requestFocus();
    return true;
  }

  /// What a way on is called: the words on its arrow, or else where it goes.
  static String _nameOf(L l, WayOn way) {
    String first(Block b) => plainTextOf('${b.content['text'] ?? ''}').split('\n').first.trim();
    final on = first(way.arrow);
    if (on.isNotEmpty) return on;
    final to = first(way.to);
    return to.isNotEmpty ? to : flowNameOf(l, way.to);
  }

  Widget _cardFor(BuildContext context, DiagramWalk walk) {
    final l = L.of(context);
    final s = context.surfaces;
    final b = app.blockById(walk.at)!;
    final run = _programOf(walk), state = walk.state;
    final asks = run?.waitsFor(walk.at, state!);
    final on = run == null || asks != null || state!.trouble != null
        ? null
        : run.onward(walk.at, state);
    // A step that cannot be done is not gone past.
    final stuck = run != null && state!.trouble != null;
    final ways = asks != null || stuck
        ? const <WayOn>[]
        : on?.way != null
            ? [on!.way!]
            : waysOn(app.blocks, walk.at);
    final trouble = run == null ? null : state!.trouble ?? on?.trouble;
    final words = '${b.content['text'] ?? ''}'.trim();
    return Focus(
      focusNode: _focus,
      onKeyEvent: (_, e) => _onKey(e, walk, ways),
      child: Listener(
        onPointerDown: (e) => app.claimedPointers.add(e.pointer),
        // Pressed in the card, and nothing in it took the keys.
        onPointerUp: (_) => WidgetsBinding.instance.addPostFrameCallback((_) {
          final walk = app.diagramWalk.value;
          if (mounted && walk != null && !_focus.hasFocus) _takeKeys(walk);
        }),
        // Two fingers on a trackpad scroll what is in the card, not the page.
        onPointerPanZoomStart: (e) => app.claimedPointers.add(e.pointer),
        onPointerPanZoomEnd: (e) => app.claimedPointers.remove(e.pointer),
        child: Material(
          key: _card,
          elevation: 3,
          color: s.raised,
          shape: RoundedRectangleBorder(
              borderRadius: OnoteRadius.lgAll,
              side: BorderSide(color: s.border)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
                minWidth: math.min(400, c.viewport.width - 24), maxWidth: 580),
            child: IntrinsicWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, size: OnoteIcon.lg),
                      tooltip: l.commonBack,
                      onPressed: walk.back == null
                          ? null
                          : () => app.diagramWalk.value = walk.back,
                    ),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                              minHeight: 48,
                              maxHeight: math.max(60, c.viewport.height * .3)),
                          child: Center(
                            heightFactor: 1,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 8),
                              child: words.isEmpty
                                  ? Text(flowNameOf(l, b),
                                      style: OnoteType.headline
                                          .copyWith(color: s.textSecondary))
                                  : MarkdownView(
                                      text: words,
                                      align: TextAlign.center,
                                      baseStyle: OnoteType.headline.copyWith(
                                              color: s.textPrimary)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (run != null)
                      IconButton(
                        icon: const Icon(Icons.code, size: OnoteIcon.lg),
                        isSelected: _showCode,
                        tooltip: l.insertCode,
                        onPressed: () => setState(() {
                          _showCode = !_showCode;
                          _follow = true;
                        }),
                      ),
                    IconButton(
                      icon: const Icon(Icons.close, size: OnoteIcon.lg),
                      tooltip: keysIn(l, '${l.commonClose} (Esc)'),
                      onPressed: () => app.diagramWalk.value = null,
                    ),
                  ]),
                  if (run != null) ..._worked(context, walk, run),
                  if (trouble != null)
                    _notice(
                        context,
                        trouble.name == null
                            ? l.flowCantWork
                            : l.flowNoValue(trouble.name!))
                  else if (identical(walk, _stillGoing))
                    _notice(context, l.flowStillGoing(walk.steps.length - 1)),
                  const SizedBox(height: 10),
                  if (asks != null)
                    _answer(context, run!, asks)
                  else if (run != null && ways.length == 1)
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Flexible(child: _next(context, ways.single, on!)),
                      const SizedBox(width: 8),
                      Tooltip(
                        message: l.flowRunOn,
                        child: OutlinedButton(
                          onPressed: () => _runOn(run),
                          child: Icon(Icons.fast_forward_outlined,
                              size: OnoteIcon.lg, semanticLabel: l.flowRunOn),
                        ),
                      ),
                    ])
                  else if (ways.length == 1)
                    Tooltip(
                      message: _nameOf(l, ways.single),
                      child: FilledButton(
                        onPressed: () => _go(ways.single),
                        child: Icon(Icons.arrow_forward,
                            size: OnoteIcon.lg, semanticLabel: l.commonNext),
                      ),
                    )
                  else if (ways.isEmpty)
                    Tooltip(
                      message: l.flowWalkAgain,
                      child: OutlinedButton(
                        onPressed: walk.steps.length < 2
                            ? null
                            : () => app.diagramWalk.value = walk.again,
                        child: Icon(Icons.replay,
                            size: OnoteIcon.md, semanticLabel: l.flowWalkAgain),
                      ),
                    )
                  else
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final w in ways)
                          OutlinedButton(
                            focusNode: _buttonOf(w),
                            onPressed: () => _go(w),
                            child: Text(_nameOf(l, w),
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                    ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// On to the next shape. Out of a question it says which way that is.
  Widget _next(BuildContext context, WayOn way,
      ({WayOn? way, bool ask, FlowTrouble? trouble}) on) {
    final l = L.of(context);
    final asked = waysOn(app.blocks, app.diagramWalk.value!.at).length > 1;
    final icon = Icon(Icons.arrow_forward, size: OnoteIcon.lg, semanticLabel: l.commonNext);
    return Tooltip(
      message: _nameOf(l, way),
      child: asked
          ? FilledButton.icon(
              onPressed: () => _go(way),
              iconAlignment: IconAlignment.end,
              icon: icon,
              label: Text(_nameOf(l, way),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            )
          : FilledButton(onPressed: () => _go(way), child: icon),
    );
  }

  Widget _notice(BuildContext context, String words) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.warning_amber_rounded,
              size: OnoteIcon.sm, color: context.surfaces.warning),
          const SizedBox(width: 6),
          Flexible(
            child: Semantics(
              liveRegion: true,
              child: Text(words,
                  style: OnoteType.ui.copyWith(
                          color: context.surfaces.textPrimary)),
            ),
          ),
        ]),
      );

  Widget _answer(BuildContext context, FlowProgram run, FlowAsk asks) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _typed,
              focusNode: _typing,
              autocorrect: false,
              // It stays ready to type in while the code is looked at.
              onTapOutside: (_) {},
              decoration: InputDecoration(
                  isDense: true, labelText: asks.asked ?? asks.name),
              onSubmitted: (_) => _tell(run),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder(
            valueListenable: _typed,
            builder: (context, v, _) => FilledButton(
              onPressed: v.text.trim().isEmpty ? null : () => _tell(run),
              child: Icon(Icons.arrow_forward,
                  size: OnoteIcon.lg, semanticLabel: L.of(context).commonNext),
            ),
          ),
        ]),
      );

  TextStyle _mono(BuildContext context) =>
      OnoteType.mono.copyWith(
          fontFamilyFallback: onoteFontFallback,
          height: 1.45,
          color: context.surfaces.textPrimary);

  /// What everything is now, what was shown, and the code.
  List<Widget> _worked(BuildContext context, DiagramWalk walk, FlowProgram run) {
    final s = context.surfaces;
    final mono = _mono(context);
    final state = walk.state!;
    final before = walk.states!.length < 2
        ? FlowState.none
        : walk.states![walk.states!.length - 2];
    final said = FlowSaid.last(state.said, 100);
    final room = math.max(48.0, c.viewport.height * .16);
    Widget box(Widget child, {double? most}) => Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(6, 6, 6, 0),
          constraints: BoxConstraints(maxHeight: most ?? room),
          decoration: BoxDecoration(
              color: s.canvas,
              borderRadius: OnoteRadius.mdAll,
              border: Border.all(color: s.border)),
          child: child,
        );
    return [
      if (state.vars.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: room),
            child: SingleChildScrollView(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final MapEntry(key: k, value: v) in state.vars.entries)
                    _value(context, state.names[k] ?? k, flowText(v),
                        fresh: before.vars[k] != v),
                ],
              ),
            ),
          ),
        ),
      if (said.isNotEmpty)
        box(SingleChildScrollView(
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Align(
            alignment: Alignment.topLeft,
            child: SelectableText(said.join('\n'), style: mono),
          ),
        )),
      if (_showCode) box(_codeOf(context, walk), most: room * 1.6),
    ];
  }

  Widget _value(BuildContext context, String name, String value,
      {required bool fresh}) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: fresh ? scheme.primary.withValues(alpha: .1) : null,
        borderRadius: BorderRadius.circular(OnoteRadius.full),
        border: Border.all(color: fresh ? scheme.primary : s.border),
      ),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: '$name  ', style: TextStyle(color: s.textSecondary)),
          TextSpan(
              text: value.isEmpty ? '""' : value,
              style: _mono(context).copyWith(fontWeight: FontWeight.w600)),
        ]),
        style: OnoteType.small,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  final _line = GlobalKey();

  /// The code goes to its line when that changes, and is otherwise left where
  /// it was scrolled to.
  bool _follow = true;

  Widget _codeOf(BuildContext context, DiagramWalk walk) {
    final l = L.of(context);
    final mono = _mono(context);
    final dark = codeIsDark(context);
    final (:code, :lines) = _python;
    final here = {...?lines[walk.at]};
    final first = here.isEmpty ? -1 : here.reduce(math.min);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final at = _line.currentContext;
      if (_follow && at != null && at.mounted) {
        _follow = false;
        Scrollable.ensureVisible(at, alignment: .4);
      }
    });
    return Stack(children: [
      SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, line) in code.split('\n').indexed)
                  Container(
                    key: i == first ? _line : null,
                    color: here.contains(i)
                        ? Theme.of(context).colorScheme.primary.withValues(alpha: .14)
                        : null,
                    padding: const EdgeInsets.only(left: 10, right: 72),
                    child: Text.rich(
                        TextSpan(children: highlightCode(line, 'python', dark)),
                        style: mono),
                  ),
              ],
            ),
          ),
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: Row(children: [
          IconButton(
            icon: const Icon(Icons.copy_outlined, size: OnoteIcon.sm),
            visualDensity: VisualDensity.compact,
            tooltip: l.codeCopy,
            onPressed: () => Clipboard.setData(ClipboardData(text: code)),
          ),
          if (!app.notebookIsReadOnly(app.notebookId ?? ''))
            IconButton(
              icon: const Icon(Icons.post_add, size: OnoteIcon.sm),
              visualDensity: VisualDensity.compact,
              tooltip: l.flowCodeToPage,
              onPressed: () => app.addFlowCode(walk.at, code),
            ),
        ]),
      ),
    ]);
  }
}

/// The fade over the page, with the way taken cut out of it.
class _VeilPainter extends CustomPainter {
  _VeilPainter(
      {required this.matrix,
      required this.veil,
      required this.been,
      required this.words,
      required this.at,
      required this.ring,
      required this.arrows});
  final Matrix4 matrix;
  final Color veil, ring;
  final Path been, words, at;
  final List<FlowArrow> arrows;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final page = (Path()..addRect(Offset.zero & size));
    canvas.drawPath(
        Path.combine(
            PathOperation.difference, page, been.transform(matrix.storage)),
        Paint()..color = veil.withValues(alpha: .68));
    // Where it has been is there to be seen, and where it is stands out.
    canvas.drawPath(
        Path.combine(
            PathOperation.difference,
            been.transform(matrix.storage),
            (Path.from(at)..addPath(words, Offset.zero))
                .transform(matrix.storage)),
        Paint()..color = veil.withValues(alpha: .34));
    canvas.transform(matrix.storage);
    canvas
      ..drawPath(
          at,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 20
            ..strokeJoin = StrokeJoin.round
            ..color = ring.withValues(alpha: .34))
      ..drawPath(at, Paint()..color = ring.withValues(alpha: .12))
      ..save()
      ..clipPath(Path.combine(
          PathOperation.difference, Path()..addRect(Rect.largest), words));
    FlowArrowPainter(arrows).paint(canvas, size);
    canvas.restore();
    canvas
      ..drawPath(
          at,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeJoin = StrokeJoin.round
            ..color = ring)
      ..restore();
  }

  @override
  bool shouldRepaint(_VeilPainter old) => true;
}
