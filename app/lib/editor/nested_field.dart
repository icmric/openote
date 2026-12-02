import 'package:flutter/material.dart';

/// **A field inside another field keeps its own editing keys.**
///
/// Found first in table cells and written there; moved here when a card's
/// side, also a field inside a paragraph's field, met exactly the same thing.
/// The owner, on the card: *"I am generally unable to backspace to delete
/// text, pressing it just does nothing"*, and Left arrow *"will lock up then
/// put the current flashcard inside a new flashcard"*. The paragraph's delete
/// action answered for the card (and is off while the card has the keyboard),
/// and the paragraph's selection action handed the card the PARAGRAPH's whole
/// text, the card's own reference with it.
///
/// Wrap the inner field in [OwnEditingKeys] and its keys are its own.

/// **A cell's own editing keys stay the cell's.**
///
/// `EditableText` publishes most of its editing actions through
/// `Action.overridable`, so that a widget ABOVE a field can change what a key
/// does inside it. A cell is a field inside another field, which turns that
/// courtesy into a hijacking: the paragraph is an ancestor, so it is found as
/// the override, and its action runs against the PARAGRAPH's text and then
/// posts the result at the cell. The owner found both halves of it —
///
///   * *"i am unable to backspace words"*. Ctrl+Backspace resolved to the
///     paragraph's delete action, which is disabled while a cell holds the
///     keyboard (the paragraph is read-only then, which is how it stops
///     taking the keystrokes in the first place), so the key did nothing at
///     all.
///   * *"attempting to highlight text by pressing ctrl + arrow keys caused it
///     to bug out and say to update openote to view the table"*. Ctrl+Shift+←
///     resolved to the paragraph's word-selection action, which measured the
///     word boundary in the paragraph and handed the cell the PARAGRAPH's
///     whole value — reference and all. The cell then held the table's own
///     reference as text, and a cell has no atom host to draw it with, so all
///     it could show was the alt text: "update Openote to see it".
///
/// Registering this for the same intent above the cell makes the cell's own
/// action the one that is found first. It then hands straight back to the
/// action it displaced: `callingAction` is the real default — the framework
/// sets it before every call — so nothing is reimplemented here, and a cell
/// gets exactly the behaviour any other text field gets.
class OwnEditingAction<T extends Intent> extends ContextAction<T> {
  @override
  Object? invoke(T intent, [BuildContext? context]) {
    final a = callingAction;
    if (a == null) return null;
    return a is ContextAction<T> ? a.invoke(intent, context) : a.invoke(intent);
  }

  /// Null means this was not reached as an override, and there is nothing to
  /// hand back to. Disabled, so the key goes on to whoever else wants it
  /// rather than being swallowed here.
  @override
  bool get isActionEnabled => callingAction?.isActionEnabled ?? false;

  @override
  bool consumesKey(T intent) => callingAction?.consumesKey(intent) ?? false;
}

/// Every editing intent `EditableText` makes overridable, claimed for the
/// nested field. The list is exactly its `_makeOverridable` entries: the others are
/// registered plainly, so the nearest field — the cell — already wins them.
final Map<Type, Action<Intent>> ownEditingKeys = <Type, Action<Intent>>{
  DeleteCharacterIntent: OwnEditingAction<DeleteCharacterIntent>(),
  DeleteToNextWordBoundaryIntent:
      OwnEditingAction<DeleteToNextWordBoundaryIntent>(),
  DeleteToLineBreakIntent: OwnEditingAction<DeleteToLineBreakIntent>(),
  ExtendSelectionByCharacterIntent:
      OwnEditingAction<ExtendSelectionByCharacterIntent>(),
  ExtendSelectionToNextWordBoundaryIntent:
      OwnEditingAction<ExtendSelectionToNextWordBoundaryIntent>(),
  ExtendSelectionToNextWordBoundaryOrCaretLocationIntent:
      OwnEditingAction<ExtendSelectionToNextWordBoundaryOrCaretLocationIntent>(),
  ExtendSelectionToNextParagraphBoundaryIntent:
      OwnEditingAction<ExtendSelectionToNextParagraphBoundaryIntent>(),
  ExtendSelectionToNextParagraphBoundaryOrCaretLocationIntent:
      OwnEditingAction<
          ExtendSelectionToNextParagraphBoundaryOrCaretLocationIntent>(),
  ExtendSelectionToLineBreakIntent:
      OwnEditingAction<ExtendSelectionToLineBreakIntent>(),
  ExtendSelectionToDocumentBoundaryIntent:
      OwnEditingAction<ExtendSelectionToDocumentBoundaryIntent>(),
  ExtendSelectionVerticallyToAdjacentLineIntent:
      OwnEditingAction<ExtendSelectionVerticallyToAdjacentLineIntent>(),
  ExtendSelectionVerticallyToAdjacentPageIntent:
      OwnEditingAction<ExtendSelectionVerticallyToAdjacentPageIntent>(),
  ExpandSelectionToLineBreakIntent:
      OwnEditingAction<ExpandSelectionToLineBreakIntent>(),
  ExpandSelectionToDocumentBoundaryIntent:
      OwnEditingAction<ExpandSelectionToDocumentBoundaryIntent>(),
  ScrollToDocumentBoundaryIntent:
      OwnEditingAction<ScrollToDocumentBoundaryIntent>(),
  TransposeCharactersIntent: OwnEditingAction<TransposeCharactersIntent>(),
  // **Cut, copy, paste and select-all**, which are overridable like the rest
  // and were being answered by the paragraph in the two ways it can get this
  // wrong. Copy read the PARAGRAPH's selection, which is collapsed while a
  // cell has the keyboard, so there was nothing to copy and Ctrl+C and Ctrl+X
  // did nothing. Paste is disabled on a read-only field, and the paragraph is
  // read-only exactly while a cell holds the keyboard, so Ctrl+V did nothing
  // either. The owner: *"cut, copy, and paste shortcuts dont work inside the
  // box"*. Cut has no intent of its own — it is a copy that collapses the
  // selection — so this one entry is both.
  SelectAllTextIntent: OwnEditingAction<SelectAllTextIntent>(),
  CopySelectionTextIntent: OwnEditingAction<CopySelectionTextIntent>(),
  PasteTextIntent: OwnEditingAction<PasteTextIntent>(),
  // Deliberately NOT the two tap-outside intents. They decide what a click
  // somewhere else does to this field's focus, which is a question the
  // paragraph is better placed to answer than a cell is — and focus around
  // this table has been settled twice already without them.
};


/// Puts [ownEditingKeys] above [child], so a field inside it answers its own
/// editing keys rather than a field it sits inside.
class OwnEditingKeys extends StatelessWidget {
  const OwnEditingKeys({super.key, required this.child, this.paste});
  final Widget child;

  /// Asked first on Ctrl+V; true when it pasted (or will). False, or null,
  /// and the field pastes plain text itself. A card's side passes the app's
  /// own paste, so boxes cut from the page arrive as the objects they are; a
  /// table cell, which cannot hold objects, passes nothing.
  final bool Function()? paste;

  @override
  Widget build(BuildContext context) => Actions(
        actions: paste == null
            ? ownEditingKeys
            : {...ownEditingKeys, PasteTextIntent: _AppFirstPaste(paste!)},
        child: child,
      );
}

/// The app's paste first, then the field's own. See [OwnEditingKeys.paste].
class _AppFirstPaste extends ContextAction<PasteTextIntent> {
  _AppFirstPaste(this.app);
  final bool Function() app;

  @override
  Object? invoke(PasteTextIntent intent, [BuildContext? context]) {
    if (app()) return null;
    final a = callingAction;
    if (a == null) return null;
    return a is ContextAction<PasteTextIntent>
        ? a.invoke(intent, context)
        : a.invoke(intent);
  }

  @override
  bool get isActionEnabled => callingAction?.isActionEnabled ?? true;

  @override
  bool consumesKey(PasteTextIntent intent) => true;
}
