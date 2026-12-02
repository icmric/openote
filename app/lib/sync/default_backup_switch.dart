// Whether the app tidies old backups in the background after start-up.
//
// On in the app. Off for the test suite as a whole
// (`test/flutter_test_config.dart`), so no test ends with its timer pending.
//
// In a file of its own, with no imports, because the test config runs before
// every test file, the browser ones too: it must not pull in anything that
// needs dart:io (AppState does).
library;

bool backupTidyOn = true;
