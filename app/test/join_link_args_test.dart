// `openote://join?server=…&code=…` (docs/server/21, S-L2): the link a server's
// page opens. Only a well formed one is taken, and it names a server and a
// code and nothing else.

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/startup_args.dart';

void main() {
  test('a join link gives the server and the code, as the box shows them', () {
    expect(
        joinLinkParts(
            'openote://join?server=https%3A%2F%2Fnotes.school.example&code=482916'),
        (address: 'https://notes.school.example', code: '482 916', token: null));
    expect(
        joinLinkParts('openote://join?server=http://192.168.1.5:8787&code=7hmvq2kd'),
        (address: 'http://192.168.1.5:8787', code: '7HMV-Q2KD', token: null));
  });

  test('a view link also gives its secret, and only a well-formed one', () {
    expect(
        joinLinkParts(
            'openote://join?server=https%3A%2F%2Fnotes.school.example&code=4829167&token=BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB'),
        (address: 'https://notes.school.example', code: '482 9167', token: 'BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB'));
    expect(
        joinLinkParts(
            'openote://join?server=https%3A%2F%2Fnotes.school.example&code=4829167&token=short')?.token,
        isNull);
  });

  test('anything else is not a join link', () {
    for (final bad in [
      '',
      'https://notes.school.example/j/482916',
      'openote://open?server=https://x.example&code=482916',
      'openote://join?server=https://x.example',
      'openote://join?code=482916',
      'openote://join?server=https://x.example&code=48291',
      'openote://join?server=ftp://x.example&code=482916',
      'openote://join?server=https://x.example/path&code=482916',
      'C:\\Notes\\Physics.onotebook',
    ]) {
      expect(joinLinkParts(bad), isNull, reason: bad);
    }
  });

  test('the command line is searched for one, switches and paths skipped', () {
    expect(
        joinLinkFromArgs([
          '--flag',
          'x.onotebook',
          'openote://join?server=https://x.example&code=482916'
        ]),
        'openote://join?server=https://x.example&code=482916');
    expect(joinLinkFromArgs(['--flag', 'x.onotebook']), isNull);
  });
}
