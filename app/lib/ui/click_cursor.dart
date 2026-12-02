import 'package:flutter/material.dart';

/// The hand cursor over [child], for a pressable thing that is not an
/// `InkWell`, `IconTap` or themed button.
///
/// **Why this exists** (owner, 25 Nov: "anything clickable must always show the
/// click cursor — why has that been such an ongoing issue?"). Flutter gives a
/// pointer to a control only when that control asks for one: a `PopupMenuButton`
/// built with a `child:` is an `InkWell` the app cannot reach, and a
/// `GestureDetector` has no cursor at all, so both show the plain arrow on a
/// desktop while looking pressable. Each one was fixed when somebody noticed.
/// `click_cursor_source_test.dart` now fails the build for the ones it can
/// recognise, and this is the one thing to wrap them in.
class ClickCursor extends StatelessWidget {
  const ClickCursor({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      MouseRegion(cursor: SystemMouseCursors.click, child: child);
}
