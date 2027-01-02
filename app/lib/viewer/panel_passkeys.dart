/// Passkeys on the page that manages a server, with the one thing the browser
/// does not do itself: some refuse to ask unless it follows a press closely,
/// and a slow connection in between is enough to lose that. Then a small
/// dialog asks for a fresh one (docs/server/31).
library;

import '../sync/passkeys.dart';

class PromptedPasskeys implements Passkeys {
  const PromptedPasskeys(this._browser, this._press);
  final Passkeys _browser;

  /// Asks for a press; false when it was cancelled.
  final Future<bool> Function({required bool adding}) _press;

  @override
  bool get ready => _browser.ready;

  Future<void> _pressed({required bool adding}) async {
    if (!ready && !await _press(adding: adding)) throw PasskeyNotUsed();
  }

  @override
  Future<Map<String, String>> use(String challenge, List<String> ids) async {
    await _pressed(adding: false);
    return _browser.use(challenge, ids);
  }

  @override
  Future<Map<String, String>> make(Map<String, dynamic> start) async {
    await _pressed(adding: true);
    return _browser.make(start);
  }
}
