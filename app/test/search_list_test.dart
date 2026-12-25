import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/ui/link_dialog.dart';
import 'package:openote/ui/page_list.dart';

PageChoice _page(String id, String title,
        {String? section, bool locked = false, bool here = false}) =>
    (
      id: id,
      title: title,
      section: section,
      level: 0,
      locked: locked,
      here: here
    );

void main() {
  final pages = [
    _page('1', 'Welcome'),
    _page('2', 'Forces', section: 'Physics'),
    _page('3', 'Waves', section: 'Physics', locked: true),
    _page('4', 'Acids', section: 'Chemistry', here: true),
    _page('5', '', section: 'Chemistry'),
  ];

  Future<void> show(WidgetTester t, Widget Function(BuildContext) body) async {
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(body: Builder(builder: body)),
    ));
    await t.pumpAndSettle();
  }

  testWidgets('pages sit under their sections, and a search keeps the heading',
      (t) async {
    PageChoice? got;
    await show(t, (_) => PageList(pages: pages, onPick: (p) => got = p));
    expect(find.text('Physics'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.text('Acids (this page)'), findsOneWidget);
    expect(find.text('Untitled page'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'wav');
    await t.pump();
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Forces'), findsNothing);
    expect(find.text('Chemistry'), findsNothing);
    await t.testTextInput.receiveAction(TextInputAction.done);
    expect(got?.id, '3');
  });

  testWidgets('the arrow keys choose a page in the Link window', (t) async {
    LinkChoice? got;
    await show(
        t,
        (c) => TextButton(
            onPressed: () async => got =
                await showLinkDialog(c, label: 'see', pages: pages),
            child: const Text('open')));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextField, 'Find a page'));
    await t.pump();
    for (final k in [
      LogicalKeyboardKey.arrowDown, // Welcome
      LogicalKeyboardKey.arrowDown, // Forces
      LogicalKeyboardKey.enter,
    ]) {
      await t.sendKeyEvent(k);
      await t.pumpAndSettle();
    }
    expect((got?.label, got?.target, got?.wiki), ('see', '2', true));
  });
}
