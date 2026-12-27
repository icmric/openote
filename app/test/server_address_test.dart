// The address a person gives their server: cleaned as they type, never a
// name the web cannot have (docs/server/16 and 24).
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/server_address.dart';

void main() {
  test('typing is cleaned: lower case, hyphens for spaces, no stray dots', () {
    expect(cleanAddressPrefix('My Notes'), 'my-notes');
    expect(cleanAddressPrefix('Notes..Team'), 'notes.team');
    expect(cleanAddressPrefix('-notes'), 'notes');
    expect(cleanAddressPrefix('a.-b'), 'a.b');
    expect(cleanAddressPrefix('café'), 'caf');
    expect(cleanAddressPrefix('notes_here/now'), 'notes-here-now');
    expect(cleanAddressPrefix('${'a' * 80}.b'), '${'a' * 63}.b');
  });

  test('a dangling hyphen or dot is kept while typing and dropped at the end',
      () {
    expect(cleanAddressPrefix('my-'), 'my-');
    expect(cleanAddressPrefix('my.'), 'my.');
    expect(finishAddressPrefix('my-'), 'my');
    expect(finishAddressPrefix('my.team.'), 'my.team');
  });

  test('which prefixes make an address', () {
    expect(validAddressPrefix('notes', zone: 'example.com'), isTrue);
    expect(validAddressPrefix('notes.team', zone: 'example.com'), isTrue);
    expect(validAddressPrefix('', zone: 'example.com'), isFalse);
    expect(validAddressPrefix('a.b.c.d.e', zone: 'example.com'), isFalse);
    expect(validAddressPrefix('${'a' * 64}', zone: 'example.com'), isFalse);
    expect(validAddressPrefix('notes', zone: 'x' * 250), isFalse);
  });

  test('the full address, and what it needs', () {
    expect(addressHost('Notes.Team', 'example.com'), 'notes.team.example.com');
    expect(addressHost('notes', null), isNull);
    expect(addressHost('', 'example.com'), isNull);
    expect(addressLevels('notes'), 1);
    expect(addressLevels('notes.team'), 2);
    expect(tunnelNeedsPaidCertificate('notes'), isFalse);
    expect(tunnelNeedsPaidCertificate('notes.team'), isTrue);
    expect(workerNameForPrefix('notes.team'), 'notes-team');
  });
}
