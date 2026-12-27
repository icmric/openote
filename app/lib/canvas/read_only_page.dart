/// **A page that can only be read** (owner, 18 Dec 2026: *"if they are read
/// only they shouldn't be able to edit the page, this is just confusing for
/// them as they may not realise they are read only and not realise what they
/// are doing isn't being saved"*).
///
/// When [AppState.notebookIsReadOnly] is true (a person who may only view a
/// server notebook, someone removed from it, a notebook from a newer version)
/// every save is refused. The editor used to take the typing anyway, and it
/// was lost. Now the page is drawn by the same read-only views a window onto
/// another page uses ([PortalContent]): links and videos work, text can be
/// selected and copied, and nothing can be typed. [ReadOnlyBar] says why, in
/// one line above the page.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../ui/marking_panel.dart' show kPageMarkWidth;

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../ui/hand_in_edit_dialog.dart';
import '../ui/page_zoom_scroll.dart';
import 'page_title_view.dart';
import 'portal_view.dart';

/// The open page, read-only, at a zoom the reader picks.
class ReadOnlyPage extends StatelessWidget {
  const ReadOnlyPage({super.key, required this.app});

  final AppState app;

  /// Room for the title when the page is narrow.
  static const double _minWidth = 640;

  @override
  Widget build(BuildContext context) {
    final pageId = app.pageId;
    if (pageId == null) return const SizedBox.shrink();
    final s = context.surfaces;
    // As handed in: the boxes the review put together, not what is stored now.
    final source = handInShownFor(pageId) != null
        ? PortalSource.ofBlocks(app.blocks)
        : PortalSource.of(app, pageId);
    var rect = portalExtentOf(app, source.blocks);
    // Room to the right of the questions for their marks.
    if ((app.markingTarget?.page == pageId || app.feedbackShown(pageId).latest != null) &&
        source.blocks.any((b) => (b.worth ?? 0) > 0)) {
      rect = Rect.fromLTRB(rect.left, rect.top, rect.right + kPageMarkWidth + 24, rect.bottom);
    }
    final width = math.max(rect.width, _minWidth);
    return PageZoomScroll(
      key: ValueKey('read-only-$pageId'),
      content: Size(width, rect.height),
      decoration: BoxDecoration(
        color: s.canvas,
        border: Border.all(color: s.border),
        borderRadius: OnoteRadius.lgAll,
      ),
      child: SelectionArea(
        onSelectionChanged: (c) => app.setPageSelection(c?.plainText),
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: 0,
            top: 0,
            child: PortalContent(
                app: app, source: source, rect: rect, chain: [pageId]),
          ),
          Positioned(
            left: AppState.pageLeftMargin,
            top: 20,
            child: PageTitleView(
              key: ValueKey('title-$pageId'),
              app: app,
              width: width - AppState.pageLeftMargin * 2,
              readOnly: true,
            ),
          ),
        ]),
      ),
    );
  }
}

/// One line above a read-only page, saying why it can't be changed. Nothing
/// at all when it can.
class ReadOnlyBar extends StatelessWidget {
  const ReadOnlyBar({super.key, required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    final nb = app.notebookId;
    final why = nb == null ? null : app.readOnlyWhy(nb);
    if (why == null) return const SizedBox.shrink();
    final l = L.of(context);
    final s = context.surfaces;
    final handIn = handInShownFor(app.pageId) != null;
    final text = switch (why) {
      ReadOnlyWhy.viewOnly => handIn ? l.handoutShownAsHandedIn : l.readOnlyViewOnly,
      ReadOnlyWhy.noAccess => l.serverWhyNoAccess,
      ReadOnlyWhy.takenOver => l.serverWhyTakenOver,
      ReadOnlyWhy.movedHere => l.serverWhyMovedHere,
      ReadOnlyWhy.otherId => l.serverWhyOtherId,
      ReadOnlyWhy.other => l.readOnlyOther,
    };
    return Material(
      color: s.chrome2,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: OnoteSpace.x5, vertical: OnoteSpace.x3),
        child: Row(children: [
          Icon(Icons.visibility_outlined,
              size: OnoteIcon.sm, color: s.textSecondary),
          const SizedBox(width: OnoteSpace.x3),
          Expanded(
            child: Text(
              text,
              style: OnoteType.small.copyWith(color: s.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (handIn) HandInChip(app: app),
        ]),
      ),
    );
  }
}
