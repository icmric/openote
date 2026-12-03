/// **Markdown in, Openote's own objects out.**
///
/// A Markdown document pasted whole into one text block keeps working as
/// Markdown, but it is not what somebody typing the same notes would have
/// made: a fenced code block stays fenced text inside the paragraph (no
/// highlighting, no Run, no language picker), and a GFM table stays rows of
/// raw pipes — drawn as a table, but not one you can tab through, size, or
/// that fits its box, and it turns back into pipes the moment you edit.
///
/// So this splits it the way the app itself would hold it:
///
///  * fenced code (```lang) → a `code` block, its language resolved through
///    the picker's own alias table (`languageFor`), so ```py and ```c++ land
///    as the same language a pick from the menu would;
///  * a GFM pipe table → an inline table ATOM inside the surrounding text
///    block, the same shape Insert → Table and the table-block converter
///    write (`model/inline_atom.dart`);
///  * everything else → text blocks, one per run of prose between code.
///
/// Pure — positions are left at 0 for the caller to lay out — so it is
/// testable without an app, and [atomizePipeTables] is reusable by anything
/// else that wants pipes turned into tables, such as the editor's planned
/// "convert pipe tables when leaving edit mode" (the read side of
/// `tableToMarkdown`).
library;

import '../core/ids.dart';
import '../editor/code_languages.dart';
import '../model/card_upgrade.dart';
import '../model/inline_atom.dart';
import '../model/models.dart';
import 'md_cards.dart';
import 'md_lex.dart';
import 'md_table.dart';

/// Default box widths for blocks made from Markdown — the Markdown folder
/// importer's text width, so an API-written page looks like an imported one.
const double kMarkdownTextWidth = 640;
const double kMarkdownCodeWidth = 640;

/// Turn every GFM pipe table in [text] into an inline table atom.
///
/// Returns the rewritten text (each table replaced by its reference, on a line
/// of its own) and the atoms to put beside it with [InlineAtom.putIn]. Fenced
/// code is left alone — pipes in a code sample are code. Text with no table in
/// it comes back unchanged with no atoms.
({String text, List<InlineAtom> atoms}) atomizePipeTables(
  String text, {
  required String madeIn,
  String Function()? atomId,
}) {
  final lines = text.split('\n');
  final out = <String>[];
  final atoms = <InlineAtom>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    // Pipes in a code sample are code.
    final fence = openFence(line);
    if (fence != null) {
      final e = fenceEnd(lines, i, fence);
      out.addAll(lines.sublist(i, e.end));
      i = e.end - 1;
      continue;
    }
    final m = parsePipeTable(lines, i);
    if (m == null) {
      out.add(line);
      continue;
    }
    final t = m.table;
    final atom = InlineAtom(
      id: (atomId ?? newId)(),
      type: 'table',
      content: {
        'cells': [
          [...t.header],
          for (final r in t.rows) [...r],
        ],
        'madeIn': madeIn,
      },
    );
    atoms.add(atom);
    out.add(atom.reference(TableData.referenceAlt));
    i += m.consumed - 1;
  }
  return (text: atoms.isEmpty ? text : out.join('\n'), atoms: atoms);
}

/// Split [markdown] into text and code blocks, tables as inline atoms.
///
/// Blocks come back in reading order at (0, 0); the caller places them.
List<Block> markdownToBlocks(
  String markdown, {
  required String madeIn,
  double textWidth = kMarkdownTextWidth,
  double codeWidth = kMarkdownCodeWidth,
}) {
  // Cards are read over the WHOLE document, before anything is cut at a
  // fence: a card whose answer holds code is one card, not three pieces
  // (#93). Each card leaves a one-line reference behind and its atom is
  // carried by whichever text block the reference lands in.
  final cards = atomizeDetailsCards(markdown.replaceAll('\r\n', '\n'),
      madeIn: madeIn);
  final cardAtoms = {for (final a in cards.atoms) a.id: a};
  final lines = cards.text.split('\n');
  final blocks = <Block>[];

  void flushProse(List<String> prose) {
    // Blank lines at the edges of a run are the gaps between blocks, which
    // the layout already provides.
    var a = 0, z = prose.length;
    while (a < z && prose[a].trim().isEmpty) {
      a++;
    }
    while (z > a && prose[z - 1].trim().isEmpty) {
      z--;
    }
    if (a == z) return;
    final text = prose.sublist(a, z).join('\n');
    final r = atomizePipeTables(text, madeIn: madeIn);
    final content = <String, dynamic>{'text': r.text, 'autoWidth': false};
    for (final ref in InlineAtom.referencesIn(r.text)) {
      final card = cardAtoms[ref.id];
      if (card != null) InlineAtom.putIn(content, card);
    }
    for (final t in r.atoms) {
      InlineAtom.putIn(content, t);
    }
    final block = Block(
        type: BlockType.text, x: 0, y: 0, w: textWidth, content: content);
    // A card written the old way (`?[front](back)`) is converted as it comes
    // in, so the old form is never stored by a new build.
    blocks.add(upgradeLegacyCards(block, madeIn: madeIn)?.block ?? block);
  }

  for (final span in splitFences(lines)) {
    if (!span.fenced) {
      flushProse(lines.sublist(span.start, span.end));
      continue;
    }
    // An unclosed fence runs to the end of the document (CommonMark).
    final body = [for (final i in span.bodyLines()) lines[i]];
    blocks.add(Block(
      type: BlockType.code,
      x: 0,
      y: 0,
      w: codeWidth,
      content: {
        'source': body.join('\n'),
        'language': languageFor(span.fence!.info.split(RegExp(r'\s')).first).id,
      },
    ));
  }
  return blocks;
}
