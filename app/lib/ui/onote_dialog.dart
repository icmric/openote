import 'package:flutter/material.dart';

import '../core/startup_trace.dart';
import '../l10n/l10n.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'submit_on_enter.dart';

/// Every Openote dialog opens through here (PLANNING "Consistency/UX":
/// "simple unobtrusive animations consistently … a little bounce when a
/// popup appears"). ONE transition — a quick fade with a slight scale
/// overshoot — rather than per-dialog choices that drift. 150 ms: present
/// enough to feel alive, short enough to never be waited on.
/// [growFrom], when given, is the GLOBAL point the dialog should appear to
/// grow out of — pass a tapped card's centre and the dialog reads as that
/// card opening ("the PDF viewer looking like it opens from the
/// thumbnail"). Omitted, the scale is centred.
Future<T?> showOnoteDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Offset? growFrom,
}) {
  StartupTrace.mark('dialog: asked');
  StartupTrace.markNextFrame('dialog: first frame');
  Alignment origin = Alignment.center;
  if (growFrom != null) {
    final size = MediaQuery.of(context).size;
    origin = Alignment(
      (growFrom.dx / size.width) * 2 - 1,
      (growFrom.dy / size.height) * 2 - 1,
    );
  }
  final fromPoint = growFrom != null;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: OnoteMotion.of(context, OnoteMotion.dialog),
    pageBuilder: (ctx, _, __) => builder(ctx),
    transitionBuilder: (ctx, anim, _, child) {
      // easeOutBack overshoots ~1% past full size — the "little bounce".
      // The reverse curve is a plain ease-in: a bounce on the way OUT
      // would read as the dialog resisting dismissal.
      final eased = CurvedAnimation(
          parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: CurvedAnimation(
            parent: anim, curve: Curves.easeOut, reverseCurve: Curves.easeIn),
        child: ScaleTransition(
          // From a point the growth is the whole story, so it starts small;
          // the centred default is a subtle settle.
          scale: Tween<double>(begin: fromPoint ? 0.75 : 0.94, end: 1)
              .animate(eased),
          alignment: origin,
          child: child,
        ),
      );
    },
  );
}

/// Room kept free at the right of a scrolling dialog body for its scroll bar:
/// the theme's 8 px bar, its 2 px margin, and a little air either side.
const double kDialogScrollGutter = 14;

/// The body of a dialog whose content can be taller than the dialog.
///
/// #42: *"the scrollbar collides with the controls"*. The app's scroll bar is
/// drawn OVER what it scrolls, and a dialog's switches and buttons run right to
/// its edge, so the bar sat on top of *Pull changes automatically* and the
/// *Use* buttons. Every dialog that scrolls had the same overlap; this keeps a
/// gutter for the bar in one place instead of in each of them. A dialog that
/// fits has no bar and so no gutter: its fields end where its buttons do.
class DialogScrollBody extends StatefulWidget {
  const DialogScrollBody({super.key, required this.child});

  final Widget child;

  @override
  State<DialogScrollBody> createState() => _DialogScrollBodyState();
}

class _DialogScrollBodyState extends State<DialogScrollBody> {
  final _scroll = ScrollController();
  bool _scrolls = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Only ever settles one way: the gutter makes the content narrower, so
  /// taller, and what already scrolled still does.
  bool _measured(ScrollMetricsNotification n) {
    final scrolls = n.metrics.maxScrollExtent > 0;
    if (n.depth == 0 && scrolls != _scrolls) {
      setState(() => _scrolls = scrolls);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: _measured,
        child: Scrollbar(
          controller: _scroll,
          // Shown whenever there is more to scroll. A desktop bar otherwise
          // appears only once scrolling starts, and then the one cue that a
          // dialog goes on is its last line cut in half — seen on the Sync
          // dialog at 1366 by 768. It has a gutter of its own, so it covers
          // nothing; a dialog that fits draws no bar at all.
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _scroll,
            padding: EdgeInsets.only(right: _scrolls ? kDialogScrollGutter : 0),
            child: widget.child,
          ),
        ),
      );
}

/// Says that the dialog below it is shown as a **page** of a management window
/// (style guide §7h-3), not as a dialog: [dialogOrPage] leaves out the frame,
/// the title and the buttons that only close it, and [DialogBody] fills the
/// page's width.
class InPage extends InheritedWidget {
  const InPage({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<InPage>() != null;

  @override
  bool updateShouldNotify(InPage oldWidget) => false;
}

/// Says that the page below it is one **section** of a longer page: it does
/// not scroll or fill the height by itself, it is as tall as what it holds and
/// the page around it scrolls (style guide §7h-3). Always inside [InPage].
class InSection extends InheritedWidget {
  const InSection({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<InSection>() != null;

  @override
  bool updateShouldNotify(InSection oldWidget) => false;
}

/// The button that does what a [dialogOrPage] is for. In a dialog it is the
/// Primary one; on a page it is Secondary, because the window around the page
/// has its own Primary button (style guide §7a.2b: one in a view).
FilledButton mainAction(BuildContext context,
        {required VoidCallback? onPressed, required Widget child}) =>
    InPage.of(context)
        ? FilledButton.tonal(onPressed: onPressed, child: child)
        : FilledButton(onPressed: onPressed, child: child);

/// An `AlertDialog`, or, inside [InPage], just its content with the actions
/// that remain (a dialog leaves out its closing buttons there) under it.
Widget dialogOrPage(BuildContext context,
    {required Widget title,
    required Widget content,
    List<Widget> actions = const [],
    MainAxisAlignment? actionsAlignment,
    // For a window whose main button is not a direct entry of [actions].
    VoidCallback? onSubmit}) {
  if (!InPage.of(context)) {
    return SubmitOnEnter(
        onSubmit: onSubmit ?? SubmitOnEnter.mainOf(context, actions),
        child: AlertDialog(
            title: title,
            content: content,
            actions: actions,
            actionsAlignment: actionsAlignment));
  }
  final section = InSection.of(context);
  return Column(
      mainAxisSize: section ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
    if (section) content else Expanded(child: content),
    if (actions.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 4,
            children: actions),
      ),
  ]);
}

/// What a dialog holds: a column [width] wide that scrolls, with room for its
/// bar, when there is more than fits.
///
/// Every window with a title, some rows and buttons at the foot is this, so
/// they share one width rule, one gutter and one way to show an [error].
class DialogBody extends StatelessWidget {
  const DialogBody(
      {super.key,
      required this.width,
      required this.children,
      this.stretch = false,
      this.loading = false,
      this.error});

  final double width;
  final List<Widget> children;

  /// Whether the rows are as wide as the window, for rows that end in a button.
  final bool stretch;

  /// Shows the spinner above [children], while what they show is on its way.
  final bool loading;

  /// What went wrong, in red under everything else; null shows nothing.
  final String? error;

  @override
  Widget build(BuildContext context) => SizedBox(
        // In a page of the server window it is as wide as the page.
        width: InPage.of(context) ? double.infinity : width,
        child: _scrolling(
          context,
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                stretch ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
            children: [
              if (loading) const DialogLoading(),
              ...children,
              if (error case final e?) DialogError(e),
            ],
          ),
        ),
      );

  /// A section of a longer page leaves the scrolling to that page.
  static Widget _scrolling(BuildContext context, Widget column) =>
      InSection.of(context) ? column : DialogScrollBody(child: column);
}

/// The name of a group of rows in a dialog.
class DialogHeading extends StatelessWidget {
  const DialogHeading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Text(text,
            style: OnoteType.small
                .quiet(context)
                .copyWith(fontWeight: FontWeight.w600)),
      );
}

/// A row about one thing in a dialog: a device, a person, a server. Its
/// [name], a small line or two under it, and what can be done at the end.
class DialogRow extends StatelessWidget {
  const DialogRow(this.name,
      {super.key,
      this.icon,
      this.lines = const [],
      this.actions = const []});
  final String name;
  final IconData? icon;

  /// Empty ones are left out.
  final List<String> lines;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final words = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(name,
              overflow: TextOverflow.ellipsis, style: OnoteType.uiStrong),
          for (final t in lines)
            if (t.isNotEmpty) Text(t, style: OnoteType.caption.quiet(context)),
        ]);
    return DialogSplit(
        icon: icon,
        words: words,
        wide: actions.length > 1,
        actions: actions);
  }
}

/// Words with what can be done about them at the end of the row. On a phone,
/// [wide] actions go under the words, which would have no room beside them.
class DialogSplit extends StatelessWidget {
  const DialogSplit(
      {super.key,
      required this.words,
      this.icon,
      this.wide = false,
      this.actions = const []});
  final Widget words;
  final IconData? icon;
  final bool wide;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) {
        final under = wide && box.maxWidth < 360;
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              if (icon != null) ...[
                Icon(icon,
                    size: OnoteIcon.md, color: context.surfaces.textSecondary),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: under
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            words,
                            const SizedBox(height: 4),
                            Wrap(
                                spacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: actions),
                          ])
                    : words,
              ),
              if (actions.isNotEmpty && !under) ...[
                const SizedBox(width: 8),
                ...actions,
              ],
            ]),
          ),
        );
      });
}

/// What went wrong, in red, under what it is about.
class DialogError extends StatelessWidget {
  const DialogError(this.text, {super.key, this.top = 12});
  final String text;

  /// The space above it.
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top),
        child: Text(text, style: OnoteType.small.danger(context)),
      );
}

/// The small turning ring that says something is under way.
class WorkingRing extends StatelessWidget {
  const WorkingRing({super.key, this.size = 16});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: size, child: const CircularProgressIndicator(strokeWidth: 2));
}

/// A [WorkingRing] in the middle, where the rows will be.
class DialogLoading extends StatelessWidget {
  const DialogLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
      padding: EdgeInsets.all(16), child: Center(child: WorkingRing()));
}

/// A switch in a dialog, with a line of [hint] under its [title] when it
/// needs one.
class DialogSwitch extends StatelessWidget {
  const DialogSwitch(
      {super.key,
      required this.title,
      required this.value,
      required this.onChanged,
      this.hint,
      this.action});
  final String title;
  final String? hint;
  final bool value;

  /// A button before the switch, for something there is only while it is on.
  final Widget? action;

  /// Null while it cannot be changed.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final words = Text(title, style: OnoteType.ui);
    final under =
        hint == null ? null : Text(hint!, style: OnoteType.caption.quiet(context));
    final button = action;
    return SwitchListTile(
      value: value,
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: button == null
          ? words
          : Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [words, if (under != null) under])),
              const SizedBox(width: 8),
              button,
            ]),
      subtitle: button == null ? under : null,
      onChanged: onChanged,
    );
  }
}

/// A one-field prompt — "New notebook", "Rename". Returns the
/// trimmed text, or null when it was cancelled or left empty.
///
/// **The controller belongs to the dialog's own [State], and that is the whole
/// reason this exists.** The obvious spelling is to make one beside the await
/// and dispose it after:
///
/// ```dart
/// final c = TextEditingController();
/// try {
///   return await showOnoteDialog<String>(... TextField(controller: c) ...);
/// } finally {
///   c.dispose();
/// }
/// ```
///
/// That is wrong, and it is what made creating a notebook crash the app. The
/// future returned by a dialog completes the moment the route is POPPED, and
/// the 150 ms exit transition above runs *after* that — so the `TextField` is
/// still mounted, still animating out, and still being rebuilt. Its next
/// rebuild re-subscribes to `Listenable.merge([focusNode, controller])`, and
/// `addListener` on a disposed controller throws "A TextEditingController was
/// used after being disposed". The framework abandons that update half-done,
/// and when the route finally leaves the overlay an `InheritedElement` is
/// deactivated with dependents still registered — `'_dependents.isEmpty': is
/// not true`, full screen, on top of the app. The user saw only that last
/// assertion, several frames downstream of the actual mistake.
///
/// Owning the controller in the dialog's State ties its lifetime to the
/// widget's instead of to the await, so it cannot be disposed while anything
/// can still build with it. Every text prompt goes through here so the trap
/// has one place to not be in.
Future<String?> promptForText(
  BuildContext context, {
  required String title,
  required String okLabel,
  String? hintText,
}) async {
  final v = await showOnoteDialog<String>(
    context: context,
    builder: (_) =>
        _TextPrompt(title: title, okLabel: okLabel, hintText: hintText),
  );
  final t = v?.trim();
  return (t == null || t.isEmpty) ? null : t;
}

class _TextPrompt extends StatefulWidget {
  const _TextPrompt(
      {required this.title, required this.okLabel, this.hintText});

  final String title;
  final String okLabel;
  final String? hintText;

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  final TextEditingController _ctl = TextEditingController();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          controller: _ctl,
          autofocus: true,
          decoration: InputDecoration(hintText: widget.hintText),
          onSubmitted: (s) => Navigator.pop(context, s),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(L.of(context).commonCancel)),
          FilledButton(
              onPressed: () => Navigator.pop(context, _ctl.text),
              child: Text(widget.okLabel)),
        ],
      );
}

/// Ask before doing something, in the one shape every confirmation takes: a
/// title that is the question, a sentence saying what will happen to *this*
/// thing, Cancel on the left and the action, named, on the right — red when
/// it deletes. True only when the action was chosen.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  bool danger = false,
}) async {
  final ok = await showOnoteDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(L.of(ctx).commonCancel)),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: OnoteColors.danger)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok == true;
}
