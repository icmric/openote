import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// One way in, as a tappable card: an icon, a name and a line saying what it
/// costs. The Import window's rows and the OneNote window's other ways.
class RouteCard extends StatelessWidget {
  const RouteCard({
    super.key,
    required this.title,
    required this.body,
    required this.icon,
    required this.onTap,
    this.tag,
    this.note,
    this.enabled = true,
  });

  final String title;

  /// A small bordered word beside the title, such as BETA.
  final String? tag;
  final String body;

  /// The smaller print underneath: a caveat, never a second sentence of the
  /// same thought.
  final String? note;
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Opacity(
      opacity: enabled ? 1 : OnoteAlpha.disabled,
      child: Material(
        color: s.chrome2,
        shape: RoundedRectangleBorder(
          borderRadius: OnoteRadius.mdAll,
          side: BorderSide(color: s.border),
        ),
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: OnoteRadius.mdAll,
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(OnoteSpace.x5),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: OnoteIcon.lg, color: s.textSecondary),
              const SizedBox(width: OnoteSpace.x5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                        spacing: OnoteSpace.x3,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(title,
                              style: OnoteType.uiStrong
                                  .copyWith(color: s.textPrimary)),
                          if (tag != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: OnoteSpace.x3),
                              decoration: BoxDecoration(
                                borderRadius: OnoteRadius.smAll,
                                border: Border.all(color: s.border),
                              ),
                              child: Text(tag!,
                                  style: OnoteType.caption
                                      .copyWith(color: s.textSecondary)),
                            ),
                        ]),
                    const SizedBox(height: OnoteSpace.x1),
                    Text(body,
                        style: OnoteType.small
                            .copyWith(color: s.textSecondary, height: 1.4)),
                    if (note != null) ...[
                      const SizedBox(height: OnoteSpace.x2),
                      Text(note!,
                          style: OnoteType.caption
                              .copyWith(color: s.textSecondary, height: 1.4)),
                    ],
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
