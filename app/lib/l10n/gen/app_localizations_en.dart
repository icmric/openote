// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get drawSpace => 'Space';

  @override
  String get barToolSpace =>
      'Drag down or across to make room. Drag back to take it away.';

  @override
  String atomNewerVersion(String version) {
    return 'Made in Openote $version';
  }

  @override
  String get atomNewerVersionUnknown => 'Made in a newer version of Openote';

  @override
  String get atomUpdateToView => 'Update Openote to view it';

  @override
  String get barBackToEquation => 'Back to the equation tools';

  @override
  String barBadgeCount(int count) {
    return '$count';
  }

  @override
  String barBold(String keys) {
    return 'Bold ($keys)';
  }

  @override
  String get barBulletList => 'Bullet list';

  @override
  String get barCheckbox => 'Checkbox';

  @override
  String get barClickIntoTextBox => 'Click in a text box first';

  @override
  String get barDueDateChange => 'Change due date';

  @override
  String get barDueDateClear => 'Clear due date';

  @override
  String get barDueDatePickerConfirm => 'Set';

  @override
  String get barDueDatePickerTitle => 'Due date';

  @override
  String get barDueDateSet => 'Due date';

  @override
  String get barEquationBadge => 'Equation';

  @override
  String get barEraserSplit => 'Erases only where you rub';

  @override
  String get barEraserWhole => 'Erases whole strokes';

  @override
  String get barEscWhenDone => 'Press Esc when done';

  @override
  String get barExport => 'Export';

  @override
  String get barExportCanvas => 'Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => 'Drawing only (.inkml)';

  @override
  String get barExportPdfPicture => 'PDF (as a picture)';

  @override
  String get barExportPrint => 'Print';

  @override
  String get barFindOnPage => 'Find on page';

  @override
  String barFindOnPageTip(String keys) {
    return 'Find on page ($keys)';
  }

  @override
  String get barFontSizeDefault => 'Default';

  @override
  String barFontSizePt(String size) {
    return '$size pt';
  }

  @override
  String get barHeading1 => 'Heading 1';

  @override
  String get barHighlight => 'Highlight';

  @override
  String get barInkColourTitle => 'Pen colour';

  @override
  String get barInkHighlighterColourTitle => 'Highlighter colour';

  @override
  String get barInkMoreColours => 'More colours';

  @override
  String get barInkPickColour => 'Pick a colour from the page';

  @override
  String get barInkPickingHint => 'Click the page to pick its colour.';

  @override
  String get barInlineCode => 'Inline code';

  @override
  String barItalic(String keys) {
    return 'Italic ($keys)';
  }

  @override
  String get barLassoHint => 'Draw around a drawing to select it';

  @override
  String get barNumberedList => 'Numbered list';

  @override
  String get barPageOverview => 'Page overview';

  @override
  String get barPlanner => 'Planner';

  @override
  String barPlannerOverdue(int count) {
    return 'Planner: $count today or overdue';
  }

  @override
  String barPlannerToday(int count) {
    return 'Planner: $count today';
  }

  @override
  String get barQuote => 'Quote';

  @override
  String barRedo(String keys) {
    return 'Redo ($keys)';
  }

  @override
  String barRemindersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders',
      one: '1 reminder',
    );
    return '$_temp0 waiting';
  }

  @override
  String barSaveFailed(String reason) {
    return 'Couldn’t save the file. $reason';
  }

  @override
  String get barSettings => 'Settings';

  @override
  String get barStrikethrough => 'Strikethrough';

  @override
  String get barStudy => 'Recap';

  @override
  String barStudyDue(int due, int total, String countdown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total flashcards',
      one: '1 flashcard',
    );
    return '$due of $_temp0 due in this section$countdown';
  }

  @override
  String get barStudyEmpty =>
      'Tag a line Question or Definition to make flashcards';

  @override
  String barStudyDeadlineCountdown(String when) {
    return ' · deadline $when';
  }

  @override
  String get barTabDraw => 'Draw';

  @override
  String get barTabHome => 'Home';

  @override
  String get barTabInsert => 'Insert';

  @override
  String get barTabPage => 'Page';

  @override
  String get barTagLine => 'Tag this line';

  @override
  String barTagged(String tags) {
    return 'Tagged: $tags';
  }

  @override
  String get barTextColour => 'Text colour';

  @override
  String get barTextFont => 'Font';

  @override
  String get barTextSize => 'Text size';

  @override
  String get barToolEraser => 'Eraser (E)';

  @override
  String get barToolHighlighter => 'Highlighter (H)';

  @override
  String get barToolLasso => 'Lasso';

  @override
  String get barToolPen => 'Pen (P)';

  @override
  String get barToolSelect => 'Select (V)';

  @override
  String get barToolText => 'Text (T)';

  @override
  String barUnderline(String keys) {
    return 'Underline ($keys)';
  }

  @override
  String barUndo(String keys) {
    return 'Undo ($keys)';
  }

  @override
  String canvasDeleteSelection(String keys) {
    return 'Delete ($keys)';
  }

  @override
  String canvasGroupSelection(String keys) {
    return 'Group ($keys)';
  }

  @override
  String canvasUngroupSelection(String keys) {
    return 'Ungroup ($keys)';
  }

  @override
  String get commandNotInDemo => 'Not in the web demo';

  @override
  String get commonBack => 'Back';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonCopy => 'Copy';

  @override
  String get commonDetailsAdvanced => 'Details (advanced)';

  @override
  String get commonDone => 'Done';

  @override
  String get commonNext => 'Next';

  @override
  String get commonOff => 'Off';

  @override
  String get commonOn => 'On';

  @override
  String get commonOpen => 'Open';

  @override
  String get commonSkip => 'Skip';

  @override
  String importBringingIn(String name, int done, int total) {
    return 'Importing “$name”: $done of $total pages…';
  }

  @override
  String get importCancelledLabel => 'Import cancelled.';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count pages.',
      one: 'Imported 1 page.',
    );
    return '$_temp0';
  }

  @override
  String importDoneButLost(int count, String detail) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count pages. Not imported: $detail.',
      one: 'Imported 1 page. Not imported: $detail.',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => 'That notebook has no pages.';

  @override
  String get importFailedGeneric => 'Couldn’t import that notebook.';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages to import. Starting…',
      one: '1 page to import. Starting…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Found $count sections. Checking them…',
      one: 'Found 1 section. Checking it…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => 'Checking notebook…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Something went wrong. $count pages are here, and Openote will finish the rest later.',
      one:
          'Something went wrong. 1 page is here, and Openote will finish the rest later.',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$detail $count pages are here. Openote will finish the rest later.',
      one: '$detail 1 page is here. Openote will finish the rest later.',
    );
    return '$_temp0';
  }

  @override
  String get importReading => 'Reading the notebook…';

  @override
  String get importSigningIn => 'Signing in to OneNote…';

  @override
  String importStoppedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stopped. $count pages were imported. You can finish later.',
      one: 'Stopped. 1 page was imported. You can finish later.',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => 'Stopping…';

  @override
  String importThrottled(int seconds) {
    return 'Microsoft asked Openote to slow down. Continuing in ${seconds}s.';
  }

  @override
  String get importThrottledSoon =>
      'Microsoft asked Openote to slow down. Continuing soon.';

  @override
  String importWritingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importing $count pages…',
      one: 'Importing 1 page…',
    );
    return '$_temp0';
  }

  @override
  String importWritingSection(String name) {
    return 'Importing \"$name\"…';
  }

  @override
  String get insertBoard => 'Board';

  @override
  String get insertBoardTip => 'Columns of cards you move along';

  @override
  String get insertCode => 'Code';

  @override
  String get insertEquation => 'Equation';

  @override
  String get insertFile => 'File';

  @override
  String get insertFlashcardItem => 'Flashcard';

  @override
  String get insertGroupImport => 'Import';

  @override
  String get insertGroupLinkUp => 'Links';

  @override
  String get insertGroupWrite => 'Write';

  @override
  String get insertLinkToPage => 'Link to page';

  @override
  String get insertPageLink => 'Link';

  @override
  String get insertPageWindow => 'Window';

  @override
  String get insertPdfAsCard => 'In a pop-up viewer';

  @override
  String get insertPdfAsCardTip =>
      'Puts a small button on the page. Click it to read the PDF in Openote\'s own viewer, over your notes.';

  @override
  String get insertPdfFailed => 'Couldn’t import the PDF.';

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count pages',
      one: 'Imported 1 page',
    );
    return '$_temp0$where. Write on them with the pen, and search their text.';
  }

  @override
  String get insertPdfOntoThisPage => ' onto this page';

  @override
  String get insertPdfPerPage => 'Each on its own page';

  @override
  String get insertPdfPrintout => 'Printout on this page';

  @override
  String get insertPdfSlides => 'PDF';

  @override
  String get insertPdfUnreadable => 'Couldn’t read the PDF.';

  @override
  String get insertPickImages => 'Images';

  @override
  String get insertPickTables => 'Tables';

  @override
  String get insertPickVideo => 'Video and audio';

  @override
  String get insertPicture => 'Picture';

  @override
  String get insertTable => 'Table';

  @override
  String get insertTableFromFile => 'From a file';

  @override
  String get insertTableFromFileTip => 'CSV or Excel';

  @override
  String get insertVideo => 'Video';

  @override
  String get insertVideoTip => 'A recording, or any web link';

  @override
  String mathSemanticLabel(String latex) {
    return 'Equation: $latex';
  }

  @override
  String get navBinEmpty => 'Nothing deleted.';

  @override
  String navBinRetention(int days) {
    return 'Items are deleted permanently after $days days.';
  }

  @override
  String get navColour => 'Colour';

  @override
  String get navComingUp => 'Coming up';

  @override
  String navDeleteForeverTitle(String title) {
    return 'Delete “$title” permanently?';
  }

  @override
  String get navDeletePermanently => 'Delete permanently';

  @override
  String get navSectionsHeader => 'Sections';

  @override
  String get navNewSectionOrGroup => 'New section or group';

  @override
  String get dropMoveAbove => 'Move above';

  @override
  String get dropMoveBelow => 'Move below';

  @override
  String get dropGroupTogether => 'Group together';

  @override
  String get dropMoveIntoGroup => 'Move into group';

  @override
  String get dropMoveToSection => 'Move to section';

  @override
  String get navBinEmptyAction => 'Empty';

  @override
  String get navBinEmptyTitle => 'Empty the recycle bin?';

  @override
  String get navBinEmptyBody =>
      'Everything in it is deleted permanently. You can’t undo this.';

  @override
  String get navBinEmptySharedNote =>
      'Notebooks in a cloud folder are only removed from this device.';

  @override
  String get navBinDeleteOneBody => 'You can’t undo this.';

  @override
  String get navBinKeepsCloudCopy =>
      'It’s in a cloud folder, so your other devices keep their copy.';

  @override
  String get navBinDeleteNotebookBody =>
      'All its pages are deleted too. You can’t undo this.';

  @override
  String get navBinKindPage => 'Page';

  @override
  String get navBinKindSection => 'Section';

  @override
  String get navBinKindGroup => 'Group';

  @override
  String get navBinKindNotebook => 'Notebook';

  @override
  String navBinItemLine(String kind, String when) {
    return '$kind · $when';
  }

  @override
  String get reviewTitle => 'Review';

  @override
  String reviewChip(int count) {
    return '$count to review';
  }

  @override
  String get reviewChecking => 'Checking…';

  @override
  String fixNoticeRevert(String word) {
    return 'Put back “$word”';
  }

  @override
  String reviewSubtitle(int count, String language) {
    return 'On this page · $count to review · $language';
  }

  @override
  String get reviewSpelling => 'Spelling';

  @override
  String get reviewGrammar => 'Grammar';

  @override
  String get reviewPunctuation => 'Punctuation';

  @override
  String get reviewFixAll => 'Fix all';

  @override
  String get reviewAccept => 'Accept';

  @override
  String get reviewIgnore => 'Ignore';

  @override
  String get reviewAddToDictionary => 'Add to dictionary';

  @override
  String get reviewNotInDictionary => 'Not in the dictionary';

  @override
  String get reviewRemove => 'Remove';

  @override
  String get reviewAllClear => 'Nothing to review.';

  @override
  String reviewFixedSpelling(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixed $count spelling mistakes.',
      one: 'Fixed 1 spelling mistake.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedGrammar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixed $count grammar mistakes.',
      one: 'Fixed 1 grammar mistake.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedPunctuation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixed $count punctuation mistakes.',
      one: 'Fixed 1 punctuation mistake.',
    );
    return '$_temp0';
  }

  @override
  String get navHideSections => 'Hide sections';

  @override
  String get navRecent => 'Recent';

  @override
  String get navFavourites => 'Favourites';

  @override
  String get navHomeEmpty =>
      'Pages you open show here. Add a page to favourites from its menu.';

  @override
  String get navRecentTip => 'Recent pages and favourites';

  @override
  String get navLinkCopied => 'Link copied.';

  @override
  String navLockedCannotDelete(String title) {
    return '“$title” is locked. Remove its passcode first.';
  }

  @override
  String get navMenuAddFavourite => 'Add to favourites';

  @override
  String get navMenuCopyLink => 'Copy link';

  @override
  String get navMenuDuplicate => 'Duplicate';

  @override
  String get navMenuMakeSubpage => 'Make subpage';

  @override
  String get navMenuMoveBackOut => 'Move out';

  @override
  String get navMenuMoveDown => 'Move down';

  @override
  String get navMenuMoveToGroup => 'Move to group';

  @override
  String get navMenuMoveUp => 'Move up';

  @override
  String get navMenuNewPage => 'New page';

  @override
  String get navMenuPrint => 'Print';

  @override
  String get navMenuPrintSection => 'Print section';

  @override
  String get navMenuRemoveDeadline => 'Remove deadline';

  @override
  String get navMenuRemoveFavourite => 'Remove from favourites';

  @override
  String get navMenuRemovePasscode => 'Remove passcode';

  @override
  String get navMenuRename => 'Rename';

  @override
  String get navMenuSetDeadline => 'Set deadline';

  @override
  String get navMenuSortAZ => 'Sort by name';

  @override
  String get navMenuSortEdited => 'Sort by last edit';

  @override
  String navNewPageIn(String section) {
    return 'New page in $section';
  }

  @override
  String get navNewSection => 'New section';

  @override
  String get navNewSectionGroup => 'New group';

  @override
  String get navNoGroupTopLevel => 'No group';

  @override
  String navNoMatches(String query) {
    return 'No matches for “$query”';
  }

  @override
  String get navNoPages => 'No pages yet';

  @override
  String get navNoSections => 'No sections yet';

  @override
  String get navOpen => 'Open';

  @override
  String get navSeeAll => 'See all';

  @override
  String navPasscodeRemoved(String title) {
    return 'Passcode removed from “$title”.';
  }

  @override
  String get navRecycleBin => 'Recycle bin';

  @override
  String get navRestore => 'Restore';

  @override
  String get navSearchHint => 'Search';

  @override
  String get navShowSections => 'Show sections';

  @override
  String get navUndo => 'Undo';

  @override
  String navMovedToBin(String title) {
    return 'Moved “$title” to the recycle bin.';
  }

  @override
  String get navUntitled => 'Untitled';

  @override
  String get defaultNotebookName => 'My notebook';

  @override
  String defaultSectionName(int number) {
    return 'Section $number';
  }

  @override
  String defaultGroupName(int number) {
    return 'Group $number';
  }

  @override
  String get defaultPageName => 'Untitled page';

  @override
  String defaultCopyName(String name) {
    return '$name copy';
  }

  @override
  String nbCheckingPageProgress(int done, int total) {
    return 'Checking page $done of $total…';
  }

  @override
  String get nbCheckingPages => 'Checking pages…';

  @override
  String get nbRemoveFromComputer => 'Remove from this device';

  @override
  String get nbDeleteEverywhere => 'Delete everywhere';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return 'Delete “$title” everywhere?';
  }

  @override
  String get nbDeleteEverywhereBody =>
      'It’s deleted from the cloud folder and every device that uses it. You can’t undo this.';

  @override
  String nbRemoveSharedTitle(String title) {
    return 'Remove “$title” from this device?';
  }

  @override
  String get nbCreate => 'Create';

  @override
  String get nbDuplicate => 'Duplicate';

  @override
  String nbDuplicateGroup(int copies, String title, String size) {
    return '“$title” · $copies copies · $size to free';
  }

  @override
  String get nbDuplicates => 'Possible duplicates';

  @override
  String get nbDuplicatesHint =>
      'These share a name and page count. Keep the largest, because a smaller one may be an unfinished import.';

  @override
  String get nbImportBusy => 'An import is already running — one at a time.';

  @override
  String get nbImportGit => 'Git address';

  @override
  String get nbImportMarkdown => 'Markdown folder';

  @override
  String get nbImportStarted =>
      'Importing in the background — keep working, the card in the corner will say when it\'s done.';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return 'Imported $what from OneNote.$strokeNote';
  }

  @override
  String nbImportedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count pages',
      one: 'Imported 1 page',
    );
    return '$_temp0';
  }

  @override
  String nbImportedPagesProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count pages…',
      one: 'Imported 1 page…',
    );
    return '$_temp0';
  }

  @override
  String get nbMoveToBin => 'Move to recycle bin';

  @override
  String get nbNameHint => 'Notebook name';

  @override
  String get nbNewTitle => 'New notebook';

  @override
  String get nbNoMarkdown => 'No Markdown files found in that folder.';

  @override
  String get nbNothingToRepair => 'Nothing to repair.';

  @override
  String get nbOneFileEmpty =>
      'Couldn\'t read any content from that .one file.';

  @override
  String get nbOnePkgFileType => 'OneNote notebook package';

  @override
  String nbReadFileFailed(String reason) {
    return 'Couldn\'t read that file: $reason';
  }

  @override
  String nbReadFolderFailed(String reason) {
    return 'That folder couldn\'t be imported: $reason';
  }

  @override
  String get nbReadingFolder => 'Reading the folder…';

  @override
  String get nbRename => 'Rename';

  @override
  String nbRepairFailed(String reason) {
    return 'Repair failed: $reason';
  }

  @override
  String nbRepaired(String boxes, String pages) {
    return 'Repaired $boxes on $pages.';
  }

  @override
  String nbRepairedBoxes(int blocks) {
    String _temp0 = intl.Intl.pluralLogic(
      blocks,
      locale: localeName,
      other: '$blocks boxes',
      one: '1 box',
    );
    return '$_temp0';
  }

  @override
  String nbRepairedPages(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get nbTitle => 'Notebooks';

  @override
  String get objectRowCharacters => 'Characters';

  @override
  String get objectRowCharactersNoSpaces => 'Without spaces';

  @override
  String get objectRowLandscape => 'Landscape';

  @override
  String objectRowMinutes(int n) {
    return '$n min';
  }

  @override
  String get objectRowPaperSize => 'Paper size';

  @override
  String get objectRowReadingTime => 'Reading time';

  @override
  String get objectRowSnapOff => 'Snap to grid: off';

  @override
  String get objectRowSnapOn => 'Snap to grid: on';

  @override
  String get objectRowWordCount => 'Word count';

  @override
  String objectRowWordTally(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted words',
      one: '1 word',
      zero: 'no words',
    );
    return '$_temp0';
  }

  @override
  String get objectRowWords => 'Words';

  @override
  String get objectRowZoomFit => 'Zoom to fit';

  @override
  String objectRowZoomIn(String keys) {
    return 'Zoom in ($keys)';
  }

  @override
  String objectRowZoomOut(String keys) {
    return 'Zoom out ($keys)';
  }

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String objectRowZoomReset(String keys) {
    return 'Reset zoom ($keys)';
  }

  @override
  String get onboardingCloudAction => 'Sign in';

  @override
  String get onboardingCloudBody =>
      'Choose an exported file, or sign in to Microsoft.';

  @override
  String get onboardingCloudTitle => 'Import from OneNote';

  @override
  String get onboardingFreshAction => 'Create';

  @override
  String get onboardingFreshBody =>
      'An empty notebook. You can import notes later.';

  @override
  String get onboardingFreshTitle => 'New notebook';

  @override
  String get onboardingImportDone => 'Your notebook is ready';

  @override
  String get onboardingImportRunning =>
      'Carry on. The card in the corner shows when it’s done.';

  @override
  String onboardingImportingFile(String fileName) {
    return 'Importing $fileName';
  }

  @override
  String get onboardingNoNativeCore =>
      'This copy of Openote can’t import OneNote files.';

  @override
  String get onboardingOneNoteAction => 'Choose file';

  @override
  String get onboardingOnePkgFileType => 'OneNote notebook package';

  @override
  String get onboardingOpenFailed => 'Couldn’t open that notebook.';

  @override
  String get onboardingReadFailed => 'Couldn’t read that file.';

  @override
  String get onboardingStartWriting => 'Start writing';

  @override
  String get onboardingStep1Body =>
      'Click anywhere and type. Move a box by its top bar, and drag pictures in.';

  @override
  String get onboardingStep1Title => 'Write anywhere';

  @override
  String onboardingStep2Body(String keys) {
    return 'Press $keys for an equation, and 1/2 becomes a fraction. Draw with a pen, finger or mouse from the Draw tab.';
  }

  @override
  String get onboardingStep2Title => 'Maths and drawing';

  @override
  String get onboardingStep3Body =>
      'Each notebook is a folder in an open format, with no account needed. Put it in a cloud folder to use it on your other devices.';

  @override
  String get onboardingStep3Title => 'Your notes belong to you';

  @override
  String get onboardingSyncAction => 'Set up';

  @override
  String get onboardingSyncBodyAlso =>
      'Not one of the above? Choose the folder yourself.';

  @override
  String get onboardingSyncBodyFirst =>
      'Google Drive, OneDrive, iCloud, Dropbox, Syncthing or GitHub.';

  @override
  String get onboardingSyncTitle => 'Sync with another device';

  @override
  String get oneNoteCloudContinue => 'Continue with Microsoft';

  @override
  String get oneNoteCloudEmpty => 'No notebooks on this account.';

  @override
  String get oneNoteCloudLoading => 'Looking for your notebooks…';

  @override
  String get oneNoteCloudOther => 'Use another account';

  @override
  String get oneNoteCloudSignIn => 'Sign in to Microsoft';

  @override
  String get oneNoteCloudSigningIn => 'Waiting for your browser…';

  @override
  String get oneNoteCloudTitle => 'Import from OneNote';

  @override
  String get oneNoteFileBody =>
      'No sign-in. Export a notebook or section from OneNote on Windows first.';

  @override
  String get oneNoteFileTitle => 'Use an exported file';

  @override
  String get oneNotePickTitle => 'Which notebooks?';

  @override
  String get oneNoteSignInBody => 'Works with a personal Microsoft account.';

  @override
  String get penButtonEraser => 'Eraser';

  @override
  String get penButtonLasso => 'Lasso';

  @override
  String get penButtonNothing => 'Nothing';

  @override
  String get penButtonSelect => 'Select';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsAi => 'AI access';

  @override
  String get settingsAiOff => 'Off. Connect Claude or another AI helper.';

  @override
  String get settingsAiOn =>
      'On. AI helpers on this device can read your notes.';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsCheckUpdates => 'Check for updates';

  @override
  String get settingsConnections => 'Connections';

  @override
  String get settingsDiagnostics => 'Diagnostics';

  @override
  String get settingsHelp => 'Help';

  @override
  String get settingsUiScale => 'Interface size';

  @override
  String get settingsUiScaleHint => 'Makes the whole window bigger or smaller.';

  @override
  String settingsUiScaleLimited(String size) {
    return 'Showing $size: this window is too small for more.';
  }

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageAuto => 'System default';

  @override
  String get settingsLanguageContribute => 'How to add or fix a language';

  @override
  String get settingsPenAndTouch => 'Pen and touch';

  @override
  String get settingsPenButton => 'The pen\'s side button';

  @override
  String get settingsPenButtonHint => 'The tool you get while holding it.';

  @override
  String get settingsHoldToErase => 'Hold still to erase';

  @override
  String get settingsHoldToEraseHint => 'It erases until you lift the pen.';

  @override
  String get settingsScribbleToErase => 'Scribble to erase';

  @override
  String get settingsScribbleToEraseHint =>
      'Scribble back and forth over writing to erase it.';

  @override
  String get settingsPenTest => 'Pen and touch test';

  @override
  String get settingsPenTestHint => 'What your pen and its buttons report.';

  @override
  String get settingsShortcuts => 'Keyboard shortcuts';

  @override
  String get settingsReportProblem => 'Report a problem or share an idea';

  @override
  String get settingsReportProblemHint =>
      'Opens GitHub. You need a free GitHub account.';

  @override
  String get settingsContact => 'Contact';

  @override
  String get settingsContactHint =>
      'Email info@openote.org. Opens your mail app.';

  @override
  String get settingsSpellCheck => 'Spell check';

  @override
  String get appearanceNightInk => 'Night ink';

  @override
  String get appearanceMidnight => 'Midnight';

  @override
  String get appearanceHighContrast => 'High contrast';

  @override
  String get settingsMatchComputer => 'Match my device';

  @override
  String get settingsMatchComputerHint =>
      'Light or dark, to match your device.';

  @override
  String get settingsWhenLight => 'When my device is light';

  @override
  String get settingsWhenDark => 'When my device is dark';

  @override
  String get settingsThemeGallery => 'Themes';

  @override
  String settingsThemeFollowingLight(String name) {
    return 'Your device is light right now, so Openote shows $name.';
  }

  @override
  String settingsThemeFollowingDark(String name) {
    return 'Your device is dark right now, so Openote shows $name.';
  }

  @override
  String get settingsFestive => 'Seasonal decorations';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsTouchDrawing => 'Draw with your finger';

  @override
  String get settingsTouchDrawingHint => 'Two fingers always pan and zoom.';

  @override
  String settingsUpToDate(String version) {
    return 'You’re up to date ($version).';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => 'Welcome tour';

  @override
  String get settingsWelcomeTourHint => 'A short tour of Openote.';

  @override
  String get settingsWhatsNew => 'What\'s new';

  @override
  String get settingsWriting => 'Writing and drawing';

  @override
  String get shellAlreadyUpToDate => 'Up to date.';

  @override
  String shellCloseEsc(String keys) {
    return 'Close ($keys)';
  }

  @override
  String get shellCreateFirstPage => 'New page';

  @override
  String get shellDemoNothingSaved => 'Demo. Nothing is saved.';

  @override
  String get shellEmptyBody =>
      'Everything you make here lives on your device,\nin an open format you own.';

  @override
  String get shellEmptyTitle => 'No pages yet';

  @override
  String get shellHeadingsHint => 'Start a line with # to make a heading.';

  @override
  String get shellLinkedFrom => 'Linked from';

  @override
  String get shellLinksTo => 'Links to';

  @override
  String shellNextMatch(String keys) {
    return 'Next match ($keys)';
  }

  @override
  String get shellNoBacklinks => 'No pages link here yet.';

  @override
  String get shellNoHeadings => 'No headings on this page.';

  @override
  String get shellNoLinks => 'This page links nowhere yet.';

  @override
  String get shellNoMatches => 'No matches';

  @override
  String get shellNoTags => 'No tags in this notebook yet.';

  @override
  String get shellNothingReplaced => 'Nothing replaced.';

  @override
  String shellPreviousMatch(String keys) {
    return 'Previous match ($keys)';
  }

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Received $count changes.',
      one: 'Received 1 change.',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => 'Replace';

  @override
  String get shellReplaceAll => 'Replace all';

  @override
  String get shellReplaceWith => 'Replace with';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Replaced $count matches.',
      one: 'Replaced 1 match.',
    );
    return '$_temp0';
  }

  @override
  String get shellChangesSaved => 'Changes saved';

  @override
  String get shellSaving => 'Saving…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag  ($count)';
  }

  @override
  String get shellTagsHint =>
      'Tag a line to find it again, study it or give it a due date.';

  @override
  String get shellUnlock => 'Unlock';

  @override
  String get tableColumnLeft => 'Insert column left';

  @override
  String get tableColumnRight => 'Insert column right';

  @override
  String get tableDeleteColumn => 'Delete column';

  @override
  String get tableDeleteRow => 'Delete row';

  @override
  String get tableRowAbove => 'Insert row above';

  @override
  String get tableRowBelow => 'Insert row below';

  @override
  String get tagContact => 'Contact';

  @override
  String get tagCritical => 'Critical';

  @override
  String get tagCustom => 'Tag';

  @override
  String get tagDefinition => 'Definition';

  @override
  String get tagIdea => 'Idea';

  @override
  String get tagImportant => 'Important';

  @override
  String get tagQuestion => 'Question';

  @override
  String get tagRemember => 'Remember';

  @override
  String get tagTodo => 'To-do';

  @override
  String get touchDrawAlways => 'Always';

  @override
  String get touchDrawAuto => 'Automatic';

  @override
  String get touchDrawNever => 'Never';

  @override
  String updateAvailable(String version) {
    return 'Openote $version is available';
  }

  @override
  String updateYouHave(String version) {
    return 'You have $version.';
  }

  @override
  String get updateDownloading => 'Downloading…';

  @override
  String updateDownloadingPercent(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get updateWillRestart =>
      'Your notes are saved first. Openote then closes, updates and reopens.';

  @override
  String get updateInstallYourself => 'Download and install it yourself.';

  @override
  String get updateNotNow => 'Not now';

  @override
  String get updateNow => 'Update now';

  @override
  String get updateDownload => 'Download';

  @override
  String get settingsGrammarCheck => 'Check grammar';

  @override
  String get settingsAutoCorrect => 'Fix small typos';

  @override
  String get settingsAutoCapitalize => 'Capitalise sentences';

  @override
  String get settingsSpellLanguage => 'Spelling language';

  @override
  String get settingsSpellLanguageSystem => 'System default';

  @override
  String get settingsSpellLanguageOther => 'Other language (not checked)';

  @override
  String get settingsEnglishAU => 'English (Australia)';

  @override
  String get settingsEnglishGB => 'English (United Kingdom)';

  @override
  String get settingsEnglishUS => 'English (United States)';

  @override
  String get settingsEnglishCA => 'English (Canada)';

  @override
  String get settingsEnglishIN => 'English (India)';

  @override
  String get settingsWritingEnglishOnly =>
      'Grammar, typo fixes and capitals work in English only.';

  @override
  String get barTabWrite => 'Write';

  @override
  String get insertNotYet => 'Not yet';

  @override
  String get barHideKeyboard => 'Hide keyboard';

  @override
  String get pageSheetBlank => 'Blank';

  @override
  String get pageSheetGrid => 'Grid';

  @override
  String get pageSheetDots => 'Dots';

  @override
  String get pageSheetRuled => 'Ruled';

  @override
  String get pageSheetPaper => 'Paper';

  @override
  String get pageSheetCanvas => 'Canvas';

  @override
  String get pageSheetSnap => 'Snap';

  @override
  String get pageSheetFit => 'Fit';

  @override
  String get navOpening => 'Opening notebook…';

  @override
  String get openFolderTitle => 'Open from folder';

  @override
  String get openFolderBody =>
      'Choose the folder your notebooks are in, such as one in Google Drive, OneDrive or Dropbox.';

  @override
  String get openFolderChoose => 'Choose folder';

  @override
  String get openFolderNone =>
      'No notebooks there. Choose the folder that holds them, or a notebook’s own folder (ending in .onotebook).';

  @override
  String get openFolderLooking => 'Looking for notebooks…';

  @override
  String get openFolderReading => 'Reading notes…';

  @override
  String get openFolderOpened => 'Opened. Pictures load as you reach them.';

  @override
  String get openFolderUnreadable =>
      'Couldn’t read that folder. Choose it again and allow access.';

  @override
  String get openFolderNotNotebook =>
      'That folder isn’t a notebook. Choose one ending in .onotebook.';

  @override
  String openFolderReadFailed(String reason) {
    return 'Couldn’t read that notebook. $reason';
  }

  @override
  String get openNoticeNotFound => 'Notebook not found';

  @override
  String get openNoticeNotNotebook => 'Not a notebook';

  @override
  String get openNoticeAdded => 'Notebook added';

  @override
  String get openNoticeFailed => 'Couldn’t open notebook';

  @override
  String get openNoticeUntouched => 'Your other notebooks haven’t changed.';

  @override
  String openMissing(String title) {
    return 'Couldn’t open “$title” because its working file is missing. If it’s on a drive or memory stick, plug that in and try again. Your notes are safe in the notebook folder.';
  }

  @override
  String openBusy(String title) {
    return 'Couldn’t open “$title”. Another program may be using it, or the disk may be full. Your notes are safe. Try again shortly.';
  }

  @override
  String get openGone => 'It may have been moved, renamed or deleted.';

  @override
  String get openUnreadable =>
      'Couldn’t read that file. Another program may be using it, or you may not have permission.';

  @override
  String get openNotNotebook => 'That file isn’t an Openote notebook.';

  @override
  String get openWorkingFile =>
      'That’s a working file, not a notebook. Open the notebook folder instead.';

  @override
  String openCopied(String title) {
    return 'A copy of “$title” is now in your notebooks. Your changes go to the copy, not the file you opened.';
  }

  @override
  String openAlready(String title) {
    return '“$title” is already open.';
  }

  @override
  String openDone(String title) {
    return 'Opened “$title”.';
  }

  @override
  String notebookPointerNote(String title) {
    return 'Openote notebook: “$title”\n\nDouble-click this file to open it.\n\nThe notebook is this whole folder, so keep its files together. To use it on your other devices, keep it in a cloud folder.';
  }

  @override
  String get openFolderAndroidHint =>
      'Choose the folder your notebooks are in. In Google Drive it’s usually “Openote”. Then tap “Use this folder”.';

  @override
  String get openFolderFound => 'Notebooks found';

  @override
  String protectLockTitle(String title) {
    return 'Lock “$title”';
  }

  @override
  String protectLockedTitle(String title) {
    return '“$title” is locked';
  }

  @override
  String get protectReadHint => 'Enter the passcode to read it.';

  @override
  String get protectBetaHeadline =>
      'Beta: locking hides the page. It doesn’t encrypt it yet.';

  @override
  String get protectBetaBody =>
      'Anyone who can open your notebook’s files can still read it. A forgotten passcode can’t be recovered.';

  @override
  String get protectPasscode => 'Passcode';

  @override
  String get protectPasscodeAgain => 'Repeat passcode';

  @override
  String get protectAskAgain => 'Ask again';

  @override
  String get protectLock => 'Lock';

  @override
  String get protectEnterPasscode => 'Enter a passcode.';

  @override
  String get protectMismatch => 'The passcodes don’t match.';

  @override
  String get protectWrong => 'Wrong passcode.';

  @override
  String get protectPolicyAlways => 'Every time';

  @override
  String get protectPolicyTenMinutes => 'After 10 minutes';

  @override
  String get protectPolicyOneHour => 'After 1 hour';

  @override
  String get protectPolicySession => 'After Openote restarts';

  @override
  String get linkTitleNew => 'Link';

  @override
  String get linkTitleEdit => 'Edit link';

  @override
  String get linkTextToShow => 'Text to show';

  @override
  String get linkNothingSelected => 'Nothing was selected.';

  @override
  String get linkAddress => 'Address';

  @override
  String get linkOrPage => 'or link to a page';

  @override
  String get linkRemove => 'Remove link';

  @override
  String get linkUpdate => 'Update';

  @override
  String get linkInsert => 'Insert';

  @override
  String get linkNeedWords => 'Give the link some words to show.';

  @override
  String get linkBadAddress =>
      'Openote can’t open that address. Try one like https://example.com.';

  @override
  String get linkNoCaret => 'Click where the link should go first.';

  @override
  String get linkOneLine => 'Select words on one line.';

  @override
  String get linkOnObject =>
      'Links go on words, not pictures, tables or flashcards.';

  @override
  String get linkOnMaths => 'Links can’t go on an equation.';

  @override
  String get linkBrackets => 'Select words without square brackets.';

  @override
  String get linkNested =>
      'Select plain words, or click inside a link to edit it.';

  @override
  String fileLinkTitle(String name) {
    return 'Open “$name”?';
  }

  @override
  String fileLinkFrom(String folder) {
    return 'From $folder on this device';
  }

  @override
  String fileLinkMissing(String name) {
    return '“$name” isn’t on this device.';
  }

  @override
  String get fileLinkRuns => 'Links can’t open programs or scripts.';

  @override
  String get fileLinkNetwork =>
      'Choose something on this device, not on a network.';

  @override
  String get settingsKeepRunning => 'Keep running when I close the window';

  @override
  String get settingsKeepRunningHint => 'Sync and reminders carry on.';

  @override
  String get backgroundTitle => 'Openote is still syncing';

  @override
  String get backgroundBody =>
      'It stays open quietly so your notes and reminders keep working.';

  @override
  String get backgroundCloseCompletely => 'Close completely';

  @override
  String get backgroundQuit => 'Quit';

  @override
  String get alertsTitle => 'Event alerts';

  @override
  String get alertsIntro =>
      'Openote can alert you before an event. Choose which kinds. It guesses the kind from the event’s name.';

  @override
  String get alertsPreset => 'Alert me 10 minutes before events';

  @override
  String get alertsAllOff => 'Turn all off';

  @override
  String get alertsWhileRunning =>
      'Alerts only show while Openote is open. Missed ones wait here.';

  @override
  String get alertsAtStart => 'At start';

  @override
  String alertsMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String get eventKindLecture => 'Lecture';

  @override
  String get eventKindTutorial => 'Tutorial';

  @override
  String get eventKindLab => 'Lab / practical';

  @override
  String get eventKindWorkshop => 'Workshop';

  @override
  String get eventKindSeminar => 'Seminar';

  @override
  String get eventKindExam => 'Exam / test';

  @override
  String get eventKindMeeting => 'Meeting';

  @override
  String get eventKindOther => 'Other';

  @override
  String get commonOk => 'OK';

  @override
  String get saveProblemNotAddedShort => 'Couldn’t add that';

  @override
  String get saveProblemNotAdded =>
      'Couldn’t save that picture or file, so it isn’t in your notebook. Check the disk isn’t full or read-only, then add it again.';

  @override
  String get saveProblemNotOnDriveShort => 'Not on Drive yet';

  @override
  String get saveProblemNotRecordedShort => 'Saved, but not synced';

  @override
  String get saveProblemNotRecorded =>
      'Your notes are saved, but other devices and backups may fall behind. Nothing is lost.\n\nCheck the disk isn’t full or read-only, and that your cloud app has finished. Openote tries again each time you save.';

  @override
  String get saveProblemPageShort => 'Couldn’t save this page';

  @override
  String get saveProblemPage =>
      'Your changes are still on screen. Check the disk isn’t full and no other program has the notebook open. Openote tries again when you type.\n\nIf you close Openote, it stays open once. Close it again and these changes are lost.';

  @override
  String get saveProblemPicturesShort => 'Some pictures may be missing';

  @override
  String saveProblemPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pictures or drawings can’t be found on this device, so they show blank. They return if another device syncs them, or if you add them again.\n\nCheck the disk isn’t full or read-only, then reopen the notebook.',
      one:
          '1 picture or drawing can’t be found on this device, so it shows blank. It returns if another device syncs it, or if you add it again.\n\nCheck the disk isn’t full or read-only, then reopen the notebook.',
    );
    return '$_temp0';
  }

  @override
  String get saveProblemListLockedShort => 'Notebook list is read-only';

  @override
  String get saveProblemNewerShort => 'Read-only. Update Openote';

  @override
  String get saveProblemNewer =>
      'A newer Openote changed this notebook. Your notes are safe, but anything you type now isn’t kept.\n\nUpdate Openote to edit it.';

  @override
  String get saveProblemListShort => 'Couldn’t save your notebook list';

  @override
  String get saveProblemList =>
      'Your notebook list and settings aren’t saved. Check the disk. If you close Openote, it stays open once.';

  @override
  String get mcpTitle => 'AI access';

  @override
  String get mcpIntro =>
      'Let an AI helper such as Claude read and search your notes, quiz you and make flashcards. It works only on this device while Openote is open. Undo reverses anything it adds.';

  @override
  String get mcpPasscodeNote =>
      'AI helpers can’t see or change anything with a passcode, even while it’s unlocked. A tool that can open files on your device could still read it.';

  @override
  String get mcpCouldNotStart => 'Couldn’t start AI access.';

  @override
  String mcpReady(String lastUsed) {
    return 'Ready. $lastUsed';
  }

  @override
  String get mcpNeverUsed => 'No AI helper has used it since Openote opened.';

  @override
  String get mcpUsedJustNow => 'Last used by an AI helper just now.';

  @override
  String mcpUsedMinutesAgo(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Last used by an AI helper $minutes minutes ago.',
      one: 'Last used by an AI helper 1 minute ago.',
    );
    return '$_temp0';
  }

  @override
  String mcpUsedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Last used by an AI helper $hours hours ago.',
      one: 'Last used by an AI helper 1 hour ago.',
    );
    return '$_temp0';
  }

  @override
  String get mcpUsedOverADay =>
      'Last used by an AI helper more than a day ago.';

  @override
  String get mcpRestartHint => 'If your AI helper is already open, restart it.';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name is set up';
  }

  @override
  String mcpSetUpClient(String name) {
    return 'Set up $name';
  }

  @override
  String get mcpClaudeApp => 'Claude app';

  @override
  String get mcpChatGptApp => 'ChatGPT app';

  @override
  String get mcpWebsiteNote =>
      'The ChatGPT and Gemini websites can’t connect, as they can’t reach your device. Use their apps or command-line tools.';

  @override
  String get mcpCopyAddress => 'Copy address';

  @override
  String get mcpCopyConfiguration => 'Copy configuration';

  @override
  String get mcpOtherTools => 'Other AI tools (advanced)';

  @override
  String get mcpOtherToolsBody =>
      'Any tool that supports MCP can connect. The key is a password, so only paste it into tools you trust.';

  @override
  String mcpListening(String port) {
    return 'Listening on port $port, on this device only.';
  }

  @override
  String get mcpNotListening => 'Not listening.';

  @override
  String get mcpCliIntro => 'For command-line tools, run once:';

  @override
  String get mcpCopyCommand => 'Copy command';

  @override
  String get mcpCopied =>
      'Copied. It holds a password, so only paste it into your own tools.';

  @override
  String get mcpChatGptUnparsable =>
      'ChatGPT’s settings file wasn’t changed. Copy the configuration under Advanced and add it yourself.';

  @override
  String get mcpSaveFailed => 'Couldn’t save the connection.';

  @override
  String get mcpChatGptSetUp => 'Set up. Restart the ChatGPT app.';

  @override
  String get mcpChatGptSavedOnly =>
      'Saved. It connects once the ChatGPT app or Codex is installed.';

  @override
  String mcpClientUnreadable(String name) {
    return 'Couldn’t read $name’s settings file, so it wasn’t changed. Use the details under Advanced.';
  }

  @override
  String mcpClientSetUp(String name) {
    return 'Set up. Restart $name if it’s open, then try “quiz me on what I wrote this week”.';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return '$name doesn’t seem to be installed. It connects once it is.';
  }

  @override
  String get timeNow => 'now';

  @override
  String timeMinutesShort(String n) {
    return '${n}m';
  }

  @override
  String timeHoursShort(String n) {
    return '${n}h';
  }

  @override
  String timeDaysShort(String n) {
    return '${n}d';
  }

  @override
  String timeMonthsShort(String n) {
    return '${n}mo';
  }

  @override
  String timeYearsShort(String n) {
    return '${n}y';
  }

  @override
  String get countdownToday => 'today';

  @override
  String get countdownTomorrow => 'tomorrow';

  @override
  String get countdownYesterday => 'yesterday';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String countdownDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get countdownPassed => 'passed';

  @override
  String get monthsShort => 'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec';

  @override
  String dateDayMonth(String day, String month) {
    return '$day $month';
  }

  @override
  String dateDayMonthYear(String day, String month, String year) {
    return '$day $month $year';
  }

  @override
  String get gradeAgain => 'Again';

  @override
  String get gradeHard => 'Hard';

  @override
  String get gradeGood => 'Good';

  @override
  String get gradeEasy => 'Easy';

  @override
  String get deckThisPage => 'This page';

  @override
  String get deckThisSection => 'This section';

  @override
  String get deckWholeNotebook => 'Whole notebook';

  @override
  String get studyAnkiText => 'Anki text';

  @override
  String studyExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exported $count flashcards. In Anki, choose File ▸ Import.',
      one: 'Exported 1 flashcard. In Anki, choose File ▸ Import.',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => 'Reset schedule?';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page':
            'Every flashcard on this page becomes new again. Your notes don’t change.',
        'section':
            'Every flashcard in this section becomes new again. Your notes don’t change.',
        'other':
            'Every flashcard in the whole notebook becomes new again. Your notes don’t change.',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => 'Reset';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reset $count flashcards.',
      one: 'Reset 1 flashcard.',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => 'End';

  @override
  String get studyDeckActions => 'More';

  @override
  String get studyExportAnki => 'Export to Anki';

  @override
  String get studySetDeadline => 'Set deadline';

  @override
  String get studyChangeDeadline => 'Change deadline';

  @override
  String get studyRemoveDeadline => 'Remove deadline';

  @override
  String get studyForgetSchedule => 'Reset schedule';

  @override
  String get studyDue => 'due';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flashcards',
      one: '1 flashcard',
    );
    return '$_temp0';
  }

  @override
  String studyNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new',
    );
    return '$_temp0';
  }

  @override
  String get studyReview => 'Recap';

  @override
  String get studyAllCaughtUp => 'All caught up.';

  @override
  String studyAllCaughtUpNext(String delay) {
    return 'All caught up. Next flashcard in $delay.';
  }

  @override
  String get studyPracticeAll => 'Practise all';

  @override
  String get studyPracticeNote => 'Practice doesn’t change your schedule.';

  @override
  String get studyThisSection => 'Recap this section';

  @override
  String studyDeadlineWhen(String when) {
    return 'Deadline $when';
  }

  @override
  String get studyKeepSchedule => 'These flashcards keep their schedule.';

  @override
  String get studyDeadlineGoodLuck => 'All flashcards seen. Good luck.';

  @override
  String studyDeadlineUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count you haven\'t seen yet.',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return 'All $count seen. Keep going.';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '$count to learn. $perDay a day gets through them.';
  }

  @override
  String get studyDeadlineToday => 'Deadline today';

  @override
  String get studySeen => 'Seen';

  @override
  String studyNOfM(String n, String total) {
    return '$n of $total';
  }

  @override
  String get studyAddDeadline => 'Add deadline';

  @override
  String studyReviewedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count studied today',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingToday => 'Nothing studied today';

  @override
  String studyStreakAtRisk(String days) {
    return '$days-day streak. Recap today to keep it.';
  }

  @override
  String studyStreak(String days, String today) {
    return '$days-day streak · $today today';
  }

  @override
  String studyActivityTip(String days) {
    return 'Flashcards recapped in the last $days days';
  }

  @override
  String get studyDeck => 'Deck';

  @override
  String get studyNoCards => 'No flashcards yet.';

  @override
  String get studyRecipeQuestion =>
      'Tag a line Question. Indent the answer below it.';

  @override
  String get studyRecipeDefinition =>
      'Tag a line Definition, written as “term — meaning”.';

  @override
  String get studyRecipeCloze =>
      'Or highlight part of a tagged line to blank it out.';

  @override
  String get studyCardsAreNotes =>
      'Edit the note and its flashcard changes too.';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recapped $count flashcards.',
      one: 'Recapped 1 flashcard.',
    );
    return '$_temp0';
  }

  @override
  String studyStillDue(String count) {
    return '$count still due in this deck.';
  }

  @override
  String get studyNothingElseDue => 'Nothing else due.';

  @override
  String studyNextCardIn(String delay) {
    return 'Next flashcard in $delay.';
  }

  @override
  String studyNeedAnotherLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count need another look.',
      one: '1 needs another look.',
    );
    return '$_temp0';
  }

  @override
  String get studyDeadlineTodayDot => 'Deadline today.';

  @override
  String studyUntilDeadline(String countdown) {
    return '$countdown until the deadline.';
  }

  @override
  String studyUntilDeadlineUnseen(String countdown, String count) {
    return '$countdown until the deadline · $count still unseen.';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recap those again',
      one: 'Recap that one again',
    );
    return '$_temp0';
  }

  @override
  String get studyKeepGoing => 'Keep going';

  @override
  String get studyPracticeBadge => 'Practice';

  @override
  String get studyShowAnswer => 'Show answer';

  @override
  String get studyOpenNote => 'Open note';

  @override
  String get studyAnswerHidden => 'Answer hidden';

  @override
  String get studyAnswer => 'Answer';

  @override
  String get cardQuestion => 'Question';

  @override
  String get cardAnswer => 'Answer';

  @override
  String get cardNoQuestion => 'No question yet';

  @override
  String get cardNoAnswer => 'No answer yet';

  @override
  String get cardTypeQuestion => 'Type the question';

  @override
  String get cardTypeAnswer => 'Type the answer';

  @override
  String get cardEditSide => 'Edit this side';

  @override
  String get studyFillBlank => 'Fill in the blank';

  @override
  String studyDeadlineMenu(String when, String countdown) {
    return 'Deadline $when · $countdown';
  }

  @override
  String get deadlineTitle => 'Deadline';

  @override
  String deadlineTitleFor(String section) {
    return 'Deadline: $section';
  }

  @override
  String deadlineRemoved(String date) {
    return 'Removed the deadline ($date).';
  }

  @override
  String get examUseDate => 'Use this date';

  @override
  String get examWhatTime => 'What time does it start?';

  @override
  String get examDate => 'Date';

  @override
  String get examAddTime => 'Add a start time';

  @override
  String get examStarts => 'Starts';

  @override
  String get examNoTime => 'No time';

  @override
  String get examTimeOptional => 'Optional.';

  @override
  String get examShownOnDay => 'Shown on the day.';

  @override
  String get examSet => 'Set';

  @override
  String get weekdaysShort => 'Mon,Tue,Wed,Thu,Fri,Sat,Sun';

  @override
  String get weekdayInitials => 'M,T,W,T,F,S,S';

  @override
  String dateDayFull(String weekday, String day, String month) {
    return '$weekday $day $month';
  }

  @override
  String planMonthYear(String month, String year) {
    return '$month $year';
  }

  @override
  String whenInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get agendaOverdue => 'Overdue';

  @override
  String get agendaToday => 'Today';

  @override
  String get agendaTomorrow => 'Tomorrow';

  @override
  String get agendaThisWeek => 'This week';

  @override
  String get agendaLater => 'Later';

  @override
  String get agendaDone => 'Done';

  @override
  String get planShowList => 'Show list';

  @override
  String get planShowMonth => 'Show month';

  @override
  String planRemindersAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders while you were away',
      one: '1 reminder while you were away',
    );
    return '$_temp0';
  }

  @override
  String planRemindersHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders',
      one: 'A reminder',
    );
    return '$_temp0';
  }

  @override
  String get planDoneAll => 'Mark all done';

  @override
  String planTimetableError(String error) {
    return 'Couldn’t update the calendar, so the last copy is shown. $error';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count calendar problems',
      one: '1 calendar problem',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => 'Show all';

  @override
  String get planNothingOnDay => 'Nothing on this day.';

  @override
  String get planDoneReminder => 'Mark done';

  @override
  String get planEmptyHeadline => 'Nothing dated yet.';

  @override
  String get planEmptyBody =>
      'Deadlines, reminders and calendar events show here.';

  @override
  String get planAddReminder => 'Add reminder';

  @override
  String get planSubscribe => 'Add calendar';

  @override
  String get planAddDate => 'Add date';

  @override
  String get planMenuReminder => 'Reminder';

  @override
  String get planMenuDeadline => 'Deadline';

  @override
  String get planMenuTask => 'Due date on this page';

  @override
  String get planSettings => 'Planner settings';

  @override
  String get planChangeTimetable => 'Change calendar';

  @override
  String get planRemoveTimetable => 'Remove calendar';

  @override
  String get planTimetable => 'Calendar';

  @override
  String planRefreshError(String name, String error) {
    return '$name: $error. Refresh';
  }

  @override
  String planRefresh(String name) {
    return 'Refresh $name';
  }

  @override
  String planRefreshUpdated(String name, String when) {
    return 'Refresh $name (updated $when)';
  }

  @override
  String get planMoveToday => 'Move to today';

  @override
  String get planMoveTomorrow => 'Move to tomorrow';

  @override
  String get planMoveWeek => 'Move a week later';

  @override
  String get planDeleteReminder => 'Delete reminder';

  @override
  String get planClearDate => 'Clear date';

  @override
  String get planReadOnly => 'From your calendar. Read-only.';

  @override
  String get planWhichSection => 'Which section?';

  @override
  String get planTagFirst => 'Tag a line on this page first.';

  @override
  String get planWhichLine => 'Which line gets the due date?';

  @override
  String get planEmptyLine => 'Empty line';

  @override
  String get planDueDate => 'Due date';

  @override
  String planReminderSet(String time, String when) {
    return 'Reminder set for $time $when.';
  }

  @override
  String get planTimetableAdded => 'Calendar added.';

  @override
  String planCouldNotLoad(String error) {
    return 'Couldn’t load that calendar. $error';
  }

  @override
  String get planAboutCalendar => 'Calendar problems';

  @override
  String get planAboutCalendarBody =>
      'These parts couldn’t be read exactly. Times are in this device’s time zone.';

  @override
  String get planPickDate => 'Pick date';

  @override
  String get planSnooze => 'Snooze';

  @override
  String get planSnooze10 => '10 minutes';

  @override
  String get planSnoozeHour => '1 hour';

  @override
  String get planSnooze3Hours => '3 hours';

  @override
  String get planSnoozeTomorrow => 'Tomorrow';

  @override
  String get planRemindMe => 'Remind me';

  @override
  String get planReminderHint => 'Come back to the proof of 2.7';

  @override
  String get planIn30 => 'In 30 min';

  @override
  String get planInHour => 'In 1 hour';

  @override
  String get planThisEvening => 'This evening';

  @override
  String get planTomorrowMorning => 'Tomorrow morning';

  @override
  String get planNudgeNote =>
      'Reminders show while Openote is open. A missed one waits for you.';

  @override
  String get planSubscribeBody =>
      'Paste your calendar’s private address, from Google Calendar, Outlook, Apple Calendar or anywhere else. It usually ends in .ics. No sign-in needed.';

  @override
  String get planReadOnlyNote =>
      'Openote only reads your calendar. It never changes it.';

  @override
  String get planSubscribeButton => 'Add';

  @override
  String get planNow => 'Now';

  @override
  String get planNext => 'Next';

  @override
  String get planThen => 'Then';

  @override
  String get planUntitledEvent => 'Untitled event';

  @override
  String planJoin(String provider) {
    return 'Join $provider';
  }

  @override
  String planInMinutes(String minutes) {
    return 'in $minutes min';
  }

  @override
  String planAtTime(String time) {
    return 'at $time';
  }

  @override
  String planUntil(String time) {
    return 'until $time';
  }

  @override
  String planCouldNotOpenLink(String url) {
    return 'Couldn’t open that link: $url';
  }

  @override
  String get planPrevMonth => 'Previous month';

  @override
  String get planNextMonth => 'Next month';

  @override
  String alertWaiting(String count) {
    return '$count waiting';
  }

  @override
  String alertWaitingMore(String count, String hidden) {
    return '$count waiting · $hidden more below';
  }

  @override
  String alertWhileAway(String count) {
    return '$count while you were away';
  }

  @override
  String get alertDismissAll => 'Dismiss all';

  @override
  String get alertDismiss => 'Dismiss';

  @override
  String get alertStartingNow => 'starting now';

  @override
  String alertInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count minutes',
      one: 'in 1 minute',
    );
    return '$_temp0';
  }

  @override
  String alertWasDue(String time) {
    return 'Was due at $time';
  }

  @override
  String get runWarningTitle => 'Run this code?';

  @override
  String get runWarningBody =>
      'Code runs on your device, and Openote can’t fully contain it. Only run code you trust.';

  @override
  String get runWarningRun => 'Run';

  @override
  String get runWarningDontRun => 'Don\'t run';

  @override
  String get runWarningDontShow => 'Don\'t show this again';

  @override
  String get studyGettingReady => 'Getting flashcards ready…';

  @override
  String get studyGettingReadyNote => 'This happens once and takes a moment.';

  @override
  String get agoJustNow => 'just now';

  @override
  String agoSeconds(int n) {
    return '$n s ago';
  }

  @override
  String agoMinutes(int n) {
    return '$n min ago';
  }

  @override
  String agoHours(int n) {
    return '$n h ago';
  }

  @override
  String sizeBytes(String n) {
    return '$n B';
  }

  @override
  String sizeKB(String n) {
    return '$n KB';
  }

  @override
  String sizeMB(String n) {
    return '$n MB';
  }

  @override
  String sizeGB(String n) {
    return '$n GB';
  }

  @override
  String barBadgeOverflow(int count) {
    return '$count+';
  }

  @override
  String syncMovedToast(String path) {
    return 'Notebook moved to $path. Open it from there on your other devices.';
  }

  @override
  String get syncMovedTitle => 'One more step';

  @override
  String syncMovedBody(String folder) {
    return 'Your notebook is now in $folder.';
  }

  @override
  String get syncOpenFolder => 'Open folder';

  @override
  String syncCouldNotOpen(String path) {
    return 'Couldn’t open $path.';
  }

  @override
  String get syncPickerConfirm => 'Sync here';

  @override
  String get syncPhonePickerFailed => 'Couldn’t open the folder picker.';

  @override
  String get syncStarting => 'Starting…';

  @override
  String get syncDriveDone => 'Added to Google Drive.';

  @override
  String get syncDriveKeepTitle => 'Keep in Google Drive';

  @override
  String get syncDriveKeepBody =>
      'Choose a folder in Google Drive and tap “Use this folder”. You can then open the notebook on your other devices. No sign-in needed.';

  @override
  String get syncWorking => 'Working…';

  @override
  String get syncNotOnDriveYet => 'Not on Drive yet';

  @override
  String get syncInGoogleDrive => 'In Google Drive';

  @override
  String get syncDriveFailedBody =>
      'Your changes are safe on this device. They’ll be sent when Drive can be reached.';

  @override
  String get syncCheckingDrive => 'Checking Drive…';

  @override
  String syncDriveAllIn(String when) {
    return 'Up to date. Checked $when.';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices edited it in the last month.',
      one: '1 device edited it in the last month.',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusBackedUp => 'Backed up';

  @override
  String syncTipSyncedWith(String where) {
    return 'Synced with $where';
  }

  @override
  String syncTipSyncedDelayed(String where) {
    return 'Synced with $where a minute after you stop typing';
  }

  @override
  String syncDevicesEditedTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices edited it in the last month',
      one: '1 device edited it in the last month',
    );
    return '$_temp0';
  }

  @override
  String get syncTipOpenElsewhere => 'Open it on another device to sync';

  @override
  String get syncTipBackedUp => 'Backed up, but not synced';

  @override
  String get syncTipLocal =>
      'This device only. Put it in a cloud folder to use it on your other devices.';

  @override
  String syncTipAlsoCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Also copied to $count places',
      one: 'Also copied to 1 place',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      'To open it on another device, use Open from folder there.';

  @override
  String get syncCheckDriveNow => 'Check now';

  @override
  String get driveOpenFirst => 'Open this notebook first.';

  @override
  String get driveAlready => 'This notebook is already in Google Drive.';

  @override
  String get driveSaving => 'Saving changes…';

  @override
  String get driveChecking => 'Checking folder…';

  @override
  String get driveCreating => 'Creating folder…';

  @override
  String get driveSendingNotes => 'Sending notes…';

  @override
  String driveSendingPicture(int done, int total) {
    return 'Sending picture $done of $total…';
  }

  @override
  String get driveFolderIsNotebook =>
      'That folder is a notebook. Choose the folder it’s in, or another one.';

  @override
  String get driveTooMany =>
      'That folder has too many notebooks with this name. Choose another one.';

  @override
  String get driveAddFailed =>
      'Couldn’t add the notebook to that folder. Check you’re online and allowed access, then try again.';

  @override
  String get syncBackUpHere => 'Back up here';

  @override
  String get syncMirrorHere => 'Mirror here';

  @override
  String get syncNoCloudFolders =>
      'No cloud folders found. Install a cloud app, such as Google Drive or OneDrive, or choose Other folder.';

  @override
  String get syncGitTitle => 'Sync with git';

  @override
  String get syncAutoPull => 'Get changes automatically';

  @override
  String get syncAutoPullHint => 'Brings in changes from your other devices';

  @override
  String get syncNoChanges => 'No changes yet.';

  @override
  String syncLastChangeSeen(String when) {
    return 'Last change $when.';
  }

  @override
  String get syncNotWatching => 'Not watching for changes.';

  @override
  String get syncWatchingAfterSave => 'Watching starts after the first save.';

  @override
  String get syncWatchFailed => 'Couldn’t watch the folder for changes.';

  @override
  String syncWorkingFileTitle(String folder) {
    return 'The working file is in $folder';
  }

  @override
  String get syncWorkingFileBody =>
      'Syncing this file can damage the notebook. Moving it to this device is safe, and your notes keep syncing.';

  @override
  String get syncMoveWorkingFileOut => 'Move working file';

  @override
  String get syncWorkingFileDetails =>
      'The container is a WAL SQLite database. Its -wal and -shm sidecars are replicated independently of the main file, so a client that copies them out of step can produce a torn database that still passes PRAGMA integrity_check (ADR-0006 §2). Moving it copies the file into your workspace, checkpoints the WAL first, compares SHA-256 of both copies, and only then deletes the original and its sidecars. The .onotebook directory is not touched.';

  @override
  String get syncWorkingFileMoved => 'Moved the working file to this device.';

  @override
  String syncInYourFolder(String folder) {
    return 'In $folder';
  }

  @override
  String get syncNoOtherDevice =>
      'To use it on another device, open it there from the same folder.';

  @override
  String get syncMoveElsewhere => 'Move elsewhere';

  @override
  String get syncBackup => 'Backup';

  @override
  String get syncMirror => 'Mirror';

  @override
  String syncMirrorUnreachable(String reason) {
    return 'The last copy failed. $reason';
  }

  @override
  String get syncRemoveCopy => 'Stop copying here';

  @override
  String get syncAddMirror => 'Add mirror';

  @override
  String get syncAddBackup => 'Add backup';

  @override
  String syncCopiedTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copied to $count places.',
      one: 'Copied to 1 place.',
    );
    return '$_temp0';
  }

  @override
  String syncCopiesUnreachable(int bad, int total) {
    return 'Couldn’t copy to $bad of $total places. See the list above.';
  }

  @override
  String get syncRunNow => 'Copy now';

  @override
  String get syncUse => 'Use';

  @override
  String get syncMeasuring => 'Measuring…';

  @override
  String get syncCouldNotTidy => 'Couldn’t free up space.';

  @override
  String get syncStorageUndo => 'Undo storage update';

  @override
  String get syncStorageUpdate => 'Update storage';

  @override
  String get syncStorageUpdated => 'Storage updated.';

  @override
  String get syncStorageReverted => 'Storage update undone.';

  @override
  String get syncUpdateTitle => 'Update storage?';

  @override
  String get syncUpdateBody =>
      'The working file moves to a hidden place on this device. If the notebook folder doesn’t hold everything, nothing changes.\n\nYour pages, files, recycle bin, sync, backups and earlier versions stay as they are.\n\nThe old ten-minute copies of each page are deleted for good. You can undo the rest here.';

  @override
  String get syncUpdateIt => 'Update';

  @override
  String get syncUndoTitle => 'Undo storage update?';

  @override
  String get syncUndoBody =>
      'The working file goes back where older versions of Openote look for it. Your notes don’t change.\n\nThe deleted page copies can’t come back.';

  @override
  String get syncPutBack => 'Undo update';

  @override
  String get syncNotCreatedYet => 'Not created yet';

  @override
  String get syncThisComputer => 'this device';

  @override
  String get syncLookingThroughNotes => 'Checking videos…';

  @override
  String get syncVideosAllUsed => 'No unused videos.';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unused videos',
      one: '1 unused video',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      'Videos still in use anywhere are kept, as are ones added in the last month. You can’t undo this.';

  @override
  String syncFreed(String size) {
    return 'Freed $size.';
  }

  @override
  String get syncDeleteVideos => 'Delete videos';

  @override
  String get syncLooking => 'Checking files…';

  @override
  String get syncNoLeftovers => 'No unused files.';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unused files',
      one: '1 unused file',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => 'cloud folder';

  @override
  String get syncLeftoversCaveat =>
      'Files in a cloud folder are kept, as another device may use them.';

  @override
  String get syncDeleteLeftovers => 'Delete files';

  @override
  String get syncGitPublicKey =>
      'That’s a public key. Choose the file without “.pub” at the end.';

  @override
  String get syncGitMissing => 'Install git from git-scm.com to use this.';

  @override
  String get syncGitIntro =>
      'Sends your notes to a git repository as you work.';

  @override
  String get syncGitSwitch => 'Sync with git';

  @override
  String get syncGitOrExisting => 'or use your own';

  @override
  String get syncGitRemoteLabel => 'Remote address';

  @override
  String get syncGitRemoteHelper =>
      'Leave empty to keep history on this device only';

  @override
  String get syncGitUsualKey => 'Usual key';

  @override
  String get syncGitOtherKey => 'Choose key';

  @override
  String get syncGitChange => 'Change';

  @override
  String get syncGitUsualKeyBack => 'Use the usual key';

  @override
  String get syncGitKeyNote =>
      'Only needed if this server uses a different key.';

  @override
  String get syncGitSyncing => 'Syncing…';

  @override
  String get syncGitSyncNow => 'Sync now';

  @override
  String syncGitSignedIn(String login) {
    return 'Signed in as $login. The token stays in this device’s password storage and is only sent to GitHub.';
  }

  @override
  String get syncGitNoPassword =>
      'Openote uses the git sign-in already on this device.';

  @override
  String get syncGhTitle => 'Put this notebook on GitHub';

  @override
  String get syncGhIntro =>
      'Openote can create the repository for you. First, make a token on GitHub.';

  @override
  String syncGhNoBrowser(String url) {
    return 'Couldn’t open your browser. Go to $url to make a token.';
  }

  @override
  String get syncGhConnect => 'Connect GitHub';

  @override
  String get syncGhPasteSteps =>
      'At the bottom of the page, press “Generate token”, then paste the token here. It only asks for “repo” access.';

  @override
  String get syncGhPasteLabel => 'Token';

  @override
  String get syncGhChecking => 'Checking…';

  @override
  String get syncGhConnectButton => 'Connect';

  @override
  String get syncGhRepoName => 'Repository name';

  @override
  String get syncGhPrivate => 'Private';

  @override
  String get syncGhPrivateYes => 'Only you can see it';

  @override
  String get syncGhPublicWarn => 'Anyone on the internet can read these notes.';

  @override
  String get syncGhCreate => 'Create repository';

  @override
  String get syncGhSignOut => 'Sign out';

  @override
  String get gitPasteToken => 'Paste your GitHub token.';

  @override
  String get gitTokenRejected =>
      'GitHub didn’t accept that token. Check it’s complete and hasn’t expired.';

  @override
  String get gitTokenNotSaved =>
      'Couldn’t save the token in this device’s password storage, so you’re not signed in.';

  @override
  String get gitTokenNotSavedLinux =>
      'Installing “libsecret-tools” usually fixes this.';

  @override
  String get gitTokenNoCreate =>
      'That token can’t create repositories. It needs “repo” access.';

  @override
  String get gitConnectFirst => 'Connect GitHub first.';

  @override
  String get gitOpenFirst => 'Open a notebook first.';

  @override
  String get gitCreating => 'Creating repository…';

  @override
  String gitSending(String name) {
    return 'Sending to $name…';
  }

  @override
  String gitSent(String name) {
    return 'Sent to $name.';
  }

  @override
  String gitCreatedNotSent(String name, String reason) {
    return 'Created $name, but couldn’t send your notes. Press Sync now. $reason';
  }

  @override
  String gitCreateFailed(String reason) {
    return 'Couldn’t create the repository. $reason';
  }

  @override
  String get gitNameTaken => 'That name is already in use. Choose another.';

  @override
  String gitUnreachable(String reason) {
    return 'Couldn’t reach GitHub. $reason';
  }

  @override
  String get gitBadReply => 'Couldn’t read GitHub’s reply.';

  @override
  String gitRefused(String reason) {
    return 'GitHub refused those details. $reason';
  }

  @override
  String gitHubError(int code, String reason) {
    return 'GitHub error $code. $reason';
  }

  @override
  String gitSyncFailed(String reason) {
    return 'Couldn’t sync. $reason';
  }

  @override
  String get gitTokenExpired =>
      'GitHub rejected this device’s token. Connect GitHub again in Notebooks ▸ Advanced.';

  @override
  String get gitNeedsToken =>
      'To send changes, connect GitHub on this device in Notebooks ▸ Advanced.';

  @override
  String gitRepoDescription(String title) {
    return 'Openote notebook: $title';
  }

  @override
  String get joinGitTitle => 'Open from git';

  @override
  String get joinGitBody =>
      'Paste the address of an Openote notebook’s repository. It’s kept synced from then on.';

  @override
  String get joinGitAddress => 'Repository address';

  @override
  String joinGitSignedIn(String login) {
    return 'Signed in as $login.';
  }

  @override
  String get joinGitNeedsAccount =>
      'For a private repository, first connect GitHub in Notebooks ▸ Advanced.';

  @override
  String get joinGitDownloading => 'Downloading…';

  @override
  String get joinGitPasteAddress => 'Paste a repository address.';

  @override
  String get joinGitNotNotebook => 'That repository isn’t an Openote notebook.';

  @override
  String get joinGitNeedsSignIn =>
      'That repository needs a sign-in. Connect GitHub, then try again.';

  @override
  String get joinGitNotFound =>
      'Couldn’t find that repository. Check the address and the account you’re signed in to.';

  @override
  String get joinGitUnreachable =>
      'Couldn’t reach that address. Check your connection.';

  @override
  String joinGitFetchFailed(String reason) {
    return 'Couldn’t download it. $reason';
  }

  @override
  String get syncNameSaveFailed => 'Couldn’t save that name.';

  @override
  String get deviceWindows => 'Windows device';

  @override
  String get deviceLinux => 'Linux device';

  @override
  String get deviceAndroid => 'Android device';

  @override
  String get deviceApple => 'iPhone or iPad';

  @override
  String get deviceOther => 'Another device';

  @override
  String get syncNameLabel => 'Device name';

  @override
  String get syncNameNote =>
      'People who share a notebook see this name beside your changes.';

  @override
  String get cloudCaveatGoogleDrive =>
      'Right-click the notebook folder ▸ “Offline access” ▸ “Available offline”, so your notes open faster and without a connection.';

  @override
  String get cloudCaveatGoogleDriveMac =>
      'Right-click the notebook folder ▸ “Available offline”, so your notes open faster and without a connection.';

  @override
  String get cloudCaveatOneDrive =>
      'Right-click the notebook folder ▸ “Always keep on this device”, so your notes open faster and without a connection.';

  @override
  String get cloudCaveatOneDriveMac =>
      'Right-click the notebook folder ▸ “Always keep on this device”, so your notes open faster and without a connection.';

  @override
  String get cloudCaveatICloud =>
      'Control-click the notebook folder ▸ “Keep Downloaded”, so your notes open faster and without a connection.';

  @override
  String get cloudCaveatDropbox =>
      'Right-click the notebook folder ▸ “Make available offline”, so your notes open faster and without a connection.';

  @override
  String cloudCaveatOther(String service) {
    return 'In $service, keep the notebook folder available offline, so your notes open faster and without a connection.';
  }

  @override
  String get nbdDifferentFolder => 'Other folder';

  @override
  String get nbdMoveFolder => 'Move to folder';

  @override
  String get nbdBackups => 'Backups';

  @override
  String get nbdAdvanced => 'Advanced';

  @override
  String get nbdGitOpenFirst => 'Open this notebook to set up git.';

  @override
  String get nbdOnlyHereHint =>
      'Put it in a cloud folder to use it on your other devices.';

  @override
  String nbdDuplicateFailed(String reason) {
    return 'Couldn’t duplicate the notebook. $reason';
  }

  @override
  String get nbdYourCloud => 'your cloud';

  @override
  String nbdRemoveBody(String service) {
    return 'It stays in $service and on your other devices. Open it again from Found in your cloud.';
  }

  @override
  String get nbRemoveElsewhereBody => 'It stays on your other devices.';

  @override
  String get nbdOnlyNotebook =>
      'This is your only notebook. Add another one first.';

  @override
  String get nbdRefuseUnsaved =>
      'Couldn’t save your latest changes, so the notebook wasn’t removed.';

  @override
  String nbdRefuseUnsent(String service) {
    return 'Your latest changes aren’t in $service yet, so the notebook wasn’t removed. Try again when you’re online.';
  }

  @override
  String get nbdRefuseNotCloud =>
      'The notebook wasn’t removed. It isn’t in a cloud folder, so you couldn’t open it again.';

  @override
  String nbdBinTitle(String title) {
    return 'Move “$title” to the recycle bin?';
  }

  @override
  String nbdBinBody(int days) {
    return 'You can restore it for $days days.';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return 'It goes to this device’s recycle bin for $days days. It stays in $service and on your other devices unless you delete it everywhere.';
  }

  @override
  String get nbdHide => 'Hide from sidebar';

  @override
  String get nbdShow => 'Show in sidebar';

  @override
  String nbdColour(String name) {
    return 'Colour: $name';
  }

  @override
  String get colourCoral => 'Coral';

  @override
  String get colourBrass => 'Brass';

  @override
  String get colourLime => 'Lime';

  @override
  String get colourFern => 'Fern';

  @override
  String get colourSky => 'Sky';

  @override
  String get colourInk => 'Ink';

  @override
  String get colourOrchid => 'Orchid';

  @override
  String get colourRose => 'Rose';

  @override
  String get nbmOnThisComputer => 'On this device';

  @override
  String get nbmFound => 'Found in your cloud';

  @override
  String get nbmWhereLooks => 'Where Openote looks';

  @override
  String get nbmLooksIntro =>
      'Openote only looks in ticked folders. Unticking one changes nothing inside it.';

  @override
  String get nbmAddFolder => 'Add folder';

  @override
  String get nbmThisComputerOnly => 'This device only';

  @override
  String get nbmCheck => 'Check notebooks';

  @override
  String get nbmImport => 'Import';

  @override
  String get nbmAdd => 'Add notebook';

  @override
  String get nbmNewEmpty => 'New notebook';

  @override
  String get nbmKeepLargest => 'Largest';

  @override
  String get nbmOpenNow => 'Open now';

  @override
  String get settingsNotebooks => 'Notebooks and sync';

  @override
  String get settingsNotebooksHint =>
      'Where each notebook lives and how it syncs.';

  @override
  String get navNotebooksHeader => 'Notebooks';

  @override
  String navFoldNotebook(String name) {
    return 'Collapse $name';
  }

  @override
  String navUnfoldNotebook(String name) {
    return 'Expand $name';
  }

  @override
  String get navNotebookSynced => 'Synced';

  @override
  String get navNotebookMenu => 'Notebook menu';

  @override
  String get navNotebooksPlace => 'Manage';

  @override
  String get navRevealHidden => 'Show hidden notebooks';

  @override
  String get navTuckHidden => 'Hide them again';

  @override
  String get navHidePages => 'Hide sidebar';

  @override
  String get navShowPages => 'Show pages';

  @override
  String get nbmDragToReorder => 'Drag to reorder';

  @override
  String get nbdSpaceTitle => 'Files and space';

  @override
  String nbdSpaceTotal(String size) {
    return '$size total';
  }

  @override
  String get nbdPartVideos => 'Videos';

  @override
  String get nbdPartChanges => 'Changes';

  @override
  String get nbdPartPages => 'Pages';

  @override
  String get nbdSpaceKeep =>
      'Don’t delete these files yourself. It can damage the notebook and you could lose notes.';

  @override
  String nbdHalfSynced(String folder) {
    return 'Only part of this notebook is in $folder, so it isn’t syncing. Move it to another folder.';
  }

  @override
  String get nbdTidyUp => 'Tidy up';

  @override
  String get nbdServerHeading => 'Your own server';

  @override
  String get nbdOwnServer =>
      'Point Syncthing, Nextcloud or rsync at the notebook\'s folder. Anything that copies files works.';

  @override
  String get nbdLocations => 'Locations';

  @override
  String get nbdLocFile => 'Working file';

  @override
  String get nbdLocFolder => 'Notebook folder';

  @override
  String get nbdStorageHeading => 'Storage';

  @override
  String get expTitle => 'Export';

  @override
  String get expScopePage => 'Page';

  @override
  String get expScopeSection => 'Section';

  @override
  String get expScopeGroup => 'Group';

  @override
  String get expScopeNotebook => 'Notebook';

  @override
  String expWholePageGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This page and its $count subpages',
      one: 'This page and its subpage',
    );
    return '$_temp0';
  }

  @override
  String expPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
      zero: 'No pages',
    );
    return '$_temp0';
  }

  @override
  String get expNow => 'A copy as it is now.';

  @override
  String get expPdf => 'PDF';

  @override
  String get expPdfLine => 'One document, pages in order.';

  @override
  String get expMd => 'Markdown';

  @override
  String get expMdLine => 'Plain files in a zip. No handwriting or drawings.';

  @override
  String get expOpenote => 'Openote file';

  @override
  String get expOpenoteLine =>
      'Opens as a new notebook in Openote. Nothing left out.';

  @override
  String get expMore => 'More formats for one page';

  @override
  String get expSave => 'Save as';

  @override
  String get expNothing => 'Nothing to export.';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count locked pages are left out.',
      one: '1 locked page is left out.',
    );
    return '$_temp0';
  }

  @override
  String get expMissing =>
      'Some files haven’t arrived from the cloud, so the copy doesn’t have them.';

  @override
  String expWorking(int done, int total) {
    return 'Exporting page $done of $total…';
  }

  @override
  String get navMenuExport => 'Export';

  @override
  String get nbmOpenCopy => 'Open Openote file';

  @override
  String copyArrived(String title) {
    return 'Opened “$title” as a new notebook.';
  }

  @override
  String get copyUnreadable =>
      'That isn\'t an Openote file, or it is damaged. Nothing was added.';

  @override
  String get copyNewer =>
      'That file was made by a newer Openote. Update Openote to open it.';

  @override
  String get copyEmpty => 'That file has no pages. Nothing was added.';

  @override
  String get nbdFreeUp => 'Free up space';

  @override
  String get nbdFreeingUp => 'Freeing up space…';

  @override
  String get nbdFreeUpTitle => 'Free up space?';

  @override
  String get nbdFreeUpBody =>
      'This makes the working file smaller. Nothing on your pages changes.\n\nOpenote first checks every picture is safe in the notebook folder.\n\nIt then lists unused videos and files for you to choose.';

  @override
  String get nbdFreeUpNothing => 'Nothing to free up.';

  @override
  String dropMoveToNotebook(String notebook) {
    return 'Move to $notebook';
  }

  @override
  String navMoveDone(String name, String notebook) {
    return 'Moved “$name” to $notebook. A copy is in the old notebook’s recycle bin.';
  }

  @override
  String navMoveUnreadable(String name) {
    return 'Couldn’t move “$name” because some of its files can’t be read. Nothing changed.';
  }

  @override
  String get navMoveReadOnly =>
      'Couldn’t move it. A newer Openote made one of these notebooks. Update Openote, then try again.';

  @override
  String navMoveAlreadyThere(String name) {
    return 'Couldn’t move “$name”. That notebook already has a copy.';
  }

  @override
  String navMoveFailed(String name) {
    return 'Couldn’t move “$name”. It’s still where it was.';
  }

  @override
  String dropMoveToEndOfNotebook(String notebook) {
    return 'Move to end of $notebook';
  }

  @override
  String expSizeAbout(String size) {
    return 'About $size when saved';
  }

  @override
  String get expMdFolder => 'Save as a folder of files instead of a zip';

  @override
  String get nbdPartVideosTip => 'Videos and recordings';

  @override
  String get nbdPartChangesTip => 'Every change, kept for history and sync';

  @override
  String get nbdPartPagesTip => 'Your pages, ready to open';

  @override
  String get syncAddMirrorTip => 'One up-to-date copy somewhere else';

  @override
  String get syncAddBackupTip =>
      'Dated copies, closer together for recent ones';

  @override
  String backupEveryMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count minutes',
      one: 'Every minute',
    );
    return '$_temp0';
  }

  @override
  String backupEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count hours',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String backupEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count days',
      one: 'Every day',
    );
    return '$_temp0';
  }

  @override
  String backupEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count weeks',
      one: 'Every week',
    );
    return '$_temp0';
  }

  @override
  String backupKeepCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Keep $count copies',
      one: 'Keep 1 copy',
    );
    return '$_temp0';
  }

  @override
  String binBackupsGoToo(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Its $count backups in $folder are deleted too.',
      one: 'Its backup in $folder is deleted too.',
    );
    return '$_temp0';
  }

  @override
  String get binBackupsStay => 'Its backups on this device stay too.';

  @override
  String get binEmptyBackupsToo =>
      'The backups of the notebooks in it are deleted too.';

  @override
  String get versionsTitle => 'Earlier versions';

  @override
  String versionsOf(String name) {
    return '“$name”';
  }

  @override
  String get versionsNow => 'Now';

  @override
  String get versionsNowBody =>
      'This is how it is now. Choose an earlier time to compare.';

  @override
  String get versionsYesterday => 'Yesterday';

  @override
  String versionsWhen(String day, String time) {
    return '$day, $time';
  }

  @override
  String versionsTimeRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String get versionsPageMade => 'Page made';

  @override
  String get versionsSectionMade => 'Section made';

  @override
  String get versionsGroupMade => 'Group made';

  @override
  String versionsPagesTouched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get versionsReading => 'Reading the history…';

  @override
  String get versionsNoneTitle => 'No earlier versions yet';

  @override
  String get versionsNoneBody => 'They appear here after this changes.';

  @override
  String versionsLockedTitle(String name) {
    return '“$name” is locked';
  }

  @override
  String get versionsLockedBody => 'Unlock it to see earlier versions.';

  @override
  String get versionsCantTitle => 'Couldn’t rebuild this from its history';

  @override
  String get versionsCantBody =>
      'Nothing was changed. These backups have the notebook, and each opens as a new notebook.';

  @override
  String get versionsCantNoBackups =>
      'Nothing was changed. Add a backup in Files and space to keep copies.';

  @override
  String get versionsSame => 'Nothing is different from now.';

  @override
  String versionsBoxesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boxes are different now.',
      one: '1 box is different now.',
    );
    return '$_temp0';
  }

  @override
  String versionsPagesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages are different now.',
      one: '1 page is different now.',
    );
    return '$_temp0';
  }

  @override
  String versionsSectionsDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sections are different now.',
      one: '1 section is different now.',
    );
    return '$_temp0';
  }

  @override
  String versionsBoxesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boxes were added since.',
      one: '1 box was added since.',
    );
    return '$_temp0';
  }

  @override
  String get versionsShowChanges => 'Show changes';

  @override
  String get versionsChanged => 'Changed since';

  @override
  String get versionsRemoved => 'Removed since';

  @override
  String get versionsAdded => 'Added since';

  @override
  String get versionsMoved => 'Moved since';

  @override
  String get versionsRestored => 'Restored';

  @override
  String versionsNowIn(String name) {
    return 'Now in “$name”';
  }

  @override
  String get versionsInBin => 'In the recycle bin';

  @override
  String versionsAndSubpages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'And $count subpages',
      one: 'And 1 subpage',
    );
    return '$_temp0';
  }

  @override
  String versionsInsideDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages are different',
      one: '1 page is different',
    );
    return '$_temp0';
  }

  @override
  String get versionsShow => 'Show as it was';

  @override
  String get versionsRestoreCopy => 'Restore as a copy';

  @override
  String get versionsRestoreAll => 'Restore all';

  @override
  String versionsConfirmTitle(String name, String when) {
    return 'Restore “$name” to $when?';
  }

  @override
  String versionsConfirmBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages go back to how they were.',
      one: '1 page goes back to how it was.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmReturns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages or sections come back.',
      one: '1 page or section comes back.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmToBin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages or sections go to the recycle bin.',
      one: '1 page or section goes to the recycle bin.',
    );
    return '$_temp0';
  }

  @override
  String get versionsConfirmUndo => 'You can undo this.';

  @override
  String versionsRestoredNotice(String name, String when) {
    return 'Restored “$name” to $when.';
  }

  @override
  String versionsCopyName(String name, String date) {
    return '$name ($date)';
  }

  @override
  String versionsCopiedNotice(String name, String date) {
    return 'Copied “$name” as it was on $date.';
  }

  @override
  String get backupNoNotebook =>
      'Couldn’t open this backup, as it has no notebook file. Nothing was changed. Try a newer one.';

  @override
  String get backupsHeading => 'Backups';

  @override
  String backupCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dated copies',
      one: '1 dated copy',
    );
    return '$_temp0';
  }

  @override
  String get versionsUndoChangedSince =>
      'Couldn’t undo, as it has changed since. Nothing was changed. Restore it from Earlier versions instead.';

  @override
  String get versionsUndoFailed =>
      'Couldn’t undo. Nothing was changed. Restore it from Earlier versions instead.';

  @override
  String get versionsChangedSinceOpen =>
      'This changed since you opened it. The comparison is up to date now.';

  @override
  String get backupOnThisDevice => 'On this device';

  @override
  String get versionsRestoreBox => 'Restore box';

  @override
  String get saveProblemListLocked =>
      'A newer Openote last used your notebook list. Notebooks you add, rename or delete now are forgotten at the next start.\n\nUpdate Openote to fix this.';

  @override
  String get listRepaired => 'Your notebook list was automatically repaired.';

  @override
  String get storageNeedsUpdate => 'Update Openote first. Nothing has changed.';

  @override
  String get storageNoFolder =>
      'Couldn’t open the notebook folder. Nothing has changed.';

  @override
  String storagePicturesNotSafe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pictures or drawings aren’t safe in the notebook folder yet. Keep the notebook open for a minute, then try again.',
      one:
          '1 picture or drawing isn’t safe in the notebook folder yet. Keep the notebook open for a minute, then try again.',
    );
    return '$_temp0';
  }

  @override
  String get storageReopen =>
      'Close the notebook, open it again, then try again.';

  @override
  String get storageNotOpen => 'Open the notebook first.';

  @override
  String get storageBusy =>
      'Openote is busy with a notebook. Try again when it finishes.';

  @override
  String get storageNoSpaceCheck =>
      'Couldn’t check the free space, so nothing has changed.';

  @override
  String storageNeedsSpace(String needed, String free) {
    return 'This needs $needed free, and the disk has $free. Nothing has changed.';
  }

  @override
  String get storageInUse =>
      'Something else is using this notebook. Close it, then try again.';

  @override
  String get storageFreeUpFailed =>
      'Couldn’t finish freeing up space. Your pictures and drawings are safe.';

  @override
  String get storageAlreadyUpdated => 'Already updated.';

  @override
  String get storageAlreadyUndone => 'Already undone.';

  @override
  String get storageHistoryUnreadable =>
      'Couldn’t read the notebook’s history. Nothing has changed.';

  @override
  String get storageNoHistory =>
      'There’s no history yet. Change something, then try again.';

  @override
  String storageHistoryMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The history is missing $count pages or sections, so nothing has changed.',
      one: 'The history is missing 1 page or section, so nothing has changed.',
    );
    return '$_temp0';
  }

  @override
  String get storageUpdateFailed =>
      'Couldn’t update storage. Your notes haven’t changed.';

  @override
  String get storageUndoFailed =>
      'Couldn’t undo the update. Your notes haven’t changed.';

  @override
  String get storagePartUnreadable =>
      'Couldn’t read part of this notebook, so nothing was removed. Try again shortly.';

  @override
  String get storageStillSaving => 'Still saving. Try again shortly.';

  @override
  String get storageChangesArriving =>
      'Changes are still arriving. Try again shortly.';

  @override
  String get storageDeletionsUnreadable =>
      'Couldn’t check recent deletions, so no videos were removed.';

  @override
  String get storageShrinkFailed => 'Couldn’t shrink handwriting.';

  @override
  String get storageUpdatingTables => 'Updating tables…';

  @override
  String get storageShrinkingHandwriting => 'Shrinking handwriting…';

  @override
  String get storageHandwritingShrunk => 'Handwriting shrunk.';

  @override
  String get barHeading2 => 'Heading 2';

  @override
  String get barHeading3 => 'Heading 3';

  @override
  String get eraserArea => 'Area';

  @override
  String get eraserStroke => 'Stroke';

  @override
  String get inkShapeFreehand => 'Freehand';

  @override
  String get inkShapeLine => 'Line (hold Shift to keep it straight)';

  @override
  String get inkShapeArrow => 'Arrow (hold Shift to keep it straight)';

  @override
  String get inkShapeRectangle => 'Rectangle (hold Shift for a square)';

  @override
  String get inkShapeEllipse => 'Ellipse (hold Shift for a circle)';

  @override
  String get inkShapeTriangle => 'Triangle';

  @override
  String get colourAutomatic => 'Automatic';

  @override
  String get colourAutomaticTip => 'Dark on light pages, light on dark pages';

  @override
  String get colourMore => 'More colours';

  @override
  String get colourSuggested => 'Suggested';

  @override
  String get colourGrid => 'Colours';

  @override
  String get colourMine => 'My colours';

  @override
  String get colourMineAdd => 'Make a colour';

  @override
  String get colourKept => 'Kept in My colours';

  @override
  String get colourUse => 'Use';

  @override
  String get colourRemove => 'Remove';

  @override
  String get colourRemoveTip => 'Remove from My colours';

  @override
  String get colourRemoved => 'Colour removed';

  @override
  String get colourNoHighlight => 'No highlight';

  @override
  String get colourNoBackground => 'No background';

  @override
  String get colourBrightness => 'Brightness';

  @override
  String get colourWheel => 'Colour wheel';

  @override
  String get colourBlue => 'Blue';

  @override
  String get colourRed => 'Red';

  @override
  String get colourGreen => 'Green';

  @override
  String get colourPurple => 'Purple';

  @override
  String get colourGold => 'Gold';

  @override
  String get colourYellow => 'Yellow';

  @override
  String get colourPink => 'Pink';

  @override
  String get touchDrawAutoTip => 'Fingers stop drawing once you use a pen';

  @override
  String get colourHighlightTitle => 'Highlight colour';

  @override
  String get fontSearch => 'Search fonts';

  @override
  String get fontNoMatch => 'No matching fonts.';

  @override
  String get fontDefault => 'Default';

  @override
  String get fontSample => 'The quick brown fox jumps over the lazy dog';

  @override
  String get objectRowSwitchToCanvas => 'Switch to canvas';

  @override
  String get objectRowSwitchToPages => 'Switch to pages';

  @override
  String get barUpdateOpenote => 'Update Openote';

  @override
  String get barMore => 'More';

  @override
  String get menuPin => 'Pin';

  @override
  String get menuUnpin => 'Unpin';

  @override
  String get menuPinAllPdf => 'Pin all PDF pages';

  @override
  String get menuUnpinAllPdf => 'Unpin all PDF pages';

  @override
  String menuPinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pinned $count pages.',
      one: 'Pinned 1 page.',
    );
    return '$_temp0';
  }

  @override
  String menuUnpinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Unpinned $count pages.',
      one: 'Unpinned 1 page.',
    );
    return '$_temp0';
  }

  @override
  String get menuSavePicture => 'Save picture as';

  @override
  String get menuOpenPdf => 'Open PDF';

  @override
  String get menuShowAsWindow => 'Show as window';

  @override
  String get menuChangeToLink => 'Change to link';

  @override
  String get menuBackgroundColour => 'Background colour';

  @override
  String get menuRemoveBackground => 'Remove background';

  @override
  String get menuCut => 'Cut';

  @override
  String get menuPaste => 'Paste';

  @override
  String get menuGroup => 'Group';

  @override
  String get menuUngroup => 'Ungroup';

  @override
  String get menuBringToFront => 'Bring to front';

  @override
  String get menuSendToBack => 'Send to back';

  @override
  String get menuDelete => 'Delete';

  @override
  String get menuDeleteKey => 'Del';

  @override
  String get pageBackground => 'Page background';

  @override
  String get pictureNotHere =>
      'That picture hasn’t arrived yet. Try again after it syncs.';

  @override
  String get pdfNotHere =>
      'That PDF hasn’t arrived yet. Try again after it syncs.';

  @override
  String savedTo(String path) {
    return 'Saved to $path.';
  }

  @override
  String get dropToAdd => 'Drop to add';

  @override
  String dropAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count items.',
      one: 'Added 1 item.',
    );
    return '$_temp0';
  }

  @override
  String get dropNoFolders => 'Folders can’t be added. Drop files instead.';

  @override
  String get dropFailed => 'Couldn’t add that.';

  @override
  String linkCouldNotOpen(String address) {
    return 'Couldn’t open $address.';
  }

  @override
  String get windowTitle => 'Window';

  @override
  String get windowExplain => 'A live view of part of another page.';

  @override
  String get windowFindPage => 'Find a page';

  @override
  String get windowNoMatch => 'No matching pages.';

  @override
  String get windowChangePage => 'Change page';

  @override
  String windowDragOver(String title) {
    return 'Drag over “$title” to choose what to show.';
  }

  @override
  String windowThisPage(String title) {
    return '$title (this page)';
  }

  @override
  String get windowWholePage => 'Whole page';

  @override
  String get windowDragArea => 'Drag to choose an area';

  @override
  String get windowAreaChosen => 'Area chosen';

  @override
  String get windowInsert => 'Insert window';

  @override
  String get windowNewer => 'Update Openote to see this window.';

  @override
  String get windowPageDeleted => 'This window’s page was deleted.';

  @override
  String get windowOwnPage => 'A window can’t show all of its own page.';

  @override
  String get windowNothingYet => 'Nothing to show yet.';

  @override
  String get windowHasPasscode => 'This page has a passcode.';

  @override
  String windowOpen(String title) {
    return 'Open “$title”';
  }

  @override
  String get windowInBin => 'This page is in the recycle bin';

  @override
  String windowDeletedTitle(String title) {
    return '$title (deleted)';
  }

  @override
  String get windowDeletedPage => 'Deleted page';

  @override
  String get panelTags => 'Tags';

  @override
  String get panelOutline => 'Outline';

  @override
  String get panelLinks => 'Links';

  @override
  String panelClose(String panel) {
    return 'Close $panel';
  }

  @override
  String a11yCodeBox(String code) {
    return 'Code box. $code';
  }

  @override
  String a11yEquation(String equation) {
    return 'Equation. $equation';
  }

  @override
  String a11yFile(String name) {
    return 'File: $name';
  }

  @override
  String a11yFlashcard(String question) {
    return 'Flashcard: $question';
  }

  @override
  String a11yGraph(String equation) {
    return 'Graph of $equation';
  }

  @override
  String a11yEvaluate(String equation) {
    return 'Evaluate $equation';
  }

  @override
  String get a11yUnknownBox => 'Unknown box';

  @override
  String get pageTitleHint => 'Page title';

  @override
  String pageTitleA11y(String title) {
    return 'Page title: $title';
  }

  @override
  String canvasDuplicate(String keys) {
    return 'Duplicate ($keys)';
  }

  @override
  String get tableHeader => 'Header';

  @override
  String dateDayFullYear(
      String weekday, String day, String month, String year) {
    return '$weekday $day $month $year';
  }

  @override
  String get exportPageFailed =>
      'This page couldn’t be exported. Open it in Openote and export it on its own.';

  @override
  String expPagesPictured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pages are in as pictures, as they couldn’t be drawn normally.',
      one: '1 page is in as a picture, as it couldn’t be drawn normally.',
    );
    return '$_temp0';
  }

  @override
  String expPagesNotExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pages couldn’t be exported. Open each one and export it on its own.',
      one: '1 page couldn’t be exported. Open it and export it on its own.',
    );
    return '$_temp0';
  }

  @override
  String get planUntitledSection => 'Untitled section';

  @override
  String get planRepeats => 'Repeats. Later dates aren’t shown.';

  @override
  String get planOnline => 'Online';

  @override
  String get calNoAddress => 'Paste a calendar address.';

  @override
  String get calUnreadableFile => 'Couldn’t read that file.';

  @override
  String get calNotAddress => 'That isn’t a web address.';

  @override
  String calTooBig(String size) {
    return 'That calendar is too big. The limit is $size MB.';
  }

  @override
  String get calNotCalendar => 'That address isn’t a calendar.';

  @override
  String get calNeedsPassword =>
      'That calendar needs a password. Use its private address instead. In Google Calendar: Settings ▸ your calendar ▸ “Secret address in iCal format”.';

  @override
  String get calNotFound =>
      'Nothing is at that address. Check it hasn’t expired.';

  @override
  String get calBusy =>
      'The calendar server is busy. Try again in a few minutes.';

  @override
  String get calServerProblem =>
      'The calendar server has a problem. Try again later.';

  @override
  String calStatus(String code) {
    return 'Couldn’t load the calendar (error $code).';
  }

  @override
  String get calUnreachable =>
      'Couldn’t reach that address. Check it and your connection.';

  @override
  String get calInsecure => 'Couldn’t connect securely to that server.';

  @override
  String get calTimeout => 'The server took too long to answer.';

  @override
  String get calUnfinished =>
      'The calendar didn’t finish downloading. Download the .ics file and paste its location here.';

  @override
  String get calUnknown => 'Couldn’t load the calendar.';

  @override
  String get exportFolderExists => 'That folder already exists.';

  @override
  String get importThisFolder => 'Import this folder';

  @override
  String get exportColumn => 'Column';

  @override
  String get exportWindowLocked => 'Window onto a locked page';

  @override
  String exportWindowOnto(String title) {
    return 'Window: $title';
  }

  @override
  String get exportMdNoDrawing =>
      'Markdown can’t show this page’s drawing. Export it as a PDF to see it.';

  @override
  String get importTitle => 'Importing notes';

  @override
  String get importArriveNote =>
      'Pages appear in the sidebar as they arrive. You can use them straight away.';

  @override
  String get importHide => 'Hide';

  @override
  String get importStop => 'Stop import';

  @override
  String importPagesOf(int done, int total) {
    return '$done of $total pages';
  }

  @override
  String get importFailedTitle => 'Import failed';

  @override
  String get importCancelledTitle => 'Import cancelled';

  @override
  String get importReadyTitle => 'Notebook ready';

  @override
  String get importOpenNotebook => 'Open notebook';

  @override
  String get importNoLocation => 'Couldn’t read that file.';

  @override
  String importFileDone(String what) {
    return 'Imported $what.';
  }

  @override
  String importFileDoneSkipped(String what, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $what. Couldn’t read $count sections.',
      one: 'Imported $what. Couldn’t read 1 section.',
    );
    return '$_temp0';
  }

  @override
  String get importNothingReadable => 'Couldn’t read anything in that file.';

  @override
  String get importFileFailed => 'Couldn’t import the file.';

  @override
  String importLostSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sections, to be retried',
      one: '1 section, to be retried',
    );
    return '$_temp0';
  }

  @override
  String importLostPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages, to be retried',
      one: '1 page, to be retried',
    );
    return '$_temp0';
  }

  @override
  String importLostInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'handwriting on $count pages',
      one: 'handwriting on 1 page',
    );
    return '$_temp0';
  }

  @override
  String importLostPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pictures',
      one: '1 picture',
    );
    return '$_temp0';
  }

  @override
  String importLostFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String arrivalPages(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String arrivalPictures(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n pictures',
      one: '1 picture',
    );
    return '$_temp0';
  }

  @override
  String arrivalStrokes(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n handwriting strokes',
      one: '1 handwriting stroke',
    );
    return '$_temp0';
  }

  @override
  String arrivalTags(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n tags',
      one: '1 tag',
    );
    return '$_temp0';
  }

  @override
  String listAnd(String first, String last) {
    return '$first and $last';
  }

  @override
  String importCsvCapped(int count, int total, int rows, int columns) {
    return 'Imported $count of $total rows. A table holds up to $rows × $columns.';
  }

  @override
  String get importUntitledNotebook => 'Untitled notebook';

  @override
  String get importUnnamedSection => 'Section';

  @override
  String get importUnnamedPage => 'Imported page';

  @override
  String get importUnnamedFile => 'File';

  @override
  String get importOneNoteSection => 'OneNote section';

  @override
  String get importReadingSection => 'Reading the section…';

  @override
  String importPageOf(int done, int total) {
    return 'Importing page $done of $total…';
  }

  @override
  String unfinishedStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import stopped with $count pages to go.',
      one: 'Import stopped with 1 page to go.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedStoppedSome => 'Import stopped with some pages to go.';

  @override
  String unfinishedArriving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Still importing: $count pages to go.',
      one: 'Still importing: 1 page to go.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedArrivingSome => 'Some pages are still to come.';

  @override
  String get unfinishedFinishNow => 'Finish now';

  @override
  String get unfinishedLeave => 'Don’t finish';

  @override
  String get graphSignedOut => 'Your Microsoft sign-in expired. Sign in again.';

  @override
  String get graphNoSignInSetUp =>
      'This copy of Openote can’t sign in to Microsoft.';

  @override
  String get graphNoBrowser => 'Couldn’t open your browser to sign in.';

  @override
  String get graphSignInUnfinished =>
      'Sign-in wasn’t finished, so nothing was imported.';

  @override
  String get graphSignInMismatch =>
      'That sign-in didn’t match, so it was refused.';

  @override
  String get graphUnreachable =>
      'Couldn’t reach Microsoft. Check your internet. Imported pages are safe.';

  @override
  String get graphUnreadableReply => 'Couldn’t read Microsoft’s reply.';

  @override
  String get graphNotApproved =>
      'Your organisation hasn’t approved Openote. An administrator may need to allow it.';

  @override
  String get graphAppRefused =>
      'Microsoft refused this copy of Openote. It isn’t your account. Report this problem.';

  @override
  String get graphNeedsPermission =>
      'Openote needs your permission to read your notebooks.';

  @override
  String get graphSignInRefused => 'Microsoft didn’t finish the sign-in.';

  @override
  String get graphBusy => 'Microsoft is busy. Try again later.';

  @override
  String get graphReadFailed => 'Couldn’t read from OneNote.';

  @override
  String get graphNotebookRefused =>
      'Microsoft won’t let Openote read that notebook.';

  @override
  String get graphNotebookGone => 'That notebook is no longer in OneNote.';

  @override
  String get graphStopped => 'Stopped.';

  @override
  String get graphPageFailed => 'Sign-in failed';

  @override
  String get graphPageSignedIn => 'Signed in';

  @override
  String get graphPageClose => 'You can close this tab.';

  @override
  String get graphPageBack => 'You can close this tab and go back to Openote.';

  @override
  String get graphLinkNotUnderstood =>
      'That isn’t a OneNote link. Paste the whole link.';

  @override
  String get graphLinkNotOpenable =>
      'Microsoft couldn’t open that link. It may have expired or you may not have access.';

  @override
  String get graphWrongAccountKind =>
      'That link needs a different kind of account. Use another account.';

  @override
  String get graphLinkPersonalSoon =>
      'Links to personal notebooks aren’t ready yet. Use a file instead.';

  @override
  String get graphLinkNotPublic =>
      'That link asks for a sign-in. Ask the owner to share it with anyone who has the link, then paste it again.';

  @override
  String get graphNoBrowserComponent =>
      'This device is missing the browser part Openote needs for links. Use a file instead.';

  @override
  String get oneNoteLinkPartHidden =>
      'Some of this notebook isn’t shared through the link. Ask the owner to share all of it.';

  @override
  String get linkStageOpening => 'Opening the link…';

  @override
  String get linkStageWaiting => 'Waiting for Microsoft to show the notebook…';

  @override
  String get linkStageListing => 'Listing the notebook’s files…';

  @override
  String linkStageDownloading(int done, int total) {
    return 'Downloading section $done of $total…';
  }

  @override
  String linkStageReading(int done, int total) {
    return 'Reading section $done of $total…';
  }

  @override
  String linkAmountOf(int done, int total) {
    return '$done of $total MB';
  }

  @override
  String get linkStageSlow => 'Still working. Microsoft is slow to answer.';

  @override
  String get graphLinkStalled =>
      'Microsoft stopped answering. Check your connection, then try again.';

  @override
  String get linkTryAgain => 'Try again';

  @override
  String get pictureMissingWhy => 'This picture is not in the file.';

  @override
  String get graphNoBrowserLinux =>
      'Links need WebKitGTK. Install “libwebkit2gtk-4.1-0” (Debian, Ubuntu) or “webkit2gtk4.1” (Fedora), then try again.';

  @override
  String get oneNoteLinkHint => 'Paste the link here';

  @override
  String graphMicrosoftSaid(String reason) {
    return 'Microsoft said: $reason';
  }

  @override
  String get updateDownloadBroken =>
      'The download didn’t finish or was damaged, so nothing was installed. Check your internet and try again.';

  @override
  String get updateNotVerified =>
      'Couldn’t confirm this update comes from Openote, so nothing was installed. Check your internet and try again, or download it yourself.';

  @override
  String get updateInstallerFailed => 'Couldn’t start the installer.';

  @override
  String get updateReadMore => 'Read more on the download page.';

  @override
  String get updateShowMore => 'Show more';

  @override
  String get updateShowLess => 'Show less';

  @override
  String shellSaveProblemTip(String problem) {
    return '$problem Press for details.';
  }

  @override
  String get penTestInstructions =>
      'Draw in the box, hover the pen and press its buttons. Then copy the results into your report.';

  @override
  String get penTestDrawHere => 'Draw and hover here';

  @override
  String get keyCtrl => 'Ctrl';

  @override
  String get keyShift => 'Shift';

  @override
  String get keyEnter => 'Enter';

  @override
  String get keyEsc => 'Esc';

  @override
  String get keySpace => 'Space';

  @override
  String get keyBackspace => 'Backspace';

  @override
  String get keyPageUp => 'PgUp';

  @override
  String get keyPageDown => 'PgDn';

  @override
  String get keyHome => 'Home';

  @override
  String get keyEnd => 'End';

  @override
  String get keyMenu => 'Menu key';

  @override
  String get keyRightClick => 'Right-click';

  @override
  String get kmAnywhere => 'Anywhere';

  @override
  String get kmWriting => 'Writing';

  @override
  String get kmPage => 'Page';

  @override
  String get kmEquations => 'Equations';

  @override
  String get kmTables => 'Tables';

  @override
  String get kmCodeBoxes => 'Code boxes';

  @override
  String get kmBoards => 'Boards';

  @override
  String get kmPdf => 'PDF viewer';

  @override
  String get kmFind => 'Find';

  @override
  String get kmKeysAfterWord => 'Tab, after a word';

  @override
  String get kmKeysJustType => 'Just start typing';

  @override
  String get kmKeysWrap => '( \" * … with text selected';

  @override
  String kmKeysSymbol(String space) {
    return 'A backslash, a name, then $space';
  }

  @override
  String get kmKeysSlash => '/ then a number';

  @override
  String kmKeysEqualsSpace(String space) {
    return '= then $space';
  }

  @override
  String kmKeysLeaveTable(String esc) {
    return '$esc, or ↓ from the last row';
  }

  @override
  String kmKeysAddCard(String enter, String label) {
    return '$enter on “$label”';
  }

  @override
  String get boardAddCard => 'Add a card';

  @override
  String get kmThisList => 'This list';

  @override
  String get kmNextPrevPage => 'Next / previous page';

  @override
  String get kmNextPrevSection => 'Next / previous section';

  @override
  String get kmNewPage => 'New page after this one';

  @override
  String get kmNewSubpage => 'New subpage';

  @override
  String get kmSidebar => 'Hide or show the sidebar';

  @override
  String get kmNewEquation =>
      'New equation, or turn the selected words into one';

  @override
  String get kmNewEquationLine => 'New equation on its own line';

  @override
  String get kmMoveAround =>
      'Move between the sidebar, toolbar, page, panel and pop-ups';

  @override
  String kmReview(String review, String enter, String del) {
    return '$review (English only). ↑ and ↓ move, $enter accepts, $del ignores';
  }

  @override
  String get kmMenu => 'Open the menu here, or the selected box’s menu';

  @override
  String get kmBack => 'Go back one step';

  @override
  String get kmBoldItalicUnderline => 'Bold / italic / underline';

  @override
  String get kmTableOrIndent => 'Start a table. At the start of a line, indent';

  @override
  String get kmItalicLadder => 'Italic. Again for bold, then both';

  @override
  String get kmMarkdownLadders =>
      'Code / subscript, then strikethrough / superscript / italic, then bold / equation';

  @override
  String get kmSubSuper => 'Subscript / superscript (H₂O, x²)';

  @override
  String get kmColour => 'Colour the selection. Again to remove';

  @override
  String get kmCase => 'Selection to UPPERCASE. Again for lowercase';

  @override
  String get menuChangeCase => 'Change case';

  @override
  String kmTagLine(String tags) {
    return 'Tag the line: $tags';
  }

  @override
  String get kmPaste => 'Paste';

  @override
  String get kmUnicode => 'Swap a character and its U+ code';

  @override
  String get kmWrap => 'Put them around the selection';

  @override
  String get kmSelectNextBox => 'Select the next / previous box';

  @override
  String get kmSelectNearest => 'Select the nearest box that way';

  @override
  String get kmEditBox => 'Edit the selected box';

  @override
  String get kmWriteInBox => 'Write in the selected box';

  @override
  String kmMoveBox(String shift) {
    return 'Move the box (add $shift for 1 px)';
  }

  @override
  String get kmTools => 'Select, Text, Pen, Highlighter, Eraser';

  @override
  String get kmCopyBoxes => 'Copy / cut / paste boxes';

  @override
  String get kmDuplicateBox => 'Duplicate the box';

  @override
  String get kmGroup => 'Group / ungroup';

  @override
  String get kmDelete => 'Delete the selection';

  @override
  String get kmRedo => 'Redo';

  @override
  String get kmPrint => 'Print the page';

  @override
  String get kmZoom => 'Zoom in / out';

  @override
  String get kmResetZoom => 'Reset zoom';

  @override
  String get kmEqStart => 'New equation';

  @override
  String get kmEqFinish => 'Finish and keep writing';

  @override
  String get kmEqNextEmpty => 'Next / previous empty box';

  @override
  String get kmEqLeftRight => 'Move along, into fractions and roots';

  @override
  String get kmEqUpDown => 'Move between top and bottom, or rows';

  @override
  String get kmEqSymbols => 'Symbols by name, such as \\alpha or \\sqrt';

  @override
  String get kmEqFraction => 'A fraction, such as 1/2';

  @override
  String get kmEqBecome => 'Become ≤ ≥ ≠ →';

  @override
  String get kmEqSpace => 'A space, or finish a symbol name';

  @override
  String get kmEqBackspace => 'Step into a fraction or root before deleting';

  @override
  String get kmSubSuperShort => 'Subscript / superscript';

  @override
  String get kmEqClipboard => 'Copy, cut or paste as LaTeX';

  @override
  String get kmNewRow => 'New row';

  @override
  String get kmNewColumn => 'New column';

  @override
  String get kmEqAnswer => 'Add the answer';

  @override
  String get kmTableTab => 'Next / previous cell. The last one adds a row';

  @override
  String get kmTableArrows => 'Move between cells';

  @override
  String get kmTableEnter => 'Cell below. The last one adds a row';

  @override
  String get kmTableNewLine => 'New line in the cell';

  @override
  String get kmTableLeave => 'Leave the table';

  @override
  String get kmTableMenu => 'Insert or delete a row or column';

  @override
  String get kmIndent => 'Indent';

  @override
  String get kmBoardOpen => 'Open the board. Again to edit a card';

  @override
  String get kmBoardArrows => 'Move between cards and columns';

  @override
  String get kmBoardMove => 'Move the card';

  @override
  String get kmBoardNew => 'New card';

  @override
  String get kmBoardDelete => 'Delete the card';

  @override
  String get kmBoardLeave => 'Leave the board';

  @override
  String kmStudyShow(String good) {
    return 'Show answer. Again for $good';
  }

  @override
  String kmStudyGrade(String grades) {
    return 'Grade: $grades';
  }

  @override
  String get kmStudySave => 'Save the flashcard';

  @override
  String get kmPdfPage => 'Previous / next page';

  @override
  String get kmFirstLast => 'First / last page';

  @override
  String get kmScroll => 'Scroll';

  @override
  String get kmSelectAllCopy => 'Select all / copy';

  @override
  String get kmFindOpen => 'Open the find bar';

  @override
  String get kmFindMatch => 'Next / previous match';

  @override
  String get startBlockedTitle => 'Openote can’t save to this folder';

  @override
  String get startBlockedGuarded =>
      'Windows Security’s “Controlled folder access” is blocking Openote.';

  @override
  String get startBlockedDenied => 'Openote isn’t allowed to save here.';

  @override
  String get startBlockedFailed => 'Openote couldn’t save here.';

  @override
  String get startNotebooksIn => 'Your notebooks are in:';

  @override
  String get startNotesSafe => 'Your notes are safe and unchanged.';

  @override
  String get startCopying => 'Copying your notebooks…';

  @override
  String get startCopyNotebooks => 'Copy notebooks';

  @override
  String startCopiesTo(String folder) {
    return 'Copies them to $folder. The originals stay.';
  }

  @override
  String get startCopyFailed => 'Couldn’t copy the notebooks.';

  @override
  String get startAllowHere => 'Or allow Openote to save here';

  @override
  String get startAllowSteps =>
      '1. Open Windows Security, then Virus & threat protection.\n2. Under Ransomware protection, choose Manage ransomware protection.\n3. Choose Allow an app through Controlled folder access, then Add an allowed app, and pick Openote.\n4. Start Openote again.';

  @override
  String get startFailedTitle => 'Openote couldn’t start';

  @override
  String get startFailedBody =>
      'Your notes aren’t affected. Report the problem and include the details below.';

  @override
  String get nbSomeInkLeftOut =>
      ' Some handwriting couldn’t be read and was left out.';

  @override
  String get insertPickerFailed => 'Couldn’t open the file picker.';

  @override
  String get insertTableNoRows => 'That file has no rows in it.';

  @override
  String get insertVideoFailed => 'Couldn’t add the video.';

  @override
  String get insertNoOtherPages => 'No other pages yet.';

  @override
  String get insertOpeningPdf => 'Opening the PDF…';

  @override
  String insertImportingPage(int done, int total) {
    return 'Importing page $done of $total…';
  }

  @override
  String get commonDetails => 'Details';

  @override
  String get fileOpenInApp => 'Open in your usual app';

  @override
  String get commonSaveCopy => 'Save a copy';

  @override
  String get pdfOpenToRead => 'Open to read and copy';

  @override
  String pdfPagesOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages. Open to read and copy.',
      one: '1 page. Open to read and copy.',
    );
    return '$_temp0';
  }

  @override
  String get linkCantOpen => 'Openote can’t open this link';

  @override
  String get linkOpenFailed => 'Couldn’t open the link.';

  @override
  String get fileMissing => 'The file is missing.';

  @override
  String get fileTooBigToImport => 'This file is too big to bring across.';

  @override
  String get fileNotReadableToImport => 'This file could not be read.';

  @override
  String get fileNoApp =>
      'No app on this device opens this kind of file. Save a copy instead.';

  @override
  String get videoNoApp => 'No app on this device opens this kind of file.';

  @override
  String get fileOpenFailed => 'Couldn’t open the file.';

  @override
  String get fileRunTitle => 'Run this file?';

  @override
  String get fileRunBody =>
      'This file is a program, so opening it runs it. Only run it if you know what it is and where it came from.';

  @override
  String get fileSaveCopyInstead => 'Save a copy instead';

  @override
  String get fileRunIt => 'Run it';

  @override
  String get copyFailed => 'Couldn’t save the copy.';

  @override
  String get pdfNotHereYet => 'Not here yet. It may still be syncing.';

  @override
  String get pictureMissing => 'Picture missing';

  @override
  String get videoDefaultName => 'Recording';

  @override
  String get videoClosePlayer => 'Close the player';

  @override
  String get videoPlayHere => 'Play here';

  @override
  String get videoOpenInPlayer => 'Open in your usual player';

  @override
  String get videoWhyCantPlay => 'Why can’t this play here?';

  @override
  String get videoNoFile => 'This video has no file';

  @override
  String get videoNotInCopy => 'This video isn’t in this copy of the notebook';

  @override
  String get videoPlayFailed => 'Couldn’t play this video.';

  @override
  String get videoPlay => 'Play';

  @override
  String get videoPause => 'Pause';

  @override
  String get videoMute => 'Mute';

  @override
  String get videoUnmute => 'Sound on';

  @override
  String get videoFullScreen => 'Full screen';

  @override
  String get videoExitFullScreen => 'Exit full screen';

  @override
  String get videoPosition => 'Place in the video';

  @override
  String videoPlaysElsewhere(String size) {
    return '$size · plays in your usual player';
  }

  @override
  String get videoNeedsPackage => 'Playing here needs one more package';

  @override
  String videoLinuxAdvice(String commands) {
    return 'Openote plays video through libmpv, which isn’t installed.\n\n$commands\n\nThe .deb and .rpm packages install it themselves. This usually only comes up when Openote was unpacked by hand.';
  }

  @override
  String get mediaLinkTitle => 'Add a video or link';

  @override
  String get mediaLinkBody =>
      'A link opens in your browser. Use it for a video on YouTube or anywhere else online.';

  @override
  String get mediaLinkNeedsHttp =>
      'Use a web address that starts with http or https.';

  @override
  String get mediaLinkName => 'Name (optional)';

  @override
  String get mediaLinkExample => 'Lecture 7: Truth tables';

  @override
  String get mediaLinkChooseFile => 'Choose a file';

  @override
  String get mediaLinkAdd => 'Add link';

  @override
  String get mediaCopying => 'Copying into the notebook';

  @override
  String get mediaCopyStopClose => 'Stop and close';

  @override
  String get mediaCopyKeep => 'Keep copying';

  @override
  String get mediaCopyLeaveBody =>
      'Closing now stops the copy and removes the part that was copied.';

  @override
  String get mediaCopyLeaveTitle => 'Still copying a video';

  @override
  String mediaCopyProgress(int percent, String size) {
    return '$percent% of $size';
  }

  @override
  String codeRunTip(String keys) {
    return 'Run ($keys)';
  }

  @override
  String get codeCopy => 'Copy code';

  @override
  String get codeClearOutput => 'Clear output';

  @override
  String codeShowingFirst(int count) {
    return 'Showing the first $count rows.';
  }

  @override
  String get codeLanguage => 'Language';

  @override
  String get codeOutput => 'Output';

  @override
  String get codeError => 'Error';

  @override
  String get codeGroupRunsHere => 'Runs on this device';

  @override
  String get codeGroupCFamily => 'C family';

  @override
  String get codeGroupCommon => 'Common languages';

  @override
  String get codeGroupWeb => 'Web pages';

  @override
  String get codeGroupMaths => 'Maths and statistics';

  @override
  String get codeGroupHardware => 'Hardware';

  @override
  String get codeGroupFunctional => 'Functional and logic';

  @override
  String get codeGroupData => 'Data files';

  @override
  String get codeGroupTerminal => 'Terminal';

  @override
  String get codeGroupPlain => 'Plain';

  @override
  String get codeGroupRecent => 'Recent';

  @override
  String get codeSearch => 'Search languages';

  @override
  String get codeNoMatch => 'No matching languages.';

  @override
  String get codePlainText => 'Plain text';

  @override
  String get codePseudocode => 'Pseudocode';

  @override
  String get codeAssembly => 'Assembly';

  @override
  String get codeRunStartFailed => 'Couldn’t run this code.';

  @override
  String get codeNothingReadable => 'The code didn’t print anything readable.';

  @override
  String codeStopped(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Stopped after $seconds seconds.',
      one: 'Stopped after 1 second.',
    );
    return '$_temp0';
  }

  @override
  String codeNoRunner(String language) {
    return '$language can’t run on this device.';
  }

  @override
  String get codeSqlUnsafe =>
      'SQL can’t run safely on this device, so it didn’t run.';

  @override
  String get codeDone => 'Done.';

  @override
  String get codeDoneNothingPrinted => 'Done. Nothing was printed.';

  @override
  String codeTablesOnPage(String names) {
    return 'Tables on this page: $names';
  }

  @override
  String get codeNoTablesYet => 'None yet. Add a table to this page.';

  @override
  String get codeCantRun => 'This copy of Openote can’t run code.';

  @override
  String codeOutputCut(int size) {
    return 'Output cut off at $size KB.';
  }

  @override
  String get boardColTodo => 'To do';

  @override
  String get boardColDoing => 'Doing';

  @override
  String get boardColDone => 'Done';

  @override
  String get boardNewColumn => 'New column';

  @override
  String get boardEditCard => 'Edit card';

  @override
  String get boardDeleteCard => 'Delete card';

  @override
  String get boardAddColumn => 'Add a column';

  @override
  String get boardDeleteEmptyColumn => 'Delete this empty column';

  @override
  String get mathDoorShapes => 'Structures';

  @override
  String get mathDoorOperators => 'Operators';

  @override
  String get mathDoorCompare => 'Compare';

  @override
  String get mathDoorCalculus => 'Calculus';

  @override
  String get mathDoorGreek => 'Greek';

  @override
  String get mathDoorSets => 'Sets';

  @override
  String get mathDoorFunctions => 'Functions';

  @override
  String get mathDoorSubjects => 'Subjects';

  @override
  String get mathTipShapes => 'Indices, roots, brackets, matrices and accents';

  @override
  String get mathTipOperators => 'Plus or minus, times, divide and more';

  @override
  String get mathTipCompare => 'Equals, inequalities and arrows';

  @override
  String get mathTipCalculus =>
      'Derivatives, integrals, limits, sums and products';

  @override
  String get mathTipGreek => 'Every Greek letter';

  @override
  String get mathTipSets => 'Membership, subsets, number sets and logic';

  @override
  String get mathTipFunctions => 'sin, cos, log and more';

  @override
  String get mathTipSubjects => 'Geometry, statistics and science';

  @override
  String get mathCatBuild => 'Structures';

  @override
  String get mathCatCommon => 'Common';

  @override
  String get mathCatSets => 'Sets and logic';

  @override
  String get mathCatStats => 'Statistics';

  @override
  String get mathCatGeometry => 'Geometry';

  @override
  String get mathCatScience => 'Science';

  @override
  String get mathSearchHint => 'Search, such as “not equal” or “theta”';

  @override
  String mathSearchFirst(String enter) {
    return '$enter picks the first match';
  }

  @override
  String mathNoButton(String more, String writeLatex) {
    return 'No button for that yet. You can write anything from $more ▸ $writeLatex.';
  }

  @override
  String get mathFindSymbol => 'Find a symbol by name';

  @override
  String get mathWriteLatex => 'Write LaTeX';

  @override
  String get mathWritingLatex =>
      'Writing LaTeX. Anything the buttons can’t do goes here.';

  @override
  String get mathBackToButtons => 'Back to the buttons';

  @override
  String get mathLatexHint =>
      'LaTeX or plain maths, such as \\sum_(n=1)^oo 1/n^2';

  @override
  String mathTips(String space) {
    return '1/2 makes a fraction · \\sqrt \\sum \\theta · = then $space works it out · Tab goes to the next box';
  }

  @override
  String get mathButtonsCantShow =>
      'The buttons can’t show this, so it stays as LaTeX.';

  @override
  String mathButtonsCantShowBit(String bit) {
    return 'The buttons can’t show “$bit” yet, so it stays as LaTeX.';
  }

  @override
  String get mathGraph => 'Graph';

  @override
  String get mathGraphTip => 'Graph this equation beside it';

  @override
  String get mathEvaluate => 'Evaluate';

  @override
  String get mathEvaluateTip => 'Try values in this equation, beside it';

  @override
  String get mathDegrees => 'Degrees. Click for radians.';

  @override
  String get mathRadians => 'Radians. Click for degrees.';

  @override
  String get mathResetView => 'Reset the view';

  @override
  String get mathAsDecimal => 'As a decimal';

  @override
  String get mathAsFraction => 'As a fraction';

  @override
  String get mathWorkAgain => 'Work it out again';

  @override
  String get mathFigures => 'Figures';

  @override
  String get mathAuto => 'Auto';

  @override
  String get mathNothingToGraph => 'Nothing to graph yet.';

  @override
  String get mathNothingToWorkOut => 'Nothing to work out yet.';

  @override
  String get mathCantWorkOutYet =>
      'This uses something Openote can’t work out yet.';

  @override
  String get mathOneEquals => 'Use only one equals sign.';

  @override
  String get mathVerticalNeedsNumber =>
      'A vertical line needs a number, such as x = 3.';

  @override
  String get mathXBothSides => 'x is on both sides, so it can’t be graphed.';

  @override
  String get mathStartWithY => 'Start it with y = to graph it.';

  @override
  String get mathVerticalNoValue => 'A vertical line has no value to work out.';

  @override
  String get mathCantRead => 'Couldn’t read that.';

  @override
  String get mathCantWorkOut => 'Couldn’t work that out.';

  @override
  String get mathOneSide => 'Use one side of the equals sign only.';

  @override
  String get mathLogBase => 'A log needs a base above 1.';

  @override
  String get mathFactorial => 'A factorial needs a whole number, 0 or more.';

  @override
  String get mathOneLetterLeft =>
      'Put one letter on its own on the left, then try values.';

  @override
  String get mathTooDeep => 'Too many brackets inside each other.';

  @override
  String get mathEndsEarly => 'It ends too soon.';

  @override
  String mathMissing(String mark) {
    return 'Missing $mark.';
  }

  @override
  String mathUnexpected(String text) {
    return 'Openote didn’t expect “$text” here.';
  }

  @override
  String mathBadNumber(String text) {
    return '“$text” isn’t a number.';
  }

  @override
  String mathCommaGroup(String number, String whole, String decimal) {
    return 'Is $number $whole or $decimal? Write the one you mean.';
  }

  @override
  String mathNeedsBrackets(String name) {
    return '$name needs brackets, such as $name(a, b).';
  }

  @override
  String mathNeedsNumbers(String name, int count) {
    return '$name needs $count numbers.';
  }

  @override
  String mathUnknownName(String name) {
    return 'Openote doesn’t know “$name”.';
  }

  @override
  String get mathEquationGone =>
      'Its equation was deleted, so there’s nothing to work out.';

  @override
  String get mathNoValue => 'No value';

  @override
  String get mathNotInEquation => 'Not in this equation';

  @override
  String mathEnterValues(String names) {
    return 'Enter $names';
  }

  @override
  String mathCantShowEnv(String name) {
    return 'Openote can’t show “$name” yet. The maths is saved exactly as written.';
  }

  @override
  String mathUnknownCommand(String command) {
    return 'Openote doesn’t know $command yet. The maths is saved exactly as written.';
  }

  @override
  String get mathCantShow =>
      'Openote can’t show this equation yet. The maths is saved exactly as written.';

  @override
  String get mathPasteUnreadable =>
      'Couldn’t read that maths, so nothing changed. It’s still on your clipboard.';

  @override
  String get mathActivateToEdit => 'Activate to edit';

  @override
  String get mathEmpty => 'Empty';

  @override
  String get listSep => ', ';

  @override
  String get mathEmptyEquation => 'Empty equation. Click to edit.';

  @override
  String get barStyle => 'Style';

  @override
  String get barNormalText => 'Normal text';

  @override
  String get barClearFormatting => 'Clear formatting';

  @override
  String get barSubscript => 'Subscript';

  @override
  String get barSuperscript => 'Superscript';

  @override
  String get barLine => 'Line across the page';

  @override
  String get drawSize => 'Size';

  @override
  String get mathFind => 'Find';

  @override
  String get mathLatex => 'LaTeX';

  @override
  String get mathDegreesName => 'Degrees';

  @override
  String get mathRadiansName => 'Radians';

  @override
  String get drawSelect => 'Select';

  @override
  String get drawText => 'Text';

  @override
  String get drawPen => 'Pen';

  @override
  String get drawHighlighter => 'Highlighter';

  @override
  String get drawEraser => 'Eraser';

  @override
  String get drawLasso => 'Lasso';

  @override
  String get pageSnap => 'Snap';

  @override
  String get barTag => 'Tag';

  @override
  String get drawShapes => 'Shapes';

  @override
  String get drawAutoShapes => 'Auto shapes';

  @override
  String get drawAutoShapesTip =>
      'Neatens shapes as you draw them. With this off, hold still at the end of one.';

  @override
  String get menuMakeShapes => 'Make shapes';

  @override
  String get settingsHoldForShape => 'Hold still for a neat shape';

  @override
  String get settingsHoldForShapeHint =>
      'Draw a line, box or circle and hold still at the end.';

  @override
  String mathSymbolName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'frac': 'fraction',
        'power': 'power',
        'subscript': 'subscript',
        'subsup': 'power and subscript',
        'sqrt': 'square root',
        'nthroot': 'nth root',
        'cbrt': 'cube root',
        'sum': 'sum',
        'int': 'integral',
        'iint': 'double integral',
        'oint': 'closed integral',
        'prod': 'product',
        'sumin': 'sum from i = 1 to n',
        'suminf': 'sum to infinity',
        'prodin': 'product from i = 1 to n',
        'intdx': 'definite integral, with dx',
        'limx0': 'limit as x goes to 0',
        'limxinf': 'limit as x goes to infinity',
        'lim': 'limit',
        'ddx': 'derivative',
        'partial': 'partial derivative',
        'paren': 'brackets that fit',
        'abs': 'absolute value',
        'floor': 'floor',
        'ceil': 'ceiling',
        'cases': 'piecewise',
        'matrix': 'matrix',
        'determinant': 'determinant',
        'binom': 'choose',
        'bar': 'bar',
        'hat': 'hat',
        'vec': 'vector arrow',
        'dot': 'dot',
        'tilde': 'tilde',
        'prime': 'prime',
        'words': 'words',
        'pm': 'plus or minus',
        'times': 'times',
        'div': 'divide',
        'cdot': 'times',
        'neq': 'not equal',
        'approx': 'roughly equal',
        'leq': 'less than or equal',
        'geq': 'greater than or equal',
        'lt': 'less than',
        'gt': 'greater than',
        'percent': 'percent',
        'degree': 'degrees',
        'infty': 'infinity',
        'factorial': 'factorial',
        'propto': 'proportional to',
        'ldots': 'and so on',
        'equiv': 'identical to',
        'eq': 'equals',
        'cong': 'congruent to',
        'll': 'much less than',
        'gg': 'much greater than',
        'to': 'goes to',
        'gets': 'left arrow',
        'leftrightarrow': 'both ways',
        'implies': 'implies',
        'impliedby': 'is implied by',
        'iff': 'if and only if',
        'mapsto': 'maps to',
        'therefore': 'therefore',
        'because': 'because',
        'in': 'is in',
        'notin': 'is not in',
        'subset': 'subset of',
        'subseteq': 'subset of or equal',
        'notsubset': 'not a subset of',
        'cup': 'union',
        'cap': 'intersection',
        'emptyset': 'empty set',
        'setminus': 'without',
        'naturals': 'natural numbers',
        'integers': 'integers',
        'rationals': 'rational numbers',
        'reals': 'real numbers',
        'complex': 'complex numbers',
        'forall': 'for all',
        'exists': 'there exists',
        'lnot': 'not',
        'land': 'and',
        'lor': 'or',
        'oplus': 'exclusive or',
        'mid': 'divides',
        'nmid': 'does not divide',
        'xbar': 'sample mean',
        'xhat': 'estimate',
        'sim': 'is distributed as',
        'mu': 'mean',
        'sigma_sym': 'standard deviation',
        'variance': 'variance',
        'prob': 'probability',
        'expect': 'expected value',
        'given': 'given',
        'angle': 'angle',
        'triangle': 'triangle',
        'parallel': 'parallel to',
        'perp': 'perpendicular to',
        'similar': 'similar to',
        'congruent': 'congruent to',
        'rlharp': 'reversible reaction',
        'Delta_sci': 'change in',
        'rho': 'density',
        'lambda_sci': 'wavelength',
        'hbar': 'reduced Planck constant',
        'nabla': 'gradient',
        'fn_arcsin': 'sin inverse',
        'fn_arccos': 'cos inverse',
        'fn_arctan': 'tan inverse',
        'fn_gcd': 'greatest common divisor',
        'fn_lcm': 'lowest common multiple',
        'fn_max': 'larger of',
        'fn_min': 'smaller of',
        'fn_nCr': 'combinations',
        'fn_nPr': 'permutations',
        'fn_logbase': 'log to a base',
        'fn_etox': 'e to the power',
        'fn_mod': 'remainder',
        'fn_dx': 'with respect to x',
        'nless': 'not less than',
        'ngtr': 'not greater than',
        'nleq': 'not less than or equal',
        'ngeq': 'not greater than or equal',
        'nsim': 'not similar to',
        'ncong': 'not congruent to',
        'nequiv': 'not identical to',
        'nparallel': 'not parallel to',
        'nsubseteq': 'not a subset of or equal',
        'nsupset': 'does not contain',
        'nsupseteq': 'does not contain or equal',
        'nexists': 'there is no',
        'nrightarrow': 'does not go to',
        'nimplies': 'does not imply',
        'niff': 'not equivalent to',
        'mp': 'minus or plus',
        'ast': 'star operator',
        'circ': 'composed with',
        'bullet': 'bullet',
        'otimes': 'tensor product',
        'odot': 'circled dot',
        'surd': 'root sign',
        'partial_sym': 'partial',
        'vdots': 'vertical dots',
        'cdots': 'middle dots',
        'ddots': 'diagonal dots',
        'simeq': 'asymptotically equal',
        'doteq': 'approaches the limit',
        'models': 'models',
        'vdash': 'proves',
        'supset': 'contains',
        'supseteq': 'contains or equals',
        'subsetneq': 'strictly a subset of',
        'ni': 'contains the element',
        'varnothing': 'the empty set',
        'aleph': 'aleph',
        'primes': 'prime numbers',
        'uparrow': 'up arrow',
        'downarrow': 'down arrow',
        'longrightarrow': 'long arrow',
        'hookrightarrow': 'injects into',
        'nearrow': 'increasing',
        'searrow': 'decreasing',
        'measuredangle': 'measured angle',
        'square_shape': 'square',
        'diamond': 'diamond',
        'rightangle': 'right angle',
        'propto_sci': 'proportional to',
        'ell': 'length',
        'Re': 'real part',
        'Im': 'imaginary part',
        'mho': 'sample space',
        'binomial': 'binomial distribution',
        'normal': 'normal distribution',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get mergeMenu => 'Merge into another notebook';

  @override
  String get mergeButton => 'Merge';

  @override
  String get mergeTitle => 'Merge notebooks';

  @override
  String get mergeAction => 'Merge';

  @override
  String get mergeInto => 'Into';

  @override
  String get mergeArrange => 'Arrange';

  @override
  String get mergeNewNotebook => 'A new notebook';

  @override
  String get mergeNameHint => 'Name the new notebook';

  @override
  String get mergeAsGroups => 'Each as a group';

  @override
  String get mergeAsGroupsLine =>
      'Each notebook becomes a group, holding its sections.';

  @override
  String get mergeLoose => 'As loose sections';

  @override
  String get mergeLooseLine =>
      'The sections go straight in, after the ones already there.';

  @override
  String get mergeIntoThis => 'Merging into this one';

  @override
  String get mergeWhyImporting => 'Finish importing it from OneNote first';

  @override
  String get mergeWhyReadOnly =>
      'Made by a newer Openote, so it can\'t be changed here';

  @override
  String mergeCounts(int sections, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      sections,
      locale: localeName,
      other: '$sections sections',
      one: '1 section',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String mergeCloud(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$names are in a cloud folder. Their sections will leave them on your other devices too.',
      one:
          '$names is in a cloud folder. Its sections will leave it on your other devices too.',
    );
    return '$_temp0';
  }

  @override
  String mergeToBin(int count, String names, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names then go to the recycle bin, empty, for $days days.',
      one: '$names then goes to the recycle bin, empty, for $days days.',
    );
    return '$_temp0';
  }

  @override
  String mergeWorkingTitle(String name) {
    return 'Merging into $name';
  }

  @override
  String mergeWorkingLine(int done, int total) {
    return 'Section $done of $total';
  }

  @override
  String get mergeWorkingNote =>
      'Cancel stops after this section. What has arrived stays.';

  @override
  String mergeDoneLeft(String names) {
    return 'Stopped partway, so what was left in $names stays where it is.';
  }

  @override
  String mergeDoneProblem(String name) {
    return '$name couldn\'t be moved, so the merge stopped there. It and everything after it stay where they were.';
  }

  @override
  String get mergeCancelledNothing => 'Stopped before anything moved.';

  @override
  String get mergeFailedTitle => 'Nothing was merged';

  @override
  String mergeUnreadable(String notebook, String page) {
    return 'A picture or file in $notebook ▸ $page can\'t be read, so nothing was moved.';
  }

  @override
  String mergeUnreadableHint(String notebook) {
    return 'Open that page to see which one, or untick $notebook and merge the others.';
  }

  @override
  String get mergeOpenPage => 'Open the page';

  @override
  String mergeNoRoom(String size) {
    return 'There isn\'t enough room on this device, so nothing was moved. Merging needs about $size free.';
  }

  @override
  String get mergeCannotMeasure =>
      'Openote couldn\'t check how much room is left on this device, so nothing was moved.';

  @override
  String mergeImportingRefusal(String notebook) {
    return '$notebook is still coming in from OneNote, so nothing was moved.';
  }

  @override
  String mergeReadOnlyRefusal(String notebook) {
    return '$notebook was made by a newer Openote and can\'t be changed here, so nothing was moved.';
  }

  @override
  String get oneNoteImport => 'Import';

  @override
  String get oneNoteSelectAll => 'Select all';

  @override
  String get oneNoteClearAll => 'Clear';

  @override
  String get oneNoteBringAs => 'Import as';

  @override
  String get oneNoteSeparate => 'Separate notebooks';

  @override
  String get oneNoteSeparateLine =>
      'One Openote notebook for each, as they are in OneNote.';

  @override
  String get oneNoteAsOne => 'One notebook';

  @override
  String get oneNoteAsOneLine => 'Each becomes a group in a new notebook.';

  @override
  String oneNoteNotMerged(String name) {
    return '$name didn\'t finish, so nothing was merged. What came in is in separate notebooks for now.';
  }

  @override
  String oneNoteQueueStopped(String name) {
    return '$name didn\'t finish, so the ones after it weren\'t started.';
  }

  @override
  String get oneNoteMergeFailed =>
      'The notebooks came in, but couldn\'t be merged. They are separate notebooks for now.';

  @override
  String importQueueTitle(int index, int total, String name) {
    return 'Notebook $index of $total: $name';
  }

  @override
  String mergeToast(String target) {
    return 'Merged into $target.';
  }

  @override
  String mergeAlreadyMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pictures were already missing before this, and still are.',
      one: 'One picture was already missing before this, and still is.',
    );
    return '$_temp0';
  }

  @override
  String mergeWouldHide(String notebook) {
    return 'Part of $notebook is somewhere the sidebar can\'t show, so nothing was moved.';
  }

  @override
  String get mergeWouldHideAfter =>
      'Part of it would have ended up where the sidebar can\'t show it, so the merge was undone. Nothing has changed.';

  @override
  String mergeChangedCopy(String page, String notebook) {
    return 'An earlier copy of “$page” is in the recycle bin of $notebook, with changes this merge would replace, so nothing was moved.';
  }

  @override
  String mergeChangedCopyHint(String notebook) {
    return 'Open the recycle bin of $notebook and restore that copy or delete it, then merge again.';
  }

  @override
  String navMoveChangedCopy(String name, String notebook) {
    return 'An earlier copy of “$name” in the recycle bin of $notebook has changes, so it wasn’t moved. Restore that copy or delete it there first.';
  }

  @override
  String get nbmOneNote => 'OneNote';

  @override
  String get nbOneNoteFileType => 'OneNote notebook or section';

  @override
  String get nbmRestoreBackup => 'Restore a backup';

  @override
  String get backupPickNotebook => 'Which notebook?';

  @override
  String get backupNone => 'No backups on this device yet.';

  @override
  String backupRestoreTitle(String name) {
    return 'Restore “$name”';
  }

  @override
  String get backupRestoreNote =>
      'It comes back as a new notebook. Nothing else changes.';

  @override
  String get oneNoteSignInNote =>
      'School and work accounts usually need their IT team to allow Openote first.';

  @override
  String get twoVersionsStatus => 'Choose a version';

  @override
  String get twoVersionsTitle => 'Choose what to keep';

  @override
  String get twoVersionsBody =>
      'Two devices changed these boxes at the same time, and the changes can’t be put together. Choose what to keep in each.';

  @override
  String twoVersionsOnPage(String page) {
    return 'On “$page”';
  }

  @override
  String get twoVersionsKeepBoth => 'Keep both';

  @override
  String get twoVersionsKeepBothLine =>
      'The other version is added beside this one as a second box.';

  @override
  String get twoVersionsCurrent => 'This version';

  @override
  String get twoVersionsOther => 'The other version';

  @override
  String get twoVersionsRemoved => 'Deleted in this version.';

  @override
  String get twoVersionsDrawing => 'Drawing';

  @override
  String get twoVersionsBox => 'Box';

  @override
  String get twoVersionsKeep => 'Keep';

  @override
  String get twoVersionsLater => 'Later';

  @override
  String get keptDeletedBox => 'Kept a box deleted on another device';

  @override
  String navBinItemKept(String kind) {
    return '$kind · kept because it changed after it was deleted';
  }

  @override
  String get serverSettingsTip => 'Server settings';

  @override
  String get serverOtherServer => 'Another server';

  @override
  String get serverCodeFrom => 'Which server is the code for?';

  @override
  String get serverProposalsHeading => 'Waiting for another admin';

  @override
  String serverProposalBy(String name) {
    return 'Asked by $name';
  }

  @override
  String get serverProposalAgree => 'Agree';

  @override
  String get serverProposalWithdraw => 'Withdraw';

  @override
  String get serverProposalSent => 'Waiting for another admin to agree.';

  @override
  String get serverHeading => 'Server';

  @override
  String get serverJoinTitle => 'Join with a code or link';

  @override
  String get serverAddress => 'Server address';

  @override
  String get serverCode => 'Join code';

  @override
  String get serverCodeBadLetters =>
      'Codes never use I, L, O, 0 or 1. Check the code again.';

  @override
  String get serverCodeTooLong => 'A code has 7 digits. This one has more.';

  @override
  String serverJoinNamed(String name) {
    return 'Join “$name”';
  }

  @override
  String get serverYourName => 'Your name';

  @override
  String get serverOwnNotebookHint =>
      'Your own notebook? On a device that already has it, choose Add device instead.';

  @override
  String get serverMemberId => 'Member ID';

  @override
  String get serverEmail => 'Email';

  @override
  String serverAskNote(String who, String org) {
    return '$who will be asked to let you in. Notes here are kept on the $org server.';
  }

  @override
  String serverAskNoteAdmin(String org) {
    return 'Someone at $org will be asked to let you in. Notes here are kept on their server.';
  }

  @override
  String serverKeptOn(String org) {
    return 'Notes here are kept on the $org server.';
  }

  @override
  String get serverAsk => 'Ask to join';

  @override
  String get serverJoinButton => 'Join';

  @override
  String serverWaitingFor(String who) {
    return 'Waiting for $who';
  }

  @override
  String get serverWaiting => 'Waiting for an answer';

  @override
  String serverAskedAt(String what, String time) {
    return 'Asked to join “$what” at $time.';
  }

  @override
  String get serverWaitingBody =>
      'You can close this and keep working. Openote will tell you when you’re in, and the notebooks will appear in the sidebar.';

  @override
  String get serverWithdraw => 'Withdraw request';

  @override
  String serverJoined(String name) {
    return 'Joined “$name”';
  }

  @override
  String serverDeclined(String name) {
    return 'Your request to join “$name” was declined.';
  }

  @override
  String serverExpired(String name) {
    return 'Your request to join “$name” ran out. Ask again with the code.';
  }

  @override
  String get serverErrAddress =>
      'That isn’t a server address. Check it and try again.';

  @override
  String get serverErrCode =>
      'A join code is 7 digits. Check it and try again.';

  @override
  String get serverTryAgain => 'Try again';

  @override
  String get serverErrOffline =>
      'Openote couldn’t reach the server. Check the address and your connection.';

  @override
  String get serverErrUnknownCode =>
      'This server doesn’t know that code. Check it with whoever gave it to you.';

  @override
  String get serverErrClosed =>
      'That code can’t be used now. Ask for a new one.';

  @override
  String get serverErrMemberId =>
      'That member ID doesn’t look right. Check it and try again.';

  @override
  String get serverErrTaken =>
      'Someone has already joined with that member ID. Ask your team lead.';

  @override
  String get serverErrAlready =>
      'This device has already joined. Its notebooks are in the sidebar.';

  @override
  String get serverErrNoKeyStore =>
      'This device couldn’t keep the sign-in key safely, so it can’t join.';

  @override
  String get serverErrUpdate => 'Update Openote to join this server.';

  @override
  String get serverErrWrongServer =>
      'This address now belongs to another organisation, so Openote won’t use it.';

  @override
  String get serverErrBusy => 'The server is busy. Try again in a minute.';

  @override
  String get serverErrGeneric =>
      'Something went wrong on the server. Try again.';

  @override
  String serverOn(String org) {
    return 'On “$org”';
  }

  @override
  String get serverCanView => 'Can view';

  @override
  String get serverCanManage => 'Can edit and share';

  @override
  String get shareAlsoManage => 'Can also share, rename and delete';

  @override
  String get serverCanEdit => 'Can edit';

  @override
  String get serverConnecting => 'Connecting';

  @override
  String get serverNotConnected =>
      'Not connected. Changes are kept here and sent later.';

  @override
  String get serverUpdate => 'Update Openote to keep syncing';

  @override
  String serverNotSending(String why) {
    return 'Not sending. $why';
  }

  @override
  String get serverWhyTakenOver =>
      'Another copy of Openote is using this device’s place on the server.';

  @override
  String get serverWhyMovedHere =>
      'This notebook moved here from a cloud folder. This device can read it here, and its earlier edits stay in that folder.';

  @override
  String get serverWhyOtherId => 'This device has changed since it joined.';

  @override
  String get serverWhyFull =>
      'The storage limit on the server is reached. Changes are kept here.';

  @override
  String serverFileHeld(String page) {
    return 'A file on “$page” is too big for the space on the server. It stays on this device, and everything else syncs.';
  }

  @override
  String get serverWhyNoAccess =>
      'You no longer have access to this notebook. What is on this device stays here.';

  @override
  String get serverWhyMoved =>
      'The server has moved. Join again with a new code.';

  @override
  String get serverWhyNoKey =>
      'The sign-in key is missing from this device. Join again with a code.';

  @override
  String get readOnlyViewOnly =>
      'You can view this notebook but not change it.';

  @override
  String get readOnlyOther => 'This notebook can’t be changed right now.';

  @override
  String get serverMoveButton => 'Move to my server';

  @override
  String serverMoveTitle(String name) {
    return 'Move “$name” to your server?';
  }

  @override
  String serverMoveBody(String org) {
    return 'It will sync through “$org”. It stays on this device too, and nothing is deleted.';
  }

  @override
  String serverMoveLeaves(String folder) {
    return 'On this device it stops syncing through $folder. Anyone else who uses it there, including your other devices, will need access shared again. The copy in $folder is left as it is.';
  }

  @override
  String get serverMoveConfirm => 'Move';

  @override
  String serverMoved(String name) {
    return 'Moved “$name” to your server';
  }

  @override
  String get serverMoveFailed =>
      'The notebook wasn’t moved, and nothing changed on this device.';

  @override
  String get shareButton => 'Share';

  @override
  String shareTitle(String name) {
    return 'Share “$name”';
  }

  @override
  String get shareAskEach => 'You let each person in';

  @override
  String get shareMakeCode => 'Make code';

  @override
  String get shareNewCode => 'New code';

  @override
  String get shareLetInWithoutAsking => 'Let people in without asking';

  @override
  String get shareNewCodeTip => 'Makes a new code. The old one stops working';

  @override
  String shareCopyLinkText(String name, String link, String code) {
    return 'Join “$name” in Openote: $link Or type the code $code.';
  }

  @override
  String get shareCopied => 'Copied the code and the server address';

  @override
  String get shareLinkCopied => 'Copied the link';

  @override
  String get shareWaiting => 'Waiting';

  @override
  String shareAskedView(String time) {
    return 'Asked to view · $time';
  }

  @override
  String shareAskedEdit(String time) {
    return 'Asked to edit · $time';
  }

  @override
  String get shareLetIn => 'Let in';

  @override
  String get shareDecline => 'Decline';

  @override
  String joinAskTitle(String name, String notebook) {
    return '$name asked to join “$notebook”';
  }

  @override
  String joinAskLetInDone(String name) {
    return 'Let $name in';
  }

  @override
  String get joinAskFailed =>
      'Couldn’t reach the server. Try again, or answer in Share.';

  @override
  String get joinAskNotNow => 'Not now';

  @override
  String get sharePeople => 'People';

  @override
  String get shareOwner => 'Owner';

  @override
  String get shareRemove => 'Remove';

  @override
  String get shareAskFirstTitle => 'Ask before letting people in?';

  @override
  String shareAskFirstBody(String name) {
    return 'Anyone with the code gets in without asking, so $name could join again with it. If you ask first, the code changes and you let each person in.';
  }

  @override
  String get shareAskFirst => 'Ask me first';

  @override
  String get shareStop => 'Stop sharing';

  @override
  String shareStopTitle(String name) {
    return 'Stop sharing “$name”?';
  }

  @override
  String get shareStopBody =>
      'Everyone but you loses it now, and both codes stop working. What is on their devices stays there.';

  @override
  String serverShareAskNote(String who) {
    return '$who will be asked to let you in. The notebook is kept on their server.';
  }

  @override
  String get serverShareKeptOn => 'The notebook is kept on its owner’s server.';

  @override
  String get serverSetupTitle => 'Set up a server';

  @override
  String get serverSetupBody =>
      'Type the address of your new server and the setup code it gave you.';

  @override
  String get serverSetupCode => 'Setup code';

  @override
  String get serverSetupAbout => 'About your server';

  @override
  String get serverKindPersonal => 'Personal';

  @override
  String get serverKindPersonalHint =>
      'Your own notebooks on all your devices, and the people you share them with';

  @override
  String get serverKindOrganisation => 'Organisation';

  @override
  String get serverKindOrganisationHint =>
      'Teams, and the people in them. A school, a business, a club';

  @override
  String get serverSetupAutoUpdate => 'Update the server automatically';

  @override
  String get serverSetupName => 'Server name';

  @override
  String get serverSetupNameHelp => 'What people see when they join';

  @override
  String get serverRecoveryTitle => 'Your recovery code';

  @override
  String get serverRecoveryBody =>
      'If you lose every device, this code is the only way back in. Keep it somewhere safe, away from this device.';

  @override
  String get serverRecoverySaved => 'I’ve saved it';

  @override
  String get serverSetupFinish => 'Set up';

  @override
  String serverSetupDone(String name) {
    return '“$name” is ready';
  }

  @override
  String get serverErrSetupCode =>
      'That setup code isn’t right. Check it and try again.';

  @override
  String get serverErrAlreadySetUp =>
      'This server is already set up. Join it with a code instead.';

  @override
  String get settingsServers => 'Servers';

  @override
  String get settingsServersHint => 'The servers this device has joined';

  @override
  String serversJoinedAs(String name) {
    return 'Joined as $name';
  }

  @override
  String get serversAddDevice => 'Add device';

  @override
  String get serversForget => 'Forget';

  @override
  String serversForgetTitle(String name) {
    return 'Forget “$name” on this device?';
  }

  @override
  String get serversForgetBody =>
      'This device signs out of it. Its notebooks stay on this device as ordinary notebooks, and nothing is deleted. To sync them again, join with a new code.';

  @override
  String serversForgotten(String name) {
    return 'Forgot “$name”. Its notebooks are still here.';
  }

  @override
  String get serversForgetOld => 'Forget the old server';

  @override
  String get addDeviceBody =>
      'On the new device, choose Add notebook, then Join with a code or link, and type this. It becomes you, with everything you can do now, admin included. The notebooks you made come with it.';

  @override
  String get addDeviceExpiry => 'Works once, for 15 minutes.';

  @override
  String addDeviceReplaces(String device) {
    return 'You’re at your device limit, so “$device” will be signed out when the new one joins.';
  }

  @override
  String serverConnectedTo(String org) {
    return 'Connected to “$org”';
  }

  @override
  String serverSyncsWhenOpen(String org) {
    return 'Syncs with “$org” when open';
  }

  @override
  String get serverReadyOrg => 'This device has joined it as its first admin.';

  @override
  String get serverReadyOpen => 'Open notebooks';

  @override
  String get serverWhereBody =>
      'A server keeps your notebooks up to date on all your devices as you write, and lets you share them with other people. You set it up once.';

  @override
  String get serverWhereCloudflareHint => 'You need a Cloudflare account';

  @override
  String get serverWhereOwn => 'A server I already have';

  @override
  String get serverWhereOwnHint => 'You have its address and setup code';

  @override
  String get serverWhereNote =>
      'Whoever runs the server can read what is stored on it, as with any shared drive.';

  @override
  String get cfConnectTitle => 'Connect your Cloudflare account';

  @override
  String get cfKey => 'API token';

  @override
  String cfKeyWorks(String name) {
    return 'Works with the account “$name”';
  }

  @override
  String get cfAccount => 'Account';

  @override
  String get cfFree =>
      'Cloudflare’s plan and limits apply to this server. On the free plan, going over a daily limit pauses it until the next day.';

  @override
  String get cfWorkingTitle => 'Setting up your server';

  @override
  String get cfStepName => 'Made sure the name is free';

  @override
  String cfStepUpload(String version) {
    return 'Uploaded Openote Server $version';
  }

  @override
  String get cfStepAddress => 'Turned on its web address';

  @override
  String get cfStepReady => 'The server answers';

  @override
  String get cfWorkingNote => 'About a minute.';

  @override
  String get cfTryAgain => 'Try again';

  @override
  String get cfErrNoAccount =>
      'This Cloudflare sign-in can’t reach an account. Sign out and sign in with another.';

  @override
  String get cfErrNotReady =>
      'The server didn’t answer in time. Try again in a minute.';

  @override
  String get cfErrOffline =>
      'Openote couldn’t reach Cloudflare. Check your connection and try again.';

  @override
  String get cfErrRefused =>
      'Cloudflare refused that step. Try again, or check the account in Cloudflare.';

  @override
  String get teamMaterial => 'Team material';

  @override
  String get teamMyWork => 'My work';

  @override
  String get teamShared => 'Shared';

  @override
  String get teamMembers => 'Members';

  @override
  String get teamGroups => 'Groups';

  @override
  String get teamFind => 'Find';

  @override
  String teamWaitingFor(String name) {
    return 'Waiting for $name';
  }

  @override
  String get teamWaiting => 'Waiting to join';

  @override
  String get teamEnded => 'Ended. You can still read it.';

  @override
  String get teamViewOnly =>
      'You can view this. Only a team lead can change it.';

  @override
  String get teamMenu => 'Team menu';

  @override
  String get teamFoldAll => 'Fold all';

  @override
  String get teamPrevMember => 'Previous member, same page';

  @override
  String get teamNextMember => 'Next member, same page';

  @override
  String teamMemberOf(int n, int total) {
    return '$n of $total';
  }

  @override
  String get serversEmptyTitle => 'No servers yet';

  @override
  String get serversEmptyBody =>
      'A server keeps your notebooks in sync on all your devices and lets you share them. Set up your own, or join one with a code.';

  @override
  String get serversConnected => 'Connected';

  @override
  String get serversWhenOpen => 'Syncs when one of its notebooks is open';

  @override
  String get serverReadyJoined => 'This device has joined it.';

  @override
  String get serverReadyMoveTitle => 'Add a notebook';

  @override
  String get serverReadyMoveBody =>
      'Open a notebook’s details and choose Move to my server.';

  @override
  String get serverReadyDeviceTitle => 'Add another device';

  @override
  String get serverReadyDeviceBody =>
      'The other device gets a code that works once. No approval is needed.';

  @override
  String get serverUpdatesButton => 'Updates';

  @override
  String get serverUpdatesTitle => 'Server updates';

  @override
  String serverUpdatesVersion(String version) {
    return 'This server runs version $version.';
  }

  @override
  String get serverUpdatesUpToDate => 'It’s up to date.';

  @override
  String serverUpdatesReady(String version) {
    return 'Version $version is ready to install.';
  }

  @override
  String serverUpdatesReleased(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days ago',
      one: 'yesterday',
      zero: 'today',
    );
    return 'Released $date ($_temp0)';
  }

  @override
  String get serverBackupsHeading => 'Backups';

  @override
  String get serverBackupsTitle => 'Server backups';

  @override
  String serverBackupNightly(String time) {
    return 'Every night at $time';
  }

  @override
  String serverBackupKept(int keep) {
    String _temp0 = intl.Intl.pluralLogic(
      keep,
      locale: localeName,
      other: 'Keeps the last $keep nights',
      one: 'Keeps the last night',
    );
    return '$_temp0';
  }

  @override
  String serverBackupWorked(String when, String size) {
    return 'Last backup worked: $when, $size';
  }

  @override
  String serverBackupFailed(String when) {
    return 'The last backup didn’t finish ($when)';
  }

  @override
  String get serverBackupNone => 'No backup has run yet';

  @override
  String get serverBackupNow => 'Back up now';

  @override
  String get serverBackupKeyTitle => 'Save your backup key';

  @override
  String get serverBackupKeyBody =>
      'Backups are locked with this key, so a copied backup folder is unreadable on its own. You will need it to restore. Openote can’t show it again.';

  @override
  String get serverBackupKeyWarn =>
      'Keep it somewhere other than this server. Without it, backups can’t be restored.';

  @override
  String get serverBackupKeySaved => 'I have saved the key';

  @override
  String get serverBackupKeyRow => 'Backup key';

  @override
  String serverBackupKeySet(String date) {
    return 'Made on $date. Needed to restore';
  }

  @override
  String get serverBackupKeyNone => 'Backups aren’t locked yet';

  @override
  String get serverBackupKeyMake => 'Make a key';

  @override
  String get serverBackupKeyNew => 'Make a new key';

  @override
  String get serverArchiveHeading => 'Archive';

  @override
  String get serverArchiveBody =>
      'One locked file with everything on this server, for setting up a new one. Save one now and then, before you need it.';

  @override
  String get serverArchiveSave => 'Save an archive';

  @override
  String get serverArchiveSaving =>
      'Saving the archive. Keep this window open.';

  @override
  String get serverArchiveSaved => 'Archive saved';

  @override
  String get serverArchiveKeyTitle => 'Save your archive key';

  @override
  String get serverArchiveKeyBody =>
      'The archive is locked with this key. Anyone with the file and this key can read everything in it, and without the key nobody can. Openote can’t show it again.';

  @override
  String get serverArchiveKeyWarn =>
      'Keep it apart from the archive file. Without it the archive can’t be opened.';

  @override
  String get serverRestoreRow => 'Have an archive from another server?';

  @override
  String get serverRestoreRowBody =>
      'Bring everyone and everything onto this server instead of starting empty.';

  @override
  String get serverRestoreButton => 'Restore';

  @override
  String get serverRestoreTitle => 'Restore from an archive';

  @override
  String get serverRestoreBody =>
      'This server is new and empty, so nothing here is replaced. Choose the archive file and type the key that was shown when it was saved.';

  @override
  String get serverRestoreCheckPeople =>
      'People and devices you removed after this archive was saved may have access again. Check People.';

  @override
  String get serverRestoreChoose => 'Choose archive';

  @override
  String get serverRestoreKey => 'Archive key';

  @override
  String get serverRestoreWorking => 'Restoring. Keep this window open.';

  @override
  String serverRestoreDone(String name) {
    return '$name is back. People sign in again on the devices they already use. If this server has a new address, an admin signs in first with their recovery code, then everyone joins again with a new code.';
  }

  @override
  String get serverArchiveErrKey => 'That key does not open this archive.';

  @override
  String get serverArchiveErrDamaged =>
      'This archive is damaged, or from a newer Openote. Update this server and try again.';

  @override
  String get serverArchiveErrShort =>
      'This archive ends too soon. Choose the whole file.';

  @override
  String get serverBackupRestoreTitle => 'Restore a backup';

  @override
  String get serverBackupRestoreBody =>
      'This replaces everything on this server with the backup you choose: people, notebooks and files. Anything changed since then is gone from the server, and devices send their own copies again. What is here now is kept aside on the server’s disk, not deleted.';

  @override
  String get serverBackupRestoreKey => 'Backup key';

  @override
  String serverBackupRestoreType(String name) {
    return 'Type $name to confirm';
  }

  @override
  String get serverBackupRestoreStarted =>
      'Restoring. The server restarts in a moment, then sign in again if asked.';

  @override
  String get serverBackupRestoreManual =>
      'The backup is ready. Restart the server to finish restoring.';

  @override
  String get serverBackupRestoreErrName =>
      'That backup can’t be used. Choose another.';

  @override
  String get serverBackupRestoreErrKey =>
      'That backup key does not open this backup.';

  @override
  String get serverBackupRunning => 'Backing up now…';

  @override
  String get serverBackupOpening =>
      'Opening a backup to restore. The server restarts when it is ready…';

  @override
  String get serverBackupRestoreFailed =>
      'The last restore didn’t work. Nothing on the server changed.';

  @override
  String get serverBackupBad => 'damaged';

  @override
  String get serverBackupLocked => 'locked';

  @override
  String get serverBackupCheckedTip =>
      'Opened and checked after it was made. Your backup key isn’t tested here.';

  @override
  String get serverBackupChecked => 'Opened and checked';

  @override
  String get serverBackupCheckFailed =>
      'Opened after it was made, and found a problem. Back up again now.';

  @override
  String get serversChangeAddress => 'Change address';

  @override
  String get serverAddressBody =>
      'Use this when the server has moved. Openote checks that the new address holds this same organisation before it sends anything there. Anything not yet sent stays on this device and is sent once it’s connected.';

  @override
  String get serverAddressField => 'New address';

  @override
  String get serverAddressRun => 'Change';

  @override
  String get serverAddressDone => 'Now using the new address';

  @override
  String get serverErrNoServerKey =>
      'This device hasn’t yet learned this server’s key, so it can’t tell that the new address is the same server. Join again with a new code instead.';

  @override
  String get serverErrUnknownDevice =>
      'The server at that address doesn’t know this device. Join again with a new code.';

  @override
  String get serverRollbackHeading => 'Go back in time';

  @override
  String serverRollbackBody(int days) {
    return 'Cloudflare keeps this server’s history for $days days. You can put everything back as it was at an earlier time.';
  }

  @override
  String serverRollbackLast(String when, String who) {
    return 'Last put back to $when, asked by $who.';
  }

  @override
  String serverRollbackKept(String until) {
    return 'How it was before is kept until $until. Only the setup code from the hosting account and the recovery code can bring it back, not anyone signed in here.';
  }

  @override
  String get serverRollbackButton => 'Go back';

  @override
  String get serverRollbackTitle => 'Go back to an earlier time';

  @override
  String get serverRollbackWarn =>
      'Everything on this server, people, devices, notebooks and settings, is put back as it was at the time you choose. Anything written since is taken off the server, and devices send their own copies again. How it is now is kept aside for 30 days, out of reach of everyone signed in.';

  @override
  String get serverRollbackDay => 'Day';

  @override
  String serverRollbackAt(String when) {
    return 'Back to $when';
  }

  @override
  String get serverRollbackTime => 'Time';

  @override
  String get serverRollbackStarted =>
      'Going back. The server picks itself up again in a moment; sign in again if asked.';

  @override
  String get serverRollbackErr => 'That time can’t be used. Choose another.';

  @override
  String get serverArchiveAutoBody =>
      'Or keep a copy in a folder on this device, about once a day while Openote is open.';

  @override
  String get serverArchiveAutoTip =>
      'If Google Drive, OneDrive or SharePoint syncs the folder, the copies are kept off this device too';

  @override
  String serverArchiveAutoOn(String folder) {
    return 'Saving a copy about once a day to $folder.';
  }

  @override
  String serverArchiveAutoLast(String when) {
    return 'Last copy $when.';
  }

  @override
  String get serverArchiveAutoNone => 'No copy saved yet.';

  @override
  String get serverArchiveAutoProblem =>
      'The last try did not work. Check that the folder is still there and the server can be reached.';

  @override
  String get serverArchiveAutoStart => 'Keep copies in a folder';

  @override
  String get serverArchiveAutoStop => 'Stop';

  @override
  String get serverArchiveAutoKeyBody =>
      'Every copy saved in the folder is locked with this key. Keep it somewhere safe that is not this device: a copy cannot be opened without it. This device keeps it too, only so each new copy can be made.';

  @override
  String get serverOffsiteBody =>
      'Or have the server send a copy to another place each day.';

  @override
  String get serverOffsiteHow =>
      'Every copy is locked. To restore one, choose all its numbered pages when setting up a new server.';

  @override
  String get serverOffsiteS3Hint => 'Amazon S3, Cloudflare R2, Backblaze B2';

  @override
  String get serverOffsiteDavHint => 'Nextcloud and others';

  @override
  String get serverOffsiteButton => 'Copy to another place';

  @override
  String get serverOffsiteKindS3 => 'S3-compatible';

  @override
  String get serverOffsiteKindDav => 'WebDAV';

  @override
  String get serverOffsiteAddress => 'Address';

  @override
  String get serverOffsiteBucket => 'Bucket';

  @override
  String get serverOffsiteRegion => 'Region (optional)';

  @override
  String get serverOffsiteFolder => 'Folder (optional)';

  @override
  String get serverOffsiteUser => 'Access key or user name';

  @override
  String get serverOffsiteSecret => 'Secret key or password';

  @override
  String get serverOffsiteSave => 'Save and test';

  @override
  String serverOffsiteWhere(String where) {
    return 'Copying to $where.';
  }

  @override
  String serverOffsiteFailed(String when) {
    return 'The copy on $when did not work. It tries again later.';
  }

  @override
  String get serverOffsiteRunning => 'Copying now.';

  @override
  String get serverOffsiteNone => 'Nothing copied yet.';

  @override
  String get serverOffsiteNow => 'Copy now';

  @override
  String get serverOffsiteKeyBody =>
      'Every copy the server saves is locked with this key. Keep it somewhere safe that is not this server: without it, no copy can be opened. The server keeps it too, only to lock each copy.';

  @override
  String get serverOffsiteErrUrl =>
      'That address can’t be used. It must start with https and not be on a private network.';

  @override
  String get serverOffsiteErrReach =>
      'That did not work. Check the address and the sign-in.';

  @override
  String get serverOffsiteErrField => 'Check the details and try again.';

  @override
  String serverUpdatesInstalling(String version) {
    return 'Installing version $version. Notebooks reconnect by themselves when it’s done.';
  }

  @override
  String serverUpdatesFailed(String version) {
    return 'The last update didn’t install, so the server stayed on version $version. You can try again.';
  }

  @override
  String get serverUpdatesSetUpAgain =>
      'This server was set up before servers could update themselves. Use Set up a server once more with the same Cloudflare account. Its notebooks and people stay.';

  @override
  String get serverUpdatesCannot =>
      'This server can’t update itself where it runs. Update it there instead.';

  @override
  String serverUpdatesInstallTitle(String version) {
    return 'Update the server to $version?';
  }

  @override
  String get serverUpdatesInstallBody =>
      'The server makes a backup, then restarts on the new version. Everyone’s notebooks pause and then reconnect. If the new version doesn’t start, the server goes back to this one by itself.';

  @override
  String get serverUpdatesAutoOffTitle => 'Stop updating automatically?';

  @override
  String get serverUpdatesAutoOffBody =>
      'You’ll install each update yourself from here, security fixes too.';

  @override
  String get serverUpdatesAutoOff => 'Turn off';

  @override
  String get serverPage => 'Server page';

  @override
  String get serverPageTip => 'Open the server’s own web page in your browser';

  @override
  String get serverOpenTip => 'See its notebooks and settings';

  @override
  String get serverNotebooksToJoin => 'Notebooks you can join';

  @override
  String get serverNoNotebooks => 'None yet.';

  @override
  String get serverRailAdmins => 'For admins';

  @override
  String get serverPageAccount => 'Account';

  @override
  String get serverSearchNotebooks => 'Search notebooks';

  @override
  String get serverSearchNone => 'No notebooks match.';

  @override
  String get serverAddMenu => 'Add';

  @override
  String get serverAdvancedLead => 'Settings most servers never change.';

  @override
  String get serverDevicesMaxTitle => 'Devices each person may use';

  @override
  String get serverNewTeam => 'New team';

  @override
  String get serverTeamNameHint => 'Team name';

  @override
  String serverTeamMade(String name) {
    return 'Made “$name”';
  }

  @override
  String get serverTeamJoinCodeHint => 'People use it to ask to join';

  @override
  String get serverNewCollection => 'New collection';

  @override
  String get serverCollectionNameHint => 'Collection name';

  @override
  String get serverMoveTo => 'Move to';

  @override
  String get serverNoCollection => 'No collection';

  @override
  String get serverCollectionDelete => 'Delete collection';

  @override
  String get shareFoundBy => 'Found by';

  @override
  String get shareFoundByAll => 'Everyone';

  @override
  String get serverOnThisDevice => 'On this device';

  @override
  String get serverAddToDevice => 'Add to this device';

  @override
  String get serverJoinNow => 'Join';

  @override
  String get serverOthersMayAdd => 'Let others add their own notebooks';

  @override
  String get serverOthersMayAddHint =>
      'People you share a notebook with can keep their own notebooks here too.';

  @override
  String serverAddedToDevice(String title) {
    return '“$title” is on this device now';
  }

  @override
  String get shareFindHeading => 'Who can find it';

  @override
  String get sharePrivate => 'Private';

  @override
  String get sharePrivateHint => 'Only people with a code can join';

  @override
  String get shareDiscoverable => 'Discoverable';

  @override
  String get shareDiscoverableHint =>
      'Everyone on this server can see it and join';

  @override
  String get serverSetupUpdatedTitle => 'Your server is updated';

  @override
  String serverSetupUpdatedBody(String version) {
    return 'It now runs version $version. Its notebooks, people and sign-ins stay as they were.';
  }

  @override
  String get serverSetupUpdatedJoin =>
      'To use it on this device, join it with a code.';

  @override
  String nbdRemoveServerBody(String server) {
    return 'It stays on “$server” and on your other devices. Add it here again from Servers.';
  }

  @override
  String nbdRefuseUnsentServer(String server) {
    return 'Your latest changes aren’t on “$server” yet, so the notebook wasn’t removed. Try again when you’re online.';
  }

  @override
  String get serverRoleAdmin => 'Admin';

  @override
  String get serverRoleLead => 'Team lead';

  @override
  String get serverRoleMember => 'Member';

  @override
  String get serverRoleOwner => 'Owner';

  @override
  String get serverRoleGuest => 'Shared with you';

  @override
  String get serverYourDevices => 'Your devices';

  @override
  String get serverThisDevice => 'This device';

  @override
  String serverLastSeen(String date) {
    return 'Last used $date';
  }

  @override
  String get serverSignOut => 'Sign out';

  @override
  String get serverSignOutBody =>
      'It stops syncing with this server until it joins again with a code. Nothing on the server is deleted.';

  @override
  String serverDevicesUsed(int used, int max) {
    return '$used of $max devices in use';
  }

  @override
  String serverDevicesEach(int count) {
    return '$count per person';
  }

  @override
  String get serverDevicesMaxTip =>
      'How many devices each person can use. Lowering it signs nobody out.';

  @override
  String get serverAskedStaff => 'Asked to join as staff';

  @override
  String get serverAskedTeam => 'Asked to join a team';

  @override
  String get serverStaffCode => 'Join code for staff';

  @override
  String get serverStaffCodeHint =>
      'People who join with this code wait for you to let them in';

  @override
  String get serverStaffNoCode => 'No code yet';

  @override
  String serverStaffCopyText(String address, String code) {
    return 'Join my Openote server as staff: open Openote, choose Add notebook, then Join with a code or link, and type $address and $code.';
  }

  @override
  String serverMakeAdminTitle(String name) {
    return 'Make $name an admin?';
  }

  @override
  String get serverMakeAdminBody =>
      'Admins can let people in, change their roles, and change and update the whole server.';

  @override
  String serverUnmakeAdminTitle(String name) {
    return 'Make $name no longer an admin?';
  }

  @override
  String get serverUnmakeAdminBody =>
      'They can no longer let people in or change the server. Their notebooks stay theirs.';

  @override
  String get serverChangeRole => 'Change';

  @override
  String get serverSuspend => 'Suspend';

  @override
  String get serverResume => 'Resume';

  @override
  String get serverSuspended => 'Suspended';

  @override
  String serverSuspendTitle(String name) {
    return 'Suspend $name?';
  }

  @override
  String get serverSuspendBody =>
      'They can’t sign in or sync until you resume them. Nothing of theirs is deleted.';

  @override
  String get serverYouOwn => 'You own it';

  @override
  String get serverYouManage => 'You manage it';

  @override
  String get shareFindersCan => 'People who find it';

  @override
  String get shareOpenAll => 'Anyone with a code, or who finds it, gets in';

  @override
  String get shareOpenTip => 'Turning this on or off changes the codes too';

  @override
  String get serverSetUpAgain => 'Set up again';

  @override
  String get serverSetUpAgainTip =>
      'Puts this app’s server in place with the same Cloudflare account. Notebooks and people stay.';

  @override
  String get cfErrNewer =>
      'This server already runs a newer version than this app carries, so nothing was changed. Update Openote, then try again.';

  @override
  String get serverSignInGoogle => 'Sign in with Google';

  @override
  String get serverSignInMicrosoft => 'Sign in with Microsoft';

  @override
  String get serverSignInTitle => 'Signing in';

  @override
  String get serverSignInBody =>
      'Finish signing in in your browser. Then come back to Openote.';

  @override
  String get serverSignInAgain => 'Open the browser again';

  @override
  String get serverSignInOffered =>
      'This server also lets you sign in with an account.';

  @override
  String get serverErrSignInRequired =>
      'This server asks you to sign in with Google or Microsoft first.';

  @override
  String get serverSignInWrongDomain =>
      'That account is not one this server accepts.';

  @override
  String get serverSignInNoAccount =>
      'This server does not know that account. Ask an admin to let you in.';

  @override
  String get serverSignInNotVerified =>
      'That account’s email address has not been verified.';

  @override
  String get serverSignInTaken =>
      'That account is already linked to someone else here.';

  @override
  String get serverSignInCancelled => 'Signing in was cancelled.';

  @override
  String get serverSignInExpired => 'Signing in took too long. Try again.';

  @override
  String get serverSignInProviderError =>
      'Google or Microsoft did not answer properly. Try again.';

  @override
  String get serverSignInButton => 'Account sign-in';

  @override
  String get serverSignInButtonTip =>
      'Sign in on new devices with Google or Microsoft';

  @override
  String get serverSignInSettingsTitle => 'Sign in with Google or Microsoft';

  @override
  String get serverSignInSettingsBody =>
      'On a new device, people sign in with their account instead of typing a code. Each device still has its own key.';

  @override
  String get serverSignInNotSetUp => 'Not set up. An admin can turn it on.';

  @override
  String get serverSignInMine => 'Your account';

  @override
  String serverSignInLinked(String email) {
    return 'Linked: $email';
  }

  @override
  String get serverSignInNotLinked =>
      'Not linked yet. Link it to sign in on other devices with it.';

  @override
  String get serverSignInLink => 'Link my account';

  @override
  String get serverSignInUnlink => 'Unlink';

  @override
  String get serverSignInTenant => 'Microsoft directory';

  @override
  String get serverSignInTenantHelp =>
      'The directory ID or domain of your organisation';

  @override
  String get serverSignInClientId => 'Client ID';

  @override
  String get serverSignInSecret => 'Client secret';

  @override
  String get serverSignInSecretSaved => 'Saved. Leave empty to keep it.';

  @override
  String get serverSignInDomains => 'Email domains that may sign in';

  @override
  String get serverSignInDomainsHelp =>
      'Separate with commas, for example example.org. Anyone with one of these can sign in and gets an account.';

  @override
  String get serverSignInRequire => 'New people must sign in this way';

  @override
  String get serverSignInRequireHint =>
      'A code alone no longer lets a new person in.';

  @override
  String get serverSignInRedirect =>
      'Register this address with Google or Microsoft';

  @override
  String get serverSignInSave => 'Save';

  @override
  String get serverSignInTurnOff => 'Turn off';

  @override
  String get serverSignInTurnOffBody =>
      'People will no longer be able to sign in on new devices with Google or Microsoft. Accounts already linked stay linked.';

  @override
  String get serverSignInCustomOffBody =>
      'Everyone stays signed in on the devices they use now. On a new device they need a code from an admin.';

  @override
  String get hintCapitalsText =>
      'Openote adds capitals at the start of sentences.';

  @override
  String get hintTurnOff => 'Turn off';

  @override
  String get serverShareSpace => 'Space for each person';

  @override
  String get serverShareSpaceTip =>
      'How much space each person you share with can use. Lowering it deletes nothing.';

  @override
  String serverSpaceEach(int gb) {
    return '$gb GB';
  }

  @override
  String get serverErrNeedsApproval =>
      'This waits for an established admin to agree. They have been asked.';

  @override
  String get serverApprovalsHeading => 'Big changes waiting';

  @override
  String get serverApprovalNotebookDelete => 'Delete a notebook';

  @override
  String get serverApprovalSpaceArchive => 'Archive a team';

  @override
  String get serverApprovalBackupRestore => 'Restore a backup';

  @override
  String get serverApprovalBackupKey => 'Change the backup key';

  @override
  String get serverApprovalServerExport => 'Save a copy of the whole server';

  @override
  String get serverApprovalServerUpdate => 'Update the server';

  @override
  String get serverApprovalUpdatesSettings => 'Change automatic updates';

  @override
  String get serverApprovalSigninConfig =>
      'Change who can sign in with Google or Microsoft';

  @override
  String get serverApprovalSigninOff => 'Turn off Google or Microsoft sign-in';

  @override
  String get serverApprovalLimits => 'Lower a limit';

  @override
  String get serverApprovalOther => 'A big change';

  @override
  String get serverApprovalAgreeTrust => 'Agree and trust';

  @override
  String serverApprovalAgreeTrustTip(String name) {
    return 'Agree, and stop asking about $name from now on';
  }

  @override
  String serverNewAdminUntil(String date) {
    return 'New admin until $date. Big changes wait for another admin.';
  }

  @override
  String get serverTrust => 'Trust';

  @override
  String get serverTrustTip => 'Stops the asking for this admin';

  @override
  String get serverActivityButton => 'Activity';

  @override
  String get serverActivityTitle => 'Activity';

  @override
  String serverActivityIntact(String n) {
    return 'The log is complete. Checked up to entry $n.';
  }

  @override
  String get serverActivityCut =>
      'The log is shorter or different from when this device last saw it. Tell the other admins.';

  @override
  String get serverActivityChanged =>
      'An entry in the log was changed. Tell the other admins.';

  @override
  String get serverActivitySignature =>
      'The log is not signed by this server’s own key. Tell the other admins.';

  @override
  String get serverActivitySave => 'Save a copy of the log';

  @override
  String get serverActivitySaved => 'Saved.';

  @override
  String get serverActivityEmpty => 'Nothing yet.';

  @override
  String get serverActivityChecking => 'Checking the log';

  @override
  String serverActNotebookCreate(String who, String name) {
    return '$who created the notebook $name';
  }

  @override
  String serverActNotebookDelete(String who, String name) {
    return '$who deleted the notebook $name';
  }

  @override
  String serverActRole(String who) {
    return '$who changed someone’s role';
  }

  @override
  String serverActSuspend(String who) {
    return '$who suspended someone';
  }

  @override
  String serverActResume(String who) {
    return '$who let someone back in';
  }

  @override
  String serverActJoin(String who) {
    return '$who let someone in';
  }

  @override
  String serverActCode(String who) {
    return '$who made a code';
  }

  @override
  String serverActDevice(String who) {
    return '$who signed a device out';
  }

  @override
  String serverActUpdate(String who) {
    return '$who updated the server';
  }

  @override
  String serverActBackup(String who) {
    return '$who backed up the server';
  }

  @override
  String serverActRestore(String who) {
    return '$who restored a backup';
  }

  @override
  String serverActBackupKey(String who) {
    return '$who changed the backup key';
  }

  @override
  String serverActExport(String who) {
    return '$who saved a copy of the whole server';
  }

  @override
  String serverActSignin(String who) {
    return '$who changed Google or Microsoft sign-in';
  }

  @override
  String serverActRequest(String who, String what) {
    return '$who asked: $what';
  }

  @override
  String serverActAgreed(String who) {
    return '$who agreed to a request';
  }

  @override
  String serverActDeclined(String who) {
    return '$who declined a request';
  }

  @override
  String serverActTrust(String who) {
    return '$who trusted an admin';
  }

  @override
  String serverActSettings(String who) {
    return '$who changed a setting';
  }

  @override
  String serverActSignedOutAll(String who) {
    return '$who signed everyone out';
  }

  @override
  String serverActOther(String who) {
    return '$who changed something on this server';
  }

  @override
  String get serverActServer => 'The server';

  @override
  String cfErrTaken(String name) {
    return 'This account already has something called “$name” that isn’t an Openote server. Openote won’t change it. Choose another name.';
  }

  @override
  String get cfErrNameBad =>
      'Use letters, numbers and hyphens only. It can’t start or end with a hyphen.';

  @override
  String cfAddressIs(String address) {
    return 'Its address will be $address';
  }

  @override
  String get cfDifferentToken => 'Use a different token';

  @override
  String get serverMoveChoose => 'Choose which server to put it on.';

  @override
  String get cfSignIn => 'Sign in with Cloudflare';

  @override
  String get cfSignInBody =>
      'Sign in to Cloudflare in your browser. Openote sets the server up. It stays signed in on this device to update the server later. You can sign out any time.';

  @override
  String cfSignInSaid(String said) {
    return 'Cloudflare said: $said';
  }

  @override
  String get signInPageOpen => 'Open Openote';

  @override
  String addrNameTakenTry(String name, String suggestion) {
    return '“$name” is already used in this account. Nothing was changed. Try $suggestion.';
  }

  @override
  String get addrTakenNoneFree =>
      'Every nearby address is already used in this account. Try a different name.';

  @override
  String get cfErrNotFoundHere =>
      'That server isn’t in this Cloudflare account. Sign in to the account it was set up in.';

  @override
  String get cfErrNoRightsSignIn =>
      'Your Cloudflare sign-in doesn’t include a permission Openote needs. Sign out and sign in again. Nothing was changed.';

  @override
  String get cfErrSignInEnded =>
      'Your Cloudflare sign-in ran out. Sign in again.';

  @override
  String get cfStepCheckSignIn => 'Checked the sign-in and the account';

  @override
  String get serverUpdatesSignIn =>
      'To update this server, sign in to Cloudflare. Nothing is kept on the server or on this device.';

  @override
  String get serverUpdateSignInButton => 'Update with Cloudflare';

  @override
  String get cfTokenForgotten =>
      'Openote no longer keeps a Cloudflare token. The one saved on this device was removed. You can also delete it in Cloudflare under My Profile and API Tokens.';

  @override
  String get navIconAndColour => 'Icon and colour';

  @override
  String get navAddDivider => 'Add divider';

  @override
  String get navDivider => 'Divider';

  @override
  String get navAddLabel => 'Add label';

  @override
  String get settingsSidebarIcons => 'Sidebar icons';

  @override
  String get iconOwn => 'Usual icon';

  @override
  String get iconEmoji => 'Emoji';

  @override
  String get iconNoColour => 'No colour';

  @override
  String get iconBook => 'Book';

  @override
  String get iconSchool => 'School';

  @override
  String get iconScience => 'Science';

  @override
  String get iconBiology => 'Biology';

  @override
  String get iconMaths => 'Maths';

  @override
  String get iconFunction => 'Sum';

  @override
  String get iconCode => 'Code';

  @override
  String get iconGlobe => 'Globe';

  @override
  String get iconLaw => 'Law';

  @override
  String get iconArt => 'Art';

  @override
  String get iconMusic => 'Music';

  @override
  String get iconFilm => 'Film';

  @override
  String get iconSport => 'Sport';

  @override
  String get iconFood => 'Food';

  @override
  String get iconTravel => 'Travel';

  @override
  String get iconWork => 'Work';

  @override
  String get iconHome => 'Home';

  @override
  String get iconMoney => 'Money';

  @override
  String get iconHeart => 'Heart';

  @override
  String get iconNature => 'Nature';

  @override
  String get iconIdea => 'Idea';

  @override
  String get iconStar => 'Star';

  @override
  String get serverWhereDockerHint => 'On a device you own';

  @override
  String get dkTitle => 'Docker';

  @override
  String get dkMissing =>
      'Docker runs the server. Install it and open it. This screen carries on by itself.';

  @override
  String get dkLooking => 'Looking for Docker.';

  @override
  String get dkStarting =>
      'Openote is opening Docker. The first start can take a minute.';

  @override
  String get dkLookingLine => 'Looking for Docker';

  @override
  String get dkFoundLine => 'Docker found';

  @override
  String get dkRunningLine => 'Docker running';

  @override
  String get dkGet => 'Get Docker';

  @override
  String get dkPickAddress => 'Pick an address';

  @override
  String get dkAddressName => 'Name';

  @override
  String get dkAddressZone => 'Web address';

  @override
  String get dkNoZones =>
      'This account has no web address yet. Add one to Cloudflare, then paste the token again.';

  @override
  String get dkStepDocker => 'Docker running';

  @override
  String get dkStepDownload => 'Server downloaded';

  @override
  String get dkStepServer => 'Server started';

  @override
  String get dkStepTunnel => 'Address made';

  @override
  String get dkStepReady => 'Tested from outside';

  @override
  String get dkErrPull =>
      'Docker couldn’t download the server. Check this device is online.';

  @override
  String dkErrTaken(String name) {
    return '$name is already used by something else. Nothing was changed.';
  }

  @override
  String get dkErrNotReady =>
      'The server didn’t answer from outside. Try again in a minute.';

  @override
  String get dkErrFiles => 'Openote couldn’t save the server on this device.';

  @override
  String get dkErrOff => 'Docker stopped. Open it and try again.';

  @override
  String get dkErrRun => 'Docker couldn’t start the server.';

  @override
  String get dkChangeAddress => 'Change address';

  @override
  String get dkDeviceOn => 'Others can only reach it while this device is on.';

  @override
  String get dkErrNoRights =>
      'Your Cloudflare sign-in can’t make the address. Sign out, then sign in again.';

  @override
  String get insertFlowchart => 'Flowchart';

  @override
  String get flowShape => 'Shape';

  @override
  String get flowStart => 'Start or end';

  @override
  String get flowStep => 'Step';

  @override
  String get flowDecision => 'Decision';

  @override
  String get flowInput => 'Input or output';

  @override
  String get flowDocument => 'Document';

  @override
  String get flowData => 'Stored data';

  @override
  String get flowSub => 'Another flowchart';

  @override
  String get flowJump => 'Jump';

  @override
  String get flowRoute => 'Path';

  @override
  String get flowRouteElbow => 'Corners';

  @override
  String get flowRouteStraight => 'Straight';

  @override
  String get flowRouteCurve => 'Curve';

  @override
  String get flowHeads => 'Arrowheads';

  @override
  String get flowHeadsEnd => 'At the end';

  @override
  String get flowHeadsBoth => 'Both ends';

  @override
  String get flowHeadsNone => 'No arrowheads';

  @override
  String get flowLine => 'Line';

  @override
  String get flowLineSolid => 'Solid';

  @override
  String get flowLineDashed => 'Dashed';

  @override
  String get flowColourNone => 'No colour';

  @override
  String flowAdd(String keys) {
    return 'Next shape ($keys)';
  }

  @override
  String a11yFlowShape(String shape, String text) {
    return '$shape: $text';
  }

  @override
  String a11yFlowArrow(String from, String to) {
    return 'Arrow from $from to $to';
  }

  @override
  String get a11yFlowNothing => 'nothing';

  @override
  String get kmFlowNext => 'Add the next shape that way';

  @override
  String get flowYes => 'Yes';

  @override
  String get flowNo => 'No';

  @override
  String get serverUnblockJoin => 'Unblock joining';

  @override
  String get serverUnblockJoinTip =>
      'Lets people who typed a wrong code too many times try again';

  @override
  String get serverUnblockedJoin => 'Joining unblocked';

  @override
  String get serverFinishTitle => 'Finish a server';

  @override
  String get serverRecoveryFile => 'Openote recovery code';

  @override
  String get serverCodeMistyped =>
      'There’s a typing mistake in this code. Check each digit.';

  @override
  String serverErrGuesses(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'Too many wrong codes were tried. Joining with a code works again in $_temp0.';
  }

  @override
  String serverBlockTitle(String server) {
    return 'Joining was blocked on $server';
  }

  @override
  String serverBlockRecoveryTitle(String server) {
    return 'Someone tried to take over $server';
  }

  @override
  String serverBlockNetwork(int tries, String network) {
    return '$tries wrong join codes came from $network.';
  }

  @override
  String serverBlockHere(int tries, String network) {
    return '$tries wrong join codes came from your own network, $network.';
  }

  @override
  String serverBlockAll(int tries) {
    return '$tries wrong join codes came from several networks.';
  }

  @override
  String serverBlockRecovery(int tries, String network) {
    return '$tries wrong recovery codes came from $network.';
  }

  @override
  String serverBlockUntil(String when, String time) {
    return 'Blocked $when. Ends $time';
  }

  @override
  String serverBlockOver(String when) {
    return 'Blocked $when. Over now.';
  }

  @override
  String serverBlockOpen(String names) {
    return 'These let people in without asking, so check who joined: $names';
  }

  @override
  String get serverBlockSafe => 'Nobody can join without being let in.';

  @override
  String get serverActBlocked =>
      'Joining was blocked after too many wrong codes';

  @override
  String get serverActBlockedRecovery =>
      'Recovery was blocked after too many wrong codes';

  @override
  String serverActUnblocked(String who) {
    return '$who unblocked joining';
  }

  @override
  String serverErrGuessesDevice(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return 'Too many wrong codes were tried on this device. It can use a code again in $_temp0.';
  }

  @override
  String serverBlockDeviceTitle(String server) {
    return 'A device was blocked on $server';
  }

  @override
  String serverBlockDevice(
      int tries, String device, String network, String person) {
    return '$tries wrong join codes came from $device at $network, signed in as $person.';
  }

  @override
  String serverBlockDeviceUnknown(int tries, String network) {
    return '$tries wrong join codes came from one device at $network. It is not signed in here.';
  }

  @override
  String get serverUnblockDevice => 'Unblock device';

  @override
  String get serverUnblockDeviceTip => 'Lets this device use a code again';

  @override
  String get serverUnblockedDevice => 'Device unblocked';

  @override
  String get serverActBlockedDevice =>
      'A device was blocked after too many wrong codes';

  @override
  String serverActUnblockedDevice(String who) {
    return '$who unblocked a device';
  }

  @override
  String serverActMail(String who) {
    return '$who changed the email alerts';
  }

  @override
  String get serverApprovalMailConfig => 'Change the email alerts';

  @override
  String get serverApprovalMailOff => 'Turn off the email alerts';

  @override
  String get serverMailButton => 'Email alerts';

  @override
  String get serverMailTip => 'Get an email when someone attacks this server';

  @override
  String get serverMailBody =>
      'The server emails you from your own mailbox when it blocks wrong codes, when the recovery code is used, and when someone becomes an admin.';

  @override
  String get serverMailAddress => 'Send from';

  @override
  String get serverMailServer => 'Mail server';

  @override
  String get serverMailUser => 'User name';

  @override
  String get serverMailPassword => 'Password';

  @override
  String get serverMailPasswordHint =>
      'Use an app password from your email account';

  @override
  String get serverMailPasswordKept => 'Leave empty to keep it';

  @override
  String get serverMailTo => 'Send to';

  @override
  String serverMailSent(String to) {
    return 'Test email sent to $to';
  }

  @override
  String serverMailLast(String when) {
    return 'Last email: $when';
  }

  @override
  String serverMailFailed(String when) {
    return 'The email on $when could not be sent. It is tried again.';
  }

  @override
  String get serverMailOff => 'Turn off';

  @override
  String get serverMailErrRefused => 'The mail server refused that password.';

  @override
  String get serverMailErrReach => 'The mail server could not be reached.';

  @override
  String get serverMailErrInsecure =>
      'That mail server has no secure connection, so the password was not sent.';

  @override
  String get serverMailErrTo =>
      'The mail server refused an address in Send to.';

  @override
  String get serverMailErrPort =>
      'Use port 465, 587 or 2525 for the mail server.';

  @override
  String get serverMailErrOld =>
      'Update the server first. This version cannot send emails.';

  @override
  String get insertDiagram => 'Diagram';

  @override
  String get diagramSearch => 'Search diagrams';

  @override
  String get diagramNoMatch => 'No matching diagrams.';

  @override
  String get diagramGroupShapes => 'Shapes and arrows';

  @override
  String get diagramGroupComputing => 'Computing';

  @override
  String get diagramGroupScience => 'Science and maths';

  @override
  String get diagramMindMap => 'Mind map';

  @override
  String get diagramMindMapWords => 'brainstorm, ideas, spider diagram, topic';

  @override
  String get diagramOrgChart => 'Org chart';

  @override
  String get diagramOrgChartWords => 'organisation, hierarchy, team, tree';

  @override
  String get diagramDecisionTree => 'Decision tree';

  @override
  String get diagramDecisionTreeWords =>
      'choices, options, probability, branches';

  @override
  String get diagramConceptMap => 'Concept map';

  @override
  String get diagramConceptMapWords => 'ideas, relationships, links';

  @override
  String get diagramFamilyTree => 'Family tree';

  @override
  String get diagramFamilyTreeWords =>
      'genealogy, ancestors, pedigree, parents';

  @override
  String get diagramCycle => 'Cycle';

  @override
  String get diagramCycleWords => 'circle, loop, ring, water cycle';

  @override
  String get diagramDatabase => 'Database';

  @override
  String get diagramDatabaseWords =>
      'ER diagram, ERD, entity relationship, SQL, tables, schema';

  @override
  String get diagramClasses => 'Classes';

  @override
  String get diagramClassesWords => 'UML, class diagram, object, inheritance';

  @override
  String get diagramState => 'States';

  @override
  String get diagramStateWords =>
      'state machine, state diagram, UML, automaton';

  @override
  String get diagramNetwork => 'Network';

  @override
  String get diagramNetworkWords => 'server, router, internet, topology';

  @override
  String get diagramFoodWeb => 'Food web';

  @override
  String get diagramFoodWebWords => 'food chain, ecosystem, biology, animals';

  @override
  String get diagramFlowchartWords =>
      'steps, algorithm, process, flow, program';

  @override
  String get flowEllipse => 'Oval';

  @override
  String get flowEntity => 'List with a heading';

  @override
  String get flowHeadsMany => 'One to many';

  @override
  String get flowTidy => 'Tidy';

  @override
  String get flowStepThrough => 'Step through';

  @override
  String get flowWalkAgain => 'Start again';

  @override
  String get diagramGroupCharts => 'Charts';

  @override
  String get chartBar => 'Bar';

  @override
  String get chartBarWords => 'bar chart, column chart, bar graph, compare';

  @override
  String get chartLine => 'Line';

  @override
  String get chartLineWords => 'line chart, line graph, trend, over time';

  @override
  String get chartPie => 'Pie';

  @override
  String get chartPieWords => 'pie chart, share, percent, slices';

  @override
  String get chartScatter => 'Scatter';

  @override
  String get chartScatterWords =>
      'scatter plot, dots, correlation, best fit, xy';

  @override
  String get chartStacked => 'Stacked';

  @override
  String get chartStackedWords => 'stacked bar, parts, total';

  @override
  String get chartArea => 'Area';

  @override
  String get chartAreaWords => 'area chart, filled line, over time';

  @override
  String get chartHistogram => 'Histogram';

  @override
  String get chartHistogramWords => 'frequency, distribution, bins, statistics';

  @override
  String get chartBox => 'Box plot';

  @override
  String get chartBoxWords =>
      'box and whisker, median, quartiles, outliers, statistics';

  @override
  String get chartRadar => 'Radar';

  @override
  String get chartRadarWords => 'spider chart, web, skills, compare';

  @override
  String get chartHeatmap => 'Heat map';

  @override
  String get chartHeatmapWords => 'grid, matrix, intensity, shading';

  @override
  String get chartTreemap => 'Treemap';

  @override
  String get chartTreemapWords => 'tiles, blocks, share, budget';

  @override
  String get chartSankey => 'Flow';

  @override
  String get chartSankeyWords => 'sankey, energy, money, from and to';

  @override
  String get chartPyramid => 'Pyramid';

  @override
  String get chartPyramidWords => 'triangle, levels, layers, ecology';

  @override
  String get chartFunnel => 'Funnel';

  @override
  String get chartFunnelWords => 'stages, conversion, sales, drop off';

  @override
  String chartSeries(String n) {
    return 'Series $n';
  }

  @override
  String get chartKind => 'Kind of chart';

  @override
  String get chartNumbers => 'Numbers';

  @override
  String get chartTitle => 'Title';

  @override
  String get chartGoToTable => 'Go to table';

  @override
  String get chartUnlink => 'Separate from table';

  @override
  String get chartNothing => 'No numbers yet';

  @override
  String a11yChart(String kind, String data) {
    return '$kind chart: $data';
  }

  @override
  String get flowWords => 'Text';

  @override
  String get flowFrame => 'Frame';

  @override
  String get diagramNotRead => 'Something in this Mermaid text cannot be read.';

  @override
  String get serverOffsiteKindGoogle => 'Google Drive';

  @override
  String get serverOffsiteKindOneDrive => 'OneDrive';

  @override
  String get serverOffsiteDriveHint =>
      'The server reaches only the copies it puts there';

  @override
  String get serverOffsiteSignIn => 'Sign in';

  @override
  String get serverOffsiteSignInAgain => 'Sign in again';

  @override
  String serverOffsiteCodeHow(String site) {
    return 'Enter this code at $site, on any device.';
  }

  @override
  String get serverOffsiteOpenPage => 'Open page';

  @override
  String get serverOffsiteWaiting => 'Waiting for the sign-in…';

  @override
  String get serverOffsiteErrDeclined =>
      'The sign-in was not finished. Try again.';

  @override
  String get serverOffsiteErrFull =>
      'No room left there for a copy. Free some space, then copy again.';

  @override
  String get serverOffsiteErrSignIn =>
      'The server is no longer signed in there. Nothing is being copied.';

  @override
  String get serverOffsiteTrying =>
      'The copy was interrupted. It carries on by itself.';

  @override
  String get serverRollbackRunning =>
      'Going back now. This can take a few minutes.';

  @override
  String get serverRollbackBack =>
      'People and devices removed since then can get in again. Check them afterwards.';

  @override
  String serverActRollback(String who) {
    return '$who put the server back to an earlier time';
  }

  @override
  String get serverActRollbackFailed =>
      'Going back to an earlier time did not work';

  @override
  String get serverActRollbackKept =>
      'Access ended since that time was kept off';

  @override
  String get serverErrNoAdminThen =>
      'Nobody who was an admin at that time can sign in now. Use the recovery code instead.';

  @override
  String get serverErrPutAside =>
      'That time is from before the last restore, so it can’t be used now. Undo the last going back first, or use the restore command on the server.';

  @override
  String serverActOffsite(String who) {
    return '$who changed where the server is copied to';
  }

  @override
  String get serverActOffsiteFailed => 'A copy to another place did not work';

  @override
  String get serverApprovalOffsiteOff => 'Stop copying to another place';

  @override
  String get flowLineThick => 'Thick';

  @override
  String get flowLineDotted => 'Dotted';

  @override
  String get flowHeadsOne => 'One to one';

  @override
  String get kmFlowLook => 'Change its shape, line or colour';

  @override
  String get kmFlowGo => 'Go to the next shape or arrow';

  @override
  String get kmFlowWords => 'Go into its words';

  @override
  String get kmFlowBack => 'Take away a new shape that is empty';

  @override
  String get kmFlowJoin => 'Join it to a shape already there';

  @override
  String get flowMakeCards => 'Make flashcards';

  @override
  String get flowNoCards => 'Remove flashcards';

  @override
  String get diagramGroupPlans => 'Plans';

  @override
  String get diagramGroupComparing => 'Comparing';

  @override
  String get diagramProcess => 'Process';

  @override
  String get diagramProcessWords =>
      'swimlanes, lanes, who does what, business, BPMN';

  @override
  String get diagramTimeline => 'Timeline';

  @override
  String get diagramTimelineWords => 'history, events, dates, order, years';

  @override
  String get chartGantt => 'Gantt';

  @override
  String get chartGanttWords => 'project plan, schedule, tasks, deadlines';

  @override
  String get diagramCriticalPath => 'Critical path';

  @override
  String get diagramCriticalPathWords =>
      'CPM, PERT, project network, dependencies, longest path';

  @override
  String get diagramJourney => 'Journey';

  @override
  String get diagramJourneyWords =>
      'customer journey, user journey, experience, mood, feelings';

  @override
  String get diagramVenn => 'Venn';

  @override
  String get diagramVennWords =>
      'sets, overlap, circles, in common, union, intersection';

  @override
  String get diagramQuadrant => 'Quadrant';

  @override
  String get diagramQuadrantWords =>
      'matrix, urgent important, priorities, effort impact, two by two';

  @override
  String get diagramSwot => 'SWOT';

  @override
  String get diagramSwotWords =>
      'strengths, weaknesses, opportunities, threats, analysis';

  @override
  String get swotStrengths => 'Strengths';

  @override
  String get swotWeaknesses => 'Weaknesses';

  @override
  String get swotOpportunities => 'Opportunities';

  @override
  String get swotThreats => 'Threats';

  @override
  String get diagramFishbone => 'Fishbone';

  @override
  String get diagramFishboneWords =>
      'Ishikawa, cause and effect, root cause, problem';

  @override
  String get diagramSequence => 'Sequence';

  @override
  String get diagramSequenceWords => 'UML, messages, lifeline, protocol, calls';

  @override
  String get diagramSystem => 'System';

  @override
  String get diagramSystemWords =>
      'architecture, C4, components, services, cloud';

  @override
  String get diagramLogicGates => 'Logic gates';

  @override
  String get diagramLogicGatesWords =>
      'AND, OR, NOT, digital, boolean, electronics';

  @override
  String get diagramGit => 'Git';

  @override
  String get diagramGitWords => 'branches, commits, merge, version control';

  @override
  String get diagramCircuit => 'Circuit';

  @override
  String get diagramCircuitWords =>
      'electricity, resistor, battery, lamp, switch, physics';

  @override
  String get diagramForces => 'Forces';

  @override
  String get diagramForcesWords =>
      'free body, physics, gravity, friction, vectors';

  @override
  String get diagramRays => 'Rays';

  @override
  String get diagramRaysWords => 'light, lens, optics, focus, image, physics';

  @override
  String get diagramEnergyLevels => 'Energy levels';

  @override
  String get diagramEnergyLevelsWords =>
      'electrons, atom, photon, emission, spectrum, chemistry';

  @override
  String get diagramPedigree => 'Pedigree';

  @override
  String get diagramPedigreeWords =>
      'genetics, inheritance, trait, biology, generations';

  @override
  String get diagramPunnett => 'Punnett';

  @override
  String get diagramPunnettWords =>
      'square, genetics, alleles, cross, dominant, recessive, biology';

  @override
  String get diagramNumberLine => 'Number line';

  @override
  String get diagramNumberLineWords => 'maths, inequality, interval, integers';

  @override
  String get flowRun => 'Run';

  @override
  String get flowRunOn => 'Run to the end';

  @override
  String get flowCodeToPage => 'Add to page';

  @override
  String flowNoValue(String name) {
    return '$name has no value yet';
  }

  @override
  String get flowCantWork => 'This can’t be worked out';

  @override
  String flowStillGoing(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Still going after $countString steps';
  }

  @override
  String get serverCodeOpenFile => 'Open a saved file';

  @override
  String get serverCodeFileNone => 'There’s no code in that file.';

  @override
  String get serverBackupKeyFile => 'Openote backup key';

  @override
  String get deviceBrowser => 'A browser';

  @override
  String get barPenThinner => 'Thinner';

  @override
  String get barPenThicker => 'Thicker';

  @override
  String addDeviceAccount(String signIn) {
    return 'Or, once your account is linked, choose $signIn there instead of typing the code.';
  }

  @override
  String get deviceMineOther => 'Your other device';

  @override
  String viewerAskTitle(String what) {
    return 'Ask to view “$what”';
  }

  @override
  String get viewerYourName => 'Your name';

  @override
  String viewerAsk(String owner) {
    return 'Ask $owner';
  }

  @override
  String get viewerAskOwner => 'the owner';

  @override
  String viewerWaitingTitle(String owner) {
    return 'Waiting for $owner';
  }

  @override
  String get viewerWaitingBody =>
      'The owner has been told. This page opens the notebook by itself once you are let in.';

  @override
  String get viewerDeclined => 'You were not let in.';

  @override
  String get viewerClosed =>
      'This link does not open on the web. Ask the owner, or open it in Openote.';

  @override
  String get viewerOffline =>
      'Could not reach the server. Check your connection and try again.';

  @override
  String get viewerTryAgain => 'Try again';

  @override
  String get shareWebTitle => 'Also open in a web browser';

  @override
  String get shareWebOn =>
      'People you let in can read it in a browser. They cannot change it.';

  @override
  String get shareWebOff => 'Off. Only the Openote app opens it.';

  @override
  String get viewerRemember => 'Remember this browser';

  @override
  String get viewerRememberHint => 'Leave this off on a shared computer.';

  @override
  String get viewerNothing =>
      'Nothing has been opened to the web for you yet. Ask the owner.';

  @override
  String get viewerSignInTitle => 'Sign in to read your notebooks';

  @override
  String get serverDevicesSelfAdd => 'Let people add their own devices';

  @override
  String get serverDevicesSelfAddHint =>
      'Off, only an admin can sign a person in on a new device.';

  @override
  String get serverTogetherTitle => 'How do members work together?';

  @override
  String get serverApart => 'Separately';

  @override
  String get serverApartHint =>
      'Members see their own work. Team leads see everyone’s';

  @override
  String get serverTogether => 'Together';

  @override
  String get serverTogetherHint =>
      'Members see each other’s work and can share links';

  @override
  String get addrErrBad =>
      'Use letters, numbers and hyphens, with a dot between parts. Up to four parts.';

  @override
  String get addrDeepTunnel =>
      'Cloudflare’s free certificate covers one part before the domain, such as notes.example.com. More parts need a paid certificate from Cloudflare. Use one part, or set up that certificate first.';

  @override
  String get addrNoDomains =>
      'To use your own domain, make the token again with Open Cloudflare, so it can see your domains.';

  @override
  String addrTakenTry(String address) {
    return 'That address is already used by something in this account. Nothing was changed. Try $address.';
  }

  @override
  String get addDeviceHow =>
      'On the new device, choose Add notebook, then Join with a code or link, and type this.';

  @override
  String get addDeviceOnlyYours =>
      'Only for a device of yours. Never read it out or send it to anyone.';

  @override
  String get addDeviceWaiting => 'Waiting for the device';

  @override
  String get addDeviceGone =>
      'That code has stopped working. It ran out, or was typed wrong three times.';

  @override
  String get addDeviceIsYours => 'Is this your device?';

  @override
  String addDeviceActs(String server) {
    return 'It will act as you on “$server”.';
  }

  @override
  String addDeviceActsAdmin(String server) {
    return 'It will act as you on “$server”, admin included.';
  }

  @override
  String get addDeviceAsked =>
      'Did someone ask you for the code? Choose Not mine.';

  @override
  String get addDeviceMine => 'It’s mine';

  @override
  String get addDeviceNotMine => 'Not mine';

  @override
  String addDeviceDone(String device) {
    return '“$device” is yours';
  }

  @override
  String addDeviceDoneBody(String server) {
    return 'Your notebooks on “$server” are on their way to it.';
  }

  @override
  String get addDeviceOthers => 'Add it to your other servers';

  @override
  String get addDeviceOffered => 'Joins when Openote is open there';

  @override
  String joinAreYou(String name) {
    return 'Are you $name?';
  }

  @override
  String joinPersonsDevice(String name) {
    return '$name’s device';
  }

  @override
  String joinActsAs(String name, String server) {
    return 'This device will act as $name on “$server”, with all of $name’s notebooks there.';
  }

  @override
  String get joinSomeoneElses =>
      'Want someone else’s notebook? Ask them to share it instead.';

  @override
  String joinIAm(String name) {
    return 'I’m $name';
  }

  @override
  String joinWaitTitle(String device) {
    return 'Waiting for “$device”';
  }

  @override
  String joinWaitBody(String device) {
    return 'Choose It’s mine on “$device”.';
  }

  @override
  String joinNotYours(String device) {
    return '“$device” didn’t say yes. Get a new code there and try again.';
  }

  @override
  String get serverErrWrongCode =>
      'That code didn’t work. Check it on your other device and try again.';

  @override
  String get serverErrSignedIn =>
      'This device is already on that server as someone else.';

  @override
  String get serverErrDevicesOff =>
      'Adding devices is off on this server. Ask an admin.';

  @override
  String get serverCodeShort =>
      'One more to go. If your code looks like ABCD-EFGH, type the dash too.';

  @override
  String get yourDevicesHint => 'Add one, or remove one you no longer use';

  @override
  String yourDevicesAddedBy(String device) {
    return 'added by $device';
  }

  @override
  String get yourDevicesEmpty =>
      'Your devices share notebooks through a server. Set one up or join one, then add your other devices here.';

  @override
  String get yourDevicesAlso => 'Also on your other devices';

  @override
  String yourDevicesOn(String devices) {
    return 'On $devices';
  }

  @override
  String yourDevicesAllow(String devices) {
    return 'Open Openote on $devices and choose Allow';
  }

  @override
  String get yourDevicesJoining => 'Joining';

  @override
  String get yourDevicesRefused => 'Your other device chose Not now';

  @override
  String get yourDevicesNotThere => 'Your other device isn’t on it any more';

  @override
  String get yourDevicesOff => 'Adding devices is off there. Ask an admin';

  @override
  String get yourDevicesSignedOut =>
      'This device was signed out. Add it again with a code first';

  @override
  String get yourDevicesFailed => 'Couldn’t join it';

  @override
  String yourDevicesElse(String name) {
    return 'This device is on it as $name, not as you on your other device';
  }

  @override
  String get yourDevicesRemove => 'Remove device';

  @override
  String yourDevicesAddTo(String server) {
    return 'Add to “$server”';
  }

  @override
  String yourDevicesSignOut(String server) {
    return 'Sign out of “$server”';
  }

  @override
  String yourDevicesSignOutTitle(String device, String server) {
    return 'Sign “$device” out of “$server”?';
  }

  @override
  String yourDevicesMenu(String device) {
    return 'More for “$device”';
  }

  @override
  String yourDevicesRemoveTitle(String device) {
    return 'Remove “$device”?';
  }

  @override
  String yourDevicesRemoveBody(String servers) {
    return 'It’s signed out of $servers, and can’t join anything else as you.';
  }

  @override
  String get yourDevicesRemoveNotes =>
      'Notes already on it stay on it. If it was stolen, change the passwords you used on it.';

  @override
  String yourDevicesRemoveAlso(String device) {
    return 'Also remove “$device”, which it added';
  }

  @override
  String yourDevicesRemoved(String device) {
    return '“$device” is removed';
  }

  @override
  String get yourDevicesOut => 'Signed out';

  @override
  String get yourDevicesAway => 'Couldn’t be reached. Openote keeps trying';

  @override
  String get yourDevicesNotHere =>
      'This device isn’t on it. Ask its admin to sign the other one out';

  @override
  String get yourDevicesHide => 'Hide from my other devices';

  @override
  String get yourDevicesHideHint =>
      'On, they aren’t told that you’re on this server.';

  @override
  String ownAskTitle(String device, String server) {
    return 'Let “$device” join “$server”?';
  }

  @override
  String ownAskBody(String name) {
    return 'Your device. It joins as you, $name.';
  }

  @override
  String ownAskReplaces(String device) {
    return 'You’re at your device limit there, so “$device” will be signed out. Choose Allow again if that’s fine.';
  }

  @override
  String ownAskAway(String servers) {
    return 'Openote has to check with $servers first, and can’t reach it. Try again later.';
  }

  @override
  String get ownAllow => 'Allow';

  @override
  String ownOfferTitle(String devices, String server) {
    return '$devices is also on “$server”';
  }

  @override
  String get ownOfferBody => 'Join it on this device too?';

  @override
  String ownAddedTitle(String device) {
    return '“$device” was added to your devices';
  }

  @override
  String get ownAddedBody => 'If that wasn’t you, choose Not mine.';

  @override
  String ownJoinedTitle(String server) {
    return 'This device joined “$server”';
  }

  @override
  String deviceLineYours(String a, String b) {
    return '“$a” and “$b” are both yours';
  }

  @override
  String deviceLineAsking(String a, String b) {
    return '“$a” and “$b”, not yet both yours';
  }

  @override
  String get yourDevice => 'Your device';

  @override
  String get handoutSectionName => 'Handouts';

  @override
  String get navMenuHandOut => 'Hand out';

  @override
  String get handoutTitle => 'Hand out this page';

  @override
  String get handoutWho => 'Who gets a copy';

  @override
  String get handoutEveryone => 'Everyone in the team';

  @override
  String get handoutChosen => 'Chosen members';

  @override
  String get handoutHandIn => 'Members can hand it in';

  @override
  String get handoutLock => 'Lock a copy once it is handed in';

  @override
  String get handoutDone =>
      'Handed out. Each member\'s device collects its own copy.';

  @override
  String get navMenuHandIn => 'Hand in';

  @override
  String get handoutsHeading => 'Hand-outs';

  @override
  String get handoutStateWaiting => 'Waiting for their device';

  @override
  String get handoutStateNotStarted => 'Not started';

  @override
  String get handoutStateWorking => 'Working';

  @override
  String get handoutStateHandedIn => 'Handed in';

  @override
  String get handoutStateChanged => 'Changed since handed in';

  @override
  String get handoutStateReturned => 'Returned';

  @override
  String get handoutReturn => 'Return';

  @override
  String get handoutUpdateCopies => 'Update copies';

  @override
  String get handoutStop => 'Stop handing out';

  @override
  String get handoutUpdateNote =>
      'Only members who have not started get the new version.';

  @override
  String handoutProgress(int done, int total) {
    return '$done of $total handed in';
  }

  @override
  String get serverSignInOrgs => 'Organisations that join by signing in';

  @override
  String get serverSignInOrgsHelp =>
      'People from these organisations join as members as soon as they sign in with Microsoft.';

  @override
  String get serverSignInOrgsAdd => 'Add my organisation';

  @override
  String get viewerOpenApp => 'Open in Openote';

  @override
  String get viewerGetApp => 'Download Openote';

  @override
  String get serverNoViewer =>
      'This server cannot show notebooks in a web browser yet.';

  @override
  String get serverAddViewer => 'Add web viewer';

  @override
  String get serverAddViewerTip =>
      'Puts the web viewer on this server with the same Cloudflare account. Notebooks and people stay.';

  @override
  String get handoutReview => 'Review';

  @override
  String get handoutAfterHandIn => 'done after handing in';

  @override
  String get handoutNotOnDevice => 'This copy is not on this device yet.';

  @override
  String get handoutNothingLater =>
      'Nothing has been added or changed since it was handed in.';

  @override
  String get handoutAdded => 'Added';

  @override
  String get handoutEdited => 'Changed';

  @override
  String get handoutShowOnPage => 'Show on the page';

  @override
  String serverWaitingStrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people are waiting to join',
      one: '1 person is waiting to join',
    );
    return '$_temp0';
  }

  @override
  String get serverWaitingOpen => 'See who';

  @override
  String get handoutLateMark => 'After hand-in';

  @override
  String get handoutEditedLate => 'Edited after hand-in';

  @override
  String get handoutWasLabel => 'Handed in';

  @override
  String get handoutNowLabel => 'Now';

  @override
  String get handoutNowGone => 'Not on the page now';

  @override
  String get serverSignInOrganisation => 'Sign in with your organisation';

  @override
  String get serverSignInCustomTitle => 'Your organisation’s own sign-in';

  @override
  String get serverSignInCustomHint =>
      'For Okta, Keycloak, a university and others';

  @override
  String get serverSignInCustomHelp =>
      'For Okta, Keycloak, a university or any other OpenID Connect sign-in. Whoever looks after it registers Openote there as a public client with PKCE and the redirect address http://localhost (any port). People at the domains below join as members as soon as they sign in.';

  @override
  String get serverSignInIssuer => 'Sign-in address';

  @override
  String get serverSignInCustomClient => 'Client ID registered for Openote';

  @override
  String get serverSignInCustomDomains => 'Email domains that may join';

  @override
  String get shareCopyCode => 'Copy code';

  @override
  String get shareCopyLink => 'Copy link';

  @override
  String get shareCopyInvite => 'Copy invitation';

  @override
  String get shareCodeCopied => 'Copied the code';

  @override
  String get shareInviteCopied => 'Copied the invitation';

  @override
  String get shareWebOnOpen =>
      'Anyone with the link can read it in a browser. They cannot change it.';

  @override
  String get partBox => 'Box';

  @override
  String get partRounded => 'Rounded box';

  @override
  String get partCircle => 'Circle';

  @override
  String get partDiamond => 'Diamond';

  @override
  String get partCell => 'Cell';

  @override
  String get partBattery => 'Battery';

  @override
  String get partAc => 'AC supply';

  @override
  String get partSwitchOpen => 'Open switch';

  @override
  String get partSwitchClosed => 'Closed switch';

  @override
  String get partResistor => 'Resistor';

  @override
  String get partResistorZigzag => 'Resistor (zigzag)';

  @override
  String get partVariableResistor => 'Variable resistor';

  @override
  String get partThermistor => 'Thermistor';

  @override
  String get partLdr => 'Light-dependent resistor';

  @override
  String get partLamp => 'Lamp';

  @override
  String get partDiode => 'Diode';

  @override
  String get partLed => 'LED';

  @override
  String get partCapacitor => 'Capacitor';

  @override
  String get partInductor => 'Inductor';

  @override
  String get partFuse => 'Fuse';

  @override
  String get partMotor => 'Motor';

  @override
  String get partAmmeter => 'Ammeter';

  @override
  String get partVoltmeter => 'Voltmeter';

  @override
  String get partGround => 'Earth';

  @override
  String get partJunction => 'Junction';

  @override
  String get partAnd => 'AND';

  @override
  String get partOr => 'OR';

  @override
  String get partNot => 'NOT';

  @override
  String get partNand => 'NAND';

  @override
  String get partNor => 'NOR';

  @override
  String get partXor => 'XOR';

  @override
  String get partXnor => 'XNOR';

  @override
  String get partConvexLens => 'Convex lens';

  @override
  String get partConcaveLens => 'Concave lens';

  @override
  String get partConcaveMirror => 'Concave mirror';

  @override
  String get partConvexMirror => 'Convex mirror';

  @override
  String get partPlaneMirror => 'Flat mirror';

  @override
  String get partMale => 'Male';

  @override
  String get partMaleCarrier => 'Male, carrier';

  @override
  String get partMaleHas => 'Male, affected';

  @override
  String get partFemale => 'Female';

  @override
  String get partFemaleCarrier => 'Female, carrier';

  @override
  String get partFemaleHas => 'Female, affected';

  @override
  String get partPointIn => 'Included';

  @override
  String get partPointOut => 'Not included';

  @override
  String get partCommit => 'Commit';

  @override
  String get partMerge => 'Merge';

  @override
  String get partStateStart => 'Start';

  @override
  String get partStateEnd => 'End';

  @override
  String get partPerson => 'Person';

  @override
  String get partComputer => 'Desktop';

  @override
  String get partLaptop => 'Laptop';

  @override
  String get partPhone => 'Phone';

  @override
  String get partPrinter => 'Printer';

  @override
  String get partServer => 'Server';

  @override
  String get partRouter => 'Router';

  @override
  String get partSwitch => 'Switch';

  @override
  String get partFirewall => 'Firewall';

  @override
  String get partCloud => 'Cloud';

  @override
  String get flowTurn => 'Turn';

  @override
  String get flowMoveAll => 'Move the whole diagram';

  @override
  String get logicTable => 'Truth table';

  @override
  String get chartAxisUp => 'Vertical axis';

  @override
  String get chartAxisAcross => 'Horizontal axis';

  @override
  String get serverRecoverUse => 'Use a recovery code';

  @override
  String get serverRecoverBody =>
      'Get back into a server when none of your devices can. Openote signs this device in and the server gives you a new recovery code. The old one stops working.';

  @override
  String get serverRecoverGo => 'Get back in';

  @override
  String get serverRecoveryNewBody =>
      'This new recovery code replaces the old one. The old one no longer works. Keep it somewhere safe and away from this device.';

  @override
  String get serverErrRecoveryCode =>
      'That recovery code isn’t right. Check each character.';

  @override
  String get serverNotFinished => 'Not finished';

  @override
  String get serverContinue => 'Continue';

  @override
  String get serverNotFinishedRemove => 'Remove';

  @override
  String get serverNotFinishedRemoveTitle =>
      'Remove this server from the list?';

  @override
  String get serverNotFinishedRemoveBody =>
      'Anything already made in your hosting account stays there. Openote only forgets it started this one.';

  @override
  String get serverNotFinishedLost =>
      'This setup can’t carry on from this device. Its codes weren’t kept. Use the recovery code from the file you saved. If setup never got that far the server is empty. Anything already made in your hosting account stays there.';

  @override
  String get markingTitle => 'Marking';

  @override
  String get markingFull => 'Full';

  @override
  String get markingHalf => 'Half';

  @override
  String get markingNone => 'None';

  @override
  String get markingTotal => 'Total';

  @override
  String get markingSend => 'Send';

  @override
  String get markingSent => 'Sent';

  @override
  String get markingDraft => 'Draft';

  @override
  String get markingQuestion => 'Question';

  @override
  String get markingOutOf => 'out of';

  @override
  String get markingMarks => 'Marks';

  @override
  String get markingWorth => 'Worth';

  @override
  String get markingWorthRemove => 'Remove worth';

  @override
  String get markingSendAll => 'Send all';

  @override
  String get markingBack => 'Your marks and feedback are back';

  @override
  String get markingNotSent => 'Not sent yet';

  @override
  String get markingShow => 'Show';

  @override
  String get feedbackTitle => 'Feedback';

  @override
  String get feedbackEmpty => 'No feedback on this page yet.';

  @override
  String get feedbackNote => 'Note';

  @override
  String get feedbackAdd => 'Add';

  @override
  String get feedbackWords => 'Words';

  @override
  String get feedbackInstead => 'Use instead';

  @override
  String get feedbackUse => 'Use this';

  @override
  String get feedbackUsed => 'Used';

  @override
  String get feedbackOpen => 'Open';

  @override
  String get feedbackResubmit => 'Resubmit';

  @override
  String get decisionPending => 'Pending';

  @override
  String get decisionApproved => 'Approved';

  @override
  String get decisionChanges => 'Changes needed';

  @override
  String get decisionRejected => 'Rejected';

  @override
  String get handoutShownAsHandedIn =>
      'Shown as it was handed in. It cannot be changed here.';

  @override
  String get markingNext => 'Next';

  @override
  String get markingOf => 'of';

  @override
  String get feedbackDone => 'Done';

  @override
  String get markingWaiting => 'Waiting to send';

  @override
  String get viewerMissingTitle => 'The web viewer could not be fetched';

  @override
  String get viewerMissingBody =>
      'Without it, share links cannot open in a web browser. You can add it later from Server. Carry on without it?';

  @override
  String get viewerMissingGoOn => 'Carry on without it';

  @override
  String get cfSignOut => 'Sign out';

  @override
  String get cfErrNoBrowser =>
      'Openote could not open a browser on this device. Set up and update servers from a computer.';

  @override
  String get serverErrBroken =>
      'The server had a problem and did not answer properly. Try again later.';

  @override
  String serverErrDetails(String said) {
    return 'Details: $said';
  }

  @override
  String get serverUpdatesCheckFailed =>
      'The server could not check for a newer version. Try again later.';

  @override
  String get shareWebNoViewer =>
      'This server has no web viewer yet, so these links open only in Openote.';

  @override
  String viewerOpenTitle(String what) {
    return 'Open “$what”';
  }

  @override
  String get viewerOpen => 'Open';

  @override
  String shareWatching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people have opened it in a browser',
      one: '1 person has opened it in a browser',
    );
    return '$_temp0';
  }

  @override
  String get shareNoLink => 'No link yet';

  @override
  String get shareMakeLink => 'Make link';

  @override
  String get shareAnyoneWithLink => 'Anyone with the link can';

  @override
  String get shareMoreOptions => 'More options';

  @override
  String get shareFewerOptions => 'Fewer options';

  @override
  String get shareReadOut => 'Code to read out';

  @override
  String get shareAddPeople => 'Add people by name or email';

  @override
  String get shareFindNone =>
      'No one on this server matches. They can join with the link.';

  @override
  String get shareAdd => 'Add';

  @override
  String shareAddedToast(String name) {
    return '$name added';
  }

  @override
  String get serverNewShared => 'New';

  @override
  String serverSharedBy(String name) {
    return 'Shared by $name';
  }

  @override
  String get shareFindOld =>
      'This server needs an update before it can find people. Update it from Servers.';

  @override
  String get shareAddAs => 'Add as';

  @override
  String get arrowManyToMany => 'Many to many';

  @override
  String get arrowExactlyOne => 'Exactly one';

  @override
  String get arrowZeroOrOne => 'Zero or one';

  @override
  String get arrowOneOrMany => 'One or many';

  @override
  String get arrowZeroOrMany => 'Zero or many';

  @override
  String get arrowStart => 'Start';

  @override
  String get arrowEnd => 'End';

  @override
  String get arrowSwap => 'Swap ends';

  @override
  String get arrowInheritance => 'Inheritance';

  @override
  String get arrowRealisation => 'Realisation';

  @override
  String get arrowAssociation => 'Association';

  @override
  String get arrowDirected => 'Directed association';

  @override
  String get arrowDependency => 'Dependency';

  @override
  String get arrowAggregation => 'Aggregation';

  @override
  String get arrowComposition => 'Composition';

  @override
  String get arrowCall => 'Call';

  @override
  String get arrowSignal => 'Signal';

  @override
  String get arrowReply => 'Reply';

  @override
  String get arrowLost => 'Lost message';

  @override
  String get arrowMessage => 'Message';

  @override
  String get arrowDot => 'Dot';

  @override
  String get partPointOn => 'Goes on forever';

  @override
  String get numberLineStep => 'Step';

  @override
  String get layoutStartWith => 'Start with';

  @override
  String get layoutBlank => 'Blank';

  @override
  String get layoutBlankLine => 'One empty section';

  @override
  String get layoutClass => 'Class';

  @override
  String get layoutProject => 'Project';

  @override
  String get layoutSecLessons => 'Lessons';

  @override
  String get layoutSecHomework => 'Homework';

  @override
  String get layoutSecRevision => 'Revision';

  @override
  String get layoutSecNotes => 'Notes';

  @override
  String get layoutSecTasks => 'Tasks';

  @override
  String get layoutSecDecisions => 'Decisions';

  @override
  String get layoutClassTeamLine => 'Each member gets their own My work';

  @override
  String get layoutProjectTeamLine => 'Everyone works together';

  @override
  String get layoutBlankTeamLine => 'As this server usually does';

  @override
  String get classFoundTitle => 'Class notebook';

  @override
  String get classFoundParts =>
      'Found: content library · collaboration space · teacher only';

  @override
  String classFoundStudents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count student folders',
      one: '1 student folder',
      zero: 'No student folders',
    );
    return '$_temp0';
  }

  @override
  String get classFoundNote =>
      'It comes in as one notebook. Student folders stay as groups.';

  @override
  String get teamLeadsOnly => 'Team leads only';

  @override
  String get sendClassTitle => 'Send to a team';

  @override
  String get sendClassTeam => 'Team';

  @override
  String get sendClassNotJoined => 'Not joined yet';

  @override
  String get sendClassSend => 'Send';

  @override
  String get sendClassWorking => 'Sending';

  @override
  String get sendClassDone => 'Sent';

  @override
  String get sendClassStopped => 'Stopped. Send again to carry on.';

  @override
  String get sendClassNote =>
      'Only that student and team leads can see their work.';

  @override
  String get layoutSaveTitle => 'Save as layout';

  @override
  String get layoutForEveryone => 'For everyone';

  @override
  String get layoutNameHint => 'Layout name';

  @override
  String get layoutSaveButton => 'Save';

  @override
  String get rayMeasures => 'Measurements';

  @override
  String get rayReal => 'Real';

  @override
  String get rayVirtual => 'Virtual';

  @override
  String get panelMove => 'Move';

  @override
  String get panelEdgeLeft => 'Left';

  @override
  String get panelEdgeRight => 'Right';

  @override
  String get panelEdgeBottom => 'Bottom';

  @override
  String get viewerZoomIn => 'Zoom in';

  @override
  String get viewerZoomOut => 'Zoom out';

  @override
  String get viewerPrevious => 'Previous';

  @override
  String get partGateIn => 'Input';

  @override
  String get partGateOut => 'Output';

  @override
  String get nbNameLabel => 'Name';

  @override
  String get importNotebookTitle => 'Import a notebook';

  @override
  String get importWhere => 'Where is it now?';

  @override
  String get importFromApp => 'From another app';

  @override
  String get importFromOpenote => 'From Openote';

  @override
  String get importOneNoteLine =>
      'Paste a link, use an exported file or sign in.';

  @override
  String get importMarkdownLine => 'Notes you keep as .md files.';

  @override
  String get importFolderLine =>
      'A notebook folder on this device or in your cloud.';

  @override
  String get importCopyLine => 'An Openote file someone sent you.';

  @override
  String get importBackupLine => 'Restore a notebook from a backup.';

  @override
  String get importGitLine => 'Download a notebook kept in git.';

  @override
  String get oneNoteLinkIntro =>
      'Paste the link to a OneNote notebook. Nobody has to sign in.';

  @override
  String get oneNoteLinkLabel => 'OneNote link';

  @override
  String get oneNoteStepsTitle => 'Get the link in OneNote';

  @override
  String get oneNoteStepShare => 'Open the notebook and choose Share.';

  @override
  String get oneNoteStepAnyone => 'Pick “Anyone with the link can view”.';

  @override
  String get oneNoteStepCopy => 'Copy the link and paste it here.';

  @override
  String get oneNoteImportThis => 'Import this notebook';

  @override
  String get oneNoteOtherWays => 'Other ways in';

  @override
  String get oneNoteImportingTitle => 'Importing from OneNote';

  @override
  String get linkNothingAdded => 'Nothing was added to your notebooks.';

  @override
  String linkPercent(int percent) {
    return '$percent%';
  }

  @override
  String get shareEndsNever => 'Never ends';

  @override
  String shareEndsMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ends in $count minutes',
      one: 'Ends in 1 minute',
    );
    return '$_temp0';
  }

  @override
  String shareEndsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ends in $count hours',
      one: 'Ends in 1 hour',
    );
    return '$_temp0';
  }

  @override
  String shareEndsOn(String when) {
    return 'Ends $when';
  }

  @override
  String get shareEnded => 'Ended';

  @override
  String get shareEndsNeverItem => 'Never';

  @override
  String get shareEnds30m => '30 minutes';

  @override
  String get shareEnds6h => '6 hours';

  @override
  String get shareEnds1d => '1 day';

  @override
  String get shareEnds1w => '1 week';

  @override
  String get shareEnds1mo => '1 month';

  @override
  String get shareEndsPick => 'Pick a date';

  @override
  String get shareNoPasscode => 'No passcode';

  @override
  String get sharePasscodeOn => 'Passcode on';

  @override
  String get sharePasscodeTitle => 'Passcode';

  @override
  String get sharePasscodeHint =>
      'People with the link and the passcode come in without asking.';

  @override
  String get sharePasscodeNew => 'New passcode';

  @override
  String get sharePasscodeNewTip =>
      'The old passcode stops working, and so do browsers that used it.';

  @override
  String get sharePasscodeCopied => 'Passcode copied';

  @override
  String sharePasscodeLine(String code) {
    return 'Passcode: $code';
  }

  @override
  String get passcodeLabel => 'Passcode';

  @override
  String get passcodeWrong => 'That passcode is not right.';

  @override
  String get passcodeLocked => 'Too many tries. Try again in an hour.';

  @override
  String get viewerEnded => 'This link has ended. Ask the owner for a new one.';

  @override
  String get nbdPartPictures => 'Pictures and files';

  @override
  String get nbdPartPicturesTip => 'Pictures, PDFs and other files you added';

  @override
  String get nbdPartDrawings => 'Drawings';

  @override
  String get nbdPartDrawingsTip => 'Every save of your pen drawings';

  @override
  String get nbdPartGit => 'Git history';

  @override
  String get nbdPartGitTip => 'A Git folder kept inside the notebook folder';

  @override
  String get nbdLargestFiles => 'Largest files';

  @override
  String get lfTitle => 'Largest files';

  @override
  String get lfAll => 'All';

  @override
  String get lfDrawings => 'Drawings';

  @override
  String get lfPictures => 'Pictures';

  @override
  String get lfFiles => 'Files';

  @override
  String lfTotal(String size) {
    return '$size in files';
  }

  @override
  String get lfEmpty => 'Nothing here.';

  @override
  String get lfBin => 'In the recycle bin';

  @override
  String lfBinPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get lfEarlier => 'Earlier saves of drawings';

  @override
  String get lfEarlierNote =>
      'No page shows these now. They are kept for earlier versions and sync.';

  @override
  String get lfUnused => 'Not on any page';

  @override
  String get lfUnusedNote =>
      'No page shows these. Files under 14 days old are kept, in case a page is still arriving.';

  @override
  String lfSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saves',
      one: '1 save',
    );
    return '$_temp0';
  }

  @override
  String lfDrawingSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saves of drawings',
      one: '1 save of drawings',
    );
    return '$_temp0';
  }

  @override
  String lfPictureCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pictures',
      one: '1 picture',
    );
    return '$_temp0';
  }

  @override
  String lfPdfCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count PDFs',
      one: '1 PDF',
    );
    return '$_temp0';
  }

  @override
  String lfFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get lfDelete => 'Delete';

  @override
  String get lfShowFiles => 'Show files';

  @override
  String get lfHideFiles => 'Hide files';

  @override
  String get lfOnePdf => 'PDF';

  @override
  String get lfOnePicture => 'Picture';

  @override
  String get lfOneFile => 'File';

  @override
  String get lfDeleteTitle => 'Delete this file?';

  @override
  String lfDeleteWhat(String size) {
    return 'This deletes $size for good.';
  }

  @override
  String lfDeleteFromPages(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'It comes off the $count pages that show it ($names).',
      one: 'It comes off the page that shows it ($names).',
    );
    return '$_temp0';
  }

  @override
  String get lfDeleteHistory =>
      'Earlier versions of those pages can no longer show it.';

  @override
  String get lfDeleteShared =>
      'This notebook is shared, so it goes for everyone who shares it.';

  @override
  String get lfDeleteServer =>
      'The server stops counting it at once and clears its copy within 30 days.';

  @override
  String get lfDeleteNoUndo => 'This can’t be undone.';

  @override
  String get lfDeleteRefused =>
      'Not deleted. Writing on a page names this file, so it stays.';

  @override
  String get lfEarlierTitle => 'Delete earlier saves?';

  @override
  String lfEarlierBody(String size) {
    return 'This deletes $size of earlier saves of drawings that no page shows. Your drawings stay as they are. Saves from the last 14 days are kept. Earlier versions of a page can no longer show its older drawings.';
  }

  @override
  String get lfEarlierNone => 'No earlier saves are old enough to delete yet.';

  @override
  String get lfDeleteNothing => 'Nothing was deleted.';

  @override
  String lfDeleted(String size) {
    return 'Deleted. $size freed on this device.';
  }

  @override
  String lfDeletedStuck(String size) {
    return 'Deleted. $size freed, but another program is using some files, so they stay for now.';
  }

  @override
  String get lfGoTo => 'Go to it';

  @override
  String get lfOneDrawing => 'Drawing';

  @override
  String get lfEarlierThis => 'Earlier saves of this page';

  @override
  String get lfOpenBin => 'Open recycle bin';

  @override
  String lfEarlierPageBody(String size) {
    return 'This deletes $size of earlier saves of this page for good. The drawing on the page stays as it is.';
  }

  @override
  String nbdFreeUpGain(String size) {
    return 'It should free about $size.';
  }

  @override
  String get serversAddButton => 'Add a server';

  @override
  String get serversMakeOwn => 'Make my own';

  @override
  String get serversMakeOwnHint => 'Set up a new server';

  @override
  String get serversJoinHint => 'Someone sent you one';

  @override
  String get serversRecover => 'Recover a server';

  @override
  String get serversRecoverHint => 'Get back in, or finish a setup';

  @override
  String get serversRecoverCodeTitle => 'A recovery code';

  @override
  String get serversRecoverCodeHint =>
      'Get back in when none of your devices can';

  @override
  String get serversRecoverWaitingTitle => 'A server waiting for its setup';

  @override
  String get serversRecoverWaitingHint =>
      'You have its address and a setup code. Use them to finish setup or to restore an archive.';

  @override
  String get serverSignInHeading => 'How people sign in';

  @override
  String get serverSafetyHeading => 'Safety';

  @override
  String get serversMore => 'More';

  @override
  String get serverPageOverview => 'Overview';

  @override
  String get serverOverviewUpdateReady => 'Update ready';

  @override
  String serverOverviewNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things need you',
      one: '1 thing needs you',
    );
    return '$_temp0';
  }

  @override
  String get serverOverviewAllWell => 'All well';

  @override
  String get serverOverviewWell => 'Good';

  @override
  String get serverPeopleSearchHint => 'Search by name or email';

  @override
  String get serverPeopleNone => 'No one matches.';

  @override
  String get serverPeopleAllRoles => 'Everyone';

  @override
  String get serverErrNotAllowed =>
      'This account can’t do that on this server.';

  @override
  String get serverErrLimit =>
      'You’ve reached the most this server allows one person. Ask an admin.';

  @override
  String get serverErrSignedOut =>
      'Openote couldn’t sign in to the server. Close this window and open it again.';

  @override
  String get serverErrPaused =>
      'Your access to this server is paused. Ask an admin.';

  @override
  String get serverErrDeviceOut =>
      'This device was signed out of the server. Join it again to use it.';

  @override
  String get serverErrUpdating =>
      'The server is updating. Try again in a minute.';

  @override
  String get serverErrTooBig => 'That’s more than this server allows.';

  @override
  String get serverRunsOn => 'It runs on';

  @override
  String get serverWebTitle => 'Manage in a browser';

  @override
  String serverWebHint(String address) {
    return 'Sign in at $address';
  }

  @override
  String get serverWebOpenTip => 'Opens your browser, already signed in';

  @override
  String get serverWebSignedIn => 'Signed-in browsers';

  @override
  String get serverWebThis => 'This browser';

  @override
  String get panelTitle => 'Manage this server';

  @override
  String get panelCode => 'Code from Add device';

  @override
  String get panelCodeWrong =>
      'This code doesn’t work. Make a new one in Openote.';

  @override
  String get panelLinkUsed =>
      'This link was already used or is too old. Press Open in Openote again.';

  @override
  String get panelOff =>
      'Managing in a browser is off. An admin can turn it on in Openote.';

  @override
  String get panelNotAdmin => 'You can’t manage this server.';

  @override
  String get panelEnded => 'You’re signed out.';

  @override
  String get serverErrAppOnly => 'Do this in the Openote app.';

  @override
  String get serverActInBrowser => 'In a browser';

  @override
  String serverActWebIn(String who) {
    return '$who signed in to manage the server';
  }

  @override
  String serverActWebOut(String who) {
    return '$who signed out';
  }

  @override
  String get serverRoles => 'Roles';

  @override
  String get roleNew => 'New role';

  @override
  String get roleManager => 'Manager';

  @override
  String get roleGuest => 'Guest';

  @override
  String get roleCan => 'Can';

  @override
  String get roleOpens => 'Opens';

  @override
  String get roleAddCollection => 'Add collection';

  @override
  String get roleNoCollections => 'Collections are made in Notebooks.';

  @override
  String get roleOwnNote =>
      'Someone’s own notebook opens only after they agree.';

  @override
  String get roleEverything => 'Can do everything';

  @override
  String get roleNewGet => 'Role for new people';

  @override
  String get roleAnyoneElse => 'Anyone else';

  @override
  String get roleAddAddress => 'Add email ending';

  @override
  String get roleAfterAt => 'What comes after the @';

  @override
  String get roleAddressNote =>
      'An email address counts when someone first joins by signing in.';

  @override
  String get roleCopy => 'Copy role';

  @override
  String get roleDelete => 'Delete role';

  @override
  String get roleNameHint => 'Role name';

  @override
  String get roleMakeNotebooks => 'Make notebooks';

  @override
  String get roleShareNotebooks => 'Share notebooks';

  @override
  String get roleMakeTeams => 'Make teams';

  @override
  String get roleRunTeams => 'Run every team';

  @override
  String get roleRunTeamsTip =>
      'Rename teams and choose who is in them. Their notebooks stay closed';

  @override
  String get roleArrange => 'Arrange collections';

  @override
  String get roleLayouts => 'Make layouts for everyone';

  @override
  String get roleSeePeople => 'Find everyone by name';

  @override
  String get roleLetIn => 'Let people into teams';

  @override
  String get roleManagePeople => 'Look after people';

  @override
  String get roleManagePeopleTip =>
      'See email addresses and suspend people. Make codes that sign in as them, which opens their notebooks';

  @override
  String get roleActivity => 'See activity';

  @override
  String get roleMemberPages => 'Write on members’ pages';

  @override
  String get roleErrTaken => 'Another role has this name.';

  @override
  String get roleErrInUse =>
      'New people get this role. Choose another for them first.';

  @override
  String get roleErrAddress =>
      'That isn’t the end of an email address. Type it like school.edu.';

  @override
  String get roleErrOutranked =>
      'They can do more here than you can, so an admin has to do this.';

  @override
  String get roleErrOpens =>
      'A role opens that collection, so only an admin can put something in it.';

  @override
  String get serverApprovalRoles => 'Change roles';

  @override
  String get shareAddPeopleRoles => 'Add people or roles';

  @override
  String get shareRoleTag => 'Role';

  @override
  String get shareByCollection => 'Through its collection';

  @override
  String rolePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
      zero: 'No one',
    );
    return '$_temp0';
  }

  @override
  String roleDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get roleDeleteBody =>
      'Everyone on this server stays. What only this role let them open closes for them.';

  @override
  String roleFrom(String role) {
    return 'From $role';
  }

  @override
  String serverActRoles(String who) {
    return '$who changed the roles';
  }

  @override
  String serverActAgree(String who) {
    return '$who changed which roles open their notebook';
  }

  @override
  String get serverNoOneWaiting => 'No one is waiting.';

  @override
  String get passkeysTitle => 'Passkeys';

  @override
  String get passkeyAdd => 'Add passkey';

  @override
  String get passkeyAddTip => 'Signs you in and approves big changes';

  @override
  String get passkeyUse => 'Use a passkey';

  @override
  String get passkeyNeeded => 'Add a passkey in Account to do this.';

  @override
  String get passkeyNeedsCode => 'Sign in with a new code to add a passkey.';

  @override
  String get passkeyNotUsed =>
      'Nothing changed. Try again or do it in the Openote app.';

  @override
  String get passkeySignInNot =>
      'The passkey wasn’t used. Try again or use a code.';

  @override
  String get passkeyPress => 'It confirms it’s you.';

  @override
  String get passkeyOffer =>
      'Big changes need a passkey. It uses your fingerprint, face or PIN.';

  @override
  String get passkeyKnown => 'This device already has a passkey.';

  @override
  String get passkeysNotHere =>
      'Passkeys don’t work here. Make big changes in the Openote app.';

  @override
  String get passkeyUnknown => 'This passkey doesn’t work here.';

  @override
  String serverActPasskeyAdd(String who) {
    return '$who added a passkey';
  }

  @override
  String serverActPasskeyRemove(String who) {
    return '$who removed a passkey';
  }

  @override
  String get serverApprovalSigninCustom =>
      'Change your organisation’s own sign-in';

  @override
  String get serverApprovalSigninCustomOff =>
      'Turn off your organisation’s own sign-in';

  @override
  String get serverApprovalSigninOrgs =>
      'Change which organisations join by signing in';

  @override
  String get serverActSomeone => 'Someone';

  @override
  String serverActAbout(String about, String when) {
    return '$about · $when';
  }

  @override
  String serverActShare(String who) {
    return '$who shared a notebook';
  }

  @override
  String serverActShareChange(String who) {
    return '$who changed what someone can do in a notebook';
  }

  @override
  String serverActShareRemove(String who) {
    return '$who took a notebook away from someone';
  }

  @override
  String serverActShareStop(String who) {
    return '$who stopped sharing a notebook';
  }

  @override
  String serverActAccess(String who) {
    return '$who changed who can open a notebook';
  }

  @override
  String serverActDiscover(String who) {
    return '$who changed who can find a notebook';
  }

  @override
  String serverActWebOn(String who) {
    return '$who let a notebook open in a browser';
  }

  @override
  String serverActWebOff(String who) {
    return '$who stopped a notebook opening in a browser';
  }

  @override
  String serverActLinkEnds(String who) {
    return '$who changed when a link ends';
  }

  @override
  String serverActLinkPasscode(String who) {
    return '$who changed a link’s passcode';
  }

  @override
  String get serverActLinkBlocked =>
      'A link was blocked after too many wrong passcodes';

  @override
  String get serverActLinkViewed =>
      'A notebook’s link was opened in a browser for the first time';

  @override
  String serverActNotebookRename(String who) {
    return '$who renamed a notebook';
  }

  @override
  String serverActNotebookArchive(String who) {
    return '$who archived a notebook';
  }

  @override
  String serverActNotebookBack(String who) {
    return '$who brought back a notebook';
  }

  @override
  String serverActNotebookMove(String who) {
    return '$who moved a notebook to another collection';
  }

  @override
  String serverActTeamMove(String who) {
    return '$who moved a team to another collection';
  }

  @override
  String serverActTeamCreate(String who) {
    return '$who made a team';
  }

  @override
  String serverActTeamChange(String who) {
    return '$who changed a team’s details';
  }

  @override
  String serverActTeamArchive(String who) {
    return '$who archived a team';
  }

  @override
  String serverActTeamBack(String who) {
    return '$who brought back a team';
  }

  @override
  String serverActTeamDelete(String who) {
    return '$who deleted a team';
  }

  @override
  String serverActTeamHandover(String who) {
    return '$who handed a team to someone else';
  }

  @override
  String serverActTeamAdd(String who) {
    return '$who added someone to a team';
  }

  @override
  String serverActTeamRole(String who) {
    return '$who changed someone’s role in a team';
  }

  @override
  String serverActTeamRemove(String who) {
    return '$who removed someone from a team';
  }

  @override
  String serverActTeamLeave(String who) {
    return '$who left a team';
  }

  @override
  String serverActCollectionCreate(String who) {
    return '$who made a collection';
  }

  @override
  String serverActCollectionChange(String who) {
    return '$who changed a collection';
  }

  @override
  String serverActCollectionDelete(String who) {
    return '$who deleted a collection';
  }

  @override
  String serverActRename(String who) {
    return '$who changed their name';
  }

  @override
  String serverActJoinAsk(String who) {
    return '$who asked to join';
  }

  @override
  String serverActJoinDecline(String who) {
    return '$who declined someone who asked to join';
  }

  @override
  String serverActCodePause(String who) {
    return '$who paused a code';
  }

  @override
  String serverActCodeResume(String who) {
    return '$who turned a code back on';
  }

  @override
  String serverActCodePerson(String who) {
    return '$who made a sign-in code for someone';
  }

  @override
  String serverActCodeDevice(String who) {
    return '$who made a code to add a device';
  }

  @override
  String serverActPropose(String who) {
    return '$who asked another admin to agree to a change';
  }

  @override
  String serverActWithdraw(String who) {
    return '$who took back a request';
  }

  @override
  String serverActRequestFailed(String who) {
    return '$who agreed to a request but it did not work';
  }

  @override
  String serverActSetup(String who) {
    return '$who set up the server';
  }

  @override
  String get serverActRecovery => 'The recovery code was used';

  @override
  String get serverActFromArchive => 'The server was restored from an archive';

  @override
  String get serverActLogKept => 'This log was kept when the server went back';

  @override
  String get serverActLogNotKept =>
      'Part of this log was lost when the server went back';

  @override
  String serverActUpdateStart(String who) {
    return '$who started a server update';
  }

  @override
  String serverActUpdateAuto(String who) {
    return '$who changed automatic updates';
  }

  @override
  String serverActUpdated(String version) {
    return 'The server was updated to $version';
  }

  @override
  String get serverActUpdateFailed => 'A server update did not work';

  @override
  String serverActRestoreFailed(String who) {
    return '$who tried to restore a backup but it did not work';
  }

  @override
  String serverActSignedIn(String who) {
    return '$who signed in';
  }

  @override
  String serverActSignedInNew(String who) {
    return '$who joined by signing in';
  }

  @override
  String serverActSigninLink(String who) {
    return '$who added a way to sign in';
  }

  @override
  String serverActSigninUnlink(String who) {
    return '$who removed a way to sign in';
  }

  @override
  String serverActSigninCustom(String who) {
    return '$who changed the organisation’s own sign-in';
  }

  @override
  String serverActSigninCustomOff(String who) {
    return '$who turned off the organisation’s own sign-in';
  }

  @override
  String serverActSigninOrgs(String who) {
    return '$who changed which organisations join by signing in';
  }

  @override
  String serverBackupFirst(String time) {
    return 'The first backup runs at $time.';
  }

  @override
  String get serverInviteHeading => 'Invite people';

  @override
  String serverOverviewPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'People',
      one: 'Person',
    );
    return '$_temp0';
  }

  @override
  String serverErrBusyMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'The server is limiting requests. Try again in $_temp0.';
  }

  @override
  String serverErrBusyHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return 'The server is limiting requests. Try again in $_temp0.';
  }

  @override
  String get serverSignInOrgsNone => 'None yet';

  @override
  String get serverSignInOrgsById => 'Add by ID';

  @override
  String get serverSignInOrgsIdLabel => 'Directory ID';

  @override
  String get serverSignInOrgsNameLabel => 'Name, if you like';

  @override
  String get serverSignInOrgsRemove => 'Remove';

  @override
  String get serverSignInApp => 'Your own Google or Microsoft app';

  @override
  String get serverSignInAppOff => 'Not set up';

  @override
  String get serverSignInOrgsAddId => 'Add';

  @override
  String serverTimeIn(String time, String place) {
    return '$time $place time';
  }

  @override
  String get dkThrough => 'Reached through';

  @override
  String get dkThroughCloudflareHint =>
      'At a web address you own on Cloudflare';

  @override
  String get dkThroughTailscaleHint =>
      'At an address from Tailscale. You need a Tailscale account.';

  @override
  String get tsTitle => 'Connect your Tailscale account';

  @override
  String get tsBody =>
      'Sign in to Tailscale in your browser. Use your own account and not one from work or a university.';

  @override
  String get tsSignIn => 'Sign in with Tailscale';

  @override
  String get tsGetting => 'Downloading the server and Tailscale';

  @override
  String get tsWaiting => 'Waiting for your browser';

  @override
  String tsApproval(String device) {
    return 'This Tailscale network approves each new device. Approve $device there. This screen carries on by itself.';
  }

  @override
  String get tsOpen => 'Open Tailscale';

  @override
  String tsSignedIn(String network) {
    return 'Signed in to $network';
  }

  @override
  String get tsPublicTitle => 'What becomes public';

  @override
  String get tsPublicBody =>
      'Anyone can open this address but only people you invite get in. Nothing else on this device can be reached. The address also appears in public lists of secure sites.';

  @override
  String get tsPlan =>
      'This uses Tailscale Funnel. Tailscale still calls it a beta and limits its speed. Their Personal plan is for non-commercial use only.';

  @override
  String get tsMakePublic => 'Make public';

  @override
  String get tsAllow =>
      'Allow Funnel on the page in your browser. Only an owner or admin of the network can. This screen carries on by itself.';

  @override
  String get tsErrNoPage =>
      'This Tailscale network doesn’t allow public addresses. Ask its admin to turn on Funnel, or use another account.';

  @override
  String get tsErrOpen =>
      'Tailscale couldn’t make the address public. Nothing else was opened.';

  @override
  String get tsWorkingNote =>
      'A new address can take up to 10 minutes to work.';

  @override
  String get tsEndsTitle => 'Keep it reachable';

  @override
  String tsEndsBody(String device, String date) {
    return 'Tailscale signs the server out on $date. In the menu beside $device choose “Disable key expiry”.';
  }
}
