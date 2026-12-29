/// The study panel: review the cards your own notes produced.
///
/// **The rule this panel is built around: never be a dead end.** The first
/// version had four of them. Nothing due disabled the only button and said
/// "Nothing due", which reads as *broken* rather than *finished*. A completed
/// session left the same screen with a banner. A card graded Again came back
/// tomorrow, so "let me try that one again" was impossible. And there was no
/// way to go over a topic before an exam, which is the single most common
/// thing a person wants from a review tool.
///
/// So: every state offers a next action, the schedule is previewed on the
/// buttons rather than hidden, and Practice is always available and never
/// touches the schedule.
library;

import '../export/save_where.dart';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../editor/block_atom_host.dart' show readingObjectsHost;
import '../editor/card_view.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../l10n/study_words.dart';
import '../markdown/md_render.dart';
import '../model/models.dart';
import '../model/tags.dart';
import '../state/app_state.dart';
import '../study/flashcards.dart';
import '../study/study_stats.dart';
import '../theme/onote_theme.dart';
import 'diagram_card.dart';
import 'exam_date.dart';
import 'side_panel.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'toast.dart';

/// Which pages a session draws from. Pages ARE the deck structure — a lecture
/// page is a deck without anyone having to build one — so this is a view over
/// the notebook tree rather than a card-container entity of its own.
enum DeckScope {
  page,
  section,
  notebook;

  String label(L l) => switch (this) {
        DeckScope.page => l.deckThisPage,
        DeckScope.section => l.deckThisSection,
        DeckScope.notebook => l.deckWholeNotebook,
      };
}

class StudyPanel extends StatefulWidget {
  const StudyPanel({super.key, required this.app});
  final AppState app;

  @override
  State<StudyPanel> createState() => _StudyPanelState();
}

class _StudyPanelState extends State<StudyPanel> {
  AppState get app => widget.app;

  List<Flashcard>? _session;
  int _index = 0;
  bool _revealed = false;
  StudyMode _mode = StudyMode.due;

  /// Cards graded Again this sitting — offered again from the summary, which
  /// is the whole point of getting one wrong.
  final List<Flashcard> _missed = [];

  DeckScope _scope = DeckScope.section;

  /// What the running session was built from. When the notebook moves under
  /// it — a page switch, an edit, a grade elsewhere — the session is stale and
  /// silently reviewing a vanished card would be worse than restarting.
  String? _sessionKey;

  final FocusNode _keys = FocusNode(debugLabel: 'study');

  String? get _sectionId =>
      _scope == DeckScope.notebook ? null : app.activeSectionId;
  String? get _pageId => _scope == DeckScope.page ? app.pageId : null;

  String get _scopeKey =>
      '${_scope.name}#${app.pageId}#${app.activeSectionId}#${app.notebookId}';

  @override
  void dispose() {
    _keys.dispose();
    super.dispose();
  }

  void _start(StudyMode mode) {
    final cards = app.study
        .sessionCards(sectionId: _sectionId, pageId: _pageId, mode: mode);
    if (cards.isEmpty) return; // nothing to enter; the overview stays put
    setState(() {
      _mode = mode;
      _session = cards;
      _sessionKey = _scopeKey;
      _missed.clear();
      _index = 0;
      _revealed = false;
    });
    _keys.requestFocus();
  }

  void _startWith(List<Flashcard> cards) {
    setState(() {
      _mode = StudyMode.cram;
      _session = [...cards];
      _sessionKey = _scopeKey;
      _missed.clear();
      _index = 0;
      _revealed = false;
    });
    _keys.requestFocus();
  }

  void _grade(Grade g) {
    final s = _session;
    if (s == null || _index >= s.length) return;
    final card = s[_index];
    app.study.gradeCard(card.id, g, schedule: _mode == StudyMode.due);
    if (g == Grade.again && !_missed.any((c) => c.id == card.id)) {
      _missed.add(card);
    }
    setState(() {
      _index++;
      _revealed = false;
      // Grading bumps studyRevision, which would otherwise read as "the deck
      // moved" on the next build and drop the session mid-sitting.
      _sessionKey = _scopeKey;
    });
  }

  void _end() => setState(() {
        _session = null;
        _missed.clear();
        _index = 0;
        _revealed = false;
      });

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent || _session == null) return KeyEventResult.ignored;
    // The muscle memory every spaced-repetition user already has.
    if (e.logicalKey == LogicalKeyboardKey.space) {
      _revealed ? _grade(Grade.good) : setState(() => _revealed = true);
      return KeyEventResult.handled;
    }
    if (!_revealed) return KeyEventResult.ignored;
    final g = switch (e.logicalKey) {
      LogicalKeyboardKey.digit1 => Grade.again,
      LogicalKeyboardKey.digit2 => Grade.hard,
      LogicalKeyboardKey.digit3 => Grade.good,
      LogicalKeyboardKey.digit4 => Grade.easy,
      _ => null,
    };
    if (g == null) return KeyEventResult.ignored;
    _grade(g);
    return KeyEventResult.handled;
  }

  Future<void> _export() async {
    final cards = app.study.deck(sectionId: _sectionId, pageId: _pageId);
    if (cards.isEmpty) return;
    final path = await chooseSaveLocation(
      suggestedName: 'openote-cards.txt',
      acceptedTypeGroups: [
        XTypeGroup(
            label: L.of(context).studyAnkiText,
            extensions: const ['txt', 'tsv'])
      ],
    );
    if (path == null) return;
    final file = XFile.fromData(
      Uint8List.fromList(utf8.encode(cardsToAnkiTsv(cards))),
      mimeType: 'text/tab-separated-values',
    );
    await file.saveTo(path.path);
    if (await finishSave(path.path) == null) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showToast(
        SnackBar(content: Text(L.of(context).studyExported(cards.length))));
  }

  Future<void> _resetSchedule() async {
    final ok = await showOnoteDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(L.of(c).studyForgetTitle),
        content: Text(L.of(c).studyForgetBody(_scope.name)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(L.of(c).commonCancel)),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(L.of(c).studyForget)),
        ],
      ),
    );
    if (ok != true) return;
    final n = app.study.resetDeck(sectionId: _sectionId, pageId: _pageId);
    if (!mounted) return;
    _end();
    ScaffoldMessenger.of(context)
        .showToast(SnackBar(content: Text(L.of(context).studyResetCards(n))));
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // A session built against a different scope (or a deck that has since
    // changed) is stale. Drop it rather than review cards that may no longer
    // exist.
    if (_session != null && _sessionKey != _scopeKey) {
      _session = null;
      _missed.clear();
    }
    final stats = app.study.deckStats(sectionId: _sectionId, pageId: _pageId);
    final session = _session;
    final inSession = session != null && _index < session.length;

    return SidePanel(
      title: SidePanelKind.study.label(L.of(context)),
      icon: Icons.school_outlined,
      onClose: app.closePanel,
      actions: _actions(inSession),
      child: Focus(
        focusNode: _keys,
        onKeyEvent: _onKey,
        child: inSession
            ? _card(session[_index], dark)
            : session != null
                ? _summary(dark)
                // Not started on half a deck: while the notebook's old cards
                // are still being turned into card objects, the counts above
                // would be too low and the deck would be missing cards.
                : app.cardUpgradePending
                    ? _gettingReady()
                    : _overview(stats, dark),
      ),
    );
  }

  /// The wait, said plainly. It is rarely seen: the upgrade begins the moment
  /// the notebook opens and is nearly always finished long before anyone opens
  /// Study.
  Widget _gettingReady() {
    final l = L.of(context);
    final s = context.surfaces;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5)),
            const SizedBox(height: 14),
            Text(l.studyGettingReady,
                textAlign: TextAlign.center, style: OnoteType.uiStrong),
            const SizedBox(height: 6),
            Text(l.studyGettingReadyNote,
                textAlign: TextAlign.center,
                style: OnoteType.small.copyWith(color: s.textSecondary)),
          ],
        ),
      ),
    );
  }

  /// Header actions. The panel supplies the title, icon and close button
  /// (style guide §7c); this is only what is specific to studying.
  List<Widget> _actions(bool inSession) => [
        if (inSession)
          TextButton(
            onPressed: _end,
            style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8)),
            child: Text(L.of(context).studyEnd, style: OnoteType.small),
          )
        else
          PopupMenuButton<String>(
            popUpAnimationStyle: OnoteMotion.menuAnimation(context),
            icon: const Icon(Icons.more_horiz, size: OnoteIcon.sm),
            tooltip: L.of(context).studyDeckActions,
            padding: EdgeInsets.zero,
            onSelected: (v) async {
              final sectionId = app.activeSectionId;
              switch (v) {
                case 'export':
                  await _export();
                case 'reset':
                  await _resetSchedule();
                case 'exam':
                  if (sectionId != null &&
                      await pickExamDate(context, app, sectionId) &&
                      mounted) {
                    setState(() {});
                  }
                case 'examclear':
                  if (sectionId != null && mounted) {
                    clearExamDate(context, app, sectionId);
                  }
              }
            },
            itemBuilder: (_) {
              final hasExam = app.study.examDate(app.activeSectionId) != null;
              final l = L.of(context);
              const menu = OnoteType.ui;
              return [
                PopupMenuItem(
                    value: 'export',
                    height: 36,
                    child: Text(l.studyExportAnki, style: menu)),
                if (app.activeSectionId != null)
                  PopupMenuItem(
                      value: 'exam',
                      height: 36,
                      child: Text(
                          hasExam ? l.studyChangeDeadline : l.studySetDeadline,
                          style: menu)),
                if (hasExam)
                  PopupMenuItem(
                      value: 'examclear',
                      height: 36,
                      child: Text(l.studyRemoveDeadline, style: menu)),
                PopupMenuItem(
                    value: 'reset',
                    height: 36,
                    child: Text(l.studyForgetSchedule, style: menu)),
              ];
            },
          ),
      ];

  // ── Overview ──────────────────────────────────────────────────────────

  Widget _overview(
          ({int due, int total, int unseen, int? nextDueAt}) s, bool dark) =>
      LayoutBuilder(builder: (context, box) {
        // Along the bottom there is room to lay the parts in a row: the deck
        // and deadline, the count and progress, then the buttons.
        if (box.maxWidth >= 560 && s.total > 0) return _overviewRow(s, dark);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _scopePicker(),
              const SizedBox(height: 14),
              if (s.total == 0)
                _emptyHelp(dark)
              else ...[
                if (_examBanner(dark, s) case final banner?) ...[
                  banner,
                  const SizedBox(height: 14),
                ],
                _counts(s),
                const SizedBox(height: 14),
                _reviewAction(s),
                const SizedBox(height: 8),
                ..._practiceAction(),
                _progress(s, dark),
              ],
            ],
          ),
        );
      });

  Widget _overviewRow(
      ({int due, int total, int unseen, int? nextDueAt}) s, bool dark) {
    final banner = _examBanner(dark, s);
    Widget scroll(List<Widget> kids) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: kids));
    final divider = VerticalDivider(width: 28, color: context.surfaces.border);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
            flex: 3,
            child: scroll([
              _scopePicker(),
              if (banner != null) ...[const SizedBox(height: 10), banner],
            ])),
        divider,
        Expanded(
            flex: 4,
            child: scroll(
                [_counts(s), const SizedBox(height: 10), _progress(s, dark)])),
        divider,
        Expanded(
            flex: 3,
            child: scroll([
              _reviewAction(s),
              const SizedBox(height: 8),
              ..._practiceAction(),
            ])),
      ]),
    );
  }

  Widget _counts(({int due, int total, int unseen, int? nextDueAt}) s) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(TextSpan(children: [
          TextSpan(text: '${s.due}', style: OnoteType.display),
          TextSpan(
              text: '  ${L.of(context).studyDue}',
              style: OnoteType.ui.quiet(context)),
        ])),
        const SizedBox(height: 2),
        Text(
            L.of(context).studyCards(s.total) +
                (s.unseen > 0 ? ' · ${L.of(context).studyNew(s.unseen)}' : ''),
            style: OnoteType.small.quiet(context)),
      ]);

  Widget _reviewAction(({int due, int total, int unseen, int? nextDueAt}) s) =>
      s.due > 0
          ? FilledButton.icon(
              onPressed: () => _start(StudyMode.due),
              icon: const Icon(Icons.play_arrow, size: OnoteIcon.md),
              label: Text(L.of(context).studyReview),
            )
          : Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: context.surfaces.success.withValues(alpha: .10),
                borderRadius: OnoteRadius.lgAll,
              ),
              child: Row(children: [
                Icon(Icons.check_circle_outline,
                    size: OnoteIcon.sm, color: context.surfaces.success),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.nextDueAt == null
                        ? L.of(context).studyAllCaughtUp
                        : L.of(context).studyAllCaughtUpNext(
                            delayIn(L.of(context), s.nextDueAt! - nowMs())),
                    style: OnoteType.small,
                  ),
                ),
              ]),
            );

  List<Widget> _practiceAction() => [
        OutlinedButton.icon(
          onPressed: () => _start(StudyMode.cram),
          icon: const Icon(Icons.refresh, size: OnoteIcon.sm),
          label: Text(L.of(context).studyPracticeAll, style: OnoteType.ui),
        ),
        const SizedBox(height: 4),
        Text(L.of(context).studyPracticeNote,
            textAlign: TextAlign.center,
            style: OnoteType.caption.quiet(context)),
      ];

  // ── The exam countdown ────────────────────────────────────────────────

  /// The banner above the counts, or null when there is no exam to show.
  ///
  /// Placed above the due count rather than below the buttons because it is
  /// the *reason* for the numbers underneath — "14 days" reframes "12 due"
  /// from a chore into a pace. It stays one compact strip: the primary action
  /// on this panel is still Review, and a countdown that pushed the button
  /// below the fold would be a worse feature than no countdown at all.
  ///
  /// Takes the caller's [s] rather than re-deriving it: the overview has
  /// already counted this deck, and `examPlanFor` would walk every card in it
  /// a second time for numbers that are sitting right there.
  Widget? _examBanner(
      bool dark, ({int due, int total, int unseen, int? nextDueAt}) s) {
    // A whole-notebook deck spans subjects, so there is no single revision
    // plan to state — three modules' cards are not "the exam's" cards. Show
    // the soonest exam as context, and offer the jump to the deck it means.
    if (_scope == DeckScope.notebook) {
      final next = app.study.nextExam();
      if (next == null) return null;
      return _bannerBox(
        dark: dark,
        tint: OnoteColors.brass500,
        icon: Icons.event_outlined,
        title: next.section.title,
        trailing: countdownIn(L.of(context), next.plan.daysLeft),
        detail: L.of(context).studyThisSection,
        onTap: () {
          app.activateSection(next.section.id);
          setState(() {
            _scope = DeckScope.section;
            _session = null;
          });
        },
      );
    }

    final sectionId = app.activeSectionId;
    final l = L.of(context);
    final plan = examPlan(
      exam: app.study.examDate(sectionId),
      today: DateTime.now(),
      unseen: s.unseen,
      total: s.total,
    );
    if (plan == null) return null;

    if (plan.isPast) {
      // Kept visible rather than quietly dropped: a countdown that vanishes
      // reads as a bug, and the person is the only one who can say whether
      // the date was wrong or the exam is simply over.
      return _bannerBox(
        dark: dark,
        tint: context.surfaces.textSecondary,
        icon: Icons.event_available_outlined,
        title: l.studyDeadlineWhen(countdownIn(l, plan.daysLeft)),
        trailing: shortDateIn(l, plan.date, DateTime.now()),
        detail: l.studyKeepSchedule,
        onClear: sectionId == null
            ? null
            : () => clearExamDate(context, app, sectionId),
      );
    }

    final detail = switch ((plan.isToday, plan.unseen)) {
      (true, 0) => l.studyDeadlineGoodLuck,
      (true, final n) => l.studyDeadlineUnseenToday(n),
      (false, 0) => l.studyAllSeen('${plan.total}'),
      (false, final n) => l.studyToLearn('$n', '${plan.newPerDay}'),
    };
    return _bannerBox(
      dark: dark,
      tint: OnoteColors.brass500,
      icon: Icons.flag_outlined,
      title: plan.isToday
          ? l.studyDeadlineToday
          : l.studyDeadlineWhen(shortDateIn(l, plan.date, DateTime.now())),
      trailing: countdownIn(l, plan.daysLeft),
      detail: detail,
      onTap: sectionId == null
          ? null
          : () async {
              if (await pickExamDate(context, app, sectionId) && mounted) {
                setState(() {});
              }
            },
      onClear: sectionId == null
          ? null
          : () => clearExamDate(context, app, sectionId),
    );
  }

  Widget _bannerBox({
    required bool dark,
    required Color tint,
    required IconData icon,
    required String title,
    required String trailing,
    required String detail,
    VoidCallback? onTap,
    VoidCallback? onClear,
  }) =>
      Material(
        color: tint.withValues(alpha: dark ? .14 : .10),
        borderRadius: OnoteRadius.lgAll,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onTap,
          borderRadius: OnoteRadius.lgAll,
          child: Padding(
            padding: EdgeInsets.fromLTRB(10, 8, onClear == null ? 10 : 2, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(icon, size: OnoteIcon.sm, color: tint),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(title,
                        overflow: TextOverflow.ellipsis,
                        style: OnoteType.small
                            .copyWith(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 6),
                  Text(trailing,
                      style: OnoteType.small
                          .copyWith(fontWeight: FontWeight.w700, color: tint)),
                  if (onClear != null)
                    IconButton(
                      icon: const Icon(Icons.close, size: OnoteIcon.sm),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 26, minHeight: 22),
                      tooltip: L.of(context).studyRemoveDeadline,
                      color: context.surfaces.textSecondary,
                      onPressed: onClear,
                    ),
                ]),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(detail, style: OnoteType.caption.quiet(context)),
                ),
              ],
            ),
          ),
        ),
      );

  // ── Progress ──────────────────────────────────────────────────────────

  /// How far through the deck you are, and whether you turned up today.
  ///
  /// Below the actions on purpose: it is a reason to come back tomorrow, not a
  /// thing to read before starting. The two halves are scoped differently and
  /// labelled so — the deck's progress is this deck's, while the streak counts
  /// every notebook, because the habit is one habit.
  Widget _progress(
      ({int due, int total, int unseen, int? nextDueAt}) s, bool dark) {
    final seen = s.total - s.unseen;
    final today = app.study.reviewsToday();
    final streak = app.study.studyStreakDays();
    final sectionId = app.activeSectionId;
    final hasExam = app.study.examDate(sectionId) != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        const Divider(height: 1),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Text(L.of(context).studySeen.toUpperCase(),
                style: OnoteType.overline.quiet(context)),
          ),
          Text(L.of(context).studyNOfM('$seen', '${s.total}'),
              style: OnoteType.small.copyWith(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: OnoteRadius.smAll,
          child: LinearProgressIndicator(
            value: s.total == 0 ? 0 : seen / s.total,
            minHeight: 4,
            backgroundColor: context.surfaces.border,
          ),
        ),
        if (app.study.hasStudyHistory) ...[
          const SizedBox(height: 12),
          Row(children: [
            Icon(
              Icons.local_fire_department,
              size: OnoteIcon.sm,
              color: streak > 0
                  ? OnoteColors.brass500
                  : context.surfaces.textSecondary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(_streakLine(L.of(context), streak, today),
                  style: OnoteType.small),
            ),
          ]),
          const SizedBox(height: 8),
          _activityStrip(app.study.studyActivity(), dark),
        ],
        // The only place an exam date can be added from the study side. Quiet
        // by design — it is an offer, not a demand, and a person with no exam
        // in sight should not be nagged about one.
        if (!hasExam && sectionId != null && _scope != DeckScope.notebook) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.event_outlined, size: OnoteIcon.sm),
              label:
                  Text(L.of(context).studyAddDeadline, style: OnoteType.small),
              style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6)),
              onPressed: () async {
                if (await pickExamDate(context, app, sectionId) && mounted) {
                  setState(() {});
                }
              },
            ),
          ),
        ],
      ],
    );
  }

  static String _streakLine(L l, int streak, int today) {
    if (streak <= 0) {
      return today > 0 ? l.studyReviewedToday(today) : l.studyNothingToday;
    }
    // The one line in this panel that is trying to change behaviour: a streak
    // is only motivating while it is still savable, and the day it is at risk
    // is the day worth saying so.
    if (today <= 0) return l.studyStreakAtRisk('$streak');
    return l.studyStreak('$streak', '$today');
  }

  /// Reviews per day for the last fortnight. Today is the full-strength bar,
  /// so "did I turn up?" is answerable at a glance rather than by counting
  /// from the left.
  Widget _activityStrip(List<int> bars, bool dark) {
    final peak = bars.fold<int>(0, (m, v) => v > m ? v : m);
    final idle = context.surfaces.border;
    final primary = Theme.of(context).colorScheme.primary;
    return Tooltip(
      message: L.of(context).studyActivityTip('${bars.length}'),
      child: SizedBox(
        height: 20,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < bars.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                child: Container(
                  height: peak == 0 ? 2.0 : 2.0 + 18.0 * (bars[i] / peak),
                  decoration: BoxDecoration(
                    color: bars[i] == 0
                        ? idle
                        : primary.withValues(
                            alpha: i == bars.length - 1 ? 1.0 : 0.5),
                    borderRadius: OnoteRadius.smAll,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _scopePicker() => Row(children: [
        Text(L.of(context).studyDeck, style: OnoteType.overline.quiet(context)),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<DeckScope>(
              value: _scope,
              isDense: true,
              isExpanded: true,
              style: OnoteType.ui,
              onChanged: (v) => setState(() {
                _scope = v ?? _scope;
                _session = null;
              }),
              items: [
                for (final s in DeckScope.values)
                  DropdownMenuItem(
                    value: s,
                    child: Builder(builder: (_) {
                      final st = app.study.deckStats(
                        sectionId: s == DeckScope.notebook
                            ? null
                            : app.activeSectionId,
                        pageId: s == DeckScope.page ? app.pageId : null,
                      );
                      return Text(
                          '${s.label(L.of(context))}  ·  ${st.due}/${st.total}',
                          style: DefaultTextStyle.of(context)
                              .style
                              .copyWith(fontSize: 13),
                          overflow: TextOverflow.ellipsis);
                    }),
                  ),
              ],
            ),
          ),
        ),
      ]);

  Widget _emptyHelp(bool dark) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(L.of(context).studyNoCards, style: OnoteType.uiStrong),
          const SizedBox(height: 10),
          _recipe(TagKind.question, _chordQuestion,
              L.of(context).studyRecipeQuestion),
          _recipe(TagKind.definition, _chordDefinition,
              L.of(context).studyRecipeDefinition),
          _recipe(
              TagKind.remember, _chordCloze, L.of(context).studyRecipeCloze),
          const SizedBox(height: 12),
          Text(
            L.of(context).studyCardsAreNotes,
            style: OnoteType.small.quiet(context),
          ),
        ],
      );

  /// Keys and syntax, the same in every language.
  static const _chordQuestion = 'Ctrl+3';
  static const _chordDefinition = 'Ctrl+5';
  static const _chordCloze = '== ==';

  Widget _recipe(TagKind kind, String chord, String what) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(kind.icon, size: OnoteIcon.sm, color: kind.color),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: '$chord  ',
                      style:
                          OnoteType.mono.copyWith(fontSize: 11).quiet(context)),
                  TextSpan(text: what),
                ]),
                style: OnoteType.small),
          ),
        ]),
      );

  // ── Session summary ───────────────────────────────────────────────────

  Widget _summary(bool dark) {
    final done = _session?.length ?? 0;
    final stats = app.study.deckStats(sectionId: _sectionId, pageId: _pageId);
    final l = L.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.task_alt,
                size: OnoteIcon.xl, color: context.surfaces.success),
            const SizedBox(height: 10),
            Text(l.studyReviewedCards(done),
                textAlign: TextAlign.center, style: OnoteType.title),
            const SizedBox(height: 4),
            Text(
              _missed.isEmpty
                  ? (stats.due > 0
                      ? l.studyStillDue('${stats.due}')
                      : stats.nextDueAt == null
                          ? l.studyNothingElseDue
                          : l.studyNextCardIn(
                              delayIn(l, stats.nextDueAt! - nowMs())))
                  : l.studyNeedAnotherLook(_missed.length),
              textAlign: TextAlign.center,
              style: OnoteType.small.quiet(context),
            ),
            // The payoff. Finishing a sitting is the one moment a person is
            // certain to be looking at this panel, so it is where the streak
            // is worth stating — a number that only ever appears in a corner
            // of an overview screen is a number nobody notices going up.
            if (app.study.studyStreakDays() > 0) ...[
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.local_fire_department,
                    size: OnoteIcon.sm, color: OnoteColors.brass500),
                const SizedBox(width: 5),
                Text(
                    l.studyStreak('${app.study.studyStreakDays()}',
                        '${app.study.reviewsToday()}'),
                    style:
                        OnoteType.small.copyWith(fontWeight: FontWeight.w600)),
              ]),
            ],
            if (examPlan(
              exam: app.study.examDate(app.activeSectionId),
              today: DateTime.now(),
              unseen: stats.unseen,
              total: stats.total,
            )
                case final p? when !p.isPast) ...[
              const SizedBox(height: 6),
              Text(
                p.isToday
                    ? l.studyDeadlineTodayDot
                    : p.unseen > 0
                        ? l.studyUntilDeadlineUnseen(
                            countdownIn(l, p.daysLeft), '${p.unseen}')
                        : l.studyUntilDeadline(countdownIn(l, p.daysLeft)),
                textAlign: TextAlign.center,
                style: OnoteType.small.quiet(context),
              ),
            ],
            const SizedBox(height: 16),
            if (_missed.isNotEmpty)
              FilledButton.icon(
                onPressed: () => _startWith(_missed),
                icon: const Icon(Icons.replay, size: OnoteIcon.sm),
                label: Text(l.studyReviewAgain(_missed.length)),
              )
            else if (stats.due > 0)
              FilledButton.icon(
                onPressed: () => _start(StudyMode.due),
                icon: const Icon(Icons.play_arrow, size: OnoteIcon.md),
                label: Text(l.studyKeepGoing),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
                onPressed: _end,
                child: Text(l.commonDone, style: OnoteType.ui)),
          ],
        ),
      ),
    );
  }

  // ── One card ──────────────────────────────────────────────────────────

  Widget _card(Flashcard c, bool dark) {
    final total = _session!.length;
    final state = app.study.cardState(c.id);
    final now = nowMs();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: OnoteRadius.smAll,
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : _index / total,
              minHeight: 3,
              backgroundColor: context.surfaces.border,
            ),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Text(L.of(context).studyNOfM('${_index + 1}', '$total'),
                style: OnoteType.caption
                    .copyWith(fontWeight: FontWeight.w600)
                    .quiet(context)),
            const SizedBox(width: 6),
            Expanded(
              child: Text('· ${c.pageTitle}',
                  overflow: TextOverflow.ellipsis,
                  style: OnoteType.caption.quiet(context)),
            ),
            if (_mode == StudyMode.cram)
              Text(L.of(context).studyPracticeBadge.toUpperCase(),
                  style: OnoteType.overline.quiet(context)),
          ]),
          const SizedBox(height: 8),
          // Centred and height-capped: on a tall window the question used to
          // float at the top with the buttons pinned far below, so the card
          // stopped reading as one object.
          Expanded(
            child: Center(
              child: c.isCloze
                  // A fill-in-the-blank keeps its own face: the answer drops
                  // into the blank rather than turning the card over.
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 460),
                      child: _face(c, dark),
                    )
                  // **The card you wrote, as you wrote it:** the same card as
                  // on the page, with the same two sides, the same maths,
                  // lists and code, and the same turn.
                  : SingleChildScrollView(
                      child: c.isShape
                          ? DiagramCard(
                              key: ValueKey('study-${c.id}'),
                              app: app,
                              card: c,
                              revealed: _revealed,
                              onTurned: (b) => setState(() => _revealed = b),
                              leading: _toNote(c),
                            )
                          : CardFlip(
                              key: ValueKey('study-${c.id}'),
                              front: c.front,
                              back: c.back,
                              revealed: _revealed,
                              onTurned: (b) => setState(() => _revealed = b),
                              imageResolver: (src) => src.startsWith('sha256:')
                                  ? app.blob(src)
                                  : null,
                              // A code block in a side, drawn as on the page. Read
                              // only here, and without Run: studying writes
                              // nothing but the schedule.
                              objects: c.objects.isEmpty
                                  ? null
                                  : readingObjectsHost(() => c.objects,
                                      app: app,
                                      resolveImage: (src) =>
                                          src.startsWith('sha256:')
                                              ? app.blob(src)
                                              : null),
                              // Where the pencil is on the page, the way back to it.
                              leading: _toNote(c),
                            ),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          if (!_revealed)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: FilledButton(
                  onPressed: () => setState(() => _revealed = true),
                  child: Text('${L.of(context).studyShowAnswer}   ␣'),
                ),
              ),
            )
          else
            _grades(state, now),
        ],
      ),
    );
  }

  Widget _toNote(Flashcard c) => IconButton(
        icon: const Icon(Icons.open_in_new, size: OnoteIcon.sm),
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
        color: context.surfaces.textSecondary,
        tooltip: L.of(context).studyOpenNote,
        onPressed: () {
          app.selectPage(c.pageId);
          app.jumpToBlock(c.blockId);
        },
      );

  /// The card itself: a real surface with two sides, so the reveal reads as
  /// turning it over rather than as more text appearing underneath.
  Widget _face(Flashcard c, bool dark) {
    final kind = c.kind;
    final l = L.of(context);
    final label = (c.isCloze ? l.studyFillBlank : kind.label(l)).toUpperCase();
    return Container(
      decoration: BoxDecoration(
        color: context.surfaces.raised,
        border: Border.all(color: context.surfaces.border),
        borderRadius: OnoteRadius.xlAll,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .28 : .06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(kind.icon, size: OnoteIcon.sm, color: kind.color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    style: OnoteType.overline.copyWith(color: kind.color)),
              ),
              // Demoted to an icon so it stops competing with the grades.
              IconButton(
                icon: const Icon(Icons.open_in_new, size: OnoteIcon.sm),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: L.of(context).studyOpenNote,
                color: context.surfaces.textSecondary,
                onPressed: () {
                  app.selectPage(c.pageId);
                  app.jumpToBlock(c.blockId);
                },
              ),
            ]),
            const SizedBox(height: 8),
            _front(c, kind, dark),
            const SizedBox(height: 12),
            AnimatedSize(
              duration: OnoteMotion.of(context, OnoteMotion.standard),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: _revealed ? _answer(c, kind, dark) : _hiddenAnswer(dark),
            ),
          ],
        ),
      ),
    );
  }

  /// A cloze front reads as the sentence with a blank in it, and on reveal the
  /// answer drops INTO the blank — you read the finished sentence, which is
  /// the thing you're trying to remember.
  Widget _front(Flashcard c, TagKind kind, bool dark) {
    final style = OnoteType.title.copyWith(height: 1.42);
    // Through the shared inline renderer, never a bare string: a question
    // like `What is $\frac{d}{dx}x^2$?` used to show its raw backslashes on
    // the one screen built for remembering it (open finding, v0.18 §13.6).
    if (!c.isCloze) {
      return SelectableText.rich(
          TextSpan(children: inlineSpans(c.front, style, dark)),
          style: style);
    }
    final parts = c.front.split('[…]');
    return SelectableText.rich(TextSpan(children: [
      for (var i = 0; i < parts.length; i++) ...[
        TextSpan(children: inlineSpans(parts[i], style, dark)),
        if (i < parts.length - 1)
          TextSpan(
            // The revealed answer goes through the renderer too — a blanked
            // formula must drop back into the sentence as maths, not source.
            // The unrevealed blank keeps its literal en-spaces: only its
            // underline is meant to show.
            children: _revealed
                ? inlineSpans(c.back, style.copyWith(color: kind.color), dark)
                : const [TextSpan(text: '      ')],
            style: TextStyle(
              color: _revealed ? kind.color : null,
              decoration: TextDecoration.underline,
              decorationColor: kind.color,
              decorationThickness: 2,
            ),
          ),
      ],
    ], style: style));
  }

  Widget _hiddenAnswer(bool dark) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: OnoteRadius.lgAll,
          border: Border.all(color: (context.surfaces.border)),
        ),
        child: Text(L.of(context).studyAnswerHidden,
            textAlign: TextAlign.center,
            style: OnoteType.caption.quiet(context)),
      );

  Widget _answer(Flashcard c, TagKind kind, bool dark) {
    // A cloze already showed its answer in the blank; repeating it below is
    // noise.
    if (c.isCloze) return const SizedBox(width: double.infinity);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: kind.color.withValues(alpha: dark ? .16 : .08),
        borderRadius: OnoteRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(L.of(context).studyAnswer.toUpperCase(),
              style: OnoteType.overline.copyWith(color: kind.color)),
          const SizedBox(height: 6),
          // The answer is where the maths usually lives — `$E=mc^2$` shown
          // as backslashes here is the flashcard defect this panel had.
          SelectableText.rich(
              TextSpan(
                  children: inlineSpans(
                      c.back, OnoteType.ui.copyWith(height: 1.45), dark)),
              style: OnoteType.ui.copyWith(height: 1.45)),
        ],
      ),
    );
  }

  /// Four grades, each showing what it will actually do. Hiding the schedule
  /// behind identical buttons is what made "Hard" and "Good" feel like a
  /// coin toss.
  Widget _grades(CardState state, int now) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final g in Grade.values) ...[
                if (g != Grade.again) const SizedBox(width: 6),
                Flexible(child: _gradeButton(g, state, now)),
              ],
            ],
          ),
        ),
      );

  Widget _gradeButton(Grade g, CardState state, int now) {
    final tint = switch (g) {
      Grade.again => context.surfaces.danger,
      Grade.easy => context.surfaces.success,
      _ => null,
    };
    final child = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(g.labelIn(L.of(context)),
            style: OnoteType.small.copyWith(fontWeight: FontWeight.w600)),
        Text(
          _mode == StudyMode.cram && g != Grade.again
              ? '—'
              : delayIn(L.of(context), previewDelayMs(state, g, now)),
          style: OnoteType.caption.copyWith(
              color: g == Grade.good
                  ? Theme.of(context).colorScheme.onPrimary
                  : context.surfaces.textSecondary),
        ),
      ],
    );
    const pad = EdgeInsets.symmetric(vertical: 6, horizontal: 2);
    // Good is the default answer, so it is the only filled button — the
    // hierarchy does the choosing when you're mid-flow.
    if (g == Grade.good) {
      return FilledButton(
        style: FilledButton.styleFrom(
            padding: pad, visualDensity: VisualDensity.compact),
        onPressed: () => _grade(g),
        child: child,
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: pad,
        visualDensity: VisualDensity.compact,
        backgroundColor: tint?.withValues(alpha: .12),
        side:
            tint == null ? null : BorderSide(color: tint.withValues(alpha: .4)),
      ),
      onPressed: () => _grade(g),
      child: child,
    );
  }
}
