import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/server_address.dart';

void main() {
  test('a server name becomes the first part of its address', () {
    expect(addressPrefixFromName('Eric’s notebooks'), 'erics-notebooks');
    expect(addressPrefixFromName('  North High School  '), 'north-high-school');
    expect(addressPrefixFromName('a.b'), 'a-b');
  });

  test('a name with nothing an address can hold gives nothing', () {
    expect(addressPrefixFromName('笔记'), isNull);
    expect(addressPrefixFromName('   '), isNull);
  });

  test('a long name is cut short and never ends in a dash', () {
    final p = addressPrefixFromName(
        'The very long name of a school with many words in it')!;
    expect(p.length, lessThanOrEqualTo(30));
    expect(p.endsWith('-'), isFalse);
    expect(validAddressPrefix(p, zone: 'example.com'), isTrue);
  });
}
