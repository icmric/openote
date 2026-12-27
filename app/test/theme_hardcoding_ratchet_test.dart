// A ratchet for the theme catalogue (#12): the app must follow the chosen
// theme, so a widget outside `lib/theme/` should ask the theme for a colour
// instead of deciding for itself.
//
// Three things are counted, per file, as lines containing:
//   * `Brightness.dark`                      — a hand-written light/dark branch;
//   * `Color(0x`                              — a raw colour;
//   * `OnoteColors.night|moon|paper|graphite` — a palette step picked by hand
//                                               (those belong to one theme).
//
// The numbers may only go DOWN. A file that gains one fails the test; a file
// that loses one fails it too, until its baseline below is lowered, so the
// list always says exactly what is left to move onto the theme's roles
// (`context.surfaces`, the colour scheme). New code starts at zero.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// (Brightness.dark, Color(0x, palette step) per file, as of the last pass.
const _baseline = <String, (int, int, int)>{
  'canvas/block_view.dart': (1, 0, 1),
  'canvas/ink_painter.dart': (0, 2, 0),
  'canvas/page_canvas.dart': (2, 0, 0),
  'canvas/portal_view.dart': (1, 0, 0),
  'editor/board_block_view.dart': (1, 0, 0),
  'editor/card_view.dart': (2, 2, 1),
  'editor/code_cell.dart': (1, 0, 2),
  'editor/code_highlight.dart': (0, 3, 0),
  'editor/file_block_view.dart': (0, 0, 1),
  'editor/fix_notice.dart': (0, 1, 0),
  'editor/inline_atom_view.dart': (0, 0, 1),
  'editor/inline_math_editor.dart': (3, 0, 0),
  'editor/inline_table.dart': (0, 0, 3),
  'editor/live_markdown_controller.dart': (0, 1, 4),
  'editor/table_block_view.dart': (1, 0, 0),
  'editor/text_block_view.dart': (1, 0, 2),
  'editor/video_block_view.dart': (0, 0, 2),
  'markdown/md_render.dart': (1, 4, 4),
  'math/math_field.dart': (2, 0, 0),
  'math/math_view.dart': (3, 0, 0),
  'model/tags.dart': (0, 9, 0),
  'spell/review_marks.dart': (0, 4, 0),
  'state/app_state.dart': (5, 0, 0),
  'ui/app_shell.dart': (1, 0, 0),
  'ui/color_picker.dart': (0, 1, 5),
  'ui/command_bar.dart': (3, 1, 2),
  'ui/shortcut_overlay.dart': (1, 0, 0),
  'ui/side_panel.dart': (1, 1, 0),
  'ui/sidebar.dart': (4, 3, 0),
  'ui/study_panel.dart': (1, 0, 0),
  'ui/theme_gallery.dart': (3, 0, 0),
};

void main() {
  test('no file hard-codes more theme colours than it did', () {
    final lib = Directory('lib');
    final dark = RegExp(r'Brightness\.dark');
    final raw = RegExp(r'Color\(0x');
    final step = RegExp(r'OnoteColors\.(night|moon|paper|graphite)[0-9]');

    final now = <String, (int, int, int)>{};
    for (final e in lib.listSync(recursive: true)) {
      if (e is! File || !e.path.endsWith('.dart')) continue;
      final path = e.path.replaceAll('\\', '/');
      final rel = path.substring(path.indexOf('lib/') + 4);
      if (rel.startsWith('theme/') || rel.startsWith('l10n/gen/')) continue;
      var a = 0, b = 0, c = 0;
      for (final line in e.readAsLinesSync()) {
        if (dark.hasMatch(line)) a++;
        if (raw.hasMatch(line)) b++;
        if (step.hasMatch(line)) c++;
      }
      if (a + b + c > 0) now[rel] = (a, b, c);
    }

    final worse = <String>[];
    final better = <String>[];
    for (final k in {...now.keys, ..._baseline.keys}) {
      final n = now[k] ?? (0, 0, 0);
      final o = _baseline[k] ?? (0, 0, 0);
      if (n.$1 > o.$1 || n.$2 > o.$2 || n.$3 > o.$3) {
        worse.add('$k: was $o, now $n');
      } else if (n != o) {
        better.add("  '$k': $n,");
      }
    }
    expect(worse, isEmpty,
        reason: 'These files hard-code colours the theme should supply. Use '
            'context.surfaces or the colour scheme instead (a new role in '
            'OnoteSurfaces if none fits).');
    expect(better, isEmpty,
        reason: 'These files improved. Lower their baseline to the numbers '
            'below, so the gain cannot be lost:\n${better.join('\n')}');
  });

  // The raw red and green are the light theme's: on a dark surface they are
  // too dim to read (style guide §3.5).
  test('red and green come from the theme, except under white words', () {
    final raw = RegExp(r'OnoteColors\.(danger|success)\b');
    final fill = RegExp(r'backgroundColor:\s*OnoteColors\.danger\b');
    // A colour a person picks, and a badge with white figures on it.
    const allowed = {'color_picker.dart', 'count_badge.dart'};
    final found = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final path = f.path.replaceAll(r'\', '/');
      if (path.startsWith('lib/theme/') ||
          allowed.contains(path.split('/').last)) {
        continue;
      }
      final src = f.readAsStringSync().replaceAll(fill, '');
      if (raw.hasMatch(src)) found.add(path);
    }
    expect(found, isEmpty,
        reason: 'Use context.surfaces.danger or .success.');
  });
}
