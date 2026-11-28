// Runs around every test file in this folder (Flutter picks it up by name),
// the browser ones too, so it imports nothing that needs dart:io.
//
// Turns off the backup every notebook gets on its device by default: with it
// on, every test that saves a notebook would also write a backup into its
// temporary workspace. The tests of backups turn it back on for themselves.
import 'dart:async';

import 'package:openote/sync/default_backup_switch.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  defaultBackupsOn = false;
  await testMain();
}
