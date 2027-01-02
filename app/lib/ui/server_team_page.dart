/// **A team, opened inside the server window** (style guide §7h-3, design
/// 25 December 2026): its notebooks, who is in it, and for its team leads the
/// join code. Also **New team**.
///
/// Everything shown is what the server answered just now. A member who may
/// not see the others sees the team leads only, as the server sends it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../features.dart';
import '../l10n/l10n.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/section_palette.dart' show sectionPalette;
import '../theme/tokens.dart';
import 'choice_card.dart';
import 'join_server_dialog.dart' show serverProblemText;
import '../state/app_state.dart';
import 'new_notebook_dialog.dart' show builtInLayouts;
import 'notebook_details.dart' show detailsHeading;
import 'onote_dialog.dart';
import 'server_handouts.dart';
import 'server_notebooks.dart';
import 'server_window_pages.dart' show PageRow, ServerPageHost, rowButton;
import 'toast.dart';

/// Asks for a team's name and makes it. True when it was made.
Future<bool> showNewTeamDialog(BuildContext context, ServerAccount a,
    {required int teams, AppState? app}) async {
  final made = await showOnoteDialog<bool>(
      context: context, builder: (_) => _NewTeamDialog(a, teams, app));
  return made == true;
}

class _NewTeamDialog extends StatefulWidget {
  const _NewTeamDialog(this.account, this.teams, this.app);
  final ServerAccount account;
  final int teams;
  final AppState? app;

  @override
  State<_NewTeamDialog> createState() => _NewTeamDialogState();
}

class _NewTeamDialogState extends State<_NewTeamDialog> {
  final _name = TextEditingController();
  bool _open = false;
  // Class: every member gets their own My work. Project: everyone shares.
  // Blank follows the server's kind, as a team always did.
  String _layoutId = 'blank';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _make() async {
    final l = L.of(context);
    final m = ScaffoldMessenger.maybeOf(context);
    final name = _name.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final hues = sectionPalette;
      final made = await widget.account.manage('POST', '/api/v1/spaces', body: {
        'name': name,
        'color': hues[widget.teams % hues.length].token,
        // A school's teams are classes; anyone else's are plain teams, unless
        // the person chose a layout.
        // With class features off (lib/features.dart) every new team is a plain team.
        'layout': !Features.classes
            ? 'team'
            : _layoutId == 'class'
                ? 'class'
                : _layoutId == 'project'
                    ? 'team'
                    : (widget.account.kind == 'school' ? 'class' : 'team'),
        'joinMode': _open ? 'open' : 'approve',
      });
      // The layout's sections are written once this device has the team's notebooks.
      final id = made['id'];
      if (id is String && _layoutId != 'blank') {
        final named = builtInLayouts(l).firstWhere((x) => x.id == _layoutId);
        widget.app?.planTeamStart(
            id, _layoutId == 'class' ? 'material' : 'shared', named.sections);
      }
      m?.showToast(SnackBar(content: Text(l.serverTeamMade(name))));
      if (mounted) Navigator.pop(context, true);
    } on ServerProblem catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = serverProblemText(l, e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return dialogOrPage(context,
      title: Text(l.serverNewTeam),
      content: DialogBody(width: 380, error: _error, children: [
        TextField(
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(hintText: l.serverTeamNameHint),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        detailsHeading(context, l.layoutStartWith),
        const SizedBox(height: 6),
        RadioGroup<String>(
          groupValue: _layoutId,
          onChanged: (v) {
            if (v != null && !_busy) setState(() => _layoutId = v);
          },
          child: Column(children: [
            for (final x in builtInLayouts(l))
              ChoiceCard<String>(
                tileKey: ValueKey('team-layout-${x.id}'),
                value: x.id,
                selected: _layoutId == x.id,
                title: x.name,
                line: x.id == 'class'
                    ? l.layoutClassTeamLine
                    : x.id == 'project'
                        ? l.layoutProjectTeamLine
                        : l.layoutBlankTeamLine,
              ),
          ]),
        ),
        DialogSwitch(
          title: l.shareLetInWithoutAsking,
          value: _open,
          onChanged: _busy ? null : (v) => setState(() => _open = v),
        ),
      ]),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _busy || _name.text.trim().isEmpty ? null : _make,
            child: Text(l.nbCreate)),
      ],
    );
  }
}

/// One team's page: its notebooks, its people, and (for a team lead or admin)
/// its join code.
class TeamPage extends StatefulWidget {
  const TeamPage(
      {super.key,
      required this.host,
      required this.spaceId,
      required this.name,
      required this.notebooks,
      required this.onBack,
      required this.row});
  final ServerPageHost host;
  final String spaceId;
  final String name;

  /// The notebooks of this team this person has.
  final List<ServerNotebook> notebooks;
  final VoidCallback onBack;

  /// How one notebook is drawn, as on the Notebooks page.
  final Widget Function(ServerNotebook) row;

  @override
  State<TeamPage> createState() => _TeamPageState();
}

class _TeamPageState extends State<TeamPage> {
  List<({String name, bool lead})>? _people;
  String? _code;
  String? _error;
  bool _lead = false;

  ServerAccount get _a => widget.host.account;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = L.of(context);
    try {
      final team = await _a.manage('GET', '/api/v1/spaces/${widget.spaceId}');
      final lead = _a.may('people.letIn') ||
          _a.may('teams.run') ||
          (team['leads'] as List? ?? const []).contains(_a.person);
      final r =
          await _a.manage('GET', '/api/v1/spaces/${widget.spaceId}/members');
      String? code;
      if (lead) {
        final c = await _a.manage('GET', '/api/v1/org/codes');
        for (final x in (c['items'] as List? ?? const [])) {
          if (x is Map && x['scope'] == 'space' && x['space'] == widget.spaceId) {
            code = x['short'] as String?;
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _lead = lead;
        _code = code;
        _people = [
          for (final p in (r['items'] as List? ?? const []))
            if (p is Map)
              (
                name: (p['nickname'] as String?) ?? (p['name'] as String? ?? ''),
                lead: p['spaceRole'] == 'lead'
              )
        ];
      });
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(l, e));
    }
  }

  Future<void> _newCode() async {
    final l = L.of(context);
    try {
      final r = await _a.manage('POST', '/api/v1/org/codes',
          body: {'scope': 'space', 'space': widget.spaceId});
      if (mounted) setState(() => _code = r['short'] as String?);
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(l, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final people = _people;
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
              onPressed: widget.onBack,
              icon: const Icon(Icons.chevron_left, size: OnoteIcon.sm),
              label: Text(l.nbTitle)),
        ),
        Text(widget.name, style: OnoteType.uiStrong.copyWith(fontSize: 15)),
        DialogHeading(l.nbTitle),
        ...widget.notebooks.map(widget.row),
        if (Features.classes && _lead) HandoutBoard(app: widget.host.app, account: _a, spaceId: widget.spaceId),
        if (_lead && _code != null) ...[
          DialogHeading(l.serverCode),
          PageRow(_code!,
              hint: l.serverTeamJoinCodeHint,
              action: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: l.commonCopy,
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: _code!)),
                    icon: const Icon(Icons.copy, size: OnoteIcon.sm)),
                rowButton(l.shareNewCode, _newCode),
              ])),
        ],
        DialogHeading(l.teamMembers),
        if (people == null && _error == null) const DialogLoading(),
        if (people != null)
          for (final p in people)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Icon(p.lead ? Icons.school_outlined : Icons.person_outline,
                    size: OnoteIcon.sm, color: s.textSecondary),
                const SizedBox(width: 8),
                Expanded(child: Text(p.name, style: OnoteType.ui)),
                if (p.lead)
                  Text(l.serverRoleLead,
                      style: OnoteType.caption.quiet(context)),
              ]),
            ),
        if (_error case final e?) DialogError(e),
      ]),
    );
  }
}
