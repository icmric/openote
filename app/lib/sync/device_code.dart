/// The code that adds a device (docs/server/28-your-devices.md): nine
/// characters, shown `K7Q-4XH-9TP`.
///
/// Made on the device already here, never by a server. The first three find
/// the waiting device and are the only ones a server is told. The next five
/// are the secret the two devices prove to each other. The last is a check
/// character, so a typing mistake is caught here, before anything is sent.
///
/// **A whole code must never leave this device.** Whoever holds the secret
/// letters can stand between the two devices, so a code of this shape goes
/// only to the pairing, and never to a lookup, whatever a server answers.
library;

import 'dart:math' show Random;

const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

class DeviceCode9 {
  const DeviceCode9._(this.locator, this.secret);

  /// What a server is told.
  final String locator;

  /// What no server is told.
  final String secret;

  String get shown {
    final all = '$locator$secret${_check('$locator$secret')}';
    return '${all.substring(0, 3)}-${all.substring(3, 6)}-${all.substring(6)}';
  }

  /// A new one. Both parts have a letter, so that no typing slip in one makes
  /// something that looks like a join code of digits.
  factory DeviceCode9.make([Random? random]) {
    final r = random ?? Random.secure();
    String some(int n) {
      for (;;) {
        final s = [for (var i = 0; i < n; i++) _alphabet[r.nextInt(31)]].join();
        if (s.contains(RegExp('[A-Z]'))) return s;
      }
    }

    return DeviceCode9._(some(3), some(5));
  }

  /// The code in [typed], or null when it is not a whole one.
  static DeviceCode9? parse(String typed) {
    final raw = strip(typed);
    if (!looksWhole(typed) || _check(raw.substring(0, 8)) != raw[8])
      return null;
    return DeviceCode9._(raw.substring(0, 3), raw.substring(3, 8));
  }

  /// Nine characters of the code alphabet, right or mistyped.
  static bool looksWhole(String typed) =>
      RegExp('^[$_alphabet]{9}\$').hasMatch(strip(typed));

  static String strip(String typed) =>
      typed.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  /// 31 is prime, so one wrong character, or two neighbours swapped, always
  /// changes it.
  static String _check(String eight) {
    var sum = 0;
    for (var i = 0; i < 8; i++) {
      sum += (i + 1) * _alphabet.indexOf(eight[i]);
    }
    return _alphabet[sum % 31];
  }
}
