/// The **Maths** tab of the toolbar, shown only while an equation is being written
/// and gone the moment you finish.
///
/// **A door per KIND of thing, not one marked "Symbols".** A single door is a
/// filing cabinet: a student after a summation then has to know it is filed under
/// symbols rather than under shapes. This layout is the fourth attempt and the
/// three before it are in the archived v0.18 plan; what each of them ran into was
/// width. The default window is **1280 px** and an earlier arrangement needed
/// 1725–2230, so the search box and the LaTeX escape hatch sat off the right edge
/// with no scrollbar. Anything added here has to fit.
///
/// ```
///  1/2  x^2  root  (box)  |  Shapes Operators Compare Calculus Greek Sets
///                            Functions Subjects  |  find  Graph Evaluate  DEG  ...
/// ```
///
/// **The panels are owned by the bar, not by each button**, so a second door opens
/// on the FIRST click rather than needing one to dismiss the last. The entrance is
/// 90 ms, against Material's ~300.
///
/// Four rules, each learned the hard way:
///
///  * **The shapes never move.** Their positions *are* the muscle memory.
///  * **Every tooltip teaches the keyboard route**, so the palette is a way to
///    learn the syntax rather than a replacement for it.
///  * **The search speaks plain student** — "times", not the backslash name.
///  * **The LaTeX view is one item behind the ellipsis**, never on the bar.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../l10n/labels.dart' show listIn;
import '../math/evaluate.dart';
import '../math/math_inventory.dart';
import '../math/math_view.dart';
import '../theme/tokens.dart';
import 'keyboard_map.dart' show keysIn;
import 'shortcut_overlay.dart';

/// The shapes that stay on the bar, in this order, forever.
///
/// Chosen by what a year-10 to first-year student reaches for in an afternoon,
/// not by what is interesting. Everything else is one click further away.
/// FIVE, not eight. Once every kind of thing has its own named door the row
/// is 1385 px measured, which is wider than the 1280 px window the app opens
/// at — so the chips pay for the doors, and these are the five that survive a
/// "would a student reach for this today" test.
///
/// **The rule that makes these consistent with the doors beside them**, which
/// was reported as missing: *"we have some options (like fraction, square
/// root, and brackets) just there as buttons, then groups of buttons, where
/// most are labled by english words, and one is labeled by symbols, this
/// should be more consistent."*
///
/// > **The arrow is the tell.** A control carrying `arrow_drop_down` opens
/// > something; one without it inserts what it draws.
///
/// That is exactly true of every control on the row, the search door
/// included — a magnifying glass is not a word, and it has the arrow. What
/// the complaint was really about is that the arrow was not enough to go on
/// while one door's FACE was a pair of maths symbols: `∑ ∫` looked like a
/// chip that would insert a sigma, and was not one. With it renamed to
/// Calculus every labelled control says which kind it is twice over —
/// glyphs insert, words open — and the arrow settles the icon case.
///
/// Keeping both kinds is deliberate: these four are the ones worth never
/// putting behind a door.
const List<String> kMathQuickShapes = [
  'frac', 'power', 'sqrt', 'paren',
];

/// One door per KIND of thing, with the room the row actually has.
///
/// Round three collapsed eight category drop-downs into a single Symbols
/// panel, which fitted — and then had room to spare. The owner: *"We have more
/// space to play with in that bar than your using, so we can break symbols,
/// opperators, large opperators, functions, etc out into their own things."*
///
/// Right: one door marked "Symbols" is a filing cabinet, and a student looking
/// for ∑ has to know it is filed under symbols rather than under shapes. Doors
/// named after what is behind them are a shorter path than a search box for
/// anyone who can see the door. The search is still there for the rest.
///
/// Listed by ID rather than by category so a door can draw from several — the
/// large operators are STRUCTURES (they carry limit slots), and ≤ lives with
/// the other comparisons rather than with the arithmetic it is filed under.
/// A door of the maths bar. [label] is an id (`shapes`); [mathTitleIn] and
/// [mathDoorTipIn] say it in the reader's language.
typedef MathDoor = ({String label, List<String> ids});

/// The categories a door SWEEPS UP after its explicit list.
///
/// Without this, adding a symbol to the inventory put it behind no door at all
/// — reachable only by knowing to search for it. Measured after one batch of
/// additions: 44 of 230 items were unreachable by browsing. The explicit list
/// stays, because order is a judgement no rule can make; anything not named
/// there is appended, so a new symbol is browsable the moment it exists.
const Map<String, List<MathCat>> kMathDoorSweeps = {
  'shapes': [MathCat.structure],
  'operators': [MathCat.common],
  'compare': [MathCat.compare],
  'sets': [MathCat.sets],
};

/// Ordered so a student reading left to right meets things in the order they
/// meet them at school, and so the pairs that belong together sit together.
///
/// The audit found the first cut was ordered by how the inventory happened to
/// be typed: `determinant` with no `matrix` anywhere, `prime` three chips from
/// the derivative it belongs beside, `sin` eighteen chips from `sin⁻¹`, and
/// absolute value, piecewise and matrix in **no door at all** — reachable only
/// by searching for them.
///
/// **The order changed once more**, on the report that it was not logical:
///
/// ```
/// was:  Shapes  ∑∫  Operators  Compare  Greek  Sets  Functions  Subjects
/// now:  Shapes  Operators  Compare  Calculus  Greek  Sets  Functions  Subjects
/// ```
///
/// The big operators sat SECOND — the hardest door on the row, before plus
/// and minus. Reading left to right now goes: the shapes you build things
/// out of, the arithmetic you do to them, the relations you write between
/// them, then calculus, then the alphabet, then sets and logic, then named
/// functions, then one door per subject. That is the order the topics
/// arrive in, which is the only order a student has already learnt.
const List<MathDoor> kMathDoors = [
  (
    // stays-english: an id, worded by mathTitleIn
    label: 'shapes',
    ids: [
      // Scripts, together.
      'subscript', 'subsup',
      // Roots.
      'nthroot',
      // Brackets that grow — abs, floor and ceil are the same idea.
      'abs', 'floor', 'ceil',
      // Grids: the determinant now has its matrix beside it.
      'matrix', 'determinant', 'cases',
      // Counting.
      'binom',
      // Accents last: a decoration on something already written.
      'bar', 'hat', 'vec', 'dot', 'tilde',
      // Words inside maths — "if", "where" — belong with the other things you
      // put INTO an equation rather than on the row itself.
      'words',
    ],
  ),
  (
    // stays-english: an id, worded by mathTitleIn
    label: 'operators',
    ids: [
      // Arithmetic first — this is what the door is for.
      'pm', 'times', 'div', 'cdot',
      // Then the ones that hang off a number.
      'percent', 'degree', 'factorial',
      // Then the odds and ends.
      'infty', 'ldots', 'propto',
    ],
  ),
  (
    // stays-english: an id, worded by mathTitleIn
    label: 'compare',
    ids: [
      // Equality, then inequality in the order a textbook introduces it:
      // strict before "or equal", and never split across a row break.
      'eq', 'neq', 'approx', 'equiv', 'cong',
      'lt', 'gt', 'leq', 'geq', 'll', 'gg', 'sim',
      // Arrows, then the two that read as words.
      'to', 'gets', 'leftrightarrow', 'mapsto',
      'implies', 'impliedby', 'iff',
      'therefore', 'because',
    ],
  ),
  (
    // **Was `∑ ∫`** — the one door labelled with symbols while the other seven
    // were labelled with words. Reported: *"most are labled by english words,
    // and one is labeled by symbols, this should be more consistent."*
    //
    // Right, and the fix is not just a word: it is that the word made the
    // door's CONTENTS wrong. "Not Big, a door named after a size tells a
    // student nothing" was the reason for the symbols, and it was sound —
    // but the honest name for sums, integrals, limits and the derivative
    // forms is Calculus, and once it is named that, d/dx, ∂ and the prime
    // belong in it. They were filed under Shapes, so differentiating and
    // integrating meant two different doors. ∇ comes across from Operators
    // for the same reason.
    //
    // Ordered the way the topic is taught: differentiate, integrate, take a
    // limit, sum a series — each blank form followed by the filled-in ones
    // that save typing the same limits again.
    // stays-english: an id, worded by mathTitleIn
    label: 'calculus',
    ids: [
      'ddx', 'partial', 'prime', 'nabla',
      'int', 'intdx', 'iint', 'oint',
      'lim', 'limx0', 'limxinf',
      'sum', 'sumin', 'suminf',
      'prod', 'prodin',
    ],
  ),
  (
    // stays-english: an id, worded by mathTitleIn
    label: 'greek',
    ids: [],
  ),
  (
    // Set WORK, not set membership: the operators that combine sets used to
    // live under Operators, so doing any of it meant two doors.
    // stays-english: an id, worded by mathTitleIn
    label: 'sets',
    ids: [
      'in', 'notin', 'subset', 'subseteq', 'notsubset',
      'cup', 'cap', 'setminus', 'emptyset',
      'naturals', 'integers', 'rationals', 'reals', 'complex',
      'forall', 'exists', 'lnot', 'land', 'lor', 'oplus',
      'mid', 'nmid',
    ],
  ),
  (
    // stays-english: an id, worded by mathTitleIn
    label: 'functions',
    ids: [],
  ),
  (
    // Renamed from "More", which shared its name with the row's own ellipsis
    // menu and said nothing about what was behind it.
    // stays-english: an id, worded by mathTitleIn
    label: 'subjects',
    ids: [],
  ),
];

/// The label of the door that holds whatever did not fit on the row.
///
/// Shares its spelling with the trailing `...` fold's tooltip by accident
/// rather than by design — they are different controls, and this one is a
/// door like the ones beside it.
const String kMathFoldLabel = 'more';

/// A door's or a group's name in [l]'s words. Door labels and [MathCat]
/// names are ids; this is the one place they become words.
String mathTitleIn(L l, String id) => switch (id) {
      'shapes' => l.mathDoorShapes,
      'operators' => l.mathDoorOperators,
      'compare' => l.mathDoorCompare,
      'calculus' => l.mathDoorCalculus,
      'greek' => l.mathDoorGreek,
      'sets' => l.mathDoorSets,
      'setsAndLogic' => l.mathCatSets,
      'functions' => l.mathDoorFunctions,
      'subjects' => l.mathDoorSubjects,
      kMathFoldLabel => l.barMore,
      // MathCat names, for the groups inside a door.
      'structure' => l.mathCatBuild,
      'common' => l.mathCatCommon,
      'stats' => l.mathCatStats,
      'geometry' => l.mathCatGeometry,
      'science' => l.mathCatScience,
      _ => id,
    };

/// What a door holds, shown on hover.
String mathDoorTipIn(L l, String id) => switch (id) {
      'shapes' => l.mathTipShapes,
      'operators' => l.mathTipOperators,
      'compare' => l.mathTipCompare,
      'calculus' => l.mathTipCalculus,
      'greek' => l.mathTipGreek,
      'sets' => l.mathTipSets,
      'functions' => l.mathTipFunctions,
      'subjects' => l.mathTipSubjects,
      _ => '',
    };

/// Doors whose contents come from a whole category rather than a list.
const Map<String, List<MathCat>> kMathDoorCats = {
  'greek': [MathCat.greek],
  'functions': [MathCat.functions],
  'subjects': [MathCat.geometry, MathCat.stats, MathCat.science],
};

/// Every id named explicitly by SOME door, so a sweep can skip them.
final Set<String> _explicitlyPlaced = {
  for (final d in kMathDoors) ...d.ids,
  ...kMathQuickShapes,
};

/// What a door shows: its curated list first, then anything of its categories
/// that nobody placed by hand.
List<MathItem> mathDoorItems(MathDoor door) {
  final cats = kMathDoorCats[door.label];
  if (cats != null) {
    return [for (final c in cats) ...mathItemsIn(c)];
  }
  final out = <MathItem>[
    for (final id in door.ids)
      if (mathItemsById[id] case final i?) i
  ];
  for (final c in kMathDoorSweeps[door.label] ?? const <MathCat>[]) {
    for (final i in mathItemsIn(c)) {
      if (!_explicitlyPlaced.contains(i.id)) out.add(i);
    }
  }
  return out;
}


/// A door's contents, in the sections they should be read in.
///
/// Most doors are one list and get no heading — the owner's own judgement,
/// and it holds: a heading over the only group on screen is a label for
/// nothing. `More` is the exception, because it is three unrelated subjects
/// sharing a door, and a student looking for an angle should not have to scan
/// past the statistics to find it.
typedef MathGroup = ({String title, List<MathItem> items});

List<MathGroup> mathDoorGroups(MathDoor door) {
  final cats = kMathDoorCats[door.label];
  if (cats != null) {
    return [
      for (final c in cats)
        if (mathItemsIn(c).isNotEmpty)
          (title: c == MathCat.sets ? 'setsAndLogic' : c.name, items: mathItemsIn(c))
    ];
  }
  return [(title: door.label, items: mathDoorItems(door))];
}

/// One panel at a time, owned by the BAR rather than by each button.
///
/// Three things the owner asked for fall out of that ownership, and none of
/// them is reachable while every door runs its own `showMenu`:
///
///  * **Clicking a second door while one is open opens it straight away.**
///    A modal route's barrier swallows that first click, so it used to take
///    two — close, then open. The barrier here reports where it was pressed,
///    and if that was over another door, the bar opens it in the same gesture.
///  * **The animation is quick.** `showMenu` runs Material's ~300 ms route
///    transition; this is a 90 ms fade and a slight rise, which is the same
///    register as the toolbar's own tab switch.
///  * **The arrow is back.** It was cut for row width; see [_DoorButton].
class MathBar extends StatefulWidget {
  const MathBar({
    super.key,
    required this.onInsert,
    required this.latexMode,
    required this.onToggleLatex,
    this.latexAvailable = true,
    this.angleMode = AngleMode.degrees,
    this.onDrawGraph,
    this.onEvaluateAtValue,
    this.onToggleAngleMode,
    this.recentIds = const [],
  });

  final ValueChanged<MathItem> onInsert;
  final bool latexMode;
  final VoidCallback onToggleLatex;
  final bool latexAvailable;

  /// Degrees or radians, and the way to change it.
  final AngleMode angleMode;

  /// Draw this equation as a graph, or null when it cannot be.
  final VoidCallback? onDrawGraph;

  /// Plug a value into this equation, or null when it cannot be from here.
  final VoidCallback? onEvaluateAtValue;
  final VoidCallback? onToggleAngleMode;

  // The bar used to carry a live `= 42` readout with a button to put the
  // answer in. The owner: *"rather than having it appear up the top though
  // since that isnt intuitive, maybe we make it so that … when the person
  // puts an = sign and presses space afterwards it inserts the solution?"*
  // The answer now lands where the caret already is — see
  // `MathEditor.answerAfterEquals` — and this row says nothing about it.

  /// Symbols used lately, newest first. Shown at the top of the search panel,
  /// never inline on the row: a chip that changes identity under the pointer
  /// is worse than no shortcut at all.
  final List<String> recentIds;

  @override
  State<MathBar> createState() => _MathBarState();
}

/// How long a panel takes to appear. Short on purpose — a menu you are about
/// to read should not be animating while you read it.
const Duration kMathMenuFade = Duration(milliseconds: 90);

class _MathBarState extends State<MathBar> {
  /// One key per door, so the barrier can work out which door a click landed
  /// on without any of them knowing about each other.
  final Map<String, GlobalKey> _doorKeys = {};
  final _searchKey = GlobalKey();
  final _search = TextEditingController();

  /// One overlay for every panel, kept while the bar is up.
  ///
  /// **A door's panel is built once and kept.** Building one typesets every
  /// symbol in it, up to 147 for Greek, and that happened on every open, so
  /// a door was slow to open every time. Now a closed panel stays mounted
  /// offstage and opening it again only paints it. The search panel is the
  /// exception: it is light, and it should come up empty with the caret in it.
  OverlayEntry? _entry;
  String? _open;

  /// Where each panel that has been opened sits, measured when it opened.
  final Map<String, Rect> _placed = {};

  /// Each panel, built once (see [_entry]). Cleared when the theme or the
  /// language changes, which is all a door's panel depends on.
  final Map<String, Widget> _panels = {};

  /// Counts opens, so a kept panel fades in again each time it opens.
  int _opens = 0;
  final Map<String, int> _openedAt = {};

  /// The bar's own rectangle, cut out of the barrier (see [_HoleClipper]).
  Rect _bar = Rect.zero;

  GlobalKey _keyFor(String label) =>
      _doorKeys.putIfAbsent(label, () => GlobalKey());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _panels.clear();
    _entry?.markNeedsBuild();
  }

  @override
  void dispose() {
    _entry?.remove();
    _entry = null;
    _search.dispose();
    super.dispose();
  }

  void _close() {
    if (_open == null) return;
    _open = null;
    _entry?.markNeedsBuild();
    if (mounted) setState(() {});
  }

  Widget _panelFor(String label) {
    if (label == '__search') return _searchPanel();
    if (label == kMathFoldLabel) {
      // What is behind the fold depends on the window's width.
      final id = '$kMathFoldLabel:${_folded.map((d) => d.label).join(',')}';
      return _panels[id] ??= _groupsPanel(_foldedGroups());
    }
    return _panels[label] ??=
        _doorPanel(kMathDoors.firstWhere((d) => d.label == label));
  }

  Widget _overlay(BuildContext ctx) {
    final open = _open;
    return Stack(children: [
      // Opaque, so a click on the page does not also act on the page. The
      // bar is cut out of it: its doors open and close themselves.
      if (open != null)
        Positioned.fill(
          key: const ValueKey('__barrier'),
          child: ClipPath(
            clipper: _HoleClipper(_bar),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => _barrierPressed(),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      for (final e in _placed.entries)
        if (e.key != '__search' || e.key == open)
          Positioned(
            key: ValueKey(e.key),
            left: e.value.left,
            top: e.value.top,
            width: e.value.width,
            child: Offstage(
              offstage: e.key != open,
              child: TickerMode(
                enabled: e.key == open,
                child: _Fade(
                  play: _openedAt[e.key] ?? 0,
                  child: Material(
                    elevation: 8,
                    borderRadius: BorderRadius.circular(8),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: _panelFor(e.key),
                    ),
                  ),
                ),
              ),
            ),
          ),
    ]);
  }

  /// A press that landed outside the panel and outside the bar: close.
  ///
  /// The bar itself is a hole in the barrier (see [_HoleClipper]), so its own
  /// buttons take their own hover, pointer and click while a panel is open.
  /// Over the barrier they showed the plain arrow and no hover, which made the
  /// whole bar look dead whenever a door was open.
  void _barrierPressed() => _close();

  /// A press on the bar while a panel is open. A door, or the search, toggles
  /// itself on the tap that follows, so it is left alone; anything else on the
  /// bar (a quick shape, Graph, the angle switch) closes the panel first.
  void _barPressed(PointerDownEvent e) {
    if (_open == null) return;
    Rect? rectOf(GlobalKey k) {
      final box = k.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return null;
      return box.localToGlobal(Offset.zero) & box.size;
    }

    for (final k in [..._doorKeys.values, _searchKey]) {
      final r = rectOf(k);
      if (r != null && r.contains(e.position)) return;
    }
    _close();
  }

  void _toggle(String label) {
    if (_open == label) {
      _close();
      return;
    }
    _close();
    final key = label == '__search' ? _searchKey : _keyFor(label);
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null || !box.hasSize) return;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlay);
    final panelWidth = label == '__search' ? 336.0 : 320.0;
    // Never off the right-hand edge, and never behind the left one.
    final maxLeft = overlay.size.width - panelWidth - 8;
    final left = maxLeft <= 8 ? 8.0 : origin.dx.clamp(8.0, maxLeft);

    final barBox = context.findRenderObject() as RenderBox?;
    _bar = barBox == null || !barBox.hasSize
        ? Rect.zero
        : barBox.localToGlobal(Offset.zero, ancestor: overlay) & barBox.size;
    _placed[label] = Rect.fromLTWH(left.toDouble(),
        origin.dy + box.size.height + 2, panelWidth, 0);
    _openedAt[label] = ++_opens;
    _open = label;
    if (_entry == null) {
      _entry = OverlayEntry(builder: _overlay);
      Overlay.of(context).insert(_entry!);
    } else {
      _entry!.markNeedsBuild();
    }
    setState(() {});
  }

  void _pick(MathItem item) {
    _close();
    widget.onInsert(item);
  }

  /// Which doors are on the row, and which are behind [kMathFoldLabel], at a
  /// given width. Set during layout and read by the fold's panel.
  List<MathDoor> _folded = const [];

  /// A door's rendered width, measured rather than tabulated.
  ///
  /// Every door is the same widget with a different word in it — see
  /// [_DoorButton] — so its width is that word's width plus a constant, and
  /// `TextPainter` knows the word's width exactly. Taking the text scaler
  /// from the context matters: a student reading at 150% has wider words, and
  /// a table of constants measured at 100% would fold nothing while the row
  /// overflowed.
  double _doorWidth(BuildContext context, String label) {
    label = mathTitleIn(L.of(context), label);
    // right padding 3 + border 1 + left pad 6 + text + arrow 11 + pad 1 +
    // border 1.
    const chrome = 23.0;
    final tp = TextPainter(
      text: TextSpan(text: label, style: OnoteType.small),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    return tp.width + chrome;
  }

  /// **The doors, and a fold for whatever will not fit.**
  ///
  /// Round four gave every kind of thing its own named door, at the owner's
  /// request: *"We have more space to play with in that bar than your using,
  /// so we can break symbols, opperators, large opperators, functions, etc
  /// out into their own things."* That spent the row's spare width, and the
  /// guard test said as much in so many words — "the next thing that wants a
  /// place on it has to take something else off".
  ///
  /// Then two more things wanted a place: an Evaluate button that is the
  /// whole point of taking it out of the fold, and a door named Calculus
  /// where `∑ ∫` had been. Measured at 1415 px against a 1280 px window.
  ///
  /// Taking a door off again would undo the request above, so the row folds
  /// instead — the same answer the command bar's trailing cluster gives, for
  /// the same reported reason: *"it doesnt handle resizing well (menus should
  /// either compact as required or become sliding, again i believe the former
  /// is cleaner)."*
  ///
  /// Order is what makes a fold acceptable here. The doors are listed in the
  /// order a student meets the topics, so the ones that fold are the far
  /// ones — Subjects before Functions, Functions before Sets — and never
  /// Shapes. Nothing becomes unreachable: the fold's panel is the hidden
  /// doors' own contents, each under its own name, which the panel already
  /// knew how to draw because Greek and Subjects are built that way.
  Widget _doorStrip(OnoteSurfaces s) {
    return LayoutBuilder(builder: (context, cons) {
      final widths = [
        for (final d in kMathDoors) _doorWidth(context, d.label),
      ];
      final total = widths.fold<double>(0, (a, b) => a + b);
      var shown = kMathDoors.length;
      if (cons.maxWidth.isFinite && total > cons.maxWidth) {
        // Room for the fold's own button is reserved before anything is
        // placed, so the decision never has to be redone once making room
        // for the trigger has itself taken room.
        var used = _doorWidth(context, kMathFoldLabel);
        shown = 0;
        for (var i = 0; i < kMathDoors.length; i++) {
          if (used + widths[i] > cons.maxWidth) break;
          used += widths[i];
          shown++;
        }
      }
      final folded = kMathDoors.sublist(shown);
      // Read later by the barrier, which has no build to read it from.
      _folded = folded;
      // **Resizing can take the button a panel belongs to off the row.**
      // Widen until nothing folds and the fold's panel is left showing
      // nothing at all; narrow until the open door folds and its panel is
      // left anchored to a button that no longer exists. Either way the
      // panel has outlived the control that opened it, so it closes.
      //
      // Post-frame, because closing is a `setState` and this runs during
      // layout.
      final orphaned = _open != null &&
          _open != '__search' &&
          (_open == kMathFoldLabel
              ? folded.isEmpty
              : folded.any((d) => d.label == _open));
      if (orphaned) {
        final was = _open;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _open == was) _close();
        });
      }
      return Row(mainAxisSize: MainAxisSize.min, children: [
        for (final door in kMathDoors.take(shown))
          _DoorButton(
            key: _keyFor(door.label),
            label: mathTitleIn(L.of(context), door.label),
            tooltip: mathDoorTipIn(L.of(context), door.label),
            open: _open == door.label,
            surfaces: s,
            onTap: () => _toggle(door.label),
          ),
        if (folded.isNotEmpty)
          _DoorButton(
            key: _keyFor(kMathFoldLabel),
            label: mathTitleIn(L.of(context), kMathFoldLabel),
            tooltip: listIn(L.of(context),
                [for (final d in folded) mathTitleIn(L.of(context), d.label)]),
            open: _open == kMathFoldLabel,
            surfaces: s,
            onTap: () => _toggle(kMathFoldLabel),
          ),
      ]);
    });
  }

  /// The fold's panel: every hidden door's contents, under its own name.
  List<MathGroup> _foldedGroups() => [
        for (final d in _folded) (title: d.label, items: mathDoorItems(d)),
      ];

  Widget _doorPanel(MathDoor door) => _groupsPanel(mathDoorGroups(door));

  Widget _groupsPanel(List<MathGroup> groups) {
    final s = context.surfaces;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 340),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final g in groups) ...[
              // A heading only where a door holds more than one KIND of thing.
              // The owner doubted headings were needed and was mostly right —
              // most doors are one list and get none.
              if (groups.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 4, 2, 4),
                  child: Text(mathTitleIn(L.of(context), g.title),
                      style: OnoteType.small.copyWith(
                          color: s.textSecondary,
                          fontWeight: FontWeight.w600)),
                ),
              Wrap(
                spacing: 3,
                runSpacing: 3,
                children: [
                  for (final i in g.items)
                    MathChip(item: i, surfaces: s, onTap: _pick)
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _searchPanel() {
    final s = context.surfaces;
    return StatefulBuilder(builder: (ctx, setLocal) {
      final q = _search.text.trim();
      final hits = q.isEmpty ? const <MathItem>[] : searchMathItems(q, words: L.of(context));
      return SizedBox(
        height: 300,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 32,
              child: TextField(
                controller: _search,
                autofocus: true,
                style: OnoteType.small,
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon:
                      Icon(Icons.search, size: 15, color: s.textSecondary),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 26, minHeight: 20),
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  border: const OutlineInputBorder(),
                  hintText: L.of(context).mathSearchHint,
                  hintStyle: OnoteType.small.copyWith(color: s.textSecondary),
                ),
                onChanged: (_) => setLocal(() {}),
                onSubmitted: (_) {
                  if (hits.isNotEmpty) _pick(hits.first);
                },
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: SingleChildScrollView(
                child: q.isEmpty
                    ? _panelSection(
                        L.of(context).navRecent,
                        [
                          for (final id in widget.recentIds)
                            if (mathItemsById[id] case final i?) i
                        ],
                        s)
                    : hits.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              L.of(context).mathNoButton(
                                  L.of(context).barMore,
                                  L.of(context).mathWriteLatex),
                              style: OnoteType.small
                                  .copyWith(color: s.textSecondary),
                            ),
                          )
                        : _panelSection(
                            L.of(context).mathSearchFirst(
                                // stays-english: key name, swapped by keysIn
                                keysIn(L.of(context), 'Enter')),
                            hits,
                            s),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _panelSection(String title, List<MathItem> items, OnoteSurfaces s) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 4, 2, 4),
            child: Text(title,
                style: OnoteType.small.copyWith(
                    color: s.textSecondary, fontWeight: FontWeight.w600)),
          ),
          Wrap(
            spacing: 3,
            runSpacing: 3,
            children: [
              for (final i in items) MathChip(item: i, surfaces: s, onTap: _pick)
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;

    if (widget.latexMode) {
      return Listener(
          onPointerDown: _barPressed,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, right: 10),
          child: Text(
            L.of(context).mathWritingLatex,
            style: OnoteType.small.copyWith(color: s.textSecondary),
          ),
        ),
        ..._doButtons(
          l: L.of(context),
          onDrawGraph: widget.onDrawGraph,
          onEvaluateAtValue: widget.onEvaluateAtValue,
          surfaces: s,
        ),
        _AngleSwitch(
          mode: widget.angleMode,
          onToggle: widget.onToggleAngleMode,
          surfaces: s,
        ),
        _MoreMenu(
          latexMode: widget.latexMode,
          latexAvailable: widget.latexAvailable,
          onToggleLatex: widget.onToggleLatex,
          surfaces: s,
        ),
      ]));
    }

    return Listener(
        onPointerDown: _barPressed,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
      for (final id in kMathQuickShapes)
        if (mathItemsById[id] case final item?)
          MathChip(
              item: item, onTap: widget.onInsert, surfaces: s, dense: true),
      _Sep(surfaces: s),
      // **The doors compact; everything else is pinned.**
      //
      // `Flexible` is how the strip learns what room it has, and it learns it
      // EXACTLY: a `Row` lays its inflexible children out first and offers
      // the remainder to the flexible ones, so the strip is handed the width
      // left over by the chips, the commands and the fold's own button with
      // nothing measured by hand. `CompactingToolbar` has to be told each of
      // its controls' widths for want of this; a strip of one kind of control
      // in one slot does not.
      //
      // Which is also why the equation face no longer sits in a horizontal
      // `SingleChildScrollView`. That axis is unbounded on purpose — it is
      // what lets content wider than the window scroll — so a `LayoutBuilder`
      // inside one is offered infinity and folds nothing. Insert made the
      // same move for the same reason.
      Flexible(child: _doorStrip(s)),
      _Sep(surfaces: s),
      _DoorButton(
        key: _searchKey,
        icon: Icons.search,
        tooltip: L.of(context).mathFindSymbol,
        open: _open == '__search',
        surfaces: s,
        onTap: () => _toggle('__search'),
      ),
      ..._doButtons(
        l: L.of(context),
        onDrawGraph: widget.onDrawGraph,
        onEvaluateAtValue: widget.onEvaluateAtValue,
        surfaces: s,
      ),
      _AngleSwitch(
        mode: widget.angleMode,
        onToggle: widget.onToggleAngleMode,
        surfaces: s,
      ),
      _MoreMenu(
        latexMode: widget.latexMode,
        latexAvailable: widget.latexAvailable,
        onToggleLatex: widget.onToggleLatex,
        surfaces: s,
      ),
    ]));
  }
}

/// Everything except [hole]. A [ClipPath] hit-tests against its clip, so a
/// barrier clipped by this lets presses and the pointer through the hole.
class _HoleClipper extends CustomClipper<Path> {
  const _HoleClipper(this.hole);
  final Rect hole;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRect(hole);

  @override
  bool shouldReclip(_HoleClipper old) => old.hole != hole;
}

/// The panel's entrance: a quick fade and a 4 px rise, matching the register
/// the toolbar already uses for a tab switch.
class _Fade extends StatefulWidget {
  const _Fade({required this.play, required this.child});

  /// Changes each time the panel opens, which plays the entrance again.
  final int play;
  final Widget child;

  @override
  State<_Fade> createState() => _FadeState();
}

class _FadeState extends State<_Fade> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: kMathMenuFade)
    ..forward();

  @override
  void didUpdateWidget(_Fade old) {
    super.didUpdateWidget(old);
    if (old.play != widget.play) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve,
      child: AnimatedBuilder(
        animation: curve,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, 4 * (1 - curve.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// A door on the row.
///
/// **The arrow is back.** It was cut last round to save 120 px of row width,
/// and the owner asked for it: *"id like a little arrow on the menu buttons up
/// top when there is a drop down to make it clear they are a menu."* Right —
/// without it a door is indistinguishable from a button that inserts
/// something, which is what every chip beside it does. It is a 12 px caret
/// rather than the 15 px default, and the row was re-measured with it.
///
/// The button also shows when its own panel is open, so the row says where you
/// are rather than leaving the panel to float unattached.
class _DoorButton extends StatelessWidget {
  const _DoorButton({
    super.key,
    this.label,
    this.icon,
    required this.tooltip,
    required this.open,
    required this.surfaces,
    required this.onTap,
  });

  final String? label;
  final IconData? icon;
  final String tooltip;
  final bool open;
  final OnoteSurfaces surfaces;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final ink = open ? accent : surfaces.textPrimary;
    return Padding(
      padding: const EdgeInsets.only(right: 3),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(5),
          onTap: onTap,
          child: Container(
            height: OnoteSize.button,
            padding: EdgeInsets.only(left: label == null ? 5 : 6, right: 1),
            decoration: BoxDecoration(
              color: open ? accent.withValues(alpha: 0.10) : null,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: open ? accent : surfaces.border),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) Icon(icon, size: OnoteIcon.sm, color: ink),
              if (label != null)
                Text(label!, style: OnoteType.small.copyWith(color: ink)),
              Icon(Icons.arrow_drop_down, size: 11, color: ink),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Sep extends StatelessWidget {
  const _Sep({required this.surfaces});
  final OnoteSurfaces surfaces;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          height: 20,
          child: VerticalDivider(width: 1, color: surfaces.border),
        ),
      );
}

/// Degrees or radians, in one click.
///
/// The owner: *"Please also add a way to easily switch between degrees and
/// radians."* It sits where the answer readout used to, which is the only
/// spare width on a row measured at 1144.75 px against a 1150 px guard — and
/// it is a better tenant, because it is a SETTING (rare, deliberate) rather
/// than a readout (constant, and better placed at the caret).
///
/// The label says the mode you are IN, not the one you would switch to. A
/// button labelled with its own opposite is a coin-flip every time.
/// **Draw this equation as a graph, beside it.**
///
/// On the row rather than behind the `...` fold. It was in the fold because
/// it cost the row no width there, and the owner, on using it: *"i dont love
/// the location of the 'graph this' button, isnt super intuitive. Could we
/// maybe break this out into its own button?"* A command that MAKES something
/// is not an advanced setting, and nobody opens a fold to find out what is in
/// it.
///
/// Always enabled. `drawGraph` is a closure rather than a flag precisely
/// because `setActiveMath` is called from the editor's own build and does not
/// notify — any emptiness captured here would be one keystroke stale — so the
/// question "is there anything to graph" is asked when the button is pressed,
/// and answered there.
/// **The two things you can DO with the equation you have written**, in the
/// same shape, beside each other.
///
/// Graph was a labelled button on the row and Evaluate was the second item of
/// the `⋯` menu, which is an odd pair of homes for two halves of one idea.
/// The owner, on the one in the menu: *"this is super helpful and i like it
/// ... although its rather buried away at the moment, this isnt ideal because
/// those who would want it probably wont just stumble across it"*, and again:
/// *"We are also hiding this option in a menu, making it hard to find,
/// anoying to get to, and basically impossible to just stumble across, which
/// is how most people learn about these features."*
///
/// Stumbling across it is the whole requirement, and nothing that lives
/// behind an ellipsis is ever stumbled across.
///
/// Always enabled. The callback is a closure rather than a flag precisely
/// because `setActiveMath` is called from the editor's own build and does not
/// notify — any emptiness captured here would be one keystroke stale — so the
/// question "is there anything to graph" is asked when the button is pressed,
/// and answered there.
class _DoButton extends StatelessWidget {
  const _DoButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    required this.surfaces,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback? onTap;
  final OnoteSurfaces surfaces;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 3),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            height: OnoteSize.button,
            child: InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              borderRadius: BorderRadius.circular(5),
              onTap: onTap,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: surfaces.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon,
                          size: OnoteIcon.sm, color: surfaces.textPrimary),
                      const SizedBox(width: 4),
                      Text(label,
                          style: OnoteType.small.copyWith(
                            fontWeight: FontWeight.w600,
                            color: surfaces.textPrimary,
                          )),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Graph and Evaluate, together, in the order a student meets them.
List<Widget> _doButtons({
  required L l,
  required VoidCallback? onDrawGraph,
  required VoidCallback? onEvaluateAtValue,
  required OnoteSurfaces surfaces,
}) =>
    [
      _DoButton(
        icon: Icons.show_chart,
        label: l.mathGraph,
        tooltip: l.mathGraphTip,
        onTap: onDrawGraph,
        surfaces: surfaces,
      ),
      _DoButton(
        icon: Icons.calculate_outlined,
        // Not "Evaluate at a value…" — the menu's wording, three words long
        // because a menu row has the room and an ellipsis to spend. The
        // tooltip says the rest.
        label: l.mathEvaluate,
        tooltip: l.mathEvaluateTip,
        onTap: onEvaluateAtValue,
        surfaces: surfaces,
      ),
    ];

class _AngleSwitch extends StatelessWidget {
  const _AngleSwitch({
    required this.mode,
    required this.onToggle,
    required this.surfaces,
  });

  final AngleMode mode;
  final VoidCallback? onToggle;
  final OnoteSurfaces surfaces;

  @override
  Widget build(BuildContext context) {
    final deg = mode == AngleMode.degrees;
    return Padding(
      padding: const EdgeInsets.only(right: 3),
      child: Tooltip(
        message: deg ? L.of(context).mathDegrees : L.of(context).mathRadians,
        child: SizedBox(
          height: OnoteSize.button,
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            borderRadius: BorderRadius.circular(5),
            onTap: onToggle,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: surfaces.border),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text(
                    // stays-english: the calculator's own marks
                    deg ? 'DEG' : 'RAD',
                    style: OnoteType.small.copyWith(
                      fontWeight: FontWeight.w600,
                      color: surfaces.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The Advanced fold, and the things that belong beside it. One `⋯`, so the
/// row is not carrying a word-labelled button a student will never press.
class _MoreMenu extends StatelessWidget {
  const _MoreMenu({
    required this.latexMode,
    required this.latexAvailable,
    required this.onToggleLatex,
    required this.surfaces,
  });

  final bool latexMode;
  final bool latexAvailable;
  final VoidCallback onToggleLatex;
  final OnoteSurfaces surfaces;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        tooltip: L.of(context).barMore,
        position: PopupMenuPosition.under,
        icon: Icon(Icons.more_horiz, size: OnoteIcon.sm, color: surfaces.textPrimary),
        onSelected: (v) {
          if (v == 'latex') onToggleLatex();
          if (v == 'help') showShortcutOverlay(context);
        },
        itemBuilder: (_) => [
          PopupMenuItem<String>(
            value: 'latex',
            enabled: latexAvailable,
            child: Text(latexMode
                ? L.of(context).mathBackToButtons
                : L.of(context).mathWriteLatex),
          ),
          // Evaluate used to be here, as the second row. It is a button on the
          // row now — see [_DoButton] — because a thing nobody stumbles across
          // may as well not exist.
          // **With the backslashes.** This line used to read "type sqrt, sum,
          // theta", and typing `sqrt` and a space gives you the four letters:
          // the build-up requires the leading `\`, deliberately, so that
          // `alpha`, `in`, `div` and `deg` stay the ordinary words they are.
          // The one place in the app that taught its own signature feature
          // taught it wrong, greyed out, which reads as "this is broken".
          PopupMenuItem<String>(
            value: 'help',
            // stays-english: key name, swapped by keysIn
            child: Text(L.of(context).mathTips(keysIn(L.of(context), 'Space'))),
          ),
        ],
      );
}


/// **One offer, drawn at a size you can actually read.**
///
/// Reported: *"The boxes to select maths stuff is quite small, particularly an
/// issue for large operators. I dont know if it would be better to boost the
/// size of all the items or just the large operators, but worth finding a
/// solution."*
///
/// Both, as it turns out, because the measurement says they are one problem.
/// Every chip was a fixed 34×32 box with a `FittedBox(scaleDown)` inside it,
/// and **27 of the 231 previews do not fit that box** at the 12px they were
/// drawn at — so they were silently shrunk, by as much as a third. The
/// tallest is `\sum` at 37.3px, because its limits stack above and below; the
/// widest is `\gcd(a,b)` at 98.2px.
///
/// A uniform cell cannot serve both: 98px wide for every symbol is absurd,
/// and 34px crushes a summation. So the cell is **uniform in height and
/// follows its content in width**, between a floor and a ceiling. A `π` is a
/// square; a prefilled sum is wider; `\gcd` is wider still. `FittedBox` only
/// starts scaling past the ceiling, which is what keeps the one or two
/// genuinely enormous templates from setting the width of the whole panel.
///
/// No measuring pass is needed for that, which is the nice part:
/// `ConstrainedBox` with a min and a max, around a `FittedBox` that
/// shrink-wraps its child, gives `clamp(natural, min, max)` by itself.
class MathChip extends StatelessWidget {
  const MathChip({
    super.key,
    required this.item,
    required this.onTap,
    required this.surfaces,
    this.dense = false,
  });

  /// The old fixed cell, kept for the four quick shapes that sit on the
  /// command row itself. That row is 44px tall and a picker-sized chip would
  /// fill it edge to edge; its four previews are also the four simplest in
  /// the table. The complaint was about the pickers, where the large
  /// operators live.
  final bool dense;

  /// The dense cell's width, and the floor for a roomy one.
  static const double size = 34;

  /// A roomy cell: tall enough for `\sum`'s stacked limits at [previewFont]
  /// without any scaling, and never narrower than it is tall.
  static const double roomyHeight = 44;
  static const double roomyMinWidth = 40;

  /// The ceiling. `\gcd(a,b)` measures 106px at [previewFont]; past this the
  /// `FittedBox` takes over, which costs a couple of per cent on two rows
  /// rather than making every panel as wide as its worst case.
  static const double roomyMaxWidth = 104;

  /// 13, not 12. The boxes being small was half the report and the glyphs
  /// inside them were the other half.
  static const double previewFont = 13;

  final MathItem item;
  final ValueChanged<MathItem> onTap;
  final OnoteSurfaces surfaces;

  @override
  Widget build(BuildContext context) {
    final preview = item.preview;
    // The tooltip is a teaching surface: what a student would call it, then
    // the keyboard route. Every press is a chance to make the next one
    // unnecessary.
    // `name (REPLACE_BX)`, not `name — type REPLACE_BX`: the owner's call, and the
    // shorter form reads as one label instead of a sentence with an
    // instruction buried in it.
    final name = mathItemNameIn(L.of(context), item);
    final tip = item.typeIt == null ? name : '$name (${item.typeIt})';

    return Padding(
      padding: const EdgeInsets.only(right: 3),
      child: Tooltip(
        message: tip,
        waitDuration: const Duration(milliseconds: 350),
        child: ConstrainedBox(
          constraints: dense
              ? const BoxConstraints.tightFor(
                  width: size, height: OnoteSize.button)
              : const BoxConstraints(
                  minWidth: roomyMinWidth,
                  maxWidth: roomyMaxWidth,
                  minHeight: roomyHeight,
                  maxHeight: roomyHeight,
                ),
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            borderRadius: BorderRadius.circular(5),
            onTap: () => onTap(item),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: surfaces.border),
              ),
              child: Padding(
                // Room for the glyph to not touch its own border, which at
                // the old size there was none of.
                padding: EdgeInsets.symmetric(
                    horizontal: dense ? 1 : 5, vertical: dense ? 0 : 2),
                child: Center(
                  // **`widthFactor`, or nothing shrink-wraps.** An `Align`
                  // given loose constraints expands to the largest it is
                  // allowed, so without this every chip came out at the
                  // ceiling — 240 of 240 — and "width follows the content"
                  // was a comment describing nothing. With it the Align
                  // takes its child's width, and the min/max still apply
                  // because `Align` constrains the result.
                  widthFactor: dense ? null : 1,
                  child: preview != null
                      ? IgnorePointer(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: OnoteMath(
                              preview,
                              compact: true,
                              textStyle: TextStyle(
                                  fontSize: dense ? 12 : previewFont,
                                  color: surfaces.textPrimary),
                            ),
                          ),
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.label ?? mathItemNameIn(L.of(context), item),
                            maxLines: 1,
                            style: TextStyle(
                                fontSize: dense ? 14 : 17,
                                color: surfaces.textPrimary),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
