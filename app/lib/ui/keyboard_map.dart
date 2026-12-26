/// THE keyboard map — docs/planning/archive/v0.16-keyboard-control.md §1.
///
/// Every shortcut in the app, as data. Two consumers keep it honest: the
/// Ctrl+/ reference overlay renders this table (so the documentation cannot
/// drift from what's listed), and keyboard_map_test.dart pins the table's
/// invariants and its canonical rows. The rule for future work: a PR that
/// adds an interactive surface adds its rows here, or it isn't done. A
/// binding that exists in code but not here is a bug — file it like one.
///
/// Words come from the reader's language (wording sheet 11). Keys are written
/// here the English way and passed through [keysIn], which swaps in the names
/// printed on that language's keyboards (Strg, Umschalt, Entf and so on), the
/// same names the toolbar's tooltips use.
library;

import 'package:flutter/foundation.dart';

import '../editor/key_chords.dart' show altChordModifiers;
import '../l10n/l10n.dart';

/// One binding: the keys as the user reads them, and what they do.
class KeyBinding {
  const KeyBinding(this.keys, this.action);

  /// Display form, e.g. `Ctrl+Shift+N`. Alternatives joined with ` / `.
  final String keys;

  /// What happens, in the user's language — verb first, no jargon.
  final String action;
}

/// A group of bindings that share a context (where the keys work).
class KeySection {
  const KeySection(this.title, this.bindings);
  final String title;
  final List<KeyBinding> bindings;
}

final _keyWord = RegExp(r'Menu key|Right-click|'
    r'\b(?:Ctrl|Shift|Del|Enter|Esc|Space|Backspace|PgUp|PgDn|Home|End)\b');

/// [keys], written the English way, with each key name as it is printed on
/// keyboards in [l]'s language. Arrows, letters, digits and symbols stay.
String keysIn(L l, String keys) {
  if (defaultTargetPlatform == TargetPlatform.macOS) return _macKeys(l, keys);
  final names = {
    'Ctrl': l.keyCtrl,
    'Shift': l.keyShift,
    'Del': l.menuDeleteKey,
    'Enter': l.keyEnter, // stays-english: key name, swapped by keysIn
    'Esc': l.keyEsc,
    'Space': l.keySpace, // stays-english: key name, swapped by keysIn
    'Backspace': l.keyBackspace,
    'PgUp': l.keyPageUp,
    'PgDn': l.keyPageDown,
    'Home': l.keyHome, // stays-english: key name, swapped by keysIn
    'End': l.keyEnd, // stays-english: key name, swapped by keysIn
    'Menu key': l.keyMenu,
    'Right-click': l.keyRightClick,
  };
  return keys.replaceAllMapped(_keyWord, (m) => names[m[0]]!);
}

/// A chord written the English way: one or more modifiers, then the key.
final _chord = RegExp(r'((?:Ctrl\+|Alt\+|Shift\+)+)(\S+)');

/// [keys] the way a Mac writes them: symbols, modifiers in Apple's order
/// (⌃⌥⇧⌘) and no plus signs, so `Ctrl+Shift+N` is `⇧⌘N`. A Mac has no Ctrl or
/// Alt key with those names.
///
/// Ctrl is ⌘ because every Ctrl chord in the app also takes Cmd there. The
/// one exception is Ctrl+Tab: Cmd+Tab belongs to macOS (it switches apps), so
/// that chord is Control, ⌃.
String _macKeys(L l, String keys) {
  const symbols = {
    'Enter': '↩', // stays-english: key name, swapped by keysIn
    'Esc': '⎋', // stays-english: key name, swapped by keysIn
    // A Mac's delete key is ⌫, and Openote takes it wherever it takes Del.
    'Del': '⌫', // stays-english: key name, swapped by keysIn
    'Backspace': '⌫', // stays-english: key name, swapped by keysIn
    'Tab': '⇥', // stays-english: key name, swapped by keysIn
    'PgUp': '⇞', // stays-english: key name, swapped by keysIn
    'PgDn': '⇟', // stays-english: key name, swapped by keysIn
    'Home': '↖', // stays-english: key name, swapped by keysIn
    'End': '↘', // stays-english: key name, swapped by keysIn
  };
  // stays-english: key name, swapped by keysIn
  String key(String k) => symbols[k] ?? (k == 'Space' ? l.keySpace : k);
  final chorded = keys.replaceAllMapped(_chord, (m) {
    final mods = m[1]!;
    final k = m[2]!;
    final ctrl = mods.contains('Ctrl+');
    final control = ctrl && k == 'Tab'; // stays-english: key name, swapped by keysIn
    return '${control ? '⌃' : ''}'
        '${mods.contains('Alt+') ? '⌥' : ''}'
        '${mods.contains('Shift+') ? '⇧' : ''}'
        '${ctrl && !control ? '⌘' : ''}'
        '${key(k)}';
  });
  return chorded.replaceAllMapped(_keyWord, (m) {
    final w = m[0]!;
    return switch (w) {
      'Menu key' => l.keyMenu, // stays-english: key name, swapped by keysIn
      'Right-click' => l.keyRightClick, // stays-english: key name, swapped by keysIn
      'Space' => l.keySpace, // stays-english: key name, swapped by keysIn
      'Ctrl' => '⌘', // stays-english: key name, swapped by keysIn
      'Shift' => '⇧', // stays-english: key name, swapped by keysIn
      _ => symbols[w] ?? w,
    };
  }).replaceAll(RegExp(r'\bTab\b'), '⇥');
}

/// The whole map in [l]'s language, in the order the overlay shows it: the
/// always-available chords first, then per-surface groups roughly by how
/// often they're used.
List<KeySection> keyboardMapIn(L l) {
  KeyBinding k(String keys, String action) =>
      KeyBinding(keysIn(l, keys), action);
  // A key cell written in words is already in the reader's language.
  KeyBinding w(String keys, String action) => KeyBinding(keys, action);
  final tags = [
    l.tagTodo,
    l.tagImportant,
    l.tagQuestion,
    l.tagRemember,
    l.tagDefinition,
  ].join(', ');
  final grades =
      [l.gradeAgain, l.gradeHard, l.gradeGood, l.gradeEasy].join(', ');
  return [
    KeySection(l.kmAnywhere, [
      k('Ctrl+/', l.kmThisList),
      k('F1', l.kmThisList),
      k('Ctrl+PgDn / Ctrl+PgUp', l.kmNextPrevPage),
      k('Ctrl+Tab / Ctrl+Shift+Tab', l.kmNextPrevSection),
      k('Ctrl+N', l.kmNewPage),
      k('Ctrl+Shift+N', l.kmNewSubpage),
      k('Ctrl+\\', l.kmSidebar),
      k('$altChordModifiers+=', l.kmNewEquation),
      k('$altChordModifiers+Shift+=', l.kmNewEquationLine),
      k('F6 / Shift+F6', l.kmMoveAround),
      k('F7', l.kmReview(l.reviewTitle, l.keyEnter, l.menuDeleteKey)),
      k('Shift+F10 / Menu key', l.kmMenu),
      k('Esc', l.kmBack),
    ]),
    KeySection(l.kmWriting, [
      k('Ctrl+B / Ctrl+I / Ctrl+U', l.kmBoldItalicUnderline),
      w(l.kmKeysAfterWord, l.kmTableOrIndent),
      k('Ctrl+*', l.kmItalicLadder),
      k('Ctrl+` / Ctrl+~ / Ctrl+^ / Ctrl+_ / Ctrl+\$', l.kmMarkdownLadders),
      k('Ctrl+= / Ctrl+Shift+=', l.kmSubSuper),
      k('Ctrl+Shift+C', l.kmColour),
      k('Ctrl+Shift+U', l.kmCase),
      k('Ctrl+1 … Ctrl+5', l.kmTagLine(tags)),
      k('Ctrl+V', l.kmPaste),
      k('$altChordModifiers+X', l.kmUnicode),
      w(l.kmKeysWrap, l.kmWrap),
    ]),
    KeySection(l.kmPage, [
      k('Tab / Shift+Tab', l.kmSelectNextBox),
      k('↑ ↓ ← →', l.kmSelectNearest),
      k('Enter', l.kmEditBox), // stays-english: key name, swapped by keysIn
      w(l.kmKeysJustType, l.kmWriteInBox),
      k('Ctrl+↑↓←→', l.kmMoveBox(l.keyShift)),
      k('V / T / P / H / E', l.kmTools),
      k('Ctrl+C / Ctrl+X / Ctrl+V', l.kmCopyBoxes),
      k('Ctrl+D', l.kmDuplicateBox),
      k('Ctrl+G / Ctrl+Shift+G', l.kmGroup),
      k('Del', l.kmDelete),
      k('Ctrl+Z', l.navUndo),
      k('Ctrl+Y / Ctrl+Shift+Z', l.kmRedo),
      k('Ctrl+F', l.barFindOnPage),
      k('Ctrl+P', l.kmPrint),
      k('Ctrl+= / Ctrl+-', l.kmZoom),
      k('Ctrl+0', l.kmResetZoom),
    ]),
    KeySection(l.kmEquations, [
      k('$altChordModifiers+=', l.kmEqStart),
      k('Esc', l.kmEqFinish),
      k('Tab / Shift+Tab', l.kmEqNextEmpty),
      k('← →', l.kmEqLeftRight),
      k('↑ ↓', l.kmEqUpDown),
      w(l.kmKeysSymbol(l.keySpace), l.kmEqSymbols),
      w(l.kmKeysSlash, l.kmEqFraction),
      k('<= >= != ->', l.kmEqBecome),
      k('Space', l.kmEqSpace), // stays-english: key name, swapped by keysIn
      k('Backspace', l.kmEqBackspace),
      k('Ctrl+= / Ctrl+Shift+=', l.kmSubSuperShort),
      k('Ctrl+C / Ctrl+X / Ctrl+V', l.kmEqClipboard),
      k('Enter', l.kmNewRow), // stays-english: key name, swapped by keysIn
      k('&', l.kmNewColumn),
      w(l.kmKeysEqualsSpace(l.keySpace), l.kmEqAnswer),
    ]),
    KeySection(l.kmTables, [
      k('Tab / Shift+Tab', l.kmTableTab),
      k('↑ ↓ ← →', l.kmTableArrows),
      k('Enter', l.kmTableEnter), // stays-english: key name, swapped by keysIn
      k('Ctrl+Enter', l.kmTableNewLine),
      w(l.kmKeysLeaveTable(l.keyEsc), l.kmTableLeave),
      k('Right-click', l.kmTableMenu),
    ]),
    KeySection(l.kmCodeBoxes, [
      k('Ctrl+Enter', l.runWarningRun),
      k('Tab', l.kmIndent), // stays-english: key name, swapped by keysIn
    ]),
    KeySection(l.kmBoards, [
      k('Enter', l.kmBoardOpen), // stays-english: key name, swapped by keysIn
      k('↑ ↓ ← →', l.kmBoardArrows),
      k('Ctrl+↑↓←→', l.kmBoardMove),
      w(l.kmKeysAddCard(l.keyEnter, l.boardAddCard), l.kmBoardNew),
      k('Del', l.kmBoardDelete),
      k('Esc', l.kmBoardLeave),
    ]),
    KeySection(l.insertFlowchart, [
      k('↑ ↓ ← →', l.kmFlowNext),
      k('Shift+↑↓←→', l.kmFlowLook),
      k('Ctrl+↑↓←→', l.kmFlowGo),
      k('Alt+↑↓←→', l.kmMoveBox(l.keyShift)),
      k('Enter', l.kmFlowWords), // stays-english: key name, swapped by keysIn
      k('Backspace', l.kmFlowBack),
      k('Ctrl+J', l.kmFlowJoin),
    ]),
    KeySection(l.studyReview, [
      // stays-english: key name, swapped by keysIn
      k('Space', l.kmStudyShow(l.gradeGood)),
      k('1 / 2 / 3 / 4', l.kmStudyGrade(grades)),
      k('Ctrl+Enter', l.kmStudySave),
    ]),
    KeySection(l.kmPdf, [
      k('PgUp / PgDn / Space', l.kmPdfPage),
      k('Home / End', l.kmFirstLast),
      k('↑ ↓ ← →', l.kmScroll),
      k('Ctrl+= / Ctrl+-', l.kmZoom),
      k('Ctrl+A / Ctrl+C', l.kmSelectAllCopy),
      k('Esc', l.commonClose),
    ]),
    KeySection(l.kmFind, [
      k('Ctrl+F', l.kmFindOpen),
      k('Enter / Shift+Enter', l.kmFindMatch),
      k('Esc', l.commonClose),
    ]),
  ];
}

/// Redo as each system writes it: Ctrl+Y on Windows and Linux, and
/// Shift+Cmd+Z on a Mac, where Cmd+Y means something else in most apps. Both
/// work everywhere in Openote.
String get redoKeys => defaultTargetPlatform == TargetPlatform.macOS
    ? 'Ctrl+Shift+Z' // stays-english: key names, swapped by keysIn
    : 'Ctrl+Y'; // stays-english: key names, swapped by keysIn
