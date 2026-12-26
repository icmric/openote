/// **Feedback**: what a lead said about a page, read beside the page (feedback design, 25 Dec 2026).
///
/// A member sees the decision, the total and each note; pressing a note scrolls to and selects what it is about.
/// A suggestion has Use this, which makes the change on their own page as their own edit. After Changes needed they
/// can Resubmit. A lead sees the same list in the marking panel, with Used or Open on each suggestion.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/feedback_records.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'icon_tap.dart';
import 'side_panel.dart';

/// A decision's word. A mark and a word, never a colour alone (style guide §3.9).
String decisionWord(L l, FeedbackDecision d) => switch (d) {
      FeedbackDecision.approved => '✓ ${l.decisionApproved}',
      FeedbackDecision.rejected => '✗ ${l.decisionRejected}',
      FeedbackDecision.changesNeeded => l.decisionChanges,
      _ => l.decisionPending,
    };

class FeedbackPanel extends StatelessWidget {
  const FeedbackPanel({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final page = app.pageId;
        final nb = app.notebookId;
        final shown = page == null ? null : app.feedbackShown(page);
        final src = page == null ? null : app.feedbackSourceFor(page);
        final result = shown?.latest;
        final decision = result?.decision;
        final canResubmit = decision == FeedbackDecision.changesNeeded &&
            page != null &&
            nb != null;
        return SidePanel(
          title: l.feedbackTitle,
          icon: Icons.rate_review_outlined,
          onClose: () => app.togglePanel(SidePanelKind.feedback),
          footer: !canResubmit
              ? null
              : Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: OnoteSpace.x5, vertical: OnoteSpace.x3),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                        onPressed: () => app.feedbackResubmit(nb, page),
                        child: Text(l.feedbackResubmit)),
                  ),
                ),
          child: shown == null || (shown.notes.isEmpty && result == null)
              ? PanelEmpty(headline: l.feedbackTitle, body: l.feedbackEmpty)
              : ListView(
                  padding: const EdgeInsets.symmetric(vertical: OnoteSpace.x3),
                  children: [
                      if (decision != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: OnoteSpace.x5,
                              vertical: OnoteSpace.x2),
                          child: Text(decisionWord(l, decision),
                              style: OnoteType.uiStrong
                                  .copyWith(color: s.textPrimary)),
                        ),
                      if (result != null && nb != null && page != null)
                        for (final q in app.questionMarks(nb, page, result))
                          if (q.mark != null)
                            InkWell(
                              mouseCursor: SystemMouseCursors.click,
                              onTap: () =>
                                  app.jumpToBlock(q.block.id, smooth: true),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: OnoteSpace.x5,
                                    vertical: OnoteSpace.x2),
                                child: Row(children: [
                                  Expanded(
                                      child: Text(
                                          '${l.markingQuestion} ${q.number}',
                                          style: OnoteType.ui.copyWith(
                                              color: s.textPrimary))),
                                  Text(
                                      '${_n(q.mark!.got)} / ${_n(q.mark!.of)}',
                                      style: OnoteType.ui
                                          .copyWith(color: s.textPrimary)),
                                ]),
                              ),
                            ),
                      if (result != null && result.marks.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: OnoteSpace.x5,
                              vertical: OnoteSpace.x2),
                          child: Text(
                              '${l.markingTotal}  ${_n(result.total.got)} / ${_n(result.total.of)}',
                              style: OnoteType.uiStrong
                                  .copyWith(color: s.textPrimary)),
                        ),
                      NotesList(
                          app: app,
                          notes: shown.notes,
                          nb: src?.nb ?? '',
                          lead: false),
                    ]),
        );
      },
    );
  }
}

String _n(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// The notes on a page, one line each. Pressing one shows what it is about.
class NotesList extends StatelessWidget {
  const NotesList(
      {super.key,
      required this.app,
      required this.notes,
      required this.nb,
      required this.lead});
  final AppState app;
  final List<FeedbackNote> notes;
  final String nb;
  final bool lead;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final pageNb = lead ? app.markingTarget?.nb : app.notebookId;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final n in notes)
        InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: () => app.feedbackShow(n),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: OnoteSpace.x5, vertical: OnoteSpace.x3),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (n.by.isNotEmpty)
                Text(n.by,
                    style: OnoteType.caption.copyWith(color: s.textSecondary)),
              if (n.text.isNotEmpty)
                Row(children: [
                  Expanded(
                      child: Text(n.text,
                          style: OnoteType.ui.copyWith(
                              color: s.textPrimary,
                              decoration: !lead && app.feedbackDone(n.id)
                                  ? TextDecoration.lineThrough
                                  : null))),
                  // Done is the reader's own tick, kept on their device.
                  if (!lead)
                    IconTap(
                      icon: app.feedbackDone(n.id)
                          ? Icons.check_circle
                          : Icons.check_circle_outline,
                      label: l.feedbackDone,
                      selected: app.feedbackDone(n.id),
                      onPressed: () =>
                          app.feedbackSetDone(n.id, !app.feedbackDone(n.id)),
                    ),
                ]),
              if (n.kind == 'suggest' && n.replace != null)
                Padding(
                  padding: const EdgeInsets.only(top: OnoteSpace.x1),
                  child: Row(children: [
                    Expanded(
                        child: Text('${n.anchor.quote ?? ''} → ${n.replace!}',
                            style:
                                OnoteType.ui.copyWith(color: s.textPrimary))),
                    Builder(builder: (context) {
                      final used = app.suggestionUsed(pageNb ?? '', n);
                      if (lead) {
                        return Text(used ? l.feedbackUsed : l.feedbackOpen,
                            style: OnoteType.caption
                                .copyWith(color: s.textSecondary));
                      }
                      return used
                          ? Text(l.feedbackUsed,
                              style: OnoteType.caption
                                  .copyWith(color: s.textSecondary))
                          : FilledButton.tonal(
                              onPressed: () => app.feedbackUse(n),
                              child: Text(l.feedbackUse));
                    }),
                  ]),
                ),
            ]),
          ),
        ),
    ]);
  }
}
