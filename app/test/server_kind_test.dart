import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/server_account.dart';

void main() {
  test('a server made as School or Business is an organisation now', () {
    expect(serverKindOf('school'), 'organisation');
    expect(serverKindOf('business'), 'organisation');
    expect(serverKindOf('organisation'), 'organisation');
    expect(serverKindOf('personal'), 'personal');
    expect(serverKindOf(null), 'organisation');
  });
}
