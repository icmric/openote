import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../export/save_where.dart';
import '../l10n/l10n.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';

/// The ways to keep a code that is shown once: **Copy**, or **Save** it as a
/// small text file where the person chooses (Eric, 24 Dec).
class KeepCodeButtons extends StatefulWidget {
  const KeepCodeButtons(
      {super.key,
      required this.code,
      required this.fileName,
      required this.text,
      required this.onSaved,
      this.choose = _choose});

  /// What Copy puts on the clipboard.
  final String code;

  /// The file's suggested name, without `.txt`.
  final String fileName;

  /// What the file says.
  final String text;

  /// The file is written: the person has kept the code.
  final VoidCallback onSaved;

  /// Asks where to save (a test answers for the system's dialog).
  final Future<SaveSpot?> Function(String name) choose;

  static Future<SaveSpot?> _choose(String name) =>
      chooseSaveLocation(suggestedName: name);

  @override
  State<KeepCodeButtons> createState() => _KeepCodeButtonsState();
}

class _KeepCodeButtonsState extends State<KeepCodeButtons> {
  String? _error;

  Future<void> _save() async {
    try {
      final spot = await widget.choose('${widget.fileName}.txt');
      if (spot == null) return;
      await File(spot.path).writeAsString(widget.text, flush: true);
      if (await finishSave(spot.path) == null || !mounted) return;
      setState(() => _error = null);
      widget.onSaved();
    } on Object catch (e) {
      final why = e is FileSystemException ? e.osError?.message ?? '' : '';
      if (mounted) {
        setState(() => _error = L.of(context).barSaveFailed(why).trim());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            OutlinedButton.icon(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: widget.code)),
                icon: const Icon(Icons.copy, size: OnoteIcon.sm),
                label: Text(l.commonCopy)),
            OutlinedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.file_download_outlined,
                    size: OnoteIcon.sm),
                label: Text(l.serverSignInSave)),
          ]),
      if (_error != null) ...[
        const SizedBox(height: 8),
        Text(_error!,
            style: const TextStyle(
                fontSize: 12, height: 1.4, color: OnoteColors.danger)),
      ],
    ]);
  }
}
