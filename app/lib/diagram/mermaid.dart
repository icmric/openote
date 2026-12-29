/// Reading and writing [Mermaid](https://mermaid.js.org): diagrams as words.
///
/// The kinds that are shapes and arrows become shapes and arrows, and the ones
/// that are numbers become charts. A kind Openote has nothing like, or words
/// that are not quite Mermaid, are not read at all: whoever asked then keeps
/// the words.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Path, PathOperation, Rect, Size;

import '../model/block_metrics.dart'
    show kFlowFontPx, kFlowLabelWidth, kFlowLineHeight;
import '../model/chart.dart';
import '../model/diagram_kinds.dart';
import '../model/diagram_layout.dart';
import '../model/diagram_plan.dart';
import '../model/diagram_starters.dart'
    show kLifelineLayout, kLineLayout, kPlacedColours, kPlacedLayout, lineWithTip;
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/outline.dart';
import '../model/page_stats.dart' show plainTextOf;
import 'loose.dart' show alphaOf, calledAfter, hexOf, rgbOf;

part 'mermaid_placed.dart';

/// A chart as another app wrote it.
typedef PlanChart = ({
  ChartKind kind,
  List<List<String>> cells,
  String title
});

/// More than this is not drawn.
const int _kMost = 1500;

final _heading = RegExp(
    r'^(graph|flowchart(?:-elk)?|mindmap|stateDiagram(?:-v2)?|erDiagram'
    r'|classDiagram(?:-v2)?|pie|xychart(?:-beta)?|sankey(?:-beta)?'
    r'|radar(?:-beta)?|sequenceDiagram|gantt|gitGraph|timeline|journey'
    r'|quadrantChart|architecture(?:-beta)?|C4(?:Context|Container|Component|Dynamic|Deployment)'
    r'|block(?:-beta)?)\b[ \t]*(.*)$');

/// Whether [text] says it is a diagram [readMermaid] knows. Quick: only its
/// first line that says anything is looked at.
bool looksLikeMermaid(String text) {
  final first = _firstLine(text);
  if (first == null) return false;
  final m = _heading.firstMatch(first.$2);
  if (m == null) return false;
  final rest = m.group(2)!.trim();
  // "Graph the results" and "pie for dinner" are sentences.
  return switch (m.group(1)!) {
    'graph' || 'flowchart' || 'flowchart-elk' =>
      RegExp(r'^(TD|TB|BT|LR|RL)?\s*(;.*)?$').hasMatch(rest) &&
          text.trim().contains(RegExp(r'[\n;]')),
    'pie' => RegExp(r'^(showData|title\b.*)?\s*$').hasMatch(rest) &&
        text.contains(RegExp(r'["\x27]\s*:\s*\d')),
    'gitGraph' => RegExp(r'^(LR|TB|BT)?\s*:?$').hasMatch(rest) && text.trim().contains('\n'),
    _ => const {'', 'horizontal', 'vertical', 'TD', 'LR'}.contains(rest) &&
        text.trim().contains('\n'),
  };
}

/// The first line that is Mermaid's own, past the notes and settings that can
/// come before it, and where it starts.
(int, String)? _firstLine(String text) {
  final lines = text.split('\n');
  var i = 0;
  while (i < lines.length && lines[i].trim().isEmpty) {
    i++;
  }
  if (i < lines.length && lines[i].trim() == '---') {
    i = lines.indexWhere((l) => l.trim() == '---', i + 1);
    if (i < 0) return null;
    i++;
  }
  for (var inside = false; i < lines.length; i++) {
    final t = lines[i].trim();
    if (inside) {
      if (t.contains('}%%')) inside = false;
      continue;
    }
    if (t.startsWith('%%{')) {
      inside = !t.contains('}%%');
      continue;
    }
    if (t.isEmpty || t.startsWith('%%')) continue;
    return (i, t);
  }
  return null;
}

/// The diagram in [text]: a [DiagramPlan] or a [PlanChart]. Null when it is
/// not Mermaid, or not a kind there is anything like here.
Object? readMermaid(String text) {
  text = text.replaceAll('\r\n', '\n');
  final fenced = RegExp(r'^\s*(```+|~~~+)[ \t]*mermaid[^\n]*\n(.*?)\n[ \t]*\1\s*$',
          dotAll: true)
      .firstMatch(text);
  if (fenced != null) text = fenced.group(2)!;
  final first = _firstLine(text);
  if (first == null || text.length > 400000) return null;
  final m = _heading.firstMatch(first.$2);
  if (m == null) return null;
  final all = text.split('\n');
  // Settings can come anywhere, and run over several lines.
  final under = all
      .skip(first.$1 + 1)
      .join('\n')
      .replaceAll(RegExp(r'^[ \t]*%%\{.*?\}%%', multiLine: true, dotAll: true), '');
  final lines = [
    for (final l in under.split('\n'))
      if (!l.trimLeft().startsWith('%%')) l.trimRight()
  ];
  final rest = m.group(2)!.trim();
  // `title:` in the settings before it.
  final title = _said([
        for (final l in all.take(first.$1))
          if (RegExp(r'^title\s*:\s*(.+)$').firstMatch(l) case final t?) t.group(1)!
      ].firstOrNull ??
      '');
  try {
    final read = switch (m.group(1)!) {
      'graph' || 'flowchart' || 'flowchart-elk' =>
        _Flow().read([rest.replaceFirst(RegExp(r'^\w*'), ''), ...lines],
            RegExp(r'^\w*').stringMatch(rest)!),
      'mindmap' => _mindMap(lines),
      'stateDiagram' || 'stateDiagram-v2' => _States().read(lines),
      'erDiagram' => _entities(lines),
      'classDiagram' || 'classDiagram-v2' => _classes(lines),
      'pie' => _pie(rest, lines),
      'sankey' || 'sankey-beta' => _sankey(lines),
      'radar' || 'radar-beta' => _radar(lines),
      'sequenceDiagram' => _Sequence().read([rest, ...lines]),
      'gantt' => _gantt(lines),
      'gitGraph' => _git(rest, lines),
      'timeline' => _timeline(lines),
      'journey' => _journey(lines),
      'quadrantChart' => _quadrant(lines),
      'architecture' || 'architecture-beta' => _architecture(lines),
      'block' || 'block-beta' => _blocks(lines),
      final k when k.startsWith('C4') => _c4(lines),
      _ => _xy(lines),
    };
    if (read is! DiagramPlan) return read;
    // What is offered for one of its parts goes by which kind it is.
    final kind = switch (m.group(1)!) {
      'stateDiagram' || 'stateDiagram-v2' => DiagramKind.state,
      'erDiagram' => DiagramKind.database,
      'classDiagram' || 'classDiagram-v2' => DiagramKind.classes,
      'sequenceDiagram' => DiagramKind.sequence,
      'gitGraph' => DiagramKind.git,
      'timeline' => DiagramKind.timeline,
      'journey' => DiagramKind.journey,
      'quadrantChart' => DiagramKind.quadrant,
      'architecture' || 'architecture-beta' => DiagramKind.system,
      final k when k.startsWith('C4') => DiagramKind.system,
      _ => read.kind,
    };
    final of = read.copyAs(kind);
    return title.isNotEmpty ? of.titled(title) : of;
  } on _NotRead {
    return null;
  }
}

class _NotRead implements Exception {
  const _NotRead();
}

/// An icon in a label, by its name in Font Awesome.
final _icon = RegExp(r'\bfa[a-z]?:fa-([\w-]+)');

/// What a label says: its quotes, tags and `#quot;`s undone.
String _said(String s) {
  var t = s.trim();
  if (t.length > 1 && t.startsWith('"') && t.endsWith('"')) {
    t = t.substring(1, t.length - 1).trim();
  }
  if (t.length > 1 && t.startsWith('`') && t.endsWith('`')) {
    t = t.substring(1, t.length - 1).trim();
  }
  // An icon from a font there is not here: left out beside words, and what it
  // is called where it is all there is.
  final bare = t.replaceAll(_icon, '').trim();
  t = bare.isNotEmpty
      ? bare
      : t.replaceAllMapped(_icon, (m) => calledAfter(m[1]!) ?? m[1]!);
  return t
      .replaceAll(RegExp(r'<br\s*/?>|\\n', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</?[a-zA-Z][^<>]*>'), '')
      .replaceAllMapped(RegExp(r'[#&]#?(\w{1,8});'), (m) {
        final n = m.group(1)!;
        final v = int.tryParse(n);
        if (v != null && v > 31 && v < 0x10ffff && (v < 0xd800 || v > 0xdfff)) {
          return String.fromCharCode(v);
        }
        return const {'quot': '"', 'amp': '&', 'lt': '<', 'gt': '>', 'nbsp': ' '}[n] ??
            m.group(0)!;
      })
      .split('\n')
      .map((l) => l.trim())
      .join('\n')
      .trim();
}

typedef _Css = Map<String, String>;

_Css _css(String s) => {
      for (final p in s.split(RegExp(r'[,;](?![^(]*\))')))
        if (p.indexOf(':') case final at when at > 0)
          p.substring(0, at).trim(): p
              .substring(at + 1)
              .replaceAll('!important', '')
              .trim()
    };

/// How something with [css] looks here: the colour of its line, and the rest.
(String?, Map<String, dynamic>) _lookOf(_Css css) {
  String? colour(String k) => switch (css[k]) {
        final c? => hexOf(c, alphaOf(c)),
        _ => null,
      };
  double? number(String? s) =>
      double.tryParse(RegExp(r'^[\d.]+').stringMatch(s ?? '') ?? '');
  bool none(String k) => const {'none', 'transparent'}.contains(css[k]);
  final fill = colour('fill'), line = colour('stroke'), text = colour('color');
  final wide = none('stroke') ? 0.0 : number(css['stroke-width']);
  final dash = [
    for (final n in (css['stroke-dasharray'] ?? '').split(RegExp(r'[\s,]+')))
      if (number(n) case final v? when v > 0) v
  ];
  return (
    line ?? (fill == null ? null : _darker(fill)),
    {
      if (none('fill')) 'fill': 'none' else if (fill != null) 'fill': fill,
      if (text != null) 'textColor': text,
      if (wide != null) 'lineWidth': wide,
      if (dash.isNotEmpty) ...{
        'dash': true,
        'dashes': [dash.first, dash.length > 1 ? dash[1] : dash.first],
      },
    }
  );
}

String _darker(String hex) {
  final v = int.parse(hex, radix: 16);
  int n(int shift) => ((v >> shift & 255) * .68).round();
  return (n(16) << 16 | n(8) << 8 | n(0)).toRadixString(16).padLeft(6, '0').toUpperCase();
}

/// `tips` for an arrow, and the `heads` that is nearest for what does not know
/// them.
({String? heads, Map<String, dynamic>? extra}) _ends(FlowTip start, FlowTip end,
    [Map<String, dynamic> more = const {}]) {
  final heads = FlowTips(start, end).heads;
  final plain = FlowTips.heads(heads) == FlowTips(start, end);
  return (
    heads: heads == FlowHeads.end ? null : heads.name,
    extra: plain && more.isEmpty
        ? null
        : {
            if (!plain) 'tips': [start.name, end.name],
            ...more,
          }
  );
}

/// Shapes and arrows as they are met, by name.
class _Made {
  final ids = <String, int>{};
  final kinds = <FlowShape>[];
  final words = <String>[];
  final within = <int?>[];
  final colours = <String?>[];
  final extras = <int, Map<String, dynamic>>{};
  final sizes = <int, Size>{};
  final circles = <int>{};

  /// Where each stands, for a kind that says so, and which are picked up as
  /// one.
  final boxes = <int, Rect>{};
  final together = <int, int>{};

  /// The way that is written in a frame.
  final ways = <int, DiagramLayout>{};

  /// What `classDef` says of a name, what has that name, and what `style` says
  /// of one thing.
  final styles = <String, _Css>{};
  final styled = <String, List<String>>{};
  final own = <String, _Css>{};
  final arrows = <PlanArrow>[];

  int shape(String id, {FlowShape? kind, String? said, int? inside}) {
    final at = ids[id] ??= () {
      if (kinds.length >= _kMost) throw const _NotRead();
      kinds.add(FlowShape.step);
      words.add(_said(id));
      within.add(inside);
      colours.add(null);
      return kinds.length - 1;
    }();
    if (kind != null) kinds[at] = kind;
    if (said != null) words[at] = said;
    return at;
  }

  void arrow(PlanArrow a) {
    // From something to itself has no way to be drawn: it is said in it.
    if (a.from == a.to) {
      final w = a.words.isEmpty ? '↻' : '↻ ${a.words}';
      if (kinds[a.from!] != FlowShape.frame) {
        words[a.from!] = '${words[a.from!]}\n$w'.trim();
      }
      return;
    }
    if (arrows.length >= _kMost * 2) throw const _NotRead();
    arrows.add(a);
  }

  /// Whether [line] is about how things look, and if so what it says of that.
  bool styling(String line) {
    final m = RegExp(r'^(classDef|class|cssClass|style)\s+(.+)$').firstMatch(line);
    if (m == null) return false;
    final rest = m.group(2)!.trim().replaceFirst(RegExp(r';$'), '');
    if (m.group(1) == 'class' || m.group(1) == 'cssClass') {
      final c = RegExp(r'^(.+?)\s+([\w-]+)$').firstMatch(rest);
      for (final n in c?.group(1)!.replaceAll('"', '').split(',') ?? const <String>[]) {
        (styled[n.trim()] ??= []).add(c!.group(2)!);
      }
      return c != null;
    }
    final c = RegExp(r'^(\S+(?:\s*,\s*[\w-]+(?=[\s,]))*)\s+(.*)$').firstMatch(rest);
    for (final n in c?.group(1)!.split(',') ?? const <String>[]) {
      final to = m.group(1) == 'style' ? own : styles;
      to[n.trim()] = {...?to[n.trim()], ..._css(c!.group(2)!)};
    }
    return true;
  }

  void _dress() {
    for (final MapEntry(key: id, value: i) in ids.entries) {
      final css = {
        if (kinds[i] != FlowShape.frame) ...?styles['default'],
        for (final n in styled[id] ?? const <String>[]) ...?styles[n],
        ...?own[id],
      };
      if (css.isEmpty) continue;
      final (color, look) = _lookOf(css);
      if (color != null) colours[i] = color;
      if (look.isNotEmpty) extras[i] = {...?extras[i], ...look};
    }
  }

  /// The way what is in each frame goes: as it says, unless an arrow goes in or
  /// out of it. It then goes with what is round it.
  Map<int, DiagramLayout> _inner(DiagramLayout layout) {
    bool isIn(int i, int f) {
      for (int? at = within[i]; at != null; at = within[at]) {
        if (at == f) return true;
      }
      return false;
    }

    final out = <int, DiagramLayout>{};
    DiagramLayout of(int? f) => f == null
        ? layout
        : out[f] ??= () {
            final round = of(within[f]);
            if (arrows.any((a) => isIn(a.from!, f) != isIn(a.to!, f))) return round;
            return ways[f] ?? round;
          }();
    for (var i = 0; i < kinds.length; i++) {
      if (kinds[i] == FlowShape.frame) of(i);
    }
    return out;
  }

  DiagramPlan plan(DiagramLayout layout, {bool keep = true}) {
    if (kinds.isEmpty) throw const _NotRead();
    _dress();
    final inner = _inner(layout);
    return DiagramPlan([
      for (var i = 0; i < kinds.length; i++)
        PlanShape(kinds[i], words[i],
            color: colours[i],
            within: within[i],
            size: sizes[i],
            box: boxes[i],
            asIs: boxes.isNotEmpty,
            group: together[i],
            round: circles.contains(i),
            inner: inner[i],
            extra: extras[i])
    ], [
      for (final a in arrows)
        if (_on(a) case final f?)
          // On a frame that is dark, or light in a dark theme, it is still to
          // be seen.
          a.dressed(a.color ?? (tintLight(f) > .3 ? '211F1B' : 'FFFFFF'), const {}) // stays-english: a colour
        else
          a
    ], layout: layout, keep: keep && boxes.isEmpty);
  }

  /// The colour chosen for the frame both ends of [a] are in.
  String? _on(PlanArrow a) {
    final f = within[a.from!];
    if (f == null || within[a.to!] != f) return null;
    final fill = extras[f]?['fill'];
    return fill is String && isOwnTint(fill) ? fill : null;
  }
}

// ── Flowcharts ───────────────────────────────────────────────────────────

/// Not a name: spaces, brackets, and a dash that starts an arrow.
final _name = RegExp(r'(?:[^\s\[\](){}<>|&;:@"' "'" r'=~.\-]|[-.=:](?![-.=>:\s]))+');
final _join = RegExp(
    r'(<|[xo](?=[-=]))?(--+|==+|-\.+-|~~~+|-\.(?!-))([>xo](?![\w])|>)?');

const _brackets = [
  ('(((', ')))', FlowShape.jump),
  ('((', '))', FlowShape.ellipse),
  ('([', '])', FlowShape.start),
  ('[[', ']]', FlowShape.sub),
  ('[(', ')]', FlowShape.data),
  ('{{', '}}', FlowShape.step),
  ('(', ')', FlowShape.step),
  ('{', '}', FlowShape.decision),
  ('[', ']', FlowShape.step),
  ('>', ']', FlowShape.step),
];

/// The names `@{ shape: … }` has for the shapes there are here.
const _named = {
  'stadium': FlowShape.start, 'terminal': FlowShape.start, 'pill': FlowShape.start,
  'diam': FlowShape.decision, 'diamond': FlowShape.decision, 'decision': FlowShape.decision,
  'question': FlowShape.decision, 'cyl': FlowShape.data, 'cylinder': FlowShape.data,
  'database': FlowShape.data, 'db': FlowShape.data, 'das': FlowShape.data,
  'h-cyl': FlowShape.data, 'lin-cyl': FlowShape.data, 'disk': FlowShape.data,
  'doc': FlowShape.document, 'document': FlowShape.document, 'docs': FlowShape.document,
  'documents': FlowShape.document, 'st-doc': FlowShape.document, 'lin-doc': FlowShape.document,
  'circle': FlowShape.ellipse, 'circ': FlowShape.ellipse, 'dbl-circ': FlowShape.ellipse,
  'sm-circ': FlowShape.jump, 'start': FlowShape.jump, 'fr-circ': FlowShape.jump,
  'stop': FlowShape.jump, 'lean-r': FlowShape.io, 'lean-right': FlowShape.io,
  'lean-l': FlowShape.io, 'lean-left': FlowShape.io, 'in-out': FlowShape.io,
  'out-in': FlowShape.io, 'manual-input': FlowShape.io, 'trap-b': FlowShape.io,
  'trap-t': FlowShape.io, 'fr-rect': FlowShape.sub, 'subprocess': FlowShape.sub,
  'subproc': FlowShape.sub, 'subroutine': FlowShape.sub, 'text': FlowShape.words, //
};

/// A kind and words in brackets at [at] in [s], and where they end.
(FlowShape, String, int)? _bracketed(String s, int at) {
  for (final (open, close, kind) in _brackets) {
    if (!s.startsWith(open, at)) continue;
    var from = at + open.length;
    int end;
    final quoted = RegExp(r'[/\\]?\s*"').matchAsPrefix(s, from);
    if (quoted != null) {
      final q = s.indexOf('"', quoted.end);
      if (q < 0) throw const _NotRead();
      end = s.indexOf(close, q);
    } else {
      end = s.indexOf(close, from);
      // `(a) b)`: the last of them that still closes it.
      if (open == '(' || open == '[') {
        while (end >= 0 && s.startsWith(close, end + 1)) {
          end++;
        }
      }
    }
    if (end < 0) continue;
    final after = end + close.length;
    var said = s.substring(from, end).trim();
    var is_ = kind;
    if (open == '[' &&
        said.length > 1 &&
        '/\\'.contains(said[0]) &&
        '/\\'.contains(said[said.length - 1])) {
      said = said.substring(1, said.length - 1);
      is_ = FlowShape.io;
    }
    return (is_, _said(said), after);
  }
  return null;
}

DiagramLayout _way(String s) => switch (s) {
      'LR' => DiagramLayout.right,
      'RL' => DiagramLayout.left,
      'BT' => DiagramLayout.up,
      _ => DiagramLayout.down,
    };

class _Flow {
  final made = _Made();
  final frames = <int>[];

  /// What each arrow is in [_Made.arrows], in the order they were written, and
  /// what `linkStyle` says of them.
  final links = <int?>[];
  final dressed = <int?, _Css>{};

  DiagramPlan read(List<String> lines, String way) {
    for (final s in _statements(lines)) {
      _statement(s);
    }
    if (frames.isNotEmpty) throw const _NotRead(); // One never ended.
    for (final (n, i) in links.indexed) {
      final css = {...?dressed[null], ...?dressed[n]};
      if (i == null || css.isEmpty) continue;
      final (color, look) = _lookOf(css..remove('fill'));
      made.arrows[i] = made.arrows[i].dressed(color, look);
    }
    return made.plan(_way(way), keep: way == 'RL' || way == 'BT');
  }

  /// Lines, split again where a `;` ends one, and joined where a label in
  /// quotes runs over several.
  static Iterable<String> _statements(List<String> lines) sync* {
    final now = StringBuffer();
    var quoted = false;
    for (final line in lines) {
      for (final c in line.split('')) {
        if (c == '"') quoted = !quoted;
        if (c == ';' && !quoted) {
          final t = now.toString();
          // `#quot;` is not the end of anything.
          if (!RegExp(r'[#&]\w+$').hasMatch(t)) {
            yield t.trim();
            now.clear();
            continue;
          }
        }
        now.write(c);
      }
      if (quoted) {
        now.write('\n');
      } else {
        yield now.toString().trim();
        now.clear();
      }
    }
    if (quoted) throw const _NotRead();
  }

  void _statement(String s) {
    if (s.isEmpty) return;
    final word = RegExp(r'^\w+').stringMatch(s) ?? '';
    final rest = s.substring(word.length).trim();
    final alone = !s.contains(RegExp(r'^\w+\s*([-=<~]|$)')) || word == 'end';
    if (alone) {
      switch (word) {
        case 'subgraph':
          final m = RegExp(r'^("[^"]*"|[^\s\[]+)?\s*(?:\[(.*)\])?\s*$', dotAll: true)
              .firstMatch(rest);
          final id = m?.group(1) ?? rest;
          final inside = frames.lastOrNull;
          final known = made.ids.containsKey(id);
          final i = made.shape(id.isEmpty ? ' ${made.kinds.length}' : id,
              kind: FlowShape.frame,
              said: _said(m?.group(2) ?? id),
              inside: inside);
          // Joined to before it was opened.
          if (known) made.within[i] = inside;
          frames.add(i);
          return;
        case 'end' when rest.isEmpty:
          if (frames.isEmpty) throw const _NotRead();
          frames.removeLast();
          return;
        case 'classDef' || 'class' || 'style':
          made.styling(s);
          return;
        case 'direction':
          if (frames.lastOrNull case final f?) made.ways[f] = _way(rest);
          return;
        case 'linkStyle':
          final m = RegExp(r'^(default|[\d\s,]+?)\s+(?:interpolate\s+\w+\s*)?(.*)$')
              .firstMatch(rest);
          for (final n in m?.group(1)!.split(',') ?? const <String>[]) {
            final k = int.tryParse(n.trim());
            dressed[k] = {...?dressed[k], ..._css(m!.group(2)!)};
          }
          return;
        case 'click' || 'accTitle' || 'accDescr':
          return;
      }
    }
    var at = 0;
    void space() {
      while (at < s.length && s[at].trim().isEmpty) {
        at++;
      }
    }

    int node() {
      space();
      final n = _name.matchAsPrefix(s, at);
      if (n == null) throw const _NotRead();
      at = n.end;
      final id = n.group(0)!;
      FlowShape? kind;
      String? said;
      if (at < s.length && _bracketed(s, at) != null) {
        final b = _bracketed(s, at)!;
        kind = b.$1;
        said = b.$2;
        at = b.$3;
      }
      if (s.startsWith('@{', at)) {
        final end = s.indexOf('}', at);
        if (end < 0) throw const _NotRead();
        final of = s.substring(at + 2, end);
        String? key(String k) =>
            RegExp('$k\\s*:\\s*("[^"]*"|[^,}]+)').firstMatch(of)?.group(1);
        kind = _named[key('shape')?.trim()] ?? kind ?? FlowShape.step;
        if (key('label') case final l?) said = _said(l);
        if (said == null) {
          final of = _said(key('icon') ?? key('img') ?? '');
          if (of.isNotEmpty) said = calledAfter(of);
        }
        at = end + 1;
      }
      if (s.startsWith(':::', at)) {
        final c = RegExp(r'[\w-]+').matchAsPrefix(s, at + 3);
        if (c != null) {
          (made.styled[id] ??= []).add(c.group(0)!);
          at = c.end;
        }
      }
      final known = made.ids.containsKey(id);
      if (kind case final k?) {
        final i = made.shape(id, inside: frames.lastOrNull);
        k == FlowShape.ellipse || k == FlowShape.jump
            ? made.circles.add(i)
            : made.circles.remove(i);
      }
      // Named again without its shape is the same shape. What is first met in
      // a frame is in it, and so is what is met there before any other.
      final i = made.shape(id, kind: kind, said: said, inside: frames.lastOrNull);
      if (known && made.within[i] == null && frames.isNotEmpty && i != frames.last) {
        if (!frames.contains(i)) made.within[i] = frames.last;
      }
      return i;
    }

    List<int> nodes() {
      final out = [node()];
      for (space(); at < s.length && s[at] == '&'; space()) {
        at++;
        out.add(node());
      }
      return out;
    }

    var from = nodes();
    for (space(); at < s.length; space()) {
      // `e1@-->`: an arrow with a name.
      final named = RegExp(r'[\w-]+@(?=[<xo~=-])').matchAsPrefix(s, at);
      if (named != null) at = named.end;
      final j = _join.matchAsPrefix(s, at);
      if (j == null) throw const _NotRead();
      at = j.end;
      var line = j.group(2)!;
      var head = j.group(3) ?? '';
      final tail = j.group(1) ?? '';
      var said = '';
      if (head.isEmpty && (line == '--' || line == '==' || line == '-.')) {
        // Words along the arrow, and then the rest of it.
        final end = switch (line) {
          '--' => RegExp(r'\s*(--+)([>xo])?'),
          '==' => RegExp(r'\s*(==+)([>xo])?'),
          _ => RegExp(r'\s*(\.+-)([>xo])?'),
        };
        final quoted = RegExp(r'\s*"[^"]*"').matchAsPrefix(s, at);
        final m = end.allMatches(s, quoted?.end ?? at).firstOrNull;
        if (m == null) throw const _NotRead();
        said = _said(s.substring(at, m.start));
        head = m.group(2) ?? '';
        at = m.end;
      }
      space();
      if (at < s.length && s[at] == '|') {
        final q = RegExp(r'\|\s*"[^"]*"\s*').matchAsPrefix(s, at);
        final end = s.indexOf('|', q?.end ?? at + 1);
        if (end < 0) throw const _NotRead();
        said = _said(s.substring(at + 1, end));
        at = end + 1;
      }
      final to = nodes();
      for (final a in from) {
        for (final b in to) {
          if (line.startsWith('~')) {
            links.add(null);
            continue;
          }
          FlowTip tip(String t) => switch (t) {
                '' => FlowTip.none,
                'o' => FlowTip.dot,
                'x' => FlowTip.cross,
                _ => FlowTip.arrow,
              };
          final ends = _ends(tip(tail), tip(head),
              {if (line.contains('=')) 'lineWidth': 2.8});
          links.add(a == b ? null : made.arrows.length);
          made.arrow(PlanArrow(a, b,
              words: said,
              dashed: line.contains('.'),
              heads: ends.heads,
              extra: ends.extra));
        }
      }
      from = to;
    }
  }
}

// ── Mind maps ────────────────────────────────────────────────────────────

DiagramPlan _mindMap(List<String> lines) {
  final words = <String>[], parents = <int?>[];
  final open = <(int, int)>[];
  for (final l in lines) {
    final t = l.trim();
    if (t.isEmpty || t.startsWith('::')) continue;
    final deep = l.replaceAll('\t', '    ').indexOf(RegExp(r'\S'));
    final id = RegExp(r'[^\[\](){}]*').matchAsPrefix(t)!;
    final b = id.end < t.length
        ? _bracketed(t, id.end) ??
            (t.startsWith('))', id.end)
                ? (FlowShape.step, _said(t.substring(id.end + 2).replaceAll('((', '')), t.length)
                : t[id.end] == ')'
                    ? (FlowShape.step, _said(t.substring(id.end + 1).replaceAll('(', '')), t.length)
                    : null)
        : null;
    while (open.isNotEmpty && open.last.$1 >= deep) {
      open.removeLast();
    }
    // Only one is in the middle.
    if (open.isEmpty && words.isNotEmpty) throw const _NotRead();
    if (words.length >= _kMost) throw const _NotRead();
    words.add(b?.$2 ?? _said(t.replaceFirst(RegExp(r':::.*$'), '')));
    parents.add(open.lastOrNull?.$2);
    open.add((deep, words.length - 1));
  }
  if (words.isEmpty) throw const _NotRead();
  return DiagramPlan.fromOutline(
      DiagramKind.mindMap, Outline(words, parents, numbered: false));
}

// ── States ───────────────────────────────────────────────────────────────

class _States {
  final made = _Made();
  final inside = <int>[], bars = <int>[];

  DiagramPlan read(List<String> lines) {
    var way = '';
    List<String>? note;
    String? noteOn;
    void jot(String words) {
      final on = made.shape(noteOn!, inside: inside.lastOrNull);
      final n = made.shape('note ${made.kinds.length}',
          kind: FlowShape.document, said: _said(words), inside: made.within[on]);
      made.arrow(PlanArrow(on, n, dashed: true, heads: 'none'));
    }

    for (final raw in lines) {
      final s = raw.trim().replaceFirst(RegExp(r';$'), '');
      if (note != null) {
        if (s == 'end note') {
          jot(note.join('\n'));
          note = null;
        } else {
          note.add(s);
        }
        continue;
      }
      if (s.isEmpty || s == '--' || s.startsWith('hide ')) continue;
      if (made.styling(s) || RegExp(r'^(accTitle|accDescr|scale)\b').hasMatch(s)) {
        continue;
      }
      var m = RegExp(r'^direction\s+(\w+)').firstMatch(s);
      if (m != null) {
        if (inside.isEmpty) {
          way = m.group(1)!;
        } else {
          made.ways[inside.last] = _way(m.group(1)!);
        }
        continue;
      }
      if (s == '}') {
        if (inside.isEmpty) throw const _NotRead();
        inside.removeLast();
        continue;
      }
      m = RegExp(r'^note\s+(?:left|right)\s+of\s+([^\s:]+)\s*(?::\s*(.*))?$')
          .firstMatch(s);
      if (m != null) {
        noteOn = m.group(1);
        if (m.group(2) case final w?) {
          jot(w);
        } else {
          note = [];
        }
        continue;
      }
      m = RegExp(r'^state\s+("[^"]*"\s+as\s+)?([^\s{<]+)\s*(<<\w+>>|\[\[\w+\]\])?\s*(\{)?$')
          .firstMatch(s);
      if (m != null) {
        final i = _state(m.group(2)!);
        if (m.group(1) case final n?) {
          made.words[i] = _said(n.substring(0, n.lastIndexOf('"') + 1));
        }
        final as = m.group(3) ?? '';
        if (as.contains('choice')) {
          made.kinds[i] = FlowShape.decision;
          made.words[i] = '';
          made.sizes[i] = const Size(34, 34);
        } else if (as.contains('fork') || as.contains('join')) {
          made.kinds[i] = FlowShape.step;
          made.words[i] = '';
          bars.add(i);
          made.colours[i] = 'text';
          made.extras[i] = {'fill': 'text', 'radius': 2};
        }
        if (m.group(4) != null) {
          made.kinds[i] = FlowShape.frame;
          inside.add(i);
        }
        continue;
      }
      // `A:::name` says how it looks, wherever it is written.
      final s0 = s.replaceAllMapped(RegExp(r'([^\s:]+):::([\w-]+)'), (c) {
        (made.styled[c.group(1)!] ??= []).add(c.group(2)!);
        return c.group(1)!;
      });
      m = RegExp(r'^(\[\*\]|[^\s:]+?)\s*-->\s*(\[\*\]|[^\s:]+)\s*(?::\s*(.*))?$')
          .firstMatch(s0);
      if (m != null) {
        final a = _state(m.group(1)!), b = _state(m.group(2)!, last: true);
        made.arrow(PlanArrow(a, b,
            words: _said(m.group(3) ?? ''), route: 'curve'));
        continue;
      }
      m = RegExp(r'^([^\s:]+)\s*:\s*(.+)$').firstMatch(s0);
      if (m != null) {
        final id = m.group(1)!, known = made.ids.containsKey(id);
        final i = _state(id), w = _said(m.group(2)!);
        made.words[i] = known && made.words[i] != id && made.words[i].isNotEmpty
            ? '${made.words[i]}\n$w'
            : w;
        continue;
      }
      if (RegExp(r'^\S+$').hasMatch(s0)) {
        _state(s0);
        continue;
      }
      throw const _NotRead();
    }
    if (inside.isNotEmpty) throw const _NotRead();
    // Across the way that the arrows into it go.
    final to = _way(way), inner = made._inner(to);
    for (final i in bars) {
      final on = made.within[i] == null ? to : inner[made.within[i]]!;
      made.sizes[i] = on == DiagramLayout.down || on == DiagramLayout.up
          ? const Size(90, 8)
          : const Size(8, 90);
    }
    return made.plan(to);
  }

  int _state(String id, {bool last = false}) {
    final on = inside.lastOrNull;
    if (id == '[*]') {
      // Where it starts, or where it ends: one of each in every frame.
      return made.shape('[*] $on $last',
          kind: FlowShape.jump, said: '', inside: on)
        ..let((i) {
          made
            ..colours[i] = 'text'
            ..sizes[i] = const Size(20, 20)
            ..extras[i] = last
                ? const {'fill': 'page', 'bandFill': 'text'}
                : const {'fill': 'text'};
        });
    }
    final known = made.ids.containsKey(id);
    return made.shape(id,
        kind: known ? null : FlowShape.step, inside: on)
      ..let((i) {
        if (!known) made.colours[i] = 'ink';
      });
  }
}

extension<T> on T {
  void let(void Function(T) f) => f(this);
}

// ── Databases and classes ────────────────────────────────────────────────

DiagramPlan _entities(List<String> lines) {
  final made = _Made();
  const name = r'("[^"]+"|[^\s\[\]{}:|"]+)';
  var way = '';
  int? open;
  int entity(String id, [String? alias]) => made.shape(_said(id),
      kind: FlowShape.entity,
      said: alias != null
          ? _said(alias)
          : made.ids.containsKey(_said(id))
              ? null
              : _said(id));
  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty ||
        open == null && made.styling(s) ||
        RegExp(r'^(accTitle|accDescr|title)\b').hasMatch(s)) {
      continue;
    }
    if (open != null) {
      if (s == '}') {
        open = null;
        continue;
      }
      final m = RegExp(r'^(\S+)\s+(\S+)\s*((?:(?:PK|FK|UK)\s*,?\s*)*)(".*")?$')
          .firstMatch(s);
      if (m == null) throw const _NotRead();
      final keys = m.group(3)!.trim(), note = _said(m.group(4) ?? '');
      made.words[open] = [
        '${made.words[open]}\n${m.group(1)} ${m.group(2)}',
        if (keys.isNotEmpty) keys,
        if (note.isNotEmpty) '($note)',
      ].join(' ');
      continue;
    }
    if (RegExp(r'^direction\s+(\w+)').firstMatch(s) case final m?) {
      way = m.group(1)!;
      continue;
    }
    var m = RegExp('^$name\\s*(?:\\[([^\\]]*)\\])?\\s*(\\{)?\\s*(\\})?\$')
        .firstMatch(s);
    if (m != null) {
      final i = entity(m.group(1)!, m.group(2));
      if (m.group(3) != null && m.group(4) == null) open = i;
      continue;
    }
    m = RegExp('^$name\\s*([|}][|o])(--|\\.\\.)([|o][|{])\\s*$name\\s*(?::\\s*(.*))?\$')
        .firstMatch(s);
    if (m == null) throw const _NotRead();
    final a = entity(m.group(1)!), b = entity(m.group(5)!);
    FlowTip tip(String s) => switch ((s.contains(RegExp('[{}]')), s.contains('o'))) {
          (true, true) => FlowTip.zeroMany,
          (true, false) => FlowTip.oneMany,
          (false, true) => FlowTip.zeroOne,
          (false, false) => FlowTip.onlyOne,
        };
    final ends = _ends(tip(m.group(2)!), tip(m.group(4)!));
    made.arrow(PlanArrow(a, b,
        words: _said(m.group(6) ?? ''),
        dashed: m.group(3) == '..',
        heads: ends.heads,
        extra: ends.extra));
  }
  if (open != null) throw const _NotRead();
  return made.plan(_way(way));
}

DiagramPlan _classes(List<String> lines) {
  final made = _Made();
  var way = '';
  final methods = <int, List<String>>{};
  int? open;
  final spaces = <int>[];
  String generic(String s) => s.replaceAllMapped(
      RegExp(r'~([^~]*)~'), (m) => '<${m.group(1)}>');
  int cls(String id, [String? label]) {
    final plain = id.replaceAll('`', '').replaceFirst(RegExp(r'~.*$'), '');
    // Named before what it is in was opened.
    if (made.ids[plain] case final i?) made.within[i] ??= spaces.lastOrNull;
    return made.shape(plain,
        kind: FlowShape.entity,
        said: label != null
            ? _said(label)
            : made.ids.containsKey(plain) && !id.contains('~')
                ? null
                : generic(id.replaceAll('`', '')),
        inside: spaces.lastOrNull);
  }

  void member(int i, String s) {
    final what = RegExp(r'^<<(.+)>>$').firstMatch(s);
    if (what != null) {
      made.words[i] = made.words[i].replaceFirstMapped(
          RegExp(r'^[^\n]*'), (m) => '${m.group(0)} «${what.group(1)}»');
      return;
    }
    // One with `*` after it is for others to fill in, and one with `$` is the
    // class's own.
    final does = RegExp(r'^(.*\))\s*([*$])?\s*(.*?)([*$])?$').firstMatch(s);
    final by = does?.group(2) ?? RegExp(r'[*$]$').stringMatch(s);
    var t = generic(does != null
        ? [
            does.group(1)!,
            if (does.group(3)!.isNotEmpty) does.group(3)!.replaceFirst(RegExp(r'^:\s*'), '')
          ].join(' : ')
        : by == null
            ? s
            : s.substring(0, s.length - 1).trim());
    if (by != null) t = by == '*' ? '*$t*' : '++$t++';
    if (s.contains('(')) {
      (methods[i] ??= []).add(t);
    } else {
      made.words[i] = '${made.words[i]}\n$t';
    }
  }

  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty) continue;
    if (open != null) {
      if (s == '}') {
        open = null;
      } else {
        member(open, s);
      }
      continue;
    }
    if (s == '}' && spaces.isNotEmpty) {
      spaces.removeLast();
      continue;
    }
    if (RegExp(r'^note\s+(?:for\s+(\S+)\s+)?"([^"]*)"').firstMatch(s) case final n?) {
      final on = n.group(1) == null ? null : cls(n.group(1)!);
      final i = made.shape('note ${made.kinds.length}',
          kind: FlowShape.document,
          said: _said(n.group(2)!),
          inside: on == null ? null : made.within[on]);
      if (on != null) made.arrow(PlanArrow(on, i, dashed: true, heads: 'none'));
      continue;
    }
    if (RegExp(r'^(?:classDef|cssClass|style)\b').hasMatch(s) && made.styling(s) ||
        RegExp(r'^(click|link|callback|accTitle|accDescr|note)\b').hasMatch(s)) {
      continue;
    }
    if (RegExp(r'^direction\s+(\w+)').firstMatch(s) case final m?) {
      way = m.group(1)!;
      continue;
    }
    var m = RegExp(r'^namespace\s+([^\s{]+)\s*\{$').firstMatch(s);
    if (m != null) {
      spaces.add(made.shape('namespace ${m.group(1)}',
          kind: FlowShape.frame,
          said: _said(m.group(1)!),
          inside: spaces.lastOrNull));
      continue;
    }
    const id = r'(`[^`]+`|[^\s:{}\[\]"<>|*]+)';
    m = RegExp('^class\\s+$id\\s*(?:\\[(.*?)\\])?\\s*(?::::([\\w-]+))?\\s*(\\{)?\\s*(.*?)(\\})?\$')
        .firstMatch(s);
    if (m != null) {
      final i = cls(m.group(1)!, m.group(2));
      if (m.group(3) case final c?) {
        (made.styled[m.group(1)!.replaceAll('`', '')] ??= []).add(c);
      }
      if (m.group(4) != null) {
        if (m.group(5)!.isNotEmpty) member(i, m.group(5)!);
        if (m.group(6) == null) open = i;
      } else if (m.group(5)!.isNotEmpty) {
        throw const _NotRead();
      }
      continue;
    }
    m = RegExp('^<<(.+)>>\\s+$id\$').firstMatch(s);
    if (m != null) {
      member(cls(m.group(2)!), '<<${m.group(1)}>>');
      continue;
    }
    m = RegExp('^$id\\s*("[^"]*")?\\s*(<\\|?|\\|>|[*o]|\\(\\))?(--|\\.\\.)'
            '(\\|?>|<\\||[*o](?=[\\s"])|\\(\\))?\\s*("[^"]*")?\\s*$id\\s*(?::\\s*(.*))?\$')
        .firstMatch(s);
    if (m != null) {
      final a = cls(m.group(1)!), b = cls(m.group(7)!);
      final left = m.group(3) ?? '', right = m.group(5) ?? '';
      final many = [m.group(2), m.group(6)].map((c) => _said(c ?? '')).toList();
      final said = [
        if (many[0].isNotEmpty || many[1].isNotEmpty)
          [many[0].isEmpty ? '1' : many[0], many[1].isEmpty ? '1' : many[1]].join(' : '),
        _said(m.group(8) ?? ''),
      ].where((t) => t.isNotEmpty).join('\n');
      FlowTip tip(String s) => switch (s) {
            '' => FlowTip.none,
            '<|' || '|>' => FlowTip.hollow,
            '*' => FlowTip.diamond,
            'o' => FlowTip.hollowDiamond,
            '()' => FlowTip.hollowDot,
            _ => FlowTip.arrow,
          };
      final ends = _ends(tip(left), tip(right));
      made.arrow(PlanArrow(a, b,
          words: said,
          dashed: m.group(4) == '..',
          heads: ends.heads,
          extra: ends.extra));
      continue;
    }
    m = RegExp('^$id\\s*:\\s*(.+)\$').firstMatch(s);
    if (m == null) throw const _NotRead();
    member(cls(m.group(1)!), m.group(2)!);
  }
  if (open != null || spaces.isNotEmpty) throw const _NotRead();
  for (final MapEntry(key: i, value: m) in methods.entries) {
    // A line between what it has and what it does.
    made.words[i] = [
      made.words[i],
      if (made.words[i].contains('\n')) '---',
      ...m
    ].join('\n');
  }
  return made.plan(_way(way));
}

// ── Charts ───────────────────────────────────────────────────────────────

PlanChart _pie(String rest, List<String> lines) {
  var title = '';
  final cells = <List<String>>[];
  for (final raw in [rest.replaceFirst(RegExp(r'^showData\b'), ''), ...lines]) {
    final s = raw.trim();
    if (s.isEmpty || s == 'showData') continue;
    if (RegExp(r'^title\s+(.*)$').firstMatch(s) case final m?) {
      title = _said(m.group(1)!);
      continue;
    }
    if (RegExp(r'^acc(Title|Descr)').hasMatch(s)) continue;
    final m = RegExp('^("[^"]*"|\'[^\']*\')\\s*:\\s*([\\d.]+)\$').firstMatch(s);
    if (m == null) throw const _NotRead();
    final n = m.group(1)!;
    cells.add([_said('"${n.substring(1, n.length - 1)}"'), m.group(2)!]);
  }
  if (cells.isEmpty) throw const _NotRead();
  return (kind: ChartKind.pie, cells: [['', title], ...cells], title: title);
}

/// What is between commas, but not those in quotes.
List<String> _parts(String s) => [
      for (final m in RegExp(r'\s*("(?:[^"]|"")*"|[^,]*)\s*(?:,|$)').allMatches(s))
        if (m.start < s.length)
          _said(m.group(1)!).replaceAll('""', '"')
    ];

PlanChart _sankey(List<String> lines) {
  final cells = <List<String>>[];
  for (final s in lines) {
    if (s.trim().isEmpty) continue;
    final p = _parts(s.trim());
    if (p.length != 3 || double.tryParse(p[2]) == null) throw const _NotRead();
    cells.add(p);
  }
  if (cells.isEmpty) throw const _NotRead();
  return (kind: ChartKind.sankey, cells: cells, title: '');
}

PlanChart _xy(List<String> lines) {
  var title = '', across = '', up = '';
  List<String>? labels;
  (double, double)? range;
  final series = <(String, String, List<String>)>[];
  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty || RegExp(r'^acc(Title|Descr)\b').hasMatch(s)) continue;
    if (RegExp(r'^y-axis\b\s*("[^"]*"|[^\d\s-]\S*)?').firstMatch(s) case final m?) {
      up = _said(m.group(1) ?? '');
      continue;
    }
    if (RegExp(r'^title\s+(.*)$').firstMatch(s) case final m?) {
      title = _said(m.group(1)!);
      continue;
    }
    if (RegExp(r'^x-axis\s+("[^"]*"|[^\s\[]+)?\s*(?:\[(.*)\]|([-\d.]+)\s*-->\s*([-\d.]+))?$')
        .firstMatch(s) case final m?) {
      across = _said(m.group(1) ?? '');
      if (m.group(2) case final l?) labels = _parts(l);
      if (m.group(3) case final a?) {
        range = (double.tryParse(a) ?? 0, double.tryParse(m.group(4)!) ?? 0);
      }
      continue;
    }
    final m = RegExp(r'^(bar|line)\s+("[^"]*"|[^\s\[]+)?\s*\[(.*)\]$').firstMatch(s);
    if (m == null) throw const _NotRead();
    final v = _parts(m.group(3)!);
    if (v.any((t) => double.tryParse(t) == null)) throw const _NotRead();
    series.add((m.group(1)!, _said(m.group(2) ?? ''), v));
  }
  if (series.isEmpty) throw const _NotRead();
  final n = series.map((s) => s.$3.length).reduce((a, b) => a > b ? a : b);
  String label(int i) {
    if (labels != null) return i < labels.length ? labels[i] : '';
    if (range == null || n < 2) return '${i + 1}';
    final v = range.$1 + (range.$2 - range.$1) * i / (n - 1);
    return v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2);
  }

  return (
    kind: series.every((s) => s.$1 == 'line') ? ChartKind.line : ChartKind.bar,
    cells: [
      [
        across,
        for (final (i, s) in series.indexed)
          s.$2.isNotEmpty ? s.$2 : series.length == 1 ? (up.isEmpty ? title : up) : '${i + 1}.'
      ],
      for (var i = 0; i < n; i++)
        [label(i), for (final s in series) i < s.$3.length ? s.$3[i] : ''],
    ],
    title: title
  );
}

PlanChart _radar(List<String> lines) {
  var title = '';
  final axes = <(String, String)>[];
  final curves = <(String, List<String>)>[];
  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty ||
        RegExp(r'^(max|min|ticks|graticule|showLegend|acc(Title|Descr))\b').hasMatch(s)) {
      continue;
    }
    if (RegExp(r'^title\s+(.*)$').firstMatch(s) case final m?) {
      title = _said(m.group(1)!);
    } else if (s.startsWith('axis ')) {
      for (final m in RegExp(r'([\w-]+)(?:\["([^"]*)"\])?').allMatches(s.substring(5))) {
        axes.add((m.group(1)!, m.group(2) ?? m.group(1)!));
      }
    } else if (s.startsWith('curve ')) {
      for (final m in RegExp(r'([\w-]+)(?:\["([^"]*)"\])?\s*\{([^}]*)\}')
          .allMatches(s.substring(6))) {
        final v = m.group(3)!.split(',').map((t) => t.trim()).toList();
        final named = {
          for (final t in v)
            if (t.contains(':')) t.split(':')[0].trim(): t.split(':')[1].trim()
        };
        curves.add((
          m.group(2) ?? m.group(1)!,
          named.isEmpty ? v : [for (final a in axes) named[a.$1] ?? '']
        ));
      }
    } else {
      throw const _NotRead();
    }
  }
  if (axes.isEmpty || curves.isEmpty) throw const _NotRead();
  return (
    kind: ChartKind.radar,
    cells: [
      ['', for (final c in curves) c.$1],
      for (final (i, a) in axes.indexed)
        [a.$2, for (final c in curves) i < c.$2.length ? c.$2[i] : ''],
    ],
    title: title
  );
}

// ── Writing ──────────────────────────────────────────────────────────────

/// [chart] as Mermaid, for the kinds it has. Null for the rest.
String? chartToMermaid(Block chart) {
  final kind = ChartKind.of(chart.content['kind']);
  final cells = [
    for (final r in chart.content['cells'] as List? ?? const [])
      [for (final c in r as List) plainTextOf('$c').trim()]
  ];
  if (kind == ChartKind.gantt) {
    return _planToMermaid(cells, '${chart.content['title'] ?? ''}'.trim());
  }
  final data = ChartData.of(cells);
  if (data.isEmpty) return null;
  String q(String s) => '"${s.replaceAll('"', "'").replaceAll('\n', ' ')}"';
  String n(double v) =>
      v == v.roundToDouble() && v.abs() < 1e15 ? '${v.round()}' : '$v';
  final title = '${chart.content['title'] ?? ''}'.trim();
  switch (kind) {
    case ChartKind.pie:
      final v = data.series.first.values;
      if (v.any((x) => x != null && x < 0)) return null;
      return [
        'pie showData',
        if (title.isNotEmpty) '  title ${title.replaceAll('\n', ' ')}',
        for (final (i, l) in data.labels.indexed)
          if (v[i] case final x? when x > 0) '  ${q(l)} : ${n(x)}',
        '',
      ].join('\n');
    case ChartKind.bar || ChartKind.line || ChartKind.area:
      // A gap has no way to be written, and is not a zero.
      if (data.series.any((s) => s.values.contains(null))) return null;
      final (:across, :up) = axisTitles(chart.content, data);
      return [
        'xychart-beta',
        if (title.isNotEmpty) '  title ${q(title)}',
        '  x-axis ${across.isEmpty ? '' : '${q(across)} '}[${data.labels.map(q).join(', ')}]',
        if (up.isNotEmpty) '  y-axis ${q(up)}',
        for (final s in data.series)
          '  ${kind == ChartKind.bar ? 'bar' : 'line'} '
              '[${s.values.map((v) => n(v!)).join(', ')}]',
        '',
      ].join('\n');
    default:
      return null;
  }
}
