/// **A pointer that a control inside a box has taken for its own drag.**
///
/// A box drag-selects its text from the very first press, and does it with a
/// raw `Listener` (it has to see the press before the field exists). A raw
/// listener is outside the gesture arena, so a control inside the text that
/// wins the arena for its own drag (a picture's resize grip) still had the box
/// selecting text under it on every move: the owner saw the picture "get
/// repeatedly selected and unselected" while resizing.
///
/// So a control that owns a drag says so here for as long as it lasts, and the
/// box's own pointer handling leaves that pointer alone.
library;

abstract final class PointerClaims {
  static final Set<int> _claimed = {};

  /// [pointer] belongs to a control's own drag until [release].
  static void claim(int pointer) => _claimed.add(pointer);

  static void release(int pointer) => _claimed.remove(pointer);

  /// True while [pointer] belongs to a control's own drag.
  static bool isClaimed(int pointer) => _claimed.contains(pointer);
}
