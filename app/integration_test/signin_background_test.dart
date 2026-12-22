// The end of a Google or Microsoft sign-in comes back to the app through a
// loopback address (127.0.0.1) while the person's browser is in front and the
// app is in the background. Run by tool/android_server_tests.sh, which presses
// Home, waits, and then makes the request the browser would make.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:openote/sync/server_account.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('the sign-in listener still answers after the app has been in the background',
      () async {
    final l = await ServerSignInListener.open('https://notes.example', port: 38911);
    for (var i = 0; i < 2400 && l.secret == null; i++) {
      // sleep-ok: waiting for the script's request
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    final got = l.secret;
    await l.close();
    // The script reads this file (run-as): the runner can hang on the way out
    // after the app was sent away, and a test's prints do not reach the device log.
    File('${Directory.systemTemp.path}/signin_result')
        .writeAsStringSync(got == 'abc123' ? 'ok' : 'wrong:$got');
    expect(got, 'abc123');
    expect(Platform.isAndroid, isTrue);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
