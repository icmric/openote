import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../code/code_runner.dart';
import '../l10n/l10n.dart';
import '../ui/keyboard_map.dart' show keysIn;
import '../model/inline_atom.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import '../ui/onote_dialog.dart';
import '../ui/run_warning.dart';
import 'code_highlight.dart';
import 'code_languages.dart';
import 'wrap_selection.dart';

/// **Where a code cell's content lives, and how it is saved.**
///
/// One code view, two homes: a code block of its own on the page
/// ([CodeBlockView]), and a code block inside a card's side. The owner: *"Id
/// like the code inside the card to be the same code block style that we have
/// elsewhere in the app. It should be identical to using it on the main
/// canvas."* So the view is written once, here, and each home supplies only
/// this: what the content is now, and how a change is written down.
///
/// The content is the code block's own shape wherever it lives: `{language,
/// source, output?, ranAt?, languagePicked?, languageAuto?}`.
class CodeBinding {
  const CodeBinding({required this.read, required this.write});

  /// The content now, read fresh every time.
  final Map<String, dynamic> Function() read;

  /// Save [content], the whole of it. [pushUndo] opens an undo step first;
  /// [typing] is true for a keystroke (saved quietly, like a text box) and
  /// false for a change of language or a run (saved as an edit to the box).
  final void Function(Map<String, dynamic> content,
      {required bool pushUndo, required bool typing}) write;
}

/// **A code block: monospace, its language named, copy, highlighting, Run
/// for the languages that run here, and the output under it.**
///
/// Moved here unchanged from `CodeBlockView` so a card can hold the very same
/// thing. See [CodeBlockView] for the page's box around it.
///
/// [editing] shows the field; otherwise the source is drawn highlighted and
/// selectable, and a tap calls [onOpen] with where it landed. [autofocus]
/// takes the keyboard when the field appears (a box opened for editing);
/// a code block inside something else takes it only when clicked.
class CodeCell extends StatefulWidget {
  const CodeCell({
    super.key,
    required this.app,
    required this.binding,
    required this.editing,
    this.autofocus = false,
    this.onOpen,
    this.initialCaretGlobal,
    this.onController,
    this.onFocusChange,
    this.onExit,
    this.focusOnMount = false,
    this.canRun = true,
    this.raised = false,
  });

  /// Sitting on a surface that is itself raised off the page (a flashcard's
  /// face): the block takes the next shade up, so it still reads as a block.
  /// On the page it is `night100` / `paper100`, which is exactly a card's face
  /// in dark mode, and a code block on a card disappeared into it.
  final bool raised;

  /// False where a run's output would have nowhere to be saved: the Run
  /// button is not offered.
  final bool canRun;

  /// Take the keyboard once, as it first appears: a code block just inserted
  /// into a card, ready to type into.
  final bool focusOnMount;

  final AppState app;
  final CodeBinding binding;
  final bool editing;
  final bool autofocus;

  /// The read view was tapped, at [at] (global): open it for editing.
  final void Function(Offset? at)? onOpen;

  /// Where the caret should land when the field first appears (global), or
  /// null for wherever focus puts it.
  final Offset? Function()? initialCaretGlobal;

  /// Told the field's controller while it is being edited, and null as it
  /// stops, so the page can register it as the active editor.
  final void Function(TextEditingController? c)? onController;

  /// The field took or gave up the keyboard (a code block inside a card
  /// hands the keyboard back and forth with the side it sits in).
  final void Function(bool focused)? onFocusChange;

  /// Escape in the field: give the keyboard back. Null leaves Escape to the
  /// page (a code block of its own is left by the page's Escape).
  final VoidCallback? onExit;

  @override
  State<CodeCell> createState() => _CodeCellState();
}

class _CodeCellState extends State<CodeCell> {
  late final TextEditingController _controller;
  final _focus = FocusNode(debugLabel: 'code');
  bool _undoPushed = false;
  bool _running = false;
  bool _asking = false;
  bool _wasEditing = false;

  /// Where the last pointer went down on the read-only view — the tap that
  /// opens the editor carries it as the caret target.
  Offset? _readPressGlobal;

  Map<String, dynamic> get _content => widget.binding.read();
  String get _source => _content['source'] as String? ?? '';

  CodeLanguage get _language => languageFor(_content['language'] as String?);
  bool get _runnable => widget.canRun && _language.runnable;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _source);
    _focus.addListener(() {
      if (!_focus.hasFocus) _undoPushed = false;
      widget.onFocusChange?.call(_focus.hasFocus);
    });
    if (widget.focusOnMount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  /// Another device's change arrives in the block in place, without
  /// rebuilding this cell (sync-core-rework.md D5). Unfocused, the field takes
  /// it, so the next edit starts from it rather than writing the old source
  /// back over it. Focused, the app holds the block's change until the
  /// editing ends.
  @override
  void didUpdateWidget(CodeCell old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _controller.text != _source) {
      _controller.text = _source;
    }
  }

  @override
  void dispose() {
    widget.onController?.call(null);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Write [change] into a copy of the content and save it.
  void _save(void Function(Map<String, dynamic> c) change,
      {required bool pushUndo, required bool typing}) {
    final c = Map<String, dynamic>.of(_content);
    change(c);
    widget.binding.write(c, pushUndo: pushUndo, typing: typing);
  }

  /// The text offset under a global point, via the editing TextField's own
  /// RenderEditable (found by walking our subtree — TextField doesn't
  /// expose it). Null while there's no laid-out field yet.
  int? _offsetAtGlobal(Offset global) {
    EditableTextState? found;
    void visit(Element e) {
      if (found != null) return;
      if (e is StatefulElement && e.state is EditableTextState) {
        found = e.state as EditableTextState;
        return;
      }
      e.visitChildren(visit);
    }

    final root = context as Element;
    root.visitChildren(visit);
    final r = found?.renderEditable;
    if (r == null || !r.hasSize) return null;
    return r.getPositionForPoint(global).offset;
  }

  /// One click, one run: gather the page's tables, hand everything to the
  /// sandboxed runner, persist what came back. The output is part of the
  /// note (it syncs, it undoes) — that is the Jupyter property.
  Future<void> _run() async {
    if (_running || _asking) return;
    // Say plainly that the code is not fully sandboxed, once per run unless
    // the person ticked "don't show this again" (backlog §1.20). Every run in
    // every language comes through here, so this is the only place it is
    // asked. `_asking` stops a second Ctrl+Enter opening a second question.
    _asking = true;
    final bool go;
    try {
      go = await confirmCodeRun(context, widget.app);
    } finally {
      _asking = false;
    }
    if (!mounted || !go) return;
    setState(() => _running = true);
    final app = widget.app;
    // Page tables in reading order, named by their first header cell — the
    // runner sanitises and also mounts them as t1…tn.
    //
    // **Text blocks too**, not only table blocks: a table now lives inside a
    // paragraph, and a query over "the tables on this page" that only looked
    // at table blocks would quietly return fewer tables than the student can
    // see. Reading order is the block's, then the order the tables appear
    // within it, so t1…tn still means what it looks like it means.
    final tableBlocks = [
      ...app.blocks
          .where((x) => x.type == BlockType.table || x.type == BlockType.text)
    ]..sort((a, c) => a.y != c.y ? a.y.compareTo(c.y) : a.x.compareTo(c.x));
    final tables = <CodeTable>[
      for (final t in tableBlocks)
        for (final data in t.type == BlockType.table
            ? [TableData.from(t.content)]
            : tablesIn(t.content))
          (
            name: data.cells.isNotEmpty && data.cells.first.isNotEmpty
                ? data.cells.first.first
                : '',
            cells: data.cells,
          ),
    ];
    final out = await runCode(
      // The resolved id, not the raw one: a block imported as ```javascript
      // or ```node shows a Run button, so it has to reach a runner too.
      language: _language.id,
      source: _source,
      tables: tables,
      localeName: L.of(context).localeName,
    );
    if (!mounted) return;
    _save((c) {
      c['output'] = out.toJson();
      c['ranAt'] = nowMs();
    }, pushUndo: true, typing: false);
    setState(() => _running = false);
  }

  void _clearOutput() => _save((c) {
        c.remove('output');
        c.remove('ranAt');
      }, pushUndo: true, typing: false);

  @override
  Widget build(BuildContext context) {
    if (_wasEditing && !widget.editing) _undoPushed = false;
    _wasEditing = widget.editing;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mono = TextStyle(
      fontFamily: 'JetBrains Mono',
      fontFamilyFallback: onoteFontFallback,
      fontSize: 13,
      height: 1.45,
      color: context.surfaces.textPrimary,
    );
    final lang = _language;
    final source = _source;
    // Follow a change made elsewhere (undo, a sync) unless it is being typed
    // into, where the field is the truth.
    if (!_focus.hasFocus && _controller.text != source) {
      _controller.text = source;
    }

    return Container(
      decoration: BoxDecoration(
        color: dark
            ? (widget.raised ? OnoteColors.night200 : OnoteColors.night100)
            : OnoteColors.paper100,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 4, 0),
            child: Row(
              children: [
                // Flexible, so on a narrow card (one in a short paragraph)
                // the name shortens and the buttons still fit.
                Flexible(
                 child: InkWell(
                  mouseCursor: WidgetStateMouseCursor.clickable,
                  onTap: widget.editing ? _pickLanguage : null,
                  borderRadius: BorderRadius.circular(4),
                  // Scaled down together rather than overflowing at the very
                  // narrowest, where even the arrow (a fixed 14px) has no
                  // room left; at any ordinary width it is its own size.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The display name, not the id: a student reads
                        // "C++", never "cpp".
                        Text(codeLanguageNameIn(L.of(context), lang),
                            maxLines: 1,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: context.surfaces.textDisabled)),
                        // Only while editing, because only then is it a
                        // button.
                        if (widget.editing)
                          Icon(Icons.arrow_drop_down,
                              size: 14, color: context.surfaces.textDisabled),
                      ],
                    ),
                  ),
                 ),
                ),
                const Spacer(),
                if (_runnable)
                  _running
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: SizedBox(
                              width: 13,
                              height: 13,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : IconButton(
                          icon: const Icon(Icons.play_arrow, size: 16),
                          visualDensity: VisualDensity.compact,
                          color: Theme.of(context).colorScheme.primary,
                          tooltip: L.of(context).codeRunTip(
                              keysIn(L.of(context), 'Ctrl+Enter')),
                          onPressed: _run,
                        ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 14),
                  visualDensity: VisualDensity.compact,
                  tooltip: L.of(context).codeCopy,
                  onPressed: () =>
                      Clipboard.setData(ClipboardData(text: source)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            child: widget.editing
                ? Builder(builder: (context) {
                    widget.onController?.call(_controller);
                    // Consume the click-point token, once the field exists —
                    // the caret lands where the click did instead of wherever
                    // focus drops it ("it doesnt respect click position").
                    final want = widget.initialCaretGlobal?.call();
                    if (want != null) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        final at = _offsetAtGlobal(want);
                        if (at != null) {
                          _controller.selection =
                              TextSelection.collapsed(offset: at);
                        }
                      });
                    }
                    if (widget.autofocus) _focus.requestFocus();
                    return Focus(
                      onKeyEvent: _onKey,
                      child: TextField(
                        controller: _controller,
                        focusNode: _focus,
                        maxLines: null,
                        style: mono,
                        // Two halves of one behaviour: with a selection,
                        // typing ( WRAPS it (same formatter as every other
                        // field); with none, CodeTypingFormatter pairs, steps
                        // over a closer and indents after Enter. Order
                        // matters — the wrap formatter runs first and the
                        // pairing one then sees a selection it must keep its
                        // hands off.
                        inputFormatters: [
                          const WrapSelectionFormatter(
                              pairs: WrapSelectionFormatter.bracketPairs,
                              autoCloseFences: false),
                          CodeTypingFormatter(lang),
                        ],
                        decoration: OnoteInput.bare.copyWith(
                            hintText: lang.lineComment.isEmpty
                                ? 'code'
                                : '${lang.lineComment} code'),
                        onChanged: (v) {
                          final first = !_undoPushed;
                          _undoPushed = true;
                          final was = _source;
                          _save((c) {
                            c['source'] = v;
                            _autoDetect(c, was, v);
                          }, pushUndo: first, typing: true);
                        },
                      ),
                    );
                  })
                // Selectable WITHOUT entering the editor — drag highlights,
                // Ctrl+C copies, exactly like a text block's body. A plain
                // tap still opens the editor (with the caret at the tap),
                // via onTap below; the press point is caught by the
                // Listener because SelectableText's own tap details don't
                // surface a global position.
                : Listener(
                    onPointerDown: (e) => _readPressGlobal = e.position,
                    child: SelectableText.rich(
                      TextSpan(
                        style: mono,
                        children: source.isEmpty
                            ? [const TextSpan(text: ' ')]
                            : highlightCode(source, lang.id, dark),
                      ),
                      onTap: widget.onOpen == null
                          ? null
                          : () => widget.onOpen!(_readPressGlobal),
                    ),
                  ),
          ),
          ..._outputPane(context, mono, dark),
        ],
      ),
    );
  }

  /// The run's result, under the source: text and errors in the same mono,
  /// rows as a real table. Persisted content, not widget state — device B
  /// reads device A's output without running anything.
  List<Widget> _outputPane(BuildContext context, TextStyle mono, bool dark) {
    final out = CodeOutput.fromJson(_content['output']);
    if (out == null) return const [];
    final headerStyle = mono.copyWith(fontSize: 12, fontWeight: FontWeight.w600);
    final cellStyle = mono.copyWith(fontSize: 12);
    return [
      Divider(
          height: 1, color: Theme.of(context).colorScheme.outline),
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 2, 4, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Text(
                  out.kind == 'error'
                      ? L.of(context).codeError
                      : L.of(context).codeOutput,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: out.kind == 'error'
                          ? OnoteColors.danger
                          : context.surfaces.textDisabled)),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close, size: 12),
                visualDensity: VisualDensity.compact,
                tooltip: L.of(context).codeClearOutput,
                onPressed: _clearOutput,
              ),
            ]),
            if (out.cells != null)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(),
                  border: TableBorder.all(
                      color: Theme.of(context).colorScheme.outline,
                      width: .5),
                  children: [
                    for (var r = 0; r < out.cells!.length; r++)
                      TableRow(children: [
                        for (final c in out.cells![r])
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            child: Text(c,
                                style: r == 0 ? headerStyle : cellStyle),
                          ),
                      ]),
                  ],
                ),
              )
            else
              SelectableText(out.text ?? '',
                  style: out.kind == 'error'
                      ? cellStyle.copyWith(color: OnoteColors.danger)
                      : cellStyle),
            if (out.truncated)
              Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(L.of(context).codeShowingFirst(kMaxOutputRows),
                    style:
                        TextStyle(fontSize: 10, color: context.surfaces.textDisabled)),
              ),
          ],
        ),
      ),
    ];
  }

  /// Write an edit the keyboard made, as one undo step and one save.
  ///
  /// The old Tab handler set `_controller.text` and then `.selection`, which
  /// is two notifications and a caret that lands at the end in between — and
  /// it never pushed undo, so tabbed-in indentation could not be undone.
  void _apply(TextEditingValue v) {
    final first = !_undoPushed;
    _undoPushed = true;
    _controller.value = v;
    _save((c) => c['source'] = v.text, pushUndo: first, typing: true);
  }

  /// Name the language from the source, unless somebody already named it.
  void _autoDetect(Map<String, dynamic> c, String was, String now) {
    final found = autoLanguageFor(
      current: c['language'] as String?,
      userPicked: c['languagePicked'] == true,
      autoSet: c['languageAuto'] == true,
      previousSource: was,
      source: now,
    );
    if (found == null) return;
    c['language'] = found;
    // Remembered so a later paste may revise this guess, while a language
    // that came in with the content is left alone.
    c['languageAuto'] = true;
  }

  /// Tab indents instead of moving focus (Tab isn't consumed by EditableText,
  /// so it bubbles here first), Shift+Tab outdents, and a selection spanning
  /// lines moves all of them. Ctrl+Enter runs — Jupyter's muscle memory.
  /// Escape gives the keyboard back, where something is there to take it.
  ///
  /// Pairing and Enter are NOT here: they arrive through the text input
  /// service, so they are input formatters (see code_languages.dart).
  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.escape &&
        widget.onExit != null) {
      widget.onExit!();
      return KeyEventResult.handled;
    }
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.enter &&
        HardwareKeyboard.instance.isControlPressed &&
        _runnable) {
      _run();
      return KeyEventResult.handled;
    }
    if ((e is KeyDownEvent || e is KeyRepeatEvent) &&
        e.logicalKey == LogicalKeyboardKey.tab) {
      final next = handleCodeTab(_controller.value, _language,
          outdent: HardwareKeyboard.instance.isShiftPressed);
      // Handled either way: Shift+Tab at column 0 does nothing, and doing
      // nothing must not mean "leave the code cell".
      if (next != null) _apply(next);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _pickLanguage() async {
    final current = _language.id;
    final choice = await showOnoteDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(L.of(context).codeLanguage),
        children: [
          for (final group in codeLanguageMenu) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 2),
              child: Text(codeGroupIn(L.of(context), group.title),
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.surfaces.textDisabled)),
            ),
            // Indented under their heading, so C, C++ and C# read as one
            // family rather than three unrelated rows.
            for (final l in group.languages)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, l.id),
                padding: const EdgeInsets.fromLTRB(36, 8, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(codeLanguageNameIn(L.of(context), l),
                          style: TextStyle(
                              fontWeight: l.id == current
                                  ? FontWeight.w700
                                  : FontWeight.w400)),
                    ),
                    if (l.runnable) _runsHereBadge(context),
                    if (l.id == current)
                      const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(Icons.check, size: 16),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
    if (choice == null || choice == current) return;
    _save((c) {
      c['language'] = choice;
      // A pick is a decision: detection never second-guesses it again, and
      // picking again is the whole of "undoing" a detection.
      c['languagePicked'] = true;
      c.remove('languageAuto');
    }, pushUndo: true, typing: false);
    // The next code block starts here — see [AppState.lastCodeLanguage].
    // Only from this line, which is the menu: a DETECTED language is the app
    // guessing, and a guess must not steer the block after it.
    widget.app.rememberCodeLanguage(choice);
  }

  /// The mark on the languages that actually execute here. Plain words and
  /// the same play arrow as the Run button, so the promise the menu makes is
  /// the button the block will grow.
  Widget _runsHereBadge(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 1, 7, 1),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.play_arrow, size: 11, color: c),
        Text(L.of(context).runWarningRun,
            style:
                TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: c)),
      ]),
    );
  }
}
