/// A flashcard that is a shape in a diagram: the diagram as it is on the page,
/// with that shape's words left out until the card is turned.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../canvas/portal_view.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../state/diagram_blocks.dart' show wholeDiagramIn;
import '../study/flashcards.dart';
import '../theme/tokens.dart';

class DiagramCard extends StatefulWidget {
  const DiagramCard(
      {super.key,
      required this.app,
      required this.card,
      required this.revealed,
      required this.onTurned,
      this.leading});

  final AppState app;
  final Flashcard card;
  final bool revealed;
  final ValueChanged<bool> onTurned;
  final Widget? leading;

  @override
  State<DiagramCard> createState() => _DiagramCardState();
}

/// Smaller than this and its words cannot be read, so a diagram too big for the
/// card is seen in part, about the shape that is asked for.
const double _smallest = .75;

const double _edge = 14, _tall = 440;

class _DiagramCardState extends State<DiagramCard> {
  late final List<Block> _page = widget.card.pageId == widget.app.pageId
      ? widget.app.blocks
      : widget.app.readPageShared(widget.card.pageId).blocks;
  late final List<Block> _all = diagramRound(_page, widget.card.blockId);
  late final _shown = PortalSource.ofBlocks(_all);
  late final _asked = PortalSource.ofBlocks([
    for (final b in _all)
      b.id == widget.card.blockId ? withoutWords(b) : b
  ]);

  @override
  Widget build(BuildContext context) {
    final asked = _all.where((b) => b.id == widget.card.blockId).firstOrNull;
    if (asked == null) return const SizedBox.shrink();
    final s = context.surfaces;
    final at = flowRectOf(asked);
    final all = [
      for (final b in _all)
        if (b.type == BlockType.shape) flowRectOf(b)
    ].reduce((a, b) => a.expandToInclude(b)).inflate(_edge);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => widget.onTurned(!widget.revealed),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
              color: s.canvas,
              border: Border.all(color: s.border),
              borderRadius: BorderRadius.circular(12)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (widget.leading != null)
              Align(alignment: Alignment.centerRight, child: widget.leading),
            LayoutBuilder(builder: (context, room) {
              final wide = room.maxWidth.isFinite ? room.maxWidth : 320.0;
              final scale = math.min(
                  1.0,
                  math.max(_smallest,
                      math.min(wide / all.width, _tall / all.height)));
              final seen = Size(math.min(all.width, wide / scale),
                  math.min(all.height, _tall / scale));
              Offset near(Offset to) => Offset(
                  to.dx.clamp(all.left, math.max(all.left, all.right - seen.width)),
                  to.dy.clamp(all.top, math.max(all.top, all.bottom - seen.height)));
              final from =
                  near(at.center - Offset(seen.width / 2, seen.height / 2));
              return SizedBox(
                width: seen.width * scale,
                height: seen.height * scale,
                child: FittedBox(
                  child: SizedBox.fromSize(
                    size: seen,
                    child: Stack(clipBehavior: Clip.none, children: [
                      IgnorePointer(
                        child: PortalContent(
                          app: widget.app,
                          source: widget.revealed ? _shown : _asked,
                          rect: from & seen,
                          chain: const [],
                        ),
                      ),
                      Positioned.fromRect(
                        rect: at.shift(-from).inflate(6),
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                                border: Border.all(
                                    color: Theme.of(context).colorScheme.primary,
                                    width: 2),
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }
}

/// The diagram on [page] that the shape [id] is in, with the frames round it
/// and whatever is grouped with any of it.
List<Block> diagramRound(List<Block> page, String id) {
  final one = [for (final b in page) if (b.id == id) b];
  final ids = {for (final b in wholeDiagramIn(page, one)) b.id, id};
  final groups = {
    for (final b in page)
      if (ids.contains(b.id) && b.groupId != null) b.groupId
  };
  for (final b in page) {
    if (b.type.isFlow && groups.contains(b.groupId)) ids.add(b.id);
  }
  final has = [for (final b in page) if (ids.contains(b.id)) b];
  for (final f in page) {
    if (f.type == BlockType.shape &&
        FlowShape.ofBlock(f) == FlowShape.frame &&
        inFrame(f, has).isNotEmpty) {
      ids.add(f.id);
    }
  }
  return [for (final b in page) if (ids.contains(b.id)) b];
}

/// [b] with a question mark for its words. A picture in it stays.
Block withoutWords(Block b) {
  final text = '${b.content['text'] ?? ''}', words = flowPictureIn(b)?.words ?? text;
  final before = text.substring(0, text.length - words.length).trimRight();
  return Block.fromJson(b.toJson())
    ..content = {
      ...b.content,
      'text': [if (before.isNotEmpty && before != text) before, '**?**'].join('\n'),
    };
}
