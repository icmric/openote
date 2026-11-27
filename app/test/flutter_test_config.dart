// Runs around every test file in this folder (Flutter picks it up by name).
//
// Turns off the backup every notebook gets on its device by default: with it
// on, every test that saves a notebook would also write a backup into its
// temporary workspace. The tests of backups turn it back on for themselves.
import 'dart:async';

import 'package:openote/state/app_state.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppState.defaultBackupsOn = false;
  await testMain();
}
