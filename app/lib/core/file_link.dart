/// A link in a note to a file or folder on this device (issue #117).
///
/// **Note text is untrusted**: a shared or imported notebook can hold a link a
/// stranger wrote. So [FileLink.parse] takes only a plain path on this
/// device's own disks, and [FileLink.look] refuses anything that would run.
/// What is left is still only opened after the person says yes to the file's
/// name and folder (`ui/file_link_dialog.dart`). `file:` stays out of
/// [PlatformOpen.isOpenableUrl], so nothing else opens one.
///
/// **A network path is refused before the disk is touched**, and before
/// anybody is asked: only looking whether `\\server\share` exists makes
/// Windows sign in to that server, which hands a stranger's server the
/// person's password hash.
library;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:path/path.dart' as p;

import 'platform_open.dart';

enum FileLinkState {
  /// A program or a script, or something that would start one.
  runs,

  /// Nothing there on this device.
  missing,
  file,
  folder,
}

class FileLink {
  const FileLink._(this.path, this._windows);

  /// The full path, in this device's own spelling.
  final String path;
  final bool _windows;

  p.Context get _ctx =>
      p.Context(style: _windows ? p.Style.windows : p.Style.posix);

  /// The file's or folder's own name.
  String get name => _plain(_ctx.basename(path));

  /// The folder it is in.
  String get folder => _plain(_ctx.dirname(path));

  static bool get _onWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// For a screenshot, which is drawn as if on a phone.
  @visibleForTesting
  static bool? debugSupported;

  /// Whether this device can make and open these at all.
  static bool get supported => debugSupported ??
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.windows ||
        TargetPlatform.macOS ||
        TargetPlatform.linux =>
          true,
        _ => false,
      };

  static bool isFileLink(String url) =>
      url.trimLeft().toLowerCase().startsWith('file:');

  /// The path [url] names, or null when it is not a plain one on this device.
  static FileLink? parse(String url, {bool? windows}) {
    final onWindows = windows ?? _onWindows;
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'file' || uri.host.isNotEmpty) return null;
    if (uri.hasQuery || uri.hasFragment) return null;
    final String path;
    try {
      path = uri.toFilePath(windows: onWindows);
    } catch (_) {
      return null; // badly encoded, or not a path at all
    }
    return ofPath(path, windows: onWindows);
  }

  /// What a link this device cannot follow points at, when it is a plain path
  /// on another kind of device (`D:\\Uni` read on a Mac), or null.
  static String? nameElsewhere(String url) =>
      (parse(url, windows: true) ?? parse(url, windows: false))?.name;

  /// [path], when it is one a link may name.
  static FileLink? ofPath(String path, {bool? windows}) {
    final onWindows = windows ?? _onWindows;
    if (path.contains(RegExp(r'[\x00-\x1f\x7f]'))) return null;
    if (onWindows) {
      // A drive letter, and no second colon (a hidden stream beside the file).
      if (!RegExp(r'^[A-Za-z]:[\\/][^:]*$').hasMatch(path)) return null;
    } else {
      if (!path.startsWith('/') || path.startsWith('//')) return null;
    }
    final ctx = p.Context(style: onWindows ? p.Style.windows : p.Style.posix);
    return FileLink._(ctx.normalize(path), onWindows);
  }

  /// The address written into the note. Brackets are encoded because the link
  /// grammar ends an address at one.
  String get url => Uri.file(path, windows: _windows)
      .toString()
      .replaceAll('(', '%28')
      .replaceAll(')', '%29');

  /// What is there now.
  FileLinkState look() {
    // By name first, so a refusal does not depend on the file being here.
    if (_runs(path)) return FileLinkState.runs;
    final real = PlatformOpen.resolved(path);
    if (real == null) return FileLinkState.missing;
    // A shortcut can point at something its own name does not say. (A mapped
    // network drive also reads as its `\\\\server` here: the person set that one
    // up, so it is fine.)
    if (_runs(real) || PlatformOpen.isUntypedProgram(real)) {
      return FileLinkState.runs;
    }
    return PlatformOpen.isFolder(real)
        ? FileLinkState.folder
        : FileLinkState.file;
  }

  bool _runs(String path) {
    final name = _ctx.basename(path);
    // `name.{class id}` is not a folder to Windows but whatever that id says.
    return PlatformOpen.isExecutableName(name) ||
        (_windows && name.contains('.{'));
  }

  /// Open it. Looks again first: the question may have been on screen a while.
  Future<bool> open() async => switch (look()) {
        FileLinkState.file => PlatformOpen.file(path),
        FileLinkState.folder => PlatformOpen.folder(path),
        _ => false,
      };

  /// Without the invisible characters that reorder text, which can make
  /// `gpj.exe` read as `exe.jpg`.
  static String _plain(String s) => s.replaceAll(
      RegExp('[\u061c\u200b-\u200f\u202a-\u202e\u2060-\u2069\ufeff]'), '\ufffd');
}
