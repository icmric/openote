import 'package:flutter/material.dart';
import '../l10n/l10n.dart';

import '../state/app_state.dart';
import '../state/viewer_session.dart';
import 'dock_layout.dart';
import 'toast.dart';

/// Opens a PDF in the viewer: a window over the page that can be moved, resized
/// and snapped to the right or the bottom (see `floating_viewer.dart`). The
/// notebook stays visible behind it, as when holding the document up.
Future<void> showPdfViewerDialog(
  BuildContext context,
  AppState app, {
  required String hash,
  String? title,
  int initialPage = 0,
  Offset? growFrom,
}) {
  if (app.blob(hash) == null) {
    ScaffoldMessenger.of(context)
        .showToast(SnackBar(content: Text(L.of(context).pdfNotHere)));
    return Future.value();
  }
  app.openViewer(ViewerSession(hash: hash, title: title, page: initialPage));
  // A window too narrow to float over the page shows it as the sheet.
  if (MediaQuery.sizeOf(context).width < 720) {
    app.movePanel(SidePanelKind.viewer, DockEdge.bottom);
  }
  return Future.value();
}
