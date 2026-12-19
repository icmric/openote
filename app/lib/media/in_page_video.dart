import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:media_kit_video/media_kit_video.dart' as mkv;
import 'package:video_player/video_player.dart';

import 'video_controls.dart';

/// Which engine plays a video in the page on this machine.
enum VideoEngine {
  /// libmpv through media_kit. Linux: a distribution package the .deb and the
  /// .rpm declare, so it costs the download nothing.
  mpv,

  /// The system's own engine through video_player: Media Foundation on
  /// Windows (video_player_win), AVFoundation on macOS. Nothing ships beside
  /// the app for it.
  system,
}

/// One video, opened for playing in the page.
///
/// **Why there are two engines** (18 Dec 2026). Until then every desktop played
/// through libmpv, which Windows carried beside openote.exe with ANGLE: 48 MB,
/// two fifths of the install. Flutter's own `video_player` had no Windows or
/// Linux version when video was added (0.4.2), so media_kit was the one way to
/// play on all three. A Windows version of `video_player` now exists and plays
/// through Media Foundation, the engine behind the Films & TV app, drawing
/// straight from the graphics card. What changes for the person:
///
///  * Windows plays what Windows Media Player plays: MP4, MOV, M4V, MKV, WMV
///    and AVI with the usual codecs. HEVC, AV1, VP9 and MPEG-2 need the
///    Microsoft Store's (free, or for HEVC cheap) extensions on machines that
///    lack them; FLV does not play. A video that will not play says so and
///    keeps **Open in your usual player**, as before.
///  * The play bar is Openote's own ([VideoControls]), because video_player has
///    none.
///
/// Nothing here touches the notebook: the file is only read. A failure is a
/// thrown error from [open], which the block shows as "Couldn't play this
/// video." with the reason on hover, never a red screen.
abstract class InPageVideo {
  /// The engine for this machine, fixed at start-up.
  static VideoEngine get engine =>
      Platform.isLinux ? VideoEngine.mpv : VideoEngine.system;

  /// A player for [path], not yet opened. Cheap: nothing is decoded until
  /// [open].
  factory InPageVideo(String path) => engine == VideoEngine.mpv
      ? _MpvVideo(path)
      : _SystemVideo(path);

  InPageVideo._();

  /// Opens the file and starts playing. Throws when the engine cannot.
  Future<void> open();

  /// True once [view] has something to show. libmpv draws its own loading
  /// state, so at once; the system engine once the file is open.
  bool get isOpen;

  /// The playing video with its controls, filling the box it is given.
  Widget view();

  /// Gives back the decoder, the GPU surface and the file handle.
  Future<void> dispose();
}

class _MpvVideo extends InPageVideo {
  _MpvVideo(this.path) : super._();
  final String path;
  mk.Player? _player;
  mkv.VideoController? _controller;

  @override
  Future<void> open() async {
    final player = mk.Player();
    _player = player;
    _controller = mkv.VideoController(player);
    await player.open(mk.Media(path));
  }

  @override
  bool get isOpen => _controller != null;

  @override
  Widget view() => mkv.Video(controller: _controller!);

  @override
  Future<void> dispose() async {
    final player = _player;
    _player = null;
    _controller = null;
    await player?.dispose();
  }
}

class _SystemVideo extends InPageVideo {
  _SystemVideo(this.path) : super._();
  final String path;
  VideoPlayerController? _controller;

  @override
  Future<void> open() async {
    final controller = VideoPlayerController.file(File(path));
    _controller = controller;
    await controller.initialize();
    // initialize() can finish with the error in the value rather than throw.
    final error = controller.value.errorDescription;
    if (controller.value.hasError) throw StateError(error ?? 'no detail');
    await controller.play();
  }

  @override
  bool get isOpen => _controller?.value.isInitialized ?? false;

  @override
  Widget view() => VideoControls(controller: _controller!);

  @override
  Future<void> dispose() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
