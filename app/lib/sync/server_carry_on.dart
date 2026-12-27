/// **Carries a server's setup on from wherever it stopped**, whatever the
/// connection did: the same call finishes a server that is waiting for its
/// setup, joins one the setup made, and gets back into one whose first
/// answer was lost, using the recovery code this device made.
///
/// A step is only ever tried again, never taken as done without proof:
///  * not reaching the server leaves everything as it was;
///  * a server found already set up is this one only when its recovery code
///    (made here, shown to the person, kept) is accepted;
///  * the recovery code changes each time it is used, so the new one is
///    handed to [CarryOn.kept] before anything else is done with it.
library;

import 'server_client.dart';
import 'server_setup.dart';

/// What a carried-on setup ended with.
class CarriedOn<T> {
  CarriedOn(this.joined, this.newRecoveryCode);

  /// What joining gave (the account).
  final T joined;

  /// A recovery code that replaced the one this device made, which the
  /// person must now keep; null when the first one still stands.
  final String? newRecoveryCode;
}

class CarryOn {
  CarryOn(
      {required this.address,
      required this.setupCode,
      required this.recoveryCode,
      required this.kind,
      required this.name,
      required this.adminName,
      required this.locale,
      required this.together,
      this.clientFor});

  String address;

  /// The one-time setup code; null when it is not known (then only the
  /// recovery code can carry on a server already set up).
  String? setupCode;

  /// The recovery code now in force.
  String recoveryCode;
  final ServerKind kind;
  final String name, adminName, locale;
  final bool together;
  final ServerClient Function(String origin)? clientFor;

  /// The first admin's sign-in code, from the setup, until it is used.
  String? _signIn;

  /// The recovery code that replaced the first, once one has.
  String? _fresh;

  /// Whether the setup request went out: its answer may have been lost.
  bool _asked = false;

  /// Told each new recovery code before it is used for anything else, so it
  /// can be kept on this device at once.
  Future<void> Function(String recoveryCode)? kept;

  static bool _codeGone(ServerProblem e) => const {
        'bad_code',
        'not_found',
        'code_closed',
        'wrong_code',
      }.contains(e.code);

  /// Runs what is left. Throws [ServerProblem] (`offline` and the like are
  /// tried again by calling this again).
  Future<CarriedOn<T>> run<T>(
      Future<T> Function(String address, String code) join) async {
    if (_signIn == null) {
      try {
        final s = await ServerSetup.at(address, clientFor: clientFor);
        final code = setupCode;
        if (code == null) throw ServerProblem('bad_setup_code');
        await s.checkCode(code);
        _asked = true;
        final done = await s.finish(
            code: code,
            kind: kind,
            name: name,
            adminName: adminName,
            recoveryCode: recoveryCode,
            locale: locale,
            together: together,
            autoUpdate: true);
        _signIn = done.code;
        address = done.address;
      } on ServerProblem catch (e) {
        // Already set up: by the first try, whose answer never came, or by
        // something else. The recovery code tells which.
        if (e.code != 'already_set_up') rethrow;
      }
    }
    final code = _signIn;
    if (code != null) {
      try {
        final joined = await join(address, code);
        return CarriedOn(joined, _fresh);
      } on ServerProblem catch (e) {
        if (!_codeGone(e)) rethrow;
        // The server took the code but the answer never came back.
        _signIn = null;
      }
    }
    final old = recoveryCode;
    final r = await ServerSetup.recover(address, recoveryCode,
        clientFor: clientFor);
    recoveryCode = r.recoveryCode;
    _fresh = r.recoveryCode;
    await kept?.call(r.recoveryCode);
    // Kept: a repeat of the call is not needed any more.
    RecoveryRetry.done(old);
    address = r.address;
    // Kept until it is used: joining may fail again, and this code is not
    // asked for twice.
    _signIn = r.code;
    final joined = await join(address, r.code);
    return CarriedOn(joined, _fresh);
  }

  /// Whether the setup request has gone out (the answer may not have come).
  bool get asked => _asked;
}
