// One-click Claude Code connection (spec 14 §8). The claims that matter:
// Openote NEVER destroys another app's config (merge, backup, refuse on
// corrupt), the status is honest about whether Claude Code exists, and the
// silent refresh only touches a connection the user actually made.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/api/mcp_connect.dart';

void main() {
  late Directory home;
  File cfg() => File('${home.path}${Platform.pathSeparator}.claude.json');

  setUp(() => home = Directory.systemTemp.createTempSync('onote_connect_'));
  tearDown(() {
    try {
      home.deleteSync(recursive: true);
    } catch (_) {}
  });

  Map<String, dynamic> read() =>
      jsonDecode(cfg().readAsStringSync()) as Map<String, dynamic>;

  test('no config, no Claude Code: writes the file, says what to install',
      () {
    final r = connectClaudeCode(port: 27191, token: 'tok', home: home.path);
    expect(r.status, ClaudeConnect.wroteConfigOnly);
    expect(r.message, contains('doesn’t seem to be installed'));
    final entry = read()['mcpServers']['openote'] as Map;
    expect(entry['url'], 'http://127.0.0.1:27191/mcp');
    expect(entry['headers']['Authorization'], 'Bearer tok');
  });

  test('existing Claude Code config: merged, preserved, backed up, connected',
      () {
    cfg().writeAsStringSync(jsonEncode({
      'installMethod': 'native',
      'projects': {'C:/somewhere': {}},
      'mcpServers': {
        'other-tool': {'type': 'stdio', 'command': 'other'},
      },
    }));
    final r = connectClaudeCode(port: 27201, token: 'tok', home: home.path);
    expect(r.status, ClaudeConnect.connected);

    final root = read();
    expect(root['installMethod'], 'native',
        reason: 'unrelated keys survive the merge');
    expect(root['projects'], isA<Map>());
    expect(root['mcpServers']['other-tool']['command'], 'other',
        reason: 'other MCP servers survive');
    expect(root['mcpServers']['openote']['url'],
        'http://127.0.0.1:27201/mcp');
    expect(File('${cfg().path}.openote-backup').existsSync(), isTrue,
        reason: 'a file we did not create gets a one-time backup');
  });

  // Another tool's config is replaced, never edited in place (cluster 8): a
  // crash part-way through an in-place write leaves that tool a truncated file.
  // A reader that already has the old file open still sees all of it.
  group('the config is replaced atomically', () {
    final posix = !Platform.isWindows;

    test('an open reader of the old file still sees the old file whole', () {
      cfg().writeAsStringSync(jsonEncode({'installMethod': 'native'}));
      final reader = cfg().openSync();
      addTearDown(reader.closeSync);
      connectClaudeCode(port: 27301, token: 'tok', home: home.path);
      reader.setPositionSync(0);
      final old = utf8.decode(reader.readSync(reader.lengthSync()));
      expect(jsonDecode(old), {'installMethod': 'native'});
      expect(read()['mcpServers']['openote'], isNotNull);
      expect([for (final e in home.listSync()) e.path.split('/').last],
          isNot(contains(endsWith('.tmp'))));
    }, skip: posix ? false : 'POSIX keeps an unlinked file readable');

    test('a private config stays private', () {
      cfg().writeAsStringSync('{}');
      Process.runSync('chmod', ['600', cfg().path]);
      connectClaudeCode(port: 27302, token: 'tok', home: home.path);
      expect(cfg().statSync().mode & 0xfff, 384, reason: '0600 = 384');
    }, skip: posix ? false : 'no POSIX permissions');

    test('a config that is a link keeps being a link', () {
      final real = File('${home.path}/real.json')..writeAsStringSync('{}');
      Link(cfg().path).createSync(real.path);
      connectClaudeCode(port: 27303, token: 'tok', home: home.path);
      expect(FileSystemEntity.isLinkSync(cfg().path), isTrue);
      expect(jsonDecode(real.readAsStringSync())['mcpServers']['openote'],
          isNotNull);
    }, skip: posix ? false : 'links need privileges on Windows');
  });

  test('connecting again updates the entry and keeps the FIRST backup', () {
    cfg().writeAsStringSync(jsonEncode({'installMethod': 'native'}));
    connectClaudeCode(port: 27191, token: 'old', home: home.path);
    final backupBefore =
        File('${cfg().path}.openote-backup').readAsStringSync();
    connectClaudeCode(port: 27195, token: 'new', home: home.path);

    expect(read()['mcpServers']['openote']['url'],
        'http://127.0.0.1:27195/mcp');
    expect(File('${cfg().path}.openote-backup').readAsStringSync(),
        backupBefore,
        reason: 'the backup is the pre-Openote state, never overwritten');
  });

  test('corrupt config: refuses to write, file untouched', () {
    cfg().writeAsStringSync('{not json');
    final r = connectClaudeCode(port: 27191, token: 'tok', home: home.path);
    expect(r.status, ClaudeConnect.failed);
    expect(cfg().readAsStringSync(), '{not json',
        reason: 'never destroy what we could not read');
  });

  test('~/.claude directory counts as installed', () {
    Directory('${home.path}${Platform.pathSeparator}.claude').createSync();
    final r = connectClaudeCode(port: 27191, token: 'tok', home: home.path);
    expect(r.status, ClaudeConnect.connected);
  });

  group('refreshConnectedClients', () {
    test('updates stale entries the user made — in every connected tool',
        () {
      Directory('${home.path}${Platform.pathSeparator}.gemini').createSync();
      connectClaudeCode(port: 27191, token: 'tok', home: home.path);
      connectGeminiCli(port: 27191, token: 'tok', home: home.path);
      refreshConnectedClients(port: 27300, token: 'tok2', home: home.path);

      final claude = read()['mcpServers']['openote'] as Map;
      expect(claude['url'], 'http://127.0.0.1:27300/mcp');
      expect(claude['headers']['Authorization'], 'Bearer tok2');
      final gemini = jsonDecode(File(
              '${home.path}${Platform.pathSeparator}.gemini${Platform.pathSeparator}settings.json')
          .readAsStringSync())['mcpServers']['openote'] as Map;
      expect(gemini['httpUrl'], 'http://127.0.0.1:27300/mcp');
    });

    test('does NOTHING when the user never connected', () {
      refreshConnectedClients(port: 27191, token: 'tok', home: home.path);
      expect(cfg().existsSync(), isFalse,
          reason: "Openote doesn't write into other apps' config uninvited");

      cfg().writeAsStringSync(jsonEncode({'mcpServers': {}}));
      final before = cfg().readAsStringSync();
      refreshConnectedClients(port: 27191, token: 'tok', home: home.path);
      expect(cfg().readAsStringSync(), before);
    });
  });

  group('Gemini CLI', () {
    File gcfg() => File(
        '${home.path}${Platform.pathSeparator}.gemini${Platform.pathSeparator}settings.json');

    test('with ~/.gemini present: connected, httpUrl form, keys preserved',
        () {
      Directory(gcfg().parent.path).createSync();
      gcfg().writeAsStringSync(jsonEncode({'theme': 'Default'}));
      final r = connectGeminiCli(port: 27191, token: 'tok', home: home.path);
      expect(r.status, ClaudeConnect.connected);
      expect(r.message, contains('Gemini CLI'));

      final root =
          jsonDecode(gcfg().readAsStringSync()) as Map<String, dynamic>;
      expect(root['theme'], 'Default', reason: 'existing settings survive');
      expect(root['mcpServers']['openote']['httpUrl'],
          'http://127.0.0.1:27191/mcp');
      expect(File('${gcfg().path}.openote-backup').existsSync(), isTrue);
    });

    test('without ~/.gemini: writes config, honest about not installed', () {
      final r = connectGeminiCli(port: 27191, token: 'tok', home: home.path);
      expect(r.status, ClaudeConnect.wroteConfigOnly);
      expect(r.message, contains('doesn’t seem to be installed'));
      expect(gcfg().existsSync(), isTrue,
          reason: 'ready the moment Gemini CLI is installed');
    });

    test('corrupt settings: refuses to write, file untouched', () {
      Directory(gcfg().parent.path).createSync();
      gcfg().writeAsStringSync('[broken');
      final r = connectGeminiCli(port: 27191, token: 'tok', home: home.path);
      expect(r.status, ClaudeConnect.failed);
      expect(gcfg().readAsStringSync(), '[broken');
    });
  });

  group('the Claude APP — chat, not Claude Code', () {
    // The spec's client table said ChatGPT and the Gemini app were impossible
    // because their connectors run on the vendor's servers and cannot reach
    // 127.0.0.1. The Claude app was never in that table at all, and it is how
    // most people use Claude: *"it says it integrates with claude code, but is
    // this true? … can it also integrate with chat/cowork?"*. It reads a
    // manifest of the same shape and takes a URL with headers, so the server
    // already running needs nothing new.

    /// Where the app's config goes, which is a different place per platform.
    List<String> cfgParts() => switch (Platform.operatingSystem) {
          'windows' => ['AppData', 'Roaming', 'Claude',
              'claude_desktop_config.json'],
          'macos' => ['Library', 'Application Support', 'Claude',
              'claude_desktop_config.json'],
          _ => ['.config', 'Claude', 'claude_desktop_config.json'],
        };
    String cfgPath() =>
        [home.path, ...cfgParts()].join(Platform.pathSeparator);

    test('writes a loopback URL and a bearer header where the app reads it',
        () {
      final r = connectClaudeApp(port: 27311, token: 'tok', home: home.path);
      expect(r.status, isNot(ClaudeConnect.failed));

      final cfg = File(cfgPath());
      expect(cfg.existsSync(), isTrue,
          reason: 'at the platform path the app actually reads');
      final root = jsonDecode(cfg.readAsStringSync()) as Map<String, dynamic>;
      final entry = (root['mcpServers'] as Map)['openote'] as Map;
      expect(entry['type'], 'http');
      expect(entry['url'], 'http://127.0.0.1:27311/mcp');
      expect((entry['headers'] as Map)['Authorization'], 'Bearer tok');
    });

    test('an existing config is merged, not replaced', () {
      // Somebody else's servers are somebody else's. The whole reason this
      // writes a merge rather than a file is that these manifests are shared.
      final cfg = File(cfgPath())
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(jsonEncode({
          'mcpServers': {
            'someone-else': {'command': 'their-tool'}
          },
          'theirSetting': true,
        }));

      connectClaudeApp(port: 27312, token: 'tok', home: home.path);

      final root = jsonDecode(cfg.readAsStringSync()) as Map<String, dynamic>;
      final servers = root['mcpServers'] as Map;
      expect(servers.containsKey('someone-else'), isTrue,
          reason: 'their server survives');
      expect(servers.containsKey('openote'), isTrue);
      expect(root['theirSetting'], isTrue, reason: 'and the rest of the file');
    });

    test('a moved port is refreshed, like the other connected clients', () {
      // The port can change between runs if something else held it, so a
      // connection made once has to keep working.
      connectClaudeApp(port: 27313, token: 'old', home: home.path);
      refreshConnectedClients(port: 27999, token: 'new', home: home.path);

      final root =
          jsonDecode(File(cfgPath()).readAsStringSync()) as Map<String, dynamic>;
      final entry = (root['mcpServers'] as Map)['openote'] as Map;
      expect(entry['url'], 'http://127.0.0.1:27999/mcp');
      expect((entry['headers'] as Map)['Authorization'], 'Bearer new');
    });
  });

  group('the ChatGPT desktop app — TOML, not JSON', () {
    // OpenAI's own docs: the desktop app, the Codex CLI and the IDE extension
    // all read ~/.codex/config.toml — the same path on every platform — and it
    // takes a Streamable HTTP server with static headers. The WEBSITE does not
    // read that file, which is why the website can never reach a loopback
    // server however its settings screen looks.
    String cfgPath() =>
        [home.path, '.codex', 'config.toml'].join(Platform.pathSeparator);

    test('writes the table ChatGPT reads, with the bearer header', () {
      final r = connectChatGpt(port: 27501, token: 'tok', home: home.path);
      expect(r.status, isNot(ClaudeConnect.failed));
      final text = File(cfgPath()).readAsStringSync();
      expect(text, contains('[mcp_servers.openote]'));
      expect(text, contains('url = "http://127.0.0.1:27501/mcp"'));
      expect(text, contains('[mcp_servers.openote.http_headers]'));
      expect(text, contains('"Authorization" = "Bearer tok"'));
    });

    test('their tables, settings and comments all survive', () {
      // The reason this edits by the line rather than parsing and re-emitting:
      // a rewrite would reformat their file and throw away the comments.
      File(cfgPath())
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('# my notes about this file\n'
            'model = "gpt-5"\n'
            '\n'
            '[mcp_servers.theirs]\n'
            'command = "their-tool"\n');

      connectChatGpt(port: 27502, token: 'tok', home: home.path);

      final text = File(cfgPath()).readAsStringSync();
      expect(text, contains('# my notes about this file'),
          reason: 'their comment');
      expect(text, contains('model = "gpt-5"'), reason: 'their settings');
      expect(text, contains('[mcp_servers.theirs]'), reason: 'their server');
      expect(text, contains('command = "their-tool"'));
      expect(text, contains('[mcp_servers.openote]'), reason: 'and ours');
    });

    test('connecting twice leaves ONE of our tables, not two', () {
      connectChatGpt(port: 27503, token: 'old', home: home.path);
      connectChatGpt(port: 27504, token: 'new', home: home.path);
      final text = File(cfgPath()).readAsStringSync();
      expect('[mcp_servers.openote]'.allMatches(text).length, 1,
          reason: 'the old table is replaced, not appended beside');
      expect(text, contains('27504'));
      expect(text, isNot(contains('27503')));
      expect(text, contains('Bearer new'));
      expect(text, isNot(contains('Bearer old')));
    });

    test('a moved port is refreshed', () {
      connectChatGpt(port: 27505, token: 'old', home: home.path);
      refreshConnectedClients(port: 27999, token: 'new', home: home.path);
      final text = File(cfgPath()).readAsStringSync();
      expect(text, contains('27999'));
      expect(text, contains('Bearer new'));
    });

    test('a file we are not already in is left alone by a refresh', () {
      // Openote does not write into another tool's config uninvited.
      File(cfgPath())
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('model = "gpt-5"\n');
      refreshConnectedClients(port: 27999, token: 'tok', home: home.path);
      expect(File(cfgPath()).readAsStringSync(), 'model = "gpt-5"\n');
    });

    test('a file this editor cannot reason about is refused, not mangled', () {
      // A multi-line array: a line-based edit could land inside their value,
      // so it declines and says so — the same promise the JSON path makes for
      // JSON it cannot parse.
      const hairy = 'things = [\n  "one",\n  "two",\n]\n';
      File(cfgPath())
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(hairy);
      final r = connectChatGpt(port: 27506, token: 'tok', home: home.path);
      expect(r.status, ClaudeConnect.failed);
      expect(File(cfgPath()).readAsStringSync(), hairy, reason: 'untouched');
    });
  });

  group('what the buttons colour themselves from', () {
    // Blue when connected, brass when not. Read from the files rather than
    // remembered, because a flag held in Openote would go stale the moment
    // somebody edited the entry in the other tool — and a button claiming a
    // connection that is not there is worse than showing nothing.

    test('nothing connected on a fresh machine', () {
      final c = connectedClients(home: home.path);
      expect(c.claudeCode, isFalse);
      expect(c.claudeApp, isFalse);
      expect(c.geminiCli, isFalse);
      expect(c.chatGpt, isFalse);
    });

    test('each tool is reported on its own, and only once connected', () {
      connectChatGpt(port: 27601, token: 'tok', home: home.path);
      var c = connectedClients(home: home.path);
      expect(c.chatGpt, isTrue);
      expect(c.claudeApp, isFalse, reason: 'one button, not all of them');
      expect(c.claudeCode, isFalse);

      connectClaudeApp(port: 27601, token: 'tok', home: home.path);
      c = connectedClients(home: home.path);
      expect(c.chatGpt, isTrue);
      expect(c.claudeApp, isTrue);
      expect(c.claudeCode, isFalse);
    });

    test("somebody else's config does not count as connected", () {
      // A file that exists, is valid, and has servers in it — just not ours.
      // Colouring that button blue would be a straightforward lie.
      File([home.path, '.claude.json'].join(Platform.pathSeparator))
          .writeAsStringSync('{"mcpServers":{"theirs":{"url":"x"}}}');
      expect(connectedClients(home: home.path).claudeCode, isFalse);
    });

    test('an unreadable config answers no rather than throwing', () {
      // The question is whether a working connection exists, and one that
      // cannot be read is not one. Throwing here would take the dialog down.
      File([home.path, '.claude.json'].join(Platform.pathSeparator))
          .writeAsStringSync('{ this is not json');
      expect(connectedClients(home: home.path).claudeCode, isFalse);
    });
  });

  group('a client with no button', () {
    test('the manual block is the same connection, pasteable', () {
      // Every remaining MCP-capable client wants some spelling of "this URL
      // with this header". One correct example does not go stale when a vendor
      // renames a menu, which a button per vendor does.
      final json = manualConfigJson(27401, 'tok');
      final root = jsonDecode(json) as Map<String, dynamic>;
      final entry = (root['mcpServers'] as Map)['openote'] as Map;
      expect(entry['url'], mcpUrl(27401));
      expect((entry['headers'] as Map)['Authorization'], 'Bearer tok');
      expect(json, contains('  "openote"'),
          reason: 'indented, so a human can read it');
    });
  });
}
