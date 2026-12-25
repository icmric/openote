/// **Copy to another place** (docs/server/05 §8c): where a server puts a
/// locked copy of itself each day. Opened from Server backups.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/platform_open.dart';
import '../l10n/l10n.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_setup.dart' show newRecoveryCode;
import '../theme/tokens.dart';
import 'choice_card.dart';
import 'keep_code.dart';
import 'onote_dialog.dart';
import 'server_calls.dart';

/// Copy to another place (docs/server/05 §8c): where the server puts a locked
/// copy of itself each day. The server tries the place before keeping it, and
/// shows the key once.
class OffsiteDialog extends StatefulWidget {
  const OffsiteDialog(
      {super.key,
      required this.orgName,
      required this.kinds,
      required this.call,
      this.kind});
  final String orgName;

  /// What this server can copy to; Google Drive and OneDrive need it to be
  /// known there.
  final List<String> kinds;

  /// The place set now, when it is being set again.
  final String? kind;
  final ManageCall call;

  @override
  State<OffsiteDialog> createState() => _OffsiteDialogState();
}

class _OffsiteDialogState extends State<OffsiteDialog>
    with ServerCalls {
  late String _kind =
      _order.contains(widget.kind) ? widget.kind! : _order.first;

  /// The easiest first.
  late final _order = [
    for (final k in const ['google', 'microsoft', 's3', 'webdav'])
      if (widget.kinds.contains(k)) k
  ];
  bool get _drive => _kind == 'google' || _kind == 'microsoft';

  /// The code to type at Google's or Microsoft's page, while the server waits.
  Map<String, dynamic>? _code;
  Timer? _ask;
  final _url = TextEditingController();
  final _bucket = TextEditingController();
  final _region = TextEditingController();
  final _path = TextEditingController();
  final _user = TextEditingController();
  final _secret = TextEditingController();
  final _typed = TextEditingController();

  @override
  void dispose() {
    _ask?.cancel();
    for (final c in [_url, _bucket, _region, _path, _user, _secret, _typed]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _ready =>
      !isBusy() &&
      (_drive ||
          _url.text.trim().isNotEmpty &&
              _user.text.trim().isNotEmpty &&
              _secret.text.isNotEmpty &&
              (_kind != 's3' || _bucket.text.trim().isNotEmpty)) &&
      _typed.text.trim() == widget.orgName;

  /// Made here, so an admin whose request waits for another's yes has it too.
  final _key = newRecoveryCode();

  Future<void> _showKey() => showKeyOnce(context,
        code: _key,
        title: L.of(context).serverArchiveKeyTitle,
        body: L.of(context).serverOffsiteKeyBody,
        warn: L.of(context).serverArchiveKeyWarn);

  Future<void> _signIn() => run(() async {
        final r =
            await widget.call('POST', '/api/v1/org/offsite/sign-in', body: {
          'kind': _kind,
          'key': _key,
          'confirm': _typed.text.trim(),
        });
        if (!mounted) return;
        setState(() => _code = r);
        _askSoon();
      });

  void _askSoon() => _ask = Timer(
      Duration(seconds: (_code?['interval'] as num?)?.toInt() ?? 5), _askNow);

  Future<void> _askNow() async {
    final l = L.of(context);
    String? state;
    String? why;
    try {
      final r = await widget.call('GET', '/api/v1/org/offsite/sign-in');
      state = r['state'] as String?;
      why = r['why'] as String?;
    } on ServerProblem {
      /* no answer just now: the server still waits, so ask again */
    }
    if (!mounted) return;
    if (state == null || state == 'waiting') return _askSoon();
    if (state == 'done') {
      await _showKey();
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() {
      _code = null;
      error = why == 'full'
          ? l.serverOffsiteErrFull
          : state == 'failed'
              ? l.serverOffsiteErrReach
              : l.serverOffsiteErrDeclined;
    });
  }

  /// `why` is set when the place was tried. It does not say what went wrong
  /// there, on purpose.
  @override
  String problemText(L l, ServerProblem e) => e.code != 'bad_request'
      ? super.problemText(l, e)
      : e.extra['why'] != null
          ? l.serverOffsiteErrReach
          : e.extra['field'] == 'url'
              ? l.serverOffsiteErrUrl
              : l.serverOffsiteErrField;

  Future<void> _run() => run(() async {
        try {
          await widget.call('PUT', '/api/v1/org/offsite', body: {
            'kind': _kind,
            'url': _url.text.trim(),
            if (_kind == 's3') 'bucket': _bucket.text.trim(),
            if (_kind == 's3') 'region': _region.text.trim(),
            'path': _path.text.trim(),
            'user': _user.text.trim(),
            'secret': _secret.text,
            'key': _key,
            'confirm': _typed.text.trim(),
          });
        } on ServerProblem catch (e) {
          // It starts once another admin says yes, and the key is shown only
          // here.
          if (e.code == 'needs_approval' && mounted) await _showKey();
          rethrow;
        }
        if (!mounted) return;
        await _showKey();
        if (mounted) Navigator.pop(context);
      });

  Widget _field(TextEditingController c, String label,
          {bool secret = false, bool mono = false}) =>
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TextField(
          controller: c,
          enabled: !isBusy(),
          obscureText: secret,
          enableSuggestions: false,
          autocorrect: false,
          style: mono ? OnoteType.mono.copyWith(fontSize: 13) : null,
          decoration: InputDecoration(isDense: true, labelText: label),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    if (_code != null) return _codeWindow(l, prose);
    return AlertDialog(
      title: Text(l.serverOffsiteButton),
      content: DialogBody(
        width: 440,
        error: error,
        children: [
          Text(l.serverOffsiteHow, style: prose),
          const SizedBox(height: 10),
          RadioGroup<String>(
            groupValue: _kind,
            onChanged: (v) {
              if (v != null && !isBusy()) setState(() => _kind = v);
            },
            child: Column(children: [
              for (final k in _order)
                ChoiceCard<String>(
                    value: k,
                    selected: _kind == k,
                    title: switch (k) {
                      'google' => l.serverOffsiteKindGoogle,
                      'microsoft' => l.serverOffsiteKindOneDrive,
                      's3' => l.serverOffsiteKindS3,
                      _ => l.serverOffsiteKindDav,
                    },
                    line: switch (k) {
                      'google' || 'microsoft' => l.serverOffsiteDriveHint,
                      's3' => l.serverOffsiteS3Hint,
                      _ => l.serverOffsiteDavHint,
                    }),
            ]),
          ),
          if (!_drive) ...[
            _field(_url, l.serverOffsiteAddress, mono: true),
            if (_kind == 's3') ...[
              _field(_bucket, l.serverOffsiteBucket, mono: true),
              _field(_region, l.serverOffsiteRegion, mono: true),
            ],
            _field(_path, l.serverOffsiteFolder, mono: true),
            _field(_user, l.serverOffsiteUser, mono: true),
            _field(_secret, l.serverOffsiteSecret, secret: true),
          ],
          _field(_typed, l.serverBackupRestoreType(widget.orgName)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: isBusy() ? null : () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _ready ? (_drive ? _signIn : _run) : null,
            child: Text(_drive ? l.serverOffsiteSignIn : l.serverOffsiteSave)),
      ],
    );
  }

  /// The code and the page to type it at. The server asks there whether it is
  /// done; the window closes by itself.
  Widget _codeWindow(L l, TextStyle prose) {
    final s = context.surfaces;
    final code = '${_code!['code']}';
    final url = Uri.tryParse('${_code!['url']}');
    return AlertDialog(
      title: Text(_kind == 'google'
          ? l.serverOffsiteKindGoogle
          : l.serverOffsiteKindOneDrive),
      content: DialogBody(
        width: 440,
        children: [
          Text(
              l.serverOffsiteCodeHow(
                  url == null ? '' : '${url.host}${url.path}'),
              style: prose),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
                color: s.chrome2,
                border: Border.all(color: s.border),
                borderRadius: OnoteRadius.mdAll),
            child: Row(children: [
              const SizedBox(width: 40),
              Expanded(
                child: SelectableText(code,
                    textAlign: TextAlign.center,
                    style: OnoteType.mono.copyWith(
                        fontSize: 22,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600)),
              ),
              IconButton(
                  tooltip: l.commonCopy,
                  onPressed: () =>
                      Clipboard.setData(ClipboardData(text: code)),
                  icon: const Icon(Icons.copy, size: OnoteIcon.sm)),
            ]),
          ),
          const SizedBox(height: 12),
          Text(l.serverOffsiteWaiting, style: prose),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: url?.scheme == 'https'
                ? () => unawaited(PlatformOpen.url(url.toString()))
                : null,
            child: Text(l.serverOffsiteOpenPage)),
      ],
    );
  }
}
