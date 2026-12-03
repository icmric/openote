import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../markdown/md_lex.dart' show fencedLines;
import 'inline_atom.dart';
import 'models.dart';

/// **Turning a card written the old way into a card that is an object.**
///
/// The old way is one line of a paragraph: `?[front](back)`. Its schedule is
/// its line number, a `)` in the answer made it silently not a card, and it
/// cannot hold more than one line. The new card is an inline atom — see
/// [InlineAtom] — whose two sides are Markdown and which has an id of its own,
/// so a schedule follows it through any edit.
///
/// **The one rule this file exists to keep: never lose a person's content.**
/// The owner: *"I never want a user to lose content in their cards."* So, as
/// with the table conversion this is modelled on:
///
/// * **It proves the result before returning it.** The converted block is read
///   back, every card line is rebuilt in the old form and compared with the
///   line it came from, and every other line, every other key and the block's
///   whole envelope are compared with the original. Anything less than
///   identical returns null and the caller leaves the block untouched.
/// * **A line that cannot be proven safe is simply left as the text it was.**
///   Nothing is escaped, moved or deleted. It stops being a card, because the
///   old reader is gone, but every character is still on the page.
/// * **It converts only what is clearly a card**: a whole line in the exact old
///   form, with something on both sides, outside a fenced code block, and not
///   a line carrying a tag (a tagged line is a line of notes a card is derived
///   from; turning it into an object would break the tag).
/// * **The old form is read here and never written again.** This file is the
///   one-way converter: old in, new out.
///
/// Whole-line replacement keeps the number of lines, so tags (which record a
/// line index) and every line below a card stay exactly where they were.

/// The old in-flow card, whole line. Kept here rather than imported so that the
/// converter stands on its own when the old reader is removed.
final RegExp _legacyCard = RegExp(r'^\s*\?\[([^\]]*)\]\(([^)]*)\)\s*$');

/// What a build too old to draw a card shows in its place. A sentence with
/// nothing in it that can go out of date — see `TableData.referenceAlt`.
const String cardReferenceAlt = 'update Openote to see the card';

/// A card found on a line, before anything is changed.
class LegacyCardLine {
  const LegacyCardLine(this.line, this.front, this.back);

  /// 0-based line index within the block's text.
  final int line;

  /// The text between the brackets, exactly as written.
  final String front;

  /// The text between the parentheses, exactly as written.
  final String back;

  /// The line this card has today, rebuilt: the proof compares it with the
  /// original.
  String get source => '?[$front]($back)';
}

/// Why a line that looks like an old card was not converted.
enum LegacyCardSkip {
  /// Inside a fenced code block: the text is code, not a card.
  inFence,

  /// A tag points at this line.
  tagged,
}

/// Every old-form card in [text], and every look-alike that was passed over.
///
/// [taggedLines] are the line indices tags point at (see `NoteTag`).
({List<LegacyCardLine> cards, List<(int, LegacyCardSkip)> skipped})
    findLegacyCards(String text, {Set<int> taggedLines = const {}}) {
  final cards = <LegacyCardLine>[];
  final skipped = <(int, LegacyCardSkip)>[];
  if (!text.contains('?[')) return (cards: cards, skipped: skipped);
  final lines = text.split('\n');
  // Which lines are code is the lexer's call, not a toggle on every fence-ish
  // line: a ``` inside a longer fence used to flip it, and a card-shaped line
  // in code was then rewritten and saved (#100).
  final inCode = fencedLines(lines);
  for (var i = 0; i < lines.length; i++) {
    final m = _legacyCard.firstMatch(lines[i]);
    if (m == null) continue;
    final front = m.group(1) ?? '';
    final back = m.group(2) ?? '';
    // Half a card was never a card: the old reader skipped it, and so does
    // this. It is left exactly as it is.
    if (front.trim().isEmpty || back.trim().isEmpty) continue;
    if (inCode[i]) {
      skipped.add((i, LegacyCardSkip.inFence));
      continue;
    }
    if (taggedLines.contains(i)) {
      skipped.add((i, LegacyCardSkip.tagged));
      continue;
    }
    cards.add(LegacyCardLine(i, front, back));
  }
  return (cards: cards, skipped: skipped);
}

/// How many old-form cards a block's text holds. Cheap enough to call on every
/// block when deciding whether a page needs the upgrade at all.
int legacyCardCount(Block b) {
  if (b.type != BlockType.text) return 0;
  final text = b.content['text'];
  if (text is! String) return 0;
  return findLegacyCards(text, taggedLines: _taggedLinesOf(b)).cards.length;
}

Set<int> _taggedLinesOf(Block b) {
  final tags = b.content['tags'];
  final out = <int>{};
  if (tags is List) {
    for (final t in tags) {
      if (t is Map && t['line'] is num) out.add((t['line'] as num).toInt());
    }
  }
  return out;
}

/// The result of upgrading one block.
class CardUpgrade {
  const CardUpgrade({
    required this.block,
    required this.converted,
    required this.moves,
  });

  /// The block with its card lines turned into cards. Same id, same box.
  final Block block;

  /// How many cards were made.
  final int converted;

  /// For each card, the id its review schedule had and the id it has now, so
  /// the schedule is **copied** across at the moment both are known.
  final List<({String oldId, String newId})> moves;
}

/// A card atom's id in the study deck: the block, then the atom.
String cardIdOf(String blockId, String atomId) => '$blockId:$atomId';

/// **The id an upgraded card is given: worked out from the card, not drawn at
/// random.**
///
/// Two devices open the same old notebook and each upgrades the same line. With
/// random ids they would make two different cards from one, the later save
/// would win on every device, and the review schedule an earlier device had
/// carried across would be left pointing at a card that no longer exists. With
/// an id worked out from the block, the line and the two sides, both devices
/// make exactly the same card and whichever save lands last changes nothing.
///
/// The text is in it, so a different card later written on a line that held a
/// deleted one gets a different id and cannot inherit its schedule. The id fits
/// the atom-id grammar (letters and digits).
String cardAtomIdFor(String blockId, LegacyCardLine c) {
  final digest = sha256
      .convert(utf8
          .encode('$blockId\u0000${c.line}\u0000${c.front}\u0000${c.back}'))
      .toString();
  return 'c${digest.substring(0, 24)}';
}

/// Upgrade [b]'s old-form cards, or return null to leave the block alone.
///
/// Null covers both "nothing to do" and "could not prove it", which the caller
/// does not need to tell apart: either way the block is untouched.
/// [atomId] exists for tests; the default is [cardAtomIdFor].
CardUpgrade? upgradeLegacyCards(
  Block b, {
  required String madeIn,
  String Function(LegacyCardLine card)? atomId,
}) {
  if (b.type == BlockType.flashcard) return upgradeCardBox(b, madeIn: madeIn);
  if (b.type != BlockType.text) return null;
  final text = b.content['text'];
  if (text is! String || !text.contains('?[')) return null;
  final found = findLegacyCards(text, taggedLines: _taggedLinesOf(b));
  if (found.cards.isEmpty) return null;

  final newAtomId = atomId ?? ((c) => cardAtomIdFor(b.id, c));
  final existing = InlineAtom.allIn(b.content);
  final lines = text.split('\n');
  final made = <String, LegacyCardLine>{}; // atom id -> the card it came from
  final content = jsonDecode(jsonEncode(b.content)) as Map<String, dynamic>;

  for (final c in found.cards) {
    final id = newAtomId(c);
    // An id that is already taken would overwrite somebody's atom.
    if (existing.containsKey(id) || made.containsKey(id)) return null;
    made[id] = c;
    final atom = InlineAtom(
      id: id,
      type: 'card',
      content: {'front': c.front, 'back': c.back, 'madeIn': madeIn},
    );
    // The line ending (a stray carriage return) stays where it was.
    final cr = lines[c.line].endsWith('\r') ? '\r' : '';
    lines[c.line] = '${atom.reference(cardReferenceAlt)}$cr';
    InlineAtom.putIn(content, atom);
  }
  content['text'] = lines.join('\n');

  final j = jsonDecode(jsonEncode(b.toJson())) as Map<String, dynamic>;
  j['content'] = content;
  final out = Block.fromJson(j);

  if (!_proved(b, out, made)) return null;
  out.updatedAt = nowMs();
  return CardUpgrade(
    block: out,
    converted: made.length,
    moves: [
      for (final e in made.entries)
        (
          oldId: '${b.id}:${e.value.line}',
          newId: cardIdOf(b.id, e.key),
        ),
    ],
  );
}

/// **The proof.** Rebuilds the original from the result and compares.
bool _proved(Block before, Block after, Map<String, LegacyCardLine> made) {
  if (after.id != before.id || after.type != before.type) return false;

  final was = before.content['text'] as String;
  final now = after.content['text'];
  if (now is! String) return false;
  final wasLines = was.split('\n');
  final nowLines = now.split('\n');
  if (wasLines.length != nowLines.length) return false;

  // Each atom must exist, be a card, and carry exactly what the line carried.
  final atoms = InlineAtom.allIn(after.content);
  final byLine = {for (final e in made.entries) e.value.line: e};
  for (var i = 0; i < wasLines.length; i++) {
    final card = byLine[i];
    if (card == null) {
      // A line that is not a card is the very same line, byte for byte.
      if (wasLines[i] != nowLines[i]) return false;
      continue;
    }
    final refs = InlineAtom.referencesIn(nowLines[i]);
    if (refs.length != 1 || refs.single.id != card.key) return false;
    final atom = atoms[card.key];
    if (atom == null || atom.type != 'card') return false;
    if (atom.content['front'] != card.value.front ||
        atom.content['back'] != card.value.back) {
      return false;
    }
    // The line, rebuilt in the old form, is the line it came from.
    final rebuilt = '?[${atom.content['front']}](${atom.content['back']})';
    if (rebuilt != wasLines[i].trim()) return false;
    // The reference is the whole of the new line (plus any carriage return).
    if (nowLines[i].replaceAll('\r', '') !=
        InlineAtom(id: card.key, type: 'card', content: const {})
            .reference(cardReferenceAlt)) {
      return false;
    }
  }

  // Everything else about the block is unchanged: every key except the two
  // this touches, every atom that was already there, and the whole envelope
  // (position, size, order, frame, access and keys this build does not know).
  Map<String, dynamic> rest(Block b) {
    final m = jsonDecode(jsonEncode(b.toJson())) as Map<String, dynamic>;
    final c = Map<String, dynamic>.from(m['content'] as Map)
      ..remove('text')
      ..remove('atoms');
    m['content'] = c;
    m.remove('updatedAt');
    return m;
  }

  if (jsonEncode(rest(before)) != jsonEncode(rest(after))) return false;
  final oldAtoms = InlineAtom.allIn(before.content);
  for (final e in oldAtoms.entries) {
    final kept = atoms[e.key];
    if (kept == null ||
        kept.type != e.value.type ||
        jsonEncode(kept.content) != jsonEncode(e.value.content)) {
      return false;
    }
  }
  // Exactly the cards we made were added, and nothing else.
  if (atoms.length != oldAtoms.length + made.length) return false;
  return true;
}

// ── A card box becomes a text box holding a card ───────────────────────────
//
// The owner, after a hand test: *"We are now starting to have different types
// of objects again, i want one that is inserted to be just inserting a box then
// inserting it into that, so people can type next to it."* So there is ONE
// card: an object in a text box. A box of its own (`BlockType.flashcard`, made
// by Insert ▸ Flashcard in v1.0.2 and in early v1.0.3 builds) becomes a text
// box, with the same id, place and width, whose writing is that one card.

/// The id a card box's card is given: worked out from the box and its two
/// sides, for the same reason as [cardAtomIdFor] (two devices upgrading the
/// same box make the same card).
String cardBoxAtomIdFor(String blockId, String front, String back) {
  final digest = sha256
      .convert(utf8.encode('$blockId\u0000box\u0000$front\u0000$back'))
      .toString();
  return 'c${digest.substring(0, 24)}';
}

/// Turn the card box [b] into a text box holding its card, or return null and
/// leave it alone.
///
/// The same promise as the line cards: **proved before it is returned.** The
/// two sides must come back character for character, every other content key
/// and the block's whole envelope must be unchanged (save the type, and a
/// fixed height a text box would be squeezed by: a card box ignored its height
/// and was always as tall as its card), and the schedule is moved from
/// `<block>:0`, the id a box card was studied under, to the new card's.
CardUpgrade? upgradeCardBox(Block b, {required String madeIn}) {
  if (b.type != BlockType.flashcard) return null;
  final rawFront = b.content['front'] ?? '';
  final rawBack = b.content['back'] ?? '';
  // Something this build did not write: not a card it can vouch for.
  if (rawFront is! String || rawBack is! String) return null;
  if (b.content.containsKey('text') || b.content.containsKey('atoms')) {
    return null;
  }
  final id = cardBoxAtomIdFor(b.id, rawFront, rawBack);
  final atom = InlineAtom(
    id: id,
    type: 'card',
    content: {'front': rawFront, 'back': rawBack, 'madeIn': madeIn},
  );

  final j = jsonDecode(jsonEncode(b.toJson())) as Map<String, dynamic>;
  final content = Map<String, dynamic>.from(j['content'] as Map)
    ..remove('front')
    ..remove('back');
  content['text'] = atom.reference(cardReferenceAlt);
  // The box keeps the width it had: a card is as wide as its box, and a box
  // measured from its writing would shrink to nothing around one.
  content['autoWidth'] = false;
  InlineAtom.putIn(content, atom);
  j
    ..['type'] = BlockType.text.name
    ..['h'] = null
    ..['content'] = content;
  final out = Block.fromJson(j);

  if (!_provedBox(b, out, id)) return null;
  out.updatedAt = nowMs();
  return CardUpgrade(
    block: out,
    converted: 1,
    moves: [(oldId: '${b.id}:0', newId: cardIdOf(b.id, id))],
  );
}

bool _provedBox(Block before, Block after, String atomId) {
  if (after.id != before.id || after.type != BlockType.text) return false;
  final atoms = InlineAtom.allIn(after.content);
  if (atoms.length != 1) return false;
  final atom = atoms[atomId];
  if (atom == null || atom.type != 'card') return false;
  if (atom.content['front'] != (before.content['front'] ?? '') ||
      atom.content['back'] != (before.content['back'] ?? '')) {
    return false;
  }
  final text = after.content['text'];
  if (text is! String) return false;
  final refs = InlineAtom.referencesIn(text);
  if (refs.length != 1 || refs.single.id != atomId) return false;
  if (text != atom.reference(cardReferenceAlt)) return false;

  Map<String, dynamic> rest(Block b, Set<String> drop) {
    final m = jsonDecode(jsonEncode(b.toJson())) as Map<String, dynamic>;
    final c = Map<String, dynamic>.from(m['content'] as Map);
    for (final k in drop) {
      c.remove(k);
    }
    m['content'] = c;
    m
      ..remove('updatedAt')
      ..remove('type')
      ..remove('h');
    return m;
  }

  return jsonEncode(rest(before, {'front', 'back', 'autoWidth'})) ==
      jsonEncode(rest(after, {'text', 'atoms', 'autoWidth'}));
}
