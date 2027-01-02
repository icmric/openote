// Largest files: what a notebook's blobs are, and whose they are.
//
// Made-up files in a temporary folder; no notebook is read.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/store/largest_files.dart';
import 'package:openote/store/space_scan.dart';
import 'package:path/path.dart' as p;

String _hash(int n) => n.toRadixString(16).padLeft(64, '0');

void main() {
  group('kindOfBlobHead', () {
    test('names what the first bytes say', () {
      expect(kindOfBlobHead([0x4F, 0x49, 0x53, 0x31, 1, 1]), SpaceKind.drawing);
      expect(kindOfBlobHead('%PDF-1.7'.codeUnits), SpaceKind.pdf);
      expect(kindOfBlobHead([0x89, 0x50, 0x4E, 0x47, 13, 10]), SpaceKind.picture);
      expect(kindOfBlobHead([0xFF, 0xD8, 0xFF, 0xE0]), SpaceKind.picture);
      expect(kindOfBlobHead('RIFF\x00\x00\x00\x00WEBP'.codeUnits),
          SpaceKind.picture);
    });
    test('does not guess', () {
      expect(kindOfBlobHead(const []), SpaceKind.other);
      expect(kindOfBlobHead('PK\x03\x04zip'.codeUnits), SpaceKind.other);
      expect(kindOfBlobHead('RIFF\x00\x00\x00\x00WAVE'.codeUnits),
          SpaceKind.other);
    });
  });

  group('scanBlobsFolder', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('openote-space-'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('sizes and sorts what is there, and skips what is not a blob', () {
      File(p.join(dir.path, '${_hash(1)}.blob'))
          .writeAsBytesSync([0x25, 0x50, 0x44, 0x46, 1, 2, 3, 4]);
      File(p.join(dir.path, _hash(2)))
          .writeAsBytesSync([0x4F, 0x49, 0x53, 0x31, 9]);
      File(p.join(dir.path, 'notes.txt')).writeAsStringSync('stray');
      final got = {for (final e in scanBlobsFolder(dir.path)) e.hash: e};
      expect(got.length, 2);
      expect(got[_hash(1)]!.kind, SpaceKind.pdf);
      expect(got[_hash(1)]!.bytes, 8);
      expect(got[_hash(2)]!.kind, SpaceKind.drawing);
      final t = SpaceTotals.of(got.values);
      expect(t.pdfBytes, 8);
      expect(t.drawingBytes, 5);
      expect(t.addedBytes, 8);
    });

    test('a missing folder is empty', () {
      expect(scanBlobsFolder(p.join(dir.path, 'nope')), isEmpty);
    });
  });

  group('pagesOfSavedHashes', () {
    test('names the page a save was made on, and says nothing when two disagree',
        () {
      final dir = Directory.systemTemp.createTempSync('onote_ops_');
      addTearDown(() => dir.deleteSync(recursive: true));
      File(p.join(dir.path, 'a.oplog')).writeAsStringSync([
        '{"op":"block.set","d":{"pageId":"p1","block":{"blob":"sha256:${_hash(1)}"}}}',
        '{"op":"block.set","d":{"pageId":"p1","block":{"blob":"sha256:${_hash(2)}"}}}',
        '{"op":"block.set","d":{"pageId":"p2","block":{"blob":"sha256:${_hash(2)}"}}}',
        'not json ${_hash(3)}',
      ].join('\n'));
      final got = pagesOfSavedHashes(
          dir.path, {_hash(1), _hash(2), _hash(3), _hash(4)});
      expect(got, {_hash(1): 'p1'});
    });
    test('a missing folder says nothing', () {
      expect(pagesOfSavedHashes('/no/such/folder', {_hash(1)}), isEmpty);
    });
  });

  group('buildLargestFiles', () {
    final nodes = {
      's1': const SpaceNode(id: 's1', kind: 'section', title: 'Maths'),
      'p1': const SpaceNode(
          id: 'p1', kind: 'page', title: 'Week 4', parentId: 's1'),
      'p2': const SpaceNode(
          id: 'p2', kind: 'page', title: 'Old', parentId: 's1', deleted: true),
      's2': const SpaceNode(
          id: 's2', kind: 'section', title: 'Gone', deleted: true),
      'p3': const SpaceNode(
          id: 'p3', kind: 'page', title: 'Inside', parentId: 's2'),
    };

    test('places each file, biggest first, and counts a shared file once', () {
      final entries = [
        BlobEntry(_hash(1), 60, SpaceKind.pdf),
        BlobEntry(_hash(2), 5, SpaceKind.picture),
        BlobEntry(_hash(3), 30, SpaceKind.picture), // only a binned page
        BlobEntry(_hash(4), 20, SpaceKind.drawing), // no page: earlier save
        BlobEntry(_hash(5), 7, SpaceKind.other), // no page
        BlobEntry(_hash(6), 4, SpaceKind.picture), // page in a binned section
        BlobEntry(_hash(7), 3, SpaceKind.picture), // names a page that is gone
      ];
      final rows = buildLargestFiles(entries: entries, refs: {
        _hash(1): {'p1'},
        _hash(2): {'p1', 'p2'},
        _hash(3): {'p2'},
        _hash(6): {'p3'},
        _hash(7): {'zzz'},
      }, nodes: nodes);

      expect([for (final r in rows) r.group], [
        LargestGroup.page,
        LargestGroup.recycleBin,
        LargestGroup.earlierDrawings,
        LargestGroup.unused,
      ]);
      final page = rows.first;
      expect(page.title, 'Week 4');
      expect(page.section, 'Maths');
      expect(page.bytes, 65);
      expect(page.count, 2);
      expect(page.files.first.hash, _hash(1));
      // Binned page, and a page whose section is binned, are the bin's.
      expect(rows[1].bytes, 34);
      expect(rows[1].pages, 2);
      expect(rows[2].bytes, 20);
      // A reference to a page that is not in the tree proves nothing.
      expect(rows[3].bytes, 10);
      expect(rows.fold<int>(0, (a, r) => a + r.bytes),
          entries.fold<int>(0, (a, e) => a + e.bytes));
    });

    test('earlier saves go to the page they were made on, and the bin lists its pages',
        () {
      final entries = [
        BlobEntry(_hash(1), 50, SpaceKind.drawing), // shown
        BlobEntry(_hash(2), 30, SpaceKind.drawing), // earlier save of p1
        BlobEntry(_hash(3), 20, SpaceKind.drawing), // earlier save, page unknown
        BlobEntry(_hash(4), 40, SpaceKind.drawing), // earlier save of a binned page
      ];
      final rows = buildLargestFiles(
        entries: entries,
        refs: {
          _hash(1): {nodes.keys.first},
        },
        nodes: nodes,
        boxes: {
          nodes.keys.first: {_hash(1): 'box1'},
        },
        earlierPage: {
          _hash(2): nodes.keys.first,
          _hash(4): nodes.entries.firstWhere((e) => e.value.deleted).key,
        },
      );
      final page = rows.firstWhere((r) => r.group == LargestGroup.page);
      expect(page.bytes, 80);
      expect(page.earlierHere.map((e) => e.hash), [_hash(2)]);
      expect(page.boxOf[_hash(1)], 'box1');
      final bin = rows.firstWhere((r) => r.group == LargestGroup.recycleBin);
      expect(bin.binPages.single.bytes, 40);
      expect(rows.firstWhere((r) => r.group == LargestGroup.earlierDrawings).bytes,
          20);
    });

    test('empty groups are left out', () {
      expect(buildLargestFiles(entries: const [], refs: const {}, nodes: nodes),
          isEmpty);
    });
  });
}
