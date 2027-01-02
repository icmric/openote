// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class LIt extends L {
  LIt([String locale = 'it']) : super(locale);

  @override
  String get drawSpace => 'Spazio';

  @override
  String get barToolSpace =>
      'Trascina in basso o di lato per fare spazio. Trascina indietro per toglierlo.';

  @override
  String atomNewerVersion(String version) {
    return 'Creato con Openote $version';
  }

  @override
  String get atomNewerVersionUnknown =>
      'Creato con una versione più recente di Openote';

  @override
  String get atomUpdateToView => 'Aggiorna Openote per visualizzarlo';

  @override
  String get barBackToEquation => 'Torna agli strumenti per le equazioni';

  @override
  String barBadgeCount(int count) {
    return '$count';
  }

  @override
  String barBold(String keys) {
    return 'Grassetto ($keys)';
  }

  @override
  String get barBulletList => 'Elenco puntato';

  @override
  String get barCheckbox => 'Casella';

  @override
  String get barClickIntoTextBox => 'Clicca prima in una casella di testo';

  @override
  String get barDueDateChange => 'Cambia la scadenza';

  @override
  String get barDueDateClear => 'Togli la scadenza';

  @override
  String get barDueDatePickerConfirm => 'Imposta';

  @override
  String get barDueDatePickerTitle => 'Scadenza';

  @override
  String get barDueDateSet => 'Scadenza';

  @override
  String get barEquationBadge => 'Equazione';

  @override
  String get barEraserSplit => 'Cancella solo dove strofini';

  @override
  String get barEraserWhole => 'Cancella tratti interi';

  @override
  String get barEscWhenDone => 'Premi Esc quando hai finito';

  @override
  String get barExport => 'Esporta';

  @override
  String get barExportCanvas => 'Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => 'Solo il disegno (.inkml)';

  @override
  String get barExportPdfPicture => 'PDF (come immagine)';

  @override
  String get barExportPrint => 'Stampa';

  @override
  String get barFindOnPage => 'Cerca nella pagina';

  @override
  String barFindOnPageTip(String keys) {
    return 'Cerca nella pagina ($keys)';
  }

  @override
  String get barFontSizeDefault => 'Predefinito';

  @override
  String barFontSizePt(String size) {
    return '$size pt';
  }

  @override
  String get barHeading1 => 'Titolo 1';

  @override
  String get barHighlight => 'Evidenzia';

  @override
  String get barInkColourTitle => 'Colore della penna';

  @override
  String get barInkHighlighterColourTitle => 'Colore dell’evidenziatore';

  @override
  String get barInkMoreColours => 'Altri colori';

  @override
  String get barInkPickColour => 'Preleva un colore dalla pagina';

  @override
  String get barInkPickingHint =>
      'Fai clic sulla pagina per prelevarne il colore.';

  @override
  String get barInlineCode => 'Codice nel testo';

  @override
  String barItalic(String keys) {
    return 'Corsivo ($keys)';
  }

  @override
  String get barLassoHint => 'Cerchia un disegno per selezionarlo';

  @override
  String get barNumberedList => 'Elenco numerato';

  @override
  String get barPageOverview => 'Panoramica della pagina';

  @override
  String get barPlanner => 'Agenda';

  @override
  String barPlannerOverdue(int count) {
    return 'Agenda: $count per oggi o in ritardo';
  }

  @override
  String barPlannerToday(int count) {
    return 'Agenda: $count per oggi';
  }

  @override
  String get barQuote => 'Citazione';

  @override
  String barRedo(String keys) {
    return 'Ripeti ($keys)';
  }

  @override
  String barRemindersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count promemoria',
      one: '1 promemoria',
    );
    return '$_temp0 in attesa';
  }

  @override
  String barSaveFailed(String reason) {
    return 'Impossibile salvare il file. $reason';
  }

  @override
  String get barSettings => 'Impostazioni';

  @override
  String get barStrikethrough => 'Barrato';

  @override
  String get barStudy => 'Ripassa';

  @override
  String barStudyDue(int due, int total, String countdown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total schede',
      one: '1 scheda',
    );
    return '$due di $_temp0 da ripassare in questa sezione$countdown';
  }

  @override
  String get barStudyEmpty =>
      'Etichetta una riga come Domanda o Definizione per creare schede';

  @override
  String barStudyDeadlineCountdown(String when) {
    return ' · termine $when';
  }

  @override
  String get barTabDraw => 'Disegna';

  @override
  String get barTabHome => 'Home';

  @override
  String get barTabInsert => 'Inserisci';

  @override
  String get barTabPage => 'Pagina';

  @override
  String get barTagLine => 'Etichetta questa riga';

  @override
  String barTagged(String tags) {
    return 'Etichettata: $tags';
  }

  @override
  String get barTextColour => 'Colore del testo';

  @override
  String get barTextFont => 'Carattere';

  @override
  String get barTextSize => 'Dimensione del testo';

  @override
  String get barToolEraser => 'Gomma (E)';

  @override
  String get barToolHighlighter => 'Evidenziatore (H)';

  @override
  String get barToolLasso => 'Lazo';

  @override
  String get barToolPen => 'Penna (P)';

  @override
  String get barToolSelect => 'Seleziona (V)';

  @override
  String get barToolText => 'Testo (T)';

  @override
  String barUnderline(String keys) {
    return 'Sottolineato ($keys)';
  }

  @override
  String barUndo(String keys) {
    return 'Annulla ($keys)';
  }

  @override
  String canvasDeleteSelection(String keys) {
    return 'Elimina ($keys)';
  }

  @override
  String canvasGroupSelection(String keys) {
    return 'Raggruppa ($keys)';
  }

  @override
  String canvasUngroupSelection(String keys) {
    return 'Separa ($keys)';
  }

  @override
  String get commandNotInDemo => 'Non disponibile nella demo web';

  @override
  String get commonBack => 'Indietro';

  @override
  String get commonCancel => 'Annulla';

  @override
  String get commonClose => 'Chiudi';

  @override
  String get commonCopy => 'Copia';

  @override
  String get commonDetailsAdvanced => 'Dettagli (avanzato)';

  @override
  String get commonDone => 'Fatto';

  @override
  String get commonNext => 'Avanti';

  @override
  String get commonOff => 'No';

  @override
  String get commonOn => 'Sì';

  @override
  String get commonOpen => 'Apri';

  @override
  String get commonSkip => 'Salta';

  @override
  String importBringingIn(String name, int done, int total) {
    return 'Importazione di «$name»: $done di $total pagine…';
  }

  @override
  String get importCancelledLabel => 'Importazione annullata.';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine importate.',
      one: '1 pagina importata.',
    );
    return '$_temp0';
  }

  @override
  String importDoneButLost(int count, String detail) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importate $count pagine. Non importato: $detail.',
      one: 'Importata 1 pagina. Non importato: $detail.',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => 'Quel quaderno non ha pagine.';

  @override
  String get importFailedGeneric => 'Impossibile importare quel quaderno.';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine da importare. Avvio…',
      one: '1 pagina da importare. Avvio…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trovate $count sezioni. Controllo…',
      one: 'Trovata 1 sezione. Controllo…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => 'Controllo del quaderno…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Qualcosa è andato storto. $count pagine sono qui e Openote finirà il resto più tardi.',
      one:
          'Qualcosa è andato storto. 1 pagina è qui e Openote finirà il resto più tardi.',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$detail $count pagine sono qui. Openote finirà il resto più tardi.',
      one: '$detail 1 pagina è qui. Openote finirà il resto più tardi.',
    );
    return '$_temp0';
  }

  @override
  String get importReading => 'Lettura del quaderno…';

  @override
  String get importSigningIn => 'Accesso a OneNote…';

  @override
  String importStoppedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Interrotto. Sono state importate $count pagine. Puoi finire più tardi.',
      one: 'Interrotto. È stata importata 1 pagina. Puoi finire più tardi.',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => 'Interruzione…';

  @override
  String importThrottled(int seconds) {
    return 'Microsoft ha chiesto a Openote di rallentare. Riprende tra $seconds s.';
  }

  @override
  String get importThrottledSoon =>
      'Microsoft ha chiesto a Openote di rallentare. Riprende a breve.';

  @override
  String importWritingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importazione di $count pagine…',
      one: 'Importazione di 1 pagina…',
    );
    return '$_temp0';
  }

  @override
  String importWritingSection(String name) {
    return 'Importazione di «$name»…';
  }

  @override
  String get insertBoard => 'Bacheca';

  @override
  String get insertBoardTip => 'Colonne di schede che sposti avanti';

  @override
  String get insertCode => 'Codice';

  @override
  String get insertEquation => 'Equazione';

  @override
  String get insertFile => 'File';

  @override
  String get insertFlashcardItem => 'Scheda';

  @override
  String get insertGroupImport => 'Importa';

  @override
  String get insertGroupLinkUp => 'Link';

  @override
  String get insertGroupWrite => 'Scrivi';

  @override
  String get insertLinkToPage => 'Collega a una pagina';

  @override
  String get insertPageLink => 'Link';

  @override
  String get insertPageWindow => 'Finestra';

  @override
  String get insertPdfAsCard => 'In un visualizzatore a comparsa';

  @override
  String get insertPdfAsCardTip =>
      'Mette un piccolo pulsante sulla pagina. Clicca per leggere il PDF nel visualizzatore di Openote, sopra i tuoi appunti.';

  @override
  String get insertPdfFailed => 'Impossibile importare il PDF.';

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine importate',
      one: '1 pagina importata',
    );
    return '$_temp0$where. Scrivici sopra con la penna e cerca nel loro testo.';
  }

  @override
  String get insertPdfOntoThisPage => ' in questa pagina';

  @override
  String get insertPdfPerPage => 'Ciascuna sulla propria pagina';

  @override
  String get insertPdfPrintout => 'Stampa su questa pagina';

  @override
  String get insertPdfSlides => 'PDF';

  @override
  String get insertPdfUnreadable => 'Impossibile leggere il PDF.';

  @override
  String get insertPickImages => 'Immagini';

  @override
  String get insertPickTables => 'Tabelle';

  @override
  String get insertPickVideo => 'Video e audio';

  @override
  String get insertPicture => 'Immagine';

  @override
  String get insertTable => 'Tabella';

  @override
  String get insertTableFromFile => 'Da un file';

  @override
  String get insertTableFromFileTip => 'CSV o Excel';

  @override
  String get insertVideo => 'Video';

  @override
  String get insertVideoTip => 'Una registrazione, o un qualsiasi link';

  @override
  String mathSemanticLabel(String latex) {
    return 'Equazione: $latex';
  }

  @override
  String get navBinEmpty => 'Niente di eliminato.';

  @override
  String navBinRetention(int days) {
    return 'Gli elementi vengono eliminati definitivamente dopo $days giorni.';
  }

  @override
  String get navColour => 'Colore';

  @override
  String get navComingUp => 'In arrivo';

  @override
  String navDeleteForeverTitle(String title) {
    return 'Eliminare definitivamente «$title»?';
  }

  @override
  String get navDeletePermanently => 'Elimina definitivamente';

  @override
  String get navSectionsHeader => 'Sezioni';

  @override
  String get navNewSectionOrGroup => 'Nuova sezione o gruppo';

  @override
  String get dropMoveAbove => 'Sposta sopra';

  @override
  String get dropMoveBelow => 'Sposta sotto';

  @override
  String get dropGroupTogether => 'Raggruppa';

  @override
  String get dropMoveIntoGroup => 'Sposta nel gruppo';

  @override
  String get dropMoveToSection => 'Sposta nella sezione';

  @override
  String get navBinEmptyAction => 'Svuota';

  @override
  String get navBinEmptyTitle => 'Svuotare il cestino?';

  @override
  String get navBinEmptyBody =>
      'Tutto il contenuto viene eliminato definitivamente. L’operazione non si può annullare.';

  @override
  String get navBinEmptySharedNote =>
      'I quaderni in una cartella cloud vengono rimossi solo da questo dispositivo.';

  @override
  String get navBinDeleteOneBody => 'L’operazione non si può annullare.';

  @override
  String get navBinKeepsCloudCopy =>
      'È in una cartella cloud, quindi gli altri dispositivi conservano la loro copia.';

  @override
  String get navBinDeleteNotebookBody =>
      'Vengono eliminate anche tutte le sue pagine. L’operazione non si può annullare.';

  @override
  String get navBinKindPage => 'Pagina';

  @override
  String get navBinKindSection => 'Sezione';

  @override
  String get navBinKindGroup => 'Gruppo';

  @override
  String get navBinKindNotebook => 'Quaderno';

  @override
  String navBinItemLine(String kind, String when) {
    return '$kind · $when';
  }

  @override
  String get reviewTitle => 'Rivedi';

  @override
  String reviewChip(int count) {
    return '$count da rivedere';
  }

  @override
  String get reviewChecking => 'Controllo…';

  @override
  String fixNoticeRevert(String word) {
    return 'Ripristina «$word»';
  }

  @override
  String reviewSubtitle(int count, String language) {
    return 'In questa pagina · $count da rivedere · $language';
  }

  @override
  String get reviewSpelling => 'Ortografia';

  @override
  String get reviewGrammar => 'Grammatica';

  @override
  String get reviewPunctuation => 'Punteggiatura';

  @override
  String get reviewFixAll => 'Correggi tutto';

  @override
  String get reviewAccept => 'Accetta';

  @override
  String get reviewIgnore => 'Ignora';

  @override
  String get reviewAddToDictionary => 'Aggiungi al dizionario';

  @override
  String get reviewNotInDictionary => 'Non presente nel dizionario';

  @override
  String get reviewRemove => 'Rimuovi';

  @override
  String get reviewAllClear => 'Niente da rivedere.';

  @override
  String reviewFixedSpelling(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errori di ortografia corretti.',
      one: '1 errore di ortografia corretto.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedGrammar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errori di grammatica corretti.',
      one: '1 errore di grammatica corretto.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedPunctuation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errori di punteggiatura corretti.',
      one: '1 errore di punteggiatura corretto.',
    );
    return '$_temp0';
  }

  @override
  String get navHideSections => 'Nascondi sezioni';

  @override
  String get navRecent => 'Recenti';

  @override
  String get navFavourites => 'Preferiti';

  @override
  String get navHomeEmpty =>
      'Qui compaiono le pagine che apri. Aggiungi una pagina ai preferiti dal suo menu.';

  @override
  String get navRecentTip => 'Pagine recenti e preferiti';

  @override
  String get navLinkCopied => 'Link copiato.';

  @override
  String navLockedCannotDelete(String title) {
    return '«$title» è bloccata. Togli prima la password.';
  }

  @override
  String get navMenuAddFavourite => 'Aggiungi ai preferiti';

  @override
  String get navMenuCopyLink => 'Copia link';

  @override
  String get navMenuDuplicate => 'Duplica';

  @override
  String get navMenuMakeSubpage => 'Rendi sottopagina';

  @override
  String get navMenuMoveBackOut => 'Sali di un livello';

  @override
  String get navMenuMoveDown => 'Sposta giù';

  @override
  String get navMenuMoveToGroup => 'Sposta in un gruppo';

  @override
  String get navMenuMoveUp => 'Sposta su';

  @override
  String get navMenuNewPage => 'Nuova pagina';

  @override
  String get navMenuPrint => 'Stampa';

  @override
  String get navMenuPrintSection => 'Stampa la sezione';

  @override
  String get navMenuRemoveDeadline => 'Rimuovi il termine';

  @override
  String get navMenuRemoveFavourite => 'Togli dai preferiti';

  @override
  String get navMenuRemovePasscode => 'Togli la password';

  @override
  String get navMenuRename => 'Rinomina';

  @override
  String get navMenuSetDeadline => 'Imposta il termine';

  @override
  String get navMenuSortAZ => 'Ordina per nome';

  @override
  String get navMenuSortEdited => 'Ordina per ultima modifica';

  @override
  String navNewPageIn(String section) {
    return 'Nuova pagina in $section';
  }

  @override
  String get navNewSection => 'Nuova sezione';

  @override
  String get navNewSectionGroup => 'Nuovo gruppo';

  @override
  String get navNoGroupTopLevel => 'Nessun gruppo';

  @override
  String navNoMatches(String query) {
    return 'Nessun risultato per «$query»';
  }

  @override
  String get navNoPages => 'Ancora nessuna pagina';

  @override
  String get navNoSections => 'Ancora nessuna sezione';

  @override
  String get navOpen => 'Apri';

  @override
  String get navSeeAll => 'Vedi tutto';

  @override
  String navPasscodeRemoved(String title) {
    return 'Password rimossa da «$title».';
  }

  @override
  String get navRecycleBin => 'Cestino';

  @override
  String get navRestore => 'Ripristina';

  @override
  String get navSearchHint => 'Cerca';

  @override
  String get navShowSections => 'Mostra sezioni';

  @override
  String get navUndo => 'Annulla';

  @override
  String navMovedToBin(String title) {
    return '«$title» è stato spostato nel cestino.';
  }

  @override
  String get navUntitled => 'Senza titolo';

  @override
  String get defaultNotebookName => 'Il mio quaderno';

  @override
  String defaultSectionName(int number) {
    return 'Sezione $number';
  }

  @override
  String defaultGroupName(int number) {
    return 'Gruppo $number';
  }

  @override
  String get defaultPageName => 'Pagina senza titolo';

  @override
  String defaultCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String nbCheckingPageProgress(int done, int total) {
    return 'Controllo della pagina $done di $total…';
  }

  @override
  String get nbCheckingPages => 'Controllo delle pagine…';

  @override
  String get nbRemoveFromComputer => 'Rimuovi da questo dispositivo';

  @override
  String get nbDeleteEverywhere => 'Elimina ovunque';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return 'Eliminare «$title» ovunque?';
  }

  @override
  String get nbDeleteEverywhereBody =>
      'Viene eliminato dalla cartella cloud e da ogni dispositivo che la usa. Non si può annullare.';

  @override
  String nbRemoveSharedTitle(String title) {
    return 'Rimuovere «$title» da questo dispositivo?';
  }

  @override
  String get nbCreate => 'Crea';

  @override
  String get nbDuplicate => 'Duplica';

  @override
  String nbDuplicateGroup(int copies, String title, String size) {
    return '«$title» · $copies copie · $size da liberare';
  }

  @override
  String get nbDuplicates => 'Possibili doppioni';

  @override
  String get nbDuplicatesHint =>
      'Hanno lo stesso nome e lo stesso numero di pagine. Tieni il più grande, perché uno più piccolo può essere un’importazione incompleta.';

  @override
  String get nbImportBusy =>
      'C’è già un’importazione in corso — una alla volta.';

  @override
  String get nbImportGit => 'Indirizzo git';

  @override
  String get nbImportMarkdown => 'Cartella Markdown';

  @override
  String get nbImportStarted =>
      'Importazione in corso in secondo piano — continua pure; la scheda nell’angolo avviserà quando ha finito.';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return 'Importato $what da OneNote.$strokeNote';
  }

  @override
  String nbImportedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine importate',
      one: '1 pagina importata',
    );
    return '$_temp0';
  }

  @override
  String nbImportedPagesProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine importate…',
      one: '1 pagina importata…',
    );
    return '$_temp0';
  }

  @override
  String get nbMoveToBin => 'Sposta nel cestino';

  @override
  String get nbNameHint => 'Nome del quaderno';

  @override
  String get nbNewTitle => 'Nuovo quaderno';

  @override
  String get nbNoMarkdown => 'In quella cartella non c’è nessun file Markdown.';

  @override
  String get nbNothingToRepair => 'Niente da riparare.';

  @override
  String get nbOneFileEmpty =>
      'Non è stato possibile leggere niente da quel file .one.';

  @override
  String get nbOnePkgFileType => 'Pacchetto di quaderno OneNote';

  @override
  String nbReadFileFailed(String reason) {
    return 'Non è stato possibile leggere quel file: $reason';
  }

  @override
  String nbReadFolderFailed(String reason) {
    return 'Non è stato possibile importare quella cartella: $reason';
  }

  @override
  String get nbReadingFolder => 'Lettura della cartella…';

  @override
  String get nbRename => 'Rinomina';

  @override
  String nbRepairFailed(String reason) {
    return 'Riparazione fallita: $reason';
  }

  @override
  String nbRepaired(String boxes, String pages) {
    return 'Riparati $boxes in $pages.';
  }

  @override
  String nbRepairedBoxes(int blocks) {
    String _temp0 = intl.Intl.pluralLogic(
      blocks,
      locale: localeName,
      other: '$blocks riquadri',
      one: '1 riquadro',
    );
    return '$_temp0';
  }

  @override
  String nbRepairedPages(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pagine',
      one: '1 pagina',
    );
    return '$_temp0';
  }

  @override
  String get nbTitle => 'Quaderni';

  @override
  String get objectRowCharacters => 'Caratteri';

  @override
  String get objectRowCharactersNoSpaces => 'Senza spazi';

  @override
  String get objectRowLandscape => 'Orizzontale';

  @override
  String objectRowMinutes(int n) {
    return '$n min';
  }

  @override
  String get objectRowPaperSize => 'Formato del foglio';

  @override
  String get objectRowReadingTime => 'Tempo di lettura';

  @override
  String get objectRowSnapOff => 'Aggancia alla griglia: no';

  @override
  String get objectRowSnapOn => 'Aggancia alla griglia: sì';

  @override
  String get objectRowWordCount => 'Conteggio parole';

  @override
  String objectRowWordTally(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted parole',
      one: '1 parola',
      zero: 'nessuna parola',
    );
    return '$_temp0';
  }

  @override
  String get objectRowWords => 'Parole';

  @override
  String get objectRowZoomFit => 'Adatta allo schermo';

  @override
  String objectRowZoomIn(String keys) {
    return 'Ingrandisci ($keys)';
  }

  @override
  String objectRowZoomOut(String keys) {
    return 'Riduci ($keys)';
  }

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String objectRowZoomReset(String keys) {
    return 'Reimposta lo zoom ($keys)';
  }

  @override
  String get onboardingCloudAction => 'Accedi';

  @override
  String get onboardingCloudBody =>
      'Scegli un file esportato o accedi a Microsoft.';

  @override
  String get onboardingCloudTitle => 'Importa da OneNote';

  @override
  String get onboardingFreshAction => 'Crea';

  @override
  String get onboardingFreshBody =>
      'Un quaderno vuoto. Puoi importare note più tardi.';

  @override
  String get onboardingFreshTitle => 'Nuovo quaderno';

  @override
  String get onboardingImportDone => 'Il tuo quaderno è pronto';

  @override
  String get onboardingImportRunning =>
      'Continua pure. La scheda nell’angolo mostra quando ha finito.';

  @override
  String onboardingImportingFile(String fileName) {
    return 'Importazione di $fileName';
  }

  @override
  String get onboardingNoNativeCore =>
      'Questa copia di Openote non può importare file OneNote.';

  @override
  String get onboardingOneNoteAction => 'Scegli il file';

  @override
  String get onboardingOnePkgFileType => 'Pacchetto di quaderno OneNote';

  @override
  String get onboardingOpenFailed => 'Impossibile aprire quel quaderno.';

  @override
  String get onboardingReadFailed => 'Impossibile leggere quel file.';

  @override
  String get onboardingStartWriting => 'Inizia a scrivere';

  @override
  String get onboardingStep1Body =>
      'Fai clic ovunque e scrivi. Sposta un riquadro dalla barra in alto e trascina dentro le immagini.';

  @override
  String get onboardingStep1Title => 'Scrivi ovunque';

  @override
  String onboardingStep2Body(String keys) {
    return 'Premi $keys per un’equazione, e 1/2 diventa una frazione. Disegna con penna, dito o mouse dalla scheda Disegna.';
  }

  @override
  String get onboardingStep2Title => 'Matematica e disegno';

  @override
  String get onboardingStep3Body =>
      'Ogni quaderno è una cartella in un formato aperto, senza bisogno di un account. Mettilo in una cartella cloud per usarlo sugli altri dispositivi.';

  @override
  String get onboardingStep3Title => 'I tuoi appunti sono tuoi';

  @override
  String get onboardingSyncAction => 'Configura';

  @override
  String get onboardingSyncBodyAlso =>
      'Nessuno di questi? Scegli tu la cartella.';

  @override
  String get onboardingSyncBodyFirst =>
      'Google Drive, OneDrive, iCloud, Dropbox, Syncthing o GitHub.';

  @override
  String get onboardingSyncTitle => 'Sincronizza con un altro dispositivo';

  @override
  String get oneNoteCloudContinue => 'Continua con Microsoft';

  @override
  String get oneNoteCloudEmpty => 'Nessun quaderno in questo account.';

  @override
  String get oneNoteCloudLoading => 'Ricerca dei tuoi quaderni…';

  @override
  String get oneNoteCloudOther => 'Usa un altro account';

  @override
  String get oneNoteCloudSignIn => 'Accedi a Microsoft';

  @override
  String get oneNoteCloudSigningIn => 'In attesa del browser…';

  @override
  String get oneNoteCloudTitle => 'Importa da OneNote';

  @override
  String get oneNoteFileBody =>
      'Senza accesso. Esporta prima un quaderno o una sezione da OneNote su Windows.';

  @override
  String get oneNoteFileTitle => 'Usa un file esportato';

  @override
  String get oneNotePickTitle => 'Quali quaderni?';

  @override
  String get oneNoteSignInBody =>
      'Funziona con un account Microsoft personale.';

  @override
  String get penButtonEraser => 'Gomma';

  @override
  String get penButtonLasso => 'Lazo';

  @override
  String get penButtonNothing => 'Niente';

  @override
  String get penButtonSelect => 'Seleziona';

  @override
  String get settingsAbout => 'Informazioni';

  @override
  String get settingsAi => 'Accesso dell’IA';

  @override
  String get settingsAiOff =>
      'Disattivato. Collega Claude o un altro assistente IA.';

  @override
  String get settingsAiOn =>
      'Attivato. Gli assistenti IA su questo dispositivo possono leggere le tue note.';

  @override
  String get settingsAppearance => 'Aspetto';

  @override
  String get settingsCheckUpdates => 'Cerca aggiornamenti';

  @override
  String get settingsConnections => 'Connessioni';

  @override
  String get settingsDiagnostics => 'Diagnostica';

  @override
  String get settingsHelp => 'Aiuto';

  @override
  String get settingsUiScale => 'Dimensione dell’interfaccia';

  @override
  String get settingsUiScaleHint => 'Ingrandisce o riduce l’intera finestra.';

  @override
  String settingsUiScaleLimited(String size) {
    return 'Mostrata al $size: questa finestra è troppo piccola per di più.';
  }

  @override
  String get settingsLanguage => 'Lingua';

  @override
  String get settingsLanguageAuto => 'Predefinito del sistema';

  @override
  String get settingsLanguageContribute =>
      'Come aggiungere o correggere una lingua';

  @override
  String get settingsPenAndTouch => 'Penna e tocco';

  @override
  String get settingsPenButton => 'Il pulsante laterale della penna';

  @override
  String get settingsPenButtonHint =>
      'Lo strumento che ottieni mentre lo tieni premuto.';

  @override
  String get settingsHoldToErase => 'Tieni ferma per cancellare';

  @override
  String get settingsHoldToEraseHint => 'Cancella finché non sollevi la penna.';

  @override
  String get settingsScribbleToErase => 'Scarabocchia per cancellare';

  @override
  String get settingsScribbleToEraseHint =>
      'Scarabocchia sulla scrittura per cancellarla.';

  @override
  String get settingsPenTest => 'Test di penna e tocco';

  @override
  String get settingsPenTestHint =>
      'Che cosa riportano la penna e i suoi pulsanti.';

  @override
  String get settingsShortcuts => 'Scorciatoie da tastiera';

  @override
  String get settingsReportProblem => 'Segnala un problema o proponi un’idea';

  @override
  String get settingsReportProblemHint =>
      'Apre GitHub. Serve un account GitHub gratuito.';

  @override
  String get settingsContact => 'Contatti';

  @override
  String get settingsContactHint =>
      'Scrivi a info@openote.org. Apre la tua app di posta.';

  @override
  String get settingsSpellCheck => 'Controllo ortografico';

  @override
  String get appearanceNightInk => 'Inchiostro notturno';

  @override
  String get appearanceMidnight => 'Mezzanotte';

  @override
  String get appearanceHighContrast => 'Contrasto elevato';

  @override
  String get settingsMatchComputer => 'Segui il mio dispositivo';

  @override
  String get settingsMatchComputerHint =>
      'Chiaro o scuro, come il tuo dispositivo.';

  @override
  String get settingsWhenLight => 'Quando il mio dispositivo è chiaro';

  @override
  String get settingsWhenDark => 'Quando il mio dispositivo è scuro';

  @override
  String get settingsThemeGallery => 'Temi';

  @override
  String settingsThemeFollowingLight(String name) {
    return 'Il tuo dispositivo è chiaro in questo momento, quindi Openote mostra $name.';
  }

  @override
  String settingsThemeFollowingDark(String name) {
    return 'Il tuo dispositivo è scuro in questo momento, quindi Openote mostra $name.';
  }

  @override
  String get settingsFestive => 'Decorazioni stagionali';

  @override
  String get settingsThemeDark => 'Scuro';

  @override
  String get settingsThemeLight => 'Chiaro';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get settingsTouchDrawing => 'Disegnare con il dito';

  @override
  String get settingsTouchDrawingHint =>
      'Due dita spostano e ingrandiscono sempre.';

  @override
  String settingsUpToDate(String version) {
    return 'Sei aggiornato ($version).';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => 'Visita guidata';

  @override
  String get settingsWelcomeTourHint => 'Un breve giro di Openote.';

  @override
  String get settingsWhatsNew => 'Novità';

  @override
  String get settingsWriting => 'Scrittura e disegno';

  @override
  String get shellAlreadyUpToDate => 'Aggiornato.';

  @override
  String shellCloseEsc(String keys) {
    return 'Chiudi ($keys)';
  }

  @override
  String get shellCreateFirstPage => 'Nuova pagina';

  @override
  String get shellDemoNothingSaved => 'Demo. Non viene salvato nulla.';

  @override
  String get shellEmptyBody =>
      'Tutto quello che fai qui resta sul tuo dispositivo,\nin un formato aperto che è tuo.';

  @override
  String get shellEmptyTitle => 'Ancora nessuna pagina';

  @override
  String get shellHeadingsHint => 'Inizia una riga con # per creare un titolo.';

  @override
  String get shellLinkedFrom => 'Collegata da';

  @override
  String get shellLinksTo => 'Rimanda a';

  @override
  String shellNextMatch(String keys) {
    return 'Risultato successivo ($keys)';
  }

  @override
  String get shellNoBacklinks => 'Nessuna pagina rimanda ancora qui.';

  @override
  String get shellNoHeadings => 'Non ci sono titoli in questa pagina.';

  @override
  String get shellNoLinks =>
      'Questa pagina non rimanda ancora da nessuna parte.';

  @override
  String get shellNoMatches => 'Nessun risultato';

  @override
  String get shellNoTags => 'In questo quaderno non ci sono ancora etichette.';

  @override
  String get shellNothingReplaced => 'Non è stato sostituito niente.';

  @override
  String shellPreviousMatch(String keys) {
    return 'Risultato precedente ($keys)';
  }

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifiche ricevute.',
      one: '1 modifica ricevuta.',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => 'Sostituisci';

  @override
  String get shellReplaceAll => 'Sostituisci tutto';

  @override
  String get shellReplaceWith => 'Sostituisci con';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corrispondenze sostituite.',
      one: '1 corrispondenza sostituita.',
    );
    return '$_temp0';
  }

  @override
  String get shellChangesSaved => 'Modifiche salvate';

  @override
  String get shellSaving => 'Salvataggio…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag  ($count)';
  }

  @override
  String get shellTagsHint =>
      'Etichetta una riga per ritrovarla, studiarla o darle una scadenza.';

  @override
  String get shellUnlock => 'Sblocca';

  @override
  String get tableColumnLeft => 'Inserisci colonna a sinistra';

  @override
  String get tableColumnRight => 'Inserisci colonna a destra';

  @override
  String get tableDeleteColumn => 'Elimina colonna';

  @override
  String get tableDeleteRow => 'Elimina riga';

  @override
  String get tableRowAbove => 'Inserisci riga sopra';

  @override
  String get tableRowBelow => 'Inserisci riga sotto';

  @override
  String get tagContact => 'Contatto';

  @override
  String get tagCritical => 'Urgente';

  @override
  String get tagCustom => 'Etichetta';

  @override
  String get tagDefinition => 'Definizione';

  @override
  String get tagIdea => 'Idea';

  @override
  String get tagImportant => 'Importante';

  @override
  String get tagQuestion => 'Domanda';

  @override
  String get tagRemember => 'Da ricordare';

  @override
  String get tagTodo => 'Da fare';

  @override
  String get touchDrawAlways => 'Sempre';

  @override
  String get touchDrawAuto => 'Automatico';

  @override
  String get touchDrawNever => 'Mai';

  @override
  String updateAvailable(String version) {
    return 'Openote $version è disponibile';
  }

  @override
  String updateYouHave(String version) {
    return 'Hai la $version.';
  }

  @override
  String get updateDownloading => 'Download in corso…';

  @override
  String updateDownloadingPercent(int percent) {
    return 'Download in corso… $percent%';
  }

  @override
  String get updateWillRestart =>
      'Prima vengono salvate le note. Poi Openote si chiude, si aggiorna e si riapre.';

  @override
  String get updateInstallYourself => 'Scaricalo e installalo tu.';

  @override
  String get updateNotNow => 'Non ora';

  @override
  String get updateNow => 'Aggiorna ora';

  @override
  String get updateDownload => 'Scarica';

  @override
  String get settingsGrammarCheck => 'Controlla la grammatica';

  @override
  String get settingsAutoCorrect => 'Correggi piccoli errori di battitura';

  @override
  String get settingsAutoCapitalize => 'Maiuscola a inizio frase';

  @override
  String get settingsSpellLanguage => 'Lingua del controllo ortografico';

  @override
  String get settingsSpellLanguageSystem => 'Predefinito del sistema';

  @override
  String get settingsSpellLanguageOther => 'Altra lingua (non controllata)';

  @override
  String get settingsEnglishAU => 'Inglese (Australia)';

  @override
  String get settingsEnglishGB => 'Inglese (Regno Unito)';

  @override
  String get settingsEnglishUS => 'Inglese (Stati Uniti)';

  @override
  String get settingsEnglishCA => 'Inglese (Canada)';

  @override
  String get settingsEnglishIN => 'Inglese (India)';

  @override
  String get settingsWritingEnglishOnly =>
      'Grammatica, correzione degli errori di battitura e maiuscole funzionano solo in inglese.';

  @override
  String get barTabWrite => 'Scrivi';

  @override
  String get insertNotYet => 'Non ancora';

  @override
  String get barHideKeyboard => 'Nascondi la tastiera';

  @override
  String get pageSheetBlank => 'Vuota';

  @override
  String get pageSheetGrid => 'Griglia';

  @override
  String get pageSheetDots => 'Punti';

  @override
  String get pageSheetRuled => 'A righe';

  @override
  String get pageSheetPaper => 'Carta';

  @override
  String get pageSheetCanvas => 'Tela';

  @override
  String get pageSheetSnap => 'Aggancia';

  @override
  String get pageSheetFit => 'Adatta';

  @override
  String get navOpening => 'Apertura del quaderno…';

  @override
  String get openFolderTitle => 'Apri da cartella';

  @override
  String get openFolderBody =>
      'Scegli la cartella dei tuoi quaderni, per esempio una di Google Drive, OneDrive o Dropbox.';

  @override
  String get openFolderChoose => 'Scegli cartella';

  @override
  String get openFolderNone =>
      'Lì non ci sono quaderni. Scegli la cartella che li contiene, oppure la cartella di un quaderno (termina in .onotebook).';

  @override
  String get openFolderLooking => 'Ricerca dei quaderni…';

  @override
  String get openFolderReading => 'Lettura delle note…';

  @override
  String get openFolderOpened =>
      'Aperto. Le immagini si caricano quando ci arrivi.';

  @override
  String get openFolderUnreadable =>
      'Impossibile leggere quella cartella. Sceglila di nuovo e consenti l’accesso.';

  @override
  String get openFolderNotNotebook =>
      'Quella cartella non è un quaderno. Scegline una che termina in .onotebook.';

  @override
  String openFolderReadFailed(String reason) {
    return 'Impossibile leggere quel quaderno. $reason';
  }

  @override
  String get openNoticeNotFound => 'Quaderno non trovato';

  @override
  String get openNoticeNotNotebook => 'Non è un quaderno';

  @override
  String get openNoticeAdded => 'Quaderno aggiunto';

  @override
  String get openNoticeFailed => 'Impossibile aprire il quaderno';

  @override
  String get openNoticeUntouched => 'Gli altri quaderni non sono cambiati.';

  @override
  String openMissing(String title) {
    return 'Impossibile aprire «$title» perché manca il suo file di lavoro. Se si trova su un disco o una chiavetta USB, collegalo e riprova. Le tue note sono al sicuro nella cartella del quaderno.';
  }

  @override
  String openBusy(String title) {
    return 'Impossibile aprire «$title». Forse un altro programma lo sta usando o il disco è pieno. Le tue note sono al sicuro. Riprova tra poco.';
  }

  @override
  String get openGone => 'Forse è stato spostato, rinominato o eliminato.';

  @override
  String get openUnreadable =>
      'Impossibile leggere quel file. Forse un altro programma lo sta usando o non hai il permesso.';

  @override
  String get openNotNotebook => 'Quel file non è un quaderno di Openote.';

  @override
  String get openWorkingFile =>
      'È un file di lavoro, non un quaderno. Apri invece la cartella del quaderno.';

  @override
  String openCopied(String title) {
    return 'Ora c’è una copia di «$title» tra i tuoi quaderni. Le modifiche vanno nella copia, non nel file che hai aperto.';
  }

  @override
  String openAlready(String title) {
    return '«$title» è già aperto.';
  }

  @override
  String openDone(String title) {
    return '«$title» aperto.';
  }

  @override
  String notebookPointerNote(String title) {
    return 'Quaderno di Openote: «$title»\n\nFai doppio clic su questo file per aprirlo.\n\nIl quaderno è tutta questa cartella, quindi tieni insieme i suoi file. Per usarlo sugli altri dispositivi, tienilo in una cartella cloud.';
  }

  @override
  String get openFolderAndroidHint =>
      'Scegli la cartella dei tuoi quaderni. In Google Drive di solito è «Openote». Poi tocca «Usa questa cartella».';

  @override
  String get openFolderFound => 'Quaderni trovati';

  @override
  String protectLockTitle(String title) {
    return 'Blocca «$title»';
  }

  @override
  String protectLockedTitle(String title) {
    return '«$title» è bloccata';
  }

  @override
  String get protectReadHint => 'Inserisci la password per leggerla.';

  @override
  String get protectBetaHeadline =>
      'Beta: il blocco nasconde la pagina. Non la cifra ancora.';

  @override
  String get protectBetaBody =>
      'Chiunque possa aprire i file del tuo quaderno può comunque leggerla. Una password dimenticata non si può recuperare.';

  @override
  String get protectPasscode => 'Password';

  @override
  String get protectPasscodeAgain => 'Ripeti la password';

  @override
  String get protectAskAgain => 'Richiedila di nuovo';

  @override
  String get protectLock => 'Blocca';

  @override
  String get protectEnterPasscode => 'Inserisci una password.';

  @override
  String get protectMismatch => 'Le password non coincidono.';

  @override
  String get protectWrong => 'Password errata.';

  @override
  String get protectPolicyAlways => 'Ogni volta';

  @override
  String get protectPolicyTenMinutes => 'Dopo 10 minuti';

  @override
  String get protectPolicyOneHour => 'Dopo 1 ora';

  @override
  String get protectPolicySession => 'Al riavvio di Openote';

  @override
  String get linkTitleNew => 'Link';

  @override
  String get linkTitleEdit => 'Modifica link';

  @override
  String get linkTextToShow => 'Testo da mostrare';

  @override
  String get linkNothingSelected => 'Non era selezionato nulla.';

  @override
  String get linkAddress => 'Indirizzo';

  @override
  String get linkOrPage => 'oppure collega a una pagina';

  @override
  String get linkRemove => 'Rimuovi link';

  @override
  String get linkUpdate => 'Aggiorna';

  @override
  String get linkInsert => 'Inserisci';

  @override
  String get linkNeedWords => 'Dai al link un testo da mostrare.';

  @override
  String get linkBadAddress =>
      'Openote non può aprire quell’indirizzo. Prova con uno come https://example.com.';

  @override
  String get linkNoCaret => 'Fai prima clic dove deve andare il link.';

  @override
  String get linkOneLine => 'Seleziona parole su una sola riga.';

  @override
  String get linkOnObject =>
      'I link vanno sulle parole, non su immagini, tabelle o schede.';

  @override
  String get linkOnMaths => 'I link non possono andare su un’equazione.';

  @override
  String get linkBrackets => 'Seleziona parole senza parentesi quadre.';

  @override
  String get linkNested =>
      'Seleziona parole senza formattazione o fai clic in un link per modificarlo.';

  @override
  String fileLinkTitle(String name) {
    return 'Aprire «$name»?';
  }

  @override
  String fileLinkFrom(String folder) {
    return 'Da $folder su questo dispositivo';
  }

  @override
  String fileLinkMissing(String name) {
    return '«$name» non è su questo dispositivo.';
  }

  @override
  String get fileLinkRuns => 'I link non possono aprire programmi o script.';

  @override
  String get fileLinkNetwork =>
      'Scegli qualcosa su questo dispositivo, non su una rete.';

  @override
  String get settingsKeepRunning => 'Resta attivo quando chiudo la finestra';

  @override
  String get settingsKeepRunningHint =>
      'Sincronizzazione e promemoria continuano.';

  @override
  String get backgroundTitle => 'Openote continua a sincronizzare';

  @override
  String get backgroundBody =>
      'Resta aperto in background così note e promemoria continuano a funzionare.';

  @override
  String get backgroundCloseCompletely => 'Chiudi del tutto';

  @override
  String get backgroundQuit => 'Esci';

  @override
  String get alertsTitle => 'Avvisi degli eventi';

  @override
  String get alertsIntro =>
      'Openote può avvisarti prima di un evento. Scegli quali tipi. Deduce il tipo dal nome dell’evento.';

  @override
  String get alertsPreset => 'Avvisami 10 minuti prima degli eventi';

  @override
  String get alertsAllOff => 'Disattiva tutti';

  @override
  String get alertsWhileRunning =>
      'Gli avvisi compaiono solo mentre Openote è aperto. Quelli persi aspettano qui.';

  @override
  String get alertsAtStart => 'All’inizio';

  @override
  String alertsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get eventKindLecture => 'Lezione';

  @override
  String get eventKindTutorial => 'Esercitazione';

  @override
  String get eventKindLab => 'Laboratorio / pratica';

  @override
  String get eventKindWorkshop => 'Workshop';

  @override
  String get eventKindSeminar => 'Seminario';

  @override
  String get eventKindExam => 'Esame / verifica';

  @override
  String get eventKindMeeting => 'Riunione';

  @override
  String get eventKindOther => 'Altro';

  @override
  String get commonOk => 'OK';

  @override
  String get saveProblemNotAddedShort => 'Impossibile aggiungere';

  @override
  String get saveProblemNotAdded =>
      'Impossibile salvare l’immagine o il file, quindi non è nel tuo quaderno. Controlla che il disco non sia pieno o di sola lettura, poi aggiungilo di nuovo.';

  @override
  String get saveProblemNotOnDriveShort => 'Non ancora su Drive';

  @override
  String get saveProblemNotRecordedShort => 'Salvato, ma non sincronizzato';

  @override
  String get saveProblemNotRecorded =>
      'Le tue note sono salvate, ma gli altri dispositivi e i backup potrebbero restare indietro. Non si perde nulla.\n\nControlla che il disco non sia pieno o di sola lettura e che l’app cloud abbia finito. Openote riprova a ogni salvataggio.';

  @override
  String get saveProblemPageShort => 'Pagina non salvata';

  @override
  String get saveProblemPage =>
      'Le modifiche sono ancora sullo schermo. Controlla che il disco non sia pieno e che nessun altro programma abbia aperto il quaderno. Openote riprova quando scrivi.\n\nSe chiudi Openote, resta aperto una volta. Se lo chiudi di nuovo, queste modifiche vanno perse.';

  @override
  String get saveProblemPicturesShort => 'Alcune immagini potrebbero mancare';

  @override
  String saveProblemPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count immagini o disegni non si trovano su questo dispositivo, quindi appaiono vuoti. Tornano se un altro dispositivo li sincronizza o se li aggiungi di nuovo.\n\nControlla che il disco non sia pieno o di sola lettura, poi riapri il quaderno.',
      one:
          '1 immagine o disegno non si trova su questo dispositivo, quindi appare vuoto. Torna se un altro dispositivo lo sincronizza o se lo aggiungi di nuovo.\n\nControlla che il disco non sia pieno o di sola lettura, poi riapri il quaderno.',
    );
    return '$_temp0';
  }

  @override
  String get saveProblemListLockedShort =>
      'L’elenco dei quaderni è di sola lettura';

  @override
  String get saveProblemNewerShort => 'Sola lettura. Aggiorna Openote';

  @override
  String get saveProblemNewer =>
      'Un Openote più recente ha modificato questo quaderno. Le tue note sono al sicuro, ma ciò che scrivi ora non viene conservato.\n\nAggiorna Openote per modificarlo.';

  @override
  String get saveProblemListShort => 'Elenco dei quaderni non salvato';

  @override
  String get saveProblemList =>
      'L’elenco dei quaderni e le impostazioni non sono salvati. Controlla il disco. Se chiudi Openote, resta aperto una volta.';

  @override
  String get mcpTitle => 'Accesso IA';

  @override
  String get mcpIntro =>
      'Lascia che un assistente IA come Claude legga e cerchi nelle tue note, ti interroghi e crei schede. Funziona solo su questo dispositivo mentre Openote è aperto. Annulla elimina tutto ciò che aggiunge.';

  @override
  String get mcpPasscodeNote =>
      'Gli assistenti IA non possono vedere né modificare nulla che abbia una password, anche se è sbloccato. Uno strumento che può aprire i file sul tuo dispositivo potrebbe comunque leggerlo.';

  @override
  String get mcpCouldNotStart => 'Impossibile avviare l’accesso IA.';

  @override
  String mcpReady(String lastUsed) {
    return 'Pronto. $lastUsed';
  }

  @override
  String get mcpNeverUsed =>
      'Nessun assistente IA l’ha usato da quando Openote è stato aperto.';

  @override
  String get mcpUsedJustNow => 'Usato da un assistente IA proprio ora.';

  @override
  String mcpUsedMinutesAgo(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Usato da un assistente IA $minutes minuti fa.',
      one: 'Usato da un assistente IA 1 minuto fa.',
    );
    return '$_temp0';
  }

  @override
  String mcpUsedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Usato da un assistente IA $hours ore fa.',
      one: 'Usato da un assistente IA 1 ora fa.',
    );
    return '$_temp0';
  }

  @override
  String get mcpUsedOverADay =>
      'Usato da un assistente IA più di un giorno fa.';

  @override
  String get mcpRestartHint =>
      'Se il tuo assistente IA è già aperto, riavvialo.';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name è configurato';
  }

  @override
  String mcpSetUpClient(String name) {
    return 'Configura $name';
  }

  @override
  String get mcpClaudeApp => 'App Claude';

  @override
  String get mcpChatGptApp => 'App ChatGPT';

  @override
  String get mcpWebsiteNote =>
      'I siti di ChatGPT e Gemini non possono collegarsi, perché non raggiungono il tuo dispositivo. Usa le loro app o gli strumenti a riga di comando.';

  @override
  String get mcpCopyAddress => 'Copia indirizzo';

  @override
  String get mcpCopyConfiguration => 'Copia configurazione';

  @override
  String get mcpOtherTools => 'Altri strumenti IA (avanzate)';

  @override
  String get mcpOtherToolsBody =>
      'Qualsiasi strumento che supporta MCP può collegarsi. La chiave è una password, quindi incollala solo in strumenti di cui ti fidi.';

  @override
  String mcpListening(String port) {
    return 'In ascolto sulla porta $port, solo su questo dispositivo.';
  }

  @override
  String get mcpNotListening => 'Non in ascolto.';

  @override
  String get mcpCliIntro =>
      'Per gli strumenti a riga di comando, esegui una volta:';

  @override
  String get mcpCopyCommand => 'Copia comando';

  @override
  String get mcpCopied =>
      'Copiato. Contiene una password, quindi incollalo solo nei tuoi strumenti.';

  @override
  String get mcpChatGptUnparsable =>
      'Il file di impostazioni di ChatGPT non è stato modificato. Copia la configurazione in Avanzate e aggiungila tu.';

  @override
  String get mcpSaveFailed => 'Impossibile salvare la connessione.';

  @override
  String get mcpChatGptSetUp => 'Configurato. Riavvia l’app ChatGPT.';

  @override
  String get mcpChatGptSavedOnly =>
      'Salvato. Si collegherà quando sarà installata l’app ChatGPT o Codex.';

  @override
  String mcpClientUnreadable(String name) {
    return 'Impossibile leggere il file di impostazioni di $name, quindi non è stato modificato. Usa i dati in Avanzate.';
  }

  @override
  String mcpClientSetUp(String name) {
    return 'Configurato. Riavvia $name se è aperto, poi prova «interrogami su quello che ho scritto questa settimana».';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return '$name non sembra installato. Si collegherà quando lo sarà.';
  }

  @override
  String get timeNow => 'ora';

  @override
  String timeMinutesShort(String n) {
    return '$n min';
  }

  @override
  String timeHoursShort(String n) {
    return '$n h';
  }

  @override
  String timeDaysShort(String n) {
    return '$n g';
  }

  @override
  String timeMonthsShort(String n) {
    return '$n mesi';
  }

  @override
  String timeYearsShort(String n) {
    return '$n a';
  }

  @override
  String get countdownToday => 'oggi';

  @override
  String get countdownTomorrow => 'domani';

  @override
  String get countdownYesterday => 'ieri';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni',
      one: '1 giorno',
    );
    return '$_temp0';
  }

  @override
  String countdownDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni fa',
      one: '1 giorno fa',
    );
    return '$_temp0';
  }

  @override
  String get countdownPassed => 'passato';

  @override
  String get monthsShort => 'gen,feb,mar,apr,mag,giu,lug,ago,set,ott,nov,dic';

  @override
  String dateDayMonth(String day, String month) {
    return '$day $month';
  }

  @override
  String dateDayMonthYear(String day, String month, String year) {
    return '$day $month $year';
  }

  @override
  String get gradeAgain => 'Di nuovo';

  @override
  String get gradeHard => 'Difficile';

  @override
  String get gradeGood => 'Bene';

  @override
  String get gradeEasy => 'Facile';

  @override
  String get deckThisPage => 'Questa pagina';

  @override
  String get deckThisSection => 'Questa sezione';

  @override
  String get deckWholeNotebook => 'Tutto il quaderno';

  @override
  String get studyAnkiText => 'Testo Anki';

  @override
  String studyExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count schede esportate. In Anki, scegli File ▸ Importa.',
      one: '1 scheda esportata. In Anki, scegli File ▸ Importa.',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => 'Reimpostare la pianificazione?';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page':
            'Ogni scheda di questa pagina torna nuova. Le tue note non cambiano.',
        'section':
            'Ogni scheda di questa sezione torna nuova. Le tue note non cambiano.',
        'other':
            'Ogni scheda dell’intero quaderno torna nuova. Le tue note non cambiano.',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => 'Reimposta';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count schede reimpostate.',
      one: '1 scheda reimpostata.',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => 'Termina';

  @override
  String get studyDeckActions => 'Altro';

  @override
  String get studyExportAnki => 'Esporta in Anki';

  @override
  String get studySetDeadline => 'Imposta il termine';

  @override
  String get studyChangeDeadline => 'Cambia il termine';

  @override
  String get studyRemoveDeadline => 'Rimuovi il termine';

  @override
  String get studyForgetSchedule => 'Reimposta la pianificazione';

  @override
  String get studyDue => 'da ripassare';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count schede',
      one: '1 scheda',
    );
    return '$_temp0';
  }

  @override
  String studyNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuove',
      one: '1 nuova',
    );
    return '$_temp0';
  }

  @override
  String get studyReview => 'Ripassa';

  @override
  String get studyAllCaughtUp => 'Tutto in pari.';

  @override
  String studyAllCaughtUpNext(String delay) {
    return 'Tutto in pari. Prossima scheda tra $delay.';
  }

  @override
  String get studyPracticeAll => 'Esercitati su tutte';

  @override
  String get studyPracticeNote =>
      'Esercitarsi non cambia la tua pianificazione.';

  @override
  String get studyThisSection => 'Ripassa questa sezione';

  @override
  String studyDeadlineWhen(String when) {
    return 'Termine $when';
  }

  @override
  String get studyKeepSchedule =>
      'Queste schede mantengono la loro pianificazione.';

  @override
  String get studyDeadlineGoodLuck =>
      'Tutte le schede viste. In bocca al lupo.';

  @override
  String studyDeadlineUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count che non hai ancora visto.',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return 'Tutte le $count viste. Continua così.';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '$count da imparare. $perDay al giorno bastano.';
  }

  @override
  String get studyDeadlineToday => 'Il termine è oggi';

  @override
  String get studySeen => 'Viste';

  @override
  String studyNOfM(String n, String total) {
    return '$n di $total';
  }

  @override
  String get studyAddDeadline => 'Aggiungi un termine';

  @override
  String studyReviewedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count studiate oggi',
      one: '1 studiata oggi',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingToday => 'Niente studiato oggi';

  @override
  String studyStreakAtRisk(String days) {
    return 'Serie di $days giorni. Ripassa oggi per mantenerla.';
  }

  @override
  String studyStreak(String days, String today) {
    return 'Serie di $days giorni · $today oggi';
  }

  @override
  String studyActivityTip(String days) {
    return 'Schede ripassate negli ultimi $days giorni';
  }

  @override
  String get studyDeck => 'Mazzo';

  @override
  String get studyNoCards => 'Ancora nessuna scheda.';

  @override
  String get studyRecipeQuestion =>
      'Etichetta una riga come Domanda. Rientra la risposta sotto.';

  @override
  String get studyRecipeDefinition =>
      'Etichetta una riga come Definizione, scritta come «termine — significato».';

  @override
  String get studyRecipeCloze =>
      'Oppure evidenzia parte di una riga etichettata per nasconderla.';

  @override
  String get studyCardsAreNotes =>
      'Modifica la nota e anche la sua scheda cambia.';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count schede ripassate.',
      one: '1 scheda ripassata.',
    );
    return '$_temp0';
  }

  @override
  String studyStillDue(String count) {
    return '$count ancora da ripassare in questo mazzo.';
  }

  @override
  String get studyNothingElseDue => 'Nient’altro da ripassare.';

  @override
  String studyNextCardIn(String delay) {
    return 'Prossima scheda tra $delay.';
  }

  @override
  String studyNeedAnotherLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meritano un’altra occhiata.',
      one: '1 merita un’altra occhiata.',
    );
    return '$_temp0';
  }

  @override
  String get studyDeadlineTodayDot => 'Il termine è oggi.';

  @override
  String studyUntilDeadline(String countdown) {
    return '$countdown al termine.';
  }

  @override
  String studyUntilDeadlineUnseen(String countdown, String count) {
    return '$countdown al termine · $count ancora da vedere.';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ripassa di nuovo quelle',
      one: 'Ripassa di nuovo quella',
    );
    return '$_temp0';
  }

  @override
  String get studyKeepGoing => 'Continua';

  @override
  String get studyPracticeBadge => 'Esercizio';

  @override
  String get studyShowAnswer => 'Mostra risposta';

  @override
  String get studyOpenNote => 'Apri nota';

  @override
  String get studyAnswerHidden => 'Risposta nascosta';

  @override
  String get studyAnswer => 'Risposta';

  @override
  String get cardQuestion => 'Domanda';

  @override
  String get cardAnswer => 'Risposta';

  @override
  String get cardNoQuestion => 'Ancora nessuna domanda';

  @override
  String get cardNoAnswer => 'Ancora nessuna risposta';

  @override
  String get cardTypeQuestion => 'Scrivi la domanda';

  @override
  String get cardTypeAnswer => 'Scrivi la risposta';

  @override
  String get cardEditSide => 'Modifica questo lato';

  @override
  String get studyFillBlank => 'Completa lo spazio';

  @override
  String studyDeadlineMenu(String when, String countdown) {
    return 'Termine $when · $countdown';
  }

  @override
  String get deadlineTitle => 'Termine';

  @override
  String deadlineTitleFor(String section) {
    return 'Termine: $section';
  }

  @override
  String deadlineRemoved(String date) {
    return 'Termine rimosso ($date).';
  }

  @override
  String get examUseDate => 'Usa questa data';

  @override
  String get examWhatTime => 'A che ora inizia?';

  @override
  String get examDate => 'Data';

  @override
  String get examAddTime => 'Aggiungi un orario di inizio';

  @override
  String get examStarts => 'Inizio';

  @override
  String get examNoTime => 'Nessun orario';

  @override
  String get examTimeOptional => 'Facoltativo.';

  @override
  String get examShownOnDay => 'Mostrato quel giorno.';

  @override
  String get examSet => 'Imposta';

  @override
  String get weekdaysShort => 'lun,mar,mer,gio,ven,sab,dom';

  @override
  String get weekdayInitials => 'L,M,M,G,V,S,D';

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
      other: 'tra $count giorni',
      one: 'tra 1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get agendaOverdue => 'In ritardo';

  @override
  String get agendaToday => 'Oggi';

  @override
  String get agendaTomorrow => 'Domani';

  @override
  String get agendaThisWeek => 'Questa settimana';

  @override
  String get agendaLater => 'Più avanti';

  @override
  String get agendaDone => 'Fatto';

  @override
  String get planShowList => 'Mostra elenco';

  @override
  String get planShowMonth => 'Mostra mese';

  @override
  String planRemindersAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count promemoria mentre eri via',
      one: '1 promemoria mentre eri via',
    );
    return '$_temp0';
  }

  @override
  String planRemindersHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count promemoria',
      one: 'Un promemoria',
    );
    return '$_temp0';
  }

  @override
  String get planDoneAll => 'Segna tutto come fatto';

  @override
  String planTimetableError(String error) {
    return 'Impossibile aggiornare il calendario, quindi è mostrata l’ultima copia. $error';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problemi del calendario',
      one: '1 problema del calendario',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => 'Mostra tutto';

  @override
  String get planNothingOnDay => 'Niente in questo giorno.';

  @override
  String get planDoneReminder => 'Segna come fatto';

  @override
  String get planEmptyHeadline => 'Ancora niente con una data.';

  @override
  String get planEmptyBody =>
      'Qui compaiono termini, promemoria ed eventi del calendario.';

  @override
  String get planAddReminder => 'Aggiungi promemoria';

  @override
  String get planSubscribe => 'Aggiungi calendario';

  @override
  String get planAddDate => 'Aggiungi data';

  @override
  String get planMenuReminder => 'Promemoria';

  @override
  String get planMenuDeadline => 'Termine';

  @override
  String get planMenuTask => 'Scadenza in questa pagina';

  @override
  String get planSettings => 'Impostazioni del planner';

  @override
  String get planChangeTimetable => 'Cambia calendario';

  @override
  String get planRemoveTimetable => 'Rimuovi calendario';

  @override
  String get planTimetable => 'Calendario';

  @override
  String planRefreshError(String name, String error) {
    return '$name: $error. Aggiorna';
  }

  @override
  String planRefresh(String name) {
    return 'Aggiorna $name';
  }

  @override
  String planRefreshUpdated(String name, String when) {
    return 'Aggiorna $name (aggiornato $when)';
  }

  @override
  String get planMoveToday => 'Sposta a oggi';

  @override
  String get planMoveTomorrow => 'Sposta a domani';

  @override
  String get planMoveWeek => 'Sposta di una settimana';

  @override
  String get planDeleteReminder => 'Elimina promemoria';

  @override
  String get planClearDate => 'Togli data';

  @override
  String get planReadOnly => 'Dal tuo calendario. Sola lettura.';

  @override
  String get planWhichSection => 'Quale sezione?';

  @override
  String get planTagFirst => 'Etichetta prima una riga di questa pagina.';

  @override
  String get planWhichLine => 'Quale riga riceve la scadenza?';

  @override
  String get planEmptyLine => 'Riga vuota';

  @override
  String get planDueDate => 'Scadenza';

  @override
  String planReminderSet(String time, String when) {
    return 'Promemoria alle $time $when.';
  }

  @override
  String get planTimetableAdded => 'Calendario aggiunto.';

  @override
  String planCouldNotLoad(String error) {
    return 'Impossibile caricare quel calendario. $error';
  }

  @override
  String get planAboutCalendar => 'Problemi del calendario';

  @override
  String get planAboutCalendarBody =>
      'Queste parti non si sono potute leggere con precisione. Gli orari sono nel fuso orario di questo dispositivo.';

  @override
  String get planPickDate => 'Scegli data';

  @override
  String get planSnooze => 'Posticipa';

  @override
  String get planSnooze10 => '10 minuti';

  @override
  String get planSnoozeHour => '1 ora';

  @override
  String get planSnooze3Hours => '3 ore';

  @override
  String get planSnoozeTomorrow => 'Domani';

  @override
  String get planRemindMe => 'Ricordamelo';

  @override
  String get planReminderHint => 'Riprendere la dimostrazione del 2.7';

  @override
  String get planIn30 => 'Tra 30 min';

  @override
  String get planInHour => 'Tra 1 ora';

  @override
  String get planThisEvening => 'Stasera';

  @override
  String get planTomorrowMorning => 'Domani mattina';

  @override
  String get planNudgeNote =>
      'I promemoria compaiono mentre Openote è aperto. Uno perso ti aspetta.';

  @override
  String get planSubscribeBody =>
      'Incolla l’indirizzo privato del tuo calendario, da Google Calendar, Outlook, Calendario di Apple o un altro. Di solito finisce con .ics. Non serve accedere.';

  @override
  String get planReadOnlyNote =>
      'Openote legge soltanto il tuo calendario. Non lo modifica mai.';

  @override
  String get planSubscribeButton => 'Aggiungi';

  @override
  String get planNow => 'Ora';

  @override
  String get planNext => 'Poi';

  @override
  String get planThen => 'Dopo';

  @override
  String get planUntitledEvent => 'Evento senza titolo';

  @override
  String planJoin(String provider) {
    return 'Partecipa su $provider';
  }

  @override
  String planInMinutes(String minutes) {
    return 'tra $minutes min';
  }

  @override
  String planAtTime(String time) {
    return 'alle $time';
  }

  @override
  String planUntil(String time) {
    return 'fino alle $time';
  }

  @override
  String planCouldNotOpenLink(String url) {
    return 'Impossibile aprire quel link: $url';
  }

  @override
  String get planPrevMonth => 'Mese precedente';

  @override
  String get planNextMonth => 'Mese successivo';

  @override
  String alertWaiting(String count) {
    return '$count in attesa';
  }

  @override
  String alertWaitingMore(String count, String hidden) {
    return '$count in attesa · altri $hidden sotto';
  }

  @override
  String alertWhileAway(String count) {
    return '$count mentre eri via';
  }

  @override
  String get alertDismissAll => 'Chiudi tutto';

  @override
  String get alertDismiss => 'Chiudi';

  @override
  String get alertStartingNow => 'inizia ora';

  @override
  String alertInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tra $count minuti',
      one: 'tra 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String alertWasDue(String time) {
    return 'Era previsto alle $time';
  }

  @override
  String get runWarningTitle => 'Eseguire questo codice?';

  @override
  String get runWarningBody =>
      'Il codice viene eseguito sul tuo dispositivo e Openote non può isolarlo del tutto. Esegui solo codice di cui ti fidi.';

  @override
  String get runWarningRun => 'Esegui';

  @override
  String get runWarningDontRun => 'Non eseguire';

  @override
  String get runWarningDontShow => 'Non mostrare più';

  @override
  String get studyGettingReady => 'Preparazione delle schede…';

  @override
  String get studyGettingReadyNote =>
      'Succede una volta sola e richiede un attimo.';

  @override
  String get agoJustNow => 'proprio ora';

  @override
  String agoSeconds(int n) {
    return '$n s fa';
  }

  @override
  String agoMinutes(int n) {
    return '$n min fa';
  }

  @override
  String agoHours(int n) {
    return '$n h fa';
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
    return 'Quaderno spostato in $path. Aprilo da lì sugli altri dispositivi.';
  }

  @override
  String get syncMovedTitle => 'Ancora un passaggio';

  @override
  String syncMovedBody(String folder) {
    return 'Il tuo quaderno ora è in $folder.';
  }

  @override
  String get syncOpenFolder => 'Apri cartella';

  @override
  String syncCouldNotOpen(String path) {
    return 'Impossibile aprire $path.';
  }

  @override
  String get syncPickerConfirm => 'Sincronizza qui';

  @override
  String get syncPhonePickerFailed =>
      'Impossibile aprire il selettore di cartelle.';

  @override
  String get syncStarting => 'Avvio…';

  @override
  String get syncDriveDone => 'Aggiunto a Google Drive.';

  @override
  String get syncDriveKeepTitle => 'Tieni in Google Drive';

  @override
  String get syncDriveKeepBody =>
      'Scegli una cartella in Google Drive e tocca «Usa questa cartella». Poi potrai aprire il quaderno sugli altri dispositivi. Non serve accedere.';

  @override
  String get syncWorking => 'In corso…';

  @override
  String get syncNotOnDriveYet => 'Non ancora su Drive';

  @override
  String get syncInGoogleDrive => 'In Google Drive';

  @override
  String get syncDriveFailedBody =>
      'Le modifiche sono al sicuro su questo dispositivo. Verranno inviate quando Drive sarà raggiungibile.';

  @override
  String get syncCheckingDrive => 'Controllo di Drive…';

  @override
  String syncDriveAllIn(String when) {
    return 'Aggiornato. Controllato $when.';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivi l’hanno modificato nell’ultimo mese.',
      one: '1 dispositivo l’ha modificato nell’ultimo mese.',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusBackedUp => 'Con backup';

  @override
  String syncTipSyncedWith(String where) {
    return 'Sincronizzato con $where';
  }

  @override
  String syncTipSyncedDelayed(String where) {
    return 'Sincronizzato con $where un minuto dopo che smetti di scrivere';
  }

  @override
  String syncDevicesEditedTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivi l’hanno modificato nell’ultimo mese',
      one: '1 dispositivo l’ha modificato nell’ultimo mese',
    );
    return '$_temp0';
  }

  @override
  String get syncTipOpenElsewhere =>
      'Aprilo su un altro dispositivo per sincronizzare';

  @override
  String get syncTipBackedUp => 'Con backup, ma non sincronizzato';

  @override
  String get syncTipLocal =>
      'Solo su questo dispositivo. Mettilo in una cartella cloud per usarlo sugli altri dispositivi.';

  @override
  String syncTipAlsoCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copiato anche in $count posizioni',
      one: 'Copiato anche in 1 posizione',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      'Per aprirlo su un altro dispositivo, usa lì Apri da cartella.';

  @override
  String get syncCheckDriveNow => 'Controlla ora';

  @override
  String get driveOpenFirst => 'Apri prima questo quaderno.';

  @override
  String get driveAlready => 'Questo quaderno è già in Google Drive.';

  @override
  String get driveSaving => 'Salvataggio delle modifiche…';

  @override
  String get driveChecking => 'Controllo della cartella…';

  @override
  String get driveCreating => 'Creazione della cartella…';

  @override
  String get driveSendingNotes => 'Invio delle note…';

  @override
  String driveSendingPicture(int done, int total) {
    return 'Invio dell’immagine $done di $total…';
  }

  @override
  String get driveFolderIsNotebook =>
      'Quella cartella è un quaderno. Scegli la cartella che la contiene o un’altra.';

  @override
  String get driveTooMany =>
      'Quella cartella ha troppi quaderni con questo nome. Scegline un’altra.';

  @override
  String get driveAddFailed =>
      'Impossibile aggiungere il quaderno a quella cartella. Controlla di essere online e di aver consentito l’accesso, poi riprova.';

  @override
  String get syncBackUpHere => 'Backup qui';

  @override
  String get syncMirrorHere => 'Copia speculare qui';

  @override
  String get syncNoCloudFolders =>
      'Nessuna cartella cloud trovata. Installa un’app cloud, come Google Drive o OneDrive, oppure scegli Altra cartella.';

  @override
  String get syncGitTitle => 'Sincronizza con git';

  @override
  String get syncAutoPull => 'Ricevi le modifiche automaticamente';

  @override
  String get syncAutoPullHint =>
      'Porta qui le modifiche dagli altri dispositivi';

  @override
  String get syncNoChanges => 'Ancora nessuna modifica.';

  @override
  String syncLastChangeSeen(String when) {
    return 'Ultima modifica $when.';
  }

  @override
  String get syncNotWatching => 'Le modifiche non vengono controllate.';

  @override
  String get syncWatchingAfterSave =>
      'Il controllo inizia dopo il primo salvataggio.';

  @override
  String get syncWatchFailed =>
      'Impossibile controllare le modifiche nella cartella.';

  @override
  String syncWorkingFileTitle(String folder) {
    return 'Il file di lavoro è in $folder';
  }

  @override
  String get syncWorkingFileBody =>
      'Sincronizzare questo file può danneggiare il quaderno. Spostarlo su questo dispositivo è sicuro e le note continuano a sincronizzarsi.';

  @override
  String get syncMoveWorkingFileOut => 'Sposta file di lavoro';

  @override
  String get syncWorkingFileDetails =>
      'Il contenitore è un database SQLite in modalità WAL. I file accessori -wal e -shm vengono replicati separatamente dal file principale, quindi un client che li copia non allineati può produrre un database lacerato che supera comunque PRAGMA integrity_check (ADR-0006 §2). Lo spostamento copia il file nel tuo spazio di lavoro, esegue prima il checkpoint del WAL, confronta lo SHA-256 delle due copie e solo dopo elimina l’originale e i suoi accessori. La cartella .onotebook non viene toccata.';

  @override
  String get syncWorkingFileMoved =>
      'File di lavoro spostato su questo dispositivo.';

  @override
  String syncInYourFolder(String folder) {
    return 'In $folder';
  }

  @override
  String get syncNoOtherDevice =>
      'Per usarlo su un altro dispositivo, aprilo lì dalla stessa cartella.';

  @override
  String get syncMoveElsewhere => 'Sposta altrove';

  @override
  String get syncBackup => 'Backup';

  @override
  String get syncMirror => 'Copia speculare';

  @override
  String syncMirrorUnreachable(String reason) {
    return 'L’ultima copia non è riuscita. $reason';
  }

  @override
  String get syncRemoveCopy => 'Smetti di copiare qui';

  @override
  String get syncAddMirror => 'Aggiungi mirror';

  @override
  String get syncAddBackup => 'Aggiungi backup';

  @override
  String syncCopiedTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copiato in $count posti.',
      one: 'Copiato in 1 posto.',
    );
    return '$_temp0';
  }

  @override
  String syncCopiesUnreachable(int bad, int total) {
    return 'Impossibile copiare in $bad posizioni su $total. Vedi l’elenco sopra.';
  }

  @override
  String get syncRunNow => 'Copia ora';

  @override
  String get syncUse => 'Usa';

  @override
  String get syncMeasuring => 'Misurazione…';

  @override
  String get syncCouldNotTidy => 'Impossibile liberare spazio.';

  @override
  String get syncStorageUndo => 'Annulla l’aggiornamento dell’archiviazione';

  @override
  String get syncStorageUpdate => 'Aggiorna l’archiviazione';

  @override
  String get syncStorageUpdated => 'Archiviazione aggiornata.';

  @override
  String get syncStorageReverted =>
      'Aggiornamento dell’archiviazione annullato.';

  @override
  String get syncUpdateTitle => 'Aggiornare l’archiviazione?';

  @override
  String get syncUpdateBody =>
      'Il file di lavoro viene spostato in un posto nascosto su questo dispositivo. Se la cartella del quaderno non contiene tutto, non cambia nulla.\n\nPagine, file, cestino, sincronizzazione, backup e versioni precedenti restano come sono.\n\nLe vecchie copie di ogni pagina ogni dieci minuti vengono eliminate per sempre. Il resto si può annullare qui.';

  @override
  String get syncUpdateIt => 'Aggiorna';

  @override
  String get syncUndoTitle => 'Annullare l’aggiornamento dell’archiviazione?';

  @override
  String get syncUndoBody =>
      'Il file di lavoro torna dove lo cercano le versioni precedenti di Openote. Le tue note non cambiano.\n\nLe copie delle pagine eliminate non possono tornare.';

  @override
  String get syncPutBack => 'Annulla l’aggiornamento';

  @override
  String get syncNotCreatedYet => 'Non ancora creato';

  @override
  String get syncThisComputer => 'questo dispositivo';

  @override
  String get syncLookingThroughNotes => 'Controllo dei video…';

  @override
  String get syncVideosAllUsed => 'Nessun video inutilizzato.';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count video inutilizzati',
      one: '1 video inutilizzato',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      'I video ancora in uso da qualche parte vengono conservati, come quelli aggiunti nell’ultimo mese. Non si può annullare.';

  @override
  String syncFreed(String size) {
    return '$size liberati.';
  }

  @override
  String get syncDeleteVideos => 'Elimina video';

  @override
  String get syncLooking => 'Controllo dei file…';

  @override
  String get syncNoLeftovers => 'Nessun file inutilizzato.';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file inutilizzati',
      one: '1 file inutilizzato',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => 'cartella cloud';

  @override
  String get syncLeftoversCaveat =>
      'I file in una cartella cloud vengono conservati, perché un altro dispositivo potrebbe usarli.';

  @override
  String get syncDeleteLeftovers => 'Elimina file';

  @override
  String get syncGitPublicKey =>
      'È una chiave pubblica. Scegli il file senza «.pub» alla fine.';

  @override
  String get syncGitMissing => 'Installa git da git-scm.com per usarlo.';

  @override
  String get syncGitIntro =>
      'Invia le tue note a un repository git mentre lavori.';

  @override
  String get syncGitSwitch => 'Sincronizza con git';

  @override
  String get syncGitOrExisting => 'oppure usa il tuo';

  @override
  String get syncGitRemoteLabel => 'Indirizzo remoto';

  @override
  String get syncGitRemoteHelper =>
      'Lascia vuoto per tenere la cronologia solo su questo dispositivo';

  @override
  String get syncGitUsualKey => 'Chiave abituale';

  @override
  String get syncGitOtherKey => 'Scegli chiave';

  @override
  String get syncGitChange => 'Cambia';

  @override
  String get syncGitUsualKeyBack => 'Usa la chiave abituale';

  @override
  String get syncGitKeyNote =>
      'Serve solo se questo server usa un’altra chiave.';

  @override
  String get syncGitSyncing => 'Sincronizzazione…';

  @override
  String get syncGitSyncNow => 'Sincronizza ora';

  @override
  String syncGitSignedIn(String login) {
    return 'Accesso eseguito come $login. Il token resta nell’archivio password di questo dispositivo e viene inviato solo a GitHub.';
  }

  @override
  String get syncGitNoPassword =>
      'Openote usa l’accesso git già presente su questo dispositivo.';

  @override
  String get syncGhTitle => 'Metti questo quaderno su GitHub';

  @override
  String get syncGhIntro =>
      'Openote può creare il repository per te. Prima crea un token su GitHub.';

  @override
  String syncGhNoBrowser(String url) {
    return 'Impossibile aprire il browser. Vai su $url per creare un token.';
  }

  @override
  String get syncGhConnect => 'Collega GitHub';

  @override
  String get syncGhPasteSteps =>
      'In fondo alla pagina, premi «Generate token», poi incolla qui il token. Chiede solo l’accesso «repo».';

  @override
  String get syncGhPasteLabel => 'Token';

  @override
  String get syncGhChecking => 'Verifica…';

  @override
  String get syncGhConnectButton => 'Collega';

  @override
  String get syncGhRepoName => 'Nome del repository';

  @override
  String get syncGhPrivate => 'Privato';

  @override
  String get syncGhPrivateYes => 'Solo tu puoi vederlo';

  @override
  String get syncGhPublicWarn =>
      'Chiunque su internet può leggere queste note.';

  @override
  String get syncGhCreate => 'Crea repository';

  @override
  String get syncGhSignOut => 'Esci';

  @override
  String get gitPasteToken => 'Incolla il tuo token GitHub.';

  @override
  String get gitTokenRejected =>
      'GitHub non ha accettato il token. Controlla che sia completo e non scaduto.';

  @override
  String get gitTokenNotSaved =>
      'Impossibile salvare il token nell’archivio password di questo dispositivo, quindi non hai eseguito l’accesso.';

  @override
  String get gitTokenNotSavedLinux =>
      'Di solito basta installare «libsecret-tools».';

  @override
  String get gitTokenNoCreate =>
      'Quel token non può creare repository. Serve l’accesso «repo».';

  @override
  String get gitConnectFirst => 'Collega prima GitHub.';

  @override
  String get gitOpenFirst => 'Apri prima un quaderno.';

  @override
  String get gitCreating => 'Creazione del repository…';

  @override
  String gitSending(String name) {
    return 'Invio a $name…';
  }

  @override
  String gitSent(String name) {
    return 'Inviato a $name.';
  }

  @override
  String gitCreatedNotSent(String name, String reason) {
    return '$name è stato creato, ma non è stato possibile inviare le note. Premi Sincronizza ora. $reason';
  }

  @override
  String gitCreateFailed(String reason) {
    return 'Impossibile creare il repository. $reason';
  }

  @override
  String get gitNameTaken => 'Quel nome è già in uso. Scegline un altro.';

  @override
  String gitUnreachable(String reason) {
    return 'Impossibile raggiungere GitHub. $reason';
  }

  @override
  String get gitBadReply => 'Impossibile leggere la risposta di GitHub.';

  @override
  String gitRefused(String reason) {
    return 'GitHub ha rifiutato questi dati. $reason';
  }

  @override
  String gitHubError(int code, String reason) {
    return 'Errore GitHub $code. $reason';
  }

  @override
  String gitSyncFailed(String reason) {
    return 'Sincronizzazione non riuscita. $reason';
  }

  @override
  String get gitTokenExpired =>
      'GitHub ha rifiutato il token di questo dispositivo. Ricollega GitHub in Quaderni ▸ Avanzate.';

  @override
  String get gitNeedsToken =>
      'Per inviare le modifiche, collega GitHub su questo dispositivo in Quaderni ▸ Avanzate.';

  @override
  String gitRepoDescription(String title) {
    return 'Quaderno di Openote: $title';
  }

  @override
  String get joinGitTitle => 'Apri da git';

  @override
  String get joinGitBody =>
      'Incolla l’indirizzo del repository di un quaderno di Openote. Da quel momento resta sincronizzato.';

  @override
  String get joinGitAddress => 'Indirizzo del repository';

  @override
  String joinGitSignedIn(String login) {
    return 'Accesso eseguito come $login.';
  }

  @override
  String get joinGitNeedsAccount =>
      'Per un repository privato, collega prima GitHub in Quaderni ▸ Avanzate.';

  @override
  String get joinGitDownloading => 'Download in corso…';

  @override
  String get joinGitPasteAddress => 'Incolla l’indirizzo di un repository.';

  @override
  String get joinGitNotNotebook =>
      'Quel repository non è un quaderno di Openote.';

  @override
  String get joinGitNeedsSignIn =>
      'Quel repository richiede l’accesso. Collega GitHub e riprova.';

  @override
  String get joinGitNotFound =>
      'Repository non trovato. Controlla l’indirizzo e l’account con cui hai eseguito l’accesso.';

  @override
  String get joinGitUnreachable =>
      'Impossibile raggiungere quell’indirizzo. Controlla la connessione.';

  @override
  String joinGitFetchFailed(String reason) {
    return 'Impossibile scaricarlo. $reason';
  }

  @override
  String get syncNameSaveFailed => 'Impossibile salvare il nome.';

  @override
  String get deviceWindows => 'Dispositivo Windows';

  @override
  String get deviceLinux => 'Dispositivo Linux';

  @override
  String get deviceAndroid => 'Dispositivo Android';

  @override
  String get deviceApple => 'iPhone o iPad';

  @override
  String get deviceOther => 'Altro dispositivo';

  @override
  String get syncNameLabel => 'Nome del dispositivo';

  @override
  String get syncNameNote =>
      'Chi condivide un quaderno vede questo nome accanto alle tue modifiche.';

  @override
  String get cloudCaveatGoogleDrive =>
      'Fai clic destro sulla cartella del quaderno ▸ «Accesso offline» ▸ «Disponibile offline», così le note si aprono più velocemente e anche senza connessione.';

  @override
  String get cloudCaveatGoogleDriveMac =>
      'Fai clic destro sulla cartella del quaderno ▸ «Disponibile offline», così le note si aprono più velocemente e anche senza connessione.';

  @override
  String get cloudCaveatOneDrive =>
      'Fai clic destro sulla cartella del quaderno ▸ «Conserva sempre su questo dispositivo», così le note si aprono più velocemente e anche senza connessione.';

  @override
  String get cloudCaveatOneDriveMac =>
      'Fai clic destro sulla cartella del quaderno ▸ «Mantieni sempre su questo dispositivo», così le note si aprono più velocemente e anche senza connessione.';

  @override
  String get cloudCaveatICloud =>
      'Tieni premuto Ctrl e fai clic sulla cartella del quaderno ▸ «Conserva scaricati», così le note si aprono più velocemente e anche senza connessione.';

  @override
  String get cloudCaveatDropbox =>
      'Fai clic destro sulla cartella del quaderno ▸ «Rendi disponibile offline», così le note si aprono più velocemente e anche senza connessione.';

  @override
  String cloudCaveatOther(String service) {
    return 'In $service, tieni la cartella del quaderno disponibile offline, così le note si aprono più velocemente e anche senza connessione.';
  }

  @override
  String get nbdDifferentFolder => 'Altra cartella';

  @override
  String get nbdMoveFolder => 'Sposta in cartella';

  @override
  String get nbdBackups => 'Backup';

  @override
  String get nbdAdvanced => 'Avanzate';

  @override
  String get nbdGitOpenFirst => 'Apri questo quaderno per configurare git.';

  @override
  String get nbdOnlyHereHint =>
      'Mettilo in una cartella cloud per usarlo sugli altri dispositivi.';

  @override
  String nbdDuplicateFailed(String reason) {
    return 'Impossibile duplicare il quaderno. $reason';
  }

  @override
  String get nbdYourCloud => 'cloud';

  @override
  String nbdRemoveBody(String service) {
    return 'Resta in $service e sugli altri dispositivi. Riaprilo da «Trovati nel tuo cloud».';
  }

  @override
  String get nbRemoveElsewhereBody => 'Resta sugli altri dispositivi.';

  @override
  String get nbdOnlyNotebook =>
      'Questo è il tuo unico quaderno. Aggiungine prima un altro.';

  @override
  String get nbdRefuseUnsaved =>
      'Impossibile salvare le ultime modifiche, quindi il quaderno non è stato rimosso.';

  @override
  String nbdRefuseUnsent(String service) {
    return 'Le ultime modifiche non sono ancora in $service, quindi il quaderno non è stato rimosso. Riprova quando sei online.';
  }

  @override
  String get nbdRefuseNotCloud =>
      'Il quaderno non è stato rimosso. Non è in una cartella cloud, quindi non potresti riaprirlo.';

  @override
  String nbdBinTitle(String title) {
    return 'Spostare «$title» nel cestino?';
  }

  @override
  String nbdBinBody(int days) {
    return 'Puoi ripristinarlo per $days giorni.';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return 'Va nel cestino di questo dispositivo per $days giorni. Resta in $service e sugli altri dispositivi, a meno che tu non lo elimini ovunque.';
  }

  @override
  String get nbdHide => 'Nascondi dalla barra laterale';

  @override
  String get nbdShow => 'Mostra nella barra laterale';

  @override
  String nbdColour(String name) {
    return 'Colore: $name';
  }

  @override
  String get colourCoral => 'Corallo';

  @override
  String get colourBrass => 'Ottone';

  @override
  String get colourLime => 'Lime';

  @override
  String get colourFern => 'Felce';

  @override
  String get colourSky => 'Cielo';

  @override
  String get colourInk => 'Inchiostro';

  @override
  String get colourOrchid => 'Orchidea';

  @override
  String get colourRose => 'Rosa';

  @override
  String get nbmOnThisComputer => 'Su questo dispositivo';

  @override
  String get nbmFound => 'Trovati nel tuo cloud';

  @override
  String get nbmWhereLooks => 'Dove cerca Openote';

  @override
  String get nbmLooksIntro =>
      'Openote cerca solo nelle cartelle spuntate. Togliere la spunta non cambia nulla al loro interno.';

  @override
  String get nbmAddFolder => 'Aggiungi cartella';

  @override
  String get nbmThisComputerOnly => 'Solo questo dispositivo';

  @override
  String get nbmCheck => 'Controlla i quaderni';

  @override
  String get nbmImport => 'Importa';

  @override
  String get nbmAdd => 'Aggiungi quaderno';

  @override
  String get nbmNewEmpty => 'Nuovo quaderno';

  @override
  String get nbmKeepLargest => 'Il più grande';

  @override
  String get nbmOpenNow => 'Aperto ora';

  @override
  String get settingsNotebooks => 'Quaderni e sincronizzazione';

  @override
  String get settingsNotebooksHint =>
      'Dove si trova ogni quaderno e come si sincronizza.';

  @override
  String get navNotebooksHeader => 'Quaderni';

  @override
  String navFoldNotebook(String name) {
    return 'Comprimi $name';
  }

  @override
  String navUnfoldNotebook(String name) {
    return 'Espandi $name';
  }

  @override
  String get navNotebookSynced => 'Sincronizzato';

  @override
  String get navNotebookMenu => 'Menu del quaderno';

  @override
  String get navNotebooksPlace => 'Gestisci';

  @override
  String get navRevealHidden => 'Mostra i quaderni nascosti';

  @override
  String get navTuckHidden => 'Nascondili di nuovo';

  @override
  String get navHidePages => 'Nascondi barra laterale';

  @override
  String get navShowPages => 'Mostra pagine';

  @override
  String get nbmDragToReorder => 'Trascina per riordinare';

  @override
  String get nbdSpaceTitle => 'File e spazio';

  @override
  String nbdSpaceTotal(String size) {
    return '$size in totale';
  }

  @override
  String get nbdPartVideos => 'Video';

  @override
  String get nbdPartChanges => 'Modifiche';

  @override
  String get nbdPartPages => 'Pagine';

  @override
  String get nbdSpaceKeep =>
      'Non eliminare questi file a mano. Il quaderno può danneggiarsi e potresti perdere delle note.';

  @override
  String nbdHalfSynced(String folder) {
    return 'Solo una parte di questo quaderno è in $folder, quindi non si sincronizza. Spostalo in un’altra cartella.';
  }

  @override
  String get nbdTidyUp => 'Riordina';

  @override
  String get nbdServerHeading => 'Il tuo server';

  @override
  String get nbdOwnServer =>
      'Punta Syncthing, Nextcloud o rsync sulla cartella del quaderno. Va bene qualsiasi cosa copi file.';

  @override
  String get nbdLocations => 'Percorsi';

  @override
  String get nbdLocFile => 'File di lavoro';

  @override
  String get nbdLocFolder => 'Cartella del quaderno';

  @override
  String get nbdStorageHeading => 'Archiviazione';

  @override
  String get expTitle => 'Esporta';

  @override
  String get expScopePage => 'Pagina';

  @override
  String get expScopeSection => 'Sezione';

  @override
  String get expScopeGroup => 'Gruppo';

  @override
  String get expScopeNotebook => 'Quaderno';

  @override
  String expWholePageGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Questa pagina e le sue $count sottopagine',
      one: 'Questa pagina e la sua sottopagina',
    );
    return '$_temp0';
  }

  @override
  String expPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine',
      one: '1 pagina',
      zero: 'Nessuna pagina',
    );
    return '$_temp0';
  }

  @override
  String get expNow => 'Una copia così com’è adesso.';

  @override
  String get expPdf => 'PDF';

  @override
  String get expPdfLine => 'Un unico documento, pagine in ordine.';

  @override
  String get expMd => 'Markdown';

  @override
  String get expMdLine =>
      'File semplici in uno zip. Senza scrittura a mano né disegni.';

  @override
  String get expOpenote => 'File Openote';

  @override
  String get expOpenoteLine =>
      'Si apre come un nuovo quaderno in Openote. Non manca niente.';

  @override
  String get expMore => 'Altri formati per una pagina';

  @override
  String get expSave => 'Salva come';

  @override
  String get expNothing => 'Niente da esportare.';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine bloccate sono escluse.',
      one: '1 pagina bloccata è esclusa.',
    );
    return '$_temp0';
  }

  @override
  String get expMissing =>
      'Alcuni file non sono ancora arrivati dal cloud, quindi la copia non li contiene.';

  @override
  String expWorking(int done, int total) {
    return 'Esportazione della pagina $done di $total…';
  }

  @override
  String get navMenuExport => 'Esporta';

  @override
  String get nbmOpenCopy => 'Apri file Openote';

  @override
  String copyArrived(String title) {
    return '«$title» è stato aperto come nuovo quaderno.';
  }

  @override
  String get copyUnreadable =>
      'Non è un file Openote, oppure è danneggiato. Non è stato aggiunto niente.';

  @override
  String get copyNewer =>
      'Quel file è stato creato da un Openote più recente. Aggiorna Openote per aprirlo.';

  @override
  String get copyEmpty =>
      'Quel file non ha pagine. Non è stato aggiunto nulla.';

  @override
  String get nbdFreeUp => 'Libera spazio';

  @override
  String get nbdFreeingUp => 'Sto liberando spazio…';

  @override
  String get nbdFreeUpTitle => 'Liberare spazio?';

  @override
  String get nbdFreeUpBody =>
      'Questo rende più piccolo il file di lavoro. Sulle tue pagine non cambia nulla.\n\nOpenote controlla prima che ogni immagine sia al sicuro nella cartella del quaderno.\n\nPoi elenca i video e i file inutilizzati tra cui scegliere.';

  @override
  String get nbdFreeUpNothing => 'Niente da liberare.';

  @override
  String dropMoveToNotebook(String notebook) {
    return 'Sposta in «$notebook»';
  }

  @override
  String navMoveDone(String name, String notebook) {
    return '«$name» è stato spostato in «$notebook». Una copia è nel cestino del vecchio quaderno.';
  }

  @override
  String navMoveUnreadable(String name) {
    return 'Impossibile spostare «$name» perché alcuni suoi file non si possono leggere. Non è cambiato nulla.';
  }

  @override
  String get navMoveReadOnly =>
      'Impossibile spostare. Uno di questi quaderni è stato creato con un Openote più recente. Aggiorna Openote e riprova.';

  @override
  String navMoveAlreadyThere(String name) {
    return 'Impossibile spostare «$name». Quel quaderno ne ha già una copia.';
  }

  @override
  String navMoveFailed(String name) {
    return 'Impossibile spostare «$name». È ancora dov’era.';
  }

  @override
  String dropMoveToEndOfNotebook(String notebook) {
    return 'Sposta alla fine di «$notebook»';
  }

  @override
  String expSizeAbout(String size) {
    return 'Circa $size una volta salvato';
  }

  @override
  String get expMdFolder => 'Salva come cartella di file invece di uno zip';

  @override
  String get nbdPartVideosTip => 'Video e registrazioni';

  @override
  String get nbdPartChangesTip =>
      'Ogni modifica, conservata per cronologia e sincronizzazione';

  @override
  String get nbdPartPagesTip => 'Le tue pagine, pronte da aprire';

  @override
  String get syncAddMirrorTip => 'Una copia aggiornata in un altro posto';

  @override
  String get syncAddBackupTip => 'Copie datate, più ravvicinate quelle recenti';

  @override
  String backupEveryMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ogni $count minuti',
      one: 'Ogni minuto',
    );
    return '$_temp0';
  }

  @override
  String backupEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ogni $count ore',
      one: 'Ogni ora',
    );
    return '$_temp0';
  }

  @override
  String backupEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ogni $count giorni',
      one: 'Ogni giorno',
    );
    return '$_temp0';
  }

  @override
  String backupEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ogni $count settimane',
      one: 'Ogni settimana',
    );
    return '$_temp0';
  }

  @override
  String backupKeepCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Conserva $count copie',
      one: 'Conserva 1 copia',
    );
    return '$_temp0';
  }

  @override
  String binBackupsGoToo(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Anche i suoi $count backup in $folder vengono eliminati.',
      one: 'Anche il suo backup in $folder viene eliminato.',
    );
    return '$_temp0';
  }

  @override
  String get binBackupsStay =>
      'Anche i suoi backup su questo dispositivo restano.';

  @override
  String get binEmptyBackupsToo =>
      'Vengono eliminati anche i backup dei quaderni che contiene.';

  @override
  String get versionsTitle => 'Versioni precedenti';

  @override
  String versionsOf(String name) {
    return '«$name»';
  }

  @override
  String get versionsNow => 'Ora';

  @override
  String get versionsNowBody =>
      'Ecco com’è ora. Scegli un momento precedente per confrontare.';

  @override
  String get versionsYesterday => 'Ieri';

  @override
  String versionsWhen(String day, String time) {
    return '$day, $time';
  }

  @override
  String versionsTimeRange(String start, String end) {
    return 'dalle $start alle $end';
  }

  @override
  String get versionsPageMade => 'Pagina creata';

  @override
  String get versionsSectionMade => 'Sezione creata';

  @override
  String get versionsGroupMade => 'Gruppo creato';

  @override
  String versionsPagesTouched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine',
      one: '1 pagina',
    );
    return '$_temp0';
  }

  @override
  String get versionsReading => 'Lettura della cronologia…';

  @override
  String get versionsNoneTitle => 'Ancora nessuna versione precedente';

  @override
  String get versionsNoneBody => 'Compaiono qui dopo una modifica.';

  @override
  String versionsLockedTitle(String name) {
    return '«$name» è bloccato';
  }

  @override
  String get versionsLockedBody =>
      'Sbloccalo per vedere le versioni precedenti.';

  @override
  String get versionsCantTitle => 'Impossibile ricostruirlo dalla cronologia';

  @override
  String get versionsCantBody =>
      'Non è stato modificato nulla. Questi backup contengono il quaderno, e ognuno si apre come un nuovo quaderno.';

  @override
  String get versionsCantNoBackups =>
      'Non è stato modificato nulla. Aggiungi un backup in File e spazio per conservare delle copie.';

  @override
  String get versionsSame => 'Niente è diverso da ora.';

  @override
  String versionsBoxesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count riquadri ora sono diversi.',
      one: '1 riquadro ora è diverso.',
    );
    return '$_temp0';
  }

  @override
  String versionsPagesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine ora sono diverse.',
      one: '1 pagina ora è diversa.',
    );
    return '$_temp0';
  }

  @override
  String versionsSectionsDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sezioni ora sono diverse.',
      one: '1 sezione ora è diversa.',
    );
    return '$_temp0';
  }

  @override
  String versionsBoxesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Da allora sono stati aggiunti $count riquadri.',
      one: 'Da allora è stato aggiunto 1 riquadro.',
    );
    return '$_temp0';
  }

  @override
  String get versionsShowChanges => 'Mostra modifiche';

  @override
  String get versionsChanged => 'Modificato da allora';

  @override
  String get versionsRemoved => 'Rimosso da allora';

  @override
  String get versionsAdded => 'Aggiunto da allora';

  @override
  String get versionsMoved => 'Spostato da allora';

  @override
  String get versionsRestored => 'Ripristinato';

  @override
  String versionsNowIn(String name) {
    return 'Ora in «$name»';
  }

  @override
  String get versionsInBin => 'Nel cestino';

  @override
  String versionsAndSubpages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'E $count sottopagine',
      one: 'E 1 sottopagina',
    );
    return '$_temp0';
  }

  @override
  String versionsInsideDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine sono diverse',
      one: '1 pagina è diversa',
    );
    return '$_temp0';
  }

  @override
  String get versionsShow => 'Mostra com’era';

  @override
  String get versionsRestoreCopy => 'Ripristina come copia';

  @override
  String get versionsRestoreAll => 'Ripristina tutto';

  @override
  String versionsConfirmTitle(String name, String when) {
    return 'Ripristinare «$name» a $when?';
  }

  @override
  String versionsConfirmBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine tornano com’erano.',
      one: '1 pagina torna com’era.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmReturns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tornano $count pagine o sezioni.',
      one: 'Torna 1 pagina o sezione.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmToBin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine o sezioni vanno nel cestino.',
      one: '1 pagina o sezione va nel cestino.',
    );
    return '$_temp0';
  }

  @override
  String get versionsConfirmUndo => 'Puoi annullarlo.';

  @override
  String versionsRestoredNotice(String name, String when) {
    return '«$name» ripristinato a $when.';
  }

  @override
  String versionsCopyName(String name, String date) {
    return '$name ($date)';
  }

  @override
  String versionsCopiedNotice(String name, String date) {
    return '«$name» copiato com’era il $date.';
  }

  @override
  String get backupNoNotebook =>
      'Impossibile aprire questo backup perché non contiene un file del quaderno. Non è stato modificato nulla. Prova con uno più recente.';

  @override
  String get backupsHeading => 'Backup';

  @override
  String backupCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copie datate',
      one: '1 copia datata',
    );
    return '$_temp0';
  }

  @override
  String get versionsUndoChangedSince =>
      'Impossibile annullare perché nel frattempo è cambiato. Non è stato modificato nulla. Ripristinalo invece da Versioni precedenti.';

  @override
  String get versionsUndoFailed =>
      'Impossibile annullare. Non è stato modificato nulla. Ripristinalo invece da Versioni precedenti.';

  @override
  String get versionsChangedSinceOpen =>
      'È cambiato da quando l’hai aperto. Il confronto ora è aggiornato.';

  @override
  String get backupOnThisDevice => 'Su questo dispositivo';

  @override
  String get versionsRestoreBox => 'Ripristina riquadro';

  @override
  String get saveProblemListLocked =>
      'Un Openote più recente ha usato per ultimo l’elenco dei quaderni. I quaderni che aggiungi, rinomini o elimini ora verranno dimenticati al prossimo avvio.\n\nAggiorna Openote per risolvere.';

  @override
  String get listRepaired =>
      'L’elenco dei quaderni è stato riparato automaticamente.';

  @override
  String get storageNeedsUpdate =>
      'Aggiorna prima Openote. Non è cambiato nulla.';

  @override
  String get storageNoFolder =>
      'Impossibile aprire la cartella del quaderno. Non è cambiato nulla.';

  @override
  String storagePicturesNotSafe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count immagini o disegni non sono ancora al sicuro nella cartella del quaderno. Tieni aperto il quaderno per un minuto, poi riprova.',
      one:
          '1 immagine o disegno non è ancora al sicuro nella cartella del quaderno. Tieni aperto il quaderno per un minuto, poi riprova.',
    );
    return '$_temp0';
  }

  @override
  String get storageReopen => 'Chiudi il quaderno, riaprilo, poi riprova.';

  @override
  String get storageNotOpen => 'Apri prima il quaderno.';

  @override
  String get storageBusy =>
      'Openote è impegnato con un quaderno. Riprova quando ha finito.';

  @override
  String get storageNoSpaceCheck =>
      'Impossibile controllare lo spazio libero, quindi non è cambiato nulla.';

  @override
  String storageNeedsSpace(String needed, String free) {
    return 'Servono $needed liberi e il disco ne ha $free. Non è cambiato nulla.';
  }

  @override
  String get storageInUse =>
      'Qualcos’altro sta usando questo quaderno. Chiudilo, poi riprova.';

  @override
  String get storageFreeUpFailed =>
      'Impossibile finire di liberare spazio. Le tue immagini e i tuoi disegni sono al sicuro.';

  @override
  String get storageAlreadyUpdated => 'Già aggiornato.';

  @override
  String get storageAlreadyUndone => 'Già annullato.';

  @override
  String get storageHistoryUnreadable =>
      'Impossibile leggere la cronologia del quaderno. Non è cambiato nulla.';

  @override
  String get storageNoHistory =>
      'Non c’è ancora una cronologia. Modifica qualcosa, poi riprova.';

  @override
  String storageHistoryMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Nella cronologia mancano $count pagine o sezioni, quindi non è cambiato nulla.',
      one:
          'Nella cronologia manca 1 pagina o sezione, quindi non è cambiato nulla.',
    );
    return '$_temp0';
  }

  @override
  String get storageUpdateFailed =>
      'Impossibile aggiornare l’archiviazione. Le tue note non sono cambiate.';

  @override
  String get storageUndoFailed =>
      'Impossibile annullare l’aggiornamento. Le tue note non sono cambiate.';

  @override
  String get storagePartUnreadable =>
      'Impossibile leggere parte di questo quaderno, quindi non è stato rimosso nulla. Riprova tra poco.';

  @override
  String get storageStillSaving => 'Salvataggio in corso. Riprova tra poco.';

  @override
  String get storageChangesArriving =>
      'Stanno ancora arrivando modifiche. Riprova tra poco.';

  @override
  String get storageDeletionsUnreadable =>
      'Impossibile controllare le eliminazioni recenti, quindi non è stato rimosso nessun video.';

  @override
  String get storageShrinkFailed => 'Impossibile ridurre la scrittura a mano.';

  @override
  String get storageUpdatingTables => 'Aggiornamento delle tabelle…';

  @override
  String get storageShrinkingHandwriting => 'Riduzione della scrittura a mano…';

  @override
  String get storageHandwritingShrunk => 'Scrittura a mano ridotta.';

  @override
  String get barHeading2 => 'Titolo 2';

  @override
  String get barHeading3 => 'Titolo 3';

  @override
  String get eraserArea => 'Area';

  @override
  String get eraserStroke => 'Tratto';

  @override
  String get inkShapeFreehand => 'Mano libera';

  @override
  String get inkShapeLine =>
      'Linea (tieni premuto Maiusc per mantenerla dritta)';

  @override
  String get inkShapeArrow =>
      'Freccia (tieni premuto Maiusc per mantenerla dritta)';

  @override
  String get inkShapeRectangle =>
      'Rettangolo (tieni premuto Maiusc per un quadrato)';

  @override
  String get inkShapeEllipse => 'Ellisse (tieni premuto Maiusc per un cerchio)';

  @override
  String get inkShapeTriangle => 'Triangolo';

  @override
  String get colourAutomatic => 'Automatico';

  @override
  String get colourAutomaticTip =>
      'Scuro sulle pagine chiare, chiaro su quelle scure';

  @override
  String get colourMore => 'Altri colori';

  @override
  String get colourSuggested => 'Suggeriti';

  @override
  String get colourGrid => 'Colori';

  @override
  String get colourMine => 'I miei colori';

  @override
  String get colourMineAdd => 'Crea un colore';

  @override
  String get colourKept => 'Salvato in «I miei colori»';

  @override
  String get colourUse => 'Usa';

  @override
  String get colourRemove => 'Rimuovi';

  @override
  String get colourRemoveTip => 'Rimuovi da «I miei colori»';

  @override
  String get colourRemoved => 'Colore rimosso';

  @override
  String get colourNoHighlight => 'Nessuna evidenziazione';

  @override
  String get colourNoBackground => 'Nessuno sfondo';

  @override
  String get colourBrightness => 'Luminosità';

  @override
  String get colourWheel => 'Ruota dei colori';

  @override
  String get colourBlue => 'Blu';

  @override
  String get colourRed => 'Rosso';

  @override
  String get colourGreen => 'Verde';

  @override
  String get colourPurple => 'Viola';

  @override
  String get colourGold => 'Oro';

  @override
  String get colourYellow => 'Giallo';

  @override
  String get colourPink => 'Rosa';

  @override
  String get touchDrawAutoTip =>
      'Le dita smettono di disegnare quando usi una penna';

  @override
  String get colourHighlightTitle => 'Colore dell’evidenziazione';

  @override
  String get fontSearch => 'Cerca caratteri';

  @override
  String get fontNoMatch => 'Nessun carattere corrispondente.';

  @override
  String get fontDefault => 'Predefinito';

  @override
  String get fontSample =>
      'Quel vituperabile xenofobo zelante assaggia il whisky ed esclama alleluja';

  @override
  String get objectRowSwitchToCanvas => 'Passa alla tela';

  @override
  String get objectRowSwitchToPages => 'Passa alle pagine';

  @override
  String get barUpdateOpenote => 'Aggiorna Openote';

  @override
  String get barMore => 'Altro';

  @override
  String get menuPin => 'Fissa';

  @override
  String get menuUnpin => 'Stacca';

  @override
  String get menuPinAllPdf => 'Fissa tutte le pagine del PDF';

  @override
  String get menuUnpinAllPdf => 'Stacca tutte le pagine del PDF';

  @override
  String menuPinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine fissate.',
      one: '1 pagina fissata.',
    );
    return '$_temp0';
  }

  @override
  String menuUnpinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine staccate.',
      one: '1 pagina staccata.',
    );
    return '$_temp0';
  }

  @override
  String get menuSavePicture => 'Salva immagine come';

  @override
  String get menuOpenPdf => 'Apri PDF';

  @override
  String get menuShowAsWindow => 'Mostra come finestra';

  @override
  String get menuChangeToLink => 'Cambia in link';

  @override
  String get menuBackgroundColour => 'Colore di sfondo';

  @override
  String get menuRemoveBackground => 'Rimuovi lo sfondo';

  @override
  String get menuCut => 'Taglia';

  @override
  String get menuPaste => 'Incolla';

  @override
  String get menuGroup => 'Raggruppa';

  @override
  String get menuUngroup => 'Separa';

  @override
  String get menuBringToFront => 'Porta in primo piano';

  @override
  String get menuSendToBack => 'Porta in fondo';

  @override
  String get menuDelete => 'Elimina';

  @override
  String get menuDeleteKey => 'Canc';

  @override
  String get pageBackground => 'Sfondo della pagina';

  @override
  String get pictureNotHere =>
      'L’immagine non è ancora arrivata. Riprova dopo la sincronizzazione.';

  @override
  String get pdfNotHere =>
      'Il PDF non è ancora arrivato. Riprova dopo la sincronizzazione.';

  @override
  String savedTo(String path) {
    return 'Salvato in $path.';
  }

  @override
  String get dropToAdd => 'Rilascia per aggiungere';

  @override
  String dropAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi aggiunti.',
      one: '1 elemento aggiunto.',
    );
    return '$_temp0';
  }

  @override
  String get dropNoFolders =>
      'Non si possono aggiungere cartelle. Rilascia dei file.';

  @override
  String get dropFailed => 'Impossibile aggiungerlo.';

  @override
  String linkCouldNotOpen(String address) {
    return 'Impossibile aprire $address.';
  }

  @override
  String get windowTitle => 'Finestra';

  @override
  String get windowExplain =>
      'Una vista dal vivo di una parte di un’altra pagina.';

  @override
  String get windowFindPage => 'Cerca una pagina';

  @override
  String get windowNoMatch => 'Nessuna pagina corrispondente.';

  @override
  String get windowChangePage => 'Cambia pagina';

  @override
  String windowDragOver(String title) {
    return 'Trascina su «$title» per scegliere cosa mostrare.';
  }

  @override
  String windowThisPage(String title) {
    return '$title (questa pagina)';
  }

  @override
  String get windowWholePage => 'Pagina intera';

  @override
  String get windowDragArea => 'Trascina per scegliere un’area';

  @override
  String get windowAreaChosen => 'Area scelta';

  @override
  String get windowInsert => 'Inserisci finestra';

  @override
  String get windowNewer => 'Aggiorna Openote per vedere questa finestra.';

  @override
  String get windowPageDeleted =>
      'La pagina di questa finestra è stata eliminata.';

  @override
  String get windowOwnPage =>
      'Una finestra non può mostrare tutta la propria pagina.';

  @override
  String get windowNothingYet => 'Ancora niente da mostrare.';

  @override
  String get windowHasPasscode => 'Questa pagina ha una password.';

  @override
  String windowOpen(String title) {
    return 'Apri «$title»';
  }

  @override
  String get windowInBin => 'Questa pagina è nel cestino';

  @override
  String windowDeletedTitle(String title) {
    return '$title (eliminata)';
  }

  @override
  String get windowDeletedPage => 'Pagina eliminata';

  @override
  String get panelTags => 'Etichette';

  @override
  String get panelOutline => 'Struttura';

  @override
  String get panelLinks => 'Link';

  @override
  String panelClose(String panel) {
    return 'Chiudi $panel';
  }

  @override
  String a11yCodeBox(String code) {
    return 'Casella di codice. $code';
  }

  @override
  String a11yEquation(String equation) {
    return 'Equazione. $equation';
  }

  @override
  String a11yFile(String name) {
    return 'File: $name';
  }

  @override
  String a11yFlashcard(String question) {
    return 'Scheda: $question';
  }

  @override
  String a11yGraph(String equation) {
    return 'Grafico di $equation';
  }

  @override
  String a11yEvaluate(String equation) {
    return 'Valuta $equation';
  }

  @override
  String get a11yUnknownBox => 'Casella sconosciuta';

  @override
  String get pageTitleHint => 'Titolo della pagina';

  @override
  String pageTitleA11y(String title) {
    return 'Titolo della pagina: $title';
  }

  @override
  String canvasDuplicate(String keys) {
    return 'Duplica ($keys)';
  }

  @override
  String get tableHeader => 'Intestazione';

  @override
  String dateDayFullYear(
      String weekday, String day, String month, String year) {
    return '$weekday $day $month $year';
  }

  @override
  String get exportPageFailed =>
      'Questa pagina non è stata esportata. Aprila in Openote ed esportala da sola.';

  @override
  String expPagesPictured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pagine sono incluse come immagini, perché non è stato possibile disegnarle normalmente.',
      one:
          '1 pagina è inclusa come immagine, perché non è stato possibile disegnarla normalmente.',
    );
    return '$_temp0';
  }

  @override
  String expPagesNotExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pagine non sono state esportate. Apri ciascuna ed esportala da sola.',
      one: '1 pagina non è stata esportata. Aprila ed esportala da sola.',
    );
    return '$_temp0';
  }

  @override
  String get planUntitledSection => 'Sezione senza titolo';

  @override
  String get planRepeats => 'Si ripete. Le date successive non sono mostrate.';

  @override
  String get planOnline => 'online';

  @override
  String get calNoAddress => 'Incolla un indirizzo di calendario.';

  @override
  String get calUnreadableFile => 'Impossibile leggere quel file.';

  @override
  String get calNotAddress => 'Non è un indirizzo web.';

  @override
  String calTooBig(String size) {
    return 'Quel calendario è troppo grande. Il limite è $size MB.';
  }

  @override
  String get calNotCalendar => 'Quell’indirizzo non è un calendario.';

  @override
  String get calNeedsPassword =>
      'Quel calendario richiede una password. Usa invece il suo indirizzo privato. In Google Calendar: Impostazioni ▸ il tuo calendario ▸ «Indirizzo segreto in formato iCal».';

  @override
  String get calNotFound =>
      'Non c’è nulla a quell’indirizzo. Controlla che non sia scaduto.';

  @override
  String get calBusy =>
      'Il server del calendario è occupato. Riprova tra qualche minuto.';

  @override
  String get calServerProblem =>
      'Il server del calendario ha un problema. Riprova più tardi.';

  @override
  String calStatus(String code) {
    return 'Impossibile caricare il calendario (errore $code).';
  }

  @override
  String get calUnreachable =>
      'Impossibile raggiungere quell’indirizzo. Controllalo e controlla la connessione.';

  @override
  String get calInsecure =>
      'Impossibile connettersi in modo sicuro a quel server.';

  @override
  String get calTimeout => 'Il server ha impiegato troppo a rispondere.';

  @override
  String get calUnfinished =>
      'Il calendario non si è scaricato del tutto. Scarica il file .ics e incolla qui il suo percorso.';

  @override
  String get calUnknown => 'Impossibile caricare il calendario.';

  @override
  String get exportFolderExists => 'Quella cartella esiste già.';

  @override
  String get importThisFolder => 'Importa questa cartella';

  @override
  String get exportColumn => 'Colonna';

  @override
  String get exportWindowLocked => 'Finestra su una pagina bloccata';

  @override
  String exportWindowOnto(String title) {
    return 'Finestra: $title';
  }

  @override
  String get exportMdNoDrawing =>
      'Markdown non può mostrare il disegno di questa pagina. Esportala come PDF per vederlo.';

  @override
  String get importTitle => 'Importazione delle note';

  @override
  String get importArriveNote =>
      'Le pagine compaiono nella barra laterale man mano che arrivano. Puoi usarle subito.';

  @override
  String get importHide => 'Nascondi';

  @override
  String get importStop => 'Interrompi importazione';

  @override
  String importPagesOf(int done, int total) {
    return '$done di $total pagine';
  }

  @override
  String get importFailedTitle => 'Importazione non riuscita';

  @override
  String get importCancelledTitle => 'Importazione annullata';

  @override
  String get importReadyTitle => 'Quaderno pronto';

  @override
  String get importOpenNotebook => 'Apri quaderno';

  @override
  String get importNoLocation => 'Impossibile leggere quel file.';

  @override
  String importFileDone(String what) {
    return 'Importato: $what.';
  }

  @override
  String importFileDoneSkipped(String what, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importato: $what. Non è stato possibile leggere $count sezioni.',
      one: 'Importato: $what. Non è stato possibile leggere 1 sezione.',
    );
    return '$_temp0';
  }

  @override
  String get importNothingReadable =>
      'Non è stato possibile leggere nulla in quel file.';

  @override
  String get importFileFailed => 'Impossibile importare il file.';

  @override
  String importLostSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sezioni, da riprovare',
      one: '1 sezione, da riprovare',
    );
    return '$_temp0';
  }

  @override
  String importLostPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine, da riprovare',
      one: '1 pagina, da riprovare',
    );
    return '$_temp0';
  }

  @override
  String importLostInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'la scrittura a mano su $count pagine',
      one: 'la scrittura a mano su 1 pagina',
    );
    return '$_temp0';
  }

  @override
  String importLostPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count immagini',
      one: '1 immagine',
    );
    return '$_temp0';
  }

  @override
  String importLostFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String arrivalPages(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n pagine',
      one: '1 pagina',
    );
    return '$_temp0';
  }

  @override
  String arrivalPictures(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n immagini',
      one: '1 immagine',
    );
    return '$_temp0';
  }

  @override
  String arrivalStrokes(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n tratti a mano',
      one: '1 tratto a mano',
    );
    return '$_temp0';
  }

  @override
  String arrivalTags(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n etichette',
      one: '1 etichetta',
    );
    return '$_temp0';
  }

  @override
  String listAnd(String first, String last) {
    return '$first e $last';
  }

  @override
  String importCsvCapped(int count, int total, int rows, int columns) {
    return 'Importate $count righe su $total. Una tabella contiene fino a $rows × $columns.';
  }

  @override
  String get importUntitledNotebook => 'Quaderno senza titolo';

  @override
  String get importUnnamedSection => 'Sezione';

  @override
  String get importUnnamedPage => 'Pagina importata';

  @override
  String get importUnnamedFile => 'File';

  @override
  String get importOneNoteSection => 'Sezione di OneNote';

  @override
  String get importReadingSection => 'Lettura della sezione…';

  @override
  String importPageOf(int done, int total) {
    return 'Importazione della pagina $done di $total…';
  }

  @override
  String unfinishedStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importazione interrotta con $count pagine mancanti.',
      one: 'Importazione interrotta con 1 pagina mancante.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedStoppedSome =>
      'Importazione interrotta con alcune pagine mancanti.';

  @override
  String unfinishedArriving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importazione in corso: mancano $count pagine.',
      one: 'Importazione in corso: manca 1 pagina.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedArrivingSome => 'Alcune pagine devono ancora arrivare.';

  @override
  String get unfinishedFinishNow => 'Finisci ora';

  @override
  String get unfinishedLeave => 'Non finire';

  @override
  String get graphSignedOut =>
      'L’accesso a Microsoft è scaduto. Accedi di nuovo.';

  @override
  String get graphNoSignInSetUp =>
      'Questa copia di Openote non può accedere a Microsoft.';

  @override
  String get graphNoBrowser => 'Impossibile aprire il browser per accedere.';

  @override
  String get graphSignInUnfinished =>
      'L’accesso non è stato completato, quindi non è stato importato nulla.';

  @override
  String get graphSignInMismatch =>
      'Quell’accesso non corrispondeva, quindi è stato rifiutato.';

  @override
  String get graphUnreachable =>
      'Impossibile raggiungere Microsoft. Controlla la connessione. Le pagine importate sono al sicuro.';

  @override
  String get graphUnreadableReply =>
      'Impossibile leggere la risposta di Microsoft.';

  @override
  String get graphNotApproved =>
      'La tua organizzazione non ha approvato Openote. Potrebbe servire l’autorizzazione di un amministratore.';

  @override
  String get graphAppRefused =>
      'Microsoft ha rifiutato questa copia di Openote. Non è il tuo account. Segnala il problema.';

  @override
  String get graphNeedsPermission =>
      'Openote ha bisogno del tuo permesso per leggere i tuoi quaderni.';

  @override
  String get graphSignInRefused => 'Microsoft non ha completato l’accesso.';

  @override
  String get graphBusy => 'Microsoft è occupato. Riprova più tardi.';

  @override
  String get graphReadFailed => 'Impossibile leggere da OneNote.';

  @override
  String get graphNotebookRefused =>
      'Microsoft non consente a Openote di leggere quel quaderno.';

  @override
  String get graphNotebookGone => 'Quel quaderno non è più in OneNote.';

  @override
  String get graphStopped => 'Interrotto.';

  @override
  String get graphPageFailed => 'Accesso non riuscito';

  @override
  String get graphPageSignedIn => 'Accesso eseguito';

  @override
  String get graphPageClose => 'Puoi chiudere questa scheda.';

  @override
  String get graphPageBack =>
      'Puoi chiudere questa scheda e tornare a Openote.';

  @override
  String get graphLinkNotUnderstood =>
      'Non è un link di OneNote. Incolla il link completo.';

  @override
  String get graphLinkNotOpenable =>
      'Microsoft non ha potuto aprire il link. Potrebbe essere scaduto o potresti non avere accesso.';

  @override
  String get graphWrongAccountKind =>
      'Questo link richiede un altro tipo di account. Usa un altro account.';

  @override
  String get graphLinkPersonalSoon =>
      'I link ai quaderni personali non sono ancora pronti. Usa un file.';

  @override
  String get graphLinkNotPublic =>
      'Questo link richiede un accesso. Chiedi a chi lo possiede di condividerlo con chiunque abbia il link, poi incollalo di nuovo.';

  @override
  String get graphNoBrowserComponent =>
      'A questo dispositivo manca la parte di browser che Openote usa per i link. Usa invece un file.';

  @override
  String get oneNoteLinkPartHidden =>
      'Una parte di questo quaderno non è condivisa tramite il link. Chiedi a chi lo possiede di condividere tutto.';

  @override
  String get linkStageOpening => 'Apertura del link…';

  @override
  String get linkStageWaiting => 'In attesa che Microsoft mostri il quaderno…';

  @override
  String get linkStageListing => 'Elenco dei file del quaderno…';

  @override
  String linkStageDownloading(int done, int total) {
    return 'Scaricamento della sezione $done di $total…';
  }

  @override
  String linkStageReading(int done, int total) {
    return 'Lettura della sezione $done di $total…';
  }

  @override
  String linkAmountOf(int done, int total) {
    return '$done di $total MB';
  }

  @override
  String get linkStageSlow => 'Ancora in corso. Microsoft risponde lentamente.';

  @override
  String get graphLinkStalled =>
      'Microsoft non risponde più. Controlla la connessione e riprova.';

  @override
  String get linkTryAgain => 'Riprova';

  @override
  String get pictureMissingWhy => 'Questa immagine non è nel file.';

  @override
  String get graphNoBrowserLinux =>
      'I link richiedono WebKitGTK. Installa «libwebkit2gtk-4.1-0» (Debian, Ubuntu) o «webkit2gtk4.1» (Fedora), poi riprova.';

  @override
  String get oneNoteLinkHint => 'Incolla qui il link';

  @override
  String graphMicrosoftSaid(String reason) {
    return 'Microsoft ha risposto: $reason';
  }

  @override
  String get updateDownloadBroken =>
      'Il download non è terminato o è danneggiato, quindi non è stato installato nulla. Controlla la connessione e riprova.';

  @override
  String get updateNotVerified =>
      'Non è stato possibile confermare che questo aggiornamento provenga da Openote, quindi non è stato installato nulla. Controlla la connessione e riprova, oppure scaricalo tu.';

  @override
  String get updateInstallerFailed =>
      'Impossibile avviare il programma di installazione.';

  @override
  String get updateReadMore => 'Leggi di più nella pagina di download.';

  @override
  String get updateShowMore => 'Mostra di più';

  @override
  String get updateShowLess => 'Mostra di meno';

  @override
  String shellSaveProblemTip(String problem) {
    return '$problem Premi per i dettagli.';
  }

  @override
  String get penTestInstructions =>
      'Disegna nel riquadro, avvicina la penna e premi i suoi pulsanti. Poi copia i risultati nella segnalazione.';

  @override
  String get penTestDrawHere => 'Disegna e passa sopra qui';

  @override
  String get keyCtrl => 'Ctrl';

  @override
  String get keyShift => 'Maiusc';

  @override
  String get keyEnter => 'Invio';

  @override
  String get keyEsc => 'Esc';

  @override
  String get keySpace => 'Spazio';

  @override
  String get keyBackspace => 'Backspace';

  @override
  String get keyPageUp => 'PgSu';

  @override
  String get keyPageDown => 'PgGiù';

  @override
  String get keyHome => 'Home';

  @override
  String get keyEnd => 'Fine';

  @override
  String get keyMenu => 'Tasto Menu';

  @override
  String get keyRightClick => 'Clic destro';

  @override
  String get kmAnywhere => 'Ovunque';

  @override
  String get kmWriting => 'Scrittura';

  @override
  String get kmPage => 'Pagina';

  @override
  String get kmEquations => 'Equazioni';

  @override
  String get kmTables => 'Tabelle';

  @override
  String get kmCodeBoxes => 'Riquadri di codice';

  @override
  String get kmBoards => 'Bacheche';

  @override
  String get kmPdf => 'Visualizzatore PDF';

  @override
  String get kmFind => 'Trova';

  @override
  String get kmKeysAfterWord => 'Tab dopo una parola';

  @override
  String get kmKeysJustType => 'Inizia a scrivere';

  @override
  String get kmKeysWrap => '( \" * … con testo selezionato';

  @override
  String kmKeysSymbol(String space) {
    return 'Barra rovesciata, un nome, poi $space';
  }

  @override
  String get kmKeysSlash => '/ poi un numero';

  @override
  String kmKeysEqualsSpace(String space) {
    return '= poi $space';
  }

  @override
  String kmKeysLeaveTable(String esc) {
    return '$esc, o ↓ dall’ultima riga';
  }

  @override
  String kmKeysAddCard(String enter, String label) {
    return '$enter su «$label»';
  }

  @override
  String get boardAddCard => 'Aggiungi una scheda';

  @override
  String get kmThisList => 'Questo elenco';

  @override
  String get kmNextPrevPage => 'Pagina successiva / precedente';

  @override
  String get kmNextPrevSection => 'Sezione successiva / precedente';

  @override
  String get kmNewPage => 'Nuova pagina dopo questa';

  @override
  String get kmNewSubpage => 'Nuova sottopagina';

  @override
  String get kmSidebar => 'Nascondi o mostra la barra laterale';

  @override
  String get kmNewEquation =>
      'Nuova equazione, o trasforma le parole selezionate in una';

  @override
  String get kmNewEquationLine => 'Nuova equazione su una riga a sé';

  @override
  String get kmMoveAround =>
      'Spostati tra barra laterale, barra degli strumenti, pagina, pannello e finestre a comparsa';

  @override
  String kmReview(String review, String enter, String del) {
    return '$review (solo inglese). ↑ e ↓ per spostarsi, $enter accetta, $del ignora';
  }

  @override
  String get kmMenu => 'Apri il menu qui, o quello del riquadro selezionato';

  @override
  String get kmBack => 'Torna indietro di un passo';

  @override
  String get kmBoldItalicUnderline => 'Grassetto / corsivo / sottolineato';

  @override
  String get kmTableOrIndent => 'Inizia una tabella. A inizio riga, rientra';

  @override
  String get kmItalicLadder => 'Corsivo. Di nuovo per grassetto, poi entrambi';

  @override
  String get kmMarkdownLadders =>
      'Codice / pedice, poi barrato / apice / corsivo, poi grassetto / equazione';

  @override
  String get kmSubSuper => 'Pedice / apice (H₂O, x²)';

  @override
  String get kmColour => 'Colora la selezione. Di nuovo per rimuovere';

  @override
  String get kmCase => 'Selezione in MAIUSCOLO. Di nuovo per minuscolo';

  @override
  String get menuChangeCase => 'Maiuscole/minuscole';

  @override
  String kmTagLine(String tags) {
    return 'Etichetta la riga: $tags';
  }

  @override
  String get kmPaste => 'Incolla';

  @override
  String get kmUnicode => 'Scambia un carattere e il suo codice U+';

  @override
  String get kmWrap => 'Mettili intorno alla selezione';

  @override
  String get kmSelectNextBox => 'Seleziona il riquadro successivo / precedente';

  @override
  String get kmSelectNearest =>
      'Seleziona il riquadro più vicino in quella direzione';

  @override
  String get kmEditBox => 'Modifica il riquadro selezionato';

  @override
  String get kmWriteInBox => 'Scrivi nel riquadro selezionato';

  @override
  String kmMoveBox(String shift) {
    return 'Sposta il riquadro (aggiungi $shift per 1 px)';
  }

  @override
  String get kmTools => 'Seleziona, Testo, Penna, Evidenziatore, Gomma';

  @override
  String get kmCopyBoxes => 'Copia / taglia / incolla riquadri';

  @override
  String get kmDuplicateBox => 'Duplica il riquadro';

  @override
  String get kmGroup => 'Raggruppa / separa';

  @override
  String get kmDelete => 'Elimina la selezione';

  @override
  String get kmRedo => 'Ripeti';

  @override
  String get kmPrint => 'Stampa la pagina';

  @override
  String get kmZoom => 'Ingrandisci / riduci';

  @override
  String get kmResetZoom => 'Reimposta lo zoom';

  @override
  String get kmEqStart => 'Nuova equazione';

  @override
  String get kmEqFinish => 'Termina e continua a scrivere';

  @override
  String get kmEqNextEmpty => 'Casella vuota successiva / precedente';

  @override
  String get kmEqLeftRight => 'Avanza, entrando in frazioni e radici';

  @override
  String get kmEqUpDown => 'Spostati tra sopra e sotto, o tra le righe';

  @override
  String get kmEqSymbols => 'Simboli per nome, come \\alpha o \\sqrt';

  @override
  String get kmEqFraction => 'Una frazione, come 1/2';

  @override
  String get kmEqBecome => 'Diventano ≤ ≥ ≠ →';

  @override
  String get kmEqSpace => 'Uno spazio, o completa il nome di un simbolo';

  @override
  String get kmEqBackspace =>
      'Entra in una frazione o radice prima di cancellare';

  @override
  String get kmSubSuperShort => 'Pedice / apice';

  @override
  String get kmEqClipboard => 'Copia, taglia o incolla come LaTeX';

  @override
  String get kmNewRow => 'Nuova riga';

  @override
  String get kmNewColumn => 'Nuova colonna';

  @override
  String get kmEqAnswer => 'Aggiungi il risultato';

  @override
  String get kmTableTab =>
      'Cella successiva / precedente. L’ultima aggiunge una riga';

  @override
  String get kmTableArrows => 'Spostati tra le celle';

  @override
  String get kmTableEnter => 'Cella sotto. L’ultima aggiunge una riga';

  @override
  String get kmTableNewLine => 'Nuova riga nella cella';

  @override
  String get kmTableLeave => 'Esci dalla tabella';

  @override
  String get kmTableMenu => 'Inserisci o elimina una riga o colonna';

  @override
  String get kmIndent => 'Rientra';

  @override
  String get kmBoardOpen =>
      'Apri la bacheca. Di nuovo per modificare una scheda';

  @override
  String get kmBoardArrows => 'Spostati tra schede e colonne';

  @override
  String get kmBoardMove => 'Sposta la scheda';

  @override
  String get kmBoardNew => 'Nuova scheda';

  @override
  String get kmBoardDelete => 'Elimina la scheda';

  @override
  String get kmBoardLeave => 'Esci dalla bacheca';

  @override
  String kmStudyShow(String good) {
    return 'Mostra risposta. Di nuovo per $good';
  }

  @override
  String kmStudyGrade(String grades) {
    return 'Valuta: $grades';
  }

  @override
  String get kmStudySave => 'Salva la scheda';

  @override
  String get kmPdfPage => 'Pagina precedente / successiva';

  @override
  String get kmFirstLast => 'Prima / ultima pagina';

  @override
  String get kmScroll => 'Scorri';

  @override
  String get kmSelectAllCopy => 'Seleziona tutto / copia';

  @override
  String get kmFindOpen => 'Apri la barra di ricerca';

  @override
  String get kmFindMatch => 'Risultato successivo / precedente';

  @override
  String get startBlockedTitle => 'Openote non può salvare in questa cartella';

  @override
  String get startBlockedGuarded =>
      'L’«Accesso controllato alle cartelle» di Sicurezza di Windows sta bloccando Openote.';

  @override
  String get startBlockedDenied => 'Openote non ha il permesso di salvare qui.';

  @override
  String get startBlockedFailed => 'Openote non è riuscito a salvare qui.';

  @override
  String get startNotebooksIn => 'I tuoi quaderni sono in:';

  @override
  String get startNotesSafe => 'Le tue note sono al sicuro e invariate.';

  @override
  String get startCopying => 'Copia dei quaderni…';

  @override
  String get startCopyNotebooks => 'Copia i quaderni';

  @override
  String startCopiesTo(String folder) {
    return 'Li copia in $folder. Gli originali restano.';
  }

  @override
  String get startCopyFailed => 'Impossibile copiare i quaderni.';

  @override
  String get startAllowHere => 'Oppure consenti a Openote di salvare qui';

  @override
  String get startAllowSteps =>
      '1. Apri Sicurezza di Windows, poi Protezione da virus e minacce.\n2. In Protezione ransomware, scegli Gestisci protezione da ransomware.\n3. Scegli Consenti app tramite accesso controllato alle cartelle, poi Aggiungi un’app consentita, e seleziona Openote.\n4. Riavvia Openote.';

  @override
  String get startFailedTitle => 'Openote non è riuscito ad avviarsi';

  @override
  String get startFailedBody =>
      'Le tue note non sono state toccate. Segnala il problema e includi i dettagli qui sotto.';

  @override
  String get nbSomeInkLeftOut =>
      ' Parte della scrittura a mano non è stata letta ed è stata omessa.';

  @override
  String get insertPickerFailed => 'Impossibile aprire la selezione file.';

  @override
  String get insertTableNoRows => 'Quel file non contiene righe.';

  @override
  String get insertVideoFailed => 'Impossibile aggiungere il video.';

  @override
  String get insertNoOtherPages => 'Ancora nessun’altra pagina.';

  @override
  String get insertOpeningPdf => 'Apertura del PDF…';

  @override
  String insertImportingPage(int done, int total) {
    return 'Importazione della pagina $done di $total…';
  }

  @override
  String get commonDetails => 'Dettagli';

  @override
  String get fileOpenInApp => 'Apri nella tua app abituale';

  @override
  String get commonSaveCopy => 'Salva una copia';

  @override
  String get pdfOpenToRead => 'Apri per leggere e copiare';

  @override
  String pdfPagesOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine. Aprilo per leggere e copiare.',
      one: '1 pagina. Aprilo per leggere e copiare.',
    );
    return '$_temp0';
  }

  @override
  String get linkCantOpen => 'Openote non può aprire questo link';

  @override
  String get linkOpenFailed => 'Impossibile aprire il link.';

  @override
  String get fileMissing => 'Il file manca.';

  @override
  String get fileTooBigToImport =>
      'Questo file è troppo grande per essere importato.';

  @override
  String get fileNotReadableToImport =>
      'Non è stato possibile leggere questo file.';

  @override
  String get fileNoApp =>
      'Nessuna app su questo dispositivo apre questo tipo di file. Salva invece una copia.';

  @override
  String get videoNoApp =>
      'Nessuna app su questo dispositivo apre questo tipo di file.';

  @override
  String get fileOpenFailed => 'Impossibile aprire il file.';

  @override
  String get fileRunTitle => 'Eseguire questo file?';

  @override
  String get fileRunBody =>
      'Questo file è un programma, quindi aprirlo lo esegue. Eseguilo solo se sai cos’è e da dove viene.';

  @override
  String get fileSaveCopyInstead => 'Salva invece una copia';

  @override
  String get fileRunIt => 'Eseguilo';

  @override
  String get copyFailed => 'Impossibile salvare la copia.';

  @override
  String get pdfNotHereYet =>
      'Non è ancora qui. Potrebbe essere in sincronizzazione.';

  @override
  String get pictureMissing => 'Immagine mancante';

  @override
  String get videoDefaultName => 'Registrazione';

  @override
  String get videoClosePlayer => 'Chiudi il lettore';

  @override
  String get videoPlayHere => 'Riproduci qui';

  @override
  String get videoOpenInPlayer => 'Apri nel tuo lettore abituale';

  @override
  String get videoWhyCantPlay => 'Perché non si può riprodurre qui?';

  @override
  String get videoNoFile => 'Questo video non ha un file';

  @override
  String get videoNotInCopy =>
      'Questo video non è in questa copia del quaderno';

  @override
  String get videoPlayFailed => 'Impossibile riprodurre questo video.';

  @override
  String get videoPlay => 'Riproduci';

  @override
  String get videoPause => 'Pausa';

  @override
  String get videoMute => 'Disattiva audio';

  @override
  String get videoUnmute => 'Attiva audio';

  @override
  String get videoFullScreen => 'Schermo intero';

  @override
  String get videoExitFullScreen => 'Esci da schermo intero';

  @override
  String get videoPosition => 'Posizione nel video';

  @override
  String videoPlaysElsewhere(String size) {
    return '$size · si riproduce nel tuo lettore abituale';
  }

  @override
  String get videoNeedsPackage => 'Per riprodurre qui serve un altro pacchetto';

  @override
  String videoLinuxAdvice(String commands) {
    return 'Openote riproduce i video con libmpv, che non è installato.\n\n$commands\n\nI pacchetti .deb e .rpm lo installano da soli. Di solito succede solo se Openote è stato estratto a mano.';
  }

  @override
  String get mediaLinkTitle => 'Aggiungi un video o un link';

  @override
  String get mediaLinkBody =>
      'Un link si apre nel browser. Usalo per un video su YouTube o altrove in rete.';

  @override
  String get mediaLinkNeedsHttp =>
      'Usa un indirizzo web che inizi con http o https.';

  @override
  String get mediaLinkName => 'Nome (facoltativo)';

  @override
  String get mediaLinkExample => 'Lezione 7: Tavole di verità';

  @override
  String get mediaLinkChooseFile => 'Scegli un file';

  @override
  String get mediaLinkAdd => 'Aggiungi link';

  @override
  String get mediaCopying => 'Copia nel quaderno';

  @override
  String get mediaCopyStopClose => 'Interrompi e chiudi';

  @override
  String get mediaCopyKeep => 'Continua a copiare';

  @override
  String get mediaCopyLeaveBody =>
      'Se chiudi ora, la copia si interrompe e la parte copiata viene rimossa.';

  @override
  String get mediaCopyLeaveTitle => 'Un video è ancora in copia';

  @override
  String mediaCopyProgress(int percent, String size) {
    return '$percent% di $size';
  }

  @override
  String codeRunTip(String keys) {
    return 'Esegui ($keys)';
  }

  @override
  String get codeCopy => 'Copia codice';

  @override
  String get codeClearOutput => 'Cancella output';

  @override
  String codeShowingFirst(int count) {
    return 'Sono mostrate le prime $count righe.';
  }

  @override
  String get codeLanguage => 'Linguaggio';

  @override
  String get codeOutput => 'Output';

  @override
  String get codeError => 'Errore';

  @override
  String get codeGroupRunsHere => 'Si esegue su questo dispositivo';

  @override
  String get codeGroupCFamily => 'Famiglia C';

  @override
  String get codeGroupCommon => 'Linguaggi comuni';

  @override
  String get codeGroupWeb => 'Pagine web';

  @override
  String get codeGroupMaths => 'Matematica e statistica';

  @override
  String get codeGroupHardware => 'Hardware';

  @override
  String get codeGroupFunctional => 'Funzionali e logici';

  @override
  String get codeGroupData => 'File di dati';

  @override
  String get codeGroupTerminal => 'Terminale';

  @override
  String get codeGroupPlain => 'Semplice';

  @override
  String get codeGroupRecent => 'Recenti';

  @override
  String get codeSearch => 'Cerca linguaggi';

  @override
  String get codeNoMatch => 'Nessun linguaggio corrispondente.';

  @override
  String get codePlainText => 'Testo semplice';

  @override
  String get codePseudocode => 'Pseudocodice';

  @override
  String get codeAssembly => 'Assembly';

  @override
  String get codeRunStartFailed => 'Impossibile eseguire questo codice.';

  @override
  String get codeNothingReadable =>
      'Il codice non ha stampato nulla di leggibile.';

  @override
  String codeStopped(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Fermato dopo $seconds secondi.',
      one: 'Fermato dopo 1 secondo.',
    );
    return '$_temp0';
  }

  @override
  String codeNoRunner(String language) {
    return '$language non può essere eseguito su questo dispositivo.';
  }

  @override
  String get codeSqlUnsafe =>
      'SQL non può essere eseguito in sicurezza su questo dispositivo, quindi non è stato eseguito.';

  @override
  String get codeDone => 'Fatto.';

  @override
  String get codeDoneNothingPrinted => 'Fatto. Non è stato stampato nulla.';

  @override
  String codeTablesOnPage(String names) {
    return 'Tabelle in questa pagina: $names';
  }

  @override
  String get codeNoTablesYet =>
      'Ancora nessuna. Aggiungi una tabella a questa pagina.';

  @override
  String get codeCantRun => 'Questa copia di Openote non può eseguire codice.';

  @override
  String codeOutputCut(int size) {
    return 'Output interrotto a $size KB.';
  }

  @override
  String get boardColTodo => 'Da fare';

  @override
  String get boardColDoing => 'In corso';

  @override
  String get boardColDone => 'Fatto';

  @override
  String get boardNewColumn => 'Nuova colonna';

  @override
  String get boardEditCard => 'Modifica scheda';

  @override
  String get boardDeleteCard => 'Elimina scheda';

  @override
  String get boardAddColumn => 'Aggiungi una colonna';

  @override
  String get boardDeleteEmptyColumn => 'Elimina questa colonna vuota';

  @override
  String get mathDoorShapes => 'Strutture';

  @override
  String get mathDoorOperators => 'Operatori';

  @override
  String get mathDoorCompare => 'Confronto';

  @override
  String get mathDoorCalculus => 'Analisi';

  @override
  String get mathDoorGreek => 'Greco';

  @override
  String get mathDoorSets => 'Insiemi';

  @override
  String get mathDoorFunctions => 'Funzioni';

  @override
  String get mathDoorSubjects => 'Materie';

  @override
  String get mathTipShapes => 'Potenze, radici, parentesi, matrici e accenti';

  @override
  String get mathTipOperators => 'Più o meno, per, diviso e altro';

  @override
  String get mathTipCompare => 'Uguale, disuguaglianze e frecce';

  @override
  String get mathTipCalculus => 'Derivate, integrali, limiti, somme e prodotti';

  @override
  String get mathTipGreek => 'Tutte le lettere greche';

  @override
  String get mathTipSets =>
      'Appartenenza, sottoinsiemi, insiemi numerici e logica';

  @override
  String get mathTipFunctions => 'sen, cos, log e altro';

  @override
  String get mathTipSubjects => 'Geometria, statistica e scienze';

  @override
  String get mathCatBuild => 'Strutture';

  @override
  String get mathCatCommon => 'Comuni';

  @override
  String get mathCatSets => 'Insiemi e logica';

  @override
  String get mathCatStats => 'Statistica';

  @override
  String get mathCatGeometry => 'Geometria';

  @override
  String get mathCatScience => 'Scienze';

  @override
  String get mathSearchHint => 'Cerca, come «diverso» o «theta»';

  @override
  String mathSearchFirst(String enter) {
    return '$enter sceglie il primo risultato';
  }

  @override
  String mathNoButton(String more, String writeLatex) {
    return 'Non c’è ancora un pulsante per questo. Puoi scrivere qualsiasi cosa da $more ▸ $writeLatex.';
  }

  @override
  String get mathFindSymbol => 'Cerca un simbolo per nome';

  @override
  String get mathWriteLatex => 'Scrivi in LaTeX';

  @override
  String get mathWritingLatex =>
      'Scrittura in LaTeX. Qui va tutto ciò che i pulsanti non sanno fare.';

  @override
  String get mathBackToButtons => 'Torna ai pulsanti';

  @override
  String get mathLatexHint =>
      'LaTeX o matematica semplice, come \\sum_(n=1)^oo 1/n^2';

  @override
  String mathTips(String space) {
    return '1/2 crea una frazione · \\sqrt \\sum \\theta · = e poi $space calcola · Tab passa alla casella successiva';
  }

  @override
  String get mathButtonsCantShow =>
      'I pulsanti non possono mostrarlo, quindi resta in LaTeX.';

  @override
  String mathButtonsCantShowBit(String bit) {
    return 'I pulsanti non possono ancora mostrare «$bit», quindi resta in LaTeX.';
  }

  @override
  String get mathGraph => 'Grafico';

  @override
  String get mathGraphTip => 'Traccia il grafico di questa equazione accanto';

  @override
  String get mathEvaluate => 'Valuta';

  @override
  String get mathEvaluateTip => 'Prova dei valori in questa equazione, accanto';

  @override
  String get mathDegrees => 'Gradi. Clicca per i radianti.';

  @override
  String get mathRadians => 'Radianti. Clicca per i gradi.';

  @override
  String get mathResetView => 'Reimposta la vista';

  @override
  String get mathAsDecimal => 'Come decimale';

  @override
  String get mathAsFraction => 'Come frazione';

  @override
  String get mathWorkAgain => 'Ricalcola';

  @override
  String get mathFigures => 'Cifre';

  @override
  String get mathAuto => 'Auto';

  @override
  String get mathNothingToGraph => 'Ancora niente da tracciare.';

  @override
  String get mathNothingToWorkOut => 'Ancora niente da calcolare.';

  @override
  String get mathCantWorkOutYet =>
      'Contiene qualcosa che Openote non sa ancora calcolare.';

  @override
  String get mathOneEquals => 'Usa un solo segno di uguale.';

  @override
  String get mathVerticalNeedsNumber =>
      'Una retta verticale ha bisogno di un numero, come x = 3.';

  @override
  String get mathXBothSides =>
      'x è su entrambi i lati, quindi non si può tracciare.';

  @override
  String get mathStartWithY => 'Inizia con y = per tracciarlo.';

  @override
  String get mathVerticalNoValue =>
      'Una retta verticale non ha un valore da calcolare.';

  @override
  String get mathCantRead => 'Impossibile leggerlo.';

  @override
  String get mathCantWorkOut => 'Impossibile calcolarlo.';

  @override
  String get mathOneSide => 'Usa solo un lato del segno di uguale.';

  @override
  String get mathLogBase =>
      'Un logaritmo ha bisogno di una base maggiore di 1.';

  @override
  String get mathFactorial =>
      'Un fattoriale ha bisogno di un numero intero pari o maggiore di 0.';

  @override
  String get mathOneLetterLeft =>
      'Lascia una sola lettera a sinistra, poi prova dei valori.';

  @override
  String get mathTooDeep => 'Troppe parentesi una dentro l’altra.';

  @override
  String get mathEndsEarly => 'Finisce troppo presto.';

  @override
  String mathMissing(String mark) {
    return 'Manca $mark.';
  }

  @override
  String mathUnexpected(String text) {
    return 'Openote non si aspettava «$text» qui.';
  }

  @override
  String mathBadNumber(String text) {
    return '«$text» non è un numero.';
  }

  @override
  String mathCommaGroup(String number, String whole, String decimal) {
    return '$number è $whole o $decimal? Scrivi quello che intendi.';
  }

  @override
  String mathNeedsBrackets(String name) {
    return '$name ha bisogno di parentesi, come $name(a, b).';
  }

  @override
  String mathNeedsNumbers(String name, int count) {
    return '$name ha bisogno di $count numeri.';
  }

  @override
  String mathUnknownName(String name) {
    return 'Openote non conosce «$name».';
  }

  @override
  String get mathEquationGone =>
      'La sua equazione è stata eliminata, quindi non c’è niente da calcolare.';

  @override
  String get mathNoValue => 'Nessun valore';

  @override
  String get mathNotInEquation => 'Non è in questa equazione';

  @override
  String mathEnterValues(String names) {
    return 'Inserisci $names';
  }

  @override
  String mathCantShowEnv(String name) {
    return 'Openote non può ancora mostrare «$name». La formula è salvata esattamente come è stata scritta.';
  }

  @override
  String mathUnknownCommand(String command) {
    return 'Openote non conosce ancora $command. La formula è salvata esattamente come è stata scritta.';
  }

  @override
  String get mathCantShow =>
      'Openote non può ancora mostrare questa equazione. La formula è salvata esattamente come è stata scritta.';

  @override
  String get mathPasteUnreadable =>
      'Impossibile leggere quella formula, quindi non è cambiato nulla. È ancora negli appunti.';

  @override
  String get mathActivateToEdit => 'Attiva per modificare';

  @override
  String get mathEmpty => 'Vuota';

  @override
  String get listSep => ', ';

  @override
  String get mathEmptyEquation => 'Equazione vuota. Fai clic per modificarla.';

  @override
  String get barStyle => 'Stile';

  @override
  String get barNormalText => 'Testo normale';

  @override
  String get barClearFormatting => 'Cancella formattazione';

  @override
  String get barSubscript => 'Pedice';

  @override
  String get barSuperscript => 'Apice';

  @override
  String get barLine => 'Linea divisoria';

  @override
  String get drawSize => 'Dimensione';

  @override
  String get mathFind => 'Cerca';

  @override
  String get mathLatex => 'LaTeX';

  @override
  String get mathDegreesName => 'Gradi';

  @override
  String get mathRadiansName => 'Radianti';

  @override
  String get drawSelect => 'Seleziona';

  @override
  String get drawText => 'Testo';

  @override
  String get drawPen => 'Penna';

  @override
  String get drawHighlighter => 'Evidenziatore';

  @override
  String get drawEraser => 'Gomma';

  @override
  String get drawLasso => 'Lazo';

  @override
  String get pageSnap => 'Aggancio';

  @override
  String get barTag => 'Etichetta';

  @override
  String get drawShapes => 'Forme';

  @override
  String get drawAutoShapes => 'Forme auto';

  @override
  String get drawAutoShapesTip =>
      'Rende precise le forme mentre disegni. Se è disattivato, resta fermo alla fine di una forma.';

  @override
  String get menuMakeShapes => 'Converti in forme';

  @override
  String get settingsHoldForShape => 'Tieni ferma per una forma precisa';

  @override
  String get settingsHoldForShapeHint =>
      'Disegna una linea, un rettangolo o un cerchio e resta fermo alla fine.';

  @override
  String mathSymbolName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'frac': 'frazione',
        'power': 'potenza',
        'subscript': 'pedice',
        'subsup': 'potenza e pedice',
        'sqrt': 'radice quadrata',
        'nthroot': 'radice n-esima',
        'cbrt': 'radice cubica',
        'sum': 'somma',
        'int': 'integrale',
        'iint': 'integrale doppio',
        'oint': 'integrale chiuso',
        'prod': 'prodotto',
        'sumin': 'somma da i = 1 a n',
        'suminf': 'somma fino all’infinito',
        'prodin': 'prodotto da i = 1 a n',
        'intdx': 'integrale definito, con dx',
        'limx0': 'limite per x che tende a 0',
        'limxinf': 'limite per x che tende all’infinito',
        'lim': 'limite',
        'ddx': 'derivata',
        'partial': 'derivata parziale',
        'paren': 'parentesi adattabili',
        'abs': 'valore assoluto',
        'floor': 'parte intera inferiore',
        'ceil': 'parte intera superiore',
        'cases': 'a tratti',
        'matrix': 'matrice',
        'determinant': 'determinante',
        'binom': 'coefficiente binomiale',
        'bar': 'barra',
        'hat': 'cappello',
        'vec': 'freccia di vettore',
        'dot': 'punto',
        'tilde': 'tilde',
        'prime': 'primo',
        'words': 'parole',
        'pm': 'più o meno',
        'times': 'per',
        'div': 'diviso',
        'cdot': 'per',
        'neq': 'diverso',
        'approx': 'circa uguale',
        'leq': 'minore o uguale',
        'geq': 'maggiore o uguale',
        'lt': 'minore di',
        'gt': 'maggiore di',
        'percent': 'per cento',
        'degree': 'gradi',
        'infty': 'infinito',
        'factorial': 'fattoriale',
        'propto': 'proporzionale a',
        'ldots': 'e così via',
        'equiv': 'identico a',
        'eq': 'uguale',
        'cong': 'congruente a',
        'll': 'molto minore di',
        'gg': 'molto maggiore di',
        'to': 'tende a',
        'gets': 'freccia a sinistra',
        'leftrightarrow': 'in entrambi i sensi',
        'implies': 'implica',
        'impliedby': 'è implicato da',
        'iff': 'se e solo se',
        'mapsto': 'associa a',
        'therefore': 'quindi',
        'because': 'perché',
        'in': 'appartiene a',
        'notin': 'non appartiene a',
        'subset': 'sottoinsieme di',
        'subseteq': 'sottoinsieme o uguale',
        'notsubset': 'non sottoinsieme di',
        'cup': 'unione',
        'cap': 'intersezione',
        'emptyset': 'insieme vuoto',
        'setminus': 'meno',
        'naturals': 'numeri naturali',
        'integers': 'numeri interi',
        'rationals': 'numeri razionali',
        'reals': 'numeri reali',
        'complex': 'numeri complessi',
        'forall': 'per ogni',
        'exists': 'esiste',
        'lnot': 'non',
        'land': 'e',
        'lor': 'o',
        'oplus': 'o esclusivo',
        'mid': 'divide',
        'nmid': 'non divide',
        'xbar': 'media campionaria',
        'xhat': 'stima',
        'sim': 'è distribuito come',
        'mu': 'media',
        'sigma_sym': 'deviazione standard',
        'variance': 'varianza',
        'prob': 'probabilità',
        'expect': 'valore atteso',
        'given': 'dato',
        'angle': 'angolo',
        'triangle': 'triangolo',
        'parallel': 'parallela a',
        'perp': 'perpendicolare a',
        'similar': 'simile a',
        'congruent': 'congruente a',
        'rlharp': 'reazione reversibile',
        'Delta_sci': 'variazione di',
        'rho': 'densità',
        'lambda_sci': 'lunghezza d’onda',
        'hbar': 'costante di Planck ridotta',
        'nabla': 'gradiente',
        'fn_arcsin': 'arcoseno',
        'fn_arccos': 'arcocoseno',
        'fn_arctan': 'arcotangente',
        'fn_gcd': 'massimo comune divisore',
        'fn_lcm': 'minimo comune multiplo',
        'fn_max': 'il maggiore tra',
        'fn_min': 'il minore tra',
        'fn_nCr': 'combinazioni',
        'fn_nPr': 'permutazioni',
        'fn_logbase': 'logaritmo in base',
        'fn_etox': 'e elevato a',
        'fn_mod': 'resto',
        'fn_dx': 'rispetto a x',
        'nless': 'non minore di',
        'ngtr': 'non maggiore di',
        'nleq': 'non minore o uguale',
        'ngeq': 'non maggiore o uguale',
        'nsim': 'non simile a',
        'ncong': 'non congruente a',
        'nequiv': 'non identico a',
        'nparallel': 'non parallela a',
        'nsubseteq': 'né sottoinsieme né uguale',
        'nsupset': 'non contiene',
        'nsupseteq': 'non contiene né è uguale',
        'nexists': 'non esiste',
        'nrightarrow': 'non tende a',
        'nimplies': 'non implica',
        'niff': 'non equivalente a',
        'mp': 'meno o più',
        'ast': 'operatore asterisco',
        'circ': 'composta con',
        'bullet': 'pallino',
        'otimes': 'prodotto tensoriale',
        'odot': 'punto cerchiato',
        'surd': 'segno di radice',
        'partial_sym': 'parziale',
        'vdots': 'puntini verticali',
        'cdots': 'puntini centrali',
        'ddots': 'puntini diagonali',
        'simeq': 'asintoticamente uguale',
        'doteq': 'tende al limite',
        'models': 'modella',
        'vdash': 'dimostra',
        'supset': 'contiene',
        'supseteq': 'contiene o è uguale',
        'subsetneq': 'sottoinsieme proprio di',
        'ni': 'contiene l’elemento',
        'varnothing': 'l’insieme vuoto',
        'aleph': 'aleph',
        'primes': 'numeri primi',
        'uparrow': 'freccia in su',
        'downarrow': 'freccia in giù',
        'longrightarrow': 'freccia lunga',
        'hookrightarrow': 'si inietta in',
        'nearrow': 'crescente',
        'searrow': 'decrescente',
        'measuredangle': 'angolo misurato',
        'square_shape': 'quadrato',
        'diamond': 'rombo',
        'rightangle': 'angolo retto',
        'propto_sci': 'proporzionale a',
        'ell': 'lunghezza',
        'Re': 'parte reale',
        'Im': 'parte immaginaria',
        'mho': 'spazio campionario',
        'binomial': 'distribuzione binomiale',
        'normal': 'distribuzione normale',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get mergeMenu => 'Unisci a un altro quaderno';

  @override
  String get mergeButton => 'Unisci';

  @override
  String get mergeTitle => 'Unisci quaderni';

  @override
  String get mergeAction => 'Unisci';

  @override
  String get mergeInto => 'In';

  @override
  String get mergeArrange => 'Disposizione';

  @override
  String get mergeNewNotebook => 'Un nuovo quaderno';

  @override
  String get mergeNameHint => 'Nome del nuovo quaderno';

  @override
  String get mergeAsGroups => 'Ognuno come gruppo';

  @override
  String get mergeAsGroupsLine =>
      'Ogni quaderno diventa un gruppo con le sue sezioni.';

  @override
  String get mergeLoose => 'Come sezioni sciolte';

  @override
  String get mergeLooseLine =>
      'Le sezioni entrano direttamente, dopo quelle già presenti.';

  @override
  String get mergeIntoThis => 'Si uniscono in questo';

  @override
  String get mergeWhyImporting => 'Prima finisci di importarlo da OneNote';

  @override
  String get mergeWhyReadOnly =>
      'Creato con un Openote più recente, quindi qui non si può modificare';

  @override
  String mergeCounts(int sections, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      sections,
      locale: localeName,
      other: '$sections sezioni',
      one: '1 sezione',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pagine',
      one: '1 pagina',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String mergeCloud(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$names sono in una cartella cloud. Le loro sezioni li lasceranno anche sugli altri tuoi dispositivi.',
      one:
          '$names è in una cartella cloud. Le sue sezioni lo lasceranno anche sugli altri tuoi dispositivi.',
    );
    return '$_temp0';
  }

  @override
  String mergeToBin(int count, String names, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Poi $names vanno nel cestino, vuoti, per $days giorni.',
      one: 'Poi $names va nel cestino, vuoto, per $days giorni.',
    );
    return '$_temp0';
  }

  @override
  String mergeWorkingTitle(String name) {
    return 'Unione in $name';
  }

  @override
  String mergeWorkingLine(int done, int total) {
    return 'Sezione $done di $total';
  }

  @override
  String get mergeWorkingNote =>
      'Annulla si ferma dopo questa sezione. Ciò che è arrivato resta.';

  @override
  String mergeDoneLeft(String names) {
    return 'Interrotto a metà, quindi ciò che restava in $names resta dov’è.';
  }

  @override
  String mergeDoneProblem(String name) {
    return 'Non è stato possibile spostare $name, quindi l’unione si è fermata lì. Quello e tutto ciò che seguiva restano dov’erano.';
  }

  @override
  String get mergeCancelledNothing => 'Interrotto prima di spostare qualcosa.';

  @override
  String get mergeFailedTitle => 'Non è stato unito nulla';

  @override
  String mergeUnreadable(String notebook, String page) {
    return 'Un’immagine o un file in $notebook ▸ $page non si può leggere, quindi non è stato spostato nulla.';
  }

  @override
  String mergeUnreadableHint(String notebook) {
    return 'Apri quella pagina per vedere quale, oppure togli la spunta a $notebook e unisci gli altri.';
  }

  @override
  String get mergeOpenPage => 'Apri la pagina';

  @override
  String mergeNoRoom(String size) {
    return 'Non c’è abbastanza spazio su questo dispositivo, quindi non è stato spostato nulla. Per unire servono circa $size liberi.';
  }

  @override
  String get mergeCannotMeasure =>
      'Openote non è riuscito a controllare quanto spazio resta su questo dispositivo, quindi non è stato spostato nulla.';

  @override
  String mergeImportingRefusal(String notebook) {
    return '$notebook è ancora in arrivo da OneNote, quindi non è stato spostato nulla.';
  }

  @override
  String mergeReadOnlyRefusal(String notebook) {
    return '$notebook è stato creato con un Openote più recente e qui non si può modificare, quindi non è stato spostato nulla.';
  }

  @override
  String get oneNoteImport => 'Importa';

  @override
  String get oneNoteSelectAll => 'Seleziona tutto';

  @override
  String get oneNoteClearAll => 'Deseleziona';

  @override
  String get oneNoteBringAs => 'Importa come';

  @override
  String get oneNoteSeparate => 'Quaderni separati';

  @override
  String get oneNoteSeparateLine =>
      'Un quaderno Openote per ciascuno, come in OneNote.';

  @override
  String get oneNoteAsOne => 'Un solo quaderno';

  @override
  String get oneNoteAsOneLine =>
      'Ognuno diventa un gruppo in un nuovo quaderno.';

  @override
  String oneNoteNotMerged(String name) {
    return '$name non è finito, quindi non è stato unito nulla. Ciò che è arrivato per ora è in quaderni separati.';
  }

  @override
  String oneNoteQueueStopped(String name) {
    return '$name non è finito, quindi i successivi non sono stati avviati.';
  }

  @override
  String get oneNoteMergeFailed =>
      'I quaderni sono arrivati, ma non è stato possibile unirli. Per ora sono quaderni separati.';

  @override
  String importQueueTitle(int index, int total, String name) {
    return 'Quaderno $index di $total: $name';
  }

  @override
  String mergeToast(String target) {
    return 'Unito in $target.';
  }

  @override
  String mergeAlreadyMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count immagini mancavano già prima e mancano ancora.',
      one: 'Un’immagine mancava già prima e manca ancora.',
    );
    return '$_temp0';
  }

  @override
  String mergeWouldHide(String notebook) {
    return 'Una parte di $notebook si trova in un punto che la barra laterale non può mostrare, quindi non è stato spostato nulla.';
  }

  @override
  String get mergeWouldHideAfter =>
      'Una parte sarebbe finita dove la barra laterale non può mostrarla, quindi l’unione è stata annullata. Non è cambiato nulla.';

  @override
  String mergeChangedCopy(String page, String notebook) {
    return 'Una copia precedente di «$page» è nel cestino di $notebook, con modifiche che questa unione sostituirebbe, quindi non è stato spostato nulla.';
  }

  @override
  String mergeChangedCopyHint(String notebook) {
    return 'Apri il cestino di $notebook, ripristina quella copia o eliminala, poi unisci di nuovo.';
  }

  @override
  String navMoveChangedCopy(String name, String notebook) {
    return 'Una copia precedente di «$name» nel cestino di $notebook contiene modifiche, quindi non è stata spostata. Prima ripristina quella copia o eliminala lì.';
  }

  @override
  String get nbmOneNote => 'OneNote';

  @override
  String get nbOneNoteFileType => 'Quaderno o sezione di OneNote';

  @override
  String get nbmRestoreBackup => 'Ripristina un backup';

  @override
  String get backupPickNotebook => 'Quale quaderno?';

  @override
  String get backupNone => 'Ancora nessun backup su questo dispositivo.';

  @override
  String backupRestoreTitle(String name) {
    return 'Ripristina «$name»';
  }

  @override
  String get backupRestoreNote =>
      'Torna come un nuovo quaderno. Nient’altro cambia.';

  @override
  String get oneNoteSignInNote =>
      'Gli account di scuola e lavoro di solito richiedono prima l’autorizzazione del loro reparto IT.';

  @override
  String get twoVersionsStatus => 'Scegli una versione';

  @override
  String get twoVersionsTitle => 'Scegli cosa tenere';

  @override
  String get twoVersionsBody =>
      'Due dispositivi hanno modificato questi riquadri nello stesso momento e le modifiche non si possono unire. Scegli cosa tenere per ciascuno.';

  @override
  String twoVersionsOnPage(String page) {
    return 'In «$page»';
  }

  @override
  String get twoVersionsKeepBoth => 'Tieni entrambe';

  @override
  String get twoVersionsKeepBothLine =>
      'L’altra versione viene aggiunta accanto, come secondo riquadro.';

  @override
  String get twoVersionsCurrent => 'Questa versione';

  @override
  String get twoVersionsOther => 'L’altra versione';

  @override
  String get twoVersionsRemoved => 'Eliminato in questa versione.';

  @override
  String get twoVersionsDrawing => 'Disegno';

  @override
  String get twoVersionsBox => 'Riquadro';

  @override
  String get twoVersionsKeep => 'Tieni';

  @override
  String get twoVersionsLater => 'Più tardi';

  @override
  String get keptDeletedBox =>
      'Un riquadro eliminato su un altro dispositivo è stato tenuto';

  @override
  String navBinItemKept(String kind) {
    return '$kind · tenuto perché è stato modificato dopo l’eliminazione';
  }

  @override
  String get serverSettingsTip => 'Impostazioni del server';

  @override
  String get serverOtherServer => 'Altro server';

  @override
  String get serverCodeFrom => 'Di quale server è il codice?';

  @override
  String get serverProposalsHeading => 'In attesa di un altro amministratore';

  @override
  String serverProposalBy(String name) {
    return 'Richiesto da $name';
  }

  @override
  String get serverProposalAgree => 'Accetta';

  @override
  String get serverProposalWithdraw => 'Ritira';

  @override
  String get serverProposalSent =>
      'In attesa che un altro amministratore accetti.';

  @override
  String get serverHeading => 'Server';

  @override
  String get serverJoinTitle => 'Unisciti con un codice o un link';

  @override
  String get serverAddress => 'Indirizzo del server';

  @override
  String get serverCode => 'Codice di accesso';

  @override
  String get serverCodeBadLetters =>
      'I codici non usano mai I, L, O, 0 o 1. Controlla il codice.';

  @override
  String get serverCodeTooLong => 'Un codice ha 7 cifre. Questo ne ha di più.';

  @override
  String serverJoinNamed(String name) {
    return 'Unisciti a «$name»';
  }

  @override
  String get serverYourName => 'Il tuo nome';

  @override
  String get serverOwnNotebookHint =>
      'È il tuo quaderno? Su un dispositivo che lo ha già, scegli invece Aggiungi dispositivo.';

  @override
  String get serverMemberId => 'Numero di membro';

  @override
  String get serverEmail => 'E-mail';

  @override
  String serverAskNote(String who, String org) {
    return 'A $who verrà chiesto di farti entrare. Le note qui sono conservate sul server di $org.';
  }

  @override
  String serverAskNoteAdmin(String org) {
    return 'A qualcuno di $org verrà chiesto di farti entrare. Le note qui sono conservate sul loro server.';
  }

  @override
  String serverKeptOn(String org) {
    return 'Le note qui sono conservate sul server di $org.';
  }

  @override
  String get serverAsk => 'Chiedi di unirti';

  @override
  String get serverJoinButton => 'Unisciti';

  @override
  String serverWaitingFor(String who) {
    return 'In attesa di $who';
  }

  @override
  String get serverWaiting => 'In attesa di risposta';

  @override
  String serverAskedAt(String what, String time) {
    return 'Hai chiesto di unirti a «$what» alle $time.';
  }

  @override
  String get serverWaitingBody =>
      'Puoi chiudere e continuare a lavorare. Openote ti avviserà quando sarai dentro e i quaderni compariranno nella barra laterale.';

  @override
  String get serverWithdraw => 'Ritira richiesta';

  @override
  String serverJoined(String name) {
    return 'Ti sei unito a «$name»';
  }

  @override
  String serverDeclined(String name) {
    return 'La tua richiesta di unirti a «$name» è stata rifiutata.';
  }

  @override
  String serverExpired(String name) {
    return 'La tua richiesta di unirti a «$name» è scaduta. Chiedi di nuovo con il codice.';
  }

  @override
  String get serverErrAddress =>
      'Non è un indirizzo di server. Controllalo e riprova.';

  @override
  String get serverErrCode => 'Un codice ha 7 cifre. Controllalo e riprova.';

  @override
  String get serverTryAgain => 'Riprova';

  @override
  String get serverErrOffline =>
      'Openote non è riuscito a raggiungere il server. Controlla l’indirizzo e la connessione.';

  @override
  String get serverErrUnknownCode =>
      'Questo server non conosce quel codice. Verificalo con chi te l’ha dato.';

  @override
  String get serverErrClosed =>
      'Quel codice non si può usare ora. Chiedine uno nuovo.';

  @override
  String get serverErrMemberId =>
      'Quel numero di membro non sembra corretto. Controllalo e riprova.';

  @override
  String get serverErrTaken =>
      'Qualcuno si è già unito con quel numero di membro. Chiedi al responsabile del tuo team.';

  @override
  String get serverErrAlready =>
      'Questo dispositivo si è già unito. I suoi quaderni sono nella barra laterale.';

  @override
  String get serverErrNoKeyStore =>
      'Questo dispositivo non è riuscito a conservare la chiave di accesso in modo sicuro, quindi non può unirsi.';

  @override
  String get serverErrUpdate => 'Aggiorna Openote per unirti a questo server.';

  @override
  String get serverErrWrongServer =>
      'Questo indirizzo ora appartiene a un’altra organizzazione, quindi Openote non lo userà.';

  @override
  String get serverErrBusy => 'Il server è occupato. Riprova tra un minuto.';

  @override
  String get serverErrGeneric =>
      'Qualcosa è andato storto sul server. Riprova.';

  @override
  String serverOn(String org) {
    return 'Su «$org»';
  }

  @override
  String get serverCanView => 'Può vedere';

  @override
  String get serverCanManage => 'Può modificare e condividere';

  @override
  String get shareAlsoManage =>
      'Può anche condividere, rinominare ed eliminare';

  @override
  String get serverCanEdit => 'Può modificare';

  @override
  String get serverConnecting => 'Connessione in corso';

  @override
  String get serverNotConnected =>
      'Non connesso. Le modifiche restano qui e vengono inviate dopo.';

  @override
  String get serverUpdate => 'Aggiorna Openote per continuare a sincronizzare';

  @override
  String serverNotSending(String why) {
    return 'Invio fermo. $why';
  }

  @override
  String get serverWhyTakenOver =>
      'Un’altra copia di Openote usa il posto di questo dispositivo sul server.';

  @override
  String get serverWhyMovedHere =>
      'Questo quaderno è stato spostato qui da una cartella cloud. Questo dispositivo può leggerlo qui, e le sue modifiche precedenti restano in quella cartella.';

  @override
  String get serverWhyOtherId =>
      'Questo dispositivo è cambiato da quando si è unito.';

  @override
  String get serverWhyFull =>
      'Il limite di spazio sul server è stato raggiunto. Le modifiche restano qui.';

  @override
  String serverFileHeld(String page) {
    return 'Un file in «$page» è troppo grande per lo spazio sul server. Resta su questo dispositivo e tutto il resto si sincronizza.';
  }

  @override
  String get serverWhyNoAccess =>
      'Non hai più accesso a questo quaderno. Quello che è su questo dispositivo resta qui.';

  @override
  String get serverWhyMoved =>
      'Il server si è spostato. Unisciti di nuovo con un nuovo codice.';

  @override
  String get serverWhyNoKey =>
      'Su questo dispositivo manca la chiave di accesso. Unisciti di nuovo con un codice.';

  @override
  String get readOnlyViewOnly =>
      'Puoi vedere questo quaderno, ma non modificarlo.';

  @override
  String get readOnlyOther => 'Questo quaderno non può essere modificato ora.';

  @override
  String get serverMoveButton => 'Sposta sul mio server';

  @override
  String serverMoveTitle(String name) {
    return 'Spostare «$name» sul tuo server?';
  }

  @override
  String serverMoveBody(String org) {
    return 'Si sincronizzerà tramite «$org». Resta anche su questo dispositivo e non viene eliminato nulla.';
  }

  @override
  String serverMoveLeaves(String folder) {
    return 'Su questo dispositivo smette di sincronizzarsi tramite $folder. Chiunque altro lo usi lì, compresi i tuoi altri dispositivi, avrà bisogno che tu condivida di nuovo l’accesso. La copia in $folder resta com’è.';
  }

  @override
  String get serverMoveConfirm => 'Sposta';

  @override
  String serverMoved(String name) {
    return '«$name» è stato spostato sul tuo server';
  }

  @override
  String get serverMoveFailed =>
      'Il quaderno non è stato spostato e su questo dispositivo non è cambiato nulla.';

  @override
  String get shareButton => 'Condividi';

  @override
  String shareTitle(String name) {
    return 'Condividi «$name»';
  }

  @override
  String get shareAskEach => 'Fai entrare tu ogni persona';

  @override
  String get shareMakeCode => 'Crea codice';

  @override
  String get shareNewCode => 'Nuovo codice';

  @override
  String get shareLetInWithoutAsking => 'Fai entrare senza chiedere';

  @override
  String get shareNewCodeTip =>
      'Crea un nuovo codice. Il vecchio smette di funzionare';

  @override
  String shareCopyLinkText(String name, String link, String code) {
    return 'Unisciti a «$name» in Openote: $link Oppure digita il codice $code.';
  }

  @override
  String get shareCopied => 'Codice e indirizzo del server copiati';

  @override
  String get shareLinkCopied => 'Link copiato';

  @override
  String get shareWaiting => 'In attesa';

  @override
  String shareAskedView(String time) {
    return 'Ha chiesto di vedere · $time';
  }

  @override
  String shareAskedEdit(String time) {
    return 'Ha chiesto di modificare · $time';
  }

  @override
  String get shareLetIn => 'Fai entrare';

  @override
  String get shareDecline => 'Rifiuta';

  @override
  String joinAskTitle(String name, String notebook) {
    return '$name ha chiesto di unirsi a «$notebook»';
  }

  @override
  String joinAskLetInDone(String name) {
    return 'Accesso dato a $name';
  }

  @override
  String get joinAskFailed =>
      'Impossibile raggiungere il server. Riprova o rispondi in Condividi.';

  @override
  String get joinAskNotNow => 'Non ora';

  @override
  String get sharePeople => 'Persone';

  @override
  String get shareOwner => 'Proprietario';

  @override
  String get shareRemove => 'Rimuovi';

  @override
  String get shareAskFirstTitle => 'Chiedere prima di far entrare qualcuno?';

  @override
  String shareAskFirstBody(String name) {
    return 'Chiunque abbia il codice entra senza chiedere, quindi $name potrebbe rientrare con esso. Se chiedi prima, il codice cambia e fai entrare tu ogni persona.';
  }

  @override
  String get shareAskFirst => 'Chiedimi prima';

  @override
  String get shareStop => 'Interrompi la condivisione';

  @override
  String shareStopTitle(String name) {
    return 'Interrompere la condivisione di «$name»?';
  }

  @override
  String get shareStopBody =>
      'Tutti tranne te lo perdono subito e entrambi i codici smettono di funzionare. Ciò che è sui loro dispositivi resta lì.';

  @override
  String serverShareAskNote(String who) {
    return 'A $who verrà chiesto di farti entrare. Il quaderno è conservato sul suo server.';
  }

  @override
  String get serverShareKeptOn =>
      'Il quaderno è conservato sul server del proprietario.';

  @override
  String get serverSetupTitle => 'Configura un server';

  @override
  String get serverSetupBody =>
      'Scrivi l’indirizzo del tuo nuovo server e il codice di configurazione che ti ha dato.';

  @override
  String get serverSetupCode => 'Codice di configurazione';

  @override
  String get serverSetupAbout => 'Il tuo server';

  @override
  String get serverKindPersonal => 'Personale';

  @override
  String get serverKindPersonalHint =>
      'I tuoi quaderni su tutti i tuoi dispositivi e le persone con cui li condividi';

  @override
  String get serverKindOrganisation => 'Organizzazione';

  @override
  String get serverKindOrganisationHint =>
      'Team e le persone che ne fanno parte. Una scuola, un’azienda, un club';

  @override
  String get serverSetupAutoUpdate => 'Aggiorna il server automaticamente';

  @override
  String get serverSetupName => 'Nome del server';

  @override
  String get serverSetupNameHelp =>
      'Ciò che le persone vedono quando si uniscono';

  @override
  String get serverRecoveryTitle => 'Il tuo codice di recupero';

  @override
  String get serverRecoveryBody =>
      'Se perdi tutti i dispositivi, questo codice è l’unico modo per rientrare. Conservalo in un posto sicuro, lontano da questo dispositivo.';

  @override
  String get serverRecoverySaved => 'L’ho salvato';

  @override
  String get serverSetupFinish => 'Configura';

  @override
  String serverSetupDone(String name) {
    return '«$name» è pronto';
  }

  @override
  String get serverErrSetupCode =>
      'Quel codice di configurazione non è corretto. Controllalo e riprova.';

  @override
  String get serverErrAlreadySetUp =>
      'Questo server è già configurato. Unisciti con un codice.';

  @override
  String get settingsServers => 'Server';

  @override
  String get settingsServersHint =>
      'I server a cui si è unito questo dispositivo';

  @override
  String serversJoinedAs(String name) {
    return 'Ti sei unito come $name';
  }

  @override
  String get serversAddDevice => 'Aggiungi dispositivo';

  @override
  String get serversForget => 'Dimentica';

  @override
  String serversForgetTitle(String name) {
    return 'Dimenticare «$name» su questo dispositivo?';
  }

  @override
  String get serversForgetBody =>
      'Questo dispositivo esce dal server. I suoi quaderni restano su questo dispositivo come quaderni normali, e non viene eliminato nulla. Per sincronizzarli di nuovo, unisciti con un nuovo codice.';

  @override
  String serversForgotten(String name) {
    return '«$name» dimenticato. I suoi quaderni sono ancora qui.';
  }

  @override
  String get serversForgetOld => 'Dimentica il vecchio server';

  @override
  String get addDeviceBody =>
      'Sul nuovo dispositivo, scegli Aggiungi quaderno, poi Unisciti con un codice o un link, e inserisci questo. Diventa te, con tutto ciò che puoi fare ora, amministratore compreso. I quaderni che hai creato arrivano con lui.';

  @override
  String get addDeviceExpiry => 'Funziona una volta, per 15 minuti.';

  @override
  String addDeviceReplaces(String device) {
    return 'Hai raggiunto il limite di dispositivi, quindi «$device» uscirà quando si unirà quello nuovo.';
  }

  @override
  String serverConnectedTo(String org) {
    return 'Connesso a «$org»';
  }

  @override
  String serverSyncsWhenOpen(String org) {
    return 'Si sincronizza con «$org» quando è aperto';
  }

  @override
  String get serverReadyOrg =>
      'Questo dispositivo si è unito come primo amministratore.';

  @override
  String get serverReadyOpen => 'Apri quaderni';

  @override
  String get serverWhereBody =>
      'Un server mantiene aggiornati i tuoi quaderni su tutti i tuoi dispositivi mentre scrivi e ti permette di condividerli con altre persone. Lo configuri una sola volta.';

  @override
  String get serverWhereCloudflareHint => 'Ti serve un account Cloudflare';

  @override
  String get serverWhereOwn => 'Un server che ho già';

  @override
  String get serverWhereOwnHint =>
      'Hai il suo indirizzo e il codice di configurazione';

  @override
  String get serverWhereNote =>
      'Chi gestisce il server può leggere ciò che contiene, come in qualsiasi unità condivisa.';

  @override
  String get cfConnectTitle => 'Collega il tuo account Cloudflare';

  @override
  String get cfKey => 'Token API';

  @override
  String cfKeyWorks(String name) {
    return 'Funziona con l’account «$name»';
  }

  @override
  String get cfAccount => 'Account';

  @override
  String get cfFree =>
      'A questo server si applicano il piano e i limiti di Cloudflare. Con il piano gratuito, superare un limite giornaliero lo mette in pausa fino al giorno dopo.';

  @override
  String get cfWorkingTitle => 'Configurazione del server in corso';

  @override
  String get cfStepName => 'Verificato che il nome sia libero';

  @override
  String cfStepUpload(String version) {
    return 'Openote Server $version caricato';
  }

  @override
  String get cfStepAddress => 'Indirizzo web attivato';

  @override
  String get cfStepReady => 'Il server risponde';

  @override
  String get cfWorkingNote => 'Circa un minuto.';

  @override
  String get cfTryAgain => 'Riprova';

  @override
  String get cfErrNoAccount =>
      'Questo accesso a Cloudflare non raggiunge alcun account. Esci e accedi con un altro.';

  @override
  String get cfErrNotReady =>
      'Il server non ha risposto in tempo. Riprova tra un minuto.';

  @override
  String get cfErrOffline =>
      'Openote non è riuscito a raggiungere Cloudflare. Controlla la connessione e riprova.';

  @override
  String get cfErrRefused =>
      'Cloudflare ha rifiutato quel passaggio. Riprova o controlla l’account su Cloudflare.';

  @override
  String get teamMaterial => 'Materiale del team';

  @override
  String get teamMyWork => 'Il mio lavoro';

  @override
  String get teamShared => 'Condiviso';

  @override
  String get teamMembers => 'Membri';

  @override
  String get teamGroups => 'Gruppi';

  @override
  String get teamFind => 'Cerca';

  @override
  String teamWaitingFor(String name) {
    return 'In attesa di $name';
  }

  @override
  String get teamWaiting => 'In attesa di entrare';

  @override
  String get teamEnded => 'Terminata. Puoi ancora leggerla.';

  @override
  String get teamViewOnly =>
      'Puoi vederlo. Solo un responsabile può modificarlo.';

  @override
  String get teamMenu => 'Menu del team';

  @override
  String get teamFoldAll => 'Comprimi tutto';

  @override
  String get teamPrevMember => 'Membro precedente, stessa pagina';

  @override
  String get teamNextMember => 'Membro successivo, stessa pagina';

  @override
  String teamMemberOf(int n, int total) {
    return '$n di $total';
  }

  @override
  String get serversEmptyTitle => 'Ancora nessun server';

  @override
  String get serversEmptyBody =>
      'Un server mantiene sincronizzati i tuoi quaderni su tutti i dispositivi e ti permette di condividerli. Configura il tuo o unisciti a uno con un codice.';

  @override
  String get serversConnected => 'Connesso';

  @override
  String get serversWhenOpen =>
      'Si sincronizza quando uno dei suoi quaderni è aperto';

  @override
  String get serverReadyJoined => 'Questo dispositivo si è unito.';

  @override
  String get serverReadyMoveTitle => 'Aggiungi un quaderno';

  @override
  String get serverReadyMoveBody =>
      'Apri i dettagli di un quaderno e scegli Sposta sul mio server.';

  @override
  String get serverReadyDeviceTitle => 'Aggiungi un altro dispositivo';

  @override
  String get serverReadyDeviceBody =>
      'L’altro dispositivo riceve un codice che funziona una volta. Non serve approvazione.';

  @override
  String get serverUpdatesButton => 'Aggiornamenti';

  @override
  String get serverUpdatesTitle => 'Aggiornamenti del server';

  @override
  String serverUpdatesVersion(String version) {
    return 'Questo server usa la versione $version.';
  }

  @override
  String get serverUpdatesUpToDate => 'È aggiornato.';

  @override
  String serverUpdatesReady(String version) {
    return 'La versione $version è pronta per l’installazione.';
  }

  @override
  String serverUpdatesReleased(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days giorni fa',
      one: 'ieri',
      zero: 'oggi',
    );
    return 'Pubblicata il $date ($_temp0)';
  }

  @override
  String get serverBackupsHeading => 'Backup';

  @override
  String get serverBackupsTitle => 'Backup del server';

  @override
  String serverBackupNightly(String time) {
    return 'Ogni notte alle $time';
  }

  @override
  String serverBackupKept(int keep) {
    String _temp0 = intl.Intl.pluralLogic(
      keep,
      locale: localeName,
      other: 'Conserva le ultime $keep notti',
      one: 'Conserva l’ultima notte',
    );
    return '$_temp0';
  }

  @override
  String serverBackupWorked(String when, String size) {
    return 'Ultimo backup riuscito: $when, $size';
  }

  @override
  String serverBackupFailed(String when) {
    return 'L’ultimo backup non è terminato ($when)';
  }

  @override
  String get serverBackupNone => 'Non è ancora stato eseguito alcun backup';

  @override
  String get serverBackupNow => 'Esegui backup ora';

  @override
  String get serverBackupKeyTitle => 'Salva la chiave dei backup';

  @override
  String get serverBackupKeyBody =>
      'I backup sono bloccati con questa chiave, quindi una cartella di backup copiata non è leggibile da sola. Ti servirà per ripristinare. Openote non può mostrarla di nuovo.';

  @override
  String get serverBackupKeyWarn =>
      'Conservala in un posto diverso da questo server. Senza, i backup non si possono ripristinare.';

  @override
  String get serverBackupKeySaved => 'Ho salvato la chiave';

  @override
  String get serverBackupKeyRow => 'Chiave dei backup';

  @override
  String serverBackupKeySet(String date) {
    return 'Creata il $date. Necessaria per ripristinare';
  }

  @override
  String get serverBackupKeyNone => 'I backup non sono ancora bloccati';

  @override
  String get serverBackupKeyMake => 'Crea una chiave';

  @override
  String get serverBackupKeyNew => 'Crea una nuova chiave';

  @override
  String get serverArchiveHeading => 'Archivio';

  @override
  String get serverArchiveBody =>
      'Un file bloccato con tutto ciò che c’è su questo server, per configurarne uno nuovo. Salvane uno ogni tanto, prima di averne bisogno.';

  @override
  String get serverArchiveSave => 'Salva un archivio';

  @override
  String get serverArchiveSaving =>
      'Salvataggio dell’archivio. Tieni aperta questa finestra.';

  @override
  String get serverArchiveSaved => 'Archivio salvato';

  @override
  String get serverArchiveKeyTitle => 'Salva la chiave dell’archivio';

  @override
  String get serverArchiveKeyBody =>
      'L’archivio è bloccato con questa chiave. Chi ha il file e questa chiave può leggere tutto, e senza la chiave nessuno può. Openote non può mostrarla di nuovo.';

  @override
  String get serverArchiveKeyWarn =>
      'Conservala separata dal file dell’archivio. Senza, l’archivio non si può aprire.';

  @override
  String get serverRestoreRow => 'Hai un archivio di un altro server?';

  @override
  String get serverRestoreRowBody =>
      'Porta tutti e tutto su questo server invece di iniziare da zero.';

  @override
  String get serverRestoreButton => 'Ripristina';

  @override
  String get serverRestoreTitle => 'Ripristina da un archivio';

  @override
  String get serverRestoreBody =>
      'Questo server è nuovo e vuoto, quindi non viene sostituito nulla. Scegli il file dell’archivio e digita la chiave mostrata al salvataggio.';

  @override
  String get serverRestoreCheckPeople =>
      'Le persone e i dispositivi che hai rimosso dopo il salvataggio di questo archivio potrebbero avere di nuovo accesso. Controlla Persone.';

  @override
  String get serverRestoreChoose => 'Scegli archivio';

  @override
  String get serverRestoreKey => 'Chiave dell’archivio';

  @override
  String get serverRestoreWorking =>
      'Ripristino in corso. Tieni aperta questa finestra.';

  @override
  String serverRestoreDone(String name) {
    return '$name è tornato. Tutti accedono di nuovo dai dispositivi che già usano. Se questo server ha un nuovo indirizzo, prima accede un amministratore con il codice di recupero, poi tutti si uniscono di nuovo con un nuovo codice.';
  }

  @override
  String get serverArchiveErrKey => 'Questa chiave non apre questo archivio.';

  @override
  String get serverArchiveErrDamaged =>
      'Questo archivio è danneggiato o proviene da un Openote più recente. Aggiorna questo server e riprova.';

  @override
  String get serverArchiveErrShort =>
      'Questo archivio finisce troppo presto. Scegli il file completo.';

  @override
  String get serverBackupRestoreTitle => 'Ripristina un backup';

  @override
  String get serverBackupRestoreBody =>
      'Questo sostituisce tutto su questo server con il backup scelto: persone, quaderni e file. Ciò che è cambiato da allora sparisce dal server, e i dispositivi inviano di nuovo le proprie copie. Quello che c’è ora viene messo da parte sul disco del server, non eliminato.';

  @override
  String get serverBackupRestoreKey => 'Chiave dei backup';

  @override
  String serverBackupRestoreType(String name) {
    return 'Digita $name per confermare';
  }

  @override
  String get serverBackupRestoreStarted =>
      'Ripristino in corso. Il server si riavvia tra un momento, poi accedi di nuovo se richiesto.';

  @override
  String get serverBackupRestoreManual =>
      'Il backup è pronto. Riavvia il server per completare il ripristino.';

  @override
  String get serverBackupRestoreErrName =>
      'Questo backup non è utilizzabile. Scegline un altro.';

  @override
  String get serverBackupRestoreErrKey =>
      'Questa chiave non apre questo backup.';

  @override
  String get serverBackupRunning => 'Backup in corso…';

  @override
  String get serverBackupOpening =>
      'Apertura di un backup da ripristinare. Il server si riavvia quando è pronto…';

  @override
  String get serverBackupRestoreFailed =>
      'L’ultimo ripristino non è riuscito. Sul server non è cambiato nulla.';

  @override
  String get serverBackupBad => 'danneggiato';

  @override
  String get serverBackupLocked => 'bloccato';

  @override
  String get serverBackupCheckedTip =>
      'Aperto e controllato dopo la creazione. La tua chiave dei backup non viene provata qui.';

  @override
  String get serverBackupChecked => 'Aperto e controllato';

  @override
  String get serverBackupCheckFailed =>
      'Aperto dopo la creazione, con un problema. Esegui di nuovo il backup ora.';

  @override
  String get serversChangeAddress => 'Cambia indirizzo';

  @override
  String get serverAddressBody =>
      'Usalo quando il server è stato spostato. Openote controlla che il nuovo indirizzo contenga questa stessa organizzazione prima di inviare qualsiasi cosa. Ciò che non è ancora stato inviato resta su questo dispositivo e viene inviato appena connesso.';

  @override
  String get serverAddressField => 'Nuovo indirizzo';

  @override
  String get serverAddressRun => 'Cambia';

  @override
  String get serverAddressDone => 'Ora si usa il nuovo indirizzo';

  @override
  String get serverErrNoServerKey =>
      'Questo dispositivo non conosce ancora la chiave di questo server, quindi non può sapere se il nuovo indirizzo è lo stesso server. Unisciti di nuovo con un nuovo codice.';

  @override
  String get serverErrUnknownDevice =>
      'Il server a quell’indirizzo non conosce questo dispositivo. Unisciti di nuovo con un nuovo codice.';

  @override
  String get serverRollbackHeading => 'Torna indietro nel tempo';

  @override
  String serverRollbackBody(int days) {
    return 'Cloudflare conserva la cronologia di questo server per $days giorni. Puoi riportare tutto com’era in un momento precedente.';
  }

  @override
  String serverRollbackLast(String when, String who) {
    return 'Ultimo ripristino a $when, richiesto da $who.';
  }

  @override
  String serverRollbackKept(String until) {
    return 'Lo stato precedente resta disponibile fino al $until. Solo il codice di configurazione dell’account di hosting e il codice di recupero possono ripristinarlo, non chi ha eseguito l’accesso qui.';
  }

  @override
  String get serverRollbackButton => 'Torna indietro';

  @override
  String get serverRollbackTitle => 'Torna a un momento precedente';

  @override
  String get serverRollbackWarn =>
      'Tutto su questo server, persone, dispositivi, quaderni e impostazioni, torna com’era nel momento scelto. Ciò che è stato scritto da allora viene tolto dal server, e i dispositivi inviano di nuovo le proprie copie. Lo stato attuale viene messo da parte per 30 giorni, fuori dalla portata di chiunque sia connesso.';

  @override
  String get serverRollbackDay => 'Giorno';

  @override
  String serverRollbackAt(String when) {
    return 'Torna a $when';
  }

  @override
  String get serverRollbackTime => 'Ora';

  @override
  String get serverRollbackStarted =>
      'Ritorno in corso. Il server riparte tra un momento; accedi di nuovo se richiesto.';

  @override
  String get serverRollbackErr =>
      'Questo momento non è utilizzabile. Scegline un altro.';

  @override
  String get serverArchiveAutoBody =>
      'Oppure tieni una copia in una cartella di questo dispositivo, circa una al giorno finché Openote è aperto.';

  @override
  String get serverArchiveAutoTip =>
      'Se Google Drive, OneDrive o SharePoint sincronizza la cartella, le copie restano anche fuori da questo dispositivo';

  @override
  String serverArchiveAutoOn(String folder) {
    return 'Una copia viene salvata circa una volta al giorno in $folder.';
  }

  @override
  String serverArchiveAutoLast(String when) {
    return 'Ultima copia $when.';
  }

  @override
  String get serverArchiveAutoNone => 'Nessuna copia salvata finora.';

  @override
  String get serverArchiveAutoProblem =>
      'L’ultimo tentativo non è riuscito. Controlla che la cartella esista ancora e che il server sia raggiungibile.';

  @override
  String get serverArchiveAutoStart => 'Tieni copie in una cartella';

  @override
  String get serverArchiveAutoStop => 'Interrompi';

  @override
  String get serverArchiveAutoKeyBody =>
      'Ogni copia salvata nella cartella è protetta con questa chiave. Conservala in un posto sicuro che non sia questo dispositivo: senza di essa nessuna copia può essere aperta. Anche questo dispositivo la tiene, solo per poter fare ogni nuova copia.';

  @override
  String get serverOffsiteBody =>
      'Oppure fai inviare ogni giorno al server una copia in un altro posto.';

  @override
  String get serverOffsiteHow =>
      'Ogni copia è bloccata. Per ripristinarla, scegli tutte le sue pagine numerate quando configuri un nuovo server.';

  @override
  String get serverOffsiteS3Hint => 'Amazon S3, Cloudflare R2, Backblaze B2';

  @override
  String get serverOffsiteDavHint => 'Nextcloud e altri';

  @override
  String get serverOffsiteButton => 'Copia in un altro posto';

  @override
  String get serverOffsiteKindS3 => 'Compatibile con S3';

  @override
  String get serverOffsiteKindDav => 'WebDAV';

  @override
  String get serverOffsiteAddress => 'Indirizzo';

  @override
  String get serverOffsiteBucket => 'Bucket';

  @override
  String get serverOffsiteRegion => 'Regione (facoltativa)';

  @override
  String get serverOffsiteFolder => 'Cartella (facoltativa)';

  @override
  String get serverOffsiteUser => 'Chiave di accesso o nome utente';

  @override
  String get serverOffsiteSecret => 'Chiave segreta o password';

  @override
  String get serverOffsiteSave => 'Salva e prova';

  @override
  String serverOffsiteWhere(String where) {
    return 'Copia verso $where.';
  }

  @override
  String serverOffsiteFailed(String when) {
    return 'La copia del $when non è riuscita. Riproverà più tardi.';
  }

  @override
  String get serverOffsiteRunning => 'Copia in corso.';

  @override
  String get serverOffsiteNone => 'Ancora nulla copiato.';

  @override
  String get serverOffsiteNow => 'Copia ora';

  @override
  String get serverOffsiteKeyBody =>
      'Ogni copia salvata dal server è protetta con questa chiave. Conservala in un posto sicuro che non sia questo server: senza di essa nessuna copia può essere aperta. Anche il server la tiene, solo per proteggere ogni copia.';

  @override
  String get serverOffsiteErrUrl =>
      'Questo indirizzo non è utilizzabile. Deve iniziare con https e non essere in una rete privata.';

  @override
  String get serverOffsiteErrReach =>
      'Non ha funzionato. Controlla l’indirizzo e l’accesso.';

  @override
  String get serverOffsiteErrField => 'Controlla i dati e riprova.';

  @override
  String serverUpdatesInstalling(String version) {
    return 'Installazione della versione $version. I quaderni si riconnettono da soli al termine.';
  }

  @override
  String serverUpdatesFailed(String version) {
    return 'L’ultimo aggiornamento non è stato installato, quindi il server è rimasto alla versione $version. Puoi riprovare.';
  }

  @override
  String get serverUpdatesSetUpAgain =>
      'Questo server è stato configurato prima che i server potessero aggiornarsi da soli. Usa Configura un server ancora una volta con lo stesso account Cloudflare. I suoi quaderni e le persone restano.';

  @override
  String get serverUpdatesCannot =>
      'Questo server non può aggiornarsi da solo dove è in esecuzione. Aggiornalo lì.';

  @override
  String serverUpdatesInstallTitle(String version) {
    return 'Aggiornare il server alla $version?';
  }

  @override
  String get serverUpdatesInstallBody =>
      'Il server fa un backup, poi si riavvia con la nuova versione. I quaderni di tutti si fermano e poi si riconnettono. Se la nuova versione non si avvia, il server torna da solo a questa.';

  @override
  String get serverUpdatesAutoOffTitle =>
      'Interrompere gli aggiornamenti automatici?';

  @override
  String get serverUpdatesAutoOffBody =>
      'Installerai tu ogni aggiornamento da qui, anche le correzioni di sicurezza.';

  @override
  String get serverUpdatesAutoOff => 'Disattiva';

  @override
  String get serverPage => 'Pagina del server';

  @override
  String get serverPageTip => 'Apri la pagina web del server nel browser';

  @override
  String get serverOpenTip => 'Vedi i suoi quaderni e le impostazioni';

  @override
  String get serverNotebooksToJoin => 'Quaderni a cui puoi unirti';

  @override
  String get serverNoNotebooks => 'Ancora nessuno.';

  @override
  String get serverRailAdmins => 'Per gli amministratori';

  @override
  String get serverPageAccount => 'Account';

  @override
  String get serverSearchNotebooks => 'Cerca quaderni';

  @override
  String get serverSearchNone => 'Nessun quaderno corrisponde.';

  @override
  String get serverAddMenu => 'Aggiungi';

  @override
  String get serverAdvancedLead =>
      'Impostazioni che la maggior parte dei server non cambia mai.';

  @override
  String get serverDevicesMaxTitle => 'Dispositivi per persona';

  @override
  String get serverNewTeam => 'Nuovo team';

  @override
  String get serverTeamNameHint => 'Nome del team';

  @override
  String serverTeamMade(String name) {
    return 'Creato «$name»';
  }

  @override
  String get serverTeamJoinCodeHint =>
      'Le persone lo usano per chiedere di entrare';

  @override
  String get serverNewCollection => 'Nuova raccolta';

  @override
  String get serverCollectionNameHint => 'Nome della raccolta';

  @override
  String get serverMoveTo => 'Sposta in';

  @override
  String get serverNoCollection => 'Nessuna raccolta';

  @override
  String get serverCollectionDelete => 'Elimina raccolta';

  @override
  String get shareFoundBy => 'Trovato da';

  @override
  String get shareFoundByAll => 'Tutti';

  @override
  String get serverOnThisDevice => 'Su questo dispositivo';

  @override
  String get serverAddToDevice => 'Aggiungi a questo dispositivo';

  @override
  String get serverJoinNow => 'Unisciti';

  @override
  String get serverOthersMayAdd =>
      'Consenti ad altri di aggiungere i propri quaderni';

  @override
  String get serverOthersMayAddHint =>
      'Le persone con cui condividi un quaderno possono tenere qui anche i propri.';

  @override
  String serverAddedToDevice(String title) {
    return '«$title» ora è su questo dispositivo';
  }

  @override
  String get shareFindHeading => 'Chi può trovarlo';

  @override
  String get sharePrivate => 'Privato';

  @override
  String get sharePrivateHint => 'Solo chi ha un codice può unirsi';

  @override
  String get shareDiscoverable => 'Visibile';

  @override
  String get shareDiscoverableHint =>
      'Tutti su questo server possono vederlo e unirsi';

  @override
  String get serverSetupUpdatedTitle => 'Il tuo server è aggiornato';

  @override
  String serverSetupUpdatedBody(String version) {
    return 'Ora usa la versione $version. I suoi quaderni, le persone e gli accessi restano come prima.';
  }

  @override
  String get serverSetupUpdatedJoin =>
      'Per usarlo su questo dispositivo, unisciti con un codice.';

  @override
  String nbdRemoveServerBody(String server) {
    return 'Resta su «$server» e sugli altri tuoi dispositivi. Aggiungilo di nuovo qui da Server.';
  }

  @override
  String nbdRefuseUnsentServer(String server) {
    return 'Le tue ultime modifiche non sono ancora su «$server», quindi il quaderno non è stato rimosso. Riprova quando sei online.';
  }

  @override
  String get serverRoleAdmin => 'Amministratore';

  @override
  String get serverRoleLead => 'Responsabile';

  @override
  String get serverRoleMember => 'Membro';

  @override
  String get serverRoleOwner => 'Proprietario';

  @override
  String get serverRoleGuest => 'Condiviso con te';

  @override
  String get serverYourDevices => 'I tuoi dispositivi';

  @override
  String get serverThisDevice => 'Questo dispositivo';

  @override
  String serverLastSeen(String date) {
    return 'Usato l’ultima volta il $date';
  }

  @override
  String get serverSignOut => 'Disconnetti';

  @override
  String get serverSignOutBody =>
      'Smette di sincronizzarsi con questo server finché non si unisce di nuovo con un codice. Sul server non viene eliminato nulla.';

  @override
  String serverDevicesUsed(int used, int max) {
    return '$used di $max dispositivi in uso';
  }

  @override
  String serverDevicesEach(int count) {
    return '$count a persona';
  }

  @override
  String get serverDevicesMaxTip =>
      'Quanti dispositivi può usare ogni persona. Abbassarlo non disconnette nessuno.';

  @override
  String get serverAskedStaff => 'Ha chiesto di unirsi come personale';

  @override
  String get serverAskedTeam => 'Ha chiesto di unirsi a un team';

  @override
  String get serverStaffCode => 'Codice per il personale';

  @override
  String get serverStaffCodeHint =>
      'Chi entra con questo codice aspetta che tu lo faccia entrare';

  @override
  String get serverStaffNoCode => 'Ancora nessun codice';

  @override
  String serverStaffCopyText(String address, String code) {
    return 'Unisciti al mio server Openote come personale: apri Openote, scegli Aggiungi quaderno, poi Unisciti con un codice o un link, e digita $address e $code.';
  }

  @override
  String serverMakeAdminTitle(String name) {
    return 'Rendere $name amministratore?';
  }

  @override
  String get serverMakeAdminBody =>
      'Gli amministratori possono far entrare persone, cambiarne i ruoli, e modificare e aggiornare tutto il server.';

  @override
  String serverUnmakeAdminTitle(String name) {
    return 'Togliere a $name il ruolo di amministratore?';
  }

  @override
  String get serverUnmakeAdminBody =>
      'Non potrà più far entrare persone né modificare il server. I suoi quaderni restano suoi.';

  @override
  String get serverChangeRole => 'Cambia';

  @override
  String get serverSuspend => 'Sospendi';

  @override
  String get serverResume => 'Riattiva';

  @override
  String get serverSuspended => 'Sospeso';

  @override
  String serverSuspendTitle(String name) {
    return 'Sospendere $name?';
  }

  @override
  String get serverSuspendBody =>
      'Non potrà accedere né sincronizzare finché non la riattivi. Nulla di suo viene eliminato.';

  @override
  String get serverYouOwn => 'È tuo';

  @override
  String get serverYouManage => 'Lo gestisci tu';

  @override
  String get shareFindersCan => 'Chi lo trova';

  @override
  String get shareOpenAll => 'Chi ha un codice, o lo trova, entra';

  @override
  String get shareOpenTip => 'Attivarlo o disattivarlo cambia anche i codici';

  @override
  String get serverSetUpAgain => 'Configura di nuovo';

  @override
  String get serverSetUpAgainTip =>
      'Installa il server di questa app con lo stesso account Cloudflare. Quaderni e persone restano.';

  @override
  String get cfErrNewer =>
      'Questo server ha già una versione più recente di quella di questa app, quindi non è cambiato nulla. Aggiorna Openote e riprova.';

  @override
  String get serverSignInGoogle => 'Accedi con Google';

  @override
  String get serverSignInMicrosoft => 'Accedi con Microsoft';

  @override
  String get serverSignInTitle => 'Accesso in corso';

  @override
  String get serverSignInBody =>
      'Completa l’accesso nel browser. Poi torna a Openote.';

  @override
  String get serverSignInAgain => 'Riapri il browser';

  @override
  String get serverSignInOffered =>
      'Questo server permette anche di accedere con un account.';

  @override
  String get serverErrSignInRequired =>
      'Questo server chiede prima di accedere con Google o Microsoft.';

  @override
  String get serverSignInWrongDomain =>
      'Questo server non accetta quell’account.';

  @override
  String get serverSignInNoAccount =>
      'Questo server non conosce quell’account. Chiedi a un amministratore di farti entrare.';

  @override
  String get serverSignInNotVerified =>
      'L’indirizzo email di quell’account non è verificato.';

  @override
  String get serverSignInTaken =>
      'Quell’account è già collegato a un’altra persona qui.';

  @override
  String get serverSignInCancelled => 'L’accesso è stato annullato.';

  @override
  String get serverSignInExpired =>
      'L’accesso ha richiesto troppo tempo. Riprova.';

  @override
  String get serverSignInProviderError =>
      'Google o Microsoft non ha risposto correttamente. Riprova.';

  @override
  String get serverSignInButton => 'Accesso con account';

  @override
  String get serverSignInButtonTip =>
      'Accedere sui nuovi dispositivi con Google o Microsoft';

  @override
  String get serverSignInSettingsTitle => 'Accedi con Google o Microsoft';

  @override
  String get serverSignInSettingsBody =>
      'Su un nuovo dispositivo si accede con il proprio account invece di digitare un codice. Ogni dispositivo mantiene la propria chiave.';

  @override
  String get serverSignInNotSetUp =>
      'Non configurato. Un amministratore può attivarlo.';

  @override
  String get serverSignInMine => 'Il tuo account';

  @override
  String serverSignInLinked(String email) {
    return 'Collegato: $email';
  }

  @override
  String get serverSignInNotLinked =>
      'Non ancora collegato. Collegalo per accedere con esso su altri dispositivi.';

  @override
  String get serverSignInLink => 'Collega il mio account';

  @override
  String get serverSignInUnlink => 'Scollega';

  @override
  String get serverSignInTenant => 'Directory Microsoft';

  @override
  String get serverSignInTenantHelp =>
      'L’ID della directory o il dominio della tua organizzazione';

  @override
  String get serverSignInClientId => 'ID client';

  @override
  String get serverSignInSecret => 'Segreto client';

  @override
  String get serverSignInSecretSaved => 'Salvato. Lascia vuoto per mantenerlo.';

  @override
  String get serverSignInDomains => 'Domini email autorizzati';

  @override
  String get serverSignInDomainsHelp =>
      'Separali con virgole, ad esempio example.org. Chi ne ha uno può accedere e ottiene un account.';

  @override
  String get serverSignInRequire => 'Le nuove persone devono accedere così';

  @override
  String get serverSignInRequireHint =>
      'Un codice da solo non fa più entrare una persona nuova.';

  @override
  String get serverSignInRedirect =>
      'Registra questo indirizzo presso Google o Microsoft';

  @override
  String get serverSignInSave => 'Salva';

  @override
  String get serverSignInTurnOff => 'Disattiva';

  @override
  String get serverSignInTurnOffBody =>
      'Le persone non potranno più accedere sui nuovi dispositivi con Google o Microsoft. Gli account già collegati restano collegati.';

  @override
  String get serverSignInCustomOffBody =>
      'Tutti restano connessi sui dispositivi che usano ora. Su un dispositivo nuovo serve un codice di un amministratore.';

  @override
  String get hintCapitalsText => 'Openote mette la maiuscola a inizio frase.';

  @override
  String get hintTurnOff => 'Disattiva';

  @override
  String get serverShareSpace => 'Spazio a persona';

  @override
  String get serverShareSpaceTip =>
      'Quanto spazio può usare ogni persona con cui condividi. Abbassarlo non elimina nulla.';

  @override
  String serverSpaceEach(int gb) {
    return '$gb GB';
  }

  @override
  String get serverErrNeedsApproval =>
      'Questo aspetta il consenso di un amministratore già affermato. È stato interpellato.';

  @override
  String get serverApprovalsHeading => 'Grandi modifiche in attesa';

  @override
  String get serverApprovalNotebookDelete => 'Eliminare un quaderno';

  @override
  String get serverApprovalSpaceArchive => 'Archiviare un team';

  @override
  String get serverApprovalBackupRestore => 'Ripristinare un backup';

  @override
  String get serverApprovalBackupKey => 'Cambiare la chiave dei backup';

  @override
  String get serverApprovalServerExport =>
      'Salvare una copia di tutto il server';

  @override
  String get serverApprovalServerUpdate => 'Aggiornare il server';

  @override
  String get serverApprovalUpdatesSettings =>
      'Cambiare gli aggiornamenti automatici';

  @override
  String get serverApprovalSigninConfig =>
      'Cambiare chi può accedere con Google o Microsoft';

  @override
  String get serverApprovalSigninOff =>
      'Disattivare l’accesso con Google o Microsoft';

  @override
  String get serverApprovalLimits => 'Abbassare un limite';

  @override
  String get serverApprovalOther => 'Una modifica importante';

  @override
  String get serverApprovalAgreeTrust => 'Accettare e fidarsi';

  @override
  String serverApprovalAgreeTrustTip(String name) {
    return 'Accettare e non chiedere più per $name d’ora in poi';
  }

  @override
  String serverNewAdminUntil(String date) {
    return 'Nuovo amministratore fino al $date. Le modifiche importanti aspettano un altro amministratore.';
  }

  @override
  String get serverTrust => 'Fidarsi';

  @override
  String get serverTrustTip => 'Smette di chiedere per questo amministratore';

  @override
  String get serverActivityButton => 'Attività';

  @override
  String get serverActivityTitle => 'Attività';

  @override
  String serverActivityIntact(String n) {
    return 'Il registro è completo. Controllato fino alla voce $n.';
  }

  @override
  String get serverActivityCut =>
      'Il registro è più corto o diverso dall’ultima volta che questo dispositivo lo ha visto. Avvisa gli altri amministratori.';

  @override
  String get serverActivityChanged =>
      'Una voce del registro è stata modificata. Avvisa gli altri amministratori.';

  @override
  String get serverActivitySignature =>
      'Il registro non è firmato con la chiave di questo server. Avvisa gli altri amministratori.';

  @override
  String get serverActivitySave => 'Salvare una copia del registro';

  @override
  String get serverActivitySaved => 'Salvato.';

  @override
  String get serverActivityEmpty => 'Ancora niente.';

  @override
  String get serverActivityChecking => 'Controllo del registro';

  @override
  String serverActNotebookCreate(String who, String name) {
    return '$who ha creato il quaderno $name';
  }

  @override
  String serverActNotebookDelete(String who, String name) {
    return '$who ha eliminato il quaderno $name';
  }

  @override
  String serverActRole(String who) {
    return '$who ha cambiato il ruolo di qualcuno';
  }

  @override
  String serverActSuspend(String who) {
    return '$who ha sospeso qualcuno';
  }

  @override
  String serverActResume(String who) {
    return '$who ha riammesso qualcuno';
  }

  @override
  String serverActJoin(String who) {
    return '$who ha fatto entrare qualcuno';
  }

  @override
  String serverActCode(String who) {
    return '$who ha creato un codice';
  }

  @override
  String serverActDevice(String who) {
    return '$who ha disconnesso un dispositivo';
  }

  @override
  String serverActUpdate(String who) {
    return '$who ha aggiornato il server';
  }

  @override
  String serverActBackup(String who) {
    return '$who ha fatto il backup del server';
  }

  @override
  String serverActRestore(String who) {
    return '$who ha ripristinato un backup';
  }

  @override
  String serverActBackupKey(String who) {
    return '$who ha cambiato la chiave dei backup';
  }

  @override
  String serverActExport(String who) {
    return '$who ha salvato una copia di tutto il server';
  }

  @override
  String serverActSignin(String who) {
    return '$who ha cambiato l’accesso con Google o Microsoft';
  }

  @override
  String serverActRequest(String who, String what) {
    return '$who ha chiesto: $what';
  }

  @override
  String serverActAgreed(String who) {
    return '$who ha accettato una richiesta';
  }

  @override
  String serverActDeclined(String who) {
    return '$who ha rifiutato una richiesta';
  }

  @override
  String serverActTrust(String who) {
    return '$who si è fidato di un amministratore';
  }

  @override
  String serverActSettings(String who) {
    return '$who ha cambiato un’impostazione';
  }

  @override
  String serverActSignedOutAll(String who) {
    return '$who ha disconnesso tutti';
  }

  @override
  String serverActOther(String who) {
    return '$who ha cambiato qualcosa su questo server';
  }

  @override
  String get serverActServer => 'Il server';

  @override
  String cfErrTaken(String name) {
    return 'Questo account ha già qualcosa chiamato «$name» che non è un server Openote. Openote non lo modificherà. Scegli un altro nome.';
  }

  @override
  String get cfErrNameBad =>
      'Usa solo lettere, numeri e trattini. Non può iniziare né finire con un trattino.';

  @override
  String cfAddressIs(String address) {
    return 'Il suo indirizzo sarà $address';
  }

  @override
  String get cfDifferentToken => 'Usa un altro token';

  @override
  String get serverMoveChoose => 'Scegli su quale server metterlo.';

  @override
  String get cfSignIn => 'Accedi con Cloudflare';

  @override
  String get cfSignInBody =>
      'Accedi a Cloudflare nel browser. Openote configura il server. Resta connesso su questo dispositivo per aggiornare il server in seguito. Puoi uscire in qualsiasi momento.';

  @override
  String cfSignInSaid(String said) {
    return 'Cloudflare ha risposto: $said';
  }

  @override
  String get signInPageOpen => 'Apri Openote';

  @override
  String addrNameTakenTry(String name, String suggestion) {
    return '«$name» è già usato in questo account. Non è stato cambiato nulla. Prova $suggestion.';
  }

  @override
  String get addrTakenNoneFree =>
      'Tutti gli indirizzi simili sono già usati in questo account. Prova un altro nome.';

  @override
  String get cfErrNotFoundHere =>
      'Quel server non è in questo account Cloudflare. Accedi all’account in cui è stato configurato.';

  @override
  String get cfErrNoRightsSignIn =>
      'Il tuo accesso a Cloudflare non include un’autorizzazione che serve a Openote. Esci e accedi di nuovo. Non è stato modificato nulla.';

  @override
  String get cfErrSignInEnded =>
      'Il tuo accesso a Cloudflare è scaduto. Accedi di nuovo.';

  @override
  String get cfStepCheckSignIn => 'Accesso e account controllati';

  @override
  String get serverUpdatesSignIn =>
      'Per aggiornare questo server, accedi a Cloudflare. Non viene conservato nulla sul server né su questo dispositivo.';

  @override
  String get serverUpdateSignInButton => 'Aggiorna con Cloudflare';

  @override
  String get cfTokenForgotten =>
      'Openote non conserva più un token di Cloudflare. Quello salvato su questo dispositivo è stato rimosso. Puoi eliminarlo anche in Cloudflare, in Il mio profilo e Token API.';

  @override
  String get navIconAndColour => 'Icona e colore';

  @override
  String get navAddDivider => 'Aggiungi separatore';

  @override
  String get navDivider => 'Separatore';

  @override
  String get navAddLabel => 'Aggiungi etichetta';

  @override
  String get settingsSidebarIcons => 'Icone nella barra laterale';

  @override
  String get iconOwn => 'Icona abituale';

  @override
  String get iconEmoji => 'Emoji';

  @override
  String get iconNoColour => 'Nessun colore';

  @override
  String get iconBook => 'Libro';

  @override
  String get iconSchool => 'Scuola';

  @override
  String get iconScience => 'Scienza';

  @override
  String get iconBiology => 'Biologia';

  @override
  String get iconMaths => 'Matematica';

  @override
  String get iconFunction => 'Somma';

  @override
  String get iconCode => 'Codice';

  @override
  String get iconGlobe => 'Globo';

  @override
  String get iconLaw => 'Diritto';

  @override
  String get iconArt => 'Arte';

  @override
  String get iconMusic => 'Musica';

  @override
  String get iconFilm => 'Film';

  @override
  String get iconSport => 'Sport';

  @override
  String get iconFood => 'Cibo';

  @override
  String get iconTravel => 'Viaggi';

  @override
  String get iconWork => 'Lavoro';

  @override
  String get iconHome => 'Casa';

  @override
  String get iconMoney => 'Denaro';

  @override
  String get iconHeart => 'Cuore';

  @override
  String get iconNature => 'Natura';

  @override
  String get iconIdea => 'Idea';

  @override
  String get iconStar => 'Stella';

  @override
  String get serverWhereDockerHint => 'Su un dispositivo tuo';

  @override
  String get dkTitle => 'Docker';

  @override
  String get dkMissing =>
      'Docker esegue il server. Installalo e aprilo. Questa schermata prosegue da sola.';

  @override
  String get dkLooking => 'Cerco Docker.';

  @override
  String get dkStarting =>
      'Openote sta aprendo Docker. Il primo avvio può richiedere un minuto.';

  @override
  String get dkLookingLine => 'Cerco Docker';

  @override
  String get dkFoundLine => 'Docker trovato';

  @override
  String get dkRunningLine => 'Docker in esecuzione';

  @override
  String get dkGet => 'Scarica Docker';

  @override
  String get dkPickAddress => 'Scegli un indirizzo';

  @override
  String get dkAddressName => 'Nome';

  @override
  String get dkAddressZone => 'Indirizzo web';

  @override
  String get dkNoZones =>
      'Questo account non ha ancora un indirizzo web. Aggiungine uno in Cloudflare, poi incolla di nuovo il token.';

  @override
  String get dkStepDocker => 'Docker in esecuzione';

  @override
  String get dkStepDownload => 'Server scaricato';

  @override
  String get dkStepServer => 'Server avviato';

  @override
  String get dkStepTunnel => 'Indirizzo creato';

  @override
  String get dkStepReady => 'Provato dall’esterno';

  @override
  String get dkErrPull =>
      'Docker non è riuscito a scaricare il server. Controlla che questo dispositivo sia online.';

  @override
  String dkErrTaken(String name) {
    return '$name è già usato da qualcos’altro. Non è stato cambiato nulla.';
  }

  @override
  String get dkErrNotReady =>
      'Il server non ha risposto dall’esterno. Riprova tra un minuto.';

  @override
  String get dkErrFiles =>
      'Openote non è riuscito a salvare il server su questo dispositivo.';

  @override
  String get dkErrOff => 'Docker si è fermato. Aprilo e riprova.';

  @override
  String get dkErrRun => 'Docker non è riuscito ad avviare il server.';

  @override
  String get dkChangeAddress => 'Cambia indirizzo';

  @override
  String get dkDeviceOn =>
      'Gli altri possono raggiungerlo solo finché questo dispositivo è acceso.';

  @override
  String get dkErrNoRights =>
      'Il tuo accesso a Cloudflare non può creare l’indirizzo. Esci e accedi di nuovo.';

  @override
  String get insertFlowchart => 'Diagramma di flusso';

  @override
  String get flowShape => 'Forma';

  @override
  String get flowStart => 'Inizio o fine';

  @override
  String get flowStep => 'Passaggio';

  @override
  String get flowDecision => 'Decisione';

  @override
  String get flowInput => 'Input o output';

  @override
  String get flowDocument => 'Documento';

  @override
  String get flowData => 'Dati salvati';

  @override
  String get flowSub => 'Altro diagramma di flusso';

  @override
  String get flowJump => 'Salto';

  @override
  String get flowRoute => 'Percorso';

  @override
  String get flowRouteElbow => 'Ad angoli';

  @override
  String get flowRouteStraight => 'Dritta';

  @override
  String get flowRouteCurve => 'Curva';

  @override
  String get flowHeads => 'Punte di freccia';

  @override
  String get flowHeadsEnd => 'Alla fine';

  @override
  String get flowHeadsBoth => 'A entrambe le estremità';

  @override
  String get flowHeadsNone => 'Senza punte';

  @override
  String get flowLine => 'Linea';

  @override
  String get flowLineSolid => 'Continua';

  @override
  String get flowLineDashed => 'Tratteggiata';

  @override
  String get flowColourNone => 'Nessun colore';

  @override
  String flowAdd(String keys) {
    return 'Forma successiva ($keys)';
  }

  @override
  String a11yFlowShape(String shape, String text) {
    return '$shape: $text';
  }

  @override
  String a11yFlowArrow(String from, String to) {
    return 'Freccia da $from a $to';
  }

  @override
  String get a11yFlowNothing => 'niente';

  @override
  String get kmFlowNext => 'Aggiungi la forma successiva in quella direzione';

  @override
  String get flowYes => 'Sì';

  @override
  String get flowNo => 'No';

  @override
  String get serverUnblockJoin => 'Sblocca l’adesione';

  @override
  String get serverUnblockJoinTip =>
      'Permette di riprovare a chi ha digitato troppe volte un codice errato';

  @override
  String get serverUnblockedJoin => 'Adesione sbloccata';

  @override
  String get serverFinishTitle => 'Completa un server';

  @override
  String get serverRecoveryFile => 'Codice di recupero Openote';

  @override
  String get serverCodeMistyped =>
      'C’è un errore di battitura in questo codice. Controlla ogni cifra.';

  @override
  String serverErrGuesses(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minuti',
      one: '1 minuto',
    );
    return 'Sono stati provati troppi codici errati. Potrai usare un codice tra $_temp0.';
  }

  @override
  String serverBlockTitle(String server) {
    return 'L’adesione a $server è stata bloccata';
  }

  @override
  String serverBlockRecoveryTitle(String server) {
    return 'Qualcuno ha provato a prendere il controllo di $server';
  }

  @override
  String serverBlockNetwork(int tries, String network) {
    return '$tries codici errati sono arrivati da $network.';
  }

  @override
  String serverBlockHere(int tries, String network) {
    return '$tries codici errati sono arrivati dalla tua stessa rete, $network.';
  }

  @override
  String serverBlockAll(int tries) {
    return '$tries codici errati sono arrivati da più reti.';
  }

  @override
  String serverBlockRecovery(int tries, String network) {
    return '$tries codici di recupero errati sono arrivati da $network.';
  }

  @override
  String serverBlockUntil(String when, String time) {
    return 'Bloccato: $when. Termina: $time';
  }

  @override
  String serverBlockOver(String when) {
    return 'Bloccato: $when. Ora è finito.';
  }

  @override
  String serverBlockOpen(String names) {
    return 'Qui si entra senza chiedere. Controlla chi si è unito: $names';
  }

  @override
  String get serverBlockSafe => 'Nessuno può unirsi senza essere ammesso.';

  @override
  String get serverActBlocked =>
      'L’adesione è stata bloccata dopo troppi codici errati';

  @override
  String get serverActBlockedRecovery =>
      'Il recupero è stato bloccato dopo troppi codici errati';

  @override
  String serverActUnblocked(String who) {
    return '$who ha sbloccato l’adesione';
  }

  @override
  String serverErrGuessesDevice(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours ore',
      one: '1 ora',
    );
    return 'Su questo dispositivo sono stati provati troppi codici errati. Potrà usare un codice tra $_temp0.';
  }

  @override
  String serverBlockDeviceTitle(String server) {
    return 'Un dispositivo è stato bloccato su $server';
  }

  @override
  String serverBlockDevice(
      int tries, String device, String network, String person) {
    return '$tries codici errati sono arrivati da $device ($network), con l’accesso di $person.';
  }

  @override
  String serverBlockDeviceUnknown(int tries, String network) {
    return '$tries codici errati sono arrivati da un dispositivo su $network. Non ha effettuato l’accesso qui.';
  }

  @override
  String get serverUnblockDevice => 'Sblocca dispositivo';

  @override
  String get serverUnblockDeviceTip =>
      'Permette a questo dispositivo di usare di nuovo un codice';

  @override
  String get serverUnblockedDevice => 'Dispositivo sbloccato';

  @override
  String get serverActBlockedDevice =>
      'Un dispositivo è stato bloccato dopo troppi codici errati';

  @override
  String serverActUnblockedDevice(String who) {
    return '$who ha sbloccato un dispositivo';
  }

  @override
  String serverActMail(String who) {
    return '$who ha cambiato gli avvisi via email';
  }

  @override
  String get serverApprovalMailConfig => 'Cambiare gli avvisi via email';

  @override
  String get serverApprovalMailOff => 'Disattivare gli avvisi via email';

  @override
  String get serverMailButton => 'Avvisi via email';

  @override
  String get serverMailTip =>
      'Ricevi un’email quando qualcuno attacca questo server';

  @override
  String get serverMailBody =>
      'Il server ti scrive dalla tua casella di posta quando blocca codici errati, quando viene usato il codice di recupero e quando qualcuno diventa amministratore.';

  @override
  String get serverMailAddress => 'Invia da';

  @override
  String get serverMailServer => 'Server di posta';

  @override
  String get serverMailUser => 'Nome utente';

  @override
  String get serverMailPassword => 'Password';

  @override
  String get serverMailPasswordHint =>
      'Usa una password per le app del tuo account email';

  @override
  String get serverMailPasswordKept => 'Lascia vuoto per mantenerla';

  @override
  String get serverMailTo => 'Invia a';

  @override
  String serverMailSent(String to) {
    return 'Email di prova inviata a $to';
  }

  @override
  String serverMailLast(String when) {
    return 'Ultima email: $when';
  }

  @override
  String serverMailFailed(String when) {
    return 'Non è stato possibile inviare l’email del $when. Si riproverà.';
  }

  @override
  String get serverMailOff => 'Disattiva';

  @override
  String get serverMailErrRefused =>
      'Il server di posta ha rifiutato quella password.';

  @override
  String get serverMailErrReach => 'Il server di posta non è raggiungibile.';

  @override
  String get serverMailErrInsecure =>
      'Quel server di posta non ha una connessione sicura, quindi la password non è stata inviata.';

  @override
  String get serverMailErrTo =>
      'Il server di posta ha rifiutato un indirizzo in «Invia a».';

  @override
  String get serverMailErrPort =>
      'Usa la porta 465, 587 o 2525 per il server di posta.';

  @override
  String get serverMailErrOld =>
      'Aggiorna prima il server. Questa versione non può inviare email.';

  @override
  String get insertDiagram => 'Diagramma';

  @override
  String get diagramSearch => 'Cerca diagrammi';

  @override
  String get diagramNoMatch => 'Nessun diagramma corrispondente.';

  @override
  String get diagramGroupShapes => 'Forme e frecce';

  @override
  String get diagramGroupComputing => 'Informatica';

  @override
  String get diagramGroupScience => 'Scienze e matematica';

  @override
  String get diagramMindMap => 'Mappa mentale';

  @override
  String get diagramMindMapWords => 'brainstorming, idee, ragno, argomento';

  @override
  String get diagramOrgChart => 'Organigramma';

  @override
  String get diagramOrgChartWords =>
      'organizzazione, gerarchia, squadra, albero';

  @override
  String get diagramDecisionTree => 'Albero decisionale';

  @override
  String get diagramDecisionTreeWords => 'scelte, opzioni, probabilità, rami';

  @override
  String get diagramConceptMap => 'Mappa concettuale';

  @override
  String get diagramConceptMapWords => 'idee, relazioni, collegamenti';

  @override
  String get diagramFamilyTree => 'Albero genealogico';

  @override
  String get diagramFamilyTreeWords =>
      'genealogia, antenati, famiglia, genitori';

  @override
  String get diagramCycle => 'Ciclo';

  @override
  String get diagramCycleWords => 'cerchio, anello, ciclo dell’acqua';

  @override
  String get diagramDatabase => 'Database';

  @override
  String get diagramDatabaseWords =>
      'ER, ERD, entità relazione, SQL, tabelle, schema';

  @override
  String get diagramClasses => 'Classi';

  @override
  String get diagramClassesWords =>
      'UML, diagramma delle classi, oggetto, ereditarietà';

  @override
  String get diagramState => 'Stati';

  @override
  String get diagramStateWords => 'macchina a stati, automa, UML, transizione';

  @override
  String get diagramNetwork => 'Rete';

  @override
  String get diagramNetworkWords => 'server, router, internet, topologia';

  @override
  String get diagramFoodWeb => 'Rete alimentare';

  @override
  String get diagramFoodWebWords =>
      'catena alimentare, ecosistema, biologia, animali';

  @override
  String get diagramFlowchartWords =>
      'passi, algoritmo, processo, flusso, programma';

  @override
  String get flowEllipse => 'Ovale';

  @override
  String get flowEntity => 'Elenco con titolo';

  @override
  String get flowHeadsMany => 'Uno a molti';

  @override
  String get flowTidy => 'Riordina';

  @override
  String get flowStepThrough => 'Passo per passo';

  @override
  String get flowWalkAgain => 'Ricomincia';

  @override
  String get diagramGroupCharts => 'Grafici';

  @override
  String get chartBar => 'Barre';

  @override
  String get chartBarWords => 'grafico a barre, colonne, confronto';

  @override
  String get chartLine => 'Linee';

  @override
  String get chartLineWords => 'grafico a linee, tendenza, tempo';

  @override
  String get chartPie => 'Torta';

  @override
  String get chartPieWords => 'grafico a torta, percentuale, quota';

  @override
  String get chartScatter => 'Dispersione';

  @override
  String get chartScatterWords => 'punti, correlazione, regressione, xy';

  @override
  String get chartStacked => 'In pila';

  @override
  String get chartStackedWords => 'barre in pila, parti, totale';

  @override
  String get chartArea => 'Area';

  @override
  String get chartAreaWords => 'grafico ad area, tempo';

  @override
  String get chartHistogram => 'Istogramma';

  @override
  String get chartHistogramWords =>
      'frequenza, distribuzione, classi, statistica';

  @override
  String get chartBox => 'Box plot';

  @override
  String get chartBoxWords => 'scatola e baffi, mediana, quartili, statistica';

  @override
  String get chartRadar => 'Radar';

  @override
  String get chartRadarWords => 'ragnatela, competenze, confronto';

  @override
  String get chartHeatmap => 'Mappa di calore';

  @override
  String get chartHeatmapWords => 'griglia, matrice, intensità';

  @override
  String get chartTreemap => 'Treemap';

  @override
  String get chartTreemapWords => 'riquadri, quota, bilancio';

  @override
  String get chartSankey => 'Flussi';

  @override
  String get chartSankeyWords => 'sankey, energia, denaro, da e verso';

  @override
  String get chartPyramid => 'Piramide';

  @override
  String get chartPyramidWords => 'triangolo, livelli, strati, ecologia';

  @override
  String get chartFunnel => 'Imbuto';

  @override
  String get chartFunnelWords => 'fasi, conversione, vendite';

  @override
  String chartSeries(String n) {
    return 'Serie $n';
  }

  @override
  String get chartKind => 'Tipo di grafico';

  @override
  String get chartNumbers => 'Numeri';

  @override
  String get chartTitle => 'Titolo';

  @override
  String get chartGoToTable => 'Vai alla tabella';

  @override
  String get chartUnlink => 'Separa dalla tabella';

  @override
  String get chartNothing => 'Ancora nessun numero';

  @override
  String a11yChart(String kind, String data) {
    return 'Grafico, $kind: $data';
  }

  @override
  String get flowWords => 'Testo';

  @override
  String get flowFrame => 'Riquadro';

  @override
  String get diagramNotRead =>
      'Qualcosa in questo testo Mermaid non si può leggere.';

  @override
  String get serverOffsiteKindGoogle => 'Google Drive';

  @override
  String get serverOffsiteKindOneDrive => 'OneDrive';

  @override
  String get serverOffsiteDriveHint =>
      'Il server raggiunge solo le copie che vi mette';

  @override
  String get serverOffsiteSignIn => 'Accedi';

  @override
  String get serverOffsiteSignInAgain => 'Accedi di nuovo';

  @override
  String serverOffsiteCodeHow(String site) {
    return 'Inserisci questo codice su $site, da qualsiasi dispositivo.';
  }

  @override
  String get serverOffsiteOpenPage => 'Apri pagina';

  @override
  String get serverOffsiteWaiting => 'In attesa dell’accesso…';

  @override
  String get serverOffsiteErrDeclined =>
      'L’accesso non è stato completato. Riprova.';

  @override
  String get serverOffsiteErrFull =>
      'Lì non c’è più spazio per una copia. Libera spazio, poi copia di nuovo.';

  @override
  String get serverOffsiteErrSignIn =>
      'Il server non è più connesso lì. Non viene copiato nulla.';

  @override
  String get serverOffsiteTrying =>
      'La copia si è interrotta. Riprende da sola.';

  @override
  String get serverRollbackRunning =>
      'Ritorno in corso. Può richiedere alcuni minuti.';

  @override
  String get serverRollbackBack =>
      'Persone e dispositivi rimossi da allora tornano ad avere accesso. Controllali dopo.';

  @override
  String serverActRollback(String who) {
    return '$who ha riportato il server a un momento precedente';
  }

  @override
  String get serverActRollbackFailed =>
      'Il ritorno a un momento precedente non è riuscito';

  @override
  String get serverActRollbackKept =>
      'Gli accessi chiusi da allora restano chiusi';

  @override
  String get serverErrNoAdminThen =>
      'Nessun admin di quel momento può accedere ora. Usa il codice di recupero.';

  @override
  String get serverErrPutAside =>
      'Quel momento è precedente all’ultimo ripristino e ora non si può usare. Annulla prima l’ultimo ritorno indietro oppure usa il comando di ripristino sul server.';

  @override
  String serverActOffsite(String who) {
    return '$who ha cambiato dove viene copiato il server';
  }

  @override
  String get serverActOffsiteFailed =>
      'Una copia in un altro posto non è riuscita';

  @override
  String get serverApprovalOffsiteOff => 'Smetti di copiare in un altro posto';

  @override
  String get flowLineThick => 'Spessa';

  @override
  String get flowLineDotted => 'Punteggiata';

  @override
  String get flowHeadsOne => 'Uno a uno';

  @override
  String get kmFlowLook => 'Cambia forma, linea o colore';

  @override
  String get kmFlowGo => 'Vai alla forma o freccia successiva';

  @override
  String get kmFlowWords => 'Entra nel testo';

  @override
  String get kmFlowBack => 'Togli una nuova forma vuota';

  @override
  String get kmFlowJoin => 'Collegala a una forma esistente';

  @override
  String get flowMakeCards => 'Crea schede';

  @override
  String get flowNoCards => 'Rimuovi schede';

  @override
  String get diagramGroupPlans => 'Piani';

  @override
  String get diagramGroupComparing => 'Confrontare';

  @override
  String get diagramProcess => 'Processo';

  @override
  String get diagramProcessWords => 'corsie, chi fa cosa, azienda, BPMN';

  @override
  String get diagramTimeline => 'Linea del tempo';

  @override
  String get diagramTimelineWords => 'storia, eventi, date, cronologia, anni';

  @override
  String get chartGantt => 'Gantt';

  @override
  String get chartGanttWords =>
      'piano di progetto, programma, attività, scadenze';

  @override
  String get diagramCriticalPath => 'Percorso critico';

  @override
  String get diagramCriticalPathWords =>
      'CPM, PERT, reticolo di progetto, dipendenze, cammino più lungo';

  @override
  String get diagramJourney => 'Percorso';

  @override
  String get diagramJourneyWords =>
      'viaggio del cliente, esperienza, umore, emozioni';

  @override
  String get diagramVenn => 'Venn';

  @override
  String get diagramVennWords =>
      'insiemi, sovrapposizione, cerchi, in comune, unione, intersezione';

  @override
  String get diagramQuadrant => 'Quadranti';

  @override
  String get diagramQuadrantWords =>
      'matrice, urgente importante, priorità, sforzo impatto';

  @override
  String get diagramSwot => 'SWOT';

  @override
  String get diagramSwotWords =>
      'punti di forza, punti deboli, opportunità, minacce, analisi';

  @override
  String get swotStrengths => 'Punti di forza';

  @override
  String get swotWeaknesses => 'Punti deboli';

  @override
  String get swotOpportunities => 'Opportunità';

  @override
  String get swotThreats => 'Minacce';

  @override
  String get diagramFishbone => 'Lisca di pesce';

  @override
  String get diagramFishboneWords =>
      'Ishikawa, causa ed effetto, causa radice, problema';

  @override
  String get diagramSequence => 'Sequenza';

  @override
  String get diagramSequenceWords =>
      'UML, messaggi, linea di vita, protocollo, chiamate';

  @override
  String get diagramSystem => 'Sistema';

  @override
  String get diagramSystemWords =>
      'architettura, C4, componenti, servizi, cloud';

  @override
  String get diagramLogicGates => 'Porte logiche';

  @override
  String get diagramLogicGatesWords =>
      'AND, OR, NOT, digitale, booleano, elettronica';

  @override
  String get diagramGit => 'Git';

  @override
  String get diagramGitWords => 'rami, commit, merge, controllo di versione';

  @override
  String get diagramCircuit => 'Circuito';

  @override
  String get diagramCircuitWords =>
      'elettricità, resistenza, pila, lampadina, interruttore, fisica';

  @override
  String get diagramForces => 'Forze';

  @override
  String get diagramForcesWords =>
      'corpo libero, fisica, gravità, attrito, vettori';

  @override
  String get diagramRays => 'Raggi';

  @override
  String get diagramRaysWords => 'luce, lente, ottica, fuoco, immagine, fisica';

  @override
  String get diagramEnergyLevels => 'Livelli energetici';

  @override
  String get diagramEnergyLevelsWords =>
      'elettroni, atomo, fotone, emissione, spettro, chimica';

  @override
  String get diagramPedigree => 'Albero genetico';

  @override
  String get diagramPedigreeWords =>
      'genetica, ereditarietà, tratto, biologia, generazioni';

  @override
  String get diagramPunnett => 'Punnett';

  @override
  String get diagramPunnettWords =>
      'quadrato, genetica, alleli, incrocio, dominante, recessivo, biologia';

  @override
  String get diagramNumberLine => 'Retta numerica';

  @override
  String get diagramNumberLineWords =>
      'matematica, disuguaglianza, intervallo, interi';

  @override
  String get flowRun => 'Esegui';

  @override
  String get flowRunOn => 'Esegui fino alla fine';

  @override
  String get flowCodeToPage => 'Aggiungi alla pagina';

  @override
  String flowNoValue(String name) {
    return '$name non ha ancora un valore';
  }

  @override
  String get flowCantWork => 'Non si può calcolare';

  @override
  String flowStillGoing(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ancora in corso dopo $countString passaggi';
  }

  @override
  String get serverCodeOpenFile => 'Apri un file salvato';

  @override
  String get serverCodeFileNone => 'Quel file non contiene nessun codice.';

  @override
  String get serverBackupKeyFile => 'Chiave di backup di Openote';

  @override
  String get deviceBrowser => 'Un browser';

  @override
  String get barPenThinner => 'Più sottile';

  @override
  String get barPenThicker => 'Più spesso';

  @override
  String addDeviceAccount(String signIn) {
    return 'Oppure, quando il tuo account è collegato, scegli $signIn lì invece di inserire il codice.';
  }

  @override
  String get deviceMineOther => 'Il tuo altro dispositivo';

  @override
  String viewerAskTitle(String what) {
    return 'Chiedi di vedere «$what»';
  }

  @override
  String get viewerYourName => 'Il tuo nome';

  @override
  String viewerAsk(String owner) {
    return 'Chiedi a $owner';
  }

  @override
  String get viewerAskOwner => 'il proprietario';

  @override
  String viewerWaitingTitle(String owner) {
    return 'In attesa di $owner';
  }

  @override
  String get viewerWaitingBody =>
      'Il proprietario è stato avvisato. Questa pagina apre il quaderno da sola appena vieni accettato.';

  @override
  String get viewerDeclined => 'Non sei stato accettato.';

  @override
  String get viewerClosed =>
      'Questo link non si apre sul web. Chiedi al proprietario, oppure aprilo in Openote.';

  @override
  String get viewerOffline =>
      'Impossibile raggiungere il server. Controlla la connessione e riprova.';

  @override
  String get viewerTryAgain => 'Riprova';

  @override
  String get shareWebTitle => 'Apri anche nel browser';

  @override
  String get shareWebOn =>
      'Chi viene accettato può leggerlo nel browser, ma non modificarlo.';

  @override
  String get shareWebOff => 'Disattivato. Lo apre solo l’app Openote.';

  @override
  String get viewerRemember => 'Ricorda questo browser';

  @override
  String get viewerRememberHint =>
      'Lascialo disattivato su un computer condiviso.';

  @override
  String get viewerNothing =>
      'Per ora non è stato aperto nulla sul web per te. Chiedi al proprietario.';

  @override
  String get viewerSignInTitle => 'Accedi per leggere i tuoi quaderni';

  @override
  String get serverDevicesSelfAdd =>
      'Consenti di aggiungere i propri dispositivi';

  @override
  String get serverDevicesSelfAddHint =>
      'Se disattivato, solo un amministratore può far accedere una persona su un nuovo dispositivo.';

  @override
  String get serverTogetherTitle => 'Come lavorano insieme i membri?';

  @override
  String get serverApart => 'Separati';

  @override
  String get serverApartHint =>
      'Ogni membro vede il proprio lavoro. Chi guida vede tutto';

  @override
  String get serverTogether => 'Insieme';

  @override
  String get serverTogetherHint =>
      'I membri vedono il lavoro degli altri e possono condividere link';

  @override
  String get addrErrBad =>
      'Usa lettere, numeri e trattini, con un punto tra le parti. Al massimo quattro parti.';

  @override
  String get addrDeepTunnel =>
      'Il certificato gratuito di Cloudflare copre una parte prima del dominio, come notes.example.com. Più parti richiedono un certificato a pagamento di Cloudflare. Usa una sola parte, oppure configura prima quel certificato.';

  @override
  String get addrNoDomains =>
      'Per usare il tuo dominio, crea di nuovo il token con Apri Cloudflare, così potrà vedere i tuoi domini.';

  @override
  String addrTakenTry(String address) {
    return 'Questo indirizzo è già usato da qualcosa in questo account. Non è stato cambiato nulla. Prova $address.';
  }

  @override
  String get addDeviceHow =>
      'Sul nuovo dispositivo, scegli Aggiungi quaderno, poi Unisciti con un codice o un link, e inserisci questo.';

  @override
  String get addDeviceOnlyYours =>
      'Solo per un tuo dispositivo. Non leggerlo e non inviarlo a nessuno.';

  @override
  String get addDeviceWaiting => 'In attesa del dispositivo';

  @override
  String get addDeviceGone =>
      'Quel codice non funziona più. È scaduto o è stato inserito male tre volte.';

  @override
  String get addDeviceIsYours => 'È il tuo dispositivo?';

  @override
  String addDeviceActs(String server) {
    return 'Agirà come te su «$server».';
  }

  @override
  String addDeviceActsAdmin(String server) {
    return 'Agirà come te su «$server», anche come amministratore.';
  }

  @override
  String get addDeviceAsked =>
      'Qualcuno ti ha chiesto il codice? Scegli Non è mio.';

  @override
  String get addDeviceMine => 'È mio';

  @override
  String get addDeviceNotMine => 'Non è mio';

  @override
  String addDeviceDone(String device) {
    return '«$device» è tuo';
  }

  @override
  String addDeviceDoneBody(String server) {
    return 'I tuoi quaderni su «$server» stanno arrivando lì.';
  }

  @override
  String get addDeviceOthers => 'Aggiungilo agli altri tuoi server';

  @override
  String get addDeviceOffered => 'Si unirà quando Openote sarà aperto lì';

  @override
  String joinAreYou(String name) {
    return 'Sei $name?';
  }

  @override
  String joinPersonsDevice(String name) {
    return 'Dispositivo di $name';
  }

  @override
  String joinActsAs(String name, String server) {
    return 'Questo dispositivo agirà come $name su «$server», con tutti i quaderni di $name che sono lì.';
  }

  @override
  String get joinSomeoneElses =>
      'Vuoi il quaderno di un’altra persona? Chiedile di condividerlo.';

  @override
  String joinIAm(String name) {
    return 'Sono $name';
  }

  @override
  String joinWaitTitle(String device) {
    return 'In attesa di «$device»';
  }

  @override
  String joinWaitBody(String device) {
    return 'Scegli È mio su «$device».';
  }

  @override
  String joinNotYours(String device) {
    return '«$device» non ha accettato. Ottieni lì un nuovo codice e riprova.';
  }

  @override
  String get serverErrWrongCode =>
      'Quel codice non ha funzionato. Controllalo sull’altro dispositivo e riprova.';

  @override
  String get serverErrSignedIn =>
      'Questo dispositivo è già su quel server come un’altra persona.';

  @override
  String get serverErrDevicesOff =>
      'Aggiungere dispositivi è disattivato su questo server. Chiedi a un amministratore.';

  @override
  String get serverCodeShort =>
      'Ne manca uno. Se il codice è come ABCD-EFGH, scrivi anche il trattino.';

  @override
  String get yourDevicesHint =>
      'Aggiungine uno o rimuovine uno che non usi più';

  @override
  String yourDevicesAddedBy(String device) {
    return 'aggiunto da $device';
  }

  @override
  String get yourDevicesEmpty =>
      'I tuoi dispositivi condividono i quaderni tramite un server. Configurane uno o unisciti a uno, poi aggiungi qui gli altri dispositivi.';

  @override
  String get yourDevicesAlso => 'Anche sugli altri tuoi dispositivi';

  @override
  String yourDevicesOn(String devices) {
    return 'Su $devices';
  }

  @override
  String yourDevicesAllow(String devices) {
    return 'Apri Openote su $devices e scegli Consenti';
  }

  @override
  String get yourDevicesJoining => 'Accesso in corso';

  @override
  String get yourDevicesRefused => 'L’altro dispositivo ha scelto Non ora';

  @override
  String get yourDevicesNotThere => 'L’altro dispositivo non c’è più';

  @override
  String get yourDevicesOff =>
      'Aggiungere dispositivi lì è disattivato. Chiedi a un amministratore';

  @override
  String get yourDevicesSignedOut =>
      'Questo dispositivo è stato disconnesso. Aggiungilo prima di nuovo con un codice';

  @override
  String get yourDevicesFailed => 'Impossibile unirsi';

  @override
  String yourDevicesElse(String name) {
    return 'Questo dispositivo è lì come $name, non come sull’altro dispositivo';
  }

  @override
  String get yourDevicesRemove => 'Rimuovi dispositivo';

  @override
  String yourDevicesAddTo(String server) {
    return 'Aggiungi a «$server»';
  }

  @override
  String yourDevicesSignOut(String server) {
    return 'Disconnetti da «$server»';
  }

  @override
  String yourDevicesSignOutTitle(String device, String server) {
    return 'Disconnettere «$device» da «$server»?';
  }

  @override
  String yourDevicesMenu(String device) {
    return 'Altro per «$device»';
  }

  @override
  String yourDevicesRemoveTitle(String device) {
    return 'Rimuovere «$device»?';
  }

  @override
  String yourDevicesRemoveBody(String servers) {
    return 'Viene disconnesso da $servers e non può più unirsi a nulla come te.';
  }

  @override
  String get yourDevicesRemoveNotes =>
      'Le note già presenti restano lì. Se è stato rubato, cambia le password che usavi su di esso.';

  @override
  String yourDevicesRemoveAlso(String device) {
    return 'Rimuovi anche «$device», aggiunto da esso';
  }

  @override
  String yourDevicesRemoved(String device) {
    return '«$device» è stato rimosso';
  }

  @override
  String get yourDevicesOut => 'Disconnesso';

  @override
  String get yourDevicesAway => 'Non raggiungibile. Openote continua a provare';

  @override
  String get yourDevicesNotHere =>
      'Questo dispositivo non c’è. Chiedi al suo amministratore di disconnettere l’altro';

  @override
  String get yourDevicesHide => 'Nascondi agli altri miei dispositivi';

  @override
  String get yourDevicesHideHint =>
      'Attivo, non sapranno che sei su questo server.';

  @override
  String ownAskTitle(String device, String server) {
    return 'Lasciare che «$device» si unisca a «$server»?';
  }

  @override
  String ownAskBody(String name) {
    return 'Il tuo dispositivo. Si unisce come te, $name.';
  }

  @override
  String ownAskReplaces(String device) {
    return 'Lì hai raggiunto il limite di dispositivi, quindi «$device» verrà disconnesso. Scegli di nuovo Consenti se va bene.';
  }

  @override
  String ownAskAway(String servers) {
    return 'Openote deve prima controllare con $servers, ma non riesce a raggiungerlo. Riprova più tardi.';
  }

  @override
  String get ownAllow => 'Consenti';

  @override
  String ownOfferTitle(String devices, String server) {
    return '$devices è anche su «$server»';
  }

  @override
  String get ownOfferBody => 'Unirti anche su questo dispositivo?';

  @override
  String ownAddedTitle(String device) {
    return '«$device» è stato aggiunto ai tuoi dispositivi';
  }

  @override
  String get ownAddedBody => 'Se non sei stato tu, scegli Non è mio.';

  @override
  String ownJoinedTitle(String server) {
    return 'Questo dispositivo si è unito a «$server»';
  }

  @override
  String deviceLineYours(String a, String b) {
    return '«$a» e «$b» sono tuoi';
  }

  @override
  String deviceLineAsking(String a, String b) {
    return '«$a» e «$b», non ancora entrambi tuoi';
  }

  @override
  String get yourDevice => 'Il tuo dispositivo';

  @override
  String get handoutSectionName => 'Materiale ricevuto';

  @override
  String get navMenuHandOut => 'Distribuisci';

  @override
  String get handoutTitle => 'Distribuisci questa pagina';

  @override
  String get handoutWho => 'Chi riceve una copia';

  @override
  String get handoutEveryone => 'Tutto il team';

  @override
  String get handoutChosen => 'Membri scelti';

  @override
  String get handoutHandIn => 'I membri possono consegnarlo';

  @override
  String get handoutLock => 'Blocca una copia dopo la consegna';

  @override
  String get handoutDone =>
      'Distribuito. Il dispositivo di ogni membro ritira la propria copia.';

  @override
  String get navMenuHandIn => 'Consegna';

  @override
  String get handoutsHeading => 'Materiale distribuito';

  @override
  String get handoutStateWaiting => 'In attesa del loro dispositivo';

  @override
  String get handoutStateNotStarted => 'Non iniziato';

  @override
  String get handoutStateWorking => 'In corso';

  @override
  String get handoutStateHandedIn => 'Consegnato';

  @override
  String get handoutStateChanged => 'Modificato dopo la consegna';

  @override
  String get handoutStateReturned => 'Restituito';

  @override
  String get handoutReturn => 'Restituisci';

  @override
  String get handoutUpdateCopies => 'Aggiorna le copie';

  @override
  String get handoutStop => 'Smetti di distribuire';

  @override
  String get handoutUpdateNote =>
      'Solo i membri che non hanno iniziato ricevono la nuova versione.';

  @override
  String handoutProgress(int done, int total) {
    return '$done su $total consegnati';
  }

  @override
  String get serverSignInOrgs => 'Organizzazioni che entrano accedendo';

  @override
  String get serverSignInOrgsHelp =>
      'Le persone di queste organizzazioni entrano come membri non appena accedono con Microsoft.';

  @override
  String get serverSignInOrgsAdd => 'Aggiungi la mia organizzazione';

  @override
  String get viewerOpenApp => 'Apri in Openote';

  @override
  String get viewerGetApp => 'Scarica Openote';

  @override
  String get serverNoViewer =>
      'Questo server non può ancora mostrare i quaderni in un browser.';

  @override
  String get serverAddViewer => 'Aggiungi visualizzatore web';

  @override
  String get serverAddViewerTip =>
      'Mette il visualizzatore web su questo server con lo stesso account Cloudflare. Quaderni e persone restano.';

  @override
  String get handoutReview => 'Rivedi';

  @override
  String get handoutAfterHandIn => 'fatto dopo la consegna';

  @override
  String get handoutNotOnDevice =>
      'Questa copia non è ancora su questo dispositivo.';

  @override
  String get handoutNothingLater =>
      'Nulla è stato aggiunto o modificato dopo la consegna.';

  @override
  String get handoutAdded => 'Aggiunto';

  @override
  String get handoutEdited => 'Modificato';

  @override
  String get handoutShowOnPage => 'Mostra sulla pagina';

  @override
  String serverWaitingStrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count persone attendono di unirsi',
      one: '1 persona attende di unirsi',
    );
    return '$_temp0';
  }

  @override
  String get serverWaitingOpen => 'Vedi chi';

  @override
  String get handoutLateMark => 'Dopo la consegna';

  @override
  String get handoutEditedLate => 'Modificato dopo la consegna';

  @override
  String get handoutWasLabel => 'Consegnato';

  @override
  String get handoutNowLabel => 'Ora';

  @override
  String get handoutNowGone => 'Non è più nella pagina';

  @override
  String get serverSignInOrganisation => 'Accedi con la tua organizzazione';

  @override
  String get serverSignInCustomTitle => 'L’accesso della tua organizzazione';

  @override
  String get serverSignInCustomHint =>
      'Per Okta, Keycloak, un’università e altri';

  @override
  String get serverSignInCustomHelp =>
      'Per Okta, Keycloak, un’università o qualsiasi altro accesso OpenID Connect. Chi lo gestisce registra lì Openote come client pubblico con PKCE e l’indirizzo di reindirizzamento http://localhost (qualsiasi porta). Le persone dei domini qui sotto entrano come membri non appena accedono.';

  @override
  String get serverSignInIssuer => 'Indirizzo di accesso';

  @override
  String get serverSignInCustomClient => 'ID client registrato per Openote';

  @override
  String get serverSignInCustomDomains => 'Domini email che possono entrare';

  @override
  String get shareCopyCode => 'Copia codice';

  @override
  String get shareCopyLink => 'Copia link';

  @override
  String get shareCopyInvite => 'Copia invito';

  @override
  String get shareCodeCopied => 'Codice copiato';

  @override
  String get shareInviteCopied => 'Invito copiato';

  @override
  String get shareWebOnOpen =>
      'Chiunque abbia il link può leggerlo in un browser. Non può modificarlo.';

  @override
  String get partBox => 'Casella';

  @override
  String get partRounded => 'Casella arrotondata';

  @override
  String get partCircle => 'Cerchio';

  @override
  String get partDiamond => 'Rombo';

  @override
  String get partCell => 'Pila';

  @override
  String get partBattery => 'Batteria';

  @override
  String get partAc => 'Generatore in alternata';

  @override
  String get partSwitchOpen => 'Interruttore aperto';

  @override
  String get partSwitchClosed => 'Interruttore chiuso';

  @override
  String get partResistor => 'Resistore';

  @override
  String get partResistorZigzag => 'Resistore (zigzag)';

  @override
  String get partVariableResistor => 'Resistore variabile';

  @override
  String get partThermistor => 'Termistore';

  @override
  String get partLdr => 'Fotoresistore';

  @override
  String get partLamp => 'Lampada';

  @override
  String get partDiode => 'Diodo';

  @override
  String get partLed => 'LED';

  @override
  String get partCapacitor => 'Condensatore';

  @override
  String get partInductor => 'Induttore';

  @override
  String get partFuse => 'Fusibile';

  @override
  String get partMotor => 'Motore';

  @override
  String get partAmmeter => 'Amperometro';

  @override
  String get partVoltmeter => 'Voltmetro';

  @override
  String get partGround => 'Terra';

  @override
  String get partJunction => 'Nodo';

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
  String get partConvexLens => 'Lente convessa';

  @override
  String get partConcaveLens => 'Lente concava';

  @override
  String get partConcaveMirror => 'Specchio concavo';

  @override
  String get partConvexMirror => 'Specchio convesso';

  @override
  String get partPlaneMirror => 'Specchio piano';

  @override
  String get partMale => 'Maschio';

  @override
  String get partMaleCarrier => 'Maschio, portatore';

  @override
  String get partMaleHas => 'Maschio, affetto';

  @override
  String get partFemale => 'Femmina';

  @override
  String get partFemaleCarrier => 'Femmina, portatrice';

  @override
  String get partFemaleHas => 'Femmina, affetta';

  @override
  String get partPointIn => 'Incluso';

  @override
  String get partPointOut => 'Escluso';

  @override
  String get partCommit => 'Commit';

  @override
  String get partMerge => 'Merge';

  @override
  String get partStateStart => 'Inizio';

  @override
  String get partStateEnd => 'Fine';

  @override
  String get partPerson => 'Persona';

  @override
  String get partComputer => 'PC fisso';

  @override
  String get partLaptop => 'Portatile';

  @override
  String get partPhone => 'Telefono';

  @override
  String get partPrinter => 'Stampante';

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
  String get flowTurn => 'Ruota';

  @override
  String get flowMoveAll => 'Sposta tutto il diagramma';

  @override
  String get logicTable => 'Tabella di verità';

  @override
  String get chartAxisUp => 'Asse verticale';

  @override
  String get chartAxisAcross => 'Asse orizzontale';

  @override
  String get serverRecoverUse => 'Usa un codice di recupero';

  @override
  String get serverRecoverBody =>
      'Rientra in un server quando nessuno dei tuoi dispositivi ci riesce. Openote accede da questo dispositivo e il server ti dà un nuovo codice di recupero. Quello vecchio smette di funzionare.';

  @override
  String get serverRecoverGo => 'Rientra';

  @override
  String get serverRecoveryNewBody =>
      'Questo nuovo codice di recupero sostituisce il vecchio. Quello vecchio non funziona più. Conservalo in un posto sicuro e lontano da questo dispositivo.';

  @override
  String get serverErrRecoveryCode =>
      'Quel codice di recupero non è corretto. Controlla ogni carattere.';

  @override
  String get serverNotFinished => 'Non terminato';

  @override
  String get serverContinue => 'Continua';

  @override
  String get serverNotFinishedRemove => 'Rimuovi';

  @override
  String get serverNotFinishedRemoveTitle =>
      'Rimuovere questo server dall’elenco?';

  @override
  String get serverNotFinishedRemoveBody =>
      'Quello che è già stato creato nel tuo account di hosting resta lì. Openote dimentica solo di aver avviato questo.';

  @override
  String get serverNotFinishedLost =>
      'Questa configurazione non può proseguire da questo dispositivo. I suoi codici non sono stati conservati. Usa il codice di recupero del file che hai salvato. Se la configurazione non è mai arrivata fin lì, il server è vuoto. Ciò che è già stato creato nel tuo account di hosting resta lì.';

  @override
  String get markingTitle => 'Valutazione';

  @override
  String get markingFull => 'Tutto';

  @override
  String get markingHalf => 'Metà';

  @override
  String get markingNone => 'Nessuno';

  @override
  String get markingTotal => 'Totale';

  @override
  String get markingSend => 'Invia';

  @override
  String get markingSent => 'Inviato';

  @override
  String get markingDraft => 'Bozza';

  @override
  String get markingQuestion => 'Domanda';

  @override
  String get markingOutOf => 'su';

  @override
  String get markingMarks => 'Punti';

  @override
  String get markingWorth => 'Valore';

  @override
  String get markingWorthRemove => 'Rimuovi valore';

  @override
  String get markingSendAll => 'Invia tutto';

  @override
  String get markingBack => 'Voti e commenti sono arrivati';

  @override
  String get markingNotSent => 'Non ancora inviato';

  @override
  String get markingShow => 'Mostra';

  @override
  String get feedbackTitle => 'Commenti';

  @override
  String get feedbackEmpty => 'Questa pagina non ha ancora commenti.';

  @override
  String get feedbackNote => 'Nota';

  @override
  String get feedbackAdd => 'Aggiungi';

  @override
  String get feedbackWords => 'Parole';

  @override
  String get feedbackInstead => 'Al suo posto';

  @override
  String get feedbackUse => 'Usa questo';

  @override
  String get feedbackUsed => 'Usato';

  @override
  String get feedbackOpen => 'Aperto';

  @override
  String get feedbackResubmit => 'Invia di nuovo';

  @override
  String get decisionPending => 'In attesa';

  @override
  String get decisionApproved => 'Approvato';

  @override
  String get decisionChanges => 'Servono modifiche';

  @override
  String get decisionRejected => 'Rifiutato';

  @override
  String get handoutShownAsHandedIn =>
      'Mostrata come consegnata. Non si può modificare qui.';

  @override
  String get markingNext => 'Avanti';

  @override
  String get markingOf => 'di';

  @override
  String get feedbackDone => 'Fatto';

  @override
  String get markingWaiting => 'In attesa di invio';

  @override
  String get viewerMissingTitle =>
      'Non è stato possibile scaricare il visualizzatore web';

  @override
  String get viewerMissingBody =>
      'Senza, i link di condivisione non si aprono in un browser. Puoi aggiungerlo più tardi da Server. Continuare senza?';

  @override
  String get viewerMissingGoOn => 'Continua senza';

  @override
  String get cfSignOut => 'Esci';

  @override
  String get cfErrNoBrowser =>
      'Openote non è riuscito ad aprire un browser su questo dispositivo. Configura e aggiorna i server da un computer.';

  @override
  String get serverErrBroken =>
      'Il server ha avuto un problema e non ha risposto correttamente. Riprova più tardi.';

  @override
  String serverErrDetails(String said) {
    return 'Dettagli: $said';
  }

  @override
  String get serverUpdatesCheckFailed =>
      'Il server non ha potuto cercare una versione più recente. Riprova più tardi.';

  @override
  String get shareWebNoViewer =>
      'Questo server non ha ancora il visualizzatore web, quindi questi link si aprono solo in Openote.';

  @override
  String viewerOpenTitle(String what) {
    return 'Apri «$what»';
  }

  @override
  String get viewerOpen => 'Apri';

  @override
  String shareWatching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count persone l’hanno aperto in un browser',
      one: '1 persona l’ha aperto in un browser',
    );
    return '$_temp0';
  }

  @override
  String get shareNoLink => 'Ancora nessun link';

  @override
  String get shareMakeLink => 'Crea link';

  @override
  String get shareAnyoneWithLink => 'Chiunque abbia il link può';

  @override
  String get shareMoreOptions => 'Altre opzioni';

  @override
  String get shareFewerOptions => 'Meno opzioni';

  @override
  String get shareReadOut => 'Codice da leggere ad alta voce';

  @override
  String get shareAddPeople => 'Aggiungi persone per nome o email';

  @override
  String get shareFindNone =>
      'Nessuno su questo server corrisponde. Possono unirsi con il link.';

  @override
  String get shareAdd => 'Aggiungi';

  @override
  String shareAddedToast(String name) {
    return '$name aggiunto/a';
  }

  @override
  String get serverNewShared => 'Nuovo';

  @override
  String serverSharedBy(String name) {
    return 'Condiviso da $name';
  }

  @override
  String get shareFindOld =>
      'Questo server va aggiornato prima di poter cercare persone. Aggiornalo da Server.';

  @override
  String get shareAddAs => 'Aggiungi come';

  @override
  String get arrowManyToMany => 'Molti a molti';

  @override
  String get arrowExactlyOne => 'Esattamente uno';

  @override
  String get arrowZeroOrOne => 'Zero o uno';

  @override
  String get arrowOneOrMany => 'Uno o molti';

  @override
  String get arrowZeroOrMany => 'Zero o molti';

  @override
  String get arrowStart => 'Inizio';

  @override
  String get arrowEnd => 'Fine';

  @override
  String get arrowSwap => 'Scambia le estremità';

  @override
  String get arrowInheritance => 'Ereditarietà';

  @override
  String get arrowRealisation => 'Realizzazione';

  @override
  String get arrowAssociation => 'Associazione';

  @override
  String get arrowDirected => 'Associazione diretta';

  @override
  String get arrowDependency => 'Dipendenza';

  @override
  String get arrowAggregation => 'Aggregazione';

  @override
  String get arrowComposition => 'Composizione';

  @override
  String get arrowCall => 'Chiamata';

  @override
  String get arrowSignal => 'Segnale';

  @override
  String get arrowReply => 'Risposta';

  @override
  String get arrowLost => 'Messaggio perso';

  @override
  String get arrowMessage => 'Messaggio';

  @override
  String get arrowDot => 'Punto';

  @override
  String get partPointOn => 'Continua all’infinito';

  @override
  String get numberLineStep => 'Passo';

  @override
  String get layoutStartWith => 'Inizia con';

  @override
  String get layoutBlank => 'Vuoto';

  @override
  String get layoutBlankLine => 'Una sezione vuota';

  @override
  String get layoutClass => 'Classe';

  @override
  String get layoutProject => 'Progetto';

  @override
  String get layoutSecLessons => 'Lezioni';

  @override
  String get layoutSecHomework => 'Compiti';

  @override
  String get layoutSecRevision => 'Ripasso';

  @override
  String get layoutSecNotes => 'Appunti';

  @override
  String get layoutSecTasks => 'Attività';

  @override
  String get layoutSecDecisions => 'Decisioni';

  @override
  String get layoutClassTeamLine => 'Ogni membro ha il proprio «Il mio lavoro»';

  @override
  String get layoutProjectTeamLine => 'Tutti lavorano insieme';

  @override
  String get layoutBlankTeamLine => 'Come di solito su questo server';

  @override
  String get classFoundTitle => 'Quaderno di classe';

  @override
  String get classFoundParts =>
      'Trovato: raccolta di contenuti · spazio di collaborazione · solo docenti';

  @override
  String classFoundStudents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartelle studente',
      one: '1 cartella studente',
      zero: 'Nessuna cartella studente',
    );
    return '$_temp0';
  }

  @override
  String get classFoundNote =>
      'Arriva come un solo quaderno. Le cartelle degli studenti restano gruppi.';

  @override
  String get teamLeadsOnly => 'Solo responsabili';

  @override
  String get sendClassTitle => 'Invia a un team';

  @override
  String get sendClassTeam => 'Team';

  @override
  String get sendClassNotJoined => 'Non ancora iscritto';

  @override
  String get sendClassSend => 'Invia';

  @override
  String get sendClassWorking => 'Invio in corso';

  @override
  String get sendClassDone => 'Inviato';

  @override
  String get sendClassStopped => 'Interrotto. Invia di nuovo per continuare.';

  @override
  String get sendClassNote =>
      'Solo quello studente e i responsabili vedono il suo lavoro.';

  @override
  String get layoutSaveTitle => 'Salva come modello';

  @override
  String get layoutForEveryone => 'Per tutti';

  @override
  String get layoutNameHint => 'Nome del modello';

  @override
  String get layoutSaveButton => 'Salva';

  @override
  String get rayMeasures => 'Misure';

  @override
  String get rayReal => 'Reale';

  @override
  String get rayVirtual => 'Virtuale';

  @override
  String get panelMove => 'Sposta';

  @override
  String get panelEdgeLeft => 'Sinistra';

  @override
  String get panelEdgeRight => 'Destra';

  @override
  String get panelEdgeBottom => 'In basso';

  @override
  String get viewerZoomIn => 'Ingrandisci';

  @override
  String get viewerZoomOut => 'Riduci';

  @override
  String get viewerPrevious => 'Precedente';

  @override
  String get partGateIn => 'Ingresso';

  @override
  String get partGateOut => 'Uscita';

  @override
  String get nbNameLabel => 'Nome';

  @override
  String get importNotebookTitle => 'Importa un blocco appunti';

  @override
  String get importWhere => 'Dove si trova ora?';

  @override
  String get importFromApp => 'Da un’altra app';

  @override
  String get importFromOpenote => 'Da Openote';

  @override
  String get importOneNoteLine =>
      'Incolla un link, usa un file esportato o accedi.';

  @override
  String get importMarkdownLine => 'Note che conservi come file .md.';

  @override
  String get importFolderLine =>
      'Una cartella di blocco appunti su questo dispositivo o nel tuo cloud.';

  @override
  String get importCopyLine => 'Un file Openote che qualcuno ti ha inviato.';

  @override
  String get importBackupLine => 'Recupera un blocco appunti da un backup.';

  @override
  String get importGitLine => 'Scarica un blocco appunti conservato in git.';

  @override
  String get oneNoteLinkIntro =>
      'Incolla il link di un blocco appunti di OneNote. Nessuno deve accedere.';

  @override
  String get oneNoteLinkLabel => 'Link di OneNote';

  @override
  String get oneNoteStepsTitle => 'Ottieni il link in OneNote';

  @override
  String get oneNoteStepShare => 'Apri il blocco appunti e scegli Condividi.';

  @override
  String get oneNoteStepAnyone =>
      'Scegli «Chiunque abbia il collegamento può visualizzare».';

  @override
  String get oneNoteStepCopy => 'Copia il link e incollalo qui.';

  @override
  String get oneNoteImportThis => 'Importa questo blocco appunti';

  @override
  String get oneNoteOtherWays => 'Altri modi';

  @override
  String get oneNoteImportingTitle => 'Importazione da OneNote';

  @override
  String get linkNothingAdded =>
      'Non è stato aggiunto nulla ai tuoi blocchi appunti.';

  @override
  String linkPercent(int percent) {
    return '$percent%';
  }

  @override
  String get shareEndsNever => 'Non scade mai';

  @override
  String shareEndsMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Scade tra $count minuti',
      one: 'Scade tra 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String shareEndsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Scade tra $count ore',
      one: 'Scade tra 1 ora',
    );
    return '$_temp0';
  }

  @override
  String shareEndsOn(String when) {
    return 'Scade $when';
  }

  @override
  String get shareEnded => 'Scaduto';

  @override
  String get shareEndsNeverItem => 'Mai';

  @override
  String get shareEnds30m => '30 minuti';

  @override
  String get shareEnds6h => '6 ore';

  @override
  String get shareEnds1d => '1 giorno';

  @override
  String get shareEnds1w => '1 settimana';

  @override
  String get shareEnds1mo => '1 mese';

  @override
  String get shareEndsPick => 'Scegli una data';

  @override
  String get shareNoPasscode => 'Nessun codice di accesso';

  @override
  String get sharePasscodeOn => 'Codice di accesso attivo';

  @override
  String get sharePasscodeTitle => 'Codice di accesso';

  @override
  String get sharePasscodeHint =>
      'Chi ha il link e il codice di accesso entra senza chiedere.';

  @override
  String get sharePasscodeNew => 'Nuovo codice di accesso';

  @override
  String get sharePasscodeNewTip =>
      'Il vecchio codice di accesso non funziona più, e nemmeno i browser che lo hanno usato.';

  @override
  String get sharePasscodeCopied => 'Codice di accesso copiato';

  @override
  String sharePasscodeLine(String code) {
    return 'Codice di accesso: $code';
  }

  @override
  String get passcodeLabel => 'Codice di accesso';

  @override
  String get passcodeWrong => 'Quel codice di accesso non è corretto.';

  @override
  String get passcodeLocked => 'Troppi tentativi. Riprova tra un’ora.';

  @override
  String get viewerEnded =>
      'Questo link è scaduto. Chiedine uno nuovo a chi lo ha condiviso.';

  @override
  String get nbdPartPictures => 'Immagini e file';

  @override
  String get nbdPartPicturesTip =>
      'Immagini, PDF e altri file che hai aggiunto';

  @override
  String get nbdPartDrawings => 'Disegni';

  @override
  String get nbdPartDrawingsTip => 'Ogni salvataggio dei tuoi disegni a penna';

  @override
  String get nbdPartGit => 'Cronologia di Git';

  @override
  String get nbdPartGitTip =>
      'Una cartella Git dentro la cartella del quaderno';

  @override
  String get nbdLargestFiles => 'File più grandi';

  @override
  String get lfTitle => 'File più grandi';

  @override
  String get lfAll => 'Tutti';

  @override
  String get lfDrawings => 'Disegni';

  @override
  String get lfPictures => 'Immagini';

  @override
  String get lfFiles => 'File';

  @override
  String lfTotal(String size) {
    return '$size nei file';
  }

  @override
  String get lfEmpty => 'Non c’è niente.';

  @override
  String get lfBin => 'Nel cestino';

  @override
  String lfBinPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine',
      one: '1 pagina',
    );
    return '$_temp0';
  }

  @override
  String get lfEarlier => 'Salvataggi precedenti dei disegni';

  @override
  String get lfEarlierNote =>
      'Nessuna pagina li mostra più. Restano per le versioni precedenti e la sincronizzazione.';

  @override
  String get lfUnused => 'In nessuna pagina';

  @override
  String get lfUnusedNote =>
      'Nessuna pagina li mostra. I file di meno di 14 giorni restano, nel caso una pagina stia ancora arrivando.';

  @override
  String lfSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count salvataggi',
      one: '1 salvataggio',
    );
    return '$_temp0';
  }

  @override
  String lfDrawingSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count salvataggi di disegni',
      one: '1 salvataggio di disegni',
    );
    return '$_temp0';
  }

  @override
  String lfPictureCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count immagini',
      one: '1 immagine',
    );
    return '$_temp0';
  }

  @override
  String lfPdfCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count PDF',
      one: '1 PDF',
    );
    return '$_temp0';
  }

  @override
  String lfFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get lfDelete => 'Elimina';

  @override
  String get lfShowFiles => 'Mostra i file';

  @override
  String get lfHideFiles => 'Nascondi i file';

  @override
  String get lfOnePdf => 'PDF';

  @override
  String get lfOnePicture => 'Immagine';

  @override
  String get lfOneFile => 'File';

  @override
  String get lfDeleteTitle => 'Eliminare questo file?';

  @override
  String lfDeleteWhat(String size) {
    return 'Questo elimina $size per sempre.';
  }

  @override
  String lfDeleteFromPages(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Viene tolto dalle $count pagine che lo mostrano ($names).',
      one: 'Viene tolto dalla pagina che lo mostra ($names).',
    );
    return '$_temp0';
  }

  @override
  String get lfDeleteHistory =>
      'Le versioni precedenti di quelle pagine non potranno più mostrarlo.';

  @override
  String get lfDeleteShared =>
      'Questo quaderno è condiviso, quindi viene eliminato per tutti quelli con cui è condiviso.';

  @override
  String get lfDeleteServer =>
      'Il server smette subito di contarlo e cancella la sua copia entro 30 giorni.';

  @override
  String get lfDeleteNoUndo => 'Non si può annullare.';

  @override
  String get lfDeleteRefused =>
      'Non eliminato. Il testo di una pagina cita questo file, quindi resta.';

  @override
  String get lfEarlierTitle => 'Eliminare i salvataggi precedenti?';

  @override
  String lfEarlierBody(String size) {
    return 'Questo elimina $size di salvataggi precedenti dei disegni che nessuna pagina mostra. I tuoi disegni restano come sono. I salvataggi degli ultimi 14 giorni restano. Le versioni precedenti di una pagina non potranno più mostrarne i disegni più vecchi.';
  }

  @override
  String get lfEarlierNone =>
      'Nessun salvataggio precedente è ancora abbastanza vecchio da eliminare.';

  @override
  String get lfDeleteNothing => 'Non è stato eliminato nulla.';

  @override
  String lfDeleted(String size) {
    return 'Eliminato. $size liberati su questo dispositivo.';
  }

  @override
  String lfDeletedStuck(String size) {
    return 'Eliminato. $size liberati, ma un altro programma usa alcuni file, quindi restano per ora.';
  }

  @override
  String get lfGoTo => 'Vai';

  @override
  String get lfOneDrawing => 'Disegno';

  @override
  String get lfEarlierThis => 'Salvataggi precedenti di questa pagina';

  @override
  String get lfOpenBin => 'Apri cestino';

  @override
  String lfEarlierPageBody(String size) {
    return 'Questo elimina per sempre $size di salvataggi precedenti di questa pagina. Il disegno sulla pagina resta com’è.';
  }

  @override
  String nbdFreeUpGain(String size) {
    return 'Dovrebbe liberare circa $size.';
  }

  @override
  String get serversAddButton => 'Aggiungi un server';

  @override
  String get serversMakeOwn => 'Crea il mio';

  @override
  String get serversMakeOwnHint => 'Configura un nuovo server';

  @override
  String get serversJoinHint => 'Qualcuno te ne ha mandato uno';

  @override
  String get serversRecover => 'Recupera un server';

  @override
  String get serversRecoverHint => 'Rientra o finisci una configurazione';

  @override
  String get serversRecoverCodeTitle => 'Un codice di recupero';

  @override
  String get serversRecoverCodeHint =>
      'Rientra quando nessuno dei tuoi dispositivi può';

  @override
  String get serversRecoverWaitingTitle =>
      'Un server in attesa di configurazione';

  @override
  String get serversRecoverWaitingHint =>
      'Hai il suo indirizzo e un codice di configurazione. Usali per finire la configurazione o ripristinare un archivio.';

  @override
  String get serverSignInHeading => 'Come accedono le persone';

  @override
  String get serverSafetyHeading => 'Sicurezza';

  @override
  String get serversMore => 'Altro';

  @override
  String get serverPageOverview => 'Panoramica';

  @override
  String get serverOverviewUpdateReady => 'Aggiornamento pronto';

  @override
  String serverOverviewNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cose hanno bisogno di te',
      one: '1 cosa ha bisogno di te',
    );
    return '$_temp0';
  }

  @override
  String get serverOverviewAllWell => 'Tutto a posto';

  @override
  String get serverOverviewWell => 'A posto';

  @override
  String get serverPeopleSearchHint => 'Cerca per nome o email';

  @override
  String get serverPeopleNone => 'Nessuno corrisponde.';

  @override
  String get serverPeopleAllRoles => 'Tutti';

  @override
  String get serverErrNotAllowed =>
      'Questo account non può farlo su questo server.';

  @override
  String get serverErrLimit =>
      'Hai raggiunto il massimo che questo server consente a una persona. Chiedi a un admin.';

  @override
  String get serverErrSignedOut =>
      'Openote non è riuscito ad accedere al server. Chiudi questa finestra e riaprila.';

  @override
  String get serverErrPaused =>
      'Il tuo accesso a questo server è sospeso. Chiedi a un amministratore.';

  @override
  String get serverErrDeviceOut =>
      'Questo dispositivo è stato disconnesso dal server. Unisciti di nuovo per usarlo.';

  @override
  String get serverErrUpdating =>
      'Il server si sta aggiornando. Riprova tra un minuto.';

  @override
  String get serverErrTooBig => 'È più di quanto questo server consenta.';

  @override
  String get serverRunsOn => 'Funziona su';

  @override
  String get serverWebTitle => 'Gestisci da un browser';

  @override
  String serverWebHint(String address) {
    return 'Accedi su $address';
  }

  @override
  String get serverWebOpenTip => 'Apre il browser con l’accesso già effettuato';

  @override
  String get serverWebSignedIn => 'Browser connessi';

  @override
  String get serverWebThis => 'Questo browser';

  @override
  String get panelTitle => 'Gestisci questo server';

  @override
  String get panelCode => 'Codice da «Aggiungi dispositivo»';

  @override
  String get panelCodeWrong =>
      'Questo codice non funziona. Creane uno nuovo in Openote.';

  @override
  String get panelLinkUsed =>
      'Questo link è già stato usato o è troppo vecchio. Premi di nuovo «Apri» in Openote.';

  @override
  String get panelOff =>
      'La gestione da browser è disattivata. Un amministratore può attivarla in Openote.';

  @override
  String get panelNotAdmin => 'Non puoi gestire questo server.';

  @override
  String get panelEnded => 'Sei disconnesso.';

  @override
  String get serverErrAppOnly => 'Fallo nell’app Openote.';

  @override
  String get serverActInBrowser => 'Da un browser';

  @override
  String serverActWebIn(String who) {
    return '$who ha effettuato l’accesso per gestire il server';
  }

  @override
  String serverActWebOut(String who) {
    return '$who si è disconnesso';
  }

  @override
  String get serverRoles => 'Ruoli';

  @override
  String get roleNew => 'Nuovo ruolo';

  @override
  String get roleManager => 'Gestore';

  @override
  String get roleGuest => 'Ospite';

  @override
  String get roleCan => 'Può';

  @override
  String get roleOpens => 'Apre';

  @override
  String get roleAddCollection => 'Aggiungi raccolta';

  @override
  String get roleNoCollections => 'Le raccolte si creano in Quaderni.';

  @override
  String get roleOwnNote =>
      'Il quaderno di una persona si apre solo dopo il suo consenso.';

  @override
  String get roleEverything => 'Può fare tutto';

  @override
  String get roleNewGet => 'Ruolo delle nuove persone';

  @override
  String get roleAnyoneElse => 'Chiunque altro';

  @override
  String get roleAddAddress => 'Aggiungi dominio email';

  @override
  String get roleAfterAt => 'Ciò che segue la @';

  @override
  String get roleAddressNote =>
      'L’indirizzo email conta quando qualcuno si unisce per la prima volta accedendo.';

  @override
  String get roleCopy => 'Copia ruolo';

  @override
  String get roleDelete => 'Elimina ruolo';

  @override
  String get roleNameHint => 'Nome del ruolo';

  @override
  String get roleMakeNotebooks => 'Creare quaderni';

  @override
  String get roleShareNotebooks => 'Condividere quaderni';

  @override
  String get roleMakeTeams => 'Creare team';

  @override
  String get roleRunTeams => 'Gestire tutti i team';

  @override
  String get roleRunTeamsTip =>
      'Rinominare i team e scegliere chi ne fa parte. I loro quaderni restano chiusi';

  @override
  String get roleArrange => 'Organizzare le raccolte';

  @override
  String get roleLayouts => 'Creare modelli per tutti';

  @override
  String get roleSeePeople => 'Trovare chiunque per nome';

  @override
  String get roleLetIn => 'Fare entrare nei team';

  @override
  String get roleManagePeople => 'Occuparsi delle persone';

  @override
  String get roleManagePeopleTip =>
      'Vedere gli indirizzi email e sospendere persone. Creare codici per accedere al loro posto, che aprono i loro quaderni';

  @override
  String get roleActivity => 'Vedere le attività';

  @override
  String get roleMemberPages => 'Scrivere sulle pagine dei membri';

  @override
  String get roleErrTaken => 'Un altro ruolo ha questo nome.';

  @override
  String get roleErrInUse =>
      'Le nuove persone ricevono questo ruolo. Scegline prima un altro per loro.';

  @override
  String get roleErrAddress =>
      'Non è la fine di un indirizzo email. Scrivila come school.edu.';

  @override
  String get roleErrOutranked =>
      'Questa persona può fare più di te qui. Deve farlo un amministratore.';

  @override
  String get roleErrOpens =>
      'Un ruolo apre questa raccolta. Solo un amministratore può metterci qualcosa.';

  @override
  String get serverApprovalRoles => 'Modificare i ruoli';

  @override
  String get shareAddPeopleRoles => 'Aggiungi persone o ruoli';

  @override
  String get shareRoleTag => 'Ruolo';

  @override
  String get shareByCollection => 'Tramite la raccolta';

  @override
  String rolePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count persone',
      one: '1 persona',
      zero: 'Nessuno',
    );
    return '$_temp0';
  }

  @override
  String roleDeleteTitle(String name) {
    return 'Eliminare «$name»?';
  }

  @override
  String get roleDeleteBody =>
      'Tutti restano su questo server. Ciò che solo questo ruolo apriva si chiude per loro.';

  @override
  String roleFrom(String role) {
    return 'Da $role';
  }

  @override
  String serverActRoles(String who) {
    return '$who ha modificato i ruoli';
  }

  @override
  String serverActAgree(String who) {
    return '$who ha cambiato quali ruoli aprono il suo quaderno';
  }

  @override
  String get serverNoOneWaiting => 'Nessuno è in attesa.';

  @override
  String get passkeysTitle => 'Passkey';

  @override
  String get passkeyAdd => 'Aggiungi passkey';

  @override
  String get passkeyAddTip =>
      'Ti fa accedere e approva le modifiche importanti';

  @override
  String get passkeyUse => 'Usa una passkey';

  @override
  String get passkeyNeeded => 'Per farlo, aggiungi una passkey in Account.';

  @override
  String get passkeyNeedsCode =>
      'Accedi con un nuovo codice per aggiungere una passkey.';

  @override
  String get passkeyNotUsed =>
      'Non è cambiato nulla. Riprova o fallo nell’app Openote.';

  @override
  String get passkeySignInNot =>
      'La passkey non è stata usata. Riprova o usa un codice.';

  @override
  String get passkeyPress => 'Conferma che sei tu.';

  @override
  String get passkeyOffer =>
      'Le modifiche importanti richiedono una passkey. Usa la tua impronta, il tuo volto o il tuo PIN.';

  @override
  String get passkeyKnown => 'Questo dispositivo ha già una passkey.';

  @override
  String get passkeysNotHere =>
      'Le passkey non funzionano qui. Fai le modifiche importanti nell’app Openote.';

  @override
  String get passkeyUnknown => 'Questa passkey non funziona qui.';

  @override
  String serverActPasskeyAdd(String who) {
    return '$who ha aggiunto una passkey';
  }

  @override
  String serverActPasskeyRemove(String who) {
    return '$who ha rimosso una passkey';
  }

  @override
  String get serverApprovalSigninCustom =>
      'Cambiare l’accesso della tua organizzazione';

  @override
  String get serverApprovalSigninCustomOff =>
      'Disattivare l’accesso della tua organizzazione';

  @override
  String get serverApprovalSigninOrgs =>
      'Cambiare quali organizzazioni entrano accedendo';

  @override
  String get serverActSomeone => 'Qualcuno';

  @override
  String serverActAbout(String about, String when) {
    return '$about · $when';
  }

  @override
  String serverActShare(String who) {
    return '$who ha condiviso un quaderno';
  }

  @override
  String serverActShareChange(String who) {
    return '$who ha cambiato cosa può fare qualcuno in un quaderno';
  }

  @override
  String serverActShareRemove(String who) {
    return '$who ha tolto un quaderno a qualcuno';
  }

  @override
  String serverActShareStop(String who) {
    return '$who ha smesso di condividere un quaderno';
  }

  @override
  String serverActAccess(String who) {
    return '$who ha cambiato chi può aprire un quaderno';
  }

  @override
  String serverActDiscover(String who) {
    return '$who ha cambiato chi può trovare un quaderno';
  }

  @override
  String serverActWebOn(String who) {
    return '$who ha permesso di aprire un quaderno nel browser';
  }

  @override
  String serverActWebOff(String who) {
    return '$who ha impedito di aprire un quaderno nel browser';
  }

  @override
  String serverActLinkEnds(String who) {
    return '$who ha cambiato quando scade un link';
  }

  @override
  String serverActLinkPasscode(String who) {
    return '$who ha cambiato il codice di accesso di un link';
  }

  @override
  String get serverActLinkBlocked =>
      'Un link è stato bloccato dopo troppi codici di accesso errati';

  @override
  String get serverActLinkViewed =>
      'Il link di un quaderno è stato aperto per la prima volta in un browser';

  @override
  String serverActNotebookRename(String who) {
    return '$who ha rinominato un quaderno';
  }

  @override
  String serverActNotebookArchive(String who) {
    return '$who ha archiviato un quaderno';
  }

  @override
  String serverActNotebookBack(String who) {
    return '$who ha ripristinato un quaderno';
  }

  @override
  String serverActNotebookMove(String who) {
    return '$who ha spostato un quaderno in un’altra raccolta';
  }

  @override
  String serverActTeamMove(String who) {
    return '$who ha spostato un team in un’altra raccolta';
  }

  @override
  String serverActTeamCreate(String who) {
    return '$who ha creato un team';
  }

  @override
  String serverActTeamChange(String who) {
    return '$who ha modificato i dettagli di un team';
  }

  @override
  String serverActTeamArchive(String who) {
    return '$who ha archiviato un team';
  }

  @override
  String serverActTeamBack(String who) {
    return '$who ha ripristinato un team';
  }

  @override
  String serverActTeamDelete(String who) {
    return '$who ha eliminato un team';
  }

  @override
  String serverActTeamHandover(String who) {
    return '$who ha affidato un team a qualcun altro';
  }

  @override
  String serverActTeamAdd(String who) {
    return '$who ha aggiunto qualcuno a un team';
  }

  @override
  String serverActTeamRole(String who) {
    return '$who ha cambiato il ruolo di qualcuno in un team';
  }

  @override
  String serverActTeamRemove(String who) {
    return '$who ha rimosso qualcuno da un team';
  }

  @override
  String serverActTeamLeave(String who) {
    return '$who ha lasciato un team';
  }

  @override
  String serverActCollectionCreate(String who) {
    return '$who ha creato una raccolta';
  }

  @override
  String serverActCollectionChange(String who) {
    return '$who ha modificato una raccolta';
  }

  @override
  String serverActCollectionDelete(String who) {
    return '$who ha eliminato una raccolta';
  }

  @override
  String serverActRename(String who) {
    return '$who ha cambiato il proprio nome';
  }

  @override
  String serverActJoinAsk(String who) {
    return '$who ha chiesto di unirsi';
  }

  @override
  String serverActJoinDecline(String who) {
    return '$who ha rifiutato qualcuno che chiedeva di unirsi';
  }

  @override
  String serverActCodePause(String who) {
    return '$who ha messo in pausa un codice';
  }

  @override
  String serverActCodeResume(String who) {
    return '$who ha riattivato un codice';
  }

  @override
  String serverActCodePerson(String who) {
    return '$who ha creato un codice di accesso per qualcuno';
  }

  @override
  String serverActCodeDevice(String who) {
    return '$who ha creato un codice per aggiungere un dispositivo';
  }

  @override
  String serverActPropose(String who) {
    return '$who ha chiesto a un altro amministratore di accettare una modifica';
  }

  @override
  String serverActWithdraw(String who) {
    return '$who ha ritirato una richiesta';
  }

  @override
  String serverActRequestFailed(String who) {
    return '$who ha accettato una richiesta ma non è riuscita';
  }

  @override
  String serverActSetup(String who) {
    return '$who ha configurato il server';
  }

  @override
  String get serverActRecovery => 'Il codice di recupero è stato usato';

  @override
  String get serverActFromArchive =>
      'Il server è stato ripristinato da un archivio';

  @override
  String get serverActLogKept =>
      'Questo registro è stato conservato quando il server è tornato indietro';

  @override
  String get serverActLogNotKept =>
      'Una parte di questo registro è andata persa quando il server è tornato indietro';

  @override
  String serverActUpdateStart(String who) {
    return '$who ha avviato un aggiornamento del server';
  }

  @override
  String serverActUpdateAuto(String who) {
    return '$who ha cambiato gli aggiornamenti automatici';
  }

  @override
  String serverActUpdated(String version) {
    return 'Il server è stato aggiornato alla versione $version';
  }

  @override
  String get serverActUpdateFailed =>
      'Un aggiornamento del server non è riuscito';

  @override
  String serverActRestoreFailed(String who) {
    return '$who ha provato a ripristinare un backup ma non è riuscito';
  }

  @override
  String serverActSignedIn(String who) {
    return '$who ha effettuato l’accesso';
  }

  @override
  String serverActSignedInNew(String who) {
    return '$who è entrato con l’accesso';
  }

  @override
  String serverActSigninLink(String who) {
    return '$who ha aggiunto un modo di accedere';
  }

  @override
  String serverActSigninUnlink(String who) {
    return '$who ha rimosso un modo di accedere';
  }

  @override
  String serverActSigninCustom(String who) {
    return '$who ha cambiato l’accesso dell’organizzazione';
  }

  @override
  String serverActSigninCustomOff(String who) {
    return '$who ha disattivato l’accesso dell’organizzazione';
  }

  @override
  String serverActSigninOrgs(String who) {
    return '$who ha cambiato quali organizzazioni entrano accedendo';
  }

  @override
  String serverBackupFirst(String time) {
    return 'Il primo backup parte alle $time.';
  }

  @override
  String get serverInviteHeading => 'Invita persone';

  @override
  String serverOverviewPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Persone',
      one: 'Persona',
    );
    return '$_temp0';
  }

  @override
  String serverErrBusyMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minuti',
      one: '1 minuto',
    );
    return 'Il server sta limitando le richieste. Riprova tra $_temp0.';
  }

  @override
  String serverErrBusyHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours ore',
      one: '1 ora',
    );
    return 'Il server sta limitando le richieste. Riprova tra $_temp0.';
  }

  @override
  String get serverSignInOrgsNone => 'Ancora nessuna';

  @override
  String get serverSignInOrgsById => 'Aggiungi per ID';

  @override
  String get serverSignInOrgsIdLabel => 'ID della directory';

  @override
  String get serverSignInOrgsNameLabel => 'Nome, se vuoi';

  @override
  String get serverSignInOrgsRemove => 'Rimuovi';

  @override
  String get serverSignInApp => 'La tua app Google o Microsoft';

  @override
  String get serverSignInAppOff => 'Non configurata';

  @override
  String get serverSignInOrgsAddId => 'Aggiungi';

  @override
  String serverTimeIn(String time, String place) {
    return '$time, ora di $place';
  }

  @override
  String get dkThrough => 'Raggiungibile tramite';

  @override
  String get dkThroughCloudflareHint =>
      'A un indirizzo web che possiedi su Cloudflare';

  @override
  String get dkThroughTailscaleHint =>
      'A un indirizzo di Tailscale. Ti serve un account Tailscale.';

  @override
  String get tsTitle => 'Collega il tuo account Tailscale';

  @override
  String get tsBody =>
      'Accedi a Tailscale nel browser. Usa il tuo account e non uno del lavoro o di un’università.';

  @override
  String get tsSignIn => 'Accedi con Tailscale';

  @override
  String get tsGetting => 'Download del server e di Tailscale';

  @override
  String get tsWaiting => 'In attesa del browser';

  @override
  String tsApproval(String device) {
    return 'Questa rete Tailscale approva ogni nuovo dispositivo. Approva lì $device. Questa schermata prosegue da sola.';
  }

  @override
  String get tsOpen => 'Apri Tailscale';

  @override
  String tsSignedIn(String network) {
    return 'Accesso eseguito a $network';
  }

  @override
  String get tsPublicTitle => 'Cosa diventa pubblico';

  @override
  String get tsPublicBody =>
      'Chiunque può aprire questo indirizzo, ma entra solo chi inviti. Nient’altro su questo dispositivo è raggiungibile. L’indirizzo compare anche in elenchi pubblici di siti sicuri.';

  @override
  String get tsPlan =>
      'Questo usa Tailscale Funnel. Tailscale lo considera ancora una beta e ne limita la velocità. Il piano Personal è solo per uso non commerciale.';

  @override
  String get tsMakePublic => 'Rendi pubblico';

  @override
  String get tsAllow =>
      'Consenti Funnel nella pagina del browser. Può farlo solo un proprietario o un amministratore della rete. Questa schermata prosegue da sola.';

  @override
  String get tsErrNoPage =>
      'Questa rete Tailscale non consente indirizzi pubblici. Chiedi all’amministratore di attivare Funnel o usa un altro account.';

  @override
  String get tsErrOpen =>
      'Tailscale non è riuscito a rendere pubblico l’indirizzo. Non è stato aperto nient’altro.';

  @override
  String get tsWorkingNote =>
      'Un nuovo indirizzo può richiedere fino a 10 minuti per funzionare.';

  @override
  String get tsEndsTitle => 'Mantienilo raggiungibile';

  @override
  String tsEndsBody(String device, String date) {
    return 'Tailscale disconnetterà il server il $date. Nel menu accanto a $device scegli «Disable key expiry».';
  }
}
