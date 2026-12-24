import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/export/save_where.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/ui/keep_code.dart';

/// Saving a code that is shown once: the file holds it, and only a file that
/// was really written counts as kept.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('keep-code-'));
  tearDown(() => dir.deleteSync(recursive: true));

  /// Presses Save with the system's dialog answering [path], and returns how
  /// often the code counted as kept and the name that was suggested.
  Future<({int saved, String? name})> save(WidgetTester t, String? path) async {
    var saved = 0;
    String? name;
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        home: Scaffold(
            body: KeepCodeButtons(
                code: 'ABCD',
                fileName: 'Openote recovery code',
                text: 'code: ABCD\r\n',
                choose: (n) async {
                  name = n;
                  return path == null ? null : SaveSpot(path);
                },
                onSaved: () => saved++))));
    final press = t
        .widgetList<OutlinedButton>(find.bySubtype<OutlinedButton>())
        .last
        .onPressed! as Future<void> Function();
    await t.runAsync(press);
    await t.pump();
    return (saved: saved, name: name);
  }

  testWidgets('the code goes into the chosen file', (t) async {
    final f = File('${dir.path}/c.txt');
    expect(
        await save(t, f.path), (saved: 1, name: 'Openote recovery code.txt'));
    expect(f.readAsStringSync(), 'code: ABCD\r\n');
  });

  testWidgets('backing out keeps nothing and says nothing', (t) async {
    expect((await save(t, null)).saved, 0);
    expect(find.textContaining('Couldn'), findsNothing);
  });

  testWidgets('a file that cannot be written is said, not counted as kept',
      (t) async {
    expect((await save(t, '${dir.path}/missing/c.txt')).saved, 0);
    expect(find.textContaining('Couldn'), findsOneWidget);
  });
}
