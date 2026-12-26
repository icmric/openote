// The arrows each kind of diagram has: what is offered, what a new one is, and
// that one already there is never changed by it.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/arrow_sorts.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flow_look.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/flow_choices.dart';

import 'support/sqlite.dart';

void main() {
  final have = initSqliteForTests();
  late Repository repo;
  late Directory tmp;
  late AppState app;

  setUp(() async {
    if (!have) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_sorts_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Sorts');
    app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    await app
        .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    app.blocks.clear();
  });
  tearDown(() {
    AppState.syncLogEnabled = true;
    if (!have) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  List<Block> arrows() =>
      [for (final b in app.blocks) if (b.type == BlockType.connector) b];
  List<Block> shapes() =>
      [for (final b in app.blocks) if (b.type == BlockType.shape) b];

  Future<List<FlowChoices>> choices(WidgetTester t, List<Block> of) async {
    late BuildContext context;
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        home: Builder(builder: (c) {
          context = c;
          return const SizedBox();
        })));
    return flowChoices(context, app, of);
  }

  testWidgets('every kind starts with arrows of its own', (t) async {
    for (final kind in DiagramKind.values) {
      app.blocks.clear();
      app.insertDiagram(kind, const Offset(60, 100));
      final sorts = arrowSortsFor(kind);
      for (final a in arrows()) {
        // A line that is only drawn, such as one to a label, is in no kind.
        if (arrowKind(a, app.blockById) != kind) continue;
        expect(sorts.any((s) => s.isOf(ArrowLook.of(a))), isTrue,
            reason: '${kind.name}: ${a.content}');
      }
      expect({for (final s in sorts) s.name}, hasLength(sorts.length));
    }
    app.cancelPendingSave();
  });

  testWidgets('one more is joined the way they are there', (t) async {
    for (final kind in DiagramKind.values) {
      if (kind.isPlaced || kind == DiagramKind.flowchart) continue;
      app.blocks.clear();
      app.insertDiagram(kind, const Offset(300, 300));
      final had = {for (final a in arrows()) a.id};
      app.addFlowShape(shapes().last, FlowSide.bottom);
      final made = arrows().where((a) => !had.contains(a.id)).single;
      expect(arrowSortsFor(kind).first.isOf(ArrowLook.of(made)), isTrue,
          reason: '${kind.name}: ${made.content}');
    }
    app.cancelPendingSave();
  });

  testWidgets('a flowchart beside a database keeps its own', (t) async {
    app.insertDiagram(DiagramKind.flowchart, const Offset(60, 100));
    final first = shapes().single;
    app.insertDiagram(DiagramKind.database, const Offset(400, 100));
    final had = {for (final a in arrows()) a.id};
    app.addFlowShape(first, FlowSide.bottom);
    final made = arrows().where((a) => !had.contains(a.id)).single;
    expect(ArrowLook.of(made).tips.end, FlowTip.arrow);
    app.cancelPendingSave();
  });

  testWidgets('a database says how many at either end, by its table',
      (t) async {
    app.insertDiagram(DiagramKind.database, const Offset(60, 100));
    final a = arrows().single;
    shapes().first.content['text'] = 'Customer\nid';
    var all = await choices(t, [a]);
    expect([for (final c in all) c.id],
        ['route', 'heads', 'start', 'end', 'line', 'color']);
    expect(all[2].label, 'Customer');
    expect([for (final c in all[1].items) c.label],
        ['One to many', 'One to one', 'Many to many', 'Swap ends']);
    for (final (i, tip) in kHowMany.indexed) {
      all[2].items[i].pick();
      expect(ArrowLook.of(app.blockById(a.id)!).tips.start, tip);
      expect(ArrowLook.of(app.blockById(a.id)!).tips.end, FlowTip.oneMany);
    }
    // None of the three now, and the button still shows what it is.
    all = await choices(t, [app.blockById(a.id)!]);
    expect(all[1].items.where((c) => c.on), isEmpty);
    expect((all[1].shown! as FlowLineIcon).ends,
        const FlowTips(FlowTip.zeroMany, FlowTip.oneMany));
    await t.pumpWidget(const SizedBox());
    app.cancelPendingSave();
  });

  testWidgets('swap, and pick for several at once, in one step', (t) async {
    app.insertDiagram(DiagramKind.classes, const Offset(60, 100));
    var all = await choices(t, arrows());
    final ends = all.firstWhere((c) => c.id == 'heads');
    expect(all.map((c) => c.id), isNot(contains('line')),
        reason: 'broken or not is part of what it says');
    ends.items.last.pick();
    for (final a in arrows()) {
      expect(ArrowLook.of(a).tips, const FlowTips(FlowTip.none, FlowTip.hollow));
    }
    ends.items.firstWhere((c) => c.label == 'Dependency').pick();
    for (final a in arrows()) {
      expect(ArrowSort.dependency.isOf(ArrowLook.of(a)), isTrue);
    }
    app
      ..undo()
      ..undo();
    for (final a in arrows()) {
      expect(ArrowLook.of(a).tips, const FlowTips(FlowTip.hollow, FlowTip.none));
    }
    await t.pumpWidget(const SizedBox());
    app.cancelPendingSave();
  });

  testWidgets('one that is none of them keeps its look, and shows it',
      (t) async {
    app.insertDiagram(DiagramKind.foodWeb, const Offset(60, 100));
    final a = arrows().first;
    expect((await choices(t, [a])).map((c) => c.id), isNot(contains('heads')),
        reason: 'only one thing it can be');
    a.content = {...a.content, 'tips': ['dot', 'cross'], 'dash': true};
    final before = a.toJson().toString();
    final ends =
        (await choices(t, [a])).firstWhere((c) => c.id == 'heads');
    expect(a.toJson().toString(), before);
    expect(ends.items.where((c) => c.on), isEmpty);
    expect((ends.shown! as FlowLineIcon).ends,
        const FlowTips(FlowTip.dot, FlowTip.cross));
    app.cancelPendingSave();
  });

  testWidgets('tables from another app are a database, or classes', (t) async {
    Block table(String id, double x) => Block(
        id: id, type: BlockType.shape, x: x, y: 100, w: 160, h: 90,
        content: {'shape': 'entity', 'text': id});
    final a = Block(id: 'c', type: BlockType.connector, x: 0, y: 0, content: {
      'from': {'id': 'A'},
      'to': {'id': 'B'},
      'tips': ['one', 'zeroMany'],
    });
    app.blocks = [table('A', 60), table('B', 400), a];
    expect(arrowKind(a, app.blockById), DiagramKind.database);
    a.content['tips'] = ['none', 'hollowDiamond'];
    expect(arrowKind(a, app.blockById), DiagramKind.classes);
    app.cancelPendingSave();
  });
}
