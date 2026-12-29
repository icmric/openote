import '../export/save_where.dart';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/platform_open.dart';
import '../export/md_common.dart' show safeFilename;
import '../media/pdf_pages.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import '../ui/pdf_viewer_dialog.dart';
import 'video_block_view.dart';
import '../ui/onote_dialog.dart';
import '../ui/toast.dart';
import '../l10n/formats.dart';
import '../l10n/l10n.dart';
import '../ui/advanced_details.dart';

/// File attachment block (MEDIA-2): the file lives in the notebook's
/// content-addressed blob store; "Save a copy…" extracts it back out.
/// content: { blob: "sha256:…", name, mime, size }
///
/// **Also the media LINK block (MEDIA-7).** A block with a `url` and no `blob`
/// is a link card — a lecture recording embedded in the page so it can be
/// reached from the notes rather than hunted for in a browser. It rides this
/// block type on purpose rather than taking a new one:
///
///   * `BlockType.embed` looks free but is not — the data-model spec and the
///     PRD reserve it for live page transclusion, which is the "read-only
///     version of one page visible inside another" ask sitting a few lines
///     further down PLANNING.md. Taking it for video would collide head-on.
///   * A brand-new enum value would be the honest choice, and it is now safe
///     to add one (see `Block.rawType`) — but it is still not free: every
///     build older than that fix renders it as "Unsupported block". A `file`
///     block degrades far better, because every shipped build already knows
///     the type.
///
/// What an OLD build does with a link card, exactly: it mounts this widget,
/// shows the icon and the correct name, and both buttons return early because
/// `content['blob']` is null. An inert, correctly-labelled card — and `url`
/// rides along untouched in `content`, so opening the same page in a current
/// build restores the feature completely.
class FileBlockView extends StatelessWidget {
  const FileBlockView({super.key, required this.block, required this.app});
  final Block block;
  final AppState app;

  @override
  Widget build(BuildContext context) {
    // A recording kept in the notebook, played in the page. Checked before the
    // url and blob branches because it is neither: the bytes are a file beside
    // the container (store/media_store.dart), and an older build that knows
    // about neither still shows the right name on an inert card.
    final media = (block.content['media'] as String?)?.trim();
    if (media != null && media.isNotEmpty) {
      return VideoBlockView(block: block, app: app);
    }
    final url = (block.content['url'] as String?)?.trim();
    if (url != null && url.isNotEmpty) return _linkCard(context, url);
    // A PDF card: the deck behind a click, with a thumbnail so the page
    // reads as holding the document rather than a paperclip. Keyed on the
    // mime, so a plain .pdf attachment dropped before this existed upgrades
    // itself the next time it renders. An older build shows it as its
    // ordinary attachment card — same blob, both buttons still work.
    final blob = block.content['blob'] as String?;
    if (blob != null && block.content['mime'] == 'application/pdf') {
      return _pdfCard(context, blob);
    }
    final name = block.content['name'] as String? ?? 'file';
    final size = (block.content['size'] as num?)?.toInt() ?? 0;
    // A file the import could not bring across: the card keeps its name and
    // says why, and has nothing to open or save.
    final notImported = block.content['notImported'] as String?;
    if (notImported != null) {
      final l = L.of(context);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
                notImported == 'noPicture'
                    ? Icons.image_not_supported_outlined
                    : Icons.attach_file,
                size: OnoteIcon.lg,
                color: context.surfaces.textDisabled),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(notImported == 'noPicture' ? l.pictureMissing : name,
                      overflow: TextOverflow.ellipsis,
                      style:
                          OnoteType.ui.copyWith(fontWeight: FontWeight.w500)),
                  Text(
                      switch (notImported) {
                        'tooBig' => l.fileTooBigToImport,
                        'noPicture' => l.pictureMissingWhy,
                        _ => l.fileNotReadableToImport,
                      },
                      style: OnoteType.caption
                          .copyWith(color: context.surfaces.textDisabled)),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.attach_file,
              size: OnoteIcon.lg, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name,
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.ui.copyWith(fontWeight: FontWeight.w500)),
                Text(formatBytes(L.of(context), size),
                    style: OnoteType.caption.copyWith(
                            color: context.surfaces.textDisabled)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.open_in_new, size: OnoteIcon.sm),
            visualDensity: VisualDensity.compact,
            tooltip: L.of(context).fileOpenInApp,
            onPressed: () => _openWithDefaultApp(context),
          ),
          IconButton(
            icon: const Icon(Icons.download_outlined, size: OnoteIcon.sm),
            visualDensity: VisualDensity.compact,
            tooltip: L.of(context).commonSaveCopy,
            onPressed: () => _saveCopy(context),
          ),
        ],
      ),
    );
  }

  /// The whole document behind a click: first page as the thumbnail, opened
  /// in the popup viewer where the text is selectable. "Embed my lectures
  /// into the page to be able to quickly reference in the future."
  Widget _pdfCard(BuildContext context, String blob) {
    final name = (block.content['name'] as String?)?.trim();
    final pages = (block.content['pages'] as num?)?.toInt();
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      // growFrom: the card's own centre — the viewer reads as the
      // thumbnail opening rather than a dialog appearing over it.
      onTap: () {
        final box = context.findRenderObject() as RenderBox?;
        showPdfViewerDialog(context, app,
            hash: blob,
            title: name,
            growFrom: box != null && box.hasSize
                ? box.localToGlobal(box.size.center(Offset.zero))
                : null);
      },
      borderRadius: OnoteRadius.lgAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            child: _PdfThumbnail(app: app, hash: blob),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
            child: Row(children: [
              Icon(Icons.picture_as_pdf_outlined,
                  size: OnoteIcon.md, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name == null || name.isEmpty ? 'PDF' : name,
                        overflow: TextOverflow.ellipsis,
                        style:
                            OnoteType.ui.copyWith(fontWeight: FontWeight.w500)),
                    Text(
                        pages == null
                            ? L.of(context).pdfOpenToRead
                            : L.of(context).pdfPagesOpen(pages),
                        style: OnoteType.caption.copyWith(
                                color: context.surfaces.textDisabled)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.download_outlined, size: OnoteIcon.sm),
                visualDensity: VisualDensity.compact,
                tooltip: L.of(context).commonSaveCopy,
                onPressed: () => _saveCopy(context),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  /// A link to something that lives outside the notebook — a lecture
  /// recording on a university site, a video, a page worth coming back to.
  ///
  /// Still a link and not a player, but for a narrower reason than it used to
  /// be. The old reason was that inline playback meant a media engine on three
  /// desktop platforms and the AppImage could not declare a system libmpv;
  /// Openote now ships a .deb and an .rpm, which can, so a video the user
  /// copies IN does play in the page (see video_block_view.dart). What stays
  /// true is that a URL is not a file: a YouTube or Panopto page is a web
  /// application, not a stream we can hand to a decoder, and pretending
  /// otherwise would mean embedding a browser. Those go to the browser.
  Widget _linkCard(BuildContext context, String url) {
    final scheme = Theme.of(context).colorScheme;
    final name = (block.content['name'] as String?)?.trim();
    final kind = block.content['kind'] as String?;
    final openable = PlatformOpen.isOpenableUrl(url);
    final host = Uri.tryParse(url)?.host ?? '';

    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      // Only wire the tap when the scheme is one we will actually hand to the
      // OS. A card that looks clickable and silently does nothing is worse
      // than one that plainly is not.
      onTap: openable ? () => _openLink(context, url) : null,
      borderRadius: OnoteRadius.lgAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
                kind == 'video'
                    ? Icons.play_circle_outline
                    : Icons.link_outlined,
                size: OnoteIcon.touch,
                color: openable ? scheme.primary : context.surfaces.textDisabled),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name == null || name.isEmpty ? url : name,
                      overflow: TextOverflow.ellipsis,
                      style:
                          OnoteType.ui.copyWith(fontWeight: FontWeight.w500)),
                  Text(
                      openable
                          ? (host.isEmpty ? url : host)
                          : L.of(context).linkCantOpen,
                      overflow: TextOverflow.ellipsis,
                      style: OnoteType.caption.copyWith(
                              color: context.surfaces.textDisabled)),
                ],
              ),
            ),
            if (openable) ...[
              const SizedBox(width: 8),
              Icon(Icons.open_in_new,
                  size: OnoteIcon.sm, color: context.surfaces.textDisabled),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openLink(BuildContext context, String url) async {
    final ok = await PlatformOpen.url(url);
    if (!ok && context.mounted) _toast(context, L.of(context).linkOpenFailed);
  }

  /// MEDIA-2: open the attachment in whatever application owns its type.
  ///
  /// The bytes live in the notebook's blob store, so there's no path to hand the
  /// OS — materialise a copy in the temp directory under the original filename
  /// (so the extension drives the file association) and open that.
  Future<void> _openWithDefaultApp(BuildContext context) async {
    final hash = block.content['blob'] as String?;
    if (hash == null) return;
    final bytes = app.blob(hash);
    if (bytes == null) {
      if (context.mounted) _toast(context, L.of(context).fileMissing);
      return;
    }
    final name = (block.content['name'] as String?)?.trim();
    final safe = safeFilename(name == null || name.isEmpty ? 'attachment' : name);
    // A notebook can arrive from an import or a shared folder, so an
    // attachment is not necessarily something this user chose to put here.
    // Opening a document is safe; opening a program is a decision, and it
    // should be one the person makes on purpose.
    if (PlatformOpen.isExecutableName(safe)) {
      if (!context.mounted) return;
      final go = await _confirmRun(context, safe);
      if (go != true || !context.mounted) return;
    }
    try {
      final dir = await Directory.systemTemp.createTemp('onote_open_');
      final f = File(p.join(dir.path, safe));
      await f.writeAsBytes(bytes);
      final ok = await PlatformOpen.file(f.path);
      if (!ok && context.mounted) {
        _toast(context, L.of(context).fileNoApp);
      }
    } catch (e) {
      if (context.mounted) {
        showProblemToast(context, L.of(context).fileOpenFailed, details: e);
      }
    }
  }

  /// Ask before running a program that came out of a notebook.
  ///
  /// States what will happen rather than warning vaguely, and offers the safe
  /// alternative as the other button — the same shape §7h asks of every
  /// destructive-or-risky confirmation.
  Future<bool?> _confirmRun(BuildContext context, String filename) =>
      showOnoteDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(L.of(ctx).fileRunTitle),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(filename, style: OnoteType.uiStrong),
                const SizedBox(height: OnoteSpace.x4),
                Text(L.of(ctx).fileRunBody, style: OnoteType.ui),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(L.of(ctx).commonCancel)),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx, false);
                _saveCopy(context);
              },
              child: Text(L.of(ctx).fileSaveCopyInstead),
            ),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(L.of(ctx).fileRunIt)),
          ],
        ),
      );

  void _toast(BuildContext context, String msg) =>
      ScaffoldMessenger.of(context).showToast(SnackBar(content: Text(msg)));

  Future<void> _saveCopy(BuildContext context) async {
    final hash = block.content['blob'] as String?;
    if (hash == null) return;
    final bytes = app.blob(hash);
    if (bytes == null) {
      // The SAME words the Open button gives for the same missing file. One
      // of the two used to explain it and the other silently did nothing.
      _toast(context, L.of(context).fileMissing);
      return;
    }
    String? where;
    try {
      where = await saveBytesAs(
          suggestedName: block.content['name'] as String? ?? 'file',
          bytes: bytes);
    } catch (e) {
      // A full stick, a protected folder: say so.
      if (context.mounted) {
        showProblemToast(context, L.of(context).copyFailed, details: e);
      }
      return;
    }
    if (where != null && context.mounted) {
      _toast(context, L.of(context).savedTo(where));
    }
  }
}

/// The first page of a stored PDF, rendered once per card.
///
/// The render is started in `initState` and held, not started from `build`:
/// a `FutureBuilder` handed a fresh future every rebuild restarted the render
/// on each one, and on a large PDF those overlapping renders raced each other
/// for the same document.
class _PdfThumbnail extends StatefulWidget {
  const _PdfThumbnail({required this.app, required this.hash});
  final AppState app;
  final String hash;

  @override
  State<_PdfThumbnail> createState() => _PdfThumbnailState();
}

class _PdfThumbnailState extends State<_PdfThumbnail> {
  late Future<Uint8List?> _image;
  int _seenRevision = 0;

  @override
  void initState() {
    super.initState();
    _seenRevision = widget.app.blobRevision;
    _image = _render();
  }

  @override
  void didUpdateWidget(_PdfThumbnail old) {
    super.didUpdateWidget(old);
    // Same card, but the bytes may have arrived since the last look, or the
    // card may now name another file.
    if (old.hash != widget.hash ||
        widget.app.blobRevision != _seenRevision) {
      _seenRevision = widget.app.blobRevision;
      _image = _render();
    }
  }

  Future<Uint8List?> _render() =>
      PdfPages.pageImage(widget.app, widget.hash, 0)
          .catchError((Object _) => null);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: _image,
        builder: (context, snap) => snap.data == null
            ? Container(
                height: 120,
                color: OnoteColors.paper100,
                child: Center(
                  child: Icon(Icons.picture_as_pdf_outlined,
                      size: OnoteIcon.xl, color: context.surfaces.textDisabled),
                ),
              )
            : pdfThumbnailImage(
                snap.data!, MediaQuery.devicePixelRatioOf(context)),
      );
}

/// The thumbnail's height on screen.
const double kPdfThumbnailHeight = 160;

/// A rendered PDF page as a card thumbnail.
///
/// The page arrives at [kPdfPageScale] (2x) and a slide can be several
/// thousand pixels tall; without [Image.cacheHeight] the whole bitmap is
/// decoded and held for a 160-pixel strip, once per card on screen. The decode
/// is capped at the size it is drawn, at this screen's pixel density.
@visibleForTesting
Widget pdfThumbnailImage(Uint8List bytes, double devicePixelRatio) =>
    Image.memory(bytes,
        height: kPdfThumbnailHeight,
        cacheHeight: (kPdfThumbnailHeight * devicePixelRatio).round(),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        gaplessPlayback: true);
