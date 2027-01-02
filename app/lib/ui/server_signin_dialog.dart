/// **Account sign-in**: signing in on a new device with Google or Microsoft
/// instead of a code (docs/server/21-setup-joining-admin-plan.md, S-S1 to
/// S-S3), from the server window.
///
/// Everyone sees their own linked account and can link or unlink it; an
/// admin also connects the server to Google or Microsoft here. The server
/// holds the client secret and never sends it back, so the field only says
/// whether one is saved. Everything shown is what the server answered.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/platform_open.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart' show graphProblemIn;
import '../onenote/graph_auth.dart' show GraphAuthException;
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show signInFailedText;
import 'onote_dialog.dart';
import 'server_calls.dart';
import 'server_window_pages.dart' show PageRow, rowButton;

Future<void> showServerSignInDialog(BuildContext context, ServerAccount a) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerSignInDialog(
          origin: a.origin, isAdmin: a.isAdmin, call: a.manage),
    );

class ServerSignInDialog extends StatefulWidget {
  const ServerSignInDialog(
      {super.key,
      required this.origin,
      required this.isAdmin,
      required this.call,
      this.debugAnswer,
      this.debugSignIn});
  final String origin;
  final bool isAdmin;
  final ManageCall call;

  /// For the screenshots and tests: show this instead of asking the server.
  final Map<String, dynamic>? debugAnswer;

  /// For tests: the signed token for the server's nonce, instead of the
  /// browser sign-in.
  final Future<String> Function(String nonce)? debugSignIn;

  @override
  State<ServerSignInDialog> createState() => _ServerSignInDialogState();
}

const _path = '/api/v1/org/sign-in';

class _ServerSignInDialogState extends State<ServerSignInDialog>
    with ServerCalls {
  Map<String, dynamic>? _cfg;
  bool _linking = false;
  bool _closed = false;

  /// The organisations whose people join by signing in, as the server said;
  /// null until it has. A change sends the whole list, so one that was not
  /// read must never pass for an empty one.
  List<Map<String, String>>? _orgList;

  /// The organisation's own sign-in, as the server said; null until it has.
  Map<String, dynamic>? _custom;

  @override
  void initState() {
    super.initState();
    if (widget.debugAnswer != null) {
      _fill(widget.debugAnswer!);
    } else {
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }

  void _fill(Map<String, dynamic> c) => _cfg = c;

  Future<void> _load() => run(() async {
        final c = await widget.call('GET', _path);
        if (mounted) setState(() => _fill(c));
        if (widget.isAdmin) {
          final o = await widget.call('GET', '$_path/orgs');
          if (mounted) setState(() => _fillOrgs(o));
          final c2 = await widget.call('GET', '$_path/custom');
          if (mounted) setState(() => _custom = c2);
        }
      });

  void _fillOrgs(Map<String, dynamic> o) => _orgList = _orgsIn(o);

  /// The organisation's own sign-in, in a window of its own: one row says
  /// whether it is set up, and most servers never open it.
  Future<void> _openCustom() async {
    final saved = await showOnoteDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => _OwnSignInDialog(call: widget.call, now: _custom!));
    if (saved != null && mounted) setState(() => _custom = saved);
  }

  /// The organisations, in a window of their own.
  Future<void> _openOrgs() async {
    await showOnoteDialog<void>(
        context: context,
        builder: (_) => _OrgsDialog(
            call: widget.call,
            orgs: _orgList!,
            onSaved: (now) {
              if (mounted) setState(() => _orgList = now);
            },
            signIn: widget.debugSignIn));
  }

  /// The server's own Google or Microsoft app, in a window of its own.
  Future<void> _openApp() async {
    final saved = await showOnoteDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => _AppSignInDialog(call: widget.call, cfg: _cfg!));
    if (saved != null && mounted) setState(() => _fill(saved));
  }

  bool get _on => _cfg?['provider'] != null;
  List<Map<String, dynamic>> get _linked => [
        for (final x in (_cfg?['linked'] as List? ?? const []))
          if (x is Map) x.cast<String, dynamic>()
      ];

  /// Link this person's own account: the browser opens at the server's page,
  /// and the answer is asked for until they have finished there.
  Future<void> _link() => run(() async {
        final start =
            await widget.call('POST', '/api/v1/me/sign-in/link', body: {});
        final id = start['id'];
        final url = start['url'];
        if (id is! String || url is! String) throw ServerProblem('bad_answer');
        setState(() => _linking = true);
        unawaited(PlatformOpen.url(url));
        final until = DateTime.now().add(const Duration(minutes: 10));
        while (!_closed && DateTime.now().isBefore(until)) {
          await Future<void>.delayed(const Duration(
              seconds: 2)); // sleep-ok: the person is in their browser
          if (_closed) return;
          final a = await widget.call('GET', '/api/v1/signin/$id');
          if (a['state'] == 'done') {
            final c = await widget.call('GET', _path);
            if (mounted) setState(() => _fill(c));
            break;
          }
          if (a['state'] == 'failed') {
            if (mounted) {
              setState(() => error =
                  signInFailedText(L.of(context), a['reason'] as String?));
            }
            break;
          }
        }
      }).whenComplete(() {
        if (mounted) setState(() => _linking = false);
      });

  Future<void> _unlink(String provider) => run(() async {
        // stays-english: an HTTP method, never shown
        final c = await widget.call('DELETE', '/api/v1/me/sign-in/$provider');
        if (mounted) setState(() => _fill(c));
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = OnoteType.ui.copyWith(height: 1.45, color: s.textSecondary);
    final small = OnoteType.caption.copyWith(color: s.textSecondary);
    final cfg = _cfg;
    final linked = _linked;
    return dialogOrPage(context,
      title: Text(l.serverSignInSettingsTitle),
      content: DialogBody(
        width: 460,
        loading: cfg == null && error == null,
        error: error,
        children: [
          if (cfg != null) ...[
            Text(l.serverSignInSettingsBody, style: prose),
            if (_on) ...[
              DialogHeading(l.serverSignInMine),
              Row(children: [
                Expanded(
                  child: Text(
                      linked.isEmpty
                          ? l.serverSignInNotLinked
                          : l.serverSignInLinked(
                              linked.first['email'] as String? ?? ''),
                      style: prose),
                ),
                const SizedBox(width: 8),
                if (linked.isEmpty)
                  OutlinedButton(
                      onPressed: isBusy() || _linking ? null : _link,
                      child: Text(l.serverSignInLink))
                else
                  TextButton(
                      onPressed: isBusy()
                          ? null
                          : () => _unlink(
                              linked.first['provider'] as String? ??
                                  '${_cfg?['provider'] ?? 'google'}'),
                      child: Text(l.serverSignInUnlink)),
              ]),
              if (_linking) ...[
                const SizedBox(height: 8),
                Row(children: [
                  const WorkingRing(size: 14),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l.serverSignInBody, style: small)),
                ]),
              ],
            ],
            if (!widget.isAdmin && !_on) ...[
              const SizedBox(height: 16),
              Text(l.serverSignInNotSetUp, style: prose),
            ],
            if (widget.isAdmin) ...[
              const SizedBox(height: 12),
              if (_orgList case final orgs?)
                PageRow(l.serverSignInOrgs,
                    hint: orgs.isEmpty
                        ? l.serverSignInOrgsNone
                        : [
                            for (final o in orgs)
                              (o['label'] ?? '').isEmpty
                                  ? o['tenant']!
                                  : o['label']!
                          ].join(', '),
                    action:
                        rowButton(l.commonOpen, isBusy() ? null : _openOrgs)),
              if (_custom case final own?)
                PageRow(l.serverSignInCustomTitle,
                    hint: _domainsIn(own).isEmpty
                        ? l.serverSignInCustomHint
                        : _domainsIn(own),
                    action: rowButton(
                        l.commonOpen, isBusy() ? null : _openCustom)),
              PageRow(l.serverSignInApp,
                  hint: !_on
                      ? l.serverSignInAppOff
                      : [
                          // stays-english: a product name
                          _cfg!['provider'] == 'microsoft' ? 'Microsoft' : 'Google',
                          if (_domainsIn(_cfg!).isNotEmpty) _domainsIn(_cfg!),
                        ].join(' · '),
                  action: rowButton(l.commonOpen, isBusy() ? null : _openApp)),
            ],
          ],
        ],
      ),
      actions: [
        if (!InPage.of(context))
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonDone)),
      ],
    );
  }
}

/// The organisations in a server's answer: a directory ID, and a name if it
/// has one.
List<Map<String, String>> _orgsIn(Map<String, dynamic> o) => [
      for (final x in (o['orgs'] as List? ?? const []))
        if (x is Map)
          {
            'tenant': '${x['tenant']}',
            if ('${x['label'] ?? ''}'.isNotEmpty) 'label': '${x['label']}',
          }
    ];

/// **The organisations that join by signing in**: the ones added so far, a
/// button that adds the admin's own (they sign in at Microsoft, nobody types
/// an ID), and **Add by ID** for one that is not theirs. Every change is sent
/// as the whole list, and [onSaved] is told what the server kept at once, so
/// however the window is closed the next one starts from that.
class _OrgsDialog extends StatefulWidget {
  const _OrgsDialog(
      {required this.call,
      required this.orgs,
      required this.onSaved,
      this.signIn});
  final ManageCall call;
  final List<Map<String, String>> orgs;
  final void Function(List<Map<String, String>> now) onSaved;
  final Future<String> Function(String nonce)? signIn;

  @override
  State<_OrgsDialog> createState() => _OrgsDialogState();
}

class _OrgsDialogState extends State<_OrgsDialog> with ServerCalls {
  late List<Map<String, String>> _orgs = [...widget.orgs];
  final _id = TextEditingController();
  final _name = TextEditingController();
  bool _byId = false;

  @override
  void dispose() {
    _id.dispose();
    _name.dispose();
    super.dispose();
  }

  void _keep(Map<String, dynamic> answer) {
    final now = _orgsIn(answer);
    widget.onSaved(now);
    if (mounted) setState(() => _orgs = now);
  }

  Future<void> _put(List<Map<String, String>> orgs) => run(() async {
        // stays-english: an HTTP method, never shown
        final o = await widget.call('PUT', '$_path/orgs',
            body: {'provider': 'microsoft', 'orgs': orgs});
        _keep(o);
      });

  Future<void> _addById() async {
    final id = _id.text.trim();
    if (id.isEmpty) return;
    final name = _name.text.trim();
    await _put([
      ..._orgs,
      {'tenant': id, if (name.isNotEmpty) 'label': name},
    ]);
    if (error == null && mounted) {
      setState(() {
        _id.clear();
        _name.clear();
        _byId = false;
      });
    }
  }

  /// **Add my organisation**: the admin signs in at Microsoft and the server
  /// adds the organisation the signed token names. Nobody types an ID.
  Future<void> _addMine() => run(() async {
        final st = await widget.call('POST', '$_path/orgs/start', body: {});
        final id = st['id'];
        final nonce = st['nonce'];
        if (id is! String || nonce is! String) {
          throw ServerProblem('bad_answer');
        }
        final String token;
        try {
          token = widget.signIn != null
              ? await widget.signIn!(nonce)
              : await ServerAccount.microsoftIdToken(nonce);
        } on GraphAuthException catch (e) {
          if (mounted) {
            setState(() => error = graphProblemIn(L.of(context), e.message,
                details: e.details));
          }
          return;
        }
        // Checked now; adding it is a big action, so a new admin's goes to
        // the others to approve (which [ServerCalls.run] then says).
        await widget.call('POST', '$_path/orgs/verify',
            body: {'id': id, 'idToken': token});
        final o = await widget.call('POST', '$_path/orgs/add', body: {'id': id});
        _keep(o);
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    return dialogOrPage(context,
        title: Text(l.serverSignInOrgs),
        content: DialogBody(width: 440, error: error, children: [
          Text(l.serverSignInOrgsHelp,
              style: OnoteType.small.copyWith(color: s.textSecondary)),
          const SizedBox(height: 8),
          if (_orgs.isEmpty)
            Text(l.serverSignInOrgsNone,
                style: OnoteType.ui.copyWith(color: s.textSecondary)),
          for (final o in _orgs)
            Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((o['label'] ?? '').isEmpty ? o['tenant']! : o['label']!,
                          style: OnoteType.uiStrong),
                      if ((o['label'] ?? '').isNotEmpty)
                        Text(o['tenant']!,
                            style: OnoteType.mono.copyWith(
                                fontSize: 11, color: s.textSecondary)),
                    ]),
              ),
              TextButton(
                  onPressed: isBusy()
                      ? null
                      : () => _put([
                            for (final x in _orgs)
                              if (!identical(x, o)) x
                          ]),
                  child: Text(l.serverSignInOrgsRemove)),
            ]),
          const SizedBox(height: 8),
          if (!_byId)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                  onPressed: isBusy() ? null : () => setState(() => _byId = true),
                  child: Text(l.serverSignInOrgsById)),
            )
          else ...[
            TextField(
              controller: _id,
              enabled: !isBusy(),
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) => setState(() {}),
              style: OnoteType.mono.copyWith(fontSize: 12),
              decoration: InputDecoration(
                  isDense: true, labelText: l.serverSignInOrgsIdLabel),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              enabled: !isBusy(),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                  isDense: true, labelText: l.serverSignInOrgsNameLabel),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton(
                    onPressed:
                        isBusy() || _id.text.trim().isEmpty ? null : _addById,
                    child: Text(l.serverSignInOrgsAddId)),
              ),
            ),
          ],
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonDone)),
          FilledButton(
              onPressed: isBusy() ? null : _addMine,
              child: Text(l.serverSignInOrgsAdd)),
        ]);
  }
}

/// **Your own Google or Microsoft app**: the client ID and secret of an app
/// the organisation registered itself, the email domains that may join, and
/// whether signing in is required. Answers with what the server saved.
class _AppSignInDialog extends StatefulWidget {
  const _AppSignInDialog({required this.call, required this.cfg});
  final ManageCall call;
  final Map<String, dynamic> cfg;

  @override
  State<_AppSignInDialog> createState() => _AppSignInDialogState();
}

class _AppSignInDialogState extends State<_AppSignInDialog> with ServerCalls {
  late final Map<String, dynamic> _cfg = widget.cfg;
  late String _provider = _cfg['provider'] == 'microsoft' ? 'microsoft' : 'google';
  late bool _require = _cfg['required'] == true;
  late final _tenant = TextEditingController(text: _cfg['tenant'] as String? ?? '');
  late final _clientId =
      TextEditingController(text: _cfg['clientId'] as String? ?? '');
  final _secret = TextEditingController();
  late final _domains = TextEditingController(text: _domainsIn(_cfg));

  @override
  void dispose() {
    for (final c in [_tenant, _clientId, _secret, _domains]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _on => _cfg['provider'] != null;
  bool get _hasSecret => _cfg['hasSecret'] == true && _on;

  /// Whether what is typed can be sent: a client ID, a secret (typed, or the
  /// one saved for this same provider) and, for Microsoft, its directory.
  bool get _canSave =>
      _clientId.text.trim().isNotEmpty &&
      (_secret.text.isNotEmpty ||
          (_hasSecret && _cfg['provider'] == _provider)) &&
      (_provider != 'microsoft' || _tenant.text.trim().isNotEmpty);

  Future<void> _save() => run(() async {
        // stays-english: an HTTP method, never shown
        final c = await widget.call('PUT', _path, body: {
          'provider': _provider,
          if (_provider == 'microsoft') 'tenant': _tenant.text.trim(),
          'clientId': _clientId.text.trim(),
          if (_secret.text.isNotEmpty) 'clientSecret': _secret.text,
          'domains': _domainsOf(_domains.text),
          'required': _require,
        });
        if (mounted) Navigator.pop(context, c);
      });

  Future<void> _turnOff() async {
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.serverSignInTurnOff,
        body: l.serverSignInTurnOffBody,
        confirm: l.serverSignInTurnOff);
    if (!ok || !mounted) return;
    await run(() async {
      // stays-english: an HTTP method, never shown
      final c = await widget.call('DELETE', _path);
      if (mounted) Navigator.pop(context, c);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final small = OnoteType.caption.copyWith(color: s.textSecondary);
    return dialogOrPage(context,
        title: Text(l.serverSignInApp),
        content: DialogBody(width: 460, error: error, children: [
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              // stays-english: product names
              ButtonSegment(value: 'google', label: Text('Google')),
              ButtonSegment(
                  value: 'microsoft',
                  label: Text('Microsoft')), // stays-english: a product name
            ],
            selected: {_provider},
            onSelectionChanged:
                isBusy() ? null : (v) => setState(() => _provider = v.first),
          ),
          if (_provider == 'microsoft') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _tenant,
              enabled: !isBusy(),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                  isDense: true,
                  labelText: l.serverSignInTenant,
                  helperText: l.serverSignInTenantHelp),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _clientId,
            enabled: !isBusy(),
            style: OnoteType.mono.copyWith(fontSize: 12),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
                isDense: true, labelText: l.serverSignInClientId),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _secret,
            enabled: !isBusy(),
            obscureText: true,
            onChanged: (_) => setState(() {}),
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
                isDense: true,
                labelText: l.serverSignInSecret,
                helperText: _hasSecret ? l.serverSignInSecretSaved : null),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _domains,
            enabled: !isBusy(),
            autocorrect: false,
            decoration: InputDecoration(
                isDense: true,
                labelText: l.serverSignInDomains,
                helperText: l.serverSignInDomainsHelp),
          ),
          const SizedBox(height: 4),
          DialogSwitch(
            title: l.serverSignInRequire,
            hint: l.serverSignInRequireHint,
            value: _require,
            onChanged: isBusy() ? null : (v) => setState(() => _require = v),
          ),
          const SizedBox(height: 8),
          Text(l.serverSignInRedirect, style: small),
          const SizedBox(height: 4),
          Row(children: [
            Expanded(
              child: SelectableText(_cfg['redirect'] as String? ?? '',
                  style: OnoteType.mono.copyWith(fontSize: 12)),
            ),
            TextButton(
                onPressed: () => Clipboard.setData(
                    ClipboardData(text: _cfg['redirect'] as String? ?? '')),
                child: Text(l.commonCopy)),
          ]),
        ]),
        actions: [
          if (_on)
            TextButton(
                onPressed: isBusy() ? null : _turnOff,
                child: Text(l.serverSignInTurnOff)),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonCancel)),
          mainAction(context,
              onPressed: isBusy() || !_canSave ? null : _save,
              child: Text(l.serverSignInSave)),
        ]);
  }
}

/// The email domains in a server's answer, as they are typed and shown.
String _domainsIn(Map<String, dynamic> answer) =>
    (answer['domains'] as List? ?? const []).whereType<String>().join(', ');

/// The domains in what was typed, with commas or spaces between them.
List<String> _domainsOf(String typed) => [
      for (final d in typed.split(RegExp(r'[,\s;]+')))
        if (d.isNotEmpty) d
    ];

/// **Your organisation's own sign-in**: where it is, this app's ID there, and
/// whose people may join. Answers with what the server saved.
class _OwnSignInDialog extends StatefulWidget {
  const _OwnSignInDialog({required this.call, required this.now});
  final ManageCall call;
  final Map<String, dynamic> now;

  @override
  State<_OwnSignInDialog> createState() => _OwnSignInDialogState();
}

class _OwnSignInDialogState extends State<_OwnSignInDialog> with ServerCalls {
  late final _issuer =
      TextEditingController(text: widget.now['issuer'] as String? ?? '');
  late final _client =
      TextEditingController(text: widget.now['clientId'] as String? ?? '');
  late final _domains = TextEditingController(text: _domainsIn(widget.now));

  @override
  void dispose() {
    _issuer.dispose();
    _client.dispose();
    _domains.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _issuer.text.trim().isNotEmpty &&
      _client.text.trim().isNotEmpty &&
      _domains.text.trim().isNotEmpty;

  Future<void> _save() => run(() async {
        // stays-english: an HTTP method, never shown
        final saved = await widget.call('PUT', '$_path/custom', body: {
          'issuer': _issuer.text.trim(),
          'clientId': _client.text.trim(),
          'domains': _domainsOf(_domains.text),
        });
        if (mounted) Navigator.pop(context, saved);
      });

  Future<void> _turnOff() async {
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.serverSignInTurnOff,
        body: l.serverSignInCustomOffBody,
        confirm: l.serverSignInTurnOff);
    if (!ok || !mounted) return;
    await run(() async {
      // stays-english: an HTTP method, never shown
      final off = await widget.call('DELETE', '$_path/custom');
      if (mounted) Navigator.pop(context, off);
    });
  }

  Widget _field(TextEditingController c, String label, {bool mono = false}) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextField(
          controller: c,
          enabled: !isBusy(),
          autocorrect: false,
          onChanged: (_) => setState(() {}),
          style: mono ? OnoteType.mono.copyWith(fontSize: 12) : null,
          decoration: InputDecoration(isDense: true, labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return dialogOrPage(context,
        title: Text(l.serverSignInCustomTitle),
        content: DialogBody(width: 440, error: error, children: [
          Text(l.serverSignInCustomHelp, style: OnoteType.small.quiet(context)),
          _field(_issuer, l.serverSignInIssuer, mono: true),
          _field(_client, l.serverSignInCustomClient, mono: true),
          _field(_domains, l.serverSignInCustomDomains),
        ]),
        actions: [
          if ((widget.now['issuer'] as String? ?? '').isNotEmpty)
            TextButton(
                onPressed: isBusy() ? null : _turnOff,
                child: Text(l.serverSignInTurnOff)),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonCancel)),
          FilledButton(
              onPressed: isBusy() || !_canSave ? null : _save,
              child: Text(l.serverSignInSave)),
        ]);
  }
}
