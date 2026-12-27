/// Data model per docs/specs/11-data-model-spec.md. Field names match the
/// Page JSON schema exactly, so `toJson` output IS the mirror format.
library;

import 'package:path/path.dart' as p;

import '../core/ids.dart';

int nowMs() => DateTime.now().millisecondsSinceEpoch;

// ── Hierarchy ────────────────────────────────────────────────────────────

enum NodeKind { sectionGroup, section, page }

/// The name the **published file format** gives [kind].
///
/// `kind.name` was used for this, and Dart spells the enumerator
/// `sectionGroup` — a word that appears nowhere in the CC0 spec (§3 documents
/// only the snake_case set) and nowhere in the container's own
/// `CHECK (kind IN ('section_group','section','page'))`. Measured on all four
/// of the owner's real notebooks: **6 nodes each** written with a spelling the
/// log reader then failed to recognise, so every section group came back as a
/// **page** (v0.17 plan, Step 3).
String nodeKindWire(NodeKind kind) => switch (kind) {
      NodeKind.sectionGroup => 'section_group',
      NodeKind.section => 'section',
      NodeKind.page => 'page',
    };

/// [nodeKindWire]'s inverse, or **null** for a spelling this build does not
/// know.
///
/// **Both spellings are accepted, for ever.** Every log written before the fix
/// contains `sectionGroup`, and §4.1 of the v0.17 plan is absolute that nothing
/// rewrites a log line — so dropping the old word would silently re-break the
/// exact six nodes per notebook this fix exists to repair.
///
/// **Null rather than a `page` fallback.** The old
/// `orElse: () => NodeKind.page` turned anything it did not recognise into a
/// page, and a page is not a neutral default: it has a `page_mirror` foreign
/// key, a `level`, and completely different semantics from a section group. A
/// future kind would have been flattened into a page on every older device
/// that read the log, permanently.
NodeKind? nodeKindFromWire(String wire) => switch (wire) {
      'section_group' || 'sectionGroup' => NodeKind.sectionGroup,
      'section' => NodeKind.section,
      'page' => NodeKind.page,
      _ => null,
    };

class TreeNode {
  TreeNode({
    String? id,
    required this.kind,
    this.parentId,
    this.title = '',
    this.position = 'a0',
    this.color,
    this.icon,
    this.divider,
    this.level = 0,
    int? createdAt,
  })  : id = id ?? newId(),
        createdAt = createdAt ?? nowMs(),
        updatedAt = createdAt ?? nowMs();

  final String id;
  final NodeKind kind;
  String? parentId;
  String title;
  String position; // fractional index, sorts lexicographically
  String? color;

  /// The icon picked for it (`theme/item_icons.dart`): a name from the set, or
  /// an emoji. Null when nobody ever picked one; **empty when one was taken
  /// off again**, which is written to the log so other devices take it off
  /// too. Null is not written at all, so a notebook nobody customised has the
  /// log it always had, and builds from before icons ignore the key.
  String? icon;

  /// The divider drawn above this page in the sidebar (issue #117), as stored:
  /// null when there never was one, **empty when it was taken off again** (the
  /// rule [icon] has, for the same reason), otherwise [dividerMark] and then
  /// its label, which may be nothing. It is a key on the page below the line,
  /// not a row of its own, so a device from before dividers ignores it instead
  /// of showing an empty untitled page. Read it with [dividerLabel].
  String? divider;

  static const dividerMark = '-';

  /// [divider]'s stored form of [label] (empty for a plain line), or of no
  /// divider when null.
  static String dividerOf(String? label) =>
      label == null ? '' : '$dividerMark${label.trim()}';

  /// What the divider above this page says: empty for a plain line, null when
  /// there is none. A value some later build wrote differently is no divider
  /// here, and stays as it is.
  String? get dividerLabel {
    final d = divider;
    return d != null && d.startsWith(dividerMark) ? d.substring(1) : null;
  }

  int level; // subpage indent for pages (0..2)
  final int createdAt;
  int updatedAt;
}

class NotebookRef {
  NotebookRef(
      {required this.id,
      required this.file,
      required this.title,
      this.logDir,
      this.deletedAt});
  final String id;

  /// Absolute path to the `.onote`. Mutable because a notebook can be moved
  /// into a synced folder (`Repository.moveNotebookTo`) without becoming a
  /// different notebook — the id is the identity, the path is just where it
  /// happens to live.
  String file;

  /// Where this notebook's `.onotebook` op logs live, when that is NOT the
  /// sibling of [file].
  ///
  /// **This is what keeps two devices off one SQLite file.** The container is
  /// a WAL database rewritten on every save; two machines writing one copy of
  /// it through a cloud client is the corruption case ADR-0006 §3 designs
  /// against ("cache.onote ← local-only SQLite; never synced"). The op logs
  /// are the opposite — append-only, one file per device — so they are safe to
  /// share by construction.
  ///
  /// So a device that joins an existing notebook keeps its OWN container in
  /// the workspace and points this at the shared folder. Null means the
  /// default: `<file without extension>.onotebook`.
  ///
  /// **After v0.17 Step 8's migration this is not optional.** A demoted
  /// notebook's container is `<workspace>/.cache/<id>/cache.onote`, and the
  /// default below would derive `<workspace>/.cache/<id>/cache.onotebook` from
  /// it — a log directory inside the very folder that exists to be disposable,
  /// which is the notes themselves written somewhere a rebuild deletes. So
  /// `Repository.demoteContainerToCache` records the notes folder explicitly
  /// before it moves anything, and refuses outright if it cannot find one.
  String? logDir;

  /// Where the op logs actually are — [logDir] when set, otherwise the
  /// sibling of [file].
  ///
  /// One accessor rather than the default spelled out at each call site: the
  /// sites that missed it went subtly wrong rather than failing (the sync chip
  /// read "not synced" for a device that had just joined, and moving a joined
  /// notebook looked for a log directory that was never there).
  ///
  /// The sibling default is for a notebook in the classic layout — a
  /// `Physics.onote` with a `Physics.onotebook` beside it — and stays for as
  /// long as un-migrated notebooks exist, which is for ever, because the
  /// migration is opt-in.
  String get logDirPath {
    final o = logDir;
    return (o != null && o.isNotEmpty)
        ? o
        : '${p.withoutExtension(file)}.onotebook';
  }

  String title;
  int? deletedAt; // set while the notebook sits in the recycle bin (ORG-7)
}

// ── Page properties (Data Model Spec §3 page-level; CANVAS-11) ───────────

/// A named sheet size, in the canvas's own logical pixels.
///
/// Stored as a NAME rather than a pair of numbers, so a page laid out on A4
/// stays A4 when someone opens it on a machine that thinks in inches — and so
/// these figures could be corrected without every existing page disagreeing
/// with the build that opens it. Which is exactly what happened: they were
/// first written at 96 px per inch, and the app does not work in that space.
///
/// **120 px per inch.** That is the canvas's unit — the OneNote importer's,
/// inherited by everything since — and `pdf_vector_export.dart` converts out
/// of it at `120/72` to reach PDF points. At 96 an "A4" sheet was 794 px, and
/// the exporter turned that into 476 pt: a page claiming to be A4 and printing
/// at 80% of it. The screen was wrong the same way, just less visibly, because
/// nothing on a boundless canvas tells you how big an inch is.
class PaperSize {
  const PaperSize(this.name, this.width, this.height);
  final String name;
  final double width;
  final double height;

  // inches x 120, rounded.
  static const a4 = PaperSize('A4', 992, 1403);
  static const a5 = PaperSize('A5', 699, 992);
  static const a3 = PaperSize('A3', 1403, 1984);
  static const letter = PaperSize('Letter', 1020, 1320);
  static const legal = PaperSize('Legal', 1020, 1680);
  static const tabloid = PaperSize('Tabloid', 1320, 2040);

  /// Offered in the picker, metric first — the default is A4 and most of the
  /// world's people are on it.
  static const all = [a4, a5, a3, letter, legal, tabloid];

  static PaperSize byName(String? n) =>
      all.firstWhere((p) => p.name == n, orElse: () => a4);
}

/// **How tall a picture is, before anything has measured it.**
///
/// A PDF slide is written by `pdf_import.dart` with a width and no height:
/// the height is whatever the page turns out to be, and the importer has no
/// business guessing it. Everything that needs a slide's rectangle therefore
/// falls back to the size the block reported after it was laid out — and that
/// is written silently, during layout, without a rebuild. So the frame that
/// decides where the pictures are is the frame BEFORE any of them has said.
///
/// Reported: *"Auto pen colour doesnt work on images/pdfs either, still
/// coming up as white on a white pdf background."* Quite so — the fallback of
/// last resort is sixty pixels, so every slide was reckoned to be a sixty-
/// pixel strip and ink below it was ink on the page.
///
/// The picture's own proportions answer it without waiting for anybody:
/// `naturalW`/`naturalH` are stored the moment a picture is added, and the
/// view lays the picture out at exactly that aspect. Null when they are
/// missing — an old block, or a picture that has never loaded — and the
/// caller falls back as before.
double? aspectHeight(Block b) {
  final nw = (b.content['naturalW'] as num?)?.toDouble();
  final nh = (b.content['naturalH'] as num?)?.toDouble();
  if (nw == null || nh == null || nw <= 0 || nh <= 0 || b.w <= 0) return null;
  return b.w * nh / nw;
}

class PageProps {
  PageProps({
    this.background = 'blank',
    this.gridSize = 24,
    this.pageWidth = 1100,
    this.layout = 'canvas',
    this.paperSize = 'A4',
    this.landscape = false,
    Map<String, dynamic>? unknownFields,
  }) : unknownFields = unknownFields ?? {};
  String background; // blank | grid | dotted | ruled
  double gridSize;
  double pageWidth; // presented page-surface width (CANVAS-1 v0.3)

  /// `canvas` (the default, and what Openote has always been) or `paged`.
  ///
  /// Canvas is boundless and free: boxes go where you put them. Paged is a
  /// sheet of a fixed size that you write down, like a word processor — "in
  /// page mode i think text boxes shouldnt be the default, it should be like a
  /// regular text/md editor. Basically ends up being just one really big box."
  ///
  /// Deliberately per PAGE, not per notebook: a notebook holds lecture notes
  /// you scribble on and an essay you have to hand in, and forcing one shape on
  /// both is the reason people keep two apps.
  String layout;

  /// The name of a [PaperSize]. Only meaningful when [layout] is `paged`.
  String paperSize;
  bool landscape;

  bool get isPaged => layout == 'paged';

  /// The sheet, honouring orientation.
  PaperSize get paper {
    final p = PaperSize.byName(paperSize);
    return landscape ? PaperSize(p.name, p.height, p.width) : p;
  }

  /// Page-level properties written by a newer Openote (or another tool) that
  /// this build doesn't understand. Preserved verbatim so a round-trip through
  /// an older version never silently drops them (Data Model Spec §8 invariant 6
  /// — the same contract [Block.unknownFields] honours).
  final Map<String, dynamic> unknownFields;

  static const _known = {
    'background',
    'gridSize',
    'pageWidth',
    'layout',
    'paperSize',
    'landscape',
  };

  Map<String, dynamic> toJson() => {
        'background': background,
        'gridSize': gridSize,
        'pageWidth': pageWidth,
        // Written only when they say something. A canvas page is the
        // overwhelming majority and its JSON is byte-identical to what every
        // previous build wrote — which matters beyond tidiness: emitting three
        // new keys unconditionally would rewrite every page in every notebook
        // on the next save, and hand the sync log a diff for all of them.
        // Any layout but canvas, so one from a newer version is kept, not erased.
        if (layout != 'canvas') 'layout': layout,
        if (layout != 'canvas') 'paperSize': paperSize,
        if (layout != 'canvas' && landscape) 'landscape': landscape,
        ...unknownFields,
      };
  factory PageProps.fromJson(Map<String, dynamic>? j) => PageProps(
        background: j?['background'] as String? ?? 'blank',
        gridSize: (j?['gridSize'] as num?)?.toDouble() ?? 24,
        pageWidth: (j?['pageWidth'] as num?)?.toDouble() ?? 1100,
        // Additive, and defaulted: a page written by any earlier build has no
        // `layout` key and must open exactly as it always did.
        layout: j?['layout'] as String? ?? 'canvas',
        paperSize: j?['paperSize'] as String? ?? 'A4',
        landscape: j?['landscape'] as bool? ?? false,
        unknownFields: {
          for (final e in (j ?? const {}).entries)
            if (!_known.contains(e.key)) e.key: e.value,
        },
      );
}

class PageData {
  PageData(this.blocks, this.props, {List<Block>? stored})
      : stored = stored ?? blocks;
  final List<Block> blocks;
  final PageProps props;

  /// The blocks exactly as the container stores them (ink still in its blob),
  /// when [blocks] were expanded for the editor; otherwise [blocks] itself.
  /// What the op log records, so the "before" of an edit is taken from this.
  final List<Block> stored;
}

// ── Blocks ───────────────────────────────────────────────────────────────

// `flashcard` is the newest member, and adding it was only safe because of
// `Block.rawType`: a build that predates it reads the type as `unknown`,
// carries the literal string through untouched, and writes it back — so a page
// with a card on it round-trips through an older Openote without losing the
// card. Before rawType, a new enum value destroyed data on old builds.
enum BlockType {
  text,
  ink,
  math,
  image,
  code,
  file,
  table,
  frame,
  embed,
  flashcard,
  // A trello-style task board: columns of draggable cards. Additive under
  // the same `rawType` contract that made `flashcard` safe to add — an older
  // build shows "Unsupported block: board" and round-trips it untouched.
  board,
  // A curve drawn from an equation. Additive under the same `rawType`
  // contract that made `board` and `flashcard` safe: an older build shows
  // "Unsupported block: graph" and round-trips it untouched.
  graph,
  // An equation with a value plugged into it, and the result — the graph's
  // sibling for a single point rather than a curve. Same `rawType` safety.
  substitute,
  // A flowchart's shape, and an arrow between two of them (model/flowchart.dart).
  // Same `rawType` safety.
  shape,
  connector,
  // Numbers drawn as a chart (model/chart.dart). Same `rawType` safety.
  chart,
  unknown
}

/// Is this a piece of a flowchart?
extension FlowBlockType on BlockType {
  bool get isFlow => this == BlockType.shape || this == BlockType.connector;

  /// Is its writing the ordinary text editor's, kept in `content['text']`?
  bool get holdsText => this == BlockType.text || isFlow;
}

BlockType blockTypeFrom(String s) =>
    BlockType.values.asNameMap()[s] ?? BlockType.unknown;

class Block {
  Block({
    String? id,
    required this.type,
    required this.x,
    required this.y,
    this.w = 320,
    this.h,
    this.z = 0,
    this.rotation = 0,
    this.placement = 'free',
    this.frameId,
    this.groupId,
    Map<String, dynamic>? content,
    List<String>? absorbedIds,
    this.access,
    this.rawType,
    Map<String, dynamic>? unknownFields,
    int? createdAt,
  })  : id = id ?? newId(),
        content = content ?? {},
        absorbedIds = absorbedIds ?? [],
        unknownFields = unknownFields ?? {},
        createdAt = createdAt ?? nowMs(),
        updatedAt = createdAt ?? nowMs();

  final String id;
  final BlockType type;
  double x, y;
  double w;
  double? h; // null = auto-height
  int z;

  /// Degrees clockwise. **Round-tripped but not yet applied when rendering** —
  /// no UI creates a rotated block. It is a real envelope field rather than an
  /// unknown-field passenger because the spec defines it; previously `toJson`
  /// hard-coded `0` while `_known` claimed the key, so any non-zero rotation in
  /// a file was destroyed on the first load→save cycle.
  double rotation;
  String placement; // 'free' | 'snapped'
  String? frameId;

  /// Which group this block belongs to, or null. Blocks sharing a non-null
  /// `groupId` are **one thing to pick up**: selecting any member selects all
  /// of them, so they move, copy and delete together.
  ///
  /// A stroke is its own block, so a written word is already several of them
  /// and the lasso is the only thing that gathers them — this is what makes
  /// that gathering outlive the selection. The owner, on strokes: *"unless
  /// they are grouped together, which from what i can see hasnt actually been
  /// implemented yet"*.
  ///
  /// **Flat, and a plain id rather than a block.** Membership is the whole of
  /// what a group is: it has no bounds, no label and no place in the paint
  /// order, which is what separates it from [BlockType.frame] (a visible
  /// region that happens to contain things). A group block would need bounds
  /// nobody authored, and an older build that moved or dropped it would change
  /// what the group meant; an envelope field it does not know is rescued into
  /// [unknownFields] and written back untouched, so membership survives a
  /// round-trip through a release that has never heard of it.
  ///
  /// Nesting is deliberately not modelled. One id per block says a block is in
  /// at most one group, which is the rule that keeps "select the group" a
  /// lookup rather than a tree walk.
  String? groupId;
  Map<String, dynamic> content;
  final List<String> absorbedIds;
  Map<String, dynamic>? access; // reserved (SYNC-9); v1 writes null
  final Map<String, dynamic> unknownFields; // forward-compat round-trip

  /// What a question on a handed-out page is worth, in marks, or null when it is not marked (feedback design,
  /// 25 Dec 2026). Kept as a block field of its own so it travels with every copy of the page. Held with the fields
  /// a build does not know, so an older build keeps it untouched.
  double? get worth => (unknownFields['worth'] as num?)?.toDouble();
  set worth(double? v) {
    if (v == null) {
      unknownFields.remove('worth');
    } else {
      unknownFields['worth'] = v;
    }
  }

  /// Where this block was copied from when its page was handed out: `{'p': original page, 'b': original block}`,
  /// or null for a block made here.
  Map<String, dynamic>? get origin => (unknownFields['origin'] as Map?)?.cast<String, dynamic>();

  /// The on-the-wire `type` string when [type] is [BlockType.unknown], so
  /// re-serialising preserves it exactly.
  ///
  /// **Without this, an old build silently destroys a newer build's block on
  /// the first save.** `blockTypeFrom` folds any unrecognised name to
  /// `BlockType.unknown`, and `toJson` wrote `type.name` — the literal string
  /// `"unknown"`. `'type'` is in [_known], so it was not rescued into
  /// [unknownFields] either. A page holding a block type from a later release
  /// therefore round-tripped as `"type":"unknown"`: the content survived, its
  /// meaning did not, and no later build could ever identify it again.
  ///
  /// That makes the "new block types are additive" half of the frozen-v1
  /// promise false, which is why it is fixed here rather than worked around by
  /// whichever feature needs a new type first. [Op.rawTag] is the same idea and
  /// got it right; `Block` simply never had the equivalent.
  final String? rawType;
  final int createdAt;
  int updatedAt;

  /// A background layer: it cannot be moved or resized, and nothing that
  /// picks blocks up picks it up.
  ///
  /// Written by `export/pdf_import.dart` for an imported slide, which is the
  /// page somebody is annotating rather than a thing on it. A click goes to
  /// the canvas, a marquee skips it, and what remains is its right-click menu
  /// — where "Unlock" is, which is the way back out. Issue #20.
  ///
  /// A locked box that can be edited can still be typed into: locking is
  /// about where a thing sits.
  bool get locked => content['locked'] == true;

  /// **Become [other], in place** (sync-core-rework.md D5): another device's
  /// copy of this block, taken without replacing the object. The box being
  /// typed in, its editing session and the app's active-editor registration
  /// all hold this object, so a new one would leave them writing into a block
  /// nothing reads. False, and nothing changed, when [other] is a different
  /// block or differs in what cannot change in place (its type, its creation).
  bool takeFrom(Block other) {
    if (other.id != id ||
        other.type != type ||
        other.rawType != rawType ||
        other.createdAt != createdAt) {
      return false;
    }
    x = other.x;
    y = other.y;
    w = other.w;
    h = other.h;
    z = other.z;
    rotation = other.rotation;
    placement = other.placement;
    frameId = other.frameId;
    groupId = other.groupId;
    content = other.content;
    absorbedIds
      ..clear()
      ..addAll(other.absorbedIds);
    access = other.access;
    unknownFields
      ..clear()
      ..addAll(other.unknownFields);
    updatedAt = other.updatedAt;
    return true;
  }

  static const _known = {
    'id', 'type', 'x', 'y', 'w', 'h', 'rotation', 'z', 'placement', 'frameId',
    'groupId', 'absorbedIds', 'access', 'createdAt', 'updatedAt', 'content',
  };

  Map<String, dynamic> toJson() => {
        'id': id,
        // `rawType` first: an unrecognised type keeps the name it arrived with.
        'type': type == BlockType.unknown ? (rawType ?? type.name) : type.name,
        'x': x, 'y': y, 'w': w, 'h': h,
        'rotation': rotation,
        'z': z,
        'placement': placement,
        'frameId': frameId,
        // Written only when it says something. An unconditional `"groupId":
        // null` would change the JSON of every block ever written, so the next
        // save of an untouched notebook would rewrite all of it and hand the
        // op log a diff per block — the same reason the paged page keys are
        // conditional (Data Model Spec §3.1). An ungrouped page stays
        // byte-identical to what every earlier release wrote.
        if (groupId != null) 'groupId': groupId,
        'absorbedIds': absorbedIds,
        'access': access,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'content': content,
        ...unknownFields,
      };

  factory Block.fromJson(Map<String, dynamic> j) => Block(
        id: j['id'] as String,
        type: blockTypeFrom(j['type'] as String? ?? 'unknown'),
        rawType: j['type'] as String?,
        x: (j['x'] as num?)?.toDouble() ?? 0,
        y: (j['y'] as num?)?.toDouble() ?? 0,
        w: (j['w'] as num?)?.toDouble() ?? 320,
        h: (j['h'] as num?)?.toDouble(),
        z: (j['z'] as num?)?.toInt() ?? 0,
        rotation: (j['rotation'] as num?)?.toDouble() ?? 0,
        placement: j['placement'] as String? ?? 'free',
        frameId: j['frameId'] as String?,
        groupId: j['groupId'] as String?,
        content: (j['content'] as Map?)?.cast<String, dynamic>() ?? {},
        absorbedIds: (j['absorbedIds'] as List?)?.cast<String>() ?? [],
        access: (j['access'] as Map?)?.cast<String, dynamic>(),
        createdAt: (j['createdAt'] as num?)?.toInt(),
        unknownFields: {
          for (final e in j.entries)
            if (!_known.contains(e.key)) e.key: e.value,
        },
      )..updatedAt = (j['updatedAt'] as num?)?.toInt() ?? nowMs();
}

// ── Ink (Ink Data Spec §2: parallel arrays, immutable strokes) ───────────

class Stroke {
  Stroke({
    String? id,
    required this.tool,
    required this.colorHex,
    required this.size,
    this.opacity = 1.0,
    List<double>? x,
    List<double>? y,
    List<double>? p,
    List<double>? tx,
    List<double>? ty,
    List<int>? t,
    int? strokeStart,
    Map<String, Object?>? fields,
  })  : id = id ?? newId(),
        fields = fields ?? const {},
        x = x ?? [],
        y = y ?? [],
        p = p ?? [],
        tx = tx ?? [],
        ty = ty ?? [],
        t = t ?? [],
        strokeStart = strokeStart ?? nowMs();

  final String id;
  final String tool; // pen | highlighter
  final String colorHex; // "#RRGGBB"
  final double size;
  final double opacity;
  final List<double> x, y, p;

  /// Pen tilt (Ink Data Spec §2). Empty when the device didn't report it — which
  /// is every device Flutter currently exposes tilt-free, so we don't *capture*
  /// it yet. We do **round-trip** whatever a file contains: these were previously
  /// written as `const []` and never read back, so tilt recorded by another tool
  /// was destroyed by simply opening and saving the page.
  final List<double> tx, ty;
  final List<int> t;

  /// Epoch ms at pen-down, and the origin the per-point offsets in [t] are
  /// measured from — `page_canvas` records `nowMs() - strokeStart` per sample,
  /// and the area eraser carries it onto each surviving fragment so the split
  /// runs keep the same origin. That is the whole of what reads it: nothing
  /// replays, animates, orders or undoes by it, and the InkML exporter writes
  /// [t], not this.
  ///
  /// The [nowMs] default is right for live capture and wrong for anything
  /// synthesising strokes from a file, because this value is encoded into the
  /// content-addressed ink blob. A writer that stamps the clock makes
  /// byte-identical handwriting hash differently on every import — the OneNote
  /// importer did, and re-importing one notebook stored its entire ink payload
  /// again. Importers pass 0 for "no time known".
  final int strokeStart;

  /// **Per-stroke fields beyond the drawing** (ADR-0009 §6): [kStrokeBy], the
  /// device that drew it, and [kStrokeAt], when it was added. Anything else a
  /// newer build wrote is kept as it came and written back, in JSON and in
  /// the blob (`OIS` version 2), so a later field needs no format change.
  /// Empty for nearly every stroke today.
  final Map<String, Object?> fields;

  static const String kStrokeBy = 'by';
  static const String kStrokeAt = 'at';
  static const Set<String> _known = {
    'id', 'brush', 'x', 'y', 'p', 'tx', 'ty', 't', 'strokeStart'
  };

  Map<String, dynamic> toJson() => {
        ...fields,
        'id': id,
        'brush': {'tool': tool, 'color': colorHex, 'size': size, 'opacity': opacity},
        'x': x, 'y': y, 'p': p, 'tx': tx, 'ty': ty,
        't': t, 'strokeStart': strokeStart,
      };

  factory Stroke.fromJson(Map<String, dynamic> j) {
    final b = (j['brush'] as Map).cast<String, dynamic>();
    return Stroke(
      fields: {
        for (final e in j.entries)
          if (!_known.contains(e.key)) e.key: e.value
      },
      id: j['id'] as String,
      tool: b['tool'] as String? ?? 'pen',
      colorHex: b['color'] as String? ?? '#211F1B',
      size: (b['size'] as num?)?.toDouble() ?? 2.5,
      opacity: (b['opacity'] as num?)?.toDouble() ?? 1.0,
      x: (j['x'] as List).map((e) => (e as num).toDouble()).toList(),
      y: (j['y'] as List).map((e) => (e as num).toDouble()).toList(),
      p: ((j['p'] as List?) ?? const []).map((e) => (e as num).toDouble()).toList(),
      tx: ((j['tx'] as List?) ?? const []).map((e) => (e as num).toDouble()).toList(),
      ty: ((j['ty'] as List?) ?? const []).map((e) => (e as num).toDouble()).toList(),
      t: ((j['t'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(),
      strokeStart: (j['strokeStart'] as num?)?.toInt(),
    );
  }

  ({double minX, double minY, double maxX, double maxY}) bounds() {
    var mnx = double.infinity, mny = double.infinity;
    var mxx = -double.infinity, mxy = -double.infinity;
    for (var i = 0; i < x.length; i++) {
      if (x[i] < mnx) mnx = x[i];
      if (x[i] > mxx) mxx = x[i];
      if (y[i] < mny) mny = y[i];
      if (y[i] > mxy) mxy = y[i];
    }
    return (minX: mnx, minY: mny, maxX: mxx, maxY: mxy);
  }
}
