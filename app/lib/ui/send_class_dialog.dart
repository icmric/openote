/// **Send an imported class notebook to a team** (Eric, 26 Dec 2026). The lead picks the team and checks which
/// person each student is. Nothing is matched without this screen: the person shown against a student is the person
/// the lead chose. A student who has not joined yet is held, and matched later.
library;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../onenote/class_notebook.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';

Future<void> showSendClassDialog(BuildContext context, AppState app, String nb,
        {@visibleForTesting
        List<({ServerAccount account, String spaceId, String name})>? debugTeams,
        @visibleForTesting List<ServerPerson>? debugPeople}) =>
    showOnoteDialog<void>(
        context: context,
        builder: (_) => _SendClassDialog(app, nb, debugTeams, debugPeople));

class _SendClassDialog extends StatefulWidget {
  const _SendClassDialog(this.app, this.nb, this.debugTeams, this.debugPeople);
  final AppState app;
  final String nb;
  final List<({ServerAccount account, String spaceId, String name})>? debugTeams;
  final List<ServerPerson>? debugPeople;

  @override
  State<_SendClassDialog> createState() => _SendClassDialogState();
}

class _SendClassDialogState extends State<_SendClassDialog> {
  late final ClassNotebookShape? _shape = widget.app.classShapeOf(widget.nb);
  late final _teams = widget.debugTeams ?? widget.app.leadTeams();
  int _team = 0;
  List<ServerPerson> _people = const [];
  // Student folder name to the chosen person's id, null for "Not joined yet".
  final _chosen = <String, String?>{};
  bool _busy = false;
  String? _result;

  @override
  void initState() {
    super.initState();
    _loadPeople();
  }

  Future<void> _loadPeople() async {
    if (_teams.isEmpty) return;
    final t = _teams[_team];
    try {
      final people = widget.debugPeople ??
          [
            for (final m in ((await t.account
                        .manage('GET', '/api/v1/spaces/${t.spaceId}/members'))['items']
                    as List? ??
                const []))
              if (m is Map && m['spaceRole'] == 'member')
                ServerPerson(id: '${m['person']}', name: '${m['name']}')
          ];
      if (!mounted) return;
      setState(() {
        _people = people;
        _chosen.clear();
        // A name that fits exactly one person is put forward. The lead sees it and can change it.
        for (final s in _shape?.students ?? const <String>[]) {
          final m = matchStudent(studentName: s, people: people);
          _chosen[s] = m.kind == MatchKind.none ? null : m.person!.id;
        }
      });
    } catch (_) {}
  }

  Future<void> _send() async {
    final l = L.of(context);
    final t = _teams[_team];
    final shape = _shape;
    if (shape == null) return;
    setState(() {
      _busy = true;
      _result = null;
    });
    final r = await widget.app.sendClassToTeam(
      from: widget.nb,
      shape: shape,
      account: t.account,
      spaceId: t.spaceId,
      students: [
        for (final s in shape.students) ClassStudentTarget(s, _chosen[s])
      ],
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = r.failed == null ? l.sendClassDone : l.sendClassStopped;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final students = _shape?.students ?? const <String>[];
    return AlertDialog(
      title: Text(l.sendClassTitle),
      content: DialogBody(width: 420, loading: _busy, children: [
        if (_teams.length > 1)
          DropdownButtonFormField<int>(
            initialValue: _team,
            decoration: InputDecoration(labelText: l.sendClassTeam),
            items: [
              for (var i = 0; i < _teams.length; i++)
                DropdownMenuItem(value: i, child: Text(_teams[i].name)),
            ],
            onChanged: _busy
                ? null
                : (v) {
                    setState(() => _team = v ?? 0);
                    _loadPeople();
                  },
          )
        else if (_teams.length == 1)
          Text(_teams.single.name, style: OnoteType.uiStrong),
        const SizedBox(height: 12),
        for (final s in students)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Expanded(child: Text(s, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String?>(
                  key: ValueKey('student-$s-${_chosen[s]}'),
                  initialValue: _chosen[s],
                  isExpanded: true,
                  items: [
                    DropdownMenuItem<String?>(
                        value: null, child: Text(l.sendClassNotJoined)),
                    for (final p in _people)
                      DropdownMenuItem<String?>(value: p.id, child: Text(p.name)),
                  ],
                  onChanged:
                      _busy ? null : (v) => setState(() => _chosen[s] = v),
                ),
              ),
            ]),
          ),
        if (students.isNotEmpty)
          Text(l.sendClassNote,
              style: OnoteType.caption
                  .copyWith(color: context.surfaces.textSecondary)),
        if (_busy) Text(l.sendClassWorking),
        if (_result != null) Text(_result!),
      ]),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed:
                _busy || _teams.isEmpty || _shape == null ? null : _send,
            child: Text(l.sendClassSend)),
      ],
    );
  }
}
