// A pasted OneNote link, the work or school route, and the personal file
// route. Every answer here is a stand-in written from Microsoft's documented
// behaviour; none of it has met a real account yet.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/onenote/graph_client.dart';
import 'package:openote/onenote/share_files.dart';
import 'package:openote/onenote/share_import.dart';
import 'package:openote/onenote/share_link.dart';

void main() {
  group('parseShareLink', () {
    test('tells personal from work or school', () {
      expect(parseShareLink('https://1drv.ms/o/c/abc/def?e=x')!.kind,
          ShareLinkKind.personal);
      expect(parseShareLink('https://onedrive.live.com/:o:/g/personal/1/2')!.kind,
          ShareLinkKind.personal);
      expect(
          parseShareLink('https://school-my.sharepoint.com/:o:/g/personal/a/b')!
              .kind,
          ShareLinkKind.workOrSchool);
    });
    test('takes the onenote: form and trims', () {
      final p = parseShareLink('  onenote:https://x.sharepoint.com/sites/a/N  ');
      expect(p!.url.host, 'x.sharepoint.com');
    });
    test('refuses look-alikes, plain http, and other schemes', () {
      for (final bad in [
        'http://1drv.ms/x',
        'https://evil-1drv.ms/x',
        'https://sharepoint.com.example.org/x',
        'https://sharepoint.com/x',
        'https://user@1drv.ms/x',
        'https://1drv.ms:8443/x',
        'file:///C:/x',
        'javascript:alert(1)',
        'not a link',
        '',
      ]) {
        expect(parseShareLink(bad), isNull, reason: bad);
      }
    });
    test('encodes the way Microsoft documents', () {
      final u = Uri.parse('https://1drv.ms/o/c/a?e=1');
      final e = encodeShareUrl(u);
      expect(e, startsWith('u!'));
      expect(e, isNot(contains('=')));
      expect(e, isNot(contains('/')));
      expect(e, isNot(contains('+')));
    });
  });

  group('GraphClient.notebookFromWebUrl', () {
    tearDown(() => GraphClient.debugFetch = null);
    GraphClient client() => GraphClient(token: () async => 't');

    test('posts the address and reads the notebook', () async {
      GraphClient.debugFetch = (url) async {
        expect(url, endsWith('/me/onenote/notebooks/GetNotebookFromWebUrl'));
        return (200, jsonEncode({'id': '1-abc', 'displayName': 'Class'}),
            <String, String>{});
      };
      final nb = await client().notebookFromWebUrl('https://x.sharepoint.com/n');
      expect(nb.id, '1-abc');
      expect(nb.name, 'Class');
      expect(jsonDecode(GraphClient.debugLastPostBody!)['webUrl'],
          'https://x.sharepoint.com/n');
    });

    Future<GraphProblem> problemFor(int status, [String body = '']) async {
      GraphClient.debugFetch = (_) async => (status, body, <String, String>{});
      try {
        await client().notebookFromWebUrl('https://x.sharepoint.com/n');
      } on GraphException catch (e) {
        return e.problem;
      }
      fail('should have thrown');
    }

    test('tries the address without its query, then the onenote: form', () async {
      final seen = <String>[];
      GraphClient.debugFetch = (_) async {
        final u = jsonDecode(GraphClient.debugLastPostBody!)['webUrl'] as String;
        seen.add(u);
        return u == 'onenote:https://x.sharepoint.com/n'
            ? (200, jsonEncode({'id': '1-z', 'displayName': 'Z'}), <String, String>{})
            : (404, '{"error":{"code":"itemNotFound"}}', <String, String>{});
      };
      final nb =
          await client().notebookFromWebUrl('https://x.sharepoint.com/n?e=abc');
      expect(nb.id, '1-z');
      expect(seen, [
        'https://x.sharepoint.com/n?e=abc',
        'https://x.sharepoint.com/n',
        'onenote:https://x.sharepoint.com/n',
      ]);
    });

    test('a refusal carries Microsoft\'s own code, never the link', () async {
      GraphClient.debugFetch = (_) async =>
          (404, '{"error":{"code":"itemNotFound","message":"x"}}', <String, String>{});
      try {
        await client().notebookFromWebUrl('https://x.sharepoint.com/secret?e=1');
        fail('should throw');
      } on GraphException catch (e) {
        expect(e.problem, GraphProblem.linkNotOpenable);
        expect(e.details, contains('404'));
        expect(e.details, contains('itemNotFound'));
        expect(e.details, isNot(contains('secret')));
      }
    });

    test('names the plain failures', () async {
      expect(await problemFor(404), GraphProblem.linkNotOpenable);
      expect(await problemFor(400, '{}'), GraphProblem.linkNotOpenable);
      expect(await problemFor(400, 'Not supported for consumer accounts'),
          GraphProblem.wrongAccountKind);
      expect(await problemFor(401), GraphProblem.signedOut);
      expect(await problemFor(403), GraphProblem.notebookRefused);
      expect(await problemFor(200, 'junk'), GraphProblem.unreadableReply);
    });
  });

  group('ShareFilesClient', () {
    tearDown(() {
      ShareFilesClient.debugGet = null;
      ShareFilesClient.debugDownload = null;
    });
    final link = parseShareLink('https://1drv.ms/o/c/abc/def')!;

    test('lists .one files through section folders, skipping the rest', () async {
      ShareFilesClient.debugGet = (url) async {
        if (url.contains(r'/driveItem?$select')) {
          return (200, jsonEncode({
            'id': 'root', 'name': 'Maths',
            'package': {'type': 'oneNote'},
            'parentReference': {'driveId': 'D1'}
          }));
        }
        if (url.contains('/shares/') && url.endsWith('/driveItem/children')) {
          return (200, jsonEncode({'value': [
            {'name': 'Open Notebook.onetoc2', 'size': 10},
            {'name': 'General.one', 'size': 5,
             '@microsoft.graph.downloadUrl': 'https://dl.example/g'},
            {'name': 'Year 1', 'id': 'F1', 'folder': {}},
            {'name': '../evil.one', 'size': 1,
             '@microsoft.graph.downloadUrl': 'https://dl.example/e'},
          ]}));
        }
        if (url.endsWith('/drives/D1/items/F1/children')) {
          return (200, jsonEncode({'value': [
            {'name': 'Term 1.one', 'size': 7,
             '@microsoft.graph.downloadUrl': 'https://dl.example/t'},
            {'name': 'Plain.one', 'size': 7,
             '@microsoft.graph.downloadUrl': 'http://dl.example/insecure'},
          ]}));
        }
        return (404, '');
      };
      final c = ShareFilesClient(token: () async => 't');
      final nb = await c.list(link);
      expect(nb.name, 'Maths');
      expect([for (final f in nb.files) f.path], ['General.one', 'Year 1/Term 1.one']);
    });

    test('a link to something that is not a notebook is not openable', () async {
      ShareFilesClient.debugGet = (_) async => (200, jsonEncode({'id': 'x', 'name': 'a.docx'}));
      expect(
          () => ShareFilesClient(token: () async => 't').list(link),
          throwsA(isA<ShareFilesException>()
              .having((e) => e.problem, 'problem', GraphProblem.linkNotOpenable)));
    });

    test('an expired sign-in and a dead link are told apart', () async {
      Future<GraphProblem> pf(int s) async {
        ShareFilesClient.debugGet = (_) async => (s, '');
        try {
          await ShareFilesClient(token: () async => 't').list(link);
        } on ShareFilesException catch (e) {
          return e.problem;
        }
        fail('no throw');
      }
      expect(await pf(401), GraphProblem.signedOut);
      expect(await pf(404), GraphProblem.linkNotOpenable);
      expect(await pf(403), GraphProblem.notebookRefused);
    });

    test('reads downloaded sections into the package the writer takes', () async {
      final dir = Directory.systemTemp.createTempSync('onote_share_pkg_');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}/A.one').writeAsBytesSync([1]);
      Directory('${dir.path}/Year 1').createSync();
      File('${dir.path}/Year 1/B.one').writeAsBytesSync([2]);
      File('${dir.path}/Bad.one').writeAsBytesSync([3]);
      debugParseOne = (b) async => b.first == 3
          ? {'ok': false}
          : {'ok': true, 'pages': [{'title': 'p${b.first}'}]};
      addTearDown(() => debugParseOne = null);
      final json = jsonDecode(await readSharedPackage(
          const SharedNotebookFiles(name: 'N', files: [
            ShareFile(path: 'A.one', size: 1, downloadUrl: 'x'),
            ShareFile(path: 'Year 1/B.one', size: 1, downloadUrl: 'x'),
            ShareFile(path: 'Bad.one', size: 1, downloadUrl: 'x'),
          ]),
          dir)) as Map<String, dynamic>;
      final secs = (json['sections'] as List).cast<Map<String, dynamic>>();
      expect([for (final s in secs) s['name']], ['A', 'B']);
      expect(secs[1]['group'], 'Year 1');
      expect(secs[0].containsKey('group'), isFalse);
      expect(json['failed'], ['Bad.one']);
    });

    test('downloads into the folder and nowhere else', () async {
      ShareFilesClient.debugDownload = (url) async => (200, utf8.encode(url));
      final dir = Directory.systemTemp.createTempSync('onote_share_');
      addTearDown(() => dir.deleteSync(recursive: true));
      await ShareFilesClient(token: () async => 't').download(
        const SharedNotebookFiles(name: 'N', files: [
          ShareFile(path: 'A.one', size: 1, downloadUrl: 'https://dl/a'),
          ShareFile(path: 'G/B.one', size: 1, downloadUrl: 'https://dl/b'),
          ShareFile(path: '../out.one', size: 1, downloadUrl: 'https://dl/c'),
        ]),
        dir,
      );
      expect(File('${dir.path}/A.one').readAsStringSync(), 'https://dl/a');
      expect(File('${dir.path}/G/B.one').existsSync(), isTrue);
      expect(File('${dir.parent.path}/out.one').existsSync(), isFalse);
    });
  });
}
