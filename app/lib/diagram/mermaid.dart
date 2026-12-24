/// Reading and writing [Mermaid](https://mermaid.js.org): diagrams as words.
///
/// The kinds that are shapes and arrows become shapes and arrows, and the ones
/// that are numbers become charts. A kind Openote has nothing like, or words
/// that are not quite Mermaid, are not read at all: whoever asked then keeps
/// the words.
library;

import '../model/chart.dart';
import '../model/diagram_kinds.dart';
import '../model/diagram_layout.dart';
import '../model/diagram_plan.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/outline.dart';
import '../model/page_stats.dart' show plainTextOf;
import 'loose.dart' show oneColour;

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
    r'|radar(?:-beta)?)\b[ \t]*(.*)$');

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
    _ => const {'', 'horizontal', 'vertical'}.contains(rest) &&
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
  final lines = [
    for (final l in all.skip(first.$1 + 1))
      if (!l.trimLeft().startsWith('%%')) l.trimRight()
  ];
  final rest = m.group(2)!.trim();
  try {
    return switch (m.group(1)!) {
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
      _ => _xy(lines),
    };
  } on _NotRead {
    return null;
  }
}

class _NotRead implements Exception {
  const _NotRead();
}

/// What a label says: its quotes, tags and `#quot;`s undone.
String _said(String s) {
  var t = s.trim();
  if (t.length > 1 && t.startsWith('"') && t.endsWith('"')) {
    t = t.substring(1, t.length - 1).trim();
  }
  if (t.length > 1 && t.startsWith('`') && t.endsWith('`')) {
    t = t.substring(1, t.length - 1).trim();
  }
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

/// Shapes and arrows as they are met, by name.
class _Made {
  final ids = <String, int>{};
  final kinds = <FlowShape>[];
  final words = <String>[];
  final within = <int?>[];
  final colours = <String?>[];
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

  DiagramPlan plan(DiagramLayout layout, {bool keep = true}) {
    if (kinds.isEmpty) throw const _NotRead();
    return DiagramPlan([
      for (var i = 0; i < kinds.length; i++)
        PlanShape(kinds[i], words[i], color: colours[i], within: within[i])
    ], arrows, layout: layout, keep: keep);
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

class _Flow {
  final made = _Made();
  final frames = <int>[];
  final styles = <String, String?>{};
  final styled = <String, String>{};
  var strokes = <String, String?>{};

  DiagramPlan read(List<String> lines, String way) {
    for (final s in _statements(lines)) {
      _statement(s);
    }
    if (frames.isNotEmpty) throw const _NotRead(); // One never ended.
    strokes.addAll({
      for (final e in styled.entries)
        if (styles[e.value] case final c?) e.key: c
    });
    for (final e in strokes.entries) {
      final i = made.ids[e.key];
      if (i != null && e.value != null) made.colours[i] = e.value;
    }
    return made.plan(switch (way) {
      'LR' => DiagramLayout.right,
      'RL' => DiagramLayout.left,
      'BT' => DiagramLayout.up,
      _ => DiagramLayout.down,
    }, keep: way == 'RL' || way == 'BT');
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

  static String? _colourIn(String css) {
    String? of(String k) =>
        RegExp('(?:^|[,;\\s])$k\\s*:\\s*([^,;]+(?:\\([^)]*\\))?)')
            .firstMatch(css)
            ?.group(1);
    // The filling is what makes a Mermaid shape the colour it is.
    return oneColour(of('fill'), of('stroke'));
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
        case 'classDef':
          final m = RegExp(r'^(\S+)\s+(.*)$').firstMatch(rest);
          for (final n in m?.group(1)!.split(',') ?? const <String>[]) {
            styles[n] = _colourIn(m!.group(2)!);
          }
          return;
        case 'class':
          final m = RegExp(r'^(.+?)\s+(\S+)$').firstMatch(rest);
          for (final n in m?.group(1)!.split(',') ?? const <String>[]) {
            styled[n.trim()] = m!.group(2)!;
          }
          return;
        case 'style':
          final m = RegExp(r'^(\S+)\s+(.*)$').firstMatch(rest);
          if (m != null) strokes[m.group(1)!] = _colourIn(m.group(2)!);
          return;
        case 'direction' || 'linkStyle' || 'click' || 'accTitle' || 'accDescr':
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
        at = end + 1;
      }
      if (s.startsWith(':::', at)) {
        final c = RegExp(r'[\w-]+').matchAsPrefix(s, at + 3);
        if (c != null) {
          styled[id] = c.group(0)!;
          at = c.end;
        }
      }
      final known = made.ids.containsKey(id);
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
          if (line.startsWith('~')) continue;
          made.arrow(PlanArrow(a, b,
              words: said,
              dashed: line.contains('.'),
              heads: head.isNotEmpty && tail.isNotEmpty
                  ? 'both'
                  : head.isEmpty
                      ? 'none'
                      : null));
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
  final inside = <int>[];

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
      if (RegExp(r'^(classDef|class|style|accTitle|accDescr|scale)\b').hasMatch(s)) {
        continue;
      }
      var m = RegExp(r'^direction\s+(\w+)').firstMatch(s);
      if (m != null) {
        if (inside.isEmpty) way = m.group(1)!;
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
        } else if (as.contains('fork') || as.contains('join')) {
          made.kinds[i] = FlowShape.jump;
          made.words[i] = '';
        }
        if (m.group(4) != null) {
          made.kinds[i] = FlowShape.frame;
          inside.add(i);
        }
        continue;
      }
      m = RegExp(r'^(\[\*\]|[^\s:]+?)(?::::\w+)?\s*-->\s*(\[\*\]|[^\s:]+)(?::::\w+)?\s*(?::\s*(.*))?$')
          .firstMatch(s);
      if (m != null) {
        final a = _state(m.group(1)!), b = _state(m.group(2)!, last: true);
        made.arrow(PlanArrow(a, b,
            words: _said(m.group(3) ?? ''), route: 'curve'));
        continue;
      }
      m = RegExp(r'^([^\s:]+)\s*:\s*(.+)$').firstMatch(s);
      if (m != null) {
        final id = m.group(1)!, known = made.ids.containsKey(id);
        final i = _state(id), w = _said(m.group(2)!);
        made.words[i] = known && made.words[i] != id && made.words[i].isNotEmpty
            ? '${made.words[i]}\n$w'
            : w;
        continue;
      }
      if (RegExp(r'^\S+$').hasMatch(s)) {
        _state(s);
        continue;
      }
      throw const _NotRead();
    }
    if (inside.isNotEmpty) throw const _NotRead();
    return made.plan(switch (way) {
      'LR' => DiagramLayout.right,
      'RL' => DiagramLayout.left,
      'BT' => DiagramLayout.up,
      _ => DiagramLayout.down,
    });
  }

  int _state(String id, {bool last = false}) {
    final on = inside.lastOrNull;
    if (id == '[*]') {
      // Where it starts, or where it ends: one of each in every frame.
      return made.shape('[*] $on $last',
          kind: FlowShape.jump, said: '', inside: on)
        ..let((i) => made.colours[i] = last ? 'coral' : 'fern');
    }
    final known = made.ids.containsKey(id);
    return made.shape(id,
        kind: known ? null : FlowShape.start, inside: on)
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
  final name = r'("[^"]+"|[^\s\[\]{}:|"]+)';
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
        RegExp(r'^(classDef|class|style|accTitle|accDescr|title)\b').hasMatch(s)) {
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
        '${made.words[open]}\n${m.group(2)} ${m.group(1)}',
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
    final manyA = m.group(2)!.startsWith('}'), manyB = m.group(4)!.endsWith('{');
    made.arrow(PlanArrow(manyA && !manyB ? b : a, manyA && !manyB ? a : b,
        words: _said(m.group(6) ?? ''),
        dashed: m.group(3) == '..',
        heads: manyA && manyB
            ? 'both'
            : manyA || manyB
                ? 'many'
                : 'none'));
  }
  if (open != null) throw const _NotRead();
  return made.plan(way == 'LR' ? DiagramLayout.right : DiagramLayout.down);
}

DiagramPlan _classes(List<String> lines) {
  final made = _Made();
  var way = '', ups = 0;
  int? open;
  final spaces = <int>[];
  String generic(String s) => s.replaceAllMapped(
      RegExp(r'~([^~]*)~'), (m) => '<${m.group(1)}>');
  int cls(String id, [String? label]) {
    final plain = id.replaceAll('`', '').replaceFirst(RegExp(r'~.*$'), '');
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
    made.words[i] = what != null
        ? made.words[i].replaceFirstMapped(
            RegExp(r'^[^\n]*'), (m) => '${m.group(0)} «${what.group(1)}»')
        : '${made.words[i]}\n${generic(s).replaceAll(RegExp(r'[*$]$'), '')}';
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
    if (RegExp(r'^(classDef|cssClass|style|click|link|callback|accTitle|accDescr|note)\b')
        .hasMatch(s)) {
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
    m = RegExp('^class\\s+$id\\s*(?:\\[(.*?)\\])?\\s*(?::::\\w+)?\\s*(\\{)?\\s*(.*?)(\\})?\$')
        .firstMatch(s);
    if (m != null) {
      final i = cls(m.group(1)!, m.group(2));
      if (m.group(3) != null) {
        if (m.group(4)!.isNotEmpty) member(i, m.group(4)!);
        if (m.group(5) == null) open = i;
      } else if (m.group(4)!.isNotEmpty) {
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
      // At its left end an arrow points the other way.
      final back = left.isNotEmpty && right.isEmpty;
      if (back) ups++;
      made.arrow(PlanArrow(back ? b : a, back ? a : b,
          words: said,
          dashed: m.group(4) == '..',
          heads: left.isEmpty && right.isEmpty
              ? 'none'
              : left.isNotEmpty && right.isNotEmpty
                  ? 'both'
                  : null));
      continue;
    }
    m = RegExp('^$id\\s*:\\s*(.+)\$').firstMatch(s);
    if (m == null) throw const _NotRead();
    member(cls(m.group(1)!), m.group(2)!);
  }
  if (open != null || spaces.isNotEmpty) throw const _NotRead();
  final up = ups * 2 > made.arrows.length;
  return made.plan(switch (way) {
    'LR' => up ? DiagramLayout.left : DiagramLayout.right,
    _ => up ? DiagramLayout.up : DiagramLayout.down,
  });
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
  var title = '', across = '';
  List<String>? labels;
  (double, double)? range;
  final series = <(String, String, List<String>)>[];
  for (final raw in lines) {
    final s = raw.trim();
    if (s.isEmpty || RegExp(r'^(y-axis|acc(Title|Descr))\b').hasMatch(s)) continue;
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
          s.$2.isNotEmpty ? s.$2 : series.length == 1 ? title : '${i + 1}.'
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
      return [
        'xychart-beta',
        if (title.isNotEmpty) '  title ${q(title)}',
        '  x-axis [${data.labels.map(q).join(', ')}]',
        for (final s in data.series)
          '  ${kind == ChartKind.bar ? 'bar' : 'line'} '
              '[${s.values.map((v) => n(v!)).join(', ')}]',
        '',
      ].join('\n');
    default:
      return null;
  }
}
