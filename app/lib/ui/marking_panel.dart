/// **Marking**: where a lead gives marks for the questions on a member's handed-in page, then sends them
/// (feedback design, 25 Dec 2026).
///
/// A box with a worth is a question. Each has Full, Half and None, which are the one-click marks, and a field for
/// any other number. The total adds itself. What is marked waits in the lead's drafts, which only leads can see, until
/// Send puts it in the member's Feedback notebook.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/feedback_records.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'side_panel.dart';

class MarkingPanel extends StatelessWidget {
  const MarkingPanel({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final questions = app.markingQuestions();
        final draft = app.markingDraft();
        final sent = app.markingSent();
        final marks = {for (final m in draft?.marks ?? const <FeedbackMark>[]) m.block: m};
        final total = draft?.total;
        final s = context.surfaces;
        return SidePanel(
          title: l.markingTitle,
          icon: Icons.rule,
          onClose: app.closeMarking,
          footer: questions.isEmpty
              ? null
              : Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: OnoteSpace.x5, vertical: OnoteSpace.x3),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                          '${l.markingTotal}  ${_n(total?.got ?? 0)} / ${_n(questions.fold<double>(0, (a, b) => a + (b.worth ?? 0)))}',
                          style: OnoteType.uiStrong.copyWith(color: s.textPrimary)),
                    ),
                    Text(sent ? l.markingSent : l.markingDraft,
                        style: OnoteType.caption.copyWith(color: s.textSecondary)),
                    const SizedBox(width: OnoteSpace.x3),
                    FilledButton(
                        onPressed: marks.isEmpty ? null : () => app.markingSend(),
                        child: Text(l.markingSend)),
                  ]),
                ),
          child: questions.isEmpty
              ? PanelEmpty(headline: l.markingTitle, body: l.markingEmpty)
              : ListView(
                  padding: const EdgeInsets.symmetric(vertical: OnoteSpace.x3),
                  children: [
                    for (var i = 0; i < questions.length; i++)
                      _Question(
                          app: app,
                          number: i + 1,
                          block: questions[i],
                          mark: marks[questions[i].id]),
                  ],
                ),
        );
      },
    );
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
