import 'package:flutter/material.dart';

import '../core/focus_claim.dart';
import '../editor/wrap_selection.dart';
import '../l10n/l10n.dart';
import '../l10n/planner_words.dart' show clockIn, dayFullYearIn;
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';

/// In-page title band (OneNote-style): the title and date live at the top of
/// the page itself, editable in place — no menu. Rendered in page-space so it
/// pans and zooms with the page. Bound to the page node, not a Block.
class PageTitleView extends StatefulWidget {
  const PageTitleView(
      {super.key,
      required this.app,
      required this.width,
      this.readOnly = false});
  final AppState app;
  final double width;

  /// Shown, never edited: the page of a notebook this device can only read.
  final bool readOnly;

  @override
  State<PageTitleView> createState() => _PageTitleViewState();
}

class _PageTitleViewState extends State<PageTitleView> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _editing = false;
  // The page this title is bound to while editing. Captured at edit start so a
  // commit during teardown targets the right page even if app.pageId has
  // already advanced to the next page (the widget is keyed by page id).
  String? _editingPageId;

  TreeNode? get _page => widget.app.node(widget.app.pageId ?? '');

  /// Write the in-flight title back to the page it belongs to.
  void _commitTo(String pageId) {
    // page gone — nothing to rename
    if (widget.app.node(pageId) == null) return;
    final t = _controller.text.trim();
    widget.app.renameNode(
        pageId, t.isEmpty ? widget.app.strings.defaultPageName : t);
  }

  @override
  void dispose() {
    // Commit any in-flight title before teardown. Navigation that isn't a
    // pointer-blur (wiki-link tap, find jump) disposes this widget mid-edit;
    // without this the typed title would be lost — the same "commit on
    // transition, not focus" lesson as the F-3 body-text fix.
    if (_editing && _editingPageId != null) {
      _commitTo(_editingPageId!);
      widget.app.titleEditing = false; // clear without notify (disposing)
    }
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startEdit() {
    final page = _page;
    if (page == null || widget.readOnly) return;
    _editingPageId = page.id;
    _controller.text = isDefaultPageName(page.title) ? '' : page.title;
    // **Clicking the title is clicking out of whatever was being typed into.**
    // Leaving the paragraph as the editing block left its editor built, and
    // the standing keyboard claim an editor registers from `build` fires on
    // the frame this field appears in — so the band grew and the caret
    // stayed where it was. Also what a student means by it: the page title is
    // not part of the page's content, and nothing on the page stays picked up
    // while you retitle it.
    widget.app.select(null);
    widget.app.setTitleEditing(true);
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // `claimKeyboard`, not a bare `requestFocus`: a paragraph's standing
      // claim runs later in this same frame and would take the keyboard
      // straight back, which is what made this take two clicks. The whole
      // sequence is in `core/focus_claim.dart`.
      claimKeyboard(_focus);
      _controller.selection =
          TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
    });
  }

  void _commit() {
    _commitTo(_editingPageId ?? _page?.id ?? '');
    _editingPageId = null;
    widget.app.setTitleEditing(false);
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final page = _page;
    if (page == null) return const SizedBox.shrink();

    // New page → drop the cursor straight into the title (OneNote behaviour).
    if (!_editing &&
        !widget.readOnly &&
        widget.app.pendingTitleEdit == page.id) {
      widget.app.pendingTitleEdit = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startEdit();
      });
    }

    final titleColor = context.surfaces.textStrong;
    final titleStyle = TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w600,
      height: 1.1,
      color: titleColor,
    );
    final isPlaceholder = isDefaultPageName(page.title);

    return SizedBox(
      width: widget.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // **The title claims its own pointer.**
          //
          // v1.0.2 item 6: *"A page title cannot be edited once you are on
          // the page — the caret lands and jumps back out."* It was never a
          // focus claim. The canvas's select handler is a translucent
          // `Listener` above everything and runs on the SAME pointer as this
          // band's `GestureDetector` — winning a gesture arena means nothing
          // to a raw pointer listener — so one tap both opened the title AND
          // ran the canvas's click-on-empty-page rule, which makes a new text
          // box and gives IT the keyboard. The title field was left open,
          // empty and unfocused beside a fresh paragraph collecting the
          // typing. Measured: `holder=paragraph, titleEditing=true,
          // blocks=[…, 'Photosynthesis']`.
          //
          // `claimedPointers` is the mechanism the scroll bar and the
          // selection buttons already use for exactly this collision.
          //
          // Around the title ROW and not the whole band, deliberately: the
          // band spans the page width, and claiming all of it would stop a
          // click to the right of the title starting a box — which is a thing
          // people do. Inside the `IgnorePointer` the canvas wraps this in, so
          // an ink tool still draws over the band and claims nothing.
          Listener(
            onPointerDown: (e) => widget.app.claimedPointers.add(e.pointer),
            child: _editing
                ? TextField(
                    controller: _controller,
                    focusNode: _focus,
                    style: titleStyle,
                    maxLines: 1,
                    // Wrap-on-selection, same as every other content field.
                    inputFormatters: const [
                      WrapSelectionFormatter(
                          pairs: WrapSelectionFormatter.bracketPairs,
                          autoCloseFences: false)
                    ],
                    decoration: OnoteInput.bare.copyWith(
                      hintText: L.of(context).pageTitleHint,
                    ),
                    onSubmitted: (_) {
                      _commit();
                      // Enter from the title → straight into the first body box.
                      widget.app.startBodyFromTitle();
                    },
                    onTapOutside: (_) {
                      if (_editing) _commit();
                    },
                  )
                : Semantics(
                    label: L.of(context).pageTitleA11y(page.title),
                    button: !widget.readOnly,
                    // A click starts typing, so the pointer is the text
                    // cursor, as over any other text that can be edited.
                    // Read-only, nothing happens, so it is the plain arrow.
                    child: MouseRegion(
                      cursor: widget.readOnly
                          ? SystemMouseCursors.basic
                          : SystemMouseCursors.text,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.readOnly ? null : _startEdit,
                        child: Text(
                          page.title,
                          style: titleStyle.copyWith(
                            color: isPlaceholder
                                ? context.surfaces.textDisabled
                                : titleColor,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 2),
          Text(
            _dateLine(L.of(context), page.createdAt),
            style:
                TextStyle(fontSize: 12, color: context.surfaces.textDisabled),
          ),
          const SizedBox(height: 6),
          Container(height: 1, color: context.surfaces.border),
        ],
      ),
    );
  }

  /// When the page was made, in the reader's language and their usual clock.
  String _dateLine(L l, int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${dayFullYearIn(l, d)}    ${clockIn(l, d)}';
  }
}
