// The server tests, run ON an Android device or emulator (the Android workflow).
//
// It is test/server_e2e_test.dart unchanged: two app devices and a real
// Openote Server, here with the app code running on the phone. The server
// runs on the build machine; `adb reverse` lets the phone reach it at
// 127.0.0.1, and --dart-define gives the address and setup code.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/server_e2e_test.dart' as e2e;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // The file's own 4-minute allowance is a library annotation, which does not
  // survive being imported here; a group's timeout reaches every test in it.
  group('on a device', e2e.main, timeout: const Timeout(Duration(minutes: 4)));
}
