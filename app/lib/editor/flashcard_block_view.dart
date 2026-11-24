import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/material.dart';

import '../model/inline_atom.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import 'card_view.dart';

/// **A card box from before a card was always an object in a text box.**
///
/// `BlockType.flashcard` is upgraded to a text box holding its card as its
/// page opens (`upgradeCardBox`). This draws one that has not been yet: in a
/// notebook that cannot be written, or one an AI helper has just put on the
/// open page.
///
/// **It has no editor of its own.** The pencil upgrades the box there and then
/// and opens the card in the one card editor every card uses, so there is a
/// single way a card is written. Where the box cannot be upgraded (a notebook
/// that cannot be written) there is no pencil, which is right: it could not
/// be saved either.
class FlashcardBlockView extends StatelessWidget {
  const FlashcardBlockView({super.key, required this.block, required this.app});
  final Block block;
  final AppState app;

  Uint8List? _image(String src) {
    if (app.notebookId == null || !src.startsWith('sha256:')) return null;
    return app.blob(src);
  }

  /// Upgrade this box into a text box holding its card, then write the card.
  void _write(bool back) {
    if (app.upgradeBlockCards(block.id) == 0) return;
    final b = app.blockById(block.id);
    if (b == null) return;
    final card = InlineAtom.allIn(b.content)
        .values
        .where((a) => a.type == 'card')
        .firstOrNull;
    if (card != null) app.writeCard(b.id, card.id, back: back);
  }

  @override
  Widget build(BuildContext context) {
    final nb = app.notebookId;
    final writable = nb != null && !app.notebookIsReadOnly(nb);
    return CardFlip(
      front: block.content['front'] as String? ?? '',
      back: block.content['back'] as String? ?? '',
      selected: app.selectedBlockId == block.id,
      imageResolver: _image,
      onEdit: writable ? _write : null,
    );
  }
}
