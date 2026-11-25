// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class LFr extends L {
  LFr([String locale = 'fr']) : super(locale);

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
  String get barBackToEquation => 'Revenir aux outils d\'équation';

  @override
  String barBadgeCount(int count) {
    return '$count';
  }

  @override
  String get barBlankOut => 'Masquer la sélection';

  @override
  String get barBlankOutNeedsSelection =>
      'Sélectionnez d\'abord les mots à masquer.';

  @override
  String get barBold => 'Gras  (Ctrl+B)';

  @override
  String get barBulletList => 'Liste à puces';

  @override
  String get barCheckbox => 'Case à cocher';

  @override
  String get barClickIntoTextBox => 'Cliquez dans une zone de texte';

  @override
  String get barDefinitionCard => 'Fiche définition';

  @override
  String get barDueDateChange => 'Changer l\'échéance…';

  @override
  String get barDueDateClear => 'Enlever l\'échéance';

  @override
  String get barDueDatePickerConfirm => 'Définir';

  @override
  String get barDueDatePickerTitle => 'Échéance';

  @override
  String get barDueDateSet => 'Échéance…';

  @override
  String get barEquationBadge => 'Équation';

  @override
  String get barEraserSplit => 'Coupe les traits à l\'endroit frotté';

  @override
  String get barEraserWhole => 'Enlève tout trait que vous touchez';

  @override
  String get barEscWhenDone => 'Échap quand vous avez fini';

  @override
  String get barExport => 'Exporter';

  @override
  String get barExportCanvas => 'Pour Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => 'Le dessin seul (.inkml)';

  @override
  String get barExportMarkdown => 'Markdown (.md)';

  @override
  String get barExportNotebook =>
      'Enregistrer tout le carnet en dossiers et fichiers…';

  @override
  String get barExportNotebookBusy => 'Enregistrement du carnet…';

  @override
  String barExportPageProgress(int done, int total) {
    return 'Page $done sur $total…';
  }

  @override
  String get barExportPdf => 'PDF (.pdf)';

  @override
  String get barExportPdfPicture => 'PDF — image de la page';

  @override
  String get barExportPrint => 'Imprimer…';

  @override
  String get barExportTip => 'Exporter la page…';

  @override
  String barExportedTo(String path) {
    return 'Exporté vers $path';
  }

  @override
  String get barFindOnPage => 'Chercher dans la page';

  @override
  String get barFindOnPageTip => 'Chercher dans la page  (Ctrl+F)';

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
  String get barInkDefaultColour => 'Encre par défaut — s’adapte à la page';

  @override
  String get barInkHighlighterColourTitle => 'Couleur du surligneur';

  @override
  String get barInkMoreColours => 'Plus de couleurs…';

  @override
  String get barInkPickColour => 'Prélever une couleur sur la page';

  @override
  String get barInkPickingHint =>
      'Cliquez sur un élément de la page pour reprendre sa couleur';

  @override
  String get barInlineCode => 'Code en ligne';

  @override
  String get barItalic => 'Italique  (Ctrl+I)';

  @override
  String get barLassoHint =>
      'Entourez l\'encre pour la sélectionner — puis déplacez-la ou supprimez-la';

  @override
  String get barMakeCardFromLine => 'Faire une fiche de cette ligne';

  @override
  String get barNewCard => 'Nouvelle fiche';

  @override
  String get barNumberedList => 'Liste numérotée';

  @override
  String get barOpenStudyPanel => 'Ouvrir le panneau de révisions';

  @override
  String get barPageOverview => 'Aperçu de la page';

  @override
  String get barPenProximity =>
      'Approcher le stylet de la page passe à l\'encre.\nSi vous choisissez un autre outil pendant que le stylet est là, il\nreste jusqu\'à ce que le stylet s\'éloigne et revienne. Le bout\narrière du stylet (ou son bouton, maintenu) efface.';

  @override
  String barPenSize(String size) {
    return 'Épaisseur $size';
  }

  @override
  String get barPenSizeExact => 'Taille exacte…';

  @override
  String get barPlanner => 'Agenda';

  @override
  String get barPlannerEmpty => 'Agenda — toutes vos dates au même endroit';

  @override
  String barPlannerOverdue(int count) {
    return 'Agenda — $count pour aujourd\'hui ou en retard';
  }

  @override
  String barPlannerToday(int count) {
    return 'Agenda — $count pour aujourd\'hui';
  }

  @override
  String get barQuestionCard => 'Fiche question';

  @override
  String get barQuote => 'Citation';

  @override
  String get barRedo => 'Rétablir  (Ctrl+Y)';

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
    return 'Impossible d\'enregistrer : $reason';
  }

  @override
  String get barSettings => 'Réglages';

  @override
  String get barSettingsTip => 'Réglages…';

  @override
  String get barStrikethrough => 'Barré';

  @override
  String get barStudy => 'Révisions';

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
      'Révisions — étiquetez une ligne Question ou Définition pour en faire une fiche';

  @override
  String barStudyExamCountdown(String when) {
    return ' · examen $when';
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
  String get barTagLine =>
      'Étiqueter cette ligne (À faire, Important, Question…)';

  @override
  String barTagged(String tags) {
    return 'Étiquetée : $tags';
  }

  @override
  String get barTextColour => 'Colorer le texte';

  @override
  String get barTextFont => 'Police du texte…';

  @override
  String get barTextSize => 'Taille du texte (points)';

  @override
  String get barTextSizeDisabled =>
      'Cliquez dans une zone de texte pour changer sa taille';

  @override
  String get barToolEraser => 'Gomme  (E)';

  @override
  String get barToolHighlighter => 'Surligneur  (H)';

  @override
  String get barToolLasso => 'Sélectionner l\'encre au lasso';

  @override
  String get barToolPen => 'Stylo  (P)';

  @override
  String get barToolSelect => 'Sélectionner / déplacer  (V)';

  @override
  String get barToolText => 'Texte  (T)';

  @override
  String get barUnderline => 'Souligné  (Ctrl+U)';

  @override
  String get barUndo => 'Annuler  (Ctrl+Z)';

  @override
  String barUpdateTo(String version) {
    return 'Mettre à jour vers $version…';
  }

  @override
  String get canvasDeleteSelection => 'Supprimer  (Suppr)';

  @override
  String get canvasGroupSelection => 'Grouper  (Ctrl+G)';

  @override
  String get canvasUngroupSelection => 'Dissocier  (Ctrl+Maj+G)';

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
  String get commonDelete => 'Supprimer';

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
  String get commonOpenEllipsis => 'Ouvrir…';

  @override
  String get commonSkip => 'Passer';

  @override
  String importBringingIn(String name, int done, int total) {
    return 'Récupération de « $name » — $done sur $total pages…';
  }

  @override
  String get importCancelledLabel => 'Importation annulée.';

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
      other: '$count pages importées, mais impossible de récupérer $detail.',
      one: '1 page importée, mais impossible de récupérer $detail.',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => 'Ce carnet ne contenait aucune page.';

  @override
  String get importFailedGeneric => 'Ce carnet n\'a pas pu être récupéré.';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages à récupérer. C\'est parti…',
      one: '1 page à récupérer. C\'est parti…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sections trouvées — examen de leur contenu…',
      one: '1 section trouvée — examen de son contenu…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => 'Examen de votre carnet…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Quelque chose s\'est mal passé en route, mais les $count pages déjà récupérées sont là. Openote terminera le reste tout seul plus tard.',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$detail Les $count pages déjà récupérées sont là. Openote terminera le reste tout seul plus tard, ou vous pouvez relancer quand vous voulez.',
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
          'Arrêté — les $count pages déjà récupérées sont conservées. Vous pouvez terminer quand vous voulez.',
      one:
          'Arrêté — la page déjà récupérée est conservée. Vous pouvez terminer quand vous voulez.',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => 'Arrêt…';

  @override
  String importThrottled(int seconds) {
    return 'Microsoft a demandé à Openote de ralentir — reprise dans ${seconds}s. Rien de ce qui est déjà arrivé n\'est perdu.';
  }

  @override
  String get importThrottledSoon =>
      'Microsoft a demandé à Openote de ralentir — reprise dans un instant. Rien de ce qui est déjà arrivé n\'est perdu.';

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
  String get insertBoard => 'Tableau';

  @override
  String get insertBoardTip => 'Des colonnes de cartes que vous faites avancer';

  @override
  String get insertCode => 'Code';

  @override
  String get insertEquation => 'Équation';

  @override
  String get insertEquationTip => 'Alt+=';

  @override
  String get insertFile => 'Fichier';

  @override
  String get insertFlashcardItem => 'Fiche';

  @override
  String get insertGroupBringIn => 'Apporter';

  @override
  String get insertGroupLinkUp => 'Relier';

  @override
  String get insertGroupWrite => 'Écrire';

  @override
  String get insertLinkToPage => 'Lier à une page';

  @override
  String get insertPageLink => 'Lien';

  @override
  String get insertPageWindow => 'Fenêtre';

  @override
  String get insertPdfAsCard => 'En carte — s\'ouvre dans une fenêtre';

  @override
  String insertPdfFailed(String reason) {
    return 'L\'import du PDF a échoué : $reason';
  }

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count diapositives importées',
      one: '1 diapositive importée',
    );
    return '$_temp0$where — prenez le stylo et écrivez dessus. Le texte des diapositives est cherchable.';
  }

  @override
  String get insertPdfOntoThisPage => ' sur cette page';

  @override
  String get insertPdfPerSlide => 'Une page par diapositive';

  @override
  String get insertPdfPrintout => 'Imprimé sur cette page';

  @override
  String get insertPdfSlides => 'PDF';

  @override
  String get insertPdfUnreadable => 'Ce PDF n\'a pas pu être lu.';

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
  String get insertTableFromFile => 'D\'un fichier';

  @override
  String get insertTableFromFileTip => 'CSV ou Excel';

  @override
  String get insertTextBox => 'Zone';

  @override
  String get insertVideo => 'Vidéo';

  @override
  String get insertVideoTip =>
      'Un enregistrement de cours, ou n\'importe quel lien web';

  @override
  String get linkEdit => 'Modifier le lien…';

  @override
  String mathSemanticLabel(String latex) {
    return 'Équation : $latex';
  }

  @override
  String navAllCount(int total) {
    return 'Voir les $total';
  }

  @override
  String get navBinEmpty => 'Rien de supprimé.';

  @override
  String get navBinItems => 'Éléments';

  @override
  String get navBinNotebooks => 'Carnets';

  @override
  String navBinRetention(int days) {
    return 'Ce qui est ici est supprimé définitivement au bout de $days jours.';
  }

  @override
  String get navClose => 'Fermer';

  @override
  String get navCollapse => 'Replier le navigateur  (Ctrl+\\)';

  @override
  String get navColour => 'Couleur';

  @override
  String get navColourDefault => 'Par défaut';

  @override
  String get navComingUp => 'À VENIR';

  @override
  String get navDeleteForever => 'Supprimer pour de bon';

  @override
  String navDeleteForeverBody(String title, String caveat) {
    return '« $title » et toutes ses pages seront supprimées pour de bon. C\'est irréversible.$caveat';
  }

  @override
  String get navDeleteForeverTitle => 'Supprimer définitivement ?';

  @override
  String get navDeletePermanently => 'Supprimer définitivement';

  @override
  String navDeletedGroup(String title) {
    return 'Groupe « $title » déplacé dans la corbeille';
  }

  @override
  String navDeletedPage(String title) {
    return 'Page « $title » déplacée dans la corbeille';
  }

  @override
  String navDeletedSection(String title) {
    return 'Section « $title » déplacée dans la corbeille';
  }

  @override
  String navDeletesInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Supprimé dans $days jours',
      one: 'Supprimé dans 1 jour',
    );
    return '$_temp0';
  }

  @override
  String get navDeletesSoon => 'Bientôt supprimé';

  @override
  String navExamCountdown(String when, String countdown) {
    return 'Examen $when · $countdown…';
  }

  @override
  String get navExpand => 'Déplier le navigateur  (Ctrl+\\)';

  @override
  String get navSectionsHeader => 'Sections';

  @override
  String get navNewSectionOrGroup => 'Nouvelle section ou groupe';

  @override
  String get dropMoveAbove => 'Placer au-dessus';

  @override
  String get dropMoveBelow => 'Placer en dessous';

  @override
  String get dropMakeSubpage => 'Faire une sous-page';

  @override
  String get dropGroupTogether => 'Regrouper';

  @override
  String get dropMoveIntoGroup => 'Déplacer dans le groupe';

  @override
  String get dropMoveToSection => 'Déplacer vers cette section';

  @override
  String get navBinEmptyAction => 'Vider';

  @override
  String get navBinEmptyTitle => 'Vider la corbeille ?';

  @override
  String get navBinEmptyBody =>
      'Tout ce qu’elle contient sera supprimé définitivement. Cette action est irréversible.';

  @override
  String get navBinEmptySharedNote =>
      'Les carnets d’un dossier partagé sont seulement retirés de cet appareil.';

  @override
  String navBinDeleteOneBody(String title) {
    return '« $title » sera supprimé définitivement. Cette action est irréversible.';
  }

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
  String get navBinWhenToday => 'aujourd’hui';

  @override
  String get navBinWhenYesterday => 'hier';

  @override
  String navBinWhenDaysAgo(int days) {
    return 'il y a $days jours';
  }

  @override
  String get reviewTitle => 'Relire le texte';

  @override
  String reviewChip(int count) {
    return '$count à relire';
  }

  @override
  String get reviewChipClear => 'Aucun problème d’écriture';

  @override
  String get reviewTooltip => 'Relire le texte (F7)';

  @override
  String get reviewChecking => 'Vérification du texte…';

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
  String get reviewAllClear => 'Rien à relire sur cette page.';

  @override
  String reviewFixedSpelling(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fautes d’orthographe corrigées',
      one: '1 faute d’orthographe corrigée',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedGrammar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fautes de grammaire corrigées',
      one: '1 faute de grammaire corrigée',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedPunctuation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erreurs de ponctuation corrigées',
      one: '1 erreur de ponctuation corrigée',
    );
    return '$_temp0';
  }

  @override
  String get navHideSections => 'Masquer la liste des sections';

  @override
  String get navRecent => 'Récents';

  @override
  String get navHomeEmpty =>
      'Rien ici pour l\'instant.\n\nFaites un clic droit sur une page et choisissez Favori pour l\'épingler ; les pages que vous visitez apparaissent dans Récents.';

  @override
  String get navRecentTip => 'Pages récentes et favoris';

  @override
  String get navInPageContent => 'Dans le contenu des pages';

  @override
  String get navLinkCopied =>
      'Lien copié — collez-le dans n\'importe quelle page';

  @override
  String navLockedCannotDelete(String title) {
    return '« $title » est verrouillée. Enlevez son code avant de la supprimer.';
  }

  @override
  String navLockedNotEncrypted(String title) {
    return '« $title » est verrouillée. Elle est cachée dans Openote, pas chiffrée dans le fichier.';
  }

  @override
  String get navMenuAddFavourite => 'Ajouter aux favoris';

  @override
  String get navMenuCopyLink => 'Copier le lien vers la page';

  @override
  String get navMenuDelete => 'Supprimer';

  @override
  String get navMenuDuplicate => 'Dupliquer';

  @override
  String get navMenuExportSectionPdf => 'Exporter la section en PDF…';

  @override
  String get navMenuLock => 'Verrouiller avec un code…';

  @override
  String get navMenuMakeSubpage => 'Mettre en sous-page';

  @override
  String get navMenuMoveBackOut => 'Sortir de la sous-page';

  @override
  String get navMenuMoveDown => 'Descendre';

  @override
  String get navMenuMoveToGroup => 'Déplacer vers un groupe…';

  @override
  String get navMenuMoveUp => 'Monter';

  @override
  String get navMenuNewPage => 'Nouvelle page';

  @override
  String get navMenuPrint => 'Imprimer…';

  @override
  String get navMenuPrintSection => 'Imprimer la section…';

  @override
  String get navMenuRecentChanges => 'Modifications récentes…';

  @override
  String get navMenuRemoveExam => 'Enlever la date d\'examen';

  @override
  String get navMenuRemoveFavourite => 'Retirer des favoris';

  @override
  String get navMenuRemovePasscode => 'Enlever le code…';

  @override
  String get navMenuRename => 'Renommer';

  @override
  String get navMenuSetExam => 'Définir la date d\'examen…';

  @override
  String get navMenuSharePdf => 'Partager en PDF…';

  @override
  String get navMenuSortAZ => 'Trier les pages de A à Z';

  @override
  String get navMenuSortEdited => 'Trier par dernière modification';

  @override
  String get navMoveSectionTo => 'Déplacer la section vers…';

  @override
  String navNewPageIn(String section) {
    return 'Nouvelle page dans $section';
  }

  @override
  String get navNewSection => 'Nouvelle section';

  @override
  String get navNewSectionGroup => 'Nouveau groupe';

  @override
  String get navNoGroupTopLevel => '(Aucun groupe — premier niveau)';

  @override
  String navNoMatches(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get navNoPages => 'Pas encore de page';

  @override
  String get navNoSections =>
      'Pas encore de section.\nCréez-en une pour commencer.';

  @override
  String get navNotebooksTip =>
      'Carnets — changer, renommer, dupliquer, importer';

  @override
  String get navOpen => 'Ouvrir';

  @override
  String navPasscodeRemoved(String title) {
    return 'Code enlevé de « $title ».';
  }

  @override
  String get navRecycleBin => 'Corbeille';

  @override
  String get navRestore => 'Restaurer';

  @override
  String get navSave => 'Enregistrer';

  @override
  String navSavedTo(String path) {
    return 'Enregistré dans $path';
  }

  @override
  String get navSearchHint => 'Chercher ou aller à…';

  @override
  String get navSection => 'Section';

  @override
  String get navShowSections => 'Afficher la liste des sections';

  @override
  String get navUndo => 'Annuler';

  @override
  String get navUntitled => 'Sans titre';

  @override
  String nbCheckingPageProgress(int done, int total) {
    return 'Vérification de la page $done sur $total…';
  }

  @override
  String get nbCheckingPages => 'Vérification des pages…';

  @override
  String get nbConfirmBin =>
      'Mettre à la corbeille ? Vous pourrez le restaurer d\'ici.';

  @override
  String get nbConfirmBinShared =>
      'Ce carnet est dans un dossier partagé. Le retirer de cet appareil le laisse dans le dossier et sur vos autres appareils : vous pouvez le rajouter à tout moment avec Ouvrir.';

  @override
  String get nbRemoveFromComputer => 'Retirer de cet appareil';

  @override
  String get nbDeleteEverywhere => 'Supprimer partout…';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return 'Supprimer « $title » partout ?';
  }

  @override
  String get nbDeleteEverywhereBody =>
      'Il sera supprimé du dossier partagé et disparaîtra de tous les appareils qui l\'utilisent. C\'est irréversible.';

  @override
  String get nbDeleteEverywhereConfirm => 'Supprimer partout';

  @override
  String nbRemoveSharedTitle(String title) {
    return 'Retirer « $title » de cet appareil ?';
  }

  @override
  String get nbRemoveSharedBody =>
      'Il reste dans le dossier partagé et sur vos autres appareils. Vous pouvez le rajouter à tout moment avec Ouvrir.';

  @override
  String get nbCoreMissing =>
      'L\'import OneNote a besoin du cœur Rust — compilez onote_core.dll (voir rust/onote_core/INTEGRATION.md).';

  @override
  String get nbCreate => 'Créer';

  @override
  String get nbDuplicate => 'Dupliquer';

  @override
  String nbDuplicateGroup(int copies, String title, int pages, String size) {
    return '$copies copies de « $title » · $pages pages chacune · $size récupérés';
  }

  @override
  String get nbDuplicates =>
      'Doublons possibles · même titre et même nombre de pages';

  @override
  String get nbDuplicatesHint =>
      'Gardez le plus gros — le plus petit vient en général d\'une importation interrompue. Les copies supprimées vont à la corbeille.';

  @override
  String get nbGetStarted => 'Commencer';

  @override
  String get nbImport => 'Importer';

  @override
  String get nbImportBusy =>
      'Une importation est déjà en cours — une à la fois.';

  @override
  String get nbImportGit => 'Depuis une adresse git';

  @override
  String get nbImportDriveFolder => 'Ouvrir depuis un dossier Drive';

  @override
  String get nbImportInto => 'Importer dans un nouveau carnet';

  @override
  String get nbImportMarkdown => 'Dossier Markdown';

  @override
  String get nbImportOne => 'Section OneNote (.one)';

  @override
  String get nbImportOnepkg => 'Carnet OneNote (.onepkg)';

  @override
  String get nbImportStarted =>
      'Importation en arrière-plan — continuez ; la carte dans le coin préviendra quand ce sera fini.';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return 'Importé $what depuis OneNote.$strokeNote';
  }

  @override
  String nbImportedNamed(String name) {
    return '$name importé';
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
  String nbImportedProgress(String done) {
    return 'Importé $done';
  }

  @override
  String nbInBin(int days) {
    return 'Dans la corbeille · supprimé au bout de $days jours';
  }

  @override
  String get nbMoveToBin => 'Mettre à la corbeille';

  @override
  String get nbNameHint => 'Nom du carnet';

  @override
  String get nbNeedsNativeCore =>
      'L\'import OneNote a besoin du cœur Rust — compilez onote_core.dll et placez-le à côté de l\'application.';

  @override
  String get nbNew => 'Nouveau';

  @override
  String get nbNewTitle => 'Nouveau carnet';

  @override
  String get nbNoMarkdown => 'Aucun fichier Markdown trouvé dans ce dossier.';

  @override
  String get nbNothingToRepair =>
      'Rien à réparer — toutes les pages sont à jour.';

  @override
  String get nbOneFileEmpty =>
      'Impossible de lire quoi que ce soit dans ce fichier .one.';

  @override
  String get nbOnePkgFileType => 'Paquet de carnet OneNote';

  @override
  String nbOpenCount(int count) {
    return '$count ouverts';
  }

  @override
  String get nbOpenThis => 'Ouvrir ce carnet';

  @override
  String nbReadFileFailed(String reason) {
    return 'Impossible de lire ce fichier : $reason';
  }

  @override
  String nbReadFolderFailed(String reason) {
    return 'Impossible d\'importer ce dossier : $reason';
  }

  @override
  String get nbReadingFolder => 'Lecture du dossier…';

  @override
  String get nbRename => 'Renommer';

  @override
  String get nbRepair => 'Réparer';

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
  String objectRowBackground(String kind) {
    return 'Fond : $kind';
  }

  @override
  String get objectRowBackgroundBlank => 'blanc';

  @override
  String get objectRowBackgroundDotted => 'pointillé';

  @override
  String get objectRowBackgroundGrid => 'quadrillé';

  @override
  String get objectRowBackgroundRuled => 'ligné';

  @override
  String get objectRowCanvasMode =>
      'Mode canevas : sans limites — cliquez pour les pages';

  @override
  String get objectRowCharacters => 'Caractères';

  @override
  String get objectRowCharactersNoSpaces => 'Sans les espaces';

  @override
  String get objectRowLandscape => 'Paysage';

  @override
  String get objectRowLandscapeSuffix => ' paysage';

  @override
  String objectRowMinutes(int n) {
    return '$n min';
  }

  @override
  String objectRowPageMode(String paper, String landscape) {
    return 'Mode page : $paper$landscape — cliquez pour le canevas';
  }

  @override
  String get objectRowPaperSize => 'Format du papier';

  @override
  String get objectRowReadingTime => 'Temps de lecture';

  @override
  String get objectRowSnapOff =>
      'Aligner sur la grille : NON — placement libre';

  @override
  String get objectRowSnapOn =>
      'Aligner sur la grille : OUI (visible pendant le déplacement)';

  @override
  String get objectRowWordCount =>
      'Mots sur cette page — cliquez pour les caractères et le temps de lecture';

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
  String get objectRowZoomFit => 'Ajuster le zoom au contenu';

  @override
  String get objectRowZoomIn => 'Zoomer  (Ctrl+=)';

  @override
  String get objectRowZoomOut => 'Dézoomer  (Ctrl+-)';

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent %';
  }

  @override
  String get objectRowZoomReset =>
      'Revenir à 100 % et en haut de la page  (Ctrl+0)';

  @override
  String get onboardingCloudAction => 'Se connecter';

  @override
  String get onboardingCloudBody =>
      'Connectez-vous à Microsoft et choisissez un carnet. Rien à exporter au préalable, et cela fonctionne sur n\'importe quel appareil.';

  @override
  String get onboardingCloudTitle => 'Importer des notes depuis OneNote';

  @override
  String get onboardingExportMacNote =>
      'Sur un Mac, ou avec seulement la version du Store : exportez section par section en .one, ou demandez à une machine Windows de faire le .onepkg. Openote ne se connecte jamais à votre compte Microsoft — il lit seulement le fichier que vous lui donnez.';

  @override
  String get onboardingExportSteps =>
      '1. Ouvrez OneNote pour Windows (l\'application de bureau — les versions Store et web ne peuvent pas exporter).\n2. Laissez le carnet finir de se synchroniser, pour tout avoir sur cette machine.\n3. Fichier ▸ Exporter ▸ Carnet ▸ Package OneNote (*.onepkg), puis Exporter.\n4. Revenez ici et choisissez ce fichier.';

  @override
  String get onboardingExportTitle => 'Exporter depuis OneNote';

  @override
  String get onboardingFreshAction => 'Commencer à zéro';

  @override
  String get onboardingFreshBody =>
      'Un carnet vide, prêt à l\'emploi. Vous pourrez importer vos notes plus tard.';

  @override
  String get onboardingFreshTitle => 'Commencer un nouveau carnet';

  @override
  String get onboardingImportDone => 'Votre carnet est prêt';

  @override
  String get onboardingImportRunning =>
      'Continuez — cela tourne en arrière-plan, et la carte dans le coin préviendra quand ce sera fini.';

  @override
  String onboardingImportingFile(String fileName) {
    return 'Importation de $fileName';
  }

  @override
  String get onboardingNoNativeCore =>
      'L\'import OneNote a besoin du cœur natif, que cette version ne contient pas.';

  @override
  String get onboardingOneNoteAction => 'Choisir un fichier…';

  @override
  String get onboardingOneNoteBody =>
      'Pages, mise en forme, images, encre et étiquettes depuis un .onepkg. Tourne en arrière-plan — continuez pendant ce temps.';

  @override
  String get onboardingOneNoteHideSteps => 'Masquer les étapes';

  @override
  String get onboardingOneNoteHowTo => 'Comment exporter ?';

  @override
  String get onboardingOneNoteTitle => 'Récupérer des notes depuis OneNote';

  @override
  String get onboardingOnePkgFileType => 'Paquet de carnet OneNote';

  @override
  String get onboardingOpenFailed => 'Openote n\'a pas pu ouvrir ce carnet.';

  @override
  String onboardingReadFailed(String reason) {
    return 'Impossible de lire ce fichier : $reason';
  }

  @override
  String get onboardingStartWriting => 'Commencer à écrire';

  @override
  String get onboardingStep1Body =>
      'Cliquez n\'importe où et écrivez — la zone apparaît là où vous avez cliqué, et seulement quand vous tapez. Déplacez-la par la barre du haut, et faites glisser des images d\'où vous voulez.';

  @override
  String get onboardingStep1Title => 'La page est un canevas';

  @override
  String get onboardingStep2Body =>
      'Tapez 1/2 ou appuyez sur Alt+= : la vraie notation se construit à mesure que vous écrivez, dans sa propre zone ou en pleine phrase. L\'onglet Dessiner accepte le stylet, le doigt ou la souris.';

  @override
  String get onboardingStep2Title =>
      'Les maths et le dessin, au milieu des mots';

  @override
  String get onboardingStep3Body =>
      'Un fichier ouvert et lisible par carnet — sans compte, sans enfermement. Mettez-le dans un dossier que votre cloud synchronise déjà et tous vos appareils resteront d\'accord.';

  @override
  String get onboardingStep3Title =>
      'Vos notes sont un fichier qui vous appartient';

  @override
  String get onboardingSyncAction => 'Configurer…';

  @override
  String get onboardingSyncBodyAlso =>
      'Aucun de ceux-là ? Choisissez le dossier vous-même.';

  @override
  String get onboardingSyncBodyFirst =>
      'Drive, OneDrive, iCloud, Dropbox, Syncthing, un NAS — ou un dépôt GitHub.';

  @override
  String get onboardingSyncTitle => 'Synchroniser avec un autre appareil';

  @override
  String get oneNoteCloudContinue => 'Continuer avec Microsoft';

  @override
  String get oneNoteCloudEmpty => 'Aucun carnet trouvé sur ce compte.';

  @override
  String get oneNoteCloudIntro =>
      'Openote lira vos carnets OneNote. Il ne peut pas les modifier.';

  @override
  String get oneNoteCloudLoading => 'Recherche de vos carnets…';

  @override
  String get oneNoteCloudNoInk =>
      'Les tableaux sont ajustés à la page plutôt que conservés à leur largeur exacte, et la couleur et la police du texte ne sont pas reprises.';

  @override
  String get oneNoteCloudOther => 'Utiliser un autre compte';

  @override
  String get oneNoteCloudSignIn => 'Se connecter à Microsoft';

  @override
  String get oneNoteCloudSigningIn => 'En attente de votre navigateur…';

  @override
  String get oneNoteCloudTitle => 'Importer un carnet depuis OneNote';

  @override
  String get oneNoteFileBody =>
      'Sans connexion, et la copie la plus fidèle : les tableaux conservent leur largeur exacte. Il vous faudra OneNote sous Windows pour exporter le carnet au préalable.';

  @override
  String get oneNoteFileTitle => 'Utiliser un fichier exporté';

  @override
  String get oneNotePickTitle => 'Quel carnet ?';

  @override
  String get oneNoteSignInBody =>
      'Choisissez un carnet et il arrive directement, sans rien exporter. Fonctionne sur n\'importe quel appareil.';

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
  String get settingsAi => 'Accès de l\'IA';

  @override
  String get settingsAiOff =>
      'Non — connectez Claude ou d\'autres assistants IA.';

  @override
  String get settingsAiOn => 'Oui — l’IA de cet appareil peut lire vos notes.';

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
  String get settingsUiScale => 'Taille de l\'interface';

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
  String get settingsPenButtonHint => 'Maintenez-le pour emprunter cet outil.';

  @override
  String get settingsPenTest => 'Test du stylet et du tactile';

  @override
  String get settingsPenTestHint =>
      'Ce que votre stylet et ses boutons signalent.';

  @override
  String get settingsShortcuts => 'Raccourcis clavier';

  @override
  String get settingsShortcutsHint => 'Ctrl+/';

  @override
  String get settingsReportProblem =>
      'Signaler un problème ou proposer une idée';

  @override
  String get settingsReportProblemHint =>
      'Ouvre GitHub. Un compte GitHub gratuit est nécessaire.';

  @override
  String get settingsSpellCheck => 'Correcteur orthographique';

  @override
  String get settingsTheme => 'Thème';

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
      'Passe d’un aspect clair à un aspect sombre quand l’appareil le fait.';

  @override
  String get settingsWhenLight => 'Quand mon appareil est clair';

  @override
  String get settingsWhenDark => 'Quand mon appareil est sombre';

  @override
  String get settingsThemeGallery => 'Apparences';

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
  String get settingsThemeSystem => 'Système';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsTouchDrawing => 'Dessiner au doigt';

  @override
  String get settingsTouchDrawingHint =>
      'À deux doigts, c’est toujours déplacer et zoomer.';

  @override
  String settingsUpToDate(String version) {
    return 'Vous êtes à jour ($version est la version la plus récente).';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => 'Visite guidée';

  @override
  String get settingsWelcomeTourHint =>
      'Trois minutes sur le fonctionnement du canevas.';

  @override
  String get settingsWhatsNew => 'Nouveautés';

  @override
  String get settingsWriting => 'Écriture et dessin';

  @override
  String get shellAlreadyUpToDate => 'Déjà à jour.';

  @override
  String get shellCheatSheet =>
      'V sélection · T texte · P stylo · H surligneur · E gomme · Ctrl+Z annuler · Ctrl+molette zoom';

  @override
  String get shellCloseEsc => 'Fermer (Échap)';

  @override
  String get shellCreateFirstPage => 'Créez votre première page';

  @override
  String get shellDemoNothingSaved => 'Démo — rien n’est enregistré';

  @override
  String get shellEmptyBody =>
      'Tout ce que vous faites ici reste sur votre appareil,\ndans un format ouvert qui vous appartient.';

  @override
  String get shellEmptyTitle => 'Une page ouverte vous attend';

  @override
  String get shellFindOnThisPage => 'Chercher dans cette page…';

  @override
  String get shellHeadingsHint =>
      'Commencez une ligne par # pour en faire un titre — le plan se construit tout seul pendant que vous écrivez.';

  @override
  String get shellLinkedFrom => 'Liée depuis';

  @override
  String get shellLinksTo => 'Pointe vers';

  @override
  String get shellNextMatch => 'Résultat suivant (Entrée)';

  @override
  String get shellNoBacklinks => 'Aucune page ne pointe encore ici.';

  @override
  String get shellNoHeadings => 'Aucun titre sur cette page.';

  @override
  String get shellNoLinks => 'Cette page ne pointe encore nulle part.';

  @override
  String get shellNoMatches => 'Aucun résultat';

  @override
  String get shellNoTags => 'Pas encore d\'étiquette dans ce carnet.';

  @override
  String get shellNothingReplaced => 'Rien n\'a été remplacé';

  @override
  String shellPageLocked(String title) {
    return '« $title » est verrouillée';
  }

  @override
  String get shellPreviousMatch => 'Résultat précédent (Maj+Entrée)';

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications récupérées',
      one: '1 modification récupérée',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => 'Remplacer';

  @override
  String get shellReplaceAll => 'Tout';

  @override
  String get shellReplaceWith => 'Remplacer par…';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count occurrences remplacées',
      one: '1 occurrence remplacée',
    );
    return '$_temp0';
  }

  @override
  String shellRustLinked(String build) {
    return 'Le cœur Rust (onote-core) est relié et calcule l\'empreinte du contenu de cette page à l\'enregistrement.\n$build';
  }

  @override
  String get shellRustMissing =>
      'Fonctionne avec le moteur Dart pur. Compilez la bibliothèque onote-core pour relier le cœur Rust.';

  @override
  String get shellSavedLocally =>
      'Cette page est enregistrée dans votre fichier .onote local.';

  @override
  String get shellSavedOnDevice => 'Enregistré sur cet appareil';

  @override
  String get shellSaving => 'Enregistrement…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag  ($count)';
  }

  @override
  String get shellTagTheLine => 'Étiqueter la ligne où vous êtes';

  @override
  String get shellTagsHint =>
      'Les étiquettes marquent une ligne — à faire, important, question, définition — pour la retrouver, la réviser ou lui donner une échéance.';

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
  String get touchDrawAuto => 'Auto (le stylet prend la main)';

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
  String get updateSavedClosing =>
      'Vos notes sont enregistrées. Openote va se fermer, se mettre à jour, puis se rouvrir.';

  @override
  String get updateWillRestart =>
      'Vos notes seront enregistrées d’abord. Openote se ferme pendant l’installation, puis se rouvre tout seul.';

  @override
  String get updateInstallYourself =>
      'Vous devrez la télécharger et l’installer vous-même.';

  @override
  String get updateNotNow => 'Pas maintenant';

  @override
  String get updateNow => 'Mettre à jour';

  @override
  String get updateDownload => 'Télécharger';

  @override
  String get settingsGrammarCheck => 'Vérifier la grammaire';

  @override
  String get settingsAutoCorrect =>
      'Corriger les petites fautes de frappe en écrivant';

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
      'La grammaire, la correction des fautes de frappe et les majuscules ne fonctionnent pour l’instant qu’en anglais. Dans les autres langues, elles restent désactivées.';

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
  String get navOpening => 'Ouverture de ce carnet…';

  @override
  String get openFolderTitle => 'Ouvrir un carnet depuis un dossier';

  @override
  String get openFolderBody =>
      'Choisissez le dossier où sont rangés vos carnets, par exemple un dossier Google Drive, OneDrive ou Dropbox. Openote y cherche les carnets.';

  @override
  String get openFolderChoose => 'Choisir un dossier…';

  @override
  String get openFolderNone =>
      'Aucun carnet trouvé ici. Choisissez le dossier qui contient vos carnets, ou le dossier propre d’un carnet (son nom se termine par .onotebook).';

  @override
  String get openFolderLooking => 'Recherche de carnets…';

  @override
  String get openFolderAndroidHint =>
      'Choisissez le dossier où se trouvent vos carnets. Dans Google Drive, c’est en général celui qui s’appelle « Openote ». Touchez ensuite « Utiliser ce dossier ».';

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
  String get protectBetaHeadline =>
      'Bêta : cela cache la page dans Openote, mais ne la chiffre pas encore.';

  @override
  String get protectBetaBody =>
      'Pour l’instant, toute personne qui a le fichier de votre carnet peut quand même lire la page, et un code oublié ne peut pas être récupéré. Un vrai chiffrement est prévu.';

  @override
  String get protectPasscode => 'Code';

  @override
  String get protectPasscodeAgain => 'Confirmez le code';

  @override
  String get protectAskAgain => 'Le redemander…';

  @override
  String get protectLock => 'Verrouiller';

  @override
  String get protectEnterPasscode => 'Saisissez un code.';

  @override
  String get protectMismatch => 'Les deux saisies ne correspondent pas.';

  @override
  String get protectWrong => 'Ce n’est pas le bon code.';

  @override
  String get protectPolicyAlways => 'À chaque ouverture';

  @override
  String get protectPolicyTenMinutes => 'Pendant 10 minutes';

  @override
  String get protectPolicyOneHour => 'Pendant 1 heure';

  @override
  String get protectPolicySession => 'Jusqu’à la fermeture d’Openote';

  @override
  String get linkTitleNew => 'Lien';

  @override
  String get linkTitleEdit => 'Modifier le lien';

  @override
  String get linkTextToShow => 'Texte affiché';

  @override
  String get linkNothingSelected =>
      'Rien n’était sélectionné pour en faire un lien';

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
      'Cela ne ressemble pas à une adresse qu’Openote peut ouvrir. Essayez par exemple https://example.com';

  @override
  String get linkNoCaret => 'Placez d’abord le curseur à l’endroit du lien.';

  @override
  String get linkOneLine =>
      'Un lien doit tenir sur une seule ligne. Sélectionnez des mots sur une seule ligne.';

  @override
  String get linkOnObject =>
      'Une image, un tableau ou une carte ne peut pas porter de lien. Mettez-le plutôt sur des mots.';

  @override
  String get linkOnMaths =>
      'Une équation ne peut pas porter de lien : les crochets appartiennent aux maths.';

  @override
  String get linkBrackets =>
      'Le texte d’un lien ne peut pas contenir de crochets. Sélectionnez autre chose.';

  @override
  String get linkNested =>
      'Ce texte est déjà mis en forme ou lié. Sélectionnez des mots simples, ou cliquez dans le lien pour le modifier.';

  @override
  String get alertsTitle => 'Alertes avant les cours';

  @override
  String get alertsIntro =>
      'Openote peut s’afficher avant que quelque chose de votre emploi du temps commence. Il devine le type de chaque événement d’après son nom : choisissez les types pour lesquels vous voulez vraiment être interrompu.';

  @override
  String get alertsPreset => 'Me prévenir 10 minutes avant les cours';

  @override
  String get alertsAllOff => 'Tout désactiver';

  @override
  String get alertsWhileRunning =>
      'Les alertes s’affichent dans Openote, elles ne vous parviennent donc que lorsqu’il est ouvert. Ce que vous avez manqué vous attend dans ce panneau à la prochaine ouverture.';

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
  String get eventKindOther => 'Tout le reste';

  @override
  String get commonOk => 'OK';

  @override
  String get saveProblemNotAddedShort => 'Cet ajout n’a pas abouti';

  @override
  String get saveProblemNotAdded =>
      'Openote n’a pas pu enregistrer l’image ou le fichier que vous venez d’ajouter : il n’est donc pas dans votre carnet.\n\nVérifiez que le disque n’est pas plein et que le dossier du carnet n’est pas en lecture seule, puis collez-le ou déposez-le à nouveau.';

  @override
  String get saveProblemNotOnDriveShort => 'Pas encore sur Drive';

  @override
  String get saveProblemNotOnDrive =>
      'Vos modifications sont enregistrées sur ce téléphone. Elles n’ont pas pu être envoyées au dossier Drive pour l’instant (pas de connexion, ou dossier inaccessible) et le seront dès qu’il sera accessible.';

  @override
  String get saveProblemNotRecordedShort => 'Enregistré, mais pas consigné';

  @override
  String get saveProblemNotRecorded =>
      'Openote a enregistré vos notes sur cet appareil, mais n’a pas pu ajouter la modification à l’historique de ce carnet.\n\nL’historique est la copie que lisent vos autres appareils, vos sauvegardes et vos dossiers partagés : ils peuvent donc prendre du retard tant que le problème persiste. Rien de ce que vous avez écrit n’est perdu.\n\nVérifiez que le disque n’est pas plein, que le dossier du carnet n’est pas en lecture seule et qu’une application cloud comme OneDrive ou Google Drive en a terminé avec lui. Openote réessaie à chaque enregistrement.';

  @override
  String get saveProblemPageShort => 'Non enregistré — gardé en mémoire';

  @override
  String get saveProblemPage =>
      'Openote n’a pas pu enregistrer cette page sur votre appareil.\n\nVos modifications sont toujours à l’écran et Openote réessaiera la prochaine fois que vous taperez ou fermerez la fenêtre. La première fois que vous fermez la fenêtre, elle reste ouverte pour vous permettre de régler le problème ; si vous la fermez à nouveau, Openote quitte sans ces modifications.\n\nVérifiez que le disque n’est pas plein et que le carnet n’est pas ouvert dans un autre programme.';

  @override
  String get saveProblemPicturesShort => 'Des images manquent peut-être';

  @override
  String saveProblemPictures(int count) {
    return 'Openote conserve une seconde copie de chaque image et de chaque dessin dans le dossier propre à ce carnet, pour que vos autres appareils et vos sauvegardes puissent aussi les afficher.\n\nPour $count d’entre eux, Openote n’a trouvé de données intactes nulle part sur cet appareil — ni dans cette seconde copie, ni dans le fichier de travail du carnet. Tant qu’ils ne réapparaissent pas (depuis un autre appareil, une sauvegarde, ou en ajoutant l’image à nouveau), ils resteront vides partout où ils sont utilisés, sur cet appareil comme sur les autres.\n\nVérifiez que le disque n’est pas plein et que le dossier n’est pas en lecture seule, puis fermez le carnet et rouvrez-le. Openote réessaie à chaque ouverture.';
  }

  @override
  String get saveProblemListLockedShort => 'Liste des carnets verrouillée';

  @override
  String get saveProblemNewerShort => 'Lecture seule — Openote plus récent';

  @override
  String get saveProblemNewer =>
      'Ce carnet contient des modifications faites par une version plus récente d’Openote, que cette version ne sait pas lire.\n\nOpenote vous montre donc ce carnet sans le modifier. Tout son contenu est en sécurité et rien de ce que vous faites ici ne peut l’abîmer — mais ce que vous tapez maintenant ne sera pas conservé.\n\nMettez Openote à jour vers la dernière version pour pouvoir le modifier à nouveau.';

  @override
  String get saveProblemListShort => 'Liste des carnets non enregistrée';

  @override
  String get saveProblemList =>
      'Openote n’a pas pu enregistrer votre liste de carnets et vos réglages. La fenêtre restera ouverte la première fois que vous la fermerez. Vérifiez le disque et réessayez, ou fermez à nouveau la fenêtre pour quitter quand même.';

  @override
  String get mcpTitle => 'Accès IA';

  @override
  String get mcpIntro =>
      'Laissez un assistant IA — comme Claude — lire vos notes, y chercher, vous interroger et en faire des cartes mémoire. Cela ne fonctionne que lorsqu’Openote est ouvert, uniquement sur cet appareil, et tout ce qu’il ajoute est une modification normale : Ctrl+Z l’annule.';

  @override
  String get mcpPasscodeNote =>
      'Tout ce qui est protégé par un code reste privé : un assistant IA ne peut ni le voir ni le modifier, même lorsque vous l’avez déverrouillé. Un code verrouille Openote, pas le fichier lui-même : un outil d’IA capable d’ouvrir des fichiers sur votre appareil pourrait donc quand même le lire.';

  @override
  String mcpCouldNotStart(String error) {
    return 'Impossible de démarrer : $error';
  }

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
      'Un assistant IA cherche Openote au démarrage. Si le vôtre était déjà ouvert, redémarrez-le.';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name — configuré';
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
      'Le site web de ChatGPT ne peut pas être connecté : ses connecteurs tournent sur les serveurs d’OpenAI, qui ne voient pas votre appareil. Le bouton ci-dessus concerne l’application de bureau, qui lit ses réglages sur cet appareil. L’app Gemini est dans le même cas que le site — sa CLI a un bouton.';

  @override
  String get mcpCopyAddress => 'Copier l’adresse';

  @override
  String get mcpCopyConfiguration => 'Copier la configuration';

  @override
  String get mcpOtherTools => 'Autres outils d’IA (avancé)';

  @override
  String get mcpOtherToolsBody =>
      'Openote parle MCP, le standard qu’utilisent les outils d’IA pour se connecter aux applications. Tout outil compatible MCP peut s’en servir — la clé qu’elle contient est un mot de passe : ne la collez que dans des outils de confiance.';

  @override
  String mcpListening(String port) {
    return 'À l’écoute sur le port $port, sur cet appareil uniquement.';
  }

  @override
  String get mcpNotListening => 'Pas à l’écoute.';

  @override
  String get mcpCopyConfig => 'Copier la config';

  @override
  String get mcpCliIntro =>
      'Ou, pour les outils en ligne de commande, exécutez une fois :';

  @override
  String get mcpCopyCommand => 'Copier la commande';

  @override
  String get mcpCopied =>
      'Copié. La clé qu’il contient est un mot de passe — ne la collez que dans vos propres outils.';

  @override
  String get mcpChatGptUnreadable =>
      'Le fichier de réglages de ChatGPT n’a pas pu être lu, Openote n’y a donc pas touché. Les informations de connexion sous Avancé fonctionnent toujours.';

  @override
  String get mcpChatGptUnparsable =>
      'Le fichier de réglages de ChatGPT contient quelque chose qu’Openote ne comprend pas, il n’y a donc pas touché. Copiez la configuration sous Avancé et ajoutez-la à la main.';

  @override
  String mcpSaveFailed(String error) {
    return 'Impossible d’enregistrer la connexion : $error';
  }

  @override
  String get mcpChatGptSetUp =>
      'Configuré. Redémarrez l’application de bureau ChatGPT et Openote apparaîtra parmi ses serveurs MCP. Le site web ne peut pas s’en servir — seule une application sur cet appareil peut voir Openote.';

  @override
  String get mcpChatGptSavedOnly =>
      'Enregistré. Openote apparaîtra dès que l’application de bureau ChatGPT ou la CLI Codex sera installée sur cet appareil.';

  @override
  String mcpClientUnreadable(String name) {
    return 'Le fichier de réglages de $name n’a pas pu être lu, Openote n’y a donc pas touché. Les informations de connexion sous Avancé fonctionnent toujours dans tout outil compatible MCP.';
  }

  @override
  String mcpClientSetUp(String name) {
    return 'Configuré. Si $name est déjà ouvert, redémarrez-le — il cherche Openote au démarrage. Puis interrogez-le sur vos notes : essayez « interroge-moi sur ce que j’ai écrit cette semaine ».';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return 'Openote est prêt, mais $name ne semble pas encore installé sur cet appareil. Dès qu’il le sera, la connexion fonctionnera d’elle-même.';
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
          '$count cartes exportées — importez-les dans Anki avec Fichier ▸ Importer',
      one: '1 carte exportée — importez-la dans Anki avec Fichier ▸ Importer',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => 'Oublier le planning de ce paquet ?';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page':
            'Chaque carte de cette page redevient nouvelle. Vos notes ne sont pas modifiées.',
        'section':
            'Chaque carte de cette section redevient nouvelle. Vos notes ne sont pas modifiées.',
        'other':
            'Chaque carte du carnet entier redevient nouvelle. Vos notes ne sont pas modifiées.',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => 'Oublier';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartes réinitialisées',
      one: '1 carte réinitialisée',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => 'Terminer';

  @override
  String get studyDeckActions => 'Actions du paquet';

  @override
  String get studyExportAnki => 'Exporter vers Anki…';

  @override
  String get studySetExam => 'Définir la date d’examen…';

  @override
  String get studyChangeExam => 'Changer la date d’examen…';

  @override
  String get studyRemoveExam => 'Supprimer la date d’examen';

  @override
  String get studyForgetSchedule => 'Oublier le planning…';

  @override
  String get studyDue => 'à revoir';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartes',
      one: '1 carte',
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
  String studyReview(String count) {
    return 'Réviser $count';
  }

  @override
  String get studyAllCaughtUp => 'Tout est à jour.';

  @override
  String studyAllCaughtUpNext(String delay) {
    return 'Tout est à jour — prochaine carte dans $delay.';
  }

  @override
  String studyPracticeAll(String count) {
    return 'S’entraîner sur les $count';
  }

  @override
  String get studyPracticeNote =>
      'L’entraînement ne change pas votre planning.';

  @override
  String get studyThisSection => 'Étudier cette section';

  @override
  String studyExamWhen(String when) {
    return 'Examen $when';
  }

  @override
  String get studyKeepSchedule => 'Ces cartes gardent leur planning.';

  @override
  String get studyExamGoodLuck => 'Toutes les cartes vues. Bonne chance !';

  @override
  String studyExamUnseenToday(int count) {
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
    return 'Les $count vues — continuez les révisions.';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '$count à apprendre · $perDay par jour suffisent d’ici là';
  }

  @override
  String get studyExamToday => 'Examen aujourd’hui';

  @override
  String get studySeen => 'VUES';

  @override
  String studyNOfM(String n, String total) {
    return '$n sur $total';
  }

  @override
  String get studyAddExam => 'Ajouter une date d’examen';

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
    return 'Série de $days jours — continuez aujourd’hui';
  }

  @override
  String studyStreak(String days, String today) {
    return 'Série de $days jours · $today aujourd’hui';
  }

  @override
  String studyActivityTip(String days) {
    return 'Révisions des $days derniers jours';
  }

  @override
  String get studyDeck => 'Paquet';

  @override
  String get studyNoCards => 'Pas encore de cartes ici.';

  @override
  String get studyRecipeQuestion =>
      'Étiquetez une question. La ligne en retrait en dessous est la réponse.';

  @override
  String get studyRecipeDefinition =>
      'Étiquetez une définition écrite sous la forme « terme — sens ».';

  @override
  String get studyRecipeCloze =>
      'Surlignez une partie d’une ligne étiquetée pour la masquer à la place.';

  @override
  String get studyCardsAreNotes =>
      'Les cartes sont une vue de vos notes : modifier la note modifie la carte — il n’y a rien d’autre à entretenir.';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartes révisées',
      one: '1 carte révisée',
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
    return 'Prochaine carte dans $delay.';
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
  String get studyExamTodayDot => 'Examen aujourd’hui.';

  @override
  String studyUntilExam(String countdown) {
    return '$countdown avant l’examen.';
  }

  @override
  String studyUntilExamUnseen(String countdown, String count) {
    return '$countdown avant l’examen · $count encore jamais vues.';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Revoir ces $count',
      one: 'Revoir celle-ci',
    );
    return '$_temp0';
  }

  @override
  String studyKeepGoing(String count) {
    return 'Continuer — $count à revoir';
  }

  @override
  String get studyPracticeBadge => 'ENTRAÎNEMENT';

  @override
  String get studyShowAnswer => 'Afficher la réponse';

  @override
  String get studyOpenNote => 'Ouvrir la note';

  @override
  String get studyAnswerHidden => 'Réponse masquée';

  @override
  String get studyAnswer => 'RÉPONSE';

  @override
  String get cardQuestion => 'QUESTION';

  @override
  String get cardAnswer => 'RÉPONSE';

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
  String get studyFillBlank => 'TEXTE À TROUS';

  @override
  String studyExamMenu(String when, String countdown) {
    return 'Examen $when · $countdown…';
  }

  @override
  String get examDateTitle => 'Date d’examen';

  @override
  String examTitleFor(String section) {
    return 'Examen — $section';
  }

  @override
  String examRemoved(String date) {
    return 'Date d’examen supprimée ($date). Vos cartes sont inchangées.';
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
  String get examNoTime => 'Pas d’heure précise';

  @override
  String get examTimeOptional =>
      'Le compte à rebours et le plan de révision fonctionnent en jours entiers, l’heure est donc facultative.';

  @override
  String get examShownOnDay =>
      'Affichée le jour même. Le compte à rebours fonctionne toujours en jours entiers.';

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
    return 'Emploi du temps : $error. Dernière copie affichée.';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count remarques sur ce calendrier',
      one: '1 remarque sur ce calendrier',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => 'Tout afficher';

  @override
  String get planNothingOnDay => 'Rien ce jour-là.';

  @override
  String get planDoneReminder => 'Rappel fait';

  @override
  String get planEmptyHeadline => 'Rien de daté pour l’instant.';

  @override
  String get planEmptyBody =>
      'Tout ce qui a une date s’affiche ici — dates d’examen, tâches avec échéance, rappels, et votre emploi du temps si vous vous y abonnez.';

  @override
  String get planSetExam => 'Définir une date d’examen';

  @override
  String get planAddReminder => 'Ajouter un rappel';

  @override
  String get planSubscribe => 'S’abonner à un emploi du temps';

  @override
  String get planAddDate => 'Ajouter une date';

  @override
  String get planAddDateMenu => 'Ajouter une date…';

  @override
  String get planMenuReminder => 'Rappel…';

  @override
  String get planMenuExam => 'Date d’examen…';

  @override
  String get planMenuTask => 'Échéance sur cette page…';

  @override
  String get planMenuSubscribe => 'S’abonner à un emploi du temps…';

  @override
  String get planSettings => 'Réglages du planning';

  @override
  String get planChangeTimetable => 'Changer d’emploi du temps…';

  @override
  String get planAlerts => 'Alertes avant les cours…';

  @override
  String get planRemoveTimetable => 'Retirer l’emploi du temps';

  @override
  String get planCalendarNotesMenu => 'Remarques sur ce calendrier…';

  @override
  String get planTimetable => 'Emploi du temps';

  @override
  String planRefreshError(String name, String error) {
    return '$name — $error. Actualiser';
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
  String get planGoToNote => 'Aller à la note';

  @override
  String get planMoveToday => 'Déplacer à aujourd’hui';

  @override
  String get planMoveTomorrow => 'Déplacer à demain';

  @override
  String get planMoveWeek => 'Décaler d’une semaine';

  @override
  String get planPickDateMenu => 'Choisir une date…';

  @override
  String get planDeleteReminder => 'Supprimer le rappel';

  @override
  String get planClearDate => 'Effacer la date';

  @override
  String get planReadOnly => 'De votre calendrier — lecture seule';

  @override
  String get planWhichSection => 'Quelle section ?';

  @override
  String get planTagFirst =>
      'Étiquetez d’abord une ligne de cette page — elle pourra alors avoir une échéance.';

  @override
  String get planWhichLine => 'Quelle ligne reçoit l’échéance ?';

  @override
  String get planEmptyLine => '(ligne vide)';

  @override
  String get planDueDate => 'Échéance';

  @override
  String planReminderSet(String time, String when) {
    return 'Rappel prévu à $time $when. Openote vous préviendra s’il est ouvert — et vous dira sinon.';
  }

  @override
  String get planTimetableAdded =>
      'Emploi du temps ajouté. Il s’actualise à l’ouverture d’Openote.';

  @override
  String planCouldNotLoad(String error) {
    return 'Impossible de charger ce calendrier : $error';
  }

  @override
  String get planAboutCalendar => 'À propos de ce calendrier';

  @override
  String get planAboutCalendarBody =>
      'Openote lit les parties courantes d’un fichier de calendrier. Ce qu’il n’a pas pu lire — ou pas exactement — est listé ici au lieu d’être ignoré. Les heures sont affichées dans le fuseau horaire de votre appareil.';

  @override
  String get planPickDate => 'Choisir une date';

  @override
  String get planSnooze => 'Reporter';

  @override
  String get planSnooze10 => '10 minutes';

  @override
  String get planSnoozeHour => 'Une heure';

  @override
  String get planSnoozeEvening => 'Ce soir (3 heures)';

  @override
  String get planSnoozeTomorrow => 'Demain';

  @override
  String get planRemindMe => 'Me le rappeler';

  @override
  String get planReminderHint => 'Revoir la démonstration de 2.7';

  @override
  String get planIn30 => 'Dans 30 min';

  @override
  String get planInHour => 'Dans une heure';

  @override
  String get planThisEvening => 'Ce soir';

  @override
  String get planTomorrowMorning => 'Demain matin';

  @override
  String get planNudgeNote =>
      'Openote vous prévient tant qu’il est ouvert. S’il était fermé à l’heure dite, le rappel vous attend à la prochaine ouverture.';

  @override
  String get planSubscribeTitle => 'S’abonner à un calendrier';

  @override
  String get planSubscribeBody =>
      'Collez l’adresse du calendrier de votre emploi du temps universitaire, de Google Agenda, d’Outlook ou d’Apple Calendrier. Elle se termine généralement par .ics, et c’est la seule chose qu’Openote voit — aucune connexion, aucun accès à votre compte.';

  @override
  String get planReadOnlyNote =>
      'Lecture seule, dans un seul sens : Openote affiche votre emploi du temps à côté de vos notes et n’y écrit jamais rien.';

  @override
  String get planSubscribeButton => 'S’abonner';

  @override
  String get planNow => 'En cours';

  @override
  String get planNext => 'Ensuite';

  @override
  String get planThen => 'Puis';

  @override
  String get planUntitledEvent => '(événement sans titre)';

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
      'Le code s’exécute sur votre appareil et n’est pas entièrement isolé. N’exécutez que du code que vous comprenez et auquel vous faites confiance.';

  @override
  String get runWarningRun => 'Exécuter';

  @override
  String get runWarningDontRun => 'Ne pas exécuter';

  @override
  String get runWarningDontShow => 'Ne plus afficher';

  @override
  String get studyGettingReady => 'Préparation de vos cartes…';

  @override
  String get studyGettingReadyNote =>
      'Cela n’arrive qu’une fois par carnet et ne prend qu’un instant.';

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
    return 'Carnet déplacé vers $path. Ouvrez Openote sur votre autre appareil et ajoutez-le depuis le même dossier.';
  }

  @override
  String get syncMovedTitle => 'Déplacé – il reste une chose à faire';

  @override
  String syncMovedBody(String folder) {
    return 'Votre carnet est maintenant dans $folder, et vos autres appareils peuvent le récupérer dans le même dossier.';
  }

  @override
  String syncMovedCaveatNote(String folder) {
    return 'Openote ne peut pas modifier ce réglage à votre place : il appartient à $folder, pas à Openote. Sans lui, vos notes risquent de ne pas s’ouvrir hors connexion.';
  }

  @override
  String get syncOpenFolder => 'Ouvrir le dossier';

  @override
  String get syncGotIt => 'Compris';

  @override
  String syncCouldNotOpen(String path) {
    return 'Impossible d’ouvrir $path';
  }

  @override
  String get syncPickerConfirm => 'Synchroniser ici';

  @override
  String get syncPhonePickerFailed =>
      'Impossible d’ouvrir le sélecteur de dossiers sur ce téléphone.';

  @override
  String get syncStarting => 'Démarrage…';

  @override
  String get syncDriveDone =>
      'C’est fait. Ce carnet est dans votre Google Drive et se tiendra à jour tout seul.';

  @override
  String get syncDriveKeepTitle => 'Garder ce carnet dans Google Drive';

  @override
  String get syncDriveKeepBody =>
      'Choisissez un dossier dans votre Google Drive et touchez « Utiliser ce dossier ». Openote y crée un dossier pour ce carnet et le tient à jour, pour que vous puissiez l’ouvrir sur vos autres appareils. Sans connexion à un compte.';

  @override
  String get syncWorking => 'En cours…';

  @override
  String get syncChooseDriveFolder => 'Choisir un dossier Drive';

  @override
  String get syncNotOnDriveYet => 'Pas encore sur Drive';

  @override
  String get syncInGoogleDrive => 'Dans Google Drive';

  @override
  String get syncDriveFailedBody =>
      'Vos modifications sont en sécurité sur ce téléphone. Elles seront envoyées dès que Drive sera joignable.';

  @override
  String get syncCheckingDrive => 'Vérification de Drive…';

  @override
  String syncDriveAllIn(String when) {
    return 'Tout ce qui est sur ce téléphone est dans Drive. Vérifié $when.';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils ont modifié ce carnet le mois dernier.',
      one: '1 appareil a modifié ce carnet le mois dernier.',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      'Pour l’ouvrir sur un autre appareil : ouvrez-y la liste des carnets et choisissez Ouvrir. Openote le trouve dans votre dossier Google Drive.';

  @override
  String get syncCheckDriveNow => 'Vérifier Drive maintenant';

  @override
  String get syncBackUpHere => 'Sauvegarder ici';

  @override
  String get syncMirrorHere => 'Dupliquer ici';

  @override
  String get syncTitleSyncing => 'Synchronisé';

  @override
  String get syncTitleSetUp => 'Synchroniser ce carnet';

  @override
  String get syncIntro =>
      'Openote synchronise via un dossier que votre cloud tient déjà à jour : pas de compte, pas de connexion, et aucun accès au reste de votre stockage. Chaque appareil n’écrit que son propre fichier, donc vos appareils ne peuvent jamais produire de copie en conflit.';

  @override
  String get syncMoveElsewhereHeading => 'Le déplacer ailleurs';

  @override
  String get syncNoCloudFolders =>
      'Aucun dossier cloud détecté. Si vous utilisez Drive, OneDrive, iCloud, Dropbox, Nextcloud ou Syncthing, installez d’abord son application de bureau, ou choisissez n’importe quel dossier ci-dessous (un partage réseau ou une clé USB conviennent aussi).';

  @override
  String get syncChooseFolder => 'Choisir un dossier…';

  @override
  String get syncGitTitle => 'Synchroniser avec git';

  @override
  String get syncGitLocalOnly => 'Activé – cet appareil seulement';

  @override
  String get syncCopiesTitle => 'Copies supplémentaires';

  @override
  String get syncCopiesNone => 'Aucune';

  @override
  String syncCopiesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count configurées',
      one: '1 configurée',
    );
    return '$_temp0';
  }

  @override
  String get syncFilesTitle => 'Où sont les fichiers';

  @override
  String get syncFilesSubtitle => 'Tailles, chemins et restes';

  @override
  String get syncAutoPull => 'Récupérer les modifications automatiquement';

  @override
  String get syncAutoPullHint =>
      'Surveille les modifications des autres appareils et les intègre.';

  @override
  String get syncWatching => 'Ce carnet est surveillé.';

  @override
  String get syncNothingArrived => 'Rien n’est encore arrivé.';

  @override
  String syncLastChangeSeen(String when) {
    return 'Dernière modification vue $when.';
  }

  @override
  String syncLastPull(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dernière récupération $when ($count modifications).',
      one: 'Dernière récupération $when (1 modification).',
    );
    return '$_temp0';
  }

  @override
  String syncNotWatching(String reason) {
    return 'Non surveillé : $reason.';
  }

  @override
  String get syncWhyNotLogOff =>
      'le journal des modifications est désactivé dans cette version';

  @override
  String get syncWhyNotSwitchedOff =>
      'la récupération automatique est désactivée, ci-dessous';

  @override
  String get syncWhyNotNoNotebook => 'aucun carnet n’est ouvert';

  @override
  String get syncWhyNotNoLog =>
      'ce carnet n’a pas encore de journal des modifications';

  @override
  String get syncWhyNotNoOps =>
      'ce carnet n’a pas encore de dossier de modifications ; il apparaît au premier enregistrement';

  @override
  String get syncWhyNotUnwatchable => 'le dossier n’a pas pu être surveillé';

  @override
  String get syncOwnServer =>
      'Vous avez votre propre serveur ? Pointez Syncthing, Nextcloud ou une tâche rsync sur le même dossier : tout ce qui copie des fichiers fonctionne.';

  @override
  String get syncAddNotebook => 'Ajouter un carnet…';

  @override
  String syncWorkingFileTitle(String folder) {
    return 'Ce carnet garde un fichier de travail dans $folder';
  }

  @override
  String syncWorkingFileBody(String folder) {
    return 'Openote utilise ce fichier pour ouvrir ce carnet rapidement. Ce ne sont pas les notes elles-mêmes, et il doit rester sur cet appareil : pendant que $folder le copie, Openote est peut-être en train d’y écrire, ce qui peut endommager le carnet.\n\nLe déplacer ne change rien de visible. Vos notes restent dans $folder et continuent de se synchroniser avec vos autres appareils exactement comme maintenant.';
  }

  @override
  String syncMoveWorkingFileOut(String folder) {
    return 'Sortir le fichier de travail de $folder';
  }

  @override
  String get syncWorkingFileDetails =>
      'Le conteneur est une base SQLite en mode WAL. Ses fichiers annexes -wal et -shm sont répliqués indépendamment du fichier principal ; un client qui les copie de façon désynchronisée peut donc produire une base déchirée qui passe quand même PRAGMA integrity_check (ADR-0006 §2). Le déplacement copie le fichier dans votre espace de travail, fait d’abord un checkpoint du WAL, compare le SHA-256 des deux copies, et seulement ensuite supprime l’original et ses annexes. Le dossier .onotebook n’est pas touché.';

  @override
  String get syncWorkingFileMoved =>
      'C’est fait : le fichier de travail est de retour sur cet appareil, et vos notes se synchronisent toujours.';

  @override
  String syncInYourFolder(String folder) {
    return 'Dans votre dossier $folder';
  }

  @override
  String get syncNoOtherDevice =>
      'Aucun autre appareil ne l’a encore récupéré : installez Openote dessus et ouvrez-le depuis le même dossier.';

  @override
  String get syncMoveElsewhere => 'Déplacer ailleurs';

  @override
  String get syncMirrorsIntro =>
      'Un miroir garde une copie à jour ailleurs ; une sauvegarde conserve les dix derniers instantanés datés. Les deux vont dans un seul sens et ne sont jamais relus : vous pouvez donc les diriger vers un second cloud, un NAS ou une clé USB sans risque que deux appareils se disputent le même fichier.';

  @override
  String syncBackupKeeps(int count) {
    return 'Sauvegarde · garde $count';
  }

  @override
  String get syncMirror => 'Miroir';

  @override
  String syncMirrorUnreachable(String reason) {
    return 'Inaccessible lors de la dernière tentative : $reason';
  }

  @override
  String get syncRemoveCopy => 'Retirer';

  @override
  String get syncAddMirror => 'Ajouter un miroir…';

  @override
  String get syncAddBackup => 'Ajouter une sauvegarde…';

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
    return '$bad sur $total inaccessibles – voir la liste ci-dessus.';
  }

  @override
  String get syncRunNow => 'Lancer maintenant';

  @override
  String get syncUse => 'Utiliser';

  @override
  String get syncWhereLives => 'Où se trouve ce carnet';

  @override
  String get syncMeasuring => 'Mesure…';

  @override
  String get syncRowNotes => 'Notes';

  @override
  String get syncRowLog => 'Journal';

  @override
  String syncMediaIncluded(String size) {
    return 'dont $size de vidéos et d’enregistrements que vous avez copiés';
  }

  @override
  String syncStateSyncs(String folder) {
    return 'Le journal est dans votre dossier $folder, donc ce carnet atteint vos autres appareils.';
  }

  @override
  String syncStateHalf(String folder) {
    return 'Le fichier de notes est dans votre dossier $folder, mais pas le journal : il est donc renvoyé à chaque enregistrement sans vraiment se synchroniser. Utilisez « Déplacer ailleurs » ci-dessus pour mettre les deux en place.';
  }

  @override
  String syncStateGit(String remote) {
    return 'Les notes sont envoyées vers $remote. Le fichier de travail reste volontairement sur cet appareil : c’est justement ce que le journal évite, deux appareils qui en partagent un.';
  }

  @override
  String get syncStateLocal =>
      'Les deux sont uniquement sur cet appareil. Choisissez un dossier ci-dessus pour synchroniser ce carnet.';

  @override
  String get syncCompacting => 'Compactage…';

  @override
  String get syncReclaimSpace => 'Récupérer de l’espace';

  @override
  String get syncCouldNotTidy => 'Rangement impossible';

  @override
  String get syncNothingToReclaim => 'Rien à récupérer';

  @override
  String syncReclaimed(String size) {
    return '$size récupérés';
  }

  @override
  String get syncFindLeftovers => 'Chercher des restes…';

  @override
  String get syncConvertingInk => 'Conversion de l’écriture manuscrite…';

  @override
  String syncShrinkInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alléger l’écriture manuscrite sur $count pages',
      one: 'Alléger l’écriture manuscrite sur 1 page',
    );
    return '$_temp0';
  }

  @override
  String get syncCheckVideos => 'Chercher les vidéos inutilisées…';

  @override
  String get syncStorageUndo =>
      'Revenir à l’ancienne façon de stocker ce carnet…';

  @override
  String get syncStorageUpdate => 'Mettre à jour le stockage de ce carnet…';

  @override
  String get syncStorageUpdated =>
      'C’est fait. Ce carnet range désormais son fichier de travail à l’écart sur cet appareil, et vos notes sont dans le dossier voisin comme avant.';

  @override
  String get syncStorageReverted =>
      'C’est fait. Ce carnet est de nouveau stocké à l’ancienne.';

  @override
  String get syncUpdateTitle => 'Mettre à jour le stockage de ce carnet ?';

  @override
  String get syncUpdateBody =>
      'Openote garde deux choses pour chaque carnet : vos notes, dans le dossier propre du carnet, et un fichier de travail qui lui sert à les ouvrir vite.\n\nCette opération range le fichier de travail à sa place, à l’abri des regards et seulement sur cet appareil, et en fait quelque chose qu’Openote peut toujours reconstruire à partir de vos notes. Elle vérifie d’abord que vos notes décrivent vraiment tout ce que contient ce carnet, et s’arrête sans rien changer sinon.\n\nCe qui ne change pas : chaque page, image, dessin, fichier et enregistrement, votre corbeille et le partage avec vos autres appareils.\n\nCe que vous perdez : les copies automatiques de chaque page qu’Openote prenait toutes les dix minutes. Annuler, la corbeille et vos sauvegardes ne sont pas concernés.\n\nVous pourrez revenir en arrière depuis ce même panneau, sauf pour ces copies automatiques, qui disparaissent pour de bon.';

  @override
  String get syncNotNow => 'Pas maintenant';

  @override
  String get syncUpdateIt => 'Mettre à jour';

  @override
  String get syncUndoTitle => 'Revenir à l’ancienne façon ?';

  @override
  String get syncUndoBody =>
      'Cela remet le fichier de travail du carnet là où un Openote plus ancien le cherche, et y remet sa propre copie de chaque image et dessin.\n\nVos notes ne changent pas. Les copies automatiques de chaque page supprimées par la mise à jour ne peuvent pas revenir : elles ont été effacées à ce moment-là, pas maintenant.';

  @override
  String get syncPutBack => 'Revenir en arrière';

  @override
  String get syncCheckingPictures => 'Vérification de vos images…';

  @override
  String get syncTidyPictures => 'Ne plus garder les images en double…';

  @override
  String syncPicturesDone(String size, int count) {
    return 'C’est fait. $size libérés, et vos $count images et dessins sont en sécurité dans le dossier de ce carnet.';
  }

  @override
  String get syncTidyTitle => 'Ne plus garder les images en double ?';

  @override
  String get syncTidyBody =>
      'Chaque image et dessin de ce carnet est actuellement stocké deux fois : une fois dans le fichier de notes, et une fois dans le dossier du carnet, à côté.\n\nOpenote va supprimer la copie dans le fichier de notes. Celle du dossier du carnet est conservée : c’est elle que vos notes désignent, celle qui atteint vos autres appareils et celle que copient vos sauvegardes.\n\nChaque image est vérifiée d’abord, et l’opération s’arrête sans rien changer si une seule n’est pas en sécurité dans ce dossier. Si vous avez un jour besoin de la seconde copie, Openote peut la remettre.';

  @override
  String get syncRemoveExtraCopy => 'Supprimer la copie en trop';

  @override
  String get syncNotCreatedYet => 'pas encore créé';

  @override
  String get syncThisComputer => 'cet appareil';

  @override
  String get syncOpenContainingFolder => 'Ouvrir le dossier parent';

  @override
  String get syncLookingThroughNotes => 'Parcours de vos notes…';

  @override
  String get syncVideosAllUsed =>
      'Chaque vidéo de ce carnet est encore utilisée quelque part. Rien à libérer.';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vidéos que rien n’utilise',
      one: '1 vidéo que rien n’utilise',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      'Une vidéo encore sur une page, dans vos éléments supprimés, dans une version antérieure d’une page, dans un modèle ou utilisée sur un autre de vos appareils est laissée de côté. Tout comme les vidéos ajoutées le mois dernier. Cette suppression est définitive.';

  @override
  String syncFreed(String size) {
    return '$size libérés';
  }

  @override
  String syncDeleteVideos(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count vidéos ($size)',
      one: 'Supprimer 1 vidéo ($size)',
    );
    return '$_temp0';
  }

  @override
  String get syncLooking => 'Recherche…';

  @override
  String get syncNoLeftovers => 'Aucun fichier de carnet restant trouvé.';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers restants que rien n’utilise',
      one: '1 fichier restant que rien n’utilise',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => 'dossier partagé';

  @override
  String get syncLeftoversCaveat =>
      'Les fichiers d’un dossier partagé ne sont pas touchés : ils appartiennent peut-être à un autre appareil. Ouvrez le dossier pour les examiner vous-même.';

  @override
  String syncReclaimedToast(String size) {
    return '$size récupérés';
  }

  @override
  String syncDeleteLeftovers(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En supprimer $count sur cet appareil ($size)',
      one: 'En supprimer 1 sur cet appareil ($size)',
    );
    return '$_temp0';
  }

  @override
  String get syncGitPublicKey =>
      'C’est la moitié publique d’une clé. Choisissez le fichier du même nom, sans « .pub » à la fin.';

  @override
  String get syncGitMissing =>
      'Git n’est pas installé sur cet appareil, cette option n’est donc pas disponible ici. Il suffit de l’installer depuis git-scm.com.';

  @override
  String get syncGitIntro =>
      'Garde ce carnet dans un dépôt git et l’envoie au fil de votre travail. Vos notes y vont ; le fichier de travail qu’Openote garde sur cet appareil, non.';

  @override
  String get syncGitSwitch => 'Synchroniser ce carnet avec git';

  @override
  String get syncGitOrExisting => 'ou utilisez un dépôt existant';

  @override
  String get syncGitRemoteLabel => 'Adresse distante';

  @override
  String get syncGitRemoteHelper =>
      'Laissez vide pour garder un historique sur cet appareil seulement';

  @override
  String get syncGitUsualKey => 'Clé habituelle de cet appareil';

  @override
  String get syncGitOtherKey => 'Utiliser une autre clé…';

  @override
  String get syncGitChange => 'Modifier…';

  @override
  String get syncGitUsualKeyBack => 'Revenir à la clé habituelle';

  @override
  String get syncGitKeyNote =>
      'Utile seulement si ces notes sont sur un serveur où vous vous connectez avec un autre utilisateur que pour le reste de votre travail.';

  @override
  String get syncGitSyncing => 'Synchronisation…';

  @override
  String get syncGitSyncNow => 'Synchroniser maintenant';

  @override
  String syncGitSignedIn(String login) {
    return 'Connecté à GitHub en tant que $login. Openote garde le jeton dans le stockage de mots de passe de cet appareil et ne l’envoie qu’à GitHub : il n’est jamais écrit dans un simple fichier, le carnet ou son dépôt.';
  }

  @override
  String get syncGitNoPassword =>
      'Openote ne demande jamais votre mot de passe : il utilise le git déjà présent sur cet appareil avec la connexion que vous avez configurée. Si un envoi demande des identifiants non configurés, il le dira ici plutôt que de faire semblant de fonctionner.';

  @override
  String get syncGhTitle => 'Mettre ce carnet sur GitHub';

  @override
  String get syncGhIntro =>
      'Openote peut créer le dépôt et y envoyer vos notes. Il lui faut d’abord un jeton de GitHub : une page, une seule fois.';

  @override
  String syncGhNoBrowser(String url) {
    return 'Openote n’a pas pu ouvrir votre navigateur. Allez sur $url et créez-y un jeton.';
  }

  @override
  String get syncGhConnect => 'Connecter GitHub';

  @override
  String get syncGhPasteSteps =>
      'Sur la page qui vient de s’ouvrir, descendez tout en bas et appuyez sur « Generate token », puis copiez-le et collez-le ici. Openote n’a demandé que l’autorisation « repo ».';

  @override
  String get syncGhPasteLabel => 'Collez votre jeton';

  @override
  String get syncGhChecking => 'Vérification…';

  @override
  String get syncGhConnectButton => 'Connecter';

  @override
  String get syncGhRepoName => 'Nom du dépôt';

  @override
  String get syncGhPrivate => 'Le garder privé';

  @override
  String get syncGhPrivateYes => 'Vous seul pouvez le voir';

  @override
  String get syncGhPublicWarn =>
      'N’IMPORTE QUI SUR INTERNET POURRA LIRE CES NOTES';

  @override
  String get syncGhCreate => 'Créer et envoyer';

  @override
  String get syncGhSignOut => 'Se déconnecter';

  @override
  String get syncNameSaveFailed =>
      'Openote n’a pas pu enregistrer ce nom. Vos notes ne sont pas touchées.';

  @override
  String get syncNameLabel =>
      'Comment les autres doivent-ils appeler cet appareil ?';

  @override
  String get syncNameNote =>
      'Vos modifications s’affichent sous ce nom : toutes les personnes qui partagent le carnet peuvent le voir.';

  @override
  String get cloudCaveatGoogleDrive =>
      'Google Drive télécharge les fichiers à la demande. Activez « Disponible hors connexion » pour le dossier du carnet afin que vos notes fonctionnent sans connexion.';

  @override
  String get cloudCaveatOneDrive =>
      'Fichiers à la demande de OneDrive peut laisser des fichiers sous forme d’espaces réservés. Clic droit sur le dossier du carnet ▸ « Toujours conserver sur cet appareil ».';

  @override
  String get cloudCaveatICloud =>
      'iCloud peut retirer des fichiers qu’il croit inutilisés. Si un carnet semble vide au bout d’un moment, ouvrez son dossier dans le Finder pour le récupérer.';

  @override
  String get cloudCaveatDropbox =>
      'Si vous utilisez Smart Sync de Dropbox, réglez le dossier du carnet sur « Local ».';

  @override
  String get cloudCaveatSelfHosted =>
      'Bon choix pour l’auto-hébergement : tout reste sur des appareils que vous contrôlez.';

  @override
  String get nbdDifferentFolder => 'Un autre dossier…';

  @override
  String get nbdMoveFolder => 'Déplacer vers un autre dossier…';

  @override
  String get nbdBackups => 'Copies de sauvegarde';

  @override
  String get nbdAdvanced => 'Avancé';

  @override
  String get nbdGitOpenFirst => 'Ouvrez ce carnet pour configurer git.';

  @override
  String get nbdOnlyHere => 'Uniquement sur cet appareil';

  @override
  String get nbdOnlyHereHint =>
      'Placez-le dans un dossier cloud pour le garder à jour sur vos autres appareils.';

  @override
  String nbdDuplicateFailed(String reason) {
    return 'Impossible de dupliquer ce carnet : $reason';
  }

  @override
  String get nbdYourCloud => 'votre cloud';

  @override
  String nbdRemoveBody(String service) {
    return 'Il reste dans $service et sur vos autres appareils, et apparaît sous « Trouvé dans votre cloud », d’où vous pouvez le rouvrir.';
  }

  @override
  String get nbdOnlyNotebook =>
      'C’est votre seul carnet ici. Ajoutez-en d’abord un autre.';

  @override
  String get nbdRefuseUnsaved =>
      'Openote n’a pas pu enregistrer vos dernières modifications, le carnet est donc toujours là. Rien n’a été retiré.';

  @override
  String nbdRefuseUnsent(String service) {
    return 'Vos dernières modifications ne sont pas encore arrivées dans $service, le carnet est donc toujours là. Réessayez une fois en ligne.';
  }

  @override
  String get nbdRefuseNotCloud =>
      'Ce carnet n’est pas dans un dossier cloud : il n’y aurait aucun endroit d’où le rouvrir. Il est toujours là.';

  @override
  String nbdBinTitle(String title) {
    return 'Mettre « $title » à la corbeille ?';
  }

  @override
  String nbdBinBody(int days) {
    return 'Il va dans la corbeille. Vous pouvez le restaurer pendant $days jours.';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return 'Il va dans la corbeille de cet appareil, où vous pouvez le restaurer pendant $days jours. Il reste dans $service et sur vos autres appareils jusqu’à ce que vous le supprimiez définitivement, partout, depuis la corbeille.';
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
  String get nbmWhereLooks => 'Où Openote cherche des carnets';

  @override
  String get nbmLooksIntro =>
      'Openote ne cherche que dans les dossiers cochés. Décocher un dossier arrête seulement la recherche ; rien n’y change.';

  @override
  String get nbmAddFolder => 'Ajouter un dossier…';

  @override
  String get nbmThisComputerOnly => 'Cet appareil seulement';

  @override
  String get nbmHidden => 'Masqué de la barre latérale';

  @override
  String get nbmCheck => 'Vérifier les carnets';

  @override
  String get nbmAdd => 'Ajouter un carnet';

  @override
  String get nbmNewEmpty => 'Nouveau carnet vide';

  @override
  String get nbmOpenFolder => 'En ouvrir un depuis un dossier…';

  @override
  String get nbmImportFrom => 'Importer depuis';

  @override
  String get nbmKeepLargest => 'le plus grand, gardez celui-ci';

  @override
  String get nbmOpenNow => 'ouvert en ce moment';

  @override
  String get settingsNotebooks => 'Carnets et synchronisation';

  @override
  String get settingsNotebooksHint =>
      'Où se trouve chaque carnet et comment il se synchronise.';

  @override
  String get navNotebooksHeader => 'Carnets';

  @override
  String get navNotebookDetails => 'Synchronisation et stockage…';

  @override
  String get navHideNotebook => 'Masquer le carnet';

  @override
  String get navShowNotebook => 'Afficher le carnet';

  @override
  String navFoldNotebook(String name) {
    return 'Replier $name';
  }

  @override
  String navUnfoldNotebook(String name) {
    return 'Déplier $name';
  }

  @override
  String get navNotebookSynced => 'Synchronisé';

  @override
  String get navNotebookMenu => 'Menu du carnet';

  @override
  String get navNotebooksPlace => 'Carnets…';

  @override
  String get navRevealHidden => 'Afficher les carnets masqués';

  @override
  String get navTuckHidden => 'Masquer à nouveau les carnets masqués';

  @override
  String get navHidePages => 'Replier le navigateur';

  @override
  String get navShowPages => 'Afficher les pages';

  @override
  String get nbmDragToReorder => 'Faites glisser pour changer l’ordre';

  @override
  String get nbdSpaceTitle => 'Fichiers et espace';

  @override
  String nbdSpaceTotal(String size) {
    return '$size au total';
  }

  @override
  String get nbdPartFiles => 'Images, PDF et fichiers';

  @override
  String get nbdPartVideos => 'Vidéos et enregistrements';

  @override
  String get nbdPartChanges =>
      'Chaque modification, pour l’historique et la synchronisation';

  @override
  String get nbdPartPages => 'Pages, prêtes à ouvrir';

  @override
  String get nbdSpaceKeep =>
      'Tout cela fait partie du carnet. En supprimer une partie à la main ferait perdre des notes.';

  @override
  String nbdHalfSynced(String folder) {
    return 'Seule une partie de ce carnet est dans $folder, il ne se synchronise donc pas. Déplacez-le dans un autre dossier pour corriger cela.';
  }

  @override
  String get nbdTidyUp => 'Faire le ménage';

  @override
  String get nbdBackupsIntro =>
      'Un miroir est une copie à jour ailleurs ; une sauvegarde garde les dix dernières copies datées. Openote ne fait qu’y écrire et ne les relit jamais.';

  @override
  String get nbdServerHeading => 'Votre propre serveur';

  @override
  String get nbdOwnServer =>
      'Pointez Syncthing, Nextcloud ou rsync vers le dossier du carnet. Tout ce qui copie des fichiers convient.';

  @override
  String get nbdLocations => 'Emplacements exacts';

  @override
  String get nbdLocFile => 'Fichier du carnet';

  @override
  String get nbdLocFolder => 'Modifications, images et fichiers';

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
    return 'Tout le groupe de pages, $count pages';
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
  String get expSave => 'Choisir où enregistrer…';

  @override
  String get expNothing => 'Il n’y a rien à exporter ici.';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pages protégées par un code sont laissées de côté, car elles sont verrouillées.',
      one:
          '1 page protégée par un code est laissée de côté, car elle est verrouillée.',
    );
    return '$_temp0';
  }

  @override
  String get expMissing =>
      'Certaines images ou certains fichiers arrivent encore du cloud, la copie ne les contient donc pas.';

  @override
  String expWorking(int done, int total) {
    return 'Exportation… page $done sur $total';
  }

  @override
  String get navMenuExport => 'Exporter…';

  @override
  String get nbmOpenCopy => 'Ouvrir un fichier Openote…';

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
  String get copyEmpty =>
      'Ce fichier ne contient aucune page. Rien n’a été ajouté.';
}
