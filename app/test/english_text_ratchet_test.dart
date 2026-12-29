// A ratchet for translation: no file may gain English written into the code
// (S14, owner 25 Nov: "there shouldnt be anything in the app which is tied just
// to english").
//
// Counted per file under lib/: every message a person using the app could read
// that is written in the code rather than in lib/l10n. `support/english_scan.dart`
// says what counts: anything in a place that reaches the screen (`Text('…')`,
// `tooltip:` and the like), any sentence anywhere, and any lone capitalised
// word. The first version looked only at screen places and saw 202 of them
// when there were several hundred.
//
// The numbers may only go DOWN. A file that gains one fails; a file that
// loses one fails too, until its baseline below is lowered, so the list
// always says exactly what is left. New files start at zero. Run with
// ONOTE_RATCHET_PRINT=1 to print the current counts, and
// ONOTE_RATCHET_PRINT=ui/sidebar.dart to list what one file is counted for.
//
// Text that stays in English on purpose is left out in one of three ways:
// a whole file in [_englishFiles], a product or key name in [_names], or a
// single line marked `// stays-english: why` (on it or just above it).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/english_scan.dart';

/// Files whose words are not for the reader, or are not words.
const _englishFiles = <String, String>{
  'diagram/visio.dart': 'the names of things in a Visio file',
  'api/diagram_data.dart': 'how an AI helper says each kind of diagram',
  'api/diagram_report.dart': 'what an AI helper reads about a diagram',
  'api/mcp_server.dart': 'protocol errors, read by programs',
  'api/mcp_tools.dart': 'instructions an AI helper reads',
  'core/engine.dart': 'engine name in diagnostics',
  'editor/code_highlight.dart': 'keywords of programming languages',
  'export/xlsx_import.dart': 'names inside the spreadsheet format',
  'ink/ink_codec.dart': 'developer errors',
  'l10n/l10n.dart': 'each language is named in itself',
  'math/linear_math.dart': 'LaTeX symbol names',
  'math/math_inventory.dart':
      'English names and search words; mathSymbolName words them on screen',
  'model/block_schema.dart': 'the page format as an AI helper reads it',
  'model/flow_code.dart': 'what a flowchart is read by, in all seven languages',
  'model/flow_python.dart': 'Python',
  'onenote/mathml_latex.dart': 'LaTeX symbol names',
  'planner/ics.dart': 'calendar file diagnostics',
  'spell/autocorrect_table.dart': 'English spelling data',
  'store/memory_fs.dart': 'file system errors in the web demo',
  'store/sqlite_backend_web.dart': 'loading errors in the web demo',
  'sync/server_inbox.dart':
      'notes on held batches, for logs and Details, never shown as messages',
  'sync/server_wire.dart':
      'server protocol errors, for logs; the app words each code itself',
  'theme/onote_theme.dart': 'font names',
  'theme/tokens.dart': 'font names',
};

/// Names that are the same in every language.
const _names = <String>{
  // Openote and what it works with.
  'Openote', 'OneNote', 'Google Drive', 'Dropbox', 'Syncthing', 'Nextcloud',
  'Claude', 'Claude Code', 'Claude app', 'Gemini CLI', 'Zoom', 'Teams', 'Meet',
  'Webex', 'Collaborate', 'Blackboard', 'Whereby', 'Gather', 'Discord',
  // Folders and headers the system names.
  'Application Support', 'Mobile Documents', 'Library', 'Roaming',
  r'{}:\My Drive', 'Authorization',
  // File formats, fonts and programming languages.
  'PDF', 'InkML', 'Markdown', 'JSON Canvas', 'Inter', 'Georgia', 'Python',
  'Java', 'Kotlin', 'Dart', 'Rust', 'Bash',
  // Key names that are never ordinary words. The shortcuts list swaps each
  // for its own language's (keysIn in ui/keyboard_map.dart).
  'Ctrl', 'Shift', 'Del', 'Esc', 'Backspace', 'PgUp', 'PgDn', 'Menu key',
  'Right-click',
};

/// Messages per file, as of the last pass.
const _baseline = <String, int>{
  'api/mcp_connect.dart': 1,
  'editor/live_markdown_controller.dart': 1,
  'export/open_export.dart': 1,
  'model/card_upgrade.dart': 1,
  'model/history.dart': 11,
  'model/inline_atom.dart': 1,
  'model/models.dart': 3,
  'onenote/unfinished_import.dart': 1,
  'state/app_state.dart': 1,
  'store/database.dart': 1,
  'store/demo_notebook.dart': 1,
  'store/media_store.dart': 1,
  'ui/app_shell.dart': 1,
  'ui/mcp_dialog.dart': 1,
  'ui/pen_test_dialog.dart': 10,
};

Map<String, List<ScannedText>> _scan() {
  final out = <String, List<ScannedText>>{};
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'));
  for (final f in files) {
    final name = f.path.replaceAll('\\', '/').substring('lib/'.length);
    if (name.startsWith('l10n/gen/') || _englishFiles.containsKey(name)) {
      continue;
    }
    final source = f.readAsStringSync().replaceAll('\r\n', '\n');
    final lines = source.split('\n');
    bool marked(int line) => [line - 1, line - 2].any((i) =>
        i >= 0 && i < lines.length && lines[i].contains('stays-english'));
    final found = [
      for (final t in scanDartStrings(source))
        if (isEnglishForTheReader(t, names: _names) && !marked(t.line)) t,
    ];
    if (found.isNotEmpty) out[name] = found;
  }
  return out;
}

void main() {
  late final Map<String, List<ScannedText>> found = _scan();

  test('no file writes more English into the code than it did', () {
    final print_ = Platform.environment['ONOTE_RATCHET_PRINT'];
    final keys = found.keys.toList()..sort();
    if (print_ == '1') {
      // ignore: avoid_print
      print(keys.map((k) => "  '$k': ${found[k]!.length},").join('\n'));
    } else if (print_ != null) {
      // ignore: avoid_print
      print([
        for (final t in found[print_] ?? <ScannedText>[]) '${t.line}: ${t.text}'
      ].join('\n'));
    }
    final grew = <String>[];
    final shrank = <String>[];
    for (final k in {...keys, ..._baseline.keys}) {
      final was = _baseline[k] ?? 0;
      final now = found[k]?.length ?? 0;
      if (now > was) grew.add('$k: $was → $now');
      if (now < was) shrank.add('$k: $was → $now');
    }
    expect(grew, isEmpty,
        reason: 'these files gained English written into the code. Put the '
            'words in lib/l10n/app_en.arb (and the other six languages), or, '
            'if they are not for the reader, mark the line '
            '`// stays-english: why`:\n${grew.join('\n')}');
    expect(shrank, isEmpty,
        reason: 'good: these files have less English in them now. Lower '
            'their numbers in _baseline so it cannot creep back:\n'
            '${shrank.join('\n')}');
  });

  test('the notebook details (once the Sync dialog) are fully translated', () {
    expect(found['ui/notebook_details.dart']?.map((t) => t.text), isNull);
  });

  // The scan is what makes the numbers above mean anything.
  group('the scan', () {
    List<String> seen(String source) => [
          for (final t in scanDartStrings(source))
            if (isEnglishForTheReader(t, names: _names)) t.text,
        ];

    test('counts one word where it reaches the screen', () {
      expect(seen("final a = Text('ok go');"), ['ok go']);
      expect(seen("Foo(tooltip: 'close')"), ['close']);
      expect(seen("Text(\n  'save',\n)"), ['save']);
    });

    test('counts a sentence built far from any widget', () {
      expect(seen("return 'Openote could not save this.';"),
          ['Openote could not save this.']);
    });

    test('joins literals written side by side into one message', () {
      expect(seen("x = 'Nothing has '\n    // why\n    'been changed.';"),
          ['Nothing has been changed.']);
    });

    test('reads interpolation, and the literals inside it', () {
      expect(seen(r"x = 'Saved to ${a ?? 'This folder'} now';"),
          ['Saved to {} now', 'This folder']);
    });

    test('counts a lone capitalised word, but not a name', () {
      expect(seen("const months = ['January'];"), ['January']);
      expect(seen("const apps = ['Dropbox', 'Openote'];"), isEmpty);
      expect(seen("label('FAVOURITES'); get('POST');"), ['FAVOURITES']);
    });

    test('reads raw, double-quoted and multi-line literals', () {
      expect(seen("x = r'[A-Z] and then';"), isEmpty);
      expect(seen('x = "It\'s not here yet";'), ["It's not here yet"]);
      expect(seen("x = '''\nThe whole folder\n''';"), ['\nThe whole folder\n']);
    });

    test('leaves out comments, logs, lookups, details and SQL', () {
      expect(
          seen("// 'Not this one at all'\n/* 'Nor this one here' */"), isEmpty);
      expect(seen("debugPrint('Could not do the thing');"), isEmpty);
      expect(seen("if (s.startsWith('Could not find')) {}"), isEmpty);
      expect(seen("f(details: 'no folder at that path');"), isEmpty);
      expect(seen("db.select('SELECT id FROM nodes WHERE id = ?');"), isEmpty);
      expect(seen("import 'package:a/b.dart';"), isEmpty);
    });
  });
}
