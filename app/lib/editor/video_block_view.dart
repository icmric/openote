import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../core/platform_open.dart';
import '../media/video_engine_dialog.dart';
import '../media/video_playback.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../store/media_store.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import '../ui/onote_dialog.dart';
import '../ui/media_link_dialog.dart';
import 'dart:async';
import '../ui/toast.dart';
import '../l10n/l10n.dart';
import '../ui/advanced_details.dart';

/// A video or recording kept in the notebook and played in the page.
///
/// content: `{ kind: 'video', media: '<name>', name, mime, size }` — `media`
/// is a filename inside `<notebook>.onotebook/media/` (see store/media_store.dart
/// for why a lecture does not go in the container).
///
/// **The player is not built until Play is pressed.** Every live player is an
/// mpv instance holding a decoder, a GPU texture and a file handle; a page with
/// six recordings on it would open six of them just by being looked at. So the
/// resting state is a poster card that costs nothing, and pressing Stop takes
/// it all back down again. This also means the common case — a page you
/// scrolled past — never touches libmpv at all.
class VideoBlockView extends StatefulWidget {
  const VideoBlockView({super.key, required this.block, required this.app});
  final Block block;
  final AppState app;

  @override
  State<VideoBlockView> createState() => _VideoBlockViewState();
}

class _VideoBlockViewState extends State<VideoBlockView> {
  Player? _player;
  VideoController? _controller;
  Object? _failure;

  String get _name =>
      (widget.block.content['name'] as String?)?.trim().isNotEmpty == true
          ? (widget.block.content['name'] as String).trim()
          : L.of(context).videoDefaultName;

  int get _size => (widget.block.content['size'] as num?)?.toInt() ?? 0;

  /// The file itself, or null when it is not here: a notebook copied without
  /// its `.onotebook`, a sync still bringing the bytes across, or a reference
  /// that does not name something we wrote.
  File? get _file {
    final name = widget.block.content['media'] as String?;
    if (name == null) return null;
    try {
      return MediaStore.resolve(widget.app.currentNotebook, name);
    } catch (_) {
      return null; // no notebook open
    }
  }

  Future<void> _play() async {
    final file = _file;
    if (file == null) return;
    try {
      final player = Player();
      final controller = VideoController(player);
      setState(() {
        _player = player;
        _controller = controller;
        _failure = null;
      });
      await player.open(Media(file.path));
    } catch (e) {
      await _stop();
      if (mounted) setState(() => _failure = e);
    }
  }

  Future<void> _stop() async {
    final player = _player;
    setState(() {
      _player = null;
      _controller = null;
    });
    await player?.dispose();
  }

  @override
  void dispose() {
    // Not awaited: dispose() cannot be async, and mpv tears itself down.
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller != null) return _playing(controller);
    return _poster(context);
  }

  Widget _playing(VideoController controller) => Stack(
        children: [
          Positioned.fill(
            child: Video(controller: controller),
          ),
          // Stop, not pause: this is what gives the decoder and the file handle
          // back. Placed clear of the controls at the bottom.
          Positioned(
            top: 4,
            right: 4,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(Icons.close, size: 16, color: Colors.white),
                visualDensity: VisualDensity.compact,
                tooltip: L.of(context).videoClosePlayer,
                onPressed: _stop,
              ),
            ),
          ),
        ],
      );

  /// The resting state: video-shaped, so the page reads as having a recording
  /// on it rather than a row of buttons, and cheap, because nothing here has
  /// touched a decoder.
  /// Offer the one-off download, then play. The video is already on this
  /// computer, so this is the only thing standing between the card and a
  /// picture — and if the student says no, or is on a train with no signal,
  /// the card carries on exactly as it was.
  Future<void> _getPlayerThenPlay(BuildContext context) async {
    if (await showGetVideoPlayer(context)) {
      if (mounted) await _play();
    } else if (mounted) {
      setState(() {}); // the card's wording depends on what probe now says
    }
  }

  Widget _poster(BuildContext context) {
    final file = _file;
    final playable = file != null && VideoPlayback.available;
    // A video whose player is one click away is NOT the same as a video whose
    // file is missing, and the card must not use the same icon for both: one
    // is a download, the other is a file that did not travel with the
    // notebook. Only the second is bad news.
    final fetchable = file != null &&
        !VideoPlayback.available &&
        VideoPlayback.reason == VideoUnavailable.needsDownload;
    return Container(
      decoration: BoxDecoration(
        color: OnoteColors.graphite900,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Center(
            child: playable
                ? IconButton(
                    icon: const Icon(Icons.play_circle_fill,
                        size: 52, color: Colors.white),
                    tooltip: L.of(context).videoPlayHere,
                    onPressed: _play,
                  )
                : fetchable
                    ? IconButton(
                        icon: Icon(Icons.play_circle_outline,
                            size: 52, color: context.surfaces.textDisabled),
                        tooltip: L.of(context).videoPlayHereGet,
                        onPressed: () => _getPlayerThenPlay(context),
                      )
                    : Icon(
                        file == null
                            ? Icons.videocam_off_outlined
                            : Icons.movie_outlined,
                        size: 40,
                        color: OnoteColors.graphite500),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: Colors.black38,
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Colors.white)),
                        // The reason a video would not play is the system's,
                        // so it shows on hover rather than in the sentence.
                        Tooltip(
                          message: _failure == null ? '' : '$_failure',
                          child: Text(_subtitle(file),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: context.surfaces.textDisabled)),
                        ),
                      ],
                    ),
                  ),
                  if (file != null) ...[
                    IconButton(
                      icon: Icon(Icons.open_in_new,
                          size: 16, color: context.surfaces.textDisabled),
                      visualDensity: VisualDensity.compact,
                      tooltip: L.of(context).videoOpenInPlayer,
                      onPressed: () => _openExternally(context, file),
                    ),
                    IconButton(
                      icon: Icon(Icons.download_outlined,
                          size: 16, color: context.surfaces.textDisabled),
                      visualDensity: VisualDensity.compact,
                      tooltip: L.of(context).commonSaveCopy,
                      onPressed: () => _saveCopy(context, file),
                    ),
                    // Only the Linux case. "Which package to install" is the
                    // wrong answer to "the download has not happened yet",
                    // and offering it there would send a Windows user hunting
                    // for a package manager they do not have.
                    if (VideoPlayback.reason ==
                        VideoUnavailable.missingSystemLibrary)
                      IconButton(
                        icon: Icon(Icons.help_outline,
                            size: 16, color: context.surfaces.textDisabled),
                        visualDensity: VisualDensity.compact,
                        tooltip: L.of(context).videoWhyCantPlay,
                        onPressed: () => _explainMissingLibrary(context),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _subtitle(File? file) {
    final l = L.of(context);
    if (file == null) {
      return widget.block.content['media'] == null
          ? l.videoNoFile
          : l.videoNotInCopy;
    }
    if (_failure != null) return l.videoPlayFailed;
    // The words a student reads when the engine has not been downloaded yet.
    // "Saved on this computer" comes FIRST and the download comes second,
    // because the only wrong conclusion available here is "my lecture is
    // gone" — and on a train, with no signal, this sentence is the whole of
    // what they get to read.
    if (VideoPlayback.reason == VideoUnavailable.needsDownload) {
      return l.videoNeedsPlayerOnce(formatBytes(_size));
    }
    if (!VideoPlayback.available) {
      return l.videoPlaysElsewhere(formatBytes(_size));
    }
    return formatBytes(_size);
  }

  Future<void> _openExternally(BuildContext context, File file) async {
    final ok = await PlatformOpen.file(file.path);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showToast(SnackBar(content: Text(L.of(context).videoNoApp)));
    }
  }

  Future<void> _saveCopy(BuildContext context, File file) async {
    final loc = await getSaveLocation(suggestedName: _name);
    if (loc == null) return;
    final total = await file.length();
    if (!context.mounted) return;
    // **The same dialog the import side uses**, in the other direction. A
    // recording is a gigabyte and the button used to look, for thirty
    // seconds, exactly like a button that had done nothing — so the natural
    // move was to press it again.
    final progress = ValueNotifier<double>(0);
    var dialogOpen = true;
    unawaited(showOnoteDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => MediaCopyDialog(
        name: _name,
        bytes: total,
        progress: progress,
        onCancel: () => Navigator.of(ctx).pop(),
      ),
    ).then((_) => dialogOpen = false));

    final out = File(loc.path);
    try {
      final sink = out.openWrite();
      var done = 0;
      await for (final chunk in file.openRead()) {
        sink.add(chunk);
        done += chunk.length;
        if (total > 0) progress.value = done / total;
      }
      await sink.close();
      if (dialogOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        dialogOpen = false;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showToast(SnackBar(content: Text(L.of(context).savedTo(loc.path))));
      }
    } catch (e) {
      if (dialogOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      // Half a recording is worse than none: it looks like a file and will
      // not play. `MediaStore.add` cleans up after itself the same way.
      try {
        if (out.existsSync()) out.deleteSync();
      } catch (_) {}
      if (context.mounted) {
        showProblemToast(context, L.of(context).copyFailed, details: e);
      }
    } finally {
      progress.dispose();
    }
  }

  void _explainMissingLibrary(BuildContext context) => showOnoteDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(L.of(ctx).videoNeedsPackage),
          content: SizedBox(
            width: 460,
            child: Text(
                L.of(ctx).videoLinuxAdvice(VideoPlayback.missingLibraryCommands),
                style: OnoteType.ui),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(L.of(ctx).commonClose)),
          ],
        ),
      );
}

String formatBytes(int b) => b < 1024
    ? '$b B'
    : b < 1024 * 1024
        ? '${(b / 1024).toStringAsFixed(1)} KB'
        : b < 1024 * 1024 * 1024
            ? '${(b / 1024 / 1024).toStringAsFixed(1)} MB'
            : '${(b / 1024 / 1024 / 1024).toStringAsFixed(2)} GB';
