import '../ui/touch_long_press.dart';
import '../editor/chart_block_view.dart';
import '../state/chart_ops.dart' show kChartSize;
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

import '../editor/board_block_view.dart';
import '../editor/code_block_view.dart';
import '../editor/block_atom_host.dart';
import '../editor/file_block_view.dart';
import '../editor/flashcard_block_view.dart';
import '../editor/graph_block_view.dart';
import '../editor/substitute_block_view.dart';
import '../editor/image_block_view.dart';
import '../editor/math_block_view.dart';
import '../editor/onote_text_editor.dart';
import '../editor/table_block_view.dart';
import '../editor/text_block_view.dart';
import '../markdown/md_render.dart';
import '../model/flow_look.dart' show flowArrowsAt;
import '../model/flowchart.dart' show withFramedArrows;
import '../model/models.dart';
import 'flow_view.dart';
import '../model/tags.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import '../theme/section_palette.dart' show sectionColorIn;
import '../ui/color_picker.dart';
import '../ui/hand_in_edit_dialog.dart';
import '../ui/marking_panel.dart' show PageMark;
import 'ink_painter.dart';

/// Live page embeds (transclusion) — EMBED-2…7, Data Model Spec §7.
///
/// **A portal is a pointer, never a copy.** The block stores `(pageId, target)`
/// and nothing else; every render reads the source page through
/// `readPageShared`, whose cache is invalidated per page on write. That is the
/// whole liveness story: an edit to the source page — a local save, an undo, a
/// sync pull — evicts the cached decode, the next rebuild reads fresh content,
/// and the host page rebuilds on exactly the notifications it already gets.
/// Nothing subscribes, nothing polls, nothing is stored twice.
///
/// **Deviations from spec §7, deliberate for v1:**
///  * `snapshotBlob` is not written. A snapshot is a copy — the thing this
///    feature was asked not to make — and for a SAME-notebook embed the source
///    is always local, so the resolution order collapses to live → tombstone.
///    Snapshots become worth their bytes when cross-notebook embeds land.
///  * The spatial target is a raw `rect`, which §7.1 marks *discouraged* in
///    favour of frames — but frames are not implemented yet, and the shape is
///    the spec's own, so a later frame upgrade is additive.
///
/// **Read-only is enforced structurally**, not by asking each view to behave.
/// Interaction is a PER-TYPE policy, drawn on one line: anything that
/// *navigates or plays* works, anything that *writes* cannot exist.
///
///  * Text renders through [MarkdownView] directly with only the safe
///    callbacks wired — wiki-links and web links navigate/open, while the
///    checkbox and tag mutators are simply not passed, so their gesture
///    handlers are never constructed (`onTap: null`, not "onTap ignored").
///  * File and video cards stay fully interactive: play, open, save-a-copy
///    are all reads of the source, and playing a lecture inside the window
///    is half the point of having one.
///  * Everything else — images, tables, code, equations, flashcards — sits
///    under its own [IgnorePointer]; none of it has a read-only interaction
///    worth the risk of the write path it also carries.
///
/// Two backstops behind the policy: the blocks handed to every view are DEEP
/// COPIES with `portal:`-prefixed ids, so even a view that mutates its block
/// in build cannot touch the shared page cache — and a self-embedded page can
/// never match `editingBlockId` and wake the text editor's session machinery
/// on a block that is only a picture of itself. A [SelectionArea] over the
/// whole window keeps its text selectable for copying.
class PortalRef {
  const PortalRef({required this.pageId, required this.wholePage, this.rect});

  final String pageId;
  final bool wholePage;

  /// The source-page region, when [wholePage] is false.
  final Rect? rect;

  /// Spec §7.1 shape: `content.ref = {notebookId, pageId, target:{kind,…}}`.
  static PortalRef? parse(Map<String, dynamic> content) {
    final ref = content['ref'];
    if (ref is! Map) return null;
    final pageId = ref['pageId'];
    if (pageId is! String || pageId.isEmpty) return null;
    // Cross-notebook refs are written by nothing yet; refuse rather than
    // misrender another notebook's ids against this one.
    if (ref['notebookId'] != null) return null;
    final target = ref['target'];
    if (target is! Map) return null;
    switch (target['kind']) {
      case 'page':
        return PortalRef(pageId: pageId, wholePage: true);
      case 'rect':
        final x = (target['x'] as num?)?.toDouble();
        final y = (target['y'] as num?)?.toDouble();
        final w = (target['w'] as num?)?.toDouble();
        final h = (target['h'] as num?)?.toDouble();
        if (x == null || y == null || w == null || h == null) return null;
        if (w < 8 || h < 8) return null;
        return PortalRef(
            pageId: pageId, wholePage: false, rect: Rect.fromLTWH(x, y, w, h));
      default:
        // block / range / frame targets are speced but unimplemented; an
        // embed written by a later build renders as a chip, not a crash.
        return null;
    }
  }

  /// The spec-shaped content for a new embed block.
  static Map<String, dynamic> contentFor(String pageId, {Rect? rect}) => {
        'ref': {
          'notebookId': null,
          'pageId': pageId,
          'target': rect == null
              ? {'kind': 'page'}
              : {
                  'kind': 'rect',
                  'x': rect.left,
                  'y': rect.top,
                  'w': rect.width,
                  'h': rect.height,
                },
        },
        'scale': 'fit',
      };
}

/// The source page as the portal is allowed to see it: deep copies, prefixed
/// ids, decoded strokes — derived once per change of the underlying
/// [PageData] and shared by every portal onto the same page.
class PortalSource {
  PortalSource._(this._raw, this.blocks);

  final PageData _raw;

  /// Deep-copied blocks with `portal:` ids. Safe to hand to any view.
  final List<Block> blocks;

  final Map<String, List<Stroke>> _strokes = {};

  /// Decoded strokes for one ink block, decoded once per source change.
  List<Stroke> strokesOf(Block b) => _strokes.putIfAbsent(
      b.id,
      () => [
            for (final sj in (b.content['strokes'] as List? ?? const []))
              if (sj is Map) Stroke.fromJson(sj.cast<String, dynamic>()),
          ]);

  static final Map<String, PortalSource> _cache = {};

  /// The derived view of [pageId], rebuilt only when `readPageShared` hands
  /// back a different object — its cache is invalidated per page on every
  /// write, so object identity IS the revision.
  static PortalSource of(AppState app, String pageId) {
    final raw = app.readPageShared(pageId);
    final key = '${app.notebookId}/$pageId';
    final hit = _cache[key];
    if (hit != null && identical(hit._raw, raw)) return hit;
    if (_cache.length > 64) _cache.clear();
    return _cache[key] = PortalSource._(raw, _safeCopies(raw.blocks));
  }

  /// **A page as it was at an earlier time**, for *Earlier versions*: the same
  /// safe copies, made from blocks that are on no page now. Not cached — each
  /// one is a different moment.
  factory PortalSource.ofBlocks(List<Block> blocks) =>
      PortalSource._(PageData(blocks, PageProps()), _safeCopies(blocks));

  static List<Block> _safeCopies(List<Block> blocks) => [
        for (final b in blocks)
          Block.fromJson((jsonDecode(jsonEncode(b.toJson())) as Map)
              .cast<String, dynamic>()
            ..['id'] = 'portal:${b.id}'),
      ];

  /// Drop everything, for tests that reuse page ids across repositories.
  @visibleForTesting
  static void resetCache() => _cache.clear();
}

/// The union extent of [blocks], for whole-page targets and the region picker.
/// Heights fall back to [AppState.estimatedHeight] — coarse, so callers pad.
Rect portalExtentOf(AppState app, List<Block> blocks) {
  var right = AppState.pageLeftMargin + 200.0, bottom = AppState.contentTop + 120.0;
  for (final b in withFramedArrows(blocks)) {
    final h = b.h ?? app.estimatedHeight(b);
    if (b.x + b.w > right) right = b.x + b.w;
    if (b.y + h > bottom) bottom = b.y + h;
  }
  return Rect.fromLTRB(0, 0, right + 24, bottom + 40);
}

Rect _blockRectOf(AppState app, Block b) =>
    Rect.fromLTWH(b.x, b.y, b.w, b.h ?? app.estimatedHeight(b));

/// Renders a [rect] region of a source page's blocks at logical page scale,
/// clipped, using the same content views as a normal page. The caller decides
/// how big it appears (usually through a [FittedBox]) and whether it can be
/// interacted with (the block view wraps this in [IgnorePointer]; the region
/// picker does not, because it wants nothing interactive at all and gets that
/// from its own gesture layer sitting on top).
///
/// [chain] is the embed ancestry — the host page and every embedded page
/// above this one — for cycle detection (§7.5): a source already in the chain
/// renders as a chip, and depth is capped at 3 as the backstop.
class PortalContent extends StatelessWidget {
  const PortalContent({
    super.key,
    required this.app,
    required this.source,
    required this.rect,
    required this.chain,
  });

  final AppState app;
  final PortalSource source;
  final Rect rect;
  final List<String> chain;

  static const int maxDepth = 3;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Only what the window can show. The clip would hide the rest anyway;
    // not building it is what keeps a small window onto a huge page cheap.
    final visible = <Block>[];
    final strokes = <Stroke>[];
    for (final b in source.blocks) {
      if (b.type == BlockType.connector) continue; // drawn by the layer below
      if (!rect.overlaps(_blockRectOf(app, b).inflate(4))) continue;
      if (b.type == BlockType.ink) {
        strokes.addAll(source.strokesOf(b));
      } else {
        visible.add(b);
      }
    }
    visible.sort((a, b) => a.z.compareTo(b.z));

    // Just under the lowest shape, as on the page itself.
    final arrowsAt = flowArrowsAt(visible);
    final arrows = source.blocks.any((b) => b.type == BlockType.connector)
        ? Positioned.fill(
            child: IgnorePointer(
                child: FlowLayer(
                    app: app,
                    blocks: source.blocks,
                    visible: rect,
                    live: false)))
        : null;

    // The inner surface is laid out at full page coordinates and shifted so
    // that `rect.topLeft` lands at the window's origin — the same page the
    // editor lays out, seen through a hole.
    final surfaceW = rect.right + 100, surfaceH = rect.bottom + 100;
    return SizedBox(
      width: rect.width,
      height: rect.height,
      child: ClipRect(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -rect.left,
              top: -rect.top,
              child: SizedBox(
                width: surfaceW,
                height: surfaceH,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final (i, b) in visible.indexed) ...[
                      if (i == arrowsAt && arrows != null) arrows,
                      if (_marksOn && (b.worth ?? 0) > 0)
                        Positioned(
                          // One column to the right of the widest question, so the marks line up.
                          left: visible
                                  .where((x) => (x.worth ?? 0) > 0)
                                  .map((x) =>
                                      x.x +
                                      (x.type == BlockType.text
                                          ? TextBlockView.autoWidth(x, dark: dark)
                                          : x.w))
                                  .reduce(math.max) +
                              12,
                          top: b.y,
                          child: PageMark(
                              app: app,
                              block: Block.fromJson({...b.toJson(), 'id': _rawId(b)}),
                              page: chain.first),
                        ),
                      Positioned(
                        left: b.x,
                        top: b.y,
                        // A box's chosen fill travels with it into the window
                        // — BlockView draws it on the source page, so a
                        // window that dropped it would not look like the page
                        // it claims to show.
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color:
                                onoteColorFromHex(b.content['bg'] as String?) ??
                                    Colors.transparent,
                            borderRadius: OnoteRadius.xlAll,
                          ),
                          child: _withLateMark(context, b, _contentFor(context, b, dark), dark),
                        ),
                      ),
                    ],
                    if (arrowsAt == visible.length && arrows != null) arrows,
                    // After the boxes, as on the page itself: handwriting goes
                    // on top of what it is written on, or a slide hides it.
                    if (strokes.isNotEmpty)
                      Positioned(
                        left: 0,
                        top: 0,
                        child: CustomPaint(
                          size: Size.zero,
                          painter: InkPainter(strokes,
                              autoColor: context.surfaces.textStrong,
                              // …except over a picture or a slide, which
                              // brings its own white page with it.
                              documentRects: [
                                for (final b in visible)
                                  if (AppState.isDocument(b))
                                    _blockRectOf(app, b),
                              ],
                              overDocument: OnoteColors.inkOnDocument),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The page being shown as handed in, when this is it (the top page, never a window onto another).
  String? get _handInPage {
    if (chain.length != 1 || handInShownFor(chain.first) == null) return null;
    return chain.first;
  }

  /// Marks are drawn beside the questions of the top page when it is being marked, or has marks sent for it.
  bool get _marksOn =>
      chain.length == 1 &&
      (app.markingTarget?.page == chain.first ||
          app.feedbackShown(chain.first).latest != null);

  static String _rawId(Block b) =>
      b.id.startsWith('portal:') ? b.id.substring('portal:'.length) : b.id;

  /// A box done after hand-in gets the brass frame and its label, as on the editing page.
  Widget _withLateMark(BuildContext context, Block b, Widget child, bool dark) {
    final page = _handInPage;
    if (chain.length == 1 && app.notedWholeBox(chain.first, _rawId(b))) {
      // A note on the whole box: the highlight is the note, so the box's edge takes the note's tint.
      child = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: .5), width: 2),
        ),
        child: child,
      );
    }
    if (page == null) return child;
    final added = lateMarkOf(page, _rawId(b));
    if (added == null) return child;
    final brass = sectionColorIn(context, 'brass');
    final fill = context.surfaces.canvas;
    return Stack(clipBehavior: Clip.none, children: [
      DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: brass, width: 1.5),
        ),
        child: child,
      ),
      Positioned(
        top: -11,
        right: 8,
        child: HandInTag(app: app, blockId: _rawId(b), fill: fill, edge: brass, added: added),
      ),
    ]);
  }

  /// The same dispatch as `BlockView`, minus the chrome, applying the
  /// interaction policy from the class comment: navigation and playback live,
  /// every write path structurally absent.
  Widget _contentFor(BuildContext context, Block b, bool dark) {
    switch (b.type) {
      case BlockType.text:
        // MarkdownView directly, BYPASSING both TextBlockView (whose State
        // owns edit-session lifecycle keyed on `editingBlockId`) and the
        // engine's buildReadOnly (which wires the checkbox/tag MUTATORS to
        // the app). Only the safe callbacks exist here: wiki-links navigate,
        // web links open through their own PlatformOpen allow-list, images
        // resolve. A checkbox with no callback is built with `onTap: null`.
        final w = TextBlockView.autoWidth(b, dark: dark);
        return SizedBox(
          width: w,
          child: Padding(
            padding: TextBlockView.insetFor(b),
            child: MarkdownView(
              text: OnoteEditors.active.deserialize(b.content),
              baseStyle: TextBlockView.baseStyle(b,
                  dark: dark, ink: context.surfaces.textPrimary),
              onWikiLink: (label, id) => app.openWikiLink(label, id),
              imageResolver: (src) {
                final nb = app.notebookId;
                if (nb == null || !src.startsWith('sha256:')) return null;
                return app.blob(src);
              },
              // A table in the paragraph is drawn, and is not editable
              // through a window: a window is a view of another page, and
              // every callback on this one is a read.
              atomHost: readingAtomHost(b, app: app, resolveImage: (src) {
                final nb = app.notebookId;
                if (nb == null || !src.startsWith('sha256:')) return null;
                return app.blob(src);
              }),
              // Tags are shown (they are part of how the page looks) but not
              // toggleable: no onToggleTag, no onToggleCheckbox.
              tagsByLine: NoteTag.byLine(b.content),
              noted: chain.length == 1 ? app.notedRangesFor(chain.first, _rawId(b)) : const [],
              notedColor: Theme.of(context).colorScheme.primary.withValues(alpha: .28),
              late: _handInPage == null ? const [] : lateRangesFor(_handInPage, _rawId(b)),
              lateColor: _handInPage == null || lateRangesFor(_handInPage, _rawId(b)).isEmpty
                  ? null
                  : sectionColorIn(context, 'brass'),
            ),
          ),
        );
      case BlockType.math:
        // Self-sizing, exactly as BlockView renders it in read mode.
        return IgnorePointer(child: MathBlockView(block: b, app: app));
      case BlockType.image:
        return IgnorePointer(
            child: SizedBox(width: b.w, child: ImageBlockView(block: b, app: app)));
      case BlockType.code:
        return IgnorePointer(
            child: SizedBox(width: b.w, child: CodeBlockView(block: b, app: app)));
      case BlockType.table:
        return IgnorePointer(
            child: SizedBox(width: b.w, child: TableBlockView(block: b, app: app)));
      case BlockType.file:
        // Interactive on purpose: playing a lecture recording or opening an
        // attachment READS the source page, and doing it in place is what the
        // user asked windows for. Every control on this card is a read.
        //
        // Height as well as width: a video poster card has no intrinsic
        // height (BlockView normally imposes the block's), so width alone
        // collapsed it to its play icon — "the player bar appears however
        // the box outlining the video isn't there, and clicking play doesn't
        // work". Plain attachments carry h == null and keep sizing to their
        // content.
        return SizedBox(
            width: b.w, height: b.h, child: FileBlockView(block: b, app: app));
      case BlockType.flashcard:
        return IgnorePointer(
            child: SizedBox(
                width: b.w, child: FlashcardBlockView(block: b, app: app)));
      case BlockType.chart:
        return SizedBox(
            width: b.w,
            height: b.h ?? kChartSize.height,
            child: Semantics(
                container: true,
                label: chartLabel(L.of(context), b),
                child: ChartBlockView(block: b)));
      case BlockType.graph:
        return GraphBlockView(block: b, app: app);
      case BlockType.substitute:
        return SubstituteBlockView(block: b, app: app);
      case BlockType.board:
        // A picture of a board: dragging cards through a window would be a
        // write to the source page.
        return IgnorePointer(
            child: SizedBox(width: b.w, child: BoardBlockView(block: b, app: app)));
      case BlockType.shape:
        return IgnorePointer(
            child: Semantics(
                container: true,
                label: flowShapeLabel(L.of(context), b),
                excludeSemantics: true,
                child: FlowShapeView(block: b, child: flowWords(context, b, app.blob))));
      case BlockType.embed:
        return _nested(context, b);
      default:
        return const SizedBox.shrink();
    }
  }

  /// An embed inside an embed. Renders live down to [maxDepth], then chips —
  /// and a page already on the chain chips immediately, which is what makes
  /// A-embeds-B-embeds-A terminate on screen and in export alike.
  Widget _nested(BuildContext context, Block b) {
    final ref = PortalRef.parse(b.content);
    if (ref == null) return _chip(context, Icons.crop_free, 'window');
    if (chain.contains(ref.pageId)) {
      return _chip(context, Icons.all_inclusive, 'circular window');
    }
    if (chain.length >= maxDepth) {
      return _chip(context, Icons.layers_outlined, portalTitle(app, ref.pageId));
    }
    // A window inside a window onto a page with a passcode stays shut: there
    // is no unlocking from inside something read-only. (Bug 33.)
    if (!app.windowShows(ref.pageId)) {
      return _chip(context, Icons.lock_outline, portalTitle(app, ref.pageId));
    }
    final src = PortalSource.of(app, ref.pageId);
    final rect = ref.wholePage ? portalExtentOf(app, src.blocks) : ref.rect!;
    final h = b.w * (rect.height / rect.width);
    return Container(
      width: b.w,
      height: h,
      decoration: _portalBorder(context),
      clipBehavior: Clip.antiAlias,
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.topLeft,
        child: PortalContent(
          app: app,
          source: src,
          rect: rect,
          chain: [...chain, ref.pageId],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: _portalBorder(context),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: OnoteIcon.mark, color: context.surfaces.textDisabled),
          const SizedBox(width: 4),
          Text(label,
              style: OnoteType.caption.copyWith(
                      color: context.surfaces.textDisabled)),
        ]),
      );
}

BoxDecoration _portalBorder(BuildContext context) {
  return BoxDecoration(
    borderRadius: OnoteRadius.mdAll,
    border:
        Border.all(color: Theme.of(context).colorScheme.outline),
  );
}

/// The source page's current title, surviving rename because the ref is by id
/// (EMBED-5); a title the tree no longer has means the recycle bin or a purge.
String portalTitle(AppState app, String pageId) {
  final n = app.node(pageId);
  if (n == null) return app.strings.windowDeletedPage;
  return n.title.isEmpty ? app.strings.defaultPageName : n.title;
}

/// Is [pageId] still a live page in the tree?
bool portalSourceLive(AppState app, String pageId) => app.node(pageId) != null;

/// The embed block's content view: a badge naming the source, and underneath
/// it the live region — read-only, text-selectable, aspect-locked to the
/// region so resizing the block zooms the window instead of distorting it.
class PortalBlockView extends StatelessWidget {
  const PortalBlockView(
      {super.key,
      required this.block,
      required this.app,
      this.onMenu,
      this.onUnlock});

  final Block block;
  final AppState app;

  /// Ask for the passcode of the page this window shows (bug 33). A callback
  /// for the same reason as [onMenu]: the dialog is under `ui/`.
  final Future<bool> Function(String pageId)? onUnlock;

  /// **Right-click inside the window, not only on its bar.**
  ///
  /// The owner: *"if i right click the box bar it will give me the option to
  /// turn it into a page link, but not if i right click the window itself, i
  /// would like it to appear there."*
  ///
  /// The block's own body handler never saw it. A window wraps its content in
  /// a `SelectionArea` so the text inside can be copied, and `SelectableRegion`
  /// registers its own secondary-tap recogniser for the selection toolbar —
  /// which, being nearer the pointer than the block's, wins the arena and
  /// swallows the click.
  ///
  /// Taken as a callback rather than calling `showBlockMenu` here: this file
  /// is under `canvas/` and that menu is under `ui/`, which already imports
  /// this one for [PortalRef]. An import back the other way would close the
  /// loop for a single call.
  final void Function(Offset globalPosition)? onMenu;

  @override
  Widget build(BuildContext context) {
    final ref = PortalRef.parse(block.content);
    if (ref == null) {
      return _fallback(context, Icons.crop_free, L.of(context).windowNewer);
    }
    final live = portalSourceLive(app, ref.pageId);
    // **Before anything of the source is read** (v1.0.2 bug 33). A window
    // onto a page with a passcode shows a lock until the passcode is given,
    // and asks again on every visit to this page.
    if (!app.windowShows(ref.pageId)) {
      if (!live) {
        return _fallback(
            context, Icons.link_off, L.of(context).windowPageDeleted);
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Badge(
            title: portalTitle(app, ref.pageId),
            live: live,
            onOpen: () => app.selectPage(ref.pageId),
          ),
          _LockedWindow(
              onUnlock:
                  onUnlock == null ? null : () => onUnlock!(ref.pageId)),
        ],
      );
    }
    final src = PortalSource.of(app, ref.pageId);
    if (!live && src.blocks.isEmpty) {
      // Hard-gone: no tree node and no mirror. EMBED-6's tombstone, minus the
      // snapshot we deliberately do not keep.
      return _fallback(
          context, Icons.link_off, L.of(context).windowPageDeleted);
    }
    // Self-embed and cycles: the host page is the root of the chain.
    final hostPage = app.pageId;
    if (hostPage != null && ref.pageId == hostPage && ref.wholePage) {
      // A whole-page window onto its own page recurses by construction —
      // its extent includes itself. A region of its own page is fine.
      return _fallback(
          context, Icons.all_inclusive, L.of(context).windowOwnPage);
    }
    final rect = ref.wholePage ? portalExtentOf(app, src.blocks) : ref.rect!;
    if (rect.width < 8 || rect.height < 8) {
      return _fallback(
          context, Icons.crop_free, L.of(context).windowNothingYet);
    }

    final title = portalTitle(app, ref.pageId);
    final content = RepaintBoundary(
      // No blanket pointer-blocker here — interactivity is decided per block
      // type inside PortalContent (see the class comment): links navigate,
      // videos play, and nothing that writes is ever constructed. The
      // SelectionArea keeps the windowed text selectable for copying.
      child: SelectionArea(
        // Inside the SelectionArea, so this recogniser sits NEARER the pointer
        // than the one that was eating the click. Opaque, because the whole
        // window should answer a right-click, including the parts of it that
        // are blank page.
        child: TouchLongPress(onMenu: onMenu, child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onSecondaryTapUp:
              onMenu == null ? null : (d) => onMenu!(d.globalPosition),
          child: ClipRect(
            child: FittedBox(
              fit: BoxFit.contain,
              alignment: Alignment.topLeft,
              child: PortalContent(
                app: app,
                source: src,
                rect: rect,
                chain: [if (hostPage != null) hostPage, ref.pageId],
              ),
            ),
          ),
        )),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Badge(
          title: title,
          live: live,
          onOpen: () => app.selectPage(ref.pageId),
        ),
        // Aspect-locked to the region: the block stores only a width, height
        // follows, and the one resize handle zooms the whole window.
        AspectRatio(
          aspectRatio: rect.width / rect.height,
          child: live ? content : Opacity(opacity: .5, child: content),
        ),
      ],
    );
  }

  Widget _fallback(BuildContext context, IconData icon, String message) =>
      Padding(
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          Icon(icon, size: OnoteIcon.sm, color: context.surfaces.textDisabled),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: OnoteType.small.copyWith(
                        color: context.surfaces.textDisabled)),
          ),
        ]),
      );
}

/// Where a window onto a page with a passcode would show the page (bug 33).
///
/// The title stays on the badge above, as the navigator shows it; what is
/// behind the passcode does not appear until it is given.
class _LockedWindow extends StatelessWidget {
  const _LockedWindow({required this.onUnlock});

  final VoidCallback? onUnlock;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_outline,
              size: OnoteIcon.touch, color: context.surfaces.textDisabled),
          const SizedBox(height: 6),
          Text(L.of(context).windowHasPasscode,
              textAlign: TextAlign.center,
              style: OnoteType.small.copyWith(
                      color: context.surfaces.textDisabled)),
          if (onUnlock != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onUnlock,
              icon: const Icon(Icons.lock_open_outlined, size: OnoteIcon.sm),
              label: Text(L.of(context).shellUnlock),
            ),
          ],
        ]),
      );
}

/// The quiet source badge (EMBED-3/4): names the page, opens it on click —
/// the one interactive surface a portal has.
class _Badge extends StatelessWidget {
  const _Badge({required this.title, required this.live, required this.onOpen});

  final String title;
  final bool live;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final color = live
        ? context.surfaces.textPrimary
        : context.surfaces.textDisabled;
    return Tooltip(
      message: live
          ? L.of(context).windowOpen(title)
          : L.of(context).windowInBin,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        onTap: live ? onOpen : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Row(children: [
            Icon(Icons.open_in_new, size: OnoteIcon.mark, color: color),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                live ? title : L.of(context).windowDeletedTitle(title),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: OnoteType.caption.copyWith(
                        fontWeight: FontWeight.w500, color: color),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
