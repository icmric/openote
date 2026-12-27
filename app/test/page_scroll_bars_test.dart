// The page has a scroll bar each way (owner, 25 Dec 2026: "we dont have a
// horizontal scroll bar, we have a vertical one but not horizontal").
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/canvas/canvas_controller.dart';
import 'package:openote/canvas/page_scroll_bars.dart';

const _view = Size(800, 600);
final _down = find.byKey(const ValueKey('page-scroll-down'));
final _across = find.byKey(const ValueKey('page-scroll-across'));

void main() {
  late CanvasController c;
  late List<int> claimed;

  Future<void> show(WidgetTester tester, Size page) async {
    claimed = [];
    c = CanvasController()
      ..viewport = _view
      ..pageSize = page;
    await tester.pumpWidget(MaterialApp(
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox.fromSize(
          size: _view,
          child: AnimatedBuilder(
            animation: c,
            builder: (_, __) =>
                PageScrollBars(controller: c, onClaim: claimed.add),
          ),
        ),
      ),
    ));
  }

  testWidgets('each shows only when there is more that way', (tester) async {
    await show(tester, const Size(800, 600));
    expect(_down, findsNothing);
    expect(_across, findsNothing);
    await show(tester, const Size(800, 2000));
    expect(_down, findsOneWidget);
    expect(_across, findsNothing);
    await show(tester, const Size(2400, 600));
    expect(_down, findsNothing);
    expect(_across, findsOneWidget);
    // Zoomed out until it all fits, it goes.
    c.zoomTo(Offset.zero, .3);
    await tester.pump();
    expect(_across, findsNothing);
  });

  testWidgets('dragging the bottom bar moves the page across, end to end',
      (tester) async {
    await show(tester, const Size(2400, 2000));
    final bar = tester.getRect(_across);
    expect(bar.bottom, _view.height);
    expect(bar.overlaps(tester.getRect(_down)), isFalse);

    final g = await tester.startGesture(bar.centerLeft + const Offset(20, 0));
    await g.moveBy(const Offset(30, 0));
    await g.moveBy(const Offset(100, 0));
    await tester.pump();
    expect(c.offset.dx, lessThan(0));
    expect(c.offset.dy, 0);
    await g.moveBy(const Offset(2000, 0));
    await tester.pump();
    expect(c.offset.dx, _view.width - 2400);
    await g.up();
    expect(claimed, hasLength(1), reason: 'the page beneath must not have it');
  });

  testWidgets('a click on the track jumps there', (tester) async {
    await show(tester, const Size(2400, 2000));
    await tester.tapAt(tester.getRect(_across).centerRight - const Offset(6, 0));
    await tester.pump();
    expect(c.offset.dx, _view.width - 2400);
    await tester.tapAt(tester.getRect(_down).bottomCenter - const Offset(0, 6));
    await tester.pump();
    expect(c.offset.dy, _view.height - 2000);
  });
}
