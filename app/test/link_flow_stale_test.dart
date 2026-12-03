// Ctrl+K awaits a dialog, and the text can change while it is open (#107).
//
// `runLinkFlow` worked out where the link goes before the dialog, then wrote
// the result into the controller after it: at offsets that no longer meant
// the same thing if a pull, a paste or another edit had moved the text, and
// into a controller whose editor had gone away.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/ui/link_dialog.dart';

import 'support/app.dart';

void main() {
  late TextEditingController ctl;
  late Future<bool> result;

  Future<void> open(WidgetTester t, {bool keepHost = true}) async {
    ctl = TextEditingController(text: 'see the docs please')
      ..selection = const TextSelection(baseOffset: 8, extentOffset: 12);
    addTearDown(() {
      try {
        ctl.dispose();
      } catch (_) {}
    });
    await t.pumpWidget(testApp(Builder(
      builder: (context) => Scaffold(
        body: TextButton(
            onPressed: () => result = runLinkFlow(context, ctl),
            child: const Text('go')),
      ),
    )));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
  }

  Future<void> typeAddressAndInsert(WidgetTester t) async {
    final fields = find.byType(TextField);
    await t.enterText(fields.last, 'https://example.com');
    await t.tap(find.text('Insert'));
    await t.pumpAndSettle();
  }

  testWidgets('the link goes in when nothing moved', (t) async {
    await open(t);
    await typeAddressAndInsert(t);
    expect(await result, isTrue);
    expect(ctl.text, contains('https://example.com'));
  });

  testWidgets('text that changed while the dialog was open is left alone',
      (t) async {
    await open(t);
    // A remote change arrives under the open dialog.
    ctl.value = const TextEditingValue(
        text: 'NEW LINE\nsee the docs please',
        selection: TextSelection.collapsed(offset: 0));
    await typeAddressAndInsert(t);
    expect(await result, isFalse, reason: 'the place it meant is not there');
    expect(ctl.text, 'NEW LINE\nsee the docs please',
        reason: 'nothing was written at the old offsets');
  });

  testWidgets('a host that is gone by the time the dialog closes writes '
      'nothing', (t) async {
    await open(t);
    final before = ctl.text;
    // The editor goes away while the dialog is up: its page changed.
    await t.pumpWidget(testApp(const SizedBox()));
    await typeAddressAndInsert(t);
    expect(await result, isFalse);
    expect(ctl.text, before);
  });
}
