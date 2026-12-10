// A notice must stay readable while a menu or dialog is open: the dialog's
// scrim darkens the scaffold's snackbar, so the notice is also drawn above it.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/ui/toast.dart';

void main() {
  Future<void> pump(WidgetTester t) async {
    await t.pumpWidget(MaterialApp(
      navigatorObservers: [toastRoutes],
      home: Builder(
          builder: (c) => Scaffold(
                body: TextButton(
                  onPressed: () => showDialog<void>(
                      context: c, builder: (_) => const AlertDialog(content: Text('dlg'))),
                  child: const Text('open'),
                ),
              )),
    ));
  }

  testWidgets('with a dialog open the notice is above its scrim', (t) async {
    await pump(t);
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    ScaffoldMessenger.of(t.element(find.text('dlg')))
        .showToast(const SnackBar(content: Text('Saved')));
    await t.pump();
    expect(find.byKey(const ValueKey('toast-on-top')), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('toast-on-top')), findsNothing);
    Navigator.of(t.element(find.text('dlg'))).pop();
    await t.pumpAndSettle();
    expect(toastRoutes.popupOpen, isFalse);
  });

  testWidgets('with nothing open it is the ordinary snackbar', (t) async {
    await pump(t);
    ScaffoldMessenger.of(t.element(find.text('open')))
        .showToast(const SnackBar(content: Text('Saved')));
    await t.pump();
    expect(find.byKey(const ValueKey('toast-on-top')), findsNothing);
    expect(find.text('Saved'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });
}
