// Setting up a new Openote Server from the app (docs/server/14 §3.5): check
// the one-time setup code, make the recovery code here so it is shown before
// anything is sent, set the server up, and hand back the first admin's
// sign-in code, which the app then joins with as any device does.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;

import '../core/secret_store.dart';

import 'server_client.dart';
import 'server_wire.dart' show serverOrigin;

/// The letters of every code (server `auth/codes.ts`): no 0, O, 1, I or L.
const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/// 24 characters, shown as six groups of four. Made on this device, from its
/// secure random source, so it never has to be read back from the server.
String newRecoveryCode([Random? random]) {
  final r = random ?? Random.secure();
  final chars =
      List.generate(24, (_) => _alphabet[r.nextInt(_alphabet.length)]);
  final s = chars.join();
  return [for (var i = 0; i < 24; i += 4) s.substring(i, i + 4)].join('-');
}

/// This device's time zone as an IANA name, for when the server does things
/// at a set hour. Read from what the system says outright (`TZ`, or where
/// `/etc/localtime` points); otherwise the current offset as `Etc/GMT±n`
/// when it is whole hours, or `UTC`. Never a name guessed from an
/// abbreviation.
String deviceTimeZone(
    {Map<String, String>? env, String? localtimeLink, Duration? offset}) {
  final ok = RegExp(r'^[A-Za-z0-9_+\-/]{1,64}$');
  final tz = (env ?? Platform.environment)['TZ']?.replaceFirst(':', '');
  if (tz != null && tz.contains('/') && ok.hasMatch(tz)) return tz;
  String? link = localtimeLink;
  if (link == null && !Platform.isWindows) {
    try {
      link = Link('/etc/localtime').targetSync();
    } on FileSystemException {
      link = null;
    }
  }
  final i = link?.indexOf('zoneinfo/') ?? -1;
  if (link != null && i >= 0) {
    final name = link.substring(i + 'zoneinfo/'.length);
    if (name.contains('/') && ok.hasMatch(name)) return name;
  }
  final o = offset ?? DateTime.now().timeZoneOffset;
  if (o.inMinutes % 60 != 0) return 'UTC';
  final h = o.inHours;
  // IANA's Etc zones count the other way: UTC+10 is Etc/GMT-10.
  return h == 0 ? 'UTC' : 'Etc/GMT${h > 0 ? '-' : '+'}${h.abs()}';
}

/// The kinds of server the app sets up.
enum ServerKind { personal, organisation }

class ServerSetup {
  ServerSetup._(this.client);

  /// A server at [address] that is waiting to be set up. Throws
  /// [ServerProblem]: `bad_address`, `already_set_up`, or the server's own.
  static Future<ServerSetup> at(String address,
      {ServerClient Function(String origin)? clientFor}) async {
    final origin = serverOrigin(address);
    if (origin == null) throw ServerProblem('bad_address');
    final c = (clientFor ?? ServerClient.new)(origin);
    final about = await c.discover();
    if (about['state'] != 'setup') throw ServerProblem('already_set_up');
    return ServerSetup._(c);
  }

  /// [at] and [checkCode] for a server only just put at a new address. Such
  /// an address answers from some places before others for its first moments,
  /// so one good answer can be followed by none (seen on a real tunnel):
  /// not reaching it, or an error page from what stands in front of it, is
  /// tried again for [wait]. Any other answer is taken at its word at once.
  static Future<ServerSetup> atNew(String address, String code,
      {ServerClient Function(String origin)? clientFor,
      Duration wait = const Duration(minutes: 1),
      Duration every = const Duration(seconds: 2)}) async {
    final end = DateTime.now().add(wait);
    while (true) {
      try {
        final s = await at(address, clientFor: clientFor);
        await s.checkCode(code);
        return s;
      } on ServerProblem catch (e) {
        final notYet = e.offline || e.code == 'busy';
        if (!notYet || DateTime.now().isAfter(end)) rethrow;
      }
      await Future<void>.delayed(every);
    }
  }

  final ServerClient client;
  String get origin => client.origin;

  /// Throws `bad_setup_code` when [code] is not this server's setup code.
  Future<void> checkCode(String code) async {
    final bool works;
    try {
      works = await client.setupCodeWorks(code.trim());
    } on ServerProblem catch (e) {
      if (e.code == 'not_found') throw ServerProblem('already_set_up');
      rethrow;
    }
    if (!works) throw ServerProblem('bad_setup_code');
  }

  /// Sets the server up. Returns the address it gives for itself and the
  /// first admin's sign-in code, to join with.
  Future<({String address, String code})> finish({
    required String code,
    required ServerKind kind,
    required String name,
    required String adminName,
    required String recoveryCode,
    String? timeZone,
    String locale = 'en-AU',
    bool autoUpdate = true,
    bool together = false,
  }) async {
    final Map<String, dynamic> a;
    try {
      a = await client.setup({
        'code': code.trim(),
        'kind': kind.name,
        'name': name.trim(),
        'adminName': adminName.trim(),
        'timeZone': timeZone ?? deviceTimeZone(),
        'locale': locale,
        // Left out, the server takes it as off: say it either way.
        'updatesAuto': autoUpdate,
        // Members of an organisation see each other's work and share links.
        'together': together,
        'updatesTime': '03:00',
        'recoveryCode': recoveryCode,
        'saved': true,
      });
    } on ServerProblem catch (e) {
      if (e.code == 'not_found') throw ServerProblem('already_set_up');
      if (e.code == 'forbidden') throw ServerProblem('bad_setup_code');
      rethrow;
    }
    final address = a['address'], short = a['code'];
    if (address is! String || short is! String) {
      throw ServerProblem('bad_answer');
    }
    return (address: address, code: short);
  }

  /// **Gets back into a server with its recovery code** (the recovery code
  /// is the one way in when no device is left, and the way a half-made
  /// setup is carried on when its first answer was lost). Returns a sign-in
  /// code for this device and the NEW recovery code, which replaces the one
  /// given at once: the caller keeps it before doing anything else.
  /// Throws [ServerProblem]: `bad_recovery_code` for a code that is not one
  /// or not this server's, `bad_address`, or the server's own.
  static Future<({String address, String code, String recoveryCode})> recover(
      String address, String recoveryCode,
      {ServerClient Function(String origin)? clientFor}) async {
    final origin = serverOrigin(address);
    if (origin == null) throw ServerProblem('bad_address');
    final given = normaliseRecoveryCode(recoveryCode);
    if (given == null) throw ServerProblem('bad_recovery_code');
    final Map<String, dynamic> a;
    try {
      a = await (clientFor ?? ServerClient.new)(origin)
          .recover(given, await RecoveryRetry.nextFor(given));
    } on ServerProblem catch (e) {
      if (e.code == 'forbidden') throw ServerProblem('bad_recovery_code');
      rethrow;
    }
    final code = a['code'], fresh = a['recoveryCode'];
    if (code is! String || fresh is! String) {
      throw ServerProblem('bad_answer');
    }
    return (address: origin, code: code, recoveryCode: fresh);
  }
}

/// A recovery code as typed (any case, with or without dashes or spaces) in
/// its one true form, six groups of four; null when it cannot be one.
String? normaliseRecoveryCode(String typed) {
  final s = typed.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
  if (!RegExp('^[$_alphabet]{24}\$').hasMatch(s)) return null;
  return [for (var i = 0; i < 24; i += 4) s.substring(i, i + 4)].join('-');
}

/// **The new recovery code of a recovery in flight**, kept on this device
/// before it is sent, so a retry (after a dropped connection, a closed
/// window or a restart) sends the same pair and the server answers it again
/// instead of finding the old code spent. Held in the device's password
/// storage (memory only where it has none) and forgotten a day on, like the
/// server forgets it, or when [done] is told the new code is kept.
abstract final class RecoveryRetry {
  static final Map<String, String> _memory = {};
  static const _day = Duration(hours: 24);

  // stays-english: the entry's name in the password storage
  static String _name(String old) =>
      'openote.recovery-next.${crypto.sha256.convert(utf8.encode(old)).toString().substring(0, 24)}';

  /// The new code for a recovery with [old] (in its normal form): the one
  /// already kept for it, or a new one, kept now.
  static Future<String> nextFor(String old) async {
    final name = _name(old);
    final text = SecretStore.read(name) ?? _memory[name];
    if (text != null) {
      try {
        final j = jsonDecode(text);
        final at = DateTime.fromMillisecondsSinceEpoch(j['at'] as int);
        if (j is Map &&
            j['next'] is String &&
            DateTime.now().difference(at) < _day) {
          return j['next'] as String;
        }
      } on Object {
        // An entry that cannot be read is no entry.
      }
    }
    final next = newRecoveryCode();
    final value = jsonEncode(
        {'next': next, 'at': DateTime.now().millisecondsSinceEpoch});
    _memory[name] = value;
    await SecretStore.write(name, value);
    return next;
  }

  /// The new code has been kept by the person or this device.
  static void done(String old) {
    final name = _name(normaliseRecoveryCode(old) ?? old);
    _memory.remove(name);
    SecretStore.delete(name);
  }
}
