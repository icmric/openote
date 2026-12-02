import 'package:flutter/material.dart';

import '../core/system_fonts.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';

/// Searchable system-font picker (§7a.3): every installed family, each row
/// rendered in its own face. Returns the family name, or null.
Future<String?> showFontPicker(BuildContext context, {String? current}) {
  return showOnoteDialog<String>(
    context: context,
    builder: (ctx) => _FontPickerDialog(current: current),
  );
}

class _FontPickerDialog extends StatefulWidget {
  const _FontPickerDialog({this.current});
  final String? current;

  @override
  State<_FontPickerDialog> createState() => _FontPickerDialogState();
}

class _FontPickerDialogState extends State<_FontPickerDialog> {
  String _query = '';

  /// The app's own face, first in the list. Stands for "no font set", which
  /// is what picking it returns (an empty name).
  static const _default = '';

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    String shownName(String f) => f == _default ? l.fontDefault : f;
    return AlertDialog(
      title: Text(l.barTextFont),
      content: SizedBox(
        width: 360,
        height: 420,
        child: Column(children: [
          TextField(
            autofocus: true,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search, size: 18),
              hintText: l.fontSearch,
            ),
            onChanged: (v) => setState(() => _query = v.toLowerCase()),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<String>>(
              future: SystemFonts.families(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = [
                  _default,
                  // The bundled faces never appear in the OS font enumeration,
                  // so they'd be unpickable without this — and they are the
                  // two we most want people to pick.
                  'Inter',
                  'JetBrains Mono',
                  ...snap.data!.where(
                      (f) => f != 'Inter' && f != 'JetBrains Mono'),
                ];
                final shown = _query.isEmpty
                    ? all
                    : [
                        for (final f in all)
                          if (shownName(f).toLowerCase().contains(_query)) f
                      ];
                if (shown.isEmpty) {
                  return Center(
                      child: Text(l.fontNoMatch,
                          style:
                              TextStyle(color: context.surfaces.textSecondary)));
                }
                return ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, i) {
                    final f = shown[i];
                    final isCurrent = f == widget.current ||
                        (f == _default &&
                            (widget.current == null || widget.current == ''));
                    return ListTile(
                      dense: true,
                      selected: isCurrent,
                      title: Text(
                        shownName(f),
                        style: TextStyle(
                            fontSize: 15,
                            fontFamily: f == _default ? null : f),
                      ),
                      subtitle: f == _default
                          ? null
                          : Text(l.fontSample,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontFamily: f,
                                  color: context.surfaces.textSecondary)),
                      onTap: () => Navigator.pop(context, f),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
      ],
    );
  }
}
