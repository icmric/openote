/// **The command row's two faces** — the band of chrome that belongs to what you
/// are touching.
///
/// > The tab row belongs to the student. The command row belongs to the tab they
/// > chose — and lends itself to an equation while they are writing one.
///
/// That is the whole design, and it exists because moving somebody to a new tab
/// when they start an equation, without them asking, is jarring. The equation
/// palette borrows the command row and leaves their tab where it was.
///
/// **The invariant is that the chrome does not change height.** It is 32 + 44 px in
/// every state, so the canvas never moves under the pointer. These controls spent a
/// release on a third permanent strip to achieve that; the strip went and the
/// invariant did not, because it was never "there are three strips".
///
/// ## Hard rules for anything added here
///
///  * **No `Spacer`, `Expanded` or `Flexible` children.** A flex child under
///    the unbounded constraint a horizontal scroll view offers is a hard
///    layout assertion — it is what once killed the entire Draw row. Push
///    things apart with a `SizedBox`.
///  * **Nothing may reach through `FocusManager`.** Every control here acts on
///    something the student is in the middle of writing; taking the caret
///    away to run a command is the bug this release opened with.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../math/active_math.dart';
import '../math/evaluate.dart';
import '../model/page_stats.dart';
import '../l10n/l10n.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'click_cursor.dart';
import 'icon_tap.dart';
import 'math_bar.dart';

/// The palette, while an equation is being written.
///
/// **The parity rule, made mechanical.** This takes an [ActiveMathEditor] and
/// primitives — no `AppState`, no `Block`, no `BlockType`, no block id, no
/// placement. A standalone equation and one inside a sentence therefore
/// produce the same row in the same pixels, because nothing here is given
/// anything it could tell them apart with. The owner: *"A regular user is not
/// going to think a standalone maths box is any different to one in a text
/// box, so they must have exact feature and behaviour parrody."*
///
/// Keeping that a compile error rather than a review catch is the point;
/// `EquationPlacement` exists two files away, and discipline is what wore out
/// last time.
class EquationFace extends StatelessWidget {
  const EquationFace({
    super.key,
    required this.math,
    required this.angleMode,
    required this.onToggleAngleMode,
    this.onDrawGraph,
    this.onEvaluateAtValue,
    this.recentIds = const [],
  });

  final ActiveMathEditor math;

  /// Draw this equation, or null when it cannot be drawn from here.
  final VoidCallback? onDrawGraph;

  /// Plug a value into this equation, or null when it cannot be from here.
  final VoidCallback? onEvaluateAtValue;
  final AngleMode angleMode;
  final VoidCallback onToggleAngleMode;
  final List<String> recentIds;

  @override
  Widget build(BuildContext context) => MathBar(
        onInsert: math.insert,
        onDrawGraph: onDrawGraph,
        onEvaluateAtValue: onEvaluateAtValue,
        latexMode: math.latexMode,
        latexAvailable: math.latexAvailable,
        onToggleLatex: math.toggleLatex,
        angleMode: angleMode,
        onToggleAngleMode: onToggleAngleMode,
        recentIds: recentIds,
      );
}

/// The page's own controls: ruling, sheet or canvas, paper, snap and zoom.
///
/// These were the View tab, then the page half of the object row, and are now
/// the Page tab — which is where somebody looking for "how do I make this page
/// ruled" would have looked first each time. The trip back is not an
/// admission that the band was wrong: the band existed to keep the chrome one
/// height, and it still is one height.
class PageFace extends StatelessWidget {
  const PageFace({super.key, required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = L.of(context);
    Widget bg(String v, IconData icon, String tip) => IconButton(
          icon: Icon(icon, size: OnoteIcon.md),
          tooltip: tip,
          isSelected: app.pageProps.background == v,
          visualDensity: VisualDensity.compact,
          color: app.pageProps.background == v ? scheme.primary : null,
          onPressed: () => app.setBackground(v),
        );
    final paged = app.pageProps.isPaged;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      // The same four names the phone's Page sheet uses.
      bg('blank', Icons.crop_din, l.pageSheetBlank),
      bg('grid', Icons.grid_4x4, l.pageSheetGrid),
      bg('dotted', Icons.apps, l.pageSheetDots),
      bg('ruled', Icons.notes, l.pageSheetRuled),
      const _Sep(),
      // Canvas or paper. Per page, not per notebook: one notebook holds the
      // lecture you scribble on and the essay you hand in, and making you
      // choose once for both is why people keep two apps.
      IconButton(
        icon: Icon(paged ? Icons.description : Icons.dashboard_customize,
            size: OnoteIcon.md),
        // What pressing does. The paper button beside it shows the size.
        tooltip:
            paged ? l.objectRowSwitchToCanvas : l.objectRowSwitchToPages,
        isSelected: paged,
        visualDensity: VisualDensity.compact,
        color: paged ? scheme.primary : null,
        onPressed: () => app.setPageLayout(paged ? 'canvas' : 'paged'),
      ),
      // At the END of its group, so its arrival displaces nothing.
      if (paged)
        PopupMenuButton<String>(
          tooltip: l.objectRowPaperSize,
          icon: const Icon(Icons.aspect_ratio, size: OnoteIcon.md),
          onSelected: (v) => v == '_rotate'
              ? app.setPageLayout('paged', landscape: !app.pageProps.landscape)
              : app.setPageLayout('paged', paper: v),
          itemBuilder: (_) => [
            for (final p in PaperSize.all)
              CheckedPopupMenuItem(
                value: p.name,
                checked: app.pageProps.paperSize == p.name,
                child: Text(p.name),
              ),
            const PopupMenuDivider(),
            CheckedPopupMenuItem(
              value: '_rotate',
              checked: app.pageProps.landscape,
              child: Text(l.objectRowLandscape),
            ),
          ],
        ),
      const _Sep(),
      IconButton(
        icon: Icon(app.snapToGrid ? Icons.grid_goldenratio : Icons.grid_off,
            size: OnoteIcon.md),
        tooltip: app.snapToGrid ? l.objectRowSnapOn : l.objectRowSnapOff,
        isSelected: app.snapToGrid,
        visualDensity: VisualDensity.compact,
        color: app.snapToGrid ? scheme.primary : null,
        onPressed: app.toggleSnap,
      ),
      const _Sep(),
      // Zoom: a minus and a plus need no bubble to say what they do (the
      // words are for a screen reader). The percentage and Fit do: nothing on
      // screen says that the number resets the zoom, or what the icon fits.
      IconTap(
        icon: Icons.remove,
        label: l.objectRowZoomOut,
        size: OnoteIcon.md,
        width: 32,
        height: 32,
        onPressed: () => app.canvas.setZoom(app.canvas.scale / 1.2),
      ),
      // The percentage is a button too (it goes back to 100% and the top of the
      // page), and it reads as one by being the number the two beside it change.
      AnimatedBuilder(
        animation: app.canvas,
        builder: (context, _) => Tooltip(
          message: l.objectRowZoomReset,
          excludeFromSemantics: true,
          child: Semantics(
            label: l.objectRowZoomReset,
            button: true,
            excludeSemantics: true,
            child: TextButton(
              onPressed: app.canvas.reset,
              child: Text(
                  l.objectRowZoomPercent((app.canvas.scale * 100).round()),
                  style: OnoteType.small),
            ),
          ),
        ),
      ),
      IconTap(
        icon: Icons.add,
        label: l.objectRowZoomIn,
        size: OnoteIcon.md,
        width: 32,
        height: 32,
        onPressed: () => app.canvas.setZoom(app.canvas.scale * 1.2),
      ),
      Tooltip(
        message: l.objectRowZoomFit,
        excludeFromSemantics: true,
        child: IconTap(
          icon: Icons.fit_screen_outlined,
          label: l.objectRowZoomFit,
          size: OnoteIcon.md,
          width: 32,
          height: 32,
          onPressed: () => app.canvas.fitTo(app.contentBounds().inflate(24)),
        ),
      ),
      const SizedBox(width: 4),
    ]);
  }
}

/// **How much have I written?**
///
/// PLANNING: *"Word counter, char count, estimated reading time."* Every
/// essay has a word limit on it, and until now the only way to find out was
/// to export the page and paste it somewhere else.
///
/// **In the tab row, not on the Page tab.** The owner: *"move the word count
/// to the bar next to all the other options up top, i think that makes the
/// most sense for placement."* It is the one thing here that is not a
/// setting — you do not change it, you read it — and a number you check
/// twenty times an hour has no business behind a tab. Characters and reading
/// time stay one click behind it, because those are not.
class WordCount extends StatefulWidget {
  const WordCount(
      {super.key, required this.app, this.width, this.compact = false});

  /// Shorter, for the status bar's 24-point row.
  final bool compact;

  final AppState app;

  /// **Fixed width, when it sits in the tab row.**
  ///
  /// `CompactingToolbar` decides what folds from each control's DECLARED
  /// width, so a control that renders wider than it declared overflows the
  /// row it is in — and this one's width follows the number in it, which
  /// grows as the page does. Constrained here so the declared width is the
  /// truth. Null anywhere else, where it takes the room it needs.
  final double? width;

  @override
  State<WordCount> createState() => _WordCountState();
}

class _WordCountState extends State<WordCount> {
  /// **Stateful only for this.** Counting the whole page from scratch is 68 ms
  /// on a page of eight hundred blocks — four dropped frames — and this row
  /// rebuilds on every keystroke. The cache re-counts only the block that
  /// changed; the rest are string comparisons. Measured after: 0.2 ms.
  final _cache = PageStatsCache();

  // **Listens for itself.** The row around it is built once and reused until
  // something it shows actually changes (`memo.dart`) — and the word count is
  // the one thing in that row which changes with every character. So it
  // subscribes on its own account rather than being carried along by a
  // rebuild of everything else.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.app,
        builder: (context, _) => _build(context),
      );

  Widget _build(BuildContext context) {
    final app = widget.app;
    final s = context.surfaces;
    final l = L.of(context);
    final stats = _cache.of(app.blocks);
    return Tooltip(
      message: l.objectRowWordCount,
      child: PopupMenuButton<void>(
        position: PopupMenuPosition.under,
        tooltip: '',
        // Wide enough for the longest label and the longest number a page
        // will realistically carry, so the four rows line up as a column of
        // figures rather than four ragged pairs.
        constraints: const BoxConstraints(minWidth: 224, maxWidth: 260),
        itemBuilder: (_) => [
          PopupMenuItem<void>(
            enabled: false,
            height: 34,
            child: _row(l.objectRowWords, _n(stats.words)),
          ),
          PopupMenuItem<void>(
            enabled: false,
            height: 34,
            child: _row(l.objectRowCharacters, _n(stats.characters)),
          ),
          PopupMenuItem<void>(
            enabled: false,
            height: 34,
            child: _row(
                l.objectRowCharactersNoSpaces, _n(stats.charactersNoSpaces)),
          ),
          const PopupMenuDivider(),
          PopupMenuItem<void>(
            enabled: false,
            height: 34,
            // Rounded UP and never zero: "0 min" reads as a failure, and
            // anything written at all takes a moment to read.
            child: _row(
                l.objectRowReadingTime,
                stats.words == 0
                    ? '—'
                    : l.objectRowMinutes(stats.readingMinutes)),
          ),
        ],
        child: ClickCursor(
          child: Padding(
            padding: EdgeInsets.symmetric(
                horizontal: 8, vertical: widget.compact ? 2 : 6),
            child: SizedBox(
              width: widget.width == null ? null : widget.width! - 16,
              child: Text(
                // Through a plural message, not an `== 1` in Dart: "1 words" is
                // the sort of thing that makes a student trust nothing else the
                // app tells them, and every language draws that line somewhere
                // different — several have a form for two, and for a few.
                l.objectRowWordTally(stats.words, _n(stats.words)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: OnoteType.small.copyWith(color: s.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _row(String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(label,
                style: OnoteType.small, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 16),
          Text(value,
              style: OnoteType.small.copyWith(fontWeight: FontWeight.w600)),
        ],
      );

  /// Thousands separated, because 12480 and 1248 are one glance apart and a
  /// word limit is exactly the number you are squinting at — and separated
  /// the reader's way (12.480 in German, 12 480 in French).
  String _n(int v) =>
      NumberFormat.decimalPattern(L.of(context).localeName).format(v);
}

class _Sep extends StatelessWidget {
  const _Sep();
  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 20,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        color: context.surfaces.border,
      );
}
