// Adds a page with several large pictures to the first notebook of the fixture
// in PROBE_DIR. Not a real test: a fixture builder for timing, kept out of the
// repository. Pictures are uncompressed bitmaps (no image library is needed to
// write one), 2400 x 1600, so each one is a large decode.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'dart:typed_data';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  test('add a page with large pictures', () async {
    if (Platform.environment['PROBE_DIR'] == null) return; // a fixture builder, run by hand or by the speed check
    if (!initSqliteForTests()) return;
    AppState.syncLogEnabled = true;
    final dir = Directory(Platform.environment['PROBE_DIR']!);
    final n = int.parse(Platform.environment['PROBE_PICS'] ?? '6');
    final repo = await Repository.openAt(dir);
    final nb = repo.notebooks.first;
    final app = AppState(repo)..spellCheckEnabled = false;
    app.notebookId = nb.id;
    app.reloadNodes();
    final section = app.nodes.firstWhere((x) => x.kind == NodeKind.section);
    final page = app.importNode(
        nb.id,
        TreeNode(
            kind: NodeKind.page,
            parentId: section.id,
            title: 'Pictures',
            position: 'a000000'));
    final rnd = Random(3);
    final blocks = <Block>[];
    for (var i = 0; i < n; i++) {
      final bytes = _bitmap(2400, 1600, rnd, i);
      stdout.writeln('PICTURE $i ${bytes.length} bytes');
      final hash = app.addBlob(bytes, 'image/bmp');
      blocks.add(Block(
          type: BlockType.image,
          x: 40 + (i % 2) * 520,
          y: 100.0 + (i ~/ 2) * 380,
          w: 500,
          h: 333,
          content: {'blob': 'sha256:$hash', 'mime': 'image/bmp'}));
    }
    app.importPage(nb.id, page.id, blocks, PageProps());
    app.cancelPendingSave();
    repo.dispose();
  }, timeout: const Timeout(Duration(minutes: 10)));
}

/// A 24-bit BMP of noisy colour.
Uint8List _bitmap(int w, int h, Random rnd, int seed) {
  final row = (w * 3 + 3) & ~3;
  final size = 54 + row * h;
  final out = Uint8List(size);
  final d = ByteData.view(out.buffer);
  out[0] = 0x42;
  out[1] = 0x4d;
  d.setUint32(2, size, Endian.little);
  d.setUint32(10, 54, Endian.little);
  d.setUint32(14, 40, Endian.little);
  d.setInt32(18, w, Endian.little);
  d.setInt32(22, h, Endian.little);
  d.setUint16(26, 1, Endian.little);
  d.setUint16(28, 24, Endian.little);
  d.setUint32(34, row * h, Endian.little);
  for (var i = 54; i < size; i++) {
    out[i] = (rnd.nextInt(256) + seed * 37) & 255;
  }
  return out;
}
