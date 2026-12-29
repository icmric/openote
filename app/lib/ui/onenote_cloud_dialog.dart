/// **"Bring a notebook over from OneNote"** — two ways in, and neither is
/// hidden behind the other.
///
/// ## Why there are two
///
/// The owner: *"i know many users wouldnt be comfortable with signing into
/// their microsoft account either to transfer it, so i want to make it clear
/// there is another option."*
///
/// That is a reasonable thing not to be comfortable with, and an import route
/// that assumes everyone will sign in is one that quietly turns those people
/// away. So both routes are on the first screen, side by side, described by
/// what they cost rather than by how they work:
///
///  * **Sign in** — nothing to export, works on any computer, but cannot
///    carry handwriting, because Graph's HTML has no representation of a
///    stroke.
///  * **A file you exported** — no account involved at all, and handwriting
///    comes with it, but you need OneNote on Windows to make the file.
///
/// Neither is "advanced". A person picks on the trade-off that matters to
/// them, which is the only honest way to present a choice where each option
/// genuinely wins at something.
///
/// ## Why it is not cluttered
///
/// One screen at a time, and the screen you are on shows only its own
/// question. Choosing a route replaces the choice rather than adding to it —
/// so the notebook list is a list of notebooks, not a list of notebooks
/// underneath the thing you already decided.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../export/onenote_queue.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart' show graphProblemIn;
import '../onenote/graph_auth.dart';
import '../onenote/graph_client.dart';
import '../onenote/link_browser.dart';
import '../onenote/link_browser_factory.dart';
import '../onenote/share_files.dart';
import '../onenote/share_import.dart';
import '../onenote/share_link.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'choice_card.dart';
import '../onenote/class_notebook.dart';
import '../features.dart';
import 'send_class_dialog.dart' show showSendClassDialog;
import '../export/import_job.dart' show ImportJobState;
import 'class_found_dialog.dart';
import 'notebook_details.dart' show detailsHeading;
import 'notebook_manager.dart';
import 'onote_dialog.dart';
import 'toast.dart';

/// Show the picker. Returns once an import has been STARTED, not finished.
Future<void> showOneNoteCloudDialog(BuildContext context, AppState app) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => _OneNoteDialog(app: app),
    );

/// A browser stand-in for tests.
@visibleForTesting
PublicLinkSession Function()? debugLinkSession;

class _OneNoteDialog extends StatefulWidget {
  const _OneNoteDialog({required this.app});
  final AppState app;

  @override
  State<_OneNoteDialog> createState() => _OneNoteDialogState();
}

class _OneNoteDialogState extends State<_OneNoteDialog> {
  // The page the browser shows after signing in speaks the reader's language.
  late final _auth = GraphAuth(words: L.of(context));
  bool _busy = false;
  PublicLinkStage _stage = PublicLinkStage.opening;
  int _stageDone = 0;
  int _stageTotal = 0;
  int _stageBytes = 0;
  int _stageTotalBytes = 0;

  /// When the link import last moved: any new step, file or bytes. Past
  /// fifteen seconds without one, the screen says it is still going but slow.
  DateTime _lastMove = DateTime.now();
  bool _slow = false;
  Timer? _slowWatch;
  PublicLinkSession? _session;
  bool _linkBusy = false;

  /// The last thing tried was a link, and it failed: offer to run it again.
  bool _linkFailed = false;
  String? _error;
  String? _errorDetail;

  /// Null until a sign-in has produced one. Non-null means the dialog has
  /// moved on to its second screen.
  List<GraphNotebook>? _notebooks;

  /// The ticked notebooks, by OneNote id (owner, 1 Dec: tick several rather
  /// than one at a time).
  final Set<String> _picked = {};

  /// With two or more ticked: one new notebook rather than one each. Off to
  /// start with, so nothing is merged unless asked.
  bool _asOne = false;
  final _mergeName = TextEditingController();
  final _link = TextEditingController();

  @override
  void initState() {
    super.initState();
    _mergeName.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    // A sign-in still waiting for the browser stops listening when the dialog
    // goes (it held its port open for up to five minutes). One already past
    // the browser (an import started from here) is not touched.
    _auth.cancelSignIn();
    _slowWatch?.cancel();
    // Closing the dialog while a link is being read stops the hidden window.
    final linkSession = _session;
    _session = null;
    if (linkSession != null) unawaited(linkSession.close());
    _mergeName.dispose();
    _link.dispose();
    super.dispose();
  }

  bool get _canImport =>
      _picked.isNotEmpty &&
      (_picked.length < 2 || !_asOne || _mergeName.text.trim().isNotEmpty);

  // **The route choice is always shown first.**
  //
  // This used to jump straight to the notebook list whenever a sign-in was
  // remembered, on the reasoning that pressing "sign in" again is a wasted
  // click. It cost more than it saved: the file route became unreachable —
  // *"brings up my notebook list rather than letting me manually import"* —
  // and so did changing account, because both live on the screen it skipped.
  //
  // The remembered sign-in is not wasted. It means the Continue button needs
  // no browser at all: press it and the list is simply there.

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
      _errorDetail = null;
    });
    try {
      await _auth.signIn();
      // Cancel is always enabled, so the dialog may be gone by now (#108).
      if (!mounted) return;
      await _load();
    } on GraphAuthException catch (e) {
      _fail(e.message, e.details);
    }
  }


  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final client =
        GraphClient(token: _auth.accessToken, words: L.of(context));
    try {
      final found = await client.notebooks();
      if (mounted) {
        setState(() {
          _busy = false;
          _notebooks = found;
        });
      }
    } on GraphException catch (e) {
      _fail(e.message, e.details);
    } on GraphAuthException catch (e) {
      _fail(e.message, e.details);
    } finally {
      client.close();
    }
  }

  String _linkStageText(L l) => switch (_stage) {
        PublicLinkStage.opening => l.linkStageOpening,
        PublicLinkStage.waiting => l.linkStageWaiting,
        PublicLinkStage.listing => l.linkStageListing,
        PublicLinkStage.downloading => l.linkStageDownloading(
            (_stageDone + 1).clamp(1, _stageTotal < 1 ? 1 : _stageTotal),
            _stageTotal),
        PublicLinkStage.reading => l.linkStageReading(
            (_stageDone + 1).clamp(1, _stageTotal < 1 ? 1 : _stageTotal),
            _stageTotal),
      };

  /// The second line under the step: how much has come, or that it is slow.
  String? _linkStageNote(L l) {
    if (_slow) return l.linkStageSlow;
    if (_stage == PublicLinkStage.downloading && _stageTotalBytes > 0) {
      const mb = 1024 * 1024;
      return l.linkAmountOf(
          (_stageBytes / mb).round(), (_stageTotalBytes / mb).round());
    }
    return null;
  }

  void _linkMoved() {
    _lastMove = DateTime.now();
    if (_slow) _slow = false;
  }

  /// [problem] is a `GraphProblem`'s name; the sentence is the reader's.
  void _fail(String problem, String? detail) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _linkBusy = false;
      _error = graphProblemIn(L.of(context), problem, details: detail);
      _errorDetail = detail;
      _linkFailed = true;
    });
  }

  /// Sign in, or go straight to the list when there is a sign-in to reuse.
  Future<void> _continue() async {
    if (_auth.hasStoredSignIn) {
      await _load();
      // A refresh token that has expired drops us back here rather than into
      // a dead end; the card will now say "sign in" because the stored one is
      // gone.
      if (mounted && _notebooks == null && _error != null) setState(() {});
      return;
    }
    await _signIn();
  }

  /// **Import from a pasted link.** No sign-in: the link is opened as a guest
  /// in a hidden browser window (see `link_browser.dart`), the notebook's
  /// files come back, and the ordinary import takes over. A link that asks
  /// for a sign-in is refused, never worked around. The link is never logged
  /// or kept.
  Future<void> _importLink() async {
    final link = parseShareLink(_link.text);
    if (link == null) {
      _fail(GraphProblem.linkNotUnderstood.name, null);
      return;
    }
    final app = widget.app;
    final root = Navigator.of(context, rootNavigator: true).context;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l = L.of(context);
    setState(() {
      _busy = true;
      _linkBusy = true;
      _linkFailed = false;
      _stage = PublicLinkStage.opening;
      _error = null;
      _errorDetail = null;
    });
    final session = (debugLinkSession ?? newPublicLinkSession)();
    _session = session;
    _lastMove = DateTime.now();
    _slow = false;
    _slowWatch?.cancel();
    _slowWatch = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_linkBusy) return;
      final slow = DateTime.now().difference(_lastMove) >
          const Duration(seconds: 15);
      if (slow != _slow) setState(() => _slow = slow);
    });
    try {
      final done = await importPublicLinkNotebook(app, session, link,
          onStage: (stage,
              {int done = 0, int total = 0, int bytes = 0, int totalBytes = 0}) {
        if (!mounted) return;
        final moved = stage != _stage ||
            done != _stageDone ||
            bytes != _stageBytes;
        if (moved) _linkMoved();
        setState(() {
          _stage = stage;
          _stageDone = done;
          _stageTotal = total;
          _stageBytes = bytes;
          _stageTotalBytes = totalBytes;
        });
      });
      if (!mounted) return;
      if (done.job == null) {
        setState(() {
          _busy = false;
          _linkBusy = false;
        });
        messenger?.showToast(SnackBar(content: Text(l.nbImportBusy)));
        return;
      }
      if (root.mounted) Navigator.of(context).pop();
      if (done.hidden > 0) {
        messenger?.showToast(SnackBar(content: Text(l.oneNoteLinkPartHidden)));
      }
    } on ShareFilesException catch (e) {
      _linkBusy = false;
      // stays-english: technical detail, under Details (advanced) and in logs
      _fail(e.problem.name, e.step);
    } finally {
      _slowWatch?.cancel();
      _session = null;
      await session.close();
    }
  }

  void _useAnotherAccount() {
    _auth.signOut();
    setState(() {
      _notebooks = null;
      _error = null;
    });
    _signIn();
  }

  Future<void> _chooseFile() async {
    final messenger = ScaffoldMessenger.of(context);
    // The root's context: a section's progress shows over the app, after this
    // window has closed.
    final root = Navigator.of(context, rootNavigator: true).context;
    Navigator.of(context).pop();
    await importOneNoteExportWithFeedback(root, widget.app, messenger);
  }

  /// Any trouble looking is not a reason to stop. Null when the person said no. Otherwise whether it is a class notebook.
  Future<bool?> _classLookOk(
      BuildContext root, AppState app, GraphNotebook n) async {
    ClassNotebookShape? shape;
    final client = GraphClient(token: _auth.accessToken, words: app.strings);
    try {
      final top = <String>{
        for (final r in await client.sections(n.id))
          if (r.groupPath.isNotEmpty) r.groupPath.split('/').first
      };
      // With class features off (lib/features.dart) a class notebook comes in as any other notebook does.
      shape = Features.classes ? detectClassNotebook(top) : null;
    } catch (_) {
      shape = null;
    } finally {
      client.close();
    }
    if (shape == null || !root.mounted) return false;
    return await confirmClassNotebook(root, shape) ? true : null;
  }

  /// Start the import of what is ticked, then close. One notebook goes as
  /// it always has; several go through the queue, which says what became of
  /// them in a notice when it is over.
  Future<void> _import() async {
    final list = [
      for (final n in _notebooks ?? const <GraphNotebook>[])
        if (_picked.contains(n.id)) n
    ];
    if (list.isEmpty) return;
    final app = widget.app;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l = L.of(context);
    final mergeInto =
        list.length > 1 && _asOne ? _mergeName.text.trim() : null;
    final root = Navigator.of(context, rootNavigator: true).context;
    Navigator.of(context).pop();
    if (list.length == 1) {
      // A class notebook is shown before it is saved. One look at the group
      // names, no pages: a failed look just carries on as an ordinary import.
      final look = await _classLookOk(root, app, list.single);
      if (look == null) return;
      final classFound = look;
      final job =
          await app.importFromOneNoteCloud(auth: _auth, notebook: list.single);
      // One flow: when a class notebook has come in whole and this person leads a team, the window that sends it
      // there opens by itself. Cancel keeps it on this device, as an import always did.
      if (job != null && classFound) {
        void offer() {
          final nb = job.notebookId;
          if (job.state != ImportJobState.done || nb == null) return;
          job.removeListener(offer);
          if (root.mounted &&
              app.classShapeOf(nb) != null &&
              app.leadTeams().isNotEmpty) {
            showSendClassDialog(root, app, nb);
          }
        }

        job.addListener(offer);
      }
      return;
    }
    final r = await importOneNoteNotebooks(app,
        auth: _auth, notebooks: list, mergeInto: mergeInto);
    final names = [for (final n in list) n.name];
    final String? text;
    if (r.stoppedAt != null) {
      text = mergeInto != null
          ? l.oneNoteNotMerged(r.stoppedAt!)
          : l.oneNoteQueueStopped(r.stoppedAt!);
    } else if (r.merge case final m?) {
      text = m.merged.length == names.length
          ? l.mergeToast(m.targetTitle)
          : l.oneNoteMergeFailed;
    } else {
      text = null;
    }
    if (text != null) messenger?.showToast(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final picking = _notebooks != null;
    return AlertDialog(
      title: Text(picking ? l.oneNotePickTitle : l.oneNoteCloudTitle,
          style: OnoteType.title),
      content: SizedBox(
        width: 460,
        child: AnimatedSize(
          duration: OnoteMotion.standard,
          curve: OnoteMotion.curve,
          alignment: Alignment.topCenter,
          // The list screen scrolls: a long list with the merge choice
          // under it is taller than a small window.
          child: picking
              ? DialogScrollBody(child: _pickNotebook(l))
              : _chooseRoute(l),
        ),
      ),
      actions: [
        // On BOTH screens when there is a sign-in to change. It used to be on
        // the list only, so somebody who landed there with the wrong account
        // could see the wrong notebooks and somebody who never got that far
        // had no way to switch at all.
        if (_auth.hasStoredSignIn)
          TextButton(
            onPressed: _busy ? null : _useAnotherAccount,
            // What replaces showing the signed-in email address. Openote
            // deliberately never learns who anybody is, so the answer to
            // "wrong account" is to change it rather than to read it back.
            child: Text(l.oneNoteCloudOther),
          ),
        if (picking)
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _notebooks = null;
                      _error = null;
                    }),
            child: Text(l.commonBack),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.commonCancel),
        ),
        if (picking && (_notebooks?.isNotEmpty ?? false))
          FilledButton(
            key: const ValueKey('onenote-import'),
            onPressed: _busy || !_canImport ? null : _import,
            child: Text(l.oneNoteImport),
          ),
      ],
    );
  }

  /// Screen one: the two ways in.
  Widget _chooseRoute(L l) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // **The file route first, for now.**
          //
          // Signing in is the better answer for most people and on two of the
          // three platforms it is the ONLY answer — but it is new, it depends
          // on a service that throttles, and the owner has watched it stumble.
          // Until it has been in more hands than one, the route with years of
          // use behind it goes first and the new one is marked as new.
          //
          // This is a temporary ordering, not a verdict. Everything the
          // sign-in route does better — no export, subpage nesting,
          // attachments, internal links, working at all on a Mac — is still
          // true, and the day the throttling behaviour is understood well
          // enough to promise, these two swap back.
          _RouteCard(
            title: l.oneNoteFileTitle,
            body: l.oneNoteFileBody,
            icon: Icons.folder_open_outlined,
            enabled: !_busy,
            onTap: _chooseFile,
          ),
          const SizedBox(height: OnoteSpace.x3),
          _RouteCard(
            // Untranslated on purpose: "BETA" is not a word anybody
            // translates, and a made-up local equivalent would be less clear
            // than the English one everybody already knows.
            // stays-english: BETA is the same tag in every language
            title: '${_auth.hasStoredSignIn ? l.oneNoteCloudContinue : l.oneNoteCloudSignIn} (BETA)',
            body: l.oneNoteSignInBody,
            // **Which accounts work, before anyone tries.** A school or work
            // account usually needs its IT team to allow the app, and most
            // won't (owner, 1 Dec 2026: "make it clear that personal accounts
            // will work"). Two short lines, where there used to be four.
            note: l.oneNoteSignInNote,
            icon: Icons.cloud_outlined,
            enabled: !_busy,
            onTap: _continue,
          ),
          const SizedBox(height: OnoteSpace.x3),
          Row(children: [
            Expanded(
              child: TextField(
                key: const ValueKey('onenote-link'),
                controller: _link,
                enabled: !_busy,
                onSubmitted: (_) => _importLink(),
                decoration: InputDecoration(
                    isDense: true,
                    border: const OutlineInputBorder(),
                    hintText: l.oneNoteLinkHint),
              ),
            ),
            const SizedBox(width: OnoteSpace.x3),
            OutlinedButton(
              key: const ValueKey('onenote-link-go'),
              onPressed: _busy ? null : _importLink,
              child: Text(l.oneNoteImport),
            ),
          ]),
          if (_busy)
            _working(_linkBusy ? _linkStageText(l) : l.oneNoteCloudSigningIn,
                note: _linkBusy ? _linkStageNote(l) : null),
          if (_error != null) _problem(),
        ],
      );

  /// Screen two: which notebook.
  Widget _pickNotebook(L l) {
    final list = _notebooks!;
    final s = context.surfaces;
    if (list.isEmpty && !_busy) {
      return Text(l.oneNoteCloudEmpty,
          style: OnoteType.ui.copyWith(color: s.textSecondary));
    }
    final all = list.isNotEmpty && list.every((n) => _picked.contains(n.id));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Select all, for more than three; Clear once everything is ticked.
        if (list.length > 3)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('onenote-all'),
              onPressed: _busy
                  ? null
                  : () => setState(() => all
                      ? _picked.clear()
                      : _picked.addAll([for (final n in list) n.id])),
              child: Text(all ? l.oneNoteClearAll : l.oneNoteSelectAll),
            ),
          ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 300),
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: list.length,
            itemBuilder: (_, i) => _NotebookRow(
              notebook: list[i],
              ticked: _picked.contains(list[i].id),
              onChanged: _busy
                  ? null
                  : (v) => setState(() => v
                      ? _picked.add(list[i].id)
                      : _picked.remove(list[i].id)),
            ),
          ),
        ),
        if (_picked.length > 1) ...[
          const SizedBox(height: OnoteSpace.x5),
          detailsHeading(context, l.oneNoteBringAs),
          const SizedBox(height: OnoteSpace.x3),
          RadioGroup<bool>(
            groupValue: _asOne,
            onChanged: (v) {
              if (v != null) setState(() => _asOne = v);
            },
            child: Column(children: [
              ChoiceCard<bool>(
                tileKey: const ValueKey('onenote-separate'),
                value: false,
                selected: !_asOne,
                title: l.oneNoteSeparate,
                line: l.oneNoteSeparateLine,
              ),
              ChoiceCard<bool>(
                tileKey: const ValueKey('onenote-as-one'),
                value: true,
                selected: _asOne,
                title: l.oneNoteAsOne,
                line: l.oneNoteAsOneLine,
              ),
            ]),
          ),
          if (_asOne)
            TextField(
              key: const ValueKey('onenote-merge-name'),
              controller: _mergeName,
              autofocus: true,
              decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(),
                  hintText: l.mergeNameHint),
            ),
        ],
        if (_busy) _working(l.oneNoteCloudLoading),
        if (_error != null) _problem(),
      ],
    );
  }

  Widget _working(String label, {String? note}) => Padding(
        padding: const EdgeInsets.only(top: OnoteSpace.x5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: WorkingRing(size: 14),
          ),
          const SizedBox(width: OnoteSpace.x4),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: OnoteType.small
                        .copyWith(color: context.surfaces.textSecondary)),
                if (note != null)
                  Text(note,
                      key: const ValueKey('onenote-link-note'),
                      style: OnoteType.small
                          .copyWith(color: context.surfaces.textSecondary)),
              ],
            ),
          ),
        ]),
      );

  Widget _problem() => Padding(
        padding: const EdgeInsets.only(top: OnoteSpace.x5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_error!,
                style: OnoteType.small.copyWith(color: context.surfaces.danger)),
            if (_errorDetail != null) ...[
              const SizedBox(height: OnoteSpace.x2),
              // The technical half stays behind the plain sentence, the way
              // every other failure in this app reports itself.
              SelectableText(_errorDetail!,
                  style: OnoteType.caption
                      .copyWith(color: context.surfaces.textSecondary)),
            ],
            if (_linkFailed && !_busy)
              Padding(
                padding: const EdgeInsets.only(top: OnoteSpace.x2),
                child: TextButton(
                  key: const ValueKey('onenote-link-retry'),
                  onPressed: _importLink,
                  child: Text(L.of(context).linkTryAgain),
                ),
              ),
          ],
        ),
      );
}

/// One way in, described by what it costs.
class _RouteCard extends StatelessWidget {
  const _RouteCard({
    required this.title,
    required this.body,
    required this.icon,
    required this.onTap,
    this.note,
    this.enabled = true,
  });

  final String title;
  final String body;

  /// The smaller print underneath — a caveat, never a second sentence of the
  /// same thought.
  final String? note;
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Opacity(
      opacity: enabled ? 1 : OnoteAlpha.disabled,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: OnoteRadius.mdAll,
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.all(OnoteSpace.x5),
          decoration: BoxDecoration(
            color: s.chrome2,
            borderRadius: OnoteRadius.mdAll,
            border: Border.all(color: s.border),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: OnoteIcon.lg, color: s.textSecondary),
            const SizedBox(width: OnoteSpace.x5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style:
                          OnoteType.uiStrong.copyWith(color: s.textPrimary)),
                  const SizedBox(height: OnoteSpace.x1),
                  Text(body,
                      style: OnoteType.small
                          .copyWith(color: s.textSecondary, height: 1.4)),
                  if (note != null) ...[
                    const SizedBox(height: OnoteSpace.x2),
                    Text(note!,
                        style: OnoteType.caption
                            .copyWith(color: s.textSecondary, height: 1.4)),
                  ],
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _NotebookRow extends StatelessWidget {
  const _NotebookRow(
      {required this.notebook, required this.ticked, this.onChanged});
  final GraphNotebook notebook;
  final bool ticked;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Padding(
      padding: const EdgeInsets.only(bottom: OnoteSpace.x2),
      child: Material(
        color: s.chrome2,
        shape: RoundedRectangleBorder(
          borderRadius: OnoteRadius.mdAll,
          side: BorderSide(color: s.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: CheckboxListTile(
          key: ValueKey('onenote-nb-${notebook.id}'),
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          value: ticked,
          onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
          title: Text(notebook.name,
              style: OnoteType.uiStrong.copyWith(color: s.textPrimary),
              overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
