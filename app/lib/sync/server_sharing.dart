// Sharing one notebook (docs/server/14 §3.2, §3.3; roles, docs/server/30):
// its two share codes, who has it, who is waiting, and taking it back. Every
// call needs `manage` of the notebook, which only its owner has.
import '../model/models.dart' show NotebookRef;
import 'server_account.dart';
import 'server_client.dart' show ServerProblem;

class ShareCode {
  ShareCode.fromJson(Map j)
      : id = j['id'] as String? ?? '',
        short = j['short'] as String? ?? '',
        level = j['level'] as String? ?? 'read',
        open = j['mode'] == 'open',
        link = j['link'] as String?,
        ends = (j['expires'] as num?)?.toInt(),
        ended = j['state'] == 'expired',
        passcode = j['passcode'] as String?;
  final String id;

  /// The link with its secret, as the server gives it to the notebook's
  /// managers: null for a code made before links had one.
  final String? link;

  /// When the link ends (milliseconds since 1970), or null for never.
  final int? ends;

  /// The end has passed: nobody new gets in with it.
  final bool ended;

  /// The passcode, as the server shows it to the notebook's managers; null
  /// when the link has none.
  final String? passcode;

  /// As the server shows it (`ABCD-EFGH`).
  final String short;

  /// `read` or `write`.
  final String level;

  /// Anyone with the code gets in, without the owner letting them in.
  final bool open;
}

class SharePerson {
  SharePerson.fromJson(Map j)
      : id = j['person'] as String? ?? '',
        name = j['name'] as String? ?? '',
        level = j['level'] as String? ?? 'read',
        owner = j['owner'] == true,
        web = j['web'] == true;
  final String id;
  final String name;

  /// Has a web browser signed in (the viewer, docs/server/27).
  final bool web;

  /// `read`, `write`, or `manage` (the owner).
  final String level;
  final bool owner;
}

/// A role that has a notebook on an organisation's server: shared with it by
/// name, or through the collection the notebook is in (docs/server/30 §4).
class ShareRole {
  ShareRole.fromJson(Map j)
      : id = j['role'] as String? ?? '',
        name = j['name'] as String?,
        level = j['level'] as String? ?? 'read',
        agreed = j['agreed'] as String?,
        byCollection = j['via'] == 'collection';
  final String id;

  /// Null for a role the app has its own word for.
  final String? name;

  /// `read` or `write`.
  final String level;

  /// How far its owner has let it in. Less than [level], or null, while it
  /// waits for them.
  final String? agreed;
  final bool byCollection;

  bool get waits => agreed != level;
}

class ShareRequest {
  ShareRequest.fromJson(Map j)
      : id = j['id'] as String? ?? '',
        name = j['name'] as String? ?? '',
        level = j['level'] as String? ?? 'read',
        platform = j['platform'] as String? ?? '',
        at = DateTime.fromMillisecondsSinceEpoch(j['created'] as int? ?? 0);
  final String id;
  final String name;
  final String level;

  /// What kind of device asked, as the device says (`windows`, `android`...).
  final String platform;
  final DateTime at;
}

/// What the server said about the notebook's sharing, as one snapshot.
class ShareState {
  ShareState.fromJson(Map<String, dynamic> j)
      : codes = [
          for (final c in (j['codes'] as List? ?? const []))
            if (c is Map) ShareCode.fromJson(c)
        ],
        people = [
          for (final p in (j['people'] as List? ?? const []))
            if (p is Map) SharePerson.fromJson(p)
        ],
        roles = [
          for (final r in (j['roles'] as List? ?? const []))
            if (r is Map) ShareRole.fromJson(r)
        ],
        requests = [
          for (final r in (j['requests'] as List? ?? const []))
            if (r is Map) ShareRequest.fromJson(r)
        ],
        discover = j['discover'] is Map
            ? (
                level: (j['discover'] as Map)['level'] == 'write'
                    ? 'write'
                    : 'read',
                open: (j['discover'] as Map)['mode'] == 'open',
                audience: (j['discover'] as Map)['audience'] as String?
              )
            : null,
        web = j['web'] is Map
            ? (
                on: (j['web'] as Map)['on'] == true,
                allowed: (j['web'] as Map)['allowed'] == true,
                // A server that does not say is taken to have one.
                viewer: (j['web'] as Map)['viewer'] != false,
                watching: ((j['web'] as Map)['watching'] as num?)?.toInt() ?? 0
              )
            : null;

  /// Whether browsers may read this notebook, and whether the server lets
  /// anything be opened that way at all. Null from a server that has no web
  /// viewing, which hides the switch.
  final ({bool on, bool allowed, bool viewer, int watching})? web;

  /// Null when the notebook is private (only its codes let people in);
  /// otherwise how anyone already on the server joins it (14 §3.6).
  final ({String level, bool open, String? audience})? discover;

  final List<ShareCode> codes;
  final List<SharePerson> people;
  final List<ShareRequest> requests;
  final List<ShareRole> roles;

  ShareCode? codeFor(String level) =>
      codes.where((c) => c.level == level).firstOrNull;
}

/// This server is too old to find people: it needs an update first.
class ServerNeedsUpdate implements Exception {
  const ServerNeedsUpdate();
}

/// Someone already on the server who matches what was typed.
class FoundPerson {
  const FoundPerson(this.id, this.name, this.hint);
  final String id;
  final String name;

  /// Enough of their address to tell two people of one name apart (a***@x.org).
  final String? hint;
}

/// What the Share dialog does: [NotebookSharing] in the app, a fake in tests.
abstract interface class ShareActions {
  /// The server's address, which goes with a code when it is copied.
  String get address;

  /// This person's id on the server, to tell whether they own the notebook
  /// (only the owner gives or takes away *Can edit and share*). Null when not
  /// known, which is treated as not the owner.
  String? get me;

  /// Whether links and codes share it: a personal server. On an
  /// organisation's, people and roles are added by name.
  bool get links;

  /// The roles a notebook here can be shared with; none on a personal server.
  Future<List<({String id, String? name})>> roles();

  /// Gives everyone who holds [role] the notebook at [level], now and later.
  /// [setLevel] and [remove] take `role:` and its id for one that has it.
  Future<ShareState> addRole(String role, String level);

  /// The owner lets [role] in through the collection, as far as [level], or
  /// takes that back with null.
  Future<ShareState> agree(String role, String? level);
  Future<ShareState> load();
  Future<ShareState> makeCode(String level, {bool open = false});
  Future<ShareState> setLevel(String person, String level);

  /// People already on the server who match [text], among those this person
  /// may find, not yet in the notebook.
  Future<List<FoundPerson>> find(String text);

  /// Gives [person] (from [find]) the notebook at once, at [level].
  Future<ShareState> add(String person, String level);
  Future<ShareState> remove(String person);
  Future<ShareState> answer(String request, bool yes);
  Future<ShareState> stop();

  /// Private ([on] false) or findable by everyone on the server, joining at
  /// [level], let in at once when [open]. With [audience] (a team's id) only
  /// that team's people are told about it.
  Future<ShareState> setDiscover(bool on,
      {String level = 'read', bool open = false, String? audience});

  /// The teams this person may name as who finds a notebook; none on a server
  /// without teams.
  Future<List<({String id, String name})>> teams();

  /// Let people read the notebook in a web browser ([on]), or not.
  Future<ShareState> setWeb(bool on);

  /// When the link ends ([at]), or never when null. People already added stay.
  Future<ShareState> setEnds(DateTime? at);

  /// The link's passcode: `on`, `off`, or `new` (the old one and the
  /// browsers that used it stop).
  Future<ShareState> setPasscode(String how);
}

/// One notebook's sharing on [account]'s server. Each change answers with the
/// whole state again, read fresh, so the screen never shows a guess.
class NotebookSharing implements ShareActions {
  NotebookSharing(this.account, this.notebook);
  final ServerAccount account;

  /// The notebook's id on the server.
  final String notebook;

  @override
  String get address => account.origin;
  @override
  String? get me => account.person;
  @override
  bool get links => account.kind == 'personal';

  @override
  Future<List<({String id, String? name})>> roles() async {
    if (!account.hasRoles) return const [];
    final r = await account.manage('GET', '/api/v1/org/roles');
    return [
      for (final x in (r['items'] as List? ?? const []))
        if (x is Map && x['id'] is String)
          (id: x['id'] as String, name: x['name'] as String?)
    ];
  }

  @override
  Future<ShareState> addRole(String role, String level) async {
    await account
        .manage('POST', '$_n/people', body: {'role': role, 'level': level});
    return load();
  }

  @override
  Future<ShareState> agree(String role, String? level) async {
    // The server takes the whole list: what was agreed for the other roles is
    // read fresh and sent back as it was.
    final now = await load();
    // stays-english: an HTTP method, never shown
    await account.manage('PUT', '$_n/collection/agree', body: {
      'roles': [
        for (final r in now.roles)
          if (r.byCollection)
            if (r.id == role ? level : r.agreed case final String to)
              {'role': r.id, 'level': to}
      ]
    });
    return load();
  }

  String get _n => '/api/v1/notebooks/$notebook';

  @override
  Future<ShareState> load() async =>
      ShareState.fromJson(await account.manage('GET', '$_n/sharing'));

  /// A new code for [level] (`read` or `write`); the one there was stops.
  @override
  Future<ShareState> makeCode(String level, {bool open = false}) async {
    await account.manage('POST', '$_n/codes',
        body: {'level': level, 'mode': open ? 'open' : 'approve'});
    return load();
  }

  @override
  Future<ShareState> setLevel(String person, String level) async {
    // stays-english: an HTTP method, never shown
    await account.manage(
        // stays-english: an HTTP method, never shown
        'PATCH',
        '$_n/people/${Uri.encodeComponent(person)}',
        body: {'level': level});
    return load();
  }

  @override
  Future<List<FoundPerson>> find(String text) async {
    final Map<String, dynamic> r;
    try {
      r = await account.manage(
          'GET', '$_n/people/find?q=${Uri.encodeQueryComponent(text)}');
    } on ServerProblem catch (e) {
      // This notebook was just read, so a 404 here is a route the server does
      // not have yet.
      if (e.status == 404) throw const ServerNeedsUpdate();
      rethrow;
    }
    return [
      for (final x in (r['people'] as List? ?? const []))
        if (x is Map && x['person'] is String && x['name'] is String)
          FoundPerson(
              x['person'] as String, x['name'] as String, x['hint'] as String?)
    ];
  }

  @override
  Future<ShareState> add(String person, String level) async {
    await account
        .manage('POST', '$_n/people', body: {'person': person, 'level': level});
    return load();
  }

  @override
  Future<ShareState> remove(String person) async {
    await account.manage(
        'DELETE', '$_n/people/${Uri.encodeComponent(person)}');
    return load();
  }

  /// Let in ([yes]) or decline someone who asked with a code.
  @override
  Future<ShareState> answer(String request, bool yes) async {
    await account.manage(
        'POST', '/api/v1/org/requests/$request/${yes ? 'approve' : 'decline'}',
        body: const {});
    return load();
  }

  @override
  Future<ShareState> stop() async {
    await account.manage('POST', '$_n/stop-sharing', body: const {});
    return load();
  }

  @override
  Future<ShareState> setDiscover(bool on,
      {String level = 'read', bool open = false, String? audience}) async {
    await account.manage('PUT', '$_n/discover', body: {
      'discoverable': on,
      if (on) 'level': level,
      if (on) 'mode': open ? 'open' : 'approve',
      if (on && audience != null) 'audience': audience,
    });
    return load();
  }

  @override
  Future<List<({String id, String name})>> teams() async {
    if (account.kind == 'personal') return const [];
    final r = await account.manage('GET', '/api/v1/spaces');
    return [
      for (final x in (r['items'] as List? ?? const []))
        if (x is Map && x['id'] is String && x['state'] != 'deleted')
          (id: x['id'] as String, name: (x['name'] as String?) ?? '')
    ];
  }

  @override
  Future<ShareState> setWeb(bool on) async {
    await account.manage('PUT', '$_n/web', body: {'on': on});
    return load();
  }

  @override
  Future<ShareState> setEnds(DateTime? at) async {
    await account.manage('PUT', '$_n/link',
        body: {'ends': at?.millisecondsSinceEpoch});
    return load();
  }

  @override
  Future<ShareState> setPasscode(String how) async {
    await account.manage('PUT', '$_n/link', body: {'passcode': how});
    return load();
  }
}

/// **Someone asking to join a notebook this person shares** (style guide
/// §7k): shown as a card where they are, not only inside Share.
class JoinAsk {
  const JoinAsk({
    required this.account,
    required this.notebook,
    required this.localId,
    required this.title,
    required this.request,
  });

  final ServerAccount account;

  /// The notebook's id on the server.
  final String notebook;

  /// The same notebook here, and its name here.
  final String localId;
  final String title;
  final ShareRequest request;
}

/// The requests in a server's answer to `GET /api/v1/org/requests` that are
/// for a notebook [account] shares and this device has. [here] maps
/// `org/notebook` (the server's ids) to the notebook here. Anything else, a
/// space's or a staff code's, or a notebook not on this device, is left out:
/// there is no name to show for it.
List<JoinAsk> joinAsksIn(
    ServerAccount account, Object? answer, Map<String, NotebookRef> here) {
  final items = answer is Map ? answer['items'] : null;
  return [
    for (final r in (items is List ? items : const []))
      if (r is Map &&
          r['scope'] == 'notebook' &&
          r['id'] is String &&
          r['notebook'] is String)
        if (here['${account.org}/${r['notebook']}'] case final n?)
          JoinAsk(
              account: account,
              notebook: r['notebook'] as String,
              localId: n.id,
              title: n.title,
              request: ShareRequest.fromJson(r))
  ];
}
