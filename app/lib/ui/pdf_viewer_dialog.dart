import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import 'package:pdfrx/pdfrx.dart';

import '../media/pdf_open.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'toast.dart';
import 'keyboard_map.dart' show keysIn;

/// The popup PDF viewer: the whole document behind a card or a slide, with
/// REAL text — select it, copy it — because the pages in here are drawn by
/// pdfium from the stored PDF, not from the raster the canvas shows.
///
/// Sized as a WINDOW over the page, not a takeover: "currently its the whole
/// page which is overwhelming". A reader popup should feel like holding the
/// document up, with the notebook still visibly behind it.
Future<void> showPdfViewerDialog(
  BuildContext context,
  AppState app, {
  required String hash,
  String? title,
  int initialPage = 0,
  Offset? growFrom,
}) {
  final bytes = app.blob(hash);
  if (bytes == null) {
    ScaffoldMessenger.of(context)
        .showToast(SnackBar(content: Text(L.of(context).pdfNotHere)));
    return Future.value();
  }
  final controller = PdfViewerController();
  return showOnoteDialog<void>(
    context: context,
    growFrom: growFrom,
    builder: (context) {
      final screen = MediaQuery.of(context).size;
      // Enough to read an A4 page comfortably, never a takeover. Small
      // screens degrade toward full-window because there a big dialog IS
      // the only readable size.
      final w = math.min(760.0, screen.width * 0.72);
      final h = math.min(820.0, screen.height * 0.85);
      return Dialog(
        child: SizedBox(
          width: w,
          height: h,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(children: [
                const Icon(Icons.picture_as_pdf_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title ?? 'PDF',
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall),
                ),
                Text(L.of(context).pdfViewerKeys(keysIn(L.of(context), 'Ctrl+C')),
                    style: TextStyle(
                        fontSize: 11, color: context.surfaces.textDisabled)),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: L.of(context).commonClose,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ]),
            ),
            const Divider(height: 1),
            Expanded(
              child: PdfViewer(
                pdfBytesRef(bytes, sourceName: hash),
                controller: controller,
                initialPageNumber: initialPage + 1,
                params: PdfViewerParams(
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
                      controller: controller,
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
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${pageNumber ?? ''}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ]),
        ),
      );
    },
  );
}
