/// **Server tiles**: the way a server is picked from a few (the join box and
/// Move to my server; Eric chose "C, server tiles", 24 December 2026). A
/// tile is an outlined rounded rectangle with the server's icon over its
/// name; the chosen one is outlined in the ink hue on a faint tint of it,
/// like a [ChoiceCard]. Three to a row, wrapping, so four or five servers
/// still read at a glance; a long list scrolls in whatever holds it.
library;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class ServerTile extends StatelessWidget {
  const ServerTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.address,
    this.detail,
    this.icon = Icons.dns_outlined,
  });

  /// The server's name (two lines at most).
  final String label;

  /// Its address, shown as a tooltip: it tells apart two servers of the same
  /// name.
  final String? address;

  /// A line under the name, for telling two servers of the same name apart.
  final String? detail;
  final bool selected;
  final VoidCallback? onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final tile = Material(
      color:
          selected ? scheme.primary.withValues(alpha: .10) : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: OnoteRadius.mdAll,
        side: BorderSide(
            color: selected ? scheme.primary : s.border,
            width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: OnoteRadius.mdAll,
        onTap: onTap,
        mouseCursor:
            onTap == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
        child: Container(
          // Tiles in a row are the same height, one line or two.
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: OnoteIcon.lg,
                  color: selected ? scheme.primary : s.textSecondary),
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: OnoteType.small.copyWith(
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: s.textPrimary)),
              if (detail != null)
                Text(detail!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OnoteType.caption.copyWith(color: s.textSecondary)),
            ],
          ),
        ),
      ),
    );
    final tip =
        address == null ? tile : Tooltip(message: address!, child: tile);
    return Semantics(
        selected: selected, button: true, label: label, child: tip);
  }
}

/// Tiles three to a row, two when it is narrow. Scrolls when there are more rows than [maxHeight].
class ServerTiles extends StatelessWidget {
  const ServerTiles({super.key, required this.tiles, this.maxHeight = 260});
  final List<Widget> tiles;
  final double maxHeight;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        child: LayoutBuilder(builder: (context, c) {
          final across = c.maxWidth < 330 ? 2 : 3;
          final w =
              ((c.maxWidth - (across - 1) * _gap) / across).floorToDouble();
          return Wrap(spacing: _gap, runSpacing: _gap, children: [
            for (final t in tiles) SizedBox(width: w, child: t),
          ]);
        }),
      ),
    );
  }
}
