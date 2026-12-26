/// **Setting up an Openote Server on Cloudflare from the app**
/// (docs/server/16-cloudflare-from-the-app-plan.md; mockups D1 to D3).
///
/// The person pastes a Cloudflare access key; this uploads the server built
/// into the app, turns on its workers.dev address and waits until it answers
/// as a server waiting to be set up. Only free features: one Worker and SQLite
/// Durable Objects, files kept in them (no R2). Never deletes anything in the
/// account. The key goes only to Cloudflare and into the Worker's own secret.
///
/// Every step can be run again: a run carries on from the first step not done,
/// and a second run of the whole thing finds its own Worker and keeps its
/// session key, so nobody is signed out.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/services.dart' show rootBundle;

import '../core/bytes.dart';
import '../core/secret_store.dart';
import '../update/app_update.dart' show compareVersions;
import 'server_address.dart' show addressHost, workerNameForPrefix;

/// A refusal or failure from Cloudflare, or a check that did not pass.
class CloudflareProblem implements Exception {
  CloudflareProblem(this.code,
      {this.status = 0, this.cfCode, this.suggestion, this.said});

  /// Which call Cloudflare answered and what it said, for showing beside the
  /// error so a refusal can be told apart: `PUT /workers/scripts/x: 403, code
  /// 10000, Authentication error`. Never holds a key or an account number.
  final String? said;

  /// For `address_taken` and `name_taken`: a free one to offer instead.
  final String? suggestion;

  /// `offline`, `bad_key` (not a working key), `no_rights` (the key lacks a
  /// permission), `no_account`, `taken` (the name belongs to something else
  /// in the account, or to a server when a new one was asked for),
  /// `address_taken` (an own address that something in the account already
  /// uses), `bad_name` (not a name a Worker can have), `not_ready` (the server did not answer in time),
  /// `newer` (the server there already runs a newer version than this app
  /// carries), `refused` (anything else Cloudflare said no to), `bad_answer`.
  final String code;
  final int status;

  /// Cloudflare's own error number, for the log only.
  final int? cfCode;

  @override
  // stays-english: a note for the log, not a message
  String toString() => 'CloudflareProblem($code, $status, $cfCode)';
}

/// One Cloudflare account the key can use.
class CloudflareAccount {
  const CloudflareAccount(this.id, this.name);
  final String id;
  final String name;
}

/// Calls to Cloudflare's API with one key.
class CloudflareApi {
  CloudflareApi(this.key,
      {this.oauth = false,
      HttpClient? http,
      this.base = 'https://api.cloudflare.com/client/v4',
      this.dns = 'https://cloudflare-dns.com/dns-query'})
      : _http = http ?? HttpClient() {
    _http.connectionTimeout = const Duration(seconds: 15);
  }

  final String key;

  /// Whether [key] came from signing in to Cloudflare rather than from a
  /// pasted API token. Such a grant lasts for this setup only: it is not
  /// checked as a token and never given to the server.
  final bool oauth;
  final String base;

  /// Where [addressKnown] asks (DNS over HTTPS).
  final String dns;
  final HttpClient _http;

  void close() => _http.close(force: true);

  Future<({int status, Object? json})> _raw(String method, String url,
      {List<int>? body,
      String? contentType,
      bool auth = true,
      String? bearer,
      String? accept,
      Duration timeout = const Duration(seconds: 60)}) async {
    try {
      final req = await _http.openUrl(method, Uri.parse(url)).timeout(timeout);
      // stays-english: an HTTP header
      if (accept != null) req.headers.set('Accept', accept);
      // stays-english: an HTTP header
      if (auth) req.headers.set('Authorization', 'Bearer ${bearer ?? key}');
      // stays-english: an HTTP header
      if (contentType != null) req.headers.set('Content-Type', contentType);
      final bytes = body ?? const <int>[];
      req.contentLength = bytes.length;
      if (bytes.isNotEmpty) req.add(bytes);
      final res = await req.close().timeout(timeout);
      final text = await res.transform(utf8.decoder).join().timeout(timeout);
      Object? j;
      try {
        j = text.isEmpty ? null : jsonDecode(text);
      } catch (_) {
        j = null;
      }
      return (status: res.statusCode, json: j);
    } on Object {
      throw CloudflareProblem('offline');
    }
  }

  /// The `result` of a call Cloudflare says succeeded; otherwise a problem.
  Future<Object?> _call(String method, String path,
      {Object? json,
      List<int>? body,
      String? contentType,
      String? bearer}) async {
    final r = await _raw(method, '$base$path',
        body: json == null ? body : utf8.encode(jsonEncode(json)),
        bearer: bearer,
        contentType: json == null ? contentType : 'application/json');
    final j = r.json;
    if (j is Map && j['success'] == true) return j['result'];
    final errors = j is Map && j['errors'] is List ? j['errors'] as List : [];
    final first = errors.isNotEmpty && errors.first is Map
        ? errors.first as Map
        : const {};
    final cf = first['code'] is int ? first['code'] as int : null;
    final scrubbed = path
        .replaceFirst(RegExp(r'^/accounts/[^/]+'), '/accounts/…')
        .replaceFirst(RegExp(r'\?.*$'), '');
    final msg = first['message'] is String ? first['message'] as String : '';
    final said =
        '$method $scrubbed: ${r.status}${cf == null ? '' : ', code $cf'}${msg.isEmpty ? '' : ', $msg'}';
    throw CloudflareProblem(
        switch (r.status) {
          401 => 'bad_key',
          403 => 'no_rights',
          404 => 'not_found',
          _ => r.status >= 500 ? 'offline' : 'refused',
        },
        status: r.status,
        cfCode: cf,
        said: said);
  }

  /// The accounts this key can use.
  Future<List<CloudflareAccount>> accounts() async {
    final r = await _call('GET', '/accounts?per_page=50');
    if (r is! List) throw CloudflareProblem('bad_answer');
    return [
      for (final a in r)
        if (a is Map && a['id'] is String)
          CloudflareAccount(a['id'] as String, a['name'] as String? ?? '')
    ];
  }

  /// Whether the key is active: an account key is checked against its
  /// account, a user key against the user.
  Future<bool> keyIsActive(String account) async {
    // Listing the accounts has already shown a grant from signing in works.
    if (oauth) return true;
    for (final path in [
      '/accounts/$account/tokens/verify',
      '/user/tokens/verify'
    ]) {
      try {
        final r = await _call('GET', path);
        return r is Map && r['status'] == 'active';
      } on CloudflareProblem catch (e) {
        if (e.code == 'offline') rethrow;
      }
    }
    return false;
  }

  /// The Worker called [name], with its bindings and migration tag, or null
  /// when there is none.
  Future<({List<Map> bindings, String? migrationTag})?> worker(
      String account, String name) async {
    try {
      final s = await _call(
          'GET', '/accounts/$account/workers/scripts/$name/settings');
      final svc =
          await _call('GET', '/accounts/$account/workers/services/$name');
      final script = svc is Map && svc['default_environment'] is Map
          ? (svc['default_environment'] as Map)['script']
          : null;
      return (
        bindings: [
          if (s is Map && s['bindings'] is List)
            for (final b in s['bindings'] as List)
              if (b is Map) b
        ],
        migrationTag: script is Map ? script['migration_tag'] as String? : null,
      );
    } on CloudflareProblem catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  /// The names of every Worker in the account.
  Future<List<String>> scripts(String account) async {
    final r = await _call('GET', '/accounts/$account/workers/scripts');
    if (r is! List) throw CloudflareProblem('bad_answer');
    return [
      for (final w in r)
        if (w is Map && w['id'] is String) w['id'] as String
    ];
  }

  /// **The web viewer's files as the Worker's static assets**
  /// (docs/server/27). Cloudflare's own three steps: say which files there
  /// are, send the ones it does not have yet, and get back the token the
  /// Worker's upload names them by. The files are the viewer's own, checked
  /// and unpacked by [viewerFilesFrom]; paths start with a slash.
  Future<String> uploadAssets(
      String account, String name, Map<String, Uint8List> files) async {
    String hashOf(String path, Uint8List bytes) {
      final dot = path.lastIndexOf('.');
      final ext = dot > path.lastIndexOf('/') ? path.substring(dot + 1) : '';
      return crypto.sha256
          .convert(utf8.encode('${base64.encode(bytes)}$ext'))
          .toString()
          .substring(0, 32);
    }

    final byHash = <String, MapEntry<String, Uint8List>>{};
    final manifest = <String, Object?>{};
    files.forEach((path, bytes) {
      final h = hashOf(path, bytes);
      byHash[h] = MapEntry(path, bytes);
      manifest[path] = {'hash': h, 'size': bytes.length};
    });
    final session = await _call('POST',
        '/accounts/$account/workers/scripts/$name/assets-upload-session',
        json: {'manifest': manifest});
    if (session is! Map || session['jwt'] is! String) {
      throw CloudflareProblem('bad_answer');
    }
    var token = session['jwt'] as String;
    final buckets = session['buckets'];
    for (final bucket in (buckets is List ? buckets : const [])) {
      if (bucket is! List) continue;
      final boundary = 'openote${Random.secure().nextInt(1 << 32)}';
      final b = BytesBuilder(copy: false);
      for (final h in bucket) {
        final f = byHash[h];
        if (f == null) throw CloudflareProblem('bad_answer');
        // stays-english: multipart headers
        b.add(utf8.encode('--$boundary\r\n'
            'Content-Disposition: form-data; name="$h"; filename="$h"\r\n'
            'Content-Type: ${_assetType(f.key)}\r\n\r\n'));
        b.add(utf8.encode(base64.encode(f.value)));
        b.add(utf8.encode('\r\n'));
      }
      b.add(utf8.encode('--$boundary--\r\n'));
      final r = await _call(
          'POST', '/accounts/$account/workers/assets/upload?base64=true',
          bearer: session['jwt'] as String,
          body: b.takeBytes(),
          contentType: 'multipart/form-data; boundary=$boundary');
      // The last bucket answers with the token that names every file.
      if (r is Map && r['jwt'] is String) token = r['jwt'] as String;
    }
    return token;
  }

  static String _assetType(String path) {
    final dot = path.lastIndexOf('.');
    final ext = dot < 0 ? '' : path.substring(dot + 1).toLowerCase();
    return switch (ext) {
      'html' => 'text/html',
      'js' || 'mjs' => 'text/javascript',
      'css' => 'text/css',
      'json' => 'application/json',
      'wasm' => 'application/wasm',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'svg' => 'image/svg+xml',
      'ico' => 'image/x-icon',
      'otf' => 'font/otf',
      'ttf' => 'font/ttf',
      'woff2' => 'font/woff2',
      'txt' => 'text/plain',
      _ => 'application/octet-stream',
    };
  }

  /// Uploads the Worker: one ES module and its settings.
  Future<void> upload(String account, String name, Uint8List module,
      Map<String, Object?> metadata) async {
    final boundary = 'openote${Random.secure().nextInt(1 << 32)}';
    final b = BytesBuilder(copy: false);
    void part(String field, String file, String type, List<int> bytes) {
      // stays-english: multipart headers
      b.add(utf8.encode('--$boundary\r\n'
          'Content-Disposition: form-data; name="$field"; filename="$file"\r\n'
          'Content-Type: $type\r\n\r\n'));
      b.add(bytes);
      b.add(utf8.encode('\r\n'));
    }

    part('metadata', 'metadata.json', 'application/json',
        utf8.encode(jsonEncode(metadata)));
    part(metadata['main_module'] as String, metadata['main_module'] as String,
        'application/javascript+module', module);
    b.add(utf8.encode('--$boundary--\r\n'));
    await _call('PUT', '/accounts/$account/workers/scripts/$name',
        body: b.takeBytes(),
        contentType: 'multipart/form-data; boundary=$boundary');
  }

  /// The account's workers.dev subdomain, or null when it has none yet.
  Future<String?> subdomain(String account) async {
    try {
      final r = await _call('GET', '/accounts/$account/workers/subdomain');
      return r is Map ? r['subdomain'] as String? : null;
    } on CloudflareProblem catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  Future<String> makeSubdomain(String account, String wanted) async {
    final r = await _call('PUT', '/accounts/$account/workers/subdomain',
        json: {'subdomain': wanted});
    final s = r is Map ? r['subdomain'] : null;
    if (s is! String) throw CloudflareProblem('bad_answer');
    return s;
  }

  /// Sets one secret on the Worker (a new deployment with it).
  Future<void> putSecret(
          String account, String name, String secret, String value) =>
      _call('PUT', '/accounts/$account/workers/scripts/$name/secrets',
          json: {'name': secret, 'text': value, 'type': 'secret_text'});

  Future<void> turnOnAddress(String account, String name) =>
      _call('POST', '/accounts/$account/workers/scripts/$name/subdomain',
          json: {'enabled': true, 'previews_enabled': false});

  /// The web addresses (zones) in the account, by name, for a server's own
  /// address through a tunnel. Needs the key's Zone read permission.
  Future<List<({String id, String name})>> zones(String account) async {
    final r = await _call('GET', '/zones?account.id=$account&per_page=50');
    if (r is! List) throw CloudflareProblem('bad_answer');
    return [
      for (final z in r)
        if (z is Map &&
            z['id'] is String &&
            z['name'] is String &&
            z['status'] == 'active')
          (id: z['id'] as String, name: z['name'] as String)
    ]..sort((a, b) => a.name.compareTo(b.name));
  }

  /// Whether anything in [zone] already has the address [hostname]: a record
  /// of any kind. Needs the key's DNS read permission. Changes nothing.
  Future<bool> addressInUse(String zone, String hostname) async {
    final r = await _call('GET',
        '/zones/$zone/dns_records?name=${Uri.encodeQueryComponent(hostname)}&per_page=1');
    if (r is! List) throw CloudflareProblem('bad_answer');
    return r.isNotEmpty;
  }

  /// The own addresses (custom domains) a Worker has, as host names.
  Future<List<String>> workerHosts(String account, String service) async {
    final r = await _call('GET',
        '/accounts/$account/workers/domains?service=${Uri.encodeQueryComponent(service)}');
    if (r is! List) throw CloudflareProblem('bad_answer');
    return [
      for (final d in r)
        if (d is Map && d['service'] == service && d['hostname'] is String)
          d['hostname'] as String
    ];
  }

  /// Whether some Worker already has [hostname] as an own address.
  Future<String?> workerOfHost(String account, String hostname) async {
    final r = await _call('GET',
        '/accounts/$account/workers/domains?hostname=${Uri.encodeQueryComponent(hostname)}');
    if (r is! List) throw CloudflareProblem('bad_answer');
    for (final d in r) {
      if (d is Map && d['hostname'] == hostname && d['service'] is String) {
        return d['service'] as String;
      }
    }
    return null;
  }

  /// Gives [service] the own address [hostname] in [zone]. Cloudflare makes
  /// the record and the certificate, also for a name several levels deep, at
  /// no cost. Never takes an address over from anything else: no
  /// `override_existing_origin`, so an address in use is `taken`.
  Future<void> addWorkerHost(
      String account, String zone, String hostname, String service) async {
    try {
      await _call('PUT', '/accounts/$account/workers/domains', json: {
        'hostname': hostname,
        'service': service,
        'zone_id': zone,
        // stays-english: Cloudflare's name for the live copy of a Worker
        'environment': 'production',
      });
    } on CloudflareProblem catch (e) {
      if (e.status == 409 || e.cfCode == 100116) {
        throw CloudflareProblem('address_taken',
            status: e.status, cfCode: e.cfCode);
      }
      rethrow;
    }
  }

  /// Throws `no_rights` when the key cannot make tunnels or read the web
  /// address's records: said when the key is pasted, not halfway through.
  /// Changes nothing.
  Future<void> checkTunnelRights(String account, String zone) async {
    await tunnelId(account, 'openote-rights-check');
    final r = await _call('GET', '/zones/$zone/dns_records?per_page=1');
    if (r is! List) throw CloudflareProblem('bad_answer');
  }

  /// The tunnel called [name] (not deleted), or null.
  Future<String?> tunnelId(String account, String name) async {
    final r = await _call('GET',
        '/accounts/$account/cfd_tunnel?name=${Uri.encodeQueryComponent(name)}&is_deleted=false');
    if (r is! List) throw CloudflareProblem('bad_answer');
    for (final t in r) {
      if (t is Map && t['name'] == name && t['id'] is String) {
        return t['id'] as String;
      }
    }
    return null;
  }

  /// Makes a tunnel that is managed from here (its settings are kept by
  /// Cloudflare, so the running program needs only its token).
  Future<String> makeTunnel(String account, String name) async {
    final r = await _call('POST', '/accounts/$account/cfd_tunnel',
        json: {'name': name, 'config_src': 'cloudflare'});
    final id = r is Map ? r['id'] : null;
    if (id is! String) throw CloudflareProblem('bad_answer');
    return id;
  }

  /// The token the tunnel program runs with.
  Future<String> tunnelToken(String account, String id) async {
    final r = await _call('GET', '/accounts/$account/cfd_tunnel/$id/token');
    if (r is! String || r.isEmpty) throw CloudflareProblem('bad_answer');
    return r;
  }

  /// Sends [hostname] through the tunnel to [service] (the server's own
  /// address inside Docker); anything else asked of the tunnel gets a 404.
  Future<void> tunnelRoute(
          String account, String id, String hostname, String service) =>
      _call('PUT', '/accounts/$account/cfd_tunnel/$id/configurations', json: {
        'config': {
          'ingress': [
            {'hostname': hostname, 'service': service},
            {'service': 'http_status:404'},
          ]
        }
      });

  /// Points [hostname] at the tunnel. An address that already exists and goes
  /// elsewhere is never changed: that is `taken`.
  Future<void> tunnelAddress(String zone, String hostname, String id) async {
    final want = '$id.cfargotunnel.com';
    final have = await _call('GET',
        '/zones/$zone/dns_records?name=${Uri.encodeQueryComponent(hostname)}');
    if (have is! List) throw CloudflareProblem('bad_answer');
    if (have.isNotEmpty) {
      final r = have.first;
      if (have.length == 1 && r is Map && r['content'] == want) return;
      throw CloudflareProblem('taken');
    }
    await _call('POST', '/zones/$zone/dns_records', json: {
      // stays-english: a DNS record type
      'type': 'CNAME',
      'name': hostname,
      'content': want,
      'proxied': true,
      // stays-english: the note kept with the address in the person's Cloudflare account
      'comment': 'Openote server',
    });
  }

  /// Whether [host] can be looked up yet, asked of Cloudflare's own public
  /// DNS, which holds the record. Without the key: anyone may ask.
  Future<bool> addressKnown(String host) async {
    try {
      final r = await _raw('GET',
          '$dns?name=${Uri.encodeQueryComponent(host)}&type=A', // stays-english: a web address
          auth: false,
          accept: 'application/dns-json',
          timeout: const Duration(seconds: 5));
      final j = r.json;
      // stays-english: a field of DNS's answer
      final found = j is Map ? j['Answer'] : null;
      return found is List && found.isNotEmpty;
    } on CloudflareProblem {
      return false;
    }
  }

  /// What `/.well-known/openote` at [origin] says, or null when it does not
  /// answer yet.
  Future<Map?> discover(String origin) async {
    try {
      final r = await _raw('GET', '$origin/.well-known/openote',
          auth: false, timeout: const Duration(seconds: 15));
      return r.status == 200 && r.json is Map ? r.json as Map : null;
    } on CloudflareProblem {
      return null;
    }
  }
}

/// The API token, kept in this device's own password storage (Windows
/// Credential Manager, the macOS Keychain, libsecret) so a second server, a
/// Set up again or a later session needs no new paste (Eric, 23 Dec). Like
/// the GitHub key it is never written to a plain file; where the device has
/// no password storage it is remembered until Openote closes only. Forgotten
/// when Cloudflare refuses it, or when the person says so.
abstract final class CloudflareTokenStore {
  // stays-english: the entry's name in the password storage
  static const _name = 'openote.cloudflare-token';
  static String? _memory;

  static String? get token => _memory ?? SecretStore.read(_name);

  static Future<void> save(String token) async {
    _memory = token;
    await SecretStore.write(_name, token);
  }

  static void forget() {
    _memory = null;
    SecretStore.delete(_name);
  }
}

/// The server built into the app (plan 16 §4), checked against its recorded
/// hash. Null when this build has none, or it does not match: then the
/// Cloudflare choice is not offered, rather than failing half way.
Future<({Uint8List module, String version})?> builtInServer(
    {Future<ByteData> Function(String key)? load}) async {
  final read = load ?? rootBundle.load;
  try {
    final about = jsonDecode(utf8.decode(
        (await read('assets/server/openote-server.json'))
            .buffer
            .asUint8List())) as Map<String, dynamic>;
    final data = await read('assets/server/openote-server.js');
    final module =
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    if (crypto.sha256.convert(module).toString() != about['sha256']) {
      return null;
    }
    return (module: module, version: about['version'] as String? ?? '');
  } catch (_) {
    return null;
  }
}

/// Cloudflare's page for making an account key, with the two permissions the
/// setup needs already ticked (plan 16 §2; Cloudflare's "account-owned token
/// template" URLs). An account key cannot name the account in the link: the
/// dashboard asks which one when there are several, and names any key it
/// does not know, so a wrong key is seen there and not guessed past.
Uri cloudflareKeyLink() => Uri.parse('https://dash.cloudflare.com/').replace(
      queryParameters: {
        // stays-english: the dashboard's own path and permission names
        'to': '/:account/api-tokens',
        'permissionGroupKeys': jsonEncode([
          // stays-english: Cloudflare's permission key
          {'key': 'workers_scripts', 'type': 'edit'},
          // stays-english: Cloudflare's permission key
          {'key': 'account_settings', 'type': 'read'},
          // stays-english: Cloudflare's permission key (to list the account's domains)
          {'key': 'zone', 'type': 'read'},
          // stays-english: Cloudflare's permission key (to see an address is free)
          {'key': 'dns', 'type': 'read'},
        ]),
        // stays-english: the key's name in the person's Cloudflare account
        'name': 'Openote server',
      },
    );

/// The same, for a server on Docker reached through a Cloudflare tunnel: the
/// permissions to make the tunnel and its web address instead of a Worker.
Uri cloudflareTunnelKeyLink() =>
    Uri.parse('https://dash.cloudflare.com/').replace(
      queryParameters: {
        // stays-english: the dashboard's own path and permission names
        'to': '/:account/api-tokens',
        'permissionGroupKeys': jsonEncode([
          // stays-english: Cloudflare's permission key
          {'key': 'argotunnel', 'type': 'edit'},
          // stays-english: Cloudflare's permission key
          {'key': 'dns', 'type': 'edit'},
          // stays-english: Cloudflare's permission key
          {'key': 'zone', 'type': 'read'},
          // stays-english: Cloudflare's permission key
          {'key': 'account_settings', 'type': 'read'},
        ]),
        // stays-english: the key's name in the person's Cloudflare account
        'name': 'Openote server',
      },
    );

/// The steps of a setup, in order (D3).
enum CloudflareStep { check, name, upload, address, ready }

/// The marker every Openote Worker carries, so a re-run knows its own.
const openoteMarker = {
  'type': 'plain_text',
  // stays-english: a binding name the Worker reads
  'name': 'OPENOTE',
  'text': 'server'
};

/// Whether [name] can be a Worker's name, which is also the first part of its
/// address: lower-case letters, digits and hyphens, not starting or ending
/// with a hyphen, at most 63 characters (one part of a web address).
bool validWorkerName(String name) =>
    RegExp(r'^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$').hasMatch(name);

/// The Worker an address on workers.dev belongs to: its first part. Null for
/// any other address.
String? workerNameOfAddress(String origin) {
  final host = Uri.tryParse(origin)?.host ?? '';
  final parts = host.split('.');
  return parts.length == 4 && host.endsWith('.workers.dev') ? parts[0] : null;
}

/// The first name `openote`, `openote-2`, `openote-3`... not in [taken].
String nextFreeWorkerName(Iterable<String> taken, {String base = 'openote'}) {
  final all = taken.toSet();
  if (!all.contains(base)) return base;
  for (var n = 2;; n++) {
    if (!all.contains('$base-$n')) return '$base-$n';
  }
}

/// Letters a workers.dev subdomain may hold.
String subdomainFrom(String accountName, Random r) {
  // Cloudflare names a new account after its email address. The address is
  // shared with everyone invited, so the email never goes into it.
  var s = accountName
      .replaceAll(RegExp(r'\S*@\S*'), ' ')
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (s.length > 40) s = s.substring(0, 40).replaceAll(RegExp(r'-+$'), '');
  if (s.isEmpty || s == 'account') s = 'openote';
  return '$s-${r.nextInt(9000) + 1000}';
}

/// The settings uploaded with the server (plan 16 §3). [secrets] are only
/// sent when the Worker is new; a re-run keeps the ones it has. [account],
/// [script] and [token] let the server update itself later
/// (docs/server/20-updates.md); the key is sent on every run, so a re-run
/// with a new key gives the server the new one.
Map<String, Object?> workerMetadata(
        {required String? oldTag,
        String? account,
        String? script,
        String? token,
        Map<String, String>? secrets,
        String? assetsJwt,
        bool keepAssets = false}) =>
    {
      'main_module': 'index.js',
      'compatibility_date': '2026-11-15',
      'bindings': [
        for (final (n, c) in const [
          ('ORG', 'OrgObject'),
          // stays-english: binding names the Worker reads
          ('NOTEBOOK', 'NotebookObject'),
          // stays-english: binding names the Worker reads
          ('FILESTORE', 'FileObject'),
        ])
          {'type': 'durable_object_namespace', 'name': n, 'class_name': c},
        // Files in Durable Objects: the "No card" store (build plan 12 §7).
        {'type': 'plain_text', 'name': 'FILE_STORE', 'text': 'objects'},
        openoteMarker,
        // stays-english: binding names the Worker reads
        if (account != null)
          {'type': 'plain_text', 'name': 'CF_ACCOUNT', 'text': account},
        // stays-english: binding names the Worker reads
        if (script != null)
          {'type': 'plain_text', 'name': 'CF_SCRIPT', 'text': script},
        // stays-english: binding names the Worker reads
        if (token != null)
          {'type': 'secret_text', 'name': 'CF_TOKEN', 'text': token},
        // The web viewer's files (docs/server/27): new ones, or the ones the
        // Worker already has, which an update leaves where they are.
        if (assetsJwt != null || keepAssets)
          // stays-english: binding names the Worker reads
          {'type': 'assets', 'name': 'ASSETS'},
        if (secrets != null)
          for (final e in secrets.entries)
            {'type': 'secret_text', 'name': e.key, 'text': e.value}
        else
          // A re-run keeps the session key (nobody is signed out) and the
          // setup code, without sending them again.
          for (final n in const ['SESSION_KEY', 'SETUP_TOKEN'])
            {'type': 'inherit', 'name': n},
      ],
      if (assetsJwt != null)
        'assets': {
          'jwt': assetsJwt,
          // The Worker answers every request itself, so the viewer's files
          // get the same headers as everything else, and an asset never
          // shadows an API path.
          'config': {
            'html_handling': 'none',
            'not_found_handling': 'none',
            'run_worker_first': true,
          },
        }
      else if (keepAssets)
        'keep_assets': true,
      // The same migrations as wrangler.jsonc, from where the Worker is.
      if (oldTag != 'v2')
        'migrations': {
          if (oldTag != null) 'old_tag': oldTag,
          'new_tag': 'v2',
          'steps': [
            if (oldTag == null)
              {
                'new_sqlite_classes': ['OrgObject', 'NotebookObject']
              },
            {
              'new_sqlite_classes': ['FileObject']
            },
          ],
        },
      'observability': {'enabled': true},
    };

/// One setup on Cloudflare, step by step. Keep the object to try again: each
/// run starts at the first step not done.
/// What an own address is already used for (see [CloudflareSetup.checkAddress]).
enum AddressState { free, existing, taken }

class CloudflareSetup {
  CloudflareSetup(
      {required this.api,
      required this.module,
      this.name = 'openote',
      this.mustBeNew = false,
      this.version,
      this.viewer,
      Random? random,
      this.readyWait = const Duration(minutes: 2),
      this.readyEvery = const Duration(seconds: 3)})
      : _random = random ?? Random.secure();

  final CloudflareApi api;

  /// The server built into the app (plan 16 §4).
  final Uint8List module;

  /// The Worker's name; also the first part of its address.
  String name;

  /// A new server was asked for: a Worker already called [name] is never
  /// updated in its place (until this run has uploaded it itself, when a
  /// try again carries on).
  bool mustBeNew;

  /// An own address for the server, in a domain of this account (the host
  /// and that domain's id), in place of the one on workers.dev. A Worker's
  /// own address gets its certificate from Cloudflare at no cost, however
  /// many levels it has.
  String? hostname;
  String? zoneId;

  /// The version of [module]. When given, a server already set up that
  /// says it runs a newer one is never replaced by it: an older server on a
  /// newer database could lose what the newer one wrote.
  final String? version;

  /// The web viewer's files (path to bytes), or null when there are none to
  /// give (not downloaded, or this release has none): the server then works
  /// without a web viewer, and keeps one it already has.
  Map<String, Uint8List>? viewer;
  final Random _random;
  final Duration readyWait, readyEvery;

  final done = <CloudflareStep>{};
  List<CloudflareAccount> accounts = const [];
  CloudflareAccount? account;
  String? _migrationTag;
  bool _ours = false;
  bool _hasViewer = false;
  bool _uploaded = false;

  /// Every Worker in the account, and the Openote servers among them, as
  /// [findServers] last saw them.
  List<String> workerNames = const [];
  List<String> servers = const [];

  /// The account's workers.dev subdomain, when it has one.
  String? subdomain;

  /// The server's address once known, and the setup code it was given (null
  /// on a re-run, which keeps the code it has).
  String? origin;
  String? setupCode;

  /// Whether the server answered as waiting to be set up. False on a re-run
  /// of one already set up: then it is joined with a code instead.
  bool waitingForSetup = false;

  /// The step being run, or null between runs.
  CloudflareStep? running;

  /// Check the key: it must be active and reach at least one account. Sets
  /// [accounts]; when there is one, [account] too.
  Future<void> checkKey() async {
    running = CloudflareStep.check;
    final list = await api.accounts();
    if (list.isEmpty) throw CloudflareProblem('no_account');
    if (!await api.keyIsActive(list.first.id)) {
      throw CloudflareProblem('bad_key');
    }
    accounts = list;
    if (list.length == 1) account = list.single;
    done.add(CloudflareStep.check);
    running = null;
  }

  /// Looks in the chosen account for Openote servers already there (a Worker
  /// carrying Openote's marker), so a second can be made beside them. Reads
  /// only. Sets [servers], [workerNames] and [subdomain].
  Future<void> findServers() async {
    final a = account;
    if (a == null) throw CloudflareProblem('no_account');
    final names = await api.scripts(a.id);
    final found = <String>[];
    for (var i = 0; i < names.length; i += 8) {
      final batch = names.skip(i).take(8).toList();
      final results = await Future.wait([
        for (final n in batch)
          api.worker(a.id, n).then<bool>((w) =>
              w != null &&
              w.bindings.any((b) =>
                  b['name'] == openoteMarker['name'] &&
                  b['type'] == openoteMarker['type']))
      ]);
      for (var j = 0; j < batch.length; j++) {
        if (results[j]) found.add(batch[j]);
      }
    }
    workerNames = names;
    servers = found..sort();
    subdomain = await api.subdomain(a.id);
  }

  /// What a new server will be called and where, for the address the person
  /// typed: [prefix] (finished) in the domain [zone], or on workers.dev when
  /// there is none. The typed address is used exactly or refused with a
  /// reason and a free one to offer, never swapped for another. Needs
  /// [findServers] first. Reads only.
  ///
  /// The Worker is named after the address, so it is recognisable in the
  /// person's Cloudflare account. Only the Worker's name, which the person
  /// never types, may get a number when another Worker already has it.
  Future<({String name, String? hostname, String? zoneId})> planNew(
      String prefix,
      {({String id, String name})? zone}) async {
    final a = account;
    if (a == null) throw CloudflareProblem('no_account');
    if (zone == null) {
      if (!validWorkerName(prefix)) throw CloudflareProblem('bad_name');
      if (workerNames.contains(prefix)) {
        throw CloudflareProblem('name_taken',
            suggestion: nextFreeWorkerName(workerNames, base: prefix));
      }
      return (name: prefix, hostname: null, zoneId: null);
    }
    final host = addressHost(prefix, zone.name);
    if (host == null) throw CloudflareProblem('bad_name');
    Future<bool> free(String h) async =>
        (await checkAddress(zone.id, h)).state == AddressState.free;
    if (!await free(host)) {
      String? other;
      for (var n = 2; n <= 9 && other == null; n++) {
        final h = addressHost('$prefix-$n', zone.name);
        if (h != null && await free(h)) other = h;
      }
      throw CloudflareProblem('address_taken', suggestion: other);
    }
    return (
      name: nextFreeWorkerName(workerNames, base: workerNameForPrefix(prefix)),
      hostname: host,
      zoneId: zone.id
    );
  }

  /// Looks at an own address before anything is set up: `free`, an Openote
  /// server of this account already there (`existing`, with its Worker in
  /// [owner]), or something else (`taken`: another Worker, or a record in
  /// the domain). Reads only. Needs [findServers] first.
  Future<({AddressState state, String? owner})> checkAddress(
      String zone, String hostname) async {
    final a = account;
    if (a == null) throw CloudflareProblem('no_account');
    final owner = await api.workerOfHost(a.id, hostname);
    if (owner != null) {
      return servers.contains(owner)
          ? (state: AddressState.existing, owner: owner)
          : (state: AddressState.taken, owner: owner);
    }
    if (await api.addressInUse(zone, hostname)) {
      return (state: AddressState.taken, owner: null);
    }
    return (state: AddressState.free, owner: null);
  }

  /// Run every step not done yet, telling [onStep] as each starts.
  Future<void> run({void Function(CloudflareStep step)? onStep}) async {
    final a = account;
    if (a == null) throw CloudflareProblem('no_account');
    for (final step in CloudflareStep.values) {
      if (done.contains(step)) continue;
      running = step;
      onStep?.call(step);
      switch (step) {
        case CloudflareStep.check:
          if (!await api.keyIsActive(a.id)) throw CloudflareProblem('bad_key');
        case CloudflareStep.name:
          if (!validWorkerName(name)) throw CloudflareProblem('bad_name');
          final w = await api.worker(a.id, name);
          if (w != null) {
            if (mustBeNew && !_uploaded) throw CloudflareProblem('taken');
            // Ours from an earlier run carries on; anything else is never
            // touched.
            _ours = w.bindings.any((b) =>
                b['name'] == openoteMarker['name'] &&
                b['type'] == openoteMarker['type']);
            if (!_ours) throw CloudflareProblem('taken');
            _migrationTag = w.migrationTag;
            _hasViewer = w.bindings.any((b) =>
                // stays-english: binding names the Worker reads
                b['name'] == 'ASSETS' && b['type'] == 'assets');
            await _refuseOlder(a.id);
          }
        case CloudflareStep.upload:
          final Map<String, String>? secrets;
          if (_ours) {
            secrets = null; // keeps the session key: nobody is signed out
          } else {
            final key = List<int>.generate(32, (_) => _random.nextInt(256));
            final setup = List<int>.generate(24, (_) => _random.nextInt(256));
            // A code made before the first change (and kept on this device)
            // is the one the server gets, so a lost connection cannot leave
            // a server whose setup code nobody has.
            setupCode ??= b64url(setup);
            secrets = {
              'SESSION_KEY': 'k1:${b64url(key)}',
              'SETUP_TOKEN': setupCode!,
            };
          }
          _uploaded = true;
          try {
            final files = viewer;
            final assets = files == null || files.isEmpty
                ? null
                : await api.uploadAssets(a.id, name, files);
            await api.upload(
                a.id,
                name,
                module,
                workerMetadata(
                    oldTag: _migrationTag,
                    account: a.id,
                    script: name,
                    token: api.oauth ? null : api.key,
                    secrets: secrets,
                    assetsJwt: assets,
                    keepAssets: assets == null && _hasViewer));
          } catch (_) {
            // An upload that timed out may still have landed. Look at the
            // Worker again on the next try: one there now is ours, with its
            // migrations, and is updated rather than made again (which
            // Cloudflare refuses, every time).
            done.remove(CloudflareStep.name);
            rethrow;
          }
          _ours = true;
        case CloudflareStep.address:
          final host = hostname, zone = zoneId;
          if (host != null && zone != null) {
            // Never takes an address from anything: a record or another
            // Worker already there is `taken`. A Worker of ours that already
            // has it (a run carried on) keeps it.
            final owner = await api.workerOfHost(a.id, host);
            if (owner != null && owner != name) {
              throw CloudflareProblem('address_taken');
            }
            if (owner == null) {
              if (await api.addressInUse(zone, host)) {
                throw CloudflareProblem('address_taken');
              }
              await api.addWorkerHost(a.id, zone, host, name);
            }
            origin = 'https://$host';
            break;
          }
          // A server updated in place keeps the own address it has.
          final own = _ours ? await _ownHosts(a.id) : const <String>[];
          if (own.isNotEmpty) {
            origin = 'https://${own.first}';
            break;
          }
          final sub = await api.subdomain(a.id) ??
              await api.makeSubdomain(a.id, subdomainFrom(a.name, _random));
          await api.turnOnAddress(a.id, name);
          origin = 'https://$name.$sub.workers.dev';
        case CloudflareStep.ready:
          final end = DateTime.now().add(readyWait);
          Map? about;
          while ((about = await api.discover(origin!)) == null) {
            if (DateTime.now().isAfter(end)) {
              throw CloudflareProblem('not_ready');
            }
            await Future<void>.delayed(
                readyEvery); // sleep-ok: a new address takes a moment
          }
          final state = about!['state'];
          if (state is! String) throw CloudflareProblem('bad_answer');
          // A re-run of a server still waiting to be set up, whose code this
          // device no longer has: a new one, as `--new-setup-code` does.
          if (state == 'setup' && setupCode == null) {
            setupCode =
                b64url(List<int>.generate(24, (_) => _random.nextInt(256)));
            await api.putSecret(a.id, name, 'SETUP_TOKEN', setupCode!);
          }
          waitingForSetup = state == 'setup';
      }
      done.add(step);
    }
    running = null;
  }

  /// The own addresses this Worker has. A key that cannot ask (an older one)
  /// or an answer that does not come is "none": the workers.dev address is
  /// then used as before.
  Future<List<String>> _ownHosts(String account) async {
    try {
      return await api.workerHosts(account, name);
    } on CloudflareProblem {
      return const [];
    }
  }

  /// Refuses to put [version] in place of a newer server already there. A
  /// server that does not answer, or does not say its version, is not
  /// refused: setting up again is how a broken one is mended.
  Future<void> _refuseOlder(String account) async {
    final mine = version;
    if (mine == null || mine.isEmpty) return;
    final own = await _ownHosts(account);
    final sub = own.isNotEmpty ? null : await api.subdomain(account);
    if (own.isEmpty && sub == null) return;
    final about = await api.discover(own.isNotEmpty
        ? 'https://${own.first}'
        : 'https://$name.$sub.workers.dev');
    final theirs = about?['server'];
    if (theirs is String && compareVersions(theirs, mine) > 0) {
      throw CloudflareProblem('newer');
    }
  }
}
