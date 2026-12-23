/// **Email alerts**, for a server's admins (docs/server/25, style guide §7k):
/// the server emails them when it is attacked, through a mailbox its owner
/// already has. Only the server keeps the password; it sends a test email
/// before keeping anything.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';
import 'server_updates_dialog.dart' show ManageCall;
import 'toast.dart';

Future<void> showServerMailDialog(
        BuildContext context, ServerAccount account) =>
    showOnoteDialog<void>(
        context: context, builder: (_) => ServerMailDialog(account.manage));

/// The mail servers of mailboxes many people have, so they only need their
/// address and an app password. Any other address is asked for its server:
/// a guessed one would be sent the password.
const _known = {
  'gmail.com': 'smtp.gmail.com:465',
  'googlemail.com': 'smtp.gmail.com:465',
  'icloud.com': 'smtp.mail.me.com:587',
  'me.com': 'smtp.mail.me.com:587',
  'mac.com': 'smtp.mail.me.com:587',
  'yahoo.com': 'smtp.mail.yahoo.com:465',
  'fastmail.com': 'smtp.fastmail.com:465',
};

/// The mail server (`host:port`) for [address], or null when not known.
@visibleForTesting
String? mailServerFor(String address) =>
    _known[address.trim().toLowerCase().split('@').last];

/// `host` or `host:port` taken apart; 465, encrypted from the start, when no
/// port is given.
@visibleForTesting
({String host, int port})? parseMailServer(String typed) {
  final m =
      RegExp(r'^([A-Za-z0-9.-]+)(?::(\d{1,5}))?$').firstMatch(typed.trim());
  if (m == null) return null;
  return (host: m[1]!, port: int.parse(m[2] ?? '465'));
}

class ServerMailDialog extends StatefulWidget {
  const ServerMailDialog(this.call, {super.key});

  final ManageCall call;

  @override
  State<ServerMailDialog> createState() => _ServerMailDialogState();
}

class _ServerMailDialogState extends State<ServerMailDialog> {
  final _address = TextEditingController();
  final _server = TextEditingController();
  final _user = TextEditingController();
  final _password = TextEditingController();
  final _to = TextEditingController();
  Map<String, dynamic>? _now;
  bool _busy = true;
  String? _error;

  /// These follow the address until they are typed in.
  bool _ownServer = false, _ownUser = false, _ownTo = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_address, _server, _user, _password, _to]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _on => _now?['configured'] == true;

  Future<void> _load() async {
    try {
      final r = await widget.call('GET', '/api/v1/org/mail');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _now = r;
        if (r['configured'] != true) return;
        final address = '${r['address']}';
        final to = (r['to'] as List? ?? const []).join(', ');
        _address.text = address;
        _server.text = '${r['host']}:${r['port']}';
        _user.text = '${r['user']}';
        _to.text = to;
        _ownServer = _server.text != mailServerFor(address);
        _ownUser = _user.text != address;
        _ownTo = to != address;
      });
    } on ServerProblem catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        // A server from before email alerts knows no such address.
        _error = e.code == 'not_found'
            ? L.of(context).serverMailErrOld
            : serverProblemText(L.of(context), e);
      });
    }
  }

  void _addressTyped() => setState(() {
        final a = _address.text.trim();
        if (!_ownServer) _server.text = mailServerFor(a) ?? '';
        if (!_ownUser) _user.text = a;
        if (!_ownTo) _to.text = a;
      });

  /// A known mailbox needs neither its server nor a user name asked.
  bool get _askServer =>
      _ownServer ||
      _ownUser ||
      (_address.text.contains(RegExp(r'@[^@]+\.')) &&
          mailServerFor(_address.text) == null);

  List<String> get _recipients => [
        for (final x in _to.text.split(RegExp(r'[,;\s]+')))
          if (x.isNotEmpty) x
      ];

  /// The kept password goes only to the mailbox it was typed for.
  bool get _sameMailbox {
    if (!_on) return false;
    final typed = parseMailServer(_server.text);
    return typed?.host == _now!['host'] &&
        typed?.port == _now!['port'] &&
        _user.text.trim() == _now!['user'];
  }

  bool get _ready =>
      !_busy &&
      _now != null &&
      _address.text.contains('@') &&
      parseMailServer(_server.text) != null &&
      _user.text.trim().isNotEmpty &&
      (_password.text.isNotEmpty || _sameMailbox) &&
      _recipients.isNotEmpty;

  Future<void> _act(Future<void> Function() work) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = _problem(L.of(context), e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _problem(L l, ServerProblem e) => e.code != 'bad_request'
      ? serverProblemText(l, e)
      : switch (e.extra['why']) {
          'refused' => l.serverMailErrRefused,
          'unreachable' || 'bad_answer' => l.serverMailErrReach,
          'insecure' => l.serverMailErrInsecure,
          'recipient' => l.serverMailErrTo,
          'port' => l.serverMailErrPort,
          _ => l.serverOffsiteErrField,
        };

  Future<void> _save() => _act(() async {
        final l = L.of(context);
        final m = ScaffoldMessenger.maybeOf(context);
        final server = parseMailServer(_server.text)!;
        final to = _recipients;
        await widget.call('PUT', '/api/v1/org/mail', body: {
          'address': _address.text.trim(),
          'host': server.host,
          'port': server.port,
          'user': _user.text.trim(),
          // An app password is shown in groups and works without the spaces.
          if (_password.text.isNotEmpty)
            'secret': mailServerFor(_address.text) == null
                ? _password.text
                : _password.text.replaceAll(' ', ''),
          'to': to,
          'lang': Localizations.localeOf(context).languageCode,
        });
        m?.showToast(SnackBar(content: Text(l.serverMailSent(to.join(', ')))));
        if (mounted) Navigator.pop(context);
      });

  Future<void> _turnOff() => _act(() async {
        await widget.call('DELETE', '/api/v1/org/mail');
        if (mounted) Navigator.pop(context);
      });

  Widget _field(TextEditingController c, String label,
          {bool secret = false, String? hint, VoidCallback? onTyped}) =>
      Padding(
        key: ValueKey(label), // fields come and go above others
        padding: const EdgeInsets.only(top: OnoteSpace.x5),
        child: TextField(
          controller: c,
          enabled: !_busy,
          obscureText: secret,
          enableSuggestions: false,
          autocorrect: false,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
              isDense: true, labelText: label, helperText: hint),
          onChanged: (_) => onTyped == null ? setState(() {}) : onTyped(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final last = _on ? _now!['last'] as Map? : null;
    String when(Object? at) =>
        DateFormat.yMMMd(Localizations.localeOf(context).toString())
            .add_jm()
            .format(DateTime.fromMillisecondsSinceEpoch(at as int));
    return AlertDialog(
      title: Text(l.serverMailButton),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.serverMailBody, style: prose),
              if (last != null) ...[
                const SizedBox(height: OnoteSpace.x2),
                if (last['ok'] == true)
                  Text(l.serverMailLast(when(last['at'])), style: prose)
                else
                  Text(l.serverMailFailed(when(last['at'])),
                      style: prose.copyWith(color: OnoteColors.danger)),
              ],
              _field(_address, l.serverMailAddress, onTyped: _addressTyped),
              if (_askServer) ...[
                _field(_server, l.serverMailServer,
                    onTyped: () => setState(() => _ownServer = true)),
                _field(_user, l.serverMailUser,
                    onTyped: () => setState(() => _ownUser = true)),
              ],
              _field(_password, l.serverMailPassword,
                  secret: true,
                  hint: _sameMailbox
                      ? l.serverMailPasswordKept
                      : mailServerFor(_address.text) != null
                          ? l.serverMailPasswordHint
                          : null),
              _field(_to, l.serverMailTo,
                  onTyped: () => setState(() => _ownTo = true)),
              if (_error != null) ...[
                const SizedBox(height: OnoteSpace.x4),
                Text(_error!,
                    style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: OnoteColors.danger)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (_on)
          TextButton(
              onPressed: _busy ? null : _turnOff,
              child: Text(l.serverMailOff)),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _ready ? _save : null,
            child: Text(l.serverOffsiteSave)),
      ],
    );
  }
}
