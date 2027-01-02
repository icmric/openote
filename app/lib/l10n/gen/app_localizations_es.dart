// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class LEs extends L {
  LEs([String locale = 'es']) : super(locale);

  @override
  String get drawSpace => 'Espacio';

  @override
  String get barToolSpace =>
      'Arrastra hacia abajo o hacia un lado para hacer sitio. Arrastra hacia atrás para quitarlo.';

  @override
  String atomNewerVersion(String version) {
    return 'Creado en Openote $version';
  }

  @override
  String get atomNewerVersionUnknown =>
      'Creado en una versión más reciente de Openote';

  @override
  String get atomUpdateToView => 'Actualiza Openote para verlo';

  @override
  String get barBackToEquation => 'Volver a las herramientas de ecuaciones';

  @override
  String barBadgeCount(int count) {
    return '$count';
  }

  @override
  String barBold(String keys) {
    return 'Negrita ($keys)';
  }

  @override
  String get barBulletList => 'Lista con viñetas';

  @override
  String get barCheckbox => 'Casilla';

  @override
  String get barClickIntoTextBox => 'Haz clic primero en un cuadro de texto';

  @override
  String get barDueDateChange => 'Cambiar la fecha de vencimiento';

  @override
  String get barDueDateClear => 'Quitar la fecha de vencimiento';

  @override
  String get barDueDatePickerConfirm => 'Poner';

  @override
  String get barDueDatePickerTitle => 'Fecha de vencimiento';

  @override
  String get barDueDateSet => 'Fecha de vencimiento';

  @override
  String get barEquationBadge => 'Ecuación';

  @override
  String get barEraserSplit => 'Borra solo donde frotas';

  @override
  String get barEraserWhole => 'Borra trazos enteros';

  @override
  String get barEscWhenDone => 'Pulsa Esc cuando termines';

  @override
  String get barExport => 'Exportar';

  @override
  String get barExportCanvas => 'Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => 'Solo el dibujo (.inkml)';

  @override
  String get barExportPdfPicture => 'PDF (como imagen)';

  @override
  String get barExportPrint => 'Imprimir';

  @override
  String get barFindOnPage => 'Buscar en la página';

  @override
  String barFindOnPageTip(String keys) {
    return 'Buscar en la página ($keys)';
  }

  @override
  String get barFontSizeDefault => 'Predeterminado';

  @override
  String barFontSizePt(String size) {
    return '$size pt';
  }

  @override
  String get barHeading1 => 'Título 1';

  @override
  String get barHighlight => 'Resaltado';

  @override
  String get barInkColourTitle => 'Color del lápiz';

  @override
  String get barInkHighlighterColourTitle => 'Color del marcador';

  @override
  String get barInkMoreColours => 'Más colores';

  @override
  String get barInkPickColour => 'Tomar un color de la página';

  @override
  String get barInkPickingHint => 'Haz clic en la página para tomar su color.';

  @override
  String get barInlineCode => 'Código en línea';

  @override
  String barItalic(String keys) {
    return 'Cursiva ($keys)';
  }

  @override
  String get barLassoHint => 'Rodea un dibujo para seleccionarlo';

  @override
  String get barNumberedList => 'Lista numerada';

  @override
  String get barPageOverview => 'Resumen de la página';

  @override
  String get barPlanner => 'Agenda';

  @override
  String barPlannerOverdue(int count) {
    return 'Agenda: $count para hoy o atrasadas';
  }

  @override
  String barPlannerToday(int count) {
    return 'Agenda: $count para hoy';
  }

  @override
  String get barQuote => 'Cita';

  @override
  String barRedo(String keys) {
    return 'Rehacer ($keys)';
  }

  @override
  String barRemindersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recordatorios',
      one: '1 recordatorio',
    );
    return '$_temp0 esperando';
  }

  @override
  String barSaveFailed(String reason) {
    return 'No se pudo guardar el archivo. $reason';
  }

  @override
  String get barSettings => 'Ajustes';

  @override
  String get barStrikethrough => 'Tachado';

  @override
  String get barStudy => 'Repasar';

  @override
  String barStudyDue(int due, int total, String countdown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total fichas',
      one: '1 ficha',
    );
    return '$due de $_temp0 para repasar en esta sección$countdown';
  }

  @override
  String get barStudyEmpty =>
      'Etiqueta una línea como Pregunta o Definición para crear fichas';

  @override
  String barStudyDeadlineCountdown(String when) {
    return ' · fecha límite $when';
  }

  @override
  String get barTabDraw => 'Dibujar';

  @override
  String get barTabHome => 'Inicio';

  @override
  String get barTabInsert => 'Insertar';

  @override
  String get barTabPage => 'Página';

  @override
  String get barTagLine => 'Etiquetar esta línea';

  @override
  String barTagged(String tags) {
    return 'Etiquetada: $tags';
  }

  @override
  String get barTextColour => 'Color del texto';

  @override
  String get barTextFont => 'Fuente';

  @override
  String get barTextSize => 'Tamaño del texto';

  @override
  String get barToolEraser => 'Borrador (E)';

  @override
  String get barToolHighlighter => 'Marcador (H)';

  @override
  String get barToolLasso => 'Lazo';

  @override
  String get barToolPen => 'Bolígrafo (P)';

  @override
  String get barToolSelect => 'Seleccionar (V)';

  @override
  String get barToolText => 'Texto (T)';

  @override
  String barUnderline(String keys) {
    return 'Subrayado ($keys)';
  }

  @override
  String barUndo(String keys) {
    return 'Deshacer ($keys)';
  }

  @override
  String canvasDeleteSelection(String keys) {
    return 'Eliminar ($keys)';
  }

  @override
  String canvasGroupSelection(String keys) {
    return 'Agrupar ($keys)';
  }

  @override
  String canvasUngroupSelection(String keys) {
    return 'Desagrupar ($keys)';
  }

  @override
  String get commandNotInDemo => 'No disponible en la demostración web';

  @override
  String get commonBack => 'Atrás';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonCopy => 'Copiar';

  @override
  String get commonDetailsAdvanced => 'Detalles (avanzado)';

  @override
  String get commonDone => 'Listo';

  @override
  String get commonNext => 'Siguiente';

  @override
  String get commonOff => 'No';

  @override
  String get commonOn => 'Sí';

  @override
  String get commonOpen => 'Abrir';

  @override
  String get commonSkip => 'Omitir';

  @override
  String importBringingIn(String name, int done, int total) {
    return 'Importando «$name»: $done de $total páginas…';
  }

  @override
  String get importCancelledLabel => 'Importación cancelada.';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas importadas.',
      one: '1 página importada.',
    );
    return '$_temp0';
  }

  @override
  String importDoneButLost(int count, String detail) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se importaron $count páginas. Sin importar: $detail.',
      one: 'Se importó 1 página. Sin importar: $detail.',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => 'Ese cuaderno no tiene páginas.';

  @override
  String get importFailedGeneric => 'No se pudo importar ese cuaderno.';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas por importar. Empezando…',
      one: '1 página por importar. Empezando…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se encontraron $count secciones. Revisándolas…',
      one: 'Se encontró 1 sección. Revisándola…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => 'Revisando el cuaderno…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Algo salió mal. Ya están $count páginas y Openote terminará el resto más tarde.',
      one:
          'Algo salió mal. Ya está 1 página y Openote terminará el resto más tarde.',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$detail Ya están $count páginas. Openote terminará el resto más tarde.',
      one: '$detail Ya está 1 página. Openote terminará el resto más tarde.',
    );
    return '$_temp0';
  }

  @override
  String get importReading => 'Leyendo el cuaderno…';

  @override
  String get importSigningIn => 'Iniciando sesión en OneNote…';

  @override
  String importStoppedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Detenido. Se importaron $count páginas. Puedes terminar más tarde.',
      one: 'Detenido. Se importó 1 página. Puedes terminar más tarde.',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => 'Deteniendo…';

  @override
  String importThrottled(int seconds) {
    return 'Microsoft pidió a Openote que vaya más despacio. Continúa en $seconds s.';
  }

  @override
  String get importThrottledSoon =>
      'Microsoft pidió a Openote que vaya más despacio. Continúa en breve.';

  @override
  String importWritingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importando $count páginas…',
      one: 'Importando 1 página…',
    );
    return '$_temp0';
  }

  @override
  String importWritingSection(String name) {
    return 'Importando «$name»…';
  }

  @override
  String get insertBoard => 'Tablero';

  @override
  String get insertBoardTip => 'Columnas de tarjetas que vas moviendo';

  @override
  String get insertCode => 'Código';

  @override
  String get insertEquation => 'Ecuación';

  @override
  String get insertFile => 'Archivo';

  @override
  String get insertFlashcardItem => 'Ficha';

  @override
  String get insertGroupImport => 'Importar';

  @override
  String get insertGroupLinkUp => 'Enlaces';

  @override
  String get insertGroupWrite => 'Escribir';

  @override
  String get insertLinkToPage => 'Enlazar a una página';

  @override
  String get insertPageLink => 'Enlace';

  @override
  String get insertPageWindow => 'Ventana';

  @override
  String get insertPdfAsCard => 'En un visor emergente';

  @override
  String get insertPdfAsCardTip =>
      'Pone un pequeño botón en la página. Haz clic en él para leer el PDF en el visor propio de Openote, sobre tus notas.';

  @override
  String get insertPdfFailed => 'No se pudo importar el PDF.';

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas importadas',
      one: '1 página importada',
    );
    return '$_temp0$where. Escribe en ellas con el lápiz y busca en su texto.';
  }

  @override
  String get insertPdfOntoThisPage => ' en esta página';

  @override
  String get insertPdfPerPage => 'Cada una en su propia página';

  @override
  String get insertPdfPrintout => 'Impreso en esta página';

  @override
  String get insertPdfSlides => 'PDF';

  @override
  String get insertPdfUnreadable => 'No se pudo leer el PDF.';

  @override
  String get insertPickImages => 'Imágenes';

  @override
  String get insertPickTables => 'Tablas';

  @override
  String get insertPickVideo => 'Vídeo y audio';

  @override
  String get insertPicture => 'Imagen';

  @override
  String get insertTable => 'Tabla';

  @override
  String get insertTableFromFile => 'De un archivo';

  @override
  String get insertTableFromFileTip => 'CSV o Excel';

  @override
  String get insertVideo => 'Vídeo';

  @override
  String get insertVideoTip => 'Una grabación, o cualquier enlace web';

  @override
  String mathSemanticLabel(String latex) {
    return 'Ecuación: $latex';
  }

  @override
  String get navBinEmpty => 'No hay nada borrado.';

  @override
  String navBinRetention(int days) {
    return 'Los elementos se borran definitivamente a los $days días.';
  }

  @override
  String get navColour => 'Color';

  @override
  String get navComingUp => 'Próximamente';

  @override
  String navDeleteForeverTitle(String title) {
    return '¿Borrar «$title» definitivamente?';
  }

  @override
  String get navDeletePermanently => 'Borrar definitivamente';

  @override
  String get navSectionsHeader => 'Secciones';

  @override
  String get navNewSectionOrGroup => 'Nueva sección o grupo';

  @override
  String get dropMoveAbove => 'Mover arriba';

  @override
  String get dropMoveBelow => 'Mover abajo';

  @override
  String get dropGroupTogether => 'Agrupar';

  @override
  String get dropMoveIntoGroup => 'Mover al grupo';

  @override
  String get dropMoveToSection => 'Mover a la sección';

  @override
  String get navBinEmptyAction => 'Vaciar';

  @override
  String get navBinEmptyTitle => '¿Vaciar la papelera?';

  @override
  String get navBinEmptyBody =>
      'Todo lo que contiene se borra definitivamente. No se puede deshacer.';

  @override
  String get navBinEmptySharedNote =>
      'Los cuadernos de una carpeta en la nube solo se quitan de este dispositivo.';

  @override
  String get navBinDeleteOneBody => 'No se puede deshacer.';

  @override
  String get navBinKeepsCloudCopy =>
      'Está en una carpeta en la nube, así que tus otros dispositivos conservan su copia.';

  @override
  String get navBinDeleteNotebookBody =>
      'Todas sus páginas se borran también. No se puede deshacer.';

  @override
  String get navBinKindPage => 'Página';

  @override
  String get navBinKindSection => 'Sección';

  @override
  String get navBinKindGroup => 'Grupo';

  @override
  String get navBinKindNotebook => 'Cuaderno';

  @override
  String navBinItemLine(String kind, String when) {
    return '$kind · $when';
  }

  @override
  String get reviewTitle => 'Revisar';

  @override
  String reviewChip(int count) {
    return '$count por revisar';
  }

  @override
  String get reviewChecking => 'Comprobando…';

  @override
  String fixNoticeRevert(String word) {
    return 'Volver a «$word»';
  }

  @override
  String reviewSubtitle(int count, String language) {
    return 'En esta página · $count por revisar · $language';
  }

  @override
  String get reviewSpelling => 'Ortografía';

  @override
  String get reviewGrammar => 'Gramática';

  @override
  String get reviewPunctuation => 'Puntuación';

  @override
  String get reviewFixAll => 'Corregir todo';

  @override
  String get reviewAccept => 'Aceptar';

  @override
  String get reviewIgnore => 'Omitir';

  @override
  String get reviewAddToDictionary => 'Añadir al diccionario';

  @override
  String get reviewNotInDictionary => 'No está en el diccionario';

  @override
  String get reviewRemove => 'Quitar';

  @override
  String get reviewAllClear => 'No hay nada que revisar.';

  @override
  String reviewFixedSpelling(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores de ortografía corregidos.',
      one: '1 error de ortografía corregido.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedGrammar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores gramaticales corregidos.',
      one: '1 error gramatical corregido.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedPunctuation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errores de puntuación corregidos.',
      one: '1 error de puntuación corregido.',
    );
    return '$_temp0';
  }

  @override
  String get navHideSections => 'Ocultar secciones';

  @override
  String get navRecent => 'Recientes';

  @override
  String get navFavourites => 'Favoritos';

  @override
  String get navHomeEmpty =>
      'Aquí aparecen las páginas que abres. Añade una página a favoritos desde su menú.';

  @override
  String get navRecentTip => 'Páginas recientes y favoritas';

  @override
  String get navLinkCopied => 'Enlace copiado.';

  @override
  String navLockedCannotDelete(String title) {
    return '«$title» está bloqueada. Quita primero su contraseña.';
  }

  @override
  String get navMenuAddFavourite => 'Añadir a favoritos';

  @override
  String get navMenuCopyLink => 'Copiar enlace';

  @override
  String get navMenuDuplicate => 'Duplicar';

  @override
  String get navMenuMakeSubpage => 'Convertir en subpágina';

  @override
  String get navMenuMoveBackOut => 'Subir un nivel';

  @override
  String get navMenuMoveDown => 'Bajar';

  @override
  String get navMenuMoveToGroup => 'Mover a un grupo';

  @override
  String get navMenuMoveUp => 'Subir';

  @override
  String get navMenuNewPage => 'Nueva página';

  @override
  String get navMenuPrint => 'Imprimir';

  @override
  String get navMenuPrintSection => 'Imprimir la sección';

  @override
  String get navMenuRemoveDeadline => 'Quitar la fecha límite';

  @override
  String get navMenuRemoveFavourite => 'Quitar de favoritos';

  @override
  String get navMenuRemovePasscode => 'Quitar la contraseña';

  @override
  String get navMenuRename => 'Renombrar';

  @override
  String get navMenuSetDeadline => 'Fijar la fecha límite';

  @override
  String get navMenuSortAZ => 'Ordenar por nombre';

  @override
  String get navMenuSortEdited => 'Ordenar por última edición';

  @override
  String navNewPageIn(String section) {
    return 'Nueva página en $section';
  }

  @override
  String get navNewSection => 'Nueva sección';

  @override
  String get navNewSectionGroup => 'Nuevo grupo';

  @override
  String get navNoGroupTopLevel => 'Sin grupo';

  @override
  String navNoMatches(String query) {
    return 'Sin resultados para «$query»';
  }

  @override
  String get navNoPages => 'Aún no hay páginas';

  @override
  String get navNoSections => 'Aún no hay secciones';

  @override
  String get navOpen => 'Abrir';

  @override
  String get navSeeAll => 'Ver todo';

  @override
  String navPasscodeRemoved(String title) {
    return 'Contraseña quitada de «$title».';
  }

  @override
  String get navRecycleBin => 'Papelera';

  @override
  String get navRestore => 'Restaurar';

  @override
  String get navSearchHint => 'Buscar';

  @override
  String get navShowSections => 'Mostrar secciones';

  @override
  String get navUndo => 'Deshacer';

  @override
  String navMovedToBin(String title) {
    return '«$title» se movió a la papelera.';
  }

  @override
  String get navUntitled => 'Sin título';

  @override
  String get defaultNotebookName => 'Mi cuaderno';

  @override
  String defaultSectionName(int number) {
    return 'Sección $number';
  }

  @override
  String defaultGroupName(int number) {
    return 'Grupo $number';
  }

  @override
  String get defaultPageName => 'Página sin título';

  @override
  String defaultCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String nbCheckingPageProgress(int done, int total) {
    return 'Comprobando la página $done de $total…';
  }

  @override
  String get nbCheckingPages => 'Comprobando las páginas…';

  @override
  String get nbRemoveFromComputer => 'Quitar de este dispositivo';

  @override
  String get nbDeleteEverywhere => 'Borrar en todas partes';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return '¿Borrar «$title» en todas partes?';
  }

  @override
  String get nbDeleteEverywhereBody =>
      'Se borra de la carpeta en la nube y de todos los dispositivos que la usan. No se puede deshacer.';

  @override
  String nbRemoveSharedTitle(String title) {
    return '¿Quitar «$title» de este dispositivo?';
  }

  @override
  String get nbCreate => 'Crear';

  @override
  String get nbDuplicate => 'Duplicar';

  @override
  String nbDuplicateGroup(int copies, String title, String size) {
    return '«$title» · $copies copias · $size por liberar';
  }

  @override
  String get nbDuplicates => 'Posibles duplicados';

  @override
  String get nbDuplicatesHint =>
      'Tienen el mismo nombre y número de páginas. Quédate con el más grande, porque uno más pequeño puede ser una importación sin terminar.';

  @override
  String get nbImportBusy =>
      'Ya hay una importación en marcha — de una en una.';

  @override
  String get nbImportGit => 'Dirección git';

  @override
  String get nbImportMarkdown => 'Carpeta de Markdown';

  @override
  String get nbImportStarted =>
      'Importando en segundo plano — sigue trabajando; la tarjeta de la esquina avisará cuando termine.';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return 'Importado $what desde OneNote.$strokeNote';
  }

  @override
  String nbImportedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas importadas',
      one: '1 página importada',
    );
    return '$_temp0';
  }

  @override
  String nbImportedPagesProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas importadas…',
      one: '1 página importada…',
    );
    return '$_temp0';
  }

  @override
  String get nbMoveToBin => 'Mover a la papelera';

  @override
  String get nbNameHint => 'Nombre del cuaderno';

  @override
  String get nbNewTitle => 'Cuaderno nuevo';

  @override
  String get nbNoMarkdown =>
      'No se han encontrado archivos Markdown en esa carpeta.';

  @override
  String get nbNothingToRepair => 'No hay nada que reparar.';

  @override
  String get nbOneFileEmpty => 'No se ha podido leer nada de ese archivo .one.';

  @override
  String get nbOnePkgFileType => 'Paquete de cuaderno de OneNote';

  @override
  String nbReadFileFailed(String reason) {
    return 'No se ha podido leer ese archivo: $reason';
  }

  @override
  String nbReadFolderFailed(String reason) {
    return 'No se ha podido importar esa carpeta: $reason';
  }

  @override
  String get nbReadingFolder => 'Leyendo la carpeta…';

  @override
  String get nbRename => 'Renombrar';

  @override
  String nbRepairFailed(String reason) {
    return 'La reparación ha fallado: $reason';
  }

  @override
  String nbRepaired(String boxes, String pages) {
    return 'Reparados $boxes en $pages.';
  }

  @override
  String nbRepairedBoxes(int blocks) {
    String _temp0 = intl.Intl.pluralLogic(
      blocks,
      locale: localeName,
      other: '$blocks cuadros',
      one: '1 cuadro',
    );
    return '$_temp0';
  }

  @override
  String nbRepairedPages(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String get nbTitle => 'Cuadernos';

  @override
  String get objectRowCharacters => 'Caracteres';

  @override
  String get objectRowCharactersNoSpaces => 'Sin espacios';

  @override
  String get objectRowLandscape => 'Horizontal';

  @override
  String objectRowMinutes(int n) {
    return '$n min';
  }

  @override
  String get objectRowPaperSize => 'Tamaño del papel';

  @override
  String get objectRowReadingTime => 'Tiempo de lectura';

  @override
  String get objectRowSnapOff => 'Ajustar a la cuadrícula: no';

  @override
  String get objectRowSnapOn => 'Ajustar a la cuadrícula: sí';

  @override
  String get objectRowWordCount => 'Recuento de palabras';

  @override
  String objectRowWordTally(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted palabras',
      one: '1 palabra',
      zero: 'sin palabras',
    );
    return '$_temp0';
  }

  @override
  String get objectRowWords => 'Palabras';

  @override
  String get objectRowZoomFit => 'Ajustar a la pantalla';

  @override
  String objectRowZoomIn(String keys) {
    return 'Acercar ($keys)';
  }

  @override
  String objectRowZoomOut(String keys) {
    return 'Alejar ($keys)';
  }

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent %';
  }

  @override
  String objectRowZoomReset(String keys) {
    return 'Restablecer el zoom ($keys)';
  }

  @override
  String get onboardingCloudAction => 'Iniciar sesión';

  @override
  String get onboardingCloudBody =>
      'Elige un archivo exportado o inicia sesión en Microsoft.';

  @override
  String get onboardingCloudTitle => 'Importar desde OneNote';

  @override
  String get onboardingFreshAction => 'Crear';

  @override
  String get onboardingFreshBody =>
      'Un cuaderno vacío. Puedes importar notas más tarde.';

  @override
  String get onboardingFreshTitle => 'Cuaderno nuevo';

  @override
  String get onboardingImportDone => 'Tu cuaderno está listo';

  @override
  String get onboardingImportRunning =>
      'Sigue con lo tuyo. La tarjeta de la esquina avisa cuando termine.';

  @override
  String onboardingImportingFile(String fileName) {
    return 'Importando $fileName';
  }

  @override
  String get onboardingNoNativeCore =>
      'Esta copia de Openote no puede importar archivos de OneNote.';

  @override
  String get onboardingOneNoteAction => 'Elegir archivo';

  @override
  String get onboardingOnePkgFileType => 'Paquete de cuaderno de OneNote';

  @override
  String get onboardingOpenFailed => 'No se pudo abrir ese cuaderno.';

  @override
  String get onboardingReadFailed => 'No se pudo leer ese archivo.';

  @override
  String get onboardingStartWriting => 'Empezar a escribir';

  @override
  String get onboardingStep1Body =>
      'Haz clic en cualquier lugar y escribe. Mueve un cuadro por su barra superior y arrastra imágenes dentro.';

  @override
  String get onboardingStep1Title => 'Escribe donde quieras';

  @override
  String onboardingStep2Body(String keys) {
    return 'Pulsa $keys para una ecuación, y 1/2 se convierte en una fracción. Dibuja con lápiz, dedo o ratón desde la pestaña Dibujar.';
  }

  @override
  String get onboardingStep2Title => 'Matemáticas y dibujo';

  @override
  String get onboardingStep3Body =>
      'Cada cuaderno es una carpeta en un formato abierto, sin necesidad de cuenta. Ponlo en una carpeta en la nube para usarlo en tus otros dispositivos.';

  @override
  String get onboardingStep3Title => 'Tus notas son tuyas';

  @override
  String get onboardingSyncAction => 'Configurar';

  @override
  String get onboardingSyncBodyAlso => '¿Ninguno de esos? Elige tú la carpeta.';

  @override
  String get onboardingSyncBodyFirst =>
      'Google Drive, OneDrive, iCloud, Dropbox, Syncthing o GitHub.';

  @override
  String get onboardingSyncTitle => 'Sincronizar con otro dispositivo';

  @override
  String get oneNoteCloudContinue => 'Continuar con Microsoft';

  @override
  String get oneNoteCloudEmpty => 'No hay cuadernos en esta cuenta.';

  @override
  String get oneNoteCloudLoading => 'Buscando tus cuadernos…';

  @override
  String get oneNoteCloudOther => 'Usar otra cuenta';

  @override
  String get oneNoteCloudSignIn => 'Iniciar sesión en Microsoft';

  @override
  String get oneNoteCloudSigningIn => 'Esperando a tu navegador…';

  @override
  String get oneNoteCloudTitle => 'Importar desde OneNote';

  @override
  String get oneNoteFileBody =>
      'Sin iniciar sesión. Exporta antes un cuaderno o una sección desde OneNote en Windows.';

  @override
  String get oneNoteFileTitle => 'Usar un archivo exportado';

  @override
  String get oneNotePickTitle => '¿Qué cuadernos?';

  @override
  String get oneNoteSignInBody =>
      'Funciona con una cuenta personal de Microsoft.';

  @override
  String get penButtonEraser => 'Borrador';

  @override
  String get penButtonLasso => 'Lazo';

  @override
  String get penButtonNothing => 'Nada';

  @override
  String get penButtonSelect => 'Seleccionar';

  @override
  String get settingsAbout => 'Acerca de';

  @override
  String get settingsAi => 'Acceso de la IA';

  @override
  String get settingsAiOff =>
      'Desactivado. Conecta Claude u otro asistente de IA.';

  @override
  String get settingsAiOn =>
      'Activado. Los asistentes de IA de este dispositivo pueden leer tus notas.';

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get settingsCheckUpdates => 'Buscar actualizaciones';

  @override
  String get settingsConnections => 'Conexiones';

  @override
  String get settingsDiagnostics => 'Diagnóstico';

  @override
  String get settingsHelp => 'Ayuda';

  @override
  String get settingsUiScale => 'Tamaño de la interfaz';

  @override
  String get settingsUiScaleHint =>
      'Hace toda la ventana más grande o más pequeña.';

  @override
  String settingsUiScaleLimited(String size) {
    return 'Se muestra al $size: esta ventana es demasiado pequeña para más.';
  }

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageAuto => 'Predeterminado del sistema';

  @override
  String get settingsLanguageContribute => 'Cómo añadir o corregir un idioma';

  @override
  String get settingsPenAndTouch => 'Lápiz y táctil';

  @override
  String get settingsPenButton => 'El botón lateral del lápiz';

  @override
  String get settingsPenButtonHint =>
      'La herramienta que tienes mientras lo mantienes pulsado.';

  @override
  String get settingsHoldToErase => 'Mantener quieto para borrar';

  @override
  String get settingsHoldToEraseHint => 'Borra hasta que levantes el lápiz.';

  @override
  String get settingsScribbleToErase => 'Garabatear para borrar';

  @override
  String get settingsScribbleToEraseHint =>
      'Garabatea sobre lo escrito para borrarlo.';

  @override
  String get settingsPenTest => 'Prueba de lápiz y táctil';

  @override
  String get settingsPenTestHint => 'Lo que informan tu lápiz y sus botones.';

  @override
  String get settingsShortcuts => 'Atajos de teclado';

  @override
  String get settingsReportProblem =>
      'Informar de un problema o proponer una idea';

  @override
  String get settingsReportProblemHint =>
      'Abre GitHub. Hace falta una cuenta gratuita de GitHub.';

  @override
  String get settingsContact => 'Contacto';

  @override
  String get settingsContactHint =>
      'Escribe a info@openote.org. Abre tu aplicación de correo.';

  @override
  String get settingsSpellCheck => 'Corrector ortográfico';

  @override
  String get appearanceNightInk => 'Tinta nocturna';

  @override
  String get appearanceMidnight => 'Medianoche';

  @override
  String get appearanceHighContrast => 'Alto contraste';

  @override
  String get settingsMatchComputer => 'Igual que mi dispositivo';

  @override
  String get settingsMatchComputerHint =>
      'Claro u oscuro, según tu dispositivo.';

  @override
  String get settingsWhenLight => 'Cuando mi dispositivo es claro';

  @override
  String get settingsWhenDark => 'Cuando mi dispositivo es oscuro';

  @override
  String get settingsThemeGallery => 'Temas';

  @override
  String settingsThemeFollowingLight(String name) {
    return 'Tu dispositivo es claro ahora mismo, así que Openote muestra $name.';
  }

  @override
  String settingsThemeFollowingDark(String name) {
    return 'Tu dispositivo es oscuro ahora mismo, así que Openote muestra $name.';
  }

  @override
  String get settingsFestive => 'Decoraciones de temporada';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsTouchDrawing => 'Dibujar con el dedo';

  @override
  String get settingsTouchDrawingHint =>
      'Dos dedos siempre mueven y hacen zoom.';

  @override
  String settingsUpToDate(String version) {
    return 'Está todo actualizado ($version).';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => 'Visita guiada';

  @override
  String get settingsWelcomeTourHint => 'Un breve recorrido por Openote.';

  @override
  String get settingsWhatsNew => 'Novedades';

  @override
  String get settingsWriting => 'Escritura y dibujo';

  @override
  String get shellAlreadyUpToDate => 'Todo al día.';

  @override
  String shellCloseEsc(String keys) {
    return 'Cerrar ($keys)';
  }

  @override
  String get shellCreateFirstPage => 'Nueva página';

  @override
  String get shellDemoNothingSaved => 'Demo. No se guarda nada.';

  @override
  String get shellEmptyBody =>
      'Todo lo que hagas aquí vive en tu dispositivo,\nen un formato abierto que es tuyo.';

  @override
  String get shellEmptyTitle => 'Aún no hay páginas';

  @override
  String get shellHeadingsHint =>
      'Empieza una línea con # para crear un título.';

  @override
  String get shellLinkedFrom => 'Enlazada desde';

  @override
  String get shellLinksTo => 'Enlaza a';

  @override
  String shellNextMatch(String keys) {
    return 'Coincidencia siguiente ($keys)';
  }

  @override
  String get shellNoBacklinks => 'Todavía no hay páginas que enlacen aquí.';

  @override
  String get shellNoHeadings => 'No hay títulos en esta página.';

  @override
  String get shellNoLinks => 'Esta página todavía no enlaza a nada.';

  @override
  String get shellNoMatches => 'Sin coincidencias';

  @override
  String get shellNoTags => 'Aún no hay etiquetas en este cuaderno.';

  @override
  String get shellNothingReplaced => 'No se ha reemplazado nada.';

  @override
  String shellPreviousMatch(String keys) {
    return 'Coincidencia anterior ($keys)';
  }

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se recibieron $count cambios.',
      one: 'Se recibió 1 cambio.',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => 'Reemplazar';

  @override
  String get shellReplaceAll => 'Reemplazar todo';

  @override
  String get shellReplaceWith => 'Reemplazar por';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se reemplazaron $count coincidencias.',
      one: 'Se reemplazó 1 coincidencia.',
    );
    return '$_temp0';
  }

  @override
  String get shellChangesSaved => 'Cambios guardados';

  @override
  String get shellSaving => 'Guardando…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag  ($count)';
  }

  @override
  String get shellTagsHint =>
      'Etiqueta una línea para encontrarla de nuevo, estudiarla o darle una fecha de vencimiento.';

  @override
  String get shellUnlock => 'Desbloquear';

  @override
  String get tableColumnLeft => 'Insertar columna a la izquierda';

  @override
  String get tableColumnRight => 'Insertar columna a la derecha';

  @override
  String get tableDeleteColumn => 'Eliminar columna';

  @override
  String get tableDeleteRow => 'Eliminar fila';

  @override
  String get tableRowAbove => 'Insertar fila encima';

  @override
  String get tableRowBelow => 'Insertar fila debajo';

  @override
  String get tagContact => 'Contacto';

  @override
  String get tagCritical => 'Urgente';

  @override
  String get tagCustom => 'Etiqueta';

  @override
  String get tagDefinition => 'Definición';

  @override
  String get tagIdea => 'Idea';

  @override
  String get tagImportant => 'Importante';

  @override
  String get tagQuestion => 'Pregunta';

  @override
  String get tagRemember => 'Recordar';

  @override
  String get tagTodo => 'Tarea';

  @override
  String get touchDrawAlways => 'Siempre';

  @override
  String get touchDrawAuto => 'Automático';

  @override
  String get touchDrawNever => 'Nunca';

  @override
  String updateAvailable(String version) {
    return 'Openote $version ya está disponible';
  }

  @override
  String updateYouHave(String version) {
    return 'Tienes la $version.';
  }

  @override
  String get updateDownloading => 'Descargando…';

  @override
  String updateDownloadingPercent(int percent) {
    return 'Descargando… $percent %';
  }

  @override
  String get updateWillRestart =>
      'Primero se guardan tus notas. Después Openote se cierra, se actualiza y vuelve a abrirse.';

  @override
  String get updateInstallYourself => 'Descárgalo e instálalo tú.';

  @override
  String get updateNotNow => 'Ahora no';

  @override
  String get updateNow => 'Actualizar ahora';

  @override
  String get updateDownload => 'Descargar';

  @override
  String get settingsGrammarCheck => 'Revisar la gramática';

  @override
  String get settingsAutoCorrect => 'Corregir erratas';

  @override
  String get settingsAutoCapitalize => 'Poner mayúscula al empezar frases';

  @override
  String get settingsSpellLanguage => 'Idioma de la ortografía';

  @override
  String get settingsSpellLanguageSystem => 'Predeterminado del sistema';

  @override
  String get settingsSpellLanguageOther => 'Otro idioma (sin revisar)';

  @override
  String get settingsEnglishAU => 'Inglés (Australia)';

  @override
  String get settingsEnglishGB => 'Inglés (Reino Unido)';

  @override
  String get settingsEnglishUS => 'Inglés (Estados Unidos)';

  @override
  String get settingsEnglishCA => 'Inglés (Canadá)';

  @override
  String get settingsEnglishIN => 'Inglés (India)';

  @override
  String get settingsWritingEnglishOnly =>
      'La gramática, la corrección de erratas y las mayúsculas solo funcionan en inglés.';

  @override
  String get barTabWrite => 'Escribir';

  @override
  String get insertNotYet => 'Aún no';

  @override
  String get barHideKeyboard => 'Ocultar el teclado';

  @override
  String get pageSheetBlank => 'Vacía';

  @override
  String get pageSheetGrid => 'Cuadrícula';

  @override
  String get pageSheetDots => 'Puntos';

  @override
  String get pageSheetRuled => 'Rayada';

  @override
  String get pageSheetPaper => 'Papel';

  @override
  String get pageSheetCanvas => 'Lienzo';

  @override
  String get pageSheetSnap => 'Ajustar';

  @override
  String get pageSheetFit => 'Encajar';

  @override
  String get navOpening => 'Abriendo cuaderno…';

  @override
  String get openFolderTitle => 'Abrir desde carpeta';

  @override
  String get openFolderBody =>
      'Elige la carpeta donde están tus cuadernos, por ejemplo una de Google Drive, OneDrive o Dropbox.';

  @override
  String get openFolderChoose => 'Elegir carpeta';

  @override
  String get openFolderNone =>
      'Ahí no hay cuadernos. Elige la carpeta que los contiene, o la carpeta de un cuaderno (termina en .onotebook).';

  @override
  String get openFolderLooking => 'Buscando cuadernos…';

  @override
  String get openFolderReading => 'Leyendo las notas…';

  @override
  String get openFolderOpened =>
      'Abierto. Las imágenes se cargan cuando llegas a ellas.';

  @override
  String get openFolderUnreadable =>
      'No se pudo leer esa carpeta. Elígela de nuevo y permite el acceso.';

  @override
  String get openFolderNotNotebook =>
      'Esa carpeta no es un cuaderno. Elige una que termine en .onotebook.';

  @override
  String openFolderReadFailed(String reason) {
    return 'No se pudo leer ese cuaderno. $reason';
  }

  @override
  String get openNoticeNotFound => 'Cuaderno no encontrado';

  @override
  String get openNoticeNotNotebook => 'No es un cuaderno';

  @override
  String get openNoticeAdded => 'Cuaderno añadido';

  @override
  String get openNoticeFailed => 'No se pudo abrir el cuaderno';

  @override
  String get openNoticeUntouched => 'Tus otros cuadernos no han cambiado.';

  @override
  String openMissing(String title) {
    return 'No se pudo abrir «$title» porque falta su archivo de trabajo. Si está en una unidad o memoria USB, conéctala y vuelve a intentarlo. Tus notas están a salvo en la carpeta del cuaderno.';
  }

  @override
  String openBusy(String title) {
    return 'No se pudo abrir «$title». Puede que otro programa lo esté usando o que el disco esté lleno. Tus notas están a salvo. Vuelve a intentarlo en un momento.';
  }

  @override
  String get openGone => 'Puede que se haya movido, renombrado o borrado.';

  @override
  String get openUnreadable =>
      'No se pudo leer ese archivo. Puede que otro programa lo esté usando o que no tengas permiso.';

  @override
  String get openNotNotebook => 'Ese archivo no es un cuaderno de Openote.';

  @override
  String get openWorkingFile =>
      'Eso es un archivo de trabajo, no un cuaderno. Abre la carpeta del cuaderno.';

  @override
  String openCopied(String title) {
    return 'Ahora hay una copia de «$title» en tus cuadernos. Tus cambios van a la copia, no al archivo que abriste.';
  }

  @override
  String openAlready(String title) {
    return '«$title» ya está abierto.';
  }

  @override
  String openDone(String title) {
    return 'Se abrió «$title».';
  }

  @override
  String notebookPointerNote(String title) {
    return 'Cuaderno de Openote: «$title»\n\nHaz doble clic en este archivo para abrirlo.\n\nEl cuaderno es toda esta carpeta, así que mantén juntos sus archivos. Para usarlo en tus otros dispositivos, guárdalo en una carpeta en la nube.';
  }

  @override
  String get openFolderAndroidHint =>
      'Elige la carpeta donde están tus cuadernos. En Google Drive suele ser «Openote». Luego toca «Usar esta carpeta».';

  @override
  String get openFolderFound => 'Cuadernos encontrados';

  @override
  String protectLockTitle(String title) {
    return 'Bloquear «$title»';
  }

  @override
  String protectLockedTitle(String title) {
    return '«$title» está bloqueada';
  }

  @override
  String get protectReadHint => 'Escribe la contraseña para leerla.';

  @override
  String get protectBetaHeadline =>
      'Beta: bloquear oculta la página. Todavía no la cifra.';

  @override
  String get protectBetaBody =>
      'Cualquiera que pueda abrir los archivos de tu cuaderno puede leerla. Una contraseña olvidada no se puede recuperar.';

  @override
  String get protectPasscode => 'Contraseña';

  @override
  String get protectPasscodeAgain => 'Repite la contraseña';

  @override
  String get protectAskAgain => 'Volver a pedirla';

  @override
  String get protectLock => 'Bloquear';

  @override
  String get protectEnterPasscode => 'Escribe una contraseña.';

  @override
  String get protectMismatch => 'Las contraseñas no coinciden.';

  @override
  String get protectWrong => 'Contraseña incorrecta.';

  @override
  String get protectPolicyAlways => 'Cada vez';

  @override
  String get protectPolicyTenMinutes => 'Después de 10 minutos';

  @override
  String get protectPolicyOneHour => 'Después de 1 hora';

  @override
  String get protectPolicySession => 'Al reiniciar Openote';

  @override
  String get linkTitleNew => 'Enlace';

  @override
  String get linkTitleEdit => 'Editar enlace';

  @override
  String get linkTextToShow => 'Texto que se muestra';

  @override
  String get linkNothingSelected => 'No había nada seleccionado.';

  @override
  String get linkAddress => 'Dirección';

  @override
  String get linkOrPage => 'o enlazar a una página';

  @override
  String get linkRemove => 'Quitar enlace';

  @override
  String get linkUpdate => 'Actualizar';

  @override
  String get linkInsert => 'Insertar';

  @override
  String get linkNeedWords => 'Escribe el texto que mostrará el enlace.';

  @override
  String get linkBadAddress =>
      'Openote no puede abrir esa dirección. Prueba una como https://example.com.';

  @override
  String get linkNoCaret => 'Haz clic primero donde debe ir el enlace.';

  @override
  String get linkOneLine => 'Selecciona palabras de una sola línea.';

  @override
  String get linkOnObject =>
      'Los enlaces van en palabras, no en imágenes, tablas ni fichas.';

  @override
  String get linkOnMaths => 'Los enlaces no pueden ir en una ecuación.';

  @override
  String get linkBrackets => 'Selecciona palabras sin corchetes.';

  @override
  String get linkNested =>
      'Selecciona palabras sin formato o haz clic dentro de un enlace para editarlo.';

  @override
  String fileLinkTitle(String name) {
    return '¿Abrir «$name»?';
  }

  @override
  String fileLinkFrom(String folder) {
    return 'Desde $folder en este dispositivo';
  }

  @override
  String fileLinkMissing(String name) {
    return '«$name» no está en este dispositivo.';
  }

  @override
  String get fileLinkRuns =>
      'Los enlaces no pueden abrir programas ni scripts.';

  @override
  String get fileLinkNetwork =>
      'Elige algo de este dispositivo, no de una red.';

  @override
  String get settingsKeepRunning => 'Seguir en marcha al cerrar la ventana';

  @override
  String get settingsKeepRunningHint =>
      'La sincronización y los recordatorios continúan.';

  @override
  String get backgroundTitle => 'Openote sigue sincronizando';

  @override
  String get backgroundBody =>
      'Queda abierto en segundo plano para que tus notas y recordatorios sigan funcionando.';

  @override
  String get backgroundCloseCompletely => 'Cerrar del todo';

  @override
  String get backgroundQuit => 'Salir';

  @override
  String get alertsTitle => 'Avisos de eventos';

  @override
  String get alertsIntro =>
      'Openote puede avisarte antes de un evento. Elige de qué tipos. Adivina el tipo por el nombre del evento.';

  @override
  String get alertsPreset => 'Avisarme 10 minutos antes de los eventos';

  @override
  String get alertsAllOff => 'Desactivar todos';

  @override
  String get alertsWhileRunning =>
      'Los avisos solo aparecen mientras Openote está abierto. Los perdidos esperan aquí.';

  @override
  String get alertsAtStart => 'Al empezar';

  @override
  String alertsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get eventKindLecture => 'Clase teórica';

  @override
  String get eventKindTutorial => 'Tutoría';

  @override
  String get eventKindLab => 'Laboratorio / prácticas';

  @override
  String get eventKindWorkshop => 'Taller';

  @override
  String get eventKindSeminar => 'Seminario';

  @override
  String get eventKindExam => 'Examen / prueba';

  @override
  String get eventKindMeeting => 'Reunión';

  @override
  String get eventKindOther => 'Otros';

  @override
  String get commonOk => 'Aceptar';

  @override
  String get saveProblemNotAddedShort => 'No se pudo añadir';

  @override
  String get saveProblemNotAdded =>
      'No se pudo guardar esa imagen o archivo, así que no está en tu cuaderno. Comprueba que el disco no esté lleno ni sea de solo lectura y vuelve a añadirlo.';

  @override
  String get saveProblemNotOnDriveShort => 'Aún no está en Drive';

  @override
  String get saveProblemNotRecordedShort => 'Guardado, pero sin sincronizar';

  @override
  String get saveProblemNotRecorded =>
      'Tus notas están guardadas, pero otros dispositivos y copias de seguridad pueden quedarse atrás. No se pierde nada.\n\nComprueba que el disco no esté lleno ni sea de solo lectura y que tu app de la nube haya terminado. Openote lo vuelve a intentar cada vez que guardas.';

  @override
  String get saveProblemPageShort => 'No se guardó esta página';

  @override
  String get saveProblemPage =>
      'Tus cambios siguen en pantalla. Comprueba que el disco no esté lleno y que ningún otro programa tenga abierto el cuaderno. Openote lo vuelve a intentar cuando escribes.\n\nSi cierras Openote, se queda abierto una vez. Si lo cierras de nuevo, estos cambios se pierden.';

  @override
  String get saveProblemPicturesShort => 'Puede que falten imágenes';

  @override
  String saveProblemPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'No se encuentran $count imágenes o dibujos en este dispositivo, así que aparecen en blanco. Vuelven si otro dispositivo los sincroniza o si los añades de nuevo.\n\nComprueba que el disco no esté lleno ni sea de solo lectura y vuelve a abrir el cuaderno.',
      one:
          'No se encuentra 1 imagen o dibujo en este dispositivo, así que aparece en blanco. Vuelve si otro dispositivo lo sincroniza o si lo añades de nuevo.\n\nComprueba que el disco no esté lleno ni sea de solo lectura y vuelve a abrir el cuaderno.',
    );
    return '$_temp0';
  }

  @override
  String get saveProblemListLockedShort =>
      'La lista de cuadernos es de solo lectura';

  @override
  String get saveProblemNewerShort => 'Solo lectura. Actualiza Openote';

  @override
  String get saveProblemNewer =>
      'Un Openote más reciente cambió este cuaderno. Tus notas están a salvo, pero lo que escribas ahora no se guarda.\n\nActualiza Openote para editarlo.';

  @override
  String get saveProblemListShort => 'No se guardó tu lista de cuadernos';

  @override
  String get saveProblemList =>
      'Tu lista de cuadernos y tus ajustes no están guardados. Comprueba el disco. Si cierras Openote, se queda abierto una vez.';

  @override
  String get mcpTitle => 'Acceso de IA';

  @override
  String get mcpIntro =>
      'Deja que un asistente de IA como Claude lea y busque en tus notas, te haga preguntas y cree fichas. Solo funciona en este dispositivo mientras Openote está abierto. Deshacer revierte todo lo que añada.';

  @override
  String get mcpPasscodeNote =>
      'Los asistentes de IA no pueden ver ni cambiar nada que tenga contraseña, aunque esté desbloqueado. Una herramienta que pueda abrir archivos en tu dispositivo aún podría leerlo.';

  @override
  String get mcpCouldNotStart => 'No se pudo iniciar el acceso de IA.';

  @override
  String mcpReady(String lastUsed) {
    return 'Listo. $lastUsed';
  }

  @override
  String get mcpNeverUsed =>
      'Ningún asistente de IA lo ha usado desde que se abrió Openote.';

  @override
  String get mcpUsedJustNow => 'Usado por un asistente de IA hace un momento.';

  @override
  String mcpUsedMinutesAgo(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Usado por un asistente de IA hace $minutes minutos.',
      one: 'Usado por un asistente de IA hace 1 minuto.',
    );
    return '$_temp0';
  }

  @override
  String mcpUsedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Usado por un asistente de IA hace $hours horas.',
      one: 'Usado por un asistente de IA hace 1 hora.',
    );
    return '$_temp0';
  }

  @override
  String get mcpUsedOverADay =>
      'Usado por un asistente de IA hace más de un día.';

  @override
  String get mcpRestartHint =>
      'Si tu asistente de IA ya está abierto, reinícialo.';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name está configurado';
  }

  @override
  String mcpSetUpClient(String name) {
    return 'Configurar $name';
  }

  @override
  String get mcpClaudeApp => 'App de Claude';

  @override
  String get mcpChatGptApp => 'App de ChatGPT';

  @override
  String get mcpWebsiteNote =>
      'Las webs de ChatGPT y Gemini no pueden conectarse porque no llegan a tu dispositivo. Usa sus apps o herramientas de línea de comandos.';

  @override
  String get mcpCopyAddress => 'Copiar dirección';

  @override
  String get mcpCopyConfiguration => 'Copiar configuración';

  @override
  String get mcpOtherTools => 'Otras herramientas de IA (avanzado)';

  @override
  String get mcpOtherToolsBody =>
      'Cualquier herramienta compatible con MCP puede conectarse. La clave es una contraseña: pégala solo en herramientas de confianza.';

  @override
  String mcpListening(String port) {
    return 'Escuchando en el puerto $port, solo en este dispositivo.';
  }

  @override
  String get mcpNotListening => 'No está escuchando.';

  @override
  String get mcpCliIntro =>
      'Para herramientas de línea de comandos, ejecuta una vez:';

  @override
  String get mcpCopyCommand => 'Copiar comando';

  @override
  String get mcpCopied =>
      'Copiado. Contiene una contraseña: pégalo solo en tus propias herramientas.';

  @override
  String get mcpChatGptUnparsable =>
      'El archivo de ajustes de ChatGPT no se cambió. Copia la configuración de Avanzado y añádela tú.';

  @override
  String get mcpSaveFailed => 'No se pudo guardar la conexión.';

  @override
  String get mcpChatGptSetUp => 'Configurado. Reinicia la app de ChatGPT.';

  @override
  String get mcpChatGptSavedOnly =>
      'Guardado. Se conectará cuando se instale la app de ChatGPT o Codex.';

  @override
  String mcpClientUnreadable(String name) {
    return 'No se pudo leer el archivo de ajustes de $name, así que no se cambió. Usa los datos de Avanzado.';
  }

  @override
  String mcpClientSetUp(String name) {
    return 'Configurado. Reinicia $name si está abierto y prueba «hazme preguntas sobre lo que escribí esta semana».';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return '$name no parece estar instalado. Se conectará cuando lo esté.';
  }

  @override
  String get timeNow => 'ahora';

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
    return '$n d';
  }

  @override
  String timeMonthsShort(String n) {
    return '$n mes.';
  }

  @override
  String timeYearsShort(String n) {
    return '$n a';
  }

  @override
  String get countdownToday => 'hoy';

  @override
  String get countdownTomorrow => 'mañana';

  @override
  String get countdownYesterday => 'ayer';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String countdownDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String get countdownPassed => 'ya pasó';

  @override
  String get monthsShort => 'ene,feb,mar,abr,may,jun,jul,ago,sept,oct,nov,dic';

  @override
  String dateDayMonth(String day, String month) {
    return '$day $month';
  }

  @override
  String dateDayMonthYear(String day, String month, String year) {
    return '$day $month $year';
  }

  @override
  String get gradeAgain => 'Otra vez';

  @override
  String get gradeHard => 'Difícil';

  @override
  String get gradeGood => 'Bien';

  @override
  String get gradeEasy => 'Fácil';

  @override
  String get deckThisPage => 'Esta página';

  @override
  String get deckThisSection => 'Esta sección';

  @override
  String get deckWholeNotebook => 'Todo el cuaderno';

  @override
  String get studyAnkiText => 'Texto de Anki';

  @override
  String studyExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se exportaron $count fichas. En Anki, elige Archivo ▸ Importar.',
      one: 'Se exportó 1 ficha. En Anki, elige Archivo ▸ Importar.',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => '¿Restablecer el calendario?';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page':
            'Todas las fichas de esta página vuelven a ser nuevas. Tus notas no cambian.',
        'section':
            'Todas las fichas de esta sección vuelven a ser nuevas. Tus notas no cambian.',
        'other':
            'Todas las fichas del cuaderno entero vuelven a ser nuevas. Tus notas no cambian.',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => 'Restablecer';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se restablecieron $count fichas.',
      one: 'Se restableció 1 ficha.',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => 'Terminar';

  @override
  String get studyDeckActions => 'Más';

  @override
  String get studyExportAnki => 'Exportar a Anki';

  @override
  String get studySetDeadline => 'Fijar la fecha límite';

  @override
  String get studyChangeDeadline => 'Cambiar la fecha límite';

  @override
  String get studyRemoveDeadline => 'Quitar la fecha límite';

  @override
  String get studyForgetSchedule => 'Restablecer el calendario';

  @override
  String get studyDue => 'pendientes';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichas',
      one: '1 ficha',
    );
    return '$_temp0';
  }

  @override
  String studyNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuevas',
      one: '1 nueva',
    );
    return '$_temp0';
  }

  @override
  String get studyReview => 'Repasar';

  @override
  String get studyAllCaughtUp => 'Todo al día.';

  @override
  String studyAllCaughtUpNext(String delay) {
    return 'Todo al día. La próxima ficha, en $delay.';
  }

  @override
  String get studyPracticeAll => 'Practicar todas';

  @override
  String get studyPracticeNote => 'Practicar no cambia tu programación.';

  @override
  String get studyThisSection => 'Repasar esta sección';

  @override
  String studyDeadlineWhen(String when) {
    return 'Fecha límite $when';
  }

  @override
  String get studyKeepSchedule => 'Estas fichas mantienen su calendario.';

  @override
  String get studyDeadlineGoodLuck => 'Todas las fichas vistas. Mucha suerte.';

  @override
  String studyDeadlineUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count que aún no has visto.',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return 'Las $count vistas. Sigue así.';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '$count por aprender. Con $perDay al día llegas.';
  }

  @override
  String get studyDeadlineToday => 'Fecha límite hoy';

  @override
  String get studySeen => 'Vistas';

  @override
  String studyNOfM(String n, String total) {
    return '$n de $total';
  }

  @override
  String get studyAddDeadline => 'Añadir fecha límite';

  @override
  String studyReviewedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count estudiadas hoy',
      one: '1 estudiada hoy',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingToday => 'Nada estudiado hoy';

  @override
  String studyStreakAtRisk(String days) {
    return 'Racha de $days días. Repasa hoy para mantenerla.';
  }

  @override
  String studyStreak(String days, String today) {
    return 'Racha de $days días · $today hoy';
  }

  @override
  String studyActivityTip(String days) {
    return 'Fichas repasadas en los últimos $days días';
  }

  @override
  String get studyDeck => 'Mazo';

  @override
  String get studyNoCards => 'Aún no hay fichas.';

  @override
  String get studyRecipeQuestion =>
      'Etiqueta una línea como Pregunta. Sangra la respuesta debajo.';

  @override
  String get studyRecipeDefinition =>
      'Etiqueta una línea como Definición, escrita como «término — significado».';

  @override
  String get studyRecipeCloze =>
      'O resalta parte de una línea etiquetada para dejarla en blanco.';

  @override
  String get studyCardsAreNotes => 'Edita la nota y su ficha cambia también.';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichas repasadas.',
      one: '1 ficha repasada.',
    );
    return '$_temp0';
  }

  @override
  String studyStillDue(String count) {
    return '$count aún pendientes en este mazo.';
  }

  @override
  String get studyNothingElseDue => 'No queda nada pendiente.';

  @override
  String studyNextCardIn(String delay) {
    return 'La próxima ficha, en $delay.';
  }

  @override
  String studyNeedAnotherLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count necesitan otro vistazo.',
      one: '1 necesita otro vistazo.',
    );
    return '$_temp0';
  }

  @override
  String get studyDeadlineTodayDot => 'Fecha límite hoy.';

  @override
  String studyUntilDeadline(String countdown) {
    return '$countdown para la fecha límite.';
  }

  @override
  String studyUntilDeadlineUnseen(String countdown, String count) {
    return '$countdown para la fecha límite · $count aún sin ver.';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Repasar esas otra vez',
      one: 'Repasar esa otra vez',
    );
    return '$_temp0';
  }

  @override
  String get studyKeepGoing => 'Seguir';

  @override
  String get studyPracticeBadge => 'Práctica';

  @override
  String get studyShowAnswer => 'Mostrar respuesta';

  @override
  String get studyOpenNote => 'Abrir nota';

  @override
  String get studyAnswerHidden => 'Respuesta oculta';

  @override
  String get studyAnswer => 'Respuesta';

  @override
  String get cardQuestion => 'Pregunta';

  @override
  String get cardAnswer => 'Respuesta';

  @override
  String get cardNoQuestion => 'Aún no hay pregunta';

  @override
  String get cardNoAnswer => 'Aún no hay respuesta';

  @override
  String get cardTypeQuestion => 'Escribe la pregunta';

  @override
  String get cardTypeAnswer => 'Escribe la respuesta';

  @override
  String get cardEditSide => 'Editar este lado';

  @override
  String get studyFillBlank => 'Completa el hueco';

  @override
  String studyDeadlineMenu(String when, String countdown) {
    return 'Fecha límite $when · $countdown';
  }

  @override
  String get deadlineTitle => 'Fecha límite';

  @override
  String deadlineTitleFor(String section) {
    return 'Fecha límite: $section';
  }

  @override
  String deadlineRemoved(String date) {
    return 'Se quitó la fecha límite ($date).';
  }

  @override
  String get examUseDate => 'Usar esta fecha';

  @override
  String get examWhatTime => '¿A qué hora empieza?';

  @override
  String get examDate => 'Fecha';

  @override
  String get examAddTime => 'Añadir hora de inicio';

  @override
  String get examStarts => 'Empieza';

  @override
  String get examNoTime => 'Sin hora';

  @override
  String get examTimeOptional => 'Opcional.';

  @override
  String get examShownOnDay => 'Se muestra ese día.';

  @override
  String get examSet => 'Fijar';

  @override
  String get weekdaysShort => 'lun,mar,mié,jue,vie,sáb,dom';

  @override
  String get weekdayInitials => 'L,M,X,J,V,S,D';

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
      other: 'dentro de $count días',
      one: 'dentro de 1 día',
    );
    return '$_temp0';
  }

  @override
  String get agendaOverdue => 'Atrasado';

  @override
  String get agendaToday => 'Hoy';

  @override
  String get agendaTomorrow => 'Mañana';

  @override
  String get agendaThisWeek => 'Esta semana';

  @override
  String get agendaLater => 'Más adelante';

  @override
  String get agendaDone => 'Hecho';

  @override
  String get planShowList => 'Mostrar lista';

  @override
  String get planShowMonth => 'Mostrar mes';

  @override
  String planRemindersAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recordatorios mientras no estabas',
      one: '1 recordatorio mientras no estabas',
    );
    return '$_temp0';
  }

  @override
  String planRemindersHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recordatorios',
      one: 'Un recordatorio',
    );
    return '$_temp0';
  }

  @override
  String get planDoneAll => 'Marcar todo como hecho';

  @override
  String planTimetableError(String error) {
    return 'No se pudo actualizar el calendario, así que se muestra la última copia. $error';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problemas del calendario',
      one: '1 problema del calendario',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => 'Mostrar todo';

  @override
  String get planNothingOnDay => 'Nada este día.';

  @override
  String get planDoneReminder => 'Marcar como hecho';

  @override
  String get planEmptyHeadline => 'Aún no hay nada con fecha.';

  @override
  String get planEmptyBody =>
      'Aquí aparecen las fechas límite, recordatorios y eventos del calendario.';

  @override
  String get planAddReminder => 'Añadir recordatorio';

  @override
  String get planSubscribe => 'Añadir calendario';

  @override
  String get planAddDate => 'Añadir fecha';

  @override
  String get planMenuReminder => 'Recordatorio';

  @override
  String get planMenuDeadline => 'Fecha límite';

  @override
  String get planMenuTask => 'Fecha de vencimiento en esta página';

  @override
  String get planSettings => 'Ajustes del planificador';

  @override
  String get planChangeTimetable => 'Cambiar calendario';

  @override
  String get planRemoveTimetable => 'Quitar calendario';

  @override
  String get planTimetable => 'Calendario';

  @override
  String planRefreshError(String name, String error) {
    return '$name: $error. Actualizar';
  }

  @override
  String planRefresh(String name) {
    return 'Actualizar $name';
  }

  @override
  String planRefreshUpdated(String name, String when) {
    return 'Actualizar $name (actualizado $when)';
  }

  @override
  String get planMoveToday => 'Pasar a hoy';

  @override
  String get planMoveTomorrow => 'Pasar a mañana';

  @override
  String get planMoveWeek => 'Mover una semana después';

  @override
  String get planDeleteReminder => 'Eliminar recordatorio';

  @override
  String get planClearDate => 'Quitar fecha';

  @override
  String get planReadOnly => 'De tu calendario. Solo lectura.';

  @override
  String get planWhichSection => '¿Qué sección?';

  @override
  String get planTagFirst => 'Etiqueta primero una línea de esta página.';

  @override
  String get planWhichLine => '¿Qué línea recibe la fecha de vencimiento?';

  @override
  String get planEmptyLine => 'Línea vacía';

  @override
  String get planDueDate => 'Fecha de vencimiento';

  @override
  String planReminderSet(String time, String when) {
    return 'Recordatorio para las $time $when.';
  }

  @override
  String get planTimetableAdded => 'Calendario añadido.';

  @override
  String planCouldNotLoad(String error) {
    return 'No se pudo cargar ese calendario. $error';
  }

  @override
  String get planAboutCalendar => 'Problemas del calendario';

  @override
  String get planAboutCalendarBody =>
      'Estas partes no se pudieron leer con exactitud. Las horas están en la zona horaria de este dispositivo.';

  @override
  String get planPickDate => 'Elegir fecha';

  @override
  String get planSnooze => 'Posponer';

  @override
  String get planSnooze10 => '10 minutos';

  @override
  String get planSnoozeHour => '1 hora';

  @override
  String get planSnooze3Hours => '3 horas';

  @override
  String get planSnoozeTomorrow => 'Mañana';

  @override
  String get planRemindMe => 'Recuérdamelo';

  @override
  String get planReminderHint => 'Volver a la demostración del 2.7';

  @override
  String get planIn30 => 'En 30 min';

  @override
  String get planInHour => 'En 1 hora';

  @override
  String get planThisEvening => 'Esta tarde';

  @override
  String get planTomorrowMorning => 'Mañana por la mañana';

  @override
  String get planNudgeNote =>
      'Los recordatorios aparecen mientras Openote está abierto. Uno perdido te espera.';

  @override
  String get planSubscribeBody =>
      'Pega la dirección privada de tu calendario, de Google Calendar, Outlook, Calendario de Apple o cualquier otro. Suele acabar en .ics. No hace falta iniciar sesión.';

  @override
  String get planReadOnlyNote =>
      'Openote solo lee tu calendario. Nunca lo cambia.';

  @override
  String get planSubscribeButton => 'Añadir';

  @override
  String get planNow => 'Ahora';

  @override
  String get planNext => 'Luego';

  @override
  String get planThen => 'Después';

  @override
  String get planUntitledEvent => 'Evento sin título';

  @override
  String planJoin(String provider) {
    return 'Unirse a $provider';
  }

  @override
  String planInMinutes(String minutes) {
    return 'en $minutes min';
  }

  @override
  String planAtTime(String time) {
    return 'a las $time';
  }

  @override
  String planUntil(String time) {
    return 'hasta las $time';
  }

  @override
  String planCouldNotOpenLink(String url) {
    return 'No se pudo abrir ese enlace: $url';
  }

  @override
  String get planPrevMonth => 'Mes anterior';

  @override
  String get planNextMonth => 'Mes siguiente';

  @override
  String alertWaiting(String count) {
    return '$count en espera';
  }

  @override
  String alertWaitingMore(String count, String hidden) {
    return '$count en espera · $hidden más abajo';
  }

  @override
  String alertWhileAway(String count) {
    return '$count mientras no estabas';
  }

  @override
  String get alertDismissAll => 'Descartar todo';

  @override
  String get alertDismiss => 'Descartar';

  @override
  String get alertStartingNow => 'empieza ahora';

  @override
  String alertInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'en $count minutos',
      one: 'en 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String alertWasDue(String time) {
    return 'Era para las $time';
  }

  @override
  String get runWarningTitle => '¿Ejecutar este código?';

  @override
  String get runWarningBody =>
      'El código se ejecuta en tu dispositivo y Openote no puede aislarlo del todo. Ejecuta solo código en el que confíes.';

  @override
  String get runWarningRun => 'Ejecutar';

  @override
  String get runWarningDontRun => 'No ejecutar';

  @override
  String get runWarningDontShow => 'No volver a mostrar';

  @override
  String get studyGettingReady => 'Preparando las fichas…';

  @override
  String get studyGettingReadyNote => 'Esto pasa una vez y tarda un momento.';

  @override
  String get agoJustNow => 'justo ahora';

  @override
  String agoSeconds(int n) {
    return 'hace $n s';
  }

  @override
  String agoMinutes(int n) {
    return 'hace $n min';
  }

  @override
  String agoHours(int n) {
    return 'hace $n h';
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
    return 'Cuaderno movido a $path. Ábrelo desde ahí en tus otros dispositivos.';
  }

  @override
  String get syncMovedTitle => 'Un paso más';

  @override
  String syncMovedBody(String folder) {
    return 'Tu cuaderno ya está en $folder.';
  }

  @override
  String get syncOpenFolder => 'Abrir carpeta';

  @override
  String syncCouldNotOpen(String path) {
    return 'No se pudo abrir $path.';
  }

  @override
  String get syncPickerConfirm => 'Sincronizar aquí';

  @override
  String get syncPhonePickerFailed =>
      'No se pudo abrir el selector de carpetas.';

  @override
  String get syncStarting => 'Empezando…';

  @override
  String get syncDriveDone => 'Añadido a Google Drive.';

  @override
  String get syncDriveKeepTitle => 'Guardar en Google Drive';

  @override
  String get syncDriveKeepBody =>
      'Elige una carpeta de Google Drive y toca «Usar esta carpeta». Después podrás abrir el cuaderno en tus otros dispositivos. No hace falta iniciar sesión.';

  @override
  String get syncWorking => 'Trabajando…';

  @override
  String get syncNotOnDriveYet => 'Aún no está en Drive';

  @override
  String get syncInGoogleDrive => 'En Google Drive';

  @override
  String get syncDriveFailedBody =>
      'Tus cambios están a salvo en este dispositivo. Se enviarán cuando se pueda llegar a Drive.';

  @override
  String get syncCheckingDrive => 'Comprobando Drive…';

  @override
  String syncDriveAllIn(String when) {
    return 'Todo al día. Comprobado $when.';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos lo editaron en el último mes.',
      one: '1 dispositivo lo editó en el último mes.',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusBackedUp => 'Con copia de seguridad';

  @override
  String syncTipSyncedWith(String where) {
    return 'Sincronizado con $where';
  }

  @override
  String syncTipSyncedDelayed(String where) {
    return 'Se sincroniza con $where un minuto después de que dejas de escribir';
  }

  @override
  String syncDevicesEditedTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos lo editaron en el último mes',
      one: '1 dispositivo lo editó en el último mes',
    );
    return '$_temp0';
  }

  @override
  String get syncTipOpenElsewhere =>
      'Ábrelo en otro dispositivo para sincronizar';

  @override
  String get syncTipBackedUp => 'Con copia de seguridad, pero sin sincronizar';

  @override
  String get syncTipLocal =>
      'Solo en este dispositivo. Ponlo en una carpeta en la nube para usarlo en tus otros dispositivos.';

  @override
  String syncTipAlsoCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'También se copia a $count lugares',
      one: 'También se copia a 1 lugar',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      'Para abrirlo en otro dispositivo, usa allí Abrir desde carpeta.';

  @override
  String get syncCheckDriveNow => 'Comprobar ahora';

  @override
  String get driveOpenFirst => 'Primero abre este cuaderno.';

  @override
  String get driveAlready => 'Este cuaderno ya está en Google Drive.';

  @override
  String get driveSaving => 'Guardando cambios…';

  @override
  String get driveChecking => 'Comprobando la carpeta…';

  @override
  String get driveCreating => 'Creando carpeta…';

  @override
  String get driveSendingNotes => 'Enviando notas…';

  @override
  String driveSendingPicture(int done, int total) {
    return 'Enviando imagen $done de $total…';
  }

  @override
  String get driveFolderIsNotebook =>
      'Esa carpeta es un cuaderno. Elige la carpeta que la contiene u otra.';

  @override
  String get driveTooMany =>
      'Esa carpeta tiene demasiados cuadernos con este nombre. Elige otra.';

  @override
  String get driveAddFailed =>
      'No se pudo añadir el cuaderno a esa carpeta. Comprueba que tienes conexión y que permitiste el acceso, y vuelve a intentarlo.';

  @override
  String get syncBackUpHere => 'Copia de seguridad aquí';

  @override
  String get syncMirrorHere => 'Duplicar aquí';

  @override
  String get syncNoCloudFolders =>
      'No se han encontrado carpetas en la nube. Instala una aplicación de nube, como Google Drive o OneDrive, o elige Otra carpeta.';

  @override
  String get syncGitTitle => 'Sincronizar con git';

  @override
  String get syncAutoPull => 'Recibir cambios automáticamente';

  @override
  String get syncAutoPullHint => 'Trae los cambios de tus otros dispositivos';

  @override
  String get syncNoChanges => 'Aún no hay cambios.';

  @override
  String syncLastChangeSeen(String when) {
    return 'Último cambio $when.';
  }

  @override
  String get syncNotWatching => 'No se están vigilando los cambios.';

  @override
  String get syncWatchingAfterSave =>
      'La vigilancia empieza tras el primer guardado.';

  @override
  String get syncWatchFailed =>
      'No se pudo vigilar la carpeta para detectar cambios.';

  @override
  String syncWorkingFileTitle(String folder) {
    return 'El archivo de trabajo está en $folder';
  }

  @override
  String get syncWorkingFileBody =>
      'Sincronizar este archivo puede dañar el cuaderno. Moverlo a este dispositivo es seguro, y tus notas se siguen sincronizando.';

  @override
  String get syncMoveWorkingFileOut => 'Mover archivo de trabajo';

  @override
  String get syncWorkingFileDetails =>
      'El contenedor es una base de datos SQLite en modo WAL. Sus archivos auxiliares -wal y -shm se replican por separado del archivo principal, así que un cliente que los copie desacompasados puede producir una base de datos rota que aun así supera PRAGMA integrity_check (ADR-0006 §2). Al moverlo se copia el archivo a tu espacio de trabajo, primero se hace checkpoint del WAL, se compara el SHA-256 de ambas copias y solo entonces se borran el original y sus auxiliares. La carpeta .onotebook no se toca.';

  @override
  String get syncWorkingFileMoved =>
      'Archivo de trabajo movido a este dispositivo.';

  @override
  String syncInYourFolder(String folder) {
    return 'En $folder';
  }

  @override
  String get syncNoOtherDevice =>
      'Para usarlo en otro dispositivo, ábrelo allí desde la misma carpeta.';

  @override
  String get syncMoveElsewhere => 'Mover a otro sitio';

  @override
  String get syncBackup => 'Copia de seguridad';

  @override
  String get syncMirror => 'Espejo';

  @override
  String syncMirrorUnreachable(String reason) {
    return 'La última copia falló. $reason';
  }

  @override
  String get syncRemoveCopy => 'Dejar de copiar aquí';

  @override
  String get syncAddMirror => 'Añadir espejo';

  @override
  String get syncAddBackup => 'Añadir copia de seguridad';

  @override
  String syncCopiedTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copiado en $count sitios.',
      one: 'Copiado en 1 sitio.',
    );
    return '$_temp0';
  }

  @override
  String syncCopiesUnreachable(int bad, int total) {
    return 'No se pudo copiar a $bad de $total lugares. Consulta la lista de arriba.';
  }

  @override
  String get syncRunNow => 'Copiar ahora';

  @override
  String get syncUse => 'Usar';

  @override
  String get syncMeasuring => 'Midiendo…';

  @override
  String get syncCouldNotTidy => 'No se pudo liberar espacio.';

  @override
  String get syncStorageUndo => 'Deshacer la actualización del almacenamiento';

  @override
  String get syncStorageUpdate => 'Actualizar el almacenamiento';

  @override
  String get syncStorageUpdated => 'Almacenamiento actualizado.';

  @override
  String get syncStorageReverted =>
      'Se deshizo la actualización del almacenamiento.';

  @override
  String get syncUpdateTitle => '¿Actualizar el almacenamiento?';

  @override
  String get syncUpdateBody =>
      'El archivo de trabajo pasa a un lugar oculto de este dispositivo. Si la carpeta del cuaderno no lo contiene todo, no cambia nada.\n\nTus páginas, archivos, papelera, sincronización, copias de seguridad y versiones anteriores siguen igual.\n\nLas antiguas copias de cada página cada diez minutos se borran para siempre. El resto se puede deshacer aquí.';

  @override
  String get syncUpdateIt => 'Actualizar';

  @override
  String get syncUndoTitle => '¿Deshacer la actualización del almacenamiento?';

  @override
  String get syncUndoBody =>
      'El archivo de trabajo vuelve adonde lo buscan las versiones antiguas de Openote. Tus notas no cambian.\n\nLas copias de página borradas no pueden volver.';

  @override
  String get syncPutBack => 'Deshacer la actualización';

  @override
  String get syncNotCreatedYet => 'Aún no creado';

  @override
  String get syncThisComputer => 'este dispositivo';

  @override
  String get syncLookingThroughNotes => 'Comprobando vídeos…';

  @override
  String get syncVideosAllUsed => 'No hay vídeos sin usar.';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos sin usar',
      one: '1 vídeo sin usar',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      'Se conservan los vídeos que aún se usan en algún lugar y los añadidos el último mes. No se puede deshacer.';

  @override
  String syncFreed(String size) {
    return 'Se liberaron $size.';
  }

  @override
  String get syncDeleteVideos => 'Borrar vídeos';

  @override
  String get syncLooking => 'Comprobando archivos…';

  @override
  String get syncNoLeftovers => 'No hay archivos sin usar.';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos sin usar',
      one: '1 archivo sin usar',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => 'carpeta en la nube';

  @override
  String get syncLeftoversCaveat =>
      'Los archivos de una carpeta en la nube se conservan, porque otro dispositivo puede usarlos.';

  @override
  String get syncDeleteLeftovers => 'Borrar archivos';

  @override
  String get syncGitPublicKey =>
      'Esa es una clave pública. Elige el archivo sin «.pub» al final.';

  @override
  String get syncGitMissing => 'Instala git desde git-scm.com para usar esto.';

  @override
  String get syncGitIntro =>
      'Envía tus notas a un repositorio git mientras trabajas.';

  @override
  String get syncGitSwitch => 'Sincronizar con git';

  @override
  String get syncGitOrExisting => 'o usa el tuyo';

  @override
  String get syncGitRemoteLabel => 'Dirección remota';

  @override
  String get syncGitRemoteHelper =>
      'Déjalo vacío para guardar el historial solo en este dispositivo';

  @override
  String get syncGitUsualKey => 'Clave habitual';

  @override
  String get syncGitOtherKey => 'Elegir clave';

  @override
  String get syncGitChange => 'Cambiar';

  @override
  String get syncGitUsualKeyBack => 'Usar la clave habitual';

  @override
  String get syncGitKeyNote =>
      'Solo hace falta si este servidor usa otra clave.';

  @override
  String get syncGitSyncing => 'Sincronizando…';

  @override
  String get syncGitSyncNow => 'Sincronizar ahora';

  @override
  String syncGitSignedIn(String login) {
    return 'Sesión iniciada como $login. El token se queda en el almacén de contraseñas de este dispositivo y solo se envía a GitHub.';
  }

  @override
  String get syncGitNoPassword =>
      'Openote usa el inicio de sesión de git que ya hay en este dispositivo.';

  @override
  String get syncGhTitle => 'Poner este cuaderno en GitHub';

  @override
  String get syncGhIntro =>
      'Openote puede crear el repositorio por ti. Primero, crea un token en GitHub.';

  @override
  String syncGhNoBrowser(String url) {
    return 'No se pudo abrir el navegador. Ve a $url para crear un token.';
  }

  @override
  String get syncGhConnect => 'Conectar GitHub';

  @override
  String get syncGhPasteSteps =>
      'Al final de la página, pulsa «Generate token» y pega aquí el token. Solo pide acceso «repo».';

  @override
  String get syncGhPasteLabel => 'Token';

  @override
  String get syncGhChecking => 'Comprobando…';

  @override
  String get syncGhConnectButton => 'Conectar';

  @override
  String get syncGhRepoName => 'Nombre del repositorio';

  @override
  String get syncGhPrivate => 'Privado';

  @override
  String get syncGhPrivateYes => 'Solo tú puedes verlo';

  @override
  String get syncGhPublicWarn =>
      'Cualquiera en internet puede leer estas notas.';

  @override
  String get syncGhCreate => 'Crear repositorio';

  @override
  String get syncGhSignOut => 'Cerrar sesión';

  @override
  String get gitPasteToken => 'Pega tu token de GitHub.';

  @override
  String get gitTokenRejected =>
      'GitHub no aceptó ese token. Comprueba que esté completo y no haya caducado.';

  @override
  String get gitTokenNotSaved =>
      'No se pudo guardar el token en el almacén de contraseñas de este dispositivo, así que no has iniciado sesión.';

  @override
  String get gitTokenNotSavedLinux =>
      'Instalar «libsecret-tools» suele solucionarlo.';

  @override
  String get gitTokenNoCreate =>
      'Ese token no puede crear repositorios. Necesita acceso «repo».';

  @override
  String get gitConnectFirst => 'Primero conecta GitHub.';

  @override
  String get gitOpenFirst => 'Primero abre un cuaderno.';

  @override
  String get gitCreating => 'Creando repositorio…';

  @override
  String gitSending(String name) {
    return 'Enviando a $name…';
  }

  @override
  String gitSent(String name) {
    return 'Enviado a $name.';
  }

  @override
  String gitCreatedNotSent(String name, String reason) {
    return 'Se creó $name, pero no se pudieron enviar tus notas. Pulsa Sincronizar ahora. $reason';
  }

  @override
  String gitCreateFailed(String reason) {
    return 'No se pudo crear el repositorio. $reason';
  }

  @override
  String get gitNameTaken => 'Ese nombre ya está en uso. Elige otro.';

  @override
  String gitUnreachable(String reason) {
    return 'No se pudo conectar con GitHub. $reason';
  }

  @override
  String get gitBadReply => 'No se pudo leer la respuesta de GitHub.';

  @override
  String gitRefused(String reason) {
    return 'GitHub rechazó esos datos. $reason';
  }

  @override
  String gitHubError(int code, String reason) {
    return 'Error $code de GitHub. $reason';
  }

  @override
  String gitSyncFailed(String reason) {
    return 'No se pudo sincronizar. $reason';
  }

  @override
  String get gitTokenExpired =>
      'GitHub rechazó el token de este dispositivo. Vuelve a conectar GitHub en Cuadernos ▸ Avanzado.';

  @override
  String get gitNeedsToken =>
      'Para enviar cambios, conecta GitHub en este dispositivo en Cuadernos ▸ Avanzado.';

  @override
  String gitRepoDescription(String title) {
    return 'Cuaderno de Openote: $title';
  }

  @override
  String get joinGitTitle => 'Abrir desde git';

  @override
  String get joinGitBody =>
      'Pega la dirección del repositorio de un cuaderno de Openote. Desde entonces se mantiene sincronizado.';

  @override
  String get joinGitAddress => 'Dirección del repositorio';

  @override
  String joinGitSignedIn(String login) {
    return 'Sesión iniciada como $login.';
  }

  @override
  String get joinGitNeedsAccount =>
      'Para un repositorio privado, primero conecta GitHub en Cuadernos ▸ Avanzado.';

  @override
  String get joinGitDownloading => 'Descargando…';

  @override
  String get joinGitPasteAddress => 'Pega una dirección de repositorio.';

  @override
  String get joinGitNotNotebook =>
      'Ese repositorio no es un cuaderno de Openote.';

  @override
  String get joinGitNeedsSignIn =>
      'Ese repositorio requiere iniciar sesión. Conecta GitHub y vuelve a intentarlo.';

  @override
  String get joinGitNotFound =>
      'No se encontró ese repositorio. Comprueba la dirección y la cuenta con la que has iniciado sesión.';

  @override
  String get joinGitUnreachable =>
      'No se pudo acceder a esa dirección. Comprueba tu conexión.';

  @override
  String joinGitFetchFailed(String reason) {
    return 'No se pudo descargar. $reason';
  }

  @override
  String get syncNameSaveFailed => 'No se pudo guardar ese nombre.';

  @override
  String get deviceWindows => 'Dispositivo Windows';

  @override
  String get deviceLinux => 'Dispositivo Linux';

  @override
  String get deviceAndroid => 'Dispositivo Android';

  @override
  String get deviceApple => 'iPhone o iPad';

  @override
  String get deviceOther => 'Otro dispositivo';

  @override
  String get syncNameLabel => 'Nombre del dispositivo';

  @override
  String get syncNameNote =>
      'Quienes comparten un cuaderno ven este nombre junto a tus cambios.';

  @override
  String get cloudCaveatGoogleDrive =>
      'Haz clic con el botón derecho en la carpeta del cuaderno ▸ «Acceso sin conexión» ▸ «Disponible sin conexión», para que tus notas se abran más rápido y sin conexión.';

  @override
  String get cloudCaveatGoogleDriveMac =>
      'Haz clic con el botón derecho en la carpeta del cuaderno ▸ «Disponible sin conexión», para que tus notas se abran más rápido y sin conexión.';

  @override
  String get cloudCaveatOneDrive =>
      'Haz clic con el botón derecho en la carpeta del cuaderno ▸ «Mantener siempre en este dispositivo», para que tus notas se abran más rápido y sin conexión.';

  @override
  String get cloudCaveatOneDriveMac =>
      'Haz clic con el botón derecho en la carpeta del cuaderno ▸ «Mantener siempre en este dispositivo», para que tus notas se abran más rápido y sin conexión.';

  @override
  String get cloudCaveatICloud =>
      'Con la tecla Control pulsada, haz clic en la carpeta del cuaderno ▸ «Conservar en dispositivo», para que tus notas se abran más rápido y sin conexión.';

  @override
  String get cloudCaveatDropbox =>
      'Haz clic con el botón derecho en la carpeta del cuaderno ▸ «Hacer disponible sin conexión», para que tus notas se abran más rápido y sin conexión.';

  @override
  String cloudCaveatOther(String service) {
    return 'En $service, deja la carpeta del cuaderno disponible sin conexión, para que tus notas se abran más rápido y sin conexión.';
  }

  @override
  String get nbdDifferentFolder => 'Otra carpeta';

  @override
  String get nbdMoveFolder => 'Mover a carpeta';

  @override
  String get nbdBackups => 'Copias de seguridad';

  @override
  String get nbdAdvanced => 'Avanzado';

  @override
  String get nbdGitOpenFirst => 'Abre este cuaderno para configurar git.';

  @override
  String get nbdOnlyHereHint =>
      'Ponlo en una carpeta en la nube para usarlo en tus otros dispositivos.';

  @override
  String nbdDuplicateFailed(String reason) {
    return 'No se pudo duplicar el cuaderno. $reason';
  }

  @override
  String get nbdYourCloud => 'tu nube';

  @override
  String nbdRemoveBody(String service) {
    return 'Se queda en $service y en tus otros dispositivos. Vuelve a abrirlo desde «Encontrado en tu nube».';
  }

  @override
  String get nbRemoveElsewhereBody => 'Se queda en tus otros dispositivos.';

  @override
  String get nbdOnlyNotebook =>
      'Este es tu único cuaderno. Añade otro primero.';

  @override
  String get nbdRefuseUnsaved =>
      'No se pudieron guardar tus últimos cambios, así que no se ha quitado el cuaderno.';

  @override
  String nbdRefuseUnsent(String service) {
    return 'Tus últimos cambios aún no están en $service, así que no se ha quitado el cuaderno. Vuelve a intentarlo cuando tengas conexión.';
  }

  @override
  String get nbdRefuseNotCloud =>
      'No se ha quitado el cuaderno. No está en una carpeta en la nube, así que no podrías volver a abrirlo.';

  @override
  String nbdBinTitle(String title) {
    return '¿Mover «$title» a la papelera?';
  }

  @override
  String nbdBinBody(int days) {
    return 'Puedes restaurarlo durante $days días.';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return 'Va a la papelera de este dispositivo durante $days días. Se queda en $service y en tus otros dispositivos, a menos que lo borres en todas partes.';
  }

  @override
  String get nbdHide => 'Ocultar de la barra lateral';

  @override
  String get nbdShow => 'Mostrar en la barra lateral';

  @override
  String nbdColour(String name) {
    return 'Color: $name';
  }

  @override
  String get colourCoral => 'Coral';

  @override
  String get colourBrass => 'Latón';

  @override
  String get colourLime => 'Lima';

  @override
  String get colourFern => 'Helecho';

  @override
  String get colourSky => 'Cielo';

  @override
  String get colourInk => 'Tinta';

  @override
  String get colourOrchid => 'Orquídea';

  @override
  String get colourRose => 'Rosa';

  @override
  String get nbmOnThisComputer => 'En este dispositivo';

  @override
  String get nbmFound => 'Encontrado en tu nube';

  @override
  String get nbmWhereLooks => 'Dónde busca Openote';

  @override
  String get nbmLooksIntro =>
      'Openote solo busca en las carpetas marcadas. Desmarcar una no cambia nada dentro de ella.';

  @override
  String get nbmAddFolder => 'Añadir carpeta';

  @override
  String get nbmThisComputerOnly => 'Solo este dispositivo';

  @override
  String get nbmCheck => 'Revisar cuadernos';

  @override
  String get nbmImport => 'Importar';

  @override
  String get nbmAdd => 'Añadir cuaderno';

  @override
  String get nbmNewEmpty => 'Cuaderno nuevo';

  @override
  String get nbmKeepLargest => 'El mayor';

  @override
  String get nbmOpenNow => 'Abierto ahora';

  @override
  String get settingsNotebooks => 'Cuadernos y sincronización';

  @override
  String get settingsNotebooksHint =>
      'Dónde vive cada cuaderno y cómo se sincroniza.';

  @override
  String get navNotebooksHeader => 'Cuadernos';

  @override
  String navFoldNotebook(String name) {
    return 'Contraer $name';
  }

  @override
  String navUnfoldNotebook(String name) {
    return 'Expandir $name';
  }

  @override
  String get navNotebookSynced => 'Sincronizado';

  @override
  String get navNotebookMenu => 'Menú del cuaderno';

  @override
  String get navNotebooksPlace => 'Gestionar';

  @override
  String get navRevealHidden => 'Mostrar cuadernos ocultos';

  @override
  String get navTuckHidden => 'Volver a ocultarlos';

  @override
  String get navHidePages => 'Ocultar barra lateral';

  @override
  String get navShowPages => 'Mostrar páginas';

  @override
  String get nbmDragToReorder => 'Arrastra para reordenar';

  @override
  String get nbdSpaceTitle => 'Archivos y espacio';

  @override
  String nbdSpaceTotal(String size) {
    return '$size en total';
  }

  @override
  String get nbdPartVideos => 'Vídeos';

  @override
  String get nbdPartChanges => 'Cambios';

  @override
  String get nbdPartPages => 'Páginas';

  @override
  String get nbdSpaceKeep =>
      'No borres estos archivos por tu cuenta. Puede dañar el cuaderno y podrías perder notas.';

  @override
  String nbdHalfSynced(String folder) {
    return 'Solo una parte de este cuaderno está en $folder, así que no se sincroniza. Muévelo a otra carpeta.';
  }

  @override
  String get nbdTidyUp => 'Ordenar';

  @override
  String get nbdServerHeading => 'Tu propio servidor';

  @override
  String get nbdOwnServer =>
      'Apunta Syncthing, Nextcloud o rsync a la carpeta del cuaderno. Sirve cualquier cosa que copie archivos.';

  @override
  String get nbdLocations => 'Ubicaciones';

  @override
  String get nbdLocFile => 'Archivo de trabajo';

  @override
  String get nbdLocFolder => 'Carpeta del cuaderno';

  @override
  String get nbdStorageHeading => 'Almacenamiento';

  @override
  String get expTitle => 'Exportar';

  @override
  String get expScopePage => 'Página';

  @override
  String get expScopeSection => 'Sección';

  @override
  String get expScopeGroup => 'Grupo';

  @override
  String get expScopeNotebook => 'Cuaderno';

  @override
  String expWholePageGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta página y sus $count subpáginas',
      one: 'Esta página y su subpágina',
    );
    return '$_temp0';
  }

  @override
  String expPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
      zero: 'Ninguna página',
    );
    return '$_temp0';
  }

  @override
  String get expNow => 'Una copia tal como está ahora.';

  @override
  String get expPdf => 'PDF';

  @override
  String get expPdfLine => 'Un documento, con las páginas en orden.';

  @override
  String get expMd => 'Markdown';

  @override
  String get expMdLine =>
      'Archivos sencillos en un zip. Sin escritura a mano ni dibujos.';

  @override
  String get expOpenote => 'Archivo de Openote';

  @override
  String get expOpenoteLine =>
      'Se abre como un cuaderno nuevo en Openote. No se deja nada fuera.';

  @override
  String get expMore => 'Más formatos para una página';

  @override
  String get expSave => 'Guardar como';

  @override
  String get expNothing => 'No hay nada que exportar.';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se omiten $count páginas bloqueadas.',
      one: 'Se omite 1 página bloqueada.',
    );
    return '$_temp0';
  }

  @override
  String get expMissing =>
      'Algunos archivos aún no han llegado de la nube, así que la copia no los tiene.';

  @override
  String expWorking(int done, int total) {
    return 'Exportando la página $done de $total…';
  }

  @override
  String get navMenuExport => 'Exportar';

  @override
  String get nbmOpenCopy => 'Abrir archivo de Openote';

  @override
  String copyArrived(String title) {
    return 'Se abrió «$title» como un cuaderno nuevo.';
  }

  @override
  String get copyUnreadable =>
      'Ese no es un archivo de Openote, o está dañado. No se ha añadido nada.';

  @override
  String get copyNewer =>
      'Ese archivo se creó con un Openote más reciente. Actualiza Openote para abrirlo.';

  @override
  String get copyEmpty => 'Ese archivo no tiene páginas. No se añadió nada.';

  @override
  String get nbdFreeUp => 'Liberar espacio';

  @override
  String get nbdFreeingUp => 'Liberando espacio…';

  @override
  String get nbdFreeUpTitle => '¿Liberar espacio?';

  @override
  String get nbdFreeUpBody =>
      'Esto reduce el archivo de trabajo. No cambia nada en tus páginas.\n\nOpenote comprueba primero que cada imagen esté a salvo en la carpeta del cuaderno.\n\nDespués muestra los vídeos y archivos sin usar para que elijas.';

  @override
  String get nbdFreeUpNothing => 'No hay nada que liberar.';

  @override
  String dropMoveToNotebook(String notebook) {
    return 'Mover a «$notebook»';
  }

  @override
  String navMoveDone(String name, String notebook) {
    return '«$name» se movió a «$notebook». Queda una copia en la papelera del cuaderno anterior.';
  }

  @override
  String navMoveUnreadable(String name) {
    return 'No se pudo mover «$name» porque algunos de sus archivos no se pueden leer. No ha cambiado nada.';
  }

  @override
  String get navMoveReadOnly =>
      'No se pudo mover. Uno de estos cuadernos se creó con un Openote más reciente. Actualiza Openote y vuelve a intentarlo.';

  @override
  String navMoveAlreadyThere(String name) {
    return 'No se pudo mover «$name». Ese cuaderno ya tiene una copia.';
  }

  @override
  String navMoveFailed(String name) {
    return 'No se pudo mover «$name». Sigue donde estaba.';
  }

  @override
  String dropMoveToEndOfNotebook(String notebook) {
    return 'Mover al final de «$notebook»';
  }

  @override
  String expSizeAbout(String size) {
    return 'Unos $size al guardarlo';
  }

  @override
  String get expMdFolder =>
      'Guardar como carpeta de archivos en lugar de un zip';

  @override
  String get nbdPartVideosTip => 'Vídeos y grabaciones';

  @override
  String get nbdPartChangesTip =>
      'Cada cambio, guardado para el historial y la sincronización';

  @override
  String get nbdPartPagesTip => 'Tus páginas, listas para abrir';

  @override
  String get syncAddMirrorTip => 'Una copia actualizada en otro lugar';

  @override
  String get syncAddBackupTip => 'Copias con fecha, más seguidas las recientes';

  @override
  String backupEveryMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count minutos',
      one: 'Cada minuto',
    );
    return '$_temp0';
  }

  @override
  String backupEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count horas',
      one: 'Cada hora',
    );
    return '$_temp0';
  }

  @override
  String backupEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count días',
      one: 'Cada día',
    );
    return '$_temp0';
  }

  @override
  String backupEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cada $count semanas',
      one: 'Cada semana',
    );
    return '$_temp0';
  }

  @override
  String backupKeepCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Guardar $count copias',
      one: 'Guardar 1 copia',
    );
    return '$_temp0';
  }

  @override
  String binBackupsGoToo(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'También se borran sus $count copias de seguridad en $folder.',
      one: 'También se borra su copia de seguridad en $folder.',
    );
    return '$_temp0';
  }

  @override
  String get binBackupsStay =>
      'Sus copias de seguridad en este dispositivo también se quedan.';

  @override
  String get binEmptyBackupsToo =>
      'También se borran las copias de seguridad de los cuadernos que contiene.';

  @override
  String get versionsTitle => 'Versiones anteriores';

  @override
  String versionsOf(String name) {
    return '«$name»';
  }

  @override
  String get versionsNow => 'Ahora';

  @override
  String get versionsNowBody =>
      'Así está ahora. Elige un momento anterior para comparar.';

  @override
  String get versionsYesterday => 'Ayer';

  @override
  String versionsWhen(String day, String time) {
    return '$day, $time';
  }

  @override
  String versionsTimeRange(String start, String end) {
    return 'de $start a $end';
  }

  @override
  String get versionsPageMade => 'Página creada';

  @override
  String get versionsSectionMade => 'Sección creada';

  @override
  String get versionsGroupMade => 'Grupo creado';

  @override
  String versionsPagesTouched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String get versionsReading => 'Leyendo el historial…';

  @override
  String get versionsNoneTitle => 'Aún no hay versiones anteriores';

  @override
  String get versionsNoneBody => 'Aparecen aquí cuando esto cambie.';

  @override
  String versionsLockedTitle(String name) {
    return '«$name» está bloqueado';
  }

  @override
  String get versionsLockedBody =>
      'Desbloquéalo para ver las versiones anteriores.';

  @override
  String get versionsCantTitle =>
      'No se pudo reconstruir a partir del historial';

  @override
  String get versionsCantBody =>
      'No se cambió nada. Estas copias de seguridad tienen el cuaderno, y cada una se abre como un cuaderno nuevo.';

  @override
  String get versionsCantNoBackups =>
      'No se cambió nada. Añade una copia de seguridad en Archivos y espacio para guardar copias.';

  @override
  String get versionsSame => 'Nada es distinto de ahora.';

  @override
  String versionsBoxesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cuadros son distintos ahora.',
      one: '1 cuadro es distinto ahora.',
    );
    return '$_temp0';
  }

  @override
  String versionsPagesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas son distintas ahora.',
      one: '1 página es distinta ahora.',
    );
    return '$_temp0';
  }

  @override
  String versionsSectionsDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count secciones son distintas ahora.',
      one: '1 sección es distinta ahora.',
    );
    return '$_temp0';
  }

  @override
  String versionsBoxesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Desde entonces se añadieron $count cuadros.',
      one: 'Desde entonces se añadió 1 cuadro.',
    );
    return '$_temp0';
  }

  @override
  String get versionsShowChanges => 'Mostrar cambios';

  @override
  String get versionsChanged => 'Cambiado desde entonces';

  @override
  String get versionsRemoved => 'Quitado desde entonces';

  @override
  String get versionsAdded => 'Añadido desde entonces';

  @override
  String get versionsMoved => 'Movido desde entonces';

  @override
  String get versionsRestored => 'Restaurado';

  @override
  String versionsNowIn(String name) {
    return 'Ahora en «$name»';
  }

  @override
  String get versionsInBin => 'En la papelera';

  @override
  String versionsAndSubpages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Y $count subpáginas',
      one: 'Y 1 subpágina',
    );
    return '$_temp0';
  }

  @override
  String versionsInsideDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas son distintas',
      one: '1 página es distinta',
    );
    return '$_temp0';
  }

  @override
  String get versionsShow => 'Mostrar como era';

  @override
  String get versionsRestoreCopy => 'Restaurar como copia';

  @override
  String get versionsRestoreAll => 'Restaurar todo';

  @override
  String versionsConfirmTitle(String name, String when) {
    return '¿Restaurar «$name» a $when?';
  }

  @override
  String versionsConfirmBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas vuelven a como eran.',
      one: '1 página vuelve a como era.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmReturns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vuelven $count páginas o secciones.',
      one: 'Vuelve 1 página o sección.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmToBin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas o secciones van a la papelera.',
      one: '1 página o sección va a la papelera.',
    );
    return '$_temp0';
  }

  @override
  String get versionsConfirmUndo => 'Puedes deshacerlo.';

  @override
  String versionsRestoredNotice(String name, String when) {
    return 'Se restauró «$name» a $when.';
  }

  @override
  String versionsCopyName(String name, String date) {
    return '$name ($date)';
  }

  @override
  String versionsCopiedNotice(String name, String date) {
    return 'Se copió «$name» como era el $date.';
  }

  @override
  String get backupNoNotebook =>
      'No se pudo abrir esta copia de seguridad porque no tiene archivo de cuaderno. No se cambió nada. Prueba con una más reciente.';

  @override
  String get backupsHeading => 'Copias de seguridad';

  @override
  String backupCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copias con fecha',
      one: '1 copia con fecha',
    );
    return '$_temp0';
  }

  @override
  String get versionsUndoChangedSince =>
      'No se pudo deshacer porque ha cambiado desde entonces. No se cambió nada. Restáuralo desde Versiones anteriores.';

  @override
  String get versionsUndoFailed =>
      'No se pudo deshacer. No se cambió nada. Restáuralo desde Versiones anteriores.';

  @override
  String get versionsChangedSinceOpen =>
      'Esto cambió desde que lo abriste. La comparación ya está actualizada.';

  @override
  String get backupOnThisDevice => 'En este dispositivo';

  @override
  String get versionsRestoreBox => 'Restaurar cuadro';

  @override
  String get saveProblemListLocked =>
      'Un Openote más reciente usó por última vez tu lista de cuadernos. Los cuadernos que añadas, renombres o borres ahora se olvidarán al próximo inicio.\n\nActualiza Openote para solucionarlo.';

  @override
  String get listRepaired => 'Tu lista de cuadernos se reparó automáticamente.';

  @override
  String get storageNeedsUpdate =>
      'Actualiza Openote primero. No ha cambiado nada.';

  @override
  String get storageNoFolder =>
      'No se pudo abrir la carpeta del cuaderno. No ha cambiado nada.';

  @override
  String storagePicturesNotSafe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count imágenes o dibujos aún no están a salvo en la carpeta del cuaderno. Deja el cuaderno abierto un minuto y vuelve a intentarlo.',
      one:
          '1 imagen o dibujo aún no está a salvo en la carpeta del cuaderno. Deja el cuaderno abierto un minuto y vuelve a intentarlo.',
    );
    return '$_temp0';
  }

  @override
  String get storageReopen =>
      'Cierra el cuaderno, ábrelo de nuevo y vuelve a intentarlo.';

  @override
  String get storageNotOpen => 'Abre primero el cuaderno.';

  @override
  String get storageBusy =>
      'Openote está ocupado con un cuaderno. Vuelve a intentarlo cuando termine.';

  @override
  String get storageNoSpaceCheck =>
      'No se pudo comprobar el espacio libre, así que no ha cambiado nada.';

  @override
  String storageNeedsSpace(String needed, String free) {
    return 'Esto necesita $needed libres y el disco tiene $free. No ha cambiado nada.';
  }

  @override
  String get storageInUse =>
      'Otra cosa está usando este cuaderno. Ciérrala y vuelve a intentarlo.';

  @override
  String get storageFreeUpFailed =>
      'No se pudo terminar de liberar espacio. Tus imágenes y dibujos están a salvo.';

  @override
  String get storageAlreadyUpdated => 'Ya está actualizado.';

  @override
  String get storageAlreadyUndone => 'Ya se deshizo.';

  @override
  String get storageHistoryUnreadable =>
      'No se pudo leer el historial del cuaderno. No ha cambiado nada.';

  @override
  String get storageNoHistory =>
      'Aún no hay historial. Cambia algo y vuelve a intentarlo.';

  @override
  String storageHistoryMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Al historial le faltan $count páginas o secciones, así que no ha cambiado nada.',
      one:
          'Al historial le falta 1 página o sección, así que no ha cambiado nada.',
    );
    return '$_temp0';
  }

  @override
  String get storageUpdateFailed =>
      'No se pudo actualizar el almacenamiento. Tus notas no han cambiado.';

  @override
  String get storageUndoFailed =>
      'No se pudo deshacer la actualización. Tus notas no han cambiado.';

  @override
  String get storagePartUnreadable =>
      'No se pudo leer parte de este cuaderno, así que no se quitó nada. Vuelve a intentarlo en un momento.';

  @override
  String get storageStillSaving =>
      'Aún se está guardando. Vuelve a intentarlo en un momento.';

  @override
  String get storageChangesArriving =>
      'Aún están llegando cambios. Vuelve a intentarlo en un momento.';

  @override
  String get storageDeletionsUnreadable =>
      'No se pudieron comprobar los borrados recientes, así que no se quitó ningún vídeo.';

  @override
  String get storageShrinkFailed => 'No se pudo reducir la escritura a mano.';

  @override
  String get storageUpdatingTables => 'Actualizando tablas…';

  @override
  String get storageShrinkingHandwriting => 'Reduciendo la escritura a mano…';

  @override
  String get storageHandwritingShrunk => 'Escritura a mano reducida.';

  @override
  String get barHeading2 => 'Título 2';

  @override
  String get barHeading3 => 'Título 3';

  @override
  String get eraserArea => 'Zona';

  @override
  String get eraserStroke => 'Trazo';

  @override
  String get inkShapeFreehand => 'A mano alzada';

  @override
  String get inkShapeLine => 'Línea (mantén Mayús para que quede recta)';

  @override
  String get inkShapeArrow => 'Flecha (mantén Mayús para que quede recta)';

  @override
  String get inkShapeRectangle => 'Rectángulo (mantén Mayús para un cuadrado)';

  @override
  String get inkShapeEllipse => 'Elipse (mantén Mayús para un círculo)';

  @override
  String get inkShapeTriangle => 'Triángulo';

  @override
  String get colourAutomatic => 'Automático';

  @override
  String get colourAutomaticTip =>
      'Oscuro en páginas claras, claro en páginas oscuras';

  @override
  String get colourMore => 'Más colores';

  @override
  String get colourSuggested => 'Sugeridos';

  @override
  String get colourGrid => 'Colores';

  @override
  String get colourMine => 'Mis colores';

  @override
  String get colourMineAdd => 'Crear un color';

  @override
  String get colourKept => 'Se guarda en «Mis colores»';

  @override
  String get colourUse => 'Usar';

  @override
  String get colourRemove => 'Quitar';

  @override
  String get colourRemoveTip => 'Quitar de «Mis colores»';

  @override
  String get colourRemoved => 'Color quitado';

  @override
  String get colourNoHighlight => 'Sin resaltado';

  @override
  String get colourNoBackground => 'Sin fondo';

  @override
  String get colourBrightness => 'Brillo';

  @override
  String get colourWheel => 'Rueda de colores';

  @override
  String get colourBlue => 'Azul';

  @override
  String get colourRed => 'Rojo';

  @override
  String get colourGreen => 'Verde';

  @override
  String get colourPurple => 'Morado';

  @override
  String get colourGold => 'Dorado';

  @override
  String get colourYellow => 'Amarillo';

  @override
  String get colourPink => 'Rosa';

  @override
  String get touchDrawAutoTip =>
      'Los dedos dejan de dibujar cuando usas un lápiz';

  @override
  String get colourHighlightTitle => 'Color de resaltado';

  @override
  String get fontSearch => 'Buscar fuentes';

  @override
  String get fontNoMatch => 'No hay fuentes que coincidan.';

  @override
  String get fontDefault => 'Predeterminada';

  @override
  String get fontSample =>
      'El veloz murciélago hindú comía feliz cardillo y kiwi';

  @override
  String get objectRowSwitchToCanvas => 'Cambiar a lienzo';

  @override
  String get objectRowSwitchToPages => 'Cambiar a páginas';

  @override
  String get barUpdateOpenote => 'Actualizar Openote';

  @override
  String get barMore => 'Más';

  @override
  String get menuPin => 'Fijar';

  @override
  String get menuUnpin => 'Soltar';

  @override
  String get menuPinAllPdf => 'Fijar todas las páginas del PDF';

  @override
  String get menuUnpinAllPdf => 'Soltar todas las páginas del PDF';

  @override
  String menuPinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se fijaron $count páginas.',
      one: 'Se fijó 1 página.',
    );
    return '$_temp0';
  }

  @override
  String menuUnpinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se soltaron $count páginas.',
      one: 'Se soltó 1 página.',
    );
    return '$_temp0';
  }

  @override
  String get menuSavePicture => 'Guardar imagen como';

  @override
  String get menuOpenPdf => 'Abrir PDF';

  @override
  String get menuShowAsWindow => 'Mostrar como ventana';

  @override
  String get menuChangeToLink => 'Cambiar a enlace';

  @override
  String get menuBackgroundColour => 'Color de fondo';

  @override
  String get menuRemoveBackground => 'Quitar el fondo';

  @override
  String get menuCut => 'Cortar';

  @override
  String get menuPaste => 'Pegar';

  @override
  String get menuGroup => 'Agrupar';

  @override
  String get menuUngroup => 'Desagrupar';

  @override
  String get menuBringToFront => 'Traer al frente';

  @override
  String get menuSendToBack => 'Enviar al fondo';

  @override
  String get menuDelete => 'Eliminar';

  @override
  String get menuDeleteKey => 'Supr';

  @override
  String get pageBackground => 'Fondo de la página';

  @override
  String get pictureNotHere =>
      'Esa imagen aún no ha llegado. Vuelve a intentarlo cuando se sincronice.';

  @override
  String get pdfNotHere =>
      'Ese PDF aún no ha llegado. Vuelve a intentarlo cuando se sincronice.';

  @override
  String savedTo(String path) {
    return 'Guardado en $path.';
  }

  @override
  String get dropToAdd => 'Suelta para añadir';

  @override
  String dropAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count elementos.',
      one: 'Se añadió 1 elemento.',
    );
    return '$_temp0';
  }

  @override
  String get dropNoFolders => 'No se pueden añadir carpetas. Suelta archivos.';

  @override
  String get dropFailed => 'No se pudo añadir.';

  @override
  String linkCouldNotOpen(String address) {
    return 'No se pudo abrir $address.';
  }

  @override
  String get windowTitle => 'Ventana';

  @override
  String get windowExplain => 'Una vista en directo de parte de otra página.';

  @override
  String get windowFindPage => 'Buscar una página';

  @override
  String get windowNoMatch => 'No hay páginas que coincidan.';

  @override
  String get windowChangePage => 'Cambiar de página';

  @override
  String windowDragOver(String title) {
    return 'Arrastra sobre «$title» para elegir qué mostrar.';
  }

  @override
  String windowThisPage(String title) {
    return '$title (esta página)';
  }

  @override
  String get windowWholePage => 'Página entera';

  @override
  String get windowDragArea => 'Arrastra para elegir una zona';

  @override
  String get windowAreaChosen => 'Zona elegida';

  @override
  String get windowInsert => 'Insertar ventana';

  @override
  String get windowNewer => 'Actualiza Openote para ver esta ventana.';

  @override
  String get windowPageDeleted => 'Se borró la página de esta ventana.';

  @override
  String get windowOwnPage =>
      'Una ventana no puede mostrar toda su propia página.';

  @override
  String get windowNothingYet => 'Aún no hay nada que mostrar.';

  @override
  String get windowHasPasscode => 'Esta página tiene contraseña.';

  @override
  String windowOpen(String title) {
    return 'Abrir «$title»';
  }

  @override
  String get windowInBin => 'Esta página está en la papelera';

  @override
  String windowDeletedTitle(String title) {
    return '$title (borrada)';
  }

  @override
  String get windowDeletedPage => 'Página borrada';

  @override
  String get panelTags => 'Etiquetas';

  @override
  String get panelOutline => 'Esquema';

  @override
  String get panelLinks => 'Enlaces';

  @override
  String panelClose(String panel) {
    return 'Cerrar $panel';
  }

  @override
  String a11yCodeBox(String code) {
    return 'Cuadro de código. $code';
  }

  @override
  String a11yEquation(String equation) {
    return 'Ecuación. $equation';
  }

  @override
  String a11yFile(String name) {
    return 'Archivo: $name';
  }

  @override
  String a11yFlashcard(String question) {
    return 'Ficha: $question';
  }

  @override
  String a11yGraph(String equation) {
    return 'Gráfica de $equation';
  }

  @override
  String a11yEvaluate(String equation) {
    return 'Evaluar $equation';
  }

  @override
  String get a11yUnknownBox => 'Cuadro desconocido';

  @override
  String get pageTitleHint => 'Título de la página';

  @override
  String pageTitleA11y(String title) {
    return 'Título de la página: $title';
  }

  @override
  String canvasDuplicate(String keys) {
    return 'Duplicar ($keys)';
  }

  @override
  String get tableHeader => 'Encabezado';

  @override
  String dateDayFullYear(
      String weekday, String day, String month, String year) {
    return '$weekday $day $month $year';
  }

  @override
  String get exportPageFailed =>
      'Esta página no se pudo exportar. Ábrela en Openote y expórtala sola.';

  @override
  String expPagesPictured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count páginas van como imágenes, porque no se pudieron dibujar con normalidad.',
      one: '1 página va como imagen, porque no se pudo dibujar con normalidad.',
    );
    return '$_temp0';
  }

  @override
  String expPagesNotExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count páginas no se pudieron exportar. Abre cada una y expórtala sola.',
      one: '1 página no se pudo exportar. Ábrela y expórtala sola.',
    );
    return '$_temp0';
  }

  @override
  String get planUntitledSection => 'Sección sin título';

  @override
  String get planRepeats => 'Se repite. No se muestran las fechas posteriores.';

  @override
  String get planOnline => 'en línea';

  @override
  String get calNoAddress => 'Pega una dirección de calendario.';

  @override
  String get calUnreadableFile => 'No se pudo leer ese archivo.';

  @override
  String get calNotAddress => 'Eso no es una dirección web.';

  @override
  String calTooBig(String size) {
    return 'Ese calendario es demasiado grande. El límite es de $size MB.';
  }

  @override
  String get calNotCalendar => 'Esa dirección no es un calendario.';

  @override
  String get calNeedsPassword =>
      'Ese calendario necesita contraseña. Usa su dirección privada. En Google Calendar: Configuración ▸ tu calendario ▸ «Dirección secreta en formato iCal».';

  @override
  String get calNotFound =>
      'No hay nada en esa dirección. Comprueba que no haya caducado.';

  @override
  String get calBusy =>
      'El servidor del calendario está ocupado. Vuelve a intentarlo en unos minutos.';

  @override
  String get calServerProblem =>
      'El servidor del calendario tiene un problema. Vuelve a intentarlo más tarde.';

  @override
  String calStatus(String code) {
    return 'No se pudo cargar el calendario (error $code).';
  }

  @override
  String get calUnreachable =>
      'No se pudo llegar a esa dirección. Compruébala y revisa tu conexión.';

  @override
  String get calInsecure =>
      'No se pudo conectar de forma segura con ese servidor.';

  @override
  String get calTimeout => 'El servidor tardó demasiado en responder.';

  @override
  String get calUnfinished =>
      'El calendario no terminó de descargarse. Descarga el archivo .ics y pega aquí su ubicación.';

  @override
  String get calUnknown => 'No se pudo cargar el calendario.';

  @override
  String get exportFolderExists => 'Esa carpeta ya existe.';

  @override
  String get importThisFolder => 'Importar esta carpeta';

  @override
  String get exportColumn => 'Columna';

  @override
  String get exportWindowLocked => 'Ventana a una página bloqueada';

  @override
  String exportWindowOnto(String title) {
    return 'Ventana: $title';
  }

  @override
  String get exportMdNoDrawing =>
      'Markdown no puede mostrar el dibujo de esta página. Expórtala como PDF para verlo.';

  @override
  String get importTitle => 'Importando notas';

  @override
  String get importArriveNote =>
      'Las páginas aparecen en la barra lateral a medida que llegan. Puedes usarlas enseguida.';

  @override
  String get importHide => 'Ocultar';

  @override
  String get importStop => 'Detener la importación';

  @override
  String importPagesOf(int done, int total) {
    return '$done de $total páginas';
  }

  @override
  String get importFailedTitle => 'La importación falló';

  @override
  String get importCancelledTitle => 'Importación cancelada';

  @override
  String get importReadyTitle => 'Cuaderno listo';

  @override
  String get importOpenNotebook => 'Abrir cuaderno';

  @override
  String get importNoLocation => 'No se pudo leer ese archivo.';

  @override
  String importFileDone(String what) {
    return 'Se importó: $what.';
  }

  @override
  String importFileDoneSkipped(String what, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se importó: $what. No se pudieron leer $count secciones.',
      one: 'Se importó: $what. No se pudo leer 1 sección.',
    );
    return '$_temp0';
  }

  @override
  String get importNothingReadable => 'No se pudo leer nada de ese archivo.';

  @override
  String get importFileFailed => 'No se pudo importar el archivo.';

  @override
  String importLostSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count secciones, se reintentarán',
      one: '1 sección, se reintentará',
    );
    return '$_temp0';
  }

  @override
  String importLostPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas, se reintentarán',
      one: '1 página, se reintentará',
    );
    return '$_temp0';
  }

  @override
  String importLostInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'escritura a mano en $count páginas',
      one: 'escritura a mano en 1 página',
    );
    return '$_temp0';
  }

  @override
  String importLostPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imágenes',
      one: '1 imagen',
    );
    return '$_temp0';
  }

  @override
  String importLostFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos',
      one: '1 archivo',
    );
    return '$_temp0';
  }

  @override
  String arrivalPages(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String arrivalPictures(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n imágenes',
      one: '1 imagen',
    );
    return '$_temp0';
  }

  @override
  String arrivalStrokes(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n trazos a mano',
      one: '1 trazo a mano',
    );
    return '$_temp0';
  }

  @override
  String arrivalTags(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n etiquetas',
      one: '1 etiqueta',
    );
    return '$_temp0';
  }

  @override
  String listAnd(String first, String last) {
    return '$first y $last';
  }

  @override
  String importCsvCapped(int count, int total, int rows, int columns) {
    return 'Se importaron $count de $total filas. Una tabla admite hasta $rows × $columns.';
  }

  @override
  String get importUntitledNotebook => 'Cuaderno sin título';

  @override
  String get importUnnamedSection => 'Sección';

  @override
  String get importUnnamedPage => 'Página importada';

  @override
  String get importUnnamedFile => 'Archivo';

  @override
  String get importOneNoteSection => 'Sección de OneNote';

  @override
  String get importReadingSection => 'Leyendo la sección…';

  @override
  String importPageOf(int done, int total) {
    return 'Importando la página $done de $total…';
  }

  @override
  String unfinishedStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importación detenida con $count páginas pendientes.',
      one: 'Importación detenida con 1 página pendiente.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedStoppedSome =>
      'Importación detenida con algunas páginas pendientes.';

  @override
  String unfinishedArriving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aún importando: faltan $count páginas.',
      one: 'Aún importando: falta 1 página.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedArrivingSome => 'Aún faltan algunas páginas.';

  @override
  String get unfinishedFinishNow => 'Terminar ahora';

  @override
  String get unfinishedLeave => 'No terminar';

  @override
  String get graphSignedOut =>
      'Tu sesión de Microsoft caducó. Vuelve a iniciar sesión.';

  @override
  String get graphNoSignInSetUp =>
      'Esta copia de Openote no puede iniciar sesión en Microsoft.';

  @override
  String get graphNoBrowser =>
      'No se pudo abrir el navegador para iniciar sesión.';

  @override
  String get graphSignInUnfinished =>
      'No se terminó de iniciar sesión, así que no se importó nada.';

  @override
  String get graphSignInMismatch =>
      'Ese inicio de sesión no coincidía, así que se rechazó.';

  @override
  String get graphUnreachable =>
      'No se pudo conectar con Microsoft. Revisa tu conexión. Las páginas importadas están a salvo.';

  @override
  String get graphUnreadableReply =>
      'No se pudo leer la respuesta de Microsoft.';

  @override
  String get graphNotApproved =>
      'Tu organización no ha aprobado Openote. Puede que un administrador deba permitirlo.';

  @override
  String get graphAppRefused =>
      'Microsoft rechazó esta copia de Openote. No es tu cuenta. Informa del problema.';

  @override
  String get graphNeedsPermission =>
      'Openote necesita tu permiso para leer tus cuadernos.';

  @override
  String get graphSignInRefused => 'Microsoft no completó el inicio de sesión.';

  @override
  String get graphBusy =>
      'Microsoft está ocupado. Vuelve a intentarlo más tarde.';

  @override
  String get graphReadFailed => 'No se pudo leer de OneNote.';

  @override
  String get graphNotebookRefused =>
      'Microsoft no deja que Openote lea ese cuaderno.';

  @override
  String get graphNotebookGone => 'Ese cuaderno ya no está en OneNote.';

  @override
  String get graphStopped => 'Detenido.';

  @override
  String get graphPageFailed => 'No se pudo iniciar sesión';

  @override
  String get graphPageSignedIn => 'Sesión iniciada';

  @override
  String get graphPageClose => 'Puedes cerrar esta pestaña.';

  @override
  String get graphPageBack => 'Puedes cerrar esta pestaña y volver a Openote.';

  @override
  String get graphLinkNotUnderstood =>
      'Eso no es un enlace de OneNote. Pega el enlace completo.';

  @override
  String get graphLinkNotOpenable =>
      'Microsoft no pudo abrir ese enlace. Puede haber caducado o puede que no tengas acceso.';

  @override
  String get graphWrongAccountKind =>
      'Ese enlace necesita otro tipo de cuenta. Usa otra cuenta.';

  @override
  String get graphLinkPersonalSoon =>
      'Los enlaces a cuadernos personales aún no están listos. Usa un archivo.';

  @override
  String get graphLinkNotPublic =>
      'Ese enlace pide iniciar sesión. Pide a quien lo creó que lo comparta con cualquiera que tenga el enlace y vuelve a pegarlo.';

  @override
  String get graphNoBrowserComponent =>
      'A este dispositivo le falta la parte del navegador que Openote necesita para los enlaces. Usa un archivo.';

  @override
  String get oneNoteLinkPartHidden =>
      'Una parte de este cuaderno no está compartida mediante el enlace. Pide a quien lo creó que lo comparta todo.';

  @override
  String get linkStageOpening => 'Abriendo el enlace…';

  @override
  String get linkStageWaiting =>
      'Esperando a que Microsoft muestre el cuaderno…';

  @override
  String get linkStageListing => 'Listando los archivos del cuaderno…';

  @override
  String linkStageDownloading(int done, int total) {
    return 'Descargando la sección $done de $total…';
  }

  @override
  String linkStageReading(int done, int total) {
    return 'Leyendo la sección $done de $total…';
  }

  @override
  String linkAmountOf(int done, int total) {
    return '$done de $total MB';
  }

  @override
  String get linkStageSlow => 'Sigue en marcha. Microsoft tarda en responder.';

  @override
  String get graphLinkStalled =>
      'Microsoft dejó de responder. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get linkTryAgain => 'Reintentar';

  @override
  String get pictureMissingWhy => 'Esta imagen no está en el archivo.';

  @override
  String get graphNoBrowserLinux =>
      'Los enlaces necesitan WebKitGTK. Instala «libwebkit2gtk-4.1-0» (Debian, Ubuntu) o «webkit2gtk4.1» (Fedora) y vuelve a intentarlo.';

  @override
  String get oneNoteLinkHint => 'Pega el enlace aquí';

  @override
  String graphMicrosoftSaid(String reason) {
    return 'Microsoft dijo: $reason';
  }

  @override
  String get updateDownloadBroken =>
      'La descarga no terminó o está dañada, así que no se instaló nada. Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get updateNotVerified =>
      'No se pudo confirmar que esta actualización proviene de Openote, así que no se instaló nada. Revisa tu conexión y vuelve a intentarlo, o descárgala por tu cuenta.';

  @override
  String get updateInstallerFailed => 'No se pudo iniciar el instalador.';

  @override
  String get updateReadMore => 'Lee más en la página de descarga.';

  @override
  String get updateShowMore => 'Mostrar más';

  @override
  String get updateShowLess => 'Mostrar menos';

  @override
  String shellSaveProblemTip(String problem) {
    return '$problem Pulsa para ver los detalles.';
  }

  @override
  String get penTestInstructions =>
      'Dibuja en el cuadro, acerca el lápiz y pulsa sus botones. Luego copia los resultados en tu informe.';

  @override
  String get penTestDrawHere => 'Dibuja y acerca el lápiz aquí';

  @override
  String get keyCtrl => 'Ctrl';

  @override
  String get keyShift => 'Mayús';

  @override
  String get keyEnter => 'Intro';

  @override
  String get keyEsc => 'Esc';

  @override
  String get keySpace => 'Espacio';

  @override
  String get keyBackspace => 'Retroceso';

  @override
  String get keyPageUp => 'RePág';

  @override
  String get keyPageDown => 'AvPág';

  @override
  String get keyHome => 'Inicio';

  @override
  String get keyEnd => 'Fin';

  @override
  String get keyMenu => 'Tecla de menú';

  @override
  String get keyRightClick => 'Clic derecho';

  @override
  String get kmAnywhere => 'En cualquier lugar';

  @override
  String get kmWriting => 'Escritura';

  @override
  String get kmPage => 'Página';

  @override
  String get kmEquations => 'Ecuaciones';

  @override
  String get kmTables => 'Tablas';

  @override
  String get kmCodeBoxes => 'Cuadros de código';

  @override
  String get kmBoards => 'Tableros';

  @override
  String get kmPdf => 'Visor de PDF';

  @override
  String get kmFind => 'Buscar';

  @override
  String get kmKeysAfterWord => 'Tab tras una palabra';

  @override
  String get kmKeysJustType => 'Empieza a escribir';

  @override
  String get kmKeysWrap => '( \" * … con texto seleccionado';

  @override
  String kmKeysSymbol(String space) {
    return 'Barra invertida, un nombre y $space';
  }

  @override
  String get kmKeysSlash => '/ y un número';

  @override
  String kmKeysEqualsSpace(String space) {
    return '= y $space';
  }

  @override
  String kmKeysLeaveTable(String esc) {
    return '$esc, o ↓ desde la última fila';
  }

  @override
  String kmKeysAddCard(String enter, String label) {
    return '$enter en «$label»';
  }

  @override
  String get boardAddCard => 'Añadir una tarjeta';

  @override
  String get kmThisList => 'Esta lista';

  @override
  String get kmNextPrevPage => 'Página siguiente / anterior';

  @override
  String get kmNextPrevSection => 'Sección siguiente / anterior';

  @override
  String get kmNewPage => 'Nueva página después de esta';

  @override
  String get kmNewSubpage => 'Nueva subpágina';

  @override
  String get kmSidebar => 'Ocultar o mostrar la barra lateral';

  @override
  String get kmNewEquation =>
      'Nueva ecuación, o convertir las palabras seleccionadas en una';

  @override
  String get kmNewEquationLine => 'Nueva ecuación en su propia línea';

  @override
  String get kmMoveAround =>
      'Moverse entre la barra lateral, la barra de herramientas, la página, el panel y las ventanas emergentes';

  @override
  String kmReview(String review, String enter, String del) {
    return '$review (solo en inglés). ↑ y ↓ para moverse, $enter acepta, $del omite';
  }

  @override
  String get kmMenu => 'Abrir el menú aquí, o el del cuadro seleccionado';

  @override
  String get kmBack => 'Retroceder un paso';

  @override
  String get kmBoldItalicUnderline => 'Negrita / cursiva / subrayado';

  @override
  String get kmTableOrIndent =>
      'Empezar una tabla. Al principio de una línea, sangrar';

  @override
  String get kmItalicLadder => 'Cursiva. Otra vez para negrita, luego ambas';

  @override
  String get kmMarkdownLadders =>
      'Código / subíndice, luego tachado / superíndice / cursiva, luego negrita / ecuación';

  @override
  String get kmSubSuper => 'Subíndice / superíndice (H₂O, x²)';

  @override
  String get kmColour => 'Colorear la selección. Otra vez para quitar';

  @override
  String get kmCase => 'Selección a MAYÚSCULAS. Otra vez para minúsculas';

  @override
  String get menuChangeCase => 'Mayúsculas/minúsculas';

  @override
  String kmTagLine(String tags) {
    return 'Etiquetar la línea: $tags';
  }

  @override
  String get kmPaste => 'Pegar';

  @override
  String get kmUnicode => 'Cambiar entre un carácter y su código U+';

  @override
  String get kmWrap => 'Rodear la selección con ellos';

  @override
  String get kmSelectNextBox => 'Seleccionar el cuadro siguiente / anterior';

  @override
  String get kmSelectNearest =>
      'Seleccionar el cuadro más cercano en esa dirección';

  @override
  String get kmEditBox => 'Editar el cuadro seleccionado';

  @override
  String get kmWriteInBox => 'Escribir en el cuadro seleccionado';

  @override
  String kmMoveBox(String shift) {
    return 'Mover el cuadro (añade $shift para 1 px)';
  }

  @override
  String get kmTools => 'Seleccionar, Texto, Bolígrafo, Marcador, Borrador';

  @override
  String get kmCopyBoxes => 'Copiar / cortar / pegar cuadros';

  @override
  String get kmDuplicateBox => 'Duplicar el cuadro';

  @override
  String get kmGroup => 'Agrupar / desagrupar';

  @override
  String get kmDelete => 'Eliminar la selección';

  @override
  String get kmRedo => 'Rehacer';

  @override
  String get kmPrint => 'Imprimir la página';

  @override
  String get kmZoom => 'Acercar / alejar';

  @override
  String get kmResetZoom => 'Restablecer el zoom';

  @override
  String get kmEqStart => 'Nueva ecuación';

  @override
  String get kmEqFinish => 'Terminar y seguir escribiendo';

  @override
  String get kmEqNextEmpty => 'Casilla vacía siguiente / anterior';

  @override
  String get kmEqLeftRight => 'Avanzar, entrando en fracciones y raíces';

  @override
  String get kmEqUpDown => 'Moverse entre arriba y abajo, o entre filas';

  @override
  String get kmEqSymbols => 'Símbolos por nombre, como \\alpha o \\sqrt';

  @override
  String get kmEqFraction => 'Una fracción, como 1/2';

  @override
  String get kmEqBecome => 'Se convierten en ≤ ≥ ≠ →';

  @override
  String get kmEqSpace => 'Un espacio, o terminar el nombre de un símbolo';

  @override
  String get kmEqBackspace => 'Entrar en una fracción o raíz antes de borrar';

  @override
  String get kmSubSuperShort => 'Subíndice / superíndice';

  @override
  String get kmEqClipboard => 'Copiar, cortar o pegar como LaTeX';

  @override
  String get kmNewRow => 'Nueva fila';

  @override
  String get kmNewColumn => 'Nueva columna';

  @override
  String get kmEqAnswer => 'Añadir el resultado';

  @override
  String get kmTableTab =>
      'Celda siguiente / anterior. En la última se añade una fila';

  @override
  String get kmTableArrows => 'Moverse entre celdas';

  @override
  String get kmTableEnter => 'Celda de abajo. En la última se añade una fila';

  @override
  String get kmTableNewLine => 'Nueva línea en la celda';

  @override
  String get kmTableLeave => 'Salir de la tabla';

  @override
  String get kmTableMenu => 'Insertar o eliminar una fila o columna';

  @override
  String get kmIndent => 'Sangrar';

  @override
  String get kmBoardOpen =>
      'Abrir el tablero. Otra vez para editar una tarjeta';

  @override
  String get kmBoardArrows => 'Moverse entre tarjetas y columnas';

  @override
  String get kmBoardMove => 'Mover la tarjeta';

  @override
  String get kmBoardNew => 'Nueva tarjeta';

  @override
  String get kmBoardDelete => 'Eliminar la tarjeta';

  @override
  String get kmBoardLeave => 'Salir del tablero';

  @override
  String kmStudyShow(String good) {
    return 'Mostrar respuesta. Otra vez para $good';
  }

  @override
  String kmStudyGrade(String grades) {
    return 'Calificar: $grades';
  }

  @override
  String get kmStudySave => 'Guardar la ficha';

  @override
  String get kmPdfPage => 'Página anterior / siguiente';

  @override
  String get kmFirstLast => 'Primera / última página';

  @override
  String get kmScroll => 'Desplazarse';

  @override
  String get kmSelectAllCopy => 'Seleccionar todo / copiar';

  @override
  String get kmFindOpen => 'Abrir la barra de búsqueda';

  @override
  String get kmFindMatch => 'Coincidencia siguiente / anterior';

  @override
  String get startBlockedTitle => 'Openote no puede guardar en esta carpeta';

  @override
  String get startBlockedGuarded =>
      'El «Acceso controlado a carpetas» de Seguridad de Windows está bloqueando Openote.';

  @override
  String get startBlockedDenied =>
      'Openote no tiene permiso para guardar aquí.';

  @override
  String get startBlockedFailed => 'Openote no pudo guardar aquí.';

  @override
  String get startNotebooksIn => 'Tus cuadernos están en:';

  @override
  String get startNotesSafe => 'Tus notas están a salvo y sin cambios.';

  @override
  String get startCopying => 'Copiando tus cuadernos…';

  @override
  String get startCopyNotebooks => 'Copiar cuadernos';

  @override
  String startCopiesTo(String folder) {
    return 'Los copia en $folder. Los originales se quedan.';
  }

  @override
  String get startCopyFailed => 'No se pudieron copiar los cuadernos.';

  @override
  String get startAllowHere => 'O permite que Openote guarde aquí';

  @override
  String get startAllowSteps =>
      '1. Abre Seguridad de Windows y luego Protección contra virus y amenazas.\n2. En Protección contra ransomware, elige Administrar la protección contra ransomware.\n3. Elige Permitir una aplicación mediante el acceso controlado a carpetas, luego Agregar una aplicación permitida, y elige Openote.\n4. Vuelve a abrir Openote.';

  @override
  String get startFailedTitle => 'Openote no pudo iniciarse';

  @override
  String get startFailedBody =>
      'Tus notas no se han visto afectadas. Informa del problema e incluye los detalles de abajo.';

  @override
  String get nbSomeInkLeftOut =>
      ' Parte de la escritura a mano no se pudo leer y se omitió.';

  @override
  String get insertPickerFailed => 'No se pudo abrir el selector de archivos.';

  @override
  String get insertTableNoRows => 'Ese archivo no tiene filas.';

  @override
  String get insertVideoFailed => 'No se pudo añadir el vídeo.';

  @override
  String get insertNoOtherPages => 'Aún no hay otras páginas.';

  @override
  String get insertOpeningPdf => 'Abriendo el PDF…';

  @override
  String insertImportingPage(int done, int total) {
    return 'Importando la página $done de $total…';
  }

  @override
  String get commonDetails => 'Detalles';

  @override
  String get fileOpenInApp => 'Abrir en tu app habitual';

  @override
  String get commonSaveCopy => 'Guardar una copia';

  @override
  String get pdfOpenToRead => 'Abrir para leer y copiar';

  @override
  String pdfPagesOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas. Ábrelo para leer y copiar.',
      one: '1 página. Ábrelo para leer y copiar.',
    );
    return '$_temp0';
  }

  @override
  String get linkCantOpen => 'Openote no puede abrir este enlace';

  @override
  String get linkOpenFailed => 'No se pudo abrir el enlace.';

  @override
  String get fileMissing => 'Falta el archivo.';

  @override
  String get fileTooBigToImport =>
      'Este archivo es demasiado grande para traerlo.';

  @override
  String get fileNotReadableToImport => 'No se pudo leer este archivo.';

  @override
  String get fileNoApp =>
      'Ninguna app de este dispositivo abre este tipo de archivo. Guarda una copia.';

  @override
  String get videoNoApp =>
      'Ninguna app de este dispositivo abre este tipo de archivo.';

  @override
  String get fileOpenFailed => 'No se pudo abrir el archivo.';

  @override
  String get fileRunTitle => '¿Ejecutar este archivo?';

  @override
  String get fileRunBody =>
      'Este archivo es un programa: abrirlo lo ejecuta. Ejecútalo solo si sabes qué es y de dónde viene.';

  @override
  String get fileSaveCopyInstead => 'Guardar una copia';

  @override
  String get fileRunIt => 'Ejecutarlo';

  @override
  String get copyFailed => 'No se pudo guardar la copia.';

  @override
  String get pdfNotHereYet =>
      'Aún no está aquí. Puede que se esté sincronizando.';

  @override
  String get pictureMissing => 'Falta la imagen';

  @override
  String get videoDefaultName => 'Grabación';

  @override
  String get videoClosePlayer => 'Cerrar el reproductor';

  @override
  String get videoPlayHere => 'Reproducir aquí';

  @override
  String get videoOpenInPlayer => 'Abrir en tu reproductor habitual';

  @override
  String get videoWhyCantPlay => '¿Por qué no se puede reproducir aquí?';

  @override
  String get videoNoFile => 'Este vídeo no tiene archivo';

  @override
  String get videoNotInCopy => 'Este vídeo no está en esta copia del cuaderno';

  @override
  String get videoPlayFailed => 'No se pudo reproducir este vídeo.';

  @override
  String get videoPlay => 'Reproducir';

  @override
  String get videoPause => 'Pausa';

  @override
  String get videoMute => 'Silenciar';

  @override
  String get videoUnmute => 'Activar sonido';

  @override
  String get videoFullScreen => 'Pantalla completa';

  @override
  String get videoExitFullScreen => 'Salir de pantalla completa';

  @override
  String get videoPosition => 'Posición en el vídeo';

  @override
  String videoPlaysElsewhere(String size) {
    return '$size · se reproduce en tu reproductor habitual';
  }

  @override
  String get videoNeedsPackage => 'Para reproducir aquí falta un paquete';

  @override
  String videoLinuxAdvice(String commands) {
    return 'Openote reproduce vídeo con libmpv, que no está instalado.\n\n$commands\n\nLos paquetes .deb y .rpm lo instalan por sí mismos. Esto suele pasar solo cuando Openote se descomprimió a mano.';
  }

  @override
  String get mediaLinkTitle => 'Añadir un vídeo o enlace';

  @override
  String get mediaLinkBody =>
      'Un enlace se abre en el navegador. Úsalo para un vídeo de YouTube o de cualquier otro sitio.';

  @override
  String get mediaLinkNeedsHttp =>
      'Usa una dirección web que empiece por http o https.';

  @override
  String get mediaLinkName => 'Nombre (opcional)';

  @override
  String get mediaLinkExample => 'Clase 7: Tablas de verdad';

  @override
  String get mediaLinkChooseFile => 'Elegir un archivo';

  @override
  String get mediaLinkAdd => 'Añadir enlace';

  @override
  String get mediaCopying => 'Copiando en el cuaderno';

  @override
  String get mediaCopyStopClose => 'Detener y cerrar';

  @override
  String get mediaCopyKeep => 'Seguir copiando';

  @override
  String get mediaCopyLeaveBody =>
      'Si cierras ahora, se detiene la copia y se elimina la parte copiada.';

  @override
  String get mediaCopyLeaveTitle => 'Aún se está copiando un vídeo';

  @override
  String mediaCopyProgress(int percent, String size) {
    return '$percent % de $size';
  }

  @override
  String codeRunTip(String keys) {
    return 'Ejecutar ($keys)';
  }

  @override
  String get codeCopy => 'Copiar código';

  @override
  String get codeClearOutput => 'Borrar salida';

  @override
  String codeShowingFirst(int count) {
    return 'Se muestran las primeras $count filas.';
  }

  @override
  String get codeLanguage => 'Lenguaje';

  @override
  String get codeOutput => 'Salida';

  @override
  String get codeError => 'Error';

  @override
  String get codeGroupRunsHere => 'Se ejecuta en este dispositivo';

  @override
  String get codeGroupCFamily => 'Familia C';

  @override
  String get codeGroupCommon => 'Lenguajes comunes';

  @override
  String get codeGroupWeb => 'Páginas web';

  @override
  String get codeGroupMaths => 'Matemáticas y estadística';

  @override
  String get codeGroupHardware => 'Hardware';

  @override
  String get codeGroupFunctional => 'Funcionales y lógicos';

  @override
  String get codeGroupData => 'Archivos de datos';

  @override
  String get codeGroupTerminal => 'Terminal';

  @override
  String get codeGroupPlain => 'Sin formato';

  @override
  String get codeGroupRecent => 'Recientes';

  @override
  String get codeSearch => 'Buscar lenguajes';

  @override
  String get codeNoMatch => 'Ningún lenguaje coincide.';

  @override
  String get codePlainText => 'Texto sin formato';

  @override
  String get codePseudocode => 'Pseudocódigo';

  @override
  String get codeAssembly => 'Ensamblador';

  @override
  String get codeRunStartFailed => 'No se pudo ejecutar este código.';

  @override
  String get codeNothingReadable => 'El código no mostró nada legible.';

  @override
  String codeStopped(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Se detuvo tras $seconds segundos.',
      one: 'Se detuvo tras 1 segundo.',
    );
    return '$_temp0';
  }

  @override
  String codeNoRunner(String language) {
    return '$language no puede ejecutarse en este dispositivo.';
  }

  @override
  String get codeSqlUnsafe =>
      'SQL no puede ejecutarse de forma segura en este dispositivo, así que no se ejecutó.';

  @override
  String get codeDone => 'Hecho.';

  @override
  String get codeDoneNothingPrinted => 'Hecho. No se mostró nada.';

  @override
  String codeTablesOnPage(String names) {
    return 'Tablas de esta página: $names';
  }

  @override
  String get codeNoTablesYet => 'Aún ninguna. Añade una tabla a esta página.';

  @override
  String get codeCantRun => 'Esta copia de Openote no puede ejecutar código.';

  @override
  String codeOutputCut(int size) {
    return 'Salida cortada en $size KB.';
  }

  @override
  String get boardColTodo => 'Por hacer';

  @override
  String get boardColDoing => 'En curso';

  @override
  String get boardColDone => 'Hecho';

  @override
  String get boardNewColumn => 'Nueva columna';

  @override
  String get boardEditCard => 'Editar tarjeta';

  @override
  String get boardDeleteCard => 'Eliminar tarjeta';

  @override
  String get boardAddColumn => 'Añadir una columna';

  @override
  String get boardDeleteEmptyColumn => 'Eliminar esta columna vacía';

  @override
  String get mathDoorShapes => 'Estructuras';

  @override
  String get mathDoorOperators => 'Operadores';

  @override
  String get mathDoorCompare => 'Comparar';

  @override
  String get mathDoorCalculus => 'Cálculo';

  @override
  String get mathDoorGreek => 'Griego';

  @override
  String get mathDoorSets => 'Conjuntos';

  @override
  String get mathDoorFunctions => 'Funciones';

  @override
  String get mathDoorSubjects => 'Materias';

  @override
  String get mathTipShapes =>
      'Potencias, raíces, paréntesis, matrices y acentos';

  @override
  String get mathTipOperators => 'Más o menos, por, entre y más';

  @override
  String get mathTipCompare => 'Igual, desigualdades y flechas';

  @override
  String get mathTipCalculus =>
      'Derivadas, integrales, límites, sumas y productos';

  @override
  String get mathTipGreek => 'Todas las letras griegas';

  @override
  String get mathTipSets =>
      'Pertenencia, subconjuntos, conjuntos numéricos y lógica';

  @override
  String get mathTipFunctions => 'sen, cos, log y más';

  @override
  String get mathTipSubjects => 'Geometría, estadística y ciencias';

  @override
  String get mathCatBuild => 'Estructuras';

  @override
  String get mathCatCommon => 'Comunes';

  @override
  String get mathCatSets => 'Conjuntos y lógica';

  @override
  String get mathCatStats => 'Estadística';

  @override
  String get mathCatGeometry => 'Geometría';

  @override
  String get mathCatScience => 'Ciencias';

  @override
  String get mathSearchHint => 'Buscar, como «distinto» o «theta»';

  @override
  String mathSearchFirst(String enter) {
    return '$enter elige el primer resultado';
  }

  @override
  String mathNoButton(String more, String writeLatex) {
    return 'Aún no hay un botón para eso. Puedes escribir cualquier cosa desde $more ▸ $writeLatex.';
  }

  @override
  String get mathFindSymbol => 'Buscar un símbolo por nombre';

  @override
  String get mathWriteLatex => 'Escribir LaTeX';

  @override
  String get mathWritingLatex =>
      'Escribiendo LaTeX. Aquí va todo lo que los botones no pueden hacer.';

  @override
  String get mathBackToButtons => 'Volver a los botones';

  @override
  String get mathLatexHint =>
      'LaTeX o matemáticas sencillas, como \\sum_(n=1)^oo 1/n^2';

  @override
  String mathTips(String space) {
    return '1/2 crea una fracción · \\sqrt \\sum \\theta · = y luego $space lo calcula · Tab pasa a la casilla siguiente';
  }

  @override
  String get mathButtonsCantShow =>
      'Los botones no pueden mostrar esto, así que se queda en LaTeX.';

  @override
  String mathButtonsCantShowBit(String bit) {
    return 'Los botones aún no pueden mostrar «$bit», así que se queda en LaTeX.';
  }

  @override
  String get mathGraph => 'Gráfica';

  @override
  String get mathGraphTip => 'Dibujar la gráfica de esta ecuación al lado';

  @override
  String get mathEvaluate => 'Evaluar';

  @override
  String get mathEvaluateTip => 'Probar valores en esta ecuación, al lado';

  @override
  String get mathDegrees => 'Grados. Haz clic para radianes.';

  @override
  String get mathRadians => 'Radianes. Haz clic para grados.';

  @override
  String get mathResetView => 'Restablecer la vista';

  @override
  String get mathAsDecimal => 'Como decimal';

  @override
  String get mathAsFraction => 'Como fracción';

  @override
  String get mathWorkAgain => 'Volver a calcular';

  @override
  String get mathFigures => 'Cifras';

  @override
  String get mathAuto => 'Auto';

  @override
  String get mathNothingToGraph => 'Aún no hay nada que graficar.';

  @override
  String get mathNothingToWorkOut => 'Aún no hay nada que calcular.';

  @override
  String get mathCantWorkOutYet =>
      'Esto usa algo que Openote aún no sabe calcular.';

  @override
  String get mathOneEquals => 'Usa un solo signo igual.';

  @override
  String get mathVerticalNeedsNumber =>
      'Una recta vertical necesita un número, como x = 3.';

  @override
  String get mathXBothSides =>
      'x está a ambos lados, así que no se puede graficar.';

  @override
  String get mathStartWithY => 'Empieza con y = para graficarlo.';

  @override
  String get mathVerticalNoValue =>
      'Una recta vertical no tiene valor que calcular.';

  @override
  String get mathCantRead => 'No se pudo leer.';

  @override
  String get mathCantWorkOut => 'No se pudo calcular.';

  @override
  String get mathOneSide => 'Usa solo un lado del signo igual.';

  @override
  String get mathLogBase => 'Un logaritmo necesita una base mayor que 1.';

  @override
  String get mathFactorial =>
      'Un factorial necesita un número entero de 0 o más.';

  @override
  String get mathOneLetterLeft =>
      'Deja una sola letra a la izquierda y luego prueba valores.';

  @override
  String get mathTooDeep => 'Demasiados paréntesis unos dentro de otros.';

  @override
  String get mathEndsEarly => 'Termina demasiado pronto.';

  @override
  String mathMissing(String mark) {
    return 'Falta $mark.';
  }

  @override
  String mathUnexpected(String text) {
    return 'Openote no esperaba «$text» aquí.';
  }

  @override
  String mathBadNumber(String text) {
    return '«$text» no es un número.';
  }

  @override
  String mathCommaGroup(String number, String whole, String decimal) {
    return '¿$number es $whole o $decimal? Escribe el que quieres decir.';
  }

  @override
  String mathNeedsBrackets(String name) {
    return '$name necesita paréntesis, como $name(a, b).';
  }

  @override
  String mathNeedsNumbers(String name, int count) {
    return '$name necesita $count números.';
  }

  @override
  String mathUnknownName(String name) {
    return 'Openote no conoce «$name».';
  }

  @override
  String get mathEquationGone =>
      'Su ecuación se eliminó, así que no hay nada que calcular.';

  @override
  String get mathNoValue => 'Sin valor';

  @override
  String get mathNotInEquation => 'No está en esta ecuación';

  @override
  String mathEnterValues(String names) {
    return 'Escribe $names';
  }

  @override
  String mathCantShowEnv(String name) {
    return 'Openote aún no puede mostrar «$name». Las matemáticas se guardan tal como se escribieron.';
  }

  @override
  String mathUnknownCommand(String command) {
    return 'Openote aún no conoce $command. Las matemáticas se guardan tal como se escribieron.';
  }

  @override
  String get mathCantShow =>
      'Openote aún no puede mostrar esta ecuación. Las matemáticas se guardan tal como se escribieron.';

  @override
  String get mathPasteUnreadable =>
      'No se pudieron leer esas matemáticas, así que no cambió nada. Siguen en el portapapeles.';

  @override
  String get mathActivateToEdit => 'Activar para editar';

  @override
  String get mathEmpty => 'Vacía';

  @override
  String get listSep => ', ';

  @override
  String get mathEmptyEquation => 'Ecuación vacía. Haz clic para editar.';

  @override
  String get barStyle => 'Estilo';

  @override
  String get barNormalText => 'Texto normal';

  @override
  String get barClearFormatting => 'Borrar formato';

  @override
  String get barSubscript => 'Subíndice';

  @override
  String get barSuperscript => 'Superíndice';

  @override
  String get barLine => 'Línea divisoria';

  @override
  String get drawSize => 'Tamaño';

  @override
  String get mathFind => 'Buscar';

  @override
  String get mathLatex => 'LaTeX';

  @override
  String get mathDegreesName => 'Grados';

  @override
  String get mathRadiansName => 'Radianes';

  @override
  String get drawSelect => 'Seleccionar';

  @override
  String get drawText => 'Texto';

  @override
  String get drawPen => 'Bolígrafo';

  @override
  String get drawHighlighter => 'Marcador';

  @override
  String get drawEraser => 'Borrador';

  @override
  String get drawLasso => 'Lazo';

  @override
  String get pageSnap => 'Ajustar';

  @override
  String get barTag => 'Etiqueta';

  @override
  String get drawShapes => 'Formas';

  @override
  String get drawAutoShapes => 'Autoformas';

  @override
  String get drawAutoShapesTip =>
      'Perfecciona las formas mientras las dibujas. Si está desactivado, mantente quieto al final de una.';

  @override
  String get menuMakeShapes => 'Convertir en formas';

  @override
  String get settingsHoldForShape => 'Mantener quieto para una forma perfecta';

  @override
  String get settingsHoldForShapeHint =>
      'Dibuja una línea, un rectángulo o un círculo y mantente quieto al final.';

  @override
  String mathSymbolName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'frac': 'fracción',
        'power': 'potencia',
        'subscript': 'subíndice',
        'subsup': 'potencia y subíndice',
        'sqrt': 'raíz cuadrada',
        'nthroot': 'raíz enésima',
        'cbrt': 'raíz cúbica',
        'sum': 'suma',
        'int': 'integral',
        'iint': 'integral doble',
        'oint': 'integral cerrada',
        'prod': 'producto',
        'sumin': 'suma de i = 1 a n',
        'suminf': 'suma hasta infinito',
        'prodin': 'producto de i = 1 a n',
        'intdx': 'integral definida, con dx',
        'limx0': 'límite cuando x tiende a 0',
        'limxinf': 'límite cuando x tiende a infinito',
        'lim': 'límite',
        'ddx': 'derivada',
        'partial': 'derivada parcial',
        'paren': 'paréntesis que se ajustan',
        'abs': 'valor absoluto',
        'floor': 'parte entera inferior',
        'ceil': 'parte entera superior',
        'cases': 'por partes',
        'matrix': 'matriz',
        'determinant': 'determinante',
        'binom': 'combinatorio',
        'bar': 'barra',
        'hat': 'gorro',
        'vec': 'flecha de vector',
        'dot': 'punto',
        'tilde': 'tilde',
        'prime': 'prima',
        'words': 'palabras',
        'pm': 'más o menos',
        'times': 'por',
        'div': 'entre',
        'cdot': 'por',
        'neq': 'distinto',
        'approx': 'aproximadamente igual',
        'leq': 'menor o igual',
        'geq': 'mayor o igual',
        'lt': 'menor que',
        'gt': 'mayor que',
        'percent': 'por ciento',
        'degree': 'grados',
        'infty': 'infinito',
        'factorial': 'factorial',
        'propto': 'proporcional a',
        'ldots': 'y así sucesivamente',
        'equiv': 'idéntico a',
        'eq': 'igual',
        'cong': 'congruente con',
        'll': 'mucho menor que',
        'gg': 'mucho mayor que',
        'to': 'tiende a',
        'gets': 'flecha a la izquierda',
        'leftrightarrow': 'en ambos sentidos',
        'implies': 'implica',
        'impliedby': 'es implicado por',
        'iff': 'si y solo si',
        'mapsto': 'se asigna a',
        'therefore': 'por lo tanto',
        'because': 'porque',
        'in': 'pertenece a',
        'notin': 'no pertenece a',
        'subset': 'subconjunto de',
        'subseteq': 'subconjunto o igual',
        'notsubset': 'no es subconjunto de',
        'cup': 'unión',
        'cap': 'intersección',
        'emptyset': 'conjunto vacío',
        'setminus': 'menos',
        'naturals': 'números naturales',
        'integers': 'números enteros',
        'rationals': 'números racionales',
        'reals': 'números reales',
        'complex': 'números complejos',
        'forall': 'para todo',
        'exists': 'existe',
        'lnot': 'no',
        'land': 'y',
        'lor': 'o',
        'oplus': 'o exclusivo',
        'mid': 'divide a',
        'nmid': 'no divide a',
        'xbar': 'media muestral',
        'xhat': 'estimación',
        'sim': 'se distribuye como',
        'mu': 'media',
        'sigma_sym': 'desviación típica',
        'variance': 'varianza',
        'prob': 'probabilidad',
        'expect': 'valor esperado',
        'given': 'dado',
        'angle': 'ángulo',
        'triangle': 'triángulo',
        'parallel': 'paralela a',
        'perp': 'perpendicular a',
        'similar': 'semejante a',
        'congruent': 'congruente con',
        'rlharp': 'reacción reversible',
        'Delta_sci': 'variación de',
        'rho': 'densidad',
        'lambda_sci': 'longitud de onda',
        'hbar': 'constante de Planck reducida',
        'nabla': 'gradiente',
        'fn_arcsin': 'arcoseno',
        'fn_arccos': 'arcocoseno',
        'fn_arctan': 'arcotangente',
        'fn_gcd': 'máximo común divisor',
        'fn_lcm': 'mínimo común múltiplo',
        'fn_max': 'el mayor de',
        'fn_min': 'el menor de',
        'fn_nCr': 'combinaciones',
        'fn_nPr': 'permutaciones',
        'fn_logbase': 'logaritmo en base',
        'fn_etox': 'e elevado a',
        'fn_mod': 'resto',
        'fn_dx': 'respecto de x',
        'nless': 'no menor que',
        'ngtr': 'no mayor que',
        'nleq': 'no menor o igual',
        'ngeq': 'no mayor o igual',
        'nsim': 'no semejante a',
        'ncong': 'no congruente con',
        'nequiv': 'no idéntico a',
        'nparallel': 'no paralela a',
        'nsubseteq': 'no es subconjunto ni igual',
        'nsupset': 'no contiene',
        'nsupseteq': 'no contiene ni es igual',
        'nexists': 'no existe',
        'nrightarrow': 'no tiende a',
        'nimplies': 'no implica',
        'niff': 'no equivalente a',
        'mp': 'menos o más',
        'ast': 'operador asterisco',
        'circ': 'compuesta con',
        'bullet': 'viñeta',
        'otimes': 'producto tensorial',
        'odot': 'punto en círculo',
        'surd': 'signo de raíz',
        'partial_sym': 'parcial',
        'vdots': 'puntos verticales',
        'cdots': 'puntos centrados',
        'ddots': 'puntos diagonales',
        'simeq': 'asintóticamente igual',
        'doteq': 'tiende al límite',
        'models': 'modela',
        'vdash': 'demuestra',
        'supset': 'contiene',
        'supseteq': 'contiene o es igual',
        'subsetneq': 'subconjunto propio de',
        'ni': 'contiene el elemento',
        'varnothing': 'el conjunto vacío',
        'aleph': 'álef',
        'primes': 'números primos',
        'uparrow': 'flecha hacia arriba',
        'downarrow': 'flecha hacia abajo',
        'longrightarrow': 'flecha larga',
        'hookrightarrow': 'inyecta en',
        'nearrow': 'creciente',
        'searrow': 'decreciente',
        'measuredangle': 'ángulo medido',
        'square_shape': 'cuadrado',
        'diamond': 'rombo',
        'rightangle': 'ángulo recto',
        'propto_sci': 'proporcional a',
        'ell': 'longitud',
        'Re': 'parte real',
        'Im': 'parte imaginaria',
        'mho': 'espacio muestral',
        'binomial': 'distribución binomial',
        'normal': 'distribución normal',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get mergeMenu => 'Combinar con otro cuaderno';

  @override
  String get mergeButton => 'Combinar';

  @override
  String get mergeTitle => 'Combinar cuadernos';

  @override
  String get mergeAction => 'Combinar';

  @override
  String get mergeInto => 'En';

  @override
  String get mergeArrange => 'Organizar';

  @override
  String get mergeNewNotebook => 'Un cuaderno nuevo';

  @override
  String get mergeNameHint => 'Nombre del cuaderno nuevo';

  @override
  String get mergeAsGroups => 'Cada uno como grupo';

  @override
  String get mergeAsGroupsLine =>
      'Cada cuaderno pasa a ser un grupo con sus secciones.';

  @override
  String get mergeLoose => 'Como secciones sueltas';

  @override
  String get mergeLooseLine =>
      'Las secciones entran directamente, después de las que ya hay.';

  @override
  String get mergeIntoThis => 'Se combinan en este';

  @override
  String get mergeWhyImporting => 'Termina primero de importarlo desde OneNote';

  @override
  String get mergeWhyReadOnly =>
      'Creado con un Openote más reciente, así que aquí no se puede cambiar';

  @override
  String mergeCounts(int sections, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      sections,
      locale: localeName,
      other: '$sections secciones',
      one: '1 sección',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages páginas',
      one: '1 página',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String mergeCloud(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$names están en una carpeta en la nube. Sus secciones también saldrán de ellos en tus otros dispositivos.',
      one:
          '$names está en una carpeta en la nube. Sus secciones también saldrán de él en tus otros dispositivos.',
    );
    return '$_temp0';
  }

  @override
  String mergeToBin(int count, String names, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Después, $names van a la papelera, vacíos, durante $days días.',
      one: 'Después, $names va a la papelera, vacío, durante $days días.',
    );
    return '$_temp0';
  }

  @override
  String mergeWorkingTitle(String name) {
    return 'Combinando en $name';
  }

  @override
  String mergeWorkingLine(int done, int total) {
    return 'Sección $done de $total';
  }

  @override
  String get mergeWorkingNote =>
      'Cancelar se detiene después de esta sección. Lo que ya llegó se queda.';

  @override
  String mergeDoneLeft(String names) {
    return 'Se detuvo a mitad, así que lo que quedaba en $names se queda donde está.';
  }

  @override
  String mergeDoneProblem(String name) {
    return 'No se pudo mover $name, así que la combinación se detuvo ahí. Eso y todo lo que venía después se queda donde estaba.';
  }

  @override
  String get mergeCancelledNothing => 'Se detuvo antes de mover nada.';

  @override
  String get mergeFailedTitle => 'No se combinó nada';

  @override
  String mergeUnreadable(String notebook, String page) {
    return 'No se puede leer una imagen o un archivo en $notebook ▸ $page, así que no se movió nada.';
  }

  @override
  String mergeUnreadableHint(String notebook) {
    return 'Abre esa página para ver cuál es, o desmarca $notebook y combina los demás.';
  }

  @override
  String get mergeOpenPage => 'Abrir la página';

  @override
  String mergeNoRoom(String size) {
    return 'No hay suficiente espacio en este dispositivo, así que no se movió nada. Combinar necesita unos $size libres.';
  }

  @override
  String get mergeCannotMeasure =>
      'Openote no pudo comprobar cuánto espacio queda en este dispositivo, así que no se movió nada.';

  @override
  String mergeImportingRefusal(String notebook) {
    return '$notebook todavía se está trayendo desde OneNote, así que no se movió nada.';
  }

  @override
  String mergeReadOnlyRefusal(String notebook) {
    return '$notebook se creó con un Openote más reciente y aquí no se puede cambiar, así que no se movió nada.';
  }

  @override
  String get oneNoteImport => 'Importar';

  @override
  String get oneNoteSelectAll => 'Seleccionar todo';

  @override
  String get oneNoteClearAll => 'Quitar selección';

  @override
  String get oneNoteBringAs => 'Importar como';

  @override
  String get oneNoteSeparate => 'Cuadernos separados';

  @override
  String get oneNoteSeparateLine =>
      'Un cuaderno de Openote para cada uno, como en OneNote.';

  @override
  String get oneNoteAsOne => 'Un solo cuaderno';

  @override
  String get oneNoteAsOneLine =>
      'Cada uno pasa a ser un grupo en un cuaderno nuevo.';

  @override
  String oneNoteNotMerged(String name) {
    return '$name no terminó, así que no se combinó nada. Lo que llegó está por ahora en cuadernos separados.';
  }

  @override
  String oneNoteQueueStopped(String name) {
    return '$name no terminó, así que los siguientes no se empezaron.';
  }

  @override
  String get oneNoteMergeFailed =>
      'Los cuadernos llegaron, pero no se pudieron combinar. Por ahora son cuadernos separados.';

  @override
  String importQueueTitle(int index, int total, String name) {
    return 'Cuaderno $index de $total: $name';
  }

  @override
  String mergeToast(String target) {
    return 'Combinado en $target.';
  }

  @override
  String mergeAlreadyMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imágenes ya faltaban antes y siguen faltando.',
      one: 'Una imagen ya faltaba antes y sigue faltando.',
    );
    return '$_temp0';
  }

  @override
  String mergeWouldHide(String notebook) {
    return 'Una parte de $notebook está en un lugar que la barra lateral no puede mostrar, así que no se movió nada.';
  }

  @override
  String get mergeWouldHideAfter =>
      'Una parte habría quedado donde la barra lateral no puede mostrarla, así que la combinación se deshizo. No ha cambiado nada.';

  @override
  String mergeChangedCopy(String page, String notebook) {
    return 'Hay una copia anterior de «$page» en la papelera de $notebook, con cambios que esta combinación reemplazaría, así que no se movió nada.';
  }

  @override
  String mergeChangedCopyHint(String notebook) {
    return 'Abre la papelera de $notebook, restaura esa copia o elimínala y vuelve a combinar.';
  }

  @override
  String navMoveChangedCopy(String name, String notebook) {
    return 'Una copia anterior de «$name» en la papelera de $notebook tiene cambios, así que no se movió. Primero restaura esa copia o elimínala allí.';
  }

  @override
  String get nbmOneNote => 'OneNote';

  @override
  String get nbOneNoteFileType => 'Cuaderno o sección de OneNote';

  @override
  String get nbmRestoreBackup => 'Restaurar una copia de seguridad';

  @override
  String get backupPickNotebook => '¿Qué cuaderno?';

  @override
  String get backupNone =>
      'Todavía no hay copias de seguridad en este dispositivo.';

  @override
  String backupRestoreTitle(String name) {
    return 'Restaurar «$name»';
  }

  @override
  String get backupRestoreNote =>
      'Vuelve como un cuaderno nuevo. Nada más cambia.';

  @override
  String get oneNoteSignInNote =>
      'Las cuentas de centros educativos y del trabajo suelen necesitar antes el permiso de su equipo de informática.';

  @override
  String get twoVersionsStatus => 'Elegir una versión';

  @override
  String get twoVersionsTitle => 'Elige qué conservar';

  @override
  String get twoVersionsBody =>
      'Dos dispositivos cambiaron estos cuadros a la vez y los cambios no se pueden combinar. Elige qué conservar en cada uno.';

  @override
  String twoVersionsOnPage(String page) {
    return 'En «$page»';
  }

  @override
  String get twoVersionsKeepBoth => 'Conservar ambas';

  @override
  String get twoVersionsKeepBothLine =>
      'La otra versión se añade al lado como un segundo cuadro.';

  @override
  String get twoVersionsCurrent => 'Esta versión';

  @override
  String get twoVersionsOther => 'La otra versión';

  @override
  String get twoVersionsRemoved => 'Eliminado en esta versión.';

  @override
  String get twoVersionsDrawing => 'Dibujo';

  @override
  String get twoVersionsBox => 'Cuadro';

  @override
  String get twoVersionsKeep => 'Conservar';

  @override
  String get twoVersionsLater => 'Más tarde';

  @override
  String get keptDeletedBox =>
      'Se conservó un cuadro eliminado en otro dispositivo';

  @override
  String navBinItemKept(String kind) {
    return '$kind · conservado porque cambió después de eliminarse';
  }

  @override
  String get serverSettingsTip => 'Ajustes del servidor';

  @override
  String get serverOtherServer => 'Otro servidor';

  @override
  String get serverCodeFrom => '¿De qué servidor es el código?';

  @override
  String get serverProposalsHeading => 'Esperando a otro administrador';

  @override
  String serverProposalBy(String name) {
    return 'Lo pidió $name';
  }

  @override
  String get serverProposalAgree => 'Aceptar';

  @override
  String get serverProposalWithdraw => 'Retirar';

  @override
  String get serverProposalSent => 'Esperando a que otro administrador acepte.';

  @override
  String get serverHeading => 'Servidor';

  @override
  String get serverJoinTitle => 'Unirse con un código o enlace';

  @override
  String get serverAddress => 'Dirección del servidor';

  @override
  String get serverCode => 'Código para unirse';

  @override
  String get serverCodeBadLetters =>
      'Los códigos nunca usan I, L, O, 0 ni 1. Revisa el código.';

  @override
  String get serverCodeTooLong => 'Un código tiene 7 dígitos. Este tiene más.';

  @override
  String serverJoinNamed(String name) {
    return 'Unirse a «$name»';
  }

  @override
  String get serverYourName => 'Tu nombre';

  @override
  String get serverOwnNotebookHint =>
      '¿Es tu propio cuaderno? En un dispositivo que ya lo tenga, elige Añadir dispositivo.';

  @override
  String get serverMemberId => 'Número de miembro';

  @override
  String get serverEmail => 'Correo electrónico';

  @override
  String serverAskNote(String who, String org) {
    return 'Se pedirá a $who que te deje entrar. Las notas de aquí se guardan en el servidor de $org.';
  }

  @override
  String serverAskNoteAdmin(String org) {
    return 'Se pedirá a alguien de $org que te deje entrar. Las notas de aquí se guardan en su servidor.';
  }

  @override
  String serverKeptOn(String org) {
    return 'Las notas de aquí se guardan en el servidor de $org.';
  }

  @override
  String get serverAsk => 'Pedir unirse';

  @override
  String get serverJoinButton => 'Unirse';

  @override
  String serverWaitingFor(String who) {
    return 'Esperando a $who';
  }

  @override
  String get serverWaiting => 'Esperando respuesta';

  @override
  String serverAskedAt(String what, String time) {
    return 'Pediste unirte a «$what» a las $time.';
  }

  @override
  String get serverWaitingBody =>
      'Puedes cerrar esto y seguir trabajando. Openote te avisará cuando estés dentro y los cuadernos aparecerán en la barra lateral.';

  @override
  String get serverWithdraw => 'Retirar solicitud';

  @override
  String serverJoined(String name) {
    return 'Te uniste a «$name»';
  }

  @override
  String serverDeclined(String name) {
    return 'Tu solicitud para unirte a «$name» fue rechazada.';
  }

  @override
  String serverExpired(String name) {
    return 'Tu solicitud para unirte a «$name» caducó. Vuelve a pedirlo con el código.';
  }

  @override
  String get serverErrAddress =>
      'Esa no es una dirección de servidor. Revísala e inténtalo de nuevo.';

  @override
  String get serverErrCode =>
      'Un código tiene 7 dígitos. Revísalo e inténtalo de nuevo.';

  @override
  String get serverTryAgain => 'Reintentar';

  @override
  String get serverErrOffline =>
      'Openote no pudo conectar con el servidor. Revisa la dirección y tu conexión.';

  @override
  String get serverErrUnknownCode =>
      'Este servidor no conoce ese código. Compruébalo con quien te lo dio.';

  @override
  String get serverErrClosed =>
      'Ese código no se puede usar ahora. Pide uno nuevo.';

  @override
  String get serverErrMemberId =>
      'Ese número de miembro no parece correcto. Revísalo e inténtalo de nuevo.';

  @override
  String get serverErrTaken =>
      'Alguien ya se unió con ese número de miembro. Pregunta a quien lidera tu equipo.';

  @override
  String get serverErrAlready =>
      'Este dispositivo ya se unió. Sus cuadernos están en la barra lateral.';

  @override
  String get serverErrNoKeyStore =>
      'Este dispositivo no pudo guardar la clave de acceso de forma segura, así que no puede unirse.';

  @override
  String get serverErrUpdate =>
      'Actualiza Openote para unirte a este servidor.';

  @override
  String get serverErrWrongServer =>
      'Esta dirección pertenece ahora a otra organización, así que Openote no la usará.';

  @override
  String get serverErrBusy =>
      'El servidor está ocupado. Inténtalo de nuevo en un minuto.';

  @override
  String get serverErrGeneric =>
      'Algo salió mal en el servidor. Inténtalo de nuevo.';

  @override
  String serverOn(String org) {
    return 'En «$org»';
  }

  @override
  String get serverCanView => 'Puede ver';

  @override
  String get serverCanManage => 'Puede editar y compartir';

  @override
  String get shareAlsoManage =>
      'También puede compartir, cambiar el nombre y eliminar';

  @override
  String get serverCanEdit => 'Puede editar';

  @override
  String get serverConnecting => 'Conectando';

  @override
  String get serverNotConnected =>
      'Sin conexión. Los cambios se guardan aquí y se envían después.';

  @override
  String get serverUpdate => 'Actualiza Openote para seguir sincronizando';

  @override
  String serverNotSending(String why) {
    return 'No se envía. $why';
  }

  @override
  String get serverWhyTakenOver =>
      'Otra copia de Openote está usando el sitio de este dispositivo en el servidor.';

  @override
  String get serverWhyMovedHere =>
      'Este cuaderno se trasladó aquí desde una carpeta en la nube. Este dispositivo puede leerlo aquí, y sus cambios anteriores siguen en esa carpeta.';

  @override
  String get serverWhyOtherId =>
      'Este dispositivo ha cambiado desde que se unió.';

  @override
  String get serverWhyFull =>
      'Se alcanzó el límite de almacenamiento del servidor. Los cambios se guardan aquí.';

  @override
  String serverFileHeld(String page) {
    return 'Un archivo de «$page» es demasiado grande para el espacio del servidor. Se queda en este dispositivo y todo lo demás se sincroniza.';
  }

  @override
  String get serverWhyNoAccess =>
      'Ya no tienes acceso a este cuaderno. Lo que hay en este dispositivo se queda aquí.';

  @override
  String get serverWhyMoved =>
      'El servidor se ha trasladado. Vuelve a unirte con un código nuevo.';

  @override
  String get serverWhyNoKey =>
      'Falta la clave de acceso en este dispositivo. Vuelve a unirte con un código.';

  @override
  String get readOnlyViewOnly => 'Puedes ver este cuaderno, pero no cambiarlo.';

  @override
  String get readOnlyOther => 'Este cuaderno no se puede cambiar ahora.';

  @override
  String get serverMoveButton => 'Mover a mi servidor';

  @override
  String serverMoveTitle(String name) {
    return '¿Mover «$name» a tu servidor?';
  }

  @override
  String serverMoveBody(String org) {
    return 'Se sincronizará a través de «$org». También se queda en este dispositivo y no se borra nada.';
  }

  @override
  String serverMoveLeaves(String folder) {
    return 'En este dispositivo deja de sincronizarse a través de $folder. Cualquier otra persona que lo use allí, incluidos tus otros dispositivos, necesitará que vuelvas a compartir el acceso. La copia en $folder se queda como está.';
  }

  @override
  String get serverMoveConfirm => 'Mover';

  @override
  String serverMoved(String name) {
    return '«$name» se movió a tu servidor';
  }

  @override
  String get serverMoveFailed =>
      'El cuaderno no se movió y nada cambió en este dispositivo.';

  @override
  String get shareButton => 'Compartir';

  @override
  String shareTitle(String name) {
    return 'Compartir «$name»';
  }

  @override
  String get shareAskEach => 'Tú dejas entrar a cada persona';

  @override
  String get shareMakeCode => 'Crear código';

  @override
  String get shareNewCode => 'Código nuevo';

  @override
  String get shareLetInWithoutAsking => 'Dejar entrar sin preguntar';

  @override
  String get shareNewCodeTip =>
      'Crea un código nuevo. El anterior deja de funcionar';

  @override
  String shareCopyLinkText(String name, String link, String code) {
    return 'Únete a «$name» en Openote: $link O escribe el código $code.';
  }

  @override
  String get shareCopied => 'Se copiaron el código y la dirección del servidor';

  @override
  String get shareLinkCopied => 'Enlace copiado';

  @override
  String get shareWaiting => 'En espera';

  @override
  String shareAskedView(String time) {
    return 'Pidió ver · $time';
  }

  @override
  String shareAskedEdit(String time) {
    return 'Pidió editar · $time';
  }

  @override
  String get shareLetIn => 'Dejar entrar';

  @override
  String get shareDecline => 'Rechazar';

  @override
  String joinAskTitle(String name, String notebook) {
    return '$name pidió unirse a «$notebook»';
  }

  @override
  String joinAskLetInDone(String name) {
    return 'Has dejado entrar a $name';
  }

  @override
  String get joinAskFailed =>
      'No se pudo conectar con el servidor. Inténtalo de nuevo o responde en Compartir.';

  @override
  String get joinAskNotNow => 'Ahora no';

  @override
  String get sharePeople => 'Personas';

  @override
  String get shareOwner => 'Propietario';

  @override
  String get shareRemove => 'Quitar';

  @override
  String get shareAskFirstTitle =>
      '¿Preguntar antes de dejar entrar a alguien?';

  @override
  String shareAskFirstBody(String name) {
    return 'Cualquiera con el código entra sin preguntar, así que $name podría volver a unirse con él. Si preguntas antes, el código cambia y tú dejas entrar a cada persona.';
  }

  @override
  String get shareAskFirst => 'Preguntarme antes';

  @override
  String get shareStop => 'Dejar de compartir';

  @override
  String shareStopTitle(String name) {
    return '¿Dejar de compartir «$name»?';
  }

  @override
  String get shareStopBody =>
      'Todos menos tú lo pierden ahora y los dos códigos dejan de funcionar. Lo que hay en sus dispositivos se queda allí.';

  @override
  String serverShareAskNote(String who) {
    return 'Se le preguntará a $who si puedes entrar. El cuaderno se guarda en su servidor.';
  }

  @override
  String get serverShareKeptOn =>
      'El cuaderno se guarda en el servidor de su propietario.';

  @override
  String get serverSetupTitle => 'Configurar un servidor';

  @override
  String get serverSetupBody =>
      'Escribe la dirección de tu nuevo servidor y el código de configuración que te dio.';

  @override
  String get serverSetupCode => 'Código de configuración';

  @override
  String get serverSetupAbout => 'Sobre tu servidor';

  @override
  String get serverKindPersonal => 'Personal';

  @override
  String get serverKindPersonalHint =>
      'Tus propios cuadernos en todos tus dispositivos y las personas con quienes los compartes';

  @override
  String get serverKindOrganisation => 'Organización';

  @override
  String get serverKindOrganisationHint =>
      'Equipos y las personas que los forman. Una escuela, una empresa, un club';

  @override
  String get serverSetupAutoUpdate => 'Actualizar el servidor automáticamente';

  @override
  String get serverSetupName => 'Nombre del servidor';

  @override
  String get serverSetupNameHelp => 'Lo que ven las personas al unirse';

  @override
  String get serverRecoveryTitle => 'Tu código de recuperación';

  @override
  String get serverRecoveryBody =>
      'Si pierdes todos tus dispositivos, este código es la única forma de volver a entrar. Guárdalo en un lugar seguro, lejos de este dispositivo.';

  @override
  String get serverRecoverySaved => 'Lo he guardado';

  @override
  String get serverSetupFinish => 'Configurar';

  @override
  String serverSetupDone(String name) {
    return '«$name» está listo';
  }

  @override
  String get serverErrSetupCode =>
      'Ese código de configuración no es correcto. Revísalo e inténtalo de nuevo.';

  @override
  String get serverErrAlreadySetUp =>
      'Este servidor ya está configurado. Únete a él con un código.';

  @override
  String get settingsServers => 'Servidores';

  @override
  String get settingsServersHint =>
      'Los servidores a los que se ha unido este dispositivo';

  @override
  String serversJoinedAs(String name) {
    return 'Te uniste como $name';
  }

  @override
  String get serversAddDevice => 'Añadir dispositivo';

  @override
  String get serversForget => 'Olvidar';

  @override
  String serversForgetTitle(String name) {
    return '¿Olvidar «$name» en este dispositivo?';
  }

  @override
  String get serversForgetBody =>
      'Este dispositivo cierra la sesión. Sus cuadernos se quedan en este dispositivo como cuadernos normales, y no se borra nada. Para volver a sincronizarlos, únete con un código nuevo.';

  @override
  String serversForgotten(String name) {
    return 'Se olvidó «$name». Sus cuadernos siguen aquí.';
  }

  @override
  String get serversForgetOld => 'Olvidar el servidor anterior';

  @override
  String get addDeviceBody =>
      'En el dispositivo nuevo, elige Añadir cuaderno y luego Unirse con un código o enlace, y escribe esto. Pasa a ser tú, con todo lo que puedes hacer ahora, incluido ser administrador. Los cuadernos que creaste vienen con él.';

  @override
  String get addDeviceExpiry => 'Funciona una vez, durante 15 minutos.';

  @override
  String addDeviceReplaces(String device) {
    return 'Has llegado a tu límite de dispositivos, así que se cerrará la sesión de «$device» cuando se una el nuevo.';
  }

  @override
  String serverConnectedTo(String org) {
    return 'Conectado a «$org»';
  }

  @override
  String serverSyncsWhenOpen(String org) {
    return 'Se sincroniza con «$org» cuando está abierto';
  }

  @override
  String get serverReadyOrg =>
      'Este dispositivo se ha unido como primer administrador.';

  @override
  String get serverReadyOpen => 'Abrir cuadernos';

  @override
  String get serverWhereBody =>
      'Un servidor mantiene tus cuadernos al día en todos tus dispositivos mientras escribes y te permite compartirlos con otras personas. Lo configuras una sola vez.';

  @override
  String get serverWhereCloudflareHint => 'Necesitas una cuenta de Cloudflare';

  @override
  String get serverWhereOwn => 'Un servidor que ya tengo';

  @override
  String get serverWhereOwnHint =>
      'Tienes su dirección y su código de configuración';

  @override
  String get serverWhereNote =>
      'Quien gestiona el servidor puede leer lo que guarda, como en cualquier unidad compartida.';

  @override
  String get cfConnectTitle => 'Conecta tu cuenta de Cloudflare';

  @override
  String get cfKey => 'Token de API';

  @override
  String cfKeyWorks(String name) {
    return 'Funciona con la cuenta «$name»';
  }

  @override
  String get cfAccount => 'Cuenta';

  @override
  String get cfFree =>
      'A este servidor se aplican el plan y los límites de Cloudflare. En el plan gratuito, superar un límite diario lo pausa hasta el día siguiente.';

  @override
  String get cfWorkingTitle => 'Configurando tu servidor';

  @override
  String get cfStepName => 'Comprobado que el nombre está libre';

  @override
  String cfStepUpload(String version) {
    return 'Openote Server $version subido';
  }

  @override
  String get cfStepAddress => 'Dirección web activada';

  @override
  String get cfStepReady => 'El servidor responde';

  @override
  String get cfWorkingNote => 'Alrededor de un minuto.';

  @override
  String get cfTryAgain => 'Reintentar';

  @override
  String get cfErrNoAccount =>
      'Este inicio de sesión de Cloudflare no llega a ninguna cuenta. Cierra la sesión e inicia con otra.';

  @override
  String get cfErrNotReady =>
      'El servidor no respondió a tiempo. Vuelve a intentarlo en un minuto.';

  @override
  String get cfErrOffline =>
      'Openote no pudo conectar con Cloudflare. Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get cfErrRefused =>
      'Cloudflare rechazó ese paso. Vuelve a intentarlo o revisa la cuenta en Cloudflare.';

  @override
  String get teamMaterial => 'Material del equipo';

  @override
  String get teamMyWork => 'Mi trabajo';

  @override
  String get teamShared => 'Compartido';

  @override
  String get teamMembers => 'Miembros';

  @override
  String get teamGroups => 'Grupos';

  @override
  String get teamFind => 'Buscar';

  @override
  String teamWaitingFor(String name) {
    return 'Esperando a $name';
  }

  @override
  String get teamWaiting => 'Esperando para unirse';

  @override
  String get teamEnded => 'Terminada. Aún puedes leerla.';

  @override
  String get teamViewOnly => 'Puedes verlo. Solo quien lidera puede cambiarlo.';

  @override
  String get teamMenu => 'Menú del equipo';

  @override
  String get teamFoldAll => 'Contraer todo';

  @override
  String get teamPrevMember => 'Miembro anterior, misma página';

  @override
  String get teamNextMember => 'Siguiente miembro, misma página';

  @override
  String teamMemberOf(int n, int total) {
    return '$n de $total';
  }

  @override
  String get serversEmptyTitle => 'Aún no hay servidores';

  @override
  String get serversEmptyBody =>
      'Un servidor mantiene tus cuadernos sincronizados en todos tus dispositivos y te permite compartirlos. Configura uno propio o únete a uno con un código.';

  @override
  String get serversConnected => 'Conectado';

  @override
  String get serversWhenOpen =>
      'Se sincroniza cuando uno de sus cuadernos está abierto';

  @override
  String get serverReadyJoined => 'Este dispositivo ya se ha unido.';

  @override
  String get serverReadyMoveTitle => 'Añadir un cuaderno';

  @override
  String get serverReadyMoveBody =>
      'Abre los detalles de un cuaderno y elige Mover a mi servidor.';

  @override
  String get serverReadyDeviceTitle => 'Añadir otro dispositivo';

  @override
  String get serverReadyDeviceBody =>
      'El otro dispositivo recibe un código que funciona una vez. No hace falta aprobación.';

  @override
  String get serverUpdatesButton => 'Actualizaciones';

  @override
  String get serverUpdatesTitle => 'Actualizaciones del servidor';

  @override
  String serverUpdatesVersion(String version) {
    return 'Este servidor tiene la versión $version.';
  }

  @override
  String get serverUpdatesUpToDate => 'Está actualizado.';

  @override
  String serverUpdatesReady(String version) {
    return 'La versión $version está lista para instalarse.';
  }

  @override
  String serverUpdatesReleased(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'hace $days días',
      one: 'ayer',
      zero: 'hoy',
    );
    return 'Publicada el $date ($_temp0)';
  }

  @override
  String get serverBackupsHeading => 'Copias de seguridad';

  @override
  String get serverBackupsTitle => 'Copias de seguridad del servidor';

  @override
  String serverBackupNightly(String time) {
    return 'Cada noche a las $time';
  }

  @override
  String serverBackupKept(int keep) {
    String _temp0 = intl.Intl.pluralLogic(
      keep,
      locale: localeName,
      other: 'Conserva las últimas $keep noches',
      one: 'Conserva la última noche',
    );
    return '$_temp0';
  }

  @override
  String serverBackupWorked(String when, String size) {
    return 'Última copia correcta: $when, $size';
  }

  @override
  String serverBackupFailed(String when) {
    return 'La última copia no terminó ($when)';
  }

  @override
  String get serverBackupNone => 'Aún no se ha hecho ninguna copia';

  @override
  String get serverBackupNow => 'Copiar ahora';

  @override
  String get serverBackupKeyTitle => 'Guarda tu clave de copias';

  @override
  String get serverBackupKeyBody =>
      'Las copias se bloquean con esta clave, así que una carpeta de copias copiada no se puede leer sola. La necesitarás para restaurar. Openote no puede mostrarla otra vez.';

  @override
  String get serverBackupKeyWarn =>
      'Guárdala en otro lugar que no sea este servidor. Sin ella, las copias no se pueden restaurar.';

  @override
  String get serverBackupKeySaved => 'He guardado la clave';

  @override
  String get serverBackupKeyRow => 'Clave de copias';

  @override
  String serverBackupKeySet(String date) {
    return 'Creada el $date. Necesaria para restaurar';
  }

  @override
  String get serverBackupKeyNone => 'Las copias aún no están bloqueadas';

  @override
  String get serverBackupKeyMake => 'Crear una clave';

  @override
  String get serverBackupKeyNew => 'Crear una clave nueva';

  @override
  String get serverArchiveHeading => 'Copia completa';

  @override
  String get serverArchiveBody =>
      'Un archivo bloqueado con todo lo de este servidor, para configurar uno nuevo. Guarda uno de vez en cuando, antes de necesitarlo.';

  @override
  String get serverArchiveSave => 'Guardar una copia completa';

  @override
  String get serverArchiveSaving =>
      'Guardando la copia completa. Mantén esta ventana abierta.';

  @override
  String get serverArchiveSaved => 'Copia completa guardada';

  @override
  String get serverArchiveKeyTitle => 'Guarda la clave de la copia completa';

  @override
  String get serverArchiveKeyBody =>
      'La copia completa está bloqueada con esta clave. Quien tenga el archivo y esta clave puede leerlo todo, y sin la clave nadie puede. Openote no puede mostrarla otra vez.';

  @override
  String get serverArchiveKeyWarn =>
      'Guárdala aparte del archivo. Sin ella, la copia completa no se puede abrir.';

  @override
  String get serverRestoreRow => '¿Tienes una copia completa de otro servidor?';

  @override
  String get serverRestoreRowBody =>
      'Trae a todos y todo a este servidor en lugar de empezar vacío.';

  @override
  String get serverRestoreButton => 'Restaurar';

  @override
  String get serverRestoreTitle => 'Restaurar desde una copia completa';

  @override
  String get serverRestoreBody =>
      'Este servidor es nuevo y está vacío, así que no se reemplaza nada. Elige el archivo de la copia completa y escribe la clave que se mostró al guardarla.';

  @override
  String get serverRestoreCheckPeople =>
      'Las personas y los dispositivos que quitaste después de guardar este archivo pueden tener acceso otra vez. Revisa Personas.';

  @override
  String get serverRestoreChoose => 'Elegir copia';

  @override
  String get serverRestoreKey => 'Clave de la copia completa';

  @override
  String get serverRestoreWorking =>
      'Restaurando. Mantén esta ventana abierta.';

  @override
  String serverRestoreDone(String name) {
    return '$name ha vuelto. Todos inician sesión de nuevo en los dispositivos que ya usan. Si este servidor tiene otra dirección, primero entra un administrador con su código de recuperación y luego todos se unen otra vez con un código nuevo.';
  }

  @override
  String get serverArchiveErrKey => 'Esa clave no abre esta copia.';

  @override
  String get serverArchiveErrDamaged =>
      'Esta copia está dañada o es de un Openote más nuevo. Actualiza este servidor e inténtalo de nuevo.';

  @override
  String get serverArchiveErrShort =>
      'Esta copia termina demasiado pronto. Elige el archivo completo.';

  @override
  String get serverBackupRestoreTitle => 'Restaurar una copia de seguridad';

  @override
  String get serverBackupRestoreBody =>
      'Esto reemplaza todo en este servidor con la copia que elijas: personas, cuadernos y archivos. Lo que haya cambiado desde entonces desaparece del servidor, y los dispositivos envían de nuevo sus propias copias. Lo que hay ahora se conserva aparte en el disco del servidor, no se borra.';

  @override
  String get serverBackupRestoreKey => 'Clave de copias';

  @override
  String serverBackupRestoreType(String name) {
    return 'Escribe $name para confirmar';
  }

  @override
  String get serverBackupRestoreStarted =>
      'Restaurando. El servidor se reinicia en un momento; inicia sesión de nuevo si se pide.';

  @override
  String get serverBackupRestoreManual =>
      'La copia está lista. Reinicia el servidor para terminar de restaurar.';

  @override
  String get serverBackupRestoreErrName =>
      'Esa copia no se puede usar. Elige otra.';

  @override
  String get serverBackupRestoreErrKey => 'Esa clave no abre esta copia.';

  @override
  String get serverBackupRunning => 'Haciendo una copia…';

  @override
  String get serverBackupOpening =>
      'Abriendo una copia para restaurarla. El servidor se reinicia cuando esté lista…';

  @override
  String get serverBackupRestoreFailed =>
      'La última restauración no funcionó. No cambió nada en el servidor.';

  @override
  String get serverBackupBad => 'dañada';

  @override
  String get serverBackupLocked => 'bloqueada';

  @override
  String get serverBackupCheckedTip =>
      'Abierta y comprobada tras hacerla. Tu clave de copias no se prueba aquí.';

  @override
  String get serverBackupChecked => 'Abierta y comprobada';

  @override
  String get serverBackupCheckFailed =>
      'Abierta tras hacerla, y se encontró un problema. Haz otra copia ahora.';

  @override
  String get serversChangeAddress => 'Cambiar dirección';

  @override
  String get serverAddressBody =>
      'Úsalo cuando el servidor se haya mudado. Openote comprueba que la nueva dirección contiene esta misma organización antes de enviar nada allí. Lo que aún no se ha enviado se queda en este dispositivo y se envía cuando haya conexión.';

  @override
  String get serverAddressField => 'Dirección nueva';

  @override
  String get serverAddressRun => 'Cambiar';

  @override
  String get serverAddressDone => 'Ahora se usa la dirección nueva';

  @override
  String get serverErrNoServerKey =>
      'Este dispositivo aún no conoce la clave de este servidor, así que no puede saber si la dirección nueva es el mismo servidor. Únete de nuevo con un código nuevo.';

  @override
  String get serverErrUnknownDevice =>
      'El servidor en esa dirección no conoce este dispositivo. Únete de nuevo con un código nuevo.';

  @override
  String get serverRollbackHeading => 'Volver atrás en el tiempo';

  @override
  String serverRollbackBody(int days) {
    return 'Cloudflare guarda el historial de este servidor durante $days días. Puedes dejar todo como estaba en un momento anterior.';
  }

  @override
  String serverRollbackLast(String when, String who) {
    return 'Última vez devuelto a $when, por $who.';
  }

  @override
  String serverRollbackKept(String until) {
    return 'Cómo estaba antes se conserva hasta el $until. Solo el código de configuración de la cuenta de alojamiento y el código de recuperación pueden recuperarlo; nadie que haya iniciado sesión aquí.';
  }

  @override
  String get serverRollbackButton => 'Volver atrás';

  @override
  String get serverRollbackTitle => 'Volver a un momento anterior';

  @override
  String get serverRollbackWarn =>
      'Todo en este servidor, personas, dispositivos, cuadernos y ajustes, vuelve a como estaba en el momento que elijas. Lo escrito desde entonces se quita del servidor, y los dispositivos envían de nuevo sus propias copias. Cómo está ahora se guarda aparte durante 30 días, fuera del alcance de quien haya iniciado sesión.';

  @override
  String get serverRollbackDay => 'Día';

  @override
  String serverRollbackAt(String when) {
    return 'Volver a $when';
  }

  @override
  String get serverRollbackTime => 'Hora';

  @override
  String get serverRollbackStarted =>
      'Volviendo atrás. El servidor se recupera en un momento; inicia sesión de nuevo si se pide.';

  @override
  String get serverRollbackErr => 'Ese momento no se puede usar. Elige otro.';

  @override
  String get serverArchiveAutoBody =>
      'O guarda una copia en una carpeta de este dispositivo, más o menos una al día mientras Openote esté abierto.';

  @override
  String get serverArchiveAutoTip =>
      'Si Google Drive, OneDrive o SharePoint sincroniza la carpeta, las copias quedan también fuera de este dispositivo';

  @override
  String serverArchiveAutoOn(String folder) {
    return 'Se guarda una copia más o menos una vez al día en $folder.';
  }

  @override
  String serverArchiveAutoLast(String when) {
    return 'Última copia $when.';
  }

  @override
  String get serverArchiveAutoNone => 'Aún no se ha guardado ninguna copia.';

  @override
  String get serverArchiveAutoProblem =>
      'El último intento no funcionó. Comprueba que la carpeta sigue ahí y que se puede llegar al servidor.';

  @override
  String get serverArchiveAutoStart => 'Guardar copias en una carpeta';

  @override
  String get serverArchiveAutoStop => 'Detener';

  @override
  String get serverArchiveAutoKeyBody =>
      'Cada copia guardada en la carpeta está bloqueada con esta clave. Guárdala en un lugar seguro que no sea este dispositivo: sin ella no se puede abrir ninguna copia. Este dispositivo también la conserva, solo para poder hacer cada copia nueva.';

  @override
  String get serverOffsiteBody =>
      'O haz que el servidor envíe cada día una copia a otro lugar.';

  @override
  String get serverOffsiteHow =>
      'Cada copia está bloqueada. Para restaurarla, elige todas sus páginas numeradas al configurar un servidor nuevo.';

  @override
  String get serverOffsiteS3Hint => 'Amazon S3, Cloudflare R2, Backblaze B2';

  @override
  String get serverOffsiteDavHint => 'Nextcloud y otros';

  @override
  String get serverOffsiteButton => 'Copiar a otro lugar';

  @override
  String get serverOffsiteKindS3 => 'Compatible con S3';

  @override
  String get serverOffsiteKindDav => 'WebDAV';

  @override
  String get serverOffsiteAddress => 'Dirección';

  @override
  String get serverOffsiteBucket => 'Bucket';

  @override
  String get serverOffsiteRegion => 'Región (opcional)';

  @override
  String get serverOffsiteFolder => 'Carpeta (opcional)';

  @override
  String get serverOffsiteUser => 'Clave de acceso o nombre de usuario';

  @override
  String get serverOffsiteSecret => 'Clave secreta o contraseña';

  @override
  String get serverOffsiteSave => 'Guardar y probar';

  @override
  String serverOffsiteWhere(String where) {
    return 'Copiando a $where.';
  }

  @override
  String serverOffsiteFailed(String when) {
    return 'La copia del $when no funcionó. Se intenta de nuevo más tarde.';
  }

  @override
  String get serverOffsiteRunning => 'Copiando ahora.';

  @override
  String get serverOffsiteNone => 'Aún no se ha copiado nada.';

  @override
  String get serverOffsiteNow => 'Copiar ahora';

  @override
  String get serverOffsiteKeyBody =>
      'Cada copia que guarda el servidor está bloqueada con esta clave. Guárdala en un lugar seguro que no sea este servidor: sin ella no se puede abrir ninguna copia. El servidor también la conserva, solo para bloquear cada copia.';

  @override
  String get serverOffsiteErrUrl =>
      'Esa dirección no se puede usar. Debe empezar por https y no estar en una red privada.';

  @override
  String get serverOffsiteErrReach =>
      'No ha funcionado. Revisa la dirección y el inicio de sesión.';

  @override
  String get serverOffsiteErrField => 'Revisa los datos e inténtalo de nuevo.';

  @override
  String serverUpdatesInstalling(String version) {
    return 'Instalando la versión $version. Los cuadernos se vuelven a conectar solos cuando termina.';
  }

  @override
  String serverUpdatesFailed(String version) {
    return 'La última actualización no se instaló, así que el servidor sigue en la versión $version. Puedes volver a intentarlo.';
  }

  @override
  String get serverUpdatesSetUpAgain =>
      'Este servidor se configuró antes de que los servidores pudieran actualizarse solos. Usa Configurar un servidor una vez más con la misma cuenta de Cloudflare. Sus cuadernos y personas se mantienen.';

  @override
  String get serverUpdatesCannot =>
      'Este servidor no puede actualizarse solo donde se ejecuta. Actualízalo allí.';

  @override
  String serverUpdatesInstallTitle(String version) {
    return '¿Actualizar el servidor a $version?';
  }

  @override
  String get serverUpdatesInstallBody =>
      'El servidor hace una copia de seguridad y luego se reinicia con la nueva versión. Los cuadernos de todos se pausan y luego se vuelven a conectar. Si la nueva versión no arranca, el servidor vuelve solo a esta.';

  @override
  String get serverUpdatesAutoOffTitle =>
      '¿Dejar de actualizar automáticamente?';

  @override
  String get serverUpdatesAutoOffBody =>
      'Instalarás cada actualización tú mismo desde aquí, también las correcciones de seguridad.';

  @override
  String get serverUpdatesAutoOff => 'Desactivar';

  @override
  String get serverPage => 'Página del servidor';

  @override
  String get serverPageTip =>
      'Abrir la página web del servidor en el navegador';

  @override
  String get serverOpenTip => 'Ver sus cuadernos y ajustes';

  @override
  String get serverNotebooksToJoin => 'Cuadernos a los que puedes unirte';

  @override
  String get serverNoNotebooks => 'Ninguno todavía.';

  @override
  String get serverRailAdmins => 'Para administradores';

  @override
  String get serverPageAccount => 'Cuenta';

  @override
  String get serverSearchNotebooks => 'Buscar cuadernos';

  @override
  String get serverSearchNone => 'Ningún cuaderno coincide.';

  @override
  String get serverAddMenu => 'Añadir';

  @override
  String get serverAdvancedLead =>
      'Ajustes que la mayoría de los servidores nunca cambia.';

  @override
  String get serverDevicesMaxTitle => 'Dispositivos por persona';

  @override
  String get serverNewTeam => 'Equipo nuevo';

  @override
  String get serverTeamNameHint => 'Nombre del equipo';

  @override
  String serverTeamMade(String name) {
    return 'Se creó «$name»';
  }

  @override
  String get serverTeamJoinCodeHint => 'Las personas lo usan para pedir unirse';

  @override
  String get serverNewCollection => 'Colección nueva';

  @override
  String get serverCollectionNameHint => 'Nombre de la colección';

  @override
  String get serverMoveTo => 'Mover a';

  @override
  String get serverNoCollection => 'Sin colección';

  @override
  String get serverCollectionDelete => 'Eliminar colección';

  @override
  String get shareFoundBy => 'Lo encuentran';

  @override
  String get shareFoundByAll => 'Todos';

  @override
  String get serverOnThisDevice => 'En este dispositivo';

  @override
  String get serverAddToDevice => 'Añadir a este dispositivo';

  @override
  String get serverJoinNow => 'Unirse';

  @override
  String get serverOthersMayAdd =>
      'Permitir que otros añadan sus propios cuadernos';

  @override
  String get serverOthersMayAddHint =>
      'Las personas con las que compartes un cuaderno también pueden guardar aquí sus propios cuadernos.';

  @override
  String serverAddedToDevice(String title) {
    return '«$title» ya está en este dispositivo';
  }

  @override
  String get shareFindHeading => 'Quién puede encontrarlo';

  @override
  String get sharePrivate => 'Privado';

  @override
  String get sharePrivateHint => 'Solo pueden unirse quienes tengan un código';

  @override
  String get shareDiscoverable => 'Visible';

  @override
  String get shareDiscoverableHint =>
      'Todos en este servidor pueden verlo y unirse';

  @override
  String get serverSetupUpdatedTitle => 'Tu servidor está actualizado';

  @override
  String serverSetupUpdatedBody(String version) {
    return 'Ahora tiene la versión $version. Sus cuadernos, personas e inicios de sesión siguen igual.';
  }

  @override
  String get serverSetupUpdatedJoin =>
      'Para usarlo en este dispositivo, únete con un código.';

  @override
  String nbdRemoveServerBody(String server) {
    return 'Sigue en «$server» y en tus otros dispositivos. Vuelve a añadirlo aquí desde Servidores.';
  }

  @override
  String nbdRefuseUnsentServer(String server) {
    return 'Tus últimos cambios aún no están en «$server», así que el cuaderno no se quitó. Vuelve a intentarlo cuando tengas conexión.';
  }

  @override
  String get serverRoleAdmin => 'Administrador';

  @override
  String get serverRoleLead => 'Responsable';

  @override
  String get serverRoleMember => 'Miembro';

  @override
  String get serverRoleOwner => 'Propietario';

  @override
  String get serverRoleGuest => 'Compartido contigo';

  @override
  String get serverYourDevices => 'Tus dispositivos';

  @override
  String get serverThisDevice => 'Este dispositivo';

  @override
  String serverLastSeen(String date) {
    return 'Usado por última vez el $date';
  }

  @override
  String get serverSignOut => 'Cerrar sesión';

  @override
  String get serverSignOutBody =>
      'Deja de sincronizar con este servidor hasta que vuelva a unirse con un código. No se elimina nada del servidor.';

  @override
  String serverDevicesUsed(int used, int max) {
    return '$used de $max dispositivos en uso';
  }

  @override
  String serverDevicesEach(int count) {
    return '$count por persona';
  }

  @override
  String get serverDevicesMaxTip =>
      'Cuántos dispositivos puede usar cada persona. Bajarlo no cierra la sesión de nadie.';

  @override
  String get serverAskedStaff => 'Pidió unirse como personal';

  @override
  String get serverAskedTeam => 'Pidió unirse a un equipo';

  @override
  String get serverStaffCode => 'Código para el personal';

  @override
  String get serverStaffCodeHint =>
      'Quien se una con este código espera a que lo dejes entrar';

  @override
  String get serverStaffNoCode => 'Aún no hay código';

  @override
  String serverStaffCopyText(String address, String code) {
    return 'Únete a mi servidor de Openote como personal: abre Openote, elige Añadir cuaderno, luego Unirse con un código o enlace, y escribe $address y $code.';
  }

  @override
  String serverMakeAdminTitle(String name) {
    return '¿Hacer administrador a $name?';
  }

  @override
  String get serverMakeAdminBody =>
      'Los administradores pueden dejar entrar a personas, cambiar sus roles y cambiar y actualizar todo el servidor.';

  @override
  String serverUnmakeAdminTitle(String name) {
    return '¿Quitar a $name como administrador?';
  }

  @override
  String get serverUnmakeAdminBody =>
      'Ya no podrá dejar entrar a personas ni cambiar el servidor. Sus cuadernos siguen siendo suyos.';

  @override
  String get serverChangeRole => 'Cambiar';

  @override
  String get serverSuspend => 'Suspender';

  @override
  String get serverResume => 'Reactivar';

  @override
  String get serverSuspended => 'Suspendido';

  @override
  String serverSuspendTitle(String name) {
    return '¿Suspender a $name?';
  }

  @override
  String get serverSuspendBody =>
      'No podrá iniciar sesión ni sincronizar hasta que la reactives. No se elimina nada suyo.';

  @override
  String get serverYouOwn => 'Es tuyo';

  @override
  String get serverYouManage => 'Lo gestionas tú';

  @override
  String get shareFindersCan => 'Quien lo encuentre';

  @override
  String get shareOpenAll => 'Quien tenga un código, o lo encuentre, entra';

  @override
  String get shareOpenTip =>
      'Activarlo o desactivarlo también cambia los códigos';

  @override
  String get serverSetUpAgain => 'Configurar de nuevo';

  @override
  String get serverSetUpAgainTip =>
      'Instala el servidor de esta app con la misma cuenta de Cloudflare. Los cuadernos y las personas se quedan.';

  @override
  String get cfErrNewer =>
      'Este servidor ya tiene una versión más nueva que la de esta app, así que no se cambió nada. Actualiza Openote y vuelve a intentarlo.';

  @override
  String get serverSignInGoogle => 'Iniciar sesión con Google';

  @override
  String get serverSignInMicrosoft => 'Iniciar sesión con Microsoft';

  @override
  String get serverSignInTitle => 'Iniciando sesión';

  @override
  String get serverSignInBody =>
      'Termina de iniciar sesión en tu navegador. Después vuelve a Openote.';

  @override
  String get serverSignInAgain => 'Abrir el navegador de nuevo';

  @override
  String get serverSignInOffered =>
      'Este servidor también te deja iniciar sesión con una cuenta.';

  @override
  String get serverErrSignInRequired =>
      'Este servidor pide iniciar sesión primero con Google o Microsoft.';

  @override
  String get serverSignInWrongDomain => 'Este servidor no acepta esa cuenta.';

  @override
  String get serverSignInNoAccount =>
      'Este servidor no conoce esa cuenta. Pide a un administrador que te deje entrar.';

  @override
  String get serverSignInNotVerified =>
      'La dirección de correo de esa cuenta no está verificada.';

  @override
  String get serverSignInTaken =>
      'Esa cuenta ya está vinculada a otra persona aquí.';

  @override
  String get serverSignInCancelled => 'Se canceló el inicio de sesión.';

  @override
  String get serverSignInExpired =>
      'El inicio de sesión tardó demasiado. Inténtalo de nuevo.';

  @override
  String get serverSignInProviderError =>
      'Google o Microsoft no respondió bien. Inténtalo de nuevo.';

  @override
  String get serverSignInButton => 'Inicio de sesión con cuenta';

  @override
  String get serverSignInButtonTip =>
      'Iniciar sesión en dispositivos nuevos con Google o Microsoft';

  @override
  String get serverSignInSettingsTitle =>
      'Iniciar sesión con Google o Microsoft';

  @override
  String get serverSignInSettingsBody =>
      'En un dispositivo nuevo, las personas inician sesión con su cuenta en lugar de escribir un código. Cada dispositivo sigue teniendo su propia clave.';

  @override
  String get serverSignInNotSetUp =>
      'No está configurado. Un administrador puede activarlo.';

  @override
  String get serverSignInMine => 'Tu cuenta';

  @override
  String serverSignInLinked(String email) {
    return 'Vinculada: $email';
  }

  @override
  String get serverSignInNotLinked =>
      'Aún sin vincular. Vincúlala para iniciar sesión con ella en otros dispositivos.';

  @override
  String get serverSignInLink => 'Vincular mi cuenta';

  @override
  String get serverSignInUnlink => 'Desvincular';

  @override
  String get serverSignInTenant => 'Directorio de Microsoft';

  @override
  String get serverSignInTenantHelp =>
      'El ID de directorio o el dominio de tu organización';

  @override
  String get serverSignInClientId => 'ID de cliente';

  @override
  String get serverSignInSecret => 'Secreto de cliente';

  @override
  String get serverSignInSecretSaved =>
      'Guardado. Déjalo vacío para conservarlo.';

  @override
  String get serverSignInDomains =>
      'Dominios de correo que pueden iniciar sesión';

  @override
  String get serverSignInDomainsHelp =>
      'Sepáralos con comas, por ejemplo example.org. Quien tenga uno puede iniciar sesión y recibe una cuenta.';

  @override
  String get serverSignInRequire =>
      'Las personas nuevas deben iniciar sesión así';

  @override
  String get serverSignInRequireHint =>
      'Un código por sí solo ya no deja entrar a una persona nueva.';

  @override
  String get serverSignInRedirect =>
      'Registra esta dirección en Google o Microsoft';

  @override
  String get serverSignInSave => 'Guardar';

  @override
  String get serverSignInTurnOff => 'Desactivar';

  @override
  String get serverSignInTurnOffBody =>
      'Las personas ya no podrán iniciar sesión en dispositivos nuevos con Google o Microsoft. Las cuentas ya vinculadas siguen vinculadas.';

  @override
  String get serverSignInCustomOffBody =>
      'Todos siguen con la sesión iniciada en los dispositivos que usan ahora. En un dispositivo nuevo necesitan un código de un administrador.';

  @override
  String get hintCapitalsText =>
      'Openote pone mayúscula al empezar las frases.';

  @override
  String get hintTurnOff => 'Desactivar';

  @override
  String get serverShareSpace => 'Espacio por persona';

  @override
  String get serverShareSpaceTip =>
      'Cuánto espacio puede usar cada persona con la que compartes. Bajarlo no borra nada.';

  @override
  String serverSpaceEach(int gb) {
    return '$gb GB';
  }

  @override
  String get serverErrNeedsApproval =>
      'Esto espera a que un administrador ya establecido lo acepte. Ya se le ha preguntado.';

  @override
  String get serverApprovalsHeading => 'Cambios importantes en espera';

  @override
  String get serverApprovalNotebookDelete => 'Eliminar un cuaderno';

  @override
  String get serverApprovalSpaceArchive => 'Archivar un equipo';

  @override
  String get serverApprovalBackupRestore => 'Restaurar una copia de seguridad';

  @override
  String get serverApprovalBackupKey => 'Cambiar la clave de las copias';

  @override
  String get serverApprovalServerExport =>
      'Guardar una copia de todo el servidor';

  @override
  String get serverApprovalServerUpdate => 'Actualizar el servidor';

  @override
  String get serverApprovalUpdatesSettings =>
      'Cambiar las actualizaciones automáticas';

  @override
  String get serverApprovalSigninConfig =>
      'Cambiar quién puede iniciar sesión con Google o Microsoft';

  @override
  String get serverApprovalSigninOff =>
      'Desactivar el inicio de sesión con Google o Microsoft';

  @override
  String get serverApprovalLimits => 'Bajar un límite';

  @override
  String get serverApprovalOther => 'Un cambio importante';

  @override
  String get serverApprovalAgreeTrust => 'Aceptar y confiar';

  @override
  String serverApprovalAgreeTrustTip(String name) {
    return 'Aceptar y dejar de preguntar por $name desde ahora';
  }

  @override
  String serverNewAdminUntil(String date) {
    return 'Administrador nuevo hasta el $date. Los cambios importantes esperan a otro administrador.';
  }

  @override
  String get serverTrust => 'Confiar';

  @override
  String get serverTrustTip => 'Deja de preguntar por este administrador';

  @override
  String get serverActivityButton => 'Actividad';

  @override
  String get serverActivityTitle => 'Actividad';

  @override
  String serverActivityIntact(String n) {
    return 'El registro está completo. Revisado hasta la entrada $n.';
  }

  @override
  String get serverActivityCut =>
      'El registro es más corto o distinto de cuando este dispositivo lo vio por última vez. Avisa a los demás administradores.';

  @override
  String get serverActivityChanged =>
      'Se cambió una entrada del registro. Avisa a los demás administradores.';

  @override
  String get serverActivitySignature =>
      'El registro no está firmado con la clave propia de este servidor. Avisa a los demás administradores.';

  @override
  String get serverActivitySave => 'Guardar una copia del registro';

  @override
  String get serverActivitySaved => 'Guardado.';

  @override
  String get serverActivityEmpty => 'Todavía nada.';

  @override
  String get serverActivityChecking => 'Revisando el registro';

  @override
  String serverActNotebookCreate(String who, String name) {
    return '$who creó el cuaderno $name';
  }

  @override
  String serverActNotebookDelete(String who, String name) {
    return '$who eliminó el cuaderno $name';
  }

  @override
  String serverActRole(String who) {
    return '$who cambió el rol de alguien';
  }

  @override
  String serverActSuspend(String who) {
    return '$who suspendió a alguien';
  }

  @override
  String serverActResume(String who) {
    return '$who dejó volver a alguien';
  }

  @override
  String serverActJoin(String who) {
    return '$who dejó entrar a alguien';
  }

  @override
  String serverActCode(String who) {
    return '$who creó un código';
  }

  @override
  String serverActDevice(String who) {
    return '$who cerró la sesión de un dispositivo';
  }

  @override
  String serverActUpdate(String who) {
    return '$who actualizó el servidor';
  }

  @override
  String serverActBackup(String who) {
    return '$who hizo una copia de seguridad del servidor';
  }

  @override
  String serverActRestore(String who) {
    return '$who restauró una copia de seguridad';
  }

  @override
  String serverActBackupKey(String who) {
    return '$who cambió la clave de las copias';
  }

  @override
  String serverActExport(String who) {
    return '$who guardó una copia de todo el servidor';
  }

  @override
  String serverActSignin(String who) {
    return '$who cambió el inicio de sesión con Google o Microsoft';
  }

  @override
  String serverActRequest(String who, String what) {
    return '$who pidió: $what';
  }

  @override
  String serverActAgreed(String who) {
    return '$who aceptó una solicitud';
  }

  @override
  String serverActDeclined(String who) {
    return '$who rechazó una solicitud';
  }

  @override
  String serverActTrust(String who) {
    return '$who confió en un administrador';
  }

  @override
  String serverActSettings(String who) {
    return '$who cambió un ajuste';
  }

  @override
  String serverActSignedOutAll(String who) {
    return '$who cerró la sesión de todos';
  }

  @override
  String serverActOther(String who) {
    return '$who cambió algo en este servidor';
  }

  @override
  String get serverActServer => 'El servidor';

  @override
  String cfErrTaken(String name) {
    return 'Esta cuenta ya tiene algo llamado «$name» que no es un servidor de Openote. Openote no lo cambiará. Elige otro nombre.';
  }

  @override
  String get cfErrNameBad =>
      'Usa solo letras, números y guiones. No puede empezar ni acabar con guion.';

  @override
  String cfAddressIs(String address) {
    return 'Su dirección será $address';
  }

  @override
  String get cfDifferentToken => 'Usar otro token';

  @override
  String get serverMoveChoose => 'Elige en qué servidor ponerlo.';

  @override
  String get cfSignIn => 'Iniciar sesión con Cloudflare';

  @override
  String get cfSignInBody =>
      'Inicia sesión en Cloudflare en tu navegador. Openote configura el servidor. Se queda con la sesión iniciada en este dispositivo para actualizar el servidor más tarde. Puedes cerrar sesión cuando quieras.';

  @override
  String cfSignInSaid(String said) {
    return 'Cloudflare dijo: $said';
  }

  @override
  String get signInPageOpen => 'Abrir Openote';

  @override
  String addrNameTakenTry(String name, String suggestion) {
    return '«$name» ya se usa en esta cuenta. No se cambió nada. Prueba con $suggestion.';
  }

  @override
  String get addrTakenNoneFree =>
      'Todas las direcciones parecidas ya se usan en esta cuenta. Prueba con otro nombre.';

  @override
  String get cfErrNotFoundHere =>
      'Ese servidor no está en esta cuenta de Cloudflare. Inicia sesión en la cuenta donde se configuró.';

  @override
  String get cfErrNoRightsSignIn =>
      'Tu inicio de sesión de Cloudflare no incluye un permiso que Openote necesita. Cierra la sesión y vuelve a iniciarla. No se cambió nada.';

  @override
  String get cfErrSignInEnded =>
      'Tu inicio de sesión en Cloudflare ha caducado. Inicia sesión de nuevo.';

  @override
  String get cfStepCheckSignIn =>
      'Se comprobaron el inicio de sesión y la cuenta';

  @override
  String get serverUpdatesSignIn =>
      'Para actualizar este servidor, inicia sesión en Cloudflare. No se guarda nada en el servidor ni en este dispositivo.';

  @override
  String get serverUpdateSignInButton => 'Actualizar con Cloudflare';

  @override
  String get cfTokenForgotten =>
      'Openote ya no guarda un token de Cloudflare. Se quitó el que estaba guardado en este dispositivo. También puedes borrarlo en Cloudflare, en Mi perfil y Tokens de API.';

  @override
  String get navIconAndColour => 'Icono y color';

  @override
  String get navAddDivider => 'Añadir separador';

  @override
  String get navDivider => 'Separador';

  @override
  String get navAddLabel => 'Añadir etiqueta';

  @override
  String get settingsSidebarIcons => 'Iconos de la barra lateral';

  @override
  String get iconOwn => 'Icono habitual';

  @override
  String get iconEmoji => 'Emoji';

  @override
  String get iconNoColour => 'Sin color';

  @override
  String get iconBook => 'Libro';

  @override
  String get iconSchool => 'Escuela';

  @override
  String get iconScience => 'Ciencia';

  @override
  String get iconBiology => 'Biología';

  @override
  String get iconMaths => 'Matemáticas';

  @override
  String get iconFunction => 'Suma';

  @override
  String get iconCode => 'Código';

  @override
  String get iconGlobe => 'Globo';

  @override
  String get iconLaw => 'Derecho';

  @override
  String get iconArt => 'Arte';

  @override
  String get iconMusic => 'Música';

  @override
  String get iconFilm => 'Cine';

  @override
  String get iconSport => 'Deporte';

  @override
  String get iconFood => 'Comida';

  @override
  String get iconTravel => 'Viajes';

  @override
  String get iconWork => 'Trabajo';

  @override
  String get iconHome => 'Casa';

  @override
  String get iconMoney => 'Dinero';

  @override
  String get iconHeart => 'Corazón';

  @override
  String get iconNature => 'Naturaleza';

  @override
  String get iconIdea => 'Idea';

  @override
  String get iconStar => 'Estrella';

  @override
  String get serverWhereDockerHint => 'En un dispositivo tuyo';

  @override
  String get dkTitle => 'Docker';

  @override
  String get dkMissing =>
      'Docker ejecuta el servidor. Instálalo y ábrelo. Esta pantalla sigue sola.';

  @override
  String get dkLooking => 'Buscando Docker.';

  @override
  String get dkStarting =>
      'Openote está abriendo Docker. El primer inicio puede tardar un minuto.';

  @override
  String get dkLookingLine => 'Buscando Docker';

  @override
  String get dkFoundLine => 'Docker encontrado';

  @override
  String get dkRunningLine => 'Docker en marcha';

  @override
  String get dkGet => 'Obtener Docker';

  @override
  String get dkPickAddress => 'Elige una dirección';

  @override
  String get dkAddressName => 'Nombre';

  @override
  String get dkAddressZone => 'Dirección web';

  @override
  String get dkNoZones =>
      'Esta cuenta aún no tiene una dirección web. Añade una en Cloudflare y pega el token de nuevo.';

  @override
  String get dkStepDocker => 'Docker en marcha';

  @override
  String get dkStepDownload => 'Servidor descargado';

  @override
  String get dkStepServer => 'Servidor iniciado';

  @override
  String get dkStepTunnel => 'Dirección creada';

  @override
  String get dkStepReady => 'Probado desde fuera';

  @override
  String get dkErrPull =>
      'Docker no pudo descargar el servidor. Comprueba que este dispositivo tenga conexión.';

  @override
  String dkErrTaken(String name) {
    return '$name ya lo usa otra cosa. No se cambió nada.';
  }

  @override
  String get dkErrNotReady =>
      'El servidor no respondió desde fuera. Inténtalo de nuevo en un minuto.';

  @override
  String get dkErrFiles =>
      'Openote no pudo guardar el servidor en este dispositivo.';

  @override
  String get dkErrOff => 'Docker se detuvo. Ábrelo e inténtalo de nuevo.';

  @override
  String get dkErrRun => 'Docker no pudo iniciar el servidor.';

  @override
  String get dkChangeAddress => 'Cambiar dirección';

  @override
  String get dkDeviceOn =>
      'Los demás solo pueden llegar a él mientras este dispositivo esté encendido.';

  @override
  String get dkErrNoRights =>
      'Tu inicio de sesión de Cloudflare no puede crear la dirección. Cierra la sesión y vuelve a iniciarla.';

  @override
  String get insertFlowchart => 'Diagrama de flujo';

  @override
  String get flowShape => 'Forma';

  @override
  String get flowStart => 'Inicio o fin';

  @override
  String get flowStep => 'Paso';

  @override
  String get flowDecision => 'Decisión';

  @override
  String get flowInput => 'Entrada o salida';

  @override
  String get flowDocument => 'Documento';

  @override
  String get flowData => 'Datos guardados';

  @override
  String get flowSub => 'Otro diagrama de flujo';

  @override
  String get flowJump => 'Salto';

  @override
  String get flowRoute => 'Recorrido';

  @override
  String get flowRouteElbow => 'Con esquinas';

  @override
  String get flowRouteStraight => 'Recta';

  @override
  String get flowRouteCurve => 'Curva';

  @override
  String get flowHeads => 'Puntas de flecha';

  @override
  String get flowHeadsEnd => 'Al final';

  @override
  String get flowHeadsBoth => 'En ambos extremos';

  @override
  String get flowHeadsNone => 'Sin puntas';

  @override
  String get flowLine => 'Línea';

  @override
  String get flowLineSolid => 'Continua';

  @override
  String get flowLineDashed => 'Discontinua';

  @override
  String get flowColourNone => 'Sin color';

  @override
  String flowAdd(String keys) {
    return 'Forma siguiente ($keys)';
  }

  @override
  String a11yFlowShape(String shape, String text) {
    return '$shape: $text';
  }

  @override
  String a11yFlowArrow(String from, String to) {
    return 'Flecha de $from a $to';
  }

  @override
  String get a11yFlowNothing => 'nada';

  @override
  String get kmFlowNext => 'Añadir la siguiente forma en esa dirección';

  @override
  String get flowYes => 'Sí';

  @override
  String get flowNo => 'No';

  @override
  String get serverUnblockJoin => 'Desbloquear el acceso';

  @override
  String get serverUnblockJoinTip =>
      'Permite que quienes escribieron un código incorrecto demasiadas veces vuelvan a intentarlo';

  @override
  String get serverUnblockedJoin => 'Acceso desbloqueado';

  @override
  String get serverFinishTitle => 'Terminar un servidor';

  @override
  String get serverRecoveryFile => 'Código de recuperación de Openote';

  @override
  String get serverCodeMistyped =>
      'Hay un error al escribir este código. Revisa cada dígito.';

  @override
  String serverErrGuesses(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return 'Se probaron demasiados códigos incorrectos. Podrás unirte con un código dentro de $_temp0.';
  }

  @override
  String serverBlockTitle(String server) {
    return 'Se bloqueó el acceso a $server';
  }

  @override
  String serverBlockRecoveryTitle(String server) {
    return 'Alguien intentó tomar el control de $server';
  }

  @override
  String serverBlockNetwork(int tries, String network) {
    return 'Llegaron $tries códigos incorrectos desde $network.';
  }

  @override
  String serverBlockHere(int tries, String network) {
    return 'Llegaron $tries códigos incorrectos desde tu propia red, $network.';
  }

  @override
  String serverBlockAll(int tries) {
    return 'Llegaron $tries códigos incorrectos desde varias redes.';
  }

  @override
  String serverBlockRecovery(int tries, String network) {
    return 'Llegaron $tries códigos de recuperación incorrectos desde $network.';
  }

  @override
  String serverBlockUntil(String when, String time) {
    return 'Bloqueado: $when. Termina: $time';
  }

  @override
  String serverBlockOver(String when) {
    return 'Bloqueado: $when. Ya terminó.';
  }

  @override
  String serverBlockOpen(String names) {
    return 'Aquí se entra sin pedir permiso. Revisa quién se unió: $names';
  }

  @override
  String get serverBlockSafe => 'Nadie puede unirse sin que lo dejen entrar.';

  @override
  String get serverActBlocked =>
      'Se bloqueó el acceso tras demasiados códigos incorrectos';

  @override
  String get serverActBlockedRecovery =>
      'Se bloqueó la recuperación tras demasiados códigos incorrectos';

  @override
  String serverActUnblocked(String who) {
    return '$who desbloqueó el acceso';
  }

  @override
  String serverErrGuessesDevice(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    return 'Se probaron demasiados códigos incorrectos en este dispositivo. Podrá usar un código dentro de $_temp0.';
  }

  @override
  String serverBlockDeviceTitle(String server) {
    return 'Se bloqueó un dispositivo en $server';
  }

  @override
  String serverBlockDevice(
      int tries, String device, String network, String person) {
    return 'Llegaron $tries códigos incorrectos desde $device en $network, con la sesión de $person.';
  }

  @override
  String serverBlockDeviceUnknown(int tries, String network) {
    return 'Llegaron $tries códigos incorrectos desde un dispositivo en $network. No tiene sesión aquí.';
  }

  @override
  String get serverUnblockDevice => 'Desbloquear dispositivo';

  @override
  String get serverUnblockDeviceTip =>
      'Permite que este dispositivo vuelva a usar un código';

  @override
  String get serverUnblockedDevice => 'Dispositivo desbloqueado';

  @override
  String get serverActBlockedDevice =>
      'Se bloqueó un dispositivo tras demasiados códigos incorrectos';

  @override
  String serverActUnblockedDevice(String who) {
    return '$who desbloqueó un dispositivo';
  }

  @override
  String serverActMail(String who) {
    return '$who cambió los avisos por correo';
  }

  @override
  String get serverApprovalMailConfig => 'Cambiar los avisos por correo';

  @override
  String get serverApprovalMailOff => 'Desactivar los avisos por correo';

  @override
  String get serverMailButton => 'Avisos por correo';

  @override
  String get serverMailTip =>
      'Recibe un correo cuando alguien ataque este servidor';

  @override
  String get serverMailBody =>
      'El servidor te escribe desde tu propio buzón cuando bloquea códigos incorrectos, cuando se usa el código de recuperación y cuando alguien pasa a ser administrador.';

  @override
  String get serverMailAddress => 'Enviar desde';

  @override
  String get serverMailServer => 'Servidor de correo';

  @override
  String get serverMailUser => 'Nombre de usuario';

  @override
  String get serverMailPassword => 'Contraseña';

  @override
  String get serverMailPasswordHint =>
      'Usa una contraseña de aplicación de tu cuenta de correo';

  @override
  String get serverMailPasswordKept => 'Déjalo vacío para conservarla';

  @override
  String get serverMailTo => 'Enviar a';

  @override
  String serverMailSent(String to) {
    return 'Correo de prueba enviado a $to';
  }

  @override
  String serverMailLast(String when) {
    return 'Último correo: $when';
  }

  @override
  String serverMailFailed(String when) {
    return 'No se pudo enviar el correo del $when. Se volverá a intentar.';
  }

  @override
  String get serverMailOff => 'Desactivar';

  @override
  String get serverMailErrRefused =>
      'El servidor de correo rechazó esa contraseña.';

  @override
  String get serverMailErrReach =>
      'No se pudo conectar con el servidor de correo.';

  @override
  String get serverMailErrInsecure =>
      'Ese servidor de correo no tiene conexión segura, así que no se envió la contraseña.';

  @override
  String get serverMailErrTo =>
      'El servidor de correo rechazó una dirección de «Enviar a».';

  @override
  String get serverMailErrPort =>
      'Usa el puerto 465, 587 o 2525 para el servidor de correo.';

  @override
  String get serverMailErrOld =>
      'Actualiza primero el servidor. Esta versión no puede enviar correos.';

  @override
  String get insertDiagram => 'Diagrama';

  @override
  String get diagramSearch => 'Buscar diagramas';

  @override
  String get diagramNoMatch => 'No hay diagramas que coincidan.';

  @override
  String get diagramGroupShapes => 'Formas y flechas';

  @override
  String get diagramGroupComputing => 'Informática';

  @override
  String get diagramGroupScience => 'Ciencias y matemáticas';

  @override
  String get diagramMindMap => 'Mapa mental';

  @override
  String get diagramMindMapWords => 'lluvia de ideas, ideas, araña, tema';

  @override
  String get diagramOrgChart => 'Organigrama';

  @override
  String get diagramOrgChartWords => 'organización, jerarquía, equipo, árbol';

  @override
  String get diagramDecisionTree => 'Árbol de decisión';

  @override
  String get diagramDecisionTreeWords => 'opciones, probabilidad, ramas';

  @override
  String get diagramConceptMap => 'Mapa conceptual';

  @override
  String get diagramConceptMapWords => 'ideas, relaciones, enlaces';

  @override
  String get diagramFamilyTree => 'Árbol genealógico';

  @override
  String get diagramFamilyTreeWords =>
      'genealogía, antepasados, familia, padres';

  @override
  String get diagramCycle => 'Ciclo';

  @override
  String get diagramCycleWords => 'círculo, bucle, anillo, ciclo del agua';

  @override
  String get diagramDatabase => 'Base de datos';

  @override
  String get diagramDatabaseWords =>
      'ER, ERD, entidad relación, SQL, tablas, esquema';

  @override
  String get diagramClasses => 'Clases';

  @override
  String get diagramClassesWords => 'UML, diagrama de clases, objeto, herencia';

  @override
  String get diagramState => 'Estados';

  @override
  String get diagramStateWords =>
      'máquina de estados, diagrama de estados, UML, autómata';

  @override
  String get diagramNetwork => 'Red';

  @override
  String get diagramNetworkWords => 'servidor, router, internet, topología';

  @override
  String get diagramFoodWeb => 'Red trófica';

  @override
  String get diagramFoodWebWords =>
      'cadena alimentaria, ecosistema, biología, animales';

  @override
  String get diagramFlowchartWords =>
      'pasos, algoritmo, proceso, flujo, programa';

  @override
  String get flowEllipse => 'Óvalo';

  @override
  String get flowEntity => 'Lista con título';

  @override
  String get flowHeadsMany => 'Uno a muchos';

  @override
  String get flowTidy => 'Ordenar';

  @override
  String get flowStepThrough => 'Paso a paso';

  @override
  String get flowWalkAgain => 'Empezar de nuevo';

  @override
  String get diagramGroupCharts => 'Gráficos';

  @override
  String get chartBar => 'Barras';

  @override
  String get chartBarWords => 'gráfico de barras, columnas, comparar';

  @override
  String get chartLine => 'Líneas';

  @override
  String get chartLineWords => 'gráfico de líneas, tendencia, tiempo';

  @override
  String get chartPie => 'Circular';

  @override
  String get chartPieWords => 'gráfico circular, pastel, porcentaje, partes';

  @override
  String get chartScatter => 'Dispersión';

  @override
  String get chartScatterWords => 'puntos, correlación, ajuste, xy';

  @override
  String get chartStacked => 'Apilado';

  @override
  String get chartStackedWords => 'barras apiladas, partes, total';

  @override
  String get chartArea => 'Área';

  @override
  String get chartAreaWords => 'gráfico de áreas, tiempo';

  @override
  String get chartHistogram => 'Histograma';

  @override
  String get chartHistogramWords => 'frecuencia, distribución, estadística';

  @override
  String get chartBox => 'Caja y bigotes';

  @override
  String get chartBoxWords =>
      'mediana, cuartiles, valores atípicos, estadística';

  @override
  String get chartRadar => 'Radar';

  @override
  String get chartRadarWords => 'araña, habilidades, comparar';

  @override
  String get chartHeatmap => 'Mapa de calor';

  @override
  String get chartHeatmapWords => 'cuadrícula, matriz, intensidad';

  @override
  String get chartTreemap => 'Treemap';

  @override
  String get chartTreemapWords => 'rectángulos, bloques, partes, presupuesto';

  @override
  String get chartSankey => 'Flujos';

  @override
  String get chartSankeyWords => 'sankey, energía, dinero, origen y destino';

  @override
  String get chartPyramid => 'Pirámide';

  @override
  String get chartPyramidWords => 'triángulo, niveles, capas, ecología';

  @override
  String get chartFunnel => 'Embudo';

  @override
  String get chartFunnelWords => 'etapas, conversión, ventas';

  @override
  String chartSeries(String n) {
    return 'Serie $n';
  }

  @override
  String get chartKind => 'Tipo de gráfico';

  @override
  String get chartNumbers => 'Números';

  @override
  String get chartTitle => 'Título';

  @override
  String get chartGoToTable => 'Ir a la tabla';

  @override
  String get chartUnlink => 'Separar de la tabla';

  @override
  String get chartNothing => 'Aún no hay números';

  @override
  String a11yChart(String kind, String data) {
    return 'Gráfico, $kind: $data';
  }

  @override
  String get flowWords => 'Texto';

  @override
  String get flowFrame => 'Marco';

  @override
  String get diagramNotRead =>
      'Algo en este texto de Mermaid no se puede leer.';

  @override
  String get serverOffsiteKindGoogle => 'Google Drive';

  @override
  String get serverOffsiteKindOneDrive => 'OneDrive';

  @override
  String get serverOffsiteDriveHint =>
      'El servidor solo accede a las copias que guarda allí';

  @override
  String get serverOffsiteSignIn => 'Iniciar sesión';

  @override
  String get serverOffsiteSignInAgain => 'Iniciar sesión de nuevo';

  @override
  String serverOffsiteCodeHow(String site) {
    return 'Introduce este código en $site, en cualquier dispositivo.';
  }

  @override
  String get serverOffsiteOpenPage => 'Abrir página';

  @override
  String get serverOffsiteWaiting => 'Esperando el inicio de sesión…';

  @override
  String get serverOffsiteErrDeclined =>
      'El inicio de sesión no se completó. Inténtalo de nuevo.';

  @override
  String get serverOffsiteErrFull =>
      'No queda espacio allí para una copia. Libera espacio y copia de nuevo.';

  @override
  String get serverOffsiteErrSignIn =>
      'El servidor ya no tiene la sesión iniciada allí. No se está copiando nada.';

  @override
  String get serverOffsiteTrying => 'La copia se interrumpió. Continúa sola.';

  @override
  String get serverRollbackRunning =>
      'Volviendo atrás. Puede tardar unos minutos.';

  @override
  String get serverRollbackBack =>
      'Las personas y los dispositivos quitados desde entonces vuelven a tener acceso. Revísalos después.';

  @override
  String serverActRollback(String who) {
    return '$who devolvió el servidor a un momento anterior';
  }

  @override
  String get serverActRollbackFailed =>
      'No se pudo volver a un momento anterior';

  @override
  String get serverActRollbackKept =>
      'El acceso que se cerró desde entonces sigue cerrado';

  @override
  String get serverErrNoAdminThen =>
      'Nadie que fuera admin en ese momento puede entrar ahora. Usa el código de recuperación.';

  @override
  String get serverErrPutAside =>
      'Ese momento es anterior a la última restauración y no se puede usar ahora. Deshaz primero la última vuelta atrás o usa el comando de restauración en el servidor.';

  @override
  String serverActOffsite(String who) {
    return '$who cambió adónde se copia el servidor';
  }

  @override
  String get serverActOffsiteFailed => 'Una copia a otro lugar no funcionó';

  @override
  String get serverApprovalOffsiteOff => 'Dejar de copiar a otro lugar';

  @override
  String get flowLineThick => 'Gruesa';

  @override
  String get flowLineDotted => 'De puntos';

  @override
  String get flowHeadsOne => 'Uno a uno';

  @override
  String get kmFlowLook => 'Cambiar su forma, línea o color';

  @override
  String get kmFlowGo => 'Ir a la siguiente forma o flecha';

  @override
  String get kmFlowWords => 'Entrar en su texto';

  @override
  String get kmFlowBack => 'Quitar una forma nueva vacía';

  @override
  String get kmFlowJoin => 'Unirla a una forma que ya existe';

  @override
  String get flowMakeCards => 'Crear fichas';

  @override
  String get flowNoCards => 'Quitar fichas';

  @override
  String get diagramGroupPlans => 'Planes';

  @override
  String get diagramGroupComparing => 'Comparar';

  @override
  String get diagramProcess => 'Proceso';

  @override
  String get diagramProcessWords =>
      'carriles, calles, quién hace qué, negocio, BPMN';

  @override
  String get diagramTimeline => 'Línea de tiempo';

  @override
  String get diagramTimelineWords =>
      'historia, sucesos, fechas, cronología, años';

  @override
  String get chartGantt => 'Gantt';

  @override
  String get chartGanttWords => 'plan de proyecto, calendario, tareas, plazos';

  @override
  String get diagramCriticalPath => 'Ruta crítica';

  @override
  String get diagramCriticalPathWords =>
      'CPM, PERT, red del proyecto, dependencias, camino más largo';

  @override
  String get diagramJourney => 'Recorrido';

  @override
  String get diagramJourneyWords =>
      'viaje del cliente, experiencia, estado de ánimo, emociones';

  @override
  String get diagramVenn => 'Venn';

  @override
  String get diagramVennWords =>
      'conjuntos, solapamiento, círculos, en común, unión, intersección';

  @override
  String get diagramQuadrant => 'Cuadrantes';

  @override
  String get diagramQuadrantWords =>
      'matriz, urgente importante, prioridades, esfuerzo impacto';

  @override
  String get diagramSwot => 'DAFO';

  @override
  String get diagramSwotWords =>
      'FODA, fortalezas, debilidades, oportunidades, amenazas, análisis';

  @override
  String get swotStrengths => 'Fortalezas';

  @override
  String get swotWeaknesses => 'Debilidades';

  @override
  String get swotOpportunities => 'Oportunidades';

  @override
  String get swotThreats => 'Amenazas';

  @override
  String get diagramFishbone => 'Espina de pescado';

  @override
  String get diagramFishboneWords =>
      'Ishikawa, causa y efecto, causa raíz, problema';

  @override
  String get diagramSequence => 'Secuencia';

  @override
  String get diagramSequenceWords =>
      'UML, mensajes, línea de vida, protocolo, llamadas';

  @override
  String get diagramSystem => 'Sistema';

  @override
  String get diagramSystemWords =>
      'arquitectura, C4, componentes, servicios, nube';

  @override
  String get diagramLogicGates => 'Puertas lógicas';

  @override
  String get diagramLogicGatesWords =>
      'AND, OR, NOT, digital, booleano, electrónica';

  @override
  String get diagramGit => 'Git';

  @override
  String get diagramGitWords => 'ramas, commits, fusión, control de versiones';

  @override
  String get diagramCircuit => 'Circuito';

  @override
  String get diagramCircuitWords =>
      'electricidad, resistencia, pila, bombilla, interruptor, física';

  @override
  String get diagramForces => 'Fuerzas';

  @override
  String get diagramForcesWords =>
      'cuerpo libre, física, gravedad, rozamiento, vectores';

  @override
  String get diagramRays => 'Rayos';

  @override
  String get diagramRaysWords => 'luz, lente, óptica, foco, imagen, física';

  @override
  String get diagramEnergyLevels => 'Niveles de energía';

  @override
  String get diagramEnergyLevelsWords =>
      'electrones, átomo, fotón, emisión, espectro, química';

  @override
  String get diagramPedigree => 'Genealogía genética';

  @override
  String get diagramPedigreeWords =>
      'pedigrí, herencia, rasgo, biología, generaciones';

  @override
  String get diagramPunnett => 'Punnett';

  @override
  String get diagramPunnettWords =>
      'cuadro, genética, alelos, cruce, dominante, recesivo, biología';

  @override
  String get diagramNumberLine => 'Recta numérica';

  @override
  String get diagramNumberLineWords =>
      'matemáticas, desigualdad, intervalo, enteros';

  @override
  String get flowRun => 'Ejecutar';

  @override
  String get flowRunOn => 'Ejecutar hasta el final';

  @override
  String get flowCodeToPage => 'Añadir a la página';

  @override
  String flowNoValue(String name) {
    return '$name aún no tiene valor';
  }

  @override
  String get flowCantWork => 'Esto no se puede calcular';

  @override
  String flowStillGoing(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Sigue tras $countString pasos';
  }

  @override
  String get serverCodeOpenFile => 'Abrir un archivo guardado';

  @override
  String get serverCodeFileNone => 'Ese archivo no contiene ningún código.';

  @override
  String get serverBackupKeyFile => 'Clave de copia de seguridad de Openote';

  @override
  String get deviceBrowser => 'Un navegador';

  @override
  String get barPenThinner => 'Más fino';

  @override
  String get barPenThicker => 'Más grueso';

  @override
  String addDeviceAccount(String signIn) {
    return 'O, cuando tu cuenta esté vinculada, elige $signIn allí en lugar de escribir el código.';
  }

  @override
  String get deviceMineOther => 'Tu otro dispositivo';

  @override
  String viewerAskTitle(String what) {
    return 'Pedir ver «$what»';
  }

  @override
  String get viewerYourName => 'Tu nombre';

  @override
  String viewerAsk(String owner) {
    return 'Preguntar a $owner';
  }

  @override
  String get viewerAskOwner => 'el propietario';

  @override
  String viewerWaitingTitle(String owner) {
    return 'Esperando a $owner';
  }

  @override
  String get viewerWaitingBody =>
      'Se ha avisado al propietario. Esta página abre el cuaderno sola en cuanto te dejen entrar.';

  @override
  String get viewerDeclined => 'No te dejaron entrar.';

  @override
  String get viewerClosed =>
      'Este enlace no se abre en la web. Pregunta al propietario, o ábrelo en Openote.';

  @override
  String get viewerOffline =>
      'No se pudo llegar al servidor. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get viewerTryAgain => 'Reintentar';

  @override
  String get shareWebTitle => 'Abrir también en el navegador';

  @override
  String get shareWebOn =>
      'Quien entre puede leerlo en el navegador, pero no cambiarlo.';

  @override
  String get shareWebOff => 'Desactivado. Solo la app de Openote lo abre.';

  @override
  String get viewerRemember => 'Recordar este navegador';

  @override
  String get viewerRememberHint =>
      'Déjalo desactivado en un ordenador compartido.';

  @override
  String get viewerNothing =>
      'Todavía no se ha abierto nada en la web para ti. Pregunta al propietario.';

  @override
  String get viewerSignInTitle => 'Inicia sesión para leer tus cuadernos';

  @override
  String get serverDevicesSelfAdd =>
      'Permitir que añadan sus propios dispositivos';

  @override
  String get serverDevicesSelfAddHint =>
      'Desactivado, solo un administrador puede iniciar la sesión de una persona en un dispositivo nuevo.';

  @override
  String get serverTogetherTitle => '¿Cómo trabajan juntos los miembros?';

  @override
  String get serverApart => 'Por separado';

  @override
  String get serverApartHint =>
      'Cada miembro ve su propio trabajo. Quienes lideran ven todo';

  @override
  String get serverTogether => 'Juntos';

  @override
  String get serverTogetherHint =>
      'Los miembros ven el trabajo de los demás y pueden compartir enlaces';

  @override
  String get addrErrBad =>
      'Usa letras, números y guiones, con un punto entre las partes. Hasta cuatro partes.';

  @override
  String get addrDeepTunnel =>
      'El certificado gratuito de Cloudflare cubre una parte antes del dominio, como notes.example.com. Más partes necesitan un certificado de pago de Cloudflare. Usa una sola parte o configura antes ese certificado.';

  @override
  String get addrNoDomains =>
      'Para usar tu propio dominio, crea el token de nuevo con Abrir Cloudflare, para que pueda ver tus dominios.';

  @override
  String addrTakenTry(String address) {
    return 'Esa dirección ya la usa algo de esta cuenta. No se cambió nada. Prueba $address.';
  }

  @override
  String get addDeviceHow =>
      'En el dispositivo nuevo, elige Añadir cuaderno y luego Unirse con un código o enlace, y escribe esto.';

  @override
  String get addDeviceOnlyYours =>
      'Solo para un dispositivo tuyo. No se lo leas ni se lo envíes a nadie.';

  @override
  String get addDeviceWaiting => 'Esperando al dispositivo';

  @override
  String get addDeviceGone =>
      'Ese código ya no sirve. Caducó o se escribió mal tres veces.';

  @override
  String get addDeviceIsYours => '¿Es tu dispositivo?';

  @override
  String addDeviceActs(String server) {
    return 'Actuará como tú en «$server».';
  }

  @override
  String addDeviceActsAdmin(String server) {
    return 'Actuará como tú en «$server», también como administrador.';
  }

  @override
  String get addDeviceAsked => '¿Alguien te pidió el código? Elige No es mío.';

  @override
  String get addDeviceMine => 'Es mío';

  @override
  String get addDeviceNotMine => 'No es mío';

  @override
  String addDeviceDone(String device) {
    return '«$device» es tuyo';
  }

  @override
  String addDeviceDoneBody(String server) {
    return 'Tus cuadernos de «$server» van en camino.';
  }

  @override
  String get addDeviceOthers => 'Añadirlo a tus otros servidores';

  @override
  String get addDeviceOffered => 'Se unirá cuando Openote esté abierto allí';

  @override
  String joinAreYou(String name) {
    return '¿Eres $name?';
  }

  @override
  String joinPersonsDevice(String name) {
    return 'Dispositivo de $name';
  }

  @override
  String joinActsAs(String name, String server) {
    return 'Este dispositivo actuará como $name en «$server», con todos los cuadernos de $name que hay allí.';
  }

  @override
  String get joinSomeoneElses =>
      '¿Quieres el cuaderno de otra persona? Pídele que lo comparta.';

  @override
  String joinIAm(String name) {
    return 'Soy $name';
  }

  @override
  String joinWaitTitle(String device) {
    return 'Esperando a «$device»';
  }

  @override
  String joinWaitBody(String device) {
    return 'Elige Es mío en «$device».';
  }

  @override
  String joinNotYours(String device) {
    return '«$device» no lo aceptó. Obtén allí un código nuevo e inténtalo otra vez.';
  }

  @override
  String get serverErrWrongCode =>
      'Ese código no funcionó. Compruébalo en tu otro dispositivo e inténtalo otra vez.';

  @override
  String get serverErrSignedIn =>
      'Este dispositivo ya está en ese servidor como otra persona.';

  @override
  String get serverErrDevicesOff =>
      'Añadir dispositivos está desactivado en este servidor. Pregunta a un administrador.';

  @override
  String get serverCodeShort =>
      'Falta uno. Si tu código es como ABCD-EFGH, escribe también el guion.';

  @override
  String get yourDevicesHint => 'Añade uno o quita uno que ya no uses';

  @override
  String yourDevicesAddedBy(String device) {
    return 'añadido por $device';
  }

  @override
  String get yourDevicesEmpty =>
      'Tus dispositivos comparten cuadernos a través de un servidor. Configura uno o únete a uno y luego añade aquí tus otros dispositivos.';

  @override
  String get yourDevicesAlso => 'También en tus otros dispositivos';

  @override
  String yourDevicesOn(String devices) {
    return 'En $devices';
  }

  @override
  String yourDevicesAllow(String devices) {
    return 'Abre Openote en $devices y elige Permitir';
  }

  @override
  String get yourDevicesJoining => 'Uniéndose';

  @override
  String get yourDevicesRefused => 'Tu otro dispositivo eligió Ahora no';

  @override
  String get yourDevicesNotThere => 'Tu otro dispositivo ya no está en él';

  @override
  String get yourDevicesOff =>
      'Añadir dispositivos está desactivado allí. Pregunta a un administrador';

  @override
  String get yourDevicesSignedOut =>
      'Se cerró la sesión de este dispositivo. Añádelo primero con un código';

  @override
  String get yourDevicesFailed => 'No se pudo unir';

  @override
  String yourDevicesElse(String name) {
    return 'Este dispositivo está en él como $name, no como tú en tu otro dispositivo';
  }

  @override
  String get yourDevicesRemove => 'Quitar dispositivo';

  @override
  String yourDevicesAddTo(String server) {
    return 'Añadir a «$server»';
  }

  @override
  String yourDevicesSignOut(String server) {
    return 'Cerrar sesión en «$server»';
  }

  @override
  String yourDevicesSignOutTitle(String device, String server) {
    return '¿Cerrar la sesión de «$device» en «$server»?';
  }

  @override
  String yourDevicesMenu(String device) {
    return 'Más para «$device»';
  }

  @override
  String yourDevicesRemoveTitle(String device) {
    return '¿Quitar «$device»?';
  }

  @override
  String yourDevicesRemoveBody(String servers) {
    return 'Se cierra su sesión en $servers y no podrá unirse a nada más como tú.';
  }

  @override
  String get yourDevicesRemoveNotes =>
      'Las notas que ya tiene se quedan en él. Si te lo robaron, cambia las contraseñas que usaste en él.';

  @override
  String yourDevicesRemoveAlso(String device) {
    return 'Quitar también «$device», que añadió él';
  }

  @override
  String yourDevicesRemoved(String device) {
    return '«$device» se quitó';
  }

  @override
  String get yourDevicesOut => 'Sesión cerrada';

  @override
  String get yourDevicesAway =>
      'No se pudo contactar. Openote seguirá intentándolo';

  @override
  String get yourDevicesNotHere =>
      'Este dispositivo no está en él. Pide a su administrador que cierre la sesión del otro';

  @override
  String get yourDevicesHide => 'Ocultar a mis otros dispositivos';

  @override
  String get yourDevicesHideHint =>
      'Activado, no sabrán que estás en este servidor.';

  @override
  String ownAskTitle(String device, String server) {
    return '¿Dejar que «$device» se una a «$server»?';
  }

  @override
  String ownAskBody(String name) {
    return 'Tu dispositivo. Se une como tú, $name.';
  }

  @override
  String ownAskReplaces(String device) {
    return 'Allí llegaste a tu límite de dispositivos, así que se cerrará la sesión de «$device». Elige Permitir otra vez si te parece bien.';
  }

  @override
  String ownAskAway(String servers) {
    return 'Openote tiene que consultar antes a $servers y no puede conectar. Inténtalo más tarde.';
  }

  @override
  String get ownAllow => 'Permitir';

  @override
  String ownOfferTitle(String devices, String server) {
    return '$devices también está en «$server»';
  }

  @override
  String get ownOfferBody => '¿Unirte también en este dispositivo?';

  @override
  String ownAddedTitle(String device) {
    return '«$device» se añadió a tus dispositivos';
  }

  @override
  String get ownAddedBody => 'Si no fuiste tú, elige No es mío.';

  @override
  String ownJoinedTitle(String server) {
    return 'Este dispositivo se unió a «$server»';
  }

  @override
  String deviceLineYours(String a, String b) {
    return '«$a» y «$b» son tuyos';
  }

  @override
  String deviceLineAsking(String a, String b) {
    return '«$a» y «$b», aún no son ambos tuyos';
  }

  @override
  String get yourDevice => 'Tu dispositivo';

  @override
  String get handoutSectionName => 'Material recibido';

  @override
  String get navMenuHandOut => 'Entregar';

  @override
  String get handoutTitle => 'Entregar esta página';

  @override
  String get handoutWho => 'Quién recibe una copia';

  @override
  String get handoutEveryone => 'Todo el equipo';

  @override
  String get handoutChosen => 'Miembros elegidos';

  @override
  String get handoutHandIn => 'Los miembros pueden entregarlo';

  @override
  String get handoutLock => 'Bloquear una copia al entregarla';

  @override
  String get handoutDone =>
      'Entregado. El dispositivo de cada miembro recoge su propia copia.';

  @override
  String get navMenuHandIn => 'Entregar';

  @override
  String get handoutsHeading => 'Entregas';

  @override
  String get handoutStateWaiting => 'Esperando a su dispositivo';

  @override
  String get handoutStateNotStarted => 'Sin empezar';

  @override
  String get handoutStateWorking => 'Trabajando';

  @override
  String get handoutStateHandedIn => 'Entregado';

  @override
  String get handoutStateChanged => 'Cambiado tras entregar';

  @override
  String get handoutStateReturned => 'Devuelto';

  @override
  String get handoutReturn => 'Devolver';

  @override
  String get handoutUpdateCopies => 'Actualizar copias';

  @override
  String get handoutStop => 'Dejar de entregar';

  @override
  String get handoutUpdateNote =>
      'Solo reciben la nueva versión los miembros que no han empezado.';

  @override
  String handoutProgress(int done, int total) {
    return '$done de $total entregados';
  }

  @override
  String get serverSignInOrgs => 'Organizaciones que se unen al iniciar sesión';

  @override
  String get serverSignInOrgsHelp =>
      'Las personas de estas organizaciones se unen como miembros en cuanto inician sesión con Microsoft.';

  @override
  String get serverSignInOrgsAdd => 'Añadir mi organización';

  @override
  String get viewerOpenApp => 'Abrir en Openote';

  @override
  String get viewerGetApp => 'Descargar Openote';

  @override
  String get serverNoViewer =>
      'Este servidor aún no puede mostrar cuadernos en un navegador.';

  @override
  String get serverAddViewer => 'Añadir visor web';

  @override
  String get serverAddViewerTip =>
      'Pone el visor web en este servidor con la misma cuenta de Cloudflare. Los cuadernos y las personas se quedan.';

  @override
  String get handoutReview => 'Revisar';

  @override
  String get handoutAfterHandIn => 'hecho tras entregar';

  @override
  String get handoutNotOnDevice =>
      'Esta copia aún no está en este dispositivo.';

  @override
  String get handoutNothingLater =>
      'No se ha añadido ni cambiado nada desde que se entregó.';

  @override
  String get handoutAdded => 'Añadido';

  @override
  String get handoutEdited => 'Cambiado';

  @override
  String get handoutShowOnPage => 'Mostrar en la página';

  @override
  String serverWaitingStrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas esperan para unirse',
      one: '1 persona espera para unirse',
    );
    return '$_temp0';
  }

  @override
  String get serverWaitingOpen => 'Ver quiénes';

  @override
  String get handoutLateMark => 'Tras entregar';

  @override
  String get handoutEditedLate => 'Editado tras entregar';

  @override
  String get handoutWasLabel => 'Entregado';

  @override
  String get handoutNowLabel => 'Ahora';

  @override
  String get handoutNowGone => 'Ya no está en la página';

  @override
  String get serverSignInOrganisation => 'Iniciar sesión con tu organización';

  @override
  String get serverSignInCustomTitle =>
      'El inicio de sesión de tu organización';

  @override
  String get serverSignInCustomHint =>
      'Para Okta, Keycloak, una universidad y otros';

  @override
  String get serverSignInCustomHelp =>
      'Para Okta, Keycloak, una universidad o cualquier otro inicio de sesión OpenID Connect. Quien lo gestione registra Openote allí como cliente público con PKCE y la dirección de redirección http://localhost (cualquier puerto). Las personas de los dominios de abajo se unen como miembros en cuanto inician sesión.';

  @override
  String get serverSignInIssuer => 'Dirección de inicio de sesión';

  @override
  String get serverSignInCustomClient =>
      'ID de cliente registrado para Openote';

  @override
  String get serverSignInCustomDomains =>
      'Dominios de correo que pueden unirse';

  @override
  String get shareCopyCode => 'Copiar código';

  @override
  String get shareCopyLink => 'Copiar enlace';

  @override
  String get shareCopyInvite => 'Copiar invitación';

  @override
  String get shareCodeCopied => 'Código copiado';

  @override
  String get shareInviteCopied => 'Invitación copiada';

  @override
  String get shareWebOnOpen =>
      'Cualquiera con el enlace puede leerlo en un navegador. No puede cambiarlo.';

  @override
  String get partBox => 'Caja';

  @override
  String get partRounded => 'Caja redondeada';

  @override
  String get partCircle => 'Círculo';

  @override
  String get partDiamond => 'Rombo';

  @override
  String get partCell => 'Pila';

  @override
  String get partBattery => 'Batería';

  @override
  String get partAc => 'Fuente de corriente alterna';

  @override
  String get partSwitchOpen => 'Interruptor abierto';

  @override
  String get partSwitchClosed => 'Interruptor cerrado';

  @override
  String get partResistor => 'Resistencia';

  @override
  String get partResistorZigzag => 'Resistencia (zigzag)';

  @override
  String get partVariableResistor => 'Resistencia variable';

  @override
  String get partThermistor => 'Termistor';

  @override
  String get partLdr => 'Fotorresistencia';

  @override
  String get partLamp => 'Lámpara';

  @override
  String get partDiode => 'Diodo';

  @override
  String get partLed => 'LED';

  @override
  String get partCapacitor => 'Condensador';

  @override
  String get partInductor => 'Inductor';

  @override
  String get partFuse => 'Fusible';

  @override
  String get partMotor => 'Motor';

  @override
  String get partAmmeter => 'Amperímetro';

  @override
  String get partVoltmeter => 'Voltímetro';

  @override
  String get partGround => 'Tierra';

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
  String get partConvexLens => 'Lente convexa';

  @override
  String get partConcaveLens => 'Lente cóncava';

  @override
  String get partConcaveMirror => 'Espejo cóncavo';

  @override
  String get partConvexMirror => 'Espejo convexo';

  @override
  String get partPlaneMirror => 'Espejo plano';

  @override
  String get partMale => 'Varón';

  @override
  String get partMaleCarrier => 'Varón, portador';

  @override
  String get partMaleHas => 'Varón, afectado';

  @override
  String get partFemale => 'Mujer';

  @override
  String get partFemaleCarrier => 'Mujer, portadora';

  @override
  String get partFemaleHas => 'Mujer, afectada';

  @override
  String get partPointIn => 'Incluido';

  @override
  String get partPointOut => 'No incluido';

  @override
  String get partCommit => 'Commit';

  @override
  String get partMerge => 'Fusión';

  @override
  String get partStateStart => 'Inicio';

  @override
  String get partStateEnd => 'Fin';

  @override
  String get partPerson => 'Persona';

  @override
  String get partComputer => 'Equipo de escritorio';

  @override
  String get partLaptop => 'Portátil';

  @override
  String get partPhone => 'Teléfono';

  @override
  String get partPrinter => 'Impresora';

  @override
  String get partServer => 'Servidor';

  @override
  String get partRouter => 'Router';

  @override
  String get partSwitch => 'Switch';

  @override
  String get partFirewall => 'Cortafuegos';

  @override
  String get partCloud => 'Nube';

  @override
  String get flowTurn => 'Girar';

  @override
  String get flowMoveAll => 'Mover todo el diagrama';

  @override
  String get logicTable => 'Tabla de verdad';

  @override
  String get chartAxisUp => 'Eje vertical';

  @override
  String get chartAxisAcross => 'Eje horizontal';

  @override
  String get serverRecoverUse => 'Usar un código de recuperación';

  @override
  String get serverRecoverBody =>
      'Vuelve a entrar en un servidor cuando ninguno de tus dispositivos puede. Openote inicia sesión en este dispositivo y el servidor te da un código de recuperación nuevo. El anterior deja de funcionar.';

  @override
  String get serverRecoverGo => 'Volver a entrar';

  @override
  String get serverRecoveryNewBody =>
      'Este código de recuperación nuevo reemplaza al anterior. El anterior ya no funciona. Guárdalo en un lugar seguro y lejos de este dispositivo.';

  @override
  String get serverErrRecoveryCode =>
      'Ese código de recuperación no es correcto. Revisa cada carácter.';

  @override
  String get serverNotFinished => 'Sin terminar';

  @override
  String get serverContinue => 'Continuar';

  @override
  String get serverNotFinishedRemove => 'Quitar';

  @override
  String get serverNotFinishedRemoveTitle =>
      '¿Quitar este servidor de la lista?';

  @override
  String get serverNotFinishedRemoveBody =>
      'Lo que ya se creó en tu cuenta de alojamiento se queda allí. Openote solo olvida que empezó este.';

  @override
  String get serverNotFinishedLost =>
      'Esta configuración no puede continuar desde este dispositivo. No se guardaron sus códigos. Usa el código de recuperación del archivo que guardaste. Si la configuración nunca llegó tan lejos, el servidor está vacío. Lo que ya se creó en tu cuenta de alojamiento sigue allí.';

  @override
  String get markingTitle => 'Calificar';

  @override
  String get markingFull => 'Todo';

  @override
  String get markingHalf => 'Mitad';

  @override
  String get markingNone => 'Nada';

  @override
  String get markingTotal => 'Total';

  @override
  String get markingSend => 'Enviar';

  @override
  String get markingSent => 'Enviado';

  @override
  String get markingDraft => 'Borrador';

  @override
  String get markingQuestion => 'Pregunta';

  @override
  String get markingOutOf => 'de';

  @override
  String get markingMarks => 'Puntos';

  @override
  String get markingWorth => 'Valor';

  @override
  String get markingWorthRemove => 'Quitar valor';

  @override
  String get markingSendAll => 'Enviar todo';

  @override
  String get markingBack => 'Tus notas y comentarios ya están aquí';

  @override
  String get markingNotSent => 'Aún sin enviar';

  @override
  String get markingShow => 'Mostrar';

  @override
  String get feedbackTitle => 'Comentarios';

  @override
  String get feedbackEmpty => 'Esta página aún no tiene comentarios.';

  @override
  String get feedbackNote => 'Nota';

  @override
  String get feedbackAdd => 'Añadir';

  @override
  String get feedbackWords => 'Palabras';

  @override
  String get feedbackInstead => 'Usar en su lugar';

  @override
  String get feedbackUse => 'Usar esto';

  @override
  String get feedbackUsed => 'Usado';

  @override
  String get feedbackOpen => 'Abierto';

  @override
  String get feedbackResubmit => 'Volver a enviar';

  @override
  String get decisionPending => 'Pendiente';

  @override
  String get decisionApproved => 'Aprobado';

  @override
  String get decisionChanges => 'Hacen falta cambios';

  @override
  String get decisionRejected => 'Rechazado';

  @override
  String get handoutShownAsHandedIn =>
      'Se muestra como se entregó. No se puede cambiar aquí.';

  @override
  String get markingNext => 'Siguiente';

  @override
  String get markingOf => 'de';

  @override
  String get feedbackDone => 'Hecho';

  @override
  String get markingWaiting => 'Esperando para enviar';

  @override
  String get viewerMissingTitle => 'No se pudo obtener el visor web';

  @override
  String get viewerMissingBody =>
      'Sin él, los enlaces para compartir no se pueden abrir en un navegador. Puedes añadirlo más tarde desde Servidor. ¿Continuar sin él?';

  @override
  String get viewerMissingGoOn => 'Continuar sin él';

  @override
  String get cfSignOut => 'Cerrar sesión';

  @override
  String get cfErrNoBrowser =>
      'Openote no pudo abrir un navegador en este dispositivo. Configura y actualiza los servidores desde un ordenador.';

  @override
  String get serverErrBroken =>
      'El servidor tuvo un problema y no respondió bien. Inténtalo más tarde.';

  @override
  String serverErrDetails(String said) {
    return 'Detalles: $said';
  }

  @override
  String get serverUpdatesCheckFailed =>
      'El servidor no pudo buscar una versión más reciente. Inténtalo más tarde.';

  @override
  String get shareWebNoViewer =>
      'Este servidor aún no tiene visor web, así que estos enlaces solo se abren en Openote.';

  @override
  String viewerOpenTitle(String what) {
    return 'Abrir «$what»';
  }

  @override
  String get viewerOpen => 'Abrir';

  @override
  String shareWatching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas lo han abierto en un navegador',
      one: '1 persona lo ha abierto en un navegador',
    );
    return '$_temp0';
  }

  @override
  String get shareNoLink => 'Aún no hay enlace';

  @override
  String get shareMakeLink => 'Crear enlace';

  @override
  String get shareAnyoneWithLink => 'Cualquiera con el enlace puede';

  @override
  String get shareMoreOptions => 'Más opciones';

  @override
  String get shareFewerOptions => 'Menos opciones';

  @override
  String get shareReadOut => 'Código para leer en voz alta';

  @override
  String get shareAddPeople => 'Añadir personas por nombre o correo';

  @override
  String get shareFindNone =>
      'Nadie en este servidor coincide. Pueden unirse con el enlace.';

  @override
  String get shareAdd => 'Añadir';

  @override
  String shareAddedToast(String name) {
    return '$name añadido/a';
  }

  @override
  String get serverNewShared => 'Nuevo';

  @override
  String serverSharedBy(String name) {
    return 'Compartido por $name';
  }

  @override
  String get shareFindOld =>
      'Este servidor necesita una actualización para buscar personas. Actualízalo en Servidores.';

  @override
  String get shareAddAs => 'Añadir como';

  @override
  String get arrowManyToMany => 'Muchos a muchos';

  @override
  String get arrowExactlyOne => 'Exactamente uno';

  @override
  String get arrowZeroOrOne => 'Cero o uno';

  @override
  String get arrowOneOrMany => 'Uno o muchos';

  @override
  String get arrowZeroOrMany => 'Cero o muchos';

  @override
  String get arrowStart => 'Inicio';

  @override
  String get arrowEnd => 'Fin';

  @override
  String get arrowSwap => 'Intercambiar extremos';

  @override
  String get arrowInheritance => 'Herencia';

  @override
  String get arrowRealisation => 'Realización';

  @override
  String get arrowAssociation => 'Asociación';

  @override
  String get arrowDirected => 'Asociación dirigida';

  @override
  String get arrowDependency => 'Dependencia';

  @override
  String get arrowAggregation => 'Agregación';

  @override
  String get arrowComposition => 'Composición';

  @override
  String get arrowCall => 'Llamada';

  @override
  String get arrowSignal => 'Señal';

  @override
  String get arrowReply => 'Respuesta';

  @override
  String get arrowLost => 'Mensaje perdido';

  @override
  String get arrowMessage => 'Mensaje';

  @override
  String get arrowDot => 'Punto';

  @override
  String get partPointOn => 'Sigue sin fin';

  @override
  String get numberLineStep => 'Paso';

  @override
  String get layoutStartWith => 'Empezar con';

  @override
  String get layoutBlank => 'En blanco';

  @override
  String get layoutBlankLine => 'Una sección vacía';

  @override
  String get layoutClass => 'Clase';

  @override
  String get layoutProject => 'Proyecto';

  @override
  String get layoutSecLessons => 'Lecciones';

  @override
  String get layoutSecHomework => 'Deberes';

  @override
  String get layoutSecRevision => 'Repaso';

  @override
  String get layoutSecNotes => 'Notas';

  @override
  String get layoutSecTasks => 'Tareas';

  @override
  String get layoutSecDecisions => 'Decisiones';

  @override
  String get layoutClassTeamLine => 'Cada miembro tiene su propio «Mi trabajo»';

  @override
  String get layoutProjectTeamLine => 'Todos trabajan juntos';

  @override
  String get layoutBlankTeamLine => 'Como suele hacer este servidor';

  @override
  String get classFoundTitle => 'Cuaderno de clase';

  @override
  String get classFoundParts =>
      'Encontrado: biblioteca de contenido · espacio de colaboración · solo profesores';

  @override
  String classFoundStudents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carpetas de alumnos',
      one: '1 carpeta de alumno',
      zero: 'Sin carpetas de alumnos',
    );
    return '$_temp0';
  }

  @override
  String get classFoundNote =>
      'Llega como un solo cuaderno. Las carpetas de alumnos quedan como grupos.';

  @override
  String get teamLeadsOnly => 'Solo responsables';

  @override
  String get sendClassTitle => 'Enviar a un equipo';

  @override
  String get sendClassTeam => 'Equipo';

  @override
  String get sendClassNotJoined => 'Aún no se ha unido';

  @override
  String get sendClassSend => 'Enviar';

  @override
  String get sendClassWorking => 'Enviando';

  @override
  String get sendClassDone => 'Enviado';

  @override
  String get sendClassStopped => 'Detenido. Envía de nuevo para continuar.';

  @override
  String get sendClassNote =>
      'Solo ese alumno y los responsables ven su trabajo.';

  @override
  String get layoutSaveTitle => 'Guardar como diseño';

  @override
  String get layoutForEveryone => 'Para todos';

  @override
  String get layoutNameHint => 'Nombre del diseño';

  @override
  String get layoutSaveButton => 'Guardar';

  @override
  String get rayMeasures => 'Medidas';

  @override
  String get rayReal => 'Real';

  @override
  String get rayVirtual => 'Virtual';

  @override
  String get panelMove => 'Mover';

  @override
  String get panelEdgeLeft => 'Izquierda';

  @override
  String get panelEdgeRight => 'Derecha';

  @override
  String get panelEdgeBottom => 'Abajo';

  @override
  String get viewerZoomIn => 'Acercar';

  @override
  String get viewerZoomOut => 'Alejar';

  @override
  String get viewerPrevious => 'Anterior';

  @override
  String get partGateIn => 'Entrada';

  @override
  String get partGateOut => 'Salida';

  @override
  String get nbNameLabel => 'Nombre';

  @override
  String get importNotebookTitle => 'Importar un cuaderno';

  @override
  String get importWhere => '¿Dónde está ahora?';

  @override
  String get importFromApp => 'De otra aplicación';

  @override
  String get importFromOpenote => 'De Openote';

  @override
  String get importOneNoteLine =>
      'Pega un enlace, usa un archivo exportado o inicia sesión.';

  @override
  String get importMarkdownLine => 'Notas que guardas como archivos .md.';

  @override
  String get importFolderLine =>
      'Una carpeta de cuaderno en este dispositivo o en tu nube.';

  @override
  String get importCopyLine => 'Un archivo de Openote que alguien te envió.';

  @override
  String get importBackupLine =>
      'Recupera un cuaderno desde una copia de seguridad.';

  @override
  String get importGitLine => 'Descarga un cuaderno guardado en git.';

  @override
  String get oneNoteLinkIntro =>
      'Pega el enlace de un cuaderno de OneNote. Nadie tiene que iniciar sesión.';

  @override
  String get oneNoteLinkLabel => 'Enlace de OneNote';

  @override
  String get oneNoteStepsTitle => 'Obtén el enlace en OneNote';

  @override
  String get oneNoteStepShare => 'Abre el cuaderno y elige Compartir.';

  @override
  String get oneNoteStepAnyone =>
      'Elige «Cualquiera con el vínculo puede ver».';

  @override
  String get oneNoteStepCopy => 'Copia el enlace y pégalo aquí.';

  @override
  String get oneNoteImportThis => 'Importar este cuaderno';

  @override
  String get oneNoteOtherWays => 'Otras formas';

  @override
  String get oneNoteImportingTitle => 'Importando desde OneNote';

  @override
  String get linkNothingAdded => 'No se añadió nada a tus cuadernos.';

  @override
  String linkPercent(int percent) {
    return '$percent %';
  }

  @override
  String get shareEndsNever => 'No termina nunca';

  @override
  String shareEndsMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Termina en $count minutos',
      one: 'Termina en 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String shareEndsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Termina en $count horas',
      one: 'Termina en 1 hora',
    );
    return '$_temp0';
  }

  @override
  String shareEndsOn(String when) {
    return 'Termina $when';
  }

  @override
  String get shareEnded => 'Terminado';

  @override
  String get shareEndsNeverItem => 'Nunca';

  @override
  String get shareEnds30m => '30 minutos';

  @override
  String get shareEnds6h => '6 horas';

  @override
  String get shareEnds1d => '1 día';

  @override
  String get shareEnds1w => '1 semana';

  @override
  String get shareEnds1mo => '1 mes';

  @override
  String get shareEndsPick => 'Elegir una fecha';

  @override
  String get shareNoPasscode => 'Sin código de acceso';

  @override
  String get sharePasscodeOn => 'Código de acceso activado';

  @override
  String get sharePasscodeTitle => 'Código de acceso';

  @override
  String get sharePasscodeHint =>
      'Quien tenga el enlace y el código de acceso entra sin pedir permiso.';

  @override
  String get sharePasscodeNew => 'Nuevo código de acceso';

  @override
  String get sharePasscodeNewTip =>
      'El código de acceso anterior deja de funcionar, y los navegadores que lo usaron también.';

  @override
  String get sharePasscodeCopied => 'Código de acceso copiado';

  @override
  String sharePasscodeLine(String code) {
    return 'Código de acceso: $code';
  }

  @override
  String get passcodeLabel => 'Código de acceso';

  @override
  String get passcodeWrong => 'Ese código de acceso no es correcto.';

  @override
  String get passcodeLocked =>
      'Demasiados intentos. Prueba de nuevo dentro de una hora.';

  @override
  String get viewerEnded =>
      'Este enlace ha terminado. Pide uno nuevo a quien lo compartió.';

  @override
  String get nbdPartPictures => 'Imágenes y archivos';

  @override
  String get nbdPartPicturesTip =>
      'Imágenes, PDF y otros archivos que ha añadido';

  @override
  String get nbdPartDrawings => 'Dibujos';

  @override
  String get nbdPartDrawingsTip => 'Cada guardado de sus dibujos con lápiz';

  @override
  String get nbdPartGit => 'Historial de Git';

  @override
  String get nbdPartGitTip =>
      'Una carpeta de Git dentro de la carpeta del cuaderno';

  @override
  String get nbdLargestFiles => 'Archivos más grandes';

  @override
  String get lfTitle => 'Archivos más grandes';

  @override
  String get lfAll => 'Todos';

  @override
  String get lfDrawings => 'Dibujos';

  @override
  String get lfPictures => 'Imágenes';

  @override
  String get lfFiles => 'Archivos';

  @override
  String lfTotal(String size) {
    return '$size en archivos';
  }

  @override
  String get lfEmpty => 'No hay nada aquí.';

  @override
  String get lfBin => 'En la papelera de reciclaje';

  @override
  String lfBinPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String get lfEarlier => 'Guardados anteriores de dibujos';

  @override
  String get lfEarlierNote =>
      'Ninguna página los muestra ahora. Se conservan para versiones anteriores y la sincronización.';

  @override
  String get lfUnused => 'En ninguna página';

  @override
  String get lfUnusedNote =>
      'Ninguna página los muestra. Los archivos de menos de 14 días se conservan, por si una página aún está llegando.';

  @override
  String lfSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guardados',
      one: '1 guardado',
    );
    return '$_temp0';
  }

  @override
  String lfDrawingSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guardados de dibujos',
      one: '1 guardado de dibujos',
    );
    return '$_temp0';
  }

  @override
  String lfPictureCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imágenes',
      one: '1 imagen',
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
      other: '$count archivos',
      one: '1 archivo',
    );
    return '$_temp0';
  }

  @override
  String get lfDelete => 'Eliminar';

  @override
  String get lfShowFiles => 'Mostrar archivos';

  @override
  String get lfHideFiles => 'Ocultar archivos';

  @override
  String get lfOnePdf => 'PDF';

  @override
  String get lfOnePicture => 'Imagen';

  @override
  String get lfOneFile => 'Archivo';

  @override
  String get lfDeleteTitle => '¿Eliminar este archivo?';

  @override
  String lfDeleteWhat(String size) {
    return 'Esto elimina $size para siempre.';
  }

  @override
  String lfDeleteFromPages(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se quita de las $count páginas que lo muestran ($names).',
      one: 'Se quita de la página que lo muestra ($names).',
    );
    return '$_temp0';
  }

  @override
  String get lfDeleteHistory =>
      'Las versiones anteriores de esas páginas ya no podrán mostrarlo.';

  @override
  String get lfDeleteShared =>
      'Este cuaderno está compartido, así que se elimina para todos los que lo comparten.';

  @override
  String get lfDeleteServer =>
      'El servidor deja de contarlo de inmediato y borra su copia en 30 días.';

  @override
  String get lfDeleteNoUndo => 'Esto no se puede deshacer.';

  @override
  String get lfDeleteRefused =>
      'No se eliminó. El texto de una página nombra este archivo, así que se queda.';

  @override
  String get lfEarlierTitle => '¿Eliminar guardados anteriores?';

  @override
  String lfEarlierBody(String size) {
    return 'Esto elimina $size de guardados anteriores de dibujos que ninguna página muestra. Sus dibujos se quedan como están. Se conservan los guardados de los últimos 14 días. Las versiones anteriores de una página ya no podrán mostrar sus dibujos más antiguos.';
  }

  @override
  String get lfEarlierNone =>
      'Todavía no hay guardados anteriores lo bastante antiguos para eliminar.';

  @override
  String get lfDeleteNothing => 'No se eliminó nada.';

  @override
  String lfDeleted(String size) {
    return 'Eliminado. Se liberaron $size en este dispositivo.';
  }

  @override
  String lfDeletedStuck(String size) {
    return 'Eliminado. Se liberaron $size, pero otro programa usa algunos archivos, así que se quedan por ahora.';
  }

  @override
  String get lfGoTo => 'Ir allí';

  @override
  String get lfOneDrawing => 'Dibujo';

  @override
  String get lfEarlierThis => 'Guardados anteriores de esta página';

  @override
  String get lfOpenBin => 'Abrir papelera';

  @override
  String lfEarlierPageBody(String size) {
    return 'Esto elimina $size de guardados anteriores de esta página para siempre. El dibujo de la página queda como está.';
  }

  @override
  String nbdFreeUpGain(String size) {
    return 'Debería liberar unos $size.';
  }

  @override
  String get serversAddButton => 'Añadir un servidor';

  @override
  String get serversMakeOwn => 'Crear el mío';

  @override
  String get serversMakeOwnHint => 'Configurar un servidor nuevo';

  @override
  String get serversJoinHint => 'Alguien te envió uno';

  @override
  String get serversRecover => 'Recuperar un servidor';

  @override
  String get serversRecoverHint =>
      'Volver a entrar o terminar una configuración';

  @override
  String get serversRecoverCodeTitle => 'Un código de recuperación';

  @override
  String get serversRecoverCodeHint =>
      'Vuelve a entrar cuando ninguno de tus dispositivos puede';

  @override
  String get serversRecoverWaitingTitle =>
      'Un servidor esperando su configuración';

  @override
  String get serversRecoverWaitingHint =>
      'Tienes su dirección y un código de configuración. Úsalos para terminar la configuración o restaurar un archivo.';

  @override
  String get serverSignInHeading => 'Cómo inician sesión las personas';

  @override
  String get serverSafetyHeading => 'Seguridad';

  @override
  String get serversMore => 'Más';

  @override
  String get serverPageOverview => 'Resumen';

  @override
  String get serverOverviewUpdateReady => 'Actualización lista';

  @override
  String serverOverviewNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cosas te necesitan',
      one: '1 cosa te necesita',
    );
    return '$_temp0';
  }

  @override
  String get serverOverviewAllWell => 'Todo en orden';

  @override
  String get serverOverviewWell => 'Bien';

  @override
  String get serverPeopleSearchHint => 'Buscar por nombre o correo';

  @override
  String get serverPeopleNone => 'Nadie coincide.';

  @override
  String get serverPeopleAllRoles => 'Todos';

  @override
  String get serverErrNotAllowed =>
      'Esta cuenta no puede hacer eso en este servidor.';

  @override
  String get serverErrLimit =>
      'Has llegado al máximo que este servidor permite a una persona. Pregunta a un admin.';

  @override
  String get serverErrSignedOut =>
      'Openote no pudo iniciar sesión en el servidor. Cierra esta ventana y ábrela de nuevo.';

  @override
  String get serverErrPaused =>
      'Tu acceso a este servidor está en pausa. Pregunta a un administrador.';

  @override
  String get serverErrDeviceOut =>
      'Este dispositivo se desconectó del servidor. Únete de nuevo para usarlo.';

  @override
  String get serverErrUpdating =>
      'El servidor se está actualizando. Inténtalo de nuevo en un minuto.';

  @override
  String get serverErrTooBig => 'Eso supera lo que permite este servidor.';

  @override
  String get serverRunsOn => 'Funciona en';

  @override
  String get serverWebTitle => 'Administrar en un navegador';

  @override
  String serverWebHint(String address) {
    return 'Inicia sesión en $address';
  }

  @override
  String get serverWebOpenTip => 'Abre tu navegador con la sesión iniciada';

  @override
  String get serverWebSignedIn => 'Navegadores con sesión iniciada';

  @override
  String get serverWebThis => 'Este navegador';

  @override
  String get panelTitle => 'Administrar este servidor';

  @override
  String get panelCode => 'Código de «Añadir dispositivo»';

  @override
  String get panelCodeWrong =>
      'Este código no funciona. Crea uno nuevo en Openote.';

  @override
  String get panelLinkUsed =>
      'Este enlace ya se usó o es demasiado antiguo. Pulsa «Abrir» otra vez en Openote.';

  @override
  String get panelOff =>
      'La administración en un navegador está desactivada. Un administrador puede activarla en Openote.';

  @override
  String get panelNotAdmin => 'No puedes administrar este servidor.';

  @override
  String get panelEnded => 'Has cerrado la sesión.';

  @override
  String get serverErrAppOnly => 'Haz esto en la aplicación Openote.';

  @override
  String get serverActInBrowser => 'En un navegador';

  @override
  String serverActWebIn(String who) {
    return '$who inició sesión para administrar el servidor';
  }

  @override
  String serverActWebOut(String who) {
    return '$who cerró la sesión';
  }

  @override
  String get serverRoles => 'Roles';

  @override
  String get roleNew => 'Nuevo rol';

  @override
  String get roleManager => 'Gestor';

  @override
  String get roleGuest => 'Invitado';

  @override
  String get roleCan => 'Puede';

  @override
  String get roleOpens => 'Abre';

  @override
  String get roleAddCollection => 'Añadir colección';

  @override
  String get roleNoCollections => 'Las colecciones se crean en Cuadernos.';

  @override
  String get roleOwnNote =>
      'El cuaderno propio de alguien solo se abre cuando esa persona acepta.';

  @override
  String get roleEverything => 'Puede hacer todo';

  @override
  String get roleNewGet => 'Rol de las personas nuevas';

  @override
  String get roleAnyoneElse => 'Cualquier otra persona';

  @override
  String get roleAddAddress => 'Añadir dominio de correo';

  @override
  String get roleAfterAt => 'Lo que va después de la @';

  @override
  String get roleAddressNote =>
      'El correo cuenta cuando alguien se une por primera vez iniciando sesión.';

  @override
  String get roleCopy => 'Copiar rol';

  @override
  String get roleDelete => 'Eliminar rol';

  @override
  String get roleNameHint => 'Nombre del rol';

  @override
  String get roleMakeNotebooks => 'Crear cuadernos';

  @override
  String get roleShareNotebooks => 'Compartir cuadernos';

  @override
  String get roleMakeTeams => 'Crear equipos';

  @override
  String get roleRunTeams => 'Gestionar todos los equipos';

  @override
  String get roleRunTeamsTip =>
      'Cambiar el nombre de los equipos y quién está en ellos. Sus cuadernos siguen cerrados';

  @override
  String get roleArrange => 'Organizar colecciones';

  @override
  String get roleLayouts => 'Crear diseños para todos';

  @override
  String get roleSeePeople => 'Buscar a cualquiera por su nombre';

  @override
  String get roleLetIn => 'Dejar entrar en los equipos';

  @override
  String get roleManagePeople => 'Ocuparse de las personas';

  @override
  String get roleManagePeopleTip =>
      'Ver correos y suspender a personas. Crear códigos para entrar como ellas, lo que abre sus cuadernos';

  @override
  String get roleActivity => 'Ver la actividad';

  @override
  String get roleMemberPages => 'Escribir en páginas de miembros';

  @override
  String get roleErrTaken => 'Otro rol tiene este nombre.';

  @override
  String get roleErrInUse =>
      'Las personas nuevas reciben este rol. Elige antes otro para ellas.';

  @override
  String get roleErrAddress =>
      'Eso no es el final de un correo. Escríbelo como school.edu.';

  @override
  String get roleErrOutranked =>
      'Esa persona puede hacer más que tú aquí. Debe hacerlo un administrador.';

  @override
  String get roleErrOpens =>
      'Un rol abre esa colección. Solo un administrador puede poner algo en ella.';

  @override
  String get serverApprovalRoles => 'Cambiar roles';

  @override
  String get shareAddPeopleRoles => 'Añadir personas o roles';

  @override
  String get shareRoleTag => 'Rol';

  @override
  String get shareByCollection => 'Por su colección';

  @override
  String rolePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas',
      one: '1 persona',
      zero: 'Nadie',
    );
    return '$_temp0';
  }

  @override
  String roleDeleteTitle(String name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String get roleDeleteBody =>
      'Todos siguen en este servidor. Lo que solo abría este rol se cierra para ellos.';

  @override
  String roleFrom(String role) {
    return 'Por $role';
  }

  @override
  String serverActRoles(String who) {
    return '$who cambió los roles';
  }

  @override
  String serverActAgree(String who) {
    return '$who cambió qué roles abren su cuaderno';
  }

  @override
  String get serverNoOneWaiting => 'Nadie está esperando.';

  @override
  String get passkeysTitle => 'Llaves de acceso';

  @override
  String get passkeyAdd => 'Añadir llave de acceso';

  @override
  String get passkeyAddTip =>
      'Inicia tu sesión y aprueba los cambios importantes';

  @override
  String get passkeyUse => 'Usar una llave de acceso';

  @override
  String get passkeyNeeded =>
      'Para hacer esto, añade una llave de acceso en Cuenta.';

  @override
  String get passkeyNeedsCode =>
      'Inicia sesión con un código nuevo para añadir una llave de acceso.';

  @override
  String get passkeyNotUsed =>
      'No cambió nada. Inténtalo de nuevo o hazlo en la aplicación Openote.';

  @override
  String get passkeySignInNot =>
      'No se usó la llave de acceso. Inténtalo de nuevo o usa un código.';

  @override
  String get passkeyPress => 'Confirma que eres tú.';

  @override
  String get passkeyOffer =>
      'Los cambios importantes necesitan una llave de acceso. Usa tu huella, tu cara o tu PIN.';

  @override
  String get passkeyKnown => 'Este dispositivo ya tiene una llave de acceso.';

  @override
  String get passkeysNotHere =>
      'Las llaves de acceso no funcionan aquí. Haz los cambios importantes en la aplicación Openote.';

  @override
  String get passkeyUnknown => 'Esta llave de acceso no funciona aquí.';

  @override
  String serverActPasskeyAdd(String who) {
    return '$who añadió una llave de acceso';
  }

  @override
  String serverActPasskeyRemove(String who) {
    return '$who quitó una llave de acceso';
  }

  @override
  String get serverApprovalSigninCustom =>
      'Cambiar el inicio de sesión de tu organización';

  @override
  String get serverApprovalSigninCustomOff =>
      'Desactivar el inicio de sesión de tu organización';

  @override
  String get serverApprovalSigninOrgs =>
      'Cambiar qué organizaciones se unen al iniciar sesión';

  @override
  String get serverActSomeone => 'Alguien';

  @override
  String serverActAbout(String about, String when) {
    return '$about · $when';
  }

  @override
  String serverActShare(String who) {
    return '$who compartió un cuaderno';
  }

  @override
  String serverActShareChange(String who) {
    return '$who cambió lo que alguien puede hacer en un cuaderno';
  }

  @override
  String serverActShareRemove(String who) {
    return '$who le quitó un cuaderno a alguien';
  }

  @override
  String serverActShareStop(String who) {
    return '$who dejó de compartir un cuaderno';
  }

  @override
  String serverActAccess(String who) {
    return '$who cambió quién puede abrir un cuaderno';
  }

  @override
  String serverActDiscover(String who) {
    return '$who cambió quién puede encontrar un cuaderno';
  }

  @override
  String serverActWebOn(String who) {
    return '$who permitió abrir un cuaderno en el navegador';
  }

  @override
  String serverActWebOff(String who) {
    return '$who impidió abrir un cuaderno en el navegador';
  }

  @override
  String serverActLinkEnds(String who) {
    return '$who cambió cuándo caduca un enlace';
  }

  @override
  String serverActLinkPasscode(String who) {
    return '$who cambió el código de acceso de un enlace';
  }

  @override
  String get serverActLinkBlocked =>
      'Se bloqueó un enlace tras demasiados códigos de acceso incorrectos';

  @override
  String get serverActLinkViewed =>
      'El enlace de un cuaderno se abrió por primera vez en un navegador';

  @override
  String serverActNotebookRename(String who) {
    return '$who cambió el nombre de un cuaderno';
  }

  @override
  String serverActNotebookArchive(String who) {
    return '$who archivó un cuaderno';
  }

  @override
  String serverActNotebookBack(String who) {
    return '$who recuperó un cuaderno';
  }

  @override
  String serverActNotebookMove(String who) {
    return '$who movió un cuaderno a otra colección';
  }

  @override
  String serverActTeamMove(String who) {
    return '$who movió un equipo a otra colección';
  }

  @override
  String serverActTeamCreate(String who) {
    return '$who creó un equipo';
  }

  @override
  String serverActTeamChange(String who) {
    return '$who cambió los datos de un equipo';
  }

  @override
  String serverActTeamArchive(String who) {
    return '$who archivó un equipo';
  }

  @override
  String serverActTeamBack(String who) {
    return '$who recuperó un equipo';
  }

  @override
  String serverActTeamDelete(String who) {
    return '$who eliminó un equipo';
  }

  @override
  String serverActTeamHandover(String who) {
    return '$who entregó un equipo a otra persona';
  }

  @override
  String serverActTeamAdd(String who) {
    return '$who añadió a alguien a un equipo';
  }

  @override
  String serverActTeamRole(String who) {
    return '$who cambió el rol de alguien en un equipo';
  }

  @override
  String serverActTeamRemove(String who) {
    return '$who quitó a alguien de un equipo';
  }

  @override
  String serverActTeamLeave(String who) {
    return '$who dejó un equipo';
  }

  @override
  String serverActCollectionCreate(String who) {
    return '$who creó una colección';
  }

  @override
  String serverActCollectionChange(String who) {
    return '$who cambió una colección';
  }

  @override
  String serverActCollectionDelete(String who) {
    return '$who eliminó una colección';
  }

  @override
  String serverActRename(String who) {
    return '$who cambió su nombre';
  }

  @override
  String serverActJoinAsk(String who) {
    return '$who pidió unirse';
  }

  @override
  String serverActJoinDecline(String who) {
    return '$who rechazó a alguien que pidió unirse';
  }

  @override
  String serverActCodePause(String who) {
    return '$who pausó un código';
  }

  @override
  String serverActCodeResume(String who) {
    return '$who volvió a activar un código';
  }

  @override
  String serverActCodePerson(String who) {
    return '$who creó un código de inicio de sesión para alguien';
  }

  @override
  String serverActCodeDevice(String who) {
    return '$who creó un código para añadir un dispositivo';
  }

  @override
  String serverActPropose(String who) {
    return '$who pidió a otro administrador que aceptara un cambio';
  }

  @override
  String serverActWithdraw(String who) {
    return '$who retiró una solicitud';
  }

  @override
  String serverActRequestFailed(String who) {
    return '$who aceptó una solicitud pero no funcionó';
  }

  @override
  String serverActSetup(String who) {
    return '$who configuró el servidor';
  }

  @override
  String get serverActRecovery => 'Se usó el código de recuperación';

  @override
  String get serverActFromArchive =>
      'El servidor se restauró desde una copia completa';

  @override
  String get serverActLogKept =>
      'Este registro se conservó cuando el servidor volvió atrás';

  @override
  String get serverActLogNotKept =>
      'Parte de este registro se perdió cuando el servidor volvió atrás';

  @override
  String serverActUpdateStart(String who) {
    return '$who inició una actualización del servidor';
  }

  @override
  String serverActUpdateAuto(String who) {
    return '$who cambió las actualizaciones automáticas';
  }

  @override
  String serverActUpdated(String version) {
    return 'El servidor se actualizó a la versión $version';
  }

  @override
  String get serverActUpdateFailed =>
      'Una actualización del servidor no funcionó';

  @override
  String serverActRestoreFailed(String who) {
    return '$who intentó restaurar una copia de seguridad pero no funcionó';
  }

  @override
  String serverActSignedIn(String who) {
    return '$who inició sesión';
  }

  @override
  String serverActSignedInNew(String who) {
    return '$who se unió al iniciar sesión';
  }

  @override
  String serverActSigninLink(String who) {
    return '$who añadió una forma de iniciar sesión';
  }

  @override
  String serverActSigninUnlink(String who) {
    return '$who quitó una forma de iniciar sesión';
  }

  @override
  String serverActSigninCustom(String who) {
    return '$who cambió el inicio de sesión de la organización';
  }

  @override
  String serverActSigninCustomOff(String who) {
    return '$who desactivó el inicio de sesión de la organización';
  }

  @override
  String serverActSigninOrgs(String who) {
    return '$who cambió qué organizaciones se unen al iniciar sesión';
  }

  @override
  String serverBackupFirst(String time) {
    return 'La primera copia se hará a las $time.';
  }

  @override
  String get serverInviteHeading => 'Invitar personas';

  @override
  String serverOverviewPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Personas',
      one: 'Persona',
    );
    return '$_temp0';
  }

  @override
  String serverErrBusyMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return 'El servidor está limitando las solicitudes. Inténtalo de nuevo dentro de $_temp0.';
  }

  @override
  String serverErrBusyHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    return 'El servidor está limitando las solicitudes. Inténtalo de nuevo dentro de $_temp0.';
  }

  @override
  String get serverSignInOrgsNone => 'Ninguna todavía';

  @override
  String get serverSignInOrgsById => 'Añadir por ID';

  @override
  String get serverSignInOrgsIdLabel => 'ID del directorio';

  @override
  String get serverSignInOrgsNameLabel => 'Nombre, si quieres';

  @override
  String get serverSignInOrgsRemove => 'Quitar';

  @override
  String get serverSignInApp => 'Tu propia app de Google o Microsoft';

  @override
  String get serverSignInAppOff => 'Sin configurar';

  @override
  String get serverSignInOrgsAddId => 'Añadir';

  @override
  String serverTimeIn(String time, String place) {
    return '$time, hora de $place';
  }

  @override
  String get dkThrough => 'Se llega a través de';

  @override
  String get dkThroughCloudflareHint =>
      'En una dirección web tuya en Cloudflare';

  @override
  String get dkThroughTailscaleHint =>
      'En una dirección de Tailscale. Necesitas una cuenta de Tailscale.';

  @override
  String get tsTitle => 'Conecta tu cuenta de Tailscale';

  @override
  String get tsBody =>
      'Inicia sesión en Tailscale en el navegador. Usa tu propia cuenta y no una del trabajo o de una universidad.';

  @override
  String get tsSignIn => 'Iniciar sesión con Tailscale';

  @override
  String get tsGetting => 'Descargando el servidor y Tailscale';

  @override
  String get tsWaiting => 'Esperando a tu navegador';

  @override
  String tsApproval(String device) {
    return 'Esta red de Tailscale aprueba cada dispositivo nuevo. Aprueba $device allí. Esta pantalla sigue sola.';
  }

  @override
  String get tsOpen => 'Abrir Tailscale';

  @override
  String tsSignedIn(String network) {
    return 'Sesión iniciada en $network';
  }

  @override
  String get tsPublicTitle => 'Qué se hace público';

  @override
  String get tsPublicBody =>
      'Cualquiera puede abrir esta dirección, pero solo entra quien tú invites. No se puede llegar a nada más de este dispositivo. La dirección también aparece en listas públicas de sitios seguros.';

  @override
  String get tsPlan =>
      'Esto usa Tailscale Funnel. Tailscale aún lo considera una beta y limita su velocidad. Su plan Personal es solo para uso no comercial.';

  @override
  String get tsMakePublic => 'Hacer público';

  @override
  String get tsAllow =>
      'Permite Funnel en la página de tu navegador. Solo puede hacerlo un propietario o administrador de la red. Esta pantalla sigue sola.';

  @override
  String get tsErrNoPage =>
      'Esta red de Tailscale no permite direcciones públicas. Pide a su administrador que active Funnel o usa otra cuenta.';

  @override
  String get tsErrOpen =>
      'Tailscale no pudo hacer pública la dirección. No se abrió nada más.';

  @override
  String get tsWorkingNote =>
      'Una dirección nueva puede tardar hasta 10 minutos en funcionar.';

  @override
  String get tsEndsTitle => 'Mantenlo accesible';

  @override
  String tsEndsBody(String device, String date) {
    return 'Tailscale cerrará la sesión del servidor el $date. En el menú junto a $device elige «Disable key expiry».';
  }
}
