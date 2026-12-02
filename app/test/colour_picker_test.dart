// **The colour picker** (style guide §7a.3), as the owner agreed it on the
// board on 30 Nov.
//
// A swatch is a choice, not a proposal: *"i dont like that i have to click the
// colour and then apply, id like to just click the colour and then have it
// automatically apply"* — except while the wheel is open, where a swatch is a
// starting point and clicking the same one twice says "that one". The wheel
// has ONE button: *"we should assume that whenever a user sets a colour and
// saves it that they also want to use it then"*, and it keeps the colour in
// My colours. Those can be deleted, *"so they dont end up with a crazy
// list"*.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/color_picker.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  final l = lookupL(const Locale('en'));

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_picker_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Colours');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
  });

  tearDown(() {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  /// A swatch of [c]: the only container painted exactly that colour at
  /// swatch size.
  Finder swatchOf(Color c) => find.byWidgetPredicate((w) =>
      w is Container &&
      w.decoration is BoxDecoration &&
      (w.decoration! as BoxDecoration).color?.toARGB32() == c.toARGB32() &&
      w.constraints?.maxWidth == 22);

  /// A colour from the grid (green, full shade), which nothing else uses.
  final grid = HSLColor.fromAHSL(1, 140, .62, .50).toColor();
  final grid2 = HSLColor.fromAHSL(1, 240, .62, .50).toColor();

  /// Opens the picker as Home's arrow would, and records what it returns.
  Future<List<String?>> open(WidgetTester t,
      {ColourFor kind = ColourFor.text, String? initial = 'C63838'}) async {
    final out = <String?>[];
    var opened = false;
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      theme: onoteTheme(Brightness.light),
      home: Builder(builder: (context) {
        if (!opened) {
          opened = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            out.add(await showOnoteColorPicker(context, app,
                initial: initial,
                kind: kind,
                anchor: const Rect.fromLTWH(100, 40, 42, 30)));
          });
        }
        return const Scaffold(body: SizedBox.expand());
      }),
    ));
    await t.pumpAndSettle();
    return out;
  }

  Future<void> openWheel(WidgetTester t) async {
    await t.tap(find.text(l.colourMore));
    await t.pumpAndSettle();
    expect(find.text(l.colourUse), findsOneWidget, reason: 'the wheel is open');
  }

  testWidgets('it drops under the button that opened it', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(t);
    final panel = t.getRect(find.byType(ColourPanel));
    expect(panel.top, greaterThan(70), reason: 'below the button');
    expect(panel.left, lessThan(130), reason: 'lined up with it');
    expect(find.byType(AlertDialog), findsNothing, reason: 'not a dialog');
  });

  testWidgets('one click on a swatch applies it, closes, and keeps nothing',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final out = await open(t);
    await t.tap(swatchOf(grid));
    await t.pumpAndSettle();
    expect(out, [onoteHexOf(grid)], reason: 'no Apply needed');
    expect(find.byType(ColourPanel), findsNothing, reason: 'closed');
    expect(app.customColors, isEmpty,
        reason:
            'a swatch is already on the panel; My colours is for made ones');
  });

  testWidgets(
      'with the wheel open, a swatch loads, and the same one twice '
      'uses it', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final out = await open(t);
    await openWheel(t);
    await t.tap(swatchOf(grid));
    await t.pumpAndSettle();
    expect(out, isEmpty, reason: 'loaded, not used');
    await t.tap(swatchOf(grid2));
    await t.pumpAndSettle();
    expect(out, isEmpty, reason: 'changing your mind is not deciding');
    await t.tap(swatchOf(grid2));
    await t.pumpAndSettle();
    expect(out, [onoteHexOf(grid2)], reason: 'the second click is the answer');
  });

  testWidgets(
      'a swatch glides the wheel there in about 150ms, and shows the '
      'colour beside the letters', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(t);
    await openWheel(t);
    // The colour square beside "Aa": 30 by 30, in the colour being made.
    Color chip() => (t
            .widget<Container>(find.byWidgetPredicate((w) =>
                w is Container &&
                w.constraints?.maxWidth == 30 &&
                w.constraints?.maxHeight == 30))
            .decoration! as BoxDecoration)
        .color!;
    final start = chip();
    expect(start.toARGB32(), onoteColorFromHex('C63838')!.toARGB32(),
        reason: 'it opened on the colour in use');
    await t.tap(swatchOf(grid));
    await t.pump(); // the frame the glide starts on
    await t.pump(const Duration(milliseconds: 60));
    final mid = chip();
    expect(mid.toARGB32(), isNot(start.toARGB32()), reason: 'on its way');
    expect(mid.toARGB32(), isNot(grid.toARGB32()), reason: 'not there yet');
    await t.pump(const Duration(milliseconds: 100));
    expect(chip().toARGB32(), grid.toARGB32(), reason: 'there by ~150ms');
  });

  testWidgets('Use applies the colour made AND keeps it in My colours',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final out = await open(t);
    await openWheel(t);
    await t.enterText(find.byType(TextField), '1F7A8C');
    await t.pump();
    expect(find.text(l.colourKept), findsOneWidget,
        reason: 'it says it will keep it');
    await t.tap(find.text(l.colourUse));
    await t.pumpAndSettle();
    expect(out, ['1F7A8C']);
    expect(app.customColors, ['1F7A8C']);
    app.cancelPendingSave(); // keeping it armed the settings save
  });

  testWidgets('a colour used twice is kept once, at the front', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.rememberCustomColor('112233');
    app.rememberCustomColor('445566');
    app.rememberCustomColor('112233');
    expect(app.customColors, ['112233', '445566']);
    for (var i = 0; i < 20; i++) {
      app.rememberCustomColor(i.toRadixString(16).padLeft(6, '0'));
    }
    expect(app.customColors.length, AppState.kMyColoursMax);
    app.cancelPendingSave();
  });

  testWidgets('one of My colours can be removed, and Undo puts it back',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.rememberCustomColor('8A6FD1');
    app.rememberCustomColor('1F7A8C');
    await open(t);
    final mine = onoteColorFromHex('8A6FD1')!;
    // A mouse over it shows the cross; the suggested colours and grid have
    // none.
    expect(find.byTooltip(l.colourRemoveTip), findsNothing);
    final g = await t.createGesture(kind: PointerDeviceKind.mouse);
    await g.addPointer(location: t.getCenter(swatchOf(mine)));
    await t.pump();
    expect(find.byTooltip(l.colourRemoveTip), findsOneWidget);
    await t.tap(find.byTooltip(l.colourRemoveTip));
    await t.pump();
    expect(app.customColors, ['1F7A8C'], reason: 'only that one went');
    expect(swatchOf(mine), findsNothing);
    expect(find.text(l.colourRemoved), findsOneWidget,
        reason: 'it says so, in the panel, where Undo can be reached');
    await t.tap(find.text(l.navUndo));
    await t.pump();
    expect(find.byType(ColourPanel), findsOneWidget, reason: 'still open');
    expect(app.customColors, ['1F7A8C', '8A6FD1'], reason: 'back where it was');
    // The hovering mouse leaves, and its tooltip's timers run out.
    await g.moveTo(const Offset(1100, 850));
    await t.pumpAndSettle(const Duration(seconds: 2));
    app.cancelPendingSave();
  });

  testWidgets('and a right-click offers Remove too', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.rememberCustomColor('8A6FD1');
    await open(t);
    await t.tap(swatchOf(onoteColorFromHex('8A6FD1')!),
        buttons: kSecondaryButton);
    await t.pumpAndSettle();
    await t.tap(find.text(l.colourRemove));
    await t.pumpAndSettle();
    expect(app.customColors, isEmpty);
  });

  testWidgets('the + at the end of My colours opens the wheel, even with none',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(t);
    expect(find.text(l.colourMine), findsOneWidget);
    await t.tap(find.byTooltip(l.colourMineAdd));
    await t.pumpAndSettle();
    expect(find.text(l.colourUse), findsOneWidget);
  });

  testWidgets('Automatic is first for text, and answers "auto"', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final out = await open(t);
    await t.tap(find.text(l.colourAutomatic));
    await t.pumpAndSettle();
    expect(out, [kColourAuto]);
    expect(app.customColors, isEmpty, reason: '`auto` is not a colour');
  });

  testWidgets(
      'No highlight is first for a highlight, and No background for a '
      'box', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    var out = await open(t, kind: ColourFor.highlight, initial: 'F7E27A');
    expect(find.text(l.colourAutomatic), findsNothing);
    expect(find.text(l.drawHighlighter), findsOneWidget,
        reason: 'the highlighter colours are suggested');
    await t.tap(find.text(l.colourNoHighlight));
    await t.pumpAndSettle();
    expect(out, [kColourNone]);

    out = await open(t, kind: ColourFor.background, initial: null);
    expect(find.byIcon(Icons.check), findsOneWidget,
        reason: 'no background is what it has now');
    await t.tap(find.text(l.colourNoBackground));
    await t.pumpAndSettle();
    expect(out, [kColourNone]);
  });

  testWidgets('a colour kept with transparency still reads and writes',
      (t) async {
    // Nothing is lost by the transparency slider going: an `RRGGBBAA` colour
    // already in a note round-trips.
    final c = onoteColorFromHex('2F6FB380')!;
    expect(onoteHexOf(c), '2F6FB380');
    expect(onoteHexOf(onoteColorFromHex('2F6FB3')!), '2F6FB3');
  });

  testWidgets('Esc and a click outside close it with no answer', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    var out = await open(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(out, [null]);
    out = await open(t);
    await t.tapAt(const Offset(1100, 800));
    await t.pumpAndSettle();
    expect(out, [null]);
  });
}
