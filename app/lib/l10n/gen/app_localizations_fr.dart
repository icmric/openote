// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class LFr extends L {
  LFr([String locale = 'fr']) : super(locale);

  @override
  String get drawSpace => 'Espace';

  @override
  String get barToolSpace =>
      'Fais glisser vers le bas ou sur le côté pour faire de la place. Fais glisser en arrière pour la retirer.';

  @override
  String atomNewerVersion(String version) {
    return 'Créé dans Openote $version';
  }

  @override
  String get atomNewerVersionUnknown =>
      'Créé dans une version plus récente d’Openote';

  @override
  String get atomUpdateToView => 'Mettez Openote à jour pour l’afficher';

  @override
  String get barBackToEquation => 'Revenir aux outils d’équation';

  @override
  String barBadgeCount(int count) {
    return '$count';
  }

  @override
  String barBold(String keys) {
    return 'Gras ($keys)';
  }

  @override
  String get barBulletList => 'Liste à puces';

  @override
  String get barCheckbox => 'Case à cocher';

  @override
  String get barClickIntoTextBox => 'Cliquez d’abord dans une zone de texte';

  @override
  String get barDueDateChange => 'Changer l’échéance';

  @override
  String get barDueDateClear => 'Enlever l’échéance';

  @override
  String get barDueDatePickerConfirm => 'Définir';

  @override
  String get barDueDatePickerTitle => 'Échéance';

  @override
  String get barDueDateSet => 'Échéance';

  @override
  String get barEquationBadge => 'Équation';

  @override
  String get barEraserSplit => 'N’efface que là où vous frottez';

  @override
  String get barEraserWhole => 'Efface des traits entiers';

  @override
  String get barEscWhenDone => 'Appuyez sur Échap quand vous avez fini';

  @override
  String get barExport => 'Exporter';

  @override
  String get barExportCanvas => 'Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => 'Dessin seul (.inkml)';

  @override
  String get barExportPdfPicture => 'PDF (en image)';

  @override
  String get barExportPrint => 'Imprimer';

  @override
  String get barFindOnPage => 'Chercher dans la page';

  @override
  String barFindOnPageTip(String keys) {
    return 'Chercher dans la page ($keys)';
  }

  @override
  String get barFontSizeDefault => 'Par défaut';

  @override
  String barFontSizePt(String size) {
    return '$size pt';
  }

  @override
  String get barHeading1 => 'Titre 1';

  @override
  String get barHighlight => 'Surlignage';

  @override
  String get barInkColourTitle => 'Couleur du stylo';

  @override
  String get barInkHighlighterColourTitle => 'Couleur du surligneur';

  @override
  String get barInkMoreColours => 'Plus de couleurs';

  @override
  String get barInkPickColour => 'Prélever une couleur sur la page';

  @override
  String get barInkPickingHint =>
      'Cliquez sur la page pour prélever sa couleur.';

  @override
  String get barInlineCode => 'Code en ligne';

  @override
  String barItalic(String keys) {
    return 'Italique ($keys)';
  }

  @override
  String get barLassoHint => 'Entourez un dessin pour le sélectionner';

  @override
  String get barNumberedList => 'Liste numérotée';

  @override
  String get barPageOverview => 'Aperçu de la page';

  @override
  String get barPlanner => 'Agenda';

  @override
  String barPlannerOverdue(int count) {
    return 'Agenda : $count pour aujourd’hui ou en retard';
  }

  @override
  String barPlannerToday(int count) {
    return 'Agenda : $count pour aujourd’hui';
  }

  @override
  String get barQuote => 'Citation';

  @override
  String barRedo(String keys) {
    return 'Rétablir ($keys)';
  }

  @override
  String barRemindersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rappels',
      one: '1 rappel',
    );
    return '$_temp0 en attente';
  }

  @override
  String barSaveFailed(String reason) {
    return 'Impossible d’enregistrer le fichier. $reason';
  }

  @override
  String get barSettings => 'Réglages';

  @override
  String get barStrikethrough => 'Barré';

  @override
  String get barStudy => 'Récapituler';

  @override
  String barStudyDue(int due, int total, String countdown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total fiches',
      one: '1 fiche',
    );
    return '$due sur $_temp0 à revoir dans cette section$countdown';
  }

  @override
  String get barStudyEmpty =>
      'Étiquetez une ligne Question ou Définition pour créer des fiches';

  @override
  String barStudyDeadlineCountdown(String when) {
    return ' · date limite $when';
  }

  @override
  String get barTabDraw => 'Dessiner';

  @override
  String get barTabHome => 'Accueil';

  @override
  String get barTabInsert => 'Insérer';

  @override
  String get barTabPage => 'Page';

  @override
  String get barTagLine => 'Étiqueter cette ligne';

  @override
  String barTagged(String tags) {
    return 'Étiquetée : $tags';
  }

  @override
  String get barTextColour => 'Couleur du texte';

  @override
  String get barTextFont => 'Police';

  @override
  String get barTextSize => 'Taille du texte';

  @override
  String get barToolEraser => 'Gomme (E)';

  @override
  String get barToolHighlighter => 'Surligneur (H)';

  @override
  String get barToolLasso => 'Lasso';

  @override
  String get barToolPen => 'Stylo (P)';

  @override
  String get barToolSelect => 'Sélectionner (V)';

  @override
  String get barToolText => 'Texte (T)';

  @override
  String barUnderline(String keys) {
    return 'Souligné ($keys)';
  }

  @override
  String barUndo(String keys) {
    return 'Annuler ($keys)';
  }

  @override
  String canvasDeleteSelection(String keys) {
    return 'Supprimer ($keys)';
  }

  @override
  String canvasGroupSelection(String keys) {
    return 'Grouper ($keys)';
  }

  @override
  String canvasUngroupSelection(String keys) {
    return 'Dissocier ($keys)';
  }

  @override
  String get commandNotInDemo => 'Pas dans la démo web';

  @override
  String get commonBack => 'Retour';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonClose => 'Fermer';

  @override
  String get commonCopy => 'Copier';

  @override
  String get commonDetailsAdvanced => 'Détails (avancé)';

  @override
  String get commonDone => 'Terminé';

  @override
  String get commonNext => 'Suivant';

  @override
  String get commonOff => 'Non';

  @override
  String get commonOn => 'Oui';

  @override
  String get commonOpen => 'Ouvrir';

  @override
  String get commonSkip => 'Passer';

  @override
  String importBringingIn(String name, int done, int total) {
    return 'Import de « $name » : $done pages sur $total…';
  }

  @override
  String get importCancelledLabel => 'Import annulé';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages importées.',
      one: '1 page importée.',
    );
    return '$_temp0';
  }

  @override
  String importDoneButLost(int count, String detail) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages importées. Non importé : $detail.',
      one: '1 page importée. Non importé : $detail.',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => 'Ce carnet n’a pas de pages.';

  @override
  String get importFailedGeneric => 'Impossible d’importer ce carnet.';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages à importer. Démarrage…',
      one: '1 page à importer. Démarrage…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sections trouvées. Vérification…',
      one: '1 section trouvée. Vérification…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => 'Vérification du carnet…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Un problème est survenu. $count pages sont là, et Openote terminera le reste plus tard.',
      one:
          'Un problème est survenu. 1 page est là, et Openote terminera le reste plus tard.',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$detail $count pages sont là. Openote terminera le reste plus tard.',
      one: '$detail 1 page est là. Openote terminera le reste plus tard.',
    );
    return '$_temp0';
  }

  @override
  String get importReading => 'Lecture du carnet…';

  @override
  String get importSigningIn => 'Connexion à OneNote…';

  @override
  String importStoppedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Arrêté. $count pages ont été importées. Vous pourrez terminer plus tard.',
      one: 'Arrêté. 1 page a été importée. Vous pourrez terminer plus tard.',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => 'Arrêt…';

  @override
  String importThrottled(int seconds) {
    return 'Microsoft a demandé à Openote de ralentir. Reprise dans $seconds s.';
  }

  @override
  String get importThrottledSoon =>
      'Microsoft a demandé à Openote de ralentir. Reprise sous peu.';

  @override
  String importWritingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importation de $count pages…',
      one: 'Importation de 1 page…',
    );
    return '$_temp0';
  }

  @override
  String importWritingSection(String name) {
    return 'Importation de « $name »…';
  }

  @override
  String get insertBoard => 'Tableau Kanban';

  @override
  String get insertBoardTip => 'Des colonnes de cartes que vous faites avancer';

  @override
  String get insertCode => 'Code';

  @override
  String get insertEquation => 'Équation';

  @override
  String get insertFile => 'Fichier';

  @override
  String get insertFlashcardItem => 'Fiche';

  @override
  String get insertGroupImport => 'Importer';

  @override
  String get insertGroupLinkUp => 'Liens';

  @override
  String get insertGroupWrite => 'Écrire';

  @override
  String get insertLinkToPage => 'Lier à une page';

  @override
  String get insertPageLink => 'Lien';

  @override
  String get insertPageWindow => 'Fenêtre';

  @override
  String get insertPdfAsCard => 'Dans un lecteur contextuel';

  @override
  String get insertPdfAsCardTip =>
      'Place un petit bouton sur la page. Cliquez dessus pour lire le PDF dans le lecteur d’Openote, par-dessus vos notes.';

  @override
  String get insertPdfFailed => 'Impossible d’importer le PDF.';

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages importées',
      one: '1 page importée',
    );
    return '$_temp0$where. Écrivez dessus au stylet et cherchez dans leur texte.';
  }

  @override
  String get insertPdfOntoThisPage => ' sur cette page';

  @override
  String get insertPdfPerPage => 'Chacune sur sa propre page';

  @override
  String get insertPdfPrintout => 'Imprimé sur cette page';

  @override
  String get insertPdfSlides => 'PDF';

  @override
  String get insertPdfUnreadable => 'Impossible de lire le PDF.';

  @override
  String get insertPickImages => 'Images';

  @override
  String get insertPickTables => 'Tableaux';

  @override
  String get insertPickVideo => 'Vidéo et audio';

  @override
  String get insertPicture => 'Image';

  @override
  String get insertTable => 'Tableau';

  @override
  String get insertTableFromFile => 'D’un fichier';

  @override
  String get insertTableFromFileTip => 'CSV ou Excel';

  @override
  String get insertVideo => 'Vidéo';

  @override
  String get insertVideoTip => 'Un enregistrement, ou n’importe quel lien web';

  @override
  String mathSemanticLabel(String latex) {
    return 'Équation : $latex';
  }

  @override
  String get navBinEmpty => 'Rien de supprimé.';

  @override
  String navBinRetention(int days) {
    return 'Les éléments sont supprimés définitivement au bout de $days jours.';
  }

  @override
  String get navColour => 'Couleur';

  @override
  String get navComingUp => 'À venir';

  @override
  String navDeleteForeverTitle(String title) {
    return 'Supprimer définitivement « $title » ?';
  }

  @override
  String get navDeletePermanently => 'Supprimer définitivement';

  @override
  String get navSectionsHeader => 'Sections';

  @override
  String get navNewSectionOrGroup => 'Nouvelle section ou groupe';

  @override
  String get dropMoveAbove => 'Placer au-dessus';

  @override
  String get dropMoveBelow => 'Placer en dessous';

  @override
  String get dropGroupTogether => 'Regrouper';

  @override
  String get dropMoveIntoGroup => 'Déplacer dans le groupe';

  @override
  String get dropMoveToSection => 'Déplacer vers la section';

  @override
  String get navBinEmptyAction => 'Vider';

  @override
  String get navBinEmptyTitle => 'Vider la corbeille ?';

  @override
  String get navBinEmptyBody =>
      'Tout son contenu est supprimé définitivement. Cette action est irréversible.';

  @override
  String get navBinEmptySharedNote =>
      'Les carnets d’un dossier cloud sont seulement retirés de cet appareil.';

  @override
  String get navBinDeleteOneBody => 'Cette action est irréversible.';

  @override
  String get navBinKeepsCloudCopy =>
      'Il est dans un dossier cloud, vos autres appareils gardent donc leur copie.';

  @override
  String get navBinDeleteNotebookBody =>
      'Toutes ses pages sont supprimées aussi. Cette action est irréversible.';

  @override
  String get navBinKindPage => 'Page';

  @override
  String get navBinKindSection => 'Section';

  @override
  String get navBinKindGroup => 'Groupe';

  @override
  String get navBinKindNotebook => 'Carnet';

  @override
  String navBinItemLine(String kind, String when) {
    return '$kind · $when';
  }

  @override
  String get reviewTitle => 'Relire';

  @override
  String reviewChip(int count) {
    return '$count à relire';
  }

  @override
  String get reviewChecking => 'Vérification…';

  @override
  String fixNoticeRevert(String word) {
    return 'Remettre « $word »';
  }

  @override
  String reviewSubtitle(int count, String language) {
    return 'Sur cette page · $count à relire · $language';
  }

  @override
  String get reviewSpelling => 'Orthographe';

  @override
  String get reviewGrammar => 'Grammaire';

  @override
  String get reviewPunctuation => 'Ponctuation';

  @override
  String get reviewFixAll => 'Tout corriger';

  @override
  String get reviewAccept => 'Accepter';

  @override
  String get reviewIgnore => 'Ignorer';

  @override
  String get reviewAddToDictionary => 'Ajouter au dictionnaire';

  @override
  String get reviewNotInDictionary => 'Absent du dictionnaire';

  @override
  String get reviewRemove => 'Supprimer';

  @override
  String get reviewAllClear => 'Rien à relire.';

  @override
  String reviewFixedSpelling(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fautes d’orthographe corrigées.',
      one: '1 faute d’orthographe corrigée.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedGrammar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fautes de grammaire corrigées.',
      one: '1 faute de grammaire corrigée.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedPunctuation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erreurs de ponctuation corrigées.',
      one: '1 erreur de ponctuation corrigée.',
    );
    return '$_temp0';
  }

  @override
  String get navHideSections => 'Masquer les sections';

  @override
  String get navRecent => 'Récents';

  @override
  String get navFavourites => 'Favoris';

  @override
  String get navHomeEmpty =>
      'Les pages que vous ouvrez apparaissent ici. Ajoutez une page aux favoris depuis son menu.';

  @override
  String get navRecentTip => 'Pages récentes et favoris';

  @override
  String get navLinkCopied => 'Lien copié.';

  @override
  String navLockedCannotDelete(String title) {
    return '« $title » est verrouillée. Enlevez d’abord son mot de passe.';
  }

  @override
  String get navMenuAddFavourite => 'Ajouter aux favoris';

  @override
  String get navMenuCopyLink => 'Copier le lien';

  @override
  String get navMenuDuplicate => 'Dupliquer';

  @override
  String get navMenuMakeSubpage => 'Mettre en sous-page';

  @override
  String get navMenuMoveBackOut => 'Remonter d’un niveau';

  @override
  String get navMenuMoveDown => 'Descendre';

  @override
  String get navMenuMoveToGroup => 'Déplacer vers un groupe';

  @override
  String get navMenuMoveUp => 'Monter';

  @override
  String get navMenuNewPage => 'Nouvelle page';

  @override
  String get navMenuPrint => 'Imprimer';

  @override
  String get navMenuPrintSection => 'Imprimer la section';

  @override
  String get navMenuRemoveDeadline => 'Enlever la date limite';

  @override
  String get navMenuRemoveFavourite => 'Retirer des favoris';

  @override
  String get navMenuRemovePasscode => 'Enlever le mot de passe';

  @override
  String get navMenuRename => 'Renommer';

  @override
  String get navMenuSetDeadline => 'Définir la date limite';

  @override
  String get navMenuSortAZ => 'Trier par nom';

  @override
  String get navMenuSortEdited => 'Trier par dernière modification';

  @override
  String navNewPageIn(String section) {
    return 'Nouvelle page dans $section';
  }

  @override
  String get navNewSection => 'Nouvelle section';

  @override
  String get navNewSectionGroup => 'Nouveau groupe';

  @override
  String get navNoGroupTopLevel => 'Aucun groupe';

  @override
  String navNoMatches(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get navNoPages => 'Pas encore de page';

  @override
  String get navNoSections => 'Pas encore de section';

  @override
  String get navOpen => 'Ouvrir';

  @override
  String get navSeeAll => 'Tout voir';

  @override
  String navPasscodeRemoved(String title) {
    return 'Mot de passe enlevé de « $title ».';
  }

  @override
  String get navRecycleBin => 'Corbeille';

  @override
  String get navRestore => 'Restaurer';

  @override
  String get navSearchHint => 'Rechercher';

  @override
  String get navShowSections => 'Afficher les sections';

  @override
  String get navUndo => 'Annuler';

  @override
  String navMovedToBin(String title) {
    return '« $title » a été mis à la corbeille.';
  }

  @override
  String get navUntitled => 'Sans titre';

  @override
  String get defaultNotebookName => 'Mon carnet';

  @override
  String defaultSectionName(int number) {
    return 'Section $number';
  }

  @override
  String defaultGroupName(int number) {
    return 'Groupe $number';
  }

  @override
  String get defaultPageName => 'Page sans titre';

  @override
  String defaultCopyName(String name) {
    return '$name (copie)';
  }

  @override
  String nbCheckingPageProgress(int done, int total) {
    return 'Vérification de la page $done sur $total…';
  }

  @override
  String get nbCheckingPages => 'Vérification des pages…';

  @override
  String get nbRemoveFromComputer => 'Retirer de cet appareil';

  @override
  String get nbDeleteEverywhere => 'Supprimer partout';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return 'Supprimer « $title » partout ?';
  }

  @override
  String get nbDeleteEverywhereBody =>
      'Il est supprimé du dossier cloud et de tous les appareils qui l’utilisent. C’est irréversible.';

  @override
  String nbRemoveSharedTitle(String title) {
    return 'Retirer « $title » de cet appareil ?';
  }

  @override
  String get nbCreate => 'Créer';

  @override
  String get nbDuplicate => 'Dupliquer';

  @override
  String nbDuplicateGroup(int copies, String title, String size) {
    return '« $title » · $copies copies · $size à libérer';
  }

  @override
  String get nbDuplicates => 'Doublons possibles';

  @override
  String get nbDuplicatesHint =>
      'Ils ont le même nom et le même nombre de pages. Gardez le plus gros, car un plus petit peut être une importation inachevée.';

  @override
  String get nbImportBusy =>
      'Une importation est déjà en cours — une à la fois.';

  @override
  String get nbImportGit => 'Adresse git';

  @override
  String get nbImportMarkdown => 'Dossier Markdown';

  @override
  String get nbImportStarted =>
      'Importation en arrière-plan — continuez ; la carte dans le coin préviendra quand ce sera fini.';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return 'Importé $what depuis OneNote.$strokeNote';
  }

  @override
  String nbImportedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages importées',
      one: '1 page importée',
    );
    return '$_temp0';
  }

  @override
  String nbImportedPagesProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages importées…',
      one: '1 page importée…',
    );
    return '$_temp0';
  }

  @override
  String get nbMoveToBin => 'Mettre à la corbeille';

  @override
  String get nbNameHint => 'Nom du carnet';

  @override
  String get nbNewTitle => 'Nouveau carnet';

  @override
  String get nbNoMarkdown => 'Aucun fichier Markdown trouvé dans ce dossier.';

  @override
  String get nbNothingToRepair => 'Rien à réparer.';

  @override
  String get nbOneFileEmpty =>
      'Impossible de lire quoi que ce soit dans ce fichier .one.';

  @override
  String get nbOnePkgFileType => 'Paquet de carnet OneNote';

  @override
  String nbReadFileFailed(String reason) {
    return 'Impossible de lire ce fichier : $reason';
  }

  @override
  String nbReadFolderFailed(String reason) {
    return 'Impossible d’importer ce dossier : $reason';
  }

  @override
  String get nbReadingFolder => 'Lecture du dossier…';

  @override
  String get nbRename => 'Renommer';

  @override
  String nbRepairFailed(String reason) {
    return 'La réparation a échoué : $reason';
  }

  @override
  String nbRepaired(String boxes, String pages) {
    return '$boxes réparés sur $pages.';
  }

  @override
  String nbRepairedBoxes(int blocks) {
    String _temp0 = intl.Intl.pluralLogic(
      blocks,
      locale: localeName,
      other: '$blocks blocs',
      one: '1 bloc',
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
  String get nbTitle => 'Carnets';

  @override
  String get objectRowCharacters => 'Caractères';

  @override
  String get objectRowCharactersNoSpaces => 'Sans les espaces';

  @override
  String get objectRowLandscape => 'Paysage';

  @override
  String objectRowMinutes(int n) {
    return '$n min';
  }

  @override
  String get objectRowPaperSize => 'Format du papier';

  @override
  String get objectRowReadingTime => 'Temps de lecture';

  @override
  String get objectRowSnapOff => 'Aligner sur la grille : non';

  @override
  String get objectRowSnapOn => 'Aligner sur la grille : oui';

  @override
  String get objectRowWordCount => 'Nombre de mots';

  @override
  String objectRowWordTally(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted mots',
      one: '1 mot',
      zero: 'aucun mot',
    );
    return '$_temp0';
  }

  @override
  String get objectRowWords => 'Mots';

  @override
  String get objectRowZoomFit => 'Ajuster à l’écran';

  @override
  String objectRowZoomIn(String keys) {
    return 'Zoomer ($keys)';
  }

  @override
  String objectRowZoomOut(String keys) {
    return 'Dézoomer ($keys)';
  }

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent %';
  }

  @override
  String objectRowZoomReset(String keys) {
    return 'Réinitialiser le zoom ($keys)';
  }

  @override
  String get onboardingCloudAction => 'Se connecter';

  @override
  String get onboardingCloudBody =>
      'Choisissez un fichier exporté ou connectez-vous à Microsoft.';

  @override
  String get onboardingCloudTitle => 'Importer depuis OneNote';

  @override
  String get onboardingFreshAction => 'Créer';

  @override
  String get onboardingFreshBody =>
      'Un carnet vide. Vous pourrez importer des notes plus tard.';

  @override
  String get onboardingFreshTitle => 'Nouveau carnet';

  @override
  String get onboardingImportDone => 'Votre carnet est prêt';

  @override
  String get onboardingImportRunning =>
      'Continuez. La carte dans le coin indique quand c’est terminé.';

  @override
  String onboardingImportingFile(String fileName) {
    return 'Importation de $fileName';
  }

  @override
  String get onboardingNoNativeCore =>
      'Cette version d’Openote ne peut pas importer de fichiers OneNote.';

  @override
  String get onboardingOneNoteAction => 'Choisir un fichier';

  @override
  String get onboardingOnePkgFileType => 'Paquet de carnet OneNote';

  @override
  String get onboardingOpenFailed => 'Impossible d’ouvrir ce carnet.';

  @override
  String get onboardingReadFailed => 'Impossible de lire ce fichier.';

  @override
  String get onboardingStartWriting => 'Commencer à écrire';

  @override
  String get onboardingStep1Body =>
      'Cliquez n’importe où et tapez. Déplacez une zone par sa barre du haut, et glissez-y des images.';

  @override
  String get onboardingStep1Title => 'Écrivez où vous voulez';

  @override
  String onboardingStep2Body(String keys) {
    return 'Appuyez sur $keys pour une équation, et 1/2 devient une fraction. Dessinez au stylet, au doigt ou à la souris depuis l’onglet Dessin.';
  }

  @override
  String get onboardingStep2Title => 'Maths et dessin';

  @override
  String get onboardingStep3Body =>
      'Chaque carnet est un dossier au format ouvert, sans compte à créer. Placez-le dans un dossier cloud pour l’utiliser sur vos autres appareils.';

  @override
  String get onboardingStep3Title => 'Vos notes sont à vous';

  @override
  String get onboardingSyncAction => 'Configurer';

  @override
  String get onboardingSyncBodyAlso =>
      'Aucun de ceux-là ? Choisissez le dossier vous-même.';

  @override
  String get onboardingSyncBodyFirst =>
      'Google Drive, OneDrive, iCloud, Dropbox, Syncthing ou GitHub.';

  @override
  String get onboardingSyncTitle => 'Synchroniser avec un autre appareil';

  @override
  String get oneNoteCloudContinue => 'Continuer avec Microsoft';

  @override
  String get oneNoteCloudEmpty => 'Aucun carnet sur ce compte.';

  @override
  String get oneNoteCloudLoading => 'Recherche de vos carnets…';

  @override
  String get oneNoteCloudOther => 'Utiliser un autre compte';

  @override
  String get oneNoteCloudSignIn => 'Se connecter à Microsoft';

  @override
  String get oneNoteCloudSigningIn => 'En attente de votre navigateur…';

  @override
  String get oneNoteCloudTitle => 'Importer depuis OneNote';

  @override
  String get oneNoteFileBody =>
      'Sans connexion. Exportez d’abord un carnet ou une section depuis OneNote sous Windows.';

  @override
  String get oneNoteFileTitle => 'Utiliser un fichier exporté';

  @override
  String get oneNotePickTitle => 'Quels carnets ?';

  @override
  String get oneNoteSignInBody =>
      'Fonctionne avec un compte Microsoft personnel.';

  @override
  String get penButtonEraser => 'Gomme';

  @override
  String get penButtonLasso => 'Lasso';

  @override
  String get penButtonNothing => 'Rien';

  @override
  String get penButtonSelect => 'Sélectionner';

  @override
  String get settingsAbout => 'À propos';

  @override
  String get settingsAi => 'Accès de l’IA';

  @override
  String get settingsAiOff =>
      'Désactivé. Connectez Claude ou un autre assistant IA.';

  @override
  String get settingsAiOn =>
      'Activé. Les assistants IA de cet appareil peuvent lire vos notes.';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsCheckUpdates => 'Rechercher les mises à jour';

  @override
  String get settingsConnections => 'Connexions';

  @override
  String get settingsDiagnostics => 'Diagnostics';

  @override
  String get settingsHelp => 'Aide';

  @override
  String get settingsUiScale => 'Taille de l’interface';

  @override
  String get settingsUiScaleHint => 'Agrandit ou réduit toute la fenêtre.';

  @override
  String settingsUiScaleLimited(String size) {
    return 'Affichage à $size : cette fenêtre est trop petite pour plus.';
  }

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsLanguageAuto => 'Par défaut du système';

  @override
  String get settingsLanguageContribute =>
      'Comment ajouter ou corriger une langue';

  @override
  String get settingsPenAndTouch => 'Stylet et tactile';

  @override
  String get settingsPenButton => 'Le bouton latéral du stylet';

  @override
  String get settingsPenButtonHint =>
      'L’outil obtenu tant que vous le maintenez.';

  @override
  String get settingsHoldToErase => 'Maintenir immobile pour effacer';

  @override
  String get settingsHoldToEraseHint =>
      'Il efface jusqu’à ce que vous leviez le stylet.';

  @override
  String get settingsScribbleToErase => 'Gribouiller pour effacer';

  @override
  String get settingsScribbleToEraseHint =>
      'Gribouillez sur l’écriture pour l’effacer.';

  @override
  String get settingsPenTest => 'Test du stylet et du tactile';

  @override
  String get settingsPenTestHint =>
      'Ce que votre stylet et ses boutons signalent.';

  @override
  String get settingsShortcuts => 'Raccourcis clavier';

  @override
  String get settingsReportProblem =>
      'Signaler un problème ou proposer une idée';

  @override
  String get settingsReportProblemHint =>
      'Ouvre GitHub. Un compte GitHub gratuit est nécessaire.';

  @override
  String get settingsContact => 'Contact';

  @override
  String get settingsContactHint =>
      'Écrire à info@openote.org. Ouvre votre application de messagerie.';

  @override
  String get settingsSpellCheck => 'Correcteur orthographique';

  @override
  String get appearanceNightInk => 'Encre de nuit';

  @override
  String get appearanceMidnight => 'Minuit';

  @override
  String get appearanceHighContrast => 'Contraste élevé';

  @override
  String get settingsMatchComputer => 'Suivre mon appareil';

  @override
  String get settingsMatchComputerHint =>
      'Clair ou sombre, comme votre appareil.';

  @override
  String get settingsWhenLight => 'Quand mon appareil est clair';

  @override
  String get settingsWhenDark => 'Quand mon appareil est sombre';

  @override
  String get settingsThemeGallery => 'Thèmes';

  @override
  String settingsThemeFollowingLight(String name) {
    return 'Votre appareil est clair en ce moment, Openote affiche donc $name.';
  }

  @override
  String settingsThemeFollowingDark(String name) {
    return 'Votre appareil est sombre en ce moment, Openote affiche donc $name.';
  }

  @override
  String get settingsFestive => 'Décorations de saison';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsTouchDrawing => 'Dessiner au doigt';

  @override
  String get settingsTouchDrawingHint =>
      'À deux doigts, c’est toujours déplacer et zoomer.';

  @override
  String settingsUpToDate(String version) {
    return 'Vous êtes à jour ($version).';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => 'Visite guidée';

  @override
  String get settingsWelcomeTourHint => 'Une courte visite d’Openote.';

  @override
  String get settingsWhatsNew => 'Nouveautés';

  @override
  String get settingsWriting => 'Écriture et dessin';

  @override
  String get shellAlreadyUpToDate => 'À jour.';

  @override
  String shellCloseEsc(String keys) {
    return 'Fermer ($keys)';
  }

  @override
  String get shellCreateFirstPage => 'Nouvelle page';

  @override
  String get shellDemoNothingSaved => 'Démo. Rien n’est enregistré.';

  @override
  String get shellEmptyBody =>
      'Tout ce que vous faites ici reste sur votre appareil,\ndans un format ouvert qui vous appartient.';

  @override
  String get shellEmptyTitle => 'Pas encore de pages';

  @override
  String get shellHeadingsHint =>
      'Commencez une ligne par # pour créer un titre.';

  @override
  String get shellLinkedFrom => 'Liée depuis';

  @override
  String get shellLinksTo => 'Pointe vers';

  @override
  String shellNextMatch(String keys) {
    return 'Résultat suivant ($keys)';
  }

  @override
  String get shellNoBacklinks => 'Aucune page ne pointe encore ici.';

  @override
  String get shellNoHeadings => 'Aucun titre sur cette page.';

  @override
  String get shellNoLinks => 'Cette page ne pointe encore nulle part.';

  @override
  String get shellNoMatches => 'Aucun résultat';

  @override
  String get shellNoTags => 'Pas encore d’étiquette dans ce carnet.';

  @override
  String get shellNothingReplaced => 'Rien n’a été remplacé.';

  @override
  String shellPreviousMatch(String keys) {
    return 'Résultat précédent ($keys)';
  }

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications reçues.',
      one: '1 modification reçue.',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => 'Remplacer';

  @override
  String get shellReplaceAll => 'Tout remplacer';

  @override
  String get shellReplaceWith => 'Remplacer par';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correspondances remplacées.',
      one: '1 correspondance remplacée.',
    );
    return '$_temp0';
  }

  @override
  String get shellChangesSaved => 'Modifications enregistrées';

  @override
  String get shellSaving => 'Enregistrement…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag  ($count)';
  }

  @override
  String get shellTagsHint =>
      'Étiquetez une ligne pour la retrouver, la réviser ou lui donner une échéance.';

  @override
  String get shellUnlock => 'Déverrouiller';

  @override
  String get tableColumnLeft => 'Insérer une colonne à gauche';

  @override
  String get tableColumnRight => 'Insérer une colonne à droite';

  @override
  String get tableDeleteColumn => 'Supprimer la colonne';

  @override
  String get tableDeleteRow => 'Supprimer la ligne';

  @override
  String get tableRowAbove => 'Insérer une ligne au-dessus';

  @override
  String get tableRowBelow => 'Insérer une ligne en dessous';

  @override
  String get tagContact => 'Contact';

  @override
  String get tagCritical => 'Urgent';

  @override
  String get tagCustom => 'Étiquette';

  @override
  String get tagDefinition => 'Définition';

  @override
  String get tagIdea => 'Idée';

  @override
  String get tagImportant => 'Important';

  @override
  String get tagQuestion => 'Question';

  @override
  String get tagRemember => 'À retenir';

  @override
  String get tagTodo => 'À faire';

  @override
  String get touchDrawAlways => 'Toujours';

  @override
  String get touchDrawAuto => 'Automatique';

  @override
  String get touchDrawNever => 'Jamais';

  @override
  String updateAvailable(String version) {
    return 'Openote $version est disponible';
  }

  @override
  String updateYouHave(String version) {
    return 'Vous avez la $version.';
  }

  @override
  String get updateDownloading => 'Téléchargement…';

  @override
  String updateDownloadingPercent(int percent) {
    return 'Téléchargement… $percent %';
  }

  @override
  String get updateWillRestart =>
      'Vos notes sont d’abord enregistrées. Openote se ferme ensuite, se met à jour et se rouvre.';

  @override
  String get updateInstallYourself =>
      'Téléchargez-le et installez-le vous-même.';

  @override
  String get updateNotNow => 'Pas maintenant';

  @override
  String get updateNow => 'Mettre à jour';

  @override
  String get updateDownload => 'Télécharger';

  @override
  String get settingsGrammarCheck => 'Vérifier la grammaire';

  @override
  String get settingsAutoCorrect => 'Corriger les petites fautes de frappe';

  @override
  String get settingsAutoCapitalize =>
      'Mettre une majuscule en début de phrase';

  @override
  String get settingsSpellLanguage => 'Langue de l’orthographe';

  @override
  String get settingsSpellLanguageSystem => 'Par défaut du système';

  @override
  String get settingsSpellLanguageOther => 'Autre langue (non vérifiée)';

  @override
  String get settingsEnglishAU => 'Anglais (Australie)';

  @override
  String get settingsEnglishGB => 'Anglais (Royaume-Uni)';

  @override
  String get settingsEnglishUS => 'Anglais (États-Unis)';

  @override
  String get settingsEnglishCA => 'Anglais (Canada)';

  @override
  String get settingsEnglishIN => 'Anglais (Inde)';

  @override
  String get settingsWritingEnglishOnly =>
      'La grammaire, la correction des fautes de frappe et les majuscules ne fonctionnent qu’en anglais.';

  @override
  String get barTabWrite => 'Écrire';

  @override
  String get insertNotYet => 'Pas encore';

  @override
  String get barHideKeyboard => 'Masquer le clavier';

  @override
  String get pageSheetBlank => 'Vierge';

  @override
  String get pageSheetGrid => 'Grille';

  @override
  String get pageSheetDots => 'Points';

  @override
  String get pageSheetRuled => 'Lignée';

  @override
  String get pageSheetPaper => 'Papier';

  @override
  String get pageSheetCanvas => 'Toile';

  @override
  String get pageSheetSnap => 'Aimanter';

  @override
  String get pageSheetFit => 'Ajuster';

  @override
  String get navOpening => 'Ouverture du carnet…';

  @override
  String get openFolderTitle => 'Ouvrir depuis un dossier';

  @override
  String get openFolderBody =>
      'Choisissez le dossier où se trouvent vos carnets, par exemple un dossier Google Drive, OneDrive ou Dropbox.';

  @override
  String get openFolderChoose => 'Choisir un dossier';

  @override
  String get openFolderNone =>
      'Aucun carnet ici. Choisissez le dossier qui les contient, ou le dossier d’un carnet (se terminant par .onotebook).';

  @override
  String get openFolderLooking => 'Recherche de carnets…';

  @override
  String get openFolderReading => 'Lecture des notes…';

  @override
  String get openFolderOpened =>
      'Ouvert. Les images se chargent quand vous y arrivez.';

  @override
  String get openFolderUnreadable =>
      'Impossible de lire ce dossier. Choisissez-le à nouveau et autorisez l’accès.';

  @override
  String get openFolderNotNotebook =>
      'Ce dossier n’est pas un carnet. Choisissez-en un se terminant par .onotebook.';

  @override
  String openFolderReadFailed(String reason) {
    return 'Impossible de lire ce carnet. $reason';
  }

  @override
  String get openNoticeNotFound => 'Carnet introuvable';

  @override
  String get openNoticeNotNotebook => 'Ce n’est pas un carnet';

  @override
  String get openNoticeAdded => 'Carnet ajouté';

  @override
  String get openNoticeFailed => 'Impossible d’ouvrir le carnet';

  @override
  String get openNoticeUntouched => 'Vos autres carnets n’ont pas changé.';

  @override
  String openMissing(String title) {
    return 'Impossible d’ouvrir « $title » car son fichier de travail est introuvable. S’il est sur un disque ou une clé USB, branchez-le et réessayez. Vos notes sont en sécurité dans le dossier du carnet.';
  }

  @override
  String openBusy(String title) {
    return 'Impossible d’ouvrir « $title ». Un autre programme l’utilise peut-être, ou le disque est plein. Vos notes sont en sécurité. Réessayez dans un instant.';
  }

  @override
  String get openGone => 'Il a peut-être été déplacé, renommé ou supprimé.';

  @override
  String get openUnreadable =>
      'Impossible de lire ce fichier. Un autre programme l’utilise peut-être, ou vous n’avez pas l’autorisation.';

  @override
  String get openNotNotebook => 'Ce fichier n’est pas un carnet Openote.';

  @override
  String get openWorkingFile =>
      'C’est un fichier de travail, pas un carnet. Ouvrez plutôt le dossier du carnet.';

  @override
  String openCopied(String title) {
    return 'Une copie de « $title » est maintenant dans vos carnets. Vos modifications vont dans la copie, pas dans le fichier ouvert.';
  }

  @override
  String openAlready(String title) {
    return '« $title » est déjà ouvert.';
  }

  @override
  String openDone(String title) {
    return '« $title » ouvert.';
  }

  @override
  String notebookPointerNote(String title) {
    return 'Carnet Openote : « $title »\n\nDouble-cliquez sur ce fichier pour l’ouvrir.\n\nLe carnet, c’est tout ce dossier : gardez ses fichiers ensemble. Pour l’utiliser sur vos autres appareils, conservez-le dans un dossier cloud.';
  }

  @override
  String get openFolderAndroidHint =>
      'Choisissez le dossier où se trouvent vos carnets. Dans Google Drive, c’est en général « Openote ». Touchez ensuite « Utiliser ce dossier ».';

  @override
  String get openFolderFound => 'Carnets trouvés';

  @override
  String protectLockTitle(String title) {
    return 'Verrouiller « $title »';
  }

  @override
  String protectLockedTitle(String title) {
    return '« $title » est verrouillée';
  }

  @override
  String get protectReadHint => 'Saisissez le mot de passe pour la lire.';

  @override
  String get protectBetaHeadline =>
      'Bêta : verrouiller cache la page. Cela ne la chiffre pas encore.';

  @override
  String get protectBetaBody =>
      'Toute personne pouvant ouvrir les fichiers de votre carnet peut quand même la lire. Un mot de passe oublié ne peut pas être récupéré.';

  @override
  String get protectPasscode => 'Mot de passe';

  @override
  String get protectPasscodeAgain => 'Confirmez le mot de passe';

  @override
  String get protectAskAgain => 'Le redemander';

  @override
  String get protectLock => 'Verrouiller';

  @override
  String get protectEnterPasscode => 'Saisissez un mot de passe.';

  @override
  String get protectMismatch => 'Les mots de passe ne correspondent pas.';

  @override
  String get protectWrong => 'Mot de passe incorrect.';

  @override
  String get protectPolicyAlways => 'À chaque fois';

  @override
  String get protectPolicyTenMinutes => 'Après 10 minutes';

  @override
  String get protectPolicyOneHour => 'Après 1 heure';

  @override
  String get protectPolicySession => 'Au redémarrage d’Openote';

  @override
  String get linkTitleNew => 'Lien';

  @override
  String get linkTitleEdit => 'Modifier le lien';

  @override
  String get linkTextToShow => 'Texte affiché';

  @override
  String get linkNothingSelected => 'Rien n’était sélectionné.';

  @override
  String get linkAddress => 'Adresse';

  @override
  String get linkOrPage => 'ou lier à une page';

  @override
  String get linkRemove => 'Supprimer le lien';

  @override
  String get linkUpdate => 'Mettre à jour';

  @override
  String get linkInsert => 'Insérer';

  @override
  String get linkNeedWords => 'Donnez au lien un texte à afficher.';

  @override
  String get linkBadAddress =>
      'Openote ne peut pas ouvrir cette adresse. Essayez par exemple https://example.com.';

  @override
  String get linkNoCaret => 'Cliquez d’abord à l’endroit du lien.';

  @override
  String get linkOneLine => 'Sélectionnez des mots sur une seule ligne.';

  @override
  String get linkOnObject =>
      'Les liens se placent sur des mots, pas sur des images, des tableaux ou des fiches.';

  @override
  String get linkOnMaths => 'Impossible de placer un lien sur une équation.';

  @override
  String get linkBrackets => 'Sélectionnez des mots sans crochets.';

  @override
  String get linkNested =>
      'Sélectionnez des mots sans mise en forme, ou cliquez dans un lien pour le modifier.';

  @override
  String fileLinkTitle(String name) {
    return 'Ouvrir « $name » ?';
  }

  @override
  String fileLinkFrom(String folder) {
    return 'Depuis $folder sur cet appareil';
  }

  @override
  String fileLinkMissing(String name) {
    return '« $name » n’est pas sur cet appareil.';
  }

  @override
  String get fileLinkRuns =>
      'Les liens ne peuvent pas ouvrir de programmes ni de scripts.';

  @override
  String get fileLinkNetwork =>
      'Choisissez un élément de cet appareil, pas d’un réseau.';

  @override
  String get settingsKeepRunning => 'Rester actif quand je ferme la fenêtre';

  @override
  String get settingsKeepRunningHint =>
      'La synchronisation et les rappels continuent.';

  @override
  String get backgroundTitle => 'Openote continue de synchroniser';

  @override
  String get backgroundBody =>
      'Il reste ouvert discrètement pour que vos notes et rappels continuent de fonctionner.';

  @override
  String get backgroundCloseCompletely => 'Fermer complètement';

  @override
  String get backgroundQuit => 'Quitter';

  @override
  String get alertsTitle => 'Alertes d’événements';

  @override
  String get alertsIntro =>
      'Openote peut vous alerter avant un événement. Choisissez quels types. Il devine le type d’après le nom de l’événement.';

  @override
  String get alertsPreset => 'M’alerter 10 minutes avant les événements';

  @override
  String get alertsAllOff => 'Tout désactiver';

  @override
  String get alertsWhileRunning =>
      'Les alertes ne s’affichent que lorsque Openote est ouvert. Celles manquées attendent ici.';

  @override
  String get alertsAtStart => 'Au début';

  @override
  String alertsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get eventKindLecture => 'Cours magistral';

  @override
  String get eventKindTutorial => 'TD';

  @override
  String get eventKindLab => 'TP / laboratoire';

  @override
  String get eventKindWorkshop => 'Atelier';

  @override
  String get eventKindSeminar => 'Séminaire';

  @override
  String get eventKindExam => 'Examen / contrôle';

  @override
  String get eventKindMeeting => 'Réunion';

  @override
  String get eventKindOther => 'Autres';

  @override
  String get commonOk => 'OK';

  @override
  String get saveProblemNotAddedShort => 'Impossible d’ajouter';

  @override
  String get saveProblemNotAdded =>
      'Impossible d’enregistrer cette image ou ce fichier : il n’est donc pas dans votre carnet. Vérifiez que le disque n’est ni plein ni en lecture seule, puis ajoutez-le à nouveau.';

  @override
  String get saveProblemNotOnDriveShort => 'Pas encore sur Drive';

  @override
  String get saveProblemNotRecordedShort => 'Enregistré, mais pas synchronisé';

  @override
  String get saveProblemNotRecorded =>
      'Vos notes sont enregistrées, mais vos autres appareils et sauvegardes peuvent prendre du retard. Rien n’est perdu.\n\nVérifiez que le disque n’est ni plein ni en lecture seule, et que votre app cloud a terminé. Openote réessaie à chaque enregistrement.';

  @override
  String get saveProblemPageShort => 'Page non enregistrée';

  @override
  String get saveProblemPage =>
      'Vos modifications sont toujours à l’écran. Vérifiez que le disque n’est pas plein et qu’aucun autre programme n’a ouvert le carnet. Openote réessaie quand vous tapez.\n\nSi vous fermez Openote, il reste ouvert une fois. Fermez-le à nouveau et ces modifications sont perdues.';

  @override
  String get saveProblemPicturesShort => 'Des images manquent peut-être';

  @override
  String saveProblemPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count images ou dessins sont introuvables sur cet appareil : ils s’affichent donc vides. Ils reviennent si un autre appareil les synchronise ou si vous les ajoutez à nouveau.\n\nVérifiez que le disque n’est ni plein ni en lecture seule, puis rouvrez le carnet.',
      one:
          '1 image ou dessin est introuvable sur cet appareil : il s’affiche donc vide. Il revient si un autre appareil le synchronise ou si vous l’ajoutez à nouveau.\n\nVérifiez que le disque n’est ni plein ni en lecture seule, puis rouvrez le carnet.',
    );
    return '$_temp0';
  }

  @override
  String get saveProblemListLockedShort => 'Liste des carnets en lecture seule';

  @override
  String get saveProblemNewerShort => 'Lecture seule. Mettez Openote à jour';

  @override
  String get saveProblemNewer =>
      'Un Openote plus récent a modifié ce carnet. Vos notes sont en sécurité, mais ce que vous tapez maintenant n’est pas conservé.\n\nMettez Openote à jour pour le modifier.';

  @override
  String get saveProblemListShort => 'Liste des carnets non enregistrée';

  @override
  String get saveProblemList =>
      'Votre liste de carnets et vos réglages ne sont pas enregistrés. Vérifiez le disque. Si vous fermez Openote, il reste ouvert une fois.';

  @override
  String get mcpTitle => 'Accès IA';

  @override
  String get mcpIntro =>
      'Laissez un assistant IA comme Claude lire et parcourir vos notes, vous interroger et créer des fiches. Cela ne fonctionne que sur cet appareil, tant qu’Openote est ouvert. Annuler défait tout ce qu’il ajoute.';

  @override
  String get mcpPasscodeNote =>
      'Les assistants IA ne peuvent ni voir ni modifier ce qui a un mot de passe, même déverrouillé. Un outil capable d’ouvrir les fichiers de votre appareil pourrait quand même le lire.';

  @override
  String get mcpCouldNotStart => 'Impossible de démarrer l’accès IA.';

  @override
  String mcpReady(String lastUsed) {
    return 'Prêt. $lastUsed';
  }

  @override
  String get mcpNeverUsed =>
      'Aucun assistant IA ne l’a utilisé depuis l’ouverture d’Openote.';

  @override
  String get mcpUsedJustNow => 'Utilisé par un assistant IA à l’instant.';

  @override
  String mcpUsedMinutesAgo(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Utilisé par un assistant IA il y a $minutes minutes.',
      one: 'Utilisé par un assistant IA il y a 1 minute.',
    );
    return '$_temp0';
  }

  @override
  String mcpUsedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Utilisé par un assistant IA il y a $hours heures.',
      one: 'Utilisé par un assistant IA il y a 1 heure.',
    );
    return '$_temp0';
  }

  @override
  String get mcpUsedOverADay =>
      'Utilisé par un assistant IA il y a plus d’un jour.';

  @override
  String get mcpRestartHint =>
      'Si votre assistant IA est déjà ouvert, redémarrez-le.';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name est configuré';
  }

  @override
  String mcpSetUpClient(String name) {
    return 'Configurer $name';
  }

  @override
  String get mcpClaudeApp => 'App Claude';

  @override
  String get mcpChatGptApp => 'App ChatGPT';

  @override
  String get mcpWebsiteNote =>
      'Les sites de ChatGPT et Gemini ne peuvent pas se connecter, car ils n’atteignent pas votre appareil. Utilisez leurs applis ou leurs outils en ligne de commande.';

  @override
  String get mcpCopyAddress => 'Copier l’adresse';

  @override
  String get mcpCopyConfiguration => 'Copier la configuration';

  @override
  String get mcpOtherTools => 'Autres outils d’IA (avancé)';

  @override
  String get mcpOtherToolsBody =>
      'Tout outil compatible MCP peut se connecter. La clé est un mot de passe : ne la collez que dans des outils de confiance.';

  @override
  String mcpListening(String port) {
    return 'À l’écoute sur le port $port, sur cet appareil uniquement.';
  }

  @override
  String get mcpNotListening => 'Pas à l’écoute.';

  @override
  String get mcpCliIntro =>
      'Pour les outils en ligne de commande, exécutez une fois :';

  @override
  String get mcpCopyCommand => 'Copier la commande';

  @override
  String get mcpCopied =>
      'Copié. Cela contient un mot de passe : ne le collez que dans vos propres outils.';

  @override
  String get mcpChatGptUnparsable =>
      'Le fichier de réglages de ChatGPT n’a pas été modifié. Copiez la configuration sous Avancé et ajoutez-la vous-même.';

  @override
  String get mcpSaveFailed => 'Impossible d’enregistrer la connexion.';

  @override
  String get mcpChatGptSetUp => 'Configuré. Redémarrez l’appli ChatGPT.';

  @override
  String get mcpChatGptSavedOnly =>
      'Enregistré. La connexion se fera une fois l’appli ChatGPT ou Codex installée.';

  @override
  String mcpClientUnreadable(String name) {
    return 'Impossible de lire le fichier de réglages de $name : il n’a donc pas été modifié. Utilisez les informations sous Avancé.';
  }

  @override
  String mcpClientSetUp(String name) {
    return 'Configuré. Redémarrez $name s’il est ouvert, puis essayez « interroge-moi sur ce que j’ai écrit cette semaine ».';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return '$name ne semble pas installé. La connexion se fera une fois qu’il le sera.';
  }

  @override
  String get timeNow => 'maintenant';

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
    return '$n j';
  }

  @override
  String timeMonthsShort(String n) {
    return '$n mois';
  }

  @override
  String timeYearsShort(String n) {
    return '$n a';
  }

  @override
  String get countdownToday => 'aujourd’hui';

  @override
  String get countdownTomorrow => 'demain';

  @override
  String get countdownYesterday => 'hier';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String countdownDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count jours',
      one: 'il y a 1 jour',
    );
    return '$_temp0';
  }

  @override
  String get countdownPassed => 'passé';

  @override
  String get monthsShort =>
      'janv.,févr.,mars,avr.,mai,juin,juil.,août,sept.,oct.,nov.,déc.';

  @override
  String dateDayMonth(String day, String month) {
    return '$day $month';
  }

  @override
  String dateDayMonthYear(String day, String month, String year) {
    return '$day $month $year';
  }

  @override
  String get gradeAgain => 'À revoir';

  @override
  String get gradeHard => 'Difficile';

  @override
  String get gradeGood => 'Bien';

  @override
  String get gradeEasy => 'Facile';

  @override
  String get deckThisPage => 'Cette page';

  @override
  String get deckThisSection => 'Cette section';

  @override
  String get deckWholeNotebook => 'Tout le carnet';

  @override
  String get studyAnkiText => 'Texte Anki';

  @override
  String studyExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count fiches exportées. Dans Anki, choisissez Fichier ▸ Importer.',
      one: '1 fiche exportée. Dans Anki, choisissez Fichier ▸ Importer.',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => 'Réinitialiser le planning ?';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page':
            'Chaque fiche de cette page redevient nouvelle. Vos notes ne changent pas.',
        'section':
            'Chaque fiche de cette section redevient nouvelle. Vos notes ne changent pas.',
        'other':
            'Chaque fiche du carnet entier redevient nouvelle. Vos notes ne changent pas.',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => 'Réinitialiser';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fiches réinitialisées.',
      one: '1 fiche réinitialisée.',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => 'Terminer';

  @override
  String get studyDeckActions => 'Plus';

  @override
  String get studyExportAnki => 'Exporter vers Anki';

  @override
  String get studySetDeadline => 'Définir la date limite';

  @override
  String get studyChangeDeadline => 'Changer la date limite';

  @override
  String get studyRemoveDeadline => 'Enlever la date limite';

  @override
  String get studyForgetSchedule => 'Réinitialiser le planning';

  @override
  String get studyDue => 'à revoir';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fiches',
      one: '1 fiche',
    );
    return '$_temp0';
  }

  @override
  String studyNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles',
      one: '1 nouvelle',
    );
    return '$_temp0';
  }

  @override
  String get studyReview => 'Récapituler';

  @override
  String get studyAllCaughtUp => 'Tout est à jour.';

  @override
  String studyAllCaughtUpNext(String delay) {
    return 'Tout est à jour. Prochaine fiche dans $delay.';
  }

  @override
  String get studyPracticeAll => 'S’entraîner sur tout';

  @override
  String get studyPracticeNote =>
      'L’entraînement ne change pas votre planning.';

  @override
  String get studyThisSection => 'Récapituler cette section';

  @override
  String studyDeadlineWhen(String when) {
    return 'Date limite $when';
  }

  @override
  String get studyKeepSchedule => 'Ces fiches gardent leur planning.';

  @override
  String get studyDeadlineGoodLuck => 'Toutes les fiches vues. Bonne chance.';

  @override
  String studyDeadlineUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count que vous n’avez pas encore vues.',
      one: '1 que vous n’avez pas encore vue.',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return 'Les $count vues. Continuez.';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '$count à apprendre. $perDay par jour suffisent.';
  }

  @override
  String get studyDeadlineToday => 'Date limite aujourd’hui';

  @override
  String get studySeen => 'Vues';

  @override
  String studyNOfM(String n, String total) {
    return '$n sur $total';
  }

  @override
  String get studyAddDeadline => 'Ajouter une date limite';

  @override
  String studyReviewedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count révisées aujourd’hui',
      one: '1 révisée aujourd’hui',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingToday => 'Rien révisé aujourd’hui';

  @override
  String studyStreakAtRisk(String days) {
    return 'Série de $days jours. Récapitulez aujourd’hui pour la garder.';
  }

  @override
  String studyStreak(String days, String today) {
    return 'Série de $days jours · $today aujourd’hui';
  }

  @override
  String studyActivityTip(String days) {
    return 'Fiches récapitulées ces $days derniers jours';
  }

  @override
  String get studyDeck => 'Paquet';

  @override
  String get studyNoCards => 'Pas encore de fiches.';

  @override
  String get studyRecipeQuestion =>
      'Étiquetez une ligne Question. Mettez la réponse en retrait en dessous.';

  @override
  String get studyRecipeDefinition =>
      'Étiquetez une ligne Définition, écrite « terme — sens ».';

  @override
  String get studyRecipeCloze =>
      'Ou surlignez une partie d’une ligne étiquetée pour la masquer.';

  @override
  String get studyCardsAreNotes => 'Modifiez la note et sa fiche change aussi.';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fiches récapitulées.',
      one: '1 fiche récapitulée.',
    );
    return '$_temp0';
  }

  @override
  String studyStillDue(String count) {
    return '$count encore à revoir dans ce paquet.';
  }

  @override
  String get studyNothingElseDue => 'Rien d’autre à revoir.';

  @override
  String studyNextCardIn(String delay) {
    return 'Prochaine fiche dans $delay.';
  }

  @override
  String studyNeedAnotherLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count méritent un autre coup d’œil.',
      one: '1 mérite un autre coup d’œil.',
    );
    return '$_temp0';
  }

  @override
  String get studyDeadlineTodayDot => 'Date limite aujourd’hui.';

  @override
  String studyUntilDeadline(String countdown) {
    return '$countdown avant la date limite.';
  }

  @override
  String studyUntilDeadlineUnseen(String countdown, String count) {
    return '$countdown avant la date limite · $count encore jamais vues.';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Récapituler celles-ci à nouveau',
      one: 'Récapituler celle-ci à nouveau',
    );
    return '$_temp0';
  }

  @override
  String get studyKeepGoing => 'Continuer';

  @override
  String get studyPracticeBadge => 'Entraînement';

  @override
  String get studyShowAnswer => 'Afficher la réponse';

  @override
  String get studyOpenNote => 'Ouvrir la note';

  @override
  String get studyAnswerHidden => 'Réponse masquée';

  @override
  String get studyAnswer => 'Réponse';

  @override
  String get cardQuestion => 'Question';

  @override
  String get cardAnswer => 'Réponse';

  @override
  String get cardNoQuestion => 'Pas encore de question';

  @override
  String get cardNoAnswer => 'Pas encore de réponse';

  @override
  String get cardTypeQuestion => 'Saisissez la question';

  @override
  String get cardTypeAnswer => 'Saisissez la réponse';

  @override
  String get cardEditSide => 'Modifier ce côté';

  @override
  String get studyFillBlank => 'Texte à trous';

  @override
  String studyDeadlineMenu(String when, String countdown) {
    return 'Date limite $when · $countdown';
  }

  @override
  String get deadlineTitle => 'Date limite';

  @override
  String deadlineTitleFor(String section) {
    return 'Date limite : $section';
  }

  @override
  String deadlineRemoved(String date) {
    return 'Date limite retirée ($date).';
  }

  @override
  String get examUseDate => 'Utiliser cette date';

  @override
  String get examWhatTime => 'À quelle heure commence-t-il ?';

  @override
  String get examDate => 'Date';

  @override
  String get examAddTime => 'Ajouter une heure de début';

  @override
  String get examStarts => 'Début';

  @override
  String get examNoTime => 'Pas d’heure';

  @override
  String get examTimeOptional => 'Facultatif.';

  @override
  String get examShownOnDay => 'Affiché le jour même.';

  @override
  String get examSet => 'Définir';

  @override
  String get weekdaysShort => 'lun.,mar.,mer.,jeu.,ven.,sam.,dim.';

  @override
  String get weekdayInitials => 'L,M,M,J,V,S,D';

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
      other: 'dans $count jours',
      one: 'dans 1 jour',
    );
    return '$_temp0';
  }

  @override
  String get agendaOverdue => 'En retard';

  @override
  String get agendaToday => 'Aujourd’hui';

  @override
  String get agendaTomorrow => 'Demain';

  @override
  String get agendaThisWeek => 'Cette semaine';

  @override
  String get agendaLater => 'Plus tard';

  @override
  String get agendaDone => 'Terminé';

  @override
  String get planShowList => 'Afficher la liste';

  @override
  String get planShowMonth => 'Afficher le mois';

  @override
  String planRemindersAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rappels pendant votre absence',
      one: '1 rappel pendant votre absence',
    );
    return '$_temp0';
  }

  @override
  String planRemindersHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rappels',
      one: 'Un rappel',
    );
    return '$_temp0';
  }

  @override
  String get planDoneAll => 'Tout marquer comme fait';

  @override
  String planTimetableError(String error) {
    return 'Impossible de mettre à jour le calendrier : la dernière copie est affichée. $error';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problèmes du calendrier',
      one: '1 problème du calendrier',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => 'Tout afficher';

  @override
  String get planNothingOnDay => 'Rien ce jour-là.';

  @override
  String get planDoneReminder => 'Marquer comme fait';

  @override
  String get planEmptyHeadline => 'Rien de daté pour l’instant.';

  @override
  String get planEmptyBody =>
      'Les dates limites, rappels et événements du calendrier s’affichent ici.';

  @override
  String get planAddReminder => 'Ajouter un rappel';

  @override
  String get planSubscribe => 'Ajouter un calendrier';

  @override
  String get planAddDate => 'Ajouter une date';

  @override
  String get planMenuReminder => 'Rappel';

  @override
  String get planMenuDeadline => 'Date limite';

  @override
  String get planMenuTask => 'Échéance sur cette page';

  @override
  String get planSettings => 'Réglages du planning';

  @override
  String get planChangeTimetable => 'Changer de calendrier';

  @override
  String get planRemoveTimetable => 'Retirer le calendrier';

  @override
  String get planTimetable => 'Calendrier';

  @override
  String planRefreshError(String name, String error) {
    return '$name : $error. Actualiser';
  }

  @override
  String planRefresh(String name) {
    return 'Actualiser $name';
  }

  @override
  String planRefreshUpdated(String name, String when) {
    return 'Actualiser $name (mis à jour $when)';
  }

  @override
  String get planMoveToday => 'Déplacer à aujourd’hui';

  @override
  String get planMoveTomorrow => 'Déplacer à demain';

  @override
  String get planMoveWeek => 'Décaler d’une semaine';

  @override
  String get planDeleteReminder => 'Supprimer le rappel';

  @override
  String get planClearDate => 'Effacer la date';

  @override
  String get planReadOnly => 'De votre calendrier. Lecture seule.';

  @override
  String get planWhichSection => 'Quelle section ?';

  @override
  String get planTagFirst => 'Étiquetez d’abord une ligne de cette page.';

  @override
  String get planWhichLine => 'Quelle ligne reçoit l’échéance ?';

  @override
  String get planEmptyLine => 'Ligne vide';

  @override
  String get planDueDate => 'Échéance';

  @override
  String planReminderSet(String time, String when) {
    return 'Rappel prévu à $time $when.';
  }

  @override
  String get planTimetableAdded => 'Calendrier ajouté.';

  @override
  String planCouldNotLoad(String error) {
    return 'Impossible de charger ce calendrier. $error';
  }

  @override
  String get planAboutCalendar => 'Problèmes du calendrier';

  @override
  String get planAboutCalendarBody =>
      'Ces parties n’ont pas pu être lues exactement. Les heures sont dans le fuseau horaire de cet appareil.';

  @override
  String get planPickDate => 'Choisir une date';

  @override
  String get planSnooze => 'Reporter';

  @override
  String get planSnooze10 => '10 minutes';

  @override
  String get planSnoozeHour => '1 heure';

  @override
  String get planSnooze3Hours => '3 heures';

  @override
  String get planSnoozeTomorrow => 'Demain';

  @override
  String get planRemindMe => 'Me le rappeler';

  @override
  String get planReminderHint => 'Revoir la démonstration de 2.7';

  @override
  String get planIn30 => 'Dans 30 min';

  @override
  String get planInHour => 'Dans 1 heure';

  @override
  String get planThisEvening => 'Ce soir';

  @override
  String get planTomorrowMorning => 'Demain matin';

  @override
  String get planNudgeNote =>
      'Les rappels s’affichent quand Openote est ouvert. Un rappel manqué vous attend.';

  @override
  String get planSubscribeBody =>
      'Collez l’adresse privée de votre calendrier, depuis Google Agenda, Outlook, Calendrier d’Apple ou un autre. Elle finit souvent par .ics. Aucune connexion requise.';

  @override
  String get planReadOnlyNote =>
      'Openote lit seulement votre calendrier. Il ne le modifie jamais.';

  @override
  String get planSubscribeButton => 'Ajouter';

  @override
  String get planNow => 'En cours';

  @override
  String get planNext => 'Ensuite';

  @override
  String get planThen => 'Puis';

  @override
  String get planUntitledEvent => 'Événement sans titre';

  @override
  String planJoin(String provider) {
    return 'Rejoindre $provider';
  }

  @override
  String planInMinutes(String minutes) {
    return 'dans $minutes min';
  }

  @override
  String planAtTime(String time) {
    return 'à $time';
  }

  @override
  String planUntil(String time) {
    return 'jusqu’à $time';
  }

  @override
  String planCouldNotOpenLink(String url) {
    return 'Impossible d’ouvrir ce lien : $url';
  }

  @override
  String get planPrevMonth => 'Mois précédent';

  @override
  String get planNextMonth => 'Mois suivant';

  @override
  String alertWaiting(String count) {
    return '$count en attente';
  }

  @override
  String alertWaitingMore(String count, String hidden) {
    return '$count en attente · $hidden de plus en dessous';
  }

  @override
  String alertWhileAway(String count) {
    return '$count pendant votre absence';
  }

  @override
  String get alertDismissAll => 'Tout fermer';

  @override
  String get alertDismiss => 'Fermer';

  @override
  String get alertStartingNow => 'commence maintenant';

  @override
  String alertInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dans $count minutes',
      one: 'dans 1 minute',
    );
    return '$_temp0';
  }

  @override
  String alertWasDue(String time) {
    return 'Prévu à $time';
  }

  @override
  String get runWarningTitle => 'Exécuter ce code ?';

  @override
  String get runWarningBody =>
      'Le code s’exécute sur votre appareil, et Openote ne peut pas l’isoler complètement. N’exécutez que du code de confiance.';

  @override
  String get runWarningRun => 'Exécuter';

  @override
  String get runWarningDontRun => 'Ne pas exécuter';

  @override
  String get runWarningDontShow => 'Ne plus afficher';

  @override
  String get studyGettingReady => 'Préparation des fiches…';

  @override
  String get studyGettingReadyNote =>
      'Cela n’arrive qu’une fois et ne prend qu’un instant.';

  @override
  String get agoJustNow => 'à l’instant';

  @override
  String agoSeconds(int n) {
    return 'il y a $n s';
  }

  @override
  String agoMinutes(int n) {
    return 'il y a $n min';
  }

  @override
  String agoHours(int n) {
    return 'il y a $n h';
  }

  @override
  String sizeBytes(String n) {
    return '$n o';
  }

  @override
  String sizeKB(String n) {
    return '$n Ko';
  }

  @override
  String sizeMB(String n) {
    return '$n Mo';
  }

  @override
  String sizeGB(String n) {
    return '$n Go';
  }

  @override
  String barBadgeOverflow(int count) {
    return '$count+';
  }

  @override
  String syncMovedToast(String path) {
    return 'Carnet déplacé vers $path. Ouvrez-le depuis cet emplacement sur vos autres appareils.';
  }

  @override
  String get syncMovedTitle => 'Encore une étape';

  @override
  String syncMovedBody(String folder) {
    return 'Votre carnet est maintenant dans $folder.';
  }

  @override
  String get syncOpenFolder => 'Ouvrir le dossier';

  @override
  String syncCouldNotOpen(String path) {
    return 'Impossible d’ouvrir $path.';
  }

  @override
  String get syncPickerConfirm => 'Synchroniser ici';

  @override
  String get syncPhonePickerFailed =>
      'Impossible d’ouvrir le sélecteur de dossiers.';

  @override
  String get syncStarting => 'Démarrage…';

  @override
  String get syncDriveDone => 'Ajouté à Google Drive.';

  @override
  String get syncDriveKeepTitle => 'Garder dans Google Drive';

  @override
  String get syncDriveKeepBody =>
      'Choisissez un dossier dans Google Drive et touchez « Utiliser ce dossier ». Vous pourrez ensuite ouvrir le carnet sur vos autres appareils. Aucune connexion à un compte n’est nécessaire.';

  @override
  String get syncWorking => 'En cours…';

  @override
  String get syncNotOnDriveYet => 'Pas encore sur Drive';

  @override
  String get syncInGoogleDrive => 'Dans Google Drive';

  @override
  String get syncDriveFailedBody =>
      'Vos modifications sont en sécurité sur cet appareil. Elles seront envoyées dès que Drive sera joignable.';

  @override
  String get syncCheckingDrive => 'Vérification de Drive…';

  @override
  String syncDriveAllIn(String when) {
    return 'À jour. Vérifié $when.';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils l’ont modifié ce dernier mois.',
      one: '1 appareil l’a modifié ce dernier mois.',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusBackedUp => 'Sauvegardé';

  @override
  String syncTipSyncedWith(String where) {
    return 'Synchronisé avec $where';
  }

  @override
  String syncTipSyncedDelayed(String where) {
    return 'Synchronisé avec $where une minute après la fin de la saisie';
  }

  @override
  String syncDevicesEditedTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils l’ont modifié ce dernier mois',
      one: '1 appareil l’a modifié ce dernier mois',
    );
    return '$_temp0';
  }

  @override
  String get syncTipOpenElsewhere =>
      'Ouvrez-le sur un autre appareil pour synchroniser';

  @override
  String get syncTipBackedUp => 'Sauvegardé, mais non synchronisé';

  @override
  String get syncTipLocal =>
      'Sur cet appareil seulement. Placez-le dans un dossier cloud pour l’utiliser sur vos autres appareils.';

  @override
  String syncTipAlsoCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aussi copié à $count endroits',
      one: 'Aussi copié à 1 endroit',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      'Pour l’ouvrir sur un autre appareil, utilisez-y Ouvrir depuis un dossier.';

  @override
  String get syncCheckDriveNow => 'Vérifier maintenant';

  @override
  String get driveOpenFirst => 'Ouvrez d’abord ce carnet.';

  @override
  String get driveAlready => 'Ce carnet est déjà dans Google Drive.';

  @override
  String get driveSaving => 'Enregistrement des modifications…';

  @override
  String get driveChecking => 'Vérification du dossier…';

  @override
  String get driveCreating => 'Création du dossier…';

  @override
  String get driveSendingNotes => 'Envoi des notes…';

  @override
  String driveSendingPicture(int done, int total) {
    return 'Envoi de l’image $done sur $total…';
  }

  @override
  String get driveFolderIsNotebook =>
      'Ce dossier est un carnet. Choisissez le dossier qui le contient, ou un autre.';

  @override
  String get driveTooMany =>
      'Ce dossier contient trop de carnets portant ce nom. Choisissez-en un autre.';

  @override
  String get driveAddFailed =>
      'Impossible d’ajouter le carnet à ce dossier. Vérifiez que vous êtes en ligne et que l’accès est autorisé, puis réessayez.';

  @override
  String get syncBackUpHere => 'Sauvegarder ici';

  @override
  String get syncMirrorHere => 'Dupliquer ici';

  @override
  String get syncNoCloudFolders =>
      'Aucun dossier cloud trouvé. Installez une application cloud, comme Google Drive ou OneDrive, ou choisissez Autre dossier.';

  @override
  String get syncGitTitle => 'Synchroniser avec git';

  @override
  String get syncAutoPull => 'Recevoir les modifications automatiquement';

  @override
  String get syncAutoPullHint =>
      'Récupère les modifications de vos autres appareils';

  @override
  String get syncNoChanges => 'Aucune modification pour l’instant.';

  @override
  String syncLastChangeSeen(String when) {
    return 'Dernière modification $when.';
  }

  @override
  String get syncNotWatching => 'Les modifications ne sont pas surveillées.';

  @override
  String get syncWatchingAfterSave =>
      'La surveillance commence après le premier enregistrement.';

  @override
  String get syncWatchFailed =>
      'Impossible de surveiller les modifications du dossier.';

  @override
  String syncWorkingFileTitle(String folder) {
    return 'Le fichier de travail est dans $folder';
  }

  @override
  String get syncWorkingFileBody =>
      'Synchroniser ce fichier peut endommager le carnet. Le déplacer sur cet appareil est sans risque, et vos notes continuent d’être synchronisées.';

  @override
  String get syncMoveWorkingFileOut => 'Déplacer le fichier de travail';

  @override
  String get syncWorkingFileDetails =>
      'Le conteneur est une base SQLite en mode WAL. Ses fichiers annexes -wal et -shm sont répliqués indépendamment du fichier principal ; un client qui les copie de façon désynchronisée peut donc produire une base déchirée qui passe quand même PRAGMA integrity_check (ADR-0006 §2). Le déplacement copie le fichier dans votre espace de travail, fait d’abord un checkpoint du WAL, compare le SHA-256 des deux copies, et seulement ensuite supprime l’original et ses annexes. Le dossier .onotebook n’est pas touché.';

  @override
  String get syncWorkingFileMoved =>
      'Fichier de travail déplacé sur cet appareil.';

  @override
  String syncInYourFolder(String folder) {
    return 'Dans $folder';
  }

  @override
  String get syncNoOtherDevice =>
      'Pour l’utiliser sur un autre appareil, ouvrez-le sur celui-ci depuis le même dossier.';

  @override
  String get syncMoveElsewhere => 'Déplacer ailleurs';

  @override
  String get syncBackup => 'Sauvegarde';

  @override
  String get syncMirror => 'Miroir';

  @override
  String syncMirrorUnreachable(String reason) {
    return 'La dernière copie a échoué. $reason';
  }

  @override
  String get syncRemoveCopy => 'Ne plus copier ici';

  @override
  String get syncAddMirror => 'Ajouter un miroir';

  @override
  String get syncAddBackup => 'Ajouter une sauvegarde';

  @override
  String syncCopiedTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copié à $count endroits.',
      one: 'Copié à 1 endroit.',
    );
    return '$_temp0';
  }

  @override
  String syncCopiesUnreachable(int bad, int total) {
    return 'Impossible de copier vers $bad des $total emplacements. Voir la liste ci-dessus.';
  }

  @override
  String get syncRunNow => 'Copier maintenant';

  @override
  String get syncUse => 'Utiliser';

  @override
  String get syncMeasuring => 'Mesure…';

  @override
  String get syncCouldNotTidy => 'Impossible de libérer de l’espace.';

  @override
  String get syncStorageUndo => 'Annuler la mise à jour du stockage';

  @override
  String get syncStorageUpdate => 'Mettre à jour le stockage';

  @override
  String get syncStorageUpdated => 'Stockage mis à jour.';

  @override
  String get syncStorageReverted => 'Mise à jour du stockage annulée.';

  @override
  String get syncUpdateTitle => 'Mettre à jour le stockage ?';

  @override
  String get syncUpdateBody =>
      'Le fichier de travail est déplacé vers un emplacement caché sur cet appareil. Si le dossier du carnet ne contient pas tout, rien ne change.\n\nVos pages, fichiers, corbeille, synchronisation, sauvegardes et versions précédentes restent tels quels.\n\nLes anciennes copies de chaque page toutes les dix minutes sont supprimées définitivement. Le reste peut être annulé ici.';

  @override
  String get syncUpdateIt => 'Mettre à jour';

  @override
  String get syncUndoTitle => 'Annuler la mise à jour du stockage ?';

  @override
  String get syncUndoBody =>
      'Le fichier de travail retourne là où les anciennes versions d’Openote le cherchent. Vos notes ne changent pas.\n\nLes copies de page supprimées ne peuvent pas revenir.';

  @override
  String get syncPutBack => 'Annuler la mise à jour';

  @override
  String get syncNotCreatedYet => 'Pas encore créé';

  @override
  String get syncThisComputer => 'cet appareil';

  @override
  String get syncLookingThroughNotes => 'Vérification des vidéos…';

  @override
  String get syncVideosAllUsed => 'Aucune vidéo inutilisée.';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vidéos inutilisées',
      one: '1 vidéo inutilisée',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      'Les vidéos encore utilisées quelque part sont conservées, comme celles ajoutées le mois dernier. Impossible d’annuler.';

  @override
  String syncFreed(String size) {
    return '$size libérés.';
  }

  @override
  String get syncDeleteVideos => 'Supprimer les vidéos';

  @override
  String get syncLooking => 'Vérification des fichiers…';

  @override
  String get syncNoLeftovers => 'Aucun fichier inutilisé.';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers inutilisés',
      one: '1 fichier inutilisé',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => 'dossier cloud';

  @override
  String get syncLeftoversCaveat =>
      'Les fichiers d’un dossier cloud sont conservés, car un autre appareil peut les utiliser.';

  @override
  String get syncDeleteLeftovers => 'Supprimer les fichiers';

  @override
  String get syncGitPublicKey =>
      'C’est une clé publique. Choisissez le fichier sans « .pub » à la fin.';

  @override
  String get syncGitMissing =>
      'Installez git depuis git-scm.com pour l’utiliser.';

  @override
  String get syncGitIntro =>
      'Envoie vos notes vers un dépôt git au fil de votre travail.';

  @override
  String get syncGitSwitch => 'Synchroniser avec git';

  @override
  String get syncGitOrExisting => 'ou utilisez le vôtre';

  @override
  String get syncGitRemoteLabel => 'Adresse distante';

  @override
  String get syncGitRemoteHelper =>
      'Laissez vide pour garder l’historique sur cet appareil seulement';

  @override
  String get syncGitUsualKey => 'Clé habituelle';

  @override
  String get syncGitOtherKey => 'Choisir une clé';

  @override
  String get syncGitChange => 'Modifier';

  @override
  String get syncGitUsualKeyBack => 'Utiliser la clé habituelle';

  @override
  String get syncGitKeyNote =>
      'Nécessaire seulement si ce serveur utilise une autre clé.';

  @override
  String get syncGitSyncing => 'Synchronisation…';

  @override
  String get syncGitSyncNow => 'Synchroniser maintenant';

  @override
  String syncGitSignedIn(String login) {
    return 'Connecté en tant que $login. Le jeton reste dans le trousseau de cet appareil et n’est envoyé qu’à GitHub.';
  }

  @override
  String get syncGitNoPassword =>
      'Openote utilise la connexion git déjà présente sur cet appareil.';

  @override
  String get syncGhTitle => 'Mettre ce carnet sur GitHub';

  @override
  String get syncGhIntro =>
      'Openote peut créer le dépôt pour vous. Créez d’abord un jeton sur GitHub.';

  @override
  String syncGhNoBrowser(String url) {
    return 'Impossible d’ouvrir le navigateur. Allez sur $url pour créer un jeton.';
  }

  @override
  String get syncGhConnect => 'Connecter GitHub';

  @override
  String get syncGhPasteSteps =>
      'En bas de la page, appuyez sur « Generate token », puis collez le jeton ici. Seul l’accès « repo » est demandé.';

  @override
  String get syncGhPasteLabel => 'Jeton';

  @override
  String get syncGhChecking => 'Vérification…';

  @override
  String get syncGhConnectButton => 'Connecter';

  @override
  String get syncGhRepoName => 'Nom du dépôt';

  @override
  String get syncGhPrivate => 'Privé';

  @override
  String get syncGhPrivateYes => 'Vous seul pouvez le voir';

  @override
  String get syncGhPublicWarn =>
      'N’importe qui sur internet peut lire ces notes.';

  @override
  String get syncGhCreate => 'Créer le dépôt';

  @override
  String get syncGhSignOut => 'Se déconnecter';

  @override
  String get gitPasteToken => 'Collez votre jeton GitHub.';

  @override
  String get gitTokenRejected =>
      'GitHub n’a pas accepté ce jeton. Vérifiez qu’il est complet et n’a pas expiré.';

  @override
  String get gitTokenNotSaved =>
      'Impossible d’enregistrer le jeton dans le trousseau de cet appareil, vous n’êtes donc pas connecté.';

  @override
  String get gitTokenNotSavedLinux =>
      'Installer « libsecret-tools » règle généralement le problème.';

  @override
  String get gitTokenNoCreate =>
      'Ce jeton ne peut pas créer de dépôts. Il lui faut l’accès « repo ».';

  @override
  String get gitConnectFirst => 'Connectez d’abord GitHub.';

  @override
  String get gitOpenFirst => 'Ouvrez d’abord un carnet.';

  @override
  String get gitCreating => 'Création du dépôt…';

  @override
  String gitSending(String name) {
    return 'Envoi vers $name…';
  }

  @override
  String gitSent(String name) {
    return 'Envoyé vers $name.';
  }

  @override
  String gitCreatedNotSent(String name, String reason) {
    return '$name a été créé, mais vos notes n’ont pas pu être envoyées. Appuyez sur Synchroniser maintenant. $reason';
  }

  @override
  String gitCreateFailed(String reason) {
    return 'Impossible de créer le dépôt. $reason';
  }

  @override
  String get gitNameTaken => 'Ce nom est déjà utilisé. Choisissez-en un autre.';

  @override
  String gitUnreachable(String reason) {
    return 'Impossible de joindre GitHub. $reason';
  }

  @override
  String get gitBadReply => 'Impossible de lire la réponse de GitHub.';

  @override
  String gitRefused(String reason) {
    return 'GitHub a refusé ces informations. $reason';
  }

  @override
  String gitHubError(int code, String reason) {
    return 'Erreur GitHub $code. $reason';
  }

  @override
  String gitSyncFailed(String reason) {
    return 'Impossible de synchroniser. $reason';
  }

  @override
  String get gitTokenExpired =>
      'GitHub a refusé le jeton de cet appareil. Reconnectez GitHub dans Carnets ▸ Avancé.';

  @override
  String get gitNeedsToken =>
      'Pour envoyer des modifications, connectez GitHub sur cet appareil dans Carnets ▸ Avancé.';

  @override
  String gitRepoDescription(String title) {
    return 'Carnet Openote : $title';
  }

  @override
  String get joinGitTitle => 'Ouvrir depuis git';

  @override
  String get joinGitBody =>
      'Collez l’adresse du dépôt d’un carnet Openote. Il reste ensuite synchronisé.';

  @override
  String get joinGitAddress => 'Adresse du dépôt';

  @override
  String joinGitSignedIn(String login) {
    return 'Connecté en tant que $login.';
  }

  @override
  String get joinGitNeedsAccount =>
      'Pour un dépôt privé, connectez d’abord GitHub dans Carnets ▸ Avancé.';

  @override
  String get joinGitDownloading => 'Téléchargement…';

  @override
  String get joinGitPasteAddress => 'Collez une adresse de dépôt.';

  @override
  String get joinGitNotNotebook => 'Ce dépôt n’est pas un carnet Openote.';

  @override
  String get joinGitNeedsSignIn =>
      'Ce dépôt demande une connexion. Connectez GitHub, puis réessayez.';

  @override
  String get joinGitNotFound =>
      'Dépôt introuvable. Vérifiez l’adresse et le compte connecté.';

  @override
  String get joinGitUnreachable =>
      'Impossible de joindre cette adresse. Vérifiez votre connexion.';

  @override
  String joinGitFetchFailed(String reason) {
    return 'Impossible de le télécharger. $reason';
  }

  @override
  String get syncNameSaveFailed => 'Impossible d’enregistrer ce nom.';

  @override
  String get deviceWindows => 'Appareil Windows';

  @override
  String get deviceLinux => 'Appareil Linux';

  @override
  String get deviceAndroid => 'Appareil Android';

  @override
  String get deviceApple => 'iPhone ou iPad';

  @override
  String get deviceOther => 'Autre appareil';

  @override
  String get syncNameLabel => 'Nom de l’appareil';

  @override
  String get syncNameNote =>
      'Les personnes qui partagent un carnet voient ce nom à côté de vos modifications.';

  @override
  String get cloudCaveatGoogleDrive =>
      'Clic droit sur le dossier du carnet ▸ « Accès hors connexion » ▸ « Disponible hors connexion », pour que vos notes s’ouvrent plus vite, même sans connexion.';

  @override
  String get cloudCaveatGoogleDriveMac =>
      'Clic droit sur le dossier du carnet ▸ « Disponible hors connexion », pour que vos notes s’ouvrent plus vite, même sans connexion.';

  @override
  String get cloudCaveatOneDrive =>
      'Clic droit sur le dossier du carnet ▸ « Toujours conserver sur cet appareil », pour que vos notes s’ouvrent plus vite, même sans connexion.';

  @override
  String get cloudCaveatOneDriveMac =>
      'Clic droit sur le dossier du carnet ▸ « Toujours conserver sur cet appareil », pour que vos notes s’ouvrent plus vite, même sans connexion.';

  @override
  String get cloudCaveatICloud =>
      'Contrôle-clic sur le dossier du carnet ▸ « Conserver le téléchargement », pour que vos notes s’ouvrent plus vite, même sans connexion.';

  @override
  String get cloudCaveatDropbox =>
      'Clic droit sur le dossier du carnet ▸ « Rendre accessible hors ligne », pour que vos notes s’ouvrent plus vite, même sans connexion.';

  @override
  String cloudCaveatOther(String service) {
    return 'Dans $service, gardez le dossier du carnet disponible hors ligne, pour que vos notes s’ouvrent plus vite, même sans connexion.';
  }

  @override
  String get nbdDifferentFolder => 'Autre dossier';

  @override
  String get nbdMoveFolder => 'Déplacer vers un dossier';

  @override
  String get nbdBackups => 'Sauvegardes';

  @override
  String get nbdAdvanced => 'Avancé';

  @override
  String get nbdGitOpenFirst => 'Ouvrez ce carnet pour configurer git.';

  @override
  String get nbdOnlyHereHint =>
      'Placez-le dans un dossier cloud pour l’utiliser sur vos autres appareils.';

  @override
  String nbdDuplicateFailed(String reason) {
    return 'Impossible de dupliquer le carnet. $reason';
  }

  @override
  String get nbdYourCloud => 'votre cloud';

  @override
  String nbdRemoveBody(String service) {
    return 'Il reste dans $service et sur vos autres appareils. Rouvrez-le depuis « Trouvé dans votre cloud ».';
  }

  @override
  String get nbRemoveElsewhereBody => 'Il reste sur vos autres appareils.';

  @override
  String get nbdOnlyNotebook =>
      'C’est votre seul carnet. Ajoutez-en d’abord un autre.';

  @override
  String get nbdRefuseUnsaved =>
      'Impossible d’enregistrer vos dernières modifications, le carnet n’a donc pas été retiré.';

  @override
  String nbdRefuseUnsent(String service) {
    return 'Vos dernières modifications ne sont pas encore dans $service, le carnet n’a donc pas été retiré. Réessayez une fois en ligne.';
  }

  @override
  String get nbdRefuseNotCloud =>
      'Le carnet n’a pas été retiré. Il n’est pas dans un dossier cloud, vous ne pourriez donc pas le rouvrir.';

  @override
  String nbdBinTitle(String title) {
    return 'Mettre « $title » à la corbeille ?';
  }

  @override
  String nbdBinBody(int days) {
    return 'Vous pouvez le restaurer pendant $days jours.';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return 'Il va dans la corbeille de cet appareil pour $days jours. Il reste dans $service et sur vos autres appareils, sauf si vous le supprimez partout.';
  }

  @override
  String get nbdHide => 'Masquer de la barre latérale';

  @override
  String get nbdShow => 'Afficher dans la barre latérale';

  @override
  String nbdColour(String name) {
    return 'Couleur : $name';
  }

  @override
  String get colourCoral => 'Corail';

  @override
  String get colourBrass => 'Laiton';

  @override
  String get colourLime => 'Citron vert';

  @override
  String get colourFern => 'Fougère';

  @override
  String get colourSky => 'Ciel';

  @override
  String get colourInk => 'Encre';

  @override
  String get colourOrchid => 'Orchidée';

  @override
  String get colourRose => 'Rose';

  @override
  String get nbmOnThisComputer => 'Sur cet appareil';

  @override
  String get nbmFound => 'Trouvé dans votre cloud';

  @override
  String get nbmWhereLooks => 'Où Openote cherche';

  @override
  String get nbmLooksIntro =>
      'Openote ne cherche que dans les dossiers cochés. En décocher un n’y change rien.';

  @override
  String get nbmAddFolder => 'Ajouter un dossier';

  @override
  String get nbmThisComputerOnly => 'Cet appareil seulement';

  @override
  String get nbmCheck => 'Vérifier les carnets';

  @override
  String get nbmImport => 'Importer';

  @override
  String get nbmAdd => 'Ajouter un carnet';

  @override
  String get nbmNewEmpty => 'Nouveau carnet';

  @override
  String get nbmKeepLargest => 'Le plus gros';

  @override
  String get nbmOpenNow => 'Ouvert';

  @override
  String get settingsNotebooks => 'Carnets et synchronisation';

  @override
  String get settingsNotebooksHint =>
      'Où se trouve chaque carnet et comment il se synchronise.';

  @override
  String get navNotebooksHeader => 'Carnets';

  @override
  String navFoldNotebook(String name) {
    return 'Réduire $name';
  }

  @override
  String navUnfoldNotebook(String name) {
    return 'Développer $name';
  }

  @override
  String get navNotebookSynced => 'Synchronisé';

  @override
  String get navNotebookMenu => 'Menu du carnet';

  @override
  String get navNotebooksPlace => 'Gérer';

  @override
  String get navRevealHidden => 'Afficher les carnets masqués';

  @override
  String get navTuckHidden => 'Les masquer à nouveau';

  @override
  String get navHidePages => 'Masquer la barre latérale';

  @override
  String get navShowPages => 'Afficher les pages';

  @override
  String get nbmDragToReorder => 'Faites glisser pour réordonner';

  @override
  String get nbdSpaceTitle => 'Fichiers et espace';

  @override
  String nbdSpaceTotal(String size) {
    return '$size au total';
  }

  @override
  String get nbdPartVideos => 'Vidéos';

  @override
  String get nbdPartChanges => 'Modifications';

  @override
  String get nbdPartPages => 'Pages';

  @override
  String get nbdSpaceKeep =>
      'Ne supprimez pas ces fichiers vous-même. Cela peut endommager le carnet et vous faire perdre des notes.';

  @override
  String nbdHalfSynced(String folder) {
    return 'Seule une partie de ce carnet est dans $folder, il n’est donc pas synchronisé. Déplacez-le dans un autre dossier.';
  }

  @override
  String get nbdTidyUp => 'Faire le ménage';

  @override
  String get nbdServerHeading => 'Votre propre serveur';

  @override
  String get nbdOwnServer =>
      'Pointez Syncthing, Nextcloud ou rsync vers le dossier du carnet. Tout ce qui copie des fichiers convient.';

  @override
  String get nbdLocations => 'Emplacements';

  @override
  String get nbdLocFile => 'Fichier de travail';

  @override
  String get nbdLocFolder => 'Dossier du carnet';

  @override
  String get nbdStorageHeading => 'Stockage';

  @override
  String get expTitle => 'Exporter';

  @override
  String get expScopePage => 'Page';

  @override
  String get expScopeSection => 'Section';

  @override
  String get expScopeGroup => 'Groupe';

  @override
  String get expScopeNotebook => 'Carnet';

  @override
  String expWholePageGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cette page et ses $count sous-pages',
      one: 'Cette page et sa sous-page',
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
      zero: 'Aucune page',
    );
    return '$_temp0';
  }

  @override
  String get expNow => 'Une copie telle qu’elle est maintenant.';

  @override
  String get expPdf => 'PDF';

  @override
  String get expPdfLine => 'Un seul document, pages dans l’ordre.';

  @override
  String get expMd => 'Markdown';

  @override
  String get expMdLine =>
      'Des fichiers simples dans un zip. Sans écriture manuscrite ni dessins.';

  @override
  String get expOpenote => 'Fichier Openote';

  @override
  String get expOpenoteLine =>
      'S’ouvre comme un nouveau carnet dans Openote. Rien n’est laissé de côté.';

  @override
  String get expMore => 'Plus de formats pour une page';

  @override
  String get expSave => 'Enregistrer sous';

  @override
  String get expNothing => 'Rien à exporter.';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages verrouillées sont exclues.',
      one: '1 page verrouillée est exclue.',
    );
    return '$_temp0';
  }

  @override
  String get expMissing =>
      'Certains fichiers ne sont pas encore arrivés du cloud : la copie ne les contient donc pas.';

  @override
  String expWorking(int done, int total) {
    return 'Export de la page $done sur $total…';
  }

  @override
  String get navMenuExport => 'Exporter';

  @override
  String get nbmOpenCopy => 'Ouvrir un fichier Openote';

  @override
  String copyArrived(String title) {
    return '« $title » a été ouvert comme nouveau carnet.';
  }

  @override
  String get copyUnreadable =>
      'Ce n’est pas un fichier Openote, ou il est endommagé. Rien n’a été ajouté.';

  @override
  String get copyNewer =>
      'Ce fichier a été créé par une version plus récente d’Openote. Mettez Openote à jour pour l’ouvrir.';

  @override
  String get copyEmpty => 'Ce fichier n’a pas de pages. Rien n’a été ajouté.';

  @override
  String get nbdFreeUp => 'Libérer de l’espace';

  @override
  String get nbdFreeingUp => 'Libération de l’espace…';

  @override
  String get nbdFreeUpTitle => 'Libérer de l’espace ?';

  @override
  String get nbdFreeUpBody =>
      'Cela réduit la taille du fichier de travail. Rien ne change sur vos pages.\n\nOpenote vérifie d’abord que chaque image est en sécurité dans le dossier du carnet.\n\nIl liste ensuite les vidéos et fichiers inutilisés pour que vous choisissiez.';

  @override
  String get nbdFreeUpNothing => 'Rien à libérer.';

  @override
  String dropMoveToNotebook(String notebook) {
    return 'Déplacer vers « $notebook »';
  }

  @override
  String navMoveDone(String name, String notebook) {
    return '« $name » a été déplacé vers « $notebook ». Une copie se trouve dans la corbeille de l’ancien carnet.';
  }

  @override
  String navMoveUnreadable(String name) {
    return 'Impossible de déplacer « $name », car certains de ses fichiers sont illisibles. Rien n’a changé.';
  }

  @override
  String get navMoveReadOnly =>
      'Déplacement impossible. L’un de ces carnets vient d’un Openote plus récent. Mettez Openote à jour, puis réessayez.';

  @override
  String navMoveAlreadyThere(String name) {
    return 'Impossible de déplacer « $name ». Ce carnet en a déjà une copie.';
  }

  @override
  String navMoveFailed(String name) {
    return 'Impossible de déplacer « $name ». Rien n’a bougé.';
  }

  @override
  String dropMoveToEndOfNotebook(String notebook) {
    return 'Déplacer à la fin de « $notebook »';
  }

  @override
  String expSizeAbout(String size) {
    return 'Environ $size une fois enregistré';
  }

  @override
  String get expMdFolder =>
      'Enregistrer sous forme de dossier de fichiers plutôt que de zip';

  @override
  String get nbdPartVideosTip => 'Vidéos et enregistrements';

  @override
  String get nbdPartChangesTip =>
      'Chaque modification, conservée pour l’historique et la synchronisation';

  @override
  String get nbdPartPagesTip => 'Vos pages, prêtes à ouvrir';

  @override
  String get syncAddMirrorTip => 'Une copie à jour ailleurs';

  @override
  String get syncAddBackupTip =>
      'Copies datées, plus rapprochées pour les récentes';

  @override
  String backupEveryMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Toutes les $count minutes',
      one: 'Toutes les minutes',
    );
    return '$_temp0';
  }

  @override
  String backupEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Toutes les $count heures',
      one: 'Toutes les heures',
    );
    return '$_temp0';
  }

  @override
  String backupEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tous les $count jours',
      one: 'Tous les jours',
    );
    return '$_temp0';
  }

  @override
  String backupEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Toutes les $count semaines',
      one: 'Toutes les semaines',
    );
    return '$_temp0';
  }

  @override
  String backupKeepCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Garder $count copies',
      one: 'Garder 1 copie',
    );
    return '$_temp0';
  }

  @override
  String binBackupsGoToo(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ses $count sauvegardes dans $folder sont aussi supprimées.',
      one: 'Sa sauvegarde dans $folder est aussi supprimée.',
    );
    return '$_temp0';
  }

  @override
  String get binBackupsStay =>
      'Ses sauvegardes sur cet appareil restent aussi.';

  @override
  String get binEmptyBackupsToo =>
      'Les sauvegardes des carnets qu’elle contient sont aussi supprimées.';

  @override
  String get versionsTitle => 'Versions précédentes';

  @override
  String versionsOf(String name) {
    return '« $name »';
  }

  @override
  String get versionsNow => 'Maintenant';

  @override
  String get versionsNowBody =>
      'Voici l’état actuel. Choisissez un moment antérieur pour comparer.';

  @override
  String get versionsYesterday => 'Hier';

  @override
  String versionsWhen(String day, String time) {
    return '$day, $time';
  }

  @override
  String versionsTimeRange(String start, String end) {
    return 'de $start à $end';
  }

  @override
  String get versionsPageMade => 'Page créée';

  @override
  String get versionsSectionMade => 'Section créée';

  @override
  String get versionsGroupMade => 'Groupe créé';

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
  String get versionsReading => 'Lecture de l’historique…';

  @override
  String get versionsNoneTitle => 'Pas encore de versions précédentes';

  @override
  String get versionsNoneBody =>
      'Elles apparaissent ici après une modification.';

  @override
  String versionsLockedTitle(String name) {
    return '« $name » est verrouillé';
  }

  @override
  String get versionsLockedBody =>
      'Déverrouillez-le pour voir les versions précédentes.';

  @override
  String get versionsCantTitle =>
      'Impossible de reconstituer ceci à partir de l’historique';

  @override
  String get versionsCantBody =>
      'Rien n’a été modifié. Ces sauvegardes contiennent le carnet, et chacune s’ouvre comme un nouveau carnet.';

  @override
  String get versionsCantNoBackups =>
      'Rien n’a été modifié. Ajoutez une sauvegarde dans Fichiers et espace pour garder des copies.';

  @override
  String get versionsSame => 'Rien n’est différent de maintenant.';

  @override
  String versionsBoxesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zones sont différentes maintenant.',
      one: '1 zone est différente maintenant.',
    );
    return '$_temp0';
  }

  @override
  String versionsPagesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages sont différentes maintenant.',
      one: '1 page est différente maintenant.',
    );
    return '$_temp0';
  }

  @override
  String versionsSectionsDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sections sont différentes maintenant.',
      one: '1 section est différente maintenant.',
    );
    return '$_temp0';
  }

  @override
  String versionsBoxesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zones ont été ajoutées depuis.',
      one: '1 zone a été ajoutée depuis.',
    );
    return '$_temp0';
  }

  @override
  String get versionsShowChanges => 'Afficher les modifications';

  @override
  String get versionsChanged => 'Modifié depuis';

  @override
  String get versionsRemoved => 'Retiré depuis';

  @override
  String get versionsAdded => 'Ajouté depuis';

  @override
  String get versionsMoved => 'Déplacé depuis';

  @override
  String get versionsRestored => 'Restauré';

  @override
  String versionsNowIn(String name) {
    return 'Maintenant dans « $name »';
  }

  @override
  String get versionsInBin => 'Dans la corbeille';

  @override
  String versionsAndSubpages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Et $count sous-pages',
      one: 'Et 1 sous-page',
    );
    return '$_temp0';
  }

  @override
  String versionsInsideDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages sont différentes',
      one: '1 page est différente',
    );
    return '$_temp0';
  }

  @override
  String get versionsShow => 'Afficher tel quel à l’époque';

  @override
  String get versionsRestoreCopy => 'Restaurer en copie';

  @override
  String get versionsRestoreAll => 'Tout restaurer';

  @override
  String versionsConfirmTitle(String name, String when) {
    return 'Restaurer « $name » à $when ?';
  }

  @override
  String versionsConfirmBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages reviennent à leur état d’alors.',
      one: '1 page revient à son état d’alors.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmReturns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages ou sections reviennent.',
      one: '1 page ou section revient.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmToBin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages ou sections vont dans la corbeille.',
      one: '1 page ou section va dans la corbeille.',
    );
    return '$_temp0';
  }

  @override
  String get versionsConfirmUndo => 'Vous pouvez l’annuler.';

  @override
  String versionsRestoredNotice(String name, String when) {
    return '« $name » restauré à $when.';
  }

  @override
  String versionsCopyName(String name, String date) {
    return '$name ($date)';
  }

  @override
  String versionsCopiedNotice(String name, String date) {
    return '« $name » copié tel qu’il était le $date.';
  }

  @override
  String get backupNoNotebook =>
      'Impossible d’ouvrir cette sauvegarde, car elle ne contient pas de fichier de carnet. Rien n’a été modifié. Essayez-en une plus récente.';

  @override
  String get backupsHeading => 'Sauvegardes';

  @override
  String backupCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies datées',
      one: '1 copie datée',
    );
    return '$_temp0';
  }

  @override
  String get versionsUndoChangedSince =>
      'Impossible d’annuler, car cela a changé depuis. Rien n’a été modifié. Restaurez-le plutôt depuis Versions précédentes.';

  @override
  String get versionsUndoFailed =>
      'Impossible d’annuler. Rien n’a été modifié. Restaurez-le plutôt depuis Versions précédentes.';

  @override
  String get versionsChangedSinceOpen =>
      'Cela a changé depuis l’ouverture. La comparaison est à jour.';

  @override
  String get backupOnThisDevice => 'Sur cet appareil';

  @override
  String get versionsRestoreBox => 'Restaurer la zone';

  @override
  String get saveProblemListLocked =>
      'Un Openote plus récent a utilisé votre liste de carnets en dernier. Les carnets que vous ajoutez, renommez ou supprimez maintenant seront oubliés au prochain démarrage.\n\nMettez Openote à jour pour corriger cela.';

  @override
  String get listRepaired =>
      'Votre liste de carnets a été réparée automatiquement.';

  @override
  String get storageNeedsUpdate =>
      'Mettez d’abord Openote à jour. Rien n’a changé.';

  @override
  String get storageNoFolder =>
      'Impossible d’ouvrir le dossier du carnet. Rien n’a changé.';

  @override
  String storagePicturesNotSafe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count images ou dessins ne sont pas encore en sécurité dans le dossier du carnet. Laissez le carnet ouvert une minute, puis réessayez.',
      one:
          '1 image ou dessin n’est pas encore en sécurité dans le dossier du carnet. Laissez le carnet ouvert une minute, puis réessayez.',
    );
    return '$_temp0';
  }

  @override
  String get storageReopen => 'Fermez le carnet, rouvrez-le, puis réessayez.';

  @override
  String get storageNotOpen => 'Ouvrez d’abord le carnet.';

  @override
  String get storageBusy =>
      'Openote est occupé avec un carnet. Réessayez quand il aura terminé.';

  @override
  String get storageNoSpaceCheck =>
      'Impossible de vérifier l’espace libre : rien n’a donc changé.';

  @override
  String storageNeedsSpace(String needed, String free) {
    return 'Il faut $needed d’espace libre, et le disque a $free. Rien n’a changé.';
  }

  @override
  String get storageInUse =>
      'Autre chose utilise ce carnet. Fermez-le, puis réessayez.';

  @override
  String get storageFreeUpFailed =>
      'Impossible de terminer la libération d’espace. Vos images et dessins sont en sécurité.';

  @override
  String get storageAlreadyUpdated => 'Déjà mis à jour.';

  @override
  String get storageAlreadyUndone => 'Déjà annulé.';

  @override
  String get storageHistoryUnreadable =>
      'Impossible de lire l’historique du carnet. Rien n’a changé.';

  @override
  String get storageNoHistory =>
      'Il n’y a pas encore d’historique. Modifiez quelque chose, puis réessayez.';

  @override
  String storageHistoryMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Il manque $count pages ou sections dans l’historique : rien n’a donc changé.',
      one:
          'Il manque 1 page ou section dans l’historique : rien n’a donc changé.',
    );
    return '$_temp0';
  }

  @override
  String get storageUpdateFailed =>
      'Impossible de mettre à jour le stockage. Vos notes n’ont pas changé.';

  @override
  String get storageUndoFailed =>
      'Impossible d’annuler la mise à jour. Vos notes n’ont pas changé.';

  @override
  String get storagePartUnreadable =>
      'Impossible de lire une partie de ce carnet : rien n’a donc été retiré. Réessayez dans un instant.';

  @override
  String get storageStillSaving =>
      'Enregistrement en cours. Réessayez dans un instant.';

  @override
  String get storageChangesArriving =>
      'Des modifications arrivent encore. Réessayez dans un instant.';

  @override
  String get storageDeletionsUnreadable =>
      'Impossible de vérifier les suppressions récentes : aucune vidéo n’a donc été retirée.';

  @override
  String get storageShrinkFailed =>
      'Impossible de réduire l’écriture manuscrite.';

  @override
  String get storageUpdatingTables => 'Mise à jour des tableaux…';

  @override
  String get storageShrinkingHandwriting =>
      'Réduction de l’écriture manuscrite…';

  @override
  String get storageHandwritingShrunk => 'Écriture manuscrite réduite.';

  @override
  String get barHeading2 => 'Titre 2';

  @override
  String get barHeading3 => 'Titre 3';

  @override
  String get eraserArea => 'Zone';

  @override
  String get eraserStroke => 'Trait';

  @override
  String get inkShapeFreehand => 'Main levée';

  @override
  String get inkShapeLine => 'Ligne (maintenez Maj pour la garder droite)';

  @override
  String get inkShapeArrow => 'Flèche (maintenez Maj pour la garder droite)';

  @override
  String get inkShapeRectangle => 'Rectangle (maintenez Maj pour un carré)';

  @override
  String get inkShapeEllipse => 'Ellipse (maintenez Maj pour un cercle)';

  @override
  String get inkShapeTriangle => 'Triangle';

  @override
  String get colourAutomatic => 'Automatique';

  @override
  String get colourAutomaticTip =>
      'Foncé sur les pages claires, clair sur les pages sombres';

  @override
  String get colourMore => 'Plus de couleurs';

  @override
  String get colourSuggested => 'Suggestions';

  @override
  String get colourGrid => 'Couleurs';

  @override
  String get colourMine => 'Mes couleurs';

  @override
  String get colourMineAdd => 'Créer une couleur';

  @override
  String get colourKept => 'Enregistrée dans « Mes couleurs »';

  @override
  String get colourUse => 'Utiliser';

  @override
  String get colourRemove => 'Retirer';

  @override
  String get colourRemoveTip => 'Retirer de « Mes couleurs »';

  @override
  String get colourRemoved => 'Couleur retirée';

  @override
  String get colourNoHighlight => 'Aucun surlignage';

  @override
  String get colourNoBackground => 'Aucun fond';

  @override
  String get colourBrightness => 'Luminosité';

  @override
  String get colourWheel => 'Roue chromatique';

  @override
  String get colourBlue => 'Bleu';

  @override
  String get colourRed => 'Rouge';

  @override
  String get colourGreen => 'Vert';

  @override
  String get colourPurple => 'Violet';

  @override
  String get colourGold => 'Doré';

  @override
  String get colourYellow => 'Jaune';

  @override
  String get colourPink => 'Rose';

  @override
  String get touchDrawAutoTip =>
      'Les doigts ne dessinent plus dès que vous utilisez un stylet';

  @override
  String get colourHighlightTitle => 'Couleur de surlignage';

  @override
  String get fontSearch => 'Rechercher des polices';

  @override
  String get fontNoMatch => 'Aucune police correspondante.';

  @override
  String get fontDefault => 'Par défaut';

  @override
  String get fontSample => 'Portez ce vieux whisky au juge blond qui fume';

  @override
  String get objectRowSwitchToCanvas => 'Passer en toile';

  @override
  String get objectRowSwitchToPages => 'Passer en pages';

  @override
  String get barUpdateOpenote => 'Mettre à jour Openote';

  @override
  String get barMore => 'Plus';

  @override
  String get menuPin => 'Épingler';

  @override
  String get menuUnpin => 'Détacher';

  @override
  String get menuPinAllPdf => 'Épingler toutes les pages du PDF';

  @override
  String get menuUnpinAllPdf => 'Détacher toutes les pages du PDF';

  @override
  String menuPinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages épinglées.',
      one: '1 page épinglée.',
    );
    return '$_temp0';
  }

  @override
  String menuUnpinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages détachées.',
      one: '1 page détachée.',
    );
    return '$_temp0';
  }

  @override
  String get menuSavePicture => 'Enregistrer l’image sous';

  @override
  String get menuOpenPdf => 'Ouvrir le PDF';

  @override
  String get menuShowAsWindow => 'Afficher en fenêtre';

  @override
  String get menuChangeToLink => 'Changer en lien';

  @override
  String get menuBackgroundColour => 'Couleur de fond';

  @override
  String get menuRemoveBackground => 'Retirer le fond';

  @override
  String get menuCut => 'Couper';

  @override
  String get menuPaste => 'Coller';

  @override
  String get menuGroup => 'Grouper';

  @override
  String get menuUngroup => 'Dissocier';

  @override
  String get menuBringToFront => 'Mettre au premier plan';

  @override
  String get menuSendToBack => 'Mettre à l’arrière-plan';

  @override
  String get menuDelete => 'Supprimer';

  @override
  String get menuDeleteKey => 'Suppr';

  @override
  String get pageBackground => 'Fond de page';

  @override
  String get pictureNotHere =>
      'Cette image n’est pas encore arrivée. Réessayez après la synchronisation.';

  @override
  String get pdfNotHere =>
      'Ce PDF n’est pas encore arrivé. Réessayez après la synchronisation.';

  @override
  String savedTo(String path) {
    return 'Enregistré dans $path.';
  }

  @override
  String get dropToAdd => 'Déposez pour ajouter';

  @override
  String dropAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments ajoutés.',
      one: '1 élément ajouté.',
    );
    return '$_temp0';
  }

  @override
  String get dropNoFolders =>
      'Impossible d’ajouter des dossiers. Déposez plutôt des fichiers.';

  @override
  String get dropFailed => 'Impossible d’ajouter cet élément.';

  @override
  String linkCouldNotOpen(String address) {
    return 'Impossible d’ouvrir $address.';
  }

  @override
  String get windowTitle => 'Fenêtre';

  @override
  String get windowExplain =>
      'Une vue en direct d’une partie d’une autre page.';

  @override
  String get windowFindPage => 'Chercher une page';

  @override
  String get windowNoMatch => 'Aucune page correspondante.';

  @override
  String get windowChangePage => 'Changer de page';

  @override
  String windowDragOver(String title) {
    return 'Faites glisser sur « $title » pour choisir ce qui s’affiche.';
  }

  @override
  String windowThisPage(String title) {
    return '$title (cette page)';
  }

  @override
  String get windowWholePage => 'Page entière';

  @override
  String get windowDragArea => 'Faites glisser pour choisir une zone';

  @override
  String get windowAreaChosen => 'Zone choisie';

  @override
  String get windowInsert => 'Insérer la fenêtre';

  @override
  String get windowNewer => 'Mettez Openote à jour pour voir cette fenêtre.';

  @override
  String get windowPageDeleted => 'La page de cette fenêtre a été supprimée.';

  @override
  String get windowOwnPage =>
      'Une fenêtre ne peut pas afficher toute sa propre page.';

  @override
  String get windowNothingYet => 'Rien à afficher pour l’instant.';

  @override
  String get windowHasPasscode => 'Cette page a un mot de passe.';

  @override
  String windowOpen(String title) {
    return 'Ouvrir « $title »';
  }

  @override
  String get windowInBin => 'Cette page est dans la corbeille';

  @override
  String windowDeletedTitle(String title) {
    return '$title (supprimée)';
  }

  @override
  String get windowDeletedPage => 'Page supprimée';

  @override
  String get panelTags => 'Étiquettes';

  @override
  String get panelOutline => 'Plan';

  @override
  String get panelLinks => 'Liens';

  @override
  String panelClose(String panel) {
    return 'Fermer $panel';
  }

  @override
  String a11yCodeBox(String code) {
    return 'Zone de code. $code';
  }

  @override
  String a11yEquation(String equation) {
    return 'Équation. $equation';
  }

  @override
  String a11yFile(String name) {
    return 'Fichier : $name';
  }

  @override
  String a11yFlashcard(String question) {
    return 'Fiche : $question';
  }

  @override
  String a11yGraph(String equation) {
    return 'Graphique de $equation';
  }

  @override
  String a11yEvaluate(String equation) {
    return 'Évaluer $equation';
  }

  @override
  String get a11yUnknownBox => 'Zone inconnue';

  @override
  String get pageTitleHint => 'Titre de la page';

  @override
  String pageTitleA11y(String title) {
    return 'Titre de la page : $title';
  }

  @override
  String canvasDuplicate(String keys) {
    return 'Dupliquer ($keys)';
  }

  @override
  String get tableHeader => 'En-tête';

  @override
  String dateDayFullYear(
      String weekday, String day, String month, String year) {
    return '$weekday $day $month $year';
  }

  @override
  String get exportPageFailed =>
      'Cette page n’a pas pu être exportée. Ouvrez-la dans Openote et exportez-la seule.';

  @override
  String expPagesPictured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pages sont incluses comme images, car elles n’ont pas pu être dessinées normalement.',
      one:
          '1 page est incluse comme image, car elle n’a pas pu être dessinée normalement.',
    );
    return '$_temp0';
  }

  @override
  String expPagesNotExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pages n’ont pas pu être exportées. Ouvrez chacune et exportez-la seule.',
      one: '1 page n’a pas pu être exportée. Ouvrez-la et exportez-la seule.',
    );
    return '$_temp0';
  }

  @override
  String get planUntitledSection => 'Section sans titre';

  @override
  String get planRepeats =>
      'Se répète. Les dates suivantes ne sont pas affichées.';

  @override
  String get planOnline => 'en ligne';

  @override
  String get calNoAddress => 'Collez une adresse de calendrier.';

  @override
  String get calUnreadableFile => 'Impossible de lire ce fichier.';

  @override
  String get calNotAddress => 'Ce n’est pas une adresse web.';

  @override
  String calTooBig(String size) {
    return 'Ce calendrier est trop volumineux. La limite est de $size Mo.';
  }

  @override
  String get calNotCalendar => 'Cette adresse n’est pas un calendrier.';

  @override
  String get calNeedsPassword =>
      'Ce calendrier demande un mot de passe. Utilisez plutôt son adresse privée. Dans Google Agenda : Paramètres ▸ votre agenda ▸ « Adresse secrète au format iCal ».';

  @override
  String get calNotFound =>
      'Il n’y a rien à cette adresse. Vérifiez qu’elle n’a pas expiré.';

  @override
  String get calBusy =>
      'Le serveur du calendrier est occupé. Réessayez dans quelques minutes.';

  @override
  String get calServerProblem =>
      'Le serveur du calendrier a un problème. Réessayez plus tard.';

  @override
  String calStatus(String code) {
    return 'Impossible de charger le calendrier (erreur $code).';
  }

  @override
  String get calUnreachable =>
      'Impossible d’atteindre cette adresse. Vérifiez-la, ainsi que votre connexion.';

  @override
  String get calInsecure =>
      'Impossible de se connecter de façon sécurisée à ce serveur.';

  @override
  String get calTimeout => 'Le serveur a mis trop de temps à répondre.';

  @override
  String get calUnfinished =>
      'Le calendrier ne s’est pas téléchargé entièrement. Téléchargez le fichier .ics et collez son emplacement ici.';

  @override
  String get calUnknown => 'Impossible de charger le calendrier.';

  @override
  String get exportFolderExists => 'Ce dossier existe déjà.';

  @override
  String get importThisFolder => 'Importer ce dossier';

  @override
  String get exportColumn => 'Colonne';

  @override
  String get exportWindowLocked => 'Fenêtre sur une page verrouillée';

  @override
  String exportWindowOnto(String title) {
    return 'Fenêtre : $title';
  }

  @override
  String get exportMdNoDrawing =>
      'Markdown ne peut pas afficher le dessin de cette page. Exportez-la en PDF pour le voir.';

  @override
  String get importTitle => 'Import des notes';

  @override
  String get importArriveNote =>
      'Les pages apparaissent dans la barre latérale à mesure qu’elles arrivent. Vous pouvez les utiliser tout de suite.';

  @override
  String get importHide => 'Masquer';

  @override
  String get importStop => 'Arrêter l’import';

  @override
  String importPagesOf(int done, int total) {
    return '$done pages sur $total';
  }

  @override
  String get importFailedTitle => 'Échec de l’import';

  @override
  String get importCancelledTitle => 'Import annulé';

  @override
  String get importReadyTitle => 'Carnet prêt';

  @override
  String get importOpenNotebook => 'Ouvrir le carnet';

  @override
  String get importNoLocation => 'Impossible de lire ce fichier.';

  @override
  String importFileDone(String what) {
    return 'Importé : $what.';
  }

  @override
  String importFileDoneSkipped(String what, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importé : $what. $count sections n’ont pas pu être lues.',
      one: 'Importé : $what. 1 section n’a pas pu être lue.',
    );
    return '$_temp0';
  }

  @override
  String get importNothingReadable => 'Rien n’a pu être lu dans ce fichier.';

  @override
  String get importFileFailed => 'Impossible d’importer le fichier.';

  @override
  String importLostSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sections, à réessayer',
      one: '1 section, à réessayer',
    );
    return '$_temp0';
  }

  @override
  String importLostPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages, à réessayer',
      one: '1 page, à réessayer',
    );
    return '$_temp0';
  }

  @override
  String importLostInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'l’écriture manuscrite de $count pages',
      one: 'l’écriture manuscrite de 1 page',
    );
    return '$_temp0';
  }

  @override
  String importLostPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images',
      one: '1 image',
    );
    return '$_temp0';
  }

  @override
  String importLostFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers',
      one: '1 fichier',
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
      other: '$n images',
      one: '1 image',
    );
    return '$_temp0';
  }

  @override
  String arrivalStrokes(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n traits manuscrits',
      one: '1 trait manuscrit',
    );
    return '$_temp0';
  }

  @override
  String arrivalTags(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n étiquettes',
      one: '1 étiquette',
    );
    return '$_temp0';
  }

  @override
  String listAnd(String first, String last) {
    return '$first et $last';
  }

  @override
  String importCsvCapped(int count, int total, int rows, int columns) {
    return '$count lignes importées sur $total. Un tableau contient au plus $rows × $columns.';
  }

  @override
  String get importUntitledNotebook => 'Carnet sans titre';

  @override
  String get importUnnamedSection => 'Section';

  @override
  String get importUnnamedPage => 'Page importée';

  @override
  String get importUnnamedFile => 'Fichier';

  @override
  String get importOneNoteSection => 'Section OneNote';

  @override
  String get importReadingSection => 'Lecture de la section…';

  @override
  String importPageOf(int done, int total) {
    return 'Import de la page $done sur $total…';
  }

  @override
  String unfinishedStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import arrêté avec $count pages restantes.',
      one: 'Import arrêté avec 1 page restante.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedStoppedSome =>
      'Import arrêté avec quelques pages restantes.';

  @override
  String unfinishedArriving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import en cours : $count pages restantes.',
      one: 'Import en cours : 1 page restante.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedArrivingSome => 'Quelques pages doivent encore arriver.';

  @override
  String get unfinishedFinishNow => 'Terminer maintenant';

  @override
  String get unfinishedLeave => 'Ne pas terminer';

  @override
  String get graphSignedOut =>
      'Votre connexion Microsoft a expiré. Reconnectez-vous.';

  @override
  String get graphNoSignInSetUp =>
      'Cette copie d’Openote ne peut pas se connecter à Microsoft.';

  @override
  String get graphNoBrowser =>
      'Impossible d’ouvrir votre navigateur pour vous connecter.';

  @override
  String get graphSignInUnfinished =>
      'La connexion n’a pas été terminée : rien n’a donc été importé.';

  @override
  String get graphSignInMismatch =>
      'Cette connexion ne correspondait pas : elle a été refusée.';

  @override
  String get graphUnreachable =>
      'Impossible de joindre Microsoft. Vérifiez votre connexion. Les pages importées sont en sécurité.';

  @override
  String get graphUnreadableReply =>
      'Impossible de lire la réponse de Microsoft.';

  @override
  String get graphNotApproved =>
      'Votre organisation n’a pas approuvé Openote. Un administrateur devra peut-être l’autoriser.';

  @override
  String get graphAppRefused =>
      'Microsoft a refusé cette copie d’Openote. Ce n’est pas votre compte. Signalez ce problème.';

  @override
  String get graphNeedsPermission =>
      'Openote a besoin de votre autorisation pour lire vos carnets.';

  @override
  String get graphSignInRefused => 'Microsoft n’a pas terminé la connexion.';

  @override
  String get graphBusy => 'Microsoft est occupé. Réessayez plus tard.';

  @override
  String get graphReadFailed => 'Impossible de lire depuis OneNote.';

  @override
  String get graphNotebookRefused =>
      'Microsoft n’autorise pas Openote à lire ce carnet.';

  @override
  String get graphNotebookGone => 'Ce carnet n’est plus dans OneNote.';

  @override
  String get graphStopped => 'Arrêté.';

  @override
  String get graphPageFailed => 'Échec de la connexion';

  @override
  String get graphPageSignedIn => 'Connecté';

  @override
  String get graphPageClose => 'Vous pouvez fermer cet onglet.';

  @override
  String get graphPageBack =>
      'Vous pouvez fermer cet onglet et revenir à Openote.';

  @override
  String get graphLinkNotUnderstood =>
      'Ce n’est pas un lien OneNote. Collez le lien entier.';

  @override
  String get graphLinkNotOpenable =>
      'Microsoft n’a pas pu ouvrir ce lien. Il a peut-être expiré ou vous n’y avez pas accès.';

  @override
  String get graphWrongAccountKind =>
      'Ce lien demande un autre type de compte. Utilisez un autre compte.';

  @override
  String get graphLinkPersonalSoon =>
      'Les liens vers des carnets personnels ne sont pas encore prêts. Utilisez un fichier.';

  @override
  String get graphLinkNotPublic =>
      'Ce lien demande une connexion. Demandez au propriétaire de le partager avec toute personne qui a le lien, puis collez-le à nouveau.';

  @override
  String get graphNoBrowserComponent =>
      'Il manque à cet appareil la partie navigateur dont Openote a besoin pour les liens. Utilisez plutôt un fichier.';

  @override
  String get oneNoteLinkPartHidden =>
      'Une partie de ce carnet n’est pas partagée par le lien. Demandez au propriétaire de tout partager.';

  @override
  String get linkStageOpening => 'Ouverture du lien…';

  @override
  String get linkStageWaiting => 'Attente que Microsoft affiche le carnet…';

  @override
  String get linkStageListing => 'Liste des fichiers du carnet…';

  @override
  String linkStageDownloading(int done, int total) {
    return 'Téléchargement de la section $done sur $total…';
  }

  @override
  String linkStageReading(int done, int total) {
    return 'Lecture de la section $done sur $total…';
  }

  @override
  String linkAmountOf(int done, int total) {
    return '$done sur $total Mo';
  }

  @override
  String get linkStageSlow =>
      'Toujours en cours. Microsoft met du temps à répondre.';

  @override
  String get graphLinkStalled =>
      'Microsoft ne répond plus. Vérifiez votre connexion, puis réessayez.';

  @override
  String get linkTryAgain => 'Réessayer';

  @override
  String get pictureMissingWhy => 'Cette image n’est pas dans le fichier.';

  @override
  String get graphNoBrowserLinux =>
      'Les liens ont besoin de WebKitGTK. Installez « libwebkit2gtk-4.1-0 » (Debian, Ubuntu) ou « webkit2gtk4.1 » (Fedora), puis réessayez.';

  @override
  String get oneNoteLinkHint => 'Collez le lien ici';

  @override
  String graphMicrosoftSaid(String reason) {
    return 'Microsoft a répondu : $reason';
  }

  @override
  String get updateDownloadBroken =>
      'Le téléchargement n’a pas abouti ou est endommagé : rien n’a donc été installé. Vérifiez votre connexion et réessayez.';

  @override
  String get updateNotVerified =>
      'Impossible de confirmer que cette mise à jour provient d’Openote : rien n’a donc été installé. Vérifiez votre connexion et réessayez, ou téléchargez-la vous-même.';

  @override
  String get updateInstallerFailed =>
      'Impossible de lancer le programme d’installation.';

  @override
  String get updateReadMore =>
      'Pour en savoir plus, voir la page de téléchargement.';

  @override
  String get updateShowMore => 'Afficher plus';

  @override
  String get updateShowLess => 'Afficher moins';

  @override
  String shellSaveProblemTip(String problem) {
    return '$problem Appuyez pour les détails.';
  }

  @override
  String get penTestInstructions =>
      'Dessinez dans la zone, survolez avec le stylet et appuyez sur ses boutons. Copiez ensuite les résultats dans votre rapport.';

  @override
  String get penTestDrawHere => 'Dessinez et survolez ici';

  @override
  String get keyCtrl => 'Ctrl';

  @override
  String get keyShift => 'Maj';

  @override
  String get keyEnter => 'Entrée';

  @override
  String get keyEsc => 'Échap';

  @override
  String get keySpace => 'Espace';

  @override
  String get keyBackspace => 'Retour arrière';

  @override
  String get keyPageUp => 'PgPréc';

  @override
  String get keyPageDown => 'PgSuiv';

  @override
  String get keyHome => 'Début';

  @override
  String get keyEnd => 'Fin';

  @override
  String get keyMenu => 'Touche Menu';

  @override
  String get keyRightClick => 'Clic droit';

  @override
  String get kmAnywhere => 'Partout';

  @override
  String get kmWriting => 'Écriture';

  @override
  String get kmPage => 'Page';

  @override
  String get kmEquations => 'Équations';

  @override
  String get kmTables => 'Tableaux';

  @override
  String get kmCodeBoxes => 'Zones de code';

  @override
  String get kmBoards => 'Tableaux Kanban';

  @override
  String get kmPdf => 'Lecteur PDF';

  @override
  String get kmFind => 'Rechercher';

  @override
  String get kmKeysAfterWord => 'Tab après un mot';

  @override
  String get kmKeysJustType => 'Commencez à taper';

  @override
  String get kmKeysWrap => '( \" * … avec du texte sélectionné';

  @override
  String kmKeysSymbol(String space) {
    return 'Barre oblique inverse, un nom, puis $space';
  }

  @override
  String get kmKeysSlash => '/ puis un nombre';

  @override
  String kmKeysEqualsSpace(String space) {
    return '= puis $space';
  }

  @override
  String kmKeysLeaveTable(String esc) {
    return '$esc, ou ↓ depuis la dernière ligne';
  }

  @override
  String kmKeysAddCard(String enter, String label) {
    return '$enter sur « $label »';
  }

  @override
  String get boardAddCard => 'Ajouter une carte';

  @override
  String get kmThisList => 'Cette liste';

  @override
  String get kmNextPrevPage => 'Page suivante / précédente';

  @override
  String get kmNextPrevSection => 'Section suivante / précédente';

  @override
  String get kmNewPage => 'Nouvelle page après celle-ci';

  @override
  String get kmNewSubpage => 'Nouvelle sous-page';

  @override
  String get kmSidebar => 'Masquer ou afficher la barre latérale';

  @override
  String get kmNewEquation =>
      'Nouvelle équation, ou transformer les mots sélectionnés en équation';

  @override
  String get kmNewEquationLine => 'Nouvelle équation sur sa propre ligne';

  @override
  String get kmMoveAround =>
      'Passer de la barre latérale à la barre d’outils, la page, le panneau et les fenêtres contextuelles';

  @override
  String kmReview(String review, String enter, String del) {
    return '$review (anglais uniquement). ↑ et ↓ pour naviguer, $enter accepte, $del ignore';
  }

  @override
  String get kmMenu => 'Ouvrir le menu ici, ou celui de la zone sélectionnée';

  @override
  String get kmBack => 'Revenir d’une étape';

  @override
  String get kmBoldItalicUnderline => 'Gras / italique / souligné';

  @override
  String get kmTableOrIndent =>
      'Commencer un tableau. En début de ligne, mettre en retrait';

  @override
  String get kmItalicLadder => 'Italique. Encore pour gras, puis les deux';

  @override
  String get kmMarkdownLadders =>
      'Code / indice, puis barré / exposant / italique, puis gras / équation';

  @override
  String get kmSubSuper => 'Indice / exposant (H₂O, x²)';

  @override
  String get kmColour => 'Colorer la sélection. Encore pour retirer';

  @override
  String get kmCase => 'Sélection en MAJUSCULES. Encore pour minuscules';

  @override
  String get menuChangeCase => 'Majuscules/minuscules';

  @override
  String kmTagLine(String tags) {
    return 'Étiqueter la ligne : $tags';
  }

  @override
  String get kmPaste => 'Coller';

  @override
  String get kmUnicode => 'Basculer entre un caractère et son code U+';

  @override
  String get kmWrap => 'Les placer autour de la sélection';

  @override
  String get kmSelectNextBox => 'Sélectionner la zone suivante / précédente';

  @override
  String get kmSelectNearest =>
      'Sélectionner la zone la plus proche dans ce sens';

  @override
  String get kmEditBox => 'Modifier la zone sélectionnée';

  @override
  String get kmWriteInBox => 'Écrire dans la zone sélectionnée';

  @override
  String kmMoveBox(String shift) {
    return 'Déplacer la zone (ajoutez $shift pour 1 px)';
  }

  @override
  String get kmTools => 'Sélectionner, Texte, Stylo, Surligneur, Gomme';

  @override
  String get kmCopyBoxes => 'Copier / couper / coller des zones';

  @override
  String get kmDuplicateBox => 'Dupliquer la zone';

  @override
  String get kmGroup => 'Grouper / dissocier';

  @override
  String get kmDelete => 'Supprimer la sélection';

  @override
  String get kmRedo => 'Rétablir';

  @override
  String get kmPrint => 'Imprimer la page';

  @override
  String get kmZoom => 'Zoomer / dézoomer';

  @override
  String get kmResetZoom => 'Réinitialiser le zoom';

  @override
  String get kmEqStart => 'Nouvelle équation';

  @override
  String get kmEqFinish => 'Terminer et continuer à écrire';

  @override
  String get kmEqNextEmpty => 'Case vide suivante / précédente';

  @override
  String get kmEqLeftRight =>
      'Avancer, en entrant dans les fractions et les racines';

  @override
  String get kmEqUpDown => 'Passer du haut au bas, ou d’une ligne à l’autre';

  @override
  String get kmEqSymbols => 'Symboles par leur nom, comme \\alpha ou \\sqrt';

  @override
  String get kmEqFraction => 'Une fraction, comme 1/2';

  @override
  String get kmEqBecome => 'Deviennent ≤ ≥ ≠ →';

  @override
  String get kmEqSpace => 'Un espace, ou terminer un nom de symbole';

  @override
  String get kmEqBackspace =>
      'Entrer dans une fraction ou une racine avant d’effacer';

  @override
  String get kmSubSuperShort => 'Indice / exposant';

  @override
  String get kmEqClipboard => 'Copier, couper ou coller en LaTeX';

  @override
  String get kmNewRow => 'Nouvelle ligne';

  @override
  String get kmNewColumn => 'Nouvelle colonne';

  @override
  String get kmEqAnswer => 'Ajouter le résultat';

  @override
  String get kmTableTab =>
      'Cellule suivante / précédente. La dernière ajoute une ligne';

  @override
  String get kmTableArrows => 'Passer d’une cellule à l’autre';

  @override
  String get kmTableEnter => 'Cellule du dessous. La dernière ajoute une ligne';

  @override
  String get kmTableNewLine => 'Nouvelle ligne dans la cellule';

  @override
  String get kmTableLeave => 'Quitter le tableau';

  @override
  String get kmTableMenu => 'Insérer ou supprimer une ligne ou une colonne';

  @override
  String get kmIndent => 'Mettre en retrait';

  @override
  String get kmBoardOpen => 'Ouvrir le tableau. Encore pour modifier une carte';

  @override
  String get kmBoardArrows => 'Passer d’une carte ou colonne à l’autre';

  @override
  String get kmBoardMove => 'Déplacer la carte';

  @override
  String get kmBoardNew => 'Nouvelle carte';

  @override
  String get kmBoardDelete => 'Supprimer la carte';

  @override
  String get kmBoardLeave => 'Quitter le tableau';

  @override
  String kmStudyShow(String good) {
    return 'Afficher la réponse. Encore pour $good';
  }

  @override
  String kmStudyGrade(String grades) {
    return 'Évaluer : $grades';
  }

  @override
  String get kmStudySave => 'Enregistrer la fiche';

  @override
  String get kmPdfPage => 'Page précédente / suivante';

  @override
  String get kmFirstLast => 'Première / dernière page';

  @override
  String get kmScroll => 'Faire défiler';

  @override
  String get kmSelectAllCopy => 'Tout sélectionner / copier';

  @override
  String get kmFindOpen => 'Ouvrir la barre de recherche';

  @override
  String get kmFindMatch => 'Résultat suivant / précédent';

  @override
  String get startBlockedTitle =>
      'Openote ne peut pas enregistrer dans ce dossier';

  @override
  String get startBlockedGuarded =>
      'L’« Accès contrôlé aux dossiers » de Sécurité Windows bloque Openote.';

  @override
  String get startBlockedDenied =>
      'Openote n’a pas le droit d’enregistrer ici.';

  @override
  String get startBlockedFailed => 'Openote n’a pas pu enregistrer ici.';

  @override
  String get startNotebooksIn => 'Vos carnets se trouvent dans :';

  @override
  String get startNotesSafe => 'Vos notes sont intactes et inchangées.';

  @override
  String get startCopying => 'Copie de vos carnets…';

  @override
  String get startCopyNotebooks => 'Copier les carnets';

  @override
  String startCopiesTo(String folder) {
    return 'Les copie dans $folder. Les originaux restent.';
  }

  @override
  String get startCopyFailed => 'Impossible de copier les carnets.';

  @override
  String get startAllowHere => 'Ou autorisez Openote à enregistrer ici';

  @override
  String get startAllowSteps =>
      '1. Ouvrez Sécurité Windows, puis Protection contre les virus et menaces.\n2. Sous Protection contre les ransomwares, choisissez Gérer la protection contre les ransomwares.\n3. Choisissez Autoriser une application via l’accès contrôlé aux dossiers, puis Ajouter une application autorisée, et sélectionnez Openote.\n4. Relancez Openote.';

  @override
  String get startFailedTitle => 'Openote n’a pas pu démarrer';

  @override
  String get startFailedBody =>
      'Vos notes ne sont pas touchées. Signalez le problème en joignant les détails ci-dessous.';

  @override
  String get nbSomeInkLeftOut =>
      ' Une partie de l’écriture manuscrite n’a pas pu être lue et a été omise.';

  @override
  String get insertPickerFailed =>
      'Impossible d’ouvrir le sélecteur de fichiers.';

  @override
  String get insertTableNoRows => 'Ce fichier ne contient aucune ligne.';

  @override
  String get insertVideoFailed => 'Impossible d’ajouter la vidéo.';

  @override
  String get insertNoOtherPages => 'Pas encore d’autres pages.';

  @override
  String get insertOpeningPdf => 'Ouverture du PDF…';

  @override
  String insertImportingPage(int done, int total) {
    return 'Import de la page $done sur $total…';
  }

  @override
  String get commonDetails => 'Détails';

  @override
  String get fileOpenInApp => 'Ouvrir dans votre appli habituelle';

  @override
  String get commonSaveCopy => 'Enregistrer une copie';

  @override
  String get pdfOpenToRead => 'Ouvrir pour lire et copier';

  @override
  String pdfPagesOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages. Ouvrez-le pour lire et copier.',
      one: '1 page. Ouvrez-le pour lire et copier.',
    );
    return '$_temp0';
  }

  @override
  String get linkCantOpen => 'Openote ne peut pas ouvrir ce lien';

  @override
  String get linkOpenFailed => 'Impossible d’ouvrir le lien.';

  @override
  String get fileMissing => 'Le fichier est introuvable.';

  @override
  String get fileTooBigToImport =>
      'Ce fichier est trop volumineux pour être importé.';

  @override
  String get fileNotReadableToImport => 'Ce fichier n’a pas pu être lu.';

  @override
  String get fileNoApp =>
      'Aucune appli de cet appareil n’ouvre ce type de fichier. Enregistrez plutôt une copie.';

  @override
  String get videoNoApp =>
      'Aucune appli de cet appareil n’ouvre ce type de fichier.';

  @override
  String get fileOpenFailed => 'Impossible d’ouvrir le fichier.';

  @override
  String get fileRunTitle => 'Exécuter ce fichier ?';

  @override
  String get fileRunBody =>
      'Ce fichier est un programme : l’ouvrir l’exécute. Ne l’exécutez que si vous savez ce que c’est et d’où il vient.';

  @override
  String get fileSaveCopyInstead => 'Enregistrer plutôt une copie';

  @override
  String get fileRunIt => 'L’exécuter';

  @override
  String get copyFailed => 'Impossible d’enregistrer la copie.';

  @override
  String get pdfNotHereYet =>
      'Pas encore là. La synchronisation est peut-être en cours.';

  @override
  String get pictureMissing => 'Image manquante';

  @override
  String get videoDefaultName => 'Enregistrement';

  @override
  String get videoClosePlayer => 'Fermer le lecteur';

  @override
  String get videoPlayHere => 'Lire ici';

  @override
  String get videoOpenInPlayer => 'Ouvrir dans votre lecteur habituel';

  @override
  String get videoWhyCantPlay =>
      'Pourquoi la lecture est-elle impossible ici ?';

  @override
  String get videoNoFile => 'Cette vidéo n’a pas de fichier';

  @override
  String get videoNotInCopy =>
      'Cette vidéo n’est pas dans cette copie du carnet';

  @override
  String get videoPlayFailed => 'Impossible de lire cette vidéo.';

  @override
  String get videoPlay => 'Lire';

  @override
  String get videoPause => 'Pause';

  @override
  String get videoMute => 'Couper le son';

  @override
  String get videoUnmute => 'Activer le son';

  @override
  String get videoFullScreen => 'Plein écran';

  @override
  String get videoExitFullScreen => 'Quitter le plein écran';

  @override
  String get videoPosition => 'Position dans la vidéo';

  @override
  String videoPlaysElsewhere(String size) {
    return '$size · se lit dans votre lecteur habituel';
  }

  @override
  String get videoNeedsPackage => 'La lecture ici nécessite un paquet de plus';

  @override
  String videoLinuxAdvice(String commands) {
    return 'Openote lit les vidéos avec libmpv, qui n’est pas installé.\n\n$commands\n\nLes paquets .deb et .rpm l’installent d’eux-mêmes. Cela n’arrive en général que si Openote a été décompressé à la main.';
  }

  @override
  String get mediaLinkTitle => 'Ajouter une vidéo ou un lien';

  @override
  String get mediaLinkBody =>
      'Un lien s’ouvre dans votre navigateur. Utilisez-le pour une vidéo sur YouTube ou ailleurs en ligne.';

  @override
  String get mediaLinkNeedsHttp =>
      'Utilisez une adresse web commençant par http ou https.';

  @override
  String get mediaLinkName => 'Nom (facultatif)';

  @override
  String get mediaLinkExample => 'Cours 7 : Tables de vérité';

  @override
  String get mediaLinkChooseFile => 'Choisir un fichier';

  @override
  String get mediaLinkAdd => 'Ajouter le lien';

  @override
  String get mediaCopying => 'Copie dans le carnet';

  @override
  String get mediaCopyStopClose => 'Arrêter et fermer';

  @override
  String get mediaCopyKeep => 'Continuer la copie';

  @override
  String get mediaCopyLeaveBody =>
      'Si vous fermez maintenant, la copie s’arrête et la partie copiée est supprimée.';

  @override
  String get mediaCopyLeaveTitle => 'Une vidéo est encore en cours de copie';

  @override
  String mediaCopyProgress(int percent, String size) {
    return '$percent % de $size';
  }

  @override
  String codeRunTip(String keys) {
    return 'Exécuter ($keys)';
  }

  @override
  String get codeCopy => 'Copier le code';

  @override
  String get codeClearOutput => 'Effacer la sortie';

  @override
  String codeShowingFirst(int count) {
    return 'Affichage des $count premières lignes.';
  }

  @override
  String get codeLanguage => 'Langage';

  @override
  String get codeOutput => 'Sortie';

  @override
  String get codeError => 'Erreur';

  @override
  String get codeGroupRunsHere => 'S’exécute sur cet appareil';

  @override
  String get codeGroupCFamily => 'Famille C';

  @override
  String get codeGroupCommon => 'Langages courants';

  @override
  String get codeGroupWeb => 'Pages web';

  @override
  String get codeGroupMaths => 'Mathématiques et statistiques';

  @override
  String get codeGroupHardware => 'Matériel';

  @override
  String get codeGroupFunctional => 'Fonctionnels et logiques';

  @override
  String get codeGroupData => 'Fichiers de données';

  @override
  String get codeGroupTerminal => 'Terminal';

  @override
  String get codeGroupPlain => 'Brut';

  @override
  String get codeGroupRecent => 'Récents';

  @override
  String get codeSearch => 'Rechercher un langage';

  @override
  String get codeNoMatch => 'Aucun langage correspondant.';

  @override
  String get codePlainText => 'Texte brut';

  @override
  String get codePseudocode => 'Pseudo-code';

  @override
  String get codeAssembly => 'Assembleur';

  @override
  String get codeRunStartFailed => 'Impossible d’exécuter ce code.';

  @override
  String get codeNothingReadable => 'Le code n’a rien affiché de lisible.';

  @override
  String codeStopped(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Arrêté après $seconds secondes.',
      one: 'Arrêté après 1 seconde.',
    );
    return '$_temp0';
  }

  @override
  String codeNoRunner(String language) {
    return '$language ne peut pas s’exécuter sur cet appareil.';
  }

  @override
  String get codeSqlUnsafe =>
      'SQL ne peut pas s’exécuter en toute sécurité sur cet appareil : il n’a donc pas été exécuté.';

  @override
  String get codeDone => 'Terminé.';

  @override
  String get codeDoneNothingPrinted => 'Terminé. Rien n’a été affiché.';

  @override
  String codeTablesOnPage(String names) {
    return 'Tableaux de cette page : $names';
  }

  @override
  String get codeNoTablesYet =>
      'Aucun pour l’instant. Ajoutez un tableau à cette page.';

  @override
  String get codeCantRun =>
      'Cette version d’Openote ne peut pas exécuter de code.';

  @override
  String codeOutputCut(int size) {
    return 'Sortie tronquée à $size Ko.';
  }

  @override
  String get boardColTodo => 'À faire';

  @override
  String get boardColDoing => 'En cours';

  @override
  String get boardColDone => 'Terminé';

  @override
  String get boardNewColumn => 'Nouvelle colonne';

  @override
  String get boardEditCard => 'Modifier la carte';

  @override
  String get boardDeleteCard => 'Supprimer la carte';

  @override
  String get boardAddColumn => 'Ajouter une colonne';

  @override
  String get boardDeleteEmptyColumn => 'Supprimer cette colonne vide';

  @override
  String get mathDoorShapes => 'Structures';

  @override
  String get mathDoorOperators => 'Opérateurs';

  @override
  String get mathDoorCompare => 'Comparer';

  @override
  String get mathDoorCalculus => 'Analyse';

  @override
  String get mathDoorGreek => 'Grec';

  @override
  String get mathDoorSets => 'Ensembles';

  @override
  String get mathDoorFunctions => 'Fonctions';

  @override
  String get mathDoorSubjects => 'Matières';

  @override
  String get mathTipShapes =>
      'Puissances, racines, parenthèses, matrices et accents';

  @override
  String get mathTipOperators => 'Plus ou moins, fois, divisé et plus';

  @override
  String get mathTipCompare => 'Égal, inégalités et flèches';

  @override
  String get mathTipCalculus =>
      'Dérivées, intégrales, limites, sommes et produits';

  @override
  String get mathTipGreek => 'Toutes les lettres grecques';

  @override
  String get mathTipSets =>
      'Appartenance, sous-ensembles, ensembles de nombres et logique';

  @override
  String get mathTipFunctions => 'sin, cos, log et plus';

  @override
  String get mathTipSubjects => 'Géométrie, statistiques et sciences';

  @override
  String get mathCatBuild => 'Structures';

  @override
  String get mathCatCommon => 'Courants';

  @override
  String get mathCatSets => 'Ensembles et logique';

  @override
  String get mathCatStats => 'Statistiques';

  @override
  String get mathCatGeometry => 'Géométrie';

  @override
  String get mathCatScience => 'Sciences';

  @override
  String get mathSearchHint => 'Rechercher, comme « différent » ou « thêta »';

  @override
  String mathSearchFirst(String enter) {
    return '$enter choisit le premier résultat';
  }

  @override
  String mathNoButton(String more, String writeLatex) {
    return 'Pas encore de bouton pour cela. Vous pouvez tout écrire via $more ▸ $writeLatex.';
  }

  @override
  String get mathFindSymbol => 'Chercher un symbole par son nom';

  @override
  String get mathWriteLatex => 'Écrire en LaTeX';

  @override
  String get mathWritingLatex =>
      'Écriture en LaTeX. Tout ce que les boutons ne savent pas faire se met ici.';

  @override
  String get mathBackToButtons => 'Revenir aux boutons';

  @override
  String get mathLatexHint =>
      'LaTeX ou maths simples, comme \\sum_(n=1)^oo 1/n^2';

  @override
  String mathTips(String space) {
    return '1/2 crée une fraction · \\sqrt \\sum \\theta · = puis $space calcule · Tab passe à la case suivante';
  }

  @override
  String get mathButtonsCantShow =>
      'Les boutons ne peuvent pas afficher ceci : cela reste en LaTeX.';

  @override
  String mathButtonsCantShowBit(String bit) {
    return 'Les boutons ne peuvent pas encore afficher « $bit » : cela reste en LaTeX.';
  }

  @override
  String get mathGraph => 'Graphique';

  @override
  String get mathGraphTip => 'Tracer le graphique de cette équation à côté';

  @override
  String get mathEvaluate => 'Évaluer';

  @override
  String get mathEvaluateTip =>
      'Essayer des valeurs dans cette équation, à côté';

  @override
  String get mathDegrees => 'Degrés. Cliquez pour les radians.';

  @override
  String get mathRadians => 'Radians. Cliquez pour les degrés.';

  @override
  String get mathResetView => 'Réinitialiser la vue';

  @override
  String get mathAsDecimal => 'En décimal';

  @override
  String get mathAsFraction => 'En fraction';

  @override
  String get mathWorkAgain => 'Recalculer';

  @override
  String get mathFigures => 'Chiffres';

  @override
  String get mathAuto => 'Auto';

  @override
  String get mathNothingToGraph => 'Rien à tracer pour l’instant.';

  @override
  String get mathNothingToWorkOut => 'Rien à calculer pour l’instant.';

  @override
  String get mathCantWorkOutYet =>
      'Cela utilise quelque chose qu’Openote ne sait pas encore calculer.';

  @override
  String get mathOneEquals => 'N’utilisez qu’un seul signe égal.';

  @override
  String get mathVerticalNeedsNumber =>
      'Une droite verticale a besoin d’un nombre, comme x = 3.';

  @override
  String get mathXBothSides =>
      'x est des deux côtés : impossible de le tracer.';

  @override
  String get mathStartWithY => 'Commencez par y = pour le tracer.';

  @override
  String get mathVerticalNoValue =>
      'Une droite verticale n’a pas de valeur à calculer.';

  @override
  String get mathCantRead => 'Impossible de lire cela.';

  @override
  String get mathCantWorkOut => 'Impossible de calculer cela.';

  @override
  String get mathOneSide => 'N’utilisez qu’un côté du signe égal.';

  @override
  String get mathLogBase => 'Un logarithme a besoin d’une base supérieure à 1.';

  @override
  String get mathFactorial =>
      'Une factorielle a besoin d’un nombre entier positif ou nul.';

  @override
  String get mathOneLetterLeft =>
      'Isolez une lettre à gauche, puis essayez des valeurs.';

  @override
  String get mathTooDeep => 'Trop de parenthèses imbriquées.';

  @override
  String get mathEndsEarly => 'Cela s’arrête trop tôt.';

  @override
  String mathMissing(String mark) {
    return 'Il manque $mark.';
  }

  @override
  String mathUnexpected(String text) {
    return 'Openote ne s’attendait pas à « $text » ici.';
  }

  @override
  String mathBadNumber(String text) {
    return '« $text » n’est pas un nombre.';
  }

  @override
  String mathCommaGroup(String number, String whole, String decimal) {
    return '$number, c’est $whole ou $decimal ? Écrivez celui que vous voulez dire.';
  }

  @override
  String mathNeedsBrackets(String name) {
    return '$name a besoin de parenthèses, comme $name(a, b).';
  }

  @override
  String mathNeedsNumbers(String name, int count) {
    return '$name a besoin de $count nombres.';
  }

  @override
  String mathUnknownName(String name) {
    return 'Openote ne connaît pas « $name ».';
  }

  @override
  String get mathEquationGone =>
      'Son équation a été supprimée : il n’y a rien à calculer.';

  @override
  String get mathNoValue => 'Pas de valeur';

  @override
  String get mathNotInEquation => 'Pas dans cette équation';

  @override
  String mathEnterValues(String names) {
    return 'Saisissez $names';
  }

  @override
  String mathCantShowEnv(String name) {
    return 'Openote ne peut pas encore afficher « $name ». Les maths sont enregistrées telles qu’écrites.';
  }

  @override
  String mathUnknownCommand(String command) {
    return 'Openote ne connaît pas encore $command. Les maths sont enregistrées telles qu’écrites.';
  }

  @override
  String get mathCantShow =>
      'Openote ne peut pas encore afficher cette équation. Les maths sont enregistrées telles qu’écrites.';

  @override
  String get mathPasteUnreadable =>
      'Impossible de lire ces maths : rien n’a changé. Elles sont toujours dans le presse-papiers.';

  @override
  String get mathActivateToEdit => 'Activer pour modifier';

  @override
  String get mathEmpty => 'Vide';

  @override
  String get listSep => ', ';

  @override
  String get mathEmptyEquation => 'Équation vide. Cliquez pour la modifier.';

  @override
  String get barStyle => 'Style';

  @override
  String get barNormalText => 'Texte normal';

  @override
  String get barClearFormatting => 'Effacer la mise en forme';

  @override
  String get barSubscript => 'Indice';

  @override
  String get barSuperscript => 'Exposant';

  @override
  String get barLine => 'Ligne de séparation';

  @override
  String get drawSize => 'Taille';

  @override
  String get mathFind => 'Rechercher';

  @override
  String get mathLatex => 'LaTeX';

  @override
  String get mathDegreesName => 'Degrés';

  @override
  String get mathRadiansName => 'Radians';

  @override
  String get drawSelect => 'Sélectionner';

  @override
  String get drawText => 'Texte';

  @override
  String get drawPen => 'Stylo';

  @override
  String get drawHighlighter => 'Surligneur';

  @override
  String get drawEraser => 'Gomme';

  @override
  String get drawLasso => 'Lasso';

  @override
  String get pageSnap => 'Magnétisme';

  @override
  String get barTag => 'Étiquette';

  @override
  String get drawShapes => 'Formes';

  @override
  String get drawAutoShapes => 'Formes auto';

  @override
  String get drawAutoShapesTip =>
      'Rend les formes nettes pendant que vous dessinez. Si c’est désactivé, restez immobile à la fin d’une forme.';

  @override
  String get menuMakeShapes => 'Convertir en formes';

  @override
  String get settingsHoldForShape => 'Maintenir immobile pour une forme nette';

  @override
  String get settingsHoldForShapeHint =>
      'Dessinez une ligne, un rectangle ou un cercle et restez immobile à la fin.';

  @override
  String mathSymbolName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'frac': 'fraction',
        'power': 'puissance',
        'subscript': 'indice',
        'subsup': 'puissance et indice',
        'sqrt': 'racine carrée',
        'nthroot': 'racine n-ième',
        'cbrt': 'racine cubique',
        'sum': 'somme',
        'int': 'intégrale',
        'iint': 'intégrale double',
        'oint': 'intégrale curviligne fermée',
        'prod': 'produit',
        'sumin': 'somme de i = 1 à n',
        'suminf': 'somme jusqu’à l’infini',
        'prodin': 'produit de i = 1 à n',
        'intdx': 'intégrale définie, avec dx',
        'limx0': 'limite quand x tend vers 0',
        'limxinf': 'limite quand x tend vers l’infini',
        'lim': 'limite',
        'ddx': 'dérivée',
        'partial': 'dérivée partielle',
        'paren': 'parenthèses ajustées',
        'abs': 'valeur absolue',
        'floor': 'partie entière inférieure',
        'ceil': 'partie entière supérieure',
        'cases': 'par morceaux',
        'matrix': 'matrice',
        'determinant': 'déterminant',
        'binom': 'coefficient binomial',
        'bar': 'barre',
        'hat': 'chapeau',
        'vec': 'flèche de vecteur',
        'dot': 'point',
        'tilde': 'tilde',
        'prime': 'prime',
        'words': 'mots',
        'pm': 'plus ou moins',
        'times': 'fois',
        'div': 'divisé par',
        'cdot': 'fois',
        'neq': 'différent',
        'approx': 'environ égal',
        'leq': 'inférieur ou égal',
        'geq': 'supérieur ou égal',
        'lt': 'inférieur à',
        'gt': 'supérieur à',
        'percent': 'pour cent',
        'degree': 'degrés',
        'infty': 'infini',
        'factorial': 'factorielle',
        'propto': 'proportionnel à',
        'ldots': 'et ainsi de suite',
        'equiv': 'identique à',
        'eq': 'égal',
        'cong': 'congruent à',
        'll': 'très inférieur à',
        'gg': 'très supérieur à',
        'to': 'tend vers',
        'gets': 'flèche vers la gauche',
        'leftrightarrow': 'dans les deux sens',
        'implies': 'implique',
        'impliedby': 'est impliqué par',
        'iff': 'si et seulement si',
        'mapsto': 'associe à',
        'therefore': 'donc',
        'because': 'parce que',
        'in': 'appartient à',
        'notin': 'n’appartient pas à',
        'subset': 'sous-ensemble de',
        'subseteq': 'sous-ensemble ou égal',
        'notsubset': 'pas un sous-ensemble de',
        'cup': 'union',
        'cap': 'intersection',
        'emptyset': 'ensemble vide',
        'setminus': 'privé de',
        'naturals': 'entiers naturels',
        'integers': 'entiers relatifs',
        'rationals': 'nombres rationnels',
        'reals': 'nombres réels',
        'complex': 'nombres complexes',
        'forall': 'pour tout',
        'exists': 'il existe',
        'lnot': 'non',
        'land': 'et',
        'lor': 'ou',
        'oplus': 'ou exclusif',
        'mid': 'divise',
        'nmid': 'ne divise pas',
        'xbar': 'moyenne de l’échantillon',
        'xhat': 'estimation',
        'sim': 'suit la loi',
        'mu': 'moyenne',
        'sigma_sym': 'écart type',
        'variance': 'variance',
        'prob': 'probabilité',
        'expect': 'espérance',
        'given': 'sachant',
        'angle': 'angle',
        'triangle': 'triangle',
        'parallel': 'parallèle à',
        'perp': 'perpendiculaire à',
        'similar': 'semblable à',
        'congruent': 'congruent à',
        'rlharp': 'réaction réversible',
        'Delta_sci': 'variation de',
        'rho': 'masse volumique',
        'lambda_sci': 'longueur d’onde',
        'hbar': 'constante de Planck réduite',
        'nabla': 'gradient',
        'fn_arcsin': 'arc sinus',
        'fn_arccos': 'arc cosinus',
        'fn_arctan': 'arc tangente',
        'fn_gcd': 'plus grand commun diviseur',
        'fn_lcm': 'plus petit commun multiple',
        'fn_max': 'le plus grand de',
        'fn_min': 'le plus petit de',
        'fn_nCr': 'combinaisons',
        'fn_nPr': 'arrangements',
        'fn_logbase': 'logarithme de base',
        'fn_etox': 'e puissance',
        'fn_mod': 'reste',
        'fn_dx': 'par rapport à x',
        'nless': 'non inférieur à',
        'ngtr': 'non supérieur à',
        'nleq': 'non inférieur ou égal',
        'ngeq': 'non supérieur ou égal',
        'nsim': 'non semblable à',
        'ncong': 'non congruent à',
        'nequiv': 'non identique à',
        'nparallel': 'non parallèle à',
        'nsubseteq': 'ni sous-ensemble ni égal',
        'nsupset': 'ne contient pas',
        'nsupseteq': 'ne contient pas et n’est pas égal',
        'nexists': 'il n’existe pas',
        'nrightarrow': 'ne tend pas vers',
        'nimplies': 'n’implique pas',
        'niff': 'non équivalent à',
        'mp': 'moins ou plus',
        'ast': 'opérateur étoile',
        'circ': 'composée avec',
        'bullet': 'puce',
        'otimes': 'produit tensoriel',
        'odot': 'point cerclé',
        'surd': 'signe racine',
        'partial_sym': 'partielle',
        'vdots': 'points verticaux',
        'cdots': 'points médians',
        'ddots': 'points diagonaux',
        'simeq': 'asymptotiquement égal',
        'doteq': 'tend vers la limite',
        'models': 'modélise',
        'vdash': 'démontre',
        'supset': 'contient',
        'supseteq': 'contient ou égal',
        'subsetneq': 'sous-ensemble strict de',
        'ni': 'contient l’élément',
        'varnothing': 'l’ensemble vide',
        'aleph': 'aleph',
        'primes': 'nombres premiers',
        'uparrow': 'flèche vers le haut',
        'downarrow': 'flèche vers le bas',
        'longrightarrow': 'flèche longue',
        'hookrightarrow': 's’injecte dans',
        'nearrow': 'croissant',
        'searrow': 'décroissant',
        'measuredangle': 'angle mesuré',
        'square_shape': 'carré',
        'diamond': 'losange',
        'rightangle': 'angle droit',
        'propto_sci': 'proportionnel à',
        'ell': 'longueur',
        'Re': 'partie réelle',
        'Im': 'partie imaginaire',
        'mho': 'univers',
        'binomial': 'loi binomiale',
        'normal': 'loi normale',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get mergeMenu => 'Fusionner avec un autre carnet';

  @override
  String get mergeButton => 'Fusionner';

  @override
  String get mergeTitle => 'Fusionner des carnets';

  @override
  String get mergeAction => 'Fusionner';

  @override
  String get mergeInto => 'Dans';

  @override
  String get mergeArrange => 'Disposition';

  @override
  String get mergeNewNotebook => 'Un nouveau carnet';

  @override
  String get mergeNameHint => 'Nom du nouveau carnet';

  @override
  String get mergeAsGroups => 'Chacun en groupe';

  @override
  String get mergeAsGroupsLine =>
      'Chaque carnet devient un groupe qui contient ses sections.';

  @override
  String get mergeLoose => 'En sections séparées';

  @override
  String get mergeLooseLine =>
      'Les sections arrivent directement, après celles qui y sont déjà.';

  @override
  String get mergeIntoThis => 'Fusion dans celui-ci';

  @override
  String get mergeWhyImporting => 'Terminez d’abord son import depuis OneNote';

  @override
  String get mergeWhyReadOnly =>
      'Créé avec un Openote plus récent, il ne peut pas être modifié ici';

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
          '$names se trouvent dans un dossier cloud. Leurs sections les quitteront aussi sur vos autres appareils.',
      one:
          '$names se trouve dans un dossier cloud. Ses sections le quitteront aussi sur vos autres appareils.',
    );
    return '$_temp0';
  }

  @override
  String mergeToBin(int count, String names, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ensuite, $names vont dans la corbeille, vides, pendant $days jours.',
      one: 'Ensuite, $names va dans la corbeille, vide, pendant $days jours.',
    );
    return '$_temp0';
  }

  @override
  String mergeWorkingTitle(String name) {
    return 'Fusion dans $name';
  }

  @override
  String mergeWorkingLine(int done, int total) {
    return 'Section $done sur $total';
  }

  @override
  String get mergeWorkingNote =>
      'Annuler s’arrête après cette section. Ce qui est arrivé reste.';

  @override
  String mergeDoneLeft(String names) {
    return 'Arrêté en cours de route : ce qui restait dans $names reste où il est.';
  }

  @override
  String mergeDoneProblem(String name) {
    return '$name n’a pas pu être déplacé, la fusion s’est donc arrêtée là. Il reste où il était, avec tout ce qui suivait.';
  }

  @override
  String get mergeCancelledNothing =>
      'Arrêté avant que quoi que ce soit ne soit déplacé.';

  @override
  String get mergeFailedTitle => 'Rien n’a été fusionné';

  @override
  String mergeUnreadable(String notebook, String page) {
    return 'Une image ou un fichier dans $notebook ▸ $page est illisible, rien n’a donc été déplacé.';
  }

  @override
  String mergeUnreadableHint(String notebook) {
    return 'Ouvrez cette page pour voir lequel, ou décochez $notebook et fusionnez les autres.';
  }

  @override
  String get mergeOpenPage => 'Ouvrir la page';

  @override
  String mergeNoRoom(String size) {
    return 'Il n’y a pas assez de place sur cet appareil, rien n’a donc été déplacé. La fusion a besoin d’environ $size libres.';
  }

  @override
  String get mergeCannotMeasure =>
      'Openote n’a pas pu vérifier la place restante sur cet appareil, rien n’a donc été déplacé.';

  @override
  String mergeImportingRefusal(String notebook) {
    return '$notebook est encore en cours d’import depuis OneNote, rien n’a donc été déplacé.';
  }

  @override
  String mergeReadOnlyRefusal(String notebook) {
    return '$notebook a été créé avec un Openote plus récent et ne peut pas être modifié ici, rien n’a donc été déplacé.';
  }

  @override
  String get oneNoteImport => 'Importer';

  @override
  String get oneNoteSelectAll => 'Tout sélectionner';

  @override
  String get oneNoteClearAll => 'Tout désélectionner';

  @override
  String get oneNoteBringAs => 'Importer comme';

  @override
  String get oneNoteSeparate => 'Carnets séparés';

  @override
  String get oneNoteSeparateLine =>
      'Un carnet Openote pour chacun, comme dans OneNote.';

  @override
  String get oneNoteAsOne => 'Un seul carnet';

  @override
  String get oneNoteAsOneLine =>
      'Chacun devient un groupe dans un nouveau carnet.';

  @override
  String oneNoteNotMerged(String name) {
    return '$name n’a pas terminé, rien n’a donc été fusionné. Ce qui est arrivé est pour l’instant dans des carnets séparés.';
  }

  @override
  String oneNoteQueueStopped(String name) {
    return '$name n’a pas terminé, les suivants n’ont donc pas été commencés.';
  }

  @override
  String get oneNoteMergeFailed =>
      'Les carnets sont arrivés, mais n’ont pas pu être fusionnés. Ils restent séparés pour l’instant.';

  @override
  String importQueueTitle(int index, int total, String name) {
    return 'Carnet $index sur $total : $name';
  }

  @override
  String mergeToast(String target) {
    return 'Fusionné dans $target.';
  }

  @override
  String mergeAlreadyMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images manquaient déjà avant, et manquent toujours.',
      one: 'Une image manquait déjà avant, et manque toujours.',
    );
    return '$_temp0';
  }

  @override
  String mergeWouldHide(String notebook) {
    return 'Une partie de $notebook se trouve à un endroit que la barre latérale ne peut pas afficher, rien n’a donc été déplacé.';
  }

  @override
  String get mergeWouldHideAfter =>
      'Une partie se serait retrouvée là où la barre latérale ne peut pas l’afficher, la fusion a donc été annulée. Rien n’a changé.';

  @override
  String mergeChangedCopy(String page, String notebook) {
    return 'Une copie antérieure de « $page » se trouve dans la corbeille de $notebook, avec des modifications que cette fusion remplacerait, rien n’a donc été déplacé.';
  }

  @override
  String mergeChangedCopyHint(String notebook) {
    return 'Ouvrez la corbeille de $notebook, restaurez cette copie ou supprimez-la, puis fusionnez à nouveau.';
  }

  @override
  String navMoveChangedCopy(String name, String notebook) {
    return 'Une copie antérieure de « $name » dans la corbeille de $notebook contient des modifications, rien n’a donc été déplacé. Restaurez d’abord cette copie ou supprimez-la.';
  }

  @override
  String get nbmOneNote => 'OneNote';

  @override
  String get nbOneNoteFileType => 'Carnet ou section OneNote';

  @override
  String get nbmRestoreBackup => 'Restaurer une sauvegarde';

  @override
  String get backupPickNotebook => 'Quel carnet ?';

  @override
  String get backupNone => 'Aucune sauvegarde sur cet appareil pour l’instant.';

  @override
  String backupRestoreTitle(String name) {
    return 'Restaurer « $name »';
  }

  @override
  String get backupRestoreNote =>
      'Il revient comme un nouveau carnet. Rien d’autre ne change.';

  @override
  String get oneNoteSignInNote =>
      'Les comptes scolaires et professionnels doivent généralement d’abord être autorisés par leur service informatique.';

  @override
  String get twoVersionsStatus => 'Choisir une version';

  @override
  String get twoVersionsTitle => 'Choisissez ce qu’il faut garder';

  @override
  String get twoVersionsBody =>
      'Deux appareils ont modifié ces blocs en même temps, et les modifications ne peuvent pas être réunies. Choisissez ce qu’il faut garder pour chacun.';

  @override
  String twoVersionsOnPage(String page) {
    return 'Sur « $page »';
  }

  @override
  String get twoVersionsKeepBoth => 'Garder les deux';

  @override
  String get twoVersionsKeepBothLine =>
      'L’autre version est ajoutée à côté, comme un second bloc.';

  @override
  String get twoVersionsCurrent => 'Cette version';

  @override
  String get twoVersionsOther => 'L’autre version';

  @override
  String get twoVersionsRemoved => 'Supprimé dans cette version.';

  @override
  String get twoVersionsDrawing => 'Dessin';

  @override
  String get twoVersionsBox => 'Bloc';

  @override
  String get twoVersionsKeep => 'Garder';

  @override
  String get twoVersionsLater => 'Plus tard';

  @override
  String get keptDeletedBox =>
      'Un bloc supprimé sur un autre appareil a été gardé';

  @override
  String navBinItemKept(String kind) {
    return '$kind · conservé, car modifié après sa suppression';
  }

  @override
  String get serverSettingsTip => 'Réglages du serveur';

  @override
  String get serverOtherServer => 'Autre serveur';

  @override
  String get serverCodeFrom => 'De quel serveur vient le code ?';

  @override
  String get serverProposalsHeading => 'En attente d’un autre administrateur';

  @override
  String serverProposalBy(String name) {
    return 'Demandé par $name';
  }

  @override
  String get serverProposalAgree => 'Accepter';

  @override
  String get serverProposalWithdraw => 'Retirer';

  @override
  String get serverProposalSent =>
      'En attente de l’accord d’un autre administrateur.';

  @override
  String get serverHeading => 'Serveur';

  @override
  String get serverJoinTitle => 'Rejoindre avec un code ou un lien';

  @override
  String get serverAddress => 'Adresse du serveur';

  @override
  String get serverCode => 'Code d’accès';

  @override
  String get serverCodeBadLetters =>
      'Les codes n’utilisent jamais I, L, O, 0 ni 1. Vérifiez le code.';

  @override
  String get serverCodeTooLong => 'Un code a 7 chiffres. Celui-ci en a plus.';

  @override
  String serverJoinNamed(String name) {
    return 'Rejoindre « $name »';
  }

  @override
  String get serverYourName => 'Votre nom';

  @override
  String get serverOwnNotebookHint =>
      'C’est votre propre carnet ? Sur un appareil qui l’a déjà, choisissez plutôt Ajouter un appareil.';

  @override
  String get serverMemberId => 'Numéro de membre';

  @override
  String get serverEmail => 'E-mail';

  @override
  String serverAskNote(String who, String org) {
    return '$who devra accepter votre demande. Les notes d’ici sont gardées sur le serveur de $org.';
  }

  @override
  String serverAskNoteAdmin(String org) {
    return 'Quelqu’un de $org devra accepter votre demande. Les notes d’ici sont gardées sur son serveur.';
  }

  @override
  String serverKeptOn(String org) {
    return 'Les notes d’ici sont gardées sur le serveur de $org.';
  }

  @override
  String get serverAsk => 'Demander à rejoindre';

  @override
  String get serverJoinButton => 'Rejoindre';

  @override
  String serverWaitingFor(String who) {
    return 'En attente de $who';
  }

  @override
  String get serverWaiting => 'En attente de réponse';

  @override
  String serverAskedAt(String what, String time) {
    return 'Demande pour rejoindre « $what » envoyée à $time.';
  }

  @override
  String get serverWaitingBody =>
      'Vous pouvez fermer ceci et continuer. Openote vous préviendra quand vous serez accepté, et les carnets apparaîtront dans la barre latérale.';

  @override
  String get serverWithdraw => 'Retirer la demande';

  @override
  String serverJoined(String name) {
    return 'Vous avez rejoint « $name »';
  }

  @override
  String serverDeclined(String name) {
    return 'Votre demande pour rejoindre « $name » a été refusée.';
  }

  @override
  String serverExpired(String name) {
    return 'Votre demande pour rejoindre « $name » a expiré. Refaites-la avec le code.';
  }

  @override
  String get serverErrAddress =>
      'Ce n’est pas une adresse de serveur. Vérifiez-la et réessayez.';

  @override
  String get serverErrCode =>
      'Un code d’accès compte 7 chiffres. Vérifiez-le et réessayez.';

  @override
  String get serverTryAgain => 'Réessayer';

  @override
  String get serverErrOffline =>
      'Openote n’a pas pu joindre le serveur. Vérifiez l’adresse et votre connexion.';

  @override
  String get serverErrUnknownCode =>
      'Ce serveur ne connaît pas ce code. Vérifiez-le auprès de la personne qui vous l’a donné.';

  @override
  String get serverErrClosed =>
      'Ce code ne peut pas être utilisé pour l’instant. Demandez-en un nouveau.';

  @override
  String get serverErrMemberId =>
      'Ce numéro de membre ne semble pas correct. Vérifiez-le et réessayez.';

  @override
  String get serverErrTaken =>
      'Quelqu’un a déjà rejoint avec ce numéro de membre. Demandez au responsable de votre équipe.';

  @override
  String get serverErrAlready =>
      'Cet appareil a déjà rejoint. Ses carnets sont dans la barre latérale.';

  @override
  String get serverErrNoKeyStore =>
      'Cet appareil n’a pas pu garder la clé de connexion en sécurité, il ne peut donc pas rejoindre.';

  @override
  String get serverErrUpdate =>
      'Mettez Openote à jour pour rejoindre ce serveur.';

  @override
  String get serverErrWrongServer =>
      'Cette adresse appartient maintenant à une autre organisation, Openote ne l’utilisera donc pas.';

  @override
  String get serverErrBusy =>
      'Le serveur est occupé. Réessayez dans une minute.';

  @override
  String get serverErrGeneric =>
      'Un problème est survenu sur le serveur. Réessayez.';

  @override
  String serverOn(String org) {
    return 'Sur « $org »';
  }

  @override
  String get serverCanView => 'Peut consulter';

  @override
  String get serverCanManage => 'Peut modifier et partager';

  @override
  String get shareAlsoManage => 'Peut aussi partager, renommer et supprimer';

  @override
  String get serverCanEdit => 'Peut modifier';

  @override
  String get serverConnecting => 'Connexion en cours';

  @override
  String get serverNotConnected =>
      'Non connecté. Les modifications sont gardées ici et envoyées plus tard.';

  @override
  String get serverUpdate =>
      'Mettez Openote à jour pour continuer la synchronisation';

  @override
  String serverNotSending(String why) {
    return 'Pas d’envoi. $why';
  }

  @override
  String get serverWhyTakenOver =>
      'Une autre copie d’Openote utilise la place de cet appareil sur le serveur.';

  @override
  String get serverWhyMovedHere =>
      'Ce carnet a été déplacé ici depuis un dossier cloud. Cet appareil peut le lire ici, et ses modifications précédentes restent dans ce dossier.';

  @override
  String get serverWhyOtherId =>
      'Cet appareil a changé depuis qu’il a rejoint.';

  @override
  String get serverWhyFull =>
      'La limite de stockage du serveur est atteinte. Les modifications sont gardées ici.';

  @override
  String serverFileHeld(String page) {
    return 'Un fichier de « $page » est trop grand pour l’espace du serveur. Il reste sur cet appareil et tout le reste se synchronise.';
  }

  @override
  String get serverWhyNoAccess =>
      'Vous n’avez plus accès à ce carnet. Ce qui est sur cet appareil y reste.';

  @override
  String get serverWhyMoved =>
      'Le serveur a déménagé. Rejoignez-le à nouveau avec un nouveau code.';

  @override
  String get serverWhyNoKey =>
      'La clé de connexion manque sur cet appareil. Rejoignez à nouveau avec un code.';

  @override
  String get readOnlyViewOnly =>
      'Vous pouvez consulter ce carnet, mais pas le modifier.';

  @override
  String get readOnlyOther =>
      'Ce carnet ne peut pas être modifié pour le moment.';

  @override
  String get serverMoveButton => 'Déplacer vers mon serveur';

  @override
  String serverMoveTitle(String name) {
    return 'Déplacer « $name » vers votre serveur ?';
  }

  @override
  String serverMoveBody(String org) {
    return 'Il sera synchronisé par « $org ». Il reste aussi sur cet appareil, et rien n’est supprimé.';
  }

  @override
  String serverMoveLeaves(String folder) {
    return 'Sur cet appareil, il n’est plus synchronisé par $folder. Toute autre personne qui l’utilise là-bas, y compris vos autres appareils, aura besoin que vous partagiez à nouveau l’accès. La copie dans $folder reste telle quelle.';
  }

  @override
  String get serverMoveConfirm => 'Déplacer';

  @override
  String serverMoved(String name) {
    return '« $name » a été déplacé vers votre serveur';
  }

  @override
  String get serverMoveFailed =>
      'Le carnet n’a pas été déplacé, et rien n’a changé sur cet appareil.';

  @override
  String get shareButton => 'Partager';

  @override
  String shareTitle(String name) {
    return 'Partager « $name »';
  }

  @override
  String get shareAskEach => 'Vous faites entrer chaque personne';

  @override
  String get shareMakeCode => 'Créer un code';

  @override
  String get shareNewCode => 'Nouveau code';

  @override
  String get shareLetInWithoutAsking => 'Faire entrer sans demander';

  @override
  String get shareNewCodeTip =>
      'Crée un nouveau code. L’ancien ne fonctionne plus';

  @override
  String shareCopyLinkText(String name, String link, String code) {
    return 'Rejoignez « $name » dans Openote : $link Ou saisissez le code $code.';
  }

  @override
  String get shareCopied => 'Code et adresse du serveur copiés';

  @override
  String get shareLinkCopied => 'Lien copié';

  @override
  String get shareWaiting => 'En attente';

  @override
  String shareAskedView(String time) {
    return 'Demande à consulter · $time';
  }

  @override
  String shareAskedEdit(String time) {
    return 'Demande à modifier · $time';
  }

  @override
  String get shareLetIn => 'Faire entrer';

  @override
  String get shareDecline => 'Refuser';

  @override
  String joinAskTitle(String name, String notebook) {
    return '$name demande à rejoindre « $notebook »';
  }

  @override
  String joinAskLetInDone(String name) {
    return 'Accès accordé à $name';
  }

  @override
  String get joinAskFailed =>
      'Impossible de joindre le serveur. Réessayez ou répondez dans Partager.';

  @override
  String get joinAskNotNow => 'Plus tard';

  @override
  String get sharePeople => 'Personnes';

  @override
  String get shareOwner => 'Propriétaire';

  @override
  String get shareRemove => 'Retirer';

  @override
  String get shareAskFirstTitle =>
      'Demander avant de laisser entrer quelqu’un ?';

  @override
  String shareAskFirstBody(String name) {
    return 'Toute personne qui a le code entre sans demander, donc $name pourrait revenir avec. Si vous demandez d’abord, le code change et vous laissez entrer chaque personne.';
  }

  @override
  String get shareAskFirst => 'Me demander d’abord';

  @override
  String get shareStop => 'Arrêter le partage';

  @override
  String shareStopTitle(String name) {
    return 'Arrêter le partage de « $name » ?';
  }

  @override
  String get shareStopBody =>
      'Tout le monde sauf vous le perd maintenant, et les deux codes ne fonctionnent plus. Ce qui est sur leurs appareils y reste.';

  @override
  String serverShareAskNote(String who) {
    return 'On demandera à $who de vous faire entrer. Le carnet est conservé sur son serveur.';
  }

  @override
  String get serverShareKeptOn =>
      'Le carnet est conservé sur le serveur de son propriétaire.';

  @override
  String get serverSetupTitle => 'Configurer un serveur';

  @override
  String get serverSetupBody =>
      'Saisissez l’adresse de votre nouveau serveur et le code de configuration qu’il vous a donné.';

  @override
  String get serverSetupCode => 'Code de configuration';

  @override
  String get serverSetupAbout => 'À propos de votre serveur';

  @override
  String get serverKindPersonal => 'Personnel';

  @override
  String get serverKindPersonalHint =>
      'Vos propres carnets sur tous vos appareils, et les personnes avec qui vous les partagez';

  @override
  String get serverKindOrganisation => 'Organisation';

  @override
  String get serverKindOrganisationHint =>
      'Des équipes et les personnes qui les composent. Une école, une entreprise, un club';

  @override
  String get serverSetupAutoUpdate =>
      'Mettre à jour le serveur automatiquement';

  @override
  String get serverSetupName => 'Nom du serveur';

  @override
  String get serverSetupNameHelp => 'Ce que les gens voient en rejoignant';

  @override
  String get serverRecoveryTitle => 'Votre code de récupération';

  @override
  String get serverRecoveryBody =>
      'Si vous perdez tous vos appareils, ce code est le seul moyen de revenir. Gardez-le en lieu sûr, ailleurs que sur cet appareil.';

  @override
  String get serverRecoverySaved => 'Je l’ai noté';

  @override
  String get serverSetupFinish => 'Configurer';

  @override
  String serverSetupDone(String name) {
    return '« $name » est prêt';
  }

  @override
  String get serverErrSetupCode =>
      'Ce code de configuration n’est pas le bon. Vérifiez-le et réessayez.';

  @override
  String get serverErrAlreadySetUp =>
      'Ce serveur est déjà configuré. Rejoignez-le plutôt avec un code.';

  @override
  String get settingsServers => 'Serveurs';

  @override
  String get settingsServersHint => 'Les serveurs que cet appareil a rejoints';

  @override
  String serversJoinedAs(String name) {
    return 'Rejoint en tant que $name';
  }

  @override
  String get serversAddDevice => 'Ajouter un appareil';

  @override
  String get serversForget => 'Oublier';

  @override
  String serversForgetTitle(String name) {
    return 'Oublier « $name » sur cet appareil ?';
  }

  @override
  String get serversForgetBody =>
      'Cet appareil s’en déconnecte. Ses carnets restent sur cet appareil comme des carnets ordinaires, et rien n’est supprimé. Pour les synchroniser à nouveau, rejoignez-le avec un nouveau code.';

  @override
  String serversForgotten(String name) {
    return '« $name » oublié. Ses carnets sont toujours là.';
  }

  @override
  String get serversForgetOld => 'Oublier l’ancien serveur';

  @override
  String get addDeviceBody =>
      'Sur le nouvel appareil, choisissez Ajouter un carnet, puis Rejoindre avec un code ou un lien, et saisissez ceci. Il devient vous, avec tout ce que vous pouvez faire maintenant, y compris administrateur. Les carnets que vous avez créés viennent avec.';

  @override
  String get addDeviceExpiry => 'Fonctionne une fois, pendant 15 minutes.';

  @override
  String addDeviceReplaces(String device) {
    return 'Vous avez atteint votre limite d’appareils : « $device » sera déconnecté quand le nouveau rejoindra.';
  }

  @override
  String serverConnectedTo(String org) {
    return 'Connecté à « $org »';
  }

  @override
  String serverSyncsWhenOpen(String org) {
    return 'Se synchronise avec « $org » quand il est ouvert';
  }

  @override
  String get serverReadyOrg =>
      'Cet appareil l’a rejoint en tant que premier administrateur.';

  @override
  String get serverReadyOpen => 'Ouvrir les carnets';

  @override
  String get serverWhereBody =>
      'Un serveur garde vos carnets à jour sur tous vos appareils pendant que vous écrivez, et vous permet de les partager avec d’autres personnes. Vous le configurez une seule fois.';

  @override
  String get serverWhereCloudflareHint =>
      'Vous avez besoin d’un compte Cloudflare';

  @override
  String get serverWhereOwn => 'Un serveur que j’ai déjà';

  @override
  String get serverWhereOwnHint =>
      'Vous avez son adresse et son code de configuration';

  @override
  String get serverWhereNote =>
      'Celui qui gère le serveur peut lire ce qui y est stocké, comme sur n’importe quel disque partagé.';

  @override
  String get cfConnectTitle => 'Connecter votre compte Cloudflare';

  @override
  String get cfKey => 'Jeton d’API';

  @override
  String cfKeyWorks(String name) {
    return 'Fonctionne avec le compte « $name »';
  }

  @override
  String get cfAccount => 'Compte';

  @override
  String get cfFree =>
      'Le forfait et les limites de Cloudflare s’appliquent à ce serveur. Avec le forfait gratuit, dépasser une limite quotidienne le met en pause jusqu’au lendemain.';

  @override
  String get cfWorkingTitle => 'Configuration de votre serveur';

  @override
  String get cfStepName => 'Vérifié que le nom est libre';

  @override
  String cfStepUpload(String version) {
    return 'Openote Server $version envoyé';
  }

  @override
  String get cfStepAddress => 'Adresse web activée';

  @override
  String get cfStepReady => 'Le serveur répond';

  @override
  String get cfWorkingNote => 'Environ une minute.';

  @override
  String get cfTryAgain => 'Réessayer';

  @override
  String get cfErrNoAccount =>
      'Cette connexion Cloudflare n’atteint aucun compte. Déconnectez-vous et connectez-vous avec un autre.';

  @override
  String get cfErrNotReady =>
      'Le serveur n’a pas répondu à temps. Réessayez dans une minute.';

  @override
  String get cfErrOffline =>
      'Openote n’a pas pu joindre Cloudflare. Vérifiez votre connexion et réessayez.';

  @override
  String get cfErrRefused =>
      'Cloudflare a refusé cette étape. Réessayez, ou vérifiez le compte sur Cloudflare.';

  @override
  String get teamMaterial => 'Supports de l’équipe';

  @override
  String get teamMyWork => 'Mon travail';

  @override
  String get teamShared => 'Partagé';

  @override
  String get teamMembers => 'Membres';

  @override
  String get teamGroups => 'Groupes';

  @override
  String get teamFind => 'Rechercher';

  @override
  String teamWaitingFor(String name) {
    return 'En attente de $name';
  }

  @override
  String get teamWaiting => 'En attente d’admission';

  @override
  String get teamEnded => 'Terminée. Vous pouvez encore la lire.';

  @override
  String get teamViewOnly =>
      'Vous pouvez le consulter. Seul un responsable peut le modifier.';

  @override
  String get teamMenu => 'Menu de l’équipe';

  @override
  String get teamFoldAll => 'Tout replier';

  @override
  String get teamPrevMember => 'Membre précédent, même page';

  @override
  String get teamNextMember => 'Membre suivant, même page';

  @override
  String teamMemberOf(int n, int total) {
    return '$n sur $total';
  }

  @override
  String get serversEmptyTitle => 'Aucun serveur pour l’instant';

  @override
  String get serversEmptyBody =>
      'Un serveur garde vos carnets synchronisés sur tous vos appareils et vous permet de les partager. Configurez le vôtre ou rejoignez-en un avec un code.';

  @override
  String get serversConnected => 'Connecté';

  @override
  String get serversWhenOpen =>
      'Se synchronise quand l’un de ses carnets est ouvert';

  @override
  String get serverReadyJoined => 'Cet appareil l’a rejoint.';

  @override
  String get serverReadyMoveTitle => 'Ajouter un carnet';

  @override
  String get serverReadyMoveBody =>
      'Ouvrez les détails d’un carnet et choisissez Déplacer vers mon serveur.';

  @override
  String get serverReadyDeviceTitle => 'Ajouter un autre appareil';

  @override
  String get serverReadyDeviceBody =>
      'L’autre appareil reçoit un code qui ne fonctionne qu’une fois. Aucune approbation n’est nécessaire.';

  @override
  String get serverUpdatesButton => 'Mises à jour';

  @override
  String get serverUpdatesTitle => 'Mises à jour du serveur';

  @override
  String serverUpdatesVersion(String version) {
    return 'Ce serveur utilise la version $version.';
  }

  @override
  String get serverUpdatesUpToDate => 'Il est à jour.';

  @override
  String serverUpdatesReady(String version) {
    return 'La version $version est prête à être installée.';
  }

  @override
  String serverUpdatesReleased(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'il y a $days jours',
      one: 'hier',
      zero: 'aujourd’hui',
    );
    return 'Publiée le $date ($_temp0)';
  }

  @override
  String get serverBackupsHeading => 'Sauvegardes';

  @override
  String get serverBackupsTitle => 'Sauvegardes du serveur';

  @override
  String serverBackupNightly(String time) {
    return 'Chaque nuit à $time';
  }

  @override
  String serverBackupKept(int keep) {
    String _temp0 = intl.Intl.pluralLogic(
      keep,
      locale: localeName,
      other: 'Conserve les $keep dernières nuits',
      one: 'Conserve la dernière nuit',
    );
    return '$_temp0';
  }

  @override
  String serverBackupWorked(String when, String size) {
    return 'Dernière sauvegarde réussie : $when, $size';
  }

  @override
  String serverBackupFailed(String when) {
    return 'La dernière sauvegarde ne s’est pas terminée ($when)';
  }

  @override
  String get serverBackupNone => 'Aucune sauvegarde n’a encore été faite';

  @override
  String get serverBackupNow => 'Sauvegarder maintenant';

  @override
  String get serverBackupKeyTitle => 'Enregistrez votre clé de sauvegarde';

  @override
  String get serverBackupKeyBody =>
      'Les sauvegardes sont verrouillées par cette clé : un dossier de sauvegarde copié est donc illisible seul. Vous en aurez besoin pour restaurer. Openote ne peut pas l’afficher de nouveau.';

  @override
  String get serverBackupKeyWarn =>
      'Gardez-la ailleurs que sur ce serveur. Sans elle, les sauvegardes ne peuvent pas être restaurées.';

  @override
  String get serverBackupKeySaved => 'J’ai enregistré la clé';

  @override
  String get serverBackupKeyRow => 'Clé de sauvegarde';

  @override
  String serverBackupKeySet(String date) {
    return 'Créée le $date. Nécessaire pour restaurer';
  }

  @override
  String get serverBackupKeyNone =>
      'Les sauvegardes ne sont pas encore verrouillées';

  @override
  String get serverBackupKeyMake => 'Créer une clé';

  @override
  String get serverBackupKeyNew => 'Créer une nouvelle clé';

  @override
  String get serverArchiveHeading => 'Archive';

  @override
  String get serverArchiveBody =>
      'Un fichier verrouillé avec tout ce que contient ce serveur, pour en configurer un nouveau. Enregistrez-en un de temps en temps, avant d’en avoir besoin.';

  @override
  String get serverArchiveSave => 'Enregistrer une archive';

  @override
  String get serverArchiveSaving =>
      'Enregistrement de l’archive. Gardez cette fenêtre ouverte.';

  @override
  String get serverArchiveSaved => 'Archive enregistrée';

  @override
  String get serverArchiveKeyTitle => 'Enregistrez votre clé d’archive';

  @override
  String get serverArchiveKeyBody =>
      'L’archive est verrouillée par cette clé. Quiconque a le fichier et cette clé peut tout lire, et sans la clé personne ne le peut. Openote ne peut pas l’afficher de nouveau.';

  @override
  String get serverArchiveKeyWarn =>
      'Gardez-la à part du fichier d’archive. Sans elle, l’archive ne peut pas être ouverte.';

  @override
  String get serverRestoreRow => 'Vous avez une archive d’un autre serveur ?';

  @override
  String get serverRestoreRowBody =>
      'Amenez tout le monde et tout sur ce serveur au lieu de repartir de zéro.';

  @override
  String get serverRestoreButton => 'Restaurer';

  @override
  String get serverRestoreTitle => 'Restaurer depuis une archive';

  @override
  String get serverRestoreBody =>
      'Ce serveur est neuf et vide : rien n’est remplacé. Choisissez le fichier d’archive et saisissez la clé affichée lors de l’enregistrement.';

  @override
  String get serverRestoreCheckPeople =>
      'Les personnes et les appareils que vous avez retirés après l’enregistrement de cette archive peuvent avoir de nouveau accès. Vérifiez Personnes.';

  @override
  String get serverRestoreChoose => 'Choisir l’archive';

  @override
  String get serverRestoreKey => 'Clé d’archive';

  @override
  String get serverRestoreWorking =>
      'Restauration en cours. Gardez cette fenêtre ouverte.';

  @override
  String serverRestoreDone(String name) {
    return '$name est de retour. Chacun se reconnecte sur les appareils qu’il utilise déjà. Si ce serveur a une nouvelle adresse, un administrateur se connecte d’abord avec son code de récupération, puis chacun rejoint de nouveau avec un nouveau code.';
  }

  @override
  String get serverArchiveErrKey => 'Cette clé n’ouvre pas cette archive.';

  @override
  String get serverArchiveErrDamaged =>
      'Cette archive est endommagée ou vient d’une version plus récente d’Openote. Mettez ce serveur à jour et réessayez.';

  @override
  String get serverArchiveErrShort =>
      'Cette archive s’arrête trop tôt. Choisissez le fichier complet.';

  @override
  String get serverBackupRestoreTitle => 'Restaurer une sauvegarde';

  @override
  String get serverBackupRestoreBody =>
      'Cela remplace tout sur ce serveur par la sauvegarde choisie : personnes, carnets et fichiers. Ce qui a changé depuis disparaît du serveur, et les appareils renvoient leurs propres copies. Ce qui s’y trouve maintenant est conservé à part sur le disque du serveur, pas supprimé.';

  @override
  String get serverBackupRestoreKey => 'Clé de sauvegarde';

  @override
  String serverBackupRestoreType(String name) {
    return 'Saisissez $name pour confirmer';
  }

  @override
  String get serverBackupRestoreStarted =>
      'Restauration en cours. Le serveur redémarre dans un instant, puis reconnectez-vous si besoin.';

  @override
  String get serverBackupRestoreManual =>
      'La sauvegarde est prête. Redémarrez le serveur pour terminer la restauration.';

  @override
  String get serverBackupRestoreErrName =>
      'Cette sauvegarde est inutilisable. Choisissez-en une autre.';

  @override
  String get serverBackupRestoreErrKey =>
      'Cette clé n’ouvre pas cette sauvegarde.';

  @override
  String get serverBackupRunning => 'Sauvegarde en cours…';

  @override
  String get serverBackupOpening =>
      'Ouverture d’une sauvegarde à restaurer. Le serveur redémarre quand elle est prête…';

  @override
  String get serverBackupRestoreFailed =>
      'La dernière restauration n’a pas fonctionné. Rien n’a changé sur le serveur.';

  @override
  String get serverBackupBad => 'endommagée';

  @override
  String get serverBackupLocked => 'verrouillée';

  @override
  String get serverBackupCheckedTip =>
      'Ouverte et vérifiée après sa création. Votre clé de sauvegarde n’est pas testée ici.';

  @override
  String get serverBackupChecked => 'Ouverte et vérifiée';

  @override
  String get serverBackupCheckFailed =>
      'Ouverte après sa création, un problème a été trouvé. Refaites une sauvegarde maintenant.';

  @override
  String get serversChangeAddress => 'Changer l’adresse';

  @override
  String get serverAddressBody =>
      'Utilisez ceci quand le serveur a déménagé. Openote vérifie que la nouvelle adresse contient bien cette même organisation avant d’y envoyer quoi que ce soit. Ce qui n’est pas encore envoyé reste sur cet appareil et part une fois connecté.';

  @override
  String get serverAddressField => 'Nouvelle adresse';

  @override
  String get serverAddressRun => 'Changer';

  @override
  String get serverAddressDone => 'La nouvelle adresse est utilisée';

  @override
  String get serverErrNoServerKey =>
      'Cet appareil ne connaît pas encore la clé de ce serveur et ne peut donc pas savoir si la nouvelle adresse est le même serveur. Rejoignez-le plutôt avec un nouveau code.';

  @override
  String get serverErrUnknownDevice =>
      'Le serveur à cette adresse ne connaît pas cet appareil. Rejoignez-le avec un nouveau code.';

  @override
  String get serverRollbackHeading => 'Revenir en arrière';

  @override
  String serverRollbackBody(int days) {
    return 'Cloudflare conserve l’historique de ce serveur pendant $days jours. Vous pouvez tout remettre dans l’état d’un moment précédent.';
  }

  @override
  String serverRollbackLast(String when, String who) {
    return 'Dernier retour à $when, demandé par $who.';
  }

  @override
  String serverRollbackKept(String until) {
    return 'L’état d’avant est conservé jusqu’au $until. Seuls le code de configuration du compte d’hébergement et le code de récupération peuvent le ramener, pas une personne connectée ici.';
  }

  @override
  String get serverRollbackButton => 'Revenir en arrière';

  @override
  String get serverRollbackTitle => 'Revenir à un moment précédent';

  @override
  String get serverRollbackWarn =>
      'Tout sur ce serveur, personnes, appareils, carnets et réglages, revient à l’état du moment choisi. Ce qui a été écrit depuis est retiré du serveur, et les appareils renvoient leurs propres copies. L’état actuel est conservé à part pendant 30 jours, hors de portée de toute personne connectée.';

  @override
  String get serverRollbackDay => 'Jour';

  @override
  String serverRollbackAt(String when) {
    return 'Retour à $when';
  }

  @override
  String get serverRollbackTime => 'Heure';

  @override
  String get serverRollbackStarted =>
      'Retour en cours. Le serveur se remet en route dans un instant, puis reconnectez-vous si besoin.';

  @override
  String get serverRollbackErr =>
      'Ce moment est inutilisable. Choisissez-en un autre.';

  @override
  String get serverArchiveAutoBody =>
      'Ou gardez une copie dans un dossier de cet appareil, environ une par jour tant qu’Openote est ouvert.';

  @override
  String get serverArchiveAutoTip =>
      'Si Google Drive, OneDrive ou SharePoint synchronise le dossier, les copies sont aussi conservées hors de cet appareil';

  @override
  String serverArchiveAutoOn(String folder) {
    return 'Une copie est enregistrée environ une fois par jour dans $folder.';
  }

  @override
  String serverArchiveAutoLast(String when) {
    return 'Dernière copie $when.';
  }

  @override
  String get serverArchiveAutoNone =>
      'Aucune copie enregistrée pour l’instant.';

  @override
  String get serverArchiveAutoProblem =>
      'La dernière tentative a échoué. Vérifiez que le dossier existe toujours et que le serveur est joignable.';

  @override
  String get serverArchiveAutoStart => 'Garder des copies dans un dossier';

  @override
  String get serverArchiveAutoStop => 'Arrêter';

  @override
  String get serverArchiveAutoKeyBody =>
      'Chaque copie enregistrée dans le dossier est verrouillée avec cette clé. Gardez-la en lieu sûr, ailleurs que sur cet appareil : sans elle, aucune copie ne peut s’ouvrir. Cet appareil la garde aussi, uniquement pour pouvoir faire chaque nouvelle copie.';

  @override
  String get serverOffsiteBody =>
      'Ou demandez au serveur d’envoyer chaque jour une copie ailleurs.';

  @override
  String get serverOffsiteHow =>
      'Chaque copie est verrouillée. Pour la restaurer, choisissez toutes ses pages numérotées lors de la configuration d’un nouveau serveur.';

  @override
  String get serverOffsiteS3Hint => 'Amazon S3, Cloudflare R2, Backblaze B2';

  @override
  String get serverOffsiteDavHint => 'Nextcloud et autres';

  @override
  String get serverOffsiteButton => 'Copier ailleurs';

  @override
  String get serverOffsiteKindS3 => 'Compatible S3';

  @override
  String get serverOffsiteKindDav => 'WebDAV';

  @override
  String get serverOffsiteAddress => 'Adresse';

  @override
  String get serverOffsiteBucket => 'Bucket';

  @override
  String get serverOffsiteRegion => 'Région (facultatif)';

  @override
  String get serverOffsiteFolder => 'Dossier (facultatif)';

  @override
  String get serverOffsiteUser => 'Clé d’accès ou nom d’utilisateur';

  @override
  String get serverOffsiteSecret => 'Clé secrète ou mot de passe';

  @override
  String get serverOffsiteSave => 'Enregistrer et tester';

  @override
  String serverOffsiteWhere(String where) {
    return 'Copie vers $where.';
  }

  @override
  String serverOffsiteFailed(String when) {
    return 'La copie du $when a échoué. Une nouvelle tentative aura lieu plus tard.';
  }

  @override
  String get serverOffsiteRunning => 'Copie en cours.';

  @override
  String get serverOffsiteNone => 'Rien n’a encore été copié.';

  @override
  String get serverOffsiteNow => 'Copier maintenant';

  @override
  String get serverOffsiteKeyBody =>
      'Chaque copie enregistrée par le serveur est verrouillée avec cette clé. Gardez-la en lieu sûr, ailleurs que sur ce serveur : sans elle, aucune copie ne peut s’ouvrir. Le serveur la garde aussi, uniquement pour verrouiller chaque copie.';

  @override
  String get serverOffsiteErrUrl =>
      'Cette adresse est inutilisable. Elle doit commencer par https et ne pas être sur un réseau privé.';

  @override
  String get serverOffsiteErrReach =>
      'Cela n’a pas fonctionné. Vérifiez l’adresse et la connexion.';

  @override
  String get serverOffsiteErrField => 'Vérifiez les informations et réessayez.';

  @override
  String serverUpdatesInstalling(String version) {
    return 'Installation de la version $version. Les carnets se reconnectent seuls ensuite.';
  }

  @override
  String serverUpdatesFailed(String version) {
    return 'La dernière mise à jour ne s’est pas installée, le serveur est donc resté en version $version. Vous pouvez réessayer.';
  }

  @override
  String get serverUpdatesSetUpAgain =>
      'Ce serveur a été configuré avant que les serveurs puissent se mettre à jour seuls. Utilisez Configurer un serveur encore une fois avec le même compte Cloudflare. Ses carnets et ses personnes sont conservés.';

  @override
  String get serverUpdatesCannot =>
      'Ce serveur ne peut pas se mettre à jour seul là où il fonctionne. Mettez-le à jour là-bas.';

  @override
  String serverUpdatesInstallTitle(String version) {
    return 'Mettre à jour le serveur vers $version ?';
  }

  @override
  String get serverUpdatesInstallBody =>
      'Le serveur fait une sauvegarde, puis redémarre avec la nouvelle version. Les carnets de tout le monde font une pause, puis se reconnectent. Si la nouvelle version ne démarre pas, le serveur revient seul à celle-ci.';

  @override
  String get serverUpdatesAutoOffTitle =>
      'Arrêter les mises à jour automatiques ?';

  @override
  String get serverUpdatesAutoOffBody =>
      'Vous installerez vous-même chaque mise à jour depuis ici, y compris les correctifs de sécurité.';

  @override
  String get serverUpdatesAutoOff => 'Désactiver';

  @override
  String get serverPage => 'Page du serveur';

  @override
  String get serverPageTip =>
      'Ouvrir la page web du serveur dans le navigateur';

  @override
  String get serverOpenTip => 'Voir ses carnets et réglages';

  @override
  String get serverNotebooksToJoin => 'Carnets que vous pouvez rejoindre';

  @override
  String get serverNoNotebooks => 'Aucun pour l’instant.';

  @override
  String get serverRailAdmins => 'Pour les administrateurs';

  @override
  String get serverPageAccount => 'Compte';

  @override
  String get serverSearchNotebooks => 'Rechercher des carnets';

  @override
  String get serverSearchNone => 'Aucun carnet ne correspond.';

  @override
  String get serverAddMenu => 'Ajouter';

  @override
  String get serverAdvancedLead =>
      'Réglages que la plupart des serveurs ne changent jamais.';

  @override
  String get serverDevicesMaxTitle => 'Appareils par personne';

  @override
  String get serverNewTeam => 'Nouvelle équipe';

  @override
  String get serverTeamNameHint => 'Nom de l’équipe';

  @override
  String serverTeamMade(String name) {
    return '« $name » créée';
  }

  @override
  String get serverTeamJoinCodeHint =>
      'Les personnes l’utilisent pour demander à rejoindre';

  @override
  String get serverNewCollection => 'Nouvelle collection';

  @override
  String get serverCollectionNameHint => 'Nom de la collection';

  @override
  String get serverMoveTo => 'Déplacer vers';

  @override
  String get serverNoCollection => 'Aucune collection';

  @override
  String get serverCollectionDelete => 'Supprimer la collection';

  @override
  String get shareFoundBy => 'Trouvé par';

  @override
  String get shareFoundByAll => 'Tout le monde';

  @override
  String get serverOnThisDevice => 'Sur cet appareil';

  @override
  String get serverAddToDevice => 'Ajouter à cet appareil';

  @override
  String get serverJoinNow => 'Rejoindre';

  @override
  String get serverOthersMayAdd =>
      'Laisser les autres ajouter leurs propres carnets';

  @override
  String get serverOthersMayAddHint =>
      'Les personnes avec qui vous partagez un carnet peuvent aussi garder ici leurs propres carnets.';

  @override
  String serverAddedToDevice(String title) {
    return '« $title » est maintenant sur cet appareil';
  }

  @override
  String get shareFindHeading => 'Qui peut le trouver';

  @override
  String get sharePrivate => 'Privé';

  @override
  String get sharePrivateHint =>
      'Seules les personnes avec un code peuvent le rejoindre';

  @override
  String get shareDiscoverable => 'Visible';

  @override
  String get shareDiscoverableHint =>
      'Tout le monde sur ce serveur peut le voir et le rejoindre';

  @override
  String get serverSetupUpdatedTitle => 'Votre serveur est à jour';

  @override
  String serverSetupUpdatedBody(String version) {
    return 'Il utilise maintenant la version $version. Ses carnets, personnes et connexions restent inchangés.';
  }

  @override
  String get serverSetupUpdatedJoin =>
      'Pour l’utiliser sur cet appareil, rejoignez-le avec un code.';

  @override
  String nbdRemoveServerBody(String server) {
    return 'Il reste sur « $server » et sur vos autres appareils. Ajoutez-le ici à nouveau depuis Serveurs.';
  }

  @override
  String nbdRefuseUnsentServer(String server) {
    return 'Vos dernières modifications ne sont pas encore sur « $server », le carnet n’a donc pas été retiré. Réessayez quand vous êtes en ligne.';
  }

  @override
  String get serverRoleAdmin => 'Administrateur';

  @override
  String get serverRoleLead => 'Responsable';

  @override
  String get serverRoleMember => 'Membre';

  @override
  String get serverRoleOwner => 'Propriétaire';

  @override
  String get serverRoleGuest => 'Partagé avec vous';

  @override
  String get serverYourDevices => 'Vos appareils';

  @override
  String get serverThisDevice => 'Cet appareil';

  @override
  String serverLastSeen(String date) {
    return 'Utilisé pour la dernière fois le $date';
  }

  @override
  String get serverSignOut => 'Déconnecter';

  @override
  String get serverSignOutBody =>
      'Il ne se synchronise plus avec ce serveur jusqu’à ce qu’il le rejoigne avec un code. Rien n’est supprimé sur le serveur.';

  @override
  String serverDevicesUsed(int used, int max) {
    return '$used appareils utilisés sur $max';
  }

  @override
  String serverDevicesEach(int count) {
    return '$count par personne';
  }

  @override
  String get serverDevicesMaxTip =>
      'Combien d’appareils chaque personne peut utiliser. Baisser ce nombre ne déconnecte personne.';

  @override
  String get serverAskedStaff => 'A demandé à rejoindre en tant que personnel';

  @override
  String get serverAskedTeam => 'A demandé à rejoindre une équipe';

  @override
  String get serverStaffCode => 'Code pour le personnel';

  @override
  String get serverStaffCodeHint =>
      'Les personnes qui rejoignent avec ce code attendent que vous les acceptiez';

  @override
  String get serverStaffNoCode => 'Pas encore de code';

  @override
  String serverStaffCopyText(String address, String code) {
    return 'Rejoignez mon serveur Openote en tant que personnel : ouvrez Openote, choisissez Ajouter un carnet, puis Rejoindre avec un code ou un lien, et saisissez $address et $code.';
  }

  @override
  String serverMakeAdminTitle(String name) {
    return 'Faire de $name un administrateur ?';
  }

  @override
  String get serverMakeAdminBody =>
      'Les administrateurs peuvent laisser entrer des personnes, changer leurs rôles, et modifier et mettre à jour tout le serveur.';

  @override
  String serverUnmakeAdminTitle(String name) {
    return 'Retirer à $name son rôle d’administrateur ?';
  }

  @override
  String get serverUnmakeAdminBody =>
      'Cette personne ne pourra plus laisser entrer des personnes ni modifier le serveur. Ses carnets restent les siens.';

  @override
  String get serverChangeRole => 'Changer';

  @override
  String get serverSuspend => 'Suspendre';

  @override
  String get serverResume => 'Rétablir';

  @override
  String get serverSuspended => 'Suspendu';

  @override
  String serverSuspendTitle(String name) {
    return 'Suspendre $name ?';
  }

  @override
  String get serverSuspendBody =>
      'Cette personne ne peut ni se connecter ni synchroniser jusqu’à ce que vous la rétablissiez. Rien de ce qui lui appartient n’est supprimé.';

  @override
  String get serverYouOwn => 'Il est à vous';

  @override
  String get serverYouManage => 'Vous le gérez';

  @override
  String get shareFindersCan => 'Qui le trouve';

  @override
  String get shareOpenAll =>
      'Toute personne ayant un code, ou qui le trouve, entre';

  @override
  String get shareOpenTip =>
      'L’activer ou le désactiver change aussi les codes';

  @override
  String get serverSetUpAgain => 'Configurer à nouveau';

  @override
  String get serverSetUpAgainTip =>
      'Installe le serveur de cette app avec le même compte Cloudflare. Les carnets et les personnes restent.';

  @override
  String get cfErrNewer =>
      'Ce serveur a déjà une version plus récente que celle de cette app, donc rien n’a changé. Mettez Openote à jour, puis réessayez.';

  @override
  String get serverSignInGoogle => 'Se connecter avec Google';

  @override
  String get serverSignInMicrosoft => 'Se connecter avec Microsoft';

  @override
  String get serverSignInTitle => 'Connexion';

  @override
  String get serverSignInBody =>
      'Terminez la connexion dans votre navigateur. Revenez ensuite dans Openote.';

  @override
  String get serverSignInAgain => 'Rouvrir le navigateur';

  @override
  String get serverSignInOffered =>
      'Ce serveur permet aussi de se connecter avec un compte.';

  @override
  String get serverErrSignInRequired =>
      'Ce serveur demande de se connecter d’abord avec Google ou Microsoft.';

  @override
  String get serverSignInWrongDomain => 'Ce serveur n’accepte pas ce compte.';

  @override
  String get serverSignInNoAccount =>
      'Ce serveur ne connaît pas ce compte. Demandez à un administrateur de vous laisser entrer.';

  @override
  String get serverSignInNotVerified =>
      'L’adresse e-mail de ce compte n’est pas vérifiée.';

  @override
  String get serverSignInTaken =>
      'Ce compte est déjà lié à quelqu’un d’autre ici.';

  @override
  String get serverSignInCancelled => 'La connexion a été annulée.';

  @override
  String get serverSignInExpired =>
      'La connexion a pris trop de temps. Réessayez.';

  @override
  String get serverSignInProviderError =>
      'Google ou Microsoft n’a pas répondu correctement. Réessayez.';

  @override
  String get serverSignInButton => 'Connexion par compte';

  @override
  String get serverSignInButtonTip =>
      'Se connecter sur de nouveaux appareils avec Google ou Microsoft';

  @override
  String get serverSignInSettingsTitle =>
      'Se connecter avec Google ou Microsoft';

  @override
  String get serverSignInSettingsBody =>
      'Sur un nouvel appareil, on se connecte avec son compte au lieu de saisir un code. Chaque appareil garde sa propre clé.';

  @override
  String get serverSignInNotSetUp =>
      'Non configuré. Un administrateur peut l’activer.';

  @override
  String get serverSignInMine => 'Votre compte';

  @override
  String serverSignInLinked(String email) {
    return 'Liée : $email';
  }

  @override
  String get serverSignInNotLinked =>
      'Pas encore liée. Liez-la pour vous connecter avec sur d’autres appareils.';

  @override
  String get serverSignInLink => 'Lier mon compte';

  @override
  String get serverSignInUnlink => 'Délier';

  @override
  String get serverSignInTenant => 'Annuaire Microsoft';

  @override
  String get serverSignInTenantHelp =>
      'L’ID d’annuaire ou le domaine de votre organisation';

  @override
  String get serverSignInClientId => 'ID client';

  @override
  String get serverSignInSecret => 'Secret client';

  @override
  String get serverSignInSecretSaved =>
      'Enregistré. Laissez vide pour le garder.';

  @override
  String get serverSignInDomains => 'Domaines e-mail autorisés';

  @override
  String get serverSignInDomainsHelp =>
      'Séparez par des virgules, par exemple example.org. Toute personne avec l’un d’eux peut se connecter et obtient un compte.';

  @override
  String get serverSignInRequire =>
      'Les nouvelles personnes doivent se connecter ainsi';

  @override
  String get serverSignInRequireHint =>
      'Un code seul ne suffit plus pour qu’une nouvelle personne entre.';

  @override
  String get serverSignInRedirect =>
      'Enregistrez cette adresse chez Google ou Microsoft';

  @override
  String get serverSignInSave => 'Enregistrer';

  @override
  String get serverSignInTurnOff => 'Désactiver';

  @override
  String get serverSignInTurnOffBody =>
      'Les personnes ne pourront plus se connecter sur de nouveaux appareils avec Google ou Microsoft. Les comptes déjà liés restent liés.';

  @override
  String get serverSignInCustomOffBody =>
      'Chacun reste connecté sur les appareils qu’il utilise actuellement. Sur un nouvel appareil, il faut un code d’un administrateur.';

  @override
  String get hintCapitalsText =>
      'Openote met une majuscule en début de phrase.';

  @override
  String get hintTurnOff => 'Désactiver';

  @override
  String get serverShareSpace => 'Espace par personne';

  @override
  String get serverShareSpaceTip =>
      'L’espace que peut utiliser chaque personne avec qui vous partagez. Le baisser ne supprime rien.';

  @override
  String serverSpaceEach(int gb) {
    return '$gb Go';
  }

  @override
  String get serverErrNeedsApproval =>
      'Cela attend l’accord d’un administrateur établi. Il a été sollicité.';

  @override
  String get serverApprovalsHeading => 'Grands changements en attente';

  @override
  String get serverApprovalNotebookDelete => 'Supprimer un carnet';

  @override
  String get serverApprovalSpaceArchive => 'Archiver une équipe';

  @override
  String get serverApprovalBackupRestore => 'Restaurer une sauvegarde';

  @override
  String get serverApprovalBackupKey => 'Changer la clé des sauvegardes';

  @override
  String get serverApprovalServerExport =>
      'Enregistrer une copie de tout le serveur';

  @override
  String get serverApprovalServerUpdate => 'Mettre à jour le serveur';

  @override
  String get serverApprovalUpdatesSettings =>
      'Changer les mises à jour automatiques';

  @override
  String get serverApprovalSigninConfig =>
      'Changer qui peut se connecter avec Google ou Microsoft';

  @override
  String get serverApprovalSigninOff =>
      'Désactiver la connexion avec Google ou Microsoft';

  @override
  String get serverApprovalLimits => 'Baisser une limite';

  @override
  String get serverApprovalOther => 'Un grand changement';

  @override
  String get serverApprovalAgreeTrust => 'Accepter et faire confiance';

  @override
  String serverApprovalAgreeTrustTip(String name) {
    return 'Accepter et ne plus demander pour $name à partir de maintenant';
  }

  @override
  String serverNewAdminUntil(String date) {
    return 'Nouvel administrateur jusqu’au $date. Les grands changements attendent un autre administrateur.';
  }

  @override
  String get serverTrust => 'Faire confiance';

  @override
  String get serverTrustTip => 'Arrête les demandes pour cet administrateur';

  @override
  String get serverActivityButton => 'Activité';

  @override
  String get serverActivityTitle => 'Activité';

  @override
  String serverActivityIntact(String n) {
    return 'Le journal est complet. Vérifié jusqu’à l’entrée $n.';
  }

  @override
  String get serverActivityCut =>
      'Le journal est plus court ou différent de la dernière fois que cet appareil l’a vu. Prévenez les autres administrateurs.';

  @override
  String get serverActivityChanged =>
      'Une entrée du journal a été modifiée. Prévenez les autres administrateurs.';

  @override
  String get serverActivitySignature =>
      'Le journal n’est pas signé par la clé propre de ce serveur. Prévenez les autres administrateurs.';

  @override
  String get serverActivitySave => 'Enregistrer une copie du journal';

  @override
  String get serverActivitySaved => 'Enregistré.';

  @override
  String get serverActivityEmpty => 'Rien pour l’instant.';

  @override
  String get serverActivityChecking => 'Vérification du journal';

  @override
  String serverActNotebookCreate(String who, String name) {
    return '$who a créé le carnet $name';
  }

  @override
  String serverActNotebookDelete(String who, String name) {
    return '$who a supprimé le carnet $name';
  }

  @override
  String serverActRole(String who) {
    return '$who a changé le rôle de quelqu’un';
  }

  @override
  String serverActSuspend(String who) {
    return '$who a suspendu quelqu’un';
  }

  @override
  String serverActResume(String who) {
    return '$who a réadmis quelqu’un';
  }

  @override
  String serverActJoin(String who) {
    return '$who a admis quelqu’un';
  }

  @override
  String serverActCode(String who) {
    return '$who a créé un code';
  }

  @override
  String serverActDevice(String who) {
    return '$who a déconnecté un appareil';
  }

  @override
  String serverActUpdate(String who) {
    return '$who a mis à jour le serveur';
  }

  @override
  String serverActBackup(String who) {
    return '$who a sauvegardé le serveur';
  }

  @override
  String serverActRestore(String who) {
    return '$who a restauré une sauvegarde';
  }

  @override
  String serverActBackupKey(String who) {
    return '$who a changé la clé des sauvegardes';
  }

  @override
  String serverActExport(String who) {
    return '$who a enregistré une copie de tout le serveur';
  }

  @override
  String serverActSignin(String who) {
    return '$who a changé la connexion avec Google ou Microsoft';
  }

  @override
  String serverActRequest(String who, String what) {
    return '$who a demandé : $what';
  }

  @override
  String serverActAgreed(String who) {
    return '$who a accepté une demande';
  }

  @override
  String serverActDeclined(String who) {
    return '$who a refusé une demande';
  }

  @override
  String serverActTrust(String who) {
    return '$who a fait confiance à un administrateur';
  }

  @override
  String serverActSettings(String who) {
    return '$who a changé un réglage';
  }

  @override
  String serverActSignedOutAll(String who) {
    return '$who a déconnecté tout le monde';
  }

  @override
  String serverActOther(String who) {
    return '$who a changé quelque chose sur ce serveur';
  }

  @override
  String get serverActServer => 'Le serveur';

  @override
  String cfErrTaken(String name) {
    return 'Ce compte a déjà un élément nommé « $name » qui n’est pas un serveur Openote. Openote n’y touchera pas. Choisissez un autre nom.';
  }

  @override
  String get cfErrNameBad =>
      'Utilisez seulement des lettres, des chiffres et des tirets. Il ne peut ni commencer ni finir par un tiret.';

  @override
  String cfAddressIs(String address) {
    return 'Son adresse sera $address';
  }

  @override
  String get cfDifferentToken => 'Utiliser un autre jeton';

  @override
  String get serverMoveChoose => 'Choisissez sur quel serveur le mettre.';

  @override
  String get cfSignIn => 'Se connecter avec Cloudflare';

  @override
  String get cfSignInBody =>
      'Connectez-vous à Cloudflare dans votre navigateur. Openote configure le serveur. Il reste connecté sur cet appareil pour mettre le serveur à jour plus tard. Vous pouvez vous déconnecter à tout moment.';

  @override
  String cfSignInSaid(String said) {
    return 'Cloudflare a répondu : $said';
  }

  @override
  String get signInPageOpen => 'Ouvrir Openote';

  @override
  String addrNameTakenTry(String name, String suggestion) {
    return '« $name » est déjà utilisé dans ce compte. Rien n’a été modifié. Essayez $suggestion.';
  }

  @override
  String get addrTakenNoneFree =>
      'Toutes les adresses proches sont déjà utilisées dans ce compte. Essayez un autre nom.';

  @override
  String get cfErrNotFoundHere =>
      'Ce serveur n’est pas dans ce compte Cloudflare. Connectez-vous au compte où il a été installé.';

  @override
  String get cfErrNoRightsSignIn =>
      'Votre connexion Cloudflare n’inclut pas une autorisation dont Openote a besoin. Déconnectez-vous et reconnectez-vous. Rien n’a été modifié.';

  @override
  String get cfErrSignInEnded =>
      'Votre connexion à Cloudflare a expiré. Connectez-vous de nouveau.';

  @override
  String get cfStepCheckSignIn => 'Connexion et compte vérifiés';

  @override
  String get serverUpdatesSignIn =>
      'Pour mettre à jour ce serveur, connectez-vous à Cloudflare. Rien n’est conservé sur le serveur ni sur cet appareil.';

  @override
  String get serverUpdateSignInButton => 'Mettre à jour avec Cloudflare';

  @override
  String get cfTokenForgotten =>
      'Openote ne garde plus de jeton Cloudflare. Celui enregistré sur cet appareil a été supprimé. Vous pouvez aussi le supprimer dans Cloudflare, sous Mon profil et Jetons d’API.';

  @override
  String get navIconAndColour => 'Icône et couleur';

  @override
  String get navAddDivider => 'Ajouter un séparateur';

  @override
  String get navDivider => 'Séparateur';

  @override
  String get navAddLabel => 'Ajouter un libellé';

  @override
  String get settingsSidebarIcons => 'Icônes de la barre latérale';

  @override
  String get iconOwn => 'Icône habituelle';

  @override
  String get iconEmoji => 'Emoji';

  @override
  String get iconNoColour => 'Aucune couleur';

  @override
  String get iconBook => 'Livre';

  @override
  String get iconSchool => 'École';

  @override
  String get iconScience => 'Science';

  @override
  String get iconBiology => 'Biologie';

  @override
  String get iconMaths => 'Maths';

  @override
  String get iconFunction => 'Somme';

  @override
  String get iconCode => 'Code';

  @override
  String get iconGlobe => 'Globe';

  @override
  String get iconLaw => 'Droit';

  @override
  String get iconArt => 'Art';

  @override
  String get iconMusic => 'Musique';

  @override
  String get iconFilm => 'Film';

  @override
  String get iconSport => 'Sport';

  @override
  String get iconFood => 'Cuisine';

  @override
  String get iconTravel => 'Voyage';

  @override
  String get iconWork => 'Travail';

  @override
  String get iconHome => 'Maison';

  @override
  String get iconMoney => 'Argent';

  @override
  String get iconHeart => 'Cœur';

  @override
  String get iconNature => 'Nature';

  @override
  String get iconIdea => 'Idée';

  @override
  String get iconStar => 'Étoile';

  @override
  String get serverWhereDockerHint => 'Sur un appareil qui vous appartient';

  @override
  String get dkTitle => 'Docker';

  @override
  String get dkMissing =>
      'Docker fait tourner le serveur. Installez-le et ouvrez-le. Cet écran continue tout seul.';

  @override
  String get dkLooking => 'Recherche de Docker.';

  @override
  String get dkStarting =>
      'Openote ouvre Docker. Le premier démarrage peut prendre une minute.';

  @override
  String get dkLookingLine => 'Recherche de Docker';

  @override
  String get dkFoundLine => 'Docker trouvé';

  @override
  String get dkRunningLine => 'Docker en marche';

  @override
  String get dkGet => 'Obtenir Docker';

  @override
  String get dkPickAddress => 'Choisissez une adresse';

  @override
  String get dkAddressName => 'Nom';

  @override
  String get dkAddressZone => 'Adresse web';

  @override
  String get dkNoZones =>
      'Ce compte n’a pas encore d’adresse web. Ajoutez-en une dans Cloudflare, puis collez de nouveau le jeton.';

  @override
  String get dkStepDocker => 'Docker en marche';

  @override
  String get dkStepDownload => 'Serveur téléchargé';

  @override
  String get dkStepServer => 'Serveur démarré';

  @override
  String get dkStepTunnel => 'Adresse créée';

  @override
  String get dkStepReady => 'Testé depuis l’extérieur';

  @override
  String get dkErrPull =>
      'Docker n’a pas pu télécharger le serveur. Vérifiez que cet appareil est en ligne.';

  @override
  String dkErrTaken(String name) {
    return '$name est déjà utilisé par autre chose. Rien n’a été modifié.';
  }

  @override
  String get dkErrNotReady =>
      'Le serveur n’a pas répondu depuis l’extérieur. Réessayez dans une minute.';

  @override
  String get dkErrFiles =>
      'Openote n’a pas pu enregistrer le serveur sur cet appareil.';

  @override
  String get dkErrOff => 'Docker s’est arrêté. Ouvrez-le et réessayez.';

  @override
  String get dkErrRun => 'Docker n’a pas pu démarrer le serveur.';

  @override
  String get dkChangeAddress => 'Changer l’adresse';

  @override
  String get dkDeviceOn =>
      'Les autres ne peuvent l’atteindre que lorsque cet appareil est allumé.';

  @override
  String get dkErrNoRights =>
      'Votre connexion Cloudflare ne peut pas créer l’adresse. Déconnectez-vous, puis reconnectez-vous.';

  @override
  String get insertFlowchart => 'Organigramme';

  @override
  String get flowShape => 'Forme';

  @override
  String get flowStart => 'Début ou fin';

  @override
  String get flowStep => 'Étape';

  @override
  String get flowDecision => 'Décision';

  @override
  String get flowInput => 'Entrée ou sortie';

  @override
  String get flowDocument => 'Document';

  @override
  String get flowData => 'Données enregistrées';

  @override
  String get flowSub => 'Autre organigramme';

  @override
  String get flowJump => 'Renvoi';

  @override
  String get flowRoute => 'Tracé';

  @override
  String get flowRouteElbow => 'À angles droits';

  @override
  String get flowRouteStraight => 'Droit';

  @override
  String get flowRouteCurve => 'Courbé';

  @override
  String get flowHeads => 'Pointes de flèche';

  @override
  String get flowHeadsEnd => 'À la fin';

  @override
  String get flowHeadsBoth => 'Aux deux bouts';

  @override
  String get flowHeadsNone => 'Sans pointe';

  @override
  String get flowLine => 'Trait';

  @override
  String get flowLineSolid => 'Plein';

  @override
  String get flowLineDashed => 'Tirets';

  @override
  String get flowColourNone => 'Aucune couleur';

  @override
  String flowAdd(String keys) {
    return 'Forme suivante ($keys)';
  }

  @override
  String a11yFlowShape(String shape, String text) {
    return '$shape : $text';
  }

  @override
  String a11yFlowArrow(String from, String to) {
    return 'Flèche de $from à $to';
  }

  @override
  String get a11yFlowNothing => 'rien';

  @override
  String get kmFlowNext => 'Ajouter la forme suivante de ce côté';

  @override
  String get flowYes => 'Oui';

  @override
  String get flowNo => 'Non';

  @override
  String get serverUnblockJoin => 'Débloquer l’adhésion';

  @override
  String get serverUnblockJoinTip =>
      'Permet aux personnes qui ont saisi trop de codes erronés de réessayer';

  @override
  String get serverUnblockedJoin => 'Adhésion débloquée';

  @override
  String get serverFinishTitle => 'Terminer un serveur';

  @override
  String get serverRecoveryFile => 'Code de récupération Openote';

  @override
  String get serverCodeMistyped =>
      'Il y a une faute de frappe dans ce code. Vérifiez chaque chiffre.';

  @override
  String serverErrGuesses(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'Trop de codes erronés ont été essayés. Vous pourrez utiliser un code dans $_temp0.';
  }

  @override
  String serverBlockTitle(String server) {
    return 'L’adhésion à $server a été bloquée';
  }

  @override
  String serverBlockRecoveryTitle(String server) {
    return 'Quelqu’un a tenté de prendre le contrôle de $server';
  }

  @override
  String serverBlockNetwork(int tries, String network) {
    return '$tries codes d’accès erronés sont venus de $network.';
  }

  @override
  String serverBlockHere(int tries, String network) {
    return '$tries codes d’accès erronés sont venus de votre propre réseau, $network.';
  }

  @override
  String serverBlockAll(int tries) {
    return '$tries codes d’accès erronés sont venus de plusieurs réseaux.';
  }

  @override
  String serverBlockRecovery(int tries, String network) {
    return '$tries codes de récupération erronés sont venus de $network.';
  }

  @override
  String serverBlockUntil(String when, String time) {
    return 'Bloqué : $when. Fin : $time';
  }

  @override
  String serverBlockOver(String when) {
    return 'Bloqué : $when. C’est terminé.';
  }

  @override
  String serverBlockOpen(String names) {
    return 'On y entre sans demander. Vérifiez qui a rejoint : $names';
  }

  @override
  String get serverBlockSafe => 'Personne ne peut rejoindre sans être accepté.';

  @override
  String get serverActBlocked =>
      'L’adhésion a été bloquée après trop de codes erronés';

  @override
  String get serverActBlockedRecovery =>
      'La récupération a été bloquée après trop de codes erronés';

  @override
  String serverActUnblocked(String who) {
    return '$who a débloqué l’adhésion';
  }

  @override
  String serverErrGuessesDevice(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours heures',
      one: '1 heure',
    );
    return 'Trop de codes erronés ont été essayés sur cet appareil. Il pourra utiliser un code dans $_temp0.';
  }

  @override
  String serverBlockDeviceTitle(String server) {
    return 'Un appareil a été bloqué sur $server';
  }

  @override
  String serverBlockDevice(
      int tries, String device, String network, String person) {
    return '$tries codes d’accès erronés sont venus de $device ($network), connecté en tant que $person.';
  }

  @override
  String serverBlockDeviceUnknown(int tries, String network) {
    return '$tries codes d’accès erronés sont venus d’un appareil à l’adresse $network. Il n’est pas connecté ici.';
  }

  @override
  String get serverUnblockDevice => 'Débloquer l’appareil';

  @override
  String get serverUnblockDeviceTip =>
      'Permet à cet appareil d’utiliser à nouveau un code';

  @override
  String get serverUnblockedDevice => 'Appareil débloqué';

  @override
  String get serverActBlockedDevice =>
      'Un appareil a été bloqué après trop de codes erronés';

  @override
  String serverActUnblockedDevice(String who) {
    return '$who a débloqué un appareil';
  }

  @override
  String serverActMail(String who) {
    return '$who a changé les alertes par e-mail';
  }

  @override
  String get serverApprovalMailConfig => 'Changer les alertes par e-mail';

  @override
  String get serverApprovalMailOff => 'Désactiver les alertes par e-mail';

  @override
  String get serverMailButton => 'Alertes par e-mail';

  @override
  String get serverMailTip =>
      'Recevoir un e-mail quand quelqu’un attaque ce serveur';

  @override
  String get serverMailBody =>
      'Le serveur vous écrit depuis votre propre boîte mail quand il bloque des codes erronés, quand le code de récupération est utilisé et quand quelqu’un devient administrateur.';

  @override
  String get serverMailAddress => 'Envoyer depuis';

  @override
  String get serverMailServer => 'Serveur de messagerie';

  @override
  String get serverMailUser => 'Nom d’utilisateur';

  @override
  String get serverMailPassword => 'Mot de passe';

  @override
  String get serverMailPasswordHint =>
      'Utilisez un mot de passe d’application de votre compte e-mail';

  @override
  String get serverMailPasswordKept => 'Laissez vide pour le garder';

  @override
  String get serverMailTo => 'Envoyer à';

  @override
  String serverMailSent(String to) {
    return 'E-mail de test envoyé à $to';
  }

  @override
  String serverMailLast(String when) {
    return 'Dernier e-mail : $when';
  }

  @override
  String serverMailFailed(String when) {
    return 'L’e-mail du $when n’a pas pu être envoyé. Un nouvel essai suivra.';
  }

  @override
  String get serverMailOff => 'Désactiver';

  @override
  String get serverMailErrRefused =>
      'Le serveur de messagerie a refusé ce mot de passe.';

  @override
  String get serverMailErrReach => 'Le serveur de messagerie est injoignable.';

  @override
  String get serverMailErrInsecure =>
      'Ce serveur de messagerie n’a pas de connexion sécurisée. Le mot de passe n’a pas été envoyé.';

  @override
  String get serverMailErrTo =>
      'Le serveur de messagerie a refusé une adresse dans « Envoyer à ».';

  @override
  String get serverMailErrPort =>
      'Utilisez le port 465, 587 ou 2525 pour le serveur de messagerie.';

  @override
  String get serverMailErrOld =>
      'Mettez d’abord le serveur à jour. Cette version ne peut pas envoyer d’e-mails.';

  @override
  String get insertDiagram => 'Diagramme';

  @override
  String get diagramSearch => 'Rechercher un diagramme';

  @override
  String get diagramNoMatch => 'Aucun diagramme correspondant.';

  @override
  String get diagramGroupShapes => 'Formes et flèches';

  @override
  String get diagramGroupComputing => 'Informatique';

  @override
  String get diagramGroupScience => 'Sciences et maths';

  @override
  String get diagramMindMap => 'Carte mentale';

  @override
  String get diagramMindMapWords =>
      'remue-méninges, idées, schéma heuristique, sujet';

  @override
  String get diagramOrgChart => 'Hiérarchie';

  @override
  String get diagramOrgChartWords => 'organisation, équipe, arbre, structure';

  @override
  String get diagramDecisionTree => 'Arbre de décision';

  @override
  String get diagramDecisionTreeWords =>
      'choix, options, probabilité, branches';

  @override
  String get diagramConceptMap => 'Carte conceptuelle';

  @override
  String get diagramConceptMapWords => 'idées, relations, liens';

  @override
  String get diagramFamilyTree => 'Arbre généalogique';

  @override
  String get diagramFamilyTreeWords => 'généalogie, ancêtres, famille, parents';

  @override
  String get diagramCycle => 'Cycle';

  @override
  String get diagramCycleWords => 'cercle, boucle, anneau, cycle de l’eau';

  @override
  String get diagramDatabase => 'Base de données';

  @override
  String get diagramDatabaseWords =>
      'ER, ERD, entité association, SQL, tables, schéma';

  @override
  String get diagramClasses => 'Classes';

  @override
  String get diagramClassesWords =>
      'UML, diagramme de classes, objet, héritage';

  @override
  String get diagramState => 'États';

  @override
  String get diagramStateWords => 'machine à états, automate, UML, transition';

  @override
  String get diagramNetwork => 'Réseau';

  @override
  String get diagramNetworkWords => 'serveur, routeur, internet, topologie';

  @override
  String get diagramFoodWeb => 'Réseau trophique';

  @override
  String get diagramFoodWebWords =>
      'chaîne alimentaire, écosystème, biologie, animaux';

  @override
  String get diagramFlowchartWords =>
      'logigramme, étapes, algorithme, processus, flux';

  @override
  String get flowEllipse => 'Ovale';

  @override
  String get flowEntity => 'Liste avec titre';

  @override
  String get flowHeadsMany => 'Un à plusieurs';

  @override
  String get flowTidy => 'Ranger';

  @override
  String get flowStepThrough => 'Pas à pas';

  @override
  String get flowWalkAgain => 'Recommencer';

  @override
  String get diagramGroupCharts => 'Graphiques';

  @override
  String get chartBar => 'Barres';

  @override
  String get chartBarWords =>
      'diagramme en barres, histogramme, colonnes, comparer';

  @override
  String get chartLine => 'Courbe';

  @override
  String get chartLineWords => 'graphique linéaire, ligne, tendance, évolution';

  @override
  String get chartPie => 'Secteurs';

  @override
  String get chartPieWords =>
      'camembert, diagramme circulaire, part, pourcentage';

  @override
  String get chartScatter => 'Nuage de points';

  @override
  String get chartScatterWords =>
      'dispersion, points, corrélation, régression, xy';

  @override
  String get chartStacked => 'Empilé';

  @override
  String get chartStackedWords => 'barres empilées, parties, total';

  @override
  String get chartArea => 'Aire';

  @override
  String get chartAreaWords => 'graphique en aires, évolution';

  @override
  String get chartHistogram => 'Histogramme';

  @override
  String get chartHistogramWords =>
      'fréquence, distribution, classes, statistiques';

  @override
  String get chartBox => 'Boîte à moustaches';

  @override
  String get chartBoxWords =>
      'médiane, quartiles, valeurs aberrantes, statistiques';

  @override
  String get chartRadar => 'Radar';

  @override
  String get chartRadarWords => 'toile d’araignée, compétences, comparer';

  @override
  String get chartHeatmap => 'Carte thermique';

  @override
  String get chartHeatmapWords => 'grille, matrice, intensité';

  @override
  String get chartTreemap => 'Treemap';

  @override
  String get chartTreemapWords => 'carte proportionnelle, tuiles, part, budget';

  @override
  String get chartSankey => 'Flux';

  @override
  String get chartSankeyWords => 'sankey, énergie, argent, de et vers';

  @override
  String get chartPyramid => 'Pyramide';

  @override
  String get chartPyramidWords => 'triangle, niveaux, couches, écologie';

  @override
  String get chartFunnel => 'Entonnoir';

  @override
  String get chartFunnelWords => 'étapes, conversion, ventes';

  @override
  String chartSeries(String n) {
    return 'Série $n';
  }

  @override
  String get chartKind => 'Type de graphique';

  @override
  String get chartNumbers => 'Chiffres';

  @override
  String get chartTitle => 'Titre';

  @override
  String get chartGoToTable => 'Aller au tableau';

  @override
  String get chartUnlink => 'Séparer du tableau';

  @override
  String get chartNothing => 'Pas encore de chiffres';

  @override
  String a11yChart(String kind, String data) {
    return 'Graphique $kind : $data';
  }

  @override
  String get flowWords => 'Texte';

  @override
  String get flowFrame => 'Cadre';

  @override
  String get diagramNotRead => 'Une partie de ce texte Mermaid est illisible.';

  @override
  String get serverOffsiteKindGoogle => 'Google Drive';

  @override
  String get serverOffsiteKindOneDrive => 'OneDrive';

  @override
  String get serverOffsiteDriveHint =>
      'Le serveur n’accède qu’aux copies qu’il y dépose';

  @override
  String get serverOffsiteSignIn => 'Se connecter';

  @override
  String get serverOffsiteSignInAgain => 'Se reconnecter';

  @override
  String serverOffsiteCodeHow(String site) {
    return 'Saisissez ce code sur $site, sur n’importe quel appareil.';
  }

  @override
  String get serverOffsiteOpenPage => 'Ouvrir la page';

  @override
  String get serverOffsiteWaiting => 'En attente de la connexion…';

  @override
  String get serverOffsiteErrDeclined =>
      'La connexion n’a pas été terminée. Réessayez.';

  @override
  String get serverOffsiteErrFull =>
      'Il n’y a plus de place là-bas pour une copie. Libérez de l’espace, puis relancez la copie.';

  @override
  String get serverOffsiteErrSignIn =>
      'Le serveur n’y est plus connecté. Rien n’est copié.';

  @override
  String get serverOffsiteTrying =>
      'La copie a été interrompue. Elle reprend d’elle-même.';

  @override
  String get serverRollbackRunning =>
      'Retour en arrière en cours. Cela peut prendre quelques minutes.';

  @override
  String get serverRollbackBack =>
      'Les personnes et appareils retirés depuis retrouvent leur accès. Vérifiez-les ensuite.';

  @override
  String serverActRollback(String who) {
    return '$who a ramené le serveur à un moment antérieur';
  }

  @override
  String get serverActRollbackFailed =>
      'Le retour à un moment antérieur a échoué';

  @override
  String get serverActRollbackKept =>
      'Les accès retirés depuis restent retirés';

  @override
  String get serverErrNoAdminThen =>
      'Aucun admin de cette époque ne peut se connecter maintenant. Utilisez le code de récupération.';

  @override
  String get serverErrPutAside =>
      'Ce moment précède la dernière restauration et ne peut pas être utilisé maintenant. Annulez d’abord le dernier retour en arrière ou utilisez la commande de restauration sur le serveur.';

  @override
  String serverActOffsite(String who) {
    return '$who a changé l’endroit où le serveur est copié';
  }

  @override
  String get serverActOffsiteFailed => 'Une copie ailleurs a échoué';

  @override
  String get serverApprovalOffsiteOff => 'Arrêter de copier ailleurs';

  @override
  String get flowLineThick => 'Épais';

  @override
  String get flowLineDotted => 'Pointillé';

  @override
  String get flowHeadsOne => 'Un à un';

  @override
  String get kmFlowLook => 'Changer sa forme, son trait ou sa couleur';

  @override
  String get kmFlowGo => 'Aller à la forme ou flèche suivante';

  @override
  String get kmFlowWords => 'Entrer dans son texte';

  @override
  String get kmFlowBack => 'Retirer une nouvelle forme vide';

  @override
  String get kmFlowJoin => 'La relier à une forme existante';

  @override
  String get flowMakeCards => 'Créer des fiches';

  @override
  String get flowNoCards => 'Retirer les fiches';

  @override
  String get diagramGroupPlans => 'Plans';

  @override
  String get diagramGroupComparing => 'Comparer';

  @override
  String get diagramProcess => 'Processus';

  @override
  String get diagramProcessWords => 'couloirs, qui fait quoi, métier, BPMN';

  @override
  String get diagramTimeline => 'Frise chronologique';

  @override
  String get diagramTimelineWords =>
      'histoire, événements, dates, chronologie, années';

  @override
  String get chartGantt => 'Gantt';

  @override
  String get chartGanttWords => 'planning, projet, tâches, échéances';

  @override
  String get diagramCriticalPath => 'Chemin critique';

  @override
  String get diagramCriticalPathWords =>
      'CPM, PERT, réseau de projet, dépendances, plus long chemin';

  @override
  String get diagramJourney => 'Parcours';

  @override
  String get diagramJourneyWords =>
      'parcours client, parcours utilisateur, expérience, humeur, émotions';

  @override
  String get diagramVenn => 'Venn';

  @override
  String get diagramVennWords =>
      'ensembles, chevauchement, cercles, en commun, union, intersection';

  @override
  String get diagramQuadrant => 'Quadrants';

  @override
  String get diagramQuadrantWords =>
      'matrice, urgent important, priorités, effort impact';

  @override
  String get diagramSwot => 'SWOT';

  @override
  String get diagramSwotWords =>
      'FFOM, forces, faiblesses, opportunités, menaces, analyse';

  @override
  String get swotStrengths => 'Forces';

  @override
  String get swotWeaknesses => 'Faiblesses';

  @override
  String get swotOpportunities => 'Opportunités';

  @override
  String get swotThreats => 'Menaces';

  @override
  String get diagramFishbone => 'Arête de poisson';

  @override
  String get diagramFishboneWords =>
      'Ishikawa, cause et effet, cause racine, problème';

  @override
  String get diagramSequence => 'Séquence';

  @override
  String get diagramSequenceWords =>
      'UML, messages, ligne de vie, protocole, appels';

  @override
  String get diagramSystem => 'Système';

  @override
  String get diagramSystemWords =>
      'architecture, C4, composants, services, cloud';

  @override
  String get diagramLogicGates => 'Portes logiques';

  @override
  String get diagramLogicGatesWords =>
      'ET, OU, NON, numérique, booléen, électronique';

  @override
  String get diagramGit => 'Git';

  @override
  String get diagramGitWords =>
      'branches, commits, fusion, gestion de versions';

  @override
  String get diagramCircuit => 'Circuit';

  @override
  String get diagramCircuitWords =>
      'électricité, résistance, pile, lampe, interrupteur, physique';

  @override
  String get diagramForces => 'Forces';

  @override
  String get diagramForcesWords =>
      'bilan des forces, physique, gravité, frottement, vecteurs';

  @override
  String get diagramRays => 'Rayons';

  @override
  String get diagramRaysWords =>
      'lumière, lentille, optique, foyer, image, physique';

  @override
  String get diagramEnergyLevels => 'Niveaux d’énergie';

  @override
  String get diagramEnergyLevelsWords =>
      'électrons, atome, photon, émission, spectre, chimie';

  @override
  String get diagramPedigree => 'Arbre génétique';

  @override
  String get diagramPedigreeWords =>
      'génétique, hérédité, caractère, biologie, générations';

  @override
  String get diagramPunnett => 'Punnett';

  @override
  String get diagramPunnettWords =>
      'échiquier, génétique, allèles, croisement, dominant, récessif, biologie';

  @override
  String get diagramNumberLine => 'Droite graduée';

  @override
  String get diagramNumberLineWords => 'maths, inégalité, intervalle, entiers';

  @override
  String get flowRun => 'Exécuter';

  @override
  String get flowRunOn => 'Exécuter jusqu’à la fin';

  @override
  String get flowCodeToPage => 'Ajouter à la page';

  @override
  String flowNoValue(String name) {
    return '$name n’a pas encore de valeur';
  }

  @override
  String get flowCantWork => 'Impossible à calculer';

  @override
  String flowStillGoing(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Toujours en cours après $countString étapes';
  }

  @override
  String get serverCodeOpenFile => 'Ouvrir un fichier enregistré';

  @override
  String get serverCodeFileNone => 'Ce fichier ne contient aucun code.';

  @override
  String get serverBackupKeyFile => 'Clé de sauvegarde Openote';

  @override
  String get deviceBrowser => 'Un navigateur';

  @override
  String get barPenThinner => 'Plus fin';

  @override
  String get barPenThicker => 'Plus épais';

  @override
  String addDeviceAccount(String signIn) {
    return 'Ou, une fois votre compte lié, choisissez $signIn là-bas au lieu de saisir le code.';
  }

  @override
  String get deviceMineOther => 'Votre autre appareil';

  @override
  String viewerAskTitle(String what) {
    return 'Demander à voir « $what »';
  }

  @override
  String get viewerYourName => 'Votre nom';

  @override
  String viewerAsk(String owner) {
    return 'Demander à $owner';
  }

  @override
  String get viewerAskOwner => 'le propriétaire';

  @override
  String viewerWaitingTitle(String owner) {
    return 'En attente de $owner';
  }

  @override
  String get viewerWaitingBody =>
      'Le propriétaire a été prévenu. Cette page ouvre le carnet toute seule dès que vous êtes accepté.';

  @override
  String get viewerDeclined => 'Vous n’avez pas été accepté.';

  @override
  String get viewerClosed =>
      'Ce lien ne s’ouvre pas sur le web. Demandez au propriétaire, ou ouvrez-le dans Openote.';

  @override
  String get viewerOffline =>
      'Impossible de joindre le serveur. Vérifiez votre connexion et réessayez.';

  @override
  String get viewerTryAgain => 'Réessayer';

  @override
  String get shareWebTitle => 'Ouvrir aussi dans un navigateur';

  @override
  String get shareWebOn =>
      'Les personnes acceptées peuvent le lire dans un navigateur, sans le modifier.';

  @override
  String get shareWebOff => 'Désactivé. Seule l’appli Openote l’ouvre.';

  @override
  String get viewerRemember => 'Se souvenir de ce navigateur';

  @override
  String get viewerRememberHint =>
      'Laissez cette case décochée sur un ordinateur partagé.';

  @override
  String get viewerNothing =>
      'Rien n’est encore ouvert sur le web pour vous. Demandez au propriétaire.';

  @override
  String get viewerSignInTitle => 'Connectez-vous pour lire vos carnets';

  @override
  String get serverDevicesSelfAdd =>
      'Autoriser l’ajout de ses propres appareils';

  @override
  String get serverDevicesSelfAddHint =>
      'Désactivé, seul un administrateur peut connecter une personne sur un nouvel appareil.';

  @override
  String get serverTogetherTitle =>
      'Comment les membres travaillent-ils ensemble ?';

  @override
  String get serverApart => 'Séparément';

  @override
  String get serverApartHint =>
      'Chaque membre voit son propre travail. Les responsables voient tout';

  @override
  String get serverTogether => 'Ensemble';

  @override
  String get serverTogetherHint =>
      'Les membres voient le travail des autres et peuvent partager des liens';

  @override
  String get addrErrBad =>
      'Utilisez des lettres, des chiffres et des tirets, avec un point entre les parties. Quatre parties au plus.';

  @override
  String get addrDeepTunnel =>
      'Le certificat gratuit de Cloudflare couvre une partie avant le domaine, comme notes.example.com. Davantage de parties demandent un certificat payant de Cloudflare. Utilisez une seule partie, ou mettez d’abord ce certificat en place.';

  @override
  String get addrNoDomains =>
      'Pour utiliser votre propre domaine, refaites le jeton avec Ouvrir Cloudflare, afin qu’il voie vos domaines.';

  @override
  String addrTakenTry(String address) {
    return 'Cette adresse est déjà utilisée par un élément de ce compte. Rien n’a été modifié. Essayez $address.';
  }

  @override
  String get addDeviceHow =>
      'Sur le nouvel appareil, choisissez Ajouter un carnet, puis Rejoindre avec un code ou un lien, et saisissez ceci.';

  @override
  String get addDeviceOnlyYours =>
      'Seulement pour un de vos appareils. Ne le lisez et ne l’envoyez à personne.';

  @override
  String get addDeviceWaiting => 'En attente de l’appareil';

  @override
  String get addDeviceGone =>
      'Ce code ne fonctionne plus. Il a expiré ou a été mal saisi trois fois.';

  @override
  String get addDeviceIsYours => 'Est-ce votre appareil ?';

  @override
  String addDeviceActs(String server) {
    return 'Il agira en votre nom sur « $server ».';
  }

  @override
  String addDeviceActsAdmin(String server) {
    return 'Il agira en votre nom sur « $server », y compris comme administrateur.';
  }

  @override
  String get addDeviceAsked =>
      'Quelqu’un vous a demandé le code ? Choisissez Pas à moi.';

  @override
  String get addDeviceMine => 'C’est le mien';

  @override
  String get addDeviceNotMine => 'Pas à moi';

  @override
  String addDeviceDone(String device) {
    return '« $device » est à vous';
  }

  @override
  String addDeviceDoneBody(String server) {
    return 'Vos carnets sur « $server » y arrivent.';
  }

  @override
  String get addDeviceOthers => 'L’ajouter à vos autres serveurs';

  @override
  String get addDeviceOffered => 'Rejoindra quand Openote y sera ouvert';

  @override
  String joinAreYou(String name) {
    return 'Êtes-vous $name ?';
  }

  @override
  String joinPersonsDevice(String name) {
    return 'Appareil de $name';
  }

  @override
  String joinActsAs(String name, String server) {
    return 'Cet appareil agira au nom de $name sur « $server », avec tous les carnets de $name qui s’y trouvent.';
  }

  @override
  String get joinSomeoneElses =>
      'Vous voulez le carnet de quelqu’un d’autre ? Demandez-lui plutôt de le partager.';

  @override
  String joinIAm(String name) {
    return 'Je suis $name';
  }

  @override
  String joinWaitTitle(String device) {
    return 'En attente de « $device »';
  }

  @override
  String joinWaitBody(String device) {
    return 'Choisissez C’est le mien sur « $device ».';
  }

  @override
  String joinNotYours(String device) {
    return '« $device » n’a pas accepté. Obtenez-y un nouveau code et réessayez.';
  }

  @override
  String get serverErrWrongCode =>
      'Ce code n’a pas fonctionné. Vérifiez-le sur votre autre appareil et réessayez.';

  @override
  String get serverErrSignedIn =>
      'Cet appareil est déjà sur ce serveur au nom de quelqu’un d’autre.';

  @override
  String get serverErrDevicesOff =>
      'L’ajout d’appareils est désactivé sur ce serveur. Demandez à un administrateur.';

  @override
  String get serverCodeShort =>
      'Encore un caractère. Si votre code ressemble à ABCD-EFGH, saisissez aussi le tiret.';

  @override
  String get yourDevicesHint =>
      'Ajoutez-en un ou retirez-en un que vous n’utilisez plus';

  @override
  String yourDevicesAddedBy(String device) {
    return 'ajouté par $device';
  }

  @override
  String get yourDevicesEmpty =>
      'Vos appareils partagent les carnets par un serveur. Configurez-en un ou rejoignez-en un, puis ajoutez ici vos autres appareils.';

  @override
  String get yourDevicesAlso => 'Aussi sur vos autres appareils';

  @override
  String yourDevicesOn(String devices) {
    return 'Sur $devices';
  }

  @override
  String yourDevicesAllow(String devices) {
    return 'Ouvrez Openote sur $devices et choisissez Autoriser';
  }

  @override
  String get yourDevicesJoining => 'Connexion en cours';

  @override
  String get yourDevicesRefused => 'Votre autre appareil a choisi Plus tard';

  @override
  String get yourDevicesNotThere => 'Votre autre appareil n’y est plus';

  @override
  String get yourDevicesOff =>
      'L’ajout d’appareils y est désactivé. Demandez à un administrateur';

  @override
  String get yourDevicesSignedOut =>
      'Cet appareil a été déconnecté. Ajoutez-le d’abord avec un code';

  @override
  String get yourDevicesFailed => 'Impossible de le rejoindre';

  @override
  String yourDevicesElse(String name) {
    return 'Cet appareil y est en tant que $name, pas comme sur votre autre appareil';
  }

  @override
  String get yourDevicesRemove => 'Retirer l’appareil';

  @override
  String yourDevicesAddTo(String server) {
    return 'Ajouter à « $server »';
  }

  @override
  String yourDevicesSignOut(String server) {
    return 'Déconnecter de « $server »';
  }

  @override
  String yourDevicesSignOutTitle(String device, String server) {
    return 'Déconnecter « $device » de « $server » ?';
  }

  @override
  String yourDevicesMenu(String device) {
    return 'Plus pour « $device »';
  }

  @override
  String yourDevicesRemoveTitle(String device) {
    return 'Retirer « $device » ?';
  }

  @override
  String yourDevicesRemoveBody(String servers) {
    return 'Il est déconnecté de $servers et ne peut plus rien rejoindre en votre nom.';
  }

  @override
  String get yourDevicesRemoveNotes =>
      'Les notes déjà présentes y restent. S’il a été volé, changez les mots de passe que vous y utilisiez.';

  @override
  String yourDevicesRemoveAlso(String device) {
    return 'Retirer aussi « $device », qu’il a ajouté';
  }

  @override
  String yourDevicesRemoved(String device) {
    return '« $device » est retiré';
  }

  @override
  String get yourDevicesOut => 'Déconnecté';

  @override
  String get yourDevicesAway => 'Injoignable. Openote continue d’essayer';

  @override
  String get yourDevicesNotHere =>
      'Cet appareil n’y est pas. Demandez à l’administrateur de déconnecter l’autre';

  @override
  String get yourDevicesHide => 'Masquer à mes autres appareils';

  @override
  String get yourDevicesHideHint =>
      'Activé, ils ne savent pas que vous êtes sur ce serveur.';

  @override
  String ownAskTitle(String device, String server) {
    return 'Laisser « $device » rejoindre « $server » ?';
  }

  @override
  String ownAskBody(String name) {
    return 'Votre appareil. Il rejoint en votre nom, $name.';
  }

  @override
  String ownAskReplaces(String device) {
    return 'Vous y avez atteint votre limite d’appareils : « $device » sera déconnecté. Choisissez encore Autoriser si cela convient.';
  }

  @override
  String ownAskAway(String servers) {
    return 'Openote doit d’abord vérifier auprès de $servers, mais ne peut pas le joindre. Réessayez plus tard.';
  }

  @override
  String get ownAllow => 'Autoriser';

  @override
  String ownOfferTitle(String devices, String server) {
    return '$devices est aussi sur « $server »';
  }

  @override
  String get ownOfferBody => 'Le rejoindre aussi sur cet appareil ?';

  @override
  String ownAddedTitle(String device) {
    return '« $device » a été ajouté à vos appareils';
  }

  @override
  String get ownAddedBody => 'Si ce n’était pas vous, choisissez Pas à moi.';

  @override
  String ownJoinedTitle(String server) {
    return 'Cet appareil a rejoint « $server »';
  }

  @override
  String deviceLineYours(String a, String b) {
    return '« $a » et « $b » sont à vous';
  }

  @override
  String deviceLineAsking(String a, String b) {
    return '« $a » et « $b », pas encore tous deux à vous';
  }

  @override
  String get yourDevice => 'Votre appareil';

  @override
  String get handoutSectionName => 'Documents reçus';

  @override
  String get navMenuHandOut => 'Distribuer';

  @override
  String get handoutTitle => 'Distribuer cette page';

  @override
  String get handoutWho => 'Qui reçoit une copie';

  @override
  String get handoutEveryone => 'Toute l’équipe';

  @override
  String get handoutChosen => 'Membres choisis';

  @override
  String get handoutHandIn => 'Les membres peuvent le rendre';

  @override
  String get handoutLock => 'Verrouiller une copie une fois rendue';

  @override
  String get handoutDone =>
      'Distribué. L’appareil de chaque membre récupère sa propre copie.';

  @override
  String get navMenuHandIn => 'Rendre';

  @override
  String get handoutsHeading => 'Documents distribués';

  @override
  String get handoutStateWaiting => 'En attente de leur appareil';

  @override
  String get handoutStateNotStarted => 'Pas commencé';

  @override
  String get handoutStateWorking => 'En cours';

  @override
  String get handoutStateHandedIn => 'Rendu';

  @override
  String get handoutStateChanged => 'Modifié depuis le rendu';

  @override
  String get handoutStateReturned => 'Rendu au membre';

  @override
  String get handoutReturn => 'Renvoyer';

  @override
  String get handoutUpdateCopies => 'Mettre à jour les copies';

  @override
  String get handoutStop => 'Arrêter la distribution';

  @override
  String get handoutUpdateNote =>
      'Seuls les membres qui n’ont pas commencé reçoivent la nouvelle version.';

  @override
  String handoutProgress(int done, int total) {
    return '$done sur $total rendus';
  }

  @override
  String get serverSignInOrgs =>
      'Organisations qui rejoignent en se connectant';

  @override
  String get serverSignInOrgsHelp =>
      'Les personnes de ces organisations rejoignent comme membres dès qu’elles se connectent avec Microsoft.';

  @override
  String get serverSignInOrgsAdd => 'Ajouter mon organisation';

  @override
  String get viewerOpenApp => 'Ouvrir dans Openote';

  @override
  String get viewerGetApp => 'Télécharger Openote';

  @override
  String get serverNoViewer =>
      'Ce serveur ne peut pas encore afficher les carnets dans un navigateur.';

  @override
  String get serverAddViewer => 'Ajouter la vue web';

  @override
  String get serverAddViewerTip =>
      'Met la vue web sur ce serveur avec le même compte Cloudflare. Les carnets et les personnes restent.';

  @override
  String get handoutReview => 'Examiner';

  @override
  String get handoutAfterHandIn => 'fait après le rendu';

  @override
  String get handoutNotOnDevice =>
      'Cette copie n’est pas encore sur cet appareil.';

  @override
  String get handoutNothingLater =>
      'Rien n’a été ajouté ni modifié depuis le rendu.';

  @override
  String get handoutAdded => 'Ajouté';

  @override
  String get handoutEdited => 'Modifié';

  @override
  String get handoutShowOnPage => 'Afficher sur la page';

  @override
  String serverWaitingStrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes attendent de rejoindre',
      one: '1 personne attend de rejoindre',
    );
    return '$_temp0';
  }

  @override
  String get serverWaitingOpen => 'Voir qui';

  @override
  String get handoutLateMark => 'Après le rendu';

  @override
  String get handoutEditedLate => 'Modifié après le rendu';

  @override
  String get handoutWasLabel => 'Rendu';

  @override
  String get handoutNowLabel => 'Maintenant';

  @override
  String get handoutNowGone => 'N’est plus sur la page';

  @override
  String get serverSignInOrganisation => 'Se connecter avec votre organisation';

  @override
  String get serverSignInCustomTitle => 'La connexion de votre organisation';

  @override
  String get serverSignInCustomHint =>
      'Pour Okta, Keycloak, une université et d’autres';

  @override
  String get serverSignInCustomHelp =>
      'Pour Okta, Keycloak, une université ou toute autre connexion OpenID Connect. La personne qui la gère y enregistre Openote comme client public avec PKCE et l’adresse de redirection http://localhost (n’importe quel port). Les personnes des domaines ci-dessous rejoignent en tant que membres dès qu’elles se connectent.';

  @override
  String get serverSignInIssuer => 'Adresse de connexion';

  @override
  String get serverSignInCustomClient => 'ID client enregistré pour Openote';

  @override
  String get serverSignInCustomDomains =>
      'Domaines e-mail autorisés à rejoindre';

  @override
  String get shareCopyCode => 'Copier le code';

  @override
  String get shareCopyLink => 'Copier le lien';

  @override
  String get shareCopyInvite => 'Copier l’invitation';

  @override
  String get shareCodeCopied => 'Code copié';

  @override
  String get shareInviteCopied => 'Invitation copiée';

  @override
  String get shareWebOnOpen =>
      'Toute personne ayant le lien peut le lire dans un navigateur. Elle ne peut pas le modifier.';

  @override
  String get partBox => 'Boîte';

  @override
  String get partRounded => 'Boîte arrondie';

  @override
  String get partCircle => 'Cercle';

  @override
  String get partDiamond => 'Losange';

  @override
  String get partCell => 'Pile';

  @override
  String get partBattery => 'Batterie';

  @override
  String get partAc => 'Source alternative';

  @override
  String get partSwitchOpen => 'Interrupteur ouvert';

  @override
  String get partSwitchClosed => 'Interrupteur fermé';

  @override
  String get partResistor => 'Résistance';

  @override
  String get partResistorZigzag => 'Résistance (zigzag)';

  @override
  String get partVariableResistor => 'Résistance variable';

  @override
  String get partThermistor => 'Thermistance';

  @override
  String get partLdr => 'Photorésistance';

  @override
  String get partLamp => 'Lampe';

  @override
  String get partDiode => 'Diode';

  @override
  String get partLed => 'LED';

  @override
  String get partCapacitor => 'Condensateur';

  @override
  String get partInductor => 'Bobine';

  @override
  String get partFuse => 'Fusible';

  @override
  String get partMotor => 'Moteur';

  @override
  String get partAmmeter => 'Ampèremètre';

  @override
  String get partVoltmeter => 'Voltmètre';

  @override
  String get partGround => 'Terre';

  @override
  String get partJunction => 'Nœud';

  @override
  String get partAnd => 'ET';

  @override
  String get partOr => 'OU';

  @override
  String get partNot => 'NON';

  @override
  String get partNand => 'NON-ET';

  @override
  String get partNor => 'NON-OU';

  @override
  String get partXor => 'OU exclusif';

  @override
  String get partXnor => 'NON-OU exclusif';

  @override
  String get partConvexLens => 'Lentille convexe';

  @override
  String get partConcaveLens => 'Lentille concave';

  @override
  String get partConcaveMirror => 'Miroir concave';

  @override
  String get partConvexMirror => 'Miroir convexe';

  @override
  String get partPlaneMirror => 'Miroir plan';

  @override
  String get partMale => 'Homme';

  @override
  String get partMaleCarrier => 'Homme, porteur';

  @override
  String get partMaleHas => 'Homme, atteint';

  @override
  String get partFemale => 'Femme';

  @override
  String get partFemaleCarrier => 'Femme, porteuse';

  @override
  String get partFemaleHas => 'Femme, atteinte';

  @override
  String get partPointIn => 'Inclus';

  @override
  String get partPointOut => 'Exclu';

  @override
  String get partCommit => 'Commit';

  @override
  String get partMerge => 'Fusion';

  @override
  String get partStateStart => 'Début';

  @override
  String get partStateEnd => 'Fin';

  @override
  String get partPerson => 'Personne';

  @override
  String get partComputer => 'Ordinateur de bureau';

  @override
  String get partLaptop => 'Portable';

  @override
  String get partPhone => 'Téléphone';

  @override
  String get partPrinter => 'Imprimante';

  @override
  String get partServer => 'Serveur';

  @override
  String get partRouter => 'Routeur';

  @override
  String get partSwitch => 'Commutateur';

  @override
  String get partFirewall => 'Pare-feu';

  @override
  String get partCloud => 'Nuage';

  @override
  String get flowTurn => 'Tourner';

  @override
  String get flowMoveAll => 'Déplacer tout le diagramme';

  @override
  String get logicTable => 'Table de vérité';

  @override
  String get chartAxisUp => 'Axe vertical';

  @override
  String get chartAxisAcross => 'Axe horizontal';

  @override
  String get serverRecoverUse => 'Utiliser un code de récupération';

  @override
  String get serverRecoverBody =>
      'Retrouvez l’accès à un serveur quand aucun de vos appareils n’y arrive. Openote connecte cet appareil et le serveur vous donne un nouveau code de récupération. L’ancien ne fonctionne plus.';

  @override
  String get serverRecoverGo => 'Retrouver l’accès';

  @override
  String get serverRecoveryNewBody =>
      'Ce nouveau code de récupération remplace l’ancien. L’ancien ne fonctionne plus. Gardez-le en lieu sûr et loin de cet appareil.';

  @override
  String get serverErrRecoveryCode =>
      'Ce code de récupération n’est pas le bon. Vérifiez chaque caractère.';

  @override
  String get serverNotFinished => 'Pas terminé';

  @override
  String get serverContinue => 'Continuer';

  @override
  String get serverNotFinishedRemove => 'Retirer';

  @override
  String get serverNotFinishedRemoveTitle => 'Retirer ce serveur de la liste ?';

  @override
  String get serverNotFinishedRemoveBody =>
      'Ce qui a déjà été créé dans votre compte d’hébergement y reste. Openote oublie seulement qu’il a commencé celui-ci.';

  @override
  String get serverNotFinishedLost =>
      'Cette configuration ne peut pas continuer depuis cet appareil. Ses codes n’ont pas été conservés. Utilisez le code de récupération du fichier enregistré. Si la configuration n’est jamais allée aussi loin, le serveur est vide. Ce qui est déjà créé dans votre compte d’hébergement y reste.';

  @override
  String get markingTitle => 'Notation';

  @override
  String get markingFull => 'Tout';

  @override
  String get markingHalf => 'Moitié';

  @override
  String get markingNone => 'Aucun';

  @override
  String get markingTotal => 'Total';

  @override
  String get markingSend => 'Envoyer';

  @override
  String get markingSent => 'Envoyé';

  @override
  String get markingDraft => 'Brouillon';

  @override
  String get markingQuestion => 'Question';

  @override
  String get markingOutOf => 'sur';

  @override
  String get markingMarks => 'Points';

  @override
  String get markingWorth => 'Valeur';

  @override
  String get markingWorthRemove => 'Retirer la valeur';

  @override
  String get markingSendAll => 'Tout envoyer';

  @override
  String get markingBack => 'Vos notes et commentaires sont arrivés';

  @override
  String get markingNotSent => 'Pas encore envoyé';

  @override
  String get markingShow => 'Afficher';

  @override
  String get feedbackTitle => 'Commentaires';

  @override
  String get feedbackEmpty => 'Pas encore de commentaires sur cette page.';

  @override
  String get feedbackNote => 'Note';

  @override
  String get feedbackAdd => 'Ajouter';

  @override
  String get feedbackWords => 'Mots';

  @override
  String get feedbackInstead => 'À la place';

  @override
  String get feedbackUse => 'Utiliser';

  @override
  String get feedbackUsed => 'Utilisé';

  @override
  String get feedbackOpen => 'Ouvert';

  @override
  String get feedbackResubmit => 'Soumettre à nouveau';

  @override
  String get decisionPending => 'En attente';

  @override
  String get decisionApproved => 'Approuvé';

  @override
  String get decisionChanges => 'Modifications requises';

  @override
  String get decisionRejected => 'Refusé';

  @override
  String get handoutShownAsHandedIn =>
      'Affichée telle que remise. Elle ne peut pas être modifiée ici.';

  @override
  String get markingNext => 'Suivant';

  @override
  String get markingOf => 'sur';

  @override
  String get feedbackDone => 'Fait';

  @override
  String get markingWaiting => 'En attente d’envoi';

  @override
  String get viewerMissingTitle => 'La vue web n’a pas pu être récupérée';

  @override
  String get viewerMissingBody =>
      'Sans elle, les liens de partage ne peuvent pas s’ouvrir dans un navigateur. Vous pourrez l’ajouter plus tard depuis Serveur. Continuer sans elle ?';

  @override
  String get viewerMissingGoOn => 'Continuer sans elle';

  @override
  String get cfSignOut => 'Se déconnecter';

  @override
  String get cfErrNoBrowser =>
      'Openote n’a pas pu ouvrir de navigateur sur cet appareil. Configurez et mettez à jour les serveurs depuis un ordinateur.';

  @override
  String get serverErrBroken =>
      'Le serveur a eu un problème et n’a pas répondu correctement. Réessayez plus tard.';

  @override
  String serverErrDetails(String said) {
    return 'Détails : $said';
  }

  @override
  String get serverUpdatesCheckFailed =>
      'Le serveur n’a pas pu chercher une version plus récente. Réessayez plus tard.';

  @override
  String get shareWebNoViewer =>
      'Ce serveur n’a pas encore la vue web, donc ces liens ne s’ouvrent que dans Openote.';

  @override
  String viewerOpenTitle(String what) {
    return 'Ouvrir « $what »';
  }

  @override
  String get viewerOpen => 'Ouvrir';

  @override
  String shareWatching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes l’ont ouvert dans un navigateur',
      one: '1 personne l’a ouvert dans un navigateur',
    );
    return '$_temp0';
  }

  @override
  String get shareNoLink => 'Pas encore de lien';

  @override
  String get shareMakeLink => 'Créer un lien';

  @override
  String get shareAnyoneWithLink => 'Toute personne avec le lien peut';

  @override
  String get shareMoreOptions => 'Plus d’options';

  @override
  String get shareFewerOptions => 'Moins d’options';

  @override
  String get shareReadOut => 'Code à lire à voix haute';

  @override
  String get shareAddPeople => 'Ajouter des personnes par nom ou e-mail';

  @override
  String get shareFindNone =>
      'Personne sur ce serveur ne correspond. Ils peuvent rejoindre avec le lien.';

  @override
  String get shareAdd => 'Ajouter';

  @override
  String shareAddedToast(String name) {
    return '$name ajouté(e)';
  }

  @override
  String get serverNewShared => 'Nouveau';

  @override
  String serverSharedBy(String name) {
    return 'Partagé par $name';
  }

  @override
  String get shareFindOld =>
      'Ce serveur doit être mis à jour pour trouver des personnes. Mettez-le à jour dans Serveurs.';

  @override
  String get shareAddAs => 'Ajouter comme';

  @override
  String get arrowManyToMany => 'Plusieurs à plusieurs';

  @override
  String get arrowExactlyOne => 'Exactement un';

  @override
  String get arrowZeroOrOne => 'Zéro ou un';

  @override
  String get arrowOneOrMany => 'Un ou plusieurs';

  @override
  String get arrowZeroOrMany => 'Zéro ou plusieurs';

  @override
  String get arrowStart => 'Début';

  @override
  String get arrowEnd => 'Fin';

  @override
  String get arrowSwap => 'Inverser les bouts';

  @override
  String get arrowInheritance => 'Héritage';

  @override
  String get arrowRealisation => 'Réalisation';

  @override
  String get arrowAssociation => 'Association';

  @override
  String get arrowDirected => 'Association dirigée';

  @override
  String get arrowDependency => 'Dépendance';

  @override
  String get arrowAggregation => 'Agrégation';

  @override
  String get arrowComposition => 'Composition';

  @override
  String get arrowCall => 'Appel';

  @override
  String get arrowSignal => 'Signal';

  @override
  String get arrowReply => 'Réponse';

  @override
  String get arrowLost => 'Message perdu';

  @override
  String get arrowMessage => 'Message';

  @override
  String get arrowDot => 'Point';

  @override
  String get partPointOn => 'Continue sans fin';

  @override
  String get numberLineStep => 'Pas';

  @override
  String get layoutStartWith => 'Commencer avec';

  @override
  String get layoutBlank => 'Vide';

  @override
  String get layoutBlankLine => 'Une section vide';

  @override
  String get layoutClass => 'Classe';

  @override
  String get layoutProject => 'Projet';

  @override
  String get layoutSecLessons => 'Leçons';

  @override
  String get layoutSecHomework => 'Devoirs';

  @override
  String get layoutSecRevision => 'Révisions';

  @override
  String get layoutSecNotes => 'Notes';

  @override
  String get layoutSecTasks => 'Tâches';

  @override
  String get layoutSecDecisions => 'Décisions';

  @override
  String get layoutClassTeamLine =>
      'Chaque membre a son propre « Mon travail »';

  @override
  String get layoutProjectTeamLine => 'Tout le monde travaille ensemble';

  @override
  String get layoutBlankTeamLine => 'Comme d’habitude sur ce serveur';

  @override
  String get classFoundTitle => 'Bloc-notes de classe';

  @override
  String get classFoundParts =>
      'Trouvé : bibliothèque de contenu · espace de collaboration · enseignants seulement';

  @override
  String classFoundStudents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dossiers d’élèves',
      one: '1 dossier d’élève',
      zero: 'Aucun dossier d’élève',
    );
    return '$_temp0';
  }

  @override
  String get classFoundNote =>
      'Il arrive en un seul carnet. Les dossiers d’élèves restent des groupes.';

  @override
  String get teamLeadsOnly => 'Responsables seulement';

  @override
  String get sendClassTitle => 'Envoyer à une équipe';

  @override
  String get sendClassTeam => 'Équipe';

  @override
  String get sendClassNotJoined => 'Pas encore inscrit';

  @override
  String get sendClassSend => 'Envoyer';

  @override
  String get sendClassWorking => 'Envoi en cours';

  @override
  String get sendClassDone => 'Envoyé';

  @override
  String get sendClassStopped => 'Arrêté. Renvoyez pour continuer.';

  @override
  String get sendClassNote =>
      'Seul cet élève et les responsables voient son travail.';

  @override
  String get layoutSaveTitle => 'Enregistrer comme modèle';

  @override
  String get layoutForEveryone => 'Pour tout le monde';

  @override
  String get layoutNameHint => 'Nom du modèle';

  @override
  String get layoutSaveButton => 'Enregistrer';

  @override
  String get rayMeasures => 'Mesures';

  @override
  String get rayReal => 'Réelle';

  @override
  String get rayVirtual => 'Virtuelle';

  @override
  String get panelMove => 'Déplacer';

  @override
  String get panelEdgeLeft => 'Gauche';

  @override
  String get panelEdgeRight => 'Droite';

  @override
  String get panelEdgeBottom => 'Bas';

  @override
  String get viewerZoomIn => 'Zoom avant';

  @override
  String get viewerZoomOut => 'Zoom arrière';

  @override
  String get viewerPrevious => 'Précédent';

  @override
  String get partGateIn => 'Entrée';

  @override
  String get partGateOut => 'Sortie';

  @override
  String get nbNameLabel => 'Nom';

  @override
  String get importNotebookTitle => 'Importer un carnet';

  @override
  String get importWhere => 'Où se trouve-t-il ?';

  @override
  String get importFromApp => 'D’une autre application';

  @override
  String get importFromOpenote => 'D’Openote';

  @override
  String get importOneNoteLine =>
      'Collez un lien, utilisez un fichier exporté ou connectez-vous.';

  @override
  String get importMarkdownLine => 'Des notes que vous gardez en fichiers .md.';

  @override
  String get importFolderLine =>
      'Un dossier de carnet sur cet appareil ou dans votre cloud.';

  @override
  String get importCopyLine =>
      'Un fichier Openote que quelqu’un vous a envoyé.';

  @override
  String get importBackupLine => 'Récupérer un carnet depuis une sauvegarde.';

  @override
  String get importGitLine => 'Télécharger un carnet conservé dans git.';

  @override
  String get oneNoteLinkIntro =>
      'Collez le lien d’un carnet OneNote. Personne n’a besoin de se connecter.';

  @override
  String get oneNoteLinkLabel => 'Lien OneNote';

  @override
  String get oneNoteStepsTitle => 'Obtenir le lien dans OneNote';

  @override
  String get oneNoteStepShare => 'Ouvrez le carnet et choisissez Partager.';

  @override
  String get oneNoteStepAnyone =>
      'Choisissez « Toute personne disposant du lien peut afficher ».';

  @override
  String get oneNoteStepCopy => 'Copiez le lien et collez-le ici.';

  @override
  String get oneNoteImportThis => 'Importer ce carnet';

  @override
  String get oneNoteOtherWays => 'Autres méthodes';

  @override
  String get oneNoteImportingTitle => 'Importation depuis OneNote';

  @override
  String get linkNothingAdded => 'Rien n’a été ajouté à vos carnets.';

  @override
  String linkPercent(int percent) {
    return '$percent %';
  }

  @override
  String get shareEndsNever => 'Ne se termine jamais';

  @override
  String shareEndsMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se termine dans $count minutes',
      one: 'Se termine dans 1 minute',
    );
    return '$_temp0';
  }

  @override
  String shareEndsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se termine dans $count heures',
      one: 'Se termine dans 1 heure',
    );
    return '$_temp0';
  }

  @override
  String shareEndsOn(String when) {
    return 'Se termine $when';
  }

  @override
  String get shareEnded => 'Terminé';

  @override
  String get shareEndsNeverItem => 'Jamais';

  @override
  String get shareEnds30m => '30 minutes';

  @override
  String get shareEnds6h => '6 heures';

  @override
  String get shareEnds1d => '1 jour';

  @override
  String get shareEnds1w => '1 semaine';

  @override
  String get shareEnds1mo => '1 mois';

  @override
  String get shareEndsPick => 'Choisir une date';

  @override
  String get shareNoPasscode => 'Pas de code secret';

  @override
  String get sharePasscodeOn => 'Code secret activé';

  @override
  String get sharePasscodeTitle => 'Code secret';

  @override
  String get sharePasscodeHint =>
      'Les personnes qui ont le lien et le code secret entrent sans demander.';

  @override
  String get sharePasscodeNew => 'Nouveau code secret';

  @override
  String get sharePasscodeNewTip =>
      'L’ancien code secret ne marche plus, ni les navigateurs qui l’ont utilisé.';

  @override
  String get sharePasscodeCopied => 'Code secret copié';

  @override
  String sharePasscodeLine(String code) {
    return 'Code secret : $code';
  }

  @override
  String get passcodeLabel => 'Code secret';

  @override
  String get passcodeWrong => 'Ce code secret n’est pas le bon.';

  @override
  String get passcodeLocked => 'Trop d’essais. Réessayez dans une heure.';

  @override
  String get viewerEnded =>
      'Ce lien est terminé. Demandez-en un nouveau à son propriétaire.';

  @override
  String get nbdPartPictures => 'Images et fichiers';

  @override
  String get nbdPartPicturesTip =>
      'Images, PDF et autres fichiers que vous avez ajoutés';

  @override
  String get nbdPartDrawings => 'Dessins';

  @override
  String get nbdPartDrawingsTip =>
      'Chaque enregistrement de vos dessins au stylet';

  @override
  String get nbdPartGit => 'Historique Git';

  @override
  String get nbdPartGitTip => 'Un dossier Git dans le dossier du carnet';

  @override
  String get nbdLargestFiles => 'Plus gros fichiers';

  @override
  String get lfTitle => 'Plus gros fichiers';

  @override
  String get lfAll => 'Tout';

  @override
  String get lfDrawings => 'Dessins';

  @override
  String get lfPictures => 'Images';

  @override
  String get lfFiles => 'Fichiers';

  @override
  String lfTotal(String size) {
    return '$size en fichiers';
  }

  @override
  String get lfEmpty => 'Rien ici.';

  @override
  String get lfBin => 'Dans la corbeille';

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
  String get lfEarlier => 'Enregistrements précédents de dessins';

  @override
  String get lfEarlierNote =>
      'Aucune page ne les affiche plus. Ils sont conservés pour les versions précédentes et la synchronisation.';

  @override
  String get lfUnused => 'Sur aucune page';

  @override
  String get lfUnusedNote =>
      'Aucune page ne les affiche. Les fichiers de moins de 14 jours sont conservés, au cas où une page arrive encore.';

  @override
  String lfSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enregistrements',
      one: '1 enregistrement',
    );
    return '$_temp0';
  }

  @override
  String lfDrawingSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enregistrements de dessins',
      one: '1 enregistrement de dessins',
    );
    return '$_temp0';
  }

  @override
  String lfPictureCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images',
      one: '1 image',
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
      other: '$count fichiers',
      one: '1 fichier',
    );
    return '$_temp0';
  }

  @override
  String get lfDelete => 'Supprimer';

  @override
  String get lfShowFiles => 'Afficher les fichiers';

  @override
  String get lfHideFiles => 'Masquer les fichiers';

  @override
  String get lfOnePdf => 'PDF';

  @override
  String get lfOnePicture => 'Image';

  @override
  String get lfOneFile => 'Fichier';

  @override
  String get lfDeleteTitle => 'Supprimer ce fichier ?';

  @override
  String lfDeleteWhat(String size) {
    return 'Cela supprime $size définitivement.';
  }

  @override
  String lfDeleteFromPages(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il est retiré des $count pages qui l’affichent ($names).',
      one: 'Il est retiré de la page qui l’affiche ($names).',
    );
    return '$_temp0';
  }

  @override
  String get lfDeleteHistory =>
      'Les versions précédentes de ces pages ne pourront plus l’afficher.';

  @override
  String get lfDeleteShared =>
      'Ce carnet est partagé, donc il est supprimé pour tous ceux qui le partagent.';

  @override
  String get lfDeleteServer =>
      'Le serveur ne le compte plus tout de suite et efface sa copie sous 30 jours.';

  @override
  String get lfDeleteNoUndo => 'Cette action est irréversible.';

  @override
  String get lfDeleteRefused =>
      'Non supprimé. Le texte d’une page nomme ce fichier, donc il reste.';

  @override
  String get lfEarlierTitle => 'Supprimer les enregistrements précédents ?';

  @override
  String lfEarlierBody(String size) {
    return 'Cela supprime $size d’enregistrements précédents de dessins qu’aucune page n’affiche. Vos dessins restent tels quels. Les enregistrements des 14 derniers jours sont conservés. Les versions précédentes d’une page ne pourront plus afficher ses anciens dessins.';
  }

  @override
  String get lfEarlierNone =>
      'Aucun enregistrement précédent n’est encore assez ancien pour être supprimé.';

  @override
  String get lfDeleteNothing => 'Rien n’a été supprimé.';

  @override
  String lfDeleted(String size) {
    return 'Supprimé. $size libérés sur cet appareil.';
  }

  @override
  String lfDeletedStuck(String size) {
    return 'Supprimé. $size libérés, mais un autre programme utilise certains fichiers, ils restent pour le moment.';
  }

  @override
  String get lfGoTo => 'Y aller';

  @override
  String get lfOneDrawing => 'Dessin';

  @override
  String get lfEarlierThis => 'Enregistrements précédents de cette page';

  @override
  String get lfOpenBin => 'Ouvrir la corbeille';

  @override
  String lfEarlierPageBody(String size) {
    return 'Cela supprime définitivement $size d’enregistrements précédents de cette page. Le dessin sur la page reste tel quel.';
  }

  @override
  String nbdFreeUpGain(String size) {
    return 'Cela devrait libérer environ $size.';
  }

  @override
  String get serversAddButton => 'Ajouter un serveur';

  @override
  String get serversMakeOwn => 'Créer le mien';

  @override
  String get serversMakeOwnHint => 'Configurer un nouveau serveur';

  @override
  String get serversJoinHint => 'Quelqu’un vous en a envoyé un';

  @override
  String get serversRecover => 'Récupérer un serveur';

  @override
  String get serversRecoverHint => 'Revenir ou terminer une configuration';

  @override
  String get serversRecoverCodeTitle => 'Un code de récupération';

  @override
  String get serversRecoverCodeHint =>
      'Revenez quand aucun de vos appareils ne le peut';

  @override
  String get serversRecoverWaitingTitle =>
      'Un serveur en attente de configuration';

  @override
  String get serversRecoverWaitingHint =>
      'Vous avez son adresse et un code de configuration. Servez-vous-en pour terminer la configuration ou restaurer une archive.';

  @override
  String get serverSignInHeading => 'Comment les gens se connectent';

  @override
  String get serverSafetyHeading => 'Sécurité';

  @override
  String get serversMore => 'Plus';

  @override
  String get serverPageOverview => 'Aperçu';

  @override
  String get serverOverviewUpdateReady => 'Mise à jour prête';

  @override
  String serverOverviewNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count choses ont besoin de vous',
      one: '1 chose a besoin de vous',
    );
    return '$_temp0';
  }

  @override
  String get serverOverviewAllWell => 'Tout va bien';

  @override
  String get serverOverviewWell => 'En ordre';

  @override
  String get serverPeopleSearchHint => 'Rechercher par nom ou e-mail';

  @override
  String get serverPeopleNone => 'Personne ne correspond.';

  @override
  String get serverPeopleAllRoles => 'Tous';

  @override
  String get serverErrNotAllowed =>
      'Ce compte ne peut pas faire cela sur ce serveur.';

  @override
  String get serverErrLimit =>
      'Vous avez atteint le maximum que ce serveur permet à une personne. Demandez à un admin.';

  @override
  String get serverErrSignedOut =>
      'Openote n’a pas pu se connecter au serveur. Fermez cette fenêtre et rouvrez-la.';

  @override
  String get serverErrPaused =>
      'Votre accès à ce serveur est suspendu. Demandez à un administrateur.';

  @override
  String get serverErrDeviceOut =>
      'Cet appareil a été déconnecté du serveur. Rejoignez-le à nouveau pour l’utiliser.';

  @override
  String get serverErrUpdating =>
      'Le serveur se met à jour. Réessayez dans une minute.';

  @override
  String get serverErrTooBig => 'C’est plus que ce que ce serveur autorise.';

  @override
  String get serverRunsOn => 'Fonctionne sur';

  @override
  String get serverWebTitle => 'Gérer dans un navigateur';

  @override
  String serverWebHint(String address) {
    return 'Connectez-vous sur $address';
  }

  @override
  String get serverWebOpenTip => 'Ouvre votre navigateur, déjà connecté';

  @override
  String get serverWebSignedIn => 'Navigateurs connectés';

  @override
  String get serverWebThis => 'Ce navigateur';

  @override
  String get panelTitle => 'Gérer ce serveur';

  @override
  String get panelCode => 'Code de « Ajouter un appareil »';

  @override
  String get panelCodeWrong =>
      'Ce code ne marche pas. Créez-en un autre dans Openote.';

  @override
  String get panelLinkUsed =>
      'Ce lien a déjà servi ou est trop ancien. Appuyez encore sur « Ouvrir » dans Openote.';

  @override
  String get panelOff =>
      'La gestion dans un navigateur est désactivée. Un administrateur peut l’activer dans Openote.';

  @override
  String get panelNotAdmin => 'Vous ne pouvez pas gérer ce serveur.';

  @override
  String get panelEnded => 'Vous êtes déconnecté.';

  @override
  String get serverErrAppOnly => 'Faites-le dans l’application Openote.';

  @override
  String get serverActInBrowser => 'Dans un navigateur';

  @override
  String serverActWebIn(String who) {
    return '$who s’est connecté pour gérer le serveur';
  }

  @override
  String serverActWebOut(String who) {
    return '$who s’est déconnecté';
  }

  @override
  String get serverRoles => 'Rôles';

  @override
  String get roleNew => 'Nouveau rôle';

  @override
  String get roleManager => 'Gestionnaire';

  @override
  String get roleGuest => 'Invité';

  @override
  String get roleCan => 'Peut';

  @override
  String get roleOpens => 'Ouvre';

  @override
  String get roleAddCollection => 'Ajouter une collection';

  @override
  String get roleNoCollections => 'Les collections se créent dans Carnets.';

  @override
  String get roleOwnNote =>
      'Le carnet personnel de quelqu’un ne s’ouvre qu’avec son accord.';

  @override
  String get roleEverything => 'Peut tout faire';

  @override
  String get roleNewGet => 'Rôle des nouvelles personnes';

  @override
  String get roleAnyoneElse => 'Toute autre personne';

  @override
  String get roleAddAddress => 'Ajouter un domaine e-mail';

  @override
  String get roleAfterAt => 'Ce qui vient après le @';

  @override
  String get roleAddressNote =>
      'L’adresse e-mail compte quand quelqu’un rejoint pour la première fois en se connectant.';

  @override
  String get roleCopy => 'Copier le rôle';

  @override
  String get roleDelete => 'Supprimer le rôle';

  @override
  String get roleNameHint => 'Nom du rôle';

  @override
  String get roleMakeNotebooks => 'Créer des carnets';

  @override
  String get roleShareNotebooks => 'Partager des carnets';

  @override
  String get roleMakeTeams => 'Créer des équipes';

  @override
  String get roleRunTeams => 'Gérer toutes les équipes';

  @override
  String get roleRunTeamsTip =>
      'Renommer les équipes et choisir leurs membres. Leurs carnets restent fermés';

  @override
  String get roleArrange => 'Organiser les collections';

  @override
  String get roleLayouts => 'Créer des modèles pour tous';

  @override
  String get roleSeePeople => 'Trouver tout le monde par nom';

  @override
  String get roleLetIn => 'Faire entrer dans les équipes';

  @override
  String get roleManagePeople => 'S’occuper des personnes';

  @override
  String get roleManagePeopleTip =>
      'Voir les e-mails et suspendre des personnes. Créer des codes pour se connecter à leur place, ce qui ouvre leurs carnets';

  @override
  String get roleActivity => 'Voir l’activité';

  @override
  String get roleMemberPages => 'Écrire sur les pages des membres';

  @override
  String get roleErrTaken => 'Un autre rôle porte ce nom.';

  @override
  String get roleErrInUse =>
      'Les nouvelles personnes reçoivent ce rôle. Choisissez-en d’abord un autre pour elles.';

  @override
  String get roleErrAddress =>
      'Ce n’est pas la fin d’une adresse e-mail. Écrivez-la comme school.edu.';

  @override
  String get roleErrOutranked =>
      'Cette personne a plus de droits que vous ici. Un administrateur doit le faire.';

  @override
  String get roleErrOpens =>
      'Un rôle ouvre cette collection. Seul un administrateur peut y mettre quelque chose.';

  @override
  String get serverApprovalRoles => 'Modifier les rôles';

  @override
  String get shareAddPeopleRoles => 'Ajouter des personnes ou des rôles';

  @override
  String get shareRoleTag => 'Rôle';

  @override
  String get shareByCollection => 'Par sa collection';

  @override
  String rolePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      one: '1 personne',
      zero: 'Personne',
    );
    return '$_temp0';
  }

  @override
  String roleDeleteTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get roleDeleteBody =>
      'Tout le monde reste sur ce serveur. Ce que seul ce rôle ouvrait se ferme pour eux.';

  @override
  String roleFrom(String role) {
    return 'Par $role';
  }

  @override
  String serverActRoles(String who) {
    return '$who a modifié les rôles';
  }

  @override
  String serverActAgree(String who) {
    return '$who a changé les rôles qui ouvrent son carnet';
  }

  @override
  String get serverNoOneWaiting => 'Personne n’attend.';

  @override
  String get passkeysTitle => 'Clés d’accès';

  @override
  String get passkeyAdd => 'Ajouter une clé d’accès';

  @override
  String get passkeyAddTip =>
      'Vous connecte et approuve les changements importants';

  @override
  String get passkeyUse => 'Utiliser une clé d’accès';

  @override
  String get passkeyNeeded =>
      'Pour faire cela, ajoutez une clé d’accès dans Compte.';

  @override
  String get passkeyNeedsCode =>
      'Connectez-vous avec un nouveau code pour ajouter une clé d’accès.';

  @override
  String get passkeyNotUsed =>
      'Rien n’a changé. Réessayez ou faites-le dans l’application Openote.';

  @override
  String get passkeySignInNot =>
      'La clé d’accès n’a pas été utilisée. Réessayez ou utilisez un code.';

  @override
  String get passkeyPress => 'Elle confirme que c’est bien vous.';

  @override
  String get passkeyOffer =>
      'Les changements importants demandent une clé d’accès. Elle utilise votre empreinte, votre visage ou votre code PIN.';

  @override
  String get passkeyKnown => 'Cet appareil a déjà une clé d’accès.';

  @override
  String get passkeysNotHere =>
      'Les clés d’accès ne fonctionnent pas ici. Faites les changements importants dans l’application Openote.';

  @override
  String get passkeyUnknown => 'Cette clé d’accès ne fonctionne pas ici.';

  @override
  String serverActPasskeyAdd(String who) {
    return '$who a ajouté une clé d’accès';
  }

  @override
  String serverActPasskeyRemove(String who) {
    return '$who a retiré une clé d’accès';
  }

  @override
  String get serverApprovalSigninCustom =>
      'Changer la connexion de votre organisation';

  @override
  String get serverApprovalSigninCustomOff =>
      'Désactiver la connexion de votre organisation';

  @override
  String get serverApprovalSigninOrgs =>
      'Changer les organisations qui rejoignent en se connectant';

  @override
  String get serverActSomeone => 'Quelqu’un';

  @override
  String serverActAbout(String about, String when) {
    return '$about · $when';
  }

  @override
  String serverActShare(String who) {
    return '$who a partagé un carnet';
  }

  @override
  String serverActShareChange(String who) {
    return '$who a changé ce que quelqu’un peut faire dans un carnet';
  }

  @override
  String serverActShareRemove(String who) {
    return '$who a retiré un carnet à quelqu’un';
  }

  @override
  String serverActShareStop(String who) {
    return '$who a arrêté de partager un carnet';
  }

  @override
  String serverActAccess(String who) {
    return '$who a changé qui peut ouvrir un carnet';
  }

  @override
  String serverActDiscover(String who) {
    return '$who a changé qui peut trouver un carnet';
  }

  @override
  String serverActWebOn(String who) {
    return '$who a permis d’ouvrir un carnet dans un navigateur';
  }

  @override
  String serverActWebOff(String who) {
    return '$who a empêché d’ouvrir un carnet dans un navigateur';
  }

  @override
  String serverActLinkEnds(String who) {
    return '$who a changé la date de fin d’un lien';
  }

  @override
  String serverActLinkPasscode(String who) {
    return '$who a changé le code secret d’un lien';
  }

  @override
  String get serverActLinkBlocked =>
      'Un lien a été bloqué après trop de codes secrets erronés';

  @override
  String get serverActLinkViewed =>
      'Le lien d’un carnet a été ouvert pour la première fois dans un navigateur';

  @override
  String serverActNotebookRename(String who) {
    return '$who a renommé un carnet';
  }

  @override
  String serverActNotebookArchive(String who) {
    return '$who a archivé un carnet';
  }

  @override
  String serverActNotebookBack(String who) {
    return '$who a rétabli un carnet';
  }

  @override
  String serverActNotebookMove(String who) {
    return '$who a déplacé un carnet vers une autre collection';
  }

  @override
  String serverActTeamMove(String who) {
    return '$who a déplacé une équipe vers une autre collection';
  }

  @override
  String serverActTeamCreate(String who) {
    return '$who a créé une équipe';
  }

  @override
  String serverActTeamChange(String who) {
    return '$who a modifié les détails d’une équipe';
  }

  @override
  String serverActTeamArchive(String who) {
    return '$who a archivé une équipe';
  }

  @override
  String serverActTeamBack(String who) {
    return '$who a rétabli une équipe';
  }

  @override
  String serverActTeamDelete(String who) {
    return '$who a supprimé une équipe';
  }

  @override
  String serverActTeamHandover(String who) {
    return '$who a confié une équipe à quelqu’un d’autre';
  }

  @override
  String serverActTeamAdd(String who) {
    return '$who a ajouté quelqu’un à une équipe';
  }

  @override
  String serverActTeamRole(String who) {
    return '$who a changé le rôle de quelqu’un dans une équipe';
  }

  @override
  String serverActTeamRemove(String who) {
    return '$who a retiré quelqu’un d’une équipe';
  }

  @override
  String serverActTeamLeave(String who) {
    return '$who a quitté une équipe';
  }

  @override
  String serverActCollectionCreate(String who) {
    return '$who a créé une collection';
  }

  @override
  String serverActCollectionChange(String who) {
    return '$who a modifié une collection';
  }

  @override
  String serverActCollectionDelete(String who) {
    return '$who a supprimé une collection';
  }

  @override
  String serverActRename(String who) {
    return '$who a changé son nom';
  }

  @override
  String serverActJoinAsk(String who) {
    return '$who a demandé à rejoindre';
  }

  @override
  String serverActJoinDecline(String who) {
    return '$who a refusé quelqu’un qui voulait rejoindre';
  }

  @override
  String serverActCodePause(String who) {
    return '$who a mis un code en pause';
  }

  @override
  String serverActCodeResume(String who) {
    return '$who a réactivé un code';
  }

  @override
  String serverActCodePerson(String who) {
    return '$who a créé un code de connexion pour quelqu’un';
  }

  @override
  String serverActCodeDevice(String who) {
    return '$who a créé un code pour ajouter un appareil';
  }

  @override
  String serverActPropose(String who) {
    return '$who a demandé à un autre admin d’accepter un changement';
  }

  @override
  String serverActWithdraw(String who) {
    return '$who a retiré une demande';
  }

  @override
  String serverActRequestFailed(String who) {
    return '$who a accepté une demande mais elle a échoué';
  }

  @override
  String serverActSetup(String who) {
    return '$who a configuré le serveur';
  }

  @override
  String get serverActRecovery => 'Le code de récupération a été utilisé';

  @override
  String get serverActFromArchive =>
      'Le serveur a été restauré depuis une archive';

  @override
  String get serverActLogKept =>
      'Ce journal a été conservé lors du retour en arrière du serveur';

  @override
  String get serverActLogNotKept =>
      'Une partie de ce journal a été perdue lors du retour en arrière du serveur';

  @override
  String serverActUpdateStart(String who) {
    return '$who a lancé une mise à jour du serveur';
  }

  @override
  String serverActUpdateAuto(String who) {
    return '$who a changé les mises à jour automatiques';
  }

  @override
  String serverActUpdated(String version) {
    return 'Le serveur a été mis à jour vers $version';
  }

  @override
  String get serverActUpdateFailed => 'Une mise à jour du serveur a échoué';

  @override
  String serverActRestoreFailed(String who) {
    return '$who a essayé de restaurer une sauvegarde mais cela a échoué';
  }

  @override
  String serverActSignedIn(String who) {
    return '$who s’est connecté';
  }

  @override
  String serverActSignedInNew(String who) {
    return '$who a rejoint en se connectant';
  }

  @override
  String serverActSigninLink(String who) {
    return '$who a ajouté un moyen de connexion';
  }

  @override
  String serverActSigninUnlink(String who) {
    return '$who a retiré un moyen de connexion';
  }

  @override
  String serverActSigninCustom(String who) {
    return '$who a changé la connexion de l’organisation';
  }

  @override
  String serverActSigninCustomOff(String who) {
    return '$who a désactivé la connexion de l’organisation';
  }

  @override
  String serverActSigninOrgs(String who) {
    return '$who a changé les organisations qui rejoignent en se connectant';
  }

  @override
  String serverBackupFirst(String time) {
    return 'La première sauvegarde aura lieu à $time.';
  }

  @override
  String get serverInviteHeading => 'Inviter des personnes';

  @override
  String serverOverviewPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Personnes',
      one: 'Personne',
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
    return 'Le serveur limite les demandes. Réessayez dans $_temp0.';
  }

  @override
  String serverErrBusyHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours heures',
      one: '1 heure',
    );
    return 'Le serveur limite les demandes. Réessayez dans $_temp0.';
  }

  @override
  String get serverSignInOrgsNone => 'Aucune pour l’instant';

  @override
  String get serverSignInOrgsById => 'Ajouter par ID';

  @override
  String get serverSignInOrgsIdLabel => 'ID du répertoire';

  @override
  String get serverSignInOrgsNameLabel => 'Nom, si vous voulez';

  @override
  String get serverSignInOrgsRemove => 'Retirer';

  @override
  String get serverSignInApp => 'Votre propre application Google ou Microsoft';

  @override
  String get serverSignInAppOff => 'Non configurée';

  @override
  String get serverSignInOrgsAddId => 'Ajouter';

  @override
  String serverTimeIn(String time, String place) {
    return '$time, heure de $place';
  }

  @override
  String get dkThrough => 'Accessible par';

  @override
  String get dkThroughCloudflareHint =>
      'À une adresse web que vous avez chez Cloudflare';

  @override
  String get dkThroughTailscaleHint =>
      'À une adresse fournie par Tailscale. Il vous faut un compte Tailscale.';

  @override
  String get tsTitle => 'Connectez votre compte Tailscale';

  @override
  String get tsBody =>
      'Connectez-vous à Tailscale dans votre navigateur. Utilisez votre propre compte et non celui d’un travail ou d’une université.';

  @override
  String get tsSignIn => 'Se connecter avec Tailscale';

  @override
  String get tsGetting => 'Téléchargement du serveur et de Tailscale';

  @override
  String get tsWaiting => 'En attente de votre navigateur';

  @override
  String tsApproval(String device) {
    return 'Ce réseau Tailscale approuve chaque nouvel appareil. Approuvez-y $device. Cet écran continue tout seul.';
  }

  @override
  String get tsOpen => 'Ouvrir Tailscale';

  @override
  String tsSignedIn(String network) {
    return 'Connecté à $network';
  }

  @override
  String get tsPublicTitle => 'Ce qui devient public';

  @override
  String get tsPublicBody =>
      'Tout le monde peut ouvrir cette adresse, mais seules les personnes invitées entrent. Rien d’autre sur cet appareil n’est accessible. L’adresse figure aussi dans des listes publiques de sites sécurisés.';

  @override
  String get tsPlan =>
      'Ceci utilise Tailscale Funnel. Tailscale le considère encore comme une bêta et limite sa vitesse. Le forfait Personal est réservé à un usage non commercial.';

  @override
  String get tsMakePublic => 'Rendre public';

  @override
  String get tsAllow =>
      'Autorisez Funnel sur la page de votre navigateur. Seul un propriétaire ou un administrateur du réseau le peut. Cet écran continue tout seul.';

  @override
  String get tsErrNoPage =>
      'Ce réseau Tailscale n’autorise pas les adresses publiques. Demandez à son administrateur d’activer Funnel ou utilisez un autre compte.';

  @override
  String get tsErrOpen =>
      'Tailscale n’a pas pu rendre l’adresse publique. Rien d’autre n’a été ouvert.';

  @override
  String get tsWorkingNote =>
      'Une nouvelle adresse peut mettre jusqu’à 10 minutes à fonctionner.';

  @override
  String get tsEndsTitle => 'Le garder accessible';

  @override
  String tsEndsBody(String device, String date) {
    return 'Tailscale déconnectera le serveur le $date. Dans le menu à côté de $device, choisissez « Disable key expiry ».';
  }
}
