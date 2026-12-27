/// Passcode-gating a page, section or section group **inside Openote**.
///
/// # Read this before touching it: what this is, and what it is not
///
/// This is a **lock on the app's own doors, not on the file**. It stops the
/// person who picks up your unlocked laptop from reading a page. It does
/// **nothing whatsoever** against anyone who has the `.onote` file: the notes
/// stay in plaintext in a documented SQLite container that any SQLite browser
/// opens in seconds, and in plaintext in the op log that syncs to your cloud
/// folder. Copy the file to another machine and every "protected" page is
/// readable with no passcode involved.
///
/// That limitation is not hidden from the user. It is stated in the dialog
/// that sets a passcode, before the first page is ever locked, in those words.
/// A padlock that lies about what it protects is worse than no padlock,
/// because someone will trust it with something that matters.
///
/// [ADR-0008](../../docs/adr/ADR-0008-page-protection.md) designs the real
/// thing — encryption at rest, node-level, reaching the op log — and explains
/// why a gate alone cannot be called security. This file is the interim answer
/// to "just basic password protection in app at a minimum would be fine too
/// for now", built deliberately and labelled honestly, not a substitute for
/// that work.
///
/// # Why the passcode is still hashed
///
/// It buys nothing against the file-level attacker above — they never see the
/// prompt. It is done because people reuse passcodes, and writing someone's
/// reused passcode into a plaintext JSON file on disk would be a genuine harm
/// this feature has no business causing, quite separate from whether the gate
/// works.
///
/// The hash is PBKDF2-HMAC-SHA256 with a per-record salt and a stored
/// iteration count, so the count can be raised later. Records made before
/// that (no `algo` key) are still checked the old way and are upgraded the
/// next time the right passcode is typed. Argon2id belongs with the
/// encryption in ADR-0008, where a derived key guards real content.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show Hmac, sha256;

import '../model/models.dart';
import '../core/bytes.dart' show sha256Hex;

/// How long an unlock lasts.
enum UnlockPolicy {
  /// Every time the page is opened.
  always('always', null),

  tenMinutes('10m', Duration(minutes: 10)),

  oneHour('1h', Duration(hours: 1)),

  /// Until Openote exits. Nothing is persisted, so this is simply the absence
  /// of an expiry within a session.
  session('session', null);

  const UnlockPolicy(this.id, this.duration);

  final String id;

  /// Null for [always] (never cached) and [session] (cached with no expiry).
  final Duration? duration;

  static UnlockPolicy fromId(String? id) =>
      UnlockPolicy.values.firstWhere((p) => p.id == id,
          orElse: () => UnlockPolicy.session);
}

/// What is stored for one protected node.
///
/// Lives in `workspace.json`, which is LOCAL and never synced — the same place
/// the app keeps which page you had open. That is the honest home for it: the
/// protection is a property of this installation's UI, not of the notebook, so
/// it does not travel with a copied `.onote` and must not pretend to.
class ProtectionRecord {
  const ProtectionRecord({
    required this.salt,
    required this.hash,
    required this.policy,
    required this.createdAt,
    this.algo,
    this.iterations,
  });

  /// `pbkdf2-sha256`, or null for a record made before the slow hash.
  final String? algo;
  final int? iterations;

  bool get isLegacy => algo == null;

  final String salt;
  final String hash;
  final UnlockPolicy policy;
  final int createdAt;

  Map<String, dynamic> toJson() => {
        'salt': salt,
        'hash': hash,
        'policy': policy.id,
        'createdAt': createdAt,
        if (algo != null) 'algo': algo,
        if (iterations != null) 'iter': iterations,
      };

  static ProtectionRecord? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final m = raw.cast<String, dynamic>();
    final salt = m['salt'] as String?;
    final hash = m['hash'] as String?;
    if (salt == null || hash == null) return null;
    return ProtectionRecord(
      salt: salt,
      hash: hash,
      policy: UnlockPolicy.fromId(m['policy'] as String?),
      createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
      algo: m['algo'] as String?,
      iterations: (m['iter'] as num?)?.toInt(),
    );
  }

  bool matches(String passcode) {
    // An algorithm this build does not know can never match, so a newer
    // record is refused rather than guessed at.
    if (algo != null && algo != _algo) return false;
    final d = algo == null
        ? _digest(passcode, salt)
        : _pbkdf2Hex(passcode, salt, iterations ?? _iterations);
    return _sameText(d, hash);
  }

  /// The same record in the current format. Call only after [matches] was
  /// true, since it needs the passcode. Same salt and policy.
  ProtectionRecord upgraded(String passcode) => ProtectionRecord(
        salt: salt,
        hash: _pbkdf2Hex(passcode, salt, _iterations),
        policy: policy,
        createdAt: createdAt,
        algo: _algo,
        iterations: _iterations,
      );
}

const _algo = 'pbkdf2-sha256';

/// The count is
/// stored per record so it can go up again.
const _iterations = 150000;

bool _sameText(String a, String b) {
  if (a.length != b.length) return false;
  var x = 0;
  for (var i = 0; i < a.length; i++) {
    x |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return x == 0;
}

/// PBKDF2 (RFC 8018) with HMAC-SHA256, one 32-byte block, built on the
/// `crypto` package's HMAC. Checked against published test vectors.
String pbkdf2Sha256Hex(String passcode, String salt, int iterations) =>
    _pbkdf2Hex(passcode, salt, iterations);

String _pbkdf2Hex(String passcode, String salt, int iterations) {
  final mac = Hmac(sha256, utf8.encode(passcode));
  var u = mac.convert([...utf8.encode(salt), 0, 0, 0, 1]).bytes;
  final t = List<int>.from(u);
  for (var i = 1; i < iterations; i++) {
    u = mac.convert(u).bytes;
    for (var j = 0; j < t.length; j++) {
      t[j] ^= u[j];
    }
  }
  return t.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
}

/// Build a record for a new passcode. The passcode itself is never returned,
/// stored, or logged.
ProtectionRecord newProtection(String passcode, UnlockPolicy policy) {
  final salt = _randomSalt();
  return ProtectionRecord(
    salt: salt,
    hash: _pbkdf2Hex(passcode, salt, _iterations),
    policy: policy,
    createdAt: DateTime.now().millisecondsSinceEpoch,
    algo: _algo,
    iterations: _iterations,
  );
}

/// 16 random bytes, hex. `Random.secure()` rather than `Random()`: a
/// predictable salt would let one precomputed table cover every Openote user,
/// which is the only thing the salt is here to prevent.
String _randomSalt() {
  final r = Random.secure();
  final b = Uint8List.fromList(List.generate(16, (_) => r.nextInt(256)));
  return b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
}

String _digest(String passcode, String salt) =>
    sha256Hex(Uint8List.fromList(utf8.encode('$salt:$passcode')));

/// **Which passcode, if any, covers each node of one notebook** — the walk
/// behind the app's own gate (`AppState.governingNode`) and the AI helpers'
/// one (`api/mcp_tools.dart`).
///
/// One walk for both because the rule has a trap in it that has been fallen
/// into once already, and two copies would be two chances to fall into it
/// again: the app and the AI's door must never disagree about which pages a
/// passcode covers.
///
/// [nodes] are one notebook's, in navigator (position) order, which is the
/// order subpage nesting is read from. [isProtected] says whether a passcode
/// sits on a node itself.
class ProtectionTree {
  ProtectionTree(this._nodes, this._isProtected)
      : _byId = {for (final n in _nodes) n.id: n};

  final List<TreeNode> _nodes;
  final bool Function(String nodeId) _isProtected;
  final Map<String, TreeNode> _byId;

  /// A section's pages in order, with each one's index — built the first
  /// time a subpage in that section is asked about, so a tree asked one
  /// question costs what the walk always cost, and one asked a hundred
  /// (the AI door, filtering a whole notebook) costs little more.
  final Map<String, (List<TreeNode>, Map<String, int>)> _sections = {};

  /// The nearest protected node at or above [nodeId] — the one whose
  /// passcode governs it — or null when nothing above it is protected.
  ///
  /// Walking UP rather than marking descendants is what makes protection
  /// apply to pages added to a locked section later, without any
  /// bookkeeping.
  String? governing(String nodeId) {
    String? cur = nodeId;
    // Bounded: a corrupt parent cycle must not hang the page-open path.
    for (var i = 0; cur != null && i < 64; i++) {
      if (_isProtected(cur)) return cur;
      cur = _parentOf(_byId[cur]);
    }
    return null;
  }

  /// The node one step up the hierarchy the USER sees.
  ///
  /// For everything except a sub-page that is `parentId`. A sub-page is the
  /// exception, and it is why locking a page did not lock the pages indented
  /// beneath it: sub-pages are not children in the data model at all. Every
  /// page's `parentId` is its SECTION — `makeSubpageOf` sets
  /// `parentId = target.parentId` — and the nesting the navigator draws is
  /// [TreeNode.level] plus position order. So walking `parentId` from a
  /// sub-page steps straight past its parent page to the section, and a
  /// passcode on the parent governs nothing.
  ///
  /// The rule here is the one the rest of the app already uses for exactly
  /// this relationship (`sidebar._pageEntriesFor`, `sortSection`): a page's
  /// parent is the nearest PRECEDING page in the section, in position order,
  /// with a strictly smaller level.
  String? _parentOf(TreeNode? n) {
    if (n == null) return null;
    if (n.kind != NodeKind.page || n.level == 0) return n.parentId;
    final (siblings, at) = _sectionOf(n.parentId ?? '');
    final i = at[n.id];
    // Not found: an id from another notebook, or nodes mid-reload. Falling
    // back to parentId keeps the walk terminating on something real.
    if (i == null) return n.parentId;
    for (var j = i - 1; j >= 0; j--) {
      if (siblings[j].level < n.level) return siblings[j].id;
    }
    // Indented with nothing shallower above it — malformed, but a real state
    // an import can produce. The section still governs it.
    return n.parentId;
  }

  (List<TreeNode>, Map<String, int>) _sectionOf(String sectionId) =>
      _sections.putIfAbsent(sectionId, () {
        final pages = [
          for (final n in _nodes)
            if (n.kind == NodeKind.page && n.parentId == sectionId) n
        ];
        return (pages, {for (var i = 0; i < pages.length; i++) pages[i].id: i});
      });
}
