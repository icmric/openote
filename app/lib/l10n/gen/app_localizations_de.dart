// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class LDe extends L {
  LDe([String locale = 'de']) : super(locale);

  @override
  String get drawSpace => 'Abstand';

  @override
  String get barToolSpace =>
      'Zieh nach unten oder zur Seite, um Platz zu schaffen. Zieh zurück, um ihn wieder zu entfernen.';

  @override
  String atomNewerVersion(String version) {
    return 'Erstellt mit Openote $version';
  }

  @override
  String get atomNewerVersionUnknown =>
      'Mit einer neueren Openote-Version erstellt';

  @override
  String get atomUpdateToView => 'Openote aktualisieren, um es anzuzeigen';

  @override
  String get barBackToEquation => 'Zurück zu den Gleichungswerkzeugen';

  @override
  String barBadgeCount(int count) {
    return '$count';
  }

  @override
  String barBold(String keys) {
    return 'Fett ($keys)';
  }

  @override
  String get barBulletList => 'Aufzählung';

  @override
  String get barCheckbox => 'Kästchen';

  @override
  String get barClickIntoTextBox => 'Klicke zuerst in ein Textfeld';

  @override
  String get barDueDateChange => 'Fälligkeitsdatum ändern';

  @override
  String get barDueDateClear => 'Fälligkeitsdatum entfernen';

  @override
  String get barDueDatePickerConfirm => 'Setzen';

  @override
  String get barDueDatePickerTitle => 'Fälligkeitsdatum';

  @override
  String get barDueDateSet => 'Fälligkeitsdatum';

  @override
  String get barEquationBadge => 'Formel';

  @override
  String get barEraserSplit => 'Radiert nur dort, wo du reibst';

  @override
  String get barEraserWhole => 'Radiert ganze Striche';

  @override
  String get barEscWhenDone => 'Drücke Esc, wenn du fertig bist';

  @override
  String get barExport => 'Exportieren';

  @override
  String get barExportCanvas => 'Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => 'Nur die Zeichnung (.inkml)';

  @override
  String get barExportPdfPicture => 'PDF (als Bild)';

  @override
  String get barExportPrint => 'Drucken';

  @override
  String get barFindOnPage => 'Auf der Seite suchen';

  @override
  String barFindOnPageTip(String keys) {
    return 'Auf der Seite suchen ($keys)';
  }

  @override
  String get barFontSizeDefault => 'Standard';

  @override
  String barFontSizePt(String size) {
    return '$size pt';
  }

  @override
  String get barHeading1 => 'Überschrift 1';

  @override
  String get barHighlight => 'Markieren';

  @override
  String get barInkColourTitle => 'Stiftfarbe';

  @override
  String get barInkHighlighterColourTitle => 'Markerfarbe';

  @override
  String get barInkMoreColours => 'Weitere Farben';

  @override
  String get barInkPickColour => 'Farbe von der Seite aufnehmen';

  @override
  String get barInkPickingHint =>
      'Klicke auf die Seite, um ihre Farbe aufzunehmen.';

  @override
  String get barInlineCode => 'Code im Text';

  @override
  String barItalic(String keys) {
    return 'Kursiv ($keys)';
  }

  @override
  String get barLassoHint =>
      'Zieh einen Kreis um eine Zeichnung, um sie auszuwählen';

  @override
  String get barNumberedList => 'Nummerierte Liste';

  @override
  String get barPageOverview => 'Seitenübersicht';

  @override
  String get barPlanner => 'Planer';

  @override
  String barPlannerOverdue(int count) {
    return 'Planer: $count für heute oder überfällig';
  }

  @override
  String barPlannerToday(int count) {
    return 'Planer: $count für heute';
  }

  @override
  String get barQuote => 'Zitat';

  @override
  String barRedo(String keys) {
    return 'Wiederholen ($keys)';
  }

  @override
  String barRemindersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen',
      one: '1 Erinnerung',
    );
    return '$_temp0 warten';
  }

  @override
  String barSaveFailed(String reason) {
    return 'Die Datei ließ sich nicht speichern. $reason';
  }

  @override
  String get barSettings => 'Einstellungen';

  @override
  String get barStrikethrough => 'Durchgestrichen';

  @override
  String get barStudy => 'Wiederholen';

  @override
  String barStudyDue(int due, int total, String countdown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Karteikarten',
      one: '1 Karteikarte',
    );
    return '$due von $_temp0 in diesem Abschnitt fällig$countdown';
  }

  @override
  String get barStudyEmpty =>
      'Markiere eine Zeile als Frage oder Definition, um Karteikarten zu erstellen';

  @override
  String barStudyDeadlineCountdown(String when) {
    return ' · Frist $when';
  }

  @override
  String get barTabDraw => 'Zeichnen';

  @override
  String get barTabHome => 'Start';

  @override
  String get barTabInsert => 'Einfügen';

  @override
  String get barTabPage => 'Seite';

  @override
  String get barTagLine => 'Diese Zeile markieren';

  @override
  String barTagged(String tags) {
    return 'Markiert: $tags';
  }

  @override
  String get barTextColour => 'Textfarbe';

  @override
  String get barTextFont => 'Schriftart';

  @override
  String get barTextSize => 'Schriftgröße';

  @override
  String get barToolEraser => 'Radierer (E)';

  @override
  String get barToolHighlighter => 'Textmarker (H)';

  @override
  String get barToolLasso => 'Lasso';

  @override
  String get barToolPen => 'Stift (P)';

  @override
  String get barToolSelect => 'Auswählen (V)';

  @override
  String get barToolText => 'Text (T)';

  @override
  String barUnderline(String keys) {
    return 'Unterstrichen ($keys)';
  }

  @override
  String barUndo(String keys) {
    return 'Rückgängig ($keys)';
  }

  @override
  String canvasDeleteSelection(String keys) {
    return 'Löschen ($keys)';
  }

  @override
  String canvasGroupSelection(String keys) {
    return 'Gruppieren ($keys)';
  }

  @override
  String canvasUngroupSelection(String keys) {
    return 'Gruppierung aufheben ($keys)';
  }

  @override
  String get commandNotInDemo => 'Nicht in der Web-Demo';

  @override
  String get commonBack => 'Zurück';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonClose => 'Schließen';

  @override
  String get commonCopy => 'Kopieren';

  @override
  String get commonDetailsAdvanced => 'Details (für Fortgeschrittene)';

  @override
  String get commonDone => 'Fertig';

  @override
  String get commonNext => 'Weiter';

  @override
  String get commonOff => 'Aus';

  @override
  String get commonOn => 'Ein';

  @override
  String get commonOpen => 'Öffnen';

  @override
  String get commonSkip => 'Überspringen';

  @override
  String importBringingIn(String name, int done, int total) {
    return '„$name“ wird importiert: $done von $total Seiten…';
  }

  @override
  String get importCancelledLabel => 'Import abgebrochen.';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten importiert.',
      one: '1 Seite importiert.',
    );
    return '$_temp0';
  }

  @override
  String importDoneButLost(int count, String detail) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten importiert. Nicht importiert: $detail.',
      one: '1 Seite importiert. Nicht importiert: $detail.',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => 'Dieses Notizbuch hat keine Seiten.';

  @override
  String get importFailedGeneric =>
      'Dieses Notizbuch ließ sich nicht importieren.';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten zu importieren. Los geht’s…',
      one: '1 Seite zu importieren. Los geht’s…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Abschnitte gefunden. Werden geprüft…',
      one: '1 Abschnitt gefunden. Wird geprüft…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => 'Notizbuch wird geprüft…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Etwas ist schiefgegangen. $count Seiten sind da, und Openote holt den Rest später.',
      one:
          'Etwas ist schiefgegangen. 1 Seite ist da, und Openote holt den Rest später.',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$detail $count Seiten sind da. Openote holt den Rest später.',
      one: '$detail 1 Seite ist da. Openote holt den Rest später.',
    );
    return '$_temp0';
  }

  @override
  String get importReading => 'Notizbuch wird gelesen…';

  @override
  String get importSigningIn => 'Anmeldung bei OneNote…';

  @override
  String importStoppedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Gestoppt. $count Seiten wurden importiert. Du kannst später fertig machen.',
      one:
          'Gestoppt. 1 Seite wurde importiert. Du kannst später fertig machen.',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => 'Wird angehalten…';

  @override
  String importThrottled(int seconds) {
    return 'Microsoft hat Openote gebeten, langsamer zu machen. Weiter in $seconds s.';
  }

  @override
  String get importThrottledSoon =>
      'Microsoft hat Openote gebeten, langsamer zu machen. Gleich geht es weiter.';

  @override
  String importWritingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten werden importiert…',
      one: '1 Seite wird importiert…',
    );
    return '$_temp0';
  }

  @override
  String importWritingSection(String name) {
    return '„$name\" wird importiert…';
  }

  @override
  String get insertBoard => 'Board';

  @override
  String get insertBoardTip => 'Spalten mit Karten, die du weiterschiebst';

  @override
  String get insertCode => 'Code';

  @override
  String get insertEquation => 'Formel';

  @override
  String get insertFile => 'Datei';

  @override
  String get insertFlashcardItem => 'Karteikarte';

  @override
  String get insertGroupImport => 'Importieren';

  @override
  String get insertGroupLinkUp => 'Links';

  @override
  String get insertGroupWrite => 'Schreiben';

  @override
  String get insertLinkToPage => 'Mit einer Seite verknüpfen';

  @override
  String get insertPageLink => 'Link';

  @override
  String get insertPageWindow => 'Fenster';

  @override
  String get insertPdfAsCard => 'In einer Pop-up-Anzeige';

  @override
  String get insertPdfAsCardTip =>
      'Legt eine kleine Schaltfläche auf die Seite. Ein Klick öffnet das PDF in Openotes eigener Anzeige, über deinen Notizen.';

  @override
  String get insertPdfFailed => 'Die PDF ließ sich nicht importieren.';

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten importiert',
      one: '1 Seite importiert',
    );
    return '$_temp0$where. Schreib mit dem Stift darauf und durchsuche ihren Text.';
  }

  @override
  String get insertPdfOntoThisPage => ' auf diese Seite';

  @override
  String get insertPdfPerPage => 'Jede auf einer eigenen Seite';

  @override
  String get insertPdfPrintout => 'Ausdruck auf dieser Seite';

  @override
  String get insertPdfSlides => 'PDF';

  @override
  String get insertPdfUnreadable => 'Die PDF ließ sich nicht lesen.';

  @override
  String get insertPickImages => 'Bilder';

  @override
  String get insertPickTables => 'Tabellen';

  @override
  String get insertPickVideo => 'Video und Audio';

  @override
  String get insertPicture => 'Bild';

  @override
  String get insertTable => 'Tabelle';

  @override
  String get insertTableFromFile => 'Aus einer Datei';

  @override
  String get insertTableFromFileTip => 'CSV oder Excel';

  @override
  String get insertVideo => 'Video';

  @override
  String get insertVideoTip => 'Eine Aufnahme oder irgendein Weblink';

  @override
  String mathSemanticLabel(String latex) {
    return 'Formel: $latex';
  }

  @override
  String get navBinEmpty => 'Nichts gelöscht.';

  @override
  String navBinRetention(int days) {
    return 'Einträge werden nach $days Tagen endgültig gelöscht.';
  }

  @override
  String get navColour => 'Farbe';

  @override
  String get navComingUp => 'Demnächst';

  @override
  String navDeleteForeverTitle(String title) {
    return '„$title“ endgültig löschen?';
  }

  @override
  String get navDeletePermanently => 'Endgültig löschen';

  @override
  String get navSectionsHeader => 'Abschnitte';

  @override
  String get navNewSectionOrGroup => 'Neuer Abschnitt oder Gruppe';

  @override
  String get dropMoveAbove => 'Darüber einfügen';

  @override
  String get dropMoveBelow => 'Darunter einfügen';

  @override
  String get dropGroupTogether => 'Zusammen gruppieren';

  @override
  String get dropMoveIntoGroup => 'In die Gruppe verschieben';

  @override
  String get dropMoveToSection => 'In Abschnitt verschieben';

  @override
  String get navBinEmptyAction => 'Leeren';

  @override
  String get navBinEmptyTitle => 'Papierkorb leeren?';

  @override
  String get navBinEmptyBody =>
      'Alles darin wird endgültig gelöscht. Das lässt sich nicht rückgängig machen.';

  @override
  String get navBinEmptySharedNote =>
      'Notizbücher in einem Cloud-Ordner werden nur von diesem Gerät entfernt.';

  @override
  String get navBinDeleteOneBody => 'Das lässt sich nicht rückgängig machen.';

  @override
  String get navBinKeepsCloudCopy =>
      'Es liegt in einem Cloud-Ordner, daher behalten deine anderen Geräte ihre Kopie.';

  @override
  String get navBinDeleteNotebookBody =>
      'Alle Seiten darin werden mitgelöscht. Das lässt sich nicht rückgängig machen.';

  @override
  String get navBinKindPage => 'Seite';

  @override
  String get navBinKindSection => 'Abschnitt';

  @override
  String get navBinKindGroup => 'Gruppe';

  @override
  String get navBinKindNotebook => 'Notizbuch';

  @override
  String navBinItemLine(String kind, String when) {
    return '$kind · $when';
  }

  @override
  String get reviewTitle => 'Prüfen';

  @override
  String reviewChip(int count) {
    return '$count zu prüfen';
  }

  @override
  String get reviewChecking => 'Wird geprüft…';

  @override
  String fixNoticeRevert(String word) {
    return '„$word“ wiederherstellen';
  }

  @override
  String reviewSubtitle(int count, String language) {
    return 'Auf dieser Seite · $count zu prüfen · $language';
  }

  @override
  String get reviewSpelling => 'Rechtschreibung';

  @override
  String get reviewGrammar => 'Grammatik';

  @override
  String get reviewPunctuation => 'Zeichensetzung';

  @override
  String get reviewFixAll => 'Alle korrigieren';

  @override
  String get reviewAccept => 'Übernehmen';

  @override
  String get reviewIgnore => 'Ignorieren';

  @override
  String get reviewAddToDictionary => 'Zum Wörterbuch hinzufügen';

  @override
  String get reviewNotInDictionary => 'Nicht im Wörterbuch';

  @override
  String get reviewRemove => 'Entfernen';

  @override
  String get reviewAllClear => 'Nichts zu prüfen.';

  @override
  String reviewFixedSpelling(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rechtschreibfehler korrigiert.',
      one: '1 Rechtschreibfehler korrigiert.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedGrammar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Grammatikfehler korrigiert.',
      one: '1 Grammatikfehler korrigiert.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedPunctuation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeichensetzungsfehler korrigiert.',
      one: '1 Zeichensetzungsfehler korrigiert.',
    );
    return '$_temp0';
  }

  @override
  String get navHideSections => 'Abschnitte ausblenden';

  @override
  String get navRecent => 'Zuletzt';

  @override
  String get navFavourites => 'Favoriten';

  @override
  String get navHomeEmpty =>
      'Hier erscheinen Seiten, die du öffnest. Über das Menü einer Seite kommt sie zu den Favoriten.';

  @override
  String get navRecentTip => 'Zuletzt geöffnete Seiten und Favoriten';

  @override
  String get navLinkCopied => 'Link kopiert.';

  @override
  String navLockedCannotDelete(String title) {
    return '„$title“ ist gesperrt. Entferne zuerst das Passwort.';
  }

  @override
  String get navMenuAddFavourite => 'Zu den Favoriten';

  @override
  String get navMenuCopyLink => 'Link kopieren';

  @override
  String get navMenuDuplicate => 'Duplizieren';

  @override
  String get navMenuMakeSubpage => 'Zur Unterseite machen';

  @override
  String get navMenuMoveBackOut => 'Eine Ebene höher';

  @override
  String get navMenuMoveDown => 'Nach unten';

  @override
  String get navMenuMoveToGroup => 'In Gruppe verschieben';

  @override
  String get navMenuMoveUp => 'Nach oben';

  @override
  String get navMenuNewPage => 'Neue Seite';

  @override
  String get navMenuPrint => 'Drucken';

  @override
  String get navMenuPrintSection => 'Abschnitt drucken';

  @override
  String get navMenuRemoveDeadline => 'Frist entfernen';

  @override
  String get navMenuRemoveFavourite => 'Aus den Favoriten entfernen';

  @override
  String get navMenuRemovePasscode => 'Passwort entfernen';

  @override
  String get navMenuRename => 'Umbenennen';

  @override
  String get navMenuSetDeadline => 'Frist festlegen';

  @override
  String get navMenuSortAZ => 'Nach Name sortieren';

  @override
  String get navMenuSortEdited => 'Nach letzter Änderung sortieren';

  @override
  String navNewPageIn(String section) {
    return 'Neue Seite in $section';
  }

  @override
  String get navNewSection => 'Neuer Abschnitt';

  @override
  String get navNewSectionGroup => 'Neue Gruppe';

  @override
  String get navNoGroupTopLevel => 'Keine Gruppe';

  @override
  String navNoMatches(String query) {
    return 'Keine Treffer für „$query“';
  }

  @override
  String get navNoPages => 'Noch keine Seiten';

  @override
  String get navNoSections => 'Noch keine Abschnitte';

  @override
  String get navOpen => 'Öffnen';

  @override
  String get navSeeAll => 'Alle ansehen';

  @override
  String navPasscodeRemoved(String title) {
    return 'Passwort von „$title“ entfernt.';
  }

  @override
  String get navRecycleBin => 'Papierkorb';

  @override
  String get navRestore => 'Wiederherstellen';

  @override
  String get navSearchHint => 'Suchen';

  @override
  String get navShowSections => 'Abschnitte einblenden';

  @override
  String get navUndo => 'Rückgängig';

  @override
  String navMovedToBin(String title) {
    return '„$title“ wurde in den Papierkorb verschoben.';
  }

  @override
  String get navUntitled => 'Ohne Titel';

  @override
  String get defaultNotebookName => 'Mein Notizbuch';

  @override
  String defaultSectionName(int number) {
    return 'Abschnitt $number';
  }

  @override
  String defaultGroupName(int number) {
    return 'Gruppe $number';
  }

  @override
  String get defaultPageName => 'Unbenannte Seite';

  @override
  String defaultCopyName(String name) {
    return '$name (Kopie)';
  }

  @override
  String nbCheckingPageProgress(int done, int total) {
    return 'Seite $done von $total wird geprüft…';
  }

  @override
  String get nbCheckingPages => 'Seiten werden geprüft…';

  @override
  String get nbRemoveFromComputer => 'Von diesem Gerät entfernen';

  @override
  String get nbDeleteEverywhere => 'Überall löschen';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return '„$title“ überall löschen?';
  }

  @override
  String get nbDeleteEverywhereBody =>
      'Es wird aus dem Cloud-Ordner und von jedem Gerät gelöscht, das ihn nutzt. Das lässt sich nicht rückgängig machen.';

  @override
  String nbRemoveSharedTitle(String title) {
    return '„$title“ von diesem Gerät entfernen?';
  }

  @override
  String get nbCreate => 'Erstellen';

  @override
  String get nbDuplicate => 'Duplizieren';

  @override
  String nbDuplicateGroup(int copies, String title, String size) {
    return '„$title“ · $copies Kopien · $size freizugeben';
  }

  @override
  String get nbDuplicates => 'Mögliche Doppelte';

  @override
  String get nbDuplicatesHint =>
      'Diese haben denselben Namen und dieselbe Seitenzahl. Behalte das größte, denn ein kleineres kann ein unvollständiger Import sein.';

  @override
  String get nbImportBusy => 'Es läuft schon ein Import — immer nur einer.';

  @override
  String get nbImportGit => 'Git-Adresse';

  @override
  String get nbImportMarkdown => 'Markdown-Ordner';

  @override
  String get nbImportStarted =>
      'Import läuft im Hintergrund — arbeite weiter; die Karte in der Ecke meldet sich, wenn er fertig ist.';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return '$what aus OneNote importiert.$strokeNote';
  }

  @override
  String nbImportedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten importiert',
      one: '1 Seite importiert',
    );
    return '$_temp0';
  }

  @override
  String nbImportedPagesProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten importiert…',
      one: '1 Seite importiert…',
    );
    return '$_temp0';
  }

  @override
  String get nbMoveToBin => 'In den Papierkorb';

  @override
  String get nbNameHint => 'Name des Notizbuchs';

  @override
  String get nbNewTitle => 'Neues Notizbuch';

  @override
  String get nbNoMarkdown =>
      'In diesem Ordner wurden keine Markdown-Dateien gefunden.';

  @override
  String get nbNothingToRepair => 'Nichts zu reparieren.';

  @override
  String get nbOneFileEmpty =>
      'Aus dieser .one-Datei konnte nichts gelesen werden.';

  @override
  String get nbOnePkgFileType => 'OneNote-Notizbuchpaket';

  @override
  String nbReadFileFailed(String reason) {
    return 'Diese Datei konnte nicht gelesen werden: $reason';
  }

  @override
  String nbReadFolderFailed(String reason) {
    return 'Dieser Ordner konnte nicht importiert werden: $reason';
  }

  @override
  String get nbReadingFolder => 'Ordner wird gelesen…';

  @override
  String get nbRename => 'Umbenennen';

  @override
  String nbRepairFailed(String reason) {
    return 'Reparatur fehlgeschlagen: $reason';
  }

  @override
  String nbRepaired(String boxes, String pages) {
    return '$boxes auf $pages repariert.';
  }

  @override
  String nbRepairedBoxes(int blocks) {
    String _temp0 = intl.Intl.pluralLogic(
      blocks,
      locale: localeName,
      other: '$blocks Felder',
      one: '1 Feld',
    );
    return '$_temp0';
  }

  @override
  String nbRepairedPages(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages Seiten',
      one: '1 Seite',
    );
    return '$_temp0';
  }

  @override
  String get nbTitle => 'Notizbücher';

  @override
  String get objectRowCharacters => 'Zeichen';

  @override
  String get objectRowCharactersNoSpaces => 'Ohne Leerzeichen';

  @override
  String get objectRowLandscape => 'Querformat';

  @override
  String objectRowMinutes(int n) {
    return '$n Min.';
  }

  @override
  String get objectRowPaperSize => 'Papierformat';

  @override
  String get objectRowReadingTime => 'Lesezeit';

  @override
  String get objectRowSnapOff => 'Am Raster ausrichten: aus';

  @override
  String get objectRowSnapOn => 'Am Raster ausrichten: an';

  @override
  String get objectRowWordCount => 'Wortanzahl';

  @override
  String objectRowWordTally(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted Wörter',
      one: '1 Wort',
      zero: 'keine Wörter',
    );
    return '$_temp0';
  }

  @override
  String get objectRowWords => 'Wörter';

  @override
  String get objectRowZoomFit => 'Einpassen';

  @override
  String objectRowZoomIn(String keys) {
    return 'Vergrößern ($keys)';
  }

  @override
  String objectRowZoomOut(String keys) {
    return 'Verkleinern ($keys)';
  }

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent %';
  }

  @override
  String objectRowZoomReset(String keys) {
    return 'Zoom zurücksetzen ($keys)';
  }

  @override
  String get onboardingCloudAction => 'Anmelden';

  @override
  String get onboardingCloudBody =>
      'Wähle eine exportierte Datei oder melde dich bei Microsoft an.';

  @override
  String get onboardingCloudTitle => 'Aus OneNote importieren';

  @override
  String get onboardingFreshAction => 'Erstellen';

  @override
  String get onboardingFreshBody =>
      'Ein leeres Notizbuch. Du kannst später Notizen importieren.';

  @override
  String get onboardingFreshTitle => 'Neues Notizbuch';

  @override
  String get onboardingImportDone => 'Dein Notizbuch ist fertig';

  @override
  String get onboardingImportRunning =>
      'Mach ruhig weiter. Die Karte in der Ecke zeigt an, wann es fertig ist.';

  @override
  String onboardingImportingFile(String fileName) {
    return '$fileName wird importiert';
  }

  @override
  String get onboardingNoNativeCore =>
      'Diese Openote-Version kann keine OneNote-Dateien importieren.';

  @override
  String get onboardingOneNoteAction => 'Datei wählen';

  @override
  String get onboardingOnePkgFileType => 'OneNote-Notizbuchpaket';

  @override
  String get onboardingOpenFailed => 'Das Notizbuch ließ sich nicht öffnen.';

  @override
  String get onboardingReadFailed => 'Diese Datei ließ sich nicht lesen.';

  @override
  String get onboardingStartWriting => 'Los schreiben';

  @override
  String get onboardingStep1Body =>
      'Klicke irgendwo hin und tippe los. Verschiebe ein Feld an seiner oberen Leiste und ziehe Bilder hinein.';

  @override
  String get onboardingStep1Title => 'Schreib überall';

  @override
  String onboardingStep2Body(String keys) {
    return 'Drücke $keys für eine Formel, und aus 1/2 wird ein Bruch. Zeichne mit Stift, Finger oder Maus über den Tab „Zeichnen“.';
  }

  @override
  String get onboardingStep2Title => 'Formeln und Zeichnen';

  @override
  String get onboardingStep3Body =>
      'Jedes Notizbuch ist ein Ordner in einem offenen Format. Ein Konto brauchst du nicht. Lege es in einen Cloud-Ordner, um es auf deinen anderen Geräten zu nutzen.';

  @override
  String get onboardingStep3Title => 'Deine Notizen gehören dir';

  @override
  String get onboardingSyncAction => 'Einrichten';

  @override
  String get onboardingSyncBodyAlso =>
      'Nichts davon? Dann wähle den Ordner selbst.';

  @override
  String get onboardingSyncBodyFirst =>
      'Google Drive, OneDrive, iCloud, Dropbox, Syncthing oder GitHub.';

  @override
  String get onboardingSyncTitle => 'Mit einem anderen Gerät abgleichen';

  @override
  String get oneNoteCloudContinue => 'Mit Microsoft fortfahren';

  @override
  String get oneNoteCloudEmpty => 'Keine Notizbücher in diesem Konto.';

  @override
  String get oneNoteCloudLoading => 'Deine Notizbücher werden gesucht…';

  @override
  String get oneNoteCloudOther => 'Ein anderes Konto verwenden';

  @override
  String get oneNoteCloudSignIn => 'Bei Microsoft anmelden';

  @override
  String get oneNoteCloudSigningIn => 'Warten auf deinen Browser…';

  @override
  String get oneNoteCloudTitle => 'Aus OneNote importieren';

  @override
  String get oneNoteFileBody =>
      'Ohne Anmeldung. Exportiere zuerst ein Notizbuch oder einen Abschnitt mit OneNote unter Windows.';

  @override
  String get oneNoteFileTitle => 'Eine exportierte Datei verwenden';

  @override
  String get oneNotePickTitle => 'Welche Notizbücher?';

  @override
  String get oneNoteSignInBody =>
      'Funktioniert mit einem privaten Microsoft-Konto.';

  @override
  String get penButtonEraser => 'Radierer';

  @override
  String get penButtonLasso => 'Lasso';

  @override
  String get penButtonNothing => 'Nichts';

  @override
  String get penButtonSelect => 'Auswählen';

  @override
  String get settingsAbout => 'Über';

  @override
  String get settingsAi => 'KI-Zugriff';

  @override
  String get settingsAiOff =>
      'Aus. Verbinde Claude oder einen anderen KI-Helfer.';

  @override
  String get settingsAiOn =>
      'An. KI-Helfer auf diesem Gerät können deine Notizen lesen.';

  @override
  String get settingsAppearance => 'Darstellung';

  @override
  String get settingsCheckUpdates => 'Nach Updates suchen';

  @override
  String get settingsConnections => 'Verbindungen';

  @override
  String get settingsDiagnostics => 'Diagnose';

  @override
  String get settingsHelp => 'Hilfe';

  @override
  String get settingsUiScale => 'Größe der Oberfläche';

  @override
  String get settingsUiScaleHint =>
      'Macht das ganze Fenster größer oder kleiner.';

  @override
  String settingsUiScaleLimited(String size) {
    return 'Angezeigt mit $size: Dieses Fenster ist für mehr zu klein.';
  }

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get settingsLanguageAuto => 'Systemstandard';

  @override
  String get settingsLanguageContribute =>
      'Wie man eine Sprache hinzufügt oder verbessert';

  @override
  String get settingsPenAndTouch => 'Stift und Touch';

  @override
  String get settingsPenButton => 'Die Seitentaste des Stifts';

  @override
  String get settingsPenButtonHint =>
      'Das Werkzeug, solange du sie gedrückt hältst.';

  @override
  String get settingsHoldToErase => 'Zum Radieren stillhalten';

  @override
  String get settingsHoldToEraseHint => 'Er radiert, bis du den Stift anhebst.';

  @override
  String get settingsScribbleToErase => 'Kritzeln zum Radieren';

  @override
  String get settingsScribbleToEraseHint =>
      'Kritzle über Geschriebenes, um es zu radieren.';

  @override
  String get settingsPenTest => 'Stift- und Berührungstest';

  @override
  String get settingsPenTestHint => 'Was dein Stift und seine Tasten melden.';

  @override
  String get settingsShortcuts => 'Tastenkürzel';

  @override
  String get settingsReportProblem => 'Problem melden oder Idee teilen';

  @override
  String get settingsReportProblemHint =>
      'Öffnet GitHub. Ein kostenloses GitHub-Konto ist nötig.';

  @override
  String get settingsContact => 'Kontakt';

  @override
  String get settingsContactHint =>
      'E-Mail an info@openote.org. Öffnet dein Mailprogramm.';

  @override
  String get settingsSpellCheck => 'Rechtschreibprüfung';

  @override
  String get appearanceNightInk => 'Nachttinte';

  @override
  String get appearanceMidnight => 'Mitternacht';

  @override
  String get appearanceHighContrast => 'Hoher Kontrast';

  @override
  String get settingsMatchComputer => 'Wie mein Gerät';

  @override
  String get settingsMatchComputerHint =>
      'Hell oder dunkel, passend zu deinem Gerät.';

  @override
  String get settingsWhenLight => 'Wenn mein Gerät hell ist';

  @override
  String get settingsWhenDark => 'Wenn mein Gerät dunkel ist';

  @override
  String get settingsThemeGallery => 'Designs';

  @override
  String settingsThemeFollowingLight(String name) {
    return 'Dein Gerät ist gerade hell, deshalb zeigt Openote $name.';
  }

  @override
  String settingsThemeFollowingDark(String name) {
    return 'Dein Gerät ist gerade dunkel, deshalb zeigt Openote $name.';
  }

  @override
  String get settingsFestive => 'Saisonale Dekoration';

  @override
  String get settingsThemeDark => 'Dunkel';

  @override
  String get settingsThemeLight => 'Hell';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsTouchDrawing => 'Mit dem Finger zeichnen';

  @override
  String get settingsTouchDrawingHint =>
      'Zwei Finger verschieben und zoomen immer.';

  @override
  String settingsUpToDate(String version) {
    return 'Du bist auf dem neuesten Stand ($version).';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => 'Einführung';

  @override
  String get settingsWelcomeTourHint => 'Eine kurze Tour durch Openote.';

  @override
  String get settingsWhatsNew => 'Neuerungen';

  @override
  String get settingsWriting => 'Schreiben und Zeichnen';

  @override
  String get shellAlreadyUpToDate => 'Auf dem neuesten Stand.';

  @override
  String shellCloseEsc(String keys) {
    return 'Schließen ($keys)';
  }

  @override
  String get shellCreateFirstPage => 'Neue Seite';

  @override
  String get shellDemoNothingSaved => 'Demo. Es wird nichts gespeichert.';

  @override
  String get shellEmptyBody =>
      'Alles, was du hier machst, bleibt auf deinem Gerät,\nin einem offenen Format, das dir gehört.';

  @override
  String get shellEmptyTitle => 'Noch keine Seiten';

  @override
  String get shellHeadingsHint =>
      'Beginne eine Zeile mit #, um eine Überschrift zu erstellen.';

  @override
  String get shellLinkedFrom => 'Verlinkt von';

  @override
  String get shellLinksTo => 'Verweist auf';

  @override
  String shellNextMatch(String keys) {
    return 'Nächster Treffer ($keys)';
  }

  @override
  String get shellNoBacklinks => 'Noch verweist keine Seite hierher.';

  @override
  String get shellNoHeadings => 'Auf dieser Seite gibt es keine Überschriften.';

  @override
  String get shellNoLinks => 'Diese Seite verweist noch nirgendwohin.';

  @override
  String get shellNoMatches => 'Keine Treffer';

  @override
  String get shellNoTags =>
      'In diesem Notizbuch gibt es noch keine Markierungen.';

  @override
  String get shellNothingReplaced => 'Nichts ersetzt.';

  @override
  String shellPreviousMatch(String keys) {
    return 'Vorheriger Treffer ($keys)';
  }

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen empfangen.',
      one: '1 Änderung empfangen.',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => 'Ersetzen';

  @override
  String get shellReplaceAll => 'Alle ersetzen';

  @override
  String get shellReplaceWith => 'Ersetzen durch';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Treffer ersetzt.',
      one: '1 Treffer ersetzt.',
    );
    return '$_temp0';
  }

  @override
  String get shellChangesSaved => 'Änderungen gespeichert';

  @override
  String get shellSaving => 'Wird gespeichert…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag  ($count)';
  }

  @override
  String get shellTagsHint =>
      'Markiere eine Zeile, um sie wiederzufinden, mit ihr zu lernen oder ihr ein Fälligkeitsdatum zu geben.';

  @override
  String get shellUnlock => 'Entsperren';

  @override
  String get tableColumnLeft => 'Spalte links einfügen';

  @override
  String get tableColumnRight => 'Spalte rechts einfügen';

  @override
  String get tableDeleteColumn => 'Spalte löschen';

  @override
  String get tableDeleteRow => 'Zeile löschen';

  @override
  String get tableRowAbove => 'Zeile oberhalb einfügen';

  @override
  String get tableRowBelow => 'Zeile unterhalb einfügen';

  @override
  String get tagContact => 'Kontakt';

  @override
  String get tagCritical => 'Dringend';

  @override
  String get tagCustom => 'Markierung';

  @override
  String get tagDefinition => 'Definition';

  @override
  String get tagIdea => 'Idee';

  @override
  String get tagImportant => 'Wichtig';

  @override
  String get tagQuestion => 'Frage';

  @override
  String get tagRemember => 'Merken';

  @override
  String get tagTodo => 'Aufgabe';

  @override
  String get touchDrawAlways => 'Immer';

  @override
  String get touchDrawAuto => 'Automatisch';

  @override
  String get touchDrawNever => 'Nie';

  @override
  String updateAvailable(String version) {
    return 'Openote $version ist verfügbar';
  }

  @override
  String updateYouHave(String version) {
    return 'Du hast $version.';
  }

  @override
  String get updateDownloading => 'Wird heruntergeladen…';

  @override
  String updateDownloadingPercent(int percent) {
    return 'Wird heruntergeladen… $percent %';
  }

  @override
  String get updateWillRestart =>
      'Deine Notizen werden zuerst gespeichert. Dann schließt sich Openote, aktualisiert sich und öffnet sich wieder.';

  @override
  String get updateInstallYourself =>
      'Lade es herunter und installiere es selbst.';

  @override
  String get updateNotNow => 'Nicht jetzt';

  @override
  String get updateNow => 'Jetzt aktualisieren';

  @override
  String get updateDownload => 'Herunterladen';

  @override
  String get settingsGrammarCheck => 'Grammatik prüfen';

  @override
  String get settingsAutoCorrect => 'Kleine Tippfehler korrigieren';

  @override
  String get settingsAutoCapitalize => 'Satzanfänge großschreiben';

  @override
  String get settingsSpellLanguage => 'Sprache der Rechtschreibung';

  @override
  String get settingsSpellLanguageSystem => 'Systemstandard';

  @override
  String get settingsSpellLanguageOther => 'Andere Sprache (nicht geprüft)';

  @override
  String get settingsEnglishAU => 'Englisch (Australien)';

  @override
  String get settingsEnglishGB => 'Englisch (Vereinigtes Königreich)';

  @override
  String get settingsEnglishUS => 'Englisch (USA)';

  @override
  String get settingsEnglishCA => 'Englisch (Kanada)';

  @override
  String get settingsEnglishIN => 'Englisch (Indien)';

  @override
  String get settingsWritingEnglishOnly =>
      'Grammatik, Tippfehlerkorrektur und Großschreibung funktionieren nur auf Englisch.';

  @override
  String get barTabWrite => 'Schreiben';

  @override
  String get insertNotYet => 'Noch nicht';

  @override
  String get barHideKeyboard => 'Tastatur ausblenden';

  @override
  String get pageSheetBlank => 'Leer';

  @override
  String get pageSheetGrid => 'Raster';

  @override
  String get pageSheetDots => 'Punkte';

  @override
  String get pageSheetRuled => 'Liniert';

  @override
  String get pageSheetPaper => 'Papier';

  @override
  String get pageSheetCanvas => 'Leinwand';

  @override
  String get pageSheetSnap => 'Einrasten';

  @override
  String get pageSheetFit => 'Einpassen';

  @override
  String get navOpening => 'Notizbuch wird geöffnet…';

  @override
  String get openFolderTitle => 'Aus Ordner öffnen';

  @override
  String get openFolderBody =>
      'Wähle den Ordner mit deinen Notizbüchern, zum Beispiel einen in Google Drive, OneDrive oder Dropbox.';

  @override
  String get openFolderChoose => 'Ordner wählen';

  @override
  String get openFolderNone =>
      'Dort sind keine Notizbücher. Wähle den Ordner, der sie enthält, oder den Ordner eines Notizbuchs (Endung .onotebook).';

  @override
  String get openFolderLooking => 'Notizbücher werden gesucht…';

  @override
  String get openFolderReading => 'Notizen werden gelesen…';

  @override
  String get openFolderOpened =>
      'Geöffnet. Bilder werden geladen, wenn du zu ihnen kommst.';

  @override
  String get openFolderUnreadable =>
      'Der Ordner ließ sich nicht lesen. Wähle ihn erneut und erlaube den Zugriff.';

  @override
  String get openFolderNotNotebook =>
      'Dieser Ordner ist kein Notizbuch. Wähle einen mit der Endung .onotebook.';

  @override
  String openFolderReadFailed(String reason) {
    return 'Das Notizbuch ließ sich nicht lesen. $reason';
  }

  @override
  String get openNoticeNotFound => 'Notizbuch nicht gefunden';

  @override
  String get openNoticeNotNotebook => 'Kein Notizbuch';

  @override
  String get openNoticeAdded => 'Notizbuch hinzugefügt';

  @override
  String get openNoticeFailed => 'Notizbuch nicht geöffnet';

  @override
  String get openNoticeUntouched =>
      'Deine anderen Notizbücher sind unverändert.';

  @override
  String openMissing(String title) {
    return '„$title“ ließ sich nicht öffnen, weil die Arbeitsdatei fehlt. Liegt sie auf einem Laufwerk oder USB-Stick, schließe ihn an und versuche es erneut. Deine Notizen sind sicher im Notizbuch-Ordner.';
  }

  @override
  String openBusy(String title) {
    return '„$title“ ließ sich nicht öffnen. Vielleicht verwendet ein anderes Programm die Datei, oder der Datenträger ist voll. Deine Notizen sind sicher. Versuche es gleich noch einmal.';
  }

  @override
  String get openGone =>
      'Vielleicht wurde es verschoben, umbenannt oder gelöscht.';

  @override
  String get openUnreadable =>
      'Die Datei ließ sich nicht lesen. Vielleicht verwendet ein anderes Programm sie, oder dir fehlt die Berechtigung.';

  @override
  String get openNotNotebook => 'Diese Datei ist kein Openote-Notizbuch.';

  @override
  String get openWorkingFile =>
      'Das ist eine Arbeitsdatei, kein Notizbuch. Öffne stattdessen den Notizbuch-Ordner.';

  @override
  String openCopied(String title) {
    return 'Eine Kopie von „$title“ ist jetzt bei deinen Notizbüchern. Deine Änderungen gehen in die Kopie, nicht in die geöffnete Datei.';
  }

  @override
  String openAlready(String title) {
    return '„$title“ ist bereits geöffnet.';
  }

  @override
  String openDone(String title) {
    return '„$title“ geöffnet.';
  }

  @override
  String notebookPointerNote(String title) {
    return 'Openote-Notizbuch: „$title“\n\nDoppelklicke auf diese Datei, um es zu öffnen.\n\nDas Notizbuch ist dieser ganze Ordner, also lass die Dateien zusammen. Um es auf deinen anderen Geräten zu nutzen, bewahre es in einem Cloud-Ordner auf.';
  }

  @override
  String get openFolderAndroidHint =>
      'Wähle den Ordner mit deinen Notizbüchern. In Google Drive ist das meist „Openote“. Tippe dann auf „Diesen Ordner verwenden“.';

  @override
  String get openFolderFound => 'Gefundene Notizbücher';

  @override
  String protectLockTitle(String title) {
    return '„$title“ sperren';
  }

  @override
  String protectLockedTitle(String title) {
    return '„$title“ ist gesperrt';
  }

  @override
  String get protectReadHint => 'Gib das Passwort ein, um sie zu lesen.';

  @override
  String get protectBetaHeadline =>
      'Beta: Sperren versteckt die Seite. Verschlüsselt wird sie noch nicht.';

  @override
  String get protectBetaBody =>
      'Wer die Dateien deines Notizbuchs öffnen kann, kann sie trotzdem lesen. Ein vergessenes Passwort lässt sich nicht wiederherstellen.';

  @override
  String get protectPasscode => 'Passwort';

  @override
  String get protectPasscodeAgain => 'Passwort wiederholen';

  @override
  String get protectAskAgain => 'Erneut abfragen';

  @override
  String get protectLock => 'Sperren';

  @override
  String get protectEnterPasscode => 'Gib ein Passwort ein.';

  @override
  String get protectMismatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get protectWrong => 'Falsches Passwort.';

  @override
  String get protectPolicyAlways => 'Jedes Mal';

  @override
  String get protectPolicyTenMinutes => 'Nach 10 Minuten';

  @override
  String get protectPolicyOneHour => 'Nach 1 Stunde';

  @override
  String get protectPolicySession => 'Nach einem Neustart von Openote';

  @override
  String get linkTitleNew => 'Link';

  @override
  String get linkTitleEdit => 'Link bearbeiten';

  @override
  String get linkTextToShow => 'Angezeigter Text';

  @override
  String get linkNothingSelected => 'Nichts ausgewählt.';

  @override
  String get linkAddress => 'Adresse';

  @override
  String get linkOrPage => 'oder auf eine Seite verlinken';

  @override
  String get linkRemove => 'Link entfernen';

  @override
  String get linkUpdate => 'Aktualisieren';

  @override
  String get linkInsert => 'Einfügen';

  @override
  String get linkNeedWords => 'Gib dem Link einen Text zum Anzeigen.';

  @override
  String get linkBadAddress =>
      'Openote kann diese Adresse nicht öffnen. Versuche etwas wie https://example.com.';

  @override
  String get linkNoCaret => 'Klicke zuerst dorthin, wo der Link hin soll.';

  @override
  String get linkOneLine => 'Wähle Wörter in einer Zeile aus.';

  @override
  String get linkOnObject =>
      'Links gehören auf Wörter, nicht auf Bilder, Tabellen oder Karteikarten.';

  @override
  String get linkOnMaths => 'Ein Link kann nicht auf einer Gleichung liegen.';

  @override
  String get linkBrackets => 'Wähle Wörter ohne eckige Klammern aus.';

  @override
  String get linkNested =>
      'Wähle einfache Wörter aus oder klicke in einen Link, um ihn zu bearbeiten.';

  @override
  String fileLinkTitle(String name) {
    return '„$name“ öffnen?';
  }

  @override
  String fileLinkFrom(String folder) {
    return 'Aus $folder auf diesem Gerät';
  }

  @override
  String fileLinkMissing(String name) {
    return '„$name“ ist nicht auf diesem Gerät.';
  }

  @override
  String get fileLinkRuns =>
      'Links können keine Programme oder Skripte öffnen.';

  @override
  String get fileLinkNetwork =>
      'Wähle etwas auf diesem Gerät, nicht in einem Netzwerk.';

  @override
  String get settingsKeepRunning =>
      'Nach dem Schließen des Fensters weiterlaufen';

  @override
  String get settingsKeepRunningHint =>
      'Synchronisierung und Erinnerungen laufen weiter.';

  @override
  String get backgroundTitle => 'Openote synchronisiert weiter';

  @override
  String get backgroundBody =>
      'Es bleibt im Hintergrund geöffnet, damit deine Notizen und Erinnerungen weiter funktionieren.';

  @override
  String get backgroundCloseCompletely => 'Ganz schließen';

  @override
  String get backgroundQuit => 'Beenden';

  @override
  String get alertsTitle => 'Terminhinweise';

  @override
  String get alertsIntro =>
      'Openote kann dich vor einem Termin benachrichtigen. Wähle, bei welchen Arten. Die Art errät es aus dem Namen des Termins.';

  @override
  String get alertsPreset => 'Mich 10 Minuten vor Terminen benachrichtigen';

  @override
  String get alertsAllOff => 'Alle ausschalten';

  @override
  String get alertsWhileRunning =>
      'Hinweise erscheinen nur, solange Openote geöffnet ist. Verpasste warten hier.';

  @override
  String get alertsAtStart => 'Zu Beginn';

  @override
  String alertsMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String get eventKindLecture => 'Vorlesung';

  @override
  String get eventKindTutorial => 'Tutorium';

  @override
  String get eventKindLab => 'Labor / Praktikum';

  @override
  String get eventKindWorkshop => 'Workshop';

  @override
  String get eventKindSeminar => 'Seminar';

  @override
  String get eventKindExam => 'Prüfung / Test';

  @override
  String get eventKindMeeting => 'Besprechung';

  @override
  String get eventKindOther => 'Sonstige';

  @override
  String get commonOk => 'OK';

  @override
  String get saveProblemNotAddedShort => 'Hinzufügen nicht möglich';

  @override
  String get saveProblemNotAdded =>
      'Das Bild oder die Datei ließ sich nicht speichern und ist daher nicht in deinem Notizbuch. Prüfe, ob der Datenträger voll oder schreibgeschützt ist, und füge es dann erneut hinzu.';

  @override
  String get saveProblemNotOnDriveShort => 'Noch nicht in Drive';

  @override
  String get saveProblemNotRecordedShort =>
      'Gespeichert, aber nicht synchronisiert';

  @override
  String get saveProblemNotRecorded =>
      'Deine Notizen sind gespeichert, aber andere Geräte und Sicherungen können zurückfallen. Nichts geht verloren.\n\nPrüfe, ob der Datenträger voll oder schreibgeschützt ist und ob deine Cloud-App fertig ist. Openote versucht es bei jedem Speichern erneut.';

  @override
  String get saveProblemPageShort => 'Seite nicht gespeichert';

  @override
  String get saveProblemPage =>
      'Deine Änderungen sind noch auf dem Bildschirm. Prüfe, ob der Datenträger voll ist und kein anderes Programm das Notizbuch geöffnet hat. Openote versucht es erneut, wenn du tippst.\n\nWenn du Openote schließt, bleibt es einmal geöffnet. Schließt du es erneut, gehen diese Änderungen verloren.';

  @override
  String get saveProblemPicturesShort => 'Einige Bilder fehlen möglicherweise';

  @override
  String saveProblemPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Bilder oder Zeichnungen sind auf diesem Gerät nicht zu finden und werden daher leer angezeigt. Sie kommen zurück, wenn ein anderes Gerät sie synchronisiert oder du sie erneut hinzufügst.\n\nPrüfe, ob der Datenträger voll oder schreibgeschützt ist, und öffne das Notizbuch dann erneut.',
      one:
          '1 Bild oder Zeichnung ist auf diesem Gerät nicht zu finden und wird daher leer angezeigt. Es kommt zurück, wenn ein anderes Gerät es synchronisiert oder du es erneut hinzufügst.\n\nPrüfe, ob der Datenträger voll oder schreibgeschützt ist, und öffne das Notizbuch dann erneut.',
    );
    return '$_temp0';
  }

  @override
  String get saveProblemListLockedShort =>
      'Notizbuchliste ist schreibgeschützt';

  @override
  String get saveProblemNewerShort => 'Schreibgeschützt. Openote aktualisieren';

  @override
  String get saveProblemNewer =>
      'Ein neueres Openote hat dieses Notizbuch geändert. Deine Notizen sind sicher, aber was du jetzt tippst, wird nicht behalten.\n\nAktualisiere Openote, um es zu bearbeiten.';

  @override
  String get saveProblemListShort => 'Notizbuchliste nicht gespeichert';

  @override
  String get saveProblemList =>
      'Deine Notizbuchliste und Einstellungen sind nicht gespeichert. Prüfe den Datenträger. Wenn du Openote schließt, bleibt es einmal geöffnet.';

  @override
  String get mcpTitle => 'KI-Zugriff';

  @override
  String get mcpIntro =>
      'Lass einen KI-Helfer wie Claude deine Notizen lesen und durchsuchen, dich abfragen und Karteikarten erstellen. Das funktioniert nur auf diesem Gerät, solange Openote geöffnet ist. Rückgängig macht alles, was er hinzufügt, wieder rückgängig.';

  @override
  String get mcpPasscodeNote =>
      'KI-Helfer können nichts sehen oder ändern, was ein Passwort hat, auch wenn es entsperrt ist. Ein Programm, das Dateien auf deinem Gerät öffnen kann, könnte es trotzdem lesen.';

  @override
  String get mcpCouldNotStart => 'KI-Zugriff konnte nicht starten.';

  @override
  String mcpReady(String lastUsed) {
    return 'Bereit. $lastUsed';
  }

  @override
  String get mcpNeverUsed =>
      'Seit dem Start von Openote hat noch kein KI-Helfer darauf zugegriffen.';

  @override
  String get mcpUsedJustNow =>
      'Zuletzt gerade eben von einem KI-Helfer verwendet.';

  @override
  String mcpUsedMinutesAgo(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Zuletzt vor $minutes Minuten von einem KI-Helfer verwendet.',
      one: 'Zuletzt vor 1 Minute von einem KI-Helfer verwendet.',
    );
    return '$_temp0';
  }

  @override
  String mcpUsedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Zuletzt vor $hours Stunden von einem KI-Helfer verwendet.',
      one: 'Zuletzt vor 1 Stunde von einem KI-Helfer verwendet.',
    );
    return '$_temp0';
  }

  @override
  String get mcpUsedOverADay =>
      'Zuletzt vor mehr als einem Tag von einem KI-Helfer verwendet.';

  @override
  String get mcpRestartHint =>
      'Wenn dein KI-Helfer schon geöffnet ist, starte ihn neu.';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name ist eingerichtet';
  }

  @override
  String mcpSetUpClient(String name) {
    return '$name einrichten';
  }

  @override
  String get mcpClaudeApp => 'Claude-App';

  @override
  String get mcpChatGptApp => 'ChatGPT-App';

  @override
  String get mcpWebsiteNote =>
      'Die Websites von ChatGPT und Gemini können sich nicht verbinden, da sie dein Gerät nicht erreichen. Nutze ihre Apps oder Befehlszeilen-Tools.';

  @override
  String get mcpCopyAddress => 'Adresse kopieren';

  @override
  String get mcpCopyConfiguration => 'Konfiguration kopieren';

  @override
  String get mcpOtherTools => 'Andere KI-Werkzeuge (erweitert)';

  @override
  String get mcpOtherToolsBody =>
      'Jedes Tool, das MCP unterstützt, kann sich verbinden. Der Schlüssel ist ein Passwort, füge ihn also nur in Tools ein, denen du vertraust.';

  @override
  String mcpListening(String port) {
    return 'Wartet auf Port $port, nur auf diesem Gerät.';
  }

  @override
  String get mcpNotListening => 'Wartet nicht.';

  @override
  String get mcpCliIntro => 'Für Befehlszeilen-Tools einmal ausführen:';

  @override
  String get mcpCopyCommand => 'Befehl kopieren';

  @override
  String get mcpCopied =>
      'Kopiert. Es enthält ein Passwort, füge es also nur in deine eigenen Tools ein.';

  @override
  String get mcpChatGptUnparsable =>
      'Die Einstellungsdatei von ChatGPT wurde nicht geändert. Kopiere die Konfiguration unter „Erweitert“ und füge sie selbst hinzu.';

  @override
  String get mcpSaveFailed => 'Die Verbindung ließ sich nicht speichern.';

  @override
  String get mcpChatGptSetUp => 'Eingerichtet. Starte die ChatGPT-App neu.';

  @override
  String get mcpChatGptSavedOnly =>
      'Gespeichert. Die Verbindung steht, sobald die ChatGPT-App oder Codex installiert ist.';

  @override
  String mcpClientUnreadable(String name) {
    return 'Die Einstellungsdatei von $name ließ sich nicht lesen und wurde daher nicht geändert. Nutze die Angaben unter „Erweitert“.';
  }

  @override
  String mcpClientSetUp(String name) {
    return 'Eingerichtet. Starte $name neu, falls es geöffnet ist, und probiere dann „frag mich ab, was ich diese Woche geschrieben habe“.';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return '$name scheint nicht installiert zu sein. Die Verbindung steht, sobald es installiert ist.';
  }

  @override
  String get timeNow => 'jetzt';

  @override
  String timeMinutesShort(String n) {
    return '$n Min.';
  }

  @override
  String timeHoursShort(String n) {
    return '$n Std.';
  }

  @override
  String timeDaysShort(String n) {
    return '$n T.';
  }

  @override
  String timeMonthsShort(String n) {
    return '$n Mon.';
  }

  @override
  String timeYearsShort(String n) {
    return '$n J.';
  }

  @override
  String get countdownToday => 'heute';

  @override
  String get countdownTomorrow => 'morgen';

  @override
  String get countdownYesterday => 'gestern';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String countdownDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Tagen',
      one: 'vor 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get countdownPassed => 'vorbei';

  @override
  String get monthsShort =>
      'Jan.,Feb.,März,Apr.,Mai,Juni,Juli,Aug.,Sept.,Okt.,Nov.,Dez.';

  @override
  String dateDayMonth(String day, String month) {
    return '$day. $month';
  }

  @override
  String dateDayMonthYear(String day, String month, String year) {
    return '$day. $month $year';
  }

  @override
  String get gradeAgain => 'Nochmal';

  @override
  String get gradeHard => 'Schwer';

  @override
  String get gradeGood => 'Gut';

  @override
  String get gradeEasy => 'Leicht';

  @override
  String get deckThisPage => 'Diese Seite';

  @override
  String get deckThisSection => 'Dieser Abschnitt';

  @override
  String get deckWholeNotebook => 'Ganzes Notizbuch';

  @override
  String get studyAnkiText => 'Anki-Text';

  @override
  String studyExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Karteikarten exportiert. Wähle in Anki Datei ▸ Importieren.',
      one: '1 Karteikarte exportiert. Wähle in Anki Datei ▸ Importieren.',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => 'Zeitplan zurücksetzen?';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page':
            'Jede Karteikarte auf dieser Seite wird wieder neu. Deine Notizen ändern sich nicht.',
        'section':
            'Jede Karteikarte in diesem Abschnitt wird wieder neu. Deine Notizen ändern sich nicht.',
        'other':
            'Jede Karteikarte im ganzen Notizbuch wird wieder neu. Deine Notizen ändern sich nicht.',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => 'Zurücksetzen';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten zurückgesetzt.',
      one: '1 Karteikarte zurückgesetzt.',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => 'Beenden';

  @override
  String get studyDeckActions => 'Mehr';

  @override
  String get studyExportAnki => 'Nach Anki exportieren';

  @override
  String get studySetDeadline => 'Frist festlegen';

  @override
  String get studyChangeDeadline => 'Frist ändern';

  @override
  String get studyRemoveDeadline => 'Frist entfernen';

  @override
  String get studyForgetSchedule => 'Zeitplan zurücksetzen';

  @override
  String get studyDue => 'fällig';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten',
      one: '1 Karteikarte',
    );
    return '$_temp0';
  }

  @override
  String studyNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neu',
    );
    return '$_temp0';
  }

  @override
  String get studyReview => 'Wiederholen';

  @override
  String get studyAllCaughtUp => 'Alles erledigt.';

  @override
  String studyAllCaughtUpNext(String delay) {
    return 'Alles erledigt. Nächste Karteikarte in $delay.';
  }

  @override
  String get studyPracticeAll => 'Alle üben';

  @override
  String get studyPracticeNote => 'Üben ändert deinen Zeitplan nicht.';

  @override
  String get studyThisSection => 'Diesen Abschnitt wiederholen';

  @override
  String studyDeadlineWhen(String when) {
    return 'Frist $when';
  }

  @override
  String get studyKeepSchedule => 'Diese Karteikarten behalten ihren Zeitplan.';

  @override
  String get studyDeadlineGoodLuck => 'Alle Karteikarten gesehen. Viel Erfolg.';

  @override
  String studyDeadlineUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hast du noch nicht gesehen.',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return 'Alle $count gesehen. Mach weiter.';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '$count zu lernen. $perDay pro Tag schaffen das.';
  }

  @override
  String get studyDeadlineToday => 'Frist heute';

  @override
  String get studySeen => 'Gesehen';

  @override
  String studyNOfM(String n, String total) {
    return '$n von $total';
  }

  @override
  String get studyAddDeadline => 'Frist hinzufügen';

  @override
  String studyReviewedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count heute gelernt',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingToday => 'Heute noch nichts gelernt';

  @override
  String studyStreakAtRisk(String days) {
    return '$days-Tage-Serie. Wiederhole heute, um sie zu halten.';
  }

  @override
  String studyStreak(String days, String today) {
    return '$days-Tage-Serie · $today heute';
  }

  @override
  String studyActivityTip(String days) {
    return 'In den letzten $days Tagen wiederholte Karteikarten';
  }

  @override
  String get studyDeck => 'Stapel';

  @override
  String get studyNoCards => 'Noch keine Karteikarten.';

  @override
  String get studyRecipeQuestion =>
      'Markiere eine Zeile als Frage. Rücke die Antwort darunter ein.';

  @override
  String get studyRecipeDefinition =>
      'Markiere eine Zeile als Definition, geschrieben als „Begriff — Bedeutung“.';

  @override
  String get studyRecipeCloze =>
      'Oder markiere einen Teil einer markierten Zeile farbig, um ihn als Lücke zu verbergen.';

  @override
  String get studyCardsAreNotes =>
      'Bearbeite die Notiz, und ihre Karteikarte ändert sich mit.';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten wiederholt.',
      one: '1 Karteikarte wiederholt.',
    );
    return '$_temp0';
  }

  @override
  String studyStillDue(String count) {
    return '$count in diesem Stapel noch fällig.';
  }

  @override
  String get studyNothingElseDue => 'Sonst ist nichts fällig.';

  @override
  String studyNextCardIn(String delay) {
    return 'Nächste Karteikarte in $delay.';
  }

  @override
  String studyNeedAnotherLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brauchen noch einen Blick.',
      one: '1 braucht noch einen Blick.',
    );
    return '$_temp0';
  }

  @override
  String get studyDeadlineTodayDot => 'Frist heute.';

  @override
  String studyUntilDeadline(String countdown) {
    return '$countdown bis zur Frist.';
  }

  @override
  String studyUntilDeadlineUnseen(String countdown, String count) {
    return '$countdown bis zur Frist · $count noch nicht gesehen.';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Diese noch einmal wiederholen',
      one: 'Diese noch einmal wiederholen',
    );
    return '$_temp0';
  }

  @override
  String get studyKeepGoing => 'Weitermachen';

  @override
  String get studyPracticeBadge => 'Üben';

  @override
  String get studyShowAnswer => 'Antwort zeigen';

  @override
  String get studyOpenNote => 'Notiz öffnen';

  @override
  String get studyAnswerHidden => 'Antwort verborgen';

  @override
  String get studyAnswer => 'Antwort';

  @override
  String get cardQuestion => 'Frage';

  @override
  String get cardAnswer => 'Antwort';

  @override
  String get cardNoQuestion => 'Noch keine Frage';

  @override
  String get cardNoAnswer => 'Noch keine Antwort';

  @override
  String get cardTypeQuestion => 'Schreib die Frage';

  @override
  String get cardTypeAnswer => 'Schreib die Antwort';

  @override
  String get cardEditSide => 'Diese Seite bearbeiten';

  @override
  String get studyFillBlank => 'Lücke füllen';

  @override
  String studyDeadlineMenu(String when, String countdown) {
    return 'Frist $when · $countdown';
  }

  @override
  String get deadlineTitle => 'Frist';

  @override
  String deadlineTitleFor(String section) {
    return 'Frist: $section';
  }

  @override
  String deadlineRemoved(String date) {
    return 'Frist entfernt ($date).';
  }

  @override
  String get examUseDate => 'Dieses Datum verwenden';

  @override
  String get examWhatTime => 'Wann beginnt sie?';

  @override
  String get examDate => 'Datum';

  @override
  String get examAddTime => 'Startzeit hinzufügen';

  @override
  String get examStarts => 'Beginn';

  @override
  String get examNoTime => 'Keine Uhrzeit';

  @override
  String get examTimeOptional => 'Optional.';

  @override
  String get examShownOnDay => 'Wird am Tag angezeigt.';

  @override
  String get examSet => 'Festlegen';

  @override
  String get weekdaysShort => 'Mo.,Di.,Mi.,Do.,Fr.,Sa.,So.';

  @override
  String get weekdayInitials => 'M,D,M,D,F,S,S';

  @override
  String dateDayFull(String weekday, String day, String month) {
    return '$weekday, $day. $month';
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
      other: 'in $count Tagen',
      one: 'in 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get agendaOverdue => 'Überfällig';

  @override
  String get agendaToday => 'Heute';

  @override
  String get agendaTomorrow => 'Morgen';

  @override
  String get agendaThisWeek => 'Diese Woche';

  @override
  String get agendaLater => 'Später';

  @override
  String get agendaDone => 'Erledigt';

  @override
  String get planShowList => 'Liste zeigen';

  @override
  String get planShowMonth => 'Monat zeigen';

  @override
  String planRemindersAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen, während du weg warst',
      one: '1 Erinnerung, während du weg warst',
    );
    return '$_temp0';
  }

  @override
  String planRemindersHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen',
      one: 'Eine Erinnerung',
    );
    return '$_temp0';
  }

  @override
  String get planDoneAll => 'Alle erledigt';

  @override
  String planTimetableError(String error) {
    return 'Der Kalender ließ sich nicht aktualisieren, daher wird die letzte Kopie gezeigt. $error';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kalenderprobleme',
      one: '1 Kalenderproblem',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => 'Alle zeigen';

  @override
  String get planNothingOnDay => 'An diesem Tag ist nichts.';

  @override
  String get planDoneReminder => 'Als erledigt markieren';

  @override
  String get planEmptyHeadline => 'Noch nichts mit Datum.';

  @override
  String get planEmptyBody =>
      'Fristen, Erinnerungen und Kalendertermine erscheinen hier.';

  @override
  String get planAddReminder => 'Erinnerung hinzufügen';

  @override
  String get planSubscribe => 'Kalender hinzufügen';

  @override
  String get planAddDate => 'Datum hinzufügen';

  @override
  String get planMenuReminder => 'Erinnerung';

  @override
  String get planMenuDeadline => 'Frist';

  @override
  String get planMenuTask => 'Fälligkeit auf dieser Seite';

  @override
  String get planSettings => 'Planer-Einstellungen';

  @override
  String get planChangeTimetable => 'Kalender ändern';

  @override
  String get planRemoveTimetable => 'Kalender entfernen';

  @override
  String get planTimetable => 'Kalender';

  @override
  String planRefreshError(String name, String error) {
    return '$name: $error. Aktualisieren';
  }

  @override
  String planRefresh(String name) {
    return '$name aktualisieren';
  }

  @override
  String planRefreshUpdated(String name, String when) {
    return '$name aktualisieren (zuletzt $when)';
  }

  @override
  String get planMoveToday => 'Auf heute verschieben';

  @override
  String get planMoveTomorrow => 'Auf morgen verschieben';

  @override
  String get planMoveWeek => 'Eine Woche verschieben';

  @override
  String get planDeleteReminder => 'Erinnerung löschen';

  @override
  String get planClearDate => 'Datum entfernen';

  @override
  String get planReadOnly => 'Aus deinem Kalender. Schreibgeschützt.';

  @override
  String get planWhichSection => 'Welcher Abschnitt?';

  @override
  String get planTagFirst => 'Markiere zuerst eine Zeile auf dieser Seite.';

  @override
  String get planWhichLine => 'Welche Zeile bekommt die Fälligkeit?';

  @override
  String get planEmptyLine => 'Leere Zeile';

  @override
  String get planDueDate => 'Fälligkeit';

  @override
  String planReminderSet(String time, String when) {
    return 'Erinnerung für $time $when gesetzt.';
  }

  @override
  String get planTimetableAdded => 'Kalender hinzugefügt.';

  @override
  String planCouldNotLoad(String error) {
    return 'Der Kalender ließ sich nicht laden. $error';
  }

  @override
  String get planAboutCalendar => 'Kalenderprobleme';

  @override
  String get planAboutCalendarBody =>
      'Diese Teile ließen sich nicht genau lesen. Zeiten sind in der Zeitzone dieses Geräts.';

  @override
  String get planPickDate => 'Datum wählen';

  @override
  String get planSnooze => 'Schlummern';

  @override
  String get planSnooze10 => '10 Minuten';

  @override
  String get planSnoozeHour => '1 Stunde';

  @override
  String get planSnooze3Hours => '3 Stunden';

  @override
  String get planSnoozeTomorrow => 'Morgen';

  @override
  String get planRemindMe => 'Erinnere mich';

  @override
  String get planReminderHint => 'Später den Beweis von 2.7 anschauen';

  @override
  String get planIn30 => 'In 30 Min.';

  @override
  String get planInHour => 'In 1 Stunde';

  @override
  String get planThisEvening => 'Heute Abend';

  @override
  String get planTomorrowMorning => 'Morgen früh';

  @override
  String get planNudgeNote =>
      'Erinnerungen erscheinen, solange Openote geöffnet ist. Eine verpasste wartet auf dich.';

  @override
  String get planSubscribeBody =>
      'Füge die private Adresse deines Kalenders ein, aus Google Kalender, Outlook, Apple Kalender oder einem anderen. Sie endet meist auf .ics. Keine Anmeldung nötig.';

  @override
  String get planReadOnlyNote =>
      'Openote liest deinen Kalender nur. Es ändert ihn nie.';

  @override
  String get planSubscribeButton => 'Hinzufügen';

  @override
  String get planNow => 'Jetzt';

  @override
  String get planNext => 'Gleich';

  @override
  String get planThen => 'Danach';

  @override
  String get planUntitledEvent => 'Termin ohne Titel';

  @override
  String planJoin(String provider) {
    return '$provider beitreten';
  }

  @override
  String planInMinutes(String minutes) {
    return 'in $minutes Min.';
  }

  @override
  String planAtTime(String time) {
    return 'um $time';
  }

  @override
  String planUntil(String time) {
    return 'bis $time';
  }

  @override
  String planCouldNotOpenLink(String url) {
    return 'Dieser Link ließ sich nicht öffnen: $url';
  }

  @override
  String get planPrevMonth => 'Vorheriger Monat';

  @override
  String get planNextMonth => 'Nächster Monat';

  @override
  String alertWaiting(String count) {
    return '$count warten';
  }

  @override
  String alertWaitingMore(String count, String hidden) {
    return '$count warten · $hidden weitere darunter';
  }

  @override
  String alertWhileAway(String count) {
    return '$count, während du weg warst';
  }

  @override
  String get alertDismissAll => 'Alle schließen';

  @override
  String get alertDismiss => 'Schließen';

  @override
  String get alertStartingNow => 'beginnt jetzt';

  @override
  String alertInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count Minuten',
      one: 'in 1 Minute',
    );
    return '$_temp0';
  }

  @override
  String alertWasDue(String time) {
    return 'War fällig um $time';
  }

  @override
  String get runWarningTitle => 'Diesen Code ausführen?';

  @override
  String get runWarningBody =>
      'Code läuft auf deinem Gerät, und Openote kann ihn nicht vollständig abschirmen. Führe nur Code aus, dem du vertraust.';

  @override
  String get runWarningRun => 'Ausführen';

  @override
  String get runWarningDontRun => 'Nicht ausführen';

  @override
  String get runWarningDontShow => 'Nicht mehr anzeigen';

  @override
  String get studyGettingReady => 'Karteikarten werden vorbereitet…';

  @override
  String get studyGettingReadyNote =>
      'Das passiert einmal und dauert nur einen Moment.';

  @override
  String get agoJustNow => 'gerade eben';

  @override
  String agoSeconds(int n) {
    return 'vor $n s';
  }

  @override
  String agoMinutes(int n) {
    return 'vor $n Min.';
  }

  @override
  String agoHours(int n) {
    return 'vor $n Std.';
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
    return 'Notizbuch nach $path verschoben. Öffne es auf deinen anderen Geräten von dort.';
  }

  @override
  String get syncMovedTitle => 'Noch ein Schritt';

  @override
  String syncMovedBody(String folder) {
    return 'Dein Notizbuch ist jetzt in $folder.';
  }

  @override
  String get syncOpenFolder => 'Ordner öffnen';

  @override
  String syncCouldNotOpen(String path) {
    return '$path ließ sich nicht öffnen.';
  }

  @override
  String get syncPickerConfirm => 'Hier synchronisieren';

  @override
  String get syncPhonePickerFailed =>
      'Die Ordnerauswahl ließ sich nicht öffnen.';

  @override
  String get syncStarting => 'Wird gestartet…';

  @override
  String get syncDriveDone => 'Zu Google Drive hinzugefügt.';

  @override
  String get syncDriveKeepTitle => 'In Google Drive aufbewahren';

  @override
  String get syncDriveKeepBody =>
      'Wähle einen Ordner in Google Drive und tippe auf „Diesen Ordner verwenden“. Danach kannst du das Notizbuch auf deinen anderen Geräten öffnen. Keine Anmeldung nötig.';

  @override
  String get syncWorking => 'Wird ausgeführt…';

  @override
  String get syncNotOnDriveYet => 'Noch nicht in Drive';

  @override
  String get syncInGoogleDrive => 'In Google Drive';

  @override
  String get syncDriveFailedBody =>
      'Deine Änderungen sind auf diesem Gerät sicher. Sie werden gesendet, sobald Drive erreichbar ist.';

  @override
  String get syncCheckingDrive => 'Drive wird geprüft…';

  @override
  String syncDriveAllIn(String when) {
    return 'Auf dem neuesten Stand. Geprüft $when.';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Geräte haben es im letzten Monat bearbeitet.',
      one: '1 Gerät hat es im letzten Monat bearbeitet.',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusBackedUp => 'Gesichert';

  @override
  String syncTipSyncedWith(String where) {
    return 'Synchronisiert mit $where';
  }

  @override
  String syncTipSyncedDelayed(String where) {
    return 'Wird eine Minute nach dem Tippen mit $where synchronisiert';
  }

  @override
  String syncDevicesEditedTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Geräte haben es im letzten Monat bearbeitet',
      one: '1 Gerät hat es im letzten Monat bearbeitet',
    );
    return '$_temp0';
  }

  @override
  String get syncTipOpenElsewhere =>
      'Öffne es auf einem anderen Gerät, um zu synchronisieren';

  @override
  String get syncTipBackedUp => 'Gesichert, aber nicht synchronisiert';

  @override
  String get syncTipLocal =>
      'Nur auf diesem Gerät. Lege es in einen Cloud-Ordner, um es auf deinen anderen Geräten zu nutzen.';

  @override
  String syncTipAlsoCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zusätzlich an $count Orte kopiert',
      one: 'Zusätzlich an 1 Ort kopiert',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      'Um es auf einem anderen Gerät zu öffnen, nutze dort „Aus Ordner öffnen“.';

  @override
  String get syncCheckDriveNow => 'Jetzt prüfen';

  @override
  String get driveOpenFirst => 'Öffne zuerst dieses Notizbuch.';

  @override
  String get driveAlready => 'Dieses Notizbuch ist bereits in Google Drive.';

  @override
  String get driveSaving => 'Änderungen werden gespeichert…';

  @override
  String get driveChecking => 'Ordner wird geprüft…';

  @override
  String get driveCreating => 'Ordner wird angelegt…';

  @override
  String get driveSendingNotes => 'Notizen werden gesendet…';

  @override
  String driveSendingPicture(int done, int total) {
    return 'Bild $done von $total wird gesendet…';
  }

  @override
  String get driveFolderIsNotebook =>
      'Dieser Ordner ist ein Notizbuch. Wähle den Ordner, in dem er liegt, oder einen anderen.';

  @override
  String get driveTooMany =>
      'In diesem Ordner gibt es zu viele Notizbücher mit diesem Namen. Wähle einen anderen.';

  @override
  String get driveAddFailed =>
      'Das Notizbuch ließ sich nicht in diesen Ordner legen. Prüfe, ob du online bist und den Zugriff erlaubt hast, und versuche es erneut.';

  @override
  String get syncBackUpHere => 'Hierhin sichern';

  @override
  String get syncMirrorHere => 'Hierhin spiegeln';

  @override
  String get syncNoCloudFolders =>
      'Keine Cloud-Ordner gefunden. Installiere eine Cloud-App wie Google Drive oder OneDrive, oder wähle „Anderer Ordner“.';

  @override
  String get syncGitTitle => 'Mit Git synchronisieren';

  @override
  String get syncAutoPull => 'Änderungen automatisch holen';

  @override
  String get syncAutoPullHint => 'Holt Änderungen von deinen anderen Geräten';

  @override
  String get syncNoChanges => 'Noch keine Änderungen.';

  @override
  String syncLastChangeSeen(String when) {
    return 'Letzte Änderung $when.';
  }

  @override
  String get syncNotWatching => 'Änderungen werden nicht beobachtet.';

  @override
  String get syncWatchingAfterSave =>
      'Die Beobachtung beginnt nach dem ersten Speichern.';

  @override
  String get syncWatchFailed =>
      'Der Ordner ließ sich nicht auf Änderungen beobachten.';

  @override
  String syncWorkingFileTitle(String folder) {
    return 'Die Arbeitsdatei liegt in $folder';
  }

  @override
  String get syncWorkingFileBody =>
      'Wird diese Datei synchronisiert, kann das Notizbuch beschädigt werden. Sie auf dieses Gerät zu verschieben ist sicher, und deine Notizen werden weiter synchronisiert.';

  @override
  String get syncMoveWorkingFileOut => 'Arbeitsdatei verschieben';

  @override
  String get syncWorkingFileDetails =>
      'Der Container ist eine SQLite-Datenbank im WAL-Modus. Seine Begleitdateien -wal und -shm werden unabhängig von der Hauptdatei repliziert, daher kann ein Client, der sie nicht im Gleichschritt kopiert, eine zerrissene Datenbank erzeugen, die PRAGMA integrity_check trotzdem besteht (ADR-0006 §2). Beim Verschieben wird die Datei in deinen Arbeitsbereich kopiert, zuerst der WAL-Checkpoint gesetzt, SHA-256 beider Kopien verglichen und erst dann das Original samt Begleitdateien gelöscht. Der Ordner .onotebook bleibt unberührt.';

  @override
  String get syncWorkingFileMoved =>
      'Arbeitsdatei auf dieses Gerät verschoben.';

  @override
  String syncInYourFolder(String folder) {
    return 'In $folder';
  }

  @override
  String get syncNoOtherDevice =>
      'Um es auf einem anderen Gerät zu nutzen, öffne es dort aus demselben Ordner.';

  @override
  String get syncMoveElsewhere => 'Woandershin verschieben';

  @override
  String get syncBackup => 'Sicherung';

  @override
  String get syncMirror => 'Spiegel';

  @override
  String syncMirrorUnreachable(String reason) {
    return 'Die letzte Kopie ist fehlgeschlagen. $reason';
  }

  @override
  String get syncRemoveCopy => 'Hier nicht mehr kopieren';

  @override
  String get syncAddMirror => 'Spiegel hinzufügen';

  @override
  String get syncAddBackup => 'Sicherung hinzufügen';

  @override
  String syncCopiedTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'An $count Orte kopiert.',
      one: 'An 1 Ort kopiert.',
    );
    return '$_temp0';
  }

  @override
  String syncCopiesUnreachable(int bad, int total) {
    return 'An $bad von $total Orte konnte nicht kopiert werden. Siehe die Liste oben.';
  }

  @override
  String get syncRunNow => 'Jetzt kopieren';

  @override
  String get syncUse => 'Verwenden';

  @override
  String get syncMeasuring => 'Wird gemessen…';

  @override
  String get syncCouldNotTidy => 'Speicher konnte nicht freigegeben werden.';

  @override
  String get syncStorageUndo => 'Speicher-Aktualisierung rückgängig machen';

  @override
  String get syncStorageUpdate => 'Speicherung aktualisieren';

  @override
  String get syncStorageUpdated => 'Speicherung aktualisiert.';

  @override
  String get syncStorageReverted =>
      'Speicher-Aktualisierung rückgängig gemacht.';

  @override
  String get syncUpdateTitle => 'Speicherung aktualisieren?';

  @override
  String get syncUpdateBody =>
      'Die Arbeitsdatei wird an einen verborgenen Ort auf diesem Gerät verschoben. Enthält der Notizbuch-Ordner nicht alles, ändert sich nichts.\n\nDeine Seiten, Dateien, der Papierkorb, die Synchronisierung, Sicherungen und frühere Versionen bleiben, wie sie sind.\n\nDie alten Zehn-Minuten-Kopien jeder Seite werden endgültig gelöscht. Den Rest kannst du hier rückgängig machen.';

  @override
  String get syncUpdateIt => 'Aktualisieren';

  @override
  String get syncUndoTitle => 'Speicher-Aktualisierung rückgängig machen?';

  @override
  String get syncUndoBody =>
      'Die Arbeitsdatei kommt dorthin zurück, wo ältere Openote-Versionen sie suchen. Deine Notizen ändern sich nicht.\n\nDie gelöschten Seitenkopien kommen nicht zurück.';

  @override
  String get syncPutBack => 'Aktualisierung rückgängig machen';

  @override
  String get syncNotCreatedYet => 'Noch nicht angelegt';

  @override
  String get syncThisComputer => 'dieses Gerät';

  @override
  String get syncLookingThroughNotes => 'Videos werden geprüft…';

  @override
  String get syncVideosAllUsed => 'Keine ungenutzten Videos.';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungenutzte Videos',
      one: '1 ungenutztes Video',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      'Videos, die irgendwo noch verwendet werden, bleiben erhalten, ebenso solche aus dem letzten Monat. Das lässt sich nicht rückgängig machen.';

  @override
  String syncFreed(String size) {
    return '$size freigegeben.';
  }

  @override
  String get syncDeleteVideos => 'Videos löschen';

  @override
  String get syncLooking => 'Dateien werden geprüft…';

  @override
  String get syncNoLeftovers => 'Keine ungenutzten Dateien.';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungenutzte Dateien',
      one: '1 ungenutzte Datei',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => 'Cloud-Ordner';

  @override
  String get syncLeftoversCaveat =>
      'Dateien in einem Cloud-Ordner bleiben erhalten, da ein anderes Gerät sie verwenden könnte.';

  @override
  String get syncDeleteLeftovers => 'Dateien löschen';

  @override
  String get syncGitPublicKey =>
      'Das ist ein öffentlicher Schlüssel. Wähle die Datei ohne „.pub“ am Ende.';

  @override
  String get syncGitMissing =>
      'Installiere Git von git-scm.com, um dies zu nutzen.';

  @override
  String get syncGitIntro =>
      'Sendet deine Notizen beim Arbeiten an ein Git-Repository.';

  @override
  String get syncGitSwitch => 'Mit Git synchronisieren';

  @override
  String get syncGitOrExisting => 'oder eigenes verwenden';

  @override
  String get syncGitRemoteLabel => 'Remote-Adresse';

  @override
  String get syncGitRemoteHelper =>
      'Leer lassen, um den Verlauf nur auf diesem Gerät zu behalten';

  @override
  String get syncGitUsualKey => 'Üblicher Schlüssel';

  @override
  String get syncGitOtherKey => 'Schlüssel wählen';

  @override
  String get syncGitChange => 'Ändern';

  @override
  String get syncGitUsualKeyBack => 'Üblichen Schlüssel verwenden';

  @override
  String get syncGitKeyNote =>
      'Nur nötig, wenn dieser Server einen anderen Schlüssel verwendet.';

  @override
  String get syncGitSyncing => 'Wird synchronisiert…';

  @override
  String get syncGitSyncNow => 'Jetzt synchronisieren';

  @override
  String syncGitSignedIn(String login) {
    return 'Angemeldet als $login. Das Token bleibt im Passwortspeicher dieses Geräts und wird nur an GitHub gesendet.';
  }

  @override
  String get syncGitNoPassword =>
      'Openote nutzt die Git-Anmeldung, die auf diesem Gerät schon eingerichtet ist.';

  @override
  String get syncGhTitle => 'Dieses Notizbuch auf GitHub stellen';

  @override
  String get syncGhIntro =>
      'Openote kann das Repository für dich anlegen. Erstelle zuerst ein Token auf GitHub.';

  @override
  String syncGhNoBrowser(String url) {
    return 'Der Browser ließ sich nicht öffnen. Gehe zu $url, um ein Token zu erstellen.';
  }

  @override
  String get syncGhConnect => 'GitHub verbinden';

  @override
  String get syncGhPasteSteps =>
      'Drücke unten auf der Seite auf „Generate token“ und füge das Token hier ein. Es wird nur „repo“-Zugriff angefragt.';

  @override
  String get syncGhPasteLabel => 'Token';

  @override
  String get syncGhChecking => 'Wird geprüft…';

  @override
  String get syncGhConnectButton => 'Verbinden';

  @override
  String get syncGhRepoName => 'Name des Repositorys';

  @override
  String get syncGhPrivate => 'Privat';

  @override
  String get syncGhPrivateYes => 'Nur du kannst es sehen';

  @override
  String get syncGhPublicWarn => 'Jeder im Internet kann diese Notizen lesen.';

  @override
  String get syncGhCreate => 'Repository anlegen';

  @override
  String get syncGhSignOut => 'Abmelden';

  @override
  String get gitPasteToken => 'Füge dein GitHub-Token ein.';

  @override
  String get gitTokenRejected =>
      'GitHub hat dieses Token nicht angenommen. Prüfe, ob es vollständig und nicht abgelaufen ist.';

  @override
  String get gitTokenNotSaved =>
      'Das Token ließ sich nicht im Passwortspeicher dieses Geräts sichern, daher bist du nicht angemeldet.';

  @override
  String get gitTokenNotSavedLinux =>
      'Meist hilft es, „libsecret-tools“ zu installieren.';

  @override
  String get gitTokenNoCreate =>
      'Mit diesem Token lassen sich keine Repositorys anlegen. Es braucht „repo“-Zugriff.';

  @override
  String get gitConnectFirst => 'Verbinde zuerst GitHub.';

  @override
  String get gitOpenFirst => 'Öffne zuerst ein Notizbuch.';

  @override
  String get gitCreating => 'Repository wird angelegt…';

  @override
  String gitSending(String name) {
    return 'Wird an $name gesendet…';
  }

  @override
  String gitSent(String name) {
    return 'An $name gesendet.';
  }

  @override
  String gitCreatedNotSent(String name, String reason) {
    return '$name wurde angelegt, aber deine Notizen ließen sich nicht senden. Drücke auf „Jetzt synchronisieren“. $reason';
  }

  @override
  String gitCreateFailed(String reason) {
    return 'Das Repository ließ sich nicht anlegen. $reason';
  }

  @override
  String get gitNameTaken =>
      'Dieser Name wird bereits verwendet. Wähle einen anderen.';

  @override
  String gitUnreachable(String reason) {
    return 'GitHub ist nicht erreichbar. $reason';
  }

  @override
  String get gitBadReply => 'Die Antwort von GitHub ließ sich nicht lesen.';

  @override
  String gitRefused(String reason) {
    return 'GitHub hat diese Angaben abgelehnt. $reason';
  }

  @override
  String gitHubError(int code, String reason) {
    return 'GitHub-Fehler $code. $reason';
  }

  @override
  String gitSyncFailed(String reason) {
    return 'Synchronisieren fehlgeschlagen. $reason';
  }

  @override
  String get gitTokenExpired =>
      'GitHub hat das Token dieses Geräts abgelehnt. Verbinde GitHub erneut unter Notizbücher ▸ Erweitert.';

  @override
  String get gitNeedsToken =>
      'Um Änderungen zu senden, verbinde GitHub auf diesem Gerät unter Notizbücher ▸ Erweitert.';

  @override
  String gitRepoDescription(String title) {
    return 'Openote-Notizbuch: $title';
  }

  @override
  String get joinGitTitle => 'Aus Git öffnen';

  @override
  String get joinGitBody =>
      'Füge die Adresse des Repositorys eines Openote-Notizbuchs ein. Es bleibt danach synchronisiert.';

  @override
  String get joinGitAddress => 'Repository-Adresse';

  @override
  String joinGitSignedIn(String login) {
    return 'Angemeldet als $login.';
  }

  @override
  String get joinGitNeedsAccount =>
      'Für ein privates Repository verbinde zuerst GitHub unter Notizbücher ▸ Erweitert.';

  @override
  String get joinGitDownloading => 'Wird heruntergeladen…';

  @override
  String get joinGitPasteAddress => 'Füge eine Repository-Adresse ein.';

  @override
  String get joinGitNotNotebook =>
      'Dieses Repository ist kein Openote-Notizbuch.';

  @override
  String get joinGitNeedsSignIn =>
      'Dieses Repository erfordert eine Anmeldung. Verbinde GitHub und versuche es erneut.';

  @override
  String get joinGitNotFound =>
      'Dieses Repository wurde nicht gefunden. Prüfe die Adresse und das angemeldete Konto.';

  @override
  String get joinGitUnreachable =>
      'Diese Adresse ist nicht erreichbar. Prüfe deine Verbindung.';

  @override
  String joinGitFetchFailed(String reason) {
    return 'Der Download ist fehlgeschlagen. $reason';
  }

  @override
  String get syncNameSaveFailed => 'Der Name ließ sich nicht speichern.';

  @override
  String get deviceWindows => 'Windows-Gerät';

  @override
  String get deviceLinux => 'Linux-Gerät';

  @override
  String get deviceAndroid => 'Android-Gerät';

  @override
  String get deviceApple => 'iPhone oder iPad';

  @override
  String get deviceOther => 'Anderes Gerät';

  @override
  String get syncNameLabel => 'Gerätename';

  @override
  String get syncNameNote =>
      'Wer ein Notizbuch mit dir teilt, sieht diesen Namen neben deinen Änderungen.';

  @override
  String get cloudCaveatGoogleDrive =>
      'Rechtsklick auf den Notizbuchordner ▸ „Offlinezugriff“ ▸ „Offline verfügbar“, damit deine Notizen schneller und auch ohne Verbindung öffnen.';

  @override
  String get cloudCaveatGoogleDriveMac =>
      'Rechtsklick auf den Notizbuchordner ▸ „Offline verfügbar“, damit deine Notizen schneller und auch ohne Verbindung öffnen.';

  @override
  String get cloudCaveatOneDrive =>
      'Rechtsklick auf den Notizbuchordner ▸ „Immer auf diesem Gerät behalten“, damit deine Notizen schneller und auch ohne Verbindung öffnen.';

  @override
  String get cloudCaveatOneDriveMac =>
      'Rechtsklick auf den Notizbuchordner ▸ „Immer auf diesem Gerät speichern“, damit deine Notizen schneller und auch ohne Verbindung öffnen.';

  @override
  String get cloudCaveatICloud =>
      'Klicke bei gedrückter Control-Taste auf den Notizbuchordner ▸ „Geladene Objekte behalten“, damit deine Notizen schneller und auch ohne Verbindung öffnen.';

  @override
  String get cloudCaveatDropbox =>
      'Rechtsklick auf den Notizbuchordner ▸ „Offline verfügbar machen“, damit deine Notizen schneller und auch ohne Verbindung öffnen.';

  @override
  String cloudCaveatOther(String service) {
    return 'Halte den Notizbuchordner in $service offline verfügbar, damit deine Notizen schneller und auch ohne Verbindung öffnen.';
  }

  @override
  String get nbdDifferentFolder => 'Anderer Ordner';

  @override
  String get nbdMoveFolder => 'In Ordner verschieben';

  @override
  String get nbdBackups => 'Sicherungen';

  @override
  String get nbdAdvanced => 'Erweitert';

  @override
  String get nbdGitOpenFirst => 'Öffne dieses Notizbuch, um Git einzurichten.';

  @override
  String get nbdOnlyHereHint =>
      'Lege es in einen Cloud-Ordner, um es auf deinen anderen Geräten zu nutzen.';

  @override
  String nbdDuplicateFailed(String reason) {
    return 'Das Notizbuch ließ sich nicht duplizieren. $reason';
  }

  @override
  String get nbdYourCloud => 'deiner Cloud';

  @override
  String nbdRemoveBody(String service) {
    return 'Es bleibt in $service und auf deinen anderen Geräten. Öffne es wieder unter „In deiner Cloud gefunden“.';
  }

  @override
  String get nbRemoveElsewhereBody => 'Es bleibt auf deinen anderen Geräten.';

  @override
  String get nbdOnlyNotebook =>
      'Das ist dein einziges Notizbuch. Füge zuerst ein weiteres hinzu.';

  @override
  String get nbdRefuseUnsaved =>
      'Deine letzten Änderungen ließen sich nicht speichern, deshalb wurde das Notizbuch nicht entfernt.';

  @override
  String nbdRefuseUnsent(String service) {
    return 'Deine letzten Änderungen sind noch nicht in $service, deshalb wurde das Notizbuch nicht entfernt. Versuche es erneut, wenn du online bist.';
  }

  @override
  String get nbdRefuseNotCloud =>
      'Das Notizbuch wurde nicht entfernt. Es liegt in keinem Cloud-Ordner, du könntest es also nicht wieder öffnen.';

  @override
  String nbdBinTitle(String title) {
    return '„$title“ in den Papierkorb verschieben?';
  }

  @override
  String nbdBinBody(int days) {
    return 'Du kannst es $days Tage lang wiederherstellen.';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return 'Es kommt für $days Tage in den Papierkorb dieses Geräts. In $service und auf deinen anderen Geräten bleibt es, außer du löschst es überall.';
  }

  @override
  String get nbdHide => 'In der Seitenleiste ausblenden';

  @override
  String get nbdShow => 'In der Seitenleiste anzeigen';

  @override
  String nbdColour(String name) {
    return 'Farbe: $name';
  }

  @override
  String get colourCoral => 'Koralle';

  @override
  String get colourBrass => 'Messing';

  @override
  String get colourLime => 'Limette';

  @override
  String get colourFern => 'Farn';

  @override
  String get colourSky => 'Himmel';

  @override
  String get colourInk => 'Tinte';

  @override
  String get colourOrchid => 'Orchidee';

  @override
  String get colourRose => 'Rose';

  @override
  String get nbmOnThisComputer => 'Auf diesem Gerät';

  @override
  String get nbmFound => 'In deiner Cloud gefunden';

  @override
  String get nbmWhereLooks => 'Wo Openote sucht';

  @override
  String get nbmLooksIntro =>
      'Openote sucht nur in angehakten Ordnern. Ein Häkchen zu entfernen ändert nichts im Ordner.';

  @override
  String get nbmAddFolder => 'Ordner hinzufügen';

  @override
  String get nbmThisComputerOnly => 'Nur dieses Gerät';

  @override
  String get nbmCheck => 'Notizbücher prüfen';

  @override
  String get nbmImport => 'Importieren';

  @override
  String get nbmAdd => 'Notizbuch hinzufügen';

  @override
  String get nbmNewEmpty => 'Neues Notizbuch';

  @override
  String get nbmKeepLargest => 'Größtes';

  @override
  String get nbmOpenNow => 'Gerade geöffnet';

  @override
  String get settingsNotebooks => 'Notizbücher und Synchronisierung';

  @override
  String get settingsNotebooksHint =>
      'Wo jedes Notizbuch liegt und wie es synchronisiert wird.';

  @override
  String get navNotebooksHeader => 'Notizbücher';

  @override
  String navFoldNotebook(String name) {
    return '$name einklappen';
  }

  @override
  String navUnfoldNotebook(String name) {
    return '$name ausklappen';
  }

  @override
  String get navNotebookSynced => 'Synchronisiert';

  @override
  String get navNotebookMenu => 'Notizbuch-Menü';

  @override
  String get navNotebooksPlace => 'Verwalten';

  @override
  String get navRevealHidden => 'Ausgeblendete Notizbücher anzeigen';

  @override
  String get navTuckHidden => 'Wieder ausblenden';

  @override
  String get navHidePages => 'Seitenleiste ausblenden';

  @override
  String get navShowPages => 'Seiten einblenden';

  @override
  String get nbmDragToReorder => 'Ziehen zum Sortieren';

  @override
  String get nbdSpaceTitle => 'Dateien und Speicherplatz';

  @override
  String nbdSpaceTotal(String size) {
    return '$size gesamt';
  }

  @override
  String get nbdPartVideos => 'Videos';

  @override
  String get nbdPartChanges => 'Änderungen';

  @override
  String get nbdPartPages => 'Seiten';

  @override
  String get nbdSpaceKeep =>
      'Lösche diese Dateien nicht selbst. Das kann das Notizbuch beschädigen, und du könntest Notizen verlieren.';

  @override
  String nbdHalfSynced(String folder) {
    return 'Nur ein Teil dieses Notizbuchs liegt in $folder, deshalb wird es nicht synchronisiert. Verschiebe es in einen anderen Ordner.';
  }

  @override
  String get nbdTidyUp => 'Aufräumen';

  @override
  String get nbdServerHeading => 'Eigener Server';

  @override
  String get nbdOwnServer =>
      'Richte Syncthing, Nextcloud oder rsync auf den Ordner des Notizbuchs. Alles, was Dateien kopiert, funktioniert.';

  @override
  String get nbdLocations => 'Speicherorte';

  @override
  String get nbdLocFile => 'Arbeitsdatei';

  @override
  String get nbdLocFolder => 'Notizbuch-Ordner';

  @override
  String get nbdStorageHeading => 'Speicherung';

  @override
  String get expTitle => 'Exportieren';

  @override
  String get expScopePage => 'Seite';

  @override
  String get expScopeSection => 'Abschnitt';

  @override
  String get expScopeGroup => 'Gruppe';

  @override
  String get expScopeNotebook => 'Notizbuch';

  @override
  String expWholePageGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Diese Seite und ihre $count Unterseiten',
      one: 'Diese Seite und ihre Unterseite',
    );
    return '$_temp0';
  }

  @override
  String expPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten',
      one: '1 Seite',
      zero: 'Keine Seiten',
    );
    return '$_temp0';
  }

  @override
  String get expNow => 'Eine Kopie im jetzigen Zustand.';

  @override
  String get expPdf => 'PDF';

  @override
  String get expPdfLine => 'Ein Dokument, Seiten in Reihenfolge.';

  @override
  String get expMd => 'Markdown';

  @override
  String get expMdLine =>
      'Einfache Dateien in einer ZIP-Datei. Ohne Handschrift und Zeichnungen.';

  @override
  String get expOpenote => 'Openote-Datei';

  @override
  String get expOpenoteLine =>
      'Öffnet sich in Openote als neues Notizbuch. Nichts fehlt.';

  @override
  String get expMore => 'Weitere Formate für eine Seite';

  @override
  String get expSave => 'Speichern unter';

  @override
  String get expNothing => 'Nichts zu exportieren.';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gesperrte Seiten sind nicht enthalten.',
      one: '1 gesperrte Seite ist nicht enthalten.',
    );
    return '$_temp0';
  }

  @override
  String get expMissing =>
      'Einige Dateien sind noch nicht aus der Cloud angekommen, daher fehlen sie in der Kopie.';

  @override
  String expWorking(int done, int total) {
    return 'Seite $done von $total wird exportiert…';
  }

  @override
  String get navMenuExport => 'Exportieren';

  @override
  String get nbmOpenCopy => 'Openote-Datei öffnen';

  @override
  String copyArrived(String title) {
    return '„$title“ wurde als neues Notizbuch geöffnet.';
  }

  @override
  String get copyUnreadable =>
      'Das ist keine Openote-Datei, oder sie ist beschädigt. Es wurde nichts hinzugefügt.';

  @override
  String get copyNewer =>
      'Diese Datei wurde mit einer neueren Openote-Version erstellt. Aktualisiere Openote, um sie zu öffnen.';

  @override
  String get copyEmpty =>
      'Diese Datei hat keine Seiten. Es wurde nichts hinzugefügt.';

  @override
  String get nbdFreeUp => 'Speicher freigeben';

  @override
  String get nbdFreeingUp => 'Speicher wird freigegeben…';

  @override
  String get nbdFreeUpTitle => 'Speicher freigeben?';

  @override
  String get nbdFreeUpBody =>
      'Dadurch wird die Arbeitsdatei kleiner. Auf deinen Seiten ändert sich nichts.\n\nOpenote prüft zuerst, ob jedes Bild sicher im Notizbuch-Ordner liegt.\n\nDanach listet es ungenutzte Videos und Dateien zur Auswahl auf.';

  @override
  String get nbdFreeUpNothing => 'Nichts freizugeben.';

  @override
  String dropMoveToNotebook(String notebook) {
    return 'In „$notebook“ verschieben';
  }

  @override
  String navMoveDone(String name, String notebook) {
    return '„$name“ wurde nach „$notebook“ verschoben. Eine Kopie liegt im Papierkorb des alten Notizbuchs.';
  }

  @override
  String navMoveUnreadable(String name) {
    return '„$name“ ließ sich nicht verschieben, weil einige Dateien nicht lesbar sind. Nichts wurde geändert.';
  }

  @override
  String get navMoveReadOnly =>
      'Verschieben nicht möglich. Eines dieser Notizbücher stammt aus einem neueren Openote. Aktualisiere Openote und versuche es erneut.';

  @override
  String navMoveAlreadyThere(String name) {
    return '„$name“ ließ sich nicht verschieben. Dieses Notizbuch hat schon eine Kopie.';
  }

  @override
  String navMoveFailed(String name) {
    return '„$name“ ließ sich nicht verschieben. Es ist noch am alten Platz.';
  }

  @override
  String dropMoveToEndOfNotebook(String notebook) {
    return 'Ans Ende von „$notebook“ verschieben';
  }

  @override
  String expSizeAbout(String size) {
    return 'Etwa $size beim Speichern';
  }

  @override
  String get expMdFolder => 'Als Ordner mit Dateien statt als Zip speichern';

  @override
  String get nbdPartVideosTip => 'Videos und Aufnahmen';

  @override
  String get nbdPartChangesTip =>
      'Jede Änderung, für Verlauf und Synchronisierung aufbewahrt';

  @override
  String get nbdPartPagesTip => 'Deine Seiten, bereit zum Öffnen';

  @override
  String get syncAddMirrorTip => 'Eine aktuelle Kopie an einem anderen Ort';

  @override
  String get syncAddBackupTip =>
      'Datierte Kopien, die neueren dichter beieinander';

  @override
  String backupEveryMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Minuten',
      one: 'Jede Minute',
    );
    return '$_temp0';
  }

  @override
  String backupEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Stunden',
      one: 'Jede Stunde',
    );
    return '$_temp0';
  }

  @override
  String backupEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Tage',
      one: 'Jeden Tag',
    );
    return '$_temp0';
  }

  @override
  String backupEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Wochen',
      one: 'Jede Woche',
    );
    return '$_temp0';
  }

  @override
  String backupKeepCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kopien behalten',
      one: '1 Kopie behalten',
    );
    return '$_temp0';
  }

  @override
  String binBackupsGoToo(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seine $count Sicherungen in $folder werden ebenfalls gelöscht.',
      one: 'Seine Sicherung in $folder wird ebenfalls gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String get binBackupsStay =>
      'Seine Sicherungen auf diesem Gerät bleiben ebenfalls.';

  @override
  String get binEmptyBackupsToo =>
      'Die Sicherungen der Notizbücher darin werden ebenfalls gelöscht.';

  @override
  String get versionsTitle => 'Frühere Versionen';

  @override
  String versionsOf(String name) {
    return '„$name“';
  }

  @override
  String get versionsNow => 'Jetzt';

  @override
  String get versionsNowBody =>
      'So ist es jetzt. Wähle einen früheren Zeitpunkt zum Vergleichen.';

  @override
  String get versionsYesterday => 'Gestern';

  @override
  String versionsWhen(String day, String time) {
    return '$day, $time';
  }

  @override
  String versionsTimeRange(String start, String end) {
    return '$start bis $end';
  }

  @override
  String get versionsPageMade => 'Seite erstellt';

  @override
  String get versionsSectionMade => 'Abschnitt erstellt';

  @override
  String get versionsGroupMade => 'Gruppe erstellt';

  @override
  String versionsPagesTouched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten',
      one: '1 Seite',
    );
    return '$_temp0';
  }

  @override
  String get versionsReading => 'Verlauf wird gelesen…';

  @override
  String get versionsNoneTitle => 'Noch keine früheren Versionen';

  @override
  String get versionsNoneBody =>
      'Sie erscheinen hier, sobald sich etwas ändert.';

  @override
  String versionsLockedTitle(String name) {
    return '„$name“ ist gesperrt';
  }

  @override
  String get versionsLockedBody =>
      'Entsperre es, um frühere Versionen zu sehen.';

  @override
  String get versionsCantTitle =>
      'Konnte dies nicht aus dem Verlauf wiederherstellen';

  @override
  String get versionsCantBody =>
      'Nichts wurde geändert. Diese Sicherungen enthalten das Notizbuch, und jede öffnet sich als neues Notizbuch.';

  @override
  String get versionsCantNoBackups =>
      'Nichts wurde geändert. Füge unter Dateien und Speicherplatz eine Sicherung hinzu, um Kopien zu behalten.';

  @override
  String get versionsSame => 'Nichts unterscheidet sich von jetzt.';

  @override
  String versionsBoxesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Felder sind jetzt anders.',
      one: '1 Feld ist jetzt anders.',
    );
    return '$_temp0';
  }

  @override
  String versionsPagesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten sind jetzt anders.',
      one: '1 Seite ist jetzt anders.',
    );
    return '$_temp0';
  }

  @override
  String versionsSectionsDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Abschnitte sind jetzt anders.',
      one: '1 Abschnitt ist jetzt anders.',
    );
    return '$_temp0';
  }

  @override
  String versionsBoxesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Felder kamen seitdem hinzu.',
      one: '1 Feld kam seitdem hinzu.',
    );
    return '$_temp0';
  }

  @override
  String get versionsShowChanges => 'Änderungen zeigen';

  @override
  String get versionsChanged => 'Seitdem geändert';

  @override
  String get versionsRemoved => 'Seitdem entfernt';

  @override
  String get versionsAdded => 'Seitdem hinzugefügt';

  @override
  String get versionsMoved => 'Seitdem verschoben';

  @override
  String get versionsRestored => 'Wiederhergestellt';

  @override
  String versionsNowIn(String name) {
    return 'Jetzt in „$name“';
  }

  @override
  String get versionsInBin => 'Im Papierkorb';

  @override
  String versionsAndSubpages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Und $count Unterseiten',
      one: 'Und 1 Unterseite',
    );
    return '$_temp0';
  }

  @override
  String versionsInsideDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten sind anders',
      one: '1 Seite ist anders',
    );
    return '$_temp0';
  }

  @override
  String get versionsShow => 'So zeigen, wie es war';

  @override
  String get versionsRestoreCopy => 'Als Kopie wiederherstellen';

  @override
  String get versionsRestoreAll => 'Alles wiederherstellen';

  @override
  String versionsConfirmTitle(String name, String when) {
    return '„$name“ auf $when zurücksetzen?';
  }

  @override
  String versionsConfirmBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten werden wie damals.',
      one: '1 Seite wird wie damals.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmReturns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten oder Abschnitte kommen zurück.',
      one: '1 Seite oder 1 Abschnitt kommt zurück.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmToBin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten oder Abschnitte kommen in den Papierkorb.',
      one: '1 Seite oder 1 Abschnitt kommt in den Papierkorb.',
    );
    return '$_temp0';
  }

  @override
  String get versionsConfirmUndo => 'Du kannst das rückgängig machen.';

  @override
  String versionsRestoredNotice(String name, String when) {
    return '„$name“ auf $when zurückgesetzt.';
  }

  @override
  String versionsCopyName(String name, String date) {
    return '$name ($date)';
  }

  @override
  String versionsCopiedNotice(String name, String date) {
    return '„$name“ wie am $date kopiert.';
  }

  @override
  String get backupNoNotebook =>
      'Diese Sicherung konnte nicht geöffnet werden, da sie keine Notizbuchdatei enthält. Nichts wurde geändert. Versuche eine neuere.';

  @override
  String get backupsHeading => 'Sicherungen';

  @override
  String backupCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count datierte Kopien',
      one: '1 datierte Kopie',
    );
    return '$_temp0';
  }

  @override
  String get versionsUndoChangedSince =>
      'Rückgängig ging nicht, weil es sich seitdem geändert hat. Nichts wurde geändert. Stelle es stattdessen über Frühere Versionen wieder her.';

  @override
  String get versionsUndoFailed =>
      'Rückgängig ging nicht. Nichts wurde geändert. Stelle es stattdessen über Frühere Versionen wieder her.';

  @override
  String get versionsChangedSinceOpen =>
      'Das hat sich geändert, seit du es geöffnet hast. Der Vergleich ist jetzt aktuell.';

  @override
  String get backupOnThisDevice => 'Auf diesem Gerät';

  @override
  String get versionsRestoreBox => 'Feld wiederherstellen';

  @override
  String get saveProblemListLocked =>
      'Deine Notizbuchliste wurde zuletzt von einem neueren Openote verwendet. Notizbücher, die du jetzt hinzufügst, umbenennst oder löschst, sind beim nächsten Start vergessen.\n\nAktualisiere Openote, um das zu beheben.';

  @override
  String get listRepaired =>
      'Deine Notizbuchliste wurde automatisch repariert.';

  @override
  String get storageNeedsUpdate =>
      'Aktualisiere zuerst Openote. Nichts wurde geändert.';

  @override
  String get storageNoFolder =>
      'Der Notizbuch-Ordner ließ sich nicht öffnen. Nichts wurde geändert.';

  @override
  String storagePicturesNotSafe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Bilder oder Zeichnungen sind noch nicht sicher im Notizbuch-Ordner. Lass das Notizbuch eine Minute geöffnet und versuche es dann erneut.',
      one:
          '1 Bild oder Zeichnung ist noch nicht sicher im Notizbuch-Ordner. Lass das Notizbuch eine Minute geöffnet und versuche es dann erneut.',
    );
    return '$_temp0';
  }

  @override
  String get storageReopen =>
      'Schließe das Notizbuch, öffne es erneut und versuche es dann noch einmal.';

  @override
  String get storageNotOpen => 'Öffne zuerst das Notizbuch.';

  @override
  String get storageBusy =>
      'Openote arbeitet gerade an einem Notizbuch. Versuche es erneut, wenn es fertig ist.';

  @override
  String get storageNoSpaceCheck =>
      'Der freie Speicherplatz ließ sich nicht prüfen, daher wurde nichts geändert.';

  @override
  String storageNeedsSpace(String needed, String free) {
    return 'Dafür werden $needed frei benötigt, der Datenträger hat $free. Nichts wurde geändert.';
  }

  @override
  String get storageInUse =>
      'Etwas anderes verwendet dieses Notizbuch. Schließe es und versuche es dann erneut.';

  @override
  String get storageFreeUpFailed =>
      'Speicher konnte nicht vollständig freigegeben werden. Deine Bilder und Zeichnungen sind sicher.';

  @override
  String get storageAlreadyUpdated => 'Bereits aktualisiert.';

  @override
  String get storageAlreadyUndone => 'Bereits rückgängig gemacht.';

  @override
  String get storageHistoryUnreadable =>
      'Der Verlauf des Notizbuchs ließ sich nicht lesen. Nichts wurde geändert.';

  @override
  String get storageNoHistory =>
      'Es gibt noch keinen Verlauf. Ändere etwas und versuche es dann erneut.';

  @override
  String storageHistoryMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Im Verlauf fehlen $count Seiten oder Abschnitte, daher wurde nichts geändert.',
      one:
          'Im Verlauf fehlt 1 Seite oder Abschnitt, daher wurde nichts geändert.',
    );
    return '$_temp0';
  }

  @override
  String get storageUpdateFailed =>
      'Die Speicherung ließ sich nicht aktualisieren. Deine Notizen sind unverändert.';

  @override
  String get storageUndoFailed =>
      'Die Aktualisierung ließ sich nicht rückgängig machen. Deine Notizen sind unverändert.';

  @override
  String get storagePartUnreadable =>
      'Ein Teil dieses Notizbuchs ließ sich nicht lesen, daher wurde nichts entfernt. Versuche es gleich noch einmal.';

  @override
  String get storageStillSaving =>
      'Wird noch gespeichert. Versuche es gleich noch einmal.';

  @override
  String get storageChangesArriving =>
      'Änderungen kommen noch an. Versuche es gleich noch einmal.';

  @override
  String get storageDeletionsUnreadable =>
      'Die letzten Löschungen ließen sich nicht prüfen, daher wurden keine Videos entfernt.';

  @override
  String get storageShrinkFailed => 'Handschrift ließ sich nicht verkleinern.';

  @override
  String get storageUpdatingTables => 'Tabellen werden aktualisiert…';

  @override
  String get storageShrinkingHandwriting => 'Handschrift wird verkleinert…';

  @override
  String get storageHandwritingShrunk => 'Handschrift verkleinert.';

  @override
  String get barHeading2 => 'Überschrift 2';

  @override
  String get barHeading3 => 'Überschrift 3';

  @override
  String get eraserArea => 'Bereich';

  @override
  String get eraserStroke => 'Strich';

  @override
  String get inkShapeFreehand => 'Freihand';

  @override
  String get inkShapeLine => 'Linie (Umschalt halten, damit sie gerade bleibt)';

  @override
  String get inkShapeArrow => 'Pfeil (Umschalt halten, damit er gerade bleibt)';

  @override
  String get inkShapeRectangle => 'Rechteck (Umschalt halten für ein Quadrat)';

  @override
  String get inkShapeEllipse => 'Ellipse (Umschalt halten für einen Kreis)';

  @override
  String get inkShapeTriangle => 'Dreieck';

  @override
  String get colourAutomatic => 'Automatisch';

  @override
  String get colourAutomaticTip =>
      'Dunkel auf hellen Seiten, hell auf dunklen Seiten';

  @override
  String get colourMore => 'Weitere Farben';

  @override
  String get colourSuggested => 'Vorschläge';

  @override
  String get colourGrid => 'Farben';

  @override
  String get colourMine => 'Meine Farben';

  @override
  String get colourMineAdd => 'Farbe mischen';

  @override
  String get colourKept => 'Wird unter „Meine Farben“ gespeichert';

  @override
  String get colourUse => 'Verwenden';

  @override
  String get colourRemove => 'Entfernen';

  @override
  String get colourRemoveTip => 'Aus „Meine Farben“ entfernen';

  @override
  String get colourRemoved => 'Farbe entfernt';

  @override
  String get colourNoHighlight => 'Keine Markierung';

  @override
  String get colourNoBackground => 'Kein Hintergrund';

  @override
  String get colourBrightness => 'Helligkeit';

  @override
  String get colourWheel => 'Farbkreis';

  @override
  String get colourBlue => 'Blau';

  @override
  String get colourRed => 'Rot';

  @override
  String get colourGreen => 'Grün';

  @override
  String get colourPurple => 'Lila';

  @override
  String get colourGold => 'Gold';

  @override
  String get colourYellow => 'Gelb';

  @override
  String get colourPink => 'Rosa';

  @override
  String get touchDrawAutoTip =>
      'Finger zeichnen nicht mehr, sobald du einen Stift benutzt';

  @override
  String get colourHighlightTitle => 'Markierfarbe';

  @override
  String get fontSearch => 'Schriftarten suchen';

  @override
  String get fontNoMatch => 'Keine passenden Schriftarten.';

  @override
  String get fontDefault => 'Standard';

  @override
  String get fontSample =>
      'Victor jagt zwölf Boxkämpfer quer über den großen Sylter Deich';

  @override
  String get objectRowSwitchToCanvas => 'Zur Leinwand wechseln';

  @override
  String get objectRowSwitchToPages => 'Zu Seiten wechseln';

  @override
  String get barUpdateOpenote => 'Openote aktualisieren';

  @override
  String get barMore => 'Mehr';

  @override
  String get menuPin => 'Anheften';

  @override
  String get menuUnpin => 'Lösen';

  @override
  String get menuPinAllPdf => 'Alle PDF-Seiten anheften';

  @override
  String get menuUnpinAllPdf => 'Alle PDF-Seiten lösen';

  @override
  String menuPinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten angeheftet.',
      one: '1 Seite angeheftet.',
    );
    return '$_temp0';
  }

  @override
  String menuUnpinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten gelöst.',
      one: '1 Seite gelöst.',
    );
    return '$_temp0';
  }

  @override
  String get menuSavePicture => 'Bild speichern unter';

  @override
  String get menuOpenPdf => 'PDF öffnen';

  @override
  String get menuShowAsWindow => 'Als Fenster zeigen';

  @override
  String get menuChangeToLink => 'In Link umwandeln';

  @override
  String get menuBackgroundColour => 'Hintergrundfarbe';

  @override
  String get menuRemoveBackground => 'Hintergrund entfernen';

  @override
  String get menuCut => 'Ausschneiden';

  @override
  String get menuPaste => 'Einfügen';

  @override
  String get menuGroup => 'Gruppieren';

  @override
  String get menuUngroup => 'Gruppierung aufheben';

  @override
  String get menuBringToFront => 'In den Vordergrund';

  @override
  String get menuSendToBack => 'In den Hintergrund';

  @override
  String get menuDelete => 'Löschen';

  @override
  String get menuDeleteKey => 'Entf';

  @override
  String get pageBackground => 'Seitenhintergrund';

  @override
  String get pictureNotHere =>
      'Das Bild ist noch nicht angekommen. Versuche es nach der Synchronisierung erneut.';

  @override
  String get pdfNotHere =>
      'Das PDF ist noch nicht angekommen. Versuche es nach der Synchronisierung erneut.';

  @override
  String savedTo(String path) {
    return 'Gespeichert unter $path.';
  }

  @override
  String get dropToAdd => 'Zum Hinzufügen ablegen';

  @override
  String dropAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente hinzugefügt.',
      one: '1 Element hinzugefügt.',
    );
    return '$_temp0';
  }

  @override
  String get dropNoFolders =>
      'Ordner lassen sich nicht hinzufügen. Lege stattdessen Dateien ab.';

  @override
  String get dropFailed => 'Das ließ sich nicht hinzufügen.';

  @override
  String linkCouldNotOpen(String address) {
    return '$address ließ sich nicht öffnen.';
  }

  @override
  String get windowTitle => 'Fenster';

  @override
  String get windowExplain =>
      'Eine Live-Ansicht eines Teils einer anderen Seite.';

  @override
  String get windowFindPage => 'Seite suchen';

  @override
  String get windowNoMatch => 'Keine passenden Seiten.';

  @override
  String get windowChangePage => 'Seite wechseln';

  @override
  String windowDragOver(String title) {
    return 'Zieh über „$title“, um auszuwählen, was gezeigt wird.';
  }

  @override
  String windowThisPage(String title) {
    return '$title (diese Seite)';
  }

  @override
  String get windowWholePage => 'Ganze Seite';

  @override
  String get windowDragArea => 'Zieh, um einen Bereich auszuwählen';

  @override
  String get windowAreaChosen => 'Bereich ausgewählt';

  @override
  String get windowInsert => 'Fenster einfügen';

  @override
  String get windowNewer => 'Aktualisiere Openote, um dieses Fenster zu sehen.';

  @override
  String get windowPageDeleted => 'Die Seite dieses Fensters wurde gelöscht.';

  @override
  String get windowOwnPage =>
      'Ein Fenster kann nicht seine ganze eigene Seite zeigen.';

  @override
  String get windowNothingYet => 'Noch nichts zu zeigen.';

  @override
  String get windowHasPasscode => 'Diese Seite hat ein Passwort.';

  @override
  String windowOpen(String title) {
    return '„$title“ öffnen';
  }

  @override
  String get windowInBin => 'Diese Seite ist im Papierkorb';

  @override
  String windowDeletedTitle(String title) {
    return '$title (gelöscht)';
  }

  @override
  String get windowDeletedPage => 'Gelöschte Seite';

  @override
  String get panelTags => 'Markierungen';

  @override
  String get panelOutline => 'Gliederung';

  @override
  String get panelLinks => 'Links';

  @override
  String panelClose(String panel) {
    return '$panel schließen';
  }

  @override
  String a11yCodeBox(String code) {
    return 'Codefeld. $code';
  }

  @override
  String a11yEquation(String equation) {
    return 'Gleichung. $equation';
  }

  @override
  String a11yFile(String name) {
    return 'Datei: $name';
  }

  @override
  String a11yFlashcard(String question) {
    return 'Karteikarte: $question';
  }

  @override
  String a11yGraph(String equation) {
    return 'Graph von $equation';
  }

  @override
  String a11yEvaluate(String equation) {
    return '$equation auswerten';
  }

  @override
  String get a11yUnknownBox => 'Unbekanntes Feld';

  @override
  String get pageTitleHint => 'Seitentitel';

  @override
  String pageTitleA11y(String title) {
    return 'Seitentitel: $title';
  }

  @override
  String canvasDuplicate(String keys) {
    return 'Duplizieren ($keys)';
  }

  @override
  String get tableHeader => 'Kopfzeile';

  @override
  String dateDayFullYear(
      String weekday, String day, String month, String year) {
    return '$weekday, $day. $month $year';
  }

  @override
  String get exportPageFailed =>
      'Diese Seite ließ sich nicht exportieren. Öffne sie in Openote und exportiere sie einzeln.';

  @override
  String expPagesPictured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Seiten sind als Bilder enthalten, da sie sich nicht normal zeichnen ließen.',
      one:
          '1 Seite ist als Bild enthalten, da sie sich nicht normal zeichnen ließ.',
    );
    return '$_temp0';
  }

  @override
  String expPagesNotExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Seiten ließen sich nicht exportieren. Öffne jede und exportiere sie einzeln.',
      one:
          '1 Seite ließ sich nicht exportieren. Öffne sie und exportiere sie einzeln.',
    );
    return '$_temp0';
  }

  @override
  String get planUntitledSection => 'Abschnitt ohne Titel';

  @override
  String get planRepeats =>
      'Wiederholt sich. Spätere Termine werden nicht gezeigt.';

  @override
  String get planOnline => 'Online';

  @override
  String get calNoAddress => 'Füge eine Kalenderadresse ein.';

  @override
  String get calUnreadableFile => 'Die Datei ließ sich nicht lesen.';

  @override
  String get calNotAddress => 'Das ist keine Webadresse.';

  @override
  String calTooBig(String size) {
    return 'Der Kalender ist zu groß. Die Grenze ist $size MB.';
  }

  @override
  String get calNotCalendar => 'Unter dieser Adresse ist kein Kalender.';

  @override
  String get calNeedsPassword =>
      'Dieser Kalender braucht ein Passwort. Nimm stattdessen seine private Adresse. In Google Kalender: Einstellungen ▸ dein Kalender ▸ „Privatadresse im iCal-Format“.';

  @override
  String get calNotFound =>
      'Unter dieser Adresse ist nichts. Prüfe, ob sie abgelaufen ist.';

  @override
  String get calBusy =>
      'Der Kalenderserver ist ausgelastet. Versuche es in ein paar Minuten erneut.';

  @override
  String get calServerProblem =>
      'Der Kalenderserver hat ein Problem. Versuche es später erneut.';

  @override
  String calStatus(String code) {
    return 'Der Kalender ließ sich nicht laden (Fehler $code).';
  }

  @override
  String get calUnreachable =>
      'Die Adresse war nicht erreichbar. Prüfe sie und deine Verbindung.';

  @override
  String get calInsecure =>
      'Keine sichere Verbindung zu diesem Server möglich.';

  @override
  String get calTimeout => 'Der Server hat zu lange nicht geantwortet.';

  @override
  String get calUnfinished =>
      'Der Kalender wurde nicht vollständig heruntergeladen. Lade die .ics-Datei herunter und füge ihren Speicherort hier ein.';

  @override
  String get calUnknown => 'Der Kalender ließ sich nicht laden.';

  @override
  String get exportFolderExists => 'Diesen Ordner gibt es schon.';

  @override
  String get importThisFolder => 'Diesen Ordner importieren';

  @override
  String get exportColumn => 'Spalte';

  @override
  String get exportWindowLocked => 'Fenster zu einer gesperrten Seite';

  @override
  String exportWindowOnto(String title) {
    return 'Fenster: $title';
  }

  @override
  String get exportMdNoDrawing =>
      'Markdown kann die Zeichnung dieser Seite nicht zeigen. Exportiere sie als PDF, um sie zu sehen.';

  @override
  String get importTitle => 'Notizen werden importiert';

  @override
  String get importArriveNote =>
      'Seiten erscheinen in der Seitenleiste, sobald sie ankommen. Du kannst sie sofort verwenden.';

  @override
  String get importHide => 'Ausblenden';

  @override
  String get importStop => 'Import beenden';

  @override
  String importPagesOf(int done, int total) {
    return '$done von $total Seiten';
  }

  @override
  String get importFailedTitle => 'Import fehlgeschlagen';

  @override
  String get importCancelledTitle => 'Import abgebrochen';

  @override
  String get importReadyTitle => 'Notizbuch bereit';

  @override
  String get importOpenNotebook => 'Notizbuch öffnen';

  @override
  String get importNoLocation => 'Die Datei ließ sich nicht lesen.';

  @override
  String importFileDone(String what) {
    return '$what importiert.';
  }

  @override
  String importFileDoneSkipped(String what, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$what importiert. $count Abschnitte ließen sich nicht lesen.',
      one: '$what importiert. 1 Abschnitt ließ sich nicht lesen.',
    );
    return '$_temp0';
  }

  @override
  String get importNothingReadable => 'In dieser Datei ließ sich nichts lesen.';

  @override
  String get importFileFailed => 'Die Datei ließ sich nicht importieren.';

  @override
  String importLostSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Abschnitte, werden erneut versucht',
      one: '1 Abschnitt, wird erneut versucht',
    );
    return '$_temp0';
  }

  @override
  String importLostPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten, werden erneut versucht',
      one: '1 Seite, wird erneut versucht',
    );
    return '$_temp0';
  }

  @override
  String importLostInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Handschrift auf $count Seiten',
      one: 'Handschrift auf 1 Seite',
    );
    return '$_temp0';
  }

  @override
  String importLostPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bilder',
      one: '1 Bild',
    );
    return '$_temp0';
  }

  @override
  String importLostFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien',
      one: '1 Datei',
    );
    return '$_temp0';
  }

  @override
  String arrivalPages(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n Seiten',
      one: '1 Seite',
    );
    return '$_temp0';
  }

  @override
  String arrivalPictures(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n Bilder',
      one: '1 Bild',
    );
    return '$_temp0';
  }

  @override
  String arrivalStrokes(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n Handschriftstriche',
      one: '1 Handschriftstrich',
    );
    return '$_temp0';
  }

  @override
  String arrivalTags(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n Markierungen',
      one: '1 Markierung',
    );
    return '$_temp0';
  }

  @override
  String listAnd(String first, String last) {
    return '$first und $last';
  }

  @override
  String importCsvCapped(int count, int total, int rows, int columns) {
    return '$count von $total Zeilen importiert. Eine Tabelle fasst bis zu $rows × $columns.';
  }

  @override
  String get importUntitledNotebook => 'Notizbuch ohne Titel';

  @override
  String get importUnnamedSection => 'Abschnitt';

  @override
  String get importUnnamedPage => 'Importierte Seite';

  @override
  String get importUnnamedFile => 'Datei';

  @override
  String get importOneNoteSection => 'OneNote-Abschnitt';

  @override
  String get importReadingSection => 'Abschnitt wird gelesen…';

  @override
  String importPageOf(int done, int total) {
    return 'Seite $done von $total wird importiert…';
  }

  @override
  String unfinishedStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import gestoppt, $count Seiten fehlen noch.',
      one: 'Import gestoppt, 1 Seite fehlt noch.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedStoppedSome =>
      'Import gestoppt, einige Seiten fehlen noch.';

  @override
  String unfinishedArriving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import läuft noch: $count Seiten fehlen.',
      one: 'Import läuft noch: 1 Seite fehlt.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedArrivingSome => 'Einige Seiten kommen noch.';

  @override
  String get unfinishedFinishNow => 'Jetzt fertigstellen';

  @override
  String get unfinishedLeave => 'Nicht fertigstellen';

  @override
  String get graphSignedOut =>
      'Deine Microsoft-Anmeldung ist abgelaufen. Melde dich erneut an.';

  @override
  String get graphNoSignInSetUp =>
      'Diese Openote-Version kann sich nicht bei Microsoft anmelden.';

  @override
  String get graphNoBrowser =>
      'Der Browser ließ sich zum Anmelden nicht öffnen.';

  @override
  String get graphSignInUnfinished =>
      'Die Anmeldung wurde nicht abgeschlossen, daher wurde nichts importiert.';

  @override
  String get graphSignInMismatch =>
      'Diese Anmeldung passte nicht und wurde abgelehnt.';

  @override
  String get graphUnreachable =>
      'Microsoft war nicht erreichbar. Prüfe deine Internetverbindung. Importierte Seiten sind sicher.';

  @override
  String get graphUnreadableReply =>
      'Die Antwort von Microsoft ließ sich nicht lesen.';

  @override
  String get graphNotApproved =>
      'Deine Organisation hat Openote nicht freigegeben. Möglicherweise muss eine Administration es erlauben.';

  @override
  String get graphAppRefused =>
      'Microsoft hat diese Openote-Version abgelehnt. Es liegt nicht an deinem Konto. Melde dieses Problem.';

  @override
  String get graphNeedsPermission =>
      'Openote braucht deine Erlaubnis, um deine Notizbücher zu lesen.';

  @override
  String get graphSignInRefused =>
      'Microsoft hat die Anmeldung nicht abgeschlossen.';

  @override
  String get graphBusy =>
      'Microsoft ist ausgelastet. Versuche es später erneut.';

  @override
  String get graphReadFailed => 'Aus OneNote ließ sich nichts lesen.';

  @override
  String get graphNotebookRefused =>
      'Microsoft erlaubt Openote nicht, dieses Notizbuch zu lesen.';

  @override
  String get graphNotebookGone => 'Dieses Notizbuch ist nicht mehr in OneNote.';

  @override
  String get graphStopped => 'Gestoppt.';

  @override
  String get graphPageFailed => 'Anmeldung fehlgeschlagen';

  @override
  String get graphPageSignedIn => 'Angemeldet';

  @override
  String get graphPageClose => 'Du kannst diesen Tab schließen.';

  @override
  String get graphPageBack =>
      'Du kannst diesen Tab schließen und zu Openote zurückkehren.';

  @override
  String get graphLinkNotUnderstood =>
      'Das ist kein OneNote-Link. Füge den ganzen Link ein.';

  @override
  String get graphLinkNotOpenable =>
      'Microsoft konnte den Link nicht öffnen. Er ist vielleicht abgelaufen oder du hast keinen Zugriff.';

  @override
  String get graphWrongAccountKind =>
      'Dieser Link braucht eine andere Art von Konto. Nimm ein anderes Konto.';

  @override
  String get graphLinkPersonalSoon =>
      'Links zu privaten Notizbüchern sind noch nicht möglich. Nimm stattdessen eine Datei.';

  @override
  String get graphLinkNotPublic =>
      'Dieser Link verlangt eine Anmeldung. Bitte die Besitzerin oder den Besitzer, ihn für alle mit dem Link freizugeben, und füge ihn dann erneut ein.';

  @override
  String get graphNoBrowserComponent =>
      'Auf diesem Gerät fehlt der Browser-Teil, den Openote für Links braucht. Nimm stattdessen eine Datei.';

  @override
  String get oneNoteLinkPartHidden =>
      'Ein Teil dieses Notizbuchs ist über den Link nicht freigegeben. Bitte die Besitzerin oder den Besitzer, alles freizugeben.';

  @override
  String get linkStageOpening => 'Der Link wird geöffnet…';

  @override
  String get linkStageWaiting => 'Warten, bis Microsoft das Notizbuch zeigt…';

  @override
  String get linkStageListing =>
      'Die Dateien des Notizbuchs werden aufgelistet…';

  @override
  String linkStageDownloading(int done, int total) {
    return 'Abschnitt $done von $total wird heruntergeladen…';
  }

  @override
  String linkStageReading(int done, int total) {
    return 'Abschnitt $done von $total wird gelesen…';
  }

  @override
  String linkAmountOf(int done, int total) {
    return '$done von $total MB';
  }

  @override
  String get linkStageSlow => 'Es läuft noch. Microsoft antwortet langsam.';

  @override
  String get graphLinkStalled =>
      'Microsoft antwortet nicht mehr. Prüfe deine Verbindung und versuche es erneut.';

  @override
  String get linkTryAgain => 'Erneut versuchen';

  @override
  String get pictureMissingWhy => 'Dieses Bild ist nicht in der Datei.';

  @override
  String get graphNoBrowserLinux =>
      'Für Links braucht Openote WebKitGTK. Installiere „libwebkit2gtk-4.1-0“ (Debian, Ubuntu) oder „webkit2gtk4.1“ (Fedora) und versuche es dann erneut.';

  @override
  String get oneNoteLinkHint => 'Link hier einfügen';

  @override
  String graphMicrosoftSaid(String reason) {
    return 'Microsoft meldet: $reason';
  }

  @override
  String get updateDownloadBroken =>
      'Der Download wurde nicht fertig oder ist beschädigt, daher wurde nichts installiert. Prüfe deine Internetverbindung und versuche es erneut.';

  @override
  String get updateNotVerified =>
      'Es ließ sich nicht bestätigen, dass dieses Update von Openote stammt, daher wurde nichts installiert. Prüfe deine Internetverbindung und versuche es erneut, oder lade es selbst herunter.';

  @override
  String get updateInstallerFailed =>
      'Das Installationsprogramm ließ sich nicht starten.';

  @override
  String get updateReadMore => 'Mehr dazu auf der Download-Seite.';

  @override
  String get updateShowMore => 'Mehr zeigen';

  @override
  String get updateShowLess => 'Weniger zeigen';

  @override
  String shellSaveProblemTip(String problem) {
    return '$problem Für Details drücken.';
  }

  @override
  String get penTestInstructions =>
      'Zeichne in das Feld, halte den Stift darüber und drücke seine Tasten. Kopiere dann die Ergebnisse in deine Meldung.';

  @override
  String get penTestDrawHere => 'Hier zeichnen und darüber halten';

  @override
  String get keyCtrl => 'Strg';

  @override
  String get keyShift => 'Umschalt';

  @override
  String get keyEnter => 'Enter';

  @override
  String get keyEsc => 'Esc';

  @override
  String get keySpace => 'Leertaste';

  @override
  String get keyBackspace => 'Rücktaste';

  @override
  String get keyPageUp => 'Bild↑';

  @override
  String get keyPageDown => 'Bild↓';

  @override
  String get keyHome => 'Pos1';

  @override
  String get keyEnd => 'Ende';

  @override
  String get keyMenu => 'Menütaste';

  @override
  String get keyRightClick => 'Rechtsklick';

  @override
  String get kmAnywhere => 'Überall';

  @override
  String get kmWriting => 'Schreiben';

  @override
  String get kmPage => 'Seite';

  @override
  String get kmEquations => 'Formeln';

  @override
  String get kmTables => 'Tabellen';

  @override
  String get kmCodeBoxes => 'Codefelder';

  @override
  String get kmBoards => 'Boards';

  @override
  String get kmPdf => 'PDF-Anzeige';

  @override
  String get kmFind => 'Suchen';

  @override
  String get kmKeysAfterWord => 'Tab nach einem Wort';

  @override
  String get kmKeysJustType => 'Einfach lostippen';

  @override
  String get kmKeysWrap => '( \" * … bei markiertem Text';

  @override
  String kmKeysSymbol(String space) {
    return 'Backslash, Name, dann $space';
  }

  @override
  String get kmKeysSlash => '/ dann eine Zahl';

  @override
  String kmKeysEqualsSpace(String space) {
    return '= dann $space';
  }

  @override
  String kmKeysLeaveTable(String esc) {
    return '$esc, oder ↓ in der letzten Zeile';
  }

  @override
  String kmKeysAddCard(String enter, String label) {
    return '$enter auf „$label“';
  }

  @override
  String get boardAddCard => 'Karte hinzufügen';

  @override
  String get kmThisList => 'Diese Liste';

  @override
  String get kmNextPrevPage => 'Nächste / vorherige Seite';

  @override
  String get kmNextPrevSection => 'Nächster / vorheriger Abschnitt';

  @override
  String get kmNewPage => 'Neue Seite nach dieser';

  @override
  String get kmNewSubpage => 'Neue Unterseite';

  @override
  String get kmSidebar => 'Seitenleiste aus- oder einblenden';

  @override
  String get kmNewEquation =>
      'Neue Formel, oder die markierten Wörter in eine verwandeln';

  @override
  String get kmNewEquationLine => 'Neue Formel in eigener Zeile';

  @override
  String get kmMoveAround =>
      'Zwischen Seitenleiste, Symbolleiste, Seite, Bereich und Pop-ups wechseln';

  @override
  String kmReview(String review, String enter, String del) {
    return '$review (nur Englisch). ↑ und ↓ wechseln, $enter übernimmt, $del ignoriert';
  }

  @override
  String get kmMenu => 'Menü hier öffnen, oder das Menü des markierten Felds';

  @override
  String get kmBack => 'Einen Schritt zurück';

  @override
  String get kmBoldItalicUnderline => 'Fett / kursiv / unterstrichen';

  @override
  String get kmTableOrIndent => 'Tabelle beginnen. Am Zeilenanfang einrücken';

  @override
  String get kmItalicLadder => 'Kursiv. Nochmal für fett, dann beides';

  @override
  String get kmMarkdownLadders =>
      'Code / tiefgestellt, dann durchgestrichen / hochgestellt / kursiv, dann fett / Formel';

  @override
  String get kmSubSuper => 'Tiefgestellt / hochgestellt (H₂O, x²)';

  @override
  String get kmColour => 'Auswahl einfärben. Nochmal zum Entfernen';

  @override
  String get kmCase =>
      'Auswahl in GROSSBUCHSTABEN. Nochmal für Kleinbuchstaben';

  @override
  String get menuChangeCase => 'Groß-/Kleinschreibung';

  @override
  String kmTagLine(String tags) {
    return 'Zeile markieren: $tags';
  }

  @override
  String get kmPaste => 'Einfügen';

  @override
  String get kmUnicode => 'Zeichen und seinen U+-Code tauschen';

  @override
  String get kmWrap => 'Um die Auswahl setzen';

  @override
  String get kmSelectNextBox => 'Nächstes / vorheriges Feld auswählen';

  @override
  String get kmSelectNearest => 'Nächstes Feld in dieser Richtung auswählen';

  @override
  String get kmEditBox => 'Markiertes Feld bearbeiten';

  @override
  String get kmWriteInBox => 'Im markierten Feld schreiben';

  @override
  String kmMoveBox(String shift) {
    return 'Feld verschieben ($shift dazu für 1 px)';
  }

  @override
  String get kmTools => 'Auswählen, Text, Stift, Textmarker, Radierer';

  @override
  String get kmCopyBoxes => 'Felder kopieren / ausschneiden / einfügen';

  @override
  String get kmDuplicateBox => 'Feld duplizieren';

  @override
  String get kmGroup => 'Gruppieren / Gruppierung aufheben';

  @override
  String get kmDelete => 'Auswahl löschen';

  @override
  String get kmRedo => 'Wiederholen';

  @override
  String get kmPrint => 'Seite drucken';

  @override
  String get kmZoom => 'Vergrößern / verkleinern';

  @override
  String get kmResetZoom => 'Zoom zurücksetzen';

  @override
  String get kmEqStart => 'Neue Formel';

  @override
  String get kmEqFinish => 'Fertig und weiterschreiben';

  @override
  String get kmEqNextEmpty => 'Nächstes / vorheriges leeres Feld';

  @override
  String get kmEqLeftRight => 'Weitergehen, auch in Brüche und Wurzeln hinein';

  @override
  String get kmEqUpDown => 'Zwischen oben und unten oder Zeilen wechseln';

  @override
  String get kmEqSymbols => 'Symbole per Name, etwa \\alpha oder \\sqrt';

  @override
  String get kmEqFraction => 'Ein Bruch, etwa 1/2';

  @override
  String get kmEqBecome => 'Werden zu ≤ ≥ ≠ →';

  @override
  String get kmEqSpace => 'Ein Leerzeichen, oder Symbolname abschließen';

  @override
  String get kmEqBackspace =>
      'Vor dem Löschen erst in Bruch oder Wurzel hineingehen';

  @override
  String get kmSubSuperShort => 'Tiefgestellt / hochgestellt';

  @override
  String get kmEqClipboard => 'Als LaTeX kopieren, ausschneiden oder einfügen';

  @override
  String get kmNewRow => 'Neue Zeile';

  @override
  String get kmNewColumn => 'Neue Spalte';

  @override
  String get kmEqAnswer => 'Ergebnis einfügen';

  @override
  String get kmTableTab =>
      'Nächste / vorherige Zelle. In der letzten kommt eine Zeile dazu';

  @override
  String get kmTableArrows => 'Zwischen Zellen wechseln';

  @override
  String get kmTableEnter =>
      'Zelle darunter. In der letzten kommt eine Zeile dazu';

  @override
  String get kmTableNewLine => 'Neue Zeile in der Zelle';

  @override
  String get kmTableLeave => 'Tabelle verlassen';

  @override
  String get kmTableMenu => 'Zeile oder Spalte einfügen oder löschen';

  @override
  String get kmIndent => 'Einrücken';

  @override
  String get kmBoardOpen =>
      'Board öffnen. Nochmal, um eine Karte zu bearbeiten';

  @override
  String get kmBoardArrows => 'Zwischen Karten und Spalten wechseln';

  @override
  String get kmBoardMove => 'Karte verschieben';

  @override
  String get kmBoardNew => 'Neue Karte';

  @override
  String get kmBoardDelete => 'Karte löschen';

  @override
  String get kmBoardLeave => 'Board verlassen';

  @override
  String kmStudyShow(String good) {
    return 'Antwort zeigen. Nochmal für $good';
  }

  @override
  String kmStudyGrade(String grades) {
    return 'Bewerten: $grades';
  }

  @override
  String get kmStudySave => 'Karteikarte speichern';

  @override
  String get kmPdfPage => 'Vorherige / nächste Seite';

  @override
  String get kmFirstLast => 'Erste / letzte Seite';

  @override
  String get kmScroll => 'Scrollen';

  @override
  String get kmSelectAllCopy => 'Alles auswählen / kopieren';

  @override
  String get kmFindOpen => 'Suchleiste öffnen';

  @override
  String get kmFindMatch => 'Nächster / vorheriger Treffer';

  @override
  String get startBlockedTitle =>
      'Openote kann nicht in diesem Ordner speichern';

  @override
  String get startBlockedGuarded =>
      'Der „Überwachte Ordnerzugriff“ der Windows-Sicherheit blockiert Openote.';

  @override
  String get startBlockedDenied => 'Openote darf hier nicht speichern.';

  @override
  String get startBlockedFailed => 'Openote konnte hier nicht speichern.';

  @override
  String get startNotebooksIn => 'Deine Notizbücher liegen in:';

  @override
  String get startNotesSafe => 'Deine Notizen sind sicher und unverändert.';

  @override
  String get startCopying => 'Notizbücher werden kopiert…';

  @override
  String get startCopyNotebooks => 'Notizbücher kopieren';

  @override
  String startCopiesTo(String folder) {
    return 'Kopiert sie nach $folder. Die Originale bleiben.';
  }

  @override
  String get startCopyFailed => 'Die Notizbücher ließen sich nicht kopieren.';

  @override
  String get startAllowHere => 'Oder erlaube Openote, hier zu speichern';

  @override
  String get startAllowSteps =>
      '1. Öffne Windows-Sicherheit und dann Viren- & Bedrohungsschutz.\n2. Wähle unter Ransomware-Schutz die Option Ransomware-Schutz verwalten.\n3. Wähle App über überwachten Ordnerzugriff zulassen, dann Zulässige App hinzufügen, und wähle Openote aus.\n4. Starte Openote neu.';

  @override
  String get startFailedTitle => 'Openote konnte nicht starten';

  @override
  String get startFailedBody =>
      'Deine Notizen sind nicht betroffen. Melde das Problem und füge die Angaben unten bei.';

  @override
  String get nbSomeInkLeftOut =>
      ' Etwas Handschrift ließ sich nicht lesen und wurde weggelassen.';

  @override
  String get insertPickerFailed => 'Die Dateiauswahl ließ sich nicht öffnen.';

  @override
  String get insertTableNoRows => 'Diese Datei enthält keine Zeilen.';

  @override
  String get insertVideoFailed => 'Das Video ließ sich nicht hinzufügen.';

  @override
  String get insertNoOtherPages => 'Noch keine anderen Seiten.';

  @override
  String get insertOpeningPdf => 'PDF wird geöffnet…';

  @override
  String insertImportingPage(int done, int total) {
    return 'Seite $done von $total wird importiert…';
  }

  @override
  String get commonDetails => 'Details';

  @override
  String get fileOpenInApp => 'In deiner üblichen App öffnen';

  @override
  String get commonSaveCopy => 'Kopie speichern';

  @override
  String get pdfOpenToRead => 'Zum Lesen und Kopieren öffnen';

  @override
  String pdfPagesOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten. Zum Lesen und Kopieren öffnen.',
      one: '1 Seite. Zum Lesen und Kopieren öffnen.',
    );
    return '$_temp0';
  }

  @override
  String get linkCantOpen => 'Openote kann diesen Link nicht öffnen';

  @override
  String get linkOpenFailed => 'Der Link ließ sich nicht öffnen.';

  @override
  String get fileMissing => 'Die Datei fehlt.';

  @override
  String get fileTooBigToImport => 'Diese Datei ist zu groß zum Übernehmen.';

  @override
  String get fileNotReadableToImport =>
      'Diese Datei konnte nicht gelesen werden.';

  @override
  String get fileNoApp =>
      'Keine App auf diesem Gerät öffnet diese Art von Datei. Speichere stattdessen eine Kopie.';

  @override
  String get videoNoApp =>
      'Keine App auf diesem Gerät öffnet diese Art von Datei.';

  @override
  String get fileOpenFailed => 'Die Datei ließ sich nicht öffnen.';

  @override
  String get fileRunTitle => 'Diese Datei ausführen?';

  @override
  String get fileRunBody =>
      'Diese Datei ist ein Programm, sie zu öffnen führt sie aus. Führe sie nur aus, wenn du weißt, was sie ist und woher sie kommt.';

  @override
  String get fileSaveCopyInstead => 'Stattdessen Kopie speichern';

  @override
  String get fileRunIt => 'Ausführen';

  @override
  String get copyFailed => 'Die Kopie ließ sich nicht speichern.';

  @override
  String get pdfNotHereYet =>
      'Noch nicht da. Vielleicht wird noch synchronisiert.';

  @override
  String get pictureMissing => 'Bild fehlt';

  @override
  String get videoDefaultName => 'Aufnahme';

  @override
  String get videoClosePlayer => 'Player schließen';

  @override
  String get videoPlayHere => 'Hier abspielen';

  @override
  String get videoOpenInPlayer => 'Im üblichen Player öffnen';

  @override
  String get videoWhyCantPlay => 'Warum lässt sich das hier nicht abspielen?';

  @override
  String get videoNoFile => 'Dieses Video hat keine Datei';

  @override
  String get videoNotInCopy =>
      'Dieses Video ist nicht in dieser Kopie des Notizbuchs';

  @override
  String get videoPlayFailed => 'Dieses Video ließ sich nicht abspielen.';

  @override
  String get videoPlay => 'Abspielen';

  @override
  String get videoPause => 'Pause';

  @override
  String get videoMute => 'Ton aus';

  @override
  String get videoUnmute => 'Ton an';

  @override
  String get videoFullScreen => 'Vollbild';

  @override
  String get videoExitFullScreen => 'Vollbild beenden';

  @override
  String get videoPosition => 'Stelle im Video';

  @override
  String videoPlaysElsewhere(String size) {
    return '$size · spielt im üblichen Player';
  }

  @override
  String get videoNeedsPackage => 'Zum Abspielen hier fehlt noch ein Paket';

  @override
  String videoLinuxAdvice(String commands) {
    return 'Openote spielt Videos über libmpv ab, das nicht installiert ist.\n\n$commands\n\nDie .deb- und .rpm-Pakete installieren es selbst. Das passiert meist nur, wenn Openote von Hand entpackt wurde.';
  }

  @override
  String get mediaLinkTitle => 'Video oder Link hinzufügen';

  @override
  String get mediaLinkBody =>
      'Ein Link öffnet sich im Browser. Nutze ihn für ein Video auf YouTube oder anderswo im Netz.';

  @override
  String get mediaLinkNeedsHttp =>
      'Verwende eine Webadresse, die mit http oder https beginnt.';

  @override
  String get mediaLinkName => 'Name (optional)';

  @override
  String get mediaLinkExample => 'Vorlesung 7: Wahrheitstabellen';

  @override
  String get mediaLinkChooseFile => 'Datei wählen';

  @override
  String get mediaLinkAdd => 'Link hinzufügen';

  @override
  String get mediaCopying => 'Wird ins Notizbuch kopiert';

  @override
  String get mediaCopyStopClose => 'Abbrechen und schließen';

  @override
  String get mediaCopyKeep => 'Weiter kopieren';

  @override
  String get mediaCopyLeaveBody =>
      'Wenn du jetzt schließt, wird das Kopieren abgebrochen und der kopierte Teil entfernt.';

  @override
  String get mediaCopyLeaveTitle => 'Es wird noch ein Video kopiert';

  @override
  String mediaCopyProgress(int percent, String size) {
    return '$percent % von $size';
  }

  @override
  String codeRunTip(String keys) {
    return 'Ausführen ($keys)';
  }

  @override
  String get codeCopy => 'Code kopieren';

  @override
  String get codeClearOutput => 'Ausgabe löschen';

  @override
  String codeShowingFirst(int count) {
    return 'Die ersten $count Zeilen werden angezeigt.';
  }

  @override
  String get codeLanguage => 'Sprache';

  @override
  String get codeOutput => 'Ausgabe';

  @override
  String get codeError => 'Fehler';

  @override
  String get codeGroupRunsHere => 'Läuft auf diesem Gerät';

  @override
  String get codeGroupCFamily => 'C-Familie';

  @override
  String get codeGroupCommon => 'Gängige Sprachen';

  @override
  String get codeGroupWeb => 'Webseiten';

  @override
  String get codeGroupMaths => 'Mathematik und Statistik';

  @override
  String get codeGroupHardware => 'Hardware';

  @override
  String get codeGroupFunctional => 'Funktional und logisch';

  @override
  String get codeGroupData => 'Datendateien';

  @override
  String get codeGroupTerminal => 'Terminal';

  @override
  String get codeGroupPlain => 'Einfach';

  @override
  String get codeGroupRecent => 'Zuletzt';

  @override
  String get codeSearch => 'Sprachen suchen';

  @override
  String get codeNoMatch => 'Keine passende Sprache.';

  @override
  String get codePlainText => 'Nur Text';

  @override
  String get codePseudocode => 'Pseudocode';

  @override
  String get codeAssembly => 'Assembler';

  @override
  String get codeRunStartFailed => 'Dieser Code ließ sich nicht ausführen.';

  @override
  String get codeNothingReadable => 'Der Code hat nichts Lesbares ausgegeben.';

  @override
  String codeStopped(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Nach $seconds Sekunden gestoppt.',
      one: 'Nach 1 Sekunde gestoppt.',
    );
    return '$_temp0';
  }

  @override
  String codeNoRunner(String language) {
    return '$language kann auf diesem Gerät nicht ausgeführt werden.';
  }

  @override
  String get codeSqlUnsafe =>
      'SQL kann auf diesem Gerät nicht sicher laufen und wurde daher nicht ausgeführt.';

  @override
  String get codeDone => 'Fertig.';

  @override
  String get codeDoneNothingPrinted => 'Fertig. Es wurde nichts ausgegeben.';

  @override
  String codeTablesOnPage(String names) {
    return 'Tabellen auf dieser Seite: $names';
  }

  @override
  String get codeNoTablesYet =>
      'Noch keine. Füge dieser Seite eine Tabelle hinzu.';

  @override
  String get codeCantRun => 'Diese Openote-Version kann keinen Code ausführen.';

  @override
  String codeOutputCut(int size) {
    return 'Ausgabe bei $size KB abgeschnitten.';
  }

  @override
  String get boardColTodo => 'Zu erledigen';

  @override
  String get boardColDoing => 'In Arbeit';

  @override
  String get boardColDone => 'Erledigt';

  @override
  String get boardNewColumn => 'Neue Spalte';

  @override
  String get boardEditCard => 'Karte bearbeiten';

  @override
  String get boardDeleteCard => 'Karte löschen';

  @override
  String get boardAddColumn => 'Spalte hinzufügen';

  @override
  String get boardDeleteEmptyColumn => 'Diese leere Spalte löschen';

  @override
  String get mathDoorShapes => 'Strukturen';

  @override
  String get mathDoorOperators => 'Operatoren';

  @override
  String get mathDoorCompare => 'Vergleich';

  @override
  String get mathDoorCalculus => 'Analysis';

  @override
  String get mathDoorGreek => 'Griechisch';

  @override
  String get mathDoorSets => 'Mengen';

  @override
  String get mathDoorFunctions => 'Funktionen';

  @override
  String get mathDoorSubjects => 'Fächer';

  @override
  String get mathTipShapes =>
      'Potenzen, Wurzeln, Klammern, Matrizen und Akzente';

  @override
  String get mathTipOperators => 'Plus-minus, mal, geteilt und mehr';

  @override
  String get mathTipCompare => 'Gleich, Ungleichungen und Pfeile';

  @override
  String get mathTipCalculus =>
      'Ableitungen, Integrale, Grenzwerte, Summen und Produkte';

  @override
  String get mathTipGreek => 'Alle griechischen Buchstaben';

  @override
  String get mathTipSets => 'Elemente, Teilmengen, Zahlenmengen und Logik';

  @override
  String get mathTipFunctions => 'sin, cos, log und mehr';

  @override
  String get mathTipSubjects => 'Geometrie, Statistik und Naturwissenschaften';

  @override
  String get mathCatBuild => 'Strukturen';

  @override
  String get mathCatCommon => 'Häufig';

  @override
  String get mathCatSets => 'Mengen und Logik';

  @override
  String get mathCatStats => 'Statistik';

  @override
  String get mathCatGeometry => 'Geometrie';

  @override
  String get mathCatScience => 'Naturwissenschaften';

  @override
  String get mathSearchHint => 'Suchen, etwa „ungleich“ oder „Theta“';

  @override
  String mathSearchFirst(String enter) {
    return '$enter wählt den ersten Treffer';
  }

  @override
  String mathNoButton(String more, String writeLatex) {
    return 'Dafür gibt es noch keine Schaltfläche. Alles lässt sich unter $more ▸ $writeLatex schreiben.';
  }

  @override
  String get mathFindSymbol => 'Symbol nach Namen suchen';

  @override
  String get mathWriteLatex => 'LaTeX schreiben';

  @override
  String get mathWritingLatex =>
      'LaTeX schreiben. Alles, was die Schaltflächen nicht können, gehört hierher.';

  @override
  String get mathBackToButtons => 'Zurück zu den Schaltflächen';

  @override
  String get mathLatexHint =>
      'LaTeX oder einfache Mathe, etwa \\sum_(n=1)^oo 1/n^2';

  @override
  String mathTips(String space) {
    return '1/2 ergibt einen Bruch · \\sqrt \\sum \\theta · = und dann $space rechnet es aus · Tab springt zum nächsten Feld';
  }

  @override
  String get mathButtonsCantShow =>
      'Die Schaltflächen können das nicht darstellen, daher bleibt es LaTeX.';

  @override
  String mathButtonsCantShowBit(String bit) {
    return 'Die Schaltflächen können „$bit“ noch nicht darstellen, daher bleibt es LaTeX.';
  }

  @override
  String get mathGraph => 'Graph';

  @override
  String get mathGraphTip => 'Diese Gleichung daneben als Graph zeichnen';

  @override
  String get mathEvaluate => 'Auswerten';

  @override
  String get mathEvaluateTip => 'Werte in diese Gleichung einsetzen, daneben';

  @override
  String get mathDegrees => 'Grad. Klicken für Bogenmaß.';

  @override
  String get mathRadians => 'Bogenmaß. Klicken für Grad.';

  @override
  String get mathResetView => 'Ansicht zurücksetzen';

  @override
  String get mathAsDecimal => 'Als Dezimalzahl';

  @override
  String get mathAsFraction => 'Als Bruch';

  @override
  String get mathWorkAgain => 'Neu berechnen';

  @override
  String get mathFigures => 'Stellen';

  @override
  String get mathAuto => 'Auto';

  @override
  String get mathNothingToGraph => 'Noch nichts zu zeichnen.';

  @override
  String get mathNothingToWorkOut => 'Noch nichts zu berechnen.';

  @override
  String get mathCantWorkOutYet =>
      'Hier steckt etwas drin, das Openote noch nicht berechnen kann.';

  @override
  String get mathOneEquals => 'Verwende nur ein Gleichheitszeichen.';

  @override
  String get mathVerticalNeedsNumber =>
      'Eine senkrechte Linie braucht eine Zahl, etwa x = 3.';

  @override
  String get mathXBothSides =>
      'x steht auf beiden Seiten, daher lässt es sich nicht zeichnen.';

  @override
  String get mathStartWithY => 'Beginne mit y =, um es zu zeichnen.';

  @override
  String get mathVerticalNoValue =>
      'Eine senkrechte Linie hat keinen Wert zum Berechnen.';

  @override
  String get mathCantRead => 'Das ließ sich nicht lesen.';

  @override
  String get mathCantWorkOut => 'Das ließ sich nicht berechnen.';

  @override
  String get mathOneSide => 'Verwende nur eine Seite des Gleichheitszeichens.';

  @override
  String get mathLogBase => 'Ein Logarithmus braucht eine Basis über 1.';

  @override
  String get mathFactorial => 'Eine Fakultät braucht eine ganze Zahl ab 0.';

  @override
  String get mathOneLetterLeft =>
      'Stell einen Buchstaben allein auf die linke Seite und setze dann Werte ein.';

  @override
  String get mathTooDeep => 'Zu viele verschachtelte Klammern.';

  @override
  String get mathEndsEarly => 'Es hört zu früh auf.';

  @override
  String mathMissing(String mark) {
    return '$mark fehlt.';
  }

  @override
  String mathUnexpected(String text) {
    return '„$text“ war hier nicht erwartet.';
  }

  @override
  String mathBadNumber(String text) {
    return '„$text“ ist keine Zahl.';
  }

  @override
  String mathCommaGroup(String number, String whole, String decimal) {
    return 'Ist $number $whole oder $decimal? Schreib die Zahl, die du meinst.';
  }

  @override
  String mathNeedsBrackets(String name) {
    return '$name braucht Klammern, etwa $name(a, b).';
  }

  @override
  String mathNeedsNumbers(String name, int count) {
    return '$name braucht $count Zahlen.';
  }

  @override
  String mathUnknownName(String name) {
    return 'Openote kennt „$name“ nicht.';
  }

  @override
  String get mathEquationGone =>
      'Die zugehörige Gleichung wurde gelöscht, daher gibt es nichts zu berechnen.';

  @override
  String get mathNoValue => 'Kein Wert';

  @override
  String get mathNotInEquation => 'Nicht in dieser Gleichung';

  @override
  String mathEnterValues(String names) {
    return '$names eingeben';
  }

  @override
  String mathCantShowEnv(String name) {
    return 'Openote kann „$name“ noch nicht darstellen. Die Formel ist genau so gespeichert, wie sie geschrieben wurde.';
  }

  @override
  String mathUnknownCommand(String command) {
    return 'Openote kennt $command noch nicht. Die Formel ist genau so gespeichert, wie sie geschrieben wurde.';
  }

  @override
  String get mathCantShow =>
      'Openote kann diese Gleichung noch nicht darstellen. Die Formel ist genau so gespeichert, wie sie geschrieben wurde.';

  @override
  String get mathPasteUnreadable =>
      'Die Formel ließ sich nicht lesen, daher wurde nichts geändert. Sie ist noch in der Zwischenablage.';

  @override
  String get mathActivateToEdit => 'Zum Bearbeiten aktivieren';

  @override
  String get mathEmpty => 'Leer';

  @override
  String get listSep => ', ';

  @override
  String get mathEmptyEquation => 'Leere Gleichung. Zum Bearbeiten klicken.';

  @override
  String get barStyle => 'Formatvorlage';

  @override
  String get barNormalText => 'Standardtext';

  @override
  String get barClearFormatting => 'Formatierung löschen';

  @override
  String get barSubscript => 'Tiefgestellt';

  @override
  String get barSuperscript => 'Hochgestellt';

  @override
  String get barLine => 'Trennlinie';

  @override
  String get drawSize => 'Größe';

  @override
  String get mathFind => 'Suchen';

  @override
  String get mathLatex => 'LaTeX';

  @override
  String get mathDegreesName => 'Grad';

  @override
  String get mathRadiansName => 'Bogenmaß';

  @override
  String get drawSelect => 'Auswählen';

  @override
  String get drawText => 'Text';

  @override
  String get drawPen => 'Stift';

  @override
  String get drawHighlighter => 'Textmarker';

  @override
  String get drawEraser => 'Radierer';

  @override
  String get drawLasso => 'Lasso';

  @override
  String get pageSnap => 'Einrasten';

  @override
  String get barTag => 'Markierung';

  @override
  String get drawShapes => 'Formen';

  @override
  String get drawAutoShapes => 'Auto-Formen';

  @override
  String get drawAutoShapesTip =>
      'Glättet Formen beim Zeichnen. Ist es aus, halte am Ende einer Form still.';

  @override
  String get menuMakeShapes => 'In Formen umwandeln';

  @override
  String get settingsHoldForShape => 'Für eine saubere Form stillhalten';

  @override
  String get settingsHoldForShapeHint =>
      'Zeichne eine Linie, ein Rechteck oder einen Kreis und halte am Ende still.';

  @override
  String mathSymbolName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'frac': 'Bruch',
        'power': 'Potenz',
        'subscript': 'tiefgestellt',
        'subsup': 'Potenz und Index',
        'sqrt': 'Quadratwurzel',
        'nthroot': 'n-te Wurzel',
        'cbrt': 'Kubikwurzel',
        'sum': 'Summe',
        'int': 'Integral',
        'iint': 'Doppelintegral',
        'oint': 'Kurvenintegral',
        'prod': 'Produkt',
        'sumin': 'Summe von i = 1 bis n',
        'suminf': 'Summe bis unendlich',
        'prodin': 'Produkt von i = 1 bis n',
        'intdx': 'bestimmtes Integral, mit dx',
        'limx0': 'Grenzwert für x gegen 0',
        'limxinf': 'Grenzwert für x gegen unendlich',
        'lim': 'Grenzwert',
        'ddx': 'Ableitung',
        'partial': 'partielle Ableitung',
        'paren': 'passende Klammern',
        'abs': 'Betrag',
        'floor': 'abrunden',
        'ceil': 'aufrunden',
        'cases': 'stückweise',
        'matrix': 'Matrix',
        'determinant': 'Determinante',
        'binom': 'Binomialkoeffizient',
        'bar': 'Strich',
        'hat': 'Dach',
        'vec': 'Vektorpfeil',
        'dot': 'Punkt',
        'tilde': 'Tilde',
        'prime': 'Strich',
        'words': 'Wörter',
        'pm': 'plus oder minus',
        'times': 'mal',
        'div': 'geteilt',
        'cdot': 'mal',
        'neq': 'ungleich',
        'approx': 'ungefähr gleich',
        'leq': 'kleiner oder gleich',
        'geq': 'größer oder gleich',
        'lt': 'kleiner als',
        'gt': 'größer als',
        'percent': 'Prozent',
        'degree': 'Grad',
        'infty': 'unendlich',
        'factorial': 'Fakultät',
        'propto': 'proportional zu',
        'ldots': 'und so weiter',
        'equiv': 'identisch mit',
        'eq': 'gleich',
        'cong': 'kongruent zu',
        'll': 'viel kleiner als',
        'gg': 'viel größer als',
        'to': 'geht gegen',
        'gets': 'Pfeil nach links',
        'leftrightarrow': 'in beide Richtungen',
        'implies': 'daraus folgt',
        'impliedby': 'folgt aus',
        'iff': 'genau dann, wenn',
        'mapsto': 'wird abgebildet auf',
        'therefore': 'also',
        'because': 'weil',
        'in': 'ist Element von',
        'notin': 'ist kein Element von',
        'subset': 'Teilmenge von',
        'subseteq': 'Teilmenge oder gleich',
        'notsubset': 'keine Teilmenge von',
        'cup': 'Vereinigung',
        'cap': 'Schnittmenge',
        'emptyset': 'leere Menge',
        'setminus': 'ohne',
        'naturals': 'natürliche Zahlen',
        'integers': 'ganze Zahlen',
        'rationals': 'rationale Zahlen',
        'reals': 'reelle Zahlen',
        'complex': 'komplexe Zahlen',
        'forall': 'für alle',
        'exists': 'es gibt',
        'lnot': 'nicht',
        'land': 'und',
        'lor': 'oder',
        'oplus': 'exklusives Oder',
        'mid': 'teilt',
        'nmid': 'teilt nicht',
        'xbar': 'Stichprobenmittel',
        'xhat': 'Schätzwert',
        'sim': 'ist verteilt wie',
        'mu': 'Mittelwert',
        'sigma_sym': 'Standardabweichung',
        'variance': 'Varianz',
        'prob': 'Wahrscheinlichkeit',
        'expect': 'Erwartungswert',
        'given': 'unter der Bedingung',
        'angle': 'Winkel',
        'triangle': 'Dreieck',
        'parallel': 'parallel zu',
        'perp': 'senkrecht zu',
        'similar': 'ähnlich zu',
        'congruent': 'kongruent zu',
        'rlharp': 'Gleichgewichtsreaktion',
        'Delta_sci': 'Änderung von',
        'rho': 'Dichte',
        'lambda_sci': 'Wellenlänge',
        'hbar': 'reduziertes plancksches Wirkungsquantum',
        'nabla': 'Gradient',
        'fn_arcsin': 'Arkussinus',
        'fn_arccos': 'Arkuskosinus',
        'fn_arctan': 'Arkustangens',
        'fn_gcd': 'größter gemeinsamer Teiler',
        'fn_lcm': 'kleinstes gemeinsames Vielfaches',
        'fn_max': 'größerer Wert',
        'fn_min': 'kleinerer Wert',
        'fn_nCr': 'Kombinationen',
        'fn_nPr': 'Permutationen',
        'fn_logbase': 'Logarithmus zur Basis',
        'fn_etox': 'e hoch',
        'fn_mod': 'Rest',
        'fn_dx': 'nach x',
        'nless': 'nicht kleiner als',
        'ngtr': 'nicht größer als',
        'nleq': 'nicht kleiner oder gleich',
        'ngeq': 'nicht größer oder gleich',
        'nsim': 'nicht ähnlich zu',
        'ncong': 'nicht kongruent zu',
        'nequiv': 'nicht identisch mit',
        'nparallel': 'nicht parallel zu',
        'nsubseteq': 'keine Teilmenge oder gleich',
        'nsupset': 'enthält nicht',
        'nsupseteq': 'enthält nicht und ist nicht gleich',
        'nexists': 'es gibt kein',
        'nrightarrow': 'geht nicht gegen',
        'nimplies': 'daraus folgt nicht',
        'niff': 'nicht äquivalent zu',
        'mp': 'minus oder plus',
        'ast': 'Sternoperator',
        'circ': 'verkettet mit',
        'bullet': 'Aufzählungspunkt',
        'otimes': 'Tensorprodukt',
        'odot': 'Punkt im Kreis',
        'surd': 'Wurzelzeichen',
        'partial_sym': 'partiell',
        'vdots': 'vertikale Punkte',
        'cdots': 'mittige Punkte',
        'ddots': 'diagonale Punkte',
        'simeq': 'asymptotisch gleich',
        'doteq': 'strebt gegen den Grenzwert',
        'models': 'modelliert',
        'vdash': 'beweist',
        'supset': 'Obermenge von',
        'supseteq': 'Obermenge oder gleich',
        'subsetneq': 'echte Teilmenge von',
        'ni': 'enthält das Element',
        'varnothing': 'die leere Menge',
        'aleph': 'Aleph',
        'primes': 'Primzahlen',
        'uparrow': 'Pfeil nach oben',
        'downarrow': 'Pfeil nach unten',
        'longrightarrow': 'langer Pfeil',
        'hookrightarrow': 'injektiv in',
        'nearrow': 'steigend',
        'searrow': 'fallend',
        'measuredangle': 'gemessener Winkel',
        'square_shape': 'Quadrat',
        'diamond': 'Raute',
        'rightangle': 'rechter Winkel',
        'propto_sci': 'proportional zu',
        'ell': 'Länge',
        'Re': 'Realteil',
        'Im': 'Imaginärteil',
        'mho': 'Ergebnisraum',
        'binomial': 'Binomialverteilung',
        'normal': 'Normalverteilung',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get mergeMenu => 'Mit einem anderen Notizbuch zusammenführen';

  @override
  String get mergeButton => 'Zusammenführen';

  @override
  String get mergeTitle => 'Notizbücher zusammenführen';

  @override
  String get mergeAction => 'Zusammenführen';

  @override
  String get mergeInto => 'In';

  @override
  String get mergeArrange => 'Anordnen';

  @override
  String get mergeNewNotebook => 'Ein neues Notizbuch';

  @override
  String get mergeNameHint => 'Name des neuen Notizbuchs';

  @override
  String get mergeAsGroups => 'Jedes als Gruppe';

  @override
  String get mergeAsGroupsLine =>
      'Jedes Notizbuch wird zu einer Gruppe mit seinen Abschnitten.';

  @override
  String get mergeLoose => 'Als einzelne Abschnitte';

  @override
  String get mergeLooseLine =>
      'Die Abschnitte kommen direkt hinein, nach den vorhandenen.';

  @override
  String get mergeIntoThis => 'Wird hier hinein zusammengeführt';

  @override
  String get mergeWhyImporting => 'Zuerst den Import aus OneNote abschließen';

  @override
  String get mergeWhyReadOnly =>
      'Mit einem neueren Openote erstellt, daher hier nicht änderbar';

  @override
  String mergeCounts(int sections, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      sections,
      locale: localeName,
      other: '$sections Abschnitte',
      one: '1 Abschnitt',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages Seiten',
      one: '1 Seite',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String mergeCloud(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$names liegen in einem Cloud-Ordner. Ihre Abschnitte verschwinden dort auch auf deinen anderen Geräten.',
      one:
          '$names liegt in einem Cloud-Ordner. Seine Abschnitte verschwinden dort auch auf deinen anderen Geräten.',
    );
    return '$_temp0';
  }

  @override
  String mergeToBin(int count, String names, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names kommen danach leer für $days Tage in den Papierkorb.',
      one: '$names kommt danach leer für $days Tage in den Papierkorb.',
    );
    return '$_temp0';
  }

  @override
  String mergeWorkingTitle(String name) {
    return 'Wird in $name zusammengeführt';
  }

  @override
  String mergeWorkingLine(int done, int total) {
    return 'Abschnitt $done von $total';
  }

  @override
  String get mergeWorkingNote =>
      'Abbrechen hält nach diesem Abschnitt an. Was schon da ist, bleibt.';

  @override
  String mergeDoneLeft(String names) {
    return 'Unterwegs angehalten, daher bleibt der Rest von $names, wo er ist.';
  }

  @override
  String mergeDoneProblem(String name) {
    return '$name konnte nicht verschoben werden, daher hat das Zusammenführen dort angehalten. Es und alles danach bleiben, wo sie waren.';
  }

  @override
  String get mergeCancelledNothing =>
      'Angehalten, bevor etwas verschoben wurde.';

  @override
  String get mergeFailedTitle => 'Nichts wurde zusammengeführt';

  @override
  String mergeUnreadable(String notebook, String page) {
    return 'Ein Bild oder eine Datei in $notebook ▸ $page kann nicht gelesen werden, daher wurde nichts verschoben.';
  }

  @override
  String mergeUnreadableHint(String notebook) {
    return 'Öffne diese Seite, um zu sehen, welche es ist, oder entferne den Haken bei $notebook und führe die anderen zusammen.';
  }

  @override
  String get mergeOpenPage => 'Seite öffnen';

  @override
  String mergeNoRoom(String size) {
    return 'Auf diesem Gerät ist nicht genug Platz, daher wurde nichts verschoben. Zum Zusammenführen werden etwa $size gebraucht.';
  }

  @override
  String get mergeCannotMeasure =>
      'Openote konnte nicht prüfen, wie viel Platz auf diesem Gerät frei ist, daher wurde nichts verschoben.';

  @override
  String mergeImportingRefusal(String notebook) {
    return '$notebook wird noch aus OneNote importiert, daher wurde nichts verschoben.';
  }

  @override
  String mergeReadOnlyRefusal(String notebook) {
    return '$notebook wurde mit einem neueren Openote erstellt und kann hier nicht geändert werden, daher wurde nichts verschoben.';
  }

  @override
  String get oneNoteImport => 'Importieren';

  @override
  String get oneNoteSelectAll => 'Alle auswählen';

  @override
  String get oneNoteClearAll => 'Auswahl aufheben';

  @override
  String get oneNoteBringAs => 'Importieren als';

  @override
  String get oneNoteSeparate => 'Getrennte Notizbücher';

  @override
  String get oneNoteSeparateLine =>
      'Ein Openote-Notizbuch für jedes, wie in OneNote.';

  @override
  String get oneNoteAsOne => 'Ein Notizbuch';

  @override
  String get oneNoteAsOneLine =>
      'Jedes wird eine Gruppe in einem neuen Notizbuch.';

  @override
  String oneNoteNotMerged(String name) {
    return '$name wurde nicht fertig, daher wurde nichts zusammengeführt. Was angekommen ist, liegt vorerst in getrennten Notizbüchern.';
  }

  @override
  String oneNoteQueueStopped(String name) {
    return '$name wurde nicht fertig, daher wurden die folgenden nicht gestartet.';
  }

  @override
  String get oneNoteMergeFailed =>
      'Die Notizbücher sind angekommen, konnten aber nicht zusammengeführt werden. Sie sind vorerst getrennt.';

  @override
  String importQueueTitle(int index, int total, String name) {
    return 'Notizbuch $index von $total: $name';
  }

  @override
  String mergeToast(String target) {
    return 'In $target zusammengeführt.';
  }

  @override
  String mergeAlreadyMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bilder fehlten schon vorher und fehlen weiterhin.',
      one: 'Ein Bild fehlte schon vorher und fehlt weiterhin.',
    );
    return '$_temp0';
  }

  @override
  String mergeWouldHide(String notebook) {
    return 'Ein Teil von $notebook liegt an einer Stelle, die die Seitenleiste nicht anzeigen kann, daher wurde nichts verschoben.';
  }

  @override
  String get mergeWouldHideAfter =>
      'Ein Teil wäre an einer Stelle gelandet, die die Seitenleiste nicht anzeigen kann, daher wurde das Zusammenführen rückgängig gemacht. Nichts hat sich geändert.';

  @override
  String mergeChangedCopy(String page, String notebook) {
    return 'Eine frühere Kopie von „$page“ liegt im Papierkorb von $notebook und enthält Änderungen, die das Zusammenführen ersetzen würde, daher wurde nichts verschoben.';
  }

  @override
  String mergeChangedCopyHint(String notebook) {
    return 'Öffne den Papierkorb von $notebook, stelle diese Kopie wieder her oder lösche sie, und führe dann erneut zusammen.';
  }

  @override
  String navMoveChangedCopy(String name, String notebook) {
    return 'Eine frühere Kopie von „$name“ im Papierkorb von $notebook enthält Änderungen, daher wurde nichts verschoben. Stelle diese Kopie zuerst wieder her oder lösche sie dort.';
  }

  @override
  String get nbmOneNote => 'OneNote';

  @override
  String get nbOneNoteFileType => 'OneNote-Notizbuch oder -Abschnitt';

  @override
  String get nbmRestoreBackup => 'Sicherung wiederherstellen';

  @override
  String get backupPickNotebook => 'Welches Notizbuch?';

  @override
  String get backupNone => 'Auf diesem Gerät gibt es noch keine Sicherungen.';

  @override
  String backupRestoreTitle(String name) {
    return '„$name“ wiederherstellen';
  }

  @override
  String get backupRestoreNote =>
      'Es kommt als neues Notizbuch zurück. Sonst ändert sich nichts.';

  @override
  String get oneNoteSignInNote =>
      'Schul- und Arbeitskonten brauchen meist zuerst die Freigabe ihrer IT.';

  @override
  String get twoVersionsStatus => 'Version wählen';

  @override
  String get twoVersionsTitle => 'Wählen, was bleibt';

  @override
  String get twoVersionsBody =>
      'Zwei Geräte haben diese Felder gleichzeitig geändert, und die Änderungen lassen sich nicht zusammenführen. Wähle für jedes, was bleibt.';

  @override
  String twoVersionsOnPage(String page) {
    return 'Auf „$page“';
  }

  @override
  String get twoVersionsKeepBoth => 'Beide behalten';

  @override
  String get twoVersionsKeepBothLine =>
      'Die andere Version kommt als zweites Feld daneben.';

  @override
  String get twoVersionsCurrent => 'Diese Version';

  @override
  String get twoVersionsOther => 'Die andere Version';

  @override
  String get twoVersionsRemoved => 'In dieser Version gelöscht.';

  @override
  String get twoVersionsDrawing => 'Zeichnung';

  @override
  String get twoVersionsBox => 'Feld';

  @override
  String get twoVersionsKeep => 'Behalten';

  @override
  String get twoVersionsLater => 'Später';

  @override
  String get keptDeletedBox =>
      'Ein auf einem anderen Gerät gelöschtes Feld wurde behalten';

  @override
  String navBinItemKept(String kind) {
    return '$kind · behalten, weil es nach dem Löschen geändert wurde';
  }

  @override
  String get serverSettingsTip => 'Servereinstellungen';

  @override
  String get serverOtherServer => 'Anderer Server';

  @override
  String get serverCodeFrom => 'Für welchen Server ist der Code?';

  @override
  String get serverProposalsHeading => 'Wartet auf einen anderen Admin';

  @override
  String serverProposalBy(String name) {
    return 'Angefragt von $name';
  }

  @override
  String get serverProposalAgree => 'Zustimmen';

  @override
  String get serverProposalWithdraw => 'Zurückziehen';

  @override
  String get serverProposalSent =>
      'Wartet darauf, dass ein anderer Admin zustimmt.';

  @override
  String get serverHeading => 'Server';

  @override
  String get serverJoinTitle => 'Mit Code oder Link beitreten';

  @override
  String get serverAddress => 'Serveradresse';

  @override
  String get serverCode => 'Beitrittscode';

  @override
  String get serverCodeBadLetters =>
      'Codes enthalten nie I, L, O, 0 oder 1. Prüf den Code noch einmal.';

  @override
  String get serverCodeTooLong => 'Ein Code hat 7 Ziffern. Dieser hat mehr.';

  @override
  String serverJoinNamed(String name) {
    return '„$name“ beitreten';
  }

  @override
  String get serverYourName => 'Dein Name';

  @override
  String get serverOwnNotebookHint =>
      'Dein eigenes Notizbuch? Wähle auf einem Gerät, das es schon hat, stattdessen Gerät hinzufügen.';

  @override
  String get serverMemberId => 'Mitgliedsnummer';

  @override
  String get serverEmail => 'E-Mail';

  @override
  String serverAskNote(String who, String org) {
    return '$who wird gefragt, ob du beitreten darfst. Die Notizen hier liegen auf dem Server von $org.';
  }

  @override
  String serverAskNoteAdmin(String org) {
    return 'Jemand bei $org wird gefragt, ob du beitreten darfst. Die Notizen hier liegen auf deren Server.';
  }

  @override
  String serverKeptOn(String org) {
    return 'Die Notizen hier liegen auf dem Server von $org.';
  }

  @override
  String get serverAsk => 'Beitritt anfragen';

  @override
  String get serverJoinButton => 'Beitreten';

  @override
  String serverWaitingFor(String who) {
    return 'Warten auf $who';
  }

  @override
  String get serverWaiting => 'Warten auf Antwort';

  @override
  String serverAskedAt(String what, String time) {
    return 'Beitritt zu „$what“ um $time angefragt.';
  }

  @override
  String get serverWaitingBody =>
      'Du kannst das schließen und weiterarbeiten. Openote sagt Bescheid, sobald du drin bist, und die Notizbücher erscheinen in der Seitenleiste.';

  @override
  String get serverWithdraw => 'Anfrage zurückziehen';

  @override
  String serverJoined(String name) {
    return '„$name“ beigetreten';
  }

  @override
  String serverDeclined(String name) {
    return 'Deine Anfrage für „$name“ wurde abgelehnt.';
  }

  @override
  String serverExpired(String name) {
    return 'Deine Anfrage für „$name“ ist abgelaufen. Frag mit dem Code noch einmal an.';
  }

  @override
  String get serverErrAddress =>
      'Das ist keine Serveradresse. Prüfe sie und versuche es noch einmal.';

  @override
  String get serverErrCode =>
      'Ein Beitrittscode hat 7 Ziffern. Prüfe ihn und versuche es noch einmal.';

  @override
  String get serverTryAgain => 'Erneut versuchen';

  @override
  String get serverErrOffline =>
      'Openote hat den Server nicht erreicht. Prüfe die Adresse und deine Verbindung.';

  @override
  String get serverErrUnknownCode =>
      'Dieser Server kennt den Code nicht. Frag nach, wer ihn dir gegeben hat.';

  @override
  String get serverErrClosed =>
      'Dieser Code kann gerade nicht verwendet werden. Frag nach einem neuen.';

  @override
  String get serverErrMemberId =>
      'Diese Mitgliedsnummer sieht nicht richtig aus. Prüfe sie und versuche es noch einmal.';

  @override
  String get serverErrTaken =>
      'Mit dieser Mitgliedsnummer ist schon jemand beigetreten. Frag die Leitung deines Teams.';

  @override
  String get serverErrAlready =>
      'Dieses Gerät ist schon beigetreten. Seine Notizbücher sind in der Seitenleiste.';

  @override
  String get serverErrNoKeyStore =>
      'Dieses Gerät konnte den Anmeldeschlüssel nicht sicher aufbewahren und kann deshalb nicht beitreten.';

  @override
  String get serverErrUpdate =>
      'Aktualisiere Openote, um diesem Server beizutreten.';

  @override
  String get serverErrWrongServer =>
      'Diese Adresse gehört jetzt zu einer anderen Organisation, deshalb verwendet Openote sie nicht.';

  @override
  String get serverErrBusy =>
      'Der Server ist ausgelastet. Versuche es in einer Minute noch einmal.';

  @override
  String get serverErrGeneric =>
      'Auf dem Server ist etwas schiefgegangen. Versuche es noch einmal.';

  @override
  String serverOn(String org) {
    return 'Auf „$org“';
  }

  @override
  String get serverCanView => 'Kann ansehen';

  @override
  String get serverCanManage => 'Kann bearbeiten und teilen';

  @override
  String get shareAlsoManage => 'Darf auch teilen, umbenennen und löschen';

  @override
  String get serverCanEdit => 'Kann bearbeiten';

  @override
  String get serverConnecting => 'Verbindung wird hergestellt';

  @override
  String get serverNotConnected =>
      'Nicht verbunden. Änderungen bleiben hier und werden später gesendet.';

  @override
  String get serverUpdate =>
      'Aktualisiere Openote, um weiter zu synchronisieren';

  @override
  String serverNotSending(String why) {
    return 'Wird nicht gesendet. $why';
  }

  @override
  String get serverWhyTakenOver =>
      'Eine andere Openote-Installation nutzt den Platz dieses Geräts auf dem Server.';

  @override
  String get serverWhyMovedHere =>
      'Dieses Notizbuch wurde aus einem Cloud-Ordner hierher verschoben. Dieses Gerät kann es hier lesen, und seine früheren Änderungen bleiben in diesem Ordner.';

  @override
  String get serverWhyOtherId =>
      'Dieses Gerät hat sich seit dem Beitritt verändert.';

  @override
  String get serverWhyFull =>
      'Das Speicherlimit auf dem Server ist erreicht. Änderungen bleiben hier.';

  @override
  String serverFileHeld(String page) {
    return 'Eine Datei auf „$page“ ist zu groß für den Platz auf dem Server. Sie bleibt auf diesem Gerät, alles andere wird synchronisiert.';
  }

  @override
  String get serverWhyNoAccess =>
      'Du hast keinen Zugriff mehr auf dieses Notizbuch. Was auf diesem Gerät ist, bleibt hier.';

  @override
  String get serverWhyMoved =>
      'Der Server ist umgezogen. Tritt mit einem neuen Code erneut bei.';

  @override
  String get serverWhyNoKey =>
      'Der Anmeldeschlüssel fehlt auf diesem Gerät. Tritt mit einem Code erneut bei.';

  @override
  String get readOnlyViewOnly =>
      'Du kannst dieses Notizbuch ansehen, aber nicht ändern.';

  @override
  String get readOnlyOther =>
      'Dieses Notizbuch kann gerade nicht geändert werden.';

  @override
  String get serverMoveButton => 'Auf meinen Server verschieben';

  @override
  String serverMoveTitle(String name) {
    return '„$name“ auf deinen Server verschieben?';
  }

  @override
  String serverMoveBody(String org) {
    return 'Es wird über „$org“ synchronisiert. Es bleibt auch auf diesem Gerät, und nichts wird gelöscht.';
  }

  @override
  String serverMoveLeaves(String folder) {
    return 'Auf diesem Gerät wird es nicht mehr über $folder synchronisiert. Für alle anderen, die es dort nutzen, auch deine anderen Geräte, musst du den Zugriff erneut teilen. Die Kopie in $folder bleibt, wie sie ist.';
  }

  @override
  String get serverMoveConfirm => 'Verschieben';

  @override
  String serverMoved(String name) {
    return '„$name“ ist jetzt auf deinem Server';
  }

  @override
  String get serverMoveFailed =>
      'Das Notizbuch wurde nicht verschoben, und auf diesem Gerät hat sich nichts geändert.';

  @override
  String get shareButton => 'Teilen';

  @override
  String shareTitle(String name) {
    return '„$name“ teilen';
  }

  @override
  String get shareAskEach => 'Du lässt jede Person einzeln herein';

  @override
  String get shareMakeCode => 'Code erstellen';

  @override
  String get shareNewCode => 'Neuer Code';

  @override
  String get shareLetInWithoutAsking => 'Ohne Nachfrage hereinlassen';

  @override
  String get shareNewCodeTip =>
      'Erstellt einen neuen Code. Der alte funktioniert dann nicht mehr';

  @override
  String shareCopyLinkText(String name, String link, String code) {
    return 'Tritt „$name“ in Openote bei: $link Oder gib den Code $code ein.';
  }

  @override
  String get shareCopied => 'Code und Serveradresse kopiert';

  @override
  String get shareLinkCopied => 'Link kopiert';

  @override
  String get shareWaiting => 'Wartet';

  @override
  String shareAskedView(String time) {
    return 'Möchte ansehen · $time';
  }

  @override
  String shareAskedEdit(String time) {
    return 'Möchte bearbeiten · $time';
  }

  @override
  String get shareLetIn => 'Hereinlassen';

  @override
  String get shareDecline => 'Ablehnen';

  @override
  String joinAskTitle(String name, String notebook) {
    return '$name möchte „$notebook“ beitreten';
  }

  @override
  String joinAskLetInDone(String name) {
    return '$name hereingelassen';
  }

  @override
  String get joinAskFailed =>
      'Der Server war nicht erreichbar. Versuche es noch einmal oder antworte unter Teilen.';

  @override
  String get joinAskNotNow => 'Nicht jetzt';

  @override
  String get sharePeople => 'Personen';

  @override
  String get shareOwner => 'Eigentümer';

  @override
  String get shareRemove => 'Entfernen';

  @override
  String get shareAskFirstTitle => 'Fragen, bevor jemand beitritt?';

  @override
  String shareAskFirstBody(String name) {
    return 'Wer den Code hat, kommt ohne Nachfrage hinein, also könnte $name damit wieder beitreten. Wenn du zuerst fragst, ändert sich der Code und du lässt jede Person selbst hinein.';
  }

  @override
  String get shareAskFirst => 'Zuerst fragen';

  @override
  String get shareStop => 'Nicht mehr teilen';

  @override
  String shareStopTitle(String name) {
    return '„$name“ nicht mehr teilen?';
  }

  @override
  String get shareStopBody =>
      'Alle außer dir verlieren es sofort, und beide Codes funktionieren nicht mehr. Was auf ihren Geräten ist, bleibt dort.';

  @override
  String serverShareAskNote(String who) {
    return '$who wird gefragt, ob du hereinkommst. Das Notizbuch liegt auf deren Server.';
  }

  @override
  String get serverShareKeptOn =>
      'Das Notizbuch liegt auf dem Server der Person, der es gehört.';

  @override
  String get serverSetupTitle => 'Server einrichten';

  @override
  String get serverSetupBody =>
      'Gib die Adresse deines neuen Servers und den Einrichtungscode ein, den er dir gegeben hat.';

  @override
  String get serverSetupCode => 'Einrichtungscode';

  @override
  String get serverSetupAbout => 'Über deinen Server';

  @override
  String get serverKindPersonal => 'Persönlich';

  @override
  String get serverKindPersonalHint =>
      'Deine eigenen Notizbücher auf allen Geräten und die Menschen, mit denen du sie teilst';

  @override
  String get serverKindOrganisation => 'Organisation';

  @override
  String get serverKindOrganisationHint =>
      'Teams und die Personen darin. Eine Schule, ein Unternehmen, ein Verein';

  @override
  String get serverSetupAutoUpdate => 'Server automatisch aktualisieren';

  @override
  String get serverSetupName => 'Servername';

  @override
  String get serverSetupNameHelp => 'Das sehen andere, wenn sie beitreten';

  @override
  String get serverRecoveryTitle => 'Dein Wiederherstellungscode';

  @override
  String get serverRecoveryBody =>
      'Wenn du alle Geräte verlierst, kommst du nur mit diesem Code wieder hinein. Bewahre ihn sicher auf, nicht auf diesem Gerät.';

  @override
  String get serverRecoverySaved => 'Ich habe ihn gespeichert';

  @override
  String get serverSetupFinish => 'Einrichten';

  @override
  String serverSetupDone(String name) {
    return '„$name“ ist bereit';
  }

  @override
  String get serverErrSetupCode =>
      'Dieser Einrichtungscode stimmt nicht. Prüfe ihn und versuche es erneut.';

  @override
  String get serverErrAlreadySetUp =>
      'Dieser Server ist bereits eingerichtet. Tritt ihm stattdessen mit einem Code bei.';

  @override
  String get settingsServers => 'Server';

  @override
  String get settingsServersHint =>
      'Die Server, denen dieses Gerät beigetreten ist';

  @override
  String serversJoinedAs(String name) {
    return 'Beigetreten als $name';
  }

  @override
  String get serversAddDevice => 'Gerät hinzufügen';

  @override
  String get serversForget => 'Vergessen';

  @override
  String serversForgetTitle(String name) {
    return '„$name“ auf diesem Gerät vergessen?';
  }

  @override
  String get serversForgetBody =>
      'Dieses Gerät meldet sich davon ab. Seine Notizbücher bleiben als normale Notizbücher auf diesem Gerät, und nichts wird gelöscht. Um sie wieder zu synchronisieren, tritt mit einem neuen Code bei.';

  @override
  String serversForgotten(String name) {
    return '„$name“ vergessen. Seine Notizbücher sind noch hier.';
  }

  @override
  String get serversForgetOld => 'Alten Server vergessen';

  @override
  String get addDeviceBody =>
      'Wähle auf dem neuen Gerät Notizbuch hinzufügen, dann Mit Code oder Link beitreten, und gib das hier ein. Das Gerät wird zu dir, mit allem, was du jetzt darfst, auch als Admin. Die Notizbücher, die du angelegt hast, kommen mit.';

  @override
  String get addDeviceExpiry => 'Gilt einmal, 15 Minuten lang.';

  @override
  String addDeviceReplaces(String device) {
    return 'Du hast deine Gerätegrenze erreicht, daher wird „$device“ abgemeldet, wenn das neue beitritt.';
  }

  @override
  String serverConnectedTo(String org) {
    return 'Verbunden mit „$org“';
  }

  @override
  String serverSyncsWhenOpen(String org) {
    return 'Synchronisiert mit „$org“, wenn geöffnet';
  }

  @override
  String get serverReadyOrg => 'Dieses Gerät ist als erster Admin beigetreten.';

  @override
  String get serverReadyOpen => 'Notizbücher öffnen';

  @override
  String get serverWhereBody =>
      'Ein Server hält deine Notizbücher beim Schreiben auf allen deinen Geräten aktuell und lässt dich sie mit anderen teilen. Du richtest ihn einmal ein.';

  @override
  String get serverWhereCloudflareHint => 'Du brauchst ein Cloudflare-Konto';

  @override
  String get serverWhereOwn => 'Ein Server, den ich schon habe';

  @override
  String get serverWhereOwnHint =>
      'Du hast seine Adresse und den Einrichtungscode';

  @override
  String get serverWhereNote =>
      'Wer den Server betreibt, kann lesen, was darauf liegt, wie bei jedem geteilten Laufwerk.';

  @override
  String get cfConnectTitle => 'Dein Cloudflare-Konto verbinden';

  @override
  String get cfKey => 'API-Token';

  @override
  String cfKeyWorks(String name) {
    return 'Funktioniert mit dem Konto „$name“';
  }

  @override
  String get cfAccount => 'Konto';

  @override
  String get cfFree =>
      'Für diesen Server gelten der Tarif und die Grenzen von Cloudflare. Im kostenlosen Tarif pausiert eine überschrittene Tagesgrenze ihn bis zum nächsten Tag.';

  @override
  String get cfWorkingTitle => 'Dein Server wird eingerichtet';

  @override
  String get cfStepName => 'Geprüft, dass der Name frei ist';

  @override
  String cfStepUpload(String version) {
    return 'Openote Server $version hochgeladen';
  }

  @override
  String get cfStepAddress => 'Webadresse eingeschaltet';

  @override
  String get cfStepReady => 'Der Server antwortet';

  @override
  String get cfWorkingNote => 'Etwa eine Minute.';

  @override
  String get cfTryAgain => 'Erneut versuchen';

  @override
  String get cfErrNoAccount =>
      'Mit dieser Cloudflare-Anmeldung ist kein Konto erreichbar. Melde dich ab und mit einem anderen an.';

  @override
  String get cfErrNotReady =>
      'Der Server hat nicht rechtzeitig geantwortet. Versuche es in einer Minute erneut.';

  @override
  String get cfErrOffline =>
      'Openote konnte Cloudflare nicht erreichen. Prüfe deine Verbindung und versuche es erneut.';

  @override
  String get cfErrRefused =>
      'Cloudflare hat diesen Schritt abgelehnt. Versuche es erneut oder prüfe das Konto bei Cloudflare.';

  @override
  String get teamMaterial => 'Team-Material';

  @override
  String get teamMyWork => 'Meine Arbeit';

  @override
  String get teamShared => 'Gemeinsam';

  @override
  String get teamMembers => 'Mitglieder';

  @override
  String get teamGroups => 'Gruppen';

  @override
  String get teamFind => 'Suchen';

  @override
  String teamWaitingFor(String name) {
    return 'Warten auf $name';
  }

  @override
  String get teamWaiting => 'Warten auf Beitritt';

  @override
  String get teamEnded => 'Beendet. Du kannst es weiterhin lesen.';

  @override
  String get teamViewOnly =>
      'Du kannst es ansehen. Nur die Leitung kann es ändern.';

  @override
  String get teamMenu => 'Teammenü';

  @override
  String get teamFoldAll => 'Alle einklappen';

  @override
  String get teamPrevMember => 'Vorheriges Mitglied, gleiche Seite';

  @override
  String get teamNextMember => 'Nächstes Mitglied, gleiche Seite';

  @override
  String teamMemberOf(int n, int total) {
    return '$n von $total';
  }

  @override
  String get serversEmptyTitle => 'Noch keine Server';

  @override
  String get serversEmptyBody =>
      'Ein Server hält deine Notizbücher auf allen Geräten synchron und lässt dich sie teilen. Richte einen eigenen ein oder tritt mit einem Code einem bei.';

  @override
  String get serversConnected => 'Verbunden';

  @override
  String get serversWhenOpen =>
      'Synchronisiert, wenn eines seiner Notizbücher offen ist';

  @override
  String get serverReadyJoined => 'Dieses Gerät ist beigetreten.';

  @override
  String get serverReadyMoveTitle => 'Ein Notizbuch hinzufügen';

  @override
  String get serverReadyMoveBody =>
      'Öffne die Details eines Notizbuchs und wähle Auf meinen Server verschieben.';

  @override
  String get serverReadyDeviceTitle => 'Ein weiteres Gerät hinzufügen';

  @override
  String get serverReadyDeviceBody =>
      'Das andere Gerät bekommt einen Code, der einmal funktioniert. Keine Bestätigung nötig.';

  @override
  String get serverUpdatesButton => 'Updates';

  @override
  String get serverUpdatesTitle => 'Server-Updates';

  @override
  String serverUpdatesVersion(String version) {
    return 'Dieser Server läuft mit Version $version.';
  }

  @override
  String get serverUpdatesUpToDate => 'Er ist auf dem neuesten Stand.';

  @override
  String serverUpdatesReady(String version) {
    return 'Version $version kann installiert werden.';
  }

  @override
  String serverUpdatesReleased(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'vor $days Tagen',
      one: 'gestern',
      zero: 'heute',
    );
    return 'Veröffentlicht am $date ($_temp0)';
  }

  @override
  String get serverBackupsHeading => 'Sicherungen';

  @override
  String get serverBackupsTitle => 'Sicherungen des Servers';

  @override
  String serverBackupNightly(String time) {
    return 'Jede Nacht um $time';
  }

  @override
  String serverBackupKept(int keep) {
    String _temp0 = intl.Intl.pluralLogic(
      keep,
      locale: localeName,
      other: 'Behält die letzten $keep Nächte',
      one: 'Behält die letzte Nacht',
    );
    return '$_temp0';
  }

  @override
  String serverBackupWorked(String when, String size) {
    return 'Letzte Sicherung erfolgreich: $when, $size';
  }

  @override
  String serverBackupFailed(String when) {
    return 'Die letzte Sicherung wurde nicht abgeschlossen ($when)';
  }

  @override
  String get serverBackupNone => 'Es wurde noch keine Sicherung erstellt';

  @override
  String get serverBackupNow => 'Jetzt sichern';

  @override
  String get serverBackupKeyTitle => 'Sicherungsschlüssel speichern';

  @override
  String get serverBackupKeyBody =>
      'Sicherungen sind mit diesem Schlüssel gesperrt, ein kopierter Sicherungsordner ist daher allein nicht lesbar. Du brauchst ihn zum Wiederherstellen. Openote kann ihn nicht erneut anzeigen.';

  @override
  String get serverBackupKeyWarn =>
      'Bewahre ihn nicht nur auf diesem Server auf. Ohne ihn lassen sich Sicherungen nicht wiederherstellen.';

  @override
  String get serverBackupKeySaved => 'Ich habe den Schlüssel gespeichert';

  @override
  String get serverBackupKeyRow => 'Sicherungsschlüssel';

  @override
  String serverBackupKeySet(String date) {
    return 'Erstellt am $date. Zum Wiederherstellen nötig';
  }

  @override
  String get serverBackupKeyNone => 'Sicherungen sind noch nicht gesperrt';

  @override
  String get serverBackupKeyMake => 'Schlüssel erstellen';

  @override
  String get serverBackupKeyNew => 'Neuen Schlüssel erstellen';

  @override
  String get serverArchiveHeading => 'Archiv';

  @override
  String get serverArchiveBody =>
      'Eine gesperrte Datei mit allem auf diesem Server, um einen neuen einzurichten. Speichere ab und zu eine, bevor du sie brauchst.';

  @override
  String get serverArchiveSave => 'Archiv speichern';

  @override
  String get serverArchiveSaving =>
      'Das Archiv wird gespeichert. Lass dieses Fenster geöffnet.';

  @override
  String get serverArchiveSaved => 'Archiv gespeichert';

  @override
  String get serverArchiveKeyTitle => 'Archivschlüssel speichern';

  @override
  String get serverArchiveKeyBody =>
      'Das Archiv ist mit diesem Schlüssel gesperrt. Wer die Datei und diesen Schlüssel hat, kann alles darin lesen, ohne den Schlüssel niemand. Openote kann ihn nicht erneut anzeigen.';

  @override
  String get serverArchiveKeyWarn =>
      'Bewahre ihn getrennt von der Archivdatei auf. Ohne ihn lässt sich das Archiv nicht öffnen.';

  @override
  String get serverRestoreRow => 'Hast du ein Archiv von einem anderen Server?';

  @override
  String get serverRestoreRowBody =>
      'Bringe alle und alles auf diesen Server, statt leer zu beginnen.';

  @override
  String get serverRestoreButton => 'Wiederherstellen';

  @override
  String get serverRestoreTitle => 'Aus einem Archiv wiederherstellen';

  @override
  String get serverRestoreBody =>
      'Dieser Server ist neu und leer, es wird also nichts ersetzt. Wähle die Archivdatei und gib den Schlüssel ein, der beim Speichern angezeigt wurde.';

  @override
  String get serverRestoreCheckPeople =>
      'Personen und Geräte, die du nach dem Speichern dieses Archivs entfernt hast, haben vielleicht wieder Zugang. Prüfe die Personen.';

  @override
  String get serverRestoreChoose => 'Archiv wählen';

  @override
  String get serverRestoreKey => 'Archivschlüssel';

  @override
  String get serverRestoreWorking =>
      'Wird wiederhergestellt. Lass dieses Fenster geöffnet.';

  @override
  String serverRestoreDone(String name) {
    return '$name ist zurück. Alle melden sich auf den Geräten an, die sie schon nutzen. Hat der Server eine neue Adresse, meldet sich zuerst ein Admin mit dem Wiederherstellungscode an, dann treten alle mit einem neuen Code wieder bei.';
  }

  @override
  String get serverArchiveErrKey => 'Dieser Schlüssel öffnet das Archiv nicht.';

  @override
  String get serverArchiveErrDamaged =>
      'Dieses Archiv ist beschädigt oder stammt von einem neueren Openote. Aktualisiere diesen Server und versuche es erneut.';

  @override
  String get serverArchiveErrShort =>
      'Dieses Archiv endet zu früh. Wähle die ganze Datei.';

  @override
  String get serverBackupRestoreTitle => 'Sicherung wiederherstellen';

  @override
  String get serverBackupRestoreBody =>
      'Damit wird alles auf diesem Server durch die gewählte Sicherung ersetzt: Personen, Notizbücher und Dateien. Was sich seitdem geändert hat, fehlt auf dem Server, und die Geräte senden ihre eigenen Kopien erneut. Der jetzige Stand bleibt auf dem Datenträger des Servers erhalten und wird nicht gelöscht.';

  @override
  String get serverBackupRestoreKey => 'Sicherungsschlüssel';

  @override
  String serverBackupRestoreType(String name) {
    return 'Gib zur Bestätigung $name ein';
  }

  @override
  String get serverBackupRestoreStarted =>
      'Wird wiederhergestellt. Der Server startet gleich neu, melde dich dann bei Bedarf wieder an.';

  @override
  String get serverBackupRestoreManual =>
      'Die Sicherung ist bereit. Starte den Server neu, um die Wiederherstellung abzuschließen.';

  @override
  String get serverBackupRestoreErrName =>
      'Diese Sicherung kann nicht verwendet werden. Wähle eine andere.';

  @override
  String get serverBackupRestoreErrKey =>
      'Dieser Sicherungsschlüssel öffnet die Sicherung nicht.';

  @override
  String get serverBackupRunning => 'Sicherung läuft…';

  @override
  String get serverBackupOpening =>
      'Sicherung wird zum Wiederherstellen geöffnet. Der Server startet neu, wenn sie bereit ist…';

  @override
  String get serverBackupRestoreFailed =>
      'Die letzte Wiederherstellung hat nicht geklappt. Auf dem Server wurde nichts geändert.';

  @override
  String get serverBackupBad => 'beschädigt';

  @override
  String get serverBackupLocked => 'gesperrt';

  @override
  String get serverBackupCheckedTip =>
      'Nach dem Erstellen geöffnet und geprüft. Dein Sicherungsschlüssel wird hier nicht getestet.';

  @override
  String get serverBackupChecked => 'Geöffnet und geprüft';

  @override
  String get serverBackupCheckFailed =>
      'Nach dem Erstellen geöffnet, dabei wurde ein Problem gefunden. Sichere jetzt erneut.';

  @override
  String get serversChangeAddress => 'Adresse ändern';

  @override
  String get serverAddressBody =>
      'Nutze dies, wenn der Server umgezogen ist. Openote prüft, ob die neue Adresse dieselbe Organisation enthält, bevor etwas dorthin gesendet wird. Was noch nicht gesendet ist, bleibt auf diesem Gerät und wird gesendet, sobald die Verbindung steht.';

  @override
  String get serverAddressField => 'Neue Adresse';

  @override
  String get serverAddressRun => 'Ändern';

  @override
  String get serverAddressDone => 'Die neue Adresse wird jetzt verwendet';

  @override
  String get serverErrNoServerKey =>
      'Dieses Gerät kennt den Schlüssel dieses Servers noch nicht und kann daher nicht erkennen, ob die neue Adresse derselbe Server ist. Tritt stattdessen mit einem neuen Code erneut bei.';

  @override
  String get serverErrUnknownDevice =>
      'Der Server unter dieser Adresse kennt dieses Gerät nicht. Tritt mit einem neuen Code erneut bei.';

  @override
  String get serverRollbackHeading => 'In der Zeit zurückgehen';

  @override
  String serverRollbackBody(int days) {
    return 'Cloudflare bewahrt den Verlauf dieses Servers $days Tage lang auf. Du kannst alles auf einen früheren Zeitpunkt zurücksetzen.';
  }

  @override
  String serverRollbackLast(String when, String who) {
    return 'Zuletzt auf $when zurückgesetzt, von $who.';
  }

  @override
  String serverRollbackKept(String until) {
    return 'Der Stand davor bleibt bis $until erhalten. Nur der Einrichtungscode des Hosting-Kontos und der Wiederherstellungscode können ihn zurückbringen, niemand, der hier angemeldet ist.';
  }

  @override
  String get serverRollbackButton => 'Zurückgehen';

  @override
  String get serverRollbackTitle => 'Auf einen früheren Zeitpunkt zurückgehen';

  @override
  String get serverRollbackWarn =>
      'Alles auf diesem Server, Personen, Geräte, Notizbücher und Einstellungen, wird auf den gewählten Zeitpunkt zurückgesetzt. Was seitdem geschrieben wurde, wird vom Server genommen, und die Geräte senden ihre eigenen Kopien erneut. Der jetzige Stand wird 30 Tage lang beiseitegelegt, unerreichbar für alle Angemeldeten.';

  @override
  String get serverRollbackDay => 'Tag';

  @override
  String serverRollbackAt(String when) {
    return 'Zurück auf $when';
  }

  @override
  String get serverRollbackTime => 'Uhrzeit';

  @override
  String get serverRollbackStarted =>
      'Wird zurückgesetzt. Der Server fängt sich gleich wieder, melde dich bei Bedarf neu an.';

  @override
  String get serverRollbackErr =>
      'Dieser Zeitpunkt kann nicht verwendet werden. Wähle einen anderen.';

  @override
  String get serverArchiveAutoBody =>
      'Oder lege etwa einmal am Tag eine Kopie in einem Ordner auf diesem Gerät ab, solange Openote geöffnet ist.';

  @override
  String get serverArchiveAutoTip =>
      'Synchronisiert Google Drive, OneDrive oder SharePoint den Ordner, liegen die Kopien auch außerhalb dieses Geräts';

  @override
  String serverArchiveAutoOn(String folder) {
    return 'Etwa einmal am Tag wird eine Kopie in $folder gespeichert.';
  }

  @override
  String serverArchiveAutoLast(String when) {
    return 'Letzte Kopie $when.';
  }

  @override
  String get serverArchiveAutoNone => 'Noch keine Kopie gespeichert.';

  @override
  String get serverArchiveAutoProblem =>
      'Der letzte Versuch hat nicht funktioniert. Prüfe, ob der Ordner noch da ist und der Server erreichbar ist.';

  @override
  String get serverArchiveAutoStart => 'Kopien in einem Ordner ablegen';

  @override
  String get serverArchiveAutoStop => 'Beenden';

  @override
  String get serverArchiveAutoKeyBody =>
      'Jede im Ordner gespeicherte Kopie ist mit diesem Schlüssel gesperrt. Bewahre ihn an einem sicheren Ort auf, der nicht dieses Gerät ist: Ohne ihn lässt sich keine Kopie öffnen. Dieses Gerät behält ihn ebenfalls, nur damit jede neue Kopie erstellt werden kann.';

  @override
  String get serverOffsiteBody =>
      'Oder lass den Server täglich eine Kopie an einen anderen Ort senden.';

  @override
  String get serverOffsiteHow =>
      'Jede Kopie ist gesperrt. Zum Wiederherstellen wählst du beim Einrichten eines neuen Servers alle nummerierten Seiten aus.';

  @override
  String get serverOffsiteS3Hint => 'Amazon S3, Cloudflare R2, Backblaze B2';

  @override
  String get serverOffsiteDavHint => 'Nextcloud und andere';

  @override
  String get serverOffsiteButton => 'An einen anderen Ort kopieren';

  @override
  String get serverOffsiteKindS3 => 'S3-kompatibel';

  @override
  String get serverOffsiteKindDav => 'WebDAV';

  @override
  String get serverOffsiteAddress => 'Adresse';

  @override
  String get serverOffsiteBucket => 'Bucket';

  @override
  String get serverOffsiteRegion => 'Region (optional)';

  @override
  String get serverOffsiteFolder => 'Ordner (optional)';

  @override
  String get serverOffsiteUser => 'Zugriffsschlüssel oder Benutzername';

  @override
  String get serverOffsiteSecret => 'Geheimer Schlüssel oder Passwort';

  @override
  String get serverOffsiteSave => 'Speichern und testen';

  @override
  String serverOffsiteWhere(String where) {
    return 'Kopiert nach $where.';
  }

  @override
  String serverOffsiteFailed(String when) {
    return 'Die Kopie vom $when hat nicht funktioniert. Es wird später erneut versucht.';
  }

  @override
  String get serverOffsiteRunning => 'Wird gerade kopiert.';

  @override
  String get serverOffsiteNone => 'Noch nichts kopiert.';

  @override
  String get serverOffsiteNow => 'Jetzt kopieren';

  @override
  String get serverOffsiteKeyBody =>
      'Jede Kopie, die der Server ablegt, ist mit diesem Schlüssel gesperrt. Bewahre ihn an einem sicheren Ort auf, der nicht dieser Server ist: Ohne ihn lässt sich keine Kopie öffnen. Der Server behält ihn ebenfalls, nur um jede Kopie zu sperren.';

  @override
  String get serverOffsiteErrUrl =>
      'Diese Adresse kann nicht verwendet werden. Sie muss mit https beginnen und darf nicht in einem privaten Netzwerk liegen.';

  @override
  String get serverOffsiteErrReach =>
      'Das hat nicht geklappt. Prüfe die Adresse und die Anmeldung.';

  @override
  String get serverOffsiteErrField =>
      'Prüfe die Angaben und versuche es erneut.';

  @override
  String serverUpdatesInstalling(String version) {
    return 'Version $version wird installiert. Notizbücher verbinden sich danach von selbst wieder.';
  }

  @override
  String serverUpdatesFailed(String version) {
    return 'Das letzte Update wurde nicht installiert, daher blieb der Server auf Version $version. Du kannst es erneut versuchen.';
  }

  @override
  String get serverUpdatesSetUpAgain =>
      'Dieser Server wurde eingerichtet, bevor Server sich selbst aktualisieren konnten. Nutze Server einrichten noch einmal mit demselben Cloudflare-Konto. Notizbücher und Personen bleiben erhalten.';

  @override
  String get serverUpdatesCannot =>
      'Dieser Server kann sich dort, wo er läuft, nicht selbst aktualisieren. Aktualisiere ihn stattdessen dort.';

  @override
  String serverUpdatesInstallTitle(String version) {
    return 'Server auf $version aktualisieren?';
  }

  @override
  String get serverUpdatesInstallBody =>
      'Der Server legt eine Sicherung an und startet dann mit der neuen Version neu. Die Notizbücher aller pausieren kurz und verbinden sich dann wieder. Startet die neue Version nicht, kehrt der Server von selbst zu dieser zurück.';

  @override
  String get serverUpdatesAutoOffTitle => 'Automatische Updates beenden?';

  @override
  String get serverUpdatesAutoOffBody =>
      'Du installierst dann jedes Update selbst von hier aus, auch Sicherheitskorrekturen.';

  @override
  String get serverUpdatesAutoOff => 'Ausschalten';

  @override
  String get serverPage => 'Serverseite';

  @override
  String get serverPageTip =>
      'Die eigene Webseite des Servers im Browser öffnen';

  @override
  String get serverOpenTip => 'Notizbücher und Einstellungen ansehen';

  @override
  String get serverNotebooksToJoin => 'Notizbücher, denen du beitreten kannst';

  @override
  String get serverNoNotebooks => 'Noch keine.';

  @override
  String get serverRailAdmins => 'Für Admins';

  @override
  String get serverPageAccount => 'Konto';

  @override
  String get serverSearchNotebooks => 'Notizbücher suchen';

  @override
  String get serverSearchNone => 'Kein Notizbuch passt.';

  @override
  String get serverAddMenu => 'Hinzufügen';

  @override
  String get serverAdvancedLead =>
      'Einstellungen, die die meisten Server nie ändern.';

  @override
  String get serverDevicesMaxTitle => 'Geräte pro Person';

  @override
  String get serverNewTeam => 'Neues Team';

  @override
  String get serverTeamNameHint => 'Name des Teams';

  @override
  String serverTeamMade(String name) {
    return '„$name“ erstellt';
  }

  @override
  String get serverTeamJoinCodeHint => 'Damit bitten Personen um Aufnahme';

  @override
  String get serverNewCollection => 'Neue Sammlung';

  @override
  String get serverCollectionNameHint => 'Name der Sammlung';

  @override
  String get serverMoveTo => 'Verschieben nach';

  @override
  String get serverNoCollection => 'Keine Sammlung';

  @override
  String get serverCollectionDelete => 'Sammlung löschen';

  @override
  String get shareFoundBy => 'Gefunden von';

  @override
  String get shareFoundByAll => 'Alle';

  @override
  String get serverOnThisDevice => 'Auf diesem Gerät';

  @override
  String get serverAddToDevice => 'Zu diesem Gerät hinzufügen';

  @override
  String get serverJoinNow => 'Beitreten';

  @override
  String get serverOthersMayAdd =>
      'Andere eigene Notizbücher hinzufügen lassen';

  @override
  String get serverOthersMayAddHint =>
      'Personen, mit denen du ein Notizbuch teilst, können hier auch eigene Notizbücher haben.';

  @override
  String serverAddedToDevice(String title) {
    return '„$title“ ist jetzt auf diesem Gerät';
  }

  @override
  String get shareFindHeading => 'Wer es finden kann';

  @override
  String get sharePrivate => 'Privat';

  @override
  String get sharePrivateHint => 'Nur Personen mit einem Code können beitreten';

  @override
  String get shareDiscoverable => 'Auffindbar';

  @override
  String get shareDiscoverableHint =>
      'Alle auf diesem Server können es sehen und beitreten';

  @override
  String get serverSetupUpdatedTitle => 'Dein Server ist aktualisiert';

  @override
  String serverSetupUpdatedBody(String version) {
    return 'Er läuft jetzt mit Version $version. Notizbücher, Personen und Anmeldungen bleiben, wie sie waren.';
  }

  @override
  String get serverSetupUpdatedJoin =>
      'Um ihn auf diesem Gerät zu nutzen, tritt ihm mit einem Code bei.';

  @override
  String nbdRemoveServerBody(String server) {
    return 'Es bleibt auf „$server“ und auf deinen anderen Geräten. Füge es hier über Server wieder hinzu.';
  }

  @override
  String nbdRefuseUnsentServer(String server) {
    return 'Deine neuesten Änderungen sind noch nicht auf „$server“, daher wurde das Notizbuch nicht entfernt. Versuche es erneut, wenn du online bist.';
  }

  @override
  String get serverRoleAdmin => 'Admin';

  @override
  String get serverRoleLead => 'Leitung';

  @override
  String get serverRoleMember => 'Mitglied';

  @override
  String get serverRoleOwner => 'Eigentümer';

  @override
  String get serverRoleGuest => 'Mit dir geteilt';

  @override
  String get serverYourDevices => 'Deine Geräte';

  @override
  String get serverThisDevice => 'Dieses Gerät';

  @override
  String serverLastSeen(String date) {
    return 'Zuletzt verwendet am $date';
  }

  @override
  String get serverSignOut => 'Abmelden';

  @override
  String get serverSignOutBody =>
      'Es synchronisiert nicht mehr mit diesem Server, bis es mit einem Code wieder beitritt. Auf dem Server wird nichts gelöscht.';

  @override
  String serverDevicesUsed(int used, int max) {
    return '$used von $max Geräten in Verwendung';
  }

  @override
  String serverDevicesEach(int count) {
    return '$count pro Person';
  }

  @override
  String get serverDevicesMaxTip =>
      'Wie viele Geräte jede Person nutzen kann. Ein niedrigerer Wert meldet niemanden ab.';

  @override
  String get serverAskedStaff => 'Möchte als Personal beitreten';

  @override
  String get serverAskedTeam => 'Möchte einem Team beitreten';

  @override
  String get serverStaffCode => 'Beitrittscode für Personal';

  @override
  String get serverStaffCodeHint =>
      'Wer mit diesem Code beitritt, wartet, bis du ihn hereinlässt';

  @override
  String get serverStaffNoCode => 'Noch kein Code';

  @override
  String serverStaffCopyText(String address, String code) {
    return 'Tritt meinem Openote-Server als Personal bei: Öffne Openote, wähle Notizbuch hinzufügen, dann Mit Code oder Link beitreten, und gib $address und $code ein.';
  }

  @override
  String serverMakeAdminTitle(String name) {
    return '$name zum Admin machen?';
  }

  @override
  String get serverMakeAdminBody =>
      'Admins können Personen hereinlassen, ihre Rollen ändern und den ganzen Server ändern und aktualisieren.';

  @override
  String serverUnmakeAdminTitle(String name) {
    return '$name nicht mehr Admin sein lassen?';
  }

  @override
  String get serverUnmakeAdminBody =>
      'Diese Person kann keine Personen mehr hereinlassen oder den Server ändern. Ihre Notizbücher bleiben ihre.';

  @override
  String get serverChangeRole => 'Ändern';

  @override
  String get serverSuspend => 'Sperren';

  @override
  String get serverResume => 'Entsperren';

  @override
  String get serverSuspended => 'Gesperrt';

  @override
  String serverSuspendTitle(String name) {
    return '$name sperren?';
  }

  @override
  String get serverSuspendBody =>
      'Die Person kann sich nicht anmelden oder synchronisieren, bis du das aufhebst. Nichts von ihr wird gelöscht.';

  @override
  String get serverYouOwn => 'Gehört dir';

  @override
  String get serverYouManage => 'Du verwaltest es';

  @override
  String get shareFindersCan => 'Wer es findet';

  @override
  String get shareOpenAll => 'Wer einen Code hat oder es findet, kommt hinein';

  @override
  String get shareOpenTip => 'Ein- oder Ausschalten ändert auch die Codes';

  @override
  String get serverSetUpAgain => 'Erneut einrichten';

  @override
  String get serverSetUpAgainTip =>
      'Setzt den Server dieser App mit demselben Cloudflare-Konto ein. Notizbücher und Personen bleiben.';

  @override
  String get cfErrNewer =>
      'Dieser Server hat bereits eine neuere Version als die in dieser App, daher wurde nichts geändert. Aktualisiere Openote und versuche es erneut.';

  @override
  String get serverSignInGoogle => 'Mit Google anmelden';

  @override
  String get serverSignInMicrosoft => 'Mit Microsoft anmelden';

  @override
  String get serverSignInTitle => 'Anmelden';

  @override
  String get serverSignInBody =>
      'Schließe die Anmeldung in deinem Browser ab. Komm dann zurück zu Openote.';

  @override
  String get serverSignInAgain => 'Browser erneut öffnen';

  @override
  String get serverSignInOffered =>
      'Dieser Server lässt dich sich auch mit einem Konto anmelden.';

  @override
  String get serverErrSignInRequired =>
      'Dieser Server verlangt zuerst eine Anmeldung mit Google oder Microsoft.';

  @override
  String get serverSignInWrongDomain =>
      'Dieses Konto wird von diesem Server nicht akzeptiert.';

  @override
  String get serverSignInNoAccount =>
      'Dieser Server kennt dieses Konto nicht. Bitte einen Admin, dich hineinzulassen.';

  @override
  String get serverSignInNotVerified =>
      'Die E-Mail-Adresse dieses Kontos ist nicht bestätigt.';

  @override
  String get serverSignInTaken =>
      'Dieses Konto ist hier schon mit einer anderen Person verknüpft.';

  @override
  String get serverSignInCancelled => 'Die Anmeldung wurde abgebrochen.';

  @override
  String get serverSignInExpired =>
      'Die Anmeldung hat zu lange gedauert. Versuche es noch einmal.';

  @override
  String get serverSignInProviderError =>
      'Google oder Microsoft hat nicht richtig geantwortet. Versuche es noch einmal.';

  @override
  String get serverSignInButton => 'Konto-Anmeldung';

  @override
  String get serverSignInButtonTip =>
      'Auf neuen Geräten mit Google oder Microsoft anmelden';

  @override
  String get serverSignInSettingsTitle => 'Mit Google oder Microsoft anmelden';

  @override
  String get serverSignInSettingsBody =>
      'Auf einem neuen Gerät melden sich Personen mit ihrem Konto an, statt einen Code einzugeben. Jedes Gerät behält seinen eigenen Schlüssel.';

  @override
  String get serverSignInNotSetUp =>
      'Nicht eingerichtet. Ein Admin kann es einschalten.';

  @override
  String get serverSignInMine => 'Dein Konto';

  @override
  String serverSignInLinked(String email) {
    return 'Verknüpft: $email';
  }

  @override
  String get serverSignInNotLinked =>
      'Noch nicht verknüpft. Verknüpfe es, um dich damit auf anderen Geräten anzumelden.';

  @override
  String get serverSignInLink => 'Mein Konto verknüpfen';

  @override
  String get serverSignInUnlink => 'Verknüpfung aufheben';

  @override
  String get serverSignInTenant => 'Microsoft-Verzeichnis';

  @override
  String get serverSignInTenantHelp =>
      'Die Verzeichnis-ID oder Domain deiner Organisation';

  @override
  String get serverSignInClientId => 'Client-ID';

  @override
  String get serverSignInSecret => 'Client-Geheimnis';

  @override
  String get serverSignInSecretSaved =>
      'Gespeichert. Leer lassen, um es zu behalten.';

  @override
  String get serverSignInDomains => 'E-Mail-Domains, die sich anmelden dürfen';

  @override
  String get serverSignInDomainsHelp =>
      'Mit Kommas trennen, zum Beispiel example.org. Wer eine davon hat, kann sich anmelden und bekommt ein Konto.';

  @override
  String get serverSignInRequire => 'Neue Personen müssen sich so anmelden';

  @override
  String get serverSignInRequireHint =>
      'Ein Code allein lässt keine neue Person mehr hinein.';

  @override
  String get serverSignInRedirect =>
      'Trage diese Adresse bei Google oder Microsoft ein';

  @override
  String get serverSignInSave => 'Speichern';

  @override
  String get serverSignInTurnOff => 'Ausschalten';

  @override
  String get serverSignInTurnOffBody =>
      'Personen können sich auf neuen Geräten nicht mehr mit Google oder Microsoft anmelden. Bereits verknüpfte Konten bleiben verknüpft.';

  @override
  String get serverSignInCustomOffBody =>
      'Alle bleiben auf den Geräten angemeldet, die sie jetzt nutzen. Auf einem neuen Gerät brauchen sie einen Code von einem Admin.';

  @override
  String get hintCapitalsText => 'Openote schreibt Satzanfänge groß.';

  @override
  String get hintTurnOff => 'Ausschalten';

  @override
  String get serverShareSpace => 'Platz pro Person';

  @override
  String get serverShareSpaceTip =>
      'Wie viel Platz jede Person nutzen kann, mit der du teilst. Ein niedrigerer Wert löscht nichts.';

  @override
  String serverSpaceEach(int gb) {
    return '$gb GB';
  }

  @override
  String get serverErrNeedsApproval =>
      'Das wartet auf die Zustimmung eines erfahrenen Admins. Er wurde gefragt.';

  @override
  String get serverApprovalsHeading => 'Wartende große Änderungen';

  @override
  String get serverApprovalNotebookDelete => 'Ein Notizbuch löschen';

  @override
  String get serverApprovalSpaceArchive => 'Ein Team archivieren';

  @override
  String get serverApprovalBackupRestore => 'Eine Sicherung wiederherstellen';

  @override
  String get serverApprovalBackupKey => 'Den Sicherungsschlüssel ändern';

  @override
  String get serverApprovalServerExport =>
      'Eine Kopie des ganzen Servers speichern';

  @override
  String get serverApprovalServerUpdate => 'Den Server aktualisieren';

  @override
  String get serverApprovalUpdatesSettings => 'Automatische Updates ändern';

  @override
  String get serverApprovalSigninConfig =>
      'Ändern, wer sich mit Google oder Microsoft anmelden kann';

  @override
  String get serverApprovalSigninOff =>
      'Die Anmeldung mit Google oder Microsoft ausschalten';

  @override
  String get serverApprovalLimits => 'Eine Grenze senken';

  @override
  String get serverApprovalOther => 'Eine große Änderung';

  @override
  String get serverApprovalAgreeTrust => 'Zustimmen und vertrauen';

  @override
  String serverApprovalAgreeTrustTip(String name) {
    return 'Zustimmen und bei $name künftig nicht mehr fragen';
  }

  @override
  String serverNewAdminUntil(String date) {
    return 'Neuer Admin bis $date. Große Änderungen warten auf einen anderen Admin.';
  }

  @override
  String get serverTrust => 'Vertrauen';

  @override
  String get serverTrustTip => 'Beendet das Nachfragen bei diesem Admin';

  @override
  String get serverActivityButton => 'Aktivität';

  @override
  String get serverActivityTitle => 'Aktivität';

  @override
  String serverActivityIntact(String n) {
    return 'Das Protokoll ist vollständig. Geprüft bis Eintrag $n.';
  }

  @override
  String get serverActivityCut =>
      'Das Protokoll ist kürzer oder anders als bei der letzten Prüfung auf diesem Gerät. Sag es den anderen Admins.';

  @override
  String get serverActivityChanged =>
      'Ein Eintrag im Protokoll wurde geändert. Sag es den anderen Admins.';

  @override
  String get serverActivitySignature =>
      'Das Protokoll ist nicht mit dem eigenen Schlüssel dieses Servers signiert. Sag es den anderen Admins.';

  @override
  String get serverActivitySave => 'Eine Kopie des Protokolls speichern';

  @override
  String get serverActivitySaved => 'Gespeichert.';

  @override
  String get serverActivityEmpty => 'Noch nichts.';

  @override
  String get serverActivityChecking => 'Das Protokoll wird geprüft';

  @override
  String serverActNotebookCreate(String who, String name) {
    return '$who hat das Notizbuch $name angelegt';
  }

  @override
  String serverActNotebookDelete(String who, String name) {
    return '$who hat das Notizbuch $name gelöscht';
  }

  @override
  String serverActRole(String who) {
    return '$who hat jemandes Rolle geändert';
  }

  @override
  String serverActSuspend(String who) {
    return '$who hat jemanden gesperrt';
  }

  @override
  String serverActResume(String who) {
    return '$who hat jemanden wieder zugelassen';
  }

  @override
  String serverActJoin(String who) {
    return '$who hat jemanden zugelassen';
  }

  @override
  String serverActCode(String who) {
    return '$who hat einen Code erstellt';
  }

  @override
  String serverActDevice(String who) {
    return '$who hat ein Gerät abgemeldet';
  }

  @override
  String serverActUpdate(String who) {
    return '$who hat den Server aktualisiert';
  }

  @override
  String serverActBackup(String who) {
    return '$who hat den Server gesichert';
  }

  @override
  String serverActRestore(String who) {
    return '$who hat eine Sicherung wiederhergestellt';
  }

  @override
  String serverActBackupKey(String who) {
    return '$who hat den Sicherungsschlüssel geändert';
  }

  @override
  String serverActExport(String who) {
    return '$who hat eine Kopie des ganzen Servers gespeichert';
  }

  @override
  String serverActSignin(String who) {
    return '$who hat die Anmeldung mit Google oder Microsoft geändert';
  }

  @override
  String serverActRequest(String who, String what) {
    return '$who hat gefragt: $what';
  }

  @override
  String serverActAgreed(String who) {
    return '$who hat einer Anfrage zugestimmt';
  }

  @override
  String serverActDeclined(String who) {
    return '$who hat eine Anfrage abgelehnt';
  }

  @override
  String serverActTrust(String who) {
    return '$who hat einem Admin vertraut';
  }

  @override
  String serverActSettings(String who) {
    return '$who hat eine Einstellung geändert';
  }

  @override
  String serverActSignedOutAll(String who) {
    return '$who hat alle abgemeldet';
  }

  @override
  String serverActOther(String who) {
    return '$who hat etwas auf diesem Server geändert';
  }

  @override
  String get serverActServer => 'Der Server';

  @override
  String cfErrTaken(String name) {
    return 'In diesem Konto gibt es schon etwas namens „$name“, das kein Openote-Server ist. Openote ändert es nicht. Wähle einen anderen Namen.';
  }

  @override
  String get cfErrNameBad =>
      'Nur Buchstaben, Zahlen und Bindestriche. Am Anfang und Ende ist kein Bindestrich erlaubt.';

  @override
  String cfAddressIs(String address) {
    return 'Die Adresse wird $address';
  }

  @override
  String get cfDifferentToken => 'Anderes Token verwenden';

  @override
  String get serverMoveChoose => 'Wähle den Server, auf den es kommt.';

  @override
  String get cfSignIn => 'Mit Cloudflare anmelden';

  @override
  String get cfSignInBody =>
      'Melde dich im Browser bei Cloudflare an. Openote richtet den Server ein. Es bleibt auf diesem Gerät angemeldet, um den Server später zu aktualisieren. Du kannst dich jederzeit abmelden.';

  @override
  String cfSignInSaid(String said) {
    return 'Cloudflare meldet: $said';
  }

  @override
  String get signInPageOpen => 'Openote öffnen';

  @override
  String addrNameTakenTry(String name, String suggestion) {
    return '„$name“ wird in diesem Konto schon verwendet. Es wurde nichts geändert. Versuche $suggestion.';
  }

  @override
  String get addrTakenNoneFree =>
      'Alle ähnlichen Adressen werden in diesem Konto schon verwendet. Versuche einen anderen Namen.';

  @override
  String get cfErrNotFoundHere =>
      'Dieser Server ist nicht in diesem Cloudflare-Konto. Melde dich bei dem Konto an, in dem er eingerichtet wurde.';

  @override
  String get cfErrNoRightsSignIn =>
      'Deine Cloudflare-Anmeldung enthält eine Berechtigung nicht, die Openote braucht. Melde dich ab und wieder an. Es wurde nichts geändert.';

  @override
  String get cfErrSignInEnded =>
      'Deine Cloudflare-Anmeldung ist abgelaufen. Melde dich erneut an.';

  @override
  String get cfStepCheckSignIn => 'Anmeldung und Konto geprüft';

  @override
  String get serverUpdatesSignIn =>
      'Melde dich bei Cloudflare an, um diesen Server zu aktualisieren. Auf dem Server und diesem Gerät wird nichts gespeichert.';

  @override
  String get serverUpdateSignInButton => 'Mit Cloudflare aktualisieren';

  @override
  String get cfTokenForgotten =>
      'Openote speichert kein Cloudflare-Token mehr. Das auf diesem Gerät gespeicherte wurde entfernt. Du kannst es auch in Cloudflare unter „Mein Profil“ und „API-Tokens“ löschen.';

  @override
  String get navIconAndColour => 'Symbol und Farbe';

  @override
  String get navAddDivider => 'Trennlinie hinzufügen';

  @override
  String get navDivider => 'Trennlinie';

  @override
  String get navAddLabel => 'Beschriften';

  @override
  String get settingsSidebarIcons => 'Symbole in der Seitenleiste';

  @override
  String get iconOwn => 'Übliches Symbol';

  @override
  String get iconEmoji => 'Emoji';

  @override
  String get iconNoColour => 'Keine Farbe';

  @override
  String get iconBook => 'Buch';

  @override
  String get iconSchool => 'Schule';

  @override
  String get iconScience => 'Naturwissenschaft';

  @override
  String get iconBiology => 'Biologie';

  @override
  String get iconMaths => 'Mathe';

  @override
  String get iconFunction => 'Summe';

  @override
  String get iconCode => 'Code';

  @override
  String get iconGlobe => 'Globus';

  @override
  String get iconLaw => 'Recht';

  @override
  String get iconArt => 'Kunst';

  @override
  String get iconMusic => 'Musik';

  @override
  String get iconFilm => 'Film';

  @override
  String get iconSport => 'Sport';

  @override
  String get iconFood => 'Essen';

  @override
  String get iconTravel => 'Reisen';

  @override
  String get iconWork => 'Arbeit';

  @override
  String get iconHome => 'Zuhause';

  @override
  String get iconMoney => 'Geld';

  @override
  String get iconHeart => 'Herz';

  @override
  String get iconNature => 'Natur';

  @override
  String get iconIdea => 'Idee';

  @override
  String get iconStar => 'Stern';

  @override
  String get serverWhereDockerHint => 'Auf einem Gerät, das dir gehört';

  @override
  String get dkTitle => 'Docker';

  @override
  String get dkMissing =>
      'Docker führt den Server aus. Installiere und öffne es. Dieser Bildschirm macht von selbst weiter.';

  @override
  String get dkLooking => 'Suche nach Docker.';

  @override
  String get dkStarting =>
      'Openote öffnet Docker. Der erste Start kann eine Minute dauern.';

  @override
  String get dkLookingLine => 'Suche nach Docker';

  @override
  String get dkFoundLine => 'Docker gefunden';

  @override
  String get dkRunningLine => 'Docker läuft';

  @override
  String get dkGet => 'Docker holen';

  @override
  String get dkPickAddress => 'Adresse wählen';

  @override
  String get dkAddressName => 'Name';

  @override
  String get dkAddressZone => 'Webadresse';

  @override
  String get dkNoZones =>
      'Dieses Konto hat noch keine Webadresse. Füge in Cloudflare eine hinzu und füge das Token dann erneut ein.';

  @override
  String get dkStepDocker => 'Docker läuft';

  @override
  String get dkStepDownload => 'Server heruntergeladen';

  @override
  String get dkStepServer => 'Server gestartet';

  @override
  String get dkStepTunnel => 'Adresse erstellt';

  @override
  String get dkStepReady => 'Von außen getestet';

  @override
  String get dkErrPull =>
      'Docker konnte den Server nicht herunterladen. Prüfe, ob dieses Gerät online ist.';

  @override
  String dkErrTaken(String name) {
    return '$name wird schon von etwas anderem verwendet. Es wurde nichts geändert.';
  }

  @override
  String get dkErrNotReady =>
      'Der Server hat von außen nicht geantwortet. Versuche es in einer Minute erneut.';

  @override
  String get dkErrFiles =>
      'Openote konnte den Server nicht auf diesem Gerät speichern.';

  @override
  String get dkErrOff =>
      'Docker wurde beendet. Öffne es und versuche es erneut.';

  @override
  String get dkErrRun => 'Docker konnte den Server nicht starten.';

  @override
  String get dkChangeAddress => 'Adresse ändern';

  @override
  String get dkDeviceOn =>
      'Andere erreichen ihn nur, solange dieses Gerät eingeschaltet ist.';

  @override
  String get dkErrNoRights =>
      'Deine Cloudflare-Anmeldung kann die Adresse nicht anlegen. Melde dich ab und dann wieder an.';

  @override
  String get insertFlowchart => 'Flussdiagramm';

  @override
  String get flowShape => 'Form';

  @override
  String get flowStart => 'Start oder Ende';

  @override
  String get flowStep => 'Schritt';

  @override
  String get flowDecision => 'Entscheidung';

  @override
  String get flowInput => 'Eingabe oder Ausgabe';

  @override
  String get flowDocument => 'Dokument';

  @override
  String get flowData => 'Gespeicherte Daten';

  @override
  String get flowSub => 'Anderes Flussdiagramm';

  @override
  String get flowJump => 'Sprung';

  @override
  String get flowRoute => 'Verlauf';

  @override
  String get flowRouteElbow => 'Mit Ecken';

  @override
  String get flowRouteStraight => 'Gerade';

  @override
  String get flowRouteCurve => 'Kurve';

  @override
  String get flowHeads => 'Pfeilspitzen';

  @override
  String get flowHeadsEnd => 'Am Ende';

  @override
  String get flowHeadsBoth => 'An beiden Enden';

  @override
  String get flowHeadsNone => 'Keine Pfeilspitzen';

  @override
  String get flowLine => 'Linie';

  @override
  String get flowLineSolid => 'Durchgezogen';

  @override
  String get flowLineDashed => 'Gestrichelt';

  @override
  String get flowColourNone => 'Keine Farbe';

  @override
  String flowAdd(String keys) {
    return 'Nächste Form ($keys)';
  }

  @override
  String a11yFlowShape(String shape, String text) {
    return '$shape: $text';
  }

  @override
  String a11yFlowArrow(String from, String to) {
    return 'Pfeil von $from nach $to';
  }

  @override
  String get a11yFlowNothing => 'nichts';

  @override
  String get kmFlowNext => 'Nächste Form in diese Richtung hinzufügen';

  @override
  String get flowYes => 'Ja';

  @override
  String get flowNo => 'Nein';

  @override
  String get serverUnblockJoin => 'Beitritt freigeben';

  @override
  String get serverUnblockJoinTip =>
      'Lässt Personen, die zu oft einen falschen Code eingegeben haben, es erneut versuchen';

  @override
  String get serverUnblockedJoin => 'Beitritt freigegeben';

  @override
  String get serverFinishTitle => 'Server fertigstellen';

  @override
  String get serverRecoveryFile => 'Openote Wiederherstellungscode';

  @override
  String get serverCodeMistyped =>
      'In diesem Code ist ein Tippfehler. Prüfe jede Ziffer.';

  @override
  String serverErrGuesses(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '1 Minute',
    );
    return 'Es wurden zu viele falsche Codes versucht. Der Beitritt mit einem Code geht in $_temp0 wieder.';
  }

  @override
  String serverBlockTitle(String server) {
    return 'Der Beitritt zu $server wurde gesperrt';
  }

  @override
  String serverBlockRecoveryTitle(String server) {
    return 'Jemand wollte $server übernehmen';
  }

  @override
  String serverBlockNetwork(int tries, String network) {
    return '$tries falsche Beitrittscodes kamen von $network.';
  }

  @override
  String serverBlockHere(int tries, String network) {
    return '$tries falsche Beitrittscodes kamen aus deinem eigenen Netzwerk, $network.';
  }

  @override
  String serverBlockAll(int tries) {
    return '$tries falsche Beitrittscodes kamen aus mehreren Netzwerken.';
  }

  @override
  String serverBlockRecovery(int tries, String network) {
    return '$tries falsche Wiederherstellungscodes kamen von $network.';
  }

  @override
  String serverBlockUntil(String when, String time) {
    return 'Gesperrt: $when. Endet: $time';
  }

  @override
  String serverBlockOver(String when) {
    return 'Gesperrt: $when. Jetzt vorbei.';
  }

  @override
  String serverBlockOpen(String names) {
    return 'Hier kommt man ohne Nachfrage hinein. Prüfe, wer beigetreten ist: $names';
  }

  @override
  String get serverBlockSafe =>
      'Niemand kann beitreten, ohne hereingelassen zu werden.';

  @override
  String get serverActBlocked =>
      'Der Beitritt wurde nach zu vielen falschen Codes gesperrt';

  @override
  String get serverActBlockedRecovery =>
      'Die Wiederherstellung wurde nach zu vielen falschen Codes gesperrt';

  @override
  String serverActUnblocked(String who) {
    return '$who hat den Beitritt freigegeben';
  }

  @override
  String serverErrGuessesDevice(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours Stunden',
      one: '1 Stunde',
    );
    return 'Auf diesem Gerät wurden zu viele falsche Codes versucht. Es kann in $_temp0 wieder einen Code benutzen.';
  }

  @override
  String serverBlockDeviceTitle(String server) {
    return 'Ein Gerät wurde auf $server gesperrt';
  }

  @override
  String serverBlockDevice(
      int tries, String device, String network, String person) {
    return '$tries falsche Beitrittscodes kamen von $device bei $network, angemeldet als $person.';
  }

  @override
  String serverBlockDeviceUnknown(int tries, String network) {
    return '$tries falsche Beitrittscodes kamen von einem Gerät unter $network. Es ist hier nicht angemeldet.';
  }

  @override
  String get serverUnblockDevice => 'Gerät freigeben';

  @override
  String get serverUnblockDeviceTip =>
      'Lässt dieses Gerät wieder einen Code benutzen';

  @override
  String get serverUnblockedDevice => 'Gerät freigegeben';

  @override
  String get serverActBlockedDevice =>
      'Ein Gerät wurde nach zu vielen falschen Codes gesperrt';

  @override
  String serverActUnblockedDevice(String who) {
    return '$who hat ein Gerät freigegeben';
  }

  @override
  String serverActMail(String who) {
    return '$who hat die E-Mail-Hinweise geändert';
  }

  @override
  String get serverApprovalMailConfig => 'Die E-Mail-Hinweise ändern';

  @override
  String get serverApprovalMailOff => 'Die E-Mail-Hinweise ausschalten';

  @override
  String get serverMailButton => 'E-Mail-Hinweise';

  @override
  String get serverMailTip =>
      'Eine E-Mail bekommen, wenn jemand diesen Server angreift';

  @override
  String get serverMailBody =>
      'Der Server schreibt dir über dein eigenes Postfach, wenn er falsche Codes sperrt, wenn der Wiederherstellungscode benutzt wird und wenn jemand Admin wird.';

  @override
  String get serverMailAddress => 'Senden von';

  @override
  String get serverMailServer => 'Mailserver';

  @override
  String get serverMailUser => 'Benutzername';

  @override
  String get serverMailPassword => 'Passwort';

  @override
  String get serverMailPasswordHint =>
      'Nimm ein App-Passwort aus deinem E-Mail-Konto';

  @override
  String get serverMailPasswordKept => 'Leer lassen, um es zu behalten';

  @override
  String get serverMailTo => 'Senden an';

  @override
  String serverMailSent(String to) {
    return 'Test-E-Mail gesendet an $to';
  }

  @override
  String serverMailLast(String when) {
    return 'Letzte E-Mail: $when';
  }

  @override
  String serverMailFailed(String when) {
    return 'Die E-Mail vom $when konnte nicht gesendet werden. Sie wird erneut versucht.';
  }

  @override
  String get serverMailOff => 'Ausschalten';

  @override
  String get serverMailErrRefused =>
      'Der Mailserver hat dieses Passwort abgelehnt.';

  @override
  String get serverMailErrReach => 'Der Mailserver ist nicht erreichbar.';

  @override
  String get serverMailErrInsecure =>
      'Dieser Mailserver hat keine sichere Verbindung. Das Passwort wurde nicht gesendet.';

  @override
  String get serverMailErrTo =>
      'Der Mailserver hat eine Adresse in „Senden an“ abgelehnt.';

  @override
  String get serverMailErrPort =>
      'Nimm Port 465, 587 oder 2525 für den Mailserver.';

  @override
  String get serverMailErrOld =>
      'Aktualisiere zuerst den Server. Diese Version kann keine E-Mails senden.';

  @override
  String get insertDiagram => 'Diagramm';

  @override
  String get diagramSearch => 'Diagramme suchen';

  @override
  String get diagramNoMatch => 'Keine passenden Diagramme.';

  @override
  String get diagramGroupShapes => 'Formen und Pfeile';

  @override
  String get diagramGroupComputing => 'Informatik';

  @override
  String get diagramGroupScience => 'Naturwissenschaft und Mathe';

  @override
  String get diagramMindMap => 'Mindmap';

  @override
  String get diagramMindMapWords =>
      'Brainstorming, Ideen, Gedankenkarte, Thema';

  @override
  String get diagramOrgChart => 'Organigramm';

  @override
  String get diagramOrgChartWords => 'Hierarchie, Organisation, Team, Baum';

  @override
  String get diagramDecisionTree => 'Entscheidungsbaum';

  @override
  String get diagramDecisionTreeWords =>
      'Auswahl, Optionen, Wahrscheinlichkeit, Verzweigung';

  @override
  String get diagramConceptMap => 'Begriffskarte';

  @override
  String get diagramConceptMapWords => 'Ideen, Beziehungen, Verbindungen';

  @override
  String get diagramFamilyTree => 'Stammbaum';

  @override
  String get diagramFamilyTreeWords => 'Genealogie, Ahnen, Familie, Eltern';

  @override
  String get diagramCycle => 'Kreislauf';

  @override
  String get diagramCycleWords => 'Kreis, Schleife, Zyklus, Wasserkreislauf';

  @override
  String get diagramDatabase => 'Datenbank';

  @override
  String get diagramDatabaseWords =>
      'ER-Diagramm, ERD, Entität, Beziehung, SQL, Tabellen, Schema';

  @override
  String get diagramClasses => 'Klassen';

  @override
  String get diagramClassesWords => 'UML, Klassendiagramm, Objekt, Vererbung';

  @override
  String get diagramState => 'Zustände';

  @override
  String get diagramStateWords =>
      'Zustandsautomat, Zustandsdiagramm, UML, Automat';

  @override
  String get diagramNetwork => 'Netzwerk';

  @override
  String get diagramNetworkWords => 'Server, Router, Internet, Topologie';

  @override
  String get diagramFoodWeb => 'Nahrungsnetz';

  @override
  String get diagramFoodWebWords => 'Nahrungskette, Ökosystem, Biologie, Tiere';

  @override
  String get diagramFlowchartWords =>
      'Ablaufdiagramm, Programmablaufplan, Schritte, Algorithmus, Prozess, Programm';

  @override
  String get flowEllipse => 'Oval';

  @override
  String get flowEntity => 'Liste mit Überschrift';

  @override
  String get flowHeadsMany => 'Eins zu viele';

  @override
  String get flowTidy => 'Aufräumen';

  @override
  String get flowStepThrough => 'Schritt für Schritt';

  @override
  String get flowWalkAgain => 'Von vorn';

  @override
  String get diagramGroupCharts => 'Datendiagramme';

  @override
  String get chartBar => 'Balken';

  @override
  String get chartBarWords => 'Balkendiagramm, Säulendiagramm, vergleichen';

  @override
  String get chartLine => 'Linie';

  @override
  String get chartLineWords => 'Liniendiagramm, Trend, Verlauf';

  @override
  String get chartPie => 'Kreis';

  @override
  String get chartPieWords => 'Kreisdiagramm, Tortendiagramm, Anteil, Prozent';

  @override
  String get chartScatter => 'Streudiagramm';

  @override
  String get chartScatterWords =>
      'Punktwolke, Punkte, Korrelation, Ausgleichsgerade, xy';

  @override
  String get chartStacked => 'Gestapelt';

  @override
  String get chartStackedWords => 'Stapeldiagramm, Teile, Summe';

  @override
  String get chartArea => 'Fläche';

  @override
  String get chartAreaWords => 'Flächendiagramm, Verlauf';

  @override
  String get chartHistogram => 'Histogramm';

  @override
  String get chartHistogramWords =>
      'Häufigkeit, Verteilung, Klassen, Statistik';

  @override
  String get chartBox => 'Boxplot';

  @override
  String get chartBoxWords =>
      'Kastengrafik, Median, Quartile, Ausreißer, Statistik';

  @override
  String get chartRadar => 'Netz';

  @override
  String get chartRadarWords =>
      'Netzdiagramm, Spinnennetz, Fähigkeiten, vergleichen';

  @override
  String get chartHeatmap => 'Heatmap';

  @override
  String get chartHeatmapWords => 'Raster, Matrix, Intensität';

  @override
  String get chartTreemap => 'Kachelgrafik';

  @override
  String get chartTreemapWords => 'Treemap, Kacheln, Anteil, Budget';

  @override
  String get chartSankey => 'Sankey';

  @override
  String get chartSankeyWords => 'Flüsse, Energie, Geld, von und nach';

  @override
  String get chartPyramid => 'Pyramide';

  @override
  String get chartPyramidWords => 'Dreieck, Ebenen, Schichten, Ökologie';

  @override
  String get chartFunnel => 'Trichter';

  @override
  String get chartFunnelWords => 'Stufen, Konversion, Verkauf';

  @override
  String chartSeries(String n) {
    return 'Reihe $n';
  }

  @override
  String get chartKind => 'Diagrammart';

  @override
  String get chartNumbers => 'Zahlen';

  @override
  String get chartTitle => 'Titel';

  @override
  String get chartGoToTable => 'Zur Tabelle';

  @override
  String get chartUnlink => 'Von Tabelle trennen';

  @override
  String get chartNothing => 'Noch keine Zahlen';

  @override
  String a11yChart(String kind, String data) {
    return 'Diagramm $kind: $data';
  }

  @override
  String get flowWords => 'Text';

  @override
  String get flowFrame => 'Rahmen';

  @override
  String get diagramNotRead =>
      'Etwas in diesem Mermaid-Text kann nicht gelesen werden.';

  @override
  String get serverOffsiteKindGoogle => 'Google Drive';

  @override
  String get serverOffsiteKindOneDrive => 'OneDrive';

  @override
  String get serverOffsiteDriveHint =>
      'Der Server erreicht nur die Kopien, die er dort ablegt';

  @override
  String get serverOffsiteSignIn => 'Anmelden';

  @override
  String get serverOffsiteSignInAgain => 'Erneut anmelden';

  @override
  String serverOffsiteCodeHow(String site) {
    return 'Gib diesen Code auf $site ein, auf einem beliebigen Gerät.';
  }

  @override
  String get serverOffsiteOpenPage => 'Seite öffnen';

  @override
  String get serverOffsiteWaiting => 'Warten auf die Anmeldung …';

  @override
  String get serverOffsiteErrDeclined =>
      'Die Anmeldung wurde nicht abgeschlossen. Versuche es erneut.';

  @override
  String get serverOffsiteErrFull =>
      'Dort ist kein Platz mehr für eine Kopie. Schaffe Platz und kopiere dann erneut.';

  @override
  String get serverOffsiteErrSignIn =>
      'Der Server ist dort nicht mehr angemeldet. Es wird nichts kopiert.';

  @override
  String get serverOffsiteTrying =>
      'Die Kopie wurde unterbrochen. Sie wird von selbst fortgesetzt.';

  @override
  String get serverRollbackRunning =>
      'Der Server wird gerade zurückgesetzt. Das kann einige Minuten dauern.';

  @override
  String get serverRollbackBack =>
      'Seitdem entfernte Personen und Geräte haben wieder Zugriff. Prüfe sie danach.';

  @override
  String serverActRollback(String who) {
    return '$who hat den Server auf einen früheren Zeitpunkt zurückgesetzt';
  }

  @override
  String get serverActRollbackFailed =>
      'Das Zurücksetzen auf einen früheren Zeitpunkt hat nicht geklappt';

  @override
  String get serverActRollbackKept =>
      'Zugriffe, die seitdem beendet wurden, bleiben beendet';

  @override
  String get serverErrNoAdminThen =>
      'Niemand, der damals Admin war, kann sich jetzt anmelden. Nutze stattdessen den Wiederherstellungscode.';

  @override
  String get serverErrPutAside =>
      'Dieser Zeitpunkt liegt vor der letzten Wiederherstellung und kann jetzt nicht gewählt werden. Mach zuerst das letzte Zurücksetzen rückgängig oder nutze den Wiederherstellungsbefehl auf dem Server.';

  @override
  String serverActOffsite(String who) {
    return '$who hat geändert, wohin der Server kopiert wird';
  }

  @override
  String get serverActOffsiteFailed =>
      'Eine Kopie an einen anderen Ort hat nicht geklappt';

  @override
  String get serverApprovalOffsiteOff =>
      'Kopieren an einen anderen Ort beenden';

  @override
  String get flowLineThick => 'Dick';

  @override
  String get flowLineDotted => 'Gepunktet';

  @override
  String get flowHeadsOne => 'Eins zu eins';

  @override
  String get kmFlowLook => 'Form, Linie oder Farbe ändern';

  @override
  String get kmFlowGo => 'Zur nächsten Form oder zum nächsten Pfeil';

  @override
  String get kmFlowWords => 'In den Text gehen';

  @override
  String get kmFlowBack => 'Neue leere Form entfernen';

  @override
  String get kmFlowJoin => 'Mit einer vorhandenen Form verbinden';

  @override
  String get flowMakeCards => 'Karteikarten erstellen';

  @override
  String get flowNoCards => 'Karteikarten entfernen';

  @override
  String get diagramGroupPlans => 'Pläne';

  @override
  String get diagramGroupComparing => 'Vergleichen';

  @override
  String get diagramProcess => 'Prozess';

  @override
  String get diagramProcessWords =>
      'Swimlanes, Schwimmbahnen, Zuständigkeiten, Ablauf, BPMN';

  @override
  String get diagramTimeline => 'Zeitstrahl';

  @override
  String get diagramTimelineWords =>
      'Zeitleiste, Geschichte, Ereignisse, Daten, Jahre';

  @override
  String get chartGantt => 'Gantt';

  @override
  String get chartGanttWords => 'Projektplan, Zeitplan, Aufgaben, Termine';

  @override
  String get diagramCriticalPath => 'Kritischer Pfad';

  @override
  String get diagramCriticalPathWords =>
      'CPM, PERT, Netzplan, Abhängigkeiten, längster Weg';

  @override
  String get diagramJourney => 'Journey';

  @override
  String get diagramJourneyWords =>
      'Customer Journey, Nutzerreise, Erlebnis, Stimmung, Gefühle';

  @override
  String get diagramVenn => 'Venn';

  @override
  String get diagramVennWords =>
      'Mengen, Überschneidung, Kreise, Gemeinsamkeiten, Schnittmenge';

  @override
  String get diagramQuadrant => 'Quadranten';

  @override
  String get diagramQuadrantWords =>
      'Matrix, dringend wichtig, Eisenhower, Prioritäten, Aufwand Nutzen';

  @override
  String get diagramSwot => 'SWOT';

  @override
  String get diagramSwotWords =>
      'Stärken, Schwächen, Chancen, Risiken, Analyse';

  @override
  String get swotStrengths => 'Stärken';

  @override
  String get swotWeaknesses => 'Schwächen';

  @override
  String get swotOpportunities => 'Chancen';

  @override
  String get swotThreats => 'Risiken';

  @override
  String get diagramFishbone => 'Fischgräte';

  @override
  String get diagramFishboneWords => 'Ishikawa, Ursache und Wirkung, Problem';

  @override
  String get diagramSequence => 'Sequenz';

  @override
  String get diagramSequenceWords =>
      'UML, Nachrichten, Lebenslinie, Protokoll, Aufrufe';

  @override
  String get diagramSystem => 'System';

  @override
  String get diagramSystemWords =>
      'Architektur, C4, Komponenten, Dienste, Cloud';

  @override
  String get diagramLogicGates => 'Logikgatter';

  @override
  String get diagramLogicGatesWords =>
      'AND, OR, NOT, digital, boolesch, Elektronik';

  @override
  String get diagramGit => 'Git';

  @override
  String get diagramGitWords => 'Branches, Commits, Merge, Versionsverwaltung';

  @override
  String get diagramCircuit => 'Stromkreis';

  @override
  String get diagramCircuitWords =>
      'Schaltplan, Widerstand, Batterie, Lampe, Schalter, Physik';

  @override
  String get diagramForces => 'Kräfte';

  @override
  String get diagramForcesWords =>
      'Freikörperbild, Physik, Schwerkraft, Reibung, Vektoren';

  @override
  String get diagramRays => 'Strahlengang';

  @override
  String get diagramRaysWords =>
      'Licht, Linse, Optik, Brennpunkt, Bild, Physik';

  @override
  String get diagramEnergyLevels => 'Energieniveaus';

  @override
  String get diagramEnergyLevelsWords =>
      'Elektronen, Atom, Photon, Emission, Spektrum, Chemie';

  @override
  String get diagramPedigree => 'Stammbaumanalyse';

  @override
  String get diagramPedigreeWords =>
      'Genetik, Vererbung, Merkmal, Biologie, Generationen';

  @override
  String get diagramPunnett => 'Punnett';

  @override
  String get diagramPunnettWords =>
      'Quadrat, Genetik, Allele, Kreuzung, dominant, rezessiv, Biologie';

  @override
  String get diagramNumberLine => 'Zahlenstrahl';

  @override
  String get diagramNumberLineWords =>
      'Mathe, Ungleichung, Intervall, ganze Zahlen';

  @override
  String get flowRun => 'Ausführen';

  @override
  String get flowRunOn => 'Bis zum Ende ausführen';

  @override
  String get flowCodeToPage => 'Zur Seite hinzufügen';

  @override
  String flowNoValue(String name) {
    return '$name hat noch keinen Wert';
  }

  @override
  String get flowCantWork => 'Das lässt sich nicht berechnen';

  @override
  String flowStillGoing(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Läuft nach $countString Schritten noch';
  }

  @override
  String get serverCodeOpenFile => 'Gespeicherte Datei öffnen';

  @override
  String get serverCodeFileNone => 'In dieser Datei steht kein Code.';

  @override
  String get serverBackupKeyFile => 'Openote-Sicherungsschlüssel';

  @override
  String get deviceBrowser => 'Ein Browser';

  @override
  String get barPenThinner => 'Dünner';

  @override
  String get barPenThicker => 'Dicker';

  @override
  String addDeviceAccount(String signIn) {
    return 'Oder wähle dort, sobald dein Konto verknüpft ist, $signIn, statt den Code einzugeben.';
  }

  @override
  String get deviceMineOther => 'Dein anderes Gerät';

  @override
  String viewerAskTitle(String what) {
    return 'Zugriff auf „$what“ anfragen';
  }

  @override
  String get viewerYourName => 'Dein Name';

  @override
  String viewerAsk(String owner) {
    return '$owner fragen';
  }

  @override
  String get viewerAskOwner => 'die Besitzerin oder den Besitzer';

  @override
  String viewerWaitingTitle(String owner) {
    return 'Warten auf $owner';
  }

  @override
  String get viewerWaitingBody =>
      'Die Besitzerin oder der Besitzer wurde informiert. Diese Seite öffnet das Notizbuch von selbst, sobald du hineindarfst.';

  @override
  String get viewerDeclined => 'Du wurdest nicht hineingelassen.';

  @override
  String get viewerClosed =>
      'Dieser Link lässt sich nicht im Web öffnen. Frag die Besitzerin oder den Besitzer, oder öffne ihn in Openote.';

  @override
  String get viewerOffline =>
      'Der Server ist nicht erreichbar. Prüfe deine Verbindung und versuche es noch einmal.';

  @override
  String get viewerTryAgain => 'Erneut versuchen';

  @override
  String get shareWebTitle => 'Auch im Browser öffnen';

  @override
  String get shareWebOn =>
      'Wer hineindarf, kann es im Browser lesen, aber nicht ändern.';

  @override
  String get shareWebOff => 'Aus. Nur die Openote-App öffnet es.';

  @override
  String get viewerRemember => 'Diesen Browser merken';

  @override
  String get viewerRememberHint =>
      'Auf einem gemeinsam genutzten Computer ausgeschaltet lassen.';

  @override
  String get viewerNothing =>
      'Für dich ist noch nichts im Web freigegeben. Frag die Besitzerin oder den Besitzer.';

  @override
  String get viewerSignInTitle => 'Anmelden, um deine Notizbücher zu lesen';

  @override
  String get serverDevicesSelfAdd => 'Erlaube, eigene Geräte hinzuzufügen';

  @override
  String get serverDevicesSelfAddHint =>
      'Aus: Nur ein Admin kann eine Person auf einem neuen Gerät anmelden.';

  @override
  String get serverTogetherTitle => 'Wie arbeiten die Mitglieder zusammen?';

  @override
  String get serverApart => 'Getrennt';

  @override
  String get serverApartHint =>
      'Mitglieder sehen nur ihre eigene Arbeit. Leitende sehen alles';

  @override
  String get serverTogether => 'Gemeinsam';

  @override
  String get serverTogetherHint =>
      'Mitglieder sehen die Arbeit der anderen und können Links teilen';

  @override
  String get addrErrBad =>
      'Nur Buchstaben, Ziffern und Bindestriche, mit einem Punkt zwischen den Teilen. Höchstens vier Teile.';

  @override
  String get addrDeepTunnel =>
      'Das kostenlose Zertifikat von Cloudflare deckt einen Teil vor der Domain ab, etwa notes.example.com. Mehr Teile brauchen ein kostenpflichtiges Zertifikat von Cloudflare. Nimm einen Teil oder richte zuerst dieses Zertifikat ein.';

  @override
  String get addrNoDomains =>
      'Um deine eigene Domain zu nutzen, erstelle das Token mit „Cloudflare öffnen“ neu, damit es deine Domains sehen kann.';

  @override
  String addrTakenTry(String address) {
    return 'Diese Adresse wird in diesem Konto schon von etwas genutzt. Nichts wurde geändert. Versuche $address.';
  }

  @override
  String get addDeviceHow =>
      'Wähle auf dem neuen Gerät Notizbuch hinzufügen, dann Mit Code oder Link beitreten, und gib das hier ein.';

  @override
  String get addDeviceOnlyYours =>
      'Nur für ein Gerät von dir. Lies ihn niemandem vor und schick ihn niemandem.';

  @override
  String get addDeviceWaiting => 'Warten auf das Gerät';

  @override
  String get addDeviceGone =>
      'Dieser Code gilt nicht mehr. Er ist abgelaufen oder wurde dreimal falsch eingegeben.';

  @override
  String get addDeviceIsYours => 'Ist das dein Gerät?';

  @override
  String addDeviceActs(String server) {
    return 'Es handelt auf „$server“ als du.';
  }

  @override
  String addDeviceActsAdmin(String server) {
    return 'Es handelt auf „$server“ als du, auch als Admin.';
  }

  @override
  String get addDeviceAsked =>
      'Hat dich jemand nach dem Code gefragt? Wähle Nicht meins.';

  @override
  String get addDeviceMine => 'Meins';

  @override
  String get addDeviceNotMine => 'Nicht meins';

  @override
  String addDeviceDone(String device) {
    return '„$device“ gehört dir';
  }

  @override
  String addDeviceDoneBody(String server) {
    return 'Deine Notizbücher auf „$server“ sind unterwegs dorthin.';
  }

  @override
  String get addDeviceOthers => 'Zu deinen anderen Servern hinzufügen';

  @override
  String get addDeviceOffered => 'Tritt bei, sobald Openote dort offen ist';

  @override
  String joinAreYou(String name) {
    return 'Bist du $name?';
  }

  @override
  String joinPersonsDevice(String name) {
    return 'Gerät von $name';
  }

  @override
  String joinActsAs(String name, String server) {
    return 'Dieses Gerät handelt auf „$server“ als $name, mit allen Notizbüchern von $name dort.';
  }

  @override
  String get joinSomeoneElses =>
      'Möchtest du das Notizbuch von jemand anderem? Bitte darum, es zu teilen.';

  @override
  String joinIAm(String name) {
    return 'Ich bin $name';
  }

  @override
  String joinWaitTitle(String device) {
    return 'Warten auf „$device“';
  }

  @override
  String joinWaitBody(String device) {
    return 'Wähle auf „$device“ Meins.';
  }

  @override
  String joinNotYours(String device) {
    return '„$device“ hat nicht zugestimmt. Hol dir dort einen neuen Code und versuch es noch einmal.';
  }

  @override
  String get serverErrWrongCode =>
      'Dieser Code hat nicht funktioniert. Prüf ihn auf deinem anderen Gerät und versuch es noch einmal.';

  @override
  String get serverErrSignedIn =>
      'Dieses Gerät ist auf dem Server schon als jemand anderes angemeldet.';

  @override
  String get serverErrDevicesOff =>
      'Geräte hinzufügen ist auf diesem Server aus. Frag einen Admin.';

  @override
  String get serverCodeShort =>
      'Noch ein Zeichen. Sieht dein Code aus wie ABCD-EFGH, gib auch den Strich ein.';

  @override
  String get yourDevicesHint =>
      'Füge eines hinzu oder entferne eines, das du nicht mehr nutzt';

  @override
  String yourDevicesAddedBy(String device) {
    return 'hinzugefügt von $device';
  }

  @override
  String get yourDevicesEmpty =>
      'Deine Geräte teilen Notizbücher über einen Server. Richte einen ein oder tritt einem bei und füge dann hier deine anderen Geräte hinzu.';

  @override
  String get yourDevicesAlso => 'Auch auf deinen anderen Geräten';

  @override
  String yourDevicesOn(String devices) {
    return 'Auf $devices';
  }

  @override
  String yourDevicesAllow(String devices) {
    return 'Öffne Openote auf $devices und wähle Erlauben';
  }

  @override
  String get yourDevicesJoining => 'Beitritt läuft';

  @override
  String get yourDevicesRefused => 'Dein anderes Gerät hat Nicht jetzt gewählt';

  @override
  String get yourDevicesNotThere => 'Dein anderes Gerät ist nicht mehr dabei';

  @override
  String get yourDevicesOff =>
      'Geräte hinzufügen ist dort aus. Frag einen Admin';

  @override
  String get yourDevicesSignedOut =>
      'Dieses Gerät wurde abgemeldet. Füge es zuerst mit einem Code neu hinzu';

  @override
  String get yourDevicesFailed => 'Beitritt nicht möglich';

  @override
  String yourDevicesElse(String name) {
    return 'Dieses Gerät ist dort als $name, nicht als du auf deinem anderen Gerät';
  }

  @override
  String get yourDevicesRemove => 'Gerät entfernen';

  @override
  String yourDevicesAddTo(String server) {
    return 'Zu „$server“ hinzufügen';
  }

  @override
  String yourDevicesSignOut(String server) {
    return 'Von „$server“ abmelden';
  }

  @override
  String yourDevicesSignOutTitle(String device, String server) {
    return '„$device“ von „$server“ abmelden?';
  }

  @override
  String yourDevicesMenu(String device) {
    return 'Mehr für „$device“';
  }

  @override
  String yourDevicesRemoveTitle(String device) {
    return '„$device“ entfernen?';
  }

  @override
  String yourDevicesRemoveBody(String servers) {
    return 'Es wird von $servers abgemeldet und kann nirgends mehr als du beitreten.';
  }

  @override
  String get yourDevicesRemoveNotes =>
      'Notizen, die schon darauf sind, bleiben darauf. Wurde es gestohlen, ändere die Passwörter, die du darauf genutzt hast.';

  @override
  String yourDevicesRemoveAlso(String device) {
    return 'Auch „$device“ entfernen, das es hinzugefügt hat';
  }

  @override
  String yourDevicesRemoved(String device) {
    return '„$device“ ist entfernt';
  }

  @override
  String get yourDevicesOut => 'Abgemeldet';

  @override
  String get yourDevicesAway => 'Nicht erreichbar. Openote versucht es weiter';

  @override
  String get yourDevicesNotHere =>
      'Dieses Gerät ist nicht dabei. Bitte den Admin, das andere abzumelden';

  @override
  String get yourDevicesHide => 'Vor meinen anderen Geräten verbergen';

  @override
  String get yourDevicesHideHint =>
      'Ein: Sie erfahren nicht, dass du auf diesem Server bist.';

  @override
  String ownAskTitle(String device, String server) {
    return '„$device“ zu „$server“ lassen?';
  }

  @override
  String ownAskBody(String name) {
    return 'Dein Gerät. Es tritt als du bei, $name.';
  }

  @override
  String ownAskReplaces(String device) {
    return 'Du hast dort deine Gerätegrenze erreicht, daher wird „$device“ abgemeldet. Wähle noch einmal Erlauben, wenn das in Ordnung ist.';
  }

  @override
  String ownAskAway(String servers) {
    return 'Openote muss zuerst bei $servers nachfragen, erreicht es aber nicht. Versuche es später noch einmal.';
  }

  @override
  String get ownAllow => 'Erlauben';

  @override
  String ownOfferTitle(String devices, String server) {
    return '$devices ist auch auf „$server“';
  }

  @override
  String get ownOfferBody => 'Auch auf diesem Gerät beitreten?';

  @override
  String ownAddedTitle(String device) {
    return '„$device“ wurde deinen Geräten hinzugefügt';
  }

  @override
  String get ownAddedBody => 'Warst du das nicht, wähle Nicht meins.';

  @override
  String ownJoinedTitle(String server) {
    return 'Dieses Gerät ist „$server“ beigetreten';
  }

  @override
  String deviceLineYours(String a, String b) {
    return '„$a“ und „$b“ gehören beide dir';
  }

  @override
  String deviceLineAsking(String a, String b) {
    return '„$a“ und „$b“, noch nicht beide deine';
  }

  @override
  String get yourDevice => 'Dein Gerät';

  @override
  String get handoutSectionName => 'Unterlagen';

  @override
  String get navMenuHandOut => 'Austeilen';

  @override
  String get handoutTitle => 'Diese Seite austeilen';

  @override
  String get handoutWho => 'Wer eine Kopie bekommt';

  @override
  String get handoutEveryone => 'Alle im Team';

  @override
  String get handoutChosen => 'Ausgewählte Mitglieder';

  @override
  String get handoutHandIn => 'Mitglieder können es abgeben';

  @override
  String get handoutLock => 'Eine Kopie nach der Abgabe sperren';

  @override
  String get handoutDone =>
      'Ausgeteilt. Das Gerät jedes Mitglieds holt seine eigene Kopie.';

  @override
  String get navMenuHandIn => 'Abgeben';

  @override
  String get handoutsHeading => 'Ausgeteiltes';

  @override
  String get handoutStateWaiting => 'Wartet auf ihr Gerät';

  @override
  String get handoutStateNotStarted => 'Nicht begonnen';

  @override
  String get handoutStateWorking => 'In Arbeit';

  @override
  String get handoutStateHandedIn => 'Abgegeben';

  @override
  String get handoutStateChanged => 'Seit der Abgabe geändert';

  @override
  String get handoutStateReturned => 'Zurückgegeben';

  @override
  String get handoutReturn => 'Zurückgeben';

  @override
  String get handoutUpdateCopies => 'Kopien aktualisieren';

  @override
  String get handoutStop => 'Nicht mehr austeilen';

  @override
  String get handoutUpdateNote =>
      'Nur Mitglieder, die noch nicht begonnen haben, bekommen die neue Version.';

  @override
  String handoutProgress(int done, int total) {
    return '$done von $total abgegeben';
  }

  @override
  String get serverSignInOrgs => 'Organisationen, die per Anmeldung beitreten';

  @override
  String get serverSignInOrgsHelp =>
      'Personen aus diesen Organisationen werden als Mitglieder aufgenommen, sobald sie sich mit Microsoft anmelden.';

  @override
  String get serverSignInOrgsAdd => 'Meine Organisation hinzufügen';

  @override
  String get viewerOpenApp => 'In Openote öffnen';

  @override
  String get viewerGetApp => 'Openote herunterladen';

  @override
  String get serverNoViewer =>
      'Dieser Server kann Notizbücher noch nicht im Browser anzeigen.';

  @override
  String get serverAddViewer => 'Browser-Ansicht hinzufügen';

  @override
  String get serverAddViewerTip =>
      'Fügt dem Server mit demselben Cloudflare-Konto die Browser-Ansicht hinzu. Notizbücher und Personen bleiben.';

  @override
  String get handoutReview => 'Ansehen';

  @override
  String get handoutAfterHandIn => 'nach der Abgabe';

  @override
  String get handoutNotOnDevice =>
      'Diese Kopie ist noch nicht auf diesem Gerät.';

  @override
  String get handoutNothingLater =>
      'Seit der Abgabe wurde nichts hinzugefügt oder geändert.';

  @override
  String get handoutAdded => 'Neu';

  @override
  String get handoutEdited => 'Geändert';

  @override
  String get handoutShowOnPage => 'Auf der Seite zeigen';

  @override
  String serverWaitingStrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen warten auf Aufnahme',
      one: '1 Person wartet auf Aufnahme',
    );
    return '$_temp0';
  }

  @override
  String get serverWaitingOpen => 'Ansehen';

  @override
  String get handoutLateMark => 'Nach der Abgabe';

  @override
  String get handoutEditedLate => 'Nach der Abgabe geändert';

  @override
  String get handoutWasLabel => 'Abgegeben';

  @override
  String get handoutNowLabel => 'Jetzt';

  @override
  String get handoutNowGone => 'Nicht mehr auf der Seite';

  @override
  String get serverSignInOrganisation => 'Mit deiner Organisation anmelden';

  @override
  String get serverSignInCustomTitle => 'Die Anmeldung deiner Organisation';

  @override
  String get serverSignInCustomHint =>
      'Für Okta, Keycloak, eine Universität und andere';

  @override
  String get serverSignInCustomHelp =>
      'Für Okta, Keycloak, eine Hochschule oder jede andere OpenID-Connect-Anmeldung. Wer sie betreut, trägt Openote dort als öffentlichen Client mit PKCE und der Weiterleitungsadresse http://localhost (beliebiger Port) ein. Personen mit den unten genannten Domains treten als Mitglieder bei, sobald sie sich anmelden.';

  @override
  String get serverSignInIssuer => 'Anmeldeadresse';

  @override
  String get serverSignInCustomClient => 'Für Openote registrierte Client-ID';

  @override
  String get serverSignInCustomDomains =>
      'E-Mail-Domains, die beitreten dürfen';

  @override
  String get shareCopyCode => 'Code kopieren';

  @override
  String get shareCopyLink => 'Link kopieren';

  @override
  String get shareCopyInvite => 'Einladung kopieren';

  @override
  String get shareCodeCopied => 'Code kopiert';

  @override
  String get shareInviteCopied => 'Einladung kopiert';

  @override
  String get shareWebOnOpen =>
      'Alle mit dem Link können es im Browser lesen. Ändern können sie es nicht.';

  @override
  String get partBox => 'Kasten';

  @override
  String get partRounded => 'Abgerundeter Kasten';

  @override
  String get partCircle => 'Kreis';

  @override
  String get partDiamond => 'Raute';

  @override
  String get partCell => 'Zelle';

  @override
  String get partBattery => 'Batterie';

  @override
  String get partAc => 'Wechselstromquelle';

  @override
  String get partSwitchOpen => 'Offener Schalter';

  @override
  String get partSwitchClosed => 'Geschlossener Schalter';

  @override
  String get partResistor => 'Widerstand';

  @override
  String get partResistorZigzag => 'Widerstand (Zickzack)';

  @override
  String get partVariableResistor => 'Regelbarer Widerstand';

  @override
  String get partThermistor => 'Thermistor';

  @override
  String get partLdr => 'Fotowiderstand';

  @override
  String get partLamp => 'Lampe';

  @override
  String get partDiode => 'Diode';

  @override
  String get partLed => 'LED';

  @override
  String get partCapacitor => 'Kondensator';

  @override
  String get partInductor => 'Spule';

  @override
  String get partFuse => 'Sicherung';

  @override
  String get partMotor => 'Motor';

  @override
  String get partAmmeter => 'Amperemeter';

  @override
  String get partVoltmeter => 'Voltmeter';

  @override
  String get partGround => 'Erdung';

  @override
  String get partJunction => 'Knotenpunkt';

  @override
  String get partAnd => 'UND';

  @override
  String get partOr => 'ODER';

  @override
  String get partNot => 'NICHT';

  @override
  String get partNand => 'NAND';

  @override
  String get partNor => 'NOR';

  @override
  String get partXor => 'XOR';

  @override
  String get partXnor => 'XNOR';

  @override
  String get partConvexLens => 'Sammellinse';

  @override
  String get partConcaveLens => 'Zerstreuungslinse';

  @override
  String get partConcaveMirror => 'Hohlspiegel';

  @override
  String get partConvexMirror => 'Wölbspiegel';

  @override
  String get partPlaneMirror => 'Ebener Spiegel';

  @override
  String get partMale => 'Männlich';

  @override
  String get partMaleCarrier => 'Männlich, Überträger';

  @override
  String get partMaleHas => 'Männlich, betroffen';

  @override
  String get partFemale => 'Weiblich';

  @override
  String get partFemaleCarrier => 'Weiblich, Überträgerin';

  @override
  String get partFemaleHas => 'Weiblich, betroffen';

  @override
  String get partPointIn => 'Eingeschlossen';

  @override
  String get partPointOut => 'Nicht eingeschlossen';

  @override
  String get partCommit => 'Commit';

  @override
  String get partMerge => 'Merge';

  @override
  String get partStateStart => 'Start';

  @override
  String get partStateEnd => 'Ende';

  @override
  String get partPerson => 'Person';

  @override
  String get partComputer => 'Desktop-PC';

  @override
  String get partLaptop => 'Laptop';

  @override
  String get partPhone => 'Telefon';

  @override
  String get partPrinter => 'Drucker';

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
  String get flowTurn => 'Drehen';

  @override
  String get flowMoveAll => 'Ganzes Diagramm verschieben';

  @override
  String get logicTable => 'Wahrheitstabelle';

  @override
  String get chartAxisUp => 'Vertikale Achse';

  @override
  String get chartAxisAcross => 'Horizontale Achse';

  @override
  String get serverRecoverUse => 'Wiederherstellungscode verwenden';

  @override
  String get serverRecoverBody =>
      'Komm wieder auf einen Server, wenn keines deiner Geräte mehr hineinkommt. Openote meldet dieses Gerät an und der Server gibt dir einen neuen Wiederherstellungscode. Der alte funktioniert dann nicht mehr.';

  @override
  String get serverRecoverGo => 'Wieder hineinkommen';

  @override
  String get serverRecoveryNewBody =>
      'Dieser neue Wiederherstellungscode ersetzt den alten. Der alte funktioniert nicht mehr. Bewahre ihn sicher und nicht auf diesem Gerät auf.';

  @override
  String get serverErrRecoveryCode =>
      'Dieser Wiederherstellungscode stimmt nicht. Prüfe jedes Zeichen.';

  @override
  String get serverNotFinished => 'Nicht fertig';

  @override
  String get serverContinue => 'Fortsetzen';

  @override
  String get serverNotFinishedRemove => 'Entfernen';

  @override
  String get serverNotFinishedRemoveTitle =>
      'Diesen Server aus der Liste entfernen?';

  @override
  String get serverNotFinishedRemoveBody =>
      'Was in deinem Hosting-Konto schon angelegt wurde, bleibt dort. Openote vergisst nur, dass es diesen begonnen hat.';

  @override
  String get serverNotFinishedLost =>
      'Diese Einrichtung lässt sich von diesem Gerät aus nicht fortsetzen. Ihre Codes wurden nicht gespeichert. Verwende den Wiederherstellungscode aus der gespeicherten Datei. Kam die Einrichtung nie so weit, ist der Server leer. Was schon in deinem Hosting-Konto erstellt wurde, bleibt dort.';

  @override
  String get markingTitle => 'Bewerten';

  @override
  String get markingFull => 'Voll';

  @override
  String get markingHalf => 'Halb';

  @override
  String get markingNone => 'Keine';

  @override
  String get markingTotal => 'Gesamt';

  @override
  String get markingSend => 'Senden';

  @override
  String get markingSent => 'Gesendet';

  @override
  String get markingDraft => 'Entwurf';

  @override
  String get markingQuestion => 'Frage';

  @override
  String get markingOutOf => 'von';

  @override
  String get markingMarks => 'Punkte';

  @override
  String get markingWorth => 'Punktzahl';

  @override
  String get markingWorthRemove => 'Punktzahl entfernen';

  @override
  String get markingSendAll => 'Alle senden';

  @override
  String get markingBack => 'Deine Punkte und Rückmeldungen sind da';

  @override
  String get markingNotSent => 'Noch nicht gesendet';

  @override
  String get markingShow => 'Anzeigen';

  @override
  String get feedbackTitle => 'Rückmeldung';

  @override
  String get feedbackEmpty => 'Noch keine Rückmeldung auf dieser Seite.';

  @override
  String get feedbackNote => 'Notiz';

  @override
  String get feedbackAdd => 'Hinzufügen';

  @override
  String get feedbackWords => 'Wörter';

  @override
  String get feedbackInstead => 'Stattdessen';

  @override
  String get feedbackUse => 'Übernehmen';

  @override
  String get feedbackUsed => 'Übernommen';

  @override
  String get feedbackOpen => 'Offen';

  @override
  String get feedbackResubmit => 'Erneut einreichen';

  @override
  String get decisionPending => 'Ausstehend';

  @override
  String get decisionApproved => 'Genehmigt';

  @override
  String get decisionChanges => 'Änderungen nötig';

  @override
  String get decisionRejected => 'Abgelehnt';

  @override
  String get handoutShownAsHandedIn =>
      'So angezeigt, wie abgegeben. Hier nicht änderbar.';

  @override
  String get markingNext => 'Weiter';

  @override
  String get markingOf => 'von';

  @override
  String get feedbackDone => 'Erledigt';

  @override
  String get markingWaiting => 'Wartet auf Senden';

  @override
  String get viewerMissingTitle =>
      'Die Browser-Ansicht konnte nicht geladen werden';

  @override
  String get viewerMissingBody =>
      'Ohne sie lassen sich Freigabe-Links nicht im Browser öffnen. Du kannst sie später unter Server hinzufügen. Ohne fortfahren?';

  @override
  String get viewerMissingGoOn => 'Ohne fortfahren';

  @override
  String get cfSignOut => 'Abmelden';

  @override
  String get cfErrNoBrowser =>
      'Openote konnte auf diesem Gerät keinen Browser öffnen. Richte Server auf einem Computer ein und aktualisiere sie dort.';

  @override
  String get serverErrBroken =>
      'Der Server hatte ein Problem und hat nicht richtig geantwortet. Versuche es später noch einmal.';

  @override
  String serverErrDetails(String said) {
    return 'Details: $said';
  }

  @override
  String get serverUpdatesCheckFailed =>
      'Der Server konnte nicht nach einer neueren Version suchen. Versuche es später noch einmal.';

  @override
  String get shareWebNoViewer =>
      'Dieser Server hat noch keine Browser-Ansicht, daher öffnen sich diese Links nur in Openote.';

  @override
  String viewerOpenTitle(String what) {
    return '„$what“ öffnen';
  }

  @override
  String get viewerOpen => 'Öffnen';

  @override
  String shareWatching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen haben es im Browser geöffnet',
      one: '1 Person hat es im Browser geöffnet',
    );
    return '$_temp0';
  }

  @override
  String get shareNoLink => 'Noch kein Link';

  @override
  String get shareMakeLink => 'Link erstellen';

  @override
  String get shareAnyoneWithLink => 'Alle mit dem Link können';

  @override
  String get shareMoreOptions => 'Mehr Optionen';

  @override
  String get shareFewerOptions => 'Weniger Optionen';

  @override
  String get shareReadOut => 'Code zum Vorlesen';

  @override
  String get shareAddPeople => 'Personen nach Name oder E-Mail hinzufügen';

  @override
  String get shareFindNone =>
      'Niemand auf diesem Server passt. Mit dem Link können sie beitreten.';

  @override
  String get shareAdd => 'Hinzufügen';

  @override
  String shareAddedToast(String name) {
    return '$name hinzugefügt';
  }

  @override
  String get serverNewShared => 'Neu';

  @override
  String serverSharedBy(String name) {
    return 'Geteilt von $name';
  }

  @override
  String get shareFindOld =>
      'Dieser Server braucht ein Update, bevor er Personen finden kann. Aktualisiere ihn unter Server.';

  @override
  String get shareAddAs => 'Hinzufügen als';

  @override
  String get arrowManyToMany => 'Viele zu viele';

  @override
  String get arrowExactlyOne => 'Genau eins';

  @override
  String get arrowZeroOrOne => 'Null oder eins';

  @override
  String get arrowOneOrMany => 'Eins oder viele';

  @override
  String get arrowZeroOrMany => 'Null oder viele';

  @override
  String get arrowStart => 'Anfang';

  @override
  String get arrowEnd => 'Ende';

  @override
  String get arrowSwap => 'Enden tauschen';

  @override
  String get arrowInheritance => 'Vererbung';

  @override
  String get arrowRealisation => 'Realisierung';

  @override
  String get arrowAssociation => 'Assoziation';

  @override
  String get arrowDirected => 'Gerichtete Assoziation';

  @override
  String get arrowDependency => 'Abhängigkeit';

  @override
  String get arrowAggregation => 'Aggregation';

  @override
  String get arrowComposition => 'Komposition';

  @override
  String get arrowCall => 'Aufruf';

  @override
  String get arrowSignal => 'Signal';

  @override
  String get arrowReply => 'Antwort';

  @override
  String get arrowLost => 'Verlorene Nachricht';

  @override
  String get arrowMessage => 'Nachricht';

  @override
  String get arrowDot => 'Punkt';

  @override
  String get partPointOn => 'Geht immer weiter';

  @override
  String get numberLineStep => 'Schritt';

  @override
  String get layoutStartWith => 'Beginnen mit';

  @override
  String get layoutBlank => 'Leer';

  @override
  String get layoutBlankLine => 'Ein leerer Abschnitt';

  @override
  String get layoutClass => 'Klasse';

  @override
  String get layoutProject => 'Projekt';

  @override
  String get layoutSecLessons => 'Lektionen';

  @override
  String get layoutSecHomework => 'Hausaufgaben';

  @override
  String get layoutSecRevision => 'Wiederholung';

  @override
  String get layoutSecNotes => 'Notizen';

  @override
  String get layoutSecTasks => 'Aufgaben';

  @override
  String get layoutSecDecisions => 'Entscheidungen';

  @override
  String get layoutClassTeamLine =>
      'Jedes Mitglied hat seinen eigenen Bereich „Meine Arbeit“';

  @override
  String get layoutProjectTeamLine => 'Alle arbeiten gemeinsam';

  @override
  String get layoutBlankTeamLine => 'Wie auf diesem Server üblich';

  @override
  String get classFoundTitle => 'Klassennotizbuch';

  @override
  String get classFoundParts =>
      'Gefunden: Inhaltsbibliothek · Zusammenarbeitsbereich · nur Lehrkräfte';

  @override
  String classFoundStudents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schülerordner',
      one: '1 Schülerordner',
      zero: 'Keine Schülerordner',
    );
    return '$_temp0';
  }

  @override
  String get classFoundNote =>
      'Es kommt als ein Notizbuch. Schülerordner bleiben Gruppen.';

  @override
  String get teamLeadsOnly => 'Nur Leitung';

  @override
  String get sendClassTitle => 'An ein Team senden';

  @override
  String get sendClassTeam => 'Team';

  @override
  String get sendClassNotJoined => 'Noch nicht beigetreten';

  @override
  String get sendClassSend => 'Senden';

  @override
  String get sendClassWorking => 'Wird gesendet';

  @override
  String get sendClassDone => 'Gesendet';

  @override
  String get sendClassStopped => 'Gestoppt. Zum Fortfahren erneut senden.';

  @override
  String get sendClassNote =>
      'Nur die Person selbst und die Leitung sehen ihre Arbeit.';

  @override
  String get layoutSaveTitle => 'Als Vorlage speichern';

  @override
  String get layoutForEveryone => 'Für alle';

  @override
  String get layoutNameHint => 'Name der Vorlage';

  @override
  String get layoutSaveButton => 'Speichern';

  @override
  String get rayMeasures => 'Maße';

  @override
  String get rayReal => 'Reell';

  @override
  String get rayVirtual => 'Virtuell';

  @override
  String get panelMove => 'Verschieben';

  @override
  String get panelEdgeLeft => 'Links';

  @override
  String get panelEdgeRight => 'Rechts';

  @override
  String get panelEdgeBottom => 'Unten';

  @override
  String get viewerZoomIn => 'Vergrößern';

  @override
  String get viewerZoomOut => 'Verkleinern';

  @override
  String get viewerPrevious => 'Vorherige';

  @override
  String get partGateIn => 'Eingang';

  @override
  String get partGateOut => 'Ausgang';

  @override
  String get nbNameLabel => 'Name';

  @override
  String get importNotebookTitle => 'Notizbuch importieren';

  @override
  String get importWhere => 'Wo ist es jetzt?';

  @override
  String get importFromApp => 'Aus einer anderen App';

  @override
  String get importFromOpenote => 'Aus Openote';

  @override
  String get importOneNoteLine =>
      'Link einfügen, exportierte Datei verwenden oder anmelden.';

  @override
  String get importMarkdownLine =>
      'Notizen, die du als .md-Dateien speicherst.';

  @override
  String get importFolderLine =>
      'Ein Notizbuchordner auf diesem Gerät oder in deiner Cloud.';

  @override
  String get importCopyLine =>
      'Eine Openote-Datei, die dir jemand geschickt hat.';

  @override
  String get importBackupLine =>
      'Ein Notizbuch aus einer Sicherung zurückholen.';

  @override
  String get importGitLine =>
      'Ein in git gespeichertes Notizbuch herunterladen.';

  @override
  String get oneNoteLinkIntro =>
      'Füge den Link zu einem OneNote-Notizbuch ein. Niemand muss sich anmelden.';

  @override
  String get oneNoteLinkLabel => 'OneNote-Link';

  @override
  String get oneNoteStepsTitle => 'Den Link in OneNote holen';

  @override
  String get oneNoteStepShare => 'Öffne das Notizbuch und wähle Teilen.';

  @override
  String get oneNoteStepAnyone => 'Wähle „Jeder mit dem Link kann anzeigen“.';

  @override
  String get oneNoteStepCopy => 'Kopiere den Link und füge ihn hier ein.';

  @override
  String get oneNoteImportThis => 'Dieses Notizbuch importieren';

  @override
  String get oneNoteOtherWays => 'Andere Wege';

  @override
  String get oneNoteImportingTitle => 'Import aus OneNote';

  @override
  String get linkNothingAdded =>
      'Es wurde nichts zu deinen Notizbüchern hinzugefügt.';

  @override
  String linkPercent(int percent) {
    return '$percent %';
  }

  @override
  String get shareEndsNever => 'Endet nie';

  @override
  String shareEndsMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Endet in $count Minuten',
      one: 'Endet in 1 Minute',
    );
    return '$_temp0';
  }

  @override
  String shareEndsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Endet in $count Stunden',
      one: 'Endet in 1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String shareEndsOn(String when) {
    return 'Endet $when';
  }

  @override
  String get shareEnded => 'Beendet';

  @override
  String get shareEndsNeverItem => 'Nie';

  @override
  String get shareEnds30m => '30 Minuten';

  @override
  String get shareEnds6h => '6 Stunden';

  @override
  String get shareEnds1d => '1 Tag';

  @override
  String get shareEnds1w => '1 Woche';

  @override
  String get shareEnds1mo => '1 Monat';

  @override
  String get shareEndsPick => 'Datum wählen';

  @override
  String get shareNoPasscode => 'Kein Passcode';

  @override
  String get sharePasscodeOn => 'Passcode an';

  @override
  String get sharePasscodeTitle => 'Passcode';

  @override
  String get sharePasscodeHint =>
      'Wer den Link und den Passcode hat, kommt ohne Nachfrage hinein.';

  @override
  String get sharePasscodeNew => 'Neuer Passcode';

  @override
  String get sharePasscodeNewTip =>
      'Der alte Passcode gilt nicht mehr, und die Browser, die ihn benutzt haben, auch nicht.';

  @override
  String get sharePasscodeCopied => 'Passcode kopiert';

  @override
  String sharePasscodeLine(String code) {
    return 'Passcode: $code';
  }

  @override
  String get passcodeLabel => 'Passcode';

  @override
  String get passcodeWrong => 'Dieser Passcode stimmt nicht.';

  @override
  String get passcodeLocked =>
      'Zu viele Versuche. Versuche es in einer Stunde erneut.';

  @override
  String get viewerEnded =>
      'Dieser Link ist abgelaufen. Bitte die Eigentümerin oder den Eigentümer um einen neuen.';

  @override
  String get nbdPartPictures => 'Bilder und Dateien';

  @override
  String get nbdPartPicturesTip =>
      'Bilder, PDFs und andere Dateien, die Sie hinzugefügt haben';

  @override
  String get nbdPartDrawings => 'Zeichnungen';

  @override
  String get nbdPartDrawingsTip => 'Jede Speicherung Ihrer Stiftzeichnungen';

  @override
  String get nbdPartGit => 'Git-Verlauf';

  @override
  String get nbdPartGitTip => 'Ein Git-Ordner im Notizbuchordner';

  @override
  String get nbdLargestFiles => 'Größte Dateien';

  @override
  String get lfTitle => 'Größte Dateien';

  @override
  String get lfAll => 'Alle';

  @override
  String get lfDrawings => 'Zeichnungen';

  @override
  String get lfPictures => 'Bilder';

  @override
  String get lfFiles => 'Dateien';

  @override
  String lfTotal(String size) {
    return '$size in Dateien';
  }

  @override
  String get lfEmpty => 'Nichts vorhanden.';

  @override
  String get lfBin => 'Im Papierkorb';

  @override
  String lfBinPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten',
      one: '1 Seite',
    );
    return '$_temp0';
  }

  @override
  String get lfEarlier => 'Frühere Speicherungen von Zeichnungen';

  @override
  String get lfEarlierNote =>
      'Keine Seite zeigt diese mehr. Sie bleiben für frühere Versionen und die Synchronisierung erhalten.';

  @override
  String get lfUnused => 'Auf keiner Seite';

  @override
  String get lfUnusedNote =>
      'Keine Seite zeigt diese. Dateien unter 14 Tagen bleiben erhalten, falls eine Seite noch ankommt.';

  @override
  String lfSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Speicherungen',
      one: '1 Speicherung',
    );
    return '$_temp0';
  }

  @override
  String lfDrawingSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Speicherungen von Zeichnungen',
      one: '1 Speicherung von Zeichnungen',
    );
    return '$_temp0';
  }

  @override
  String lfPictureCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bilder',
      one: '1 Bild',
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
      other: '$count Dateien',
      one: '1 Datei',
    );
    return '$_temp0';
  }

  @override
  String get lfDelete => 'Löschen';

  @override
  String get lfShowFiles => 'Dateien anzeigen';

  @override
  String get lfHideFiles => 'Dateien ausblenden';

  @override
  String get lfOnePdf => 'PDF';

  @override
  String get lfOnePicture => 'Bild';

  @override
  String get lfOneFile => 'Datei';

  @override
  String get lfDeleteTitle => 'Diese Datei löschen?';

  @override
  String lfDeleteWhat(String size) {
    return 'Damit werden $size endgültig gelöscht.';
  }

  @override
  String lfDeleteFromPages(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Es wird von den $count Seiten entfernt, die es zeigen ($names).',
      one: 'Es wird von der Seite entfernt, die es zeigt ($names).',
    );
    return '$_temp0';
  }

  @override
  String get lfDeleteHistory =>
      'Frühere Versionen dieser Seiten können es nicht mehr zeigen.';

  @override
  String get lfDeleteShared =>
      'Dieses Notizbuch ist geteilt, daher wird es für alle gelöscht, die es teilen.';

  @override
  String get lfDeleteServer =>
      'Der Server zählt sie sofort nicht mehr und löscht seine Kopie innerhalb von 30 Tagen.';

  @override
  String get lfDeleteNoUndo => 'Das kann nicht rückgängig gemacht werden.';

  @override
  String get lfDeleteRefused =>
      'Nicht gelöscht. Text auf einer Seite nennt diese Datei, deshalb bleibt sie.';

  @override
  String get lfEarlierTitle => 'Frühere Speicherungen löschen?';

  @override
  String lfEarlierBody(String size) {
    return 'Damit werden $size früherer Speicherungen von Zeichnungen gelöscht, die keine Seite zeigt. Ihre Zeichnungen bleiben unverändert. Speicherungen der letzten 14 Tage bleiben erhalten. Frühere Versionen einer Seite können ihre älteren Zeichnungen nicht mehr zeigen.';
  }

  @override
  String get lfEarlierNone =>
      'Noch keine frühere Speicherung ist alt genug zum Löschen.';

  @override
  String get lfDeleteNothing => 'Es wurde nichts gelöscht.';

  @override
  String lfDeleted(String size) {
    return 'Gelöscht. $size auf diesem Gerät frei.';
  }

  @override
  String lfDeletedStuck(String size) {
    return 'Gelöscht. $size frei, aber ein anderes Programm verwendet einige Dateien, sie bleiben vorerst.';
  }

  @override
  String get lfGoTo => 'Hingehen';

  @override
  String get lfOneDrawing => 'Zeichnung';

  @override
  String get lfEarlierThis => 'Frühere Speicherungen dieser Seite';

  @override
  String get lfOpenBin => 'Papierkorb öffnen';

  @override
  String lfEarlierPageBody(String size) {
    return 'Damit werden $size früherer Speicherungen dieser Seite endgültig gelöscht. Die Zeichnung auf der Seite bleibt, wie sie ist.';
  }

  @override
  String nbdFreeUpGain(String size) {
    return 'Dabei sollten etwa $size frei werden.';
  }

  @override
  String get serversAddButton => 'Server hinzufügen';

  @override
  String get serversMakeOwn => 'Eigenen einrichten';

  @override
  String get serversMakeOwnHint => 'Einen neuen Server einrichten';

  @override
  String get serversJoinHint => 'Jemand hat dir einen geschickt';

  @override
  String get serversRecover => 'Server wiederherstellen';

  @override
  String get serversRecoverHint =>
      'Wieder hineinkommen oder eine Einrichtung beenden';

  @override
  String get serversRecoverCodeTitle => 'Ein Wiederherstellungscode';

  @override
  String get serversRecoverCodeHint =>
      'Komm wieder hinein, wenn keines deiner Geräte es kann';

  @override
  String get serversRecoverWaitingTitle =>
      'Ein Server wartet auf seine Einrichtung';

  @override
  String get serversRecoverWaitingHint =>
      'Du hast seine Adresse und einen Einrichtungscode. Damit beendest du die Einrichtung oder stellst ein Archiv wieder her.';

  @override
  String get serverSignInHeading => 'So melden sich Leute an';

  @override
  String get serverSafetyHeading => 'Sicherheit';

  @override
  String get serversMore => 'Mehr';

  @override
  String get serverPageOverview => 'Übersicht';

  @override
  String get serverOverviewUpdateReady => 'Update bereit';

  @override
  String serverOverviewNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sachen brauchen dich',
      one: '1 Sache braucht dich',
    );
    return '$_temp0';
  }

  @override
  String get serverOverviewAllWell => 'Alles in Ordnung';

  @override
  String get serverOverviewWell => 'In Ordnung';

  @override
  String get serverPeopleSearchHint => 'Nach Name oder E-Mail suchen';

  @override
  String get serverPeopleNone => 'Niemand passt.';

  @override
  String get serverPeopleAllRoles => 'Alle';

  @override
  String get serverErrNotAllowed =>
      'Dieses Konto darf das auf diesem Server nicht.';

  @override
  String get serverErrLimit =>
      'Du hast das Maximum erreicht, das dieser Server einer Person erlaubt. Frag einen Admin.';

  @override
  String get serverErrSignedOut =>
      'Openote konnte sich nicht beim Server anmelden. Schließe dieses Fenster und öffne es erneut.';

  @override
  String get serverErrPaused =>
      'Dein Zugang zu diesem Server ist pausiert. Frag einen Admin.';

  @override
  String get serverErrDeviceOut =>
      'Dieses Gerät wurde vom Server abgemeldet. Tritt erneut bei, um ihn zu nutzen.';

  @override
  String get serverErrUpdating =>
      'Der Server wird gerade aktualisiert. Versuche es in einer Minute erneut.';

  @override
  String get serverErrTooBig => 'Das ist mehr, als dieser Server erlaubt.';

  @override
  String get serverRunsOn => 'Läuft auf';

  @override
  String get serverWebTitle => 'Im Browser verwalten';

  @override
  String serverWebHint(String address) {
    return 'Anmelden unter $address';
  }

  @override
  String get serverWebOpenTip => 'Öffnet deinen Browser, schon angemeldet';

  @override
  String get serverWebSignedIn => 'Angemeldete Browser';

  @override
  String get serverWebThis => 'Dieser Browser';

  @override
  String get panelTitle => 'Diesen Server verwalten';

  @override
  String get panelCode => 'Code aus „Gerät hinzufügen“';

  @override
  String get panelCodeWrong =>
      'Dieser Code funktioniert nicht. Erstelle einen neuen in Openote.';

  @override
  String get panelLinkUsed =>
      'Dieser Link wurde schon benutzt oder ist zu alt. Drücke in Openote noch einmal auf „Öffnen“.';

  @override
  String get panelOff =>
      'Das Verwalten im Browser ist aus. Ein Admin kann es in Openote einschalten.';

  @override
  String get panelNotAdmin => 'Du kannst diesen Server nicht verwalten.';

  @override
  String get panelEnded => 'Du bist abgemeldet.';

  @override
  String get serverErrAppOnly => 'Das geht nur in der Openote-App.';

  @override
  String get serverActInBrowser => 'Im Browser';

  @override
  String serverActWebIn(String who) {
    return '$who hat sich angemeldet, um den Server zu verwalten';
  }

  @override
  String serverActWebOut(String who) {
    return '$who hat sich abgemeldet';
  }

  @override
  String get serverRoles => 'Rollen';

  @override
  String get roleNew => 'Neue Rolle';

  @override
  String get roleManager => 'Verwaltung';

  @override
  String get roleGuest => 'Gast';

  @override
  String get roleCan => 'Darf';

  @override
  String get roleOpens => 'Öffnet';

  @override
  String get roleAddCollection => 'Sammlung hinzufügen';

  @override
  String get roleNoCollections =>
      'Sammlungen werden unter Notizbücher erstellt.';

  @override
  String get roleOwnNote =>
      'Ein eigenes Notizbuch öffnet sich erst, wenn die Person zustimmt.';

  @override
  String get roleEverything => 'Darf alles';

  @override
  String get roleNewGet => 'Rolle für neue Personen';

  @override
  String get roleAnyoneElse => 'Alle anderen';

  @override
  String get roleAddAddress => 'E-Mail-Endung hinzufügen';

  @override
  String get roleAfterAt => 'Was nach dem @ steht';

  @override
  String get roleAddressNote =>
      'Eine E-Mail-Adresse zählt, wenn jemand zum ersten Mal per Anmeldung beitritt.';

  @override
  String get roleCopy => 'Rolle kopieren';

  @override
  String get roleDelete => 'Rolle löschen';

  @override
  String get roleNameHint => 'Name der Rolle';

  @override
  String get roleMakeNotebooks => 'Notizbücher erstellen';

  @override
  String get roleShareNotebooks => 'Notizbücher teilen';

  @override
  String get roleMakeTeams => 'Teams erstellen';

  @override
  String get roleRunTeams => 'Alle Teams leiten';

  @override
  String get roleRunTeamsTip =>
      'Teams umbenennen und Mitglieder wählen. Ihre Notizbücher bleiben geschlossen';

  @override
  String get roleArrange => 'Sammlungen ordnen';

  @override
  String get roleLayouts => 'Vorlagen für alle erstellen';

  @override
  String get roleSeePeople => 'Alle nach Namen finden';

  @override
  String get roleLetIn => 'Personen in Teams lassen';

  @override
  String get roleManagePeople => 'Personen betreuen';

  @override
  String get roleManagePeopleTip =>
      'E-Mail-Adressen sehen und Personen sperren. Codes erstellen, die als diese Person anmelden und ihre Notizbücher öffnen';

  @override
  String get roleActivity => 'Aktivität sehen';

  @override
  String get roleMemberPages => 'Auf Seiten von Mitgliedern schreiben';

  @override
  String get roleErrTaken => 'Eine andere Rolle heißt schon so.';

  @override
  String get roleErrInUse =>
      'Neue Personen bekommen diese Rolle. Wähle erst eine andere für sie.';

  @override
  String get roleErrAddress =>
      'Das ist keine E-Mail-Endung. Schreibe sie wie school.edu.';

  @override
  String get roleErrOutranked =>
      'Diese Person darf hier mehr als du. Das muss ein Admin machen.';

  @override
  String get roleErrOpens =>
      'Eine Rolle öffnet diese Sammlung. Nur ein Admin kann etwas hineinlegen.';

  @override
  String get serverApprovalRoles => 'Rollen ändern';

  @override
  String get shareAddPeopleRoles => 'Personen oder Rollen hinzufügen';

  @override
  String get shareRoleTag => 'Rolle';

  @override
  String get shareByCollection => 'Über die Sammlung';

  @override
  String rolePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen',
      one: '1 Person',
      zero: 'Niemand',
    );
    return '$_temp0';
  }

  @override
  String roleDeleteTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get roleDeleteBody =>
      'Alle bleiben auf diesem Server. Was nur diese Rolle geöffnet hat, schließt sich für sie.';

  @override
  String roleFrom(String role) {
    return 'Durch $role';
  }

  @override
  String serverActRoles(String who) {
    return '$who hat die Rollen geändert';
  }

  @override
  String serverActAgree(String who) {
    return '$who hat geändert, welche Rollen das eigene Notizbuch öffnen';
  }

  @override
  String get serverNoOneWaiting => 'Niemand wartet.';

  @override
  String get passkeysTitle => 'Passkeys';

  @override
  String get passkeyAdd => 'Passkey hinzufügen';

  @override
  String get passkeyAddTip => 'Meldet dich an und bestätigt große Änderungen';

  @override
  String get passkeyUse => 'Passkey verwenden';

  @override
  String get passkeyNeeded => 'Füge dafür unter „Konto“ einen Passkey hinzu.';

  @override
  String get passkeyNeedsCode =>
      'Melde dich mit einem neuen Code an, um einen Passkey hinzuzufügen.';

  @override
  String get passkeyNotUsed =>
      'Nichts wurde geändert. Versuche es noch einmal oder mach es in der Openote-App.';

  @override
  String get passkeySignInNot =>
      'Der Passkey wurde nicht verwendet. Versuche es noch einmal oder nimm einen Code.';

  @override
  String get passkeyPress => 'Damit bestätigst du, dass du es bist.';

  @override
  String get passkeyOffer =>
      'Große Änderungen brauchen einen Passkey. Er nutzt deinen Fingerabdruck, dein Gesicht oder deine PIN.';

  @override
  String get passkeyKnown => 'Dieses Gerät hat schon einen Passkey.';

  @override
  String get passkeysNotHere =>
      'Passkeys funktionieren hier nicht. Mach große Änderungen in der Openote-App.';

  @override
  String get passkeyUnknown => 'Dieser Passkey funktioniert hier nicht.';

  @override
  String serverActPasskeyAdd(String who) {
    return '$who hat einen Passkey hinzugefügt';
  }

  @override
  String serverActPasskeyRemove(String who) {
    return '$who hat einen Passkey entfernt';
  }

  @override
  String get serverApprovalSigninCustom =>
      'Die Anmeldung deiner Organisation ändern';

  @override
  String get serverApprovalSigninCustomOff =>
      'Die Anmeldung deiner Organisation ausschalten';

  @override
  String get serverApprovalSigninOrgs =>
      'Ändern, welche Organisationen per Anmeldung beitreten';

  @override
  String get serverActSomeone => 'Jemand';

  @override
  String serverActAbout(String about, String when) {
    return '$about · $when';
  }

  @override
  String serverActShare(String who) {
    return '$who hat ein Notizbuch geteilt';
  }

  @override
  String serverActShareChange(String who) {
    return '$who hat geändert, was jemand in einem Notizbuch darf';
  }

  @override
  String serverActShareRemove(String who) {
    return '$who hat jemandem ein Notizbuch entzogen';
  }

  @override
  String serverActShareStop(String who) {
    return '$who teilt ein Notizbuch nicht mehr';
  }

  @override
  String serverActAccess(String who) {
    return '$who hat geändert, wer ein Notizbuch öffnen kann';
  }

  @override
  String serverActDiscover(String who) {
    return '$who hat geändert, wer ein Notizbuch finden kann';
  }

  @override
  String serverActWebOn(String who) {
    return '$who hat erlaubt, dass ein Notizbuch im Browser geöffnet wird';
  }

  @override
  String serverActWebOff(String who) {
    return '$who hat verhindert, dass ein Notizbuch im Browser geöffnet wird';
  }

  @override
  String serverActLinkEnds(String who) {
    return '$who hat geändert, wann ein Link endet';
  }

  @override
  String serverActLinkPasscode(String who) {
    return '$who hat den Passcode eines Links geändert';
  }

  @override
  String get serverActLinkBlocked =>
      'Ein Link wurde nach zu vielen falschen Passcodes gesperrt';

  @override
  String get serverActLinkViewed =>
      'Der Link eines Notizbuchs wurde zum ersten Mal im Browser geöffnet';

  @override
  String serverActNotebookRename(String who) {
    return '$who hat ein Notizbuch umbenannt';
  }

  @override
  String serverActNotebookArchive(String who) {
    return '$who hat ein Notizbuch archiviert';
  }

  @override
  String serverActNotebookBack(String who) {
    return '$who hat ein Notizbuch zurückgeholt';
  }

  @override
  String serverActNotebookMove(String who) {
    return '$who hat ein Notizbuch in eine andere Sammlung verschoben';
  }

  @override
  String serverActTeamMove(String who) {
    return '$who hat ein Team in eine andere Sammlung verschoben';
  }

  @override
  String serverActTeamCreate(String who) {
    return '$who hat ein Team erstellt';
  }

  @override
  String serverActTeamChange(String who) {
    return '$who hat die Angaben eines Teams geändert';
  }

  @override
  String serverActTeamArchive(String who) {
    return '$who hat ein Team archiviert';
  }

  @override
  String serverActTeamBack(String who) {
    return '$who hat ein Team zurückgeholt';
  }

  @override
  String serverActTeamDelete(String who) {
    return '$who hat ein Team gelöscht';
  }

  @override
  String serverActTeamHandover(String who) {
    return '$who hat ein Team an jemand anderen übergeben';
  }

  @override
  String serverActTeamAdd(String who) {
    return '$who hat jemanden zu einem Team hinzugefügt';
  }

  @override
  String serverActTeamRole(String who) {
    return '$who hat jemandes Rolle in einem Team geändert';
  }

  @override
  String serverActTeamRemove(String who) {
    return '$who hat jemanden aus einem Team entfernt';
  }

  @override
  String serverActTeamLeave(String who) {
    return '$who hat ein Team verlassen';
  }

  @override
  String serverActCollectionCreate(String who) {
    return '$who hat eine Sammlung erstellt';
  }

  @override
  String serverActCollectionChange(String who) {
    return '$who hat eine Sammlung geändert';
  }

  @override
  String serverActCollectionDelete(String who) {
    return '$who hat eine Sammlung gelöscht';
  }

  @override
  String serverActRename(String who) {
    return '$who hat den eigenen Namen geändert';
  }

  @override
  String serverActJoinAsk(String who) {
    return '$who möchte beitreten';
  }

  @override
  String serverActJoinDecline(String who) {
    return '$who hat jemanden abgelehnt, der beitreten wollte';
  }

  @override
  String serverActCodePause(String who) {
    return '$who hat einen Code angehalten';
  }

  @override
  String serverActCodeResume(String who) {
    return '$who hat einen Code wieder eingeschaltet';
  }

  @override
  String serverActCodePerson(String who) {
    return '$who hat einen Anmeldecode für jemanden erstellt';
  }

  @override
  String serverActCodeDevice(String who) {
    return '$who hat einen Code für ein weiteres Gerät erstellt';
  }

  @override
  String serverActPropose(String who) {
    return '$who hat einen anderen Admin um Zustimmung zu einer Änderung gebeten';
  }

  @override
  String serverActWithdraw(String who) {
    return '$who hat eine Anfrage zurückgezogen';
  }

  @override
  String serverActRequestFailed(String who) {
    return '$who hat einer Anfrage zugestimmt, aber sie hat nicht geklappt';
  }

  @override
  String serverActSetup(String who) {
    return '$who hat den Server eingerichtet';
  }

  @override
  String get serverActRecovery => 'Der Wiederherstellungscode wurde benutzt';

  @override
  String get serverActFromArchive =>
      'Der Server wurde aus einem Archiv wiederhergestellt';

  @override
  String get serverActLogKept =>
      'Dieses Protokoll blieb beim Zurücksetzen des Servers erhalten';

  @override
  String get serverActLogNotKept =>
      'Ein Teil dieses Protokolls ging beim Zurücksetzen des Servers verloren';

  @override
  String serverActUpdateStart(String who) {
    return '$who hat ein Server-Update gestartet';
  }

  @override
  String serverActUpdateAuto(String who) {
    return '$who hat die automatischen Updates geändert';
  }

  @override
  String serverActUpdated(String version) {
    return 'Der Server wurde auf $version aktualisiert';
  }

  @override
  String get serverActUpdateFailed => 'Ein Server-Update hat nicht geklappt';

  @override
  String serverActRestoreFailed(String who) {
    return '$who wollte eine Sicherung wiederherstellen, aber es hat nicht geklappt';
  }

  @override
  String serverActSignedIn(String who) {
    return '$who hat sich angemeldet';
  }

  @override
  String serverActSignedInNew(String who) {
    return '$who ist per Anmeldung beigetreten';
  }

  @override
  String serverActSigninLink(String who) {
    return '$who hat eine Anmeldung hinzugefügt';
  }

  @override
  String serverActSigninUnlink(String who) {
    return '$who hat eine Anmeldung entfernt';
  }

  @override
  String serverActSigninCustom(String who) {
    return '$who hat die Anmeldung der Organisation geändert';
  }

  @override
  String serverActSigninCustomOff(String who) {
    return '$who hat die Anmeldung der Organisation ausgeschaltet';
  }

  @override
  String serverActSigninOrgs(String who) {
    return '$who hat geändert, welche Organisationen per Anmeldung beitreten';
  }

  @override
  String serverBackupFirst(String time) {
    return 'Die erste Sicherung läuft um $time.';
  }

  @override
  String get serverInviteHeading => 'Personen einladen';

  @override
  String serverOverviewPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Personen',
      one: 'Person',
    );
    return '$_temp0';
  }

  @override
  String serverErrBusyMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '1 Minute',
    );
    return 'Der Server begrenzt gerade Anfragen. Versuche es in $_temp0 erneut.';
  }

  @override
  String serverErrBusyHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours Stunden',
      one: '1 Stunde',
    );
    return 'Der Server begrenzt gerade Anfragen. Versuche es in $_temp0 erneut.';
  }

  @override
  String get serverSignInOrgsNone => 'Noch keine';

  @override
  String get serverSignInOrgsById => 'Per ID hinzufügen';

  @override
  String get serverSignInOrgsIdLabel => 'Verzeichnis-ID';

  @override
  String get serverSignInOrgsNameLabel => 'Name, wenn du magst';

  @override
  String get serverSignInOrgsRemove => 'Entfernen';

  @override
  String get serverSignInApp => 'Deine eigene Google- oder Microsoft-App';

  @override
  String get serverSignInAppOff => 'Nicht eingerichtet';

  @override
  String get serverSignInOrgsAddId => 'Hinzufügen';

  @override
  String serverTimeIn(String time, String place) {
    return '$time, $place-Zeit';
  }

  @override
  String get dkThrough => 'Erreichbar über';

  @override
  String get dkThroughCloudflareHint =>
      'Unter einer eigenen Webadresse bei Cloudflare';

  @override
  String get dkThroughTailscaleHint =>
      'Unter einer Adresse von Tailscale. Du brauchst ein Tailscale-Konto.';

  @override
  String get tsTitle => 'Verbinde dein Tailscale-Konto';

  @override
  String get tsBody =>
      'Melde dich im Browser bei Tailscale an. Nimm dein eigenes Konto und keines von der Arbeit oder einer Universität.';

  @override
  String get tsSignIn => 'Mit Tailscale anmelden';

  @override
  String get tsGetting => 'Server und Tailscale werden heruntergeladen';

  @override
  String get tsWaiting => 'Warten auf deinen Browser';

  @override
  String tsApproval(String device) {
    return 'Dieses Tailscale-Netzwerk genehmigt jedes neue Gerät. Genehmige dort $device. Dieser Bildschirm macht von selbst weiter.';
  }

  @override
  String get tsOpen => 'Tailscale öffnen';

  @override
  String tsSignedIn(String network) {
    return 'Angemeldet bei $network';
  }

  @override
  String get tsPublicTitle => 'Was öffentlich wird';

  @override
  String get tsPublicBody =>
      'Jeder kann diese Adresse öffnen, aber nur Eingeladene kommen hinein. Sonst ist nichts auf diesem Gerät erreichbar. Die Adresse erscheint auch in öffentlichen Listen sicherer Websites.';

  @override
  String get tsPlan =>
      'Dies nutzt Tailscale Funnel. Tailscale nennt es noch eine Beta und begrenzt die Geschwindigkeit. Der Personal-Tarif ist nur für nichtkommerzielle Nutzung.';

  @override
  String get tsMakePublic => 'Öffentlich machen';

  @override
  String get tsAllow =>
      'Erlaube Funnel auf der Seite in deinem Browser. Das kann nur ein Besitzer oder Admin des Netzwerks. Dieser Bildschirm macht von selbst weiter.';

  @override
  String get tsErrNoPage =>
      'Dieses Tailscale-Netzwerk erlaubt keine öffentlichen Adressen. Bitte den Admin, Funnel einzuschalten, oder nimm ein anderes Konto.';

  @override
  String get tsErrOpen =>
      'Tailscale konnte die Adresse nicht öffentlich machen. Sonst wurde nichts geöffnet.';

  @override
  String get tsWorkingNote =>
      'Eine neue Adresse braucht bis zu 10 Minuten, bis sie funktioniert.';

  @override
  String get tsEndsTitle => 'Erreichbar halten';

  @override
  String tsEndsBody(String device, String date) {
    return 'Tailscale meldet den Server am $date ab. Wähle im Menü neben $device „Disable key expiry“.';
  }
}
