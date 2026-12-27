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

  @override
  Widget build(BuildContext context) {
    return PdfViewer(
                pdfBytesRef(widget.bytes, sourceName: widget.session.hash),
                controller: _controller,
                initialPageNumber: widget.session.page + 1,
                params: PdfViewerParams(
                  onPageChanged: (n) => widget.session.page = (n ?? 1) - 1,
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
