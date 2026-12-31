/// The page: an endless surface that boxes, ink and pictures sit on.
///
/// [PageCanvas] draws the page and turns pointers, wheels and keys into what the
/// person meant: writing with a pen, dragging and resizing boxes, selecting with
/// a lasso, panning and zooming. The maths of zoom and position is in
/// `canvas_controller.dart`, and what a gesture changes goes through `AppState`,
/// which owns the page and its undo steps.
library;

import 'dart:io';

import '../ink/ink_storage.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart' show ValueListenable, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../core/pen_buttons.dart';
import '../l10n/l10n.dart';
import '../model/flow_look.dart' show FlowLook, flowArrowsAt;
import '../model/flowchart.dart';
import '../model/models.dart';
import '../state/diagram_blocks.dart' show isFrame;
import '../state/app_state.dart';
import '../state/insert_space.dart';
import '../state/diagram_follow.dart';
import '../state/flowchart_ops.dart';
import '../ui/flow_choices.dart';
import '../ui/look_strips.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import '../ui/context_menus.dart';
import 'flow_handles.dart';
import 'gate_ends.dart';
import 'diagram_walk_view.dart';
import 'logic_play_view.dart';
import 'flow_view.dart';
import 'ink_handles.dart';
import 'ink_transform.dart' show OrientedFrame;
import 'scribble.dart';
import '../ui/protect_dialog.dart' show confirmWindowOnto;
import 'block_view.dart';
import 'align_guides.dart';
import 'canvas_controller.dart';
import 'ink_ops.dart';
import 'ink_shapes.dart';
import 'media_drop.dart';
import '../ink/sketch.dart';
import '../state/sketch_ops.dart';
import '../state/number_line_ops.dart';
import 'ink_painter.dart';
import 'page_scroll_bars.dart';
import 'page_title_view.dart';
import 'portal_view.dart';
import 'trackpad_pinch.dart';
import '../ui/toast.dart';
import '../ui/keyboard_map.dart' show keysIn;
import 'presence_layer.dart';

/// The page canvas (CANVAS-1 v0.3): an auto-growing page surface on a neutral
/// backdrop. Select-mode input model (style guide §8):
///   · click empty page (nothing selected)  → create text box, type (CANVAS-3)
///   · click empty page (something selected)→ deselect
///   · drag empty page                      → marquee multi-select (CANVAS-7)
///   · click ink                            → select ink block; drag moves it
///   · click a grouped block                → select the whole group; click
///                                            again to reach the member
///                                            (CANVAS-7, Data Model §3.2)
///   · middle-drag                          → pan · Ctrl+scroll → zoom
///   · trackpad pan/pinch                   → pan/zoom · two-finger touch → pinch
/// How long a pen must be held still on the page before it becomes the
/// eraser (issue #34; [AppState.holdToErase]).
const kHoldToEraseDelay = Duration(milliseconds: 800);

/// How far, in screen pixels, a held pen may drift and still count as still.
/// A hand resting a pen on glass wobbles by a pixel or two.
const kHoldToEraseSlop = 4.0;

/// How long the pen, mouse or finger rests at the end of a stroke before the
/// stroke becomes the neat shape it is nearest to ([AppState.holdForShape]).
/// Shorter than [kHoldToEraseDelay], and never in its way: that one is only
/// for a pen that has not moved.
const kHoldForShapeDelay = Duration(milliseconds: 500);

/// How far, in screen pixels, a neat shape's edge is pulled before it takes a
/// new size, so that a hand letting go does not change it.
const kShapePullSlop = 8.0;

class PageCanvas extends StatefulWidget {
  /// **How long after its last signal a pen still counts as in range.**
  ///
  /// A palm rests *while* writing, so the window only has to outlive the gap
  /// between strokes, not a pause for thought. It is also what stops the
  /// toolbar flickering as a hand moves between the pen and the mouse.
  ///
  /// Settable so a test can check what happens once a pen has gone without
  /// spending two real seconds waiting for it.
  static Duration stylusGrace = const Duration(seconds: 2);

  /// **Where "now" comes from, so a test can hold it still.**
  ///
  /// Whether a pen is in range is a question about elapsed wall-clock time,
  /// and a test that answers it by shrinking [stylusGrace] to a millisecond
  /// and then waiting is racing the machine it runs on: the pen is recorded
  /// and the grace is read a few lines apart, and a loaded runner can put
  /// more than a millisecond between any two lines. `tool_follows_device_test`
  /// did exactly that and failed about one run in three — under load, never
  /// alone, which is the worst shape a red build can have.
  ///
  /// Replacing the clock instead of shortening the fuse removes the race
  /// rather than making it less likely: time moves when the test says so, and
  /// the assertions are exact.
  static DateTime Function() clock = DateTime.now;

  const PageCanvas({super.key, required this.state});
  final AppState state;

  @override
  State<PageCanvas> createState() => _PageCanvasState();
}

enum _DragMode { none, pending, marquee, moveSelection, pan }

/// Does a marquee of [marquee] take in the block at [block]?
///
/// Reported in issue #20: *"Box selection selects entire objects even with
/// very little overlap."* It did — any intersection at all counted, so
/// brushing the corner of a picture on the way past took the whole picture
/// with you, and over an imported slide every marquee caught the slide.
///
/// Half of the block, rather than all of it. Requiring the whole thing is
/// PowerPoint's rule and it means a box poking a few pixels out of the
/// marquee is left behind with no way to tell why; requiring a touch is what
/// was there. Half is the reading of "drag a box around the things you want"
/// that does not ask anybody to be precise.
///
/// A block with no area — a zero-width ink block, a picture that has not
/// loaded — falls back to a touch, because there is no proportion to take.
/// **How far the eraser reaches**, in screen pixels at any zoom.
///
/// One constant rather than a literal in `_eraseAt`, because the ring drawn
/// under the pointer has to be the same size as the thing it is advertising:
/// *"id like to have a faint outline of the eraser when its being used so
/// that people can see the AoE"*. A ring that lied would be worse than none.
const double kEraserRadius = 12.0;

bool marqueeCatches(Rect marquee, Rect block) {
  final area = block.width * block.height;
  if (area <= 0) return marquee.overlaps(block);
  final hit = marquee.intersect(block);
  if (hit.isEmpty) return false;
  return hit.width * hit.height >= area / 2;
}

/// **One dashed box around a selection of handwriting**, or none.
///
/// A stroke is its own block, so a written word is several of them, and a
/// dashed box per stroke is a box per letter drawn over somebody's own
/// handwriting. The selection is one thing about to be moved, which is what
/// this drew before a word stopped being one block, and what OneNote draws
/// too.
///
/// Top-level and pure so the rule can be tested without a canvas.
List<Rect> inkSelectionBox(List<Rect> selected) => selected.isEmpty
    ? const []
    : [selected.reduce((a, b) => a.expandToInclude(b))];

/// Ray-casting point-in-polygon test, in whatever space both are in.
bool pointInPolygon(Offset pt, List<Offset> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i], b = poly[j];
    if (((a.dy > pt.dy) != (b.dy > pt.dy)) &&
        (pt.dx < (b.dx - a.dx) * (pt.dy - a.dy) / (b.dy - a.dy) + a.dx)) {
      inside = !inside;
    }
  }
  return inside;
}

/// **Whether a lasso loop catches a block that is not handwriting.**
///
/// Reported: *"The select lasso works great on ink however it doesnt seem to
/// select other boxes, please investigate this as id really like that to
/// work."* It did not look at them at all — the loop only ever asked ink.
///
/// The same question [marqueeCatches] answers for a rectangle, and
/// deliberately the same answer: **half the block's area, or it is not
/// caught.** A freeform loop has no closed form for that overlap, so it is
/// sampled on a grid — [_kLassoGrid] squared points over the block, counted
/// for how many fall inside the loop. Which is an approximation of an area,
/// and an area is the rule that matters: a loop drawn INSIDE a big picture
/// must not pick the picture up, which is what "the centre is inside it" or
/// "a corner is inside it" would both do, and which is the whole of the
/// *"almost impossible to select handwritten notes on top of a PDF without
/// selecting the PDF itself"* report.
///
/// Top-level and pure so the rule can be tested without a canvas.
bool lassoCatches(List<Offset> poly, Rect block) {
  if (poly.length < 3) return false;
  if (block.width <= 0 || block.height <= 0) {
    return pointInPolygon(block.topLeft, poly);
  }
  var inside = 0;
  for (var iy = 0; iy < _kLassoGrid; iy++) {
    for (var ix = 0; ix < _kLassoGrid; ix++) {
      // Cell centres, so neither edge of the block is counted twice and a
      // loop drawn exactly along one does not decide it on rounding.
      final pt = Offset(
        block.left + block.width * (ix + 0.5) / _kLassoGrid,
        block.top + block.height * (iy + 0.5) / _kLassoGrid,
      );
      if (pointInPolygon(pt, poly)) inside++;
    }
  }
  return inside * 2 >= _kLassoGrid * _kLassoGrid;
}

/// Samples per side of the block when approximating the overlap. Seven is 49
/// tests per block, which at loop-release time for a page of blocks is
/// nothing, and resolves half an area to about 2%.
const int _kLassoGrid = 7;

/// How far outside the selection its dashed box is drawn, in SCREEN pixels —
/// and therefore how far outside it a press still counts as landing on it.
/// Shared so that what grabs is exactly what is drawn; a grab region that
/// disagreed with its own outline by a few pixels would be a thing nobody
/// could learn. See `_PageCanvasState._selectionTakes`.
const double kSelectionOutline = kInkFrameOutline;

class _PageCanvasState extends State<PageCanvas> {
  Stroke? _wet;

  /// Bumped per wet-ink point so ONLY the ink layer repaints (the painter
  /// listens via `repaint:`). A setState per pointer move rebuilt every
  /// visible block at stylus rate — the "inking feels sluggish" report.
  final ValueNotifier<int> _wetTick = ValueNotifier(0);
  bool _eraseUndoPushed = false;
  bool _moveUndoPushed = false;

  _DragMode _mode = _DragMode.none;
  Offset _downScreen = Offset.zero;
  Offset _marqueeStartPage = Offset.zero;
  Offset _marqueeEndPage = Offset.zero;
  Offset _lastScreen = Offset.zero;

  /// What kind of pointer went down, decided when a pending drag commits:
  /// a mouse or pen drag on empty page is a marquee, a FINGER drag is a pan.
  /// "On touch screens, by default dragging with a finger should pan around
  /// the page, it shouldn't be the selector tool" — the platform convention
  /// everywhere touch exists, and marquee stays reachable with a pen or a
  /// mouse. A finger TAP still does everything a click does.
  PointerDeviceKind _downKind = PointerDeviceKind.mouse;

  /// **Where to draw the eraser's ring**, or null when there is nothing to
  /// rub out with. Fed from every pointer the ink layer sees; read by
  /// [OverlayPainter], which repaints on it without rebuilding the canvas.
  final ValueNotifier<Offset?> _eraserAt = ValueNotifier(null);

  /// True when a press right now would rub something out: the eraser tool, or
  /// a pen signal saying so.
  /// `app.penErasing` rather than the private flag beside it: that is the one
  /// the toolbar and the cursor already read, it is set from both routes into
  /// a pen button, and one source of truth about "the button means erase" is
  /// enough.
  bool get _erasingNow =>
      app.tool == Tool.eraser || app.penErasing || _gestureErase;

  /// Remember where the eraser is, for the ring. Null hides it.
  void _noteEraser(Offset? atLocal) {
    final next = _erasingNow ? atLocal : null;
    if (_eraserAt.value != next) _eraserAt.value = next;
  }

  /// Whether this gesture began over a background layer the canvas took the
  /// drag back from. See [_selectDown].
  bool _downOnLocked = false;

  // Two-finger touch pinch tracking.
  final Map<int, Offset> _touches = {};
  /// How far apart the fingers were, and what the zoom was, when the pinch
  /// STARTED — not last sample. See [CanvasController.zoomTo].
  double? _pinchBaseDist;
  double _pinchBaseScale = 1;

  /// The page point the pinch holds still — decided when the second finger
  /// landed. See [CanvasController.zoomAnchored].
  Offset _pinchAnchorPage = Offset.zero;

  /// The zoom a trackpad pan/pinch STARTED at.
  ///
  /// `PointerPanZoomUpdateEvent.scale` is cumulative from the gesture's own
  /// start, so the absolute target is this times that — the same reasoning
  /// `CanvasController.zoomTo` was written for. This path used to multiply
  /// `e.scale / _pzLastScale` into the scale and re-base `_pzLastScale` every
  /// sample, which is exactly the compounding that was taken out of the touch
  /// pinch: rounding carried forward, and because the scale is CLAMPED, ratio
  /// spent past a limit was consumed and never returned. Measured: a pinch
  /// out past the maximum and back to where it began left the page at 0.15 —
  /// minimum zoom — instead of 1.0.
  double _pzBaseScale = 1.0;
  final _pinch = TrackpadPinch();

  /// The pointer of a trackpad pan/pinch a block has claimed for itself
  /// (a graph, panning its own window) — null once nothing has. Latched
  /// for the gesture's whole lifetime; see the comment on
  /// `onPointerPanZoomStart` for why this is not re-checked per update.
  int? _panZoomClaimedBy;

  // Lasso-select (INK-7): the freeform loop being drawn, in page space.
  List<Offset>? _lasso;

  /// The drag of the Space tool in progress (#119), or null.
  SpaceInsert? _space;

  AppState get app => widget.state;
  CanvasController get controller => app.canvas;

  bool get _inkTool => app.inkToolInHand;

  /// When a stylus was last seen, so palm rejection can be *conditional*
  /// (INK-4) instead of absolute.
  ///
  /// The previous rule sent every touch to pan unconditionally, which does
  /// implement palm rejection — and also means **a finger can never draw**, so
  /// on a touch-only tablet ink was simply unreachable, contradicting INK-1.
  /// The distinction the old rule missed is that a resting palm is only a
  /// hazard when a pen is in use; with no pen present, a finger is the only
  /// input the user has.
  DateTime? _lastStylus;

  /// True while a file drag hovers the page, for the drop affordance.
  bool _dragOver = false;

  bool get _stylusActive {
    final t = _lastStylus;
    return t != null &&
        PageCanvas.clock().difference(t) < PageCanvas.stylusGrace;
  }

  /// The button is only believed while the pen is in range. Out of range there
  /// are no events to tell us it was let go.
  bool get _penErasing => _penButtonHeld && _stylusActive;

  /// Whether this touch should draw rather than pan.
  ///
  /// Single finger only: a second finger always means pan/zoom, which is what
  /// every drawing app does and what makes the canvas navigable while a drawing
  /// tool is selected.
  bool _touchDraws() => touchShouldDraw(
        mode: app.touchDrawing,
        activeTouches: _touches.length,
        stylusActive: _stylusActive,
        penEverSeen: app.penSeenHere,
      );

  void _noteStylus(PointerEvent e) {
    if (e.kind == PointerDeviceKind.stylus ||
        e.kind == PointerDeviceKind.invertedStylus) {
      _lastStylus = PageCanvas.clock();
      // Remembered for good, not for two seconds. See [AppState.penSeenHere].
      app.notePenSeen();
    }
  }

  /// **The pen picks the tool up; the mouse puts it back down.**
  ///
  /// Hover events are how a pen announces itself before it touches — Windows
  /// Ink and most drivers report the pen floating over the digitiser — and
  /// OneNote's behaviour on that signal is the one people's hands already
  /// know: the pen means ink, immediately, no toolbar trip.
  ///
  /// The owner, on the Done button that used to be the only way back:
  /// *"this makes no sense to me, we shouldnt have defined drawing and other
  /// modes that the user has to manually switch between … automatically
  /// switch to inking when a pen comes close to the screen, but then switch
  /// back for other inputs and whatnot."* Quite so — a mode you have to leave
  /// by hand is a mode, and the pen was only ever half of a switch.
  ///
  /// Both directions are guarded by [AppState.toolWasAutomatic], so a tool
  /// somebody CHOSE is never taken off them: picking Select — or the pen, or
  /// the highlighter — sticks through a pen coming and going, and drawing
  /// with a mouse stays possible for anybody without one.
  void _stylusProximity(PointerHoverEvent e) {
    final isPen = e.kind == PointerDeviceKind.stylus ||
        e.kind == PointerDeviceKind.invertedStylus;
    // **A pen carried off with its button still down.**
    //
    // The button is only ever reported while the pen is in range, so once the
    // pen has been put down there is no event left to say it was let go — and
    // the toolbar went on showing an eraser nobody was holding, for ever. The
    // cursor recovered on its own because it asks whether a pen is in range
    // every time it is read; the toolbar is TOLD, once, when the answer
    // changes, so it needed telling. Cleared by the first pointer movement of
    // any kind after the pen has gone.
    if (_penButtonHeld && !isPen && !_stylusActive) {
      setState(() => _penButtonHeld = false);
      app.setPenErasing(false);
    }
    // **And the same for a tool it had borrowed.** The erase case above was
    // found by review; this one was found by that review's own test going red
    // when the barrel's default became the lasso. Same shape, same cause —
    // there is no event left to say the button was let go — and without it a
    // pen carried off mid-press leaves the canvas lassoing for ever.
    if (_toolBeforePenSelect != null && !isPen && !_stylusActive) {
      _applyPenTool(null);
    }
    // A hover from anything else matters for two reasons: Windows promotes a
    // barrel press to a mouse right-button, so the button can arrive as a
    // `mouse` event at the pen's own position (see [penGestureErases]); and a
    // mouse arriving with the pen gone is the signal to put the pen down.
    if (!isPen && !_stylusActive && !app.toolWasAutomatic) return;
    final approaching = !_stylusActive;
    if (isPen) _lastStylus = PageCanvas.clock();
    // **Watched while the pen hovers, not only when it lands.**
    //
    // Reported by an S Pen user: *"Holding the side button should temporarily
    // activate the eraser, then return to writing when released. This doesn't
    // work for me."* The button was read once, at the instant of contact, and
    // never again — so pressing it while the pen floated over the page did
    // nothing at all, and there was no way to tell whether the pen was about
    // to write or to erase until it had already done one of them.
    // A pen event is authoritative both ways; anything else may only ADD the
    // signal. Otherwise a promoted mouse move carrying no buttons would
    // cancel the button the pen itself had just reported.
    // **Where the runner is reporting, it is the only authority.**
    //
    // This used to read the button state off the event and let a pen event
    // clear it as well as set it, which was right when the bits came from the
    // event. On Windows they never do: the engine reports every pen event with
    // no buttons at all, and those arrive at stylus rate — so a hover a
    // millisecond after the channel said "barrel down" said "nothing is held"
    // and took it straight back.
    //
    // Which is both reports. *"The lasso doesnt seem to work, when set it just
    // draws every time"* — the tool was borrowed and returned before the pen
    // could land. *"When set to the eraser it rubs it out most times but not
    // every time"* — the same race, won by whichever arrived last.
    //
    // An event-derived "nothing is held" is not evidence of anything on a
    // platform that cannot report a pen button, so it is not allowed to be.
    if (!PenButtons.heard) {
      final held = _erasingButtons(e);
      if (held ? !_penButtonHeld : (isPen && _penButtonHeld)) {
        setState(() => _penButtonHeld = held);
        app.setPenErasing(_penErasing);
      }
      // The same signal where the button borrows a tool instead. A pen event
      // is authoritative both ways here; anything else may only ADD the
      // signal, for the same reason the erase half does.
      final borrowed = _borrowedTool(e);
      if (borrowed != null || isPen) _applyPenTool(borrowed);
    }
    if (isPen) {
      if (approaching && app.tool == Tool.select) {
        app.setTool(Tool.pen, automatic: true);
      }
    } else if (app.toolWasAutomatic &&
        !_stylusActive &&
        !app.pickingInkColor) {
      // A mouse, with the pen out of range: put back what the pen picked up.
      // Not while the eyedropper is armed: reaching for the mouse is how it
      // is aimed, and the pen is coming straight back after.
      // On HOVER rather than on the click, so the click itself already lands
      // in the tool it is going to be handled in — a revert on the down event
      // would be one gesture late, every time.
      app.setTool(Tool.select);
    }
  }

  /// Whether this event carries a pen button that means "erase".
  ///
  /// The bit arithmetic lives in `ink_ops.dart` where it can be tested without
  /// a digitiser — which matters here more than usual, since the report came
  /// from hardware nobody working on this owns.
  bool _erasingButtons(PointerEvent e) => penGestureErases(
      kind: e.kind,
      buttons: e.buttons,
      penInRange: _stylusActive,
      side: app.penButton);

  /// And the tool it borrows, if any — the same signal with the setting on
  /// something other than the eraser. On Linux this is the only route it has:
  /// GTK reports the pen and the real button number, so the barrel arrives
  /// here rather than through the runner's channel.
  Tool? _borrowedTool(PointerEvent e) => penGestureHoldsButton(
            kind: e.kind,
            buttons: e.buttons,
            penInRange: _stylusActive,
          ) &&
          e.kind != PointerDeviceKind.invertedStylus
      ? PenButtons.toolFor(PenButton.barrel, app.penButton)
      : null;

  /// True while the pen's button is down, whether or not it is touching.
  ///
  /// Drives the cursor and the tool indicator, so holding the button LOOKS
  /// like an eraser before it acts like one — which is the difference between
  /// a feature and a surprise.
  bool _penButtonHeld = false;

  /// True while the CURRENT ink gesture erases regardless of the selected
  /// tool: the pen's tail (invertedStylus — that end IS an eraser), or its
  /// barrel button held while drawing, which is the one signal a pen button
  /// reliably reaches an application as. The OS maps whatever physical
  /// button the pen has onto it; arbitrary per-button OS actions never reach
  /// us, so this is the half of the pen-buttons ask a cross-platform app can
  /// honour.
  bool _gestureErase = false;

  /// The pointer whose stroke (or erase) is under way, and where it last was
  /// (#74). A finger that draws never enters [_touches], so without this the
  /// canvas could not tell that a second finger was a SECOND finger: it saw no
  /// touches down, let it draw too, and the pinch never started. Also what lets
  /// the move and up handlers ignore every pointer but the one that owns the
  /// stroke.
  int? _inkPointer;
  Offset _inkPointerAt = Offset.zero;

  /// A second finger has landed while one is drawing: the drawing finger is
  /// handed over to the pinch. Its stroke is dropped (nothing is written until
  /// the lift), and it joins [_touches] at its last position, so the pinch
  /// measures both fingers from here.
  void _drawingFingerBecomesPinch() {
    final id = _inkPointer;
    if (id == null) return;
    _inkPointer = null;
    _endHoldToErase();
    _eraseUndoPushed = false;
    _gestureErase = false;
    _shape = null;
    _cancelWetStroke();
    _touches[id] = _inkPointerAt;
    _lastScreen = _inkPointerAt;
  }

  /// Abandon the stroke in progress without committing it — used when a second
  /// finger lands, turning what looked like a draw into a pinch. Without this
  /// the first finger of every two-finger gesture would leave a stray mark.
  void _cancelWetStroke() {
    _forgetNeat();
    if (_wet != null) setState(() => _wet = null);
  }

  bool get _lassoTool => app.tool == Tool.lasso;
  bool get _spaceTool => app.tool == Tool.space;

  /// Decoded strokes per ink block, tagged with the `updatedAt` they were
  /// decoded at: strokes are decoded once per edit, not on every frame
  /// (§7a.6 — no hot-path JSON decoding).
  ///
  /// Keyed by **block id alone**, with the revision stored alongside, so a block
  /// that changes replaces its own entry. The previous key was
  /// `'$id#$updatedAt'` with a `length > 128 → clear()` guard, which meant a
  /// continuous erase gesture (every pointer sample bumps `updatedAt`) piled up
  /// 128 dead entries and then wiped the cache for *every* block on the page,
  /// forcing a full re-decode mid-gesture.
  ///
  /// The tag also carries how many times another device's change was taken
  /// into the block in place (`remoteRevisionOf`): that change need not move
  /// `updatedAt` here (sync-core-rework.md D5).
  final Map<String, ({int rev, int remote, List<Stroke> strokes})>
      _strokeCache = {};

  List<Stroke> _strokesOf(Block b) {
    final hit = _strokeCache[b.id];
    final remote = app.remoteRevisionOf(b.id);
    if (hit != null && hit.rev == b.updatedAt && hit.remote == remote) {
      return hit.strokes;
    }
    final decoded = [
      for (final sj in InkStorage.strokesOf(b.content))
        Stroke.fromJson((sj as Map).cast<String, dynamic>()),
    ];
    _strokeCache[b.id] = (rev: b.updatedAt, remote: remote, strokes: decoded);
    return decoded;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_noteSpace);
    _shapeTimer?.cancel();
    PenButtons.bits.removeListener(_penBitsChanged);
    _eraserAt.dispose();
    _wetTick.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    PenButtons.bits.addListener(_penBitsChanged);
    HardwareKeyboard.instance.addHandler(_noteSpace);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.pageSize = app.pageSize();
      // Restore this page's remembered view if the user actually adjusted it
      // (§7a.5); otherwise fit the page width so content placed off to the
      // right — e.g. imported images at their OneNote offsets — is visible on
      // open instead of sitting off-screen. A stored default view (100%,
      // top-left) counts as "unadjusted" and gets the fit.
      final mem = app.pageId == null ? null : app.viewFor(app.pageId!);
      if (mem != null && !(mem[0] == 1.0 && mem[1] == 0.0 && mem[2] == 0.0)) {
        controller.jumpTo(mem[0], Offset(mem[1], mem[2]));
        controller.clampToPage();
      } else {
        controller.fitWidth(app.contentExtent().right);
      }
    });
  }

  // ── Space-drag pans (§1.15) ─────────────────────────────────────────────
  //
  // Middle-drag pans, two fingers pan, the wheel scrolls — and a graphics
  // tablet has none of those, so somebody working with a pen could only move
  // round the page by the scroll bar (#20). Holding Space turns any drag into
  // a pan, as it does in most drawing programs: pen, mouse or finger, over
  // empty page or over a box, whatever tool is in hand.
  //
  // **Space, not Alt.** Alt-drag already means "move this box rather than
  // select its text" (`BlockView`), the escape hatch a text box needs.
  //
  // **Not while typing.** A Space typed into a box or a field is a space;
  // that includes the one that starts typing into a selected box
  // (type-through), which opens its editor before any drag could begin.

  /// Whether Space is down, as the keyboard last said.
  bool _spaceDown = false;

  /// The pointer a Space-pan is following, until it lifts — so letting go of
  /// Space part way through finishes the pan rather than dropping the page
  /// into whatever tool is underneath.
  int? _spacePanPointer;

  bool _noteSpace(KeyEvent e) {
    if (e.logicalKey != LogicalKeyboardKey.space) return false;
    final down = e is! KeyUpEvent;
    if (down != _spaceDown && mounted) setState(() => _spaceDown = down);
    return false; // a Space is still a Space to whoever else wants it
  }

  /// True while a text field, or a box's editor, has the keyboard.
  bool get _typing {
    if (app.editingBlockId != null) return true;
    final ctx = FocusManager.instance.primaryFocus?.context;
    return ctx != null &&
        (ctx.widget is EditableText ||
            ctx.findAncestorWidgetOfExactType<EditableText>() != null);
  }

  /// Whether the pan layer is over the page: Space is held and nothing is
  /// being typed, or a Space-pan is still under way.
  bool get _spacePanArmed =>
      _spacePanPointer != null || (_spaceDown && !_typing);

  /// Laid over the whole page while [_spacePanArmed]. Opaque, so a box, the
  /// pen and the marquee underneath never see the press.
  Widget _spacePanLayer() => MouseRegion(
        cursor: _spacePanPointer != null
            ? SystemMouseCursors.grabbing
            : SystemMouseCursors.grab,
        child: Listener(
          key: const ValueKey('space-pan'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            if (_spacePanPointer != null) return;
            app.claimedPointers.remove(e.pointer);
            setState(() => _spacePanPointer = e.pointer);
          },
          onPointerMove: (e) {
            if (e.pointer != _spacePanPointer) return;
            controller.panBy(e.delta);
          },
          onPointerUp: (e) => _endSpacePan(e.pointer),
          onPointerCancel: (e) => _endSpacePan(e.pointer),
        ),
      );

  void _endSpacePan(int pointer) {
    if (pointer != _spacePanPointer) return;
    setState(() => _spacePanPointer = null);
  }

  // ── Ink capture (page-space, Ink Data Spec §1) ──────────────────────────

  /// **The pen's buttons, as the runner read them off the window messages.**
  ///
  /// Flutter's Windows embedder never looks at a pen's flags, so this is the
  /// only route a barrel press has into the app — see `core/pen_buttons.dart`
  /// for the whole of why. It feeds exactly the state the hover path already
  /// maintained from the button BITS, so everything downstream (the cursor,
  /// the tool indicator, erase-while-held) keeps working as written.
  void _penBitsChanged() {
    final bits = PenButtons.bits.value;
    // A pen flag can only have come from a pen, in range: better evidence
    // than the grace window, and it is what [AppState.penSeenHere] wants.
    if (bits != 0) {
      _lastStylus = PageCanvas.clock();
      app.notePenSeen();
    }
    final erase = PenButtons.erases(bits, app.penButton);
    if (erase != _penButtonHeld) {
      setState(() => _penButtonHeld = erase);
      app.setPenErasing(erase);
    }
    _applyPenTool(PenButtons.toolFor(bits, app.penButton));
  }

  /// Hold the side button and [borrow] is borrowed; let go and the tool that
  /// was in hand comes back. Both routes into this — the runner's channel on
  /// Windows, the ordinary button bits on Linux — come through here, so the
  /// behaviour cannot differ between them.
  void _applyPenTool(Tool? borrow) {
    if (borrow != null && _toolBeforePenSelect == null) {
      _toolBeforePenSelect = app.tool;
      app.setTool(borrow, automatic: true);
    } else if (borrow == null && _toolBeforePenSelect != null) {
      final back = _toolBeforePenSelect!;
      _toolBeforePenSelect = null;
      app.setTool(back, automatic: true);
    }
  }

  /// The tool to go back to when the pen's side button is let go, where it is
  /// set to Select. Null when it is not being held.
  Tool? _toolBeforePenSelect;

  /// **Hold the pen still to erase** (issue #34, [AppState.holdToErase]).
  ///
  /// The request, from someone who used it on OneNote for Android: *"You
  /// simply hold your stylus in place for a few seconds, and it switches to
  /// the eraser. When you lift the stylus, it automatically reverts to the
  /// pen you were using."* A pen only, never a mouse or a finger; and only
  /// before the pen has moved more than [kHoldToEraseSlop], so a pause in the
  /// middle of a word can never turn writing into rubbing out.
  Timer? _holdTimer;
  Offset? _holdFrom;

  /// True while this contact became the eraser by being held still, so the
  /// toolbar's eraser can light and be put out again on the lift.
  bool _heldToErase = false;

  void _stopHoldTimer() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _holdFrom = null;
  }

  void _endHoldToErase() {
    _stopHoldTimer();
    if (_heldToErase) {
      _heldToErase = false;
      app.setPenErasing(false);
    }
  }

  void _holdBecameErase(Offset localPos) {
    _holdTimer = null;
    if (!mounted || _wet == null) return;
    // The dot written so far is dropped, not kept: nothing has been committed
    // yet (a stroke is only written on the lift), so this loses nothing.
    _forgetNeat();
    setState(() {
      _wet = null;
      _shape = null;
      _gestureErase = true;
      _heldToErase = true;
    });
    app.setPenErasing(true);
    _eraseAt(controller.screenToPage(localPos));
  }

  // ── Hold still at the end of a stroke for a neat shape ──────────────────

  Timer? _shapeTimer;

  /// Where the pen was when the wait last began again.
  Offset? _shapeRest;

  /// The stroke as it was drawn, the shape it became while still held, and
  /// where on the page the pen was. [pulled] once it is being given a size.
  ({Stroke drawn, SketchShape shape, Offset at, bool pulled})? _neat;

  void _forgetNeat() {
    _shapeTimer?.cancel();
    _shapeTimer = null;
    _shapeRest = null;
    _neat = null;
    _pulled = null;
  }

  /// The pen is at [screen]. The wait starts again whenever it has moved.
  void _waitForShape(Offset screen) {
    final rest = _shapeRest;
    if (rest != null && (screen - rest).distance <= kHoldToEraseSlop) return;
    _shapeRest = screen;
    _shapeTimer?.cancel();
    // A press that has gone nowhere is the start of a stroke, not the end.
    _shapeTimer = !app.holdForShape || rest == null
        ? null
        : Timer(kHoldForShapeDelay, () {
            final w = _wet;
            if (!mounted || w == null || _shape != null) return;
            final shape = _readWet(w);
            if (shape == null) return;
            _neat = (
              drawn: w,
              shape: shape,
              at: controller.screenToPage(screen),
              pulled: false
            );
            setState(() => _wet = strokeInShape(w, shape));
            _wetTick.value++;
          });
  }

  /// What [w] is, read at the size it is on the screen.
  SketchShape? _readWet(Stroke w) {
    final by = controller.scale;
    return readStroke([
      for (var i = 0; i < w.x.length; i++) Offset(w.x[i], w.y[i]) * by
    ])?.scaled(1 / by);
  }

  /// A neat shape still held is pulled to size: a line by its end, anything
  /// else about its middle.
  void _pullNeat(Offset pt) {
    final n = _neat!;
    if (!n.pulled &&
        (pt - n.at).distance * controller.scale < kShapePullSlop) {
      return;
    }
    final SketchShape shape;
    if (n.shape.isLine) {
      shape = n.shape.endingAt(straightened(n.shape.corners.first, pt));
    } else {
      final c = n.shape.bounds.center;
      final was = (n.at - c).distance;
      if (was == 0) return;
      final least = 12 / controller.scale / n.shape.bounds.longestSide;
      shape = n.shape.scaled(math.max(least, (pt - c).distance / was), c);
    }
    if (!n.pulled) {
      _neat = (drawn: n.drawn, shape: n.shape, at: n.at, pulled: true);
    }
    _pulled = shape;
    _wet = strokeInShape(n.drawn, shape);
  }

  /// The size [_neat] has been pulled to.
  SketchShape? _pulled;

  void _inkDown(PointerDownEvent e) {
    _forgetNeat();
    app.claimedPointers.remove(e.pointer); // keep the claim set tidy
    _inkPointer = e.pointer;
    _inkPointerAt = e.localPosition;
    _endHoldToErase();
    // The pen's own erase signals, per gesture: the tail end, or the barrel
    // button held at contact. (kPrimaryStylusButton shares its bit with
    // kSecondaryButton, which is exactly how Windows reports a barrel press —
    // the kind guard is what keeps a right-click mouse drag from erasing.)
    // The tail end IS an eraser; so is the barrel button, whether it was
    // pressed before the pen landed or as it landed. `_penButtonHeld` carries
    // the former, which is how somebody actually uses it: press, then touch.
    _gestureErase = penGestureErases(
            kind: e.kind,
            buttons: e.buttons,
            heldWhileHovering: _penErasing,
            penInRange: _stylusActive,
            side: app.penButton) ||
        // ...or the runner read the flag off the message, which on Windows is
        // the only place it exists. See [_penBitsChanged].
        PenButtons.erases(PenButtons.bits.value, app.penButton);
    final pt = _clampToPagePoint(controller.screenToPage(e.localPosition));
    if (app.tool == Tool.eraser || _gestureErase) {
      _eraseAt(pt);
      return;
    }
    // **The colour is whatever the toolbar says, including `auto`.**
    //
    // Reported: *"Existing default black/white handwriting should adapt when
    // switching themes so it stays readable. Other colors should remain
    // unchanged."* It could not, because the theme was resolved HERE, once,
    // and a hex was written into the stroke — so a note written on a light
    // page stayed black and vanished the moment the page went dark. (The
    // painter has understood `auto` all along; nothing ever wrote it.)
    //
    // `auto` now travels the whole way from the swatch as itself, rather than
    // being re-derived here from "is this colour the same object as the
    // default one" — which is also what made a custom colour impossible.
    setState(() {
      _wet = Stroke(
        tool: app.tool == Tool.highlighter ? 'highlighter' : 'pen',
        colorHex: app.inkColor,
        size: app.penSize,
        opacity: app.tool == Tool.highlighter ? 0.4 : 1.0,
      );
      _addPoint(e, pt);
      // A shape is rubber-banded from here rather than followed from here.
      // **The shape is captured with the anchor**, not read again per move:
      // reading `app.inkShape!` mid-drag asserts on a state that a rebuild,
      // a hot reload or any future keyboard shortcut could produce, and the
      // shape you started drawing is the one you should finish drawing.
      final s = app.inkShape;
      _shape = s == null ? null : (from: pt, kind: s);
    });
    if (app.inkShape == null) _waitForShape(e.localPosition);
    // A pen, writing freehand: held still, it becomes the eraser.
    if (app.holdToErase &&
        e.kind == PointerDeviceKind.stylus &&
        app.inkShape == null) {
      final at = e.localPosition;
      _holdFrom = at;
      _holdTimer = Timer(kHoldToEraseDelay, () => _holdBecameErase(at));
    }
  }

  /// The shape being dragged and where it began, or null when the pen is
  /// following the hand.
  ///
  /// See [AppState.inkShape]: a shape is an ordinary [Stroke] whose points are
  /// worked out instead of sampled, so all of this reuses the wet-stroke
  /// machinery and changes only where the points come from.
  ({Offset from, InkShape kind})? _shape;

  /// Redraw the wet stroke as [app.inkShape] dragged from [_shapeFrom] to
  /// [to], replacing its points rather than adding to them.
  ///
  /// **Pressure is flat.** A shape is a drawn object, not a gesture, and
  /// carrying the pen's real pressure into it gives a rectangle sides of four
  /// different weights — which reads as a wobbly hand rather than as a
  /// rectangle. The freehand pen keeps every bit of its pressure; this is the
  /// one place it is deliberately thrown away.
  void _reshapeWet(Offset to) {
    final w = _wet, s = _shape;
    if (w == null || s == null) return;
    // Densified, because the eraser and the lasso both work on POINTS and
    // neither looks at the line between two of them — see [kShapeMaxGap]. Raw,
    // a line is two points and the middle of it cannot be rubbed out.
    final pts = densify(shapePoints(s.kind, s.from, to,
        constrain: HardwareKeyboard.instance.isShiftPressed));
    w.x
      ..clear()
      ..addAll(pts.map((p) => p.dx));
    w.y
      ..clear()
      ..addAll(pts.map((p) => p.dy));
    w.p
      ..clear()
      ..addAll(List<double>.filled(pts.length, 0.5));
    w.t
      ..clear()
      ..addAll(List<int>.filled(pts.length, nowMs() - w.strokeStart));
  }

  void _inkMove(PointerMoveEvent e) {
    if (_inkPointer != null && e.pointer != _inkPointer) return;
    _inkPointerAt = e.localPosition;
    final from = _holdFrom;
    if (from != null && (e.localPosition - from).distance > kHoldToEraseSlop) {
      _stopHoldTimer(); // it moved: this is writing, not a held pen
    }
    if (app.tool == Tool.eraser || _gestureErase) {
      _eraseAt(controller.screenToPage(e.localPosition));
      return;
    }
    if (_wet == null) return;
    // Repaint-only: grow the stroke and nudge the ink painter. No setState —
    // rebuilding every visible block per point made inking sluggish.
    final pt = _clampToPagePoint(controller.screenToPage(e.localPosition));
    if (_neat != null) {
      // The painter holds the stroke it was built with, so a new one is a
      // rebuild and not only a repaint.
      setState(() => _pullNeat(pt));
    } else if (_shape != null) {
      _reshapeWet(pt);
    } else {
      _addPoint(e, pt);
      _waitForShape(e.localPosition);
    }
    _wetTick.value++;
  }

  /// **Take the colour that is actually on screen at [globalPos].**
  ///
  /// From issue #7's colour ask: *"something like an eyedropper too as an
  /// option to select a colour"*. Read back from the canvas's own repaint
  /// boundary rather than reasoned about, so it picks up exactly what the
  /// person is pointing at — a photograph, a PDF, someone else's ink, the
  /// page's own ruling — none of which the app could work out from the model.
  ///
  /// `pixelRatio: 1` keeps the captured image in logical pixels, so the
  /// local offset indexes it directly with no display-scale arithmetic to get
  /// wrong on a 150% monitor.
  Future<void> _pickColourAt(Offset globalPos) async {
    app.setPickingInkColor(false);
    final boundary =
        app.canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    final local = boundary.globalToLocal(globalPos);
    ui.Image? shot;
    try {
      final image = await boundary.toImage(pixelRatio: 1);
      shot = image;
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return;
      final x = local.dx.round(), y = local.dy.round();
      if (x < 0 || y < 0 || x >= image.width || y >= image.height) return;
      final i = (y * image.width + x) * 4;
      if (i + 3 >= data.lengthInBytes) return;
      final b = data.buffer.asUint8List();
      // Fully transparent means nothing was painted there; taking it would
      // set the pen to a colour that draws nothing at all.
      if (b[i + 3] == 0) return;
      app.setInkColor(inkHexOf(Color.fromARGB(255, b[i], b[i + 1], b[i + 2])));
      app.rememberCustomColor(app.inkColor.replaceFirst('#', ''));
      if (app.hasInkSelection) {
        app.recolorSelectedInk(app.inkColor);
      } else if (app.tool != Tool.pen && app.tool != Tool.highlighter) {
        // Taking a colour off the page is choosing to draw with it. Chosen,
        // not automatic, so the mouse does not put it straight back down.
        app.setTool(Tool.pen);
      }
    } catch (_) {
      // A surface that cannot be read back (no raster yet, or a platform that
      // refuses) leaves the pen exactly as it was, which is the harmless end.
    } finally {
      shot?.dispose();
    }
  }

  Offset _clampToPagePoint(Offset p) =>
      Offset(math.max(0, p.dx), math.max(0, p.dy));

  void _addPoint(PointerEvent e, Offset pagePt) {
    final w = _wet!;
    w.x.add(pagePt.dx);
    w.y.add(pagePt.dy);
    w.p.add(e.pressure.isFinite && e.pressureMax > 0
        ? (e.pressure / e.pressureMax).clamp(0.0, 1.0)
        : 0.5);
    w.t.add(nowMs() - w.strokeStart);
  }

  void _inkUp(PointerUpEvent e) {
    if (_inkPointer != null && e.pointer != _inkPointer) return;
    _inkPointer = null;
    _endHoldToErase();
    _eraseUndoPushed = false;
    _gestureErase = false;
    // **Never left stale.** A pen lifted (or carried out of range) while the
    // button was down would otherwise keep the canvas in erase mode, and the
    // next unmodified touch would rub work out instead of writing. The button
    // state is only ever believed while the pen is actually reporting it.
    if (_penButtonHeld) {
      setState(() => _penButtonHeld = false);
      app.setPenErasing(false);
    }
    final held = _neat;
    final w = held?.drawn ?? _wet;
    final wasShape = _shape != null;
    _shape = null;
    final neat = held == null ? null : _pulled ?? held.shape;
    _forgetNeat();
    if (w == null || w.x.length < 2) {
      setState(() => _wet = null);
      return;
    }
    // **A shape needs a drag, not a click.** Every shape has two points even
    // when it was dragged nowhere, so the point-count guard above cannot catch
    // this one: without it, a stray click on the page leaves a speck of a
    // rectangle behind that is then hard to see and hard to erase.
    //
    // Measured from what was actually DRAWN rather than from where the pointer
    // came up: the two can differ by a frame, and the drawing is the thing
    // being judged. Scaled to screen pixels, so the threshold means the same
    // thing at every zoom.
    if (wasShape) {
      final w0 = w.x.reduce(math.min), w1 = w.x.reduce(math.max);
      final h0 = w.y.reduce(math.min), h1 = w.y.reduce(math.max);
      if (Offset(w1 - w0, h1 - h0).distance * controller.scale < 6) {
        setState(() => _wet = null);
        return;
      }
    }
    // **Scribble to erase** (#53): a zigzag over existing writing rubs out
    // the strokes it crosses and is not kept. A scribble over nothing stays
    // as ink, so shading in an empty place still works.
    if (!wasShape &&
        neat == null &&
        app.scribbleToErase &&
        app.tool == Tool.pen) {
      final sc = controller.scale;
      final screen = [
        for (var i = 0; i < w.x.length; i++) Offset(w.x[i] * sc, w.y[i] * sc)
      ];
      if (isScribble(screen) && _scribbleErase(w)) {
        setState(() => _wet = null);
        return;
      }
    }
    // **A stroke is its own object.** Nothing guesses which marks belong
    // together. The test was time alone, so two corners of a slide annotated
    // within two seconds became one block the size of the slide; then it was
    // time and distance, which still swept up a line of separate marks:
    // *"i just drew a bit where i had several seperate strokes and they all
    // got grouped into one large thing. It should be split stroke by stroke,
    // if they are visibly not connected they shouldnt be connected as an
    // object."* (Issue #20.)
    //
    // Guessing is what was wrong with it, not the particular guess. Strokes
    // are page-absolute and immutable (Ink Spec §2), so which block holds
    // which stroke costs nothing to get right later — and the lasso (INK-7)
    // already gathers what it caught into one block and selects it, which is
    // grouping said out loud instead of inferred from a timer.
    app.pushUndo();
    final target = app.addBlock(
        Block(type: BlockType.ink, x: 0, y: 0, content: {'strokes': []}),
        recordUndo: false);
    (target.content[kStrokesKey] as List).add(w.toJson());
    refitInkBounds(target);
    app.updateBlock(target);
    // The stroke first and the shape after it, so one undo gives back what was
    // drawn and the next takes it away.
    if (neat != null) {
      app.neatenDrawn(target, neat);
    } else if (app.autoShapes && !wasShape) {
      final shape = _readWet(w);
      final small =
          shape != null && shape.bounds.longestSide * controller.scale < 40;
      app.neatenDrawn(target, small ? null : shape);
    }
    setState(() => _wet = null);
  }

  /// True area-erase (INK-6, Ink Spec §2): remove points within the eraser
  /// radius and split surviving runs into fresh strokes.
  void _eraseAt(Offset pt, {bool forceWhole = false}) {
    if (!_eraseUndoPushed) {
      app.pushUndo();
      _eraseUndoPushed = true;
    }
    final radius = kEraserRadius / controller.scale;
    final r2 = radius * radius;
    // INK-6: 'area' rubs points out mid-stroke (splitting survivors); 'stroke'
    // removes any stroke the eraser touches whole — OneNote's default, and the
    // mode that makes cleaning up a scratched-out word one swipe instead of
    // twenty.
    final wholeStroke = forceWhole || app.eraserMode == EraserMode.stroke;
    var changed = false;
    // The blocks THIS erase left with no strokes, and only those (#65). The
    // clean-up used to remove every stroke-less ink block, which includes one
    // whose picture has not arrived yet (an empty working list over a
    // reference that claims strokes): rubbing out one line deleted somebody's
    // handwriting from the page.
    final emptied = <Block>{};
    for (final b in app.blocks.where((b) => b.type == BlockType.ink)) {
      // Cheap reject: the eraser can only affect a block whose rect it touches.
      // This runs per pointer sample, so skipping distant blocks before looking
      // at any stroke is what keeps erasing cheap on an ink-heavy page.
      if (!_blockRect(b).inflate(radius).contains(pt)) continue;
      final strokes = InkStorage.strokesOf(b.content);
      // Reuse the decoded strokes rather than re-parsing JSON per sample.
      final decoded = _strokesOf(b);
      final out = <Map<String, dynamic>>[];
      var blockChanged = false;
      for (var si = 0; si < strokes.length; si++) {
        final sj = strokes[si] as Map;
        final s = si < decoded.length
            ? decoded[si]
            : Stroke.fromJson(sj.cast<String, dynamic>());
        // Squared distance — avoids a sqrt per point per sample.
        final keep = List<bool>.generate(s.x.length, (i) {
          final dx = s.x[i] - pt.dx, dy = s.y[i] - pt.dy;
          return dx * dx + dy * dy >= r2;
        });
        if (!keep.contains(false)) {
          out.add(sj.cast<String, dynamic>());
          continue;
        }
        if (wholeStroke) {
          // Touched at all → the whole stroke goes; no splitting.
          blockChanged = true;
          continue;
        }
        blockChanged = true;
        // Split surviving runs into new strokes (fresh ids per spec §2).
        var i = 0;
        while (i < keep.length) {
          if (!keep[i]) {
            i++;
            continue;
          }
          var j = i;
          while (j < keep.length && keep[j]) {
            j++;
          }
          if (j - i >= 2) {
            out.add(strokeRun(s, i, j).toJson());
          }
          i = j;
        }
      }
      if (blockChanged) {
        changed = true;
        b.content['strokes'] = out;
        if (out.isEmpty) emptied.add(b);
        if (out.isNotEmpty) refitInkBounds(b);
        app.updateBlock(b);
      }
    }
    if (changed) {
      app.blocks.removeWhere((b) => emptied.contains(b));
      app.markDirty();
      setState(() {});
    }
  }

  /// Erase the strokes the scribble [w] crosses. False (and nothing done)
  /// when it crosses none.
  bool _scribbleErase(Stroke w) {
    final radius = kEraserRadius / controller.scale;
    final step = radius / 2;
    final samples = <Offset>[];
    for (var i = 0; i < w.x.length; i++) {
      final a = Offset(w.x[i], w.y[i]);
      samples.add(a);
      if (i + 1 < w.x.length) {
        final b = Offset(w.x[i + 1], w.y[i + 1]);
        final n = ((b - a).distance / step).floor();
        for (var k = 1; k <= n; k++) {
          samples.add(Offset.lerp(a, b, k / (n + 1))!);
        }
      }
    }
    // Thin to at most about 600 samples so a long scribble stays cheap.
    final every = (samples.length / 600).ceil().clamp(1, 1000);
    final use = [
      for (var i = 0; i < samples.length; i += every) samples[i]
    ];
    final r2 = radius * radius;
    var hits = false;
    for (final b in app.blocks.where((b) => b.type == BlockType.ink)) {
      final rect = _blockRect(b).inflate(radius);
      if (!use.any(rect.contains)) continue;
      for (final s in _strokesOf(b)) {
        for (var i = 0; i < s.x.length && !hits; i++) {
          for (final q in use) {
            final dx = s.x[i] - q.dx, dy = s.y[i] - q.dy;
            if (dx * dx + dy * dy < r2) {
              hits = true;
              break;
            }
          }
        }
        if (hits) break;
      }
      if (hits) break;
    }
    if (!hits) return false;
    for (final q in use) {
      _eraseAt(q, forceWhole: true);
    }
    _eraseUndoPushed = false;
    return true;
  }

  // ── Insert space (#119) ─────────────────────────────────────────────────

  void _gapDown(PointerDownEvent e) {
    app.claimedPointers.remove(e.pointer);
    setState(() => _space = SpaceInsert(
        app, _clampToPagePoint(controller.screenToPage(e.localPosition))));
  }

  void _gapMove(PointerMoveEvent e) {
    final s = _space;
    if (s == null) return;
    s.update(controller.screenToPage(e.localPosition));
    setState(() {});
  }

  void _gapEnd(PointerEvent e) => setState(() => _space = null);

  /// The page under the Space tool.
  Widget _gapPointers(Widget canvas) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        if (app.claimedPointers.remove(e.pointer)) return;
        _gapDown(e);
      },
      onPointerMove: _gapMove,
      onPointerUp: _gapEnd,
      onPointerCancel: _gapEnd,
      child: canvas,
    );
  }

  // ── Lasso-select ink (INK-7) ────────────────────────────────────────────

  void _lassoDown(PointerDownEvent e) {
    app.claimedPointers.remove(e.pointer);
    setState(() => _lasso = [
          _clampToPagePoint(controller.screenToPage(e.localPosition))
        ]);
  }

  void _lassoMove(PointerMoveEvent e) {
    if (_lasso == null) return;
    setState(() => _lasso!
        .add(_clampToPagePoint(controller.screenToPage(e.localPosition))));
  }

  void _lassoUp(PointerUpEvent e) {
    final poly = _lasso;
    setState(() => _lasso = null);
    if (poly == null || poly.length < 3) return;
    _selectLassoedStrokes(poly);
  }

  /// **Select everything the loop caught.** Nothing is moved, nothing is
  /// re-homed, and nothing is written.
  ///
  /// It used to splice the matched strokes out of their blocks and into one
  /// new block, which made the lasso a destructive grouping command dressed
  /// as a selection: the owner, after it started drawing its outline again,
  /// *"id like to make it so that after the selection has been changed (in any
  /// sense, like the strokes are no longer focused) they go back to being
  /// their individual strokes or however they were before. Its evidently not a
  /// permenant thing as i can go back in with the lasso after and select a
  /// single stroke and disconnect it from the group, but i dont want to have
  /// to do that."*
  ///
  /// Quite so, and it costs nothing to stop: a stroke is its own block now, so
  /// the loop has nothing left to do but name the ones it caught. Changing the
  /// selection changes it back, because the selection was the only thing that
  /// changed. Grouping on purpose is [AppState.groupSelected], which is the
  /// command that says so.
  ///
  /// A block holding SEVERAL strokes is a group, and a loop that catches any
  /// of it takes the whole thing — that being what a group is for.
  ///
  /// **And everything else on the page is asked too**, by area, through
  /// [lassoCatches]: *"The select lasso works great on ink however it doesnt
  /// seem to select other boxes."* Handwriting is asked by its points because
  /// a stroke is a line and its bounding box is mostly not the stroke; a box
  /// is asked by its rectangle because that is what the box is.
  ///
  /// A locked block — an imported slide — is never caught, for the reason the
  /// marquee already does not catch one: it is what the others are drawn ON,
  /// and sweeping it into a selection leaves that selection with a member
  /// that cannot move, which stops the drag of everything else dead.
  void _selectLassoedStrokes(List<Offset> poly) {
    final hit = <String>[];
    for (final b in app.blocks) {
      if (b.locked) continue;
      if (b.type != BlockType.ink) {
        if (lassoCatches(poly, _blockRect(b))) hit.add(b.id);
        continue;
      }
      for (final sj in InkStorage.strokesOf(b.content)) {
        final s = Stroke.fromJson((sj as Map).cast<String, dynamic>());
        if (_strokeInsidePoly(s, poly)) {
          hit.add(b.id);
          break;
        }
      }
    }
    if (hit.isEmpty) {
      app.select(null);
      return;
    }
    app.selectMany(hit);
    // Back to Select, so what was caught can be dragged or deleted at once.
    app.setTool(Tool.select);
  }

  /// A stroke counts as lassoed when the majority of its sample points lie
  /// inside the loop — robust to a stroke poking slightly outside the boundary.
  bool _strokeInsidePoly(Stroke s, List<Offset> poly) {
    if (s.x.isEmpty) return false;
    var inside = 0;
    for (var i = 0; i < s.x.length; i++) {
      if (pointInPolygon(Offset(s.x[i], s.y[i]), poly)) inside++;
    }
    return inside / s.x.length >= 0.6;
  }


  // ── Touch pan/pinch (shared: pen-mode palm rejection & navigation) ──────

  void _touchDown(PointerDownEvent e) {
    _touches[e.pointer] = e.localPosition;
    _lastScreen = e.localPosition;
    if (_touches.length == 2) _beginPinch();
  }

  /// A second finger has landed: remember the span and the zoom to measure
  /// the whole gesture against.
  void _beginPinch() {
    final pts = _touches.values.toList();
    _pinchBaseDist = (pts[0] - pts[1]).distance;
    _pinchBaseScale = controller.scale;
    _pinchAnchorPage = controller.screenToPage((pts[0] + pts[1]) / 2);
    // Blocks stand down for the rest of the gesture: a finger on a box pans
    // the page by itself (bug 8), and with a pinch under way that is a second
    // navigation fighting this one. See [AppState.pinching].
    app.pinching = true;
    // **Whatever had the gesture ENDS here**, rather than being abandoned
    // mid-flight.
    //
    // This is the second door to the stale `draggingBlock` the grid-forever
    // report came through — *"caused a grid to appear permenantly on all
    // pages ... Disapeared after a restart"* — and `_selectCancel` only
    // closed the first. A finger landing on handwriting sets
    // `_DragMode.moveSelection` and `setDragging(true)`; the second finger
    // clears `_mode`, so when the fingers come up NORMALLY — nothing
    // cancelled, so `_selectCancel` never runs — `_selectUp` takes its
    // `default` branch and never puts the flag down. One pinch that happened
    // to start on a stroke, and the alignment grid is over every page for the
    // rest of the session.
    //
    // Here rather than in the two callers because this is the moment the
    // takeover happens, and a third caller added later would forget.
    if (_mode == _DragMode.moveSelection) {
      app.settleSelected();
      _moveUndoPushed = false;
    }
    _mode = _DragMode.none;
    app.setDragging(false);
  }

  /// One pinch sample. True when it did the zooming, so each caller knows
  /// there is nothing else to do with this move.
  ///
  /// ONE copy: the two touch paths — navigation, and select mode — each had
  /// their own, and both re-based every sample.
  bool _pinchMove() {
    final base = _pinchBaseDist;
    if (_touches.length < 2 || base == null || base <= 0) return false;
    final pts = _touches.values.toList();
    final d = (pts[0] - pts[1]).distance;
    if (d <= 0) return false;
    controller.zoomAnchored((pts[0] + pts[1]) / 2, _pinchAnchorPage,
        _pinchBaseScale * d / base);
    setState(() {});
    return true;
  }

  void _touchMove(PointerMoveEvent e) {
    _touches[e.pointer] = e.localPosition;
    if (_touches.length >= 2) {
      _pinchMove();
    } else if (_touches.length == 1) {
      controller.panBy(e.localPosition - _lastScreen);
      _lastScreen = e.localPosition;
      setState(() {});
    }
  }

  void _touchUp(PointerUpEvent e) {
    _touches.remove(e.pointer);
    _endOrRebasePinch();
    if (_touches.length == 1) _lastScreen = _touches.values.first;
  }

  /// A finger has gone. Below two there is no pinch; at two or more there is
  /// a pinch between a DIFFERENT pair, and measuring it against the old
  /// pair's span would jump the zoom — so it starts afresh from here.
  void _endOrRebasePinch() {
    if (_touches.length < 2) {
      _pinchBaseDist = null;
      app.pinching = false;
    } else {
      _beginPinch();
    }
  }

  // ── Select-mode pointer model ───────────────────────────────────────────

  /// The rectangle a block occupies, for selection, erasing and hit-testing.
  /// [AppState.blockRect] holds the formula, because the alignment guides and
  /// the auto-colour rule need the same answer.
  Rect _blockRect(Block b) => app.blockRect(b);

  /// **The rect to CULL against, which is not the rect to hit-test against.**
  ///
  /// Reported: *"if the page loads already part way down, the page content
  /// wont load until i scroll up. I assume this has to do with detecting when
  /// to load something based on the top of the box rather than any of the
  /// perimiter."* Very nearly — it is the HEIGHT, and the owner's reading of
  /// the symptom is exactly right about what it looks like.
  ///
  /// A text block carries no height: it is whatever its words come to, and
  /// that is known only once it has been laid out and recorded in
  /// [AppState.renderSizes] — which `selectPage` clears. So on the first
  /// frame of a page every auto-height block is assumed to be [_kGuessedH]
  /// tall. Open a page already scrolled down (the per-page view is restored),
  /// and a block whose top is above the viewport but whose real height
  /// reaches well into it does not overlap a 60px guess. It is culled, so it
  /// is never laid out, so it is never measured, so it stays culled — until
  /// you scroll far enough up for its TOP to come into range.
  ///
  /// **You cannot cull what you have not measured**, so an unmeasured block
  /// is assumed tall instead of short. The asymmetry is the whole fix and it
  /// is sound: a block below the view cannot be dragged into it by being
  /// taller, because a box grows downwards from its top. Only a block ABOVE
  /// the view can be wrongly culled by a height guess, and only by guessing
  /// low.
  ///
  /// Deliberately NOT [_blockRect], which decides marquee selection, erase
  /// and hit-testing — a 2000px phantom there would select things nobody
  /// dragged over.
  Rect _cullRect(Block b) {
    final known = b.h ?? app.renderSizes[b.id]?.height;
    return Rect.fromLTWH(b.x, b.y, b.w, known ?? _kUnmeasuredHeight);
  }

  /// Anything on the page that brings its own background.
  ///
  /// A picture and a PDF page are surfaces in their own right: writing on one
  /// is writing on the thing, not on the page it happens to sit on. That is
  /// why `auto` ink over one of these contrasts with the DOCUMENT — see
  /// [InkPainter.overDocument] — and why a note written over a white scan
  /// stays legible on a dark page, which was the reported failure.
  ///
  /// A PDF is a `file` block carrying the mime type, not a type of its own.

  /// Whether the topmost thing under [pagePt] is a background layer.
  ///
  /// Topmost rather than any, because a note written on a slide is a block
  /// over a block and the one on top is the one being pointed at.
  bool _overLockedOnly(Offset pagePt) {
    for (final b in app.blocks.reversed) {
      if (_blockRect(b).contains(pagePt)) return b.locked;
    }
    return false;
  }

  String? _hitInk(Offset pagePt) {
    for (final b in app.blocks.reversed.where((b) => b.type == BlockType.ink)) {
      if (_blockRect(b).inflate(6).contains(pagePt)) return b.id;
    }
    return null;
  }

  /// **A live selection outranks the tool in hand.**
  ///
  /// The owner, on the lasso held under a pen's side button: *"Whenever
  /// something on the page is selected (such that it is moveable, NOT when in
  /// editing mode) then pen should act as regular touch input, moving the
  /// selected items when dragged. I guess though ideally if some items are
  /// selected but i start using the pen elsewhere on the page (i.e. not within
  /// the selection zone) it should at minimum deselect the items, although
  /// ideally also start drawing as if they wernt selected."*
  ///
  /// Both halves are here and they are the whole rule: inside the selection a
  /// drag moves it, outside it the selection is gone and the press carries on
  /// into whatever the tool does. Which is why nothing has to wrestle over the
  /// TOOL — the pen comes back after a borrowed lasso and still draws, because
  /// the only thing deciding is where the press landed.
  ///
  /// Returns true when it has taken the gesture, which the move and the up
  /// then follow by reading [_mode].
  ///
  /// Three things it is deliberately not for. An eraser, which is aimed at ink
  /// and must always rub it out — including the eraser a side button is
  /// holding, which would otherwise shove the selection about instead. A box
  /// being typed into, as asked. And a finger, which has a settled meaning on
  /// this canvas already (navigate while a pen is in use, see [_touchDraws])
  /// and would lose a pan to every selection left lying about.
  ///
  /// Nor does the lasso tool itself go through here: its drag means "select
  /// these", every time, and the owner picks single strokes back out of a
  /// selection by lassoing inside it.
  bool _selectionTakes(PointerDownEvent e) {
    if (e.kind == PointerDeviceKind.touch) return false;
    if (_erasingNow || app.editingBlockId != null) return false;
    final rect = _selectionRect();
    if (rect == null) return false;
    final pagePt = controller.screenToPage(e.localPosition);
    // Out by the width of its own outline, in screen pixels at this zoom, so
    // that what grabs is what is drawn.
    if (!rect.inflate(kSelectionOutline / controller.scale).contains(pagePt)) {
      app.select(null);
      return false;
    }
    _mode = _DragMode.moveSelection;
    _downScreen = e.localPosition;
    _lastScreen = e.localPosition;
    _downKind = e.kind;
    _moveUndoPushed = false;
    app.setDragging(true);
    return true;
  }

  /// The arrow this press began on, and whether it was the one thing chosen
  /// then: a second click means the words on it.
  ({String id, bool again})? _arrowPress;

  void _selectDown(PointerDownEvent e) {
    _arrowPress = null;
    final claimed = app.claimedPointers.remove(e.pointer);
    _downScreen = e.localPosition;
    _lastScreen = e.localPosition;
    _downKind = e.kind;
    _downOnLocked = false;

    // **Before the claim, because panning is not a block's business.** A block
    // claims every pointer it is handed, whichever button pressed it, so a
    // middle-drag that began over a picture never reached here — reported as
    // *"middle-click dragging works on empty canvas, but not over PDFs or
    // images"*. Nothing on the page has a use for the middle button, so this
    // is a navigation gesture wherever it starts.
    if (e.kind == PointerDeviceKind.mouse &&
        (e.buttons & kMiddleMouseButton) != 0) {
      _mode = _DragMode.pan;
      return;
    }
    // **Every finger is counted, claimed or not.** A block claims its
    // pointers so the canvas keeps its hands off that gesture, and this used
    // to be read before the touch was recorded — so a pinch with one finger
    // on a box was never a pinch at all. The canvas saw ONE finger and panned
    // with it, the box saw its own and panned with that, and the owner got
    // *"it getting confused with multiple inputs and just registering one or
    // the other as it jumps all over the place"*. Two fingers always mean
    // navigation, and a box is most of the page, so this is the common case
    // rather than a corner of it.
    //
    // The claim still decides what ONE finger does. It is only overruled by
    // the second one.
    if (e.kind == PointerDeviceKind.touch) {
      _touches[e.pointer] = e.localPosition;
      if (_touches.length == 2) {
        _beginPinch();
        _mode = _DragMode.none;
        return;
      }
    }
    if (claimed) return; // a block, the title band or the bar owns this one

    final pagePt = controller.screenToPage(e.localPosition);
    // **A background layer hands the gesture back.** A locked block — an
    // imported slide — cannot be moved, resized or typed into, so it does not
    // claim its pointers and the press arrives here instead. A slide covers
    // the page, so without this there is no empty space left to start a
    // marquee from: *"almost impossible to select handwritten notes on top of
    // a PDF without selecting the PDF itself"*.
    //
    // The drag is all the canvas takes. A click and a right-click are still
    // the block's, which is what selects a slide and opens its menu.
    _downOnLocked = _overLockedOnly(pagePt);

    // Right-click on empty canvas → context menu (blocks claim theirs first).
    if (e.kind == PointerDeviceKind.mouse &&
        (e.buttons & kSecondaryMouseButton) != 0) {
      _mode = _DragMode.none;
      // ...unless this "right-click" is a pen's barrel button arriving the
      // long way round, and the person has said what that button is for.
      // See [PenButtons.suppressesMenu].
      if (!_downOnLocked && !PenButtons.suppressesMenu(app.penButton)) {
        // Over handwriting it is the block's menu, as for any other box
        // (#55); it used to be the empty page's.
        final ink = _hitInk(pagePt);
        final inkBlock = ink == null
            ? flowArrowAt(context, app, pagePt, controller.scale)
            : app.blockById(ink);
        if (inkBlock != null) {
          showBlockMenu(context, app, inkBlock, e.position);
        } else {
          showCanvasMenu(context, app, e.position, pagePt);
        }
      }
      return;
    }
    final inkHit = _hitInk(pagePt);
    if (inkHit != null) {
      if (!app.selectedIds.contains(inkHit)) {
        app.select(inkHit,
            additive: HardwareKeyboard.instance.isShiftPressed);
      }
      _mode = _DragMode.moveSelection;
      _moveUndoPushed = false;
      app.setDragging(true);
      return;
    }
    final arrow = flowArrowAt(context, app, pagePt, controller.scale);
    if (arrow != null) {
      final chosen = app.selectedIds.contains(arrow.id);
      final several = app.selectedIds.length > 1;
      _arrowPress = (id: arrow.id, again: chosen && !several);
      // Only what can move is dragged: an arrow with a loose end, or a whole
      // selection picked up by one of its arrows. Any other arrow is where its
      // shapes put it, and a drag that starts on it is a drag on the page.
      if ((chosen && several) ||
          !app.flow.has(flowFrom(arrow).id) ||
          !app.flow.has(flowTo(arrow).id)) {
        if (!chosen) {
          app.select(arrow.id,
              additive: HardwareKeyboard.instance.isShiftPressed);
        }
        _mode = _DragMode.moveSelection;
        _moveUndoPushed = false;
        app.setDragging(true);
        return;
      }
    }
    _mode = _DragMode.pending;
    _marqueeStartPage = pagePt;
    _marqueeEndPage = pagePt;
  }

  void _selectMove(PointerMoveEvent e) {
    if (_touches.containsKey(e.pointer)) {
      _touches[e.pointer] = e.localPosition;
      // Two or more: the pinch owns the gesture, whoever claimed the press.
      if (_touches.length >= 2) {
        _pinchMove();
        return;
      }
    }
    final delta = e.localPosition - _lastScreen;
    _lastScreen = e.localPosition;
    switch (_mode) {
      case _DragMode.pan:
        controller.panBy(delta);
        setState(() {});
      case _DragMode.pending:
        if ((e.localPosition - _downScreen).distance > 5) {
          if (_downKind == PointerDeviceKind.touch) {
            // A finger drag on empty page pans (see _downKind). The distance
            // already travelled is applied too, so the page doesn't hiccup
            // by the 5px it took to decide.
            _mode = _DragMode.pan;
            controller.panBy(e.localPosition - _downScreen);
          } else {
            _mode = _DragMode.marquee;
            _marqueeEndPage = controller.screenToPage(e.localPosition);
          }
          setState(() {});
        }
      case _DragMode.marquee:
        _marqueeEndPage = controller.screenToPage(e.localPosition);
        setState(() {});
      case _DragMode.moveSelection:
        if (!_moveUndoPushed) {
          app.pushUndo();
          _moveUndoPushed = true;
        }
        app.moveSelectedBy(delta.dx / controller.scale, delta.dy / controller.scale);
      case _DragMode.none:
        break;
    }
  }

  /// **A gesture taken away mid-drag still has to end.**
  ///
  /// The framework cancels a pointer when something else wins the arena — a
  /// second finger arriving on the way to a pinch is the ordinary case — and
  /// this `Listener` had no cancel at all, so a drag that was cancelled never
  /// reached [_selectUp] and `draggingBlock` stayed true. That flag is what
  /// draws the alignment grid, on every page, until something else happens to
  /// clear it.
  ///
  /// Which is the owner's report: *"in once case caused a grid to appear
  /// permenantly on all pages in addition to any background styling.
  /// Disapeared after a restart"* — a restart being the only thing that was
  /// certain to clear it. Reported while describing touch navigation, which
  /// is where the stray second finger comes from.
  ///
  /// Nothing is committed here: a cancelled drag is not a drop. The blocks
  /// keep whatever the last move put on them, which is what the undo pushed
  /// at the start of the drag is for.
  void _selectCancel(PointerCancelEvent e) {
    _touches.remove(e.pointer);
    _endOrRebasePinch();
    if (_mode == _DragMode.moveSelection) app.settleSelected();
    _mode = _DragMode.none;
    _moveUndoPushed = false;
    _downOnLocked = false;
    app.setDragging(false);
    setState(() {});
  }

  void _selectUp(PointerUpEvent e) {
    _touches.remove(e.pointer);
    _endOrRebasePinch();
    final mode = _mode;
    _mode = _DragMode.none;
    final arrow = _arrowPress;
    _arrowPress = null;
    void pressArrow() {
      if (arrow!.again) app.pendingCaretGlobal = e.position;
      app.select(arrow.id,
          edit: arrow.again,
          additive: !arrow.again && HardwareKeyboard.instance.isShiftPressed);
    }

    switch (mode) {
      case _DragMode.pending when arrow != null:
        pressArrow();
      case _DragMode.pending:
        final pagePt = controller.screenToPage(e.localPosition);
        if (app.tool == Tool.text) {
          // Text tool: always create. Deliberately chosen, so it lands where
          // it was pointed — including on a slide being annotated, which is
          // where somebody would most want to type.
          _createTextAt(pagePt);
        } else if (_downOnLocked) {
          // **A click on a background layer puts down whatever was held.**
          // It is the page behind the notes, so it does what a click on empty
          // page does, minus the text box nobody wants dropped on a slide
          // they are annotating. The slide itself does not join the
          // selection — see [BlockView._tap].
          app.select(null);
        } else if (app.blockById(app.editingBlockId ?? '')?.type.isFlow ?? false) {
          // Done with a shape's words, and nothing more: what comes after them
          // is the rest of the diagram, not a paragraph beside it.
          app.select(null);
        } else if (app.editingBlockId != null) {
          // **Writing somewhere, then clicking the page, means "and now
          // here".** The owner: *"If i am in a box and click out onto the
          // canvas, it should auto create a new content box rather than
          // unfocusing the current box, then requiring another click to
          // create a new box."*
          //
          // The old rule spent the first click closing the box you had
          // already finished with, which is not a thing anybody sets out to
          // do — you click the page because you want to write there.
          //
          // Nothing is left behind: a text box exited with nothing in it
          // removes itself (`TextBlockView._handleExitTransition`), so
          // clicking about the page moves one empty box around rather than
          // dropping a trail of them.
          _createTextAt(pagePt);
        } else if (app.selectedIds.isNotEmpty) {
          // SELECTED but not being typed into is a different gesture: you
          // picked a block up to move or style it, and clicking the page is
          // how you put it down. That first click still just clears.
          app.select(null);
        } else {
          // Click-anywhere-to-type (CANVAS-3). The seamless backdrop is part
          // of the page, so this also works out in the margin when zoomed out.
          _createTextAt(pagePt);
        }
      case _DragMode.marquee:
        final rect = Rect.fromPoints(_marqueeStartPage, _marqueeEndPage);
        final hit = [
          for (final b in app.blocks)
            // A background layer is what the others are drawn on, not one of
            // them. Sweeping it up is how a selection ends up with a member
            // that cannot move, which stops the drag dead.
            if (!b.locked && marqueeCatches(rect, _blockRect(b))) b.id
        ];
        hit.isEmpty ? app.select(null) : app.selectMany(hit);
        setState(() {});
      case _DragMode.moveSelection:
        app.settleSelected();
        app.setDragging(false);
        _moveUndoPushed = false;
        if (arrow != null &&
            arrow.again &&
            (e.localPosition - _downScreen).distance < 5) {
          pressArrow();
        }
      default:
        break;
    }
  }

  /// The arrows of a flowchart, just under its lowest shape: over a picture
  /// the chart is drawn on, and never across the shapes themselves.
  List<Widget> _withFlowLayer(
      BuildContext context, Rect visible, List<BlockView> boxes) {
    if (!app.blocks.any((b) => b.type == BlockType.connector)) return boxes;
    return <Widget>[...boxes]..insert(
        flowArrowsAt([for (final v in boxes) v.block]),
        Positioned.fill(
          key: ValueKey('flow#${app.docRevision}'),
          child: FlowLayer(
              app: app,
              blocks: app.blocks,
              visible: visible,
              scale: controller.scale),
        ));
  }

  void _createTextAt(Offset pagePt) {
    // OneNote-style: interpret intent rather than land pixel-exact.
    final pos = app.smartTextPosition(pagePt);
    final b = app.addBlock(Block(
      type: BlockType.text,
      x: pos.dx,
      y: pos.dy,
      w: 320,
      content: {'text': ''},
    ));
    // OneNote-style pending caret (owner): no chrome, and arrow keys
    // navigate the page, until the first keystroke. Set BEFORE select()
    // notifies, so BlockView's very first build already sees it — set any
    // later and the chrome would flash on for exactly one frame.
    app.pendingEmptyBlockId = b.id;
    app.select(b.id, edit: true);
    if (app.tool == Tool.text) app.setTool(Tool.select);
  }

  /// A page from the navigator is being dragged over the canvas.
  bool _pageDragOver = false;

  /// How tall a block nobody has measured yet is assumed to be, for culling
  /// only. Generous on purpose: the cost of guessing high is building a few
  /// blocks that turn out not to be on screen, once, and the cost of guessing
  /// low is a page that looks empty until you scroll. See [_cullRect].
  static const double _kUnmeasuredHeight = 2000;

  /// What is selected, as one rectangle in page space.
  Rect? _selectionRect() {
    Rect? out;
    for (final b in app.blocks) {
      if (!app.selectedIds.contains(b.id)) continue;
      final r = _blockRect(b);
      out = out == null ? r : out.expandToInclude(r);
    }
    return out;
  }

  /// Where the bar for the shapes in [round] goes: over them, clear of the +
  /// there, unless that hides another shape, which could then not be pressed.
  Offset _barSpot(Rect round, Size bar, Size vp) {
    double inside(double v, double most) => v.clamp(2.0, math.max(2.0, most - 2)).toDouble();
    final others = [
      for (final b in app.blocks)
        if (b.type == BlockType.shape &&
            !app.selectedIds.contains(b.id) &&
            FlowShape.ofBlock(b) != FlowShape.frame)
          if (_blockRect(b) case final r)
            Rect.fromPoints(controller.pageToScreen(r.topLeft),
                controller.pageToScreen(r.bottomRight))
    ];
    var best = Offset.zero, least = double.infinity;
    for (final at in [
      Offset(round.left, round.top - bar.height - kFlowBarGap),
      Offset(round.right + kFlowBarGap, round.center.dy - bar.height / 2),
      Offset(round.left, round.bottom + kFlowBarGap),
      Offset(round.left - kFlowBarGap - bar.width, round.center.dy - bar.height / 2),
    ]) {
      final on = Offset(inside(at.dx, vp.width - bar.width), inside(at.dy, vp.height - bar.height)) & bar;
      var hides = 0.0;
      // Its own shape counts too, where the edge of the window pushed it back.
      for (final r in [...others, round]) {
        final o = on.intersect(r);
        if (o.width > 0 && o.height > 0) hides += o.width * o.height;
      }
      if (hides < least) {
        least = hides;
        best = on.topLeft;
      }
      if (hides == 0) break;
    }
    return best;
  }

  /// **A way to delete what is selected that is not a key on a keyboard.**
  ///
  /// The owner: *"With selected ink, there should be a button that comes up
  /// to delete the selected ink/text/items, currently it only lets us move
  /// them and it feels like a no brainer to have this as an option."* Quite
  /// so, and lassoed ink was the worst case of it: a picture-frame selection
  /// with handles to move and scale it, and no way at all to get rid of it
  /// except the Delete key — which is not on a tablet somebody is holding in
  /// one hand with a pen in the other, who is exactly who the lasso is for.
  ///
  /// In SCREEN space rather than page space, so it is the same size at every
  /// zoom: a control that shrank with the drawing would be unpressable on the
  /// very selection somebody had zoomed out to make. Above the selection and
  /// clamped into the viewport, so it never covers what it is about and never
  /// leaves the window.
  List<Widget> _selectionActions(BuildContext context) {
    // Whether this is wanted at all is [AppState.showSelectionDelete] — a
    // lone block already has a cross on its own bar, and two delete buttons
    // for one thing is the mess that was reported.
    if (!app.showSelectionDelete) return const [];
    // Not while the selection is being dragged or marqueed out, and not while
    // the eyedropper owns the next click.
    // Nor during any drag, the bar's included: it is placed from where the
    // selection was when the page was last built, and a drag no longer
    // rebuilds the page (see [AppState.dragOffset]).
    if (_mode != _DragMode.none || app.draggingBlock || app.pickingInkColor) {
      return const [];
    }
    final rect = _selectionRect();
    if (rect == null) return const [];
    final vp = controller.viewport;
    if (vp == Size.zero) return const [];
    final at = controller.pageToScreen(rect.topLeft);
    final flow = app.flowSelection;
    const bw = 36.0, h = 30.0, gap = 12.0; // clear of the corner handle
    final l = L.of(context);
    // **Group lives here for the same reason Delete does.** Joining strokes is
    // what the lasso is for, and Ctrl+G is not on a tablet held in one hand
    // with a pen in the other either. Offered only when there is something to
    // do, so the row stays one button wide in the ordinary case.
    final actions = <(IconData, String, VoidCallback)>[
      if (app.canWalk(flow))
        (Icons.play_arrow_outlined, app.canRun(flow) ? l.flowRun : l.flowStepThrough,
          () => app.walkDiagram(flow)),
      if (app.canTidy(flow))
        (Icons.account_tree_outlined, l.flowTidy, () => app.tidyDiagram(flow)),
      if (app.rayAxisOf(flow) case final axis?)
        (Icons.straighten, l.rayMeasures, () => app.toggleMeasures(axis)),
      if (app.canTurn(flow))
        (Icons.rotate_90_degrees_cw_outlined, l.flowTurn,
          () => app.turnFlowParts(flow)),
      if (app.canGroup)
        (Icons.group_work_outlined, l.canvasGroupSelection(keysIn(l, 'Ctrl+G')), app.groupSelected),
      if (app.canUngroup)
        (
          Icons.scatter_plot_outlined,
          l.canvasUngroupSelection(keysIn(l, 'Ctrl+Shift+G')),
          app.ungroupSelected
        ),
      (Icons.delete_outline, l.canvasDeleteSelection(keysIn(l, 'Del')), app.removeSelected),
    ];
    final w = bw * actions.length;
    final top = (at.dy - h - gap)
        .clamp(2.0, math.max(2.0, vp.height - h - 2))
        .toDouble();
    final left = at.dx.clamp(2.0, math.max(2.0, vp.width - w - 2)).toDouble();
    if (flow.isNotEmpty) {
      final wide = FlowBar.widthFor(app, flow, actions.length);
      const high = kFlowChoiceHeight + 8;
      // Clear of the + above the shape.
      final foot = controller.pageToScreen(rect.bottomRight);
      final spot = _barSpot(Rect.fromPoints(at, foot), Size(wide, high), vp);
      final bar = spot.dy;
      // Its lists open away from what they are about, where there is room.
      final up = bar > FlowBar.kListRoom;
      return [
        Positioned(
          key: const ValueKey('flow-bar'),
          left: spot.dx,
          top: up ? null : bar,
          bottom: up ? vp.height - bar - high : null,
          child: Listener(
            onPointerDown: (e) => app.claimedPointers.add(e.pointer),
            // Out of the way of the strips that come out in its place.
            child: ValueListenableBuilder(
              valueListenable: app.lookKeys,
              child: FlowBar(app: app, blocks: flow, actions: actions, up: up),
              builder: (context, look, bar) => IgnorePointer(
                ignoring: look != null,
                child: AnimatedOpacity(
                    opacity: look == null ? 1 : 0,
                    duration: OnoteMotion.of(context, OnoteMotion.standard),
                    curve: OnoteMotion.curve,
                    child: bar!),
              ),
            ),
          ),
        ),
      ];
    }
    return [
      Positioned(
        left: left,
        top: top,
        // The canvas's own select handler runs on the SAME pointer — it is a
        // translucent `Listener` above everything — and its click-on-empty
        // rule deselects. Without the claim the selection was already gone by
        // the time the button's press fired, and delete had nothing to delete.
        child: Listener(
          onPointerDown: (e) => app.claimedPointers.add(e.pointer),
          child: Material(
            elevation: 2,
            borderRadius: BorderRadius.circular(OnoteRadius.sm),
            color: context.surfaces.chrome,
            child: SizedBox(
              width: w,
              height: h,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (icon, tip, act) in actions)
                    SizedBox(
                      width: bw,
                      height: h,
                      child: IconButton(
                        icon: Icon(icon, size: OnoteIcon.md),
                        tooltip: tip,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        onPressed: act,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  // ── Wheel / trackpad ────────────────────────────────────────────────────

  /// Pan or zoom the page.
  ///
  /// **Through the resolver.** A wheel notch is delivered to every listener
  /// under the pointer, innermost first, and something inside the page may
  /// want it instead — a graph zooms its own window. Registering here means
  /// the page only moves when nothing inner claimed the notch first.
  void _onScroll(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      final ctrl = HardwareKeyboard.instance.isControlPressed ||
          HardwareKeyboard.instance.isMetaPressed;
      final shift = HardwareKeyboard.instance.isShiftPressed;
      if (ctrl) {
        controller.zoomAt(
            e.localPosition, e.scrollDelta.dy > 0 ? 1 / 1.1 : 1.1);
      } else if (shift) {
        // Shift+wheel → horizontal scroll (a mouse's vertical wheel drives X).
        controller.panBy(Offset(-e.scrollDelta.dy - e.scrollDelta.dx, 0));
      } else {
        controller.panBy(-e.scrollDelta);
      }
      setState(() {});
    });
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) =>
      // **The page does not follow the phone's "font size" setting.** Its boxes
      // sit at fixed places and its tables have fixed column widths, both
      // measured with unscaled text; letting the system scale the TEXT drawn in
      // them makes it wider and taller than the room measured for it, so it
      // wraps, grows and lands on top of whatever is beside it. A phone with its
      // font set to "Large" did exactly that to a table-heavy page that was
      // fine on a desktop. The page has its own zoom (pinch), which scales the
      // boxes and the text together; the chrome around it still follows the
      // system setting.
      MediaQuery.withNoTextScaling(child: Builder(builder: _buildCanvas));

  /// The page under the lasso tool.
  Widget _lassoPointers(Widget canvas) {
    // Lasso: draw a freeform loop; on release, the enclosed strokes are
    // gathered into one selection.
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        // The scroll bar claims its pointers; a lasso must not start
        // under it.
        if (app.claimedPointers.remove(e.pointer)) return;
        _lassoDown(e);
      },
      onPointerMove: _lassoMove,
      onPointerUp: _lassoUp,
      child: canvas,
    );
  }

  /// The page under a pen, highlighter or eraser.
  Widget _inkPointers(Widget canvas) {
    // Palm rejection (INK-4), stylus-CONDITIONAL. Pen and mouse always draw.
    // A finger draws too — unless a stylus is in use, in which case touch
    // reverts to pan/pinch so a resting palm never marks the page (OneNote's
    // "draw with pen, navigate with touch"). A second finger always pans,
    // whatever the setting, so the canvas stays navigable while a drawing
    // tool is selected. See `app.touchDrawing` for the user override.
    return Listener(
      behavior: HitTestBehavior.opaque,
      // The ring follows a hovering pen or mouse, not only a press: an
      // eraser you can see the reach of BEFORE it touches is the point of
      // drawing it at all.
      onPointerHover: (e) => _noteEraser(e.localPosition),
      onPointerDown: (e) {
        // The scroll bar claims its pointers; the pen must not draw a
        // stroke behind it.
        final inkClaimed = app.claimedPointers.remove(e.pointer);
        _noteStylus(e);
        _noteEraser(e.localPosition);
        // **A second finger is navigation** whatever is in your hand, and
        // whatever claimed the first one — see the note in [_selectDown].
        // Checked before the claim, so a pinch with a finger on a box is
        // still a pinch, and before the pen's own handling, so the first
        // finger's half-drawn stroke goes rather than being left on the
        // page as a stray mark.
        if (e.kind == PointerDeviceKind.touch &&
            (_touches.isNotEmpty ||
                (_inkPointer != null && e.pointer != _inkPointer))) {
          _drawingFingerBecomesPinch();
          _cancelWetStroke();
          _touchDown(e);
          return;
        }
        if (inkClaimed) return;
        // Something selected is something picked up, and a drag on it moves
        // it whatever is in your hand. A press anywhere else has just put it
        // down. See [_selectionTakes].
        if (_selectionTakes(e)) return;
        if (e.kind != PointerDeviceKind.touch) {
          _inkDown(e);
          return;
        }
        // One finger: draw with it, or navigate with it, as the setting and
        // the pen's presence decide. `_touchDraws` counts the touches
        // already down, so it is asked with this one NOT yet recorded.
        if (_touchDraws()) {
          _inkDown(e);
        } else {
          _touchDown(e); // records it, and sets up the pinch it may become
        }
      },
      onPointerMove: (e) {
        _noteStylus(e);
        _noteEraser(e.localPosition);
        // The selection took this gesture at the down event; the drag that
        // moves it is the select-mode one, unchanged.
        if (_mode == _DragMode.moveSelection) {
          _selectMove(e);
          return;
        }
        if (_touches.containsKey(e.pointer)) {
          _touchMove(e);
        } else {
          _inkMove(e);
        }
      },
      onPointerUp: (e) {
        if (_mode == _DragMode.moveSelection) {
          _selectUp(e);
          return;
        }
        if (_touches.containsKey(e.pointer)) {
          _touchUp(e);
        } else {
          _inkUp(e);
        }
        // A pen leaves the page and takes the ring with it; a mouse keeps
        // hovering and keeps it.
        if (e.kind != PointerDeviceKind.mouse) _noteEraser(null);
      },
      onPointerCancel: (e) {
        if (_mode == _DragMode.moveSelection) {
          _mode = _DragMode.none;
          _moveUndoPushed = false;
          app.setDragging(false);
        }
        _touches.remove(e.pointer);
        if (e.pointer == _inkPointer) _inkPointer = null;
        // A cancelled finger ends the pinch like a lifted one. Without this
        // `app.pinching` stayed true and every block on the page went on
        // refusing to navigate — the shape of the stale-flag bug
        // `_selectCancel` was written for, which is where a cancelled touch
        // comes from in the first place.
        _endOrRebasePinch();
        _endHoldToErase();
        _gestureErase = false;
        _noteEraser(null);
        _cancelWetStroke();
      },
      child: canvas,
    );
  }

  /// **A page dragged out of the navigator and onto this one becomes a
  /// window onto it.**
  ///
  /// The owner: *"If i drag and drop a page from the page list onto the
  /// currently active page, it should create a page window (and right
  /// clicking this should provide the option to change this to a page
  /// link)"*. Insert ▸ Page window already made one, through a dialog that
  /// asks you to find the page in a list — while the page is right there in
  /// the navigator, and dragging it was doing nothing at all.
  ///
  /// OUTSIDE the file DropTarget, which is a different kind of drag
  /// entirely: that one is the operating system's, this one never leaves
  /// Flutter.
  Widget _pageDropTarget(BuildContext context, Widget beneath) {
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          app.node(d.data)?.kind == NodeKind.page && d.data != app.pageId,
      onMove: (_) {
        if (!_pageDragOver) setState(() => _pageDragOver = true);
      },
      onLeave: (_) => setState(() => _pageDragOver = false),
      onAcceptWithDetails: (d) async {
        setState(() => _pageDragOver = false);
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        // `d.offset` is the top-left of the feedback, and the navigator's
        // drag chips are built with `pointerDragAnchorStrategy` — so it is
        // the pointer, and the window lands under the cursor rather than
        // up and to the left of it.
        final at = controller.screenToPage(box.globalToLocal(d.offset));
        // A page with a passcode asks for it before a window shows it — the
        // drag that made one was a way to read a locked page (bug 33).
        if (!await confirmWindowOnto(context, app, d.data) || !mounted) return;
        app.pushUndo();
        final b = app.addBlock(Block(
          type: BlockType.embed,
          x: at.dx,
          y: at.dy,
          w: 380,
          content: PortalRef.contentFor(d.data),
        ));
        app.select(b.id);
      },
      builder: (ctx, cand, rej) => beneath,
    );
  }

  /// Drag-and-drop (MEDIA-1): files dropped anywhere on the page land where
  /// they were dropped. Wraps the whole canvas so the drop target matches
  /// what the user sees, and highlights only while a drag is over it.
  Widget _fileDropTarget(BuildContext context, Widget canvas) {
    return DropTarget(
      onDragEntered: (_) => setState(() => _dragOver = true),
      onDragExited: (_) => setState(() => _dragOver = false),
      onDragDone: (details) async {
        setState(() => _dragOver = false);
        // `details.localPosition` is ALREADY local to this DropTarget —
        // desktop_drop calls globalToLocal itself. Converting a second time
        // subtracted the canvas's global origin (navigator width, command-bar
        // height) again, so every dropped file landed up and to the left of
        // the cursor. That was survivable while a drop made a floating block;
        // it is not, now that the drop point decides which text box you are
        // dropping INTO.
        final at = controller.screenToPage(details.localPosition);
        final dark = Theme.of(context).brightness == Brightness.dark;
        final key = app.openKey;
        final n = await dropFilesOntoCanvas(
            app, [for (final f in details.files) f.path], at,
            dark: dark);
        // Another page by now: what was read was not placed, and a toast about
        // this page would be about the wrong one.
        if (!context.mounted || !app.stillOpen(key)) return;
        // **A drop that lands nothing says so.** It used to be silent, which
        // is indistinguishable from the app not having noticed the drop at
        // all — and the commonest cause is a FOLDER, which nothing anywhere
        // told the person was not accepted.
        final messenger = ScaffoldMessenger.of(context);
        if (n > 0) {
          messenger.showToast(
              SnackBar(content: Text(L.of(context).dropAdded(n))));
        } else {
          final droppedFolder = details.files.any(
              (f) => Directory(f.path).existsSync());
          messenger.showToast(SnackBar(
            content: Text(droppedFolder
                ? L.of(context).dropNoFolders
                : L.of(context).dropFailed),
          ));
        }
      },
      child: Stack(children: [
        canvas,
        // **The eyedropper.** While it is armed, one transparent sheet sits
        // over the whole page and takes the next click — so nothing else on
        // the page has to know the mode exists, and nothing can be drawn on,
        // dragged or opened by the click that was meant to pick a colour.
        //
        // Outside `app.canvasKey`, deliberately: that is the boundary the
        // pixels are read back from, and a sheet inside it would be sampling
        // itself.
        if (app.pickingInkColor)
          Positioned.fill(
            child: MouseRegion(
              cursor: SystemMouseCursors.precise,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => _pickColourAt(e.position),
              ),
            ),
          ),
        // The same wash the file drop uses, so a drag that will land
        // something looks the same whatever is being dragged.
        if (_pageDragOver)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: .06),
              ),
            ),
          ),
        if (_dragOver)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: .06),
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: OnoteRadius.lgAll,
                      border: Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 1.5),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: Text(L.of(context).dropToAdd),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _buildCanvas(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surfaces = theme.surfaces;
    final outline = theme.colorScheme.outline;
    // Page size is content-driven (this bounds scrolling — constrained
    // horizontal at normal zoom). The backdrop is drawn the same colour as the
    // page (seamless — no "page floating on canvas"), and clicks anywhere in
    // the viewport create content, so zooming out lets you place a box out in
    // the margin; if you don't, the page reconstrains to content next frame.
    final ext = app.contentExtent();
    final pw =
        math.max(app.pageProps.pageWidth, ext.right + AppState.pageGrowMargin);
    final ph = math.max(
        AppState.defaultPageHeight, ext.bottom + AppState.pageGrowMargin);
    final pageSize = Size(pw, ph);
    controller.pageSize = pageSize;

    Widget canvas = LayoutBuilder(builder: (context, constraints) {
      controller.viewport = Size(constraints.maxWidth, constraints.maxHeight);
      // Asked for when something needs it rather than measured now: layout
      // knows the SIZE of the viewport, but where it lands on screen is not
      // settled until this frame is painted. See
      // `CanvasController.revealGlobalRect`.
      controller.viewportOrigin = () {
        final box = context.findRenderObject() as RenderBox?;
        return box != null && box.hasSize ? box.localToGlobal(Offset.zero) : null;
      };
      return AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
        // Visible page-space rect (padded) for culling (CANVAS-9). Computed
        // INSIDE the AnimatedBuilder: the transform changes without a full
        // rebuild (viewport assignment above, per-page view restore, pans), and
        // a culling list captured outside would go stale — the "page is blank
        // until I scroll" bug, where the first frame culled everything against
        // an uninitialised viewport and nothing invalidated the list.
        final visible = Rect.fromPoints(
          controller.screenToPage(Offset.zero),
          controller.screenToPage(
              Offset(controller.viewport.width, controller.viewport.height)),
        ).inflate(200);
        final inkBlocks = app.blocks.where((b) => b.type == BlockType.ink);
        // Ink a drag is carrying is painted apart, shifted by the drag at
        // paint time (see [AppState.dragOffset]): its coordinates are not
        // rewritten per sample, so its outlines are not solved again either.
        final visibleStrokes = <Stroke>[];
        final movingStrokes = <Stroke>[];
        for (final b in inkBlocks) {
          // Never cull the selected/editing block (CANVAS-9), so a selected
          // ink block off-screen still paints under its selection rect.
          if (app.selectedIds.contains(b.id) ||
              app.editingBlockId == b.id ||
              visible.overlaps(_cullRect(b))) {
            (app.movesWithDrag(b) ? movingStrokes : visibleStrokes)
                .addAll(_strokesOf(b));
          }
        }
        // **Round everything selected while a drawing tool is in hand, not
        // only the handwriting.** A block's own chrome is suppressed under an
        // ink tool (see `BlockView`), so this dashed box is then the only mark
        // on the page saying what a drag inside it will pick up — and a grab
        // region nothing draws is a trap. See [_selectionTakes].
        final selectedInkRects = inkSelectionBox([
          for (final b in app.blocks)
            if (app.selectedIds.contains(b.id) &&
                (b.type == BlockType.ink || _inkTool))
              _blockRect(b),
        ]);
        // A drawing that has been turned is framed in its own terms.
        OrientedFrame? selectedInkFrame;
        if (app.selectedIds.isNotEmpty && !_inkTool) {
          final sel = [
            for (final b in app.blocks)
              if (app.selectedIds.contains(b.id)) b,
          ];
          if (sel.every((b) => b.type == BlockType.ink)) {
            final o = OrientedFrame.of(app, sel);
            if (o.angle != 0) selectedInkFrame = o;
          }
        }
        return RepaintBoundary(
          key: app.canvasKey,
          child: ClipRect(
            child: Stack(
              children: [
                // Backdrop + page surface + page background pattern
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PagePainter(
                      controller: controller,
                      pageSize: pageSize,
                      background: app.pageProps.background,
                      gridSize: app.gridSize,
                      dark: dark,
                      surfaces: surfaces,
                      outline: outline,
                      sheet: app.pageProps.isPaged
                          ? Size(app.pageProps.paper.width,
                              app.pageProps.paper.height)
                          : null,
                      sheets: app.sheetCount,
                    ),
                  ),
                ),
                // Page space. `Positioned(left/top only)` gives loose
                // constraints so the inner Stack can be sized to the FULL page
                // (not the viewport). This is essential for hit-testing: a Stack
                // sized to the viewport refuses pointer events on children below
                // the fold, so clicks on a tall text box's lower half used to
                // fall through and create a new box (the reported bug).
                Positioned(
                  left: 0,
                  top: 0,
                  child: Transform(
                    transform: controller.matrix,
                    child: SizedBox(
                      width: pageSize.width,
                      height: pageSize.height,
                      child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // In-page title band (OneNote-style)
                        Positioned(
                          left: AppState.pageLeftMargin,
                          top: 20,
                          child: IgnorePointer(
                            ignoring: _inkTool,
                            // **Claims its pointers, the way a block does.**
                            // Without this the canvas also saw the click and
                            // did what a click on empty page does — reported
                            // as *"clicking on the title creates a text box
                            // on the page"*, with the caret landing in the
                            // title and then leaving for the box that had
                            // just appeared underneath it.
                            child: Listener(
                              onPointerDown: (e) =>
                                  app.claimedPointers.add(e.pointer),
                              child: PageTitleView(
                                key: ValueKey('title-${app.pageId}'),
                                app: app,
                                width: pageSize.width -
                                    AppState.pageLeftMargin * 2,
                              ),
                            ),
                          ),
                        ),
                        // Painted in z order (review fix: z was stored but
                        // insertion order used to win) — except that the
                        // SELECTION outranks z. Hit-testing follows paint
                        // order, so a selected box whose end runs under a
                        // neighbour could not be resized or have its text
                        // reached where they overlap: the neighbour's opaque
                        // body swallowed the click. The box the user chose is
                        // the box the mouse should mean, so it paints (and
                        // therefore hit-tests) above everything while
                        // selected, and drops back into place on deselect.
                        ..._withFlowLayer(context, visible, [
                          for (final b in ([
                          ...app.blocks.where((b) =>
                              b.type != BlockType.ink &&
                              b.type != BlockType.connector &&
                              (visible.overlaps(_cullRect(b)) ||
                                  app.selectedIds.contains(b.id) ||
                                  app.editingBlockId == b.id))
                        ]..sort((a, b) {
                            // Not a filled frame, which would hide what is
                            // in it, nor a line with points on it.
                            int lift(Block x) => (app.selectedIds.contains(x.id) ||
                                        app.editingBlockId == x.id) &&
                                    lineRole(x) != 'axis' &&
                                    !(isFrame(x) &&
                                        FlowLook.of(x).fill != null)
                                ? 1
                                : 0;
                            final byLift = lift(a) - lift(b);
                            return byLift != 0 ? byLift : a.z.compareTo(b.z);
                          })))
                          BlockView(
                            key: ValueKey('${b.id}#${app.docRevision}'),
                            block: b,
                            app: app,
                            controller: controller,
                          ),
                        ]),
                        // **Handwriting on top, and this layer is last
                        // for that reason alone.**
                        //
                        // Reported: *"I can't reliably write over
                        // imported images/PDFs. They should stay fixed
                        // while drawing, with handwriting appearing above
                        // them."*
                        //
                        // The first half was already true — blocks are
                        // inert while an ink tool is held, so the picture
                        // does stay put. The second half was not, and the
                        // cause was paint order: this was the FIRST child
                        // of the stack, so every block painted over it.
                        //
                        // Invisible for text boxes, which are
                        // transparent, and total for anything opaque: a
                        // picture or a PDF page swallowed the ink
                        // completely, so writing on a photo looked like
                        // the pen had simply not worked.
                        //
                        // Above everything rather than only above
                        // pictures — that is what a pen on paper does,
                        // what OneNote does, and one rule rather than a
                        // z-order negotiation between kinds of content.
                        Positioned(
                          left: 0,
                          top: 0,
                          child: IgnorePointer(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                size: Size.zero,
                                painter: InkPainter(visibleStrokes,
                                    wet: _wet,
                                    moving: movingStrokes,
                                    movingOffset: app.dragOffset,
                                    // Per-point repaint without widget rebuild,
                                    // for wet ink and for a drag alike.
                                    repaint: Listenable.merge(
                                        [_wetTick, app.dragOffset]),
                                    // Theme default for "auto" strokes: dark
                                    // ink on light pages, light ink on dark.
                                    autoColor: context.surfaces.textStrong,
                                    // …except where the page is not what is
                                    // underneath. See [InkPainter.overDocument].
                                    documentRects: app.documentRects,
                                    overDocument: OnoteColors.inkOnDocument),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    ),
                  ),
                ),
                // Alignment grid — only visible while dragging a block
                // effectiveSnap, not snapToGrid: holding Ctrl mid-drag pulls
                // the block out of the grid, and the grid must stop being
                // drawn at the same moment or the overlay is telling the user
                // something that is no longer true.
                //
                // Keyed, as is everything over it that comes and goes or can be
                // in the middle of a drag: without, this one arriving moved the
                // rest along by one, and the handle being dragged was thrown
                // away under the pointer. The first try stuck.
                if (app.draggingBlock && app.effectiveSnap)
                  Positioned.fill(
                    key: const ValueKey('drag-grid'),
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _DragGridPainter(
                          controller: controller,
                          gridSize: app.gridSize,
                          dark: dark,
                          surfaces: surfaces,
                        ),
                      ),
                    ),
                  ),
                // Alignment guides (CANVAS-7), above the grid so they read as
                // the stronger signal while dragging.
                // Always present, and repainted from the guides' own notifier:
                // their ends follow the dragged box, so they change per sample.
                Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _AlignGuidePainter(
                          controller: controller,
                          guides: app.alignGuideList,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                // Other people's carets and pointers on a server notebook
                // (style guide §7m), over the page and under the marquee.
                Positioned.fill(
                  child: PresenceLayer(app: app, controller: controller),
                ),
                // Marquee + selected-ink outlines (screen-space overlay)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: OverlayPainter(
                        controller: controller,
                        marquee: _mode == _DragMode.marquee
                            ? Rect.fromPoints(_marqueeStartPage, _marqueeEndPage)
                            : null,
                        inkSelections: selectedInkRects,
                        inkFrame: selectedInkFrame,
                        inkShift: app.dragOffset,
                        // **A COPY, and that is the whole of the fix.** The
                        // loop is built up point by point in one list, and a
                        // painter handed that list compares it with itself in
                        // `shouldRepaint` — same instance, same length, so
                        // nothing had changed and nothing repainted. The loop
                        // only appeared when the gesture ended and something
                        // else rebuilt the canvas. Reported: *"the lasso works
                        // however doesnt show the outline as it gets drawn."*
                        lasso: _lasso == null ? null : List.of(_lasso!),
                        space: _space == null
                            ? null
                            : (
                                from: _space!.origin,
                                to: _space!.edge,
                                vertical: _space!.vertical,
                              ),
                        eraserAt: _eraserAt,
                        color: Theme.of(context).colorScheme.primary,
                        halo: context.surfaces.canvas,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  key: const ValueKey('page-scroll-bars'),
                  child: PageScrollBars(
                      controller: controller,
                      onClaim: app.claimedPointers.add),
                ),
                if (!_inkTool)
                  Positioned.fill(
                    key: const ValueKey('gate-ends'),
                    child: GateEnds(app: app, controller: controller),
                  ),
                // A flowchart's frame, corners and + buttons.
                if (!_inkTool)
                  Positioned.fill(
                    key: const ValueKey('flow-handles'),
                    child: FlowHandles(app: app, controller: controller),
                  ),
                Positioned.fill(
                    key: const ValueKey('diagram-walk'),
                    child: DiagramWalkView(app: app, controller: controller)),
                Positioned.fill(
                    key: const ValueKey('logic-play'),
                    child: LogicPlayView(app: app, controller: controller)),
                // Over a shape's handles, as a list it opens falls across them,
                // and under a drawing's, whose turning handle can sit on it.
                ..._selectionActions(context),
                if (!_inkTool)
                  Positioned.fill(
                      key: const ValueKey('look-strips'),
                      child: LookStrips(app: app, controller: controller)),
                // Handles on a selection of drawings (#52): shown while the
                // lasso or the select tool is in hand, never over the pen.
                if (!_inkTool && _mode == _DragMode.none && !app.draggingBlock)
                  Positioned.fill(
                    key: const ValueKey('ink-handles'),
                    child: InkSelectionHandles(
                      app: app,
                      controller: controller,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
              ],
            ),
          ),
        );
        },
      );
    });

    // A stroke's owner is only meaningful while an ink tool is in hand; a
    // tool change mid-stroke must not leave a stale one behind (#74).
    if (!_inkTool || _lassoTool) _inkPointer = null;
    if (_spaceTool) {
      canvas = _gapPointers(canvas);
    } else if (_lassoTool) {
      canvas = _lassoPointers(canvas);
    } else if (_inkTool) {
      canvas = _inkPointers(canvas);
    } else {
      canvas = Listener(
        onPointerDown: _selectDown,
        onPointerMove: _selectMove,
        onPointerUp: _selectUp,
        onPointerCancel: _selectCancel,
        behavior: HitTestBehavior.translucent,
        child: canvas,
      );
    }

    // Always the same Stack, so the page under it keeps its state when the
    // layer comes and goes; `passthrough` keeps the page's own constraints.
    canvas = Stack(fit: StackFit.passthrough, children: [
      canvas,
      if (_spacePanArmed) Positioned.fill(child: _spacePanLayer()),
    ]);

    canvas = _pageDropTarget(context, canvas);

    canvas = _fileDropTarget(context, canvas);

    return Listener(
      onPointerSignal: _onScroll,
      // Hover is how a pen announces its approach; see _stylusProximity.
      onPointerHover: (e) {
        _stylusProximity(e);
        _noteEraser(e.localPosition);
      },
      // **Trackpad pan/pinch, claim-checked exactly like a mouse drag.**
      //
      // Reported: scrolling and zooming inside a graph moved the PAGE
      // underneath it too. Wheel notches already went "through the
      // resolver" (see [_onScroll]) and a mouse drag already goes through
      // `claimedPointers` (see `_selectDown`) — but a trackpad's two-finger
      // pan and pinch arrive as a THIRD event family entirely
      // (`PointerPanZoomStartEvent`/`UpdateEvent`), which is dispatched to
      // every `Listener` along the hit-test chain like an ordinary pointer
      // event, not funnelled through a single shared resolver the way a
      // discrete wheel notch is. This handler had never checked
      // `claimedPointers` at all, so a graph could claim the pointer on
      // its OWN `onPointerPanZoomStart` — it does, now — and this would
      // still pan the page underneath it on every update regardless.
      //
      // The claim is latched for the whole gesture, not re-checked per
      // update: `claimedPointers` is emptied by `_selectDown` reacting to
      // the SAME pointer going down elsewhere (a lasso, ink, a block
      // drag), which a trackpad pan never triggers, so checking it fresh
      // on every `onPointerPanZoomUpdate` would silently start panning the
      // page mid-gesture the instant something unrelated cleared the set.
      onPointerPanZoomStart: (e) {
        _pzBaseScale = controller.scale;
        _pinch.start();
        _panZoomClaimedBy = app.claimedPointers.contains(e.pointer)
            ? e.pointer
            : null;
      },
      onPointerPanZoomUpdate: (e) {
        if (_panZoomClaimedBy == e.pointer) return;
        // Absolute, from the gesture's own start — see [_pzBaseScale].
        //
        // **`scale == 1.0` is applied like any other value**, which the
        // relative form could not do: there it meant "a factor of one, so
        // nothing to do", and skipping it was right. Here it means "back to
        // the zoom this gesture began at" — the last sample of a pinch that
        // returns to where it started is exactly 1.0, and skipping it left
        // the page one sample short of home.
        final (:by, :pan) = _pinch.read(e);
        if (by != null) {
          controller.zoomTo(e.localPosition, _pzBaseScale * e.scale);
        } else if (pan != Offset.zero) {
          controller.panBy(pan);
        }
        setState(() {});
      },
      onPointerPanZoomEnd: (e) {
        if (_panZoomClaimedBy == e.pointer) _panZoomClaimedBy = null;
      },
      child: MouseRegion(
        // The ring goes with the pointer that owns it. A `Listener` has no
        // exit event; the region that sets the cursor is the one that knows
        // when the pointer has left.
        onEnter: (e) => controller.pointer = e.localPosition,
        onHover: (e) {
          controller.pointer = e.localPosition;
          // Where other people see this person's pointer (§7m).
          app.notePointer(controller.screenToPage(e.localPosition));
        },
        onExit: (_) {
          controller.pointer = null;
          _noteEraser(null);
        },
        cursor: switch (app.tool) {
          // The button held means erase, whatever tool is selected.
          _ when _penErasing => SystemMouseCursors.cell,
          Tool.text => SystemMouseCursors.text,
          Tool.pen || Tool.highlighter => SystemMouseCursors.precise,
          Tool.eraser => SystemMouseCursors.cell,
          Tool.lasso => SystemMouseCursors.precise,
          Tool.space => SystemMouseCursors.precise,
          _ => MouseCursor.defer,
        },
        child: canvas,
      ),
    );
  }
}

/// The page surface. At normal zoom the page fills the whole viewport so it
/// reads as one continuous page (no "page floating on a desk"). Only when
/// zoomed out (<85%) does it draw as a bounded sheet on a backdrop, revealing
/// that it's a page you can treat as a canvas.
class _PagePainter extends CustomPainter {
  _PagePainter({
    required this.controller,
    required this.pageSize,
    required this.background,
    required this.gridSize,
    required this.dark,
    required this.surfaces,
    required this.outline,
    this.sheet,
    this.sheets = 1,
  });
  final CanvasController controller;
  final Size pageSize;
  final String background;
  final double gridSize;
  final bool dark;
  final OnoteSurfaces surfaces;
  final Color outline;

  /// The paper, when this page is in paged mode. Null on open canvas.
  final Size? sheet;

  /// How many sheets of it the content occupies.
  final int sheets;

  @override
  void paint(Canvas canvas, Size size) {
    final pageColor = surfaces.canvas;
    final paper = sheet;
    if (paper != null) {
      // A SHEET has edges, and edges are the whole point of page mode: the
      // desk around it is darker so the paper reads as an object you could
      // pick up, and where one sheet ends the next begins. Canvas mode paints
      // the viewport all one colour precisely because it has no edges.
      canvas.drawRect(Offset.zero & size,
          Paint()..color = surfaces.border);
      final topLeft = controller.pageToScreen(Offset.zero);
      final w = paper.width * controller.scale;
      final h = paper.height * controller.scale;
      final shadow = Paint()
        ..color = Colors.black.withValues(alpha: dark ? .35 : .12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      for (var i = 0; i < sheets; i++) {
        final r = Rect.fromLTWH(topLeft.dx, topLeft.dy + h * i, w, h);
        // Skip sheets that are nowhere near the viewport: a fifty-page essay
        // must not cost fifty shadow blurs a frame.
        if (r.bottom < -h || r.top > size.height + h) continue;
        canvas.drawRect(r.deflate(1).shift(const Offset(0, 2)), shadow);
        canvas.drawRect(r, Paint()..color = pageColor);
      }
      _paintPattern(canvas, size);
      // The break between sheets, drawn last so it sits over the pattern.
      final edge = Paint()
        ..color = outline
        ..strokeWidth = 1;
      for (var i = 1; i < sheets; i++) {
        final y = topLeft.dy + h * i;
        if (y < 0 || y > size.height) continue;
        canvas.drawLine(Offset(topLeft.dx, y), Offset(topLeft.dx + w, y), edge);
      }
      return;
    }
    // Seamless: the whole viewport is the page colour — one consistent
    // surface at every zoom (the backdrop and page are the same thing).
    canvas.drawRect(Offset.zero & size, Paint()..color = pageColor);
    _paintPattern(canvas, size);
  }

  void _paintPattern(Canvas canvas, Size size) {

    // Background pattern (blank = nothing). Drawn across the visible area but
    // starting below the title band and aligned to the content top, so the
    // lines don't run over the title and match the writing spacing.
    if (background == 'blank') return;
    final step = gridSize * controller.scale;
    if (step < 6) return;
    final originY = controller.pageToScreen(
        const Offset(0, AppState.contentTop)).dy;
    final right = size.width, bottom = size.height;
    final paint = Paint()
      ..color = surfaces.border
      ..strokeWidth = 1;
    switch (background) {
      case 'grid':
        final ox = controller.offset.dx % step;
        for (var x = ox; x <= right; x += step) {
          canvas.drawLine(Offset(x, originY), Offset(x, bottom), paint);
        }
        for (var y = originY; y <= bottom; y += step) {
          canvas.drawLine(Offset(0, y), Offset(right, y), paint);
        }
      case 'ruled':
        for (var y = originY; y <= bottom; y += step) {
          canvas.drawLine(Offset(0, y), Offset(right, y), paint);
        }
      case 'dotted':
        final dot = Paint()..color = paint.color;
        final ox = controller.offset.dx % step;
        for (var x = ox; x <= right; x += step) {
          for (var y = originY; y <= bottom; y += step) {
            canvas.drawCircle(Offset(x, y), 1.2, dot);
          }
        }
    }
  }

  @override
  bool shouldRepaint(covariant _PagePainter old) =>
      old.background != background ||
      old.dark != dark ||
      old.surfaces != surfaces ||
      old.outline != outline ||
      old.sheet != sheet ||
      old.sheets != sheets ||
      old.pageSize != pageSize ||
      old.controller.scale != controller.scale ||
      old.controller.offset != controller.offset;
}

/// Faint alignment grid shown only while a block is being dragged.
class _DragGridPainter extends CustomPainter {
  _DragGridPainter(
      {required this.controller,
      required this.gridSize,
      required this.dark,
      required this.surfaces});
  final CanvasController controller;
  final double gridSize;
  final bool dark;
  final OnoteSurfaces surfaces;

  @override
  void paint(Canvas canvas, Size size) {
    final step = gridSize * controller.scale;
    if (step < 6) return;
    final paint = Paint()
      ..color = surfaces.border
          .withValues(alpha: .7)
      ..strokeWidth = 1;
    final ox = controller.offset.dx % step;
    final oy = controller.offset.dy % step;
    for (var x = ox; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = oy; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DragGridPainter old) =>
      old.controller.scale != controller.scale ||
      old.controller.offset != controller.offset ||
      old.dark != dark || old.surfaces != surfaces;
}

/// Marquee rectangle + dashed outlines for selected ink blocks.
///
/// Public only so a test can read [debugPaints]: whether the loop somebody is
/// drawing appears under their pointer is not a thing a widget test can see,
/// and counting repaints is.
class OverlayPainter extends CustomPainter {
  OverlayPainter({
    required this.controller,
    required this.marquee,
    required this.inkSelections,
    this.inkFrame,
    required this.lasso,
    this.space,
    required this.color,
    required this.halo,
    required this.eraserAt,
    this.inkShift,
  }) : super(repaint: Listenable.merge([eraserAt, inkShift]));

  /// How many times an overlay has painted, for the test that proves the lasso
  /// is drawn as it is drawn rather than at the end. See CONTRIBUTING: count
  /// the work, never the clock.
  @visibleForTesting
  static int debugPaints = 0;
  final CanvasController controller;
  final Rect? marquee;
  final List<Rect> inkSelections;
  final OrientedFrame? inkFrame;
  final List<Offset>? lasso;

  /// The Space tool's drag: where the line was put down, where it has been
  /// dragged to, and which way it runs (null until it is far enough to tell).
  final ({Offset from, Offset to, bool? vertical})? space;
  final Color color;

  /// Drawn under the outline so it reads on any background. The page's own
  /// colour, so it is white on a light page and near-black on a dark one.
  final Color halo;

  /// **Where the eraser is, in screen space, while it can rub something out.**
  ///
  /// A notifier rather than a value, and handed to `super.repaint`, because it
  /// changes once per pointer sample: a `setState` at that rate would rebuild
  /// the canvas a hundred times a second to move a circle. Same trick the wet
  /// stroke uses.
  final ValueNotifier<Offset?> eraserAt;

  /// How far a drag has carried the selection so far (page space). The dashed
  /// box follows it at paint time, as the ink inside it does.
  final ValueListenable<Offset>? inkShift;

  @override
  void paint(Canvas canvas, Size size) {
    debugPaints++;
    final rub = eraserAt.value;
    if (rub != null) {
      // Faint, and a ring rather than a disc: it has to say where the edge is
      // without hiding the ink it is about to take. The radius does not scale
      // with zoom because the eraser does not either — `_eraseAt` divides by
      // the scale, which is the same thing said the other way round.
      canvas.drawCircle(
          rub,
          kEraserRadius,
          Paint()
            ..style = PaintingStyle.fill
            ..color = color.withValues(alpha: .07));
      canvas.drawCircle(
          rub,
          kEraserRadius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = halo.withValues(alpha: .8));
      canvas.drawCircle(
          rub,
          kEraserRadius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = color.withValues(alpha: .75));
    }
    final lassoPts = lasso;
    if (lassoPts != null && lassoPts.length > 1) {
      final path = Path()
        ..moveTo(
            controller.pageToScreen(lassoPts.first).dx,
            controller.pageToScreen(lassoPts.first).dy);
      for (final pt in lassoPts.skip(1)) {
        final sp = controller.pageToScreen(pt);
        path.lineTo(sp.dx, sp.dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: .10));
      // **Two strokes, not one.** Reported as *"the lasso outline is mostly
      // invisible while drawing it"*: a single 1.5px line at 70% of the accent
      // colour disappears against handwriting, against an imported image, and
      // against a dark page — which is to say against most of what anybody
      // lassoes.
      //
      // A wider contrasting halo underneath fixes that for every background at
      // once, and is what every other selection outline in every other tool
      // does. The halo is drawn from the canvas colour rather than plain white
      // so it stays right in dark mode.
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeJoin = StrokeJoin.round
            ..color = halo.withValues(alpha: .85));
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeJoin = StrokeJoin.round
            ..color = color);
    }
    final gap = space;
    if (gap != null) _paintSpace(canvas, size, gap);
    if (marquee != null) {
      final r = Rect.fromPoints(controller.pageToScreen(marquee!.topLeft),
          controller.pageToScreen(marquee!.bottomRight));
      canvas.drawRect(r, Paint()..color = color.withValues(alpha: .08));
      canvas.drawRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = color.withValues(alpha: .6));
    }
    final shift = inkShift?.value ?? Offset.zero;
    final turned = inkFrame;
    if (turned != null) {
      final centre = controller.pageToScreen(turned.centre + shift);
      final hw = turned.w * controller.scale / 2 + kSelectionOutline,
          hh = turned.h * controller.scale / 2 + kSelectionOutline;
      final ca = math.cos(turned.angle), sa = math.sin(turned.angle);
      Offset at(double x, double y) =>
          centre + Offset(x * ca - y * sa, x * sa + y * ca);
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = color;
      final q = [at(-hw, -hh), at(hw, -hh), at(hw, hh), at(-hw, hh)];
      for (var i = 0; i < 4; i++) {
        _dashedLine(canvas, q[i], q[(i + 1) % 4], p);
      }
    } else {
    for (final selected in inkSelections) {
      final pr = selected.shift(shift);
      final r = Rect.fromPoints(controller.pageToScreen(pr.topLeft),
              controller.pageToScreen(pr.bottomRight))
          .inflate(kSelectionOutline);
      _dashedRect(canvas, r, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = color);
    }
    }
  }

  /// Two dashed lines, the one put down and the one dragged to, with the room
  /// between them tinted. Before the drag has a direction there is just the
  /// one point, so nothing is drawn.
  void _paintSpace(Canvas canvas, Size size,
      ({Offset from, Offset to, bool? vertical}) gap) {
    final vertical = gap.vertical;
    if (vertical == null) return;
    final a = controller.pageToScreen(gap.from);
    final b = controller.pageToScreen(gap.to);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    if (vertical) {
      canvas.drawRect(Rect.fromLTRB(0, math.min(a.dy, b.dy), size.width, math.max(a.dy, b.dy)),
          Paint()..color = color.withValues(alpha: .08));
      _dashedLine(canvas, Offset(0, a.dy), Offset(size.width, a.dy), line);
      _dashedLine(canvas, Offset(0, b.dy), Offset(size.width, b.dy), line);
    } else {
      canvas.drawRect(Rect.fromLTRB(math.min(a.dx, b.dx), 0, math.max(a.dx, b.dx), size.height),
          Paint()..color = color.withValues(alpha: .08));
      _dashedLine(canvas, Offset(a.dx, 0), Offset(a.dx, size.height), line);
      _dashedLine(canvas, Offset(b.dx, 0), Offset(b.dx, size.height), line);
    }
  }

  void _dashedLine(Canvas canvas, Offset a, Offset b, Paint p) {
    const dash = 6.0, gap = 4.0;
    final total = (b - a).distance;
    if (total == 0) return;
    final dir = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      final e = math.min(d + dash, total);
      canvas.drawLine(a + dir * d, a + dir * e, p);
      d = e + gap;
    }
  }

  void _dashedRect(Canvas canvas, Rect r, Paint p) {
    _dashedLine(canvas, r.topLeft, r.topRight, p);
    _dashedLine(canvas, r.topRight, r.bottomRight, p);
    _dashedLine(canvas, r.bottomRight, r.bottomLeft, p);
    _dashedLine(canvas, r.bottomLeft, r.topLeft, p);
  }

  @override
  bool shouldRepaint(covariant OverlayPainter old) =>
      old.eraserAt != eraserAt ||
      old.marquee != marquee ||
      !listEquals(old.inkSelections, inkSelections) ||
      old.inkFrame != inkFrame ||
      old.lasso != lasso ||
      old.space != space ||
      (lasso?.length ?? 0) != (old.lasso?.length ?? 0) ||
      old.controller.offset != controller.offset ||
      old.controller.scale != controller.scale;
}

/// Draws the alignment guides while a block is being dragged.
///
/// Screen-space, one physical pixel wide at any zoom: a guide scaled with the
/// page becomes a fat bar zoomed in and invisible zoomed out, when what it
/// needs to be is a hairline that says "these edges match".
class _AlignGuidePainter extends CustomPainter {
  _AlignGuidePainter({
    required this.controller,
    required this.guides,
    required this.color,
  }) : super(repaint: Listenable.merge([controller, guides]));

  final CanvasController controller;
  final ValueListenable<List<AlignGuide>> guides;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .85)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (final g in guides.value) {
      final a = controller.pageToScreen(
          g.vertical ? Offset(g.position, g.from) : Offset(g.from, g.position));
      final b = controller.pageToScreen(
          g.vertical ? Offset(g.position, g.to) : Offset(g.to, g.position));
      // Extend a little past both blocks so the line clearly spans them.
      const overhang = 10.0;
      final dir = g.vertical ? const Offset(0, 1) : const Offset(1, 0);
      canvas.drawLine(a - dir * overhang, b + dir * overhang, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AlignGuidePainter old) =>
      old.guides != guides || old.color != color;
}
