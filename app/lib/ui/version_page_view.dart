/// **A page as it was**, for *Earlier versions* (restore plan, B and D;
/// design board, Restore 2).
///
/// Drawn read-only by the same views a window onto another page uses
/// ([PortalContent]). Over it, when *Show changes* is on, each box that
/// differs from now has an outline and a label with its own **Restore**:
/// solid when it changed since, dashed when it was removed since, and the
/// label always says which, so colour is never the only sign.
///
/// **Right-click a box** (or press and hold on a touch screen) for **Copy**,
/// which puts it on the clipboard to paste anywhere, and **Restore box**,
/// when it differs from now.
///
/// **Zoom** (owner, 1 Dec 2026: on a wide page "the content becomes super
/// small and it is hard to see what is what"): it opens fitted to the width,
/// and Ctrl+scroll, a pinch, Ctrl+= / Ctrl+- / Ctrl+0 and the − 100% + in
/// the corner zoom it; scrolling, both ways, reaches the rest.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../canvas/portal_view.dart';
import '../ink/ink_storage.dart';
import '../l10n/l10n.dart';
import '../model/flowchart.dart' show withFramedArrows;
import '../model/models.dart';
import '../state/app_state.dart';
import '../sync/earlier_versions.dart';
import '../theme/tokens.dart';
import 'page_zoom_scroll.dart';

class VersionPageView extends StatelessWidget {
  const VersionPageView({
    super.key,
    required this.app,
    required this.view,
    required this.pageId,
    required this.showChanges,
    required this.restored,
    required this.enabled,
    required this.onRestore,
    required this.onUndo,
  });

  final AppState app;
  final VersionView view;
  final String pageId;
  final bool showChanges;

  /// Boxes restored in this window, whose label now offers Undo.
  final Set<String> restored;

  /// False while something is being done, or when the notebook can't be
  /// changed: every Restore and Undo is greyed out.
  final bool enabled;

  final void Function(String boxId) onRestore;
  final void Function(String boxId) onUndo;

  /// Room above the page for the first box's label.
  static const double _top = 24;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final page = view.thenPages[pageId];
    final blocks = withFramedArrows([
      for (final b in (page?['blocks'] as List?) ?? const [])
        _drawable(Block.fromJson((b as Map).cast<String, dynamic>()))
    ]);
    final differs = {for (final d in view.boxes) d.id: d};
    final source = PortalSource.ofBlocks(blocks);
    final rect = portalExtentOf(app, blocks);
    return PageZoomScroll(
      content: Size(rect.width, rect.height + _top),
      decoration: BoxDecoration(
        color: s.canvas,
        border: Border.all(color: s.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 0,
          top: _top,
          child: IgnorePointer(
            child: PortalContent(
                app: app, source: source, rect: rect, chain: [pageId]),
          ),
        ),
        // Under the labels, so their buttons still take a click.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onSecondaryTapUp: (d) => _boxMenu(
                context, blocks, differs, d.localPosition, d.globalPosition),
            onLongPressStart: (d) => _boxMenu(
                context, blocks, differs, d.localPosition, d.globalPosition),
          ),
        ),
        if (showChanges)
          for (final b in blocks)
            if (differs[b.id] case final d?) _mark(context, b, d),
      ]),
    );
  }

  /// The history holds handwriting as it is stored. Its strokes are read out
  /// to be drawn, and the box keeps its id, which is what the labels go by.
  Block _drawable(Block b) => b.type != BlockType.ink
      ? b
      : Block.fromJson(b.toJson()
        ..['content'] = InkStorage.toWorking(b.content, app.blob));

  Rect _rectOf(Block b) =>
      Rect.fromLTWH(b.x, b.y + _top, b.w, b.h ?? app.estimatedHeight(b));

  /// Copy, and Restore box when it differs, for the box under [at].
  Future<void> _boxMenu(BuildContext context, List<Block> blocks,
      Map<String, BoxDiff> differs, Offset at, Offset global) async {
    final hits = blocks.where((b) => _rectOf(b).contains(at)).toList()
      ..sort((a, b) => b.z.compareTo(a.z));
    final b = hits.firstOrNull;
    if (b == null) return;
    final l = L.of(context);
    final canRestore =
        enabled && differs.containsKey(b.id) && !restored.contains(b.id);
    final choice = await showMenu<String>(
      context: context,
      position:
          RelativeRect.fromLTRB(global.dx, global.dy, global.dx, global.dy),
      items: [
        PopupMenuItem(
          value: 'copy',
          child: Row(children: [
            const Icon(Icons.copy_outlined, size: 18),
            const SizedBox(width: 12),
            Text(l.commonCopy),
          ]),
        ),
        if (canRestore)
          PopupMenuItem(
            value: 'restore',
            child: Row(children: [
              const Icon(Icons.history, size: 18),
              const SizedBox(width: 12),
              Text(l.versionsRestoreBox),
            ]),
          ),
      ],
    );
    switch (choice) {
      case 'copy':
        app.copyBlocks([b]);
      case 'restore':
        onRestore(b.id);
    }
  }

  /// The outline and label on one box that differs, with its own Restore.
  Widget _mark(BuildContext context, Block b, BoxDiff d) {
    final l = L.of(context);
    final scheme = Theme.of(context).colorScheme;
    final done = restored.contains(d.id);
    final colour = done ? context.surfaces.textSecondary : scheme.primary;
    final r = _rectOf(b);
    return Positioned(
      left: r.left - 4,
      top: r.top - 26,
      width: r.width + 8,
      height: r.height + 30,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 0,
          right: 0,
          top: 22,
          bottom: 0,
          child: IgnorePointer(
            child: CustomPaint(
              painter: _OutlinePainter(colour,
                  dashed: d.change == VersionChange.removed),
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          child: Container(
            padding: const EdgeInsets.only(left: 8, right: 2),
            decoration: BoxDecoration(
                color: colour, borderRadius: BorderRadius.circular(4)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(
                  done
                      ? l.versionsRestored
                      : d.change == VersionChange.removed
                          ? l.versionsRemoved
                          : l.versionsChanged,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimary)),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.onPrimary,
                  minimumSize: const Size(0, 22),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  // From the theme's text, so it keeps the app's font.
                  textStyle: Theme.of(context).textTheme.labelSmall!.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline),
                ),
                onPressed: !enabled
                    ? null
                    : done
                        ? () => onUndo(d.id)
                        : () => onRestore(d.id),
                child: Text(done ? l.navUndo : l.navRestore),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// A box's outline: solid when it changed since, dashed when it was removed
/// since.
class _OutlinePainter extends CustomPainter {
  _OutlinePainter(this.colour, {required this.dashed});
  final Color colour;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final r =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    if (!dashed) {
      canvas.drawRRect(r, paint);
      return;
    }
    final path = Path()..addRRect(r);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_OutlinePainter old) =>
      old.colour != colour || old.dashed != dashed;
}
