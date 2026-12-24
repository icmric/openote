import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// One server in [ServerTiles]: [value] is what choosing it gives back.
class ServerTile {
  const ServerTile(
      {required this.value,
      required this.name,
      required this.address,
      this.icon = Icons.dns_outlined});

  final String value;
  final String name;

  /// In the tooltip, and under the name when two servers share one. Empty
  /// for a tile that is not a server yet.
  final String address;
  final IconData icon;
}

/// **Which server**, as tiles of an icon and a name (style guide §7a): three
/// to a row, two when it is narrow. Past three rows they scroll on their own,
/// with the next row showing, so the buttons below never leave the screen.
class ServerTiles extends StatelessWidget {
  const ServerTiles(
      {super.key,
      required this.tiles,
      required this.chosen,
      required this.onChoose,
      required this.label});

  final List<ServerTile> tiles;

  /// The chosen tile's value, or null while none is.
  final String? chosen;

  /// Null while nothing may be changed.
  final ValueChanged<String>? onChoose;

  /// Read out for the group; not shown.
  final String label;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.textScalerOf(context).scale(84);
    final names = <String, int>{};
    for (final t in tiles) {
      names[t.name] = (names[t.name] ?? 0) + 1;
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: LayoutBuilder(builder: (context, box) {
        final across = box.maxWidth < 330 ? 2 : 3;
        // Rounded down, or a hair too much would start a new row early.
        final width =
            ((box.maxWidth - _gap * (across - 1)) / across).floorToDouble();
        final grid = Wrap(spacing: _gap, runSpacing: _gap, children: [
          for (final t in tiles)
            SizedBox(
                width: width,
                height: height,
                child: _Tile(
                    tile: t,
                    selected: t.value == chosen,
                    showAddress: names[t.name]! > 1 && t.address.isNotEmpty,
                    onTap:
                        onChoose == null ? null : () => onChoose!(t.value))),
        ]);
        if ((tiles.length / across).ceil() <= 3) return grid;
        return SizedBox(
            height: height * 3.5 + _gap * 3,
            child: SingleChildScrollView(child: grid));
      }),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.tile,
      required this.selected,
      required this.showAddress,
      required this.onTap});

  final ServerTile tile;
  final bool selected;
  final bool showAddress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
        borderRadius: OnoteRadius.mdAll,
        side: BorderSide(
            color: selected ? scheme.primary : s.border,
            width: selected ? 2 : 1));
    return Semantics(
      button: true,
      selected: selected,
      child: Tooltip(
        message: tile.address.isEmpty
            ? tile.name
            : '${tile.name}\n${tile.address}',
        excludeFromSemantics: true,
        child: Material(
          color: selected
              ? scheme.primary.withValues(alpha: .10)
              : Colors.transparent,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            mouseCursor: onTap == null
                ? SystemMouseCursors.basic
                : SystemMouseCursors.click,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(tile.icon,
                      size: 22,
                      color: selected ? scheme.primary : s.textSecondary),
                  const SizedBox(height: 6),
                  Text(tile.name,
                      textAlign: TextAlign.center,
                      maxLines: showAddress ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: OnoteType.small.copyWith(color: s.textPrimary)),
                  if (showAddress)
                    Text(tile.address,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            OnoteType.caption.copyWith(color: s.textSecondary)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
