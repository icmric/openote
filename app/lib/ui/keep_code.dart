import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../export/save_where.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';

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
      if (_error != null) DialogError(_error!, top: 8),
    ]);
  }
}

/// Shows a new key the one time it can be seen. It closes only once the
/// person says they have kept it.
Future<void> showKeyOnce(BuildContext context,
        {required String code,
        required String title,
        required String body,
        required String warn}) =>
    showOnoteDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => ShowKeyDialog(
            code: code, title: title, body: body, warn: warn));

/// The backup key, shown once (docs/server/05 §5, board B8).
class ShowKeyDialog extends StatefulWidget {
  const ShowKeyDialog(
      {super.key,
      required this.code,
      required this.title,
      required this.body,
      required this.warn});
  final String code;
  final String title;
  final String body;
  final String warn;

  @override
  State<ShowKeyDialog> createState() => _ShowKeyDialogState();
}

class _ShowKeyDialogState extends State<ShowKeyDialog> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    return AlertDialog(
      title: Text(widget.title),
      content: DialogBody(
        width: 440,
        children: [
          Text(widget.body, style: prose),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
                color: s.chrome2,
                border: Border.all(color: s.border),
                borderRadius: OnoteRadius.mdAll),
            child: SelectableText(widget.code,
                textAlign: TextAlign.center,
                style: OnoteType.mono.copyWith(
                    fontSize: 15,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          Center(
            child: KeepCodeButtons(
                code: widget.code,
                fileName: l.serverBackupKeyFile,
                text: '${l.serverBackupKeyFile}: ${widget.code}\r\n',
                onSaved: () => setState(() => _saved = true)),
          ),
          const SizedBox(height: 8),
          Text(widget.warn, style: prose),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _saved,
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l.serverBackupKeySaved,
                style: const TextStyle(fontSize: 13)),
            onChanged: (v) => setState(() => _saved = v == true),
          ),
        ],
      ),
      actions: [
        FilledButton(
            onPressed: _saved ? () => Navigator.pop(context) : null,
            child: Text(l.commonDone)),
      ],
    );
  }
}
