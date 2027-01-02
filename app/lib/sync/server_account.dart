/// **This device on one Openote Server**: joining, the key, signing in
/// (spec 15 §3 to §5; docs/server/13-app-sync-plan.md §3, §4).
///
/// Kept in `<workspace>/servers/<org id>/account.json`, which holds no
/// secrets: the device's private key is in the operating system's credential
/// store ([SecretStore]) and the session token is only ever in memory.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io'
    hide
        Directory,
        File,
        FileMode,
        FileStat,
        FileSystemEntity,
        FileSystemEntityType,
        FileSystemException,
        OSError,
        RandomAccessFile;
import 'dart:math' show Random;

import 'package:path/path.dart' as p;

import '../core/bytes.dart';
import '../core/secret_store.dart';
import '../onenote/graph_auth.dart';
import '../store/atomic_write.dart';
import '../store/fs.dart';
import 'passkeys.dart';
import 'server_client.dart';
import 'server_wire.dart';

/// Where a join stands.
enum JoinState { pending, approved, declined, expired, withdrawn }

JoinState _joinState(String s) => switch (s) {
      'approved' => JoinState.approved,
      'declined' => JoinState.declined,
      'expired' => JoinState.expired,
      'withdrawn' => JoinState.withdrawn,
      _ => JoinState.pending,
    };

/// What a join code joins, asked before anything is sent (spec 15 §5.1), so
/// the person sees the class's name before they give theirs.
/// The address and the code out of a copied invite (Share ▸ Copy), so the
/// whole message can be pasted into either box. It is read by shape, not by
/// words, so it works in every language: one web address, and one code of
/// two groups of four from the code alphabet (spec 15 §5.1). Anything else,
/// or more than one of either, is left as typed: null.
({String address, String code, String? token})? splitInvite(String text) {
  // A join link carries both: `https://<server address>/j/4829167`, and a view
  // link also the secret after a `#`.
  final onlyLink = RegExp(
          r'^https?://[^\s/]+/j/(\d{3})(\d{3,4})/?(?:#([A-Za-z0-9_-]{43}))?$')
      .firstMatch(text.trim());
  if (onlyLink != null) {
    return (
      address: _originOf(text.trim()),
      code: '${onlyLink.group(1)} ${onlyLink.group(2)}',
      token: onlyLink.group(3)
    );
  }
  if (!text.contains(RegExp(r'\s'))) return null;
  final urls = RegExp(r'https?://[^\s]+').allMatches(text).toList();
  if (urls.length != 1) return null;
  var address =
      urls.single.group(0)!.replaceFirst(RegExp(r'[.,;:!?)\]”"’»。，]+$'), '');
  final rest = text.replaceRange(urls.single.start, urls.single.end, ' ');
  final codes = RegExp(
          r'(?<![A-Za-z0-9])(?:\d{3} \d{3,4}|[A-HJKMNP-Z2-9]{4}-[A-HJKMNP-Z2-9]{4})(?![A-Za-z0-9])')
      .allMatches(rest)
      .toList();
  final token = RegExp(r'#([A-Za-z0-9_-]{43})$').firstMatch(address)?.group(1);
  final inLink = RegExp(r'/j/(\d{3})(\d{3,4})/?(?:#[A-Za-z0-9_-]{43})?$')
      .firstMatch(address);
  if (inLink != null) address = _originOf(address);
  if (codes.length == 1) {
    return (address: address, code: codes.single.group(0)!, token: token);
  }
  if (codes.isEmpty && inLink != null) {
    return (
      address: address,
      code: '${inLink.group(1)} ${inLink.group(2)}',
      token: token
    );
  }
  return null;
}

String _originOf(String url) {
  final u = Uri.parse(url);
  return '${u.scheme}://${u.authority}';
}

class ServerLookup {
  /// From the server's answer to a lookup (spec 15 §5.1).
  ServerLookup.fromAnswer(this.origin, Map<String, dynamic> j)
      : orgName = j['org'] as String? ?? '',
        isSpace = j['scope'] == 'space',
        isNotebook = j['scope'] == 'notebook',
        joinsAs = j['scope'] == 'device' ? j['as'] as String? : null,
        needsApproval = j['mode'] == 'approve',
        needsPasscode = j['passcode'] == true,
        level = switch (j['level']) {
          'manage' => 'manage',
          'write' => 'write',
          _ => 'read'
        },
        title = (j['space'] is Map ? (j['space'] as Map)['name'] : null)
                as String? ??
            (j['notebook'] is Map ? (j['notebook'] as Map)['title'] : null)
                as String? ??
            j['org'] as String? ??
            '',
        color =
            j['space'] is Map ? (j['space'] as Map)['color'] as String? : null,
        approver = j['space'] is Map &&
                ((j['space'] as Map)['leads'] as List?)?.isNotEmpty == true
            ? ((j['space'] as Map)['leads'] as List).first as String?
            : j['notebook'] is Map
                ? (j['notebook'] as Map)['owner'] as String?
                : null,
        memberId = j['needs'] is Map && (j['needs'] as Map)['memberId'] is Map
            ? (j['needs'] as Map)['memberId'] as Map
            : null,
        needsEmail = j['needs'] is Map && (j['needs'] as Map)['email'] == true;

  /// The link has a passcode: it is asked for, and it is the approval.
  final bool needsPasscode;

  final String origin;
  final String orgName;

  /// A class or team (a space), rather than the whole organisation.
  final bool isSpace;

  /// One notebook someone shared (docs/server/14 §3.2): [title] is the
  /// notebook's, [approver] its owner, [level] what the code gives.
  final bool isNotebook;

  /// Who a code from Add device joins as: the person who made it, so there
  /// is no name to ask for. Null for any other code, for a recovery code
  /// (which makes a new admin) and from a server too old to say.
  final String? joinsAs;
  bool get isDevice => joinsAs != null;

  /// `read` or `write`, for a notebook code.
  final String level;
  final bool needsApproval;

  /// The class's or notebook's name, or the organisation's for a staff or
  /// device code.
  final String title;
  final String? color;

  /// The first teacher of the class, who is the one asked; null when no one
  /// is named.
  final String? approver;
  final Map? memberId;
  final bool needsEmail;

  bool get needsMemberId => memberId != null;
  String? get memberIdExample {
    final e = memberId?['example'];
    return e is String && e.isNotEmpty ? e : null;
  }
}

/// What a server says it is, as the app names it. Servers made before the two became one
/// still say 'school' or 'business', and a server that says nothing is not guessed to be personal.
String serverKindOf(Object? raw) =>
    raw == 'personal' ? 'personal' : 'organisation';

class ServerAccount {
  ServerAccount._(this.dir, Map<String, dynamic> j, {ServerClient? client})
      : origin = j['origin'] as String,
        orgKey = j['orgKey'] as String?,
        org = j['org'] as String,
        orgName = j['orgName'] as String? ?? '',
        kind = serverKindOf(j['kind']),
        device = j['device'] as String,
        name = j['name'] as String? ?? '',
        request = j['request'] as String?,
        state = _joinState(j['state'] as String? ?? 'pending'),
        person = j['person'] as String?,
        role = j['role'] as String?,
        can = j['can'] is List
            ? {
                for (final x in j['can'] as List)
                  if (x is String) x
              }
            : null,
        addNotebooks = j['addNotebooks'] as bool?,
        moreRequest = j['moreRequest'] as String?,
        seen = j['seen'] is List
            ? {
                for (final x in j['seen'] as List)
                  if (x is String) x
              }
            : null,
        spaces = [
          for (final x in (j['spaces'] as List? ?? const []))
            if (x is Map) x.cast<String, dynamic>()
        ],
        waitingFor = (j['waitingFor'] as Map?)?.cast<String, dynamic>(),
        client = client ?? ServerClient(j['origin'] as String);

  /// `<workspace>/servers/<org id>`.
  final Directory dir;

  /// Where the server is now. It changes only through [changeAddress].
  String origin;
  final String org;

  /// The organisation's public signing key, as the server first showed it.
  /// A server at a new address must prove it holds this key before this
  /// device sends it anything (docs/server/05 §8.2a): the organisation's id
  /// is public, so it alone shows nothing. Null until the first sign-in.
  String? orgKey;
  String orgName;
  final String kind;

  /// The device id this device joined with. The log this device writes in a
  /// server notebook must be under this id (plan §6.7).
  final String device;
  String name;
  String? request;
  JoinState state;
  String? person;

  /// The person's role on the server (`admin`, `lead` or `member`) as the
  /// last session said, kept so Servers can offer an admin's actions.
  /// Null until this device has signed in once.
  String? role;
  bool get isAdmin => role == 'admin';

  /// What this person's roles let them do, as the last session said
  /// (docs/server/30-roles.md §2). Null from a server from before roles. Only
  /// for what is offered: the server decides again every time.
  Set<String>? can;

  /// Whether this person could be asked to let someone in, as the last session
  /// said. Null from a server from before it told.
  bool? _answers;

  /// What waits for this person's answer, as a mark that changes when it does:
  /// empty when nothing waits, null when the server cannot say and its lists
  /// must be asked for. A device with nothing to answer does not ask.
  Future<String?> waitingMark() async {
    await ensureSession();
    final answers = _answers;
    if (answers == null) return null;
    return answers ? client.waitingMark() : '';
  }

  /// Whether this server has roles an admin makes.
  bool get hasRoles => can != null && kind != 'personal';

  /// Whether to offer what [tick] allows. On a server from before roles that
  /// is an admin's, and making teams a team lead's too.
  bool may(String tick) =>
      isAdmin ||
      (can?.contains(tick) ?? (tick == 'teams.make' && role == 'lead'));

  /// Whether this person may add notebooks of their own here, as the last
  /// session said: on a personal server, the owner, or anyone once the owner
  /// allows it. Null from a server too old to say, which let everyone; the
  /// server checks again either way.
  bool? addNotebooks;
  bool get mayAddNotebooks => addNotebooks ?? true;

  /// A request for one more class or notebook, made while already a member.
  /// It is answered on its own, and the membership stands whatever the answer.
  String? moreRequest;

  /// The server notebooks this device has been told about, whether or not
  /// they are here. A notebook is brought onto a device only when this
  /// device joins it (owner, 19 Dec 2026), so one that appears later (joined
  /// on another device) is marked seen and waits in the server window. Null
  /// until the first list after this was added.
  Set<String>? seen;

  void keepSeen(Iterable<String> ids) {
    seen = {...?seen, ...ids};
    _save();
  }

  /// The person's classes as the last session listed them (`id`, `name`,
  /// `color`, `role`), kept so the sidebar can name them while offline.
  List<Map<String, dynamic>> spaces;

  /// What a waiting request asked to join (`title`, `approver`), for the
  /// sidebar's *Waiting for …* line (docs/server/19 §4). Only for a class.
  Map<String, dynamic>? waitingFor;

  /// Something asked here is not answered yet.
  bool get waiting => state == JoinState.pending || moreRequest != null;
  ServerClient client;

  /// The last session answer: the person's notebooks and spaces.
  ServerSession? session;

  static String keyName(String org) => 'openote.server.$org';
  static Directory serversDir(String workspace) =>
      Directory(p.join(workspace, 'servers'));

  File get _file => File(p.join(dir.path, 'account.json'));

  Map<String, dynamic> toJson() => {
        'origin': origin,
        'org': org,
        if (orgKey != null) 'orgKey': orgKey,
        'orgName': orgName,
        'kind': kind,
        'device': device,
        'name': name,
        'request': request,
        'state': state.name,
        'person': person,
        if (role != null) 'role': role,
        if (can != null) 'can': can!.toList()..sort(),
        if (addNotebooks != null) 'addNotebooks': addNotebooks,
        if (moreRequest != null) 'moreRequest': moreRequest,
        if (seen != null) 'seen': seen!.toList()..sort(),
        if (spaces.isNotEmpty) 'spaces': spaces,
        if (waitingFor != null) 'waitingFor': waitingFor,
      };

  /// Keep the classes the last session listed.
  void keepSpaces(List<Map<String, dynamic>> list) {
    spaces = list;
    _save();
  }

  void _save() => atomicWriteStringSync(
      _file.path, const JsonEncoder.withIndent('  ').convert(toJson()),
      createParent: true);

  ServerIdentity? get _identity {
    final seed = SecretStore.read(keyName(org));
    if (seed == null) return null;
    try {
      return ServerIdentity(device, DeviceKey.fromSeed(unb64url(seed)));
    } catch (_) {
      return null;
    }
  }

  /// Every server this device has joined or asked to join. An unreadable
  /// account is skipped (and left alone), never guessed at.
  static List<ServerAccount> all(String workspace) {
    final root = serversDir(workspace);
    if (!root.existsSync()) return const [];
    final out = <ServerAccount>[];
    for (final d in root.listSync().whereType<Directory>()) {
      final f = File(p.join(d.path, 'account.json'));
      if (!f.existsSync()) continue;
      try {
        final j = jsonDecode(f.readAsStringSync());
        if (j is Map<String, dynamic> &&
            j['origin'] is String &&
            j['org'] is String &&
            j['device'] is String &&
            p.basename(d.path) == j['org']) {
          out.add(ServerAccount._(d, j));
        }
      } catch (_) {}
    }
    return out;
  }

  /// **What does [code] join?** Asked of the server at [address] before
  /// joining. Throws [ServerProblem]: `bad_address`, `bad_code`,
  /// `code_closed` when the code cannot be used now, or the server's own.
  ///
  /// Never try one code at several servers: at the others it counts as a
  /// wrong guess, and shows their owners a code that works somewhere else.
  /// With [device], this device's id, the try is signed.
  static Future<ServerLookup> lookup({
    required String address,
    required String code,
    String? token,
    String? device,
    ServerClient Function(String origin)? clientFor,
  }) async {
    final origin = serverOrigin(address);
    if (origin == null) throw ServerProblem('bad_address');
    final c = token != null ? '' : normaliseCode(code);
    if (c == null) throw ServerProblem('bad_code');
    final client = (clientFor ?? ServerClient.new)(origin);
    final as = device == null ? null : await _lookupIdentity(client, device);
    Map<String, dynamic> answer;
    try {
      answer = await client.lookup(c, as: as, token: token);
    } on ServerProblem catch (e) {
      // The server knows this device by another key: the code still works.
      if (as == null || e.code != 'bad_signature') rethrow;
      answer = await client.lookup(c, token: token);
    }
    if (answer['open'] != true) {
      throw ServerProblem('code_closed', extra: {'reason': answer['reason']});
    }
    return ServerLookup.fromAnswer(origin, answer);
  }

  /// This device as [client]'s server will know it, or null when its key
  /// cannot be made or kept: the code is then looked up unsigned.
  static Future<ServerIdentity?> _lookupIdentity(
      ServerClient client, String device) async {
    try {
      final org = (await client.discover())['org'];
      if (org is! String || !RegExp(r'^[0-9a-f-]{36}$').hasMatch(org)) {
        return null;
      }
      return await identityFor(org, device);
    } on ServerProblem catch (e) {
      if (e.code == 'offline') rethrow;
      return null;
    }
  }

  /// One key per server, made the first time and kept in the credential
  /// store. Throws `no_key_store` when it cannot be kept.
  static Future<void> _ensureKey(String org) async {
    var seed = SecretStore.read(keyName(org));
    if (seed == null) {
      final made = DeviceKey.generate();
      if (!await SecretStore.write(keyName(org), b64url(made.seed))) {
        throw ServerProblem('no_key_store');
      }
      seed = SecretStore.read(keyName(org));
      if (seed == null) throw ServerProblem('no_key_store');
    }
  }

  /// This device as server [org] will know it, its key made if need be.
  static Future<ServerIdentity> identityFor(String org, String device) async {
    await _ensureKey(org);
    return ServerIdentity(
        device, DeviceKey.fromSeed(unb64url(SecretStore.read(keyName(org))!)));
  }

  /// Which sign-in the server at [address] offers (`google` or `microsoft`),
  /// or null when it offers none or cannot be asked. Never throws: a server
  /// that does not answer simply offers nothing here.
  static Future<String?> signInProvider(String address,
      {ServerClient Function(String origin)? clientFor}) async {
    final origin = serverOrigin(address);
    if (origin == null) return null;
    try {
      final o = await (clientFor ?? ServerClient.new)(origin).signinOptions();
      final p = o['provider'];
      return p == 'google' || p == 'microsoft' ? p as String : null;
    } on ServerProblem {
      return null;
    }
  }

  /// The person signs in at Microsoft in their own browser, carrying the
  /// server's [nonce], and this is the signed token that names them. Asks for
  /// nothing but who they are, and keeps nothing.
  static Future<String> microsoftIdToken(String nonce,
      {void Function(String url)? onPrompt}) async {
    final s = await GraphAuth().signIn(
        onPrompt: onPrompt,
        scopes: const ['openid', 'email', 'profile'],
        authority: 'https://login.microsoftonline.com/organizations',
        nonce: nonce,
        remember: false);
    final t = s.idToken;
    if (t == null || t.isEmpty) throw ServerProblem('bad_answer');
    return t;
  }

  /// The person signs in at their organisation's own provider ([issuer],
  /// registered for Openote as [clientId]) in their own browser, carrying the
  /// server's [nonce]. The provider's addresses come from its published
  /// configuration, which must name itself as [issuer]. Keeps nothing.
  static Future<String> organisationIdToken(
      String issuer, String clientId, String nonce,
      {void Function(String url)? onPrompt,
      Future<Map<String, dynamic>> Function(Uri url)? getJson}) async {
    final base = Uri.tryParse(issuer);
    if (base == null || base.scheme != 'https' || base.host.isEmpty) {
      throw ServerProblem('bad_answer');
    }
    final found = await (getJson ?? _getJson)(Uri.parse(
        '${issuer.replaceFirst(RegExp(r'/+$'), '')}/.well-known/openid-configuration'));
    Uri? at(String k) {
      final v = found[k];
      final u = v is String ? Uri.tryParse(v) : null;
      return u != null && u.scheme == 'https' && u.host.isNotEmpty ? u : null;
    }

    final authorize = at('authorization_endpoint');
    final token = at('token_endpoint');
    if (found['issuer'] != issuer || authorize == null || token == null) {
      throw ServerProblem('bad_answer');
    }
    final s = await GraphAuth(clientId: clientId).signIn(
        onPrompt: onPrompt,
        scopes: const ['openid', 'email', 'profile'],
        nonce: nonce,
        remember: false,
        authorizeEndpoint: authorize,
        tokenEndpoint: token);
    final t = s.idToken;
    if (t == null || t.isEmpty) throw ServerProblem('bad_answer');
    return t;
  }

  static Future<Map<String, dynamic>> _getJson(Uri url) async {
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final r = await (await c.getUrl(url)).close();
      if (r.statusCode != 200) throw ServerProblem('bad_answer');
      final v = jsonDecode(await utf8.decodeStream(r));
      if (v is! Map<String, dynamic>) throw ServerProblem('bad_answer');
      return v;
    } on SocketException {
      throw ServerProblem('bad_answer');
    } finally {
      c.close(force: true);
    }
  }

  /// The ways the server at [address] can sign people in with no setup by its
  /// owner: `microsoft`, and its organisation's own sign-in (`oidc`, with its
  /// `issuer`, `clientId` and maybe a `label`). Never throws.
  static Future<List<Map<String, dynamic>>> appSignInProviders(String address,
      {ServerClient Function(String origin)? clientFor}) async {
    final origin = serverOrigin(address);
    if (origin == null) return const [];
    try {
      final o =
          await (clientFor ?? ServerClient.new)(origin).signinAppOptions();
      final p = o['providers'];
      return p is List
          ? [
              for (final x in p)
                if (x is Map) x.cast<String, dynamic>()
            ]
          : const [];
    } on ServerProblem {
      return const [];
    }
  }

  /// **Start signing in with Google or Microsoft** on the server at
  /// [address]: makes this device's key if it has none for that server, and
  /// asks the server for the address to open in the browser. Finish with
  /// [ServerSignIn.poll], then join with the code it hands back.
  static Future<ServerSignIn> beginSignIn({
    required String address,
    required String device,
    String? label,
    ServerClient Function(String origin)? clientFor,
  }) async {
    final origin = serverOrigin(address);
    if (origin == null) throw ServerProblem('bad_address');
    final client = (clientFor ?? ServerClient.new)(origin);
    final about = await client.discover();
    final org = about['org'];
    if (org is! String || !RegExp(r'^[0-9a-f-]{36}$').hasMatch(org)) {
      throw ServerProblem('bad_answer');
    }
    await _ensureKey(org);
    final seed = SecretStore.read(keyName(org))!;
    final id = ServerIdentity(device, DeviceKey.fromSeed(unb64url(seed)));
    // The end of the sign-in comes back to this device's own browser: the
    // server sends it to this loopback address with a secret, so a sign-in
    // link sent to somebody else cannot finish on a device other than this one.
    // A browser page has no such address (and a page cannot listen): its
    // answer comes back to the page itself, in the address's fragment.
    final listener = client.platform != 'web'
        ? await ServerSignInListener.open(origin)
        : null;
    try {
      final started =
          await client.signinStart(id, label: label, port: listener?.port);
      final url = started['url'];
      final attempt = started['id'];
      if (url is! String || attempt is! String) {
        throw ServerProblem('bad_answer');
      }
      return ServerSignIn._(origin, client, id, attempt, url, listener,
          org: org);
    } catch (_) {
      await listener?.close();
      rethrow;
    }
  }

  /// **Sign in with an account Openote is registered with** (Microsoft), on
  /// the server at [address], with no setup by the server's owner.
  ///
  /// This device does the browser sign-in itself, with Openote's own public
  /// client and PKCE, carrying the one-off number the server gave it for this
  /// attempt, and hands the provider's signed token to the server. The answer
  /// is `done` with a one-use device `code` to join with (see [join]), or
  /// `failed` with a `reason` (`wrong_domain`, `no_account`, `expired`, ...).
  /// Throws [ServerProblem] for the server, and [GraphAuthException] for the
  /// browser part (cancelled, no browser, ...).
  ///
  /// [signIn] is for tests: it receives the server's nonce and returns the
  /// signed token.
  static Future<({String state, String? code, String? as, String? reason})>
      signInWithAccount({
    required String address,
    required String device,
    String? label,
    void Function(String url)? onPrompt,
    Future<String> Function(String nonce)? signIn,
    ServerClient Function(String origin)? clientFor,
    String provider = 'microsoft',
  }) async {
    final origin = serverOrigin(address);
    if (origin == null) throw ServerProblem('bad_address');
    final client = (clientFor ?? ServerClient.new)(origin);
    final about = await client.discover();
    final org = about['org'];
    if (org is! String || !RegExp(r'^[0-9a-f-]{36}$').hasMatch(org)) {
      throw ServerProblem('bad_answer');
    }
    final offered = (await client.signinAppOptions())['providers'];
    final entry = offered is List
        ? offered
            .whereType<Map>()
            .cast<Map?>()
            .firstWhere((x) => x?['provider'] == provider, orElse: () => null)
        : null;
    if (entry == null) throw ServerProblem('not_offered');
    await _ensureKey(org);
    final seed = SecretStore.read(keyName(org))!;
    final id = ServerIdentity(device, DeviceKey.fromSeed(unb64url(seed)));
    final started = await client.signinAppStart(id, label: label);
    final attempt = started['id'];
    final nonce = started['nonce'];
    if (attempt is! String || nonce is! String) {
      throw ServerProblem('bad_answer');
    }
    final token = signIn != null
        ? await signIn(nonce)
        : provider == 'oidc'
            ? await organisationIdToken(
                '${entry['issuer']}', '${entry['clientId']}', nonce,
                onPrompt: onPrompt)
            : await microsoftIdToken(nonce, onPrompt: onPrompt);
    final a = await client.signinAppFinish(id, attempt, provider, token);
    final state = a['state'];
    return (
      state: state == 'done' ? 'done' : 'failed',
      code: a['code'] as String?,
      as: a['as'] as String?,
      reason: a['reason'] as String?,
    );
  }

  /// **A browser page coming back from the provider**: the sign-in that was
  /// begun on this page (before it went to Google or Microsoft) is asked
  /// about again with [secret], what the server put in the address.
  static Future<ServerSignIn> resumeWebSignIn({
    required String address,
    required String device,
    required String org,
    required String attempt,
    required String secret,
    ServerClient Function(String origin)? clientFor,
  }) async {
    final origin = serverOrigin(address);
    if (origin == null) throw ServerProblem('bad_address');
    final seed = SecretStore.read(keyName(org));
    if (seed == null) throw ServerProblem('no_key');
    final client = (clientFor ?? ServerClient.new)(origin);
    final id = ServerIdentity(device, DeviceKey.fromSeed(unb64url(seed)));
    return ServerSignIn._(origin, client, id, attempt, '', null,
        org: org, webSecret: secret);
  }

  /// **Ask to join** the server at [address] with [code].
  ///
  /// Finds the server, makes this device's key (once per server) and keeps it
  /// in the credential store, then asks. Throws [ServerProblem]: `bad_address`
  /// for an address the app will not use, `no_key_store` when the key cannot
  /// be kept, `wrong_server` when a server already known here now gives
  /// another organisation, `upgrade_required` when this app is too old, or
  /// the server's own refusal.
  ///
  /// With no [code], one of the person's own devices has let this device's key
  /// in there (docs/server/28). [orgKey] is then the server's own key as that
  /// device knows it, and [onlyOrg] its organisation: a server that shows
  /// another is not the one it meant.
  ///
  /// [panel] is a browser page signing in to manage the server, which reads no
  /// notebook (docs/server/31); [passkeys] then signs in with a saved passkey
  /// when there is no code.
  static Future<ServerAccount> join({
    required String workspace,
    required String address,
    required String? code,
    String? token,
    String? passcode,
    String? orgKey,
    String? onlyOrg,
    required String name,
    required String device,
    String? memberId,
    String? email,
    String? label,
    Map<String, dynamic>? waitingFor,
    bool panel = false,
    Passkeys? passkeys,
    ServerClient Function(String origin)? clientFor,
  }) async {
    final origin = serverOrigin(address);
    if (origin == null) throw ServerProblem('bad_address');
    final c = code == null || token != null ? null : normaliseCode(code);
    if (code != null && token == null && c == null) {
      throw ServerProblem('bad_code');
    }
    final client = (clientFor ?? ServerClient.new)(origin);
    final about = await client.discover();
    final org = about['org'];
    if (org is! String || !RegExp(r'^[0-9a-f-]{36}$').hasMatch(org)) {
      throw ServerProblem('bad_answer');
    }
    if (orgKey != null && about['key'] != orgKey ||
        onlyOrg != null && org != onlyOrg) {
      throw ServerProblem('wrong_server');
    }
    final proto = about['protocol'];
    if (proto is Map && (proto['min'] as int? ?? 1) > 1) {
      throw ServerProblem('upgrade_required');
    }
    if (orgKey != null) await proveServer(client, orgKey);
    final dir = Directory(p.join(serversDir(workspace).path, org));
    ServerAccount? known;
    for (final a in all(workspace)) {
      if (a.org == org) known = a;
      // The same address now answering as another organisation: refused
      // (spec 15 §4.1), never merged into the first one's folder.
      if (a.origin == origin && a.org != org) {
        throw ServerProblem('wrong_server');
      }
    }

    await _ensureKey(org);
    final account = known ??
        ServerAccount._(
            dir,
            {
              'origin': origin,
              'org': org,
              'orgName': about['name'] as String? ?? '',
              'kind': serverKindOf(about['kind']),
              'device': device,
              'name': name,
            },
            client: client);
    final id = account._identity!;
    // Already a member here: join the new space as that person.
    final again = account.state == JoinState.approved;
    if (again) await account.ensureSession();
    Map<String, String>? passkey;
    if (passkeys != null && c == null && token == null) {
      try {
        passkey = await passkeys.use(
            await account.client.challenge(id.device, passkey: true), const []);
      } on PasskeyNotUsed {
        throw ServerProblem('passkey_not_used');
      }
    }
    Future<Map<String, dynamic>> ask() => account.client.join(
        passkey: passkey,
        code: c,
        token: token,
        passcode: passcode,
        as: id,
        name: name,
        memberId: memberId,
        email: email,
        label: label,
        panel: panel,
        withSession: again);
    Map<String, dynamic> answer;
    try {
      answer = await ask();
    } on ServerProblem catch (e) {
      // **Forgotten while the server could not be reached.** The server still
      // has this device signed in under the key Forget kept for this moment.
      // Sign it out now, then ask again as a device never seen (owner, 18 Dec
      // 2026: "they should be able to join it as if they have never joined it
      // before").
      if (e.code != 'forbidden' || again || known != null || panel) rethrow;
      await account.client.signIn(id);
      await account.client.manage('DELETE', '/api/v1/me/devices/$device', id);
      account.client.token = null;
      answer = await ask();
    }
    account
      // A code from Add device joins as the person who made it, and the
      // server says who that is: the name typed (if any) is not theirs.
      ..name = answer['as'] as String? ?? name
      ..request = answer['request'] as String?
      ..state = again && answer['state'] != 'approved'
          ? JoinState.approved // still a member while the new space waits
          : _joinState(answer['state'] as String? ?? 'pending')
      ..moreRequest = again && answer['state'] == 'pending'
          ? answer['request'] as String?
          : null;
    account.waitingFor = account.waiting ? waitingFor : null;
    account._save();
    return account;
  }

  /// Wait (up to 25 seconds) for the join request to be answered.
  Future<JoinState> waitForAnswer({int wait = 25}) async {
    final more = moreRequest;
    if (state == JoinState.approved && more != null) {
      // One more class or notebook: its answer, never the membership's.
      final id = _identity;
      if (id == null) return JoinState.pending;
      final s = _joinState(await client.joinState(more, id, wait: wait));
      if (s != JoinState.pending) {
        moreRequest = null;
        _save();
      }
      return s;
    }
    final r = request;
    final id = _identity;
    if (r == null || id == null || state == JoinState.approved) return state;
    final s = _joinState(await client.joinState(r, id, wait: wait));
    if (s != state) {
      state = s;
      _save();
    }
    return state;
  }

  /// Take back a request that has not been answered.
  Future<void> withdraw() async {
    final more = moreRequest;
    if (state == JoinState.approved && more != null) {
      final id = _identity;
      if (id == null) return;
      await client.withdraw(more, id);
      moreRequest = null;
      _save();
      return;
    }
    final r = request;
    final id = _identity;
    if (r == null || id == null) return;
    await client.withdraw(r, id);
    state = JoinState.withdrawn;
    _save();
  }

  /// Sign in, unless the token has more than five minutes left. Throws
  /// [ServerProblem] (`no_key` when the key is gone from the credential store:
  /// this device must join again).
  ///
  /// [again] signs in even so: the session answer is the only list of the
  /// person's notebooks (spec 15 §4.3), so asking for it is how new ones are
  /// found.
  Future<ServerSession> ensureSession(
      {int Function()? now, bool again = false}) async {
    final s = session;
    final t = (now ?? () => DateTime.now().millisecondsSinceEpoch)();
    if (!again && s != null && s.expires - t > 5 * 60 * 1000) return s;
    final id = _identity;
    if (id == null) throw ServerProblem('no_key');
    final fresh = await client.signIn(id);
    // The organisation must still be the one this device joined.
    final org = fresh.org['id'];
    if (org is String && org != this.org) throw ServerProblem('wrong_server');
    // The key is remembered the first time and must be the same ever after.
    final key = fresh.org['key'];
    if (key is String) {
      if (orgKey == null) {
        orgKey = key;
      } else if (orgKey != key) {
        throw ServerProblem('wrong_server');
      }
    }
    session = fresh;
    person = fresh.person['id'] as String? ?? person;
    role = fresh.person['role'] as String? ?? role;
    _answers = fresh.person['answers'] as bool?;
    final ticks = fresh.person['can'];
    can = ticks is List ? {...ticks.whereType<String>()} : null;
    final pn = fresh.person['name'];
    if (pn is String && pn.trim().isNotEmpty) name = pn.trim();
    addNotebooks = fresh.org['addNotebooks'] as bool? ?? addNotebooks;
    final n = fresh.org['name'];
    if (n is String && n.isNotEmpty) orgName = n;
    if (state != JoinState.approved) state = JoinState.approved;
    _save();
    return fresh;
  }

  /// **Carry on at a new address** (docs/server/05 §8.2a): the server was
  /// moved or restored somewhere else. Nothing is sent and nothing changes
  /// until the server there has shown it is this organisation's: the same
  /// id, the same signing key as first remembered, a signature over this
  /// very address and a fresh nonce (so an answer a fake server got from
  /// the real one is for another address and fails), and then it must
  /// know this device's own key. Throws [ServerProblem]: `bad_address`,
  /// `no_server_key` (this device never saw the key, so it cannot tell),
  /// `wrong_server`, or the server's own (`unknown_device` when it has
  /// never heard of this device).
  Future<void> changeAddress(String address,
      {ServerClient Function(String origin)? clientFor,
      String Function()? nonce}) async {
    final o = serverOrigin(address);
    if (o == null) throw ServerProblem('bad_address');
    if (o == origin) return;
    final known = orgKey;
    if (known == null) throw ServerProblem('no_server_key');
    final id = _identity;
    if (id == null) throw ServerProblem('no_key');
    final c = (clientFor ?? ServerClient.new)(o);
    final about = await c.discover();
    if (about['org'] != org ||
        about['key'] != known ||
        about['state'] != 'active') {
      throw ServerProblem('wrong_server');
    }
    await proveServer(c, known, nonce: nonce);
    final fresh = await c.signIn(id);
    if (fresh.org['id'] != org || fresh.org['key'] != known) {
      throw ServerProblem('wrong_server');
    }
    origin = o;
    client = c;
    session = fresh;
    _save();
  }

  /// Has the server [c] talks to show that it holds [orgKey], by signing its
  /// own address and a number made up here. The key is public, so naming it
  /// shows nothing. Throws `wrong_server` when it cannot.
  static Future<void> proveServer(ServerClient c, String orgKey,
      {String Function()? nonce}) async {
    final n = nonce?.call() ??
        b64url(List<int>.generate(18, (_) => Random.secure().nextInt(256)));
    final signature = await c.prove(n);
    bool proved;
    try {
      proved = DeviceKey.verify(unb64url(orgKey),
          utf8.encode('openote-org-v1\n${c.origin}\n$n'), unb64url(signature));
    } on FormatException {
      proved = false;
    }
    if (!proved) throw ServerProblem('wrong_server');
  }

  /// A management call as this device (spec 15 §11, §12), signed in first.
  Future<Map<String, dynamic>> manage(String method, String path,
      {Object? body, Duration timeout = const Duration(seconds: 60)}) async {
    try {
      await ensureSession();
      final id = _identity;
      if (id == null) throw ServerProblem('no_key');
      // Something shared now may be asked for at once, before the next sign-in
      // says so.
      if (method != 'GET' && _answers == false) _answers = true;
      try {
        return await client.manage(method, path, id,
            body: body, timeout: timeout);
      } on ServerProblem catch (e) {
        // A big change from a browser: the same call again, with the passkey's
        // word for it (docs/server/31).
        final ask = e.extra['challenge'];
        final keys = passkeys;
        if (e.extra['reason'] != 'passkey_required') rethrow;
        // A browser or an address that has no passkeys: the app can do it.
        if (keys == null) {
          throw ServerProblem('forbidden', extra: {'reason': 'app_only'});
        }
        if (ask is! String) {
          // None saved yet: offer to add one now, then go on with the change.
          final offer = offerPasskey;
          if (offer == null || path.startsWith(_passkeysPath)) rethrow;
          if (!await offer()) rethrow;
          return await manage(method, path, body: body, timeout: timeout);
        }
        final Map<String, String> word;
        try {
          word = await keys.use(ask,
              [for (final k in e.extra['passkeys'] as List? ?? const []) '$k']);
        } on PasskeyNotUsed {
          throw ServerProblem('passkey_not_used');
        }
        return await client.manage(method, path, id,
            body: body, headers: passkeyHeader(word), timeout: timeout);
      }
    } on ServerProblem catch (e) {
      if (e.code == 'device_revoked' ||
          e.code == 'person_suspended' ||
          e.extra['reason'] == 'panel_off') {
        onSignedOut?.call(e);
      }
      rethrow;
    }
  }

  /// Told when the server says this device is no longer signed in. Only the
  /// page that manages a server in a browser listens: it goes back to its
  /// sign-in.
  void Function(ServerProblem why)? onSignedOut;

  /// The browser's passkeys, on the web page that manages a server.
  Passkeys? passkeys;

  /// Offers to add a passkey when a change needs the first one; true when one
  /// was added.
  Future<bool> Function()? offerPasskey;

  static const _passkeysPath = '/api/v1/me/passkeys';

  /// Makes a passkey in this browser and saves it on the server; [label] is
  /// the browser's name.
  Future<void> addPasskey(String? label) async {
    try {
      final made =
          await passkeys!.make(await manage('POST', '$_passkeysPath/start'));
      await manage('POST', _passkeysPath, body: {...made, 'label': label});
    } on PasskeyKnown {
      throw ServerProblem('passkey_known');
    } on PasskeyNotUsed {
      throw ServerProblem('passkey_not_used');
    } on ServerProblem catch (e) {
      // Too long since the code from the app, and no other passkey to agree.
      if (e.extra['reason'] == 'passkey_required' &&
          (e.extra['passkeys'] as List? ?? const []).isEmpty) {
        throw ServerProblem('passkey_needs_code');
      }
      rethrow;
    }
  }

  /// Lets the person's own [device] join here as them, by its [key]
  /// (docs/server/28). [replaces] is the device they were told is signed out
  /// for it; the server refuses (`confirm_required`) if that has changed.
  Future<void> letIn(String device, String key, {String? replaces}) =>
      // stays-english: an HTTP method, never shown
      manage('POST', '/api/v1/me/grants',
          body: {'device': device, 'publicKey': key, 'replaces': replaces});

  /// **Rename the person** on the server: the name the others see in People
  /// and Share. Other devices of this person pick it up when they next sign
  /// in. A server older than this answers `not_found` (said as an error).
  Future<void> renameMe(String newName) async {
    final n = newName.trim();
    if (n.isEmpty) return;
    // stays-english: an HTTP method, never shown
    final r = await manage('PATCH', '/api/v1/me', body: {'name': n});
    final got = r['name'];
    name = got is String && got.isNotEmpty ? got : n;
    _save();
  }

  /// **Forget this server on this device** (docs/server/15 B1). Moves the
  /// account file aside (kept, never read again) and drops the sign-in key.
  /// Never touches a notebook folder, even the ones kept inside [dir]: the
  /// caller turns those into ordinary notebooks first.
  ///
  /// [keepKey] when the server could not be told: this device is still signed
  /// in there, and the next join to this server signs it out with that key
  /// first (see [join]).
  void forget({int Function()? now, bool keepKey = false}) {
    final t = (now ?? () => DateTime.now().millisecondsSinceEpoch)();
    if (_file.existsSync()) {
      _file.renameSync(p.join(dir.path, 'account.json.forgotten-$t'));
    }
    if (!keepKey) SecretStore.delete(keyName(org));
  }

  /// A one-time code for this person's next device (05 §6): 15 minutes, no
  /// approval. [replaces] names the device that is signed out when it is used,
  /// when this person is at the device limit.
  Future<({String code, DateTime? expires, String? replaces})>
      addDeviceCode() async {
    final a = await manage('POST', '/api/v1/me/devices');
    final code = a['code'];
    if (code is! String) throw ServerProblem('bad_answer');
    final exp = a['expires'];
    final rep = a['replaces'];
    return (
      code: code,
      expires: exp is int ? DateTime.fromMillisecondsSinceEpoch(exp) : null,
      replaces:
          rep is Map && rep['label'] is String ? rep['label'] as String : null,
    );
  }

  /// The notebooks on this server that anyone here can find (docs/server/14
  /// §3.6), each with what this person has of it (`have`) and whether they
  /// are waiting to be let in. Empty from a server too old to list them.
  Future<List<Map<String, dynamic>>> discoverable() async {
    final Map<String, dynamic> a;
    try {
      a = await manage('GET', '/api/v1/discover');
    } on ServerProblem catch (e) {
      if (e.code == 'not_found') return const [];
      rethrow;
    }
    return [
      for (final x in (a['items'] as List? ?? const []))
        if (x is Map && x['id'] is String) x.cast<String, dynamic>()
    ];
  }

  /// Join discoverable notebook [notebook] as this person, on this device.
  /// True when let in at once; otherwise the request waits for the
  /// notebook's owner and [moreRequest] holds it, so the app's watch brings
  /// the notebook in when the answer comes.
  Future<bool> joinDiscoverable(String notebook) async {
    final a = await manage('POST', '/api/v1/notebooks/$notebook/join');
    if (a['state'] == 'approved') return true;
    final r = a['request'];
    if (r is String) {
      moreRequest = r;
      _save();
    }
    return false;
  }

  /// Where a server notebook's log folder lives on this device.
  /// The id comes from the server, so it is checked before it names a folder.
  String notebookDir(String notebook) {
    if (!RegExp(r'^[0-9a-f-]{36}$').hasMatch(notebook)) {
      throw ServerProblem('bad_answer');
    }
    return p.join(dir.path, '$notebook.onotebook');
  }
}

/// A sign-in with Google or Microsoft in progress on this device (started by
/// [ServerAccount.beginSignIn]). The person finishes it in their browser at
/// [url]; the app asks [poll] until the server has the answer.
class ServerSignIn {
  ServerSignIn._(this.origin, this._client, this._identity, this.id, this.url,
      this._listener,
      {required this.org, this.webSecret});

  /// Null for a browser page, which has nothing to listen on.
  final ServerSignInListener? _listener;

  /// The server's organisation id, which names this device's key.
  final String org;

  /// For a browser page that came back from the provider: what the server put
  /// in the address. Asked with in place of the listener's.
  final String? webSecret;

  /// This browser page's own key and device id, to keep through the trip to
  /// the provider (see `viewer/signin_trip.dart`).
  String get deviceId => _identity.device;

  /// Stops listening. Safe to call more than once.
  Future<void> close() async => _listener?.close();

  /// The server's address.
  final String origin;
  final ServerClient _client;
  final ServerIdentity _identity;
  final String id;

  /// What to open in the browser.
  final String url;

  /// One look at how it is going: `waiting`, `done` (with the one-use [code]
  /// to join with, and who it is for in [as]), or `failed` with a [reason]
  /// from the server (`wrong_domain`, `no_account`, `cancelled`, `expired`,
  /// ...). A server that cannot be reached for a moment is `waiting`.
  Future<({String state, String? code, String? as, String? reason})>
      poll() async {
    try {
      final a = await _client.signinPoll(id, _identity,
          secret: _listener?.secret ?? webSecret);
      final state = a['state'];
      if (state == 'done' || state == 'failed') unawaited(close());
      return (
        state:
            state == 'done' || state == 'failed' ? state as String : 'waiting',
        code: a['code'] as String?,
        as: a['as'] as String?,
        reason: a['reason'] as String?,
      );
    } on ServerProblem catch (e) {
      if (e.offline || e.code == 'busy') {
        return (state: 'waiting', code: null, as: null, reason: null);
      }
      rethrow;
    }
  }
}

/// Listens on this device's loopback address for the end of a sign-in (RFC
/// 8252). The server sends the person's browser here with a secret; only a
/// browser on this device can reach it. The browser is then passed on to the
/// server's own "signed in" page.
class ServerSignInListener {
  ServerSignInListener._(this._server, this._origin) {
    _server.listen(_handle, onError: (_) {});
  }

  final HttpServer _server;
  final String _origin;

  /// The secret the browser brought, once it has.
  String? secret;

  int get port => _server.port;

  /// [port] is for a test that must know it beforehand; a sign-in leaves it 0.
  static Future<ServerSignInListener> open(String origin,
          {int port = 0}) async =>
      ServerSignInListener._(
          await HttpServer.bind(InternetAddress.loopbackIPv4, port), origin);

  void _handle(HttpRequest r) {
    final s = r.uri.path == '/signin' ? r.uri.queryParameters['secret'] : null;
    if (s != null && s.isNotEmpty && s.length <= 100) secret = s;
    r.response
      ..statusCode = HttpStatus.seeOther
      ..headers.set(HttpHeaders.locationHeader, '$_origin/auth/done')
      ..close();
  }

  Future<void> close() async {
    try {
      await _server.close(force: true);
    } catch (_) {}
  }
}
