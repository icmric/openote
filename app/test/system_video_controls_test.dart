// The play bar Openote draws for the system's own video engine (Windows and
// macOS: lib/media/video_controls.dart). These run on any machine: the engine
// is a fake that answers the way video_player_win and AVFoundation do, so what
// is checked is the bar itself. That a real file plays is checked on a real
// Windows machine, which no test here can be.
import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/media/in_page_video.dart';
import 'package:openote/media/video_controls.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _FakeEngine extends VideoPlayerPlatform {
  final calls = <String>[];
  final _events = <int, StreamController<VideoEvent>>{};
  var _next = 0;
  Duration position = Duration.zero;
  bool failToOpen = false;

  @override
  Future<void> init() async {}

  @override
  Future<int?> create(DataSource dataSource) async => _open();

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async =>
      _open();

  int _open() {
    final id = _next++;
    final c = StreamController<VideoEvent>();
    _events[id] = c;
    scheduleMicrotask(() {
      if (failToOpen) {
        c.addError(PlatformException(
            code: 'VideoError', message: 'unsupported format'));
        return;
      }
      c.add(VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(minutes: 3, seconds: 5),
        size: const Size(1280, 720),
      ));
    });
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _events[playerId]!.stream;

  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> play(int playerId) async => calls.add('play');
  @override
  Future<void> pause(int playerId) async => calls.add('pause');
  @override
  Future<void> setVolume(int playerId, double volume) async =>
      calls.add('volume $volume');
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> seekTo(int playerId, Duration to) async {
    calls.add('seek ${to.inSeconds}');
    position = to;
  }

  @override
  Future<Duration> getPosition(int playerId) async => position;
  @override
  Widget buildView(int playerId) => const SizedBox.expand();
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand();
  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}
  @override
  Future<void> dispose(int playerId) async {
    calls.add('dispose');
    await _events.remove(playerId)?.close();
  }
}

Widget _host(Widget child) => MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(body: SizedBox(width: 640, height: 360, child: child)),
    );

void main() {
  late _FakeEngine engine;
  setUp(() {
    engine = _FakeEngine();
    VideoPlayerPlatform.instance = engine;
  });

  Future<VideoPlayerController> opened(WidgetTester t) async {
    final c = VideoPlayerController.file(File('lecture.mp4'));
    await t.runAsync(c.initialize);
    return c;
  }

  testWidgets('Linux keeps libmpv; every other desktop uses its own engine',
      (t) async {
    expect(InPageVideo.engine,
        Platform.isLinux ? VideoEngine.mpv : VideoEngine.system);
  });

  testWidgets('the bar shows the time and plays and pauses', (t) async {
    final c = await opened(t);
    await t.pumpWidget(_host(VideoControls(controller: c)));
    expect(find.text('0:00 / 3:05'), findsOneWidget);
    expect(find.byTooltip('Play'), findsOneWidget);

    await t.tap(find.byTooltip('Play'));
    await t.pump();
    expect(engine.calls, contains('play'));
    expect(find.byTooltip('Pause'), findsOneWidget);

    await t.tap(find.byTooltip('Pause'));
    await t.pump();
    expect(engine.calls, contains('pause'));
    await t.runAsync(c.dispose);
  });

  testWidgets('a click on the picture plays', (t) async {
    final c = await opened(t);
    await t.pumpWidget(_host(VideoControls(controller: c)));
    await t.tapAt(t.getCenter(find.byType(VideoPlayer)));
    await t.pump();
    expect(engine.calls, contains('play'));
    await t.runAsync(c.dispose);
  });

  testWidgets('sound goes off and back on', (t) async {
    final c = await opened(t);
    await t.pumpWidget(_host(VideoControls(controller: c)));
    await t.tap(find.byTooltip('Mute'));
    await t.pump();
    expect(engine.calls, contains('volume 0.0'));
    await t.tap(find.byTooltip('Sound on'));
    await t.pump();
    expect(engine.calls, contains('volume 1.0'));
    await t.runAsync(c.dispose);
  });

  testWidgets('dragging the place moves the video there', (t) async {
    final c = await opened(t);
    await t.pumpWidget(_host(VideoControls(controller: c)));
    final slider = find.byType(Slider);
    // The far right of the track is the end.
    await t.tapAt(t.getTopRight(slider) + const Offset(-14, 12));
    await t.pump();
    expect(engine.calls.where((s) => s.startsWith('seek')), isNotEmpty);
    final last = engine.calls.lastWhere((s) => s.startsWith('seek'));
    expect(int.parse(last.split(' ').last), greaterThan(150),
        reason: 'near the end of a 3:05 video');
    await t.runAsync(c.dispose);
  });

  testWidgets('full screen fills the window and Escape comes back', (t) async {
    final c = await opened(t);
    await t.pumpWidget(_host(VideoControls(controller: c)));
    await t.tap(find.byTooltip('Full screen'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Exit full screen'), findsOneWidget);
    expect(find.byType(VideoPlayer, skipOffstage: false), findsNWidgets(2),
        reason: 'the same player, shown again over the page');

    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byTooltip('Exit full screen'), findsNothing);
    expect(engine.calls, isNot(contains('dispose')),
        reason: 'coming back does not stop the video');
    await t.runAsync(c.dispose);
  });

  testWidgets('every control has the hand pointer', (t) async {
    final c = await opened(t);
    await t.pumpWidget(_host(VideoControls(controller: c)));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    for (final tip in ['Play', 'Mute', 'Full screen']) {
      await mouse.moveTo(t.getCenter(find.byTooltip(tip)));
      await t.pump();
      expect(
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.click,
          reason: tip);
    }
    await mouse.moveTo(t.getCenter(find.byType(Slider)));
    await t.pump();
    expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.click,
        reason: 'the place bar');
    await t.runAsync(c.dispose);
  });

  testWidgets('a file the engine cannot read throws, for the card to show',
      (t) async {
    engine.failToOpen = true;
    final c = VideoPlayerController.file(File('clip.flv'));
    Object? failure;
    await t.runAsync(() async {
      try {
        await c.initialize();
      } catch (e) {
        failure = e;
      }
    });
    expect(failure, isNotNull);
    await t.runAsync(c.dispose);
  });
}
