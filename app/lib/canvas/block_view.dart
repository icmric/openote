import 'dart:math' as math;
import '../ui/touch_long_press.dart';
import '../editor/chart_block_view.dart';
import '../state/chart_ops.dart';
import '../ui/diagram_from.dart' show changeChartKind;
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kMiddleMouseButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/pen_buttons.dart';
import '../core/pointer_claims.dart';
import '../l10n/l10n.dart';
import '../editor/board_block_view.dart';
import '../editor/code_block_view.dart';
import '../editor/file_block_view.dart';
import '../editor/flashcard_block_view.dart';
import '../editor/graph_block_view.dart';
import '../editor/substitute_block_view.dart';
import '../editor/image_block_view.dart';
import '../editor/math_block_view.dart';
import '../editor/table_block_view.dart';
import '../editor/text_block_view.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/ray_measures.dart' show drawnRound;
import '../state/app_state.dart';
import '../state/number_line_ops.dart';
import '../theme/onote_theme.dart';
import '../theme/section_palette.dart' show sectionColorIn;
import '../theme/tokens.dart';
import '../ui/color_picker.dart';
import '../ui/context_menus.dart';
import '../ui/hand_in_edit_dialog.dart';
import '../ui/marking_panel.dart' show PageMark;
import '../ui/protect_dialog.dart' show confirmWindowOnto;
import 'canvas_controller.dart';
import 'flow_handles.dart' show flowFreeHeld;
import 'flow_view.dart';
import 'portal_view.dart';
import 'resize_handle.dart';
import '../ui/keyboard_map.dart' show keysIn;

/// Selection chrome + move/resize for one block; dispatches content by type.
/// Interaction (F-4 fix): single tap on text/code/math enters editing
/// directly (OneNote behavior); drag moves (all selected move together);
/// shift-click adds to the selection.
class BlockView extends StatefulWidget {
  const BlockView({
    super.key,
    required this.block,
    required this.app,
    required this.controller,
  });
  final Block block;
  final AppState app;
  final CanvasController controller;

  @override
  State<BlockView> createState() => _BlockViewState();
}

/// Where an auto-width text box must stop growing, in page units — a little
/// short of the viewport's right edge — or null when the ordinary growth
/// clamp ([TextBlockView.maxAutoW]) is reached first and the edge never
/// comes into it.
///
/// Floored at [TextBlockView.minAutoW]: a box created hard against the edge
/// still gets a usable width and pokes past rather than collapsing to a
/// sliver, which is the lesser of the two wrongs.
/// How far short of the viewport edge an auto-width box stops, in page units:
/// 40 screen pixels (clear of the 12 pixel scroll bar) when zoomed out, and
/// never less than the 24 units a box always kept, so zooming in cannot let a
/// box run closer to the edge than it used to.
double autoWidthBuffer(double scale) => math.max(24, 40 / scale);

double? autoWidthEdgeCap({
  required double blockX,
  required double viewportRightPage,
  double buffer = 24,
}) {
  final room = viewportRightPage - buffer - blockX;
  if (room >= TextBlockView.maxAutoW) return null;
  return room < TextBlockView.minAutoW ? TextBlockView.minAutoW : room;
}

/// Screen-space chrome reserved AROUND the block's content, in page units.
///
/// Reserved rather than overflowed, and that is the whole trick.
/// `RenderBox.hitTest` rejects anything outside a box's own size — `Clip.none`
/// affects painting only — so the old chrome, drawn at negative offsets, was
/// mostly unclickable: of a 10px resize handle at `right: -6` only 4px could be
/// grabbed, and the duplicate/delete buttons at `top: -16` sat on top of the
/// block's own first line of text and stole clicks from it. Padding the render
/// box means every piece of chrome has a non-negative offset and is fully
/// hit-testable, while the content still paints at exactly (b.x, b.y).
const double _kChromePad = 8;

final _onlyAPicture =
    RegExp(r'^\s*!\[[^\]]*\]\(sha256:[0-9a-fA-F]+(?:\s+=\d+x\d+)?\)\s*$');

/// Whether [markdown] is exactly one picture and no other words.
bool pictureOnlyText(String markdown) => _onlyAPicture.hasMatch(markdown);

/// Height of the move bar — the strip above the content that is the ONLY place
/// a drag moves the container. OneNote's model, and the reason for it is that
/// a click-drag inside a text box means "select this text" to everyone who has
/// ever used a text box.
const double _kBarH = 22;

/// The box's corner radius (`xl`), which the bar's top corners share.
const double _kBoxRadius = 12;

/// The bar: filled, and outlined on three sides in the box's frame, its top
/// corners rounded as the box's are. The open bottom runs into the box's
/// sides; its fill covers the box's top edge, so no line parts the two.
class _BarPainter extends CustomPainter {
  _BarPainter({required this.frame, required this.width, required this.fill});
  final Color frame;
  final double width;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const r = _kBoxRadius;
    final body = RRect.fromRectAndCorners(Offset.zero & size,
        topLeft: const Radius.circular(r), topRight: const Radius.circular(r));
    canvas.drawRRect(body, Paint()..color = fill);
    if (frame.a == 0) return;
    // Inside the edge by half the stroke, as `Border.all` draws the box's.
    final h = width / 2;
    final ri = r - h;
    final edge = Path()
      ..moveTo(h, size.height)
      ..lineTo(h, r)
      ..arcToPoint(Offset(r, h), radius: Radius.circular(ri))
      ..lineTo(size.width - r, h)
      ..arcToPoint(Offset(size.width - h, r), radius: Radius.circular(ri))
      ..lineTo(size.width - h, size.height);
    canvas.drawPath(
        edge,
        Paint()
          ..color = frame
          ..style = PaintingStyle.stroke
          ..strokeWidth = width);
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.frame != frame || old.width != width || old.fill != fill;
}

class _BlockViewState extends State<BlockView> {

  bool _hoverBody = false;
  bool _hoverChrome = false;

  /// Over a resize handle, whose outer half lies outside the box.
  bool _hoverHandle = false;

  /// A resize drag is under way: the handles stay while it lasts, wherever
  /// the pointer has gone, or the handle being dragged would vanish (now that
  /// they show on hover, a box nobody chose has nothing else holding them).
  bool _resizing = false;
  bool get _hover => _hoverBody || _hoverChrome || _hoverHandle || _resizing;

  /// **Rebuild for hover only when hover can change what is drawn.**
  ///
  /// `_hover` is read in exactly two places: whether the chrome shows, and the
  /// idle border colour. Both consult `editing` and `selected` FIRST, so while
  /// the box is being edited or is selected, the value of `_hover` cannot
  /// affect a single pixel — and rebuilding anyway costs something real.
  ///
  /// Rebuilding this block rebuilds the text field inside it, which hands
  /// `EditableText` a newly-created `contextMenuBuilder` closure.
  /// `EditableTextState.didUpdateWidget` answers a changed builder by
  /// disposing its whole selection overlay and re-showing the toolbar a frame
  /// later — so an open right-click menu vanishes for a frame. The menu is
  /// drawn in the `Overlay`, above this block, so while it is gone the pointer
  /// falls through to the body's own `MouseRegion`, which enters, rebuilds,
  /// and loses the menu again: *"it will flash rapidly while my mouse is on
  /// it, never ceasing"*.
  ///
  /// That also explains why it depended on where in the menu the pointer was.
  /// Over the part of the menu that overlaps this block the pointer re-enters
  /// and the loop continues; over the part hanging past the block's edge there
  /// is nothing to enter, so it settles.
  void _setHover({bool? body, bool? chrome, bool? handle}) {
    if (body != null) _hoverBody = body;
    if (chrome != null) _hoverChrome = chrome;
    if (handle != null) _hoverHandle = handle;
    if (editing || selected) return;
    setState(() {});
  }
  bool _dragUndoPushed = false;
  bool _resizeUndoPushed = false;

  void _resizeStart(DragStartDetails _) {
    // Another device's change to this block waits for the handle to let go.
    widget.app.setResizing(widget.block.id);
    setState(() => _resizing = true);
  }

  void _resizeEnd([DragEndDetails? _]) {
    _resizeUndoPushed = false;
    widget.app.setResizing(null);
    if (mounted) setState(() => _resizing = false);
  }

  /// Whether the in-progress body drag is allowed to move the block. Editable
  /// blocks say no unless Alt is held — see [_bodyDragStart].
  bool _bodyDragMoves = false;

  /// Text-drag selection state, driven from the raw [Listener] rather than a
  /// gesture recognizer so it never has to win an arena against the field's
  /// own selection gestures.
  Offset? _pressGlobal;
  int? _selectBase;
  bool _textDragging = false;

  /// This gesture is scrolling the page, so the tap it ends with is not a tap
  /// (v1.0.2 bug 8). Flutter's tap slop is 18px and a pan is recognised at 4,
  /// so without this a short finger-scroll over a box also opened the box.
  bool _touchPanning = false;

  /// Whether the press that started this gesture landed on a member of a group
  /// that was not yet held.
  ///
  /// **Latched at pointer-down, because picking the group up is the first
  /// thing the gesture does.** Read live instead, it would be true for the
  /// press and false for every move after it — handing the rest of the drag
  /// to the member's own text selection, which is exactly the gesture the
  /// group was supposed to take.
  bool _pressTookGroup = false;

  /// Whether the press that started this gesture landed on CHROME — the move
  /// bar, a resize handle, or the hit-padding — rather than on the block's own
  /// content.
  ///
  /// The raw [Listener] below wraps the whole stack, chrome included, so
  /// [_pointerMove] fired for a drag of the move bar just as it does for a drag
  /// across the text. On an editable block it took that for "start selecting
  /// text", opened the editor, and left the box in edit mode — so moving a text
  /// box by its bar put a caret in it, which is precisely what the bar exists
  /// to avoid. Resizing did the same thing, for the same reason.
  bool _pressOnChrome = false;

  Block get b => widget.block;
  AppState get app => widget.app;
  bool get selected => app.selectedIds.contains(b.id);
  bool get primary => app.selectedBlockId == b.id;
  bool get editing => app.editingBlockId == b.id;

  /// Is this block's group already the thing being held?
  ///
  /// A selection is closed over groups ([AppState.select]), so one member
  /// being selected means every member is — which is what lets a question
  /// about the group be answered by looking at this block alone.
  bool get _groupHeld => b.groupId != null && selected;

  /// Does the group own the next gesture on this block, rather than the block
  /// itself? True for a member of a group nobody has picked up yet: the first
  /// click selects the group and the first drag moves it, and only once it is
  /// held do this block's own body gestures — selecting its text, panning its
  /// graph — come back. See [_tap].
  bool get _groupTakesGesture => b.groupId != null && !_groupHeld;

  /// A click just opened this box with nothing in it and nothing typed
  /// since — OneNote-style: the caret is live but the box itself stays
  /// invisible (no border, no move bar, no resize handles) until the first
  /// keystroke. See [AppState.pendingEmptyBlockId].
  bool get _pendingEmpty => editing && app.pendingEmptyBlockId == b.id;

  bool get _editableType =>
      b.type == BlockType.text ||
      b.type == BlockType.code ||
      b.type == BlockType.math ||
      b.type == BlockType.table;

  /// A text box holding one picture and nothing else (what a pasted or
  /// dropped picture makes). Grabbing the picture moves the box (#121), the
  /// way an imported OneNote picture moves, so such a box is not "text to
  /// select" until it is chosen: the first click chooses it and a second one
  /// puts the caret in. Any word beside the picture makes it an ordinary box.
  bool get _pictureOnly =>
      b.type == BlockType.text &&
      pictureOnlyText(b.content['text'] as String? ?? '');

  void _tap() {
    // The gesture scrolled the page; it was not a tap on this box.
    if (_touchPanning) {
      _touchPanning = false;
      return;
    }
    // **A background layer is not one of the things on the page.** A locked
    // slide stays out of the selection however it is reached — the marquee
    // skips it, and a click on it is a click on the page behind the notes,
    // which the canvas answers by clearing the selection. Issue #20: *"it
    // should more or less act as a background piece, i think the only time it
    // should not act as one is if i right click it … and unlock it."*
    //
    // Only for the types that cannot be edited, which is every kind of slide.
    // Locking a text box is locking where it sits; typing in it is not moving
    // it, and taking that away is not what the menu item offers.
    if (_locked && !_editableType) return;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    // **A grouped block answers for its group first.** Clicking one member
    // picks the whole group up, which is the point of having joined it; a
    // second click, now that the group is already held, goes to the member
    // under the pointer and opens it. That is how every drawing tool lets you
    // reach inside a group, and it is the only way a grouped text box stays
    // typeable without making the first click ambiguous.
    //
    // Shift is excluded because it means "add to what I have", and
    // [AppState.select] already toggles the whole group for it.
    if (!shift && _groupTakesGesture) {
      app.select(b.id);
      return;
    }
    if (shift) {
      app.select(b.id, additive: true);
    } else if (_pictureOnly && !selected) {
      app.select(b.id);
    } else if (_editableType) {
      // Where the click landed, so the caret goes there instead of jumping to
      // the end of the block. Only types whose editors CONSUME the token may
      // set it — a type that ignored it would leave it lying around, and the
      // next text box opened by any other route would jump its caret to a
      // point on a completely different block. Text consumes it in the
      // markdown engine; code consumes it in code_block_view (the
      // "doesn't respect click position" report); a math block consumes it
      // in math_block_view ("clicking into an equation just puts me at [a
      // fixed spot] every time").
      if (b.type == BlockType.text ||
          b.type == BlockType.code ||
          b.type == BlockType.math) {
        app.pendingCaretGlobal = _pressGlobal;
      }
      // OneNote-style pending caret (owner): clicking into an EXISTING but
      // still-empty text box gets the same no-chrome, arrow-keys-navigate
      // treatment as one the click just created — set before select()
      // notifies, so the very first build already sees it.
      if (b.type == BlockType.text &&
          (b.content['text'] as String? ?? '').trim().isEmpty) {
        app.pendingEmptyBlockId = b.id;
      }
      app.select(b.id, edit: true); // tap-to-edit (F-4)
    } else if (b.type == BlockType.chart &&
        selected &&
        !_groupTakesGesture &&
        app.tableOf(b) == null) {
      // Chosen already, so a second click means its numbers.
      app.select(b.id, edit: true);
    } else if (b.type == BlockType.shape && selected && !_groupTakesGesture) {
      final at = _pressGlobal, box = context.findRenderObject();
      if (at != null &&
          box is RenderBox &&
          app.pressNumberLine(b, b.x + box.globalToLocal(at).dx - _kChromePad)) {
        return;
      }
      // Chosen already, so a second click means the words in it.
      app.pendingCaretGlobal = _pressGlobal;
      app.select(b.id, edit: true);
    } else {
      app.select(b.id);
    }
  }

  // ── Pointer-level text selection ───────────────────────────────────────
  //
  // A non-editing text block renders read-only Markdown — there is no field to
  // drag-select in until the session exists. So the FIRST drag over the body
  // opens the editor, resolves the press point to a text offset, and extends
  // the selection from there. Done on the raw Listener because the pointer
  // route is pinned at down: it keeps arriving even once the widget tree under
  // the cursor has been replaced by the editing view.

  /// Is [global] over the chrome ring rather than the block's content?
  ///
  /// The content sits inside the same padding the build method applies —
  /// `fromLTRB(_kChromePad, _kBarH, _kChromePad, _kChromePad)` — so anything
  /// outside that rectangle is the bar, a handle, or hit-padding. Derived from
  /// the geometry rather than tracked with a flag per control, so a chrome
  /// element added later is covered without anyone remembering to.
  bool _isChromeAt(Offset global) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final local = box.globalToLocal(global);
    final s = box.size;
    return local.dy < _kBarH ||
        local.dx < _kChromePad ||
        local.dx > s.width - _kChromePad ||
        local.dy > s.height - _kChromePad;
  }

  /// **The middle button is the canvas's, wherever it is pressed.**
  ///
  /// Nothing on the page has a use for it and panning is not a block's
  /// business, so a block neither claims it nor reads it. Reported by the
  /// owner after the canvas half of this was fixed: *"The middle button drag
  /// kinda works however it does still highlight text but still allows me to
  /// move around"* — the canvas was panning and the box underneath was
  /// drag-selecting its own text at the same time, because only one of the
  /// two was looking at which button it was.
  static bool _isMiddle(PointerEvent e) =>
      e.kind == PointerDeviceKind.mouse &&
      (e.buttons & kMiddleMouseButton) != 0;

  void _pointerDown(PointerDownEvent e) {
    if (_isMiddle(e)) return;
    // **A background layer does not claim.** Claiming is how a block tells the
    // canvas to keep its hands off a gesture, and a locked block — an
    // imported slide — has no gesture of its own: it cannot be moved, resized
    // or typed into. Leaving the press to the canvas is what lets a marquee
    // start on top of a slide; see `_selectDown`, which still leaves the
    // CLICK to the tap handler below so the slide can be selected.
    if (!_locked) app.claimedPointers.add(e.pointer);
    _pressGlobal = e.position;
    _pressOnChrome = _isChromeAt(e.position);
    _pressTookGroup = _groupTakesGesture;
    _selectBase = null;
    _textDragging = false;
    _touchPanning = false;
  }

  void _pointerMove(PointerMoveEvent e) {
    if (_isMiddle(e)) return; // see [_isMiddle]
    // A control inside the text has this pointer for a drag of its own (a
    // picture's resize grip): selecting text under it is what made the
    // picture flick between selected and not. See [PointerClaims].
    if (PointerClaims.isClaimed(e.pointer)) return;
    final from = _pressGlobal;
    // **A finger dragged over a box scrolls the page** (v1.0.2 bug 8, the
    // owner's own note before release: *"dragging over a box still selects
    // its text"*). A box is most of the page, so a finger that lands on one
    // and moves is almost always somebody scrolling — selecting its words
    // instead left a tablet with nowhere to scroll from.
    //
    // The same shape as the two decisions already written down: a finger
    // keeps its settled meaning (`AppState.touchShouldDraw`) and the middle
    // button is nobody's gesture. Here the exceptions are the two gestures a
    // drag on a box really is: the box is being typed in, where a drag
    // selects its words, and a held group, which moves. A SELECTED box is
    // dragged by its bar, which is a different pointer and not this path.
    //
    // Panned here rather than by standing down for the canvas: a block claims
    // its pointer on press, so the canvas never sees this gesture, and not
    // claiming would make a tap on a box land a new text box on top of it
    // (`PageCanvas._selectUp`). The block already has the moves.
    if (from != null &&
        e.kind == PointerDeviceKind.touch &&
        !editing &&
        !_pressTookGroup &&
        !_locked) {
      // **Not while a pinch is on.** Two fingers mean navigation, and the
      // canvas is already doing it from both of them — panning from this one
      // as well is two navigations at once, which is what made zooming jump
      // around. See [AppState.pinching].
      if (app.pinching) {
        _touchPanning = false;
        return;
      }
      if (!_touchPanning && (e.position - from).distance < 4) return;
      _touchPanning = true;
      widget.controller.panBy(e.delta);
      return;
    }
    if (from == null || !_editableType || _locked) return;
    // A drag that began on the bar or a handle is a move or a resize. It must
    // never open the editor: the box keeps whatever edit state it already had.
    if (_pressOnChrome) return;
    // A group nobody is holding moves as one thing. Its members' text stays
    // selectable, but only after the group has been picked up.
    if (_pressTookGroup) return;
    if (!_textDragging && (e.position - from).distance < 4) return;
    if (HardwareKeyboard.instance.isAltPressed) return; // Alt-drag moves
    // A picture on its own has no words to select: the drag moves the box.
    if (_pictureOnly && !editing) return;
    if (!_textDragging) {
      _textDragging = true;
      if (!editing) {
        if (b.type == BlockType.text) app.pendingCaretGlobal = from;
        app.select(b.id, edit: true);
        return; // the field appears next frame; extend from the move after
      }
    }
    final session = app.activeSession;
    if (session == null || app.editingBlockId != b.id) return;
    _selectBase ??= session.offsetAtGlobal(from);
    final base = _selectBase;
    final extent = session.offsetAtGlobal(e.position);
    if (base == null || extent == null) return;
    // The session's own post-frame caret placement runs AFTER this handler in
    // the same frame and would collapse the selection we just made. Once the
    // drag has taken over, it has nothing left to do.
    session.pendingCaretGlobal = null;
    session.setSelection(base, extent);
  }

  void _pointerUp(PointerEvent e) {
    _selectBase = null;
    _textDragging = false;
    // A scroll is not a tap. Cleared on the NEXT press, not here: `_tap`
    // fires after this.
    if (_touchPanning) _pressGlobal = null;
    // _pressGlobal is left for _tap, which fires after the pointer is up.
  }

  void _dragStart(DragStartDetails d) {
    if (!selected) app.select(b.id);
    app.setDragging(true);
  }

  /// Ctrl, and NOT Alt, even though the ask said "ctrl or alt".
  ///
  /// Alt already means something here: Alt-drag on a text body is the escape
  /// hatch that moves the box instead of selecting its text (see
  /// [_bodyDragStart]). Giving Alt a second meaning during the same gesture
  /// would make the two indistinguishable. Shift is taken too — additive
  /// selection. Ctrl is free, and it is the half of the ask that survives.
  ///
  /// Meta is accepted alongside it because Ctrl-drag is not idiomatic on
  /// macOS, where Ctrl-click is the secondary click.
  static bool get _modeOverrideHeld => flowFreeHeld;

  /// **[d.delta] is in PAGE units, and every caller owes it that.**
  ///
  /// This used to divide by the zoom, and the box then moved at the wrong
  /// speed at every zoom but 1: the owner, *"if i am zoomed out the boxes
  /// will move considerably faster than my mouse when dragging them, and move
  /// slower than my mouse when zoomed in on them."* Measured: 750 page units
  /// travelled at 0.4x where 300 keeps up with the cursor.
  ///
  /// A `BlockView` is built inside the canvas's
  /// `Transform(transform: controller.matrix)`, and a gesture recognizer
  /// reports `DragUpdateDetails.delta` from `PointerEvent.localDelta` — local
  /// to the detector, so the framework's own hit-test transform has ALREADY
  /// divided it by the zoom. Dividing again double-counts.
  ///
  /// The division is right elsewhere, which is what made it look right here:
  /// `PageCanvas`'s own `Listener` sits outside the transform and measures in
  /// screen pixels. So the coordinate system cannot be inferred from "we are
  /// in the canvas" — it is a property of the widget the gesture is attached
  /// to, and this one is inside. Anything handing a SCREEN delta to this
  /// (the long-press path, which reports a cumulative global offset) converts
  /// first; `_longPressMove` does it by reading the local offset instead.
  ///
  /// Nothing has to remember where the box was grabbed: moving it BY the
  /// pointer's travel keeps every point of it under whatever was over it,
  /// which is the owner's *"tie the original click point of the box to the
  /// cursor position"* for all grab points at once.
  void _drag(DragUpdateDetails d) {
    // A pinch has taken over: two fingers are navigating, and one of them
    // happens to be on this bar. Moving the box as well would move it under
    // the zoom. See [AppState.pinching].
    if (app.pinching) return;
    if (!_dragUndoPushed) {
      app.pushUndo();
      _dragUndoPushed = true;
    }
    if (!selected) app.select(b.id);
    // Read per MOVE, not at drag start: the whole point is that pressing or
    // releasing the key part way through a drag changes what happens next.
    app.snapOverride = _modeOverrideHeld;
    app.moveSelectedBy(d.delta.dx, d.delta.dy);
    // Alignment guides (CANVAS-7). Computed after the move so the guide
    // reflects where the block actually is, and the snap nudges it flush.
    // The scale is the guide's own tolerance, not a conversion.
    app.updateAlignGuides(widget.controller.scale);
  }

  void _dragEnd(DragEndDetails d) {
    _dragUndoPushed = false;
    // Settle in whatever mode is in force at the moment of release — "as soon
    // as i release it it goes back to grid". A key let go before the mouse
    // therefore snaps the block into the grid on drop, which is the reading
    // that lets you change your mind without starting the drag again.
    app.snapOverride = _modeOverrideHeld;
    app.applyAlignSnap();
    app.settleSelected();
    app.snapOverride = false;
    app.setDragging(false);
  }

  // Dragging the BODY of a text box means "select this text", so the body pan
  // is registered but declines to move unless Alt is held (the escape hatch)
  // or the block has no text to select — an image or an attachment, where
  // dragging the picture is unambiguous and matches OneNote.
  void _bodyDragStart(DragStartDetails d) {
    // An embed's body drag belongs to its SelectionArea, and a board's to
    // its card dragging — grabbing either by the body must not move the
    // block out from under the gesture. They move by their bar, or Alt-drag,
    // like a text box.
    // A graph's body drag PANS the graph, the same way an embed's belongs to
    // its selection and a board's to its cards. Grabbing one by the middle
    // must not slide the block out from under the gesture; it moves by its
    // bar, or by Alt-drag, like a text box.
    _bodyDragMoves = _locked
        ? false
        : ((!_editableType || _pictureOnly) &&
                b.type != BlockType.embed &&
                b.type != BlockType.board &&
                b.type != BlockType.graph &&
                b.type != BlockType.substitute) ||
            HardwareKeyboard.instance.isAltPressed ||
            // A member of a group nobody has picked up yet drags the whole
            // group, whatever the block would otherwise have done with the
            // gesture — the same rule [_tap] applies to the first click.
            _pressTookGroup;
    if (_bodyDragMoves) _dragStart(d);
  }

  void _bodyDrag(DragUpdateDetails d) {
    if (_bodyDragMoves) _drag(d);
  }

  void _bodyDragEnd(DragEndDetails d) {
    if (_bodyDragMoves) _dragEnd(d);
    _bodyDragMoves = false;
  }

  /// Long-press reports a cumulative offset, not a delta — and the LOCAL one
  /// is read, so the delta handed to [_drag] is in page units like every
  /// other caller's.
  Offset _lastLongPress = Offset.zero;

  void _longPressStart(LongPressStartDetails d) {
    _lastLongPress = Offset.zero;
    _dragStart(DragStartDetails(globalPosition: d.globalPosition));
  }

  void _longPressMove(LongPressMoveUpdateDetails d) {
    final delta = d.localOffsetFromOrigin - _lastLongPress;
    _lastLongPress = d.localOffsetFromOrigin;
    _drag(DragUpdateDetails(globalPosition: d.globalPosition, delta: delta));
  }

  void _longPressEnd(LongPressEndDetails d) => _dragEnd(DragEndDetails());

  /// The strip above the block: the only place a drag moves the container.
  ///
  /// OneNote's model, adopted because it resolves an ambiguity that has no
  /// other answer — inside a text box, a click-drag means "select this text"
  /// to everybody, so the container needs somewhere else to be grabbed. It
  /// also gives block actions a home that isn't sitting on top of the block's
  /// own first line of text, and clicking it selects the whole container,
  /// which is the reliable way to get a text box into a multi-selection.
  ///
  /// **It is the top of the box, not a slab on it** (owner, 1 Dec 2026: "It
  /// isnt formed to the box at all, feels a bit weird and out of style"). It
  /// was a solid accent strip with tighter corners than the box under it, so
  /// the box's own corners curved away beneath its square bottom. Now one
  /// outline runs round both, in the box's own colour, weight and radius; the
  /// bar is the selection tint inside it, with no line between bar and box;
  /// and the grip sits in the middle, where a handle is looked for, with
  /// Duplicate and Delete at the right in the accent rather than white.
  Widget _moveBar(BuildContext context,
      {required Color frame,
      required double frameWidth,
      required Color fill,
      required bool live}) {
    final ink = live
        ? Theme.of(context).colorScheme.primary
        : context.surfaces.textSecondary;
    return MouseRegion(
      onEnter: (_) => _setHover(chrome: true),
      onExit: (_) => _setHover(chrome: false),
      cursor: SystemMouseCursors.move,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        supportedDevices: const {
          PointerDeviceKind.mouse,
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.invertedStylus,
        },
        // Moving is allowed WHILE editing — OneNote lets you drag a container
        // by its bar with the caret still in it.
        onPanStart: _dragStart,
        onPanUpdate: _drag,
        onPanEnd: _dragEnd,
        onTap: () =>
            app.select(b.id, additive: HardwareKeyboard.instance.isShiftPressed),
        // Block actions stay reachable while editing, which they were not
        // when the only right-click target was the text itself.
        onSecondaryTapUp: (d) => showBlockMenu(context, app, b, d.globalPosition),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _kChromePad),
          child: CustomPaint(
            painter: _BarPainter(
                frame: frame, width: frameWidth, fill: fill),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Six dots across: a handle, the way a sheet's is drawn.
                RotatedBox(
                  quarterTurns: 1,
                  child: Icon(Icons.drag_indicator, size: OnoteIcon.mark, color: ink),
                ),
                // On hover as well as when chosen (owner, 1 Dec 2026), so a
                // box can be copied or removed without choosing it first.
                // Not on a box that is one of several chosen but not the
                // first: the selection's own bin deletes those, and one thing
                // never offers two deletes (selection_delete_test.dart).
                if (primary || !selected)
                Positioned(
                    right: 3,
                    top: 0,
                    bottom: 0,
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      if (b.type == BlockType.chart) ..._chartButtons(ink),
                      _barButton(context, Icons.copy_all_outlined,
                          L.of(context).canvasDuplicate(keysIn(L.of(context), 'Ctrl+D')),
                          () => app.duplicateBlock(b.id), ink),
                      _barButton(context, Icons.close,
                          L.of(context).canvasDeleteSelection(keysIn(L.of(context), 'Del')),
                          // Chosen, it goes with whatever else is chosen, as
                          // Delete does; only hovered, it goes on its own.
                          () => selected
                              ? app.removeSelected()
                              : app.removeBlock(b.id), ink),
                    ]),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A chart's own buttons: which kind, and its numbers or the table they
  /// come from.
  List<Widget> _chartButtons(Color ink) {
    final l = L.of(context);
    final follows = app.tableOf(b) != null;
    return [
      _barButton(context, Icons.insert_chart_outlined, l.chartKind,
          () => changeChartKind(context, app, b), ink),
      if (follows) ...[
        _barButton(context, Icons.table_chart_outlined, l.chartGoToTable,
            () => app.goToTable(b), ink),
        _barButton(context, Icons.link_off, l.chartUnlink,
            () => app.separateChart(b), ink),
      ] else
        _barButton(context, Icons.table_chart_outlined, l.chartNumbers,
            () => app.select(b.id, edit: !editing), ink),
    ];
  }

  Widget _barButton(BuildContext context, IconData icon, String tip,
          VoidCallback onTap, Color ink) =>
      Tooltip(
        message: tip,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: OnoteRadius.smAll,
          onTap: onTap,
          // 30 points wide and as tall as the bar (22): the icon was 12 and
          // its target 18 by 14, too hard to hit (#48). Not taller, because
          // the bar sits on the space above the box.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Center(child: Icon(icon, size: OnoteIcon.sm, color: ink)),
          ),
        ),
      );

  /// What a screen reader says for this box: its kind in the reader's
  /// language, then what is in it.
  String _a11yLabel(L l) {
    String of(String key) => '${b.content[key] ?? ''}';
    final t = switch (b.type) {
      BlockType.text => of('text'),
      BlockType.code => l.a11yCodeBox(of('source')),
      BlockType.math => l.a11yEquation(
          '${b.content['linearSource'] ?? b.content['latex'] ?? ''}'),
      BlockType.image => l.insertPicture,
      BlockType.file => l.a11yFile(of('name')),
      BlockType.flashcard => l.a11yFlashcard(of('front')),
      BlockType.embed => l.windowTitle,
      BlockType.board => l.insertBoard,
      BlockType.graph => l.a11yGraph(of('latex')),
      BlockType.chart => chartLabel(l, b),
      BlockType.substitute => l.a11yEvaluate(of('latex')),
      BlockType.shape => flowShapeLabel(l, b),
      _ => l.a11yUnknownBox,
    };
    return t.trim().isEmpty ? l.a11yUnknownBox : t.trim();
  }

  bool get _locked => b.locked;

  /// Height is only draggable for blocks that own one. A text block's height
  /// comes from its text, so a height handle there would fight the content.
  bool get _canResizeHeight =>
      // A card is as tall as its taller side, like a text box: there is no
      // height to drag, only the width.
      b.type != BlockType.flashcard &&
      (b.type == BlockType.ink ||
          b.type == BlockType.image ||
          b.type == BlockType.table ||
          b.h != null);

  void _resize(DragUpdateDetails d) => _resizeBy(d, width: true, height: false);

  /// Resize by a drag delta (CANVAS-4).
  ///
  /// [width]/[height] pick which axes the handle drives, so the same code
  /// serves the right edge, the bottom edge and the corner.
  ///
  /// **Ink scales with its block.** OneNote does this, and the alternative —
  /// clipping — silently destroys strokes the moment a box is made smaller.
  /// Stroke coordinates are page-absolute (Ink Spec §3), so they are scaled
  /// about the block's own origin, which is what keeps the drawing where the
  /// user put it relative to the box.
  void _resizeBy(DragUpdateDetails d,
      {required bool width, required bool height}) {
    if (!_resizeUndoPushed) {
      app.pushUndo();
      _resizeUndoPushed = true;
    }
    // Page units, for the reason [_drag] gives: the grips are inside the
    // canvas's transform, so their deltas already are.
    final oldW = b.w;
    final oldH = b.h ?? app.renderSizes[b.id]?.height;

    if (width) {
      // Manual resize locks the width (text boxes stop auto-growing).
      if (b.type == BlockType.text) b.content['autoWidth'] = false;
      b.w = (b.w + d.delta.dx).clamp(80.0, 4000.0);
    }
    if (height && oldH != null) {
      b.h = (oldH + d.delta.dy).clamp(40.0, 4000.0);
    }

    if (b.type == BlockType.ink) {
      _scaleInk(
        sx: width && oldW > 0 ? b.w / oldW : 1.0,
        sy: height && oldH != null && oldH > 0 && b.h != null
            ? b.h! / oldH
            : 1.0,
      );
    }
    app.updateBlock(b);
  }

  /// Scale every stroke coordinate about the block's origin.
  void _scaleInk({required double sx, required double sy}) {
    if (sx == 1.0 && sy == 1.0) return;
    final strokes = b.content['strokes'];
    if (strokes is! List) return;
    for (final raw in strokes) {
      if (raw is! Map) continue;
      final xs = raw['x'], ys = raw['y'];
      if (xs is List) {
        for (var i = 0; i < xs.length; i++) {
          final v = xs[i];
          if (v is num) xs[i] = b.x + (v - b.x) * sx;
        }
      }
      if (ys is List) {
        for (var i = 0; i < ys.length; i++) {
          final v = ys[i];
          if (v is num) ys[i] = b.y + (v - b.y) * sy;
        }
      }
    }
  }

  /// The width to draw the box at; null for one that sizes itself.
  double? _displayWidth(bool dark) {
    // Auto-width text boxes are measured HERE (parent build) so the box grows
    // in the same frame the text changes — no wrapping-before-resize lag. We
    // only measure the box being *edited* (the sole time width must track
    // content live); other blocks reuse their stored width, so panning/zooming
    // never re-measures every text box. The measured width is written back to
    // the model so persistence, export, and hit-testing agree with the screen.
    double? displayW = b.w;
    // Measured in BOTH modes, not just while editing. Measuring only the
    // block being edited meant an auto-width box carried whatever width it
    // was created with until you first clicked into it, and then snapped to
    // its real width — the "slight horizontal growth when editing" report.
    // The measurement is memoised, so the read-mode cost is a map lookup.
    // (Imported boxes are `autoWidth: false` — OneNote gave them a real
    // width — so this does not disturb an imported layout.)
    if (b.type == BlockType.text && b.content['autoWidth'] != false) {
      displayW = TextBlockView.autoWidth(b, dark: dark);
      // "It should automatically stop growing before going off the screen."
      // A box near the right edge stops at the viewport and PINS there —
      // the same one-way `autoWidth: false` latch a manual resize sets — so
      // it wraps like a fixed box from then on and can still be dragged
      // wider by hand. Checked only while EDITING, which is the only time a
      // box grows: applying it in read mode would make zooming in reflow
      // every box near the edge, because the viewport edge in page units
      // moves with the zoom. (A zero viewport means there is no canvas — a
      // bare test harness — and no edge to stop at.)
      if (editing && widget.controller.viewport.width > 0) {
        final cap = autoWidthEdgeCap(
          blockX: b.x,
          viewportRightPage: widget.controller
              .screenToPage(Offset(widget.controller.viewport.width, 0))
              .dx,
          // Clear of the page's scroll bar, which is 12 screen pixels wide
          // whatever the zoom: so the room is counted in screen pixels, and a
          // panel beside the page never leaves a box under the bar.
          buffer: autoWidthBuffer(widget.controller.scale),
        );
        if (cap != null && displayW > cap) {
          displayW = cap;
          b.content['autoWidth'] = false;
        }
      }
      b.w = displayW;
    }
    // Math sizes itself: equations are tall/wide in ways a stored width can't
    // anticipate, and clamping them into the box scaled them illegibly small.
    // A null width lets the container wrap the rendered equation; the measured
    // size flows back through _MeasureSize below so w/h (hit-testing, marquee,
    // culling, export) track what's actually on screen.
    if (b.type == BlockType.math && !editing) {
      displayW = null;
    }
    return displayW;
  }

  /// What is in the box.
  Widget _content(bool dark) {
    return switch (b.type) {
      BlockType.text => TextBlockView(block: b, app: app),
      BlockType.math => MathBlockView(block: b, app: app),
      BlockType.image => ImageBlockView(block: b, app: app),
      BlockType.code => CodeBlockView(block: b, app: app),
      BlockType.table => TableBlockView(block: b, app: app),
      BlockType.file => FileBlockView(block: b, app: app),
      BlockType.flashcard => FlashcardBlockView(block: b, app: app),
      BlockType.embed => PortalBlockView(
          block: b,
          app: app,
          onMenu: (at) => showBlockMenu(context, app, b, at),
          onUnlock: (pageId) => confirmWindowOnto(context, app, pageId)),
      BlockType.board => BoardBlockView(block: b, app: app),
      BlockType.graph => GraphBlockView(block: b, app: app),
      BlockType.chart => ChartBlockView(block: b, app: app, dark: dark),
      BlockType.substitute => SubstituteBlockView(block: b, app: app),
      BlockType.shape => FlowShapeView(
          block: b,
          onHeight: (h) => app.fitShape(b, h),
          child: TextBlockView(block: b, app: app)),
      _ => Padding(
          padding: const EdgeInsets.all(8),
          child: Text(L.of(context).a11yUnknownBox,
              style: TextStyle(color: context.surfaces.textDisabled)),
        ),
    };
  }

  /// The handles on the box's right edge, bottom edge and corner.
  List<Widget> _resizeHandles(Color handleColor, double frameWidth) {
    return [
      Positioned(
        right: 0,
        top: _kBarH,
        bottom: _kChromePad,
        width: 2 * _kChromePad + frameWidth,
        child: ResizeHandle(
          shape: HandleShape.pillTall,
          color: handleColor,
          cursor: SystemMouseCursors.resizeLeftRight,
          onEnter: () => _setHover(handle: true),
          onExit: () => _setHover(handle: false),
          onPanStart: _resizeStart,
          onPanUpdate: _resize,
          onPanEnd: _resizeEnd,
        ),
      ),
      // Bottom edge and corner (CANVAS-4). Only offered when the
      // block has a real height to drive: an auto-height text box
      // is sized by its content, and a handle that fought the text
      // would be a control that appears not to work.
      if (_canResizeHeight) ...[
        Positioned(
          // Clear of the corner at both ends, so the pill is in the
          // middle of the edge.
          left: _kChromePad + 12,
          right: _kChromePad + 12,
          bottom: 0,
          height: 2 * _kChromePad + frameWidth,
          child: ResizeHandle(
            shape: HandleShape.pillWide,
            color: handleColor,
            cursor: SystemMouseCursors.resizeUpDown,
            onEnter: () => _setHover(handle: true),
            onExit: () => _setHover(handle: false),
            onPanStart: _resizeStart,
            onPanUpdate: (d) =>
                _resizeBy(d, width: false, height: true),
            onPanEnd: _resizeEnd,
          ),
        ),
        Positioned(
          // Its middle on the corner of the frame's line.
          right: _kChromePad + frameWidth / 2 - 7,
          bottom: _kChromePad + frameWidth / 2 - 7,
          child: ResizeHandle(
            shape: HandleShape.corner,
            color: handleColor,
            cursor: SystemMouseCursors.resizeDownRight,
            onEnter: () => _setHover(handle: true),
            onExit: () => _setHover(handle: false),
            onPanStart: _resizeStart,
            onPanUpdate: (d) =>
                _resizeBy(d, width: true, height: true),
            onPanEnd: _resizeEnd,
          ),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;

    final displayW = _displayWidth(dark);
    final content = _content(dark);
    // Expose content to assistive tech (PLAT-5).
    final labelled = Semantics(
      container: true,
      label: _a11yLabel(L.of(context)),
      selected: selected,
      child: content,
    );

    // While an ink tool is active, blocks are inert — the pen draws OVER
    // them instead of dragging/editing them (fixes ink-over-block dragging).
    // [AppState.inkToolInHand] holds the rule, because what counts as a
    // drawing tool is also what decides whether anything has a bar to put a
    // delete cross on.
    final inkToolActive = app.inkToolInHand;

    // Chrome is only live for its OWN block, so two abutting blocks can never
    // both offer a bar at once even though the reserved strips overlap.
    // Suppressed entirely while _pendingEmpty — the box does not exist yet,
    // as far as the eye can tell, until the first character lands in it.
    //
    // A flowchart's shape has none at all: it is dragged by its body, and its
    // handles are round it on the canvas (`flow_handles.dart`).
    final isShape = b.type == BlockType.shape;
    final showChrome = !inkToolActive &&
        !isShape &&
        !_locked &&
        !_pendingEmpty &&
        (_hover || selected || editing);

    // The frame, shared by the box and its bar so the two are one outline.
    final frameWidth = primary && !editing || widget.app.notedWholeBox(widget.app.pageId, b.id) ? 2.0 : 1.0;
    // A lead looking at a handed-in copy sees what came after the hand-in in one colour, added or changed alike
    // (Eric, 25 Dec); it is read from the hand-out's own record, never stored on the page.
    final late = lateMarkOf(app.pageId, b.id);
    final lateColor = late == null ? null : sectionColorIn(context, 'brass');
    final questionMark = (widget.block.worth ?? 0) > 0 &&
        widget.app.pageId != null &&
        (widget.app.markingTarget?.page == widget.app.pageId ||
            widget.app.feedbackShown(widget.app.pageId!).latest != null);
    final frameColor = editing
        ? primaryColor.withValues(alpha: .55)
        : selected
            ? primaryColor
            : _hover
                ? (context.surfaces.borderStrong)
                : lateColor ??
                    (widget.app.notedWholeBox(widget.app.pageId, b.id)
                        ? primaryColor.withValues(alpha: .5)
                        : Colors.transparent);
    final boxFill = dark ? OnoteColors.night50 : OnoteColors.paper0;
    // The resize handles: the accent when the box is chosen, the hover
    // frame's own colour when it is only pointed at, so they belong to the
    // outline they sit on.
    // Solid, so the line they sit on does not show through them.
    final handleColor =
        selected || editing ? primaryColor : context.surfaces.borderStrong;
    // The bar's fill: the selection tint when the box is chosen, a quieter
    // one on hover. Opaque, because it covers the box's top edge where the
    // two meet.
    final barFill = Color.alphaBlend(
        (selected || editing ? primaryColor : context.surfaces.textPrimary)
            .withValues(
            alpha: selected || editing ? (dark ? .24 : .14) : (dark ? .08 : .05)),
        boxFill);

    const devices = {
      // Trackpad two-finger scrolls arrive as PointerPanZoom events, which
      // drag recognizers would otherwise claim — hovering a block and
      // scrolling must pan the CANVAS, never move the block. A physical
      // trackpad click-drag reports as a mouse pointer, so deliberate drags
      // still work with the trackpad excluded here.
      PointerDeviceKind.mouse,
      PointerDeviceKind.touch,
      PointerDeviceKind.stylus,
      PointerDeviceKind.invertedStylus,
    };

    // Only the edge and the name of a frame can be pressed: inside it are the
    // page and what is on it.
    final isFrame =
        isShape &&
            !editing &&
            // Nor can the thin lines round a ray diagram that is measured.
            (FlowShape.ofBlock(b) == FlowShape.frame || drawnRound(b));
    final body = MouseRegion(
      hitTestBehavior: isFrame ? HitTestBehavior.deferToChild : null,
      onEnter: (_) => _setHover(body: true),
      onExit: (_) => _setHover(body: false),
      // An I-beam over a group nobody is holding would promise a caret that
      // the first click does not give — it selects the group instead.
      cursor: _editableType && !editing && !_groupTakesGesture
          ? SystemMouseCursors.text
          : isShape && !editing
              ? (selected ? SystemMouseCursors.move : SystemMouseCursors.click)
              : MouseCursor.defer,
      child: TouchLongPress(
        onMenu: editing || PenButtons.suppressesMenu(app.penButton)
            ? null
            : (p) => showBlockMenu(context, app, b, p),
        child: GestureDetector(
        behavior: isFrame
            ? HitTestBehavior.deferToChild
            : HitTestBehavior.opaque,
        supportedDevices: devices,
        onTap: editing ? null : _tap,
        onSecondaryTapUp: editing && b.type != BlockType.chart && !b.type.isFlow ||
                // A pen's barrel button can arrive as a right-click; where it
                // has been given a job, that is the job it does rather than
                // opening a menu. See [PenButtons.suppressesMenu].
                PenButtons.suppressesMenu(app.penButton)
            ? null
            : (d) => showBlockMenu(context, app, b, d.globalPosition),
        // A locked block (an imported PDF slide) is an annotation surface: it
        // must not move when the pen misses, or the whole point of writing on
        // it is lost.
        onPanStart: editing || _locked ? null : _bodyDragStart,
        onPanUpdate: editing || _locked ? null : _bodyDrag,
        onPanEnd: editing || _locked ? null : _bodyDragEnd,
        child: Container(
          width: displayW,
          // A card sizes itself to its taller side (cards saved by an earlier
          // version carry a fixed height, which is simply not used).
          // And a shape grows round its words.
          // A chart being edited has its numbers under it.
          height: b.type == BlockType.flashcard ||
                  isShape ||
                  b.type == BlockType.chart && editing
              ? null
              : b.h,
          // A shape says itself how small it can be: an icon is made of parts.
          constraints: BoxConstraints(minHeight: isShape ? 0 : 36),
          decoration: isShape
              ? null
              : !_pendingEmpty
              ? BoxDecoration(
                  // A chosen fill beats the hover/selection surface: the border
                  // still carries those states, and a translucent tint the user
                  // picked must not flicker opaque every time the mouse crosses it.
                  // **The other end of a graph's link.** A tint, not a border,
                  // because the border already carries selection — and only while
                  // one end of the link is chosen, which is what
                  // `graphLinkHighlight` answers. Derived on every build, never
                  // stored: this must not dirty the page or survive the click.
                  color: app.graphLinkHighlight(b)?.withValues(alpha: 0.14) ??
                      lateColor?.withValues(alpha: 0.12) ??
                      onoteColorFromHex(b.content['bg'] as String?) ??
                      // **Hover does not fill.** The owner: *"Hovering over a box
                      // makes its background solid, this makes aligning with other
                      // objects more difficult and is different to how it will be
                      // rendered."* Both halves are true — a solid ground hides the
                      // gridline and the box beside it just as you are lining them
                      // up, and it is a shape the page will never print. The border
                      // below already says "this one", which is what hover is for.
                      (editing || selected
                          ? boxFill
                          : Colors.transparent),
                  // Square at the top while the bar is there: the bar's own
                  // corners are the box's, so the two read as one shape.
                  borderRadius: showChrome
                      ? const BorderRadius.vertical(
                          bottom: Radius.circular(_kBoxRadius))
                      : BorderRadius.circular(_kBoxRadius),
                  border: Border.all(width: frameWidth, color: frameColor),
                )
              // OneNote-style: no visible box at all until the first
              // keystroke — not even the faint hover/selection tint.
              : const BoxDecoration(),
          child: (late == null && !questionMark)
              ? labelled
              : Stack(clipBehavior: Clip.none, children: [
                  labelled,
                  // The mark for a question, beside it, once marks are being given or have been sent.
                  if (questionMark)
                    Positioned(
                      left: widget.block.w + 12,
                      top: 0,
                      child: PageMark(
                          app: widget.app,
                          block: widget.block,
                          page: widget.app.pageId!),
                    ),
                  if (late != null)
                    // The word as well as the colour, so the mark never rests on colour alone.
                  Positioned(
                    top: -11,
                    right: 8,
                    child: HandInTag(
                        app: widget.app,
                        blockId: widget.block.id,
                        fill: boxFill,
                        edge: lateColor!,
                        added: late),
                  ),
                ]),
        ),
      )),
    );

    // Touch has no hover, so the bar cannot be the only way to move a block.
    // Long-press-then-drag is the platform convention there — and it is scoped
    // to touch and stylus so a slow mouse click can never move a text box by
    // accident, which is the very complaint the bar exists to fix.
    final touchable = GestureDetector(
      supportedDevices: const {
        PointerDeviceKind.touch,
        PointerDeviceKind.stylus,
      },
      onLongPressStart: editing || _locked ? null : _longPressStart,
      onLongPressMoveUpdate: editing || _locked ? null : _longPressMove,
      onLongPressEnd: editing || _locked ? null : _longPressEnd,
      child: body,
    );

    return Positioned(
      // Shifted by the reserved chrome so the CONTENT still paints at
      // (b.x, b.y) — renderSizes, marquee, culling and export all continue to
      // mean the content box.
      left: b.x - _kChromePad,
      top: b.y - _kBarH,
      child: _FollowDrag(
        app: app,
        block: b,
        child: IgnorePointer(
        ignoring: inkToolActive,
        // Raw pointer stream: claims the pointer so the canvas ignores it, and
        // drives text drag-selection. `deferToChild` (the default) means the
        // reserved margin does NOT claim clicks that miss the content — a
        // click just outside a box still creates a new text box.
        child: Listener(
          onPointerDown: _pointerDown,
          onPointerMove: _pointerMove,
          onPointerUp: _pointerUp,
          onPointerCancel: _pointerUp,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    _kChromePad, _kBarH, _kChromePad, _kChromePad),
                child: _MeasureSize(
                  onChange: (size) {
                    app.renderSizes[b.id] = size;
                    // Keep the model width in sync for self-sizing math blocks
                    // (see displayW above) so hit-testing/export match the
                    // screen. Silent sync — no notify, no updatedAt churn.
                    if (b.type == BlockType.math &&
                        (size.width - b.w).abs() > 2) {
                      b.w = size.width;
                    }
                  },
                  child: touchable,
                ),
              ),
              // The bar strip is ALWAYS hover-sensing, and only sometimes
              // drawn. It used to be mounted only when `showChrome` was already
              // true — but `showChrome` needs `_hover`, and the only thing that
              // could set `_hover` was the body, because the bar's own
              // MouseRegion did not exist yet. So the bar was unreachable
              // except by first moving the cursor INTO the box and back up to
              // it: "if i want to move it i need to move my cursor into the box
              // then back up to the bar".
              //
              // When the bar is not shown this is a bare MouseRegion. It tracks
              // the mouse but has no GestureDetector, so it absorbs no taps —
              // a click on the strip still falls through to the canvas and
              // creates a new text box, which is the behaviour just outside a
              // block. Suppressed entirely for the ink tools and for locked
              // blocks, matching `showChrome`, so hovering never competes with
              // the pen.
              if (!inkToolActive && !_locked && !isShape)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  // Down over the box's top edge, so no line parts them.
                  height: showChrome ? _kBarH + frameWidth : _kBarH,
                  child: showChrome
                      ? _moveBar(context,
                          frame: frameColor,
                          frameWidth: frameWidth,
                          fill: barFill,
                          live: selected || editing)
                      : MouseRegion(
                          onEnter: (_) => _setHover(chrome: true),
                          onExit: (_) => _setHover(chrome: false),
                          child: const SizedBox.expand(),
                        ),
                ),
              // Resize handles. Now that the chrome sits INSIDE the render
              // box, each handle's full visual extent is grabbable instead of
              // the 4px sliver that was all the old negative offsets left
              // inside the box.
              // On hover as well as when chosen (owner, 1 Dec 2026), and
              // **centred on the frame's line**: the box's edge is
              // `_kChromePad` in from the strip's edge, and the line is
              // `frameWidth` thick inside that, so a strip twice as wide as
              // the distance to the line's middle puts its centre on it. They
              // used to sit a couple of pixels outside it, and off its middle
              // along it too, the bar's and the bottom padding's heights
              // being counted as part of the edge.
              if (showChrome) ..._resizeHandles(handleColor, frameWidth),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// Carries a block with the drag in progress, at paint time.
///
/// The drag is not written into the block until it ends (see
/// [AppState.dragOffset]), so a dragged block is drawn where it was plus the
/// distance travelled — without the page, or even this block, being rebuilt.
/// A `Transform` hit-tests where it paints, so the block is also clicked where
/// it is seen. Always in the tree, moving or not: swapping it in when a drag
/// starts would remount the block, and a text box would lose its caret.
class _FollowDrag extends StatefulWidget {
  const _FollowDrag(
      {required this.app, required this.block, required this.child});

  final AppState app;
  final Block block;
  final Widget child;

  @override
  State<_FollowDrag> createState() => _FollowDragState();
}

class _FollowDragState extends State<_FollowDrag> {
  Offset _shown = Offset.zero;

  Offset get _wanted => widget.app.movesWithDrag(widget.block)
      ? widget.app.dragOffset.value
      : Offset.zero;

  void _moved() {
    // Every block listens, and only those the drag carries — or one that has
    // just been let go — rebuild: a Transform and nothing under it.
    final want = _wanted;
    if (want != _shown) setState(() => _shown = want);
  }

  @override
  void initState() {
    super.initState();
    _shown = _wanted;
    widget.app.dragOffset.addListener(_moved);
  }

  @override
  void didUpdateWidget(_FollowDrag old) {
    super.didUpdateWidget(old);
    if (old.app != widget.app) {
      old.app.dragOffset.removeListener(_moved);
      widget.app.dragOffset.addListener(_moved);
    }
    _shown = _wanted;
  }

  @override
  void dispose() {
    widget.app.dragOffset.removeListener(_moved);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Transform.translate(offset: _shown, child: widget.child);
}

/// Reports the child's laid-out size (post-frame) so the app can hit-test,
/// cull, and fit auto-height blocks accurately.
class _MeasureSize extends StatefulWidget {
  const _MeasureSize({required this.onChange, required this.child});
  final void Function(Size) onChange;
  final Widget child;

  @override
  State<_MeasureSize> createState() => _MeasureSizeState();
}

class _MeasureSizeState extends State<_MeasureSize> {
  Size? _last;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final size = context.size;
      if (size != null && size != _last) {
        _last = size;
        widget.onChange(size);
      }
    });
    return widget.child;
  }
}
