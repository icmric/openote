/// The viewer as a window over the page: drag its title bar to move it, any
/// edge or corner to resize it. Dragged near the right, left or bottom edge it
/// lights that edge and docks there on release, as a panel does; a docked
/// viewer is dragged back out by its icon (see `side_panel.dart`).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'pdf_viewer_pane.dart';
import 'side_panel.dart';

/// Smallest the window can be made: enough to still read a line and reach the
/// title bar.
const Size kViewerMin = Size(300, 240);

/// Where the window first appears in an area of [area]: most of the height,
/// a comfortable page wide, a little in from the corner.
Rect defaultViewerRect(Size area) {
  final w = math.min(760.0, area.width * 0.6);
  final h = math.min(820.0, area.height * 0.92);
  return Rect.fromLTWH((area.width - w) / 2, area.height * 0.04, w, h);
}

/// A window of the default size with its top-left near [topLeft].
Rect viewerRectAt(Offset topLeft, Size area) {
  final d = defaultViewerRect(area);
  return _keepInside(
      Rect.fromLTWH(topLeft.dx - 24, topLeft.dy - 16, d.width, d.height), area);
}

/// [r] sized within the limits and moved to sit wholly inside [area].
Rect _keepInside(Rect r, Size area) {
  final w =
      r.width.clamp(kViewerMin.width, math.max(kViewerMin.width, area.width));
  final h = r.height
      .clamp(kViewerMin.height, math.max(kViewerMin.height, area.height));
  final x = r.left.clamp(0.0, math.max(0.0, area.width - w));
  final y = r.top.clamp(0.0, math.max(0.0, area.height - h));
  return Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble());
}

/// [r] kept wholly inside [area] and at least the smallest size.
Rect keepViewerInside(Rect r, Size area) => _keepInside(r, area);

class FloatingViewer extends StatelessWidget {
  const FloatingViewer(
      {super.key,
      required this.app,
      required this.onDrag,
      required this.onDrop});

  final AppState app;

  /// The title bar is being dragged, the pointer at this place in the window.
  /// The shell shows where it would dock.
  final void Function(Offset global) onDrag;

  /// It was let go: docks it where the shell showed, and says whether it did.
  final bool Function() onDrop;

  @override
  Widget build(BuildContext context) {
    final session = app.viewer;
    final bytes = session == null ? null : app.blob(session.hash);
    if (session == null || bytes == null || !app.viewerFloating) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(builder: (context, c) {
      final area = c.biggest;
      // Read afresh at each use, never captured: several drag updates can
      // arrive between two frames, and each must start from the last.
      Rect current() => _keepInside(
          app.viewerLive.value ?? app.viewerRect ?? defaultViewerRect(area),
          area);
      final s = context.surfaces;
      final l = L.of(context);

      void resize({double l = 0, double t = 0, double r = 0, double b = 0}) {
        final rect = current();
        var x0 = rect.left + l, y0 = rect.top + t;
        var x1 = rect.right + r, y1 = rect.bottom + b;
        if (x1 - x0 < kViewerMin.width) {
          if (l != 0) {
            x0 = x1 - kViewerMin.width;
          } else {
            x1 = x0 + kViewerMin.width;
          }
        }
        if (y1 - y0 < kViewerMin.height) {
          if (t != 0) {
            y0 = y1 - kViewerMin.height;
          } else {
            y1 = y0 + kViewerMin.height;
          }
        }
        app.setViewerRect(_keepInside(Rect.fromLTRB(x0, y0, x1, y1), area));
      }

      const e = 6.0; // the grab width of an edge
      // True while an edge is held: the pages are then stretched, not redrawn.
      final stretch = ValueNotifier<bool>(false);
      Widget grip(
              {double? left,
              double? top,
              double? right,
              double? bottom,
              double? width,
              double? height,
              required MouseCursor cursor,
              required void Function(Offset d) by}) =>
          Positioned(
            left: left,
            top: top,
            right: right,
            bottom: bottom,
            width: width,
            height: height,
            child: MouseRegion(
              cursor: cursor,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (_) => stretch.value = true,
                onPanUpdate: (d) => by(d.delta),
                onPanEnd: (_) => stretch.value = false,
                onPanCancel: () => stretch.value = false,
              ),
            ),
          );

      final window = Stack(children: [
        Positioned.fill(
          child: DecoratedBox(
            // The guide's elevation-2: a soft shadow and a hairline.
            decoration: BoxDecoration(
              color: s.raised,
              borderRadius: OnoteRadius.xlAll,
              border: Border.all(color: s.borderStrong),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: .16),
                    blurRadius: 32,
                    offset: const Offset(0, 8)),
              ],
            ),
            child: ClipRRect(
              borderRadius: OnoteRadius.xlAll,
              child: Material(
                color: s.raised,
                child: ViewerHost(
                  key: ValueKey(session.hash),
                  session: session,
                  bytes: bytes,
                  builder: (context, actions, pane) => Column(children: [
                    // The title bar is the handle, and holds the viewer's
                    // buttons, so the window is one row above its pages.
                    MouseRegion(
                      cursor: SystemMouseCursors.grab,
                      child: GestureDetector(
                        key: const ValueKey('viewer-title'),
                        behavior: HitTestBehavior.opaque,
                        onPanUpdate: (d) {
                          app.setViewerRect(
                              _keepInside(current().shift(d.delta), area));
                          onDrag(d.globalPosition);
                        },
                        onPanEnd: (_) {
                          onDrop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(OnoteSpace.x5,
                              OnoteSpace.x1, OnoteSpace.x2, OnoteSpace.x1),
                          child: Row(children: [
                            Icon(Icons.picture_as_pdf_outlined,
                                size: OnoteIcon.sm, color: s.textSecondary),
                            const SizedBox(width: OnoteSpace.x3),
                            Expanded(
                              child: Text(session.title ?? l.expPdf,
                                  overflow: TextOverflow.ellipsis,
                                  style: OnoteType.uiStrong
                                      .copyWith(color: s.textPrimary)),
                            ),
                            actions,
                            IconButton(
                              icon: const Icon(Icons.close, size: OnoteIcon.sm),
                              visualDensity: VisualDensity.compact,
                              tooltip: l.commonClose,
                              onPressed: app.closeViewer,
                            ),
                          ]),
                        ),
                      ),
                    ),
                    Divider(height: 1, color: s.border),
                    Expanded(child: _StretchBody(stretch: stretch, child: pane)),
                  ]),
                ),
              ),
            ),
          ),
        ),
        // Eight grips: four edges, then four corners over them.
        grip(
            left: e,
            right: e,
            top: 0,
            height: e,
            cursor: SystemMouseCursors.resizeRow,
            by: (d) => resize(t: d.dy)),
        grip(
            left: e,
            right: e,
            bottom: 0,
            height: e,
            cursor: SystemMouseCursors.resizeRow,
            by: (d) => resize(b: d.dy)),
        grip(
            top: e,
            bottom: e,
            left: 0,
            width: e,
            cursor: SystemMouseCursors.resizeColumn,
            by: (d) => resize(l: d.dx)),
        grip(
            top: e,
            bottom: e,
            right: 0,
            width: e,
            cursor: SystemMouseCursors.resizeColumn,
            by: (d) => resize(r: d.dx)),
        grip(
            left: 0,
            top: 0,
            width: 12,
            height: 12,
            cursor: SystemMouseCursors.resizeUpLeftDownRight,
            by: (d) => resize(l: d.dx, t: d.dy)),
        grip(
            right: 0,
            top: 0,
            width: 12,
            height: 12,
            cursor: SystemMouseCursors.resizeUpRightDownLeft,
            by: (d) => resize(r: d.dx, t: d.dy)),
        grip(
            left: 0,
            bottom: 0,
            width: 12,
            height: 12,
            cursor: SystemMouseCursors.resizeUpRightDownLeft,
            by: (d) => resize(l: d.dx, b: d.dy)),
        grip(
            right: 0,
            bottom: 0,
            width: 12,
            height: 12,
            cursor: SystemMouseCursors.resizeUpLeftDownRight,
            by: (d) => resize(r: d.dx, b: d.dy)),
      ]);
      // Only this layer moves while the window is dragged: the window above is
      // built once and handed through as the child.
      return ValueListenableBuilder<Rect?>(
        valueListenable: app.viewerLive,
        child: window,
        builder: (context, _, child) => Stack(children: [
          Positioned.fromRect(rect: current(), child: child!),
        ]),
      );
    });
  }
}

/// The viewer docked as a panel: the same pane under a panel header, so it can
/// be moved by its icon and closed like any other.
class DockedViewer extends StatelessWidget {
  const DockedViewer({super.key, required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    final session = app.viewer;
    final bytes = session == null ? null : app.blob(session.hash);
    if (session == null || bytes == null) return const SizedBox.shrink();
    return ViewerHost(
      key: ValueKey(session.hash),
      session: session,
      bytes: bytes,
      builder: (context, actions, pane) => SidePanel(
        title: session.title ?? L.of(context).expPdf,
        icon: Icons.picture_as_pdf_outlined,
        actions: [actions],
        compact: true,
        onClose: app.closeViewer,
        child: pane,
      ),
    );
  }
}

/// The pages, laid out once at the size they had when a resize began and
/// stretched to the window while it is held, then laid out sharply when it is
/// let go. A resize move then costs one transform, not a layout of every page.
class _StretchBody extends StatefulWidget {
  const _StretchBody({required this.stretch, required this.child});

  final ValueNotifier<bool> stretch;
  final Widget child;

  @override
  State<_StretchBody> createState() => _StretchBodyState();
}

class _StretchBodyState extends State<_StretchBody> {
  Size _last = Size.zero;
  Size? _frozen;

  @override
  void initState() {
    super.initState();
    widget.stretch.addListener(_changed);
  }

  @override
  void dispose() {
    widget.stretch.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    setState(() => _frozen = widget.stretch.value ? _last : null);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // While held, the size handed down stays; otherwise it follows.
      if (_frozen == null) _last = c.biggest;
      final size = _frozen ?? c.biggest;
      // One structure either way, so the pages keep their state.
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(
              width: size.width, height: size.height, child: widget.child),
        ),
      );
    });
  }
}
