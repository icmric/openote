/// The one click that fetches the video player.
///
/// **The sentence this dialog exists to make impossible.** A student opens a
/// notebook on a train, reaches the page with last week's lecture on it, and
/// concludes the recording is gone. It is not gone — it is sitting in
/// `<notebook>.onotebook/media/`, exactly where it was, and the only thing
/// missing is the code that decodes it. So the first line of this dialog says
/// where the video is, before it says anything about a download, and the
/// offline message says the same thing again.
///
/// Jargon rule (PLANNING, "no jargon"): nothing the student reads names
/// libmpv, ANGLE, a codec, a DLL or a URL. Those live under **Details
/// (advanced)**, folded away, the same shape as `open_notice_dialog.dart` and
/// `save_problem_dialog.dart`.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import '../ui/advanced_details.dart';
import '../ui/onote_dialog.dart';
import 'video_engine.dart';
import 'video_playback.dart';

/// Offer the download, and do it if the student says yes. Returns true when
/// the engine is installed and loaded by the time it closes.
Future<bool> showGetVideoPlayer(BuildContext context) async =>
    await showOnoteDialog<bool>(
      context: context,
      builder: (_) => const _GetVideoPlayerDialog(),
    ) ??
    false;

class _GetVideoPlayerDialog extends StatefulWidget {
  const _GetVideoPlayerDialog();

  @override
  State<_GetVideoPlayerDialog> createState() => _GetVideoPlayerDialogState();
}

class _GetVideoPlayerDialogState extends State<_GetVideoPlayerDialog> {
  double _progress = 0;
  bool _running = false;
  EngineStep? _step;
  EngineInstallFailure? _failed;

  static String get _size =>
      '${(VideoEngine.installedBytes / 1024 / 1024).round()} MB';

  Future<void> _get() async {
    setState(() {
      _running = true;
      _failed = null;
      _progress = 0;
      _step = EngineStep.starting;
    });
    try {
      await VideoEngine.install(
        fetch: VideoEngine.networkFetch,
        onProgress: (f, step) {
          if (!mounted) return;
          setState(() {
            _progress = f;
            _step = step;
          });
        },
      );
      await VideoPlayback.reprobe();
      if (mounted) Navigator.pop(context, VideoPlayback.available);
    } on EngineInstallFailure catch (e) {
      if (mounted) {
        setState(() {
          _running = false;
          _failed = e;
        });
      }
    }
  }

  String _stepIn(L l) => switch (_step) {
        null => '',
        EngineStep.starting => l.vplayStarting,
        EngineStep.getting => l.vplayGetting,
        EngineStep.checking => l.vplayChecking,
        EngineStep.finishing => l.vplayFinishing,
        EngineStep.done => l.commonDone,
      };

  @override
  Widget build(BuildContext context) {
    final failed = _failed;
    final l = L.of(context);
    return AlertDialog(
      icon: Icon(failed == null ? Icons.play_circle_outline : Icons.error_outline,
          color: failed == null ? null : OnoteColors.danger),
      title: Text(failed == null ? l.vplayTitle : l.vplayFailedTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(failed?.messageIn(l) ?? l.vplayIntro(_size)),
            const SizedBox(height: 10),
            Text(
              l.vplaySkip,
              style: TextStyle(fontSize: 12, color: context.surfaces.textDisabled),
            ),
            if (_running) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                  value: _progress <= 0 ? null : _progress),
              const SizedBox(height: 6),
              Text(_stepIn(l), style: const TextStyle(fontSize: 12)),
            ],
            if (failed != null) ...[
              const SizedBox(height: 4),
              AdvancedDetails(failed.details),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              _running ? null : () => Navigator.pop(context, false),
          child: Text(failed == null ? l.updateNotNow : l.commonClose),
        ),
        FilledButton(
          onPressed: _running ? null : _get,
          child: Text(failed == null ? l.vplayGet : l.vplayTryAgain),
        ),
      ],
    );
  }
}
