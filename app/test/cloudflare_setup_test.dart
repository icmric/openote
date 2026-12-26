// Setting up on Cloudflare from the app (docs/server/16): every step against
// a fake Cloudflare API on this machine. No real account, no real key.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/cloudflare_setup.dart';

const _acct = '0123456789abcdef0123456789abcdef';
const _script = '/accounts/$_acct/workers/scripts/openote';

/// A fake of the parts of Cloudflare's API the setup uses.
class _FakeCloudflare {
  late HttpServer server;
  final calls = <String>[];
  String key = 'good-key';
  List<Map<String, String>> accountList = [
    {'id': _acct, 'name': 'Eric’s Account'}
  ];
  String? subdomain;
  Map<String, dynamic>? worker; // settings of the Worker called openote
  String? migrationTag;
  Map<String, dynamic>? lastMetadata;
  Uint8List? lastModule;
  final secrets = <String, String>{};
  int failUploadTimes = 0;

  /// Answers the upload as not allowed (the sign-in lacks the permission).
  bool forbidUpload = false;

  /// The account's own domains, the DNS names already in use in them, and the
  /// addresses given to Workers (host to Worker name).
  final zones = <String, String>{'z1': 'example.com'};
  final dnsNames = <String>{};
  final domains = <String, String>{};

  /// The viewer's files as Cloudflare's asset upload saw them.
  Map<String, dynamic>? assetManifest;
  final assetsSent = <String, Uint8List>{};
  int bucketsLeft = 0;

  /// Other Workers in the account, by name: their settings (and so whether
  /// they carry Openote's marker) and migration tag.
  final others = <String, Map<String, dynamic>>{};
  final otherTags = <String, String?>{};
  final otherModules = <String, Uint8List>{};

  /// Uploads that land but answer as failed, as one that timed out can.
  int landThenFailTimes = 0;

  String get base => 'http://127.0.0.1:${server.port}/client/v4';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> stop() => server.close(force: true);

  void _reply(HttpRequest r, int status, Object? result,
      {List<Map> errors = const []}) {
    r.response.statusCode = status;
    r.response.headers.contentType = ContentType.json;
    r.response.write(jsonEncode({
      'success': status < 300,
      'errors': errors,
      'messages': [],
      'result': result
    }));
    r.response.close();
  }

  Future<void> _handle(HttpRequest r) async {
    final path = r.uri.path.replaceFirst('/client/v4', '');
    calls.add('${r.method} $path');
    // The files themselves go with the token of the upload session, not the key.
    final isAssetUpload = path == '/accounts/$_acct/workers/assets/upload';
    if (r.headers.value('authorization') !=
        'Bearer ${isAssetUpload ? 'upload-jwt' : key}') {
      return _reply(r, 401, null, errors: [
        {'code': 10000, 'message': 'Authentication error'}
      ]);
    }
    final body =
        await r.fold<BytesBuilder>(BytesBuilder(), (b, c) => b..add(c));
    final bytes = body.takeBytes();
    if (forbidUpload &&
        r.method == 'PUT' &&
        RegExp('^/accounts/$_acct/workers/scripts/[^/]+\$').hasMatch(path)) {
      return _reply(r, 403, null, errors: [
        {'code': 10023, 'message': 'Forbidden'}
      ]);
    }
    final other = RegExp('^/accounts/$_acct/workers/(?:scripts|services)/'
            r'([^/]+)(/.*)?$')
        .firstMatch(path);
    if (other != null && other[1] != 'openote') {
      final n = other[1]!;
      final rest = other[2] ?? '';
      if (r.method == 'GET' && rest == '/settings') {
        return others[n] == null
            ? _reply(r, 404, null)
            : _reply(r, 200, others[n]);
      }
      if (r.method == 'GET' && path.contains('/services/')) {
        return others[n] == null
            ? _reply(r, 404, null)
            : _reply(r, 200, {
                'default_environment': {
                  'script': {'migration_tag': otherTags[n]}
                }
              });
      }
      if (r.method == 'PUT' && rest.isEmpty) {
        final parts = _parts(r.headers.contentType!, bytes);
        final md =
            jsonDecode(utf8.decode(parts['metadata']!)) as Map<String, dynamic>;
        final mig = md['migrations'] as Map?;
        if (mig != null && mig['old_tag'] != otherTags[n]) {
          return _reply(r, 400, null, errors: [
            {'code': 10079, 'message': 'migration tag precondition failed'}
          ]);
        }
        otherTags[n] = mig?['new_tag'] as String? ?? otherTags[n];
        otherModules[n] = parts['index.js']!;
        others[n] = {
          'bindings': [
            for (final b in (md['bindings'] as List).cast<Map>())
              {'type': b['type'], 'name': b['name']}
          ]
        };
        if (landThenFailTimes > 0) {
          landThenFailTimes--;
          return _reply(r, 500, null);
        }
        return _reply(r, 200, {'id': n});
      }
      if (r.method == 'PUT' && rest == '/secrets') {
        return _reply(r, 200, {});
      }
      if (r.method == 'POST' && rest == '/subdomain') {
        return _reply(r, 200, {'enabled': true, 'previews_enabled': false});
      }
    }
    if (r.method == 'GET' &&
        path.startsWith('/zones/') &&
        path.endsWith('/dns_records')) {
      final name = r.uri.queryParameters['name'];
      return _reply(r, 200, [
        if (dnsNames.contains(name))
          {'id': 'r', 'name': name, 'type': 'CNAME', 'content': 'x'}
      ]);
    }
    if (path == '/accounts/$_acct/workers/domains') {
      if (r.method == 'GET') {
        final svc = r.uri.queryParameters['service'];
        final host = r.uri.queryParameters['hostname'];
        return _reply(r, 200, [
          for (final e in domains.entries)
            if ((svc == null || e.value == svc) &&
                (host == null || e.key == host))
              {'hostname': e.key, 'service': e.value, 'zone_id': 'z1'}
        ]);
      }
      if (r.method == 'PUT') {
        final j = jsonDecode(utf8.decode(bytes)) as Map;
        final host = j['hostname'] as String;
        if (dnsNames.contains(host) || domains.containsKey(host)) {
          return _reply(r, 409, null, errors: [
            {'code': 100116, 'message': 'hostname already in use'}
          ]);
        }
        domains[host] = j['service'] as String;
        dnsNames.add(host);
        return _reply(r, 200, {'hostname': host});
      }
    }
    switch ((r.method, path)) {
      case ('GET', '/zones'):
        return _reply(r, 200, [
          for (final e in zones.entries)
            {'id': e.key, 'name': e.value, 'status': 'active'}
        ]);
      case ('GET', '/accounts/$_acct/workers/scripts'):
        return _reply(r, 200, [
          if (worker != null) {'id': 'openote'},
          for (final n in others.keys) {'id': n},
        ]);
      case ('GET', '/accounts'):
        return _reply(r, 200, accountList);
      case ('POST', final p) when p == '$_script/assets-upload-session':
        assetManifest = (jsonDecode(utf8.decode(bytes)) as Map)['manifest']
            as Map<String, dynamic>;
        final hashes = [
          for (final v in assetManifest!.values) (v as Map)['hash'] as String
        ];
        // Two buckets, as Cloudflare splits a big upload.
        final half = (hashes.length / 2).ceil();
        bucketsLeft = hashes.length > half ? 2 : 1;
        return _reply(r, 200, {
          'jwt': 'upload-jwt',
          'buckets': [
            hashes.take(half).toList(),
            if (hashes.length > half) hashes.skip(half).toList(),
          ]
        });
      case ('POST', '/accounts/$_acct/workers/assets/upload'):
        final parts = _parts(r.headers.contentType!, bytes);
        parts.forEach((h, v) => assetsSent[h] =
            Uint8List.fromList(base64.decode(latin1.decode(v))));
        bucketsLeft--;
        return _reply(r, bucketsLeft == 0 ? 201 : 200,
            bucketsLeft == 0 ? {'jwt': 'complete-jwt'} : null);
      case ('GET', '/accounts/$_acct/tokens/verify'):
        return _reply(r, 200, {'id': 't', 'status': 'active'});
      case ('GET', '$_script/settings'):
        return worker == null
            ? _reply(r, 404, null, errors: [
                {'code': 10007, 'message': 'not found'}
              ])
            : _reply(r, 200, worker);
      case ('GET', '/accounts/$_acct/workers/services/openote'):
        return worker == null
            ? _reply(r, 404, null)
            : _reply(r, 200, {
                'default_environment': {
                  'script': {'migration_tag': migrationTag}
                }
              });
      case ('PUT', final p) when p == _script:
        if (failUploadTimes > 0) {
          failUploadTimes--;
          return _reply(r, 500, null);
        }
        final parts = _parts(r.headers.contentType!, bytes);
        final md =
            jsonDecode(utf8.decode(parts['metadata']!)) as Map<String, dynamic>;
        // As Cloudflare does: migrations must start from where the Worker is.
        final mig = md['migrations'] as Map?;
        if (mig != null && mig['old_tag'] != migrationTag) {
          return _reply(r, 400, null, errors: [
            {'code': 10079, 'message': 'migration tag precondition failed'}
          ]);
        }
        lastMetadata = md;
        lastModule = parts[lastMetadata!['main_module']];
        final bindings = (lastMetadata!['bindings'] as List).cast<Map>();
        for (final b in bindings) {
          if (b['type'] == 'secret_text') {
            secrets[b['name'] as String] = b['text'] as String;
          }
        }
        worker = {
          'bindings': [
            for (final b in bindings) {'type': b['type'], 'name': b['name']}
          ]
        };
        migrationTag =
            (lastMetadata!['migrations'] as Map?)?['new_tag'] as String? ??
                migrationTag;
        if (landThenFailTimes > 0) {
          landThenFailTimes--;
          return _reply(r, 500, null);
        }
        return _reply(r, 200, {'id': 'openote'});
      case ('PUT', final p) when p == '$_script/secrets':
        final j = jsonDecode(utf8.decode(bytes)) as Map;
        secrets[j['name'] as String] = j['text'] as String;
        return _reply(r, 200, {'name': j['name']});
      case ('GET', '/accounts/$_acct/workers/subdomain'):
        return subdomain == null
            ? _reply(r, 404, null)
            : _reply(r, 200, {'subdomain': subdomain});
      case ('PUT', '/accounts/$_acct/workers/subdomain'):
        subdomain =
            (jsonDecode(utf8.decode(bytes)) as Map)['subdomain'] as String;
        return _reply(r, 200, {'subdomain': subdomain});
      case ('POST', final p) when p == '$_script/subdomain':
        return _reply(r, 200, {'enabled': true, 'previews_enabled': false});
    }
    return _reply(r, 404, null);
  }

  static Map<String, Uint8List> _parts(ContentType type, Uint8List body) {
    final boundary = type.parameters['boundary']!;
    final text = latin1.decode(body);
    final out = <String, Uint8List>{};
    for (final chunk in text.split('--$boundary')) {
      final i = chunk.indexOf('\r\n\r\n');
      if (i < 0) continue;
      final name =
          RegExp(r'name="([^"]+)"').firstMatch(chunk.substring(0, i))?[1];
      if (name == null) continue;
      var v = chunk.substring(i + 4);
      if (v.endsWith('\r\n')) v = v.substring(0, v.length - 2);
      out[name] = Uint8List.fromList(latin1.encode(v));
    }
    return out;
  }
}

/// The fake's API, with the new server's address answering as [state].
class _Api extends CloudflareApi {
  _Api(super.key, {required super.base});
  String? state = 'setup';

  /// The version the server there says it runs, if it says one.
  String? server;
  int notYet = 0;
  final asked = <String>[];

  @override
  Future<Map?> discover(String origin) async {
    asked.add(origin);
    if (notYet > 0) {
      notYet--;
      return null;
    }
    return state == null
        ? null
        : {'state': state, 'org': 'o', if (server != null) 'server': server};
  }
}

void main() {
  late _FakeCloudflare cf;
  setUp(() async {
    cf = _FakeCloudflare();
    await cf.start();
  });
  tearDown(() => cf.stop());

  final module = Uint8List.fromList(utf8.encode('export default {};\n'));
  CloudflareSetup setupWith(_Api api) => CloudflareSetup(
      api: api,
      module: module,
      random: Random(7),
      readyWait: const Duration(seconds: 2),
      readyEvery: const Duration(milliseconds: 10));

  test(
      'a new account: the key is checked, the server uploaded with its '
      'secrets, its address made and turned on, and it answers', () async {
    final api = _Api('good-key', base: cf.base);
    final s = setupWith(api);
    await s.checkKey();
    expect(s.account!.name, 'Eric’s Account');
    final seen = <CloudflareStep>[];
    await s.run(onStep: seen.add);
    expect(seen, [
      CloudflareStep.name,
      CloudflareStep.upload,
      CloudflareStep.address,
      CloudflareStep.ready
    ]);
    expect(cf.lastModule, module);
    final md = cf.lastMetadata!;
    expect(md['main_module'], 'index.js');
    expect(md['migrations'], {
      'new_tag': 'v2',
      'steps': [
        {
          'new_sqlite_classes': ['OrgObject', 'NotebookObject']
        },
        {
          'new_sqlite_classes': ['FileObject']
        },
      ]
    });
    final bindings = (md['bindings'] as List).cast<Map>();
    expect(
        bindings.where((b) => b['type'] == 'durable_object_namespace').length,
        3);
    expect(
        bindings.any((b) =>
            b['type'] == 'plain_text' &&
            b['name'] == 'FILE_STORE' &&
            b['text'] == 'objects'),
        isTrue);
    // No R2 anywhere: the No card store (Eric's cost rule).
    expect(jsonEncode(md), isNot(contains('r2')));
    // The server is given no Cloudflare access: it is updated from the app.
    expect(cf.secrets.keys.toSet(), {'SESSION_KEY', 'SETUP_TOKEN'});
    expect(jsonEncode(md), isNot(contains('good-key')));
    // Which account and Worker it is, so the server can update itself.
    String? text(String name) => bindings.firstWhere((b) => b['name'] == name,
        orElse: () => const {})['text'];
    expect(text('CF_ACCOUNT'), isNotEmpty);
    expect(text('CF_SCRIPT'), 'openote');
    expect(cf.secrets['SESSION_KEY'], startsWith('k1:'));
    expect(cf.secrets['SETUP_TOKEN'], s.setupCode);
    expect(cf.subdomain, startsWith('eric-s-account-'));
    expect(s.origin, 'https://openote.${cf.subdomain}.workers.dev');
    expect(s.waitingForSetup, isTrue);
    // Nothing deleted, ever.
    expect(cf.calls.where((c) => c.startsWith('DELETE')), isEmpty);
  });

  test('an own address, several levels deep, is given to the Worker', () async {
    final api = _Api('good-key', base: cf.base);
    final s = setupWith(api)
      ..hostname = 'notes.team.example.com'
      ..zoneId = 'z1';
    await s.checkKey();
    await s.run();
    expect(s.origin, 'https://notes.team.example.com');
    expect(cf.domains, {'notes.team.example.com': 'openote'});
    expect(s.waitingForSetup, isTrue);
    // A second run (a try again) keeps it and changes nothing.
    final again = setupWith(_Api('good-key', base: cf.base))
      ..hostname = 'notes.team.example.com'
      ..zoneId = 'z1';
    await again.checkKey();
    await again.run();
    expect(again.origin, 'https://notes.team.example.com');
    expect(cf.domains.length, 1);
  });

  test('an address something already uses is never taken over', () async {
    cf.dnsNames.add('notes.example.com');
    final api = _Api('good-key', base: cf.base);
    final s = setupWith(api)
      ..hostname = 'notes.example.com'
      ..zoneId = 'z1';
    await s.checkKey();
    await expectLater(
        s.run(),
        throwsA(isA<CloudflareProblem>()
            .having((e) => e.code, 'code', 'address_taken')));
    expect(cf.domains, isEmpty);
    expect(cf.calls.where((c) => c.startsWith('DELETE')), isEmpty);
  });

  test('an address that is another Worker\'s is never taken over either',
      () async {
    cf.domains['notes.example.com'] = 'someone-else';
    final api = _Api('good-key', base: cf.base);
    final s = setupWith(api)
      ..hostname = 'notes.example.com'
      ..zoneId = 'z1';
    await s.checkKey();
    await expectLater(
        s.run(),
        throwsA(isA<CloudflareProblem>()
            .having((e) => e.code, 'code', 'address_taken')));
    expect(cf.domains, {'notes.example.com': 'someone-else'});
  });

  test(
      'an address is looked at before setup: free, an Openote server, or taken',
      () async {
    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    await s.findServers();
    var r = await s.checkAddress('z1', 'free.example.com');
    expect(r.state, AddressState.free);
    cf.dnsNames.add('busy.example.com');
    r = await s.checkAddress('z1', 'busy.example.com');
    expect(r.state, AddressState.taken);
    cf.domains['other.example.com'] = 'someone-else';
    r = await s.checkAddress('z1', 'other.example.com');
    expect(r.state, AddressState.taken);
    expect(cf.calls.where((c) => !c.startsWith('GET')), isEmpty);
  });

  test('the account\'s own domains are listed, and addresses checked',
      () async {
    final api = _Api('good-key', base: cf.base);
    final z = await api.zones(_acct);
    expect(z.map((e) => e.name), ['example.com']);
    expect(await api.addressInUse('z1', 'free.example.com'), isFalse);
    cf.dnsNames.add('busy.example.com');
    expect(await api.addressInUse('z1', 'busy.example.com'), isTrue);
  });

  const marker = {'type': 'plain_text', 'name': 'OPENOTE'};

  test(
      'the web viewer\'s files go up as static assets, and an update with '
      'none keeps the ones there', () async {
    final viewer = {
      '/index.html': Uint8List.fromList(utf8.encode('<html></html>')),
      '/main.dart.js': Uint8List.fromList(utf8.encode('main();')),
      '/assets/a.json': Uint8List.fromList(utf8.encode('{}')),
    };
    final first = CloudflareSetup(
        api: _Api('good-key', base: cf.base),
        module: module,
        viewer: viewer,
        random: Random(7),
        readyWait: const Duration(seconds: 2),
        readyEvery: const Duration(milliseconds: 10));
    await first.checkKey();
    await first.run();
    expect(cf.assetManifest!.keys.toSet(), viewer.keys.toSet());
    // Every file arrived, by the hash it was announced with.
    expect(cf.assetsSent.length, 3);
    final announced = {
      for (final e in cf.assetManifest!.entries)
        (e.value as Map)['hash'] as String: e.key
    };
    cf.assetsSent.forEach((h, bytes) => expect(bytes, viewer[announced[h]]));
    final md = cf.lastMetadata!;
    expect((md['assets'] as Map)['jwt'], 'complete-jwt');
    expect(
        ((md['assets'] as Map)['config'] as Map)['run_worker_first'], isTrue);
    expect(
        (md['bindings'] as List)
            .cast<Map>()
            .any((b) => b['type'] == 'assets' && b['name'] == 'ASSETS'),
        isTrue);

    // Updated later with no viewer to give: the ones there stay.
    final again = setupWith(_Api('good-key', base: cf.base));
    await again.checkKey();
    await again.run();
    expect(cf.lastMetadata!['keep_assets'], isTrue);
    expect(cf.lastMetadata!.containsKey('assets'), isFalse);
  });

  test(
      'a server made without a viewer is given one by updating it: the files '
      'go up as assets, and nothing says to keep ones that were never there',
      () async {
    final plain = setupWith(_Api('good-key', base: cf.base));
    await plain.checkKey();
    await plain.run();
    expect(cf.lastMetadata!.containsKey('assets'), isFalse);
    final viewer = {
      '/index.html': Uint8List.fromList(utf8.encode('<html></html>')),
      '/boot.js': Uint8List.fromList(utf8.encode('boot();')),
    };
    final again = CloudflareSetup(
        api: _Api('good-key', base: cf.base),
        module: module,
        viewer: viewer,
        random: Random(7),
        readyWait: const Duration(seconds: 2),
        readyEvery: const Duration(milliseconds: 10));
    await again.checkKey();
    await again.run();
    expect(cf.assetManifest!.keys.toSet(), viewer.keys.toSet());
    expect(cf.lastMetadata!.containsKey('assets'), isTrue);
    expect(cf.lastMetadata!['keep_assets'], isNot(true));
  });

  test('without a viewer a server is made as before: no assets anywhere',
      () async {
    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    await s.run();
    expect(cf.assetManifest, isNull);
    expect(cf.lastMetadata!.containsKey('assets'), isFalse);
    expect(cf.lastMetadata!.containsKey('keep_assets'), isFalse);
  });

  test(
      'a second server is made beside the first: its own Worker, its own '
      'secrets and address, and the first is never touched', () async {
    final first = setupWith(_Api('good-key', base: cf.base));
    await first.checkKey();
    await first.run();
    final firstKey = cf.secrets['SESSION_KEY'];
    final uploads = cf.calls.where((c) => c == 'PUT $_script').length;
    cf.others['blog'] = {
      'bindings': [
        {'type': 'plain_text', 'name': 'SOMETHING'}
      ]
    };

    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    await s.findServers();
    expect(s.servers, ['openote']);
    expect(s.workerNames, containsAll(['openote', 'blog']));
    expect(s.subdomain, cf.subdomain);
    expect(nextFreeWorkerName(s.workerNames), 'openote-2');
    s
      ..name = 'openote-2'
      ..mustBeNew = true;
    await s.run();
    expect(s.origin, 'https://openote-2.${cf.subdomain}.workers.dev');
    expect(s.waitingForSetup, isTrue);
    expect(cf.others['openote-2'], isNotNull);
    expect(
        (cf.others['openote-2']!['bindings'] as List)
            .any((b) => b['name'] == marker['name']),
        isTrue);
    // The first one: not uploaded again, same session key.
    expect(cf.calls.where((c) => c == 'PUT $_script').length, uploads);
    expect(cf.secrets['SESSION_KEY'], firstKey);
    expect(cf.calls.where((c) => c.startsWith('DELETE')), isEmpty);
    // The second one's own account and Worker, so it updates itself.
    final md = cf.otherModules['openote-2'];
    expect(md, module);
  });

  test(
      'a new server is never put in place of one with that name, an Openote '
      'one included; a bad name is refused before anything is uploaded',
      () async {
    final first = setupWith(_Api('good-key', base: cf.base));
    await first.checkKey();
    await first.run();
    final uploads = cf.calls.where((c) => c.startsWith('PUT')).length;
    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    s.mustBeNew = true;
    await expectLater(
        s.run(),
        throwsA(
            isA<CloudflareProblem>().having((e) => e.code, 'code', 'taken')));
    for (final bad in ['', 'Openote', '-a', 'a-', 'a b', 'a.b', 'x' * 64]) {
      final b = setupWith(_Api('good-key', base: cf.base))
        ..mustBeNew = true
        ..name = bad;
      await b.checkKey();
      await expectLater(
          b.run(),
          throwsA(isA<CloudflareProblem>()
              .having((e) => e.code, 'code', 'bad_name')));
    }
    expect(cf.calls.where((c) => c.startsWith('PUT')).length, uploads);
    expect(validWorkerName('openote-2'), isTrue);
    expect(validWorkerName('x' * 63), isTrue);
  });

  test(
      'a new server whose upload landed but answered as failed is finished '
      'on Try again, not refused as taken', () async {
    cf.landThenFailTimes = 1;
    final s = setupWith(_Api('good-key', base: cf.base))
      ..name = 'second'
      ..mustBeNew = true;
    await s.checkKey();
    await expectLater(s.run(), throwsA(isA<CloudflareProblem>()));
    expect(cf.others['second'], isNotNull);
    await s.run();
    expect(s.origin, contains('second.'));
    expect(s.waitingForSetup, isTrue);
  });

  group('the whole setup, from the address typed to what is created', () {
    Future<CloudflareSetup> signedIn() async {
      final s = setupWith(_Api('good-key', base: cf.base));
      await s.checkKey();
      await s.findServers();
      return s;
    }

    test(
        'a name typed on workers.dev is the Worker\'s name and the address, '
        'beside a server already there that is not touched', () async {
      final first = setupWith(_Api('good-key', base: cf.base));
      await first.checkKey();
      await first.run();
      final before = cf.lastModule;
      final s = await signedIn();
      final plan = await s.planNew('north-high-school');
      s
        ..name = plan.name
        ..hostname = plan.hostname
        ..zoneId = plan.zoneId
        ..mustBeNew = true;
      await s.run();
      expect(plan.name, 'north-high-school');
      expect(cf.others['north-high-school'], isNotNull);
      expect(s.origin, 'https://north-high-school.${cf.subdomain}.workers.dev');
      // The first server's code was not replaced, and nothing was deleted.
      expect(cf.lastModule, before);
      expect(cf.calls.where((c) => c.startsWith('DELETE')), isEmpty);
    });

    test('a name already used is refused with a free one, nothing is made',
        () async {
      cf.others['north-high-school'] = {'bindings': const []};
      final s = await signedIn();
      await expectLater(
          s.planNew('north-high-school'),
          throwsA(isA<CloudflareProblem>()
              .having((e) => e.code, 'code', 'name_taken')
              .having(
                  (e) => e.suggestion, 'suggestion', 'north-high-school-2')));
      expect(cf.calls.where((c) => c.startsWith('PUT')), isEmpty);
    });

    test(
        'an own address typed is used exactly, the Worker is named after it, '
        'and one in use is refused with a free one', () async {
      final s = await signedIn();
      final plan =
          await s.planNew('school', zone: (id: 'z1', name: 'example.com'));
      expect(plan.hostname, 'school.example.com');
      expect(plan.name, 'school');
      s
        ..name = plan.name
        ..hostname = plan.hostname
        ..zoneId = plan.zoneId
        ..mustBeNew = true;
      await s.run();
      expect(s.origin, 'https://school.example.com');
      expect(cf.domains, {'school.example.com': 'school'});

      cf.dnsNames.add('notes.example.com');
      final t = await signedIn();
      await expectLater(
          t.planNew('notes', zone: (id: 'z1', name: 'example.com')),
          throwsA(isA<CloudflareProblem>()
              .having((e) => e.code, 'code', 'address_taken')
              .having(
                  (e) => e.suggestion, 'suggestion', 'notes-2.example.com')));
    });
  });

  Future<void> planned(CloudflareSetup s, String prefix) async {
    final plan = await s.planNew(prefix);
    s
      ..name = plan.name
      ..hostname = plan.hostname
      ..zoneId = plan.zoneId
      ..mustBeNew = true;
  }

  test(
      'a sign-in without the permission is said so, with Cloudflare\'s words, '
      'and nothing is left half made', () async {
    cf.forbidUpload = true;
    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    await s.findServers();
    await planned(s, 'notes');
    await expectLater(
        s.run(),
        throwsA(isA<CloudflareProblem>()
            .having((e) => e.code, 'code', 'no_rights')
            .having((e) => e.said, 'said', contains('403'))
            .having((e) => e.said, 'said', isNot(contains(_acct)))));
    expect(cf.secrets, isEmpty);
    expect(cf.domains, isEmpty);
  });

  test(
      'a sign-in that ends part way is said to have ended, and signing in '
      'again finishes the same server', () async {
    final first = setupWith(_Api('good-key', base: cf.base));
    await first.checkKey();
    await first.findServers();
    await planned(first, 'notes');
    cf.key = 'new-token'; // the old sign-in no longer works
    await expectLater(
        first.run(),
        throwsA(
            isA<CloudflareProblem>().having((e) => e.code, 'code', 'bad_key')));
    final again = setupWith(_Api('new-token', base: cf.base));
    await again.checkKey();
    await again.findServers();
    await planned(again, 'notes');
    await again.run();
    expect(again.origin, startsWith('https://notes.'));
  });

  test('several accounts are listed and none is picked for the person',
      () async {
    cf.accountList = [
      {'id': _acct, 'name': 'Work'},
      {'id': 'fedcba9876543210fedcba9876543210', 'name': 'Home'},
    ];
    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    expect(s.accounts.map((a) => a.name), ['Work', 'Home']);
    expect(s.account, isNull);
    await expectLater(
        s.findServers(),
        throwsA(isA<CloudflareProblem>()
            .having((e) => e.code, 'code', 'no_account')));
  });

  test(
      'a server on an own address is updated from its address: found by the '
      'address, keeps its session key and its domain', () async {
    final first = setupWith(_Api('good-key', base: cf.base));
    await first.checkKey();
    await first.findServers();
    final plan =
        await first.planNew('notes', zone: (id: 'z1', name: 'example.com'));
    first
      ..name = plan.name
      ..hostname = plan.hostname
      ..zoneId = plan.zoneId
      ..mustBeNew = true;
    await first.run();
    final key = cf.secrets['SESSION_KEY'];
    expect(cf.domains['notes.example.com'], isNotNull);

    // Later, from the server's own page: sign in, find the Worker by address.
    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    await s.findServers();
    final found = await s.checkAddress('z1', 'notes.example.com');
    expect(found.state, AddressState.existing);
    s
      ..name = found.owner!
      ..hostname = 'notes.example.com'
      ..zoneId = 'z1';
    await s.run();
    expect(cf.secrets['SESSION_KEY'], key, reason: 'nobody is signed out');
    expect(cf.domains['notes.example.com'], found.owner);
    expect(cf.calls.where((c) => c.startsWith('DELETE')), isEmpty);
  });

  test('Update on one server finds only that Worker, by its address', () {
    expect(
        workerNameOfAddress('https://openote-2.eric.workers.dev'), 'openote-2');
    expect(workerNameOfAddress('https://openote.eric.workers.dev/'), 'openote');
    expect(workerNameOfAddress('https://notes.example.com'), isNull);
    expect(workerNameOfAddress('https://a.b.c.workers.dev'), isNull);
    expect(
        nextFreeWorkerName(['openote', 'openote-2', 'openote-4']), 'openote-3');
    expect(nextFreeWorkerName(['blog']), 'openote');
  });

  test('a wrong key is said to be one before anything is made', () async {
    final s = setupWith(_Api('wrong', base: cf.base));
    await expectLater(
        s.checkKey(),
        throwsA(
            isA<CloudflareProblem>().having((e) => e.code, 'code', 'bad_key')));
    expect(cf.calls.where((c) => c.startsWith('PUT')), isEmpty);
  });

  test('a Worker called openote that is not Openote\'s is never touched',
      () async {
    cf.worker = {
      'bindings': [
        {'type': 'plain_text', 'name': 'SOMETHING'}
      ]
    };
    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    await expectLater(
        s.run(),
        throwsA(
            isA<CloudflareProblem>().having((e) => e.code, 'code', 'taken')));
    expect(cf.calls.where((c) => c.startsWith('PUT')), isEmpty);
  });

  test(
      'a failed step is tried again from where it stopped, and the account\'s '
      'existing address is kept', () async {
    cf.subdomain = 'eric';
    cf.failUploadTimes = 1;
    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    await expectLater(
        s.run(),
        throwsA(
            isA<CloudflareProblem>().having((e) => e.code, 'code', 'offline')));
    // The Worker is looked at again: the upload might have landed.
    expect(s.done, {CloudflareStep.check});
    await s.run();
    expect(s.origin, 'https://openote.eric.workers.dev');
    expect(cf.calls.where((c) => c == 'PUT /accounts/$_acct/workers/subdomain'),
        isEmpty);
  });

  test(
      'running setup again on its own Worker keeps the session key, so nobody '
      'is signed out, and makes a new setup code only if it is still needed',
      () async {
    final first = setupWith(_Api('good-key', base: cf.base));
    await first.checkKey();
    await first.run();
    final key = cf.secrets['SESSION_KEY'];

    final api = _Api('good-key', base: cf.base);
    final again = setupWith(api);
    await again.checkKey();
    await again.run();
    final kept = (cf.lastMetadata!['bindings'] as List).cast<Map>();
    expect(
        kept.where((b) => b['type'] == 'inherit').map((b) => b['name']).toSet(),
        {'SESSION_KEY', 'SETUP_TOKEN'});
    // No Cloudflare access is sent, so an old server that had one loses it.
    expect(kept.any((b) => b['name'] == 'CF_TOKEN'), isFalse);
    expect(cf.lastMetadata!.containsKey('migrations'), isFalse);
    expect(cf.secrets['SESSION_KEY'], key);
    // Still waiting to be set up, and this device has lost the first code.
    expect(again.setupCode, isNotNull);
    expect(cf.secrets['SETUP_TOKEN'], again.setupCode);

    // Already set up: no new code; it is joined with a code instead.
    final done = _Api('good-key', base: cf.base)..state = 'active';
    final third = setupWith(done);
    await third.checkKey();
    await third.run();
    expect(third.setupCode, isNull);
    expect(third.waitingForSetup, isFalse);
  });

  test(
      'setting up again never puts an older server in place of a newer one, '
      'and does with the same version or an older one there', () async {
    final first = setupWith(_Api('good-key', base: cf.base));
    await first.checkKey();
    await first.run();
    final uploads = cf.calls.where((c) => c == 'PUT $_script').length;
    CloudflareSetup at(String mine, String? theirs) => CloudflareSetup(
        api: _Api('good-key', base: cf.base)
          ..state = 'active'
          ..server = theirs,
        module: module,
        version: mine,
        random: Random(7),
        readyWait: const Duration(seconds: 2),
        readyEvery: const Duration(milliseconds: 10));
    final older = at('1.0.0', '1.1.0');
    await older.checkKey();
    await expectLater(
        older.run(),
        throwsA(
            isA<CloudflareProblem>().having((e) => e.code, 'code', 'newer')));
    expect(cf.calls.where((c) => c == 'PUT $_script').length, uploads,
        reason: 'nothing was uploaded');
    for (final (mine, theirs) in [
      ('1.0.0', '1.0.0'),
      ('1.1.0', '1.0.0'),
      ('1.0.0', null)
    ]) {
      final s = at(mine, theirs);
      await s.checkKey();
      await s.run();
    }
  });

  test(
      'an upload that landed but answered as failed is finished on Try '
      'again, with the setup code it was given', () async {
    cf.landThenFailTimes = 1;
    final s = setupWith(_Api('good-key', base: cf.base));
    await s.checkKey();
    await expectLater(s.run(), throwsA(isA<CloudflareProblem>()));
    final code = cf.secrets['SETUP_TOKEN'];
    expect(code, s.setupCode);
    // Made again, its migrations would be refused on every try.
    await s.run();
    expect(s.waitingForSetup, isTrue);
    expect(cf.secrets['SETUP_TOKEN'], code);
    expect(s.setupCode, code);
  });

  test('an account named after its email address gets an address without it',
      () {
    final r = Random(1);
    expect(subdomainFrom('pat.lee@example.com’s Account', r),
        matches(RegExp(r'^openote-\d{4}$')));
    expect(subdomainFrom('pat@example.com', r),
        matches(RegExp(r'^openote-\d{4}$')));
    expect(subdomainFrom('Riverside School (pat@example.com)', r),
        matches(RegExp(r'^riverside-school-\d{4}$')));
    expect(subdomainFrom('Eric’s Account', r),
        matches(RegExp(r'^eric-s-account-\d{4}$')));
  });

  test('the server built into the app matches its recorded hash', () async {
    Future<ByteData> load(String key) async =>
        ByteData.sublistView(File(key).readAsBytesSync());
    final built = await builtInServer(load: load);
    expect(built, isNotNull);
    expect(built!.module.length, greaterThan(100000));
    expect(built.version, isNotEmpty);
    // A changed file is refused, not uploaded.
    Future<ByteData> tampered(String key) async {
      final b = File(key).readAsBytesSync();
      if (key.endsWith('.js')) b[0] ^= 1;
      return ByteData.sublistView(b);
    }

    expect(await builtInServer(load: tampered), isNull);
  });

  test(
      'what the app uploads matches the server\'s own wrangler.jsonc: the '
      'date, every Durable Object and the last migration', () {
    final cfg = File('../server/packages/host-cloudflare/wrangler.jsonc')
        .readAsStringSync();
    final md = workerMetadata(oldTag: null);
    final date =
        RegExp(r'"compatibility_date":\s*"([^"]+)"').firstMatch(cfg)![1];
    expect(md['compatibility_date'], date);
    final objects = {
      for (final m
          in RegExp(r'\{\s*"name":\s*"(\w+)",\s*"class_name":\s*"(\w+)"\s*\}')
              .allMatches(cfg))
        m[1]: m[2]
    };
    expect(objects, isNotEmpty);
    final bindings = (md['bindings'] as List)
        .cast<Map>()
        .where((b) => b['type'] == 'durable_object_namespace');
    expect({for (final b in bindings) b['name']: b['class_name']}, objects);
    final tags =
        RegExp(r'"tag":\s*"(\w+)"').allMatches(cfg).map((m) => m[1]).toList();
    expect((md['migrations'] as Map)['new_tag'], tags.last);
  });

  test('a server that never answers is said to be not ready', () async {
    final api = _Api('good-key', base: cf.base)..state = null;
    final s = setupWith(api);
    await s.checkKey();
    await expectLater(
        s.run(),
        throwsA(isA<CloudflareProblem>()
            .having((e) => e.code, 'code', 'not_ready')));
    expect(s.done.contains(CloudflareStep.address), isTrue);
  });
}
