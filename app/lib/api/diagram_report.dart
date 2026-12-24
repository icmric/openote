/// The diagrams and charts of a page, told briefly: what an assistant reads
/// to check one, instead of every box and coordinate.
library;

import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import '../state/diagram_blocks.dart';

Map<String, Object?> describeDiagrams(List<Block> page) {
  final (:said, :partOf) =
      flowParts([for (final b in page) if (b.type == BlockType.shape) b]);
  final left = {
    for (final b in page)
      if (b.type == BlockType.shape && !isFrame(b) && !partOf.containsKey(b.id))
        b.id: b
  };
  final frames = [for (final b in page) if (isFrame(b)) b]
    ..sort((a, b) => (a.w * (a.h ?? 0)).compareTo(b.w * (b.h ?? 0)));
  final within = <String, String>{};
  for (final f in frames) {
    for (final b in inFrame(f, page)) {
      within.putIfAbsent(b.id, () => f.id);
    }
  }
  final diagrams = <Map<String, Object?>>[];
  while (left.isNotEmpty) {
    final first = left.values.first;
    final all = wholeDiagramIn(page, [first]);
    diagrams.add(_describe([
      for (final b in all)
        if (!partOf.containsKey(b.id)) b
    ], said, partOf));
    left.remove(first.id);
    for (final b in all) {
      left.remove(b.id);
    }
  }
  final ids = {for (final b in page) b.id};
  return {
    'diagrams': diagrams,
    if (frames.isNotEmpty)
      'frames': [
        for (final f in frames)
          {
            'id': f.id,
            'text': _said(f),
            'has': [
              for (final e in within.entries)
                if (e.value == f.id) e.key
            ],
          }
      ],
    'charts': [
      for (final b in page)
        if (b.type == BlockType.chart)
          {
            'id': b.id,
            'kind': b.content['kind'],
            if (b.content['title'] != null) 'title': b.content['title'],
            'rows': (b.content['cells'] as List?)?.length ?? 0,
            if (b.content['table'] != null) 'followsTable': b.content['table'],
          }
    ],
    'looseArrows': [
      for (final c in page)
        if (c.type == BlockType.connector &&
            !(ids.contains(flowFrom(c).id) && ids.contains(flowTo(c).id)))
          {
            'id': c.id,
            'from': ids.contains(flowFrom(c).id) ? flowFrom(c).id : null,
            'to': ids.contains(flowTo(c).id) ? flowTo(c).id : null,
          }
    ],
  };
}

String _said(Block b) => plainTextOf('${b.content['text'] ?? ''}').trim();

Map<String, Object?> _describe(List<Block> all, Map<String, String> said,
    Map<String, String> partOf) {
  String? on(FlowEnd e) => partOf[e.id] ?? e.id;
  final shapes = [for (final b in all) if (b.type == BlockType.shape) b];
  final arrows = [for (final b in all) if (b.type == BlockType.connector) b];
  final wrong = <String>[];
  for (final s in shapes) {
    final kind = FlowShape.ofBlock(s);
    final out = [
      for (final c in arrows)
        if (on(flowFrom(c)) == s.id && on(flowTo(c)) != s.id) c
    ];
    if (said[s.id]!.isEmpty &&
        kind != FlowShape.jump &&
        flowPictureIn(s) == null) {
      wrong.add('${s.id} says nothing');
    }
    if (kind != FlowShape.decision) continue;
    if (out.length < 2) {
      wrong.add('${s.id} is a decision with ${out.length} ways out');
    } else {
      final ways = [for (final c in out) _said(c).toLowerCase()];
      if (ways.contains('')) {
        wrong.add('${s.id} is a decision with a way out that has no words');
      } else if (ways.toSet().length < ways.length) {
        wrong.add('${s.id} is a decision with two ways out that say the same');
      }
    }
  }
  final pairs = <(String?, String?)>{};
  for (final c in arrows) {
    if (!pairs.add((on(flowFrom(c)), on(flowTo(c)))) && _said(c).isEmpty) {
      wrong.add('${c.id} joins the same two shapes as another arrow');
    }
  }
  return {
    'shapes': [
      for (final s in shapes)
        {
          'id': s.id,
          'shape': FlowShape.ofBlock(s).wire,
          'text': said[s.id],
        }
    ],
    'arrows': [
      for (final c in arrows)
        {
          'id': c.id,
          'from': on(flowFrom(c)),
          'to': on(flowTo(c)),
          if (_said(c).isNotEmpty) 'text': _said(c),
        }
    ],
    if (wrong.isNotEmpty) 'problems': wrong,
  };
}
