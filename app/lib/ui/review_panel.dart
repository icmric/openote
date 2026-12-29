/// **Review writing**: the panel, the sheet it becomes on a narrow window, and
/// the entry in the status bar.
///
/// One list, three kinds of mistake. Each kind has its own **Fix all**; every
/// item has a tick (accept) and a cross (ignore); the item the page is on is
/// opened to show why and what else it could be. When the page would keep at
/// least [kPanelMinCanvas] beside it, it is a side panel, resizable by its left
/// edge; when it would not, the same content rises from the status bar as a
/// sheet instead, so the page keeps its full width. Every panel does the same
/// (see `SidePanel`); this was the first. See
/// `spell/writing_review.dart` for what is checked and how a fix is written.
library;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';

import '../core/onote_text.dart';
import '../l10n/l10n.dart';
import '../spell/review_marks.dart';
import '../spell/writing_review.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'side_panel.dart';
import 'toast.dart';

export '../spell/review_marks.dart' show reviewColor;

String _categoryName(L l, ReviewCategory c) => switch (c) {
      ReviewCategory.spelling => l.reviewSpelling,
      ReviewCategory.grammar => l.reviewGrammar,
      ReviewCategory.punctuation => l.reviewPunctuation,
    };

String _dialectName(L l, EnglishDialect? d) => switch (d) {
      EnglishDialect.australian => l.settingsEnglishAU,
      EnglishDialect.british => l.settingsEnglishGB,
      EnglishDialect.american => l.settingsEnglishUS,
      EnglishDialect.canadian => l.settingsEnglishCA,
      EnglishDialect.indian => l.settingsEnglishIN,
      null => '',
    };

// ── The status bar entry ─────────────────────────────────────────────────────

/// Review writing's place at the right of the status bar. **Always the same
/// size and always there while writing English**, so nothing around it moves:
/// the spell-check icon, and in its small fixed slot one of three things, a
/// turning ring while the page is being looked at, a tick when nothing needs
/// attention, or the number of suggestions. No words, so it reads the same in
/// every language; the words are for a screen reader.
class ReviewChip extends StatelessWidget {
  const ReviewChip({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final review = app.review;
    return ListenableBuilder(
      listenable: review,
      builder: (context, _) {
        final l = L.of(context);
        final checked = review.checked;
        final n = review.count;
        final scheme = Theme.of(context).colorScheme;
        final open = app.isPanelOpen(SidePanelKind.review);
        final clear = checked && n == 0;
        // **Green when there is nothing to fix, orange when there are
        // suggestions** (owner, 25 Nov), and the mark in the slot changes too
        // (a tick, or a dot), so colour is never the only sign. No number: a
        // count on a button is clutter (owner, 25 Nov); the panel has it.
        const warn = OnoteColors.brass500;
        final fg = open
            ? scheme.onPrimary
            : clear
                ? context.surfaces.success
                : checked
                    ? warn
                    : context.surfaces.textSecondary;
        final Widget slot = !checked
            ? _WorkingRing(key: const ValueKey('review-working'), color: fg)
            : clear
                ? Icon(Icons.check,
                    key: const ValueKey('review-clear'),
                    size: OnoteIcon.mark,
                    color: fg)
                : Icon(Icons.circle,
                    key: const ValueKey('review-suggestions'),
                    size: 8,
                    color: fg);
        // No tooltip: an icon and a number need no bubble. The words are here
        // for a screen reader only.
        return Semantics(
          label: !checked
              ? l.reviewChecking
              : clear
                  ? l.reviewAllClear
                  : l.reviewChip(n),
          button: true,
          excludeSemantics: true,
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            borderRadius: OnoteRadius.lgAll,
            onTap: app.toggleReview,
            child: Container(
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: open
                    ? scheme.primary
                    : checked && !clear
                        ? warn.withValues(alpha: .14)
                        : null,
                // An outline even when nothing needs attention, so it reads
                // as a button and is not missed at the end of the bar.
                border: Border.all(
                    color: open
                        ? scheme.primary
                        : clear
                            ? context.surfaces.success.withValues(alpha: .6)
                            : checked
                                ? warn.withValues(alpha: .6)
                                : scheme.primary.withValues(alpha: .5)),
                borderRadius: BorderRadius.circular(OnoteRadius.full),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.spellcheck, size: OnoteIcon.sm, color: fg),
                const SizedBox(width: 5),
                // The slot keeps the chip one size whichever it holds (a count
                // of two digits is the only thing that makes it a little wider).
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 14),
                  child: Center(widthFactor: 1, child: slot),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

/// A small ring that turns while the page is being looked at. It stops turning
/// after about half a minute and stays as a still ring: a check that takes that
/// long has something wrong with it, and a spinner that never ends is its own
/// alarm.
class _WorkingRing extends StatefulWidget {
  const _WorkingRing({super.key, required this.color});
  final Color color;

  @override
  State<_WorkingRing> createState() => _WorkingRingState();
}

class _WorkingRingState extends State<_WorkingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  int _turns = 0;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((st) {
      if (st == AnimationStatus.completed && mounted && ++_turns < 35) {
        _c.forward(from: 0);
      }
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 11,
        height: 11,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
              painter: _RingPainter(widget.color, _c.value * 6.2832)),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color, this.turn);
  final Color color;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r.deflate(1), 0, 6.2832, false,
        paint..color = color.withValues(alpha: .25));
    canvas.drawArc(r.deflate(1), turn, 1.7, false, paint..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.turn != turn || old.color != color;
}

// ── The panel ────────────────────────────────────────────────────────────────

/// Beside the page or as a sheet along the bottom, as the shell places it (see
/// `PanelPlacement`). As a sheet its rows are touch-sized and the three kinds
/// of mistake are tabs.
class ReviewPanel extends StatelessWidget {
  const ReviewPanel({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) => SidePanel(
        title: L.of(context).reviewTitle,
        icon: Icons.spellcheck,
        onClose: app.closePanel,
        child: ReviewBody(app: app, narrow: SidePanel.isSheet(context)),
      );
}

// ── The content, shared ──────────────────────────────────────────────────────

/// Below this width the kinds stack (or are tabs, on a touch sheet); from it
/// they are side by side. A variable only so a test can show the tabs.
@visibleForTesting
class ReviewBodyColumns {
  static double from = 540.0;
}

class ReviewBody extends StatefulWidget {
  const ReviewBody({super.key, required this.app, required this.narrow});
  final AppState app;
  final bool narrow;

  @override
  State<ReviewBody> createState() => _ReviewBodyState();
}

class _ReviewBodyState extends State<ReviewBody> {
  AppState get app => widget.app;
  WritingReview get review => app.review;
  ReviewCategory _tab = ReviewCategory.spelling;
  final FocusNode _focus = FocusNode(debugLabel: 'review-writing');

  @override
  void initState() {
    super.initState();
    // Opened on purpose, so the keys (arrows, Enter, Delete, Esc) are the
    // panel's from the first moment, whatever had them before.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.escape) {
      app.closePanel(SidePanelKind.review);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowDown) {
      review.step(1);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowUp) {
      review.step(-1);
      return KeyEventResult.handled;
    }
    final cur = review.current;
    if (cur == null) return KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      if (cur.canFix) review.accept(cur);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.delete || k == LogicalKeyboardKey.backspace) {
      review.ignore(cur);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _fixAll(ReviewCategory c) {
    final l = L.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final n = review.fixAll(c);
    if (n == 0) return;
    messenger.hideCurrentSnackBar();
    messenger.showToast(SnackBar(
      content: Text(switch (c) {
        ReviewCategory.spelling => l.reviewFixedSpelling(n),
        ReviewCategory.grammar => l.reviewFixedGrammar(n),
        ReviewCategory.punctuation => l.reviewFixedPunctuation(n),
      }),
      // One undo takes the whole batch back.
      action: SnackBarAction(label: l.navUndo, onPressed: app.undo),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    return Focus(
      focusNode: _focus,
      onKeyEvent: _key,
      child: LayoutBuilder(
          builder: (context, box) => ListenableBuilder(
                listenable: review,
                builder: (context, _) {
                  final items = review.items;
                  final byCat = {
                    for (final c in ReviewCategory.values) c: review.itemsOf(c)
                  };
                  // A tab that has emptied gives way to one that has not.
                  if (byCat[_tab]!.isEmpty) {
                    final next = ReviewCategory.values
                        .where((c) => byCat[c]!.isNotEmpty);
                    if (next.isNotEmpty) _tab = next.first;
                  }
                  // Room for the kinds side by side: each is a column with its own
                  // heading and colour, so nothing is hidden behind a tab or stacked.
                  // Only along the bottom: beside the page the kinds stay stacked.
                  final columns =
                      widget.narrow && box.maxWidth >= ReviewBodyColumns.from;
                  final tabbed = widget.narrow && !columns;
                  // The card that is open belongs to what is on show.
                  review.focusCategory = tabbed ? _tab : null;
                  final sub = Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 12, 8),
                    child: Text(
                        l.reviewSubtitle(
                            items.length, _dialectName(l, app.writingDialect)),
                        style:
                            OnoteType.caption.copyWith(color: s.textSecondary)),
                  );
                  if (items.isEmpty) {
                    return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          sub,
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                            child: Row(children: [
                              Icon(Icons.check_circle_outline,
                                  size: OnoteIcon.sm,
                                  color: context.surfaces.success),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(l.reviewAllClear,
                                    style: OnoteType.small
                                        .copyWith(color: s.textSecondary)),
                              ),
                            ]),
                          ),
                        ]);
                  }
                  final cats = tabbed
                      ? [_tab]
                      : [
                          for (final c in ReviewCategory.values)
                            if (byCat[c]!.isNotEmpty) c
                        ];
                  if (columns) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        sub,
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final c in cats) ...[
                                if (c != cats.first)
                                  VerticalDivider(width: 1, color: s.border),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _categoryHeader(
                                          context, c, byCat[c]!.length,
                                          tabbed: false, bar: true),
                                      Expanded(child: _itemList(byCat[c]!)),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      sub,
                      if (tabbed) _tabs(context, byCat),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.only(bottom: 12),
                          children: [
                            for (final c in cats) ...[
                              _categoryHeader(context, c, byCat[c]!.length,
                                  tabbed: tabbed),
                              ..._itemWidgets(byCat[c]!),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              )),
    );
  }

  /// Below this the kinds stack (or are tabs, on a touch sheet).

  List<Widget> _itemWidgets(List<ReviewItem> list) => [
        for (final it in list)
          it.key == review.current?.key
              ? _ItemCard(
                  key: ValueKey('card-${it.key}'),
                  item: it,
                  review: review,
                  narrow: widget.narrow)
              : _ItemRow(
                  key: ValueKey('row-${it.key}'),
                  item: it,
                  review: review,
                  narrow: widget.narrow),
      ];

  Widget _itemList(List<ReviewItem> list) => ListView(
      padding: const EdgeInsets.only(bottom: 12), children: _itemWidgets(list));

  Widget _tabs(BuildContext context, Map<ReviewCategory, List<ReviewItem>> by) {
    final l = L.of(context);
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(children: [
        for (final c in ReviewCategory.values) ...[
          if (c != ReviewCategory.values.first) const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              borderRadius: OnoteRadius.lgAll,
              onTap: by[c]!.isEmpty
                  ? null
                  : () => setState(() {
                        _tab = c;
                        review.focusCategory = c;
                      }),
              child: Container(
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: OnoteRadius.lgAll,
                  border:
                      Border.all(color: _tab == c ? scheme.primary : s.border),
                  color:
                      _tab == c ? scheme.primary.withValues(alpha: .12) : null,
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: reviewColor(c), shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('${_categoryName(l, c)} ${by[c]!.length}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OnoteType.small.copyWith(
                            fontWeight: FontWeight.w600,
                            color: by[c]!.isEmpty
                                ? s.textDisabled
                                : _tab == c
                                    ? s.textPrimary
                                    : s.textSecondary)),
                  ),
                ]),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _categoryHeader(BuildContext context, ReviewCategory c, int n,
      {required bool tabbed, bool bar = false}) {
    final l = L.of(context);
    final s = context.surfaces;
    final fixable = review.itemsOf(c).any((i) => i.canFix);
    return Container(
      height: widget.narrow ? 38 : 34,
      padding: const EdgeInsets.only(left: 16, right: 8),
      decoration: BoxDecoration(
          border: Border(
              top: BorderSide(
                  color: bar ? reviewColor(c) : s.border, width: bar ? 3 : 1))),
      child: LayoutBuilder(builder: (context, box) {
        final tight = box.maxWidth < 230;
        return Row(children: [
          if (!tabbed) ...[
            Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                    color: reviewColor(c), shape: BoxShape.circle)),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text('${_categoryName(l, c).toUpperCase()} · $n',
                style: OnoteType.overline.copyWith(color: s.textSecondary)),
          ),
          _FixAllButton(
              tight: tight,
              narrow: widget.narrow,
              enabled: fixable,
              label: l.reviewFixAll,
              onPressed: () => _fixAll(c)),
        ]);
      }),
    );
  }
}

/// A closed item: the words, what they would become, and a tick and a cross.
class _ItemRow extends StatelessWidget {
  const _ItemRow(
      {super.key,
      required this.item,
      required this.review,
      required this.narrow});
  final ReviewItem item;
  final WritingReview review;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final f = item.finding;
    final fix = item.firstChoice;
    final box = narrow ? 40.0 : 26.0;
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      onTap: () => review.open(item),
      child: Container(
        constraints: BoxConstraints(minHeight: narrow ? 44 : 32),
        padding: const EdgeInsets.only(left: 16, right: 6),
        child: Row(children: [
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                    text: f.word,
                    style: TextStyle(
                        color: s.textSecondary,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: reviewColor(item.category))),
                if (fix != null) ...[
                  TextSpan(
                      text: '  →  ', style: TextStyle(color: s.textSecondary)),
                  TextSpan(
                      text: fix.isEmpty ? l.reviewRemove : fix,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: narrow ? OnoteType.ui : OnoteType.small,
            ),
          ),
          if (item.canFix)
            _IconAction(
                key: const ValueKey('review-accept'),
                icon: Icons.check,
                tooltip: l.reviewAccept,
                color: context.surfaces.success,
                size: box,
                onTap: () => review.accept(item)),
          _IconAction(
              key: const ValueKey('review-ignore'),
              icon: Icons.close,
              tooltip: l.reviewIgnore,
              color: s.textSecondary,
              size: box,
              onTap: () => review.ignore(item)),
        ]),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction(
      {super.key,
      required this.icon,
      required this.tooltip,
      required this.color,
      required this.size,
      required this.onTap});
  final IconData icon;

  /// Read out by a screen reader. Not shown as a tooltip: a tick and a cross
  /// beside a suggestion need no bubble.
  final String tooltip;
  final Color color;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        label: tooltip,
        button: true,
        excludeSemantics: true,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: OnoteRadius.mdAll,
          onTap: onTap,
          child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: size > 30 ? 18 : 16, color: color)),
        ),
      );
}

/// The open item: why it was flagged, the words around it, every choice, and
/// what to do about it.
class _ItemCard extends StatelessWidget {
  const _ItemCard(
      {super.key,
      required this.item,
      required this.review,
      required this.narrow});
  final ReviewItem item;
  final WritingReview review;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final f = item.finding;
    final ctx = item.around;
    final why = item.category == ReviewCategory.spelling
        ? l.reviewNotInDictionary
        : f.message;
    final chipH = narrow ? 34.0 : 26.0;
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 2, 8, 6),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      decoration: BoxDecoration(
        color: s.canvas,
        borderRadius: OnoteRadius.lgAll,
        border: Border.all(color: scheme.primary),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (why.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(why,
                style: OnoteType.caption.copyWith(color: s.textSecondary)),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: '…${ctx.before}'),
              TextSpan(
                  text: f.word,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: reviewColor(item.category))),
              TextSpan(text: '${ctx.after}…'),
            ]),
            style: (narrow ? OnoteType.ui : OnoteType.small)
                .copyWith(height: 1.45),
          ),
        ),
        if (item.canFix)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (i, c) in item.choices.take(5).indexed)
                SizedBox(
                  height: chipH,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(0, chipH),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const StadiumBorder(),
                      side:
                          BorderSide(color: i == 0 ? scheme.primary : s.border),
                      foregroundColor: i == 0 ? scheme.primary : s.textPrimary,
                    ),
                    onPressed: () => review.accept(item, choice: c),
                    child: Text(c.isEmpty ? l.reviewRemove : c,
                        style: (narrow ? OnoteType.ui : OnoteType.small)
                            .copyWith(
                                fontWeight: i == 0
                                    ? FontWeight.w600
                                    : FontWeight.w400)),
                  ),
                ),
            ]),
          ),
        Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (item.canFix)
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: Size(0, narrow ? 36 : 28),
                      padding: const EdgeInsets.symmetric(horizontal: 14)),
                  onPressed: () => review.accept(item),
                  child: Text(l.reviewAccept,
                      style: OnoteType.small
                          .copyWith(fontWeight: FontWeight.w600)),
                ),
              TextButton(
                style: TextButton.styleFrom(
                    minimumSize: Size(0, narrow ? 36 : 28),
                    foregroundColor: s.textSecondary),
                onPressed: () => review.ignore(item),
                child: Text(l.reviewIgnore, style: OnoteType.small),
              ),
              if (item.category == ReviewCategory.spelling)
                TextButton(
                  style: TextButton.styleFrom(
                      minimumSize: Size(0, narrow ? 36 : 28),
                      foregroundColor: s.textSecondary),
                  onPressed: () => review.addToDictionary(item),
                  child: Text(l.reviewAddToDictionary, style: OnoteType.small),
                ),
            ]),
      ]),
    );
  }
}

/// "Fix all", as icon and words, or as the icon alone when the panel is too
/// narrow for both (the words are then its tooltip).
class _FixAllButton extends StatelessWidget {
  const _FixAllButton(
      {required this.tight,
      required this.narrow,
      required this.enabled,
      required this.label,
      required this.onPressed});

  final bool tight;
  final bool narrow;
  final bool enabled;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (tight) {
      return IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: label,
        icon: const Icon(Icons.done_all, size: OnoteIcon.sm),
        onPressed: enabled ? onPressed : null,
      );
    }
    return TextButton.icon(
      style: TextButton.styleFrom(
          minimumSize: Size(0, narrow ? 32 : 26),
          padding: const EdgeInsets.symmetric(horizontal: 10)),
      icon: const Icon(Icons.done_all, size: OnoteIcon.sm),
      label: Text(label,
          style: OnoteType.small.copyWith(fontWeight: FontWeight.w600)),
      onPressed: enabled ? onPressed : null,
    );
  }
}
