/// One side of an edit, for [SyncRecorder.recordEdit] (sync-core-rework.md D1).
library;

import 'dart:convert';

import '../model/models.dart';
import 'op.dart';

/// **A page as somebody saw it at one moment**: each block and the props as
/// canonical JSON, detached from the live objects.
///
/// Detached because the editor mutates its blocks in place: a snapshot that
/// held them would change along with the edit it is meant to be the "before"
/// of, and every diff would then compare a thing with itself.
///
/// Blocks must be in the shape the container stores (ink in its blob, one
/// block per group), the shape the log records. The editor's working shape
/// would differ from what is saved on every ink block.
class PageSnapshot {
  PageSnapshot._(this.pageId, this.blocks, this.props);

  /// [blocks] and [props] as they are now, in the stored shape.
  factory PageSnapshot.of(String pageId, List<Block> blocks, PageProps props) =>
      PageSnapshot._(
        pageId,
        {for (final b in blocks) b.id: canonicalJson(b.toJson())},
        canonicalJson(props.toJson()),
      );

  /// The same, from the JSON the log and the replay hold.
  factory PageSnapshot.ofJson(
          String pageId,
          Map<String, Map<String, dynamic>> blocks,
          Map<String, dynamic>? props) =>
      PageSnapshot._(
        pageId,
        {for (final e in blocks.entries) e.key: canonicalJson(e.value)},
        props == null ? null : canonicalJson(props),
      );

  /// A page nobody has seen: everything in the other side is new.
  PageSnapshot.empty(this.pageId)
      : blocks = const {},
        props = null;

  final String pageId;

  /// Block id → canonical JSON.
  final Map<String, String> blocks;

  /// Canonical JSON of the page's props, or null when there were none.
  final String? props;

  /// The same page with some blocks' entries replaced: canonical JSON, or
  /// null to leave the block out.
  PageSnapshot withBlocks(Map<String, String?> entries) {
    final next = Map<String, String>.of(blocks);
    for (final e in entries.entries) {
      final v = e.value;
      if (v == null) {
        next.remove(e.key);
      } else {
        next[e.key] = v;
      }
    }
    return PageSnapshot._(pageId, next, props);
  }

  /// A block decoded afresh, safe to change.
  Map<String, dynamic>? block(String id) {
    final j = blocks[id];
    return j == null ? null : jsonDecode(j) as Map<String, dynamic>;
  }
}
