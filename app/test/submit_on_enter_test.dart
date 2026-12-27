import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/ui/submit_on_enter.dart';

void main() {
  Widget host({
    required TextEditingController c,
    required List<Widget> actions,
    int? maxLines = 1,
  }) =>
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => SubmitOnEnter(
              onSubmit: SubmitOnEnter.mainOf(context, actions),
              child: Column(children: [
                TextField(controller: c, autofocus: true, maxLines: maxLines),
                ...actions,
              ]),
            ),
          ),
        ),
      );

  testWidgets('Enter presses the main button when it can be pressed',
      (tester) async {
    var pressed = 0;
    final c = TextEditingController(text: 'name');
    await tester.pumpWidget(host(c: c, actions: [
      FilledButton(onPressed: () => pressed++, child: const Text('Next')),
    ]));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(pressed, 1);
  });

  testWidgets('not when the main button is off, or when it is not plain',
      (tester) async {
    var pressed = 0;
    final c = TextEditingController();
    await tester.pumpWidget(host(c: c, actions: [
      const FilledButton(onPressed: null, child: Text('Next')),
    ]));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpWidget(host(c: c, actions: [
      FilledButton.tonal(onPressed: () => pressed++, child: const Text('Tonal')),
      FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => pressed++,
          child: const Text('Delete')),
    ]));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(pressed, 0);
  });

  testWidgets('not in a box that takes several lines, and not with Shift',
      (tester) async {
    var pressed = 0;
    final c = TextEditingController();
    await tester.pumpWidget(host(c: c, maxLines: null, actions: [
      FilledButton(onPressed: () => pressed++, child: const Text('Next')),
    ]));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(pressed, 0);
    await tester.pumpWidget(host(c: c, actions: [
      FilledButton(onPressed: () => pressed++, child: const Text('Next')),
    ]));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(pressed, 0);
  });

  testWidgets('not while text is being composed by an input method',
      (tester) async {
    var pressed = 0;
    final c = TextEditingController();
    await tester.pumpWidget(host(c: c, actions: [
      FilledButton(onPressed: () => pressed++, child: const Text('Next')),
    ]));
    await tester.pump();
    c.value = const TextEditingValue(
        text: 'ni',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(pressed, 0);
  });
}
