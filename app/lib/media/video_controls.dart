import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import '../ui/click_cursor.dart';
import '../ui/icon_tap.dart';

/// A video playing on the page, with Openote's own play bar.
///
/// For the system engine (Windows, macOS: see in_page_video.dart), which draws
/// frames and nothing else. On Linux, media_kit draws its own bar.
///
/// The bar: play or pause, the time, the place in the video (drag or click to
/// move), sound on or off, and full screen. It shows while the pointer is on
/// the video or the video is paused, and fades after a moment of stillness
/// while it plays, so it never sits over a lecture's slides for long. A click
/// on the picture plays or pauses, as in every player people know.
///
/// The bar sits over a dark scrim on the video itself, so it is white on
/// black in light and dark themes alike: the video, not the theme, is the
/// background.
class VideoControls extends StatefulWidget {
  const VideoControls(
      {super.key, required this.controller, this.fullScreen = false});

  final VideoPlayerController controller;

  /// Shown filling the window, with Exit full screen in place of Full screen.
  final bool fullScreen;

  @override
  State<VideoControls> createState() => _VideoControlsState();
}

class _VideoControlsState extends State<VideoControls> {
  static const _fadeAfter = Duration(milliseconds: 2500);

  bool _hover = false;
  bool _shown = true;
  Timer? _fade;

  /// While the place is being dragged: where the thumb is, so it does not
  /// jump back to the playing position between seeks.
  double? _dragging;

  VideoPlayerController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_changed);
    _wake();
  }

  @override
  void didUpdateWidget(VideoControls old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _fade?.cancel();
    _c.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Show the bar, and hide it again after a still moment if it is playing.
  void _wake() {
    _fade?.cancel();
    if (!_shown) setState(() => _shown = true);
    _fade = Timer(_fadeAfter, () {
      if (mounted && _c.value.isPlaying && !_hover && _dragging == null) {
        setState(() => _shown = false);
      }
    });
  }

  Future<void> _playPause() async {
    final v = _c.value;
    if (v.isPlaying) {
      await _c.pause();
    } else {
      // At the end, Play starts again from the beginning.
      if (v.duration > Duration.zero && v.position >= v.duration) {
        await _c.seekTo(Duration.zero);
      }
      await _c.play();
    }
    _wake();
  }

  Future<void> _mute() async {
    await _c.setVolume(_c.value.volume > 0 ? 0 : 1);
    _wake();
  }

  Future<void> _toggleFullScreen() async {
    if (widget.fullScreen) {
      Navigator.of(context).maybePop();
      return;
    }
    await Navigator.of(context, rootNavigator: true).push(PageRouteBuilder<void>(
      opaque: true,
      barrierColor: Colors.black,
      transitionDuration: OnoteMotion.of(context, OnoteMotion.standard),
      reverseTransitionDuration: OnoteMotion.of(context, OnoteMotion.standard),
      pageBuilder: (_, __, ___) => _FullScreenVideo(controller: _c),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
    if (mounted) _wake();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final v = _c.value;
    final total = v.duration;
    final at = _dragging != null
        ? Duration(milliseconds: (_dragging! * total.inMilliseconds).round())
        : v.position;
    final fraction = total.inMilliseconds > 0
        ? (at.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final showBar = _shown || !v.isPlaying || _hover || _dragging != null;

    return MouseRegion(
      onEnter: (_) {
        _hover = true;
        _wake();
      },
      onHover: (_) => _wake(),
      onExit: (_) => setState(() => _hover = false),
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // The picture, letterboxed to its own shape. A click plays or
            // pauses.
            ClickCursor(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _playPause,
                child: Center(
                  child: AspectRatio(
                    aspectRatio: v.isInitialized && v.aspectRatio > 0
                        ? v.aspectRatio
                        : 16 / 9,
                    child: VideoPlayer(_c),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                ignoring: !showBar,
                child: AnimatedOpacity(
                  opacity: showBar ? 1 : 0,
                  duration: OnoteMotion.of(context, OnoteMotion.standard),
                  child: Container(
                    color: Colors.black54,
                    padding: const EdgeInsets.fromLTRB(4, 2, 8, 2),
                    child: Row(
                      children: [
                        _button(
                          v.isPlaying ? Icons.pause : Icons.play_arrow,
                          v.isPlaying ? l.videoPause : l.videoPlay,
                          _playPause,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '${_time(at, total)} / ${_time(total, total)}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                                fontFeatures: [FontFeature.tabularFigures()]),
                          ),
                        ),
                        Expanded(child: _place(l, fraction, total)),
                        _button(
                          v.volume > 0 ? Icons.volume_up : Icons.volume_off,
                          v.volume > 0 ? l.videoMute : l.videoUnmute,
                          _mute,
                        ),
                        _button(
                          widget.fullScreen
                              ? Icons.fullscreen_exit
                              : Icons.fullscreen,
                          widget.fullScreen
                              ? l.videoExitFullScreen
                              : l.videoFullScreen,
                          _toggleFullScreen,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(IconData icon, String label, VoidCallback onPressed) =>
      Tooltip(
        message: label,
        child: IconTap(
          icon: icon,
          label: label,
          onPressed: onPressed,
          size: 20,
          width: 32,
          height: 32,
          color: Colors.white,
        ),
      );

  Widget _place(L l, double fraction, Duration total) => Semantics(
        label: l.videoPosition,
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            activeTrackColor: Colors.white,
            inactiveTrackColor: Colors.white24,
            thumbColor: Colors.white,
            overlayColor: Colors.white24,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
          ),
          child: Slider(
            value: fraction,
            mouseCursor: WidgetStateMouseCursor.clickable,
            onChangeStart: (f) => setState(() => _dragging = f),
            onChanged: total > Duration.zero
                ? (f) {
                    setState(() => _dragging = f);
                    _c.seekTo(_at(f, total));
                  }
                : null,
            onChangeEnd: (f) async {
              await _c.seekTo(_at(f, total));
              if (mounted) setState(() => _dragging = null);
              _wake();
            },
          ),
        ),
      );

  static Duration _at(double f, Duration total) =>
      Duration(milliseconds: (f * total.inMilliseconds).round());

  /// `m:ss`, or `h:mm:ss` when the video is an hour or more.
  static String _time(Duration d, Duration total) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (total.inHours > 0) return '$h:${m.toString().padLeft(2, '0')}:$s';
    return '${d.inMinutes}:$s';
  }
}

/// The video filling the window. Escape or Exit full screen goes back to the
/// page; Space plays or pauses. The same player, so nothing restarts.
class _FullScreenVideo extends StatelessWidget {
  const _FullScreenVideo({required this.controller});
  final VideoPlayerController controller;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(context).maybePop(),
          const SingleActivator(LogicalKeyboardKey.space): () =>
              controller.value.isPlaying
                  ? controller.pause()
                  : controller.play(),
        },
        child: Focus(
          autofocus: true,
          // A route of its own has no Material under it, and the place bar
          // (a Slider) needs one.
          child: Material(
            color: Colors.black,
            child: VideoControls(controller: controller, fullScreen: true),
          ),
        ),
      );
}
