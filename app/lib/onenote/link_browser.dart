/// **Read a public OneNote link without signing in.**
///
/// A notebook shared as "Anyone with the link can view" opens for a guest in
/// a browser. This opens the pasted link in a hidden window of the device's
/// own browser engine (WebView2, WebKitGTK or WKWebView), lists the notebook's
/// `.one` files with the guest session Microsoft gives that window, and takes
/// them back into Openote. Nothing is signed in, so a notebook that asks for a
/// sign-in is refused, never worked around.
///
/// Rules this keeps:
///  * a fresh private profile each time, deleted afterwards, so no one's
///    sign-in is used or kept;
///  * the window may only go to Microsoft's OneDrive and SharePoint addresses;
///  * the pasted link is never logged or put in an error message.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';

import 'share_files.dart';

/// What was found at a public link.
class PublicNotebook {
  const PublicNotebook(
      {required this.files,
      required this.name,
      required this.hiddenItems,
      this.tocs = const []});

  /// The `.one` files the link shows, `/`-joined relative paths.
  final List<ShareFile> files;

  /// The tables of contents (`Open Notebook.onetoc2`): small files that say
  /// which section comes first and what colour it is. Fetched with the rest,
  /// but they are not sections and are not counted as such.
  final List<ShareFile> tocs;
  final String name;

  /// How many items the notebook holds that the link does not show, because
  /// they have their own permissions (the parts of a class notebook).
  final int hiddenItems;

  SharedNotebookFiles get asFiles =>
      SharedNotebookFiles(name: name, files: files);
}

/// Where a link import has got to, so the window can say what it is doing
/// instead of one line for a minute or two.
enum PublicLinkStage { opening, waiting, listing, downloading, reading }

/// [done] and [total] count files (or sections, while reading); [bytes] and
/// [totalBytes] count what has come across of what the link lists.
typedef PublicLinkStageCallback = void Function(PublicLinkStage stage,
    {int done, int total, int bytes, int totalBytes});

/// How long a step may go without anything coming before it is called stuck.
const Duration kLinkStallLimit = Duration(seconds: 45);

/// How many files come in side by side. One connection to Microsoft is often
/// slower than the line it runs on; a few together use it better. Kept small:
/// each file is held whole in the hidden window while it is handed over.
const int kLinkParallel = 3;

/// A way to list and fetch a public link. The app uses [WebviewPublicLink];
/// tests use a stand-in.
abstract class PublicLinkSession {
  Future<PublicNotebook> open(Uri link, {PublicLinkStageCallback? onStage});

  /// Fetch every file of [nb] into [into], at the same relative paths.
  ///
  /// [onFile] is told as each file is complete, so the next step can begin on
  /// it while the others are still coming. [onBytes] gets the running total.
  Future<void> download(PublicNotebook nb, Directory into,
      {void Function(int done, int total)? onProgress,
      void Function(ShareFile file, File saved)? onFile,
      void Function(int bytes)? onBytes});

  /// Close the window and delete its private profile. Safe to call twice.
  Future<void> close();
}

/// Only these may be visited. Sign-in addresses are deliberately absent: a
/// link that leads there is not public.
bool isAllowedPublicLinkHost(String host) {
  final h = host.toLowerCase();
  return h == '1drv.ms' ||
      h == 'onedrive.live.com' ||
      h == '1drv.com' ||
      h.endsWith('.1drv.com') ||
      (h.endsWith('.sharepoint.com') && h.length > '.sharepoint.com'.length);
}

/// Addresses a test may add to stand in for Microsoft's, read only inside an
/// `assert`, so a released Openote can never be pointed anywhere else.
@visibleForTesting
final Set<String> debugPublicLinkHosts = <String>{};

/// Whether the window may go to [u]: Microsoft's addresses over https. (A test
/// may add a plain local address; see [debugPublicLinkHosts].)
bool isAllowedPublicLinkUri(Uri u) {
  if (u.scheme == 'https' && isAllowedPublicLinkHost(u.host)) return true;
  var test = false;
  assert(() {
    test = debugPublicLinkHosts.contains(u.host.toLowerCase());
    return true;
  }());
  return test;
}

/// A Microsoft sign-in page: the link is not public.
bool isSignInHost(String host) {
  final h = host.toLowerCase();
  return h == 'login.microsoftonline.com' ||
      h == 'login.live.com' ||
      h == 'login.microsoft.com' ||
      h.endsWith('.login.microsoftonline.com');
}

/// Whether this device can open links this way.
bool get publicLinkBrowserSupported =>
    !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);
