/// Icon and colour, in one small panel (issue #117).
///
/// The sidebar changes as you click and there is nothing to save: click away
/// to close it. The first icon is the item's own, which is how one is taken
/// off again; the last is a plus, for an emoji of your own.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/item_icons.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'icon_tap.dart';
import 'notebook_details.dart' show colourName;

/// What is being changed: a notebook, a section or a page.
class IconColourTarget {
  const IconColourTarget({
    required this.colours,
    required this.colour,
    required this.setColour,
    required this.icon,
    required this.setIcon,
    required this.own,
  });

  /// The colours on offer. A null is "no colour" (a page's usual grey).
  final List<String?> colours;
  final String? Function() colour;
  final ValueChanged<String?> setColour;
  final String? Function() icon;
  final ValueChanged<String?> setIcon;

  /// Its own icon, drawn in the colour given.
  final Widget Function(Color colour) own;
}

Future<void> showIconAndColour(
    BuildContext context, IconColourTarget target, Offset at) {
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
  return showMenu<void>(
    context: context,
    position: RelativeRect.fromRect(at & Size.zero, Offset.zero & overlay.size),
    items: [
      // Not a menu item: the panel's own buttons do the work, and clicking one
      // leaves it open.
      PopupMenuItem<void>(
        enabled: false,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        // A disabled item dims every icon in it; these are its buttons.
        child: IconTheme.merge(
            data: const IconThemeData(opacity: 1),
            child: _Panel(target: target)),
      ),
    ],
  );
}

/// The emoji offered under the plus; any other can be typed or pasted.
const _common = [
  '📚', '✏️', '📝', '📌', '🎓', '🧪', //
  '🧮', '💻', '🌍', '🎨', '🎵', '⚽', //
  '🍎', '✈️', '💼', '🏠', '❤️', '🌱',
];

class _Panel extends StatefulWidget {
  const _Panel({required this.target});
  final IconColourTarget target;

  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  // Six across fill the width a menu rounds itself up to.
  static const double _cell = 42;
  static const int _across = 6;

  final _typed = TextEditingController();
  late bool _emojiOpen = emojiOf(widget.target.icon()) != null;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _pick(String? token) {
    widget.target.setIcon(token);
    setState(() {});
  }

  Widget _box(BuildContext context,
      {required String label,
      required bool on,
      required VoidCallback onTap,
      required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: label,
      button: true,
      selected: on,
      excludeSemantics: true,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: OnoteRadius.lgAll,
        onTap: onTap,
        child: Container(
          width: _cell,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? scheme.primary.withValues(alpha: .14) : null,
            borderRadius: OnoteRadius.lgAll,
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final t = widget.target;
    final colour = t.colour();
    final icon = t.icon();
    final paint = colour == null && t.colours.contains(null)
        ? s.textSecondary
        : sectionColorIn(context, colour);
    final known = emojiOf(icon) != null || itemIcons.containsKey(icon);
    return SizedBox(
      width: _cell * _across,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final c in t.colours)
                IconTap(
                  // The chosen one carries a tick, so colour is never the only
                  // sign of which it is (style guide §9).
                  icon: c == colour
                      ? Icons.check_circle
                      : c == null
                          ? Icons.circle_outlined
                          : Icons.circle,
                  label: c == null ? l.iconNoColour : colourName(l, c),
                  size: OnoteIcon.lg,
                  width: 24,
                  height: 32,
                  color: c == null
                      ? s.textSecondary
                      : sectionColorIn(context, c),
                  onPressed: () {
                    t.setColour(c);
                    setState(() {});
                  },
                ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(children: [
            _box(context,
                label: l.iconOwn,
                on: !known,
                onTap: () => _pick(null),
                child: t.own(paint)),
            for (final e in itemIcons.entries)
              _box(context,
                  label: _iconName(l, e.key),
                  on: icon == e.key,
                  onTap: () => _pick(e.key),
                  child: Icon(e.value, size: OnoteIcon.lg, color: paint)),
            _box(context,
                label: l.iconEmoji,
                on: emojiOf(icon) != null,
                onTap: () => setState(() => _emojiOpen = !_emojiOpen),
                child: Icon(Icons.add, size: OnoteIcon.lg, color: s.textSecondary)),
          ]),
          if (_emojiOpen) ...[
            const SizedBox(height: 6),
            TextField(
              controller: _typed,
              autofocus: true,
              style: OnoteType.ui,
              decoration: InputDecoration(
                isDense: true,
                hintText: l.iconEmoji,
                prefixIcon: const Icon(Icons.emoji_emotions_outlined, size: OnoteIcon.md),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 34, minHeight: 34),
              ),
              onChanged: (v) {
                final token = emojiToken(v);
                if (token != null) _pick(token);
              },
            ),
            const SizedBox(height: 4),
            Wrap(children: [
              for (final e in _common)
                _box(context,
                    label: e,
                    on: icon == emojiToken(e),
                    onTap: () => _pick(emojiToken(e)),
                    child: ItemIcon(
                        token: emojiToken(e),
                        color: paint,
                        size: 20,
                        own: const SizedBox())),
            ]),
          ],
        ],
      ),
    );
  }
}

String _iconName(L l, String token) => switch (token) {
      'book' => l.iconBook,
      'school' => l.iconSchool,
      'science' => l.iconScience,
      'biology' => l.iconBiology,
      'maths' => l.iconMaths,
      'function' => l.iconFunction,
      'code' => l.iconCode,
      'globe' => l.iconGlobe,
      'law' => l.iconLaw,
      'art' => l.iconArt,
      'music' => l.iconMusic,
      'film' => l.iconFilm,
      'sport' => l.iconSport,
      'food' => l.iconFood,
      'travel' => l.iconTravel,
      'work' => l.iconWork,
      'home' => l.iconHome,
      'money' => l.iconMoney,
      'heart' => l.iconHeart,
      'nature' => l.iconNature,
      'idea' => l.iconIdea,
      'star' => l.iconStar,
      _ => token,
    };
