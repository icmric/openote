import 'package:flutter/material.dart';

import '../model/models.dart';
import '../state/app_state.dart';
import 'code_cell.dart';

/// Code block (CODE-1): monospace, language label, copy button, preserved
/// formatting, and dependency-free syntax highlighting (see `code_highlight`;
/// swappable for `re_highlight` later without touching this view).
/// content: { language, source, output?, ranAt? }.
///
/// `sql` and `js` cells RUN (v0.14 local code, phases 1–2): the Run button
/// (or Ctrl+Enter while editing) executes the source in a sandboxed isolate
/// — see code/code_runner.dart for the rules — and the output persists under
/// the source, so the page reads like a finished notebook without re-running
/// anything. The picker groups those two under "Runs on this device" and
/// badges them, so what will execute is visible before anything is typed.
///
/// The field types like an IDE — pairs close, Tab indents, Enter keeps the
/// indent and pushes `}` down a line — and the language names itself from
/// the source unless somebody chose one. All of that is
/// `editor/code_languages.dart`.
///
/// **The view itself is [CodeCell]**, shared with a code block inside a card's
/// side so the two are the same thing. This file is only the page's box
/// around it: which block, whether it is the one being edited, and what
/// happens when it is left empty.
class CodeBlockView extends StatefulWidget {
  const CodeBlockView({super.key, required this.block, required this.app});
  final Block block;
  final AppState app;

  @override
  State<CodeBlockView> createState() => _CodeBlockViewState();
}

class _CodeBlockViewState extends State<CodeBlockView> {
  bool get editing => widget.app.editingBlockId == widget.block.id;
  bool _wasEditing = false;
  TextEditingController? _registered;

  /// F-3 fix: cleanup on state transition, not focus ordering.
  void _handleExitTransition() {
    if (_wasEditing && !editing) {
      widget.app.clearActiveEditor(widget.block.id);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if ((widget.block.content['source'] as String? ?? '').trim().isEmpty) {
          widget.app.removeBlock(widget.block.id, recordUndo: false);
        }
      });
    }
    _wasEditing = editing;
  }

  @override
  void dispose() {
    // Same reason as text_block_view: a page or notebook switch replaces this
    // element outright, so `_handleExitTransition` never runs and nothing else
    // tells AppState the controller it holds is about to be disposed.
    final c = _registered;
    if (c != null) widget.app.releaseEditor(c);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _handleExitTransition();
    final b = widget.block;
    final app = widget.app;
    return CodeCell(
      app: app,
      editing: editing,
      autofocus: true,
      binding: CodeBinding(
        read: () => b.content,
        write: (c, {required pushUndo, required typing}) {
          if (pushUndo) app.pushUndo();
          b.content
            ..removeWhere((k, _) => !c.containsKey(k))
            ..addAll(c);
          b.updatedAt = nowMs();
          if (typing) {
            app.markDirty();
          } else {
            app.updateBlock(b);
          }
        },
      ),
      // Consume the click-point token the canvas set, once.
      initialCaretGlobal: () {
        final want = app.pendingCaretGlobal;
        app.pendingCaretGlobal = null;
        return want;
      },
      onController: (c) {
        if (c == null) return;
        _registered = c;
        app.setActiveEditor(c, b, 'source');
      },
      onOpen: (at) {
        app.pendingCaretGlobal = at;
        app.select(b.id, edit: true);
      },
    );
  }
}
