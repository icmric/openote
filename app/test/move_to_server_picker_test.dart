// Move to my server with more than one server (docs/server/14 §3.4): the
// person chooses where it goes. None is chosen for them, Move stays off until
// one is, and a long list scrolls.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/ui/move_to_server_dialog.dart';
import 'package:openote/ui/server_tile.dart';

Widget host(Widget child) => MaterialApp(
      localizationsDelegates: L.localizationsDelegates,
      supportedLocales: L.supportedLocales,
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('with several servers none is chosen, and the one tapped gets it',
      (tester) async {
    final moved = <String>[];
    MoveTarget t(String name, String address) => MoveTarget(
        name: name,
        address: address,
        move: (_) async {
          moved.add(address);
          return null;
        });
    await tester.pumpWidget(host(MoveToServerDialog(title: 'Kitchen', targets: [
      t('Eric’s notebooks', 'a.example'),
      t('Eric’s notebooks', 'b.example'),
      t('Chess club', 'c.example'),
    ])));
    final l = L.of(tester.element(find.byType(MoveToServerDialog)));
    final move = find.widgetWithText(FilledButton, l.serverMoveConfirm);
    expect(tester.widget<FilledButton>(move).onPressed, isNull);
    // Two of the same name are told apart by their address.
    expect(find.text('a.example'), findsOneWidget);
    expect(find.text('b.example'), findsOneWidget);
    expect(find.text('c.example'), findsNothing);

    await tester.tap(find.text('Chess club'));
    await tester.pump();
    expect(tester.widget<FilledButton>(move).onPressed, isNotNull);
    await tester.tap(find.text('b.example'));
    await tester.pump();
    await tester.tap(move);
    await tester.pumpAndSettle();
    expect(moved, ['b.example']);
  });

  testWidgets('one server needs no choosing', (tester) async {
    await tester.pumpWidget(host(MoveToServerDialog(title: 'Kitchen', targets: [
      MoveTarget(name: 'Mine', address: 'a.example', move: (_) async => null),
    ])));
    final l = L.of(tester.element(find.byType(MoveToServerDialog)));
    expect(find.byType(ServerTile), findsNothing);
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, l.serverMoveConfirm))
            .onPressed,
        isNotNull);
  });

  testWidgets('a long list scrolls instead of growing past the screen',
      (tester) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(MoveToServerDialog(title: 'Kitchen', targets: [
      for (var i = 0; i < 18; i++)
        MoveTarget(
            name: 'Server $i', address: 's$i.example', move: (_) async => null),
    ])));
    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsWidgets);
    await tester.scrollUntilVisible(find.text('Server 17'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Server 17'), findsOneWidget);
  });
}
