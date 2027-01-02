/// Where no browser window can be opened (the web viewer): links are not
/// imported, and the screen says so.
library;

import 'dart:io';

import 'graph_problem.dart';
import 'link_browser.dart';
import 'share_files.dart';

PublicLinkSession newPublicLinkSession() => _NoBrowser();

class _NoBrowser implements PublicLinkSession {
  @override
  Future<PublicNotebook> open(Uri link, {PublicLinkStageCallback? onStage}) =>
      Future.error(ShareFilesException(GraphProblem.noBrowserComponent,
          // stays-english: technical detail, under Details (advanced)
          step: 'opening: not available here'));

  @override
  Future<void> download(PublicNotebook nb, Directory into,
          {void Function(int done, int total)? onProgress,
      void Function(ShareFile file, File saved)? onFile,
      void Function(int bytes)? onBytes}) =>
      Future.error(ShareFilesException(GraphProblem.noBrowserComponent));

  @override
  Future<void> close() async {}
}
