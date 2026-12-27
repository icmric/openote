/// A file open in the viewer: which one, what it is called and the page it is
/// on. The viewer is a window that floats over the page or docks like a panel;
/// this is what survives moving between the two.
class ViewerSession {
  ViewerSession({required this.hash, this.title, this.page = 0});

  /// The stored file.
  final String hash;
  final String? title;

  /// Zero-based, kept up to date as the person reads so a move between floating
  /// and docked comes back to the same page.
  int page;
}
