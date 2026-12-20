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
    if (r.headers.value('authorization') != 'Bearer $key') {
      return _reply(r, 401, null, errors: [
        {'code': 10000, 'message': 'Authentication error'}
      ]);
    }
    final body =
        await r.fold<BytesBuilder>(BytesBuilder(), (b, c) => b..add(c));
    final bytes = body.takeBytes();
    switch ((r.method, path)) {
      case ('GET', '/accounts'):
        return _reply(r, 200, accountList);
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
    expect(cf.secrets.keys.toSet(), {'SESSION_KEY', 'SETUP_TOKEN', 'CF_TOKEN'});
    expect(cf.secrets['CF_TOKEN'], 'good-key');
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
    // The key is sent again on every run, so a server set up before the
    // server could update itself gets it now.
    expect(kept.any((b) => b['name'] == 'CF_TOKEN'), isTrue);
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
