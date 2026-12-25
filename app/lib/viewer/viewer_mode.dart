/// True only in the web viewer build (`lib/main_viewer.dart`): a browser page
/// that reads one shared notebook, as against the browser demo.
///
/// The few places that must differ read this rather than guessing from the
/// platform, because the demo and the viewer are both web builds.
bool inWebViewer = false;
