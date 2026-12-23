/// The mark beside a notebook, a section or a page: the icon picked for it,
/// or its own. One place, so the sidebar, search and the notebook list never
/// show the same thing two ways.
library;

import 'package:flutter/material.dart';

import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/item_icons.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';

/// A section's own ring, in [color].
class SectionRing extends StatelessWidget {
  const SectionRing({super.key, required this.color, this.size = 16});
  final Color color;
  final double size;

  // The painter draws in a 16-point square.
  @override
  Widget build(BuildContext context) => SizedBox(
      width: size,
      height: size,
      child: FittedBox(
          child: SizedBox(
              width: 16,
              height: 16,
              child: CustomPaint(painter: SectionRingPainter(color)))));
}

/// With sidebar icons turned off, the colour is still there, as a line.
class _ColourLine extends StatelessWidget {
  const _ColourLine(this.color);
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
      width: 3,
      height: 16,
      decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(2)));
}

class SectionMark extends StatelessWidget {
  const SectionMark({super.key, required this.section, this.plain = false});
  final TreeNode section;

  /// Icons are turned off: a line of its colour instead.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final color = sectionColorIn(context, section.color);
    return plain
        ? _ColourLine(color)
        : ItemIcon(
            token: section.icon,
            color: color,
            own: SectionRing(color: color));
  }
}

/// The colour a page's icon is drawn in: its own, or the quiet grey a page
/// has until it is given one.
Color pageColour(BuildContext context, TreeNode page) => page.color == null
    ? context.surfaces.textSecondary
    : sectionColorIn(context, page.color);

class PageMark extends StatelessWidget {
  const PageMark(
      {super.key,
      required this.page,
      this.selected = false,
      this.plain = false,
      this.size = 16});
  final TreeNode page;
  final bool selected;
  final bool plain;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (plain) {
      return _ColourLine(page.color == null ? null : pageColour(context, page));
    }
    final color = selected && page.color == null
        ? Theme.of(context).colorScheme.primary
        : pageColour(context, page);
    return ItemIcon(
        token: page.icon,
        color: color,
        size: size,
        own: Icon(
            page.level == 0
                ? Icons.description_outlined
                : Icons.subdirectory_arrow_right,
            size: size,
            color: color));
  }
}

class NotebookMark extends StatelessWidget {
  const NotebookMark(
      {super.key,
      required this.app,
      required this.notebookId,
      this.colour,
      this.plain = false,
      this.size = 18});
  final AppState app;
  final String notebookId;

  /// In place of the notebook's own: a class's notebooks wear the class's.
  final Color? colour;
  final bool plain;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color =
        colour ?? sectionColorIn(context, app.notebookColour(notebookId));
    return plain
        ? _ColourLine(color)
        : ItemIcon(
            token: app.notebookIcon(notebookId),
            color: color,
            size: size,
            own: NotebookIcon(color: color, size: size));
  }
}
