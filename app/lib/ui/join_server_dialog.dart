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
import '../l10n/labels.dart' show graphProblemIn;
import '../l10n/planner_words.dart';
import '../onenote/graph_auth.dart' show GraphAuthException;
import '../state/app_state.dart';
import '../state/own_devices_state.dart' show OwnDevicesState;
import '../sync/device_code.dart';
import '../sync/device_pairing.dart' show DeviceAnswer, OldDevice;
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_wire.dart' show codeDigitsPass, normaliseCode, serverOrigin;
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'device_line.dart';
import 'onote_dialog.dart';
import 'server_add_menu.dart' show showRecoverChoiceDialog;
import 'server_window.dart' show showServerWindow;
import 'server_notebooks.dart';
import 'server_tile.dart';
import 'servers_dialog.dart' show ServerErrorNote;
import 'toast.dart';

Future<void> showJoinServerDialog(BuildContext context, AppState app,
    {ScaffoldMessengerState? messenger,
    String? address,
    String? code,
    String? token}) async {
  final m = messenger ?? ScaffoldMessenger.of(context);
  final l = L.of(context);
  final r = await showOnoteDialog<JoinServerResult>(
    context: context,
    builder: (_) =>
        JoinServerDialog(
            app: app, startAddress: address, startCode: code, startToken: token),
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

/// The join code box as it is typed: capitals always, nothing but letters and
/// numbers let in, and the code's own spacing added by itself. A whole copied
/// invite is left alone, so the paste handler can split it into the address
/// and code.
///
/// Three shapes: digits `482 9167`; a device's code `K7Q-4XH-9TP`; and an
/// older code `7HMV-Q2KD`. **An older code is only that when its dash was
/// typed or pasted.** Eight letters of a device's code look just like one, and
/// sent to a server as one they would give away the part no server may see,
/// so letters are always spaced in threes until the person says otherwise.
///
/// Too many characters, or a letter or number no code uses (I, L, O, 0, 1),
/// are kept as typed so the person can see them; [joinCodeProblem] names them
/// and the Next button stays off.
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
    var marks = 0;
    var afterFourth = false;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (!_letterOrNumber.hasMatch(ch)) {
        // A space copied along at the end says nothing.
        if (raw.isEmpty || text.substring(i).trim().isEmpty) continue;
        marks++;
        if (raw.length == 4) afterFourth = true;
        continue;
      }
      raw.write(ch.toUpperCase());
      if (i < cursor) before++;
    }
    final r = raw.toString();
    TextEditingValue show(String shown, List<int> breaks) {
      var at = before;
      for (final b in breaks) {
        // Past the mark once the characters before it are all behind.
        if (shown.length > b && before >= b - breaks.indexOf(b)) at++;
      }
      return TextEditingValue(
          text: shown,
          selection:
              TextSelection.collapsed(offset: at.clamp(0, shown.length)));
    }

    // The dash of an older code: there already, or added just now by the
    // person. One that only ended up after the fourth character because
    // something before it was deleted does not count.
    final was = oldValue.text;
    final older = r.length >= 4 &&
        r.length <= 8 &&
        marks > 0 &&
        (RegExp(r'^\w{4}-').hasMatch(was) ||
            afterFourth &&
                _marksIn(was) < marks &&
                (marks == 1 || text.length == was.length + 1)) &&
        !(RegExp(r'^\d+$').hasMatch(r) && _marksIn(was) == 0 && r.length > 4);
    if (older) {
      return show('${r.substring(0, 4)}-${r.substring(4)}', const [4]);
    }
    // Digits are shown `482 9167`. A letter, or an eighth character, makes it
    // one of the others.
    if (RegExp(r'^\d{0,7}$').hasMatch(r)) {
      return show(r.length > 3 ? '${r.substring(0, 3)} ${r.substring(3)}' : r,
          const [3]);
    }
    final shown = [
      r.substring(0, r.length.clamp(0, 3)),
      if (r.length > 3) r.substring(3, r.length.clamp(0, 6)),
      if (r.length > 6) r.substring(6),
    ].join('-');
    return show(shown, const [3, 7]);
  }

  /// The marks between and after the characters of what the box showed.
  static int _marksIn(String s) => s.replaceAll(_letterOrNumber, '').length;
}

/// What is wrong with a join code as typed, or null when there is nothing
/// to say yet (empty, still being typed, or a whole valid code). [short] is
/// not a mistake: eight letters, and the rest of a device's code or an older
/// code's dash is still to come.
enum JoinCodeProblem { badLetters, tooLong, mistyped, short }

JoinCodeProblem? joinCodeProblem(String typed) {
  final raw = DeviceCode9.strip(typed);
  if (RegExp(r'^\d+$').hasMatch(raw)) {
    if (raw.length < 7) return null;
    if (raw.length == 7) {
      return codeDigitsPass(raw) ? null : JoinCodeProblem.mistyped;
    }
    // Eight digits can be an eight-character code, but never with a 0 or 1.
    if (raw.contains(RegExp('[01]'))) return JoinCodeProblem.tooLong;
  }
  if (RegExp(r'[ILO01]').hasMatch(raw)) return JoinCodeProblem.badLetters;
  if (raw.length > 9) return JoinCodeProblem.tooLong;
  if (raw.length == 9 && DeviceCode9.parse(typed) == null) {
    return JoinCodeProblem.mistyped;
  }
  if (raw.length == 8 && !_older.hasMatch(typed.trim())) {
    return JoinCodeProblem.short;
  }
  return null;
}

final _older = RegExp(r'^[A-Z0-9]{4}-[A-Z0-9]{4}$');

/// True only for a whole code in its own shape: digits as `482 9167`, a
/// device's `K7Q-4XH-9TP` with its check character right, or the older 4-4
/// form. The Next button is off until then, so part of a code is never sent.
bool joinCodeReady(String typed) {
  final t = typed.trim();
  if (RegExp(r'^[A-Z0-9]{3}-[A-Z0-9]{3}-[A-Z0-9]{3}$').hasMatch(t)) {
    return DeviceCode9.parse(t) != null;
  }
  return (RegExp(r'^\d{3} \d{3,4}$').hasMatch(t) || _older.hasMatch(t)) &&
      normaliseCode(t) != null;
}

/// The words for a refusal or failure, by the spec's code (spec 15 §13).
String serverProblemText(L l, ServerProblem e) => switch (e.code) {
      'bad_address' => l.serverErrAddress,
      'bad_code' => l.serverErrCode,
      'offline' || 'bad_answer' => l.serverErrOffline,
      'not_found' when e.extra['reason'] == 'mistyped' => l.serverErrCode,
      'not_found' => l.serverErrUnknownCode,
      'code_closed' when e.extra['reason'] == 'expired' => l.viewerEnded,
      'code_closed' => l.serverErrClosed,
      'member_id_invalid' => l.serverErrMemberId,
      'member_id_taken' => l.serverErrTaken,
      'already_member' => l.serverErrAlready,
      'no_key_store' => l.serverErrNoKeyStore,
      'upgrade_required' => l.serverErrUpdate,
      'wrong_server' => l.serverErrWrongServer,
      'no_server_key' => l.serverErrNoServerKey,
      'unknown_device' => l.serverErrUnknownDevice,
      'rate_limited' when e.extra['reason'] == 'passcode' =>
        l.passcodeLocked,
      'rate_limited' when e.extra['reason'] == 'guesses' =>
        l.serverErrGuesses(((e.retryAfter ?? 3600) / 60).ceil()),
      'rate_limited' when e.extra['reason'] == 'device' =>
        l.serverErrGuessesDevice(((e.retryAfter ?? 86400) / 3600).ceil()),
      'busy' when e.unreadable => l.serverErrBroken,
      // The real wait when the server gave one; "a minute" only when it did
      // not, or asked for no more than that.
      'rate_limited' || 'busy' when (e.retryAfter ?? 0) > 60 =>
        e.retryAfter! <= 90 * 60
            ? l.serverErrBusyMinutes((e.retryAfter! / 60).ceil())
            : l.serverErrBusyHours((e.retryAfter! / 3600).ceil()),
      'rate_limited' || 'busy' => l.serverErrBusy,
      'bad_setup_code' => l.serverErrSetupCode,
      'already_set_up' => l.serverErrAlreadySetUp,
      'needs_approval' => l.serverErrNeedsApproval,
      'wrong_code' => l.serverErrWrongCode,
      'forbidden' when e.extra['reason'] == 'passcode' => l.passcodeWrong,
      'forbidden' when e.extra['reason'] == 'signed_in' =>
        l.serverErrSignedIn,
      'forbidden' when e.extra['reason'] == 'devices_off' =>
        l.serverErrDevicesOff,
      'forbidden' when e.extra['reason'] == 'sign_in_required' =>
        l.serverErrSignInRequired,
      'forbidden' when e.extra['reason'] == 'app_only' => l.serverErrAppOnly,
      // Asked and answered, and the server did not take it; or none saved.
      'forbidden' when e.extra['reason'] == 'passkey_required' =>
        (e.extra['passkeys'] as List? ?? const []).isEmpty
            ? l.passkeyNeeded
            : l.passkeyUnknown,
      'passkey_not_used' => l.passkeyNotUsed,
      'passkey_known' => l.passkeyKnown,
      'passkey_needs_code' => l.passkeyNeedsCode,
      'bad_request' when e.extra['reason'] == 'passkey' => l.passkeyUnknown,
      'forbidden' when e.extra['reason'] == 'passkey_known' =>
        l.passkeyKnown,
      'forbidden' when e.extra['reason'] == 'outranked' =>
        l.roleErrOutranked,
      'forbidden' when e.extra['reason'] == 'role_opens' => l.roleErrOpens,
      'forbidden' when e.extra['reason'] == 'limit' => l.serverErrLimit,
      'bad_request' when e.extra['reason'] == 'abandoned_time' =>
        l.serverErrPutAside,
      'forbidden' when e.extra['reason'] == 'no_admin_then' =>
        l.serverErrNoAdminThen,
      'forbidden' => l.serverErrNotAllowed,
      'bad_request' when e.extra['reason'] == 'taken' => l.roleErrTaken,
      'bad_request' when e.extra['reason'] == 'in_use' => l.roleErrInUse,
      'bad_request' when e.extra['field'] == 'domain' => l.roleErrAddress,
      'unauthorised' || 'bad_signature' || 'replayed' => l.serverErrSignedOut,
      'person_suspended' => l.serverErrPaused,
      'device_revoked' => l.serverErrDeviceOut,
      'maintenance' => l.serverErrUpdating,
      'over_limit' || 'file_too_large' || 'too_large' => l.serverErrTooBig,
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

enum _Step { code, details, waiting, signin, person, device }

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
      this.startCode,
      this.startToken,
      this.debugPerson});
  final AppState app;

  /// For the screenshots and tests: the other device, on **Are you Eric?**,
  /// or on the wait after it when [debugWaiting].
  final OldDevice? debugPerson;

  /// From a link that opened Openote: the server and code to start with.
  final String? startAddress;
  final String? startCode;

  /// The secret of a view link, which lets people view without asking.
  final String? startToken;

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

/// What one step of the window shows.
typedef _StepParts = ({String title, List<Widget> body, List<Widget> actions});

class _JoinServerDialogState extends State<JoinServerDialog> {
  static final _codeStyle =
      OnoteType.mono.copyWith(fontSize: 26, height: 1.2, letterSpacing: 4);

  final _address = TextEditingController();
  final _addressFocus = FocusNode();
  final _code = TextEditingController();

  /// The secret that came with a pasted view link, and the code it came
  /// with: it counts only while the code box still says that.
  String? _token;
  String? _tokenFor;
  void _setToken(String? t) {
    _token = t;
    _tokenFor = t == null ? null : _code.text;
  }

  String? get _tokenNow => _token != null && _tokenFor == _code.text ? _token : null;
  final _name = TextEditingController();
  final _passcode = TextEditingController();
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

  /// Whether the server lets people sign in with Microsoft with no setup by
  /// its owner, and the sign-in that is under way (a number, so a cancelled
  /// one is not mistaken for the next).
  List<Map<String, dynamic>> _appProviders = const [];
  int _appSignIn = 0;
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

  /// The person's other device, once its code was typed and proved to it.
  DeviceAnswer? _device;
  OldDevice? get _old => _device?.old ?? widget.debugPerson;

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
      _setToken(widget.startToken);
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
    if (widget.debugPerson != null) {
      _step = widget.debugWaiting ? _Step.device : _Step.person;
    }
  }

  /// The whole copied invite pasted into either box fills in both.
  void _pasted(String text) {
    final got = splitInvite(text);
    if (got != null) {
      // A link or invite names its server, so that one is used.
      _useAddress(got.address);
      _code.text = got.code;
      _setToken(got.token);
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
        (RegExp(r'^\d{3} \d{4}$').hasMatch(_code.text.trim()) ||
            DeviceCode9.parse(_code.text) != null)) {
      unawaited(_next());
    }
  }

  @override
  void dispose() {
    _closed = true;
    _optionsTimer?.cancel();
    unawaited(_signIn?.close());
    unawaited(_device?.cancel());
    _addressFocus.dispose();
    _codeFocus.dispose();
    for (final c in [_address, _code, _name, _member, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _askOptions(String address) async {
    final p = await ServerAccount.signInProvider(address);
    final app = await ServerAccount.appSignInProviders(address);
    if (mounted && address == _address.text) {
      setState(() {
        _provider = p;
        _appProviders = app;
      });
    }
  }

  /// **Continue with Microsoft** with no setup by the server's owner: this
  /// device signs in itself and the server answers at once with a one-use
  /// code, joined with as any other.
  Future<void> _appSignInStart(String provider) async {
    final mine = ++_appSignIn;
    setState(() {
      _error = null;
      _signIn = null;
      _step = _Step.signin;
    });
    try {
      final r = await widget.app
          .signInToServerWithAccount(_address.text, provider: provider);
      if (!mounted || mine != _appSignIn) return;
      if (r.state != 'done' || r.code == null) {
        setState(() {
          _step = _Step.code;
          _error = signInFailedText(L.of(context), r.reason);
        });
        return;
      }
      await _joinWithSignInCode(r.code!);
    } on ServerProblem catch (e) {
      if (!mounted || mine != _appSignIn) return;
      setState(() {
        _step = _Step.code;
        _error = serverProblemText(L.of(context), e);
      });
    } on GraphAuthException catch (e) {
      if (!mounted || mine != _appSignIn) return;
      setState(() {
        _step = _Step.code;
        _error = graphProblemIn(L.of(context), e.message, details: e.details);
      });
    }
  }

  /// The code a sign-in gave this device works once: join with it as with a
  /// code made for this person.
  Future<void> _joinWithSignInCode(String code) async {
    await _run(() async {
      final found = await widget.app.lookupServerCode(_address.text, code);
      _code.text = code;
      if (!mounted) return;
      setState(() {
        _found = found;
        _step = _Step.details;
      });
    });
    if (mounted && _error == null) await _ask();
    if (mounted && _error != null) setState(() => _step = _Step.code);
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
        // a code made for this person.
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

  /// A device's code: proved to the device that shows it, and never sent to
  /// the server (docs/server/28).
  Future<void> _meet(DeviceCode9 code) => _run(() async {
        final d = await widget.app.ownDevices.meet(_address.text, code);
        if (!mounted) return unawaited(d.cancel());
        setState(() {
          _device = d;
          _step = _Step.person;
        });
      });

  /// **I’m Eric**: the other device asks its person, then this one joins.
  Future<void> _iAm() async {
    final d = _device;
    if (d == null) return;
    setState(() => _step = _Step.device);
    await _run(() async {
      final own = widget.app.ownDevices;
      final yes = await own.askToBeAdded(d);
      if (!mounted || _device != d) return;
      if (!yes) {
        setState(() {
          _device = null;
          _code.clear();
          _step = _Step.code;
          _error = L.of(context).joinNotYours(d.old.card.name);
        });
        return;
      }
      _joining = true;
      final a = await own.finish(d);
      _device = null;
      try {
        await widget.app.addServerNotebooks(a, joined: true);
      } on ServerProblem catch (e) {
        // On the server already: they come the next time Openote opens.
        debugPrint('[openote/server] bringing notebooks in: ${e.code}');
      }
      if (mounted) {
        Navigator.pop(
            context, (title: OwnDevicesState.nameOf(a), waiting: null, opened: a));
      }
    });
    _joining = false;
    if (mounted && _error != null && _step == _Step.device) {
      setState(() {
        unawaited(_device?.cancel());
        _device = null;
        _code.clear();
        _step = _Step.code;
      });
    }
  }

  /// Said yes to on the other device, and joining: too late to stop.
  bool _joining = false;

  /// Leaves the other device's code before this one is added.
  void _leaveDevice() {
    unawaited(_device?.cancel());
    setState(() {
      _device = null;
      _code.clear();
      _error = null;
      _busy = false;
      _step = _Step.code;
    });
  }

  Future<void> _next() async {
    final own = DeviceCode9.parse(_code.text);
    if (own != null) return _meet(own);
    var joinAtOnce = false;
    await _run(() async {
      final found =
          await widget.app.lookupServerCode(_address.text, _code.text,
              token: _tokenNow);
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
            token: _tokenNow,
            passcode: found.needsPasscode ? _passcode.text : null,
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
          // A device code joins this device as its person: every notebook
          // they are on in this server comes with it (owner, 25 Dec 2026).
          await widget.app.addServerNotebooks(a, joined: true);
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

  Widget _line(OldDevice old, String whose) => DeviceLine(
        (name: old.card.name, platform: old.card.platform, detail: whose),
        (
          name: widget.app.thisDeviceName,
          platform: widget.app.ownDevices.platform,
          detail: L.of(context).serverThisDevice
        ),
        solid: false,
      );

  Future<void> _withdraw() => _run(() async {
        await _account?.withdraw();
        if (mounted) Navigator.pop(context);
      });

  /// What went wrong, under the fields.
  Widget _errorNote() => ServerErrorNote(
        app: widget.app,
        error: _error,
        code: _errorCode,
        address: _address.text,
        busy: _busy,
        onForgot: () => setState(() {
          _error = null;
          _errorCode = null;
        }),
      );

  /// A small ring and what is being waited for. [still] for a screenshot,
  /// which waits for the screen to settle.
  Widget _waitingLine(String text, {required bool still}) => Row(children: [
        SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
                strokeWidth: 2, value: still ? 0.7 : null)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: OnoteType.ui)),
      ]);

  /// Which server, and the code.
  _StepParts _codeStep(L l) {
    final s = context.surfaces;
    final help =
        OnoteType.caption.copyWith(color: context.surfaces.textSecondary);
    final title = l.serverJoinTitle;
    final body = <Widget>[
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
                errorText: switch (joinCodeProblem(_code.text)) {
                  JoinCodeProblem.badLetters => l.serverCodeBadLetters,
                  JoinCodeProblem.tooLong => l.serverCodeTooLong,
                  JoinCodeProblem.mistyped => l.serverCodeMistyped,
                  JoinCodeProblem.short || null => null,
                },
                helperText:
                    joinCodeProblem(_code.text) == JoinCodeProblem.short
                        ? l.serverCodeShort
                        : null),
            onChanged: _pasted,
            onSubmitted: (_) => _busy || !_ready ? null : _next(),
          ),
        ),
      _errorNote(),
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
      if ((_provider != null || _appProviders.isNotEmpty) &&
          _signedIn == null &&
          (_known.isEmpty || _server != null)) ...[
        const SizedBox(height: 20),
        Text(l.serverSignInOffered, style: help),
        const SizedBox(height: 8),
        for (final p in _appProviders)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _appSignInStart('${p['provider']}'),
                child: Text(p['provider'] == 'oidc'
                    ? ((p['label'] as String?)?.isNotEmpty == true
                        ? p['label'] as String
                        : l.serverSignInOrganisation)
                    : signInButtonText(l, 'microsoft'))),
          ),
        if (_provider != null &&
            !(_provider == 'microsoft' &&
                _appProviders.any((p) => p['provider'] == 'microsoft')))
          OutlinedButton(
              onPressed: _busy ? null : _signInStart,
              child: Text(signInButtonText(l, _provider!))),
      ],
    ];
    final actions = <Widget>[
      // Getting back in when no device is left: its own small dialog.
      if (_signedIn == null)
        TextButton(
            onPressed: _busy
                ? null
                : () {
                    final nav = Navigator.of(context);
                    final typed =
                        _showAddress ? _address.text.trim() : (_server ?? '');
                    nav.pop();
                    showRecoverChoiceDialog(nav.context, widget.app,
                        address: typed.isEmpty || typed == _another
                            ? null
                            : typed);
                  },
            child: Text(l.serversRecover)),
      TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(_got ? l.commonClose : l.commonCancel)),
      FilledButton(
          // Off until the code is whole and its server is known, so half a
          // code, or one for somewhere else, is never sent.
          onPressed: _busy || !_ready ? null : _next,
          child: Text(l.commonNext)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// What the code is for, and the person's name.
  _StepParts _detailsStep(L l) {
    final found = _found!;
    final s = context.surfaces;
    final help =
        OnoteType.caption.copyWith(color: context.surfaces.textSecondary);
    final title = l.serverJoinNamed(found.title);
    final who = found.approver;
    final body = <Widget>[
      Row(children: [
        // The team's own colour (never grey), so the right team is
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
                    style: OnoteType.uiStrong),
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
      // Add device: the server already knows who this is.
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
              helperText: found.isNotebook ? l.serverOwnNotebookHint : null),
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
              labelText: l.serverMemberId,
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
      if (found.needsPasscode) ...[
        const SizedBox(height: 16),
        TextField(
          controller: _passcode,
          enabled: !_busy,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => setState(() {}),
          decoration:
              InputDecoration(isDense: true, labelText: l.passcodeLabel),
        ),
      ],
      const SizedBox(height: 16),
      ShieldNote(found.isNotebook
          ? (found.needsApproval && !found.needsPasscode && who != null
              ? l.serverShareAskNote(who)
              : l.serverShareKeptOn)
          : !found.needsApproval
              ? l.serverKeptOn(found.orgName)
              : who != null
                  ? l.serverAskNote(who, found.orgName)
                  : l.serverAskNoteAdmin(found.orgName)),
      _errorNote(),
    ];
    final actions = <Widget>[
      TextButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                    _step = _Step.code;
                    _error = null;
                  }),
          child: Text(l.commonBack)),
      FilledButton(
          onPressed: _busy ||
                  (!found.isDevice && _name.text.trim().isEmpty) ||
                  (found.needsPasscode && _passcode.text.trim().isEmpty)
              ? null
              : _ask,
          child: Text(found.needsApproval && !found.needsPasscode
              ? l.serverAsk
              : l.serverJoinButton)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Whether the device that made the code is this person's.
  _StepParts _personStep(L l) {
    final old = _old!;
    final title = l.joinAreYou(old.person);
    final body = <Widget>[
      _line(old, l.joinPersonsDevice(old.person)),
      const SizedBox(height: 16),
      Text(l.joinActsAs(old.person, old.server),
          style: OnoteType.ui.copyWith(height: 1.45)),
      const SizedBox(height: 12),
      ShieldNote(l.joinSomeoneElses),
      _errorNote(),
    ];
    final actions = <Widget>[
      TextButton(
          onPressed: _busy ? null : _leaveDevice,
          child: Text(l.commonCancel)),
      FilledButton(
          onPressed: _busy ? null : _iAm,
          child: Text(l.joinIAm(old.person))),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Waiting for the other device to say yes.
  _StepParts _deviceStep(L l) {
    final old = _old!;
    final title = l.joinWaitTitle(old.card.name);
    final body = <Widget>[
      _line(old, l.joinPersonsDevice(old.person)),
      const SizedBox(height: 16),
      _waitingLine(l.joinWaitBody(old.card.name), still: widget.debugWaiting),
      _errorNote(),
    ];
    final actions = <Widget>[
      TextButton(
          onPressed: _joining ? null : _leaveDevice,
          child: Text(l.commonCancel)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Waiting for the browser to finish signing in.
  _StepParts _signinStep(L l) {
    final title = l.serverSignInTitle;
    final body = <Widget>[
      _waitingLine(l.serverSignInBody, still: widget.debugSigningIn),
      _errorNote(),
    ];
    final actions = <Widget>[
      TextButton(
          onPressed:
              _signIn == null ? null : () => PlatformOpen.url(_signIn!.url),
          child: Text(l.serverSignInAgain)),
      const Spacer(),
      TextButton(
          onPressed: () => setState(() {
                _signIn = null;
                _appSignIn++;
                _step = _Step.code;
              }),
          child: Text(l.commonCancel)),
    ];
    return (title: title, body: body, actions: actions);
  }

  /// Waiting for someone to let this person in.
  _StepParts _waitingStep(L l) {
    final found = _found!;
    final who = found.approver;
    final title = who != null ? l.serverWaitingFor(who) : l.serverWaiting;
    final at = clockIn(l, _askedAt!);
    final body = <Widget>[
      _waitingLine(l.serverAskedAt(found.title, at), still: widget.debugWaiting),
      const SizedBox(height: 12),
      Text(l.serverWaitingBody, style: OnoteType.ui.copyWith(
                  height: 1.45, color: context.surfaces.textSecondary)),
      _errorNote(),
    ];
    final actions = <Widget>[
      TextButton(
          onPressed: _busy ? null : _withdraw,
          child: Text(l.serverWithdraw)),
      const Spacer(),
      FilledButton(
          onPressed: () => Navigator.pop(context,
              (title: found.title, waiting: _account, opened: null)),
          child: Text(l.commonClose)),
    ];

    return (title: title, body: body, actions: actions);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final (:title, :body, :actions) = switch (_step) {
      _Step.code => _codeStep(l),
      _Step.details => _detailsStep(l),
      _Step.person => _personStep(l),
      _Step.device => _deviceStep(l),
      _Step.signin => _signinStep(l),
      _Step.waiting => _waitingStep(l),
    };
    return AlertDialog(
      title: Text(title),
      content: DialogBody(
        width: 440,
        children: body,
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
