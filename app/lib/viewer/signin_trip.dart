/// **The trip to Google or Microsoft and back** (docs/server/27). A browser
/// page cannot listen for the end of a sign-in the way the app does, so the
/// page itself goes to the provider and comes back to `/web/#signin=<secret>`.
///
/// What it needs to be itself again on the way back is kept in this tab's
/// session storage (gone when the tab closes, never shared with another tab):
/// the device's key seed, which sign-in it began, and whether to remember the
/// browser. A link forwarded to somebody else ends on their page, which has
/// none of this, so the secret in it opens nothing.
library;

import 'dart:convert';

import 'package:web/web.dart' as web;

import '../core/secret_store.dart';
import '../sync/server_account.dart';
import 'viewer_gate.dart';

const _tripKey = 'openote.signin';

/// Keeps what the page needs, then sends it to [signIn]'s provider address.
Future<void> goToProvider(ServerSignIn signIn, {required bool remember}) async {
  final seed = SecretStore.sessionSnapshot()[ServerAccount.keyName(signIn.org)];
  if (seed == null) return;
  web.window.sessionStorage.setItem(
      _tripKey,
      jsonEncode({
        'org': signIn.org,
        'device': signIn.deviceId,
        'attempt': signIn.id,
        'seed': seed,
        'remember': remember,
      }));
  web.window.location.href = signIn.url;
}

/// The trip this tab began, taken out of storage (it is used once), or null.
/// The key goes back where the app finds it; [secret] is from the address.
ViewerReturn? takeTrip(String secret) {
  final raw = web.window.sessionStorage.getItem(_tripKey);
  web.window.sessionStorage.removeItem(_tripKey);
  if (raw == null || secret.isEmpty) return null;
  try {
    final j = jsonDecode(raw);
    if (j is! Map) return null;
    final org = j['org'],
        device = j['device'],
        attempt = j['attempt'],
        seed = j['seed'];
    if (org is! String ||
        device is! String ||
        attempt is! String ||
        seed is! String) {
      return null;
    }
    if (!RegExp(r'^[0-9a-f-]{36}$').hasMatch(org)) return null;
    return ViewerReturn(
        org: org,
        device: device,
        attempt: attempt,
        secret: secret,
        remember: j['remember'] == true);
  } catch (_) {
    return null;
  }
}

/// The seed to put back in the key store for [takeTrip]'s answer, read before
/// the store exists (it is made with it): see `main_viewer.dart`.
Map<String, String> tripSeed() {
  final raw = web.window.sessionStorage.getItem(_tripKey);
  if (raw == null) return const {};
  try {
    final j = jsonDecode(raw);
    if (j is Map && j['org'] is String && j['seed'] is String) {
      return {ServerAccount.keyName(j['org'] as String): j['seed'] as String};
    }
  } catch (_) {}
  return const {};
}
