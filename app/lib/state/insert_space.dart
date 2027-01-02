/// **Insert space**: drag a line across the page and everything past it moves
/// with the pointer, so there is room to write in the middle of a page. Dragged
/// back, it takes the room away again, but only as far as there is room.
///
/// OneNote's tool of the same name (#119). The text box has had its own version
/// for a while; this is the page itself.
///
/// What moves is **whatever begins past the line**: the top edge, for a drag
/// down or up, and the left edge, for a drag across. Anything the line cuts
/// through stays where it is, which is what keeps a wide box or a picture whole.
/// A locked block (an imported slide) is the page the rest is drawn on and never
/// moves.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../model/models.dart';
import 'app_state.dart';

/// One drag of the tool, from the press to the release.
class SpaceInsert {
  SpaceInsert(this.app, this.origin);

  final AppState app;

  /// Where the line was put down, in page units.
  final Offset origin;

  /// How far a drag has to go before it says which way it runs, in page units.
  static const double decide = 6;

  /// How close to a box that stays the removed space may bring one that moves.
  static const double keepApart = 4;

  /// Down or across, once the drag has gone far enough to tell.
  bool? _vertical;
  bool? get vertical => _vertical;

  List<Block> _moving = const [];

  /// How far past the line the drag has gone: the most space can be taken away
  /// (a negative number is a drag back) and the most it can be added.
  double _least = 0, _most = double.infinity;

  /// What has been done to the blocks so far, so a move is only ever the
  /// difference from it.
  double _applied = 0;
  bool _undoPushed = false;

  /// The space made so far, as the canvas draws it. Positive grows.
  double get amount => _applied;

  /// The page between the line and where it has been dragged to.
  Offset get edge => _vertical == true
      ? Offset(origin.dx, origin.dy + _applied)
      : Offset(origin.dx + _applied, origin.dy);

  /// Follow the pointer. Returns true when anything on the page moved.
  bool update(Offset at) {
    final d = at - origin;
    if (_vertical == null) {
      if (d.distance < decide) return false;
      _begin(d.dy.abs() >= d.dx.abs());
    }
    final want = (_vertical! ? d.dy : d.dx).clamp(_least, _most).toDouble();
    final step = want - _applied;
    if (step == 0 || _moving.isEmpty) {
      _applied = want;
      return false;
    }
    if (!_undoPushed) {
      app.pushUndo();
      _undoPushed = true;
    }
    for (final b in _moving) {
      if (_vertical!) {
        app.moveBy(b, 0, step);
      } else {
        app.moveBy(b, step, 0);
      }
    }
    _applied = want;
    app.markDirty();
    return true;
  }

  void _begin(bool vertical) {
    _vertical = vertical;
    final moving = <Block>[];
    final staying = <Rect>[];
    final all = <Block, Rect>{
      for (final b in app.blocks)
        if (!b.locked) b: app.blockRect(b),
    };
    all.forEach((b, r) {
      final past = vertical ? r.top >= origin.dy : r.left >= origin.dx;
      if (past) {
        moving.add(b);
      } else {
        staying.add(r);
      }
    });
    _moving = moving;
    _least = 0;
    _most = double.infinity;
    // Taking space away: each block that moves may go up until it meets a box
    // that stays, one it overlaps along the line's direction. The tightest one
    // sets how far the whole drag can go back.
    var room = double.infinity;
    for (final b in moving) {
      final r = all[b]!;
      var floor = vertical ? AppState.contentTop : 0.0;
      for (final s in staying) {
        if (vertical) {
          if (s.left < r.right && s.right > r.left) {
            floor = math.max(floor, s.bottom + keepApart);
          }
        } else {
          if (s.top < r.bottom && s.bottom > r.top) {
            floor = math.max(floor, s.right + keepApart);
          }
        }
      }
      final lead = vertical ? r.top : r.left;
      room = math.min(room, lead - floor);
    }
    _least = room.isFinite ? -math.max(0.0, room) : 0.0;
    // A sheet has a real right edge: nothing is pushed off it.
    if (!vertical && app.pageProps.isPaged) {
      final edge = app.pageProps.paper.width - AppState.sheetMargin;
      var spare = double.infinity;
      for (final b in moving) {
        spare = math.min(spare, edge - all[b]!.right);
      }
      _most = spare.isFinite ? math.max(0.0, spare) : double.infinity;
    }
  }
}
