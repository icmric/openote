// Whether a notebook is given its default backup on this device.
//
// On in the app. Off for the test suite as a whole
// (`test/flutter_test_config.dart`), so the thousands of tests that save a
// notebook don't each write a backup; the tests of backups turn it on.
//
// In a file of its own, with no imports, because the test config runs before
// every test file, the browser ones too: it must not pull in anything that
// needs dart:io (AppState does).
library;

bool defaultBackupsOn = true;
