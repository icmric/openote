import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdfrx/pdfrx.dart';

import '../l10n/l10n.dart';
import '../media/pdf_open.dart';
import '../state/viewer_session.dart';
import '../theme/tokens.dart';
import 'icon_tap.dart';

/// What the viewer's toolbar and its pages share: the pages' controller, the
/// page being read, and the search. Lives above the pane so the buttons can sit
/// in the window's or panel's title row and still drive the pages below.
class ViewerControls extends ChangeNotifier {
  ViewerControls(this.session, Uint8List bytes)
      : ref = pdfBytesRef(bytes, sourceName: session.hash),
        page = ValueNotifier<int>(session.page + 1);

  final ViewerSession session;
  final PdfViewerController controller = PdfViewerController();

  /// One reference for the pages and for the strip beside them, so the file is
  /// opened once.
  final PdfDocumentRef ref;

  /// The page being read, one-based, for the strip's highlight.
  final ValueNotifier<int> page;

  /// Made once the viewer has a document: it cannot be made before.
  PdfTextSearcher? searcher;
  final TextEditingController query = TextEditingController();
  bool searching = false;

  /// The zoom last read, so a viewer that moves comes back as it was.
  double? zoom;

  /// A picture of the pages from just before the viewer moved, held in place
  /// until the new pages have drawn so nothing flashes blank.
  ui.Image? snapshot;
  /// Where the pages are drawn now (not a global key: a pane sliding out of
  /// one edge can still be alive beside the one sliding into another).
  BuildContext? paneContext;
  Timer? _clear;
  bool _gone = false;

  void attach(PdfViewerController c) {
    searcher ??= PdfTextSearcher(c)..addListener(notifyListeners);
    c.addListener(() {
      if (c.isReady) zoom = c.currentZoom;
    });
    // The pages draw within a moment of being ready; then the picture goes.
    _clear?.cancel();
    if (snapshot != null) {
      _clear = Timer(const Duration(milliseconds: 450), () {
        if (_gone) return;
        snapshot?.dispose();
        snapshot = null;
        notifyListeners();
      });
    }
  }

  /// Keeps a picture of the pages as they are now. Called just before a move.
  void capture() {
    final box = paneContext?.findRenderObject();
    if (box is! RenderRepaintBoundary || !box.attached) return;
    box.toImage(pixelRatio: 1).then((img) {
      if (_gone) {
        img.dispose();
        return;
      }
      snapshot?.dispose();
      snapshot = img;
    }, onError: (_) {});
  }

  void startSearch() {
    searching = true;
    notifyListeners();
  }

  void closeSearch() {
    query.clear();
    searcher?.resetTextSearch();
    searching = false;
    notifyListeners();
  }

  void wholePage() =>
      controller.goToPage(pageNumber: page.value, anchor: PdfPageAnchor.all);

  @override
  void dispose() {
    _gone = true;
    _clear?.cancel();
    snapshot?.dispose();
    searcher?.dispose();
    query.dispose();
    page.dispose();
    super.dispose();
  }
}

/// Owns a [ViewerControls] for as long as the viewer shows [session], and hands
/// the title-row buttons and the pages to [builder].
class ViewerHost extends StatefulWidget {
  const ViewerHost(
      {super.key,
      required this.session,
      required this.bytes,
      required this.builder});

  final ViewerSession session;
  final Uint8List bytes;
  final Widget Function(BuildContext context, Widget actions, Widget pane)
      builder;

  @override
  State<ViewerHost> createState() => _ViewerHostState();
}

class _ViewerHostState extends State<ViewerHost> {
  late final ViewerControls _controls = _make();

  /// Kept on the session, not here, so moving the viewer between floating and
  /// docked (a new host each time) keeps the open document, zoom and find.
  ViewerControls _make() {
    final s = widget.session;
    final have = s.controls;
    if (have is ViewerControls) return have;
    final c = ViewerControls(s, widget.bytes);
    s.controls = c;
    s.beforeMove = c.capture;
    s.release = () {
      s.controls = null;
      s.beforeMove = null;
      s.release = null;
      c.dispose();
    };
    return c;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controls,
        builder: (context, _) => widget.builder(
          context,
          ViewerActions(controls: _controls),
          PdfViewerPane(controls: _controls),
        ),
      );
}

/// Zoom, the whole page and find, as quiet icons for the title row. While
/// finding, the field takes their place.
class ViewerActions extends StatelessWidget {
  const ViewerActions({super.key, required this.controls});

  final ViewerControls controls;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final l = L.of(context);
    return ListenableBuilder(
      listenable: controls,
      builder: (context, _) {
        final c = controls;
        if (c.searching) {
          final shown = c.searcher?.matches.length ?? 0;
          final at = (c.searcher?.currentIndex ?? -1) + 1;
          // Takes the room the title can spare, at the right.
          return Expanded(
              flex: 2,
              child: Align(
                  alignment: Alignment.centerRight,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: TextField(
                          controller: c.query,
                          autofocus: true,
                          style: OnoteType.small,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: l.barFindOnPage,
                            border: InputBorder.none,
                          ),
                          onChanged: (v) => c.searcher?.startTextSearch(v),
                          onSubmitted: (_) => c.searcher?.goToNextMatch(),
                        ),
                      ),
                    ),
                    if (c.query.text.isNotEmpty)
                      Text('$at/$shown',
                          style: OnoteType.caption
                              .copyWith(color: s.textSecondary)),
                    IconTap(
                        icon: Icons.keyboard_arrow_up,
                        label: l.viewerPrevious,
                        onPressed: () => c.searcher?.goToPrevMatch()),
                    IconTap(
                        icon: Icons.keyboard_arrow_down,
                        label: l.commonNext,
                        onPressed: () => c.searcher?.goToNextMatch()),
                    IconTap(
                        icon: Icons.close,
                        label: l.commonClose,
                        onPressed: c.closeSearch),
                  ])));
        }
        return Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconTap(
                  icon: Icons.remove,
                  label: l.viewerZoomOut,
                  onPressed: () => c.controller.zoomDown()),
              IconTap(
                  icon: Icons.add,
                  label: l.viewerZoomIn,
                  onPressed: () => c.controller.zoomUp()),
              IconTap(
                  icon: Icons.fit_screen_outlined,
                  label: l.windowWholePage,
                  onPressed: c.wholePage),
              IconTap(
                  icon: Icons.search,
                  label: l.barFindOnPage,
                  onPressed: c.startSearch),
            ]);
      },
    );
  }
}

/// The PDF itself: the whole document with REAL text — select it, copy it —
/// because the pages in here are drawn by pdfium from the stored PDF, not from
/// the raster the canvas shows. The same pane fills the floating window and the
/// docked panel, so reading feels the same in either.
class PdfViewerPane extends StatelessWidget {
  const PdfViewerPane({super.key, required this.controls});

  final ViewerControls controls;

  /// Below this the strip would take too much of the page.
  static const _stripFrom = 420.0;
  static const _stripWidth = 92.0;

  @override
  Widget build(BuildContext context) {
    final snap = controls.snapshot;
    return Stack(fit: StackFit.expand, children: [
      _Capture(controls: controls, child: RepaintBoundary(child: _panes())),
      // The last picture, until the new pages are drawn.
      if (snap != null)
        IgnorePointer(
          child: RawImage(
              image: snap,
              fit: BoxFit.none,
              alignment: Alignment.topLeft,
              scale: 1),
        ),
    ]);
  }

  Widget _panes() {
    return LayoutBuilder(builder: (context, c) {
      final strip = c.maxWidth >= _stripFrom;
      return Row(children: [
        if (strip)
          SizedBox(
            width: _stripWidth,
            child: _PageStrip(
                documentRef: controls.ref,
                current: controls.page,
                controller: controls.controller),
          ),
        Expanded(child: _reader(wide: c.maxWidth > c.maxHeight * 1.2)),
      ]);
    });
  }

  /// [wide]: a short, wide space (the bottom dock), where fitting the width
  /// would show a sliver of a page, so the whole page is fitted instead.
  Widget _reader({required bool wide}) {
    return PdfViewer(
      controls.ref,
      controller: controls.controller,
      initialPageNumber: controls.session.page + 1,
      params: PdfViewerParams(
        onViewerReady: (document, controller) {
          controls.attach(controller);
        },
        pagePaintCallbacks: [
          (canvas, pageRect, page) => controls.searcher
              ?.pageTextMatchPaintCallback(canvas, pageRect, page),
        ],
        calculateInitialZoom: controls.zoom != null
            ? (document, controller, fitZoom, coverZoom) => controls.zoom!
            : wide
                ? (document, controller, fitZoom, coverZoom) => fitZoom
                : null,
        onPageChanged: (n) {
          controls.session.page = (n ?? 1) - 1;
          controls.page.value = n ?? 1;
        },
        // pdfrx already turns pages on PgUp/PgDn/Space, jumps with
        // Home/End, scrolls on the arrows and zooms on Ctrl+= /
        // Ctrl+- — but its key handler only listens while its own
        // focus node holds the keyboard, and that node defaults to
        // `autofocus: false` and is otherwise claimed only by a
        // POINTER landing in the viewer. So the whole set was
        // there and unreachable: open the reader by keyboard and
        // no key turned a page (phase-4 audit). One flag, and the
        // reader is usable the moment it opens.
        keyHandlerParams: const PdfViewerKeyHandlerParams(autofocus: true),
        // Selection is the point of this dialog existing.
        textSelectionParams: const PdfTextSelectionParams(enabled: true),
        // A wheel tick at the default 0.2 moved barely a fifth of a
        // screen — "scrolling doesn't take me very far". 1.0 is a
        // real scroll step.
        scrollByMouseWheel: 1.0,
        // And a draggable thumb for covering a 100-page deck in one
        // gesture — "nor is there a scroll bar to help moving large
        // amounts".
        viewerOverlayBuilder: (context, size, handleLinkTap) => [
          PdfViewerScrollThumb(
            controller: controls.controller,
            orientation: ScrollbarOrientation.right,
            thumbSize: const Size(28, 40),
            thumbBuilder: (context, thumbSize, pageNumber, controller) =>
                Container(
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: .85),
                borderRadius: OnoteRadius.lgAll,
              ),
              alignment: Alignment.center,
              child: Text(
                '${pageNumber ?? ''}',
                style: OnoteType.small
                    .copyWith(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tells [controls] where the pages are, so a picture can be taken of them.
class _Capture extends StatefulWidget {
  const _Capture({required this.controls, required this.child});
  final ViewerControls controls;
  final Widget child;

  @override
  State<_Capture> createState() => _CaptureState();
}

class _CaptureState extends State<_Capture> {
  @override
  void initState() {
    super.initState();
    widget.controls.paneContext = context;
  }

  @override
  void dispose() {
    if (widget.controls.paneContext == context) {
      widget.controls.paneContext = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A column of small pages down the side: see where you are, jump to any page.
/// Preview's best idea, and the quickest way round a 100-slide deck.
class _PageStrip extends StatelessWidget {
  const _PageStrip(
      {required this.documentRef,
      required this.current,
      required this.controller});

  final PdfDocumentRef documentRef;
  final ValueNotifier<int> current;
  final PdfViewerController controller;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final primary = Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: s.chrome2,
        border: Border(right: BorderSide(color: s.border)),
      ),
      child: PdfDocumentViewBuilder(
        documentRef: documentRef,
        builder: (context, document) {
          if (document == null) return const SizedBox.shrink();
          return ValueListenableBuilder<int>(
            valueListenable: current,
            builder: (context, now, _) => ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: OnoteSpace.x3),
              itemCount: document.pages.length,
              itemBuilder: (context, i) {
                final n = i + 1;
                return InkWell(
                  mouseCursor: WidgetStateMouseCursor.clickable,
                  onTap: () => controller.goToPage(pageNumber: n),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: OnoteSpace.x3, vertical: OnoteSpace.x2),
                    child: Column(children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: n == now ? primary : s.border,
                              width: n == now ? 2 : 1),
                        ),
                        child: PdfPageView(
                            document: document, pageNumber: n, maximumDpi: 72),
                      ),
                      const SizedBox(height: OnoteSpace.x1),
                      Text('$n',
                          style: OnoteType.caption.copyWith(
                              color:
                                  n == now ? s.textPrimary : s.textSecondary)),
                    ]),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
