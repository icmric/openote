/// **Join with a code**: getting onto an Openote Server (style guide §7j;
/// docs/server/07 A2 to A4).
///
/// Three steps in one dialog: the address and the join code, then what the
/// code joins and the person's name, then (when someone has to approve) the
/// wait. Done is not a step: the dialog closes and a toast says so. Every
/// word comes from the app's own strings; the server's English never reaches
/// the screen.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/platform_open.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_wire.dart' show codeDigitsPass, normaliseCode, serverOrigin;
import '../theme/onote_theme.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'server_window.dart' show showServerWindow;
import 'server_notebooks.dart';
import 'server_tile.dart';
import 'servers_dialog.dart' show forgetServer;
import 'toast.dart';

Future<void> showJoinServerDialog(BuildContext context, AppState app,
    {ScaffoldMessengerState? messenger, String? address, String? code}) async {
  final m = messenger ?? ScaffoldMessenger.of(context);
  final l = L.of(context);
  final r = await showOnoteDialog<JoinServerResult>(
    context: context,
    builder: (_) =>
        JoinServerDialog(app: app, startAddress: address, startCode: code),
  );
  if (r == null) return;
  void say(JoinState s) {
    final text = switch (s) {
      JoinState.approved => l.serverJoined(r.title),
      JoinState.declined => l.serverDeclined(r.title),
      JoinState.expired => l.serverExpired(r.title),
      _ => null,
    };
    if (text != null) m.showToast(SnackBar(content: Text(text)));
  }

  final waiting = r.waiting;
  final opened = r.opened;
  if (opened != null && context.mounted) {
    say(JoinState.approved);
    await showServerWindow(context, app, opened);
  } else if (waiting == null) {
    say(JoinState.approved);
  } else {
    // Closed while waiting: the app keeps asking, and says so when answered.
    say(await app.watchServerJoin(waiting));
  }
}

/// How the dialog closed: joined, or still waiting on [waiting]'s request.
/// [opened] is the server a device code just joined: its window opens next,
/// since nothing comes onto a new device until it is added there.
typedef JoinServerResult = ({
  String title,
  ServerAccount? waiting,
  ServerAccount? opened
});

/// The join code box as it is typed: capitals always, the hyphen after the
/// fourth character added by itself, and nothing but letters and numbers let
/// in (spaces, hyphens and other marks are dropped). A whole copied invite is
/// left alone, so the paste handler can split it into the address and code.
///
/// More than eight characters, or a letter or number no code uses (I, L, O,
/// 0, 1), are kept as typed so the person can see them; [joinCodeProblem]
/// names them and the Next button stays off.
class JoinCodeFormatter extends TextInputFormatter {
  const JoinCodeFormatter();

  static final _letterOrNumber = RegExp(r'[A-Za-z0-9]');

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;
    if (splitInvite(text) != null) return newValue;
    final sel = newValue.selection;
    final cursor =
        sel.isValid ? sel.extentOffset.clamp(0, text.length) : text.length;
    final raw = StringBuffer();
    var before = 0;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (!_letterOrNumber.hasMatch(ch)) continue;
      raw.write(ch.toUpperCase());
      if (i < cursor) before++;
    }
    final r = raw.toString();
    // Digits are shown `482 9167`. A letter, or an eighth character, turns
    // it into the older eight-character form below.
    if (RegExp(r'^\d{0,7}$').hasMatch(r)) {
      final shown = r.length > 3 ? '${r.substring(0, 3)} ${r.substring(3)}' : r;
      final at = (before + (shown.length > 3 && before >= 3 ? 1 : 0))
          .clamp(0, shown.length);
      return TextEditingValue(
          text: shown, selection: TextSelection.collapsed(offset: at));
    }
    // Backspace over the added hyphen takes the hyphen away, so the fourth
    // character can be deleted next; typing the fourth adds it.
    final deleting = text.length < oldValue.text.length;
    final String shown;
    if (r.length > 4) {
      shown = '${r.substring(0, 4)}-${r.substring(4)}';
    } else if (r.length == 4 && !deleting) {
      shown = '$r-';
    } else {
      shown = r;
    }
    final at = (before + (shown.length > 4 && before >= 4 ? 1 : 0))
        .clamp(0, shown.length);
    return TextEditingValue(
        text: shown, selection: TextSelection.collapsed(offset: at));
  }
}

/// What is wrong with a join code as typed, or null when there is nothing
/// to say yet (empty, still being typed, or a whole valid code).
enum JoinCodeProblem { badLetters, tooLong, mistyped }

JoinCodeProblem? joinCodeProblem(String typed) {
  final raw = typed.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  if (RegExp(r'^\d+$').hasMatch(raw)) {
    if (raw.length < 7) return null;
    if (raw.length == 7) {
      return codeDigitsPass(raw) ? null : JoinCodeProblem.mistyped;
    }
    // Eight digits can be an eight-character code, but never with a 0 or 1.
    if (raw.contains(RegExp('[01]'))) return JoinCodeProblem.tooLong;
  }
  if (RegExp(r'[ILO01]').hasMatch(raw)) return JoinCodeProblem.badLetters;
  if (raw.length > 8) return JoinCodeProblem.tooLong;
  return null;
}

/// True only for a whole code: digits as `482 9167`, or the 4-4 form
/// with letters and numbers that codes use. The Next button is off until then.
bool joinCodeReady(String typed) =>
    (RegExp(r'^\d{3} \d{3,4}$').hasMatch(typed.trim()) ||
        RegExp(r'^[A-Z0-9]{4}-[A-Z0-9]{4}$').hasMatch(typed.trim())) &&
    normaliseCode(typed) != null;

/// The words for a refusal or failure, by the spec's code (spec 15 §13).
String serverProblemText(L l, ServerProblem e) => switch (e.code) {
      'bad_address' => l.serverErrAddress,
      'bad_code' => l.serverErrCode,
      'offline' || 'bad_answer' => l.serverErrOffline,
      'not_found' when e.extra['reason'] == 'mistyped' => l.serverErrCode,
      'not_found' => l.serverErrUnknownCode,
      'code_closed' => l.serverErrClosed,
      'member_id_invalid' => l.serverErrMemberId,
      'member_id_taken' => l.serverErrTaken,
      'already_member' => l.serverErrAlready,
      'no_key_store' => l.serverErrNoKeyStore,
      'upgrade_required' => l.serverErrUpdate,
      'wrong_server' => l.serverErrWrongServer,
      'no_server_key' => l.serverErrNoServerKey,
      'unknown_device' => l.serverErrUnknownDevice,
      'rate_limited' when e.extra['reason'] == 'guesses' =>
        l.serverErrGuesses(((e.retryAfter ?? 3600) / 60).ceil()),
      'rate_limited' when e.extra['reason'] == 'device' =>
        l.serverErrGuessesDevice(((e.retryAfter ?? 86400) / 3600).ceil()),
      'rate_limited' || 'busy' => l.serverErrBusy,
      'bad_setup_code' => l.serverErrSetupCode,
      'already_set_up' => l.serverErrAlreadySetUp,
      'needs_approval' => l.serverErrNeedsApproval,
      'forbidden' when e.extra['reason'] == 'sign_in_required' =>
        l.serverErrSignInRequired,
      _ => l.serverErrGeneric,
    };

/// Why a sign-in with Google or Microsoft ended, in words ([reason] is the
/// server's).
String signInFailedText(L l, String? reason) => switch (reason) {
      'wrong_domain' => l.serverSignInWrongDomain,
      'no_account' => l.serverSignInNoAccount,
      'not_verified' => l.serverSignInNotVerified,
      'taken' => l.serverSignInTaken,
      'cancelled' => l.serverSignInCancelled,
      'expired' => l.serverSignInExpired,
      _ => l.serverSignInProviderError,
    };

/// The button's words for the provider the server offers.
String signInButtonText(L l, String provider) =>
    provider == 'microsoft' ? l.serverSignInMicrosoft : l.serverSignInGoogle;

enum _Step { code, details, waiting, signin }

@visibleForTesting
class JoinServerDialog extends StatefulWidget {
  const JoinServerDialog(
      {super.key,
      required this.app,
      this.debugFound,
      this.debugWaiting = false,
      this.debugProvider,
      this.debugSigningIn = false,
      this.debugNotebooks,
      this.startAddress,
      this.startCode});
  final AppState app;

  /// From a link that opened Openote: the server and code to start with.
  final String? startAddress;
  final String? startCode;

  /// For the screenshots: open on the second step with this answer, or on
  /// the third when [debugWaiting].
  final ServerLookup? debugFound;
  final bool debugWaiting;

  /// For the screenshots and tests: the sign-in the server offers, and the
  /// step while the browser is open, without asking any server.
  final String? debugProvider;
  final bool debugSigningIn;

  /// For the screenshots and tests: what the chosen server's list shows.
  final ServerNotebooks? debugNotebooks;

  @override
  State<JoinServerDialog> createState() => _JoinServerDialogState();
}

class _JoinServerDialogState extends State<JoinServerDialog> {
  static final _codeStyle =
      OnoteType.mono.copyWith(fontSize: 26, height: 1.2, letterSpacing: 4);

  final _address = TextEditingController();
  final _addressFocus = FocusNode();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _member = TextEditingController();
  final _email = TextEditingController();
  _Step _step = _Step.code;
  bool _busy = false;
  String? _error;
  String? _errorCode;
  ServerLookup? _found;
  ServerAccount? _account;
  DateTime? _askedAt;
  bool _closed = false;

  /// The sign-in the server at the address offers (`google` or `microsoft`),
  /// asked once the address is known; null when it offers none.
  String? _provider;
  Timer? _optionsTimer;
  ServerSignIn? _signIn;

  /// The servers this device is on, by name. The person says which one
  /// the code is for, or types another's address. A code goes to that server
  /// and no other: elsewhere it is a wrong guess, and that server's owner
  /// could read it and use it.
  List<ServerAccount> _known = const [];

  /// The chosen server's address, [_another] for one not in the list, or null
  /// until something is chosen.
  String? _server;
  static const _another = '';

  static String _nameOf(ServerAccount a) =>
      a.orgName.isEmpty ? Uri.parse(a.origin).host : a.orgName;

  /// The chosen server, when this device is signed in there: its notebooks
  /// are listed under the code box.
  ServerAccount? get _signedIn {
    final a = _known.where((a) => a.origin == _server).firstOrNull;
    return a?.state == JoinState.approved ? a : null;
  }

  /// A notebook was got from the list, so the window has done something and
  /// is closed rather than cancelled.
  bool _got = false;

  final _codeFocus = FocusNode();

  bool get _showAddress => _known.isEmpty || _server == _another;

  /// A whole code, and the server it is for.
  bool get _ready =>
      joinCodeReady(_code.text) && _address.text.trim().isNotEmpty;

  /// Chooses the server at [address], from the list when it is there.
  void _useAddress(String address) {
    final origin = serverOrigin(address);
    final known = _known.any((a) => a.origin == origin);
    _server = known ? origin : _another;
    _address.text = known ? origin! : address;
  }

  void _choose(String? server) {
    if (server == null || _busy || server == _server) return;
    setState(() {
      _server = server;
      _address.text = server;
      _provider = widget.debugProvider;
      _error = null;
      _errorCode = null;
    });
    // Typed next, once the box is there.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        (server == _another ? _addressFocus : _codeFocus).requestFocus();
      }
    });
    if (server != _another && widget.debugProvider == null) {
      unawaited(_askOptions(server));
    }
  }

  @override
  void initState() {
    super.initState();
    // A server already joined is offered, so the address is typed once.
    final origins = <String>{};
    _known = [
      for (final a in widget.app.serverAccounts().reversed)
        if (origins.add(a.origin)) a
    ]..sort((a, b) {
        final n = _nameOf(a).toLowerCase().compareTo(_nameOf(b).toLowerCase());
        return n != 0 ? n : a.origin.compareTo(b.origin);
      });
    if (widget.startAddress != null && widget.startCode != null) {
      _useAddress(widget.startAddress!);
      _code.text = widget.startCode!;
      // Once drawn, look it up: the link already said everything.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ready) unawaited(_next());
      });
    }
    // And the name given there, so it is typed once too.
    _name.text = widget.app.serverPersonName;
    _provider = widget.debugProvider;
    if (widget.debugSigningIn) _step = _Step.signin;
    if (widget.debugProvider == null && _address.text.isNotEmpty) {
      unawaited(_askOptions(_address.text));
    }
    final found = widget.debugFound;
    if (found != null) {
      _found = found;
      _step = widget.debugWaiting ? _Step.waiting : _Step.details;
      _askedAt = DateTime(2026, 12, 5, 9, 2);
    }
  }

  /// The whole copied invite pasted into either box fills in both.
  void _pasted(String text) {
    final got = splitInvite(text);
    if (got != null) {
      // A link or invite names its server, so that one is used.
      _useAddress(got.address);
      _code.text = got.code;
    }
    // The Next button follows the code as it is typed.
    setState(() {});
    _optionsTimer?.cancel();
    _optionsTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted && widget.debugProvider == null) {
        unawaited(_askOptions(_address.text));
      }
    });
    // The last digit asks straight away: what the code joins appears without
    // a button press. Never at the sixth, which an older code ends at: most
    // codes have one more to come, and six of it would be a wrong guess.
    if (!_busy &&
        _step == _Step.code &&
        _ready &&
        RegExp(r'^\d{3} \d{4}$').hasMatch(_code.text.trim())) {
      unawaited(_next());
    }
  }

  @override
  void dispose() {
    _closed = true;
    _optionsTimer?.cancel();
    unawaited(_signIn?.close());
    _addressFocus.dispose();
    _codeFocus.dispose();
    for (final c in [_address, _code, _name, _member, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _askOptions(String address) async {
    final p = await ServerAccount.signInProvider(address);
    if (mounted && address == _address.text) setState(() => _provider = p);
  }

  /// **Sign in with Google or Microsoft**: opens the browser at the server's
  /// own page, then asks the server until the person has finished there. What
  /// comes back is a one-use code for this device, joined with as any other
  /// (owner, 22 Dec 2026).
  Future<void> _signInStart() => _run(() async {
        final s = await widget.app.beginServerSignIn(_address.text);
        if (!mounted) return;
        setState(() {
          _signIn = s;
          _step = _Step.signin;
        });
        unawaited(PlatformOpen.url(s.url));
        unawaited(_signInWait(s).whenComplete(s.close));
      });

  Future<void> _signInWait(ServerSignIn s) async {
    final until = DateTime.now().add(const Duration(minutes: 10));
    while (mounted && _signIn == s && DateTime.now().isBefore(until)) {
      await Future<void>.delayed(const Duration(
          seconds: 2)); // sleep-ok: the person is in their browser
      if (!mounted || _signIn != s) return;
      ({String state, String? code, String? as, String? reason}) r;
      try {
        r = await s.poll();
      } on ServerProblem catch (e) {
        if (mounted) {
          setState(() {
            _signIn = null;
            _step = _Step.code;
            _error = serverProblemText(L.of(context), e);
          });
        }
        return;
      }
      if (!mounted || _signIn != s) return;
      if (r.state == 'failed') {
        setState(() {
          _signIn = null;
          _step = _Step.code;
          _error = signInFailedText(L.of(context), r.reason);
          _errorCode = null;
        });
        return;
      }
      if (r.state == 'done' && r.code != null) {
        _signIn = null;
        // The code is this device's own and works once: join with it as with
        // any Add one of my devices code.
        await _run(() async {
          final found =
              await widget.app.lookupServerCode(s.origin, r.code!);
          _code.text = r.code!;
          if (!mounted) return;
          setState(() {
            _found = found;
            _step = _Step.details;
          });
        });
        if (mounted && _error == null) await _ask();
        if (mounted && _error != null) setState(() => _step = _Step.code);
        return;
      }
    }
    if (mounted && _signIn == s) {
      setState(() {
        _signIn = null;
        _step = _Step.code;
        _error = L.of(context).serverSignInExpired;
      });
    }
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() {
      _busy = true;
      _error = null;
      _errorCode = null;
    });
    try {
      await work();
    } on ServerProblem catch (e) {
      if (mounted) {
        setState(() {
          _error = serverProblemText(L.of(context), e);
          _errorCode = e.code;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _next() async {
    var joinAtOnce = false;
    await _run(() async {
      final found =
          await widget.app.lookupServerCode(_address.text, _code.text);
      if (!mounted) return;
      // Already on this server and given a notebook: it just appears, with
      // no more questions (owner, 20 Dec 2026).
      final account = widget.app.serverAccountAt(found.origin);
      joinAtOnce = found.isNotebook &&
          account != null &&
          account.state == JoinState.approved;
      setState(() {
        _found = found;
        _step = _Step.details;
      });
    });
    if (joinAtOnce && mounted && _error == null) await _ask();
  }

  Future<void> _ask() => _run(() async {
        final found = _found!;
        final a = await widget.app.joinServer(
            address: found.origin,
            code: _code.text,
            // A device code joins as its maker; the server needs some name
            // and keeps the maker's, so this device's own name goes.
            name: found.isDevice
                ? widget.app.thisComputerName
                : _name.text.trim(),
            memberId: found.needsMemberId ? _member.text.trim() : null,
            email: found.needsEmail ? _email.text.trim() : null,
            waitingFor: found.isSpace
                ? {'title': found.title, 'approver': found.approver}
                : null);
        if (!mounted) return;
        _account = a;
        if (a.state == JoinState.approved && a.moreRequest == null) {
          // A device code joins this device as its person: the notebooks
          // they made come with it (owner, 25 Dec 2026); ones shared with
          // them wait to be added here.
          await widget.app.addServerNotebooks(a,
              joined: !found.isDevice, newDevice: found.isDevice);
          if (mounted) {
            Navigator.pop(context, (
              title: found.title,
              waiting: null,
              opened: found.isDevice ? a : null
            ));
          }
          return;
        }
        setState(() {
          _askedAt = DateTime.now();
          _step = _Step.waiting;
        });
        // The app keeps asking after this closes; here it only listens so the
        // dialog can close itself when the answer comes while it is open.
        unawaited(widget.app.watchServerJoin(a).then((s) {
          if (_closed || !mounted) return;
          if (s == JoinState.approved) {
            Navigator.pop(
                context, (title: found.title, waiting: null, opened: null));
          }
        }));
      });

  Future<void> _withdraw() => _run(() async {
        await _account?.withdraw();
        if (mounted) Navigator.pop(context);
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final help = TextStyle(fontSize: 11, height: 1.4, color: s.textSecondary);
    final found = _found;

    // The address now answers as another organisation: the old one, which a
    // redeploy replaced, can be forgotten here (docs/server/15 B1).
    final old = _errorCode == 'wrong_server'
        ? widget.app.serverAccountAt(_address.text)
        : null;
    Widget error() => _error == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_error!,
                  style: const TextStyle(
                      fontSize: 12, height: 1.4, color: OnoteColors.danger)),
              if (old != null)
                TextButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (await forgetServer(context, widget.app, old) &&
                                mounted) {
                              setState(() {
                                _error = null;
                                _errorCode = null;
                              });
                            }
                          },
                    child: Text(l.serversForgetOld)),
            ]),
          );

    final List<Widget> body;
    final List<Widget> actions;
    final String title;
    switch (_step) {
      case _Step.code:
        title = l.serverJoinTitle;
        body = [
          if (_known.isNotEmpty) ...[
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: l.serverCodeFrom,
              // Whole rows and part of the next, so it shows there is more:
              // fewer once there are things to show under them.
              child: ServerTiles(maxHeight: _server == null ? 310 : 218, tiles: [
                for (final a in _known)
                  ServerTile(
                      label: _nameOf(a),
                      address: Uri.parse(a.origin).authority,
                      detail: _known
                                  .where((o) => _nameOf(o) == _nameOf(a))
                                  .length >
                              1
                          ? Uri.parse(a.origin).authority
                          : null,
                      selected: _server == a.origin,
                      onTap: _busy ? null : () => _choose(a.origin)),
                ServerTile(
                    label: l.serverOtherServer,
                    icon: Icons.add,
                    selected: _server == _another,
                    onTap: _busy ? null : () => _choose(_another)),
              ]),
            ),
            if (_server != null) const SizedBox(height: 14),
          ],
          if (_showAddress) ...[
            TextField(
              key: const ValueKey('join-address'),
              controller: _address,
              enabled: !_busy,
              focusNode: _addressFocus,
              autofocus: _address.text.isEmpty,
              style: OnoteType.mono.copyWith(fontSize: 13),
              decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                  labelText: l.serverAddress,
                  // stays-english: an example address
                  hintText: 'notes.school.example'),
              onChanged: _pasted,
              onSubmitted: (_) => _busy || !_ready ? null : _next(),
            ),
            const SizedBox(height: 14),
          ],
          if (_known.isEmpty || _server != null)
            Semantics(
              label: l.serverCode,
              child: TextField(
                key: const ValueKey('join-code'),
                controller: _code,
                enabled: !_busy,
                focusNode: _codeFocus,
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                inputFormatters: const [JoinCodeFormatter()],
                style: _codeStyle,
                decoration: InputDecoration(
                    // stays-english: the shape of a code
                    hintText: '000 0000',
                    hintStyle: _codeStyle.copyWith(color: s.textDisabled),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 14),
                    errorMaxLines: 3,
                    errorText: switch (joinCodeProblem(_code.text)) {
                      JoinCodeProblem.badLetters => l.serverCodeBadLetters,
                      JoinCodeProblem.tooLong => l.serverCodeTooLong,
                      JoinCodeProblem.mistyped => l.serverCodeMistyped,
                      null => null,
                    }),
                onChanged: _pasted,
                onSubmitted: (_) => _busy || !_ready ? null : _next(),
              ),
            ),
          error(),
          if (_signedIn case final a?) ...[
            const SizedBox(height: 10),
            ServerNotebookList(
                key: ValueKey(a.org),
                app: widget.app,
                account: a,
                onGot: () {
                  if (mounted) setState(() => _got = true);
                },
                debugNotebooks: widget.debugNotebooks),
          ],
          // Not where this device is signed in already.
          if (_provider != null &&
              _signedIn == null &&
              (_known.isEmpty || _server != null)) ...[
            const SizedBox(height: 20),
            Text(l.serverSignInOffered, style: help),
            const SizedBox(height: 8),
            OutlinedButton(
                onPressed: _busy ? null : _signInStart,
                child: Text(signInButtonText(l, _provider!))),
          ],
        ];
        actions = [
          TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: Text(_got ? l.commonClose : l.commonCancel)),
          FilledButton(
              // Off until the code is whole and its server is known, so half a
              // code, or one for somewhere else, is never sent.
              onPressed: _busy || !_ready ? null : _next,
              child: Text(l.commonNext)),
        ];
      case _Step.details:
        title = l.serverJoinNamed(found!.title);
        final who = found.approver;
        body = [
          Row(children: [
            // The class's own colour (never grey), so the right class is
            // recognisable; a shared notebook in the default notebook colour;
            // the organisation's mark otherwise.
            if (found.isSpace || found.isNotebook)
              NotebookIcon(
                  color: sectionColorIn(context, found.color), size: 28)
            else
              Icon(Icons.domain_outlined, size: 28, color: s.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(found.title,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(
                        found.isNotebook
                            ? [
                                if (who != null) who,
                                switch (found.level) {
                                  'manage' => l.serverCanManage,
                                  'write' => l.serverCanEdit,
                                  _ => l.serverCanView,
                                }
                              ].join(' · ')
                            : [found.orgName, if (who != null) who].join(' · '),
                        style: help),
                  ]),
            ),
          ]),
          // Add a device: the server already knows who this is.
          if (!found.isDevice) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              enabled: !_busy,
              autofocus: true,
              decoration: InputDecoration(
                  isDense: true,
                  labelText: l.serverYourName,
                  // A share code makes a new person: the owner's own other
                  // device joined this way would only be able to view.
                  helperText: found.isNotebook ? l.serverOwnNotebookHint : null,
                  helperMaxLines: 2),
              onChanged: (_) => setState(() {}),
            ),
          ],
          if (found.needsMemberId) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _member,
              enabled: !_busy,
              decoration: InputDecoration(
                  isDense: true,
                  labelText: l.serverStudentId,
                  helperText: found.memberIdExample),
            ),
          ],
          if (found.needsEmail) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              decoration:
                  InputDecoration(isDense: true, labelText: l.serverEmail),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: s.chrome2, borderRadius: OnoteRadius.mdAll),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.shield_outlined,
                  size: OnoteIcon.sm, color: s.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    found.isNotebook
                        ? (found.needsApproval && who != null
                            ? l.serverShareAskNote(who)
                            : l.serverShareKeptOn)
                        : !found.needsApproval
                            ? l.serverKeptOn(found.orgName)
                            : who != null
                                ? l.serverAskNote(who, found.orgName)
                                : l.serverAskNoteAdmin(found.orgName),
                    style: prose),
              ),
            ]),
          ),
          error(),
        ];
        actions = [
          TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _step = _Step.code;
                        _error = null;
                      }),
              child: Text(l.commonBack)),
          FilledButton(
              onPressed: _busy || (!found.isDevice && _name.text.trim().isEmpty)
                  ? null
                  : _ask,
              child:
                  Text(found.needsApproval ? l.serverAsk : l.serverJoinButton)),
        ];
      case _Step.signin:
        title = l.serverSignInTitle;
        body = [
          Row(children: [
            SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                    strokeWidth: 2, value: widget.debugSigningIn ? 0.7 : null)),
            const SizedBox(width: 10),
            Expanded(
                child: Text(l.serverSignInBody,
                    style: const TextStyle(fontSize: 13, height: 1.4))),
          ]),
          error(),
        ];
        actions = [
          TextButton(
              onPressed:
                  _signIn == null ? null : () => PlatformOpen.url(_signIn!.url),
              child: Text(l.serverSignInAgain)),
          const Spacer(),
          TextButton(
              onPressed: () => setState(() {
                    _signIn = null;
                    _step = _Step.code;
                  }),
              child: Text(l.commonCancel)),
        ];
      case _Step.waiting:
        final who = found!.approver;
        title = who != null ? l.serverWaitingFor(who) : l.serverWaiting;
        final at = TimeOfDay.fromDateTime(_askedAt!).format(context);
        body = [
          Row(children: [
            SizedBox(
                width: 14,
                height: 14,
                // Still for the screenshot, which waits for the screen to
                // settle.
                child: CircularProgressIndicator(
                    strokeWidth: 2, value: widget.debugWaiting ? 0.7 : null)),
            const SizedBox(width: 10),
            Expanded(
                child: Text(l.serverAskedAt(found.title, at),
                    style: const TextStyle(fontSize: 13))),
          ]),
          const SizedBox(height: 12),
          Text(l.serverWaitingBody, style: prose),
          error(),
        ];
        actions = [
          TextButton(
              onPressed: _busy ? null : _withdraw,
              child: Text(l.serverWithdraw)),
          const Spacer(),
          FilledButton(
              onPressed: () => Navigator.pop(context,
                  (title: found.title, waiting: _account, opened: null)),
              child: Text(l.commonClose)),
        ];
    }

    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: body,
          ),
        ),
      ),
      actions: [
        if (_step == _Step.waiting || _step == _Step.signin)
          Row(children: actions)
        else
          ...actions,
      ],
    );
  }
}
