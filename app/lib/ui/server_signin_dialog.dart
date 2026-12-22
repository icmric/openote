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
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show serverProblemText, signInFailedText;
import 'onote_dialog.dart';
import 'server_updates_dialog.dart' show ManageCall;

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
      this.debugAnswer});
  final String origin;
  final bool isAdmin;
  final ManageCall call;

  /// For the screenshots and tests: show this instead of asking the server.
  final Map<String, dynamic>? debugAnswer;

  @override
  State<ServerSignInDialog> createState() => _ServerSignInDialogState();
}

const _path = '/api/v1/org/sign-in';

class _ServerSignInDialogState extends State<ServerSignInDialog> {
  Map<String, dynamic>? _cfg;
  String? _error;
  bool _busy = false;
  bool _linking = false;
  bool _closed = false;

  String _provider = 'google';
  bool _require = false;
  final _tenant = TextEditingController();
  final _clientId = TextEditingController();
  final _secret = TextEditingController();
  final _domains = TextEditingController();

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
    for (final c in [_tenant, _clientId, _secret, _domains]) {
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

  Future<void> _run(Future<void> Function() work) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load() => _run(() async {
        final c = await widget.call('GET', _path);
        if (mounted) setState(() => _fill(c));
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

  Future<void> _save() => _run(() async {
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
    await _run(() async {
      // stays-english: an HTTP method, never shown
      final c = await widget.call('DELETE', _path);
      if (mounted) setState(() => _fill(c));
    });
  }

  /// Link this person's own account: the browser opens at the server's page,
  /// and the answer is asked for until they have finished there.
  Future<void> _link() => _run(() async {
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
              setState(() => _error =
                  signInFailedText(L.of(context), a['reason'] as String?));
            }
            break;
          }
        }
      }).whenComplete(() {
        if (mounted) setState(() => _linking = false);
      });

  Future<void> _unlink(String provider) => _run(() async {
        // stays-english: an HTTP method, never shown
        final c = await widget.call('DELETE', '/api/v1/me/sign-in/$provider');
        if (mounted) setState(() => _fill(c));
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final small = TextStyle(fontSize: 11, height: 1.4, color: s.textSecondary);
    final cfg = _cfg;
    final linked = _linked;
    return AlertDialog(
      title: Text(l.serverSignInSettingsTitle),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cfg == null && _error == null)
                const Center(
                    child: Padding(
                        padding: EdgeInsets.all(16),
                        child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)))),
              if (cfg != null) ...[
                Text(l.serverSignInSettingsBody, style: prose),
                if (_on) ...[
                  const SizedBox(height: 16),
                  Text(l.serverSignInMine,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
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
                          onPressed: _busy || _linking ? null : _link,
                          child: Text(l.serverSignInLink))
                    else
                      TextButton(
                          onPressed: _busy
                              ? null
                              : () => _unlink(
                                  linked.first['provider'] as String? ??
                                      _provider),
                          child: Text(l.serverSignInUnlink)),
                  ]),
                  if (_linking) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2)),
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
                    onSelectionChanged: _busy
                        ? null
                        : (v) => setState(() => _provider = v.first),
                  ),
                  if (_provider == 'microsoft') ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _tenant,
                      enabled: !_busy,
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
                    enabled: !_busy,
                    style: OnoteType.mono.copyWith(fontSize: 12),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                        isDense: true, labelText: l.serverSignInClientId),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _secret,
                    enabled: !_busy,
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
                    enabled: !_busy,
                    autocorrect: false,
                    decoration: InputDecoration(
                        isDense: true,
                        labelText: l.serverSignInDomains,
                        helperText: l.serverSignInDomainsHelp,
                        helperMaxLines: 3),
                  ),
                  const SizedBox(height: 4),
                  SwitchListTile(
                    value: _require,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.serverSignInRequire,
                        style: const TextStyle(fontSize: 13)),
                    subtitle: Text(l.serverSignInRequireHint, style: small),
                    onChanged:
                        _busy ? null : (v) => setState(() => _require = v),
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
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!,
                      style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: OnoteColors.danger)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.isAdmin && _on)
          TextButton(
              onPressed: _busy ? null : _turnOff,
              child: Text(l.serverSignInTurnOff)),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(widget.isAdmin ? l.commonCancel : l.commonDone)),
        if (widget.isAdmin)
          FilledButton(
              onPressed: _busy || cfg == null || !_canSave ? null : _save,
              child: Text(l.serverSignInSave)),
      ],
    );
  }
}
