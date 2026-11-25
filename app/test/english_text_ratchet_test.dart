// A ratchet for translation: no screen may gain English words written into
// the code (S14, owner 25 Nov: "there shouldnt be anything in the app which
// is tied just to english").
//
// Counted per file under lib/: a string literal with letters in it, in a
// place where it reaches the screen — `Text('…')`, `SelectableText('…')`, or
// a `label:`, `title:`, `tooltip:`, `message:` and the like — including the
// common shape where the literal is on the line after `Text(`, which the
// older per-line check could not see.
//
// The numbers may only go DOWN. A file that gains one fails; a file that
// loses one fails too, until its baseline below is lowered, so the list
// always says exactly what is left to move into lib/l10n. New files start at
// zero. Run with ONOTE_RATCHET_PRINT=1 to print the current counts.
//
// Words that are not English belong in a named constant (an example address,
// a product name): the check looks at literals written straight into those
// places, which is where a sentence for the reader would go.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Literals with words, per file, as of the last pass.
const _baseline = <String, int>{
  'canvas/block_view.dart': 1,
  'canvas/page_canvas.dart': 2,
  'canvas/page_title_view.dart': 2,
  'canvas/portal_view.dart': 4,
  'editor/board_block_view.dart': 4,
  'editor/code_cell.dart': 7,
  'editor/file_block_view.dart': 9,
  'editor/graph_block_view.dart': 1,
  'editor/inline_math_editor.dart': 3,
  'editor/live_markdown_engine.dart': 4,
  'editor/math_block_view.dart': 1,
  'editor/substitute_block_view.dart': 1,
  'editor/video_block_view.dart': 12,
  'export/import_job.dart': 7,
  'export/markdown_export.dart': 1,
  'export/md_import.dart': 1,
  'export/onenote_import.dart': 1,
  'export/open_export.dart': 3,
  'export/pdf_export.dart': 1,
  'export/pdf_import.dart': 1,
  'export/pdf_vector_export.dart': 3,
  'main.dart': 13,
  'markdown/md_render.dart': 1,
  'math/answer_menu.dart': 4,
  'math/math_field.dart': 2,
  'media/video_engine_dialog.dart': 3,
  'state/app_state.dart': 10,
  'store/repository.dart': 3,
  'ui/app_shell.dart': 1,
  'ui/color_picker.dart': 7,
  'ui/compacting_toolbar.dart': 1,
  'ui/context_menus.dart': 2,
  'ui/font_picker.dart': 6,
  'ui/import_progress.dart': 11,
  'ui/insert_portal_dialog.dart': 10,
  'ui/join_git_dialog.dart': 7,
  'ui/math_bar.dart': 17,
  'ui/media_link_dialog.dart': 15,
  'ui/notebook_manager.dart': 1,
  'ui/onenote_cloud_dialog.dart': 1,
  'ui/onote_dialog.dart': 1,
  'ui/open_notice_dialog.dart': 4,
  'ui/pdf_viewer_dialog.dart': 4,
  'ui/pen_test_dialog.dart': 2,
  'ui/shortcut_overlay.dart': 3,
  'ui/side_panel.dart': 1,
  'ui/sidebar.dart': 3,
  'ui/unfinished_import_bar.dart': 2,
};

/// A single- or double-quoted Dart literal on one line.
const _lit = r'''('(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*")''';

/// Where a literal reaches the screen: the start of each shape, before [_lit].
const _before = [
  r'\b(?:Text|SelectableText|TextSpan)\(\s*(?:text:\s*)?',
  r'\b(?:label|labelText|title|hintText|helperText|tooltip|message|'
      r'semanticLabel|semanticsLabel|confirmButtonText|subtitle|'
      r'errorText|counterText|prefixText|suffixText)\s*:\s*'
      r'(?:const\s+)?(?:Text\(\s*)?',
];

final _shapes = [for (final b in _before) RegExp('$b$_lit')];

/// Is there a word in this literal once interpolations are taken out?
bool _hasWords(String literal) => literal
    .replaceAll(RegExp(r'\$\{[^}]*\}'), '')
    .replaceAll(RegExp(r'\$\w+'), '')
    .contains(RegExp('[A-Za-z]{2,}'));

Map<String, int> _count() {
  final out = <String, int>{};
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) =>
          f.path.endsWith('.dart') &&
          !f.path.replaceAll('\\', '/').contains('/l10n/gen/'));
  for (final f in files) {
    // Comments out, so a quoted example in a doc comment is not counted.
    final text = f
        .readAsLinesSync()
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n');
    var n = 0;
    for (final shape in _shapes) {
      for (final m in shape.allMatches(text)) {
        if (_hasWords(m.group(1)!)) n++;
      }
    }
    if (n > 0) {
      out[f.path.replaceAll('\\', '/').substring('lib/'.length)] = n;
    }
  }
  return out;
}

void main() {
  test('no file writes more English into the screen than it did', () {
    final now = _count();
    if (Platform.environment['ONOTE_RATCHET_PRINT'] == '1') {
      final keys = now.keys.toList()..sort();
      // ignore: avoid_print
      print(keys.map((k) => "  '$k': ${now[k]},").join('\n'));
    }
    final grew = <String>[];
    final shrank = <String>[];
    for (final k in {...now.keys, ..._baseline.keys}) {
      final was = _baseline[k] ?? 0;
      final is_ = now[k] ?? 0;
      if (is_ > was) grew.add('$k: $was → $is_');
      if (is_ < was) shrank.add('$k: $was → $is_');
    }
    expect(grew, isEmpty,
        reason: 'these files gained English written into the code; put the '
            'words in lib/l10n/app_en.arb (and the other six languages):\n'
            '${grew.join('\n')}');
    expect(shrank, isEmpty,
        reason: 'good — these files have less English in them now; lower '
            'their numbers in _baseline so they cannot creep back:\n'
            '${shrank.join('\n')}');
  });

  test('the Sync dialog is fully translated', () {
    expect(_count()['ui/sync_dialog.dart'], isNull);
  });
}
