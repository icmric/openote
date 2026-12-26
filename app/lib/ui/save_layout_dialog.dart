/// **Keep a notebook's sections as a layout** for new notebooks. For a team lead it is their own; for an admin there
/// is a switch to make it for everyone. The server decides who may, so this only offers what it will accept.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import 'onote_dialog.dart';

Future<void> showSaveLayoutDialog(BuildContext context, AppState app, String nb) =>
    showOnoteDialog<void>(context: context, builder: (_) => _SaveLayoutDialog(app, nb));

class _SaveLayoutDialog extends StatefulWidget {
  const _SaveLayoutDialog(this.app, this.nb);
  final AppState app;
  final String nb;

  @override
  State<_SaveLayoutDialog> createState() => _SaveLayoutDialogState();
}

class _SaveLayoutDialogState extends State<_SaveLayoutDialog> {
  final _name = TextEditingController();
  late final _targets = widget.app.layoutTargets();
  bool _everyone = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || _targets.isEmpty) return;
    final t = _targets.first;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await widget.app.saveLayout(t.account,
        name: name,
        sections: widget.app.topSectionNames(widget.nb),
        shared: _everyone && t.mayShare);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = L.of(context).serverErrOffline;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final mayShare = _targets.isNotEmpty && _targets.first.mayShare;
    return AlertDialog(
      title: Text(l.layoutSaveTitle),
      content: DialogBody(width: 380, error: _error, children: [
        TextField(
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(hintText: l.layoutNameHint),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _busy ? null : _save(),
        ),
        if (mayShare)
          DialogSwitch(
            title: l.layoutForEveryone,
            value: _everyone,
            onChanged: _busy ? null : (v) => setState(() => _everyone = v),
          ),
      ]),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _busy || _name.text.trim().isEmpty ? null : _save,
            child: Text(l.layoutSaveButton)),
      ],
    );
  }
}
