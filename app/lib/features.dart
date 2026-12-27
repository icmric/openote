/// Which parts of the app are switched on. Pure Dart, so it works in the browser build and in tests.
library;

/// **Class features**: the Class notebook layout, class teams, hand-outs, hand-in, marking, feedback, sending a page
/// for review, and the import of a OneNote class notebook. Parked for launch (Eric, 27 Dec 2026), so this is **off in
/// releases**. Nothing is deleted: notebooks, pages, worths and feedback already on a device stay as they are and open
/// as ordinary notebooks and pages. See docs/planning/class-features-parked.md for what is behind it and what is left.
///
/// Turn it on for testing, in a build or a run, with
/// `--dart-define=OPENOTE_CLASS_FEATURES=true`. Tests turn it on in `test/flutter_test_config.dart` and the one
/// test of the off state turns it off again.
abstract final class Features {
  static bool classes = const bool.fromEnvironment('OPENOTE_CLASS_FEATURES');
}
