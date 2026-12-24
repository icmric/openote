/// **Everything you can add to a page, defined once.**
///
/// **The Insert ribbon and the canvas's right-click menu render this one list**,
/// so "the menu matches Insert" is true by construction rather than by anyone
/// remembering. They had drifted badly when each carried its own copy of the work:
/// both spelled out the same literal table, board and page window were duplicated,
/// and each surface had items the other did not.
///
/// **The ribbon is one row of thirteen; the menu shows ten of them.**
///
/// The ribbon went to three groups with four wordless icons for one release,
/// and came back: *"i dont love the new menu stuff though, i think we go back
/// to what we had before."* So [kRibbonOrder] is the row, in the order it has
/// always been, every button carrying its word. The groups did not go away —
/// they are what the right-click menu shows as three short columns, which is
/// a shape a menu can carry and a row cannot.
///
/// Three entries are on the ribbon and NOT in the menu, each because the
/// right-click gesture already does the thing, or because the command is not
/// about a point on the page at all — see [InsertItem.onMenu], which is where
/// the reason is written beside the item that has it.
///
/// **What is on neither.**
///  * *Graph* — a graph is a graph OF something, and a blank one would be a
///    box with nothing to edit: a graph has no editor of its own, it follows
///    an equation. The route is the `Graph` button on the equation's own row,
///    which is the same one press whether the equation is in a box or in a
///    sentence.
///
/// ### Where the thing lands
///
/// The ribbon centres it on what you are looking at; a right-click puts its
/// corner where you clicked. Both are the one [InsertRun] with a different
/// [InsertItem.size]-derived anchor — see [insertAnchor] — which is how the
/// ribbon's old hand-written offsets (`c.dx - 180, c.dy - 30` and nine
/// others) turn into one rule.
library;

import '../diagram/diagram_file.dart';
import '../model/chart.dart';
import '../model/diagram_kinds.dart';
import '../state/chart_ops.dart';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../canvas/media_drop.dart';
import '../editor/board_block_view.dart';
import '../editor/key_chords.dart' show altChordModifiers;
import '../export/csv_import.dart';
import '../export/pdf_import.dart';
import '../model/flowchart.dart' show FlowShape;
import '../model/models.dart';
import '../l10n/l10n.dart';
import '../core/capabilities.dart';
import '../state/app_state.dart';
import '../state/flowchart_ops.dart';
import '../store/media_store.dart';
import 'insert_portal_dialog.dart';
import 'diagram_picker.dart';
import 'keyboard_map.dart' show keysIn;
import 'link_dialog.dart';
import 'media_link_dialog.dart';
import 'onote_dialog.dart';
import 'toast.dart';
import 'advanced_details.dart';

/// Put one thing on the page. [at] is the top-left the block should take.
typedef InsertRun = Future<void> Function(
    BuildContext context, AppState app, Offset at);

/// One thing a student can add.
class InsertItem {
  const InsertItem({
    required this.id,
    required this.icon,
    required this.label,
    required this.size,
    required this.run,
    this.tooltip,
    this.opensPicker = false,
    this.showLabel = true,
    this.onMenu = true,
    this.onRibbon = true,
    this.needs,
    this.extras = const [],
    this.selfInMenu = true,
  });

  final String id;
  final IconData icon;

  /// **Is the item itself the first entry of its own menu?** True when the
  /// button's own action is something its [extras] are not (Table, then
  /// Table from a file). False when one of the extras IS that action, which
  /// would otherwise show the same thing twice under two names: PDF's
  /// button lays the printout on this page, and so does "Printout on this
  /// page". The owner: *"They seem to do the same thing to me."*
  final bool selfInMenu;

  /// The word on the button. One noun, the one a fifteen-year-old would use.
  ///
  /// **A function of the translations, not a string.** This catalog is a
  /// `const`-shaped data table, and a `const` cannot take a `BuildContext` —
  /// which is how the Insert ribbon and the right-click menu stayed English
  /// inside an app that had otherwise been translated. Taking an [L] keeps the
  /// table a table and moves only the words.
  final String Function(L) label;

  /// Roughly how big the thing arrives. Only used to decide where it lands:
  /// a ribbon press centres it on the view, a right-click puts its corner
  /// under the pointer.
  final Size size;

  /// A dialog or a file picker follows, so the label ends in an ellipsis.
  final bool opensPicker;

  /// **Does the ribbon print the word, or is the icon enough?**
  ///
  /// `command_button.dart` already states the rule — *"use wherever an
  /// `IconButton` would be used but the icon alone is not self-explanatory"* —
  /// and the Insert row was breaking it by labelling all thirteen of its
  /// commands. That cost 1362 px of a 965 px row, which put the two least
  /// familiar entries, Page link and Page window, off the right-hand edge of a
  /// 1280 window where nobody would ever find them.
  ///
  /// So a paperclip, a play button, a picture and a PDF badge stand on their
  /// own — they are the same glyphs every application on the machine uses —
  /// while a sigma, a kanban board, a chain link and a picture-in-picture
  /// frame get a word, because none of those says what it makes. Every
  /// wordless one carries its name in its tooltip; nothing is nameless.
  ///
  /// A menu always prints the word: there is no width to save there, and a
  /// column of bare icons is unreadable.
  ///
  /// **Every entry carries its word again**, by the owner's call after using
  /// the wordless row: *"i dont love the new menu stuff though, i think we go
  /// back to what we had before."* The cost is real and is stated here rather
  /// than argued away — thirteen labelled buttons is about 1360px against the
  /// 965px a 1280 window leaves once the navigator is open, so the last few
  /// are a scroll away.
  final bool showLabel;

  /// **Is this on the right-click menu as well as the ribbon?**
  ///
  /// Two are not, and each has the same reason: the gesture that opens the
  /// menu already does the thing. A right click on the page is a click on the
  /// page, which makes a text box; and a flashcard is made from the line you
  /// are on, which a right click on empty canvas is not.
  ///
  /// A field rather than a second list, so the difference is one word beside
  /// the item that has it, and the test can read it.
  final bool onMenu;

  /// **Is it on the Insert row?** Link is not: it is on Home, with the other
  /// things done to words (owner, 24 Dec). It keeps its place on the
  /// right-click menu and the phone's sheet.
  final bool onRibbon;

  /// **What this item needs from the platform, or null when it needs
  /// nothing.**
  ///
  /// Null is the common case and costs nothing to get right: most things on
  /// this list are pure Dart and work anywhere, so they say nothing and
  /// nobody has to think about them. An item that names a [Capability] is
  /// greyed out, with its own reason on hover, wherever that capability is
  /// absent — the browser demo being the only such build today.
  ///
  /// **The dependency, not the availability.** It would be easier to write
  /// `web: false` here, and it would rot: the value that greys the button
  /// would be a second copy of the value that drives the fallback behind it,
  /// and the two would disagree within a release or two. Naming the
  /// capability means [Capabilities.has] answers both from one place.
  ///
  /// A field rather than a second list, for the reason [onMenu] gives: the
  /// difference is one word beside the item that has it, and the test can
  /// read it.
  final Capability? needs;

  /// True when this build can actually do this. The ribbon and the menu both
  /// ask, so neither can be the one that forgets.
  bool get available => needs == null || Capabilities.has(needs!);

  /// The extra choices behind a split button's arrow. A plain menu ignores
  /// these and offers the main action only, which is the right default in
  /// every case here.
  final List<InsertItem> extras;

  /// The second line, for a hover. Never repeats the label.
  final String Function(L)? tooltip;

  final InsertRun run;

  /// The label as it is written in a menu, where an ellipsis is the
  /// convention for "something else opens".
  String menuLabel(L l) => opensPicker ? '${label(l)}…' : label(l);
}

/// A named run of items. The title is shown as a column head in the menu and
/// as nothing at all on the ribbon, where the dividers do the same job
/// without spending a row of height on words.
class InsertGroup {
  const InsertGroup({required this.title, required this.items});

  /// See [InsertItem.label] for why this takes the translations rather than
  /// being a string.
  final String Function(L) title;
  final List<InsertItem> items;
}

/// **Where a ribbon press should put [item]: under whatever you were just
/// writing in, or centred on the view when you were not writing in
/// anything.**
///
/// The owner, about the code block: *"It should also insert it either where
/// the cursor is or below the last edited text box, if the cursor is not on
/// the canvas in an otherwise empty box."* Centring on the viewport was the
/// only rule, so a code block for the paragraph you were mid-way through
/// landed in the middle of the screen — often on top of something, always
/// away from the thing it belongs to.
///
/// Applied to every item rather than to the code block alone. The complaint
/// is not about code: a table, an equation and a picture all belong beside
/// the writing that asked for them, and one Insert button that lands where
/// you are working while the next lands in the middle of the screen would be
/// the stranger behaviour of the two.
///
/// The exception is an item that lays ITSELF out down the page — the PDF
/// importers, which declare [Size.zero] and ignore this point entirely.
Offset insertAnchor(AppState app, InsertItem item) {
  final near = app.insertNeighbour;
  if (near != null && item.size != Size.zero) return app.belowBlock(near);
  final c = app.canvas.screenToPage(
      Offset(app.canvas.viewport.width / 2, app.canvas.viewport.height / 2));
  return Offset(c.dx - item.size.width / 2, c.dy - item.size.height / 2);
}

/// Every item, flattened, in the order the groups list them.
List<InsertItem> get kInsertItems =>
    [for (final g in kInsertGroups) ...g.items];

/// **The ribbon: one row, in the order the owner put them in.**
///
/// The groups below are for the right-click MENU, which shows them as three
/// short columns. The ribbon is a row and has no columns to put a heading on,
/// so it reads them out flat.
///
/// The order is not the groups' and is not alphabetical; it is the owner's,
/// given as a list — *"i recon the first two should remain the same, then pdf,
/// table, image, video, file, flashcard, board, link, page window"*. The first
/// two are the two things you MAKE here that have no other way in (an
/// equation, a code block); then the things you bring in from elsewhere,
/// commonest first; then the two that point at something that already exists.
/// The previous order grew by appending whatever was built next, which is how
/// a graph ended up between a picture and a PDF.
///
/// A test asserts this names every item in the catalog exactly once, so the
/// two cannot drift apart.
const List<String> kRibbonOrder = [
  // No 'text'. A click anywhere on the page already makes a text box, and
  // clicking OUT of one now makes the next — so the button was a third way to
  // do the thing the page does when you click it. The owner: *"please remove
  // the text box option from the insert window, its redundant now"*.
  // Making something to fill in.
  'equation',
  'table',
  'code',
  'board',
  'diagram',
  // Bringing something in from elsewhere.
  'image',
  'pdf',
  'video',
  'file',
  // Studying, and pointing at what already exists.
  'flashcard',
  'portal',
];

/// Where the row's hairlines fall: before the first of each group after the
/// first (board: Ribbon, 30 Nov).
const Set<String> kRibbonBreaksBefore = {'image', 'flashcard'};

/// The ribbon's items, in [kRibbonOrder]. Anything the order forgets goes on
/// the end rather than disappearing.
List<InsertItem> get kInsertRibbon {
  final byId = {for (final i in kInsertItems) if (i.onRibbon) i.id: i};
  return [
    for (final id in kRibbonOrder)
      if (byId.remove(id) case final item?) item,
    ...byId.values,
  ];
}

/// The items the right-click menu offers — see [InsertItem.onMenu].
List<InsertGroup> get kMenuGroups => [
      for (final g in kInsertGroups)
        InsertGroup(
            title: g.title,
            items: [for (final i in g.items) if (i.onMenu) i]),
    ];

/// The same, with each item's own second choices after it.
///
/// The ribbon shows an extra behind a small arrow; the right-click menu shows
/// it as an indented line. Either way it is the same command, and both
/// surfaces read it from here — which is the whole point of this file, and
/// was quietly untrue for as long as "Table ▸ From a file" existed on one
/// and not the other.
List<InsertItem> get kInsertItemsAndExtras =>
    [for (final i in kInsertItems) ...[i, ...i.extras]];

/// The same again for the right-click menu: what it shows, and what its rows
/// can therefore ask to run.
List<InsertItem> get kMenuItemsAndExtras => [
      for (final g in kMenuGroups)
        for (final i in g.items) ...[i, ...i.extras]
    ];

/// The catalog.
///
/// Three groups, because three is the number of genuinely different things a
/// student is doing: making something to fill in, bringing something in from
/// elsewhere, and pointing at something that already exists.
final List<InsertGroup> kInsertGroups = [
  InsertGroup(title: (l) => l.insertGroupWrite, items: [
    InsertItem(
      id: 'equation',
      icon: Icons.functions,
      label: (l) => l.insertEquation,
      tooltip: (l) => keysIn(l, '$altChordModifiers+='),
      size: const Size(360, 60),
      run: (context, app, at) async {
        // Writing a card: the equation goes into the side, at the caret.
        if (app.writingInCard && app.insertMathAtCaret()) return;
        app.insertEquation(at: at);
      },
    ),
    InsertItem(
      id: 'table',
      icon: Icons.table_chart_outlined,
      label: (l) => l.insertTable,
      size: const Size(360, 80),
      extras: [
        InsertItem(
          id: 'table-file',
      needs: Capability.localFiles,
          icon: Icons.grid_on_outlined,
          label: (l) => l.insertTableFromFile,
          tooltip: (l) => l.insertTableFromFileTip,
          opensPicker: true,
          size: const Size(360, 80),
          run: insertTableFromPickedFile,
        ),
      ],
      // Inline when a text box is being edited, a block of its own
      // otherwise — the same rule "insert a page link" already follows, and
      // the one §5.1 states for every type that can be both.
      run: (context, app, at) async {
        if (app.canFormatText &&
            (app.activeSession?.startInlineTable() ?? false)) {
          return;
        }
        app.insertTable(at: at);
      },
    ),
    InsertItem(
      id: 'code',
      icon: Icons.code,
      label: (l) => l.insertCode,
      size: const Size(400, 80),
      run: (context, app, at) async {
        if (app.insertCodeInCard()) return;
        final b = app.addBlock(Block(
            type: BlockType.code,
            x: at.dx,
            y: at.dy,
            w: 400,
            // Plain text until somebody has said otherwise, and whatever
            // they last said after that — see [AppState.lastCodeLanguage].
            content: {'language': app.lastCodeLanguage, 'source': ''}));
        app.select(b.id, edit: true);
      },
    ),
    InsertItem(
      id: 'board',
      icon: Icons.view_kanban_outlined,
      label: (l) => l.insertBoard,
      tooltip: (l) => l.insertBoardTip,
      size: const Size(700, 200),
      run: (context, app, at) async {
        final b = app.addBlock(Block(
          type: BlockType.board,
          x: at.dx,
          y: at.dy,
          w: 700,
          content: BoardBlockView.starterContent(L.of(context)),
        ));
        app.select(b.id);
      },
    ),
    InsertItem(
      id: 'diagram',
      icon: Icons.schema_outlined,
      label: (l) => l.insertDiagram,
      size: FlowShape.start.size,
      run: (context, app, at) async {
        final kind =
            await showDiagramPicker(context, recent: app.recentDiagrams);
        if (kind == null) return;
        if (!context.mounted) return;
        final l = L.of(context);
        app.rememberDiagram(kind.name);
        switch (kind) {
          case DiagramKind():
            app.insertDiagram(kind, at);
          case ChartKind():
            final b = app.insertChart(
                kind,
                chartStarter(kind, (n) => String.fromCharCode(64 + n),
                    (n) => l.chartSeries('$n')),
                at);
            app.select(b.id, edit: true);
        }
      },
    ),
  ]),
  InsertGroup(title: (l) => l.insertGroupBringIn, items: [
    InsertItem(
      id: 'image',
      needs: Capability.localFiles,
      icon: Icons.image_outlined,
      // "Picture", not "Image": one is a word a student uses.
      label: (l) => l.insertPicture,
      opensPicker: true,
      size: const Size(320, 240),
      run: insertPickedImage,
    ),
    InsertItem(
      id: 'pdf',
      needs: Capability.localFiles,
      icon: Icons.picture_as_pdf_outlined,
      label: (l) => l.insertPdfSlides,
      opensPicker: true,
      size: Size.zero, // it lays itself out down the page
      selfInMenu: false,
      extras: [
        InsertItem(
          id: 'pdf-here',
      needs: Capability.localFiles,
          icon: Icons.vertical_align_bottom,
          label: (l) => l.insertPdfPrintout,
          opensPicker: true,
          size: Size.zero,
          run: (c, a, at) =>
              importPdfWithProgress(c, a, placement: PdfPlacement.currentPage),
        ),
        InsertItem(
          id: 'pdf-pages',
      needs: Capability.localFiles,
          icon: Icons.auto_stories_outlined,
          label: (l) => l.insertPdfPerSlide,
          opensPicker: true,
          size: Size.zero,
          run: (c, a, at) =>
              importPdfWithProgress(c, a, placement: PdfPlacement.pagePerSlide),
        ),
        InsertItem(
          id: 'pdf-card',
      needs: Capability.localFiles,
          icon: Icons.branding_watermark_outlined,
          label: (l) => l.insertPdfAsCard,
          tooltip: (l) => l.insertPdfAsCardTip,
          opensPicker: true,
          size: Size.zero,
          run: (c, a, at) =>
              importPdfWithProgress(c, a, placement: PdfPlacement.card),
        ),
      ],
      run: (c, a, at) =>
          importPdfWithProgress(c, a, placement: PdfPlacement.currentPage),
    ),
    InsertItem(
      id: 'video',
      needs: Capability.video,
      icon: Icons.play_circle_outline,
      label: (l) => l.insertVideo,
      tooltip: (l) => l.insertVideoTip,
      opensPicker: true,
      size: const Size(340, 56),
      run: insertVideoOrLink,
    ),
    InsertItem(
      id: 'file',
      needs: Capability.localFiles,
      icon: Icons.attach_file,
      label: (l) => l.insertFile,
      opensPicker: true,
      size: const Size(280, 48),
      run: insertPickedFile,
    ),
  ]),
  InsertGroup(title: (l) => l.insertGroupLinkUp, items: [
    InsertItem(
      id: 'flashcard',
      icon: Icons.style_outlined,
      label: (l) => l.insertFlashcardItem,
      // Not on the right-click menu: the button on Home reads the LINE you
      // are on, and a right click on empty canvas is not on a line.
      onMenu: false,
      size: const Size(300, 120),
      run: (context, app, at) async => app.insertFlashcard(at: at),
    ),
    InsertItem(
      id: 'pagelink',
      icon: Icons.link,
      label: (l) => l.insertPageLink,
      // Home has it, beside the marks: a link is something words have.
      onRibbon: false,
      opensPicker: true,
      size: const Size(240, 40),
      run: insertPageLink,
    ),
    InsertItem(
      id: 'portal',
      icon: Icons.picture_in_picture_alt_outlined,
      label: (l) => l.insertPageWindow,
      opensPicker: true,
      size: const Size(380, 260),
      run: (context, app, at) => showInsertPortalDialog(context, app, at),
    ),
  ]),
];

// ── The actions that need more than three lines ─────────────────────────────
//
// Every one of these keeps the "face the failure" rule the ribbon already had:
// a picker that cannot open, or a write that throws, says so on screen. A menu
// item that silently does nothing is indistinguishable from a broken app.

/// Tell the user something went wrong, if there is still a screen to tell.
void _say(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showToast(SnackBar(content: Text(message)));
}

Future<XFile?> _pick(BuildContext context,
    {List<XTypeGroup> groups = const []}) async {
  try {
    return await openFile(acceptedTypeGroups: groups);
  } catch (e) {
    if (context.mounted) {
      showProblemToast(context, L.of(context).insertPickerFailed, details: e);
    }
    return null;
  }
}

Future<void> insertPickedImage(
    BuildContext context, AppState app, Offset at) async {
  // The page the person asked on. A picker stays open as long as they like and
  // reading a file takes time: what comes back is for that page, not for
  // whichever one is open by then (#109).
  final key = app.openKey;
  final file = await _pick(context, groups: [
    XTypeGroup(
        label: L.of(context).insertPickImages,
        extensions: const ['png', 'jpg', 'jpeg', 'gif', 'webp', 'svg'])
  ]);
  if (file == null) return;
  final Uint8List bytes = await file.readAsBytes();
  if (!app.stillOpen(key)) return;
  // The one table, in `media_drop.dart`, so the menu and the drop cannot
  // disagree about what a file is — which is how .svg came to be a picture by
  // one route and an attachment by the other.
  final mime = mimeForExtension(file.name);
  // Caret first. If a text box has focus the picture belongs IN it, in the
  // flow of the writing — the same thing paste and drag-and-drop already do.
  if (insertImageAtCaret(app, bytes, mime) != null) return;

  // And with no caret, a box of its own carrying the same reference — NOT a
  // standalone picture block. This was the second of the two routes that
  // still made one; the other was a drop onto empty canvas. See
  // [insertImageInNewBox], which also handles the failed-write case.
  //
  // Centred on [at] rather than cornered there, which is what every other
  // route does with the point it is given.
  insertImageInNewBox(app, bytes, mime, at);
}

Future<void> insertPickedFile(
    BuildContext context, AppState app, Offset at) async {
  final key = app.openKey;
  final file = await _pick(context);
  if (file == null) return;
  final Uint8List bytes = await file.readAsBytes();
  if (!app.stillOpen(key)) return;
  if (readDiagram(bytes, file.name) case final read?) {
    app.insertRead(read, at);
    return;
  }
  final hash = app.tryAddBlob(bytes, 'application/octet-stream');
  if (hash == null) return;
  final b = app.addBlock(Block(
      type: BlockType.file,
      x: at.dx,
      y: at.dy,
      w: 280,
      content: {
        'blob': 'sha256:$hash',
        'name': file.name,
        'mime': 'application/octet-stream',
        'size': bytes.length,
      }));
  app.select(b.id);
}

Future<void> insertTableFromPickedFile(
    BuildContext context, AppState app, Offset at) async {
  final key = app.openKey;
  final file = await _pick(context, groups: [
    XTypeGroup(
        label: L.of(context).insertPickTables,
        extensions: const ['csv', 'tsv', 'xlsx'])
  ]);
  if (file == null) return;
  final bytes = await file.readAsBytes();
  if (!app.stillOpen(key)) return;
  final r = insertTableFromFile(app, file.name, bytes, at);
  if (!context.mounted) return;
  if (!r.placed) {
    _say(context, L.of(context).insertTableNoRows);
  } else if (r.note != null) {
    _say(context, r.note!);
  }
}

/// MEDIA-7: embed a lecture recording (or any link) as a card in the page.
///
/// A link, not a copy. A lecture video is hundreds of megabytes, and blobs
/// live in the container AND — once a notebook is shared — in
/// `.onotebook/blobs/`; putting one in would undo the storage work of v0.10 in
/// a single drag. A URL is a few dozen bytes and is machine-independent.
Future<void> insertVideoOrLink(
    BuildContext context, AppState app, Offset at) async {
  final key = app.openKey;
  final result = await showOnoteDialog<MediaChoice>(
    context: context,
    builder: (_) => const MediaLinkDialog(),
  );
  if (result == null || !app.stillOpen(key)) return;
  if (result.pickFile) {
    if (context.mounted) {
      await copyVideoIntoNotebook(context, app, at, onPage: key);
    }
    return;
  }
  final b = app.addBlock(Block(
    type: BlockType.file,
    x: at.dx,
    y: at.dy,
    w: 340,
    content: {
      'url': result.url!,
      'name': result.name!,
      // A hint for the icon, never load-bearing: an older build ignores it,
      // and a card whose `kind` is wrong is still a working link.
      'kind': looksLikeVideo(result.url!) ? 'video' : 'link',
    },
  ));
  app.select(b.id);
}

bool looksLikeVideo(String url) {
  final u = url.toLowerCase();
  return u.contains('youtube.com') ||
      u.contains('youtu.be') ||
      u.contains('vimeo.com') ||
      u.contains('echo360') ||
      u.contains('panopto') ||
      RegExp(r'\.(mp4|mov|mkv|webm|m4v)(\?|$)').hasMatch(u);
}

/// Copy a video or recording from this computer INTO the notebook.
///
/// *"i do really want the ability to put in my own custom videos, even if it
/// will chew through storage."* It genuinely will: the file is copied whole
/// and kept. That is the deal the dialog states before the picker opens, and
/// the reason the copy shows its progress rather than looking like a freeze.
///
/// [onPage] is the page the person asked on ([AppState.openKey]); the copy can
/// last minutes, and the card is only placed if that page is still open.
Future<void> copyVideoIntoNotebook(BuildContext context, AppState app, Offset at,
    {({String? notebook, String? page})? onPage}) async {
  final key = onPage ?? app.openKey;
  final picked = await _pick(context, groups: [
    XTypeGroup(
        label: L.of(context).insertPickVideo,
        extensions: const [...kVideoExtensions, ...kAudioExtensions]),
  ]);
  if (picked == null) return;
  final chosen = picked;
  final source = File(chosen.path);
  final size = await source.length();
  if (!context.mounted) return;
  final progress = ValueNotifier<double>(0);
  var cancelled = false;
  var dialogOpen = true;
  // Closing the window while this runs asks first; stopping waits for the
  // copy to remove its half-written file.
  final finished = Completer<void>();
  final hold = ExitHold(
    ask: () => askStopCopyingToClose(context),
    stop: () async {
      cancelled = true;
      await finished.future;
    },
  );
  app.holdExit(hold);
  unawaited(showOnoteDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => MediaCopyDialog(
      name: chosen.name,
      bytes: size,
      progress: progress,
      onCancel: () {
        cancelled = true;
        Navigator.of(ctx).pop();
      },
    ),
  ).then((_) => dialogOpen = false));

  try {
    final stored = await MediaStore.add(
      app.currentNotebook,
      source,
      onProgress: (f) => progress.value = f,
      isCancelled: () => cancelled,
    );
    if (dialogOpen && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      dialogOpen = false;
    }
    if (!app.stillOpen(key)) {
      // The copy finished on another page. Said, not dropped: the file was
      // copied whole and a card for it would be on the wrong page.
      if (context.mounted) {
        showProblemToast(context, L.of(context).insertVideoFailed,
            details: 'the page was closed before the copy finished');
      }
      return;
    }
    final b = app.addBlock(Block(
      type: BlockType.file,
      x: at.dx,
      y: at.dy,
      w: 420,
      h: 240,
      content: {
        'kind': 'video',
        'media': stored,
        'name': chosen.name,
        'mime':
            mimeForMediaExtension(chosen.path) ?? 'application/octet-stream',
        'size': size,
      },
    ));
    app.select(b.id);
  } on MediaCopyCancelled {
    // Nothing to report: the user asked for this, and MediaStore already
    // removed the partial file. (Closing the window stops it too, and that
    // leaves the progress window up.)
    if (dialogOpen && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      dialogOpen = false;
    }
  } catch (e) {
    if (dialogOpen && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    if (context.mounted) {
      showProblemToast(context, L.of(context).insertVideoFailed, details: e);
    }
  } finally {
    app.holdExit(null, release: hold);
    finished.complete();
    progress.dispose();
  }
}

/// **Insert ▸ Link — the same door Ctrl+K opens.**
///
/// The owner: *"i think we should change this to 'insert link' rather than
/// 'page link' as that makes me think that it only allows linking to internal
/// pages, which it doesnt."* The old label was accurate — this really did only
/// offer other pages, and there was no route to a web address from the menu at
/// all — but the instinct is the useful thing: somebody reaching for "link"
/// should not have to know in advance whether the address is inside this
/// notebook. Worth noting the translations had already drifted to the honest
/// word: French, Spanish and Italian all say simply "link".
///
/// So with a box open this is Ctrl+K by another route, and the page picker is
/// a section of that dialog. With nothing open there is no text to attach
/// anything to, and the old behaviour — pick a page, drop a link block on the
/// canvas — is still the only sensible one.
Future<void> insertPageLink(
    BuildContext context, AppState app, Offset at) async {
  final pages = [
    for (final p in app.pages)
      if (p.id != app.pageId) (id: p.id, title: p.title)
  ];

  final ae = app.activeEditor;
  if (ae != null && app.canFormatText) {
    if (await runLinkFlow(context, ae.controller, pages: pages)) {
      app.commitActiveEditor();
    }
    return;
  }

  // Nothing was awaited on the way here, but the analyzer cannot see that past
  // the branch above — and a guard that is merely redundant is cheaper than a
  // lint everyone learns to scroll past.
  if (!context.mounted) return;
  if (pages.isEmpty) {
    _say(context, L.of(context).insertNoOtherPages);
    return;
  }
  final choice = await showOnoteDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(L.of(ctx).insertLinkToPage),
      children: [
        for (final p in pages)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, p.id),
            child: Row(children: [
              const Icon(Icons.description_outlined, size: 16),
              const SizedBox(width: 8),
              Flexible(child: Text(p.title, overflow: TextOverflow.ellipsis)),
            ]),
          ),
      ],
    ),
  );
  if (choice == null) return;
  app.insertPageLink(choice);
}

/// Import a PDF, with progress.
///
/// A lecture deck is 40–120 pages and each one is a pdfium render plus a PNG
/// encode, so this is seconds, not milliseconds — a modal with a live count is
/// the difference between "working" and "frozen".
Future<void> importPdfWithProgress(BuildContext context, AppState app,
    {PdfPlacement placement = PdfPlacement.currentPage}) async {
  final progress = ValueNotifier<String>(L.of(context).insertOpeningPdf);
  final words = L.of(context);
  var dialogOpen = false;
  if (context.mounted) {
    dialogOpen = true;
    showOnoteDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(children: [
          const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.6)),
          const SizedBox(width: 16),
          Expanded(
            child: ValueListenableBuilder<String>(
              valueListenable: progress,
              builder: (_, text, __) => Text(text),
            ),
          ),
        ]),
      ),
    );
  }
  try {
    final result = await importPdfAsPages(
      app,
      placement: placement,
      onProgress: (done, total) =>
          progress.value = words.insertImportingPage(done, total),
    );
    if (dialogOpen && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      dialogOpen = false;
    }
    if (result == null) return; // cancelled at the file picker
    if (!context.mounted) return;
    if (result.pages == 0) {
      ScaffoldMessenger.of(context).showToast(SnackBar(
          content: Text(L.of(context).insertPdfUnreadable)));
      return;
    }
    // Only navigate for the page-per-slide import — a printout landed on the
    // page you are already looking at, and jumping would be disorienting.
    if (result.sectionId != null && result.firstPageId != null) {
      await app.selectPage(result.firstPageId!);
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showToast(SnackBar(
      duration: const Duration(seconds: 6),
      content: Text(L.of(context).insertPdfImported(
          result.pages,
          result.sectionId == null
              ? L.of(context).insertPdfOntoThisPage
              : '')),
    ));
  } catch (e) {
    if (dialogOpen && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    if (context.mounted) {
      showProblemToast(context, L.of(context).insertPdfFailed, details: e);
    }
  } finally {
    progress.dispose();
  }
}
