/// **Marking**: where a lead gives marks for the questions on a member's handed-in page, then sends them
/// (feedback design, 25 Dec 2026).
///
/// A box with a worth is a question. Each has Full, Half and None, which are the one-click marks, and a field for
/// any other number. The total adds itself. What is marked waits in the lead's drafts, which only leads can see, until
/// Send puts it in the member's Feedback notebook.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../model/feedback_records.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'feedback_panel.dart';
import 'side_panel.dart';
import 'toast.dart';

class MarkingPanel extends StatelessWidget {
  const MarkingPanel({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final target = app.markingTarget;
        if (target == null) return const SizedBox.shrink();
        final questions = app.markingQuestions();
        final draft = app.markingDraft();
        final sent = app.markingSent();
        final marks = {for (final m in draft?.marks ?? const <FeedbackMark>[]) m.block: m};
        final total = draft?.total;
        final notes = app.feedbackOf(target.drafts, target.page).notes;
        // What is asked is the hand-out's choice, never the server's kind: questions with a worth give marks, and a
        // page with none is decided on.
        final business = questions.isEmpty;
        final s = context.surfaces;
        return SidePanel(
          // A page with nothing to mark is decided on, so the panel is headed for that and not for marks.
          title: business ? l.handoutReview : l.markingTitle,
          icon: Icons.rule,
          onClose: app.closeMarking,
          banner: _Who(target: target),
          footer: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: OnoteSpace.x5, vertical: OnoteSpace.x3),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: questions.isEmpty
                      ? const SizedBox.shrink()
                      : Text(
                          '${l.markingTotal}  ${_n(total?.got ?? 0)} / ${_n(questions.fold<double>(0, (a, b) => a + (b.worth ?? 0)))}',
                          style: OnoteType.uiStrong.copyWith(color: s.textPrimary)),
                ),
                Text(sent ? (app.markingWaiting(target.feedback) ? l.markingWaiting : l.markingSent) : l.markingDraft,
                    style: OnoteType.caption.copyWith(color: s.textSecondary)),
              ]),
              const SizedBox(height: OnoteSpace.x3),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                OutlinedButton(
                    onPressed: () async {
                      final r = await app.markingSendAll();
                      if (r.waiting.isNotEmpty && context.mounted) {
                        ScaffoldMessenger.maybeOf(context)?.showToast(SnackBar(
                            content: Text('${l.markingNotSent}: ${r.waiting.join(', ')}')));
                      }
                    },
                    child: Text(l.markingSendAll)),
                const SizedBox(width: OnoteSpace.x3),
                FilledButton(
                    onPressed: (marks.isEmpty && draft?.decision == null && notes.isEmpty) || sent
                        ? null
                        : () => app.markingSend(),
                    child: Text(l.markingSend)),
              ]),
            ]),
          ),
          child: Focus(
            autofocus: true,
            onKeyEvent: (_, e) => _key(e, questions, marks),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: OnoteSpace.x3),
              children: [
                if (business) _DecisionRow(app: app, current: draft?.decision),
                for (var i = 0; i < questions.length; i++)
                  _Question(
                      app: app,
                      number: i + 1,
                      block: questions[i],
                      mark: marks[questions[i].id]),
                PanelLabel(l.feedbackTitle),
                NotesList(app: app, notes: notes, nb: target.drafts, lead: true),
                _AddNote(app: app),
              ],
            ),
          ),
        );
      },
    );
  }

  /// **1, 2 and 3** give full, half and no marks to the first question not marked yet, so a page is marked without
  /// the mouse. Not while a number is being typed.
  KeyEventResult _key(KeyEvent e, List<Block> questions, Map<String, FeedbackMark> marks) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final at = FocusManager.instance.primaryFocus?.context;
    final typing = at != null &&
        (at.widget is EditableText ||
            at.findAncestorWidgetOfExactType<EditableText>() != null);
    if (typing) return KeyEventResult.ignored;
    final share = switch (e.logicalKey) {
      LogicalKeyboardKey.digit1 => 1.0,
      LogicalKeyboardKey.digit2 => .5,
      LogicalKeyboardKey.digit3 => 0.0,
      _ => null,
    };
    if (share == null) return KeyEventResult.ignored;
    final next = questions.where((q) => !marks.containsKey(q.id)).firstOrNull;
    if (next == null) return KeyEventResult.handled;
    app.markingGive(next.id, (next.worth ?? 0) * share, next.worth ?? 0);
    return KeyEventResult.handled;
  }
}

String _n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

class _Question extends StatefulWidget {
  const _Question(
      {required this.app,
      required this.number,
      required this.block,
      required this.mark});
  final AppState app;
  final int number;
  final Block block;
  final FeedbackMark? mark;

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question> {
  late final TextEditingController _custom =
      TextEditingController(text: widget.mark == null ? '' : _n(widget.mark!.got));

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  double get _of => widget.block.worth ?? 0;

  void _give(double got) {
    _custom.text = _n(got);
    widget.app.markingGive(widget.block.id, got, _of);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final got = widget.mark?.got;
    Widget choice(String label, double value) {
      final on = got == value;
      final onPressed = () => _give(value);
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: OnoteSpace.x2),
          child: on
              ? FilledButton.tonal(onPressed: onPressed, child: Text(label))
              : OutlinedButton(onPressed: onPressed, child: Text(label)),
        ),
      );
    }

    final text = (widget.block.content['text'] ?? widget.block.content['latex'] ?? '')
        .toString()
        .split('\n')
        .first;
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: OnoteSpace.x5, vertical: OnoteSpace.x3),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('${l.markingQuestion} ${widget.number}',
              style: OnoteType.uiStrong.copyWith(color: s.textPrimary)),
          const Spacer(),
          Text('${l.markingOutOf} ${_n(_of)}',
              style: OnoteType.caption.copyWith(color: s.textSecondary)),
        ]),
        if (text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: OnoteSpace.x1),
            child: Text(text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: OnoteType.small.copyWith(color: s.textSecondary)),
          ),
        const SizedBox(height: OnoteSpace.x3),
        Row(children: [
          choice(l.markingFull, _of),
          choice(l.markingHalf, _of / 2),
          choice(l.markingNone, 0),
          SizedBox(
            width: 84,
            child: TextField(
              controller: _custom,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                  isDense: true, hintText: l.markingMarks),
              onSubmitted: (v) {
                final n = double.tryParse(v.trim().replaceAll(',', '.'));
                if (n != null && n >= 0 && n <= _of) _give(n);
              },
            ),
          ),
        ]),
      ]),
    );
  }
}

/// The decision for a business page: one word each, with a mark where there is one. Not colours.
class _DecisionRow extends StatelessWidget {
  const _DecisionRow({required this.app, required this.current});
  final AppState app;
  final FeedbackDecision? current;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    Widget one(FeedbackDecision d) {
      final on = (current ?? FeedbackDecision.pending) == d;
      void press() => app.markingDecide(d);
      final label = Text(decisionWord(l, d), textAlign: TextAlign.center);
      return on
          ? FilledButton.tonal(onPressed: press, child: label)
          : OutlinedButton(onPressed: press, child: label);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: OnoteSpace.x5, vertical: OnoteSpace.x3),
      child: Wrap(spacing: OnoteSpace.x2, runSpacing: OnoteSpace.x2, children: [
        for (final d in [
          FeedbackDecision.pending,
          FeedbackDecision.approved,
          FeedbackDecision.changesNeeded,
          FeedbackDecision.rejected,
        ])
          one(d),
      ]),
    );
  }
}

/// A note for the box that is selected, or the page. With words and what to use instead it is a suggestion.
class _AddNote extends StatefulWidget {
  const _AddNote({required this.app});
  final AppState app;

  @override
  State<_AddNote> createState() => _AddNoteState();
}

class _AddNoteState extends State<_AddNote> {
  final _text = TextEditingController();
  final _words = TextEditingController();
  final _instead = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    _words.dispose();
    _instead.dispose();
    super.dispose();
  }

  void _add() {
    if (widget.app.feedbackAddNote(_text.text, words: _words.text, instead: _instead.text)) {
      _text.clear();
      _words.clear();
      _instead.clear();
      widget.app.setPageSelection('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // Words selected on the page fill in the Words field, so a note starts from the words themselves.
    final picked = widget.app.pageSelection;
    if (picked.isNotEmpty && _words.text != picked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.app.pageSelection.isNotEmpty) _words.text = widget.app.pageSelection;
      });
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: OnoteSpace.x5, vertical: OnoteSpace.x3),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
            controller: _text,
            minLines: 1,
            maxLines: 4,
            decoration: InputDecoration(isDense: true, hintText: l.feedbackNote)),
        const SizedBox(height: OnoteSpace.x2),
        Row(children: [
          Expanded(
              child: TextField(
                  controller: _words,
                  decoration: InputDecoration(isDense: true, hintText: l.feedbackWords))),
          const SizedBox(width: OnoteSpace.x2),
          Expanded(
              child: TextField(
                  controller: _instead,
                  decoration: InputDecoration(isDense: true, hintText: l.feedbackInstead))),
        ]),
        const SizedBox(height: OnoteSpace.x3),
        Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonal(onPressed: _add, child: Text(l.feedbackAdd))),
      ]),
    );
  }
}

/// Whose page this is and where they are in the list: "Ana Silva, 3 of 28", with a way on to the next.
class _Who extends StatelessWidget {
  const _Who({required this.target});
  final MarkingTarget target;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    if (target.who.isEmpty) return const SizedBox.shrink();
    final place = target.place;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: OnoteSpace.x5, vertical: OnoteSpace.x3),
      child: Row(children: [
        Expanded(
          child: Text(place == null ? target.who : '${target.who}, ${place.at} ${l.markingOf} ${place.of}',
              style: OnoteType.uiStrong.copyWith(color: s.textPrimary)),
        ),
        if (target.next != null)
          OutlinedButton(onPressed: () => target.next!(), child: Text(l.markingNext)),
      ]),
    );
  }
}

/// **Marks beside a question, on the page** (feedback design, 25 Dec 2026). A lead gives them here as well as in the
/// panel: Full, Half and None with the mark so far. A member sees the mark given and nothing to press.
/// The room beside a box that its mark and the three buttons live in. The page keeps this much to the right.
const double kPageMarkWidth = 320;

class PageMark extends StatelessWidget {
  const PageMark({super.key, required this.app, required this.block, required this.page});
  final AppState app;

  /// The box as it is on the page (its own id, never a copy's).
  final Block block;
  final String page;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final target = app.markingTarget;
    final lead = target != null && target.page == page;
    final of = block.worth ?? 0;
    final result = lead ? app.markingDraft() : app.feedbackShown(page).latest;
    final got = result?.marks.where((m) => m.block == block.id).lastOrNull?.got;
    final value = Text('${got == null ? '–' : _n(got)} / ${_n(of)}',
        style: OnoteType.uiStrong.copyWith(color: s.textPrimary));
    if (!lead) return value;
    Widget one(String label, double v) => TextButton(
        style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: OnoteSpace.x2)),
        onPressed: () => app.markingGive(block.id, v, of),
        child: Text(label));
    // However long the words are in another language, the buttons wrap onto a second line inside the room the
    // page keeps for them. They are never cut off by the page's edge.
    return SizedBox(
      width: kPageMarkWidth,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: OnoteSpace.x1,
        runSpacing: 0,
        children: [
          value,
          const SizedBox(width: OnoteSpace.x1),
          one(l.markingFull, of),
          one(l.markingHalf, of / 2),
          one(l.markingNone, 0),
        ],
      ),
    );
  }
}
