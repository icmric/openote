// Reading a recovery code or backup key back from the .txt the person saved,
// or from a paste of the whole file.
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/ui/code_from_file.dart';

const _code = 'K7QM-2XPA-9RTB-4WCE-H8NV-3JDF';

void main() {
  test('the code is found in the whole saved file, not the address in it', () {
    const file = 'Openote recovery code: $_code\r\n'
        'Address: https://server3.eric-mcclelland19.workers.dev\r\n';
    expect(codeFromText(file), _code);
    expect(codeFromText(_code), _code);
    expect(codeFromText('  $_code \n'), _code);
  });

  test('a file with no code is not taken for one', () {
    expect(codeFromText(''), isNull);
    expect(codeFromText('Address: https://example.org\nHello there'), isNull);
    expect(codeFromText('Openote recovery code:'), isNull);
  });

  test('a lone short key without groups is still taken as typed', () {
    expect(codeFromText('abc123xyz\n'), 'abc123xyz');
  });

  test('pasting the whole file into a field leaves only the code', () {
    final c = TextEditingController(
        text:
            'Openote recovery code: $_code\r\nAddress: https://x.example\r\n');
    tidyPastedCode(c);
    expect(c.text, _code);
    // What was typed by hand is left alone.
    final typed = TextEditingController(text: 'K7QM-2X');
    tidyPastedCode(typed);
    expect(typed.text, 'K7QM-2X');
  });

  test(
      'opening a file gives its code, an empty answer for a file with none, '
      'and null when nothing was chosen', () async {
    final dir = Directory.systemTemp.createTempSync('onote_code_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final good = File('${dir.path}/a.txt')
      ..writeAsStringSync('Openote backup key: $_code\r\n');
    final none = File('${dir.path}/b.txt')..writeAsStringSync('nothing here\n');
    expect(await openCodeFile(choose: () async => XFile(good.path)), _code);
    expect(await openCodeFile(choose: () async => XFile(none.path)), '');
    expect(await openCodeFile(choose: () async => null), isNull);
    expect(
        await openCodeFile(
            choose: () async => XFile('${dir.path}/missing.txt')),
        '');
  });
}
