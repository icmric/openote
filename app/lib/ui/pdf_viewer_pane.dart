import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../media/pdf_open.dart';
import '../state/viewer_session.dart';
import '../theme/tokens.dart';

/// The PDF itself: the whole document with REAL text — select it, copy it —
/// because the pages in here are drawn by pdfium from the stored PDF, not from
/// the raster the canvas shows. The same pane fills the floating window and the
/// docked panel, so reading feels the same in either.
class PdfViewerPane extends StatefulWidget {
  const PdfViewerPane({super.key, required this.session, required this.bytes});

  final ViewerSession session;
  final Uint8List bytes;

  @override
  State<PdfViewerPane> createState() => _PdfViewerPaneState();
}

class _PdfViewerPaneState extends State<PdfViewerPane> {
  final PdfViewerController _controller = PdfViewerController();

  /// One reference for the pages and for the strip beside them, so the file is
  /// opened once.
  late final PdfDocumentRef _ref =
      pdfBytesRef(widget.bytes, sourceName: widget.session.hash);

  /// The page being read, one-based, for the strip's highlight.
  late final ValueNotifier<int> _page =
      ValueNotifier<int>(widget.session.page + 1);

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  /// Below this the strip would take too much of the page.
  static const _stripFrom = 420.0;
  static const _stripWidth = 92.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final strip = c.maxWidth >= _stripFrom;
      return Row(children: [
        if (strip)
          SizedBox(
            width: _stripWidth,
            child: _PageStrip(
                documentRef: _ref, current: _page, controller: _controller),
          ),
        Expanded(child: _reader()),
      ]);
    });
  }

  Widget _reader() {
    return PdfViewer(
                _ref,
                controller: _controller,
                initialPageNumber: widget.session.page + 1,
                params: PdfViewerParams(
                  onPageChanged: (n) {
                    widget.session.page = (n ?? 1) - 1;
                    _page.value = n ?? 1;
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
                  keyHandlerParams:
                      const PdfViewerKeyHandlerParams(autofocus: true),
                  // Selection is the point of this dialog existing.
                  textSelectionParams:
                      const PdfTextSelectionParams(enabled: true),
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
                      thumbSize: const Size(36, 80),
                      thumbBuilder:
                          (context, thumbSize, pageNumber, controller) =>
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
                          style: OnoteType.small.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600),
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
                            document: document,
                            pageNumber: n,
                            maximumDpi: 72),
                      ),
                      const SizedBox(height: OnoteSpace.x1),
                      Text('$n',
                          style: OnoteType.caption.copyWith(
                              color: n == now
                                  ? s.textPrimary
                                  : s.textSecondary)),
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
