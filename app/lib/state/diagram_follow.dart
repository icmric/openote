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
import '../model/ray_optics.dart';
import 'app_state.dart';
import 'flowchart_ops.dart';
import 'number_line_ops.dart';

/// The colour of the way that takes longest.
const kCriticalColour = 'coral';

extension DiagramFollow on AppState {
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

  static const _carriers = {'axis', 'number', 'value'};

  /// What goes with [ids] when they are moved: everything on a line the rest
  /// stands on, and with what joins two points, those.
  Set<String> alongWith(Set<String> ids) {
    final wholes = {
      for (final b in blocks)
        if (ids.contains(b.id) &&
            _carriers.contains(_roleOf(b)) &&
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
        mine.any((b) => _roleOf(b) == null || _carriers.contains(_roleOf(b)))) {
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
      if (!snapOverride && b.content['ray'] == 'object') _toFocus(b);
      if (!snapOverride && lineRole(b) == 'point') snapToNumber(b);
    }
    followDiagrams();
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
        ];
    final at = now(), before = had['at'];
    bool moved(int i) =>
        before is List && before.length == at.length && before[i] != at[i];
    if (before is List &&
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
    away = math.max(10, away);
    tall = tall.clamp(8.0, 600.0);
    final half = glass.height / 2;
    final seen = raysThrough(part, away: away, tall: tall, focus: f, half: half);

    // ── And everything put where that says ──
    final put = [for (final r in had['put'] is List ? had['put'] as List : role.keys) '$r'];
    final gone = <String>{};
    Offset on(double along, double up) => Offset(x + along * right, y - up);
    void box(Block b, Rect r) {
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

    box(optic, Rect.fromCenter(center: Offset(x, y), width: glass.width, height: glass.height));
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
    box(thing, Rect.fromLTWH(on(-away, 0).dx - wide / 2, y - tall, wide, tall));

    final there = seen.image;
    if (there == null) {
      none('image');
    } else if (one('image', thing) case final b?) {
      final down = there.tall < 0, h = math.max(2.0, there.tall.abs());
      box(b, Rect.fromLTWH(on(there.along, 0).dx - wide / 2, down ? y : y - h, wide, h));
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
              box(label, Rect.fromLTWH(on(d, 0).dx - size.width / 2,
                  r == 'near' ? y + 8 : y - 8 - size.height, size.width, size.height));
            }
            return on(d, 0).dx;
          }(),
    ];
    // The line is as long as it has to be.
    final reach = [
      line.left, line.right, on(-away, 0).dx - 60, x - f - 30, x + f + 30, //
      if (there != null) ...[on(there.along, 0).dx - 60, on(there.along, 0).dx + 60],
    ];
    final left = math.max(0.0, reach.reduce(math.min)), stop = reach.reduce(math.max);
    box(axis, Rect.fromLTRB(left, line.top, stop, line.bottom));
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
    for (var i = 0; i < 3; i++) {
      final ray = i < seen.rays.length ? seen.rays[i] : null;
      if (ray == null) {
        for (final r in ['in$i', 'out$i', 'back$i']) {
          none(r);
        }
        continue;
      }
      final hit = on(0, ray.meets);
      final onGlass = Offset(.5, (hit.dy - (y - half)) / glass.height);
      if (one('in$i', role['in0']) case final c?) {
        ends(c, end(thing, on(-away, tall), const Offset(.5, 0)),
            end(optic, hit, onGlass));
      }
      final tip = there == null || role['image'] == null
          ? null
          : (role['image']!, Offset(.5, there.tall < 0 ? 1 : 0));
      if (one('out$i', role['in0']) case final c?) {
        var to = on(ray.to.dx, ray.to.dy);
        // Not off the edge of the page.
        if (to.dx < 4 && to.dx < hit.dx) {
          to = Offset.lerp(hit, to, (hit.dx - 4) / (hit.dx - to.dx))!;
        }
        ends(
            c,
            end(optic, hit, onGlass),
            ray.back == null && tip != null
                ? end(tip.$1, to, tip.$2)
                : end(optic, to, null));
      }
      if (ray.back == null || tip == null) {
        none('back$i');
      } else if (one('back$i', role['in0']) case final c?) {
        if (c.content['dash'] != true) _set(c, {'dash': true, 'lineWidth': 1.2});
        ends(c, end(optic, hit, onGlass),
            end(tip.$1, on(ray.back!.dx, ray.back!.dy), tip.$2));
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
    _set(axis, {
      'optics': {
        'f': f,
        'with': part.name,
        'at': [
          for (final v in [
            for (final r in const ['optic', 'object', 'image', 'near', 'far'])
              role[r] == null ? null : mid(role[r]!) - base,
          ])
            v == null ? 0.0 : v.roundToDouble(),
          for (final r in const ['object', 'image'])
            role[r] == null ? 0.0 : blockRect(role[r]!).height.roundToDouble(),
        ],
        'put': put,
      },
    });
  }
}
