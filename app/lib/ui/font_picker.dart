/// The Font window: every font on this device, each row in its own face.
library;

import 'package:flutter/material.dart';

import '../core/system_fonts.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'search_list.dart';

/// Opens the window (§7a.3). The family's name, '' for the app's own font, or
/// null when it is closed without a choice.
Future<String?> showFontPicker(BuildContext context, {String? current}) =>
    showOnoteDialog<String>(
      context: context,
      builder: (_) => _FontPicker(current: current ?? _default),
    );

/// The app's own face, first in the list, which is no font set.
const _default = '';

/// The faces that come with Openote. A device's list never has them, and they
/// are the two we most want people to pick.
const _bundled = ['Inter', 'JetBrains Mono'];

class _FontPicker extends StatefulWidget {
  const _FontPicker({required this.current});
  final String current;

  @override
  State<_FontPicker> createState() => _FontPickerState();
}

class _FontPickerState extends State<_FontPicker> {
  final _families = SystemFonts.families();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    String nameOf(String f) => f == _default ? l.fontDefault : f;
    return SearchWindow(
      title: l.barTextFont,
      list: FutureBuilder<List<String>>(
        future: _families,
        builder: (context, snap) {
          if (!snap.hasData) return const DialogLoading();
          final all = [
            _default,
            ..._bundled,
            ...snap.data!.where((f) => !_bundled.contains(f)),
          ];
          return SearchList<String>(
            groups: (typed) => [
              (
                null,
                [
                  for (final f in all)
                    if (nameOf(f).toLowerCase().contains(typed.toLowerCase())) f
                ]
              )
            ],
            hint: l.fontSearch,
            noMatch: l.fontNoMatch,
            itemPadding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            onPick: (f) => Navigator.pop(context, f),
            item: (context, f, _) => _row(context, f, nameOf(f)),
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, String f, String name) {
    final face = f == _default ? null : f;
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: OnoteType.ui.copyWith(fontSize: 15, fontFamily: face)),
          if (face != null)
            Text(L.of(context).fontSample,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    OnoteType.small.quiet(context).copyWith(fontFamily: face)),
        ]),
      ),
      if (f == widget.current) const Icon(Icons.check, size: OnoteIcon.sm),
    ]);
  }
}
