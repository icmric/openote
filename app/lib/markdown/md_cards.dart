/// **A flashcard, as Markdown.**
///
/// Markdown has no card, so a card travels as the one thing every Markdown
/// reader already understands as "a question you open to see the answer": a
/// `<details>` block. The question is the `<summary>`, the answer is what is
/// inside.
///
/// ```
/// <details class="onote-card">
/// <summary>What is the powerhouse of the cell?</summary>
///
/// The **mitochondrion**.
///
/// </details>
/// ```
///
/// A question of more than one line puts its lines between blank lines inside
/// the `<summary>`, which is how GitHub and most other readers are told to
/// treat Markdown there.
///
/// **Out** is [cardToMarkdown]. **In** is [atomizeDetailsCards]: it reads back
/// only a `<details>` that carries the `onote-card` class this file writes, so
/// somebody else's collapsible FAQ is left as the text it is rather than
/// becoming a card nobody asked for. Anything that does not match the shape
/// exactly is left alone.
///
/// This is not the old `?[front](back)` line. That form is never written; the
/// importer converts it (see `model/card_upgrade.dart`) and nothing else uses it.
library;

import '../core/ids.dart';
import '../model/card_upgrade.dart' show cardReferenceAlt;
import '../model/inline_atom.dart';
import 'md_lex.dart';

/// The opening tag every exported card starts with.
const String cardDetailsOpen = '<details class="onote-card">';

final RegExp _open = RegExp(r'''^\s*<details\b[^>]*\bonote-card\b[^>]*>\s*$''');

/// One card, as Markdown. Either side may be empty.
String cardToMarkdown(String front, String back) {
  // The two closing tags would end the block early if they appeared in the
  // writing; they are written as text instead and read back as themselves.
  // Writing that already holds that text (`&lt;/details>`, as in this very
  // sentence) gets one more `amp;` so the reader can tell it apart (#94).
  String safe(String s) => s
      .trim()
      .replaceAllMapped(_escapedTag, (m) => '&amp;${m[1]}lt;/${m[2]}>')
      .replaceAll('</summary>', '&lt;/summary>')
      .replaceAll('</details>', '&lt;/details>');
  final f = safe(front), b = safe(back);
  final summary =
      f.contains('\n') ? '<summary>\n\n$f\n\n</summary>' : '<summary>$f</summary>';
  return '$cardDetailsOpen\n$summary\n\n$b\n\n</details>';
}

/// `&lt;/summary>` or `&lt;/details>`, with any number of `amp;` after the `&`.
final RegExp _escapedTag = RegExp(r'&((?:amp;)*)lt;/(summary|details)>');

/// The reverse of the escaping in [cardToMarkdown]: no `amp;` is the tag
/// itself, otherwise one `amp;` is taken off. A card exported before #94
/// holds only the first kind, and reads back as it always did.
String _unsafe(String s) => s.replaceAllMapped(
    _escapedTag,
    (m) => m[1]!.isEmpty
        ? '</${m[2]}>'
        : '&${m[1]!.substring(4)}lt;/${m[2]}>');

String _trimBlankEdges(List<String> lines) {
  var a = 0, z = lines.length;
  while (a < z && lines[a].trim().isEmpty) {
    a++;
  }
  while (z > a && lines[z - 1].trim().isEmpty) {
    z--;
  }
  return lines.sublist(a, z).join('\n');
}

/// The card that starts at [lines][[i]], or null when what is there is not
/// exactly the shape [cardToMarkdown] writes.
({String front, String back, int consumed})? parseDetailsCard(
    List<String> lines, int i) {
  if (!_open.hasMatch(lines[i])) return null;
  var j = i + 1;
  if (j >= lines.length) return null;
  final first = lines[j].trimLeft();
  if (!first.startsWith('<summary>')) return null;

  String front;
  final rest = first.substring('<summary>'.length);
  final sameLine = rest.indexOf('</summary>');
  if (sameLine >= 0) {
    // Whatever follows the closing tag on that line is not part of the shape.
    if (rest.substring(sameLine + '</summary>'.length).trim().isNotEmpty) {
      return null;
    }
    front = rest.substring(0, sameLine).trim();
    j++;
  } else {
    final body = <String>[if (rest.trim().isNotEmpty) rest];
    j++;
    var closed = false;
    for (; j < lines.length; j++) {
      final t = lines[j].trim();
      if (t == '</summary>') {
        closed = true;
        j++;
        break;
      }
      if (t.endsWith('</summary>')) {
        body.add(t.substring(0, t.length - '</summary>'.length));
        closed = true;
        j++;
        break;
      }
      body.add(lines[j]);
    }
    if (!closed) return null;
    front = _trimBlankEdges(body);
  }

  final answer = <String>[];
  for (; j < lines.length; j++) {
    if (lines[j].trim() == '</details>') {
      return (
        front: _unsafe(front),
        back: _unsafe(_trimBlankEdges(answer)),
        consumed: j - i + 1,
      );
    }
    answer.add(lines[j]);
  }
  return null; // never closed: leave it as it is
}

/// Turn every exported-card `<details>` in [text] into a card atom, each on a
/// line of its own. Fenced code is left alone. Text with none comes back
/// unchanged, with no atoms.
///
/// [atomId] exists for tests.
({String text, List<InlineAtom> atoms}) atomizeDetailsCards(
  String text, {
  required String madeIn,
  String Function()? atomId,
}) {
  if (!text.contains('onote-card')) return (text: text, atoms: const []);
  final lines = text.split('\n');
  final out = <String>[];
  final atoms = <InlineAtom>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    // Code is left alone: a `<details>` written inside a fence is a sample.
    final fence = openFence(line);
    if (fence != null) {
      final e = fenceEnd(lines, i, fence);
      out.addAll(lines.sublist(i, e.end));
      i = e.end - 1;
      continue;
    }
    final card = parseDetailsCard(lines, i);
    if (card == null) {
      out.add(line);
      continue;
    }
    final atom = InlineAtom(
      id: (atomId ?? newId)(),
      type: 'card',
      content: {'front': card.front, 'back': card.back, 'madeIn': madeIn},
    );
    atoms.add(atom);
    out.add(atom.reference(cardReferenceAlt));
    i += card.consumed - 1;
  }
  return (text: atoms.isEmpty ? text : out.join('\n'), atoms: atoms);
}
