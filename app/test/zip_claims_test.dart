// A zip's sizes are the sender's claims. An entry that claims more than its
// bytes could ever hold must make the whole file unreadable, before anything
// is inflated (cluster 3 of the issue sweep).
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/xlsx_import.dart';
import 'package:openote/export/zip_claims.dart';

/// A zip with [files], then every declared uncompressed size rewritten to
/// [claim], in the local headers and in the central directory.
Uint8List lying(Map<String, List<int>> files, int claim) {
  final a = Archive();
  files.forEach((n, b) => a.addFile(ArchiveFile(n, b.length, b)));
  final z = Uint8List.fromList(ZipEncoder().encode(a));
  final bd = ByteData.sublistView(z);
  for (var i = 0; i + 46 < z.length; i++) {
    final sig = bd.getUint32(i, Endian.little);
    if (sig == 0x04034b50) bd.setUint32(i + 22, claim, Endian.little);
    if (sig == 0x02014b50) bd.setUint32(i + 24, claim, Endian.little);
  }
  return z;
}

void main() {
  entryTests();
  final files = {'a.txt': utf8.encode('hello hello hello hello ' * 20)};

  test('an honest zip fits', () {
    final z = ZipEncoder().encode(Archive()
      ..addFile(ArchiveFile('a.txt', 5, utf8.encode('hello'))));
    expect(zipClaimsFit(ZipDecoder().decodeBytes(z)), isTrue);
  });

  test('an entry claiming far more than its bytes can hold is refused', () {
    final z = lying(files, 0x7FFFFFF0);
    final archive = ZipDecoder().decodeBytes(z);
    expect(archive.files.first.size, 0x7FFFFFF0, reason: 'the lie is in place');
    expect(zipClaimsFit(archive), isFalse);
  });

  test('a claim over the format\'s own limit is refused', () {
    final a = Archive()
      ..addFile(ArchiveFile('big', 100000, List.filled(100000, 0)));
    final archive = ZipDecoder().decodeBytes(ZipEncoder().encode(a));
    expect(zipClaimsFit(archive), isTrue);
    expect(zipClaimsFit(archive, maxEntry: 1000), isFalse);
    expect(zipClaimsFit(archive, maxTotal: 1000), isFalse);
  });

  test('an xlsx whose entry lies about its size reads as not an xlsx', () {
    final parts = {
      'xl/workbook.xml': utf8.encode('<workbook xmlns:r="r"><sheets>'
          '<sheet name="S" r:id="rId1"/></sheets></workbook>'),
      'xl/worksheets/sheet1.xml': utf8.encode('<worksheet><sheetData>'
          '<row r="1"><c r="A1" t="inlineStr"><is><t>hi</t></is></c></row>'
          '</sheetData></worksheet>'),
    };
    final a = Archive();
    parts.forEach((n, b) => a.addFile(ArchiveFile(n, b.length, b)));
    final real = Uint8List.fromList(ZipEncoder().encode(a));
    expect(readXlsxRows(real), isNotNull, reason: 'the fixture is a real xlsx');
    expect(readXlsxRows(lying(parts, 0x7FFFFFF0)), isNull);
  });
}

void entryTests() {
  test('an entry that declares ten bytes and holds megabytes is refused', () {
    final big = Uint8List(4 << 20);
    final z = lying({'a.bin': big}, 10);
    final archive = ZipDecoder().decodeBytes(z);
    expect(archive.files.first.size, 10);
    expect(zipClaimsFit(archive), isTrue, reason: 'the declared size alone looks fine');
    expect(() => zipEntryBytes(archive.files.first), throwsFormatException);
  });

  test('an honest entry, deflated or stored, comes back whole', () {
    final text = utf8.encode('hello ' * 500);
    final a = Archive()
      ..addFile(ArchiveFile('d.txt', text.length, text))
      ..addFile(ArchiveFile.noCompress('s.txt', 5, utf8.encode('hello')));
    final back = ZipDecoder().decodeBytes(ZipEncoder().encode(a));
    expect(zipEntryBytes(back.findFile('d.txt')!), text);
    expect(zipEntryBytes(back.findFile('s.txt')!), utf8.encode('hello'));
  });
}
