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

  String _provider = 'google';
  bool _require = false;
  final _tenant = TextEditingController();
  final _clientId = TextEditingController();
  final _secret = TextEditingController();
  final _domains = TextEditingController();
  final _orgs = TextEditingController();
  final _issuer = TextEditingController();
  final _custClient = TextEditingController();
  final _custDomains = TextEditingController();

  /// What the last organisation change did, when it is not in the list yet.
  String? _orgNote;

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
    for (final c in [
      _tenant,
      _clientId,
      _secret,
      _domains,
      _orgs,
      _issuer,
      _custClient,
      _custDomains
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(Map<String, dynamic> c) {
    _cfg = c;
    _provider = c['provider'] == 'microsoft' ? 'microsoft' : 'google';
    _require = c['required'] == true;
    _tenant.text = c['tenant'] as String? ?? '';
    _clientId.text = c['clientId'] as String? ?? '';
    _domains.text = [
      for (final d in (c['domains'] as List? ?? const [])) d as String
    ].join(', ');
    _secret.clear();
  }

  Future<void> _load() => run(() async {
        final c = await widget.call('GET', _path);
        if (mounted) setState(() => _fill(c));
        if (widget.isAdmin) {
          final o = await widget.call('GET', '$_path/orgs');
          if (mounted) setState(() => _fillOrgs(o));
          final c2 = await widget.call('GET', '$_path/custom');
          if (mounted) setState(() => _fillCustom(c2));
        }
      });

  /// The organisations whose people join by signing in with Microsoft: a
  /// directory ID per line, and its name after it.
  void _fillOrgs(Map<String, dynamic> o) {
    _orgs.text = [
      for (final x in (o['orgs'] as List? ?? const []))
        if (x is Map)
          '${x['tenant']}${(x['label'] as String? ?? '').isEmpty ? '' : ' ${x['label']}'}'
    ].join('\n');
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
          token = widget.debugSignIn != null
              ? await widget.debugSignIn!(nonce)
              : await ServerAccount.microsoftIdToken(nonce);
        } on GraphAuthException catch (e) {
          if (mounted) {
            setState(() => error = graphProblemIn(L.of(context), e.message,
                details: e.details));
          }
          return;
        }
        // Checked now; adding it is a big action, so a new admin's goes to
        // the others to approve (the answer then names the request).
        await widget.call('POST', '$_path/orgs/verify',
            body: {'id': id, 'idToken': token});
        final o = await widget.call('POST', '$_path/orgs/add', body: {'id': id});
        if (!mounted) return;
        setState(() {
          if (o['request'] != null) {
            _orgNote = L.of(context).serverSignInOrgsAsked;
          } else {
            _orgNote = null;
            _fillOrgs(o);
          }
        });
      });

  void _fillCustom(Map<String, dynamic> c) {
    _issuer.text = c['issuer'] as String? ?? '';
    _custClient.text = c['clientId'] as String? ?? '';
    _custDomains.text = [
      for (final d in (c['domains'] as List? ?? const [])) d as String
    ].join(', ');
  }

  bool get _canSaveCustom =>
      _issuer.text.trim().isNotEmpty &&
      _custClient.text.trim().isNotEmpty &&
      _custDomains.text.trim().isNotEmpty;

  Future<void> _saveCustom() => run(() async {
        final domains = [
          for (final d in _custDomains.text.split(RegExp(r'[,\s;]+')))
            if (d.trim().isNotEmpty) d.trim()
        ];
        // stays-english: an HTTP method, never shown
        final c = await widget.call('PUT', '$_path/custom', body: {
          'issuer': _issuer.text.trim(),
          'clientId': _custClient.text.trim(),
          'domains': domains,
        });
        if (mounted) setState(() => _fillCustom(c));
      });

  Future<void> _saveOrgs() => run(() async {
        final orgs = <Map<String, String>>[];
        for (final line in _orgs.text.split('\n')) {
          final t = line.trim();
          if (t.isEmpty) continue;
          final i = t.indexOf(RegExp(r'\s'));
          orgs.add({
            'tenant': i < 0 ? t : t.substring(0, i),
            if (i >= 0) 'label': t.substring(i).trim(),
          });
        }
        // stays-english: an HTTP method, never shown
        final o = await widget.call('PUT', '$_path/orgs',
            body: {'provider': 'microsoft', 'orgs': orgs});
        if (mounted) setState(() => _fillOrgs(o));
      });

  bool get _on => _cfg?['provider'] != null;
  bool get _hasSecret => _cfg?['hasSecret'] == true && _on;
  List<Map<String, dynamic>> get _linked => [
        for (final x in (_cfg?['linked'] as List? ?? const []))
          if (x is Map) x.cast<String, dynamic>()
      ];

  /// Whether what is typed can be sent: a client ID, a secret (typed, or the
  /// one saved for this same provider) and, for Microsoft, its directory.
  bool get _canSave =>
      _clientId.text.trim().isNotEmpty &&
      (_secret.text.isNotEmpty ||
          (_hasSecret && _cfg?['provider'] == _provider)) &&
      (_provider != 'microsoft' || _tenant.text.trim().isNotEmpty);

  Future<void> _save() => run(() async {
        final domains = [
          for (final d in _domains.text.split(RegExp(r'[,\s;]+')))
            if (d.trim().isNotEmpty) d.trim()
        ];
        // stays-english: an HTTP method, never shown
        final c = await widget.call('PUT', _path, body: {
          'provider': _provider,
          if (_provider == 'microsoft') 'tenant': _tenant.text.trim(),
          'clientId': _clientId.text.trim(),
          if (_secret.text.isNotEmpty) 'clientSecret': _secret.text,
          'domains': domains,
          'required': _require,
        });
        if (mounted) setState(() => _fill(c));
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
      if (mounted) setState(() => _fill(c));
    });
  }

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
              const SizedBox(height: 16),
              Text(l.serverSignInMine,
                  style: OnoteType.uiStrong),
              const SizedBox(height: 6),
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
                                  _provider),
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
              const SizedBox(height: 20),
              Text(l.serverSignInOrgs, style: OnoteType.uiStrong),
              const SizedBox(height: 6),
              TextField(
                controller: _orgs,
                enabled: !isBusy(),
                minLines: 2,
                maxLines: 5,
                autocorrect: false,
                enableSuggestions: false,
                style: OnoteType.mono.copyWith(fontSize: 12),
                decoration: InputDecoration(
                    isDense: true,
                    helperText: l.serverSignInOrgsHelp,
                    helperMaxLines: 3),
              ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton(
                      onPressed: isBusy() ? null : _addMine,
                      child: Text(l.serverSignInOrgsAdd)),
                  OutlinedButton(
                      onPressed: isBusy() ? null : _saveOrgs,
                      child: Text(l.serverSignInOrgsSave)),
                ],
              ),
              if (_orgNote != null) ...[
                const SizedBox(height: 6),
                Text(_orgNote!, style: small),
              ],
              const SizedBox(height: 20),
              Text(l.serverSignInCustomTitle, style: OnoteType.uiStrong),
              const SizedBox(height: 4),
              Text(l.serverSignInCustomHelp, style: small),
              const SizedBox(height: 8),
              TextField(
                controller: _issuer,
                enabled: !isBusy(),
                autocorrect: false,
                onChanged: (_) => setState(() {}),
                style: OnoteType.mono.copyWith(fontSize: 12),
                decoration: InputDecoration(
                    isDense: true, labelText: l.serverSignInIssuer),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _custClient,
                enabled: !isBusy(),
                autocorrect: false,
                onChanged: (_) => setState(() {}),
                style: OnoteType.mono.copyWith(fontSize: 12),
                decoration: InputDecoration(
                    isDense: true, labelText: l.serverSignInCustomClient),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _custDomains,
                enabled: !isBusy(),
                autocorrect: false,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                    isDense: true, labelText: l.serverSignInCustomDomains),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: OutlinedButton(
                    onPressed:
                        isBusy() || !_canSaveCustom ? null : _saveCustom,
                    child: Text(l.serverSignInCustomSave)),
              ),
              const SizedBox(height: 20),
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
                onSelectionChanged: isBusy()
                    ? null
                    : (v) => setState(() => _provider = v.first),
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
                      helperText: l.serverSignInTenantHelp,
                      helperMaxLines: 2),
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
                    helperText:
                        _hasSecret ? l.serverSignInSecretSaved : null),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _domains,
                enabled: !isBusy(),
                autocorrect: false,
                decoration: InputDecoration(
                    isDense: true,
                    labelText: l.serverSignInDomains,
                    helperText: l.serverSignInDomainsHelp,
                    helperMaxLines: 3),
              ),
              const SizedBox(height: 4),
              DialogSwitch(
                title: l.serverSignInRequire,
                hint: l.serverSignInRequireHint,
                value: _require,
                onChanged:
                    isBusy() ? null : (v) => setState(() => _require = v),
              ),
              const SizedBox(height: 8),
              Text(l.serverSignInRedirect, style: small),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(
                  child: SelectableText(cfg['redirect'] as String? ?? '',
                      style: OnoteType.mono.copyWith(fontSize: 12)),
                ),
                TextButton(
                    onPressed: () => Clipboard.setData(ClipboardData(
                        text: cfg['redirect'] as String? ?? '')),
                    child: Text(l.commonCopy)),
              ]),
            ],
          ],
        ],
      ),
      actions: [
        if (widget.isAdmin && _on)
          TextButton(
              onPressed: isBusy() ? null : _turnOff,
              child: Text(l.serverSignInTurnOff)),
        if (!InPage.of(context))
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(widget.isAdmin ? l.commonCancel : l.commonDone)),
        if (widget.isAdmin)
          FilledButton(
              onPressed: isBusy() || cfg == null || !_canSave ? null : _save,
              child: Text(l.serverSignInSave)),
      ],
    );
  }
}
