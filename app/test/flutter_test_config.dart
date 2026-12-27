// Runs around every test file in this folder (Flutter picks it up by name),
// the browser ones too, so it imports nothing that needs dart:io.
//
// Turns off the background tidy of old backups, so no test ends with its
// timer pending.
import 'dart:async';

import 'package:openote/features.dart';
import 'package:openote/sync/default_backup_switch.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  backupTidyOn = false;
  // Releases ship with class features off. The tests keep them on; `class_features_off_test.dart` checks the off state.
  Features.classes = true;
  await testMain();
}
