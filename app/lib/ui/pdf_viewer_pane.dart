import 'dart:typed_data';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../canvas/trackpad_pinch.dart';
import '../l10n/l10n.dart';
import '../media/pdf_open.dart';
import '../state/viewer_session.dart';
import '../theme/tokens.dart';
import 'icon_tap.dart';

/// What the viewer's toolbar and its pages share: the pages' controller, the
/// page being read, and the search. Lives above the pane so the buttons can sit
/// in the window's or panel's title row and still drive the pages below.
/// Pages in rows of [cols], each row centred, a [margin] round every page.
/// One column is the viewer's own layout, so this is only used for more.
PdfPageLayout viewerGridLayout(List<PdfPage> pages, double margin, int cols) {
  final rects = <Rect>[];
  final rows = <List<PdfPage>>[
    for (var i = 0; i < pages.length; i += cols)
      pages.sublist(i, i + cols > pages.length ? pages.length : i + cols)
  ];
  double rowWidth(List<PdfPage> r) =>
      r.fold<double>(margin, (w, p) => w + p.width + margin);
  final width =
      rows.fold<double>(0, (w, r) => rowWidth(r) > w ? rowWidth(r) : w);
  var y = margin;
  for (final r in rows) {
    final h = r.fold<double>(0, (m, p) => p.height > m ? p.height : m);
    var x = (width - rowWidth(r)) / 2 + margin;
    for (final p in r) {
      rects.add(Rect.fromLTWH(x, y + (h - p.height) / 2, p.width, p.height));
      x += p.width + margin;
    }
    y += h + margin;
  }
  return PdfPageLayout(pageLayouts: rects, documentSize: Size(width, y));
}

/// How many pages fit side by side in [width]: none narrower than [_minPage].
int viewerColumns(double width) => (width / _minPage).floor().clamp(1, 6);
const _minPage = 340.0;

class ViewerControls extends ChangeNotifier {
  ViewerControls(this.session, Uint8List bytes)
      : ref = pdfBytesRef(bytes, sourceName: session.hash),
        page = ValueNotifier<int>(session.page + 1);

  final ViewerSession session;

  /// The pages' controller. It belongs to the pane on screen, so a viewer that
  /// moves (a new pane) gets a new one: one controller shared by two panes lets
  /// the old pane's disposal undo the new one, and the buttons stop working.
  PdfViewerController controller = PdfViewerController();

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

  /// A new pane has taken over: its controller replaces the last, and the
  /// search starts over on it once the pages are ready.
  void useController(PdfViewerController c) {
    if (identical(controller, c)) return;
    searcher?.dispose();
    searcher = null;
    controller = c;
  }

  void attach(PdfViewerController c) {
    if (!identical(controller, c)) return;
    searcher ??= PdfTextSearcher(c)..addListener(notifyListeners);
    c.addListener(() {
      if (!c.isReady) return;
      // A zoom nobody here asked for is the person's: keep it from now on.
      final last = zoom;
      if (!_refitting && last != null && (c.currentZoom - last).abs() > .002) {
        manualZoom = true;
      }
      zoom = c.currentZoom;
      _checkFocus(c);
    });
    if (searching && query.text.isNotEmpty) searchFor(query.text);
    notifyListeners();
  }

  /// Zoomed well past fitting the row of pages: show one page. Zoomed back out
  /// well past fitting that one page: let the row come back. The two limits are
  /// apart, so the change of layout cannot undo itself.
  void _checkFocus(PdfViewerController c) {
    if (c.documentSize.width <= 0) return;
    final ratio = c.currentZoom / (c.viewSize.width / c.documentSize.width);
    if (!focusOne && columns > 1 && manualZoom && ratio > 1.25) {
      focusOne = true;
      notifyListeners();
    } else if (focusOne && manualZoom && ratio < .7) {
      focusOne = false;
      notifyListeners();
    }
  }

  /// True once the person has zoomed by hand: the pages then keep their zoom
  /// as the panel is resized, instead of refitting to its width.
  bool manualZoom = false;
  bool _refitting = false;

  /// Pages across (see [viewerColumns]) and whether the person has zoomed in
  /// far enough that one page is shown instead.
  int columns = 1;
  bool focusOne = false;

  /// Fits the pages to the width of the panel, unless the person has zoomed.
  Future<void> refit() async {
    final c = controller;
    if (manualZoom || !c.isReady) return;
    final doc = c.documentSize;
    if (doc.width <= 0) return;
    final to = (c.viewSize.width / doc.width).clamp(c.minScale, 8.0);
    if ((to - c.currentZoom).abs() < .002) return;
    _refitting = true;
    try {
      await c.zoomOnLocalPosition(
          localPosition: Offset(c.viewSize.width / 2, 0),
          newZoom: to,
          duration: Duration.zero);
    } finally {
      _refitting = false;
    }
    zoom = c.currentZoom;
  }

  /// Starts (or restarts) the search for [text] on this pane's pages.
  void searchFor(String text) => searcher
      ?.startTextSearch(viewerSearchPattern(text), searchImmediately: true);

  /// Zooms by [factor] about the middle of what is showing.
  void zoomBy(double factor) {
    final c = controller;
    if (!c.isReady) return;
    final to = (c.currentZoom * factor).clamp(c.minScale, 8.0);
    c.zoomOnLocalPosition(
        localPosition: c.viewSize.center(Offset.zero), newZoom: to);
  }

  /// The find field's focus. The pages take the keyboard for PgUp and PgDn,
  /// so the field has to ask for it once it is on screen.
  final FocusNode findFocus = FocusNode();

  void startSearch() {
    searching = true;
    notifyListeners();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (searching) findFocus.requestFocus();
    });
  }

  void closeSearch() {
    query.clear();
    searcher?.resetTextSearch();
    searching = false;
    notifyListeners();
  }

  void wholePage() {
    manualZoom = false;
    if (focusOne) {
      focusOne = false;
      notifyListeners();
    }
    controller.goToPage(pageNumber: page.value, anchor: PdfPageAnchor.all);
  }

  @override
  void dispose() {
    searcher?.dispose();
    query.dispose();
    findFocus.dispose();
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
    s.release = () {
      s.controls = null;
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

/// Zoom, the whole page and find, as quiet icons for the title row. Find opens
/// its own bar below, so these stay where they are.
class ViewerActions extends StatelessWidget {
  const ViewerActions({super.key, required this.controls});

  final ViewerControls controls;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return ListenableBuilder(
      listenable: controls,
      builder: (context, _) {
        final c = controls;
        return Wrap(alignment: WrapAlignment.end, children: [
          IconTap(
              icon: Icons.remove,
              label: l.viewerZoomOut,
              onPressed: () => c.zoomBy(1 / 1.25)),
          IconTap(
              icon: Icons.add,
              label: l.viewerZoomIn,
              onPressed: () => c.zoomBy(1.25)),
          IconTap(
              icon: Icons.fit_screen_outlined,
              label: l.windowWholePage,
              onPressed: c.wholePage),
          IconTap(
              icon: Icons.search,
              label: l.barFindOnPage,
              onPressed: c.searching ? c.closeSearch : c.startSearch),
        ]);
      },
    );
  }
}

/// The find bar: the whole width, just under the toolbar, with the count and
/// the arrows between matches (Enter goes to the next).
/// What the find bar looks for. A PDF keeps a line break where the text
/// wrapped, so a phrase has to match across one. Any run of spaces in what
/// was typed matches any run of white space in the page, and case is ignored.
Pattern viewerSearchPattern(String text) {
  final words = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return '';
  return RegExp(words.map(RegExp.escape).join(r'\s+'), caseSensitive: false);
}

class _FindBar extends StatelessWidget {
  const _FindBar({required this.controls});

  final ViewerControls controls;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final l = L.of(context);
    final c = controls;
    final shown = c.searcher?.matches.length ?? 0;
    final at = (c.searcher?.currentIndex ?? -1) + 1;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: s.chrome2,
        border: Border(bottom: BorderSide(color: s.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: OnoteSpace.x4, vertical: OnoteSpace.x1),
        child: Row(children: [
          Icon(Icons.search, size: OnoteIcon.sm, color: s.textSecondary),
          const SizedBox(width: OnoteSpace.x2),
          Expanded(
            child: TextField(
              key: const ValueKey('viewer-find'),
              controller: c.query,
              focusNode: c.findFocus,
              style: OnoteType.small,
              decoration: InputDecoration(
                isDense: true,
                hintText: l.barFindOnPage,
                border: InputBorder.none,
              ),
              onChanged: c.searchFor,
              onSubmitted: (_) => c.searcher?.goToNextMatch(),
            ),
          ),
          if (c.query.text.isNotEmpty)
            Text('$at/$shown',
                style: OnoteType.caption.copyWith(color: s.textSecondary)),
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
        ]),
      ),
    );
  }
}

/// The PDF itself: the whole document with REAL text — select it, copy it —
/// because the pages in here are drawn by pdfium from the stored PDF, not from
/// the raster the canvas shows. The same pane fills the floating window and the
/// docked panel, so reading feels the same in either.
class PdfViewerPane extends StatefulWidget {
  const PdfViewerPane({super.key, required this.controls});

  /// Off, the viewer's own pinch handling is back (what it was before the
  /// Windows touchpad fix), for a test that shows the fix is the cause.
  @visibleForTesting
  static bool readsPinch = true;

  final ViewerControls controls;

  @override
  State<PdfViewerPane> createState() => _PdfViewerPaneState();
}

class _PdfViewerPaneState extends State<PdfViewerPane> {
  /// This pane's own controller (see [ViewerControls.controller]).
  final PdfViewerController _controller = PdfViewerController();

  ViewerControls get controls => widget.controls;

  /// Below this the strip would take too much of the page.
  static const _stripFrom = 420.0;
  static const _stripWidth = 92.0;

  @override
  void initState() {
    super.initState();
    controls.useController(_controller);
  }

  @override
  void dispose() {
    // A newer pane may already have taken over; only let go of what is ours.
    if (identical(controls.controller, _controller)) {
      controls.searcher?.dispose();
      controls.searcher = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ListenableBuilder(
        listenable: controls,
        builder: (context, _) => controls.searching
            ? _FindBar(controls: controls)
            : const SizedBox.shrink(),
      ),
      Expanded(
          child: ListenableBuilder(
              listenable: controls, builder: (context, _) => _panes())),
    ]);
  }

  double? _lastWidth;

  Widget _panes() {
    return LayoutBuilder(builder: (context, c) {
      final strip = c.maxWidth >= _stripFrom;
      final readerWidth = c.maxWidth - (strip ? _stripWidth : 0);
      // Pages side by side where there is room (up to six), one when zoomed in.
      final cols = controls.focusOne ? 1 : viewerColumns(readerWidth);
      final relayout = cols != controls.columns;
      controls.columns = cols;
      // Resized: the pages follow the width, as they would on first opening,
      // unless the person has set the zoom themselves.
      final resized =
          _lastWidth != null && (c.maxWidth - _lastWidth!).abs() > .5;
      _lastWidth = c.maxWidth;
      if (relayout || resized) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (relayout && controls.controller.isReady) {
            controls.controller.invalidate();
          }
          if (relayout && controls.focusOne) controls.manualZoom = false;
          controls.refit();
        });
      }
      return Row(children: [
        if (strip)
          SizedBox(
            width: _stripWidth,
            child: _PageStrip(
                documentRef: controls.ref,
                current: controls.page,
                controller: _controller),
          ),
        Expanded(child: _reader()),
      ]);
    });
  }

  Widget _reader() {
    // A touchpad pinch is read here, not by the viewer. On Windows the pinch
    // arrives with a shift that already stands for zooming about the cursor,
    // and the viewer zooms about the cursor as well, so the page slid away
    // towards the bottom right as it grew. The viewer drops pinches when its
    // own scaling is off, and two-finger scrolling still moves it. A touch
    // screen's pinch is read here too, so it keeps working.
    if (!PdfViewerPane.readsPinch) return _viewer();
    return Listener(
      // Fingers on a touch screen pinch about the point between them.
      onPointerDown: (e) {
        if (e.kind != PointerDeviceKind.touch) return;
        _touch.down(e.pointer, e.localPosition);
        if (_touch.active) {
          _touchFrom = controls.controller.isReady
              ? controls.controller.currentZoom
              : null;
          _touchFocal = _touch.focal;
        }
      },
      onPointerMove: (e) {
        if (e.kind != PointerDeviceKind.touch) return;
        _touch.move(e.pointer, e.localPosition);
        final c = controls.controller;
        final from = _touchFrom;
        final before = _touchFocal;
        if (!_touch.active || from == null || before == null || !c.isReady) {
          return;
        }
        final focal = _touch.focal;
        _touchFocal = focal;
        // Fingers that have not changed their distance are an ordinary
        // two-finger drag, which the viewer already follows.
        if ((_touch.scale - 1).abs() < 1e-9) return;
        // Zoom about where the fingers were, then carry the page along by how
        // far the middle between them moved, so both fingers dragging
        // together drag the page.
        c
            .zoomOnLocalPosition(
          localPosition: before,
          newZoom: (from * _touch.scale).clamp(c.minScale, 8.0),
          duration: Duration.zero,
        )
            .then((_) {
          if (focal == before) return;
          c.goTo(
              Matrix4.translationValues(
                      focal.dx - before.dx, focal.dy - before.dy, 0) *
                  c.value,
              duration: Duration.zero);
        });
      },
      onPointerUp: (e) => _touch.up(e.pointer),
      onPointerCancel: (e) => _touch.up(e.pointer),
      onPointerPanZoomStart: (_) {
        _pinchFrom = controls.controller.isReady
            ? controls.controller.currentZoom
            : null;
        _pinch.start();
      },
      onPointerPanZoomUpdate: (e) {
        final c = controls.controller;
        final from = _pinchFrom;
        if (from == null || !c.isReady) return;
        if (_pinch.read(e).by == null) return;
        c.zoomOnLocalPosition(
          localPosition: e.localPosition,
          newZoom: (from * e.scale).clamp(c.minScale, 8.0),
          duration: Duration.zero,
        );
      },
      child: _viewer(),
    );
  }

  final TrackpadPinch _pinch = TrackpadPinch();
  double? _pinchFrom;
  final TouchPinch _touch = TouchPinch();
  double? _touchFrom;
  Offset? _touchFocal;

  Widget _viewer() {
    return PdfViewer(
      controls.ref,
      controller: _controller,
      initialPageNumber: controls.session.page + 1,
      params: PdfViewerParams(
        scaleEnabled: !PdfViewerPane.readsPinch,
        onViewerReady: (document, controller) {
          controls.attach(controller);
        },
        pagePaintCallbacks: [
          (canvas, pageRect, page) => controls.searcher
              ?.pageTextMatchPaintCallback(canvas, pageRect, page),
        ],
        calculateInitialZoom: controls.zoom != null
            ? (document, controller, fitZoom, coverZoom) => controls.zoom!
            : null,
        layoutPages: controls.columns > 1
            ? (pages, params) =>
                viewerGridLayout(pages, params.margin, controls.columns)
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
            controller: _controller,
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
