// What a ray diagram says beside its rays: right by the textbook, for every
// lens and mirror, and the same as what is drawn.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flow_parts.dart';
import 'package:openote/model/models.dart';
import 'package:openote/model/ray_measures.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/diagram_follow.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/study/flashcards.dart' show shapeAnswer;

import 'support/sqlite.dart';

void main() {
  final have = initSqliteForTests();
  if (!have) return;
  late Repository repo;
  late Directory tmp;
  late AppState app;

  setUp(() async {
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_measure_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Light');
    app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    await app
        .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    app.blocks.clear();
    app.insertDiagram(DiagramKind.rays, const Offset(300, 200));
  });
  tearDown(() {
    AppState.syncLogEnabled = true;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  Block? find(String r) => app.blocks.where((b) => b.content['ray'] == r).firstOrNull;
  Block role(String r) => find(r)!;
  String? said(String r) => find('$kMeasure$r')?.content['text'] as String?;
  void toggle() => app.toggleMeasures(app.rayAxisOf([role('object')])!);
  void write(String r, String text) {
    final b = role('$kMeasure$r');
    app
      ..select(b.id, edit: true)
      ..pushUndo();
    b.content = {...b.content, 'text': text};
    app
      ..updateBlock(b)
      ..select(null);
  }

  test('nothing is measured until it is asked for, and it all goes again', () {
    int marks() => app.blocks.where((b) => '${b.content['ray']}'.startsWith(kMeasure)).length;
    final was = app.blocks.length;
    expect(marks(), 0);
    toggle();
    expect(marks(), 10);
    toggle();
    expect(app.blocks.length, was);
    app.undo();
    expect(marks(), 10);
  });

  test('as it arrives: at twice the focus', () {
    toggle();
    expect([for (final r in ['f', 'u', 'v', 'hu', 'image', 'a1', 'a2', 'a3']) said(r)], [
      '10 cm', '20 cm', '20 cm', '7 cm', 'Real\n−1×\n7 cm', '19.3°', '19.3°', '35°', //
    ]);
  });

  // Worked by hand from 1/f = 1/u + 1/v and m = −v/u. 5 cm tall.
  for (final (part, f, u, v, image) in const [
    (FlowPart.convexLens, 10, 30, '15 cm', 'Real\n−0.5×\n2.5 cm'),
    (FlowPart.convexLens, 10, 15, '30 cm', 'Real\n−2×\n10 cm'),
    (FlowPart.convexLens, 10, 5, '10 cm', 'Virtual\n2×\n10 cm'),
    (FlowPart.concaveLens, 10, 15, '6 cm', 'Virtual\n0.4×\n2 cm'),
    (FlowPart.concaveLens, 10, 10, '5 cm', 'Virtual\n0.5×\n2.5 cm'),
    (FlowPart.concaveMirror, 10, 30, '15 cm', 'Real\n−0.5×\n2.5 cm'),
    (FlowPart.concaveMirror, 10, 5, '10 cm', 'Virtual\n2×\n10 cm'),
    (FlowPart.convexMirror, 10, 30, '7.5 cm', 'Virtual\n0.25×\n1.3 cm'),
    (FlowPart.planeMirror, 0, 12, '12 cm', 'Virtual\n1×\n5 cm'),
  ]) {
    test('${part.name}, $u cm away', () {
      app.setFlowPart([role('optic')], part);
      toggle();
      write('hu', '5');
      write('u', '$u cm');
      if (f > 0) write('f', '$f');
      expect(said('u'), '$u cm');
      expect(said('v'), v);
      expect(said('image'), image);
      expect(said('f'), f > 0 ? '$f cm' : null);
      expect(said('hu'), '5 cm');
      // And it is what is drawn.
      double mid(String r) => app.blockRect(role(r)).center.dx;
      expect((mid('image') - mid('optic')).abs() / kRayCm,
          closeTo(double.parse(v.split(' ').first), .06));
      expect((mid('object') - mid('optic')).abs() / kRayCm, closeTo(u, .06));
    });
  }

  test('at the focus there is no image to measure', () {
    toggle();
    write('u', '10');
    expect(said('v'), isNull);
    expect(said('image'), isNull);
    write('u', '30');
    expect(said('v'), '15 cm');
  });

  test('written over the image\'s distance, the thing goes where that is from', () {
    toggle();
    write('v', '15');
    expect(said('u'), '30 cm');
    app.undo();
    expect(said('u'), '20 cm');
  });

  test('a comma is kept, and words of somebody\'s own are too', () {
    toggle();
    write('u', '12,5');
    expect(said('u'), '12,5 cm');
    write('a1', 'θ');
    write('u', '15');
    expect(said('a1'), 'θ');
    expect(said('v'), '30 cm');
  });

  test('they change while it is dragged, in halves of a centimetre', () {
    toggle();
    app
      ..select(role('object').id)
      ..pushUndo()
      ..setDragging(true)
      ..moveSelectedBy(20, 0);
    expect(said('u'), '17.5 cm');
    app.moveSelectedBy(24, 0);
    expect(said('u'), '15 cm');
    expect(said('v'), '30 cm');
    app
      ..settleSelected()
      ..setDragging(false);
    app.undo();
    expect(said('u'), '20 cm');
  });

  test('one taken away stays away until it is turned on again', () {
    toggle();
    app.removeBlock(role('${kMeasure}a3').id);
    write('u', '15');
    expect(said('a3'), isNull);
    toggle();
    toggle();
    expect(said('a3'), '35°');
  });

  test('nothing is written twice, whatever language the other person has', () {
    toggle();
    app.markDirty();
    final image = role('${kMeasure}image');
    image.content = {...image.content, 'text': 'Reell\n−1×\n7 cm', 'said': 'Reell\n−1×\n7 cm'};
    app.markDirty(); // its box is as wide as those words
    expect(image.content['text'], startsWith('Reell'));
    final was = [for (final b in app.blocks) '${b.toJson()}'];
    app.markDirty();
    expect([for (final b in app.blocks) '${b.toJson()}'], was);
  });

  test('a copy is measured by itself', () {
    toggle();
    app
      ..copyBlocks([...app.blocks])
      ..pasteBlocks();
    final u = [for (final b in app.blocks) if (b.content['ray'] == '${kMeasure}u') b];
    expect(u, hasLength(2));
    write('u', '15');
    expect({for (final b in u) app.blockById(b.id)!.content['text']}, {'15 cm', '20 cm'});
  });

  test('a measure takes all of it along, and is no flashcard', () {
    toggle();
    final b = role('${kMeasure}hu');
    expect(shapeAnswer(b), isEmpty);
    expect(app.alongWith({b.id}), contains(role('optic').id));
    expect(app.sidesOf(b), isEmpty);
    expect(partsFor(role('object')), isEmpty);
    expect(partsFor(role('optic')), kOptics);
    expect(app.canWalk([role('object')]), isFalse);
  });
}
