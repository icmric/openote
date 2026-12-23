import 'package:flutter/material.dart';

/// The icons a notebook, section or page can be given (issue #117), by the
/// name saved for each.
///
/// Material's outline set, which the rest of the app is drawn in. The names
/// are stored in people's notebooks: never change one once released. A name
/// this build does not know (from a newer one) draws the item's own icon.
const Map<String, IconData> itemIcons = {
  'book': Icons.menu_book_outlined,
  'school': Icons.school_outlined,
  'science': Icons.science_outlined,
  'biology': Icons.biotech_outlined,
  'maths': Icons.calculate_outlined,
  'function': Icons.functions,
  'code': Icons.code,
  'globe': Icons.language,
  'law': Icons.gavel_outlined,
  'art': Icons.palette_outlined,
  'music': Icons.music_note_outlined,
  'film': Icons.movie_outlined,
  'sport': Icons.sports_soccer_outlined,
  'food': Icons.restaurant_outlined,
  'travel': Icons.flight_outlined,
  'work': Icons.work_outline,
  'home': Icons.home_outlined,
  'money': Icons.payments_outlined,
  'heart': Icons.favorite_outline,
  'nature': Icons.eco_outlined,
  'idea': Icons.lightbulb_outline,
  'star': Icons.star_outline,
};

const String _emoji = 'e:';

final RegExp _emojiRe = RegExp(
    r'\p{Extended_Pictographic}|\p{Regional_Indicator}|[0-9#*]\uFE0F?\u20E3',
    unicode: true);

/// What is saved for the emoji in [typed], or null when there is none. Only
/// the last one is taken, so typing a second replaces the first.
String? emojiToken(String typed) {
  final found = typed.characters.where(_emojiRe.hasMatch).lastOrNull;
  return found == null ? null : '$_emoji$found';
}

/// The emoji a saved [token] stands for, or null when it is not one.
String? emojiOf(String? token) {
  if (token == null || !token.startsWith(_emoji)) return null;
  // Read back through the same check: the token may have come from another
  // device, and a whole sentence must not be drawn in a 16-point space.
  return emojiToken(token.substring(_emoji.length))?.substring(_emoji.length);
}

/// The icon picked for something in the sidebar, in its colour; [own] when
/// none was, or when this build cannot draw the one that was.
class ItemIcon extends StatelessWidget {
  const ItemIcon(
      {super.key,
      required this.token,
      required this.color,
      required this.own,
      this.size = 16});
  final String? token;
  final Color color;
  final Widget own;
  final double size;

  @override
  Widget build(BuildContext context) {
    final emoji = emojiOf(token);
    if (emoji != null) {
      return SizedBox(
        width: size,
        height: size,
        child: FittedBox(
            child: Text(emoji,
                // A picture, not writing: it does not grow with the text size.
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontSize: 14, height: 1.1))),
      );
    }
    final icon = itemIcons[token];
    return icon == null ? own : Icon(icon, size: size, color: color);
  }
}
