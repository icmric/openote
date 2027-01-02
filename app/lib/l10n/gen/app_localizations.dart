import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('pt'),
    Locale('zh')
  ];

  /// Page tab: the name under the Space tool.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get drawSpace;

  /// Tooltip: drag across the page to push everything past the line apart, making room to write.
  ///
  /// In en, this message translates to:
  /// **'Drag down or across to make room. Drag back to take it away.'**
  String get barToolSpace;

  /// Shown inside a box where a table or similar should be, on a device whose Openote is too old to draw it. {version} is the version it was made in, e.g. "1.1.0".
  ///
  /// In en, this message translates to:
  /// **'Made in Openote {version}'**
  String atomNewerVersion(String version);

  /// Shown inside a box where a table or similar should be, when the version that made it was not recorded.
  ///
  /// In en, this message translates to:
  /// **'Made in a newer version of Openote'**
  String get atomNewerVersionUnknown;

  /// Second line of that box: what to do about it. Kept short — it sits inside a box the size of the missing table.
  ///
  /// In en, this message translates to:
  /// **'Update Openote to view it'**
  String get atomUpdateToView;

  /// Tooltip on the Equation badge after the user has tapped another tab while the equation is still open. Pressing it brings the equation's own controls back to the command row.
  ///
  /// In en, this message translates to:
  /// **'Back to the equation tools'**
  String get barBackToEquation;

  /// A small number printed on a toolbar badge — cards due, or reminders waiting. Its own message so the digits are grouped and shaped for this language rather than printed as raw ASCII.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String barBadgeCount(int count);

  /// Tooltip on the bold button. Keep the shortcut as typed. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Bold ({keys})'**
  String barBold(String keys);

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Bullet list'**
  String get barBulletList;

  /// Tooltip: a list where each line can be ticked off.
  ///
  /// In en, this message translates to:
  /// **'Checkbox'**
  String get barCheckbox;

  /// Home row: why the text buttons are greyed out (no text box has the caret).
  ///
  /// In en, this message translates to:
  /// **'Click in a text box first'**
  String get barClickIntoTextBox;

  /// Menu item: alter the deadline this line already has.
  ///
  /// In en, this message translates to:
  /// **'Change due date'**
  String get barDueDateChange;

  /// Menu item: remove the deadline.
  ///
  /// In en, this message translates to:
  /// **'Clear due date'**
  String get barDueDateClear;

  /// Button that confirms the picked deadline.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get barDueDatePickerConfirm;

  /// Heading of the calendar that picks a deadline.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get barDueDatePickerTitle;

  /// Menu item: give this line a deadline.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get barDueDateSet;

  /// Appears in the tab row while an equation is being written, to say what the command row below is about. Pressable: after tapping another tab it brings the equation's controls back.
  ///
  /// In en, this message translates to:
  /// **'Equation'**
  String get barEquationBadge;

  /// Tooltip: the eraser takes out only the part of a pen stroke it touches.
  ///
  /// In en, this message translates to:
  /// **'Erases only where you rub'**
  String get barEraserSplit;

  /// Tooltip: the eraser removes a whole pen stroke at once.
  ///
  /// In en, this message translates to:
  /// **'Erases whole strokes'**
  String get barEraserWhole;

  /// Tooltip on the badge shown while an equation is open and its own controls are on the row. 'Esc' is the Escape key.
  ///
  /// In en, this message translates to:
  /// **'Press Esc when done'**
  String get barEscWhenDone;

  /// Opens the menu of ways to save a copy elsewhere.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get barExport;

  /// Menu item. Obsidian is another notes app and .canvas its file extension; neither is translated.
  ///
  /// In en, this message translates to:
  /// **'Obsidian Canvas (.canvas)'**
  String get barExportCanvas;

  /// Menu item: only the handwriting, as an InkML file. The extension is not translated.
  ///
  /// In en, this message translates to:
  /// **'Drawing only (.inkml)'**
  String get barExportInk;

  /// Menu item: a PDF that is an image of the page rather than selectable text.
  ///
  /// In en, this message translates to:
  /// **'PDF (as a picture)'**
  String get barExportPdfPicture;

  /// Menu item: send the page to a printer.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get barExportPrint;

  /// Opens the search bar for the open page.
  ///
  /// In en, this message translates to:
  /// **'Find on page'**
  String get barFindOnPage;

  /// Tooltip. Keep the shortcut in brackets as typed; the two spaces separate it from the words. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Find on page ({keys})'**
  String barFindOnPageTip(String keys);

  /// Menu item: go back to whatever size the page normally uses.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get barFontSizeDefault;

  /// A font size in points, e.g. '11 pt'.
  ///
  /// In en, this message translates to:
  /// **'{size} pt'**
  String barFontSizePt(String size);

  /// Tooltip: make this line a top-level heading.
  ///
  /// In en, this message translates to:
  /// **'Heading 1'**
  String get barHeading1;

  /// Tooltip: mark the words as if with a highlighter pen.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get barHighlight;

  /// Heading of the colour picker when it was opened from the pen swatches.
  ///
  /// In en, this message translates to:
  /// **'Pen colour'**
  String get barInkColourTitle;

  /// Heading of the colour picker when it was opened from the highlighter swatches.
  ///
  /// In en, this message translates to:
  /// **'Highlighter colour'**
  String get barInkHighlighterColourTitle;

  /// Tooltip on the button that opens the full colour picker for the pen.
  ///
  /// In en, this message translates to:
  /// **'More colours'**
  String get barInkMoreColours;

  /// Tooltip on the eyedropper button.
  ///
  /// In en, this message translates to:
  /// **'Pick a colour from the page'**
  String get barInkPickColour;

  /// Shown while the eyedropper is armed, in place of the pen size slider.
  ///
  /// In en, this message translates to:
  /// **'Click the page to pick its colour.'**
  String get barInkPickingHint;

  /// Tooltip: format the selected words as computer code, in a monospaced face.
  ///
  /// In en, this message translates to:
  /// **'Inline code'**
  String get barInlineCode;

  /// Tooltip. Keep the shortcut as typed. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Italic ({keys})'**
  String barItalic(String keys);

  /// Hint shown in the Draw row while the lasso tool is picked.
  ///
  /// In en, this message translates to:
  /// **'Draw around a drawing to select it'**
  String get barLassoHint;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Numbered list'**
  String get barNumberedList;

  /// Tooltip on the one button that opens the outline, tags and links views of the current page.
  ///
  /// In en, this message translates to:
  /// **'Page overview'**
  String get barPageOverview;

  /// Opens the panel listing every date in the notebook.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get barPlanner;

  /// Tooltip on the planner badge when some of the count is already late.
  ///
  /// In en, this message translates to:
  /// **'Planner: {count} today or overdue'**
  String barPlannerOverdue(int count);

  /// Tooltip on the planner badge.
  ///
  /// In en, this message translates to:
  /// **'Planner: {count} today'**
  String barPlannerToday(int count);

  /// Tooltip: set the line off as a quotation.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get barQuote;

  /// Tooltip. Keep the shortcut in brackets as typed. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Redo ({keys})'**
  String barRedo(String keys);

  /// Tooltip on the planner badge when reminders have fired and not been dealt with.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reminder} other{{count} reminders}} waiting'**
  String barRemindersWaiting(int count);

  /// Saving a file failed. {reason} is the system’s own reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the file. {reason}'**
  String barSaveFailed(String reason);

  /// Opens the settings dialog.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get barSettings;

  /// Tooltip: a line drawn through the words.
  ///
  /// In en, this message translates to:
  /// **'Strikethrough'**
  String get barStrikethrough;

  /// Opens the flashcard revision panel.
  ///
  /// In en, this message translates to:
  /// **'Recap'**
  String get barStudy;

  /// Tooltip on the study badge. {countdown} is either empty or barStudyDeadlineCountdown.
  ///
  /// In en, this message translates to:
  /// **'{due} of {total, plural, =1{1 flashcard} other{{total} flashcards}} due in this section{countdown}'**
  String barStudyDue(int due, int total, String countdown);

  /// Tooltip on the study badge when the section has no cards. 'Question' and 'Definition' are the names of two tags and should match barQuestionCard/barDefinitionCard.
  ///
  /// In en, this message translates to:
  /// **'Tag a line Question or Definition to make flashcards'**
  String get barStudyEmpty;

  /// Appended to barStudyDue when the section has an exam date. Keep the leading space and the separator.
  ///
  /// In en, this message translates to:
  /// **' · deadline {when}'**
  String barStudyDeadlineCountdown(String when);

  /// Toolbar tab: pens, highlighters and erasers.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get barTabDraw;

  /// Toolbar tab: writing and formatting.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get barTabHome;

  /// Toolbar tab: adding things to the page.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get barTabInsert;

  /// Name of the fourth command-bar tab: ruling, sheet size, snap and zoom.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get barTabPage;

  /// Tooltip on the tag button when the line carries no tag yet. The three words in brackets are examples of tags.
  ///
  /// In en, this message translates to:
  /// **'Tag this line'**
  String get barTagLine;

  /// Tooltip on the tag button when the line is already tagged. {tags} is a comma-separated list of tag names.
  ///
  /// In en, this message translates to:
  /// **'Tagged: {tags}'**
  String barTagged(String tags);

  /// Tooltip on the button that colours the selected words.
  ///
  /// In en, this message translates to:
  /// **'Text colour'**
  String get barTextColour;

  /// Tooltip on the button that opens the font picker.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get barTextFont;

  /// Tooltip on the font-size field. Points are the printer's unit type is measured in.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get barTextSize;

  /// Tooltip. Keep the key in brackets as typed.
  ///
  /// In en, this message translates to:
  /// **'Eraser (E)'**
  String get barToolEraser;

  /// Tooltip. Keep the key in brackets as typed.
  ///
  /// In en, this message translates to:
  /// **'Highlighter (H)'**
  String get barToolHighlighter;

  /// Tooltip: draw a loop around handwriting to select it.
  ///
  /// In en, this message translates to:
  /// **'Lasso'**
  String get barToolLasso;

  /// Tooltip. Keep the key in brackets as typed.
  ///
  /// In en, this message translates to:
  /// **'Pen (P)'**
  String get barToolPen;

  /// Tooltip. The letter in brackets is the key that picks this tool — keep it as typed unless the shortcut itself differs in this language.
  ///
  /// In en, this message translates to:
  /// **'Select (V)'**
  String get barToolSelect;

  /// Tooltip. Keep the key in brackets as typed.
  ///
  /// In en, this message translates to:
  /// **'Text (T)'**
  String get barToolText;

  /// Tooltip. Keep the shortcut as typed. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Underline ({keys})'**
  String barUnderline(String keys);

  /// Tooltip. Keep the shortcut in brackets as typed. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Undo ({keys})'**
  String barUndo(String keys);

  /// Tooltip on the button that appears above a selection. Keep the key name in brackets as the local keyboard spells it. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Delete ({keys})'**
  String canvasDeleteSelection(String keys);

  /// Tooltip on the Group button above a selection. Keep the shortcut in brackets as the local keyboard spells it. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Group ({keys})'**
  String canvasGroupSelection(String keys);

  /// Tooltip on the Ungroup button above a selection. Keep the shortcut in brackets as the local keyboard spells it. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Ungroup ({keys})'**
  String canvasUngroupSelection(String keys);

  /// Hover text on a toolbar or menu item the web demo cannot run. Short on purpose: the control is greyed, and the only thing it has to say is that the app can do this and this build cannot.
  ///
  /// In en, this message translates to:
  /// **'Not in the web demo'**
  String get commandNotInDemo;

  /// Button: return to the previous step of a multi-step flow.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// Button: dismiss a dialog without acting.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Button that dismisses a dialog.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// Button: copy something to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commonCopy;

  /// Fold-out label hiding a raw technical error message from someone who does not want it.
  ///
  /// In en, this message translates to:
  /// **'Details (advanced)'**
  String get commonDetailsAdvanced;

  /// Button that finishes with a dialog.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// Button: advance to the next step of a multi-step flow.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// The other half of that pair.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get commonOff;

  /// One half of an on/off pair, shown as a highlighted segment rather than a switch.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get commonOn;

  /// Button: open the notebook named beside it.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get commonOpen;

  /// Button: leave a flow without completing it.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get commonSkip;

  /// Import card while a section is being written. {name} is a section name.
  ///
  /// In en, this message translates to:
  /// **'Importing “{name}”: {done} of {total} pages…'**
  String importBringingIn(String name, int done, int total);

  /// Import card when an import was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Import cancelled.'**
  String get importCancelledLabel;

  /// Import card when everything came over. {count} is a number of pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 page.} other{Imported {count} pages.}}'**
  String importDone(int count);

  /// Import card when the import finished but something specific did not come over. {detail} is an English list such as "3 pictures".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 page. Not imported: {detail}.} other{Imported {count} pages. Not imported: {detail}.}}'**
  String importDoneButLost(int count, String detail);

  /// Import card when the chosen notebook had no pages at all.
  ///
  /// In en, this message translates to:
  /// **'That notebook has no pages.'**
  String get importEmptyNotebook;

  /// Import card when nothing at all came over.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t import that notebook.'**
  String get importFailedGeneric;

  /// Import card the moment the page total is known and pages start arriving. {count} is a number of pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page to import. Starting…} other{{count} pages to import. Starting…}}'**
  String importFoundPages(int count);

  /// Import card once the sections are counted but their pages are not. {count} is a number of sections.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Found 1 section. Checking it…} other{Found {count} sections. Checking them…}}'**
  String importFoundSections(int count);

  /// Import card during the wait before any page can arrive, when nothing is known yet.
  ///
  /// In en, this message translates to:
  /// **'Checking notebook…'**
  String get importLookingAround;

  /// Import card when something unexpected stopped the import but pages had already arrived. {count} is a number of pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Something went wrong. 1 page is here, and Openote will finish the rest later.} other{Something went wrong. {count} pages are here, and Openote will finish the rest later.}}'**
  String importPartialBroke(int count);

  /// Import card when Microsoft throttled the import to a stop but pages had already arrived. {detail} is Microsoft's own explanation, in English.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{detail} 1 page is here. Openote will finish the rest later.} other{{detail} {count} pages are here. Openote will finish the rest later.}}'**
  String importPartialThrottled(String detail, int count);

  /// Import card while a OneNote package file is being read.
  ///
  /// In en, this message translates to:
  /// **'Reading the notebook…'**
  String get importReading;

  /// Import card while getting permission from Microsoft.
  ///
  /// In en, this message translates to:
  /// **'Signing in to OneNote…'**
  String get importSigningIn;

  /// Import card after the user stopped an import that had already brought pages over. {count} is a number of pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Stopped. 1 page was imported. You can finish later.} other{Stopped. {count} pages were imported. You can finish later.}}'**
  String importStoppedKept(int count);

  /// Import card after Stop is pressed.
  ///
  /// In en, this message translates to:
  /// **'Stopping…'**
  String get importStopping;

  /// Import card while Microsoft has asked the app to slow down. {seconds} counts down.
  ///
  /// In en, this message translates to:
  /// **'Microsoft asked Openote to slow down. Continuing in {seconds}s.'**
  String importThrottled(int seconds);

  /// Import card while waiting less than a second for Microsoft.
  ///
  /// In en, this message translates to:
  /// **'Microsoft asked Openote to slow down. Continuing soon.'**
  String get importThrottledSoon;

  /// Import card while a OneNote package file is being written out. {count} is a number of pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Importing 1 page…} other{Importing {count} pages…}}'**
  String importWritingPages(int count);

  /// Import card naming the section being written. {name} is a section name.
  ///
  /// In en, this message translates to:
  /// **'Importing \"{name}\"…'**
  String importWritingSection(String name);

  /// Insert item: a kanban board.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get insertBoard;

  /// Tooltip explaining what a board is, for someone who has not met the word.
  ///
  /// In en, this message translates to:
  /// **'Columns of cards you move along'**
  String get insertBoardTip;

  /// Insert item: a box of computer code that can be run.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get insertCode;

  /// Insert item: a mathematical equation.
  ///
  /// In en, this message translates to:
  /// **'Equation'**
  String get insertEquation;

  /// Insert item: attach any file to the page.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get insertFile;

  /// Insert item: a revision card with a question on one side.
  ///
  /// In en, this message translates to:
  /// **'Flashcard'**
  String get insertFlashcardItem;

  /// Heading over the Insert items that bring something in from elsewhere — a picture, a video, a file.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get insertGroupImport;

  /// Heading over the Insert items that point at something that already exists — a page link, a window onto a page.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get insertGroupLinkUp;

  /// Heading over the Insert items that make something to fill in — a text box, an equation, a table.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get insertGroupWrite;

  /// Title of the dialog that picks which page to link to.
  ///
  /// In en, this message translates to:
  /// **'Link to page'**
  String get insertLinkToPage;

  /// Insert item: attach an address to some words — a web address, or another page in this notebook.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get insertPageLink;

  /// Insert item: a live window showing another page inside this one.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get insertPageWindow;

  /// Insert choice: a small button on the page that opens the PDF in Openote's own pop-up viewer when clicked.
  ///
  /// In en, this message translates to:
  /// **'In a pop-up viewer'**
  String get insertPdfAsCard;

  /// Hover on the PDF choice 'In a pop-up viewer': what it puts on the page and what a click on it does.
  ///
  /// In en, this message translates to:
  /// **'Puts a small button on the page. Click it to read the PDF in Openote\'s own viewer, over your notes.'**
  String get insertPdfAsCardTip;

  /// A PDF could not be imported. The reason is under Details.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t import the PDF.'**
  String get insertPdfFailed;

  /// Confirmation after importing a PDF. {where} is either empty or insertPdfOntoThisPage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 page} other{Imported {count} pages}}{where}. Write on them with the pen, and search their text.'**
  String insertPdfImported(int count, String where);

  /// Appended when the slides landed on the page already open rather than on new pages. Keep the leading space.
  ///
  /// In en, this message translates to:
  /// **' onto this page'**
  String get insertPdfOntoThisPage;

  /// PDF insert choice: each page of the PDF becomes a page of its own. Beside "Printout on this page".
  ///
  /// In en, this message translates to:
  /// **'Each on its own page'**
  String get insertPdfPerPage;

  /// Insert choice: lay the PDF's pages onto this page to write over, the way a paper printout would be.
  ///
  /// In en, this message translates to:
  /// **'Printout on this page'**
  String get insertPdfPrintout;

  /// Insert button: a PDF, usually lecture slides. Its menu says where it goes. PDF is not translated.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get insertPdfSlides;

  /// Error when a chosen PDF could not be opened at all.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read the PDF.'**
  String get insertPdfUnreadable;

  /// File-type name in the operating system's own picker, beside png/jpg/gif/webp.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get insertPickImages;

  /// File-type name in the OS file picker, beside csv/tsv/xlsx.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get insertPickTables;

  /// File-type name in the OS file picker, beside the video and audio extensions.
  ///
  /// In en, this message translates to:
  /// **'Video and audio'**
  String get insertPickVideo;

  /// Insert item: an image.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get insertPicture;

  /// Insert item: a grid of rows and columns.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get insertTable;

  /// Insert item, under Table: build the table from a spreadsheet.
  ///
  /// In en, this message translates to:
  /// **'From a file'**
  String get insertTableFromFile;

  /// Tooltip naming the file kinds accepted. Both are product/format names.
  ///
  /// In en, this message translates to:
  /// **'CSV or Excel'**
  String get insertTableFromFileTip;

  /// Insert item: a video or audio recording.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get insertVideo;

  /// Tooltip: it takes a file from this computer or a link to one online.
  ///
  /// In en, this message translates to:
  /// **'A recording, or any web link'**
  String get insertVideoTip;

  /// What a screen reader says for a rendered equation. {latex} is the equation's own LaTeX source — not translated, because it is what the student typed. Only the word before it is yours.
  ///
  /// In en, this message translates to:
  /// **'Equation: {latex}'**
  String mathSemanticLabel(String latex);

  /// Shown when the recycle bin holds nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing deleted.'**
  String get navBinEmpty;

  /// Explains the recycle bin's 30-day rule.
  ///
  /// In en, this message translates to:
  /// **'Items are deleted permanently after {days} days.'**
  String navBinRetention(int days);

  /// Label beside the row of colours a section can be given.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get navColour;

  /// Heading over the next few dated things. Shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get navComingUp;

  /// Title of the dialog confirming a permanent deletion.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}” permanently?'**
  String navDeleteForeverTitle(String title);

  /// Button and tooltip: remove something for good.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get navDeletePermanently;

  /// Heading above the list of sections in the navigator. Shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get navSectionsHeader;

  /// Tooltip on the plus beside the Sections heading. It opens a short menu: new section, new section group.
  ///
  /// In en, this message translates to:
  /// **'New section or group'**
  String get navNewSectionOrGroup;

  /// Label that follows the pointer while dragging a page or section over the top edge of a row. Short.
  ///
  /// In en, this message translates to:
  /// **'Move above'**
  String get dropMoveAbove;

  /// Same, over the bottom edge of a row.
  ///
  /// In en, this message translates to:
  /// **'Move below'**
  String get dropMoveBelow;

  /// Same, over the middle of a section row: the two sections become a group.
  ///
  /// In en, this message translates to:
  /// **'Group together'**
  String get dropGroupTogether;

  /// Same, over the middle of a section that is already in a group: the dragged section joins that group.
  ///
  /// In en, this message translates to:
  /// **'Move into group'**
  String get dropMoveIntoGroup;

  /// Same, a page dragged over a section: it will be moved into that section.
  ///
  /// In en, this message translates to:
  /// **'Move to section'**
  String get dropMoveToSection;

  /// Button in the recycle bin that removes everything in it for good. Also the confirm button of the question that follows.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get navBinEmptyAction;

  /// Question asked before the recycle bin is emptied.
  ///
  /// In en, this message translates to:
  /// **'Empty the recycle bin?'**
  String get navBinEmptyTitle;

  /// Says what emptying the recycle bin does. Plain words; it cannot be undone.
  ///
  /// In en, this message translates to:
  /// **'Everything in it is deleted permanently. You can’t undo this.'**
  String get navBinEmptyBody;

  /// Added under the question when a notebook in the bin lives in a cloud folder: it is taken off this device only.
  ///
  /// In en, this message translates to:
  /// **'Notebooks in a cloud folder are only removed from this device.'**
  String get navBinEmptySharedNote;

  /// Question body when one item in the recycle bin is about to be deleted permanently.
  ///
  /// In en, this message translates to:
  /// **'You can’t undo this.'**
  String get navBinDeleteOneBody;

  /// Added before a notebook is deleted permanently, when other devices keep it.
  ///
  /// In en, this message translates to:
  /// **'It’s in a cloud folder, so your other devices keep their copy.'**
  String get navBinKeepsCloudCopy;

  /// Question body before a notebook in the recycle bin is deleted permanently.
  ///
  /// In en, this message translates to:
  /// **'All its pages are deleted too. You can’t undo this.'**
  String get navBinDeleteNotebookBody;

  /// What kind of thing a recycle bin row is: a page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get navBinKindPage;

  /// A section.
  ///
  /// In en, this message translates to:
  /// **'Section'**
  String get navBinKindSection;

  /// A section group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get navBinKindGroup;

  /// A notebook.
  ///
  /// In en, this message translates to:
  /// **'Notebook'**
  String get navBinKindNotebook;

  /// Second line of a recycle bin row: what it is, then when it was deleted. Example: Section · 2 days ago.
  ///
  /// In en, this message translates to:
  /// **'{kind} · {when}'**
  String navBinItemLine(String kind, String when);

  /// Title of the panel that lists every spelling, grammar and punctuation suggestion on the page.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewTitle;

  /// The entry in the status bar when there is something to review. {count} is how many suggestions.
  ///
  /// In en, this message translates to:
  /// **'{count} to review'**
  String reviewChip(int count);

  /// Read out by a screen reader for the status bar entry while the page is still being checked. Not shown on screen.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get reviewChecking;

  /// Read out by a screen reader for the small marker that appears under a word the app corrected by itself; pressing it puts the word back as it was typed. {word} is the word as typed.
  ///
  /// In en, this message translates to:
  /// **'Put back “{word}”'**
  String fixNoticeRevert(String word);

  /// Line under the panel title. {language} is the English the person writes, e.g. English (Australia).
  ///
  /// In en, this message translates to:
  /// **'On this page · {count} to review · {language}'**
  String reviewSubtitle(int count, String language);

  /// Heading of the group of spelling suggestions.
  ///
  /// In en, this message translates to:
  /// **'Spelling'**
  String get reviewSpelling;

  /// Heading of the group of grammar suggestions.
  ///
  /// In en, this message translates to:
  /// **'Grammar'**
  String get reviewGrammar;

  /// Heading of the group of punctuation suggestions.
  ///
  /// In en, this message translates to:
  /// **'Punctuation'**
  String get reviewPunctuation;

  /// Button on each group: accept every suggestion in it at once.
  ///
  /// In en, this message translates to:
  /// **'Fix all'**
  String get reviewFixAll;

  /// Button: take this suggestion.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get reviewAccept;

  /// Button: leave this one as it is. It is not offered again in that place.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get reviewIgnore;

  /// Button on a spelling suggestion: the word is right, learn it.
  ///
  /// In en, this message translates to:
  /// **'Add to dictionary'**
  String get reviewAddToDictionary;

  /// Why a word is flagged: the dictionary does not have it.
  ///
  /// In en, this message translates to:
  /// **'Not in the dictionary'**
  String get reviewNotInDictionary;

  /// Label of a suggestion that deletes the words.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get reviewRemove;

  /// Shown in the panel when there is nothing to review.
  ///
  /// In en, this message translates to:
  /// **'Nothing to review.'**
  String get reviewAllClear;

  /// Notice after Fix all on spelling. It carries an Undo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Fixed 1 spelling mistake.} other{Fixed {count} spelling mistakes.}}'**
  String reviewFixedSpelling(int count);

  /// Notice after Fix all on grammar. It carries an Undo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Fixed 1 grammar mistake.} other{Fixed {count} grammar mistakes.}}'**
  String reviewFixedGrammar(int count);

  /// Notice after Fix all on punctuation. It carries an Undo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Fixed 1 punctuation mistake.} other{Fixed {count} punctuation mistakes.}}'**
  String reviewFixedPunctuation(int count);

  /// Tooltip on the button that folds the sections column away to give the page more room.
  ///
  /// In en, this message translates to:
  /// **'Hide sections'**
  String get navHideSections;

  /// Label of the place at the bottom of the navigator that opens recent pages, favourites and what is coming up.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get navRecent;

  /// Heading over the pages added to favourites. Shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get navFavourites;

  /// Shown on the Home pane before anything has been favourited or visited. 'Favourite' and 'Recent' name things elsewhere in this file — keep them consistent. Keep the blank line.
  ///
  /// In en, this message translates to:
  /// **'Pages you open show here. Add a page to favourites from its menu.'**
  String get navHomeEmpty;

  /// Tooltip on the Recent button in the collapsed navigator.
  ///
  /// In en, this message translates to:
  /// **'Recent pages and favourites'**
  String get navRecentTip;

  /// Confirmation after copying a link to a page.
  ///
  /// In en, this message translates to:
  /// **'Link copied.'**
  String get navLinkCopied;

  /// Message when someone tries to delete a page they have locked.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is locked. Remove its passcode first.'**
  String navLockedCannotDelete(String title);

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get navMenuAddFavourite;

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get navMenuCopyLink;

  /// Context-menu item on a page. Makes a copy of the page, filed directly beneath it and named "<title> copy".
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get navMenuDuplicate;

  /// Context-menu item: nest this page under the one above it.
  ///
  /// In en, this message translates to:
  /// **'Make subpage'**
  String get navMenuMakeSubpage;

  /// Menu item: move a subpage up one level.
  ///
  /// In en, this message translates to:
  /// **'Move out'**
  String get navMenuMoveBackOut;

  /// Context-menu item: move it one place later.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get navMenuMoveDown;

  /// Menu item and dialog title: put this section inside a group.
  ///
  /// In en, this message translates to:
  /// **'Move to group'**
  String get navMenuMoveToGroup;

  /// Context-menu item: move this page or section one place earlier.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get navMenuMoveUp;

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'New page'**
  String get navMenuNewPage;

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get navMenuPrint;

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'Print section'**
  String get navMenuPrintSection;

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'Remove deadline'**
  String get navMenuRemoveDeadline;

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get navMenuRemoveFavourite;

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'Remove passcode'**
  String get navMenuRemovePasscode;

  /// Context-menu item. Renames a page, section or section group; the row turns into a field in place.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get navMenuRename;

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'Set deadline'**
  String get navMenuSetDeadline;

  /// Context-menu item: order the pages by title. Use this language's own alphabet in the arrow, e.g. А→Я.
  ///
  /// In en, this message translates to:
  /// **'Sort by name'**
  String get navMenuSortAZ;

  /// Context-menu item.
  ///
  /// In en, this message translates to:
  /// **'Sort by last edit'**
  String get navMenuSortEdited;

  /// Tooltip on the + beside a section.
  ///
  /// In en, this message translates to:
  /// **'New page in {section}'**
  String navNewPageIn(String section);

  /// Button that adds a section.
  ///
  /// In en, this message translates to:
  /// **'New section'**
  String get navNewSection;

  /// Tooltip. A section group is a folder holding several sections.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get navNewSectionGroup;

  /// The choice in that dialog meaning 'not inside any group'.
  ///
  /// In en, this message translates to:
  /// **'No group'**
  String get navNoGroupTopLevel;

  /// Shown when a search found nothing. The quotation marks are curly ones — use whatever this language uses.
  ///
  /// In en, this message translates to:
  /// **'No matches for “{query}”'**
  String navNoMatches(String query);

  /// Shown when a section holds no pages.
  ///
  /// In en, this message translates to:
  /// **'No pages yet'**
  String get navNoPages;

  /// Shown when a notebook has no sections. A section is a divider in a notebook, holding pages.
  ///
  /// In en, this message translates to:
  /// **'No sections yet'**
  String get navNoSections;

  /// Link opening the planner when everything dated already fits.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get navOpen;

  /// Link opening the full planner when more is dated than fits.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get navSeeAll;

  /// Confirmation after unlocking a page.
  ///
  /// In en, this message translates to:
  /// **'Passcode removed from “{title}”.'**
  String navPasscodeRemoved(String title);

  /// Where deleted pages and notebooks wait before being removed for good.
  ///
  /// In en, this message translates to:
  /// **'Recycle bin'**
  String get navRecycleBin;

  /// Button that puts a deleted thing back.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get navRestore;

  /// Placeholder in the navigator's search box.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearchHint;

  /// Tooltip on the same button when the sections column is already folded away.
  ///
  /// In en, this message translates to:
  /// **'Show sections'**
  String get navShowSections;

  /// Button on the deleted-something snackbar that puts it straight back.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get navUndo;

  /// Message after a page, section, group or notebook goes to the recycle bin. Has an Undo button.
  ///
  /// In en, this message translates to:
  /// **'Moved “{title}” to the recycle bin.'**
  String navMovedToBin(String title);

  /// Stands in for the name of a page that has none yet.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get navUntitled;

  /// Name given to the first notebook. Saved with the notebook.
  ///
  /// In en, this message translates to:
  /// **'My notebook'**
  String get defaultNotebookName;

  /// Name given to a new section. Saved with the notebook.
  ///
  /// In en, this message translates to:
  /// **'Section {number}'**
  String defaultSectionName(int number);

  /// Name given to a new section group. Saved with the notebook.
  ///
  /// In en, this message translates to:
  /// **'Group {number}'**
  String defaultGroupName(int number);

  /// Name given to a new page, shown greyed until it is renamed. Saved with the notebook.
  ///
  /// In en, this message translates to:
  /// **'Untitled page'**
  String get defaultPageName;

  /// Name given to a duplicate. Saved with the notebook.
  ///
  /// In en, this message translates to:
  /// **'{name} copy'**
  String defaultCopyName(String name);

  /// Progress message during Repair.
  ///
  /// In en, this message translates to:
  /// **'Checking page {done} of {total}…'**
  String nbCheckingPageProgress(int done, int total);

  /// Progress message while Repair runs.
  ///
  /// In en, this message translates to:
  /// **'Checking pages…'**
  String get nbCheckingPages;

  /// Button: take a shared notebook off this computer only.
  ///
  /// In en, this message translates to:
  /// **'Remove from this device'**
  String get nbRemoveFromComputer;

  /// Button: start deleting a shared notebook from the folder and every device.
  ///
  /// In en, this message translates to:
  /// **'Delete everywhere'**
  String get nbDeleteEverywhere;

  /// Title of the second, are-you-sure dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}” everywhere?'**
  String nbDeleteEverywhereTitle(String title);

  /// Body of that dialog.
  ///
  /// In en, this message translates to:
  /// **'It’s deleted from the cloud folder and every device that uses it. You can’t undo this.'**
  String get nbDeleteEverywhereBody;

  /// Title of the dialog when permanently removing a shared notebook from the recycle bin.
  ///
  /// In en, this message translates to:
  /// **'Remove “{title}” from this device?'**
  String nbRemoveSharedTitle(String title);

  /// Confirm button in that dialog.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get nbCreate;

  /// Menu item: make a copy.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get nbDuplicate;

  /// Heading of one set of notebooks that look like copies. {size} is already-formatted disk space, e.g. 4.2 MB.
  ///
  /// In en, this message translates to:
  /// **'“{title}” · {copies} copies · {size} to free'**
  String nbDuplicateGroup(int copies, String title, String size);

  /// Heading over notebooks that look like copies of each other.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicates'**
  String get nbDuplicates;

  /// Advice under that heading, said explicitly because "delete the duplicates" is a frightening sentence unless the safest choice is named.
  ///
  /// In en, this message translates to:
  /// **'These share a name and page count. Keep the largest, because a smaller one may be an unfinished import.'**
  String get nbDuplicatesHint;

  /// Message when a second import is started while one is running.
  ///
  /// In en, this message translates to:
  /// **'An import is already running — one at a time.'**
  String get nbImportBusy;

  /// Import choice: clone a notebook from a git repository.
  ///
  /// In en, this message translates to:
  /// **'Git address'**
  String get nbImportGit;

  /// Import choice: a folder of .md files. Markdown is a format name.
  ///
  /// In en, this message translates to:
  /// **'Markdown folder'**
  String get nbImportMarkdown;

  /// Message when an import starts.
  ///
  /// In en, this message translates to:
  /// **'Importing in the background — keep working, the card in the corner will say when it\'s done.'**
  String get nbImportStarted;

  /// Result of importing a OneNote section. {what} is a phrase like '12 pages, 4 pictures' and {strokeNote} an optional sentence about undecodable handwriting — both are still assembled in English elsewhere in the code and are on the list to convert.
  ///
  /// In en, this message translates to:
  /// **'Imported {what} from OneNote.{strokeNote}'**
  String nbImportedFromOneNote(String what, String strokeNote);

  /// Confirmation after importing a folder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 page} other{Imported {count} pages}}'**
  String nbImportedPages(int count);

  /// Progress while a Markdown folder is read.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 page…} other{Imported {count} pages…}}'**
  String nbImportedPagesProgress(int count);

  /// Menu item.
  ///
  /// In en, this message translates to:
  /// **'Move to recycle bin'**
  String get nbMoveToBin;

  /// Placeholder in that dialog.
  ///
  /// In en, this message translates to:
  /// **'Notebook name'**
  String get nbNameHint;

  /// Title of the dialog that names it.
  ///
  /// In en, this message translates to:
  /// **'New notebook'**
  String get nbNewTitle;

  /// Message when a Markdown import found nothing to read.
  ///
  /// In en, this message translates to:
  /// **'No Markdown files found in that folder.'**
  String get nbNoMarkdown;

  /// Result when Repair found nothing wrong.
  ///
  /// In en, this message translates to:
  /// **'Nothing to repair.'**
  String get nbNothingToRepair;

  /// Shown when a OneNote section file parsed but held nothing. '.one' is a file extension.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read any content from that .one file.'**
  String get nbOneFileEmpty;

  /// File-type name shown in the operating system's own file picker beside .onepkg.
  ///
  /// In en, this message translates to:
  /// **'OneNote notebook package'**
  String get nbOnePkgFileType;

  /// Error when a chosen file could not be opened at all.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that file: {reason}'**
  String nbReadFileFailed(String reason);

  /// Error when a folder of Markdown could not be read.
  ///
  /// In en, this message translates to:
  /// **'That folder couldn\'t be imported: {reason}'**
  String nbReadFolderFailed(String reason);

  /// Progress message while a folder of Markdown is being scanned.
  ///
  /// In en, this message translates to:
  /// **'Reading the folder…'**
  String get nbReadingFolder;

  /// Menu item.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get nbRename;

  /// Shown when Repair itself could not run.
  ///
  /// In en, this message translates to:
  /// **'Repair failed: {reason}'**
  String nbRepairFailed(String reason);

  /// Result when Repair fixed something — e.g. 'Repaired 3 boxes across 2 pages.' {boxes} is nbRepairedBoxes and {pages} is nbRepairedPages, each already in its right plural form.
  ///
  /// In en, this message translates to:
  /// **'Repaired {boxes} on {pages}.'**
  String nbRepaired(String boxes, String pages);

  /// How much Repair fixed. A 'box' is one block of content on a page. Substituted into nbRepaired.
  ///
  /// In en, this message translates to:
  /// **'{blocks, plural, =1{1 box} other{{blocks} boxes}}'**
  String nbRepairedBoxes(int blocks);

  /// How many pages Repair touched. Substituted into nbRepaired.
  ///
  /// In en, this message translates to:
  /// **'{pages, plural, =1{1 page} other{{pages} pages}}'**
  String nbRepairedPages(int pages);

  /// Title of the notebook manager.
  ///
  /// In en, this message translates to:
  /// **'Notebooks'**
  String get nbTitle;

  /// Row label in the word-count menu: every character including spaces.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get objectRowCharacters;

  /// Row label in the word-count menu: characters not counting spaces.
  ///
  /// In en, this message translates to:
  /// **'Without spaces'**
  String get objectRowCharactersNoSpaces;

  /// Menu item: rotate the page so it is wider than it is tall.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get objectRowLandscape;

  /// A duration in minutes, abbreviated. Shown beside objectRowReadingTime.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String objectRowMinutes(int n);

  /// Tooltip on the menu that picks A4, Letter and so on.
  ///
  /// In en, this message translates to:
  /// **'Paper size'**
  String get objectRowPaperSize;

  /// Row label in the word-count menu: roughly how long the page takes to read.
  ///
  /// In en, this message translates to:
  /// **'Reading time'**
  String get objectRowReadingTime;

  /// Tooltip when boxes can be dropped anywhere.
  ///
  /// In en, this message translates to:
  /// **'Snap to grid: off'**
  String get objectRowSnapOff;

  /// Tooltip when dragged boxes line up to an invisible grid.
  ///
  /// In en, this message translates to:
  /// **'Snap to grid: on'**
  String get objectRowSnapOn;

  /// Tooltip on the word count.
  ///
  /// In en, this message translates to:
  /// **'Word count'**
  String get objectRowWordCount;

  /// The word count shown in the object row itself. {formatted} is the same number already grouped for this language (1,234 in English) — use it rather than {count} wherever the number is printed; {count} is only there to choose the plural form.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no words} =1{1 word} other{{formatted} words}}'**
  String objectRowWordTally(int count, String formatted);

  /// Row label in the word-count menu.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get objectRowWords;

  /// Tooltip: choose the zoom that puts everything written on the page on screen at once.
  ///
  /// In en, this message translates to:
  /// **'Zoom to fit'**
  String get objectRowZoomFit;

  /// Tooltip. Keep the shortcut in brackets as typed. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Zoom in ({keys})'**
  String objectRowZoomIn(String keys);

  /// Tooltip. Keep the shortcut in brackets as typed; the two spaces before it separate it from the words. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Zoom out ({keys})'**
  String objectRowZoomOut(String keys);

  /// The zoom level, shown on a button between the zoom-out and zoom-in controls. Some languages put a space before the percent sign, or the sign first.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String objectRowZoomPercent(int percent);

  /// Tooltip on the zoom percentage, which is itself a button. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Reset zoom ({keys})'**
  String objectRowZoomReset(String keys);

  /// Button starting the Microsoft sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get onboardingCloudAction;

  /// Body for the sign-in-to-Microsoft import option.
  ///
  /// In en, this message translates to:
  /// **'Choose an exported file, or sign in to Microsoft.'**
  String get onboardingCloudBody;

  /// Welcome flow: import straight from Microsoft OneNote over the internet. 'OneNote' is a product name.
  ///
  /// In en, this message translates to:
  /// **'Import from OneNote'**
  String get onboardingCloudTitle;

  /// Button creating an empty notebook and closing the welcome flow.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get onboardingFreshAction;

  /// Body for the start-fresh option in the welcome flow.
  ///
  /// In en, this message translates to:
  /// **'An empty notebook. You can import notes later.'**
  String get onboardingFreshBody;

  /// Welcome flow: begin with an empty notebook rather than importing or syncing.
  ///
  /// In en, this message translates to:
  /// **'New notebook'**
  String get onboardingFreshTitle;

  /// Shown when the OneNote import has finished successfully.
  ///
  /// In en, this message translates to:
  /// **'Your notebook is ready'**
  String get onboardingImportDone;

  /// Reassurance under the progress spinner: the user does not have to wait.
  ///
  /// In en, this message translates to:
  /// **'Carry on. The card in the corner shows when it’s done.'**
  String get onboardingImportRunning;

  /// Progress row while a OneNote package is being read.
  ///
  /// In en, this message translates to:
  /// **'Importing {fileName}'**
  String onboardingImportingFile(String fileName);

  /// Error: this build was compiled without the Rust library that reads .onepkg files. 'the native core' is a component of Openote.
  ///
  /// In en, this message translates to:
  /// **'This copy of Openote can’t import OneNote files.'**
  String get onboardingNoNativeCore;

  /// Button opening the file picker for a .onepkg.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get onboardingOneNoteAction;

  /// The file-type name shown in the operating system's own file picker, next to the .onepkg extension it filters on.
  ///
  /// In en, this message translates to:
  /// **'OneNote notebook package'**
  String get onboardingOnePkgFileType;

  /// Error shown when opening a notebook Openote found on this computer failed. The reason itself is behind commonDetailsAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open that notebook.'**
  String get onboardingOpenFailed;

  /// A file chosen on the welcome screen could not be read. The reason is under Details (advanced).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that file.'**
  String get onboardingReadFailed;

  /// Button ending the welcome flow and putting the user on the page.
  ///
  /// In en, this message translates to:
  /// **'Start writing'**
  String get onboardingStartWriting;

  /// Welcome flow, step 1 of 3. The core interaction: the page is free-form, not a document that flows top to bottom.
  ///
  /// In en, this message translates to:
  /// **'Click anywhere and type. Move a box by its top bar, and drag pictures in.'**
  String get onboardingStep1Body;

  /// Welcome flow, step 1 of 3. Heading over an animation of clicking on an empty page and typing.
  ///
  /// In en, this message translates to:
  /// **'Write anywhere'**
  String get onboardingStep1Title;

  /// Welcome flow, step 2 of 3. {keys} is the keyboard shortcut for a new equation (Alt+=, or Ctrl+Alt+= on a Mac), already in the reader's key names. '1/2' is literally what the user types to get a fraction.
  ///
  /// In en, this message translates to:
  /// **'Press {keys} for an equation, and 1/2 becomes a fraction. Draw with a pen, finger or mouse from the Draw tab.'**
  String onboardingStep2Body(String keys);

  /// Welcome flow, step 2 of 3. Heading over a rendered equation and a pen stroke.
  ///
  /// In en, this message translates to:
  /// **'Maths and drawing'**
  String get onboardingStep2Title;

  /// Welcome flow, step 3 of 3. 'no lock-in' means the notes are not trapped in a proprietary service.
  ///
  /// In en, this message translates to:
  /// **'Each notebook is a folder in an open format, with no account needed. Put it in a cloud folder to use it on your other devices.'**
  String get onboardingStep3Body;

  /// Welcome flow, step 3 of 3. Heading over a diagram of a notebook folder inside a cloud folder, and two devices.
  ///
  /// In en, this message translates to:
  /// **'Your notes belong to you'**
  String get onboardingStep3Title;

  /// Button opening the sync setup dialog.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get onboardingSyncAction;

  /// Shown when Openote DID find notebooks and has already listed them above.
  ///
  /// In en, this message translates to:
  /// **'Not one of the above? Choose the folder yourself.'**
  String get onboardingSyncBodyAlso;

  /// Shown when no existing notebook was found nearby. All names are products and stay untranslated; 'NAS' is a network drive at home.
  ///
  /// In en, this message translates to:
  /// **'Google Drive, OneDrive, iCloud, Dropbox, Syncthing or GitHub.'**
  String get onboardingSyncBodyFirst;

  /// Welcome flow: one of three ways to get notes in.
  ///
  /// In en, this message translates to:
  /// **'Sync with another device'**
  String get onboardingSyncTitle;

  /// Button reusing a remembered Microsoft sign-in, so no browser is needed.
  ///
  /// In en, this message translates to:
  /// **'Continue with Microsoft'**
  String get oneNoteCloudContinue;

  /// Shown when the signed-in account has no OneNote notebooks.
  ///
  /// In en, this message translates to:
  /// **'No notebooks on this account.'**
  String get oneNoteCloudEmpty;

  /// Shown while the notebook list is being fetched.
  ///
  /// In en, this message translates to:
  /// **'Looking for your notebooks…'**
  String get oneNoteCloudLoading;

  /// Button signing out and starting the sign-in again.
  ///
  /// In en, this message translates to:
  /// **'Use another account'**
  String get oneNoteCloudOther;

  /// Button opening the browser to sign in.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Microsoft'**
  String get oneNoteCloudSignIn;

  /// Shown while the browser sign-in is open.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your browser…'**
  String get oneNoteCloudSigningIn;

  /// Dialog title for importing from OneNote over the internet.
  ///
  /// In en, this message translates to:
  /// **'Import from OneNote'**
  String get oneNoteCloudTitle;

  /// Body for the exported-file import route: no sign-in, and where the file comes from.
  ///
  /// In en, this message translates to:
  /// **'No sign-in. Export a notebook or section from OneNote on Windows first.'**
  String get oneNoteFileBody;

  /// Import route that needs no Microsoft sign-in, using an exported .onepkg file.
  ///
  /// In en, this message translates to:
  /// **'Use an exported file'**
  String get oneNoteFileTitle;

  /// Heading above the list of notebooks found in the signed-in account.
  ///
  /// In en, this message translates to:
  /// **'Which notebooks?'**
  String get oneNotePickTitle;

  /// Body for the Microsoft sign-in import route: which accounts work.
  ///
  /// In en, this message translates to:
  /// **'Works with a personal Microsoft account.'**
  String get oneNoteSignInBody;

  /// Option: the pen side button acts as the eraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get penButtonEraser;

  /// Option: the pen side button switches to the lasso tool, as it does in OneNote.
  ///
  /// In en, this message translates to:
  /// **'Lasso'**
  String get penButtonLasso;

  /// Option: the pen side button does nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get penButtonNothing;

  /// Option: the pen side button switches to the selection tool.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get penButtonSelect;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'AI access'**
  String get settingsAi;

  /// Supporting line when it is not. Claude is a product name.
  ///
  /// In en, this message translates to:
  /// **'Off. Connect Claude or another AI helper.'**
  String get settingsAiOff;

  /// Supporting line when AI access is enabled.
  ///
  /// In en, this message translates to:
  /// **'On. AI helpers on this device can read your notes.'**
  String get settingsAiOn;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsCheckUpdates;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get settingsConnections;

  /// Sub-heading inside the Help settings group.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get settingsDiagnostics;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settingsHelp;

  /// Settings, Appearance: how big the whole window is drawn.
  ///
  /// In en, this message translates to:
  /// **'Interface size'**
  String get settingsUiScale;

  /// The line under that setting.
  ///
  /// In en, this message translates to:
  /// **'Makes the whole window bigger or smaller.'**
  String get settingsUiScaleHint;

  /// Shown instead of the hint when the window is too small for the size chosen. {size} is a percentage such as 150%.
  ///
  /// In en, this message translates to:
  /// **'Showing {size}: this window is too small for more.'**
  String settingsUiScaleLimited(String size);

  /// Row label in Settings for choosing the interface language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// The default language choice: follow whatever the operating system is set to. The same words as every other setting that follows the device (theme, spelling language), and not 'my computer', since the app also runs on phones. Chosen over the word 'Automatic', which does not say what it will do.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsLanguageAuto;

  /// Link opening the contributing guide in a browser.
  ///
  /// In en, this message translates to:
  /// **'How to add or fix a language'**
  String get settingsLanguageContribute;

  /// Sub-heading inside the Writing and drawing settings group.
  ///
  /// In en, this message translates to:
  /// **'Pen and touch'**
  String get settingsPenAndTouch;

  /// Settings row label; the dropdown beside it says which tool.
  ///
  /// In en, this message translates to:
  /// **'The pen\'s side button'**
  String get settingsPenButton;

  /// Hint under it: the tool is borrowed only while the button is held.
  ///
  /// In en, this message translates to:
  /// **'The tool you get while holding it.'**
  String get settingsPenButtonHint;

  /// Settings, Pen and touch: a switch. Holding the pen still on the page turns it into the eraser.
  ///
  /// In en, this message translates to:
  /// **'Hold still to erase'**
  String get settingsHoldToErase;

  /// Under the switch: what holding still does, and how it ends.
  ///
  /// In en, this message translates to:
  /// **'It erases until you lift the pen.'**
  String get settingsHoldToEraseHint;

  /// Settings, Pen and touch: a switch. Scribbling over writing erases it.
  ///
  /// In en, this message translates to:
  /// **'Scribble to erase'**
  String get settingsScribbleToErase;

  /// Under the switch: what a scribble does.
  ///
  /// In en, this message translates to:
  /// **'Scribble back and forth over writing to erase it.'**
  String get settingsScribbleToEraseHint;

  /// Settings row: opens a dialog showing what the pen and touchscreen report.
  ///
  /// In en, this message translates to:
  /// **'Pen and touch test'**
  String get settingsPenTest;

  /// Hint under the pen and touch test row in Settings.
  ///
  /// In en, this message translates to:
  /// **'What your pen and its buttons report.'**
  String get settingsPenTestHint;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get settingsShortcuts;

  /// Row in Settings, Help. Opens the project's issues page on GitHub in the browser.
  ///
  /// In en, this message translates to:
  /// **'Report a problem or share an idea'**
  String get settingsReportProblem;

  /// Supporting line under the row above. Say plainly that an account is needed.
  ///
  /// In en, this message translates to:
  /// **'Opens GitHub. You need a free GitHub account.'**
  String get settingsReportProblemHint;

  /// Row in Settings, Help. Opens a new email to the project's contact address.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get settingsContact;

  /// Supporting line under the row above. Names the address.
  ///
  /// In en, this message translates to:
  /// **'Email info@openote.org. Opens your mail app.'**
  String get settingsContactHint;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'Spell check'**
  String get settingsSpellCheck;

  /// Name of the built-in dark appearance (the original dark theme).
  ///
  /// In en, this message translates to:
  /// **'Night ink'**
  String get appearanceNightInk;

  /// Name of the built-in dark appearance whose page is true black.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get appearanceMidnight;

  /// Name of the high-contrast appearances (one in the light slot, one in the dark slot).
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get appearanceHighContrast;

  /// Row label: switch for following the computer's light/dark setting.
  ///
  /// In en, this message translates to:
  /// **'Match my device'**
  String get settingsMatchComputer;

  /// Hint under the match-my-computer switch.
  ///
  /// In en, this message translates to:
  /// **'Light or dark, to match your device.'**
  String get settingsMatchComputerHint;

  /// Caption over the looks used when the computer is light.
  ///
  /// In en, this message translates to:
  /// **'When my device is light'**
  String get settingsWhenLight;

  /// Caption over the looks used when the computer is dark.
  ///
  /// In en, this message translates to:
  /// **'When my device is dark'**
  String get settingsWhenDark;

  /// Screen-reader name for the group of look cards.
  ///
  /// In en, this message translates to:
  /// **'Themes'**
  String get settingsThemeGallery;

  /// Status line while following the computer, which is light.
  ///
  /// In en, this message translates to:
  /// **'Your device is light right now, so Openote shows {name}.'**
  String settingsThemeFollowingLight(String name);

  /// Status line while following the computer, which is dark.
  ///
  /// In en, this message translates to:
  /// **'Your device is dark right now, so Openote shows {name}.'**
  String settingsThemeFollowingDark(String name);

  /// Row label: switch for small seasonal decorations (a hat at Christmas).
  ///
  /// In en, this message translates to:
  /// **'Seasonal decorations'**
  String get settingsFestive;

  /// Theme choice: pale text on a dark page.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Theme choice: dark text on a pale page.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// Title of the settings dialog.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings row label for whether a finger draws.
  ///
  /// In en, this message translates to:
  /// **'Draw with your finger'**
  String get settingsTouchDrawing;

  /// Hint under it. Two fingers mean pan and zoom whatever this is set to.
  ///
  /// In en, this message translates to:
  /// **'Two fingers always pan and zoom.'**
  String get settingsTouchDrawingHint;

  /// Shown after checking, when nothing newer exists.
  ///
  /// In en, this message translates to:
  /// **'You’re up to date ({version}).'**
  String settingsUpToDate(String version);

  /// Row label naming the installed version. Openote is the product name.
  ///
  /// In en, this message translates to:
  /// **'Openote {version}'**
  String settingsVersion(String version);

  /// Row label: reopens the three-step welcome flow.
  ///
  /// In en, this message translates to:
  /// **'Welcome tour'**
  String get settingsWelcomeTour;

  /// Supporting line naming the flow's three steps.
  ///
  /// In en, this message translates to:
  /// **'A short tour of Openote.'**
  String get settingsWelcomeTourHint;

  /// Link opening the release notes in a browser.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get settingsWhatsNew;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Writing and drawing'**
  String get settingsWriting;

  /// Result of a manual sync that found nothing new.
  ///
  /// In en, this message translates to:
  /// **'Up to date.'**
  String get shellAlreadyUpToDate;

  /// Tooltip on the find bar's close button. Esc is the Escape key. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Close ({keys})'**
  String shellCloseEsc(String keys);

  /// Button in the empty state.
  ///
  /// In en, this message translates to:
  /// **'New page'**
  String get shellCreateFirstPage;

  /// Status-bar line in the browser demo, shown instead of the save indicator. One line, resident, never dismissible — see docs/planning/archive/v1.0.2.md §16.
  ///
  /// In en, this message translates to:
  /// **'Demo. Nothing is saved.'**
  String get shellDemoNothingSaved;

  /// Under shellEmptyTitle. Keep the line break.
  ///
  /// In en, this message translates to:
  /// **'Everything you make here lives on your device,\nin an open format you own.'**
  String get shellEmptyBody;

  /// Heading shown when no page is open.
  ///
  /// In en, this message translates to:
  /// **'No pages yet'**
  String get shellEmptyTitle;

  /// Explains how to make a heading. The # is the Markdown character and must stay.
  ///
  /// In en, this message translates to:
  /// **'Start a line with # to make a heading.'**
  String get shellHeadingsHint;

  /// Heading in the links panel: pages that point AT this one.
  ///
  /// In en, this message translates to:
  /// **'Linked from'**
  String get shellLinkedFrom;

  /// Heading in the links panel: pages this one points at.
  ///
  /// In en, this message translates to:
  /// **'Links to'**
  String get shellLinksTo;

  /// Tooltip. Keep the key as typed. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Next match ({keys})'**
  String shellNextMatch(String keys);

  /// Empty state under shellLinkedFrom.
  ///
  /// In en, this message translates to:
  /// **'No pages link here yet.'**
  String get shellNoBacklinks;

  /// Empty state of the page-outline panel.
  ///
  /// In en, this message translates to:
  /// **'No headings on this page.'**
  String get shellNoHeadings;

  /// Empty state under shellLinksTo.
  ///
  /// In en, this message translates to:
  /// **'This page links nowhere yet.'**
  String get shellNoLinks;

  /// Shown in the find bar when the search text is not on the page.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get shellNoMatches;

  /// Empty state of the tags panel.
  ///
  /// In en, this message translates to:
  /// **'No tags in this notebook yet.'**
  String get shellNoTags;

  /// Result of Replace All when the search text was not on the page.
  ///
  /// In en, this message translates to:
  /// **'Nothing replaced.'**
  String get shellNothingReplaced;

  /// Tooltip. Keep the keys as typed. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Previous match ({keys})'**
  String shellPreviousMatch(String keys);

  /// Result of a manual sync.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Received 1 change.} other{Received {count} changes.}}'**
  String shellPulled(int count);

  /// Button: replace the match the caret is on.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get shellReplace;

  /// Button beside Replace: replace every match at once. Short, because it sits in a narrow bar.
  ///
  /// In en, this message translates to:
  /// **'Replace all'**
  String get shellReplaceAll;

  /// Placeholder in the replacement box of the find bar.
  ///
  /// In en, this message translates to:
  /// **'Replace with'**
  String get shellReplaceWith;

  /// Result of Replace All.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Replaced 1 match.} other{Replaced {count} matches.}}'**
  String shellReplaced(int count);

  /// Status-bar text when everything is written. It says nothing about where: the item beside it names the place.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get shellChangesSaved;

  /// Shown while a page is being written to disk.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get shellSaving;

  /// Heading over one tag's group in the tags panel — the tag's name and how many lines carry it.
  ///
  /// In en, this message translates to:
  /// **'{tag}  ({count})'**
  String shellTagGroup(String tag, int count);

  /// Explains what tags are, under shellNoTags. The four words are tag names: keep them consistent with tagTodo, tagImportant, tagQuestion, tagDefinition.
  ///
  /// In en, this message translates to:
  /// **'Tag a line to find it again, study it or give it a due date.'**
  String get shellTagsHint;

  /// Button that asks for the passcode on a locked page.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get shellUnlock;

  /// Right-click menu on a table cell: add an empty column to the left of the cell that was clicked.
  ///
  /// In en, this message translates to:
  /// **'Insert column left'**
  String get tableColumnLeft;

  /// Right-click menu on a table cell: add an empty column to the right of the cell that was clicked.
  ///
  /// In en, this message translates to:
  /// **'Insert column right'**
  String get tableColumnRight;

  /// Right-click menu on a table cell: remove the column the cell is in. Disabled when only one column is left.
  ///
  /// In en, this message translates to:
  /// **'Delete column'**
  String get tableDeleteColumn;

  /// Right-click menu on a table cell: remove the row the cell is in. Disabled when only one row is left.
  ///
  /// In en, this message translates to:
  /// **'Delete row'**
  String get tableDeleteRow;

  /// Right-click menu on a table cell: add an empty row above the cell that was clicked.
  ///
  /// In en, this message translates to:
  /// **'Insert row above'**
  String get tableRowAbove;

  /// Right-click menu on a table cell: add an empty row below the cell that was clicked.
  ///
  /// In en, this message translates to:
  /// **'Insert row below'**
  String get tableRowBelow;

  /// Tag name: a person to get in touch with.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get tagContact;

  /// Tag name: more urgent than Important.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get tagCritical;

  /// The fallback name for a tag with no kind of its own — the generic word.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get tagCustom;

  /// Tag name. Also a flashcard kind — keep it consistent with barDefinitionCard.
  ///
  /// In en, this message translates to:
  /// **'Definition'**
  String get tagDefinition;

  /// Tag name.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get tagIdea;

  /// Tag name.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get tagImportant;

  /// Tag name. Also the front of a flashcard — keep it consistent with barQuestionCard.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get tagQuestion;

  /// Tag name: worth committing to memory.
  ///
  /// In en, this message translates to:
  /// **'Remember'**
  String get tagRemember;

  /// Tag name: something that still has to be done. Title case as a proper label.
  ///
  /// In en, this message translates to:
  /// **'To-do'**
  String get tagTodo;

  /// Setting: a finger always draws, even when a stylus is present. Shown in a small dropdown, so keep it to one word if the language allows.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get touchDrawAlways;

  /// Setting: a finger draws until a stylus is used, then touch moves the page instead so a resting palm cannot mark it.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get touchDrawAuto;

  /// Setting: fingers only move and zoom the page; drawing needs a stylus or the mouse. Shown in a small dropdown — one word if the language allows.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get touchDrawNever;

  /// Title of the update dialog.
  ///
  /// In en, this message translates to:
  /// **'Openote {version} is available'**
  String updateAvailable(String version);

  /// The version the user is running now.
  ///
  /// In en, this message translates to:
  /// **'You have {version}.'**
  String updateYouHave(String version);

  /// Shown while the update is downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get updateDownloading;

  /// Download progress.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String updateDownloadingPercent(int percent);

  /// While and before an update installs.
  ///
  /// In en, this message translates to:
  /// **'Your notes are saved first. Openote then closes, updates and reopens.'**
  String get updateWillRestart;

  /// Shown on Linux and macOS, where Openote cannot install the update itself. Deliberately short: the old wording explained the mechanism and people missed the instruction.
  ///
  /// In en, this message translates to:
  /// **'Download and install it yourself.'**
  String get updateInstallYourself;

  /// Dismisses the update dialog.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get updateNotNow;

  /// Starts the in-app update on Windows.
  ///
  /// In en, this message translates to:
  /// **'Update now'**
  String get updateNow;

  /// Opens openote.org, which offers the right file for the visitor’s system. Carries an open-in-new icon.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get updateDownload;

  /// Row label. A switch: underline grammar and wording in blue, as well as spelling in red.
  ///
  /// In en, this message translates to:
  /// **'Check grammar'**
  String get settingsGrammarCheck;

  /// Row label. A switch: fix small, certain typos when a word is finished, for example teh becomes the.
  ///
  /// In en, this message translates to:
  /// **'Fix small typos'**
  String get settingsAutoCorrect;

  /// Row label. A switch: capitalise the first word of a sentence and a lone i.
  ///
  /// In en, this message translates to:
  /// **'Capitalise sentences'**
  String get settingsAutoCapitalize;

  /// Row label. Which language Openote checks spelling in.
  ///
  /// In en, this message translates to:
  /// **'Spelling language'**
  String get settingsSpellLanguage;

  /// Choice: follow the computer’s language and region. Same words as the theme and interface-language choices.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsSpellLanguageSystem;

  /// Choice: the person writes in a language Openote cannot check yet, so nothing is checked or changed.
  ///
  /// In en, this message translates to:
  /// **'Other language (not checked)'**
  String get settingsSpellLanguageOther;

  /// Choice: Australian English.
  ///
  /// In en, this message translates to:
  /// **'English (Australia)'**
  String get settingsEnglishAU;

  /// Choice: British English.
  ///
  /// In en, this message translates to:
  /// **'English (United Kingdom)'**
  String get settingsEnglishGB;

  /// Choice: American English.
  ///
  /// In en, this message translates to:
  /// **'English (United States)'**
  String get settingsEnglishUS;

  /// Choice: Canadian English.
  ///
  /// In en, this message translates to:
  /// **'English (Canada)'**
  String get settingsEnglishCA;

  /// Choice: Indian English.
  ///
  /// In en, this message translates to:
  /// **'English (India)'**
  String get settingsEnglishIN;

  /// Supporting line under the writing switches. Says plainly that grammar, typo fixes and capitals only work in English for now.
  ///
  /// In en, this message translates to:
  /// **'Grammar, typo fixes and capitals work in English only.'**
  String get settingsWritingEnglishOnly;

  /// Phone only: the name of the first tab at the foot of the screen (writing text). The desktop calls the same tab Home.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get barTabWrite;

  /// Small word under a greyed-out item that this device cannot do yet. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get insertNotYet;

  /// Spoken label (not shown) of the button on the phone that puts the on-screen keyboard away.
  ///
  /// In en, this message translates to:
  /// **'Hide keyboard'**
  String get barHideKeyboard;

  /// Short name of a tile in the phone's Page sheet (under its icon). One word.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get pageSheetBlank;

  /// Short name of a tile in the phone's Page sheet (under its icon). One word.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get pageSheetGrid;

  /// Short name of a tile in the phone's Page sheet (under its icon). One word.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get pageSheetDots;

  /// Short name of a tile in the phone's Page sheet (under its icon). One word.
  ///
  /// In en, this message translates to:
  /// **'Ruled'**
  String get pageSheetRuled;

  /// Short name of a tile in the phone's Page sheet (under its icon). One word.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get pageSheetPaper;

  /// Short name of a tile in the phone's Page sheet (under its icon). One word.
  ///
  /// In en, this message translates to:
  /// **'Canvas'**
  String get pageSheetCanvas;

  /// Short name of a tile in the phone's Page sheet (under its icon). One word.
  ///
  /// In en, this message translates to:
  /// **'Snap'**
  String get pageSheetSnap;

  /// Short name of a tile in the phone's Page sheet (under its icon). One word.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get pageSheetFit;

  /// Shown with a progress mark in place of the section list while a notebook is still being read in, so an empty outline is not mistaken for an empty or broken notebook.
  ///
  /// In en, this message translates to:
  /// **'Opening notebook…'**
  String get navOpening;

  /// Menu item and dialog title: open a notebook that already exists in a folder.
  ///
  /// In en, this message translates to:
  /// **'Open from folder'**
  String get openFolderTitle;

  /// Explains what to choose. Openote then looks inside the chosen folder for notebooks.
  ///
  /// In en, this message translates to:
  /// **'Choose the folder your notebooks are in, such as one in Google Drive, OneDrive or Dropbox.'**
  String get openFolderBody;

  /// Button that opens the system's folder picker.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get openFolderChoose;

  /// Shown when the chosen folder holds no notebook. '.onotebook' is the literal ending of a notebook folder's name; keep it as it is.
  ///
  /// In en, this message translates to:
  /// **'No notebooks there. Choose the folder that holds them, or a notebook’s own folder (ending in .onotebook).'**
  String get openFolderNone;

  /// Progress line while folders are searched for notebooks.
  ///
  /// In en, this message translates to:
  /// **'Looking for notebooks…'**
  String get openFolderLooking;

  /// Progress while a notebook is read from a chosen folder.
  ///
  /// In en, this message translates to:
  /// **'Reading notes…'**
  String get openFolderReading;

  /// Message after a notebook was opened from a folder on a phone or tablet.
  ///
  /// In en, this message translates to:
  /// **'Opened. Pictures load as you reach them.'**
  String get openFolderOpened;

  /// The chosen folder could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that folder. Choose it again and allow access.'**
  String get openFolderUnreadable;

  /// A folder was chosen or handed to Openote that is not a notebook. .onotebook is a file name ending and is not translated.
  ///
  /// In en, this message translates to:
  /// **'That folder isn’t a notebook. Choose one ending in .onotebook.'**
  String get openFolderNotNotebook;

  /// Reading a notebook from a folder failed. {reason} is technical error text.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that notebook. {reason}'**
  String openFolderReadFailed(String reason);

  /// Title of the notice shown when a notebook handed to Openote is missing.
  ///
  /// In en, this message translates to:
  /// **'Notebook not found'**
  String get openNoticeNotFound;

  /// Title of the notice shown when the thing opened is not a notebook.
  ///
  /// In en, this message translates to:
  /// **'Not a notebook'**
  String get openNoticeNotNotebook;

  /// Title of the notice shown when a notebook was copied in.
  ///
  /// In en, this message translates to:
  /// **'Notebook added'**
  String get openNoticeAdded;

  /// Title of the notice shown when a notebook would not open.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open notebook'**
  String get openNoticeFailed;

  /// Reassurance under a notice that a notebook would not open.
  ///
  /// In en, this message translates to:
  /// **'Your other notebooks haven’t changed.'**
  String get openNoticeUntouched;

  /// A notebook will not open because its working file is gone. "Working file" matches nbdLocFile.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open “{title}” because its working file is missing. If it’s on a drive or memory stick, plug that in and try again. Your notes are safe in the notebook folder.'**
  String openMissing(String title);

  /// A notebook will not open, most likely because something else holds its file.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open “{title}”. Another program may be using it, or the disk may be full. Your notes are safe. Try again shortly.'**
  String openBusy(String title);

  /// Under the title "Notebook not found".
  ///
  /// In en, this message translates to:
  /// **'It may have been moved, renamed or deleted.'**
  String get openGone;

  /// A file handed to Openote cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that file. Another program may be using it, or you may not have permission.'**
  String get openUnreadable;

  /// A file handed to Openote is something else.
  ///
  /// In en, this message translates to:
  /// **'That file isn’t an Openote notebook.'**
  String get openNotNotebook;

  /// Someone opened Openote’s working file instead of a notebook. "Working file" matches nbdLocFile.
  ///
  /// In en, this message translates to:
  /// **'That’s a working file, not a notebook. Open the notebook folder instead.'**
  String get openWorkingFile;

  /// A notebook file from elsewhere was copied in.
  ///
  /// In en, this message translates to:
  /// **'A copy of “{title}” is now in your notebooks. Your changes go to the copy, not the file you opened.'**
  String openCopied(String title);

  /// The notebook asked for is the one on screen.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is already open.'**
  String openAlready(String title);

  /// A notebook was opened.
  ///
  /// In en, this message translates to:
  /// **'Opened “{title}”.'**
  String openDone(String title);

  /// The text inside the small file in a notebook folder that opens it when double-clicked. {title} is the notebook name.
  ///
  /// In en, this message translates to:
  /// **'Openote notebook: “{title}”\n\nDouble-click this file to open it.\n\nThe notebook is this whole folder, so keep its files together. To use it on your other devices, keep it in a cloud folder.'**
  String notebookPointerNote(String title);

  /// Shown on a phone just before the system's folder picker opens. 'Use this folder' is the picker's own button label in Android; translate it to match Android in this language.
  ///
  /// In en, this message translates to:
  /// **'Choose the folder your notebooks are in. In Google Drive it’s usually “Openote”. Then tap “Use this folder”.'**
  String get openFolderAndroidHint;

  /// Heading over the list of notebooks found in a folder.
  ///
  /// In en, this message translates to:
  /// **'Notebooks found'**
  String get openFolderFound;

  /// Title of the dialog that puts a passcode on a page or section.
  ///
  /// In en, this message translates to:
  /// **'Lock “{title}”'**
  String protectLockTitle(String title);

  /// Title of the dialog and of the locked page, and the message after locking.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is locked'**
  String protectLockedTitle(String title);

  /// Shown on a locked page, above the Unlock button. "it" is the page.
  ///
  /// In en, this message translates to:
  /// **'Enter the passcode to read it.'**
  String get protectReadHint;

  /// First line of the warning in the lock dialog. Must say plainly that locking hides the page but does not encrypt it.
  ///
  /// In en, this message translates to:
  /// **'Beta: locking hides the page. It doesn’t encrypt it yet.'**
  String get protectBetaHeadline;

  /// The rest of the warning: who can still read a locked page, and that a forgotten passcode is gone for good. The most important sentence to translate exactly.
  ///
  /// In en, this message translates to:
  /// **'Anyone who can open your notebook’s files can still read it. A forgotten passcode can’t be recovered.'**
  String get protectBetaBody;

  /// Label of the passcode field.
  ///
  /// In en, this message translates to:
  /// **'Passcode'**
  String get protectPasscode;

  /// Label of the field where the passcode is typed a second time to confirm it.
  ///
  /// In en, this message translates to:
  /// **'Repeat passcode'**
  String get protectPasscodeAgain;

  /// Heading over the choices of how long an unlock lasts.
  ///
  /// In en, this message translates to:
  /// **'Ask again'**
  String get protectAskAgain;

  /// Menu item and button that puts a passcode on.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get protectLock;

  /// Error under an empty passcode field.
  ///
  /// In en, this message translates to:
  /// **'Enter a passcode.'**
  String get protectEnterPasscode;

  /// Error when the passcode and its confirmation differ.
  ///
  /// In en, this message translates to:
  /// **'The passcodes don’t match.'**
  String get protectMismatch;

  /// Error when the passcode typed to unlock is wrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong passcode.'**
  String get protectWrong;

  /// How long an unlock lasts: ask every time the page is opened.
  ///
  /// In en, this message translates to:
  /// **'Every time'**
  String get protectPolicyAlways;

  /// How long an unlock lasts: ten minutes.
  ///
  /// In en, this message translates to:
  /// **'After 10 minutes'**
  String get protectPolicyTenMinutes;

  /// How long an unlock lasts: one hour.
  ///
  /// In en, this message translates to:
  /// **'After 1 hour'**
  String get protectPolicyOneHour;

  /// How long an unlock lasts: until the app is quit.
  ///
  /// In en, this message translates to:
  /// **'After Openote restarts'**
  String get protectPolicySession;

  /// Title of the dialog that makes a link.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get linkTitleNew;

  /// Title of the dialog when editing an existing link.
  ///
  /// In en, this message translates to:
  /// **'Edit link'**
  String get linkTitleEdit;

  /// Label of the field for the words the link shows.
  ///
  /// In en, this message translates to:
  /// **'Text to show'**
  String get linkTextToShow;

  /// Hint under the words field when nothing was selected before opening the dialog.
  ///
  /// In en, this message translates to:
  /// **'Nothing was selected.'**
  String get linkNothingSelected;

  /// Label of the web address field.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get linkAddress;

  /// Divider above the list of pages the link can point to instead.
  ///
  /// In en, this message translates to:
  /// **'or link to a page'**
  String get linkOrPage;

  /// Button that removes the link and keeps its words.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get linkRemove;

  /// Button that saves a changed link.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get linkUpdate;

  /// Button that adds the new link.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get linkInsert;

  /// Error when the words field is empty.
  ///
  /// In en, this message translates to:
  /// **'Give the link some words to show.'**
  String get linkNeedWords;

  /// Error when the address cannot be opened. Keep the example address as it is.
  ///
  /// In en, this message translates to:
  /// **'Openote can’t open that address. Try one like https://example.com.'**
  String get linkBadAddress;

  /// Why a link could not be made: no cursor in the text.
  ///
  /// In en, this message translates to:
  /// **'Click where the link should go first.'**
  String get linkNoCaret;

  /// Why a link could not be made: the selection runs over more than one line.
  ///
  /// In en, this message translates to:
  /// **'Select words on one line.'**
  String get linkOneLine;

  /// Why a link could not be made: the selection is a picture, table or flashcard.
  ///
  /// In en, this message translates to:
  /// **'Links go on words, not pictures, tables or flashcards.'**
  String get linkOnObject;

  /// Why a link could not be made: the selection is an equation.
  ///
  /// In en, this message translates to:
  /// **'Links can’t go on an equation.'**
  String get linkOnMaths;

  /// Why a link could not be made: the selected words contain square brackets.
  ///
  /// In en, this message translates to:
  /// **'Select words without square brackets.'**
  String get linkBrackets;

  /// Why a link could not be made: the words are already formatted or a link.
  ///
  /// In en, this message translates to:
  /// **'Select plain words, or click inside a link to edit it.'**
  String get linkNested;

  /// Title of the question asked when a link to a file or folder on this device is clicked.
  ///
  /// In en, this message translates to:
  /// **'Open “{name}”?'**
  String fileLinkTitle(String name);

  /// Under the question: the folder the linked file is in.
  ///
  /// In en, this message translates to:
  /// **'From {folder} on this device'**
  String fileLinkFrom(String folder);

  /// Notice when a link to a file is clicked and the file is not there.
  ///
  /// In en, this message translates to:
  /// **'“{name}” isn’t on this device.'**
  String fileLinkMissing(String name);

  /// Said when a link to a program or script is chosen or clicked.
  ///
  /// In en, this message translates to:
  /// **'Links can’t open programs or scripts.'**
  String get fileLinkRuns;

  /// Said in the link dialog when the file chosen is on a network share, which links cannot open.
  ///
  /// In en, this message translates to:
  /// **'Choose something on this device, not on a network.'**
  String get fileLinkNetwork;

  /// Settings switch, Windows: closing the window leaves Openote running.
  ///
  /// In en, this message translates to:
  /// **'Keep running when I close the window'**
  String get settingsKeepRunning;

  /// Under the switch to keep running: what it is for.
  ///
  /// In en, this message translates to:
  /// **'Sync and reminders carry on.'**
  String get settingsKeepRunningHint;

  /// Title of the note shown once, the first time the window is closed with Keep running on.
  ///
  /// In en, this message translates to:
  /// **'Openote is still syncing'**
  String get backgroundTitle;

  /// Body of the note shown once, the first time the window is closed with Keep running on.
  ///
  /// In en, this message translates to:
  /// **'It stays open quietly so your notes and reminders keep working.'**
  String get backgroundBody;

  /// Button on that note: closes Openote and turns Keep running off.
  ///
  /// In en, this message translates to:
  /// **'Close completely'**
  String get backgroundCloseCompletely;

  /// Item in the menu of Openote’s icon beside the clock: closes Openote completely.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get backgroundQuit;

  /// Alerts before calendar events: the menu item and the window’s title.
  ///
  /// In en, this message translates to:
  /// **'Event alerts'**
  String get alertsTitle;

  /// Explains that event types are guessed from event names.
  ///
  /// In en, this message translates to:
  /// **'Openote can alert you before an event. Choose which kinds. It guesses the kind from the event’s name.'**
  String get alertsIntro;

  /// Button that turns on a reminder 10 minutes before classes.
  ///
  /// In en, this message translates to:
  /// **'Alert me 10 minutes before events'**
  String get alertsPreset;

  /// Button that turns every reminder off.
  ///
  /// In en, this message translates to:
  /// **'Turn all off'**
  String get alertsAllOff;

  /// Says reminders only appear while the app is running.
  ///
  /// In en, this message translates to:
  /// **'Alerts only show while Openote is open. Missed ones wait here.'**
  String get alertsWhileRunning;

  /// Reminder choice: when the event starts.
  ///
  /// In en, this message translates to:
  /// **'At start'**
  String get alertsAtStart;

  /// Reminder choice: a number of minutes before the event, kept very short.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String alertsMinutes(int minutes);

  /// A kind of timetable event.
  ///
  /// In en, this message translates to:
  /// **'Lecture'**
  String get eventKindLecture;

  /// A kind of timetable event.
  ///
  /// In en, this message translates to:
  /// **'Tutorial'**
  String get eventKindTutorial;

  /// A kind of timetable event: a lab or practical class.
  ///
  /// In en, this message translates to:
  /// **'Lab / practical'**
  String get eventKindLab;

  /// A kind of timetable event.
  ///
  /// In en, this message translates to:
  /// **'Workshop'**
  String get eventKindWorkshop;

  /// A kind of timetable event.
  ///
  /// In en, this message translates to:
  /// **'Seminar'**
  String get eventKindSeminar;

  /// A kind of timetable event: an exam or test.
  ///
  /// In en, this message translates to:
  /// **'Exam / test'**
  String get eventKindExam;

  /// A kind of timetable event.
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get eventKindMeeting;

  /// Every timetable event that is none of the other kinds.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get eventKindOther;

  /// Button that closes a message after reading it.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// Status bar: a pasted or dropped picture or file could not be saved. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add that'**
  String get saveProblemNotAddedShort;

  /// Why a pasted or dropped picture or file is not in the notebook, and what to check.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save that picture or file, so it isn’t in your notebook. Check the disk isn’t full or read-only, then add it again.'**
  String get saveProblemNotAdded;

  /// Status bar on a phone: changes are not in the shared Drive folder yet. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Not on Drive yet'**
  String get saveProblemNotOnDriveShort;

  /// Status bar: notes were saved but the notebook history was not updated. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Saved, but not synced'**
  String get saveProblemNotRecordedShort;

  /// Notes were saved, but the history other devices and backups read from was not updated.
  ///
  /// In en, this message translates to:
  /// **'Your notes are saved, but other devices and backups may fall behind. Nothing is lost.\n\nCheck the disk isn’t full or read-only, and that your cloud app has finished. Openote tries again each time you save.'**
  String get saveProblemNotRecorded;

  /// Status bar: a page could not be saved and the changes are only in memory. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save this page'**
  String get saveProblemPageShort;

  /// A page could not be saved; what happens when the window is closed, and what to check.
  ///
  /// In en, this message translates to:
  /// **'Your changes are still on screen. Check the disk isn’t full and no other program has the notebook open. Openote tries again when you type.\n\nIf you close Openote, it stays open once. Close it again and these changes are lost.'**
  String get saveProblemPage;

  /// Status bar: some pictures could not be found anywhere. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Some pictures may be missing'**
  String get saveProblemPicturesShort;

  /// Some pictures could not be found on this computer; count is how many.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 picture or drawing can’t be found on this device, so it shows blank. It returns if another device syncs it, or if you add it again.\n\nCheck the disk isn’t full or read-only, then reopen the notebook.} other{{count} pictures or drawings can’t be found on this device, so they show blank. They return if another device syncs them, or if you add them again.\n\nCheck the disk isn’t full or read-only, then reopen the notebook.}}'**
  String saveProblemPictures(int count);

  /// Status bar: the list of notebooks is locked by something else. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Notebook list is read-only'**
  String get saveProblemListLockedShort;

  /// Status bar: the notebook is read-only because a newer version of the app changed it. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Read-only. Update Openote'**
  String get saveProblemNewerShort;

  /// Explains why a notebook made by a newer version of the app can be read but not changed.
  ///
  /// In en, this message translates to:
  /// **'A newer Openote changed this notebook. Your notes are safe, but anything you type now isn’t kept.\n\nUpdate Openote to edit it.'**
  String get saveProblemNewer;

  /// Status bar: the list of notebooks and settings could not be saved. Keep it short.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your notebook list'**
  String get saveProblemListShort;

  /// The list of notebooks and settings could not be saved, and what to do.
  ///
  /// In en, this message translates to:
  /// **'Your notebook list and settings aren’t saved. Check the disk. If you close Openote, it stays open once.'**
  String get saveProblemList;

  /// Title of the dialog that lets AI helpers reach the notes.
  ///
  /// In en, this message translates to:
  /// **'AI access'**
  String get mcpTitle;

  /// What turning on AI access does and its limits.
  ///
  /// In en, this message translates to:
  /// **'Let an AI helper such as Claude read and search your notes, quiz you and make flashcards. It works only on this device while Openote is open. Undo reverses anything it adds.'**
  String get mcpIntro;

  /// What a passcode does and does not keep from AI tools.
  ///
  /// In en, this message translates to:
  /// **'AI helpers can’t see or change anything with a passcode, even while it’s unlocked. A tool that can open files on your device could still read it.'**
  String get mcpPasscodeNote;

  /// AI access could not start. The reason is under Details (advanced).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start AI access.'**
  String get mcpCouldNotStart;

  /// Status line: the AI access server is running; lastUsed is a sentence about when it was last used.
  ///
  /// In en, this message translates to:
  /// **'Ready. {lastUsed}'**
  String mcpReady(String lastUsed);

  /// Status: no AI helper has made a request yet.
  ///
  /// In en, this message translates to:
  /// **'No AI helper has used it since Openote opened.'**
  String get mcpNeverUsed;

  /// Status: an AI helper made a request under a minute ago.
  ///
  /// In en, this message translates to:
  /// **'Last used by an AI helper just now.'**
  String get mcpUsedJustNow;

  /// Status: when an AI helper last made a request, in minutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{Last used by an AI helper 1 minute ago.} other{Last used by an AI helper {minutes} minutes ago.}}'**
  String mcpUsedMinutesAgo(int minutes);

  /// Status: when an AI helper last made a request, in hours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{Last used by an AI helper 1 hour ago.} other{Last used by an AI helper {hours} hours ago.}}'**
  String mcpUsedHoursAgo(int hours);

  /// Status: the last request was more than a day ago.
  ///
  /// In en, this message translates to:
  /// **'Last used by an AI helper more than a day ago.'**
  String get mcpUsedOverADay;

  /// AI helpers only look for the app when they start.
  ///
  /// In en, this message translates to:
  /// **'If your AI helper is already open, restart it.'**
  String get mcpRestartHint;

  /// Button for an AI tool that is already set up; name is the tool, such as Claude Code.
  ///
  /// In en, this message translates to:
  /// **'{name} is set up'**
  String mcpClientIsSetUp(String name);

  /// Button that sets up an AI tool; name is the tool, such as Claude Code.
  ///
  /// In en, this message translates to:
  /// **'Set up {name}'**
  String mcpSetUpClient(String name);

  /// The Claude desktop app, as named on a button.
  ///
  /// In en, this message translates to:
  /// **'Claude app'**
  String get mcpClaudeApp;

  /// The ChatGPT desktop app, as named on a button.
  ///
  /// In en, this message translates to:
  /// **'ChatGPT app'**
  String get mcpChatGptApp;

  /// Why the ChatGPT and Gemini websites cannot be connected.
  ///
  /// In en, this message translates to:
  /// **'The ChatGPT and Gemini websites can’t connect, as they can’t reach your device. Use their apps or command-line tools.'**
  String get mcpWebsiteNote;

  /// Button that copies the server address.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get mcpCopyAddress;

  /// Button that copies the connection settings.
  ///
  /// In en, this message translates to:
  /// **'Copy configuration'**
  String get mcpCopyConfiguration;

  /// Folded section for connecting other AI tools by hand.
  ///
  /// In en, this message translates to:
  /// **'Other AI tools (advanced)'**
  String get mcpOtherTools;

  /// Explains MCP and that the key is a password.
  ///
  /// In en, this message translates to:
  /// **'Any tool that supports MCP can connect. The key is a password, so only paste it into tools you trust.'**
  String get mcpOtherToolsBody;

  /// The port the server listens on. port is a number shown as is.
  ///
  /// In en, this message translates to:
  /// **'Listening on port {port}, on this device only.'**
  String mcpListening(String port);

  /// The server is not listening.
  ///
  /// In en, this message translates to:
  /// **'Not listening.'**
  String get mcpNotListening;

  /// Introduces a command to run in a terminal.
  ///
  /// In en, this message translates to:
  /// **'For command-line tools, run once:'**
  String get mcpCliIntro;

  /// Button that copies the terminal command.
  ///
  /// In en, this message translates to:
  /// **'Copy command'**
  String get mcpCopyCommand;

  /// Toast after copying: the key is a password.
  ///
  /// In en, this message translates to:
  /// **'Copied. It holds a password, so only paste it into your own tools.'**
  String get mcpCopied;

  /// Setting up ChatGPT failed because its settings file was not understood.
  ///
  /// In en, this message translates to:
  /// **'ChatGPT’s settings file wasn’t changed. Copy the configuration under Advanced and add it yourself.'**
  String get mcpChatGptUnparsable;

  /// The connection could not be saved. The reason is under Details (advanced).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the connection.'**
  String get mcpSaveFailed;

  /// ChatGPT was set up; what to do next.
  ///
  /// In en, this message translates to:
  /// **'Set up. Restart the ChatGPT app.'**
  String get mcpChatGptSetUp;

  /// Settings saved, but ChatGPT is not installed yet.
  ///
  /// In en, this message translates to:
  /// **'Saved. It connects once the ChatGPT app or Codex is installed.'**
  String get mcpChatGptSavedOnly;

  /// Setting up an AI tool failed because its settings file could not be read; name is the tool.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read {name}’s settings file, so it wasn’t changed. Use the details under Advanced.'**
  String mcpClientUnreadable(String name);

  /// An AI tool was set up; what to do next. name is the tool. The quoted example is something to ask it.
  ///
  /// In en, this message translates to:
  /// **'Set up. Restart {name} if it’s open, then try “quiz me on what I wrote this week”.'**
  String mcpClientSetUp(String name);

  /// Settings saved, but the AI tool is not installed yet; name is the tool.
  ///
  /// In en, this message translates to:
  /// **'{name} doesn’t seem to be installed. It connects once it is.'**
  String mcpClientNotInstalled(String name);

  /// A review interval that is due immediately, on a grade button.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get timeNow;

  /// A short interval in minutes on a grade button, e.g. 10m. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'{n}m'**
  String timeMinutesShort(String n);

  /// A short interval in hours, e.g. 5h. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'{n}h'**
  String timeHoursShort(String n);

  /// A short interval in days, e.g. 3d. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'{n}d'**
  String timeDaysShort(String n);

  /// A short interval in months, e.g. 2mo. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'{n}mo'**
  String timeMonthsShort(String n);

  /// A short interval in years, e.g. 1.5y. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'{n}y'**
  String timeYearsShort(String n);

  /// Exam countdown: the exam is today.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get countdownToday;

  /// Exam countdown: the exam is tomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get countdownTomorrow;

  /// Exam countdown: the exam was yesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get countdownYesterday;

  /// Exam countdown: days left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String countdownDays(int count);

  /// Exam countdown: how long ago the exam was.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String countdownDaysAgo(int count);

  /// Exam countdown: the exam was more than two weeks ago.
  ///
  /// In en, this message translates to:
  /// **'passed'**
  String get countdownPassed;

  /// The twelve short month names, January to December, separated by commas with no spaces.
  ///
  /// In en, this message translates to:
  /// **'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec'**
  String get monthsShort;

  /// A short date in this year: day is a number, month a short month name.
  ///
  /// In en, this message translates to:
  /// **'{day} {month}'**
  String dateDayMonth(String day, String month);

  /// A short date in another year.
  ///
  /// In en, this message translates to:
  /// **'{day} {month} {year}'**
  String dateDayMonthYear(String day, String month, String year);

  /// Flashcard grade: not remembered.
  ///
  /// In en, this message translates to:
  /// **'Again'**
  String get gradeAgain;

  /// Flashcard grade: remembered with difficulty.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get gradeHard;

  /// Flashcard grade: remembered.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get gradeGood;

  /// Flashcard grade: remembered easily.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get gradeEasy;

  /// Which cards to study: the open page.
  ///
  /// In en, this message translates to:
  /// **'This page'**
  String get deckThisPage;

  /// Which cards to study: the open section.
  ///
  /// In en, this message translates to:
  /// **'This section'**
  String get deckThisSection;

  /// Which cards to study: the whole notebook.
  ///
  /// In en, this message translates to:
  /// **'Whole notebook'**
  String get deckWholeNotebook;

  /// File type name in the save dialog.
  ///
  /// In en, this message translates to:
  /// **'Anki text'**
  String get studyAnkiText;

  /// Toast after exporting flashcards for the Anki app.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Exported 1 flashcard. In Anki, choose File ▸ Import.} other{Exported {count} flashcards. In Anki, choose File ▸ Import.}}'**
  String studyExported(int count);

  /// Title of the dialog that resets the review schedule.
  ///
  /// In en, this message translates to:
  /// **'Reset schedule?'**
  String get studyForgetTitle;

  /// What resetting does; scope is page, section or notebook.
  ///
  /// In en, this message translates to:
  /// **'{scope, select, page{Every flashcard on this page becomes new again. Your notes don’t change.} section{Every flashcard in this section becomes new again. Your notes don’t change.} other{Every flashcard in the whole notebook becomes new again. Your notes don’t change.}}'**
  String studyForgetBody(String scope);

  /// Button that resets the review schedule.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get studyForget;

  /// Toast after resetting cards.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Reset 1 flashcard.} other{Reset {count} flashcards.}}'**
  String studyResetCards(int count);

  /// Button that ends a review session.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get studyEnd;

  /// Tooltip of the study panel menu.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get studyDeckActions;

  /// Menu item: export cards for Anki.
  ///
  /// In en, this message translates to:
  /// **'Export to Anki'**
  String get studyExportAnki;

  /// Menu item: set the exam date.
  ///
  /// In en, this message translates to:
  /// **'Set deadline'**
  String get studySetDeadline;

  /// Menu item: change the exam date.
  ///
  /// In en, this message translates to:
  /// **'Change deadline'**
  String get studyChangeDeadline;

  /// Menu item and tooltip: remove the exam date.
  ///
  /// In en, this message translates to:
  /// **'Remove deadline'**
  String get studyRemoveDeadline;

  /// Menu item: reset the review schedule.
  ///
  /// In en, this message translates to:
  /// **'Reset schedule'**
  String get studyForgetSchedule;

  /// Shown after a large number: how many cards are due.
  ///
  /// In en, this message translates to:
  /// **'due'**
  String get studyDue;

  /// How many cards a deck has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flashcard} other{{count} flashcards}}'**
  String studyCards(int count);

  /// How many cards have never been seen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} new}}'**
  String studyNew(int count);

  /// Study panel button: study the flashcards that are due (the count is shown above it).
  ///
  /// In en, this message translates to:
  /// **'Recap'**
  String get studyReview;

  /// Nothing is due.
  ///
  /// In en, this message translates to:
  /// **'All caught up.'**
  String get studyAllCaughtUp;

  /// Nothing is due; delay is when the next card is, e.g. 3h.
  ///
  /// In en, this message translates to:
  /// **'All caught up. Next flashcard in {delay}.'**
  String studyAllCaughtUpNext(String delay);

  /// Study panel button: go through every flashcard without changing the schedule.
  ///
  /// In en, this message translates to:
  /// **'Practise all'**
  String get studyPracticeAll;

  /// Under the practice button.
  ///
  /// In en, this message translates to:
  /// **'Practice doesn’t change your schedule.'**
  String get studyPracticeNote;

  /// Banner action: study the section with the next exam.
  ///
  /// In en, this message translates to:
  /// **'Recap this section'**
  String get studyThisSection;

  /// Banner title: the exam, then when it is (a date or a countdown).
  ///
  /// In en, this message translates to:
  /// **'Deadline {when}'**
  String studyDeadlineWhen(String when);

  /// After the exam has passed.
  ///
  /// In en, this message translates to:
  /// **'These flashcards keep their schedule.'**
  String get studyKeepSchedule;

  /// Exam is today and every card has been seen.
  ///
  /// In en, this message translates to:
  /// **'All flashcards seen. Good luck.'**
  String get studyDeadlineGoodLuck;

  /// Exam is today; how many cards were never seen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} you haven\'t seen yet.}}'**
  String studyDeadlineUnseenToday(int count);

  /// Every card has been seen before the exam.
  ///
  /// In en, this message translates to:
  /// **'All {count} seen. Keep going.'**
  String studyAllSeen(String count);

  /// How many new cards to learn per day to finish before the exam.
  ///
  /// In en, this message translates to:
  /// **'{count} to learn. {perDay} a day gets through them.'**
  String studyToLearn(String count, String perDay);

  /// Banner title: the exam is today.
  ///
  /// In en, this message translates to:
  /// **'Deadline today'**
  String get studyDeadlineToday;

  /// Study panel heading, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get studySeen;

  /// Progress: n of total.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total}'**
  String studyNOfM(String n, String total);

  /// Button: add an exam date.
  ///
  /// In en, this message translates to:
  /// **'Add deadline'**
  String get studyAddDeadline;

  /// How many cards were reviewed today.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} studied today}}'**
  String studyReviewedToday(int count);

  /// No cards reviewed today.
  ///
  /// In en, this message translates to:
  /// **'Nothing studied today'**
  String get studyNothingToday;

  /// A run of days with reviews that ends unless the person reviews today.
  ///
  /// In en, this message translates to:
  /// **'{days}-day streak. Recap today to keep it.'**
  String studyStreakAtRisk(String days);

  /// A run of days with reviews, and how many today.
  ///
  /// In en, this message translates to:
  /// **'{days}-day streak · {today} today'**
  String studyStreak(String days, String today);

  /// Tooltip of the activity bars.
  ///
  /// In en, this message translates to:
  /// **'Flashcards recapped in the last {days} days'**
  String studyActivityTip(String days);

  /// Label of the deck picker.
  ///
  /// In en, this message translates to:
  /// **'Deck'**
  String get studyDeck;

  /// The deck has no cards.
  ///
  /// In en, this message translates to:
  /// **'No flashcards yet.'**
  String get studyNoCards;

  /// How to make a question card.
  ///
  /// In en, this message translates to:
  /// **'Tag a line Question. Indent the answer below it.'**
  String get studyRecipeQuestion;

  /// How to make a definition card.
  ///
  /// In en, this message translates to:
  /// **'Tag a line Definition, written as “term — meaning”.'**
  String get studyRecipeDefinition;

  /// How to make a fill-in-the-blank card.
  ///
  /// In en, this message translates to:
  /// **'Or highlight part of a tagged line to blank it out.'**
  String get studyRecipeCloze;

  /// Explains that cards come from the notes.
  ///
  /// In en, this message translates to:
  /// **'Edit the note and its flashcard changes too.'**
  String get studyCardsAreNotes;

  /// Session summary title.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Recapped 1 flashcard.} other{Recapped {count} flashcards.}}'**
  String studyReviewedCards(int count);

  /// Session summary: cards still due.
  ///
  /// In en, this message translates to:
  /// **'{count} still due in this deck.'**
  String studyStillDue(String count);

  /// Session summary: nothing else is due.
  ///
  /// In en, this message translates to:
  /// **'Nothing else due.'**
  String get studyNothingElseDue;

  /// Session summary: when the next card is due.
  ///
  /// In en, this message translates to:
  /// **'Next flashcard in {delay}.'**
  String studyNextCardIn(String delay);

  /// Session summary: cards graded Again.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 needs another look.} other{{count} need another look.}}'**
  String studyNeedAnotherLook(int count);

  /// Session summary: the exam is today.
  ///
  /// In en, this message translates to:
  /// **'Deadline today.'**
  String get studyDeadlineTodayDot;

  /// Session summary: time left before the exam.
  ///
  /// In en, this message translates to:
  /// **'{countdown} until the deadline.'**
  String studyUntilDeadline(String countdown);

  /// Session summary: time left and cards never seen.
  ///
  /// In en, this message translates to:
  /// **'{countdown} until the deadline · {count} still unseen.'**
  String studyUntilDeadlineUnseen(String countdown, String count);

  /// Button: review the cards graded Again.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Recap that one again} other{Recap those again}}'**
  String studyReviewAgain(int count);

  /// End of a round: carry on with the flashcards still due.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get studyKeepGoing;

  /// Badge while practising (the schedule does not change), shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get studyPracticeBadge;

  /// Button that reveals the answer.
  ///
  /// In en, this message translates to:
  /// **'Show answer'**
  String get studyShowAnswer;

  /// Tooltip: open the note the card came from.
  ///
  /// In en, this message translates to:
  /// **'Open note'**
  String get studyOpenNote;

  /// Placeholder where the answer will appear.
  ///
  /// In en, this message translates to:
  /// **'Answer hidden'**
  String get studyAnswerHidden;

  /// Heading over a flashcard’s answer while studying, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get studyAnswer;

  /// A flashcard’s question side, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get cardQuestion;

  /// A flashcard’s answer side, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get cardAnswer;

  /// Shown on a flashcard whose question has not been written.
  ///
  /// In en, this message translates to:
  /// **'No question yet'**
  String get cardNoQuestion;

  /// Shown on a flashcard whose answer has not been written, on the page and in Study.
  ///
  /// In en, this message translates to:
  /// **'No answer yet'**
  String get cardNoAnswer;

  /// Faint hint in an empty flashcard question while it is being written.
  ///
  /// In en, this message translates to:
  /// **'Type the question'**
  String get cardTypeQuestion;

  /// Faint hint in an empty flashcard answer while it is being written.
  ///
  /// In en, this message translates to:
  /// **'Type the answer'**
  String get cardTypeAnswer;

  /// Screen-reader name of the pencil on a flashcard that opens the side showing for writing.
  ///
  /// In en, this message translates to:
  /// **'Edit this side'**
  String get cardEditSide;

  /// Heading over a fill-in-the-blank flashcard, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Fill in the blank'**
  String get studyFillBlank;

  /// Section menu row: the exam date and countdown.
  ///
  /// In en, this message translates to:
  /// **'Deadline {when} · {countdown}'**
  String studyDeadlineMenu(String when, String countdown);

  /// Title of the exam date dialog and the date picker.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get deadlineTitle;

  /// Title of the exam date dialog for a named section.
  ///
  /// In en, this message translates to:
  /// **'Deadline: {section}'**
  String deadlineTitleFor(String section);

  /// Toast after removing an exam date.
  ///
  /// In en, this message translates to:
  /// **'Removed the deadline ({date}).'**
  String deadlineRemoved(String date);

  /// Date picker confirm button.
  ///
  /// In en, this message translates to:
  /// **'Use this date'**
  String get examUseDate;

  /// Time picker heading.
  ///
  /// In en, this message translates to:
  /// **'What time does it start?'**
  String get examWhatTime;

  /// Label of the date field.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get examDate;

  /// Button: add a start time.
  ///
  /// In en, this message translates to:
  /// **'Add a start time'**
  String get examAddTime;

  /// Label of the start time field.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get examStarts;

  /// Tooltip: remove the start time.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get examNoTime;

  /// Why a start time is optional.
  ///
  /// In en, this message translates to:
  /// **'Optional.'**
  String get examTimeOptional;

  /// What a start time is used for.
  ///
  /// In en, this message translates to:
  /// **'Shown on the day.'**
  String get examShownOnDay;

  /// Button that saves the exam date.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get examSet;

  /// The seven short weekday names, Monday to Sunday, separated by commas with no spaces.
  ///
  /// In en, this message translates to:
  /// **'Mon,Tue,Wed,Thu,Fri,Sat,Sun'**
  String get weekdaysShort;

  /// One-letter weekday headings for a month grid, Monday to Sunday, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'M,T,W,T,F,S,S'**
  String get weekdayInitials;

  /// A heading date: weekday and month are short names, day a number.
  ///
  /// In en, this message translates to:
  /// **'{weekday} {day} {month}'**
  String dateDayFull(String weekday, String day, String month);

  /// The month grid heading.
  ///
  /// In en, this message translates to:
  /// **'{month} {year}'**
  String planMonthYear(String month, String year);

  /// How far off a dated item is, in days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 day} other{in {count} days}}'**
  String whenInDays(int count);

  /// Planner heading: late items.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get agendaOverdue;

  /// Planner heading.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get agendaToday;

  /// Planner heading.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get agendaTomorrow;

  /// Planner heading: the rest of the next seven days.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get agendaThisWeek;

  /// Planner heading.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get agendaLater;

  /// Planner heading: finished items.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get agendaDone;

  /// Tooltip: switch from the month grid to the list.
  ///
  /// In en, this message translates to:
  /// **'Show list'**
  String get planShowList;

  /// Tooltip: show the month grid.
  ///
  /// In en, this message translates to:
  /// **'Show month'**
  String get planShowMonth;

  /// Banner: reminders that came due while the app was closed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reminder while you were away} other{{count} reminders while you were away}}'**
  String planRemindersAway(int count);

  /// Banner: reminders that are due now.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A reminder} other{{count} reminders}}'**
  String planRemindersHeading(int count);

  /// Tooltip: dismiss every reminder in the banner.
  ///
  /// In en, this message translates to:
  /// **'Mark all done'**
  String get planDoneAll;

  /// The timetable could not be refreshed; error is technical.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update the calendar, so the last copy is shown. {error}'**
  String planTimetableError(String error);

  /// Link to notes about what could not be read from the calendar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 calendar problem} other{{count} calendar problems}}'**
  String planCalendarNotes(int count);

  /// Link: leave the picked day and show everything.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get planShowAll;

  /// Nothing on the picked day.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this day.'**
  String get planNothingOnDay;

  /// Tooltip: dismiss this reminder.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get planDoneReminder;

  /// The planner has nothing in it.
  ///
  /// In en, this message translates to:
  /// **'Nothing dated yet.'**
  String get planEmptyHeadline;

  /// What shows up in the planner.
  ///
  /// In en, this message translates to:
  /// **'Deadlines, reminders and calendar events show here.'**
  String get planEmptyBody;

  /// Action: add a reminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get planAddReminder;

  /// Add a calendar to the planner: the button, the menu item and the window’s title.
  ///
  /// In en, this message translates to:
  /// **'Add calendar'**
  String get planSubscribe;

  /// Tooltip of the add menu.
  ///
  /// In en, this message translates to:
  /// **'Add date'**
  String get planAddDate;

  /// A reminder: the menu item, and a reminder row’s name when it has no words.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get planMenuReminder;

  /// Add menu item.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get planMenuDeadline;

  /// Add menu item: give a tagged line on this page a due date.
  ///
  /// In en, this message translates to:
  /// **'Due date on this page'**
  String get planMenuTask;

  /// Tooltip of the settings menu.
  ///
  /// In en, this message translates to:
  /// **'Planner settings'**
  String get planSettings;

  /// Settings menu item.
  ///
  /// In en, this message translates to:
  /// **'Change calendar'**
  String get planChangeTimetable;

  /// Settings menu item.
  ///
  /// In en, this message translates to:
  /// **'Remove calendar'**
  String get planRemoveTimetable;

  /// Name for a timetable that has none of its own.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get planTimetable;

  /// Tooltip: the timetable failed to refresh; click to try again.
  ///
  /// In en, this message translates to:
  /// **'{name}: {error}. Refresh'**
  String planRefreshError(String name, String error);

  /// Tooltip: refresh the timetable.
  ///
  /// In en, this message translates to:
  /// **'Refresh {name}'**
  String planRefresh(String name);

  /// Tooltip: refresh the timetable; when is how long ago it was fetched.
  ///
  /// In en, this message translates to:
  /// **'Refresh {name} (updated {when})'**
  String planRefreshUpdated(String name, String when);

  /// Row menu item.
  ///
  /// In en, this message translates to:
  /// **'Move to today'**
  String get planMoveToday;

  /// Row menu item.
  ///
  /// In en, this message translates to:
  /// **'Move to tomorrow'**
  String get planMoveTomorrow;

  /// Row menu item: move the date a week later.
  ///
  /// In en, this message translates to:
  /// **'Move a week later'**
  String get planMoveWeek;

  /// Row menu item.
  ///
  /// In en, this message translates to:
  /// **'Delete reminder'**
  String get planDeleteReminder;

  /// Row menu item.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get planClearDate;

  /// Row menu: a calendar row cannot be changed.
  ///
  /// In en, this message translates to:
  /// **'From your calendar. Read-only.'**
  String get planReadOnly;

  /// Dialog title: choose the section for an exam date.
  ///
  /// In en, this message translates to:
  /// **'Which section?'**
  String get planWhichSection;

  /// Toast: no tagged line to give a due date to.
  ///
  /// In en, this message translates to:
  /// **'Tag a line on this page first.'**
  String get planTagFirst;

  /// Dialog title: choose the tagged line to date.
  ///
  /// In en, this message translates to:
  /// **'Which line gets the due date?'**
  String get planWhichLine;

  /// A tagged line with no text.
  ///
  /// In en, this message translates to:
  /// **'Empty line'**
  String get planEmptyLine;

  /// Date picker heading.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get planDueDate;

  /// Toast after setting a reminder: time is a clock time, when is today, tomorrow or in N days.
  ///
  /// In en, this message translates to:
  /// **'Reminder set for {time} {when}.'**
  String planReminderSet(String time, String when);

  /// Toast after subscribing.
  ///
  /// In en, this message translates to:
  /// **'Calendar added.'**
  String get planTimetableAdded;

  /// Toast: the calendar address did not work.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load that calendar. {error}'**
  String planCouldNotLoad(String error);

  /// Parts of a calendar file that could not be read exactly: the menu item and the window’s title.
  ///
  /// In en, this message translates to:
  /// **'Calendar problems'**
  String get planAboutCalendar;

  /// Explains the notes about a calendar.
  ///
  /// In en, this message translates to:
  /// **'These parts couldn’t be read exactly. Times are in this device’s time zone.'**
  String get planAboutCalendarBody;

  /// Date picker heading.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get planPickDate;

  /// Tooltip of the snooze menu.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get planSnooze;

  /// Snooze choice.
  ///
  /// In en, this message translates to:
  /// **'10 minutes'**
  String get planSnooze10;

  /// Snooze choice.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get planSnoozeHour;

  /// Snooze choice.
  ///
  /// In en, this message translates to:
  /// **'3 hours'**
  String get planSnooze3Hours;

  /// Snooze choice.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get planSnoozeTomorrow;

  /// Reminder dialog title and button.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get planRemindMe;

  /// Example reminder text in the empty field.
  ///
  /// In en, this message translates to:
  /// **'Come back to the proof of 2.7'**
  String get planReminderHint;

  /// Reminder preset.
  ///
  /// In en, this message translates to:
  /// **'In 30 min'**
  String get planIn30;

  /// Reminder preset.
  ///
  /// In en, this message translates to:
  /// **'In 1 hour'**
  String get planInHour;

  /// Reminder preset.
  ///
  /// In en, this message translates to:
  /// **'This evening'**
  String get planThisEvening;

  /// Reminder preset.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow morning'**
  String get planTomorrowMorning;

  /// Reminders only interrupt while the app is open.
  ///
  /// In en, this message translates to:
  /// **'Reminders show while Openote is open. A missed one waits for you.'**
  String get planNudgeNote;

  /// Where to find a calendar address.
  ///
  /// In en, this message translates to:
  /// **'Paste your calendar’s private address, from Google Calendar, Outlook, Apple Calendar or anywhere else. It usually ends in .ics. No sign-in needed.'**
  String get planSubscribeBody;

  /// The timetable is never written to.
  ///
  /// In en, this message translates to:
  /// **'Openote only reads your calendar. It never changes it.'**
  String get planReadOnlyNote;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get planSubscribeButton;

  /// Small label: the event happening now. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get planNow;

  /// Small label: the next event. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get planNext;

  /// Small label: the event after the current one. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'Then'**
  String get planThen;

  /// An event with no name.
  ///
  /// In en, this message translates to:
  /// **'Untitled event'**
  String get planUntitledEvent;

  /// Button: join an online class; provider is e.g. Zoom.
  ///
  /// In en, this message translates to:
  /// **'Join {provider}'**
  String planJoin(String provider);

  /// An event starts soon.
  ///
  /// In en, this message translates to:
  /// **'in {minutes} min'**
  String planInMinutes(String minutes);

  /// An event starts at a clock time.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String planAtTime(String time);

  /// An event in progress ends at a clock time.
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String planUntil(String time);

  /// Toast.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open that link: {url}'**
  String planCouldNotOpenLink(String url);

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get planPrevMonth;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get planNextMonth;

  /// How many alerts are waiting.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String alertWaiting(String count);

  /// Alerts waiting, and how many are hidden below.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting · {hidden} more below'**
  String alertWaitingMore(String count, String hidden);

  /// Alerts that came due while the app was closed.
  ///
  /// In en, this message translates to:
  /// **'{count} while you were away'**
  String alertWhileAway(String count);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Dismiss all'**
  String get alertDismissAll;

  /// Tooltip.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get alertDismiss;

  /// An event is starting now.
  ///
  /// In en, this message translates to:
  /// **'starting now'**
  String get alertStartingNow;

  /// An event starts in some minutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 minute} other{in {count} minutes}}'**
  String alertInMinutes(int count);

  /// A reminder that fired late: when it was due.
  ///
  /// In en, this message translates to:
  /// **'Was due at {time}'**
  String alertWasDue(String time);

  /// Title of the question asked before any code block runs.
  ///
  /// In en, this message translates to:
  /// **'Run this code?'**
  String get runWarningTitle;

  /// The warning before running code: it is not fully sandboxed, so only run code you trust.
  ///
  /// In en, this message translates to:
  /// **'Code runs on your device, and Openote can’t fully contain it. Only run code you trust.'**
  String get runWarningBody;

  /// Button that goes ahead and runs the code.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get runWarningRun;

  /// Button that cancels; the default answer.
  ///
  /// In en, this message translates to:
  /// **'Don\'t run'**
  String get runWarningDontRun;

  /// Tick box: stop asking before every run.
  ///
  /// In en, this message translates to:
  /// **'Don\'t show this again'**
  String get runWarningDontShow;

  /// Shown in the study panel while the notebook's cards are being brought up to date.
  ///
  /// In en, this message translates to:
  /// **'Getting flashcards ready…'**
  String get studyGettingReady;

  /// Why the wait is short and happens once.
  ///
  /// In en, this message translates to:
  /// **'This happens once and takes a moment.'**
  String get studyGettingReadyNote;

  /// A time that has only just passed, used inside sentences such as "Checked {when}."
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get agoJustNow;

  /// A time a few seconds in the past, used inside sentences such as "Checked {when}."
  ///
  /// In en, this message translates to:
  /// **'{n} s ago'**
  String agoSeconds(int n);

  /// A time some minutes in the past, used inside sentences such as "Checked {when}."
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String agoMinutes(int n);

  /// A time some hours in the past, used inside sentences such as "Checked {when}."
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String agoHours(int n);

  /// A file size in bytes. {n} is already formatted for the language.
  ///
  /// In en, this message translates to:
  /// **'{n} B'**
  String sizeBytes(String n);

  /// A file size in kilobytes. {n} is already formatted for the language.
  ///
  /// In en, this message translates to:
  /// **'{n} KB'**
  String sizeKB(String n);

  /// A file size in megabytes. {n} is already formatted for the language.
  ///
  /// In en, this message translates to:
  /// **'{n} MB'**
  String sizeMB(String n);

  /// A file size in gigabytes. {n} is already formatted for the language.
  ///
  /// In en, this message translates to:
  /// **'{n} GB'**
  String sizeGB(String n);

  /// A toolbar badge when there are more than {count} items (it is always 9): "9+".
  ///
  /// In en, this message translates to:
  /// **'{count}+'**
  String barBadgeOverflow(int count);

  /// Notice after a notebook was moved into a synced folder. {path} is a folder path.
  ///
  /// In en, this message translates to:
  /// **'Notebook moved to {path}. Open it from there on your other devices.'**
  String syncMovedToast(String path);

  /// Title of the message shown after moving a notebook into a cloud folder that needs an offline setting.
  ///
  /// In en, this message translates to:
  /// **'One more step'**
  String get syncMovedTitle;

  /// First line of that message. {folder} is the cloud name, such as Google Drive.
  ///
  /// In en, this message translates to:
  /// **'Your notebook is now in {folder}.'**
  String syncMovedBody(String folder);

  /// Button: open the folder in the computer's file manager.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get syncOpenFolder;

  /// Notice when a folder could not be opened. {path} is the folder.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open {path}.'**
  String syncCouldNotOpen(String path);

  /// The confirm button of the folder picker when choosing where to sync a notebook.
  ///
  /// In en, this message translates to:
  /// **'Sync here'**
  String get syncPickerConfirm;

  /// Error on a phone when the system folder picker would not open.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the folder picker.'**
  String get syncPhonePickerFailed;

  /// Progress line when putting a notebook into Google Drive has just begun.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get syncStarting;

  /// Notice after a notebook was put into Google Drive on a phone.
  ///
  /// In en, this message translates to:
  /// **'Added to Google Drive.'**
  String get syncDriveDone;

  /// Heading of the card on a phone that offers to put the notebook in Google Drive.
  ///
  /// In en, this message translates to:
  /// **'Keep in Google Drive'**
  String get syncDriveKeepTitle;

  /// Text of that card. "Use this folder" is the button on the phone's own folder picker: use the words the phone uses in this language.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder in Google Drive and tap “Use this folder”. You can then open the notebook on your other devices. No sign-in needed.'**
  String get syncDriveKeepBody;

  /// Progress label while something is being done.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get syncWorking;

  /// Heading on a phone when the latest changes could not be sent to Google Drive.
  ///
  /// In en, this message translates to:
  /// **'Not on Drive yet'**
  String get syncNotOnDriveYet;

  /// Heading on a phone when the notebook is in Google Drive and up to date.
  ///
  /// In en, this message translates to:
  /// **'In Google Drive'**
  String get syncInGoogleDrive;

  /// Below "Not on Drive yet".
  ///
  /// In en, this message translates to:
  /// **'Your changes are safe on this device. They’ll be sent when Drive can be reached.'**
  String get syncDriveFailedBody;

  /// Progress line while the phone checks Google Drive.
  ///
  /// In en, this message translates to:
  /// **'Checking Drive…'**
  String get syncCheckingDrive;

  /// Below "In Google Drive". {when} is agoJustNow, agoSeconds, agoMinutes or agoHours.
  ///
  /// In en, this message translates to:
  /// **'Up to date. Checked {when}.'**
  String syncDriveAllIn(String when);

  /// How many devices have changed the notebook recently.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 device edited it in the last month.} other{{count} devices edited it in the last month.}}'**
  String syncDevicesEdited(int count);

  /// Short status on the bottom bar: copies are kept, but nothing is synced.
  ///
  /// In en, this message translates to:
  /// **'Backed up'**
  String get syncStatusBackedUp;

  /// Tooltip for a synced notebook. {where} is a cloud folder or repository. No full stop.
  ///
  /// In en, this message translates to:
  /// **'Synced with {where}'**
  String syncTipSyncedWith(String where);

  /// Tooltip for a notebook synced with git, which sends a minute after typing stops.
  ///
  /// In en, this message translates to:
  /// **'Synced with {where} a minute after you stop typing'**
  String syncTipSyncedDelayed(String where);

  /// The same as syncDevicesEdited, in a tooltip, so with no full stop.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 device edited it in the last month} other{{count} devices edited it in the last month}}'**
  String syncDevicesEditedTip(int count);

  /// Tooltip: synced, but no second device has used it yet.
  ///
  /// In en, this message translates to:
  /// **'Open it on another device to sync'**
  String get syncTipOpenElsewhere;

  /// Tooltip: copies are made, but the notebook is not synced.
  ///
  /// In en, this message translates to:
  /// **'Backed up, but not synced'**
  String get syncTipBackedUp;

  /// Tooltip: the notebook is only on this device.
  ///
  /// In en, this message translates to:
  /// **'This device only. Put it in a cloud folder to use it on your other devices.'**
  String get syncTipLocal;

  /// Tooltip line: how many mirrors and backups the notebook has. No full stop.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Also copied to 1 place} other{Also copied to {count} places}}'**
  String syncTipAlsoCopied(int count);

  /// On a phone, how to open the same notebook on a computer.
  ///
  /// In en, this message translates to:
  /// **'To open it on another device, use Open from folder there.'**
  String get syncDriveOpenOnComputer;

  /// Button on a phone: fetch and send changes with Google Drive now.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get syncCheckDriveNow;

  /// No notebook is open to put in Google Drive.
  ///
  /// In en, this message translates to:
  /// **'Open this notebook first.'**
  String get driveOpenFirst;

  /// The notebook is already kept in Google Drive.
  ///
  /// In en, this message translates to:
  /// **'This notebook is already in Google Drive.'**
  String get driveAlready;

  /// Progress while a notebook is put in Google Drive.
  ///
  /// In en, this message translates to:
  /// **'Saving changes…'**
  String get driveSaving;

  /// Progress: looking at the chosen folder.
  ///
  /// In en, this message translates to:
  /// **'Checking folder…'**
  String get driveChecking;

  /// Progress: making the notebook folder.
  ///
  /// In en, this message translates to:
  /// **'Creating folder…'**
  String get driveCreating;

  /// Progress: sending the notes to Google Drive.
  ///
  /// In en, this message translates to:
  /// **'Sending notes…'**
  String get driveSendingNotes;

  /// Progress: sending pictures to Google Drive, one at a time.
  ///
  /// In en, this message translates to:
  /// **'Sending picture {done} of {total}…'**
  String driveSendingPicture(int done, int total);

  /// The folder chosen for Google Drive is itself a notebook.
  ///
  /// In en, this message translates to:
  /// **'That folder is a notebook. Choose the folder it’s in, or another one.'**
  String get driveFolderIsNotebook;

  /// The chosen folder already has many notebooks of this name.
  ///
  /// In en, this message translates to:
  /// **'That folder has too many notebooks with this name. Choose another one.'**
  String get driveTooMany;

  /// Putting a notebook in Google Drive failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add the notebook to that folder. Check you’re online and allowed access, then try again.'**
  String get driveAddFailed;

  /// Confirm button of the folder picker when choosing where backups go.
  ///
  /// In en, this message translates to:
  /// **'Back up here'**
  String get syncBackUpHere;

  /// Confirm button of the folder picker when choosing where a mirror copy goes.
  ///
  /// In en, this message translates to:
  /// **'Mirror here'**
  String get syncMirrorHere;

  /// When no cloud folder was found on this computer.
  ///
  /// In en, this message translates to:
  /// **'No cloud folders found. Install a cloud app, such as Google Drive or OneDrive, or choose Other folder.'**
  String get syncNoCloudFolders;

  /// A folding section of the sync dialog about keeping the notebook in git.
  ///
  /// In en, this message translates to:
  /// **'Sync with git'**
  String get syncGitTitle;

  /// Switch: fetch other devices' changes on its own.
  ///
  /// In en, this message translates to:
  /// **'Get changes automatically'**
  String get syncAutoPull;

  /// Under that switch.
  ///
  /// In en, this message translates to:
  /// **'Brings in changes from your other devices'**
  String get syncAutoPullHint;

  /// Under the switch: watching, and nothing has arrived.
  ///
  /// In en, this message translates to:
  /// **'No changes yet.'**
  String get syncNoChanges;

  /// Under the switch: when the last change arrived. {when} is like "5 minutes ago".
  ///
  /// In en, this message translates to:
  /// **'Last change {when}.'**
  String syncLastChangeSeen(String when);

  /// Under the switch: changes from other devices are not being watched for.
  ///
  /// In en, this message translates to:
  /// **'Not watching for changes.'**
  String get syncNotWatching;

  /// Under the switch: nothing to watch until the notebook has been saved once.
  ///
  /// In en, this message translates to:
  /// **'Watching starts after the first save.'**
  String get syncWatchingAfterSave;

  /// Under the switch: the folder cannot be watched.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t watch the folder for changes.'**
  String get syncWatchFailed;

  /// Warning heading: a file that must stay on this computer is inside a cloud folder. {folder} is the cloud name.
  ///
  /// In en, this message translates to:
  /// **'The working file is in {folder}'**
  String syncWorkingFileTitle(String folder);

  /// Text under that heading.
  ///
  /// In en, this message translates to:
  /// **'Syncing this file can damage the notebook. Moving it to this device is safe, and your notes keep syncing.'**
  String get syncWorkingFileBody;

  /// Button under that text.
  ///
  /// In en, this message translates to:
  /// **'Move working file'**
  String get syncMoveWorkingFileOut;

  /// Technical detail behind "Details (advanced)". Keep the technical terms (WAL, SQLite, -wal, -shm, PRAGMA integrity_check, SHA-256, .onotebook) as they are.
  ///
  /// In en, this message translates to:
  /// **'The container is a WAL SQLite database. Its -wal and -shm sidecars are replicated independently of the main file, so a client that copies them out of step can produce a torn database that still passes PRAGMA integrity_check (ADR-0006 §2). Moving it copies the file into your workspace, checkpoints the WAL first, compares SHA-256 of both copies, and only then deletes the original and its sidecars. The .onotebook directory is not touched.'**
  String get syncWorkingFileDetails;

  /// Notice after the working file was moved out of the cloud folder.
  ///
  /// In en, this message translates to:
  /// **'Moved the working file to this device.'**
  String get syncWorkingFileMoved;

  /// Heading of the card for a notebook that syncs through a cloud folder. {folder} is the cloud name.
  ///
  /// In en, this message translates to:
  /// **'In {folder}'**
  String syncInYourFolder(String folder);

  /// In that card, when only this computer has used the notebook.
  ///
  /// In en, this message translates to:
  /// **'To use it on another device, open it there from the same folder.'**
  String get syncNoOtherDevice;

  /// Button: move an already-synced notebook to another folder.
  ///
  /// In en, this message translates to:
  /// **'Move elsewhere'**
  String get syncMoveElsewhere;

  /// Kind of an extra copy: dated copies, spread out.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get syncBackup;

  /// Kind of an extra copy: one up-to-date copy.
  ///
  /// In en, this message translates to:
  /// **'Mirror'**
  String get syncMirror;

  /// Under an extra copy that failed. {reason} is the system's own error text.
  ///
  /// In en, this message translates to:
  /// **'The last copy failed. {reason}'**
  String syncMirrorUnreachable(String reason);

  /// Tooltip on the cross that removes an extra copy from the list (the copy itself is not deleted).
  ///
  /// In en, this message translates to:
  /// **'Stop copying here'**
  String get syncRemoveCopy;

  /// Button: add a mirror copy.
  ///
  /// In en, this message translates to:
  /// **'Add mirror'**
  String get syncAddMirror;

  /// Button: add a backup copy.
  ///
  /// In en, this message translates to:
  /// **'Add backup'**
  String get syncAddBackup;

  /// Notice after the extra copies were made.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Copied to 1 place.} other{Copied to {count} places.}}'**
  String syncCopiedTo(int count);

  /// Notice when some extra copies failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t copy to {bad} of {total} places. See the list above.'**
  String syncCopiesUnreachable(int bad, int total);

  /// Button: make the extra copies now.
  ///
  /// In en, this message translates to:
  /// **'Copy now'**
  String get syncRunNow;

  /// Button beside a cloud folder: sync the notebook there.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get syncUse;

  /// While file sizes are being measured.
  ///
  /// In en, this message translates to:
  /// **'Measuring…'**
  String get syncMeasuring;

  /// When shrinking the notebook file failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t free up space.'**
  String get syncCouldNotTidy;

  /// Button: undo the storage update.
  ///
  /// In en, this message translates to:
  /// **'Undo storage update'**
  String get syncStorageUndo;

  /// Button: update how the notebook is stored.
  ///
  /// In en, this message translates to:
  /// **'Update storage'**
  String get syncStorageUpdate;

  /// After the storage update.
  ///
  /// In en, this message translates to:
  /// **'Storage updated.'**
  String get syncStorageUpdated;

  /// After undoing the storage update.
  ///
  /// In en, this message translates to:
  /// **'Storage update undone.'**
  String get syncStorageReverted;

  /// Title of the confirmation for the storage update.
  ///
  /// In en, this message translates to:
  /// **'Update storage?'**
  String get syncUpdateTitle;

  /// Text of the confirmation for the storage update.
  ///
  /// In en, this message translates to:
  /// **'The working file moves to a hidden place on this device. If the notebook folder doesn’t hold everything, nothing changes.\n\nYour pages, files, recycle bin, sync, backups and earlier versions stay as they are.\n\nThe old ten-minute copies of each page are deleted for good. You can undo the rest here.'**
  String get syncUpdateBody;

  /// Button confirming the storage update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get syncUpdateIt;

  /// Title of the confirmation for undoing the storage update.
  ///
  /// In en, this message translates to:
  /// **'Undo storage update?'**
  String get syncUndoTitle;

  /// Text of that confirmation.
  ///
  /// In en, this message translates to:
  /// **'The working file goes back where older versions of Openote look for it. Your notes don’t change.\n\nThe deleted page copies can’t come back.'**
  String get syncUndoBody;

  /// Button confirming undoing the storage update.
  ///
  /// In en, this message translates to:
  /// **'Undo update'**
  String get syncPutBack;

  /// In a file row, when that file does not exist yet.
  ///
  /// In en, this message translates to:
  /// **'Not created yet'**
  String get syncNotCreatedYet;

  /// In a file row: the file is on this computer (not in a cloud).
  ///
  /// In en, this message translates to:
  /// **'this device'**
  String get syncThisComputer;

  /// While looking for unused videos.
  ///
  /// In en, this message translates to:
  /// **'Checking videos…'**
  String get syncLookingThroughNotes;

  /// When no unused video was found.
  ///
  /// In en, this message translates to:
  /// **'No unused videos.'**
  String get syncVideosAllUsed;

  /// Heading over the list of unused videos; a size follows it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unused video} other{{count} unused videos}}'**
  String syncVideosUnused(int count);

  /// Under the list of unused videos.
  ///
  /// In en, this message translates to:
  /// **'Videos still in use anywhere are kept, as are ones added in the last month. You can’t undo this.'**
  String get syncVideosCaveat;

  /// Notice after deleting unused videos.
  ///
  /// In en, this message translates to:
  /// **'Freed {size}.'**
  String syncFreed(String size);

  /// Button: delete the unused videos listed above it (the line above counts them).
  ///
  /// In en, this message translates to:
  /// **'Delete videos'**
  String get syncDeleteVideos;

  /// While looking for leftover files.
  ///
  /// In en, this message translates to:
  /// **'Checking files…'**
  String get syncLooking;

  /// When no leftover file was found.
  ///
  /// In en, this message translates to:
  /// **'No unused files.'**
  String get syncNoLeftovers;

  /// Heading over the list of leftover files.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unused file} other{{count} unused files}}'**
  String syncLeftovers(int count);

  /// After a leftover file: it is in a shared folder, so it will not be deleted.
  ///
  /// In en, this message translates to:
  /// **'cloud folder'**
  String get syncSharedFolder;

  /// Under the list of leftover files.
  ///
  /// In en, this message translates to:
  /// **'Files in a cloud folder are kept, as another device may use them.'**
  String get syncLeftoversCaveat;

  /// Button: delete the unused files listed above it on this device (the line above counts them).
  ///
  /// In en, this message translates to:
  /// **'Delete files'**
  String get syncDeleteLeftovers;

  /// When the person picked the public half of an SSH key.
  ///
  /// In en, this message translates to:
  /// **'That’s a public key. Choose the file without “.pub” at the end.'**
  String get syncGitPublicKey;

  /// Inside "Sync with git" when git is not installed.
  ///
  /// In en, this message translates to:
  /// **'Install git from git-scm.com to use this.'**
  String get syncGitMissing;

  /// Inside "Sync with git".
  ///
  /// In en, this message translates to:
  /// **'Sends your notes to a git repository as you work.'**
  String get syncGitIntro;

  /// Switch turning git on for this notebook.
  ///
  /// In en, this message translates to:
  /// **'Sync with git'**
  String get syncGitSwitch;

  /// Divider between creating a GitHub repository and typing an existing address.
  ///
  /// In en, this message translates to:
  /// **'or use your own'**
  String get syncGitOrExisting;

  /// Label of the field for the git repository address.
  ///
  /// In en, this message translates to:
  /// **'Remote address'**
  String get syncGitRemoteLabel;

  /// Under that field.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep history on this device only'**
  String get syncGitRemoteHelper;

  /// Which SSH key is used, when none was chosen.
  ///
  /// In en, this message translates to:
  /// **'Usual key'**
  String get syncGitUsualKey;

  /// Button choosing a different SSH key file.
  ///
  /// In en, this message translates to:
  /// **'Choose key'**
  String get syncGitOtherKey;

  /// Button changing the chosen SSH key file.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get syncGitChange;

  /// Tooltip on the cross that stops using the chosen SSH key.
  ///
  /// In en, this message translates to:
  /// **'Use the usual key'**
  String get syncGitUsualKeyBack;

  /// Under the SSH key row.
  ///
  /// In en, this message translates to:
  /// **'Only needed if this server uses a different key.'**
  String get syncGitKeyNote;

  /// While git syncs.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncGitSyncing;

  /// Button syncing with git now.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncGitSyncNow;

  /// Under the git controls when connected to GitHub. {login} is the GitHub user name.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {login}. The token stays in this device’s password storage and is only sent to GitHub.'**
  String syncGitSignedIn(String login);

  /// Under the git controls when not connected to GitHub.
  ///
  /// In en, this message translates to:
  /// **'Openote uses the git sign-in already on this device.'**
  String get syncGitNoPassword;

  /// Heading of the box that creates a GitHub repository.
  ///
  /// In en, this message translates to:
  /// **'Put this notebook on GitHub'**
  String get syncGhTitle;

  /// Inside that box before connecting.
  ///
  /// In en, this message translates to:
  /// **'Openote can create the repository for you. First, make a token on GitHub.'**
  String get syncGhIntro;

  /// When the browser would not open. {url} is a web address.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open your browser. Go to {url} to make a token.'**
  String syncGhNoBrowser(String url);

  /// Button opening GitHub's token page.
  ///
  /// In en, this message translates to:
  /// **'Connect GitHub'**
  String get syncGhConnect;

  /// Steps on GitHub's page. “Generate token” and “repo” are words on GitHub's English page; keep them as they are.
  ///
  /// In en, this message translates to:
  /// **'At the bottom of the page, press “Generate token”, then paste the token here. It only asks for “repo” access.'**
  String get syncGhPasteSteps;

  /// Label of the token field.
  ///
  /// In en, this message translates to:
  /// **'Token'**
  String get syncGhPasteLabel;

  /// While the token is being checked.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get syncGhChecking;

  /// Button checking and saving the token.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get syncGhConnectButton;

  /// Label of the repository name field.
  ///
  /// In en, this message translates to:
  /// **'Repository name'**
  String get syncGhRepoName;

  /// Tick box: make the repository private.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get syncGhPrivate;

  /// Under that tick box when ticked.
  ///
  /// In en, this message translates to:
  /// **'Only you can see it'**
  String get syncGhPrivateYes;

  /// Warning under that tick box when not ticked. Written in capitals on purpose.
  ///
  /// In en, this message translates to:
  /// **'Anyone on the internet can read these notes.'**
  String get syncGhPublicWarn;

  /// Button creating the repository and sending the notes.
  ///
  /// In en, this message translates to:
  /// **'Create repository'**
  String get syncGhCreate;

  /// Button disconnecting GitHub.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get syncGhSignOut;

  /// Connect was pressed with the token box empty.
  ///
  /// In en, this message translates to:
  /// **'Paste your GitHub token.'**
  String get gitPasteToken;

  /// GitHub did not accept the token.
  ///
  /// In en, this message translates to:
  /// **'GitHub didn’t accept that token. Check it’s complete and hasn’t expired.'**
  String get gitTokenRejected;

  /// The token was accepted but could not be stored.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the token in this device’s password storage, so you’re not signed in.'**
  String get gitTokenNotSaved;

  /// Added on Linux after gitTokenNotSaved. libsecret-tools is a package name.
  ///
  /// In en, this message translates to:
  /// **'Installing “libsecret-tools” usually fixes this.'**
  String get gitTokenNotSavedLinux;

  /// The token lacks permission. "repo" is GitHub’s own name for it.
  ///
  /// In en, this message translates to:
  /// **'That token can’t create repositories. It needs “repo” access.'**
  String get gitTokenNoCreate;

  /// No GitHub account is connected.
  ///
  /// In en, this message translates to:
  /// **'Connect GitHub first.'**
  String get gitConnectFirst;

  /// No notebook is open.
  ///
  /// In en, this message translates to:
  /// **'Open a notebook first.'**
  String get gitOpenFirst;

  /// Progress: making the repository on GitHub.
  ///
  /// In en, this message translates to:
  /// **'Creating repository…'**
  String get gitCreating;

  /// Progress: sending the notes. {name} is the repository.
  ///
  /// In en, this message translates to:
  /// **'Sending to {name}…'**
  String gitSending(String name);

  /// The notes reached the repository.
  ///
  /// In en, this message translates to:
  /// **'Sent to {name}.'**
  String gitSent(String name);

  /// "Sync now" must match syncGitSyncNow. {reason} is git’s own words.
  ///
  /// In en, this message translates to:
  /// **'Created {name}, but couldn’t send your notes. Press Sync now. {reason}'**
  String gitCreatedNotSent(String name, String reason);

  /// Making the repository failed. {reason} is technical error text.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t create the repository. {reason}'**
  String gitCreateFailed(String reason);

  /// A repository of this name already exists in the account.
  ///
  /// In en, this message translates to:
  /// **'That name is already in use. Choose another.'**
  String get gitNameTaken;

  /// GitHub could not be reached. {reason} is technical error text.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach GitHub. {reason}'**
  String gitUnreachable(String reason);

  /// GitHub’s answer made no sense.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read GitHub’s reply.'**
  String get gitBadReply;

  /// GitHub rejected the request. {reason} is GitHub’s own words.
  ///
  /// In en, this message translates to:
  /// **'GitHub refused those details. {reason}'**
  String gitRefused(String reason);

  /// Any other error from GitHub.
  ///
  /// In en, this message translates to:
  /// **'GitHub error {code}. {reason}'**
  String gitHubError(int code, String reason);

  /// A git sync failed. {reason} is technical error text.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t sync. {reason}'**
  String gitSyncFailed(String reason);

  /// "Notebooks" and "Advanced" must match nbTitle and nbdAdvanced.
  ///
  /// In en, this message translates to:
  /// **'GitHub rejected this device’s token. Connect GitHub again in Notebooks ▸ Advanced.'**
  String get gitTokenExpired;

  /// "Notebooks" and "Advanced" must match nbTitle and nbdAdvanced.
  ///
  /// In en, this message translates to:
  /// **'To send changes, connect GitHub on this device in Notebooks ▸ Advanced.'**
  String get gitNeedsToken;

  /// Description given to a new repository on GitHub. {title} is the notebook name.
  ///
  /// In en, this message translates to:
  /// **'Openote notebook: {title}'**
  String gitRepoDescription(String title);

  /// Title of the dialog that opens a notebook from a git address.
  ///
  /// In en, this message translates to:
  /// **'Open from git'**
  String get joinGitTitle;

  /// Under that title.
  ///
  /// In en, this message translates to:
  /// **'Paste the address of an Openote notebook’s repository. It’s kept synced from then on.'**
  String get joinGitBody;

  /// Label of the address box.
  ///
  /// In en, this message translates to:
  /// **'Repository address'**
  String get joinGitAddress;

  /// A GitHub account is connected. {login} is its name.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {login}.'**
  String joinGitSignedIn(String login);

  /// "Notebooks" and "Advanced" must match nbTitle and nbdAdvanced.
  ///
  /// In en, this message translates to:
  /// **'For a private repository, first connect GitHub in Notebooks ▸ Advanced.'**
  String get joinGitNeedsAccount;

  /// Progress: the repository is being downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get joinGitDownloading;

  /// Open was pressed with the address box empty.
  ///
  /// In en, this message translates to:
  /// **'Paste a repository address.'**
  String get joinGitPasteAddress;

  /// The repository holds something else.
  ///
  /// In en, this message translates to:
  /// **'That repository isn’t an Openote notebook.'**
  String get joinGitNotNotebook;

  /// The repository is private and nobody is signed in.
  ///
  /// In en, this message translates to:
  /// **'That repository needs a sign-in. Connect GitHub, then try again.'**
  String get joinGitNeedsSignIn;

  /// No repository there, or this account cannot see it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find that repository. Check the address and the account you’re signed in to.'**
  String get joinGitNotFound;

  /// The address cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach that address. Check your connection.'**
  String get joinGitUnreachable;

  /// Any other download failure. {reason} is git’s own words.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t download it. {reason}'**
  String joinGitFetchFailed(String reason);

  /// When the computer name could not be saved.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save that name.'**
  String get syncNameSaveFailed;

  /// The name a Windows device starts with, shown to people who share a notebook.
  ///
  /// In en, this message translates to:
  /// **'Windows device'**
  String get deviceWindows;

  /// The name a Linux device starts with.
  ///
  /// In en, this message translates to:
  /// **'Linux device'**
  String get deviceLinux;

  /// The name an Android phone or tablet starts with.
  ///
  /// In en, this message translates to:
  /// **'Android device'**
  String get deviceAndroid;

  /// The name an iPhone or iPad starts with.
  ///
  /// In en, this message translates to:
  /// **'iPhone or iPad'**
  String get deviceApple;

  /// The name any other kind of device starts with.
  ///
  /// In en, this message translates to:
  /// **'Another device'**
  String get deviceOther;

  /// Label of the field naming this computer for people sharing the notebook.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get syncNameLabel;

  /// Under that field.
  ///
  /// In en, this message translates to:
  /// **'People who share a notebook see this name beside your changes.'**
  String get syncNameNote;

  /// Google Drive offline setting on Windows. The quoted names are Google Drive’s own menu items; use its words in this language.
  ///
  /// In en, this message translates to:
  /// **'Right-click the notebook folder ▸ “Offline access” ▸ “Available offline”, so your notes open faster and without a connection.'**
  String get cloudCaveatGoogleDrive;

  /// Google Drive offline setting on a Mac, where there is no submenu. Use the words Google Drive uses.
  ///
  /// In en, this message translates to:
  /// **'Right-click the notebook folder ▸ “Available offline”, so your notes open faster and without a connection.'**
  String get cloudCaveatGoogleDriveMac;

  /// The Windows menu item that keeps a folder downloaded, used for OneDrive and for iCloud on Windows. Use Windows’ words in this language.
  ///
  /// In en, this message translates to:
  /// **'Right-click the notebook folder ▸ “Always keep on this device”, so your notes open faster and without a connection.'**
  String get cloudCaveatOneDrive;

  /// OneDrive offline setting on a Mac. Use the words OneDrive uses on a Mac.
  ///
  /// In en, this message translates to:
  /// **'Right-click the notebook folder ▸ “Always keep on this device”, so your notes open faster and without a connection.'**
  String get cloudCaveatOneDriveMac;

  /// iCloud offline setting on a Mac. Use the words Finder uses in this language.
  ///
  /// In en, this message translates to:
  /// **'Control-click the notebook folder ▸ “Keep Downloaded”, so your notes open faster and without a connection.'**
  String get cloudCaveatICloud;

  /// Dropbox offline setting. Use the words Dropbox uses in this language.
  ///
  /// In en, this message translates to:
  /// **'Right-click the notebook folder ▸ “Make available offline”, so your notes open faster and without a connection.'**
  String get cloudCaveatDropbox;

  /// Offline advice where Openote does not know the menu names, such as on Linux. {service} is a cloud name.
  ///
  /// In en, this message translates to:
  /// **'In {service}, keep the notebook folder available offline, so your notes open faster and without a connection.'**
  String cloudCaveatOther(String service);

  /// Button in a notebook's details: put it in any folder (a NAS, a USB drive), not one of the cloud folders listed.
  ///
  /// In en, this message translates to:
  /// **'Other folder'**
  String get nbdDifferentFolder;

  /// Button under "Where the files are": move the notebook somewhere else.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get nbdMoveFolder;

  /// Heading over the list of mirror and backup copies of a notebook.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get nbdBackups;

  /// A fold in a notebook's details holding git, your own server and tidying tools.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get nbdAdvanced;

  /// Under Advanced, for a notebook you are not working in: git runs only for the open one.
  ///
  /// In en, this message translates to:
  /// **'Open this notebook to set up git.'**
  String get nbdGitOpenFirst;

  /// Under "Only on this computer", above the list of cloud folders.
  ///
  /// In en, this message translates to:
  /// **'Put it in a cloud folder to use it on your other devices.'**
  String get nbdOnlyHereHint;

  /// When making a copy of a notebook failed. {reason} is the system's own error text.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t duplicate the notebook. {reason}'**
  String nbdDuplicateFailed(String reason);

  /// Stands in for a cloud's name in a sentence when it is not known, as in "It stays in your cloud".
  ///
  /// In en, this message translates to:
  /// **'your cloud'**
  String get nbdYourCloud;

  /// Confirmation for removing a cloud notebook from this device. {service} is a cloud name such as Google Drive, or nbdYourCloud. "Found in your cloud" must match nbmFound.
  ///
  /// In en, this message translates to:
  /// **'It stays in {service} and on your other devices. Open it again from Found in your cloud.'**
  String nbdRemoveBody(String service);

  /// Confirmation for removing a shared notebook from this device when it is not in a cloud folder, so it will not show under Found in your cloud.
  ///
  /// In en, this message translates to:
  /// **'It stays on your other devices.'**
  String get nbRemoveElsewhereBody;

  /// When the last notebook on this computer cannot be removed or binned.
  ///
  /// In en, this message translates to:
  /// **'This is your only notebook. Add another one first.'**
  String get nbdOnlyNotebook;

  /// When removing a notebook from this computer was refused because the last changes would not save.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save your latest changes, so the notebook wasn’t removed.'**
  String get nbdRefuseUnsaved;

  /// When removing a notebook from this computer was refused because the last changes could not be sent. {service} is a cloud name.
  ///
  /// In en, this message translates to:
  /// **'Your latest changes aren’t in {service} yet, so the notebook wasn’t removed. Try again when you’re online.'**
  String nbdRefuseUnsent(String service);

  /// When "Remove from this computer" is asked of a notebook that is only on this computer.
  ///
  /// In en, this message translates to:
  /// **'The notebook wasn’t removed. It isn’t in a cloud folder, so you couldn’t open it again.'**
  String get nbdRefuseNotCloud;

  /// Title of the confirmation for moving a notebook to the recycle bin.
  ///
  /// In en, this message translates to:
  /// **'Move “{title}” to the recycle bin?'**
  String nbdBinTitle(String title);

  /// Under the title "Move to the recycle bin?", for a notebook only on this device.
  ///
  /// In en, this message translates to:
  /// **'You can restore it for {days} days.'**
  String nbdBinBody(int days);

  /// Confirmation text for a notebook in a cloud folder. {service} is a cloud name.
  ///
  /// In en, this message translates to:
  /// **'It goes to this device’s recycle bin for {days} days. It stays in {service} and on your other devices unless you delete it everywhere.'**
  String nbdBinBodyShared(int days, String service);

  /// Eye beside a notebook's name, and its menu item. Hiding keeps it open and syncing.
  ///
  /// In en, this message translates to:
  /// **'Hide from sidebar'**
  String get nbdHide;

  /// Tooltip on the eye beside a hidden notebook's name.
  ///
  /// In en, this message translates to:
  /// **'Show in sidebar'**
  String get nbdShow;

  /// Read out for a colour swatch. {name} is one of the colour names (colourCoral…).
  ///
  /// In en, this message translates to:
  /// **'Colour: {name}'**
  String nbdColour(String name);

  /// Name of a colour on the section and notebook colour wheel.
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get colourCoral;

  /// Name of a colour on the wheel (a warm yellow).
  ///
  /// In en, this message translates to:
  /// **'Brass'**
  String get colourBrass;

  /// Name of a colour on the wheel (yellow-green).
  ///
  /// In en, this message translates to:
  /// **'Lime'**
  String get colourLime;

  /// Name of a colour on the wheel (green).
  ///
  /// In en, this message translates to:
  /// **'Fern'**
  String get colourFern;

  /// Name of a colour on the wheel (light blue).
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get colourSky;

  /// Name of a colour on the wheel (blue-violet, the app's own colour).
  ///
  /// In en, this message translates to:
  /// **'Ink'**
  String get colourInk;

  /// Name of a colour on the wheel (purple).
  ///
  /// In en, this message translates to:
  /// **'Orchid'**
  String get colourOrchid;

  /// Name of a colour on the wheel (pink).
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get colourRose;

  /// Heading in the notebook list over the notebooks open on this computer.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get nbmOnThisComputer;

  /// Heading in the notebook list over notebooks found in cloud folders that this computer has not opened.
  ///
  /// In en, this message translates to:
  /// **'Found in your cloud'**
  String get nbmFound;

  /// Title of the list of folders Openote looks in, and the tooltip of the gear that opens it.
  ///
  /// In en, this message translates to:
  /// **'Where Openote looks'**
  String get nbmWhereLooks;

  /// Above the tick boxes in that list.
  ///
  /// In en, this message translates to:
  /// **'Openote only looks in ticked folders. Unticking one changes nothing inside it.'**
  String get nbmLooksIntro;

  /// Button adding a folder for Openote to look in.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get nbmAddFolder;

  /// Under a notebook's name in the list when it is not in any cloud folder.
  ///
  /// In en, this message translates to:
  /// **'This device only'**
  String get nbmThisComputerOnly;

  /// Button at the foot of the notebook list: mend pages and point out duplicate imports.
  ///
  /// In en, this message translates to:
  /// **'Check notebooks'**
  String get nbmCheck;

  /// Add notebook menu: opens the window listing where a notebook can be imported from.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get nbmImport;

  /// Button opening the menu of ways to add a notebook.
  ///
  /// In en, this message translates to:
  /// **'Add notebook'**
  String get nbmAdd;

  /// Menu item: make a new, empty notebook.
  ///
  /// In en, this message translates to:
  /// **'New notebook'**
  String get nbmNewEmpty;

  /// Label beside the largest of a set of copies.
  ///
  /// In en, this message translates to:
  /// **'Largest'**
  String get nbmKeepLargest;

  /// Label beside the copy that is open.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get nbmOpenNow;

  /// Row in Settings ▸ Connections that opens the notebook manager.
  ///
  /// In en, this message translates to:
  /// **'Notebooks and sync'**
  String get settingsNotebooks;

  /// Under that row.
  ///
  /// In en, this message translates to:
  /// **'Where each notebook lives and how it syncs.'**
  String get settingsNotebooksHint;

  /// Heading over the tree of notebooks and their sections in the navigator.
  ///
  /// In en, this message translates to:
  /// **'Notebooks'**
  String get navNotebooksHeader;

  /// Read out for the arrow that folds a notebook's sections away in the navigator.
  ///
  /// In en, this message translates to:
  /// **'Collapse {name}'**
  String navFoldNotebook(String name);

  /// Read out for the arrow that shows a notebook's sections in the navigator.
  ///
  /// In en, this message translates to:
  /// **'Expand {name}'**
  String navUnfoldNotebook(String name);

  /// Read out for the small cloud beside a synced notebook in the navigator.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get navNotebookSynced;

  /// Read out for the three dots on a notebook's row.
  ///
  /// In en, this message translates to:
  /// **'Notebook menu'**
  String get navNotebookMenu;

  /// Row under the notebook tree that opens the notebook manager.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get navNotebooksPlace;

  /// Read out for the eye beside "Notebooks…": show the hidden notebooks for a look.
  ///
  /// In en, this message translates to:
  /// **'Show hidden notebooks'**
  String get navRevealHidden;

  /// Read out for that eye while the hidden notebooks are showing.
  ///
  /// In en, this message translates to:
  /// **'Hide them again'**
  String get navTuckHidden;

  /// Read out for the arrow that folds the navigator to a strip, once the section list is already folded.
  ///
  /// In en, this message translates to:
  /// **'Hide sidebar'**
  String get navHidePages;

  /// Read out for the arrow on the folded navigator strip that opens it one step.
  ///
  /// In en, this message translates to:
  /// **'Show pages'**
  String get navShowPages;

  /// Read out for the drag handle on a notebook in the notebook list.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get nbmDragToReorder;

  /// Fold in a notebook's details: how much room the notebook takes, by kind, and the tools to tidy it.
  ///
  /// In en, this message translates to:
  /// **'Files and space'**
  String get nbdSpaceTitle;

  /// The whole size of a notebook on this device, e.g. "168 MB in all".
  ///
  /// In en, this message translates to:
  /// **'{size} total'**
  String nbdSpaceTotal(String size);

  /// One kind of thing a notebook takes room for, beside its size.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get nbdPartVideos;

  /// One kind of thing a notebook takes room for: the record of every change, which page history and sync are read from. Must not sound like a log that can be cleared.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get nbdPartChanges;

  /// One kind of thing a notebook takes room for: the file that lets the pages open quickly.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get nbdPartPages;

  /// Under the sizes of a notebook: none of the parts is safe to delete outside the app.
  ///
  /// In en, this message translates to:
  /// **'Don’t delete these files yourself. It can damage the notebook and you could lose notes.'**
  String get nbdSpaceKeep;

  /// Warning in a notebook's details when its file is in a cloud folder but the rest of it is not.
  ///
  /// In en, this message translates to:
  /// **'Only part of this notebook is in {folder}, so it isn’t syncing. Move it to another folder.'**
  String nbdHalfSynced(String folder);

  /// Small heading over the tools that make a notebook smaller.
  ///
  /// In en, this message translates to:
  /// **'Tidy up'**
  String get nbdTidyUp;

  /// Small heading under Advanced in a notebook's details.
  ///
  /// In en, this message translates to:
  /// **'Your own server'**
  String get nbdServerHeading;

  /// Under the Your own server heading. Syncthing, Nextcloud and rsync are product names and stay as they are.
  ///
  /// In en, this message translates to:
  /// **'Point Syncthing, Nextcloud or rsync at the notebook\'s folder. Anything that copies files works.'**
  String get nbdOwnServer;

  /// Small heading under Advanced over the two paths a notebook is stored at.
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get nbdLocations;

  /// Label over the path of the notebook's own file.
  ///
  /// In en, this message translates to:
  /// **'Working file'**
  String get nbdLocFile;

  /// Label over the path of the folder that holds the record of changes and the notebook's pictures, files and videos.
  ///
  /// In en, this message translates to:
  /// **'Notebook folder'**
  String get nbdLocFolder;

  /// Small heading under Advanced over the one-time update of how a notebook is stored.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get nbdStorageHeading;

  /// Title of the export dialog.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get expTitle;

  /// Choice in the export dialog: export one page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get expScopePage;

  /// Choice in the export dialog: export a section.
  ///
  /// In en, this message translates to:
  /// **'Section'**
  String get expScopeSection;

  /// Choice in the export dialog: export a section group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get expScopeGroup;

  /// Choice in the export dialog: export the whole notebook.
  ///
  /// In en, this message translates to:
  /// **'Notebook'**
  String get expScopeNotebook;

  /// Export: also take the page’s subpages. {count} is how many subpages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This page and its subpage} other{This page and its {count} subpages}}'**
  String expWholePageGroup(int count);

  /// How many pages an export holds, under its name in the export dialog.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No pages} =1{1 page} other{{count} pages}}'**
  String expPages(int count);

  /// Line in the export dialog: the export is a frozen copy, not linked to the notes.
  ///
  /// In en, this message translates to:
  /// **'A copy as it is now.'**
  String get expNow;

  /// Export format. Keep the abbreviation.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get expPdf;

  /// The one line under PDF in the export dialog.
  ///
  /// In en, this message translates to:
  /// **'One document, pages in order.'**
  String get expPdfLine;

  /// Export format. Markdown is a name and stays.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get expMd;

  /// The one line under Markdown in the export dialog: what it leaves out.
  ///
  /// In en, this message translates to:
  /// **'Plain files in a zip. No handwriting or drawings.'**
  String get expMdLine;

  /// Export format: one file that opens as a new notebook in Openote.
  ///
  /// In en, this message translates to:
  /// **'Openote file'**
  String get expOpenote;

  /// The one line under Openote file in the export dialog.
  ///
  /// In en, this message translates to:
  /// **'Opens as a new notebook in Openote. Nothing left out.'**
  String get expOpenoteLine;

  /// Fold in the export dialog, for a single page, with the less common formats.
  ///
  /// In en, this message translates to:
  /// **'More formats for one page'**
  String get expMore;

  /// Main button of the export dialog: opens the Save dialog.
  ///
  /// In en, this message translates to:
  /// **'Save as'**
  String get expSave;

  /// In the export dialog when the chosen part has no pages that can be exported.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export.'**
  String get expNothing;

  /// In the export dialog and after an export: locked pages are never exported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 locked page is left out.} other{{count} locked pages are left out.}}'**
  String expLockedOut(int count);

  /// After an export: some files the pages use were not on this device yet.
  ///
  /// In en, this message translates to:
  /// **'Some files haven’t arrived from the cloud, so the copy doesn’t have them.'**
  String get expMissing;

  /// Progress line in the export dialog.
  ///
  /// In en, this message translates to:
  /// **'Exporting page {done} of {total}…'**
  String expWorking(int done, int total);

  /// Right-click menu item on a page, section, group or notebook: opens the export dialog on it.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get navMenuExport;

  /// Item in Add a notebook: open a file someone exported from Openote, as a new notebook.
  ///
  /// In en, this message translates to:
  /// **'Open Openote file'**
  String get nbmOpenCopy;

  /// After opening an Openote file.
  ///
  /// In en, this message translates to:
  /// **'Opened “{title}” as a new notebook.'**
  String copyArrived(String title);

  /// When an Openote file cannot be read.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t an Openote file, or it is damaged. Nothing was added.'**
  String get copyUnreadable;

  /// When an Openote file is from a newer version.
  ///
  /// In en, this message translates to:
  /// **'That file was made by a newer Openote. Update Openote to open it.'**
  String get copyNewer;

  /// When an Openote file holds no pages.
  ///
  /// In en, this message translates to:
  /// **'That file has no pages. Nothing was added.'**
  String get copyEmpty;

  /// Button (and its confirmation button) in a notebook's Files and space: shrink the notebook's files in one go.
  ///
  /// In en, this message translates to:
  /// **'Free up space'**
  String get nbdFreeUp;

  /// On that button while it works.
  ///
  /// In en, this message translates to:
  /// **'Freeing up space…'**
  String get nbdFreeingUp;

  /// Title of the confirmation for that button.
  ///
  /// In en, this message translates to:
  /// **'Free up space?'**
  String get nbdFreeUpTitle;

  /// Text of that confirmation. Must make clear that nothing is lost: it is the second copy of pictures that goes, not the pictures.
  ///
  /// In en, this message translates to:
  /// **'This makes the working file smaller. Nothing on your pages changes.\n\nOpenote first checks every picture is safe in the notebook folder.\n\nIt then lists unused videos and files for you to choose.'**
  String get nbdFreeUpBody;

  /// After Free up space, when the notebook was already as small as it gets.
  ///
  /// In en, this message translates to:
  /// **'Nothing to free up.'**
  String get nbdFreeUpNothing;

  /// Small label that follows the pointer while a section is dragged over another notebook.
  ///
  /// In en, this message translates to:
  /// **'Move to {notebook}'**
  String dropMoveToNotebook(String notebook);

  /// Message after a section or group was dragged into another notebook.
  ///
  /// In en, this message translates to:
  /// **'Moved “{name}” to {notebook}. A copy is in the old notebook’s recycle bin.'**
  String navMoveDone(String name, String notebook);

  /// Message when a section could not be moved because some of its content could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t move “{name}” because some of its files can’t be read. Nothing changed.'**
  String navMoveUnreadable(String name);

  /// Message when a section could not be moved because a notebook is read-only.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t move it. A newer Openote made one of these notebooks. Update Openote, then try again.'**
  String get navMoveReadOnly;

  /// Message when a section could not be moved because the other notebook already has it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t move “{name}”. That notebook already has a copy.'**
  String navMoveAlreadyThere(String name);

  /// Message when moving a section to another notebook failed; the original is untouched.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t move “{name}”. It’s still where it was.'**
  String navMoveFailed(String name);

  /// Small label that follows the pointer while a section is dragged onto the notebook it is already in: it leaves its group and goes last.
  ///
  /// In en, this message translates to:
  /// **'Move to end of {notebook}'**
  String dropMoveToEndOfNotebook(String notebook);

  /// In the export dialog, under the formats, for Markdown and an Openote file: roughly how big the file will be. {size} is a size such as "120 MB".
  ///
  /// In en, this message translates to:
  /// **'About {size} when saved'**
  String expSizeAbout(String size);

  /// Tick box in the export dialog for the Markdown format.
  ///
  /// In en, this message translates to:
  /// **'Save as a folder of files instead of a zip'**
  String get expMdFolder;

  /// Tooltip on the Videos part of the notebook space bar legend.
  ///
  /// In en, this message translates to:
  /// **'Videos and recordings'**
  String get nbdPartVideosTip;

  /// Tooltip on the Changes part of the notebook space bar legend.
  ///
  /// In en, this message translates to:
  /// **'Every change, kept for history and sync'**
  String get nbdPartChangesTip;

  /// Tooltip on the Pages part of the notebook space bar legend.
  ///
  /// In en, this message translates to:
  /// **'Your pages, ready to open'**
  String get nbdPartPagesTip;

  /// Tooltip on the Add mirror button.
  ///
  /// In en, this message translates to:
  /// **'One up-to-date copy somewhere else'**
  String get syncAddMirrorTip;

  /// Tooltip on the Add backup button.
  ///
  /// In en, this message translates to:
  /// **'Dated copies, closer together for recent ones'**
  String get syncAddBackupTip;

  /// Backup row dropdown: how often a copy is taken. Only shown for a value saved elsewhere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every minute} other{Every {count} minutes}}'**
  String backupEveryMinutes(int count);

  /// Backup row dropdown: how often a copy is taken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every hour} other{Every {count} hours}}'**
  String backupEveryHours(int count);

  /// Backup row dropdown: how often a copy is taken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every day} other{Every {count} days}}'**
  String backupEveryDays(int count);

  /// Backup row dropdown: how often a copy is taken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every week} other{Every {count} weeks}}'**
  String backupEveryWeeks(int count);

  /// Backup row dropdown: how many dated copies are kept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Keep 1 copy} other{Keep {count} copies}}'**
  String backupKeepCopies(int count);

  /// In the question before a notebook is deleted permanently: its backups go too. {folder} is where they are.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Its backup in {folder} is deleted too.} other{Its {count} backups in {folder} are deleted too.}}'**
  String binBackupsGoToo(int count, String folder);

  /// In the question before a cloud notebook is removed from this device: its backups are kept.
  ///
  /// In en, this message translates to:
  /// **'Its backups on this device stay too.'**
  String get binBackupsStay;

  /// In the question before the recycle bin is emptied, when a notebook in it has backups.
  ///
  /// In en, this message translates to:
  /// **'The backups of the notebooks in it are deleted too.'**
  String get binEmptyBackupsToo;

  /// Menu item and window title: a page, section or group as it was at earlier times.
  ///
  /// In en, this message translates to:
  /// **'Earlier versions'**
  String get versionsTitle;

  /// Beside the window title: the name of the page, section or group, in quotes.
  ///
  /// In en, this message translates to:
  /// **'“{name}”'**
  String versionsOf(String name);

  /// The top row of the list of times: the way things are now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get versionsNow;

  /// Shown when Now is chosen.
  ///
  /// In en, this message translates to:
  /// **'This is how it is now. Choose an earlier time to compare.'**
  String get versionsNowBody;

  /// Day heading in the list of times.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get versionsYesterday;

  /// A day and a time: Yesterday, 3:00 pm.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String versionsWhen(String day, String time);

  /// A stretch of work: 10:05 to 11:40 am.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String versionsTimeRange(String start, String end);

  /// Under the stretch of work that made the page.
  ///
  /// In en, this message translates to:
  /// **'Page made'**
  String get versionsPageMade;

  /// Under the stretch of work that made the section.
  ///
  /// In en, this message translates to:
  /// **'Section made'**
  String get versionsSectionMade;

  /// Under the stretch of work that made the group.
  ///
  /// In en, this message translates to:
  /// **'Group made'**
  String get versionsGroupMade;

  /// Under a stretch of work: how many pages it changed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String versionsPagesTouched(int count);

  /// While the history is read.
  ///
  /// In en, this message translates to:
  /// **'Reading the history…'**
  String get versionsReading;

  /// When there are no earlier versions.
  ///
  /// In en, this message translates to:
  /// **'No earlier versions yet'**
  String get versionsNoneTitle;

  /// Under the title when there are no earlier versions.
  ///
  /// In en, this message translates to:
  /// **'They appear here after this changes.'**
  String get versionsNoneBody;

  /// When the page or section has a passcode and is locked.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is locked'**
  String versionsLockedTitle(String name);

  /// Under the locked title.
  ///
  /// In en, this message translates to:
  /// **'Unlock it to see earlier versions.'**
  String get versionsLockedBody;

  /// When the history doesn't reproduce what is there now, so nothing is offered from it.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t rebuild this from its history'**
  String get versionsCantTitle;

  /// Under that title, above the list of backups.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. These backups have the notebook, and each opens as a new notebook.'**
  String get versionsCantBody;

  /// Under that title when the notebook has no backups.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. Add a backup in Files and space to keep copies.'**
  String get versionsCantNoBackups;

  /// When the chosen version is the same as now.
  ///
  /// In en, this message translates to:
  /// **'Nothing is different from now.'**
  String get versionsSame;

  /// Above an earlier version of a page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 box is different now.} other{{count} boxes are different now.}}'**
  String versionsBoxesDifferent(int count);

  /// Above an earlier version of a section.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page is different now.} other{{count} pages are different now.}}'**
  String versionsPagesDifferent(int count);

  /// Above an earlier version of a group.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 section is different now.} other{{count} sections are different now.}}'**
  String versionsSectionsDifferent(int count);

  /// After the count above a page: boxes added since, which are not drawn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 box was added since.} other{{count} boxes were added since.}}'**
  String versionsBoxesAdded(int count);

  /// Switch: outline what differs from now.
  ///
  /// In en, this message translates to:
  /// **'Show changes'**
  String get versionsShowChanges;

  /// Label on a box, page or section that changed since.
  ///
  /// In en, this message translates to:
  /// **'Changed since'**
  String get versionsChanged;

  /// Label on something removed since.
  ///
  /// In en, this message translates to:
  /// **'Removed since'**
  String get versionsRemoved;

  /// Label on something added since.
  ///
  /// In en, this message translates to:
  /// **'Added since'**
  String get versionsAdded;

  /// Label on a page or section moved elsewhere since.
  ///
  /// In en, this message translates to:
  /// **'Moved since'**
  String get versionsMoved;

  /// Label on something just restored, beside Undo.
  ///
  /// In en, this message translates to:
  /// **'Restored'**
  String get versionsRestored;

  /// Under a page moved since: where it is now.
  ///
  /// In en, this message translates to:
  /// **'Now in “{name}”'**
  String versionsNowIn(String name);

  /// Under something removed since that is in the recycle bin.
  ///
  /// In en, this message translates to:
  /// **'In the recycle bin'**
  String get versionsInBin;

  /// Under a page row: the subpages that come with it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{And 1 subpage} other{And {count} subpages}}'**
  String versionsAndSubpages(int count);

  /// Under a section row: pages inside it that differ.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page is different} other{{count} pages are different}}'**
  String versionsInsideDifferent(int count);

  /// Tooltip on a row's arrow: show that page or section as it was.
  ///
  /// In en, this message translates to:
  /// **'Show as it was'**
  String get versionsShow;

  /// Button: put it, as it was, beside the original.
  ///
  /// In en, this message translates to:
  /// **'Restore as a copy'**
  String get versionsRestoreCopy;

  /// Main button: put everything back as it was.
  ///
  /// In en, this message translates to:
  /// **'Restore all'**
  String get versionsRestoreAll;

  /// Question before a section or group is restored. {when} is like Yesterday, 3:00 pm.
  ///
  /// In en, this message translates to:
  /// **'Restore “{name}” to {when}?'**
  String versionsConfirmTitle(String name, String when);

  /// In that question.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page goes back to how it was.} other{{count} pages go back to how they were.}}'**
  String versionsConfirmBack(int count);

  /// In that question.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page or section comes back.} other{{count} pages or sections come back.}}'**
  String versionsConfirmReturns(int count);

  /// In that question.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page or section goes to the recycle bin.} other{{count} pages or sections go to the recycle bin.}}'**
  String versionsConfirmToBin(int count);

  /// Last line of that question.
  ///
  /// In en, this message translates to:
  /// **'You can undo this.'**
  String get versionsConfirmUndo;

  /// Notice after Restore all, with Undo.
  ///
  /// In en, this message translates to:
  /// **'Restored “{name}” to {when}.'**
  String versionsRestoredNotice(String name, String when);

  /// Name of a copy made from an earlier version or a backup: Week 3 (10 Mar). Saved with the notebook.
  ///
  /// In en, this message translates to:
  /// **'{name} ({date})'**
  String versionsCopyName(String name, String date);

  /// Notice after Restore as a copy.
  ///
  /// In en, this message translates to:
  /// **'Copied “{name}” as it was on {date}.'**
  String versionsCopiedNotice(String name, String date);

  /// When a backup copy holds no notebook file.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open this backup, as it has no notebook file. Nothing was changed. Try a newer one.'**
  String get backupNoNotebook;

  /// Heading in Open from folder, above backup folders found.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backupsHeading;

  /// Under a backup folder in Open from folder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dated copy} other{{count} dated copies}}'**
  String backupCopies(int count);

  /// When Undo after a restore is refused because someone changed the same things since.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo, as it has changed since. Nothing was changed. Restore it from Earlier versions instead.'**
  String get versionsUndoChangedSince;

  /// When Undo after a restore couldn't be worked out.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo. Nothing was changed. Restore it from Earlier versions instead.'**
  String get versionsUndoFailed;

  /// Shown when a restore finds the page has changed since the Earlier versions window was opened; the comparison is read again.
  ///
  /// In en, this message translates to:
  /// **'This changed since you opened it. The comparison is up to date now.'**
  String get versionsChangedSinceOpen;

  /// Name of the backup every notebook gets on this device without being set up.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get backupOnThisDevice;

  /// Menu item on a box in an earlier version of a page: put just this box back as it was.
  ///
  /// In en, this message translates to:
  /// **'Restore box'**
  String get versionsRestoreBox;

  /// Under "Notebook list is read-only": a newer Openote wrote the list of notebooks, so this one only reads it.
  ///
  /// In en, this message translates to:
  /// **'A newer Openote last used your notebook list. Notebooks you add, rename or delete now are forgotten at the next start.\n\nUpdate Openote to fix this.'**
  String get saveProblemListLocked;

  /// Shown once after start-up when the list of notebooks was damaged and Openote rebuilt it.
  ///
  /// In en, this message translates to:
  /// **'Your notebook list was automatically repaired.'**
  String get listRepaired;

  /// Free up space or Update storage could not run: a newer Openote wrote part of this notebook or the list of notebooks.
  ///
  /// In en, this message translates to:
  /// **'Update Openote first. Nothing has changed.'**
  String get storageNeedsUpdate;

  /// Free up space or Update storage could not run: the notebook folder could not be opened or found.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the notebook folder. Nothing has changed.'**
  String get storageNoFolder;

  /// Free up space could not run: some pictures are not yet copied into the notebook folder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 picture or drawing isn’t safe in the notebook folder yet. Keep the notebook open for a minute, then try again.} other{{count} pictures or drawings aren’t safe in the notebook folder yet. Keep the notebook open for a minute, then try again.}}'**
  String storagePicturesNotSafe(int count);

  /// Free up space could not run until the notebook is opened again by this version.
  ///
  /// In en, this message translates to:
  /// **'Close the notebook, open it again, then try again.'**
  String get storageReopen;

  /// Free up space or Update storage could not run: the notebook is not open.
  ///
  /// In en, this message translates to:
  /// **'Open the notebook first.'**
  String get storageNotOpen;

  /// Free up space or Update storage could not run: Openote is already doing this for a notebook.
  ///
  /// In en, this message translates to:
  /// **'Openote is busy with a notebook. Try again when it finishes.'**
  String get storageBusy;

  /// Free up space or Update storage could not run: the free space on the disk could not be measured.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t check the free space, so nothing has changed.'**
  String get storageNoSpaceCheck;

  /// Free up space or Update storage could not run: not enough free space. {needed} and {free} are sizes such as 120 MB.
  ///
  /// In en, this message translates to:
  /// **'This needs {needed} free, and the disk has {free}. Nothing has changed.'**
  String storageNeedsSpace(String needed, String free);

  /// Free up space could not run: another program or window has the notebook open.
  ///
  /// In en, this message translates to:
  /// **'Something else is using this notebook. Close it, then try again.'**
  String get storageInUse;

  /// Free up space stopped partway. Nothing was lost.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t finish freeing up space. Your pictures and drawings are safe.'**
  String get storageFreeUpFailed;

  /// Update storage did nothing: it was already done.
  ///
  /// In en, this message translates to:
  /// **'Already updated.'**
  String get storageAlreadyUpdated;

  /// Undo storage update did nothing: it was already undone.
  ///
  /// In en, this message translates to:
  /// **'Already undone.'**
  String get storageAlreadyUndone;

  /// Update storage could not run: the notebook’s history could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read the notebook’s history. Nothing has changed.'**
  String get storageHistoryUnreadable;

  /// Update storage could not run: the notebook has no history yet.
  ///
  /// In en, this message translates to:
  /// **'There’s no history yet. Change something, then try again.'**
  String get storageNoHistory;

  /// Update storage could not run: the history does not describe some pages or sections.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The history is missing 1 page or section, so nothing has changed.} other{The history is missing {count} pages or sections, so nothing has changed.}}'**
  String storageHistoryMissing(int count);

  /// Update storage failed partway and was rolled back.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update storage. Your notes haven’t changed.'**
  String get storageUpdateFailed;

  /// Undo storage update failed partway and was rolled back.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo the update. Your notes haven’t changed.'**
  String get storageUndoFailed;

  /// Looking for unused videos stopped: part of the notebook could not be read just then.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read part of this notebook, so nothing was removed. Try again shortly.'**
  String get storagePartUnreadable;

  /// Looking for unused videos waits: the notebook is still saving.
  ///
  /// In en, this message translates to:
  /// **'Still saving. Try again shortly.'**
  String get storageStillSaving;

  /// Looking for unused videos waits: changes from another device are still being added.
  ///
  /// In en, this message translates to:
  /// **'Changes are still arriving. Try again shortly.'**
  String get storageChangesArriving;

  /// Looking for unused videos stopped: the list of recent deletions could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t check recent deletions, so no videos were removed.'**
  String get storageDeletionsUnreadable;

  /// Free up space could not shrink any handwriting. The reason is under Details.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t shrink handwriting.'**
  String get storageShrinkFailed;

  /// Status bar, while Openote updates old tables in this notebook by itself.
  ///
  /// In en, this message translates to:
  /// **'Updating tables…'**
  String get storageUpdatingTables;

  /// Status bar, while Openote stores old handwriting more compactly by itself.
  ///
  /// In en, this message translates to:
  /// **'Shrinking handwriting…'**
  String get storageShrinkingHandwriting;

  /// Status bar, after Openote stored old handwriting more compactly by itself.
  ///
  /// In en, this message translates to:
  /// **'Handwriting shrunk.'**
  String get storageHandwritingShrunk;

  /// Tooltip on the H2 button.
  ///
  /// In en, this message translates to:
  /// **'Heading 2'**
  String get barHeading2;

  /// Tooltip on the H3 button.
  ///
  /// In en, this message translates to:
  /// **'Heading 3'**
  String get barHeading3;

  /// Eraser kind: rubs out only where it touches.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get eraserArea;

  /// Eraser kind: removes every stroke it touches, whole.
  ///
  /// In en, this message translates to:
  /// **'Stroke'**
  String get eraserStroke;

  /// Draw row: the pen follows the hand (no shape).
  ///
  /// In en, this message translates to:
  /// **'Freehand'**
  String get inkShapeFreehand;

  /// Draw row shape button. Shift is the key name on the keyboard.
  ///
  /// In en, this message translates to:
  /// **'Line (hold Shift to keep it straight)'**
  String get inkShapeLine;

  /// Draw row shape button.
  ///
  /// In en, this message translates to:
  /// **'Arrow (hold Shift to keep it straight)'**
  String get inkShapeArrow;

  /// Draw row shape button.
  ///
  /// In en, this message translates to:
  /// **'Rectangle (hold Shift for a square)'**
  String get inkShapeRectangle;

  /// Draw row shape button.
  ///
  /// In en, this message translates to:
  /// **'Ellipse (hold Shift for a circle)'**
  String get inkShapeEllipse;

  /// Draw row shape button.
  ///
  /// In en, this message translates to:
  /// **'Triangle'**
  String get inkShapeTriangle;

  /// A colour choice: dark on a light page, light on a dark one.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get colourAutomatic;

  /// Tooltip on Automatic in the colour window.
  ///
  /// In en, this message translates to:
  /// **'Dark on light pages, light on dark pages'**
  String get colourAutomaticTip;

  /// Colour picker: the row that opens the colour wheel, to make any colour.
  ///
  /// In en, this message translates to:
  /// **'More colours'**
  String get colourMore;

  /// Colour picker: heading over Openote's own colours for this job (the pen colours for text).
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get colourSuggested;

  /// Colour picker: heading over the grid of ten colours in three shades and the greys.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get colourGrid;

  /// Colour picker: heading over the colours the person has made on the wheel. Same name as in colourKept.
  ///
  /// In en, this message translates to:
  /// **'My colours'**
  String get colourMine;

  /// Hover on the dashed + at the end of My colours: it opens the colour wheel.
  ///
  /// In en, this message translates to:
  /// **'Make a colour'**
  String get colourMineAdd;

  /// Colour picker, beside the Use button under the wheel: using the colour also keeps it in My colours.
  ///
  /// In en, this message translates to:
  /// **'Kept in My colours'**
  String get colourKept;

  /// Colour picker button under the wheel: colour the selection with the colour made, and keep it.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get colourUse;

  /// Right-click or long-press menu on one of My colours: take it out of the list.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get colourRemove;

  /// Hover on the small cross on one of My colours.
  ///
  /// In en, this message translates to:
  /// **'Remove from My colours'**
  String get colourRemoveTip;

  /// Line in the colour picker after one of My colours was removed, beside Undo. Text already in that colour keeps it.
  ///
  /// In en, this message translates to:
  /// **'Colour removed'**
  String get colourRemoved;

  /// Colour picker for a highlight, first row: take the highlight off.
  ///
  /// In en, this message translates to:
  /// **'No highlight'**
  String get colourNoHighlight;

  /// Colour picker for a box's background, first row: take the background colour off.
  ///
  /// In en, this message translates to:
  /// **'No background'**
  String get colourNoBackground;

  /// Colour picker: the slider under the wheel that makes the colour darker or lighter.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get colourBrightness;

  /// Screen-reader name of the colour wheel.
  ///
  /// In en, this message translates to:
  /// **'Colour wheel'**
  String get colourWheel;

  /// Name of a pen or highlighter colour (tooltip on its swatch).
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colourBlue;

  /// Name of a pen colour.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colourRed;

  /// Name of a pen or highlighter colour.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colourGreen;

  /// Name of a pen colour.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get colourPurple;

  /// Name of a pen colour.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get colourGold;

  /// Name of a highlighter colour.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colourYellow;

  /// Name of a highlighter colour.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get colourPink;

  /// Tooltip on Automatic under Draw with your finger.
  ///
  /// In en, this message translates to:
  /// **'Fingers stop drawing once you use a pen'**
  String get touchDrawAutoTip;

  /// Title of the colour window when choosing a highlight colour.
  ///
  /// In en, this message translates to:
  /// **'Highlight colour'**
  String get colourHighlightTitle;

  /// Font window: the search box.
  ///
  /// In en, this message translates to:
  /// **'Search fonts'**
  String get fontSearch;

  /// Font window: nothing matches the search.
  ///
  /// In en, this message translates to:
  /// **'No matching fonts.'**
  String get fontNoMatch;

  /// Font window: the app’s own font, the first entry.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get fontDefault;

  /// Font window: a sample line shown in each font. A short sentence using as many letters of the language as possible.
  ///
  /// In en, this message translates to:
  /// **'The quick brown fox jumps over the lazy dog'**
  String get fontSample;

  /// Page row: the page is in pages; this switches it to an endless canvas.
  ///
  /// In en, this message translates to:
  /// **'Switch to canvas'**
  String get objectRowSwitchToCanvas;

  /// Page row: the page is an endless canvas; this switches it to pages.
  ///
  /// In en, this message translates to:
  /// **'Switch to pages'**
  String get objectRowSwitchToPages;

  /// Toolbar icon, shown when a newer Openote is out. The window it opens gives the version.
  ///
  /// In en, this message translates to:
  /// **'Update Openote'**
  String get barUpdateOpenote;

  /// Toolbar: the menu holding the buttons that do not fit the window.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get barMore;

  /// Right-click on a box: stop it moving when the pen or mouse brushes it.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get menuPin;

  /// Right-click on a pinned box: let it move again.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get menuUnpin;

  /// Right-click on a PDF page: pin every page of the same PDF.
  ///
  /// In en, this message translates to:
  /// **'Pin all PDF pages'**
  String get menuPinAllPdf;

  /// Right-click on a pinned PDF page: unpin every page of the same PDF.
  ///
  /// In en, this message translates to:
  /// **'Unpin all PDF pages'**
  String get menuUnpinAllPdf;

  /// After Pin all PDF pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Pinned 1 page.} other{Pinned {count} pages.}}'**
  String menuPinnedPages(int count);

  /// After Unpin all PDF pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Unpinned 1 page.} other{Unpinned {count} pages.}}'**
  String menuUnpinnedPages(int count);

  /// Right-click on a picture: save a copy of it as a file.
  ///
  /// In en, this message translates to:
  /// **'Save picture as'**
  String get menuSavePicture;

  /// Right-click on a PDF page: open the PDF in the viewer.
  ///
  /// In en, this message translates to:
  /// **'Open PDF'**
  String get menuOpenPdf;

  /// Right-click on a page link: turn it into a window onto that page.
  ///
  /// In en, this message translates to:
  /// **'Show as window'**
  String get menuShowAsWindow;

  /// Right-click on a window: turn it into a link to its page.
  ///
  /// In en, this message translates to:
  /// **'Change to link'**
  String get menuChangeToLink;

  /// Right-click on a box: its fill colour. Also the colour window’s title.
  ///
  /// In en, this message translates to:
  /// **'Background colour'**
  String get menuBackgroundColour;

  /// Right-click on a box with a fill: take the fill off.
  ///
  /// In en, this message translates to:
  /// **'Remove background'**
  String get menuRemoveBackground;

  /// Right-click: cut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get menuCut;

  /// Right-click: paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get menuPaste;

  /// Right-click: join the selected drawings into one.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get menuGroup;

  /// Right-click: split a group back into its drawings.
  ///
  /// In en, this message translates to:
  /// **'Ungroup'**
  String get menuUngroup;

  /// Right-click: draw this box over the others.
  ///
  /// In en, this message translates to:
  /// **'Bring to front'**
  String get menuBringToFront;

  /// Right-click: draw this box under the others.
  ///
  /// In en, this message translates to:
  /// **'Send to back'**
  String get menuSendToBack;

  /// Right-click: delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get menuDelete;

  /// The Delete key’s name as printed on keyboards, shown beside Delete in a menu.
  ///
  /// In en, this message translates to:
  /// **'Del'**
  String get menuDeleteKey;

  /// Right-click on the page: its background (blank, grid, dots, ruled).
  ///
  /// In en, this message translates to:
  /// **'Page background'**
  String get pageBackground;

  /// Saving a picture that has not synced to this device yet.
  ///
  /// In en, this message translates to:
  /// **'That picture hasn’t arrived yet. Try again after it syncs.'**
  String get pictureNotHere;

  /// Opening a PDF that has not synced to this device yet.
  ///
  /// In en, this message translates to:
  /// **'That PDF hasn’t arrived yet. Try again after it syncs.'**
  String get pdfNotHere;

  /// After saving a copy of a picture. {path} is where it went.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}.'**
  String savedTo(String path);

  /// Shown while files are dragged over the page.
  ///
  /// In en, this message translates to:
  /// **'Drop to add'**
  String get dropToAdd;

  /// After files were dropped on the page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 item.} other{Added {count} items.}}'**
  String dropAdded(int count);

  /// A folder was dropped on the page.
  ///
  /// In en, this message translates to:
  /// **'Folders can’t be added. Drop files instead.'**
  String get dropNoFolders;

  /// Something dropped on the page could not be added.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add that.'**
  String get dropFailed;

  /// Clicking a web link failed. {address} is the link.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open {address}.'**
  String linkCouldNotOpen(String address);

  /// A box showing part of another page, live. The Insert window dialog’s title, and what a screen reader calls the box.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get windowTitle;

  /// Under the Window dialog’s title.
  ///
  /// In en, this message translates to:
  /// **'A live view of part of another page.'**
  String get windowExplain;

  /// Window dialog: the search box for a page.
  ///
  /// In en, this message translates to:
  /// **'Find a page'**
  String get windowFindPage;

  /// Window dialog: no page matches the search.
  ///
  /// In en, this message translates to:
  /// **'No matching pages.'**
  String get windowNoMatch;

  /// Window dialog: go back and pick another page.
  ///
  /// In en, this message translates to:
  /// **'Change page'**
  String get windowChangePage;

  /// Window dialog: how to choose the part of the page to show.
  ///
  /// In en, this message translates to:
  /// **'Drag over “{title}” to choose what to show.'**
  String windowDragOver(String title);

  /// Window dialog: the page you are on, in the list of pages.
  ///
  /// In en, this message translates to:
  /// **'{title} (this page)'**
  String windowThisPage(String title);

  /// Window dialog: show the whole page rather than an area.
  ///
  /// In en, this message translates to:
  /// **'Whole page'**
  String get windowWholePage;

  /// Window dialog: no area chosen yet.
  ///
  /// In en, this message translates to:
  /// **'Drag to choose an area'**
  String get windowDragArea;

  /// Window dialog: an area has been chosen.
  ///
  /// In en, this message translates to:
  /// **'Area chosen'**
  String get windowAreaChosen;

  /// Window dialog: the button that adds the window.
  ///
  /// In en, this message translates to:
  /// **'Insert window'**
  String get windowInsert;

  /// A window made by a newer Openote, which this one cannot draw.
  ///
  /// In en, this message translates to:
  /// **'Update Openote to see this window.'**
  String get windowNewer;

  /// The page a window shows has been deleted.
  ///
  /// In en, this message translates to:
  /// **'This window’s page was deleted.'**
  String get windowPageDeleted;

  /// A window set to show the whole of the page it sits on.
  ///
  /// In en, this message translates to:
  /// **'A window can’t show all of its own page.'**
  String get windowOwnPage;

  /// A window whose area is empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show yet.'**
  String get windowNothingYet;

  /// A window onto a page with a passcode, before it is given.
  ///
  /// In en, this message translates to:
  /// **'This page has a passcode.'**
  String get windowHasPasscode;

  /// Tooltip on a window’s name: open the page it shows.
  ///
  /// In en, this message translates to:
  /// **'Open “{title}”'**
  String windowOpen(String title);

  /// Tooltip on a window’s name when its page is in the recycle bin.
  ///
  /// In en, this message translates to:
  /// **'This page is in the recycle bin'**
  String get windowInBin;

  /// A window’s name when its page is in the recycle bin.
  ///
  /// In en, this message translates to:
  /// **'{title} (deleted)'**
  String windowDeletedTitle(String title);

  /// A window’s name when its page no longer exists.
  ///
  /// In en, this message translates to:
  /// **'Deleted page'**
  String get windowDeletedPage;

  /// Side panel: every tagged line in the notebook.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get panelTags;

  /// Side panel: the headings on this page.
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get panelOutline;

  /// Side panel: pages linking here and pages this one links to.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get panelLinks;

  /// Tooltip on a side panel’s close button. {panel} is its name.
  ///
  /// In en, this message translates to:
  /// **'Close {panel}'**
  String panelClose(String panel);

  /// Read aloud for a code box, then its code.
  ///
  /// In en, this message translates to:
  /// **'Code box. {code}'**
  String a11yCodeBox(String code);

  /// Read aloud for an equation, then the equation.
  ///
  /// In en, this message translates to:
  /// **'Equation. {equation}'**
  String a11yEquation(String equation);

  /// Read aloud for a file box. {name} is the file’s name.
  ///
  /// In en, this message translates to:
  /// **'File: {name}'**
  String a11yFile(String name);

  /// Read aloud for a flashcard. {question} is its question side.
  ///
  /// In en, this message translates to:
  /// **'Flashcard: {question}'**
  String a11yFlashcard(String question);

  /// Read aloud for a graph.
  ///
  /// In en, this message translates to:
  /// **'Graph of {equation}'**
  String a11yGraph(String equation);

  /// Read aloud for a box that works out an equation’s value.
  ///
  /// In en, this message translates to:
  /// **'Evaluate {equation}'**
  String a11yEvaluate(String equation);

  /// A box this version cannot show, on the page and read aloud.
  ///
  /// In en, this message translates to:
  /// **'Unknown box'**
  String get a11yUnknownBox;

  /// The page title field, before anything is typed.
  ///
  /// In en, this message translates to:
  /// **'Page title'**
  String get pageTitleHint;

  /// Read aloud for the page title.
  ///
  /// In en, this message translates to:
  /// **'Page title: {title}'**
  String pageTitleA11y(String title);

  /// Button on a selected box. {keys} is the keyboard shortcut, already written the way this device shows keys (Ctrl+B, or ⌘B on a Mac).
  ///
  /// In en, this message translates to:
  /// **'Duplicate ({keys})'**
  String canvasDuplicate(String keys);

  /// What a new table’s top cells say until they are typed over.
  ///
  /// In en, this message translates to:
  /// **'Header'**
  String get tableHeader;

  /// A full date with its weekday, as under a page title: Mon 3 Nov 2026. The names come from weekdaysShort and monthsShort.
  ///
  /// In en, this message translates to:
  /// **'{weekday} {day} {month} {year}'**
  String dateDayFullYear(String weekday, String day, String month, String year);

  /// Written in a PDF, in place of a page the export could not draw.
  ///
  /// In en, this message translates to:
  /// **'This page couldn’t be exported. Open it in Openote and export it on its own.'**
  String get exportPageFailed;

  /// After a PDF export: pages that could not be drawn normally went in as a picture of the page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page is in as a picture, as it couldn’t be drawn normally.} other{{count} pages are in as pictures, as they couldn’t be drawn normally.}}'**
  String expPagesPictured(int count);

  /// After a PDF export: pages that could not be exported at all; each has a sheet saying so.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page couldn’t be exported. Open it and export it on its own.} other{{count} pages couldn’t be exported. Open each one and export it on its own.}}'**
  String expPagesNotExported(int count);

  /// A planner row for an exam in a section with no name.
  ///
  /// In en, this message translates to:
  /// **'Untitled section'**
  String get planUntitledSection;

  /// Under a calendar event that repeats in a way Openote cannot follow.
  ///
  /// In en, this message translates to:
  /// **'Repeats. Later dates aren’t shown.'**
  String get planRepeats;

  /// A meeting link from an app Openote has no name for: Join Online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get planOnline;

  /// Adding a calendar: nothing was pasted.
  ///
  /// In en, this message translates to:
  /// **'Paste a calendar address.'**
  String get calNoAddress;

  /// Adding a calendar from a file that could not be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that file.'**
  String get calUnreadableFile;

  /// What was pasted is not a web address.
  ///
  /// In en, this message translates to:
  /// **'That isn’t a web address.'**
  String get calNotAddress;

  /// The calendar file is bigger than Openote takes. {size} is in MB.
  ///
  /// In en, this message translates to:
  /// **'That calendar is too big. The limit is {size} MB.'**
  String calTooBig(String size);

  /// The address answered, but not with a calendar (often a sign-in page).
  ///
  /// In en, this message translates to:
  /// **'That address isn’t a calendar.'**
  String get calNotCalendar;

  /// The calendar asks for a password. Google’s own menu words in each language.
  ///
  /// In en, this message translates to:
  /// **'That calendar needs a password. Use its private address instead. In Google Calendar: Settings ▸ your calendar ▸ “Secret address in iCal format”.'**
  String get calNeedsPassword;

  /// Nothing at the calendar’s address (404).
  ///
  /// In en, this message translates to:
  /// **'Nothing is at that address. Check it hasn’t expired.'**
  String get calNotFound;

  /// The calendar server asked Openote to slow down (429).
  ///
  /// In en, this message translates to:
  /// **'The calendar server is busy. Try again in a few minutes.'**
  String get calBusy;

  /// The calendar server failed (5xx).
  ///
  /// In en, this message translates to:
  /// **'The calendar server has a problem. Try again later.'**
  String get calServerProblem;

  /// Any other HTTP status from the calendar server. {code} is the number.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the calendar (error {code}).'**
  String calStatus(String code);

  /// The calendar’s address could not be reached.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach that address. Check it and your connection.'**
  String get calUnreachable;

  /// A secure connection to the calendar server could not be made.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t connect securely to that server.'**
  String get calInsecure;

  /// The calendar server did not answer in time.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to answer.'**
  String get calTimeout;

  /// The server hung up before the whole calendar arrived.
  ///
  /// In en, this message translates to:
  /// **'The calendar didn’t finish downloading. Download the .ics file and paste its location here.'**
  String get calUnfinished;

  /// A calendar could not be loaded for a reason Openote cannot name.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the calendar.'**
  String get calUnknown;

  /// Exporting as a folder, where a folder of that name is already.
  ///
  /// In en, this message translates to:
  /// **'That folder already exists.'**
  String get exportFolderExists;

  /// The folder chooser’s button when importing a folder of Markdown.
  ///
  /// In en, this message translates to:
  /// **'Import this folder'**
  String get importThisFolder;

  /// A board column’s heading in an exported Markdown file, when it has no name.
  ///
  /// In en, this message translates to:
  /// **'Column'**
  String get exportColumn;

  /// In an exported file, in place of a window onto a page with a passcode.
  ///
  /// In en, this message translates to:
  /// **'Window onto a locked page'**
  String get exportWindowLocked;

  /// In an exported file, in place of a window. {title} is its page.
  ///
  /// In en, this message translates to:
  /// **'Window: {title}'**
  String exportWindowOnto(String title);

  /// At the foot of an exported Markdown page that has a drawing.
  ///
  /// In en, this message translates to:
  /// **'Markdown can’t show this page’s drawing. Export it as a PDF to see it.'**
  String get exportMdNoDrawing;

  /// The import card’s heading while a OneNote import runs.
  ///
  /// In en, this message translates to:
  /// **'Importing notes'**
  String get importTitle;

  /// On the import card, so nobody waits for it.
  ///
  /// In en, this message translates to:
  /// **'Pages appear in the sidebar as they arrive. You can use them straight away.'**
  String get importArriveNote;

  /// Hide the import card; the import carries on.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get importHide;

  /// Stop the import, keeping what has arrived.
  ///
  /// In en, this message translates to:
  /// **'Stop import'**
  String get importStop;

  /// Under the import’s progress bar.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} pages'**
  String importPagesOf(int done, int total);

  /// Heading of the import card when the import failed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get importFailedTitle;

  /// Heading of the import card when the import was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Import cancelled'**
  String get importCancelledTitle;

  /// Heading of the import card when the notebook is ready.
  ///
  /// In en, this message translates to:
  /// **'Notebook ready'**
  String get importReadyTitle;

  /// Button on the import card: open the imported notebook.
  ///
  /// In en, this message translates to:
  /// **'Open notebook'**
  String get importOpenNotebook;

  /// The chosen file could not be read from disk.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that file.'**
  String get importNoLocation;

  /// A file import finished. {what} lists what came, such as “332 pages and 40 pictures”.
  ///
  /// In en, this message translates to:
  /// **'Imported {what}.'**
  String importFileDone(String what);

  /// A file import finished, but some sections could not be read.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported {what}. Couldn’t read 1 section.} other{Imported {what}. Couldn’t read {count} sections.}}'**
  String importFileDoneSkipped(String what, int count);

  /// A file import found nothing it could read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read anything in that file.'**
  String get importNothingReadable;

  /// A file import failed. The technical reason is under Details (advanced).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t import the file.'**
  String get importFileFailed;

  /// Part of “Not imported: …”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 section, to be retried} other{{count} sections, to be retried}}'**
  String importLostSections(int count);

  /// Part of “Not imported: …”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page, to be retried} other{{count} pages, to be retried}}'**
  String importLostPages(int count);

  /// Part of “Not imported: …”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{handwriting on 1 page} other{handwriting on {count} pages}}'**
  String importLostInk(int count);

  /// Part of “Not imported: …”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 picture} other{{count} pictures}}'**
  String importLostPictures(int count);

  /// Part of “Not imported: …”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String importLostFiles(int count);

  /// What a file import brought. {n} is {count} with the reader’s thousands separator.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{n} pages}}'**
  String arrivalPages(int count, String n);

  /// What a file import brought.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 picture} other{{n} pictures}}'**
  String arrivalPictures(int count, String n);

  /// What a file import brought: strokes of handwriting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 handwriting stroke} other{{n} handwriting strokes}}'**
  String arrivalStrokes(int count, String n);

  /// What a file import brought.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tag} other{{n} tags}}'**
  String arrivalTags(int count, String n);

  /// The last two of a list: “332 pages, 40 pictures and 12 tags”.
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String listAnd(String first, String last);

  /// A spreadsheet was bigger than a table holds.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} of {total} rows. A table holds up to {rows} × {columns}.'**
  String importCsvCapped(int count, int total, int rows, int columns);

  /// A OneNote notebook with no name.
  ///
  /// In en, this message translates to:
  /// **'Untitled notebook'**
  String get importUntitledNotebook;

  /// An imported section with no name.
  ///
  /// In en, this message translates to:
  /// **'Section'**
  String get importUnnamedSection;

  /// An imported page with no title.
  ///
  /// In en, this message translates to:
  /// **'Imported page'**
  String get importUnnamedPage;

  /// An imported file with no name.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get importUnnamedFile;

  /// The file chooser’s kind for a .one file.
  ///
  /// In en, this message translates to:
  /// **'OneNote section'**
  String get importOneNoteSection;

  /// While a .one file is read.
  ///
  /// In en, this message translates to:
  /// **'Reading the section…'**
  String get importReadingSection;

  /// While a .one file’s pages are written.
  ///
  /// In en, this message translates to:
  /// **'Importing page {done} of {total}…'**
  String importPageOf(int done, int total);

  /// Strip over a notebook whose import was stopped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Import stopped with 1 page to go.} other{Import stopped with {count} pages to go.}}'**
  String unfinishedStopped(int count);

  /// As above, when the count is not known.
  ///
  /// In en, this message translates to:
  /// **'Import stopped with some pages to go.'**
  String get unfinishedStoppedSome;

  /// Strip over a notebook still being imported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Still importing: 1 page to go.} other{Still importing: {count} pages to go.}}'**
  String unfinishedArriving(int count);

  /// As above, when the count is not known.
  ///
  /// In en, this message translates to:
  /// **'Some pages are still to come.'**
  String get unfinishedArrivingSome;

  /// Button: carry on with an unfinished import now.
  ///
  /// In en, this message translates to:
  /// **'Finish now'**
  String get unfinishedFinishNow;

  /// Stop offering to finish an unfinished import.
  ///
  /// In en, this message translates to:
  /// **'Don’t finish'**
  String get unfinishedLeave;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Your Microsoft sign-in expired. Sign in again.'**
  String get graphSignedOut;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'This copy of Openote can’t sign in to Microsoft.'**
  String get graphNoSignInSetUp;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open your browser to sign in.'**
  String get graphNoBrowser;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Sign-in wasn’t finished, so nothing was imported.'**
  String get graphSignInUnfinished;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'That sign-in didn’t match, so it was refused.'**
  String get graphSignInMismatch;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach Microsoft. Check your internet. Imported pages are safe.'**
  String get graphUnreachable;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read Microsoft’s reply.'**
  String get graphUnreadableReply;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Your organisation hasn’t approved Openote. An administrator may need to allow it.'**
  String get graphNotApproved;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Microsoft refused this copy of Openote. It isn’t your account. Report this problem.'**
  String get graphAppRefused;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Openote needs your permission to read your notebooks.'**
  String get graphNeedsPermission;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Microsoft didn’t finish the sign-in.'**
  String get graphSignInRefused;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Microsoft is busy. Try again later.'**
  String get graphBusy;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read from OneNote.'**
  String get graphReadFailed;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Microsoft won’t let Openote read that notebook.'**
  String get graphNotebookRefused;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'That notebook is no longer in OneNote.'**
  String get graphNotebookGone;

  /// A reason a OneNote sign-in or import did not work.
  ///
  /// In en, this message translates to:
  /// **'Stopped.'**
  String get graphStopped;

  /// Heading of the browser page after a failed Microsoft sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed'**
  String get graphPageFailed;

  /// Heading of the browser page after signing in.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get graphPageSignedIn;

  /// The browser page after a failed sign-in.
  ///
  /// In en, this message translates to:
  /// **'You can close this tab.'**
  String get graphPageClose;

  /// The browser page after signing in.
  ///
  /// In en, this message translates to:
  /// **'You can close this tab and go back to Openote.'**
  String get graphPageBack;

  /// A reason a OneNote link import did not work.
  ///
  /// In en, this message translates to:
  /// **'That isn’t a OneNote link. Paste the whole link.'**
  String get graphLinkNotUnderstood;

  /// A reason a OneNote link import did not work.
  ///
  /// In en, this message translates to:
  /// **'Microsoft couldn’t open that link. It may have expired or you may not have access.'**
  String get graphLinkNotOpenable;

  /// A reason a OneNote link import did not work.
  ///
  /// In en, this message translates to:
  /// **'That link needs a different kind of account. Use another account.'**
  String get graphWrongAccountKind;

  /// A reason a OneNote link import did not work.
  ///
  /// In en, this message translates to:
  /// **'Links to personal notebooks aren’t ready yet. Use a file instead.'**
  String get graphLinkPersonalSoon;

  /// A reason a OneNote link import did not work.
  ///
  /// In en, this message translates to:
  /// **'That link asks for a sign-in. Ask the owner to share it with anyone who has the link, then paste it again.'**
  String get graphLinkNotPublic;

  /// A reason a OneNote link import did not work.
  ///
  /// In en, this message translates to:
  /// **'This device is missing the browser part Openote needs for links. Use a file instead.'**
  String get graphNoBrowserComponent;

  /// Shown after a link import when part of the notebook is not shared through the link.
  ///
  /// In en, this message translates to:
  /// **'Some of this notebook isn’t shared through the link. Ask the owner to share all of it.'**
  String get oneNoteLinkPartHidden;

  /// Shown while a pasted OneNote link is being opened.
  ///
  /// In en, this message translates to:
  /// **'Opening the link…'**
  String get linkStageOpening;

  /// Shown while Microsoft’s page for the pasted link loads.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Microsoft to show the notebook…'**
  String get linkStageWaiting;

  /// Shown while the notebook’s files are being listed.
  ///
  /// In en, this message translates to:
  /// **'Listing the notebook’s files…'**
  String get linkStageListing;

  /// Shown while the notebook’s files are brought in one by one.
  ///
  /// In en, this message translates to:
  /// **'Downloading section {done} of {total}…'**
  String linkStageDownloading(int done, int total);

  /// Shown while the downloaded notebook files are read, one section at a time.
  ///
  /// In en, this message translates to:
  /// **'Reading section {done} of {total}…'**
  String linkStageReading(int done, int total);

  /// How much of a download has come, in megabytes: 45 of 180 MB.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} MB'**
  String linkAmountOf(int done, int total);

  /// Shown under the step when nothing has moved for a while, so the person knows it is still going.
  ///
  /// In en, this message translates to:
  /// **'Still working. Microsoft is slow to answer.'**
  String get linkStageSlow;

  /// The link import stopped getting anything from Microsoft for too long.
  ///
  /// In en, this message translates to:
  /// **'Microsoft stopped answering. Check your connection, then try again.'**
  String get graphLinkStalled;

  /// Quiet button under a failed link import: start it again with the same link.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get linkTryAgain;

  /// Second line of the card shown in place of a picture the file does not hold.
  ///
  /// In en, this message translates to:
  /// **'This picture is not in the file.'**
  String get pictureMissingWhy;

  /// A reason a OneNote link import did not work, on Linux.
  ///
  /// In en, this message translates to:
  /// **'Links need WebKitGTK. Install “libwebkit2gtk-4.1-0” (Debian, Ubuntu) or “webkit2gtk4.1” (Fedora), then try again.'**
  String get graphNoBrowserLinux;

  /// OneNote window: hint in the field for a pasted notebook link.
  ///
  /// In en, this message translates to:
  /// **'Paste the link here'**
  String get oneNoteLinkHint;

  /// A failed Microsoft sign-in, in Microsoft’s own words.
  ///
  /// In en, this message translates to:
  /// **'Microsoft said: {reason}'**
  String graphMicrosoftSaid(String reason);

  /// The update’s download did not finish or did not match its checksum.
  ///
  /// In en, this message translates to:
  /// **'The download didn’t finish or was damaged, so nothing was installed. Check your internet and try again.'**
  String get updateDownloadBroken;

  /// The update was not installed because its signature from Openote could not be confirmed (missing, wrong, or the check could not be fetched).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t confirm this update comes from Openote, so nothing was installed. Check your internet and try again, or download it yourself.'**
  String get updateNotVerified;

  /// The update’s installer would not start. The reason is under Details (advanced).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start the installer.'**
  String get updateInstallerFailed;

  /// After release notes that were cut short.
  ///
  /// In en, this message translates to:
  /// **'Read more on the download page.'**
  String get updateReadMore;

  /// Release notes: show all of them.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get updateShowMore;

  /// Release notes: show fewer.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get updateShowLess;

  /// Tooltip on the save indicator after a failed save. {problem} is what went wrong.
  ///
  /// In en, this message translates to:
  /// **'{problem} Press for details.'**
  String shellSaveProblemTip(String problem);

  /// Pen and touch test: what to do. The readings below it stay in English.
  ///
  /// In en, this message translates to:
  /// **'Draw in the box, hover the pen and press its buttons. Then copy the results into your report.'**
  String get penTestInstructions;

  /// Pen and touch test: inside the box.
  ///
  /// In en, this message translates to:
  /// **'Draw and hover here'**
  String get penTestDrawHere;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'Ctrl'**
  String get keyCtrl;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get keyShift;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get keyEnter;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'Esc'**
  String get keyEsc;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get keySpace;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get keyBackspace;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'PgUp'**
  String get keyPageUp;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'PgDn'**
  String get keyPageDown;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get keyHome;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get keyEnd;

  /// A key name as printed on keyboards in this language. Shown in the keyboard shortcuts list; tooltips that name the key must spell it the same way.
  ///
  /// In en, this message translates to:
  /// **'Menu key'**
  String get keyMenu;

  /// The right mouse button, in the keyboard shortcuts list.
  ///
  /// In en, this message translates to:
  /// **'Right-click'**
  String get keyRightClick;

  /// Keyboard shortcuts list: a group heading, for where these keys work.
  ///
  /// In en, this message translates to:
  /// **'Anywhere'**
  String get kmAnywhere;

  /// Keyboard shortcuts list: a group heading, for where these keys work.
  ///
  /// In en, this message translates to:
  /// **'Writing'**
  String get kmWriting;

  /// Keyboard shortcuts list: a group heading, for where these keys work.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get kmPage;

  /// Keyboard shortcuts list: a group heading, for where these keys work.
  ///
  /// In en, this message translates to:
  /// **'Equations'**
  String get kmEquations;

  /// Keyboard shortcuts list: a group heading, for where these keys work.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get kmTables;

  /// Keyboard shortcuts list: a group heading, for where these keys work.
  ///
  /// In en, this message translates to:
  /// **'Code boxes'**
  String get kmCodeBoxes;

  /// Keyboard shortcuts list: a group heading, for where these keys work.
  ///
  /// In en, this message translates to:
  /// **'Boards'**
  String get kmBoards;

  /// Keyboard shortcuts list: a group heading, for where these keys work.
  ///
  /// In en, this message translates to:
  /// **'PDF viewer'**
  String get kmPdf;

  /// Keyboard shortcuts list: a group heading, for where these keys work.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get kmFind;

  /// Keyboard shortcuts list: the keys column, written in words.
  ///
  /// In en, this message translates to:
  /// **'Tab, after a word'**
  String get kmKeysAfterWord;

  /// Keyboard shortcuts list: the keys column, written in words.
  ///
  /// In en, this message translates to:
  /// **'Just start typing'**
  String get kmKeysJustType;

  /// Keyboard shortcuts list: the keys column, written in words.
  ///
  /// In en, this message translates to:
  /// **'( \" * … with text selected'**
  String get kmKeysWrap;

  /// Keyboard shortcuts list: the keys column, written in words. {space} is the Space key name.
  ///
  /// In en, this message translates to:
  /// **'A backslash, a name, then {space}'**
  String kmKeysSymbol(String space);

  /// Keyboard shortcuts list: the keys column, written in words.
  ///
  /// In en, this message translates to:
  /// **'/ then a number'**
  String get kmKeysSlash;

  /// Keyboard shortcuts list: the keys column, written in words. {space} is the Space key name.
  ///
  /// In en, this message translates to:
  /// **'= then {space}'**
  String kmKeysEqualsSpace(String space);

  /// Keyboard shortcuts list: the keys column, written in words. {esc} is the Escape key name.
  ///
  /// In en, this message translates to:
  /// **'{esc}, or ↓ from the last row'**
  String kmKeysLeaveTable(String esc);

  /// Keyboard shortcuts list: the keys column, written in words. {enter} is the Enter key name; {label} is the line at the foot of a board column.
  ///
  /// In en, this message translates to:
  /// **'{enter} on “{label}”'**
  String kmKeysAddCard(String enter, String label);

  /// The line at the foot of a board column that adds a card.
  ///
  /// In en, this message translates to:
  /// **'Add a card'**
  String get boardAddCard;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'This list'**
  String get kmThisList;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Next / previous page'**
  String get kmNextPrevPage;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Next / previous section'**
  String get kmNextPrevSection;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'New page after this one'**
  String get kmNewPage;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'New subpage'**
  String get kmNewSubpage;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Hide or show the sidebar'**
  String get kmSidebar;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'New equation, or turn the selected words into one'**
  String get kmNewEquation;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'New equation on its own line'**
  String get kmNewEquationLine;

  /// Keyboard shortcuts list: what the keys do. Pop-ups are reminders and calendar alerts.
  ///
  /// In en, this message translates to:
  /// **'Move between the sidebar, toolbar, page, panel and pop-ups'**
  String get kmMoveAround;

  /// Keyboard shortcuts list: what the keys do. {review} is the name of the Review list; {enter} and {del} are key names.
  ///
  /// In en, this message translates to:
  /// **'{review} (English only). ↑ and ↓ move, {enter} accepts, {del} ignores'**
  String kmReview(String review, String enter, String del);

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Open the menu here, or the selected box’s menu'**
  String get kmMenu;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Go back one step'**
  String get kmBack;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Bold / italic / underline'**
  String get kmBoldItalicUnderline;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Start a table. At the start of a line, indent'**
  String get kmTableOrIndent;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Italic. Again for bold, then both'**
  String get kmItalicLadder;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Code / subscript, then strikethrough / superscript / italic, then bold / equation'**
  String get kmMarkdownLadders;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Subscript / superscript (H₂O, x²)'**
  String get kmSubSuper;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Colour the selection. Again to remove'**
  String get kmColour;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Selection to UPPERCASE. Again for lowercase'**
  String get kmCase;

  /// Text right-click menu, with text selected: uppercase it, or lowercase it when it is already uppercase.
  ///
  /// In en, this message translates to:
  /// **'Change case'**
  String get menuChangeCase;

  /// Keyboard shortcuts list: what the keys do. {tags} is the five tag names, in order.
  ///
  /// In en, this message translates to:
  /// **'Tag the line: {tags}'**
  String kmTagLine(String tags);

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get kmPaste;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Swap a character and its U+ code'**
  String get kmUnicode;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Put them around the selection'**
  String get kmWrap;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Select the next / previous box'**
  String get kmSelectNextBox;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Select the nearest box that way'**
  String get kmSelectNearest;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Edit the selected box'**
  String get kmEditBox;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Write in the selected box'**
  String get kmWriteInBox;

  /// Keyboard shortcuts list: what the keys do. {shift} is the Shift key name.
  ///
  /// In en, this message translates to:
  /// **'Move the box (add {shift} for 1 px)'**
  String kmMoveBox(String shift);

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Select, Text, Pen, Highlighter, Eraser'**
  String get kmTools;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Copy / cut / paste boxes'**
  String get kmCopyBoxes;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Duplicate the box'**
  String get kmDuplicateBox;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Group / ungroup'**
  String get kmGroup;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Delete the selection'**
  String get kmDelete;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get kmRedo;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Print the page'**
  String get kmPrint;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Zoom in / out'**
  String get kmZoom;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get kmResetZoom;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'New equation'**
  String get kmEqStart;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Finish and keep writing'**
  String get kmEqFinish;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Next / previous empty box'**
  String get kmEqNextEmpty;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Move along, into fractions and roots'**
  String get kmEqLeftRight;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Move between top and bottom, or rows'**
  String get kmEqUpDown;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Symbols by name, such as \\alpha or \\sqrt'**
  String get kmEqSymbols;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'A fraction, such as 1/2'**
  String get kmEqFraction;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Become ≤ ≥ ≠ →'**
  String get kmEqBecome;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'A space, or finish a symbol name'**
  String get kmEqSpace;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Step into a fraction or root before deleting'**
  String get kmEqBackspace;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Subscript / superscript'**
  String get kmSubSuperShort;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Copy, cut or paste as LaTeX'**
  String get kmEqClipboard;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'New row'**
  String get kmNewRow;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'New column'**
  String get kmNewColumn;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Add the answer'**
  String get kmEqAnswer;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Next / previous cell. The last one adds a row'**
  String get kmTableTab;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Move between cells'**
  String get kmTableArrows;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Cell below. The last one adds a row'**
  String get kmTableEnter;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'New line in the cell'**
  String get kmTableNewLine;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Leave the table'**
  String get kmTableLeave;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Insert or delete a row or column'**
  String get kmTableMenu;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Indent'**
  String get kmIndent;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Open the board. Again to edit a card'**
  String get kmBoardOpen;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Move between cards and columns'**
  String get kmBoardArrows;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Move the card'**
  String get kmBoardMove;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'New card'**
  String get kmBoardNew;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Delete the card'**
  String get kmBoardDelete;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Leave the board'**
  String get kmBoardLeave;

  /// Keyboard shortcuts list: what the keys do. {good} is the Good grade.
  ///
  /// In en, this message translates to:
  /// **'Show answer. Again for {good}'**
  String kmStudyShow(String good);

  /// Keyboard shortcuts list: what the keys do. {grades} is the four grade names, in order.
  ///
  /// In en, this message translates to:
  /// **'Grade: {grades}'**
  String kmStudyGrade(String grades);

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Save the flashcard'**
  String get kmStudySave;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Previous / next page'**
  String get kmPdfPage;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'First / last page'**
  String get kmFirstLast;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Scroll'**
  String get kmScroll;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Select all / copy'**
  String get kmSelectAllCopy;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Open the find bar'**
  String get kmFindOpen;

  /// Keyboard shortcuts list: what the keys do.
  ///
  /// In en, this message translates to:
  /// **'Next / previous match'**
  String get kmFindMatch;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it.
  ///
  /// In en, this message translates to:
  /// **'Openote can’t save to this folder'**
  String get startBlockedTitle;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it. Windows’ own feature name, as Windows shows it in this language.
  ///
  /// In en, this message translates to:
  /// **'Windows Security’s “Controlled folder access” is blocking Openote.'**
  String get startBlockedGuarded;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it.
  ///
  /// In en, this message translates to:
  /// **'Openote isn’t allowed to save here.'**
  String get startBlockedDenied;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it. The reason is under Details (advanced).
  ///
  /// In en, this message translates to:
  /// **'Openote couldn’t save here.'**
  String get startBlockedFailed;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it. The folder follows on the next line.
  ///
  /// In en, this message translates to:
  /// **'Your notebooks are in:'**
  String get startNotebooksIn;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it.
  ///
  /// In en, this message translates to:
  /// **'Your notes are safe and unchanged.'**
  String get startNotesSafe;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it.
  ///
  /// In en, this message translates to:
  /// **'Copying your notebooks…'**
  String get startCopying;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it.
  ///
  /// In en, this message translates to:
  /// **'Copy notebooks'**
  String get startCopyNotebooks;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it.
  ///
  /// In en, this message translates to:
  /// **'Copies them to {folder}. The originals stay.'**
  String startCopiesTo(String folder);

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it. The reason is under Details (advanced).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t copy the notebooks.'**
  String get startCopyFailed;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it.
  ///
  /// In en, this message translates to:
  /// **'Or allow Openote to save here'**
  String get startAllowHere;

  /// Startup screen shown when Openote can read its notebooks folder but cannot save into it. Menu names are Windows’ own in this language (checked against Microsoft’s help article, 30 Nov 2026).
  ///
  /// In en, this message translates to:
  /// **'1. Open Windows Security, then Virus & threat protection.\n2. Under Ransomware protection, choose Manage ransomware protection.\n3. Choose Allow an app through Controlled folder access, then Add an allowed app, and pick Openote.\n4. Start Openote again.'**
  String get startAllowSteps;

  /// Startup screen shown when Openote failed to open; the error follows in full for a bug report.
  ///
  /// In en, this message translates to:
  /// **'Openote couldn’t start'**
  String get startFailedTitle;

  /// Startup screen shown when Openote failed to open; the error follows in full for a bug report.
  ///
  /// In en, this message translates to:
  /// **'Your notes aren’t affected. Report the problem and include the details below.'**
  String get startFailedBody;

  /// Added after the OneNote import message when some handwriting could not be decoded. Starts with a space.
  ///
  /// In en, this message translates to:
  /// **' Some handwriting couldn’t be read and was left out.'**
  String get nbSomeInkLeftOut;

  /// The file picker would not open. The reason is under Details.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the file picker.'**
  String get insertPickerFailed;

  /// Insert menu: a notice or progress line.
  ///
  /// In en, this message translates to:
  /// **'That file has no rows in it.'**
  String get insertTableNoRows;

  /// A video could not be copied into the notebook. The reason is under Details.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add the video.'**
  String get insertVideoFailed;

  /// Insert menu: a notice or progress line.
  ///
  /// In en, this message translates to:
  /// **'No other pages yet.'**
  String get insertNoOtherPages;

  /// Insert menu: a notice or progress line.
  ///
  /// In en, this message translates to:
  /// **'Opening the PDF…'**
  String get insertOpeningPdf;

  /// Insert menu: a notice or progress line.
  ///
  /// In en, this message translates to:
  /// **'Importing page {done} of {total}…'**
  String insertImportingPage(int done, int total);

  /// A button on a notice that opens the technical detail of a problem.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get commonDetails;

  /// A file box on the page.
  ///
  /// In en, this message translates to:
  /// **'Open in your usual app'**
  String get fileOpenInApp;

  /// Saves a copy of a file, video or PDF somewhere on this device.
  ///
  /// In en, this message translates to:
  /// **'Save a copy'**
  String get commonSaveCopy;

  /// A PDF on the page.
  ///
  /// In en, this message translates to:
  /// **'Open to read and copy'**
  String get pdfOpenToRead;

  /// A PDF on the page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page. Open to read and copy.} other{{count} pages. Open to read and copy.}}'**
  String pdfPagesOpen(int count);

  /// A web link box on the page.
  ///
  /// In en, this message translates to:
  /// **'Openote can’t open this link'**
  String get linkCantOpen;

  /// A web link box on the page.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the link.'**
  String get linkOpenFailed;

  /// A file box on the page.
  ///
  /// In en, this message translates to:
  /// **'The file is missing.'**
  String get fileMissing;

  /// A file box on a page, for an attached file that was too big to bring across when a notebook was imported.
  ///
  /// In en, this message translates to:
  /// **'This file is too big to bring across.'**
  String get fileTooBigToImport;

  /// A file box on a page, for an attached file that could not be read when a notebook was imported.
  ///
  /// In en, this message translates to:
  /// **'This file could not be read.'**
  String get fileNotReadableToImport;

  /// A file box on the page.
  ///
  /// In en, this message translates to:
  /// **'No app on this device opens this kind of file. Save a copy instead.'**
  String get fileNoApp;

  /// A video box on the page.
  ///
  /// In en, this message translates to:
  /// **'No app on this device opens this kind of file.'**
  String get videoNoApp;

  /// A file could not be opened. The reason is under Details.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the file.'**
  String get fileOpenFailed;

  /// A file box on the page.
  ///
  /// In en, this message translates to:
  /// **'Run this file?'**
  String get fileRunTitle;

  /// A file box on the page.
  ///
  /// In en, this message translates to:
  /// **'This file is a program, so opening it runs it. Only run it if you know what it is and where it came from.'**
  String get fileRunBody;

  /// A file box on the page.
  ///
  /// In en, this message translates to:
  /// **'Save a copy instead'**
  String get fileSaveCopyInstead;

  /// A file box on the page.
  ///
  /// In en, this message translates to:
  /// **'Run it'**
  String get fileRunIt;

  /// A copy of a file or video could not be saved. The reason is under Details.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the copy.'**
  String get copyFailed;

  /// On the face of a PDF whose file has not arrived.
  ///
  /// In en, this message translates to:
  /// **'Not here yet. It may still be syncing.'**
  String get pdfNotHereYet;

  /// A picture box on the page.
  ///
  /// In en, this message translates to:
  /// **'Picture missing'**
  String get pictureMissing;

  /// The name of a video that has none.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get videoDefaultName;

  /// A video box on the page.
  ///
  /// In en, this message translates to:
  /// **'Close the player'**
  String get videoClosePlayer;

  /// A video box on the page.
  ///
  /// In en, this message translates to:
  /// **'Play here'**
  String get videoPlayHere;

  /// A video box on the page.
  ///
  /// In en, this message translates to:
  /// **'Open in your usual player'**
  String get videoOpenInPlayer;

  /// A video box on the page.
  ///
  /// In en, this message translates to:
  /// **'Why can’t this play here?'**
  String get videoWhyCantPlay;

  /// A video box on the page.
  ///
  /// In en, this message translates to:
  /// **'This video has no file'**
  String get videoNoFile;

  /// A video box on the page.
  ///
  /// In en, this message translates to:
  /// **'This video isn’t in this copy of the notebook'**
  String get videoNotInCopy;

  /// A video would not play. The reason shows on hover.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t play this video.'**
  String get videoPlayFailed;

  /// The play bar of a video playing on the page, on Windows and macOS. A tooltip on an icon.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get videoPlay;

  /// The play bar of a video playing on the page, on Windows and macOS. A tooltip on an icon.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get videoPause;

  /// The play bar of a video playing on the page, on Windows and macOS. A tooltip on an icon.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get videoMute;

  /// The play bar of a video playing on the page, on Windows and macOS. A tooltip on an icon. Turns the sound back on.
  ///
  /// In en, this message translates to:
  /// **'Sound on'**
  String get videoUnmute;

  /// The play bar of a video playing on the page, on Windows and macOS. A tooltip on an icon. Fills the whole Openote window with the video.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get videoFullScreen;

  /// The play bar of a video playing on the page, on Windows and macOS. A tooltip on an icon. Goes back to the page.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get videoExitFullScreen;

  /// The bar that shows and moves the place in a playing video. Read out by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Place in the video'**
  String get videoPosition;

  /// A video box on the page.
  ///
  /// In en, this message translates to:
  /// **'{size} · plays in your usual player'**
  String videoPlaysElsewhere(String size);

  /// Linux only: the system video library is missing.
  ///
  /// In en, this message translates to:
  /// **'Playing here needs one more package'**
  String get videoNeedsPackage;

  /// Linux only. {commands} is the install commands, which stay as typed.
  ///
  /// In en, this message translates to:
  /// **'Openote plays video through libmpv, which isn’t installed.\n\n{commands}\n\nThe .deb and .rpm packages install it themselves. This usually only comes up when Openote was unpacked by hand.'**
  String videoLinuxAdvice(String commands);

  /// The window for adding a video or web link.
  ///
  /// In en, this message translates to:
  /// **'Add a video or link'**
  String get mediaLinkTitle;

  /// The window for adding a video or web link.
  ///
  /// In en, this message translates to:
  /// **'A link opens in your browser. Use it for a video on YouTube or anywhere else online.'**
  String get mediaLinkBody;

  /// The window for adding a video or web link.
  ///
  /// In en, this message translates to:
  /// **'Use a web address that starts with http or https.'**
  String get mediaLinkNeedsHttp;

  /// The window for adding a video or web link.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get mediaLinkName;

  /// An example name in the link window.
  ///
  /// In en, this message translates to:
  /// **'Lecture 7: Truth tables'**
  String get mediaLinkExample;

  /// The window for adding a video or web link.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get mediaLinkChooseFile;

  /// The window for adding a video or web link.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get mediaLinkAdd;

  /// The window for adding a video or web link.
  ///
  /// In en, this message translates to:
  /// **'Copying into the notebook'**
  String get mediaCopying;

  /// Button: stop the copy, remove the part copied, and close.
  ///
  /// In en, this message translates to:
  /// **'Stop and close'**
  String get mediaCopyStopClose;

  /// Button: carry on copying and keep the window open.
  ///
  /// In en, this message translates to:
  /// **'Keep copying'**
  String get mediaCopyKeep;

  /// Says what closing now does to the copy in progress.
  ///
  /// In en, this message translates to:
  /// **'Closing now stops the copy and removes the part that was copied.'**
  String get mediaCopyLeaveBody;

  /// Title of the question shown when the window is closed while a video is being copied into the notebook.
  ///
  /// In en, this message translates to:
  /// **'Still copying a video'**
  String get mediaCopyLeaveTitle;

  /// The window for adding a video or web link.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of {size}'**
  String mediaCopyProgress(int percent, String size);

  /// {keys} is the shortcut, in this language’s key names.
  ///
  /// In en, this message translates to:
  /// **'Run ({keys})'**
  String codeRunTip(String keys);

  /// A code box on the page.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get codeCopy;

  /// A code box on the page.
  ///
  /// In en, this message translates to:
  /// **'Clear output'**
  String get codeClearOutput;

  /// A code box on the page.
  ///
  /// In en, this message translates to:
  /// **'Showing the first {count} rows.'**
  String codeShowingFirst(int count);

  /// Title of the programming-language picker.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get codeLanguage;

  /// Label above what a code box printed.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get codeOutput;

  /// Label above an error from a code box.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get codeError;

  /// A group in the programming-language picker.
  ///
  /// In en, this message translates to:
  /// **'Runs on this device'**
  String get codeGroupRunsHere;

  /// A group in the programming-language picker.
  ///
  /// In en, this message translates to:
  /// **'C family'**
  String get codeGroupCFamily;

  /// A group in the programming-language picker.
  ///
  /// In en, this message translates to:
  /// **'Common languages'**
  String get codeGroupCommon;

  /// A group in the programming-language picker.
  ///
  /// In en, this message translates to:
  /// **'Web pages'**
  String get codeGroupWeb;

  /// A group in the code box language list: MATLAB and R.
  ///
  /// In en, this message translates to:
  /// **'Maths and statistics'**
  String get codeGroupMaths;

  /// A group in the code box language list: assembly and hardware description languages.
  ///
  /// In en, this message translates to:
  /// **'Hardware'**
  String get codeGroupHardware;

  /// A group in the code box language list: Haskell, Prolog and Racket.
  ///
  /// In en, this message translates to:
  /// **'Functional and logic'**
  String get codeGroupFunctional;

  /// A group in the programming-language picker.
  ///
  /// In en, this message translates to:
  /// **'Data files'**
  String get codeGroupData;

  /// A group in the programming-language picker.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get codeGroupTerminal;

  /// A group in the programming-language picker.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get codeGroupPlain;

  /// A group at the top of the programming-language picker: the languages the person picked lately.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get codeGroupRecent;

  /// Hint in the search box of the programming-language picker.
  ///
  /// In en, this message translates to:
  /// **'Search languages'**
  String get codeSearch;

  /// Shown in the programming-language picker when nothing matches the search.
  ///
  /// In en, this message translates to:
  /// **'No matching languages.'**
  String get codeNoMatch;

  /// A code box with no programming language.
  ///
  /// In en, this message translates to:
  /// **'Plain text'**
  String get codePlainText;

  /// A code box language: the step-by-step pseudocode used in school exams.
  ///
  /// In en, this message translates to:
  /// **'Pseudocode'**
  String get codePseudocode;

  /// A code box language: assembly language, for any instruction set.
  ///
  /// In en, this message translates to:
  /// **'Assembly'**
  String get codeAssembly;

  /// Written into a code box’s output, in the language of whoever ran it. The error follows on the next line.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t run this code.'**
  String get codeRunStartFailed;

  /// Written into a code box’s output, in the language of whoever ran it.
  ///
  /// In en, this message translates to:
  /// **'The code didn’t print anything readable.'**
  String get codeNothingReadable;

  /// Written into a code box’s output, in the language of whoever ran it.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{Stopped after 1 second.} other{Stopped after {seconds} seconds.}}'**
  String codeStopped(int seconds);

  /// Written into a code box’s output, in the language of whoever ran it.
  ///
  /// In en, this message translates to:
  /// **'{language} can’t run on this device.'**
  String codeNoRunner(String language);

  /// Written into a code box’s output, in the language of whoever ran it.
  ///
  /// In en, this message translates to:
  /// **'SQL can’t run safely on this device, so it didn’t run.'**
  String get codeSqlUnsafe;

  /// Written into a code box’s output, in the language of whoever ran it.
  ///
  /// In en, this message translates to:
  /// **'Done.'**
  String get codeDone;

  /// Written into a code box’s output, in the language of whoever ran it.
  ///
  /// In en, this message translates to:
  /// **'Done. Nothing was printed.'**
  String get codeDoneNothingPrinted;

  /// Written into a code box’s output, in the language of whoever ran it. {names} is the table names.
  ///
  /// In en, this message translates to:
  /// **'Tables on this page: {names}'**
  String codeTablesOnPage(String names);

  /// Written into a code box’s output, in the language of whoever ran it.
  ///
  /// In en, this message translates to:
  /// **'None yet. Add a table to this page.'**
  String get codeNoTablesYet;

  /// Written into a code box’s output, in the language of whoever ran it.
  ///
  /// In en, this message translates to:
  /// **'This copy of Openote can’t run code.'**
  String get codeCantRun;

  /// Written into a code box’s output, in the language of whoever ran it.
  ///
  /// In en, this message translates to:
  /// **'Output cut off at {size} KB.'**
  String codeOutputCut(int size);

  /// Written into a new board in the language of whoever makes it; editable afterwards.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get boardColTodo;

  /// Written into a new board in the language of whoever makes it; editable afterwards.
  ///
  /// In en, this message translates to:
  /// **'Doing'**
  String get boardColDoing;

  /// Written into a new board in the language of whoever makes it; editable afterwards.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get boardColDone;

  /// Written into a new board in the language of whoever makes it; editable afterwards.
  ///
  /// In en, this message translates to:
  /// **'New column'**
  String get boardNewColumn;

  /// A board on the page.
  ///
  /// In en, this message translates to:
  /// **'Edit card'**
  String get boardEditCard;

  /// A board on the page.
  ///
  /// In en, this message translates to:
  /// **'Delete card'**
  String get boardDeleteCard;

  /// A board on the page.
  ///
  /// In en, this message translates to:
  /// **'Add a column'**
  String get boardAddColumn;

  /// A board on the page.
  ///
  /// In en, this message translates to:
  /// **'Delete this empty column'**
  String get boardDeleteEmptyColumn;

  /// A tab of the maths bar.
  ///
  /// In en, this message translates to:
  /// **'Structures'**
  String get mathDoorShapes;

  /// A tab of the maths bar.
  ///
  /// In en, this message translates to:
  /// **'Operators'**
  String get mathDoorOperators;

  /// A tab of the maths bar.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get mathDoorCompare;

  /// A tab of the maths bar.
  ///
  /// In en, this message translates to:
  /// **'Calculus'**
  String get mathDoorCalculus;

  /// A tab of the maths bar.
  ///
  /// In en, this message translates to:
  /// **'Greek'**
  String get mathDoorGreek;

  /// A tab of the maths bar.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get mathDoorSets;

  /// A tab of the maths bar.
  ///
  /// In en, this message translates to:
  /// **'Functions'**
  String get mathDoorFunctions;

  /// A tab of the maths bar.
  ///
  /// In en, this message translates to:
  /// **'Subjects'**
  String get mathDoorSubjects;

  /// What a maths bar tab holds, shown on hover. “Indices” is the school word for powers.
  ///
  /// In en, this message translates to:
  /// **'Indices, roots, brackets, matrices and accents'**
  String get mathTipShapes;

  /// What a maths bar tab holds, shown on hover.
  ///
  /// In en, this message translates to:
  /// **'Plus or minus, times, divide and more'**
  String get mathTipOperators;

  /// What a maths bar tab holds, shown on hover.
  ///
  /// In en, this message translates to:
  /// **'Equals, inequalities and arrows'**
  String get mathTipCompare;

  /// What a maths bar tab holds, shown on hover.
  ///
  /// In en, this message translates to:
  /// **'Derivatives, integrals, limits, sums and products'**
  String get mathTipCalculus;

  /// What a maths bar tab holds, shown on hover.
  ///
  /// In en, this message translates to:
  /// **'Every Greek letter'**
  String get mathTipGreek;

  /// What a maths bar tab holds, shown on hover.
  ///
  /// In en, this message translates to:
  /// **'Membership, subsets, number sets and logic'**
  String get mathTipSets;

  /// What a maths bar tab holds, shown on hover.
  ///
  /// In en, this message translates to:
  /// **'sin, cos, log and more'**
  String get mathTipFunctions;

  /// What a maths bar tab holds, shown on hover.
  ///
  /// In en, this message translates to:
  /// **'Geometry, statistics and science'**
  String get mathTipSubjects;

  /// A group of maths search results.
  ///
  /// In en, this message translates to:
  /// **'Structures'**
  String get mathCatBuild;

  /// A group of maths search results.
  ///
  /// In en, this message translates to:
  /// **'Common'**
  String get mathCatCommon;

  /// A group of maths search results.
  ///
  /// In en, this message translates to:
  /// **'Sets and logic'**
  String get mathCatSets;

  /// A group of maths search results.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get mathCatStats;

  /// A group of maths search results.
  ///
  /// In en, this message translates to:
  /// **'Geometry'**
  String get mathCatGeometry;

  /// A group of maths search results.
  ///
  /// In en, this message translates to:
  /// **'Science'**
  String get mathCatScience;

  /// Hint in the maths symbol search.
  ///
  /// In en, this message translates to:
  /// **'Search, such as “not equal” or “theta”'**
  String get mathSearchHint;

  /// Heading over search results. {enter} is the Enter key name.
  ///
  /// In en, this message translates to:
  /// **'{enter} picks the first match'**
  String mathSearchFirst(String enter);

  /// When a search finds nothing. {more} and {writeLatex} are the menu words.
  ///
  /// In en, this message translates to:
  /// **'No button for that yet. You can write anything from {more} ▸ {writeLatex}.'**
  String mathNoButton(String more, String writeLatex);

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Find a symbol by name'**
  String get mathFindSymbol;

  /// Menu item: type the equation as LaTeX.
  ///
  /// In en, this message translates to:
  /// **'Write LaTeX'**
  String get mathWriteLatex;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Writing LaTeX. Anything the buttons can’t do goes here.'**
  String get mathWritingLatex;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Back to the buttons'**
  String get mathBackToButtons;

  /// Hint in the LaTeX field; the example stays as typed.
  ///
  /// In en, this message translates to:
  /// **'LaTeX or plain maths, such as \\sum_(n=1)^oo 1/n^2'**
  String get mathLatexHint;

  /// Tips in the maths More menu. {space} is the Space key name.
  ///
  /// In en, this message translates to:
  /// **'1/2 makes a fraction · \\sqrt \\sum \\theta · = then {space} works it out · Tab goes to the next box'**
  String mathTips(String space);

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'The buttons can’t show this, so it stays as LaTeX.'**
  String get mathButtonsCantShow;

  /// {bit} is the LaTeX the buttons can’t show, as typed.
  ///
  /// In en, this message translates to:
  /// **'The buttons can’t show “{bit}” yet, so it stays as LaTeX.'**
  String mathButtonsCantShowBit(String bit);

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Graph'**
  String get mathGraph;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Graph this equation beside it'**
  String get mathGraphTip;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Evaluate'**
  String get mathEvaluate;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Try values in this equation, beside it'**
  String get mathEvaluateTip;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Degrees. Click for radians.'**
  String get mathDegrees;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Radians. Click for degrees.'**
  String get mathRadians;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Reset the view'**
  String get mathResetView;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'As a decimal'**
  String get mathAsDecimal;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'As a fraction'**
  String get mathAsFraction;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Work it out again'**
  String get mathWorkAgain;

  /// Significant figures for an answer.
  ///
  /// In en, this message translates to:
  /// **'Figures'**
  String get mathFigures;

  /// Significant figures chosen automatically.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get mathAuto;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Nothing to graph yet.'**
  String get mathNothingToGraph;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Nothing to work out yet.'**
  String get mathNothingToWorkOut;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'This uses something Openote can’t work out yet.'**
  String get mathCantWorkOutYet;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Use only one equals sign.'**
  String get mathOneEquals;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'A vertical line needs a number, such as x = 3.'**
  String get mathVerticalNeedsNumber;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'x is on both sides, so it can’t be graphed.'**
  String get mathXBothSides;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Start it with y = to graph it.'**
  String get mathStartWithY;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'A vertical line has no value to work out.'**
  String get mathVerticalNoValue;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that.'**
  String get mathCantRead;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t work that out.'**
  String get mathCantWorkOut;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Use one side of the equals sign only.'**
  String get mathOneSide;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'A log needs a base above 1.'**
  String get mathLogBase;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'A factorial needs a whole number, 0 or more.'**
  String get mathFactorial;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Put one letter on its own on the left, then try values.'**
  String get mathOneLetterLeft;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Too many brackets inside each other.'**
  String get mathTooDeep;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'It ends too soon.'**
  String get mathEndsEarly;

  /// A problem shown on a graph, an Evaluate box or an answer. {mark} is a bracket or bar, as typed.
  ///
  /// In en, this message translates to:
  /// **'Missing {mark}.'**
  String mathMissing(String mark);

  /// A problem shown on a graph, an Evaluate box or an answer. {text} is what was typed.
  ///
  /// In en, this message translates to:
  /// **'Openote didn’t expect “{text}” here.'**
  String mathUnexpected(String text);

  /// A problem shown on a graph, an Evaluate box or an answer. {text} is what was typed.
  ///
  /// In en, this message translates to:
  /// **'“{text}” isn’t a number.'**
  String mathBadNumber(String text);

  /// A problem shown on a graph, an Evaluate box or an answer, when a number such as 1,000 could be a thousand or one. {number} is as typed (1,000), {whole} without the comma (1000), {decimal} with a point (1.000).
  ///
  /// In en, this message translates to:
  /// **'Is {number} {whole} or {decimal}? Write the one you mean.'**
  String mathCommaGroup(String number, String whole, String decimal);

  /// A problem shown on a graph, an Evaluate box or an answer. {name} is a function name, as typed.
  ///
  /// In en, this message translates to:
  /// **'{name} needs brackets, such as {name}(a, b).'**
  String mathNeedsBrackets(String name);

  /// A problem shown on a graph, an Evaluate box or an answer. {name} is a function name, as typed.
  ///
  /// In en, this message translates to:
  /// **'{name} needs {count} numbers.'**
  String mathNeedsNumbers(String name, int count);

  /// A problem shown on a graph, an Evaluate box or an answer. {name} is a letter or word, as typed.
  ///
  /// In en, this message translates to:
  /// **'Openote doesn’t know “{name}”.'**
  String mathUnknownName(String name);

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Its equation was deleted, so there’s nothing to work out.'**
  String get mathEquationGone;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'No value'**
  String get mathNoValue;

  /// A problem shown on a graph, an Evaluate box or an answer.
  ///
  /// In en, this message translates to:
  /// **'Not in this equation'**
  String get mathNotInEquation;

  /// Evaluate box: which values still need typing. {names} is a list of letters.
  ///
  /// In en, this message translates to:
  /// **'Enter {names}'**
  String mathEnterValues(String names);

  /// Shown in place of an equation that can’t be drawn; the maths itself is safe. {name} is a LaTeX environment, as typed.
  ///
  /// In en, this message translates to:
  /// **'Openote can’t show “{name}” yet. The maths is saved exactly as written.'**
  String mathCantShowEnv(String name);

  /// Shown in place of an equation that can’t be drawn; the maths itself is safe. {command} is a LaTeX command, as typed.
  ///
  /// In en, this message translates to:
  /// **'Openote doesn’t know {command} yet. The maths is saved exactly as written.'**
  String mathUnknownCommand(String command);

  /// Shown in place of an equation that can’t be drawn; the maths itself is safe.
  ///
  /// In en, this message translates to:
  /// **'Openote can’t show this equation yet. The maths is saved exactly as written.'**
  String get mathCantShow;

  /// The maths bar or an equation.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read that maths, so nothing changed. It’s still on your clipboard.'**
  String get mathPasteUnreadable;

  /// What a screen reader says an equation does when activated.
  ///
  /// In en, this message translates to:
  /// **'Activate to edit'**
  String get mathActivateToEdit;

  /// What a screen reader says for an empty equation.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get mathEmpty;

  /// Between items of a list, before the last two: “332 pages, 40 pictures and 12 tags”. Keep any space.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listSep;

  /// Shown in place of an equation with nothing in it.
  ///
  /// In en, this message translates to:
  /// **'Empty equation. Click to edit.'**
  String get mathEmptyEquation;

  /// The Style field on Home: normal text, headings or quote.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get barStyle;

  /// The Style menu entry for a line that is not a heading or a quote.
  ///
  /// In en, this message translates to:
  /// **'Normal text'**
  String get barNormalText;

  /// Home: takes every mark and colour off the selection.
  ///
  /// In en, this message translates to:
  /// **'Clear formatting'**
  String get barClearFormatting;

  /// Home: makes the selection subscript (H₂O).
  ///
  /// In en, this message translates to:
  /// **'Subscript'**
  String get barSubscript;

  /// Home: makes the selection superscript (x²).
  ///
  /// In en, this message translates to:
  /// **'Superscript'**
  String get barSuperscript;

  /// Home: puts a line across the page below the current line.
  ///
  /// In en, this message translates to:
  /// **'Line across the page'**
  String get barLine;

  /// Draw: the name under the pen size button.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get drawSize;

  /// Equation tab: the name under the button that finds a symbol.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get mathFind;

  /// Equation tab: the name under the button that switches to writing LaTeX. A product name; usually unchanged.
  ///
  /// In en, this message translates to:
  /// **'LaTeX'**
  String get mathLatex;

  /// Equation tab: the angle button while angles are in degrees.
  ///
  /// In en, this message translates to:
  /// **'Degrees'**
  String get mathDegreesName;

  /// Equation tab: the angle button while angles are in radians.
  ///
  /// In en, this message translates to:
  /// **'Radians'**
  String get mathRadiansName;

  /// Draw: the name under the Select tool.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get drawSelect;

  /// Draw: the name under the Text tool.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get drawText;

  /// Draw: the name under the Pen tool.
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get drawPen;

  /// Draw: the name under the Highlighter tool.
  ///
  /// In en, this message translates to:
  /// **'Highlighter'**
  String get drawHighlighter;

  /// Draw: the name under the Eraser tool.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get drawEraser;

  /// Draw: the name under the Lasso tool.
  ///
  /// In en, this message translates to:
  /// **'Lasso'**
  String get drawLasso;

  /// Page: the name under the button that makes things moved on the page line up with its grid. One word (owner, 1 Dec 2026); the tooltip says Snap to grid in full.
  ///
  /// In en, this message translates to:
  /// **'Snap'**
  String get pageSnap;

  /// Home: the name under the Tag button.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get barTag;

  /// Draw: the six shapes (line, arrow, rectangle…) as one entry under More when the row is narrow.
  ///
  /// In en, this message translates to:
  /// **'Shapes'**
  String get drawShapes;

  /// Draw: the name under the button that neatens every shape as it is drawn. Not Snap, which is the page's grid.
  ///
  /// In en, this message translates to:
  /// **'Auto shapes'**
  String get drawAutoShapes;

  /// Draw: the tooltip of Auto shapes.
  ///
  /// In en, this message translates to:
  /// **'Neatens shapes as you draw them. With this off, hold still at the end of one.'**
  String get drawAutoShapesTip;

  /// Right-click on chosen pen strokes: turns rough shapes into neat ones, and boxes joined by arrows into a diagram.
  ///
  /// In en, this message translates to:
  /// **'Make shapes'**
  String get menuMakeShapes;

  /// Settings, Pen and touch: holding the pen still at the end of a stroke makes it a neat shape.
  ///
  /// In en, this message translates to:
  /// **'Hold still for a neat shape'**
  String get settingsHoldForShape;

  /// Under settingsHoldForShape: how to do it.
  ///
  /// In en, this message translates to:
  /// **'Draw a line, box or circle and hold still at the end.'**
  String get settingsHoldForShapeHint;

  /// A maths symbol’s name, shown on hover and searched. {id} is the symbol’s id. Empty means the English name is used (function abbreviations and Greek letters).
  ///
  /// In en, this message translates to:
  /// **'{id, select, frac{fraction} power{power} subscript{subscript} subsup{power and subscript} sqrt{square root} nthroot{nth root} cbrt{cube root} sum{sum} int{integral} iint{double integral} oint{closed integral} prod{product} sumin{sum from i = 1 to n} suminf{sum to infinity} prodin{product from i = 1 to n} intdx{definite integral, with dx} limx0{limit as x goes to 0} limxinf{limit as x goes to infinity} lim{limit} ddx{derivative} partial{partial derivative} paren{brackets that fit} abs{absolute value} floor{floor} ceil{ceiling} cases{piecewise} matrix{matrix} determinant{determinant} binom{choose} bar{bar} hat{hat} vec{vector arrow} dot{dot} tilde{tilde} prime{prime} words{words} pm{plus or minus} times{times} div{divide} cdot{times} neq{not equal} approx{roughly equal} leq{less than or equal} geq{greater than or equal} lt{less than} gt{greater than} percent{percent} degree{degrees} infty{infinity} factorial{factorial} propto{proportional to} ldots{and so on} equiv{identical to} eq{equals} cong{congruent to} ll{much less than} gg{much greater than} to{goes to} gets{left arrow} leftrightarrow{both ways} implies{implies} impliedby{is implied by} iff{if and only if} mapsto{maps to} therefore{therefore} because{because} in{is in} notin{is not in} subset{subset of} subseteq{subset of or equal} notsubset{not a subset of} cup{union} cap{intersection} emptyset{empty set} setminus{without} naturals{natural numbers} integers{integers} rationals{rational numbers} reals{real numbers} complex{complex numbers} forall{for all} exists{there exists} lnot{not} land{and} lor{or} oplus{exclusive or} mid{divides} nmid{does not divide} xbar{sample mean} xhat{estimate} sim{is distributed as} mu{mean} sigma_sym{standard deviation} variance{variance} prob{probability} expect{expected value} given{given} angle{angle} triangle{triangle} parallel{parallel to} perp{perpendicular to} similar{similar to} congruent{congruent to} rlharp{reversible reaction} Delta_sci{change in} rho{density} lambda_sci{wavelength} hbar{reduced Planck constant} nabla{gradient} fn_arcsin{sin inverse} fn_arccos{cos inverse} fn_arctan{tan inverse} fn_gcd{greatest common divisor} fn_lcm{lowest common multiple} fn_max{larger of} fn_min{smaller of} fn_nCr{combinations} fn_nPr{permutations} fn_logbase{log to a base} fn_etox{e to the power} fn_mod{remainder} fn_dx{with respect to x} nless{not less than} ngtr{not greater than} nleq{not less than or equal} ngeq{not greater than or equal} nsim{not similar to} ncong{not congruent to} nequiv{not identical to} nparallel{not parallel to} nsubseteq{not a subset of or equal} nsupset{does not contain} nsupseteq{does not contain or equal} nexists{there is no} nrightarrow{does not go to} nimplies{does not imply} niff{not equivalent to} mp{minus or plus} ast{star operator} circ{composed with} bullet{bullet} otimes{tensor product} odot{circled dot} surd{root sign} partial_sym{partial} vdots{vertical dots} cdots{middle dots} ddots{diagonal dots} simeq{asymptotically equal} doteq{approaches the limit} models{models} vdash{proves} supset{contains} supseteq{contains or equals} subsetneq{strictly a subset of} ni{contains the element} varnothing{the empty set} aleph{aleph} primes{prime numbers} uparrow{up arrow} downarrow{down arrow} longrightarrow{long arrow} hookrightarrow{injects into} nearrow{increasing} searrow{decreasing} measuredangle{measured angle} square_shape{square} diamond{diamond} rightangle{right angle} propto_sci{proportional to} ell{length} Re{real part} Im{imaginary part} mho{sample space} binomial{binomial distribution} normal{normal distribution} other{}}'**
  String mathSymbolName(String id);

  /// Right-click a notebook in the sidebar: opens the merge dialog with it ticked.
  ///
  /// In en, this message translates to:
  /// **'Merge into another notebook'**
  String get mergeMenu;

  /// A notebook's details on the Notebooks screen: opens the merge dialog. Also the dialog's main button.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get mergeButton;

  /// Title of the merge dialog.
  ///
  /// In en, this message translates to:
  /// **'Merge notebooks'**
  String get mergeTitle;

  /// Merge dialog: heading over the notebooks to tick.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get mergeAction;

  /// Merge dialog: heading over the notebook they all go into.
  ///
  /// In en, this message translates to:
  /// **'Into'**
  String get mergeInto;

  /// Merge dialog: heading over how they arrive.
  ///
  /// In en, this message translates to:
  /// **'Arrange'**
  String get mergeArrange;

  /// Merge dialog, the Into choice: make a new notebook for them.
  ///
  /// In en, this message translates to:
  /// **'A new notebook'**
  String get mergeNewNotebook;

  /// Empty name field for the new notebook.
  ///
  /// In en, this message translates to:
  /// **'Name the new notebook'**
  String get mergeNameHint;

  /// Arrange choice (the default): each old notebook becomes one group.
  ///
  /// In en, this message translates to:
  /// **'Each as a group'**
  String get mergeAsGroups;

  /// Under Each as a group.
  ///
  /// In en, this message translates to:
  /// **'Each notebook becomes a group, holding its sections.'**
  String get mergeAsGroupsLine;

  /// Arrange choice: the sections go straight in.
  ///
  /// In en, this message translates to:
  /// **'As loose sections'**
  String get mergeLoose;

  /// Under As loose sections.
  ///
  /// In en, this message translates to:
  /// **'The sections go straight in, after the ones already there.'**
  String get mergeLooseLine;

  /// Merge dialog: under the notebook chosen in Into, which cannot also be ticked.
  ///
  /// In en, this message translates to:
  /// **'Merging into this one'**
  String get mergeIntoThis;

  /// Merge dialog: why a notebook cannot be ticked.
  ///
  /// In en, this message translates to:
  /// **'Finish importing it from OneNote first'**
  String get mergeWhyImporting;

  /// Merge dialog: why a notebook cannot be ticked.
  ///
  /// In en, this message translates to:
  /// **'Made by a newer Openote, so it can\'t be changed here'**
  String get mergeWhyReadOnly;

  /// Merge dialog: under each notebook.
  ///
  /// In en, this message translates to:
  /// **'{sections, plural, =1{1 section} other{{sections} sections}} · {pages, plural, =1{1 page} other{{pages} pages}}'**
  String mergeCounts(int sections, int pages);

  /// Merge dialog, a warning before Merge: names are the ticked notebooks that live in a cloud folder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} is in a cloud folder. Its sections will leave it on your other devices too.} other{{names} are in a cloud folder. Their sections will leave them on your other devices too.}}'**
  String mergeCloud(int count, String names);

  /// Merge dialog, always shown before Merge: the ticked notebooks go to the recycle bin once emptied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} then goes to the recycle bin, empty, for {days} days.} other{{names} then go to the recycle bin, empty, for {days} days.}}'**
  String mergeToBin(int count, String names, int days);

  /// Merge dialog while it works. name is the notebook they go into.
  ///
  /// In en, this message translates to:
  /// **'Merging into {name}'**
  String mergeWorkingTitle(String name);

  /// Under the bar while merging: sections and groups of the notebook moving now.
  ///
  /// In en, this message translates to:
  /// **'Section {done} of {total}'**
  String mergeWorkingLine(int done, int total);

  /// Under the bar while merging.
  ///
  /// In en, this message translates to:
  /// **'Cancel stops after this section. What has arrived stays.'**
  String get mergeWorkingNote;

  /// Done screen, after Cancel or a problem: notebooks only partly moved.
  ///
  /// In en, this message translates to:
  /// **'Stopped partway, so what was left in {names} stays where it is.'**
  String mergeDoneLeft(String names);

  /// A section or group could not be moved, so the merge stopped. name is its name.
  ///
  /// In en, this message translates to:
  /// **'{name} couldn\'t be moved, so the merge stopped there. It and everything after it stay where they were.'**
  String mergeDoneProblem(String name);

  /// Merge dialog: cancelled before anything moved.
  ///
  /// In en, this message translates to:
  /// **'Stopped before anything moved.'**
  String get mergeCancelledNothing;

  /// Merge dialog when nothing was merged.
  ///
  /// In en, this message translates to:
  /// **'Nothing was merged'**
  String get mergeFailedTitle;

  /// Nothing merged: a picture or file could not be read. notebook ▸ page says where.
  ///
  /// In en, this message translates to:
  /// **'A picture or file in {notebook} ▸ {page} can\'t be read, so nothing was moved.'**
  String mergeUnreadable(String notebook, String page);

  /// Under the unreadable message.
  ///
  /// In en, this message translates to:
  /// **'Open that page to see which one, or untick {notebook} and merge the others.'**
  String mergeUnreadableHint(String notebook);

  /// Nothing merged: opens the page with the unreadable picture.
  ///
  /// In en, this message translates to:
  /// **'Open the page'**
  String get mergeOpenPage;

  /// Nothing merged: not enough room on the device. size is like 1.2 GB.
  ///
  /// In en, this message translates to:
  /// **'There isn\'t enough room on this device, so nothing was moved. Merging needs about {size} free.'**
  String mergeNoRoom(String size);

  /// Nothing merged: the free space could not be checked.
  ///
  /// In en, this message translates to:
  /// **'Openote couldn\'t check how much room is left on this device, so nothing was moved.'**
  String get mergeCannotMeasure;

  /// Nothing merged: a notebook is still coming in from OneNote.
  ///
  /// In en, this message translates to:
  /// **'{notebook} is still coming in from OneNote, so nothing was moved.'**
  String mergeImportingRefusal(String notebook);

  /// Nothing merged: a notebook was made by a newer Openote.
  ///
  /// In en, this message translates to:
  /// **'{notebook} was made by a newer Openote and can\'t be changed here, so nothing was moved.'**
  String mergeReadOnlyRefusal(String notebook);

  /// OneNote list: the main button, brings in what is ticked.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get oneNoteImport;

  /// OneNote list, above it when there are more than three.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get oneNoteSelectAll;

  /// OneNote list: replaces Select all once everything is ticked.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get oneNoteClearAll;

  /// OneNote list, with two or more ticked: heading over the two choices.
  ///
  /// In en, this message translates to:
  /// **'Import as'**
  String get oneNoteBringAs;

  /// OneNote list choice (the default): one notebook each.
  ///
  /// In en, this message translates to:
  /// **'Separate notebooks'**
  String get oneNoteSeparate;

  /// Under Separate notebooks.
  ///
  /// In en, this message translates to:
  /// **'One Openote notebook for each, as they are in OneNote.'**
  String get oneNoteSeparateLine;

  /// OneNote list choice: all of them in one new notebook, which is then named.
  ///
  /// In en, this message translates to:
  /// **'One notebook'**
  String get oneNoteAsOne;

  /// Under One notebook. The name field follows.
  ///
  /// In en, this message translates to:
  /// **'Each becomes a group in a new notebook.'**
  String get oneNoteAsOneLine;

  /// Notice: several ticked to come in as one notebook, and one did not finish.
  ///
  /// In en, this message translates to:
  /// **'{name} didn\'t finish, so nothing was merged. What came in is in separate notebooks for now.'**
  String oneNoteNotMerged(String name);

  /// Notice: several ticked, and one did not finish, so the rest were not started.
  ///
  /// In en, this message translates to:
  /// **'{name} didn\'t finish, so the ones after it weren\'t started.'**
  String oneNoteQueueStopped(String name);

  /// Notice: all came in, but the merge into one notebook could not run.
  ///
  /// In en, this message translates to:
  /// **'The notebooks came in, but couldn\'t be merged. They are separate notebooks for now.'**
  String get oneNoteMergeFailed;

  /// The import card while several OneNote notebooks come in one after another.
  ///
  /// In en, this message translates to:
  /// **'Notebook {index} of {total}: {name}'**
  String importQueueTitle(int index, int total, String name);

  /// The notice at the bottom once a merge is done (with Undo). target is the notebook they went into.
  ///
  /// In en, this message translates to:
  /// **'Merged into {target}.'**
  String mergeToast(String target);

  /// Added to a merge or move notice: pictures that had no bytes before it started, which it could not have lost.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One picture was already missing before this, and still is.} other{{count} pictures were already missing before this, and still are.}}'**
  String mergeAlreadyMissing(int count);

  /// Nothing merged: a chosen notebook already has a group inside a group, which the sidebar cannot show, and the merge would carry it over hidden.
  ///
  /// In en, this message translates to:
  /// **'Part of {notebook} is somewhere the sidebar can\'t show, so nothing was moved.'**
  String mergeWouldHide(String notebook);

  /// Nothing merged: the check at the end found something the sidebar could not show, so the whole merge was taken back.
  ///
  /// In en, this message translates to:
  /// **'Part of it would have ended up where the sidebar can\'t show it, so the merge was undone. Nothing has changed.'**
  String get mergeWouldHideAfter;

  /// Nothing merged: the notebook it goes into has, in its recycle bin, an earlier copy of this page (from undoing a merge) that was changed after it arrived.
  ///
  /// In en, this message translates to:
  /// **'An earlier copy of “{page}” is in the recycle bin of {notebook}, with changes this merge would replace, so nothing was moved.'**
  String mergeChangedCopy(String page, String notebook);

  /// Under mergeChangedCopy.
  ///
  /// In en, this message translates to:
  /// **'Open the recycle bin of {notebook} and restore that copy or delete it, then merge again.'**
  String mergeChangedCopyHint(String notebook);

  /// Notice after dragging a section or group to another notebook: an earlier copy in that notebook's recycle bin has changes, so nothing moved.
  ///
  /// In en, this message translates to:
  /// **'An earlier copy of “{name}” in the recycle bin of {notebook} has changes, so it wasn’t moved. Restore that copy or delete it there first.'**
  String navMoveChangedCopy(String name, String notebook);

  /// Menu item under Import from: bring notebooks over from OneNote, from an exported file or by signing in.
  ///
  /// In en, this message translates to:
  /// **'OneNote'**
  String get nbmOneNote;

  /// File-type name in the operating system's file picker beside .onepkg and .one.
  ///
  /// In en, this message translates to:
  /// **'OneNote notebook or section'**
  String get nbOneNoteFileType;

  /// Menu item in Add notebook: bring back a whole notebook as it was in one of its backups, as a new notebook.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get nbmRestoreBackup;

  /// Title of the window that lists notebooks with backups, before choosing a date.
  ///
  /// In en, this message translates to:
  /// **'Which notebook?'**
  String get backupPickNotebook;

  /// Shown when no notebook on this device has a backup yet.
  ///
  /// In en, this message translates to:
  /// **'No backups on this device yet.'**
  String get backupNone;

  /// Title of the window listing the dates a notebook can be restored to. {name} is the notebook.
  ///
  /// In en, this message translates to:
  /// **'Restore “{name}”'**
  String backupRestoreTitle(String name);

  /// One line under that title: what pressing Restore beside a date does.
  ///
  /// In en, this message translates to:
  /// **'It comes back as a new notebook. Nothing else changes.'**
  String get backupRestoreNote;

  /// Small print on the Microsoft sign-in import route: a school or work account usually cannot be used.
  ///
  /// In en, this message translates to:
  /// **'School and work accounts usually need their IT team to allow Openote first.'**
  String get oneNoteSignInNote;

  /// Status bar link, in the warning colour, shown when two devices changed the same box at the same time and the person has to choose what to keep. Opens the dialog below.
  ///
  /// In en, this message translates to:
  /// **'Choose a version'**
  String get twoVersionsStatus;

  /// Title of the dialog that lists boxes two devices changed at the same time.
  ///
  /// In en, this message translates to:
  /// **'Choose what to keep'**
  String get twoVersionsTitle;

  /// The dialog's one sentence of explanation. Plain words: no "log", "copy" or "conflict".
  ///
  /// In en, this message translates to:
  /// **'Two devices changed these boxes at the same time, and the changes can’t be put together. Choose what to keep in each.'**
  String get twoVersionsBody;

  /// Heading over one box in the dialog: the page it is on. {page} is the page's title.
  ///
  /// In en, this message translates to:
  /// **'On “{page}”'**
  String twoVersionsOnPage(String page);

  /// Choice (the default): keep the box as it is and add the other version beside it.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get twoVersionsKeepBoth;

  /// Line under "Keep both" saying what it does.
  ///
  /// In en, this message translates to:
  /// **'The other version is added beside this one as a second box.'**
  String get twoVersionsKeepBothLine;

  /// Choice: keep the box as the page shows it now. The line under it previews the box.
  ///
  /// In en, this message translates to:
  /// **'This version'**
  String get twoVersionsCurrent;

  /// Choice: keep the other device's version of the box instead. The line under it previews that version.
  ///
  /// In en, this message translates to:
  /// **'The other version'**
  String get twoVersionsOther;

  /// Preview line for a version in which the box was deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted in this version.'**
  String get twoVersionsRemoved;

  /// Preview line for a box of drawing, which has no words to show.
  ///
  /// In en, this message translates to:
  /// **'Drawing'**
  String get twoVersionsDrawing;

  /// Preview line for a box with nothing else to show.
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get twoVersionsBox;

  /// Primary button: keep what was chosen for each box.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get twoVersionsKeep;

  /// Button: close the dialog without choosing; the status bar link stays.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get twoVersionsLater;

  /// Status bar note while the person is still in a box another device deleted: the box was kept on this device and will be saved back. Goes away when they leave the box.
  ///
  /// In en, this message translates to:
  /// **'Kept a box deleted on another device'**
  String get keptDeletedBox;

  /// Second line of a recycle bin row for something another device deleted for good while it was still being changed elsewhere: it was kept, in the bin, instead of being lost. {kind} is Page, Section or Group.
  ///
  /// In en, this message translates to:
  /// **'{kind} · kept because it changed after it was deleted'**
  String navBinItemKept(String kind);

  /// Tooltip on the gear beside a notebook's server name, shown to server admins: opens that server's settings.
  ///
  /// In en, this message translates to:
  /// **'Server settings'**
  String get serverSettingsTip;

  /// Last tile in Join with a code, after the servers this device is on: tapping it shows the address box.
  ///
  /// In en, this message translates to:
  /// **'Another server'**
  String get serverOtherServer;

  /// Read out by screen readers for the server tiles in Join with a code; not shown.
  ///
  /// In en, this message translates to:
  /// **'Which server is the code for?'**
  String get serverCodeFrom;

  /// People: heading over changes of admin waiting for another admin to agree.
  ///
  /// In en, this message translates to:
  /// **'Waiting for another admin'**
  String get serverProposalsHeading;

  /// People: under a change of admin waiting for agreement, who asked for it.
  ///
  /// In en, this message translates to:
  /// **'Asked by {name}'**
  String serverProposalBy(String name);

  /// People: button for an admin to agree to another admin's change of admin.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get serverProposalAgree;

  /// People: button to take back a change of admin you asked for.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get serverProposalWithdraw;

  /// Toast after asking to make or remove an admin when another admin must agree.
  ///
  /// In en, this message translates to:
  /// **'Waiting for another admin to agree.'**
  String get serverProposalSent;

  /// Small heading in the Add notebook menu above Join with a code.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get serverHeading;

  /// Menu item and dialog title: join an Openote Server with a code.
  ///
  /// In en, this message translates to:
  /// **'Join with a code or link'**
  String get serverJoinTitle;

  /// Field label: the server address.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverAddress;

  /// Field label: the join code.
  ///
  /// In en, this message translates to:
  /// **'Join code'**
  String get serverCode;

  /// Under the join code field when it holds a letter or number that no code uses.
  ///
  /// In en, this message translates to:
  /// **'Codes never use I, L, O, 0 or 1. Check the code again.'**
  String get serverCodeBadLetters;

  /// Under the join code field when more than 8 letters and numbers are typed.
  ///
  /// In en, this message translates to:
  /// **'A code has 7 digits. This one has more.'**
  String get serverCodeTooLong;

  /// Title of the second step: join the class or organisation named.
  ///
  /// In en, this message translates to:
  /// **'Join “{name}”'**
  String serverJoinNamed(String name);

  /// Field label: the person’s name as others will see it.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get serverYourName;

  /// Under the name field when joining with a share code: the owner joining their own notebook from another device should use Add device, not a share code.
  ///
  /// In en, this message translates to:
  /// **'Your own notebook? On a device that already has it, choose Add device instead.'**
  String get serverOwnNotebookHint;

  /// Field label: the student ID the school asks for.
  ///
  /// In en, this message translates to:
  /// **'Member ID'**
  String get serverMemberId;

  /// Field label: an email address the organisation asks for.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get serverEmail;

  /// Note before asking to join: who is asked and where notes are kept.
  ///
  /// In en, this message translates to:
  /// **'{who} will be asked to let you in. Notes here are kept on the {org} server.'**
  String serverAskNote(String who, String org);

  /// Note before asking to join when no teacher is named.
  ///
  /// In en, this message translates to:
  /// **'Someone at {org} will be asked to let you in. Notes here are kept on their server.'**
  String serverAskNoteAdmin(String org);

  /// Note before joining when no one has to approve.
  ///
  /// In en, this message translates to:
  /// **'Notes here are kept on the {org} server.'**
  String serverKeptOn(String org);

  /// Primary button: ask to join (someone approves).
  ///
  /// In en, this message translates to:
  /// **'Ask to join'**
  String get serverAsk;

  /// Primary button: join (no one has to approve).
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get serverJoinButton;

  /// Title while a join request waits for the named person.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {who}'**
  String serverWaitingFor(String who);

  /// Title while a join request waits and no one is named.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an answer'**
  String get serverWaiting;

  /// Line beside the spinner: when the request was sent.
  ///
  /// In en, this message translates to:
  /// **'Asked to join “{what}” at {time}.'**
  String serverAskedAt(String what, String time);

  /// Prose under the waiting line.
  ///
  /// In en, this message translates to:
  /// **'You can close this and keep working. Openote will tell you when you’re in, and the notebooks will appear in the sidebar.'**
  String get serverWaitingBody;

  /// Quiet button: take back a join request.
  ///
  /// In en, this message translates to:
  /// **'Withdraw request'**
  String get serverWithdraw;

  /// Toast after joining.
  ///
  /// In en, this message translates to:
  /// **'Joined “{name}”'**
  String serverJoined(String name);

  /// Toast when a join request was declined.
  ///
  /// In en, this message translates to:
  /// **'Your request to join “{name}” was declined.'**
  String serverDeclined(String name);

  /// Toast when a join request ran out unanswered.
  ///
  /// In en, this message translates to:
  /// **'Your request to join “{name}” ran out. Ask again with the code.'**
  String serverExpired(String name);

  /// Error under the address field.
  ///
  /// In en, this message translates to:
  /// **'That isn’t a server address. Check it and try again.'**
  String get serverErrAddress;

  /// Error under the code field.
  ///
  /// In en, this message translates to:
  /// **'A join code is 7 digits. Check it and try again.'**
  String get serverErrCode;

  /// Button under a server window's message that the server could not be reached: ask again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get serverTryAgain;

  /// Error: the server could not be reached.
  ///
  /// In en, this message translates to:
  /// **'Openote couldn’t reach the server. Check the address and your connection.'**
  String get serverErrOffline;

  /// Error: the server does not know the code.
  ///
  /// In en, this message translates to:
  /// **'This server doesn’t know that code. Check it with whoever gave it to you.'**
  String get serverErrUnknownCode;

  /// Error: the code is paused, replaced or full.
  ///
  /// In en, this message translates to:
  /// **'That code can’t be used now. Ask for a new one.'**
  String get serverErrClosed;

  /// Error under the student ID field.
  ///
  /// In en, this message translates to:
  /// **'That member ID doesn’t look right. Check it and try again.'**
  String get serverErrMemberId;

  /// Error: someone already joined with that student ID.
  ///
  /// In en, this message translates to:
  /// **'Someone has already joined with that member ID. Ask your team lead.'**
  String get serverErrTaken;

  /// Error: this device has already joined that.
  ///
  /// In en, this message translates to:
  /// **'This device has already joined. Its notebooks are in the sidebar.'**
  String get serverErrAlready;

  /// Error: the device could not keep its sign-in key safely.
  ///
  /// In en, this message translates to:
  /// **'This device couldn’t keep the sign-in key safely, so it can’t join.'**
  String get serverErrNoKeyStore;

  /// Error: this version of Openote is too old for the server.
  ///
  /// In en, this message translates to:
  /// **'Update Openote to join this server.'**
  String get serverErrUpdate;

  /// Error: a known address now answers as another organisation.
  ///
  /// In en, this message translates to:
  /// **'This address now belongs to another organisation, so Openote won’t use it.'**
  String get serverErrWrongServer;

  /// Error: the server is busy or limiting requests.
  ///
  /// In en, this message translates to:
  /// **'The server is busy. Try again in a minute.'**
  String get serverErrBusy;

  /// Error: anything else.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on the server. Try again.'**
  String get serverErrGeneric;

  /// Notebook details: where a server notebook lives.
  ///
  /// In en, this message translates to:
  /// **'On “{org}”'**
  String serverOn(String org);

  /// Notebook details: the person may only read this notebook.
  ///
  /// In en, this message translates to:
  /// **'Can view'**
  String get serverCanView;

  /// What a person can do in a shared notebook: edit it, let people in, make notebooks, but nothing on the server itself.
  ///
  /// In en, this message translates to:
  /// **'Can edit and share'**
  String get serverCanManage;

  /// Share: a tick in a person's menu under Can edit. Lets them also invite and remove people, rename the notebook and move it to the bin.
  ///
  /// In en, this message translates to:
  /// **'Can also share, rename and delete'**
  String get shareAlsoManage;

  /// Notebook details: the person may change this notebook.
  ///
  /// In en, this message translates to:
  /// **'Can edit'**
  String get serverCanEdit;

  /// Sync dot tooltip: connecting to the server.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get serverConnecting;

  /// Sync dot tooltip: the server has not been reached for a while; changes are kept and sent later.
  ///
  /// In en, this message translates to:
  /// **'Not connected. Changes are kept here and sent later.'**
  String get serverNotConnected;

  /// Sync dot tooltip: the app is too old for the server.
  ///
  /// In en, this message translates to:
  /// **'Update Openote to keep syncing'**
  String get serverUpdate;

  /// Sync dot tooltip: changes are not being sent; {why} says why.
  ///
  /// In en, this message translates to:
  /// **'Not sending. {why}'**
  String serverNotSending(String why);

  /// Reason: another install is sending as this device.
  ///
  /// In en, this message translates to:
  /// **'Another copy of Openote is using this device’s place on the server.'**
  String get serverWhyTakenOver;

  /// Why a server notebook is read-only on this device: it was moved to the server from a cloud folder, and the server cannot let this device carry on its own earlier edits there.
  ///
  /// In en, this message translates to:
  /// **'This notebook moved here from a cloud folder. This device can read it here, and its earlier edits stay in that folder.'**
  String get serverWhyMovedHere;

  /// Reason: this device’s identity changed since it joined.
  ///
  /// In en, this message translates to:
  /// **'This device has changed since it joined.'**
  String get serverWhyOtherId;

  /// Reason: a storage limit on the server is reached.
  ///
  /// In en, this message translates to:
  /// **'The storage limit on the server is reached. Changes are kept here.'**
  String get serverWhyFull;

  /// Sync dot tooltip: one file is too big for the server (or for the room left there), so it is only on this device; everything else syncs. {page} is the page it is on.
  ///
  /// In en, this message translates to:
  /// **'A file on “{page}” is too big for the space on the server. It stays on this device, and everything else syncs.'**
  String serverFileHeld(String page);

  /// Reason: access to the notebook was taken away.
  ///
  /// In en, this message translates to:
  /// **'You no longer have access to this notebook. What is on this device stays here.'**
  String get serverWhyNoAccess;

  /// Reason: the server moved to another address.
  ///
  /// In en, this message translates to:
  /// **'The server has moved. Join again with a new code.'**
  String get serverWhyMoved;

  /// Reason: the sign-in key is gone from this device.
  ///
  /// In en, this message translates to:
  /// **'The sign-in key is missing from this device. Join again with a code.'**
  String get serverWhyNoKey;

  /// Line above a page when the person may only view the notebook. The page cannot be typed on.
  ///
  /// In en, this message translates to:
  /// **'You can view this notebook but not change it.'**
  String get readOnlyViewOnly;

  /// Line above a page when the notebook can only be read for another reason: archived, paused, or from a newer version.
  ///
  /// In en, this message translates to:
  /// **'This notebook can’t be changed right now.'**
  String get readOnlyOther;

  /// Button in Notebook details: move this notebook onto your own personal server.
  ///
  /// In en, this message translates to:
  /// **'Move to my server'**
  String get serverMoveButton;

  /// Confirm title before moving a notebook to your server.
  ///
  /// In en, this message translates to:
  /// **'Move “{name}” to your server?'**
  String serverMoveTitle(String name);

  /// Prose in the move confirm. org is the server's name.
  ///
  /// In en, this message translates to:
  /// **'It will sync through “{org}”. It stays on this device too, and nothing is deleted.'**
  String serverMoveBody(String org);

  /// Second paragraph of the Move to my server question, for a notebook in a cloud folder. folder is the cloud folder's name, such as Google Drive.
  ///
  /// In en, this message translates to:
  /// **'On this device it stops syncing through {folder}. Anyone else who uses it there, including your other devices, will need access shared again. The copy in {folder} is left as it is.'**
  String serverMoveLeaves(String folder);

  /// The Primary button of the move confirm.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get serverMoveConfirm;

  /// Toast after a notebook moved to your server.
  ///
  /// In en, this message translates to:
  /// **'Moved “{name}” to your server'**
  String serverMoved(String name);

  /// Shown when a move failed; the reason follows.
  ///
  /// In en, this message translates to:
  /// **'The notebook wasn’t moved, and nothing changed on this device.'**
  String get serverMoveFailed;

  /// Button in Notebook details: share this notebook with other people.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareButton;

  /// Title of the Share dialog.
  ///
  /// In en, this message translates to:
  /// **'Share “{name}”'**
  String shareTitle(String name);

  /// Caption under a share code that needs the owner to let each person in.
  ///
  /// In en, this message translates to:
  /// **'You let each person in'**
  String get shareAskEach;

  /// Button: make a share code for this level.
  ///
  /// In en, this message translates to:
  /// **'Make code'**
  String get shareMakeCode;

  /// Menu item: replace a share code with a new one.
  ///
  /// In en, this message translates to:
  /// **'New code'**
  String get shareNewCode;

  /// Check item in a share code's menu.
  ///
  /// In en, this message translates to:
  /// **'Let people in without asking'**
  String get shareLetInWithoutAsking;

  /// Tooltip on the share code menu.
  ///
  /// In en, this message translates to:
  /// **'Makes a new code. The old one stops working'**
  String get shareNewCodeTip;

  /// What Copy puts on the clipboard for a share code: a link that works on any server, and the code as a fallback.
  ///
  /// In en, this message translates to:
  /// **'Join “{name}” in Openote: {link} Or type the code {code}.'**
  String shareCopyLinkText(String name, String link, String code);

  /// Toast after copying a share code.
  ///
  /// In en, this message translates to:
  /// **'Copied the code and the server address'**
  String get shareCopied;

  /// Toast after Copy in Share: the invite link was copied.
  ///
  /// In en, this message translates to:
  /// **'Copied the link'**
  String get shareLinkCopied;

  /// Small heading above the requests waiting to be let in.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get shareWaiting;

  /// Caption under a request: asked to view, and when.
  ///
  /// In en, this message translates to:
  /// **'Asked to view · {time}'**
  String shareAskedView(String time);

  /// Caption under a request: asked to edit, and when.
  ///
  /// In en, this message translates to:
  /// **'Asked to edit · {time}'**
  String shareAskedEdit(String time);

  /// Button: let a person who asked into the notebook.
  ///
  /// In en, this message translates to:
  /// **'Let in'**
  String get shareLetIn;

  /// Button: turn down a person who asked.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get shareDecline;

  /// Alert card title: someone asked to join a notebook this person shares (style guide 7k).
  ///
  /// In en, this message translates to:
  /// **'{name} asked to join “{notebook}”'**
  String joinAskTitle(String name, String notebook);

  /// Toast after letting a person into a shared notebook from the alert card.
  ///
  /// In en, this message translates to:
  /// **'Let {name} in'**
  String joinAskLetInDone(String name);

  /// Toast when answering a join request from the alert card failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach the server. Try again, or answer in Share.'**
  String get joinAskFailed;

  /// Tooltip on the join request card's close button: hides it on this device; the request still waits in Share.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get joinAskNotNow;

  /// Small heading above who has the notebook.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get sharePeople;

  /// Caption beside the notebook's owner in the people list.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get shareOwner;

  /// Button: take the notebook away from one person.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get shareRemove;

  /// Asked after removing someone from a shared notebook while a code lets anyone in without asking.
  ///
  /// In en, this message translates to:
  /// **'Ask before letting people in?'**
  String get shareAskFirstTitle;

  /// Body of the question after removing someone. name is the person just removed.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the code gets in without asking, so {name} could join again with it. If you ask first, the code changes and you let each person in.'**
  String shareAskFirstBody(String name);

  /// Button: turn off letting people in without asking. The code changes.
  ///
  /// In en, this message translates to:
  /// **'Ask me first'**
  String get shareAskFirst;

  /// Button and confirm action: everyone but the owner loses the notebook.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get shareStop;

  /// Confirm title before stopping sharing.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing “{name}”?'**
  String shareStopTitle(String name);

  /// Prose in the stop sharing confirm.
  ///
  /// In en, this message translates to:
  /// **'Everyone but you loses it now, and both codes stop working. What is on their devices stays there.'**
  String get shareStopBody;

  /// Note in the join dialog for a shared notebook: who is asked.
  ///
  /// In en, this message translates to:
  /// **'{who} will be asked to let you in. The notebook is kept on their server.'**
  String serverShareAskNote(String who);

  /// Note in the join dialog for a shared notebook anyone with the code can join.
  ///
  /// In en, this message translates to:
  /// **'The notebook is kept on its owner’s server.'**
  String get serverShareKeptOn;

  /// Menu item and dialog title: set up a new Openote Server from the app.
  ///
  /// In en, this message translates to:
  /// **'Set up a server'**
  String get serverSetupTitle;

  /// Prose at the top of the set up dialog.
  ///
  /// In en, this message translates to:
  /// **'Type the address of your new server and the setup code it gave you.'**
  String get serverSetupBody;

  /// Field label: the one-time setup code of a new server.
  ///
  /// In en, this message translates to:
  /// **'Setup code'**
  String get serverSetupCode;

  /// Title of the second step of setting up a server.
  ///
  /// In en, this message translates to:
  /// **'About your server'**
  String get serverSetupAbout;

  /// A kind of server: one person's own.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get serverKindPersonal;

  /// Caption under the Personal choice.
  ///
  /// In en, this message translates to:
  /// **'Your own notebooks on all your devices, and the people you share them with'**
  String get serverKindPersonalHint;

  /// A kind of server: an organisation.
  ///
  /// In en, this message translates to:
  /// **'Organisation'**
  String get serverKindOrganisation;

  /// Caption under the Organisation choice.
  ///
  /// In en, this message translates to:
  /// **'Teams, and the people in them. A school, a business, a club'**
  String get serverKindOrganisationHint;

  /// Server setup: tick box, on by default. Off means the admin updates the server from the app or the server instead.
  ///
  /// In en, this message translates to:
  /// **'Update the server automatically'**
  String get serverSetupAutoUpdate;

  /// Field label: the name of the new server, which people see when they join.
  ///
  /// In en, this message translates to:
  /// **'Server name'**
  String get serverSetupName;

  /// Helper text under the server name field.
  ///
  /// In en, this message translates to:
  /// **'What people see when they join'**
  String get serverSetupNameHelp;

  /// Title of the step that shows the recovery code once.
  ///
  /// In en, this message translates to:
  /// **'Your recovery code'**
  String get serverRecoveryTitle;

  /// Prose above the recovery code.
  ///
  /// In en, this message translates to:
  /// **'If you lose every device, this code is the only way back in. Keep it somewhere safe, away from this device.'**
  String get serverRecoveryBody;

  /// Check box under the recovery code.
  ///
  /// In en, this message translates to:
  /// **'I’ve saved it'**
  String get serverRecoverySaved;

  /// The Primary button that sets the server up.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get serverSetupFinish;

  /// Toast after a server was set up and this device joined it.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is ready'**
  String serverSetupDone(String name);

  /// The setup code was not right.
  ///
  /// In en, this message translates to:
  /// **'That setup code isn’t right. Check it and try again.'**
  String get serverErrSetupCode;

  /// The server was set up already.
  ///
  /// In en, this message translates to:
  /// **'This server is already set up. Join it with a code instead.'**
  String get serverErrAlreadySetUp;

  /// Settings, Connections: the row that opens the list of servers this device has joined.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get settingsServers;

  /// Caption under the Servers row in Settings.
  ///
  /// In en, this message translates to:
  /// **'The servers this device has joined'**
  String get settingsServersHint;

  /// Under a server in the Servers list: the name this person joined with.
  ///
  /// In en, this message translates to:
  /// **'Joined as {name}'**
  String serversJoinedAs(String name);

  /// Button and dialog title: make a code so another of this person's devices can join the server.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get serversAddDevice;

  /// Button: forget a server on this device. Its notebooks stay on this device.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get serversForget;

  /// Title of the question before forgetting a server.
  ///
  /// In en, this message translates to:
  /// **'Forget “{name}” on this device?'**
  String serversForgetTitle(String name);

  /// Body of the question before forgetting a server.
  ///
  /// In en, this message translates to:
  /// **'This device signs out of it. Its notebooks stay on this device as ordinary notebooks, and nothing is deleted. To sync them again, join with a new code.'**
  String get serversForgetBody;

  /// Toast after a server was forgotten.
  ///
  /// In en, this message translates to:
  /// **'Forgot “{name}”. Its notebooks are still here.'**
  String serversForgotten(String name);

  /// Button beside the error that an address now belongs to another organisation.
  ///
  /// In en, this message translates to:
  /// **'Forget the old server'**
  String get serversForgetOld;

  /// Add device: how to use the code on the other device.
  ///
  /// In en, this message translates to:
  /// **'On the new device, choose Add notebook, then Join with a code or link, and type this. It becomes you, with everything you can do now, admin included. The notebooks you made come with it.'**
  String get addDeviceBody;

  /// Add device: how long the code lasts.
  ///
  /// In en, this message translates to:
  /// **'Works once, for 15 minutes.'**
  String get addDeviceExpiry;

  /// Add device: this person is at their device limit.
  ///
  /// In en, this message translates to:
  /// **'You’re at your device limit, so “{device}” will be signed out when the new one joins.'**
  String addDeviceReplaces(String device);

  /// The server notebook is connected to its server right now.
  ///
  /// In en, this message translates to:
  /// **'Connected to “{org}”'**
  String serverConnectedTo(String org);

  /// A server notebook that is not open: it syncs with its server when opened.
  ///
  /// In en, this message translates to:
  /// **'Syncs with “{org}” when open'**
  String serverSyncsWhenOpen(String org);

  /// Last step of setting up a school or business server.
  ///
  /// In en, this message translates to:
  /// **'This device has joined it as its first admin.'**
  String get serverReadyOrg;

  /// Button on the last step of setting up a server: open the notebook list.
  ///
  /// In en, this message translates to:
  /// **'Open notebooks'**
  String get serverReadyOpen;

  /// First step of Set up a server: choosing where the server runs.
  ///
  /// In en, this message translates to:
  /// **'A server keeps your notebooks up to date on all your devices as you write, and lets you share them with other people. You set it up once.'**
  String get serverWhereBody;

  /// Caption under the Cloudflare choice. Cloudflare is a company name and stays as it is.
  ///
  /// In en, this message translates to:
  /// **'You need a Cloudflare account'**
  String get serverWhereCloudflareHint;

  /// A choice in Set up a server: a server that is already running and waiting to be set up.
  ///
  /// In en, this message translates to:
  /// **'A server I already have'**
  String get serverWhereOwn;

  /// Caption under the choice of a server that is already running.
  ///
  /// In en, this message translates to:
  /// **'You have its address and setup code'**
  String get serverWhereOwnHint;

  /// Small print under the choices in Set up a server.
  ///
  /// In en, this message translates to:
  /// **'Whoever runs the server can read what is stored on it, as with any shared drive.'**
  String get serverWhereNote;

  /// Title of the step where the person connects their Cloudflare account.
  ///
  /// In en, this message translates to:
  /// **'Connect your Cloudflare account'**
  String get cfConnectTitle;

  /// Field label: the Cloudflare API token, named as Cloudflare names it.
  ///
  /// In en, this message translates to:
  /// **'API token'**
  String get cfKey;

  /// Under the token field once the token is checked.
  ///
  /// In en, this message translates to:
  /// **'Works with the account “{name}”'**
  String cfKeyWorks(String name);

  /// Field label: which Cloudflare account, when the token reaches more than one.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get cfAccount;

  /// Small print about cost before setting up on Cloudflare.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare’s plan and limits apply to this server. On the free plan, going over a daily limit pauses it until the next day.'**
  String get cfFree;

  /// Title while the server is being set up on Cloudflare.
  ///
  /// In en, this message translates to:
  /// **'Setting up your server'**
  String get cfWorkingTitle;

  /// A step of setting up on Cloudflare.
  ///
  /// In en, this message translates to:
  /// **'Made sure the name is free'**
  String get cfStepName;

  /// A step of setting up on Cloudflare: the server program is uploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded Openote Server {version}'**
  String cfStepUpload(String version);

  /// A step of setting up on Cloudflare.
  ///
  /// In en, this message translates to:
  /// **'Turned on its web address'**
  String get cfStepAddress;

  /// A step of setting up on Cloudflare: the new server answers.
  ///
  /// In en, this message translates to:
  /// **'The server answers'**
  String get cfStepReady;

  /// Under the steps while setting up on Cloudflare.
  ///
  /// In en, this message translates to:
  /// **'About a minute.'**
  String get cfWorkingNote;

  /// Button: run the failed step again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cfTryAgain;

  /// Error: the token reaches no Cloudflare account.
  ///
  /// In en, this message translates to:
  /// **'This Cloudflare sign-in can’t reach an account. Sign out and sign in with another.'**
  String get cfErrNoAccount;

  /// Error: the new server did not answer in time.
  ///
  /// In en, this message translates to:
  /// **'The server didn’t answer in time. Try again in a minute.'**
  String get cfErrNotReady;

  /// Error: Cloudflare could not be reached.
  ///
  /// In en, this message translates to:
  /// **'Openote couldn’t reach Cloudflare. Check your connection and try again.'**
  String get cfErrOffline;

  /// Error: Cloudflare refused a step.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare refused that step. Try again, or check the account in Cloudflare.'**
  String get cfErrRefused;

  /// Sidebar: a class's notebook of the teacher's material.
  ///
  /// In en, this message translates to:
  /// **'Team material'**
  String get teamMaterial;

  /// Sidebar: a student's own notebook in a class.
  ///
  /// In en, this message translates to:
  /// **'My work'**
  String get teamMyWork;

  /// Sidebar: the notebook everyone in a class can edit.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get teamShared;

  /// Sidebar: the folding row that holds every student's work (teachers).
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get teamMembers;

  /// Sidebar: the folding row that holds a class's groups (teachers).
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get teamGroups;

  /// Sidebar: field that filters the students by name.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get teamFind;

  /// Sidebar: under a class the person asked to join; name is the teacher.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name}'**
  String teamWaitingFor(String name);

  /// Sidebar: under a class the person asked to join, when the teacher is not known.
  ///
  /// In en, this message translates to:
  /// **'Waiting to join'**
  String get teamWaiting;

  /// Sidebar: under a class that ended or that the person was removed from. Nothing is deleted.
  ///
  /// In en, this message translates to:
  /// **'Ended. You can still read it.'**
  String get teamEnded;

  /// Tooltip on the lock: this class notebook can be read but not changed.
  ///
  /// In en, this message translates to:
  /// **'You can view this. Only a team lead can change it.'**
  String get teamViewOnly;

  /// Tooltip on the menu button of a team’s heading in the sidebar.
  ///
  /// In en, this message translates to:
  /// **'Team menu'**
  String get teamMenu;

  /// Class heading menu: fold every notebook in the class.
  ///
  /// In en, this message translates to:
  /// **'Fold all'**
  String get teamFoldAll;

  /// Tooltip: open the previous student's work at the same page (teachers).
  ///
  /// In en, this message translates to:
  /// **'Previous member, same page'**
  String get teamPrevMember;

  /// Tooltip: open the next student's work at the same page (teachers).
  ///
  /// In en, this message translates to:
  /// **'Next member, same page'**
  String get teamNextMember;

  /// Strip above a student's work: which student of how many, e.g. '14 of 28'.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total}'**
  String teamMemberOf(int n, int total);

  /// The Servers list when this device has joined none: its heading.
  ///
  /// In en, this message translates to:
  /// **'No servers yet'**
  String get serversEmptyTitle;

  /// Under serversEmptyTitle, above the Join with a code and Set up a server buttons.
  ///
  /// In en, this message translates to:
  /// **'A server keeps your notebooks in sync on all your devices and lets you share them. Set up your own, or join one with a code.'**
  String get serversEmptyBody;

  /// A server in the Servers list whose open notebook is connected now.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get serversConnected;

  /// A server in the Servers list none of whose notebooks is open, so none is connected now.
  ///
  /// In en, this message translates to:
  /// **'Syncs when one of its notebooks is open'**
  String get serversWhenOpen;

  /// Set up a server, last step: this device has joined the new server.
  ///
  /// In en, this message translates to:
  /// **'This device has joined it.'**
  String get serverReadyJoined;

  /// Set up a server, last step: first next step, moving a notebook to the new server.
  ///
  /// In en, this message translates to:
  /// **'Add a notebook'**
  String get serverReadyMoveTitle;

  /// Under serverReadyMoveTitle: how to move a notebook.
  ///
  /// In en, this message translates to:
  /// **'Open a notebook’s details and choose Move to my server.'**
  String get serverReadyMoveBody;

  /// Set up a server, last step: second next step, using the server on another device.
  ///
  /// In en, this message translates to:
  /// **'Add another device'**
  String get serverReadyDeviceTitle;

  /// Under serverReadyDeviceTitle, beside the Add device button.
  ///
  /// In en, this message translates to:
  /// **'The other device gets a code that works once. No approval is needed.'**
  String get serverReadyDeviceBody;

  /// Servers: button on a server the person is an admin of; opens Server updates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get serverUpdatesButton;

  /// Title of the dialog where an admin updates their server.
  ///
  /// In en, this message translates to:
  /// **'Server updates'**
  String get serverUpdatesTitle;

  /// Server updates: the version the server runs now.
  ///
  /// In en, this message translates to:
  /// **'This server runs version {version}.'**
  String serverUpdatesVersion(String version);

  /// Server updates: no newer version is known.
  ///
  /// In en, this message translates to:
  /// **'It’s up to date.'**
  String get serverUpdatesUpToDate;

  /// Server updates: a newer, checked version can be installed.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is ready to install.'**
  String serverUpdatesReady(String version);

  /// Server updates: when the newer version came out, under the line that says it is ready.
  ///
  /// In en, this message translates to:
  /// **'Released {date} ({days, plural, =0{today} =1{yesterday} other{{days} days ago}})'**
  String serverUpdatesReleased(String date, int days);

  /// Button in a server's window that opens Server backups, and the heading of the nightly backups there.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get serverBackupsHeading;

  /// Title of the window where an admin keeps copies of the server and goes back to one.
  ///
  /// In en, this message translates to:
  /// **'Server backups'**
  String get serverBackupsTitle;

  /// Server updates window: when the nightly backup runs.
  ///
  /// In en, this message translates to:
  /// **'Every night at {time}'**
  String serverBackupNightly(String time);

  /// Server updates window: how many nights of backups are kept.
  ///
  /// In en, this message translates to:
  /// **'{keep, plural, =1{Keeps the last night} other{Keeps the last {keep} nights}}'**
  String serverBackupKept(int keep);

  /// Server updates window: the last backup worked, with when and how big.
  ///
  /// In en, this message translates to:
  /// **'Last backup worked: {when}, {size}'**
  String serverBackupWorked(String when, String size);

  /// Server updates window: the last backup did not finish, with when.
  ///
  /// In en, this message translates to:
  /// **'The last backup didn’t finish ({when})'**
  String serverBackupFailed(String when);

  /// Server updates window: no backup has run yet.
  ///
  /// In en, this message translates to:
  /// **'No backup has run yet'**
  String get serverBackupNone;

  /// Server updates window: button that makes a backup now.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get serverBackupNow;

  /// Backup key window: title.
  ///
  /// In en, this message translates to:
  /// **'Save your backup key'**
  String get serverBackupKeyTitle;

  /// Backup key window: what the key is for, shown with the key once.
  ///
  /// In en, this message translates to:
  /// **'Backups are locked with this key, so a copied backup folder is unreadable on its own. You will need it to restore. Openote can’t show it again.'**
  String get serverBackupKeyBody;

  /// Backup key window: where to keep the key.
  ///
  /// In en, this message translates to:
  /// **'Keep it somewhere other than this server. Without it, backups can’t be restored.'**
  String get serverBackupKeyWarn;

  /// Backup key window: tick that the key is saved.
  ///
  /// In en, this message translates to:
  /// **'I have saved the key'**
  String get serverBackupKeySaved;

  /// Server updates window: label of the backup key line.
  ///
  /// In en, this message translates to:
  /// **'Backup key'**
  String get serverBackupKeyRow;

  /// Server updates window: the backup key exists, with when it was made.
  ///
  /// In en, this message translates to:
  /// **'Made on {date}. Needed to restore'**
  String serverBackupKeySet(String date);

  /// Server updates window: no backup key yet, so backups are not locked.
  ///
  /// In en, this message translates to:
  /// **'Backups aren’t locked yet'**
  String get serverBackupKeyNone;

  /// Server updates window: button that makes the first backup key.
  ///
  /// In en, this message translates to:
  /// **'Make a key'**
  String get serverBackupKeyMake;

  /// Server updates window: button that makes a replacement backup key.
  ///
  /// In en, this message translates to:
  /// **'Make a new key'**
  String get serverBackupKeyNew;

  /// Server window: heading of the archive part.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get serverArchiveHeading;

  /// Server window: what an archive is, and that it only helps if made before the server is lost.
  ///
  /// In en, this message translates to:
  /// **'One locked file with everything on this server, for setting up a new one. Save one now and then, before you need it.'**
  String get serverArchiveBody;

  /// Server window: button that saves an archive to a file.
  ///
  /// In en, this message translates to:
  /// **'Save an archive'**
  String get serverArchiveSave;

  /// Server window: shown while the archive is being saved.
  ///
  /// In en, this message translates to:
  /// **'Saving the archive. Keep this window open.'**
  String get serverArchiveSaving;

  /// Server window: the archive was saved.
  ///
  /// In en, this message translates to:
  /// **'Archive saved'**
  String get serverArchiveSaved;

  /// Archive key window: title.
  ///
  /// In en, this message translates to:
  /// **'Save your archive key'**
  String get serverArchiveKeyTitle;

  /// Archive key window: what the key is for, shown with the key once.
  ///
  /// In en, this message translates to:
  /// **'The archive is locked with this key. Anyone with the file and this key can read everything in it, and without the key nobody can. Openote can’t show it again.'**
  String get serverArchiveKeyBody;

  /// Archive key window: where to keep the key.
  ///
  /// In en, this message translates to:
  /// **'Keep it apart from the archive file. Without it the archive can’t be opened.'**
  String get serverArchiveKeyWarn;

  /// Server setup: title of the line that offers restoring from an archive.
  ///
  /// In en, this message translates to:
  /// **'Have an archive from another server?'**
  String get serverRestoreRow;

  /// Server setup: what restoring from an archive does.
  ///
  /// In en, this message translates to:
  /// **'Bring everyone and everything onto this server instead of starting empty.'**
  String get serverRestoreRowBody;

  /// Server setup: button that opens the restore from an archive window.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get serverRestoreButton;

  /// Restore window: title.
  ///
  /// In en, this message translates to:
  /// **'Restore from an archive'**
  String get serverRestoreTitle;

  /// Restore window: what will happen.
  ///
  /// In en, this message translates to:
  /// **'This server is new and empty, so nothing here is replaced. Choose the archive file and type the key that was shown when it was saved.'**
  String get serverRestoreBody;

  /// Shown after restoring an archive on a new server: the old server's later removals are not known.
  ///
  /// In en, this message translates to:
  /// **'People and devices you removed after this archive was saved may have access again. Check People.'**
  String get serverRestoreCheckPeople;

  /// Restore window: button that chooses the archive file.
  ///
  /// In en, this message translates to:
  /// **'Choose archive'**
  String get serverRestoreChoose;

  /// Restore window: label of the archive key field.
  ///
  /// In en, this message translates to:
  /// **'Archive key'**
  String get serverRestoreKey;

  /// Restore window: shown while restoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring. Keep this window open.'**
  String get serverRestoreWorking;

  /// Restore window: finished, and what people do next.
  ///
  /// In en, this message translates to:
  /// **'{name} is back. People sign in again on the devices they already use. If this server has a new address, an admin signs in first with their recovery code, then everyone joins again with a new code.'**
  String serverRestoreDone(String name);

  /// Archive: the key does not open the archive.
  ///
  /// In en, this message translates to:
  /// **'That key does not open this archive.'**
  String get serverArchiveErrKey;

  /// Archive: the file is damaged, in the wrong order, or from a newer Openote.
  ///
  /// In en, this message translates to:
  /// **'This archive is damaged, or from a newer Openote. Update this server and try again.'**
  String get serverArchiveErrDamaged;

  /// Archive: the file ends before the last page.
  ///
  /// In en, this message translates to:
  /// **'This archive ends too soon. Choose the whole file.'**
  String get serverArchiveErrShort;

  /// Restore a backup window: title.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get serverBackupRestoreTitle;

  /// Restore a backup window: what will be replaced, said before anything happens.
  ///
  /// In en, this message translates to:
  /// **'This replaces everything on this server with the backup you choose: people, notebooks and files. Anything changed since then is gone from the server, and devices send their own copies again. What is here now is kept aside on the server’s disk, not deleted.'**
  String get serverBackupRestoreBody;

  /// Restore a backup window: label of the backup key field, shown for a locked backup.
  ///
  /// In en, this message translates to:
  /// **'Backup key'**
  String get serverBackupRestoreKey;

  /// Restore a backup window: asks for the server name to be typed.
  ///
  /// In en, this message translates to:
  /// **'Type {name} to confirm'**
  String serverBackupRestoreType(String name);

  /// Restore a backup window: the server is restarting to finish.
  ///
  /// In en, this message translates to:
  /// **'Restoring. The server restarts in a moment, then sign in again if asked.'**
  String get serverBackupRestoreStarted;

  /// Restore a backup window: the backup is ready; the server must be restarted by hand.
  ///
  /// In en, this message translates to:
  /// **'The backup is ready. Restart the server to finish restoring.'**
  String get serverBackupRestoreManual;

  /// Restore a backup window: that backup cannot be used.
  ///
  /// In en, this message translates to:
  /// **'That backup can’t be used. Choose another.'**
  String get serverBackupRestoreErrName;

  /// Restore a backup window: the backup key does not open the backup.
  ///
  /// In en, this message translates to:
  /// **'That backup key does not open this backup.'**
  String get serverBackupRestoreErrKey;

  /// Backups: one is being made right now.
  ///
  /// In en, this message translates to:
  /// **'Backing up now…'**
  String get serverBackupRunning;

  /// Backups: one is being opened, to be restored.
  ///
  /// In en, this message translates to:
  /// **'Opening a backup to restore. The server restarts when it is ready…'**
  String get serverBackupOpening;

  /// Backups: a restore was asked for and could not be done.
  ///
  /// In en, this message translates to:
  /// **'The last restore didn’t work. Nothing on the server changed.'**
  String get serverBackupRestoreFailed;

  /// Restore window: under a backup that was checked and found damaged.
  ///
  /// In en, this message translates to:
  /// **'damaged'**
  String get serverBackupBad;

  /// Restore a backup window: a backup row that is locked with a key.
  ///
  /// In en, this message translates to:
  /// **'locked'**
  String get serverBackupLocked;

  /// Tooltip on the line that says the last backup was checked.
  ///
  /// In en, this message translates to:
  /// **'Opened and checked after it was made. Your backup key isn’t tested here.'**
  String get serverBackupCheckedTip;

  /// Server window: the backup was opened and checked after it was made; the key is not tested here.
  ///
  /// In en, this message translates to:
  /// **'Opened and checked'**
  String get serverBackupChecked;

  /// Server window: opening the backup after it was made found a problem.
  ///
  /// In en, this message translates to:
  /// **'Opened after it was made, and found a problem. Back up again now.'**
  String get serverBackupCheckFailed;

  /// Servers: button that changes the address of a server that has moved.
  ///
  /// In en, this message translates to:
  /// **'Change address'**
  String get serversChangeAddress;

  /// Change address window: what it does.
  ///
  /// In en, this message translates to:
  /// **'Use this when the server has moved. Openote checks that the new address holds this same organisation before it sends anything there. Anything not yet sent stays on this device and is sent once it’s connected.'**
  String get serverAddressBody;

  /// Change address window: label of the new address field.
  ///
  /// In en, this message translates to:
  /// **'New address'**
  String get serverAddressField;

  /// Change address window: button that changes the address.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get serverAddressRun;

  /// Change address window: connected at the new address.
  ///
  /// In en, this message translates to:
  /// **'Now using the new address'**
  String get serverAddressDone;

  /// Error: this device never learned the server key, so cannot check a new address.
  ///
  /// In en, this message translates to:
  /// **'This device hasn’t yet learned this server’s key, so it can’t tell that the new address is the same server. Join again with a new code instead.'**
  String get serverErrNoServerKey;

  /// Error: the server at the new address does not know this device.
  ///
  /// In en, this message translates to:
  /// **'The server at that address doesn’t know this device. Join again with a new code.'**
  String get serverErrUnknownDevice;

  /// Server window, Cloudflare servers: heading of the part that goes back to an earlier time.
  ///
  /// In en, this message translates to:
  /// **'Go back in time'**
  String get serverRollbackHeading;

  /// Server window: what going back does, and who can bring back what it replaced.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare keeps this server’s history for {days} days. You can put everything back as it was at an earlier time.'**
  String serverRollbackBody(int days);

  /// Server window: the last time the server was put back, and who asked.
  ///
  /// In en, this message translates to:
  /// **'Last put back to {when}, asked by {who}.'**
  String serverRollbackLast(String when, String who);

  /// Server window: the state from before the last go-back is kept, and who can use it.
  ///
  /// In en, this message translates to:
  /// **'How it was before is kept until {until}. Only the setup code from the hosting account and the recovery code can bring it back, not anyone signed in here.'**
  String serverRollbackKept(String until);

  /// Server window: the button that opens the go-back window.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get serverRollbackButton;

  /// Go back window: title.
  ///
  /// In en, this message translates to:
  /// **'Go back to an earlier time'**
  String get serverRollbackTitle;

  /// Go back window: what is replaced, said before anything happens.
  ///
  /// In en, this message translates to:
  /// **'Everything on this server, people, devices, notebooks and settings, is put back as it was at the time you choose. Anything written since is taken off the server, and devices send their own copies again. How it is now is kept aside for 30 days, out of reach of everyone signed in.'**
  String get serverRollbackWarn;

  /// Go back window: button that picks the day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get serverRollbackDay;

  /// Go back window: the time chosen, shown as a line.
  ///
  /// In en, this message translates to:
  /// **'Back to {when}'**
  String serverRollbackAt(String when);

  /// Go back window: button that picks the time of day.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get serverRollbackTime;

  /// Go back window: it has started.
  ///
  /// In en, this message translates to:
  /// **'Going back. The server picks itself up again in a moment; sign in again if asked.'**
  String get serverRollbackStarted;

  /// Go back window: that time cannot be used.
  ///
  /// In en, this message translates to:
  /// **'That time can’t be used. Choose another.'**
  String get serverRollbackErr;

  /// Server window, Archive: explains keeping copies in a folder.
  ///
  /// In en, this message translates to:
  /// **'Or keep a copy in a folder on this device, about once a day while Openote is open.'**
  String get serverArchiveAutoBody;

  /// Server updates window, copies kept elsewhere
  ///
  /// In en, this message translates to:
  /// **'If Google Drive, OneDrive or SharePoint syncs the folder, the copies are kept off this device too'**
  String get serverArchiveAutoTip;

  /// Server window, Archive: copies are being saved to a folder.
  ///
  /// In en, this message translates to:
  /// **'Saving a copy about once a day to {folder}.'**
  String serverArchiveAutoOn(String folder);

  /// Server window, Archive: when the last copy in the folder was saved.
  ///
  /// In en, this message translates to:
  /// **'Last copy {when}.'**
  String serverArchiveAutoLast(String when);

  /// Server window, Archive: no copy has been saved to the folder yet.
  ///
  /// In en, this message translates to:
  /// **'No copy saved yet.'**
  String get serverArchiveAutoNone;

  /// Server window, Archive: the last try to save a copy to the folder did not work.
  ///
  /// In en, this message translates to:
  /// **'The last try did not work. Check that the folder is still there and the server can be reached.'**
  String get serverArchiveAutoProblem;

  /// Server window, Archive: button that turns on copies in a folder.
  ///
  /// In en, this message translates to:
  /// **'Keep copies in a folder'**
  String get serverArchiveAutoStart;

  /// Server window, Archive: button that turns off copies in a folder.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get serverArchiveAutoStop;

  /// Key window for the copies in a folder: what the key is for.
  ///
  /// In en, this message translates to:
  /// **'Every copy saved in the folder is locked with this key. Keep it somewhere safe that is not this device: a copy cannot be opened without it. This device keeps it too, only so each new copy can be made.'**
  String get serverArchiveAutoKeyBody;

  /// Server window, Archive: the server can copy itself to another place each day.
  ///
  /// In en, this message translates to:
  /// **'Or have the server send a copy to another place each day.'**
  String get serverOffsiteBody;

  /// Server updates window, copies kept elsewhere
  ///
  /// In en, this message translates to:
  /// **'Every copy is locked. To restore one, choose all its numbered pages when setting up a new server.'**
  String get serverOffsiteHow;

  /// Server updates window, copies kept elsewhere
  ///
  /// In en, this message translates to:
  /// **'Amazon S3, Cloudflare R2, Backblaze B2'**
  String get serverOffsiteS3Hint;

  /// Server updates window, copies kept elsewhere
  ///
  /// In en, this message translates to:
  /// **'Nextcloud and others'**
  String get serverOffsiteDavHint;

  /// Server window, Archive: button that opens the copy-to-another-place window.
  ///
  /// In en, this message translates to:
  /// **'Copy to another place'**
  String get serverOffsiteButton;

  /// Copy to another place window: the S3-compatible choice.
  ///
  /// In en, this message translates to:
  /// **'S3-compatible'**
  String get serverOffsiteKindS3;

  /// Copy to another place window: the WebDAV choice.
  ///
  /// In en, this message translates to:
  /// **'WebDAV'**
  String get serverOffsiteKindDav;

  /// Copy to another place window: address field.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get serverOffsiteAddress;

  /// Copy to another place window: S3 bucket field.
  ///
  /// In en, this message translates to:
  /// **'Bucket'**
  String get serverOffsiteBucket;

  /// Copy to another place window: S3 region field, optional.
  ///
  /// In en, this message translates to:
  /// **'Region (optional)'**
  String get serverOffsiteRegion;

  /// Copy to another place window: folder field, optional.
  ///
  /// In en, this message translates to:
  /// **'Folder (optional)'**
  String get serverOffsiteFolder;

  /// Copy to another place window: access key or user name field.
  ///
  /// In en, this message translates to:
  /// **'Access key or user name'**
  String get serverOffsiteUser;

  /// Copy to another place window: secret key or password field.
  ///
  /// In en, this message translates to:
  /// **'Secret key or password'**
  String get serverOffsiteSecret;

  /// Copy to another place window: saves the place after trying it.
  ///
  /// In en, this message translates to:
  /// **'Save and test'**
  String get serverOffsiteSave;

  /// Server window, Archive: where copies are going.
  ///
  /// In en, this message translates to:
  /// **'Copying to {where}.'**
  String serverOffsiteWhere(String where);

  /// Server window, Archive: the last copy to another place did not work.
  ///
  /// In en, this message translates to:
  /// **'The copy on {when} did not work. It tries again later.'**
  String serverOffsiteFailed(String when);

  /// Server window, Archive: a copy to another place is being made now.
  ///
  /// In en, this message translates to:
  /// **'Copying now.'**
  String get serverOffsiteRunning;

  /// Server window, Archive: nothing has been copied to the other place yet.
  ///
  /// In en, this message translates to:
  /// **'Nothing copied yet.'**
  String get serverOffsiteNone;

  /// Server window, Archive: starts a copy to the other place now.
  ///
  /// In en, this message translates to:
  /// **'Copy now'**
  String get serverOffsiteNow;

  /// Key window for the copy to another place: what the key is for.
  ///
  /// In en, this message translates to:
  /// **'Every copy the server saves is locked with this key. Keep it somewhere safe that is not this server: without it, no copy can be opened. The server keeps it too, only to lock each copy.'**
  String get serverOffsiteKeyBody;

  /// Copy to another place window: the address cannot be used.
  ///
  /// In en, this message translates to:
  /// **'That address can’t be used. It must start with https and not be on a private network.'**
  String get serverOffsiteErrUrl;

  /// Copy to another place window: the place could not be reached.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Check the address and the sign-in.'**
  String get serverOffsiteErrReach;

  /// Copy to another place window: a field is not right.
  ///
  /// In en, this message translates to:
  /// **'Check the details and try again.'**
  String get serverOffsiteErrField;

  /// Server updates: the server is installing a version now.
  ///
  /// In en, this message translates to:
  /// **'Installing version {version}. Notebooks reconnect by themselves when it’s done.'**
  String serverUpdatesInstalling(String version);

  /// Server updates: the last install did not work and the server kept its version.
  ///
  /// In en, this message translates to:
  /// **'The last update didn’t install, so the server stayed on version {version}. You can try again.'**
  String serverUpdatesFailed(String version);

  /// Server updates: a Cloudflare server set up before servers could update themselves.
  ///
  /// In en, this message translates to:
  /// **'This server was set up before servers could update themselves. Use Set up a server once more with the same Cloudflare account. Its notebooks and people stay.'**
  String get serverUpdatesSetUpAgain;

  /// Server updates: the server cannot install updates itself where it runs (for example a Docker container without its updater).
  ///
  /// In en, this message translates to:
  /// **'This server can’t update itself where it runs. Update it there instead.'**
  String get serverUpdatesCannot;

  /// Confirm: install a server version now.
  ///
  /// In en, this message translates to:
  /// **'Update the server to {version}?'**
  String serverUpdatesInstallTitle(String version);

  /// Confirm body: what installing a server version does.
  ///
  /// In en, this message translates to:
  /// **'The server makes a backup, then restarts on the new version. Everyone’s notebooks pause and then reconnect. If the new version doesn’t start, the server goes back to this one by itself.'**
  String get serverUpdatesInstallBody;

  /// Confirm: turn off automatic server updates.
  ///
  /// In en, this message translates to:
  /// **'Stop updating automatically?'**
  String get serverUpdatesAutoOffTitle;

  /// Confirm body: what turning off automatic server updates means.
  ///
  /// In en, this message translates to:
  /// **'You’ll install each update yourself from here, security fixes too.'**
  String get serverUpdatesAutoOffBody;

  /// Confirm button: turn off automatic server updates.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get serverUpdatesAutoOff;

  /// Server updates: link that opens the server’s own web page in the browser.
  ///
  /// In en, this message translates to:
  /// **'Server page'**
  String get serverPage;

  /// Tooltip on the Server page link.
  ///
  /// In en, this message translates to:
  /// **'Open the server’s own web page in your browser'**
  String get serverPageTip;

  /// Tooltip on Open, on a server in Servers: opens the server window.
  ///
  /// In en, this message translates to:
  /// **'See its notebooks and settings'**
  String get serverOpenTip;

  /// Server window: heading over notebooks anyone on the server can find and join.
  ///
  /// In en, this message translates to:
  /// **'Notebooks you can join'**
  String get serverNotebooksToJoin;

  /// Server window: the person has no notebooks on this server yet.
  ///
  /// In en, this message translates to:
  /// **'None yet.'**
  String get serverNoNotebooks;

  /// Small heading over the pages only a server's admins see, in the server window.
  ///
  /// In en, this message translates to:
  /// **'For admins'**
  String get serverRailAdmins;

  /// Name of the server window page with the person's own name, devices and sign-in.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get serverPageAccount;

  /// Hint in the search box above a server's notebooks.
  ///
  /// In en, this message translates to:
  /// **'Search notebooks'**
  String get serverSearchNotebooks;

  /// Said under the search box when no notebook on the server matches.
  ///
  /// In en, this message translates to:
  /// **'No notebooks match.'**
  String get serverSearchNone;

  /// Button in the server window opening the menu to start or join a notebook.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get serverAddMenu;

  /// One line under the Advanced page title in the server window.
  ///
  /// In en, this message translates to:
  /// **'Settings most servers never change.'**
  String get serverAdvancedLead;

  /// Name of the setting for how many devices one person may sign in on a server.
  ///
  /// In en, this message translates to:
  /// **'Devices each person may use'**
  String get serverDevicesMaxTitle;

  /// Title of the window and menu item that makes a team on a server.
  ///
  /// In en, this message translates to:
  /// **'New team'**
  String get serverNewTeam;

  /// Hint in the box for a new team's name.
  ///
  /// In en, this message translates to:
  /// **'Team name'**
  String get serverTeamNameHint;

  /// Note after a team was made.
  ///
  /// In en, this message translates to:
  /// **'Made “{name}”'**
  String serverTeamMade(String name);

  /// Line under a team's join code.
  ///
  /// In en, this message translates to:
  /// **'People use it to ask to join'**
  String get serverTeamJoinCodeHint;

  /// Menu item and window title that make a collection (a named group of notebooks and teams) on a server.
  ///
  /// In en, this message translates to:
  /// **'New collection'**
  String get serverNewCollection;

  /// Hint in the box for a collection's name.
  ///
  /// In en, this message translates to:
  /// **'Collection name'**
  String get serverCollectionNameHint;

  /// Title of the window that chooses a collection for a notebook or team, and its menu item.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get serverMoveTo;

  /// Choice in Move to: take it out of any collection.
  ///
  /// In en, this message translates to:
  /// **'No collection'**
  String get serverNoCollection;

  /// Menu item that deletes a collection; what is inside moves up and nothing is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete collection'**
  String get serverCollectionDelete;

  /// Label of the choice of who may find a notebook that is open to be found, in Share.
  ///
  /// In en, this message translates to:
  /// **'Found by'**
  String get shareFoundBy;

  /// Choice meaning everyone the server allows to see it, in Share.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get shareFoundByAll;

  /// Server window: this notebook is already on this device.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get serverOnThisDevice;

  /// Server window button: bring a server notebook onto this device.
  ///
  /// In en, this message translates to:
  /// **'Add to this device'**
  String get serverAddToDevice;

  /// Server window button: join a discoverable notebook that lets anyone on the server in at once.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get serverJoinNow;

  /// Server window, owner of a Personal server: switch letting people they share with add their own notebooks.
  ///
  /// In en, this message translates to:
  /// **'Let others add their own notebooks'**
  String get serverOthersMayAdd;

  /// Caption under the switch that lets others add their own notebooks.
  ///
  /// In en, this message translates to:
  /// **'People you share a notebook with can keep their own notebooks here too.'**
  String get serverOthersMayAddHint;

  /// Toast after a server notebook was added to this device.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is on this device now'**
  String serverAddedToDevice(String title);

  /// Share dialog: heading over whether the notebook is private or discoverable on the server.
  ///
  /// In en, this message translates to:
  /// **'Who can find it'**
  String get shareFindHeading;

  /// Share dialog: the notebook is private (only people with a code can join).
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get sharePrivate;

  /// Share dialog: what Private means.
  ///
  /// In en, this message translates to:
  /// **'Only people with a code can join'**
  String get sharePrivateHint;

  /// Share dialog: the notebook is listed to everyone already on the server.
  ///
  /// In en, this message translates to:
  /// **'Discoverable'**
  String get shareDiscoverable;

  /// Share dialog: what Discoverable means.
  ///
  /// In en, this message translates to:
  /// **'Everyone on this server can see it and join'**
  String get shareDiscoverableHint;

  /// Set up a server, run again for a Cloudflare server already set up: its title.
  ///
  /// In en, this message translates to:
  /// **'Your server is updated'**
  String get serverSetupUpdatedTitle;

  /// Set up a server run again: the server now runs the version built into the app, and nothing on it was lost.
  ///
  /// In en, this message translates to:
  /// **'It now runs version {version}. Its notebooks, people and sign-ins stay as they were.'**
  String serverSetupUpdatedBody(String version);

  /// Set up a server run again, on a device that has not joined that server.
  ///
  /// In en, this message translates to:
  /// **'To use it on this device, join it with a code.'**
  String get serverSetupUpdatedJoin;

  /// Confirm body: remove a server notebook from this device.
  ///
  /// In en, this message translates to:
  /// **'It stays on “{server}” and on your other devices. Add it here again from Servers.'**
  String nbdRemoveServerBody(String server);

  /// Toast: a server notebook was not removed because changes have not reached the server.
  ///
  /// In en, this message translates to:
  /// **'Your latest changes aren’t on “{server}” yet, so the notebook wasn’t removed. Try again when you’re online.'**
  String nbdRefuseUnsentServer(String server);

  /// A person's role on a School or Business server: administrator.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get serverRoleAdmin;

  /// A person's role on a Business server: owner of teams (staff).
  ///
  /// In en, this message translates to:
  /// **'Team lead'**
  String get serverRoleLead;

  /// A person's role on a Business server: member.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get serverRoleMember;

  /// On a Personal server: the person whose server it is.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get serverRoleOwner;

  /// On a Personal server: someone the owner shared a notebook with.
  ///
  /// In en, this message translates to:
  /// **'Shared with you'**
  String get serverRoleGuest;

  /// Server window: heading over this person's devices on the server.
  ///
  /// In en, this message translates to:
  /// **'Your devices'**
  String get serverYourDevices;

  /// Server window, a device row: it is the device in use.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get serverThisDevice;

  /// Server window, a device row: when it last connected.
  ///
  /// In en, this message translates to:
  /// **'Last used {date}'**
  String serverLastSeen(String date);

  /// Server window: sign one of your devices out of this server.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get serverSignOut;

  /// Confirm body: what signing a device out does.
  ///
  /// In en, this message translates to:
  /// **'It stops syncing with this server until it joins again with a code. Nothing on the server is deleted.'**
  String get serverSignOutBody;

  /// Server window: how many of the devices one person may use are in use.
  ///
  /// In en, this message translates to:
  /// **'{used} of {max} devices in use'**
  String serverDevicesUsed(int used, int max);

  /// Server window, admin: choice of how many devices one person may use.
  ///
  /// In en, this message translates to:
  /// **'{count} per person'**
  String serverDevicesEach(int count);

  /// Tooltip on the devices-per-person choice.
  ///
  /// In en, this message translates to:
  /// **'How many devices each person can use. Lowering it signs nobody out.'**
  String get serverDevicesMaxTip;

  /// People, a request: someone asked to join as staff.
  ///
  /// In en, this message translates to:
  /// **'Asked to join as staff'**
  String get serverAskedStaff;

  /// People, a request: someone asked to join a class or team.
  ///
  /// In en, this message translates to:
  /// **'Asked to join a team'**
  String get serverAskedTeam;

  /// People: heading over the join code for staff.
  ///
  /// In en, this message translates to:
  /// **'Join code for staff'**
  String get serverStaffCode;

  /// People: what the staff join code does.
  ///
  /// In en, this message translates to:
  /// **'People who join with this code wait for you to let them in'**
  String get serverStaffCodeHint;

  /// People: there is no staff join code yet.
  ///
  /// In en, this message translates to:
  /// **'No code yet'**
  String get serverStaffNoCode;

  /// What Copy puts on the clipboard for the staff join code.
  ///
  /// In en, this message translates to:
  /// **'Join my Openote server as staff: open Openote, choose Add notebook, then Join with a code or link, and type {address} and {code}.'**
  String serverStaffCopyText(String address, String code);

  /// Confirm: make someone an admin of the server.
  ///
  /// In en, this message translates to:
  /// **'Make {name} an admin?'**
  String serverMakeAdminTitle(String name);

  /// Confirm body: what an admin can do.
  ///
  /// In en, this message translates to:
  /// **'Admins can let people in, change their roles, and change and update the whole server.'**
  String get serverMakeAdminBody;

  /// Confirm: someone stops being an admin.
  ///
  /// In en, this message translates to:
  /// **'Make {name} no longer an admin?'**
  String serverUnmakeAdminTitle(String name);

  /// Confirm body: what someone loses when they stop being an admin.
  ///
  /// In en, this message translates to:
  /// **'They can no longer let people in or change the server. Their notebooks stay theirs.'**
  String get serverUnmakeAdminBody;

  /// Confirm button: change someone's role.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get serverChangeRole;

  /// People: stop someone from signing in or syncing, without deleting anything.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get serverSuspend;

  /// People: let a suspended person sign in and sync again.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get serverResume;

  /// People: this person is suspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get serverSuspended;

  /// Confirm: suspend someone.
  ///
  /// In en, this message translates to:
  /// **'Suspend {name}?'**
  String serverSuspendTitle(String name);

  /// Confirm body: what suspending does.
  ///
  /// In en, this message translates to:
  /// **'They can’t sign in or sync until you resume them. Nothing of theirs is deleted.'**
  String get serverSuspendBody;

  /// Notebook details, a server notebook: this person owns it (instead of "Can edit").
  ///
  /// In en, this message translates to:
  /// **'You own it'**
  String get serverYouOwn;

  /// Notebook details, a server notebook this person manages but does not own, such as a teacher's class notebook.
  ///
  /// In en, this message translates to:
  /// **'You manage it'**
  String get serverYouManage;

  /// Share, under Discoverable: what people who find the notebook and join it can do, chosen beside it (Can view or Can edit).
  ///
  /// In en, this message translates to:
  /// **'People who find it'**
  String get shareFindersCan;

  /// Share, under Let people in without asking when it is on.
  ///
  /// In en, this message translates to:
  /// **'Anyone with a code, or who finds it, gets in'**
  String get shareOpenAll;

  /// Tooltip on Let people in without asking in Share.
  ///
  /// In en, this message translates to:
  /// **'Turning this on or off changes the codes too'**
  String get shareOpenTip;

  /// Server updates, Cloudflare server: runs Set up a server once more with the same account.
  ///
  /// In en, this message translates to:
  /// **'Set up again'**
  String get serverSetUpAgain;

  /// Tooltip on Set up again in Server updates.
  ///
  /// In en, this message translates to:
  /// **'Puts this app’s server in place with the same Cloudflare account. Notebooks and people stay.'**
  String get serverSetUpAgainTip;

  /// Set up a server on Cloudflare, run again: the server there is newer than the one this app carries, so nothing was changed.
  ///
  /// In en, this message translates to:
  /// **'This server already runs a newer version than this app carries, so nothing was changed. Update Openote, then try again.'**
  String get cfErrNewer;

  /// Join: button that signs in with a Google account.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get serverSignInGoogle;

  /// Join: button that signs in with a Microsoft account.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Microsoft'**
  String get serverSignInMicrosoft;

  /// Join: title while the person finishes signing in in the browser.
  ///
  /// In en, this message translates to:
  /// **'Signing in'**
  String get serverSignInTitle;

  /// Join and link: what to do while the browser is open.
  ///
  /// In en, this message translates to:
  /// **'Finish signing in in your browser. Then come back to Openote.'**
  String get serverSignInBody;

  /// Join and link: opens the sign-in page in the browser again.
  ///
  /// In en, this message translates to:
  /// **'Open the browser again'**
  String get serverSignInAgain;

  /// Join: line above the sign-in button, for a server that offers it.
  ///
  /// In en, this message translates to:
  /// **'This server also lets you sign in with an account.'**
  String get serverSignInOffered;

  /// Join: the server asks new people to sign in with Google or Microsoft first.
  ///
  /// In en, this message translates to:
  /// **'This server asks you to sign in with Google or Microsoft first.'**
  String get serverErrSignInRequired;

  /// Sign-in failed: the account is not from an email domain the server accepts.
  ///
  /// In en, this message translates to:
  /// **'That account is not one this server accepts.'**
  String get serverSignInWrongDomain;

  /// Sign-in failed: the server does not know the account.
  ///
  /// In en, this message translates to:
  /// **'This server does not know that account. Ask an admin to let you in.'**
  String get serverSignInNoAccount;

  /// Sign-in failed: the provider has not verified the email address.
  ///
  /// In en, this message translates to:
  /// **'That account’s email address has not been verified.'**
  String get serverSignInNotVerified;

  /// Link failed: the account already belongs to someone else on this server.
  ///
  /// In en, this message translates to:
  /// **'That account is already linked to someone else here.'**
  String get serverSignInTaken;

  /// Sign-in ended: it was cancelled in the browser.
  ///
  /// In en, this message translates to:
  /// **'Signing in was cancelled.'**
  String get serverSignInCancelled;

  /// Sign-in ended: it took too long.
  ///
  /// In en, this message translates to:
  /// **'Signing in took too long. Try again.'**
  String get serverSignInExpired;

  /// Sign-in failed: Google or Microsoft did not answer as expected.
  ///
  /// In en, this message translates to:
  /// **'Google or Microsoft did not answer properly. Try again.'**
  String get serverSignInProviderError;

  /// Server window: opens the sign-in settings and the person’s own linked account.
  ///
  /// In en, this message translates to:
  /// **'Account sign-in'**
  String get serverSignInButton;

  /// Tooltip for the Account sign-in button.
  ///
  /// In en, this message translates to:
  /// **'Sign in on new devices with Google or Microsoft'**
  String get serverSignInButtonTip;

  /// Account sign-in window title.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google or Microsoft'**
  String get serverSignInSettingsTitle;

  /// Account sign-in window: what it does.
  ///
  /// In en, this message translates to:
  /// **'On a new device, people sign in with their account instead of typing a code. Each device still has its own key.'**
  String get serverSignInSettingsBody;

  /// Account sign-in window: not turned on, for someone who is not an admin.
  ///
  /// In en, this message translates to:
  /// **'Not set up. An admin can turn it on.'**
  String get serverSignInNotSetUp;

  /// Account sign-in window: heading for the person’s own linked account.
  ///
  /// In en, this message translates to:
  /// **'Your account'**
  String get serverSignInMine;

  /// Account sign-in window: the account linked to this person.
  ///
  /// In en, this message translates to:
  /// **'Linked: {email}'**
  String serverSignInLinked(String email);

  /// Account sign-in window: nothing linked yet.
  ///
  /// In en, this message translates to:
  /// **'Not linked yet. Link it to sign in on other devices with it.'**
  String get serverSignInNotLinked;

  /// Account sign-in window: button that links the person’s Google or Microsoft account.
  ///
  /// In en, this message translates to:
  /// **'Link my account'**
  String get serverSignInLink;

  /// Account sign-in window: button that removes the linked account.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get serverSignInUnlink;

  /// Account sign-in window: the Microsoft tenant field.
  ///
  /// In en, this message translates to:
  /// **'Microsoft directory'**
  String get serverSignInTenant;

  /// Account sign-in window: help for the Microsoft directory field.
  ///
  /// In en, this message translates to:
  /// **'The directory ID or domain of your organisation'**
  String get serverSignInTenantHelp;

  /// Account sign-in window: the client ID field.
  ///
  /// In en, this message translates to:
  /// **'Client ID'**
  String get serverSignInClientId;

  /// Account sign-in window: the client secret field.
  ///
  /// In en, this message translates to:
  /// **'Client secret'**
  String get serverSignInSecret;

  /// Account sign-in window: help under the client secret when one is already saved.
  ///
  /// In en, this message translates to:
  /// **'Saved. Leave empty to keep it.'**
  String get serverSignInSecretSaved;

  /// Account sign-in window: the allowed email domains field.
  ///
  /// In en, this message translates to:
  /// **'Email domains that may sign in'**
  String get serverSignInDomains;

  /// Account sign-in window: help for the domains field.
  ///
  /// In en, this message translates to:
  /// **'Separate with commas, for example example.org. Anyone with one of these can sign in and gets an account.'**
  String get serverSignInDomainsHelp;

  /// Account sign-in window: switch that makes sign-in the only way in for new people.
  ///
  /// In en, this message translates to:
  /// **'New people must sign in this way'**
  String get serverSignInRequire;

  /// Account sign-in window: help under the require switch.
  ///
  /// In en, this message translates to:
  /// **'A code alone no longer lets a new person in.'**
  String get serverSignInRequireHint;

  /// Account sign-in window: the address to register with Google or Microsoft.
  ///
  /// In en, this message translates to:
  /// **'Register this address with Google or Microsoft'**
  String get serverSignInRedirect;

  /// Account sign-in window: saves the settings.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get serverSignInSave;

  /// Account sign-in window: turns sign-in off for the server.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get serverSignInTurnOff;

  /// Account sign-in window: confirms turning sign-in off.
  ///
  /// In en, this message translates to:
  /// **'People will no longer be able to sign in on new devices with Google or Microsoft. Accounts already linked stay linked.'**
  String get serverSignInTurnOffBody;

  /// Asked before an organisation's own sign-in is turned off: who stays signed in, and how people get in on a new device
  ///
  /// In en, this message translates to:
  /// **'Everyone stays signed in on the devices they use now. On a new device they need a code from an admin.'**
  String get serverSignInCustomOffBody;

  /// A one-line hint shown after the person takes back an automatic capital letter. Says what Openote just did; the button turns it off.
  ///
  /// In en, this message translates to:
  /// **'Openote adds capitals at the start of sentences.'**
  String get hintCapitalsText;

  /// The button on a hint: turns off the thing the hint is about.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get hintTurnOff;

  /// Server window, admin of a Personal server: label of the choice for how much space each person shared with may use.
  ///
  /// In en, this message translates to:
  /// **'Space for each person'**
  String get serverShareSpace;

  /// Tooltip on the space-per-person choice.
  ///
  /// In en, this message translates to:
  /// **'How much space each person you share with can use. Lowering it deletes nothing.'**
  String get serverShareSpaceTip;

  /// One option of the space-per-person choice, in gigabytes.
  ///
  /// In en, this message translates to:
  /// **'{gb} GB'**
  String serverSpaceEach(int gb);

  /// Shown when a newly added admin presses a big action: it became a request.
  ///
  /// In en, this message translates to:
  /// **'This waits for an established admin to agree. They have been asked.'**
  String get serverErrNeedsApproval;

  /// Heading of the list of big actions a new admin asked for.
  ///
  /// In en, this message translates to:
  /// **'Big changes waiting'**
  String get serverApprovalsHeading;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Delete a notebook'**
  String get serverApprovalNotebookDelete;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Archive a team'**
  String get serverApprovalSpaceArchive;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get serverApprovalBackupRestore;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Change the backup key'**
  String get serverApprovalBackupKey;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of the whole server'**
  String get serverApprovalServerExport;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Update the server'**
  String get serverApprovalServerUpdate;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Change automatic updates'**
  String get serverApprovalUpdatesSettings;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Change who can sign in with Google or Microsoft'**
  String get serverApprovalSigninConfig;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Turn off Google or Microsoft sign-in'**
  String get serverApprovalSigninOff;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Lower a limit'**
  String get serverApprovalLimits;

  /// A big action the app has no name for.
  ///
  /// In en, this message translates to:
  /// **'A big change'**
  String get serverApprovalOther;

  /// Button: agrees, and ends the asking for that admin.
  ///
  /// In en, this message translates to:
  /// **'Agree and trust'**
  String get serverApprovalAgreeTrust;

  /// Tooltip of Agree and trust.
  ///
  /// In en, this message translates to:
  /// **'Agree, and stop asking about {name} from now on'**
  String serverApprovalAgreeTrustTip(String name);

  /// Line under a new admin in People.
  ///
  /// In en, this message translates to:
  /// **'New admin until {date}. Big changes wait for another admin.'**
  String serverNewAdminUntil(String date);

  /// Button in People: a new admin no longer needs to ask.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get serverTrust;

  /// Tooltip of Trust.
  ///
  /// In en, this message translates to:
  /// **'Stops the asking for this admin'**
  String get serverTrustTip;

  /// Button in the server window: opens the admin log.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get serverActivityButton;

  /// Title of the admin log window.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get serverActivityTitle;

  /// Shown when the audit log checks out.
  ///
  /// In en, this message translates to:
  /// **'The log is complete. Checked up to entry {n}.'**
  String serverActivityIntact(String n);

  /// Shown when the audit log was cut or rolled back.
  ///
  /// In en, this message translates to:
  /// **'The log is shorter or different from when this device last saw it. Tell the other admins.'**
  String get serverActivityCut;

  /// Shown when an audit log entry does not match its hash.
  ///
  /// In en, this message translates to:
  /// **'An entry in the log was changed. Tell the other admins.'**
  String get serverActivityChanged;

  /// Shown when the audit log head signature is wrong.
  ///
  /// In en, this message translates to:
  /// **'The log is not signed by this server’s own key. Tell the other admins.'**
  String get serverActivitySignature;

  /// Button: saves the whole audit log to a file.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of the log'**
  String get serverActivitySave;

  /// Toast after saving the log.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get serverActivitySaved;

  /// Empty activity list.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet.'**
  String get serverActivityEmpty;

  /// Shown while the audit log is checked.
  ///
  /// In en, this message translates to:
  /// **'Checking the log'**
  String get serverActivityChecking;

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} created the notebook {name}'**
  String serverActNotebookCreate(String who, String name);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} deleted the notebook {name}'**
  String serverActNotebookDelete(String who, String name);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} changed someone’s role'**
  String serverActRole(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} suspended someone'**
  String serverActSuspend(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} let someone back in'**
  String serverActResume(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} let someone in'**
  String serverActJoin(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} made a code'**
  String serverActCode(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} signed a device out'**
  String serverActDevice(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} updated the server'**
  String serverActUpdate(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} backed up the server'**
  String serverActBackup(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} restored a backup'**
  String serverActRestore(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} changed the backup key'**
  String serverActBackupKey(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} saved a copy of the whole server'**
  String serverActExport(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} changed Google or Microsoft sign-in'**
  String serverActSignin(String who);

  /// An activity line: a new admin asked for a big action.
  ///
  /// In en, this message translates to:
  /// **'{who} asked: {what}'**
  String serverActRequest(String who, String what);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} agreed to a request'**
  String serverActAgreed(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} declined a request'**
  String serverActDeclined(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} trusted an admin'**
  String serverActTrust(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} changed a setting'**
  String serverActSettings(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} signed everyone out'**
  String serverActSignedOutAll(String who);

  /// An activity line for anything without its own words.
  ///
  /// In en, this message translates to:
  /// **'{who} changed something on this server'**
  String serverActOther(String who);

  /// Who, when nobody did it (the server itself).
  ///
  /// In en, this message translates to:
  /// **'The server'**
  String get serverActServer;

  /// Error: the account already has a Worker with the name Openote uses, and it isn't an Openote server.
  ///
  /// In en, this message translates to:
  /// **'This account already has something called “{name}” that isn’t an Openote server. Openote won’t change it. Choose another name.'**
  String cfErrTaken(String name);

  /// Error under the address name field: characters a Cloudflare name can't have.
  ///
  /// In en, this message translates to:
  /// **'Use letters, numbers and hyphens only. It can’t start or end with a hyphen.'**
  String get cfErrNameBad;

  /// Under the address name field: the full web address that results.
  ///
  /// In en, this message translates to:
  /// **'Its address will be {address}'**
  String cfAddressIs(String address);

  /// Quiet button: go back and paste another API token for the new server.
  ///
  /// In en, this message translates to:
  /// **'Use a different token'**
  String get cfDifferentToken;

  /// Move to my server: shown above the list when this person has more than one Personal server.
  ///
  /// In en, this message translates to:
  /// **'Choose which server to put it on.'**
  String get serverMoveChoose;

  /// Button on the Cloudflare step: signs in to Cloudflare in the browser instead of pasting a token.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Cloudflare'**
  String get cfSignIn;

  /// Line above the Cloudflare sign-in button: what it does and that nothing is kept.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Cloudflare in your browser. Openote sets the server up. It stays signed in on this device to update the server later. You can sign out any time.'**
  String get cfSignInBody;

  /// Cloudflare's own words when it refuses a sign-in, shown under the error.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare said: {said}'**
  String cfSignInSaid(String said);

  /// Button on the page the browser ends on after signing in: brings the Openote window forward.
  ///
  /// In en, this message translates to:
  /// **'Open Openote'**
  String get signInPageOpen;

  /// Under the address box: the name typed is already used in the Cloudflare account; suggestion is a free one to try.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is already used in this account. Nothing was changed. Try {suggestion}.'**
  String addrNameTakenTry(String name, String suggestion);

  /// Under the address box: the address and its nearby variants are all used in the account.
  ///
  /// In en, this message translates to:
  /// **'Every nearby address is already used in this account. Try a different name.'**
  String get addrTakenNoneFree;

  /// Updating a server from its page: the signed-in Cloudflare account has no server at its address.
  ///
  /// In en, this message translates to:
  /// **'That server isn’t in this Cloudflare account. Sign in to the account it was set up in.'**
  String get cfErrNotFoundHere;

  /// Error after signing in to Cloudflare: the sign-in lacks a permission the setup needs.
  ///
  /// In en, this message translates to:
  /// **'Your Cloudflare sign-in doesn’t include a permission Openote needs. Sign out and sign in again. Nothing was changed.'**
  String get cfErrNoRightsSignIn;

  /// Error after signing in to Cloudflare: the sign-in is no longer valid.
  ///
  /// In en, this message translates to:
  /// **'Your Cloudflare sign-in ran out. Sign in again.'**
  String get cfErrSignInEnded;

  /// Setup progress line: the first check, when the person signed in.
  ///
  /// In en, this message translates to:
  /// **'Checked the sign-in and the account'**
  String get cfStepCheckSignIn;

  /// Server updates window: a Cloudflare server made by signing in holds no Cloudflare access, so it is updated from the app after signing in.
  ///
  /// In en, this message translates to:
  /// **'To update this server, sign in to Cloudflare. Nothing is kept on the server or on this device.'**
  String get serverUpdatesSignIn;

  /// Main button in the server updates window for a Cloudflare server: signs in and updates it.
  ///
  /// In en, this message translates to:
  /// **'Update with Cloudflare'**
  String get serverUpdateSignInButton;

  /// Said once on the Cloudflare step when a token saved by an earlier version was removed from this device.
  ///
  /// In en, this message translates to:
  /// **'Openote no longer keeps a Cloudflare token. The one saved on this device was removed. You can also delete it in Cloudflare under My Profile and API Tokens.'**
  String get cfTokenForgotten;

  /// Menu item on a notebook, section or page: opens the panel that sets its icon and colour.
  ///
  /// In en, this message translates to:
  /// **'Icon and colour'**
  String get navIconAndColour;

  /// Menu item on a page or notebook in the sidebar: puts a thin line above it.
  ///
  /// In en, this message translates to:
  /// **'Add divider'**
  String get navAddDivider;

  /// The thin line between pages or notebooks in the sidebar, while it is dragged and for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Divider'**
  String get navDivider;

  /// Menu item on a sidebar divider without a label: type a word to show on the line.
  ///
  /// In en, this message translates to:
  /// **'Add label'**
  String get navAddLabel;

  /// Settings switch: show icons beside the names in the sidebar.
  ///
  /// In en, this message translates to:
  /// **'Sidebar icons'**
  String get settingsSidebarIcons;

  /// Read aloud for the button that goes back to the icon the item had before one was picked.
  ///
  /// In en, this message translates to:
  /// **'Usual icon'**
  String get iconOwn;

  /// Read aloud for the plus button, and the hint in the field: use an emoji as the icon.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get iconEmoji;

  /// Read aloud for the button that takes a page's colour off.
  ///
  /// In en, this message translates to:
  /// **'No colour'**
  String get iconNoColour;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get iconBook;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get iconSchool;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Science'**
  String get iconScience;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Biology'**
  String get iconBiology;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Maths'**
  String get iconMaths;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Sum'**
  String get iconFunction;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get iconCode;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Globe'**
  String get iconGlobe;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Law'**
  String get iconLaw;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Art'**
  String get iconArt;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get iconMusic;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Film'**
  String get iconFilm;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get iconSport;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get iconFood;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get iconTravel;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get iconWork;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get iconHome;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get iconMoney;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Heart'**
  String get iconHeart;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Nature'**
  String get iconNature;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get iconIdea;

  /// Read aloud for an icon in the icon panel.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get iconStar;

  /// Caption under the Docker choice in Set up a server. Docker is a program's name and stays as it is.
  ///
  /// In en, this message translates to:
  /// **'On a device you own'**
  String get serverWhereDockerHint;

  /// Title of the step that waits for Docker. Docker is a program's name.
  ///
  /// In en, this message translates to:
  /// **'Docker'**
  String get dkTitle;

  /// Docker is not on this device: what to do. The screen watches for Docker and moves on by itself.
  ///
  /// In en, this message translates to:
  /// **'Docker runs the server. Install it and open it. This screen carries on by itself.'**
  String get dkMissing;

  /// Shown while Openote looks for Docker on this device.
  ///
  /// In en, this message translates to:
  /// **'Looking for Docker.'**
  String get dkLooking;

  /// Docker is installed but not running; Openote opens it.
  ///
  /// In en, this message translates to:
  /// **'Openote is opening Docker. The first start can take a minute.'**
  String get dkStarting;

  /// A line of the Docker step while it is still looking.
  ///
  /// In en, this message translates to:
  /// **'Looking for Docker'**
  String get dkLookingLine;

  /// A line of the Docker step once Docker is found.
  ///
  /// In en, this message translates to:
  /// **'Docker found'**
  String get dkFoundLine;

  /// A line of the Docker step: waiting for it to run.
  ///
  /// In en, this message translates to:
  /// **'Docker running'**
  String get dkRunningLine;

  /// Button: open Docker's download page.
  ///
  /// In en, this message translates to:
  /// **'Get Docker'**
  String get dkGet;

  /// Step heading: choose the server's web address.
  ///
  /// In en, this message translates to:
  /// **'Pick an address'**
  String get dkPickAddress;

  /// Field label: the first part of the server's web address, such as notes.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get dkAddressName;

  /// Field label: which of the person's web addresses in Cloudflare the server goes under.
  ///
  /// In en, this message translates to:
  /// **'Web address'**
  String get dkAddressZone;

  /// The Cloudflare account has no web address (zone) to put the server under.
  ///
  /// In en, this message translates to:
  /// **'This account has no web address yet. Add one to Cloudflare, then paste the token again.'**
  String get dkNoZones;

  /// A step of setting up on Docker.
  ///
  /// In en, this message translates to:
  /// **'Docker running'**
  String get dkStepDocker;

  /// A step of setting up on Docker.
  ///
  /// In en, this message translates to:
  /// **'Server downloaded'**
  String get dkStepDownload;

  /// A step of setting up on Docker.
  ///
  /// In en, this message translates to:
  /// **'Server started'**
  String get dkStepServer;

  /// A step of setting up on Docker: the web address is made in Cloudflare.
  ///
  /// In en, this message translates to:
  /// **'Address made'**
  String get dkStepTunnel;

  /// A step of setting up on Docker: the server answers from outside this network.
  ///
  /// In en, this message translates to:
  /// **'Tested from outside'**
  String get dkStepReady;

  /// Error while setting up on Docker.
  ///
  /// In en, this message translates to:
  /// **'Docker couldn’t download the server. Check this device is online.'**
  String get dkErrPull;

  /// Error: a container or web address of this name is not Openote's own, so it is left alone.
  ///
  /// In en, this message translates to:
  /// **'{name} is already used by something else. Nothing was changed.'**
  String dkErrTaken(String name);

  /// Error: the new server did not answer from outside in time.
  ///
  /// In en, this message translates to:
  /// **'The server didn’t answer from outside. Try again in a minute.'**
  String get dkErrNotReady;

  /// Error while setting up on Docker.
  ///
  /// In en, this message translates to:
  /// **'Openote couldn’t save the server on this device.'**
  String get dkErrFiles;

  /// Error: Docker is no longer running.
  ///
  /// In en, this message translates to:
  /// **'Docker stopped. Open it and try again.'**
  String get dkErrOff;

  /// Error while setting up on Docker.
  ///
  /// In en, this message translates to:
  /// **'Docker couldn’t start the server.'**
  String get dkErrRun;

  /// Button: go back and choose another web address.
  ///
  /// In en, this message translates to:
  /// **'Change address'**
  String get dkChangeAddress;

  /// Warning on the ready screen of a server running on this device.
  ///
  /// In en, this message translates to:
  /// **'Others can only reach it while this device is on.'**
  String get dkDeviceOn;

  /// Error: the Cloudflare token for a Docker server lacks the permissions to make a tunnel or web address.
  ///
  /// In en, this message translates to:
  /// **'Your Cloudflare sign-in can’t make the address. Sign out, then sign in again.'**
  String get dkErrNoRights;

  /// Name of a kind of diagram: shapes joined by arrows, step by step.
  ///
  /// In en, this message translates to:
  /// **'Flowchart'**
  String get insertFlowchart;

  /// Tooltip on the bar above a flowchart shape: choose which shape it is.
  ///
  /// In en, this message translates to:
  /// **'Shape'**
  String get flowShape;

  /// Name of a flowchart shape: the rounded one a chart starts or ends at.
  ///
  /// In en, this message translates to:
  /// **'Start or end'**
  String get flowStart;

  /// Name of a flowchart shape: the rectangle, one step.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get flowStep;

  /// Name of a flowchart shape: the diamond, a question with more than one way on.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get flowDecision;

  /// Name of a flowchart shape: the parallelogram, something put in or given out.
  ///
  /// In en, this message translates to:
  /// **'Input or output'**
  String get flowInput;

  /// Name of a flowchart shape: a sheet with a wavy bottom, a document.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get flowDocument;

  /// The flowchart shape for a database or file store.
  ///
  /// In en, this message translates to:
  /// **'Stored data'**
  String get flowData;

  /// The flowchart shape that stands for a whole other flowchart.
  ///
  /// In en, this message translates to:
  /// **'Another flowchart'**
  String get flowSub;

  /// A flowchart connector shape: carries on somewhere else on the page.
  ///
  /// In en, this message translates to:
  /// **'Jump'**
  String get flowJump;

  /// Tooltip: how an arrow's line runs (corners, straight, curve).
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get flowRoute;

  /// An arrow made of straight pieces that turn at right angles.
  ///
  /// In en, this message translates to:
  /// **'Corners'**
  String get flowRouteElbow;

  /// A choice of an arrow's path: one straight line.
  ///
  /// In en, this message translates to:
  /// **'Straight'**
  String get flowRouteStraight;

  /// A choice of an arrow's path: a smooth curve.
  ///
  /// In en, this message translates to:
  /// **'Curve'**
  String get flowRouteCurve;

  /// Tooltip on the bar above an arrow: which of its ends have an arrowhead.
  ///
  /// In en, this message translates to:
  /// **'Arrowheads'**
  String get flowHeads;

  /// A choice of arrowheads: only where the arrow arrives.
  ///
  /// In en, this message translates to:
  /// **'At the end'**
  String get flowHeadsEnd;

  /// A choice of arrowheads: one at each end.
  ///
  /// In en, this message translates to:
  /// **'Both ends'**
  String get flowHeadsBoth;

  /// A choice of arrowheads: a plain line.
  ///
  /// In en, this message translates to:
  /// **'No arrowheads'**
  String get flowHeadsNone;

  /// Tooltip on the bar above an arrow: solid or dashed.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get flowLine;

  /// A choice of line for an arrow: unbroken.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get flowLineSolid;

  /// A choice of line for an arrow: dashes.
  ///
  /// In en, this message translates to:
  /// **'Dashed'**
  String get flowLineDashed;

  /// Among the colours for a shape or arrow: the plain one.
  ///
  /// In en, this message translates to:
  /// **'No colour'**
  String get flowColourNone;

  /// Tooltip on the + beside a flowchart shape. {keys} is the shortcut.
  ///
  /// In en, this message translates to:
  /// **'Next shape ({keys})'**
  String flowAdd(String keys);

  /// Read out for a flowchart shape: which shape, then its words. Step: Boil water.
  ///
  /// In en, this message translates to:
  /// **'{shape}: {text}'**
  String a11yFlowShape(String shape, String text);

  /// Read out for an arrow in a flowchart: what it joins, each as read out itself.
  ///
  /// In en, this message translates to:
  /// **'Arrow from {from} to {to}'**
  String a11yFlowArrow(String from, String to);

  /// Read out for an arrow end that is on no shape: Arrow from Step to nothing.
  ///
  /// In en, this message translates to:
  /// **'nothing'**
  String get a11yFlowNothing;

  /// Keyboard shortcuts list: Ctrl with an arrow key adds a shape to a diagram on that side of the chosen one.
  ///
  /// In en, this message translates to:
  /// **'Add the next shape that way'**
  String get kmFlowNext;

  /// Written on the first arrow out of a Decision in a flowchart.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get flowYes;

  /// Written on the second arrow out of a Decision in a flowchart.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get flowNo;

  /// People: button that lifts the wrong-code block on joining.
  ///
  /// In en, this message translates to:
  /// **'Unblock joining'**
  String get serverUnblockJoin;

  /// Tooltip for the unblock joining button.
  ///
  /// In en, this message translates to:
  /// **'Lets people who typed a wrong code too many times try again'**
  String get serverUnblockJoinTip;

  /// Toast after joining is unblocked.
  ///
  /// In en, this message translates to:
  /// **'Joining unblocked'**
  String get serverUnblockedJoin;

  /// Button on the Servers list and title of its dialog: finishes a server that is running and waiting for its setup code.
  ///
  /// In en, this message translates to:
  /// **'Finish a server'**
  String get serverFinishTitle;

  /// Name of the text file the recovery code is saved in, without .txt. A file name: no : / or quotes.
  ///
  /// In en, this message translates to:
  /// **'Openote recovery code'**
  String get serverRecoveryFile;

  /// Join box: the check digit shows a digit is wrong.
  ///
  /// In en, this message translates to:
  /// **'There’s a typing mistake in this code. Check each digit.'**
  String get serverCodeMistyped;

  /// Joining: refused because too many wrong codes were tried.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes were tried. Joining with a code works again in {minutes, plural, one{1 minute} other{{minutes} minutes}}.'**
  String serverErrGuesses(int minutes);

  /// Card for admins: joining with a code was blocked.
  ///
  /// In en, this message translates to:
  /// **'Joining was blocked on {server}'**
  String serverBlockTitle(String server);

  /// Card for admins: wrong recovery codes were tried.
  ///
  /// In en, this message translates to:
  /// **'Someone tried to take over {server}'**
  String serverBlockRecoveryTitle(String server);

  /// Where the wrong codes came from; network is an internet address.
  ///
  /// In en, this message translates to:
  /// **'{tries} wrong join codes came from {network}.'**
  String serverBlockNetwork(int tries, String network);

  /// The wrong codes came from the network this admin is on; network is an internet address.
  ///
  /// In en, this message translates to:
  /// **'{tries} wrong join codes came from your own network, {network}.'**
  String serverBlockHere(int tries, String network);

  /// The whole server reached its limit.
  ///
  /// In en, this message translates to:
  /// **'{tries} wrong join codes came from several networks.'**
  String serverBlockAll(int tries);

  /// Wrong recovery codes.
  ///
  /// In en, this message translates to:
  /// **'{tries} wrong recovery codes came from {network}.'**
  String serverBlockRecovery(int tries, String network);

  /// The block still holds; when it began and when it ends.
  ///
  /// In en, this message translates to:
  /// **'Blocked {when}. Ends {time}'**
  String serverBlockUntil(String when, String time);

  /// The block has ended; when is a date and time.
  ///
  /// In en, this message translates to:
  /// **'Blocked {when}. Over now.'**
  String serverBlockOver(String when);

  /// Classes and notebooks whose code lets people in without approval.
  ///
  /// In en, this message translates to:
  /// **'These let people in without asking, so check who joined: {names}'**
  String serverBlockOpen(String names);

  /// No code lets anyone in without approval.
  ///
  /// In en, this message translates to:
  /// **'Nobody can join without being let in.'**
  String get serverBlockSafe;

  /// Activity: the server blocked joining.
  ///
  /// In en, this message translates to:
  /// **'Joining was blocked after too many wrong codes'**
  String get serverActBlocked;

  /// Activity: the server blocked recovery.
  ///
  /// In en, this message translates to:
  /// **'Recovery was blocked after too many wrong codes'**
  String get serverActBlockedRecovery;

  /// Activity.
  ///
  /// In en, this message translates to:
  /// **'{who} unblocked joining'**
  String serverActUnblocked(String who);

  /// Joining: this device is blocked because too many wrong codes were tried on it.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes were tried on this device. It can use a code again in {hours, plural, one{1 hour} other{{hours} hours}}.'**
  String serverErrGuessesDevice(int hours);

  /// Card for admins: one device was blocked.
  ///
  /// In en, this message translates to:
  /// **'A device was blocked on {server}'**
  String serverBlockDeviceTitle(String server);

  /// Card for admins: which signed-in device tried wrong codes.
  ///
  /// In en, this message translates to:
  /// **'{tries} wrong join codes came from {device} at {network}, signed in as {person}.'**
  String serverBlockDevice(
      int tries, String device, String network, String person);

  /// Card for admins: a device that is not signed in tried wrong codes.
  ///
  /// In en, this message translates to:
  /// **'{tries} wrong join codes came from one device at {network}. It is not signed in here.'**
  String serverBlockDeviceUnknown(int tries, String network);

  /// Button: lets one blocked device use codes again.
  ///
  /// In en, this message translates to:
  /// **'Unblock device'**
  String get serverUnblockDevice;

  /// Tooltip of Unblock device.
  ///
  /// In en, this message translates to:
  /// **'Lets this device use a code again'**
  String get serverUnblockDeviceTip;

  /// Toast after Unblock device.
  ///
  /// In en, this message translates to:
  /// **'Device unblocked'**
  String get serverUnblockedDevice;

  /// Activity: the server blocked one device.
  ///
  /// In en, this message translates to:
  /// **'A device was blocked after too many wrong codes'**
  String get serverActBlockedDevice;

  /// Activity.
  ///
  /// In en, this message translates to:
  /// **'{who} unblocked a device'**
  String serverActUnblockedDevice(String who);

  /// Activity.
  ///
  /// In en, this message translates to:
  /// **'{who} changed the email alerts'**
  String serverActMail(String who);

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Change the email alerts'**
  String get serverApprovalMailConfig;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Turn off the email alerts'**
  String get serverApprovalMailOff;

  /// Activity window: button and title of the window that sets up emails to the admins.
  ///
  /// In en, this message translates to:
  /// **'Email alerts'**
  String get serverMailButton;

  /// Tooltip of Email alerts.
  ///
  /// In en, this message translates to:
  /// **'Get an email when someone attacks this server'**
  String get serverMailTip;

  /// Email alerts window: what is sent and how.
  ///
  /// In en, this message translates to:
  /// **'The server emails you from your own mailbox when it blocks wrong codes, when the recovery code is used, and when someone becomes an admin.'**
  String get serverMailBody;

  /// Email alerts window: the address the emails are sent from.
  ///
  /// In en, this message translates to:
  /// **'Send from'**
  String get serverMailAddress;

  /// Email alerts window: the mail server field, as smtp.example.com:465.
  ///
  /// In en, this message translates to:
  /// **'Mail server'**
  String get serverMailServer;

  /// Email alerts window: the user name at the mail server.
  ///
  /// In en, this message translates to:
  /// **'User name'**
  String get serverMailUser;

  /// Email alerts window: the mailbox password field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get serverMailPassword;

  /// Email alerts window: under the password field, for Gmail, iCloud, Yahoo and Fastmail.
  ///
  /// In en, this message translates to:
  /// **'Use an app password from your email account'**
  String get serverMailPasswordHint;

  /// Email alerts window: under the password field when one is kept already.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep it'**
  String get serverMailPasswordKept;

  /// Email alerts window: the addresses that get the emails.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get serverMailTo;

  /// Toast: the test email was sent.
  ///
  /// In en, this message translates to:
  /// **'Test email sent to {to}'**
  String serverMailSent(String to);

  /// Email alerts window: when the last email was sent.
  ///
  /// In en, this message translates to:
  /// **'Last email: {when}'**
  String serverMailLast(String when);

  /// Email alerts window: the last email could not be sent.
  ///
  /// In en, this message translates to:
  /// **'The email on {when} could not be sent. It is tried again.'**
  String serverMailFailed(String when);

  /// Email alerts window: button that turns them off.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get serverMailOff;

  /// Email alerts window: the mail server refused the sign-in.
  ///
  /// In en, this message translates to:
  /// **'The mail server refused that password.'**
  String get serverMailErrRefused;

  /// Email alerts window: the mail server could not be reached.
  ///
  /// In en, this message translates to:
  /// **'The mail server could not be reached.'**
  String get serverMailErrReach;

  /// Email alerts window: the mail server offers no encryption.
  ///
  /// In en, this message translates to:
  /// **'That mail server has no secure connection, so the password was not sent.'**
  String get serverMailErrInsecure;

  /// Email alerts window: the mail server refused an address in Send to.
  ///
  /// In en, this message translates to:
  /// **'The mail server refused an address in Send to.'**
  String get serverMailErrTo;

  /// Email alerts window: the port typed after the mail server is not one mail is sent on.
  ///
  /// In en, this message translates to:
  /// **'Use port 465, 587 or 2525 for the mail server.'**
  String get serverMailErrPort;

  /// Email alerts window: this server is too old for email alerts.
  ///
  /// In en, this message translates to:
  /// **'Update the server first. This version cannot send emails.'**
  String get serverMailErrOld;

  /// Insert button, and the title of the window it opens: diagrams and charts of every kind.
  ///
  /// In en, this message translates to:
  /// **'Diagram'**
  String get insertDiagram;

  /// Hint in the search box of the Diagram window.
  ///
  /// In en, this message translates to:
  /// **'Search diagrams'**
  String get diagramSearch;

  /// Shown in the Diagram window when nothing matches the search.
  ///
  /// In en, this message translates to:
  /// **'No matching diagrams.'**
  String get diagramNoMatch;

  /// Heading in the Diagram window: diagrams made of shapes joined by arrows.
  ///
  /// In en, this message translates to:
  /// **'Shapes and arrows'**
  String get diagramGroupShapes;

  /// Heading in the Diagram window: diagrams used in computing.
  ///
  /// In en, this message translates to:
  /// **'Computing'**
  String get diagramGroupComputing;

  /// Heading in the Diagram window: diagrams used in science and maths.
  ///
  /// In en, this message translates to:
  /// **'Science and maths'**
  String get diagramGroupScience;

  /// Name of a kind of diagram: a topic in the middle with ideas round it.
  ///
  /// In en, this message translates to:
  /// **'Mind map'**
  String get diagramMindMap;

  /// Other words people may search for to find Mind map, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'brainstorm, ideas, spider diagram, topic'**
  String get diagramMindMapWords;

  /// Name of a kind of diagram: who reports to whom.
  ///
  /// In en, this message translates to:
  /// **'Org chart'**
  String get diagramOrgChart;

  /// Other words people may search for to find Org chart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'organisation, hierarchy, team, tree'**
  String get diagramOrgChartWords;

  /// Name of a kind of diagram: questions that branch into answers.
  ///
  /// In en, this message translates to:
  /// **'Decision tree'**
  String get diagramDecisionTree;

  /// Other words people may search for to find Decision tree, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'choices, options, probability, branches'**
  String get diagramDecisionTreeWords;

  /// Name of a kind of diagram: ideas joined by lines that say how they relate.
  ///
  /// In en, this message translates to:
  /// **'Concept map'**
  String get diagramConceptMap;

  /// Other words people may search for to find Concept map, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'ideas, relationships, links'**
  String get diagramConceptMapWords;

  /// Name of a kind of diagram: parents and children.
  ///
  /// In en, this message translates to:
  /// **'Family tree'**
  String get diagramFamilyTree;

  /// Other words people may search for to find Family tree, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'genealogy, ancestors, pedigree, parents'**
  String get diagramFamilyTreeWords;

  /// Name of a kind of diagram: steps in a ring that start again.
  ///
  /// In en, this message translates to:
  /// **'Cycle'**
  String get diagramCycle;

  /// Other words people may search for to find Cycle, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'circle, loop, ring, water cycle'**
  String get diagramCycleWords;

  /// Name of a kind of diagram: the tables of a database and how they join.
  ///
  /// In en, this message translates to:
  /// **'Database'**
  String get diagramDatabase;

  /// Other words people may search for to find Database, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'ER diagram, ERD, entity relationship, SQL, tables, schema'**
  String get diagramDatabaseWords;

  /// Name of a kind of diagram: the classes in a program (UML).
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get diagramClasses;

  /// Other words people may search for to find Classes, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'UML, class diagram, object, inheritance'**
  String get diagramClassesWords;

  /// Name of a kind of diagram: the states a thing can be in and what moves it between them.
  ///
  /// In en, this message translates to:
  /// **'States'**
  String get diagramState;

  /// Other words people may search for to find States, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'state machine, state diagram, UML, automaton'**
  String get diagramStateWords;

  /// Name of a kind of diagram: computers and what joins them.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get diagramNetwork;

  /// Other words people may search for to find Network, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'server, router, internet, topology'**
  String get diagramNetworkWords;

  /// Name of a kind of diagram: what eats what.
  ///
  /// In en, this message translates to:
  /// **'Food web'**
  String get diagramFoodWeb;

  /// Other words people may search for to find Food web, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'food chain, ecosystem, biology, animals'**
  String get diagramFoodWebWords;

  /// Other words people may search for to find Flowchart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'steps, algorithm, process, flow, program'**
  String get diagramFlowchartWords;

  /// Name of a shape in a diagram: an oval.
  ///
  /// In en, this message translates to:
  /// **'Oval'**
  String get flowEllipse;

  /// Name of a shape in a diagram: a box with a heading ruled off and a list under it, for a database table or a class.
  ///
  /// In en, this message translates to:
  /// **'List with a heading'**
  String get flowEntity;

  /// How an arrow ends: one thing on this side goes with many on the other, as in a database.
  ///
  /// In en, this message translates to:
  /// **'One to many'**
  String get flowHeadsMany;

  /// Button beside a diagram: line its shapes up neatly.
  ///
  /// In en, this message translates to:
  /// **'Tidy'**
  String get flowTidy;

  /// Button beside a diagram and item on its right-click menu: go through it one shape at a time.
  ///
  /// In en, this message translates to:
  /// **'Step through'**
  String get flowStepThrough;

  /// Tooltip on the button at the end of stepping through a diagram: go back to its first shape.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get flowWalkAgain;

  /// Heading in the Diagram window: charts drawn from numbers.
  ///
  /// In en, this message translates to:
  /// **'Charts'**
  String get diagramGroupCharts;

  /// Name of a kind of chart: bars.
  ///
  /// In en, this message translates to:
  /// **'Bar'**
  String get chartBar;

  /// Other words people may search for to find the Bar chart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'bar chart, column chart, bar graph, compare'**
  String get chartBarWords;

  /// Name of a kind of chart: a line.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get chartLine;

  /// Other words people may search for to find the Line chart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'line chart, line graph, trend, over time'**
  String get chartLineWords;

  /// Name of a kind of chart: slices of a circle.
  ///
  /// In en, this message translates to:
  /// **'Pie'**
  String get chartPie;

  /// Other words people may search for to find the Pie chart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'pie chart, share, percent, slices'**
  String get chartPieWords;

  /// Name of a kind of chart: dots at two values each.
  ///
  /// In en, this message translates to:
  /// **'Scatter'**
  String get chartScatter;

  /// Other words people may search for to find the Scatter chart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'scatter plot, dots, correlation, best fit, xy'**
  String get chartScatterWords;

  /// Name of a kind of chart: bars made of parts on top of each other.
  ///
  /// In en, this message translates to:
  /// **'Stacked'**
  String get chartStacked;

  /// Other words people may search for to find the Stacked chart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'stacked bar, parts, total'**
  String get chartStackedWords;

  /// Name of a kind of chart: a line with the space under it filled.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get chartArea;

  /// Other words people may search for to find the Area chart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'area chart, filled line, over time'**
  String get chartAreaWords;

  /// Name of a kind of chart: how many values fall in each range.
  ///
  /// In en, this message translates to:
  /// **'Histogram'**
  String get chartHistogram;

  /// Other words people may search for to find the Histogram, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'frequency, distribution, bins, statistics'**
  String get chartHistogramWords;

  /// Name of a kind of chart: the median and quarters of some numbers.
  ///
  /// In en, this message translates to:
  /// **'Box plot'**
  String get chartBox;

  /// Other words people may search for to find the Box plot, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'box and whisker, median, quartiles, outliers, statistics'**
  String get chartBoxWords;

  /// Name of a kind of chart: values round a web.
  ///
  /// In en, this message translates to:
  /// **'Radar'**
  String get chartRadar;

  /// Other words people may search for to find the Radar chart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'spider chart, web, skills, compare'**
  String get chartRadarWords;

  /// Name of a kind of chart: a grid shaded by how much.
  ///
  /// In en, this message translates to:
  /// **'Heat map'**
  String get chartHeatmap;

  /// Other words people may search for to find the Heat map, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'grid, matrix, intensity, shading'**
  String get chartHeatmapWords;

  /// Name of a kind of chart: tiles sized by how much.
  ///
  /// In en, this message translates to:
  /// **'Treemap'**
  String get chartTreemap;

  /// Other words people may search for to find the Treemap, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'tiles, blocks, share, budget'**
  String get chartTreemapWords;

  /// Name of a kind of chart: bands showing how much goes from one thing to another.
  ///
  /// In en, this message translates to:
  /// **'Flow'**
  String get chartSankey;

  /// Other words people may search for to find the Flow (Sankey) chart, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'sankey, energy, money, from and to'**
  String get chartSankeyWords;

  /// Name of a kind of chart: a triangle in layers.
  ///
  /// In en, this message translates to:
  /// **'Pyramid'**
  String get chartPyramid;

  /// Other words people may search for to find the Pyramid, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'triangle, levels, layers, ecology'**
  String get chartPyramidWords;

  /// Name of a kind of chart: layers that get narrower.
  ///
  /// In en, this message translates to:
  /// **'Funnel'**
  String get chartFunnel;

  /// Other words people may search for to find the Funnel, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'stages, conversion, sales, drop off'**
  String get chartFunnelWords;

  /// Name given to a column of numbers in a new chart, to be typed over. {n} is 1, 2, 3.
  ///
  /// In en, this message translates to:
  /// **'Series {n}'**
  String chartSeries(String n);

  /// Tooltip on the button beside a chart that changes which kind it is.
  ///
  /// In en, this message translates to:
  /// **'Kind of chart'**
  String get chartKind;

  /// Tooltip on the button beside a chart that opens its numbers to change them.
  ///
  /// In en, this message translates to:
  /// **'Numbers'**
  String get chartNumbers;

  /// Hint in the box for a chart's title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get chartTitle;

  /// Tooltip on the button beside a chart that follows a table on the page: go to that table.
  ///
  /// In en, this message translates to:
  /// **'Go to table'**
  String get chartGoToTable;

  /// Tooltip on the button beside a chart that follows a table: keep the chart as it is from now on, whatever happens to the table.
  ///
  /// In en, this message translates to:
  /// **'Separate from table'**
  String get chartUnlink;

  /// Shown in place of a chart that has no numbers to draw.
  ///
  /// In en, this message translates to:
  /// **'No numbers yet'**
  String get chartNothing;

  /// What a screen reader says for a chart. {kind} is its kind, such as Bar, and {data} its title or its names and numbers.
  ///
  /// In en, this message translates to:
  /// **'{kind} chart: {data}'**
  String a11yChart(String kind, String data);

  /// Name of a shape in a diagram that has no outline: only words.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get flowWords;

  /// Name of a shape in a diagram that goes round other shapes, with a name at its top. Moving it moves what is in it.
  ///
  /// In en, this message translates to:
  /// **'Frame'**
  String get flowFrame;

  /// Message when Diagram is chosen on a Mermaid diagram with a mistake in it.
  ///
  /// In en, this message translates to:
  /// **'Something in this Mermaid text cannot be read.'**
  String get diagramNotRead;

  /// A place the server can copy to.
  ///
  /// In en, this message translates to:
  /// **'Google Drive'**
  String get serverOffsiteKindGoogle;

  /// A place the server can copy to.
  ///
  /// In en, this message translates to:
  /// **'OneDrive'**
  String get serverOffsiteKindOneDrive;

  /// Under Google Drive and OneDrive.
  ///
  /// In en, this message translates to:
  /// **'The server reaches only the copies it puts there'**
  String get serverOffsiteDriveHint;

  /// Button: starts signing in to Google Drive or OneDrive.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get serverOffsiteSignIn;

  /// Button: the server is no longer signed in to Google Drive or OneDrive.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get serverOffsiteSignInAgain;

  /// Above a code to type at a web page. {site} is the page's address.
  ///
  /// In en, this message translates to:
  /// **'Enter this code at {site}, on any device.'**
  String serverOffsiteCodeHow(String site);

  /// Button: opens the web page where the code is typed.
  ///
  /// In en, this message translates to:
  /// **'Open page'**
  String get serverOffsiteOpenPage;

  /// While the person signs in at the web page.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the sign-in…'**
  String get serverOffsiteWaiting;

  /// The sign-in at the web page was refused or not finished.
  ///
  /// In en, this message translates to:
  /// **'The sign-in was not finished. Try again.'**
  String get serverOffsiteErrDeclined;

  /// The last copy did not fit in the Drive.
  ///
  /// In en, this message translates to:
  /// **'No room left there for a copy. Free some space, then copy again.'**
  String get serverOffsiteErrFull;

  /// The server's sign-in to the Drive has ended.
  ///
  /// In en, this message translates to:
  /// **'The server is no longer signed in there. Nothing is being copied.'**
  String get serverOffsiteErrSignIn;

  /// A copy is under way but the place did not answer just now.
  ///
  /// In en, this message translates to:
  /// **'The copy was interrupted. It carries on by itself.'**
  String get serverOffsiteTrying;

  /// The server is being put back to an earlier time.
  ///
  /// In en, this message translates to:
  /// **'Going back now. This can take a few minutes.'**
  String get serverRollbackRunning;

  /// Part of the warning before going back to an earlier time.
  ///
  /// In en, this message translates to:
  /// **'People and devices removed since then can get in again. Check them afterwards.'**
  String get serverRollbackBack;

  /// Activity log. {who} is an admin.
  ///
  /// In en, this message translates to:
  /// **'{who} put the server back to an earlier time'**
  String serverActRollback(String who);

  /// Activity log.
  ///
  /// In en, this message translates to:
  /// **'Going back to an earlier time did not work'**
  String get serverActRollbackFailed;

  /// An activity line: after going back to an earlier time or restoring a backup, what had been ended since stayed ended.
  ///
  /// In en, this message translates to:
  /// **'Access ended since that time was kept off'**
  String get serverActRollbackKept;

  /// Shown when going back to an earlier time is refused because no admin of that time could sign in.
  ///
  /// In en, this message translates to:
  /// **'Nobody who was an admin at that time can sign in now. Use the recovery code instead.'**
  String get serverErrNoAdminThen;

  /// Shown when a time or a copy is from before the last restore or going back and cannot be chosen.
  ///
  /// In en, this message translates to:
  /// **'That time is from before the last restore, so it can’t be used now. Undo the last going back first, or use the restore command on the server.'**
  String get serverErrPutAside;

  /// Activity log. {who} is an admin.
  ///
  /// In en, this message translates to:
  /// **'{who} changed where the server is copied to'**
  String serverActOffsite(String who);

  /// Activity log.
  ///
  /// In en, this message translates to:
  /// **'A copy to another place did not work'**
  String get serverActOffsiteFailed;

  /// A big action waiting for approval.
  ///
  /// In en, this message translates to:
  /// **'Stop copying to another place'**
  String get serverApprovalOffsiteOff;

  /// A choice of line for an arrow: a thick one.
  ///
  /// In en, this message translates to:
  /// **'Thick'**
  String get flowLineThick;

  /// A choice of line for an arrow: dots.
  ///
  /// In en, this message translates to:
  /// **'Dotted'**
  String get flowLineDotted;

  /// How an arrow ends: one thing on this side goes with one on the other, as in a database.
  ///
  /// In en, this message translates to:
  /// **'One to one'**
  String get flowHeadsOne;

  /// Keyboard shortcuts list: Shift with an arrow key. Left and right change the shape (or an arrow's line, or a chart's kind), up and down the colour.
  ///
  /// In en, this message translates to:
  /// **'Change its shape, line or colour'**
  String get kmFlowLook;

  /// Keyboard shortcuts list: an arrow key goes from one shape or arrow of a diagram to the next.
  ///
  /// In en, this message translates to:
  /// **'Go to the next shape or arrow'**
  String get kmFlowGo;

  /// Keyboard shortcuts list: Enter puts the cursor in the words of the chosen shape.
  ///
  /// In en, this message translates to:
  /// **'Go into its words'**
  String get kmFlowWords;

  /// Keyboard shortcuts list: Backspace in a new shape with nothing written in it.
  ///
  /// In en, this message translates to:
  /// **'Take away a new shape that is empty'**
  String get kmFlowBack;

  /// Keyboard shortcuts list: Ctrl+J, then the arrow keys pick a shape already there and Enter joins the two.
  ///
  /// In en, this message translates to:
  /// **'Join it to a shape already there'**
  String get kmFlowJoin;

  /// Item on a diagram's right-click menu: its shapes' words become flashcards to study.
  ///
  /// In en, this message translates to:
  /// **'Make flashcards'**
  String get flowMakeCards;

  /// Item on a diagram's right-click menu: its shapes are no longer flashcards. The diagram stays.
  ///
  /// In en, this message translates to:
  /// **'Remove flashcards'**
  String get flowNoCards;

  /// Heading in the Diagram window: diagrams of time and work.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get diagramGroupPlans;

  /// Heading in the Diagram window: diagrams for comparing things.
  ///
  /// In en, this message translates to:
  /// **'Comparing'**
  String get diagramGroupComparing;

  /// A diagram: steps in lanes, one lane for each person or team.
  ///
  /// In en, this message translates to:
  /// **'Process'**
  String get diagramProcess;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'swimlanes, lanes, who does what, business, BPMN'**
  String get diagramProcessWords;

  /// A diagram: events in order along a line.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get diagramTimeline;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'history, events, dates, order, years'**
  String get diagramTimelineWords;

  /// A chart: work laid out over time, a bar for each piece.
  ///
  /// In en, this message translates to:
  /// **'Gantt'**
  String get chartGantt;

  /// Other words somebody may search for this chart by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'project plan, schedule, tasks, deadlines'**
  String get chartGanttWords;

  /// A diagram: the order jobs must be done in, with the longest way through marked.
  ///
  /// In en, this message translates to:
  /// **'Critical path'**
  String get diagramCriticalPath;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'CPM, PERT, project network, dependencies, longest path'**
  String get diagramCriticalPathWords;

  /// A diagram: the steps somebody goes through and how good or bad each feels.
  ///
  /// In en, this message translates to:
  /// **'Journey'**
  String get diagramJourney;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'customer journey, user journey, experience, mood, feelings'**
  String get diagramJourneyWords;

  /// A diagram: circles that overlap where things are shared.
  ///
  /// In en, this message translates to:
  /// **'Venn'**
  String get diagramVenn;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'sets, overlap, circles, in common, union, intersection'**
  String get diagramVennWords;

  /// A diagram: four squares, by how much of each of two things something is.
  ///
  /// In en, this message translates to:
  /// **'Quadrant'**
  String get diagramQuadrant;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'matrix, urgent important, priorities, effort impact, two by two'**
  String get diagramQuadrantWords;

  /// A diagram: strengths, weaknesses, opportunities and threats. Use the name it is known by in the language.
  ///
  /// In en, this message translates to:
  /// **'SWOT'**
  String get diagramSwot;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'strengths, weaknesses, opportunities, threats, analysis'**
  String get diagramSwotWords;

  /// Heading of a box in a SWOT diagram.
  ///
  /// In en, this message translates to:
  /// **'Strengths'**
  String get swotStrengths;

  /// Heading of a box in a SWOT diagram.
  ///
  /// In en, this message translates to:
  /// **'Weaknesses'**
  String get swotWeaknesses;

  /// Heading of a box in a SWOT diagram.
  ///
  /// In en, this message translates to:
  /// **'Opportunities'**
  String get swotOpportunities;

  /// Heading of a box in a SWOT diagram.
  ///
  /// In en, this message translates to:
  /// **'Threats'**
  String get swotThreats;

  /// A diagram: a problem and its causes, like the bones of a fish.
  ///
  /// In en, this message translates to:
  /// **'Fishbone'**
  String get diagramFishbone;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'Ishikawa, cause and effect, root cause, problem'**
  String get diagramFishboneWords;

  /// A diagram: messages between people or programs, in order down the page.
  ///
  /// In en, this message translates to:
  /// **'Sequence'**
  String get diagramSequence;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'UML, messages, lifeline, protocol, calls'**
  String get diagramSequenceWords;

  /// A diagram: the parts of a computer system and who uses it.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get diagramSystem;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'architecture, C4, components, services, cloud'**
  String get diagramSystemWords;

  /// A diagram: AND, OR and NOT gates joined by wires.
  ///
  /// In en, this message translates to:
  /// **'Logic gates'**
  String get diagramLogicGates;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'AND, OR, NOT, digital, boolean, electronics'**
  String get diagramLogicGatesWords;

  /// A diagram: commits on branches that leave and come back.
  ///
  /// In en, this message translates to:
  /// **'Git'**
  String get diagramGit;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'branches, commits, merge, version control'**
  String get diagramGitWords;

  /// A diagram: an electric circuit.
  ///
  /// In en, this message translates to:
  /// **'Circuit'**
  String get diagramCircuit;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'electricity, resistor, battery, lamp, switch, physics'**
  String get diagramCircuitWords;

  /// A diagram: a thing and the forces on it.
  ///
  /// In en, this message translates to:
  /// **'Forces'**
  String get diagramForces;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'free body, physics, gravity, friction, vectors'**
  String get diagramForcesWords;

  /// A diagram: how light goes through a lens.
  ///
  /// In en, this message translates to:
  /// **'Rays'**
  String get diagramRays;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'light, lens, optics, focus, image, physics'**
  String get diagramRaysWords;

  /// A diagram: the levels electrons fall between.
  ///
  /// In en, this message translates to:
  /// **'Energy levels'**
  String get diagramEnergyLevels;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'electrons, atom, photon, emission, spectrum, chemistry'**
  String get diagramEnergyLevelsWords;

  /// A diagram: how a trait passes down a family.
  ///
  /// In en, this message translates to:
  /// **'Pedigree'**
  String get diagramPedigree;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'genetics, inheritance, trait, biology, generations'**
  String get diagramPedigreeWords;

  /// A diagram: a square of what two parents can pass on.
  ///
  /// In en, this message translates to:
  /// **'Punnett'**
  String get diagramPunnett;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'square, genetics, alleles, cross, dominant, recessive, biology'**
  String get diagramPunnettWords;

  /// A diagram: numbers in order along a line, with a part of it marked.
  ///
  /// In en, this message translates to:
  /// **'Number line'**
  String get diagramNumberLine;

  /// Other words somebody may search for this diagram by, with commas between.
  ///
  /// In en, this message translates to:
  /// **'maths, inequality, interval, integers'**
  String get diagramNumberLineWords;

  /// Button beside a flowchart and item on its right-click menu: go through it from its start, working out its sums as it goes.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get flowRun;

  /// Tooltip on a button while running a flowchart: carry on without stopping at each shape, until it ends or needs an answer.
  ///
  /// In en, this message translates to:
  /// **'Run to the end'**
  String get flowRunOn;

  /// Tooltip on a button beside the code of a flowchart: put that code on the page.
  ///
  /// In en, this message translates to:
  /// **'Add to page'**
  String get flowCodeToPage;

  /// Shown while running a flowchart: a step uses {name}, and no step before it gave {name} a value.
  ///
  /// In en, this message translates to:
  /// **'{name} has no value yet'**
  String flowNoValue(String name);

  /// Shown while running a flowchart: the sum in this step cannot be done.
  ///
  /// In en, this message translates to:
  /// **'This can’t be worked out'**
  String get flowCantWork;

  /// Shown while running a flowchart that may never end: it has done this many steps and stopped to let the person decide.
  ///
  /// In en, this message translates to:
  /// **'Still going after {count} steps'**
  String flowStillGoing(int count);

  /// Quiet button under a code field: fills it from a saved .txt file.
  ///
  /// In en, this message translates to:
  /// **'Open a saved file'**
  String get serverCodeOpenFile;

  /// Error: the file chosen holds no code.
  ///
  /// In en, this message translates to:
  /// **'There’s no code in that file.'**
  String get serverCodeFileNone;

  /// File name (without .txt) and first line of the saved backup key.
  ///
  /// In en, this message translates to:
  /// **'Openote backup key'**
  String get serverBackupKeyFile;

  /// The kind of device a join request came from: a web browser.
  ///
  /// In en, this message translates to:
  /// **'A browser'**
  String get deviceBrowser;

  /// Tooltip on the minus beside the pen size.
  ///
  /// In en, this message translates to:
  /// **'Thinner'**
  String get barPenThinner;

  /// Tooltip on the plus beside the pen size.
  ///
  /// In en, this message translates to:
  /// **'Thicker'**
  String get barPenThicker;

  /// Add device: shown when the server offers Google or Microsoft sign-in. {signIn} is the name of that button on the new device.
  ///
  /// In en, this message translates to:
  /// **'Or, once your account is linked, choose {signIn} there instead of typing the code.'**
  String addDeviceAccount(String signIn);

  /// History: edits made on another device of the same person.
  ///
  /// In en, this message translates to:
  /// **'Your other device'**
  String get deviceMineOther;

  /// Web viewer: heading of the card that asks to read a shared notebook. {what} is the notebook.
  ///
  /// In en, this message translates to:
  /// **'Ask to view “{what}”'**
  String viewerAskTitle(String what);

  /// Web viewer: label of the name field.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get viewerYourName;

  /// Web viewer: the button that sends the request. {owner} is who is asked.
  ///
  /// In en, this message translates to:
  /// **'Ask {owner}'**
  String viewerAsk(String owner);

  /// Web viewer: who is asked when the owner is not known.
  ///
  /// In en, this message translates to:
  /// **'the owner'**
  String get viewerAskOwner;

  /// Web viewer: heading while the request waits. {owner} is who decides.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {owner}'**
  String viewerWaitingTitle(String owner);

  /// Web viewer: what happens while waiting.
  ///
  /// In en, this message translates to:
  /// **'The owner has been told. This page opens the notebook by itself once you are let in.'**
  String get viewerWaitingBody;

  /// Web viewer: the request was declined.
  ///
  /// In en, this message translates to:
  /// **'You were not let in.'**
  String get viewerDeclined;

  /// Web viewer: this notebook is not open to browsers, or the link is no longer valid.
  ///
  /// In en, this message translates to:
  /// **'This link does not open on the web. Ask the owner, or open it in Openote.'**
  String get viewerClosed;

  /// Web viewer: the server could not be reached.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your connection and try again.'**
  String get viewerOffline;

  /// Web viewer: button to try again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get viewerTryAgain;

  /// Share dialog: the switch that also lets people read the notebook in a web browser.
  ///
  /// In en, this message translates to:
  /// **'Also open in a web browser'**
  String get shareWebTitle;

  /// Share dialog: what the web switch does when on.
  ///
  /// In en, this message translates to:
  /// **'People you let in can read it in a browser. They cannot change it.'**
  String get shareWebOn;

  /// Share dialog: what the web switch does when off.
  ///
  /// In en, this message translates to:
  /// **'Off. Only the Openote app opens it.'**
  String get shareWebOff;

  /// Web viewer: the tick that keeps this browser signed in for next time.
  ///
  /// In en, this message translates to:
  /// **'Remember this browser'**
  String get viewerRemember;

  /// Web viewer: why to leave it off sometimes.
  ///
  /// In en, this message translates to:
  /// **'Leave this off on a shared computer.'**
  String get viewerRememberHint;

  /// Web viewer: signed in, but no notebook is open to browsers for this person.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been opened to the web for you yet. Ask the owner.'**
  String get viewerNothing;

  /// Web viewer: heading when there is no link and the server offers account sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign in to read your notebooks'**
  String get viewerSignInTitle;

  /// Server window, admin: switch for people adding their own devices.
  ///
  /// In en, this message translates to:
  /// **'Let people add their own devices'**
  String get serverDevicesSelfAdd;

  /// Hint under that switch.
  ///
  /// In en, this message translates to:
  /// **'Off, only an admin can sign a person in on a new device.'**
  String get serverDevicesSelfAddHint;

  /// Setup, organisation: question above the two choices for how members work together.
  ///
  /// In en, this message translates to:
  /// **'How do members work together?'**
  String get serverTogetherTitle;

  /// Setup choice: members work apart.
  ///
  /// In en, this message translates to:
  /// **'Separately'**
  String get serverApart;

  /// Caption under Separately.
  ///
  /// In en, this message translates to:
  /// **'Members see their own work. Team leads see everyone’s'**
  String get serverApartHint;

  /// Setup choice: members see each other and share links.
  ///
  /// In en, this message translates to:
  /// **'Together'**
  String get serverTogether;

  /// Caption under Together.
  ///
  /// In en, this message translates to:
  /// **'Members see each other’s work and can share links'**
  String get serverTogetherHint;

  /// Under the address field: what a typed address may hold.
  ///
  /// In en, this message translates to:
  /// **'Use letters, numbers and hyphens, with a dot between parts. Up to four parts.'**
  String get addrErrBad;

  /// Warning under the address on a Docker server: an address with more than one part before the domain needs a paid Cloudflare certificate.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare’s free certificate covers one part before the domain, such as notes.example.com. More parts need a paid certificate from Cloudflare. Use one part, or set up that certificate first.'**
  String get addrDeepTunnel;

  /// Note under the address on Cloudflare: the saved token cannot see the account's domains, so only workers.dev is offered.
  ///
  /// In en, this message translates to:
  /// **'To use your own domain, make the token again with Open Cloudflare, so it can see your domains.'**
  String get addrNoDomains;

  /// Error: the address typed is already used by something in the Cloudflare account; address is a free one to try.
  ///
  /// In en, this message translates to:
  /// **'That address is already used by something in this account. Nothing was changed. Try {address}.'**
  String addrTakenTry(String address);

  /// Add device: what to do on the other device with the code below it.
  ///
  /// In en, this message translates to:
  /// **'On the new device, choose Add notebook, then Join with a code or link, and type this.'**
  String get addDeviceHow;

  /// Add device: warning under the code.
  ///
  /// In en, this message translates to:
  /// **'Only for a device of yours. Never read it out or send it to anyone.'**
  String get addDeviceOnlyYours;

  /// Add device: beside a small spinner, under the code.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the device'**
  String get addDeviceWaiting;

  /// Add device: the code no longer works.
  ///
  /// In en, this message translates to:
  /// **'That code has stopped working. It ran out, or was typed wrong three times.'**
  String get addDeviceGone;

  /// Add device: title once a device has typed the code.
  ///
  /// In en, this message translates to:
  /// **'Is this your device?'**
  String get addDeviceIsYours;

  /// Add device: what saying yes does. {server} is a server's name.
  ///
  /// In en, this message translates to:
  /// **'It will act as you on “{server}”.'**
  String addDeviceActs(String server);

  /// The same, when this person is an admin of the server.
  ///
  /// In en, this message translates to:
  /// **'It will act as you on “{server}”, admin included.'**
  String addDeviceActsAdmin(String server);

  /// Add device: a warning about being talked into it. Not mine is the button addDeviceNotMine.
  ///
  /// In en, this message translates to:
  /// **'Did someone ask you for the code? Choose Not mine.'**
  String get addDeviceAsked;

  /// Button: yes, that device is mine.
  ///
  /// In en, this message translates to:
  /// **'It’s mine'**
  String get addDeviceMine;

  /// Button: that device is not mine.
  ///
  /// In en, this message translates to:
  /// **'Not mine'**
  String get addDeviceNotMine;

  /// Add device: title once it is added.
  ///
  /// In en, this message translates to:
  /// **'“{device}” is yours'**
  String addDeviceDone(String device);

  /// Add device: under the title once it is added.
  ///
  /// In en, this message translates to:
  /// **'Your notebooks on “{server}” are on their way to it.'**
  String addDeviceDoneBody(String server);

  /// Heading over this person's other servers, each with an Add button.
  ///
  /// In en, this message translates to:
  /// **'Add it to your other servers'**
  String get addDeviceOthers;

  /// In place of the Add button once pressed: the device joins when Openote next runs there.
  ///
  /// In en, this message translates to:
  /// **'Joins when Openote is open there'**
  String get addDeviceOffered;

  /// Join with a code, on the new device: the person the code belongs to.
  ///
  /// In en, this message translates to:
  /// **'Are you {name}?'**
  String joinAreYou(String name);

  /// Under the other device's name.
  ///
  /// In en, this message translates to:
  /// **'{name}’s device'**
  String joinPersonsDevice(String name);

  /// Join with a code: what joining as this person means.
  ///
  /// In en, this message translates to:
  /// **'This device will act as {name} on “{server}”, with all of {name}’s notebooks there.'**
  String joinActsAs(String name, String server);

  /// Join with a code: for someone who typed another person's device code.
  ///
  /// In en, this message translates to:
  /// **'Want someone else’s notebook? Ask them to share it instead.'**
  String get joinSomeoneElses;

  /// Button: yes, I am this person.
  ///
  /// In en, this message translates to:
  /// **'I’m {name}'**
  String joinIAm(String name);

  /// Title while the other device is asked.
  ///
  /// In en, this message translates to:
  /// **'Waiting for “{device}”'**
  String joinWaitTitle(String device);

  /// What to do on the other device. It’s mine is the button addDeviceMine.
  ///
  /// In en, this message translates to:
  /// **'Choose It’s mine on “{device}”.'**
  String joinWaitBody(String device);

  /// The other device said no, or its code closed.
  ///
  /// In en, this message translates to:
  /// **'“{device}” didn’t say yes. Get a new code there and try again.'**
  String joinNotYours(String device);

  /// A device code's letters were wrong.
  ///
  /// In en, this message translates to:
  /// **'That code didn’t work. Check it on your other device and try again.'**
  String get serverErrWrongCode;

  /// This device is already on the server as another person.
  ///
  /// In en, this message translates to:
  /// **'This device is already on that server as someone else.'**
  String get serverErrSignedIn;

  /// The server's admin does not let people add their own devices.
  ///
  /// In en, this message translates to:
  /// **'Adding devices is off on this server. Ask an admin.'**
  String get serverErrDevicesOff;

  /// Under the code box at eight letters: a device code has nine, and an older code has a dash after the fourth.
  ///
  /// In en, this message translates to:
  /// **'One more to go. If your code looks like ABCD-EFGH, type the dash too.'**
  String get serverCodeShort;

  /// Under the Your devices row in Settings.
  ///
  /// In en, this message translates to:
  /// **'Add one, or remove one you no longer use'**
  String get yourDevicesHint;

  /// After a device's servers: which other device added it.
  ///
  /// In en, this message translates to:
  /// **'added by {device}'**
  String yourDevicesAddedBy(String device);

  /// Your devices, when this device is on no server.
  ///
  /// In en, this message translates to:
  /// **'Your devices share notebooks through a server. Set one up or join one, then add your other devices here.'**
  String get yourDevicesEmpty;

  /// Heading over servers the person's other devices are on.
  ///
  /// In en, this message translates to:
  /// **'Also on your other devices'**
  String get yourDevicesAlso;

  /// Under a server: the devices that are on it, by name.
  ///
  /// In en, this message translates to:
  /// **'On {devices}'**
  String yourDevicesOn(String devices);

  /// Under a server that was asked for. Allow is the button ownAllow.
  ///
  /// In en, this message translates to:
  /// **'Open Openote on {devices} and choose Allow'**
  String yourDevicesAllow(String devices);

  /// Under a server while this device joins it.
  ///
  /// In en, this message translates to:
  /// **'Joining'**
  String get yourDevicesJoining;

  /// Under a server: the other device chose Not now.
  ///
  /// In en, this message translates to:
  /// **'Your other device chose Not now'**
  String get yourDevicesRefused;

  /// Under a server the other device has left.
  ///
  /// In en, this message translates to:
  /// **'Your other device isn’t on it any more'**
  String get yourDevicesNotThere;

  /// Under a server whose admin turned adding devices off.
  ///
  /// In en, this message translates to:
  /// **'Adding devices is off there. Ask an admin'**
  String get yourDevicesOff;

  /// Under a server: this device was signed out of another server, so it must be added again first.
  ///
  /// In en, this message translates to:
  /// **'This device was signed out. Add it again with a code first'**
  String get yourDevicesSignedOut;

  /// Under a server: joining it did not work.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t join it'**
  String get yourDevicesFailed;

  /// Under a server that this device and the person's other device are on as two different people.
  ///
  /// In en, this message translates to:
  /// **'This device is on it as {name}, not as you on your other device'**
  String yourDevicesElse(String name);

  /// Menu item on one of the person's devices.
  ///
  /// In en, this message translates to:
  /// **'Remove device'**
  String get yourDevicesRemove;

  /// Menu item on a device: let it onto this server.
  ///
  /// In en, this message translates to:
  /// **'Add to “{server}”'**
  String yourDevicesAddTo(String server);

  /// Menu item on one of your devices: sign it out of one server and leave it on the others.
  ///
  /// In en, this message translates to:
  /// **'Sign out of “{server}”'**
  String yourDevicesSignOut(String server);

  /// Asks before signing one of your devices out of one server.
  ///
  /// In en, this message translates to:
  /// **'Sign “{device}” out of “{server}”?'**
  String yourDevicesSignOutTitle(String device, String server);

  /// Screen reader label of the menu button on a device.
  ///
  /// In en, this message translates to:
  /// **'More for “{device}”'**
  String yourDevicesMenu(String device);

  /// Question before removing a device.
  ///
  /// In en, this message translates to:
  /// **'Remove “{device}”?'**
  String yourDevicesRemoveTitle(String device);

  /// What removing a device does. {servers} is a list of server names.
  ///
  /// In en, this message translates to:
  /// **'It’s signed out of {servers}, and can’t join anything else as you.'**
  String yourDevicesRemoveBody(String servers);

  /// Removing a device does not clear it.
  ///
  /// In en, this message translates to:
  /// **'Notes already on it stay on it. If it was stolen, change the passwords you used on it.'**
  String get yourDevicesRemoveNotes;

  /// Check box: also remove a device that the removed one added.
  ///
  /// In en, this message translates to:
  /// **'Also remove “{device}”, which it added'**
  String yourDevicesRemoveAlso(String device);

  /// Title of the report after removing.
  ///
  /// In en, this message translates to:
  /// **'“{device}” is removed'**
  String yourDevicesRemoved(String device);

  /// Report: signed out of this server.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get yourDevicesOut;

  /// Report: this server could not be reached.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t be reached. Openote keeps trying'**
  String get yourDevicesAway;

  /// Report: this device is not on that server, so it cannot sign the other one out.
  ///
  /// In en, this message translates to:
  /// **'This device isn’t on it. Ask its admin to sign the other one out'**
  String get yourDevicesNotHere;

  /// Switch in a server's window.
  ///
  /// In en, this message translates to:
  /// **'Hide from my other devices'**
  String get yourDevicesHide;

  /// Under the switch.
  ///
  /// In en, this message translates to:
  /// **'On, they aren’t told that you’re on this server.'**
  String get yourDevicesHideHint;

  /// Card: another of the person's devices asks to join a server.
  ///
  /// In en, this message translates to:
  /// **'Let “{device}” join “{server}”?'**
  String ownAskTitle(String device, String server);

  /// Under it: who it joins as.
  ///
  /// In en, this message translates to:
  /// **'Your device. It joins as you, {name}.'**
  String ownAskBody(String name);

  /// Under it, when the person is at their device limit on that server.
  ///
  /// In en, this message translates to:
  /// **'You’re at your device limit there, so “{device}” will be signed out. Choose Allow again if that’s fine.'**
  String ownAskReplaces(String device);

  /// Under it, after Allow, when a server the device is on could not be reached. {servers} is one or more server names.
  ///
  /// In en, this message translates to:
  /// **'Openote has to check with {servers} first, and can’t reach it. Try again later.'**
  String ownAskAway(String servers);

  /// Button: let the person's own device join.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get ownAllow;

  /// Card: another device of the person's is on a server this one is not on.
  ///
  /// In en, this message translates to:
  /// **'{devices} is also on “{server}”'**
  String ownOfferTitle(String devices, String server);

  /// Under it.
  ///
  /// In en, this message translates to:
  /// **'Join it on this device too?'**
  String get ownOfferBody;

  /// Card: one of the person's devices added another.
  ///
  /// In en, this message translates to:
  /// **'“{device}” was added to your devices'**
  String ownAddedTitle(String device);

  /// Under it. Not mine is the button addDeviceNotMine.
  ///
  /// In en, this message translates to:
  /// **'If that wasn’t you, choose Not mine.'**
  String get ownAddedBody;

  /// Card: this device was added to another server.
  ///
  /// In en, this message translates to:
  /// **'This device joined “{server}”'**
  String ownJoinedTitle(String server);

  /// Screen reader text for two devices joined by a solid line.
  ///
  /// In en, this message translates to:
  /// **'“{a}” and “{b}” are both yours'**
  String deviceLineYours(String a, String b);

  /// Screen reader text for two devices joined by a dashed line.
  ///
  /// In en, this message translates to:
  /// **'“{a}” and “{b}”, not yet both yours'**
  String deviceLineAsking(String a, String b);

  /// Under a device's picture: it belongs to this person.
  ///
  /// In en, this message translates to:
  /// **'Your device'**
  String get yourDevice;

  /// The section of My work that handed-out pages are copied into
  ///
  /// In en, this message translates to:
  /// **'Handouts'**
  String get handoutSectionName;

  /// Hand-out: navMenuHandOut
  ///
  /// In en, this message translates to:
  /// **'Hand out'**
  String get navMenuHandOut;

  /// Hand-out: handoutTitle
  ///
  /// In en, this message translates to:
  /// **'Hand out this page'**
  String get handoutTitle;

  /// Hand-out: handoutWho
  ///
  /// In en, this message translates to:
  /// **'Who gets a copy'**
  String get handoutWho;

  /// Hand-out: handoutEveryone
  ///
  /// In en, this message translates to:
  /// **'Everyone in the team'**
  String get handoutEveryone;

  /// Hand-out: handoutChosen
  ///
  /// In en, this message translates to:
  /// **'Chosen members'**
  String get handoutChosen;

  /// Hand-out: handoutHandIn
  ///
  /// In en, this message translates to:
  /// **'Members can hand it in'**
  String get handoutHandIn;

  /// Hand-out: handoutLock
  ///
  /// In en, this message translates to:
  /// **'Lock a copy once it is handed in'**
  String get handoutLock;

  /// Hand-out: handoutDone
  ///
  /// In en, this message translates to:
  /// **'Handed out. Each member\'s device collects its own copy.'**
  String get handoutDone;

  /// Hand-out: navMenuHandIn
  ///
  /// In en, this message translates to:
  /// **'Hand in'**
  String get navMenuHandIn;

  /// Hand-out: handoutsHeading
  ///
  /// In en, this message translates to:
  /// **'Hand-outs'**
  String get handoutsHeading;

  /// Hand-out: handoutStateWaiting
  ///
  /// In en, this message translates to:
  /// **'Waiting for their device'**
  String get handoutStateWaiting;

  /// Hand-out: handoutStateNotStarted
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get handoutStateNotStarted;

  /// Hand-out: handoutStateWorking
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get handoutStateWorking;

  /// Hand-out: handoutStateHandedIn
  ///
  /// In en, this message translates to:
  /// **'Handed in'**
  String get handoutStateHandedIn;

  /// Hand-out: handoutStateChanged
  ///
  /// In en, this message translates to:
  /// **'Changed since handed in'**
  String get handoutStateChanged;

  /// Hand-out: handoutStateReturned
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get handoutStateReturned;

  /// Hand-out: handoutReturn
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get handoutReturn;

  /// Hand-out: handoutUpdateCopies
  ///
  /// In en, this message translates to:
  /// **'Update copies'**
  String get handoutUpdateCopies;

  /// Hand-out: handoutStop
  ///
  /// In en, this message translates to:
  /// **'Stop handing out'**
  String get handoutStop;

  /// Hand-out: handoutUpdateNote
  ///
  /// In en, this message translates to:
  /// **'Only members who have not started get the new version.'**
  String get handoutUpdateNote;

  /// How many have handed a hand-out in
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} handed in'**
  String handoutProgress(int done, int total);

  /// Server sign-in page, admin: heading of the list of organisations that join by signing in.
  ///
  /// In en, this message translates to:
  /// **'Organisations that join by signing in'**
  String get serverSignInOrgs;

  /// Server sign-in page, admin: how to fill in the organisations list.
  ///
  /// In en, this message translates to:
  /// **'People from these organisations join as members as soon as they sign in with Microsoft.'**
  String get serverSignInOrgsHelp;

  /// Server sign-in page, admin: signs in at Microsoft and adds that organisation to the list.
  ///
  /// In en, this message translates to:
  /// **'Add my organisation'**
  String get serverSignInOrgsAdd;

  /// Web viewer: button that tries to open this link in the Openote app.
  ///
  /// In en, this message translates to:
  /// **'Open in Openote'**
  String get viewerOpenApp;

  /// Web viewer: button to the page where Openote is downloaded.
  ///
  /// In en, this message translates to:
  /// **'Download Openote'**
  String get viewerGetApp;

  /// Server updates: this server cannot yet show notebooks in a web browser.
  ///
  /// In en, this message translates to:
  /// **'This server cannot show notebooks in a web browser yet.'**
  String get serverNoViewer;

  /// Server updates: button that puts the web viewer on a Cloudflare server.
  ///
  /// In en, this message translates to:
  /// **'Add web viewer'**
  String get serverAddViewer;

  /// Tooltip on Add web viewer.
  ///
  /// In en, this message translates to:
  /// **'Puts the web viewer on this server with the same Cloudflare account. Notebooks and people stay.'**
  String get serverAddViewerTip;

  /// Hand-out review: handoutReview
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get handoutReview;

  /// Hand-out review: handoutAfterHandIn
  ///
  /// In en, this message translates to:
  /// **'done after handing in'**
  String get handoutAfterHandIn;

  /// Hand-out review: handoutNotOnDevice
  ///
  /// In en, this message translates to:
  /// **'This copy is not on this device yet.'**
  String get handoutNotOnDevice;

  /// Hand-out review: handoutNothingLater
  ///
  /// In en, this message translates to:
  /// **'Nothing has been added or changed since it was handed in.'**
  String get handoutNothingLater;

  /// Hand-out review: handoutAdded
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get handoutAdded;

  /// Hand-out review: handoutEdited
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get handoutEdited;

  /// Hand-out review: handoutShowOnPage
  ///
  /// In en, this message translates to:
  /// **'Show on the page'**
  String get handoutShowOnPage;

  /// People waiting to be let in
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person is waiting to join} other{{count} people are waiting to join}}'**
  String serverWaitingStrip(int count);

  /// Opens the People page
  ///
  /// In en, this message translates to:
  /// **'See who'**
  String get serverWaitingOpen;

  /// The label on a block done after a hand-in
  ///
  /// In en, this message translates to:
  /// **'After hand-in'**
  String get handoutLateMark;

  /// The label on a box whose text was changed after a hand-in
  ///
  /// In en, this message translates to:
  /// **'Edited after hand-in'**
  String get handoutEditedLate;

  /// A copy of the page as it was handed in
  ///
  /// In en, this message translates to:
  /// **'Handed in'**
  String get handoutWasLabel;

  /// A copy of the page as it is now
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get handoutNowLabel;

  /// A box that was handed in and is no longer on the page
  ///
  /// In en, this message translates to:
  /// **'Not on the page now'**
  String get handoutNowGone;

  /// Join: button for the sign-in of the server's organisation.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your organisation'**
  String get serverSignInOrganisation;

  /// Server sign-in page, admin: heading for an organisation's own sign-in (Okta, Keycloak, a university's).
  ///
  /// In en, this message translates to:
  /// **'Your organisation’s own sign-in'**
  String get serverSignInCustomTitle;

  /// Under the row that opens the organisation's own sign-in, while it is not set up.
  ///
  /// In en, this message translates to:
  /// **'For Okta, Keycloak, a university and others'**
  String get serverSignInCustomHint;

  /// Server sign-in page, admin: how to set up an organisation's own sign-in.
  ///
  /// In en, this message translates to:
  /// **'For Okta, Keycloak, a university or any other OpenID Connect sign-in. Whoever looks after it registers Openote there as a public client with PKCE and the redirect address http://localhost (any port). People at the domains below join as members as soon as they sign in.'**
  String get serverSignInCustomHelp;

  /// Server sign-in page, admin: field for the provider's address (issuer).
  ///
  /// In en, this message translates to:
  /// **'Sign-in address'**
  String get serverSignInIssuer;

  /// Server sign-in page, admin: field for the client id registered for Openote at the organisation's own sign-in.
  ///
  /// In en, this message translates to:
  /// **'Client ID registered for Openote'**
  String get serverSignInCustomClient;

  /// Server sign-in page, admin: the email domains whose people join through the organisation's own sign-in.
  ///
  /// In en, this message translates to:
  /// **'Email domains that may join'**
  String get serverSignInCustomDomains;

  /// Share window: copies the join code only.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get shareCopyCode;

  /// Share window: copies the join link only.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get shareCopyLink;

  /// Share window: menu item that copies a whole invitation (a sentence with the link and the code).
  ///
  /// In en, this message translates to:
  /// **'Copy invitation'**
  String get shareCopyInvite;

  /// Share window: toast after the code was copied.
  ///
  /// In en, this message translates to:
  /// **'Copied the code'**
  String get shareCodeCopied;

  /// Share window: toast after the invitation was copied.
  ///
  /// In en, this message translates to:
  /// **'Copied the invitation'**
  String get shareInviteCopied;

  /// Share window: hint under the web switch when anyone with the link is let in without asking.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can read it in a browser. They cannot change it.'**
  String get shareWebOnOpen;

  /// Name of a shape in a diagram.
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get partBox;

  /// Name of a shape in a diagram.
  ///
  /// In en, this message translates to:
  /// **'Rounded box'**
  String get partRounded;

  /// Name of a shape in a diagram.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get partCircle;

  /// Name of a shape in a diagram.
  ///
  /// In en, this message translates to:
  /// **'Diamond'**
  String get partDiamond;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Cell'**
  String get partCell;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get partBattery;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'AC supply'**
  String get partAc;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Open switch'**
  String get partSwitchOpen;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Closed switch'**
  String get partSwitchClosed;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Resistor'**
  String get partResistor;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Resistor (zigzag)'**
  String get partResistorZigzag;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Variable resistor'**
  String get partVariableResistor;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Thermistor'**
  String get partThermistor;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Light-dependent resistor'**
  String get partLdr;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Lamp'**
  String get partLamp;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Diode'**
  String get partDiode;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'LED'**
  String get partLed;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Capacitor'**
  String get partCapacitor;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Inductor'**
  String get partInductor;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Fuse'**
  String get partFuse;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Motor'**
  String get partMotor;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Ammeter'**
  String get partAmmeter;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Voltmeter'**
  String get partVoltmeter;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Earth'**
  String get partGround;

  /// Name of a symbol in a circuit diagram.
  ///
  /// In en, this message translates to:
  /// **'Junction'**
  String get partJunction;

  /// Name of a logic gate in a logic diagram.
  ///
  /// In en, this message translates to:
  /// **'AND'**
  String get partAnd;

  /// Name of a logic gate in a logic diagram.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get partOr;

  /// Name of a logic gate in a logic diagram.
  ///
  /// In en, this message translates to:
  /// **'NOT'**
  String get partNot;

  /// Name of a logic gate in a logic diagram.
  ///
  /// In en, this message translates to:
  /// **'NAND'**
  String get partNand;

  /// Name of a logic gate in a logic diagram.
  ///
  /// In en, this message translates to:
  /// **'NOR'**
  String get partNor;

  /// Name of a logic gate in a logic diagram.
  ///
  /// In en, this message translates to:
  /// **'XOR'**
  String get partXor;

  /// Name of a logic gate in a logic diagram.
  ///
  /// In en, this message translates to:
  /// **'XNOR'**
  String get partXnor;

  /// Name of what light meets in a ray diagram.
  ///
  /// In en, this message translates to:
  /// **'Convex lens'**
  String get partConvexLens;

  /// Name of what light meets in a ray diagram.
  ///
  /// In en, this message translates to:
  /// **'Concave lens'**
  String get partConcaveLens;

  /// Name of what light meets in a ray diagram.
  ///
  /// In en, this message translates to:
  /// **'Concave mirror'**
  String get partConcaveMirror;

  /// Name of what light meets in a ray diagram.
  ///
  /// In en, this message translates to:
  /// **'Convex mirror'**
  String get partConvexMirror;

  /// Name of what light meets in a ray diagram.
  ///
  /// In en, this message translates to:
  /// **'Flat mirror'**
  String get partPlaneMirror;

  /// Name of a person’s symbol in a family pedigree.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get partMale;

  /// Name of a person’s symbol in a family pedigree.
  ///
  /// In en, this message translates to:
  /// **'Male, carrier'**
  String get partMaleCarrier;

  /// Name of a person’s symbol in a family pedigree.
  ///
  /// In en, this message translates to:
  /// **'Male, affected'**
  String get partMaleHas;

  /// Name of a person’s symbol in a family pedigree.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get partFemale;

  /// Name of a person’s symbol in a family pedigree.
  ///
  /// In en, this message translates to:
  /// **'Female, carrier'**
  String get partFemaleCarrier;

  /// Name of a person’s symbol in a family pedigree.
  ///
  /// In en, this message translates to:
  /// **'Female, affected'**
  String get partFemaleHas;

  /// A filled dot on a number line: that number counts.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get partPointIn;

  /// A hollow dot on a number line: that number does not count.
  ///
  /// In en, this message translates to:
  /// **'Not included'**
  String get partPointOut;

  /// A point in a diagram of code history. A word from Git.
  ///
  /// In en, this message translates to:
  /// **'Commit'**
  String get partCommit;

  /// Where two branches meet in a diagram of code history. A word from Git.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get partMerge;

  /// Where a state diagram begins.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get partStateStart;

  /// Where a state diagram ends.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get partStateEnd;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get partPerson;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Desktop'**
  String get partComputer;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Laptop'**
  String get partLaptop;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get partPhone;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get partPrinter;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get partServer;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Router'**
  String get partRouter;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get partSwitch;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Firewall'**
  String get partFirewall;

  /// Name of a thing on a network diagram.
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get partCloud;

  /// Button: turns a symbol in a circuit a quarter round.
  ///
  /// In en, this message translates to:
  /// **'Turn'**
  String get flowTurn;

  /// Tooltip of the grip that chooses and moves a whole diagram.
  ///
  /// In en, this message translates to:
  /// **'Move the whole diagram'**
  String get flowMoveAll;

  /// Tooltip: shows every answer a diagram of logic gates can give, as a table of noughts and ones.
  ///
  /// In en, this message translates to:
  /// **'Truth table'**
  String get logicTable;

  /// Hint in the empty box for the words up the side of a chart
  ///
  /// In en, this message translates to:
  /// **'Vertical axis'**
  String get chartAxisUp;

  /// Hint in the empty box for the words along the bottom of a chart
  ///
  /// In en, this message translates to:
  /// **'Horizontal axis'**
  String get chartAxisAcross;

  /// Button and dialog title: get back into a server with its recovery code.
  ///
  /// In en, this message translates to:
  /// **'Use a recovery code'**
  String get serverRecoverUse;

  /// Prose in the dialog that uses a recovery code.
  ///
  /// In en, this message translates to:
  /// **'Get back into a server when none of your devices can. Openote signs this device in and the server gives you a new recovery code. The old one stops working.'**
  String get serverRecoverBody;

  /// Button: uses the recovery code typed.
  ///
  /// In en, this message translates to:
  /// **'Get back in'**
  String get serverRecoverGo;

  /// Prose above a new recovery code that replaced the old one.
  ///
  /// In en, this message translates to:
  /// **'This new recovery code replaces the old one. The old one no longer works. Keep it somewhere safe and away from this device.'**
  String get serverRecoveryNewBody;

  /// Error: the recovery code is not this server’s.
  ///
  /// In en, this message translates to:
  /// **'That recovery code isn’t right. Check each character.'**
  String get serverErrRecoveryCode;

  /// Label on a server whose setup stopped part way.
  ///
  /// In en, this message translates to:
  /// **'Not finished'**
  String get serverNotFinished;

  /// Button: carries on a setup that stopped part way.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get serverContinue;

  /// Button: takes an unfinished server off the list.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get serverNotFinishedRemove;

  /// Title of the question before an unfinished server is removed from the list.
  ///
  /// In en, this message translates to:
  /// **'Remove this server from the list?'**
  String get serverNotFinishedRemoveTitle;

  /// Body of that question.
  ///
  /// In en, this message translates to:
  /// **'Anything already made in your hosting account stays there. Openote only forgets it started this one.'**
  String get serverNotFinishedRemoveBody;

  /// Error when an unfinished server’s codes are missing on this device.
  ///
  /// In en, this message translates to:
  /// **'This setup can’t carry on from this device. Its codes weren’t kept. Use the recovery code from the file you saved. If setup never got that far the server is empty. Anything already made in your hosting account stays there.'**
  String get serverNotFinishedLost;

  /// Marking panel: markingTitle
  ///
  /// In en, this message translates to:
  /// **'Marking'**
  String get markingTitle;

  /// Marking panel: markingFull
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get markingFull;

  /// Marking panel: markingHalf
  ///
  /// In en, this message translates to:
  /// **'Half'**
  String get markingHalf;

  /// Marking panel: markingNone
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get markingNone;

  /// Marking panel: markingTotal
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get markingTotal;

  /// Marking panel: markingSend
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get markingSend;

  /// Marking panel: markingSent
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get markingSent;

  /// Marking panel: markingDraft
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get markingDraft;

  /// Marking panel: markingQuestion
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get markingQuestion;

  /// Marking panel: markingOutOf
  ///
  /// In en, this message translates to:
  /// **'out of'**
  String get markingOutOf;

  /// Marking panel: markingMarks
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get markingMarks;

  /// Marking panel: markingWorth
  ///
  /// In en, this message translates to:
  /// **'Worth'**
  String get markingWorth;

  /// Marking panel: markingWorthRemove
  ///
  /// In en, this message translates to:
  /// **'Remove worth'**
  String get markingWorthRemove;

  /// Marking panel: markingSendAll
  ///
  /// In en, this message translates to:
  /// **'Send all'**
  String get markingSendAll;

  /// Marking panel: markingBack
  ///
  /// In en, this message translates to:
  /// **'Your marks and feedback are back'**
  String get markingBack;

  /// Marking panel: markingNotSent
  ///
  /// In en, this message translates to:
  /// **'Not sent yet'**
  String get markingNotSent;

  /// Marking panel: markingShow
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get markingShow;

  /// Marking panel: feedbackTitle
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedbackTitle;

  /// Marking panel: feedbackEmpty
  ///
  /// In en, this message translates to:
  /// **'No feedback on this page yet.'**
  String get feedbackEmpty;

  /// Marking panel: feedbackNote
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get feedbackNote;

  /// Marking panel: feedbackAdd
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get feedbackAdd;

  /// Marking panel: feedbackWords
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get feedbackWords;

  /// Marking panel: feedbackInstead
  ///
  /// In en, this message translates to:
  /// **'Use instead'**
  String get feedbackInstead;

  /// Marking panel: feedbackUse
  ///
  /// In en, this message translates to:
  /// **'Use this'**
  String get feedbackUse;

  /// Marking panel: feedbackUsed
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get feedbackUsed;

  /// Marking panel: feedbackOpen
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get feedbackOpen;

  /// Marking panel: feedbackResubmit
  ///
  /// In en, this message translates to:
  /// **'Resubmit'**
  String get feedbackResubmit;

  /// Marking panel: decisionPending
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get decisionPending;

  /// Marking panel: decisionApproved
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get decisionApproved;

  /// Marking panel: decisionChanges
  ///
  /// In en, this message translates to:
  /// **'Changes needed'**
  String get decisionChanges;

  /// Marking panel: decisionRejected
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get decisionRejected;

  /// Marking panel: handoutShownAsHandedIn
  ///
  /// In en, this message translates to:
  /// **'Shown as it was handed in. It cannot be changed here.'**
  String get handoutShownAsHandedIn;

  /// Marking panel: markingNext
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get markingNext;

  /// Marking panel: markingOf
  ///
  /// In en, this message translates to:
  /// **'of'**
  String get markingOf;

  /// Marking panel: feedbackDone
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get feedbackDone;

  /// Marking panel: markingWaiting
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get markingWaiting;

  /// Server setup: the web viewer files could not be fetched.
  ///
  /// In en, this message translates to:
  /// **'The web viewer could not be fetched'**
  String get viewerMissingTitle;

  /// Server setup: what carrying on without the viewer means.
  ///
  /// In en, this message translates to:
  /// **'Without it, share links cannot open in a web browser. You can add it later from Server. Carry on without it?'**
  String get viewerMissingBody;

  /// Server setup: button to carry on without the web viewer.
  ///
  /// In en, this message translates to:
  /// **'Carry on without it'**
  String get viewerMissingGoOn;

  /// Quiet button beside the signed-in Cloudflare account: forgets the sign-in on this device and ends it at Cloudflare.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get cfSignOut;

  /// Shown when Cloudflare sign-in cannot open a browser on this device (a phone, or no browser installed).
  ///
  /// In en, this message translates to:
  /// **'Openote could not open a browser on this device. Set up and update servers from a computer.'**
  String get cfErrNoBrowser;

  /// Error: the server answered a request with a failure page or nothing readable (a crashed Worker, a Cloudflare limit), as opposed to asking the app to wait.
  ///
  /// In en, this message translates to:
  /// **'The server had a problem and did not answer properly. Try again later.'**
  String get serverErrBroken;

  /// A small line under an error: what the server or Cloudflare said, for someone looking into it.
  ///
  /// In en, this message translates to:
  /// **'Details: {said}'**
  String serverErrDetails(String said);

  /// Server updates: the server's own check for a newer release failed. Shown instead of saying it is up to date.
  ///
  /// In en, this message translates to:
  /// **'The server could not check for a newer version. Try again later.'**
  String get serverUpdatesCheckFailed;

  /// Share window: said when the server has no web viewer yet, so links open only in the Openote app.
  ///
  /// In en, this message translates to:
  /// **'This server has no web viewer yet, so these links open only in Openote.'**
  String get shareWebNoViewer;

  /// Web viewer: the title when a link lets people in without asking. what is the notebook.
  ///
  /// In en, this message translates to:
  /// **'Open “{what}”'**
  String viewerOpenTitle(String what);

  /// Web viewer: the button that opens a notebook when the link lets people in without asking.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get viewerOpen;

  /// Share window: how many people have opened the link in a web browser, with no name and no asking.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person has opened it in a browser} other{{count} people have opened it in a browser}}'**
  String shareWatching(int count);

  /// Share window: shown in place of the link before one has been made.
  ///
  /// In en, this message translates to:
  /// **'No link yet'**
  String get shareNoLink;

  /// Share window: button that makes the link for a notebook that is not shared yet.
  ///
  /// In en, this message translates to:
  /// **'Make link'**
  String get shareMakeLink;

  /// Share window: heading over the View | Edit choice for what anyone with the link can do.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can'**
  String get shareAnyoneWithLink;

  /// Share window: quiet button that shows the less common settings.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get shareMoreOptions;

  /// Share window: quiet button that hides the less common settings again.
  ///
  /// In en, this message translates to:
  /// **'Fewer options'**
  String get shareFewerOptions;

  /// Share window: label over the short code, for reading out to someone.
  ///
  /// In en, this message translates to:
  /// **'Code to read out'**
  String get shareReadOut;

  /// Share window: label of the box where a name or email is typed to find people on the server.
  ///
  /// In en, this message translates to:
  /// **'Add people by name or email'**
  String get shareAddPeople;

  /// Share window: nobody on the server matches what was typed; says they can join with the link.
  ///
  /// In en, this message translates to:
  /// **'No one on this server matches. They can join with the link.'**
  String get shareFindNone;

  /// Share window: button that adds the found person to the notebook.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get shareAdd;

  /// Toast after adding a person to a notebook. name is the person.
  ///
  /// In en, this message translates to:
  /// **'{name} added'**
  String shareAddedToast(String name);

  /// Servers list: tag on a notebook someone shared that has not been opened yet.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get serverNewShared;

  /// Under a notebook someone shared. name is who shared it.
  ///
  /// In en, this message translates to:
  /// **'Shared by {name}'**
  String serverSharedBy(String name);

  /// Share window: the server is too old to search for people; tells the person to update it.
  ///
  /// In en, this message translates to:
  /// **'This server needs an update before it can find people. Update it from Servers.'**
  String get shareFindOld;

  /// Share window: label over the Can view | Can edit choice used when adding a person.
  ///
  /// In en, this message translates to:
  /// **'Add as'**
  String get shareAddAs;

  /// Arrow in a diagram: a database relation, many on both ends
  ///
  /// In en, this message translates to:
  /// **'Many to many'**
  String get arrowManyToMany;

  /// Arrow in a diagram: how many there are at one end
  ///
  /// In en, this message translates to:
  /// **'Exactly one'**
  String get arrowExactlyOne;

  /// Arrow in a diagram: how many there are at one end
  ///
  /// In en, this message translates to:
  /// **'Zero or one'**
  String get arrowZeroOrOne;

  /// Arrow in a diagram: how many there are at one end
  ///
  /// In en, this message translates to:
  /// **'One or many'**
  String get arrowOneOrMany;

  /// Arrow in a diagram: how many there are at one end
  ///
  /// In en, this message translates to:
  /// **'Zero or many'**
  String get arrowZeroOrMany;

  /// Arrow in a diagram: the end it starts from, where the table there has no name
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get arrowStart;

  /// Arrow in a diagram: the end it goes to, where the table there has no name
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get arrowEnd;

  /// Arrow in a diagram: put what is at one end at the other
  ///
  /// In en, this message translates to:
  /// **'Swap ends'**
  String get arrowSwap;

  /// Arrow in a diagram: UML class diagram
  ///
  /// In en, this message translates to:
  /// **'Inheritance'**
  String get arrowInheritance;

  /// Arrow in a diagram: UML class diagram, a class that carries out an interface
  ///
  /// In en, this message translates to:
  /// **'Realisation'**
  String get arrowRealisation;

  /// Arrow in a diagram: UML class diagram or a process
  ///
  /// In en, this message translates to:
  /// **'Association'**
  String get arrowAssociation;

  /// Arrow in a diagram: UML class diagram, an association that goes one way
  ///
  /// In en, this message translates to:
  /// **'Directed association'**
  String get arrowDirected;

  /// Arrow in a diagram: UML class diagram
  ///
  /// In en, this message translates to:
  /// **'Dependency'**
  String get arrowDependency;

  /// Arrow in a diagram: UML class diagram, a part that can be without the whole
  ///
  /// In en, this message translates to:
  /// **'Aggregation'**
  String get arrowAggregation;

  /// Arrow in a diagram: UML class diagram, a part that cannot be without the whole
  ///
  /// In en, this message translates to:
  /// **'Composition'**
  String get arrowComposition;

  /// Arrow in a diagram: UML sequence diagram, a message that waits for an answer
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get arrowCall;

  /// Arrow in a diagram: UML sequence diagram, a message that does not wait
  ///
  /// In en, this message translates to:
  /// **'Signal'**
  String get arrowSignal;

  /// Arrow in a diagram: UML sequence diagram
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get arrowReply;

  /// Arrow in a diagram: UML sequence diagram, a message that never arrives
  ///
  /// In en, this message translates to:
  /// **'Lost message'**
  String get arrowLost;

  /// Arrow in a diagram: a process diagram, a message from one lane to another
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get arrowMessage;

  /// Arrow in a diagram: one that ends in a dot
  ///
  /// In en, this message translates to:
  /// **'Dot'**
  String get arrowDot;

  /// A number line: the end of a part that goes on for ever
  ///
  /// In en, this message translates to:
  /// **'Goes on forever'**
  String get partPointOn;

  /// A number line: how far apart two numbers next to each other are
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get numberLineStep;

  /// Heading above the choice of ready-made layouts when making a notebook.
  ///
  /// In en, this message translates to:
  /// **'Start with'**
  String get layoutStartWith;

  /// Layout: no ready-made sections.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get layoutBlank;

  /// Line under the Blank layout.
  ///
  /// In en, this message translates to:
  /// **'One empty section'**
  String get layoutBlankLine;

  /// Layout of a new notebook for school work.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get layoutClass;

  /// Layout of a new notebook for a project.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get layoutProject;

  /// Section name in the Class layout.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get layoutSecLessons;

  /// Section name in the Class layout.
  ///
  /// In en, this message translates to:
  /// **'Homework'**
  String get layoutSecHomework;

  /// Section name in the Class layout.
  ///
  /// In en, this message translates to:
  /// **'Revision'**
  String get layoutSecRevision;

  /// Section name in the Project layout.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get layoutSecNotes;

  /// Section name in the Project layout.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get layoutSecTasks;

  /// Section name in the Project layout.
  ///
  /// In en, this message translates to:
  /// **'Decisions'**
  String get layoutSecDecisions;

  /// Line under Class when making a team.
  ///
  /// In en, this message translates to:
  /// **'Each member gets their own My work'**
  String get layoutClassTeamLine;

  /// Line under Project when making a team.
  ///
  /// In en, this message translates to:
  /// **'Everyone works together'**
  String get layoutProjectTeamLine;

  /// Line under Blank when making a team.
  ///
  /// In en, this message translates to:
  /// **'As this server usually does'**
  String get layoutBlankTeamLine;

  /// Title of the window shown when an imported OneNote notebook is a class notebook.
  ///
  /// In en, this message translates to:
  /// **'Class notebook'**
  String get classFoundTitle;

  /// Line listing the three parts of a class notebook that were found.
  ///
  /// In en, this message translates to:
  /// **'Found: content library · collaboration space · teacher only'**
  String get classFoundParts;

  /// How many student folders were found.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No student folders} =1{1 student folder} other{{count} student folders}}'**
  String classFoundStudents(int count);

  /// What happens to a class notebook when it is imported.
  ///
  /// In en, this message translates to:
  /// **'It comes in as one notebook. Student folders stay as groups.'**
  String get classFoundNote;

  /// Name of the notebook only team leads can see, made when a class notebook is imported.
  ///
  /// In en, this message translates to:
  /// **'Team leads only'**
  String get teamLeadsOnly;

  /// Menu item and title: send an imported class notebook to a team.
  ///
  /// In en, this message translates to:
  /// **'Send to a team'**
  String get sendClassTitle;

  /// Label of the team choice.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get sendClassTeam;

  /// Choice for a student who has not joined the server yet.
  ///
  /// In en, this message translates to:
  /// **'Not joined yet'**
  String get sendClassNotJoined;

  /// Button that sends the class notebook.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendClassSend;

  /// Shown while sending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get sendClassWorking;

  /// Shown when sending finished.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sendClassDone;

  /// Shown when sending stopped part way.
  ///
  /// In en, this message translates to:
  /// **'Stopped. Send again to carry on.'**
  String get sendClassStopped;

  /// Reassurance under the student list.
  ///
  /// In en, this message translates to:
  /// **'Only that student and team leads can see their work.'**
  String get sendClassNote;

  /// Menu item and title: keep this notebook's sections as a layout for new notebooks.
  ///
  /// In en, this message translates to:
  /// **'Save as layout'**
  String get layoutSaveTitle;

  /// Switch: make the layout available to everyone on the server.
  ///
  /// In en, this message translates to:
  /// **'For everyone'**
  String get layoutForEveryone;

  /// Field hint: the name of a layout being saved.
  ///
  /// In en, this message translates to:
  /// **'Layout name'**
  String get layoutNameHint;

  /// Button that saves a layout.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get layoutSaveButton;

  /// Turns distances and angles on a ray diagram on or off
  ///
  /// In en, this message translates to:
  /// **'Measurements'**
  String get rayMeasures;

  /// Physics: a real image, one light goes through
  ///
  /// In en, this message translates to:
  /// **'Real'**
  String get rayReal;

  /// Physics: a virtual image, one light only seems to come from
  ///
  /// In en, this message translates to:
  /// **'Virtual'**
  String get rayVirtual;

  /// Tooltip on a side panel’s icon, which moves the panel to another edge of the window.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get panelMove;

  /// Menu item: dock the panel on the left of the window.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get panelEdgeLeft;

  /// Menu item: dock the panel on the right of the window.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get panelEdgeRight;

  /// Menu item: dock the panel along the bottom of the window.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get panelEdgeBottom;

  /// Viewer toolbar: make the document larger.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get viewerZoomIn;

  /// Viewer toolbar: make the document smaller.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get viewerZoomOut;

  /// Viewer toolbar: go to the previous search match.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get viewerPrevious;

  /// A switch that goes in to logic gates
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get partGateIn;

  /// A lamp for what comes out of logic gates
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get partGateOut;

  /// The label above a new notebook's name field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nbNameLabel;

  /// Title of the Import window and the button that opens it
  ///
  /// In en, this message translates to:
  /// **'Import a notebook'**
  String get importNotebookTitle;

  /// Question under the Import window title
  ///
  /// In en, this message translates to:
  /// **'Where is it now?'**
  String get importWhere;

  /// Heading over other apps in the Import window
  ///
  /// In en, this message translates to:
  /// **'From another app'**
  String get importFromApp;

  /// Heading over Openote sources in the Import window
  ///
  /// In en, this message translates to:
  /// **'From Openote'**
  String get importFromOpenote;

  /// What the OneNote row does
  ///
  /// In en, this message translates to:
  /// **'Paste a link, use an exported file or sign in.'**
  String get importOneNoteLine;

  /// What the Markdown row does
  ///
  /// In en, this message translates to:
  /// **'Notes you keep as .md files.'**
  String get importMarkdownLine;

  /// What the folder row does
  ///
  /// In en, this message translates to:
  /// **'A notebook folder on this device or in your cloud.'**
  String get importFolderLine;

  /// What the Openote file row does
  ///
  /// In en, this message translates to:
  /// **'An Openote file someone sent you.'**
  String get importCopyLine;

  /// What the backup row does
  ///
  /// In en, this message translates to:
  /// **'Restore a notebook from a backup.'**
  String get importBackupLine;

  /// What the git row does
  ///
  /// In en, this message translates to:
  /// **'Download a notebook kept in git.'**
  String get importGitLine;

  /// Line above the OneNote link field
  ///
  /// In en, this message translates to:
  /// **'Paste the link to a OneNote notebook. Nobody has to sign in.'**
  String get oneNoteLinkIntro;

  /// Label of the OneNote link field
  ///
  /// In en, this message translates to:
  /// **'OneNote link'**
  String get oneNoteLinkLabel;

  /// Heading of the steps for getting a link
  ///
  /// In en, this message translates to:
  /// **'Get the link in OneNote'**
  String get oneNoteStepsTitle;

  /// Step 1 of getting a link
  ///
  /// In en, this message translates to:
  /// **'Open the notebook and choose Share.'**
  String get oneNoteStepShare;

  /// Step 2 of getting a link, naming the OneNote setting
  ///
  /// In en, this message translates to:
  /// **'Pick “Anyone with the link can view”.'**
  String get oneNoteStepAnyone;

  /// Step 3 of getting a link
  ///
  /// In en, this message translates to:
  /// **'Copy the link and paste it here.'**
  String get oneNoteStepCopy;

  /// Button that imports the pasted OneNote link
  ///
  /// In en, this message translates to:
  /// **'Import this notebook'**
  String get oneNoteImportThis;

  /// Heading over the other ways to import from OneNote
  ///
  /// In en, this message translates to:
  /// **'Other ways in'**
  String get oneNoteOtherWays;

  /// Title while a OneNote link is being imported
  ///
  /// In en, this message translates to:
  /// **'Importing from OneNote'**
  String get oneNoteImportingTitle;

  /// Said under a failed link import
  ///
  /// In en, this message translates to:
  /// **'Nothing was added to your notebooks.'**
  String get linkNothingAdded;

  /// How far the download is
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String linkPercent(int percent);

  /// Share window: the link has no end time. Pressing it opens the list of times.
  ///
  /// In en, this message translates to:
  /// **'Never ends'**
  String get shareEndsNever;

  /// Share window: the link ends in less than an hour.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Ends in 1 minute} other{Ends in {count} minutes}}'**
  String shareEndsMinutes(int count);

  /// Share window: the link ends in less than a day.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Ends in 1 hour} other{Ends in {count} hours}}'**
  String shareEndsHours(int count);

  /// Share window: the link ends on a date. when is a short date and time.
  ///
  /// In en, this message translates to:
  /// **'Ends {when}'**
  String shareEndsOn(String when);

  /// Share window: the link has ended; pressing it lets the owner pick a new end.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get shareEnded;

  /// Share window: menu item, the link never ends.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get shareEndsNeverItem;

  /// Share window: menu item, the link ends in 30 minutes.
  ///
  /// In en, this message translates to:
  /// **'30 minutes'**
  String get shareEnds30m;

  /// Share window: menu item, the link ends in 6 hours.
  ///
  /// In en, this message translates to:
  /// **'6 hours'**
  String get shareEnds6h;

  /// Share window: menu item, the link ends in a day.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get shareEnds1d;

  /// Share window: menu item, the link ends in a week.
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get shareEnds1w;

  /// Share window: menu item, the link ends in a month.
  ///
  /// In en, this message translates to:
  /// **'1 month'**
  String get shareEnds1mo;

  /// Share window: menu item that opens a calendar to choose when the link ends.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get shareEndsPick;

  /// Share window: the link has no passcode. Pressing it opens the passcode choices.
  ///
  /// In en, this message translates to:
  /// **'No passcode'**
  String get shareNoPasscode;

  /// Share window: the link has a passcode. Pressing it shows the passcode.
  ///
  /// In en, this message translates to:
  /// **'Passcode on'**
  String get sharePasscodeOn;

  /// Share window: title of the passcode switch.
  ///
  /// In en, this message translates to:
  /// **'Passcode'**
  String get sharePasscodeTitle;

  /// Share window: what the passcode does.
  ///
  /// In en, this message translates to:
  /// **'People with the link and the passcode come in without asking.'**
  String get sharePasscodeHint;

  /// Share window: button that makes another passcode.
  ///
  /// In en, this message translates to:
  /// **'New passcode'**
  String get sharePasscodeNew;

  /// Share window: tooltip on New passcode.
  ///
  /// In en, this message translates to:
  /// **'The old passcode stops working, and so do browsers that used it.'**
  String get sharePasscodeNewTip;

  /// Toast after copying the passcode.
  ///
  /// In en, this message translates to:
  /// **'Passcode copied'**
  String get sharePasscodeCopied;

  /// Last line of a copied invitation when the link has a passcode.
  ///
  /// In en, this message translates to:
  /// **'Passcode: {code}'**
  String sharePasscodeLine(String code);

  /// Label of the box where a link’s passcode is typed (web page and Join).
  ///
  /// In en, this message translates to:
  /// **'Passcode'**
  String get passcodeLabel;

  /// Error under the passcode box.
  ///
  /// In en, this message translates to:
  /// **'That passcode is not right.'**
  String get passcodeWrong;

  /// Error when a link’s passcode has been tried wrongly too often.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Try again in an hour.'**
  String get passcodeLocked;

  /// Web viewer: the link’s end time has passed.
  ///
  /// In en, this message translates to:
  /// **'This link has ended. Ask the owner for a new one.'**
  String get viewerEnded;

  /// One kind of thing a notebook takes room for: what the person added, as a name in the space bar legend.
  ///
  /// In en, this message translates to:
  /// **'Pictures and files'**
  String get nbdPartPictures;

  /// Tooltip on the Pictures and files part of the notebook space bar legend.
  ///
  /// In en, this message translates to:
  /// **'Pictures, PDFs and other files you added'**
  String get nbdPartPicturesTip;

  /// One kind of thing a notebook takes room for: pen drawings, in the space bar legend.
  ///
  /// In en, this message translates to:
  /// **'Drawings'**
  String get nbdPartDrawings;

  /// Tooltip on the Drawings part of the notebook space bar legend. Drawings keep every save.
  ///
  /// In en, this message translates to:
  /// **'Every save of your pen drawings'**
  String get nbdPartDrawingsTip;

  /// One kind of thing a notebook takes room for: a Git folder left inside the notebook folder. Git is a name and stays.
  ///
  /// In en, this message translates to:
  /// **'Git history'**
  String get nbdPartGit;

  /// Tooltip on the Git history part of the notebook space bar legend.
  ///
  /// In en, this message translates to:
  /// **'A Git folder kept inside the notebook folder'**
  String get nbdPartGitTip;

  /// Button under the notebook space bar that opens the list of the biggest files, page by page.
  ///
  /// In en, this message translates to:
  /// **'Largest files'**
  String get nbdLargestFiles;

  /// Title of the window listing what takes the space in a notebook, page by page.
  ///
  /// In en, this message translates to:
  /// **'Largest files'**
  String get lfTitle;

  /// Filter in the Largest files window: every kind.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get lfAll;

  /// Filter in the Largest files window: pen drawings.
  ///
  /// In en, this message translates to:
  /// **'Drawings'**
  String get lfDrawings;

  /// Filter in the Largest files window: pictures.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get lfPictures;

  /// Filter in the Largest files window: PDFs and other files.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get lfFiles;

  /// Total beside the filter in the Largest files window, e.g. "94 MB in files".
  ///
  /// In en, this message translates to:
  /// **'{size} in files'**
  String lfTotal(String size);

  /// Shown in the Largest files window when the chosen kind has nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing here.'**
  String get lfEmpty;

  /// Row in the Largest files window: the files of pages in the recycle bin, together.
  ///
  /// In en, this message translates to:
  /// **'In the recycle bin'**
  String get lfBin;

  /// Count of pages in the recycle bin row of the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String lfBinPages(int count);

  /// Row in the Largest files window: earlier saves of drawings that no page shows any more.
  ///
  /// In en, this message translates to:
  /// **'Earlier saves of drawings'**
  String get lfEarlier;

  /// Second line of the earlier saves row in the Largest files window. Plain: what they are and why they are kept.
  ///
  /// In en, this message translates to:
  /// **'No page shows these now. They are kept for earlier versions and sync.'**
  String get lfEarlierNote;

  /// Row in the Largest files window: files no page names.
  ///
  /// In en, this message translates to:
  /// **'Not on any page'**
  String get lfUnused;

  /// Second line of the not on any page row in the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'No page shows these. Files under 14 days old are kept, in case a page is still arriving.'**
  String get lfUnusedNote;

  /// Count in the earlier saves row: how many saves of drawings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 save} other{{count} saves}}'**
  String lfSaves(int count);

  /// Count on a page row: how many saves of its drawings the notebook keeps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 save of drawings} other{{count} saves of drawings}}'**
  String lfDrawingSaves(int count);

  /// Count on a row: pictures.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 picture} other{{count} pictures}}'**
  String lfPictureCount(int count);

  /// Count on a row: PDFs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 PDF} other{{count} PDFs}}'**
  String lfPdfCount(int count);

  /// Count on a row: other files.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String lfFileCount(int count);

  /// Button that deletes a file or earlier saves in the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get lfDelete;

  /// Tooltip: show the files in a row of the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'Show files'**
  String get lfShowFiles;

  /// Tooltip: hide the files in a row of the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'Hide files'**
  String get lfHideFiles;

  /// One PDF, on a file line of the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get lfOnePdf;

  /// One picture, on a file line of the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get lfOnePicture;

  /// One other file, on a file line of the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get lfOneFile;

  /// Question title before deleting one file.
  ///
  /// In en, this message translates to:
  /// **'Delete this file?'**
  String get lfDeleteTitle;

  /// First sentence of the delete question: how much is deleted.
  ///
  /// In en, this message translates to:
  /// **'This deletes {size} for good.'**
  String lfDeleteWhat(String size);

  /// Sentence of the delete question: the file's boxes come off these pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It comes off the page that shows it ({names}).} other{It comes off the {count} pages that show it ({names}).}}'**
  String lfDeleteFromPages(int count, String names);

  /// Sentence of the delete question: earlier versions cannot show it.
  ///
  /// In en, this message translates to:
  /// **'Earlier versions of those pages can no longer show it.'**
  String get lfDeleteHistory;

  /// Sentence of the delete question on a shared notebook.
  ///
  /// In en, this message translates to:
  /// **'This notebook is shared, so it goes for everyone who shares it.'**
  String get lfDeleteShared;

  /// Sentence of the delete question on a notebook that uses a server.
  ///
  /// In en, this message translates to:
  /// **'The server stops counting it at once and clears its copy within 30 days.'**
  String get lfDeleteServer;

  /// Last sentence of a delete question.
  ///
  /// In en, this message translates to:
  /// **'This can’t be undone.'**
  String get lfDeleteNoUndo;

  /// Shown when a file cannot be deleted because a page's own writing names it.
  ///
  /// In en, this message translates to:
  /// **'Not deleted. Writing on a page names this file, so it stays.'**
  String get lfDeleteRefused;

  /// Question title before deleting earlier saves of drawings.
  ///
  /// In en, this message translates to:
  /// **'Delete earlier saves?'**
  String get lfEarlierTitle;

  /// Question before deleting earlier saves of drawings.
  ///
  /// In en, this message translates to:
  /// **'This deletes {size} of earlier saves of drawings that no page shows. Your drawings stay as they are. Saves from the last 14 days are kept. Earlier versions of a page can no longer show its older drawings.'**
  String lfEarlierBody(String size);

  /// Shown when no earlier saves of drawings are old enough to delete.
  ///
  /// In en, this message translates to:
  /// **'No earlier saves are old enough to delete yet.'**
  String get lfEarlierNone;

  /// Shown when a delete removed nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted.'**
  String get lfDeleteNothing;

  /// Shown after a delete: how much space came back on this device.
  ///
  /// In en, this message translates to:
  /// **'Deleted. {size} freed on this device.'**
  String lfDeleted(String size);

  /// Shown after a delete when some files are in use by another program.
  ///
  /// In en, this message translates to:
  /// **'Deleted. {size} freed, but another program is using some files, so they stay for now.'**
  String lfDeletedStuck(String size);

  /// Button on a file line of the Largest files window: go to the file on its page.
  ///
  /// In en, this message translates to:
  /// **'Go to it'**
  String get lfGoTo;

  /// One drawing, on a file line of the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'Drawing'**
  String get lfOneDrawing;

  /// Line in a page's fold-out: earlier saves of this page's drawings.
  ///
  /// In en, this message translates to:
  /// **'Earlier saves of this page'**
  String get lfEarlierThis;

  /// Button on a recycle bin line of the Largest files window.
  ///
  /// In en, this message translates to:
  /// **'Open recycle bin'**
  String get lfOpenBin;

  /// Question before deleting one page's earlier saves.
  ///
  /// In en, this message translates to:
  /// **'This deletes {size} of earlier saves of this page for good. The drawing on the page stays as it is.'**
  String lfEarlierPageBody(String size);

  /// Last line of the Tidy up question: how much room it should give back.
  ///
  /// In en, this message translates to:
  /// **'It should free about {size}.'**
  String nbdFreeUpGain(String size);

  /// Button on the Servers page: opens the menu with the three ways to get a server.
  ///
  /// In en, this message translates to:
  /// **'Add a server'**
  String get serversAddButton;

  /// Add a server menu: make a new server of your own.
  ///
  /// In en, this message translates to:
  /// **'Make my own'**
  String get serversMakeOwn;

  /// The line under Make my own in the Add a server menu.
  ///
  /// In en, this message translates to:
  /// **'Set up a new server'**
  String get serversMakeOwnHint;

  /// The line under Join with a code or link in the Add a server menu.
  ///
  /// In en, this message translates to:
  /// **'Someone sent you one'**
  String get serversJoinHint;

  /// Add a server menu and the title of its window: get back into a server, or finish one that is waiting.
  ///
  /// In en, this message translates to:
  /// **'Recover a server'**
  String get serversRecover;

  /// The line under Recover a server in the Add a server menu.
  ///
  /// In en, this message translates to:
  /// **'Get back in, or finish a setup'**
  String get serversRecoverHint;

  /// A row in the Recover a server window: use a recovery code.
  ///
  /// In en, this message translates to:
  /// **'A recovery code'**
  String get serversRecoverCodeTitle;

  /// The line under A recovery code.
  ///
  /// In en, this message translates to:
  /// **'Get back in when none of your devices can'**
  String get serversRecoverCodeHint;

  /// A row in the Recover a server window: a server that is running but has not been set up yet.
  ///
  /// In en, this message translates to:
  /// **'A server waiting for its setup'**
  String get serversRecoverWaitingTitle;

  /// The line under that row.
  ///
  /// In en, this message translates to:
  /// **'You have its address and a setup code. Use them to finish setup or to restore an archive.'**
  String get serversRecoverWaitingHint;

  /// Heading on the People page over how people sign in to the server.
  ///
  /// In en, this message translates to:
  /// **'How people sign in'**
  String get serverSignInHeading;

  /// Heading on the Server page over the safety rows (email alerts).
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get serverSafetyHeading;

  /// A button on the Server page that unfolds the settings most servers never change.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get serversMore;

  /// Name of the first page an admin sees in a server's window.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get serverPageOverview;

  /// Overview: a row saying a newer server version is ready.
  ///
  /// In en, this message translates to:
  /// **'Update ready'**
  String get serverOverviewUpdateReady;

  /// Overview: the sentence at the top when things need the admin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thing needs you} other{{count} things need you}}'**
  String serverOverviewNeeds(int count);

  /// Overview: the sentence at the top when nothing needs the admin and everything was read.
  ///
  /// In en, this message translates to:
  /// **'All well'**
  String get serverOverviewAllWell;

  /// Overview: heading over the things that are fine.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get serverOverviewWell;

  /// Hint in the search box on the People page.
  ///
  /// In en, this message translates to:
  /// **'Search by name or email'**
  String get serverPeopleSearchHint;

  /// Shown on the People page when the search or the role filter matches no one.
  ///
  /// In en, this message translates to:
  /// **'No one matches.'**
  String get serverPeopleNone;

  /// The choice on the People page's role filter that shows every role.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get serverPeopleAllRoles;

  /// A server refused something this account may not do (no reason given).
  ///
  /// In en, this message translates to:
  /// **'This account can’t do that on this server.'**
  String get serverErrNotAllowed;

  /// Shown when a person has made as many notebooks or teams as the server allows.
  ///
  /// In en, this message translates to:
  /// **'You’ve reached the most this server allows one person. Ask an admin.'**
  String get serverErrLimit;

  /// The server did not accept Openote's signed request, or there was none.
  ///
  /// In en, this message translates to:
  /// **'Openote couldn’t sign in to the server. Close this window and open it again.'**
  String get serverErrSignedOut;

  /// The person's access to the server is suspended.
  ///
  /// In en, this message translates to:
  /// **'Your access to this server is paused. Ask an admin.'**
  String get serverErrPaused;

  /// This device was signed out of the server (removed by its owner or an admin).
  ///
  /// In en, this message translates to:
  /// **'This device was signed out of the server. Join it again to use it.'**
  String get serverErrDeviceOut;

  /// The server is being updated or moved and cannot answer yet.
  ///
  /// In en, this message translates to:
  /// **'The server is updating. Try again in a minute.'**
  String get serverErrUpdating;

  /// What was sent is more than the server's limits allow.
  ///
  /// In en, this message translates to:
  /// **'That’s more than this server allows.'**
  String get serverErrTooBig;

  /// First setup screen: the label over the choice of where the new server runs (Cloudflare or Docker).
  ///
  /// In en, this message translates to:
  /// **'It runs on'**
  String get serverRunsOn;

  /// Server page: the switch that lets admins manage this server in a web browser.
  ///
  /// In en, this message translates to:
  /// **'Manage in a browser'**
  String get serverWebTitle;

  /// Under the switch above: the web address where admins sign in.
  ///
  /// In en, this message translates to:
  /// **'Sign in at {address}'**
  String serverWebHint(String address);

  /// Tooltip of the Open button beside Manage in a browser.
  ///
  /// In en, this message translates to:
  /// **'Opens your browser, already signed in'**
  String get serverWebOpenTip;

  /// Heading over the list of browsers that are signed in to manage this server.
  ///
  /// In en, this message translates to:
  /// **'Signed-in browsers'**
  String get serverWebSignedIn;

  /// In that list: the browser the page is open in.
  ///
  /// In en, this message translates to:
  /// **'This browser'**
  String get serverWebThis;

  /// Web page for managing a server: its title before signing in.
  ///
  /// In en, this message translates to:
  /// **'Manage this server'**
  String get panelTitle;

  /// Web page for managing a server: the box for the code. Add device is the button in the app that makes one.
  ///
  /// In en, this message translates to:
  /// **'Code from Add device'**
  String get panelCode;

  /// Web page for managing a server: the code is wrong, used or too old.
  ///
  /// In en, this message translates to:
  /// **'This code doesn’t work. Make a new one in Openote.'**
  String get panelCodeWrong;

  /// Web page for managing a server: the one-time link from the app no longer works. Open is the button in the app.
  ///
  /// In en, this message translates to:
  /// **'This link was already used or is too old. Press Open in Openote again.'**
  String get panelLinkUsed;

  /// Web page for managing a server: it is turned off on this server.
  ///
  /// In en, this message translates to:
  /// **'Managing in a browser is off. An admin can turn it on in Openote.'**
  String get panelOff;

  /// Web page for managing a server: the code belongs to someone who is not an admin.
  ///
  /// In en, this message translates to:
  /// **'You can’t manage this server.'**
  String get panelNotAdmin;

  /// Web page for managing a server: after signing out, or after half an hour without use.
  ///
  /// In en, this message translates to:
  /// **'You’re signed out.'**
  String get panelEnded;

  /// Error on the web page for managing a server: this can only be done in the app.
  ///
  /// In en, this message translates to:
  /// **'Do this in the Openote app.'**
  String get serverErrAppOnly;

  /// Activity: beside the time of something done on the web page for managing the server.
  ///
  /// In en, this message translates to:
  /// **'In a browser'**
  String get serverActInBrowser;

  /// An activity line: an admin signed in on the web page for managing the server.
  ///
  /// In en, this message translates to:
  /// **'{who} signed in to manage the server'**
  String serverActWebIn(String who);

  /// An activity line: an admin signed out of the web page for managing the server.
  ///
  /// In en, this message translates to:
  /// **'{who} signed out'**
  String serverActWebOut(String who);

  /// The page that lists a server's roles, and the heading over a person's roles.
  ///
  /// In en, this message translates to:
  /// **'Roles'**
  String get serverRoles;

  /// Button and window title: make a role.
  ///
  /// In en, this message translates to:
  /// **'New role'**
  String get roleNew;

  /// A role a server starts with: looks after people and teams, but is not an admin.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// A role a server starts with: opens only what is shared with them.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get roleGuest;

  /// Heading over the list of things a role lets someone do.
  ///
  /// In en, this message translates to:
  /// **'Can'**
  String get roleCan;

  /// Heading over the collections a role opens.
  ///
  /// In en, this message translates to:
  /// **'Opens'**
  String get roleOpens;

  /// Button: choose a collection this role opens.
  ///
  /// In en, this message translates to:
  /// **'Add collection'**
  String get roleAddCollection;

  /// Shown for a role when the server has no collection yet. Notebooks is the page of that name.
  ///
  /// In en, this message translates to:
  /// **'Collections are made in Notebooks.'**
  String get roleNoCollections;

  /// Under the collections a role opens: notebooks that belong to a person need that person's agreement.
  ///
  /// In en, this message translates to:
  /// **'Someone’s own notebook opens only after they agree.'**
  String get roleOwnNote;

  /// What the Admin role can do.
  ///
  /// In en, this message translates to:
  /// **'Can do everything'**
  String get roleEverything;

  /// Heading over which role new people on the server get.
  ///
  /// In en, this message translates to:
  /// **'Role for new people'**
  String get roleNewGet;

  /// Which role new people get when no email address rule matches.
  ///
  /// In en, this message translates to:
  /// **'Anyone else'**
  String get roleAnyoneElse;

  /// Button: add the end of an email address that gives new people a role.
  ///
  /// In en, this message translates to:
  /// **'Add email ending'**
  String get roleAddAddress;

  /// Title of the prompt for the end of an email address, such as school.edu.
  ///
  /// In en, this message translates to:
  /// **'What comes after the @'**
  String get roleAfterAt;

  /// Under the email address rules: they only apply the first time someone joins, and only with a sign-in.
  ///
  /// In en, this message translates to:
  /// **'An email address counts when someone first joins by signing in.'**
  String get roleAddressNote;

  /// Button: start a new role from this one.
  ///
  /// In en, this message translates to:
  /// **'Copy role'**
  String get roleCopy;

  /// Button: delete a role.
  ///
  /// In en, this message translates to:
  /// **'Delete role'**
  String get roleDelete;

  /// Field for a role's name.
  ///
  /// In en, this message translates to:
  /// **'Role name'**
  String get roleNameHint;

  /// A tick on a role.
  ///
  /// In en, this message translates to:
  /// **'Make notebooks'**
  String get roleMakeNotebooks;

  /// A tick on a role: share the notebooks they own.
  ///
  /// In en, this message translates to:
  /// **'Share notebooks'**
  String get roleShareNotebooks;

  /// A tick on a role.
  ///
  /// In en, this message translates to:
  /// **'Make teams'**
  String get roleMakeTeams;

  /// A tick on a role.
  ///
  /// In en, this message translates to:
  /// **'Run every team'**
  String get roleRunTeams;

  /// Tooltip for the tick Run every team.
  ///
  /// In en, this message translates to:
  /// **'Rename teams and choose who is in them. Their notebooks stay closed'**
  String get roleRunTeamsTip;

  /// A tick on a role.
  ///
  /// In en, this message translates to:
  /// **'Arrange collections'**
  String get roleArrange;

  /// A tick on a role.
  ///
  /// In en, this message translates to:
  /// **'Make layouts for everyone'**
  String get roleLayouts;

  /// A tick on a role.
  ///
  /// In en, this message translates to:
  /// **'Find everyone by name'**
  String get roleSeePeople;

  /// A tick on a role: answer people waiting to join any team.
  ///
  /// In en, this message translates to:
  /// **'Let people into teams'**
  String get roleLetIn;

  /// A tick on a role.
  ///
  /// In en, this message translates to:
  /// **'Look after people'**
  String get roleManagePeople;

  /// Tooltip for the tick Look after people.
  ///
  /// In en, this message translates to:
  /// **'See email addresses and suspend people. Make codes that sign in as them, which opens their notebooks'**
  String get roleManagePeopleTip;

  /// A tick on a role: read the server's activity list.
  ///
  /// In en, this message translates to:
  /// **'See activity'**
  String get roleActivity;

  /// A tick on a role, only where class features are on.
  ///
  /// In en, this message translates to:
  /// **'Write on members’ pages'**
  String get roleMemberPages;

  /// Why a role was not saved.
  ///
  /// In en, this message translates to:
  /// **'Another role has this name.'**
  String get roleErrTaken;

  /// Why a role could not be deleted.
  ///
  /// In en, this message translates to:
  /// **'New people get this role. Choose another for them first.'**
  String get roleErrInUse;

  /// Why an email address rule was not saved.
  ///
  /// In en, this message translates to:
  /// **'That isn’t the end of an email address. Type it like school.edu.'**
  String get roleErrAddress;

  /// Why someone could not suspend a person.
  ///
  /// In en, this message translates to:
  /// **'They can do more here than you can, so an admin has to do this.'**
  String get roleErrOutranked;

  /// Why something could not be moved into a collection.
  ///
  /// In en, this message translates to:
  /// **'A role opens that collection, so only an admin can put something in it.'**
  String get roleErrOpens;

  /// A big action a new admin asked for.
  ///
  /// In en, this message translates to:
  /// **'Change roles'**
  String get serverApprovalRoles;

  /// Search box in Share on an organisation's server.
  ///
  /// In en, this message translates to:
  /// **'Add people or roles'**
  String get shareAddPeopleRoles;

  /// Small line under a role's name among people a notebook is shared with.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get shareRoleTag;

  /// Small line under a role that opens a notebook because of the collection it is in.
  ///
  /// In en, this message translates to:
  /// **'Through its collection'**
  String get shareByCollection;

  /// How many people have a role.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No one} =1{1 person} other{{count} people}}'**
  String rolePeople(int count);

  /// Question before deleting a role.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String roleDeleteTitle(String name);

  /// What deleting a role does.
  ///
  /// In en, this message translates to:
  /// **'Everyone on this server stays. What only this role let them open closes for them.'**
  String get roleDeleteBody;

  /// Which role opens a collection for a person.
  ///
  /// In en, this message translates to:
  /// **'From {role}'**
  String roleFrom(String role);

  /// Activity line: a role was made, changed or deleted, or what new people get.
  ///
  /// In en, this message translates to:
  /// **'{who} changed the roles'**
  String serverActRoles(String who);

  /// Activity line: a notebook's owner let roles open it, or took that back.
  ///
  /// In en, this message translates to:
  /// **'{who} changed which roles open their notebook'**
  String serverActAgree(String who);

  /// People page for someone who only lets people into teams, when nobody is waiting.
  ///
  /// In en, this message translates to:
  /// **'No one is waiting.'**
  String get serverNoOneWaiting;

  /// Heading over the list of passkeys that sign in to manage this server.
  ///
  /// In en, this message translates to:
  /// **'Passkeys'**
  String get passkeysTitle;

  /// Button: save a passkey (fingerprint, face or PIN) for managing this server in a browser.
  ///
  /// In en, this message translates to:
  /// **'Add passkey'**
  String get passkeyAdd;

  /// Tooltip of Add passkey.
  ///
  /// In en, this message translates to:
  /// **'Signs you in and approves big changes'**
  String get passkeyAddTip;

  /// Button on the sign-in page: sign in with a passkey instead of a code.
  ///
  /// In en, this message translates to:
  /// **'Use a passkey'**
  String get passkeyUse;

  /// Error: this change needs a passkey and the person has none yet. Account is the page of that name.
  ///
  /// In en, this message translates to:
  /// **'Add a passkey in Account to do this.'**
  String get passkeyNeeded;

  /// Error when adding a passkey too long after signing in.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a new code to add a passkey.'**
  String get passkeyNeedsCode;

  /// Error: the browser asked for the passkey and the person cancelled.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed. Try again or do it in the Openote app.'**
  String get passkeyNotUsed;

  /// Error on the sign-in page: the passkey was cancelled or there is none here. The code box is beside it.
  ///
  /// In en, this message translates to:
  /// **'The passkey wasn’t used. Try again or use a code.'**
  String get passkeySignInNot;

  /// In a small dialog titled Use a passkey or Add passkey, above its button. It is the passkey.
  ///
  /// In en, this message translates to:
  /// **'It confirms it’s you.'**
  String get passkeyPress;

  /// In the Add passkey dialog, shown when a change needs a passkey and the person has none.
  ///
  /// In en, this message translates to:
  /// **'Big changes need a passkey. It uses your fingerprint, face or PIN.'**
  String get passkeyOffer;

  /// Error when adding a passkey on a device that has one for this server.
  ///
  /// In en, this message translates to:
  /// **'This device already has a passkey.'**
  String get passkeyKnown;

  /// On Account, in a browser or at an address where passkeys cannot work.
  ///
  /// In en, this message translates to:
  /// **'Passkeys don’t work here. Make big changes in the Openote app.'**
  String get passkeysNotHere;

  /// Error: the passkey is not one this server knows, or it was removed.
  ///
  /// In en, this message translates to:
  /// **'This passkey doesn’t work here.'**
  String get passkeyUnknown;

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} added a passkey'**
  String serverActPasskeyAdd(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} removed a passkey'**
  String serverActPasskeyRemove(String who);

  /// A big action waiting for another admin: an organisation's own sign-in was set up or changed.
  ///
  /// In en, this message translates to:
  /// **'Change your organisation’s own sign-in'**
  String get serverApprovalSigninCustom;

  /// A big action waiting for another admin.
  ///
  /// In en, this message translates to:
  /// **'Turn off your organisation’s own sign-in'**
  String get serverApprovalSigninCustomOff;

  /// A big action waiting for another admin: the list of organisations whose people may join by signing in.
  ///
  /// In en, this message translates to:
  /// **'Change which organisations join by signing in'**
  String get serverApprovalSigninOrgs;

  /// In place of a name in an activity line when the name is not known.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get serverActSomeone;

  /// The small line under an activity line: who or what it was about, then the time.
  ///
  /// In en, this message translates to:
  /// **'{about} · {when}'**
  String serverActAbout(String about, String when);

  /// Activity line: a person or role was given a notebook.
  ///
  /// In en, this message translates to:
  /// **'{who} shared a notebook'**
  String serverActShare(String who);

  /// Activity line: what someone may do with a notebook changed.
  ///
  /// In en, this message translates to:
  /// **'{who} changed what someone can do in a notebook'**
  String serverActShareChange(String who);

  /// Activity line: one person or role lost a notebook.
  ///
  /// In en, this message translates to:
  /// **'{who} took a notebook away from someone'**
  String serverActShareRemove(String who);

  /// Activity line: everyone but the owner lost a notebook.
  ///
  /// In en, this message translates to:
  /// **'{who} stopped sharing a notebook'**
  String serverActShareStop(String who);

  /// Activity line: the whole list of who opens a notebook was changed.
  ///
  /// In en, this message translates to:
  /// **'{who} changed who can open a notebook'**
  String serverActAccess(String who);

  /// Activity line: who can find a notebook on the server.
  ///
  /// In en, this message translates to:
  /// **'{who} changed who can find a notebook'**
  String serverActDiscover(String who);

  /// Activity line: a notebook may be read in a browser.
  ///
  /// In en, this message translates to:
  /// **'{who} let a notebook open in a browser'**
  String serverActWebOn(String who);

  /// Activity line: a notebook may no longer be read in a browser.
  ///
  /// In en, this message translates to:
  /// **'{who} stopped a notebook opening in a browser'**
  String serverActWebOff(String who);

  /// Activity line: when a share link stops working.
  ///
  /// In en, this message translates to:
  /// **'{who} changed when a link ends'**
  String serverActLinkEnds(String who);

  /// Activity line: a share link's passcode was set, changed or removed.
  ///
  /// In en, this message translates to:
  /// **'{who} changed a link’s passcode'**
  String serverActLinkPasscode(String who);

  /// Activity line: too many wrong passcodes on a share link.
  ///
  /// In en, this message translates to:
  /// **'A link was blocked after too many wrong passcodes'**
  String get serverActLinkBlocked;

  /// Activity line: the first time anyone opened a notebook's view link in a browser.
  ///
  /// In en, this message translates to:
  /// **'A notebook’s link was opened in a browser for the first time'**
  String get serverActLinkViewed;

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} renamed a notebook'**
  String serverActNotebookRename(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} archived a notebook'**
  String serverActNotebookArchive(String who);

  /// Activity line: an archived notebook is in use again.
  ///
  /// In en, this message translates to:
  /// **'{who} brought back a notebook'**
  String serverActNotebookBack(String who);

  /// Activity line: a notebook was put in a collection or taken out.
  ///
  /// In en, this message translates to:
  /// **'{who} moved a notebook to another collection'**
  String serverActNotebookMove(String who);

  /// Activity line: a team was put in a collection or taken out.
  ///
  /// In en, this message translates to:
  /// **'{who} moved a team to another collection'**
  String serverActTeamMove(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} made a team'**
  String serverActTeamCreate(String who);

  /// Activity line: a team's name, colour or how people join it.
  ///
  /// In en, this message translates to:
  /// **'{who} changed a team’s details'**
  String serverActTeamChange(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} archived a team'**
  String serverActTeamArchive(String who);

  /// Activity line: an archived team is in use again.
  ///
  /// In en, this message translates to:
  /// **'{who} brought back a team'**
  String serverActTeamBack(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} deleted a team'**
  String serverActTeamDelete(String who);

  /// Activity line: another person leads the team now.
  ///
  /// In en, this message translates to:
  /// **'{who} handed a team to someone else'**
  String serverActTeamHandover(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} added someone to a team'**
  String serverActTeamAdd(String who);

  /// Activity line: someone became a team lead or a member.
  ///
  /// In en, this message translates to:
  /// **'{who} changed someone’s role in a team'**
  String serverActTeamRole(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} removed someone from a team'**
  String serverActTeamRemove(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} left a team'**
  String serverActTeamLeave(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} made a collection'**
  String serverActCollectionCreate(String who);

  /// Activity line: a collection was renamed or moved.
  ///
  /// In en, this message translates to:
  /// **'{who} changed a collection'**
  String serverActCollectionChange(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} deleted a collection'**
  String serverActCollectionDelete(String who);

  /// Activity line: a person changed the name others see.
  ///
  /// In en, this message translates to:
  /// **'{who} changed their name'**
  String serverActRename(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} asked to join'**
  String serverActJoinAsk(String who);

  /// Activity line: someone who asked to join was not let in.
  ///
  /// In en, this message translates to:
  /// **'{who} declined someone who asked to join'**
  String serverActJoinDecline(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} paused a code'**
  String serverActCodePause(String who);

  /// Activity line: a paused code works again.
  ///
  /// In en, this message translates to:
  /// **'{who} turned a code back on'**
  String serverActCodeResume(String who);

  /// Activity line: an admin made a code that signs someone else in.
  ///
  /// In en, this message translates to:
  /// **'{who} made a sign-in code for someone'**
  String serverActCodePerson(String who);

  /// Activity line: a person made a code to add a device of their own.
  ///
  /// In en, this message translates to:
  /// **'{who} made a code to add a device'**
  String serverActCodeDevice(String who);

  /// Activity line: a change to an admin that another admin must agree to.
  ///
  /// In en, this message translates to:
  /// **'{who} asked another admin to agree to a change'**
  String serverActPropose(String who);

  /// Activity line: someone took back what they had asked another admin for.
  ///
  /// In en, this message translates to:
  /// **'{who} took back a request'**
  String serverActWithdraw(String who);

  /// Activity line: an admin agreed to a request and the server could not do it.
  ///
  /// In en, this message translates to:
  /// **'{who} agreed to a request but it did not work'**
  String serverActRequestFailed(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} set up the server'**
  String serverActSetup(String who);

  /// Activity line: someone used the server's recovery code to get back in as an admin.
  ///
  /// In en, this message translates to:
  /// **'The recovery code was used'**
  String get serverActRecovery;

  /// Activity line: the server was made from an archive of another one.
  ///
  /// In en, this message translates to:
  /// **'The server was restored from an archive'**
  String get serverActFromArchive;

  /// Activity line: going back to an earlier time kept every entry of this log.
  ///
  /// In en, this message translates to:
  /// **'This log was kept when the server went back'**
  String get serverActLogKept;

  /// Activity line: going back to an earlier time lost the later entries of this log.
  ///
  /// In en, this message translates to:
  /// **'Part of this log was lost when the server went back'**
  String get serverActLogNotKept;

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} started a server update'**
  String serverActUpdateStart(String who);

  /// Activity line: automatic updates were turned on, off or moved to another time.
  ///
  /// In en, this message translates to:
  /// **'{who} changed automatic updates'**
  String serverActUpdateAuto(String who);

  /// Activity line: a newer version is running.
  ///
  /// In en, this message translates to:
  /// **'The server was updated to {version}'**
  String serverActUpdated(String version);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'A server update did not work'**
  String get serverActUpdateFailed;

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} tried to restore a backup but it did not work'**
  String serverActRestoreFailed(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} signed in'**
  String serverActSignedIn(String who);

  /// Activity line: someone new joined by signing in with Google, Microsoft or their organisation.
  ///
  /// In en, this message translates to:
  /// **'{who} joined by signing in'**
  String serverActSignedInNew(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} added a way to sign in'**
  String serverActSigninLink(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} removed a way to sign in'**
  String serverActSigninUnlink(String who);

  /// Activity line: an organisation's own sign-in was set up or changed.
  ///
  /// In en, this message translates to:
  /// **'{who} changed the organisation’s own sign-in'**
  String serverActSigninCustom(String who);

  /// An activity line.
  ///
  /// In en, this message translates to:
  /// **'{who} turned off the organisation’s own sign-in'**
  String serverActSigninCustomOff(String who);

  /// Activity line: which organisations' people may join by signing in.
  ///
  /// In en, this message translates to:
  /// **'{who} changed which organisations join by signing in'**
  String serverActSigninOrgs(String who);

  /// Overview, Good line on a new server that has not made a backup yet. {time} is the time of day, e.g. 2am.
  ///
  /// In en, this message translates to:
  /// **'The first backup runs at {time}.'**
  String serverBackupFirst(String time);

  /// Heading on People, over the join code an organisation's admin gives to new people.
  ///
  /// In en, this message translates to:
  /// **'Invite people'**
  String get serverInviteHeading;

  /// Label under the number of people on a server's Overview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Person} other{People}}'**
  String serverOverviewPeople(int count);

  /// Error: the server is limiting requests and said how long to wait, in minutes.
  ///
  /// In en, this message translates to:
  /// **'The server is limiting requests. Try again in {minutes, plural, one{1 minute} other{{minutes} minutes}}.'**
  String serverErrBusyMinutes(int minutes);

  /// Error: the server is limiting requests and said how long to wait, in hours.
  ///
  /// In en, this message translates to:
  /// **'The server is limiting requests. Try again in {hours, plural, one{1 hour} other{{hours} hours}}.'**
  String serverErrBusyHours(int hours);

  /// Server sign-in page, admin: said when no organisation has been added yet.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get serverSignInOrgsNone;

  /// Organisations window, admin: button that shows the boxes for adding an organisation by its directory ID.
  ///
  /// In en, this message translates to:
  /// **'Add by ID'**
  String get serverSignInOrgsById;

  /// Organisations window, admin: label of the box for a Microsoft directory ID.
  ///
  /// In en, this message translates to:
  /// **'Directory ID'**
  String get serverSignInOrgsIdLabel;

  /// Organisations window, admin: label of the optional name box for an organisation.
  ///
  /// In en, this message translates to:
  /// **'Name, if you like'**
  String get serverSignInOrgsNameLabel;

  /// Organisations window, admin: removes an organisation from the list.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get serverSignInOrgsRemove;

  /// Server sign-in page, admin: row for connecting the server to the organisation's own Google or Microsoft app.
  ///
  /// In en, this message translates to:
  /// **'Your own Google or Microsoft app'**
  String get serverSignInApp;

  /// Server sign-in page, admin: said when no Google or Microsoft app is connected.
  ///
  /// In en, this message translates to:
  /// **'Not set up'**
  String get serverSignInAppOff;

  /// Organisations window, admin: adds the organisation whose directory ID was typed.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get serverSignInOrgsAddId;

  /// A clock time in the server's own time zone, said when the reader's clock is in another zone: 2am Sydney time.
  ///
  /// In en, this message translates to:
  /// **'{time} {place} time'**
  String serverTimeIn(String time, String place);

  /// Heading over the two ways a Docker server can be reached from outside: Cloudflare or Tailscale.
  ///
  /// In en, this message translates to:
  /// **'Reached through'**
  String get dkThrough;

  /// Under the Cloudflare choice of how a Docker server is reached.
  ///
  /// In en, this message translates to:
  /// **'At a web address you own on Cloudflare'**
  String get dkThroughCloudflareHint;

  /// Under the Tailscale choice of how a Docker server is reached.
  ///
  /// In en, this message translates to:
  /// **'At an address from Tailscale. You need a Tailscale account.'**
  String get dkThroughTailscaleHint;

  /// Title of the setup step that signs in to Tailscale.
  ///
  /// In en, this message translates to:
  /// **'Connect your Tailscale account'**
  String get tsTitle;

  /// On the Tailscale step, before signing in.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Tailscale in your browser. Use your own account and not one from work or a university.'**
  String get tsBody;

  /// Button that opens Tailscale's sign-in page in the browser.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Tailscale'**
  String get tsSignIn;

  /// Progress line while the server and Tailscale's program are downloaded and started.
  ///
  /// In en, this message translates to:
  /// **'Downloading the server and Tailscale'**
  String get tsGetting;

  /// Progress line after the sign-in page was opened.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your browser'**
  String get tsWaiting;

  /// Shown when the Tailscale network's admin has to approve new devices. {device} is the device's name there.
  ///
  /// In en, this message translates to:
  /// **'This Tailscale network approves each new device. Approve {device} there. This screen carries on by itself.'**
  String tsApproval(String device);

  /// Button that opens the Tailscale website.
  ///
  /// In en, this message translates to:
  /// **'Open Tailscale'**
  String get tsOpen;

  /// Said once signed in to Tailscale. {network} is the network's name, usually an email address.
  ///
  /// In en, this message translates to:
  /// **'Signed in to {network}'**
  String tsSignedIn(String network);

  /// Heading over what becomes reachable from the internet.
  ///
  /// In en, this message translates to:
  /// **'What becomes public'**
  String get tsPublicTitle;

  /// Under the server's new public address, before it is made public.
  ///
  /// In en, this message translates to:
  /// **'Anyone can open this address but only people you invite get in. Nothing else on this device can be reached. The address also appears in public lists of secure sites.'**
  String get tsPublicBody;

  /// Small print on the Tailscale step: its limits. Funnel is the name of the Tailscale feature used.
  ///
  /// In en, this message translates to:
  /// **'This uses Tailscale Funnel. Tailscale still calls it a beta and limits its speed. Their Personal plan is for non-commercial use only.'**
  String get tsPlan;

  /// Button that makes the server's address reachable from the internet.
  ///
  /// In en, this message translates to:
  /// **'Make public'**
  String get tsMakePublic;

  /// Shown after Tailscale's page to allow Funnel was opened in the browser.
  ///
  /// In en, this message translates to:
  /// **'Allow Funnel on the page in your browser. Only an owner or admin of the network can. This screen carries on by itself.'**
  String get tsAllow;

  /// Error: Tailscale gave no page where public access can be allowed.
  ///
  /// In en, this message translates to:
  /// **'This Tailscale network doesn’t allow public addresses. Ask its admin to turn on Funnel, or use another account.'**
  String get tsErrNoPage;

  /// Error: the address could not be made public.
  ///
  /// In en, this message translates to:
  /// **'Tailscale couldn’t make the address public. Nothing else was opened.'**
  String get tsErrOpen;

  /// Under the progress lines while the server is set up with Tailscale.
  ///
  /// In en, this message translates to:
  /// **'A new address can take up to 10 minutes to work.'**
  String get tsWorkingNote;

  /// On the finished screen: a step that stops Tailscale from signing the server out.
  ///
  /// In en, this message translates to:
  /// **'Keep it reachable'**
  String get tsEndsTitle;

  /// Why and how to turn off key expiry at Tailscale. {device} is the server's name there; Disable key expiry is the English name of Tailscale's menu item.
  ///
  /// In en, this message translates to:
  /// **'Tailscale signs the server out on {date}. In the menu beside {device} choose “Disable key expiry”.'**
  String tsEndsBody(String device, String date);
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
        'de',
        'en',
        'es',
        'fr',
        'it',
        'pt',
        'zh'
      ].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return LDe();
    case 'en':
      return LEn();
    case 'es':
      return LEs();
    case 'fr':
      return LFr();
    case 'it':
      return LIt();
    case 'pt':
      return LPt();
    case 'zh':
      return LZh();
  }

  throw FlutterError(
      'L.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
