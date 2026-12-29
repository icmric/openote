/// What a diagram works out for itself after each change to it: where light
/// goes through a lens, which work cannot be late, and what the other way out
/// of a question says.
///
/// Called for each edit ([AppState.markDirty]), so it does nothing on a page
/// with nothing to work out, and writes only what comes out different.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../l10n/l10n.dart' show L;
import '../model/answers.dart';
import '../model/critical_path.dart';
import '../model/diagram_kinds.dart';
import '../model/diagram_starters.dart';
import '../model/flow_parts.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/number_line.dart' show numberIn;
import '../model/ray_measures.dart';
import '../model/ray_optics.dart';
import 'app_state.dart';
import 'diagram_blocks.dart' show flowShapeBlock;
import 'flowchart_ops.dart';
import 'number_line_ops.dart';

/// The colour of the way that takes longest.
const kCriticalColour = 'coral';

extension DiagramFollow on AppState {
  /// The same for the boxes of a page that is not the open one, which are
  /// about to be written.
  void followDiagramsOn(List<Block> page) {
    final open = blocks;
    blocks = page;
    try {
      followDiagrams();
    } finally {
      blocks = open;
    }
  }

  void followDiagrams() {
    if (diagramsHeld) return;
    var critical = false;
    Block? answer, axis;
    final lines = <Block>[];
    for (final b in blocks) {
      if (!b.type.isFlow) continue;
      critical |= b.content['diagram'] == DiagramKind.criticalPath.name;
      if (b.content['ray'] == 'axis') axis = b;
      if (b.content['line'] == 'axis') lines.add(b);
      if (b.content['auto'] != null) answer = b;
    }
    if (critical) _followTimes();
    if (answer != null) _followAnswers(strings);
    lines.forEach(followNumberLine);
    if (axis != null) {
      for (final b in [...blocks]) {
        if (b.content['ray'] == 'axis' && b.type == BlockType.shape) {
          _followLight(b);
        }
      }
    }
  }

  // ── Taken by one of its parts ──────────────────────────────────────────

  /// What a part of [whole] is for, where the rest of it follows that.
  static String? _roleOf(Block b) =>
      b.content['ray'] as String? ?? lineRole(b);

  /// Whether taking [b] takes all of the diagram.
  static bool _carries(Block b) {
    final r = _roleOf(b);
    return const {'axis', 'number', 'value'}.contains(r) ||
        r != null && r.startsWith(kMeasure);
  }

  /// What goes with [ids] when they are moved: everything on a line the rest
  /// stands on, and with what joins two points, those.
  Set<String> alongWith(Set<String> ids) {
    final wholes = {
      for (final b in blocks)
        if (ids.contains(b.id) &&
            _carries(b) &&
            b.content['whole'] != null)
          b.content['whole']
    };
    return {
      if (wholes.isNotEmpty)
        for (final b in blocks)
          if (wholes.contains(b.content['whole'])) b.id,
      for (final b in blocks)
        if (ids.contains(b.id) && _roleOf(b) == 'span')
          for (final e in [flowFrom(b), flowTo(b)])
            if (e.id case final id?) id,
    };
  }

  /// Where the [carried] are, if they are parts of a diagram the rest of which
  /// follows them, and not all of it. Null for anything else.
  Map<String, Offset>? leadsDiagram(Set<String> carried) {
    final mine = [
      for (final b in blocks)
        if (carried.contains(b.id) && !b.locked) b
    ];
    if (mine.isEmpty ||
        mine.any((b) => _roleOf(b) == null || _carries(b))) {
      return null;
    }
    return {for (final b in mine) b.id: Offset(b.x, b.y)};
  }

  /// A drag of the parts that were at [from], now [by] from there: they go
  /// along the line they are on, and the rest of the diagram with them.
  void leadDiagram(Map<String, Offset> from, Offset by) {
    for (final b in blocks) {
      final at = from[b.id];
      if (at == null || b.type != BlockType.shape) continue;
      b.x = at.dx + by.dx;
      if (!snapOverride && b.content['ray'] != null) _toMeasure(b);
      if (!snapOverride && b.content['ray'] == 'object') _toFocus(b);
      if (!snapOverride && lineRole(b) == 'point') snapToNumber(b);
    }
    followDiagrams();
  }

  /// Where distances are shown they go in halves of a centimetre.
  void _toMeasure(Block b) {
    Block? part(String r) => blocks
        .where((o) => o.content['ray'] == r && o.content['whole'] == b.content['whole'])
        .firstOrNull;
    final optic = part('optic');
    if (part('axis')?.content['measure'] != true || optic == null || optic == b) return;
    const half = kRayCm / 2;
    final x = blockRect(optic).center.dx, off = b.x + b.w / 2 - x;
    b.x = x + (off / half).round() * half - b.w / 2;
  }

  /// A thing near a focus, or twice as far off, is put on it: that is where
  /// what is seen changes, and no hand finds it to the pixel.
  void _toFocus(Block b) {
    Block? part(String r) => blocks
        .where((o) => o.content['ray'] == r && o.content['whole'] == b.content['whole'])
        .firstOrNull;
    final optic = part('optic'), optics = part('axis')?.content['optics'];
    final f = optics is Map ? optics['f'] : null;
    if (optic == null || f is! num) return;
    final x = blockRect(optic).center.dx;
    for (final to in [x - f, x - 2 * f, x + f, x + 2 * f]) {
      if ((b.x + b.w / 2 - to).abs() < 5 / canvas.scale) b.x = to - b.w / 2;
    }
  }

  void _box(Block b, Rect r) {
    if ((b.x - r.left).abs() < .05 &&
        (b.y - r.top).abs() < .05 &&
        (b.w - r.width).abs() < .05 &&
        ((b.h ?? 0) - r.height).abs() < .05) {
      return;
    }
    b
      ..x = r.left
      ..y = r.top
      ..w = r.width
      ..h = r.height
      ..updatedAt = nowMs();
  }

  void _set(Block b, Map<String, dynamic> put, [Set<String> drop = const {}]) {
    b
      ..content = {
        for (final e in b.content.entries)
          if (!drop.contains(e.key)) e.key: e.value,
        ...put,
      }
      ..updatedAt = nowMs();
  }

  // ── The longest way through some work ──────────────────────────────────

  void _followTimes() {
    final seen = <String>{};
    for (final first in [...blocks]) {
      if (first.content['diagram'] != DiagramKind.criticalPath.name ||
          seen.contains(first.id)) {
        continue;
      }
      final all = wholeDiagram([first]);
      seen.addAll([first.id, for (final b in all) b.id]);
      final long = criticalPath(all);
      // Nothing said about time: it is left as it was drawn.
      if (long == null) continue;
      for (final b in all) {
        // Somebody chose a colour for this one.
        if (b.content['byHand'] == true) continue;
        final on = b.content['critical'] == true;
        if (long.contains(b.id) == on) continue;
        if (on) {
          _set(b, {
            if (b.content['plain'] case final c?) 'color': c,
          }, {'critical', 'plain', 'color', 'lineWidth'});
        } else {
          _set(b, {
            'critical': true,
            if (b.content['color'] case final c? when c != kCriticalColour)
              'plain': c,
            'color': kCriticalColour,
            if (b.type == BlockType.connector) 'lineWidth': 3,
          });
        }
      }
    }
  }

  // ── Yes and no ─────────────────────────────────────────────────────────

  /// `auto` on an arrow is what the app wrote on it. While it still says that,
  /// it goes with what somebody writes on the other.
  void _followAnswers(L l) {
    for (final c in blocks) {
      final wrote = c.content['auto'];
      if (wrote == null || c.type != BlockType.connector || c.content['text'] != wrote) {
        continue;
      }
      final from = flowFrom(c).id;
      if (from == null) continue;
      final others = [
        for (final o in blocks)
          if (o.type == BlockType.connector && o.id != c.id && flowFrom(o).id == from) o
      ];
      if (others.length != 1 || others.single.content['auto'] == others.single.content['text']) {
        continue;
      }
      final to = oppositeOf('${others.single.content['text'] ?? ''}', yes: l.flowYes);
      if (to != null && to != wrote) _set(c, {'text': to, 'auto': to});
    }
  }

  // ── Light ──────────────────────────────────────────────────────────────

  void _followLight(Block axis) {
    final whole = axis.content['whole'];
    if (whole == null) return;
    final role = <String, Block>{};
    for (final b in blocks) {
      final r = b.content['ray'];
      if (r is String && b.content['whole'] == whole) role.putIfAbsent(r, () => b);
    }
    final optic = role['optic'], thing = role['object'];
    final part = optic == null ? null : FlowPart.of(optic);
    if (optic == null || thing == null || part == null || !kOptics.contains(part)) {
      return;
    }
    final line = blockRect(axis), y = line.center.dy;
    double mid(Block b) => blockRect(b).center.dx;
    final was = axis.content['optics'];
    final had = was is Map ? was : const {};
    var f = (had['f'] is num ? had['f'] as num : 85).toDouble();
    List<double> now() => [
          for (final r in const ['optic', 'object', 'image', 'near', 'far'])
            role[r] == null ? 0 : (mid(role[r]!) - line.left).roundToDouble(),
          for (final r in const ['object', 'image'])
            role[r] == null ? 0 : blockRect(role[r]!).height.roundToDouble(),
          blockRect(optic).height.roundToDouble(),
          blockRect(axis).width.roundToDouble(),
        ];
    final at = now(), before = had['at'];
    final measured = axis.content['measure'] == true;
    final marks = {
      for (final e in role.entries)
        if (e.key.startsWith(kMeasure)) e.key: e.value
    };
    // What somebody has written over one of them, once they are done.
    var comma = had['comma'] == true;
    final wrote = <String, double>{};
    for (final MapEntry(key: r, value: b) in marks.entries) {
      if (b.id == editingBlockId) {
        waitingToFollow = b.id;
        continue;
      }
      final text = '${b.content['text'] ?? ''}';
      if (text == b.content['said'] ||
          !const {'f', 'u', 'v', 'hu'}.contains(r.substring(kMeasure.length))) {
        continue;
      }
      final v = numberIn(measureIn(text));
      if (v == null || v <= 0) continue;
      wrote[r.substring(kMeasure.length)] = v * kRayCm;
      comma = text.contains(',') || comma && !text.contains('.');
      // Its own again.
      _set(b, {'said': text, 'key': ''});
    }
    bool moved(int i) =>
        before is List && before.length == at.length && before[i] != at[i];
    if (before is List &&
        before.length == at.length &&
        !measured &&
        marks.isEmpty &&
        had['with'] == part.name &&
        ![for (var i = 0; i < at.length; i++) i].any(moved) &&
        (blockRect(optic).center.dy - y).abs() < .6 &&
        (blockRect(thing).bottom - y).abs() < .6) {
      return;
    }

    final x = mid(optic), glass = blockRect(optic);
    // Taken by one of its focuses: that is what changes.
    for (final (i, r) in const [(3, 'near'), (4, 'far')]) {
      if (moved(i) && !moved(0) && role[r] != null) {
        f = (mid(role[r]!) - x).abs().clamp(24.0, 600.0);
      }
    }
    var tall = blockRect(thing).height;
    final right = mid(thing) <= x ? 1.0 : -1.0;
    var away = (x - mid(thing)) * right;
    final image = role['image'];
    if (image != null && !moved(1) && !moved(5) && !moved(0)) {
      if (moved(2)) {
        // Taken by the image: the thing goes to where that would come from.
        final u = awayFor(part, (mid(image) - x) * right, f);
        if (u != null) away = u;
      } else if (moved(6)) {
        final one = raysThrough(part, away: away, tall: 1, focus: f, half: 1);
        final by = one.image?.tall.abs() ?? 0;
        if (by > .02) tall = blockRect(image).height / by;
      }
    }
    if (wrote['f'] case final v?) f = v.clamp(24.0, 600.0);
    if (wrote['u'] case final v?) away = v;
    if (wrote['hu'] case final v?) tall = v;
    if (wrote['v'] case final v? when image != null) {
      // On the side it is on already.
      final u = awayFor(part, (mid(image) - x) * right < 0 ? -v : v, f);
      if (u != null) away = u;
    }
    away = math.max(10, away);
    tall = tall.clamp(8.0, 600.0);
    // As tall as somebody made it, and more where light would miss it.
    final own = moved(7) || had['glass'] is! num
        ? glass.height
        : (had['glass'] as num).toDouble();
    final half = math.max(own / 2, tall + 14);
    final seen = raysThrough(part, away: away, tall: tall, focus: f, half: half);

    // ── And everything put where that says ──
    final put = [for (final r in had['put'] is List ? had['put'] as List : role.keys) '$r'];
    final gone = <String>{};
    Offset on(double along, double up) => Offset(x + along * right, y - up);
    // [r]'s block, made from [like] where there has not been one. Null where
    // somebody took it away.
    Block? one(String r, Block? like) {
      if (role[r] case final b?) return b;
      if (put.contains(r) || like == null) return null;
      final b = Block(
          type: like.type,
          x: like.x,
          y: like.y,
          w: like.w,
          h: like.h,
          z: like.z,
          content: {...like.content, 'text': r == 'near' || r == 'far' ? 'F' : '', 'ray': r});
      blocks.insert(blocks.indexOf(like) + 1, b);
      put.add(r);
      return role[r] = b;
    }

    void none(String r) {
      final b = role.remove(r);
      put.remove(r);
      if (b != null) gone.add(b.id);
    }

    _box(optic, Rect.fromCenter(center: Offset(x, y), width: glass.width, height: half * 2));
    final path = part.pathAt();
    final facing = right > 0
        ? path
        : [
            for (final run in path ?? const <List<double>>[])
              [for (final (i, v) in run.indexed) i.isEven ? 100 - v : v]
          ];
    if (facing != null && '${optic.content['path']}' != '$facing') {
      _set(optic, {'path': facing});
    }
    final wide = blockRect(thing).width;
    _box(thing, Rect.fromLTWH(on(-away, 0).dx - wide / 2, y - tall, wide, tall));

    final there = seen.image;
    // Not off the page, where nobody would find it: the light still says where.
    final outside = there != null &&
        (on(there.along, 0).dx < wide / 2 || y - there.tall < AppState.contentTop);
    if (there == null || outside) {
      none('image');
    } else if (one('image', thing) case final b?) {
      final down = there.tall < 0, h = math.max(2.0, there.tall.abs());
      _box(b, Rect.fromLTWH(on(there.along, 0).dx - wide / 2, down ? y : y - h, wide, h));
      final virtual = seen.rays.first.back != null;
      final drawn = standingPath(down: down);
      if ('${b.content['path']}' != '$drawn' || (b.content['dash'] == true) != virtual) {
        _set(b, {'path': drawn, if (virtual) 'dash': true}, {if (!virtual) 'dash'});
      }
    }
    final shown = [
      for (final (r, d) in [('near', seen.near), ('far', seen.far)])
        if (d == null)
          () {
            none(r);
            return null;
          }()
        else
          () {
            final label = one(r, role[r == 'near' ? 'far' : 'near']);
            if (label != null) {
              final size = blockRect(label).size;
              _box(label, Rect.fromLTWH(on(d, 0).dx - size.width / 2,
                  r == 'near' ? y + 8 : y - 8 - size.height, size.width, size.height));
            }
            return on(d, 0).dx;
          }(),
    ];
    // The line is as long as somebody made it, and longer while it has to be.
    final longer = moved(8) ? null : had['line'];
    final [ownLeft, ownRight] = longer is List && longer.length == 2 && longer.every((v) => v is num)
        ? [for (final v in longer) line.left + (v as num)]
        : [line.left, line.right];
    final reach = [
      ownLeft, ownRight, on(-away, 0).dx - 60, x - f - 30, x + f + 30, //
      if (there != null) ...[on(there.along, 0).dx - 60, on(there.along, 0).dx + 60],
    ];
    final left = math.max(0.0, reach.reduce(math.min)), stop = reach.reduce(math.max);
    _box(axis, Rect.fromLTRB(left, line.top, stop, line.bottom));
    final ruled = axisPath(stop - left, [
      for (final d in shown)
        if (d != null) d - left,
    ]);
    if ('${axis.content['path']}' != '$ruled') _set(axis, {'path': ruled});

    void ends(Block c, Map<String, dynamic> from, Map<String, dynamic> to) {
      if ('${c.content['from']}${c.content['to']}' == '$from$to') return;
      _set(c, {'from': from, 'to': to}, {'bends'});
    }

    Map<String, dynamic> end(Block b, Offset p, Offset? where) =>
        FlowEnd(id: where == null ? null : b.id, at: p, on: where).toJson();
    // As much of the way from [a] to [to] as is on the page.
    Offset inside(Offset a, Offset to) {
      var t = 1.0;
      if (to.dx < 4 && to.dx < a.dx) t = math.min(t, (a.dx - 4) / (a.dx - to.dx));
      if (to.dy < 4 && to.dy < a.dy) t = math.min(t, (a.dy - 4) / (a.dy - to.dy));
      return Offset.lerp(a, to, math.max(0, t))!;
    }

    // One from before what goes on had a colour of its own.
    if (had['two'] != true) {
      for (final MapEntry(key: r, value: c) in role.entries) {
        if ((r.startsWith('out') || r.startsWith('back')) && c.content['color'] == kRayTo) {
          _set(c, {'color': kRayOn});
        }
      }
    }
    for (var i = 0; i < 3; i++) {
      final ray = i < seen.rays.length ? seen.rays[i] : null;
      if (ray == null) {
        for (final r in ['in$i', 'out$i', 'back$i']) {
          none(r);
        }
        continue;
      }
      final down = (half - ray.meets) / (2 * half);
      final across = part.surfaceAt(down);
      final hit = on((across - .5) * glass.width, ray.meets);
      final onGlass = Offset(right > 0 ? across : 1 - across, down);
      if (one('in$i', role['in0']) case final c?) {
        ends(c, end(thing, on(-away, tall), const Offset(.5, 0)),
            end(optic, hit, onGlass));
      }
      final tip = there == null || outside || role['image'] == null
          ? null
          : (role['image']!, Offset(.5, there.tall < 0 ? 1 : 0));
      if (one('out$i', role['out0'] ?? role['in0']) case final c?) {
        final to = inside(hit, on(ray.to.dx, ray.to.dy));
        ends(
            c,
            end(optic, hit, onGlass),
            ray.back == null && tip != null
                ? end(tip.$1, to, tip.$2)
                : end(optic, to, null));
      }
      if (ray.back == null || tip == null && !outside) {
        none('back$i');
      } else if (one('back$i', role['out0'] ?? role['in0']) case final c?) {
        if (c.content['dash'] != true) _set(c, {'dash': true, 'lineWidth': 1.2});
        final from = on(ray.back!.dx, ray.back!.dy);
        ends(c, end(optic, hit, onGlass),
            tip == null ? end(optic, inside(hit, from), null) : end(tip.$1, from, tip.$2));
      }
    }
    if (measured) {
      final says = strings;
      final all = measuresOf(part, seen,
          away: away, tall: tall, focus: f, half: half, comma: comma,
          real: says.rayReal, virtual: says.rayVirtual);
      _measure(axis, role, put, all, on);
      final said = {for (final m in all.marks) m.role, '${kMeasure}lines', '${kMeasure}arcs'};
      for (final r in marks.keys) {
        if (!said.contains(r)) none(r);
      }
    } else {
      for (final r in {...marks.keys, for (final r in put) if (r.startsWith(kMeasure)) r}) {
        none(r);
      }
    }
    if (gone.isNotEmpty) {
      blocks.removeWhere((b) => gone.contains(b.id));
      selectedIds.removeAll(gone);
      if (gone.contains(selectedBlockId)) selectedBlockId = selectedIds.firstOrNull;
    }
    for (final c in role.values) {
      if (c.type == BlockType.connector) framedArrow(c, flow.pathOf(c));
    }
    final base = blockRect(axis).left;
    final optics = {
        'f': f,
        if (comma) 'comma': true,
        'with': part.name,
        'at': [
          for (final v in [
            for (final r in const ['optic', 'object', 'image', 'near', 'far'])
              role[r] == null ? null : mid(role[r]!) - base,
          ])
            v == null ? 0.0 : v.roundToDouble(),
          for (final r in const ['object', 'image'])
            role[r] == null ? 0.0 : blockRect(role[r]!).height.roundToDouble(),
          blockRect(optic).height.roundToDouble(),
          blockRect(axis).width.roundToDouble(),
        ],
        'two': true,
        if (left != ownLeft || stop != ownRight)
          'line': [ownLeft - left, ownRight - left],
        if (blockRect(optic).height > own) 'glass': own,
        'put': put,
    };
    if ('${axis.content['optics']}' != '$optics') _set(axis, {'optics': optics});
  }

  /// Puts what [all] says on the page. One somebody has taken away stays away
  /// ([put]) until measuring is turned off and on.
  void _measure(Block axis, Map<String, Block> role, List<String> put,
      RayMeasures all, Offset Function(double along, double up) on) {
    Offset at(Offset p) => on(p.dx, p.dy);
    Block? one(String r, Block Function() made) {
      if (role[r] case final b?) return b;
      if (put.contains(r)) return null;
      final b = made();
      b
        ..z = axis.z
        ..content = {
          ...b.content,
          for (final k in const ['layout', 'diagram', 'whole'])
            if (axis.content[k] case final v?) k: v,
          'ray': r,
        };
      put.add(r);
      // Drawings go under everything, and words over it.
      final drawn = r == '${kMeasure}lines' || r == '${kMeasure}arcs';
      blocks.insert(drawn ? blocks.indexOf(axis) : blocks.length, b);
      return role[r] = b;
    }

    for (final m in all.marks) {
      final b = one(
          m.role,
          () => m.to == null
              ? (flowShapeBlock(FlowShape.words, const Rect.fromLTWH(0, 0, 64, 24))
                ..content = {
                  'shape': FlowShape.words.wire, 'text': '', 'said': '', //
                  'textColor': 'soft', 'fontSize': 12, 'pad': [0, 0],
                })
              : Block(type: BlockType.connector, x: 0, y: 0, content: {
                  'text': '', 'said': '', 'route': 'straight', 'lineWidth': 1, //
                  'tips': ['arrow', 'arrow'], 'tipSize': 6, 'heads': 'both', 'fontSize': 12,
                }));
      if (b == null) continue;
      // What somebody has written that is not a measure is theirs.
      if (b.id != editingBlockId &&
          b.content['text'] == b.content['said'] &&
          b.content['key'] != m.key) {
        _set(b, {'text': m.says, 'said': m.says, 'key': m.key});
      }
      if (m.to case final to?) {
        final ends = [at(m.at), at(to)]..sort((a, b) => a.dx.compareTo(b.dx));
        final from = FlowEnd(at: ends.first).toJson(), till = FlowEnd(at: ends.last).toJson();
        if ('${b.content['from']}${b.content['to']}' != '$from$till') {
          _set(b, {'from': from, 'to': till});
        }
      } else {
        // As large as its words.
        final said = '${b.content['text']}'.split('\n');
        final wide = said.map((s) => s.runes.fold(0.0, (w, c) => w + (c > 0x2e80 ? 13 : 7)));
        _box(b, Rect.fromCenter(
            center: at(m.at), width: wide.reduce(math.max) + 18, height: 16.0 * said.length));
      }
    }
    for (final (r, runs) in [('lines', all.lines), ('arcs', all.arcs)]) {
      if (runs.isEmpty) continue;
      final b = one(
          '$kMeasure$r',
          () => flowShapeBlock(FlowShape.step, Rect.zero)
            ..content = {
              'shape': FlowShape.step.wire, 'text': '', 'fill': 'none', 'lineWidth': 1, //
              if (r == 'lines') ...{'dash': true, 'dashes': [2, 3]},
            });
      if (b == null) continue;
      final placed = [for (final run in runs) [for (final p in run) at(p)]];
      final every = placed.expand((r) => r);
      final box = Rect.fromLTRB(
          every.map((p) => p.dx).reduce(math.min), every.map((p) => p.dy).reduce(math.min),
          every.map((p) => p.dx).reduce(math.max), every.map((p) => p.dy).reduce(math.max));
      final path = [
        for (final run in placed)
          [
            for (final p in run) ...[
              ((p.dx - box.left) / math.max(1, box.width) * 1e4).round() / 100,
              ((p.dy - box.top) / math.max(1, box.height) * 1e4).round() / 100,
            ]
          ]
      ];
      if ('${b.content['path']}' != '$path') _set(b, {'path': path});
      _box(b, box);
    }
  }

  /// Whether [b], an arrow in a ray diagram, hangs from its line.
  bool rayPointsDown(Block b) {
    final axis = rayAxisOf([b]);
    return axis != null && blockRect(b).center.dy > blockRect(axis).center.dy;
  }

  /// Make [b], an arrow in a ray diagram, [tall], from the line it stands on.
  /// Where distances are shown it goes in halves of a centimetre, unless [free].
  void setRayHeight(Block b, double tall, {bool free = false}) {
    final down = rayPointsDown(b), r = blockRect(b);
    const half = kRayCm / 2;
    if (!free && b.content['ray'] == 'object' && rayAxisOf([b])?.content['measure'] == true) {
      tall = math.max(1, (tall / half).round()) * half;
    }
    b.h = tall.clamp(8.0, 600.0);
    if (!down) b.y = r.bottom - b.h!;
    updateBlock(b);
  }

  /// The line of the ray diagram [chosen] is in. Null for anything else.
  Block? rayAxisOf(List<Block> chosen) {
    final whole = {for (final b in chosen) b.content['ray'] == null ? null : b.content['whole']};
    if (whole.length != 1 || whole.single == null) return null;
    return blocks
        .where((b) =>
            b.content['ray'] == 'axis' &&
            b.content['optics'] != null &&
            b.content['whole'] == whole.single)
        .firstOrNull;
  }

  /// Shows how far, how tall and how steep everything in a ray diagram is, or
  /// stops.
  void toggleMeasures(Block axis) {
    pushUndo();
    final on = axis.content['measure'] == true;
    _set(axis, {if (!on) 'measure': true}, {'measure'});
    updateBlock(axis);
  }
}
