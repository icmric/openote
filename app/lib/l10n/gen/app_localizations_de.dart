// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class LDe extends L {
  LDe([String locale = 'de']) : super(locale);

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
  String get barBlankOut => 'Auswahl ausblenden';

  @override
  String get barBlankOutNeedsSelection =>
      'Markiere zuerst die Wörter, die ausgeblendet werden sollen.';

  @override
  String get barBold => 'Fett  (Strg+B)';

  @override
  String get barBulletList => 'Aufzählung';

  @override
  String get barCheckbox => 'Kästchen';

  @override
  String get barClickIntoTextBox => 'Klicke in ein Textfeld';

  @override
  String get barDefinitionCard => 'Definitions-Karte';

  @override
  String get barDueDateChange => 'Fälligkeitsdatum ändern…';

  @override
  String get barDueDateClear => 'Fälligkeitsdatum entfernen';

  @override
  String get barDueDatePickerConfirm => 'Setzen';

  @override
  String get barDueDatePickerTitle => 'Fällig am';

  @override
  String get barDueDateSet => 'Fällig am…';

  @override
  String get barEquationBadge => 'Formel';

  @override
  String get barEraserSplit => 'Trennt Striche dort, wo du reibst';

  @override
  String get barEraserWhole => 'Entfernt jeden Strich, den du berührst';

  @override
  String get barEscWhenDone => 'Esc, wenn du fertig bist';

  @override
  String get barExport => 'Exportieren';

  @override
  String get barExportCanvas => 'Für Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => 'Nur die Zeichnung (.inkml)';

  @override
  String get barExportMarkdown => 'Markdown (.md)';

  @override
  String get barExportNotebook =>
      'Das ganze Notizbuch als Ordner und Dateien speichern…';

  @override
  String get barExportNotebookBusy => 'Notizbuch wird gespeichert…';

  @override
  String barExportPageProgress(int done, int total) {
    return 'Seite $done von $total…';
  }

  @override
  String get barExportPdf => 'PDF (.pdf)';

  @override
  String get barExportPdfPicture => 'PDF — Bild der Seite';

  @override
  String get barExportPrint => 'Drucken…';

  @override
  String get barExportTip => 'Seite exportieren…';

  @override
  String barExportedTo(String path) {
    return 'Exportiert nach $path';
  }

  @override
  String get barFindOnPage => 'Auf der Seite suchen';

  @override
  String get barFindOnPageTip => 'Auf der Seite suchen  (Strg+F)';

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
  String get barInkDefaultColour => 'Standardtinte — passt sich der Seite an';

  @override
  String get barInkHighlighterColourTitle => 'Markerfarbe';

  @override
  String get barInkMoreColours => 'Weitere Farben…';

  @override
  String get barInkPickColour => 'Farbe von der Seite aufnehmen';

  @override
  String get barInkPickingHint =>
      'Auf etwas auf der Seite klicken, um dessen Farbe zu übernehmen';

  @override
  String get barInlineCode => 'Code im Text';

  @override
  String get barItalic => 'Kursiv  (Strg+I)';

  @override
  String get barLassoHint =>
      'Ziehe eine Schlinge um die Handschrift — dann verschieben oder löschen';

  @override
  String get barMakeCardFromLine => 'Aus dieser Zeile eine Karteikarte machen';

  @override
  String get barNewCard => 'Neue Karteikarte';

  @override
  String get barNumberedList => 'Nummerierte Liste';

  @override
  String get barOpenStudyPanel => 'Lernbereich öffnen';

  @override
  String get barPageOverview => 'Seitenübersicht';

  @override
  String get barPenProximity =>
      'Den Stift an die Seite halten schaltet auf Tinte um.\nWählst du ein anderes Werkzeug, während der Stift in der Nähe\nist, bleibt es, bis der Stift weggeht und wiederkommt. Das\nhintere Ende des Stifts (oder seine Taste) radiert.';

  @override
  String barPenSize(String size) {
    return 'Stiftgröße $size';
  }

  @override
  String get barPenSizeExact => 'Genaue Größe…';

  @override
  String get barPlanner => 'Planer';

  @override
  String get barPlannerEmpty => 'Planer — alle deine Termine an einem Ort';

  @override
  String barPlannerOverdue(int count) {
    return 'Planer — $count für heute oder überfällig';
  }

  @override
  String barPlannerToday(int count) {
    return 'Planer — $count für heute';
  }

  @override
  String get barQuestionCard => 'Frage-Karte';

  @override
  String get barQuote => 'Zitat';

  @override
  String get barRedo => 'Wiederholen  (Strg+Y)';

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
    return 'Konnte nicht gespeichert werden: $reason';
  }

  @override
  String get barSettings => 'Einstellungen';

  @override
  String get barSettingsTip => 'Einstellungen…';

  @override
  String get barStrikethrough => 'Durchgestrichen';

  @override
  String get barStudy => 'Lernen';

  @override
  String barStudyDue(int due, int total, String countdown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Karten',
      one: '1 Karte',
    );
    return '$due von $_temp0 in diesem Abschnitt fällig$countdown';
  }

  @override
  String get barStudyEmpty =>
      'Lernen — markiere eine Zeile als Frage oder Definition, um eine Karte daraus zu machen';

  @override
  String barStudyExamCountdown(String when) {
    return ' · Prüfung $when';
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
  String get barTagLine => 'Diese Zeile markieren (Aufgabe, Wichtig, Frage…)';

  @override
  String barTagged(String tags) {
    return 'Markiert: $tags';
  }

  @override
  String get barTextColour => 'Textfarbe anwenden';

  @override
  String get barTextFont => 'Schriftart…';

  @override
  String get barTextSize => 'Schriftgröße (Punkt)';

  @override
  String get barTextSizeDisabled =>
      'Klicke in ein Textfeld, um seine Größe zu ändern';

  @override
  String get barToolEraser => 'Radierer  (E)';

  @override
  String get barToolHighlighter => 'Textmarker  (H)';

  @override
  String get barToolLasso => 'Handschrift mit dem Lasso auswählen';

  @override
  String get barToolPen => 'Stift  (P)';

  @override
  String get barToolSelect => 'Auswählen / verschieben  (V)';

  @override
  String get barToolText => 'Text  (T)';

  @override
  String get barUnderline => 'Unterstrichen  (Strg+U)';

  @override
  String get barUndo => 'Rückgängig  (Strg+Z)';

  @override
  String barUpdateTo(String version) {
    return 'Auf $version aktualisieren…';
  }

  @override
  String get canvasDeleteSelection => 'Löschen  (Entf)';

  @override
  String get canvasGroupSelection => 'Gruppieren  (Strg+G)';

  @override
  String get canvasUngroupSelection =>
      'Gruppierung aufheben  (Strg+Umschalt+G)';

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
  String get commonDelete => 'Löschen';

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
  String get commonOpenEllipsis => 'Öffnen…';

  @override
  String get commonSkip => 'Überspringen';

  @override
  String importBringingIn(String name, int done, int total) {
    return '„$name\" wird übertragen — $done von $total Seiten…';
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
      other:
          '$count Seiten importiert, aber $detail konnte nicht übernommen werden.',
      one: '1 Seite importiert, aber $detail konnte nicht übernommen werden.',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => 'Dieses Notizbuch enthielt keine Seiten.';

  @override
  String get importFailedGeneric =>
      'Dieses Notizbuch konnte nicht übertragen werden.';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten zu übertragen. Es geht los…',
      one: '1 Seite zu übertragen. Es geht los…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Abschnitte gefunden — Inhalt wird geprüft…',
      one: '1 Abschnitt gefunden — Inhalt wird geprüft…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => 'Dein Notizbuch wird durchgesehen…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Unterwegs ging etwas schief, aber die $count bereits übertragenen Seiten sind da. Openote holt den Rest später selbst nach.',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$detail Die $count bereits übertragenen Seiten sind da. Openote holt den Rest später selbst nach, oder du startest es jederzeit erneut.',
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
          'Angehalten — die $count bereits übertragenen Seiten bleiben. Du kannst jederzeit fortfahren.',
      one:
          'Angehalten — die 1 bereits übertragene Seite bleibt. Du kannst jederzeit fortfahren.',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => 'Wird angehalten…';

  @override
  String importThrottled(int seconds) {
    return 'Microsoft hat Openote gebeten, langsamer zu machen — weiter in ${seconds}s. Nichts bereits Übertragenes geht verloren.';
  }

  @override
  String get importThrottledSoon =>
      'Microsoft hat Openote gebeten, langsamer zu machen — gleich geht es weiter. Nichts bereits Übertragenes geht verloren.';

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
  String get insertEquationTip => 'Alt+=';

  @override
  String get insertFile => 'Datei';

  @override
  String get insertFlashcardItem => 'Karteikarte';

  @override
  String get insertGroupBringIn => 'Einfügen';

  @override
  String get insertGroupLinkUp => 'Verknüpfen';

  @override
  String get insertGroupWrite => 'Schreiben';

  @override
  String get insertLinkToPage => 'Mit einer Seite verknüpfen';

  @override
  String get insertPageLink => 'Seitenlink';

  @override
  String get insertPageWindow => 'Seitenfenster';

  @override
  String get insertPdfAsCard => 'Als Karte — öffnet ein Fenster';

  @override
  String insertPdfFailed(String reason) {
    return 'PDF-Import fehlgeschlagen: $reason';
  }

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Folien importiert',
      one: '1 Folie importiert',
    );
    return '$_temp0$where — nimm den Stift und schreib darauf. Der Folientext ist durchsuchbar.';
  }

  @override
  String get insertPdfOntoThisPage => ' auf diese Seite';

  @override
  String get insertPdfPerSlide => 'Eine Seite je Folie';

  @override
  String get insertPdfPrintout => 'Ausdruck auf dieser Seite';

  @override
  String get insertPdfSlides => 'PDF-Folien';

  @override
  String get insertPdfUnreadable => 'Dieses PDF konnte nicht gelesen werden.';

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
  String get insertTextBox => 'Textfeld';

  @override
  String get insertVideo => 'Video';

  @override
  String get insertVideoTip => 'Eine Vorlesungsaufnahme oder irgendein Weblink';

  @override
  String get linkEdit => 'Link bearbeiten…';

  @override
  String mathSemanticLabel(String latex) {
    return 'Formel: $latex';
  }

  @override
  String navAllCount(int total) {
    return 'Alle $total';
  }

  @override
  String get navBinEmpty => 'Nichts gelöscht.';

  @override
  String get navBinItems => 'Einträge';

  @override
  String get navBinNotebooks => 'Notizbücher';

  @override
  String navBinRetention(int days) {
    return 'Was hier liegt, wird nach $days Tagen endgültig gelöscht.';
  }

  @override
  String get navClose => 'Schließen';

  @override
  String get navCollapse => 'Navigator einklappen  (Strg+\\)';

  @override
  String get navColour => 'Farbe';

  @override
  String get navColourDefault => 'Standard';

  @override
  String get navComingUp => 'DEMNÄCHST';

  @override
  String get navDeleteForever => 'Für immer löschen';

  @override
  String navDeleteForeverBody(String title, String caveat) {
    return '„$title“ und alle Seiten darin werden für immer entfernt. Das lässt sich nicht rückgängig machen.$caveat';
  }

  @override
  String get navDeleteForeverTitle => 'Endgültig löschen?';

  @override
  String get navDeletePermanently => 'Endgültig löschen';

  @override
  String navDeletedGroup(String title) {
    return 'Gruppe „$title“ in den Papierkorb verschoben';
  }

  @override
  String navDeletedPage(String title) {
    return 'Seite „$title“ in den Papierkorb verschoben';
  }

  @override
  String navDeletedSection(String title) {
    return 'Abschnitt „$title“ in den Papierkorb verschoben';
  }

  @override
  String navDeletesInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Wird in $days Tagen gelöscht',
      one: 'Wird in 1 Tag gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get navDeletesSoon => 'Wird bald gelöscht';

  @override
  String navExamCountdown(String when, String countdown) {
    return 'Prüfung $when · $countdown…';
  }

  @override
  String get navExpand => 'Navigator ausklappen  (Strg+\\)';

  @override
  String get navSectionsHeader => 'Abschnitte';

  @override
  String get navNewSectionOrGroup => 'Neuer Abschnitt oder Gruppe';

  @override
  String get dropMoveAbove => 'Darüber einfügen';

  @override
  String get dropMoveBelow => 'Darunter einfügen';

  @override
  String get dropMakeSubpage => 'Als Unterseite einfügen';

  @override
  String get dropGroupTogether => 'Zusammen gruppieren';

  @override
  String get dropMoveIntoGroup => 'In die Gruppe verschieben';

  @override
  String get dropMoveToSection => 'In diesen Abschnitt verschieben';

  @override
  String get navBinEmptyAction => 'Leeren';

  @override
  String get navBinEmptyTitle => 'Papierkorb leeren?';

  @override
  String get navBinEmptyBody =>
      'Alles darin wird endgültig entfernt. Das lässt sich nicht rückgängig machen.';

  @override
  String get navBinEmptySharedNote =>
      'Notizbücher in einem geteilten Ordner werden nur von diesem Gerät entfernt.';

  @override
  String navBinDeleteOneBody(String title) {
    return '„$title“ wird endgültig entfernt. Das lässt sich nicht rückgängig machen.';
  }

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
  String get navBinWhenToday => 'heute';

  @override
  String get navBinWhenYesterday => 'gestern';

  @override
  String navBinWhenDaysAgo(int days) {
    return 'vor $days Tagen';
  }

  @override
  String get reviewTitle => 'Text prüfen';

  @override
  String reviewChip(int count) {
    return '$count zu prüfen';
  }

  @override
  String get reviewChipClear => 'Keine Schreibprobleme';

  @override
  String get reviewTooltip => 'Text prüfen (F7)';

  @override
  String get reviewChecking => 'Text wird geprüft …';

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
  String get reviewAllClear => 'Auf dieser Seite gibt es nichts zu prüfen.';

  @override
  String reviewFixedSpelling(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rechtschreibfehler korrigiert',
      one: '1 Rechtschreibfehler korrigiert',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedGrammar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Grammatikfehler korrigiert',
      one: '1 Grammatikfehler korrigiert',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedPunctuation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeichensetzungsfehler korrigiert',
      one: '1 Zeichensetzungsfehler korrigiert',
    );
    return '$_temp0';
  }

  @override
  String get navHideSections => 'Abschnittsliste ausblenden';

  @override
  String get navRecent => 'Zuletzt';

  @override
  String get navHomeEmpty =>
      'Hier ist noch nichts.\n\nKlicke mit der rechten Maustaste auf eine Seite und wähle Favorit, um sie anzuheften; Seiten, die du öffnest, erscheinen unter Zuletzt.';

  @override
  String get navRecentTip => 'Zuletzt geöffnete Seiten und Favoriten';

  @override
  String get navInPageContent => 'Im Seiteninhalt';

  @override
  String get navLinkCopied =>
      'Link kopiert — füge ihn in eine beliebige Seite ein';

  @override
  String navLockedCannotDelete(String title) {
    return '„$title“ ist gesperrt. Entferne den Code, bevor du sie löschst.';
  }

  @override
  String navLockedNotEncrypted(String title) {
    return '„$title“ ist gesperrt. Sie ist in Openote versteckt, nicht in der Datei verschlüsselt.';
  }

  @override
  String get navMenuAddFavourite => 'Zu den Favoriten';

  @override
  String get navMenuCopyLink => 'Link zur Seite kopieren';

  @override
  String get navMenuDelete => 'Löschen';

  @override
  String get navMenuDuplicate => 'Duplizieren';

  @override
  String get navMenuExportSectionPdf => 'Abschnitt als PDF exportieren…';

  @override
  String get navMenuLock => 'Mit einem Code sperren…';

  @override
  String get navMenuMakeSubpage => 'Zur Unterseite machen';

  @override
  String get navMenuMoveBackOut => 'Wieder herausholen';

  @override
  String get navMenuMoveDown => 'Nach unten';

  @override
  String get navMenuMoveToGroup => 'In eine Gruppe verschieben…';

  @override
  String get navMenuMoveUp => 'Nach oben';

  @override
  String get navMenuNewPage => 'Neue Seite';

  @override
  String get navMenuPrint => 'Drucken…';

  @override
  String get navMenuPrintSection => 'Abschnitt drucken…';

  @override
  String get navMenuRecentChanges => 'Letzte Änderungen…';

  @override
  String get navMenuRemoveExam => 'Prüfungsdatum entfernen';

  @override
  String get navMenuRemoveFavourite => 'Aus den Favoriten entfernen';

  @override
  String get navMenuRemovePasscode => 'Code entfernen…';

  @override
  String get navMenuRename => 'Umbenennen';

  @override
  String get navMenuSetExam => 'Prüfungsdatum setzen…';

  @override
  String get navMenuSharePdf => 'Als PDF teilen…';

  @override
  String get navMenuSortAZ => 'Seiten von A bis Z sortieren';

  @override
  String get navMenuSortEdited => 'Nach letzter Änderung sortieren';

  @override
  String get navMoveSectionTo => 'Abschnitt verschieben nach…';

  @override
  String navNewPageIn(String section) {
    return 'Neue Seite in $section';
  }

  @override
  String get navNewSection => 'Neuer Abschnitt';

  @override
  String get navNewSectionGroup => 'Neue Gruppe';

  @override
  String get navNoGroupTopLevel => '(Keine Gruppe — oberste Ebene)';

  @override
  String navNoMatches(String query) {
    return 'Keine Treffer für „$query“';
  }

  @override
  String get navNoPages => 'Noch keine Seiten';

  @override
  String get navNoSections =>
      'Noch keine Abschnitte.\nLege einen an, um loszulegen.';

  @override
  String get navNotebooksTip =>
      'Notizbücher — wechseln, umbenennen, duplizieren, importieren';

  @override
  String get navOpen => 'Öffnen';

  @override
  String navPasscodeRemoved(String title) {
    return 'Code von „$title“ entfernt.';
  }

  @override
  String get navRecycleBin => 'Papierkorb';

  @override
  String get navRestore => 'Wiederherstellen';

  @override
  String get navSave => 'Speichern';

  @override
  String navSavedTo(String path) {
    return 'Gespeichert unter $path';
  }

  @override
  String get navSearchHint => 'Suchen oder springen zu…';

  @override
  String get navSection => 'Abschnitt';

  @override
  String get navShowSections => 'Abschnittsliste einblenden';

  @override
  String get navUndo => 'Rückgängig';

  @override
  String get navUntitled => 'Ohne Titel';

  @override
  String nbCheckingPageProgress(int done, int total) {
    return 'Seite $done von $total wird geprüft…';
  }

  @override
  String get nbCheckingPages => 'Seiten werden geprüft…';

  @override
  String get nbConfirmBin =>
      'In den Papierkorb legen? Von hier aus kannst du es wiederherstellen.';

  @override
  String get nbConfirmBinShared =>
      'Dieses Notizbuch liegt in einem geteilten Ordner. Wenn du es von diesem Gerät entfernst, bleibt es im Ordner und auf deinen anderen Geräten — mit „Öffnen“ holst du es jederzeit zurück.';

  @override
  String get nbRemoveFromComputer => 'Von diesem Gerät entfernen';

  @override
  String get nbDeleteEverywhere => 'Überall löschen…';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return '„$title“ überall löschen?';
  }

  @override
  String get nbDeleteEverywhereBody =>
      'Das löscht es aus dem geteilten Ordner und damit von jedem Gerät, das ihn nutzt. Das lässt sich nicht rückgängig machen.';

  @override
  String get nbDeleteEverywhereConfirm => 'Überall löschen';

  @override
  String nbRemoveSharedTitle(String title) {
    return '„$title“ von diesem Gerät entfernen?';
  }

  @override
  String get nbRemoveSharedBody =>
      'Es bleibt im geteilten Ordner und auf deinen anderen Geräten. Mit „Öffnen“ holst du es jederzeit zurück.';

  @override
  String get nbCoreMissing =>
      'Der OneNote-Import braucht den Rust-Kern — baue onote_core.dll (siehe rust/onote_core/INTEGRATION.md).';

  @override
  String get nbCreate => 'Anlegen';

  @override
  String get nbDuplicate => 'Duplizieren';

  @override
  String nbDuplicateGroup(int copies, String title, int pages, String size) {
    return '$copies Kopien von „$title“ · je $pages Seiten · $size würden frei';
  }

  @override
  String get nbDuplicates =>
      'Mögliche Doppelte · gleicher Titel und gleiche Seitenzahl';

  @override
  String get nbDuplicatesHint =>
      'Behalte das größte — das kleinere kommt meist von einem abgebrochenen Import. Gelöschte Kopien landen im Papierkorb.';

  @override
  String get nbGetStarted => 'Loslegen';

  @override
  String get nbImport => 'Importieren';

  @override
  String get nbImportBusy => 'Es läuft schon ein Import — immer nur einer.';

  @override
  String get nbImportGit => 'Von einer git-Adresse';

  @override
  String get nbImportDriveFolder => 'Aus einem Drive-Ordner öffnen';

  @override
  String get nbImportInto => 'In ein neues Notizbuch importieren';

  @override
  String get nbImportMarkdown => 'Markdown-Ordner';

  @override
  String get nbImportOne => 'OneNote-Abschnitt (.one)';

  @override
  String get nbImportOnepkg => 'OneNote-Notizbuch (.onepkg)';

  @override
  String get nbImportStarted =>
      'Import läuft im Hintergrund — arbeite weiter; die Karte in der Ecke meldet sich, wenn er fertig ist.';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return '$what aus OneNote importiert.$strokeNote';
  }

  @override
  String nbImportedNamed(String name) {
    return '$name importiert';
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
  String nbImportedProgress(String done) {
    return '$done importiert';
  }

  @override
  String nbInBin(int days) {
    return 'Im Papierkorb · wird nach $days Tagen gelöscht';
  }

  @override
  String get nbMoveToBin => 'In den Papierkorb';

  @override
  String get nbNameHint => 'Name des Notizbuchs';

  @override
  String get nbNeedsNativeCore =>
      'Der OneNote-Import braucht den Rust-Kern — baue onote_core.dll und lege sie neben die App.';

  @override
  String get nbNew => 'Neu';

  @override
  String get nbNewTitle => 'Neues Notizbuch';

  @override
  String get nbNoMarkdown =>
      'In diesem Ordner wurden keine Markdown-Dateien gefunden.';

  @override
  String get nbNothingToRepair =>
      'Nichts zu reparieren — alle Seiten sind auf dem neuesten Stand.';

  @override
  String get nbOneFileEmpty =>
      'Aus dieser .one-Datei konnte nichts gelesen werden.';

  @override
  String get nbOnePkgFileType => 'OneNote-Notizbuchpaket';

  @override
  String nbOpenCount(int count) {
    return '$count geöffnet';
  }

  @override
  String get nbOpenThis => 'Dieses Notizbuch öffnen';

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
  String get nbRepair => 'Reparieren';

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
  String objectRowBackground(String kind) {
    return 'Hintergrund: $kind';
  }

  @override
  String get objectRowBackgroundBlank => 'leer';

  @override
  String get objectRowBackgroundDotted => 'gepunktet';

  @override
  String get objectRowBackgroundGrid => 'kariert';

  @override
  String get objectRowBackgroundRuled => 'liniert';

  @override
  String get objectRowCanvasMode =>
      'Leinwandmodus: grenzenlos — klicken für Seiten';

  @override
  String get objectRowCharacters => 'Zeichen';

  @override
  String get objectRowCharactersNoSpaces => 'Ohne Leerzeichen';

  @override
  String get objectRowLandscape => 'Querformat';

  @override
  String get objectRowLandscapeSuffix => ' quer';

  @override
  String objectRowMinutes(int n) {
    return '$n Min.';
  }

  @override
  String objectRowPageMode(String paper, String landscape) {
    return 'Seitenmodus: $paper$landscape — klicken für Leinwand';
  }

  @override
  String get objectRowPaperSize => 'Papierformat';

  @override
  String get objectRowReadingTime => 'Lesezeit';

  @override
  String get objectRowSnapOff => 'Am Raster ausrichten: AUS — frei platzieren';

  @override
  String get objectRowSnapOn =>
      'Am Raster ausrichten: EIN (beim Ziehen sichtbar)';

  @override
  String get objectRowWordCount =>
      'Wörter auf dieser Seite — klicken für Zeichen und Lesezeit';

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
  String get objectRowZoomFit => 'Auf den Inhalt zoomen';

  @override
  String get objectRowZoomIn => 'Vergrößern  (Strg+=)';

  @override
  String get objectRowZoomOut => 'Verkleinern  (Strg+-)';

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent %';
  }

  @override
  String get objectRowZoomReset =>
      'Zurück auf 100 % und an den Seitenanfang  (Strg+0)';

  @override
  String get onboardingCloudAction => 'Anmelden';

  @override
  String get onboardingCloudBody =>
      'Bei Microsoft anmelden und ein Notizbuch auswählen. Nichts vorher exportieren, und es funktioniert auf jedem Gerät.';

  @override
  String get onboardingCloudTitle => 'Notizen aus OneNote übernehmen';

  @override
  String get onboardingExportMacNote =>
      'Auf einem Mac, oder mit nur der Store-Fassung: exportiere Abschnitt für Abschnitt als .one, oder lass einen Windows-PC die .onepkg machen. Openote meldet sich nie bei deinem Microsoft-Konto an — es liest nur die Datei, die du ihm gibst.';

  @override
  String get onboardingExportSteps =>
      '1. Öffne OneNote für Windows (die Desktop-App — die Store- und die Web-Fassung können nicht exportieren).\n2. Lass das Notizbuch fertig synchronisieren, damit alles auf diesem Gerät liegt.\n3. Datei ▸ Exportieren ▸ Notizbuch ▸ OneNote-Paket (*.onepkg), dann Exportieren.\n4. Komm hierher zurück und wähle diese Datei.';

  @override
  String get onboardingExportTitle => 'Aus OneNote exportieren';

  @override
  String get onboardingFreshAction => 'Neu beginnen';

  @override
  String get onboardingFreshBody =>
      'Ein leeres Notizbuch, bereit zum Schreiben. Notizen kannst du später jederzeit übernehmen.';

  @override
  String get onboardingFreshTitle => 'Neues Notizbuch beginnen';

  @override
  String get onboardingImportDone => 'Dein Notizbuch ist fertig';

  @override
  String get onboardingImportRunning =>
      'Mach ruhig weiter — das läuft im Hintergrund, und die Karte in der Ecke meldet sich, wenn es fertig ist.';

  @override
  String onboardingImportingFile(String fileName) {
    return '$fileName wird importiert';
  }

  @override
  String get onboardingNoNativeCore =>
      'Der OneNote-Import braucht den nativen Kern, den diese Fassung nicht enthält.';

  @override
  String get onboardingOneNoteAction => 'Datei wählen…';

  @override
  String get onboardingOneNoteBody =>
      'Seiten, Formatierung, Bilder, Handschrift und Markierungen aus einer .onepkg. Läuft im Hintergrund — mach ruhig weiter.';

  @override
  String get onboardingOneNoteHideSteps => 'Schritte ausblenden';

  @override
  String get onboardingOneNoteHowTo => 'Wie exportiere ich?';

  @override
  String get onboardingOneNoteTitle => 'Notizen aus OneNote holen';

  @override
  String get onboardingOnePkgFileType => 'OneNote-Notizbuchpaket';

  @override
  String get onboardingOpenFailed =>
      'Openote konnte dieses Notizbuch nicht öffnen.';

  @override
  String onboardingReadFailed(String reason) {
    return 'Diese Datei konnte nicht gelesen werden: $reason';
  }

  @override
  String get onboardingStartWriting => 'Los schreiben';

  @override
  String get onboardingStep1Body =>
      'Klicke irgendwohin und schreib los — das Feld erscheint da, wo du geklickt hast, und erst wenn du tippst. Verschieben kannst du es an der Leiste oben, und Bilder ziehst du von überall hinein.';

  @override
  String get onboardingStep1Title => 'Die Seite ist eine Leinwand';

  @override
  String get onboardingStep2Body =>
      'Tippe 1/2 oder drücke Alt+=, und beim Schreiben entsteht echte Notation — in einem eigenen Feld oder mitten im Satz. Der Reiter Zeichnen nimmt Stift, Finger oder Maus.';

  @override
  String get onboardingStep2Title => 'Formeln und Zeichnungen, mitten im Text';

  @override
  String get onboardingStep3Body =>
      'Eine offene, lesbare Datei je Notizbuch — kein Konto, keine Abhängigkeit. Leg sie in einen Ordner, den deine Cloud ohnehin abgleicht, und alle Geräte bleiben beisammen.';

  @override
  String get onboardingStep3Title =>
      'Deine Notizen sind eine Datei, die dir gehört';

  @override
  String get onboardingSyncAction => 'Einrichten…';

  @override
  String get onboardingSyncBodyAlso =>
      'Nichts davon? Dann wähle den Ordner selbst.';

  @override
  String get onboardingSyncBodyFirst =>
      'Drive, OneDrive, iCloud, Dropbox, Syncthing, ein NAS — oder ein GitHub-Repository.';

  @override
  String get onboardingSyncTitle => 'Mit einem anderen Gerät abgleichen';

  @override
  String get oneNoteCloudContinue => 'Mit Microsoft fortfahren';

  @override
  String get oneNoteCloudEmpty =>
      'Für dieses Konto wurden keine Notizbücher gefunden.';

  @override
  String get oneNoteCloudIntro =>
      'Openote liest deine Notizbücher aus OneNote. Es kann sie nicht ändern.';

  @override
  String get oneNoteCloudLoading => 'Deine Notizbücher werden gesucht…';

  @override
  String get oneNoteCloudNoInk =>
      'Tabellen werden an die Seite angepasst statt in ihrer genauen Breite übernommen, und Textfarbe und Schriftart kommen nicht mit.';

  @override
  String get oneNoteCloudOther => 'Anderes Konto verwenden';

  @override
  String get oneNoteCloudSignIn => 'Bei Microsoft anmelden';

  @override
  String get oneNoteCloudSigningIn => 'Warten auf deinen Browser…';

  @override
  String get oneNoteCloudTitle => 'Ein Notizbuch aus OneNote übernehmen';

  @override
  String get oneNoteFileBody =>
      'Ohne Anmeldung, und die genaueste Kopie: Tabellen behalten ihre exakte Breite. Du brauchst OneNote unter Windows, um das Notizbuch zuerst zu exportieren.';

  @override
  String get oneNoteFileTitle => 'Eine exportierte Datei verwenden';

  @override
  String get oneNotePickTitle => 'Welches Notizbuch?';

  @override
  String get oneNoteSignInBody =>
      'Ein Notizbuch auswählen, und es kommt direkt herüber — nichts vorher exportieren. Funktioniert auf jedem Gerät.';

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
      'Aus — verbinde Claude oder andere KI-Assistenten.';

  @override
  String get settingsAiOn =>
      'Ein — KI auf diesem Gerät darf deine Notizen lesen.';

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
      'Gedrückt halten, um dieses Werkzeug kurz zu nutzen.';

  @override
  String get settingsPenTest => 'Stift- und Berührungstest';

  @override
  String get settingsPenTestHint => 'Was dein Stift und seine Tasten melden.';

  @override
  String get settingsShortcuts => 'Tastenkürzel';

  @override
  String get settingsShortcutsHint => 'Strg+/';

  @override
  String get settingsReportProblem => 'Problem melden oder Idee teilen';

  @override
  String get settingsReportProblemHint =>
      'Öffnet GitHub. Ein kostenloses GitHub-Konto ist nötig.';

  @override
  String get settingsSpellCheck => 'Rechtschreibprüfung';

  @override
  String get settingsTheme => 'Design';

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
      'Wechselt zwischen hellem und dunklem Design, wenn das Gerät es tut.';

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
  String get settingsThemeSystem => 'System';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsTouchDrawing => 'Mit dem Finger zeichnen';

  @override
  String get settingsTouchDrawingHint =>
      'Zwei Finger verschieben und zoomen immer.';

  @override
  String settingsUpToDate(String version) {
    return 'Alles aktuell ($version ist die neueste Version).';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => 'Einführung';

  @override
  String get settingsWelcomeTourHint =>
      'Drei Minuten darüber, wie die Leinwand funktioniert.';

  @override
  String get settingsWhatsNew => 'Neuerungen';

  @override
  String get settingsWriting => 'Schreiben und Zeichnen';

  @override
  String get shellAlreadyUpToDate => 'Schon auf dem neuesten Stand.';

  @override
  String get shellCheatSheet =>
      'V auswählen · T Text · P Stift · H markieren · E radieren · Strg+Z rückgängig · Strg+Rad zoomen';

  @override
  String get shellCloseEsc => 'Schließen (Esc)';

  @override
  String get shellCreateFirstPage => 'Leg deine erste Seite an';

  @override
  String get shellDemoNothingSaved => 'Demo — nichts wird gespeichert';

  @override
  String get shellEmptyBody =>
      'Alles, was du hier machst, bleibt auf deinem Gerät,\nin einem offenen Format, das dir gehört.';

  @override
  String get shellEmptyTitle => 'Eine offene Seite wartet';

  @override
  String get shellFindOnThisPage => 'Auf dieser Seite suchen…';

  @override
  String get shellHeadingsHint =>
      'Beginne eine Zeile mit #, um eine Überschrift zu machen — die Übersicht baut sich beim Schreiben von selbst auf.';

  @override
  String get shellLinkedFrom => 'Verlinkt von';

  @override
  String get shellLinksTo => 'Verweist auf';

  @override
  String get shellNextMatch => 'Nächster Treffer (Enter)';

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
  String get shellNothingReplaced => 'Nichts ersetzt';

  @override
  String shellPageLocked(String title) {
    return '„$title“ ist gesperrt';
  }

  @override
  String get shellPreviousMatch => 'Vorheriger Treffer (Umschalt+Enter)';

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen geholt',
      one: '1 Änderung geholt',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => 'Ersetzen';

  @override
  String get shellReplaceAll => 'Alle';

  @override
  String get shellReplaceWith => 'Ersetzen durch…';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fundstellen ersetzt',
      one: '1 Fundstelle ersetzt',
    );
    return '$_temp0';
  }

  @override
  String shellRustLinked(String build) {
    return 'Der Rust-Kern (onote-core) ist eingebunden und berechnet beim Speichern die Inhaltsprüfsumme dieser Seite.\n$build';
  }

  @override
  String get shellRustMissing =>
      'Läuft mit der reinen Dart-Engine. Baue die onote-core-Bibliothek, um den Rust-Kern einzubinden.';

  @override
  String get shellSavedLocally =>
      'Diese Seite ist in deiner lokalen .onote-Datei gespeichert.';

  @override
  String get shellSavedOnDevice => 'Auf diesem Gerät gespeichert';

  @override
  String get shellSaving => 'Wird gespeichert…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag  ($count)';
  }

  @override
  String get shellTagTheLine => 'Die Zeile markieren, in der du bist';

  @override
  String get shellTagsHint =>
      'Markierungen kennzeichnen eine Zeile — Aufgabe, Wichtig, Frage, Definition — damit du sie wiederfindest, daraus lernst oder ihr eine Frist gibst.';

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
  String get touchDrawAuto => 'Auto (Stift hat Vorrang)';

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
  String get updateSavedClosing =>
      'Deine Notizen sind gespeichert. Openote wird geschlossen, aktualisiert sich und öffnet sich wieder.';

  @override
  String get updateWillRestart =>
      'Deine Notizen werden zuerst gespeichert. Openote schließt sich während der Installation und öffnet sich dann von selbst wieder.';

  @override
  String get updateInstallYourself =>
      'Du musst sie selbst herunterladen und installieren.';

  @override
  String get updateNotNow => 'Jetzt nicht';

  @override
  String get updateNow => 'Jetzt aktualisieren';

  @override
  String get updateDownload => 'Herunterladen';

  @override
  String get settingsGrammarCheck => 'Grammatik prüfen';

  @override
  String get settingsAutoCorrect => 'Kleine Tippfehler automatisch korrigieren';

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
      'Grammatik, Tippfehlerkorrektur und Großschreibung funktionieren vorerst nur auf Englisch. In allen anderen Sprachen bleiben sie aus.';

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
  String get navOpening => 'Dieses Notizbuch wird geöffnet…';

  @override
  String get openFolderTitle => 'Notizbuch aus einem Ordner öffnen';

  @override
  String get openFolderBody =>
      'Wähle den Ordner, in dem deine Notizbücher liegen, zum Beispiel einen in Google Drive, OneDrive oder Dropbox. Openote sucht darin nach Notizbüchern.';

  @override
  String get openFolderChoose => 'Ordner wählen…';

  @override
  String get openFolderNone =>
      'Dort wurde kein Notizbuch gefunden. Wähle den Ordner, der deine Notizbücher enthält, oder den eigenen Ordner eines Notizbuchs (sein Name endet auf .onotebook).';

  @override
  String get openFolderLooking => 'Notizbücher werden gesucht…';

  @override
  String get openFolderAndroidHint =>
      'Wähle den Ordner mit deinen Notizbüchern. In Google Drive ist das meist der Ordner „Openote“. Tippe dann auf „Diesen Ordner verwenden“.';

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
  String get protectBetaHeadline =>
      'Beta: Damit wird die Seite in Openote versteckt, aber noch nicht verschlüsselt.';

  @override
  String get protectBetaBody =>
      'Vorerst kann jeder, der deine Notizbuchdatei hat, die Seite trotzdem lesen, und ein vergessener Code lässt sich nicht wiederherstellen. Echte Verschlüsselung ist geplant.';

  @override
  String get protectPasscode => 'Code';

  @override
  String get protectPasscodeAgain => 'Code wiederholen';

  @override
  String get protectAskAgain => 'Erneut abfragen …';

  @override
  String get protectLock => 'Sperren';

  @override
  String get protectEnterPasscode => 'Gib einen Code ein.';

  @override
  String get protectMismatch => 'Die beiden Eingaben stimmen nicht überein.';

  @override
  String get protectWrong => 'Das ist nicht der Code.';

  @override
  String get protectPolicyAlways => 'Bei jedem Öffnen';

  @override
  String get protectPolicyTenMinutes => 'Für 10 Minuten';

  @override
  String get protectPolicyOneHour => 'Für 1 Stunde';

  @override
  String get protectPolicySession => 'Bis Openote geschlossen wird';

  @override
  String get linkTitleNew => 'Link';

  @override
  String get linkTitleEdit => 'Link bearbeiten';

  @override
  String get linkTextToShow => 'Angezeigter Text';

  @override
  String get linkNothingSelected =>
      'Es war nichts ausgewählt, das zu einem Link werden könnte';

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
      'Das sieht nicht nach einer Adresse aus, die Openote öffnen kann. Versuch etwas wie https://example.com';

  @override
  String get linkNoCaret =>
      'Setz zuerst den Cursor dorthin, wo der Link hin soll.';

  @override
  String get linkOneLine =>
      'Ein Link muss in einer Zeile stehen. Wähle Wörter in einer einzigen Zeile aus.';

  @override
  String get linkOnObject =>
      'Ein Bild, eine Tabelle oder eine Karte kann keinen Link tragen. Setz ihn stattdessen auf Wörter.';

  @override
  String get linkOnMaths =>
      'Eine Gleichung kann keinen Link tragen – die Klammern gehören zur Mathematik.';

  @override
  String get linkBrackets =>
      'Der Text eines Links darf keine eckigen Klammern enthalten. Wähle etwas ohne sie aus.';

  @override
  String get linkNested =>
      'Dieser Text ist bereits formatiert oder verlinkt. Wähle einfache Wörter aus oder klick in den Link, um ihn zu bearbeiten.';

  @override
  String get alertsTitle => 'Erinnerungen vor Lehrveranstaltungen';

  @override
  String get alertsIntro =>
      'Openote kann sich melden, bevor etwas in deinem Stundenplan beginnt. Die Art eines Termins wird aus seinem Namen erkannt; wähle also die Arten, bei denen du wirklich unterbrochen werden möchtest.';

  @override
  String get alertsPreset => '10 Minuten vor Lehrveranstaltungen erinnern';

  @override
  String get alertsAllOff => 'Alle ausschalten';

  @override
  String get alertsWhileRunning =>
      'Erinnerungen erscheinen in Openote und erreichen dich daher nur, solange es läuft. Was du verpasst hast, findest du beim nächsten Öffnen in diesem Bereich.';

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
  String get eventKindOther => 'Alles andere';

  @override
  String get commonOk => 'OK';

  @override
  String get saveProblemNotAddedShort => 'Das wurde nicht hinzugefügt';

  @override
  String get saveProblemNotAdded =>
      'Openote konnte das Bild oder die Datei, die du gerade hinzugefügt hast, nicht speichern; es ist daher nicht in deinem Notizbuch.\n\nPrüfe, ob der Datenträger voll ist und ob der Ordner des Notizbuchs schreibgeschützt ist, und füge es dann erneut ein oder zieh es erneut hinein.';

  @override
  String get saveProblemNotOnDriveShort => 'Noch nicht in Drive';

  @override
  String get saveProblemNotOnDrive =>
      'Deine Änderungen sind auf diesem Telefon gespeichert. Sie konnten gerade nicht an den Drive-Ordner gesendet werden (keine Verbindung oder der Ordner ist nicht erreichbar) und werden gesendet, sobald er erreichbar ist.';

  @override
  String get saveProblemNotRecordedShort => 'Gespeichert, aber nicht erfasst';

  @override
  String get saveProblemNotRecorded =>
      'Openote hat deine Notizen auf diesem Gerät gespeichert, konnte die Änderung aber nicht in den Verlauf dieses Notizbuchs aufnehmen.\n\nAus dem Verlauf lesen deine anderen Geräte, deine Sicherungen und deine geteilten Ordner. Sie können daher zurückfallen, bis das wieder funktioniert. Nichts, was du geschrieben hast, ist verloren.\n\nPrüfe, ob der Datenträger voll ist, ob der Ordner des Notizbuchs schreibgeschützt ist und ob eine Cloud-App wie OneDrive oder Google Drive damit fertig ist. Openote versucht es bei jedem Speichern erneut.';

  @override
  String get saveProblemPageShort => 'Nicht gespeichert — noch im Speicher';

  @override
  String get saveProblemPage =>
      'Openote konnte diese Seite nicht auf deinem Gerät speichern.\n\nDeine Änderungen sind noch auf dem Bildschirm, und Openote versucht es erneut, wenn du das nächste Mal tippst oder das Fenster schließt. Beim ersten Schließen bleibt das Fenster offen, damit du das Problem beheben kannst; schließt du es erneut, beendet sich Openote ohne diese Änderungen.\n\nPrüfe, ob der Datenträger voll ist und ob das Notizbuch in einem anderen Programm geöffnet ist.';

  @override
  String get saveProblemPicturesShort => 'Einige Bilder fehlen möglicherweise';

  @override
  String saveProblemPictures(int count) {
    return 'Openote bewahrt von jedem Bild und jeder Zeichnung eine zweite Kopie im eigenen Ordner dieses Notizbuchs auf, damit deine anderen Geräte und deine Sicherungen sie ebenfalls anzeigen können.\n\nFür $count davon konnte Openote nirgends auf diesem Gerät intakte Daten finden — weder in dieser zweiten Kopie noch in der Arbeitsdatei des Notizbuchs. Bis sie wieder auftauchen (von einem anderen Gerät, aus einer Sicherung oder indem du das Bild erneut hinzufügst), bleiben sie überall leer, wo sie verwendet werden, auf diesem Gerät wie auf jedem anderen.\n\nPrüfe, ob der Datenträger voll ist und ob der Ordner schreibgeschützt ist, und schließ das Notizbuch und öffne es dann erneut. Openote versucht es bei jedem Öffnen erneut.';
  }

  @override
  String get saveProblemListLockedShort => 'Deine Notizbuchliste ist gesperrt';

  @override
  String get saveProblemNewerShort => 'Schreibgeschützt — von neuerem Openote';

  @override
  String get saveProblemNewer =>
      'Dieses Notizbuch enthält Änderungen, die mit einer neueren Version von Openote gemacht wurden, und diese Version kann sie nicht lesen.\n\nDeshalb zeigt Openote dir dieses Notizbuch, ohne es zu verändern. Alles darin ist sicher, und nichts, was du hier tust, kann es beschädigen — aber was du jetzt eingibst, wird nicht behalten.\n\nWenn du Openote auf die neueste Version aktualisierst, kannst du es wieder bearbeiten.';

  @override
  String get saveProblemListShort => 'Notizbuchliste nicht gespeichert';

  @override
  String get saveProblemList =>
      'Openote konnte deine Notizbuchliste und Einstellungen nicht speichern. Beim ersten Schließen bleibt das Fenster offen. Prüfe den Datenträger und versuch es erneut, oder schließ das Fenster noch einmal, um trotzdem zu beenden.';

  @override
  String get mcpTitle => 'KI-Zugriff';

  @override
  String get mcpIntro =>
      'Lass einen KI-Assistenten – etwa Claude – deine Notizen lesen und durchsuchen, dich abfragen und Karteikarten daraus erstellen. Das funktioniert nur, solange Openote geöffnet ist, nur auf diesem Gerät, und alles, was er hinzufügt, ist eine normale Änderung: Strg+Z macht sie rückgängig.';

  @override
  String get mcpPasscodeNote =>
      'Alles mit einem Code bleibt privat: Ein KI-Assistent kann es weder sehen noch ändern, auch nicht, während du es entsperrt hast. Ein Code sperrt Openote, nicht die Datei selbst. Ein KI-Werkzeug, das Dateien auf deinem Gerät öffnen kann, könnte sie also trotzdem lesen.';

  @override
  String mcpCouldNotStart(String error) {
    return 'Start fehlgeschlagen: $error';
  }

  @override
  String mcpReady(String lastUsed) {
    return 'Bereit. $lastUsed';
  }

  @override
  String get mcpNeverUsed =>
      'Seit dem Start von Openote hat noch kein KI-Assistent darauf zugegriffen.';

  @override
  String get mcpUsedJustNow =>
      'Zuletzt gerade eben von einem KI-Assistenten verwendet.';

  @override
  String mcpUsedMinutesAgo(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Zuletzt vor $minutes Minuten von einem KI-Assistenten verwendet.',
      one: 'Zuletzt vor 1 Minute von einem KI-Assistenten verwendet.',
    );
    return '$_temp0';
  }

  @override
  String mcpUsedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Zuletzt vor $hours Stunden von einem KI-Assistenten verwendet.',
      one: 'Zuletzt vor 1 Stunde von einem KI-Assistenten verwendet.',
    );
    return '$_temp0';
  }

  @override
  String get mcpUsedOverADay =>
      'Zuletzt vor mehr als einem Tag von einem KI-Assistenten verwendet.';

  @override
  String get mcpRestartHint =>
      'Ein KI-Assistent sucht beim Start nach Openote. War deiner schon geöffnet, starte ihn neu.';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name – eingerichtet';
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
      'Die ChatGPT-Website lässt sich nicht verbinden: Ihre Connectors laufen auf den Servern von OpenAI, die dein Gerät nicht sehen können. Die Schaltfläche oben ist für die Desktop-App, die ihre Einstellungen von diesem Gerät liest. Für die Gemini-App gilt dasselbe wie für die Website – für ihre CLI gibt es eine Schaltfläche.';

  @override
  String get mcpCopyAddress => 'Adresse kopieren';

  @override
  String get mcpCopyConfiguration => 'Konfiguration kopieren';

  @override
  String get mcpOtherTools => 'Andere KI-Werkzeuge (erweitert)';

  @override
  String get mcpOtherToolsBody =>
      'Openote spricht MCP, den Standard, über den KI-Werkzeuge sich mit Apps verbinden. Jedes MCP-fähige Werkzeug kann das nutzen – der enthaltene Schlüssel ist ein Passwort, füge ihn also nur in Werkzeuge ein, denen du vertraust.';

  @override
  String mcpListening(String port) {
    return 'Wartet auf Port $port, nur auf diesem Gerät.';
  }

  @override
  String get mcpNotListening => 'Wartet nicht.';

  @override
  String get mcpCopyConfig => 'Konfiguration kopieren';

  @override
  String get mcpCliIntro =>
      'Oder führ für Werkzeuge mit Befehlszeile einmalig aus:';

  @override
  String get mcpCopyCommand => 'Befehl kopieren';

  @override
  String get mcpCopied =>
      'Kopiert. Der enthaltene Schlüssel ist ein Passwort – füge ihn nur in deine eigenen Werkzeuge ein.';

  @override
  String get mcpChatGptUnreadable =>
      'Die Einstellungsdatei von ChatGPT konnte nicht gelesen werden, daher hat Openote sie nicht angerührt. Die Verbindungsdaten unter „Erweitert“ funktionieren weiterhin.';

  @override
  String get mcpChatGptUnparsable =>
      'Die Einstellungsdatei von ChatGPT enthält etwas, das Openote nicht versteht, daher wurde sie nicht angerührt. Kopiere die Konfiguration unter „Erweitert“ und füge sie von Hand hinzu.';

  @override
  String mcpSaveFailed(String error) {
    return 'Die Verbindung konnte nicht gespeichert werden: $error';
  }

  @override
  String get mcpChatGptSetUp =>
      'Eingerichtet. Starte die ChatGPT-Desktop-App neu, dann erscheint Openote unter ihren MCP-Servern. Die Website kann das nicht nutzen – nur eine App auf diesem Gerät kann Openote sehen.';

  @override
  String get mcpChatGptSavedOnly =>
      'Gespeichert. Openote erscheint, sobald die ChatGPT-Desktop-App oder die Codex-CLI auf diesem Gerät installiert ist.';

  @override
  String mcpClientUnreadable(String name) {
    return 'Die Einstellungsdatei von $name konnte nicht gelesen werden, daher hat Openote sie nicht angerührt. Die Verbindungsdaten unter „Erweitert“ funktionieren weiterhin in jedem MCP-fähigen Werkzeug.';
  }

  @override
  String mcpClientSetUp(String name) {
    return 'Eingerichtet. Wenn $name schon geöffnet ist, starte es neu – es sucht beim Start nach Openote. Frag es dann nach deinen Notizen, etwa: „Frag mich ab, was ich diese Woche geschrieben habe.“';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return 'Openote ist bereit, aber $name scheint auf diesem Gerät noch nicht installiert zu sein. Sobald es das ist, funktioniert die Verbindung von selbst.';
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
          '$count Karten exportiert – in Anki mit Datei ▸ Importieren einlesen',
      one: '1 Karte exportiert – in Anki mit Datei ▸ Importieren einlesen',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => 'Zeitplan dieses Stapels vergessen?';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page':
            'Jede Karte auf dieser Seite wird wieder neu. Deine Notizen bleiben unberührt.',
        'section':
            'Jede Karte in diesem Abschnitt wird wieder neu. Deine Notizen bleiben unberührt.',
        'other':
            'Jede Karte im ganzen Notizbuch wird wieder neu. Deine Notizen bleiben unberührt.',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => 'Vergessen';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten zurückgesetzt',
      one: '1 Karte zurückgesetzt',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => 'Beenden';

  @override
  String get studyDeckActions => 'Stapelaktionen';

  @override
  String get studyExportAnki => 'Nach Anki exportieren…';

  @override
  String get studySetExam => 'Prüfungstermin festlegen…';

  @override
  String get studyChangeExam => 'Prüfungstermin ändern…';

  @override
  String get studyRemoveExam => 'Prüfungstermin entfernen';

  @override
  String get studyForgetSchedule => 'Zeitplan vergessen…';

  @override
  String get studyDue => 'fällig';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten',
      one: '1 Karte',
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
  String studyReview(String count) {
    return '$count wiederholen';
  }

  @override
  String get studyAllCaughtUp => 'Alles erledigt.';

  @override
  String studyAllCaughtUpNext(String delay) {
    return 'Alles erledigt – nächste Karte in $delay.';
  }

  @override
  String studyPracticeAll(String count) {
    return 'Alle $count üben';
  }

  @override
  String get studyPracticeNote => 'Üben ändert deinen Zeitplan nicht.';

  @override
  String get studyThisSection => 'Diesen Abschnitt lernen';

  @override
  String studyExamWhen(String when) {
    return 'Prüfung $when';
  }

  @override
  String get studyKeepSchedule => 'Diese Karten behalten ihren Zeitplan.';

  @override
  String get studyExamGoodLuck => 'Jede Karte gesehen. Viel Erfolg!';

  @override
  String studyExamUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hast du noch nicht gesehen.',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return 'Alle $count gesehen – bleib bei den Wiederholungen dran.';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '$count zu lernen · $perDay pro Tag schaffen das bis dahin';
  }

  @override
  String get studyExamToday => 'Prüfung heute';

  @override
  String get studySeen => 'GESEHEN';

  @override
  String studyNOfM(String n, String total) {
    return '$n von $total';
  }

  @override
  String get studyAddExam => 'Prüfungstermin hinzufügen';

  @override
  String studyReviewedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count heute wiederholt',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingToday => 'Heute noch nichts wiederholt';

  @override
  String studyStreakAtRisk(String days) {
    return '$days-Tage-Serie – halte sie heute am Laufen';
  }

  @override
  String studyStreak(String days, String today) {
    return '$days-Tage-Serie · $today heute';
  }

  @override
  String studyActivityTip(String days) {
    return 'Wiederholungen der letzten $days Tage';
  }

  @override
  String get studyDeck => 'Stapel';

  @override
  String get studyNoCards => 'Hier gibt es noch keine Karten.';

  @override
  String get studyRecipeQuestion =>
      'Markiere eine Frage. Die eingerückte Zeile darunter ist die Antwort.';

  @override
  String get studyRecipeDefinition =>
      'Markiere eine Definition in der Form „Begriff — Bedeutung“.';

  @override
  String get studyRecipeCloze =>
      'Hebe einen Teil einer markierten Zeile hervor, um stattdessen diesen auszublenden.';

  @override
  String get studyCardsAreNotes =>
      'Karten sind eine Ansicht deiner Notizen: Wenn du die Notiz bearbeitest, änderst du die Karte – es gibt nichts Separates zu pflegen.';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten wiederholt',
      one: '1 Karte wiederholt',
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
    return 'Nächste Karte in $delay.';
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
  String get studyExamTodayDot => 'Prüfung heute.';

  @override
  String studyUntilExam(String countdown) {
    return '$countdown bis zur Prüfung.';
  }

  @override
  String studyUntilExamUnseen(String countdown, String count) {
    return '$countdown bis zur Prüfung · $count noch nicht gesehen.';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Diese $count nochmal wiederholen',
      one: 'Diese eine nochmal wiederholen',
    );
    return '$_temp0';
  }

  @override
  String studyKeepGoing(String count) {
    return 'Weiter – $count fällig';
  }

  @override
  String get studyPracticeBadge => 'ÜBEN';

  @override
  String get studyShowAnswer => 'Antwort zeigen';

  @override
  String get studyOpenNote => 'Notiz öffnen';

  @override
  String get studyAnswerHidden => 'Antwort verborgen';

  @override
  String get studyAnswer => 'ANTWORT';

  @override
  String get cardQuestion => 'FRAGE';

  @override
  String get cardAnswer => 'ANTWORT';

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
  String get studyFillBlank => 'LÜCKE FÜLLEN';

  @override
  String studyExamMenu(String when, String countdown) {
    return 'Prüfung $when · $countdown…';
  }

  @override
  String get examDateTitle => 'Prüfungstermin';

  @override
  String examTitleFor(String section) {
    return 'Prüfung – $section';
  }

  @override
  String examRemoved(String date) {
    return 'Prüfungstermin entfernt ($date). Deine Karten sind unverändert.';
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
  String get examNoTime => 'Keine bestimmte Uhrzeit';

  @override
  String get examTimeOptional =>
      'Countdown und Lernplan rechnen in ganzen Tagen, eine Uhrzeit ist also optional.';

  @override
  String get examShownOnDay =>
      'Wird am Tag angezeigt. Der Countdown rechnet weiter in ganzen Tagen.';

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
    return 'Stundenplan: $error. Die letzte Kopie wird angezeigt.';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Hinweise zu diesem Kalender',
      one: '1 Hinweis zu diesem Kalender',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => 'Alle zeigen';

  @override
  String get planNothingOnDay => 'An diesem Tag ist nichts.';

  @override
  String get planDoneReminder => 'Diese Erinnerung erledigt';

  @override
  String get planEmptyHeadline => 'Noch nichts mit Datum.';

  @override
  String get planEmptyBody =>
      'Alles mit einem Datum erscheint hier – Prüfungstermine, Aufgaben mit Frist, Erinnerungen und dein Stundenplan, wenn du einen abonnierst.';

  @override
  String get planSetExam => 'Prüfungstermin festlegen';

  @override
  String get planAddReminder => 'Erinnerung hinzufügen';

  @override
  String get planSubscribe => 'Stundenplan abonnieren';

  @override
  String get planAddDate => 'Datum hinzufügen';

  @override
  String get planAddDateMenu => 'Datum hinzufügen…';

  @override
  String get planMenuReminder => 'Erinnerung…';

  @override
  String get planMenuExam => 'Prüfungstermin…';

  @override
  String get planMenuTask => 'Fälligkeit auf dieser Seite…';

  @override
  String get planMenuSubscribe => 'Stundenplan abonnieren…';

  @override
  String get planSettings => 'Planer-Einstellungen';

  @override
  String get planChangeTimetable => 'Stundenplan ändern…';

  @override
  String get planAlerts => 'Erinnerungen vor Lehrveranstaltungen…';

  @override
  String get planRemoveTimetable => 'Stundenplan entfernen';

  @override
  String get planCalendarNotesMenu => 'Hinweise zu diesem Kalender…';

  @override
  String get planTimetable => 'Stundenplan';

  @override
  String planRefreshError(String name, String error) {
    return '$name – $error. Aktualisieren';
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
  String get planGoToNote => 'Zur Notiz';

  @override
  String get planMoveToday => 'Auf heute verschieben';

  @override
  String get planMoveTomorrow => 'Auf morgen verschieben';

  @override
  String get planMoveWeek => 'Eine Woche später';

  @override
  String get planPickDateMenu => 'Datum wählen…';

  @override
  String get planDeleteReminder => 'Erinnerung löschen';

  @override
  String get planClearDate => 'Datum entfernen';

  @override
  String get planReadOnly => 'Aus deinem Kalender – schreibgeschützt';

  @override
  String get planWhichSection => 'Welcher Abschnitt?';

  @override
  String get planTagFirst =>
      'Markiere zuerst eine Zeile auf dieser Seite – dann kann sie eine Fälligkeit bekommen.';

  @override
  String get planWhichLine => 'Welche Zeile bekommt die Fälligkeit?';

  @override
  String get planEmptyLine => '(leere Zeile)';

  @override
  String get planDueDate => 'Fälligkeit';

  @override
  String planReminderSet(String time, String when) {
    return 'Erinnerung für $time $when gesetzt. Openote meldet sich, wenn es geöffnet ist – und sagt dir, wenn nicht.';
  }

  @override
  String get planTimetableAdded =>
      'Stundenplan hinzugefügt. Er wird beim Öffnen von Openote aktualisiert.';

  @override
  String planCouldNotLoad(String error) {
    return 'Dieser Kalender konnte nicht geladen werden: $error';
  }

  @override
  String get planAboutCalendar => 'Über diesen Kalender';

  @override
  String get planAboutCalendarBody =>
      'Openote liest die üblichen Teile einer Kalenderdatei. Was es nicht – oder nicht genau – lesen konnte, wird hier aufgeführt statt stillschweigend weggelassen. Zeiten werden in der Zeitzone deines Geräts angezeigt.';

  @override
  String get planPickDate => 'Datum wählen';

  @override
  String get planSnooze => 'Schlummern';

  @override
  String get planSnooze10 => '10 Minuten';

  @override
  String get planSnoozeHour => 'Eine Stunde';

  @override
  String get planSnoozeEvening => 'Heute Abend (3 Stunden)';

  @override
  String get planSnoozeTomorrow => 'Morgen';

  @override
  String get planRemindMe => 'Erinnere mich';

  @override
  String get planReminderHint => 'Später den Beweis von 2.7 anschauen';

  @override
  String get planIn30 => 'In 30 Min.';

  @override
  String get planInHour => 'In einer Stunde';

  @override
  String get planThisEvening => 'Heute Abend';

  @override
  String get planTomorrowMorning => 'Morgen früh';

  @override
  String get planNudgeNote =>
      'Openote meldet sich, solange es geöffnet ist. War es zur Zeit geschlossen, wartet die Erinnerung beim nächsten Öffnen auf dich.';

  @override
  String get planSubscribeTitle => 'Kalender abonnieren';

  @override
  String get planSubscribeBody =>
      'Füge die Kalenderadresse aus deinem Uni-Stundenplan, Google Kalender, Outlook oder Apple Kalender ein. Sie endet meist auf .ics und ist das Einzige, was Openote je sieht – keine Anmeldung, kein Zugriff auf dein Konto.';

  @override
  String get planReadOnlyNote =>
      'Nur lesend, in eine Richtung: Openote zeigt deinen Stundenplan neben deinen Notizen und schreibt nie etwas zurück.';

  @override
  String get planSubscribeButton => 'Abonnieren';

  @override
  String get planNow => 'Jetzt';

  @override
  String get planNext => 'Gleich';

  @override
  String get planThen => 'Danach';

  @override
  String get planUntitledEvent => '(Termin ohne Titel)';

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
      'Code läuft auf deinem Gerät und ist nicht vollständig abgeschirmt. Führe nur Code aus, den du verstehst und dem du vertraust.';

  @override
  String get runWarningRun => 'Ausführen';

  @override
  String get runWarningDontRun => 'Nicht ausführen';

  @override
  String get runWarningDontShow => 'Nicht mehr anzeigen';

  @override
  String get studyGettingReady => 'Deine Karteikarten werden vorbereitet …';

  @override
  String get studyGettingReadyNote =>
      'Das passiert nur einmal pro Notizbuch und dauert nur einen Moment.';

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
    return 'Notizbuch nach $path verschoben. Öffne Openote auf deinem anderen Gerät und füge es aus demselben Ordner hinzu.';
  }

  @override
  String get syncMovedTitle => 'Verschoben – eine Sache bleibt zu tun';

  @override
  String syncMovedBody(String folder) {
    return 'Dein Notizbuch ist jetzt in $folder, und deine anderen Geräte können es aus demselben Ordner holen.';
  }

  @override
  String syncMovedCaveatNote(String folder) {
    return 'Openote kann diese Einstellung nicht für dich ändern – sie gehört zu $folder, nicht zu Openote. Ohne sie öffnen sich deine Notizen offline vielleicht nicht.';
  }

  @override
  String get syncOpenFolder => 'Ordner öffnen';

  @override
  String get syncGotIt => 'Verstanden';

  @override
  String syncCouldNotOpen(String path) {
    return '$path konnte nicht geöffnet werden';
  }

  @override
  String get syncPickerConfirm => 'Hier synchronisieren';

  @override
  String get syncPhonePickerFailed =>
      'Die Ordnerauswahl ließ sich auf diesem Telefon nicht öffnen.';

  @override
  String get syncStarting => 'Wird gestartet…';

  @override
  String get syncDriveDone =>
      'Fertig. Dieses Notizbuch ist in deinem Google Drive und hält sich selbst aktuell.';

  @override
  String get syncDriveKeepTitle =>
      'Dieses Notizbuch in Google Drive aufbewahren';

  @override
  String get syncDriveKeepBody =>
      'Wähle einen Ordner in deinem Google Drive und tippe auf „Diesen Ordner verwenden“. Openote legt darin einen Ordner für dieses Notizbuch an und hält ihn aktuell, damit du es auf deinen anderen Geräten öffnen kannst. Ohne Anmeldung.';

  @override
  String get syncWorking => 'Wird ausgeführt…';

  @override
  String get syncChooseDriveFolder => 'Drive-Ordner wählen';

  @override
  String get syncNotOnDriveYet => 'Noch nicht in Drive';

  @override
  String get syncInGoogleDrive => 'In Google Drive';

  @override
  String get syncDriveFailedBody =>
      'Deine Änderungen sind auf diesem Telefon sicher. Sie werden gesendet, sobald Drive erreichbar ist.';

  @override
  String get syncCheckingDrive => 'Drive wird geprüft…';

  @override
  String syncDriveAllIn(String when) {
    return 'Alles auf diesem Telefon ist in Drive. Geprüft $when.';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Geräte haben dieses Notizbuch im letzten Monat bearbeitet.',
      one: '1 Gerät hat dieses Notizbuch im letzten Monat bearbeitet.',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      'So öffnest du es auf einem anderen Gerät: Öffne dort die Notizbuchliste und wähle Öffnen. Openote findet es in deinem Google-Drive-Ordner.';

  @override
  String get syncCheckDriveNow => 'Drive jetzt prüfen';

  @override
  String get syncBackUpHere => 'Hierhin sichern';

  @override
  String get syncMirrorHere => 'Hierhin spiegeln';

  @override
  String get syncTitleSyncing => 'Wird synchronisiert';

  @override
  String get syncTitleSetUp => 'Dieses Notizbuch synchronisieren';

  @override
  String get syncIntro =>
      'Openote synchronisiert über einen Ordner, den deine Cloud ohnehin abgleicht – kein Konto, keine Anmeldung und kein Zugriff auf den Rest deines Speichers. Jedes Gerät schreibt nur seine eigene Datei, deshalb können deine Geräte nie eine widersprüchliche Kopie erzeugen.';

  @override
  String get syncMoveElsewhereHeading => 'An einen anderen Ort verschieben';

  @override
  String get syncNoCloudFolders =>
      'Keine Cloud-Ordner gefunden. Wenn du Drive, OneDrive, iCloud, Dropbox, Nextcloud oder Syncthing nutzt, installiere zuerst dessen Desktop-App – oder wähle unten einen beliebigen Ordner (ein Netzlaufwerk oder ein USB-Stick geht auch).';

  @override
  String get syncChooseFolder => 'Ordner wählen…';

  @override
  String get syncGitTitle => 'Mit Git synchronisieren';

  @override
  String get syncGitLocalOnly => 'An – nur dieses Gerät';

  @override
  String get syncCopiesTitle => 'Zusätzliche Kopien';

  @override
  String get syncCopiesNone => 'Keine';

  @override
  String syncCopiesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count eingerichtet',
      one: '1 eingerichtet',
    );
    return '$_temp0';
  }

  @override
  String get syncFilesTitle => 'Wo die Dateien liegen';

  @override
  String get syncFilesSubtitle => 'Größen, Pfade und Reste';

  @override
  String get syncAutoPull => 'Änderungen automatisch abholen';

  @override
  String get syncAutoPullHint =>
      'Achtet auf Änderungen anderer Geräte und übernimmt sie.';

  @override
  String get syncWatching => 'Dieses Notizbuch wird beobachtet.';

  @override
  String get syncNothingArrived => 'Bisher ist nichts angekommen.';

  @override
  String syncLastChangeSeen(String when) {
    return 'Letzte Änderung gesehen $when.';
  }

  @override
  String syncLastPull(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zuletzt abgeholt $when ($count Änderungen).',
      one: 'Zuletzt abgeholt $when (1 Änderung).',
    );
    return '$_temp0';
  }

  @override
  String syncNotWatching(String reason) {
    return 'Wird nicht beobachtet: $reason.';
  }

  @override
  String get syncWhyNotLogOff =>
      'das Änderungsprotokoll ist in dieser Version ausgeschaltet';

  @override
  String get syncWhyNotSwitchedOff =>
      'das automatische Abholen ist unten ausgeschaltet';

  @override
  String get syncWhyNotNoNotebook => 'kein Notizbuch ist geöffnet';

  @override
  String get syncWhyNotNoLog =>
      'dieses Notizbuch hat noch kein Änderungsprotokoll';

  @override
  String get syncWhyNotNoOps =>
      'dieses Notizbuch hat noch keinen Änderungsordner; er entsteht beim ersten Speichern';

  @override
  String get syncWhyNotUnwatchable =>
      'der Ordner konnte nicht beobachtet werden';

  @override
  String get syncOwnServer =>
      'Du betreibst einen eigenen Server? Richte Syncthing, Nextcloud oder einen rsync-Auftrag auf denselben Ordner – alles, was Dateien kopiert, funktioniert.';

  @override
  String get syncAddNotebook => 'Notizbuch hinzufügen…';

  @override
  String syncWorkingFileTitle(String folder) {
    return 'Dieses Notizbuch hat eine Arbeitsdatei in $folder';
  }

  @override
  String syncWorkingFileBody(String folder) {
    return 'Openote nutzt diese Datei, um das Notizbuch schnell zu öffnen. Sie enthält nicht die Notizen selbst und sollte auf diesem Gerät bleiben: Während $folder sie kopiert, schreibt Openote vielleicht gerade hinein, und das kann das Notizbuch beschädigen.\n\nDas Herausverschieben ändert nichts Sichtbares. Deine Notizen bleiben in $folder und werden weiter genau wie jetzt mit deinen anderen Geräten synchronisiert.';
  }

  @override
  String syncMoveWorkingFileOut(String folder) {
    return 'Arbeitsdatei aus $folder herausverschieben';
  }

  @override
  String get syncWorkingFileDetails =>
      'Der Container ist eine SQLite-Datenbank im WAL-Modus. Seine Begleitdateien -wal und -shm werden unabhängig von der Hauptdatei repliziert, daher kann ein Client, der sie nicht im Gleichschritt kopiert, eine zerrissene Datenbank erzeugen, die PRAGMA integrity_check trotzdem besteht (ADR-0006 §2). Beim Verschieben wird die Datei in deinen Arbeitsbereich kopiert, zuerst der WAL-Checkpoint gesetzt, SHA-256 beider Kopien verglichen und erst dann das Original samt Begleitdateien gelöscht. Der Ordner .onotebook bleibt unberührt.';

  @override
  String get syncWorkingFileMoved =>
      'Fertig – die Arbeitsdatei ist wieder auf diesem Gerät, und deine Notizen werden weiter synchronisiert.';

  @override
  String syncInYourFolder(String folder) {
    return 'In deinem $folder-Ordner';
  }

  @override
  String get syncNoOtherDevice =>
      'Noch kein anderes Gerät hat es abgeholt – installiere Openote dort und öffne es aus demselben Ordner.';

  @override
  String get syncMoveElsewhere => 'Woandershin verschieben';

  @override
  String get syncMirrorsIntro =>
      'Ein Spiegel hält eine aktuelle Kopie an einem anderen Ort; eine Sicherung behält die letzten zehn datierten Stände. Beide laufen nur in eine Richtung und werden nie zurückgelesen, daher kannst du sie gefahrlos auf eine zweite Cloud, ein NAS oder einen USB-Stick richten, ohne dass sich zwei Geräte um dieselbe Datei streiten.';

  @override
  String syncBackupKeeps(int count) {
    return 'Sicherung · behält $count';
  }

  @override
  String get syncMirror => 'Spiegel';

  @override
  String syncMirrorUnreachable(String reason) {
    return 'Beim letzten Versuch nicht erreichbar: $reason';
  }

  @override
  String get syncRemoveCopy => 'Entfernen';

  @override
  String get syncAddMirror => 'Spiegel hinzufügen…';

  @override
  String get syncAddBackup => 'Sicherung hinzufügen…';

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
    return '$bad von $total waren nicht erreichbar – siehe Liste oben.';
  }

  @override
  String get syncRunNow => 'Jetzt ausführen';

  @override
  String get syncUse => 'Verwenden';

  @override
  String get syncWhereLives => 'Wo dieses Notizbuch liegt';

  @override
  String get syncMeasuring => 'Wird gemessen…';

  @override
  String get syncRowNotes => 'Notizen';

  @override
  String get syncRowLog => 'Sync-Protokoll';

  @override
  String syncMediaIncluded(String size) {
    return 'davon $size Videos und Aufnahmen, die du hineinkopiert hast';
  }

  @override
  String syncStateSyncs(String folder) {
    return 'Das Sync-Protokoll liegt in deinem $folder-Ordner, daher erreicht dieses Notizbuch deine anderen Geräte.';
  }

  @override
  String syncStateHalf(String folder) {
    return 'Die Notizdatei liegt in deinem $folder-Ordner, das Sync-Protokoll aber nicht – sie wird also bei jedem Speichern neu hochgeladen, ohne wirklich zu synchronisieren. Nutze oben „Woandershin verschieben“, um beides an seinen Platz zu bringen.';
  }

  @override
  String syncStateGit(String remote) {
    return 'Die Notizen werden nach $remote übertragen. Die Arbeitsdatei bleibt absichtlich auf diesem Gerät – genau dass zwei Geräte sich eine teilen, verhindert das Sync-Protokoll.';
  }

  @override
  String get syncStateLocal =>
      'Beides liegt nur auf diesem Gerät. Wähle oben einen Ordner, um dieses Notizbuch zu synchronisieren.';

  @override
  String get syncCompacting => 'Wird verdichtet…';

  @override
  String get syncReclaimSpace => 'Speicher freigeben';

  @override
  String get syncCouldNotTidy => 'Aufräumen nicht möglich';

  @override
  String get syncNothingToReclaim => 'Nichts freizugeben';

  @override
  String syncReclaimed(String size) {
    return '$size freigegeben';
  }

  @override
  String get syncFindLeftovers => 'Reste suchen…';

  @override
  String get syncConvertingInk => 'Handschrift wird umgewandelt…';

  @override
  String syncShrinkInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Handschrift auf $count Seiten verkleinern',
      one: 'Handschrift auf 1 Seite verkleinern',
    );
    return '$_temp0';
  }

  @override
  String get syncCheckVideos => 'Nach nicht mehr genutzten Videos suchen…';

  @override
  String get syncStorageUndo => 'Zur alten Speicherweise zurückkehren…';

  @override
  String get syncStorageUpdate =>
      'Speicherweise dieses Notizbuchs aktualisieren…';

  @override
  String get syncStorageUpdated =>
      'Fertig. Dieses Notizbuch bewahrt seine Arbeitsdatei jetzt versteckt auf diesem Gerät auf, und deine Notizen liegen wie bisher im Ordner daneben.';

  @override
  String get syncStorageReverted =>
      'Fertig. Dieses Notizbuch wird wieder auf die alte Weise gespeichert.';

  @override
  String get syncUpdateTitle =>
      'Speicherweise dieses Notizbuchs aktualisieren?';

  @override
  String get syncUpdateBody =>
      'Openote bewahrt für jedes Notizbuch zwei Dinge auf: deine Notizen im eigenen Ordner des Notizbuchs und eine Arbeitsdatei, mit der es sie schnell öffnet.\n\nDies verstaut die Arbeitsdatei dort, wo sie hingehört – unsichtbar, nur auf diesem Gerät – und macht sie zu etwas, das Openote jederzeit aus deinen Notizen neu erstellen kann. Vorher wird geprüft, ob deine Notizen wirklich alles in diesem Notizbuch beschreiben; wenn nicht, wird ohne Änderung abgebrochen.\n\nGleich bleibt: jede Seite, jedes Bild, jede Zeichnung, Datei und Aufnahme, dein Papierkorb und das Teilen mit deinen anderen Geräten.\n\nDu verlierst: die automatischen Kopien jeder Seite, die Openote bisher alle zehn Minuten angelegt hat. Rückgängig, der Papierkorb und deine Sicherungen sind nicht betroffen.\n\nDu kannst das später in diesem Bereich zurücksetzen, außer diesen automatischen Kopien – die sind endgültig weg.';

  @override
  String get syncNotNow => 'Nicht jetzt';

  @override
  String get syncUpdateIt => 'Aktualisieren';

  @override
  String get syncUndoTitle => 'Zur alten Weise zurückkehren?';

  @override
  String get syncUndoBody =>
      'Damit kommt die Arbeitsdatei des Notizbuchs wieder dorthin, wo ein älteres Openote sie sucht, und erhält wieder ihre eigene Kopie jedes Bildes und jeder Zeichnung.\n\nDeine Notizen werden nicht verändert. Die automatischen Kopien jeder Seite, die das Update entfernt hat, kommen nicht zurück – sie wurden damals gelöscht, nicht jetzt.';

  @override
  String get syncPutBack => 'Zurücksetzen';

  @override
  String get syncCheckingPictures => 'Deine Bilder werden geprüft…';

  @override
  String get syncTidyPictures => 'Bilder nicht mehr doppelt aufbewahren…';

  @override
  String syncPicturesDone(String size, int count) {
    return 'Fertig. $size freigegeben, und alle $count Bilder und Zeichnungen sind sicher im eigenen Ordner dieses Notizbuchs.';
  }

  @override
  String get syncTidyTitle => 'Bilder nicht mehr doppelt aufbewahren?';

  @override
  String get syncTidyBody =>
      'Jedes Bild und jede Zeichnung in diesem Notizbuch ist derzeit zweimal gespeichert: einmal in der Notizdatei und einmal im Ordner des Notizbuchs daneben.\n\nOpenote entfernt die Kopie in der Notizdatei. Die Kopie im Ordner des Notizbuchs bleibt – auf sie verweisen deine Notizen, sie erreicht deine anderen Geräte, und sie wird von deinen Sicherungen kopiert.\n\nZuerst wird jedes Bild geprüft; ist auch nur eines nicht sicher in diesem Ordner, wird ohne Änderung abgebrochen. Falls du die zweite Kopie je zurück brauchst, kann Openote sie wieder anlegen.';

  @override
  String get syncRemoveExtraCopy => 'Zusätzliche Kopie entfernen';

  @override
  String get syncNotCreatedYet => 'noch nicht angelegt';

  @override
  String get syncThisComputer => 'dieses Gerät';

  @override
  String get syncOpenContainingFolder => 'Übergeordneten Ordner öffnen';

  @override
  String get syncLookingThroughNotes => 'Deine Notizen werden durchsucht…';

  @override
  String get syncVideosAllUsed =>
      'Jedes Video in diesem Notizbuch wird noch irgendwo verwendet. Nichts freizugeben.';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Videos, auf die nichts verweist',
      one: '1 Video, auf das nichts verweist',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      'Ein Video, das noch auf einer Seite, unter deinen gelöschten Elementen, in einer früheren Version einer Seite, in einer Vorlage oder auf einem deiner anderen Geräte verwendet wird, bleibt unangetastet. Ebenso Videos aus dem letzten Monat. Das Löschen kann nicht rückgängig gemacht werden.';

  @override
  String syncFreed(String size) {
    return '$size freigegeben';
  }

  @override
  String syncDeleteVideos(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Videos löschen ($size)',
      one: '1 Video löschen ($size)',
    );
    return '$_temp0';
  }

  @override
  String get syncLooking => 'Wird gesucht…';

  @override
  String get syncNoLeftovers =>
      'Keine übrig gebliebenen Notizbuchdateien gefunden.';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count übrig gebliebene Dateien, auf die nichts verweist',
      one: '1 übrig gebliebene Datei, auf die nichts verweist',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => 'geteilter Ordner';

  @override
  String get syncLeftoversCaveat =>
      'Dateien in einem geteilten Ordner bleiben unangetastet – sie könnten zu einem anderen Gerät gehören. Öffne den Ordner, um sie selbst zu prüfen.';

  @override
  String syncReclaimedToast(String size) {
    return '$size freigegeben';
  }

  @override
  String syncDeleteLeftovers(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count auf diesem Gerät löschen ($size)',
      one: '1 auf diesem Gerät löschen ($size)',
    );
    return '$_temp0';
  }

  @override
  String get syncGitPublicKey =>
      'Das ist die öffentliche Hälfte eines Schlüssels. Wähle die Datei mit demselben Namen, aber ohne „.pub“ am Ende.';

  @override
  String get syncGitMissing =>
      'Git ist auf diesem Gerät nicht installiert, deshalb ist dies hier nicht verfügbar. Es reicht, Git von git-scm.com zu installieren.';

  @override
  String get syncGitIntro =>
      'Hält dieses Notizbuch in einem Git-Repository und überträgt es, während du arbeitest. Deine Notizen kommen hinein; die Arbeitsdatei, die Openote auf diesem Gerät hält, nicht.';

  @override
  String get syncGitSwitch => 'Dieses Notizbuch mit Git synchronisieren';

  @override
  String get syncGitOrExisting => 'oder ein vorhandenes Repository verwenden';

  @override
  String get syncGitRemoteLabel => 'Remote-Adresse';

  @override
  String get syncGitRemoteHelper =>
      'Leer lassen, um nur auf diesem Gerät einen Verlauf zu führen';

  @override
  String get syncGitUsualKey =>
      'Der übliche Schlüssel dieses Geräts wird verwendet';

  @override
  String get syncGitOtherKey => 'Anderen Schlüssel verwenden…';

  @override
  String get syncGitChange => 'Ändern…';

  @override
  String get syncGitUsualKeyBack => 'Zum üblichen Schlüssel zurück';

  @override
  String get syncGitKeyNote =>
      'Nur nötig, wenn diese Notizen auf einem Server liegen, bei dem du dich als ein anderer Benutzer als für deine übrige Arbeit anmeldest.';

  @override
  String get syncGitSyncing => 'Wird synchronisiert…';

  @override
  String get syncGitSyncNow => 'Jetzt synchronisieren';

  @override
  String syncGitSignedIn(String login) {
    return 'Bei GitHub angemeldet als $login. Openote bewahrt das Token im Passwortspeicher dieses Geräts auf und sendet es nur an GitHub – es wird nie in eine einfache Datei, das Notizbuch oder sein Repository geschrieben.';
  }

  @override
  String get syncGitNoPassword =>
      'Openote fragt nie nach deinem Passwort: Es nutzt das Git, das schon auf diesem Gerät ist, mit der Anmeldung, die du dafür eingerichtet hast. Braucht eine Übertragung Zugangsdaten, die du nicht eingerichtet hast, steht das hier, statt dass es so aussieht, als würde es funktionieren.';

  @override
  String get syncGhTitle => 'Dieses Notizbuch auf GitHub stellen';

  @override
  String get syncGhIntro =>
      'Openote kann das Repository für dich anlegen und hineinübertragen. Dafür braucht es zuerst ein Token von GitHub – eine Seite, einmalig.';

  @override
  String syncGhNoBrowser(String url) {
    return 'Openote konnte deinen Browser nicht öffnen. Gehe zu $url und erstelle dort ein Token.';
  }

  @override
  String get syncGhConnect => 'GitHub verbinden';

  @override
  String get syncGhPasteSteps =>
      'Scrolle auf der gerade geöffneten Seite nach unten und drücke „Generate token“, kopiere es und füge es hier ein. Openote hat nur die Berechtigung „repo“ angefragt.';

  @override
  String get syncGhPasteLabel => 'Token einfügen';

  @override
  String get syncGhChecking => 'Wird geprüft…';

  @override
  String get syncGhConnectButton => 'Verbinden';

  @override
  String get syncGhRepoName => 'Name des Repositorys';

  @override
  String get syncGhPrivate => 'Privat halten';

  @override
  String get syncGhPrivateYes => 'Nur du kannst es sehen';

  @override
  String get syncGhPublicWarn => 'JEDER IM INTERNET KANN DIESE NOTIZEN LESEN';

  @override
  String get syncGhCreate => 'Anlegen und übertragen';

  @override
  String get syncGhSignOut => 'Abmelden';

  @override
  String get syncNameSaveFailed =>
      'Openote konnte diesen Namen nicht speichern. Deine Notizen sind nicht betroffen.';

  @override
  String get syncNameLabel => 'Wie sollen andere dieses Gerät nennen?';

  @override
  String get syncNameNote =>
      'Deine Änderungen werden unter diesem Namen angezeigt, daher können ihn alle sehen, die das Notizbuch teilen.';

  @override
  String get cloudCaveatGoogleDrive =>
      'Google Drive lädt Dateien erst bei Bedarf. Aktiviere „Offline verfügbar“ für den Notizbuchordner, damit deine Notizen ohne Verbindung funktionieren.';

  @override
  String get cloudCaveatOneDrive =>
      'OneDrive-Dateien bei Bedarf können Dateien als Platzhalter belassen. Rechtsklick auf den Notizbuchordner ▸ „Immer auf diesem Gerät beibehalten“.';

  @override
  String get cloudCaveatICloud =>
      'iCloud entfernt manchmal Dateien, die es für ungenutzt hält. Wirkt ein Notizbuch nach einer Weile leer, öffne seinen Ordner im Finder, um es zurückzuholen.';

  @override
  String get cloudCaveatDropbox =>
      'Wenn du Dropbox Smart Sync nutzt, stelle den Notizbuchordner auf „Lokal“.';

  @override
  String get cloudCaveatSelfHosted =>
      'Gute Wahl fürs Selbsthosten – alles bleibt auf Geräten, die du kontrollierst.';

  @override
  String get nbdDifferentFolder => 'Ein anderer Ordner…';

  @override
  String get nbdMoveFolder => 'In einen anderen Ordner verschieben…';

  @override
  String get nbdBackups => 'Sicherungskopien';

  @override
  String get nbdAdvanced => 'Erweitert';

  @override
  String get nbdGitOpenFirst => 'Öffne dieses Notizbuch, um Git einzurichten.';

  @override
  String get nbdOnlyHere => 'Nur auf diesem Gerät';

  @override
  String get nbdOnlyHereHint =>
      'Lege es in einen Cloud-Ordner, damit es auf deinen anderen Geräten gleich bleibt.';

  @override
  String nbdDuplicateFailed(String reason) {
    return 'Das Notizbuch konnte nicht dupliziert werden: $reason';
  }

  @override
  String get nbdYourCloud => 'deiner Cloud';

  @override
  String nbdRemoveBody(String service) {
    return 'Es bleibt in $service und auf deinen anderen Geräten und erscheint unter „In deiner Cloud gefunden“, wo du es wieder öffnen kannst.';
  }

  @override
  String get nbdOnlyNotebook =>
      'Das ist dein einziges Notizbuch hier. Füge zuerst ein weiteres hinzu.';

  @override
  String get nbdRefuseUnsaved =>
      'Openote konnte deine letzten Änderungen nicht speichern, deshalb ist das Notizbuch noch hier. Nichts wurde entfernt.';

  @override
  String nbdRefuseUnsent(String service) {
    return 'Deine letzten Änderungen sind noch nicht in $service angekommen, deshalb ist das Notizbuch noch hier. Versuche es erneut, wenn du online bist.';
  }

  @override
  String get nbdRefuseNotCloud =>
      'Dieses Notizbuch liegt in keinem Cloud-Ordner, es gäbe also keinen Ort, von dem aus du es wieder öffnen könntest. Es ist noch hier.';

  @override
  String nbdBinTitle(String title) {
    return '„$title“ in den Papierkorb verschieben?';
  }

  @override
  String nbdBinBody(int days) {
    return 'Es kommt in den Papierkorb. Du kannst es $days Tage lang wiederherstellen.';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return 'Es kommt in den Papierkorb dieses Geräts, wo du es $days Tage lang wiederherstellen kannst. In $service und auf deinen anderen Geräten bleibt es, bis du es im Papierkorb endgültig und überall löschst.';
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
  String get nbmWhereLooks => 'Wo Openote nach Notizbüchern sucht';

  @override
  String get nbmLooksIntro =>
      'Openote sucht nur in angehakten Ordnern. Ein Häkchen zu entfernen beendet nur die Suche dort; im Ordner ändert sich nichts.';

  @override
  String get nbmAddFolder => 'Ordner hinzufügen…';

  @override
  String get nbmThisComputerOnly => 'Nur dieses Gerät';

  @override
  String get nbmHidden => 'In der Seitenleiste ausgeblendet';

  @override
  String get nbmCheck => 'Notizbücher prüfen';

  @override
  String get nbmAdd => 'Notizbuch hinzufügen';

  @override
  String get nbmNewEmpty => 'Neues leeres Notizbuch';

  @override
  String get nbmOpenFolder => 'Eines aus einem Ordner öffnen…';

  @override
  String get nbmImportFrom => 'Importieren aus';

  @override
  String get nbmKeepLargest => 'die größte, diese behalten';

  @override
  String get nbmOpenNow => 'gerade geöffnet';

  @override
  String get settingsNotebooks => 'Notizbücher und Synchronisierung';

  @override
  String get settingsNotebooksHint =>
      'Wo jedes Notizbuch liegt und wie es synchronisiert wird.';

  @override
  String get navNotebooksHeader => 'Notizbücher';

  @override
  String get navNotebookDetails => 'Synchronisierung und Speicher…';

  @override
  String get navHideNotebook => 'Notizbuch ausblenden';

  @override
  String get navShowNotebook => 'Notizbuch anzeigen';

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
  String get navNotebooksPlace => 'Notizbücher…';

  @override
  String get navRevealHidden => 'Ausgeblendete Notizbücher anzeigen';

  @override
  String get navTuckHidden => 'Ausgeblendete Notizbücher wieder ausblenden';

  @override
  String get navHidePages => 'Navigator einklappen';

  @override
  String get navShowPages => 'Seiten anzeigen';

  @override
  String get nbmDragToReorder => 'Ziehen, um die Reihenfolge zu ändern';

  @override
  String get nbdSpaceTitle => 'Dateien und Speicherplatz';

  @override
  String nbdSpaceTotal(String size) {
    return 'Insgesamt $size';
  }

  @override
  String get nbdPartFiles => 'Bilder, PDFs und Dateien';

  @override
  String get nbdPartVideos => 'Videos und Aufnahmen';

  @override
  String get nbdPartChanges =>
      'Jede Änderung, für Verlauf und Synchronisierung';

  @override
  String get nbdPartPages => 'Seiten, bereit zum Öffnen';

  @override
  String get nbdSpaceKeep =>
      'Alles davon gehört zum Notizbuch. Wer etwas davon von Hand löscht, verliert Notizen.';

  @override
  String nbdHalfSynced(String folder) {
    return 'Nur ein Teil dieses Notizbuchs liegt in $folder, deshalb wird es nicht synchronisiert. Verschiebe es in einen anderen Ordner, um das zu beheben.';
  }

  @override
  String get nbdTidyUp => 'Aufräumen';

  @override
  String get nbdBackupsIntro =>
      'Eine Spiegelung ist eine aktuelle Kopie an einem anderen Ort; eine Sicherung behält die letzten zehn datierten Kopien. Openote schreibt nur hinein und liest nie daraus.';

  @override
  String get nbdServerHeading => 'Eigener Server';

  @override
  String get nbdOwnServer =>
      'Richte Syncthing, Nextcloud oder rsync auf den Ordner des Notizbuchs. Alles, was Dateien kopiert, funktioniert.';

  @override
  String get nbdLocations => 'Genaue Speicherorte';

  @override
  String get nbdLocFile => 'Notizbuchdatei';

  @override
  String get nbdLocFolder => 'Änderungen, Bilder und Dateien';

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
    return 'Die ganze Seitengruppe, $count Seiten';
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
  String get expSave => 'Speicherort wählen…';

  @override
  String get expNothing => 'Hier gibt es nichts zu exportieren.';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Seiten mit Kennwort werden ausgelassen, weil sie gesperrt sind.',
      one: '1 Seite mit Kennwort wird ausgelassen, weil sie gesperrt ist.',
    );
    return '$_temp0';
  }

  @override
  String get expMissing =>
      'Einige Bilder oder Dateien kommen noch aus der Cloud, deshalb fehlen sie in der Kopie.';

  @override
  String expWorking(int done, int total) {
    return 'Wird exportiert… Seite $done von $total';
  }

  @override
  String get navMenuExport => 'Exportieren…';

  @override
  String get nbmOpenCopy => 'Openote-Datei öffnen…';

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
      'Diese Datei enthält keine Seiten. Es wurde nichts hinzugefügt.';
}
