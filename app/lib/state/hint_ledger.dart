/// When a one-line hint may be shown, so that hints stay rare.
///
/// A hint is tied to one action the person has just taken (taking back an
/// automatic capital, say), never to time or to a screen. Each hint has a key.
/// The rule is the same for all of them, and lives here once:
///
///  * the first time the action happens, show the hint;
///  * after that, show it once more, only when the person has done the action
///    [kRepeatAfter] times in a row without a break;
///  * then never again, and never again at all once the hint's button was used.
///
/// "In a row" is counted by the caller telling the ledger about each time the
/// action *could* have happened ([chance]) and each time it did ([taken]): a
/// chance that is not taken breaks the run. How many hints have been shown is
/// kept (so a restart does not bring them back); the run is not, because a run
/// that spans a restart is not "in a row" to the person.
library;

/// The hint offered when an automatic capital is taken back.
const String kHintCapitals = 'autoCapitalize';

/// The second showing waits for this many in a row (owner, 8 December: "about
/// 10").
const int kRepeatAfter = 10;

/// The most times any hint is shown.
const int kHintMaxShown = 2;

/// Where the count of showings is kept, in the settings.
const String kHintSettingKey = 'hintsShown';

class HintLedger {
  HintLedger(
      {required Object? Function(String key) read,
      required void Function(String key, Object value) write})
      : _write = write {
    final stored = read(kHintSettingKey);
    if (stored is Map) {
      for (final e in stored.entries) {
        final v = e.value;
        if (e.key is String && v is int && v >= 0) _shown[e.key as String] = v;
      }
    }
  }

  final void Function(String key, Object value) _write;
  final Map<String, int> _shown = {};
  final Map<String, int> _run = {};
  final Set<String> _open = {};

  /// How many times [hint] has been shown.
  int shown(String hint) => _shown[hint] ?? 0;

  /// The action could have been taken just now (an automatic capital was put
  /// in). If the last chance was not taken, the run is over.
  void chance(String hint) {
    if (_open.contains(hint)) _run[hint] = 0;
    _open.add(hint);
  }

  /// The action was taken: the person undid it. True when the hint should be
  /// shown now, and then it counts as shown.
  bool taken(String hint) {
    _open.remove(hint);
    final run = (_run[hint] ?? 0) + 1;
    _run[hint] = run;
    final n = shown(hint);
    final show = n == 0 || (n < kHintMaxShown && run >= kRepeatAfter);
    if (!show) return false;
    _run[hint] = 0;
    _setShown(hint, n + 1);
    return true;
  }

  /// The hint's button was used: it has done its job.
  void answered(String hint) => _setShown(hint, kHintMaxShown);

  void _setShown(String hint, int n) {
    _shown[hint] = n;
    _write(kHintSettingKey, Map<String, int>.of(_shown));
  }
}
